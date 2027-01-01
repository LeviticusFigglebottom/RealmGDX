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
| G16 | every line, the guided road still on | the day and hour of a meeting come and nothing says so: the goal line keeps the road's errand through the whole line, only the pin on the map changes | told once when it falls due: "The Wild: Goodman Tull is waiting for you now: the wheat terraces." (`_tell_when_due`). The goal line itself is Z's rule: see Open |
| G17 | war, camp | "They say the the Empire of Caeliabrook lot eat worse": a realm's name brings its own article | six sentences reworded, both themes; the validator refuses an article before a realm (SL4l) |
| G19 | the wild, after the den | the den in the hills: "Look for Hab Stonecutter." A place spoke | a place says nothing: "Next is Hab Stonecutter. The quarry road." (`next_words`) |
| G20 | asking for a line he has heard of | Marta names one lead and repeats it; to hear another he walks to that one and says no, four times before The Faith, five before The Wild, and what he refused is gone for good | asked again she names somebody else ("Not that one? ..."), each once before the first comes round; nothing is refused (`StoryEngine.ask_again`, SH6) |
| G18 | guilds, the lock-up | Maud of Elaemere: "I'm not a bad man." | "I'm not wicked. I'm tired." |
| G21 | a lead that keeps hours (Owed: at dusk) | "X asks for you (Owed)" on the map all day; the hours were said once, in passing. He came by day, found nobody, slept at the Flagon past the dusk, and came again: 34 walks and 27 nights | when: G12's cure was for lines already taken up, never for the one who asks | the lead's pin says when too, "X asks for you, at dusk (Owed)", in both themes' words (test_story_hours SH8); 3 walks and 2 nights |
| G22 | the week after Owed (worse) and Eleven Names (sold), at the Flagon | the map said "X has a word for you"; another stood there, asking, and X never came | X: one body stands at a place, and one who asks went before the one with a word, until he had an answer | whom he has agreed to meet, then the word, then the asker (`StoryEngine.meetings`, SH9) |
| G23 | Eleven Names, burned on the first card | nothing in the journal, neither open nor settled | that it ever was: the journal looks once a second and saw no open matter | what he ends with his first answer is written down as settled (`ValleyStories._tell`, SH10) |

The rest at the Flagon is offered 2.4 m out of the door since N's part (the old spot at 5 m offers nothing): the
question of the last two "Open" items below is answered, and the nights of the plays are nights in a bed again.

## Each line as a player finds it (keys and clicks from New Journey, seed 11, autosaves on)

One way through each, so one set of choices each; the bots walk the rest by the engine. "Hurts" and "remembered" are my reading.

| Line, ending played | Clear what to do? | A choice that hurts? | A week later |
| --- | --- | --- | --- |
| The Crown, `crowned` (5 meetings, 6 days) | yes: who, where and when are on the pin; the long nights between meetings are empty (slept through, one after another) | yes: you carry a kind king's pardon to the woman who will replace him, and hold the door | she rules, he is dead, the hall floor is scrubbed twice; she says so herself |
| The Thing Below, `sealed` (5 meetings, 2 days) | yes; the best led of the seven: each speaker names the next | yes: sealing it costs Edda of Draiwick, who told you the promise, her life | the gravedigger eats lunch on the mound: "I keep listening for the singing" |
| The Faith, `absorbed`, and `fraud` on the last run: the dice at the granary door (8 meetings, 4 days) | yes, though `watch` then `trick` can read as doing nothing twice | middling: the count at the granary is the turn; what she loses by being taken in is told only a week later | she sweeps the shrine steps and sleeps through the night |
| The Guilds and the Knife, `commune` (9 meetings, 4 days) | yes | yes: running from the lane gets you named for the shutter, and the lock-up costs a bribe | the common box: "They voted me to hold it" |
| The War, `turncoat` (6 meetings, 10 days; "A Land at War") | yes: here the war line owns the goal line, and it is the clearest to follow | yes: stripping the farm, and selling the gate | not played: the war test ends at the ending |
| What You Left Behind, `named` | yes (played in the second pass) | yes: the collector's 60 or the hunter | not played by keys |
| The Wild, `covenant` (8 meetings, 8 days) | yes; the one meeting with nobody in it (the den at dusk) is clear on the pin and by its prompt, "Stand still among the stones" | yes: each side costs another, and the rules leave everybody with less | the farmer and the woodcutter argue whether it is a tree or a bush, over the very rule you wrote |

**What is still dull.** The meetings are talk: only the war puts a fight in the way. The nights between are slept through, with a shift at the smithy for the room.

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
- **For Z: a story meeting that is due should win the goal line over the guided road** (`valley_first_hour.gd` `goal()`), at least after the first
  morning. In all five plays of the third pass the goal line said "Buy at the market..." from the first meeting to the last.
- **Asking the innkeeper** is played by keys inside the Flagon since the third pass (G13).
- **Autosaves held a gigabyte each: cured** (`cloud-mq-save-memory`, docs/SAVES.md). The war is played with them on.
- **For Z or CT: a house the townsfolk do not know of.** In the merged country a building stands at about (29 to 40, 11 to 21), by "Pell's Tower"; `TownNav`
  has no box for it, so its routes from the west of the town to the east lead into it. Seen with the test player, who walked by those routes until 2026-12-23
  and now plans round what is solid (`story_play_lib.gd` `_way_round`). Whether residents walk through its walls was not looked at.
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
