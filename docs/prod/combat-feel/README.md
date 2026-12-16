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
| impact VFX | `combat_feedback_vfx.gd` `spawn_impact`, `spawn_ring`, `set_opening` | sparks (metal), chips (wood), shards (bone), dust (leather/cloth/fur), grit (stone), pale flash (flesh, no blood), runes (ward); riposte/stagger rings; gold opening wedge over a reeling enemy |
| layered audio | `world_audio_bridge.gd` `play_layer` | whoosh by weight + impact by material + weight layer + riposte/kill/parry layers |
| riposte | `living_valley.gd` swing path + hooks | a blow into a reeling enemy or inside the parry window: x1.75 damage, x2 poise, ends the reel |
| barrow rhythm | `dungeon_bestiary.gd` | poise, a recovery after each blow, parry reel, one attack token at a time (0.7 s gap) |
| valley rhythm | `valley_combat_encounters.gd`, `data/ai/combat_enemies.json` | stagger times from the feel data; attack gap 0.7 s; Aldric and the bandits answer a blow on their shield |
| fight log | `game/combat/feel/tools/fight_log.gd` | the real game driven by scripted players (careless / new / skilled); timings of every blow and what it felt like; frame strips |
| tests | `game/combat/feel/tests/test_combat_impact_feel.gd` | FEEL-01..14 |

## Hook table (P2 `combat-anim`)
P2's hooks landed on `origin/claude/prod-combat-anim` (`bdf614d`, read 2026-12-16): every `RigActor` emits
`anim_event(kind, info)` with `windup_start`, `windup_full`, `heavy_commit`, `strike`, `release`, `contact`,
`follow_through` (recovery start), `recover_end`, `feint`. P2 is not merged into integration yet, so this branch
binds to it when it is there and falls back to the candidate state edges when it is not
(`CombatFeelHooks._bind_anim`, gate FEEL-15).

| P2 `anim_event` | CombatFeelHooks entry | today, before P2 merges |
|---|---|---|
| `windup_start` (enemy body) | `on_enemy_windup(row)`: the tell | candidate state edge -> `windup` |
| `strike` (enemy body) | `on_enemy_strike(row)`: the whoosh | edge `windup` -> `active` |
| `strike` / `release` (hero) | `on_swing_start(archetype, heavy, at)` | `action_perform_melee_swing` |
| `contact` (hero blow) | `on_player_hit(hit_info, ctx)` | `action_perform_melee_swing`, `_on_combat_hit` (bow/staff) |
| contact on the hero | `on_enemy_blow(event, at)` | `_on_enemy_attack_resolved`, `_on_parry_triggered` |
| `follow_through` | (opening marker, future) | candidate state `recover` / `staggered` |

The hero's own contact stays on the swing path: the valley resolves the blow itself, and P2's README asks such hosts
to call `actor.notify_contact(...)`; after P2 merges, that call belongs next to `combat_feel.on_player_hit` in
`action_perform_melee_swing`.

## Cloud B (`b-combat-sys`)
B's branch appeared late (`origin/claude/cloud-b-combat-sys` `e0ee60e`: tick-based parry, poise, stamina rhythm,
combos, telegraphs, AI answers, with hooks). P3 had already built, for the live game: the riposte rule, barrow
poise / recovery / parry reel / attack token, stagger times from data, and the shield answer for Aldric and the
bandits. B should take over the headless rules and deterministic tests for these (P3 proves them only through the
real game in `fight_log.gd`) and keep the data shapes: `impact_feel.json` `riposte` and `stagger`, and
`encounter_tuning.json` (hp, poise, damage, wind-up, recover, reel, gap). Both branches edit
`valley_combat_encounters.gd`, `dungeon_bestiary.gd` and `living_valley.gd` in small, function-scoped places.

## Evidence: real-game frame strips (`frames/`)
One windowed run of the real game (`fight_log.gd enc=bandits policy=skilled frames=1`, 1280x720, render lock held):
12 frames per strip, 33 ms apart, starting about 70 ms before the moment, 256-colour palette PNG.
- `strip_bandits_hit_*`: the hero's blow on the cleaver (plate: sparks, the hit-stop hold, the camera kick);
- `strip_bandits_hit_taken_0`: the skirmisher's blow on the hero (pale flash, kick down);
- `strip_bandits_parry_*`: a parry: the hit-stop, the pale burst on the guard, the reel and the gold wedge;
- `strip_bandits_stagger_*`: a poise break: the target reels under the wedge;
- `strip_bandits_riposte_*`: the riposte into the reeling body and the wedge going away when it lands.
Defect found in the first strips and fixed: the opening marker was drawn from four slanted bars that read as a
hooked cross. It is now four level bars, each narrower than the one above, a plain downward wedge (frames above
are after the fix). Still small at this distance: the impact cubes (raised to 2-3 voxels) read as a few orange or
pale flecks at 3rd-person range; the hit-stop and camera kick carry most of the weight there.

## Gates
### Encounter tuning (fight_log, real game, headless, 60 Hz fixed step, seed 7)
Players are scripted (`fight_log.gd`, RealmRng-driven): **careless** never guards or dodges and swings whenever it
has stamina; **new** reacts to 60% of wind-ups 0.30-0.60 s late (so mostly plain blocks, a parry when it lands),
dodges 30% of heavies, swings in bursts of 2-3; **skilled** reacts to 90%, guards ~0.12 s before contact, dodges
heavies, strikes only openings and never starts a swing it could not finish before a wound-up blow lands.

Targets: new player wins >= ~70%, careless player loses often (win <= ~40-67%), skilled wins with variety
(parries, ripostes, staggers), fights 10-40 s.

| encounter | player | runs | win rate | mean fight s | hp left | hits taken | parries | ripostes | staggers dealt | enemy swings |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| bandits | careless | 6 | 0.67 | 23.9 | 0.16 | 4.5 | 0.0 | 2.0 | 3.2 | 8.5 |
| bandits | new | 6 | 1.00 | 27.6 | 0.31 | 3.8 | 0.7 | 2.5 | 3.8 | 11.3 |
| bandits | skilled | 6 | 1.00 | 26.8 | 0.45 | 3.0 | 1.0 | 3.0 | 4.5 | 10.8 |
| aldric | careless | 6 | 0.67 | 9.9 | 0.67 | 3.2 | 0.0 | 1.3 | 1.5 | 3.3 |
| aldric | new | 6 | 1.00 | 14.7 | 1.00 | 1.3 | 1.0 | 2.0 | 1.3 | 5.8 |
| aldric | skilled | 6 | 1.00 | 13.5 | 1.00 | 0.5 | 2.5 | 3.0 | 2.3 | 5.0 |
| crypt | careless | 8 | 0.25 | 16.9 | 0.06 | 3.0 | 0.0 | 0.8 | 1.5 | 4.3 |
| crypt | new | 8 | 0.75 | 35.0 | 0.30 | 1.8 | 1.4 | 1.9 | 1.6 | 6.8 |
| crypt | skilled | 8 | 1.00 | 39.0 | 0.79 | 0.6 | 3.6 | 4.5 | 1.5 | 5.4 |
| spider | careless | 6 | 0.33 | 6.0 | 0.06 | 2.3 | 0.0 | 0.0 | 0.2 | 4.8 |
| spider | new | 6 | 0.67 | 7.9 | 0.18 | 1.3 | 0.3 | 0.2 | 0.0 | 5.7 |
| spider | skilled | 6 | 1.00 | 9.1 | 0.45 | 0.7 | 1.5 | 0.8 | 1.0 | 5.8 |
| goblins | careless | 6 | 1.00 | 4.6 | 0.72 | 1.2 | 0.0 | 0.7 | 0.7 | 2.8 |
| goblins | new | 6 | 1.00 | 5.0 | 0.91 | 0.3 | 0.8 | 0.3 | 0.0 | 3.2 |
| goblins | skilled | 6 | 1.00 | 5.8 | 0.92 | 0.3 | 1.5 | 1.3 | 0.2 | 3.0 |

Read: the bandits and Aldric are winnable by a new player (6/6) and lost by a careless one 1 time in 3; the barrow
(crypt, spider) separates the three cleanly. The goblin pair is short and easy for everyone (it is the barrow's
first room, a warm-up). Honest limits: 6-8 runs per cell; careless still wins the road 4/6 (the road's careless
player kills fast); the policies are a model of a player, not a player.

Tuning numbers that produced this table (all data):
- `data/ai/combat_enemies.json`: attack-token gap 0.35 -> 0.7 s; skirmisher light_slash wind-up 0.45 -> 0.6,
  combo_second 0.4 -> 0.5 (recover 0.75 -> 0.9); cleaver sweep 0.65 -> 0.75, overhead recover 1.1 -> 1.3;
  Aldric strike 0.55 -> 0.75 wind-up, recover 0.52 -> 0.6.
- `data/combat/encounter_tuning.json`: skirmisher hp 85 poise 40 dmg 13; cleaver hp 130 poise 70 dmg 22;
  marksman hp 60 dmg 12; Aldric hp 240 poise 90 dmg 24 armour 0.3 cooldown 1.0 s; barrow gap 0.7 s;
  skeleton hp 80 dmg 26 wind-up 0.7 recover 0.8 reel 1.2 poise 48; spider hp 90 dmg 24 wind-up 0.65 recover 0.9
  poise 64; goblin hp 45 dmg 24 wind-up 0.6 recover 0.7 poise 30.
- Behaviour (code): Aldric and the bandits answer a blow on their shield at once (cooldown -> 0.15 s); Aldric keeps
  his shield up the whole of his wait; a barrow occupant's wind-up continues through a blow unless its poise breaks
  (before, any blow ended the hold and the blow fell at once).

### Feel gates (`game/combat/feel/tests/test_combat_impact_feel.gd`): 14/14
FEEL-02 hit-stop dealt by weight 55/75/100/125 ms, riposte 145, parry 150; FEEL-03 reduced motion caps hit-stop at
90 ms (full 200); FEEL-06 metal impact layers light 1 / medium 2 / heavy 2 / colossal 3, every cue exists in
`sounds.json`; FEEL-08 knockback light 0.12 m, colossal heavy 0.77 m, riposte 0.90 m; FEEL-09 every material class
spawns 12 cubes, ring 8, opening marker 8 boxes; FEEL-10 cubes gone within 20 frames; FEEL-11 camera kick peaks
1.71 deg at 33 ms and is settled by 200 ms; FEEL-12/13 hooks apply 200 ms riposte hit-stop, 0.90 m shove, 150 ms
parry; FEEL-14 no camera kick under reduced motion.

### Existing suites
Run on this branch after merging integration `190c29a` (merge commit `4ab51d4`), APPDATA isolated per run.

| gate | result | note |
|---|---|---|
| `tools/ci/data_tools_ci.sh` | 55/55 PASS | includes input_lint, raw_rng_lint, save_audit, fork_drift |
| `tools/ci/overhaul_checks_ci.sh` | PASS or NEEDS_PC only | NEEDS_PC rows need probe data from a windowed run (not P3) |
| `run_godot_headless_ci.ps1 -Profile core` | 76/77 (before the `190c29a` merge) | the one failure was R3-PERF-02 (`test_ai_round_three`, a p95 timing budget) while other lanes loaded the CPU; rerun alone 9/9 PASS. Base `900cf90` was also 76/77 (its failure: `test_windup_pose_face`) |
| `test_combat_impact_feel` (FEEL-01..15) | 15/15 | |
| `test_combat_feedback_vfx` | 27 checks, 0 failed | |
| `test_combat_brains` | 17/17 | |
| `test_ws8_dungeon_occupants` | 11/11 | |
| `test_ws8b_species_hooks` | 10/10 | |
| `test_ws8b_barrow_save` | 11/11 | |
| `test_ws8b_ranged_spells` | 8/8 | |
| `test_ws8_valley_dungeon_combat` | 6/6 | |
| `test_ws8b_valley_barrow` | 5/5 | |
| `test_overhaul_p6b_live_combat` | 8/10 | P6B-08 (bow arrow / spell) and P6B-09 (district HUD) fail the same way on base `900cf90`: not P3 |
