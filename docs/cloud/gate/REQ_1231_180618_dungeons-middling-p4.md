# Request 1231_180618_dungeons-middling-p4
- lane: dungeons-middling-p4
- branch: claude/prod-dungeons-trial5-p4
- commit: 4f2c7540794b655d99f903af8a8d2e33ab2ccd6d
- suites: tool: game/world/dungeons/db/tools/duel2.gd

Five runs, 3 to 5 minutes each, headless, as many side by side as you have room for. (a) godot --headless --path game --script res://world/dungeons/db/tools/duel2.gd -- --readers=new --games=out1,out2,out3 --style=dodge --more=draughts:2   (b) godot --headless --path game --script res://world/dungeons/db/tools/duel2.gd -- --readers=new --games=out1,out2,out3 --style=plain_reader "--more=read_tell:0.5;draughts:2"   (c) godot --headless --path game --script res://world/dungeons/db/tools/duel2.gd -- --readers=new --games=out1,out2,out3 --style=plain_reader "--more=read_tell:0.35;draughts:2"   (d) godot --headless --path game --script res://world/dungeons/db/tools/duel2.gd -- --readers=new --games=out1,out2,out3 --style=plain_reader "--more=read_tell:0.2;draughts:2"   (e) godot --headless --path game --script res://world/dungeons/db/tools/duel2.gd -- --readers=new --games=out1,out2,out3 --style=steps_out. Mind the quotes round --more. Every line that begins with DUEL or TABLE, each run under its own heading.
