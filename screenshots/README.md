# Screenshots

Taken while I was building and testing. Private details are covered.

## Pilot light

**The domain controller in the office, before a test failover**

<img src="office-before-failover.png" width="80%" alt="The domain controller in the office. The status page says online, on-premises host, next to the Sales users in Active Directory and a folder named Test on the desktop">

**The copy Azure started, with the same users and the same Test folder**

<img src="azure-after-failover.png" width="80%" alt="The recovered copy in Azure. The status page says online, failed over to Azure cloud, with the same Sales users in Active Directory and the same Test folder on the desktop">

**Azure's own view of the replication**

<img src="replication-path.png" width="80%" alt="Azure infrastructure view with green lines from the virtual machine through the replication appliance to the cache storage account, Site Recovery and one managed disk">

**The replication appliance with every part healthy**

<img src="appliance-healthy.png" width="80%" alt="The sandbox-asr replication appliance and its six components, all marked Healthy">

**Replication settings, with a separate network for test failovers**

<img src="replication-settings.png" width="80%" alt="Replication review page showing separate production and test failover networks, the sandboxcache storage account and a 24-hour replication policy">

**Cloudflare's health checks while the Azure side wasn't answering**

<img src="load-balancer.png" width="80%" alt="Cloudflare load balancer with the office pool marked Healthy and the Azure recovery pool marked Critical">

## Warm standby

**Front Door, with the office as priority 1 and App Service as priority 2**

<img src="front-door-origins.png" width="80%" alt="Front Door origin group with two enabled origins, priority 1 and priority 2, and health probes set to GET the path / every 5 seconds">

## Troubleshooting

**The Site Recovery error, with every setup step checked off**

<img src="internal-error.png" width="80%" alt="The Site Recovery appliance setup page with six green check marks above the message: The operation failed due to an internal error">
