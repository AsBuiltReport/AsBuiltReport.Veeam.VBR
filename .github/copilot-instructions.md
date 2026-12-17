# Copilot Instructions for AsBuiltReport.Veeam.VBR

## Project Overview

This module generates as-built documentation reports (HTML, Word, Text) for Veeam Backup & Replication (VBR) infrastructure. It plugs into the [AsBuiltReport](https://github.com/AsBuiltReport/AsBuiltReport.Core) framework via `Invoke-AsBuiltReport.Veeam.VBR`, the main report entry point. The module also exposes standalone diagram export and log collection commands.

**Runtime constraint:** The module supports Windows PowerShell 5.1 and PowerShell 7. Veeam v12 environments must be reported from Windows PowerShell 5.1; Veeam v13 environments use PowerShell 7. Veeam v12+ through v13.1 are supported, v13.2 and earlier Veeam v11 releases are unsupported, and Community Edition is unsupported. Report generation requires the Veeam Backup Administrator role and an elevated console.

## Build, Test, and Lint

PSScriptAnalyzer runs automatically on push/PR via `.github/workflows/PSScriptAnalyzer.yml`. To run it locally:

```powershell
Invoke-ScriptAnalyzer -Path .\AsBuiltReport.Veeam.VBR\Src -Recurse -Settings .\.github\workflows\PSScriptAnalyzerSettings.psd1
```

There is no build script and no Pester test suite. To lint one changed script, pass its path without `-Recurse`, for example:

```powershell
Invoke-ScriptAnalyzer -Path .\AsBuiltReport.Veeam.VBR\Src\Private\Report\Get-AbrVbrBackupRepository.ps1 -Settings .\.github\workflows\PSScriptAnalyzerSettings.psd1
```

The CI settings fail on errors but allow warnings and informational findings. The module can be smoke-tested by importing `.\AsBuiltReport.Veeam.VBR\AsBuiltReport.Veeam.VBR.psd1`; report execution itself requires a Veeam server and the dependency modules listed in `README.md`.

## Architecture

```
AsBuiltReport.Veeam.VBR.psd1/.psm1   ← module metadata; psm1 dot-sources and exports functions
Src/Public/Invoke-AsBuiltReport...   ← report entry point and orchestration
Src/Public/Export-AsBuiltReport...   ← standalone diagram export entry point
Src/Public/Get-AbrVbrLog.ps1         ← diagnostic log collection
Src/Private/Report/*.ps1              ← report sections and Veeam/report helpers
Src/Private/Diagram/*.ps1             ← diagram data collection, Graphviz primitives, rendering
Src/Private/Shared/*.ps1              ← shared conversion, validation, and timeout helpers
Src/Private/Gui/*.ps1                 ← PowerShell Core GUI, loaded only on Core
AsBuiltReport.Veeam.VBR.json          ← user-facing Report, Options, InfoLevel, HealthCheck schemas
```

The AsBuiltReport.Core framework calls `Invoke-AsBuiltReport.Veeam.VBR` with `$Target` and `$Credential` and supplies the parsed report configuration. The entry point validates the host, loads Veeam/dependency modules, establishes a VBR session, caches shared Veeam data, and then invokes report sections in infrastructure, tape, inventory, storage, replication, Cloud Connect, and jobs groups. Configuration is copied into `$script:Report`, `$script:InfoLevel`, `$script:Options`, and `$script:TextInfo`; PScribo `Section` blocks provide the document hierarchy.

The module manifest does not enumerate every implementation file. `AsBuiltReport.Veeam.VBR.psm1` discovers files under `Src/Public`, `Src/Private/Shared`, `Src/Private/Diagram`, and `Src/Private/Report`, dot-sources them, and exports their base names. GUI files are added/exported only when `$PSVersionTable.PSEdition -eq 'Core'`.

## Key Conventions

### Function & Variable Naming

- Report section functions: `Get-AbrVbr<FeatureName>` (e.g., `Get-AbrVbrBackupRepository`)
- Diagram functions: `Get-Abr<DiagramType>` (e.g., `Get-AbrVbrDiagramBackupProxy`)
- Output collection: `$OutObj` (array), individual item: `$inObj` (ordered hashtable)
- Script-scope config: `$script:InfoLevel`, `$script:HealthCheck`, `$script:Options`, `$script:TextInfo`
- Public functions belong under `Src/Public`; keep reusable implementation in the matching `Src/Private` area rather than defining nested functions in report scripts.

### Standard Report Section Structure

Every `Get-AbrVbr*` function follows this skeleton:

```powershell
function Get-AbrVbr<Name> {
    [CmdletBinding()]
    param()

    begin {
        Write-PScriboMessage "Discovering Veeam VBR <Name>."
        Show-AbrDebugExecutionTime -Start -TitleMessage '<Name>'
    }

    process {
        try {
            [Array]$Data = Get-VBR<ObjectType> | Sort-Object -Property Name
            if ($Data) {
                $OutObj = @()
                foreach ($Item in $Data) {
                    try {
                        $inObj = [ordered] @{
                            'Name'   = $Item.Name
                            'Status' = $Item.Status
                            # ...
                        }
                        $OutObj += [pscustomobject](ConvertTo-HashToYN $inObj)
                    } catch {
                        Write-PScriboMessage -IsWarning "<Name>: $($_.Exception.Message)"
                    }
                }

                if ($HealthCheck.<Category>.<Section>) {
                    # Apply Set-Style -Style Warning/Critical/OK to $OutObj rows
                }

                Section -Style Heading3 '<Title>' {
                    $OutObj | Table -Name '<Title>'
                }

                if ($InfoLevel.<Category>.<Section> -ge 2) {
                    # Detailed per-item sub-sections
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning "<Name> Section: $($_.Exception.Message)"
        }
    }
    end {
        Show-AbrDebugExecutionTime -End -TitleMessage '<Name>'
    }
}
```

### InfoLevel Gates

InfoLevel values (0–3) come from `$script:InfoLevel.<Category>.<Section>`:

- `0` — section disabled entirely
- `1` — summary table
- `2` — advanced summary (additional columns or sub-tables)
- `3` — full detail (per-item sections, hardware inventory, etc.)

Gate detailed content with:
```powershell
if ($InfoLevel.Infrastructure.BR -ge 2) { ... }
```

### Health Check Highlighting

Health checks are boolean flags from `$script:HealthCheck.<Category>.<Section>`. When enabled, apply PScribo styles to `$OutObj` rows before passing to `Table`:

```powershell
if ($HealthCheck.Infrastructure.BR) {
    $OutObj | Where-Object { $_.'Status' -ne 'OK' } | Set-Style -Style Warning -Property 'Status'
}
```

Available styles: `OK`, `Warning`, `Critical`, `Info`.

### Boolean Display

Always wrap the final `$inObj` hashtable with `ConvertTo-HashToYN` to convert `$true`/`$false` to `"Yes"`/`"No"`:

```powershell
$OutObj += [pscustomobject](ConvertTo-HashToYN $inObj)
```

### Report Table and Data Conventions

- Use `[PSCustomObject]` for PScribo table rows and set `ColumnWidths` for tables; list tables commonly use `40, 60`.
- Sort primary object properties alphanumerically and perform safe discovery/API calls at the start of a script.
- Keep table labels readable and use English comments only for non-obvious reasoning.
- Do not duplicate report-section logic in diagram data collectors; diagram `Get-Abr*Info` functions collect their own Veeam data.

### Veeam API Usage

- Primary: `Veeam.Backup.PowerShell` cmdlets (`Get-VBRJob`, `Get-VBRBackupRepository`, etc.) — must be loaded on the VBR server
- Low-level: Direct assembly calls for objects not exposed via cmdlets, e.g. `[Veeam.Backup.Core.CBackupJob]::GetAll()` for Nutanix jobs
- Remote system info: `New-CimSession` + `Get-CimInstance` (Win32_ComputerSystem, Win32_OperatingSystem, Win32_Processor)
- Credentials/connectivity handled by `New-VBRConnection.ps1` and `Get-AbrVbrServerConnection.ps1`
- Workgroup-authenticated servers require `Options.PSDefaultAuthentication = 'Negotiate'`; otherwise some sections may be unavailable.
- Avoid direct IP targets; the entry point rejects IPv4 addresses because the VBR connection workflow expects a resolvable server name.

### PScribo Document Building

Use PScribo primitives inside `Section` blocks:
- `Table` — structured data output
- `Paragraph` — free text
- `BlankLine` — spacing
- `Image` — diagrams/charts
- `Section -Style Heading2/Heading3/Heading4` — nested sections

Charts are generated via `AsBuiltReport.Chart` (`New-BarChart`, `New-StackedBarChart`) and diagrams via `New-AbrDiagram` from `AsBuiltReport.Diagram`.

## Diagram Conventions

### Library & Rendering Stack

Diagrams use **PSGraph** (PowerShell wrapper for Graphviz). The rendering pipeline is:

```
Invoke-AsBuiltReport.Veeam.VBR.ps1
  → Get-AbrVbrDiagrammer.ps1          (resolves options and VBR diagram content)
    → Get-AbrDiag*.ps1                (emit Node/Edge/SubGraph primitives inline)
    → New-AbrDiagram                  (builds and renders Graphviz output)
```

### File Naming & Location

All diagram code lives in `Src/Private/Diagram/`. Three sub-categories of files exist:

| Prefix | Role | Example |
|---|---|---|
| `Get-AbrDiag*.ps1` | Emit nodes/edges for one diagram type | `Get-AbrDiagBackupToRepo.ps1` |
| `Get-Abr*Info.ps1` | Collect Veeam data for diagrams | `Get-AbrBackupRepoInfo.ps1` |
| Everything else | Helpers / orchestration | `Get-AbrVbrDiagrammer.ps1`, `Images.ps1` |

Diagram data-collection functions (`Get-Abr*Info.ps1`) are **separate** from report data functions. Do not reuse report `Get-AbrVbr*` functions inside diagram code.

### Graph Primitives

PSGraph maps directly to Graphviz DOT. The four primitives used throughout:

```powershell
# `New-AbrDiagram` supplies the root Graph, defaults, title, and signature.
# `Get-AbrVbrDiagrammer` passes VBR-specific primitives as -InputObject.
Get-AbrDiagBackupServer                # emits Node definitions inline
Get-AbrDiagBackupToRepo                # emits Node + Edge definitions inline
```

`Get-AbrDiag*` functions output PSGraph primitives **directly to the pipeline**. `Get-AbrVbrDiagrammer` collects those primitives and passes them to `New-AbrDiagram`.

### Node Labels: `Add-HtmlNodeTable` and `Add-HtmlSubGraph`

Nodes use `shape = 'plain'` with an HTML table as their label. Two helper functions build these labels:

```powershell
# Single group of items with icons
$label = Add-HtmlNodeTable `
    -Name       'WanAccelNodes' `
    -inputObject ($WanAccels | ForEach-Object { $_.Name.Split('.')[0] }) `
    -iconType   'VBR_Wan_Accel' `
    -ColumnSize $ColumnSize `
    -Subgraph                           # wrap in a rounded border
    -SubgraphLabel 'WAN Accelerators' `
    -SubgraphIconType 'VBR_Wan_Accel'

Node WanAccelServer @{ Label = $label; shape = 'plain' }

# Nest multiple node tables into one container
$combined = Add-HtmlSubGraph `
    -Name       'ReposSubGraph' `
    -TableArray @($localTable, $dedupTable, $cloudTable) `
    -Label      'Backup Repositories' `
    -TableStyle 'dashed,rounded'

Node MainSubGraph @{ Label = $combined; shape = 'plain' }
```

Always strip FQDNs to short names for readability: `$_.Name.Split('.')[0]`.

### Edges

```powershell
Edge BackupServers -To HvProxies @{ minlen = 3 }
```

`minlen` controls minimum edge length (spacing). Use `3` as the standard value between major node groups.

### Icon Resolution

Icon names are resolved through `Get-AbrIconType` (maps Veeam object type strings → icon keys) and the `Images.ps1` dictionary (maps icon keys → PNG filenames). When adding a new node type, check both files for the correct key rather than guessing the icon name.

### Diagram Types

There are 12 named diagram types (the `ValidateSet` in `Get-AbrVbrDiagrammer`):

```
Backup-Infrastructure          # always generated when EnableDiagrams = true
Backup-to-Repository
Backup-to-Sobr
Backup-to-vSphere-Proxy
Backup-to-HyperV-Proxy
Backup-to-File-Proxy
Backup-to-WanAccelerator       # only if WAN accelerators exist
Backup-to-Tape                 # only if tape servers + libraries exist
Backup-to-ProtectedGroup
Backup-to-CloudConnect
Backup-to-CloudConnect-Tenant
Backup-to-HACluster
```

Each type maps to a specific `Get-AbrDiag*.ps1` function (or set of functions) called inside `Get-AbrVbrDiagrammer`.

### Themes

Three themes (`$Options.DiagramTheme`): `White` (default), `Black`, `Neon`. `Get-AbrVbrDiagrammer` applies VBR-specific theme state before collecting primitives, and passes rendering colors to `New-AbrDiagram`.

### Embedding Diagrams in the Report

Diagrams are rendered to **Base64** and embedded inline with PScribo's `Image` primitive:

```powershell
$Graph = Get-AbrVbrDiagrammer -DiagramType 'Backup-Infrastructure' -DiagramOutput base64

Section -Style Heading2 'Backup Infrastructure Diagram' {
    Image -Base64 $Graph -Text 'Backup Infrastructure Diagram' -Align Center `
          -Width $BestAspectRatio.Width -Height $BestAspectRatio.Height
}
```

`$BestAspectRatio` is computed from report output dimensions to maintain proportions. When `$Options.ExportDiagrams` is set, diagrams are also written to disk in `$Options.ExportDiagramsFormat` (png/svg/pdf).

### Adding a New Diagram Type

1. Add a `Get-Abr*Info.ps1` data-collection function if new Veeam data is needed.
2. Create `Get-AbrDiagBackupTo<Type>.ps1` — emit `Node`/`Edge`/`SubGraph` primitives inside the function body (no `return`).
3. Add the new type string to the `ValidateSet` in `Get-AbrVbrDiagrammer.ps1` and add a matching branch that calls the diagram function before invoking `New-AbrDiagram`.
4. Add conditional invocation in `Invoke-AsBuiltReport.Veeam.VBR.ps1` (guarded by relevant `$Options.EnableDiagrams` and data-existence checks).

## Adding a New Report Section

1. Create `Src/Private/Report/Get-AbrVbr<Name>.ps1` following the skeleton above.
2. Add the call in `Invoke-AsBuiltReport.Veeam.VBR.ps1` inside the appropriate `Section` block, gated by the relevant `$InfoLevel` check.
3. Add corresponding `InfoLevel` and `HealthCheck` keys to `AsBuiltReport.Veeam.VBR.json` if introducing a new category.
4. The `.psm1` auto-discovers and dot-sources all files under `Src/` — no manifest changes needed.

## Contribution and Compatibility Changes

- Keep changes focused; significant work should be discussed before implementation.
- Target pull requests at `dev`, update `CHANGELOG.md` and `README.md` for user-visible changes, and use the repository pull request template.
- Base new work on `dev` and rebase onto `upstream/dev` before opening a pull request.
- Preserve compatibility with the supported Veeam/PowerShell combinations and test against a real VBR environment when changing Veeam API behavior.

## PR & Branch Workflow

- Target PRs against the `dev` branch (not `main`)
- Rebase onto `upstream/dev` before opening a PR
- PSScriptAnalyzer must pass (enforced by CI)
- Follow existing indentation and style — no style-only reformatting PRs
