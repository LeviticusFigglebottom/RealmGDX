# Request 0101_133944_worldgen-k2-p4
- lane: worldgen
- branch: claude/prod-worldgen-five-try55-p4
- commit: 86f7e759f4cf0b358dadf22c1ec1b8d25cb9eab3
Number 5 of the country, a switch commit (never to be merged). The lead has put number 5 first. FAIL lines, and lines with 'faults', 'its wall met', REC, TEACH, SCAN or WORLD, whole and uncut please:
test_home_place
test_every_script_loads
test_look_map (needs the voxel library built from this sha)
test_town_every_house (the script errors GT3 found in RegionBiomeLook._texel are cured here: no script error, please)
test_every_people --only=hearthfolk,fjordfolk,imperial,clanfolk,fenfolk (Rosiador Pit in EP4 is known)
