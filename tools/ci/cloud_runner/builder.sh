#!/bin/bash
# builds every tree named in tobuild, in order, once
while :; do for t in $(awk '!s[$0]++' /home/user/gt7/tobuild 2>/dev/null); do [ -f /home/user/gt7/ready/$t ] || grep -q " $t\$" /home/user/logs/build_fail 2>/dev/null || /home/user/gt7/build.sh $t; done; sleep 5; done
