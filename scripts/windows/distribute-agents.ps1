param(
    [ValidateSet("claude", "codex", "gemini", "antigravity", "copilot")]
    [string[]]$Target,
    [string[]]$Agent,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$DotfilesRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
$SourceDirectory = Join-Path $DotfilesRoot "ai-agents\agents"
if (-not $Target) {
    $Target = @("claude", "codex", "gemini", "antigravity", "copilot")
}

function Get-AgentDestination([string]$Name) {
    switch ($Name) {
        "claude" { return (Join-Path $HOME ".claude\agents") }
        "codex" { return (Join-Path $HOME ".codex\agents") }
        "gemini" { return (Join-Path $HOME ".gemini\agents") }
        "antigravity" { return (Join-Path $HOME ".gemini\config\agents") }
        "copilot" { return (Join-Path $HOME ".copilot\agents") }
    }
}

function Assert-SafeAgentDestination([string]$Destination) {
    $HomePath = [IO.Path]::GetFullPath($HOME).TrimEnd([IO.Path]::DirectorySeparatorChar)
    $HomePrefix = $HomePath + [IO.Path]::DirectorySeparatorChar
    $Current = [IO.Path]::GetFullPath($Destination)
    if (-not $Current.StartsWith($HomePrefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Agent destination is outside the home directory: $Destination"
    }
    while ($Current -ne $HomePath) {
        $Existing = Get-Item -LiteralPath $Current -Force -ErrorAction SilentlyContinue
        if ($Existing -and ($Existing.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "Agent destination parent is a reparse point: $Current"
        }
        if ($Existing -and -not $Existing.PSIsContainer) {
            throw "Agent destination parent is not a directory: $Current"
        }
        $Current = Split-Path -Parent $Current
    }
}

function ConvertTo-TomlBasicStringContent([string]$Value) {
    $Builder = [Text.StringBuilder]::new()
    for ($Index = 0; $Index -lt $Value.Length; $Index++) {
        switch ([int][char]$Value[$Index]) {
            92 { [void]$Builder.Append('\\') }
            34 { [void]$Builder.Append('\"') }
            10 { [void]$Builder.Append('\n') }
            13 { [void]$Builder.Append('\r') }
            9 { [void]$Builder.Append('\t') }
            8 { [void]$Builder.Append('\b') }
            12 { [void]$Builder.Append('\f') }
            default { [void]$Builder.Append($Value[$Index]) }
        }
    }
    return $Builder.ToString()
}

function Get-AgentOutput([string]$TargetName, [string]$Name, [string]$Description, [string]$Body) {
    switch ($TargetName) {
        "codex" {
            $EscapedName = ConvertTo-TomlBasicStringContent $Name
            $EscapedDescription = ConvertTo-TomlBasicStringContent $Description
            $EscapedBody = ConvertTo-TomlBasicStringContent $Body
            return "name = `"$EscapedName`"`ndescription = `"$EscapedDescription`"`ndeveloper_instructions = `"$EscapedBody\n`"`n"
        }
        "claude" {
            $Metadata = "---`nname: $Name`ndescription: $Description`n"
            if ($Name -eq "reviewer") { $Metadata += "tools: Read, Grep, Glob`n" }
            return "$Metadata---`n$Body`n"
        }
        "gemini" {
            $Metadata = "---`nname: $Name`ndescription: $Description`nkind: local`n"
            if ($Name -eq "reviewer") { $Metadata += "tools:`n  - read_file`n  - grep_search`n" }
            return "$Metadata---`n$Body`n"
        }
        "antigravity" {
            $Metadata = "---`nname: $Name`ndescription: $Description`nsubagent: true`nmainAgent: false`n"
            if ($Name -eq "reviewer") { $Metadata += "tools:`n  - read_file`n" }
            return "$Metadata---`n$Body`n"
        }
        "copilot" {
            $Metadata = "---`nname: $Name`ndescription: $Description`n"
            if ($Name -eq "reviewer") { $Metadata += "tools: [`"read`", `"search`"]`n" }
            return "$Metadata---`n$Body`n"
        }
    }
}

$Templates = @{}
foreach ($File in (Get-ChildItem -LiteralPath $SourceDirectory -Filter "*.md" -File)) {
    $Content = [IO.File]::ReadAllText($File.FullName)
    $FrontMatter = [regex]::Match($Content, '\A---\r?\n(?<Metadata>.*?)\r?\n---\r?\n(?<Body>[\s\S]*)\z')
    if (-not $FrontMatter.Success) { throw "Agent template has invalid front matter: $($File.FullName)" }
    $Metadata = $FrontMatter.Groups["Metadata"].Value
    $NameMatch = [regex]::Match($Metadata, '(?m)^name:[ \t]*(?<Value>[^\r\n]+)\r?$')
    $DescriptionMatch = [regex]::Match($Metadata, '(?m)^description:[ \t]*(?<Value>[^\r\n]+)\r?$')
    $Name = $NameMatch.Groups["Value"].Value.Trim()
    $Description = $DescriptionMatch.Groups["Value"].Value.Trim()
    $Body = $FrontMatter.Groups["Body"].Value.TrimEnd()
    if ($Name -ne $File.BaseName -or $Name -cnotmatch '^[a-z0-9]+(-[a-z0-9]+)*$' -or -not $Description -or -not $Body) {
        throw "Agent template name, description, or body is invalid: $($File.FullName)"
    }
    if ($Templates.ContainsKey($Name)) { throw "Duplicate agent name: $Name" }
    $Templates[$Name] = [pscustomobject]@{ Name = $Name; Description = $Description; Body = $Body }
}
if ($Templates.Count -eq 0) { throw "No agent templates found in $SourceDirectory" }
foreach ($Name in $Agent) {
    if (-not $Templates.ContainsKey($Name)) { throw "Agent not found: $Name" }
}

$Plans = @()
foreach ($TargetName in ($Target | Select-Object -Unique)) {
    $Destination = Get-AgentDestination $TargetName
    Assert-SafeAgentDestination $Destination
    foreach ($Definition in $Templates.Values) {
        if ($Agent -and $Definition.Name -cnotin $Agent) { continue }
        $Extension = switch ($TargetName) {
            "codex" { ".toml" }
            "copilot" { ".agent.md" }
            default { ".md" }
        }
        $Generated = Join-Path $DotfilesRoot "ai-agents\.generated\agents\$TargetName\$($Definition.Name)$Extension"
        $DestinationFile = Join-Path $Destination "$($Definition.Name)$Extension"
        $Output = Get-AgentOutput $TargetName $Definition.Name $Definition.Description $Definition.Body
        $Existing = Get-Item -LiteralPath $DestinationFile -Force -ErrorAction SilentlyContinue
        if ($Existing) {
            if (-not $Existing.PSIsContainer -and -not ($Existing.Attributes -band [IO.FileAttributes]::ReparsePoint) -and
                [IO.File]::ReadAllText($Existing.FullName) -ceq $Output) { continue }
            throw "Agent definition already exists with different content: $DestinationFile"
        }
        $Plans += [pscustomobject]@{ TargetName = $TargetName; Generated = $Generated; Destination = $DestinationFile; Output = $Output }
    }
}

foreach ($Plan in $Plans) {
    if (-not $DryRun) {
        [IO.Directory]::CreateDirectory((Split-Path -Parent $Plan.Generated)) | Out-Null
        [IO.File]::WriteAllText($Plan.Generated, $Plan.Output, [Text.UTF8Encoding]::new($false))
        [IO.Directory]::CreateDirectory((Split-Path -Parent $Plan.Destination)) | Out-Null
        [IO.File]::WriteAllText($Plan.Destination, $Plan.Output, [Text.UTF8Encoding]::new($false))
    }
    $Action = if ($DryRun) { "PLAN" } else { "COPY" }
    Write-Host "$Action $($Plan.Generated) -> $($Plan.Destination)"
}
$Result = if ($DryRun) { "planned" } else { "distributed" }
Write-Host "$($Plans.Count) agent definitions $Result."
