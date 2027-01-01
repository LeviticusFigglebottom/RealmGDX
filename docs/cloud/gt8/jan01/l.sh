#!/bin/bash
cd /home/user/gt8; touch shown; cat $1; for f in $(grep ^DONE $1 | awk '{print $2}'); do grep -q 'rc=0 .*se=0' done/$f || { echo "--- $f"; grep -E '\[FAIL|FAIL:|FAIL |SCRIPT ERR|SUMMARY|passed|FAILED|Killed' logs/$f.log | cut -c1-420 | sort -u | head -${N:-14}; }; done
echo "running: $(ls running | xargs)"; echo "jobs $(ls jobs | wc -l): $(ls jobs | xargs)"
/home/user/gt8/red.sh
cd /home/user/w/hub/docs/cloud/gate; old=; for f in $(ls REQ_1231_1[89]* REQ_1231_2* REQ_01* REQ_1232* 2>/dev/null); do b=${f#REQ_}; b=${b%.md}; ls RES_$b* >/dev/null 2>&1 && continue; if grep -qx $b /home/user/gt8/shown; then old="$old $b"; else echo "$b [$(sed -n 's/^- commit: //p' $f | cut -c1-8)]: $(sed -n 's/^- suites: //p' $f | cut -c1-260)"; echo $b >> /home/user/gt8/shown; fi; done; echo "still open:$old"
