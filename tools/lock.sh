#!/bin/bash
# Keeps two scheduled runs from editing the game at once.
#   tools/lock.sh start   takes the lock, or exits 1 if another run has it
#   tools/lock.sh done    gives it back
# The lock is the newest commit on the run-lock branch. It expires after 110 minutes.
set -eu
b=run-lock
git fetch -q origin "+refs/heads/$b:refs/remotes/origin/$b" 2>/dev/null || true
old=$(git rev-parse -q --verify "refs/remotes/origin/$b" || true)
if [ "$1" = start ] && [ -n "$old" ]; then
  age=$(( ($(date +%s) - $(git log -1 --format=%ct "$old")) / 60 ))
  if git log -1 --format=%s "$old" | grep -q '^running' && [ $age -lt 110 ]; then
    echo "Another run started $age minutes ago. Stop here."; exit 1
  fi
fi
word=done; [ "$1" = start ] && word=running
new=$(git commit-tree "$(git hash-object -t tree -w /dev/null)" -m "$word $(date -u +%FT%TZ) $RANDOM [skip ci]")
git push -q --force-with-lease="refs/heads/$b:$old" origin "$new:refs/heads/$b" || { echo "Another run got there first. Stop here."; exit 1; }
echo "Lock: $word"
