#!/bin/bash
# c.sh OUTPUTFILE: short digest while the core list runs
/home/user/gt7/s.sh "$1" | grep -vE 'FREE|^core |^gem |^dg|^pe|^- |^NEW| 0 [0-9]+ s [0-9]+ MB' | cut -c1-430; date -u +%H:%M; ls /home/user/gt7/jobs/*.run | sed 's/.*core5_//'
cd /home/user/hub/docs/cloud/gate; for r in $(ls -t REQ_1229_2[23]* REQ_1230_* 2>/dev/null | head -40); do grep -qE 'cloud-z-r29|LEAD' $r && echo "LEAD/Z: $r $(grep -oP '(?<=commit: )\w{9}' $r)"; done
