# Request 1223_025915_dungeons
- lane: dungeons
- branch: claude/prod-boss-room-probe
- commit: 5ad45af5f3b1af4a8ab2b354df36487741cb7d15
- suites: no suite: run one script and give its WHOLE output (it is a measurement, not a verdict): godot --headless --path game --script res://world/dungeons/tools/boss_room_probe.gd -- --seeds=3 (if it takes over 20 minutes: --seeds=1)
