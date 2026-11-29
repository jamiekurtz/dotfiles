#!/bin/bash
# Run the migrations this machine has not applied yet.
#
# A migration is the one-off delta an existing machine needs to catch up with
# a change to the package scripts (or anything else bootstrap.sh does not
# redo on every run). Fresh installs get the same result from the package
# scripts, so they record every migration as applied without running it:
#
#   ./setup/migrate.sh             # run pending migrations, in order
#   ./setup/migrate.sh --status    # list applied and pending
#   ./setup/migrate.sh --baseline  # mark all applied, run nothing (fresh install)
#
# Migrations live in migrations/<common|desktop|server>/YYYY-MM-DD-name.sh.
# This runs common plus the profile recorded in ~/.dotfiles-profile, sorted by
# filename across both. Each one must be safe to re-run. It is recorded only
# after it exits zero, and the first failure stops the run.
set -euo pipefail

DOTFILES="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"
export DOTFILES
MIGRATIONS="${DOTFILES_MIGRATIONS:-$DOTFILES/migrations}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/migrations.applied"

usage() {
  sed -n '2,/^set -euo/{/^set -euo/d;s/^# \{0,1\}//;p}' "$0" >&2
  exit 2
}

mode=run
case "${1:-}" in
"") ;;
--status) mode=status ;;
--baseline) mode=baseline ;;
*) usage ;;
esac
[ $# -le 1 ] || usage

if [ ! -f "$HOME/.dotfiles-profile" ]; then
  echo "no ~/.dotfiles-profile: run ./setup/bootstrap.sh <desktop|server> first" >&2
  exit 1
fi
profile=$(cat "$HOME/.dotfiles-profile")

mkdir -p "$(dirname "$STATE")"
touch "$STATE"

# Every migration for this machine, as "dir/file", sorted by filename so the
# date prefix orders common and profile migrations together.
list_migrations() {
  local dir f
  for dir in common "$profile"; do
    [ -d "$MIGRATIONS/$dir" ] || continue
    for f in "$MIGRATIONS/$dir"/*.sh; do
      [ -e "$f" ] || continue
      printf '%s\t%s/%s\n' "$(basename "$f")" "$dir" "$(basename "$f")"
    done
  done | sort | cut -f2
}

applied() { grep -qxF "$1" "$STATE"; }

# Read the list up front: a loop fed by the list would hand the rest of it to
# each migration as stdin, and an apt or sudo prompt would swallow it.
mapfile -t all < <(list_migrations)

pending=0
for m in "${all[@]}"; do
  if applied "$m"; then
    [ "$mode" = status ] && printf 'applied  %s\n' "$m"
    continue
  fi
  case "$mode" in
  status)
    printf 'pending  %s\n' "$m"
    pending=$((pending + 1))
    ;;
  baseline)
    printf '%s\n' "$m" >>"$STATE"
    printf 'baseline %s\n' "$m"
    ;;
  run)
    printf '==> %s\n' "$m"
    if ! (cd "$DOTFILES" && bash "$MIGRATIONS/$m"); then
      printf 'migration failed: %s\nfix it and re-run %s\n' "$m" "$0" >&2
      exit 1
    fi
    printf '%s\n' "$m" >>"$STATE"
    pending=$((pending + 1))
    ;;
  esac
done

case "$mode" in
status) printf '%d pending\n' "$pending" ;;
run) printf '%d migration(s) applied\n' "$pending" ;;
esac
