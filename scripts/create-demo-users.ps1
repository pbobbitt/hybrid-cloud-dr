# 1. Define 7 Organizational Units (OUs)
$DomainDN = (Get-ADDomain).DistinguishedName
$OUs = @(
    "OU=Corporate,$DomainDN",
    "OU=Executive,OU=Corporate,$DomainDN",
    "OU=IT,OU=Corporate,$DomainDN",
    "OU=Sales,OU=Corporate,$DomainDN",
    "OU=Marketing,OU=Corporate,$DomainDN",
    "OU=Finance,OU=Corporate,$DomainDN",
    "OU=HR,OU=Corporate,$DomainDN"
)

# Create the OUs
foreach ($OU in $OUs) {
    if (-not (Get-ADOrganizationalUnit -Filter "DistinguishedName -eq '$OU'")) {
        New-ADOrganizationalUnit -Name ($OU -split ",")[0].Replace("OU=","") -Path ($OU -split ",",2)[1] -ProtectedFromAccidentalDeletion $true
        Write-Host "Created OU: $OU" -ForegroundColor Green
    }
}

# 2. Lists of realistic names to generate 100 professional users
$FirstNames = "James","Mary","John","Patricia","Robert","Jennifer","Michael","Linda","William","Elizabeth",
              "David","Barbara","Richard","Susan","Joseph","Jessica","Thomas","Sarah","Charles","Karen",
              "Christopher","Nancy","Daniel","Lisa","Matthew","Betty","Anthony","Margaret","Mark","Sandra"
$LastNames  = "Smith","Johnson","Williams","Brown","Jones","Garcia","Miller","Davis","Rodriguez","Martinez",
              "Hernandez","Lopez","Gonzalez","Wilson","Anderson","Thomas","Taylor","Moore","Jackson","Martin",
              "Lee","Perez","Thompson","White","Harris","Sanchez","Clark","Ramirez","Lewis","Robinson"
$Departments = "Executive", "IT", "Sales", "Marketing", "Finance", "HR"
$DomainName = (Get-ADDomain).DNSRoot
$Password = Read-Host "Password for the demo users" -AsSecureString

Write-Host "Generating 100 professional user accounts..." -ForegroundColor Cyan

# Generate and create 100 unique users
$CreatedCount = 0
while ($CreatedCount -lt 100) {
    # Pick names and department
    $First = $FirstNames | Get-Random
    $Last = $LastNames | Get-Random
    $Dept = $Departments | Get-Random
    
    $SAM = ($First[0] + $Last).ToLower()
    $UPN = "$SAM@$DomainName"
    $DisplayName = "$First $Last"
    $TargetOU = "OU=$Dept,OU=Corporate,$DomainDN"

    # Ensure SAM account name is unique
    if (-not (Get-ADUser -Filter "SamAccountName -eq '$SAM'")) {
        $UserParams = @{
            Name                  = $DisplayName
            GivenName             = $First
            Surname               = $Last
            DisplayName           = $DisplayName
            SamAccountName        = $SAM
            UserPrincipalName     = $UPN
            Path                  = $TargetOU
            AccountPassword       = $Password
            ChangePasswordAtLogon = $false
            Enabled               = $true
            Department            = $Dept
        }
        
        New-ADUser @UserParams
        $CreatedCount++
    }
}

Write-Host "Successfully created 7 OUs and 100 professional demo users!" -ForegroundColor Green