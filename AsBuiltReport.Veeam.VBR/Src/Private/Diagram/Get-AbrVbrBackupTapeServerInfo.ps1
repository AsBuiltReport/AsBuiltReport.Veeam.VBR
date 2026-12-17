function Get-AbrBackupTapeServerInfo {
    <#
    .SYNOPSIS
        Function to extract veeam backup & replication tape servers information.
    .DESCRIPTION
        Build a diagram of the configuration of Veeam VBR in PDF/PNG/SVG formats using Psgraph.
    .NOTES
        Version:        1.0.8
        Author:         AsBuiltReport Organization
        Twitter:        @asbuiltreport
        Github:         asbuiltreport
    .LINK
        https://github.com/AsBuiltReport/AsBuiltReport.Veeam.VBR
    #>
    [CmdletBinding()]
    [OutputType([System.Object[]])]

    param (
    )

    process {
        Write-PScriboMessage "Collecting Tape Servers information from $($VBRBackupServer)."
        try {

            $BackupTapeServersInfo = @()
            if ($TapeServer) {
                foreach ($TapeServerObj in $TapeServer) {

                    $Rows = @{
                        IP = Get-AbrNodeIP -Hostname $TapeServerObj.Name
                        Role = 'Tape Server'
                        State = switch ($TapeServerObj.IsAvailable) {
                            'True' { 'Available' }
                            'False' { 'Unavailable' }
                        }
                    }


                    $TempBackupTapeServersInfo = [PSCustomObject]@{
                        Name = if (Get-ValidateIP $TapeServerObj.Name) { "$($TapeServerObj.Name.toUpper())" } else { "$($TapeServerObj.Name.toUpper().split('.')[0])" }
                        Label = Add-NodeIcon -Name "$((Remove-SpecialCharacter -String $TapeServerObj.Name.split('.')[0] -SpecialChars '\').toUpper())" -IconType 'VBR_Tape_Server' -Align 'Center' -Rows $Rows -ImagesObj $Images -IconDebug $IconDebug -FontSize 18 -FontBold -TableBackgroundColor $MainGraphBGColor -CellBackgroundColor $MainGraphBGColor -FontColor $Fontcolor
                        Id = $TapeServerObj.Id
                    }

                    $BackupTapeServersInfo += $TempBackupTapeServersInfo
                }
            }

            return $BackupTapeServersInfo
        } catch {
            Write-PScriboMessage $_.Exception.Message
        }
    }
    end {}
}