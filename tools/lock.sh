#!/bin/bash
# Keeps two scheduled runs from editing the game at once.
#   tools/lock.sh start   takes the lock, waiting if another run has it
#                         exit 0: it's yours. exit 2: still busy, run it again. exit 1: give up and stop
#   tools/lock.sh renew   proves this run is still working. exit 1: the lock was lost
#   tools/lock.sh done    gives it back, but only if it is ours
# One call waits at most 9 minutes, because shell calls in Claude are cut off after 10.
# The lock is the newest commit on the run-lock branch. It expires after 110 minutes without a renew.
set -eu
b=run-lock; ref=refs/remotes/origin/$b
dir=$(git rev-parse --absolute-git-dir); mine=$dir/run-lock-mine; since=$dir/run-lock-since
call=${LOCK_CALL:-540} limit=${LOCK_LIMIT:-3000} poll=${LOCK_POLL:-30}   # seconds; tests shorten these

look() { git fetch -q origin "+refs/heads/$b:$ref" 2>/dev/null || true; old=$(git rev-parse -q --verify "$ref" || true); }
put() {
  local new; new=$(git commit-tree "$(git hash-object -t tree -w /dev/null)" -m "$1 $(date -u +%FT%TZ) $RANDOM [skip ci]")
  git push -q --force-with-lease="refs/heads/$b:$old" origin "$new:refs/heads/$b" 2>/dev/null || return 1
  echo "$new" > "$mine"
}
ours() { [ -n "$old" ] && [ -f "$mine" ] && [ "$(cat "$mine")" = "$old" ]; }

case "${1:-}" in
start)
  began=$(date +%s); [ -f "$since" ] || echo "$began" > "$since"
  while true; do
    look; busy=
    if [ -n "$old" ] && git log -1 --format=%s "$old" | grep -q '^running'; then
      age=$(( ($(date +%s) - $(git log -1 --format=%ct "$old")) / 60 ))
      [ $age -ge 110 ] || busy=1
    fi
    if [ -z "$busy" ] && put running; then rm -f "$since"; echo "Lock: yours. Get the newest main before you start."; exit 0; fi
    now=$(date +%s)
    if [ $((now - $(cat "$since"))) -ge "$limit" ]; then rm -f "$since"; echo "Another run is still working. Stop here and change nothing."; exit 1; fi
    if [ $((now - began + poll)) -gt "$call" ]; then echo "Another run is still working. Run this again to keep waiting."; exit 2; fi
    sleep "$poll"
  done ;;
renew)
  look; ours && put running && { echo "Lock: renewed"; exit 0; }
  echo "The lock is no longer ours. Don't push anything. Stop here."; exit 1 ;;
done)
  look; if ours && put done; then echo "Lock: done"; else echo "The lock isn't ours, so it was left alone."; fi
  rm -f "$mine" "$since" ;;
*) sed -n '2,8p' "$0"; exit 64 ;;
esac
