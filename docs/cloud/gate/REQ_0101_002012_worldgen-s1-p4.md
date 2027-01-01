# Request 0101_002012_worldgen-s1-p4
- lane: worldgen
- branch: claude/prod-worldgen-five-try33-p4
- commit: 15e1e5b9bebd8c51fc3499c409a440b9205bf7f1
Number 5; the town lists of 1231_234411 and 1231_234412 that have not begun are done with: these take their place. Whole output, FAIL lines uncut.
- every_script_loads
- game/world/settlement/tests/test_towns_whole.gd -- only=dark_age:1,dark_age:2,dark_age:3,dark_age:4
- the same for frontier_colonies (1 to 4)
