# Request 1231_175412_dungeons-players-p4
- lane: dungeons-players-p4
- branch: claude/prod-dungeons-trial2-p4
- commit: 7cd5331a7003540967ea0554032f16cb12d0b5fb
- suites: tool: game/world/dungeons/db/tools/duel2.gd

First godot --headless --path game --script res://world/dungeons/db/tools/roost.gd, its whole output (one minute; it says why a marked spot in the dragon's roost cannot be reached). Then side by side, about 2 minutes each: godot --headless --path game --script res://world/dungeons/db/tools/duel2.gd -- --games=out1,out2 --readers=new --style=ST  with ST = plain_reader, steps_out, stranger. Every line that begins with DUEL or TABLE. Then: godot --headless --fixed-fps 60 --path game --script res://world/dungeons/tools/site_film.gd -- out=user://x id=made_bearers_fire_1 lord dark   : every line with FILM DARK or ERROR.
