using namespace GliderUI
using namespace GliderUI.Avalonia
using namespace GliderUI.Avalonia.Controls
using namespace GliderUI.Avalonia.Platform.Storage
using namespace GliderUI.Avalonia.Media

    # ── Config Management Controls ───────────────────────────────────────────────
    $txtConfigPath = [TextBox]::new()
    $txtConfigPath.Width = 298
    $txtConfigPath.Watermark = 'Path to .json config file'
    $txtConfigPath.Text = if ($IsWindows) {
        [System.IO.Path]::Combine(
            $env:USERPROFILE, 'AsBuiltReport', 'AsBuiltReport.Veeam.VBR.json')
    } else {
        [System.IO.Path]::Combine(
            $env:HOME, 'AsBuiltReport', 'AsBuiltReport.Veeam.VBR.json')
    }

    $btnBrowseConfig = [Button]::new()
    $btnBrowseConfig.Content = 'Browse…'
    $btnBrowseConfig.AddClick({
            try {
                $btnBrowseConfig.IsEnabled = $false
                $storageProvider = [Window]::GetTopLevel($btnBrowseConfig).StorageProvider
                if ($null -eq $storageProvider) {
                    Write-Host 'Storage provider not available.' -ForegroundColor Yellow
                    return
                }
                $options = [FilePickerOpenOptions]::new()
                $options.Title = 'Select Veeam.VBR JSON File'
                $JsonConfigFile = $storageProvider.OpenFilePickerAsync($options).WaitForCompleted()
                if ($JsonConfigFile -and $JsonConfigFile.Count -gt 0) {
                    $txtConfigPath.Text = $JsonConfigFile.Path.LocalPath
                }
            } catch {
                Write-Host "Folder picker error: $_" -ForegroundColor Red
            } finally {
                $btnBrowseConfig.IsEnabled = $true
            }
        })

    $configPathRow = [StackPanel]::new()
    $configPathRow.Orientation = 'Horizontal'
    $configPathRow.Spacing = 8
    $configPathRow.Children.Add($txtConfigPath)
    $configPathRow.Children.Add($btnBrowseConfig)

    $lblConfigStatus = [TextBlock]::new()
    $lblConfigStatus.FontSize = 11
    $lblConfigStatus.Margin = '0,4,0,0'
    $lblConfigStatus.Text = ''
    $syncHash.lblConfigStatus = $lblConfigStatus

    # ── AsBuiltReport Global Config (AsBuiltReport.json) ─────────────────────────
    $txtAbrConfigPath = [TextBox]::new()
    $txtAbrConfigPath.Width = 298
    $txtAbrConfigPath.Watermark = 'Required: path to AsBuiltReport.json'

    $btnBrowseAbrConfig = [Button]::new()
    $btnBrowseAbrConfig.Content = 'Browse…'
    $btnBrowseAbrConfig.AddClick({
            try {
                $btnBrowseAbrConfig.IsEnabled = $false
                $storageProvider = [Window]::GetTopLevel($btnBrowseAbrConfig).StorageProvider
                if ($null -eq $storageProvider) { return }
                $options = [FilePickerOpenOptions]::new()
                $options.Title = 'Select AsBuiltReport.json'
                $options.AllowMultiple = $false
                $picked = $storageProvider.OpenFilePickerAsync($options).WaitForCompleted()
                if ($picked -and $picked.Count -gt 0) {
                    $txtAbrConfigPath.Text = $picked[0].Path.LocalPath
                    $syncHash.lblConfigStatus.Text = "📄 AsBuiltReport config selected: $(Split-Path $txtAbrConfigPath.Text -Leaf)"
                }
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Browse error: $_"
            } finally {
                $btnBrowseAbrConfig.IsEnabled = $true
            }
        })

    $abrConfigPathRow = [StackPanel]::new()
    $abrConfigPathRow.Orientation = 'Horizontal'
    $abrConfigPathRow.Spacing = 8
    $abrConfigPathRow.Children.Add($txtAbrConfigPath)
    $abrConfigPathRow.Children.Add($btnBrowseAbrConfig)
    # Late-bind controls created after ArgumentList; must be set after the TextBox objects exist
    $generateCallback.ArgumentList['ConfigPath'] = $txtConfigPath
    $generateCallback.ArgumentList['AbrConfigPath'] = $txtAbrConfigPath

    # ── AsBuiltReport Global Settings editor ─────────────────────────────────────────
    # Company
    $txtAbrCoFullName = [TextBox]::new(); $txtAbrCoFullName.Width = 298; $txtAbrCoFullName.Watermark = 'e.g. Acme Corporation'
    $txtAbrCoShortName = [TextBox]::new(); $txtAbrCoShortName.Width = 298; $txtAbrCoShortName.Watermark = 'e.g. ACME'
    $txtAbrCoContact = [TextBox]::new(); $txtAbrCoContact.Width = 298; $txtAbrCoContact.Watermark = 'Contact person'
    $txtAbrCoPhone = [TextBox]::new(); $txtAbrCoPhone.Width = 298; $txtAbrCoPhone.Watermark = 'e.g. +1-800-555-0100'
    $txtAbrCoAddress = [TextBox]::new(); $txtAbrCoAddress.Width = 298; $txtAbrCoAddress.Watermark = 'Street, City, Country'
    $txtAbrCoEmail = [TextBox]::new(); $txtAbrCoEmail.Width = 298; $txtAbrCoEmail.Watermark = 'company@example.com'
    # Report
    $txtAbrRptAuthor = [TextBox]::new(); $txtAbrRptAuthor.Width = 298; $txtAbrRptAuthor.Watermark = 'Report author'
    # Email
    $txtAbrMailServer = [TextBox]::new(); $txtAbrMailServer.Width = 298; $txtAbrMailServer.Watermark = 'smtp.example.com'
    $txtAbrMailPort = [TextBox]::new(); $txtAbrMailPort.Width = 298; $txtAbrMailPort.Watermark = '587'
    $txtAbrMailFrom = [TextBox]::new(); $txtAbrMailFrom.Width = 298; $txtAbrMailFrom.Watermark = 'from@example.com'
    $txtAbrMailTo = [TextBox]::new(); $txtAbrMailTo.Width = 298; $txtAbrMailTo.Watermark = 'to@example.com, other@example.com'
    $txtAbrMailBody = [TextBox]::new(); $txtAbrMailBody.Width = 298; $txtAbrMailBody.Watermark = 'Email body text'
    $swAbrMailUseSSL = [ToggleSwitch]::new(); $swAbrMailUseSSL.IsChecked = $true
    $swAbrMailCreds = [ToggleSwitch]::new(); $swAbrMailCreds.IsChecked = $true
    # UserFolder
    $txtAbrFolderPath = [TextBox]::new(); $txtAbrFolderPath.Width = 298; $txtAbrFolderPath.Watermark = '.\AsBuiltReport'

    # Helper: populate all fields from a parsed JSON object
    $loadAbrFields = {
        param ([hashtable]$j)
        $txtAbrCoFullName.Text = if ($j.Company.FullName) { $j.Company.FullName }  else { '' }
        $txtAbrCoShortName.Text = if ($j.Company.ShortName) { $j.Company.ShortName } else { '' }
        $txtAbrCoContact.Text = if ($j.Company.Contact) { $j.Company.Contact }   else { '' }
        $txtAbrCoPhone.Text = if ($j.Company.Phone) { $j.Company.Phone }     else { '' }
        $txtAbrCoAddress.Text = if ($j.Company.Address) { $j.Company.Address }   else { '' }
        $txtAbrCoEmail.Text = if ($j.Company.Email) { $j.Company.Email }     else { '' }
        $txtAbrRptAuthor.Text = if ($j.Report.Author) { $j.Report.Author }     else { '' }
        $txtAbrMailServer.Text = if ($j.Email.Server) { $j.Email.Server }      else { '' }
        $txtAbrMailPort.Text = if ($j.Email.Port) { $j.Email.Port }        else { '' }
        $txtAbrMailFrom.Text = if ($j.Email.From) { $j.Email.From }        else { '' }
        $txtAbrMailTo.Text = if ($j.Email.To) { ($j.Email.To -join ', ') } else { '' }
        $txtAbrMailBody.Text = if ($j.Email.Body) { $j.Email.Body }        else { '' }
        $swAbrMailUseSSL.IsChecked = if ($null -ne $j.Email.UseSSL) { [bool]$j.Email.UseSSL }      else { $true }
        $swAbrMailCreds.IsChecked = if ($null -ne $j.Email.Credentials) { [bool]$j.Email.Credentials } else { $true }
        $txtAbrFolderPath.Text = if ($j.UserFolder.Path) { $j.UserFolder.Path } else {
            if ($IsWindows) { [System.IO.Path]::Combine($env:USERPROFILE, 'Documents', 'AsBuiltReport') } else { [System.IO.Path]::Combine($env:HOME, 'AsBuiltReport') }
        }
    }
    $syncHash.loadAbrFields = $loadAbrFields

    # Helper: build the config ordered hashtable from current field values
    $buildAbrConfig = {
        $toList = ([string]$txtAbrMailTo.Text).Trim() -split '\s*,\s*' | Where-Object { $_ -ne '' }
        $portRaw = ([string]$txtAbrMailPort.Text).Trim()
        $portVal = if ($portRaw -match '^\d+$') { [int]$portRaw } else { $null }

        return [ordered]@{
            Company = [ordered]@{
                FullName = ([string]$txtAbrCoFullName.Text).Trim()
                Phone = ([string]$txtAbrCoPhone.Text).Trim()
                Address = ([string]$txtAbrCoAddress.Text).Trim()
                ShortName = ([string]$txtAbrCoShortName.Text).Trim()
                Contact = ([string]$txtAbrCoContact.Text).Trim()
                Email = ([string]$txtAbrCoEmail.Text).Trim()
            }
            Email = [ordered]@{
                Credentials = [bool]$swAbrMailCreds.IsChecked
                Body = ([string]$txtAbrMailBody.Text).Trim()
                From = ([string]$txtAbrMailFrom.Text).Trim()
                UseSSL = [bool]$swAbrMailUseSSL.IsChecked
                Server = ([string]$txtAbrMailServer.Text).Trim()
                To = if ($toList.Count -gt 0) { @($toList) } else { @() }
                Port = $portVal
            }
            Report = [ordered]@{ Author = ([string]$txtAbrRptAuthor.Text).Trim() }
            UserFolder = [ordered]@{ Path = ([string]$txtAbrFolderPath.Text).Trim() }
        }
    }.GetNewClosure()
    # Also store in syncHash so click handlers always find it regardless of scope
    $syncHash.buildAbrConfig = $buildAbrConfig

    # Helper: validate required fields; returns $null on success or an error message
    $validateAbrRequired = {
        $missing = @()
        if ([string]::IsNullOrWhiteSpace($txtAbrCoFullName.Text)) { $missing += 'Full Name' }
        if ([string]::IsNullOrWhiteSpace($txtAbrCoShortName.Text)) { $missing += 'Short Name' }
        if ([string]::IsNullOrWhiteSpace($txtAbrCoContact.Text)) { $missing += 'Contact' }
        if ([string]::IsNullOrWhiteSpace($txtAbrCoEmail.Text)) { $missing += 'Email' }
        if ([string]::IsNullOrWhiteSpace($txtAbrRptAuthor.Text)) { $missing += 'Author' }
        if ([string]::IsNullOrWhiteSpace($txtAbrFolderPath.Text)) { $missing += 'Path' }
        if ($missing.Count -gt 0) {
            return "⚠ Required fields missing: $($missing -join ', ')"
        }
        return $null
    }.GetNewClosure()
    $syncHash.validateAbrRequired = $validateAbrRequired

    # New button — fills form data into a new file chosen via Save dialog
    $btnAbrNew = [Button]::new()
    $btnAbrNew.Content = '🆕 Create New'
    $btnAbrNew.Margin = '0,0,8,0'
    $btnAbrNew.AddClick({
            try {
                $btnAbrNew.IsEnabled = $false
                # Open a Save dialog so the user picks where the new file will live
                $storageProvider = [Window]::GetTopLevel($btnAbrNew).StorageProvider
                if ($null -eq $storageProvider) {
                    $syncHash.lblConfigStatus.Text = '⚠ Cannot open save dialog.'
                    return
                }
                $defaultDir = if ($IsWindows) {
                    [System.IO.Path]::Combine(
                        [System.IO.Path]::Combine($env:USERPROFILE, 'Documents', 'AsBuiltReport'))
                } else {
                    [System.IO.Path]::Combine(
                        [System.IO.Path]::Combine($env:HOME, 'AsBuiltReport'))
                }
                if (-not (Test-Path $defaultDir)) { New-Item -Path $defaultDir -ItemType Directory -Force | Out-Null }
                $saveOpts = [FilePickerSaveOptions]::new()
                $saveOpts.Title = 'Create New AsBuiltReport Config File'
                $saveOpts.SuggestedFileName = 'AsBuiltReport.json'
                $saveOpts.DefaultExtension = 'json'
                $file = $storageProvider.SaveFilePickerAsync($saveOpts).WaitForCompleted()
                if ($null -eq $file) { return }   # user cancelled
                if ($null -eq $file.Path) {
                    $syncHash.lblConfigStatus.Text = '⚠ Could not resolve file path from dialog.'
                    return
                }

                # Validate required fields before writing
                $validationError = & $syncHash.validateAbrRequired
                if ($null -ne $validationError) {
                    $syncHash.lblConfigStatus.Text = $validationError
                    return
                }

                # Write current form data to the chosen path
                $dest = $file.Path.LocalPath
                $cfg = & $syncHash.buildAbrConfig
                $destDir = Split-Path $dest -Parent
                if (-not (Test-Path $destDir)) { New-Item -Path $destDir -ItemType Directory -Force | Out-Null }
                $cfg | ConvertTo-Json -Depth 4 | Set-Content -Path $dest -Encoding UTF8

                # Update the AsBuiltReport Config File field so Generate can use it
                $txtAbrConfigPath.Text = $dest
                $syncHash.lblConfigStatus.Text = "✅ Created: $(Split-Path $dest -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Create failed: $_"
            } finally {
                $btnAbrNew.IsEnabled = $true
            }
        })

    # Load button — reads the path from $txtAbrConfigPath and populates fields
    $btnAbrLoad = [Button]::new()
    $btnAbrLoad.Content = '📂 Load from File'
    $btnAbrLoad.Margin = '0,0,8,0'
    $btnAbrLoad.AddClick({
            try {
                $btnAbrLoad.IsEnabled = $false
                $src = if ($txtAbrConfigPath.Text) { $txtAbrConfigPath.Text.Trim() } else { '' }
                if ([string]::IsNullOrWhiteSpace($src) -or -not (Test-Path $src)) {
                    $syncHash.lblConfigStatus.Text = '⚠ Set a valid AsBuiltReport.json path first.'
                    return
                }
                $j = Get-Content -Path $src -Raw | ConvertFrom-Json -AsHashtable
                & $loadAbrFields $j
                $syncHash.lblConfigStatus.Text = "✅ Loaded: $(Split-Path $src -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Load failed: $_"
            } finally {
                $btnAbrLoad.IsEnabled = $true
            }
        })

    # Helper: build the config ordered hashtable from current field values
    # Save button — opens a Save dialog when no path is set; otherwise writes in-place
    $btnAbrSave = [Button]::new()
    $btnAbrSave.Content = '💾 Save to File'
    $btnAbrSave.AddClick({
            try {
                $btnAbrSave.IsEnabled = $false
                $validationError = & $syncHash.validateAbrRequired
                if ($null -ne $validationError) {
                    $syncHash.lblConfigStatus.Text = $validationError
                    return
                }
                if ([string]::IsNullOrWhiteSpace($txtAbrConfigPath.Text)) {
                    $syncHash.lblConfigStatus.Text = '❌ Please provide a config file path before saving.'
                    return
                } else {
                    $dest = $txtAbrConfigPath.Text.Trim()
                }
                $cfg = & $syncHash.buildAbrConfig
                $destDir = Split-Path $dest -Parent
                if (-not (Test-Path $destDir)) { New-Item -Path $destDir -ItemType Directory -Force | Out-Null }
                $cfg | ConvertTo-Json -Depth 4 | Set-Content -Path $dest -Encoding UTF8
                $syncHash.lblConfigStatus.Text = "✅ Saved: $(Split-Path $dest -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Save failed: $_"
            } finally {
                $btnAbrSave.IsEnabled = $true
            }
        })

    # Action row (New + Load + Save)
    $abrActionRow = [StackPanel]::new()
    $abrActionRow.Orientation = 'Horizontal'
    $abrActionRow.Margin = '0,10,0,0'
    $abrActionRow.Children.Add($btnAbrNew)
    $abrActionRow.Children.Add($btnAbrLoad)
    $abrActionRow.Children.Add($btnAbrSave)

    $Text = [TextBlock]::new()
    $Text.Text = '* Required'
    $Text.FontSize = 12
    $Text.Margin = '0,0,0,8'
    $Text.TextAlignment = 'Right'

    # Content panel inside the expander
    $abrInnerPanel = [StackPanel]::new()
    $abrInnerPanel.Spacing = 2
    $abrInnerPanel.Margin = '4,4,4,8'
    $abrInnerPanel.Children.Add(($Text))
    $abrInnerPanel.Children.Add((New-SectionTitle '🏢 Company'))
    $abrInnerPanel.Children.Add((New-FormRow -Label '* Full Name' -Control $txtAbrCoFullName))
    $abrInnerPanel.Children.Add((New-FormRow -Label '* Short Name' -Control $txtAbrCoShortName))
    $abrInnerPanel.Children.Add((New-FormRow -Label '* Contact' -Control $txtAbrCoContact))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'Phone' -Control $txtAbrCoPhone))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'Address' -Control $txtAbrCoAddress))
    $abrInnerPanel.Children.Add((New-FormRow -Label '* Email' -Control $txtAbrCoEmail))
    $abrInnerPanel.Children.Add((New-SectionTitle '📝 Report'))
    $abrInnerPanel.Children.Add((New-FormRow -Label '* Author' -Control $txtAbrRptAuthor))
    $abrInnerPanel.Children.Add((New-SectionTitle '📧 Email'))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'SMTP Server' -Control $txtAbrMailServer))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'Port' -Control $txtAbrMailPort))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'From' -Control $txtAbrMailFrom))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'To (comma-sep.)' -Control $txtAbrMailTo))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'Body' -Control $txtAbrMailBody))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'Use SSL' -Control $swAbrMailUseSSL))
    $abrInnerPanel.Children.Add((New-FormRow -Label 'Credentials' -Control $swAbrMailCreds))
    $abrInnerPanel.Children.Add((New-SectionTitle '📁 User Folder'))
    $abrInnerPanel.Children.Add((New-FormRow -Label '* Path' -Control $txtAbrFolderPath))
    $abrInnerPanel.Children.Add($abrActionRow)

    # Expander — collapsed by default
    $abrExpander = [Expander]::new()
    $abrExpander.Header = '⚙️ AsBuiltReport Global Settings'
    $abrExpander.IsExpanded = $false
    $abrExpander.Margin = '0,8,0,0'
    $abrExpander.Content = $abrInnerPanel

    # ── Save Config Button ────────────────────────────────────────────────────────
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
                Tape = [ordered]@{
                    Library = $LvlTape; MediaPool = $LvlTape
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

    $btnSaveConfig = [Button]::new()
    $btnSaveConfig.Content = '💾 Save Config'
    $btnSaveConfig.HorizontalAlignment = 'Stretch'
    $btnSaveConfig.HorizontalContentAlignment = 'Center'
    $btnSaveConfig.Width = 196
    $btnSaveConfig.Margin = '0,0,4,0'

    $btnSaveConfig.AddClick({
            $destPath = $txtConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($destPath)) {
                $syncHash.lblConfigStatus.Text = '⚠ Please enter a destination path first.'
                return
            }

            try {
                # Ensure parent folder exists
                $parent = Split-Path $destPath -Parent
                if (-not [string]::IsNullOrEmpty($parent) -and -not (Test-Path $parent)) {
                    New-Item -Path $parent -ItemType Directory -Force | Out-Null
                }

                function Get-LevelVal ($cbo) { [int]([string]$cbo.SelectedItem).Substring(0, 1) }

                $configObj = Build-VbrConfigObject `
                    -ReportName ($txtReportName.Text.Trim()) `
                    -Style ([string]$cboStyle.SelectedItem) `
                    -Theme ([string]$cboDiagramTheme.SelectedItem) `
                    -Lang ([string]$cboLang.SelectedItem) `
                    -Port ([int]$txtPort.Text) `
                    -ColSize ([int]$txtColSize.Text) `
                    -EnableDiagrams ([bool]$swDiagrams.IsChecked) `
                    -ExportDiagrams ([bool]$swExportDia.IsChecked) `
                    -HWInv ([bool]$swHWInv.IsChecked) `
                    -NewIcons ([bool]$swNewIcons.IsChecked) `
                    -HealthCheck ([bool]$swHealthChk.IsChecked) `
                    -LvlInfrastructure (Get-LevelVal $cboLvlInfrastructure) `
                    -LvlTape (Get-LevelVal $cboLvlTape) `
                    -LvlInventory (Get-LevelVal $cboLvlInventory) `
                    -LvlStorage (Get-LevelVal $cboLvlStorage) `
                    -LvlReplication (Get-LevelVal $cboLvlReplication) `
                    -LvlCloudConnect (Get-LevelVal $cboLvlCloudConnect) `
                    -LvlJobs (Get-LevelVal $cboLvlJobs)

                $configObj | ConvertTo-Json -Depth 6 | Set-Content -Path $destPath -Encoding UTF8
                $syncHash.lblConfigStatus.Text = "✅ Config saved: $destPath"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Save failed: $_"
            }
        })

    # ── Load Config Button ────────────────────────────────────────────────────────
    $btnLoadConfig = [Button]::new()
    $btnLoadConfig.Content = '📂 Load Config'
    $btnLoadConfig.HorizontalAlignment = 'Stretch'
    $btnLoadConfig.HorizontalContentAlignment = 'Center'
    $btnLoadConfig.Width = 196
    $btnLoadConfig.Margin = '4,0,0,0'

    $btnLoadConfig.AddClick({
            $btnLoadConfig.IsEnabled = $false
            $srcPath = $txtConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($srcPath) -or -not (Test-Path $srcPath)) {
                $syncHash.lblConfigStatus.Text = '⚠ Config file not found.'
                return
            }

            try {
                $json = Get-Content -Path $srcPath -Raw -Encoding UTF8 | ConvertFrom-Json

                # Helper: find ComboBox index for a value, default to 0
                function Set-ComboByValue {
                    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This helper only updates GUI control selection state.', Scope = 'Function')]
                    param ($cbo, [string]$value)
                    for ($i = 0; $i -lt $cbo.Items.Count; $i++) {
                        if ([string]$cbo.Items[$i] -eq $value) { $cbo.SelectedIndex = $i; return }
                    }
                    $cbo.SelectedIndex = 0
                }

                # Helper: set InfoLevel combo (index = int value 0-3)
                function Set-LevelCombo {
                    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'This helper only updates GUI control selection state.', Scope = 'Function')]
                    param ($cbo, $value)
                    $idx = [Math]::Max(0, [Math]::Min(3, [int]$value))
                    $cbo.SelectedIndex = $idx
                }

                # Report section
                if ($json.Report.Name) { $txtReportName.Text = $json.Report.Name }
                if ($json.Report.Language) { Set-ComboByValue $cboLang $json.Report.Language }

                # Options section
                if ($null -ne $json.Options.BackupServerPort) { $txtPort.Text = [string]$json.Options.BackupServerPort }
                if ($json.Options.ReportStyle) { Set-ComboByValue $cboStyle $json.Options.ReportStyle }
                if ($null -ne $json.Options.DiagramColumnSize) { $txtColSize.Text = [string]$json.Options.DiagramColumnSize }
                if ($null -ne $json.Options.EnableDiagrams) { $swDiagrams.IsChecked = [bool]$json.Options.EnableDiagrams }
                if ($null -ne $json.Options.ExportDiagrams) { $swExportDia.IsChecked = [bool]$json.Options.ExportDiagrams }
                if ($null -ne $json.Options.EnableHardwareInventory) { $swHWInv.IsChecked = [bool]$json.Options.EnableHardwareInventory }
                if ($null -ne $json.Options.NewIcons) { $swNewIcons.IsChecked = [bool]$json.Options.NewIcons }
                if ($json.Options.DiagramTheme) { Set-ComboByValue $cboDiagramTheme $json.Options.DiagramTheme }

                # InfoLevel section
                if ($null -ne $json.InfoLevel) {
                    if ($null -ne $json.InfoLevel.Infrastructure) {
                        Set-LevelCombo $cboLvlInfrastructure $json.InfoLevel.Infrastructure.BackupServer
                    }
                    if ($null -ne $json.InfoLevel.Tape) {
                        Set-LevelCombo $cboLvlTape $json.InfoLevel.Tape.Library
                    }
                    if ($null -ne $json.InfoLevel.Inventory) {
                        Set-LevelCombo $cboLvlInventory $json.InfoLevel.Inventory.VI
                    }
                    if ($null -ne $json.InfoLevel.Storage) {
                        Set-LevelCombo $cboLvlStorage $json.InfoLevel.Storage.ONTAP
                    }
                    if ($null -ne $json.InfoLevel.Replication) {
                        Set-LevelCombo $cboLvlReplication $json.InfoLevel.Replication.Replica
                    }
                    if ($null -ne $json.InfoLevel.CloudConnect) {
                        Set-LevelCombo $cboLvlCloudConnect $json.InfoLevel.CloudConnect.Tenants
                    }
                    if ($null -ne $json.InfoLevel.Jobs) {
                        Set-LevelCombo $cboLvlJobs $json.InfoLevel.Jobs.Backup
                    }
                }

                # HealthCheck section — any true value means health checks are on
                if ($null -ne $json.HealthCheck) {
                    $anyHC = $json.HealthCheck.PSObject.Properties.Value |
                    Where-Object { $_ -is [System.Management.Automation.PSCustomObject] } |
                    ForEach-Object { $_.PSObject.Properties.Value } |
                    Where-Object { $_ -eq $true } |
                    Select-Object -First 1
                    $swHealthChk.IsChecked = ($null -ne $anyHC)
                }

                $syncHash.lblConfigStatus.Text = "✅ Config loaded: $(Split-Path $srcPath -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Load failed: $_"
            } finally {
                $btnLoadConfig.IsEnabled = $true
            }
        })

    # ── Open Config Button ────────────────────────────────────────────────────────
    $btnOpenConfig = [Button]::new()
    $btnOpenConfig.Content = '📝 Open Config'
    $btnOpenConfig.HorizontalAlignment = 'Stretch'
    $btnOpenConfig.HorizontalContentAlignment = 'Center'
    $btnOpenConfig.Width = 196
    $btnOpenConfig.Margin = '4,0,0,0'

    $btnOpenConfig.AddClick({
            $btnOpenConfig.IsEnabled = $false
            $srcPath = $txtConfigPath.Text.Trim()
            if ([string]::IsNullOrWhiteSpace($srcPath)) {
                $syncHash.lblConfigStatus.Text = '⚠ Please enter a config file path first.'
                return
            }
            if (-not (Test-Path $srcPath)) {
                $syncHash.lblConfigStatus.Text = '⚠ Config file not found.'
                return
            }
            try {
                Start-Process -FilePath $srcPath
                $syncHash.lblConfigStatus.Text = "📝 Opened: $(Split-Path $srcPath -Leaf)"
            } catch {
                $syncHash.lblConfigStatus.Text = "❌ Could not open file: $_"
            } finally {
                $btnOpenConfig.IsEnabled = $true
            }
        })

