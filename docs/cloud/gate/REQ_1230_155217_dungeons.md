# Request 1230_155217_dungeons
- lane: dungeons
- branch: claude/prod-dungeons-r29
- commit: 6d233bf51b00ccc8183a0046cedab8b7f918d515
- suites: test_site_puzzles_by_hand test_site_puzzles test_torch_at_brazier test_site_composer test_last_procession

**DUNGEONS. This REPLACES 1230_154930_dungeons (do not run that one if it has not begun).** Newer commit of the same branch: the laying of rooms and two new calls of the riddle stage (state_word, untouched; new check PH8 in test_site_puzzles_by_hand). Give test_site_puzzles_by_hand's lines whole, green or red: some of its reds are known and older. Besides: res://world/dungeons/tools/preset_check.gd -- --ids=last_procession,made_bearers_fire_1,made_bearers_fire_2,made_undermining_1,made_undermining_2 , all lines whole. Import first. The road runs of 1230_154118 go before this.
