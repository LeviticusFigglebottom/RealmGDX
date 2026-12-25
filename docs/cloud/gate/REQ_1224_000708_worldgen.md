# Request 1224_000708_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-country
- commit: 85cb80fd43ec3bf476d43b9a8d7a4aba601814ce
- suites: test_biome_flora -- digest_only=1
- note: one minute each, no verdict wanted, only the two printed lines "Belorgard flora digest" and "live digest", on THREE shas: f78f54926, 85cb80fd4 and c73faba80 (claude/pc-playtest3, batch 2 before the join). It tells which side moved two trees of Belorgard (e3c1bbae2 has e49e11a9e773e9be/11126)
