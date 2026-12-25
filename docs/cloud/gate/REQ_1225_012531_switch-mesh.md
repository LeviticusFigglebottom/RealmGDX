# Request 1225_012531_switch-mesh
- lane: switch-mesh
- branch: claude/pc-country-on
- commit: f3bd0f7e92c9b66f654d69ddc235e23153c4e0d6
- suites: (none; the runs below)
- note: Follows 1225_011609_switch-bake row A: only the terrain MESH file differs from the shipped one. Rounding, or another surface? The script is docs/cloud/gate/CMP_terrain.gd on this branch (no file of the game).
  1. Keep the bake: REALM_BAKE_SHIPPED=/tmp/bakeA with a fresh XDG_DATA_HOME, godot --headless --path game --script res://tools/perf/bake_shipped_cache.gd (what shipped_cache_check.sh runs, without deleting its result). The same again into /tmp/bakeB, another fresh folder.
  2. godot --headless --path game --script <CMP_terrain.gd> -- a=<absolute path of game/shipped_cache/terrain_c2a361a87bab899d4d1e163f.bin> b=/tmp/bakeA/terrain_c2a361a87bab899d4d1e163f.bin
  3. The same with a=/tmp/bakeA/... b=/tmp/bakeB/... (do two Linux bakes agree?)
  All TM lines word for word, please. One of you is enough: whoever is free first.
