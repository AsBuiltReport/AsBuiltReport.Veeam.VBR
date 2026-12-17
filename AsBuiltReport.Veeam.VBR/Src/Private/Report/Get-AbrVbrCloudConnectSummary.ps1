function Get-AbrVbrCloudConnectSummary {
    <#
    .SYNOPSIS
    Used by As Built Report to retrieve Veeam VBR Cloud Connect Infrastructure Summary.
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
        Write-PScriboMessage "Discovering Veeam VBR Cloud Connect Summary from $System."
        $LocalizedData = $reportTranslate.GetAbrVbrCloudConnectSummary
        Show-AbrDebugExecutionTime -Start -TitleMessage 'Cloud Connect Summary'
    }

    process {
        try {
            $OutObj = @()
            try {

                $inObj = [ordered] @{
                    $LocalizedData.CloudGateways = $CloudGateway.Count
                    $LocalizedData.GatewayPools = $CloudGatewayPool.Count
                    $LocalizedData.Tenants = $CloudTenants.Count
                    $LocalizedData.BackupStorage = ($CloudTenants).Resources.Repository.Count
                    $LocalizedData.PublicIPAddresses = $CloudPublicIP.Count
                    $LocalizedData.HardwarePlans = $CloudHardwarePlan.Count
                }
                $OutObj += [pscustomobject](ConvertTo-HashToYN $inObj)
            } catch {
                Write-PScriboMessage -IsWarning "Cloud Connect Summary Section: $($_.Exception.Message)"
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
            Write-PScriboMessage -IsWarning "Cloud Connect Summary Section: $($_.Exception.Message)"
        }
    }
    end {
        Show-AbrDebugExecutionTime -End -TitleMessage 'Cloud Connect Summary'
    }

}