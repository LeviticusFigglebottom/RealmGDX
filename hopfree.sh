#!/bin/bash
# hopfree.sh <sha> <req> suites...: holds the people jobs back until wpe is free, moves them all to <sha>, then takes the request
cd /home/user/w; s=$1; r=$2; shift 2; mkdir -p held; mv q/*_people_gt3__*.json held/ 2>/dev/null
b(){ for p in $(pgrep -x godot); do case "$(readlink /proc/$p/cwd)" in /home/user/w/wpe*) return 0;; esac; done; return 1; }
sleep 2; while b; do sleep 2; done
mv held/*.json q/; ./newest_people.sh $s || exit 1
[ -n "$r" ] && ./partreq.sh $r wpe 085 "$@" | tail -1
