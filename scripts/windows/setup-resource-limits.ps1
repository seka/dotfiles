param(
    [switch]$LimitWsl,
    [ValidateRange(1, 2147483647)]
    [int]$DockerCpus = 4,
    [ValidateRange(1, 2147483647)]
    [int]$DockerMemoryGiB = 4
)

$ErrorActionPreference = "Stop"

if (-not $IsWindows -and $PSVersionTable.PSEdition -eq "Core") {
    throw "This script is for Windows. Use scripts/macos/setup-resource-limits on macOS."
}

if ($LimitWsl) {
    $Path = Join-Path $HOME ".wslconfig"
    $Exists = [IO.File]::Exists($Path)
    $Original = if ($Exists) { [IO.File]::ReadAllText($Path) } else { "" }
    $Newline = if ($Original.Contains("`n") -and -not $Original.Contains("`r`n")) { "`n" } else { "`r`n" }
    $SectionPattern = [regex]'(?m)^[ \t]*\[(?<name>[^\]\r\n]+)\][^\r\n]*'
    $WslSections = @($SectionPattern.Matches($Original) | Where-Object {
        $_.Groups["name"].Value.Trim() -ieq "wsl2"
    })
    if ($WslSections.Count -gt 1) {
        throw "Multiple [wsl2] sections found in $Path."
    }

    if ($WslSections.Count -eq 0) {
        $Prefix = $Original
        if ($Prefix.Length -gt 0 -and -not $Prefix.EndsWith("`n")) {
            $Prefix += $Newline
        }
        $Prefix += "[wsl2]$Newline"
        $Body = ""
        $Suffix = ""
    } else {
        $HeaderEnd = $WslSections[0].Index + $WslSections[0].Length
        $NextHeader = $SectionPattern.Match($Original, $HeaderEnd)
        $SectionEnd = if ($NextHeader.Success) { $NextHeader.Index } else { $Original.Length }
        $Prefix = $Original.Substring(0, $HeaderEnd)
        $Body = $Original.Substring($HeaderEnd, $SectionEnd - $HeaderEnd)
        $Suffix = $Original.Substring($SectionEnd)
        if ($Body.Length -eq 0) {
            $Prefix += $Newline
        }
    }

    # These limits apply to the shared WSL 2 VM, including Docker Desktop's WSL backend.
    $Limits = [ordered]@{ processors = "$DockerCpus"; memory = "${DockerMemoryGiB}GB" }
    foreach ($Name in $Limits.Keys) {
        $Pattern = [regex]"(?im)^([ \t]*$Name[ \t]*=[ \t]*)[^\s;#]*"
        if ($Pattern.IsMatch($Body)) {
            $Body = $Pattern.Replace($Body, ('${1}' + $Limits[$Name]))
        } else {
            if ($Body.Length -gt 0 -and -not $Body.EndsWith("`n")) {
                $Body += $Newline
            }
            $Body += "$Name=$($Limits[$Name])$Newline"
        }
    }

    $Updated = $Prefix + $Body + $Suffix
    if ($Updated -cne $Original) {
        $Temporary = "$Path.tmp-$([guid]::NewGuid().ToString('N'))"
        try {
            [IO.File]::WriteAllText($Temporary, $Updated)
            if ($Exists) {
                if ([IO.File]::ReadAllText($Path) -cne $Original) {
                    throw "$Path changed during the update. Run the script again."
                }
                $Backup = "$Path.before-resource-limits-$(Get-Date -Format 'yyyyMMdd-HHmmss-fffffff')"
                [IO.File]::Replace($Temporary, $Path, $Backup)
                Write-Host "WSL settings backup: $Backup"
            } else {
                [IO.File]::Move($Temporary, $Path)
            }
        } finally {
            [IO.File]::Delete($Temporary)
        }
    }
    Write-Host "WSL 2: $DockerCpus vCPU, $DockerMemoryGiB GiB RAM. Applies when the WSL 2 VM starts again."
}

$OllamaSettings = [ordered]@{
    OLLAMA_MAX_LOADED_MODELS = "1"
    OLLAMA_NUM_PARALLEL = "1"
    OLLAMA_CONTEXT_LENGTH = "4096"
    OLLAMA_KEEP_ALIVE = "1m"
}
foreach ($Name in $OllamaSettings.Keys) {
    [Environment]::SetEnvironmentVariable($Name, $OllamaSettings[$Name], "User")
}
Write-Host "Ollama: 1 loaded model, 1 parallel request, 4096 default context tokens, 1m default keep-alive."
Write-Host "Restart Ollama to apply the settings."
