# Result 1225_132530_motion-water13c_gt8 (final, 13:56 UTC, by GT8)
- branch: claude/prod-motion-water@fd694dd2; Godot 4.8-beta5 Linux headless (no GPU), own XDG_DATA_HOME each, up to 4 jobs on 4 cores; run directly

| part | verdict | rc | s | SCRIPT ERROR | leak lines |
|---|---|---|---|---|---|
| test_n_water_e2e | PASS | 0 | 397 | 0 | 2 |

**test_n_water_e2e** (rc=0, 397 s)
```
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
N_WATER_E2E_SUMMARY: passed=69 failed=0
```

**Taken by GT8, 13:38 UTC: test_n_water_e2e.** What is not named here is not mine.

**69 of 69 green.** The DROWN lines:
```
  [PASS] JETTY :: the prompt names Wade's Boats -- [@interact] Hire a boat at Wade's Boats
  [PASS] DROWN :: held under past his breath the water beats him: down, not dead -- after 11.2 s, hp 0.0
  [PASS] DROWN :: he wakes as after any other fall: its hours, its health, its wound, its price -- { "outcome": &"rescued", "victor": &"environment", "hours": 4, "hp": 0.5, "coin_taken": 0, "wound": &"", "wound_chance": 0.25, "text": "Someone found you, carried you to safety and tended your hurts. Hours have passed.", "wound_text": "" } | 0 of 524, 251 min, hp 50, (-54.21883, -0.043152, 25.81799)
    at Wade's feet: 2.70 m from the post, 2.00 m from him, turned 0 degrees off him, wet 1.00
  [PASS] DROWN :: told in the water's words, and he is on dry land, by Wade's post if it was Wade -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] DROWN :: Osric's line stands alone -- Osric Wade saw you go under and had you out with a boathook. He would take nothing for it.
  [PASS] DROWN :: and what came meanwhile is read after it -- after 5.5 s: What came meanwhile.
  [PASS] DROWN :: and the goal stands there again -- shown false, on the card true: Reach the door of the Sunken Flagon before full dark.
```

