# STATUS FC: the far city

| | |
|---|---|
| Branch | **`claude/cloud-fc-hamlets10` 39f06f87a6** = batch 10 93d82e1b38 + N's bench 0ba3a57af9 + mine. No C++, no baked data; `--import`. **READY for Z.** And `claude/cloud-fc-residents` 2b784c59c2, READY, on batch 9 |
| **On top of it** | **`claude/cloud-fc-day` 99bfa457f8, READY for Z** (hamlets10 + batch 10 2c7b60bbf0 + small places) |
| CS5, the breach | cured, **`claude/cloud-fc-breach` 673c3844b6, READY for Z** |
| **The day of the hamlets** | built, `docs/cloud/fc/HAMLET_DAY.md`; headless only, nobody has seen it on a card |
| **Quarters (TOWNS_PLAN)** | worldgen's record came at 17:25 UTC (`QUARTERS.md` on `prod-worldgen-shapes-ten`, not ready for a batch): first step built on `claude/cloud-fc-quarters` bf9b0c8776, work in progress, not for a batch: work at a quarter's landing, camp or shed |
| Before | `claude/cloud-fc-hours` **5d02a06c5d** = batch 9 e6a20152c9 + N's `cloud-n-keepers` cc4cfb92e + mine. No C++, no baked data. **READY for Z.** It merges into batch 9 6b9bfaaad4 without a clash (tried, not run there); `--import` for new scripts |
| **True now** | Asked for with `REALM_COUNTRY=wide`, a new journey has a real town and a real, far city on a ring of roads. By keys, mounted: 3.8 km there, in at the gate, the city awake, saved and loaded in it, 3.8 km home. New journeys get the near country until the lead has ridden the wide one on a real card |
| Order (1), set pieces | **both rows cured,** `test_poi_setpieces` 136 of 136 |
| Order (2), both countries kept | **holds,** with a new test that opens, saves and opens both; one fault found by it and cured |
| Order (3), the city by the hour | **looked at and cured,** table below |
| **Waits for others** | the ride on the PC (lead); WORLDGEN's sha with `landmark: true`, wall, suburb and terraces: then I plan the landmarks' far form before the houses and drop `radius_max_by_tier` |

## What was wrong, and is not any more (25 December)
1. **The border posts' columns** floated because `PoiCanvas.footing()` passed over whatever was dug in already, two layers deep. All is founded 0.75 m deep now (bridges as before).
2. **The shrine's letter** pointed rightly. The test used one place under two keys and wanted its second reading to be the first. What was wrong in the game: the sentence began small ("... west of here, some 100 paces"); it is a sentence now.
3. **A near journey opened inside a wide one kept the wide one's wild places,** 150 of them, and lacked 37 of its own. `ValleyPlaces` keyed its plan by the world and the day, and a load builds the new land into the same world. It goes by the land's own plan now. From the title it was always right.
4. **Open doors with nobody behind them.** Four causes: every hand of a house stood at a stall (a library, a noble house: all day); a lone keeper went to the square at noon or for his own shopping (gaol, alchemist, armourer, changer); the gaol had nobody at night; and who lived far off came up to an hour and a half late, since the way through the streets is 1.3 to 7.6 times the straight line. Now another hand comes where one is needed, whoever is alone stays, and he who opens sets out in time for the way he really walks (`SettlementCrowd.sets_out`).
5. **People stood a pace beside their place for good.** Only the nearest twelve look round; who fell out of them kept his last sidestep, a keeper 1.1 m beside her laden stall (`test_n_stalls` ST5, red on the base too).

## The far city by the clock (Fenarfell, old_empire, seed 1; 562 people)
On the square / in the streets; stalls laid out, each with its keeper, of 4; houses of business open. **Open with nobody in it: 0 at every hour** (before: 1 to 8).

| | Plain day | stalls | open | Market day | stalls | open |
|---|---|---|---|---|---|---|
| 08:00 | 5 / 43 | 4 | 31 | 4 / 68 | 4 | 32 |
| 08:30 | 6 / 47 | 4 | 31 | 4 / 222, on their way in | 4 | 32 |
| 13:00 | 7 / 137 | 4 | 40 | 16 / 55, **it rained** | 4 | 40 |
| 19:00 | 6 / 152 | covered | 17 | 3 / 122 | covered | 24 |
| 23:00 | 0 / 49 | covered | 7 | 0 / 47 | covered | 8 |

- **Who:** at eight the four stall-keepers; at one those at their midday meal or shopping; at seven people on their way to the inn; at eleven nobody.
- **Open at eleven at night:** guard tower, gaol, inn, poor lodging, tavern, gaming house, hospital; on the market day the stable too.
- **My judgement:** on a plain day a square with 5 to 7 people is thin for a city of 562, and four stalls are few. That is the plan's square (36 x 26 m), not the hours; WORLDGEN has the second square and the closeness. On a dry market day N's test counts some 250 on and about it at eleven.

## Green and red, each with its sha
- **5d02a06c5d (25 December), run on this very sha:** `test_city_hours` 46 of 46, `test_n_stalls` 6 of 6 (seeds 1 to 5 and the wide country), `test_n_city_day` 20 of 20, `test_we_settlement_sky`, `test_wide_journey` 9 of 9.
- **ceaa0aab82, the same but for the sidestep's cure (item 5):** `test_poi_setpieces` 136 of 136; `test_two_countries` near, wide, across and first; `test_every_script_loads`; `test_country_kept` seed 1 (first and travelled journey); `test_wild_places_journey`; `test_n_village_day`; `test_n_villages_e2e`; `test_wild_country_places` 8 of 8. `test_region_switch` on b4ad5edec. The planted faults are found: `plant=number`, `alone`, `lit`.
- **Red, not mine, the same on the tree without my work:** `test_n_city_e2e` CE6 (5 of 562 stand 1 to 4 m elsewhere at the same place after a fire and a load; on c60f3f82d too): N. `test_settlement_actors`, two rows, "opens with the settlement's own talk" (on batch 9 e6a20152c9 too, since X's cf931bfe00): X.
- **Not run by me:** the whole `data_tools_ci`, `test_country_kept` seeds 2 and 3, a window or a card. Lints on 5d02a06c5d: theme, land, op, copy_write, l10n, voice, raw_rng ok.
- **a835b9df9 (batch 8):** `test_wide_journey` 9 of 9; `test_wild_country_places` every row, by itself on the machine; `test_arrival_view` 10 of 10 in the near country; `test_every_script_loads`: only two of QA's old drivers fail, which lie uncommitted in my tree. (The first three ran on 9dbbf8470 or with the same files uncommitted.)
- **1c389dd06 (batch 7):** `test_wide_journey -- whole=1`, the whole way there and home by keys, green; `test_region_plan`, `test_wide_country` (12 worlds), `test_wide_places` (4), `test_houses_ahead`, `test_country_ahead`, `test_far_words`, `test_region_far`, `test_city_state`, ways ridden parts 1, 6 and 8 of 8: rc 0. Red: `test_region_safety` R1, the loading card's clock on a shared machine (known, not mine); `test_poi_setpieces`, a clue's words and some set-piece columns floating by 0.5 m: **the same two kinds of row are red on 8eddb64ec, before the wide country** (nobody has taken them yet).
- **b0e385600 (the plan as it stands):** `test_wide_country` **360 of 360** (Old Empire, Dark Age, Frontier Colonies, seeds 1 to 10, temperate, frozen, hot); `test_wide_places` **seeds 1 to 40**; ways ridden parts 2, 3, 4, 5, 7; the three siege journeys, `test_region_lay`, `_sites`, `_places`, `test_no_unseen_wall`, `test_biome_looks`: rc 0. `test_region_pages` one row red, Belorgard's shipped field cache not found by its key: I changed no file of that key, but my comparison with the base did not get through.
- `op_lint`, `datalint` R101, theme, voice, land, l10n, raw_rng: ok on 9e4b77667, not run since the join.
- **Not measured by me:** anything on a real card: frames, the first load, how the city looks.

## What it costs (4 cores, headless, shared)
Plan 6 to 12 s once, then 40 ms from disk or the save (about 200 KB with the journey). Engine memory after the build: 1369 MB near, 1416 MB wide. Far ground from the city: about 0.8 million vertices instead of 3.2. The lands' look map: 44 s before, about 22 now, same bytes; on 4 threads, and the load waits for it: **PERF, please measure it on the PC.** The city's 146 kinds of house part, 115 of them its own: 54 s for one grower on an empty disk (mean 0.47 s, worst 1.7 s). Along the roads 2.05 places a km within 90 m (near country 2.57); the longest stretch with nothing within 160 m is 703 m (near 916 m).

**Seen, not mine:** `game/ai/valley_residents.gd` 808 has the same fault as item 5 for the home valley's people: whoever leaves the nearest twelve keeps his last sidestep. The cure is two lines, as in `SettlementCrowd._tick_drawn`; left alone, for the owner's build is near (motion, N).

**Seen, not mine:** a ride of 3840 m took ten hours of the day, and the road post offers farther places in "1.0 h". Riding oneself costs much more of the day than the post. (lead, W)

## Log
- 25 December, 19:38 UTC: CS5 cured (the wall was wrong, not the row). **Handoff:** three branches wait for Z (residents, day, breach). Nothing is half done but `claude/cloud-fc-quarters` bf9b0c8776, which waits for worldgen's villages of several quarters: an outlying hamlet keeps its own well, beasts and work; market, feast, rest and inn draw it to the core. DG's `CultureForms.places(meta)` (`dg/THINGS.md`) says where one stands at a quarter's things: use it in `VillageDay.yards_of`. The live village has never been seen on a card.
- 25 December, 18:57 UTC: `claude/cloud-fc-day` 99bfa457f8 READY; what ran and what did not stands in INBOX_Z. Next: several quarters in a village, as soon as worldgen lays them.
- 25 December, 18:31 UTC: `claude/cloud-fc-day` (on hamlets10 and batch 10's tip): small places get honest time for their ways, a hand for the field, old people on the bench; its journeys by keys run now. The quarters' first step stands on a branch of its own.
- 25 December, 17:43 UTC: hamlets10 39f06f87a6 READY, 14 suites through on one code. Next: the people of a quarter.
- 25 December, 15:54 UTC: `claude/cloud-fc-hamlets10` 02c5f17b1c READY for batch 10; what is green, red and still running stands in INBOX_Z. A restart of the machine cut the three long suites off; they run again.
- 25 December, 14:01 UTC: **the day of the hamlets is built,** `claude/cloud-fc-hamlets` 4dc713ccb169009cd675d8761a087c8134277c39 (batch 9 ff682185b3 + N's evening 69139fc98 + mine): `docs/cloud/fc/HAMLET_DAY.md`, with the table. **Not READY yet:** the neighbours' suites run on this sha now. Read TOWNS_PLAN; the people of a quarter wait for its row in the record (asked of worldgen).
- 25 December, 12:28 UTC: **`claude/cloud-fc-residents` 2b784c59c25ff397c85cef45564703e51c1e947d READY for Z (batch 10)**, on batch 9 ff682185b3: the two lines in `valley_residents.gd` and the row LIFE-19 in `test_valley_life` (19 of 19; without the two lines it is red, four of four stand 0.95 m beside their place). op_lint ok. No other suite run on it. In work: the hamlets' day, `claude/cloud-fc-hamlets` (not pushed yet), on batch 9 ff682185b3 with N's evening 69139fc98.
- 25 December, 12:10 UTC: new session started. Next: the two lines in `valley_residents.gd` (808) on a branch of their own, then the day of the country's hamlets, hour by hour.
- 25 December, 09:42 UTC: all three orders done, `claude/cloud-fc-hours` READY.
- 25 December, 07:08 UTC: new session started; base `claude/cloud-z-batch9`; next: set-piece rows, near and wide saves, the city by the hour.
- 19:37 UTC started. 20:09 plan holds town and city, design pushed. 20:41 the city reached by keys. 21:50 first sight, bending roads, words. 22:20 saved and loaded in the city. 22:40 PERF's fence merged, in at the gate without a stop. 23:40 the journey's test green, the first half of the sweep too. 00:50 the whole sweep and 40 seeds of places green on one sha. 25 December, 03:10 the way there and home by keys; joined with batches 7 and 8; 05:50 all of it green there.
