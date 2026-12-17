function Get-AbrBackupEntraIDInfo {
    <#
    .SYNOPSIS
        Function to extract veeam backup & replication entra id information.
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
        Write-PScriboMessage "Collecting Entra ID information from $($VBRBackupServer)."
        try {
            if ($InfoLevel.Inventory.EntraID -eq 0) { return }
            $EntraIDInfo = @()
            if ($EntraIDObjs) {
                foreach ($EntraID in $EntraIDObjs) {

                    $Rows = @{
                        Region = $EntraID.Region
                        CacheRepository = $EntraID.CacheRepository.Name
                    }

                    $TempEntraIDInfo = [PSCustomObject]@{
                        Name = $EntraID.Name.toUpper()
                        Label = Add-NodeIcon -FontBold -Name "$($EntraID.Name.toUpper())" -IconType 'VBR_Microsoft_Entra_ID' -Align 'Center' -Rows $Rows -ImagesObj $Images -IconDebug $IconDebug -TableBackgroundColor $MainGraphBGColor -CellBackgroundColor $MainGraphBGColor -FontColor $Fontcolor
                        AditionalInfo = $Rows
                    }
                    $EntraIDInfo += $TempEntraIDInfo
                }
            }

            return $EntraIDInfo
        } catch {
            Write-PScriboMessage $_.Exception.Message
        }
    }
    end {}
}