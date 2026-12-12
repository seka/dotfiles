# CLIツール

## 共通

macOSではHomebrew、Windowsではwingetを使い、可能な範囲で同じCLIを導入します。

| 分類 | ツール |
| --- | --- |
| Git | Git、Git LFS、GitHub CLI、ghq、lazygit、tig |
| エディタ | Neovim、VS Code CLI |
| 検索・表示 | ripgrep、fd、bat、eza、fzf |
| データ処理 | jq、yq、HTTPie |
| 開発支援 | CMake、ShellCheck、Universal Ctags、mkcert、codespell、uv、Ruff |
| クラウド | Docker、AWS CLI |
| AI | Claude Code、Codex CLI、Antigravity CLI、Herdr |

パッケージ名や提供状況の違いにより、一部のツールは片方のOSだけに導入されます。

GitHub CLI の拡張は `setup-gh-extensions`（Windows は `setup-gh-extensions.ps1`）で導入します。導入する拡張は次のとおりです。

| 拡張 | 用途 |
| --- | --- |
| gh stack（`github/gh-stack`） | stacked PR の管理 |
| gh poi（`seachicken/gh-poi`） | マージ済みのローカルブランチと worktree の削除 |
| gh dash（`dlvhdr/gh-dash`） | PR・issue のターミナル UI |

## macOS

パッケージ定義は`scripts/macos/Brewfile`にあります。

### ランタイム管理

| ツール | 用途 |
| --- | --- |
| asdf | 複数言語のバージョン管理 |
| nodenv | Node.jsのバージョン管理 |
| rbenv / ruby-build | Rubyのバージョン管理 |
| uv | Pythonのバージョン・仮想環境・依存管理 |
| Homebrew | Go、OpenJDK、Denoなどの導入 |

### シェル

zshをログインシェルとして使用し、Zinit、Starship、fzf、tmux、tigを導入します。設定は`terminal/`からシンボリックリンクされます。

direnvでディレクトリごとの環境変数を管理します。zsh hookは設定済みで、プロジェクトごとに`.envrc`を作成して読み込みを許可すると利用できます。手順は[ターミナル設定](../terminal/README.md#direnv)を参照してください。

tmuxにはResurrectとContinuumを導入し、作業環境を15分ごとに保存して、tmuxサーバー起動時に復元します。セットアップ・操作・復元範囲は[tmuxの手順](../terminal/README.md#tmux)を参照してください。

### AI向けブラウザ操作

`agent-browser`をHomebrewで導入し、`agent-browser install`でダウンロードしたChrome for Testingを操作します。普段のChromeとは別のブラウザを使い、Chrome拡張やクラウドサービスのアカウントは不要です。

ローカルサービスのブラウザテストには [`local-browser-test` スキル](../ai-agents/skills/local-browser-test/SKILL.md)を使います。導入・接続方法・通信先の制限は[公式agent-browserスキルの利用手順](ai-agents.md#公式agent-browserスキル)を参照してください。Windowsでは公式スキルの配布に対応しますが、本体の自動導入は対象外です。

### macOS固有

- Xcode管理: xcodes
- Swift: Mint
- BSDコマンド補完: coreutils、findutils、gnu-sed、binutils
- CI: CircleCI CLI、Bitrise CLI
- ネットワーク: ngrep、lftp
- MongoDB Database Tools

## Windows

パッケージ定義は`scripts/windows/winget.json`にあります。通常の操作はPowerShellで行います。

### ランタイム管理

[vfox](https://vfox.dev)で次のWindowsネイティブランタイムを一元管理します。

| プラグイン | ランタイム |
| --- | --- |
| `nodejs` | Node.js |
| `java` | Java |
| `golang` | Go |
| `ruby` | Ruby |

初期セットアップでは、それぞれ`latest`をインストールしてグローバル既定値に設定します。プロジェクトでは`.vfox.toml`に正確なバージョンを指定することを推奨します。

Pythonはuvで本体・バージョン・仮想環境・依存を管理します。

PowerShellプロファイルには次の初期化が自動追加されます。

```powershell
Invoke-Expression "$(vfox activate pwsh)"
```

### Windows固有

- PowerShell 7
- Windows Terminal
- winget
- vfox
- uv
- gsudo
- 7-Zip
- Docker Desktop
- Herdr Windows preview

WindowsではMSYS2、zsh、tmux、Unix版asdf/rbenv/nodenvを使用しません。セットアップと設定の配置はPowerShellで実行します。

### PythonとNode.jsのグローバルツール

| 経路 | ツール |
| --- | --- |
| uv tool install --managed-python | pynvim、codespell、Ruff |
| winget | Antigravity CLI、uv |

Claude CodeとCodex CLIはwingetからWindowsネイティブ版を導入します。

### AIワークスペース

HerdrはWindows previewのため、`scripts/windows/setup-ai-workspace.ps1`で分離して導入します。失敗しても通常のWindowsセットアップは継続します。
