#Requires -RunAsAdministrator

using namespace GliderUI
using namespace GliderUI.Avalonia
using namespace GliderUI.Avalonia.Controls
using namespace GliderUI.Avalonia.Platform.Storage
using namespace GliderUI.Avalonia.Media

$script:VbrGuiComponentsPath = Join-Path $PSScriptRoot 'Components'

function Start-AsBuiltReportVBR {
    <#
    .SYNOPSIS
        GUI launcher for AsBuiltReport.Veeam.VBR — runs entirely in PowerShell 7.
    .DESCRIPTION
        A PowerShell 7.4+ desktop GUI (GliderUI / Avalonia) that collects connection,
        output and report options, then generates the Veeam VBR As-Built Report by
        calling New-AsBuiltReport directly — no child PS5.1 process required.
    .NOTES
        Requirements:
            PowerShell 7.4+                       — to run this script
            GliderUI 0.7.0+  (auto-installed on first run) — Install-PSResource -Name GliderUI -Version 0.7.0 -Scope CurrentUser -TrustRepository
            AsBuiltReport.Core                    — Install-PSResource -Name AsBuiltReport.Core
            AsBuiltReport.Veeam.VBR               — Install-PSResource -Name AsBuiltReport.Veeam.VBR
            Veeam B&R console / PS module         — must be installed on this machine
    #>

    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Scope = 'Function')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSAvoidUsingConvertToSecureStringWithPlainText', '', Scope = 'Function')]

    [CmdletBinding()]
    param()

    if ($PSVersionTable.PSVersion.Major -lt 7 -or ($PSVersionTable.PSVersion.Major -eq 7 -and $PSVersionTable.PSVersion.Minor -lt 4)) {
        throw "Start-AsBuiltReportVBR requires PowerShell 7.4+ and Veeam Backup & Replication v13+. Current PowerShell version: $($PSVersionTable.PSVersion)"
    }

    # ── Bootstrap GliderUI ──────────────────────────────────────────────────────
    $minimumGliderUIVersion = [version]'0.7.0'

    $gliderMod = Get-Module -ListAvailable -Name GliderUI |
    Sort-Object Version -Descending |
    Select-Object -First 1

    if ($null -eq $gliderMod -or $gliderMod.Version -lt $minimumGliderUIVersion) {
        try {
            Write-Host 'GliderUI not found or out of date — installing from PSGallery…' -ForegroundColor Cyan
            Install-PSResource -Name GliderUI -Scope CurrentUser -TrustRepository
        } catch {
            throw ("Failed to install GliderUI v{0} or later from PSGallery: {1}`nPlease install it manually with: Install-PSResource -Name GliderUI -MinimumVersion {0} -Scope CurrentUser -TrustRepository" -f $minimumGliderUIVersion, $_)
        }

        Import-Module GliderUI -Force -ErrorAction Stop

        try {
            Write-Host 'Installing GLIServer…' -ForegroundColor Cyan
            Install-GLIServer -UninstallOldVersions -Scope CurrentUser -TrustRepository -WarningAction SilentlyContinue -InformationAction SilentlyContinue
        } catch {
            Write-Error ('Failed to install GLIServer: {0}', $_.Exception.Message)
        }

        $gliderMod = Get-Module -ListAvailable -Name GliderUI |
        Sort-Object Version -Descending |
        Select-Object -First 1
    }

    $gliderMod = Get-Module -ListAvailable -Name GliderUI |
    Sort-Object Version -Descending |
    Select-Object -First 1

    if ($null -eq $gliderMod -or $gliderMod.Version -lt $minimumGliderUIVersion) {
        $found = if ($null -eq $gliderMod) { 'not installed' } else { "v$($gliderMod.Version)" }
        throw ("GliderUI v{0} or later is required (found: {1}).`nInstall it with: Install-PSResource -Name GliderUI -Version {0} -Scope CurrentUser -TrustRepository`n. After installing, restart PowerShell console." -f $minimumGliderUIVersion, $found)
        return
    } else {
        Install-GLIServer -UninstallOldVersions -Scope CurrentUser -TrustRepository -WarningAction SilentlyContinue -InformationAction SilentlyContinue
        Import-Module GliderUI -Force -ErrorAction Stop
    }

    # Thread-safe store shared between the main runspace and the report runspace
    $syncHash = [Hashtable]::Synchronized(@{
            CancelRequested = $false
            IsBusy = $false
        })

    # ── UI Helper Functions ─────────────────────────────────────────────────────
    function New-SectionTitle ([string]$Text) {
        $tb = [TextBlock]::new()
        $tb.Text = $Text
        $tb.FontSize = 13
        $tb.FontWeight = 'SemiBold'
        $tb.Margin = '0,18,0,6'
        return $tb
    }

    function New-FormRow ([string]$Label, $Control, [int]$LabelWidth = 185) {
        $row = [StackPanel]::new()
        $row.Orientation = 'Horizontal'
        $row.Spacing = 10
        $row.Margin = '0,3,0,3'

        $lbl = [TextBlock]::new()
        $lbl.Text = $Label
        $lbl.Width = $LabelWidth
        $lbl.VerticalAlignment = 'Center'
        $lbl.FontSize = 12

        $row.Children.Add($lbl)
        $row.Children.Add($Control)
        return $row
    }

    function New-InlineLabel ([string]$Text) {
        $tb = [TextBlock]::new()
        $tb.Text = $Text
        $tb.VerticalAlignment = 'Center'
        $tb.Margin = '8,0,0,0'
        $tb.FontSize = 12
        return $tb
    }

    # Wraps a password TextBox with an eye-toggle button.
    # Returns a StackPanel to use as a FormRow -Control.
    function New-PasswordRow ($PasswordTextBox) {
        $btn = [Button]::new()
        $btn.Content = '👁'
        $btn.Padding = '6,2,6,2'
        $btn.VerticalAlignment = 'Center'
        $btn.AddClick({
                if ($PasswordTextBox.PasswordChar -eq [char]0) {
                    $PasswordTextBox.PasswordChar = [char]'●'
                } else {
                    $PasswordTextBox.PasswordChar = [char]0
                }
            }.GetNewClosure())

        $row = [StackPanel]::new()
        $row.Orientation = 'Horizontal'
        $row.Spacing = 6
        $row.Children.Add($PasswordTextBox)
        $row.Children.Add($btn)
        return $row
    }

    function New-DrawerMenuItem ([string]$Title, [string]$IconGeometry, $Page, $NavigationPage) {
        $icon = [PathIcon]::new()
        $icon.Data = [Geometry]::Parse($IconGeometry)

        $textBlock = [TextBlock]::new()
        $textBlock.Text = $Title
        $textBlock.VerticalAlignment = 'Center'

        $panel = [StackPanel]::new()
        $panel.Orientation = 'Horizontal'
        $panel.Spacing = 8
        $panel.Children.Add($icon)
        $panel.Children.Add($textBlock)

        $button = [Button]::new()
        $button.HorizontalAlignment = 'Stretch'
        $button.Padding = 12
        $button.Background = [SolidColorBrush]::new([Colors]::Transparent, 1)
        $button.Content = $panel
        $button.AddClick({
                param($argumentList)
                $targetPage, $navPage = $argumentList
                $navPage.ReplaceAsync($targetPage) | Out-Null
            }, @($Page, $NavigationPage))
        return $button
    }

    # Dot-source UI components to keep their controls and handlers in this function scope.
    . (Join-Path $script:VbrGuiComponentsPath 'ReportControls.ps1')

    . (Join-Path $script:VbrGuiComponentsPath 'ConfigManagement.ps1')

    . (Join-Path $script:VbrGuiComponentsPath 'Schedule.ps1')

    . (Join-Path $script:VbrGuiComponentsPath 'Diagrams.ps1')

    # ── Assemble Main Layout ────────────────────────────────────────────────────
    $mainPanel = [StackPanel]::new()
    $mainPanel.Margin = '28,20,28,24'
    $mainPanel.Spacing = 2

    # Header
    $headerPanel = [StackPanel]::new()
    $headerPanel.HorizontalAlignment = 'Center'
    $headerPanel.Spacing = 4
    $headerPanel.Margin = '0,0,0,4'

    $hTitle = [TextBlock]::new()
    $hTitle.Text = 'Veeam Backup & Replication'
    $hTitle.FontSize = 22
    $hTitle.FontWeight = 'Bold'
    $hTitle.HorizontalAlignment = 'Center'

    $hSub = [TextBlock]::new()
    $hSub.Text = 'As-Built Report Generator'
    $hSub.FontSize = 13
    $hSub.HorizontalAlignment = 'Center'

    $headerPanel.Children.Add($hTitle)
    $headerPanel.Children.Add($hSub)
    $mainPanel.Children.Add($headerPanel)

    # Row 1: Server Connection | Report Output — two-column side-by-side grid
    $topGrid = [Grid]::new()
    $topGrid.ColumnDefinitions = [ColumnDefinitions]::Parse('*, *')
    $topGrid.ColumnSpacing = 24
    $topGrid.Margin = '0,4,0,0'

    $connPanel = [StackPanel]::new()
    $connPanel.Spacing = 2
    $connPanel.Children.Add((New-SectionTitle '🔌 Server Connection'))
    $connPanel.Children.Add((New-FormRow -Label 'Saved Connections' -Control $cboSavedConn -LabelWidth 130))
    $connPanel.Children.Add((New-FormRow -Label 'VBR Server' -Control $serverRow -LabelWidth 130))
    $connPanel.Children.Add((New-FormRow -Label 'Username' -Control $txtUser -LabelWidth 130))
    $connPanel.Children.Add((New-FormRow -Label 'Password' -Control (New-PasswordRow $txtPass) -LabelWidth 130))
    $connPanel.Children.Add((New-FormRow -Label '' -Control $savedConnActionsRow -LabelWidth 130))
    [Grid]::SetColumn($connPanel, 0)
    $topGrid.Children.Add($connPanel)

    $outPanel = [StackPanel]::new()
    $outPanel.Spacing = 2
    $outPanel.Children.Add((New-SectionTitle '📄 Report Output'))
    $outPanel.Children.Add((New-FormRow -Label 'Report Name' -Control $txtReportName -LabelWidth 130))
    $outPanel.Children.Add((New-FormRow -Label 'Format' -Control $fmtPanel -LabelWidth 130))
    $outPanel.Children.Add((New-FormRow -Label 'Output Folder' -Control $outputPathRow -LabelWidth 130))
    $outPanel.Children.Add((New-FormRow -Label 'Report Style' -Control $styleRow -LabelWidth 130))
    [Grid]::SetColumn($outPanel, 1)
    $topGrid.Children.Add($outPanel)

    $mainPanel.Children.Add($topGrid)

    # Row 2: Options | Info Level — two-column side-by-side grid
    $bottomGrid = [Grid]::new()
    $bottomGrid.ColumnDefinitions = [ColumnDefinitions]::Parse('*, *')
    $bottomGrid.ColumnSpacing = 24
    $bottomGrid.Margin = '0,4,0,0'

    $optPanel = [StackPanel]::new()
    $optPanel.Spacing = 2
    $optPanel.Children.Add((New-SectionTitle '⚙️ Options'))
    $optPanel.Children.Add((New-FormRow -Label 'Enable Diagrams' -Control $swDiagrams -LabelWidth 165))
    $optPanel.Children.Add((New-FormRow -Label 'Export Diagrams' -Control $swExportDia -LabelWidth 165))
    $optPanel.Children.Add((New-FormRow -Label 'Hardware Inventory' -Control $swHWInv -LabelWidth 165))
    $optPanel.Children.Add((New-FormRow -Label 'Use New Icons' -Control $swNewIcons -LabelWidth 165))
    $optPanel.Children.Add((New-FormRow -Label 'Enable Health Check' -Control $swHealthChk -LabelWidth 165))
    $optPanel.Children.Add((New-FormRow -Label 'Add Timestamp' -Control $swTimestamp -LabelWidth 165))
    $optPanel.Children.Add((New-FormRow -Label 'Diagram Columns' -Control $txtColSize -LabelWidth 165))
    $optPanel.Children.Add((New-FormRow -Label 'Diagram Theme' -Control $cboDiagramTheme -LabelWidth 165))
    [Grid]::SetColumn($optPanel, 0)
    $bottomGrid.Children.Add($optPanel)

    $lvlPanel = [StackPanel]::new()
    $lvlPanel.Spacing = 2
    $lvlPanel.Children.Add((New-SectionTitle '📊 Info Level'))
    $lvlPanel.Children.Add((New-FormRow -Label 'Infrastructure' -Control $cboLvlInfrastructure))
    $lvlPanel.Children.Add((New-FormRow -Label 'Tape' -Control $cboLvlTape))
    $lvlPanel.Children.Add((New-FormRow -Label 'Inventory' -Control $cboLvlInventory))
    $lvlPanel.Children.Add((New-FormRow -Label 'Storage' -Control $cboLvlStorage))
    $lvlPanel.Children.Add((New-FormRow -Label 'Replication' -Control $cboLvlReplication))
    $lvlPanel.Children.Add((New-FormRow -Label 'Cloud Connect' -Control $cboLvlCloudConnect))
    $lvlPanel.Children.Add((New-FormRow -Label 'Jobs' -Control $cboLvlJobs))
    [Grid]::SetColumn($lvlPanel, 1)
    $bottomGrid.Children.Add($lvlPanel)

    $mainPanel.Children.Add($bottomGrid)

    # Section: Config Management
    $mainPanel.Children.Add((New-SectionTitle '🗂️ Config Management'))

    $cfgBtnRow = [StackPanel]::new()
    $cfgBtnRow.Orientation = 'Horizontal'
    $cfgBtnRow.Margin = '0,4,0,0'
    $cfgBtnRow.Children.Add($btnSaveConfig)
    $cfgBtnRow.Children.Add($btnLoadConfig)
    $cfgBtnRow.Children.Add($btnOpenConfig)

    $mainPanel.Children.Add((New-FormRow -Label '📄 Veeam VBR Config File' -Control $configPathRow))
    $mainPanel.Children.Add($cfgBtnRow)
    $mainPanel.Children.Add((New-FormRow -Label '📄 AsBuiltReport Config File' -Control $abrConfigPathRow))
    $mainPanel.Children.Add($abrExpander)

    # Generate button
    $mainPanel.Children.Add($btnGenerate)

    # Log area — header row: title (left) + Export Log button (right)
    $logTitle = [TextBlock]::new()
    $logTitle.Text = '📋 Output Log'
    $logTitle.FontSize = 13
    $logTitle.FontWeight = 'SemiBold'
    $logTitle.VerticalAlignment = 'Center'

    $logHeaderGrid = [Grid]::new()
    $logHeaderGrid.Margin = '0,14,0,6'
    $logHeaderGrid.ColumnDefinitions.Add(
        [ColumnDefinition]::new([GridLength]::new(1, [GridUnitType]::Star)))
    $logHeaderGrid.ColumnDefinitions.Add(
        [ColumnDefinition]::new([GridLength]::new(0, [GridUnitType]::Auto)))
    $logHeaderGrid.ColumnDefinitions.Add(
        [ColumnDefinition]::new([GridLength]::new(0, [GridUnitType]::Auto)))
    [Grid]::SetColumn($logTitle, 0)
    [Grid]::SetColumn($chkVerbose, 1)
    [Grid]::SetColumn($btnExportLog, 2)
    $logHeaderGrid.Children.Add($logTitle)
    $logHeaderGrid.Children.Add($chkVerbose)
    $logHeaderGrid.Children.Add($btnExportLog)

    # Cancel button row — right-aligned, only visible during generation
    $btnOpenOutputFolder = [Button]::new()
    $btnOpenOutputFolder.Content = '📁 Open Output Folder'
    $btnOpenOutputFolder.Margin = '0,0,8,0'
    $btnOpenOutputFolder.AddClick({
            $path = $txtOutput.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($path)) {
                $syncHash.lblConfigStatus.Text = '⚠ No output folder set.'
                return
            }
            if (-not (Test-Path $path)) {
                $syncHash.lblConfigStatus.Text = "⚠ Output folder not found: $path"
                return
            }
            try {
                Start-Process $path
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Could not open folder: $_"
            }
        })

    $logActionsRow = [StackPanel]::new()
    $logActionsRow.Orientation = 'Horizontal'
    $logActionsRow.HorizontalAlignment = 'Right'
    $logActionsRow.Margin = '0,6,0,0'
    $logActionsRow.Children.Add($btnOpenOutputFolder)
    $logActionsRow.Children.Add($btnCancel)

    $scrollView = [ScrollViewer]::new()
    $scrollView.Content = $mainPanel

    # ── Drawer Pages ─────────────────────────────────────────────────────────────
    $reportPage = [ContentPage]::new()
    $reportPage.Header = 'Report'
    $reportPage.Content = $scrollView

    $schedInnerPanel.Margin = '28,20,28,24'
    $schedScrollView = [ScrollViewer]::new()
    $schedScrollView.Content = $schedInnerPanel
    $schedulePage = [ContentPage]::new()
    $schedulePage.Header = '📅 Schedule Task'
    $schedulePage.Content = $schedScrollView

    $exportDiagInnerPanel.Margin = '28,20,28,24'
    $diagScrollView = [ScrollViewer]::new()
    $diagScrollView.Content = $exportDiagInnerPanel
    $diagramsPage = [ContentPage]::new()
    $diagramsPage.Header = '🖼 Export Diagrams'
    $diagramsPage.Content = $diagScrollView

    $navigationPage = [NavigationPage]::new()
    $navigationPage.Content = $reportPage

    # MDI path geometry for nav icons
    $reportGeometry = 'M6,2A2,2 0 0,0 4,4V20A2,2 0 0,0 6,22H18A2,2 0 0,0 20,20V8L14,2H6M6,4H13V9H18V20H6V4M8,12V14H16V12H8M8,16V18H13V16H8Z'
    $schedGeometry = 'M19,3H18V1H16V3H8V1H6V3H5C3.89,3 3,3.89 3,5V19A2,2 0 0,0 5,21H19A2,2 0 0,0 21,19V5C21,3.89 20.1,3 19,3M19,19H5V8H19V19Z'
    $diagGeometry = 'M8.5,13.5L11,16.5L14.5,12L19,18H5M21,19V5C21,3.89 20.1,3 19,3H5A2,2 0 0,0 3,5V19A2,2 0 0,0 5,21H19A2,2 0 0,0 21,19Z'

    $btnNavReport = New-DrawerMenuItem -Title 'Report' -IconGeometry $reportGeometry -Page $reportPage -NavigationPage $navigationPage
    $btnNavSchedule = New-DrawerMenuItem -Title 'Schedule' -IconGeometry $schedGeometry -Page $schedulePage -NavigationPage $navigationPage
    $btnNavDiagrams = New-DrawerMenuItem -Title 'Export Diagrams' -IconGeometry $diagGeometry -Page $diagramsPage -NavigationPage $navigationPage

    $drawerMenuPanel = [StackPanel]::new()
    $drawerMenuPanel.Margin = 12
    $drawerMenuPanel.Children.Add($btnNavReport)
    $drawerMenuPanel.Children.Add($btnNavSchedule)
    $drawerMenuPanel.Children.Add($btnNavDiagrams)

    $drawerMenu = [ContentPage]::new()
    $drawerMenu.Content = $drawerMenuPanel

    $drawerHeader = [TextBlock]::new()
    $drawerHeader.Text = 'Navigation'
    $drawerHeader.FontSize = 16
    $drawerHeader.FontWeight = 'SemiBold'
    $drawerHeader.VerticalAlignment = 'Center'
    $drawerHeader.Padding = '16,10,12,10'

    $drawerPage = [DrawerPage]::new()
    $drawerPage.DrawerHeader = $drawerHeader
    $drawerPage.Drawer = $drawerMenu
    $drawerPage.Content = $navigationPage

    # ── Shared bottom strip (log + status — visible from all drawer pages) ────────
    $sharedBottomPanel = [StackPanel]::new()
    $sharedBottomPanel.Margin = '28,4,28,16'
    $sharedBottomPanel.Children.Add($progressBar)
    $sharedBottomPanel.Children.Add($logHeaderGrid)
    $sharedBottomPanel.Children.Add($txtLog)
    $sharedBottomPanel.Children.Add($logActionsRow)
    $sharedBottomPanel.Children.Add($lblConfigStatus)

    # ── Outer grid: drawer (fills space) above shared log strip ──────────────────
    $outerGrid = [Grid]::new()
    $outerGrid.RowDefinitions.Add([RowDefinition]::new([GridLength]::new(1, [GridUnitType]::Star)))
    $outerGrid.RowDefinitions.Add([RowDefinition]::new([GridLength]::new(0, [GridUnitType]::Auto)))
    [Grid]::SetRow($drawerPage, 0)
    [Grid]::SetRow($sharedBottomPanel, 1)
    $outerGrid.Children.Add($drawerPage)
    $outerGrid.Children.Add($sharedBottomPanel)

    # ── Window ──────────────────────────────────────────────────────────────────
    $win = [Window]::new()
    $win.Title = 'Veeam VBR — As-Built Report Generator'
    $win.Width = 1050
    $win.Height = 920
    $win.MinWidth = 880
    $win.MinHeight = 500
    $win.Content = $outerGrid

    $win.Show()
    $win.WaitForClosed()
}