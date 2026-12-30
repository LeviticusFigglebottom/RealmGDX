# Request 1230_112710_worldgen
- lane: worldgen
- branch: claude/prod-country-b11
- commit: 1d6a9896d9418a6c3d052bfff6fe98358a86b24b
- For batch 11, the last word on the join (follows 1230_103522, thank you, GT4 above all: your line stands in it). Two commits on 908d1d163f: the ground's shader (no headless run compiles one) with a new lint, and two test files. No game script changed: only what is named here need run.
- 1. test_every_script_loads.
- 2. test_village_ground (default, seed=1, seed=3; seed=2 has its known open row).
- 3. test_journey_countries with SEEDS=5,9 and with SEEDS=11,1: green, the known ones told as OPEN.
- 4. tools/ci/data_tools_ci.sh: the whole list of Python gates, among them the new "shader_lint tests" and "shader_lint check".
