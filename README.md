# When the Data Center Goes Dark

**How long can the business afford to be down?** For a business that has their core services on-prem, this can be a nightmare to answer. For this case study I built two separate solutions. One is a slightly cheaper method that takes a bit longer to come back. The other is nearly instant but requires running a separate, smaller service at all times.

<a href="https://www.linkedin.com/in/patrickbobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/linkedin-profile.png" height="20" alt="LinkedIn"></a> <a href="mailto:patrickbobbitt.tech+github@gmail.com"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/email.png" height="20" alt="Email"></a> <a href="https://www.credly.com/users/patrick-bobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/top-certs.png" height="20" alt="My top certifications"></a>



https://github.com/user-attachments/assets/ea578464-f641-47f3-95fb-506a8ecf2a4a


<p align="center"><a href="assets/failover-demo.mp4"><img src="assets/failover-demo.gif" width="100%" alt="Screen recording. The status page says it is running on the office server. I stop the website in IIS, open a new window, and the same address shows the page running from Azure. I start the website again, and after a refresh the page comes from the office."></a></p>

<p align="center"><i> A brief demo of the warm standby failover</i></p>

<p align="center">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/azure-site-recovery.png" height="20" alt="Azure Site Recovery">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/azure-front-door.png" height="20" alt="Azure Front Door">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/azure-app-service.png" height="20" alt="Azure App Service">
<img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/proxmox.png" height="20" alt="Proxmox">
</p>

## Why there are two

This was my first cloud project, and I built it in a sandbox. The original ask was a domain controller with a way to get it back if the server was ever lost. Azure Site Recovery covered that and had the whole server running again in around 5 minutes. For disaster recovery that's a good result, because you get back the users, the settings and everything else that was on it.

Then the goal changed. There was a website to think about too, and it had to stay up through short interruptions. 5 minutes was too long, and the new target was around 5 seconds.

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>How I got from 5 minutes to 5 seconds</b></summary>

I wasn't going to get there by tuning the first solution. Most of that time is Azure starting a VM, and a full Windows server isn't going to boot in 5 seconds. The ask had gone from disaster recovery, which is getting back what you lost, to high availability, which is keeping people from noticing that anything went down. That needed a different setup.

So the second solution doesn't bring the server back at all. The website was the only part that had to stay up, and it doesn't need a whole domain controller behind it. I put a copy on a small Azure web app that runs the whole time, and Front Door sends visitors there when the office stops answering. Nothing has to start up first, which is how it switches over in about 5 seconds.

The catch is that it only protects the website. If the server itself is lost, you'd still need the first solution to get it back, so one doesn't replace the other.

</details>

<p align="center"><img src="assets/visitor-view.png" width="100%" alt="What a visitor sees when the office goes down. With pilot light, the website comes from the office before the outage, can't be reached 10 seconds and 2 minutes after, and is back from Azure 5 minutes after. With warm standby, it comes from the office before the outage and from Azure at 10 seconds, 2 minutes and 5 minutes after."></p>

| | Pilot light | Warm standby |
|---|---|---|
| **Built for** | Disaster recovery | High availability |
| **What comes back** | The whole server, up to about 5 minutes old | Only the website |
| **What costs money while waiting** | Storage and replication | A web app that's always on, plus Front Door |

## Pilot light recovers the whole server

<p align="center"><img src="assets/pilot-light.png" width="100%" alt="Architecture diagram. Visitors reach Cloudflare, which checks a health page on both sides. Normally they go to sandbox-dc in the office. The sandbox-asr appliance copies that server all day to a storage account in Azure, then a managed disk. A recovery vault, the control plane, manages the replication and failover. When the office is down, failover takes about 5 minutes: an Azure VM starts from the disk, then traffic moves to it. Practice failovers use a separate test network, reached with Azure Bastion. A strip below shows failback in four steps from Azure to the office: running from Azure while the office is fixed, changes copied back, I start the failback and the Azure VM turns off, then back in the office with copying to Azure restarted."></p>

This is the cheaper one. The office server gets copied to Azure all day, but the Azure VM stays off until something goes wrong, so there's no second server to pay for. At first someone had to click a button to start the failover, which doesn't help much if nobody is watching. I added a recovery plan, took the domain controller down to test it, and the Azure VM started on its own.

Failback works too, but I didn't test it as much because the goal had already changed by then. If I came back to this one, I'd start with the VM's public address. Cloudflare sends visitors to it, and I only left it temporary for this test.

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>See a test failover</b></summary>

<p align="center"><img src="screenshots/office-before-failover.png" width="48%" alt="The domain controller in the office. The status page says online, on-premises host, next to the Sales users in Active Directory and a folder named Test on the desktop"> <img src="screenshots/azure-after-failover.png" width="50%" alt="The recovered copy in Azure. The status page says online, failed over to Azure cloud, with the same Sales users in Active Directory and the same Test folder on the desktop"><br><i>A test failover. On the left is the server in the office, and on the right is the copy Azure started, with the same users and the same Test folder.</i></p>

<p align="center"><img src="screenshots/replication-path.png" width="85%" alt="Azure infrastructure view with green lines from the virtual machine through the replication appliance to the cache storage account, Site Recovery and one managed disk"><br><i>Azure's own view of the replication, from the office server to the disk in Azure.</i></p>

The rest of the portal screenshots are in [`screenshots/`](screenshots).

</details>

## Warm standby keeps the website online

<p align="center"><img src="assets/warm-standby.png" width="100%" alt="Architecture diagram. Visitors use one web address and reach Azure Front Door, which checks both sites every 5 seconds. The primary route goes through a Cloudflare Tunnel to sandbox-dc in the office. The failover route, used in about 5 seconds, goes to an App Service in Azure that runs the same website and is always on. Developers push each change once, and GitHub Actions or any deploy tool updates both sides. Any failed check triggers failover to Azure, and two good checks send them back on their own."></p>

This one costs more to keep around because a second copy of the website is always running in Azure. I tried to get by on the free plan, but it hit its limit after about 20 minutes, so I moved it to Basic.

Front Door checks both copies every 5 seconds, and if the office misses even one check, visitors get sent to Azure. The office has to pass two in a row before they get sent back, which helps keep the site from bouncing between the two while the office is still coming back up. Office traffic goes through a Cloudflare Tunnel, so I didn't have to open a port there.

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>See it in Front Door</b></summary>

<p align="center"><img src="screenshots/front-door-origins.png" width="70%" alt="Front Door origin group with two enabled origins, priority 1 and priority 2, and health probes set to GET the path / every 5 seconds"><br><i>The office is priority 1 and App Service is priority 2, checked every 5 seconds.</i></p>

</details>

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>See the main settings</b></summary>

| Design | Setting | Value |
|---|---|---|
| Pilot light | Restore points | Every 5 minutes, kept for 24 hours |
| Pilot light | Health check | `GET /health.html` from Cloudflare |
| Warm standby | Health check | `/` every 5 seconds from Front Door |
| Warm standby | Good checks needed | 2 of the last 2 |
| Warm standby | Priority | Office 1, App Service 2 |
| Warm standby | App Service plan | Basic B1 |

</details>

## Where Site Recovery gave me trouble

**It was still tied to an old vault.** Site Recovery uses an appliance in the office to copy the server to Azure, and mine wouldn't connect. Every setup step had a green check, and all it would tell me was "The operation failed due to an internal error". I was stuck on this for a long time because there was nothing in that message to go on.

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>See the error and how I fixed it</b></summary>

<p align="center"><img src="screenshots/internal-error.png" width="70%" alt="The Site Recovery appliance setup page with six green check marks above the message: The operation failed due to an internal error"><br><i>The setup page, with every step checked off and the error at the bottom.</i></p>

It came down to the order I'd done things in. I made the first recovery vault before I had full permissions in Azure. Once I had them, I made a second vault and pointed the appliance at that one. What I didn't know was that the install script from the first vault had left its ID on the appliance, and switching vaults didn't update it. The appliance was still set up for the old vault while I was trying to connect it to the new one.

Deleting the files by hand didn't fix it. What worked was going back into Azure and deleting the old vault from there, because that gives you an uninstall script that clears the old links off the appliance. Azure had leftover links on its side too, and those had to be removed separately. I did that for both vaults, made a third one and ran its install script, and it finally connected.

</details>

**The drive disappeared every time I rebooted.** Site Recovery wanted more storage than my host had, so I gave it a 650 GB virtual drive that only takes up the space it's using. That got me past the requirement, but Windows didn't bring the drive back after a restart and I kept having to add it by hand. I wrote [a startup script](scripts/fix-asr-drive.ps1) to do it for me, and it also recreates the folders and starts the services.

## What I'd do next for a real business

I built all of this by hand in the Azure portal to show the process, and it never left the sandbox. For a real business I'd use infrastructure as code, so rebuilding it doesn't depend on someone remembering what I clicked. I'd also use CI/CD to update the website in both places. For the demo I copied the page over by hand, and sooner or later someone would forget one side.

It would need real backups too, since the restore points only go back 24 hours, and I'd get the website off the domain controller.

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>What about a database?</b></summary>

Databases were never part of this project, but most real businesses have one, so that's where I'd go next. I wouldn't try to stretch either of these designs to cover it, because that's forcing a square peg into a triangle hole. Pilot light works from restore points that can be about 5 minutes old, and warm standby works because the website doesn't store anything, so it doesn't matter which copy a visitor lands on.

I'd keep the web app stateless for that same reason and give the data its own plan. That could be a read replica in Azure that gets promoted if the office goes down, with cross-region replication on top if losing a whole Azure region is a real concern. How far to take it comes back to the question at the top of this page, plus one more: how much data can the business afford to lose?

</details>

<details><summary><picture><img src="assets/plus.png" height="18" align="absmiddle" alt=""></picture> <b>What's in this repo</b></summary>

The Azure side has been taken down, so this is a write-up with the scripts I used, not something you can deploy.

| File | What it does |
|---|---|
| [`status-page.ps1`](scripts/status-page.ps1) | Makes the page that shows whether it's running in the office or in Azure |
| [`fix-asr-drive.ps1`](scripts/fix-asr-drive.ps1) | Brings back the missing drive after a reboot |
| [`create-demo-users.ps1`](scripts/create-demo-users.ps1) | Fills the test domain with 100 made-up users |
| [`screenshots/`](screenshots) | The Azure and Cloudflare screenshots, with private details covered |
| [`diagrams/`](diagrams) | The two architecture diagrams, editable in draw.io |

</details>

## Let's connect

I'm always happy to talk about cloud, networking or homelabs.

<a href="https://www.linkedin.com/in/patrickbobbitt"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/linkedin-profile.png" height="20" alt="LinkedIn"></a> <a href="mailto:patrickbobbitt.tech+github@gmail.com"><img src="https://raw.githubusercontent.com/pbobbitt/pbobbitt/main/assets/badges/email.png" height="20" alt="Email"></a>
