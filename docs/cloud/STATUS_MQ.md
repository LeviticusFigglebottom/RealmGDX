# STATUS MQ (cloud lead MQ: the story engine and the major quest lines)

## READY for the playtest: the memory of autosaves

**`claude/cloud-mq-save-memory` = `edfe3f036173bb3ab5e8b895c7c839834d78bf3b`** (`claude/trial-stage3` 4822f529 + my commits + `claude/trial-s4b`
12539b2e; the suites ran on `774f193c`, the head adds only a line to a measuring tool). All commits together: the
launcher change is proved. No `chronicle/`, `gdx*`, `schema.json` change of mine; the save's bytes are the same.

**Who held it (by us, not by the allocator), each named by letting it go and measuring:**

1. `LivingValley.last_autosave_result` kept the last save whole, decoded; 2. `SaveGame._memo` kept the last file read,
   decoded (the ring's check of its own files filled it at every save). 37 MB each at home, **490 MB each in "A Land at War"**
   (file 57 MB, 47 MB of it 8,243 quests of the quest director). Once and then flat, as the owner of the numbers saw it:
   +490 after the first save, +490 after the second.
3. On top, up to 1 GB of passing copies a save, on whichever worker ran it: the process grew by 0.7 to 1 GB a save.
4. After F9 **the whole old world stayed, every time** (Chronicle, sims): pages of the player screens nobody has opened yet
   kept every bind ever made for them. The title and the launcher kept the first world as well.

**One sitting: six rests, then F5 + F9 three times** (New Journey by the title's buttons, country off, saves behind play, Linux
headless; static = the engine's count, process = VmRSS; video 0 headless; `tests/saves/probe_save_memory.gd -- kind=sitting [exp=war]`):

| World | | start | after 6 rests | after 3 loads |
| --- | --- | --- | --- | --- |
| home valley, before (`trial-s4b`) | static / process MB | 1162 / 2390 | 1274 / 2756 | 1323 / 2891 |
| home valley, after | static / process MB | 1162 / 2343 | **1165 / 2382** | 1196 / 2695 |
| A Land at War, before (`trial-s4b`, the same mode) | static / process MB | 1364 / 2602 | after two: 2833 / 5615, stopped there by me (the machine has 16 GB for all) | not run |
| A Land at War, after | static / process MB | 1364 / 2596 | **1369 / 2794** (flat from the first) | 1759 / 4387 |

Ten saves by the clock and ten minutes standing still at home, after: 1088 -> 1091 -> 1094 MB static, process flat at 2236.
The main thread is held no longer (home 0.2 to 0.5 s headless, as before; at war 1.5 to 5 s, where a save not behind play held it 46 and 63 s).
On `trial-stage3` with saves not behind play the old build passed 7.3 GB in its third rest.

**Proof on the merge:** `test_save_memory` 6/6 (new, in CI: seven autosaves add at most 8 MB, with three F5 at most 40; planted: one
save kept decoded = 87 MB; after F9 nothing of the old world is left, planted: a call that keeps its Chronicle),
`test_save_behind_play` 28/28, `test_valley_save_behind_play` 4/4, `test_save_released_formats` 50/50,
`test_save_scale_recovery_and_migration` 24/24, `test_step0_core` 509/509, `test_valley_extended_wiring_save` 20/20,
`test_m6_integrated` 19052/0, `test_launcher` 32/32, `test_flagon_door` 13/13, player screens 34/34, 19/19, 27/27. op_lint 0 open,
public_lint 0, raw_rng 0, theme_lint 0 T01, l10n 0/0, fork_drift fresh.

**The signal 11.** Not reproduced. A crash on a background thread is what your op_lint describes (two workers at the same new
operator jump to address 0), and the cloud tree it happened on (`cloud-mq-next`) has no op_lint yet; I think that was it, unproved. One crash I
did find is a test's own: the child of `test_save_behind_play` left a call in a static at exit and aborted every time (60 of 60),
sometimes hanging for good; cured (0 of 40).

**What is not proved, and what to know:**
- Nothing on Windows or a GPU. The Windows heap has no per-thread arenas, so the process numbers will differ; the static ones should not.
- The check after a write (and of the ring and the `.bak`) now reads every length, flag, version and CRC but **no longer decodes the
  JSON**; a load still does. It would no longer notice our own encoder writing bad JSON (28 encoder checks guard that).
- A load at war still adds 160 to 390 MB (once, not per load) and passes 4.4 GB for the process.
- "before" at war: two rests only (stopped in the third, which peaked at 9.5 GB), and no loads; the static figure had stopped growing after the second save in every other run.
- `test_playable_world_wiring` fails 1 of 24 (the hamlet's name on the calendar) without my commits too (measured on `trial-stage3` and on my branch before the merge; not run again on the merge).
- `save_audit --check` names 3 rows (`face_dump.gd`, `region_tour.gd`, `head_stage.gd`), none mine.
- For the perf lane: the player screens are never built behind play (`_sync_visibility` stops `_process` while they are
  closed, so `prebuild_step` never runs): the first opening builds them. Left alone.
- Worth a look later: 8,243 quests in a war world's quest director make 83 % of its save.

## READY FOR TRIAL: `claude/cloud-mq-flagon-night` = `c43a7e108a5b1666416477560b4fbed2c2c231c7`

One commit on `trial-s4b` 1a3250cd2.
- **A night taken at the Flagon's door now counts as reaching her door, her welcome and the night.** On 1a3250cd2 I could **not** reproduce "go into the Flagon and be welcomed" the next morning: since
  `eea633c0` the card already goes on to the market there. What was left of it, and is mended: the journal closed both steps with "The first evening went another way".
  If QA still sees the old card on 1a3250cd2 or later, I need the way they got there.
- **Marta.** Next day her first words were "Hold on, I know your face well enough..." to a man who had slept in her house. Now she speaks of the night, once, whatever is between them; and after a load, or in the
  village after a talk in the Flagon, she knows whom she has spoken with (she used to find him out anew each time). Her words are in `orientation.json`, `marta_first_words`.
- A bed elsewhere stays only a night: her welcome is passed over, not done, and she greets a stranger.
- `test_flagon_night_counts` 5/5 (new, in CI): E at the door, "Sleep" on the card, F5 and F9 by keys, the title and Continue; planted: the call as it was. The talks are opened by the program, not by walking to her.
- Also green on it: card height 5/5, first ten minutes 9/9, orientation line 25, never sticks 6, save and slots 11, moves on 4, live 16, Marta's room 5, flagon door 13, key as told 8; public_lint, theme_lint, op_lint, l10n clean.
- Touched beyond `valley_orientation.gd`, because her lines are spoken there: one call each in `valley_talk.gd` and `inn_evening.gd`. `leave_question.gd` and its test are untouched.

## READY for the playtest: `claude/cloud-mq-pt3` = `e62e09efbffc746c5479b0cfaaac39edd8bce0ac`

Two commits on `trial-s4b` f19a6d396 (your orders of 17:50 ET).

1. **The card's height** (the head). Not one step's text: of the five beats and five notes eight were over 220 (224 to 280), and the **guided road's own steps,
   which the red test does not look at, were 280 to 364 px**, the barrow's worst. Now every one is 188 to 216: short words of its own on the card (the journal keeps the full
   ones), the yard's lesson in the title ("Ser Aldric's Yard · Parry 0/2", also on the folded line in a fight), no checklist beside a hint that says the same, and a text that is still too
   long gives up whole sentences from its end. The limit is not raised. New: `test_onboarding_card_height` 5/5 (104 cards: every step, way to fight and reason to have come; planted: the full words are 328).
   `test_live_play_fixes_b`: ONBOARD green; **one other red stays, ARCH (162 mesh surfaces, 120 allowed), not mine.** What is lost: a sentence or two of the lessons' and steps' colour on the card.
2. **Withdrawn by you at 18:29 ET: leave `416403694` out, take only the head** (they touch no common file but the CI list). It was: **the vault's words**: "Your journey is kept from the hour you set out. If you leave now, what you found here stays here."

On the head: leaving 11/11, orientation line 25/25 and live 16/16. Before the cherry-pick, same words: HUD layout 124, ten screens 19/19, extra screens 27/27, config wave 7b 33/33.
`test_player_words` 10/11: PW3 names seven "Quick Slot" labels in the settings' controls page, not mine. Measured headless, no frame taken.

## READY one by one: `claude/cloud-mq-pt2` (repairs of AUDIT_PLAYTEST_2)

| Row | Commit | State |
| --- | --- | --- |
| The first day's card that sticks | `eea633c0e2282e72645f6c6e89a6dd8b2262a091` | **READY** |
| Health, stamina and the minute in the save | `0b3fd2555f0add18be4663be66ce26354a8dc15d` | **READY** |
| Leaving asks; F5 and F9 over a talk or a page | `5d1dac5a3b2e8272e9ced9cb83c06b8ca4a5e6e4` | **READY** |
| The card folds in a fight | `3211ac07064c6fddb9cc815abbf83dba4cc613f8` (needs the row above) | **READY** |
| Marta's word about the room | `3be6991f7b739c8cfc24ec69070494f953ed21de` = the branch's head | **READY** |

After `0b3fd2555` the branch merges `trial-s4b` 01d7fb858 and `cloud-t-pt2` fba72219c (your 950e90a47 was not on GitHub yet); one conflict solved by hand, in `scene_pause_menu.gd`. `878695d2` mends what op_lint says of T's `dungeon.gd` (a lambda that outlives its scene).

**The card.** A deed counts whenever it is done and is kept for its step. Reach the Flagon, be welcomed, sleep are passed over once
a night was slept anywhere, or at nine the next morning without one; the yard once the crag is cleared, the road once the barrow is reached. A
passed step is closed in the journal and pays its gift. **My reading of your "a later step's deed done": only a deed that makes the earlier step idle passes it.** Grain bought or a bout won on the first
evening does not send him past the inn, and the horse stays to be earned; each is remembered, and what is left can be done on any day.
Tests: 112 pairs in the wrong order (28 pairs, 4 ways to fight), the old rule planted (stuck in all 112), an old save with the card stuck (the state rebuilt from QA's words, not
QA's own file), the walked valley; it fails with the cure out. `test_orientation_line` OL03 used the crag for "does nothing": it now uses the horse, since the crag passes the yard.

**The save.** F5 at 23 health and 18:41, F9 or Continue: 23 and 18:41, and the Chronicle's next hour still comes at 19:00. Saved beaten: up at 40.
A save without the fields loads as before. Suites: released formats 50/50, save behind play 28/28 and 4/4, living clock 21 and 11, region safety 83, entrances 35, ws7 economy.

**Leaving.** Return to Title and Quit to Desktop ask in the valley, the vault and the Flagon: "The last 21 minutes of play are not saved. If you leave now, it
is gone." Save and leave / Leave / Stay (Esc is Stay). Just saved: no question. A save that fails says so and he stays; the menus said "recorded" even when it was not, and no longer do.
The vault keeps no save, so there it is Leave or Stay. F5 over a talk or a page saves and says so over the page; F9 says "Close this first".
Not covered: the window's own close button, and F5/F9 in the vault; Ironman's "Save and leave" (it writes the journey's one save) is written but not tested.

**The card in a fight** folds to "Dusk on the Meadow Road · 1 of 8", also in Ser Aldric's bout, and stays folded; a step begun in the fight is shown after it.
"When he asks for it" is the journal (J), which has the step in full: there is no key that unfolds the card itself.

**Marta.** Inside the Flagon and in the village: "Have you a room for the night?" She names price and hour; "I'll take it" is the night, taken inside he comes out
at the door at seven. With too light a purse she says so. The card's hint sends him to her.

**Suites.** On the head `3be6991f`: flagon door 13/13, key as told 8/8, Esc takes the top 105/105. On the same code before it was split into commits: leaving 11/11, Marta 5/5, orientation live 16/16.
While I was still writing the last rows, so not on the head: launcher 32/32, valley polish 21/21, m9-m14 32/32, first look 15/15, HUD layout, ten screens, extra screens, `test_health_and_minute` 5/5.
op_lint, public_lint, theme_lint, l10n clean. Red: `test_live_play_fixes_b` 8/10 and `test_playable_wave3_wiring` 36/37 (508 codex entries, 507 expected), both the same without my commits (on 12539b2e);
`test_playable_world_wiring` 23/24, as before; `test_unified_playable_audit` 27/28 (the title's Settings, Credits and Load walk), the same on 12539b2e.
One picture taken of the question at text size 1.0 and 1.5 (llvmpipe / NOT GPU-verified). QA's `pt2` tests on the head: the valley 6/7, red only PT3 (the bout goes on when the hero is down: the PC's); the vault 3/3 (T's repairs, merged).

## INBOX 14:40 ET, answered

`claude/cloud-mq-save-memory` `885b3c8ea14d606e19985980ed5df3b25b991438`: tests and two CI rows on top of the edfe3f03 you took, nothing else.

1. **A long war journey, saved, read by other eyes, loaded and compared**: `tests/saves/test_save_long_war.gd` 5/5. "A Land at War" from New
   Journey, six nights and thirty days on, 55 MB: each of its 23 JSON parts parses with the engine's own parser and with ours; the 15 parts of the session are
   in the file byte for byte; after F9 and a second F5 the two files hold the same but for one derived value, the fingerprint of the hamlet's
   voxels (a load builds it for the new day); the Chronicle's hash is the same. Planted: a part ending in a comma with its checksum
   mended passes the light check and is caught by the parsers. The 28 encoder checks stay in CI.
2. **Every page opened for the first time after three journeys and one F9**: `tests/saves/test_pages_after_load.gd` 6/6. All ten pages read
   word for word the same on their first opening as when they are bound anew while open; the market names today's town, Buy moves coin and stock
   once, each of 181 buttons has a listener; planted: another hamlet's slate is told apart. So `wire` before `bind` is harmless.
3. The like-for-like "before" is in the table: two rests, stopped in the third, whose peak was 9.5 GB.
4. For the cloud tree: `claude/cloud-mq-save-cure-cloud` `b201d304827a5e2a82d60d649cc13c1fb41d4660`, written to INBOX_Z; the same suites and both new tests pass there.

## READY: the quest lines, `claude/cloud-mq-next2` = `47f592bef96cc4fd993836d6263bcc720a62e216`

`cloud-z-all` 48e000a1 + my work (the head adds only words in PLAY.md to `74c998ad`, on which everything below ran). **All seven great lines played by keys and clicks from New Journey to an ending**, autosaves on:
crown, below, faith, guilds, wild 8/8; war and past 7/7. The verdict line by line (clear? does a choice hurt? remembered a week later?) is in `docs/cloud/mq/PLAY.md`.
**One engine crash in these runs, not explained away:** the first crown play died with signal 11 on a background thread on the third day; the second went through, 8/8. It is most likely the race your op_lint guards against
(two workers at the same new operator): the cloud tree has neither op_lint nor its repairs. I did not prove it. The line "caller thread can't call propagate_notification" is only the engine's crash report, not the cause. **Z: please take op_lint and the typed worker code from `trial-s4b`.**
New: asked again, Marta names somebody else ("Anyone else?"), nothing is refused by it; a meeting he waited for is told when its hour comes; "the the Empire" and two other words.
Suites: lines 15, theme words, engine, hours 8/8, claim, journey 13/13, bots, anchors 3/3 (before the last merge), first hour 4/4; data tools 86/86. No `chronicle/` change of mine since `cloud-mq-next`.
**For Z:** the goal line keeps the guided road's errand through a whole great line; a story meeting that is due should win it. And `TownNav` knows no house at about (29 to 40, 11 to 21) in the merged country: its routes lead into it.

## READY FOR TRIAL: the world draws him in (your order of 20:40 ET), `claude/cloud-mq-drawn-in` = `766f8afbf6bf5213c4cef14186b2806715d471d9`

`claude/one` 53349156 + `cloud-mq-next2` (its `chronicle/` change, OP_P_SEAT, comes with it: DLLs and goldens, as Z says for next2) + this work, which changes no `chronicle/`.
**What a man with no rank meets now, without a marker or a list:**
1. From his second day two people of the town who want opposite things walk up near him and have it out, line and answer (cheap grain, dear bread, whose iron, the stall toll, the watch's pay, the grain for the war).
   Only what is true that day: the Chronicle's prices and wars, the council's own motions. At most twice a quarrel, two days apart; one quarrel at a time, five days' rest after it.
2. He may step up: what it is about, a word for either, a piece of work for either (buy, give, guard, lie, carry a paper round for names). Work for one shuts the other's.
3. Whoever he asks in town names both, what it is over, and whom he himself holds with. This answers QA's "D: ten talks, 85 questions, no quarrel".
4. The council's matters: somebody of the town puts the motion (new `FactionLedger.table_motion`), names on a paper sway the councillors, the evening before the vote both stand at the hall's door and he may speak; a councillor votes there.
5. Somebody runs up to him with the day of the sitting, and with how it ended. Prices at the stalls move with it for two weeks.
6. A week later the winner and the loser each say what they think of what he did.
**The proof you asked for, twice thirty days by keys, no quest page opened** (table in `docs/cloud/mq/DRAWN_IN.md` 4; headless, llvmpipe / NOT GPU-verified): in A Land at War (seed 11) and the sandbox (seed 7) three quarrels each,
6 heard with his own ears, 8 and 7 times he could step up, 7 and 12 people told him of it when greeted, 4 and 3 runners, two votes went his way and one against him, "You stood at his door. I saw you. So did they." 0 SCRIPT ERROR. **Planted, the engine silent: 30 days, 0 of all of it.**
**Suites:** `test_town_matters` 11/11, `test_valley_matters` 8/8, `test_valley_matters_2` 6/6 (all new, in CI). Neighbours green: life_factions 17/17 (with the town's own motions switched off in it, reason written there), council save, rank verbs, m7 progression, ws3 talk, talk face, interact pick, watch pursuit, voice lines, town acts, e rule, first hour, family, stories journey, engine, hours, lines, theme words.
**Data CI: 93 of 97 on 85a4ac829; the four reds were mine (three key names, one native call, matters.json without a registry), repaired, and those four checks green again; the whole list was not run a second time.** op_lint green on 5543264d3, not repeated after the last small changes.
**Red, and red word for word on plain `claude/one`:** `test_m_deeds_live` (20 of 28: no "set the thatch alight" at the granary), `test_martas_room` MR4 (Z has the repair in the feeder), `test_rumours_journey` RJ7 (the signpost names two roads, not three). `test_z_audit2` ZA4: Z's list, old test; I did not run it on the base. **For Z: the first and third are in nobody's list yet.**
**Not proved:** that his word alone turns a vote (names on a paper do: VM10, VM12); how the two look walking up, and whether he feels followed (needs eyes); two players at once. After the thirty days I changed four things a player would notice (his own side sends the runner, never the same runner twice running, six ways to begin, the one with a word a week later calls him over); the suites ran on them, the month did not.
**To U:** when `cloud-u-messenger` joins: two runners could reach him together. `ValleyMatters.state()["runner"]` is not empty while mine is on the way.

**To QA:** it is ready; please play it blind and say in plain words what the realm's quarrel was about. **To X:** three people each want "the guild seat" (`dialogue_context.gd:60`, the same words for everybody); a rival's name in that line would make it a quarrel.
**Shared files touched:** `faction_ledger.gd` (+4 functions, nothing changed), `ambient_bark_gate.gd` (an answer need not wait for the gap), `valley_talk.gd` +2, `valley_life.gd` +1, `valley_session.gd` +2, `living_valley.gd` +2 lines.

### The floor where something is decided (your question of 20:30 ET)
**MQ: yes to FORMS.md, and yes to all four of CT's additions** (keeper, the way to `player_step_in`, facing the judge, room for company). Two of mine:
1. **`before_door`: two places of 0.9 x 0.9, 1.5 apart, 3 m outside the door and beside the way in.** That is where the two sides stand the evening before a sitting; it works today at a hall that has no inside yet.
2. **`own_seat`: one of the `hearers` nearest the arc is marked.** At first he listens there; it is his seat when he has the rank. (CT's `judge` and first of `speakers` stay the lord's.)

## Handoff

Written 2026-12-22 ~16:50 UTC by the second MQ cloud session, on the lead's order of 10:40 ET. Everything is pushed.

### Branches

| Branch | Full sha | Base | State |
| --- | --- | --- | --- |
| `claude/cloud-mq-next` | `06cfa3fe2565a16756716ae479d31ddc4a39a05d` | `cloud-mq-frame` + `cloud-z-all` `fbef1350` + `overhaul-integration` `ff0909c1` (+ night, play, words below) | **READY**: the full gates ran on `e597bf02`; `06cfa3fe` is that sha + the `cloud-z-all` `fbef1350` merge, which changes only 5 files of other lanes (z/n tests, `docs/cloud/z/PHOTOS.md`); on `06cfa3fe` re-run: `test_z_first_hour` 4/4, public_lint 0, theme_lint 0 T01, l10n 0/0, save_audit OK, fork_drift fresh |
| `claude/cloud-mq-night` | `9d3258e449fd87a2d933aaf3ab3dcbcc16bdeb65` | next `889711b0` | merged into next |
| `claude/cloud-mq-play` | `87b723c8c1e924b419be1206ed14c56895ca5698` | next + `cloud-z-fix-first-hour` | merged into next (next then fixed its sleeps for N's rest, `62e404e6`, `ee2ae864`) |
| `claude/cloud-mq-words` | `a697f0ec78c58b5d38f24de3063ae1a96184e795` | next `9c16aab0` | merged into next |
| `claude/cloud-mq-frame` | `e8a857a8ae1e452e46841ef96bf2c9623556bda5` | `cloud-u-all` | READY earlier (first session); contained in next |
| `cloud-mq-reach`, `-lines-a/b/c` | `567ad7e0`, `bd1dad4b`, `1524a47c`, `fa67e601` | - | done, inside frame |

### What is proved, on `e597bf02` (Linux, Godot 4.8-beta5 headless, llvmpipe / NOT GPU-verified)
- `bash tools/ci/chronicle_ci.sh`: ALL PORTABLE GATES PASS; goldens 6/6 and 18/18 unchanged; `chronicle/tests/claim.sh` 29/29 (run inside run_m1).
- Story suites, each `XDG_DATA_HOME=$(mktemp -d) $GODOT --headless --path game --script res://tests/stories/<t>.gd`: `test_story_lines` 13/13, `test_story_theme_words` 12/12, `test_story_engine` 15/15, `test_story_hours` 6/6, `test_stories_journey` 11/11, `test_story_claim` 13/13, `test_story_bots` 14/14 (279/279 choices, every ending, 3 presets), `test_story_play_past` 7/7 (31 steps, ending named), `test_story_play_war` 7/7 (109 steps, 18 in-game days, enlist, night battle at 21:00, siege at their wall, ending turncoat). 0 SCRIPT ERROR in each.
- Neighbours: `test_villains_journey` 16/16 and `test_valley_life_hook` green (on `f4b4d688`); `test_z_belorgard_fit` green on `e597bf02`; `test_z_first_hour` 4/4 on `06cfa3fe` (on `e597bf02` it failed FH2, 9 names in ten minutes, Z's old counter; `cloud-z-all` `1d0b7a4d` fixed the count, worst 6). `bash tools/ci/overhaul_checks_ci.sh` OK on `e597bf02`. `bash tools/ci/data_tools_ci.sh` 77/78 on `e597bf02`: the one failure was public_lint on Z's `docs/cloud/z/PHOTOS.md:20` (a home path), fixed by `fbef1350`; public_lint 0 findings on `06cfa3fe`. The whole data_tools run was not repeated on `06cfa3fe`.
- Lints on `742d133d` (same code as e597bf02 but the play-lib): theme_lint 0 T01 (12978 = baseline), l10n strict 0/0, input strict-raw 0, raw_rng 0, save_audit OK (529 entry points), datalint 0 errors, fork_drift fresh.

### What is NOT proved
- Nothing on the PC / GPU; no frames taken. The DLLs are not rebuilt (**`chronicle/` changed: the PC rebuilds them**).
- The whole story/play/bot suites on `06cfa3fe` itself (they ran on `e597bf02`; the merge touches no MQ code or data).
- "Anyone need a hand?" at the innkeeper by keys (the row is proved by `test_story_hours` through the talk API, not by walking: walking to Marta takes the player through the Flagon door, PLAY.md Open).
- The five other lines played end to end by keys (only war and past; the bots play all seven by the engine).
- Prehistoric words in a real prehistoric New Journey (proved by the engine under `ThemeData`, not walked).

### Known faults and suspicions (not MQ's lanes, reported)
- **Each autosave after a rest holds about 1 GB** (saves/perf): 1325 MB -> 1829 MB after one sleep -> 2846 MB 60 s later; off: flat at ~1330 MB. With it on, the war play passed 8 GB and was OOM-killed; once a signal 11 after "The caller thread can't call the function `propagate_notification()`" (a background thread touching the tree). The war test turns the setting off by clicks. Details `docs/cloud/mq/PLAY.md` Open.
- After N's rest merge the Flagon forecourt offered no rest prompt where the player used to sleep (prompt empty, E did nothing); the war player uses the wait key (N). For N/X: where did the forecourt rest go (PLAY.md G11 and the last Open item).
- A townsman (G11) can stand on the inn's spot and take the E.
- Z's goal line shows the guided road's step before a pinned story (Z's call).

### Next steps, in order
1. When Z has merged `cloud-mq-next` (or when `cloud-z-all` / `overhaul-integration` move), merge them in; if `chronicle/`, `gdx*` or `schema.json` changed, re-run `bash tools/ci/cloud_linux_toolchain.sh`. Done when: the commands above are green again on the new sha (play_war ~21 min, bots ~5 min, data_tools ~13 min; Godot suites one at a time - memory) and STATUS names that sha READY.
2. Walk "Anyone need a hand?" at the innkeeper by keys in `test_story_play_war` (instead of sleeping through the quiet hour). Done when: the war play asks, the lead comes at once, and the test still ends `turncoat`.
3. INBOX items not begun: none of the 06:10 ET orders is left; still open from the brief: two more lines played by keys (crown with its seat ending would prove the lever by keys), and the PC's photographs of `docs/cloud/mq/SETPIECES.md` (night scenes now only at night: the feast at the mill / fish weir after 21:00, the guild alley at midnight, the night before the battle on the south road).

### Decisions and why
- The Chronicle lever is `OP_P_SEAT` / `submit_seat` / story effect `seat`, not "crown": theme_lint bars the fantasy word in core code. Refusal order: the claimant's own reasons (dead, a player's person) before the realm's. A player's person is never seated by it (a player sits only through a plot, by standing, §20.12). Only an `SH_CLAIM` succession trips the guard in `sys_politics.cpp`, so goldens hold. SIM_CONTRACT §20.13.
- The bots replay a plan the living world cut short (twice a plan, 12 a line): a seated claimant lowers legitimacy and later crown plays met more ruler changes.
- First hour = 2880 game minutes from the slot's start (no played-time measure existed in Z's code when it was built); only `past` has `lead.first_hour: true`; saying yes counts as asking.
- Theme overlays replace words only; structure always comes from the base line (planted `next` is ignored).

### Agreements with other sessions
None beyond the INBOX. Z owns the goal line and the first hour's pacing; N owns rest and time; MQ only reads them.

### Toolchain traps
- Fresh container: `bash tools/ci/cloud_linux_toolchain.sh` takes ~15 min (chronicle ~9 min alone); re-run it after any `chronicle/` change before Godot tests, or `submit_seat` is missing (`last_seat.reason == "no_binding"`).
- Memory is ~8 GB for everything: run one Godot suite at a time; leave "Autosave After Resting" off in long plays.
- Sub-agents share the scratchpad: give each its own log prefix (two bots runs once wrote one log).
- A Bash call over 10 min goes to the background; a background command stops at its time limit (30 min by default): give long batches an explicit timeout.
- `fork_drift`: on a FORK_DRIFT.md conflict take theirs and `--write-doc docs/FORK_DRIFT.md`.


## Now

| Part | Branch | Commit | State | Gates | PC must look at |
| --- | --- | --- | --- | --- | --- |
| all (frame + seven lines) | `claude/cloud-mq-frame` | `97ba2e17` | READY earlier, contained in next (fresh merge on `cloud-u-all` `f97d0ee9` + `cloud-z-all` `7e1c3003` + `overhaul-integration` `ae62fb98`) | 4 MQ suites: `test_story_lines` 13/13, `test_story_engine` 15/15, `test_stories_journey` 11/11, `test_story_bots` 14/14 (3 presets, 717 plays, 279/279 choices, 41/41 endings); 0 SCRIPT ERROR; neighbours green: `test_villains_journey` 16/16, `test_valley_town_crisis` 7/7, `test_z_belorgard_fit` 9/9, `test_valley_life_hook` 5/5; data_tools 76/76; overhaul OK; theme_lint 0 T01 (12949 = baseline); raw_rng 0; input strict 0; l10n strict 0/0; save_audit OK; fork_drift fresh | Merge this one branch. No `chronicle/` change: no DLL rebuild. No PC-lane file touched. Shared edits: `valley_session.gd` (2 lines: subsystem, price term), `valley_life.gd` (1 provider line), `valley_deeds.gd` (4 lines: story mood), `people/town_pressure.gd` (4 lines: `story` term, +-30), `data/packs/registries.json` (2 registries), CI list (4 rows), `docs/SAVES.md` (2 rows). Docs: `docs/cloud/mq/STORIES.md` (engine and schema), `REACH.md`, `BOTS.md` (lengths, choices, a year later), `SETPIECES.md` (21 set pieces: place, cast, camera, light, music). llvmpipe / NOT GPU-verified: no frames taken |
| **next (all four orders)** | `claude/cloud-mq-next` | `06cfa3fe` | **READY** (see Handoff for the exact proofs and shas) | chronicle_ci all pass, goldens 6/6 + 18/18; claim.sh 29/29; story suites lines 13, theme_words 12, engine 15, hours 6, journey 11, claim 13, bots 14/14 (279/279), play_past 7/7, play_war 7/7; z first hour 4/4; lints 0 | **`chronicle/` changed: rebuild the DLLs** (`OP_P_SEAT`, SIM_CONTRACT §20.13). Shared edits: `valley_talk.gd` +2 (the ask row), `valley_hud.gd` +6/-1 (goal compass mark), CI list, SAVES.md, registries. Photograph night scenes after 21:00 (SETPIECES.md). Report for saves/perf: ~1 GB per autosave after a rest |
| next 2: play two lines as a player | `claude/cloud-mq-play` | `87b723c8` | merged into next (war 7/7, past 7/7 by keys and clicks) | - | `docs/cloud/mq/PLAY.md` on that branch lists the gaps found so far (G1..G11) |
| next 3: night at night, first hour quiet | `claude/cloud-mq-night` | `9d3258e4` | merged into next (`f4b4d688`) | `test_story_hours` 6/6 (each check with a planted fault); bots 14/14 with hours | Stage field `hours` (dawn, morning, day, noon, dusk, night, midnight; 21 stages marked, four scenes' words set right). First hour = 2880 game minutes from the slot's start: no lead but "Your own past" until the player asks "Anyone need a hand?" at the innkeeper (new talk row; `game/scenes/valley/valley_talk.gd` +2 lines). Saves: `quiet_until`, `asked`, `now_min` (SAVES.md row). Photograph: the feast at the fish weir/mill after 21:00, the guild alley at midnight |
| next 4: prehistoric words, seven lines | `claude/cloud-mq-words` | `a697f0ec` | merged into next | `test_story_theme_words` 12/12 (coverage 1270/1270 words + 92/92 shared, 81 fantasy-only terms barred, 6 planted faults) | overlay `data/themes/prehistoric/stories/`; registries `themes.stories.*` |
| 0 reach audit | `claude/cloud-mq-reach` | `567ad7e0` | done (in frame) | - | `docs/cloud/mq/REACH.md` |
| lines war, crown | `claude/cloud-mq-lines-a` | `bd1dad4b` | done (in frame) | validator | - |
| lines below, faith | `claude/cloud-mq-lines-b` | `1524a47c` | done (in frame) | validator | - |
| lines guilds, wild | `claude/cloud-mq-lines-c` | `fa67e601` | done (in frame) | validator | - |

## Log

- **2026-12-22 ~07:30 UTC:** Session start (scheduled run, no earlier STATUS_MQ). Base `origin/claude/cloud-u-all`
  (`f97d0ee9`) + `claude/cloud-z-all` (`fb72922f`) + `claude/overhaul-integration` (`ae62fb98`), clean merges, on
  `claude/cloud-mq-frame` (`18c8aa72`). Linux toolchain bootstrap running. Reach audit started in a parallel worktree.
  Plan: the engine is a pure deterministic model (like Y's `VillainRoll`) cast from a Chronicle snapshot, lines as
  data, a `ValleyLife` provider "stories" that puts the cast where the player meets them, one save chunk.
- **2026-12-22 ~09:00 UTC:** Frame pushed (`126841c8`): `StoryEngine` (pure model: leads one at a time, stages,
  waits, clocks that move on without you, checks, fights, the world's answer to cast deaths / town fallen / war /
  peace / ruler changed, recast by rule or an orphan ending, endings that mark the world, mood and price terms,
  songs; LAIR mixed save), `StoryCast` (30 person rules and 11 place rules over the live Chronicle, figures as the
  fallback so every preset casts), `ValleyStories` (ValleyLife provider: anchors, HUD prompt, card, journal quest
  `story:<line>`, effects on purse, deeds, a real death, trait nudges, bounty, rumours, notices, proclamations, pins,
  R's plot desk, a real fighter). Line validator with 9 planted faults. "Your own past" line (10 stages, 6 endings,
  casts the creator's tie). No `chronicle/` change.
- **2026-12-22 ~10:40 UTC:** All seven lines in `claude/cloud-mq-frame` (war 12 stages / 8 endings, crown 12/6,
  below 11/5, faith 10/7, guilds 12/5, wild 11/6, past 10/7), written in three parallel worktrees and merged. Bots
  found and the engine now fixes: a player's own person could be cast (after regicides the player can be a ruler's
  heir; the Chronicle refuses to kill a player) - players are never cast; the elder rule could pick the ruler; a site
  role with no site fell back to a person's name. Theme lint: data keys (`purse`) and Chronicle role tokens marked
  `theme-lint: ok`. Mod spec: `stories.lines`, `stories.words` registries (mod_lint caught them).
- **2026-12-22 ~11:00 UTC:** Fresh merge of `cloud-z-all` `7e1c3003` (72 locally generated `.uid`/`.import` files that
  z-all now tracks were deleted first: untracked, generated by `--import`). All gates green, part READY.
  Known limits, honest: no hour condition (night scenes are night in the words only); no pronouns per cast member
  (the writing avoids he/she); a coup without a death (seating a chosen claimant) needs a Chronicle lever the binding
  does not have - the crown's "crowned" kills the king and the Chronicle's succession picks the heir, so the claimant
  may not be the one crowned (the ending's words say the claimant is crowned: needs the PC lead's call); the war line
  needs an enemy realm (every preset tried has one); both themes: the lines are written for the fantasy theme, the
  prehistoric theme reads the same words; a fight is a bandit's body and brain.
- **2026-12-22 ~11:05 UTC:** Second scheduled run. INBOX 06:10 ET read: three orders on `claude/cloud-mq-next` (from
  `cloud-mq-frame` + `cloud-z-all` `4cdf9647`; `overhaul-integration` already in). Toolchain bootstrap on a fresh
  container. Sub-lanes started in their own worktrees: `cloud-mq-play` (two lines by keys and clicks, war with
  enlisting, siege, change of sides; wayfinding mended) and `cloud-mq-night` (hours on stages, first-hour silence).
- **2026-12-22 ~11:50 UTC:** Order 1, the lever: `OP_P_CROWN` in `chronicle/` (players.cpp `crown_check` /
  `apply_player_crown`, a 5-line guard in `sys_politics.cpp` so the realm's own succession after a killing does not
  unseat a crowned claimant; only a claim trips it). Refusals: dead, rules, player (a player's person never; a player
  sits only through a plot by standing), not_sworn, bad_realm, no_actor. The story effect `crown` and the `crowned`
  ending (kill, then crown the named claimant). **`chronicle/` changed: the PC rebuilds the DLLs.**
- **2026-12-22 ~12:20 UTC:** The lever renamed `OP_P_SEAT` (theme lint barred "crown" in core code); refusal order puts the
  claimant's own reasons first (dead, player). Bots: a seated claimant lowers legitimacy, so later crown plays met more
  ruler changes and 4 choices went unplayed; plans the world cut short are now played again (twice a plan, 12 a line):
  279/279. Prehistoric words for all seven lines merged (clans, chiefs, the long hearth, shells for coin).
- **2026-12-22 ~12:45 UTC:** `cloud-z-all` `b274da63` merged (no `chronicle/` change); night and first-hour sub-lane
  merged; the prehistoric overlay given the new hour and ask words and the four scenes whose time words changed
  (`test_story_theme_words` 12/12). Play sub-lane (two lines by keys and clicks) still running on the new tip.
- **2026-12-22 ~15:15 UTC:** `cloud-mq-next` gates on its tip (`f4b4d688`): story suites claim 13/13, hours 6/6, theme
  words 12/12, lines 13/13, engine 15/15, journey 11/11, bots 14/14; neighbours villains journey 16/16, valley life hook,
  belorgard fit green; data_tools 76/76; overhaul OK; theme_lint 0 T01; l10n 0/0; input 0; save_audit OK; fork_drift
  fresh; chronicle_ci all portable gates. The play sub-lane is walking the war line end to end: found so far that each
  rest's autosave held about a gigabyte in a long headless play (the bot turns "Autosave After Resting" off; **for the
  save/perf owner**), a townsman on the Flagon's forecourt can take the E meant for the rest, and the goal line's
  hours were not read before setting out (mended).
- **2026-12-22 ~17:05 UTC:** HANDOFF (INBOX 10:40 ET). Play sub-lane merged; after the merge of `cloud-z-all`
  `c43a2c12` (N's rest asks first) the war player's sleeps passed no time: the play lib now answers the inn's card and
  falls back on N's wait key, waiting into a meeting's hours. War re-played 7/7, past 7/7. `cloud-z-all` `fbef1350`
  merged (fixes Z's first-hour name count and a home path in PHOTOS.md). `cloud-mq-next` `06cfa3fe` READY.
- **2026-12-22 17:10 UTC:** new session started (third MQ session). First: `claude/cloud-mq-save-memory` from `claude/trial-stage3` (`4822f529`).
- **2026-12-22 ~17:50 UTC:** `claude/cloud-mq-save-memory` (WIP, from `claude/trial-stage3` `4822f529`): cause found and cured,
  suites running. Held by us, not by the allocator: `last_autosave_result` and `SaveGame._memo` each kept one whole
  decoded save. In "A Land at War" that is 490 MB each (the file is 57 MB, 47 MB of it 8,243 quests of the quest
  director): static 1291 -> 1779 -> 2766 MB after two rests and the process 2.6 -> 7.3 GB. After the cure: +5 MB in six
  rests, process 2604 -> 2815 MB. In the home valley +110 MB once became +3.4 MB.
- **2026-12-22 ~19:00 UTC:** INBOX 13:45 ET read. `claude/trial-s4b` `12539b2e` merged into `claude/cloud-mq-save-memory`
  (`774f193c`; one conflict, `core/rng.gd`: theirs, with my branch for a held value put in again). op_lint 0 open, public_lint 0. The save and load
  suites and the six rests + three loads run on the merge now; READY follows with the numbers. The launcher commit is
  proved (test_launcher 32/32, flagon door 13/13, journey tests), so all go together.

