# Request 1230_190413_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try7
- commit: 3e76960ececa98a80bbaed17464fb1b0848e04b2
Number 5, much changed (streets that wind, new houses, suburbs, gardens). The PC is full, nothing of this has been compiled there. So first, and at once:
- "$GODOT" --headless --path game --import, then every_script_loads; if a file of mine does not load, write its lines and stop there.
- mkdir -p /tmp/forms && "$GODOT" --headless --path game --script res://world/structures/tools/dump_forms.gd -- out=/tmp/forms kinds=wynd_house,land_house,harbour_crane,net_loft seeds=1,2,3 ; python3 tools/form_sheet.py /tmp/forms /tmp/forms_<number>.jpg 3 2      (the jpg beside the plans)
- first alone: mkdir -p /tmp/plans && PD_BIG=1 PD_OUT=/tmp/plans "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5      (and put that json up at once, it is the town I raise first)
- then the others in two halves: old_empire:2:5 free_cities:1:5 free_cities:2:5 frontier_colonies:1:5 frontier_colonies:2:5 dark_age:1:5 dark_age:2:5 shattered_provinces:1:5 shattered_provinces:3:5      (the lines with DUMP, "  A ", "misses" and TIME; the *.json as one plans_<number of this request>.tar.gz on claude/cloud-gt3-plans)
- game/world/structures/tests/test_culture_forms.gd, game/world/structures/tests/test_quarter_things.gd, game/world/settlement/tests/test_house_room.gd
- game/world/region/tests/test_towns_on_river.gd      (whole output)
