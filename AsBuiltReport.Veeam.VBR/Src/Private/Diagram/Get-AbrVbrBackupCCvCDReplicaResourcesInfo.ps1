function Get-AbrBackupCCvCDReplicaResourcesInfo {
    <#
    .SYNOPSIS
        Function to extract veeam backup & replication cloud connect vcd replica resources information.
    .DESCRIPTION
        Build a diagram of the configuration of Veeam VBR in PDF/PNG/SVG formats using Psgraph.
    .NOTES
        Version:        1.0.3
        Author:         AsBuiltReport Organization
        Twitter:        @asbuiltreport
        Github:         asbuiltreport
    .LINK
        https://github.com/AsBuiltReport/AsBuiltReport.Veeam.VBR
    #>
    [CmdletBinding()]
    [OutputType([System.Object[]])]

    param (
    )

    process {
        Write-PScriboMessage "Collecting Cloud Connect vCD Replica Resources information from $($VBRBackupServer)."
        try {

            $BackupCCvCDReplicaResourcesInfo = @()

            if ($CloudObjects = ($CloudTenants | Where-Object { $_.vCDReplicationResourcesEnabled }).vCDReplicationResource.OrganizationvDCOptions) {
                foreach ($CloudObject in $CloudObjects) {

                    $AditionalInfo = [PSCustomObject] [ordered] @{
                        'Used CPU' = switch ([string]::IsNullOrEmpty($CloudObject.UsedCPU)) {
                            $true { 'Unlimited' }
                            $false { "$([math]::Round($CloudObject.UsedCPU / 1000, 1)) Ghz" }
                            default { '--' }
                        }
                        'Used Memory' = switch ([string]::IsNullOrEmpty($CloudObject.UsedMemory)) {
                            $true { 'Unlimited' }
                            $false { ConvertTo-FileSizeString -Size (Convert-Size -From MB -To Bytes -Value $CloudObject.UsedMemory) -RoundUnits 2 }
                            default { '--' }
                        }
                        'Allocation Model' = switch ($CloudObject.AllocationModel) {
                            'AllocationPool' { 'Allocation Pool' }
                            'PayAsYouGo' { 'Pay As You Go' }
                            'ReservationPool' { 'Reservation Pool' }
                            default { 'Unknown' }
                        }
                        'Enabled' = switch ($CloudObject.Enabled) {
                            $true { 'Yes' }
                            $false { 'No' }
                            default { 'Unknown' }
                        }
                    }

                    $TempBackupCCvCDReplicaResourcesInfo = [PSCustomObject]@{
                        Name = $CloudObject.OrganizationvDCName
                        Label = Add-NodeIcon -Name $CloudObject.OrganizationvDCName -IconType 'VBR_Cloud_Connect_vCD' -Align 'Center' -AditionalInfo $AditionalInfo -ImagesObj $Images -IconDebug $IconDebug -FontSize 18 -FontBold -TableBackgroundColor $MainGraphBGColor -CellBackgroundColor $MainGraphBGColor -FontColor $Fontcolor
                        Id = $CloudObject.OrganizationvDCID
                        AditionalInfo = $AditionalInfo
                        WanAcceleration = & {
                            if ($CloudObject.WANAccelarationEnabled) {
                                if ($CloudObject.WANAccelerator.Name) {
                                    $WANName = if (Get-ValidateIP $CloudObject.WANAccelerator.Name) { "$($CloudObject.WANAccelerator.Name.toUpper())" } else { "$($CloudObject.WANAccelerator.Name.toUpper().split('.')[0])" }
                                    Get-AbrBackupWanAccelInfo | Where-Object { $_.Name -eq $WANName }
                                }
                            }
                        }
                    }

                    $BackupCCvCDReplicaResourcesInfo += $TempBackupCCvCDReplicaResourcesInfo
                }
            }

            return $BackupCCvCDReplicaResourcesInfo
        } catch {
            Write-PScriboMessage $_.Exception.Message
            return $BackupCCvCDReplicaResourcesInfo
        }
    }
    end {}
}