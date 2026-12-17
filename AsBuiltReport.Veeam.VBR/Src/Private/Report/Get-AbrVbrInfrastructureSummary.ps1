
function Get-AbrVbrInfrastructureSummary {
    <#
    .SYNOPSIS
    Used by As Built Report to retrieve Veeam VBR Infrastructure Summary.
    .DESCRIPTION
        Documents the configuration of Veeam VBR in Word/HTML/Text formats using PScribo.
    .NOTES
        Version:        0.8.20
        Author:         AsBuiltReport Organization
        Twitter:        @asbuiltreport
        Github:         asbuiltreport
        Credits:        Iain Brighton (@iainbrighton) - PScribo module

    .LINK
        https://github.com/AsBuiltReport/AsBuiltReport.Veeam.VBR
    #>
    [CmdletBinding()]
    param (

    )

    begin {
        $LocalizedData = $reportTranslate.GetAbrVbrInfrastructureSummary
        Write-PScriboMessage ($LocalizedData.Collecting -f $System)
        Show-AbrDebugExecutionTime -Start -TitleMessage 'Infrastructure Summary'
    }

    process {
        try {
            $OutObj = @()
            try {
                $BackupServers = ($VbrManagedServers).Count
                $BackupProxies = ($ViBackupProxies).count + ($HvBackupProxies).count
                $BackupRepo = ($BkRepositories).count
                $SOBRRepo = ($BkRepositoriesScaleOuts).count
                $ObjectStorageRepo = ($BkObjectStorageRepo).count
                $LocationCount = $Locations.count
                $InstanceLicenses = ($VbrLicenses).InstanceLicenseSummary
                $SocketLicenses = ($VbrLicenses).SocketLicenseSummary
                $CapacityLicenses = ($VbrLicenses).CapacityLicenseSummary
                try {
                    $SP = ($ServiceProviders).count
                } catch {
                    Write-PScriboMessage -IsWarning "Infrastructure Service Providers Summary Section: $($_.Exception.Message)"
                    $ServiceProviders = 0
                }
                try {
                    $SureBackupAGs = ($ApplicationGroups).count
                    $SureBackupVLs = ($VirtualLab).count
                } catch {
                    Write-PScriboMessage -IsWarning "Infrastructure SureBackup Summary Section: $($_.Exception.Message)"
                    $SureBackupAGs = 0
                    $SureBackupVLs = 0
                }
                $inObj = [ordered] @{
                    $LocalizedData.BackupProxies = $BackupProxies
                    $LocalizedData.ManagedServers = $BackupServers
                    $LocalizedData.BackupRepositories = $BackupRepo
                    $LocalizedData.SOBRRepositories = $SOBRRepo
                    $LocalizedData.ObjectRepository = $ObjectStorageRepo
                    $LocalizedData.WANAccelerator = $WANAccels.count
                    $LocalizedData.CloudServiceProviders = $SP
                    $LocalizedData.SureBackupApplicationGroup = $SureBackupAGs
                    $LocalizedData.SureBackupVirtualLab = $SureBackupVLs
                    $LocalizedData.Locations = $LocationCount
                    $LocalizedData.InstanceLicenses = "$($InstanceLicenses.LicensedInstancesNumber)/$($InstanceLicenses.UsedInstancesNumber)"
                    $LocalizedData.SocketLicenses = "$($SocketLicenses.LicensedSocketsNumber)/$($SocketLicenses.UsedSocketsNumber)"
                    $LocalizedData.CapacityLicenses = "$($CapacityLicenses.LicensedCapacityTb)TB/$($CapacityLicenses.UsedCapacityTb)TB"
                }
                $OutObj += [pscustomobject](ConvertTo-HashToYN $inObj)
            } catch {
                Write-PScriboMessage -IsWarning "Infrastructure Summary Section: $($_.Exception.Message)"
            }

            $TableParams = @{
                Name = "$($LocalizedData.TableHeading) - $VeeamBackupServer"
                List = $true
                ColumnWidths = 50, 50
            }
            if ($Report.ShowTableCaptions) {
                $TableParams['Caption'] = "- $($TableParams.Name)"
            }

            Section -Style Heading3 $LocalizedData.Heading {
                Paragraph $LocalizedData.Paragraph
                BlankLine
                $OutObj | Table @TableParams
            }

        } catch {
            Write-PScriboMessage -IsWarning "Infrastructure Summary Section: $($_.Exception.Message)"
        }
    }
    end {
        Show-AbrDebugExecutionTime -End -TitleMessage 'Infrastructure Summary'
    }

}
