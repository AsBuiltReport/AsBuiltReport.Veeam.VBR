using namespace GliderUI
using namespace GliderUI.Avalonia
using namespace GliderUI.Avalonia.Controls
using namespace GliderUI.Avalonia.Platform.Storage
using namespace GliderUI.Avalonia.Media

    # ── Connection Controls ─────────────────────────────────────────────────────
    $txtServer = [TextBox]::new()
    $txtServer.Width = 175
    $txtServer.Watermark = 'Backup Server FQDN'

    $txtPort = [TextBox]::new()
    $txtPort.Text = '443'
    $txtPort.Width = 80
    $txtPort.Watermark = 'port'

    $serverRow = [StackPanel]::new()
    $serverRow.Orientation = 'Horizontal'
    $serverRow.Spacing = 6
    $serverRow.Children.Add($txtServer)
    $serverRow.Children.Add((New-InlineLabel 'Port'))
    $serverRow.Children.Add($txtPort)

    $txtUser = [TextBox]::new()
    $txtUser.Width = 200
    $txtUser.Watermark = 'username@domain'

    $txtPass = [TextBox]::new()
    $txtPass.Width = 200
    $txtPass.Watermark = 'Password'
    try { $txtPass.PasswordChar = [char]'●' } catch { Out-Null }

    # ── Saved Connections ─────────────────────────────────────────────────────────
    $savedConnPath = if ($IsWindows) {
        [System.IO.Path]::Combine($env:USERPROFILE, 'AsBuiltReport', 'VBR-SavedConnections.json')
    } else {
        [System.IO.Path]::Combine($env:HOME, 'AsBuiltReport', 'VBR-SavedConnections.json')
    }

    $loadSavedConns = {
        if (Test-Path $savedConnPath) {
            try {
                $raw = Get-Content -Path $savedConnPath -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($null -eq $raw) { return @() }
                return @($raw)
            } catch { return @() }
        }
        return @()
    }.GetNewClosure()

    $saveSavedConns = {
        param ([array]$Connections)
        $dir = Split-Path $savedConnPath -Parent
        if (-not (Test-Path $dir)) { New-Item -Path $dir -ItemType Directory -Force | Out-Null }
        if ($Connections.Count -eq 0) {
            '[]' | Set-Content -Path $savedConnPath -Encoding UTF8
        } else {
            $Connections | ConvertTo-Json -Depth 3 | Set-Content -Path $savedConnPath -Encoding UTF8
        }
    }.GetNewClosure()

    $cboSavedConn = [ComboBox]::new()
    $cboSavedConn.Width = 262

    $refreshSavedConnCombo = {
        $cboSavedConn.Items.Clear()
        foreach ($c in (& $loadSavedConns)) {
            $cboSavedConn.Items.Add("$($c.Server):$($c.Port) ($($c.Username))") | Out-Null
        }
    }.GetNewClosure()
    & $refreshSavedConnCombo

    $cboSavedConn.AddSelectionChanged({
            $idx = $cboSavedConn.SelectedIndex
            if ($idx -lt 0) { return }
            $conns = & $loadSavedConns
            if ($idx -ge $conns.Count) { return }
            $sel = $conns[$idx]
            $txtServer.Text = $sel.Server
            $txtPort.Text = [string]$sel.Port
            $txtUser.Text = $sel.Username
            $txtPass.Text = ''
        })

    $btnSaveConn = [Button]::new()
    $btnSaveConn.Content = '💾 Save Connection'
    $btnSaveConn.AddClick({
            $srv = $txtServer.Text.Trim()
            $prt = if ($txtPort.Text -match '^\d+$') { [int]$txtPort.Text } else { 443 }
            $usr = $txtUser.Text.Trim()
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

    $btnDeleteConn = [Button]::new()
    $btnDeleteConn.Content = '🗑 Delete'
    $btnDeleteConn.AddClick({
            $idx = $cboSavedConn.SelectedIndex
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
            $cboSavedConn.SelectedIndex = -1
            & $refreshSavedConnCombo
            $syncHash.lblConfigStatus.Text = "🗑 Deleted: $($removed.Server) ($($removed.Username))"
        })

    $savedConnActionsRow = [StackPanel]::new()
    $savedConnActionsRow.Orientation = 'Horizontal'
    $savedConnActionsRow.Spacing = 6
    $savedConnActionsRow.Children.Add($btnSaveConn)
    $savedConnActionsRow.Children.Add($btnDeleteConn)

    # ── Output Controls ─────────────────────────────────────────────────────────
    $chkHTML = [CheckBox]::new(); $chkHTML.Content = 'HTML'; $chkHTML.IsChecked = $true
    $chkWord = [CheckBox]::new(); $chkWord.Content = 'Word'; $chkWord.IsChecked = $false
    $chkText = [CheckBox]::new(); $chkText.Content = 'Text'; $chkText.IsChecked = $false

    $fmtPanel = [StackPanel]::new()
    $fmtPanel.Orientation = 'Horizontal'
    $fmtPanel.Spacing = 20
    $fmtPanel.Children.Add($chkHTML)
    $fmtPanel.Children.Add($chkWord)
    $fmtPanel.Children.Add($chkText)

    $txtOutput = [TextBox]::new()
    $txtOutput.Width = 240
    $txtOutput.Text = if ($IsWindows) {
        [System.IO.Path]::Combine(
            [System.IO.Path]::Combine($env:USERPROFILE, 'Documents', 'AsBuiltReport'))
    } else {
        [System.IO.Path]::Combine(
            [System.IO.Path]::Combine($env:HOME, 'AsBuiltReport'))
    }

    $btnBrowse = [Button]::new()
    $btnBrowse.Content = 'Browse…'
    $btnBrowse.AddClick({
            try {
                $btnBrowse.IsEnabled = $false
                $storageProvider = [Window]::GetTopLevel($btnBrowse).StorageProvider
                if ($null -eq $storageProvider) {
                    Write-Host 'Storage provider not available.' -ForegroundColor Yellow
                    return
                }
                $options = [FolderPickerOpenOptions]::new()
                $options.Title = 'Select Output Folder Path'
                $folders = $storageProvider.OpenFolderPickerAsync($options).WaitForCompleted()
                if ($folders -and $folders.Count -gt 0) {
                    $txtOutput.Text = $folders[0].Path.LocalPath
                }
            } catch {
                Write-Host "Folder picker error: $_" -ForegroundColor Red
            } finally {
                $btnBrowse.IsEnabled = $true
            }
        })

    $outputPathRow = [StackPanel]::new()
    $outputPathRow.Orientation = 'Horizontal'
    $outputPathRow.Spacing = 8
    $outputPathRow.Children.Add($txtOutput)
    $outputPathRow.Children.Add($btnBrowse)

    $cboStyle = [ComboBox]::new()
    $cboStyle.Width = 120
    $cboStyle.Items.Add('Veeam') | Out-Null
    $cboStyle.Items.Add('Default') | Out-Null
    $cboStyle.SelectedIndex = 0

    $cboLang = [ComboBox]::new()
    $cboLang.Width = 100
    $cboLang.Items.Add('en-US') | Out-Null
    $cboLang.Items.Add('es-ES') | Out-Null
    $cboLang.SelectedIndex = 0

    $styleRow = [StackPanel]::new()
    $styleRow.Orientation = 'Horizontal'
    $styleRow.Spacing = 8
    $styleRow.Children.Add($cboStyle)
    $styleRow.Children.Add((New-InlineLabel 'Language'))
    $styleRow.Children.Add($cboLang)

    # ── Report Name ─────────────────────────────────────────────────────────────
    $txtReportName = [TextBox]::new()
    $txtReportName.Width = 300
    $txtReportName.Text = 'Veeam VBR As-Built Report'
    $txtReportName.Watermark = 'Output filename (without extension)'

    # ── Options Controls ────────────────────────────────────────────────────────
    $swDiagrams = [ToggleSwitch]::new(); $swDiagrams.IsChecked = $true
    $swExportDia = [ToggleSwitch]::new(); $swExportDia.IsChecked = $true
    $swHWInv = [ToggleSwitch]::new(); $swHWInv.IsChecked = $false
    $swNewIcons = [ToggleSwitch]::new(); $swNewIcons.IsChecked = $true
    $swHealthChk = [ToggleSwitch]::new(); $swHealthChk.IsChecked = $false
    $swTimestamp = [ToggleSwitch]::new(); $swTimestamp.IsChecked = $false

    $txtColSize = [TextBox]::new()
    $txtColSize.Text = '3'
    $txtColSize.Width = 80
    $txtColSize.Watermark = 'columns'

    $cboDiagramTheme = [ComboBox]::new()
    $cboDiagramTheme.Width = 120
    @('White', 'Black', 'Neon') | ForEach-Object { $cboDiagramTheme.Items.Add($_) | Out-Null }
    $cboDiagramTheme.SelectedIndex = 0

    # ── InfoLevel Controls ───────────────────────────────────────────────────────
    function New-LevelCombo {
        [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This function builds a GUI control.', Scope = 'Function')]
        param()
        $cbo = [ComboBox]::new()
        $cbo.Width = 160
        @('0 - Off', '1 - Enabled', '2 - Adv Summary', '3 - Detailed') | ForEach-Object { $cbo.Items.Add($_) | Out-Null }
        $cbo.SelectedIndex = 1
        return $cbo
    }

    $cboLvlInfrastructure = New-LevelCombo
    $cboLvlTape = New-LevelCombo
    $cboLvlInventory = New-LevelCombo
    $cboLvlStorage = New-LevelCombo
    $cboLvlReplication = New-LevelCombo
    $cboLvlCloudConnect = New-LevelCombo
    $cboLvlJobs = New-LevelCombo

    # ── Progress Bar & Log ──────────────────────────────────────────────────────
    $progressBar = [ProgressBar]::new()
    $progressBar.IsIndeterminate = $true
    $progressBar.IsVisible = $false
    $progressBar.Margin = '0,8,0,4'
    $syncHash.progressBar = $progressBar

    $txtLog = [TextBox]::new()
    $txtLog.IsReadOnly = $true
    $txtLog.AcceptsReturn = $true
    $txtLog.Height = 220
    $txtLog.FontSize = 16
    $txtLog.TextWrapping = 'Wrap'
    $txtLog.Watermark = 'Output log will appear here…'
    try { $txtLog.FontFamily = 'Consolas,Courier New,Monospace' } catch { Out-Null }
    $syncHash.txtLog = $txtLog

    $chkVerbose = [CheckBox]::new()
    $chkVerbose.Content = '🔍Verbose'
    $chkVerbose.IsChecked = $false
    $chkVerbose.HorizontalAlignment = 'Right'
    $chkVerbose.VerticalAlignment = 'Center'
    $chkVerbose.Margin = '0,0,8,0'
    $syncHash.chkVerbose = $chkVerbose

    # ── Action Buttons ──────────────────────────────────────────────────────────
    $btnCancel = [Button]::new()
    $btnCancel.Content = '✕ Cancel'
    $btnCancel.IsVisible = $false
    $btnCancel.Margin = '0,0,0,0'
    $btnCancel.AddClick({
            $syncHash.CancelRequested = $true
            $rps = $syncHash.reportPS
            if ($null -ne $rps) { $rps.Stop() }
        })
    $syncHash.btnCancel = $btnCancel

    $btnExportLog = [Button]::new()
    $btnExportLog.Content = '💾 Export Log'
    $btnExportLog.Margin = '0,0,0,0'
    $btnExportLog.AddClick({
            try {
                $btnExportLog.IsEnabled = $false
                $logText = $syncHash.txtLog.Text
                if ([string]::IsNullOrWhiteSpace($logText)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Log is empty — nothing to export.'
                    return
                }
                $storageProvider = [Window]::GetTopLevel($btnExportLog).StorageProvider
                if ($null -eq $storageProvider) { return }
                $saveOpts = [FilePickerSaveOptions]::new()
                $saveOpts.Title = 'Export Output Log'
                $saveOpts.SuggestedFileName = "VBR-AsBuiltReport-$(Get-Date -Format 'yyyyMMdd-HHmmss').log"
                $file = $storageProvider.SaveFilePickerAsync($saveOpts).WaitForCompleted()
                if ($null -ne $file) {
                    $logText | Set-Content -Path $file.Path.LocalPath -Encoding UTF8
                    $syncHash.lblConfigStatus.Text = "✅ Log exported: $(Split-Path $file.Path.LocalPath -Leaf)"
                }
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Log export failed: $_"
            } finally {
                $btnExportLog.IsEnabled = $true
            }
        })

    $btnGenerate = [Button]::new()
    $btnGenerate.Content = '▶ Generate Report'
    $btnGenerate.HorizontalAlignment = 'Stretch'
    $btnGenerate.HorizontalContentAlignment = 'Center'
    $btnGenerate.FontSize = 14
    $btnGenerate.FontWeight = 'SemiBold'
    $btnGenerate.Margin = '0,22,0,0'
    $btnGenerate.Classes.Add('accent')
    $syncHash.btnGenerate = $btnGenerate

    # ── Generate Callback (PS7 background runspace — no child process needed) ───
    $generateCallback = [EventCallback]::new()
    $generateCallback.RunspaceMode = 'RunspacePoolAsyncUI'
    $generateCallback.DisabledControlsWhileProcessing = $btnGenerate

    $generateCallback.ArgumentList = @{
        SyncHash = $syncHash
        Server = $txtServer
        Port = $txtPort
        Username = $txtUser
        Password = $txtPass
        ReportName = $txtReportName
        OutPath = $txtOutput
        FmtHTML = $chkHTML
        FmtWord = $chkWord
        FmtText = $chkText
        Style = $cboStyle
        Lang = $cboLang
        DiagColSize = $txtColSize
        DiagramTheme = $cboDiagramTheme
        Diagrams = $swDiagrams
        ExportDia = $swExportDia
        HWInv = $swHWInv
        NewIcons = $swNewIcons
        HealthChk = $swHealthChk
        Timestamp = $swTimestamp
        LvlInfrastructure = $cboLvlInfrastructure
        LvlTape = $cboLvlTape
        LvlInventory = $cboLvlInventory
        LvlStorage = $cboLvlStorage
        LvlReplication = $cboLvlReplication
        LvlCloudConnect = $cboLvlCloudConnect
        LvlJobs = $cboLvlJobs
        Verbose = $chkVerbose
    }

    $generateCallback.ScriptBlock = {
        param ($ui)

        $sh = $ui.SyncHash
        if ($sh.IsBusy) {
            $sh.lblConfigStatus.Text = '⚠ Another operation is already running. Please wait.'
            return
        }
        $sh.IsBusy = $true
        $sh.CancelRequested = $false
        $sh.progressBar.IsVisible = $true
        $sh.btnCancel.IsVisible = $true
        $sh.txtLog.Text = ''

        # Enable New-AsBuiltReport verbose output if the checkbox is checked in the UI.
        $verboseEnabled = $ui.Verbose.IsChecked -eq $true
        function Write-Logging ([string]$Msg, [string]$Level = '', [bool]$AddTimestamp = $false) {
            $ts = Get-Date -Format 'HH:mm:ss'
            if ($Level -eq '') {
                if ($AddTimestamp) {
                    $sh.txtLog.Text += "[$ts] $Msg`n"
                } else {
                    $sh.txtLog.Text += "$Msg`n"
                }
            } else {
                if ($AddTimestamp) {
                    $sh.txtLog.Text += "[$ts][$Level] $Msg`n"
                } else {
                    $sh.txtLog.Text += "[$Level] $Msg`n"
                }
            }
            $sh.txtLog.CaretIndex = $sh.txtLog.Text.Length
        }

        function Build-VbrConfigObject {
            param (
                [string]$ReportName, [string]$Style, [string]$Lang,
                [int]$Port, [string]$Theme, [int]$ColSize,
                [bool]$EnableDiagrams, [bool]$ExportDiagrams, [bool]$HWInv,
                [bool]$NewIcons, [bool]$HealthCheck,
                [int]$LvlInfrastructure, [int]$LvlTape, [int]$LvlInventory,
                [int]$LvlStorage, [int]$LvlReplication, [int]$LvlCloudConnect, [int]$LvlJobs
            )
            return [ordered]@{
                Report = [ordered]@{
                    Name = $ReportName
                    Version = '1.0'
                    Status = 'Released'
                    Language = $Lang
                    ShowCoverPageImage = $true
                    ShowTableOfContents = $true
                    ShowHeaderFooter = $true
                    ShowTableCaptions = $true
                }
                Options = [ordered]@{
                    ReportStyle = $Style
                    BackupServerPort = $Port
                    EnableDiagrams = $EnableDiagrams
                    ExportDiagrams = $ExportDiagrams
                    EnableHardwareInventory = $HWInv
                    DiagramTheme = $Theme
                    DiagramColumnSize = $ColSize
                    DiagramType = [ordered]@{
                        CloudConnect = $true
                        CloudConnectTenant = $true
                        Infrastructure = $true
                        FileProxy = $true
                        HyperVProxy = $true
                        Repository = $true
                        Sobr = $true
                        Tape = $true
                        ProtectedGroup = $true
                        vSphereProxy = $true
                        WanAccelerator = $true
                        HACluster = $true
                    }
                    NewIcons = $NewIcons
                    EnableDiagramDebug = $false
                    DiagramWaterMark = ''
                    ExportDiagramsFormat = @('pdf')
                    EnableDiagramSignature = $false
                    SignatureAuthorName = ''
                    SignatureCompanyName = ''
                    PSDefaultAuthentication = 'Default'
                    RoundUnits = 1
                    UpdateCheck = $true
                    IsLocalServer = $false
                    ShowExecutionTime = $false
                }
                InfoLevel = [ordered]@{
                    Infrastructure = [ordered]@{
                        BackupServer = $LvlInfrastructure
                        BR = $LvlInfrastructure
                        Licenses = $LvlInfrastructure
                        Proxy = $LvlInfrastructure
                        Settings = $LvlInfrastructure
                        SOBR = $LvlInfrastructure
                        ServiceProvider = $LvlInfrastructure
                        SureBackup = $LvlInfrastructure
                        WANAccel = $LvlInfrastructure
                    }
                    Tape = [ordered]@{ Library = $LvlTape; MediaPool = $LvlTape
                        NDMP = $LvlTape; Server = $LvlTape; Vault = $LvlTape
                    }
                    Inventory = [ordered]@{ EntraID = $LvlInventory; FileShare = $LvlInventory; Nutanix = $LvlInventory; PHY = $LvlInventory; VI = $LvlInventory }
                    Storage = [ordered]@{ ISILON = $LvlStorage; ONTAP = $LvlStorage }
                    Replication = [ordered]@{ FailoverPlan = $LvlReplication; Replica = $LvlReplication }
                    CloudConnect = [ordered]@{
                        BackupStorage = $LvlCloudConnect; Certificate = $LvlCloudConnect
                        CloudGateway = $LvlCloudConnect; GatewayPools = $LvlCloudConnect
                        PublicIP = $LvlCloudConnect; ReplicaResources = $LvlCloudConnect
                        Tenants = $LvlCloudConnect
                    }
                    Jobs = [ordered]@{
                        Agent = $LvlJobs; Backup = $LvlJobs; BackupCopy = $LvlJobs
                        CDP = $LvlJobs; EntraID = $LvlJobs; FileShare = $LvlJobs; Nutanix = $LvlJobs; Plugin = $LvlJobs
                        Surebackup = $LvlJobs; Replication = $LvlReplication; Restores = 0; Tape = $LvlTape
                    }
                }
                HealthCheck = [ordered]@{
                    Infrastructure = [ordered]@{
                        BackupServer = $HealthCheck; Proxy = $HealthCheck; Settings = $HealthCheck
                        BR = $HealthCheck; SOBR = $HealthCheck; Server = $HealthCheck
                        Status = $HealthCheck; BestPractice = $HealthCheck
                    }
                    Tape = [ordered]@{ Status = $HealthCheck; BestPractice = $HealthCheck }
                    Replication = [ordered]@{ Status = $HealthCheck; BestPractice = $HealthCheck }
                    Security = [ordered]@{ BestPractice = $HealthCheck }
                    CloudConnect = [ordered]@{
                        Tenants = $HealthCheck; BackupStorage = $HealthCheck
                        ReplicaResources = $HealthCheck; BestPractice = $HealthCheck
                    }
                    Jobs = [ordered]@{ Status = $HealthCheck; BestPractice = $HealthCheck }
                }
            }
        }

        # ── Collect values ───────────────────────────────────────────────────────
        $server = $ui.Server.Text.Trim()
        $port = if ($ui.Port.Text -match '^\d+$') { [int]$ui.Port.Text } else { 443 }
        $username = $ui.Username.Text.Trim()
        $password = $ui.Password.Text
        $reportName = $ui.ReportName.Text.Trim()
        $outPath = $ui.OutPath.Text.Trim()
        $style = [string]$ui.Style.SelectedItem
        $lang = [string]$ui.Lang.SelectedItem
        $colSize = if ($ui.DiagColSize.Text -match '^\d+$') { [int]$ui.DiagColSize.Text } else { 3 }
        $configPath = $ui.ConfigPath.Text.Trim()
        $abrConfigPath = $ui.AbrConfigPath.Text.Trim()

        $formats = @()
        if ($ui.FmtHTML.IsChecked -eq $true) { $formats += 'Html' }
        if ($ui.FmtWord.IsChecked -eq $true) { $formats += 'Word' }
        if ($ui.FmtText.IsChecked -eq $true) { $formats += 'Text' }
        if ($formats.Count -eq 0) { $formats = @('Html') }

        $enableDiagrams = [bool]$ui.Diagrams.IsChecked
        $exportDiagrams = [bool]$ui.ExportDia.IsChecked
        $hwInventory = [bool]$ui.HWInv.IsChecked
        $newIcons = [bool]$ui.NewIcons.IsChecked
        $healthCheck = [bool]$ui.HealthChk.IsChecked
        $addTimestamp = [bool]$ui.Timestamp.IsChecked

        # Parse InfoLevel (first char = number)
        $lvlInfrastructure = [int]([string]$ui.LvlInfrastructure.SelectedItem).Substring(0, 1)
        $lvlTape = [int]([string]$ui.LvlTape.SelectedItem).Substring(0, 1)
        $lvlInventory = [int]([string]$ui.LvlInventory.SelectedItem).Substring(0, 1)
        $lvlStorage = [int]([string]$ui.LvlStorage.SelectedItem).Substring(0, 1)
        $lvlReplication = [int]([string]$ui.LvlReplication.SelectedItem).Substring(0, 1)
        $lvlCloudConnect = [int]([string]$ui.LvlCloudConnect.SelectedItem).Substring(0, 1)
        $lvlJobs = [int]([string]$ui.LvlJobs.SelectedItem).Substring(0, 1)

        # ── Validation ───────────────────────────────────────────────────────────
        if ([string]::IsNullOrWhiteSpace($server)) {
            Write-Logging 'VBR Server address is required.' 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.btnCancel.IsVisible = $false; $sh.IsBusy = $false; return
        }
        if ([string]::IsNullOrWhiteSpace($username)) {
            Write-Logging 'Username is required.' 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.btnCancel.IsVisible = $false; $sh.IsBusy = $false; return
        }
        if ([string]::IsNullOrWhiteSpace($password)) {
            Write-Logging 'Password is required.' 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.btnCancel.IsVisible = $false; $sh.IsBusy = $false; return
        }
        if ([string]::IsNullOrWhiteSpace($outPath)) {
            $outPath = if ($IsWindows) {
                [System.IO.Path]::Combine(
                    [System.IO.Path]::Combine($env:USERPROFILE, 'Documents', 'AsBuiltReport'))
            } else {
                [System.IO.Path]::Combine(
                    [System.IO.Path]::Combine($env:HOME, 'AsBuiltReport'))
            }
        }
        if (-not (Test-Path $outPath)) {
            New-Item -Path $outPath -ItemType Directory -Force | Out-Null
            Write-Logging "Created output folder: $outPath"
        }
        if ([string]::IsNullOrWhiteSpace($reportName)) { $reportName = 'Veeam VBR As-Built Report' }
        if ([string]::IsNullOrWhiteSpace($abrConfigPath)) {
            Write-Logging 'AsBuiltReport config file path is required. Use the "⚙️ AsBuiltReport Global Settings" section to create one, then set the path above.' 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.btnCancel.IsVisible = $false; $sh.IsBusy = $false; return
        }
        if (-not (Test-Path $abrConfigPath)) {
            Write-Logging "AsBuiltReport config file not found: $abrConfigPath" 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.btnCancel.IsVisible = $false; $sh.IsBusy = $false; return
        }

        Write-Logging "Target  : $server (port $port)"
        Write-Logging "User    : $username"
        Write-Logging "Formats : $($formats -join ', ')"
        Write-Logging "Output  : $outPath"

        # ── Import modules in this runspace ──────────────────────────────────────
        Write-Logging 'Loading AsBuiltReport modules…'
        try {
            Import-Module AsBuiltReport.Core, AsBuiltReport.Chart, AsBuiltReport.Diagram, AsBuiltReport.Veeam.VBR -Force -ErrorAction Stop
        } catch {
            Write-Logging "Failed to load modules: $_" 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.btnCancel.IsVisible = $false; $sh.IsBusy = $false; return
        }

        # ── Save and reload ReportConfigFilePath ──────────────────────────────────
        $tempConfig = $null
        if ([string]::IsNullOrWhiteSpace($configPath)) {
            Write-Logging 'Veeam VBR config file path is required.' 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.btnCancel.IsVisible = $false; $sh.IsBusy = $false; return
        }
        try {
            function Get-Level ($cbo) { [int]([string]$cbo.SelectedItem).Substring(0, 1) }

            $configObj = Build-VbrConfigObject `
                -ReportName $reportName `
                -Style $style `
                -Lang $lang `
                -Port $port `
                -Theme ([string]$ui.DiagramTheme.SelectedItem) `
                -ColSize $colSize `
                -EnableDiagrams $enableDiagrams `
                -ExportDiagrams $exportDiagrams `
                -HWInv $hwInventory `
                -NewIcons $newIcons `
                -HealthCheck $healthCheck `
                -LvlInfrastructure (Get-Level $ui.LvlInfrastructure) `
                -LvlTape (Get-Level $ui.LvlTape) `
                -LvlInventory (Get-Level $ui.LvlInventory) `
                -LvlStorage (Get-Level $ui.LvlStorage) `
                -LvlReplication (Get-Level $ui.LvlReplication) `
                -LvlCloudConnect (Get-Level $ui.LvlCloudConnect) `
                -LvlJobs (Get-Level $ui.LvlJobs)

            $configParent = Split-Path $configPath -Parent
            if (-not [string]::IsNullOrEmpty($configParent) -and -not (Test-Path -LiteralPath $configParent)) {
                New-Item -Path $configParent -ItemType Directory -Force -ErrorAction Stop | Out-Null
            }
            $configObj | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $configPath -Encoding UTF8 -ErrorAction Stop
            $null = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json -ErrorAction Stop
            $reportConfigFilePath = (Resolve-Path -LiteralPath $configPath -ErrorAction Stop).Path
            Write-Logging "Saved and reloaded config file: $(Split-Path $reportConfigFilePath -Leaf)"
        } catch {
            Write-Logging "Failed to save or reload Veeam VBR config: $($_.Exception.Message)" 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.btnCancel.IsVisible = $false; $sh.IsBusy = $false; return
        }

        # ── Invoke New-AsBuiltReport ──────────────────────────────────────────────
        try {
            if ($sh.CancelRequested) { Write-Logging 'Cancelled before start.' 'WARN'; return }

            Write-Logging 'Starting report generation…'

            # New-AsBuiltReport -Report Veeam.VBR -Target <server> -Username <user> -Password <pass>
            #   -Format Html,Word -OutputFolderPath <path> -ReportConfigFilePath <json>
            $params = @{
                Report = 'Veeam.VBR'
                Target = $server
                Username = $username
                Password = $password
                OutputFolderPath = $outPath
                Format = $formats
                ReportConfigFilePath = $reportConfigFilePath
            }

            if ($addTimestamp) { $params['Timestamp'] = $true }
            if ($healthCheck) { $params['EnableHealthCheck'] = $true }
            if ($verboseEnabled) { $params['Verbose'] = $true }

            $params['AsBuiltConfigFilePath'] = $abrConfigPath
            Write-Logging "Using AsBuiltReport config file: $(Split-Path $abrConfigPath -Leaf)"

            New-AsBuiltReport @params *>&1 | ForEach-Object {
                $line = if ($_ -is [System.Management.Automation.ErrorRecord]) {
                    Write-Logging "$($_.Exception.Message)" 'ERROR'
                    return
                } elseif ($_ -is [System.Management.Automation.WarningRecord]) {
                    Write-Logging "$($_.Message)" 'WARN'
                    return
                } elseif ($_ -is [System.Management.Automation.VerboseRecord]) {
                    if ($verboseEnabled) {
                        Write-Logging "$($_.Message)" 'VERBOSE'
                    }
                    return
                } elseif ($_ -is [System.Management.Automation.InformationRecord]) {
                    "$($_.MessageData)"
                } else {
                    "$_"
                }
                if (-not [string]::IsNullOrWhiteSpace($line)) {
                    Write-Logging $line
                }
            }
        } catch {
            Write-Logging $_.Exception.Message 'ERROR'
            if ($_.ScriptStackTrace) { Write-Logging $_.ScriptStackTrace 'ERROR' }
        } finally {
            if ($null -ne $tempConfig) {
                Remove-Item -Path $tempConfig -Force -ErrorAction SilentlyContinue
            }
            $sh.progressBar.IsVisible = $false
            $sh.btnCancel.IsVisible = $false
            $sh.IsBusy = $false
        }
    }

    $btnGenerate.AddClick($generateCallback)

