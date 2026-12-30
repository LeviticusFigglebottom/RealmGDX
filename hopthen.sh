#!/bin/bash
# hopthen.sh <tree> <sha> <req> <prio> suite... : waits till nothing runs in the tree, moves it, then queues a request that is already claimed
cd /home/user/w; t=$1; s=$2; r=$3; p=$4; shift 4
until ./hop.sh $t $s 2>&1 | grep -v REFUSED | grep .; do sleep 2; done; FORCE=1 ./partq.sh $r $t $p "$@" | tail -1
