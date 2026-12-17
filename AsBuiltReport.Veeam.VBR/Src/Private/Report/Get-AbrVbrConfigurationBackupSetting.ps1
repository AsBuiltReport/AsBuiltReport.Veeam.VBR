
function Get-AbrVbrConfigurationBackupSetting {
    <#
    .SYNOPSIS
        Used by As Built Report to returns Configuration Backup settings on Veeam Backup & Replication.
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
        Write-PScriboMessage "Discovering Veeam VBR Configuration Backup settings information from $System."
        $LocalizedData = $reportTranslate.GetAbrVbrConfigurationBackupSetting
        Show-AbrDebugExecutionTime -Start -TitleMessage 'Configuration Backup'
    }

    process {
        try {
            if ($ConfigurationBackupJob) {
                Section -Style Heading4 $LocalizedData.Heading {
                    Paragraph $LocalizedData.Paragraph
                    BlankLine
                    $OutObj = @()
                    try {
                        if ($ConfigurationBackupJob.ScheduleOptions.Type -like 'Daily') {
                            $ScheduleOptions = $LocalizedData.DailyScheduleTemplate -f $ConfigurationBackupJob.ScheduleOptions.DailyOptions.Type, $ConfigurationBackupJob.ScheduleOptions.DailyOptions.Period, $ConfigurationBackupJob.ScheduleOptions.DailyOptions.DayOfWeek
                        } elseif ($ConfigurationBackupJob.ScheduleOptions.Type -like 'Monthly') {
                            $ScheduleOptions = $LocalizedData.MonthlyScheduleTemplate -f $ConfigurationBackupJob.ScheduleOptions.MonthlyOptions.Period, $ConfigurationBackupJob.ScheduleOptions.MonthlyOptions.DayNumberInMonth, $ConfigurationBackupJob.ScheduleOptions.MonthlyOptions.DayOfWeek, $ConfigurationBackupJob.ScheduleOptions.MonthlyOptions.DayOfMonth
                        }
                        $inObj = [ordered] @{
                            $LocalizedData.Name = $ConfigurationBackupJob.Name
                            $LocalizedData.RunJobAutomatically = $ConfigurationBackupJob.ScheduleOptions.Enabled
                            $LocalizedData.ScheduleType = $ConfigurationBackupJob.ScheduleOptions.Type
                            $LocalizedData.ScheduleOptions = $ScheduleOptions
                            $LocalizedData.RestorePointsToKeep = $ConfigurationBackupJob.RestorePointsToKeep
                            $LocalizedData.EncryptionEnabled = $ConfigurationBackupJob.EncryptionOptions
                            $LocalizedData.EncryptionKey = $ConfigurationBackupJob.EncryptionOptions.Key.Description
                            $LocalizedData.AdditionalAddress = $ConfigurationBackupJob.NotificationOptions.AdditionalAddress
                            $LocalizedData.EmailSubject = $ConfigurationBackupJob.NotificationOptions.NotificationSubject
                            $LocalizedData.NotifyOn = switch ($ConfigurationBackupJob.NotificationOptions.EnableAdditionalNotification) {
                                '' { '--'; break }
                                $Null { '--'; break }
                                default { $LocalizedData.NotifyOnTemplate -f $ConfigurationBackupJob.NotificationOptions.NotifyOnSuccess, $ConfigurationBackupJob.NotificationOptions.NotifyOnWarning, $ConfigurationBackupJob.NotificationOptions.NotifyOnError, $ConfigurationBackupJob.NotificationOptions.NotifyOnLastRetryOnly }
                            }
                            $LocalizedData.NextRun = $ConfigurationBackupJob.NextRun
                            $LocalizedData.Target = $ConfigurationBackupJob.Target
                            $LocalizedData.Enabled = $ConfigurationBackupJob.Enabled
                            $LocalizedData.LastResult = $ConfigurationBackupJob.LastResult
                        }
                        $OutObj += [pscustomobject](ConvertTo-HashToYN $inObj)
                    } catch {
                        Write-PScriboMessage -IsWarning "Configuration Backup Settings Section: $($_.Exception.Message)"
                    }

                    if ($HealthCheck.Infrastructure.Settings) {
                        $List = @()
                        $Num = 0
                        $OutObj | Where-Object { $_.$($LocalizedData.RunJobAutomatically) -like 'No' } | Set-Style -Style Warning -Property $LocalizedData.RunJobAutomatically
                        foreach ( $OBJ in ($OutObj | Where-Object { $_.$($LocalizedData.RunJobAutomatically) -like 'No' })) {
                            $Num++
                            $OBJ.$($LocalizedData.RunJobAutomatically) = $OBJ.$($LocalizedData.RunJobAutomatically) + " ($Num)"
                            $List += $LocalizedData.BP1
                        }

                        $OutObj | Where-Object { $_.$($LocalizedData.EncryptionEnabled) -like 'No' } | Set-Style -Style Warning -Property $LocalizedData.EncryptionEnabled
                        foreach ( $OBJ in ($OutObj | Where-Object { $_.$($LocalizedData.EncryptionEnabled) -like 'No' })) {
                            $Num++
                            $OBJ.$($LocalizedData.EncryptionEnabled) = $OBJ.$($LocalizedData.EncryptionEnabled) + " ($Num)"
                            $List += $LocalizedData.BP2
                        }

                        $OutObj | Where-Object { $_.$($LocalizedData.Enabled) -like 'No' } | Set-Style -Style Warning -Property $LocalizedData.Enabled
                        foreach ( $OBJ in ($OutObj | Where-Object { $_.$($LocalizedData.Enabled) -eq 'No' })) {
                            $Num++
                            $OBJ.$($LocalizedData.Enabled) = $OBJ.$($LocalizedData.Enabled) + " ($Num)"
                            $List += $LocalizedData.BP3
                        }

                        $OutObj | Where-Object { $_.$($LocalizedData.LastResult) -like 'Warning' } | Set-Style -Style Warning -Property $LocalizedData.LastResult
                        $OutObj | Where-Object { $_.$($LocalizedData.LastResult) -like 'Failed' } | Set-Style -Style Critical -Property $LocalizedData.LastResult
                    }

                    $TableParams = @{
                        Name = "$($LocalizedData.TableHeading) - $VeeamBackupServer"
                        List = $true
                        ColumnWidths = 40, 60
                    }
                    if ($Report.ShowTableCaptions) {
                        $TableParams['Caption'] = "- $($TableParams.Name)"
                    }
                    $OutObj | Table @TableParams
                    if ($HealthCheck.Infrastructure.BestPractice -and $List) {
                        Paragraph $LocalizedData.HealthCheck -Bold -Underline
                        BlankLine
                        Paragraph $LocalizedData.BestPractice -Bold
                        List -Item $List -Numbered
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning "Configuration Backup Section: $($_.Exception.Message)"
        }
    }
    end {
        Show-AbrDebugExecutionTime -End -TitleMessage 'Configuration Backup'
    }

}