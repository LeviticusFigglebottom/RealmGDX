# The square says where he is (AUDIT_8, "one town three times")

By the lead's order of 24 December, 17:40 ET. Rules: `game/world/townlife/town_sights.gd`; the valley's side: `valley_town_sights.gd` (ValleyLife provider `town_sights`); words and places: `data/themes/fantasy/towns/sights.json`; the fifteen models: `tools/ai_props/aip_squares.py`.

**The world's facts choose, never a preset's name** (`TownWorld.facts`): the first kit whose `need` holds. A plain crown has none. A kit, once chosen for a journey, stays: stone does not leave when a realm falls, only its words change. **Every name on a sign is the Chronicle's**; a sentence whose fact is not known in this world is left out.

| World (its fact) | In the square | By the well | By the south road | The custom |
| --- | --- | --- | --- | --- |
| The Old Empire (one realm holds half the towns) | the ruler's column, with the name before cut under it | box for petitions, a clerk | milestone to the throne | a petition for two coppers; the answer comes in two days, always |
| Dark Age (the roads are walked by night) | the fire that is not let go out, an old woman | boards with the names of the lost | | a log on the fire each evening, or one for a name on the boards |
| Shattered Provinces (borders shift) | | three poles: today's colours, a torn strip, a sawn stump | stakes, and whose town lies down the road | take the rope when the colours go up, or ask about the stump, or neither |
| Free Cities (a land of trade) | the town's scales, a weigher | three colours at one height: the league | a carter with a real cart's town and load | guess the weight, a copper a guess |
| Frontier Colonies (no realm, or a colony) | the first post with its notches, a carpenter | the last stump | new timber | cut your notch, once |
| The Wide Country (thick with old places) | a signpost with nine arms: the five nearest towns, their way and days | the rail of knots, a man who minds it | ropes, lanterns, a map mostly white | tie a knot before going below, undo it when home |

**What it costs him and gives:** coppers as said above; the regard of the town's realm for the first few times; a line in the journal; the fire burns higher until the next day. Nothing else in the simulation moves. Who minds a custom knows him again on a later day and answers to what he did.

**No house, stall or lamp was moved.** Three spots: (-5.2, -5.7), (-3.3, 7.8), (9.2, 11.8), off the roads and at least a metre from the watch's rounds (TS07 asks).

**Gates:** `game/tests/pr/test_town_sights.gd` (pure, six real histories, about a minute), `test_town_sights_walk.gd` (by keys from New Journey; `--preset=`, `--planted`). Pictures: `pr_square_look.gd` (`--bare=1`: without them).

**Pictures:** `docs/cloud/pr/square/six_arrival_SOFTWARE_not_gpu.jpg`: all six from the spot where he arrives, first seed, noon. Software-rendered (llvmpipe), NOT GPU-verified; the garish flowers are the software renderer. For the PC to photograph: that same spot in all six, the fire in Dark Age at dusk (from (3, -13) toward it), the Empire's column from its foot.

**Read blind** (`BLIND_3.md`): every world named from its square alone.
