# STATUS AU: sound and music

Base: `origin/claude/one` 533491564. Nobody here can hear: everything is measured, nothing is called good.

## HANDOFF 1 January 2027, evening of this account
Written for a reader who has only the repository. **Nobody has listened to any sound of this lane; everything is measured.** Nothing was downloaded, no held or flagged sound touched. `chronicle/`, `gdx/`, `gdx_figure/` untouched: no library, no bake. New `.ogg` need `godot --headless --path game --import` once; the generated `.import` and `.uid` files are not committed.

### 1. Branches
| Branch, sha | Base | State |
| --- | --- | --- |
| `claude/cloud-au-peoples` **60f67f936829c9e838f6b2af31b9d9fd20a4007a** | `cloud-sk-after` 070e4a28fa | **NOT READY**, close to it: two red things in the music's own tests (below). 128 new sound files, 6.7 MB |
| `claude/cloud-au-calls-great` **032bbaf6946f09f30a33e45187de702f30eee583** | DUNGEONS' `claude/prod-dungeons-lords` 3054286874 | **READY for DUNGEONS**: one small commit, their signal `sounded` is heard by itself. Independent of the branch above; without it the calls are silent and harmless |
| `claude/cloud-au-after` 88c359b68d, `cloud-au-b12-p5`, `cloud-au-p4` | | joined already, nothing to do |

**What `cloud-au-peoples` holds**
- **Ten peoples:** each tells the hours, calls for help, blows before its host and plays at the inn in its own way, has a work song for man and woman and a few bars from its temple. Table, rules, what is still borrowed or silent: `au/TEN_PEOPLES_SOUND.md`.
- **The dungeons' great moments:** 35 sounds for the dead who rise, the falling gallery, the water, the captive, the gate; 27 rows `moment.<kind>.<what>` in `data/audio/deeds.json`. Names are with DUNGEONS and DB (their INBOX). Sheet: `au/sheets/great_moments.ogg` (79 s).

**Green on exactly 60f67f9368:** test_people_voice 130 of 130 (16 new checks, one planted fault), test_score_voice 148, test_town_sizes 57; tools: test_great_moments 12, heard_beside 112 rows, level_audit, signal_fit, public_lint, l10n_lint, literal_lint, test_list_guard, audio_bus_lint, fork_drift.
**Green one commit earlier, or while that commit was being made** (after it only the loudness of songs and rites, two bell patterns and a test changed): score_in_inn, world_sound, places_voice, folk_voices, mix_desk, world_audio_bridge, told_sounds, audio_bank, deed_sounds, caption_places, lord_sounds, told_in_play; 0 SCRIPT ERROR.
**Green on the calls:** test_site_moments_heard 6 of 6 with the sound rows laid beside it, 5 and one NOT CHECKED without. Run on the older tip df11ff263a; after the rebase onto 3054286874 not run again. It stands in no CI list yet, like DUNGEONS' own two suites of the moments.

### 2. Red, with cause, and the next step
1. **`tools/music_synth` test_nothing_lies_about:** the music may be 13.5 MB, it is 16.3 with the new tunes. A limit of our own. Next step: decide. Either one inn tune a people in place of two (`data/music/plan.json`, about 1.8 MB less, not enough alone), or the lead raises the limit with a reason. I have not loosened it.
2. **The same tests, test_the_file_fits_its_bars_and_its_plan, four of 33 new pieces** (rite@clanfolk, work_man@clanfolk, @fenfolk, @imperial): the voice is found 40 to 170 ms before its bar lines, 30 are allowed. Suspected, not proved: a few soft sung notes without a hard beginning give the measure too little to hold to. Next step: measure the same files by pitch, as `test_a_ballad_is_sung_on_its_notes` does, before touching file or test.
3. **theme_lint** (heard_mark, scale_mark, journal_screen, player_screens_host) and **voice_lint** ("WHAT YOU HAVE READ"): red, in files this branch does not touch; they came with `cloud-sk-after`.
4. **op_lint** is red: `world/grammar/voxel_craft.gd` 1050 and whatever else its list names, none of it in a file this branch touches. **level_audit** is green on this sha (1797 files, 0 errors).

### 3. Orders received and not done, in order
1. Finish the two red things above, then READY to SK.
2. **SLOPES' letter on the river** (INBOX, 13:30 UTC): not begun, only read. What I found: `river_edge_at` counts lakes as water too, so a voice made from it alone would let a lake sound like a river; ask the lakes' list (`region.design.lakes`) as well. The layer `river` stands in **three** lands, `laurel_forest` too. Model: `falls_voice.gd`, ticked by `places_voice.gd`.
3. The captive and the gate: DB writes how they go; lengths may have to follow.
4. Feast and wedding music by people; holidays (see the table's last parts). Nobody has ordered them yet.
5. A walk of ten minutes through a town of a people without bells, measured as in `au/TOWNS.md`: the song and the temple are counted in no walk yet.

### 4. Runners
Nothing of this session is out. The older requests are answered or void.

### 5. Not proved, and open to the lead
- That any of it sounds well; a work song or a rite in the live game (tested on the layer with a made-up worker and temple, not in a walked town); the cost of it in a full town; the data gate as a whole.
- Work songs are on by default. Is that within "a town's sounds are a slew without places"? One number turns them down (`own.song.every_s`).
- The owner's word on the four town clips and on the ear outside the Flagon's door: still open.

**Stopped.** Nothing runs.

## Now, 1 January, from 10:56 UTC: the letter of 11:00 UTC (TV1 and TV2, sources counted, aim done and aim changed)
### READY to SK, 12:59 UTC: `claude/cloud-au-after` 88c359b68dc8c1585a889101b72b303c54ab93f6
| Order | Answer |
| --- | --- |
| 1. town_voices TV1, TV2 | green on SK's tip, 10 of 10, and in a second country. The test's fault, cured by PEOPLE's menu; nothing of ours was needed |
| 2. How many things sound at once | `au/COUNTED.md`: most five near him on market day and in the Flagon, three in the barrow. Cured: **he cried out twice at every blow he took** |
| 3. Aim done, aim changed | two soft sounds of our own, `au/sheets/aim.ogg` (13 s). Never twice within ten seconds; waits for the end of a talk or a fight; silent where the card has sounded |

Green, red and the base's own reds: the letter in `INBOX_SK.md`. **Not proved:** that any of it sounds well; the count in a city, a siege, rain, another country; the two sounds over a long evening with many tasks.
**Stopped 13:06 UTC:** the three orders of 11:00 UTC are done, nothing runs, no letter is open.
**For the lead:** outside the Flagon's open door the tune is louder than in the hall, because the lens stands behind him in the door. Shall the ear be his there and not the lens's? Left as it is.
**Next for AU:** the steps of pleas, hamlets, matters and plots are silent until their lanes call it (letter in `INBOX_QUESTS.md`); a fall of his own without the common last cry, if the lead wants it; the owner's word on the clips.

- 1 January, 10:56 UTC: new session, started. The towns (`claude/cloud-au-p4`) are in `cloud-z-p4` already, so the last INBOX section is the work. Branch `claude/cloud-au-after` from `claude/cloud-sk-after`.
- 11:13 UTC, **not READY**. Toolchain built, nothing failed. On `claude/cloud-au-after`: **(3)** two sounds of our own, `aim_done` (0.46 s, -29 LUFS) and `aim_changed` (0.42 s, -30 LUFS), heard from the goal line only where no card tells it; `test_aim_sound` 17 of 17 with two planted faults. Nobody has listened. **(2)** the walk's report counts the near ones, bodies and distances now; Belorgard on market day runs. **(1)** town_voices_live runs on SK's tip.
- 11:35 UTC, **(1) is answered: `town_voices_live` is green on SK's tip, 10 of 10 (seed 1), and 10 of 10 in a second country (seed 2).** The cause, for Z: the test's. Petra, Hilde and Rhona carry a hamlet's matter (MQ), which by rule is said alone; the test counted only the small word of their own and called them dumb (TV1), and they pulled TV2 to 6 of 20. Cured in PEOPLE's menu (ea6e93ccfd and after), in the head since 66d7fd8655; it was not in a4116080da, where it was last seen red. Nothing of ours was needed. New: the test prints TV2's counts (8 to 10 of 20 in the second country, 7 wanted) and takes `TOWN_VOICES_SEED`.
- **A fault of our own gauge, mended:** a file the bank had read by itself has no path, and the gauge took it for -20 dB. Loudness at the ear in `TOWNS.md` and `PLACES_WALKED.md` may be off for such single sounds (not the mixer's recordings, not bodies, not distances). The three walks are made with the mended gauge.
- 12:06 UTC, **(2) is counted: `au/COUNTED.md`.** Market day, the Flagon, the barrow: never more than five things near him at once (most 5, 5, 3). One real fault found and cured: **he cried out twice at every blow he took.** SK's 827c071199 is merged in; every script loads (4393). Our own suites run here, four long journeys are asked of the runners. **Not READY yet.**
- Red on `cloud-sk-after` 662c16fbd1 itself, none of it ours: `lambda_lint` / `op_lint` (`living_valley.gd` 5 where 4 are allowed, `player_screens_host.gd` 628, `settlement_services.gd` 724), `theme_lint` (`heard_mark.gd`, `scale_mark.gd`, `journal_screen.gd` 833, `player_screens_host.gd`).

## Now, 1 January: after the towns (INBOX "New session: your next work")
### Letter to Z and the lead, 06:20 UTC: READY for the batch after the one next build
**`claude/cloud-au-b12-p5` 3357775aa678b69f9ff883f77002198a03813403**, on `cloud-z-p4` 109accce56 (it joins 42118f2819 without a clash). `chronicle/`, `gdx/`, `gdx_figure/` untouched by us: no library, no bake. Nothing downloaded, no held or flagged sound touched; the new sounds are all from our own scripts. **Nobody has listened to any of it.** It takes the place of `claude/cloud-au-b12` and `claude/cloud-au-b12-lords`; leave those two.

| Order | Answer |
| --- | --- |
| 1. Batch 12 and its lords' branch on `cloud-z-p4` | one branch. The clash with DB (a roof falls as single stones now): each stone has its own grit from its shadow on and is heard where it lands; letter to DB |
| 2. The measure of the towns for other places | five walks of ten minutes, `au/PLACES_WALKED.md`. Found and cured: **a rider heard his own feet on boards** (already in `cloud-z-p4`); in a village the wind covered 80 of 100 of the murmurs, now 46; a stag roared 8 m off and was not there; drips and lapping softer. The king's hall needs nothing. **No country has a sea; a lake's shore was walked.** The inn's threshold is cured |
| 3. Sounds for what is new | 31 files. Heard in the game: the task card's four, by kind (a row in test_task_card_live), and the barrow king's rest. Waiting for their lanes' calls: 20 for Y's great places (`claude/cloud-au-calls-places` 1561284740, run on a local join with Y's 3322a88881: see below), the dead man alight (CREATURES has it), the blight's pod (DUNGEONS has it) |

**Green on that sha:** people_voice, places_voice, world_audio_bridge, world_sound, mix_desk, voice_conductor, lord_sounds, db_lord_sounds, creature_voices, audio_bank, told_sounds, task_card_live, db_lord_event (50 rows, 28 minutes), db_lord_ship, db_barrow_e2e 14 of 14. **On 208947f340**, which has all but the card's call and four rows of a list: every script loads, deed_sounds, told_in_play, db_lord_roost, valley_site_dungeon_mount, `signal_fit`.
**Data gate: 113 of 116. The three reds are red on `cloud-z-p4` 109accce56 without us too:** `input_lint tests` (INTERFACE's task_card, trade_row and trade_window are raw-key sites it does not expect); `mod_lint parity` and `mod_lint tests` (one cause: `expected.json` is stale, `gen_expected.py` writes it).
**Red by this machine, not by us:** `test_valley_mounts` 111 of 112: a ridden horse's tick 188 us, 210 on the base without us, 100 wanted. `test_folk_voices` "it costs little": 1094 to 2103 us in four runs, 1051 to 1589 on the base in three, 1500 wanted.
**Corrected:** I had put a red row of the mare's breathing down to the machine's load. It was not that: it came with the older base and went with 109accce56.
**The great places' calls, 06:30 UTC:** this branch, Y's 3322a88881 and the calls join without a clash (joined here only to try it, not pushed). `test_place_moments_stage` on the six kinds: 205 of 208, no script error; every new sound is asked for but the hull on the rock, whose ending the stage sets and does not play. The three reds are PS4, the battlefield's cost a frame (439 to 582 us, 400 wanted); red on Y's own lines too (483 and 514). All 449 sound names in the moments' scripts and lists exist.
**Not proved:** that any of it sounds well; a storm, winter, a city, a siege; the wood, the shore and the hall after their cures (reckoned, not walked again). The gate runners have answered two suites of the first request, both green; the last request is open.
**For the lead:** the softer wind is in the towns too. Belorgard walked again with it: nothing against the rule in 2117 looks, the whole 1.9 dB softer than on 31 December (-32.3 LUFS). If the owner's word on the clips is that the towns are right as they were, it goes back by one number (`town` in the winds' `by`, `places.json`).
**For the ear, three minutes:** `au/sheets/task_card.ogg` (14 s), `places_moments.ogg` (70 s), `blight_pod.ogg`, `places/12_hamlet_wind.ogg` (50 s, before and after).
**Next for AU:** the calls for Y when the trees meet; DB's halls with the new lords, walked as the king's was; the owner's word. Nothing else of the last letter is open.

## Now, 31 December: the towns' sound (order of 17:50 UTC)
- 31 December, 17:52 UTC: new session, started. Branch `claude/cloud-au-p4` from `cloud-z-b11` fab4e31a8e.
- 20:05 UTC: built and measured, last suites running; **not READY yet**. Numbers, rule and four clips: `au/TOWNS.md`, `au/sheets/towns/` (24 s each, Belorgard and Evebrook, before and after).
### Letter to Z and the lead, 21:55 UTC: READY for -p4
**`claude/cloud-au-p4` fb7d3828025431107096032ab3a2cdbdb3d3e038**, with `cloud-z-p4` 9581ef603f merged in. `chronicle/`, `gdx/`, `gdx_figure/` untouched by us: no library, no bake. Nothing downloaded, no held or flagged sound touched. Three new loops from our own scripts; our own four town beds, made of throats, are gone. **Nobody has listened to any of it.**
What it does, the numbers and the limits: `au/TOWNS.md`. One new setting, "Voices in Passing" (49 settings now): off, few, many; off by default.
- **Green on the merge 796f4a61ed** (after it only two documents and the walk's own tool changed): every script loads; world_sound, people_voice, places_voice, folk_voices, mix_desk, hero_voice_place, voice_conductor, world_audio_bridge, deed_sounds, told_sounds, caption_places, score_voice, score_in_inn, heard_gauge, m6_integrated, press_every_button, owner_route, l10n_string_table, input_and_prefs_wiring, text_fit_largest: 0 failed, 0 SCRIPT ERROR. Data gate 115 of 116; the red is `mod_lint` (`composer.json`, `ideas.json`), the same on yours, DB brings the rows.
- **Red before us too** (run on fab4e31a8e without us): `test_player_words` PW1, `test_soundscape_integrated` (40 biomes, it counts 37), `test_l10n_pseudo_screens` (talk), one SCRIPT ERROR in `test_pad_reach_all_screens` that exits 0. Not run again on the merge.
- **Not proved:** that it sounds well; a city; a siege; a fight in a town. Changed on purpose for a player: he does not speak his greeting aloud any more unless he asks for voices; workshops and steps are heard from much nearer.
- **Walked since (22:25 UTC), all in `au/TOWNS.md`:** Belorgard again with its people on their way: a made-up voice 100 of 100 of the time before, 16 now; without a body 88 before, none now. Market day, rain and the Flagon from within: nothing without a body, nothing past ten metres; one blemish of 0.3 s at the inn's threshold. The branch's tip d607b19f4922205326a328eaed1a497ba3ca2356 has only that page and the walk's tool on top of the sha above.
- **For the lead:** a market day has no sound of its own in Evebrook, for nowhere do eight stand together; if it should have one, it needs either a lower number or people who gather. The hammer beside the smith is as loud as before.
- **Next for AU:** batch 12 (`claude/cloud-au-b12` 5d78eb86a7) waits as you said; once Z has this, I would bring it onto `cloud-z-p4`'s successor. Nothing else is open here but the owner's word on the clips.

- 21:00 UTC: the lead's letter read (the murmur stays, the cry stays). `cloud-z-p4` 9581ef603f is merged into the branch; its suites and the data gate run now, READY follows with the sha. **A correction to my numbers:** in both Belorgard walks nobody walked (my harness seated its people each second). The hundred per cent and the missing bodies stand, for they came from the bed; Belorgard is walked again, with market day, rain and the inn from within.

## Now, 30 December: sounds for what is new (batch 12)
### Letter to Z and the lead: READY for batch 12
**`claude/cloud-au-b12` 5d78eb86a7e8ba655c0c75d1a982e271be600b8a**, on `cloud-z-b11` 557a9ec356. `chronicle/`, `gdx/`, `gdx_figure/` untouched by us. Nothing downloaded, no held or flagged sound touched; 13 new sounds, all from our own scripts. **Nobody has listened to any of it.**

| The lead's list | Answer |
| --- | --- |
| The Flagon's new hall | its fire was silent and is heard now; steps gave the ground under the boards, now wood, for a hoof as well; a mug for the round, a quill for the guest book. Rain on the roof, the echo, the guests' mugs were right already (measured there). Nobody is drawn eating, so no plates |
| Sitting down and getting up | a bench takes him and lets him go (new); guests near him too; on the ground, cloth and gear |
| Killing and kneeling in town | who is felled cries out, the body is heard as it meets the ground, one witness cries murder, the purse, kneeling and rising |
| Mud | WE's steps stand. New: the pull out of it, for foot and hoof; slush has water in it. **In steady rain, seen from behind, the pull is covered by the rain**; from his own eyes it comes through |
| The falls near and far | crash at the foot, roar far off (the home valley's to 270 m), duller behind a hill, two at most. In the country I looked at there are three falls, not eleven: the eleven were notches in the rock of one |
| Rooms of the barrow, cove and mine (letter of 01:52) | 51 have an air of their own; `au/MOMENTS_TO_BRING.md` for DUNGEONS |
| A test that each event asks for a sound that exists and is loud enough beside music and rain | `tools/audio_audit/heard_beside.py`, 26 rows here, 0 faults, planted faults, in the gate |
| What stood as "by reading only" | `test_told_in_play`, 18 of 18 in the living valley. It found a fault: **a foe's arrow that missed was heard 4 times of 8 from 16 m and never from 3 m**; now 8 and 8 |

**Second branch, with DB's and CREATURES' lords, not before them: `claude/cloud-au-b12-lords` 09d6b7cad9** (on `cloud-db-fall` 6bfb662116). Grit runs where the roof will fall for the whole warning, then the fall; single stones too; a blow that does nothing sounds dead, and no longer like a shield or a wound; the pillar struck, cracking, bursting, torn out; the stunned troll; the leap, the wings, the landing. It also takes in our calls of 23 December for wight, queen and a great beast's fall, which no line had taken. It clashes with `cloud-z-b11` in `living_valley.gd`, `valley_site_dungeons.gd`, `dungeon_bestiary.gd` and the test list; I have not looked into whose lines those are. 13 of 15 suites green; `test_db_lord_event` 44 of 47 (LE5 twice, LE25), the same three without us; `test_hall_sounds` 31 of 33 once, 33 of 33 alone (it waited by frames; mended on the first branch).

**Gates of the first branch.** On the merge 874ef99dc8 (after it only one comment and the fork drift table changed): 18 of 19 suites green, every script loads, 0 SCRIPT ERROR; `signal_fit` and the audio tests green. On the commits just before it, green: all other suites of sound, `test_home_land`, `test_valley_site_dungeon_mount`, `test_puzzle_sounds`, `test_n_own_bar`. The whole data gate on that merge: 114 of 116; the fork drift table is refreshed since and its check green, the other red is `mod_lint`, below.

**Red, and whose:**
- `test_mod_lint` (one row): `themes/fantasy/monsters/light.json` and a `watch.json` stand in no registry of `data/packs/registries.json`. On `cloud-z-b11` without us too: DUNGEONS or CREATURES.
- `test_region_readers` (two rows: animals with the country off; names on the ride): the same on `cloud-z-b11` 2269e25d7b without us, digest for digest.
- **`test_first_evening_keys` FE3, for whoever has that test:** red on our tree five times of five since we merged batch 11's later tips (green before), green on `cloud-z-b11` alone two times of two. I traced both: the test sets him down in the air beside Marta, he falls 1.5 m while the talk opens, and **the lens is set anew during that fall on both trees**; only the moment of the test's look differs (every 20 frames). A cure would be to let him land before E. I left the test alone. FE5 was red once and green after.

**Not proved:** that any of it sounds well; the mix with everything at once; a walk through a composed barrow with its rooms' air; guests who sit down by their own day; a killing in the open street (its cry was called by hand); country with other seeds. Carts are silent on every ground; so are the fires and floors of the other inns, not looked at.
**For the ear, four minutes:** `au/sheets/batch12.ogg` (1:06, from 0:45 as it runs), `au/sheets/batch12_land.ogg` (1:02), `au/sheets/places/11_rooms.ogg` (1:50).
**A note on the gate:** two of our tests waited by frames and came and went with the machine's load; they wait by the clock now.

## Now, 29 December: repairs (this wins over everything below)
### Letter to Z and the lead: READY for batch 11
AU writes only here, so this is the letter.
- **`claude/cloud-au-r29` 3b58f0b445**, on `claude/cloud-z-r29` 4ea721a177 (its tip at the time). It holds all three orders.
- **`claude/cloud-au-r29-bridge` 01a8605cba**: order 1 alone, one commit, one test file, base 72b32358a7. It may go earlier; the other branch has the same change.

`chronicle/` untouched: no DLL, goldens as they were. Nothing new was made, no held or flagged sound touched. **Nobody has listened to anything.**

| Order | Answer |
| --- | --- |
| 1 `test_world_audio_bridge` | **A player hears his parry, his block and his broken guard. The game had no fault, the test's staging had.** Who walks at a man now steps round him; the test's man ended 63 degrees beside the other, a guard covers 60, so the blows went past it as hits, and for the last row the two stood too far apart. They stand face to face again; new rows find him beside, and hold that a guard does not cover the side. 88/0, was 80/5. In a real bout in the valley with the sound on: a parry and two clangs of the shield |
| 2 `test_places_voice` | **Real for a player:** three lands (olive terraces, laurel wood, cactus scrub) sounded like the meadow, larks and cows and all; three dungeon kinds (geode, ziggurat, blight) like a cave. Each has a recipe of its own, from sounds that were there. 35/0; Python suite 404 of 404. Sheet `au/sheets/places/10_late_places.ogg` (1:37) |
| 3 what is silent | `au/SILENT.md`, by weight. 1575 rows, 1575 files: nothing calls a missing file, events were not passed on. The weightiest cured: beasts in dungeon halls had no voice, locks and doors in dungeons, ladders, the torch, blows between others, a foe's arrows. What is left is named there with its reason |

**Gates.** Data gates 110 of 112 on a0ac655efc; the two reds are red on the base without us: `ai_schedules` (inn_tables 12 of 12), `ai_combat` (townsman not known to the reader). On 3b58f0b445 itself: op, signal_fit, public, theme, literal, l10n, fork drift, raw_rng, datalint clean; every script loads; told 24/0 (new, in the list), bridge 88/0, places 35/0, people 90/0, folk 38/0, creatures 18/18, posts 23/23.
On the branch before its last merges, 0 failed: world_sound, mix_desk, score_voice, score_in_inn, caption_places, audio_bank, audio_pack_146, deed_sounds, heard_gauge, voice_conductor, line_climb, puzzle_sounds (new in the list, 3.4 minutes), site_ladders, torch_at_brazier (sound on and off), we_sight and its journey, hunt, needs, land, homes, flagon_own_hall, war_band_journey, battle_rest, combat_feel, ai_round_three, wild_country_encounters, site_dungeons_live.
**Red and known before us:** `test_db_barrow_e2e` BE1, BE2, BE4 (GT8: the country's switch); `test_site_puzzles_by_hand` PH1 plate4 (cut by my clock after PH7; its long rows not run here).
**Not proved:** that any of it sounds well; the core list as a whole. By reading only, no test of the sound itself: a foe's arrow that misses, the alarm bell, his own door and a knock, drinking, eating at the inn, taking up and setting down, the molten floor, a held post's bow.

**For the ear, if the lead has ten minutes:** the sheet above; then a dungeon hall with beasts, a torch lit and put out, a ladder, a locked door.
**For other lanes:** DUNGEONS: the calls for the staged moments wait on `claude/cloud-au-calls-moments`. People: `WorldSound.tell(lv, "death", pos)` rings the bell for a dead townsman; the moment is yours to choose. `claude/cloud-au-r29-more` was a help only and is all in.

## HANDOFF 23 Dec
For whoever takes over with no memory of this session. Nobody has ever listened to any of this: all is measured.

**Branches**
| Branch | Commit | State |
| --- | --- | --- |
| `claude/cloud-au-next` | fac4033cf | **READY, green.** All of AU's sound on `claude/one` 5db69a54a. This is the one to merge; it replaces `cloud-au-all`, `-base`, `-heard`, `-mix`, `-moments`, `-music`, `-people`, `-places`, `-voices`, `-deeds`, which are all in it |
| `claude/cloud-au-calls-*` | nine shas in "The calls, one commit for each lane" | done; one commit for each lane to cherry-pick; its known reds stand in the table. The same names without `-2` (trees, horse, stuck, ladders, beasts) are old: leave them |
| `claude/cloud-au-day` | ece3c6c12, moving | **in work**: the square, a wood and a dungeon over a day; not merged. Clashes with `cloud-au-next` in `sound_facts.gd` and `tests/places_agree.json` |
| `claude/cloud-au-creatures` | 4120d22b2 | done; already in `claude/prod-roost-beast` |
| `claude/cloud-au-deeds-022` | a0091b92a | a help only: the deeds on the older base 022f03905, for lanes that still stand there |

**Next three steps**
1. Finish `cloud-au-day` (its state and commands: `docs/cloud/au/THREE_PLACES.md` on that branch), merge it into `cloud-au-next`, run the sound's suites and the data gates, call it READY.
2. When a lane's branch (trees, horse, puzzles, moments, light, motion, creatures) goes to the trunk, see that its call commit goes with it, then play the thing once with the sound on.
3. Have the lead listen: `au/sheets/a_day_with_closed_eyes.ogg` first, then `voices/peoples`, `music/7_ballads`, `deeds`, `moments_4`. Change the recipes by what the ear says.

**What proves what**
- Levels, clicks, loops of every made file: `python3 -B tools/audio_synth/level_audit.py`. The counts of files: `tools/audio_audit/tests` (each manifest's number stands in `SIBLINGS`).
- Decisions of the layers: `test_world_sound`, `test_places_voice`, `test_people_voice`, `test_folk_voices`, `test_score_voice`, `test_mix_desk`, `test_deed_sounds`. The inn and the Vault: `test_score_in_inn`, `test_score_in_vault`. Captions: `test_caption_places`.
- What a real session plays: `REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/heard_session.gd -- scen=day rec=1 out=DIR`, then `python3 tools/audio_synth/play_sheet.py DIR`.

**Known red, not ours:** `test_ai_round_three` R3-PERF-02 (p95 4.3 ms on the trunk alike, limit 4), `test_esc_takes_the_top` ET5 (with Z), `test_n_siege_look_e2e` (N), `test_defeat_frame` DF3 and `test_valley_mounts` PERF on a cloud machine; on the lanes' tips what the calls' table names.

**Decisions and traps**
- Headless the world's sound is OFF; only `REALM_WORLD_SOUND=1` turns it on. A green suite without it says nothing about sound.
- The 71 flagged and the held sounds are never touched: quiet or loud old files are set right by a table of trims (`data/audio/mix.json`), new ones lie beside them.
- A cue without a file is made by formula on the main thread, 9 to 24 ms: every new cue needs its file and its manifest.
- The bank's pool plays a loop once. A loop needs `LoopVoice` (its own player, 40 ms to end).
- New data files must be named in `data/packs/registries.json`, or `mod_lint tests` is red. A new sound file must stand in `game/tools/audio/file_levels.json`.
- No text in `data/` may hold a key's name: the note F5 is written f5.
- A bank let go while it still reads hung the game; `clear_cache()` waits now. Keep that.
- 15 GB hold three engines at most, the inn over the valley takes 4.3 GB. Exit 137 is no result: run it again.

**We wait for:** the lead's ear; Z to take `cloud-au-next`; the lanes to take their commits. For N, creatures, T and QA one line each stands in the log at 17:50 UTC.

## Now
| Part | Branch | Commit | State | Gates | What the PC must hear or look at |
| --- | --- | --- | --- | --- | --- |
| Common ground: SoundFacts, WorldSound, au_kit | `claude/cloud-au-base` | pushed | works in the real valley | test_world_sound 9/0, audio_audit 20, kit 6 | - |
| 1 What is heard | in `claude/cloud-au-all` | see below | done: `au/HEARD.md`, third version, before and after, all from recordings | test_heard_gauge, test_play_sheet, test_heard_files | **`au/sheets/a_day_with_closed_eyes.ogg`, 2:41: begin here** |
| 2 Places | `claude/cloud-au-places` | 48780db15 | 314 files, 11.4 MB; work going on | test_places_voice 29/0 | sheets to come |
| 3 People and events; SP's A64 (surface cues 26 of 26) | `claude/cloud-au-people` | f65bc3a03 | done; not heard; weddings, funerals, council, real battles only with made-up inputs | test_people_voice 84/0, sounds 14, audio_audit 21, older suites green, live valley 0 SCRIPT ERROR | `au/sheets/people/`: steps, blows, doors_and_tools, bells_horns_crowds, surfaces_breaking_burning |
| 4 Music: 32 pieces from one motif, ten peoples, tavern players | `claude/cloud-au-music` | 64caa69c6 | done; not heard; fight, death, feast, council not yet met in the live valley | test_score_voice 79/0, score_in_inn 8/0, music tests 128, m14 235/0 | `au/sheets/music/` 1 to 6; in play: does a cut into a fight click, are the pauses right |
| 5 Mix: room for speech and danger, limiter, voices, walls; recorder of the mixer's output | `claude/cloud-au-mix` | on claude/one ad69750d3 | first version, runs in the valley | test_mix_desk 24/0 (2.7 us a frame), the four older audio suites 0 failed, level_audit, op_lint, signal_fit, bus and public lint clean | nothing alone: its sheet comes with the other lanes |
| Moments of the dungeon kinds (inbox 00:50) | `claude/cloud-au-moments` | 4784bbc17 | 13 cues made; not yet played in the game's own moment | level_audit 13/0, audio_audit tests green | `au/sheets/moments.ogg`, 1:27; seconds in `moments.md` |
| Captions (inbox 06:45 ET) | in `claude/cloud-au-all` | see below | done: sounds lower left on the bars, on the onboarding card while one is up; spoken lines in the centre, one line at every size of text | test_caption_places 117/0 (16:9 and 21:9, text 1.0, 1.25, 1.75), test_hud_layout, test_ui_safe_zone, test_phase_r0_ui_triage | both places at 1920x1080 and 2560x1080; see the note below |
| **Join on the newest line** | `claude/cloud-au-next` | fac4033cf | **READY**, on `claude/one` 5db69a54a: all of `cloud-au-all`, the voices, ballads, fight by peril, a year for every land, the deeds. Supersedes `cloud-au-all` 7a77aed36 and aaa901c23. `chronicle/` untouched: no DLL, goldens as they were | data gates 102/102 (before the last mend; op_lint and signal_fit again after it), test_every_script_loads, test_home_land and 24 suites of sound, home, inn and HUD 0 failed, 0 SCRIPT ERROR. Red on the trunk alike: `test_ai_round_three` R3-PERF-02 | first `au/sheets/a_day_with_closed_eyes.ogg`, then `voices/peoples`, `music/7_ballads`, `deeds` |
| Lead's order 10:55 ET, 1: sounds for the PC lanes' work | sounds: `claude/cloud-au-deeds` (in the join); calls: below, "The calls, one commit for each lane" | ea1f8b274 | done; not heard: 56 sounds of deeds, 15 more of dungeon moments | test_deed_sounds 17/0, level_audit 0 errors | `au/sheets/deeds`, `au/sheets/moments_4`; then each deed in play |
| Order 2: the ledger's sound and music rows | `claude/cloud-au-voices` | 1057a7cc9 | done; not heard. A66 voices of eleven peoples, A67 sung ballads and a fight that grows with the peril, V32 all 37 lands by hour and season (`au/BEDS.md`), G026 the song's words under the singer; the rest stood already (`au/LEDGER_ROWS.md`) | test_folk_voices 38/0, test_score_voice 145/0, live_voices 0 failed; `test_ai_round_three` R3-PERF-02 red twice, compared with `claude/one` now | `au/sheets/voices/peoples` and `persons`, `music/7_ballads`, `8_fight_by_peril`, `9_lands`, `places/9_year` |
| Order 3: three places over a day | `claude/cloud-au-day` | 6f7bad0b3 | rule written before measuring; measuring now | - | sheet to come |
| **All of it joined** | `claude/cloud-au-all` | 7a77aed36 | **READY**, on `claude/one` 022f03905 (its newest) | below, "READY" | first `au/sheets/a_day_with_closed_eyes.ogg`; then the Vault, a fight, a siege, captions |

### READY: `claude/cloud-au-all` 7a77aed36
It holds every lane above: base, places, people, music, mix, moments. `chronicle/` is not touched: no DLL to rebuild, goldens as they were. No file of the owner's held folders or of the older sounds was changed; only new ones beside them.
| Gate | Result |
| --- | --- |
| Data gates | 102/102, run while the last mends went in; op_lint, signal_fit, public_lint, audio_bus_lint, level_audit and the audio pytest suites again on eda3b5e6d. After that only new sounds: level_audit and audio_audit on 7a77aed36 |
| The five Python checks of the CI list | ok |
| The sound's own suites, captions and HUD (18) | 0 failed |
| Played with the sound on (the CI runs them without) | walked siege, Vault journey and hero, site dungeon, a night at the Flagon, bout and guard, road life, family, wayside, barrow fire, quick load, two-slot soak, settlement start: 0 failed, 0 SCRIPT ERROR |
| Recordings of eleven sessions | no click, never two musics but for the 0.2 s of a cut, no caption without its sound |

**Red, and red without this work too:** `test_n_siege_look_e2e` ("what people say in the street is of the siege") fails on `claude/one` alike: for lane N. `test_defeat_frame` DF3: 128 ms here, 132 ms on `claude/one`, limit 100, on this machine. `test_valley_mounts` PERF: 197 us with the sound off, limit 100; a hoof's cue costs 127 us without and 130 us with this work. The last two want the PC.
**Not proved:** that any of it sounds well. That a wedding, a burial or a council is heard in play. The core list as a whole (404 suites) was not run, only those named here. The cues for dungeon moments, puzzles, lords and the torch have not been played by the game: their callers are on other branches.

**Puzzles by hand (inbox, `claude/prod-puzzles-by-hand`): all fourteen keys made**, sheet `au/sheets/puzzles_by_hand.ogg` (0:49), 1.0 and 0 dB: `bell` hand_bell (bears 0.6 to 1.7), `fire` hand_fire, `out` hand_out, `grind` hand_grind, `metal` hand_metal, `wood` hand_wood, `water` hand_water, `lift` hand_lift, `bones` hand_bones, `plate` hand_plate, `darts` hand_darts, `scrape` hand_scrape, `solved` hand_solved, `no` hand_no. grind, scrape and lift pick one of three by the base name; metal, wood and plate one of two.

### The calls, one commit for each lane (order 1)
The things that call are on the lanes' own branches, not on the trunk, so each lane takes ONE commit: `git cherry-pick <sha>` on its own line, once that line has `claude/cloud-au-next` or `claude/cloud-au-deeds`. Each branch stood on the lane's newest tip of 23 December, about 17:30 UTC; each commit holds the data rows, the call lines and a test with a planted fault.
| Lane | Commit (branch `claude/cloud-au-calls-...`) | What is heard | Test |
| --- | --- | --- | --- |
| weapons, trees | 97ed765a4 (`trees-2`) | the axe in green wood, the creak, the going that ends as it lands, the crash, a length taken | test_tree_felling 25 of 27; the two reds are there without it too. **That test is not in the CI list** |
| weapons, horse | 5b09c62e0 (`horse-2`) | teeth in hide, her cry, her scream as she throws him, his fall, her flight | 22/0 |
| weapons, stoop | 1b15a0d85 (`stuck-2`) | a blow going into the ground and drawn out | 9/0 |
| creatures | d07ca58f1 (`beasts-2`) | a great beast's fall, both lords' bodies, the beasts of a site's halls | 28/0, on made-up records, not in a live hall |
| dungeons, puzzles | 182ed44f7 (`puzzles`) | scale, wheel, lever, key, peg, needle, bolt, bell, pipe, glass | test_puzzle_sounds 5/0; test_site_puzzles_by_hand not run whole |
| dungeons, moments | e9ed5b5a7 (`moments`) | twenty kinds with their own sounds, the spire's rings as a loop | 107/2, the two mended and run alone; the spire is green with one seed, red with two, see below |
| dungeons, light | 44ffb9626 (`light`) | torch taken, burning, sinking, dying; the lantern's door | 9/0 |
| dungeons, ladders | dcf7410c3 (`ladders-2`) | each rung in iron or wood, a slide | LC5, LA5, LA6 red without it too |
| motion | 747e23c2b (`motion`) | the same on the swim branch; **shoves need no call: the bridge hears them itself** | line_climb green; SV5 of test_shove_jump red, the same without it (the shield's face) |

Faults of others that these commits mend: a tree and a door groaned like a dying man at the last blow; the director never heard beasts in a site's halls; the lamps of library and fey hollow never sounded (a comparison in 32 bits). Lints red on lines not ours: trees op_lint, theme, saves, fork drift; stoop signal_fit `site_trophy.gd:104` and two copy_write; moments SAVES.md for `site_dungeon_save.gd`; beasts theme, datalint R108, fork drift (this one perhaps through our new file).

### To the dungeons lane: how to take the thirteen
`claude/cloud-au-moments` sits on `claude/one` + the mix lane. LivingValley takes in `game/audio/moment_sounds.json`, so the base names `stone_drop` and `rubble_pull` pick a variant. Made at their true pitch and loudness, so the rows become:
mine `"warn": ["gallery_groan", 1.0, 0.0], "fall": ["gallery_fall", 1.0, 0.0], "stone": ["stone_drop", 1.0, 0.0], "dig": ["rubble_pull", 1.0, 0.0]`; barrow `"warn": ["crew_lift", 1.0, 0.0], "rise": ["crew_over", 1.0, 0.0]`; cove `"warn": ["tide_turn", 1.0, 0.0], "rise": ["tide_rise", 1.0, 0.0], "creak": ["hull_lift", 1.0, 0.0]`.
Two things on your branch: test MO1 knows only `sounds.json`; let it read `moment_sounds.json` as well, and a base name without its number. And SiteStage hands the cue straight to the bank: a name without a file is then made by ProceduralFoley on the main thread, it does not fall back to the borrowed cue by itself.
**Second batch (inbox 07:15 UTC): all fifteen are on `claude/cloud-au-all` d24c45fd2**, with exactly the names asked for, level_audit 15/0, sheet `au/sheets/moments_2.ogg` (0:42). Every row 1.0, 0 dB; `wick_out` by its base name picks a variant. `men_called` needs nothing else beside it: the answer from the next room is in the file. The torch in the hand: send the rows when `claude/prod-light` stands.

**Third batch (inbox 07:55 ET): all seven are on `claude/cloud-au-all` 80fb9ff3a**, names as asked, 1.0 and 0 dB, level_audit 7/0, sheet `au/sheets/moments_3.ogg` (0:39). `orrery_turns` goes round in 17.9 s, not 6: a tick that comes back every six seconds is awaited. It is a loop: take its stream on a player of your own, as said under "two lords".

### To the creatures lane: two lords (inbox of 23 December)
On `claude/cloud-au-all` 5d655718b, sheet `au/sheets/lords_and_torch.ogg` (1:02), all mono, made at their true pitch and loudness (1.0, 0 dB), heard to 34 m.
| Cue | When | Length |
| --- | --- | --- |
| `wight_arm_breaks` | with the crack's beginning; the report falls 0.66 s after, the pieces from 0.93 s | 2.1 s |
| `wight_open` (loop) | from the break until `mend` begins | 6.9 s round |
| `wight_mends` | at `mend.open`; the hand is set down at 0.86 s of 1.05 | 1.05 s |
| `wight_creak` (picks 1 to 4) | outside the fight, on a step now and then | 0.8 s |
| `queen_hum` (loop) | under everything she does | 8.3 s round |
| `queen_wings_last` | after the hum has stopped at `dead` | 5.4 s |
The bank's pool plays a loop once and nobody can stop it there. For the two loops take `sound_bank.resolve_stream_info(&"queen_hum")["stream"]` on an AudioStreamPlayer3D of your own at her body, bus SFX, and end it over 40 ms: cut in one frame it clicks. Not yet played by a lord: nothing asks for them so far.

### To the dungeons lane: the torch in the hand (`claude/prod-light`)
Same commit and sheet: `torch_takes` 1.3 s, `torch_burns` loop 9.1 s, `torch_gutters` loop 7.7 s (the last eighth, where the light sinks), `torch_dies` 0.7 s. Loops as above, at `CarriedLight.flame_at`. For a torch only: a lantern has no such sound.

## Found on the first reading (code, not yet a run)
- In play the rain, storm, blizzard, sandstorm, crickets and dawn chorus layers are made and then muted (`suppress_procedural_audio_in_live_play = true`, set by LivingValley). Rain and storm make no sound.
- One bed a biome family plays day and night, in every weather, at the same loudness.
- (Corrected by measurement: the biome beds, though MP3, have no gap at their joint; Godot cuts the encoder's padding. A joint is heard in amb_tunnel, amb_hall, rat_nest and the four themes. See `au/HEARD.md`.)

## The owner decides
Nothing about sound from outside: none was needed. For the lead: a spoken line in the bottom centre stands before the hero's shins at the usual boom, and before his body with the wheel at its nearest or the bow drawn (log, 12:08). Is that right, or shall speech move as well?

## Log
- 2026-12-23 05:25 UTC: started; brief, plan and inbox read; toolchain building.
- 05:40 UTC: toolchain built without errors. The older 252 sounds measured (`au/OLD_LEVELS.md`): 52 outside the plan, among them loops with a jump of 11 to 24 dB at the joint (snore, goblin_prayer, fire_torch, talk_murmur). First recording from the real valley's mixer: the village at noon -36 dB RMS, **rain in the open -45 dB**: rain is silent today, confirmed by measurement.
- 05:58 UTC: inbox of 00:50 ET read; the thirteen sounds made and pushed. Mix: a loop begun in the pool now ends by itself (a burning house took all 32 players within 75 s, `au/HEARD.md` fault 1).
- 07:00 UTC: music and people have reported; the join of all lanes is being tested. 1,049 made sounds, 30.6 MB, none outside the plan of loudness.
- 07:10 UTC (container clock): second batch of moments made. The inn and the Vault have the people's layer and the mix as well (test_score_in_inn 10/0, test_vault_fight 19/0 with and without).
- 10:05 UTC: a new session takes over from `claude/cloud-au-all` 08c8bc632 (the last push was 07:25). Toolchain building. Next: the gates on the joined branch, HEARD.md a third time on the joined line (barrow, ride, fight, siege, biomes, cost), a walk with closed eyes from the real mixer.
- 11:22 UTC: toolchain 31 min. On the join: data gates 102/102 (in two runs: my time limit cut the first at 78), the eleven sound suites 0 failed. The finished world was then recorded from the mixer, scene by scene, and that found what the suites could not. **A correction to this file: the Vault was not done.** Mended on `claude/cloud-au-all`, each with a test and a planted fault:
  - The Vault played its older music and a meadow with songbirds under the score, -14.7 LUFS in all: it keeps its HUD as `vault_hud`, which the score did not know. Now one music, -24.7 LUFS. It had no sound bridge either: his steps and blows there reached nobody.
  - The hero's own voice stood at the world's origin (a 3D player under a plain Node), 190 m from a fight at the crag. The same for his shift at the forge, the saw and the scythe.
  - A tree's crown counted as a roof: under trees the world went dull and a timber room creaked. The barrow's stone mouth had the same timber.
  - Captions told of drips, thunder and crickets nobody heard; now only of what sounds.
  - Older files lay up to 65 dB apart and were all played alike (a coin 6 dB over a sword's blow): a table of trims, the files untouched.
  - Water and skeleton cues had no file and were made in the frame that asked, 13 to 24 ms: thirteen sounds made. None is left.
  The recordings run again on the mended line; HEARD.md's third version and a sheet of a day follow.
- 12:08 UTC: **Captions, by the lead's order of 06:45 ET.** A sound's caption covers no part of the hero or of a foe 1.2 to 4 m before him in any pose, also with the bow drawn and the wheel at its nearest. A spoken line covers neither above the knee at the usual boom of 4 m, standing and locked on. Not more: the lens looks 0.1 rad up, so his shins stand where the centre line is, and with the wheel at 2 m or the bow drawn his body fills the lower middle. If that is to go too, the spoken line needs another place than the bottom centre: the lead decides.
- 12:08 UTC: recorded again on the mended line, all scenes: no click, no two musics, no caption without its sound. The siege is now recorded in a town that is really besieged. More mended on the way: 76 older cues trimmed by a table; birds are silent before a besieging host; the night quieter than the day; the inn murmurs by the number of its guests; trees and the unseen walls of the open country are no room.
- 12:12 UTC: the two lords and the torch made (5d655718b), level_audit 13/0; the last gates still run.
- 13:56 UTC: the last gates are in: READY, above. The mix desk cost 142 us for every sound that began, now next to nothing. Seven more moments and the puzzles' fourteen keys made on the way.
- 14:01 UTC: 38 animal calls judged for the creatures lane: `au/ANIMALS.md`; 18 made again on `claude/cloud-au-creatures` 4120d22b2, above `claude/prod-roost-beast`: take it from there, it is not in `claude/cloud-au-all`.
- 16:05 UTC: a new session takes over; the lead's order of 10:55 ET read. Three helpers at its three points; the join on the newest `claude/one` stands as `claude/cloud-au-next`. Toolchain building (Godot's download answered 502 once, then came; checksum right).
- 16:42 UTC: the join's gates are in (table). It merges without conflict into `cloud-z-next5` dc37a34a0's line and `pc-playtest3` as well (tried with merge-tree, not run).
- 16:50 UTC: **READY: `claude/cloud-au-next` aaa901c23**, on `claude/one` 818bd4e47. `test_flagon_door` 13/0 (killed twice before for want of memory: the inn over the valley takes 4.3 GB). Not proved as before: nobody has listened; the core list as a whole was not run; the played sessions with sound on were not repeated on this join.
- 17:50 UTC: order 2 done on its own branch, being joined into `claude/cloud-au-next`. For other lanes, not touched by us:
  - N (A108, the barrel is silent): at the set's start `(WorldSound.of(lv).layer(&"score") as ScoreVoice).players.add("hero", look)`, where `look` answers `{"pos": Vector3, "plays": true}`; at its end `.players.drop("hero")`. Check both for null.
  - Creatures (A46): `sound_bank.play_3d(&"dog_bark", dog_pos)` when a dog sees a thief.
  - T (A90): CREDITS section 5 is wrong about sound; the true text stands in `au/LEDGER_ROWS.md`.
  - QA (G026): end one story, then stand before the singer on the green; a young world has no songs, so we have not met it.
- 18:20 UTC: voices and deeds joined into `claude/cloud-au-next` b9c18c85e; its gates run again. **Until they are in, aaa901c23 is the READY one.** Mended on the way: two data files unknown to the packs, two notes of music that the key lint took for a key. `test_ai_round_three` R3-PERF-02 is red on `claude/one` alike here (p95 4.30 ms without this work, 4.25 with it; limit 4).
- 18:56 UTC: inbox of 13:18 ET read. **`claude/cloud-au-next` cf093f63a stands on the new trunk, `claude/one` 5db69a54a**, with voices and deeds: data gates 102/102, test_every_script_loads and 20 more suites 0 failed; the last eight run again. Not yet called READY.
  - A fault of ours found by it and mended: since the deeds came in, a scene's bridge starts a reader of 56 files; a bank let go before it was done hung or fell over (`test_audio_pack_146`). `clear_cache()` now waits for the reader; a row in `test_audio_bank`, its planted fault caught.
  - For whoever minds leaks at exit: `load()` on a worker leaves one small object per file until the end (56 here, 299 on the trunk before us). It is the engine's: a bare script of ten lines shows it.
- 19:15 UTC: order 1 done: sounds in the join, calls as one commit for each lane (table above). Two reds without a comparison are being compared.
- 19:16 UTC: **READY: `claude/cloud-au-next` cf093f63a.** Not proved: that any of it sounds well; other towns' voices and players in the live valley (made-up inputs only); a song's words in play; the core list as a whole; `test_out_of_the_water` (not in the list, not run; we move no ground).
- 19:22 UTC: the two reds compared on the lanes' own tips. SV5 (motion): the same without our commit. **Dungeons, the spire with `--only=spire --seeds=2`, red without our commit too:** MO2, rooms of level 2 out of reach (`UNREACHABLE_ROOM:L2R00` to `R02`); MO13, after a load the great rings do not turn (0.00 rad in half a second) and the hidden way, once open, is shut again, its name being empty after `secret:`. Our row MO15 is red there with them: rings that stand still are not heard.
- 19:30 UTC: the lead's handoff order read (14:30 ET): all is pushed, the section "HANDOFF 23 Dec" stands at the top.
- 20:00 UTC: **`claude/cloud-au-next` is now fac4033cf** (three small mends above cf093f63a; bridge 85/0, mix desk, gauge, the three sound lints clean; the data gates as a whole were not repeated). Real sessions recorded once more on the joined line, sound on: a night, a fight, the inn, the Vault, a siege: 0 SCRIPT ERROR, no click. In them found and mended:
  - Each time he entered the inn he was let down a few centimetres and landed with a thump, the loudest sound of the whole house (-6.1 dB peak, now -16.3). Who is only set down makes no sound of landing any more.
  - The recorder stood before the limiter, so the numbers of a siege in `HEARD.md` (0.1 dB) were of what goes in. Behind it: the assault -20.9 LUFS, peak -1.9 dB true, no sample over -2.00.
  - In `HEARD.md` "the common room" while standing is the passage where he comes in: -35.9 LUFS; the room itself, walking, -27.7.
- 2026-12-30 UTC: the three orders of 29 December done, READY 3b58f0b445 (table at the top). Taken in on the way: our own commits of 23 December for ladders and puzzles, which no base had ever held.
