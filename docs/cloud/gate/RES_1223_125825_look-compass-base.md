# Result 1223_125825_look-compass-base (part, 2 to come, by GT6)
- branch: claude/pc-one-batch3 @ af736fff; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 2 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**The fault is old: OM1 to OM4 are red with the same words on af736fff (batch 3), on claude/one 022f0390 and on claude/prod-ui-compass c09edd67 (GT8). Neither the compass branch nor batch 3 brought it.** In all four the first day's card stands at `rest` ("A Night Under the Flagon's Roof") or `arrival` where the test, which came with eea633c0 (12-22), wants it to have moved on. So either the first-day card sticks again in the one tree, or the test is behind a rule that changed after it; the owner's playtest row 4 was this very thing.

Two older commits run later, to find where it began: c43a7e108 ("A night taken at the Flagon's door counts for the first evening") and its parent.

| suite | commit | verdict | s | peak GB | SCRIPT ERROR |
|---|---|---|---|---|---|
| test_orientation_card_moves_on | af736fff | **FAIL** rc=1 | 119 | 2.8 | 0 |
| test_orientation_card_moves_on (claude/one) | 022f0390 | **FAIL** rc=1 | 123 | 3.1 | 0 |

**test_orientation_card_moves_on** @ af736fff (rc=1, 119 s)
```
  FAIL OM1 a night taken before the Flagon was entered: in the morning the card asks for the market  ["arrival", "rest", "A Night Under the Flagon\'s Roof"]
  FAIL OM2 a lesson struck before the yard's card counts  [1, { "ahead": { "yard.light": 1 }, "arrival_tick": 2875140, "bought_base": 0, "card_hidden": false, "coin_cp": 0, "done": ["arrival", "welcome"], "drive": "drive.debt", "finished_tick": -1, "flavour": "blade", "items": [], "marta": 1, "night_over": 0, "offer_pending": false, "offered_tick": 2875140, "pinned": ["arrival", "welcome", "rest"], "progress": { "rested": 1 }, "rest_base": 0, "rewarded": ["arrival", "welcome"], "schema_version": 1, "set_aside": [], "started_tick": 2875140, "status": "active", "step": 2, "step_tick": 2875140 }]
  FAIL OM3 an old save with the card stuck moves on by itself  ["welcome", "rest"]
  FAIL OM4 no night at all: gone in the forenoon, not before  [[1380, "arrival"], "arrival"]
ORIENTATION MOVES ON: FAIL (4 checks, 4 failed)
```

test_orientation_card_moves_on @ af736fff, lines asked for:
```
  FAIL OM1 a night taken before the Flagon was entered: in the morning the card asks for the market  ["arrival", "rest", "A Night Under the Flagon\'s Roof"]
  FAIL OM2 a lesson struck before the yard's card counts  [1, { "ahead": { "yard.light": 1 }, "arrival_tick": 2875140, "bought_base": 0, "card_hidden": false, "coin_cp": 0, "done": ["arrival", "welcome"], "drive": "drive.debt", "finished_tick": -1, "flavour": "blade", "items": [], "marta": 1, "night_over": 0, "offer_pending": false, "offered_tick": 2875140, "pinned": ["arrival", "welcome", "rest"], "progress": { "rested": 1 }, "rest_base": 0, "rewarded": ["arrival", "welcome"], "schema_version": 1, "set_aside": [], "started_tick": 2875140, "status": "active", "step": 2, "step_tick": 2875140 }]
  FAIL OM3 an old save with the card stuck moves on by itself  ["welcome", "rest"]
  FAIL OM4 no night at all: gone in the forenoon, not before  [[1380, "arrival"], "arrival"]
ORIENTATION MOVES ON: FAIL (4 checks, 4 failed)
```

**test_orientation_card_moves_on (claude/one)** @ 022f0390 (rc=1, 123 s)
```
  FAIL OM1 a night taken before the Flagon was entered: in the morning the card asks for the market  ["arrival", "rest", "A Night Under the Flagon\'s Roof"]
  FAIL OM2 a lesson struck before the yard's card counts  [1, { "ahead": { "yard.light": 1 }, "arrival_tick": 2875140, "bought_base": 0, "card_hidden": false, "coin_cp": 0, "done": ["arrival", "welcome"], "drive": "drive.debt", "finished_tick": -1, "flavour": "blade", "items": [], "marta": 1, "night_over": 0, "offer_pending": false, "offered_tick": 2875140, "pinned": ["arrival", "welcome", "rest"], "progress": { "rested": 1 }, "rest_base": 0, "rewarded": ["arrival", "welcome"], "schema_version": 1, "set_aside": [], "started_tick": 2875140, "status": "active", "step": 2, "step_tick": 2875140 }]
  FAIL OM3 an old save with the card stuck moves on by itself  ["welcome", "rest"]
  FAIL OM4 no night at all: gone in the forenoon, not before  [[1380, "arrival"], "arrival"]
ORIENTATION MOVES ON: FAIL (4 checks, 4 failed)
```
