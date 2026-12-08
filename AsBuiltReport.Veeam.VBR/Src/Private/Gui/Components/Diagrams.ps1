using namespace GliderUI
using namespace GliderUI.Avalonia
using namespace GliderUI.Avalonia.Controls
using namespace GliderUI.Avalonia.Platform.Storage
using namespace GliderUI.Avalonia.Media

    # ── Export Diagrams Controls ─────────────────────────────────────────────────
    $chkDiaFmtPng = [CheckBox]::new(); $chkDiaFmtPng.Content = 'PNG'; $chkDiaFmtPng.IsChecked = $true
    $chkDiaFmtPdf = [CheckBox]::new(); $chkDiaFmtPdf.Content = 'PDF'; $chkDiaFmtPdf.IsChecked = $false
    $chkDiaFmtSvg = [CheckBox]::new(); $chkDiaFmtSvg.Content = 'SVG'; $chkDiaFmtSvg.IsChecked = $false
    $chkDiaFmtDot = [CheckBox]::new(); $chkDiaFmtDot.Content = 'DOT'; $chkDiaFmtDot.IsChecked = $false
    $chkDiaFmtJpg = [CheckBox]::new(); $chkDiaFmtJpg.Content = 'JPG'; $chkDiaFmtJpg.IsChecked = $false

    $diaFmtPanel = [StackPanel]::new()
    $diaFmtPanel.Orientation = 'Horizontal'
    $diaFmtPanel.Spacing = 14
    @($chkDiaFmtPng, $chkDiaFmtPdf, $chkDiaFmtSvg, $chkDiaFmtDot, $chkDiaFmtJpg) | ForEach-Object {
        $diaFmtPanel.Children.Add($_) | Out-Null
    }

    # Dedicated output folder for the Export Diagrams page.
    $txtDiaOutput = [TextBox]::new()
    $txtDiaOutput.Width = 220
    $txtDiaOutput.Text = if ($IsWindows) {
        [System.IO.Path]::Combine($env:USERPROFILE, 'Documents', 'AsBuiltReport')
    } else {
        [System.IO.Path]::Combine($env:HOME, 'AsBuiltReport')
    }

    $btnDiaBrowse = [Button]::new()
    $btnDiaBrowse.Content = 'Browse…'
    $btnDiaBrowse.AddClick({
            try {
                $btnDiaBrowse.IsEnabled = $false
                $storageProvider = [Window]::GetTopLevel($btnDiaBrowse).StorageProvider
                if ($null -eq $storageProvider) { return }
                $options = [FolderPickerOpenOptions]::new()
                $options.Title = 'Select Diagram Output Folder'
                $folders = $storageProvider.OpenFolderPickerAsync($options).WaitForCompleted()
                if ($folders -and $folders.Count -gt 0) {
                    $txtDiaOutput.Text = $folders[0].Path.LocalPath
                }
            } catch {
                Write-Host "Folder picker error: $_" -ForegroundColor Red
            } finally {
                $btnDiaBrowse.IsEnabled = $true
            }
        })

    $diaOutputPathRow = [StackPanel]::new()
    $diaOutputPathRow.Orientation = 'Horizontal'
    $diaOutputPathRow.Spacing = 8
    $diaOutputPathRow.Children.Add($txtDiaOutput)
    $diaOutputPathRow.Children.Add($btnDiaBrowse)

    # Dedicated port for Export — defaults to 443 (VBR default), distinct from the
    # shared report port which defaults to 443.
    $txtDiaPort = [TextBox]::new()
    $txtDiaPort.Width = 80
    $txtDiaPort.Text = '443'
    $txtDiaPort.Watermark = 'port'

    # Server connection controls specific to the Export Diagrams page
    $txtDiaServer = [TextBox]::new()
    $txtDiaServer.Width = 175
    $txtDiaServer.Watermark = 'Backup Server FQDN'

    $diaServerRow = [StackPanel]::new()
    $diaServerRow.Orientation = 'Horizontal'
    $diaServerRow.Spacing = 6
    $diaServerRow.Children.Add($txtDiaServer)
    $diaServerRow.Children.Add((New-InlineLabel 'Port'))
    $diaServerRow.Children.Add($txtDiaPort)

    $txtDiaUser = [TextBox]::new()
    $txtDiaUser.Width = 200
    $txtDiaUser.Watermark = 'username@domain'

    $txtDiaPass = [TextBox]::new()
    $txtDiaPass.Width = 200
    $txtDiaPass.Watermark = 'Password'
    try { $txtDiaPass.PasswordChar = [char]'●' } catch { Out-Null }

    # ── Saved Connections for Export Diagrams page ────────────────────────────────
    # Shares the same JSON file as the Report page so connections are cross-page.
    $cboDiaSavedConn = [ComboBox]::new()
    $cboDiaSavedConn.Width = 262

    $refreshDiaSavedConnCombo = {
        $cboDiaSavedConn.Items.Clear()
        foreach ($c in (& $loadSavedConns)) {
            $cboDiaSavedConn.Items.Add("$($c.Server):$($c.Port) ($($c.Username))") | Out-Null
        }
    }.GetNewClosure()
    & $refreshDiaSavedConnCombo

    $cboDiaSavedConn.AddSelectionChanged({
            $idx = $cboDiaSavedConn.SelectedIndex
            if ($idx -lt 0) { return }
            $conns = & $loadSavedConns
            if ($idx -ge $conns.Count) { return }
            $sel = $conns[$idx]
            $txtDiaServer.Text = $sel.Server
            $txtDiaPort.Text = [string]$sel.Port
            $txtDiaUser.Text = $sel.Username
            $txtDiaPass.Text = ''
        })

    $btnDiaSaveConn = [Button]::new()
    $btnDiaSaveConn.Content = '💾 Save Connection'
    $btnDiaSaveConn.AddClick({
            $srv = $txtDiaServer.Text.Trim()
            $prt = if ($txtDiaPort.Text -match '^\d+$') { [int]$txtDiaPort.Text } else { 443 }
            $usr = $txtDiaUser.Text.Trim()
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

    $btnDiaDeleteConn = [Button]::new()
    $btnDiaDeleteConn.Content = '🗑 Delete'
    $btnDiaDeleteConn.AddClick({
            $idx = $cboDiaSavedConn.SelectedIndex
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
            $cboDiaSavedConn.SelectedIndex = -1
            & $refreshSavedConnCombo
            $syncHash.lblConfigStatus.Text = "🗑 Deleted: $($removed.Server) ($($removed.Username))"
        })

    $diaSavedConnActionsRow = [StackPanel]::new()
    $diaSavedConnActionsRow.Orientation = 'Horizontal'
    $diaSavedConnActionsRow.Spacing = 6
    $diaSavedConnActionsRow.Children.Add($btnDiaSaveConn)
    $diaSavedConnActionsRow.Children.Add($btnDiaDeleteConn)

    # Redefine $refreshSavedConnCombo to keep both combos in sync.
    # The Report page's Save/Delete buttons look up this variable at call-time,
    # so they automatically pick up this new version that refreshes both.
    $refreshSavedConnCombo = {
        $cboSavedConn.Items.Clear()
        $cboDiaSavedConn.Items.Clear()
        $cboSchedSavedConn.Items.Clear()
        foreach ($c in (& $loadSavedConns)) {
            $label = "$($c.Server):$($c.Port) ($($c.Username))"
            $cboSavedConn.Items.Add($label) | Out-Null
            $cboDiaSavedConn.Items.Add($label) | Out-Null
            $cboSchedSavedConn.Items.Add($label) | Out-Null
        }
    }.GetNewClosure()

    # Multi-select ListBox: leave empty to export all diagram types.
    # Note: Backup-to-CloudConnect-Tenant always uses left-to-right regardless of Direction.
    $lstDiaTypes = [ListBox]::new()
    $lstDiaTypes.SelectionMode = 'Multiple'
    $lstDiaTypes.Height = 172
    @(
        'Backup-Infrastructure',
        'Backup-to-Repository',
        'Backup-to-Sobr',
        'Backup-to-vSphere-Proxy',
        'Backup-to-HyperV-Proxy',
        'Backup-to-File-Proxy',
        'Backup-to-WanAccelerator',
        'Backup-to-Tape',
        'Backup-to-ProtectedGroup',
        'Backup-to-CloudConnect',
        'Backup-to-CloudConnect-Tenant',
        'Backup-to-HACluster'
    ) | ForEach-Object { $lstDiaTypes.Items.Add($_) | Out-Null }

    $btnDiaSelectAll = [Button]::new()
    $btnDiaSelectAll.Content = 'Select All'
    $btnDiaSelectAll.Margin = '0,0,6,0'
    $btnDiaSelectAll.AddClick({ $lstDiaTypes.SelectAll() })

    $btnDiaClearAll = [Button]::new()
    $btnDiaClearAll.Content = 'Clear'
    $btnDiaClearAll.AddClick({ $lstDiaTypes.UnselectAll() })

    $diaTypeActionsRow = [StackPanel]::new()
    $diaTypeActionsRow.Orientation = 'Horizontal'
    $diaTypeActionsRow.Margin = '0,4,0,0'
    $diaTypeActionsRow.Children.Add($btnDiaSelectAll)
    $diaTypeActionsRow.Children.Add($btnDiaClearAll)

    $btnExportDiagram = [Button]::new()
    $btnExportDiagram.Content = '🖼 Export Diagrams'
    $btnExportDiagram.HorizontalAlignment = 'Stretch'
    $btnExportDiagram.HorizontalContentAlignment = 'Center'
    $btnExportDiagram.FontSize = 14
    $btnExportDiagram.FontWeight = 'SemiBold'
    $btnExportDiagram.Margin = '0,14,0,0'
    $syncHash.btnExportDiagram = $btnExportDiagram

    $exportDiagramCallback = [EventCallback]::new()
    $exportDiagramCallback.RunspaceMode = 'RunspacePoolAsyncUI'
    $exportDiagramCallback.DisabledControlsWhileProcessing = $btnExportDiagram
    $exportDiagramCallback.ArgumentList = @{
        SyncHash = $syncHash
        Server = $txtDiaServer
        Port = $txtDiaPort
        Username = $txtDiaUser
        Password = $txtDiaPass
        OutPath = $txtDiaOutput
        DiagTheme = $cboDiagramTheme
        DiagColSize = $txtColSize
        NewIcons = $swNewIcons
        FmtPng = $chkDiaFmtPng
        FmtPdf = $chkDiaFmtPdf
        FmtSvg = $chkDiaFmtSvg
        FmtDot = $chkDiaFmtDot
        FmtJpg = $chkDiaFmtJpg
        DiaTypes = $lstDiaTypes
        Verbose = $chkVerbose
    }

    $exportDiagramCallback.ScriptBlock = {
        param ($ui)
        $sh = $ui.SyncHash

        if ($sh.IsBusy) {
            $sh.lblConfigStatus.Text = '⚠ Another operation is already running. Please wait.'
            return
        }
        $sh.IsBusy = $true
        $sh.progressBar.IsVisible = $true
        $sh.txtLog.Text = ''

        $verboseEnabled = $ui.Verbose.IsChecked -eq $true

        function Write-Logging ([string]$Msg, [string]$Level = '', [bool]$AddTimestamp = $false) {
            $ts = Get-Date -Format 'HH:mm:ss'
            if ($Level -eq '') {
                $sh.txtLog.Text += if ($AddTimestamp) { "[$ts] $Msg`n" } else { "$Msg`n" }
            } else {
                $sh.txtLog.Text += if ($AddTimestamp) { "[$ts][$Level] $Msg`n" } else { "[$Level] $Msg`n" }
            }
            $sh.txtLog.CaretIndex = $sh.txtLog.Text.Length
        }

        # Snapshot all UI values up-front before any long-running work.
        $server = $ui.Server.Text.Trim()
        $port = if ($ui.Port.Text -match '^\d+$') { $ui.Port.Text } else { '9392' }
        $username = $ui.Username.Text.Trim()
        $password = $ui.Password.Text
        $outPath = $ui.OutPath.Text.Trim()
        $theme = [string]$ui.DiagTheme.SelectedItem
        $colSize = if ($ui.DiagColSize.Text -match '^\d+$') { [int]$ui.DiagColSize.Text } else { 3 }
        $newIcons = $ui.NewIcons.IsChecked -eq $true

        $formats = @()
        if ($ui.FmtPng.IsChecked -eq $true) { $formats += 'png' }
        if ($ui.FmtPdf.IsChecked -eq $true) { $formats += 'pdf' }
        if ($ui.FmtSvg.IsChecked -eq $true) { $formats += 'svg' }
        if ($ui.FmtDot.IsChecked -eq $true) { $formats += 'dot' }
        if ($ui.FmtJpg.IsChecked -eq $true) { $formats += 'jpg' }
        if ($formats.Count -eq 0) { $formats = @('png') }

        # Snapshot the ListBox selection — empty means all types.
        $selectedTypes = @($ui.DiaTypes.SelectedItems | ForEach-Object { "$_" })
        if ($selectedTypes.Count -eq 0) { $selectedTypes = @('All') }

        if ([string]::IsNullOrWhiteSpace($server)) {
            Write-Logging 'VBR Server address is required.' 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.IsBusy = $false; return
        }
        if ([string]::IsNullOrWhiteSpace($username)) {
            Write-Logging 'Username is required.' 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.IsBusy = $false; return
        }
        if ([string]::IsNullOrWhiteSpace($password)) {
            Write-Logging 'Password is required.' 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.IsBusy = $false; return
        }
        if ([string]::IsNullOrWhiteSpace($outPath)) {
            $outPath = [System.IO.Path]::GetTempPath()
        }
        if (-not (Test-Path $outPath)) {
            New-Item -Path $outPath -ItemType Directory -Force | Out-Null
            Write-Logging "Created output folder: $outPath"
        }

        Write-Logging "Target    : $server (port $port)"
        Write-Logging "User      : $username"
        Write-Logging "Formats   : $($formats -join ', ')"
        Write-Logging "Theme     : $theme"
        Write-Logging "Types     : $($selectedTypes -join ', ')"
        Write-Logging "Output    : $outPath"

        Write-Logging 'Loading AsBuiltReport modules…'
        try {
            Import-Module AsBuiltReport.Core, AsBuiltReport.Chart, AsBuiltReport.Diagram, AsBuiltReport.Veeam.VBR -Force -ErrorAction Stop
        } catch {
            Write-Logging "Failed to load modules: $_" 'ERROR'
            $sh.progressBar.IsVisible = $false; $sh.IsBusy = $false; return
        }

        try {
            Write-Logging 'Starting diagram export…'

            function ConvertTo-VbrGuiSecureString {
                [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Justification = 'The value is read from the password control and immediately converted to a PSCredential.', Scope = 'Function')]
                param ([string]$Value)
                ConvertTo-SecureString $Value -AsPlainText -Force
            }
            $secPwd = ConvertTo-VbrGuiSecureString -Value $password
            $credential = [PSCredential]::new($username, $secPwd)

            $params = @{
                Target = $server
                Credential = $credential
                OutputFolderPath = $outPath
                Format = $formats
                DiagramTheme = $theme
                ColumnSize = $colSize
                Port = $port
                DiagramType = $selectedTypes
            }
            if ($newIcons) { $params['NewIcons'] = $true }
            if ($verboseEnabled) { $params['Verbose'] = $true }

            Export-AsBuiltReportVBRDiagram @params *>&1 | ForEach-Object {
                if ($_ -is [System.Management.Automation.ErrorRecord]) {
                    Write-Logging "$($_.Exception.Message)" 'ERROR'
                } elseif ($_ -is [System.Management.Automation.WarningRecord]) {
                    Write-Logging "$($_.Message)" 'WARN'
                } elseif ($_ -is [System.Management.Automation.VerboseRecord]) {
                    if ($verboseEnabled) { Write-Logging "$($_.Message)" 'VERBOSE' }
                } elseif ($_ -is [System.Management.Automation.InformationRecord]) {
                    $line = "$($_.MessageData)"
                    if (-not [string]::IsNullOrWhiteSpace($line)) { Write-Logging $line }
                } else {
                    $line = "$_"
                    if (-not [string]::IsNullOrWhiteSpace($line)) { Write-Logging $line }
                }
            }
            Write-Logging -Msg "✅ Diagram export completed. Files saved to: $outPath" -Level '' -AddTimestamp $true
        } catch {
            Write-Logging $_.Exception.Message 'ERROR'
            if ($_.ScriptStackTrace) { Write-Logging $_.ScriptStackTrace 'ERROR' }

        } finally {
            $sh.progressBar.IsVisible = $false
            $sh.IsBusy = $false
        }
    }

    $btnExportDiagram.AddClick($exportDiagramCallback)

    # Left column: Server Connection
    $diaConnPanel = [StackPanel]::new()
    $diaConnPanel.Spacing = 2
    $diaConnPanel.Children.Add((New-SectionTitle '🔌 Server Connection'))
    $diaConnPanel.Children.Add((New-FormRow -Label 'Saved Connections' -Control $cboDiaSavedConn -LabelWidth 130))
    $diaConnPanel.Children.Add((New-FormRow -Label 'VBR Server' -Control $diaServerRow -LabelWidth 130))
    $diaConnPanel.Children.Add((New-FormRow -Label 'Username' -Control $txtDiaUser -LabelWidth 130))
    $diaConnPanel.Children.Add((New-FormRow -Label 'Password' -Control (New-PasswordRow $txtDiaPass) -LabelWidth 130))
    $diaConnPanel.Children.Add((New-FormRow -Label '' -Control $diaSavedConnActionsRow -LabelWidth 130))

    # Right column: Diagram Types
    $diaTypesPanel = [StackPanel]::new()
    $diaTypesPanel.Spacing = 2
    $diaTypesPanel.Children.Add((New-SectionTitle '📐 Diagram Types'))
    $diaTypesPanel.Children.Add((New-FormRow -Label 'Select (empty = All)' -Control $lstDiaTypes -LabelWidth 165))
    $diaTypesPanel.Children.Add($diaTypeActionsRow)

    # Two-column top grid: Server Connection | Diagram Types
    $diaTopGrid = [Grid]::new()
    $diaTopGrid.ColumnDefinitions = [ColumnDefinitions]::Parse('*, *')
    $diaTopGrid.ColumnSpacing = 24
    $diaTopGrid.Margin = '0,0,0,4'
    [Grid]::SetColumn($diaConnPanel, 0)
    [Grid]::SetColumn($diaTypesPanel, 1)
    $diaTopGrid.Children.Add($diaConnPanel)
    $diaTopGrid.Children.Add($diaTypesPanel)

    # Bottom strip: Output format + folder (full width)
    $diaOutputPanel = [StackPanel]::new()
    $diaOutputPanel.Spacing = 2
    $diaOutputPanel.Margin = '0,4,0,0'
    $diaOutputPanel.Children.Add((New-SectionTitle '📁 Output'))
    $diaOutputPanel.Children.Add((New-FormRow -Label 'Format' -Control $diaFmtPanel))
    $diaOutputPanel.Children.Add((New-FormRow -Label 'Output Folder' -Control $diaOutputPathRow))

    $exportDiagInnerPanel = [StackPanel]::new()
    $exportDiagInnerPanel.Spacing = 2
    $exportDiagInnerPanel.Margin = '4,4,4,8'
    $exportDiagInnerPanel.Children.Add($diaTopGrid)
    $exportDiagInnerPanel.Children.Add($diaOutputPanel)
    $exportDiagInnerPanel.Children.Add($btnExportDiagram)


