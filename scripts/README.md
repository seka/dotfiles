# Setup scripts

- `scripts/macos/` contains the macOS Bash scripts and Brewfile.
- `scripts/windows/` contains the Windows PowerShell scripts and winget manifest.
- `scripts/resources/` contains data files used by both installers, including the GitHub skill list in `agent-skills.tsv`.

## macOS

Run `./install.sh` from the repository root. The installer uses Homebrew for packages, installs shell and editor settings as symbolic links, and generates the Codex configuration from its templates.

`setup-tmux` places the tmux configuration, bootstraps TPM, and installs the plugins declared in `terminal/tmux.conf`. Existing plugin checkouts are reused.

## Windows

Run from the repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

Setup uses PowerShell and winget. It copies Git, tig, editor, and AI agent settings into the user's configuration directories. Neovim settings go under `%LOCALAPPDATA%\nvim` by default, honoring `XDG_CONFIG_HOME` and `NVIM_APPNAME` when set. Re-running setup updates the repository's files in place and keeps other files in the Neovim directory. If you previously customized `~/.config/nvim`, check that directory for settings you want to carry over.

## Docker DesktopとOllamaのリソース設定

16 GiBの開発機を想定した任意の設定です。リポジトリのルートから実行します。

### macOS

Bashで実行します。Docker Desktopの設定には、Brewfileに含まれる `jq` が必要です。Docker Desktopを一度起動して初期設定を済ませ、終了してから実行します。

```bash
./scripts/macos/setup-resource-limits
./scripts/macos/setup-resource-limits --only docker --docker-cpus 6 --docker-memory-gib 8
./scripts/macos/setup-resource-limits --only ollama
```

引数なしでは、Docker Desktopの仮想マシンを4 vCPU・4 GiB RAMに設定します。Docker Desktopは次回起動時にこの上限を読み込みます。変更前の設定ファイルのバックアップは同じディレクトリに作成され、パスが表示されます。戻す場合はDocker Desktopを終了し、バックアップを `settings-store.json` に戻します。 [Docker Desktopのリソース設定](https://docs.docker.com/desktop/settings-and-maintenance/settings/#advanced)

Ollamaの設定は現在のmacOSログインセッションに適用されます。Ollamaを終了して起動し直すと反映され、macOSへの再ログイン後はスクリプトを再度実行します。

### Windows

PowerShellから実行します。1行目はOllamaのみ、2行目はDocker DesktopがWSL 2バックエンドを使う場合に、WSL 2の共有仮想マシンにも上限を設定します。

```powershell
.\scripts\windows\setup-resource-limits.ps1
.\scripts\windows\setup-resource-limits.ps1 -LimitWsl
```

`-LimitWsl` は、全WSL 2ディストリビューションで共有する上限を4 vCPU・4 GiB RAMに設定します。`-DockerCpus` と `-DockerMemoryGiB` で変更できます。既存の `.wslconfig` を変更したときはバックアップのパスを表示します。上限は次回のWSL 2 VM起動時に反映されます。作業を保存したうえで、いますぐ反映する場合は `wsl --shutdown` を実行してからDocker Desktopを起動します。 [MicrosoftのWSL設定](https://learn.microsoft.com/windows/wsl/wsl-config#wslconfig)

Ollamaの設定はWindowsのユーザー環境変数として保存されます。Ollamaを終了して起動し直すと反映されます。

両OSのOllama設定は、同時1モデル・1リクエスト、既定4,096トークン、モデルの既定の待機保持時間1分です。4 vCPU・4 GiB RAMの上限はDocker DesktopまたはWSL 2の仮想マシンに適用されます。 [Ollamaの環境変数](https://docs.ollama.com/faq#how-do-i-configure-ollama-server)

## Python tools

Both Python tool scripts install pynvim, codespell, and Ruff with `uv tool install --managed-python`, using isolated environments backed by uv-managed Python.
They also install the latest stable Python with the experimental `uv python install --default` option.
uv itself is installed from the macOS Brewfile or the Windows winget manifest; the Python tool scripts require it to be available.
The zsh and PowerShell configurations put `~/.local/bin` first on `PATH` to prioritize user-installed commands.
On Windows, `uv tool update-shell` also registers the executable directory in the user PATH; open a new terminal after setup.
Existing executables owned by other tools are not forcibly replaced. Before migrating existing pipx installations, uninstall the matching packages with `pipx uninstall <package>` and rerun setup. Remove unused pipx and duplicate Homebrew tools after confirming the uv installations work.
