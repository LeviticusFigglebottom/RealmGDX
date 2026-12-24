#!/bin/bash
export GIT_AUTHOR_NAME=LeviticusFigglebottom GIT_AUTHOR_EMAIL=LeviticusFigglebottom@users.noreply.github.com GIT_COMMITTER_NAME=LeviticusFigglebottom GIT_COMMITTER_EMAIL=LeviticusFigglebottom@users.noreply.github.com
# say.sh "title" ["status line"] files... : commit and push on the hub. Files staged under w/stage/<path> are copied in under the lock.
exec 9>/home/user/w/hub.lock; flock 9; cd /home/user/w/hub
t="$1"; l="$2"; shift 2; S=/home/user/w/stage; L=/home/user/w/logs_hub
for f in "$@"; do [ -f "$S/$f" ] || { mkdir -p "$S/$(dirname "$f")"; cp "$f" "$S/$f"; }; done
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
  git rebase --abort 2>/dev/null; git fetch -q origin claude/cloud-hub && git checkout -q -B hub origin/claude/cloud-hub --force || { sleep $((i*2)); continue; }
  for f in "$@"; do mkdir -p "$(dirname "$f")"; cp "$S/$f" "$f" || echo "COPY-FAILED $f"; done
  [ -n "$l" ] && echo "- $(date -u '+%F %H:%M') UTC: $l" >> docs/cloud/STATUS_GT3.md
  git add docs/cloud/STATUS_GT3.md "$@"
  git diff --cached --quiet && { rm -f "${@/#/$S/}"; echo nothing; exit 0; }
  git commit -q -m "$t" -m "Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_01UPFyE8qbgi3FsZa9QsRnUm"
  git push -q origin HEAD:claude/cloud-hub 2>/dev/null && { for f in "$@"; do rm -f "$S/$f"; done; echo pushed; exit 0; }
  sleep $((RANDOM%4)).$((RANDOM%10))
done; echo PUSH-FAILED; exit 1
