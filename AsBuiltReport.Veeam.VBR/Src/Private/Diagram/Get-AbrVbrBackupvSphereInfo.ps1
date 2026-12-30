function Get-AbrBackupvSphereInfo {
    <#
    .SYNOPSIS
        Function to extract veeam backup & replication vsphere hypervisor information.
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

    param
    (

    )
    process {
        try {
            $HyObjs = $VbrManagedServers | Where-Object { $_.Type -eq 'VC' }
            $HyObjsInfo = @()
            if ($HyObjs) {
                foreach ($HyObj in $HyObjs) {
                    Write-Verbose -Message "Collecting vSphere HyperVisor information from $($HyObj.Name)."
                    try {
                        $ESXis = Invoke-FindVBRViEntityWithTimeout -Server $HyObj.Name -HostsAndClustersOnly | Where-Object { ($_.type -eq 'esx') }

                        $Rows = @{
                            IP = Get-AbrNodeIP -Hostname $HyObj.Info.DnsName
                            Version = switch ([string]::IsNullOrEmpty($HyObj.Info.Info)) {
                                $true { 'Unknown' }
                                default { try { $HyObj.info.Info.split(' ')[3] } catch { 'Unknown' } }
                            }
                        }

                        $TempHyObjsInfo = [PSCustomObject]@{
                            Name = $HyObj.Name
                            Label = Add-NodeIcon -Name $HyObj.Name -IconType 'VBR_vCenter_Server' -Align 'Center' -Rows $Rows -ImagesObj $Images -IconDebug $IconDebug -FontSize 18 -FontBold -TableBackgroundColor $MainGraphBGColor -CellBackgroundColor $MainGraphBGColor -FontColor $Fontcolor
                            AditionalInfo = $Rows
                            Childs = & {
                                $VIClusters = Invoke-FindVBRViEntityWithTimeout -Server $HyObj.Name -HostsAndClustersOnly | Where-Object { ($_.type -eq 'cluster') }

                                foreach ($Cluster in $VIClusters) {
                                    [PSCustomObject]@{
                                        Name = $Cluster.Name
                                        Label = Add-NodeIcon -Name $Cluster.Name -IconType 'VBR_vSphere_Cluster' -Align 'Center' -Rows $Rows -ImagesObj $Images -IconDebug $IconDebug -FontSize 18 -FontBold -TableBackgroundColor $MainGraphBGColor -CellBackgroundColor $MainGraphBGColor -FontColor $Fontcolor
                                        EsxiHost = foreach ($Esxi in $ESXis | Where-Object { $_.path -match $Cluster.Name }) {
                                            $Rows = @{
                                                IP = Get-AbrNodeIP -Hostname $Esxi.Info.DnsName
                                                Version = switch ([string]::IsNullOrEmpty($Esxi.Info.Info)) {
                                                    $true { 'Unknown' }
                                                    default { try { $Esxi.Info.Info.split(' ')[2] } catch { 'Unknown' } }
                                                }
                                            }
                                            [PSCustomObject]@{
                                                Name = $Esxi.Name
                                                Label = Add-NodeIcon -Name $Esxi.Name -IconType 'VBR_ESXi_Server' -Align 'Center' -Rows $Rows -ImagesObj $Images -IconDebug $IconDebug -FontSize 18 -FontBold -TableBackgroundColor $MainGraphBGColor -CellBackgroundColor $MainGraphBGColor -FontColor $Fontcolor
                                                AditionalInfo = $Rows
                                            }
                                        }
                                    }
                                }
                            }
                        }
                        $HyObjsInfo += $TempHyObjsInfo
                    } catch {
                        Write-Verbose -Message $_.Exception.Message
                    }
                }
            }

            return $HyObjsInfo
        } catch {
            Write-Verbose -Message $_.Exception.Message
        }
    }
    end {}
}