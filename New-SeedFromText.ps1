function Get-Bip39Wordlist {
    <#
    .SYNOPSIS
    Fetch the official BIP39 wordlist.
    #>
    $url = 'https://raw.githubusercontent.com/bitcoin/bips/master/bip-0039/english.txt'
    $response = Invoke-RestMethod -Uri $url
    return $response -split "`n"
}

function Generate-SeedPhrase {
    <#
    .SYNOPSIS
    Generate a 24-word seed phrase from any input text.
    .PARAMETER InputPhrase
    The input text to generate seed phrase from
    #>
    param(
        [Parameter(Mandatory=$true)]
        [string]$InputPhrase
    )
    
    # Get the BIP39 wordlist
    $wordlist = Get-Bip39Wordlist
    
    # Generate SHA256 hash from input
    $hasher = [System.Security.Cryptography.SHA256]::Create()
    $hashBytes = $hasher.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($InputPhrase))
    $hashHex = [System.BitConverter]::ToString($hashBytes) -replace '-', ''
    $hasher.Dispose()
    
    # Convert hash to binary (each hex digit to 4 bits)
    $binary = ""
    for ($i = 0; $i -lt $hashHex.Length; $i++) {
        $hexChar = $hashHex[$i]
        $intValue = [Convert]::ToInt32($hexChar, 16)
        $binaryBits = [Convert]::ToString($intValue, 2).PadLeft(4, '0')
        $binary += $binaryBits
    }
    
    # Generate 24 words using 11 bits each
    $seedPhrase = @()
    for ($i = 0; $i -lt 24; $i++) {
        # Extract 11 bits for each word
        $startIndex = $i * 11
        $endIndex = $startIndex + 11
        
        # Handle case where we need padding
        if ($endIndex -gt $binary.Length) {
            $bits = $binary.Substring($startIndex).PadRight(11, '0')
        } else {
            $bits = $binary.Substring($startIndex, 11)
        }
        
        # Convert bits to word index (0-2047)
        $index = [Convert]::ToInt32($bits, 2) % 2048
        $seedPhrase += $wordlist[$index]
    }
    
    return $seedPhrase
}

# Example usage
$userInput = Read-Host "Enter your memorable text (press Enter for default: 'We are all Satoshi')"
if ([string]::IsNullOrWhiteSpace($userInput)) {
    $inputText = "We are all Satoshi"
} else {
    $inputText = $userInput
}

Write-Output "Using input: '$inputText'"
Write-Output ""

$seedPhrase = Generate-SeedPhrase -InputPhrase $inputText

# Display the seed phrase
Write-Output "Generated 24-word seed phrase:"
for ($i = 0; $i -lt $seedPhrase.Length; $i++) {
    Write-Output "$($i + 1). $($seedPhrase[$i])"
}
