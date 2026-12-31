function Get-AbrVbrPluginTypeName {
    <#
    .SYNOPSIS
        Returns the product name of a Veeam enterprise application plug-in type.
    .DESCRIPTION
        Get-VBRPluginJob and Get-VBRApplicationBackupJob use different names for the same plug-in
        (for example MSSQLPlugin and MSSQL). Unknown types are returned unchanged.
    .EXAMPLE
        Get-AbrVbrPluginTypeName -Type 'MSSQLPlugin'
        Microsoft SQL Server
    .LINK
        https://github.com/AsBuiltReport/AsBuiltReport.Veeam.VBR
    #>
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Position = 0)]
        [AllowNull()]
        [AllowEmptyString()]
        [string] $Type
    )

    switch ($Type) {
        { $_ -in 'RMAN', 'OracleRMAN' } { 'Oracle RMAN'; break }
        { $_ -in 'SAP', 'SAPHANA' } { 'SAP HANA'; break }
        'SAPOnOracle' { 'SAP on Oracle'; break }
        'SapOnMaxDB' { 'SAP on MaxDB'; break }
        { $_ -in 'MSSQL', 'MSSQLPlugin' } { 'Microsoft SQL Server'; break }
        'DB2Plugin' { 'IBM Db2'; break }
        'Iris' { 'InterSystems IRIS'; break }
        '' { '--'; break }
        default { $Type }
    }
}
