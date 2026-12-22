# Playing the great lines as a player does (cloud MQ play, 2026-12-22)

Two of the seven lines played from New Journey to an ending by keys and clicks only, and every moment a player
would not have known where to go, with what was changed. Branch `claude/cloud-mq-play` (base `cloud-mq-next`, with
`cloud-mq-night` and Z's goal line `cloud-z-fix-first-hour` merged).

## How it was played

`game/tests/stories/story_play_lib.gd` is the player's hands and eyes (after QA's `qa_play_lib.gd` and Z's
`test_z_first_hour.gd`):

- **New Journey by its buttons**: the title's `NewGameButton`, the wizard's way to begin (`Experience_war` for the
  war), the seed typed into `SeedSpin`, `WizardQuickBeginButton`; the opening card answered by a key.
- **Eyes only**: the target is chosen from what is on screen: the HUD goal line (`ValleyHUD.goal_text`, Z), the map's
  pins (what the M screen draws, `LivingValley._map_world_pins`), the HUD prompt, the open card. The engine is read
  only to grade (was there something to find?), never to choose.
- **Hands**: walking by held W (and Shift) with the camera turned toward the target, round houses by a few headings
  off the line, and back by the green and out by the road facing the target when a wall stops him (no teleport, no
  body-stepping); E, F5, F9, Esc through `Input.parse_input_event`; a card's buttons pressed as a click; time passed
  by sleeping at the Flagon (E on its forecourt, the game's own sleep) and by the day's shift at the smithy.
- Every loop is bounded; every step is printed (`STEP n [day hh:mm] (x,z) action => result | goal | prompt`); every
  moment without a way on is printed as `LOST` with what was on screen.

| Test | Line | Path played | Result |
| --- | --- | --- | --- |
| `test_story_play_past.gd` | What You Left Behind (`past.json`) | default New Journey ("A Guided Beginning", pilgrim): the tie at the Flagon (listen), the collector on the green (time), the reeve at the hall (truth), the elder at the back-lane cottage (the pilgrim's word), the tie at the Flagon (forgive), the collector at the stone bridge (talk), the tie at the Flagon (say both names) -> **named** | PP 7/7; 31 steps, 7 walks, 7 meetings, 0 sleeps, F5/F9 after the second meeting; one in-game evening (d1 18:00 to 19:00); 330 s wall |
| `test_story_play_war.gd` | The War (`war.json`) | "A Land at War": the past and crown leads turned down on their cards; nights at the Flagon until the war's lead is told; at the yard he signs the roll, drills in camp, marches (east highroad), holds the line on the south road at night; won -> outside their wall (the siege) he sells the hour, or lost -> behind our granary (our siege) he sells the gate: **turncoat** | PW 7/7; 92 steps, 8 meetings (two leads turned down), 42 nights, a shift at the smithy on most days, F5/F9 after enlisting; 19 in-game days; 1269 s wall |

The war as played (seed 11, "A Land at War"): d1 the past lead turned down; d4 the crown lead turned down; d6 the
war's lead told ("Yvain of Corunholt is asking for you: the training yard"), the roll signed; d7 camp (drill); d11 the
east highroad (strip the farm); d14 22:00 the south road after dark (hold: the road held); d15 the road held (obey);
d20 outside the Empire of Caeliabrook's wall, Captain Orlen Vasse under a white rag: he sells the hour of the
assault: **Sold** (`turncoat`), the journal settled.

Planted fault (each new check catches it): `--planted` sets `ValleyStories.planted_no_way` (no map marks, no
compass goal, no lead told, as before this pass). Past `--planted`: PP0 and PP6 pass, PP1-PP5 fail (60 nights at the
Flagon, nothing on screen to follow; exit 5). War `--planted`: PW0 and PW6 pass, PW1-PW5 fail (90 nights, 37 in-game
days, the war's lead never found; exit 5).

## Every moment a player would not have known where to go

| # | Stage | What was on screen | What was missing | Changed |
| --- | --- | --- | --- | --- |
| G1 | past s1 -> s6 (any line) | after "listen" at the Flagon, the next card came up at once: the collector "on the green", then the reeve "at the hall", the elder, the tie, all on one card at the Flagon door | the walk itself: a whole line could be played standing at the Flagon (`ValleyStories.choose` compared the run's next stage with itself: the run is the engine's live dictionary, so "same place" was always true) | the place is read before the choice (`at_before`); only a meeting at the same place follows on the same card |
| G2 | every lead | nothing: a lead is a person at an anchor, named on the HUD only within about 8 m; not in the journal by design | where the lead stands, and that someone is asking at all | a map mark "X asks for you (Title)" at the lead's anchor (MapKnowledge `story:<line>`), told once by a paced notice ("X is asking for you: where.", `ValleyFirstHour.tell`), the compass goal mark when the goal line is idle; none while the first hour is quiet (MQ night) except the past line's |
| G3 | war muster (yard) | the pin led to (30,19); the HUD said "[E] Look over the smith's rack" and E opened the smith's boards | the sergeant: the smith's armory rack stands at about (30.5,18.6), on the anchor | the yard anchor moved to (40.5,21.5), clear of the rack, the muster, Ser Aldric's duelist and the drill master |
| G4 | war muster | "[E] [E] Ask about the drum" | whose drum: the pin named the sergeant, the prompt nobody (and a doubled key cap) | the prompt is "Ask {sergeant} about the drum" (base and prehistoric words) |
| G5 | every stage change elsewhere | "Next: X, at Y. It is in your journal." said by nobody | a person saying it, and when | the one who spoke says it: `Kn: "Look for Maud of Elaemere. The realm hall door, in 3 days." It is in your journal and marked on your map.` (`next_meeting`, `next_meeting_self` when the same person; hours from MQ night's `where_of`, days from the stage's wait) |
| G6 | war camp/march/eve/won/wall (waits of 1-5 days) | the goal line said who and where; at the pin nobody stood | when: a pin to an empty place with no word of the wait | the objective carries the wait ("..., tomorrow" / "..., in N days") and counts it down each poll |
| G7 | after saying yes | Z's goal line showed the first accepted quest (the guided road's step, or "Find work in town") | that the line just taken up is now the business | the story quest is pinned when the player says yes, so Z's goal line names its meeting. In both plays the goal line named every next meeting after the first yes (no "pin only" moment in the past play beside the guided road); while the road's own step is active Z's rule shows it first, and the story still has its pin and mark |
| G8 | every line's `pin` effect | no pin ever appeared | the pin: `add_map_pin` wants a `Vector2i` and was sent a `Vector3`, so it was refused | the anchor is sent as a `Vector2i` |
| G9 | a "no" to a lead | a card with an empty body and one "Go" | any word (lines whose refusal has no `result`) | `refused_done`: "You say no, and mean it. They go to look for somebody else." |
| G10 | between leads (after a "no": 2 days; and the first hour's quiet) | goal line "Find work in town: the notice board by the market cross, or ask at the Flagon." and nothing else | a pin: nothing is offered yet by design | not changed: Z's line already points at the Flagon, and MQ night's "Anyone need a hand?" at the innkeeper offers the next lead at once. The war test passes these days by sleeping at the Flagon (see Open) |

| G11 | war, waiting nights (d13 23:00) | at the Flagon's forecourt the HUD said "[E] Talk to Dain Copper": a townsman stood on the spot where the rest is offered; E opened his talk, not a room, and the night did not pass (the feedback line still showed the last night's "You take a room...") | the rest, where the journal and the road taught it | not changed (the Flagon's forecourt is X's / N's): the test player steps aside until the HUD offers the rest, and closes a talk by its Farewell |

### Third pass (the other five lines, autosaves on, asked for at the Flagon)

| # | Where | What the player met | Changed |
| --- | --- | --- | --- |
| G12 | any line taken up while the guided road is on | the road holds the goal line ("Rest the night at the Sunken Flagon."), so nothing on screen said the meeting was days off: 200 m to the standing stones for nobody, twice | the map's pin says when: "Brana of Torunholt, in 2 days (The Crown)", "..., after dark (...)" (`ValleyStories.pin_when`) |
| G13 | the first hour | the goal line says "or ask at the Flagon"; he walks in, and Marta at her bar has no such row: "Anyone need a hand?" was only on the valley's own talk, and in the evening she is indoors, where that talk never opens | the row is on her talk inside the Flagon (`ValleyStories.inn_decorate` / `inn_answer`, 5 lines in `inn_evening.gd`): the parked valley's stories answer |
| G14 | past, seed 11 | the old acquaintance who catches your sleeve outside a tavern is the reigning king (the opening's partner), who an hour later receives you in his hall for the crown line and does not know you | who rules a realm is never cast as the tie; the life's own figure is |
| G15 | after every ending | nothing. The world changed in numbers; the written "a year later" was shown nowhere | a week later one of the cast has a word for you, a year later it is talk (STORIES.md) |

The rest at the Flagon is offered 2.4 m out of the door since N's part (the old spot at 5 m offers nothing): the
question of the last two "Open" items below is answered, and the nights of the plays are nights in a bed again.

## What changed, by file (lines)

| File | Lane | Change | Lines |
| --- | --- | --- | --- |
| `game/world/stories/valley_stories.gd` | MQ | `_wayfind` (new), `when_words` (new), `_tell` (objective with when, pin on yes), `choose` (at_before, next meeting by its speaker), `card_spec` (refusal words), `_apply_one` "pin" (Vector2i), `planted_no_way` | +77 / -5 |
| `game/scenes/valley/valley_hud.gd` | PC/Z HUD | `goal_point` var; one compass mark of kind "goal" in `_sync_compass_and_prompt_from_parent`; the goal mark drawn larger in `_CompassRibbon._draw` | +6 / -1 |
| `data/stories/stories.json` | MQ | `next_meeting(_self)`, `when`, `pin`, `lead_told`, `refused_done`, `journal.line` with `{when}`, yard anchor | +16 / -5 |
| `data/stories/lines/war.json` | MQ | the muster prompt | 1 |
| `data/themes/prehistoric/stories/stories.json`, `lines/war.json` | MQ words | the same words for the prehistoric theme | +14 / -3 |
| `game/tests/stories/story_play_lib.gd`, `test_story_play_war.gd`, `test_story_play_past.gd` | MQ tests | new | - |
| `tools/ci/run_godot_headless_ci.ps1` | CI | the two play suites | +4 |

No edit in game/rig, game/ui, menu scenes, game/world/settlement, game/world/region or dungeon scenes; Z's
`valley_first_hour.gd` is read only (its `goal_text` and `tell`).

## Open

- **The guided road wins the goal line while its step is active** (Z's rule: road first, `ValleyOrientation.goal_line`).
  It did not hide a meeting in the past play, but a story taken up in the middle of the road would wait behind it;
  whether a pinned story should win is Z's call.
- **Asking the innkeeper from the test.** `ask_innkeeper()` in the lib walks to Marta by keys, but her valley agent
  stands at the Flagon's door: walking to her takes him through the door into the inn (InnEvening), where the talk
  row was not reached in this pass. The war test passes the first hour and the gaps between leads by sleeping.
- **Each autosave after a rest holds about a gigabyte (not MQ's lane: saves / perf).** Measured in the war's world
  (`shattered_provinces`, seed 11): static memory 1325 MB at the Flagon, 1829 MB after the first night's sleep, 2846 MB
  after 60 s more standing still; with `enable_autosave` off the same nights stay at 1328-1330 MB. A quick save and
  load (F5, F9) adds about 2.3 GB once. The war line takes about 40 nights; with "Autosave After Resting" on, the run
  passed the sandbox's 8 GB memory limit and was killed (and once crashed in the engine with "The caller thread
  can't call the function `propagate_notification()`", a background thread touching the tree). The war player
  therefore switches "Autosave After Resting" off in Settings by clicks before New Journey, as a player may.
- **Money for nights.** A room is 12 a night and a meeting days off costs two or three nights a day; the player works
  the day's shift at the smithy ("[E] Work at the Smithy", once a day, six hours) while he waits.
- **The in-game clock on foot.** The Chronicle's hour hardly moves while he walks a whole town line (the past line
  is played inside one evening); the days pass by sleeping.
- **After lane N's time and sleep (`valley_rest.gd`, merged into `cloud-mq-next` with `cloud-z-all` `c43a2c12`).**
  The inn now asks first (a card: a room by night, a wait in the common room until dusk by day), and on the Flagon's
  forecourt the HUD offered nothing at the spot the war player used to rest (prompt empty, E did nothing): the war
  run passed 89 "nights" without the clock moving. The player now answers the inn's card by clicks when it opens, and
  otherwise presses N's wait key (`rest_wait`, N) and clicks a wait. A meeting later today ("after dark") is waited
  into (the wait that lands in its hours, else an hour at a time), never slept past. Re-played on the fresh merge:
  war 7/7 (109 steps, 59 waits or nights, 8 meetings, 18 in-game days, keys E 73, clicks 75, N 59, F5 1, F9 1; the
  night battle met at 21:00; ending `turncoat`). Where the forecourt rest went is N's and X's to say (G11's spot).
