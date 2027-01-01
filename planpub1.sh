#!/bin/bash
# planpub1.sh <req_gt3> <number>: publishes the one plan (old_empire:1:5) of a worldgen request when its dump ends
cd /home/user/w; K=$1; n=$2; for _ in $(seq 1500); do [ -e res/$K/zz_plan_dump.old_empire_1_5.json ] && break; sleep 2; done
ls plans_0/*.json >/dev/null 2>&1 && ./plansout.sh ${n}_a plans_0 && echo "**Plan: \`claude/cloud-gt3-plans\`, docs/cloud/gate/files/plans_${n}_a.tar.gz (old_empire:1:5).**" >> res/$K/NOTE.md
