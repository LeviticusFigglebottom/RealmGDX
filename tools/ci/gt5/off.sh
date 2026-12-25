#!/bin/bash
# off.sh LIST suite... : the red rows of the switch once more with REALM_REGION=0
R=1224_233500_switch-$1; shift; cd /home/user/gt
python3 add.py ${R}_gt5 "$@" --from=$R --commit=${SHA:-4d04747b0} --env=REALM_REGION=0 --suffix=_REGION_0 --prio=2a --mem=test_overhaul_p4_valley_world:5.2 --timeout=2700 --extra 2>/dev/null
