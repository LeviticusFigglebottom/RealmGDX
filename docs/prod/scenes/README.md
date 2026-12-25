# Lane `scenes`: the hamlet, the Sunken Vault and the inn's captions (branch `claude/prod-scenes`)

The owner's playtest found the hamlet at about 5 FPS and both the hamlet and the vault reading as developer demos:
a debug strip of numbers over the hamlet, "[E] Wayfarer Hearth · Simmer Stew & Tend Steed (2.8m)", a "WALK MODE /
MAIN MENU" box in the vault with "F12 Walk/Fly · Esc Free Cursor", no player body in the vault, and the inn's
gestures written as stage directions ("(Mags: stare)", a floating "Fidgets").

## Round twelve (2026-12-18), where I stopped

- Done:
  - Homeward spread at dusk. `HamletSchedule._homeward_rim` and `opts.homeward_spread`: a resident leaving from the
    green walks out to its rim (118 vox) on their own side, round it in steps of 60 degrees or less, then home.
  - Road waypoints within 70 vox of the green's centre are dropped for every homeward leg.
  - Check `homeward_spread` in `test_hamlet_resident_lod` (20/20). It replans the day with the spread off as the
    negative control. The busiest 4 m cell of the green's middle is crossed by 4 of 50 homeward legs, against 12
    without the spread.
  - Merged integration 6453f306.
  - The p1_ui_detox SETTINGS failure (the test wants 40 prefs; there are 43) is passed to first-look in requests.
- Play-through tool:
  - `scenes_lane_frames.gd playthrough` drives the hero by the move and attack actions for 600 s, with a frame every
    25 s and key stops.
  - First run: walking works; the trap, loot, seals and way-out stops were reached.
  - Between stops the straight-line steering pins him in a corner facing stone. It needs path steering (BFS over the
    vault's floor) before the frames count as a player's walk.
  - Findings and next steps are in `realm_claude/requests/lead_scenes_r12.md`.
- Run 2, with breadth-first route steering (frames `r12_play_01`..`08`):
  - The trap, loot, alcove and seals stops were reached; the way out was not (the stair).
  - The north-west passage is near black (braziers unlit).
  - The lens sits in stone in that passage.
  - The trap hurt line was not yet seen; no fight woke.
  - Details and owners are in `realm_claude/requests/lead_scenes_r12.md`.
- Not done yet:
  - The barrow half (the valley's own dungeon).
  - Routing the camera and waypost findings to their owners.
  - Dusk GPU frames of the spread (`hamlet_hours`; the run was queued and has not landed).

## Round eleven (2026-12-18)

- Merged integration 4881c47a (e0bc45b3; one `--import`, strays cleaned).
- **Trap captions, at the source.** `LockpickTrapStealthSim` built "%s suffers trap impact (-%d HP)"; it now says what
  happened per trap (`TRAP_HURT_LINES`: "A bolt springs from the wall and catches Edda.") with `caption_name()` (the
  first name; a slot label is never shown, "the delver" instead) and `set_display_name()`. The warden's bare
  `register_slot(sid)` (called on every step) put "Delver Slot N" back over the hero's name; now only a given name
  renames, and the sim is told. `CaptionStrip._format_caption_text` brackets sound tags ("[Rain on the roof]") but no
  longer a told sentence (`is_narration`: capital to full stop). Gates `trap_words` + planted `trap_words_planted` in
  `test_vault_hero` (13/13).
- **talk_face H1** passes after the merge (12 frames, 0.071 m): the trace shows the held resident (full tick) braking
  smoothly from 1.20 m/s to still in 17 frames; the 0.237 m slide on 67852e45 was the rig's brake before the people
  lane's rig_actor changes in 4881c47a, not the schedule.
- **Dusk cap per 8 m area** (`GATHER_AREA` 128 vox, `GATHER_AREA_CAP` 8) as well as per 4 m cell (`gather_full`);
  `gather_spread` checks both with a planted area fill: 28 cells, fullest 4, fullest 8 m area 8, 14 at doorsteps.
- **r11_vault_01_bones**: lens on his sword side (`_see_from(..., off_shield)`, the heap must show right of him).
- Still wrong: at 19:24 the green still looks busy because many residents are walking home through it (the caps
  govern where they stand, not the lanes they walk); trap captions not yet seen in a GPU frame (headless proof only).

## Round ten (2026-12-18)

- **Keep-out.** `HamletSchedule.keep_clear(schedule_info, zones, nav)` runs after the stations and the fair are placed
  (`hamlet_demo.gd`, `keep_out_zones()`, `KEEP_OUT_VOX`): forge and wayfarer's hearth 34 vox (2.1 m), market stall
  24, notice board 16, archery butts 28. A home, work or gathering stand inside one moves to the nearest free stand
  outside every zone; the legs ending and starting there gain that step; a seat inside one is given up. 16 stands moved
  at load (the child at the forge among them). Gate `keep_out` + planted `keep_out_planted` (a gathering stand put
  0.4 m from the forge: caught, moved, legs still join) in `test_hamlet_resident_lod`.
- **Dusk spread.** The gathering pool gains a doorstep at every standing house and four stands at the tavern or longhouse
  (`GATHER_HALLS`); no more than `GATHER_CELL_CAP` 4 residents in one 4 m cell (pool, benches, ring fallback,
  keep_clear). Gate `gather_spread`: 26 cells used, fullest 4, 13 at doorsteps or the hall (before: fullest 6 with
  the cap off). Frames: `r10_noon_green`, `r10_noon_far`, `r10_dusk_green`, `r10_dusk_green_2`, `r10_dusk_far`.
- **Vault retakes** (`_see_from` in the frames tool: his own lens, a bearing where no stone lies between lens and
  target and he is not across it): `r10_vault_01_bones`, `r10_vault_03_rising`, `r10_vault_07_reassembled` (1.8 m),
  `r10_vault_09_seals` (the altar 2.4 m off).
- **Combat-feel note:** the 124 pulled-in spots (of 240) in requests/prod-combat-feel.md.
- Still wrong: the dusk green is still busy near the stalls (the cap is per cell, neighbouring cells fill); the heap in
  r10_vault_01 is half behind his shield; trap captions are still bracketed text. `test_talk_face_hamlet` H1 fails
  (0.237 m slide) on 67852e45 as well: not this round's change, people lane's stop.

## Round nine (2026-12-18)

### The vault's cut material (the Lead's split: scenes the material, combat-feel the mount)
- `dungeon.gd` reads the view in force every frame: `use_interior_view(v)` if one was given, else the hero controller's
  `interior` (the view combat-feel's `vault_fight._mount_feel` sets). Its `cut`, `hero` and `foe` drive the vault voxel
  shader's own CanopyFade test (`shaders/canopy_cut.gdshaderinc`, the interior's 0.45-0.75 m radius, nothing at or below
  his feet + 0.15 m). The vault keeps `voxel.gdshader`; its lit parts (flames, lamp glass) move to
  `scenes/dungeon/vault_glow_cut.gdshader` (voxel_glow's look plus the same test). No view, or the view's cut at 0
  (first person, aiming, a hand-held camera): `canopy_cut` stays 0. Shadows are cast whole. `vault_fight.gd` untouched.
- Combat-feel's fd177ba2 (the vault's hooks and indoor lens, skeleton_risen mapped) is merged into this branch.
- **What his own lens does with posts:** `scenes_lane_frames.gd cut_ab` found 364 hall spots where a post stands between
  a lens 3.2 m back and his chest, and tried 240 of them through the controller. In 125 the lens drew into his own view
  (a post or wall close behind him); in the rest it stood clear of the post. So with combat-feel's lens the post never
  stood across him; the cut is shown on a hand-placed lens behind a post (where round eight's lens stood), with a view
  whose cut is forced to 1: `r9_vault_cut_01_post_hides_hero_cut_held_off` (the post fills the middle, only his shield
  rim shows) and `r9_vault_cut_02_post_cut_on` (a hero-shaped column of the post dithered away, the hero whole).
- **View off, before against after:** the same hand-held lens with no view on the controller (`enter_interior(null)`,
  `canopy_cut` 0), three frames in a row: as now, as before (the glow surfaces back on `voxel_glow.gdshader`; the voxel
  shader itself is unchanged), as now again. Pixels differing by more than 8 of 255: before against either "now"
  0.26% and 0.23%; the two "now" frames against each other 8.96% (dust motes, flames and the idle hero move between
  frames). So before and after match within the frame-to-frame noise. (Not committed as frames: they show the same
  picture as `r9_vault_cut_01`.)
- Gates: `test_vault_interior_cut` 8/8 (new: the vault's own shader, cut 0 with no view, the view's cut/hero/foe/radius
  in, the floor kept, 0 again out).

### The vault fight, retaken with skeleton_risen on his own lens
`scenes_lane_frames.gd vault_fight` now uses the hero's own third-person lens (snapped, turned 0.45 rad round him so
he does not stand in front of his foe); `hand_lens` keeps round eight's.
- `r9_vault_01_bones_before_seal`: he stands 2 m off a heap; the heap lies behind the hall's stone pillar and shows
  through the pillar's cut (dithered). The heap reads poorly: the turn put the pillar on the lens side.
- `r9_vault_04_risen`: the mailed skeleton with its axe raised over his shoulder.
- `r9_vault_05_blow_lands`: the blade in a skeleton at his right; a second standing beyond.
- `r9_vault_06_falling_apart`: the bones across the floor at his feet, a third skeleton standing by the pillar.
- `r9_vault_07_reassembled`: weak: the reassembled skeleton is small and far, behind the reliquary.
- `r9_vault_08_last_down`: the last heap at his feet by the font.
- `r9_vault_09_seals_continue`: the altar at 2 of 5 seals (the altar hidden behind him).
- The strip named him "Delver Slot 0" (traps, the alcove); in a player's session it is now the created hero's name
  (`_delver_name`; the hazards and alcove take a name given on a second registration; checked headless: both read
  "Edda Thornwood"). The reliquary's puzzle engine is not changed. Not seen on the GPU after the fix.
  The trap lines are still in brackets ("[... suffers trap impact (-22 HP)]"): not changed.

### The hamlet at noon and dusk (GPU)
`scenes_lane_frames.gd hamlet_hours`: the green from four sides near and far at 12:00 and 19:24, and all 50 residents
checked against the voxels: 0 at either hour with no floor under them or chest or hips in a wall. Frames
`r9_hamlet_noon_green`, `r9_hamlet_noon_far`, `r9_hamlet_dusk_green`, `r9_hamlet_dusk_far`. Nothing floating and no
z-fighting seen. Seen and not fixed: at dusk a child stands in the forge's fire by the green (`r9_hamlet_dusk_green`,
centre right); the whole village gathers on the green at dusk (dense, but its schedule).

### Far residents pose fewer nodes (people's answer)
People built `VoxelRig.set_pose_at(pose, dist_m)` (claude/prod-people 62048ebb, not in integration yet). The LOD pass
now gives each resident its distance (`lod_dist`), and a resident off the full tick past 25 m poses through
`set_pose_at` when the rig has it (trunk and legs only; no gear or edge follow-ups); without it (this branch today)
nothing changes. Not measured: it needs the people branch merged; `physics_probe.gd` is the tool for it.

### Gates, round nine (run by name)
| gate | result |
|---|---|
| test_vault_fight | 18/18 |
| test_vault_interior_cut (new) | 8/8 |
| test_vault_hero | 11/11 |
| ws8 vault hud | 3/3 |
| ws8 dungeon occupants | 11/11 |
| test_hamlet_resident_lod | 16/16 |
| valley_interact_pick | 10/10 |
| inn_interact_pick | 7/7 |
| wave10 dungeon alcove | 38/38 |
| wave8 dungeon hazards | 38/38 |

Skipped: the whole suites; the combat-feel gates (their merged branch is unchanged here).

## Round seven (2026-12-17)

### One interact rule for the whole game
The valley and the Flagon now choose with InteractPick, as the hamlet and the vault do. The order is: in reach, then in view, then the lowest score. Two new parts:
- Priorities are score offsets (`bias_deg`). Combat props in the cone get -30, and the Flagon's strongbox gets InteractPick.PRIORITY_DEG.
- Stickiness keeps the last pick while it stays in reach and in view.

Valley:
- `living_valley.gd` gains `interact_candidates`, `interact_target`, `interact_prompt` and `use_interact_target`, used by `action_context_interact` (commit 4093a9e4).
- The candidates are combat props, caravans, kiosks, the Flagon door, the nearest resident to talk to, the deeds board, the granary and the stall keeper.
- The portal, tavern and smithy fallbacks are kept.

Flagon:
- `inn_evening.gd` gains `interaction_candidates` and `interaction` through InteractPick (commit 87980049).
- The returned dicts are the same as before.

Tests:
- New: `test_valley_interact_pick` 10/10 and `test_inn_interact_pick` 7/7. Each puts a resident in front of a board; the player gets whichever of the two is looked at.
- Valley suites unchanged: grounded_props 54/54, waystone_stones 37/37, prop_collision 35/35, valley_deeds_live 18/18, ws5b 14/14, ws5c 22/22, inn_purse 10/10, orientation_live 16/16, first_ten_minutes 9/9, flagon_door 12/12, ws3_valley_talk_live 11/11, live_play_fixes_a 5/5.
- prop_collision: the test now faces the hero toward the prop before pressing the key.
- Inn suites unchanged: wave8 inn activities 36/36, wave10 inn tales 38/38.
- The shared lines touched are listed for first-look and combat-feel in `requests/`.

### DungeonFight (behaviour-neutral move)
The hero's melee swing moved unchanged out of LivingValley into `game/combat/dungeon_fight.gd` (commit e455f4a4). The scene is the host, through `fight_*` calls.
- What moved: the target pick, both halves of the swing, the strike host, and the per-slot state.
- `last_melee_swing` stays a getter and setter of the same name on the valley.
- `combat_hit`, the profiles, CombatImpactFeel, CombatFeelHooks, MeleeContact and the camera stay combat-feel's.

The gates gave the same results before and after, on the same build:

| Gate | Result |
|---|---|
| blow_order | 9/9 |
| feel_integrated | 49/49 |
| live_rules | 5/5 |
| strike_window (fixed-fps 60) | 5/5 |
| ws8 valley dungeon | 6/6 |
| ws8b barrow | 7/7 |
| ws8 occupants | 11/11 |
| ws8c lurk | 6/6 |

`fight_log enc=goblins policy=all runs=8` gave the same 24 RESULT lines before and after.

### The vault's skeletons
Commit dc4ecc62.

Before the seal, the bones lie in three heaps on open floor near the shaft, chosen with RealmRng and keyed per heap:
- skull uppermost, ribs, and the weapon beside;
- at least 2 m apart;
- off the door-to-altar line, with a clear line to the altar;
- never within 2.6 m of a fire (braziers, hearths and warm room lights).

In its last second a heap shakes. Then dust puffs, and the caption "Bones rattle and stir on the floor" shows once per wake.

The skeletons are lit like the hero's rig: no glow, not unshaded. They read pale under the cool light and dark away from it. The look still comes from the species row, so the creatures lane can swap the figure by id.

The vault mounts DungeonFight with itself as host, so the hero's blade lands through the valley's contact path.

The travel post moved to the stair head by the entrance tunnel, 2.1 m from the spawn.

Tests:
- `test_vault_fight` 17/17: heaps clear of fire and the door line, dust and caption, strike bound, a swing lands (hp 64 -> 49).
- `ws8_vault_hud` 3/3 and ws8 occupants 11/11.

Frames:
- `r7_vault_01_bones_before_seal`: a heap under the cool alcove light.
- `r7_vault_05_blow_lands`: the hero's blade in a skeleton, two more behind.
- `r7_vault_06_falling_apart`: bones across the floor at the hero's feet.
- `r7_vault_07_reassembled`: the one reassembly, with a skeleton standing again past the pillar.
- `r7_vault_08_last_down`: the last heap at the hero's feet.
- `r7_vault_09_seals_continue`: the altar at 2 of 5 seals.
- `r7_vault_post_stair_head`: the post at the stair head.

### Hamlet: the plate and the post from the hearth
- The pause plate reads Halungard from `place_name`, the one source of the name (commit 664adde0). `settlement_name` stays the Chronicle key used by saves and people.
- From the hearth, in first person, the post stands 6.04 m off. A player 1.6 m from the hearth toward the post is 4.45 m from any part of it at eye height, so no arm crosses the view (`r7_hamlet_hearth_fp_post`, commit 04a26f01).

### The hamlet's physics step, split below the tick (under load)
Both runs used `gdrun -m`, headless, measured over 240 physics frames. Other lanes had four Godot processes running throughout, so these numbers were taken under load: the PC was not quiet.

| Hamlet state | p50 ms (run 1) | p50 ms (run 2) |
|---|---|---|
| all on (median of the all-on rows) | 5.0 | 5.0 |
| residents stopped | 1.54 | 1.32 |
| residents past 25 m stopped | 6.20 | 4.16 |
| residents' bodies out of collision | 5.74 | 4.92 |
| all areas off | 6.16 | 5.12 |
| residents' bodies and areas out of the space | - | 14.56 (a load spike: the all-on row after it read 19.17) |
| split:Area3D (11 hurtboxes on each resident) | 3.92 | 4.50 |
| split:MeshInstance3D | 3.87 | 4.63 |
| split:CollisionShape3D | 4.09 | 4.83 |
| split:Node3D | 4.21 | 5.43 |
| valley, all on | 1.78 | - |

What the split found:
- Census under the 50 residents: 550 Area3D (hurtboxes), 600 CollisionShape3D, 827 MeshInstance3D and 1000 Node3D. None of them has a physics callback. Only the 50 Node3D have a process callback, and process callbacks are not in the physics frame.
- So nothing below the tick runs on its own. Turning off one class at a time saves 0.5 ms at most, which is within the noise.
- The residents' own tick, timed, is 1.2 ms.
- The rest of the ~3.5 ms they cost goes into moving them: each pose pushes the body and ~60 child transforms (hurtboxes into the broadphase, meshes into the renderer).

The target, a steady ≤3 ms, is not reached: about 5 ms under load, against 1.3 to 1.5 ms with the residents stopped.

The next step would be to take the far residents' hurtboxes out of the physics space while they are posed. That changes what a long bow shot can hit, so it is asked of combat-feel first. The other option is to pose fewer nodes per resident, which is the people lane's rig.

## Round six, second half (2026-12-17)

### The interact key goes to what the player looks at
`game/core/interact_pick.gd` (InteractPick, one per player slot): in reach, then in view (people within 70 degrees,
fixed things within 100, or anything at the elbow), then the lowest score: degrees from the centre of the view plus
6 per metre. A fixed thing (board, post, stall, hearth) near the centre takes 20 off, so a resident who stops in front
of the notice board no longer takes the key from it; the last choice takes 8 off, so a small turn does not flicker
the prompt. The hamlet's prompt and key both call it. `core/tests/test_interact_pick.gd` 12/12; wave 7 is back at its
old standing place, facing the board, with a resident put between the player and the board (W7H-08b), 31/31.

The valley and the Flagon do not share this code yet. The valley runs a fixed order (combat props in a 3.2 m cone,
carts and kiosks, the Flagon door, then talk by ResidentTalk's nearest-in-cone, then deeds), so a resident never
beats a kiosk but can beat a deed board. The Flagon scores NPCs and doors by facing minus 0.15 per metre, then lets
the strongbox override, with props only when nothing else is in reach; neither has stickiness. Both could call
InteractPick with their own candidate lists; living_valley.gd is shared, so that waits for the lead's word.

### The travel post clear of the hearth
The hamlet's stations keep 4 m from the post (`RealmTravelWaypost3D.hamlet_post_cell`, used by the post and by the
stations' placement). The wayfarer's hearth moved off the green's edge; all four arms read from the green:
`frames/r7_hamlet_waypost_clear_of_hearth.png`.

### The vault's skeletons, first part
`scenes/dungeon/vault_fight.gd` (VaultFight) puts two or three skeletons (RealmRng, vault seed: three) as bones on the
hall floor 3 to 7.5 m from the reliquary altar, through the barrow's own DungeonBestiary with a skeleton-only roster
(`DungeonOccupants.plan` and `DungeonBestiary.setup` take an optional roster; the barrow keeps its own). The first
seal set at the altar wakes them: a second of stirring with `bone_rattle` (DungeonBestiary.STIR_S, the `stirring`
signal), then they stand at full health with their one reassembly kept for later, none within 3 m of a hero. Health,
damage, wind-up and recovery are EncounterTuning's skeleton; the vault writes no numbers of its own.
- It is mounted only by `Dungeon.mount_vault_fight()` (the frame tool and the test) until the hero's swing reaches
  them through DungeonFight; the split of files with combat-feel is proposed in `requests/prod-combat-feel.md`.
- `scenes/dungeon/tests/test_vault_fight.gd` 13/13; barrow suites unchanged (ws8 occupants 11/11, ws8b hooks 10/10,
  ws8b save 11/11, ws8c lurk 6/6, barrow halls 10/10, valley barrow 7/7).
- Frames: `r7_vault_bones_before_seal.png` (the bones are small and dull on the floor beyond the brazier: hard to see),
  `r7_vault_opening_after_seal.png` (two up behind the brazier, a third rising), `r7_vault_skeleton.png`. There is one
  skeleton look: the bestiary draws one mesh per species.

### The hamlet's physics step
`tools/visual_audit/physics_probe.gd` (headless; each state between two all-on runs). The hamlet has 50 resident
character bodies, 561 areas (none monitoring), 573 static bodies, 1188 shapes; the valley 5 bodies and 55 areas.
- Steady physics frame: hamlet about 6 ms, valley about 1.5 ms (spikes of 15 to 70 ms in some runs came and went
  with other lanes' Godot runs on the same PC: the all-on rows around them moved as much).
- Residents stopped: about 2 ms. Residents' bodies out of collision (scripts running), all areas off, animals off (the
  hamlet has none): no change. The cost is the residents' own scripts, not the physics server.
- One tick of every resident, timed: 1.2 ms (2.4 ms on a loaded PC). Two full-sim residents 120 us each; five posed
  every tick within 10 m, 59 us each; the 10 to 24 m band was the largest share; a posed step is anim 24 us + rig
  pose 17 us + schedule 2 us.
- Done: that band now poses at 20 Hz (was 30), and residents past 12 m leave the physics world (collision layer and
  mask 0, back within 12 m with 2 m of hysteresis): pairs 114 to 32, islands 23 to 9. The frame time did not move
  beyond the noise; the rest of the ~4 ms the residents cost when running lies below their tick (their child nodes),
  which the probe does not split yet.

## Round five (2026-12-17)

### Dual-paraboloid lamp shadows, switched on

`rendering/light_pool.gd` now gives every pooled lamp `OmniLight3D.SHADOW_DUAL_PARABOLOID` (two shadow passes a lamp
instead of six). Before pushing, `tools/visual_audit/lamp_shadow_ab.gd` (`place=barrow|flagon|vault`) listed every
omni light and photographed the player's view and the four nearest shadowed lamps from 3 m, cube against dual
paraboloid:

| Place | Omni lights | Shadowed | Pixels that differ, cube vs DP | Seams or light leaks |
|---|---|---|---|---|
| Hollowbone Barrow (from the valley) | 91 | 0 | 0.96% (flames and critters moving) | none possible: no lamp in the barrow casts a shadow, so the switch does not reach it |
| Sunken Flagon | 84 | 4 (pooled) | 0.4% to 1.9% | none seen |
| Sunken Vault | 86 | 4 (pooled) | 0.4% to 1.9% | none seen |

The vault's hall drops from 340 to 283 draw calls (p50) and from 377 to 323 (max). No lamp kept cube shadows.
Frames: `r5_flagon_lamp_cube_left_dp_right.png`, `r5_flagon_hall_cube_left_dp_right.png`,
`r5_vault_torch_cube_left_dp_right.png` (cube on the left, DP on the right). perf was told in `requests/perf.md`.

### Hearthfolk residents in imperial houses: left as it is (the layout would change)

The hamlet's Chronicle site (old_empire, seed 1, settlement 4, "Belorgard") is culture 2 (imperial) on all 23
buildings, so the cottage builder uses the "market" bay (20 voxels); the residents are hearthfolk. Stamping the same
site with the hearthfolk culture keeps every slot, lot, facing and pad height, but 17 of the 23 buildings change:
the "lowland" bay is 16, so footprints shrink (farmstead 2: 108x78 to 96x69 voxels) and shift inside their lots,
the lean-tos on slots 6 and 8 disappear and roof forms change. The ruling was to leave it if the layout moves, so
nothing was changed; the question is with world in `requests/world.md`.

### The waypost counts leagues from where it stands

The waypost arms carried fixed valley distances, so in the hamlet the Flagon's arm read "2 Leagues" while the
hamlet-to-inn leg is 4. `ui/realm_travel_waypost_3d.gd` now reads `RealmTravelSignpost.ROUTE_LEG_SPECS` for the
post's own place, and the HERE arm shows no distance. Checked by building the post for each place and reading its
labels: hamlet: valley 3, Flagon 4, vault 7; inn: valley 2, hamlet 4, vault 6; vault: valley 5, hamlet 7, Flagon 6;
valley: unchanged (3, 2, 5). Not yet seen in a game frame.

**Names (Lead ruling, later the same day): the valley's town is Belorgard; the hamlet is Halungard.** The name
follows the Chronicle's own pattern for imperial settlements (Bel-or-gard, Brame-gard, Ale-gard: a stem from its
list, Hal- as in Halorford, -un- as in Fenunmere, -gard) and is used nowhere else in the repository or by the 40
settlements of old_empire seed 1. It is one field, `RealmTravelSignpost.HAMLET_PLACE_NAME` (with `HAMLET_TITLE`,
"Halungard Hamlet"), read by the travel post, the waypost's hamlet arm, the hamlet's place label, HUD, pause title,
its walk quest, its stations and notices, its fair, its people's talk, the codex's hamlet entries, the realm tools'
quick button and `HOW_TO_PLAY.txt`. Ids and keys keep the Chronicle site's name: `hamlet_demo.settlement_name` is
still "Belorgard", so the world id (`hamlet_belorgard_1`, where its saves live), the people key ("belorgard") and
the ledger's settlement 1002 do not move. A stations state saved before the change imports cleanly and the live
name stays (`scenes/hamlet/tests/test_hamlet_place_name.gd`, 13/13). The valley's travel line now says "Belorgard
Crossroads" (was "Draidor Crossroads"); the pause menu's "Draidor" is first-look's. Frame:
`r5_hamlet_waypost_halungard.png` (the post in the hamlet: "HALUNGARD HAMLET [HERE]", "THE SUNKEN FLAGON, 4 Leagues",
label "HALUNGARD").

### Shot 08 and the hamlet's slow headings

Shot 08's camera now stands 5 m from the Flagon's door, not 8: from 8 m the lens stood against a bunting pole, and a
step to the side puts it under a stall's awning. Frame: `r5_shot08_flagon_clear_of_pole.png`.

The hamlet's slow headings (225 and 315 in the perf probe, up to 44 ms) are not something drawn there.
`scenes_lane_frames.gd -- direct headings` repeats the probe's poses with a free camera, twice, on a quieter PC:
GPU time is 4 to 9 ms at every heading (the overhead pass is the most), the renderer's CPU time about 1 ms, draw
calls 89 to 285; frame p99 16 to 28 ms. The slow frames follow the physics step (5 to 15 ms each; a frame that
runs two steps is the 20 to 35 ms frame), and the worst were at 180 and 225 in both runs, the same moment after
load each time, so time and heading are not yet separated. Stopping each child of the scene in turn for 90 frames
(the HUDs, stations, fair, talk, atmosphere, every resident) moves frame time by under 1 ms each: no one script is
the cost. Next: the physics step itself (what is awake in it as the residents' day moves on).

### Phase A audit rehearsal

`docs/visual-audit/OVERHAUL_REPORT.md` is started, with the rehearsal's verdicts on 34ba8c93: shots 01-05 and
07-10 pass, 06 (bow), 11 (combat spacing, sparks), 12 (frame rate) and 13 (first-person dagger and axe) fail;
gates: rig_scale, road_vignettes and ui_layout pass, gear_clearance, ground_confetti and perf_budget fail. Requests
went to weapons, prod-combat-anim, prod-combat-feel, world, perf and prod-ui. `tests/overhaul_checks/perf_probe.gd`
now applies the preset it names and records the window's size (it reported 1600x900 and measured the last preset).

## Round four (2026-12-17)

### The rows of residents by the barns
**Cause.** The cause was the shared work spot. It was not the far residents' kinematic schedule. In
`HamletSchedule._pick_work_target`, every working adult or youth went first to "the nearest active barn". The
stalls and craft yards were only reached when no barn had a stand, so a baker or a healer went to a barn too. In
the shipped hamlet that sent 40 of 50 residents to three barns: 15 to barn 3, 18 to barn 7 and 7 to barn 22. They
stood on the barns' stand grids 13 voxels apart, which is the rows in `r3_hamlet_atmosphere_rig_0830_talk.png`.

**Fix** (`world/hamlet/hamlet_schedule.gd`). Each trade has an order of work sites (`WORK_ORDER`):
- farmers and herders: barn, farmstead, any yard;
- bakers, merchants, weavers and other sellers: the market stalls;
- artisans and smiths: the craft yards;
- healers: the yards.

No site takes more than `WORK_SITE_CAP` = 4 people. Each resident still faces the building or stall they work at.
Same hamlet, after the fix (a census of the work labels):
- barns 3, 7 and 22: 4 each;
- stalls 0 and 1: 4 each;
- farmsteads 2, 4, 6 and 21: 4 each; farmstead 10: 2; farmstead 16: 1;
- the shrine, the play spots and the guards' patrols as before.

### The same clothes
Every household resolved the site's numeric culture through `HamletPlanAdapter.CULTURE_ORDER`, which made them
`imperial`. The imperial "common" dress is plain linen or undyed tunics, usually without an overgarment. Yet the
scene itself, the session (`settlement_culture`) and the talk system all treat this hamlet as hearthfolk. The
valley's residents are hearthfolk too (`ai/valley_residents.gd`).

`HamletResidents.populate` now takes `opts.culture`, and the hamlet passes its own culture. A household without
its own authored culture string is then of the scene's people, and dresses from the same culture data as the
valley (`data/cultures/hearthfolk.json` tiers and role dress). The bodies, the body builder and the assembler are
not touched.

After the fix the census counts 26 tunic and overgarment pairs over 50 residents, the commonest on 6:
- tunics: wool, mustard, linen, plum, madder, canvas and black;
- overgarments: coats, aprons, canvas and linen.

**For the world lane:** the buildings still take their style from `CULTURE_ORDER[site.culture]` (imperial), so
hearthfolk people now live in imperial-styled houses. Should the site's numeric culture and the scene's culture
agree at the source?

### Lamp shadows: cube against dual paraboloid (prod-people has not answered on gear shadows)
`scenes_lane_frames.gd dp_ab` runs in the vault's hall by the altar. It measures the four shadowed lamps first as
the light pool makes them (cube shadows, six passes each), then switched to dual paraboloid (two passes each).
Each look gets the same still frame and the same 12 s turn. The run used `gdrun.sh -m` at 1920x1080 on High:

| lamps | draw calls p50 / max | avg FPS | 1% low |
|---|---|---|---|
| cube (as shipped) | 340 / 377 | 109.6 | 66.6 |
| dual paraboloid | 283 / 323 | 93.6 | 33.9 |

- **Draw calls:** dual paraboloid takes 57 off the median and 54 off the peak. That brings the hall's peak under
  the 350 budget.
- **Frame rate:** the FPS columns are not a result. Other lanes' gates were running on the machine, and the
  vault's first turn in the same run measured a 1% low of 38.8 with nothing changed.
- **The look:** `r4_vault_lamps_cube_shadows.png` and `r4_vault_lamps_dual_paraboloid_shadows.png` are close to
  indistinguishable. The shadows under the statue and the pillar keep their shape, and neither picture shows a
  seam.
- **Next step:** if the perf lane agrees, the switch is one line in `rendering/light_pool.gd` (their file):
  `omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID` for the pooled omnis. The request is filed with them.

### One dungeon fight for the barrow and the vault
The design is in `DUNGEON_FIGHT.md`, and the questions are with combat-feel in `requests/prod-scenes.md`. No code
has moved: their round five edits the same functions.

### Gates, round four (run by name through `gdrun.sh`)
- **`test_hamlet_resident_lod`: 12 passed, 0 failed.** It has three new checks:
  - `work_spread`: 11 sites in use, the busiest at 4.
  - `dress_people`: 47 of 47 household residents are hearthfolk.
  - `dress_varied`: 23 pairs, the commonest on 6.
  - The census taken before the fix (18 at barn 7, imperial dress) would fail `work_spread` and `dress_people`.
    I did not run the test itself on the old code.
- **`test_ws3_hamlet_talk_live`: 5 of 5.**
  - It failed once on H3 after the fix. Residents now work by the market stalls, so the test's second try stood
    nearer the notice board. The nearer thing wins, so the key opened the board's card, and the test never closed
    it.
  - The test now closes a station's card after a try the station took, and goes on to the next resident.
- **The rest:**
  - `test_hamlet_integration`: 61 of 61.
  - `test_ws9_census_hamlet`: 16 of 16 (in play 203 of 226, worst heading 273 of 322).
  - `test_vault_hero`: 11 of 11.
  - `input_lint --strict-raw`: no raw keys in `game/`. Its 4 hits are in `spikes/hamlet`, which was there before.
  - `raw_rng_lint`: 0.

## Round three (2026-12-17)

### The beige haze (fixed at the source)

The lane's round-two hamlet frames were buried in a dense beige haze; the lead's capture had a blue sky. Dumped in
every live viewport (`scenes_lane_frames.gd env_dump`, `direct`, `no_preset`; same hour, 1920x1080):

| capture | the hamlet's environment in force |
|---|---|
| through the title, then GraphicsQuality High (what the frames tool did, and what the settings window does when a player picks a quality in play) | the hamlet's own blue environment (fog 0.0018, sky 4780cc) with **volumetric fog on at Godot's default density 0.05, white albedo**: the haze (`r3_hamlet_haze_before_preset_vfog`) |
| through the title, no preset | the same environment, volumetric fog off: blue |
| the hamlet scene on its own (`direct`) | identical: blue (`r3_hamlet_direct_no_title`) |

No other environment, camera environment, compositor, camera attributes or FogVolume was in force in the game's
viewport; the title's and the hero preview's WorldEnvironments live in their own worlds. The cause was
`polish/graphics_quality.gd`: High and Ultra set `volumetric_fog_enabled = true` on every WorldEnvironment, also in
scenes tuned only for exponential fog (the hamlet; the vault and the inn author their own volume), which turns on Godot's default volume.
Now a preset never invents volumetric fog: the scene's own setting, seen the first time a preset touches its
environment, is the ceiling (Low and Medium still turn it off). The valley's AtmosphereRig and
`rendering/atmosphere.gd` author theirs and keep it. Gate: `test_overhaul_p2_perf_and_viewmodel` 166 / 166 (the
synthetic scene with no authored volume stays off on every preset; one with an authored volume is on for High
and Ultra, off for Low and Medium).

The title backdrop is **not** drawing under play: Godot's `SubViewportContainer` sets its SubViewport to
UPDATE_DISABLED whenever the container is hidden (a probe: shown 4, menu hidden 0, shown again 4, its CanvasLayer
hidden 0), and every dump in play read update 0. The draw counts my round-two probe printed were the viewport's
last frame. What it would cost if it did draw (forced ALWAYS, same turn, same run): frame p50 7.84 -> 9.26 ms,
draw calls p50 172 -> 242, max 290 -> 350. Nothing to fix there.

### Presets in the other scenes

- Title: the game boots the menu with the preset on the current scene (the launcher), which held the title
  backdrop's WorldEnvironment, so before the fix the title had the same white volume over its green. Dumped after
  the menu's own High call (`title_dump`): volumetric fog off, the warm exponential fog only (`r3_title_after_high_preset`).
- Vault and inn: `dungeon_scene_config.gd` authors its own volume (density 0.008, blue-grey albedo), so the preset
  keeps it on High exactly as before.
- Valley: the AtmosphereRig sets the volume itself on every relight (0.25 s), so the preset never decided it there.
  The hamlet now has the same rig (below).

### The hamlet under the valley's sky

`hamlet_demo.gd` mounts the valley's AtmosphereRig (procedural sky, sun by the hour and season, exponential and
volumetric fog by the weather, fill light, the day clock) fed by a WeatherClimateSim on the hamlet's seed and
biome. Its clock starts at 08:30, as a journey's does, and runs at the game's day length. The static sky
(`HamletWorld.build_environment`) is only used by its tests now. Frames: `r3_hamlet_atmosphere_rig_0830_*` (the
low morning sun, long shadows across the green). Same run, `gdrun.sh -m`, 1920x1080 High:

| sky | avg FPS | 1% low | p50 / p99 ms | draw calls p50 / max |
|---|---|---|---|---|
| AtmosphereRig | 147.2 | 68.8 | 6.11 / 14.54 | 146 / 329 |
| old static sky | 146.1 | 70.1 | 6.42 / 14.27 | 176 / 287 |

The residents' day phases (`_day_t`) still run on the hamlet's own schedule; the sky does not drive them.

### Third-person lens through drawn voxels (combat-feel's camera)

`stall_probe` puts the hero beside each market stall at 16 headings in third person and tests the lens against the
voxel volume. 2 of 32 positions put the lens in a tree canopy beside stall 0 (`r3_tp_lens_in_canopy_by_stall0`;
the positions are in `requests/prod-scenes.md`). The spring arm probes collision layer 1 only, which canopies
(and the round-two awning) do not have.

## What a player notices

| was | now |
|---|---|
| Hamlet at 4.6 FPS (lead capture, integration 3dd7b6eb), 14.5 FPS with the same build's residents all on the full tick | 155 FPS average, 76 FPS 1% low, 1920x1080 High, first person turning a full circle where the journey arrives |
| Hamlet debug strip (Pop, Lots, Silver, Blade %, ...), "T Time · F5 Fire · H Hints" | The player HUD: health and stamina (`hud_iron`), crosshair, one key-cap prompt, the place plate "Belorgard", F1 help. Debug keys and the strip only with `--dev-shortcuts` |
| "[E] Wayfarer Hearth · Simmer Stew & Tend Steed (2.8m)", "Talk to House 16 Spouse" | "Warm yourself at the wayfarer's hearth", "Read the notice board", "Shoot at the fair butts", "Talk to Pru Churchcroft" (the resident's name) |
| A resident 2.6 m behind the town crier took the interact key | The nearer thing wins the key and the prompt (station, event or person) |
| Hamlet pause titled with sim phases ("Morning Commute") and time/history buttons | "Paused — Belorgard", "Midday"; Resume / Main Menu / Quit to Desktop; the time and history buttons only in dev |
| Vault: no body, a walker camera, the "WALK MODE / MAIN MENU" box, scale mannequins on the floor | The player's own created hero (body from the creator, the creator's weapon in hand and in the view model, first or third person with V), the vault's HUD (vitals, prompt, "The Sunken Vault / Beneath the drowned stair"), the gilt pause arch "At rest in The Sunken Vault", F1 help. No mannequins in play |
| Vault prompts ("[E] Approach") | "Study the reliquary altar · 0 of 5 seals set" and the like, from where the hero stands |
| Inn: "(Mags: stare)", "Wendel: (Whittles curled pine shavings...)", a floating "Fidgets" | "Marta watches you.", "Brannoc fidgets." in the room log; spoken barks float without their *stage directions* ("Truly, truly, a fine night for it.") |

## Changes

- **Hamlet residents, tiered** (`world/hamlet/hamlet_npc_actor.gd`, `world/hamlet/hamlet_shadow_casters.gd`).
  The cost was 50 residents each running the RigActor's full physics tick (`move_and_slide`, hurtboxes, pose). Now
  the LOD pass (every 0.25 s, nearest first) puts at most 2 residents within 7 m on the full tick (and any resident
  held for talk); the rest move kinematically along their schedule paths (eased, ground-snapped) and are posed
  every tick to 10 m, 30 Hz to 24 m, 15 Hz to 40 m and 5 Hz beyond, with staggered phases so the far poses do not
  land on one tick.
- **Scene player HUD** (`ui/hud/scene_player_hud.gd`, new) for scenes without the valley HUD, placed in
  `HudLayout` regions; steps aside under pause. **Scene pause** (`ui/hud/scene_pause_menu.gd`, new): the valley's
  gilt arch with a host adapter. `ui/hud/controls_help.gd`: `&"hamlet"` and `&"vault"` rows (additive).
- **Hamlet** (`scenes/hamlet/hamlet_demo.gd`, `hamlet_pause_menu.gd`): prompts in player words, names, nearer
  wins, dev keys behind `--dev-shortcuts`, pause words.
- **Vault** (`scenes/dungeon/dungeon.gd`): in a player's session (`_player_session()`: the launcher, not a capture
  or test) the vault mounts the slot's hero (`_mount_hero`): `CreatorJourney.slot_desc_or` for the body,
  `PlayerController` with cameras and the slot's prefs and bindings, `WeaponLoadoutController` +
  `CreatorJourney.apply_loadout` and the valley's equip path for the weapon, and the creator lane's
  `HeroVoice.mount` when `people/creator/hero_voice.gd` is present (soft-loaded: it is on the creator branch).
  The old walker keeps no collision and rides the hero's feet, so every prompt, door and step trap measures from
  the hero. `player_session_override` lets tests ask for a player's session. Lane fields carry a `vault_` prefix
  (the inn extends `dungeon.gd`). The launcher skips its dungeon overlay when the world has `has_player_hud()`.
- **Vault draw calls** without changing the look: glowing parts cast no shadow (`dungeon_glow_shadows.gd`, after
  the prop bakes in the alcove, hazards and reliquary), no scale mannequins in play, rats/bugs/spiders cast no
  shadow.
- **Inn captions** (`scenes/inn/inn_captions.gd`, new, and the caption code in `inn_bubble.gd`, `inn_evening.gd`,
  `inn_hud.gd`): tells and gestures as prose sentences; a gesture goes to the room log, not to a speaker's pill.
- **Capture tool** `tools/visual_audit/scenes_lane_frames.gd` (`docs/SAVES.md`: none:tooling): travels through the
  launcher, shoots the frames below and measures uncapped (vsync off) with per-frame physics wall time;
  `lod_off` puts every resident back on the full tick (the hamlet before this lane, same build).

## Numbers (`bash ../tools/gdrun.sh -m`, 1920x1080, High, AMD RX 9070 XT, uncapped, first person turning a full circle)

| scene | run | avg FPS | 1% low | frame p50 / p99 ms | physics wall p50 / p99 ms | draw calls p50 / max |
|---|---|---|---|---|---|---|
| hamlet | lead capture, integration 3dd7b6eb | 4.6 | 2.8 | 212 / - | - | 268 / 274 |
| hamlet | this branch, `lod_off` (every resident full tick) | 14.5 | 4.5 | 45.6 / 220 | 43.1 / 217 | 161 / 287 |
| hamlet | this branch | **154.7** | **75.8** | 5.88 / 13.19 | 2.79 / 7.26 | 174 / 290 |
| vault, entrance | this branch, hero | 103.5 | 48.1 | 8.9 / 20.8 | 1.3 / 4.1 | 141 / 354 |
| vault, hall by the altar | this branch, hero | 93.1 | 44.2 | 9.8 / 22.6 | 1.8 / 4.9 | 337 / 379 |

The hamlet rows were run with nothing else of mine on the PC. The vault rows ran beside my own headless gates
(an earlier hamlet run in the same conditions read 46.6 1% low where the quiet one read 75.8), so they are low.
Hamlet: physics is 2.8 ms a tick, well under 8 ms. Gate `test_hamlet_resident_lod` (headless, not timing-based):
1 of 50 residents on the full tick (cap 2), every resident's tick costs 11.2 player ticks (max 16) against 66.8
with all on the full tick; walkers move and far walkers are re-posed; a resident held for talk 49 m away runs the
full tick and goes back after.

Vault census (`test_ws9_census_dungeon`, headless estimate): start view 272 before, 265 now (budget 299); in
play 238. In the window the hall by the altar still peaks at 379 (p50 337): see "Not done".

## Gates (all run by name through `gdrun.sh`, this branch)

| gate | result |
|---|---|
| test_hamlet_resident_lod (new, core CI list) | 9 / 9 |
| test_vault_hero (new, core CI list) | 11 / 11: hero in the vault, built from the slot's creator (not the fallback), on the floor, the creator's first weapon (a bow discipline) in hand, controller on slot 0, the proxy follows, the capsule off, the HUD, no mannequins, the interact key opens the altar from 1.34 m |
| test_inn_captions_prose (new) | 12 / 12 |
| test_ws3_hamlet_talk_live, test_talk_face_hamlet, test_wave7_hamlet_stations | pass |
| test_wave9_hamlet_events | 36 / 36 |
| test_ws9_census_hamlet, test_ws9_census_dungeon (16 / 16), test_ws9_census_inn | pass |
| test_hud_layout | pass |
| test_ws8_vault_hud, wave7 reliquary, wave8 hazards, wave10 alcove, test_dungeon_polish_integrated | pass |
| test_wave8_inn_activities | pass |
| test_input_and_prefs_wiring, test_playable_world_wiring, test_playable_slice_release | pass |
| input_lint --strict-raw, raw_rng_lint, mouse_capture_lint, shortcut_clash_lint | 0 findings |

## Frames (`docs/prod/scenes/frames/`, 256 colours, the real game through the launcher, 1920x1080)

| frame | shows |
|---|---|
| before_hamlet_1920x1080 | lead capture: the debug strip, "[E] Wayfarer Hearth · Simmer Stew & Tend Steed (2.8m)", floating station labels |
| before_dungeon_1920x1080 | lead capture: "WALK MODE / MAIN MENU" box, developer key list, no body |
| before_inn_1920x1080 | lead capture: "(Pip: sing)", "(Mags: stare)", "Wendel: (Whittles...)", a floating "Fidgets" |
| r4_hamlet_barn7_four_at_work | round four: barn 7 at 08:30 from 7 m. A guard in blue with a shield, a resident in a green coat and hat, and two inside the doorway. The 18 who stood in rows here (r3_hamlet_atmosphere_rig_0830_talk) are now spread over 11 sites |
| r4_hamlet_market_varied_dress | round four: the arrival by the market hearth. Residents in mustard, green, plum and blue, with aprons and coats, instead of rows of pale linen |
| r4_vault_lamps_cube_shadows / r4_vault_lamps_dual_paraboloid_shadows | round four: the vault hall by the altar, the same frame with cube and with dual-paraboloid lamp shadows. Near identical; dual paraboloid cuts 57 draw calls off the median |
| after_hamlet_01_talk_prompt | first person at the hearth: "E Talk to Pru Churchcroft", vitals, place plate |
| after_hamlet_02_station_prompt | "E Read the notice board" |
| after_hamlet_03_help | F1 help: Move, Sprint, Jump, Crouch, First or third person, Talk/use, Journal/satchel/map, Pause |
| after_hamlet_04_third_person | the hero from behind in the square, "E Warm yourself at the wayfarer's hearth" |
| after_hamlet_05_pause | "Paused — Belorgard", "Midday", settings, Resume / Main Menu / Quit to Desktop |
| after_vault_01_hero_first_person | the hero's sword and shield in first person down the entrance corridor, "The Sunken Vault" |
| after_vault_02_hero_third_person_altar | the created hero with sword and shield by the altar, "E Study the reliquary altar · 0 of 5 seals set" |
| after_vault_03_help | F1 help in the vault |
| after_vault_04_pause | the gilt arch: "At rest in The Sunken Vault", Resume, Journal & Map, Settings, Return to Title, Quit |
| after_inn_01_captions_prose | "Marta watches you." and "Brannoc fidgets." in the room log; "Truly, truly, a fine night for it." floating and in Odile's pill (the hum left out) |

## Not done / not verified

- Vault draw calls: the hall by the altar peaks at 379 in the window (p50 337), over the 350 budget. About 19 are
  the hero's own body casting into the shadowed lamps' cube faces (also in first person). Findings for perf in
  `requests/prod-scenes.md`. The inn (376) is the perf lane's; not changed here beyond the captions.
- Vault 1% lows (44-48) were measured beside my own gates; not re-measured quiet.
- The hero's voice in the vault is wired but not heard: `hero_voice.gd` is not on this branch. The vault has no
  fight (the hero carries the weapon; strikes are not answered by anything in the vault).
- The hamlet's third-person camera can sit inside a market-stall roof next to a stall (seen in a capture); the
  PlayerController camera does not test props. Not changed (camera lane's file).
- The hamlet pause still uses its own panel class (`HamletPauseMenu`), restyled; moving it to `ScenePauseMenu` is
  a UI-lane follow-up.
