function Get-AbrVbrPluginjobConf {
    <#
    .SYNOPSIS
        Used by As Built Report to returns enterprise application plug-in jobs configuration created in Veeam Backup & Replication.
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
        Write-PScriboMessage "Discovering Veeam VBR Enterprise Plug-in jobs configuration from $System."
        $LocalizedData = $reportTranslate.GetAbrVbrPluginjobConf
        $AllBackupRepositories = @($BkRepositories) + @($BkRepositoriesScaleOuts)
        Show-AbrDebugExecutionTime -Start -TitleMessage 'Enterprise Plug-in Jobs Configuration'

        # Weekly or monthly schedule of full backups
        function Get-FullScheduleText ($Schedule) {
            if ($Schedule.ScheduleType -eq 'Monthly') {
                $Day = if ($Schedule.DayNumber -eq 'OnDay') { $Schedule.DayOfMonth } else { "$($Schedule.DayNumber) $($Schedule.DayOfWeek)" }
                $LocalizedData.MonthlyValue -f $Day, ($Schedule.SelectedMonths -join ', ')
            } else {
                $LocalizedData.WeeklyValue -f ($Schedule.SelectedDays -join ', ')
            }
        }

        # Adds the encryption best practice below a table
        function Add-EncryptionBestPractice ($Rows) {
            if ($HealthCheck.Jobs.BestPractice -and ($Rows | Where-Object { $_.$($LocalizedData.Encryption) -eq 'No' })) {
                Paragraph $LocalizedData.HealthCheck -Bold -Underline
                BlankLine
                Paragraph {
                    Text $LocalizedData.BestPractice -Bold
                    Text $LocalizedData.BestPracticeEncDesc
                }
                BlankLine
            }
        }
    }

    process {
        try {
            if ($ApplicationBkjobs -or $PluginBkjobs) {
                Section -Style Heading3 $LocalizedData.Heading {
                    Paragraph $LocalizedData.Paragraph
                    BlankLine
                    foreach ($Bkjob in $ApplicationBkjobs) {
                        try {
                            Section -Style Heading4 $($Bkjob.Name) {
                                $LastSession = $ApplicationBkjobSessions["$($Bkjob.Id)"]
                                $IsMongoDB = $Bkjob.ApplicationType -eq 'MongoDB'
                                #region Common Information
                                Section -Style NOTOCHeading5 -ExcludeFromTOC $LocalizedData.CommonInfoSection {
                                    try {
                                        $inObj = [ordered] @{
                                            $LocalizedData.Name = $Bkjob.Name
                                            $LocalizedData.Plugin = Get-AbrVbrPluginTypeName -Type $Bkjob.ApplicationType
                                            $LocalizedData.Description = $Bkjob.Description
                                            $LocalizedData.Repository = $Bkjob.BackupRepository.Name
                                            $LocalizedData.RetentionPolicy = if ($IsMongoDB) { $LocalizedData.DaysValue -f $Bkjob.RetentionPolicy } else { $Bkjob.RetentionPolicy }
                                            $LocalizedData.JobEnabled = $ApplicationBkjobEnabled["$($Bkjob.Id)"]
                                            $LocalizedData.LatestRun = $LastSession.CreationTime
                                            $LocalizedData.LatestResult = $LastSession.Result
                                        }
                                        $OutObj = [pscustomobject](ConvertTo-HashToYN $inObj)

                                        if ($HealthCheck.Jobs.Status) {
                                            $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Failed' } | Set-Style -Style Critical -Property $LocalizedData.LatestResult
                                            $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Warning' } | Set-Style -Style Warning -Property $LocalizedData.LatestResult
                                            $OutObj | Where-Object { $_.$($LocalizedData.JobEnabled) -eq 'No' } | Set-Style -Style Warning -Property $LocalizedData.JobEnabled
                                        }

                                        $TableParams = @{
                                            Name = "$($LocalizedData.CommonInfoTable) - $($Bkjob.Name)"
                                            List = $true
                                            ColumnWidths = 40, 60
                                        }
                                        if ($Report.ShowTableCaptions) {
                                            $TableParams['Caption'] = "- $($TableParams.Name)"
                                        }
                                        $OutObj | Table @TableParams
                                    } catch {
                                        Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs $($Bkjob.Name) Common Information Section: $($_.Exception.Message)"
                                    }
                                }
                                #endregion
                                #region Backup Objects
                                if ($Bkjob.BackupObject) {
                                    Section -Style NOTOCHeading5 -ExcludeFromTOC $LocalizedData.ObjectsSection {
                                        try {
                                            $OutObj = foreach ($Object in $Bkjob.BackupObject) {
                                                $LogBackup = $null
                                                $LogPeriod = $null
                                                if ($IsMongoDB) {
                                                    $LogOptions = $Bkjob.OplogProcessingOptions | Where-Object { $_.BackupObject.Id -eq $Object.Id } | Select-Object -First 1
                                                    $LogBackup = $LogOptions.OplogProcessingEnabled
                                                    $LogPeriod = $LogOptions.OplogBackupPeriod
                                                } else {
                                                    $DbOptions = $Bkjob.DatabaseProcessingOptions | Where-Object { $_.BackupObject.Id -eq $Object.Id } | Select-Object -First 1
                                                    if ($DbOptions.MSSQLProcessingOptions) {
                                                        $LogBackup = $DbOptions.MSSQLProcessingOptions.LogBackupEnabled
                                                        $LogPeriod = $DbOptions.MSSQLProcessingOptions.LogBackupPeriod
                                                    } elseif ($DbOptions.OracleRMANProcessingOptions) {
                                                        $LogPeriod = $DbOptions.OracleRMANProcessingOptions.ArchiveLogBackupPeriod
                                                    } elseif ($DbOptions.SAPOnOracleProcessingOptions) {
                                                        $LogPeriod = $DbOptions.SAPOnOracleProcessingOptions.ArchiveLogBackupPeriod
                                                    } elseif ($DbOptions.SAPHANAProcessingOptions) {
                                                        $LogPeriod = $DbOptions.SAPHANAProcessingOptions.RedoLogsBackupPeriod
                                                    }
                                                }
                                                $inObj = [ordered] @{
                                                    $LocalizedData.Name = $Object.Name
                                                    $LocalizedData.Type = if ($null -ne $Object.EntityType) { $Object.EntityType } else { $Object.Type }
                                                    $LocalizedData.Path = $Object.Path
                                                    $LocalizedData.LogBackup = $LogBackup
                                                    $LocalizedData.LogBackupPeriod = if ($LogPeriod -and $LogBackup -ne $false) { $LocalizedData.MinutesValue -f $LogPeriod }
                                                }
                                                [pscustomobject](ConvertTo-HashToYN $inObj)
                                            }

                                            $TableParams = @{
                                                Name = "$($LocalizedData.ObjectsTable) - $($Bkjob.Name)"
                                                List = $false
                                                ColumnWidths = 22, 14, 36, 13, 15
                                            }
                                            if ($Report.ShowTableCaptions) {
                                                $TableParams['Caption'] = "- $($TableParams.Name)"
                                            }
                                            $OutObj | Sort-Object -Property $LocalizedData.Name | Table @TableParams
                                        } catch {
                                            Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs $($Bkjob.Name) Backup Objects Section: $($_.Exception.Message)"
                                        }
                                    }
                                }
                                #endregion
                                #region Backup Options
                                Section -Style NOTOCHeading5 -ExcludeFromTOC $LocalizedData.BackupOptionsSection {
                                    try {
                                        if ($IsMongoDB) {
                                            $inObj = [ordered] @{
                                                $LocalizedData.SyntheticFull = if ($Bkjob.SyntheticFullOptions.Enabled) { Get-FullScheduleText $Bkjob.SyntheticFullOptions } else { 'False' }
                                                $LocalizedData.ActiveFull = if ($Bkjob.ActiveFullOptions.Enabled) { Get-FullScheduleText $Bkjob.ActiveFullOptions } else { 'False' }
                                                $LocalizedData.HealthCheckOption = if ($Bkjob.HealthCheckOptions.Enabled) { Get-FullScheduleText $Bkjob.HealthCheckOptions } else { 'False' }
                                                $LocalizedData.Compression = $Bkjob.StorageOptions.CompressionLevel
                                                $LocalizedData.StorageOptimization = $Bkjob.StorageOptions.StorageOptimizationType
                                                $LocalizedData.Encryption = $Bkjob.StorageOptions.EncryptionEnabled
                                                $LocalizedData.BackupFromPrimary = ($Bkjob.ProcessingOptions | Select-Object -First 1).AllowBackupFromPrimary
                                            }
                                        } else {
                                            # Only the options of the application type used by the policy are set
                                            $StorageOptions = $Bkjob.MSSQLStorageOptions, $Bkjob.OracleRMANStorageOptions, $Bkjob.SAPHANAStorageOptions, $Bkjob.SAPOnOracleStorageOptions | Where-Object { $_ } | Select-Object -First 1
                                            $PluginOptions = $Bkjob.MSSQLOptions, $Bkjob.OracleRMANOptions, $Bkjob.SAPHANAOptions, $Bkjob.SAPOnOracleOptions | Where-Object { $_ } | Select-Object -First 1
                                            $FullSchedule = [pscustomobject] @{
                                                ScheduleType = $Bkjob.BackupOptions.FullBackupScheduleType
                                                SelectedDays = $Bkjob.BackupOptions.SelectedDays
                                                DayNumber = $Bkjob.BackupOptions.DayNumber
                                                DayOfWeek = $Bkjob.BackupOptions.DayOfWeek
                                                DayOfMonth = $Bkjob.BackupOptions.DayOfMonth
                                                SelectedMonths = $Bkjob.BackupOptions.SelectedMonths
                                            }
                                            $inObj = [ordered] @{
                                                $LocalizedData.BackupMode = $Bkjob.BackupOptions.BackupMode
                                                $LocalizedData.FullBackup = Get-FullScheduleText $FullSchedule
                                                $LocalizedData.Compression = $StorageOptions.CompressionEnabled
                                                $LocalizedData.Encryption = $StorageOptions.EncryptionEnabled
                                                $LocalizedData.ParallelChannels = $PluginOptions.ParallelChannelsCount
                                            }
                                            if ($Bkjob.MSSQLOptions) {
                                                $inObj[$LocalizedData.LogChannels] = $Bkjob.MSSQLOptions.LogBackupChannelsCount
                                                $inObj[$LocalizedData.CopyOnly] = $Bkjob.MSSQLOptions.CopyOnlyBackupEnabled
                                            }
                                        }
                                        $OutObj = [pscustomobject](ConvertTo-HashToYN $inObj)

                                        if ($HealthCheck.Jobs.BestPractice) {
                                            $OutObj | Where-Object { $_.$($LocalizedData.Encryption) -eq 'No' } | Set-Style -Style Warning -Property $LocalizedData.Encryption
                                        }

                                        $TableParams = @{
                                            Name = "$($LocalizedData.BackupOptionsTable) - $($Bkjob.Name)"
                                            List = $true
                                            ColumnWidths = 40, 60
                                        }
                                        if ($Report.ShowTableCaptions) {
                                            $TableParams['Caption'] = "- $($TableParams.Name)"
                                        }
                                        $OutObj | Table @TableParams
                                        Add-EncryptionBestPractice $OutObj
                                    } catch {
                                        Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs $($Bkjob.Name) Backup Options Section: $($_.Exception.Message)"
                                    }
                                }
                                #endregion
                                #region GFS
                                $GFS = $Bkjob.GFSOptions
                                if ($GFS.WeeklyGFSEnabled -or $GFS.MonthlyGFSEnabled -or $GFS.YearlyGFSEnabled) {
                                    Section -Style NOTOCHeading5 -ExcludeFromTOC $LocalizedData.GFSSection {
                                        try {
                                            $inObj = [ordered] @{
                                                $LocalizedData.GFSWeekly = if ($GFS.WeeklyGFSEnabled) { $LocalizedData.GFSWeeklyValue -f $GFS.WeeklyOptions.RetentionPeriod, $GFS.WeeklyOptions.SelectedDay } else { 'False' }
                                                $LocalizedData.GFSMonthly = if ($GFS.MonthlyGFSEnabled) { $LocalizedData.GFSMonthlyValue -f $GFS.MonthlyOptions.RetentionPeriod, $GFS.MonthlyOptions.SelectedWeek } else { 'False' }
                                                $LocalizedData.GFSYearly = if ($GFS.YearlyGFSEnabled) { $LocalizedData.GFSYearlyValue -f $GFS.YearlyOptions.RetentionPeriod, $GFS.YearlyOptions.SelectedMonth } else { 'False' }
                                            }
                                            $OutObj = [pscustomobject](ConvertTo-HashToYN $inObj)

                                            $TableParams = @{
                                                Name = "$($LocalizedData.GFSTable) - $($Bkjob.Name)"
                                                List = $true
                                                ColumnWidths = 40, 60
                                            }
                                            if ($Report.ShowTableCaptions) {
                                                $TableParams['Caption'] = "- $($TableParams.Name)"
                                            }
                                            $OutObj | Table @TableParams
                                        } catch {
                                            Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs $($Bkjob.Name) GFS Section: $($_.Exception.Message)"
                                        }
                                    }
                                }
                                #endregion
                                #region Schedule
                                if ($Bkjob.ScheduleEnabled) {
                                    Section -Style NOTOCHeading5 -ExcludeFromTOC $LocalizedData.ScheduleSection {
                                        try {
                                            $Schedule = $Bkjob.ScheduleOptions
                                            # MongoDB policies use the property Type, all others ScheduleType
                                            $ScheduleType = if ($null -ne $Schedule.ScheduleType) { $Schedule.ScheduleType } else { $Schedule.Type }
                                            $StartTime = $null
                                            $ScheduleText = switch ("$ScheduleType") {
                                                'Daily' {
                                                    $StartTime = $Schedule.DailyOptions.Period
                                                    if ($Schedule.DailyOptions.Type -eq 'SelectedDays') { $Schedule.DailyOptions.DayOfWeek -join ', ' } else { $Schedule.DailyOptions.Type }
                                                }
                                                'Monthly' {
                                                    $StartTime = $Schedule.MonthlyOptions.Period
                                                    $Day = if ($Schedule.MonthlyOptions.DayNumberInMonth -eq 'OnDay') { $Schedule.MonthlyOptions.DayOfMonth } else { "$($Schedule.MonthlyOptions.DayNumberInMonth) $($Schedule.MonthlyOptions.DayOfWeek)" }
                                                    $LocalizedData.MonthlyValue -f $Day, ($Schedule.MonthlyOptions.Months -join ', ')
                                                }
                                                'Periodically' { $LocalizedData.PeriodicallyValue -f $Schedule.PeriodicallyOptions.FullPeriod, $Schedule.PeriodicallyOptions.PeriodicallyKind }
                                                'AfterJob' { $Schedule.Job.Name }
                                            }
                                            $inObj = [ordered] @{
                                                $LocalizedData.ScheduleType = $ScheduleType
                                                $LocalizedData.ScheduleOptions = $ScheduleText
                                                $LocalizedData.StartTime = if ($StartTime) { '{0:hh\:mm}' -f $StartTime }
                                                $LocalizedData.Retry = if ($Schedule.RetryEnabled) { $LocalizedData.RetryValue -f $Schedule.RetryCount, $Schedule.RetryTimeout } else { 'False' }
                                                $LocalizedData.BackupWindow = $Schedule.BackupTerminationWindowEnabled
                                            }
                                            $OutObj = [pscustomobject](ConvertTo-HashToYN $inObj)

                                            $TableParams = @{
                                                Name = "$($LocalizedData.ScheduleTable) - $($Bkjob.Name)"
                                                List = $true
                                                ColumnWidths = 40, 60
                                            }
                                            if ($Report.ShowTableCaptions) {
                                                $TableParams['Caption'] = "- $($TableParams.Name)"
                                            }
                                            $OutObj | Table @TableParams
                                        } catch {
                                            Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs $($Bkjob.Name) Schedule Section: $($_.Exception.Message)"
                                        }
                                    }
                                }
                                #endregion
                            }
                        } catch {
                            Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs $($Bkjob.Name) Section: $($_.Exception.Message)"
                        }
                    }
                    #region Standalone plug-ins
                    if ($StandaloneJobs = $PluginBkjobs | Where-Object { $_.Type -ne 'BackupCopy' }) {
                        Section -Style Heading4 $LocalizedData.StandaloneSection {
                            Paragraph $LocalizedData.StandaloneParagraph
                            BlankLine
                            try {
                                $OutObj = foreach ($Bkjob in $StandaloneJobs) {
                                    $inObj = [ordered] @{
                                        $LocalizedData.Name = $Bkjob.Name
                                        $LocalizedData.Plugin = Get-AbrVbrPluginTypeName -Type $Bkjob.PluginType
                                        $LocalizedData.Repository = ($AllBackupRepositories | Where-Object { $_.Id -eq $Bkjob.TargetRepositoryId }).Name
                                        $LocalizedData.LatestRun = $Bkjob.LastRun
                                        $LocalizedData.LatestResult = $Bkjob.LastResult
                                    }
                                    [pscustomobject](ConvertTo-HashToYN $inObj)
                                }

                                if ($HealthCheck.Jobs.Status) {
                                    $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Failed' } | Set-Style -Style Critical -Property $LocalizedData.LatestResult
                                    $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Warning' } | Set-Style -Style Warning -Property $LocalizedData.LatestResult
                                }

                                $TableParams = @{
                                    Name = "$($LocalizedData.StandaloneTable) - $VeeamBackupServer"
                                    List = $false
                                    ColumnWidths = 34, 17, 18, 18, 13
                                }
                                if ($Report.ShowTableCaptions) {
                                    $TableParams['Caption'] = "- $($TableParams.Name)"
                                }
                                $OutObj | Sort-Object -Property $LocalizedData.Name | Table @TableParams
                            } catch {
                                Write-PScriboMessage -IsWarning "Standalone Plug-in Jobs Section: $($_.Exception.Message)"
                            }
                        }
                    }
                    #endregion
                    #region Backup copy jobs
                    if ($CopyJobs = $PluginBkjobs | Where-Object { $_.Type -eq 'BackupCopy' }) {
                        Section -Style Heading4 $LocalizedData.BackupCopySection {
                            Paragraph $LocalizedData.BackupCopyParagraph
                            BlankLine
                            foreach ($Bkjob in $CopyJobs) {
                                Section -Style NOTOCHeading5 -ExcludeFromTOC $($Bkjob.Name) {
                                    try {
                                        $inObj = [ordered] @{
                                            $LocalizedData.Name = $Bkjob.Name
                                            $LocalizedData.Description = $Bkjob.Description
                                            $LocalizedData.SourceJobs = ($AllPluginBkjobs | Where-Object { $_.Id -in $Bkjob.SourceJobId }).Name -join ', '
                                            $LocalizedData.ExcludedJobs = ($AllPluginBkjobs | Where-Object { $_.Id -in $Bkjob.ExcludedJobId }).Name -join ', '
                                            $LocalizedData.SourceRepositories = ($AllBackupRepositories | Where-Object { $_.Id -in $Bkjob.SourceRepositoryId }).Name -join ', '
                                            $LocalizedData.Repository = ($AllBackupRepositories | Where-Object { $_.Id -eq $Bkjob.TargetRepositoryId }).Name
                                            $LocalizedData.RetentionPolicy = $LocalizedData.DaysValue -f $Bkjob.ApplicationDataRetention
                                            $LocalizedData.Compression = $Bkjob.StorageOptions.CompressionLevel
                                            $LocalizedData.Encryption = $Bkjob.StorageOptions.EncryptionEnabled
                                            $LocalizedData.JobEnabled = $Bkjob.IsEnabled
                                            $LocalizedData.LatestRun = $Bkjob.LastRun
                                            $LocalizedData.LatestResult = $Bkjob.LastResult
                                        }
                                        $OutObj = [pscustomobject](ConvertTo-HashToYN $inObj)

                                        if ($HealthCheck.Jobs.Status) {
                                            $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Failed' } | Set-Style -Style Critical -Property $LocalizedData.LatestResult
                                            $OutObj | Where-Object { $_.$($LocalizedData.LatestResult) -eq 'Warning' } | Set-Style -Style Warning -Property $LocalizedData.LatestResult
                                            $OutObj | Where-Object { $_.$($LocalizedData.JobEnabled) -eq 'No' } | Set-Style -Style Warning -Property $LocalizedData.JobEnabled
                                        }
                                        if ($HealthCheck.Jobs.BestPractice) {
                                            $OutObj | Where-Object { $_.$($LocalizedData.Encryption) -eq 'No' } | Set-Style -Style Warning -Property $LocalizedData.Encryption
                                        }

                                        $TableParams = @{
                                            Name = "$($LocalizedData.BackupCopyTable) - $($Bkjob.Name)"
                                            List = $true
                                            ColumnWidths = 40, 60
                                        }
                                        if ($Report.ShowTableCaptions) {
                                            $TableParams['Caption'] = "- $($TableParams.Name)"
                                        }
                                        $OutObj | Table @TableParams
                                        Add-EncryptionBestPractice $OutObj
                                    } catch {
                                        Write-PScriboMessage -IsWarning "Plug-in Backup Copy Jobs $($Bkjob.Name) Section: $($_.Exception.Message)"
                                    }
                                }
                            }
                        }
                    }
                    #endregion
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning "Enterprise Plug-in Jobs Configuration Section: $($_.Exception.Message)"
        }
    }
    end {
        Show-AbrDebugExecutionTime -End -TitleMessage 'Enterprise Plug-in Jobs Configuration'
    }

}
