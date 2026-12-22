# AI Behaviour Audit and Spec (Package E)

Repo state audited: origin/main `fb3428b`, Godot 4.8-beta5.
Track: AI. This document owns `game/scenes/valley/valley_combat_encounters.gd`, the NPC and
wildlife code in `game/scenes/valley/valley_world.gd` and `game/scenes/valley/living_valley.gd`
(both shared with the World track), new files under `game/ai/` and `data/ai/`, and this spec.

Sections 1 to 8 were written from code alone, before anything was run; line numbers there refer to
`fb3428b`, and numbers that depend on frame time, look or feel are marked **VERIFY IN LIVE PLAY**.
**Revision 2** (branch `claude/overhaul-ai`, Godot 4.8-beta5 on the PC) is section 0a: the spec
checked against the live baseline, what was built, what was measured, and every decision taken.

Tone target (from Aaron): "whimsical, but not cartoony; serious and dark fantasy in some places,
beautiful and regal in others, like a true immersion rpg." For AI this means people with names,
jobs and habits by day; a road that is used; animals that are shy; and fights that are hard but
always readable.

Parallel specs this one has to agree with. Neither existed when this was written:

- `docs/VOXEL_WORLD_OVERHAUL_SPEC.md` (World): road splines, vignette anchors, seat anchors.
  Section 3.6 lists the contract this spec needs from it.
- `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` (Combat): player block, parry, dodge i-frames, poise and
  stamina. Section 5.9 lists the numbers this spec assumes and which side owns each one.

If either spec lands with different numbers, that spec wins for its own area. Update the tables
here to match rather than keeping two values.

---

## 0. Summary of findings

1. **The valley's villagers are five bare rigs on ping-pong routes.** `valley_world.gd:755-801`
   builds 5 `VoxelRig`s (merchant, baker, artisan, farmer, guard). They walk hard-coded 4-point
   routes from `pingpong(_sim_time * 0.045)` (`valley_world.gd:907-926`). They have no names, no
   collision, no link to the clock, no make-way, no head turns and no barks. The hamlet preset
   has all of these (`game/world/hamlet/hamlet_npc_actor.gd`, `hamlet_schedule.gd`).
2. **Finished AI systems sit unused.** None of these has a caller outside tests:
   - `game/people/ai/npc_brain.gd` (1,014 lines, 24-hour routines per role);
   - `game/people/ai/bubble_ai_director.gd` (1,975 lines, 24-64 NPC coordinator);
   - `game/monsters/monster_ai.gd` (761 lines);
   - the attack-token tables in `data/combat/group_fights.json`.

   `game/dialogue/bark_director.gd` is used only by the inn.
3. **Valley combat has no leash, no attack tokens and no real hit sweeps.**
   - Aggro is set and never cleared, so `is_player_in_combat()` (`valley_combat_encounters.gd:2113`)
     stays true after first contact.
   - Every enemy attacks as soon as its cooldown reaches zero.
   - Hits are distance checks (`dist <= reach + 0.45`, line 1470).
   - The wolf lunge re-aims at the player every frame while it is active (line 1675).
   - Player dodge i-frames and block facing are ignored.
   - `tick_encounters` takes a single `player_pos` (line 1283), which breaks per-`player_slot` play.
4. **Captions are not gated.**
   - `game/audio/caption_strip.gd` shows up to 3 captions (`DEFAULT_MAX_VISIBLE`, line 21) and
     word-wraps them (`AUTOWRAP_WORD_SMART`, line 461).
   - `push_caption` has no rate limit.
   - Shop purchases fire "Fine goods, fair weight." on every buy (`valley_surfaces.gd:552`).
   - The inn shows one bark three ways (`inn_evening.gd:1320-1327`).
5. **Draw calls limit how many people can be on screen.** Each `VoxelRig` is 15 rigid bone
   meshes, so about 15 draw calls per person; the valley compacts this to 7. Against the 350-call
   budget, a populated town needs a single-draw-call skinned rig from the Gear track.
6. **One data value breaks the 0.4 s telegraph floor.** `data/monsters/archetypes.json`
   `pack_hunter` bite has a 0.35 s windup. In all, 15 archetype attacks are under 0.4 s. The valley
   wolves themselves use 0.48 s and pass.

## 0a. Revision 2: checked against the live baseline, built, and measured

Sections 1 to 8 were written from code without a run. This section records what the Phase 0 baseline
showed (`docs/visual-audit/BASELINE.md`), what is now built on `claude/overhaul-ai`, each conflict
that was settled and each open decision, one line each. Where this section and a later section
disagree, this section wins; the tables in 6 and 8 have been updated to match.

### 0a.1 What the baseline showed

| Baseline observation | Cause | State now |
|---|---|---|
| A few villagers standing; nobody sits, works or walks a routine (`07_belorgard_square`) | Five rigs on `pingpong(_sim_time)` routes with no clock (finding 1) | 19 named residents on the schedule table; they walk, sit, work and sleep (`game/ai/valley_residents.gd`) |
| Clock stuck at hour 0 | The valley's own clock never advanced; nothing drove the sky | AI reads the hour the sky shows (D-10). A running sky clock is World's (request W-2) |
| `Attempt to call function 'is_queued_for_deletion' in base 'previously freed'` every tick during a fight | `tick_encounters` kept freed `RangedArrowProjectile` references in typed arrays | Fixed (`fadee43`); `game/ai/tests/test_freed_arrow_regression.gd` 9/9 |
| Captions stacked three deep, wrapped, with role ids as speakers | Finding 4 | The gate holds the strip to one caption; AI lines carry the speaker's name; other systems' captions are a UI request (UI-2) |
| Enemies attack the instant they see the player, all at once | Finding 3 | ALERT beat, attack tokens, 0.40 s floor, leash, morale (section 5; `game/ai/combat_brain.gd`) |

### 0a.2 Conflicts settled

| Conflict | Settled as |
|---|---|
| **Inn seats.** Thirteen people in the Sunken Flagon at 20:00 against 8 table seats and a Tier A cap of 12 (`ai_budget` W04, `ai_schedules` A07) | The tavern is a shell with no interior, so the evening is held on the forecourt: 12 bench seats at two tables (`data/ai/belorgard_places.json`), 12 seated drinkers, Marta on her feet serving. 12 seated = 12 seats = the Tier A cap. A07 is now info ("12 of 12 seats") |
| **W04** (ai_budget still counts 13 "inside" at 20:00) | Kept as a warning on purpose: `golden.json` has 13 in the two inn zones and the cap is 12. The 13th (Marta) is Tier A only when she is one of the 12 nearest; otherwise she is drawn as Tier B. Nobody is dropped |
| **Traffic.** Spec 3.3 slot ring (about 9 groups per km) against the caps in 6.1 (4 carts, 12 road people) | The caps win. 12 groups ride fixed slots on the four roads; at most one cart per arterial road (3 carts, cap 4); at most 12 road people are drawn, nearest first |
| **Traffic** through hostile ground | The watchtower switchback stops 80 m short of the bandit camp until the camp is cleared; the deepwood trail stops 40 m short of the wolf den; roads start 30 m from the town cross so residents own the square |
| **Wildlife.** Spec 4 moves the red stags into the herd system; the stags are also combat targets | The stags stay in `valley_combat_encounters.gd` (they can be hunted there) and take the gait radii from `wildlife.json` `red_deer`. `game/ai/wildlife_herds.gd` owns deer, rabbits and birds only. Boar and fox are in the data and not spawned (no rigs) |
| **Wildlife** cap of 30 drawn against per-instance draw calls | Animals are MultiMesh batches: 4 draw calls for every deer, rabbit and bird in range. The cap of 30 is kept as a count, not a cost |
| **Ser Aldric** is both a resident with a schedule and the yard's sparring duelist | One man: the duelist stands in the yard only while his schedule has him drilling there; at other hours the yard is empty and the duel is not offered |
| **Shadows.** `ai_budget` used a flat 1.5x for shadows | One draw call per casting mesh per cascade (4 at High). Six people at most cast. See 6.2 |

### 0a.3 Decisions

One line each. D-1 to D-8 are in section 8 with their outcome.

| Id | Decision |
|---|---|
| D-9 | Market day is every seventh day (index modulo 7 = 6); a new journey starts on an ordinary day. |
| D-10 | The AI clock follows the sky: `atmosphere_rig.get_hour()` when World provides it, else the rig's telemetry hour, else `weather_sim`. `session_config.ai_clock = "free"` runs it at the time scale in `valley_clock.json` instead. |
| D-11 | The inn evening is outdoors on the tavern forecourt (12 seats) until World builds an interior; indoors means Tier C. |
| D-12 | Marta wipes down from 23:30 to 00:30 so the 00:00 sample has her at the bar, then sleeps. |
| D-13 | Stall keepers stand inside the stall boxes; customers stand on the road side. |
| D-14 | Benches, tables, tools, tankards, lanterns, carts, mules, deer, rabbits and birds are AI stand-in meshes (flat-colour boxes) until World and Gear deliver models. |
| D-15 | Residents are one skinned mesh each (`game/ai/crowd_rig.gd`), built from the `VoxelRig` description with the same pose names; no Gear file was edited. Gear's single-draw rig replaces it when it lands (G-1). |
| D-16 | Tier A is 40 m with a cap of 12, Tier B is 120 m with a cap of 24, hysteresis 5 m; beyond 120 m, indoors or asleep is sim only. |
| D-17 | Five residents and one road group cast shadows; everybody else is drawn without one. |
| D-18 | Two lit lanterns at most (the night watch). |
| D-19 | Road groups ride deterministic slots and turn round at the ends (no despawn in view); a group in camp is not drawn. |
| D-20 | Carts slow at 8 m and stop at 4 m for a player on the road; walkers step aside. |
| D-21 | Deer, rabbits and birds keep 60 m from the town, 40 m from the bandit camp and the wolf den. |
| D-22 | Combat keeps the encounter's own state machine, now driven by `CombatBrain` from `data/ai/combat_enemies.json`. The port to RigActor, ActionFSM and HitSweeper (AI-5) is not done: it needs Gear and Combat files. |
| D-23 | The wind-up floor is applied in code (`max(data, 0.40)`) as well as checked in the data. |
| D-24 | One melee enemy per target may be in wind-up or active; an arrow takes a ranged token and is exempt from that limit. |
| D-25 | A wolf's lunge line is fixed at 60% of the wind-up and travels a straight 2.5 m; stepping aside after that point avoids it. |
| D-26 | Bandits leash at 40 m from the camp (or 10 s out of reach), wolves at 35 m from the den; both walk home and recover full health (D-6). |
| D-27 | An enemy in a fight or on its way home is ticked at any distance, so leaving by waystone ends combat. |
| D-28 | With half the camp down, or under 20% health with no ally within 10 m, a bandit runs for the camp, regroups once at 40% health and then stands. |
| D-29 | The pack breaks off when two wolves are dead or under 40% health. |
| D-30 | Ambient lines: at most 48 characters, 6 s gap, 25 s per speaker, 40 s per line, within 12 m. The gate sets `max_visible_captions = 1` on the strip it is bound to. |
| D-31 | A speaker is always a person's name. Road travellers get a given and family name from `ambient_barks.json`; a role id is refused by the gate. |
| D-32 | Every random choice goes through `RealmRng` (streams in 6.3); `raw_rng_lint` reports 0 new uses. |
| D-33 | `session_config.ai_stack = false` leaves the valley with no residents, traffic or wildlife. The old route-walkers, looping wagons and hard-coded enemy ticks are deleted. |
| D-34 | Over-head bark labels are on by default (`session_config.ai_bark_labels`): an ambient line from a speaker within 6 m of the listener is written over the speaker's head and is not put on the strip. A strip caption from anywhere takes the label down, so one line is on screen. Supersedes D-7 "off by default". |
| D-35 | A sitting player within 0.8 m of a seat holds it as `player:<slot>`. The resident who had it takes the nearest free seat in the same zone, or stands at the zone's stand anchor when there is none. The seat is free when the player stands. |
| D-36 | `set_player_targets(rows)` is good for one `tick_encounters` call. A caller that hands no rows gets the stand-in body at the position it passes, so there is one way a blow is resolved. |
| D-37 | Enemy blows land through `RigActor.receive_hit` on the player's own body. `living_valley.gd` does not subtract damage, spend block stamina or stagger the hero; it only runs the 2.5 s get-up. |
| D-38 | Enemy reach is the weapon's `reach_m` from `data/combat/profiles.json` (read by `EncounterActor.reach_m`); a swing starts at reach + 0.15 m, the shield bash at 1.0 m, the kick at 1.15 m, a wolf's bite at 0.92 m. The hit itself is the swept segment. |
| D-39 | The encounter throws no sparks of its own; `CombatFeedbackVfx` draws them from the `parry_triggered` and `enemy_attack_resolved` events. |
| D-40 | The archetype file is `data/monsters/archetypes.json` (the round-two brief names `data/combat/archetypes.json`, which does not exist). Its 15 wind-ups under 0.40 s are raised to the values in `combat_enemies.json` `archetype_floor`. |
| D-41 | Vehicles are the data's assemblies (`voxel_props.json` `assemblies`): body, then wheels on the hub markers, each model one MultiMesh. The second arterial road's cart is the four-wheel wagon behind two mules. |
| D-42 | A table is never scaled. A table longer than the model is `round(length / 1.75 m)` models end to end (1 to 3). |
| D-43 | Crates, barrels and goods baskets stand beside each stall keeper, the bar and the granary tally post, in the same merged mesh as the seats. Every second field hand mows with the scythe. |
| D-44 | Crows are 8% of wildlife cells (2 to 4 birds), with a flee row set by hand (4 / 7 / 9 / 14 m). Deer, boar, fox, crow and rabbit amble 2 to 6 of the data's steps on their walk frames between mouthfuls; a wary rabbit shows `rabbit_alert`; songbirds and crows peck on the peck frame. |
| D-45 | `test_overhaul_p6b_live_combat.gd` P6B-02 leaves the voxel terrain's nodes out of its tree-walk draw estimate (World's terrain is 450 nodes; the 280 limit was written for the old terrain). P6B-06 counts the feedback VFX's spark cubes. |
| D-46 | `test_valley_soak.gd` SOAK-08 (blocked, parried, dodged at least once each) is judged at real speed only (`-- x1` or `-- real`); at time x5 the counts are printed. |
| D-47 | A fox cell is 10% of wildlife cells (was 7%) and holds one fox or a pair; seed 1 had a single fox in the whole valley. Boar cells are 4% (was 7%). |
| D-48 | Captures choose their view by measuring the subject in the frame (drawn, then hidden for one frame, only for the measurement), because voxel trunks and canopies have no collision; a view where the subject fills more than its share (an animal at the lens) is refused. |
| D-49 | "Market peak" for the draw-call gate is 12:00 on a market day (D-9), the AI clock pinned there, measured with no other Godot process running. |
| D-50 | Stall keepers work the three timber stalls of World's site plan (`valley_site_plan.gd`): 0.7 m behind the stall centre, the customer 1.4 m in front; a keeper who finds every stall taken works 0.9 m to the side of the one he is given. `belorgard_places.json` follows World's positions; a moved stall needs the three anchor pairs moved with it. |

### 0a.4 Gates, measured

Round two, at the AI track's final commit. Windowed, 1920x1080, High, Radeon RX 9070 XT. Tests are under
`game/ai/tests/`; the numbers and images are in `docs/visual-audit/ai/README.md`.

| Gate | Result |
|---|---|
| Zero script errors and orphans in a five-minute windowed run with a fight; the hero blocks, parries and dodges | `test_valley_soak.gd -- real` 8/8: blocked 5, parried 2, dodged 5, hit 24; 0 errors, 0 orphans |
| Schedules at 06:00, 12:00, 18:00, 00:00 | 76 of 76 cells match `docs/ai-schedules/golden.json` (`test_resident_schedules.gd` 13/13, `test_valley_life.gd` 16/16) |
| Every enemy telegraph at least 0.40 s | 14 attacks in the data and every archetype wind-up at least 0.40 s; shortest played 0.42 s (`test_combat_brains.gd` 17/17) |
| At most one caption at any time | Peak 1 over the five-minute soak; a line over a head keeps the strip empty (LIFE-16) |
| Character draw calls at market peak | AI characters 47 (square) and 55 (stalls), combat NPCs 10, whole frame 305 and 280, at 12:00 on a market day (D-49) |

### 0a.5 Not built

- Arrow-impact and cart-pass wildlife reactions (4.3).
- A cover-height query for small animals (World request).
- A tavern interior: the evening stays on the forecourt (D-11).

---

## 1. Audit

### 1.1 What makes the hamlet and inn people feel alive

| Behaviour | Where it lives (file:line) | Valley today |
|---|---|---|
| Real actor body (CharacterBody3D, collision, move/look/sit commands) | `hamlet_npc_actor.gd` extends RigActor; `actors/player/rig_actor.gd:109` | No. Bare `VoxelRig` with position writes (`valley_world.gd:907-926`) |
| Per-resident schedule: home, work, market, home | `hamlet_schedule.gd:173-177` departures; `sample_at` 435-467 | No. Fixed ping-pong |
| Work targets by role (priest to shrine, guard patrol, children play) | `hamlet_schedule.gd:746+` `_pick_work_target` | No |
| Sitting on benches (elders, priests, scholars prefer benches) | `hamlet_schedule.gd:704`; sit when dist < 0.45, `hamlet_npc_actor.gd:86-136` | No seats |
| Walking speed by age (child 1.25, youth 1.52, elder 1.18, adult 1.44 m/s) | `hamlet_schedule.gd:556-565` | One shared speed |
| Make-way: step aside for the player | `hamlet_npc_actor.gd:7-9` (1.25 m / 0.85 m), `_compute_make_way_dir` 139-182 | No |
| Separation (13 vox stand, 11 vox cross-phase) | `hamlet_schedule.gd` stand logic | No; rigs overlap |
| Posture from role | `hamlet_npc_actor.gd:185` `NpcAssembler.apply_posture` | Partly, from the builder |
| Named people from the Chronicle | `hamlet_residents.gd:256-322` (notables) | No names |
| Needs barks | `hamlet_demo.gd:858-861` → `sound_bank.emit_bark_caption` | No barks |
| Inn modes (away, seat, stand, walk, talk, fight, flee, fire) | `game/scenes/inn/inn_npc.gd` | No |
| Wedge recovery (reset if move > 12 ms; teleport if stuck > 4 s) | `inn_npc.gd` | Not needed yet (no collision) |
| Fights through the real ActionFSM with directional windups | `inn_npc.gd` `send(attack_press)` | Valley uses its own dict FSM (1.3) |
| Bark limits (2 audible, 25 s speaker, 40 s symbol, 14 m hearing) | `data/dialogue/barks.json` global block; `game/dialogue/bark_director.gd` | Not wired |

Gaps in the hamlet baseline that this spec fixes as well:

- **Day fraction instead of clock hours.** `HamletSchedule.DAY_SECONDS = 480`, and `day_t` is
  0..1 with no night phase, no inn visit and no sleep. The departures (0.10 / 0.50 / 0.80) are
  not hours.
- **No head-only look.** "Head turns" are whole-body yaw.
- **Generic household names.** Members are "House %d %s" (`hamlet_residents.gd:223`). Only the
  three Chronicle notables have real names.

`NpcBrain.evaluate_base_routine` (`npc_brain.gd:341+`) already has 24-hour routines keyed to
`sim_tick` (1 tick = 1 minute). Roles: baker, blacksmith, guard (day or night shift), merchant,
priest, tavernkeep, farmer and noble. States: SLEEP, DAWN_CHORES, WORK_SHIFT, MARKET, TAVERN,
CHAPEL, PATROL and others. The plan in section 2 uses that table instead of writing a new one.

### 1.2 How valley agents are spawned and updated today

| Agent | Spawn | Update | Nav | Notes |
|---|---|---|---|---|
| 5 villagers | `valley_world.gd:755-801`, once at build | Every `_process` frame, `valley_world.gd:907-926` | None. Lerp along a 4-point route, ground snap | `_refresh_villager_schedules` (804-820) only swaps goals after the granary deed |
| 2 caravans | `valley_world.gd:823-899`; data from `session.valley_map.active_road_caravans(2)` (`valley_map.gd:461`) | `valley_world.gd:935-943` | Road polyline progress | Progress wraps 0.86 → 0.14, so wagons teleport. The merchant rig on caravan 0 is static. No mule |
| Bandits (3 kinds + Ser Aldric) | `valley_combat_encounters.gd` specs 448-536; camp centre (-42,172), r 18 (`valley_landscape_builder.gd:1121-1160`) | `tick_encounters` (1283), called from `living_valley.gd:2702` | Direct position writes plus ground snap | Ticked within `AI_TICK_RADIUS` 95 m (line 33) |
| Wolves (Alpha, Stalker, Runner) | 722-790; den (108,136), r 24 | Same | Same | Smooth SurfaceTool meshes drawn with MultiMesh, not voxel |
| Stags | herd (158,108), r 28 | Same | Same | Flee 16 m when the player sprints, 9 m when walking (lines 34-37, 1745); clamped to ±225 m (1762) |
| Road and wilderness kiosks | `valley_road_encounters.gd`, `valley_wilderness_sites.gd` | Modal | n/a | Hidden by default: `living_valley.gd:68` `show_legacy_kiosk_props = false`, 417-441 |

Nav approach. `VoxelNav` serves the hamlet. The valley's voxel volume is a 16³ stub, so the
valley has no VoxelNav. All valley movement uses the heightfield (`ground_y_at`) and road
polylines. This spec keeps that model:

- road agents follow road splines by arc length;
- town agents follow short authored waypoint graphs between anchors (section 2.2);
- combat agents use steering with separation and a `test_move` capsule check.

When World ships a real valley voxel volume, town agents can move to VoxelNav. That is not a
blocker.

Tick budgets today. There are none. Villagers and caravans update every frame at any distance.
Combat entities update every frame within 95 m. Nothing measures AI cost.

Culture mismatch, to decide (section 8):

- The valley reads culture and biome from `ValleyMap`, defaulting to hearthfolk /
  temperate_meadow (`valley_world.gd:208-210`).
- The Chronicle settlement Belorgard (seed 1, settlement #4) is imperial culture in pine_upland
  (`docs/HAMLET.md`).

**VERIFY IN LIVE PLAY** which one the shipped valley shows.

### 1.3 Valley combat AI in detail

`valley_combat_encounters.gd` (2,612 lines) keeps each enemy as a Dictionary run by a hand-written
FSM (patrol / chase / windup / active / recover / stagger). It does not use `RigActor`,
`ActionFSM` or `HitSweeper`.

| Problem | Evidence | Effect in play |
|---|---|---|
| No leash; aggro never clears | No `aggro = false` anywhere; `is_player_in_combat` 2113-2122 | Combat music and HUD stay on; enemies chase across the map |
| Group alert | `_alert_bandit_camp`, `_alert_wolf_pack` 2255-2265 | Whole camp attacks at once |
| No attack tokens | Attack on cooldown 0; `group_fights.json` unused | Three bandits can swing in the same frame |
| Distance-check hits | `dist <= reach + 0.45` during active, line 1470 | Hits through the player's back or block; no whiffs |
| Homing lunge | Wolf active phase re-aims every frame, `pos += dir_p * move_speed * 1.45 * dt`, line 1675 | Sidestepping a lunge does nothing |
| Yaw tracks through the whole windup | `_lerp_angle_step(..., 8.0 * dt)` line 1453; wolves 9.0 rad/s line 1667 | Circling an attacker does nothing |
| Block and parry ignore facing | `try_player_block_or_parry` 1227-1280 | Blocking works against hits from behind |
| Dodge ignored | No reference to dodge or i-frames in the file | Rolls do not avoid hits |
| Late readable pose | Windup pose eased with smoothstep, line 1578 | The tell shows near the end of the windup |
| No collision or avoidance | Position writes plus ground snap | Enemies stack and clip through props |
| Single player | `tick_encounters(player_pos, ...)` line 1283 | Breaks the per-`player_slot` rule |
| Player HP floor | `living_valley.gd:2711` floors HP at 1 | Combat track decision; noted only |

Current timings (lines 448-536, 722-790), which feed section 5:

| Enemy | Weapon | Windup | Active | Recover | HP | Poise | Reach m | Speed m/s |
|---|---|---|---|---|---|---|---|---|
| Crag Skirmisher | falchion + buckler | 0.44 | 0.15 | 0.48 | 75 | 30 | 2.25 | 3.25 |
| Ironhand Cleaver | great_dane_axe, guard_break | 0.72 | 0.18 | 0.95 | 105 | 52 | 2.75 | 2.45 |
| Watchtower Marksman | recurve_bow | 0.95 | 0.10 | 1.15 | 65 | 24 | 24 | 2.75 |
| Ser Aldric (duelist) | sword | 0.55 | 0.16 | 0.52 | 120 | 48 | n/a | n/a |
| Wolf (Alpha / Stalker / Runner) | bite / lunge | 0.48 | 0.16 | 0.62 | 58 / 46 | 22 | 2.1 | 4.2 |

All current valley windups are 0.44 s or more, so they pass the 0.4 s floor. The problem is that
tracking and homing make them unreadable, not that they are short.

Data that does break the floor:

- `data/monsters/archetypes.json` `pack_hunter` bite: windup 0.35 s.
- In all, 15 archetype attacks are under 0.4 s.

`data/monsters/behaviours.json` `hunt_pack` describes the wolf pattern section 5 uses: track →
surround → harry → lunge → drag_down → feed → break_off, flank_angle 70°, give_up_wounded 2,
howl_call 400 m.

### 1.4 Barks and captions

| Source | Path | Gate |
|---|---|---|
| BarkDirector (inn only) | `bark_director.gd` → `inn_bubble.gd:1189` `_on_bark` → 3D BarkLabel | Data limits from `barks.json` |
| Inn evening | `inn_evening.gd:1320-1327` | Shows the same bark as a BarkLabel, an inn HUD caption and a SoundBank caption (three displays) |
| Hamlet needs barks | `hamlet_demo.gd:858-861` → `sound_bank.emit_bark_caption` | None |
| Shop purchase | `valley_surfaces.gd:552` "Fine goods, fair weight." → `material_audio.voice_bark` → `sound_bank._on_material_bark_voiced` → `play_voice` | None; fires on every buy |
| Combat feel | `combat_feel_director.gd:1789` direct `push_caption` | None |
| Spatial acoustics | `spatial_acoustics_director.gd:1111` direct `push_caption` | Own cooldown only |
| Dungeon, campcraft, horsemanship, lockpick | Direct `push_caption` | None |

`caption_strip.gd`:

- `DEFAULT_MAX_VISIBLE = 3` (line 21), `DEFAULT_DURATION = 4.5`.
- When the strip is full it evicts the oldest caption (line 446).
- Labels word-wrap (line 461).
- `push_caption` (427-499) has no rate limit.

Spam risk today: in the valley, a purchase, a combat-feel line and an acoustics line in the same
second fill all three slots, each possibly on two lines.

`data/dialogue/barks.json` has 67 triggers. Global limits: `max_concurrent_audible` 2,
`speaker_cooldown` 25 s, `same_symbol` 40 s, hearing 14 m. Triggers used in section 2:

| Trigger | Range | Chance |
|---|---|---|
| player_pass | 3 m | 0.30 |
| hawker | n/a | 0.25 |
| guard_patrol | n/a | 0.15 |
| idle_role | n/a | 0.12 |

`docs/OPENING.md` gates the opening scene on "≥2 quirk barks or tells at 30 s on screen or in the
caption log". The caption log still meets that under a one-caption limit.

### 1.5 Other relevant pieces

- **Wildlife spook distances.** `game/gather/forage_hunt.gd` `GAME_PROFILES` gives `spook_dist`:
  deer 13, red_deer 14, boar 11, fox 15, wolf 13. States: grazing / wary / spooked / fled.
  `WildlifeEcologySim` is used only by the kiosks.
- **Fauna lists.** `temperate_meadow`:
  - critters: rabbit, hedgehog, field_mouse, butterfly;
  - game: deer, boar;
  - birds: skylark, crow, barn_owl.
- **Voxel rigs that exist.**
  - Wolf: `game/monsters/monster_rig_builder.gd`.
  - Red stag and does at 1/32 m: `_build_deer_rig` in
    `game/monsters/ecology/ecology_woodland_builder.gd`.
  - `CaravanVoxelBuilder` `covered_trade_wagon`, `pack_mule_train`, `roadside_camp_laager`
    (static, 1/16 m).
  - Wolf body `quadruped_canid` is 1/32 m with a "hackles rise 1 voxel when hostile" tell
    (`docs/MONSTERS.md:303`). `STYLE_RULES.md:34` allows critters a finer grid.
- **Travel sims.** `game/travel/region_schedules.gd`, `CaravanRouteSim` and `TravellingTroupeSim`
  exist and can feed road traffic.
- **Raw RNG.** `actors/player/npc_dummy.gd:17` and `rig_actor.gd` use `RandomNumberGenerator`.
  It is seeded, but it conflicts with the "no raw randf/randi" invariant. New AI code must use
  `RealmRng` streams.
- **Chronicle hooks.** `valley_session.gd` `structure_states` (line 26, 57; `get_structure_state`
  at 537) carries `granary_burned`, `bandits_cleared`, `caravan_raided` and others. Schedules and
  traffic read these (2.6, 3.5).
- **Clock.** The valley time source is the Chronicle tick through `session.weather_sim`
  (`valley_session.gd:215+`) and the snapshot hour and minute. `AtmosphereRig` uses `hour_f`.
  `PersonStore.minute_of_day` exists (`person_store.gd:124`). **VERIFY IN LIVE PLAY** whether the
  valley clock advances in real time, and at what rate.

---

## 2. Belorgard resident schedules

### 2.1 Clock

New file: `game/ai/valley_clock.gd`.

- It holds the single in-game minute-of-day for the valley and reads the Chronicle tick from
  `session.weather_sim`.
- Default time scale: **20** (1 real second = 20 in-game seconds, so one in-game day lasts 72 real
  minutes). The value lives in `data/ai/valley_clock.json` so it can change without code.
  **VERIFY IN LIVE PLAY**.
- Headless tests set the minute directly.
- All AI reads `minute_of_day()`. Nothing reads `_sim_time` for schedules.
- **Revision 2:** in the Living Valley the clock follows the hour the sky shows (D-10), so the
  time scale above applies only with `ai_clock = "free"`. The baseline sky did not advance; a
  running sky clock is World's.

### 2.2 Places

New file: `game/ai/belorgard_places.gd`. It maps schedule zones to landmark ids from
`valley_landscape_builder.gd:1097+`, plus anchor points World provides (3.6).

| Zone | Landmark id | Position (x, z) | Anchors needed from World |
|---|---|---|---|
| forge | smithy | (22, 16) | anvil stand point, quench trough, 1 bench |
| inn_bar / inn_tables | tavern; door at tavern_door | (-28, -24); door (-14.5, -14.5) | bar point, 6 table seats, hearth seat |
| market | market_cross | (-6, -22) | 4 stall fronts, 2 haggle pairs, 3 benches |
| well | village_well | (-8.5, 6.5) | 2 stand points, 1 bench |
| yard | training_yard | (34, 16) | 3 drill points, post for Ser Aldric |
| granary | granary | (28, -26) | door, cart bay |
| fields | wheat_terraces, farmland_barn | (136, 48), (112, 18) | row start and end points, 4 rows |
| mill | watermill | (-102, 26) | door, sack pile |
| jetty | fishing_jetty | (-66, 29) | 2 rod points |
| shrine | wayside_shrine | (88, -6) | kneel point, bench |
| crossroads | crossroads | (0, 0) | watch post |
| homes | lot doors from the town builder | per lot | door, bed point |

Until World's anchor contract lands, offsets from the landmark centre are placeholders in
`data/ai/belorgard_places.json`.

### 2.3 Cast

Real names already in code:

| Person | Job | Source |
|---|---|---|
| Mastersmith Orin Hartley | smith, guildmaster | `faction_ledger.gd:253-263` (Belorgard Free Merchants' Guild) |
| Factor Maelis Pryor | guild syndic, trader | same |
| Mistress Vela Ashcombe | cloth factor, trader | same |
| Broker Dain Holloway | broker, trader | same |
| Caravaner Tessa Merrow | outfitter; runs caravans | same |
| Ser Aldric of Belorgard | knight, training yard | `valley_combat_encounters.gd` (duelist) |
| Captain Torwald Reed | Hearth Watch captain | Hearth Watch faction |
| Sergeant Garren Pike | watch drillmaster | Hearth Watch faction |
| Warden Lyra Fenwick | watch warden | Hearth Watch faction |
| Clerk Rowan Ash | watch clerk | Hearth Watch faction |
| Matron Edyth Barrow | matron (healer / almshouse) | Hearth Watch faction |
| Marta Quillfeather | innkeeper, the Sunken Flagon | `game/people/data/inn_cast.json` |
| Wendel Marsh | farmer | `inn_cast.json` |
| Harl Tenpenny | carter | `inn_cast.json` |
| Odile Vane | priest | `inn_cast.json` |

Decision to flag (section 8):

- `inn_cast.json` places Marta and the inn regulars in **Brackenford**, not Belorgard.
- The valley's tavern is also called the Sunken Flagon (`valley_landscape_builder.gd:1837`).
- This spec uses Marta as Belorgard's innkeeper and Wendel, Harl and Odile as Belorgard residents,
  because the valley inn already carries her inn's name.
- If the lead prefers to keep the Brackenford cast separate, use a Chronicle-generated innkeeper
  instead and keep the schedule row.

Other residents:

- Belorgard's Chronicle residents (CTL 31: 10 families + 3 notables, `docs/HAMLET.md`) fill the
  farmer, baker, artisan, woodcutter, hunter, healer, bard and fisher roles
  (`hamlet_residents.gd:17`).
- They use Chronicle names where the Chronicle has them.
- Otherwise they draw a culture name through `RealmRng` stream `STREAM_GEN_NAME` (0x0201), seeded
  by (world seed, settlement id, lot, member index). This replaces "House %d %s".

### 2.4 Schedule tables

New file: `game/ai/resident_schedule_table.gd`. It wraps `NpcBrain.evaluate_base_routine` and maps
each NpcBrain state to a zone and an activity.

- Per-resident offsets come from stream `STREAM_PPL_SCHEDULE` (0x0505): ±0 to 20 minutes on each
  transition, and a choice between equivalent anchors. This keeps people from moving in lockstep.
- The four sample times below are what the acceptance test checks.

| Resident | Role (NpcBrain) | 06:00 | 12:00 | 18:00 | 00:00 |
|---|---|---|---|---|---|
| Orin Hartley | blacksmith | forge: dawn chores, lights the forge, sweeps | forge: hammering at the anvil | inn_tables: seated, drinking | home: asleep |
| Marta Quillfeather | tavernkeep | home: asleep (sleeps 23:30-07:00) | market: buying from stalls | inn_bar: tending bar, walks to tables | inn_bar: last orders, wiping down (closes 23:30) |
| Maelis Pryor | merchant | home: asleep | market: stall front, haggling | market: closing stall, counting | home: asleep |
| Vela Ashcombe | merchant | home: dressing | market: haggle pair with Dain Holloway | inn_tables: seated with guild | home: asleep |
| Dain Holloway | merchant | home: asleep | market: haggle pair with Vela Ashcombe | market → inn walk | home: asleep |
| Tessa Merrow | merchant (outfitter) | granary: loading cart bay | crossroads: checking a caravan in | inn_tables | home: asleep |
| Wendel Marsh | farmer | fields: walking to the rows | fields: working a row | market → home (market 13:30-15:00 earlier) | home: asleep |
| Harl Tenpenny | carter (merchant variant) | granary: hitching mule | east road: with his cart (road traffic, section 3) | inn_tables | home: asleep |
| Odile Vane | priest | shrine: dawn prayer, kneeling | market: almsgiving at a bench | shrine: evening prayer | home: asleep |
| Ser Aldric | noble / knight | yard: drilling alone | yard: drilling recruits | well: seated on bench | home: asleep |
| Torwald Reed | guard, day shift | crossroads: posting the day watch | patrol loop A | inn_tables | home: asleep |
| Garren Pike | guard, day shift | yard: drilling | patrol loop B | handing over at crossroads | home: asleep |
| Lyra Fenwick | guard, night shift | patrol loop A (ends 06:30) | home: asleep | crossroads: taking the watch | patrol loop A with lantern |
| Night watch (generated) | guard, night shift | patrol loop B (ends 06:30) | home: asleep | crossroads | patrol loop B with lantern |
| Rowan Ash | noble (clerk variant) | home | granary: tallying sacks | inn_tables | home: asleep |
| Edyth Barrow | priest (healer variant) | home | well: bench, tending a child | home door, seated | home: asleep |
| Baker (generated) | baker | home oven: baking (starts 04:30) | market: stall | home | home: asleep |
| Children (generated, 2-4) | child | home | well and green: playing | home doors | home: asleep |

Rules:

- If a zone is closed by a structure state, the resident uses the role's fallback zone. For
  example, `granary_burned` sends granary workers to the market.
- A resident with no free seat at a seated activity stands at the nearest free stand point (13 vox
  separation, as in the hamlet).
- Sleeping residents are inside and not drawn. They stay in Tier C (section 6).

### 2.5 Activities

All of these are poses and loops on the resident's `RigActor`, driven by commands. None of them
teleports.

| Activity | Behaviour | Sound / caption |
|---|---|---|
| Smith hammering | Stand at the anvil point. Hammer loop every 1.1 s: raise 0.5 s, strike, 0.6 s rest. Every 6-10 strikes, turn to the quench trough for 2 s | Hammer SFX positional. No caption (SFX captions only under the accessibility setting) |
| Innkeeper tending | Cycle bar point → one table seat → bar, 20-45 s at each, chosen by `STREAM_PPL_SCHEDULE` | Barks through the gate (2.8) |
| Traders haggling | Two residents at a haggle pair face each other 1.2 m apart and alternate gesture poses every 3-5 s | One haggle bark every 25-40 s per pair, through the gate |
| Farmers in fields | Walk a row start → end at 0.6 m/s with a stoop pose. At each end turn and pause 4-8 s | None |
| Watch patrol | Walk a 4-post loop at 1.2 m/s. At each post stop 8 s, turn toward the road. Night shift carries a lantern (light from the Gear prop; at most 2 lit) | `guard_patrol` bark chance 0.15 at posts, through the gate |
| Priest at shrine | Kneel 20-40 s, stand, bench 60 s | None |
| Children playing | Two children chase between 3 points near the well, speed 1.25 m/s, 30-60 s per round | Laughter SFX only |

### 2.6 Benches and seats

- Seats are World anchors (3.6): `{id, pos, yaw, kind: bench|chair|stool|ground}`. Each seat holds
  one person.
- The ActionFSM sit command is used as in `hamlet_npc_actor.gd` (sit when dist < 0.45).
- Elders, priests, scholars and clerks prefer benches (same rule as `hamlet_schedule.gd:704`).
- Seat claims go through `ai_director.gd`, which holds a reservation table. The first to claim a
  seat gets it, and claims release on leaving. Two residents never sit in one seat.
- When the player sits on a seat, residents re-route to another.

### 2.7 Make-way and head turns

**Make-way.** Keep the hamlet logic (`hamlet_npc_actor.gd:139-182`) and loop it over every
`player_slot`:

- start stepping aside at 1.25 m;
- hard sidestep at 0.85 m.

**Head turns.** New file: `game/ai/head_look.gd`. It turns the head bone only, not the body.

| Parameter | Value |
|---|---|
| Trigger | A player within 6 m, inside the resident's 120° front cone |
| Yaw limit | ±70° from body forward |
| Pitch limit | ±25° |
| Slew rate | 4 rad/s |
| Hold | 1.5-3 s (`STREAM_PPL_SCHEDULE`) |
| Cooldown | 8 s before the same resident looks at the same player again |

- If the target moves past 70°, the body turns too, but only when the resident is idle or seated.
- Busy residents (smith mid-strike, farmer mid-row) delay the look until their loop pauses.
- A greeting can fire with the look: `player_pass` trigger, 3 m, chance 0.3, through the gate.

### 2.8 Spatial bark rules (one caption on screen)

New file: `game/ai/ambient_bark_gate.gd`. It sits between every bark and every caption source on
one side and `CaptionStrip` on the other. The UI track owns `caption_strip.gd`, so the strip-side
changes are requests (section 7, UI-1).

| Rule | Value |
|---|---|
| Captions on screen at once | At most **1**, from all sources together |
| Lines per caption | **1**. No wrap and no ellipsis. A line that does not fit is not sent |
| Line length | ≤ 48 characters including the speaker name and separator (fits one line at 1080p in the strip font; **VERIFY IN LIVE PLAY**) |
| Gap between ambient barks | ≥ 6 s after the last caption leaves |
| Speaker cooldown | 25 s (`barks.json`) |
| Same line (symbol) cooldown | 40 s (`barks.json`) |
| Distance | Caption only if the speaker is within 12 m and on screen, or within 6 m behind the camera |
| Audible barks at once | 2 (`barks.json`); audio may play without a caption only under the 12 m rule |
| Merchant transaction bark | One per 20 s per merchant ("Fine goods, fair weight.", `valley_surfaces.gd:552`) |
| Priority | dialogue > combat-critical > bark > SFX caption. A higher priority replaces a lower one at once; a lower one is dropped, not queued, if it would wait more than 2 s |
| Over-head BarkLabel | Off by default; offered as a ClientPref. When on, it replaces the strip caption for that bark, so the bark still shows once |

All direct `push_caption` callers listed in 1.4 must route through the gate. The inn's triple
display becomes one display.

---

## 3. Roads

### 3.1 Road set

From `valley_landscape_builder.gd:495-555` (lengths approximate):

| Road | Length | Class |
|---|---|---|
| west_bridge_mill | ~260 m | arterial |
| east_caravan_highroad | ~255 m | arterial |
| north_quarry_road | ~210 m | arterial |
| south_watchtower_switchback | ~240 m | lane (passes the bandit camp at (-42,172)) |
| east_farmland_lane | ~110 m | lane |
| deepwood_glade_trail | ~160 m | trail |

Total about 1,235 m.

### 3.2 Who uses the roads

| Type | Make-up | Speed m/s | Behaviour |
|---|---|---|---|
| Traveller | 1-2 people, packs | 1.3 | Walks the road centre-line offset 0.9 m to the right; greets on pass (gate) |
| Cart | Covered trade wagon + 1 pack mule leading + carter walking or on the box | 1.1 | Mule 2.2 m ahead of the wagon; wheel rotation = distance / wheel radius (no sliding); arc-length movement |
| Mule train | 2-3 pack mules + 1 drover | 1.0 | `pack_mule_train` from `CaravanVoxelBuilder` |
| Pilgrim | 1-3 in plain robes | 0.9 | Stops at the wayside shrine (3.4) |
| Hunter | 1, bow, sometimes a hound | 1.4 | Leaves the road toward woods; uses hunter lean-tos |
| Watch rider (later) | Not in scope until mounts exist | n/a | n/a |

Sources:

- Chronicle caravans first: `session.valley_map.active_road_caravans()` (`valley_map.gd:461`),
  `CaravanRouteSim`, `RegionSchedules`.
- Filler groups pad the density after that.
- Filler composition comes from `STREAM_ECO_CARAVAN` (0x0403) for carts and
  `STREAM_TRV_ENCOUNTER` (0x0C01) for travellers, pilgrims and hunters, seeded by
  (world seed, road id, slot index, in-game day).

### 3.3 Density and the slot ring

Each road has fixed slots per direction. A slot's position along the road is a conveyor: base
`s = (slot_index * spacing + speed * t) mod length`, plus a bounded wobble of ±40 m from its own
seeded phase. Results:

- Traffic is deterministic and needs no simulation when nobody is near (Tier C is a formula).
- Groups never bunch beyond what the spacing allows.

| Class | Spacing per direction | Groups per km (both directions) | Carts |
|---|---|---|---|
| Arterial | 220 m | ~9 | ≥ 1 cart slot per direction per road |
| Lane | 400 m | ~5 | 0-1 |
| Trail | 400 m | ~5 | 0 |

Time of day:

| Hours | Share of groups moving | The rest |
|---|---|---|
| 07:00-17:30 | 100% | n/a |
| 17:30-21:00 | 60% | Camp at the nearest campfire vignette |
| 21:00-05:00 | 30% | Camp |
| 05:00-07:00 | Ramps from 30% to 100% | Break camp |

At the road end, a group passes the valley edge or the town gate and its slot moves to the other
direction. It does not jump: the hand-over happens out of view (3.5).

### 3.4 Vignette hooks

World places vignettes (`docs/VOXEL_WORLD_OVERHAUL_SPEC.md`). AI only animates them through the
anchor contract in 3.6.

| Vignette | Who uses it | Behaviour | Hours |
|---|---|---|---|
| Wayside shrine (88,-6) | Pilgrims, Odile Vane | Kneel 20-40 s, then continue | Any; most at dawn and dusk |
| Travelling cart rest | Carts | Cart parks in the bay, mule grazes, carter sits 2-5 in-game minutes, then rejoins its slot | Any |
| Hunter lean-to | Hunters | Hunter sits or skins at the lean-to; hound lies down | 05:00-09:00, 16:00-20:00 |
| Charcoal clearing | Collier (generated) | Rakes the clamp, carries wood; smoke from World | 06:00-18:00 |
| Bandit camp (-42,172) | Bandits (section 5) | Road traffic thins to zero within 80 m of the camp centre until `bandits_cleared`; then normal | Any |
| Roadside campfire | Camped groups | 1-3 seated around the fire point; one stands at times | 17:30-07:00 |

### 3.5 Spawn and despawn around the player

| Rule | Value |
|---|---|
| Spawn ring | A slot is given a body when it comes within 160 m of any player |
| Fade in | 0.6 s dither fade |
| Despawn | Beyond 200 m from every player, or beyond 170 m and out of every view |
| No pop in view | Never spawn or despawn within 90 m in any player's view frustum; wait until the slot is out of view or beyond range |
| Max bodies | 4 carts, 12 road people in Tier A/B (section 6 caps) |
| Chronicle states | `caravan_raided` removes that caravan's slot for the in-game day; `bandits_cleared` lifts the camp thinning |

Interaction with the player:

- Carts slow at 8 m and stop at 4 m when a player stands on the road ahead. They wait, then roll
  on when the path is clear for 1.5 s.
- Travellers step 1.2 m to the verge and pass.
- Nothing on the road pushes a player.

### 3.6 Contract needed from World

AI needs this from `VOXEL_WORLD_OVERHAUL_SPEC.md`. It goes to World as request W-1.

```
Vignette anchor:
  { id: String, type: "shrine"|"cart_rest"|"hunter_leanto"|"charcoal"|"bandit_camp"|"campfire",
    pos: Vector3, yaw: float, road_id: String, s_along_m: float,
    seats: [ {pos, yaw} ], fire: Vector3?, cart_bay: {pos, yaw}?, work_points: [ {pos, yaw, kind} ] }
Road spline:
  sample(road_id, s_m) -> {pos, tangent}; length(road_id) -> float; class(road_id) -> "arterial"|"lane"|"trail"
Town anchors:
  seats [{id, pos, yaw, kind}], stand points, work points per landmark (2.2)
```

Until that lands, AI reads the polylines in `valley_landscape_builder.gd:495-555` and keeps
placeholder offsets in `data/ai/belorgard_places.json`.

---

## 4. Wildlife

New file: `game/ai/wildlife_herds.gd`.

### 4.1 Placement

- Placement is deterministic per 64 m cell, using stream `STREAM_MON_SPAWN` (0x0904) seeded by
  (world seed, cell x, cell z).
- Species weights come from the biome fauna list (`temperate_meadow`: deer, boar; rabbit,
  hedgehog, field_mouse; skylark, crow, barn_owl).
- No placement within 60 m of town or within 40 m of the bandit camp or wolf den.
- The existing stag herd at (158,108), r 28, stays as a fixed herd.
- Deer graze in the open within 30 m of a wood edge. Rabbits sit on verges. Birds sit on fences
  and roofs and walk the fields.

### 4.2 Flee radius by gait

Flee radius = ForageHunt `spook_dist` × gait multiplier. The gait is read from the player's
`RigActor` state for every `player_slot`; the closest frightening player wins.

| Gait | Multiplier |
|---|---|
| Sneak (crouch, 1.3 m/s) | 0.45 |
| Walk (2.8 m/s) | 0.8 |
| Run | 1.0 |
| Sprint (5.0 m/s) | 1.6 |

| Animal | Base (spook_dist) | Sneak | Walk | Run | Sprint | Wary at |
|---|---|---|---|---|---|---|
| Deer | 13 | 6 | 10 | 13 | 21 | 1.6 × flee radius |
| Red deer (stag) | 14 | 6 | 11 | 14 | 22 | 1.6 × |
| Boar | 11 | 5 | 9 | 11 | 18 | 1.6 × (boar may stand and face instead; 25% from `STREAM_MON_BESTIARY`) |
| Fox | 15 | 7 | 12 | 15 | 24 | 1.6 × |
| Birds | n/a | 3 | 5 | 7 | 11 | 1.6 × |
| Rabbit | n/a | 2.5 | 4 | 6 | 9 | 1.6 × |

This replaces the 16 / 9 m stag rule (`valley_combat_encounters.gd:34-37`, 1745). Sneak becomes
useful: at sneak gait a deer lets the player within 6 m.

Other triggers:

- Combat within 30 m makes animals flee.
- An arrow impact within 8 m makes them flee.
- A cart passing within 10 m makes deer go wary.

### 4.3 Reactions

| State | Behaviour |
|---|---|
| Grazing | Head-down loop 4-10 s; head-up look 1-2 s; steps 0.5-1 m |
| Wary | Head up and turned toward the threat, ears / tail tell, still. Returns to grazing after 6 s with no closer approach |
| Fleeing (deer) | Bound at 7-9 m/s for 25-40 m, biased toward the nearest wood edge, away from the threat. Herd members follow the lead within 0.3 s |
| Fleeing (birds) | Lift off, fly 20-40 m to another perch or out of the area |
| Fleeing (rabbit) | Zig-zag dash 8-15 m into cover |
| Recovering | Out of sight of the threat for 20 s → resume grazing where they are |

Animals keep inside the ±225 m valley bounds (current clamp, line 1762).

---

## 5. Combat AI

### 5.1 Port onto the shared combat stack

Valley enemies move from dictionaries to real actors:

- `RigActor` for bandits (and a quadruped variant for wolves, using the Gear wolf rig).
- `ActionFSM` for windup → active → recover.
- `HitSweeper` for swept-arc hits.

This is the same stack the player and inn fighters use (`inn_npc.gd`), so block, parry and dodge
work the same way against everyone.

New files:

| File | Purpose |
|---|---|
| `game/ai/combat_brain.gd` | Shared base: perception, target choice per `player_slot`, token requests, leash |
| `game/ai/bandit_brain.gd` | Skirmisher, Cleaver, Marksman and duelist behaviours |
| `game/ai/wolf_pack_brain.gd` | Pack roles, circling, howl, lunge |
| `game/ai/attack_token_pool.gd` | Per-target melee and ranged tokens from `group_fights.json` |
| `data/ai/combat_enemies.json` | Timings in 5.4 and 5.5; replaces specs in `valley_combat_encounters.gd:448-536`, 722-790 |

`valley_combat_encounters.gd` keeps the spawn anchors, loot and Chronicle deed hooks
(`kill_bandit_captain` and others) and drops its FSM.

`tick_encounters` takes the list of player slots instead of one `player_pos`. Each enemy picks a
target slot: the nearest that damaged it in the last 5 s, otherwise the nearest visible.

### 5.2 State machine (all hostiles)

```
IDLE / PATROL / GRAZE-DEN
   | sees or hears a player (perception)            
   v                                                 
ALERT (0.6-1.2 s: turn, call out or howl; no attack) 
   v                                                 
ENGAGE ---- holds token? ----> ATTACK (ActionFSM windup -> active -> recover)
   |  no token: hold ring at 2.5-4.5 m, strafe          |
   |                                                    v
   |<--------------------------------------------- RECOVER (punish window)
   |  stagger (poise broken) -> STAGGERED -> ENGAGE
   |  leash condition -> RETURN (walk home, no attack) -> RESET -> IDLE
   |  morale break -> FLEE (bandits) / BREAK_OFF (wolves)
```

- ALERT always comes before the first attack, so no enemy attacks on the frame it notices the
  player.
- Group alerts (`_alert_bandit_camp`, `_alert_wolf_pack`) still wake the group. Each woken member
  enters ALERT with a staggered delay of 0.2-0.8 s (`STREAM_MON_HUNT`), not all at once.

### 5.3 Telegraph rules (every bandit and wolf attack)

| Rule | Value |
|---|---|
| Windup floor | Every hostile windup = max(data value, **0.40 s**), applied in code when specs load. A unit test fails if any table value is below 0.40 |
| Readable pose early | The pose reaches ≥ 50% of its peak by 0.20 s into windup. Replace the smoothstep at line 1578 with ease-out, so the pose moves fast first and then holds |
| Tracking | Turn at 6 rad/s until the commit point (60% of windup), then 1.5 rad/s, then 0 during active |
| Lunge path | Wolf lunge direction and distance are fixed at the commit point: straight, 2.5 m. No homing during active (fixes line 1675) |
| Sound tell | Each attack has a windup sound at windup start (bandit grunt or weapon scrape, wolf snarl); captioned only under the accessibility setting |
| Visual tell | Bandits: weapon raise matching the attack direction (ActionFSM directional windups). Cleaver overhead also has a 0.1 s flash on the axe head at the commit point. Wolves: crouch, lip curl, hackles rise (`MONSTERS.md:303`) |
| Hits | `HitSweeper` swept arc from the weapon or jaw. No distance checks |
| Player defence | Dodge i-frames respected. Block counts only within the front 120° of the player's facing. Parry window and values come from the Combat spec |

Data change via the lead: raise `data/monsters/archetypes.json` `pack_hunter` bite windup from
0.35 to 0.45. The code clamp covers the other 14 archetype attacks under 0.4 s, but the data
should say what plays. Those 14 should be listed and raised in the same change.

### 5.4 Bandits

**Crag Skirmisher** (falchion + buckler). Strafes at 3-4 m, attacks in quick pairs, blocks often.

| Attack | Windup | Active | Recover | Notes |
|---|---|---|---|---|
| Light slash | 0.45 | 0.15 | 0.50 | Direction varies (left, right, overhead) |
| Combo second hit | 0.40 | 0.15 | 0.75 | Only after a light slash; the longer recover is the punish window |
| Buckler bash | 0.50 | 0.12 | 0.60 | Low damage, poise damage; used when the player blocks twice in a row |

**Ironhand Cleaver** (great_dane_axe, guard_break). Slow and heavy, pushes forward.

| Attack | Windup | Active | Recover | Notes |
|---|---|---|---|---|
| Overhead chop | 0.85 | 0.20 | 1.10 | Guard break. Hyper-armour from 0.30 s into windup: poise damage taken × 0.3 |
| Sweep | 0.65 | 0.22 | 0.90 | Wide arc |

**Watchtower Marksman** (recurve_bow). Keeps 10-22 m, relocates after 2 shots, kicks if pressed.

| Attack | Windup | Active | Recover | Notes |
|---|---|---|---|---|
| Bow draw and loose | 1.00 | 0.10 | 0.90 (reload) | Needs a ranged token. Visible draw; the arrow is a real projectile and can be dodged sideways |
| Kick | 0.50 | 0.12 | 0.70 | When a player is within 2.5 m; then backs off |

**Ser Aldric** (duelist; training duels and a possible fight). Keep 0.55 / 0.16 / 0.52, add a
0.40 s feint that cancels into a real 0.55 s attack. A feint may never shorten the real windup.

Morale (`group_fights.json` morale). Bandits flee when:

- their group has lost half its members, or
- they are below 20% HP with no ally within 10 m.

Fleeing bandits run toward the camp and do not attack.

### 5.5 Wolves

Pack roles follow `group_fights.json` roles and `behaviours.json` `hunt_pack`:

- **Alpha** (front): holds in front of the target and draws attention.
- **Stalker** (flanker): circles at a 70° flank angle.
- **Runner** (striker): makes most lunges.

| Phase | Behaviour |
|---|---|
| Alert | The alpha howls for 1.2 s (standing, head up). No wolf attacks during the howl |
| Circling | Ring at 4.5-6 m around the target at 2.4 m/s, alternating direction every 3-6 s |
| Chase | When the target is beyond 8 m, chase at 5.4 m/s (slower than the 9 in `pack_hunter`, so a sprinting player at 5.0 m/s can gain only a little; **VERIFY IN LIVE PLAY**) |
| Lunge | One lunge token per pack. A wolf with the token telegraphs, then lunges |
| Break off | When 2 wolves are below 40% HP (`give_up_wounded` 2), or at the leash, the pack withdraws to the den |

| Attack | Windup | Active | Recover | Notes |
|---|---|---|---|---|
| Lunge | 0.50 | 0.25 | 0.80 | Crouch, snarl, hackles. Fixed straight 2.5 m |
| Nip | 0.40 | 0.12 | 0.55 | Close range only, low damage, from the flanker |

Wolves avoid fire: no approach within 3 m of a burning fire or torch fire point (heat repel,
species data).

### 5.6 Attack-slot tokens

`attack_token_pool.gd`, one pool per target `player_slot`, using `data/combat/group_fights.json`:

| Difficulty | Melee tokens | Ranged tokens |
|---|---|---|
| story | 1 | 2 |
| easy | 2 | 2 |
| normal | 3 | 2 |
| hard | 4 | 2 |
| brutal | 5 | 2 |

Additional rules on top of the data:

- At most **1** enemy in windup or active against a given target at a time, whatever the token
  count. Tokens let enemies close in; the windup lock decides who swings.
- At least **0.35 s** between the end of one enemy's active and the start of the next enemy's
  windup on the same target.
- One lunge token per wolf pack.
- Tokenless enemies hold a ring at 2.5-4.5 m (`group_fights.json` ring wait radius) and strafe.
  They may block and reposition but not attack.
- A token is returned when its attack's recover ends, or when the holder is staggered or leaves
  ENGAGE.

### 5.7 Leash

| | Bandits | Wolves |
|---|---|---|
| Home | Camp centre (-42,172) | Den (108,136) |
| Leash if | Target is more than 40 m from home, or 10 s with no line of sight and no damage taken | Target is more than 35 m from the den, or the break-off condition (5.5) |
| Return | Walk home at 2.2 m/s; no attacks; ignore the player unless damaged | Trot home at 3.0 m/s |
| On arrival | Regain full HP and poise; return to patrol or idle | Same |
| Re-aggro | Allowed only after the reset completes, or if damaged on the way back | Same |
| Combat flag | When all hostiles targeting a slot are in RETURN, RESET or IDLE, `is_player_in_combat(slot)` returns false | Same |

Regaining full HP is the usual Souls convention. Whether to keep it is a live-play decision
(section 8).

### 5.8 Readability

- Enemies never stand inside the player capsule. They use separation steering at 0.9 m plus a
  capsule `test_move`.
- Enemies off screen do not attack. They may hold the ring or reposition into view. Exception:
  archers already firing can loose one shot from off screen, with the draw sound still at 1.00 s.
- Each attack direction has a distinct pose (ActionFSM directional windups).
- Hit reactions use the shared HITSTUN 0.28 s (ActionFSM).
- Poise break gives a stagger of at least 1.2 s, during which the enemy cannot attack.

### 5.9 Shared numbers with the Combat spec

| Number | Owner | Value assumed here |
|---|---|---|
| Player dodge i-frames | Combat | 0.28 s (`DODGE_IFRAMES`) |
| Hold threshold | Combat | 0.22 s (`HOLD_T`) |
| Hitstun | Combat | 0.28 s (`HITSTUN`) |
| Block cone | Combat (AI asks for 120°) | front 120° |
| Parry window, stamina costs, poise damage per weapon | Combat | from COMBAT_CONTROLS_AUDIT_SPEC |
| Enemy windup / active / recover | AI | Tables 5.4, 5.5 |
| Enemy poise and HP | AI, checked with Combat | Current values (1.3) until Combat tunes them |
| Telegraph floor 0.40 s | Shared gate | Both specs |
| Third-person vs first-person tuning | Combat (one FSM, per-view profile) | Enemy timings are the same in both views. If Combat's first-person profile needs longer tells, it scales enemy windup per view, never below 0.40 s |

---

## 6. Performance

### 6.1 LOD tiers

New file: `game/ai/ai_director.gd`. It owns every agent, assigns tiers by distance to the nearest
player (over all `player_slot`s), and spreads updates across frames.

| Tier | Range | Update | Body | Cap |
|---|---|---|---|---|
| A, full | ≤ 40 m | Brain 10 Hz (staggered); combat FSM and HitSweeper every physics frame; head-look and make-way | Full rig, collision | 12 humanoids |
| B, reduced | 40-120 m | Brain 2 Hz; kinematic movement along a path, no collision; no head-look | Rig, simplified pose loop | 24 humanoids |
| C, sim-only | Beyond 120 m, or indoors / asleep | Director 1 Hz; positions from schedule and slot-ring formulas | None | No limit (data only) |

Other caps:

| Group | Cap |
|---|---|
| Wildlife | 30 instances drawn (Tier B wildlife uses baked pose MultiMesh) |
| Carts | 4 drawn |
| Lit lanterns (night watch) | 2 |

Hysteresis is 5 m on each tier boundary. Combat agents in ENGAGE or ATTACK stay Tier A whatever
the distance.

### 6.2 Budgets

| Budget | Target |
|---|---|
| AI CPU (all brains, director, gate) | ≤ 2.0 ms per frame, p95 |
| AI physics (capsule moves, sweeps) | ≤ 1.0 ms per frame, p95 |
| AI draw calls | ≤ 60 of the 350 total (the World 3.6 character reserve; revision 2, was 80) |
| Frame rate | 60 FPS 1% lows at 1080p High (project bar) |

Draw-call arithmetic:

- 12 Tier A humanoids × 15 draw calls = 180. That alone is over half the budget.
- At the valley's 7-call compaction it is 84.
- So AI needs a single-draw-call rig from Gear: request G-1, a rigid-skinned single-mesh
  `VoxelRig` with bone transforms in a skeleton or a vertex texture.
- Fallback order if G-1 is late:
  1. 7-call compaction for all Tier A and B people;
  2. lower the Tier A cap to 8;
  3. Tier B humanoids as baked-pose MultiMesh.

**VERIFY IN LIVE PLAY** with the profiler.

**Revision 2, measured.**

- Shadows are not a fraction of the main pass. A mesh that casts a shadow is drawn once in the
  main pass and once more in every shadow cascade that covers it: 4 cascades at High
  (`game/polish/graphics_quality.gd`), 5 passes beside a shadowed light. A casting person on a
  single-mesh rig costs up to 5 or 6 draw calls, not 1.5. `tools/ai_budget` now models this and
  `docs/ai-budget/BUDGET.md` is regenerated.
- So the budget limits who casts: five residents and one road group (D-17). Tier B people,
  rabbits, birds, props and lantern glow cast nothing.
- People are one skinned mesh each (D-15); carts and mules are two MultiMesh batches; wildlife is
  four.
- Measured at the 12:00 market peak (14 residents, 12 road people, 2 carts drawn): the AI
  characters cost **32** draw calls from the square and **52** from inside the stalls. The worst
  case in the model for the same scene is 58.
- Measured, and not AI's: from inside the stalls the frame is 408 draw calls, 356 of them with
  every AI character hidden.

### 6.3 Determinism

- All AI randomness uses `RealmRng` streams:

  | Stream | Id | Used for |
  |---|---|---|
  | STREAM_PPL_SCHEDULE | 0x0505 | Schedule offsets, idle choices, head-look holds |
  | STREAM_ECO_CARAVAN | 0x0403 | Carts |
  | STREAM_TRV_ENCOUNTER | 0x0C01 | Travellers, pilgrims, hunters |
  | STREAM_MON_SPAWN | 0x0904 | Wildlife placement |
  | STREAM_MON_BESTIARY | 0x0905 | Animal temperament |
  | STREAM_MON_HUNT | 0x0906 | Combat choices |
  | STREAM_CNT_TEXT | 0x0B0B | Bark line choice |
  | STREAM_GEN_NAME | 0x0201 | Names |

- Each draw is keyed by (world seed, agent id, in-game minute or attack index). Results do not
  depend on frame rate or on update order.
- New AI files may not call `randf`, `randi` or `RandomNumberGenerator`. The existing uses in
  `npc_dummy.gd:17` and `rig_actor.gd` move to `RealmRng` in the same change set (code item AI-12).
- No player singletons. Every per-player value is keyed by `player_slot`.
- Agents free their nodes on despawn. An orphan-node count check runs in the headless test.

---

## 7. Prioritised code changes

Order is by player impact and dependencies. "Gate" lines are the acceptance checks from the
handoff AI gate. Every check is a script assertion or a screenshot.

| # | Change | Files | Depends on | Acceptance |
|---|---|---|---|---|
| AI-1 | Caption gate: one caption, one line, cooldowns, distance, priority; route every direct `push_caption` caller and the shop bark through it; inn shows one display | new `game/ai/ambient_bark_gate.gd`; callers in 1.4; UI-1 for the strip | UI-1 | **Gate:** headless 10-minute valley run and a 120 s scripted fight: `CaptionStrip.visible_caption_count() <= 1` on every frame; every shown label has `get_line_count() == 1`. 20 purchases in 60 s produce ≤ 3 transaction captions |
| AI-2 | Telegraph floor, early readable pose, commit-point tracking, fixed lunge, swept hits, dodge and block facing | `valley_combat_encounters.gd` (then AI-5 files); `data/monsters/archetypes.json` via the lead | Combat spec numbers | **Gate:** log windup→active for every enemy attack in a 120 s scripted fight against 3 bandits + 3 wolves; every value ≥ 0.40 s; pose at 0.20 s ≥ 50% of peak; a unit test fails on any table windup < 0.40. A scripted sidestep of 2 m at the commit point makes the lunge miss |
| AI-3 | Leash and combat-flag reset | `valley_combat_encounters.gd` then `combat_brain.gd` | none | **Gate:** aggro the wolf pack, move the player 60 m from the den in a straight line at sprint. Within 8 s of crossing 35 m every wolf is in RETURN; within 20 s every wolf is within 10 m of the den; `is_player_in_combat(slot)` is false. Same test for bandits at 40 m |
| AI-4 | Attack tokens and windup lock | new `attack_token_pool.gd`; reads `group_fights.json` | AI-2 | In the 120 s fight log, at most 1 enemy in windup or active per target on every frame; gap between one active end and the next windup start ≥ 0.35 s |
| AI-5 | Port enemies to RigActor + ActionFSM + HitSweeper; per-slot targets | new `combat_brain.gd`, `bandit_brain.gd`, `wolf_pack_brain.gd`, `data/ai/combat_enemies.json` | AI-2..4; Gear wolf rig (G-2) | Two-slot headless test: each slot is targeted by at least one enemy; no `player_pos` singleton in the new files (grep) |
| AI-6 | Valley clock | new `game/ai/valley_clock.gd`, `data/ai/valley_clock.json` | none | Headless: setting minute 360, 720, 1080, 0 returns those from `minute_of_day()`; at time scale 20, 60 real seconds advance 20 in-game minutes (±1) |
| AI-7 | Residents: named cast, schedule table, places, seats, activities | new `resident_agent.gd`, `resident_schedule_table.gd`, `belorgard_places.gd`, `data/ai/belorgard_places.json`; replaces `valley_world.gd:755-926` villagers | AI-6, W-1 (placeholders until then) | **Gate:** headless, sample at 06:00, 12:00, 18:00, 00:00 after 30 simulated in-game minutes of settling; ≥ 90% of non-sleeping residents are within 6 m of their scheduled anchor; no two residents share a seat; every resident has a non-generic name (no "House "). Captures C1-C4 |
| AI-8 | Make-way and head-look | new `head_look.gd`; make-way loop over `player_slot` | AI-7 | Headless: player walks a line past 5 residents at 2 m; each turns the head toward the player within 1 s; no body intersects the player capsule; head yaw never exceeds 70° |
| AI-9 | Road traffic: slot ring, carts with mule, vignettes, spawn rules | new `road_traffic.gd`; replaces `valley_world.gd:823-943` caravans | AI-6, W-1, G-3 (cart, mule rigs) | **Gate:** probe at east_caravan_highroad s = 60 m, 10:00. Over 10 in-game minutes, at every 1-minute sample (10 of 10): ≥ 1 road group within 150 m; ≥ 1 cart on some arterial road. No body spawns or despawns within 90 m inside the camera frustum (logged). Capture C5 |
| AI-10 | Wildlife herds, gait flee radii, deterministic placement | new `wildlife_herds.gd`; replaces stag code at `valley_combat_encounters.gd:1745-1770` | AI-6 | **Gate:** at every sample of the AI-9 run, ≥ 3 wildlife groups within 80 m of a road and ≥ 1 within 150 m of the probe. Headless: player approaches a grazing deer at each gait; flee starts at 6 / 10 / 13 / 21 m (±1 m). Same seed gives identical placement on two runs. Capture C6 |
| AI-11 | AI director, LOD tiers, budgets | new `ai_director.gd` | AI-7, AI-9, AI-10 | Headless counters: Tier A humanoids ≤ 12, Tier B ≤ 24, wildlife drawn ≤ 30, carts ≤ 4 at every sample. Live-play profiler: AI CPU p95 ≤ 2.0 ms, physics ≤ 1.0 ms, AI draw calls ≤ 80 (**VERIFY IN LIVE PLAY**) |
| AI-12 | RNG clean-up and orphan check | `npc_dummy.gd:17`, `rig_actor.gd` RNG → RealmRng; orphan count in tests | none | Lint finds no `randf`, `randi` or `RandomNumberGenerator` in `game/ai/`, `npc_dummy.gd`, `rig_actor.gd`. Orphan node count after a 10-minute run with spawns and despawns equals the count at start |

### 7.1 Requests to other tracks

| Id | Track | Request |
|---|---|---|
| UI-1 | UI (`caption_strip.gd`) | A one-caption, one-line mode: `max_visible_captions = 1`, autowrap off, `visible_caption_count()` and per-label `get_line_count()` exposed for tests. Style per `docs/UI_STYLE.md` (upright text, 4.5:1 contrast). Optional over-head bark labels as a ClientPref, default off |
| G-1 | Gear (`game/rig/**`) | Single-draw-call rigid-skinned `VoxelRig` (bones as a skeleton or vertex-texture transforms), same 1/16 m gear grid; head bone exposed for head-look |
| G-2 | Gear | Wolf rig on the shared rig stack (from `monster_rig_builder.gd`), with crouch, hackles and lunge poses; deer and rabbit rigs with graze and flee poses. Grid for animals per decision D-5 |
| G-3 | Gear | Animated cart (wheel bones) and pack mule (walk and graze loops) from `CaravanVoxelBuilder` |
| W-1 | World | Anchor contract in 3.6: road spline API, vignette anchors, town seats, stand and work points |
| C-1 | Combat | Confirm the numbers in 5.9, the 120° block cone and the per-view scaling rule; own the player HP floor at `living_valley.gd:2711` |
| W-2 | World | Revision 2: a sky clock that advances and exposes `get_hour()` and a day counter; AI follows it (D-10) |
| UI-2 | UI | Revision 2: captions pushed by other systems still carry role ids ("Traveller:", "Wayfarer:") and long lines; route them through `AmbientBarkGate.say` or give them a named speaker and 48 characters |

Revision 2 status: UI-1 is met from the AI side by setting `max_visible_captions = 1` on the bound
strip. G-1 is stood in for by `CrowdRig` (D-15). G-2, G-3 and W-1 are stood in for by AI box meshes
and anchors in `data/ai/belorgard_places.json` (D-14). The full list with file names is in the
track's request file.

### 7.2 Required captures

All at 1080p High in the Living Valley, with the debug overlay off unless stated.

| Id | What | Pass |
|---|---|---|
| C1 | Market and forge at 06:00 | Orin Hartley at the forge on chores; stalls closed; Odile at the shrine (second shot) |
| C2 | Market at 12:00 | Haggling pairs at stalls; Orin at the anvil mid-strike; patrol visible |
| C3 | Inn and well at 18:00 | Marta at the bar; guild members seated; Ser Aldric on the well bench |
| C4 | Streets at 00:00 | Night watch with lantern on patrol; Marta closing; streets otherwise empty |
| C5 | East highroad, 10:00 | Cart with mule leading; at least one traveller; cart-rest vignette in use (second shot) |
| C6 | Meadow with deer, 10:00 | Herd grazing; second shot 1 s after the player sprints toward them, herd bounding toward the wood |
| C7 | Bandit fight, frame-step | Three consecutive shots of a Cleaver overhead: windup start, 0.20 s, commit flash. Only one attacker in windup |
| C8 | Wolf fight | Alpha howling; then circling ring; then a lunge telegraph (crouch, hackles) |
| C9 | Caption strip during a busy moment | One caption, one line, over a shop purchase and combat |

### 7.3 Verify in live play

These cannot be checked headless or from code:

1. Time scale 20: does a day feel long enough to see each schedule phase, short enough to see
   night?
2. Road density (about 9 groups per km on arterials): is the road busy without crowding?
3. Wildlife flee radii: can a player sneak close enough to see a deer well, and does sprinting
   clearly scare animals?
4. Telegraph readability in both third and first person, especially the Cleaver overhead and the
   wolf lunge.
5. Wolf chase speed 5.4 m/s against player sprint 5.0 m/s: can a player escape to the leash?
6. 48-character line limit: does it fit on one line in the strip font at 1080p and at the UI's
   other supported resolutions?
7. Frame cost: AI CPU, physics and draw calls against 6.2 in town at noon with traffic on the
   highroad.
8. Head-look: does a 1.5-3 s look read as noticing, not staring?
9. Which culture and biome the valley shows for Belorgard (1.2).
10. Whether the valley clock advances during play today (1.5).

---

## 8. Decisions for the local session

| Id | Decision | Default in this spec |
|---|---|---|
| D-1 | Valley time scale | 20 in free-running mode only; in play the AI follows the sky clock (D-10) |
| D-2 | Belorgard culture: hearthfolk (valley today) or imperial (Chronicle) | Follow the Chronicle (imperial); names and dress follow that |
| D-3 | Marta Quillfeather and the Brackenford inn regulars as Belorgard residents | Yes, because the valley inn is already the Sunken Flagon |
| D-4 | Road density | Arterial 220 m spacing, about 9 groups per km |
| D-5 | Animal grid: 1/32 m (current wolf and deer rigs, allowed for critters by STYLE_RULES.md:34) or 1/16 m | Keep 1/32 m for animals |
| D-6 | Enemies regain full HP on leash reset | Yes |
| D-7 | Over-head bark labels as an option | Offered, default off |
| D-8 | How far to take the skinned rig (G-1) before shipping AI-7 | Revision 2: not needed. AI-7 ships on a one-mesh `CrowdRig` (D-15) with the full Tier A cap of 12 |

Revision 2 outcomes for the others: D-2 the names and dress come from the Chronicle through
`NpcAssembler`; D-3 yes; D-4 replaced by the caps (0a.2, traffic); D-5 animals are AI stand-ins
until Gear's rigs (D-14); D-6 yes (D-26); D-7 not built. Decisions D-9 to D-33 are in 0a.3.
