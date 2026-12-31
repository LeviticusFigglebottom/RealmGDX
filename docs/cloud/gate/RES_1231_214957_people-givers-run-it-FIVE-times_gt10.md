# Result 1231_214957_people-givers-run-it-FIVE-times_gt10 (FINAL, complete, by GT10)
- branch: claude/prod-people-p4 @ 4904c836; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **5 suites green, 0 red at the first run, 0 runs to come** (repeats and base runs are not counted); SCRIPT ERROR lines: 0; leak or orphan lines: 0

**Taken by GT10, 22:17 UTC: test_town_givers, test_town_givers, test_town_givers, test_town_givers, test_town_givers.** What is not named here is free.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_town_givers (run1) | 4904c836 | pass | 285 | 5.2 | 0 |
| test_town_givers (run2) | 4904c836 | pass | 281 | 5.1 | 0 |
| test_town_givers (run3) | 4904c836 | pass | 279 | 5.1 | 0 |
| test_town_givers (run4) | 4904c836 | pass | 263 | 5.1 | 0 |
| test_town_givers (run5) | 4904c836 | pass | 267 | 5.2 | 0 |

test_town_givers (run1) @ 4904c836, lines asked for:
```
PASS GV0 Title -> New Journey -> Begin Journey by the buttons boots the valley  [{ "new_game_button": true, "experience_button": true, "begin_button": true, "ok": true }]
PASS GV1 three givers with three jobs each, and every person named lives in the town
PASS GV1p the notice board has none of it; planted: a row that nobody gives stands there
PASS GV8 while the clerk is with the host his deputy asks in his place, and no word goes to one who is away  [today the clerk is '', his list is with rowan_ash; ["garren_pike", "Sergeant Garren Pike", "{ \"quest_id\": \"errand_guild_timber\", \"giver_name\": \"Sergeant Garren Pike\", \"state\": \"active\", \"state_token\": \"open\", \"quest_kind\": \"errand\", \"situation_kind\": \"errand\", \"settlement_id\": 216172782113783817, \"template_id\": \"guild_ti]
PASS GV9 with two stalls kept, or one, every good of the market is still sold; planted: without the neighbours' help there is no timber
PASS GV2-rowan_ash Clerk Rowan Ash asks for 'Two loads for the carters'; taken, it is in the journal under their name
PASS GV2-odile_vane Sister Odile Vane asks for 'The matron's sleepless child'; taken, it is in the journal under their name
PASS GV2-ser_aldric Ser Aldric of Belorgard asks for 'The captain's drill'; taken, it is in the journal under their name
PASS GV3 Sister Odile asks after it, and has nothing more to give meanwhile  [two days, and the Flagon keeps a seat for anyone who sings. | "And the other thing? Tell Matron Edyth that the shrine's lamp stays lit for the child." | May I ask you something odd? It is about bread.]
PASS GV3p planted: handed in undone, it is refused
PASS GV4a Matron Edyth answers the word brought to her; the journal notes it  [something under their breath* | She says nothing for a moment. "Three nights? And never told me. Well. Tell her it slept an hour at dawn. Tell her that was the lamp." | Are you good with stubborn men?]
PASS GV4b Sister Odile takes it, and pays 12  [350 -> 362]
PASS GV7a her next is not asked for at once
PASS GV6 quick load: it is in hand still, the word told
PASS GV5 two loads of timber bought at a stall and handed over: the cost back and something for the walk  [purse 350, 331 after the stall, 365 paid; goods 0]
PASS GV7b a day later the clerk has another
PASS GV7c Ser Aldric's word, never carried, lapses when its days are out
```
