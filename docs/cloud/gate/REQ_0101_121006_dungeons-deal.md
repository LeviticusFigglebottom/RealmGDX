# Request 0101_121006_dungeons-deal
- lane: dungeons-deal
- branch: claude/prod-dungeons-lords
- commit: 3557447dd86994c17666ec359ddc9ac96fccb48e
- suites: test_every_script_loads test_site_deal test_mouth_walks test_lord_roofs test_lord_rooms test_db_bosses_unit test_db_judge test_db_lord_sheets test_db_mouths test_site_dungeon_plan test_db_lord_why

First and most wanted, a tool and not a suite: godot --headless --path game --script res://world/dungeons/tools/places_table.gd -- --out=/tmp/p_<world>.jsonl --worlds=<world> --seeds=1,2 for each of the worlds old_empire, shattered_provinces, frontier_colonies, free_cities, dark_age, daggerfall_classic (one process a world, as many beside each other as memory allows), then python3 game/world/dungeons/tools/places_table.py /tmp/p_*.jsonl : its whole output into the RES file, please, and a script error whole.
test_db_lord_why as it stands, and then one process a lord with the arguments -- --falls=20 --lord=<id> for basilisk bog_hag roost_dragon hive_queen gaoler grey_lady rime_wight thorn_queen sapper_captain cult_hierophant smuggler_queen: the line of falls of each and LW4.
