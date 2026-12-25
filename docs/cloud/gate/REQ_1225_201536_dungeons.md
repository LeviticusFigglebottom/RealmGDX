# Request 1225_201536_dungeons
- lane: dungeons
- branch: claude/prod-mouths-ten
- commit: 81b27633b49bd412da5cabe664e68e760413cb73
- suites: In this order: (1) run the tool res://world/dungeons/db/tools/bake_mouths.gd once (godot --headless --path game --script ...; a minute or two; it rewrites data/themes/fantasy/dungeons/mouth_pieces.json) and put the file it wrote on the hub as docs/cloud/gate/files/mouth_pieces_1225.json, (2) with that file in place test_db_mouths_walk (-- look=2) and test_db_mouths: every FAIL line whole.
