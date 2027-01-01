#!/bin/bash
# when the six worlds are through: the table of places into its own RES page
cd /home/user/gt7; while [ $(ls jobs/*places_table*.done 2>/dev/null | wc -l) -lt 6 ]; do sleep 15; done
o=out/docs/cloud/gate/RES_0101_121006_dungeons-deal_gt7_places.md
{ echo "# The table of places on claude/prod-dungeons-lords 3557447dd (0101_121006_dungeons-deal), six worlds, seeds 1 and 2, by GT7"; echo; for w in old_empire shattered_provinces frontier_colonies free_cities dark_age daggerfall_classic; do echo "- $w: $(wc -l < places/p_$w.jsonl) lines, $(grep -c '^SCRIPT ERROR' logs/0101_121006_places_table_$w.log) SCRIPT ERROR"; done; echo; echo '```'; python3 ../w/ddl/game/world/dungeons/tools/places_table.py places/p_*.jsonl 2>&1; echo '```'; } > /home/user/gt7/pl.md && mv /home/user/gt7/pl.md $o
flock hub.lock ./push.sh "GT7: dungeons-deal, the whole table of places"; wc $o; head -c 1500 $o
