#!/bin/bash
S=/home/user/gt7/out/docs/cloud/STATUS_GT7.md; last=$(date +%s)
while :; do
 python3 /home/user/gt7/render.py 2>>/home/user/logs/render.err; now=$(date +%s); m="GT7: verdicts"
 if [ $((now-last)) -gt 900 ]; then echo "- heartbeat $(date -u '+%F %H:%M UTC'). $(cat /home/user/gt7/status.txt)" >> $S; last=$now; m="GT7: heartbeat, verdicts"; fi
 flock /home/user/gt7/hub.lock /home/user/gt7/push.sh "$m" >>/home/user/logs/push.log 2>&1
 /home/user/gt7/open.sh > /home/user/gt7/open.tmp && mv /home/user/gt7/open.tmp /home/user/gt7/open.txt
 sleep 100
done
