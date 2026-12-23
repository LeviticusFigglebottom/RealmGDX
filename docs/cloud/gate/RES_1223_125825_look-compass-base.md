# Result 1223_125825_look-compass-base (complete, by GT6)
- branch: claude/pc-one-batch3 @ af736fff; Godot 4.8-beta5 Linux headless (no GPU), a fresh XDG_DATA_HOME each, up to 4 jobs on 4 cores; suites run directly
- **0 pass, 2 red, 0 to come**; SCRIPT ERROR lines: 0; leak or orphan lines: 2

**The base has it: OM1 to OM4 are all red on af736fff too, as on claude/prod-ui-compass c09edd67 (GT8). It is not the compass branch's fault.** It runs on claude/one 022f0390 as well, to tell whether batch 3 brought it.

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
