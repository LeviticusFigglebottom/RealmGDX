# The mouths of the dungeons, as they stand in the country

Branch `claude/cloud-db-bodies`, 24 December 2026. Until then every dungeon of the open country had Belorgard's barrow arch for a
mouth, though entrance pieces for 25 kinds had been drawn and tested (`SiteDungeonEntrance`, `SiteEntranceKinds`): nothing in the world built them.

## What a player meets
- **What stands outside is what lies below.** A mine has its adit, a temple its steps, a tower its door, in the stone of the people who
  built it, the moss or snow of its land, and the wear and size of its depth. A place with a form of its own (a sinkhole, a buried street, a
  ziggurat, a geode, a bone chapel, a black tower, a ring of stones, a blight's crater, a lava tube) shows that form, whatever lives in it.
- **He walks in on his feet**: down the stair into the dark, and the key is offered at the top and at the foot.
- **Twelve mouths in a default world**, where there were three, each on a trail or road, and all 15 kinds of place that DB has are among them.

- **What has become of the place is seen at its mouth**: the lantern of those who hold it, the crates of those who looted it, the stakes and tent
  of a band that took it back (nine states, `mouth_signs.json`, `SiteMouthSigns`).

## How it is made
| Step | Where |
|---|---|
| Kind, size, tier, builders and entrance of a site, by the first draws of its own plan | `SiteDungeonPlanner.head`, `SiteMouths.heads` |
| The place's own entrance before the kind's | `kinds.json` `poi_entrance`, `SiteDungeonPlanner.entrance_of` |
| What the piece takes of the land: half extents, mouth, door, cut | `dungeons/mouth_pieces.json`, written by `db/tools/bake_mouths.gd` (four minutes) |
| Pads, the walk from the road, the cut under a stair, the record in `design.entrances` | `RegionSites.plan_mouths`, `_mouth_at` |
| The grown piece, its open ground taken off, lights and flames | `SiteMouths.prefab`, asked by `RegionSites.prefab` for a part of kind `mouth` |
| The prompt at the stair's foot | `SettlementEntrances.nearest` (`door`) |

**When an entrance piece or its recipe changes, bake the table again** and raise `SiteMouths.VERSION` (finished prefabs are kept on disk by it).
`test_db_mouths` MO1 says when the table is out of date.

## Proof
`world/dungeons/db/tests/test_db_mouths`: the table is of today's pieces; outside and inside agree (kind, size, tier, builders); each mouth has its own
piece; every way in is walked from the mouth to the foot of its stair, on the piece's voxels and the land's pads together; planted faults
(a row one voxel out, another kind, land left uncut, a stair without its floor) are caught.

`test_db_mouths_walk`: the hero, by his keys and in the real physics, walks down each of the pieces to its door and out again, two sizes each.

## To be photographed on the PC
`xvfb-run ... --script res://world/dungeons/db/tools/mouth_frames.gd -- seed=1 out=<folder> [pois=crypt,lava_tube,...]` takes each mouth from its road and from
80 m. `frames/mouths_seed1.jpg` is llvmpipe, NOT GPU-verified. Look at: the seam between the piece's own earth and the land round a stair; the
trodden forecourt; a mouth on a steep slope; each piece at night with its torch.
