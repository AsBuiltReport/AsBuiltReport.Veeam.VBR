- [ ] Add Job RansomwareOptions
- [ ] Nutanix Backup Jobs
  - [ ] Fix
    - [ ] Validate Data Transfer (Wan Accelerators)
- [ ] Fix Immutability Supported column in Repositories table
- [ ] Fix Storage-Level Corruption Guard (SLCG)

Set-Location C:\Users\jocolon\

$password = ConvertTo-SecureString "P@ssw0rd@26@26@@" -AsPlainText -Force

$Cred = New-Object System.Management.Automation.PSCredential ("veeamadmin", $password)

Connect-VBRServer -Server veeam-vbr-00a.pharmax.local -Credential $cred

Import-Module AsBuiltReport.Veeam.VBR -Force

New-AsBuiltReport -Report Veeam.VBR -Target veeam-vbr-00a.pharmax.local -AsBuiltConfigFilePath $env:HOME\script\AsBuiltReport.json -OutputFolderPath $env:HOME -Credential $cred -Format HTML -ReportConfigFilePath $env:HOME\script\AsBuiltReport.Veeam.VBR.json -EnableHealthCheck


Set-Location C:\Users\jocolon\

$password = ConvertTo-SecureString "P@ssw0rd@26@26@@" -AsPlainText -Force

$Cred = New-Object System.Management.Automation.PSCredential ("veeamadmin", $password)

Connect-VBRServer -Server veeam-vbr-00a.pharmax.local -Credential $cred

Import-Module AsBuiltReport.Veeam.VBR -Force

New-AsBuiltReport -Report Veeam.VBR -Target veeam-vbr-00a.pharmax.local -AsBuiltConfigFilePath C:\Users\jocolon\AsBuiltReport\AsBuiltReport.json -OutputFolderPath C:\Users\jocolon\AsBuiltReport\ -Credential $cred -Format HTML -ReportConfigFilePath C:\Users\jocolon\AsBuiltReport\AsBuiltReport.Veeam.VBR.json -EnableHealthCheck


Set-Location C:\Users\jocolon\

$password = ConvertTo-SecureString "p@ssw0rd" -AsPlainText -Force

$Cred = New-Object System.Management.Automation.PSCredential ("pharmax.local\administrator", $password)

Connect-VBRServer -Server veeam-vbr-01v.pharmax.local -Credential $cred

Import-Module AsBuiltReport.Veeam.VBR -Force

New-AsBuiltReport -Report Veeam.VBR -Target veeam-vbr-01v.pharmax.local -AsBuiltConfigFilePath C:\Users\jocolon\AsBuiltReport\AsBuiltReport.json -OutputFolderPath C:\Users\jocolon\AsBuiltReport\ -Credential $cred -Format HTML -ReportConfigFilePath C:\Users\jocolon\AsBuiltReport\AsBuiltReport.Veeam.VBR.json -EnableHealthCheck


Set-Location C:\Users\jocolon\

$password = ConvertTo-SecureString "p@ssw0rd" -AsPlainText -Force

$Cred = New-Object System.Management.Automation.PSCredential ("administrator@pharmax.local", $password)

Connect-VBRServer -Server VEEAM-VBR-CC-01.acad.pharmax.local -Credential $cred

Import-Module AsBuiltReport.Veeam.VBR -Force

New-AsBuiltReport -Report Veeam.VBR -Target VEEAM-VBR-CC-01.acad.pharmax.local -AsBuiltConfigFilePath C:\Users\jocolon\AsBuiltReport\AsBuiltReport.json -OutputFolderPath C:\Users\jocolon\AsBuiltReport\ -Credential $cred -Format HTML -ReportConfigFilePath C:\Users\jocolon\AsBuiltReport\AsBuiltReport.Veeam.VBR.json -EnableHealthCheck


Set-Location C:\Users\jocolon\

$password = ConvertTo-SecureString "p@ssw0rd" -AsPlainText -Force

$Cred = New-Object System.Management.Automation.PSCredential ("pharmax.local\administrator", $password)

Connect-VBRServer -Server VEEAM-VBR-12V.pharmax.local -Credential $cred

Import-Module AsBuiltReport.Veeam.VBR -Force

New-AsBuiltReport -Report Veeam.VBR -Target VEEAM-VBR-12V.pharmax.local -AsBuiltConfigFilePath $env:USERPROFILE\AsBuiltReport\AsBuiltReport.json -OutputFolderPath $env:USERPROFILE\AsBuiltReport\ -Credential $cred -Format HTML -ReportConfigFilePath $env:USERPROFILE\AsBuiltReport\AsBuiltReport.Veeam.VBR.json -EnableHealthCheck

