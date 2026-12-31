#!/bin/bash
# planspub.sh <req_gt3> <number>: waits for the two plan dumps of a worldgen request and publishes each as it ends
cd /home/user/w; K=$1; n=$2; a=; b=
for _ in $(seq 900); do [ -z "$a" ] && [ -e res/$K/zz_plan_dump.old_empire_1_5.json ] && { ./plansout.sh ${n}_a plans_0; a=1; }; [ -z "$b" ] && [ -e res/$K/zz_plan_dump.free_cities_3_5.json ] && { ./plansout.sh ${n}_b plans_1; b=1; }; [ "$a$b" = 11 ] && break; sleep 2; done
echo "**Plans on \`claude/cloud-gt3-plans\`, docs/cloud/gate/files/: plans_${n}_a.tar.gz (old_empire:1:5), _b (free_cities:3:5).**" >> res/$K/NOTE.md
