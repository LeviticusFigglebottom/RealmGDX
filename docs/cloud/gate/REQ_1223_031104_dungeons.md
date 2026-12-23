# Request 1223_031104_dungeons
- lane: dungeons
- branch: claude/prod-boss-room-probe
- commit: 5e37435c91b9e33232af270005fa95f7d95681f5
- suites: no suite, a measurement: give the WHOLE output of (1) godot --headless --path game --script res://world/dungeons/tools/boss_room_probe.gd -- --seeds=2 and (2) the planted fault: the same with -- --seeds=1 --only=lair,crypt,last_shift --jump=60 (its 'safe' lines must show places out of his reach)
