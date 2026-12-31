function Get-AbrVbrPluginjob {
    <#
    .SYNOPSIS
        Used by As Built Report to returns enterprise application plug-in jobs created in Veeam Backup & Replication.
    .DESCRIPTION
        Documents the configuration of Veeam VBR in Word/HTML/Text formats using PScribo.
    .NOTES
        Version:        1.0.10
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
        Write-PScriboMessage "Discovering Veeam VBR Enterprise Plug-in jobs information from $System."
        $LocalizedData = $reportTranslate.GetAbrVbrPluginjob
        $AllBackupRepositories = @($BkRepositories) + @($BkRepositoriesScaleOuts)
        Show-AbrDebugExecutionTime -Start -TitleMessage 'Enterprise Plug-in Jobs'
    }

    process {
        try {
            if ($ApplicationBkjobs -or $PluginBkjobs) {
                Section -Style Heading3 $LocalizedData.Heading {
                    Paragraph $LocalizedData.Paragraph
                    BlankLine
                    $OutObj = @()
                    # Policies managed by the backup server
                    foreach ($Bkjob in $ApplicationBkjobs) {
                        try {
                            $inObj = [ordered] @{
                                $LocalizedData.Name = $Bkjob.Name
                                $LocalizedData.Plugin = Get-AbrVbrPluginTypeName -Type $Bkjob.ApplicationType
                                $LocalizedData.Type = $LocalizedData.Managed
                                $LocalizedData.Repository = $Bkjob.BackupRepository.Name
                                $LocalizedData.Status = switch ($ApplicationBkjobEnabled["$($Bkjob.Id)"]) {
                                    $true { $LocalizedData.Enabled }
                                    $false { $LocalizedData.Disabled }
                                }
                                $LocalizedData.LatestResult = $ApplicationBkjobSessions["$($Bkjob.Id)"].Result
                            }
                            $OutObj += [pscustomobject](ConvertTo-HashToYN $inObj)
                        } catch {
                            Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs $($Bkjob.Name) Section: $($_.Exception.Message)"
                        }
                    }
                    # Jobs created by standalone plug-ins and plug-in backup copy jobs
                    foreach ($Bkjob in $PluginBkjobs) {
                        try {
                            $inObj = [ordered] @{
                                $LocalizedData.Name = $Bkjob.Name
                                $LocalizedData.Plugin = Get-AbrVbrPluginTypeName -Type $Bkjob.PluginType
                                $LocalizedData.Type = switch ($Bkjob) {
                                    { $_.Type -eq 'BackupCopy' } { $LocalizedData.BackupCopy; break }
                                    { $_.IsStandalone -eq $false } { $LocalizedData.Managed; break }
                                    default { $LocalizedData.Standalone }
                                }
                                $LocalizedData.Repository = ($AllBackupRepositories | Where-Object { $_.Id -eq $Bkjob.TargetRepositoryId }).Name
                                $LocalizedData.Status = if ($Bkjob.IsEnabled) { $LocalizedData.Enabled } else { $LocalizedData.Disabled }
                                $LocalizedData.LatestResult = $Bkjob.LastResult
                            }
                            $OutObj += [pscustomobject](ConvertTo-HashToYN $inObj)
                        } catch {
                            Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs $($Bkjob.Name) Section: $($_.Exception.Message)"
                        }
                    }

                    if ($HealthCheck.Jobs.Status) {
                        $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Failed' } | Set-Style -Style Critical -Property $LocalizedData.LatestResult
                        $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Warning' } | Set-Style -Style Warning -Property $LocalizedData.LatestResult
                        $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Success' } | Set-Style -Style Ok -Property $LocalizedData.LatestResult
                        $OutObj | Where-Object { $_.$($LocalizedData.Status) -eq $LocalizedData.Disabled } | Set-Style -Style Warning -Property $LocalizedData.Status
                    }

                    $TableParams = @{
                        Name = "$($LocalizedData.TableHeading) - $VeeamBackupServer"
                        List = $false
                        ColumnWidths = 30, 16, 14, 18, 11, 11
                    }
                    if ($Report.ShowTableCaptions) {
                        $TableParams['Caption'] = "- $($TableParams.Name)"
                    }
                    if ($OutObj) {
                        $OutObj | Sort-Object -Property $LocalizedData.Name | Table @TableParams
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs Section: $($_.Exception.Message)"
        }
    }
    end {
        Show-AbrDebugExecutionTime -End -TitleMessage 'Enterprise Plug-in Jobs'
    }

}
