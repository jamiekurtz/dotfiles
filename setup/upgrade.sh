#!/bin/bash
# Bring an existing machine up to date with the repo:
#
#   1. git pull --ff-only
#   2. re-run bootstrap.sh for the profile in ~/.dotfiles-profile
#   3. run any pending migrations (setup/migrate.sh)
#
# Safe to run any time; with nothing new to pull it re-links and exits.
set -euo pipefail

# Everything is inside main so bash has parsed the whole file before the pull
# can rewrite it underneath us.
main() {
  DOTFILES="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

  if [ ! -f "$HOME/.dotfiles-profile" ]; then
    echo "no ~/.dotfiles-profile: run ./setup/bootstrap.sh <desktop|server> first" >&2
    exit 1
  fi
  profile=$(cat "$HOME/.dotfiles-profile")

  git -C "$DOTFILES" pull --ff-only

  # These run from disk after the pull, so they are the new versions.
  "$DOTFILES/setup/bootstrap.sh" "$profile"
  "$DOTFILES/setup/migrate.sh"

  echo
  echo "upgraded. Start a new login shell (exec bash -l) to pick up shell changes."
}

main "$@"
