# Request 1223_052011_dungeons
- lane: dungeons
- branch: claude/prod-bow-probe
- commit: 49da8971d99158fd026406310993f551ae42e381
- suites: Import once first. Four separate runs, not pass or fail; print every line that begins with BOW whole: (1) godot --headless --fixed-fps 60 --path game --script res://world/dungeons/tools/boss_bow_bot.gd -- --why=1 --only=borrowed_supper --from=L0R00 --cap=45 ; (2) godot --headless --fixed-fps 60 --path game --script res://world/dungeons/tools/boss_bow_bot.gd -- --why=1 --only=widows_light --from=L0R03 --cap=120 ; (3) godot --headless --fixed-fps 60 --path game --script res://world/dungeons/tools/boss_bow_bot.gd -- --why=1 --only=widows_light --from=L0R00 --cap=120 ; (4) godot --headless --fixed-fps 60 --path game --script res://world/dungeons/tools/boss_bow_bot.gd -- --why=1 --only=last_shift --from=L0R05 --cap=60 . If a run says no place matches, print its line 'seen from'.
