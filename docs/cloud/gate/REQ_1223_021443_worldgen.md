# Request 1223_021443_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-near
- commit: 8bc2f5bccef60e18ab90c2b2204d9d33c823097b
- suites: does NOT replace 1223_015353 or 1223_020322: those go on as they are (this commit only adds a tool). Here only game/world/region/tools/late_ground.gd, two runs, each with an EMPTY user cache at its start and REALM_REGION=1, alone on the machine if you can: (a) args: seed=0 'set=biomes.enabled=["temperate_meadow","mixed_forest","pine_upland","lakeland","birch_hills","deepwood"]' at=-72,858 at=287,-610 at=252,-252 at=287,-610 at=-390,177 ; (b) args: seed=1. Its head says how. Print every line that begins with G, and SCRIPT ERROR lines
