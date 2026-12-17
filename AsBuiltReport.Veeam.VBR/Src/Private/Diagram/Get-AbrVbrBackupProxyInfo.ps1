function Get-AbrBackupProxyInfo {
    <#
    .SYNOPSIS
        Function to extract veeam backup & replication backup proxy information.
    .DESCRIPTION
        Build a diagram of the configuration of Veeam VBR in PDF/PNG/SVG formats using Psgraph.
    .NOTES
        Version:        1.0.8
        Author:         AsBuiltReport Organization
        Twitter:        @asbuiltreport
        Github:         asbuiltreport
    .LINK
        https://github.com/AsBuiltReport/AsBuiltReport.Veeam.VBR
    #>
    [CmdletBinding()]
    [OutputType([System.Object[]])]


    param
    (
        # Backup Proxy Type
        [ValidateSet('vmware', 'hyperv', 'nas', 'cdp')]
        [string] $Type

    )
    process {
        Write-PScriboMessage "Collecting Backup Proxy information from $($VBRBackupServer)."
        try {
            $BPType = switch ($Type) {
                'vmware' { $ViBackupProxies }
                'hyperv' { $HvBackupProxies }
                'nas' { $NASBackupProxies }
                'cdp' { $CDPBackupProxies }
            }
            $BackupProxies = $BPType
            $BackupProxyInfo = @()
            if ($BackupProxies) {
                foreach ($BackupProxy in $BackupProxies) {

                    $Hostname = switch ($Type) {
                        'vmware' { $BackupProxy.Host.Name }
                        'hyperv' { $BackupProxy.Host.Name }
                        'nas' { $BackupProxy.Server.Name }
                        'cdp' { $BackupProxy.Name }
                    }

                    $Status = switch ($Type) {
                        'vmware' {
                            switch ($BackupProxy.isDisabled) {
                                $false { 'Enabled' }
                                $true { 'Disabled' }
                            }
                        }
                        'hyperv' {
                            switch ($BackupProxy.isDisabled) {
                                $false { 'Enabled' }
                                $true { 'Disabled' }
                            }
                        }
                        'nas' {
                            switch ($BackupProxy.IsEnabled) {
                                $false { 'Disabled' }
                                $true { 'Enabled' }
                            }
                        }
                        'cdp' {
                            switch ($BackupProxy.IsEnabled) {
                                $false { 'Disabled' }
                                $true { 'Enabled' }
                            }
                        }
                    }

                    $BPRows = [ordered]@{
                        IP = Get-AbrNodeIP -Hostname $Hostname
                        Status = $Status
                        Type = switch ($Type) {
                            'vmware' { $BackupProxy.Host.Type }
                            'hyperv' {
                                switch ($BackupProxy.Info.Type) {
                                    'HvOffhost' { 'Off-Host Backup' }
                                    'HvOnhost' { 'On-Host Backup' }
                                }
                            }
                            'nas' { 'File Backup' }
                            'cdp' { 'CDP Backup' }
                        }
                        Concurrent_Tasks = switch ($Type) {
                            'vmware' { $BackupProxy.MaxTasksCount }
                            'hyperv' { $BackupProxy.MaxTasksCount }
                            'nas' { $BackupProxy.ConcurrentTaskNumber }
                            'cdp' { 1 }
                        }
                    }

                    $IconType = switch ($Type) {
                        'vmware' { 'VBR_Proxy_Server' }
                        'hyperv' { 'VBR_Proxy_Server' }
                        'nas' { 'VBR_AGENT_Server' }
                        'cdp' { 'VBR_Proxy_Server' }
                    }

                    $TempBackupProxyInfo = [PSCustomObject]@{
                        Name = if (Get-ValidateIP $Hostname) { "$($Hostname.toUpper())" } else { "$($Hostname.toUpper().split('.')[0])" }
                        Label = Add-NodeIcon -Name "$($Hostname.toUpper().split('.')[0])" -IconType $IconType -Align 'Center' -Rows $BPRows -ImagesObj $Images -IconDebug $IconDebug -FontSize 18 -FontBold -TableBackgroundColor $MainGraphBGColor -CellBackgroundColor $MainGraphBGColor -FontColor $Fontcolor -TableBorderColor $Edgecolor -TableBorder '1'
                        AditionalInfo = $BPRows
                    }

                    $BackupProxyInfo += $TempBackupProxyInfo
                }
            }

            return $BackupProxyInfo
        } catch {
            Write-PScriboMessage $_.Exception.Message
        }
    }
    end {}
}