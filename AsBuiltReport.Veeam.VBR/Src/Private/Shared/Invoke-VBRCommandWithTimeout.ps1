function Invoke-VBRCommandWithTimeout {
    <#
    .SYNOPSIS
        Runs a Veeam cmdlet in an isolated runspace and aborts it after a timeout.
    .DESCRIPTION
        Some Veeam cmdlets (e.g. Cloud Connect cmdlets) block for a long time when a remote
        endpoint such as an unreachable Cloud Connect service provider does not answer.
        This helper runs the script block in a separate runspace of the current process
        (same pattern as Invoke-FindVBRViEntityWithTimeout, no ThreadJob dependency) and
        throws when it does not finish in time, so the caller's try/catch can log a
        warning and the report continues.
    .PARAMETER ScriptBlock
        The script block to run. Use param() to receive values from ArgumentList.
    .PARAMETER ArgumentList
        Arguments passed to the script block.
    .PARAMETER TimeoutSeconds
        Maximum number of seconds to wait. Default is 60.
    .EXAMPLE
        Invoke-VBRCommandWithTimeout -ScriptBlock { param($Provider) Get-VBRCloudSubUser -CloudProvider $Provider } -ArgumentList $CloudProvider -TimeoutSeconds 30
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [scriptblock]$ScriptBlock,

        [Parameter()]
        [object[]]$ArgumentList,

        [Parameter()]
        [ValidateRange(1, 3600)]
        [int]$TimeoutSeconds = 60
    )

    # A new runspace does not inherit modules from the caller. Import the Veeam module
    # the caller already uses (by path) so the cmdlets are available without autoload.
    $iss = [System.Management.Automation.Runspaces.InitialSessionState]::CreateDefault()
    $VeeamModule = Get-Module -Name 'Veeam.Backup.PowerShell' | Select-Object -First 1
    if ($VeeamModule) {
        $iss.ImportPSModule([string[]]@($VeeamModule.Path))
    }
    $runspace = [runspacefactory]::CreateRunspace($iss)
    $runspace.Open()
    $ps = [powershell]::Create()
    $ps.Runspace = $runspace

    try {
        $null = $ps.AddScript($ScriptBlock.ToString())
        foreach ($Argument in $ArgumentList) {
            $null = $ps.AddArgument($Argument)
        }

        $async = $ps.BeginInvoke()

        if (-not $async.AsyncWaitHandle.WaitOne($TimeoutSeconds * 1000)) {
            # Do not wait for the stop: a hung Veeam cmdlet may not honour it.
            try { $null = $ps.BeginStop($null, $null) } catch { Out-Null }
            throw "Veeam command timed out after $TimeoutSeconds seconds."
        }

        $result = $ps.EndInvoke($async)
        if ($ps.HadErrors -and $ps.Streams.Error.Count -gt 0) {
            throw $ps.Streams.Error[0].Exception
        }
        return $result
    } finally {
        if ($ps.InvocationStateInfo.State -ne 'Running' -and $ps.InvocationStateInfo.State -ne 'Stopping') {
            $ps.Dispose()
            $runspace.Dispose()
        }
    }
}
