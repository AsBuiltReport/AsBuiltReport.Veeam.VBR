using namespace GliderUI
using namespace GliderUI.Avalonia
using namespace GliderUI.Avalonia.Controls
using namespace GliderUI.Avalonia.Platform.Storage
using namespace GliderUI.Avalonia.Media

    # ── Task Scheduler Section ────────────────────────────────────────────────────

    # Server connection controls specific to the Schedule page
    $txtSchedServer = [TextBox]::new()
    $txtSchedServer.Width = 175
    $txtSchedServer.Watermark = 'Backup Server FQDN'
    $txtSchedServer.Text = $txtServer.Text

    $txtSchedPort = [TextBox]::new()
    $txtSchedPort.Text = $txtPort.Text
    $txtSchedPort.Width = 80
    $txtSchedPort.Watermark = 'port'

    $schedServerRow = [StackPanel]::new()
    $schedServerRow.Orientation = 'Horizontal'
    $schedServerRow.Spacing = 6
    $schedServerRow.Children.Add($txtSchedServer)
    $schedServerRow.Children.Add((New-InlineLabel 'Port'))
    $schedServerRow.Children.Add($txtSchedPort)

    $txtSchedUser = [TextBox]::new()
    $txtSchedUser.Width = 200
    $txtSchedUser.Watermark = 'username@domain'
    $txtSchedUser.Text = $txtUser.Text

    $txtSchedPass = [TextBox]::new()
    $txtSchedPass.Width = 200
    $txtSchedPass.Watermark = 'Password'
    try { $txtSchedPass.PasswordChar = [char]'●' } catch { Out-Null }

    # Shares the saved-connections JSON file with the Report and Export Diagrams pages.
    $cboSchedSavedConn = [ComboBox]::new()
    $cboSchedSavedConn.Width = 262

    $refreshSchedSavedConnCombo = {
        $cboSchedSavedConn.Items.Clear()
        foreach ($c in (& $loadSavedConns)) {
            $cboSchedSavedConn.Items.Add("$($c.Server):$($c.Port) ($($c.Username))") | Out-Null
        }
    }.GetNewClosure()
    & $refreshSchedSavedConnCombo

    $cboSchedSavedConn.AddSelectionChanged({
            $idx = $cboSchedSavedConn.SelectedIndex
            if ($idx -lt 0) { return }
            $conns = & $loadSavedConns
            if ($idx -ge $conns.Count) { return }
            $sel = $conns[$idx]
            $txtSchedServer.Text = $sel.Server
            $txtSchedPort.Text = [string]$sel.Port
            $txtSchedUser.Text = $sel.Username
            $txtSchedPass.Text = ''
        })

    $btnSchedSaveConn = [Button]::new()
    $btnSchedSaveConn.Content = '💾 Save Connection'
    $btnSchedSaveConn.AddClick({
            $srv = $txtSchedServer.Text.Trim()
            $prt = if ($txtSchedPort.Text -match '^\d+$') { [int]$txtSchedPort.Text } else { 443 }
            $usr = $txtSchedUser.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($srv) -or [string]::IsNullOrWhiteSpace($usr)) {
                $syncHash.lblConfigStatus.Text = '⚠ Enter Server and Username before saving a connection.'
                return
            }
            $conns = [System.Collections.ArrayList]@()
            foreach ($c in (& $loadSavedConns)) { $conns.Add($c) | Out-Null }
            $dup = $conns | Where-Object { $_.Server -eq $srv -and $_.Port -eq $prt -and $_.Username -eq $usr }
            if (-not $dup) {
                $conns.Add([PSCustomObject]@{ Server = $srv; Port = $prt; Username = $usr }) | Out-Null
                & $saveSavedConns -Connections @($conns)
                & $refreshSavedConnCombo
                $syncHash.lblConfigStatus.Text = "✅ Connection saved: $srv ($usr)"
            } else {
                $syncHash.lblConfigStatus.Text = "ℹ Connection already exists: $srv ($usr)"
            }
        })

    $btnSchedDeleteConn = [Button]::new()
    $btnSchedDeleteConn.Content = '🗑 Delete'
    $btnSchedDeleteConn.AddClick({
            $idx = $cboSchedSavedConn.SelectedIndex
            if ($idx -lt 0) {
                $syncHash.lblConfigStatus.Text = '⚠ Select a saved connection to delete.'
                return
            }
            $conns = [System.Collections.ArrayList]@()
            foreach ($c in (& $loadSavedConns)) { $conns.Add($c) | Out-Null }
            if ($idx -ge $conns.Count) { return }
            $removed = $conns[$idx]
            $conns.RemoveAt($idx)
            & $saveSavedConns -Connections @($conns)
            $cboSchedSavedConn.SelectedIndex = -1
            & $refreshSavedConnCombo
            $syncHash.lblConfigStatus.Text = "🗑 Deleted: $($removed.Server) ($($removed.Username))"
        })

    $schedSavedConnActionsRow = [StackPanel]::new()
    $schedSavedConnActionsRow.Orientation = 'Horizontal'
    $schedSavedConnActionsRow.Spacing = 6
    $schedSavedConnActionsRow.Children.Add($btnSchedSaveConn)
    $schedSavedConnActionsRow.Children.Add($btnSchedDeleteConn)

    # Config management controls specific to the Schedule page
    $txtSchedConfigPath = [TextBox]::new()
    $txtSchedConfigPath.Width = 298
    $txtSchedConfigPath.Watermark = 'Path to Veeam.VBR .json config'
    $txtSchedConfigPath.Text = $txtConfigPath.Text

    $btnBrowseSchedConfig = [Button]::new()
    $btnBrowseSchedConfig.Content = 'Browse…'
    $btnBrowseSchedConfig.AddClick({
            try {
                $btnBrowseSchedConfig.IsEnabled = $false
                $sp = [Window]::GetTopLevel($btnBrowseSchedConfig).StorageProvider
                if ($null -eq $sp) { return }
                $opts = [FilePickerOpenOptions]::new()
                $opts.Title = 'Select Veeam.VBR JSON File'
                $opts.AllowMultiple = $false
                $picked = $sp.OpenFilePickerAsync($opts).WaitForCompleted()
                if ($picked -and $picked.Count -gt 0) {
                    $txtSchedConfigPath.Text = $picked[0].Path.LocalPath
                    $txtConfigPath.Text = $picked[0].Path.LocalPath
                }
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Browse error: $_"
            } finally {
                $btnBrowseSchedConfig.IsEnabled = $true
            }
        })

    $schedConfigPathRow = [StackPanel]::new()
    $schedConfigPathRow.Orientation = 'Horizontal'
    $schedConfigPathRow.Spacing = 8
    $schedConfigPathRow.Children.Add($txtSchedConfigPath)
    $schedConfigPathRow.Children.Add($btnBrowseSchedConfig)

    $txtSchedAbrConfigPath = [TextBox]::new()
    $txtSchedAbrConfigPath.Width = 298
    $txtSchedAbrConfigPath.Watermark = 'Required: existing AsBuiltReport.json'
    $txtSchedAbrConfigPath.Text = $txtAbrConfigPath.Text

    $btnBrowseSchedAbrConfig = [Button]::new()
    $btnBrowseSchedAbrConfig.Content = 'Browse…'
    $btnBrowseSchedAbrConfig.AddClick({
            try {
                $btnBrowseSchedAbrConfig.IsEnabled = $false
                $sp = [Window]::GetTopLevel($btnBrowseSchedAbrConfig).StorageProvider
                if ($null -eq $sp) { return }
                $opts = [FilePickerOpenOptions]::new()
                $opts.Title = 'Select AsBuiltReport.json'
                $opts.AllowMultiple = $false
                $picked = $sp.OpenFilePickerAsync($opts).WaitForCompleted()
                if ($picked -and $picked.Count -gt 0) {
                    $txtSchedAbrConfigPath.Text = $picked[0].Path.LocalPath
                    $txtAbrConfigPath.Text = $picked[0].Path.LocalPath
                }
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Browse error: $_"
            } finally {
                $btnBrowseSchedAbrConfig.IsEnabled = $true
            }
        })

    $schedAbrConfigPathRow = [StackPanel]::new()
    $schedAbrConfigPathRow.Orientation = 'Horizontal'
    $schedAbrConfigPathRow.Spacing = 8
    $schedAbrConfigPathRow.Children.Add($txtSchedAbrConfigPath)
    $schedAbrConfigPathRow.Children.Add($btnBrowseSchedAbrConfig)

    $btnLoadSchedConfig = [Button]::new()
    $btnLoadSchedConfig.Content = '📂 Load VBR Config'
    $btnLoadSchedConfig.AddClick({
            $srcPath = $txtSchedConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($srcPath) -or -not (Test-Path $srcPath)) {
                $syncHash.lblConfigStatus.Text = '⚠ VBR config file not found.'
                return
            }
            try {
                $json = Get-Content -Path $srcPath -Raw -Encoding UTF8 | ConvertFrom-Json
                $txtConfigPath.Text = $srcPath
                if ($json.Report.Name) { $txtReportName.Text = $json.Report.Name }
                if ($json.Report.Language) {
                    for ($i = 0; $i -lt $cboLang.Items.Count; $i++) {
                        if ([string]$cboLang.Items[$i] -eq [string]$json.Report.Language) { $cboLang.SelectedIndex = $i; break }
                    }
                }
                if ($null -ne $json.Options.BackupServerPort) { $txtPort.Text = [string]$json.Options.BackupServerPort }
                if ($json.Options.ReportStyle) {
                    for ($i = 0; $i -lt $cboStyle.Items.Count; $i++) {
                        if ([string]$cboStyle.Items[$i] -eq [string]$json.Options.ReportStyle) { $cboStyle.SelectedIndex = $i; break }
                    }
                }
                if ($json.Options.DiagramTheme) {
                    for ($i = 0; $i -lt $cboDiagramTheme.Items.Count; $i++) {
                        if ([string]$cboDiagramTheme.Items[$i] -eq [string]$json.Options.DiagramTheme) { $cboDiagramTheme.SelectedIndex = $i; break }
                    }
                }
                if ($null -ne $json.Options.DiagramColumnSize) { $txtColSize.Text = [string]$json.Options.DiagramColumnSize }
                if ($null -ne $json.Options.EnableDiagrams) { $swDiagrams.IsChecked = [bool]$json.Options.EnableDiagrams }
                if ($null -ne $json.Options.ExportDiagrams) { $swExportDia.IsChecked = [bool]$json.Options.ExportDiagrams }
                if ($null -ne $json.Options.EnableHardwareInventory) { $swHWInv.IsChecked = [bool]$json.Options.EnableHardwareInventory }
                if ($null -ne $json.Options.NewIcons) { $swNewIcons.IsChecked = [bool]$json.Options.NewIcons }
                if ($null -ne $json.InfoLevel) {
                    $levelMap = [ordered]@{
                        Infrastructure = $json.InfoLevel.Infrastructure.BackupServer
                        Tape = $json.InfoLevel.Tape.Library
                        Inventory = $json.InfoLevel.Inventory.VI
                        Storage = $json.InfoLevel.Storage.ONTAP
                        Replication = $json.InfoLevel.Replication.Replica
                        CloudConnect = $json.InfoLevel.CloudConnect.Tenants
                        Jobs = $json.InfoLevel.Jobs.Backup
                    }
                    $comboMap = [ordered]@{
                        Infrastructure = $cboLvlInfrastructure
                        Tape = $cboLvlTape
                        Inventory = $cboLvlInventory
                        Storage = $cboLvlStorage
                        Replication = $cboLvlReplication
                        CloudConnect = $cboLvlCloudConnect
                        Jobs = $cboLvlJobs
                    }
                    foreach ($key in $levelMap.Keys) {
                        if ($null -ne $levelMap[$key]) {
                            $idx = [Math]::Max(0, [Math]::Min(3, [int]$levelMap[$key]))
                            $comboMap[$key].SelectedIndex = $idx
                        }
                    }
                }
                if ($null -ne $json.HealthCheck) {
                    $healthEnabled = $false
                    foreach ($category in $json.HealthCheck.PSObject.Properties) {
                        foreach ($setting in $category.Value.PSObject.Properties) {
                            if ($setting.Value -eq $true) { $healthEnabled = $true; break }
                        }
                        if ($healthEnabled) { break }
                    }
                    $swHealthChk.IsChecked = $healthEnabled
                }
                $syncHash.lblConfigStatus.Text = "✅ VBR config loaded: $(Split-Path $srcPath -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Load failed: $_"
            }
        })

    $btnSaveSchedConfig = [Button]::new()
    $btnSaveSchedConfig.Content = '💾 Save VBR Config'
    $btnSaveSchedConfig.AddClick({
            $destPath = $txtSchedConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($destPath)) {
                $syncHash.lblConfigStatus.Text = '⚠ Set a VBR config destination first.'
                return
            }
            try {
                function Get-SchedLevelVal ($cbo) { [int]([string]$cbo.SelectedItem).Substring(0, 1) }
                $parent = Split-Path $destPath -Parent
                if (-not [string]::IsNullOrEmpty($parent) -and -not (Test-Path $parent)) {
                    New-Item -Path $parent -ItemType Directory -Force | Out-Null
                }
                $configObj = Build-VbrConfigObject `
                    -ReportName ($txtReportName.Text.Trim()) `
                    -Style ([string]$cboStyle.SelectedItem) `
                    -Theme ([string]$cboDiagramTheme.SelectedItem) `
                    -Lang ([string]$cboLang.SelectedItem) `
                    -Port ([int]$txtSchedPort.Text) `
                    -ColSize ([int]$txtColSize.Text) `
                    -EnableDiagrams ([bool]$swDiagrams.IsChecked) `
                    -ExportDiagrams ([bool]$swExportDia.IsChecked) `
                    -HWInv ([bool]$swHWInv.IsChecked) `
                    -NewIcons ([bool]$swNewIcons.IsChecked) `
                    -HealthCheck ([bool]$swHealthChk.IsChecked) `
                    -LvlInfrastructure (Get-SchedLevelVal $cboLvlInfrastructure) `
                    -LvlTape (Get-SchedLevelVal $cboLvlTape) `
                    -LvlInventory (Get-SchedLevelVal $cboLvlInventory) `
                    -LvlStorage (Get-SchedLevelVal $cboLvlStorage) `
                    -LvlReplication (Get-SchedLevelVal $cboLvlReplication) `
                    -LvlCloudConnect (Get-SchedLevelVal $cboLvlCloudConnect) `
                    -LvlJobs (Get-SchedLevelVal $cboLvlJobs)
                $configObj | ConvertTo-Json -Depth 6 | Set-Content -Path $destPath -Encoding UTF8
                $txtConfigPath.Text = $destPath
                $syncHash.lblConfigStatus.Text = "✅ VBR config saved: $destPath"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Save failed: $_"
            }
        })

    $btnOpenSchedConfig = [Button]::new()
    $btnOpenSchedConfig.Content = '📝 Open VBR Config'
    $btnOpenSchedConfig.AddClick({
            $srcPath = $txtSchedConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($srcPath) -or -not (Test-Path $srcPath)) {
                $syncHash.lblConfigStatus.Text = '⚠ VBR config file not found.'
                return
            }
            try {
                Start-Process -FilePath $srcPath
                $syncHash.lblConfigStatus.Text = "📝 Opened: $(Split-Path $srcPath -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Could not open file: $_"
            }
        })

    $btnLoadSchedAbrConfig = [Button]::new()
    $btnLoadSchedAbrConfig.Content = '📂 Load ABR Config'
    $btnLoadSchedAbrConfig.AddClick({
            $src = $txtSchedAbrConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($src) -or -not (Test-Path $src)) {
                $syncHash.lblConfigStatus.Text = '⚠ AsBuiltReport config file not found.'
                return
            }
            try {
                $j = Get-Content -Path $src -Raw | ConvertFrom-Json -AsHashtable
                & $syncHash.loadAbrFields $j
                $txtAbrConfigPath.Text = $src
                $syncHash.lblConfigStatus.Text = "✅ ABR config loaded: $(Split-Path $src -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Load failed: $_"
            }
        })

    $btnSaveSchedAbrConfig = [Button]::new()
    $btnSaveSchedAbrConfig.Content = '💾 Save ABR Config'
    $btnSaveSchedAbrConfig.AddClick({
            $dest = $txtSchedAbrConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($dest)) {
                $syncHash.lblConfigStatus.Text = '⚠ Set an AsBuiltReport config destination first.'
                return
            }
            try {
                $validationError = & $syncHash.validateAbrRequired
                if ($null -ne $validationError) {
                    $syncHash.lblConfigStatus.Text = $validationError
                    return
                }
                $cfg = & $syncHash.buildAbrConfig
                $destDir = Split-Path $dest -Parent
                if (-not [string]::IsNullOrEmpty($destDir) -and -not (Test-Path $destDir)) {
                    New-Item -Path $destDir -ItemType Directory -Force | Out-Null
                }
                $cfg | ConvertTo-Json -Depth 4 | Set-Content -Path $dest -Encoding UTF8
                $txtAbrConfigPath.Text = $dest
                $syncHash.lblConfigStatus.Text = "✅ ABR config saved: $dest"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Save failed: $_"
            }
        })

    $btnOpenSchedAbrConfig = [Button]::new()
    $btnOpenSchedAbrConfig.Content = '📝 Open ABR Config'
    $btnOpenSchedAbrConfig.AddClick({
            $src = $txtSchedAbrConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($src) -or -not (Test-Path $src)) {
                $syncHash.lblConfigStatus.Text = '⚠ AsBuiltReport config file not found.'
                return
            }
            try {
                Start-Process -FilePath $src
                $syncHash.lblConfigStatus.Text = "📝 Opened: $(Split-Path $src -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Could not open file: $_"
            }
        })

    $schedVbrConfigActions = [StackPanel]::new()
    $schedVbrConfigActions.Orientation = 'Horizontal'
    $schedVbrConfigActions.Spacing = 6
    $schedVbrConfigActions.Children.Add($btnLoadSchedConfig)
    $schedVbrConfigActions.Children.Add($btnSaveSchedConfig)
    $schedVbrConfigActions.Children.Add($btnOpenSchedConfig)

    $schedAbrConfigActions = [StackPanel]::new()
    $schedAbrConfigActions.Orientation = 'Horizontal'
    $schedAbrConfigActions.Spacing = 6
    $schedAbrConfigActions.Children.Add($btnLoadSchedAbrConfig)
    $schedAbrConfigActions.Children.Add($btnSaveSchedAbrConfig)
    $schedAbrConfigActions.Children.Add($btnOpenSchedAbrConfig)

    # Script path
    $txtSchedScriptPath = [TextBox]::new()
    $txtSchedScriptPath.Width = 298
    $txtSchedScriptPath.Text = if ($IsWindows) {
        [System.IO.Path]::Combine($env:USERPROFILE, 'AsBuiltReport', 'AsBuiltReport-VBR.ps1')
    } else {
        [System.IO.Path]::Combine($env:HOME, 'AsBuiltReport', 'AsBuiltReport-VBR.ps1')
    }

    $btnBrowseSchedScript = [Button]::new()
    $btnBrowseSchedScript.Content = 'Browse…'
    $btnBrowseSchedScript.AddClick({
            try {
                $btnBrowseSchedScript.IsEnabled = $false
                $sp = [Window]::GetTopLevel($btnBrowseSchedScript).StorageProvider
                if ($null -eq $sp) { return }
                $opts = [FilePickerSaveOptions]::new()
                $opts.Title = 'Save Schedule Script As'
                $opts.SuggestedFileName = 'AsBuiltReport-VBR.ps1'
                $opts.DefaultExtension = 'ps1'
                $file = $sp.SaveFilePickerAsync($opts).WaitForCompleted()
                if ($null -ne $file) { $txtSchedScriptPath.Text = $file.Path.LocalPath }
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Browse error: $_"
            } finally {
                $btnBrowseSchedScript.IsEnabled = $true
            }
        })

    $schedScriptPathRow = [StackPanel]::new()
    $schedScriptPathRow.Orientation = 'Horizontal'
    $schedScriptPathRow.Spacing = 8
    $schedScriptPathRow.Children.Add($txtSchedScriptPath)
    $schedScriptPathRow.Children.Add($btnBrowseSchedScript)

    # Schedule frequency and day-of-week
    $cboSchedFrequency = [ComboBox]::new()
    $cboSchedFrequency.Width = 140
    @('Daily', 'Weekly', 'Every 4 Weeks') | ForEach-Object { $cboSchedFrequency.Items.Add($_) | Out-Null }
    $cboSchedFrequency.SelectedIndex = 1  # Weekly default

    $cboSchedDayOfWeek = [ComboBox]::new()
    $cboSchedDayOfWeek.Width = 140
    @('Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday') | ForEach-Object {
        $cboSchedDayOfWeek.Items.Add($_) | Out-Null
    }
    $cboSchedDayOfWeek.SelectedIndex = 0  # Sunday default

    # Day row — initially visible (default is Weekly)
    $schedDayRow = New-FormRow -Label 'Day of Week' -Control $cboSchedDayOfWeek -LabelWidth 165
    $schedDayRow.IsVisible = $true

    $cboSchedFrequency.AddSelectionChanged({
            $schedDayRow.IsVisible = ([string]$cboSchedFrequency.SelectedItem -eq 'Weekly')
        })

    # Start time, task name, run-as credentials
    $txtSchedTime = [TextBox]::new()
    $txtSchedTime.Width = 100
    $txtSchedTime.Text = '06:00'
    $txtSchedTime.Watermark = 'HH:mm'

    $txtSchedTaskName = [TextBox]::new()
    $txtSchedTaskName.Width = 200
    $txtSchedTaskName.Text = 'AsBuiltReport.VBR'

    $txtSchedRunAs = [TextBox]::new()
    $txtSchedRunAs.Width = 200
    $txtSchedRunAs.Watermark = 'DOMAIN\username or user@domain'
    try {
        $txtSchedRunAs.Text = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
    } catch {
        $txtSchedRunAs.Text = ''
    }

    $txtSchedTaskPass = [TextBox]::new()
    $txtSchedTaskPass.Width = 200
    $txtSchedTaskPass.Watermark = 'Windows account password (for task registration)'
    try { $txtSchedTaskPass.PasswordChar = [char]'●' } catch { Out-Null }

    # Options toggles
    $swSchedHighest = [ToggleSwitch]::new(); $swSchedHighest.IsChecked = $true
    $swSchedSendEmail = [ToggleSwitch]::new(); $swSchedSendEmail.IsChecked = $false
    $swSchedTimestamp = [ToggleSwitch]::new(); $swSchedTimestamp.IsChecked = $true

    # ── Export Script Button ──────────────────────────────────────────────────────
    $btnExportScript = [Button]::new()
    $btnExportScript.Content = '📜 Export Script'
    $btnExportScript.Margin = '0,0,8,0'
    $btnExportScript.AddClick({
            try {
                $btnExportScript.IsEnabled = $false

                if ($syncHash.IsBusy) {
                    $syncHash.lblConfigStatus.Text = '⚠ Another operation is already running. Please wait.'
                    return
                }

                $scriptPath = $txtSchedScriptPath.Text.Trim()
                if ([string]::IsNullOrWhiteSpace($scriptPath)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Set a script path before exporting.'
                    return
                }
                $abrCfg = $txtSchedAbrConfigPath.Text.Trim()
                if ([string]::IsNullOrWhiteSpace($abrCfg) -or -not (Test-Path -LiteralPath $abrCfg -PathType Leaf)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Select an existing AsBuiltReport.json before exporting the scheduled script.'
                    return
                }

                $srv = $txtSchedServer.Text.Trim()
                $prt = if ($txtSchedPort.Text -match '^\d+$') { [int]$txtSchedPort.Text } else { 443 }
                $usr = $txtSchedUser.Text.Trim()
                $pwds = $txtSchedPass.Text

                if ([string]::IsNullOrWhiteSpace($srv)) {
                    $syncHash.lblConfigStatus.Text = '⚠ VBR Server address is required.'
                    return
                }
                if ([string]::IsNullOrWhiteSpace($usr)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Username is required.'
                    return
                }
                if ([string]::IsNullOrWhiteSpace($pwds)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Enter the VBR password before exporting the script (it will be stored encrypted).'
                    return
                }

                # Derive encrypted-password XML path alongside the script
                $pwdXmlPath = [System.IO.Path]::ChangeExtension($scriptPath, 'xml')
                $scriptDir = Split-Path $scriptPath -Parent
                if (-not (Test-Path $scriptDir)) { New-Item -Path $scriptDir -ItemType Directory -Force | Out-Null }

                # Encrypt the VBR password with Windows DPAPI via Export-Clixml
                function ConvertTo-VbrGuiSecureString {
                    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'The value is read from the password control and immediately encrypted for DPAPI storage.', Scope = 'Function')]
                    param ([string]$Value)
                    ConvertTo-SecureString $Value -AsPlainText -Force
                }
                $secPwd = ConvertTo-VbrGuiSecureString -Value $pwds
                $secPwd | Export-Clixml -Path $pwdXmlPath

                # Collect current form values
                $outPath = $txtOutput.Text.Trim()
                $vbrCfg = $txtSchedConfigPath.Text.Trim()
                $txtConfigPath.Text = $vbrCfg
                $txtAbrConfigPath.Text = $abrCfg

                $fmts = @()
                if ($chkHTML.IsChecked -eq $true) { $fmts += "'Html'" }
                if ($chkWord.IsChecked -eq $true) { $fmts += "'Word'" }
                if ($chkText.IsChecked -eq $true) { $fmts += "'Text'" }
                if ($fmts.Count -eq 0) { $fmts = @("'Html'") }
                $fmtStr = $fmts -join ', '
                $addTs = [bool]$swSchedTimestamp.IsChecked
                $sendEmail = [bool]$swSchedSendEmail.IsChecked
                $genDate = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'

                # Build optional parameter lines
                $optLines = ''
                if (-not [string]::IsNullOrWhiteSpace($vbrCfg)) {
                    $optLines += "`n    ReportConfigFilePath  = '$vbrCfg'"
                }
                $optLines += "`n    AsBuiltConfigFilePath = '$abrCfg'"
                if ($addTs) { $optLines += "`n    Timestamp             = `$true" }
                if ($sendEmail) { $optLines += "`n    SendEmail             = `$true" }

                $scriptContent = @"
#Requires -Version 7.4
<#
.SYNOPSIS
    AsBuiltReport.Veeam.VBR — Automated Scheduled Report
.NOTES
    Generated : $genDate
    Target    : $srv (port $prt)
    User      : $usr

    SECURITY: Password.xml is encrypted with Windows DPAPI.
    It can only be decrypted on this machine by the same Windows account that exported it:
    '$($env:USERDOMAIN)\$($env:USERNAME)'.
    Ensure the scheduled task runs as that same Windows account, and do NOT copy Password.xml
    to another machine or user profile.
#>

# Import encrypted VBR credential (Windows DPAPI — tied to the exporting Windows account on this machine)
`$securePassword = Import-Clixml -Path '$pwdXmlPath'
`$vbrCredential  = [PSCredential]::new('$usr', `$securePassword)

# Import required modules
Import-Module AsBuiltReport.Core, AsBuiltReport.Chart, AsBuiltReport.Diagram, AsBuiltReport.Veeam.VBR -Force

# Report parameters
`$params = @{
    Report           = 'Veeam.VBR'
    Target           = '$srv'
    Username         = `$vbrCredential.UserName
    Password         = `$vbrCredential.GetNetworkCredential().Password
    Format           = @($fmtStr)
    OutputFolderPath = '$outPath'$optLines
}

New-AsBuiltReport @params
"@

                $scriptContent | Set-Content -Path $scriptPath -Encoding UTF8
                $syncHash.lblConfigStatus.Text = "✅ Script exported to $(Split-Path $scriptPath -Leaf)  |  Encrypted password: $(Split-Path $pwdXmlPath -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Export failed: $_"
            } finally {
                $btnExportScript.IsEnabled = $true
            }
        })

    # ── Register Task Button ──────────────────────────────────────────────────────
    $btnRegisterTask = [Button]::new()
    $btnRegisterTask.Content = '📅 Register Task'
    $btnRegisterTask.AddClick({
            try {
                $btnRegisterTask.IsEnabled = $false

                if ($syncHash.IsBusy) {
                    $syncHash.lblConfigStatus.Text = '⚠ Another operation is already running. Please wait.'
                    return
                }

                if (-not $IsWindows) {
                    $syncHash.lblConfigStatus.Text = '⚠ Windows Task Scheduler is only available on Windows.'
                    return
                }

                $scriptPath = $txtSchedScriptPath.Text.Trim()
                $taskName = $txtSchedTaskName.Text.Trim()
                $runAsUser = $txtSchedRunAs.Text.Trim()
                $runAsPass = $txtSchedTaskPass.Text
                $freq = [string]$cboSchedFrequency.SelectedItem
                $timeStr = $txtSchedTime.Text.Trim()
                $highest = [bool]$swSchedHighest.IsChecked

                if ([string]::IsNullOrWhiteSpace($scriptPath) -or -not (Test-Path -LiteralPath $scriptPath -PathType Leaf)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Scheduled script not found. Set a valid Script Path and click "📜 Export Script" before registering the task.'
                    return
                }
                $abrCfg = $txtSchedAbrConfigPath.Text.Trim()
                if ([string]::IsNullOrWhiteSpace($abrCfg) -or -not (Test-Path -LiteralPath $abrCfg -PathType Leaf)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Select an existing AsBuiltReport.json before registering the task, then export the scheduled script again.'
                    return
                }
                if ([string]::IsNullOrWhiteSpace($taskName)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Task name is required.'
                    return
                }
                if ([string]::IsNullOrWhiteSpace($runAsUser)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Run-as user is required.'
                    return
                }
                if ([string]::IsNullOrWhiteSpace($runAsPass)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Windows account password is required to register the task.'
                    return
                }
                if ($timeStr -notmatch '^\d{1,2}:\d{2}$') {
                    $syncHash.lblConfigStatus.Text = '⚠ Start time must be in HH:mm format (e.g. 06:00).'
                    return
                }

                $startTime = [datetime]::ParseExact($timeStr, 'H:mm', [System.Globalization.CultureInfo]::InvariantCulture)

                # Resolve pwsh.exe
                $pwshPath = (Get-Command pwsh -ErrorAction SilentlyContinue).Source
                if ([string]::IsNullOrWhiteSpace($pwshPath)) { $pwshPath = Join-Path $PSHOME 'pwsh.exe' }

                # Build trigger
                $trigger = switch ($freq) {
                    'Daily' { New-ScheduledTaskTrigger -Daily -At $startTime }
                    'Weekly' {
                        $day = [string]$cboSchedDayOfWeek.SelectedItem
                        New-ScheduledTaskTrigger -Weekly -DaysOfWeek $day -At $startTime
                    }
                    'Every 4 Weeks' {
                        $day = [string]$cboSchedDayOfWeek.SelectedItem
                        New-ScheduledTaskTrigger -Weekly -WeeksInterval 4 -DaysOfWeek $day -At $startTime
                    }
                    default { New-ScheduledTaskTrigger -Weekly -DaysOfWeek 'Sunday' -At $startTime }
                }

                $action = New-ScheduledTaskAction -Execute $pwshPath `
                    -Argument "-NonInteractive -NoProfile -ExecutionPolicy Bypass -File `"$scriptPath`""
                $settings = New-ScheduledTaskSettingsSet `
                    -ExecutionTimeLimit (New-TimeSpan -Hours 4) `
                    -RestartCount 0 `
                    -StartWhenAvailable

                $regParams = @{
                    TaskName = $taskName
                    Action = $action
                    Trigger = $trigger
                    Settings = $settings
                    Description = 'Automated AsBuiltReport.Veeam.VBR report — managed by GUI'
                    User = $runAsUser
                    Password = $runAsPass
                    Force = $true
                }
                if ($highest) { $regParams['RunLevel'] = 'Highest' }

                Register-ScheduledTask @regParams -ErrorAction Stop | Out-Null
                $registeredTask = Get-ScheduledTask -TaskName $taskName -ErrorAction Stop
                if ($null -eq $registeredTask) {
                    throw "Task Scheduler did not return the registered task '$taskName'."
                }
                $syncHash.lblConfigStatus.Text = "✅ Task '$taskName' registered — next run: $startTime ($freq)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Task registration failed: $($_.Exception.Message)"
            } finally {
                $btnRegisterTask.IsEnabled = $true
            }
        })

    # Schedule action buttons row
    $schedActionRow = [StackPanel]::new()
    $schedActionRow.Orientation = 'Horizontal'
    $schedActionRow.Margin = '0,10,0,0'
    $schedActionRow.Spacing = 8
    $schedActionRow.Children.Add($btnExportScript)
    $schedActionRow.Children.Add($btnRegisterTask)

    # Assemble scheduler inner panel
    $schedInnerPanel = [StackPanel]::new()
    $schedInnerPanel.Spacing = 2
    $schedInnerPanel.Margin = '4,4,4,8'
    $schedInnerPanel.Children.Add((New-SectionTitle '🔌 Server Connection'))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Saved Connections' -Control $cboSchedSavedConn -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'VBR Server' -Control $schedServerRow -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Username' -Control $txtSchedUser -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Password' -Control (New-PasswordRow $txtSchedPass) -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label '' -Control $schedSavedConnActionsRow -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-SectionTitle '🗂️ Config Management'))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Veeam VBR Config' -Control $schedConfigPathRow -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label '' -Control $schedVbrConfigActions -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label '* AsBuiltReport Config' -Control $schedAbrConfigPathRow -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label '' -Control $schedAbrConfigActions -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-SectionTitle '📜 Script'))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Script Path' -Control $schedScriptPathRow -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Add Timestamp' -Control $swSchedTimestamp -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Send Email' -Control $swSchedSendEmail -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-SectionTitle '🕐 Schedule'))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Frequency' -Control $cboSchedFrequency -LabelWidth 165))
    $schedInnerPanel.Children.Add($schedDayRow)
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Start Time (HH:mm)' -Control $txtSchedTime -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-SectionTitle '⚙️ Task Settings'))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Task Name' -Control $txtSchedTaskName -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Run As User' -Control $txtSchedRunAs -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'User Password' -Control (New-PasswordRow $txtSchedTaskPass) -LabelWidth 165))
    $schedInnerPanel.Children.Add((New-FormRow -Label 'Highest Privileges' -Control $swSchedHighest -LabelWidth 165))
    $schedInnerPanel.Children.Add($schedActionRow)


