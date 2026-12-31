# Request 1231_174211_dungeons-lords-p4
- lane: dungeons-lords-p4
- branch: claude/prod-dungeons-trial-p4
- commit: 141b356d2f63c310b1487a85597f6916e73608f6
- suites: tool: game/world/dungeons/db/tools/lords2.gd

How a rule changes every lord who calls people. Three runs, for three runners or one after another, about 15 to 20 minutes each: godot --headless --path game --script res://world/dungeons/db/tools/lords2.gd -- --only=L --games=old,new,out1,out2 --style=dodge --halls=5  with L = blight_source,day_keeper,bandit_captain,house_founder,smuggler_queen,goblin_warchief  /  rat_king,den_mother,bog_hag,hive_queen,gaoler  /  grey_lady,thorn_queen,sapper_captain,cult_hierophant,barrow_king . Send every TABLE line as it comes, the DUEL lines in the end.
