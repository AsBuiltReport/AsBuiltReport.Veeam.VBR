function Get-AbrBackupTapeLibraryInfo {
    <#
    .SYNOPSIS
        Function to extract veeam backup & replication tape libraries information.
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

    param (
        [string] $TapeServer
    )

    process {
        Write-PScriboMessage "Collecting Tape Library information from $($VBRBackupServer)."
        try {

            if ($TapeServer) {
                $TapeLibraries = $TapeLibrary | Where-Object { $_.TapeServerId -eq $TapeServer.Id }
            } else { $TapeLibraries = $TapeLibrary }

            $BackupTapelibraryInfo = @()
            if ($TapeLibraries) {
                foreach ($TL in $TapeLibraries) {

                    $Rows = [ordered ]@{
                        Role = 'Tape Library'
                        State = $TL.State
                        Type = $TL.Type
                    }


                    $TempBackupTapelibraryInfo = [PSCustomObject]@{
                        Name = "$((Remove-SpecialCharacter -String $TL.Name -SpecialChars '\').toUpper())_$(Get-Random)"
                        Label = Add-NodeIcon -Name "$((Remove-SpecialCharacter -String $TL.Name.split('.')[0] -SpecialChars '\').toUpper())" -IconType 'VBR_Tape_Library' -Align 'Center' -Rows $Rows -ImagesObj $Images -IconDebug $IconDebug -FontSize 18 -FontBold -TableBackgroundColor $MainGraphBGColor -CellBackgroundColor $MainGraphBGColor -FontColor $Fontcolor
                        TapeServerId = $TL.TapeServerId
                        Id = $TL.Id
                    }

                    $BackupTapelibraryInfo += $TempBackupTapelibraryInfo
                }
            }

            return $BackupTapelibraryInfo
        } catch {
            Write-PScriboMessage $_.Exception.Message
        }
    }
    end {}
}