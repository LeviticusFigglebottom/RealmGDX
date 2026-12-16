# P3 combat-feel (branch `claude/prod-combat-feel`)

Owner complaint: combat felt "a little flat". What was flat (measured on integration `f82d09c`): a light hit gave
no camera response at all; the only shake was a 3.5 cm positional jitter; a hit was 3 dark-red cubes; one sound per
blow; the enemy's wind-up tell was a *swing whoosh* played at wind-up start; a riposte did nothing extra in the
valley; nothing was knocked back; the barrow's occupants had no recovery and no poise (a relentless, readless
rhythm) and a parry in the barrow had no feedback at all.

The rhythm this lane builds to is in [FIGHT_DESIGN.md](FIGHT_DESIGN.md).

## What is built
| piece | file | what |
|---|---|---|
| feel numbers | `data/combat/impact_feel.json` | hit-stop by weight class, camera kick/shake/FOV punch per event, knockback, riposte + stagger rules, impact VFX by material, layered audio, target-bar words |
| feel rules | `game/combat/feel/combat_impact_feel.gd` (`CombatImpactFeel`) | static, pure: event -> {hitstop, camera, knock, vfx, audio layers, word} |
| hooks adapter | `game/combat/feel/combat_feel_hooks.gd` (`CombatFeelHooks`) | one per player slot; applies the feel at the moments a blow is decided (table below) |
| encounter tuning | `data/combat/encounter_tuning.json` + `game/combat/feel/encounter_tuning.gd` | the bandits, Ser Aldric and the barrow as data |
| camera kick | `player_controller.gd` `add_kick`, `add_fov_punch`, `_kick_rot` | critically damped spring (omega 28), rotational shake; zero under reduced motion |
| impact VFX | `combat_feedback_vfx.gd` `spawn_impact`, `spawn_ring`, `set_opening` | sparks (metal), chips (wood), shards (bone), dust (leather/cloth/fur), grit (stone), pale flash (flesh, no blood), runes (ward); riposte/stagger rings; gold opening diamond over a reeling enemy |
| layered audio | `world_audio_bridge.gd` `play_layer` | whoosh by weight + impact by material + weight layer + riposte/kill/parry layers |
| riposte | `living_valley.gd` swing path + hooks | a blow into a reeling enemy or inside the parry window: x1.75 damage, x2 poise, ends the reel |
| barrow rhythm | `dungeon_bestiary.gd` | poise, a recovery after each blow, parry reel, one attack token at a time (0.7 s gap) |
| valley rhythm | `valley_combat_encounters.gd`, `data/ai/combat_enemies.json` | stagger times from the feel data; attack gap 0.7 s; Aldric and the bandits answer a blow on their shield |
| fight log | `game/combat/feel/tools/fight_log.gd` | the real game driven by scripted players (careless / new / skilled); timings of every blow and what it felt like; frame strips |
| tests | `game/combat/feel/tests/test_combat_impact_feel.gd` | FEEL-01..14 |

## Hook table (for P2 `combat-anim` to repoint)
P2's `claude/prod-combat-anim` did not exist when this was written (checked 2026-12-16, several times). The hooks are
called today from the current contact paths in `living_valley.gd`. When P2's hooks land, call these instead:

| P2 hook | CombatFeelHooks entry | called today from |
|---|---|---|
| wind-up start (enemy) | `on_enemy_windup(row)` | `tick()` state edge (candidate row state -> `windup`) |
| strike frame (hero) | `on_swing_start(archetype, heavy, at)` | `action_perform_melee_swing` |
| strike frame (enemy) | `on_enemy_strike(row)` | `tick()` edge `windup` -> `active` |
| contact (hero blow) | `on_player_hit(hit_info, ctx)` | `action_perform_melee_swing` (melee), `_on_combat_hit` (bow/staff) |
| contact (enemy blow) | `on_enemy_blow(event, at)` | `_on_enemy_attack_resolved`, `_on_parry_triggered` |
| release (bow/staff) | `on_swing_start(...)` | the swing path |
| recovery start | none yet | the opening marker uses the candidate state `recover` / `staggered` |

## What Cloud B (`b-combat-sys`) should take over
B's branch and `STATUS_B.md` did not exist (checked 2026-12-16). P3 built: the riposte rule, barrow poise /
recovery / parry reel / attack token, enemy stagger times, and the Aldric / bandit shield answer. B should own the
headless rules and deterministic tests for these (P3 proves them only through the real game in `fight_log.gd`), and
keep the data shapes in `impact_feel.json` (`riposte`, `stagger`) and `encounter_tuning.json`.

## Gates
TUNING_TABLE
