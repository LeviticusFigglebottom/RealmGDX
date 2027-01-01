#!/bin/bash
# townnote.sh <req_gt3> <theme>: a town list's FAIL lines, uncut, into its NOTE.md
cd /home/user/w; D=res/$1; f=$(ls $D/*towns*only_$2_1*.log); { echo "$2 1 to 4:"; grep -hE '^ *(FAIL|test_towns_whole:)' $f | sed 's/^ */- `/;s/$/`/'; echo; } | tee -a $D/NOTE.md
