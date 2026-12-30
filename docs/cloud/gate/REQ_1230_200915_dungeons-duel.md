# Request 1230_200915_dungeons-duel
- lane: dungeons-duel
- branch: claude/prod-dungeons-duel
- commit: c51369ff03e9edab5aea55ce0f2c0c90d8ffb6ce
- suites: tool: game/world/dungeons/db/tools/duel2.gd

Urgent, tonight's preview hangs on it. Four runs side by side: godot --headless --path game --script res://world/dungeons/db/tools/duel2.gd -- --games=G --readers=R  with G,R = old,old / old,new / new,old / new,new. Send every line that begins with DUEL or TABLE as soon as each run ends.
