#!/bin/bash
# Tries tools/lock.sh with two pretend runs and a local stand-in for GitHub.
set -u
lock=$(cd "$(dirname "$0")/.." && pwd)/tools/lock.sh; w=$(mktemp -d); bad=0
export LOCK_CALL=3 LOCK_LIMIT=8 LOCK_POLL=1 GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
git init -q --bare "$w/hub"; for r in a b; do git init -q "$w/$r"; git -C "$w/$r" remote add origin "$w/hub"; done
is() { local want=$1 who=$2 what=$3 got; shift 3; (cd "$w/$who" && "$lock" "$@" >/dev/null 2>&1); got=$?
  if [ $got = "$want" ]; then echo "ok   $what"; else echo "FAIL $what: exit $got, wanted $want"; bad=1; fi; }
is 0 a "the first run gets the lock" start
is 2 b "the second waits, then says to ask again" start
is 0 b "a waiting run can't give back someone else's lock" done
is 0 a "the first run still has it" renew
is 2 b "waiting continues" start
is 2 b "over several calls" start
is 1 b "and gives up in the end" start
(sleep 1; cd "$w/a" && "$lock" done >/dev/null 2>&1) &
is 0 b "a waiting run starts as soon as the lock is free" start
wait
is 1 a "a run that lost the lock can't renew it" renew
old=$(GIT_COMMITTER_DATE="$(date -d '-2 hours' -R)" git -C "$w/b" commit-tree "$(git -C "$w/b" hash-object -t tree -w /dev/null)" -m "running old")
git -C "$w/b" push -qf origin "$old:refs/heads/run-lock"
is 0 a "a crashed run's lock expires" start
rm -rf "$w"; exit $bad
