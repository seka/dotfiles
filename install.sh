#!/usr/bin/env bash

set -o errexit -o nounset -o pipefail

DOTFILES_ROOT=$(cd "$(dirname "$0")"; pwd)
incomplete=0
failed_steps=()
completed_steps=()
failed_step_count=0
completed_step_count=0

record_failed_step() {
  failed_steps+=("$1")
  ((failed_step_count += 1))
  incomplete=1
}

record_completed_step() {
  completed_steps+=("$1")
  ((completed_step_count += 1))
}

print_setup_summary() {
  local step
  echo "==> Setup summary:"
  if ((completed_step_count > 0)); then
    echo "Succeeded:"
    for step in "${completed_steps[@]}"; do
      printf '  - %s\n' "$step"
    done
  fi
  if ((failed_step_count > 0)); then
    echo "Failed:"
    for step in "${failed_steps[@]}"; do
      printf '  - %s\n' "$step" >&2
    done
    echo "See the output above for details, then rerun ./install.sh." >&2
  else
    echo "Failed: none"
  fi
}

if [[ "$(uname -s)" != Darwin* ]]; then
  echo "install.sh is for macOS. Use install.ps1 on Windows."
  exit 1
fi

run_if_exists() {
  local script="$1"
  shift
  local step="$script"
  if (($# > 0)); then
    step+=" $*"
  fi
  if [[ -x "$DOTFILES_ROOT/$script" || -f "$DOTFILES_ROOT/$script" ]]; then
    echo "==> Running $script"
    local status=0
    bash "$DOTFILES_ROOT/$script" "$@" || status=$?
    if ((status != 0)); then
      echo "==> $script failed (exit $status)" >&2
      record_failed_step "$step"
      return "$status"
    fi
    echo "--> Completed $script"
    record_completed_step "$step"
  fi
}

if ! sudo -v; then
  record_failed_step "sudo authentication"
  print_setup_summary
  exit 1
fi
record_completed_step "sudo authentication"
while true; do
  sudo -n true
  sleep 60
  kill -0 "$$" || exit
done 2>/dev/null &
sudo_keepalive_pid=$!
trap 'kill "$sudo_keepalive_pid" 2>/dev/null || true' EXIT

# インストール直後も同じプロセスから Homebrew を参照できるようにする。
export PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"
if ! run_if_exists scripts/macos/setup-brew --formulae-only; then
  print_setup_summary
  exit 1
fi
if ! brew_environment="$(brew shellenv bash)"; then
  record_failed_step "brew shellenv"
  print_setup_summary
  exit 1
fi
record_completed_step "brew shellenv"
eval "$brew_environment"
export PATH="$HOME/.local/bin:$PATH"
run_if_exists scripts/macos/setup-login-shell || incomplete=1
run_if_exists scripts/macos/setup-python-tools || incomplete=1
run_if_exists scripts/macos/setup-gh-extensions || incomplete=1
run_if_exists scripts/macos/setup-shell-config || incomplete=1
run_if_exists scripts/macos/setup-tmux || incomplete=1
run_if_exists scripts/macos/setup-brew --casks-only || incomplete=1
run_if_exists scripts/macos/setup-editor-config || incomplete=1
run_if_exists scripts/macos/setup-agent-config || incomplete=1
run_if_exists scripts/macos/setup-ai-agents || incomplete=1

echo "==> Installing Chrome for Testing (agent-browser)"
if agent-browser install; then
  echo "--> Chrome for Testing installed"
  record_completed_step "agent-browser install"
else
  echo "==> Chrome for Testing setup failed" >&2
  record_failed_step "agent-browser install"
fi

run_if_exists scripts/macos/macos-defaults || incomplete=1

if ((incomplete)); then
  print_setup_summary
  exit 1
fi
print_setup_summary
echo "==> dotfiles setup completed"
