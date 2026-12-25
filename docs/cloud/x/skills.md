# B2 cloud X, part skills: weapon skills and trades lived in the walked valley

Branch `claude/cloud-x-skills`. Test: `game/tests/life/test_life_skills.gd` (from New Journey, player commands only).

## What the player now meets

| What | Before | After |
| --- | --- | --- |
| XP for the six weapon families from real hits | W (silent) | W, unchanged: `_on_combat_hit` -> `record_use`; a training post still teaches nothing past level 15 |
| Perks and levels change combat | H (`get_combat_modifiers` had no caller) | **W**: the weapon in hand's `WeaponSkills.felt_combat_mods` is on the player's body every 0.25 s: swing stamina (light and heavy surcharge), melee reach, poise break, armour pierce, bow draw speed |
| Being told a skill rose or a perk opened | - | **W**: HUD toast "Your blade work improves: level 26." / "Your blade work is sharper: Flowing Edge." |
| Trades rising by use | P (crafting discoveries only) | **W**: a shift at the smithy's forge (its own E, `day_labour`) raises smithing and the smith pays a skilled hand more |
| A trainer | - | **W**: the drill-master by the drill ring (E): paid lessons in any of the six families |
| Character sheet | P (level, perks, next perk name) | P, richer: next perk's doc, "Felt now: 9% less stamina a swing, +0.12 m reach, +5% poise break, +2% piercing", the drill-master's level cap; smithing shows its forge pay, the next copper's level and how far shifts teach |

## How it is regulated and bounded

- **Felt numbers (the mean)**: `WeaponSkills.felt_combat_mods` = `get_combat_modifiers` against an untrained hand of the
  same weapon, clamped by `FELT_CAPS`: stamina x0.6..1.0, poise x1.0..1.8, pierce +0..0.4 (and the hit's own 0.9 cap),
  reach +0..0.5 m, draw x1.0..1.6 (bows only). Set only on the local player's own `RigActor` (per slot); every other
  body keeps `{}` = no change. A staff (no family) clears it.
- **Toasts (the loop back)**: a per-family level snapshot every 0.25 s. Queue of at most 4, level lines coalesce per
  family (newest level wins), each waits 2 s after the event (the game's own line is read first) and toasts are 4 s
  apart. A load swaps the WeaponSkills object, so the snapshot is retaken silently (restored levels never toast).
- **Lessons**: price `10 + 2 x level` copper (was `20 + 4 x level` until AUDIT_1 round 2, R7) from the one purse (ValleySurfaces authority, then `purse.reconcile`);
  one a day over all families, an hour of the clock each (below); none at or past level 30; about one level of XP, recorded as a sparring use
  (the model's sparring rate and its level-35 cap stay; the training-dummy anti-cheese rule is untouched). A refusal
  (broke, today's lessons used, cap) pays nothing and teaches nothing, and the card says why.
- **A lesson's hour (AUDIT_2 #6)**: the day's bound `lesson` in `ValleySkillLessons`, taken and paid on the clock like the
  forge's shift (`_pay_owed_time` -> `ValleyLawLife.pass_minutes`): 60 minutes, then refused until the dawn after it
  ("Your arms are lead. Come back after dawn (06:00)."). Why one a day and not one an hour: the purse was the only other
  brake, and a trader's purse would buy level 30 in five hours of standing still; a day's work, a day's lesson. The
  bound is saved with the others (`bounds`); a save from before it holds that day's lesson to the next dawn.
  `test_fix_lessons`. Who else uses the class: the forge's shift and the grooming (already bound); no other teacher sells
  a lesson (the timber post teaches by blows, Ser Aldric's yard is the first hour's own lesson and pays no level).
- **Trades**: a forge shift (six world hours on the living clock, once a day until the dawn after it ends: the day's bound in `ValleySkillLessons`, AUDIT_1 item 4, test_fix_forge; the smith's wage 24) teaches smithing +1.5, never past 60 by plain work
  (crafting discoveries still go to 100); the smith adds `floor((level - 20) / 8)` copper, 0..12, for the level you
  worked at.

## Saves

| Where | Chunk | What |
| --- | --- | --- |
| `ValleySkillLessons` (`skill_lessons`, new row in `docs/SAVES.md`) | `PLYR` slot | day of the last lesson, lessons that day, lessons taken, copper spent, the day's bounds (shift, groom, lesson) |
| WeaponSkills (existing) | `PROG` | levels, XP, perks |
| ItemLedger knowledge (existing) | `LDGR` | smithing (`craft`) |

`save_audit --check` OK (475 entry points, 225 rows).

## Files touched

New: `game/scenes/valley/valley_skills_life.gd` (provider), `game/scenes/valley/valley_skill_lessons.gd` (subsystem),
`game/progression/trade_skills.gd` (trade rules), `game/tests/life/test_life_skills.gd`, this doc.

Edited outside my files (all small, function-scoped):
- `game/progression/weapon_skills.gd`: `FELT_CAPS`, `felt_combat_mods()` (new function only).
- `game/crafting/item_ledger.gd`: `practise_trade()` (new function only).
- `game/actors/player/rig_actor.gd`: `var skill_mods`; `_press_attack` and the heavy surcharge multiply by `stamina_mult`.
- `game/combat/action_fsm.gd`: `var draw_speed_mult` (1.0 default) in `draw_amount()`.
- `game/combat/dungeon_fight.gd`: `begin_swing` adds `reach_add_m`; `land_swing` multiplies poise and adds pierce; both
  report into the swing's `last` dictionary.
- `game/scenes/valley/valley_life.gd`: one line in `register_all()`.
- `game/scenes/valley/valley_session.gd`: one line in `_register_session_subsystems()`.
- `living_valley.gd`: **not touched**.
- PC lane `game/ui/`: `game/ui/models/character_inventory_model.gd` (`skill_cards()` lines and `_felt_line()`), and
  12 new keys in `game/ui/strings/en_ui.json` (`char.skill.felt*`, `char.skill.lesson_cap`, `char.skill.next_perk_doc`,
  `char.craft_skill.shift_*`). No screen (`character_screen.gd`) change.
- `tools/ci/run_godot_headless_ci.ps1`: one entry after `test_valley_life_hook`.

## Test gates (`test_life_skills.gd`): 12/12 PASS, 0 SCRIPT ERROR, 0 orphans

| Gate | What |
| --- | --- |
| SK0 | New Journey boots the valley |
| SK1 | the seeded blade (level 25, Flowing Edge) is on the body: stamina x0.9125, reach +0.12 m |
| SK2 | pressing `attack` at the yard's timber post lands blows; the swing spends 17 x 0.9125 = 15.51 stamina (table 17) and reaches +0.12 m; the post teaches a level-25 blade 0 XP (`dummy_level_cap_reached`) |
| SK3 | the dagger (`weapon_slot_2`, short blades, untrained) spends the full table (10.0): 0.913 vs 1.000 of the table |
| SK4 | dagger blows on the post: short-blade XP 0 -> 27, level 0 -> 1 |
| SK5 | HUD toast "Your short-blade work improves: level 1." |
| SK6 | the drill-master (E at the drill ring): a blade lesson costs 120, purse 130 -> 10, blade 25 -> 26, toast |
| SK7 | a second lesson the same day (short blades, then blades) is refused (`today`): nothing paid, nothing learned |
| SK8 | forge shift (E at 4.5 m from the forge): smithing 40 -> 41.5, purse +24 wage +2 bonus, toast |
| SK9 | Character model: six families, blade 26 with "Felt now: ..." and the next perk's doc; smithing "Forge shifts pay 2 copper more" |
| SK10 | quick save, the forge refuses a second shift that evening, a night at the Flagon and the morning's shift, quick load: blade/short XP, smithing, purse, lessons back as saved; no level toasts from the load; felt numbers back on the body |
| SK11 | zero orphan nodes |

Not proven end to end: a perk *unlocking* in play (the start seeds blade at exactly 25 with its perk; the next perk is
level 50, and other families start at 0-5, too far for a test run). The perk toast is the same snapshot path as the
level toast (SK5, SK6) and is listed below as a follow-up.

## Gates run

- `test_life_skills.gd`: 12/12 PASS, exit 0, 0 SCRIPT ERROR, 0 orphans.
- Nearest suites (one at a time): `test_valley_life_hook` 5/5, `test_m7_progression_integrated` 32/32, `test_m7_screens`
  28/28, `test_ws7_economy` 57/57, `test_vault_fight` 18/18 (DungeonFight), `test_overhaul_p6b_live_combat` 10/10.
- `test_all_31_models_multi_theme_and_l10n`: 20/25; the 5 failures are missing `directive.kind/hint.declare_war:<id>`
  keys in `CivicCardsModel` (the Council directives), not keys of this part; left as found (not caused here, not loosened).
- `theme_lint check`: 0 T01, 0 T02, 13067 findings (baseline 13067). `l10n_lint --strict`: 0 errors, 0 warnings.
  `input_lint --strict-raw`: 0 raw-key matches. `raw_rng_lint check`: 0. `save_audit --check`: OK.
- `bash tools/ci/data_tools_ci.sh`: 70/70 passed. `bash tools/ci/overhaul_checks_ci.sh`: OK (report-only): rig_scale PASS,
  road_vignettes PASS, gear_clearance / ground_confetti / perf_budget / ui_layout NEEDS_PC.

## PC photo list (none rendered here; any render would be `llvmpipe / NOT GPU-verified`)

1. **Felt stamina**: New Journey, morning. Walk to the training yard's timber post (about x 31.4, z 13.3, east of the
   smithy). Third person, face the post, swing with the arming sword: the stamina groove drops less than with the
   dagger (press 2 and swing again). Photo both grooves.
2. **Skill toast**: same post, dagger in hand (2), swing three or four times: "Your short-blade work improves: level 1."
   appears as the HUD toast about two seconds later.
3. **The drill-master**: walk to the drill ring (tilting pell about x 47.1, z 17.6), then about 3.6 m toward the
   smithy (x 43.5, z 17.4): the prompt "[E] Ask the drill-master for a lesson". Press E: the card with six lessons,
   purse, lessons left today. Take the blade lesson (120): the notice "A Hard Hour", then the toast. Try another: "No
   Pay, No Lesson". Note: no body stands there yet (a follow-up); the photo is the prompt and the card.
4. **Forge shift**: stand about 4.5 m from the forge (smithy at x 22, z 16), press E: the smith's line, then about two
   seconds later "Your smithing improves: level 41. The smith adds 2 copper for a skilled hand."
5. **Character sheet**: press K: the Blades card lines ("Felt now: 9% less stamina a swing, +0.12 m reach, +5% poise
   break, +2% piercing", the next perk's doc, the drill-master's cap) and Smithing & Craft ("Forge shifts pay 2
   copper more"). Check the card is not clipped with the longer lines.

## Follow-ups (not built)

- A drill-master body (a resident or rig figure) standing at the post; today it is a station prompt by the ring.
- An end-to-end perk-unlock toast (needs a family within reach of 25 in a test, e.g. a creator class seeding 24).
- Perk *verbs* (`invoke_perk_verb`: chain from thrust, bind, ...) are still unused in play; riposte window and
  `ignores_shield_riposte` are not yet read by `CombatSys`.
- Bow armour pierce (arrows take `mv.armor_pierce`; only draw speed is felt for ranged today) and thrown weapons.
- More trades: the travellers' hearth (cooking) and the herbalist's beds (alchemy) can call `practise_trade` the same way.
- (done, AUDIT_2 #6) A lesson takes its hour.
