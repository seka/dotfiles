#!/usr/bin/env bash

set -o errexit -o nounset -o pipefail

DOTFILES_ROOT=$(cd "$(dirname "$0")"; pwd)

if [[ "$(uname -s)" != Darwin* ]]; then
  echo "install.sh is for macOS. Use install.ps1 on Windows."
  exit 1
fi

run_if_exists() {
  local script="$1"
  shift
  if [[ -x "$DOTFILES_ROOT/$script" || -f "$DOTFILES_ROOT/$script" ]]; then
    echo "==> Running $script"
    local status=0
    bash "$DOTFILES_ROOT/$script" "$@" || status=$?
    if ((status != 0)); then
      echo "==> $script failed (exit $status)" >&2
      return "$status"
    fi
    echo "--> Completed $script"
  fi
}

sudo -v
while true; do
  sudo -n true
  sleep 60
  kill -0 "$$" || exit
done 2>/dev/null &
sudo_keepalive_pid=$!
trap 'kill "$sudo_keepalive_pid" 2>/dev/null || true' EXIT

# インストール直後も同じプロセスから Homebrew を参照できるようにする。
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
run_if_exists scripts/macos/setup-brew --formulae-only
brew_environment="$(brew shellenv)"
eval "$brew_environment"
export PATH="$HOME/.local/bin:$PATH"
incomplete=0
run_if_exists scripts/macos/setup-login-shell || incomplete=1
run_if_exists scripts/macos/setup-python-tools || incomplete=1
run_if_exists scripts/macos/setup-shell-config || incomplete=1
run_if_exists scripts/macos/setup-tmux || incomplete=1
run_if_exists scripts/macos/setup-brew --casks-only || incomplete=1
run_if_exists scripts/macos/setup-editor-config || incomplete=1
run_if_exists scripts/macos/setup-agent-config || incomplete=1
run_if_exists scripts/macos/setup-ai-agents || incomplete=1

echo "==> Installing Chrome for Testing (agent-browser)"
if agent-browser install; then
  echo "--> Chrome for Testing installed"
else
  echo "==> Chrome for Testing setup failed" >&2
  incomplete=1
fi

run_if_exists scripts/macos/macos-defaults || incomplete=1

if ((incomplete)); then
  echo "==> dotfiles setup incomplete. See failed steps above and rerun ./install.sh." >&2
  exit 1
fi
echo "==> dotfiles setup completed"
