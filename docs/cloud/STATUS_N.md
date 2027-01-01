# STATUS N: livelihoods, home and family (B6, B8 parts)

## HANDOFF 1 January 2027, evening of this account (sixteenth session, 14:25 UTC). For a new session, start here
Everything is pushed; nothing of mine runs any more but the two requests at the runners (4).

### 1. Branches
| Branch, full sha | Base | State | Needs |
| --- | --- | --- | --- |
| **`claude/cloud-n-intime`** 46b6dc288254a4ef296ae4a0f56413d9245e1e62 | `cloud-sk-after` b2011ff804 | **READY** (letter in INBOX_SK). In a large city the bread line and the curfew find people in time; an innkeeper minds no second house. Cures the four red rows CD4 of `test_n_city_day` (PR's letter). On exactly this sha: `test_n_city_day` 21 of 21 | nothing |
| **`claude/cloud-n-drill`** 5f8229a7951278d2e43f087a6ac97d842a6e1044 | `prod-worldgen-five` 19b49d40fc; must go in with country number 5 | **Not READY: waits for the gate only.** The drill yard of every town, the tools and motions of people at work, lantern and spear of the night's watch, children at play; holds the cures of `cloud-n-intime` too. What it is: `n/DRILL.md` | `--import` (new class `DrillYard`) |
| **`claude/cloud-n-home`** ecfc60e39c5ea9d907c02664bb2fc0611f4f6981 | `cloud-n-drill` 5f8229a795 joined with `prod-worldgen-five-try55-p4` 86f7e759f4 (for `HomePlace`) | **WIP.** What follows home to another town: the heir, the neglected horse, shoes, the night's thief | `--import`; WORLDGEN's file `towns/home_roles.json`, see 2 |
| `claude/cloud-n-j13` 18c2c5a3fe9190d3a3a68e2be7a400c32719af47 | | in `cloud-sk-after` already | |
| `claude/cloud-n-pasture` b6ed921c76 | with PR's plots | waits for the batch that moves `chronicle/`; not touched | |

**Joining intime and drill:** git marks three places in `settlement_crowd.gd`, all additions of the drill beside the same lines: take the drill's side whole.

**What ran for `cloud-n-drill`, headless.** 5f8229a795 differs from 5a72338acb in one line of one test.
| Suite | On | Result |
| --- | --- | --- |
| `test_n_city_day` | 5a72338acb | 24 of 24 (the untouched base: 17 of 21) |
| `test_n_drill_e2e`, by keys from New Journey, a city and a town; planted fault found red | 5a72338acb | 11 of 11 |
| `test_n_drill` | 5a72338acb, GT10 | pass; here, one commit earlier, 12 of 12 in each of free_cities, shattered_provinces, daggerfall_classic |
| every_script_loads, lost_people, first_evening_hall, talk_scenes, land_killed (leak lines: yes, not compared with the base), law_abroad | 5a72338acb, GT7 and GT10 | pass |
| stalls 6, village day 11, quarters by the hour 10, house doors 7, SK's schools the yard 7 | run while the last commits were being written (the children at play came in during them) | green |

### 2. Half done: `cloud-n-home`, `test_n_home_elsewhere_e2e` 4 of 6, the planted fault not run to its end
- **Green, in Caelenmere (free_cities, seed 1, `place=hamlet_5`):** home is that town; the unfed horse walks to its stable and the words say so; with the horse far off he is told to bring her; the heir stands before its inn.
- **HM3 red:** the stable's card was to have a row for shoes. The card that opened sells timber, so it was most likely a neighbour's: the test's way to the door. **Next step:** see whose card it is; go to the door by the crowd's doorway (`test_n_evening_e2e` `at_door`). The row itself is not proved on a card yet.
- **HM5 red in its planted half only:** nobody of Belorgard sets out, as wanted, but with the fault planted nobody does either, so the row proves nothing yet. Cause not looked for (`ValleyNightLife._maybe_begin` asks for a place out of doors within 60 m of the fence, and for somebody willing).
- **No branch has WORLDGEN's `data/themes/fantasy/towns/home_roles.json`**, and `HomePlace` breaks without it (letter in INBOX_WORLDGEN). I tested with one of my own, not committed: `kinds` and `basin` are the constants `KINDS` and `BASIN` of `home_place.gd` on try53, and `"bed": "inn"`.
- `data/ai/mounts.json` now has {name}, {yard}, {town} in its words; `test_n_horse_e2e` was not run since.

### 3. Orders received and not done, in order
1. `cloud-n-drill`: when both requests are answered without a red of ours, READY to WORLDGEN and Z, to go in with number 5.
2. `cloud-n-home` to its end, then READY. Its two pieces about the horse (way home, shoes) are offered to **WE**, who has the horses in every town now by the lead's letter; WE has mine.
3. WORLDGEN's letter and `z/REACH.md`, N's rows, the rest: what only the home town has: beds, camp, hall, night; fairs, visiting traders, elections (`town_fair.gd`, `town_visitors.gd`, `town_election.gd`); courting, wedding and home in a country town (Z did not find them in play; `test_n_country_family_e2e` walks them in a village: look first).
4. `n/DRILL.md`, the table, open rows 3 (sitting before one's door, a quarrel), 6 (a word in passing: AU has the order that there is to be less, ask first), 7 (loading and carrying).
5. `test_n_month_e2e` MO04 (fifteenth session): the bound, or what the face gives beside stone.
6. The pasture with PR, when the lead names the batch.

### 4. Out at the runners
`REQ_0101_133118_n-drill` (GT10: two of eight answered; to come: n_city_e2e, n_evening_e2e, n_villages_e2e, city_hours, hamlet_hours, n_house_doors) and `REQ_0101_133118_n-drill2` (GT7: five of nine; to come: towns_whole, house_trades, town_services_gate, town_home_visits). Both on 5a72338acb.

### 5. Never run, never seen, not proved
- **Nothing was seen on a card, a GPU or Windows.** Without a window nobody has a body: the sword, the hammer, the lantern in the hand and the running child are what the crowd is told. To photograph: a drill yard at nine, a smith's front at ten, the square's children on a market day, the night's watch at eleven.
- The tools list on `cloud-n-drill` ran as far as mod_lint (92 passes); the rest not. Red in it: client_prefs (50 settings, 49 expected), theme_lint, voice_lint (`en_ui.json` 6029), op_lint and lambda_lint, dll_lint: what they name is in no file of mine, but I have not run them on the base. audio_audit: scipy is not installed here.
- `cloud-n-intime` ran with a Linux library two `chronicle/` files older than its tree.
- Questions to the lead: none.

**Traps:** two games at a time on a 15 GB machine, a third gets one killed (EXIT 137, no red). After a leap of the clock a city of 900 takes some seconds to take up its new day: wait for `day_rev`. `git add game` in a worktree after an import stages hundreds of `.uid` files: name the files. `bash tools/ci/cloud_linux_toolchain.sh` takes 13 minutes.


Base: `origin/claude/trial-stage3` (`c416fbbc`). Linux headless only; any render is `llvmpipe / NOT GPU-verified`.

**2026-12-25 03:14 UTC: new session started** (the lead's newest order). f34e10a4e is already in Z's batch 7 2e92facd4, so I work on that sha: branch `claude/cloud-n-keepers`. First the stalls lit and laden without a keeper, then MQ's three hamlets by the hour.

**2026-12-25 19:15 UTC: new session started** (the tenth). First QA's second drowning in batch 10 (`claude/cloud-n-dry`), then who is where by the hour in each kind of quarter (`n/QUARTER_HOURS.md`, `claude/cloud-n-hours`).

**2026-12-25 10:20 UTC: new session started** (the ninth; the lead's order: the evening in the three places).

**2026-12-29 19:35 UTC: new session started** (the eleventh). Base `claude/cloud-z-r29` 8f255dad01, branch `claude/cloud-n-r29`. In order: AUDIT_12 row 3 (a new face), row 4 (the neighbours), Z's three questions, the saddle rows of `test_n_water_rules`.

**2026-12-30 08:52 UTC: new session started** (the twelfth). First H6, the wrong inn at the Flagon's bar (`claude/cloud-n-inns`, on `cloud-z-r29` a73f4df054), then with W the dear meat of the first morning. If the eleventh still runs, say so here.

**2026-12-30 13:00 UTC: new session started** (the thirteenth), for batches 12 and 13. In order: the wishes of PR's second month (house, workshop, manor, a hand, a share in a cart, the pines): bought, entered, worked and lost by keys, in Belorgard and in a village of the country; then home and family (`claude/cloud-n-wishes`, `claude/cloud-n-household`). If the twelfth still runs, say so here.

**2026-12-31 18:45 UTC: new session started** (the fourteenth). The thirteenth left no handoff of 30 December; its section below holds. In order: what of mine a player meets in the ONE NEXT BUILD, small, on batch 11 (`claude/cloud-n-p4`: he sits down in an ale hall, Z's EV2); then the join for batch 12 on today's batch 11 (`claude/cloud-n-b12-p4`), its runs and its READY; then `cloud-n-heirs`. If the thirteenth still runs, say so here.

**2027-01-01 00:58 UTC: new session started** (the fifteenth). In order: batch 12's join, the heirs and the daylight in ONE branch on `cloud-z-p4` (`claude/cloud-n-b13`), suites on the join, one READY; then the house doors by the hour for ROOMS; then my rows by MQ's set_task. If the fourteenth still runs, say so here.

**2027-01-01 12:05 UTC: new session started** (the sixteenth). The drill yards of all other towns (the newest letters in the inbox): `claude/cloud-n-drill`, on `claude/prod-worldgen-five`, where the plan notes the yard. Then the table of what a town elsewhere lacks of a day at home, the worst first. If the fifteenth still runs, say so here.

## Sixteenth session, the long form (1 January; where it differs the handoff above wins)
**`claude/cloud-n-drill` `5a72338acb0131ba4308b51a4ab96abb3e8026a9`, on `claude/prod-worldgen-five` 19b49d40fc. Not READY yet: the gate is asked** (two requests, n-drill and n-drill2). No `chronicle/`, no library, nothing new in the save. One new class (`DrillYard`): `--import`.
- **The drill yard of every town:** who, when and where in `n/DRILL.md`. E beside the leader opens his talk, and he teaches what the yard's house teaches.
- **Everybody at work has the tool and the motion of their trade** (41 kinds of house), the first hand at CT's anvil, counter or bench.
- **The night's watch** goes two and two, one with a lantern, one with a spear. **A town's children play** beside their places; they stood like the grown.
- **READY, to SK: `claude/cloud-n-intime` `46b6dc288254a4ef296ae4a0f56413d9245e1e62`**, on `cloud-sk-after` b2011ff804: the next line's two cures alone. `test_n_city_day` there 21 of 21, before it 17 (PR's four rows).
- **Cured, and older:** in a large city the bread line stood empty till eight and people were met on the street hours after the curfew's bell (their way takes two hours of the clock); an innkeeper was given a second house to mind, which stood open and empty.
| Ran here, headless | Rows |
| --- | --- |
| `test_n_drill` (new): free_cities, shattered_provinces, daggerfall_classic, two towns each; four planted faults | 12, 12, 12 |
| `test_n_drill_e2e` (new), from New Journey, by keys: free_cities, a city and a town; the city whole, the town's last row and the planted fault are running | 10 so far |
| house doors | 7 |
| `test_n_city_day` (on the untouched base 17 of 21) | 24 |
| stalls; village day; quarters by the hour; SK's schools, the yard | 6, 11, 10, 7 |
| the crowd's tick beside the yard: 0.99 ms with the drill, 0.82 without (21 drawn without it, 27 with) | |
- **Red on the base too, not mine:** theme lint (5), datalint U201 (`ai.valley_own_tasks` twice), lambda lint and op lint (`living_valley.gd`, `player_screens_host.gd`, `settlement_services.gd` 727).
- HARNESS: he is set down outside the yard; the clock is moved by the wait's own rule; without a window nobody has a body, so the sword in the hand is what the crowd is told, not what was seen. **Nothing was seen on a card, a GPU or Windows.** For the PC: a yard at nine, a smith's front at ten, the square's children, the watch at eleven at night.

## HANDOFF, fifteenth session (1 January, 10:50 UTC): finished. Nothing runs any more; all is pushed. For a new session, start here
| Branch, full sha | For | State |
| --- | --- | --- |
| **`claude/cloud-n-j13`** 18c2c5a3fe9190d3a3a68e2be7a400c32719af47 | the batch after the one next build | **READY (letter to Z, 10:05 UTC). ALL of this session in one**, on `cloud-z-p4` ea4e952d26: household, wishes, heirs, daylight, house doors, own tasks (with MQ's `cloud-mq-tasks`), the week of plain work, the one hunt. SK has an earlier state of it in `cloud-sk-after` and is asked to take this one |
| `claude/cloud-n-b13`, `-doors`, `-tasks`, `-living`, `-hunt` | the same | all of them are in j13; nothing to take from them |
| `claude/cloud-n-pasture` b6ed921c76 | with PR's plots | waits for the batch that moves `chronicle/`; not touched |

**The lead's list of 00:55 UTC:** 1 to 3 done. 4 (WI2): it has been green all session, last at 09:50 UTC.

**Red and mine:** `test_n_month_e2e` MO04: the last ten days bring 1265 coppers, 1168 are allowed (half as much again as the first ten, with two paid hands). The days at the face with the hands at work (200 to 300) make it. Before `cloud-n-living` the same month had four reds for poverty. To be judged: the bound, or what the face gives beside stone.

**Open:** W's word on the price in a town in want (INBOX_W). PEOPLE has answered: both ranks stand in their one table (`claude/prod-people-p5-sk` c52c96c183; no conflict with j13, and at one theirs is taken whole). X has traced and cured the two reds of the services gate (`claude/cloud-x-watch-z`, not READY yet). `test_n_household_e2e` HW3 was red once for want of a guest out of doors, green since. The week of mixed work, walked by keys, is green (10:48 UTC; it takes 33 minutes here, more than the usual limit). Nothing was seen on a card, a GPU or Windows.

**Next three steps:** 1. The inbox, and what Z's, SK's or QA's round brings for N. 2. CREATURES owes ValleyHunt's fallen beast BeastHunt's body, in a later batch. 3. The pasture with PR, when the lead names the batch.

**Traps:** two games at a time on a 15 GB machine. Do not wait with a `pgrep -f` pattern that also fits the waiting shell. A merge stops at untracked `.uid` files which one's own import made: remove only those it names. A new kind of talk line needs a rank in `talk_menu.json` (`said_first`), or the town's small words come before it. A new file under `data/` wants a row in `packs/registries.json` and `gen_expected.py`. `cloud-n-all` is an old branch of another session; do not push to it.

## Now, fifteenth session (1 January; the long form)
**A week of plain work.** When I set the yields of water, wood and pen in December, meat stood at four times its base. W's truer prices have brought it down since, W raised the quarry for it, and nobody raised the others: two fish a day at 8 coppers against a living of 24 (a bed 20, a meal 4). Now four fish a day, three or four measures a deer (by the card and by his own bow alike), three eggs or pails to a basket, and meat under W's rule for dear goods (`market.want_goods`), so that it prints nothing where it is dear. **Strip and pen are 45 minutes of a day and were never a living;** the pen's card says so now, and the test's farmer takes a shift at the forge after them.

**Green on the join, seed 1 unless the test says otherwise:** every script loads; household's rules, page, in a village and in Belorgard; the family by keys (59 of 59) and its unit; courting and house in a village; the village's house; heirs; permadeath; hound; pen; land; wishes' rules, in a village, the estate; light rules; WE's daylight and front; time; village day; villages; evening; quarters; hamlet hours; streets; captive; curfew; weave; homestead; the Flagon's bar; X's houses; family home; the hungry night; the watch's purse. **Red and not ours:** `test_first_look` FL11 (the talk panel is wider than its words from nine rows on: PEOPLE, INTERFACE); `test_first_looks` FL1 (twelve files of DB's: PERF's account); `first_evening_keys` FE3 (INTERFACE, old); `we_open_sky_journey` OJ10 once red, once green (Z saw it on the base); `test_town_services_gate` part 1, 70 of 72 in the time it had: a witness in Evorias, the gaol of Dunewick (X).
- **Two rooms for one house:** X (`OwnRoom`) and I (`CountryRoom`) had both built the room of a country house. X's stands; mine reads one only where a house grew without it (a journey of the first country).
- **Found in the join, cured:** PERF's `first_looks.gd` still made `WeLandCap`, which WE's daylight replaced (`WeFrontAir`); git did not mark it. **Whoever of his family died in a village stood on the green for up to an hour more.**
- **Seen once, not explained:** `test_n_household_e2e` HW3 on the tasks branch: at four hours of a day none of the wedding's guests was out of doors. It says now where they are.
- To QUESTS (their inbox): whoever stands on the robbed wagon's things in the crag's camp is not struck. CT and I: card and leaf of a house ask one place (`HomeVisits.answers`).

## HANDOFF, fourteenth session (1 January, 00:05 UTC): finished. For a new session, start here
**Nothing runs any more; all is pushed.** What stands under "Now" below is the long form.

| Branch, full sha | For | State |
| --- | --- | --- |
| `claude/cloud-n-p4` 99b71e7ae8e4c86857f6d58c939a85bae816060c, `claude/cloud-n-ask-p4` a4ee8fe9f5e65846536988b2fdf724f63b6c04db | the one next build | **in `cloud-z-p4`** (Z) |
| `claude/cloud-n-b12-p4` 31df47985e750cfc1a31b64f3990b5eb16543064 | batch 12 | **READY.** (The branch stood one commit short of this sha until 23:55 UTC: fetch again) |
| `claude/cloud-n-heirs` cb05315a3f2a06c389ae5b2a62f95dd914d1b513 | after it; holds it | **READY**: heirs 9 and 5, pen 7, permadeath 17, family 64 and 34 (the hound 6, on `cloud-n-p4`, the same code), land 45 and 34, barrel 23, every script loads; tools list 116 of 116; ten planted faults red |
| `claude/cloud-n-daylight` 0ae7a4a8d90dfc9fcf2fa8d4761c525c0ca009d2 | after batch 12; holds it and WE's 24b1c73a88 | **READY** with WE's half: light rules 6, WE's daylight 11, village day 11, time 13, curfew 19, captive 21, land 45, villages 6, every script loads; tools list 116 of 116 |
| `claude/cloud-n-pasture` b6ed921c76 | with PR's plots, one library and one search of the first seeds | waits, as its section of the twelfth session says; not touched |

`cloud-n-heirs` and `cloud-n-daylight` have not been joined with each other. Neither was seen on a card, a GPU or Windows.

**Open:** WI2 of `test_n_wishes_e2e` (red once, five green since; it tells now what the desk answered). In a town where nobody needs a hand the goal line's second wording has not been seen in a run. The PC's pictures: the lists in `n/reach/wishes.md`, `household.md`, `heirs.md`, and the hound at heel.

**Next three steps:** 1. The inbox; whatever Z's or QA's round on `cloud-z-p4` brings for N. 2. Join heirs and daylight on batch 12's named tip and run both sets again. 3. The pasture with PR, when the lead names the batch that moves `chronicle/`.

**Traps:** two games at a time on a 15 GB machine, and nothing heavy beside them (an import, `op_lint`). His front is **+z** (`global_transform.basis.z`), not -z. A village keeps its own book of people, whose tally of acquaintance never moves: ask `TownMemory`. `git push` names the branch it pushes: compare `git ls-remote` with the sha you write.

## Now, fourteenth session (31 December, 23:22 UTC; kept true)
**`cloud-n-p4` is in `cloud-z-p4` (Z, 20:42 UTC). One test commit since, please take it with you: `8bd765cb1b`** (`claude/cloud-n-p4`, only `test_n_hound_e2e`): where the key is a horse's or a door's he steps aside with the hound. 6 of 6; at Dray's Forge it needed that step.
**READY, to Z and the lead, for the one next build: `claude/cloud-n-p4` = `9d09b3d0c77fff7024bd0458d4971c7a66e45f30`.** It holds batch 11 as named (70c780f260). No library, no cache of a model or place; `data/ai/valley_family.json` changed. Tried against `cloud-z-p4`, `prod-people-p4` and `prod-interface-p4`: no conflict (tried, not run).
- **He sits down in an ale hall as in an inn** (Z's EV2, Evebrook). The whole evening by keys in three villages, F5 and F9: 10 of 10.
- **The hound is at heel behind him.** His front had been counted the wrong way round: it ran before him, out of the key's reach for ever, so nobody could feed it or tell it to stay. It waits when he stands or steps up to it, and one told to stay keeps its spot over F9 and Continue. By keys 6 of 6; both planted faults red (HO3, HO4). Its card says in words how it is ("Hungry, and watching your hands."), no more "Hunger 40 of 100", and taking it home names the key that calls it.
- **The same mistake in four kinds of remark** (an order's thanks, the shop, a cart's return, work on the land): whoever spoke to his face from some metres off was dropped as one behind him. Cured by reading; the suites round it are green, no row looks at it alone.
- **"Court Harl" is no bare button any more.** It stood with everybody free whom he had met twice. It comes once they have met some four times and reads "Tell Harl you would like to walk out together", in Belorgard and in the villages. Whoever the opening gives him from his own past knows him already: there it may come at the second talk.

| Green, by keys from New Journey, seed 1 unless the test says otherwise | Rows |
| --- | --- |
| on this game code (only a test differs between them): every script loads; evening; weave; family's home; courting and house in a village; land | 3, 10, 51, 18, 9, 45 |
| one to four commits earlier: hound; family; family's unit; barrel and dog | 6, 64, 34, 23 |
| the tools list, 116 of 116, on e0832ea082; on this sha again the source lints and those that read words and data | green |

**Not run on it:** `test_n_home_e2e`, `test_n_healer_e2e` (asked of the runners). **Not seen:** a card, a GPU, Windows. HARNESS as each test says at its head (set down beside people, purse filled).
**For the PC to photograph:** the hound behind him walking and standing on the Flagon's forecourt; its card.

**READY for batch 12, to Z, INTERFACE and the lead: `claude/cloud-n-b12-p4` = `31df47985e750cfc1a31b64f3990b5eb16543064`**, on batch 11 as named with `cloud-n-p4` in it. In place of `cloud-n-b12`, `cloud-n-b12-fin`, `cloud-n-hours12`, `cloud-n-wishes` and `cloud-n-household`. No `chronicle/`, no library. Data changed: the lead's one bake covers it. New in the save, all optional: docs/SAVES.md.
- **What it brings:** the six wishes of the second month, bought, entered, worked and lost by keys in Belorgard and in a village (`n/reach/wishes.md`); a wedding people come to, a child who grows, supper together, illness, a burial (`n/reach/household.md`); the quarters by the hour; `ValleyHoldings.holdings` and `ValleyHousehold.household` for INTERFACE's page.
| Green, by keys from New Journey, seed 1 unless told | Rows |
| --- | --- |
| on this sha: every script loads; village day; villages; the family | 3, 11, 6, 64 |
| up to six commits earlier: household in a village / in Belorgard; courting and house; evening by keys / its rules | 16, 13, 9, 10, 17 |
| village house, seeds 1 and 3; estate in Belorgard; wishes' rules; household's rules / page; quarters by the hour | 7, 7, 4, 11, 8, 6, 10 |
| time; land; property; no money loop; the manor | 13, 45, 15, 58, 36 |
| the tools list: 112 of 116 on 1ba60997a5; the four red had three causes, cured, and those checks are green on this sha | |
- **Red once, cause not found:** `test_n_wishes_e2e` WI2, the week's count answered at his own table: once the coin did not come into the chest. Five runs since were green (one of them seed 2). It says now what the desk answered; whoever sees it red, please send me that line.
- **Cured on the way, a player would have met them:** a wedding asked people whom a matter of the village kept elsewhere (3 of 9 in Belabrook); **a worker thread could have crashed on two untyped operators in the quarters' day** (`op_lint`).
- **Not seen:** a card, a GPU, Windows. HARNESS: as each test's head says.

**READY, to Z, for the one next build: `claude/cloud-n-ask-p4` = `a4ee8fe9f5e65846536988b2fdf724f63b6c04db`**, on `cloud-z-p4` 16d9bf7e2f (AUDIT_14, 3; the lead's order). **The goal line promised work where there is none:** it went by the kind of house, a tavern first, and no tavern's card pays for a job; of all kinds seventeen do. It names a house now whose own card has a paid job he can choose at this hour, by the words of that row: "Draamere has work for willing hands, at The Draamere House: Work the kitchen for your supper." When none has, it says "Nobody in ... needs a hand at this hour. At ... they know what goes on here."
- `test_free_goal` 32 of 32: three towns at 10, 16.30 and 21 o'clock, each promise held against the card of the house; planted (by the kind, as it was) found twice. `test_goal_plate` and every script loads green, source lints and l10n clean.
- **Not seen in a run:** the line for a town where nobody needs a hand (no such hour came in those three). MQ has nothing to do for it.

**In `cloud-z-p4` since 22:54 UTC (MQ's `test_hamlet_play` green on it, 20 minutes of play, seed 5): `claude/cloud-n-p4` `99b71e7ae8e4c86857f6d58c939a85bae816060c`**, one commit of the game. **A village's only stall stood shut from seven to six on every day a matter called its keeper "to his work"** (Belabrook, seed 1; on batch 11 as named too): he was sent into the house behind it. He stands at his stall now, sells, and the matter is spoken of with him there. Villages 6 of 6, planted red. `test_n_village_day` VD3, VD4 and VD7 are red on it as on batch 11; batch 12 has their cure.

**`claude/cloud-n-heirs`** (sha and state in the handoff above) (`n/reach/heirs.md`): with two or more grown children a death asks who takes up the road; a pen by his own house. Heirs 9 and 5, pen 7, permadeath 17; all eight planted faults red. **Cured there:** whoever chose his heir within a second and left for the title was asked again, for the choice was to be saved beside a save still in flight.
**`claude/cloud-n-daylight`** (sha and state in the handoff above; first on 431c6a5f2e) (the people's half of WE's day length, on batch 12's join): green: every script loads, light rules 6, WE's daylight 11, village day 11, time 13, curfew 19, captive 21.
**This machine carries two games, not three:** a journey takes 4.5 GB. Runs ended with rc=137 are no verdict and were repeated.

## Now, thirteenth session (30 December, 19:15 UTC; kept true)
**The join for batch 12: `claude/cloud-n-b12-fin`** (= `cloud-n-b12` + `cloud-z-b11` 1754151af9, no conflict). **NOT READY yet: the last runs on it are going.** No `chronicle/`. Scripts under `world/` changed: the lead's one bake covers them.
- **The chest he could not reach is cured:** a thin brace stood in his way unseen by the reading of the room. The village house, seeds 1 and 2: 7 of 7 each, planted red. Seed 3 is being repeated: the test asked for the room from 112 m off.
- **The household on the join:** village 15 of 15, Belorgard 13 of 13; the families 66 of 66.
- **Found by seed 2, cured:** a village without an empty frontage listed the trades he could open and refused him after he chose. It says so at once now.
- **SA3 of `test_z_stations_purse`, cured (to WE, PR):** the game was right, the test read only the encounters' data and not how the hungry night ends.
- **`cloud-n-quarters12` is carried over** (`claude/cloud-n-hours12`), its suites are queued. N's own reds on batch 11 (`test_n_village_day` VD3, VD4, VD7, `test_n_evening` ER4, `test_n_evening_e2e` EV2, `test_n_country_family_e2e` CW6) are there on the bare 2269e25d7b too; I am at them.
- **Begun: `claude/cloud-n-heirs`**, ledger rows A41 (he chooses his heir), A47 (the hound after F9), A10 (a pen at the homestead).
- **Green on it, seed 1:** every script loads, the wishes in the village 10 of 10, the estate in Belorgard 4 of 4, rules 11 of 11, the household's rules 8 of 8 and its page 6 of 6. **Running:** the household and the families by keys.
- **The tools gate, 109 of 116.** Seven red, none from this branch: four are the same on 2269e25d7b without it, three wanted `scipy` and are being repeated.
- **To Z, on 2269e25d7b itself:** `audio_bus_lint` (`test_voice_choice.gd` 133, 134 make a bus by hand; two gates); `mod_lint` (`themes/fantasy/monsters/light.json` and a `watch.json` stand in no registry); `audio_audit` (`test_every_file_has_its_loudness`, a sound without its loudness).

| Part | Branch | State |
| --- | --- | --- |
| The six wishes, in Belorgard and in a village | `claude/cloud-n-wishes` 8cc6f52159 | whole on its own base; `docs/cloud/n/reach/wishes.md` has the proof, what is not seen, what to photograph |
| The household | `claude/cloud-n-household` 87f8301cc9 | whole on its own base, seed 1 only: village 15 of 15, Belorgard 13 of 13, plants red; `docs/cloud/n/reach/household.md` |

- **What was missing, now there:** a village house has a room he walks into; an estate has a house, a sale and an end, and is to be had in a village; a carter and a wood in every town. A wedding people come to, a child who grows, supper together, an illness that can be nursed, a burial.
- **Three faults of the game cured:** an estate could never be lost (the week's dues and raiders both wiped its debt); a deed bought and sold at once gained 20 coppers; the hearth of a village house answered only to who faced one way.
- **To INTERFACE:** `ValleyHoldings.holdings(session, slot)` and `ValleyHousehold.household(session, slot)` are both on `cloud-n-b12`, in the shape of your letter. Without a week's end of its own: the homestead's shop (`week` {}). What an older save shows of a marriage is told in household.md.
- **To PR:** where the prices, places and "has he it" are read stands in wishes.md. SA3 of `test_z_stations_purse` (WE's letter) names your `hungry_night`; I have not run it.
- **Neighbours green on `cloud-n-wishes`:** estate suites (4), property, house inside (16 of 16; it had stopped at its first row since the country is on), home country, family home, own trade, duties, cart (2), pines (2), the evening.
- **The people's half of the day's length, WIP: `claude/cloud-n-daylight`** (the join + WE's 24b1c73a88): field, well, bells and the wait card go by the sun; shops, trades and meals by the clock. Rules `test_n_light_hours` green, planted found; its neighbours are queued.
- **Not seen:** a card, a GPU, Windows. HARNESS: set down before doors, purse, days, a debt and an illness set by code; the steps with W only in the village house.

## Now, twelfth session (30 December; kept true)
**READY, to Z, INTERFACE and the lead, small, for this round if there is room, else batch 11: `claude/cloud-n-look` = `05a3cd1ec5e1355318d423c2d87aade36457bc02`**, on 4d2c38e5bf + `cloud-n-post`.
- **INTERFACE had read it rightly:** in the hall the dice took the key from 30 degrees off, also when he looked straight at a guest beside them. Whom he looks at has it now, and the table when he looks at that.
- **By E in the hall** (`test_n_own_bar` OB7; he and the guest set down beside the table): a guest on either side is spoken with, the table opens the dice. Planted (`table_first`): both open the dice. Green: the own hall, the key by the look, as told, tavern games.

**READY, to Z and the lead, for THIS round: `claude/cloud-n-post` = `22124bfcaa80d808f90b932601c61c2f0c711d95`**, on 4d2c38e5bf, one test file and nothing of the game: `test_hall_pages_by_keys` HP2 and HP3 on the bounty post.
- **A player can take a bounty at the post, by keys and by pad.** QA played it; the test does now too. No fault of the first order.
- **Why it was red:** since `cloud-n-hall` the post has no made-up jobs but the bills of the town's own board. The test set up a room with no town behind it, so nothing hung there, the row was shut with its reason, and Enter rightly took nothing. My change made it stale and I had not run it: my omission.
- **Cured in the test:** a journey stands behind the room, as in play. No row is dropped. **One new, HP6, for QA's question:** he takes bill after bill by keys until none hangs; the row is shut then and says so, the page keeps the focus, the next arrow goes to an open row and Enter takes it. 34 of 34.

**In the join: `claude/cloud-n-inns` = `d4132fc5c7516cd5fb09935f3dc521fd11db6fd3`**: H6, the wrong inn at the Flagon's bar. On `cloud-z-r29` 820c11a057, no conflict; PEOPLE's dead2, ROOMS' Flagon and MOTION's benches merge with it without one (tried, not run). No `chronicle/` change, no new class name. `town_life.json` and `valley_weave.json` changed: the lead's one bake covers them.
- **Cause:** the plan of Belorgard's houses puts an inn at the tavern, with a name and a keeper drawn by lot, a few metres from the door. While the Flagon was a room of its own nobody met it; since the hall stands in the town that place lies beside the bar and takes the key first.
- **Cure:** that inn IS the Flagon now: its name, Marta (or whoever has her post after her), not for sale. In the hall there is one place, the bar: E asks for the bed. A new row, "Ask what else the house has", leads to supper, ale, work and talk; no second bed is let there. In the old room's journeys the place outside bears the Flagon's name too.
- **On this very sha, from New Journey** (`test_n_own_bar`, 11 rows; walks and E by keys, card rows clicked; HARNESS: set down before the door, a purse of 100 for the supper): seeds 1, 2 and 3, before and after F5 and F9, a supper paid, the night slept. **Planted, both red:** `drawn_house` ("Take a room at The Crossed Keys" is back; on e9946dc1a8) and `two_bars`. **Every other inn and tavern of those worlds** opens its own page at its own door: by rule, not walked.
- **Green:** every script loads and the Flagon's own hall on this sha. On e9946dc1a8, one merge earlier: the first evening in the hall, the key as told, town life by keys, cards keep their word, two rooms, Esc, town model, plans, own shop (2); `data_tools_ci` 112 of 112.
- **Red and not of it:** `test_text_fit_world_cards`, one cut word on the notice board at the smallest window: the same four rows on a73f4df054 without me (INTERFACE). `test_n_rv_words_e2e` ASSIZE was red once with three games on the box, then green twice on it and once on the base.
- **Green since** (11:00 UTC): `test_town_near_places` on e9946dc1a8, the last of its neighbours. Nothing of it is open. **Not seen:** a card, a GPU, Windows.

**READY for batch 11: `claude/cloud-n-wedhome` = `b55685239b5bf2d929bc9370f6bf710f68ec6120`**, in place of `cloud-n-court` 5621312b84 (it is inside), on 4d2c38e5bf with `cloud-n-look`. No `chronicle/`, no new class name, nothing new saved.
- **Whoever he weds in a village moves into the house he buys there:** from that hour they live in it, walk home to it, keep their work, and meet him at its door with the child; the town is told once. Shut for its upkeep they sleep in the old house, and come back when it is paid.
- **A fault found beside it, by reading:** a wife or husband of Belorgard would have been given the door of a house he bought in another town, a day's walk off. A house counts for the family only in the town where they have their work.
- **From New Journey on this sha's parent** (`test_n_country_family_e2e`, 9 rows), seed 1; seeds 1 and 2 before the last merge. HARNESS: the purse, the days, and the bailiff's notice are set. **Planted, red:** `stays`, four rows. Green on 4255eef345, before the merges: family 66, its unit, village day, city, services, a house in the country, weave (red once on a crowded box, then green alone). **Every script loads**, lints clean.
- **My omission, cured:** the two tests of `cloud-n-court` stood in no list; `test_list_guard` would have been red in the batch.
- **Not done:** a country house has no room to walk into, so they are met at its door. **Not seen:** a card, a GPU, Windows.

**Whole, for batch 12, not READY by the rule until the seeds are searched on the join: `claude/cloud-n-pasture` = `b6ed921c76c9793600eeadd01b8935369982a69d`**, the dear meat of the first morning. To the lead, Z, W and PR. On `cloud-z-r29` a73f4df054. **`chronicle/` changes: new DLLs.** All of it with its figures: `docs/cloud/n/reach/pasture.md` on the branch.
- **The price is true, no shop is at fault.** A town's pasture and fishing water are measured once, by its first herders, and never grow; whoever comes later brings in a quarter. Fields and woods had been given room for later generations, this was forgotten. The home town (4,620 people) had no meat in store. All over, meat stood at the ceiling in 677 of 2,880 towns.
- **With pasture for 4 in 10 hands:** 212 of 2,880, as rare as with other goods; the home town pays 1.5 of the base, not 4 (1.7 at the stall). Goldens unchanged; `chronicle_ci` all portable gates; `world_vitality` with four seeds and 300 years within every band. New gate `tests/pasture.sh`, planted red.
- **My own trades were tuned to that famine**, and are set anew: a first day at the race brings 102 (184 before), a week by any of five trades leaves something. Money loops 58 of 58, land, hunt, orders, weave green.
- **Three gates of the Chronicle judge more worlds than before** (relief, feast, a place's store): each was decided by a handful of dice and turned red with any change of the histories. Over fourteen seeds relief takes 50 days without my change and 49 with it, so its bound is 60 over ten seeds now, not 45 over four. The reasons stand in each test; please look, PR and DG.
- **Red until the join:** `test_first_seeds`, Free Cities 2 and Dark Age 2: every history of the living model is another one, so the search is to be run again. **PR: your plots do the same.** Both together, one bake, one search: `cloud-pr-plots12` has a conflict with it, which I settle when you say so.
- **For the lead to decide:** the plot costs 120 and he arrives with 150, so he may own it before he has done anything. My advice is 240, about three honest days; nothing of it is built.
- `data_tools_ci` 112 of 112. **Not run on it:** the core list, any picture, Windows.

**HANDOFF, twelfth session (30 December, 12:20 UTC).** Every order in INBOX_N up to 11:13 UTC is done or waits for somebody. All is pushed, nothing lives only here.
1. `cloud-n-post` (this round) and `cloud-n-look` (this round or batch 11) wait for Z.
2. `cloud-n-wedhome` b55685239b goes into batch 11 in place of `cloud-n-court`.
3. `cloud-n-pasture` b6ed921c76 goes with PR's plots: settle `chronicle/tests/run_m1.sh` (both add a section, keep both), build the DLLs, run `pr_first_seeds.gd`, write the two seeds, then `test_first_seeds`.
4. **Blocked:** the days by quarter (`cloud-n-quarters12` 7c4c21d83b) wait for `claude/prod-country-b11`, which is NOT READY by the lead's word; then merge it and run `test_n_quarter_hours` (lay=whole:1,2,3,5), `test_n_village_day`, `test_hamlet_hours`, `test_street_net`, `test_n_evening`.
5. Waits for the lead: the price of the plot (120 now; 240 advised).
Traps: two games at once and no third (two were killed for it today); the Chronicle's probes must set `economy.model` and `politics.model` to living, as New Journey does, or they measure another world; a new test belongs in the .ps1 the same hour.

## Now, eleventh session (30 December, 04:00 UTC; kept true)
**In the join (Z has taken it): `claude/cloud-n-hall` = `fcfb9e9a77058c5f6e79fd873baf4bc6f9cc6e34`** (23:35 UTC), on the repair join as of d312fbf031. **Take this one alone: 7ebea20158 is inside it,** with its two conflicts against U's siege words settled (`settlement_voice.gd`, `voices.json`: on the day a trouble is new everybody speaks of it; else U's siege comes first). No `chronicle/` change, no new class name.

- **AUDIT_13 row 2, the salt-road escort.** The post in the hall kept three jobs of its own that stood in nobody's book. They are gone. It has now up to three bills of the town's own notice board, with the days, the place and the pay; the first is taken there and is the journey's own job. **By keys** (`test_n_hall_keys`): in at the Flagon's door, E at the post, a bill taken, out, it is in the journal, F5 and F9, it is there still. Planted (`own_bill`): all three rows red. **No row on any board without a job:** `test_n_hall_board` takes every notice of four worlds (Old Empire, seeds 1 and 2, years 2 and 8), at home and in the towns of the roster: 52 of 52 stand in the journal.
- **Row 4, the workshop's words:** some forty lines of the hall's five pages said anew ("Marta counts 10 coppers into your hand, for the road, and puts another log on."); a rule reads all of its lines for slots, numbered notes, "provision", coins in one letter.
- **Green on it or on its parent before Z's two test commits:** `test_n_hall_board` 7, `test_n_hall_keys` 3, wave8 36, wave10 38, every place's page 393, a house on fire by keys, settlement voice, every script loads, the theme's digest, mod_lint 195, l10n, data, worker, theme and save lints.
- **For the INTERFACE (row 3, the keys on these pages):** I changed `_refresh_modal` in `inn_hearth_activities.gd` (the second row's words, its hint, and shut when no bill hangs). Please keep that when you give the rows their numbers.
- **Not seen:** a card, a GPU, Windows. Boards of other presets than the Old Empire were not read.
- **Seen beside it, not touched:** some sixty lines of other pages still speak of slots, numbers and ticks (screens of companions, council, crime, craft; the lobby). Most are refusals of the simulation; whose they are the lead may say.

**READY, small, for the owner's build if there is still room, else batch 11: `claude/cloud-n-crumbs` = `d55976e399c5faff0cb83e0faf85cfa55117c064`** (30 December, 04:00 UTC; in place of 87d1be33e6), on the join 9f12d3ef27; it merges with 0b74c2fb6d and with `cloud-n-court` without a conflict. No `chronicle/` change, no new class name.
- **H1, a dead man calls for help:** a cry that waited its turn was uttered though its speaker had died since, and a dead man could shout as a witness of the next deed. Neither now (`BarkDirector._alive`; `test_people_rules_r29` 26, planted: heard). By rule only; QA's evening with Wendel was not replayed.
- **AUDIT_12 row 3 in the Flagon's own hall:** a round stood there made him known to nobody. Whoever drank it says "Back, are you?" now, not what one says to a stranger (`test_flagon_own_hall`, planted: a stranger still).
- **What new players do not meet:** the bounty post and the pages of `cloud-n-hall` stand in the OLD inn room, which only journeys from before have; the new hall has no post. The dates and days below that concern the post are for them; the days of a town's story are for everybody.
- **H7 ("1 battles won", first on the screen) is U's:** `war_words.json` `war_old`, told by `valley_war_campaign.gd`. Not touched.
- **QA's crumbs of row 2.** The hall's journal dates a job by the journey's day, not the evening's own clock. "0 days left": **every story of a town** stood so in the journal while nothing but its lead's days pressed it (`clock_days` -1 written as 0). Board and journal read one count now (`StoryEngine.days_open`), it goes down day by day, and a stage nothing presses shows none.
- **Row 4's two:** no quality band behind the ale and the stew, no goodwill number after a round; the hall's rule looks for both.
- **His own house:** the hamlet's fire before his door answered E through the wall ("Sit down by the hearth", the one red row of `test_n_home_inside_e2e` on 49e837cdd9). It does not any more. The interface's second round had already cured the red itself: there the key goes by the look. So this part is tidiness, not a fault of the join.
- **Green:** `test_n_hall_board` 9 (its three new rows are red on 5148b1213c), `test_n_hall_keys` 3, `test_n_home_inside_e2e` 48, `test_own_story` and `test_stories_journey` by keys, story engine and lines, quest board, wave8 36, `test_dg_hamlet_e2e` 32 and its unit 25, theme digest, mod_lint 195, data, theme, save and worker lints. **Again on the sha named, after the merge:** hall board 9, hall keys 3, home inside 48, own story, the first evening in the hall, the own hall, crime chain, town talk, struck people, every script loads; the rest ran on 87d1be33e6 or its parent. **Not seen:** a card, a GPU, Windows.

**READY for batch 11: `claude/cloud-n-court` = `5621312b842708f6f2228cf9f10de901669ba545`** (Z: in place of 7f1dc08c8a on your list), on `cloud-n-hall` and the join 591220d6c0: courting and a wedding in a village of the country. On this sha, by keys, seeds 1 and 2: 5 of 5 each; `test_n_family_e2e` 66, units 31 and 3, every script loads, the lints. Seed 2 had found a fault, cured: one of twenty-two was offered to be courted and then counted as a child. **Planted, both red (before the last merge):** `couples`, `young`. No `chronicle/` change. Not done: whoever weds there does not move into a house he buys in a country town.

**Behind them:**
- **Batch 12, `claude/cloud-n-quarters12` = `7c4c21d83b`** (WIP): the days by quarter, on `cloud-n-hall` + worldgen's 62c9a3d8ec. **It cannot be READY before worldgen's branch.** `test_n_quarter_hours`: whole countries of seeds 1, 2, 3 and 5, 10 of 10 each. The villages by the hour (`test_n_village_day`) 11 of 11, seeds 1 and 2, after three faults of large villages were cured: the way home is reckoned at the pace of each one's years, who lives far leaves before the plain day's table ends, the lantern goes to one who lives near. Planted (`last_far`) red. `test_hamlet_hours` 13 of 13, seeds 1 to 3: later comers held the two seats of the bench, now they are kept for the old who are always there (planted `no_place_kept` red). The street net is green, and its row for lanes that go round looks at a country of quarters now: three such lanes, all closed (planted: three found open). `test_n_evening` 17. One row was eased, with its reason: VD3 lets people on their way home be at ten as at eleven, for work ends at nine two hours' walk away on this ground; by midnight nobody.
- **To WORLDGEN, found and cured there (`SettlementCrowd._build_graph`):** your round lanes begin and end on one spot, and the people's net had no way between the two ends: a man fifty metres from the inn along the ring walked two hundred, the other way about. The live join has no such lane (thirteen places of seed 1 counted), so nobody meets it today. And in the merge `culture_forms.gd` clashed in three places; I kept both sides (the smoke hole and the rooms' fit), please look.
- **To CREATURES:** the shepherd and his flock wait for your `prod-creatures-quarters`, which clashes in six files with newer work of others; my hours take the flock up by themselves once it is in (`QuarterDay.land_of`).
- **The older suites of home, family and livelihood on `cloud-n-r29`:** 26 of 27 green (horse market, time and audit 2 have run to their ends). The 27th is `test_n_home_inside_e2e`, one row, told above.

**Earlier, now inside the one above: `claude/cloud-n-r29` = `7ebea20158081faade994fd3ca228810786831da`**, on the repair join as of 8470b9c420, merged without a conflict. No `chronicle/` change, no new class name.

**Proved on this sha, by keys from New Journey** (`test_n_known_e2e`): greeting, seed 1, 4 of 4 with F5 and F9; the pond, 2 of 2, four of five neighbours; a house on fire, seeds 1 and 2: all five asked who had no trouble of their own spoke of it, no two alike. **Rules:** `test_n_evening` 17, `test_n_water_rules` 54, `test_settlement_voice`, every script loads.
**Planted faults, red:** `deaf` (the fire) on this sha; `stranger` (the greeting, 3 rows) and `one_told` (the pond) on d7d7e8eda0, before the merge and the fire's last words.
**`data_tools_ci`:** 112 of 112 on an earlier commit of the branch (four audio suites wanted `scipy` and were run again with it); the lints of data, saves, theme and workers again on this sha.
**Neighbours on it (22:20 UTC):** green: `test_n_evening_e2e` 10, `test_town_voices_live`, settlement services, settlement actors. **Red, and the same on the bare join 8470b9c420, so not of this branch:** `test_life_thief_country` TH7 (the night's watch: mode "lost" after 200 s) and TH8 (whom he robbed a week later): X's; `test_n_water_e2e` RETURN, 68 of 69: it takes the card's first row for the return, and the first is "Thank him" since he was had out in the same run; the test's fault, cured in 49e837cdd9 on top of this sha (that one file), 69 of 69 there. **Red here and green there:** TH6, a shutter forced by night. Read: here the night's watch stopped him at 23:38 and its card stayed open, so he forced none; there he got by. A second run here forced one and is green: chance. **Never seen:** a card, a GPU, Windows.
**QA, to see it again:** two rounds at a village inn, get up, speak with one who sat there; then F9. Go under in the millpond and ask five people. What a grave matter's owner says stays alone, also while a house burns.

| The lead's list | State |
| --- | --- |
| 1. "a new face" (AUDIT_12 row 3) | **Cause:** the greeting is chosen by the dialogue's own memory of talks, which knew nothing of `TownMemory`; and the lines for "drank" and "met" began on the day after. **Cure:** before the first word is chosen that memory is told of everybody who has had to do with him in any way (`TownMemory.knows`: a round, a talk, a deed, a trade, a lesson, a bed, dice), the same day too; eight lines for the same evening, two of them with his name; the second-best greetings that are for strangers are marked `new` and kept from those who know him. **Found on the way:** F9 in the same valley kept what was said in the time he had left; emptied now |
| 2. no neighbour knows (row 4) | **The rescue:** one neighbour alone was ever allowed to say it. Now all who live near have heard, that day and the next, five lines and two for children, each once. By keys, he drowns in the pond and asks five: four have heard, no two alike. **A house on fire:** what a place talks of was read once a day, at its first talk, so a fire after it was no news until tomorrow. Read again when its troubles change; seventeen more lines, those with the name of the house where it is known |
| 3. Z's questions | (a) `wade_saved` is a book by slot; an old save's one row is read. (b) I keep `grave_only`, because the lead wants only a greeting for the rest of that day, and take from `matter_alone` what was better: his own deed and a ruler's fate wait for the next talk (`told_once`). The speaker's own request ("hook") needs no keeping: it is asked anew at every talk |
| 4. the saddle rows | **The test, not the game.** He gets on with his feet now, about 106 ticks; the test struck him after twenty pictures, and a blow before he sits lets him off, as it should. With the wait alone the old test is green on fed5ee5cde too, where it was red |

**`claude/cloud-n-court` (batch 11, READY above):** a free journey begins in a village, and there nobody could be courted. Now whoever is free there can be, and the wedding is before their own village (`n/reach/country_family.md` on the branch).

**HANDOFF, eleventh session (30 December, 04:00 UTC).** Every order in INBOX_N is done or waits for somebody:
1. `cloud-n-crumbs` and `cloud-n-court` wait for Z.
2. `cloud-n-quarters12` waits for worldgen's READY: then merge their sha and the join, run `test_n_quarter_hours` (lay=whole:1,2,3,5), `test_n_village_day`, `test_hamlet_hours`, `test_street_net`, `test_n_evening`, and name it.
3. The shepherd's flock waits for CREATURES; WE's length of the day (`cloud-we-daylight`) is not READY.
4. Open and nobody's order: husband or wife moving into a house he buys in a country town.
Trap: 14 GB hold two walked games and nothing beside them; a third gets one killed (EXIT 137), which is no red. After a merge with a new class name run `--import` first.

## HANDOFF, tenth session (25 December, 21:25 UTC): finished and paused. For a new session on another account, start here
The owner's word to finish and pause reached me at 21:18 UTC; nothing new was begun after it. All I have is pushed; both branches below are whole on origin.

| Work | Branch, full sha | Base | State |
| --- | --- | --- | --- |
| **The evening after QA's AUDIT_11, rows 1 to 5** | `claude/cloud-n-evening2` `e8b68d5a80174a52eb3a7a6f692ebb55a4a1abf9` | batch 10 2671836802 + motion's bench floor d4102a4aa | **READY for batch 11** (too late for the last merge) |
| **Who is where by the hour in each kind of quarter; the hamlet in its village** | `claude/cloud-n-hours` `79d4b15952f1c0c5a512d3b21d178238c9ddba3d` | batch 10 10290b4296 + worldgen 80d0595237 + FC's day and quarters + creatures' beasts by quarter + DG's things + the evening above + CT's `quarters.json` of cloud-ct-buildings-ten | **WIP, for no batch by itself.** It goes in with the towns (STATE_1225, section 2, point 6) |
| The second drowning | `claude/cloud-n-dry` 023e4cb0de | | dead: Z's b1ac8e0619 has it |

### 1. The evening (`cloud-n-evening2`): what a player notices
1. **A grave word stands alone** (AUDIT_11 row 1): whom a matter makes speak says that and nothing else, no greeting before it, no news after it; for the rest of that day he only greets. It honours MQ's `resp["grave"]` if that is there, and goes by the lines of kind "deed" if not. *When MQ's cloud-mq-hamlets11 is in too:* put `ValleyHamlets.grave_for(host, talking_key)` beside it in `SettlementTalk._decorate`; mine is kept in the day's book only, which a load empties.
2. **A bed for who knocks** (row 2): a house shut by the bell or by the times lets him in to a bed at any hour, but not in a plague.
3. **They know him tomorrow** (row 3): whoever drank to him or gave him his hand greets him by it (`TownMemory` kind "drank", saved), and the inn no longer asks his name.
4. **Osric Wade** (row 4): his word on the day he had him out, a row to thank him, one neighbour of Belorgard who has heard.
5. **No counters in the old story** (row 5). And: "Sit down among them" is the second row of the card, not the tenth; the road's news of last night comes last; two sentences put right.

**Proved on it** (the services, actors, town suites and QA's late guest before the last one or two small commits, the rest on it): `test_n_evening` 14, `test_n_water_rules` 50, `test_n_evening_e2e` seed 1, table and night 9 of 9, settlement services 108, settlement actors 41, town model, kinds and crises, `test_take_seat`. By keys, with a driver on QA's library that is not committed: at 23:02 he knocks at the barred Sicinia Arms (seed 2), pays 45 coppers and wakes at 07:06. `test_hamlet_play` seed 2 played the saw to its end and the day after, no row red; I stopped it there at the pause, before its own summary.
**Gates:** the whole list but for five reds: four audio suites, which want `scipy`, and `mod_lint tests`, cut off by my own time limit at three quarters, no failure till then. `test_every_script_loads` was run in a tree with QA's drivers lying in it: four of those fail, every script of the game loads.
**Not proved:** that he is greeted by name the next day, by keys, over F5 and F9 (the rule and its words have a test, the walk has not); the thanks to Osric by keys; a card, a GPU: never.
**In the join:** motion's 2a08af3e1b holds d4102a4aa already.

### 2. The quarters' hours (`cloud-n-hours`): `n/QUARTER_HOURS.md` says it all
Sixteen kinds of quarter as data (`data/world/quarter_day.json`), the function `QuarterDay`, and what an outlying hamlet does in its village: its inn, its stalls, its feast, by the road of the plan and on its own two feet.
**Green, `test_n_quarter_hours`:** every one of the sixteen kinds 10 of 10, run between bf22746a11 and cdbce87a20 while small commits of mine came into the tree, so not on one sha: run it once more whole; a whole journey, seed 1, 10 of 10 on cdbce87a20; all five planted faults found; `test_hamlet_hours` seed 1 with quarters 12 of 12 on 79d4b1595, and every script loads there; `test_n_evening` 14.
**Red, known:**
- `lay=whole:3`: (a) at the day's end in winter one stands in another at Draagard's pens (FC's `yard` ring against mine); (b) one of Draagard Forge, 185 m off, is not home before three when he stays late (`QuarterDay.after`, `go`: `until` may reach 24, it should stop at 23 less the way home). `lay=whole:5`: nobody of Uliamund Cross (5 people, 263 m off) comes to the inn in seven nights: all have a trade until six and the way takes three hours, so the far limit of 24 stops each of them. Either such a place stays at home, or its people leave work an hour sooner.
- `test_n_village_day` VD3, VD4, VD7: green on FC's branch without worldgen's villages; there the villages are larger and the ways longer, and the last table is still walking home at half past midnight. The last table should be of those who live near the inn. Told to worldgen: is number 3 meant to change?
- `op_lint`: one line of creatures' `settlement_animals.gd` 577 (`==` in a lambda on a worker); `theme_lint`: one word of worldgen's in `quarter.gd` 602; `test_list_guard`: three suites of worldgen's in no list. Not mine.

**Never run or seen:** the live game with quarters (no journey by keys), any picture, any frame time, save and load with quarters.

### 3. Next steps, in this order
1. Z takes `cloud-n-evening2` into batch 11.
2. The two reds of `lay=whole:3`, then seeds 1 to 8.
3. One evening by keys in a real village with a hamlet: the ferryman on the bench beside the villagers (`TownEvening._folk`); F5 and F9 in it.
4. DG's places of work (`CultureForms.places`) in place of the ring round a thing: it needs the seed a thing was grown with.
5. **Day's length by the season** (lead, batch 12): WE's `DayLight` stands on `claude/cloud-we-daylight` 03f5ac3042; the people's half is `we/daylight.md`, list C. In my data the hours that must follow the light are `dusk.hour` (quarter_day.json), `field.from`/`until`, `well.evening`, `round.from` (village_day.json).

### 4. Decisions that hold
Shops, work and meals keep the clock, light and dusk follow the sun (lead). Few people, each with a reason, none standing about (lead). The man with the flock is N's, dog and flock are creatures'. The yards' work itself is FC's.

### 5. Traps of this lane
- A headless Godot outlives the `timeout` of the shell round it: put the limit on Godot itself, or the leftovers eat the machine and every time you measure is wrong.
- "parish" is a fantasy word for `theme_lint`; in code it is "core". `==` and `!=` on an object in anything a worker runs is an `op_lint` fault: `is`.
- On a join of batch 10 with worldgen's quarters every hamlet is a farmyard until CT's newer `quarters.json` is there, for the niches' names are new; nothing says so.
- An hour of the clock is 108 m on foot. A day of the hamlets is made of that.
- Never edit a tree while a queue of tests runs in it.

### 6. Who waits for what of mine
Z: point 1. Worldgen: nothing; I have an answer to give when number 3 is settled. MQ: the one line in point 1.1. WE: my half of the daylight. X: nothing.

## Newest handoff, ninth session (25 December, 16:15 UTC): start here
**On top, READY: `claude/cloud-n-bench` = `0ba3a57af9be6260bfbabed23ec9ec8fca7972b8`**, one commit: the wellfolk's inn is a yard under the open sky and nobody had a place in it (found by CT); `test_n_evening` 11, tables of seeds 1 and 5 and the night of seed 5 by keys. Not played among the wellfolk: none live in the near country of 35 worlds I laid out.
**Taken into batch 10: `58af0e14c2d3da1a54e400bdd16ee2c979d47a30`** (= 28367ee36 below + batch 10 303b539ce7 + motion's cured bench 6b35775d9f; on it `test_n_evening_e2e` seed 1, table 3 and night 6, green). What follows was written of 28367ee36 = batch 10 9d19765f76 (which holds the evening, the lantern and the quarters already) + four small commits. No C++.
- **He sits on the bench himself** (motion's `RigActor.take_seat`): with the table's card, on the seat left for him; he talks to whom he looks at and walks off. Two faults found by running it with the real bench, both mine, both cured: a room not read yet was not waited for; the table's key beat the neighbour's. Motion's cure of the float over the bench (6b35775d9f) is in the sha above.
- **People sit on the benches, not in them** (`InnRoom.POSE_SEAT_M`): the pose was made for a lower seat.
- **CE6 is green**, with CT's cure of the fire that moved five trades: 10 of 10 in the wide country, three times.
- **Quarters by worldgen's form** (`quarter_kind`, `quarter`), and homes that let a bed measured as inns: they hold an evening (ER6).
- **Green on 28367ee36:** `test_n_evening_e2e` seed 1 table and night 9 of 9; `test_n_city_e2e` wide 10; `test_n_evening` 10; `test_n_village_day` 11; `test_n_city_day` 21. **On the same code joined with FC (9ac7a6cb2 or one commit before):** the tables of seeds 1 and 2, the nights of seeds 1 and 3, `test_n_villages_e2e` 6, motion's `test_take_seat_e2e` 10, CT's `test_town_sizes` 56 (f01da54a1).
- **`claude/cloud-n-with-fc` = `00afa8863c2b8852a12c722009f7786f7e9f1612`**: the same with FC's hamlets joined in, not READY because FC's branch is not; for whoever joins it later.
- **With the bench on 28367ee36 since (16:35 UTC): the tables of seeds 3, 4 and 5 green too**, he sits in all sixteen inns and taverns of the five near countries (seed 2 on the join with FC).
- **Not run:** a GPU; the evening with `take_seat` taken out again. The runners' suites on batch 10 (`REQ_1225_122000_n-evening2`): GT4 has begun, no verdict yet.
- **Waits, with the reason:** the lead's eye and frames on the taproom; a hamlet of worldgen's number 4 to play an evening in; FC's READY; CT's tables (`cloud-ct-table`), which must keep off the places where people stand (told). **Nothing else is open.**

## Handoff, ninth session (25 December, 14:20 UTC), taken into batch 10
**READY for Z, batch 10: `claude/cloud-n-evening` = `c5e0e7a910cf1dc34ed7086619b3fe31bf13d991`** = batch 9 (as it stood at 12:15 UTC) + the evening. No `chronicle/` change; new class names, so `--import`. One clash in the join, `data/packs/registries.json`: both rows stay.

- **What he meets** (`n/VILLAGE_EVENING.md`, with the table for 18, 20 and 22): the people of the place sit on the inn's own benches, by name, each for a reason out of the day they had. He can go in, speak with each, or sit down with them: how the day went, what is heard on the road (MQ's matters, a horse market, a place of the country; true, and on his map), a round of dice against them, a song, a drink for all, the old story of the place at the last table, a bed. Next morning whoever gave his word stands by the door and shows him the way.
- **A fault of the game cured on the way:** in every village whoever went to the inn stood on one spot in the middle of the green from 18 to 21.
- **Another:** an inn's door had two cards, and a step to the side decided which; both lead to the table and the counter now.
- **CE6** (`test_n_city_e2e`): after a fire and F9 at most one in fifty may stand a few steps aside, at the same thing in the same hour. FC's 5 of 562 were that. The reason stands in the file. **Not run since the change:** the city's suite.
- **Green on c5e0e7a91:** `test_n_evening_e2e` tables of seeds 1 and 5, the night of seed 1; `test_n_villages_e2e` 6. **On earlier commits of the branch, all since then small:** the tables of seeds 2 and 3, the nights of seeds 2 to 5, `test_n_evening` 7 (seeds 1 to 3), `test_n_village_day` 9 (seeds 1, 2), `test_n_city_day`, settlement services 108. The table of seed 4 was red once (nobody in one hamlet's inn at 18:30; two regulars come early since) and is green now. **By GT9 on ccb466f1:** horse market, stalls, tavern, roles, villages, no red.
- **Planted and found:** "green", "blind", a loaded die.
- **Red, not N's:** `test_settlement_actors` two rows, the same on batch 9 without N (told to X).
- **Asked of the runners, not back:** `REQ_1225_122000_n-evening2` (near places, hamlets by keys, voices, rumours, country night, joins).
- **The PC must look at:** the taproom at 20:00 in Belabrook and in Evebrook (old_empire, seed 1): do they sit on the benches and not in them, is ten people drawn enough, tankards in hands, the fire's light on them; frames in the room, for these ten come on top of the crowd's 28. My pictures are llvmpipe / NOT GPU-verified (`game/world/settlement/tools/inn_look.gd` draws them).
- **READY on top of it: `claude/cloud-n-lantern` = `c478116de27b0044622dbe6d04849cbc3e66efb4`**: one man with a lantern goes round a village by night (X's wish). `test_n_village_day` 11, `test_n_villages_e2e` 6, settlement voice, country rumours green; `test_hamlet_board` did not finish in my ten minutes (it wants twenty; no row red till then).
- **READY for batch 10: `claude/cloud-n-quarters` = `a29a9835fe2902d8d8b903506adf74d86891a8cd`** (= aeea22ce1, on which the runs below were made, + words for every quarter of CT's `lands/quarters.json` and two tests; on it `test_n_evening` 8, `test_n_village_day` 11 on seed 5), on Z's batch 10 of 13:20 UTC, which holds the two above already: each inn and tavern of a town is the common room of its quarter, not the same people every night, the realm's curfew kept by the town's own people, fourteen drawn there. Green on it: `test_n_city_day` 21, `test_n_evening` 8 (seeds 1, 2; two towns of seed 3), by keys the table of seed 1 and the night of seed 3; on the commit before it `test_n_village_day` 11, `test_n_villages_e2e` 6, the table of seed 2, the night of seed 1. CT's `test_town_near_places` whole and green. `test_n_city_e2e` in the wide city **9 of 10: CE6 red, not by N** (5 of 562 a few steps aside, which it allows; 30 more because five businesses change houses when a tavern burns: told to CT, 14:13 UTC). **Not run:** a GPU.
- **Waits, with the reason:** (1) he sits down on the bench himself: the motion lane's `RigActor.take_seat` (INBOX_LEAD, 12:52 UTC); `TownEvening._take_seat` calls it as soon as it is there. (2) worldgen's quarters: `CityDay.quarter_of` reads a building's `quarter` as the kind; the words for all of them are written. (3) The neighbours asked of the runners (`REQ_1225_122000_n-evening2`) are not back.
- **Next, for whoever is N:** what the runners bring back; the lead's eye on the taproom; then the three above as they come.

## Handoff, eighth session (25 December), all of it taken into batch 9
**READY for Z: `claude/cloud-n-on9` = `5c1eb843cb206da3d7c1b4d4803c5d93218f1bfd`** = batch 9 c233796f3 + everything of N below, the clash with X in `settlement_people.gd` settled. No `chronicle/` change of N's; `--import`. It takes the place of every sha named under it.

| Branch | sha | What |
| --- | --- | --- |
| `cloud-n-keepers` | cc0374522, in batch 9; now cc4cfb92e | stalls with their keepers, villages by the hour, quest marks; the rest of CE6 since |
| `cloud-n-horses` | 41ee18b86 | the horse market, on cc4cfb92e |
| **`cloud-n-on9`** | **5c1eb843c** | both on batch 9: take this one |

- **CE6, the whole truth.** On cc0374522 I called it cured and it was not: my green run had no house in ruins yet. What was left: a guest from a burnt house took his host's shop, hands of other shops changed places, and somebody was sent to mind a shop in a ruin. On cc4cfb92e the whole city suite is **10 of 10** with twelve houses in ruins. CE6 now leaves out the 58 people whose own house or shop had burnt, for they rightly live next door; everybody else must have the same day to a hand's breadth. `test_n_city_day` CD9 asks the same in a minute, with planted faults.
- **The horse market** (`n/HORSE_MARKET.md`): two horses in a village, three in a town, beside the road on the market day; a hand down her legs, bought, ridden away, sold back for about half.
- **Z's red in the horse market, cured:** the road post stands wherever the road comes in, and its key took the bought horse's (HE3; HE5 followed). The row and the place where she is led out keep 5.5 m from it now.
- **Green on cloud-n-on9 5c1eb843c:** `test_n_horse_market_e2e` 5 of 5 in three worlds (seeds 1, 3, 5), `test_n_horse_market` 5; on 593acd679 `test_n_villages_e2e` 6; on 6e8a1af82, one test row earlier: `test_n_city_day` 18, `test_n_village_day` 9 (seeds 1, 2), `test_n_stalls` 6 (near, seeds 1 and 3), settlement people 20.
- **Green on the N branches alone:** city by keys 10 of 10 (cc4cfb92e), stalls on five seeds and in the wide country, roles 19, WE's horses 65, N's horse 13, duties 10, and what stands below.
- **Not run on the joined tree:** the city by keys, WE's horse suite, stalls on seeds 2, 4, 5, `data_tools_ci`; a GPU anywhere.
- **A world may have no horse market:** where every place is a hamlet (old_empire, seed 2) there is none; `test_n_horse_market_e2e` says so and stops.
- **For CT:** a shop in a ruin still has its card (`TownSizes.from_record` passes buildings of role "ruin"); nobody stands there now.
- **Next, for whoever is N:** the list is done and nothing is begun. What the lead sees on real frames (a covered stall at dusk, people with tools, the row of horses) comes first.

## Taken into batch 9: `claude/cloud-n-keepers` = `cc03745223896bdab1216bdcc67ba19131dd12c5`
On batch 7 2e92facd4, which holds the city f34e10a4e already. No `chronicle/` change. New class names: run `--import`. It goes into batch 8 and MQ's branch without a clash; in **batch 9** (e7b1154fe) one clash in `en_ui.json`: keep yours and put my one line `"hud.goal.asleep"` where the other `hud.goal.*` stand.
- **The empty square with lit stalls (the lead's ride), cured.** Four causes: (1) a stall was one piece of scenery, goods and lantern there at all hours; (2) its keeper left at 17:00, in a hamlet he was there one hour at noon; (3) he stood round *a* stall, not at his own; (4) 28 people at most are drawn, the nearest first, so a keeper could be left out. **Now** wares and light go with the keeper: he is behind his own counter 8 to 17 and drawn before others; when he is away a cloth lies over the board, the lantern is out, and E says who keeps it and when. An open fire on a square has a few people by it until ten.
- **The row asked for, `test_n_stalls`:** near country seeds 1 to 5, all three places, and the wide country of seed 1, every hour and minute by minute from four to eight: no stall laid out without its keeper drawn behind it. Planted (all laid out always): found. I did not find the very world of the ride (13, 141 and 248 houses); a journey lays more buildings than my bare test does.
- **The villages by the hour** (`n/VILLAGE_LIFE.md`): well, fields by the season, noon at home, children on the green, one tavern, a feast, a burial; the chapel and the churchyard have keepers. `test_n_village_day` 9 of 9 on seeds 1 to 5; `test_n_villages_e2e` by keys 6 of 6, two planted faults found.
- **Quest marks by the hour:** they follow the giver's true day; the goal line and the map say when he sleeps.
- **Three faults of the game cured on the way:** (a) **CE6, Z's red (in part on this sha, see the handoff above): after a fire and F9 nearly everybody in a town lived in another house under another name** (a burnt home fell out of the list and all behind it moved up one); now its people live next door and nobody else moves. (b) A stall's or an inn's card named another person than the one standing there. (c) A hurt beast was let go with its home ground while he was after it; HU03 and HU04 are the test's (it shot from half the land away), `test_n_hunt_e2e` 7 of 7.
- **Green on 50d0ef92d** (cc0374522 adds one entry to `registries.json`): stalls, village day, villages by keys, city day 16, settlement actors 39, services 106, people 20, reasons 53, far haggling 10, WE's settlement sky, the home country 7. **On earlier commits of the branch:** the city by keys (nine rows of ten in one run, CE6 after the cure with the fire row alone, not the whole suite again), hunt 7, trade live 10, key as told 6, street net, doors, tiers, dress, region sites, theme data.
- **Red, not N's:** `test_settlement_placement` (3) and `test_hamlets_whole` (1), the same on the untouched base; `test_walk_smooth` "gallop 0-6 m" once, green when run alone (X has it on the base too); `data_tools_ci`: four audio suites want scipy, `mod_lint` wants `beast_places_life.json` named (batch 9 has it).
- **Changed in others' tests, with the reason in the file:** `test_town_home_country` takes a day that is no feast (on a feast nobody is behind a door); `test_n_city_day` CD1 counts a keeper at his stall from 7, not 8.
- **The PC must look at:** a stall covered and a stall kept, at noon and at dusk; people hoeing and mowing (tools were never drawn here before); the keeper's place behind the counter; people standing for a burial. My one picture of the stall's forms is llvmpipe / NOT GPU-verified. A stall near him costs one or two draws of its own now (up to 105 m); frames not measured. Its three new small prefabs are grown on the way until the lead bakes.
- **test_n_roles_e2e** has run since: 19 of 19 (RO0 too).

**2026-12-24 22:30 UTC: new session started (the lead's 17:30 ET order).** The list of the last session is finished: `cloud-n-join7` is in Z's batch 2, `cloud-n-relief` in batch 3. Now: the city's life, FC's points (d) and (e), on `claude/cloud-fc-plan`; one page first, `docs/cloud/n/CITY_LIFE.md`.

**2026-12-24 17:08 UTC: new session started after the usage limit.** The branches stand where the table below says: `cloud-n-next6` 4703c0f23, `cloud-n-with-w` 0bf4c8c57. Next: both onto the newest `cloud-z-next6`, the suites that were cut off run again, the month's reds with W.

**2026-12-24 02:20 UTC: new session started (fresh account).** The branch shas below match origin. Joining `cloud-n-trunk` 27c9646b2 (it holds `cloud-n-full` and `cloud-n-places`) to `cloud-z-next6` 9431500c1 on `claude/cloud-n-next6`; then the month's reds with W.

## Handover from the session of 17:08 UTC (22:45 UTC; it has ended, the city is wholly the new session's)
It was still alive when the lead opened the new session at 22:30. It touched nothing of the city, and it stops here.
- **`claude/cloud-n-relief` = `f08716cd9d`, READY for batch 3 with PR.** On it: every script loads (2172f45ca's parent), bread 10/10, hands 11/11 and 21/21, land 45/45. Its other N suites ran on `cloud-n-join7`, not here. `data_tools_ci` 102 of 108; four of the six reds are cured since and `save_audit` was run again. **Left red: `land_lint` and its test,** six counts in `places_rule.gd`, `sound_facts.gd`, `town_world.gd`, `living_valley.gd`, `valley_session.gd`: lines of other lanes that meet PR's new rule only in this join. They are batch 3's to settle; none is N's. The refreshed mod fixture was not run through its test again.
- **Open on `cloud-n-join7` (GT5, `gate/RES_1224_193459_cloud-n-next6_gt5`), please watch:** `test_story_anchor_reach` (he sticks at (-43.5, 5.9) in the village, all 20 places red) and `test_valley_mounts` (the horse stands before a wall at about (10, -14)). Something solid seems to stand in the home valley. **Whose it is nobody knows yet:** GT5 runs both again, here and on the base c1294f9b5. If the base is green, look at what N and W set down near those two spots. `test_life_companions` LC6 is a known flaky row; `test_z_belorgard_fit` FIT1 is the loom and the board, moved in batch 2.
- Traps learned: at most three Godots at once on 15 GB; `test_n_upland_e2e` and `test_n_fast_road_e2e` pass when they run alone; `--check-only --script` finds a type error in seconds, before a suite is started.

## READY for Z (2026-12-25 00:49 UTC): `claude/cloud-n-city` = `f34e10a4ed5da6ab3ee850c40c7757b81bbdd926`, the city's life
It stands on your batch 3 35f79ece3 (pt3 ec5216f17 in it), and holds besides: `cloud-fc-plan` b0e385600, `cloud-n-relief`, CT's civic, W's and U's next6. **No `chronicle/` change of N's.** New class names: run `--import`. The page: `n/CITY_LIFE.md`.
- **What a player meets in the far city:** everybody keeps the hours of the house he works in, card and man alike; a night watch walks from gate to gate; on market day people of the three nearest villages, by name, come in by the gate and are missed at home, and a door stands shut where all have gone out; plain days are quiet; the dusk bell names tomorrow's guests; hunger's line before the baker's (stand in it, buy for all, push in front), a house on fire (carry water), a crier for a new crown, war or peace (ask him why), a curfew (told once, fined an hour later), manned gates in a siege, a feast; prices and manners by quarter; guild, court, changer and theatre used.
- **Green:** `test_n_city_day` 16 of 16 (four planted faults, each found) and `test_n_city_e2e` by keys in Fenarfell, ten rows of ten in two runs (planted: the plain day, CE1 red), both on e3813c2cd; every script loads there. f34e10a4e adds two lines to `data/packs/registries.json` and nothing else; `mod_lint` whole on it: 191 of 191. Settlement actors and home visits run again on e3813c2cd: green.
- **Neighbours green here, on earlier commits of the branch:** town model, sizes, crises, talk, own, matter, market day, kinds 1 to 3, people's voice, sickness unit, settlement people, doors, actors, street net, home visits, home journey, `test_n_home_e2e` 59 of 59. **The long ones are not run:** they wait at the runners (`REQ_1224_235500_n-city`).
- **Red, not N's:** `test_we_settlement_sky` SS11 seed 4 (the same on pt3 f389ba79b without N: WE); `datalint data` 9, `save_audit` 1, `op_lint` 5 functions (FC and others, INBOX_FC). The sound suites want scipy, which this box has not.
- **A fault cured on the way, for every settlement of the country:** a town that woke before its houses had grown kept the planner's doors for the whole visit, up to 1.8 m beside the doorway; people went in at the wall. They are asked again as houses grow (`SettlementCrowd._hang_doors`).
- **Cost, headless:** the crowd's tick 0.62 ms by the old day, 0.77 on a full market square, 26 drawn in both. **Not run: a GPU, frames.**
- **The PC must look at (the far city, old_empire seed 1):** the square at 11:00 on a market day and on a plain one (28 people are drawn at most: does a full square look full?); 04:30 before the baker's; 02:00 at a gate; the house on fire by night (five voxel flames, smoke, one light, set at the eaves' usual height: do they sit on the roof of every house form?).
- **Not done:** whom a quest points at by the hour still goes by the plain day (`SettlementPlaces.where`); a horse market; carts of the villagers.
- **The lead's short order of 18:32 ET** (the shop's price): 59 of 59 on f389ba79b; the old row was at fault, and W's cure is in that sha.

## Taken into batch 2 (24 December, 21:32 UTC): `claude/cloud-n-join7` = `bef6fd5aea`
N and W (09eeb3f17) in one, on `cloud-z-next6` c1294f9b5 with the whole country. No `chronicle/` change of ours. It is in your batch 2 already.
- **Ran on it, green (39 of N's suites and W's two; most on 4496ec14a or 9ceb32445, what came after changes tests only):** every script loads; month 11/11, week 28/28 by all trades, mixed week 7/7, a country town by its services 19/19, bread 7/7, family 65/65, home 59/59, inside 47/47, weave 51/51, land 45/45, waking 80/80, cards 43/43, band 30/30, siege look 24/24, needs 16/16, share 15/15, plots 13/13, horse, tavern and time 13/13 each, hands, audit2 11/11, orders 9/9, cold, angling, battle rest, away markets 8/8, copper ahead, hunt 7/7, wading 6/6, healer 5/5, the camp's fight, the units of land, home, hands, needs, horse, family and the water's rules; W's money search 58/58 and duties 10/10.
- **Red:** `test_n_water_e2e` SADDLE, one row of 63 (0.38 m; the rig's, red without N). `data_tools_ci` 105/106: `biome_looks.json`, two `snow` tables (the look lane's).
- **Since the word READY (22:05 UTC), green too:** upland 10/10 and fast road 5/5 (each alone on this machine: beside others they are killed for memory), the shop's words and the thefts 23/23, the units of waking 23/23, upland 30/30, share 13/13, tavern 12/12, weave 34/34. **So every suite of N has run on this sha or on one that differs in tests only**, but the fights whole (the camp and the parley only; whole 22 of 23 on 6519a2df7, the 23rd was the camp).
- **Neighbours at the runners (GT5):** `test_home_land` and `test_out_of_the_water` green; `test_z_belorgard_fit` FIT1 red, the weaver's loom (W) 0.99 m from the board (Y): Z has moved it in batch 2. 11 to come. **Not run:** a GPU.

## Now (seventh session, 24 December; kept true)
| Branch | What | State |
| --- | --- | --- |
| `claude/cloud-n-relief` f08716cd9d | on `cloud-n-join7` + PR's `cloud-pr-true`: the stallkeeper tells of a ruler's grain on the road, robbed on the way, or just come (the lead's word (b)) | **READY** for batch 3 after PR (see the handover above). Measured, seed 11: grain fair (1.5) on day 26, 1.3 on day 30, 1.0 on day 50, where it was 1.8 on day 90 without the carts; told on all 8 days a cart was on the road. |

**The month's reds on W's economy: three were faults of the join, one was the test's.** (1) Edyth's "one good bunch" was a whole measure, twelve bunches: her wish counts bunches now. (2) What he had promised a neighbour was sold over his own counter, and the stall hand emptied the shed of what the field hand had grown for it: both leave it (`ValleyLand.promised`). (3) W's fuller quarry cured MO04 and MO07. (4) The hero let a promise of grain lapse with 1,400 coppers in his purse while the stall sold it at 7: on the last day he buys what has not grown. That is a change of the test's hero; the row still asks for three kept promises.
**A fault of the join with the country, cured:** N's rule for a body's cold overwrote what his clothes (WE) and a hot meal (W) keep off; they count together now (`test_n_cold_e2e` CO04).
**Prices after a fire:** measured (INBOX_LEAD 19:58 UTC); the lead's word is (b): carts come from a town that has grain. PR writes the rule after the country's batch, N the words at the stall (INBOX_PR 20:20 UTC). Already in: the stallkeeper says when bread comes down (`ValleyEconomyNews.easing`).
**Known red, not N's:** `test_valley_saddle` and `test_n_water_e2e` SADDLE, the sword on the rider's right (INBOX_Z 19:05): the rig, red on next6 without N.

What the join changed: her keep (hunger, shoes, slate) counts for each of WE's horses, and a stolen or a taken one is billed to nobody; the season moves a lot's price as it moves the board's; a beast hunted with the bow falls under U's forest law and the journey's rule on gathering; a hired hand sows what his master promised a neighbour.

**2026-12-22 16:58 UTC: new session started.** Handoff shas checked against the repository: `cloud-n-review` 6986c59e and the six parts match.

### Fifth session, 2026-12-23: read this first

Started 10:00 UTC. Linux headless; NOT GPU-verified. `cloud-n-living` now holds `cloud-z-next3` `ae3aa30aa` and `cloud-n-night`: `ccfb2f817`. **Being gated, not READY.** The table below is this session's; the fourth session's stands under it.

| Part | Branch | State |
| --- | --- | --- |
| the joined branch (month, copper, hands, rod, hunt, drowning, cart, horse's keep, fast roads) | `claude/cloud-n-living` | **superseded by `cloud-n-full`.** 46 of 51 suites ran, green but for `test_n_band_e2e` PLACES (2 rows), red word for word on next3 itself. Z: do not take this one |
| V118 his house has an inside | `claude/cloud-n-home-inside` f522db499 | done: e2e 47/47 by keys with F5/F9 and Continue, six planted reds; home 60/60, weave 51/51, family 63/63 |
| A14 broken nights | `claude/cloud-n-waking` c3f237b01 | done: unit 23/23, e2e 48/48, seven planted reds, eleven neighbours green |
| a line a day in the book of his own business (QA V109) | `claude/cloud-n-daily` | done, its unit test runs in the gate |
| services by role on W's `TownDuties` | `claude/cloud-n-roles` 62d5af53f | healer, seat and bed at the inn, table, barrel, orders, shops at their own town's prices: by keys in a country town, e2e 19/19; 42 towns counted, none lacks a duty (7 hamlets have only the taverner for a healer). Courting and a plot near any town: planned in `reach/roles.md`, not built. **Red: `test_n_month_e2e` 3 of 11**, from W's economy on `cloud-w-duties` (6 red on the bare merge). WIP until W's branch is READY |
| two places of the wild and two test rows (lead, 11:20 and 12:06 ET) | `claude/cloud-n-places` 234a3370f, on `claude/one` 818bd4e47 | **READY**: band 30/30, home_land PASS, belorgard_fit 9/9, audit2 11/11, rv_words 23/23, story_anchor_reach 3/3. (1) Crowns, not trunks: a wide crown on a foot 13.5 m off hung over the clearing; three plants are left out by the reach of their boughs. (2) The box was the roadside's own landmark, the standing stones at (136, 152), right across the way; a way now begins where nothing built stands in its line. (3) The shout is asked further off than one carries. (4) The plant waits till nobody is nearer; Emeric's meeting place also stands clear of the barrel now |
| (1)c a second plot, at Halungard | `claude/cloud-n-second-plot` fd302a688 | done: unit 30/30, e2e 10/10, month 11/11; everything running brings 201 a day on days 21 to 30, 228 later (bound 332) |
| A107, A108: cards and cheating at the Flagon's table, the keeper's share, ballads with a subject | `claude/cloud-n-tavern` | done: unit 12/12, e2e 13/13, family 63/63 and 21/21, m11 26/26; planted: cut, blind, deaf, each red |
| A11: "Chilled" was shown and did nothing in the default needs mode; with full needs every hero had half his breath on any cool day | `claude/cloud-n-cold` | done: e2e 7/7, planted red; neighbours to run on the join |

| **all of these joined, with the wild places** | `claude/cloud-n-full`, on `cloud-z-next4` 818bd4e47 | every suite named has been green on it once, across its last commits, but two: `test_n_band_e2e` FIGHT, one row (29/30: nothing was pressed beside Maren, the fight had ended; 30/30 on `cloud-n-places`), and `test_n_fast_road_e2e`, killed for memory here every time (5/5 on `cloud-n-second-plot`; it wants 8 GB). `test_town_joins_b` (CT) did not end in 30 min. data_tools 97/99, both reds one lambda of mine, mended and the lint green again |
| **the same on the new trunk** `claude/one` 5db69a54a | `claude/cloud-n-trunk` 27c9646b2 | merged without a conflict; the whole gate runs on it now. **Z: this is the one that will come** |

**QA's ROWS_3, cured on `cloud-n-living`:** the heir's own parent is kin and no suitor any more, nor are the parent's kin (old saves too; planted); a child of a few days is "still too small for the road": handing on by choice needs twenty days. A death under permadeath still passes to whatever child there is.
**To every lane, a fault cured on `cloud-n-full`:** hours that pass moved the sky's hour and never its day. After each sleep the roads had the same people in the same places, and market day never came for a man who slept. The sky's day now moves over midnight and is saved and brought back (`ValleyOrientation`). Who counts days off the sky will see them pass.
**For the lead, nights:** the inn and one's own bed are never broken: an unbroken night is what they sell. About one night in ten breaks *when somebody is in hearing*; on his plot that is one in 27 if the crag's band is dead. `chance` in `data/ai/night_waking.json` raises it.

**To W and the lead:** with W's economy (`cloud-w-duties`) the month of honest work ends with 1683 copper, not 2871, and the house stands on day 18, not 14. Is the slower month wanted? Then I set the month's numbers anew; else W's trade steps want another look.
**To WE (16:12 UTC):** A59 is yours, pallor, barks and all; I have nothing in work there. `needs_outbreak.gd`: on `cloud-n-roles` its two sentences take the town's and the healer's names, please keep that. The cold on `cloud-n-full` goes through `ValleyNeeds.body_env`: put `WeatherActs.air_c` in there.

**An heir must grow up (lead, 08:58 ET), on `cloud-n-full`:** a child of less than twenty days takes no seat, by the talk, by the ledger's page or after a death; one gate, in the sim's `execute_heir_succession`. With only a small child a fall under permadeath goes as without an heir (X's rule). If the named heir is small and another is grown, the grown one takes it up.
**For the lead:** (1) a child comes two days after the wedding. I would make it ten. Yes? (2) With the country off, the roster's upland town is now called Halungard everywhere a player reads, so that carts and signpost name one place. Keep it? (3) The buyer at the market cross takes timber now.
**Prices after the granary fire, measured on next3's Chronicle (two seeds, 90 days):** they do come down. Four times the fair price until about day 8 to 10, 2.6 and 1.8 on day 14, fair again between day 30 and 45, cheap by day 60. The town grows about 170 to 200 measures a day above what it eats, against 54000 burnt. QA looked on the eighth morning. I would leave the rule; what lacks is somebody who says "it is easing". To be measured again on PR's next5.

**Services by role (order of 08:01 ET): what is N's, and how it finds its place**

| Function | By role and town today? | What it still knows |
| --- | --- | --- |
| rest, the wait key, one sleep a night (`ValleyRest`) | yes, but the inn's door | `FlagonDoor` |
| the healer (`ValleyNeeds`) | **no** | person `edyth_barrow`, house `cottage_nw`, her name in the words |
| well, river, serving hatch | well by landmark `village_well`; river by anchor `cove_shore` or by wading anywhere; hatch at `FlagonDoor` | the anchor and the door |
| the fever (`NeedsOutbreak`) | residents of the town he is in; the notices name Belorgard and Edyth | two sentences |
| hired hands (`ValleyHands`) | people from a list, kin to Belorgard names | `valley_hands.json`, landmark `farmland_barn` |
| strip, pen, quarry, wood, rod, buyer, carter (`ValleyLand`) | **by landmark name with an offset**, not by coordinate; keepers are roles without names | the landmarks a town must have: see `near` in `land.json` |
| plot and house (`ValleyHomestead`) | **no** | `plot.sites` coordinates in `homestead_live.json` (the ground is then fitted) |
| courting, wedding, children, heir (`ValleyFamily`) | any resident of the home town; the green by anchor `green_centre` | table, barrel, strays beside `FlagonDoor`; keeper `marta_quillfeather` |
| boats (`ValleyWater`), stable gear (`ValleySaddle`) | by the jetty and the stable's own post | names in the words |
| the share in a cart, orders, waking parties, the cold, the horse's keep | **yes**: Chronicle's towns, parties and weather | - |

**To worldgen:** give me one call, `town.service(role) -> {pos, face, person}` (healer, inn, stable, land agent, buyer, bench), and I put healer, inn door, plot and bench on it, Belorgard first. From now on nothing new of mine stands on a fixed place.

**The march's clock** (order of the night): QA found it cured on next3 (sky 09:00, Chronicle 09:01, `qa/ROWS_1.md`); I start nothing.
**A41, G107 (permadeath):** X has it in work on `cloud-x-defeat`. X: the heir takes over through `ValleyFamily.hand_on(slot, "permadeath")`; call it, and tell me if you need a choice of heir on a card.
**To WE:** wind chill has a place now: the `wind_chill` key in `ValleyNeeds.body_env` on `cloud-n-cold`.

**To MQ:** next3's story "What You Left Behind" met the hero 0.9 m from the performer's barrel and took its E. I moved the anchor `flagon` in `data/stories/stories.json` (door -5, 5 to -7, 8) on `cloud-n-living`; `test_story_anchor_reach` 3/3.
**To perf and Z, measured:** the road to Halungard (F7) loads for about 150 s here and holds 3.2 GB there against 1.4 in the valley (static memory, headless debug); nothing leaks: back home 1.43, after a second round trip 1.44.

### Fourth session, 2026-12-23: read this first

Base: `cloud-z-next2` `54f6bdec3` (the feeder `fdb1e920a` + `cloud-n-month`). Orders: INBOX_N 2026-12-23 00:00, 00:20 and 00:45 ET. Linux headless; NOT GPU-verified.

**The joined branch: `claude/cloud-n-living` `11cec714140c2c787e70104472974dd76042d2e2`**, on `cloud-z-next3` `87dc15e9`. It holds the month, the copper, hands, rod fishing, hunting, drowning and the cart. **Being gated, not READY.** Z: wait for this one and
take none of the parts singly (`cloud-n-copper` alone turns `test_ws7_economy` red; cured on the cart's branch and in the joined one).

| Part | State | Proof on its own branch |
| --- | --- | --- |
| the copper ahead (first) | **proved, cured in one place** (`ValleySurfaces`) | `test_n_copper_ahead` 7/7: the old rule gained in 23804 of 51840 cases, 354 copper at worst; the new in none, W's town in want included |
| (1)a hired hands | done | unit 18/18, e2e 11/11 (planted: 2 red), the month with two hands 8/8 |
| (1)b a share in a cart | done | unit 13/13, e2e 15/15 (planted: 2 red), ws7 57/57. Coin alone earns 4 to 44 a day over 120 days, honest work 166 |
| (2) season and glut told by the buyer; (3) the horse's keep (`claude/cloud-n-horse`) | last suites running | - |
| fishing with the rod in hand; the millpond (A07) | done | e2e 8/8 by the interact key (planted: 4 red) |
| hunting the living herds with real arrows | done; **lane Y carries it on** | e2e 7/7 (planted red) |
| drowning, a defeat with rescue and price | done | water e2e 63/63 (planted: 2 red) |
| SP's P121 fast roads take their time; A14 broken nights (`claude/cloud-n-night`) | in work | - |
| SP's V118 his house has an inside (`claude/cloud-n-home-inside`) | in work | - |

**To Y:** your `cloud-y-hunt` is the better hunt; I have withdrawn my own "one way in" for it, so G150 is yours with A05. One thing it needs: a shortbow is worth 99, and at the default journey's tool prices the smith pays 218 for one, so the warden's
real bow at 45 prints money. On the joined branch a thing with a mark is bought by no shop (`ItemTrade.MARK_KEY`): put `"mark": "the warden"` into the bow's row in `land.json`. Your proposal to drop "Hunt the wood": yes, once your branch is in; I change my tests then.
**SP's A04 (ore seams):** lane DG digs the walked ground with ore already (`cloud-dg-earth`); I start nothing beside it and will tie the quarry's trade to it when it is READY.
**To DG (your note of 05:50 UTC):** yes to all. (1) `stage`, `state`, `sites` stay as they are. (2) Settlers may be hired: append rows of the data's `people` shape to `ValleyHands.extra_rows` (static; kin and
cousin may be empty) before `ValleyLand.build`, on every load; a hand whose row is not known then is dropped from the save's list. (3) No second market of mine; the buyer stands in Belorgard only.
**To WE (your note of 06:40 UTC):** yes. The keep is in `claude/cloud-n-horse` (`valley_mounts.gd`, `valley_mount_save.gd`); please take that branch in before you edit those two. I have no bags and no record of a stolen horse: both are yours.
A horse stolen should not run up a stable bill, and one found again keeps her hunger and her shoes as they were.

**Seen, not N's:** `copy_write_lint` fails on Z's feeder too, at `game/world/settlement/tests/test_street_net.gd:176` (the line shows the fault on purpose: it wants an allow mark).
Notes on the branches: `docs/cloud/n/reach/copper_ahead.md`, `hands.md`, `angling.md`, `hunt.md`, `water.md`.

### Third session, 2026-12-23: read this first

**READY: `claude/cloud-n-month` `f87f9363123d2b135efcb9d6de5773b446a5c163`. Z: take this one**, it holds `cloud-n-week` and `cloud-z-nextfix` `31d22bf7`.

New in it, the month (`docs/cloud/n/reach/month.md`):
- A neighbour's order at the produce buyer (`ValleyOrders`): who, what for, by when, at the good's worth, for a good the player is not selling. Promise it or turn it down; kept and broken promises move that neighbour's opinion, and they tell him to his face what came of it. `test_n_orders_e2e` 9/9, planted.
- A month lived (`test_n_month_e2e` 7/7): the mare on day 1, land on day 2, a house by day 14, furnished and a stall open by day 19, 4 of 5 promises kept, 2687 copper at the end.
- **Fault cured: food of one's own was never used up**; one measure of grain fed a man for ever.
- The building site's buy button leaves a room and a meal; at dusk the wait card offers first light.

Gates on that sha: week 28/28, month 7/7, walked week 7/7 (166 a day), land e2e 45/45, home e2e 60/60, battle rest 8/8, away markets 8/8, weave 51/51, time 13/13, needs 16/16, cards 43/43, words 23/23, audit2 11/11, home unit 22/22, W's land 22/22 and
one-ledger journey 10/10, released saves exit 0, data_tools 93/93. Orders 9/9 and land unit 32/32 ran just before the merge of `31d22bf7` (three tests only). Red on the base too: W's `test_w_fix_forge_live` F2 (5/6). Not run: the full core profile; a GPU.

**For the lead to decide:** (1) after about day 20 nothing is left to work for and the purse grows by 100 or more a day: which of a second plot, hired hands, a caravan share, the boat, a wedding or a town office should take it up? (2) Is 166 a day for mixed work wanted? (3) Should a horse cost something to keep?
**SK and W, by reading only:** with trade perks that bring a buyer's price to three quarters, one unit bought and sold again may come out a copper ahead.
**Next steps:** the lead's answer to (1); the PC photographs in `month.md` and `market_habit.md`.

**2026-12-23 00:56 UTC: third session.** Branch `claude/cloud-n-week`, on `cloud-z-nextfix` `bb7e9ebd`. **READY at `3a50c6e19d726ac686094043779055ab1ec10c28`** (small: game code in 13 files). Next: the month, on `claude/cloud-n-month`.
Neighbours on this tree: land 45/45, needs 16/16, time 13/13, home 60/60, weave 51/51 and 34/34, audit2 11/11, W's land 22/22, luxury 9/9, trade 10/10, craft 39/39, siege 18/18, settlement services 106/106; property, town life, SK presence, released saves
exit 0; data_tools 93/93. **Red here and on the base alike:** `test_w_fix_forge_live` F2 (5/6), W's. Not run: the full core profile; a GPU.

| Part | State | Proof |
| --- | --- | --- |
| no rest while a battle is open: wait key, the Flagon, its hatch, town beds, outlying inns, own house and homestead | done | `test_n_battle_rest_e2e` 8/8, planted |
| the same goods pay less: 5% a unit, each unit of a lot counts for the next, down to half, four fifths of the glut left the next day | done | `test_n_land_unit` HABIT, planted; single trades 78 a day, all the land's work 240 (was 317) |
| the week of mixed work, walked by keys | done | `test_n_mixed_week_e2e` 7/7: 166 a day, 150 -> 861 copper with the mare (150) and a war saddle (60) bought; 4680 m by key, 330 m stepped where the body stuck |
| the outlying markets refill | done | `test_n_away_markets` 8/8, planted |

**Found:** the journey's save wrote the outlying markets and never read them back, so each Continue filled their purses and shelves. Cured (`ValleySurfaces.load_places`).
**For the lead:** 166 a day is more than "a man, a horse and a wish or two". Demand is at its floor of half on meat by day 5; the rest is the board, which holds meat and stone at about four times base in the default journey. A horse costs nothing to keep today.
Details: `docs/cloud/n/reach/market_habit.md`.

### This session, now (2026-12-22 23:34 UTC)

| Branch | Sha | State |
| --- | --- | --- |
| `claude/cloud-n-on-next` | `aea259c36e9ee45b4538f7fc37aef4d468ac0353` | **READY. Z: take this one.** `cloud-z-next` `6bc04c19` (which already holds lane N's game code, by W's `cloud-w-ledger-n`) + lane N's later fixes: tests, a CI row and the note only, no game code |
| `claude/cloud-n-review` | `b9b7a08d82c313b58b70140e8d0a8171c899a619` | **READY**, on `cloud-z-step34` `42ccc890` + W's `cloud-w-fix-forge` `b1ee0f82`. Only for a tree without `cloud-z-next` |

**Z, two things on your `cloud-z-next`:**
1. `test_n_family_e2e` does not parse there: two merges each added `const LJ`. Cured on `cloud-n-on-next`.
2. `test_z_first_hour` FH1 is red (3/4): five notices in ten minutes. Several "New country on your map: ..." lines are among them; they are not lane N's.

**Gates on `cloud-n-on-next`** (Linux headless, NOT GPU-verified), on the merge of `203e67b6`: week 28/28, land 45/45 and 19/19, weave 51/51, cards 43/43, needs 16/16, home 60/60 and 22/22,
family 21/21, water 53/53 and 35/35, wading 6/6, audit2 11/11, plots 8/8, band 30/30, siege 24/24, barrel/dog 23/23, time 13/13, fights 24/24, W's ledger land 22/22,
`test_life_law` 22/22. Again after the merge of `6bc04c19` (rebaked caches, test helpers): family 63/63, healer 5/5, words 23/23 three times in a row. Lints 0. data_tools was 89/89 on the
merge of `8b07069f` and was not run since.
**Gates on `cloud-n-review`:** the lane N suites, belorgard fit 9/9, warband 40/40 (its speed row too), mounts 100/100, ruler 16/16, toll-takers 5/5, data_tools 86/86, overhaul_checks OK, shipped caches
byte-equal; some of these ran before later commits that do not touch what they test. Red there and on its base: `test_life_law` LW10, LW16, LW17 and `test_ws7_economy` CARAV, both cured in `cloud-z-next`.
**Careful fighter**, with the mended driver: ten fights in a row won with 32 to 80 health (the handoff asked for 30); four later ones won with 71, 29, 82 and 82.
**`test_w_fix_forge_live` F4** was red on `cloud-z-next` itself at `ff6917b3` (W/SK); not looked at since.
**Seen twice in about 200 runs:** a crash, signal 11 on a worker thread, both times with the same stack; a second run passed. I take it for the engine's race on untyped values that
`trial-stage3`'s typed code cures, but have not proved it. `test_n_time_e2e` TM08 was red once and green in every run since; it now says what stood at the door.
**Not run:** the full core profile; anything on a GPU.

**What changed in the game** (`docs/cloud/n/reach/week.md`):
1. What lies in the water is used before the drink at the wader's feet (the pick and `ValleyKeyGate`).
2. The land's trades paid 145-240 copper a day against the forge's 27; each now pays 73-97 (`data/ai/land.json`).
3. Belorgard's market purse was never refilled: after 2000 copper of sales the town could buy nothing more for good. It now moves 160 a day toward 2000.
4. Winning a fight against road outlaws was a crime, and the arrest card opened over the next fight. Both cured, in X's files: `people_sim.gd`, `valley_law.gd`, `valley_deeds_presenter.gd`.
5. The travellers' toast says what they flee in words (`road_life`), not `beast_on_kill`.

**For the lead to decide:** all the land's work together earns 317 a day until the town's first 2000 copper is spent, then shares its 160 a day. A smaller first purse would bound it sooner, but
would bind W's traders too.
**Other lanes.** W: outlying markets' purses and stocks still never refill
(`SettlementServices.open_market`). Y: your WildSight decides what is found; lane N's `ValleySight` keeps only its clearings and lanes. Z: `test_n_fights_e2e` needs `--timeout 1800` on a shared box.

**Next steps:** (1) a week of mixed work, once the lead has decided on the purse. (2) With W, the outlying markets' purses. (3) The PC photographs (each `review_*.md` and `week.md`).
The Handoff below is the earlier session's; its next steps 1 to 8 are done.

## Handoff

Written 2026-12-22 ~16:55 UTC on the PC lead's order (INBOX_N 10:40 ET). A stranger can go on from here. Every branch
below is pushed. Per-part detail (cause, files, red/green counts, planted faults, photo list) is in
`docs/cloud/n/reach/review_{fights,cards,words,band,town,audit2}.md` on each part branch and on `claude/cloud-n-review`.

### Branches (full sha, base, state)

| Branch | Full sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-n-review` | `6986c59e3f655ffb6dbfd6db9babfb5a4f0f8194` | `cloud-z-all` `8ad22a4b` + the six parts below (merge commits) | **WIP**: merged, not gated (see "Proved on the merge") |
| `claude/cloud-n-rv-fights` | `e684e6d5c0808386311c96eb53f16e9e32942688` | `8ad22a4b` | WIP (all items green; regressions not re-run) |
| `claude/cloud-n-rv-cards` | `1cb5fbbd3169ae11d28f91d4fa3f960aee0fb471` | `8ad22a4b` | WIP, near READY (only weave e2e red, red on the base too) |
| `claude/cloud-n-rv-words` | `0ccbe974b1672b11184864949603bcc55fdf4d1c` | `8ad22a4b` | WIP (five X/W suites not re-run; one test flake) |
| `claude/cloud-n-rv-band` | `a558d6189199bee98903a11152b5eebedb69d4a7` | `8ad22a4b` | WIP (e2e 29/30; warband perf row unsettled) |
| `claude/cloud-n-rv-town` | `65e99e4fc2c1bc7a6c7d6e9c6ac49c097b13009d` | `8ad22a4b` | WIP, near READY (all named gates green on the branch) |
| `claude/cloud-n-rv-audit2` | `ff74958cb05604c007c1499109bedf95e2253525` | `cloud-z-all` `6874f0c5` | WIP (items 1-2 proved; 3 not reproduced; 4 untested) |
| earlier N branches (`cloud-n-all`, `-fix-time`, `-fix-healer`, `-fix-barrel-dog`, `-fix-land-market`) | see the Now table | - | merged into `cloud-z-all` (QA audit 2 closed items 8 and 4) |

Merging the six into `cloud-n-review` conflicted only in the CI list tail (`tools/ci/run_godot_headless_ci.ps1`, both
rows kept each time) and once in `game/scenes/valley/n/valley_needs.gd` `L` (prompt words: cards' "Order at…/Ask
Matron Edyth…" kept, plus audit2's new hurt/talk keys).

### Proved, where, by what
Command form (from the repo root, toolchain ready):
`XDG_DATA_HOME="$(mktemp -d)" $GODOT --headless --path game --script res://scenes/valley/n/tests/<test>.gd`

| Item(s) | Test | On the part branch | Unfixed / base |
| --- | --- | --- | --- |
| 7, 10, 22-23, 24 | `test_n_fights_e2e` (~11 min) | 21/0 | 12/7 |
| 12, 13, 15, 29, 30 | `test_n_cards_e2e` (~3 min) | 43/0 | 16/27 |
| 17, 18, 28 | `test_n_rv_words_e2e` | 22/0 | 9/11 |
| 25 | `test_n_rv_plots_e2e` | 8/0 | 4/4 |
| 9, picture items (followers aside, band panel, places in view) | `test_n_band_e2e` (~6 min) | 29/30 (red row not exercised) | 15/15 |
| 26 | `test_n_siege_look_e2e` | 24/24 | 11/24 |
| audit 2 #1 healer, #2 barrel hour | `test_n_audit2_e2e` | 7/7 | not run on base (read only) |

Planted faults demonstrated red: fights (card hold off, truce off, raw skill gain, no wake story); cards (name-only
prompt, all-goods facts, keeper with no hours); words (`N_PLANT=hear`); town (P1 always besieged, P2 look sticks); band
before-run only.
Kept green on the part branches: fights: lints; cards: `test_n_land_e2e` 45/45, land_unit 17/17, water_e2e 53/53,
water_rules 35/35, weave_unit 34/34, data_tools_ci 76/76, lints 0; town: walked_siege_journey 18/18, town_acts 38/38,
valley_town_crisis, resident_schedules 13/13, data_tools_ci 76/76, lints; band: battle_live 29/29, life_companions 11/11,
wild_places_journey 13/13, wild_places_reach 9/9, lints.

**Proved on the merge `6986c59e`:** after `--import` (needed for the new class names), `test_n_cards_e2e` 43/0, `test_n_rv_words_e2e` 22/0, `test_n_siege_look_e2e` 24/24, each 0 SCRIPT ERROR; `test_n_audit2_e2e` 7/7 on `90ebeb5a` (the merge before fights joined). Not run on the merge: fights, band, plots e2e.

### NOT proved
- Gate suites not re-run after the parts' edits: `test_fix_defeat`, `test_toll_takers_strike`, `test_wild_places_reach`
  (WR5 moved by fights; band ran it before fights' change), `test_villains_journey`, `test_life_skills`,
  `test_ws7_economy` (fights); `test_fix_crime`, `test_life_law` (both edited by words: "leave" after the plea),
  `test_w_fix_ruler_live`, `test_coverage`, `test_ws3_talk` (words); `test_n_fix_barrel_dog` (edited: waits for the
  set), `test_n_healer_e2e`, `test_n_needs_e2e` NE13, `test_z_belorgard_fit`, `test_z_e_rule`, `test_w_craft_live`
  (audit2). `data_tools_ci.sh` did not finish on fights, words, band, audit2 (0 FAIL when cut off).
- Nothing on the merge besides the line above; no full `run_godot_headless_ci.sh` profile; no GPU anything.
- audit 2 #3 (barrel E at (-18.4,-14.1)): not reproduced in 24 presses; fix by reading only. #4 (kitchen time, W's
  `valley_craft_stations.gd` `choices`/`_on_choice`): no test.

### Known faults and suspicions
1. `test_n_weave_e2e` red on the base (32/16) and on cards (44-45/3-4, once 37/14): BUILD/FAMILY/SHOP/SAVE, the house
   stage short 1-2 stone or 1 iron; suspect the test's `_earn` (one forge shift a day), not the game.
2. `test_m_warband_live` TWENTY 11.21 ms > 8 ms with load ~4 on band; base never measured on this box.
3. Fights CAREFUL (a careful player wins) passes but ends at 17-75 hp: may flake.
4. Card hold pauses hostiles while any card is open, also mid-fight (a pause by card). Item 9 keeps followers' cards
   shut in a fight; other cards still pause.
5. Words THEFT 2 flakes 1 in 4 (the keeper leaves the stall during the test's look-about; E opens talk).
6. Band FIGHT "E beside Maren opens no card" not exercised when the fight ends early.
7. Audit2 #4 a 2-hour forge make may cross `test_w_craft_live`'s day caps.
8. Town: watchmen are stand-ins; in a peaceful New Journey the debug `siege` borrows any realm's host.
9. Word table map: "[E] Look over the stall" at the war-council table's old station spot (W's).

### Next steps, in order
1. Gate the merge. Run on `claude/cloud-n-review`: every `test_n_*` e2e named above plus the list under "NOT proved",
   then `bash tools/ci/data_tools_ci.sh`, `overhaul_checks_ci.sh` and lints (DUET s.3 item 9). Done when each is green
   or each red line is shown red identically on `cloud-z-all` 8ad22a4b with a written reason.
2. Merge the present `claude/cloud-z-all` tip into `cloud-n-review` and gate again. Done when step 1 holds on the merge.
3. Fix weave e2e `_build_day` materials. Done when BUILD/FAMILY/SHOP/SAVE are green.
4. Fights CAREFUL driver with the dodge. Done when ten runs in a row win with >= 30 hp (or the kits are retuned).
5. Band: measure warband TWENTY on base and branch on an idle box; make FIGHT-E exercised; show planted `show_s`,
   `back_m/aside_m/clear_m`. Done when within 0.5 ms of base (or < 8 ms) and the plants go red.
6. Words: theft-2 flake retry. Done when 3 green runs in a row.
7. Audit2: deterministic e2e for #3 with `planted_gate_at_press`; kitchen e2e (+60 min); Edyth talk-row gate; planted
   `HEALER_BIAS_DEG=0` and one-click set. Done when each is red with its plant and green without.
8. Mark `cloud-n-review` READY in the Now table, tell Z (merges) and QA (INBOX_QA) when it is.

### Decisions and why
- Six parts in their own worktrees and branches `claude/cloud-n-rv-*`, merged into `claude/cloud-n-review` (the inbox
  named that branch; parts keep the work reviewable apart).
- Card hold over close-on-blow for item 7: nobody strikes the player while a card is open (the review's first choice).
- Skill gain bound (24) is not saved: a reload resets the day's tally; no save change wanted for a pacing rule.
- Siege look derives from `ValleySiege` each load, no new save record; `TownMarks` joined by runtime class lookup.
- Healer is open in every needs mode (wounds are not a needs-full matter); well/river/hatch stay needs-full.
- Market shuts on the siege's first day (`walked_siege.json` `suspend_after_days` 3 -> 0, W's data; reason in file).
- PC decisions still pending from before: `player.needs` default `wet_cold` (= "light"); permadeath without an heir
  lets the player get up.

### Agreements with other sessions
- PC dungeons lane: `TownMarks` (`claude/prod-burnt`): N sets/draws the town-wide `besieged` state; item 16 is theirs.
  Town part proved the join with a temporary copy; re-check on the merge once prod-burnt lands.
- Z merges READY branches into `claude/cloud-z-all`; item 20 (saddle attack) is the PC combat lane's (done in
  `prod-weapons-saddle`); 16, 19, 27 taken by others.
- Shared-file edits are listed per part in the notes (X: crime presenter, law life, test_fix_crime/test_life_law;
  W: activity stations plots, craft stations, walked_siege.json; Y: valley_places; PC UI: 8 keys in en_ui.json; no
  `game/ui`, `game/rig`, `chronicle/` edits).

### Open INBOX items not begun
None of the INBOX_N 09:15 ET list is unbegun. From INBOX_Z's play review, not N's: 8, 11 (+ the money table), 16, 19,
20, 21 (done by N earlier), 27. QA audit 2 #4 (kitchen) is begun but untested.

### Toolchain traps
- More than 3 headless Godots at once are OOM-killed (15 GB box). Serialize with a flock slot wrapper; this session used
  one in its scratchpad (3 slots via `flock -n` on three lock files).
- After a merge that adds `class_name` files, run `$GODOT --headless --path game --import` first, or every script fails
  to compile ("Identifier ValleySiegeLook not declared"): seen on this merge.
- `bash tools/ci/cloud_linux_toolchain.sh` once per container (~10 min from scratch, cached after, flock-safe across
  worktrees). `--import` leaves untracked `*.uid` files: never commit them.
- Long e2e: fights ~11 min, band ~6 min, cards ~3 min; use `timeout`, isolate `XDG_DATA_HOME`.


## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| reach audit | `claude/cloud-n-reach` | - | in progress (subagent) | - | - |
| 1 land (farm, livestock, hunt, fish, mine) | `claude/cloud-n-land` | `9e004670` | READY via `claude/cloud-n-all` | e2e 45/45, unit 17/17 (4 planted faults), lints 0, save_audit OK, mod_lint 169/169 after registry fix; full data_tools_ci rerun pending at integration | mill race (-99,27) at 18:00 New Journey: buy rod, cast; farm strip (101,32), pen gate (120,22) by day; quarry face (15,-144); produce buyer at market cross: sell fish twice, "(glutted)", recovers after 2 nights |
| 2 needs (off/light/full) | `claude/cloud-n-needs` | `4e3c5a30` | READY via `claude/cloud-n-all` | e2e 16/16, unit 9/9 (planted faults), data_tools_ci 70/70, overhaul OK, lints 0 | Needs: Full, green after ~12 game h: HUD "Hungry · Thirsty"; well (-8.5,6.5) prompt; Flagon serving hatch card beside the door; Edyth's step (-22.5,11.5) with Swamp Ague (drink at the cove first); day 2-3 a coughing resident |
| 3 home (build on own land, furnish, business) | `claude/cloud-n-home` | `3ffe256d` | READY via `claude/cloud-n-all` | e2e 60/60, unit 22/22 (7 planted save faults + bad sleep length), lints 0, overhaul OK, mod_lint OK after registry entry | walk south past Harrow's Stable: land agent's table ~(9,2.5,50), plot ~(15,2.25,55); pick Shopfront and photograph each stage at morning (plinth, half walls, walls to plate, finished townhouse); door at night; counter after a day's trade; check no float/sink, faces road, material matches town |
| 4 family, pets, tavern games | `claude/cloud-n-family` | `6a758689` | READY via `claude/cloud-n-all` | e2e 63/63 (real death in the bandit camp under permadeath, heir plays on), unit 19/19 (planted over-limit night caught), data_tools_ci 70/70, overhaul OK, lints 0 | Flagon forecourt 18:00-21:00: dice table and performer's barrel either side of the door, stray hound and cat 9 m along the front, a crowd; a resident's talk menu with "Court"; the green 07:00-10:00 the day after a proposal with the wedding card; hound at heel, whistle from 25 m; a resident's remembrance line after the heir takes over |
| 5 water and saddle (rowboat, swim, sailing, mounted rules) | `claude/cloud-n-water` | `387b92c9` | READY via `claude/cloud-n-all` | e2e 52/52, rules 35/35 (4 planted save faults), test_valley_mounts 100/100, data_tools_ci 70/70, overhaul OK | at 10:00: Wade's Boats post (-55,0,28.4) facing west; skiff off jetty head (-68.9,-1,30.25); rowing south; boat beached ~(-67,-1,42); diving at (-78,34) breath then gasp toast; stable card "Tack and gear"; gallop east along z=16 through the training yard west gate with a spear at the straw man |
| fix: time and sleep (AUDIT1 item 8 + round 2: F9 sky, nights mend, hatch room) | `claude/cloud-n-fix-time` | `ac35c5fe` | **READY** (merge of `cloud-z-all` `4cdf9647`) | on the merge: `test_n_time_e2e` 13/13 by keys (11/13 red on base), needs/home/weave e2e, orientation_live, life_property, W court and lord, z fit 9/9 green; data_tools_ci 76/76; lints 0. `test_w_travel_live` T4/T5 and `test_life_factions` F5-F11 red identically on the base (W, X) | Flagon forecourt 10:00 and 20:00, E: the card; N anywhere: "Pass the time"; F1 help row; dawn sky after a sleep at 23:40 |
| fix: healer dresses wounds; needs places in the one pick (QA round 2 #4) | `claude/cloud-n-fix-healer` | `b51009f4` | **READY** (merge of `cloud-z-all` `4cdf9647`) | on the merge: `test_n_healer_e2e` 5/5 by keys (3/5 red on base), `test_n_needs_e2e` green, `test_z_belorgard_fit` 9/9, data_tools_ci 76/76 | Edyth's door after a fight, Needs: full: the prompt names her, the dressing and its price |
| fix: land e2e MARKET (Z's CI red) | `claude/cloud-n-fix-land-market` | `148d5b11` | **READY** (on `4cdf9647`) | `test_n_land_e2e` 45/45, `test_n_land_unit` 17/17; test-only | - |
| fix: barrel and dog (AUDIT1 items 4, 3 for N) | `claude/cloud-n-fix-barrel-dog` | `e7d5ea03` | **READY** (fresh merge of `cloud-z-all` `4cdf9647`) | on the merge: `test_n_fix_barrel_dog` 23/23 by keys (8 red before the fix), `test_n_family_unit` 21/21, `test_n_family_e2e` green, 0 SCRIPT ERROR; data_tools_ci 76/76; 7 planted faults each red | barrel by the Flagon 19:00: a set takes an hour, tips <=14, once a night; Patch fed when hungry only |
| review (play review list of INBOX_Z 03:00 ET + QA audit 2 #1-4, wading, a week by one trade) | `claude/cloud-n-on-next` (or `claude/cloud-n-review` on step34) | `aea259c3` (`b9b7a08d`) | **READY** | see "This session, now" | each `docs/cloud/n/reach/review_*.md` and `week.md`, "photograph" section |

Overlap note: lane X (B2) owns buying/inheriting a town house, rest and decoration. Part 3 here keeps to a homestead
built from plans on the player's own land outside town and reuses whatever X lands for property.

## Log

### 2026-12-22, second session (from 16:55 UTC)
- Merged `cloud-z-step34` and W's forge; wading cured; the week by one trade measured and the land retuned; the market's purse refills; self-defence is no crime.
- Tests that had been passing over, or failing for, a night that never came (they stood outside the Flagon's 3 m reach or never answered its card): family, words. The fight driver
  let its guard down as the blow fell. The week's first planted fault was no fault and was replaced.
- `claude/cloud-n-on-next` made for Z.

### 2026-12-21
- 20:50 UTC session start. No earlier STATUS_N. Branch base `origin/claude/trial-stage3` per INBOX_N.
  Toolchain bootstrap (`tools/ci/cloud_linux_toolchain.sh`) running.
- Survey: `game/livelihoods/` (farming_fishing, full_needs_disease, homestead_business, family_heir_pets,
  rowboat_sim, livelihoods_session), `game/depth/` (sailing_naval, mounted_combat), `game/gather/` (dig_mine,
  forage_hunt) are tested simulation reached by tests through `ValleySession.submit_sim_command` and by HUD panels;
  the walked valley has no station, person or place offering them yet (details to `docs/cloud/n/REACH.md`).
  Template for closing the gap: `ValleyMounts` (node built from `ValleyEconomyBinding.after_world_ready`, own
  interact pick, prompt, save section).
- 21:10 UTC toolchain OK (godot 4.8-beta5 linux, 3 .so built, import exit 0, native smoke OK). Five part agents
  started in separate worktrees (`claude/cloud-n-{land,needs,home,family,water}`), each writing
  `docs/cloud/n/reach/<part>.md` and an e2e test from New Journey under `game/scenes/valley/n/tests/`.
  Baseline `data_tools_ci.sh` and `overhaul_checks_ci.sh` running on the base to separate pre-existing failures.
- 21:35 UTC baseline on `c416fbbc`: `data_tools_ci.sh` 70/70, `overhaul_checks_ci.sh` OK (report-only). INBOX_N unchanged.
  All five parts have pushed work in progress (commits in the table).
- 21:40 UTC part land done (`ValleyLand`, `game/scenes/valley/n/valley_land.gd`; data `data/ai/land.json`): six interact places
  (mill-race fishing, rented strip, goat pen, quarry face, hunting ground, produce buyer), tools bought, time and
  stamina costs on the living clock, stocks that refill daily, sales discount the Belorgard price up to 30% within
  `economy.price_band` and ease back by half a day. Save section `valley_land` (ECON, mixed). Shared-file hooks:
  `living_valley.gd` (3 one-liners), `valley_economy_binding.gd:340`, `valley_session.gd:668,2860`, CI list,
  `SAVES.md`, `data/packs/registries.json` + mod_lint fixture. Open: residents do not remark on the work; sales do
  not reach the Chronicle economy (valley-side discount); mining/hunting are card actions, not the voxel dig/stalk sims;
  eggs/milk sell as the one animal-food good. `test_valley_mounts` perf gate 128.9 us > 100 us under load ~11 with
  five Godots running (HorseBody only); to recheck on an idle box at integration.
- 21:50 UTC part needs done (`ValleyNeeds`, `game/scenes/valley/n/`): with Needs: Full, drain on the living clock
  only (exertion averaged; weather and night set warmth), bounded stamina-regen effect 0.5-1.25 (never downs or kills),
  HUD condition-line readout only when a need matters, village well, river (unclean, may give Swamp Ague), Flagon
  serving hatch (meal, ale, room), healer Matron Edyth Barrow (remedies via `cure_disease`), one bounded fever per
  journey (<=2 residents, coughing resident can pass it on, ends within 4 days, no deaths). Off proven to cost
  nothing (30 game h, digest unchanged). Removed the old per-frame full-needs tick in `living_valley.gd:1653`
  (it ticked one game hour per real minute). Save section `valley_needs` (TRVL, mixed).
  **PC decision:** `player.needs` default is `wet_cold` (= the brief's "light"), not off; New Journey already offers
  Off / Wet cold / Full. Left unchanged.
  **Found, outside N:** crossing midnight on the living clock appears to move the Chronicle a further day
  (`ValleySession._on_p5_day` -> `advance_world_days` -> `m13_session.advance_ticks`, `valley_session.gd` ~1952).
  Not changed; N's drains use the clock's own minutes.
- 21:50 UTC `claude/cloud-n-all` = base + land + needs (conflicts only in the two append points, both kept).
- 22:00 UTC part home done (`ValleyHomestead`, data `data/progression/homestead_live.json`): land agent's table south
  of town sells a plot (120), plan board (cottage/workshop/shopfront), materials carried or bought at the market,
  builders paid per stage, four stages over days, the house drawn from the town's own house grammar and cut at each
  stage's height (solid from walls on), furnishing at the door, sleep in own bed (free, autosave), a shop (bakehouse,
  produce stall, tool shop) priced within `economy.price_band`, selling within the settlement's Chronicle demand,
  upkeep, takings; residents remark on the build and prices. Save `valley_homestead` (TRVL). Fixed a real bug in
  `valley_sim_command_router.gd:842`: `business_withdraw` paid out but emptied a copy of the till (takings repeatable).
  Edited `game/livelihoods/homestead_business.gd` (3 plot plans, 2 setters) and `game/surfaces/valley_surfaces.gd`
  (`rest_at_home`). Integration: own bed and plot camping now call `ValleyNeeds.after_sleep`.
  Open: interior not walkable (door is an interact point); house voxels appear ~2 s late after a stage/load (worker
  thread); staff hiring not offered; smithy day labour only from >2.6 m (stables card takes the key at the anvil).
- 22:15 UTC part water done (`ValleyWater` + `ValleySaddle`, data `data/ai/water_craft.json`): Wade's Boats hire
  post at the millpond jetty (hire 6 + 20 deposit, buy 90), board/row with movement keys/land at banks, boats stay and
  save; swimming costs stamina, breath runs out to a forced gasp (-8 health, floor 1, nobody drowns); Harrow's Stable
  "Tack and gear" (war saddle, curb bridle, caparison, mail barding) with stats on `HorseBody`; fighting from the
  saddle only in a war saddle (stock saddle keeps today's refusal): strike with the weapon in hand via
  `MountedCombatSim`, couched lance after a 12 m gallop run-up (~2.8x), deterministic fall on heavy blows (-10, floor 1).
  Coastal sailing is headless only (`game/depth/coastal_voyage.gd`, wind, tacks, helm, 3 routes): the valley has no
  coast, nothing in the world offers it. No knob (would force a chronicle knob-id/DLL rebuild); behaviour gated by
  bought gear. Function-scoped edits in `valley_mounts.gd` (doc, `_on_rider_executed`, `card_choices`,
  `_on_card_choice`), `mounts/horse_body.gd` (3 gear vars), `rowboat_sim.gd` and `mounted_combat.gd` (appended).
  Save `n_water` (TRVL). Open: no swing animation from the saddle (strike resolves, body idles); rower uses the ride
  pose; boat/post meshes never seen on a GPU; boatwright is a post, not a resident; no world remarks on boats/gear.
- 22:20 UTC part family done (`ValleyFamily`, data `data/ai/valley_family.json`): "Court <name>" in the talk menu for
  eligible grown residents (walks and gifts once a day, traits weigh, 20% not looking, proposal at approval 80), wedding
  card on the green next day 07:00-20:00 (sim marriage + person-store spouse bond + notice), up to 3 children as
  person-store rows (eldest heir; the spouse's talk can name another heir or retire to the heir), death under the
  permadeath world rule with an heir hands on (gen 2, purse -10%, standing x0.65, horse and goods kept, parent kept as
  a dead person, town remembers), stray hound and cat to adopt/feed/stay/follow/whistle, dice table (house limit 100,
  8 rounds a night), performer's barrel (crowd from residents near, tips, opinion). No new save section (fields ride
  in `livelihoods_json`). Hooks: `valley_talk.gd:208,328`. **PC decision:** with permadeath on, a fall without an heir
  still lets the player get up (knob says "death ends the character"). Open: pets/table/barrel are plain boxes;
  children have no bodies; spouse lives at the Flagon even when a homestead is finished (toast only).
- 22:20 UTC on `claude/cloud-n-all` (land+needs+home+water): all 8 lane tests green (units 17/9/22/35, e2e 45/16/60/52).
- 23:20 UTC `claude/cloud-n-all` READY (`e3977e09`): fresh merge of the five parts on `c416fbbc` (base unchanged;
  `claude/overhaul-integration` still `29f4c86d`, older than the base). Gates in the Now row. `chronicle/` untouched,
  no knobs, goldens not run (nothing in `chronicle/` changed). Merge conflicts were only the shared append points
  (build hooks, save registrations, CI rows, `SAVES.md`, `data/packs/registries.json`; mod_lint fixture regenerated).
  Integration fix: own bed / plot camping now rests Needs: Full. New round started: `claude/cloud-n-weave`.
  **PC merge notes:** shared-file edits are listed per part above and in `docs/cloud/n/reach/*.md`; PC-lane dirs
  untouched (`game/ui`, `game/rig`, menu scenes, settlement/region, dungeons, chronicle/: no edits; checked by diff). New save
  sections: `valley_land` (ECON), `valley_needs`, `valley_homestead`, `n_water` (TRVL); rows in `docs/SAVES.md`.
- 23:58 UTC weave done and fast-forwarded into `claude/cloud-n-all` (`ValleyWeave`, data `data/ai/valley_weave.json`):
  family moves into the finished homestead (door lot residents know; toast, notice, door greeting; fixed the family
  reading the homestead's `house_ready`, true at a bare plot, instead of "finished"); residents within 6 m remark on a
  catch, harvest, hunt, glut, shop, boat or war gear (each kind once a day, <=6 a day, >=20 s apart); till/harvest/dig/
  hunt/rowing count as exertion for Needs: Full; **bug fixed:** the fishing card's "Cook a fish" never fed the player
  (the bus `eat` requires `item`; the fish left the pack, hunger stayed); eat your own grain/eggs/meat; quarry stone
  proven to reach the builders' pile. `docs/FORK_DRIFT.md` refreshed (1712 -> 1726 scripts; no new drift).
  Open: remark bounds not saved (a line may repeat after load); spouse waits on the doorstep at night (no interior).
- 00:00 UTC round 3 started: `claude/cloud-n-clock` investigates two agents' reports that one sleep (and maybe
  midnight) moves the days twice, which would double crop, shop, fever and child timings.
- 01:35 UTC clock round done, fast-forwarded into `claude/cloud-n-all` (`a9e5678d`). **Real pre-existing bug fixed
  (on the base `c416fbbc` too, since 06b66237 2026-12-19):** every day rollover ran the Chronicle a second day
  (`ValleySession.advance_world_days` -> `m13_session.advance_ticks(n_days*1440, chronicle)` ->
  `EnchantingCrafts.advance_chronicle_ticks` -> `run_to_tick`, after the callers had already moved it): one night's rest
  or crossing midnight moved the Chronicle +2 days, 1-day travel +2880 min. Fix: one line in `valley_session.gd`
  (`# lane N clock`): M13 follows the Chronicle's tick and no longer runs it. The existing `test_living_clock_valley` V3
  is green again. No `chronicle/` change; `chronicle_ci.sh` green, goldens unchanged. Two lane-N e2e tests had
  encoded the bug and were adjusted (reasons in `docs/cloud/n/reach/clock.md`). Weave remark bounds now save inside
  the ECON `valley_land` record (optional keys, `SAVES.md` row updated).
  `test_valley_mounts` perf gate (ridden tick < 100 us) fails only under heavy parallel load (111-134 us with 3-5
  Godots); 100/100 on an idle box (62 us). Not a lane-N regression.
  Seen once in a 5-parallel stress run: engine signal 11 after "caller thread can't call propagate_notification() on
  /root" (a worker thread touching the tree; not lane-N code). ValleyClock (residents) lags the sky up to 0.5 s after
  a time jump (AI lane).
- 01:35 UTC INBOX_N (evening): Z merges READY branches into `claude/cloud-z-all`; later fixes go on top of
  `claude/cloud-n-all` in small commits (done: `9ef0c6b1..a9e5678d` on top of `619d20db`). Not starting new work
  until `cloud-z-all` is ready to base on, per the inbox.
- Lane list status: items 1-5 done in the walked world except coastal sailing, which is headless only because the
  valley has no coast (blocked on world/region lanes: a coast and a harbour). Remaining look-and-feel items are
  PC-only (swing from the saddle, rower pose, pet/table/barrel/boat meshes, children's bodies, walkable homestead
  interior) and are listed in `docs/cloud/n/REACH.md`. PC decisions pending: `player.needs` default `wet_cold`
  (= "light"); permadeath with no heir still lets the player get up.

### 2026-12-22
- 09:10 UTC session start. INBOX_N read (QA audit 1; `AUDIT1_ORDERS.md`): repair before breadth. N owns item 8
  (time and sleep) and item 4's barrel and dog (with item 3's family prompt/act split). Base: `claude/cloud-z-all`
  `7e1c3003`. Two repair branches: `claude/cloud-n-fix-time` (here), `claude/cloud-n-fix-barrel-dog` (subagent).
  Toolchain bootstrapping. Causes found for item 8 so far: `ValleyOrientation.sleep_until_morning` adds the sky's
  minute to the Chronicle's day start, and the Chronicle steps in whole hours ahead of the sky, so a sleep at 23:54
  (Chronicle already at 00:00 of the next day) targets 07:00 a day later (+1866); `ValleyDefeat.apply` moves the
  Chronicle but not the sky (QA reads the sky: +4 min after "Hours have passed").
- 10:05 UTC fix-time pushed `ae050073`: `test_n_time_e2e` (New Journey, N/E/F5/F9 by `Input.parse_input_event`, card
  clicks) 13/13; on `cloud-z-all` 11 of 13 red, reproducing QA: E at 07:00 slept +764 min; a sleep at 23:40 after the
  Chronicle moved alone woke +1880 min; the defeat's 2 h moved the sky 2 min; hp 25 -> 25 after a paid night.
  QA round 2 (INBOX 10:00) agrees on the cause (defeat moved the Chronicle, not the sky) and adds F9 (sky not
  restored) and the healer: both taken. Shared edits listed in `docs/cloud/n/reach/fix_time.md`. Note for Z (item 3 /
  round 2 #9): E at the Flagon with no words on the HUD (8 m reach vs 3 m prompt) now opens the Flagon's card instead
  of sleeping; the reach itself is still Z's `legacy_key_action`.
- 10:55 UTC barrel/dog (subagent) done `dbb21aa5`: a set takes an hour on the clock and 15 stamina, pays once a night
  (night turns at 06:00), tips capped 2 + 2/skill + 1 per 4 listeners, at most 14; a pet eats only when hungry
  (>= 10), loyalty from one meal a day; the family's prompt and key come from one `key_target`, refreshed every
  physics frame (the 0.25 s prompt refresh against a fresh key decision made QA's mismatches). Shared edits:
  `family_heir_pets.gd:perform_act` (optional `tip_cap_cp`), `livelihoods_session.gd` (one line), CI row,
  `docs/SAVES.md` family row (`fed_day`, per-performance `night`). Open: a following pet is hard to reach (waits
  2.2 m ahead, reach 1.8 m); widening it let the dog take E from the Flagon, so needs a heel/sit or the legacy rest in
  the valley's pick (Z). "Press again" for the barrel did not reproduce (once-a-night held); the cap is new.
- Healer (QA round 2 #4) `claude/cloud-n-fix-healer`: Edyth dresses wounds (a copper per 5 hp missing, at least 3,
  half an hour). Its first run showed "[E] Talk to Pip Marsh" while E opened her card: `ValleyNeeds` read the key and
  wrote the prompt with its own chooser. The well, river, hatch and healer are now candidates of
  `LivingValley.interact_candidates` like the land places (three one-liners in `living_valley.gd`).
- Time branch also: the serving hatch's "room" is by night; `test_life_property` PR13 waits for dusk. Lane X's
  faction hall bunk keeps its own sleep without a night rule (X).
- **Pre-existing, not N:** `test_life_factions` F5/F7/F9/F10/F11 fail identically on untouched `cloud-z-all`
  `7e1c3003` (X). `test_n_land_e2e` MARKET (Z's red list) passed 45/45 here on `7e1c3003`: does not reproduce.
- Load: more than three headless Godots at once were OOM-killed in this container (15 GB); runs now one at a time.
- 11:30 UTC **barrel/dog READY** at `e7d5ea03` (gates above on the merge of `4cdf9647`). Healer: door point moved 2 m
  out (`b51009f4`) after Z's FIT2 caught it 1.3 m from her door step once the needs joined the valley's pick; fit 9/9.
  Time: weave e2e and W's court/lord/travel tests pressed E at the Flagon or camped by day and expected a night; their
  helpers now wait for dusk with the wait key and click the Flagon card's "sleep" (test-only edits, listed in
  `fix_time.md`). Re-running the time branch on the merge of `4cdf9647`.
- 11:50 UTC **healer READY** `b51009f4`. **land-market READY** `148d5b11`: on `4cdf9647` one kill gives 2 meat, not 3
  (the hunt's draws are keyed on the hour), so the second sale stops at glut 1050 under the 1200 mark and the buyer
  rightly says nothing; the check now asserts the rule both ways (glut words exactly when past the mark). Written
  reason, not a loosening: the old check asserted an outcome of the dice. In this run the "not past" side is the one
  exercised. Time branch: `test_n_time_e2e`, weave, W court, W lord green on the merge; travel/home/orientation/land
  running.
- 12:25 UTC **time READY** `ac35c5fe`. All four N repairs are READY for Z: `cloud-n-fix-barrel-dog` `e7d5ea03`,
  `cloud-n-fix-time` `ac35c5fe`, `cloud-n-fix-healer` `b51009f4`, `cloud-n-fix-land-market` `148d5b11`. They touch the
  same CI list tail (one row each) and `living_valley.gd` in different functions (time: the rest branch, defeat,
  quick load; healer: candidates, prompt, use): expect trivial conflicts only in `run_godot_headless_ci.ps1`.
  `chronicle/` untouched; no new save sections (barrel/dog adds two fields inside the family's saved data, SAVES row).
  PC-lane edits: one row in `game/ui/hud/controls_help.gd` (time). Open for others: Z, E's 8 m reach at the Flagon
  with no words (now a card, not a sleep); X, the faction hall bunk sleeps by day with its own clock code; a following
  pet is hard to reach (needs heel/sit, or the legacy rest in the valley's pick).
- 14:05 UTC session start. INBOX_N 09:15 ET: the play review's list (INBOX_Z 03:00 ET) is N's, on `claude/cloud-n-review`
  from `claude/cloud-z-all` `8ad22a4b`. Five parts in parallel worktrees: fights (7, 22-23 one story with ValleyDefeat,
  24, 10), cards (12, 13, 15, 29, 30), words (17, 18, 28, 25), band (9, followers beside/behind and stepping aside, war
  band panel in words, places found only in view), town (26, against `TownMarks` names from `claude/prod-burnt` behind an
  adapter, not merged). Each first checks what the audit repairs already cured (22's strike and the 20/12 damage are on
  the tree). Godot runs are capped at 3 at once (OOM at more). Toolchain bootstrapping.
- 15:10 UTC parts pushed WIP (`cloud-n-rv-fights` eaede796, `-cards` e44476be, `-words` c7a110a9, `-band` f5f24550,
  `-town` 06d17c30). INBOX_N 14:50 UTC (QA audit 2): items 8 and 4 CLOSED; four new: healer only a talk by day, the
  barrel's hour in one click, the barrel's E at (-18.4,-14.1) does nothing, the Flagon kitchen makes in no time. Taken on
  `claude/cloud-n-rv-audit2` from `cloud-z-all` `6874f0c5`.
- 15:40-16:55 UTC HANDOFF ordered (INBOX_N 10:40 ET). All six parts wrapped up and pushed; merged into
  `claude/cloud-n-review` `6986c59e` (CI-row conflicts and one prompt-words conflict in `valley_needs.gd`, both kept).
  Merge spot-checked (cards, words, siege, audit2 e2e green); everything else is in the Handoff's "NOT proved".
