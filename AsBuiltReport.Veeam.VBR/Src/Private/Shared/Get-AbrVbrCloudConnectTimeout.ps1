function Get-AbrVbrCloudConnectTimeout {
    <#
    .SYNOPSIS
        Returns the timeout in seconds for Cloud Connect service provider queries.
    .DESCRIPTION
        Reads Options.CloudConnectTimeout from the report configuration. Falls back to 60 seconds
        when the option is missing or invalid (e.g. older report config files).
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param ()

    $Timeout = 0
    if ($Options -and [int]::TryParse("$($Options.CloudConnectTimeout)", [ref]$Timeout) -and $Timeout -ge 1) {
        return $Timeout
    }
    return 60
}
