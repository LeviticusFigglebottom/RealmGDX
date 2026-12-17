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

## Cloud B (`b-combat-sys`) (history; the merged rulings are in "One authority per rule" below)
B's branch appeared late (`origin/claude/cloud-b-combat-sys` `e0ee60e`: tick-based parry, poise, stamina rhythm,
combos, telegraphs, AI answers, with hooks). P3 had already built, for the live game: the riposte rule, barrow
poise / recovery / parry reel / attack token, stagger times from data, and the shield answer for Aldric and the
bandits. B should take over the headless rules and deterministic tests for these (P3 proves them only through the
real game in `fight_log.gd`) and keep the data shapes: `impact_feel.json` `riposte` and `stagger`, and
`encounter_tuning.json` (hp, poise, damage, wind-up, recover, reel, gap). Both branches edit
`valley_combat_encounters.gd`, `dungeon_bestiary.gd` and `living_valley.gd` in small, function-scoped places.

## Phase A round three (2026-12-16, after integration `3dd7b6eb`)
Merged `claude/overhaul-integration` (P2 `anim_event`, Cloud B `CombatSys`, P4 poise HUD); one conflict in
`dungeon_bestiary.gd`, both sides kept (P3 `windup_at` / counter / behind, B's reaction delay / guard_break /
`note_player_defence`).

### One authority per rule
| rule | authority (live game) | what was removed or aligned |
|---|---|---|
| parry window (hero defending) | **CombatSys** (`parry_open`: profiles.json `parry_f` x archetype x stance scale, 18-tick no-mash lockout), asked by the hero's body through `RigActor.parry_judge` (set every frame by `LivingValley._tick_live_combat`) | before, `RigActor.receive_hit` judged with the stance window (`CombatRules.parry_window`, 0.18 s guard) while CombatSys computed its own (8-10 ticks) for the encounters' stand-in: two windows. The stance window is now only the fallback for a body without a host judge (NPC duels, rig tests). Gate LR-03/LR-04 |
| riposte (hero attacking) | **CombatFeelHooks** (`impact_feel.json riposte`: 1.25 s after a parry on that attacker, or any reeling target; x1.75 damage, x2 poise, one per opening) | CombatSys's mirror window is set to the same 1.25 s on a live parry (`CombatSysLiveBridge.report`), so its `combo_step.riposte` flag agrees; the mirror applies no damage. `RigActor._riposte` (0.6 s) only matters for rig-vs-rig swings, which the valley hero does not make |
| stagger / reel of a parried enemy | **the encounter**: valley `ValleyCombatEncounters._report_blow` (`impact_feel.json stagger.parry_s` 1.2 s), barrow `DungeonBestiary._blow` (`encounter_tuning.json reel_s`) | `EncounterActor._try_hit` applied a generic 0.45 s recoil first, which the encounter then overwrote in the same frame: removed. CombatSys's own stagger of its mirror fighter is bookkeeping only |
| poise (hero) | **RigActor / Vitals** (`receive_hit` -> `vitals.poise_hit`) | CombatSys mirrors Vitals every frame and does not apply poise for reported blows |
| poise (enemies) | valley: `apply_player_melee_hit` with `encounter_tuning.json` poise; barrow: `DungeonBestiary` | CombatSys `poise.max` rows are used by its headless sim only |
| stamina | **Vitals** (`receive_hit` block cost, RigActor attack / dodge cost) | CombatSys mirrors it (mirror attacks and rolls spend nothing) |
| enemy wind-up timings | `data/ai/combat_enemies.json` (P3 tunes) | `combat_systems.json` valley telegraph rows re-derived from it (x 60, rounded up); test_combat_sys reads the light-slash timing from data |

### The training-yard post bug
A swing from +Z (seed 11, hero (31.4, 2.75, 14.1)) missed `dummy_timber`. The collider between the hero's chest and
the post was `CraftCollision_64_13`, the **training_yard prefab's own straw man** (VoxelDressing, `VoxelCraft._training_yard`,
posts at x = -54 / -12 / 30, z = -51 voxels from the site at (34.75, 16.5)). The encounter's three posts stood 0.5 m
(timber, plate) and 1.0 m (mail) behind those straw men, so the straw man the player sees and swings at was world
geometry in front of the invisible hit target. Fix: the posts now stand on the straw men (`_build_training_yard`
offsets), and `HitSweeper.world_blocks` takes the target's own radius (a world surface within it is the target's body,
not a wall; a real wall still blocks). Regression: `game/combat/feel/tests/test_combat_live_rules.gd` LR-01, LR-02.

### Contact beat
`action_perform_melee_swing` calls `player_actor.notify_contact(result, point, target_id)` right before
`combat_feel.on_player_hit`, with the real result (`hit`, `blocked`, `guard_break`, `killed`) and the spark point (LR-05).

### Visuals (lead review of `lead_a1/sheet` 11a, 11b, 11c)
- **Block sparks** were one flat yellow blob over both heads: 6 three-voxel cubes held still for 0.1 s at shoulder
  height, plus a 4-voxel flash. Now 8 motes of 1-2 voxels on a hot ramp (white-hot, gold, orange) that leave at once at
  different speeds, a 2-voxel flash, placed on the hero's shield forearm (or sword hand) a little toward the attacker
  and kept below his chin. Parry sparks get the same treatment.
- **Wind-up marker** was a 6-voxel arc with chevrons, pure red for a heavy, about 17% of the screen in third person and
  over the compass in first person. Now a 4-voxel arc in gilt (light) or crimson enamel (heavy) on cold iron with a
  soot rim, and never more than 6.5% of the screen height (`CombatFeedbackVfx.marker_scale`: a near enemy's marker is
  drawn smaller in the world). Heavy still reads by shape (thicker arc, double chevron) and colour-vision mode keeps
  sky blue / vermillion. The opening wedge follows the same cap. The enemy's body is asked to carry the tell
  (request to combat-anim).
- **Impacts at third-person range** (round two's known weakness): a landed blow's contact is a four-point white-hot
  star at least 3.5% of the screen height, its motes at least 1.2%, dust and flesh-flash ramps brightened; the heavy
  burst's flash shrank from 4 x f to 2.5 x f voxels (it covered the target's face).

### Encounter tuning (fight_log, real game, headless, 60 Hz fixed step, seed 7, 8 runs per cell, after the merge)
Policies as before (careless / new / skilled, `fight_log.gd` header). Targets: new >= ~70%, careless loses often,
skilled wins with variety, 10-40 s (goblins are the short warm-up).

| encounter | player | runs | win rate | mean fight s | hp left | hits taken | parries | ripostes | staggers dealt | enemy swings |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| bandits | careless | 8 | 0.50 | 14.7 | 0.10 | 3.5 | 0.0 | 1.5 | 2.0 | 7.0 |
| bandits | new | 8 | 1.00 | 24.8 | 0.45 | 2.8 | 0.5 | 2.1 | 3.9 | 9.8 |
| bandits | skilled | 8 | 1.00 | 24.7 | 0.55 | 2.1 | 0.8 | 2.9 | 4.6 | 9.9 |
| aldric | careless | 8 | 0.38 | 10.4 | 0.38 | 3.3 | 0.0 | 1.3 | 1.3 | 4.0 |
| aldric | new | 8 | 0.88 | 15.7 | 0.88 | 2.4 | 0.8 | 1.6 | 1.3 | 6.4 |
| aldric | skilled | 8 | 1.00 | 13.5 | 1.00 | 0.5 | 1.3 | 2.4 | 2.0 | 4.9 |
| crypt | careless | 8 | 0.25 | 12.9 | 0.03 | 2.3 | 0.0 | 0.6 | 1.0 | 3.4 |
| crypt | new | 8 | 0.88 | 37.0 | 0.43 | 1.5 | 0.8 | 2.0 | 2.0 | 5.3 |
| crypt | skilled | 8 | 1.00 | 38.3 | 0.82 | 0.4 | 2.4 | 3.1 | 1.9 | 5.4 |
| spider | careless | 8 | 0.38 | 5.8 | 0.05 | 2.0 | 0.0 | 0.0 | 0.4 | 4.6 |
| spider | new | 8 | 0.75 | 8.5 | 0.33 | 0.6 | 0.5 | 0.4 | 0.0 | 5.1 |
| spider | skilled | 8 | 0.88 | 11.0 | 0.41 | 0.6 | 0.8 | 0.8 | 0.0 | 6.5 |
| goblins | careless | 8 | 0.63 | 7.1 | 0.14 | 3.6 | 0.0 | 0.1 | 2.0 | 5.9 |
| goblins | new | 8 | 1.00 | 10.8 | 0.39 | 2.3 | 1.0 | 0.9 | 1.4 | 8.5 |
| goblins | skilled | 8 | 1.00 | 12.1 | 0.59 | 1.1 | 3.3 | 2.0 | 1.1 | 8.3 |

Read: new player 0.75-1.00 everywhere (target met); careless 0.25-0.63 (loses often; the goblin warm-up is the
kindest); skilled wins with parries, ripostes and staggers everywhere except the spider (no staggers: poise 64, it is
the "dodge and punish" fight). Length: bandits 15-25 s, Aldric 10-16 s, barrow crypt 13-38 s (skeleton hp 80 -> 70
brought skilled down from 46 s), goblins 7-12 s (warm-up). **Not met:** the spider fight is short (6-11 s) and a
skilled player still loses it 1 time in 8; left as is because raising its hp pushes the new player under 70%.
Honest limits: 8 runs per cell; scripted policies are a model of a player.

### Gates
| gate | result |
|---|---|
| `test_combat_live_rules` (new: LR-01 yard posts hit from +Z, LR-02 wall vs own radius, LR-03 CombatSys parry authority, LR-04 no-mash lockout blocks, LR-05 contact beat) | 5/5 |
| `test_combat_feedback_vfx` (new: separate shaded block motes, marker screen cap <= 6.5%) | 29/29 |
| `test_combat_impact_feel` | 17/17 |
| `test_combat_sys` (rows re-derived; light-slash timing read from data) | 122/122 |
| `test_combat_brains` | 17/17 |
| `test_combat_rules` | 55/55 |
| `test_combat_feel_integrated` | 49/49 |
| `test_anim_events` | 11/11 |
| `test_ws8_dungeon_occupants` | 11/11 |
| `test_ws8_valley_dungeon_combat` | 6/6 |
| `test_ws8b_valley_barrow` | 5/5 |
| `test_overhaul_p6b_live_combat` | 8/10: P6B-08 (bow / spell on wolves) and P6B-09 (district banner) fail the same way they did on base before this lane (round-two README); not combat-feel |
| `test_orientation_live` | 16/16 (OQ08 hits the straw men with the posts moved) |
| `tools/ci/data_tools_ci.sh` | 55/55 PASS (input_lint, raw_rng_lint, save_audit, fork_drift included) |

### Frames (`frames/`, real game, windowed `fight_log.gd frames=1`, 1280x720, 12 frames 33 ms apart per strip, 256 colours)
Bandit road, third person, skilled policy:
- `strip_bandits_hit_0`: a light cut on the skirmisher: white-hot contact star, gold and dust motes leave the body,
  the target flashes; readable at this 6 m camera where round two showed a few flecks.
- `strip_bandits_heavy_hit_0` (+ `_peak`, full size): a heavy blow on the cleaver: star, a second burst, dust ring at
  his feet, "Solid hit" on the bar. In the peak frame the hot core still sits over the lower half of his face for one
  frame; after that change the heavy flash is 2.5 x f voxels (was 4 x f), not yet re-shot.
- `strip_bandits_block_0` (+ `_peak`): the skirmisher's blow on the hero's raised shield: eight separate orange and
  gold motes fly off the shield side and fall; no blob, nothing over either head. Still small at this range (by
  design: a block is a lesser event than a hit). The pink translucent smear over the hero's head in frames 2-5 is the
  enemy's weapon trail, not a spark.
- `strip_bandits_stagger_0`: a poise break: the small gilt wind-up arc over the skirmisher turns into the gold
  opening wedge, he reels, then the riposte lands with a burst.
- `strip_bandits_riposte_0`: the riposte into the reeling cleaver: the target flashes white, a ring of motes and the
  dust ring.
- `strip_bandits_kill_0`: the killing blow on the cleaver: burst, then the body is gone within about 0.3 s (the
  encounter hides the fallen body quickly; see "not done").
The Hollowbone Barrow, third person:
- `strip_crypt_windup_0_peak`: a skeleton's wind-up: the marker is a small iron arc with a gilt chevron over the
  skull, nowhere near the compass.
- `strip_crypt_parry_0`, `strip_crypt_riposte_0`: parry sparks and bone shards at a camera pressed against the
  skeleton in the narrow corridor (the camera, not the sparks, is the problem in these frames: see findings).
Second windowed pass (after the FP facing fix):
- `strip_bandits_fp_windup_heavy_0_peak`: first person, the cleaver winding up a heavy at arm's length: the marker is
  a small iron arc with crimson enamel segments and a double chevron over his helmet, about 60 px of 720, well clear
  of the compass and the target bar (the lead's 11c showed it filling the top third of the screen).
- `strip_bandits_fp_block_0`: first person, two blocks: orange and gold motes cross the view as separate cubes and
  fall away; none hides a face. The large pink translucent sheet in frames 2-6 is the attacker's weapon trail.
- `strip_aldric_windup_0_peak`: Ser Aldric's yard, third person: a small gilt arc over his helmet; the yard's three
  straw men stand behind him (the posts the swing now reaches).
- `strip_aldric_block_0`: Aldric's strike on the hero's shield: separate orange motes off the shield side at chest
  height, below both faces.

### Not done / could not verify
- The enemy body does not yet carry the wind-up on its own (P2 combat-anim pose work, requested). With the marker
  small, the pose is now the main tell; until P2 lands it, the small marker and the audio tell do the work.
- The spider fight stays short (6-11 s) and a skilled player loses it 1 in 8 (see the table).
- A killed bandit's body disappears about 0.3 s after the killing blow in the strips: the kill has weight in the
  hit, not in a fall. That is the encounter's hide timer / P2's death fall, not tuned here.
- Fights were judged by scripted players and by frames; nobody has played this build by hand.

### Findings for other lanes
- Camera: in the barrow corridor the third-person camera sits against the skeleton's body; the fight is framed by
  a wall of bone, and the hero's weapon trail sweeps a translucent white fan over half the screen
  (`strip_crypt_riposte_0` frames 10-11). The trail should be clipped or faded near the lens.
- World: the training-yard straw men are world geometry (VoxelCraft) and also the encounter's hit targets; they now
  share their spots. In `strip_aldric_windup_0_peak` each reads as one straw man (no doubled post visible), but the
  mail and plate targets do not look armoured.
- Combat-anim / VFX: enemy weapon trails draw as large pink or white translucent sheets near the camera
  (`strip_bandits_fp_block_0` frames 2-6, `strip_crypt_riposte_0` frames 10-11).
