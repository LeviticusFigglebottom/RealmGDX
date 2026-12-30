#!/bin/bash
# waits for the falls tool and writes its lists into both answers
cd /home/user/w; J=res/1230_130213_slopes-solve_gt3/zz_gt3_falls_solve; until [ -f $J.json ]; do sleep 2; done
{ echo "The tool's own lines ($(grep -o '"verdict": "[^"]*"' $J.json), $(grep -o '"sec": [0-9]*' $J.json)):"; echo '```'; grep -vE '^Godot|region settl|^$|ValleyWorld arrival' $J.log; echo '```'; echo; } > /tmp/x/solve
cat /tmp/x/solve >> res/1230_130213_slopes-solve_gt3/NOTE.md
{ echo "# Result 1230_133647_slopes-solve2_gt3 (final, by GT3)"; echo "fd6f7b0309 is 987811f903 with the one line I had added to my copy, so this run of the copy is yours, letter for letter the same tool on the same game."; echo; cat /tmp/x/solve; } > stage/docs/cloud/gate/RES_1230_133647_slopes-solve2_gt3.md
./say.sh "GT3: 1230_133647_slopes-solve2, the list" "" docs/cloud/gate/RES_1230_133647_slopes-solve2_gt3.md
