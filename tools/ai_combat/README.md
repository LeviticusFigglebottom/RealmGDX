# AI combat tool

Checks, tabulates, simulates and draws the valley enemy timings in `data/ai/combat_enemies.json`
(AI spec `docs/AI_BEHAVIOR_AUDIT_SPEC.md` section 5, PR #31). Game code does not read the file yet.
When the AI track ports bandits, Ser Aldric and wolves onto `RigActor` + `ActionFSM` + `HitSweeper`,
`combat_brain.gd`, `bandit_brain.gd`, `wolf_pack_brain.gd` and `attack_token_pool.gd` read it, and
the spec dictionaries in `valley_combat_encounters.gd` go.

```
python3 -m pip install -r tools/ai_combat/requirements.txt
python3 tools/ai_combat/enemies.py check
python3 tools/ai_combat/enemies.py table  --out docs/ai-combat/ENEMIES.md
python3 tools/ai_combat/enemies.py sim
python3 tools/ai_combat/enemies.py render --out docs/ai-combat/timelines.png
python3 -m pytest -q -p no:cacheprovider tools/ai_combat/tests
```

## What the data file holds

| Block | Spec | What it holds |
|---|---|---|
| `telegraph` | 5.3 | The 0.40 s windup floor, pose curve, turn rates around the commit point, sounds, block cone. |
| `states` | 5.2, 5.8 | ALERT length, staggered group wake, target choice, hitstun, stagger, separation, off-screen rule. |
| `tokens` | 5.6 | Melee and ranged tokens (copied from `group_fights.json` and checked against it), the one-swinger lock, the 0.35 s gap, one lunge token per pack. |
| `leash` | 5.7 | Camp and den homes, leash distances, return speeds, reset. |
| `bandit_morale` | 5.4 | Flee at half the group lost, or under 20% HP with no ally within 10 m. |
| `wolf_packs` | 5.5 | Roles (alpha, stalker, runner), howl, circling ring, chase speed, break-off, fire distance. |
| `enemies`, `shared_attacks` | 5.4, 5.5 | Every attack's windup, active, recover and token, with the spec's notes. Ser Aldric's feint. |
| `archetype_floor` | 5.3 | The 15 `archetypes.json` attacks under 0.40 s, with a proposed value for the lead's one change. |

Values the spec does not give are marked inferred in the file: the alpha's own attack, the Cleaver's
attack order, and 0.40 s as the proposed value for 14 of the 15 archetype attacks.

## What `check` tests

| Code | Rule |
|---|---|
| E01 | Header (`realm-ai/1`, id `combat_enemies`). |
| E02 | Every attack and feint windup is at least the floor (the unit test the spec asks for). |
| E03 | Times are positive, tokens are melee, ranged or lunge, patterns, combo links, feints and wolf role attacks name real attacks. |
| E04 | Token counts and ring radius match `data/combat/group_fights.json`. |
| E05 | Flank angle and break-off count match `behaviours.json` `hunt_pack`; pack roles are `group_fights.json` roles. |
| E06 | Each enemy still has a spec dictionary in `valley_combat_encounters.gd` (info once the port removes it); camp and den homes match `bc_c` and `wp_c`. |
| E07 | Every `archetypes.json` attack under the floor is listed with a proposed value at or above it. |
| E08 | Info: what the port changes against today's code (windups, wolf reach, chase speed). |
| E09 | Info: attack rate per encounter and difficulty from `sim`. |

The code reader parses the literal spec dictionaries and the wolf loop's `x if i == 0 else y` values
in `valley_combat_encounters.gd`; it reads, never edits.

## The simulation

`sim` models spec 5.6 against one player who never dodges or blocks: every enemy attacks as often as
its token and the lock allow and cycles its `pattern`. It is a model of the rules, not of the brains,
so its use is comparing rule changes, not predicting live fights. Its main finding: with one swinger
at a time, more melee tokens do not raise the attack rate, so difficulty has to press harder through
some other knob. `docs/ai-combat/ENEMIES.md` has the numbers.
