# Request 1223_032029_dungeons
- lane: dungeons
- branch: claude/prod-boss-room-probe
- commit: b51e06591c02b4148dbcbbf6dde4097784392b70
- suites: no suite, a measurement: the WHOLE output of (1) godot --headless --path game --script res://world/dungeons/tools/boss_room_probe.gd -- --seeds=2 and (2) the planted fault: the same with -- --seeds=1 --only=lair,crypt,last_shift --plant=ledge (each room's 'safe' lines must now count one place more than in (1))
