# AI traffic and wildlife tool

Checks, tabulates and draws `data/ai/road_traffic.json` and `data/ai/wildlife.json` (AI spec
`docs/AI_BEHAVIOR_AUDIT_SPEC.md` sections 3 and 4, PR #31). Game code does not read them yet. The AI
track's `road_traffic.gd` and `wildlife_herds.gd` read them, and the wildlife file replaces the
16 / 9 m stag rule in `valley_combat_encounters.gd`.

```
python3 -m pip install -r tools/ai_traffic/requirements.txt
python3 tools/ai_traffic/traffic.py check
python3 tools/ai_traffic/traffic.py table  --out docs/ai-traffic/TRAFFIC.md
python3 tools/ai_traffic/traffic.py render --out docs/ai-traffic/valley_map.png
python3 -m pytest -q -p no:cacheprovider tools/ai_traffic/tests
```

## What the data files hold

| File | Spec | What it holds |
|---|---|---|
| `road_traffic.json` | 3.1-3.5 | The six roads and their class, spacing per class, the slot conveyor, the five group types, time of day, the six vignette hooks (with the World catalogue key beside each anchor-contract type), the spawn ring and caps, and how carts and travellers give way to a player. |
| `wildlife.json` | 4.1-4.3 | 64 m cell placement and keep-outs, the fixed stag herd, gait multipliers, the flee table, other triggers and the reactions. |

Inferred values are marked: slots per direction (`max(1, floor(length / spacing))`), the dawn ramp
(linear), and "town" for the 60 m keep-out (Belorgard's own landmarks in the builder).

## What `check` tests

| Code | Rule |
|---|---|
| T01 | Headers. |
| T02 | Every builder road is listed with a class that fits its builder `kind`, and its Catmull-Rom length is within 15% of the spec. |
| T03 | Slots per road and groups per km against the spec, and what the cart rule does on short arterials. |
| T04 | Spawn caps: a 10 m sweep of the valley finds where the most groups and carts sit inside the 160 m ring, on average and in the worst case. |
| T05 | Hook positions match builder landmarks; World keys exist when PR #35's catalogue is present; how much road is in the bandit camp's empty zone. |
| T06 | Roads near the wolf den and the stag herd. |
| T07 | Time-of-day bands cover the day once. |
| W02 | Flee radii equal `spook_dist` x the gait multiplier, rounded half up, and grow from sneak to sprint. |
| W03 | `spook_dist` matches `game/gather/forage_hunt.gd`. |
| W04 | Animals against `temperate_meadow`'s fauna list. |
| W05 | How many 64 m cells can hold wildlife; the fixed herd against the keep-outs. |
| W06 | The stag rule this replaces. |

The road and landmark readers parse `valley_landscape_builder.gd` and copy its Catmull-Rom sampler
line for line; they read, never edit.
