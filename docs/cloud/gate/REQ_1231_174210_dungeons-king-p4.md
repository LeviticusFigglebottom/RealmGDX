# Request 1231_174210_dungeons-king-p4
- lane: dungeons-king-p4
- branch: claude/prod-dungeons-trial-p4
- commit: 141b356d2f63c310b1487a85597f6916e73608f6
- suites: tool: game/world/dungeons/db/tools/duel2.gd

Runs side by side (each about 2 minutes): godot --headless --path game --script res://world/dungeons/db/tools/duel2.gd -- --games=G --readers=new --style=dodge  with G = out1, out2, out1z, out2z. Then the same with --style=guard and --style=stranger for G = out1 and out2. Also godot --headless --path game --script res://world/dungeons/db/tools/roost.gd whole output. Send every line that begins with DUEL, TABLE or ROOST (and the lines under ROOST).
