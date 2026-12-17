function Invoke-VBRCommandWithTimeout {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [scriptblock]$ScriptBlock,

        [Parameter()]
        [object[]]$ArgumentList,

        [Parameter()]
        [int]$TimeoutSeconds = 60
    )

    $job = Start-ThreadJob -ScriptBlock $ScriptBlock -ArgumentList $ArgumentList

    if (Wait-Job -Job $job -Timeout $TimeoutSeconds) {
        $result = Receive-Job -Job $job -ErrorAction Stop
        Remove-Job -Job $job -Force
        return $result
    } else {
        Stop-Job -Job $job
        Remove-Job -Job $job -Force
        throw "Veeam command timed out after $TimeoutSeconds seconds."
    }
}
