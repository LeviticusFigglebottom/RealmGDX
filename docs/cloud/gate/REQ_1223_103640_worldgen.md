# Request 1223_103640_worldgen
- lane: worldgen
- branch: claude/prod-worldgen-lands
- commit: 8fc3b4b542cea434e058e8385f8dcb0eb2d711de
- suites: test_region_lands with arguments: fields=6 sizes=medium,huge -- post all Q and S lines first, as soon as they are in -- then test_region_lands seeds=40 sizes=medium and seeds=40 sizes=huge, all L, T and FAIL lines. Tuning round: no other suites, quick answer wanted
