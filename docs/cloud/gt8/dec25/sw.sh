#!/bin/bash
# sw.sh <prefix> <wt> <guard> <suite>: one suite with the open country as shipped (REALM_REGION unset).
# red: queues the same with REALM_REGION=0; killed for memory: queues itself again with more room (once)
p=$1 w=$2 g=$3 s=$4; cd /home/user/gt8; unset REALM_REGION
./g.sh $w $g $s; rc=$?
if [ $rc = 137 ] && [ ! -e killed.$p.$s ]; then touch killed.$p.$s; printf '#wt=%s\n#gb=8\nNOBASE=%s /home/user/gt8/sw.sh %s %s %s %s\n' $w "$NOBASE" $p $w $g $s > jobs/0001_$p.again_$s
elif [ -z "$NOBASE" ] && [ $rc != 0 ] && [ $rc != 137 ]; then printf '#wt=%s\n#gb=4.2\nREALM_REGION=0 /home/user/gt8/g.sh %s %s %s\n' $w $w $g $s > jobs/0002_$p.BASE_REGION_0_$s; fi
exit $rc
