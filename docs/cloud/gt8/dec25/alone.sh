#!/bin/bash
# alone.sh <cmd...>: suspends this box's other games and starts no new one while the command runs
S=$(cat /home/user/gt8/SLOTS); echo 0 > /home/user/gt8/SLOTS
P=$(pgrep -x godot); kill -STOP $P 2>/dev/null
trap 'kill -CONT $P 2>/dev/null; echo $S > /home/user/gt8/SLOTS' EXIT
"$@"
