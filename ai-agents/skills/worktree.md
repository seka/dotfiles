---
name: worktree
description: |
  git-wt を使って新機能ブランチのワークツリーを作成し、実装・マージまでのワークフローをガイドする
allowed-tools: [Bash(git wt:*), Bash(git worktree list:*), Bash(git checkout:*), Bash(git merge:*), Bash(git branch:*), Bash(git status:*), Bash(git log:*)]
argument-hint: <feature/branch-name>
---

新しい実装を追加する際、 **git-wt** を使った機能開発ワークフローを実行してください。

## ワークフロー手順

### 1. ワークツリー作成

引数で指定されたブランチ名（なければ作業内容から命名を提案）でワークツリーを作成する:

```bash
git wt --nocd feature/your-feature-name main
```

- 第 2 引数は起点ブランチ。省略すると現在の HEAD から作成する
- 作成したワークツリーのパスは標準出力の最終行に出る
- ブランチ名は `feature/`, `fix/`, `chore/` などのプレフィックスを付ける
- 置き場所（`wt.basedir`）やコピー対象（`wt.copy` の `.env`、`.claude/`、`.codex/`）は git config で設定済み

### 2. 実装

作成されたワークツリーディレクトリ内で実装を行う。git-wt にはワークツリー内でコマンドを実行する機能がないため、メインリポジトリから操作する場合はパスを指定する:

```bash
git -C <ワークツリーのパス> status
```

### 3. コミット

ワークツリーディレクトリ内で Conventional Commits 形式でコミット:

```bash
git add .
git commit -m "feat(scope): 変更内容"
```

### 4. マスターへのマージ

検証後、メインリポジトリに戻ってマージ:

```bash
git checkout master
git merge feature/your-feature-name
```

### 5. クリーンアップ

git-wt にはマージ済みワークツリーの一括削除がないため、1 つずつ削除する:

```bash
git wt -d feature/your-feature-name
```

- `-d` はワークツリーとブランチを削除する。未コミットの変更や未追跡ファイルがあれば何も削除しない
- ブランチが未マージの場合はワークツリーだけを削除してブランチを残し、終了コード 0 で終わるため、出力のメッセージを確認する

## ルール

- 必ず `develop` や `master` / `main` をベースにワークツリーを作成する
- 実装前に `git status` で現在のリポジトリ状態を確認する
- マージ前に変更内容を `git log` で確認してからユーザーに承認を求める
- 破壊的操作（`git wt -d` / `git wt -D`）は実行前にユーザーに確認する
