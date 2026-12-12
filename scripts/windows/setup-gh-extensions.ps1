$ErrorActionPreference = "Stop"

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    throw "gh was not found. Install GitHub CLI with winget and rerun setup-gh-extensions.ps1."
}

$Extensions = @(
    "github/gh-stack"    # stacked PR の管理（pr スキルで使う）
    "seachicken/gh-poi"  # マージ済みのローカルブランチと worktree の削除
    "dlvhdr/gh-dash"     # PR・issue のターミナル UI
)

# gh extension install は導入済みだと失敗するため、未導入の拡張だけを導入する。
$Installed = (& gh extension list) -join "`n"
if ($LASTEXITCODE -ne 0) {
    throw "Could not list gh extensions."
}
foreach ($Extension in $Extensions) {
    if ($Installed.Contains($Extension)) {
        Write-Host "$Extension is already installed."
        continue
    }
    & gh extension install $Extension
    if ($LASTEXITCODE -ne 0) {
        throw "Could not install $Extension."
    }
}
