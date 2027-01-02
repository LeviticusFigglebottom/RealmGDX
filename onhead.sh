#!/bin/bash
# onhead.sh <suite> [mem]: the same suite on the named head 66d7fd8655 (tree qst), before the rest
cd /home/user/w; python3 add.py 0480 0101_idle_sk-after-sweep_gt3 /home/user/w/qst "$1@${2:-5.0}#on_66d7fd8655"; f=$(ls q/0480*_$1.on_*); python3 -c "
import json,sys
j=json.load(open('$f')); j['first']=True; j['guard']=4200; json.dump(j,open('$f','w'))"
