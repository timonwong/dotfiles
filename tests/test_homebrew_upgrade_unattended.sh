#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
SCRIPT="$ROOT/.chezmoiscripts/run_after_10_update_homebrew_packages.sh"

# Homebrew's default "ask mode" prompts before any upgrade that pulls packages
# beyond the named arguments, which blocks a non-attended `chezmoi apply`.
if grep -Eq '"\$brew_cmd" (install|upgrade|reinstall)' "$SCRIPT" &&
    ! grep -Eq '"\$brew_cmd" (install|upgrade|reinstall)[^|]*--(no-ask|yes)' "$SCRIPT"; then
    echo "brew install/upgrade/reinstall must pass --no-ask (or --yes) so apply never waits on a [y/n] prompt" >&2
    grep -n '"\$brew_cmd"' "$SCRIPT" >&2 || true
    exit 1
fi

echo "test_homebrew_upgrade_unattended: OK"
