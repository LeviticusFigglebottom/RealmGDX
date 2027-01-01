#!/bin/bash
# take2.sh <request> <prefix> <worktree> <gb> suites...  : reads branch and sha from the request
cd /home/user/gt8; H=/home/user/w/hub; G=$H/docs/cloud/gate; q=$1; r=$1_gt8; p=$2; w=$3; g=$4; shift 4
if [ "$w" = auto ]; then for c in $(ls -d /home/user/w/w* | xargs -n1 basename); do grep -lqE "^#wt=$c$|/w/$c;" jobs/* running/* 2>/dev/null || { w=$c; break; }; done; echo "worktree $w"; fi
grep -q "^$p " map && { echo "LABEL $p USED"; exit 1; }
b=$(sed -n 's/^- branch: *//p' $G/REQ_$q.md|head -1); s=$(sed -n 's/^- commit: *//p' $G/REQ_$q.md|head -1)
[ -n "$SHA" ] && s=$SHA
[ -n "$NOCLAIM" ] || ./claim.sh $r || exit 1
o=$(ls $G/RES_${q}* | grep -v gt8); t=; for x in $*; do if [ -n "$o" ] && [ -z "$FORCE" ] && cat $o | sed 's,What is not named here is[^.]*\.,,' | grep -vi 'free' | grep -qw $x; then echo "NAMED BY ANOTHER: $x"; else t="$t $x"; fi; done
[ -z "$t" ] && { printf "# Result $r (nothing here)\n\nOther runners named every suite first. GT8 runs none of it.\n" > $G/RES_$r.md; ./push.sh "GT8 leaves $q to the others" docs/cloud/gate/RES_$r.md; exit 1; }
echo "**Taken by GT8, $(date -u +%H:%M) UTC:$(echo "$t" | sed 's/ /, /g;s/^,//').** What is not named here is free." > notes_$r.md
{ echo; cat notes_$r.md; } >> $G/RES_$r.md; ./push.sh "GT8 takes part of $q" docs/cloud/gate/RES_$r.md; touch keep/$r.md
if [ "$(git -C /home/user/w/$w rev-parse HEAD 2>/dev/null)" != "$s" ]; then
 grep -l "^#wt=$w$" jobs/* running/* 2>/dev/null && { echo "WORKTREE $w BUSY"; exit 1; }
 git -C /home/user/RealmGDX fetch -q origin $b
 if [ -d /home/user/w/$w ]; then rm -f $w.ready; git -C /home/user/w/$w checkout -q -f --detach $s; else git -C /home/user/RealmGDX worktree add -q --detach /home/user/w/$w $s; fi
git -C /home/user/w/$w ls-files -o -- "game/*_mended.gd" "game/*_mended.gd.uid" | while read -r x; do mkdir -p /home/user/gt8/oldcopies; mv "/home/user/w/$w/$x" /home/user/gt8/oldcopies/; done
 printf '#gb=5\n#solo\ncd /home/user/w/%s; REALMGDX_CLOUD_CACHE=/home/user/.cache/realmgdx-cloud bash tools/ci/cloud_linux_toolchain.sh && touch /home/user/gt8/%s.ready\n' $w $w > jobs/00000_$w.toolchain
fi
git -C /home/user/w/$w log -1 --format='%h %s'
[ -n "$FORCE" ] || sleep 20; ./push.sh x >/dev/null; keep=   # two runners in the same minute: the lower number keeps the suite
for x in $t; do d=; for f in $(ls $G/RES_${q}_gt* | grep -v gt8); do n=$(echo $f | sed 's/.*_gt//;s/.md//'); { [ "$n" -lt 8 ] || echo "$o" | grep -q "_gt$n\.md"; } && sed 's,What is not named here is[^.]*\.,,' $f | grep -vi free | grep -qw $x && d=1; done; [ -n "$d" ] && [ -z "$FORCE" ] && echo "DOUBLE, LEFT TO THE OTHER: $x" || keep="$keep $x"; done
if [ "$keep" != "$t" ]; then t=$keep; echo "**GT8 keeps, $(date -u +%H:%M) UTC:${keep:- nothing}; the rest another runner named in the same minute.**" >> notes_$r.md; fi
for x in $t; do [ -n "$(find /home/user/w/$w/game -name $x.gd -not -path '*/.godot/*')" ] || echo MISSING $x
 printf '#wt=%s\n#gb=%s\n/home/user/gt8/g.sh %s 2700 %s\n' $w $g $w $x > jobs/0003_$p.$x; done
echo "$p $r $b@${s:0:8}" >> map
