# Request 1230_194001_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-five-try9
- commit: ba7d43f30ac9cca37be1c93201b214c40820f997
Number 5, for the first town in the window: small and wanted before my 1230_193129. Not compiled on the PC: stop and say so if a file of mine does not load.
- every_script_loads
- game/world/structures/tests/test_quarter_things.gd      (every FAIL line whole)
- mkdir -p /tmp/forms && "$GODOT" --headless --path game --script res://world/structures/tools/dump_forms.gd -- out=/tmp/forms kinds=harbour_crane,net_loft seeds=1,2,3 && python3 tools/form_sheet.py /tmp/forms /tmp/forms_<number>.jpg 3 2      (the jpg on claude/cloud-gt3-plans, as last time)
- mkdir -p /tmp/plans && PD_OUT=/tmp/plans "$GODOT" --headless --path game --script res://world/settlement/tools/zz_plan_dump.gd -- old_empire:1:5      (the lines "  D ", "  A ", DUMP; the *.json as plans_<number>.tar.gz)
- game/world/settlement/tests/test_towns_whole.gd -- only=old_empire:1      (whole output)
- game/world/region/tests/test_towns_on_river.gd, if 1230_190413 has not brought it yet
