function ConvertTo-HashToYN {
    <#
    .SYNOPSIS
        Used by As Built Report to convert array content true or false automatically to Yes or No.
    .DESCRIPTION

    .NOTES
        Version:        0.2.0
        Author:         AsBuiltReport Organization

    .EXAMPLE

    .LINK

    #>
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param (
        [Parameter (Position = 0, Mandatory)]
        [AllowEmptyString()]
        [System.Collections.Specialized.OrderedDictionary] $TEXT
    )

    $result = [ordered] @{}

    foreach ($item in $TEXT.GetEnumerator()) {
        try {
            $convertedValue = ConvertTo-TextYN -TEXT $item.Value -ErrorAction Stop 2>$null
        } catch {
            # Preserve values that cannot be converted.
            $convertedValue = $item.Value
        }

        $result[$item.Key] = $convertedValue
    }

    return $result
} # end