#!/bin/bash
set -uo pipefail
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MIGRATE="$DOTFILES/setup/migrate.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home" XDG_STATE_HOME="$tmp/state"
export DOTFILES_MIGRATIONS="$tmp/migrations"
mkdir -p "$HOME" "$DOTFILES_MIGRATIONS"/{common,desktop,server}
log="$tmp/log"
state="$XDG_STATE_HOME/dotfiles/migrations.applied"

mk() { # mk dir/name.sh [exit-status]
  printf '#!/bin/bash\necho %s >>%q\nexit %s\n' "$1" "$log" "${2:-0}" \
    >"$DOTFILES_MIGRATIONS/$1"
}

# --- needs a profile ---------------------------------------------------------
if bash "$MIGRATE" >/dev/null 2>&1; then
  fail "migrate.sh without ~/.dotfiles-profile should exit non-zero"
fi
echo desktop >"$HOME/.dotfiles-profile"

# --- runs common + own profile, ordered by filename across both ---------------
mk desktop/2026-01-02-b.sh
mk common/2026-01-01-a.sh
mk common/2026-01-03-c.sh
mk server/2026-01-01-other-profile.sh
bash "$MIGRATE" >/dev/null || fail "first run exited non-zero"
assert_eq "common/2026-01-01-a.sh
desktop/2026-01-02-b.sh
common/2026-01-03-c.sh" "$(cat "$log")" "runs common and desktop in date order, skips server"
assert_eq "$(cat "$log")" "$(cat "$state")" "records each applied migration"

# --- second run is a no-op ------------------------------------------------------
: >"$log"
bash "$MIGRATE" >/dev/null || fail "second run exited non-zero"
assert_eq "" "$(cat "$log")" "applied migrations do not run again"

# --- a failure stops the run and is not recorded ------------------------------
mk desktop/2026-02-01-broken.sh 1
mk desktop/2026-02-02-after.sh
if bash "$MIGRATE" >/dev/null 2>&1; then
  fail "a failing migration should make migrate.sh exit non-zero"
fi
assert_eq "desktop/2026-02-01-broken.sh" "$(cat "$log")" "stops at the first failure"
status=$(bash "$MIGRATE" --status)
assert_contains "$status" "pending  desktop/2026-02-01-broken.sh" "failed migration stays pending"
assert_contains "$status" "2 pending" "status counts pending"

# --- migrations get an empty-ish stdin, not the list -----------------------------
rm "$DOTFILES_MIGRATIONS"/desktop/2026-02-0*
printf '#!/bin/bash\ncat >%q\n' "$tmp/stdin" >"$DOTFILES_MIGRATIONS/desktop/2026-03-01-stdin.sh"
mk desktop/2026-03-02-next.sh
bash "$MIGRATE" </dev/null >/dev/null || fail "stdin run exited non-zero"
assert_eq "" "$(cat "$tmp/stdin")" "a migration does not see the migration list on stdin"

# --- baseline marks everything applied without running it ----------------------
rm -rf "$XDG_STATE_HOME"
: >"$log"
bash "$MIGRATE" --baseline >/dev/null || fail "--baseline exited non-zero"
assert_eq "" "$(cat "$log")" "--baseline runs nothing"
assert_contains "$(bash "$MIGRATE" --status)" "0 pending" "--baseline leaves nothing pending"
