# Camera, controls and combat: audit and spec (Package D)

Status: revised 2026-12-15 against the Phase 0 baseline and built on `claude/overhaul-camera` (section 0 lists what changed). Originally a proposal, written 2026-12-14 against origin/main `fb3428b` (Godot 4.8-beta5). Nothing here was run or rendered; the GDExtensions are Windows-only. Every claim below cites the code it came from. Anything that needs eyes on a running game is marked **VERIFY IN LIVE PLAY**.

Scope (track: Camera and combat): camera, lock-on and aiming in `game/actors/player/**` and `game/rig/view_model.gd`; `game/combat/{action_fsm, hit_sweeper, vitals, ranged_arrow_projectile, weapon_loadout_controller}.gd`; `game/combat/vfx/**`. The Gear track owns the rig, `weapon_kit.gd`, the mesh factory and the spawn/loadout functions in `living_valley.gd`. The AI track owns `valley_combat_encounters.gd`. Where a change here needs a line in a file another track owns, section 8 says so and names the file.

Decisions already made (not reopened here): the hero is scale 1.0, the same size as a villager; third person is the default camera, centred behind and slightly above the hero, with lock-on; a shoulder offset is a ClientPref; V toggles first person; third-person combat is Souls-like and first-person combat is Skyrim-like, from one FSM with a tuning profile per view; gear sits on the 1/16 m voxel grid; everything is per `player_slot`; input only through `data/input/actions.json`; RealmRng or integer hashes only; 60 FPS on 1% lows and at most 350 draw calls.

Contents
1. Audit
2. Camera spec
3. Mouse capture policy
4. Combat: one FSM, two tuning profiles
5. Aiming
6. VFX and audio
7. Input
8. Prioritised code changes, acceptance lines and captures
9. Decisions for the local session (live play)

---

## 0. Phase 1 revision against the baseline (2026-12-15, camera and combat track)

Written after reading `docs/visual-audit/BASELINE.md` and its frames, and after building sections 2 to 7 on branch `claude/overhaul-camera`. Where this section and the text below disagree, this section is what was built. Numbers with a tool name after them were measured by that tool; `docs/visual-audit/camera/README.md` has every gate.

What the baseline showed, against section 1: the third-person camera is centred and close and the hero covers the middle third of every frame, the bandit in `11a` included (1.2 and 1.13 were right; the stretch to 1.36 makes it worse than 1.1 computed); no target bar, telegraph or block spark is visible in `11a` or `11b` (1.11 was right); the title backdrop camera is inside geometry (not in the audit; not in this track's files, requested).

Decisions, one line each:

1. **Camera numbers.** Pivot 1.40 m, boom 4.0 m (wheel 2.0 to 4.5), default pitch -0.24 rad, vertical FOV 52, and a look-above tilt of 0.10 rad (the lens looks 0.10 rad above the boom's line). `framing.py`: head top 45% up the frame, feet 6%, crosshair above the head, 0 warnings.
1a. **A stretched hero keeps the framing.** Pivot, boom and shoulder are multiplied by the rig's height scale (`PlayerController.body_scale`), so the valley's 1.36 hero fills the same share of the frame as a scale-1.0 one; when the Gear track removes the stretch the camera needs no change.
1b. **Ground clearance.** The lens is lifted to stay 0.40 m above the collision under it (`TP_GROUND_CLEAR`), because paving and plinths are drawn above their colliders; it cut the frames inside drawn paving from 211 to 132 in the windowed sweep.
1c. **Where a block spark goes.** At the hero's shoulder height, half-way to the attacker but at most 0.9 m out (guard height in first person), thrown up and toward a camera behind the hero, up and away in first person; at the chest centre the hero's own back hid it.
2. **Why the tilt and not the spec's -0.16 pitch.** At 3.8 m and -0.16 the head top sits at 56%, on the crosshair, and `framing.py` flagged it (F02); only a tilt or a lower pivot moves the hero down without moving the camera into the ground, and the tilt keeps the boom turning about the head.
3. **Locked framing.** The locked camera sits 0.50 rad to one side of the hero-target line with a 0.70 m shoulder on that side, and keeps the side it was on when the lock was taken; the spec's midpoint rule put the hero on top of the target.
4. **Lock switch.** A switch never takes a target more than 100 degrees round from the current one (the spec had no limit and would lock a target behind the hero).
5. **Interior rule dropped.** No ceiling ray and no 2.4 m interior cap (2.3): the probe, the lens guard and the Tight profile handle rooms; `framing.py` showed the cap still put the boom through 2.5 to 3.5 m ceilings when looking down.
6. **Actors and the camera.** The spring arm probes world collision only (2.4 as written); the actor fade near the lens is not built. The hero's own head, chest and arms hide under a 0.9 m boom.
7. **Warhammer row.** `lucerne_warhammer` is two-handed heavy with 1.25 m reach; `data/combat/weapons.json` `wpn.blunt.warhammer` was changed from `hands: 1, reach_m: 0.8` to match. `profiles.py check`: 0 errors, 0 warnings.
8. **Telegraph floor.** 0.40 s, as `telegraph_min_ms: 400` in `data/combat/feedback.json`; `ActionFSM` applies it to NPC windups (`CombatProfiles.bind(fsm, key, view, true)`); the valley's five encounter windups are 0.44 s or longer and a test scans them.
9. **NPCs fight on the third-person table** whatever view the player is in (the tighter first-person table is for the player's own feel).
10. **A view change mid-swing** keeps the running table; the next swing uses the new view's.
11. **Stamina gate.** An action starts with half its cost in hand and may take stamina to zero; under that the hero is winded (short shake, no swing).
12. **Downed, not immortal.** The valley's 1 HP floor is gone: at 0 HP the hero goes down, gets up after 2.5 s at 40% HP with 1 s of grace.
13. **Where a shot goes.** Aim point = first hit of the camera's centre ray on layers 1 and 5, starting abreast of the hero; the arrow leaves the bow hand on the low ballistic arc through that point (`AimSolver`, `RangedArrowProjectile.solve_launch`). Flight is integrated in closed form, so 60 Hz stepping adds no drift. Worst miss 0.0003 m at 10 m and at 30 m (`test_projectile_aim.gd`, 450 shots).
14. **Bow.** Holding does not release (the 0.8 s `MAX_CHARGE` auto-release does not apply to a ranged draw); G casts only with the staff out.
15. **Prefs.** The five new rows of 7.3 are read behind `has_pref(...)` and requested from the lead (the 35/29/6 pref counts are asserted in files outside this track); until `camera.perspective` defaults to `third_person` the valley starts in third person regardless.
16. **Keys.** As 7.1, with these changes: `lock_on_switch_left` / `_right` default to `,` and `.` (the lint requires a default key); `open_market` `;` and `open_crafting` `'` for the same reason; valley deeds on F2 / F3 / F4, dungeon F6, hamlet cycle F10, worldline F8; `debug_quick_save_valley` not added (`quick_save` F5 works now); render feature toggles moved from F1-F11 to the numeric keypad; the slice showcase's views and mouse drags are `slice_*` rows in the `debug` context. 122 actions.
17. **Developer shortcuts are opt-in.** The valley reads its `debug_*` deeds only when run with `--dev-shortcuts`, so a player cannot burn the granary by reaching for F2.
18. **Dodge** stays on Alt plus Mouse 4; **lock-on** is a toggle by default; **`toggle_view`** has no pad button (section 9 items 2, 3, 4).
19. **Cursor.** `MouseCaptureOwner` lives under the tree root, one per slot, and is the only writer of `Input.mouse_mode`; 45 writes in 14 files became calls to it; the lint baseline is empty. A click that recaptures the cursor is swallowed until the button comes up.
20. **VFX.** Telegraph = a ring of 12 cubes closing on the enemy plus an 8-cube bar over its head, amber (light) or red (heavy), white for the last 15%; block spark 4 cubes of 2 voxels (a timber shield adds 2 chips), parry 6, hit 3 plus a 0.09 s white flash on the target, guard break 8; at most 48 live burst cubes, 120 telegraph cubes and 3 events a second per source; fixed golden-angle fan, no RNG.
21. **Not built:** per-family rig and view-model poses (C7; the Gear track owns the family mapping), the actor fade (2.4), the gamepad right-stick switch flick (keys and mouse flick work), enemy blows resolved through `RigActor.receive_hit` (C4, AI track file; the valley filters them for i-frames and charges block stamina instead).

### 0.1 Feel pass (2026-12-15, branch `claude/overhaul-feel`)

After the Gear and Camera tracks merged. Where this list and the text above or below disagree, this list is what is built.

1. **Reach is the measured tip, not the design number.** `game/combat/tests/measure_weapon_reach.gd` poses every swing and writes `docs/combat-profiles/measured_reach.json`; `data/combat/profiles.json` `reach_m` is that tip distance to 0.05 m (`profiles.py check` rule P07): dagger 0.90, staff 1.00, mace 1.10, longsword 1.15, arming sword 1.25, battle axe 1.25, falchion 1.30, dane axe 1.35, lucerne 1.45, spear 1.55, halberd 1.70. The section 4.3 reach figures (1.50 for the arming sword, 2.55 for the spear) were written for the smooth meshes and are superseded.
2. **The hit cone is no wider than the blade sweeps** (same rule P07): a swing cannot hit where its tip never went.
3. **Lunge.** A third-person swing steps the hero `lunge_m` forward during ACTIVE (`ActionFSM.tuned_lunge_m`); first person has none, the player walks.
4. **Lucerne.** Its own row `wpn.polearm.lucerne` (two-handed, nominal 1.9 m); `lucerne_warhammer` no longer borrows `wpn.blunt.warhammer`, whose row is not touched by this pass.
5. **Prefs landed.** The five rows of 7.3 are in `data/config/client_prefs.json` (40 prefs), `camera.perspective` defaults to `third_person` and `camera.fov_deg` to 62 (its range is still 55 to 110; 7.3 asked for 55 to 90 and that is not done), with a store migration for saved files; section 0 item 15's request is closed.
6. **Actor fade built** (2.4; reverses section 0 items 6 and 21): `ActorFader`, one per controller, cuts a figure to a Bayer-dither ghost through one per-instance `fade` uniform on the rig's one material when its axis is within 0.45 m of the lens-to-hero line or within 1.3 m of the lens; it stops at 0.85, moves at 6 units a second, and never fades the hero or the locked target. No extra draw call.
7. **Right-stick lock switch built** (2.5; closes item 21): past 0.7 asks for one switch, re-arms under 0.3 (`LockOnTargeter.feed_stick`).
8. **Telegraph colour.** Amber is `(1.0, 0.52, 0.04)` and heavy red `(0.92, 0.12, 0.06)`, vertex colours read as sRGB, and every ring cube sits on a soot cube `(0.10, 0.06, 0.04)`: the old amber was a pale yellow that vanished on sunlit grass, and a dark edge is what makes a flat colour read on a mid-value field. Unlit bar cubes are soot, half size. The ring is round the weapon shoulder when the eye is more than 3.8 m away and sinks to the enemy's feet inside 2.6 m (first person, or a boom pushed in by a wall): at shoulder height it stood between a first-person player and the face and weapon he has to read. The bar stays over the head.
9. **Block spark.** 6 cubes of 3 voxels, 130 degree cone, 3.0 m/s, 0.45 s, plus a 4-voxel contact flash for 0.12 s on every block, parry and hit (6.1 said 4 cubes of 1 voxel for 0.20 s, which was not visible at the third-person boom's 4 m). Budget is unchanged: 48 burst cubes, one MultiMesh draw.
10. **Burst cubes near the eye are not drawn** (under 0.9 m from the camera): in first person a hit on the player threw cubes from his own chest across a tenth of the screen (one of the blocks in baseline frame `11c`). The other was an arrow standing in the player's own chest: an arrow lodged in a player's body goes on the render layer his own head and weapon are on, which his first-person camera does not draw.
11. **First-person view model per family** (C7; closes item 21): `ViewModel.KIT_POSES` and `OFF_POSES` give sword, sword and shield, two-hander, polearm, staff, dagger and bow their own ready, block and lowered frames, with the forearms rising from the bottom corners and a strapped shield on the left; the bow is in the left hand and the right hand goes to the string as it draws. Coverage numbers are in `docs/VOXEL_GEAR_SPEC.md` 7.2 (G-9).
12. **Rest pose.** One-handed ready is a low guard, point down and forward (`RigStances._R_LOW_GUARD`); the bow is held clear of the face at rest and the capture set shows a held draw.
13. **Arrow effects are voxels.** The fire arrow's ember and the spell bolt's tracer are cubes on the 1/16 and 1/32 m grids, one mesh each; the loft and bevel helpers and the triplanar weapon material are deleted from `weapon_mesh_factory.gd`.

---

## 1. Audit

### 1.1 Body sizes the camera must frame

From `docs/STYLE_RULES.md` and the rig description (`game/rig/rig_parts.gd:150-182`, `game/world/villager_builder.gd`), at scale 1.0:

| Point | Voxels | Metres |
|---|---|---|
| Top of head | 26 | 1.625 |
| Eye (rig description, tt+3) | 21 | 1.31 |
| First-person eye (`FP_EYE` = (0, 3.5, -2.5)/16 in head-bone space, `player_controller.gd:37`) | about 21.5 | about 1.34, 2.5 voxels behind the neck |
| Neck / head joint (tt) | 18 | 1.125 |
| Shoulders | about 18 | about 1.125 |
| Hip joint | 9 | 0.56 |
| Capsule height / radius (`rig_actor.gd`, `HEIGHT 26*S`, `RADIUS 4.5*S`) | 26 / 4.5 | 1.625 / 0.28 |
| Door opening (STYLE_RULES) | 28 tall, 12 clear | 1.75 x 0.75 |
| Bar counter (`dungeon_inn.gd:17`, `BAR_TOP := FY + 18`) | 18 | 1.125 |

The valley stretches the player rig: `living_valley.gd:1241` sets `player_actor.rig.scale = Vector3(1.26, 1.36, 1.26)`. That puts the head top at about 2.21 m and the eye at about 1.83 m while the capsule stays 1.625 m (the capsule is built in `RigActor.setup`, not scaled with the rig). Hurtboxes are children of rig bones, so they grow with the rig; the body that collides with walls does not. Removing this line is already decided; every camera number in section 2 assumes it is gone.

### 1.2 The camera rig today

All in `game/actors/player/player_controller.gd` (714 lines).

- Constants (lines 33-55): `FP_FOV 68`, `TP_FOV 72` (so `TP_FOV_OFFSET` is +4), `TP_PITCH_MIN -1.15`, `TP_PITCH_MAX 0.75`, `TP_INITIAL_PITCH -0.09`, `TP_ZOOM_MIN 1.6`, `TP_ZOOM_MAX 5.0`, `TP_FOLLOW_HORIZ_RATE 16`, `TP_FOLLOW_VERT_RATE 10.5`, `TP_RECOVER_RATE 6.5`, `TP_SHOULDER_AIM_MULT 1.15`, `SENS 0.0028`, `SPRINT_FOV_BOOST_DEG 4`.
- Defaults (lines 60-74): `view := &"fp"`, `tp_distance 2.75`, `tp_shoulder 0.48`, `tp_height 1.52`.
- `_setup_cameras` (190-218): one `Camera3D`, near 0.03, far 400; a `SphereShape3D` probe of radius 0.16 with mask `1 | RigActor.ACTOR_LAYER` (line 202; again at 676-680 when rebuilt).
- `update_camera` (634-714): first person puts the camera at `head_bone.global_transform * FP_EYE`. Third person builds a pivot at body origin + `tp_height + step_smooth + landing_dip * 0.65`, follows it exponentially, sphere-casts out to the shoulder, then sphere-casts back along the boom to `tp_distance` (minimum 0.25 m). Pull-in is instant; recovery lerps at 6.5/s.
- The valley overrides this (`living_valley.gd:1252-1257`): `tp_height 1.62`, `tp_distance 2.65`, `tp_shoulder 0.46`, `tp_fov_offset -4.0`, `cam_pitch -0.09`, then forces `set_view(&"tp")`. With the default `camera.fov_deg` of 68 that gives a third-person vertical FOV of 64 degrees (about 97 degrees horizontal at 16:9). The valley never reads the `camera.perspective` pref; `inn_evening.gd:2039` does.
- The probe mask includes `ACTOR_LAYER` and layer 1. Encounter enemies' hit capsules sit on layer 1 as well (`valley_combat_encounters.gd:39`, `HIT_COLLIDER_LAYER := 1 | (1 << 4)`; created at 933-950). So any NPC or bandit walking between camera and hero shoves the camera in. In a crowd the boom pumps. **VERIFY IN LIVE PLAY.**
- What feels wrong, by the numbers: the pivot (1.62) and distance (2.65) were tuned for a 2.2 m hero; at scale 1.0 the pivot is at the crown of the head and the hero fills too much of a 97-degree-wide frame edge to edge. The shoulder offset (0.46 m right) is on by default, which contradicts the decision that the default is centred.

### 1.3 First person on V

- `toggle_view` is V and the right-stick click (`data/input/actions.json`). `set_view` (`player_controller.gd:290-312`) switches the camera and culls render layer 11 (`FP_HIDE_LAYER := 1 << 10`, line 33), which hides head, torso and both arms (`FP_HIDE_PARTS`, line 34).
- The weapon in first person is drawn by `game/rig/view_model.gd` (690 lines): a single-pass depth-slice shader on render layer 1, its own FOV of 62 (`VM_FOV`), scale 0.42, spring stiffness 160 and damping 22. Poses (`POSES`) exist for ready, block, lowered, shove and wind/mid/end for each swing direction, plus `HEAVY_OFF`. There is **no shield pose, no bow pose and no staff pose**; `_target` maps FSM states to these poses only, so in first person a drawn bow and a raised shield both show a sword pose.
- In first person the body squares to the camera at rate 40 (`poll`, 522-622); in third person it turns to the camera at rate 14 when attacking or blocking, else toward travel at rate 10.

### 1.4 Mouse capture lifecycle

Every write to `Input.mouse_mode` that matters for live play:

| File:line | What it does | Problem |
|---|---|---|
| `player_controller.gd:377` (`_input`) | Any mouse-button press recaptures if `can_recapture_mouse` allows | The press is not consumed, so the click that returns to the game also starts an attack (poll reads `attack` the same frame). |
| `player_controller.gd:402` (`_unhandled_input`) | Same recapture again | Two code paths for one job. |
| `player_controller.gd:408` | `pause` pressed sets VISIBLE | The pause menu also sets it; two owners. |
| `player_controller.gd:394-396` | Mouse motion turns the camera when the mouse is **not** captured (non-headless) | With the cursor free and no modal open (after Alt-Tab, say), moving the mouse to the taskbar spins the camera. |
| `living_valley.gd:472`, `:482` | CAPTURED at ready and in `_ensure_live_mouse_captured` | |
| `living_valley.gd:813`, `:1103` | `hud_orchestrator.manage_mouse_mode = false` | Correct intent: the valley owns the mouse. |
| `living_valley.gd:1374-1416` (`sync_modal_input_state`) | Aggregates pause, valley overlay, station, road encounter, wilderness site, and orchestrator modals (screens, console, photo, codex, notice board, atlas); VISIBLE if any is open, else CAPTURED if asked | The right shape, but it is a hand-kept list called from about 40 places, and only in the valley. |
| `world_hud_orchestrator.gd:1918`, `:1977` (photo mode) | Saves and restores the old mode, writes VISIBLE | Does **not** check `manage_mouse_mode`, so it writes over the valley's owner. If the saved mode was VISIBLE because a modal had opened, exit leaves the mouse free. |
| `world_hud_orchestrator.gd:2028-2036` (console) | Gated by `manage_mouse_mode` | OK in the valley. |
| `player_screens_host.gd:601-630` | Gated | OK. |
| `realm_travel_signpost.gd:464-493` | Saves `_prev_mouse_mode`, restores it on close, no gate | Not in the valley today; leaks in the hamlet and inn if another modal changed the mode in between. |
| `valley_pause_menu.gd:659-748` | `open()` sets VISIBLE, disables `player_ctrl`, pauses the tree; `close` calls `scene.sync_modal_input_state(recapture)` | OK; the Esc chain also closes photo mode and orchestrator modals first. |
| Other scenes | `launcher.gd` 540/569; `hamlet_pause_menu.gd` 369-386; `hamlet_activity_stations.gd` 1610/1634; `hamlet_demo.gd` 202/345/896/1181; `hamlet_living_events.gd` 2022/2046; `dungeon.gd` (8 writes, 193-1411); `inn_evening.gd` 1684/1716/1795/1827/2064; inn `pause_menu.gd` 553-570 | Each scene owns its own rules. |

Other gaps: nothing in `game/` handles window focus (`NOTIFICATION_APPLICATION_FOCUS_OUT` is never used), so Alt-Tab leaves the mode as it was. The valley has no `DialoguePanel`; `connect_dialogue_panel` (`world_hud_orchestrator.gd:1190`) is never called there. Every write is skipped headless (`DisplayServer.get_name() != "headless"`) and in automated mode, so no headless test can see `Input.mouse_mode` change; the check script in 3.4 asserts the owner's requested mode instead.

### 1.5 Bow and staff aiming

- `_player_aim_ray` (`living_valley.gd:2468-2489`): first person aims from the camera along camera forward. Third person aims from `actor + (0, 1.45, 0)` along **camera** forward. The ray is parallel to the crosshair line but offset by the shoulder (0.46 m) and by the pivot height difference, so every third-person shot lands about 0.46 m (7 voxels) right of where the camera is pointing, at any range. **VERIFY IN LIVE PLAY.**
- The same function treats the camera as stale if it is more than 4.5 m from the actor (line 2472). `TP_ZOOM_MAX` is 5.0, so zooming fully out switches aim to the `face_yaw`/`aim_pitch` fallback at line 2481.
- `action_fire_recurve_bow` (2527-2560): speed `lerp(28, max(46, 58), draw)`, spawn at aim origin + forward x 0.55, velocity = forward x speed. There is no compensation for gravity: drop at full draw (58 m/s) is about 0.15 m at 10 m and 1.31 m at 30 m; at minimum draw (28 m/s) it is about 5.6 m at 30 m.
- `RangedArrowProjectile.step_ballistic` (`ranged_arrow_projectile.gd:141-180`) is semi-implicit Euler: `velocity.y -= g*dt; pos += v*dt`. Its position error grows as `0.5*g*dt*t`; at 60 Hz over a 30 m shot at 28 m/s that is about 0.087 m, more than one voxel (0.0625 m), before any aim error.
- `ActionFSM.MAX_CHARGE 1.1` auto-releases any held attack (`action_fsm.gd`), which also caps how long a bow can be held, while the moveset says `hold 1.4` (`weapon_loadout_controller.gd`).
- Staff: `cast_bolt` (G) casts a bolt whatever is equipped (`living_valley.gd:2195-2268`). With the staff equipped, `attack` charges +2.2/s during FSM WINDUP and fires at ACTIVE (`_tick_live_combat`, 2642-2712); bolt speed 34 m/s, gravity 1.2.
- There is **no crosshair** in the valley. The inn HUD has one (`inn_hud.gd:152-170`: four 6x2 px ivory bars on a dark backing); the valley HUD does not.

### 1.6 Lock-on

It does not exist. No action, no code, no target group (`grep -rn lock_on game` finds only a toggle test in `test_m6_integrated.gd:140` that is about crouch/block).

### 1.7 The FSM

`game/combat/action_fsm.gd` (323 lines), shared by player and NPC RigActors.

- States: IDLE, WINDUP, ACTIVE, RECOVER, BLOCK, DODGE, SHOVE, HITSTUN, STAGGER, DEAD, DOWNED, YIELDED.
- Constants: `HOLD_T 0.22` (hold longer than this and the release is a heavy), `MAX_CHARGE 1.1` (auto-release), `COMBO_AT 0.45` (a buffered attack starts once recovery is 45% done), `HITSTUN_T 0.28`, `DODGE_IFRAMES 0.28` (hard-coded; `movesets.json` also says 0.28 but is not read), `BLOCK_STUN 0.16`.
- Dodge is allowed from IDLE, WINDUP and BLOCK only, so recovery can never be dodge-cancelled.
- `hyper_armour()` is true only for a heavy attack in ACTIVE with family `heavy`.
- `_scale` applies the heavy multipliers 1.8 / 1.15 / 1.35 to windup / active / recovery.
- Invulnerable while `state == DODGE and state_t < 0.28`.

### 1.8 Stamina, poise, parry, dodge, i-frames

- `data/combat/vitals.json`: stamina 100, regen 24/s after 0.6 s, sprint 8/s, winded 1.2 s; poise regen 30/s after 1.5 s; stagger 0.6 s, knockdown 1.4 s at 60% of max poise; parry recoil 0.45 s, riposte window 0.6 s, riposte damage x1.5; guard break 0.9 s.
- `game/combat/vitals.gd`: `spend` succeeds whenever stamina > 0 and hitting 0 winds the actor (so a 1-stamina actor can still start a 28-stamina heavy).
- Parry windows disagree: the valley uses a fixed `PARRY_WINDOW_SEC := 0.22` (`living_valley.gd:37`) counted from block-up; RigActor uses `stance.parry_window x weapon.parry` (`combat_rules.gd:94`), with Guard 0.18 s, Flow 0.12 s, Press 0.08 s (`docs/COMBAT.md` §5).
- Dodge: `RigActor.dodge()` (`rig_actor.gd:378-394`) sets `_dodge_v` 4.2 m/s; `_move` applies `_dodge_v x (1 - t/0.42) x 1.6`. `movesets.json` dodge `cooldown 0.25` and `armour_scaling` are not implemented.
- Against encounter enemies (`valley_combat_encounters.gd`, AI track): `_tick_humanoid_fighter` (1416-1555) resolves a hit on distance only. Dodge i-frames are never checked. `try_player_block_or_parry` (1227-1281) has no facing check (a block works with your back turned), and returns a stamina cost that `living_valley.gd` never applies. Enemy damage is `vitals.hp = maxf(1.0, hp - dmg_taken)` (`living_valley.gd:2711`), so the player cannot be downed in the valley.

### 1.9 Hit detection

There are two melee hit systems, and the valley uses the loose one.

1. RigActor (`rig_actor.gd:807-828` `_combat`, `988-1041` `_try_hit`): sub-stepped sweeps of the weapon hurtbox, blocked by walls through `HitSweeper.world_blocks`. It only hits other RigActors.
2. The valley (`action_perform_melee_swing`, `living_valley.gd:2493-2525`, calling `apply_player_melee_hit`, `valley_combat_encounters.gd:965-1023`): one cone test on the first ACTIVE frame. Reach is `max(reach_m, 0.55) + 1.15` m plus target radius; cone cos 0.25 (about ±75 degrees), or 0.32 when reach is 2.2 m or more. No wall test, no blade path. A crit is any hit where `origin.y >= head_y x 0.92`. An arming sword (reach_m 0.95) hits anything within about 2.4 m in a 150-degree fan, through a fence.

A third system, `CombatFeelDirector` (`game/combat/feel/combat_feel_director.gd`, 1940 lines), drives the sparring ring (`valley_activity_stations.gd:244`, `:320`) and the dungeon warden duel (`dungeon_hazards_warden.gd:131`) as a turn-like menu sim. It is not part of live combat. Its telegraph glyph set (`TELEGRAPH_SPECS`, line 104) and its material-to-cue resolver (`resolve_armour_impact_cue`, line 1618) are worth reusing; see 6.3.

### 1.10 What data drives each weapon

- `data/combat/movesets.json`: per-family swing timings in seconds. blade 0.20/0.14/0.24 (stamina 10), short 0.14/0.10/0.18 (7), heavy 0.32/0.18/0.40 (14, guard_break, hyper 1.5), blunt 0.28/0.16/0.34 (12, hyper 1.4), polearm 0.30/0.20/0.36 with thrust 0.20/0.12/0.26 and up to 3 sweep targets, unarmed 0.12/0.08/0.18. `heavy_mods`: windup 1.8, active 1.15, recover 1.35, damage 1.75, stamina 2.2, poise 2.2. Shove 0.16/0.12/0.25, stamina 14. Dodge 0.28 s, i-frames 0.28, hop 1.35 m, stamina 18.
- `data/combat/feedback.json`: hit-stop light 45 ms, heavy 85, parry 110, guard break 120, kill 90, block 30, knockdown 100; camera shake and knockback values.
- `weapon_loadout_controller.gd` (782 lines): the 12 archetypes and their weapon ids (`FALLBACK_WEAPONS`, lines 47-58, with reach, speed, poise, stamina, block_eff, parry per weapon), shields, the default loadout (slot 1 arming sword + heater shield, slot 2 Dane axe, slot 3 bow, slot 4 staff), and `get_moveset_profile`.
- `game/rig/rig_style_defaults.gd:10`: `FAMILIES := [&"blade", &"heavy"]`. Animation clips exist only for these two.
- `living_valley.gd:2381-2435` (`_apply_active_weapon_loadout_to_player`, Gear track): `rig_fam = &"heavy" if hands >= 2 else &"blade"`. All twelve archetypes collapse into two rig families, so the spear, halberd, warhammer, bow and staff play the heavy swing and the dagger and mace play the blade swing. The FSM runs the rig family's timings, not the moveset profile's. **This is the main reason weapons feel the same.**

### 1.11 VFX and audio

- `game/combat/vfx/weapon_trail_vfx.gd`: Catmull-Rom additive unshaded ribbon, 14 samples, 0.18 s fade; pooled spark MultiMesh of 48, life 0.25 s, streak width 0.008-0.015 m (a fifth of a voxel). Parry spawns 18 sparks, block 10, metal hit 10-14. Uses RealmRng. The smooth ribbon and needle sparks do not read as voxel art next to 1/16 m gear.
- Hit-stop (`_tick_live_combat`, `living_valley.gd:2646-2648`): while `_hitstop_t > 0` the function returns early, which freezes the **enemies** and leaves the player's FSM and rig running. It is inverted: the attacker should freeze too.
- Audio (`game/audio/sounds.json`, 146 cues; bridge `game/audio/world_audio_bridge.gd`): the valley calls `on_weapon_swing` (2507, 2562), `on_spell_event` (2610), `on_combat_parry` (2741) and `on_combat_block` (2772, always `"metal"`, even for a timber shield). It never calls `on_combat_hit`, so a sword hitting a bandit makes no impact sound; an enemy hitting the player makes no sound and plays no flinch (`_on_enemy_attack_resolved`, 2764). The swing whoosh fires at the first ACTIVE frame, when the hit also resolves, so whoosh and impact land together.
- Cues that exist and fit: `wpn_swing_{blade,short,heavy,blunt,polearm,unarmed}`, `wpn_ranged_release`, `hit_flesh`, `hit_leather`, `hit_plate`, `hit_bone_chitin`, `thud_cloth`, `clang_metal`, `impact_wood`, `combat_parry`, `actor_humanoid_hurt/_death`, `actor_beast_hurt/_death`, `spell_*_cast/_impact`, `land_stone`, `land_wood`. Missing: bow draw creak, dodge roll, stagger grunt, arrow thunk into wood.

### 1.12 Input conflicts found

- Keys 1-4: `PlayerController.poll` changes stance on `stance_guard/flow/press` (1/2/3), and `living_valley.gd:2195-2268` reuses the same actions (plus `spell_slot_1`, key 4) as weapon-slot selects. One press does both.
- Q (`swap_weapon`) is handled twice: PlayerController sends `equip` blade/heavy (541-542) and the valley cycles the loadout slot, fixed up by the `_slot_swap_frame` hack (2321-2330).
- `living_valley.gd:40-53` (`_VALLEY_SHORTCUT_SPECS`) adds InputMap actions with `OS.find_keycode_from_string`, outside `actions.json`: B (chronicle book, collides with `toggle_style`), F1-F3 (deeds; F1 collides with `toggle_help`), F4, F5 (cycle hamlet; collides with `quick_save`, and the elif chain checks cycle_hamlet first, so F5 never quick-saves), F6, F8 / Shift+W / Ctrl+W. `input_lint.py --strict-raw` misses these because the key names are strings, which the linter strips.
- `actions.json` has no modifier syntax (`input_binder.gd:306-348` resolves a single key), so Shift+W cannot be expressed there at all.
- Dodge is on Alt, which Windows also uses for Alt-Tab and menu focus.

### 1.13 What feels wrong, in short

1. Every weapon plays one of two clip sets.
2. Melee hits land through walls in a 150-degree fan and resolve on one frame.
3. Enemy attacks ignore dodge, facing and stamina; the player cannot die.
4. Hit-stop freezes the wrong side.
5. Hits are silent.
6. No lock-on, no crosshair, and third-person arrows land 7 voxels off the aim line.
7. The camera is framed for a hero 1.36x taller than the one now decided, with a 97-degree view.
8. Clicking back into the window swings the weapon; moving a free cursor spins the camera.

---

## 2. Camera spec

All numbers are for a scale-1.0 hero (head top 1.625 m). They become the `PlayerController` defaults; `living_valley.gd:1252-1257` stops overriding them (it should only call `player_ctrl.apply_prefs()`). Rates are exponential smoothing rates in 1/s (`x += (target - x) * (1 - exp(-rate*dt))`).

### 2.1 Third person (default)

| Parameter | Value | Today | Why |
|---|---|---|---|
| View on spawn | from `camera.perspective`; new default `third_person` | forced `tp` in the valley; pref default `first_person` | The decision makes third person the default; the pref must win when set. |
| Pivot height above feet | 1.40 m | 1.62 (valley), 1.52 (default) | Between eye (1.31) and head top (1.625), so the boom rotates around the head, not the crown. |
| Boom distance | 4.0 m, wheel range 2.0-4.5 (was 3.8 in the proposal; section 0 item 1) | 2.65, range 1.6-5.0 | See framing below. Max 4.5 keeps the camera within the old staleness check while that check exists. |
| Default pitch | -0.24 rad with a 0.10 rad look-above tilt (was -0.16, no tilt; section 0 item 2) | -0.09 | Puts the camera at about 2.0 m, 0.38 m above the head. |
| Pitch limits | -1.05 to +0.60 rad | -1.15 to +0.75 | Above +0.60 the boom is in the ground and only pulls in. |
| Vertical FOV | 52 degrees (new pref `camera.tp_fov_deg`, range 40-70) | 64 | About 82 degrees horizontal at 16:9. First-person FOV stays its own pref. |
| Shoulder offset | 0.0 m (new pref `camera.tp_shoulder_offset_m`, range -0.40 to +0.40) | 0.46 right | Default is centred by decision. |
| Sprint FOV boost | +3 degrees, off when `accessibility.motion_reduction` > 0.5 | +4 | |
| Follow rate, horizontal / vertical | 18 / 9 | 16 / 10.5 | Tighter left-right so strafing around a locked target does not swim; softer vertical so steps and landings do not bob the frame. |
| Probe | sphere radius 0.20 m, mask layer 1 (world) only | 0.16, layers 1 + actors | Actors stop moving the camera (2.4). |
| Near plane | 0.05 m third person, 0.03 m first person | 0.03 | Less z-fighting on distant voxels; the boom never gets closer than 0.25 m to the pivot. |
| Pull-in | instant to the probe hit minus 0.05 m | instant | |
| Recovery | waits 0.25 s after the path is clear, then rate 4.0 | rate 6.5, no wait | Stops the camera snapping out and back while walking past posts. |
| Minimum boom | 0.30 m | 0.25 | |

Framing check at the built defaults (pivot 1.40, distance 4.0, pitch -0.24, tilt 0.10, vertical FOV 52; `tools/camera_framing/framing.py check`, 0 warnings): camera at 2.35 m height, 3.89 m behind. Feet appear 6% up from the bottom of the frame, the head top 45% up, so the hero spans 39% of the frame height below centre and the screen centre (crosshair) is above his head. (The proposal's numbers, 3.8 m and -0.16, put the head top at 56%, on the crosshair.) **VERIFY IN LIVE PLAY**: compare against a Souls reference frame and adjust distance first (each 0.2 m changes the span by about 2%), FOV second.

### 2.2 Third-person sub-profiles

The camera blends between these over 0.18 s (rate 12) by setting targets for pivot, distance, shoulder and FOV:

| Profile | When | Pivot | Distance | Shoulder | Vertical FOV |
|---|---|---|---|---|---|
| Explore | default | 1.40 | 4.0 (wheel) | pref (0) | 52 |
| Locked | lock-on active (2.5) | 1.45 | 4.0 | 0.70 on the camera's side | 52 |
| Aim | bow drawing, or staff charging, held more than 0.12 s | 1.45 | 1.9 | +0.55 x sign(pref), right if pref is 0 | 44 |
| Tight | probe distance under 1.2 m for 0.35 s, or interior (2.3) | 1.30 | as probe allows | 0 | +4 over current |

In the Aim profile the shoulder offset is applied but the aim point stays the screen centre (section 5), so the shot goes where the crosshair is.

### 2.3 Interiors, Belorgard lanes and the inn doorway

Real spaces the camera must handle:

- Belorgard lanes: `hamlet_stamper.gd:24` leaves 32-voxel (2.0 m) corridors between lots; the lane crown is 20 voxels (1.25 m, `LANE_HW := 10.0`, line 32). Cottage doors are 12 voxels clear (0.75 m) by 28 (1.75 m) per STYLE_RULES.
- The Sunken Flagon entrance (`dungeon_inn.gd:61-65`): posts at x 171-176 and 224-229, lintel at FY+50, so the opening is 48 voxels (3.0 m) wide and 50 (3.125 m) tall, 4 voxels deep, with tunnel C outside (`inn_evening.gd:43`, spawn a few steps outside facing in).
- Guest-room doors (`dungeon_inn.gd:263`): 22 x 40 voxels (1.375 x 2.5 m).

Rules:

1. Ceiling ray: each frame, cast a ray up from the pivot, 2.5 m. If it hits, the space is an interior: cap distance at 2.4 m, cap pitch at +0.35, and use the Tight profile once the probe also reports under 1.2 m.
2. Lane rule: the probe sphere (0.40 m across) fits a 0.75 m door and a 2.0 m lane, so the camera can follow through without clipping as long as it pulls in. When the boom is under 0.9 m, hide the hero's head and torso (render layer 11, the same mask first person uses) so the view is not a wall of tunic.
3. Doorway rule: when the hero passes through an opening narrower than 1.5 m (both side rays from the pivot hit within 0.9 m), hold yaw follow at rate 30 for 0.5 s so the boom swings in line with the door instead of catching the frame.
4. The camera never ends a frame with its near-plane corners inside world collision: after placing it, test a 0.06 m sphere at the camera position against layer 1; if it overlaps, pull in another 0.10 m and test again (at most 3 steps).

Captures for the gate: walk the narrowest Belorgard lane end to end, and walk through the Sunken Flagon entrance and guest door 2 in both directions, with the camera at the default and at max zoom. **VERIFY IN LIVE PLAY**: no frame shows the inside of a wall, a roof underside, or the hero's head from inside.

### 2.4 Actors and the camera

Remove `RigActor.ACTOR_LAYER` and the encounter hit layer from the probe mask (`player_controller.gd:202`, `:680`). Instead, any actor mesh within 0.35 m of the camera position (any actor capsule hit by a 0.35 m sphere at the camera) is faded with the existing dither-fade material path, or hidden if no dither path exists for that actor. Encounter hit capsules move off layer 1 to layer 5 only (AI track: `valley_combat_encounters.gd:39`); the projectile mask (`1 | 1<<4`) still hits them. **VERIFY IN LIVE PLAY**: walking through the Belorgard market crowd, the camera distance should not change.

### 2.5 Lock-on

New file `game/actors/player/lock_on_targeter.gd` (class `LockOnTargeter`, RefCounted), one per `PlayerController`, keyed by `player_slot`.

- Candidates: nodes in group `&"lock_on_target"` that expose `lock_on_point() -> Vector3`, `is_lock_on_valid(slot) -> bool` (alive, hostile or sparring with that slot). RigActors join the group in `setup`; encounter targets join it in `valley_combat_encounters.gd` (AI track).
- Acquire on `lock_on` press: candidates within 15 m, inside ±35 degrees of camera forward, with clear line of sight (ray on layer 1 from camera to `lock_on_point`). Score = angle in degrees + 2 x distance in metres; lowest wins. Ties broken by `actor_id`, never by randomness.
- If nothing qualifies, the press recentres the camera behind the hero over 0.2 s (Souls behaviour).
- Switch: mouse flick of more than 120 px horizontally within 0.15 s, or right stick past 0.7 then back under 0.3. Pick the nearest candidate by screen angle on that side.
- Break: target beyond 20 m; no line of sight for 1.5 s; target dead or downed (then auto-retarget within 8 m by the acquire rule, else release); `lock_on` pressed again.
- Camera while locked (third person): yaw looks 0.50 rad to one side of the hero-target line (section 0 item 3), yaw rate capped at 6 rad/s; pitch -0.30 plus 0.6 x the target's elevation, clamped to -0.6..+0.35; mouse look is ignored except for the switch flick.
- Hero while locked: faces the target; movement becomes strafe (forward = toward target). Sprint breaks the facing while held, as in Souls.
- First person: lock-on only marks the target (marker and soft-lock for aiming, 5.3). It never turns the camera.
- Marker: a small brass-ringed diamond at `lock_on_point`, drawn as a HUD Control projected from 3D, using the inn crosshair ink and backing colours (`inn_hud.gd:152-170`). Hidden when the HUD is suppressed.

### 2.6 First person

| Parameter | Value | Today |
|---|---|---|
| Vertical FOV | 62 default (pref `camera.fov_deg`, range 55-90) | 68 |
| Eye | `FP_EYE` unchanged (0, 3.5, -2.5)/16 in head-bone space, about 1.34 m at scale 1.0 | 1.83 m with the stretch |
| ViewModel FOV | 62 (unchanged) | 62 |
| Head bob | pref `camera.head_bob` (0.5) unchanged; off when motion reduction > 0.5 | |
| Aim zoom (bow drawn past 0.6) | -8 degrees over 0.15 s | none |

The ViewModel needs three new pose sets (section 8, change C7): `shield_raise`, `bow_draw` (drawn amount drives a blend between `bow_rest` and `bow_full`), `staff_cast`.

---

## 3. Mouse capture policy

### 3.1 One owner per player slot

New file `game/actors/player/mouse_capture_owner.gd` (class `MouseCaptureOwner`, extends Node). Exactly one per `PlayerController`, created in `attach()`, keyed by `player_slot`. Only the slot bound to keyboard and mouse (slot 0 unless split-screen assigns otherwise) writes `Input.mouse_mode`; gamepad-only slots keep a stack for their own input gating but never touch the OS cursor.

```gdscript
class_name MouseCaptureOwner
extends Node

signal mode_changed(slot: int, mode: int)

var slot := 0
var writes_os_cursor := true          # false for gamepad-only slots
var gameplay_wants_capture := true    # false in menus, launcher, cutscenes
var _reasons: Array[Dictionary] = []  # {token, reason: StringName, owner: Object}
var _next_token := 1
var _window_focused := true

## Push a reason the cursor must be free. Returns a token; pop with that token.
## If `owner` leaves the tree, its reasons are popped automatically (no leaks).
func push_release(reason: StringName, owner: Object) -> int: ...
func pop_release(token: int) -> void: ...
func pop_all_for(owner: Object) -> void: ...
func has_reason(reason: StringName) -> bool: ...
func reasons() -> Array[StringName]: ...
func desired_mode() -> int:
	if not _window_focused or not _reasons.is_empty() or not gameplay_wants_capture:
		return Input.MOUSE_MODE_VISIBLE
	return Input.MOUSE_MODE_CAPTURED
func is_capture_wanted() -> bool: return desired_mode() == Input.MOUSE_MODE_CAPTURED
func _apply() -> void:
	# The ONLY write to Input.mouse_mode in live play.
	# Skipped headless/automated, but desired_mode() still answers for tests.
	...
func _notification(what: int) -> void:
	# NOTIFICATION_APPLICATION_FOCUS_OUT -> _window_focused = false; _apply()
	# NOTIFICATION_APPLICATION_FOCUS_IN  -> _window_focused = true;  do NOT apply until a click (3.3)
	...
```

The scene finds it through the PlayerController it already holds (`player_ctrl.mouse_owner`). There is no global singleton.

### 3.2 Reasons

`&"pause"`, `&"screen"` (inventory, journal, map, character, chronicle, trade: the screens host), `&"dialogue"`, `&"console"`, `&"photo"`, `&"codex"`, `&"notice_board"`, `&"atlas"`, `&"station"`, `&"road_encounter"`, `&"wilderness_site"`, `&"valley_overlay"`, `&"travel_signpost"`, `&"spell_radial"` (only while Tab is held), `&"launcher"`, `&"debug_freecam"` (no: free-cam keeps capture; it pushes nothing). Each modal pushes on open and pops with its token on close, and passes itself as `owner` so a modal freed without closing pops automatically.

### 3.3 Rules per surface

| Surface | On open | On close | Notes |
|---|---|---|---|
| Live world, nothing open | captured | | Mouse motion turns the camera only while captured. Remove the uncaptured-motion branch at `player_controller.gd:394-396` for non-headless runs. |
| Click to return | | | When the window regains focus or the stack empties after a focus loss, the first mouse press recaptures and is **consumed** (`set_input_as_handled`), and attack/block inputs are ignored until all mouse buttons are released. No swing on the returning click. |
| Pause (Esc / Start) | push `pause` | pop | `player_controller.gd:408` stops writing the mode; pause menu pushes. |
| Screens host (I/J/K/L/M) | push `screen` | pop | |
| Dialogue panel | push `dialogue` | pop | Wire `connect_dialogue_panel` in the valley when the valley gets one. |
| Dev console | push `console` | pop | |
| Photo mode | push `photo` | pop | Photo mode's own free camera uses right-drag to orbit; it does not need capture. Remove the save/restore at `world_hud_orchestrator.gd:1918`/`:1977`. |
| Codex, notice board, atlas | push their reason | pop | |
| Activity stations, road encounters, wilderness sites, valley overlay | push their reason | pop | |
| Travel signpost | push `travel_signpost` | pop | Remove `_prev_mouse_mode` at `realm_travel_signpost.gd:464-493`. |
| Spell radial (hold Tab) | push `spell_radial` | pop on release | |
| Window loses focus | VISIBLE immediately | | Even with an empty stack. |
| Launcher / main menu | `gameplay_wants_capture = false` | | |
| Headless or `--automated` | no OS writes | | `desired_mode()` still answers. |

`sync_modal_input_state` (`living_valley.gd:1374-1416`) keeps its HUD-suppression work but loses its mouse writes; `player_ctrl.input_enabled` becomes `owner.is_capture_wanted() or owner.reasons() == [&"spell_radial"]`. The `manage_mouse_mode` flag on the orchestrator is removed once every writer goes through the owner. The other scenes (hamlet, inn, dungeon, launcher) move to the owner in the same change; the list in 1.4 is the checklist.

A lint rule makes this stick: `tools/input_lint` gains a check that fails on any `Input.mouse_mode =` assignment outside `game/actors/player/mouse_capture_owner.gd` and test files (owned by whoever owns tools; listed in section 8 as a request).

### 3.4 Check script

New test `game/actors/player/tests/test_mouse_capture_modals.gd` (headless, asserts `desired_mode()`), plus a windowed variant `game/actors/player/tools/check_mouse_capture_live.gd` that asserts `Input.mouse_mode` itself on Windows.

```gdscript
extends SceneTree
# Opens and closes every modal in the Living Valley and asserts the mouse mode after each step.

const MODALS := [
	# [reason, open Callable name on the scene or orchestrator, close name]
	[&"pause",           "open_pause_menu",        "close_pause_menu"],
	[&"screen",          "open_screen_inventory",  "close_screens"],
	[&"screen",          "open_screen_journal",    "close_screens"],
	[&"screen",          "open_screen_map",        "close_screens"],
	[&"screen",          "open_screen_character",  "close_screens"],
	[&"screen",          "open_screen_chronicle",  "close_screens"],
	[&"console",         "open_dev_console",       "close_dev_console"],
	[&"photo",           "enter_photo_mode",       "exit_photo_mode"],
	[&"codex",           "open_codex",             "close_codex"],
	[&"notice_board",    "open_notice_board",      "close_notice_board"],
	[&"atlas",           "open_atlas",             "close_atlas"],
	[&"station",         "open_first_station",     "close_station"],
	[&"road_encounter",  "open_test_road_encounter","close_road_encounter"],
	[&"wilderness_site", "open_test_wilderness_site","close_wilderness_site"],
	[&"valley_overlay",  "open_valley_overlay",    "close_valley_overlay"],
	[&"spell_radial",    "press_spell_radial",     "release_spell_radial"],
]

func _init() -> void:
	var scene := load("res://scenes/valley/living_valley.tscn").instantiate()
	root.add_child(scene)
	await _frames(10)
	var owner: MouseCaptureOwner = scene.player_ctrl.mouse_owner
	_expect(owner.desired_mode() == Input.MOUSE_MODE_CAPTURED, "start captured")
	for m in MODALS:
		_call(scene, m[1]); await _frames(3)
		_expect(owner.desired_mode() == Input.MOUSE_MODE_VISIBLE, "%s open -> visible" % m[1])
		_expect(owner.has_reason(m[0]), "%s pushed %s" % [m[1], m[0]])
		_expect(not scene.player_ctrl.input_enabled or m[0] == &"spell_radial", "%s blocks gameplay input" % m[1])
		_call(scene, m[2]); await _frames(3)
		_expect(owner.desired_mode() == Input.MOUSE_MODE_CAPTURED, "%s closed -> captured" % m[2])
		_expect(owner.reasons().is_empty(), "%s left no reasons" % m[2])
	# Nesting: pause over console over screen, closed in the wrong order.
	_call(scene, "open_screen_inventory"); _call(scene, "open_dev_console"); _call(scene, "open_pause_menu")
	_call(scene, "close_screens"); _call(scene, "close_pause_menu"); await _frames(3)
	_expect(owner.desired_mode() == Input.MOUSE_MODE_VISIBLE, "console still open -> visible")
	_call(scene, "close_dev_console"); await _frames(3)
	_expect(owner.desired_mode() == Input.MOUSE_MODE_CAPTURED, "all closed -> captured")
	# Freed without closing: no leak.
	var token_owner := Node.new(); root.add_child(token_owner)
	owner.push_release(&"screen", token_owner); token_owner.queue_free(); await _frames(2)
	_expect(owner.reasons().is_empty(), "freed owner auto-popped")
	# Focus loss.
	owner.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	_expect(owner.desired_mode() == Input.MOUSE_MODE_VISIBLE, "focus out -> visible")
	# Returning click is consumed: inject LMB press, expect no FSM WINDUP this frame.
	...
	scene.queue_free(); await _frames(2)
	_expect_no_orphans()
	quit(0 if _failures == 0 else 1)
```

The method names in `MODALS` are the ones the scene and orchestrator already expose where they exist (`exit_photo_mode`, `is_photo_mode_open`, `close_station` exist today); the test adds thin wrappers where a modal is opened only from input. Acceptance in 8.

---

## 4. Combat: one FSM, two tuning profiles

### 4.1 Shape

`ActionFSM` stays the single state machine. It gains a `profile: StringName` (`&"tp"` or `&"fp"`) set by `PlayerController.set_view`, and reads every timing from a new data file `data/combat/profiles.json` keyed `profile -> family -> parameter`. NPC actors always use `tp` (their timings are what the player reads as telegraphs). Changing view mid-attack takes effect at the next state entry, never mid-state.

What differs between the two profiles, in kind:

| | Third person (Souls-like) | First person (Skyrim-like) |
|---|---|---|
| Commitment | Windups cannot be cancelled (except dagger and casting, early frames). Recovery opens to dodge and chain late. | Windups cancel into block or dodge on any frame. Recovery opens early. |
| Stamina | Every swing costs real stamina; running dry is the main limiter. | Light swings are almost free; heavy (power) swings cost a lot. |
| Movement while attacking | Planted, with a short lunge (root motion) during ACTIVE. | Walk while swinging, no lunge. |
| Poise | Light hits chip poise; trades are decided by poise and hyper armour. | Light hits barely touch poise; heavy hits stagger. No hyper armour. |
| Parry | Wider window, rewards reading telegraphs. | Narrower window; block is stronger and wider instead. |
| Dodge | Roll with long i-frames, 1.3-1.8 m. | Sidestep with short i-frames, 0.9 m. |
| Hit test | Swept weapon hurtbox only. | Swept hurtbox plus a 0.15 m forgiveness capsule along the crosshair ray. |
| Lock-on | Yes, camera follows the target. | Marker only. |
| Block arc | 120 degrees (`FRONT_ARC_COS 0.5`, unchanged) | 140 degrees (cos 0.34) |

**Changed 2026-12-23** (the view is a matter of taste, never of advantage): the rows Parry, Dodge i-frames, Block, dodge stamina and Block arc no longer differ. First person takes the third-person values in every table below; its step length, break-off and cooldown stay its own. `profiles.json` is right where this text still shows two numbers.

### 4.2 Families and archetypes

Six families. All 12 archetypes map to one; per-archetype multipliers apply on top (frames are rounded after multiplying).

| Archetype | Weapon id | Hands | Family | Frame mult | Poise mult | Parry mult | Reach (m, capsule centre to tip) | Note |
|---|---|---|---|---|---|---|---|---|
| arming_sword | wpn.blade.arming | 1 | 1H + shield | 1.00 | 1.00 | 1.00 | 1.50 | Family baseline; default slot 1 with heater shield. |
| falchion | wpn.blade.curved | 1 | 1H + shield | 0.91 | 0.90 | 0.90 | 1.45 | speed 1.10 in data. |
| battle_axe | wpn.heavy.axe | 1 | 1H + shield | 1.12 | 1.40 | 0.60 | 1.40 | Slower, hits harder, poor parry. |
| flanged_mace | wpn.blunt.mace | 1 | 1H + shield | 1.12 | 1.50 | 0.60 | 1.35 | AP 0.35: best vs plate. |
| great_dane_axe | wpn.heavy.great_axe | 2 | 2H heavy | 1.00 | 1.00 | 1.00 | 1.85 | Family baseline; default slot 2. |
| lucerne_warhammer | wpn.blunt.warhammer | 2 | 2H heavy | 1.08 | 0.97 | 1.10 | 1.80 | AP 0.45. |
| bastard_longsword | wpn.blade.long | 2 | 2H heavy | 0.78 | 0.65 | 2.00 | 1.65 | The quick end of the family: two-handed sword timing. |
| ash_spear | wpn.polearm.spear | 2 | polearm | 1.00 | 1.00 | 1.00 | 2.55 | Family baseline. |
| halberd | wpn.polearm.halberd | 2 | polearm | 1.15 | 1.70 | 0.85 | 2.75 | |
| rondel_dagger | wpn.short.dagger | 1 | dagger | 1.00 | 1.00 | 1.00 | 1.05 | No shield (off hand free). |
| recurve_bow | wpn.ranged.longbow | 2 | bow | 1.00 | 1.00 | 0 | n/a | Default slot 3. |
| spell_staff | wpn.blunt.staff | 2 | staff | 1.00 | 1.00 | 1.00 | 2.15 (shove/jab) | Default slot 4. |

Reach = `reach_m` from `FALLBACK_WEAPONS` + 0.55 m (shoulder-to-capsule-centre plus arm), not the current `reach_m + 1.15` cone.

The two animation families in `rig_style_defaults.gd:10` grow to six clip sets (`one_hand`, `two_hand_heavy`, `polearm`, `dagger`, `bow`, `staff`); that file and the clip authoring belong to the Gear track (rig). Until those clips exist, the FSM still runs the per-family timings below and stretches the nearest existing clip to them, so the numbers are testable before the art lands.

### 4.3 Parameter tables

Frames are at 60 fps (1 frame = 16.7 ms). "w / a / r" is windup / active / recovery. "Chain from" is the recovery frame from which a buffered attack starts. "Today" is what the valley does now.

**Shared across families** (unless a table overrides): dodge stamina 18 tp / 12 fp; dodge cooldown 15 f tp / 21 f fp (implements `movesets.json` `cooldown 0.25` for tp); shove 10/7/15 f tp, 8/7/10 f fp, stamina 14 tp / 8 fp; block holds stamina regen at 50%; Guard-stance values are listed, with Flow x0.67 and Press x0.44 on parry windows (the ratios of 0.18/0.12/0.08 in COMBAT.md §5).

#### A. One-handed + shield (arming_sword, falchion, battle_axe, flanged_mace)

| Parameter | Third person | First person | Today (valley) |
|---|---|---|---|
| Light w / a / r (frames) | 16 / 6 / 20 | 11 / 6 / 13 | 12 / 8 / 14 (blade data) |
| Heavy w / a / r | 30 / 7 / 28 | 24 / 7 / 18 | 22 / 10 / 19 (x1.8/1.15/1.35) |
| Stamina light / heavy | 14 / 30 | 4 / 24 | 10 / 22 |
| Poise damage light / heavy | 14 / 32 | 6 / 24 | none applied to encounter enemies |
| Reach (arming sword) | 1.50 m | 1.50 m + 0.15 m forgiveness | about 2.4 m cone, ±75 degrees |
| Hit-stop light / heavy (ms) | 60 / 95 | 40 / 70 | 45-90, enemy side only |
| Parry window | 167 ms (10 f) | 117 ms (7 f) | 220 ms |
| Block: hp chip / stamina per light hit taken | 10% / 16 | 8% / 10 | 12% / none applied |
| Dodge i-frames, distance | 300 ms (18 f), 1.6 m roll | 100 ms (6 f), 0.9 m step | 280 ms, about 1.35 m |
| Move multiplier while attacking | 0.20, lunge 0.35 m in ACTIVE | 0.75, no lunge | 0.75 |
| Chain from recovery frame | 8 of 20 | 5 of 13 | 45% |
| Dodge / block cancel | recovery frame 12+; never in windup | any windup frame; any recovery frame | windup only (dodge), never recovery |
| Hyper armour | none | none | none |

#### B. Two-handed heavy (great_dane_axe, lucerne_warhammer, bastard_longsword)

| Parameter | Third person | First person | Today |
|---|---|---|---|
| Light w / a / r | 26 / 8 / 30 | 19 / 8 / 22 | 19 / 11 / 24 (heavy data) |
| Heavy w / a / r | 46 / 9 / 40 | 36 / 9 / 28 | 35 / 12 / 32 |
| Stamina light / heavy | 24 / 50 | 8 / 35 | 14 / 31 |
| Poise damage light / heavy | 30 / 64 | 14 / 46 | none |
| Reach (Dane axe) | 1.85 m | 1.85 m + 0.15 m | about 2.8 m cone |
| Hit-stop light / heavy | 95 / 130 ms | 65 / 95 ms | 45-90 |
| Parry window | 100 ms (6 f) | 67 ms (4 f) | 220 ms |
| Block: chip / stamina per light hit | 15% / 22 | 12% / 14 | 12% / none |
| Dodge i-frames, distance | 250 ms (15 f), 1.3 m | 83 ms (5 f), 0.8 m | 280 ms |
| Move multiplier while attacking | 0.05, lunge 0.50 m | 0.55, no lunge | 0.55 |
| Chain from | 16 of 30 | 11 of 22 | 45% |
| Dodge / block cancel | recovery frame 20+; never in windup | any windup frame; any recovery frame | |
| Hyper armour | ACTIVE frames of light and heavy; heavy windup from frame 20 | none | heavy ACTIVE only |

#### C. Polearm (ash_spear, halberd). Light is a thrust, heavy is a sweep

| Parameter | Third person | First person | Today |
|---|---|---|---|
| Light (thrust) w / a / r | 20 / 7 / 24 | 14 / 7 / 16 | plays heavy clip, 19 / 11 / 24 |
| Heavy (sweep) w / a / r | 36 / 10 / 34 | 28 / 10 / 22 | 35 / 12 / 32 |
| Stamina light / heavy | 16 / 34 | 5 / 26 | 14 / 31 |
| Poise damage light / heavy | 18 / 40 | 8 / 30 | none |
| Reach (spear) | 2.55 m | 2.55 m + 0.15 m | about 3.15 m cone |
| Point-blank penalty (target closer than 1.0 m) | damage x0.5 | damage x0.75 | none |
| Sweep targets | up to 3 | up to 3 | 3 (data, not used in valley) |
| Hit-stop light / heavy | 70 / 105 ms | 50 / 75 ms | 45-90 |
| Parry window | 117 ms (7 f) | 83 ms (5 f) | 220 ms |
| Block: chip / stamina per light hit | 14% / 20 | 11% / 12 | |
| Dodge i-frames, distance | 267 ms (16 f), 1.4 m | 100 ms (6 f), 0.9 m | 280 ms |
| Move multiplier while attacking | 0.15, step 0.25 m | 0.65 | 0.55 |
| Chain from | 12 of 24 | 7 of 16 | 45% |
| Dodge / block cancel | recovery frame 14+ | any | |
| Hyper armour | none | none | heavy ACTIVE (plays heavy family) |

#### D. Dagger (rondel_dagger)

| Parameter | Third person | First person | Today |
|---|---|---|---|
| Light w / a / r | 9 / 4 / 13 | 7 / 4 / 9 | plays blade clip, 12 / 8 / 14 |
| Heavy (thrust) w / a / r | 20 / 5 / 22 | 16 / 5 / 14 | 22 / 10 / 19 |
| Stamina light / heavy | 9 / 20 | 2 / 15 | 10 / 22 |
| Poise damage light / heavy | 7 / 16 | 3 / 12 | none |
| Reach | 1.05 m | 1.05 m + 0.15 m | about 1.7 m cone |
| Hit from behind (within 60 degrees of target's back) | damage x2.0 | damage x2.0 | none |
| Hit-stop light / heavy | 35 / 60 ms | 25 / 45 ms | 45-90 |
| Parry window | 150 ms (9 f) | 117 ms (7 f) | 220 ms |
| Block: chip / stamina per light hit | 25% / 24 | 20% / 16 | |
| Dodge i-frames, distance | 367 ms (22 f), 1.8 m | 133 ms (8 f), 1.0 m | 280 ms |
| Move multiplier while attacking | 0.40, lunge 0.45 m | 0.90 | 0.75 |
| Chain from | 4 of 13 | 3 of 9 | 45% |
| Dodge / block cancel | windup frames 0-4; recovery frame 5+ | any | |
| Hyper armour | none | none | none |

#### E. Bow (recurve_bow)

| Parameter | Third person | First person | Today |
|---|---|---|---|
| Draw to full | 51 f (0.85 s) | 42 f (0.70 s) | 1.4 per s (0.71 s), during WINDUP |
| Release (active) / recovery to next nock | 1 / 18 f | 1 / 12 f | fires at ACTIVE |
| Hold at full before sway grows | 84 f (1.4 s) | 120 f (2.0 s) | auto-release at 1.1 s (`MAX_CHARGE`) |
| Sway after hold time | 0.4 degree amplitude, growing 0.4 degree/s | 0.3, growing 0.3/s | none |
| Stamina: draw / per second held | 12 / 10 | 6 / 5 | none |
| Arrow speed (draw 0.25 to 1.0) | 28-58 m/s | 28-58 m/s | same |
| Poise damage at full draw | 16 | 10 | none |
| Hit-stop | 30 ms on hit, target only; none on release | 20 ms, target only | |
| Parry | none | none | 220 ms (any weapon) |
| Block | 25% efficiency, no parry | 25% | |
| Dodge i-frames, distance | 317 ms (19 f), 1.6 m | 117 ms (7 f), 0.9 m | 280 ms |
| Move multiplier while drawing | 0.40 | 0.50 | 0.75 |
| Cancel | dodge or block cancels the draw (arrow stays nocked, draw resets) on any frame | same | dodge only from WINDUP |
| Camera | Aim profile (2.2) | -8 degree zoom past 60% draw | none |

#### F. Staff (spell_staff). `attack` casts a bolt, held `attack` charges it, `shove` is a staff jab

| Parameter | Third person | First person | Today |
|---|---|---|---|
| Bolt cast w / a / r | 22 / 4 / 20 | 16 / 4 / 14 | plays heavy clip; charge +2.2/s, fires at ACTIVE |
| Charged bolt w / a / r | 40 / 4 / 26 | 30 / 4 / 18 | |
| Stamina bolt / charged | 10 / 22 | 6 / 18 | none |
| Poise damage bolt / charged | 8 / 20 | 6 / 16 | none |
| Bolt speed / gravity | 34 m/s / 1.2 | 34 / 1.2 | same |
| Jab reach | 2.15 m | 2.15 m + 0.15 m | |
| Hit-stop bolt / charged | 40 / 70 ms (target only) | 30 / 50 ms | |
| Parry window (staff haft) | 133 ms (8 f) | 100 ms (6 f) | 220 ms |
| Block: chip / stamina per light hit | 12% / 18 | 10% / 12 | |
| Dodge i-frames, distance | 300 ms (18 f), 1.6 m | 100 ms (6 f), 0.9 m | 280 ms |
| Move multiplier while casting | 0.35 | 0.70 | 0.55 |
| Chain from | 10 of 20 | 6 of 14 | 45% |
| Cancel | dodge cancels cast windup until frame 12 (bolt lost, no stamina refund) | any frame | |
| `cast_bolt` (G) | only with staff equipped; otherwise plays a short "no focus" shake and does nothing | same | casts with any weapon |

How visibly the families differ (third person, light attack total frames): dagger 26, 1H 42, polearm 51, staff bolt 46, 2H heavy 64; stamina 9 / 14 / 16 / 10 / 24; parry 150 / 167 / 117 / 133 / 100 ms; i-frames 367 / 300 / 267 / 300 / 250 ms. First person is shorter in every timing row and cheaper in every light-stamina row.

### 4.4 Rules that apply to every family

1. **One melee hit test.** The valley's cone (`apply_player_melee_hit`) is replaced by the RigActor sweep extended to encounter targets: `HitSweeper` sweeps the weapon hurtbox every physics tick of ACTIVE, against layer 1 for walls (`HitSweeper.world_blocks`) and against RigActor hurtboxes and encounter hit bodies (layer 5). Each target can be hit once per swing (sweeps: up to 3). In first person the sweep adds a capsule of radius 0.15 m along the crosshair ray, out to the family reach.
2. **Stamina gate.** An attack, dodge or block-hit needs stamina >= 50% of its cost to start (change in `vitals.gd`). Below that it fails with a short "winded" shake and the `actor_humanoid_hurt` breath at low volume.
3. **Enemy attacks go through the player's defences.** One resolver, `RigActor.receive_hit`, decides every hit on the player: i-frames, block arc (facing), parry window from the table above, guard break, stamina cost, poise, hitstun. The AI track's `_tick_humanoid_fighter` calls it instead of writing `vitals.hp` (`valley_combat_encounters.gd`). The hp floor of 1 is removed; reaching 0 enters DOWNED, which the valley already has a state for in the FSM.
4. **Hit-stop freezes both sides.** Attacker and target (FSM timers, rig animation, root motion) pause for the hit-stop ms; nothing else in the world does. Implemented as a per-actor `hitstop` value in `ActionFSM` (it already has `fsm.hitstop`, set by `_try_hit`), honoured by RigActor and by encounter actors. The early return at `living_valley.gd:2646-2648` goes.
5. **Telegraphs.** Every enemy attack windup a player faces is at least 24 frames (0.40 s) after all speed modifiers (stance, haste, difficulty). The valley encounter values already meet this: Ser Aldric 0.55 s, bandit skirmisher 0.44, bandit heavy 0.72, bandit marksman 0.95, wolves 0.48 (`valley_combat_encounters.gd:411-416, 463-468, 492-497, 521-526, 765-770`). Archetype data does not: `docs/AI_BEHAVIOR_AUDIT_SPEC.md` §0 item 6 and §5.3 report 15 attacks under 0.40 s in `data/monsters/archetypes.json` (the `pack_hunter` bite is 0.35 s). The floor goes in `data/combat/feedback.json` as `"telegraph_min_ms": 400`, read by both the FSM (for NPC RigActors) and the AI track's encounter code, which clamps on load as AI spec §5.3 says. Enemy timings are the same in both views (AI spec §5.9); the first-person profile does not shorten them.

6. **Weapon swap.** `weapon_slot_1..4` and `swap_weapon` change the loadout slot only (section 7). Stance changes only on `stance_*` and `stance_cycle`. The `_slot_swap_frame` hack and PlayerController's blade/heavy `equip` toggle (541-542) go. Swap takes 18 f tp / 12 f fp and can't start during ACTIVE.
7. **Determinism.** Engine RNG is still used in combat code: `rig_actor.gd:109` (`rng := RandomNumberGenerator.new()`, used for directional assist at 1083), `combat_rules.gd:25` (`damage(..., rng: RandomNumberGenerator)`), `defeat_rules.gd:62-64`, and `npc_dummy.gd:17,96,98`. All move to `RealmRng` seeded from `actor_id` and an attack counter (`combat_feel_director.gd` already does this).

### 4.5 Agreement with `docs/AI_BEHAVIOR_AUDIT_SPEC.md`

That spec landed while this one was being written. Its §5.9 lists the numbers it takes from here; where they differ, this spec owns the number and the AI spec should update its table:

| Number | AI spec assumes | This spec | Action |
|---|---|---|---|
| Player dodge i-frames | 0.28 s for all | per family and view, 83-367 ms (4.3) | AI code reads them through `RigActor.receive_hit`, never as a constant. |
| Block cone | 120 degrees (§5.3, "Player defence") | 120 degrees third person, 140 degrees first person (4.1) | Same: the cone is applied inside `receive_hit`, so the AI side needs no number. |
| Parry window, stamina, poise per weapon | "from COMBAT_CONTROLS_AUDIT_SPEC" | tables in 4.3, data in `data/combat/profiles.json` | none |
| Hold threshold, hitstun | 0.22 s, 0.28 s | unchanged | none |
| Telegraph floor | 0.40 s, shared | 0.40 s, `telegraph_min_ms` in `feedback.json` | both read the one value |
| Enemy windup sound | grunt, weapon scrape or snarl at windup start (§5.3) | the AI spec's cue wins; 6.2's low swing hiss is only the fallback when an enemy has none | none |
| Player HP floor at `living_valley.gd:2711` | Combat's call (§1.3, C-1) | removed; 0 hp enters DOWNED (4.4 item 3) | C4 |


---

## 5. Aiming

### 5.1 Crosshair

- Shown in both views while the world has focus and no modal reason is pushed (3.2). Hidden in photo mode and when the HUD is suppressed.
- Same construction as the inn's (`inn_hud.gd:152-170`): four bars 6 x 2 px, ink colour from the active skin at 0.90 alpha, dark backing (0.05, 0.04, 0.03, 0.72), 3 px gap. Third person adds a 2 px centre dot.
- While drawing the bow or charging the staff, the gap closes from 3 px to 1 px with draw amount.
- It always sits at the exact screen centre; the shot goes there (5.2).
- New HUD widget registered through `world_hud_orchestrator.register_hud_prompt` (line 1170) so every scene gets it; ownership of the widget file is shared with the UI track.

### 5.2 Where the shot goes

1. Aim point: cast a ray from the camera through the screen centre, 120 m, against layer 1 and layer 5, excluding the player. The hit point is the aim point; with no hit, the point at 120 m.
2. Spawn point: the bow's arrow rest (rig socket `weapon_l` plus the arrow offset) or the staff tip, in both views. If the segment from the camera to the spawn point is blocked (hero's muzzle inside a wall), spawn at the camera ray's first point that is clear of the hero's capsule.
3. Launch: solve the low ballistic arc from spawn point to aim point for the arrow's speed and gravity (closed form for a drag-free projectile). If no solution exists (out of range), fire at 45 degrees elevation in the aim direction.
4. Integrate analytically: `RangedArrowProjectile` stores `p0`, `v0`, `t` and each tick computes `p(t) = p0 + v0 t + 0.5 g t^2`, sweeping a ray from `p(t - dt)` to `p(t)`. This removes the Euler error. `air_drag` stays 0 for arrows and bolts (it is 0 today, `ranged_arrow_projectile.gd:48`).
5. `_player_aim_ray` loses its third-person `actor + 1.45` origin and its 4.5 m staleness rule.

Result: with any shoulder offset, in either view, the arrow passes through the point under the crosshair, gravity included. The acceptance test (8, change C5) fires at targets at 10 m and 30 m and measures the landing point against the crosshair ray hit; error must be under 0.0625 m (1 voxel).

### 5.3 Soft-lock

- First person and unlocked third person: if a valid lock-on candidate's `lock_on_point` is within 2.5 degrees of the crosshair ray and within 40 m with line of sight, the aim point snaps to that point. Melee uses the same rule with 6 degrees for the 0.15 m forgiveness capsule direction.
- Locked third person: the bow and staff aim at the locked target's `lock_on_point` unless the player moves the mouse more than 40 px or the stick past 0.3 during the draw, which hands aim back to the crosshair for that shot.
- Soft-lock never turns the camera.
- New pref `gameplay.aim_assist`, 0.0-1.0, default 1.0, scales both angles; 0 turns it off.

---

## 6. VFX and audio

### 6.1 Voxel-cohesive effects

| Effect | Spec | Today |
|---|---|---|
| Swing arc | Stepped quads snapped to the 1/16 m grid: sample the blade tip each physics tick of ACTIVE, snap to the grid, draw unlit quads 1 voxel wide between consecutive snapped points, fade in 3 steps over 0.12 s. Colour from `trail_color` in the moveset profile. Heavy attacks 2 voxels wide. | Smooth Catmull-Rom ribbon, 14 samples, 0.18 s |
| Parry spark | 6 cubes of 1/16 m, bright metal colour, launched in a 60-degree cone from the contact point, life 0.20 s, no gravity for the first 0.05 s | 18 streaks 0.008-0.015 m wide |
| Block spark | 4 cubes (metal shield) or 4 wood-chip cubes (timber shield) | 10 streaks |
| Hit | 3 cubes of the target's material colour (cloth, leather, iron); blood cubes only per `content.gore` | 10-14 streaks |
| Arrow impact | 2 cubes, plus the lodged arrow (existing pool of 24) | |
| Guard break | 8 cubes in a ring, 0.25 s | |
| Hit-stop | both actors freeze (4.4); no screen effect | enemy side only |
| Recoil | parried attacker plays a recoil pose for `parry recoil 0.45 s` (vitals.json); blocking defender slides back 0.10 m (tp) / 0.05 m (fp) | |
| Camera shake | from `feedback.json`, scaled by 1 - `accessibility.motion_reduction`; none on light hits in first person | |

Budget: at most 8 cubes per event, at most 48 live cubes in the pool (the existing MultiMesh size), one MultiMesh draw call for all sparks and one for all trail quads. No GPUParticles. Spawns use RealmRng.

### 6.2 SoundBank cue timing

| Moment | Cue | When |
|---|---|---|
| Enemy windup start | the AI spec's tell (§5.3: grunt, weapon scrape, snarl); fallback `wpn_swing_*` for the enemy's family at -14 dB, pitch 0.8 | first windup frame: this is the audible telegraph |
| Player or enemy swing | `wpn_swing_{family}` | last 3 frames of windup, so the whoosh leads the hit |
| Hit on flesh or cloth | `hit_flesh` or `thud_cloth`, then `actor_*_hurt` 60 ms later | the frame the sweep connects |
| Hit on leather / plate / chitin | `hit_leather` / `hit_plate` / `hit_bone_chitin` | same |
| Block | `clang_metal` (metal shield, weapon block) or `impact_wood` (timber shield: heater, kite, buckler per their material) | on block resolve |
| Parry | `combat_parry` | on parry resolve |
| Guard break | `clang_metal` at +3 dB, pitch 0.85 | |
| Bow release | `wpn_ranged_release` | release frame |
| Arrow into wood / stone | `impact_wood` / `land_stone` at -6 dB | on lodge |
| Dodge | `land_wood` or `land_stone` by surface, -8 dB | at roll end (landing) |
| Kill | `actor_humanoid_death` / `actor_beast_death` | on DEAD |

All through `WorldAudioBridge` (`on_weapon_swing`, `on_combat_hit`, `on_combat_parry`, `on_combat_block`), never `SoundBank` directly. The bridge's `armour_hit_cue` already maps material to cue; encounter targets carry `impact_material` and `armor_type` metadata (`valley_combat_encounters.gd:945-946`), so the hit call has what it needs. `CombatFeelDirector.resolve_armour_impact_cue` (`combat_feel_director.gd:1618`) holds the same mapping for nine materials; the bridge should use one table, not two. New cues worth recording later (not required for the gate): bow draw creak, roll cloth rustle, arrow thunk into wood.

### 6.3 No particle spam

- At most one spark event per contact (a sweep that touches a target on two ticks makes one event).
- At most 3 spark events per actor per second; extra events still play sound.
- At most 2 simultaneous swing trails per actor.

---

## 7. Input

All new actions go into `data/input/actions.json` with the full schema (id, label, group, context, default_keys, gamepad, mode, allow_toggle, remappable, doc). `python3 tools/input_lint/input_lint.py --strict-raw` must exit 0 after every change, and no two `world` actions may share a key or button.

### 7.1 Additions and moves

| Action | Context | Keyboard / mouse | Gamepad | Mode | Change |
|---|---|---|---|---|---|
| `lock_on` | world | MOUSE_BUTTON_MIDDLE | JOY_BUTTON_RIGHT_STICK | press | new |
| `heavy_attack` | world | MOUSE_BUTTON_XBUTTON2 | (none; hold RT) | press | moved off middle mouse; holding `attack` past `HOLD_T` already gives a heavy |
| `dodge` | world | KEY_ALT, MOUSE_BUTTON_XBUTTON1 | JOY_BUTTON_B | press | adds Mouse 4 |
| `toggle_view` | world | KEY_V | none by default | press | gives up the right-stick click to `lock_on` |
| `weapon_slot_1` .. `weapon_slot_4` | world | KEY_1 .. KEY_4 | none (dpad-left `swap_weapon` cycles) | press | new; replaces the valley's reuse of stance and spell keys |
| `spell_slot_1` .. `spell_slot_3` | world | KEY_5 .. KEY_7 | unchanged (none) | press | moved from 4-6 |
| `stance_guard` / `stance_flow` / `stance_press` | world | KEY_8 / KEY_9 / KEY_0 | none (`stance_cycle` Y) | press | moved from 1-3 |
| `lock_on_switch_left` / `_right` | world | KEY_COMMA / KEY_PERIOD (and the mouse flick) | none | press | new, remappable |
| `debug_deed_burn` / `_grain` / `_raiders` | debug | KEY_F2 / KEY_F3 / KEY_F4 (read only with `--dev-shortcuts`) | none | press | moved from `_VALLEY_SHORTCUT_SPECS`; debug context only, so F1 no longer collides with `toggle_help` in world |
| `debug_toggle_dungeon` / `debug_cycle_hamlet` | debug | KEY_F6 / KEY_F10 (`debug_quick_save_valley` not added) | none | press | cycle hamlet moves off F5 so `quick_save` works |
| `debug_worldline` | debug | KEY_F8 | none | press | Shift+W / Ctrl+W dropped: `actions.json` has no modifier syntax |
| `valley_chronicle_book` (B) | | | | | removed: `open_chronicle` (L) already opens the chronicle |

Net count as built: 122 (79 + `lock_on` + 2 lock-on switch + 4 weapon slots + 5 screen hotkeys + `open_travel` + `map_select_site` + 11 render feature toggles + 12 slice showcase rows + 6 valley debug rows); the proposal counted 93 because it did not know the other scenes' hidden registrations. Update `docs/INPUT.md` (lines 8 and 40) and `game/actors/player/tests/test_input_and_prefs_wiring.gd` (lines 5, 93, 116-117).

*(2026-12-16, lane docs-sync: WS4 then added `open_chronicle_book` (F11; the player's Chronicle Book, back on its own key) and `open_worldline` (F8; the player's Worldline page, while `debug_worldline` keeps F8 in debug builds with `--dev-shortcuts`), so `--check-boot` on integration `f82d09c` prints `input=124/124`.)*

`input_binder.gd` already turns `MOUSE_BUTTON_XBUTTON1/2` tokens into events and `input_lint.py` accepts them (both checked).

### 7.2 Lint addition (request to the tools owner)

`input_lint.py` strips strings before scanning, so `OS.find_keycode_from_string("F5")` and `InputMap.add_action(...)` outside the input layer pass today. Add a check that fails on `InputMap.add_action`, `InputMap.action_add_event` and `OS.find_keycode_from_string` outside `game/core/input_binder.gd` and tests. Add the `Input.mouse_mode =` rule from 3.3 to the same tool.

### 7.3 Prefs additions (`data/config/client_prefs.json`, `docs/CLIENT_PREFS.md`)

| Key | Type | Range | Default |
|---|---|---|---|
| `camera.perspective` | enum | first_person, third_person | **third_person** (was first_person) |
| `camera.fov_deg` | float | 55-90 | **62** (was 68, range 55-110) |
| `camera.tp_fov_deg` | float | 40-70 | 52 (new) |
| `camera.tp_shoulder_offset_m` | float | -0.40 to 0.40 | 0.0 (new) |
| `camera.tp_distance_m` | float | 2.0-4.5 | 4.0 (new; the wheel writes it) |
| `camera.lock_on_toggle` | bool | | true (new; false = hold to lock) |
| `gameplay.aim_assist` | float | 0-1 | 1.0 (new) |

All per `player_slot`, read through `ClientPrefsStore`.

---

## 8. Prioritised code changes

Each change lists the files, the owning track if not this one, the acceptance lines (each checkable by a script or a screenshot), the captures, and what to verify in live play. Order is by how much it fixes per line of code.

### C1. Hero at scale 1.0 and camera defaults (P0)

- Files: `game/actors/player/player_controller.gd` (constants, defaults, probe radius and mask, near plane, sub-profiles, interior and doorway rules, recovery delay); `living_valley.gd:1241` remove the rig scale (Gear track owns the spawn function: request), `living_valley.gd:1252-1257` remove the camera overrides and read `camera.perspective`; `data/config/client_prefs.json` and `docs/CLIENT_PREFS.md` (7.3).
- Acceptance:
  - `grep -n "Vector3(1.26" game/scenes/valley/living_valley.gd` returns nothing.
  - A headless test spawns the valley player and asserts: `player_actor.rig.scale == Vector3.ONE`; with view `tp` and no obstacles, after 60 frames the camera is 3.8 ± 0.05 m from the pivot, the pivot is 1.40 ± 0.02 m above the actor origin, `cam.fov == 52`.
  - The probe query's `collision_mask == 1`.
  - Setting `camera.perspective = first_person` and reloading spawns in first person with `cam.fov == 62`.
- Captures: hero idle in the valley at default camera, both views; hero standing next to a valley villager, side on, to show equal height (head tops level within 1 voxel).
- VERIFY IN LIVE PLAY: framing feels Souls-like; the default distance and FOV are right.

### C2. Mouse capture owner (P0)

- Files: new `game/actors/player/mouse_capture_owner.gd`; `player_controller.gd` (remove writes at 377, 402, 408; consume the returning click; remove uncaptured mouse-look); `living_valley.gd` (472, 482, 1374-1416); `world_hud_orchestrator.gd` (1918, 1977, 2028-2036; UI track: request); `player_screens_host.gd` (601-630; UI track); `realm_travel_signpost.gd` (464-493; UI track); `valley_pause_menu.gd` (659-748); the hamlet, inn, dungeon and launcher writers listed in 1.4; new test and tool from 3.4.
- Acceptance:
  - `test_mouse_capture_modals.gd` exits 0: every modal in 3.4 opens to VISIBLE with its reason pushed, closes to CAPTURED with an empty stack; the out-of-order nesting case and the freed-owner case pass; zero orphan nodes at exit.
  - `grep -rn "Input.mouse_mode =" game --include=*.gd | grep -v mouse_capture_owner.gd | grep -v /tests/` returns nothing.
  - Injecting a left-click press while uncaptured with an empty stack leaves the FSM in IDLE that frame and the next.
- Captures: none (script gate). The windowed `check_mouse_capture_live.gd` is run once on Windows and its log kept.
- VERIFY IN LIVE PLAY: Alt-Tab out and back mid-fight; the first click only recaptures.

### C3. Input map cleanup (P0)

- Files: `data/input/actions.json` (7.1); `player_controller.gd` (`ACTIONS` list, stance and swap handling at 541-553); `living_valley.gd:40-53` and `:2195-2268` (remove `_VALLEY_SHORTCUT_SPECS`; read `weapon_slot_*`); `docs/INPUT.md`; `test_input_and_prefs_wiring.gd`.
- Acceptance:
  - `python3 tools/input_lint/input_lint.py --actions data/input/actions.json --scan game --strict-raw` exits 0.
  - `grep -n "find_keycode_from_string\|InputMap.add_action" game/scenes/valley/living_valley.gd` returns nothing.
  - A headless test presses `weapon_slot_2` and asserts the loadout slot is 2 and the stance is unchanged; presses `stance_flow` and asserts the stance changed and the slot did not.
  - `ib.action_count() == 93` in the wiring test.
- VERIFY IN LIVE PLAY: the new number-row layout reads well; whether toggle_view needs a pad binding (section 9).

### C4. One hit path, defences that work, hit-stop on both sides (P0)

- Files: `game/combat/action_fsm.gd` (profile field, read `data/combat/profiles.json`, cancel windows, dodge from RECOVER, dodge cooldown, hyper-armour rule per family); new `data/combat/profiles.json` (section 4 tables); `game/combat/hit_sweeper.gd` (sweep against layer 5 hit bodies); `game/combat/vitals.gd` (50% stamina gate); `rig_actor.gd` (`receive_hit` uses the table parry and block arc per profile, RealmRng for assist); `living_valley.gd` `action_perform_melee_swing`, `_tick_live_combat`, `_on_enemy_attack_resolved` (remove cone call, hp floor, early return); `valley_combat_encounters.gd` `apply_player_melee_hit`, `try_player_block_or_parry`, `_tick_humanoid_fighter` (AI track: call `RigActor.receive_hit`, honour hit-stop, move hit bodies to layer 5 only).
- Acceptance (headless, deterministic seed):
  - A melee swing at a bandit standing behind a fence 1.0 m away, with the blade path through the fence, deals no damage.
  - An arming sword does not hit a target 2.0 m away (reach 1.50); a spear does hit it.
  - An enemy attack landing while the player is in DODGE within the table i-frames deals 0 damage; the same attack 1 frame after the i-frames deals damage.
  - Blocking with the attacker directly behind the player does not block.
  - A blocked hit reduces player stamina by the table value.
  - The player at 5 hp taking a 15 hp hit enters DOWNED.
  - During a 95 ms hit-stop both the player's and the target's FSM `state_t` stay constant.
  - For each family, profile `tp` and `fp` produce the light-attack frame counts in the tables (count frames in WINDUP, ACTIVE, RECOVER).
  - `grep -rn "RandomNumberGenerator.new\|rng: RandomNumberGenerator\|\.randf()\|\.randi()" game/combat game/actors/player --include=*.gd | grep -v /tests/` returns nothing (today it finds `rig_actor.gd:109,1083`, `combat_rules.gd:25`, `defeat_rules.gd:62-64`, `npc_dummy.gd:17,96,98`).
- Captures: for each of the six families, three frames in third person and three in first person: a hit (contact frame), a block (contact frame), a parry (spark frame). 36 captures, named `combat_{family}_{tp|fp}_{hit|block|parry}.png`.
- VERIFY IN LIVE PLAY: third person feels committed and readable; first person feels quick and loose; the parry windows are fair against Ser Aldric.

### C5. Aiming and crosshair (P1)

- Files: `ranged_arrow_projectile.gd` (analytic integration); `living_valley.gd` `_player_aim_ray`, `action_fire_recurve_bow`, `action_cast_spell_bolt` (aim point, spawn socket, ballistic solve); new crosshair widget (UI track for the file, this track for the logic); `player_controller.gd` (Aim profile, first-person zoom); `action_fsm.gd` (bow exempt from `MAX_CHARGE`).
- Acceptance (headless, script places a 1 m target plate and a camera, fires at full draw and minimum draw, both views, shoulder offset -0.40, 0 and +0.40):
  - Landing point within 0.0625 m of the crosshair-ray hit point at 10 m and at 30 m, every combination.
  - Holding a full draw for 3.0 s does not release the arrow.
- Captures: crosshair in both views over a target at 10 m and 30 m, with the lodged arrow visible after release (4 captures).
- VERIFY IN LIVE PLAY: the Aim profile blend is comfortable; the crosshair is readable on bright sky and dark stone.

### C6. Lock-on (P1)

- Files: new `game/actors/player/lock_on_targeter.gd`; `player_controller.gd` (locked camera and strafe); `rig_actor.gd` (join group, `lock_on_point`); `valley_combat_encounters.gd` (AI track: join group); marker widget (UI track for the file).
- Acceptance (headless):
  - With three bandits at (5 m, 0 degrees), (4 m, 30 degrees), (12 m, 5 degrees), pressing `lock_on` selects the first (score 10 vs 38 vs 29).
  - A target at 21 m breaks the lock; a target behind a wall for 1.6 s breaks it.
  - Killing the locked target with another within 8 m retargets it.
  - While locked, after 30 frames of input-free play, the camera yaw points within 5 degrees of the hero-target midpoint.
  - In first person, pressing `lock_on` sets a target and leaves camera yaw unchanged.
- Captures: locked on Ser Aldric in third person, marker visible; same in first person.
- VERIFY IN LIVE PLAY: switch flick threshold; strafing around a wolf pack.

### C7. Families in the rig and the view model (P1)

- Files: `game/rig/view_model.gd` (shield, bow, staff poses; per-family wind/mid/end offsets driven by the profile timings); `game/combat/weapon_loadout_controller.gd` (emit the family from 4.2 instead of hands); `living_valley.gd:2381-2435` (`rig_fam` from the family; Gear track owns the function: request); `rig_style_defaults.gd` (six clip sets; Gear track).
- Acceptance:
  - `grep -n 'hands >= 2' game/scenes/valley/living_valley.gd` returns nothing.
  - A headless test equips each of the 12 archetypes and asserts `player_actor.family` is the family in 4.2 and the ViewModel pose set for bow/staff/shield is active when drawing/charging/blocking.
- Captures: first person, each family at rest and mid-swing (12 captures); bow at full draw and shield raised in first person.
- VERIFY IN LIVE PLAY: the bow and staff no longer read as sword swings in either view.

### C8. VFX and audio (P2)

- Files: `game/combat/vfx/weapon_trail_vfx.gd` (grid-stepped quads, cube sparks, caps in 6.3); `living_valley.gd` (`on_combat_hit` on every connect, block material by shield, swing cue timing, enemy windup cue); `game/audio/world_audio_bridge.gd` (single material table; Audio owner: request).
- Acceptance:
  - A headless test of one parry asserts at most 8 spark instances spawned and at most 48 live.
  - A swing that connects with a bandit in leather records bridge events `swing` then `hit` (cue `hit_leather`), with the swing event at least 2 frames earlier.
  - A block with the heater shield records `impact_wood` if the shield's material is timber, `clang_metal` if metal.
  - Draw calls in the combat capture scene (8 actors fighting) stay at or under 350 and frame time 1% low at or above 60 FPS (perf telemetry HUD log).
- Captures: one parry and one heavy hit with trail visible, both views (4 captures), zoomed 2x to show the 1/16 m stepping.
- VERIFY IN LIVE PLAY: the whoosh leads the impact; nothing sounds doubled.

### C9. Telegraph floor (P2, with the AI track)

- Files: `data/combat/feedback.json` (`telegraph_min_ms`); `action_fsm.gd` (clamp NPC windups); `valley_combat_encounters.gd` (AI track: clamp encounter windups, play windup cue).
- Acceptance: a headless scan of every enemy attack definition (valley encounter specs and `data/monsters/archetypes.json`) and every NPC moveset, with all speed modifiers applied at their maximum, asserts the windup that plays is >= 0.40 s.
- VERIFY IN LIVE PLAY: Ser Aldric's and the skirmisher's windups are readable in first person, where the player sees less of the body.

### Gate mapping

| Handoff gate line | Satisfied by |
|---|---|
| Script opens and closes every modal and checks the mouse mode | C2 acceptance, `test_mouse_capture_modals.gd` |
| Captures through Belorgard's narrowest lane and the inn doorway show no camera inside geometry | C1 plus 2.3 captures (lane end to end; Sunken Flagon entrance and guest door 2, both directions, default and max zoom) |
| One parameter table per family, third- and first-person values that differ visibly | Section 4.3 tables, encoded in `data/combat/profiles.json` (C4) |
| Captures of a hit, a block and a parry for each family | C4 captures (36) |
| Projectile within 1 voxel of the crosshair at 10 m and 30 m in both views | C5 acceptance |

---

## 9. Decisions for the local session (live play)

Decided by the camera track on 2026-12-15 (section 0): item 1 is 4.0 m and 52; item 2 none; item 3 Alt plus Mouse 4; item 4 toggle; item 8 actors out of the probe, no fade yet; item 9 1.0. Items 5, 6 and 7 are untouched and still want a hand on the mouse.

1. Default third-person distance 3.8 m and vertical FOV 52: right, or adjust (distance first)?
2. Whether `toggle_view` keeps a gamepad binding once the right-stick click becomes `lock_on` (options: none, hold Back, or hold right-stick click 0.5 s).
3. Dodge on Alt plus Mouse 4, or move dodge to Space tap and jump to Space hold (Souls layout).
4. Lock-on as toggle (default) or hold.
5. The first-person parry windows (67-117 ms) are deliberately tight; check they are reachable against Ser Aldric's 0.55 s windup.
6. Whether first-person light attacks should cost any stamina at all (the table uses 2-8).
7. Whether the bastard longsword sits better in 1H + shield with a two-hand grip than in 2H heavy.
8. Actor fade near the camera (2.4) versus keeping actors in the probe for crowds.
9. Aim-assist default (1.0) for mouse players.
