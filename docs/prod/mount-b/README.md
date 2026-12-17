# mount-b: Harrow's Stable made solid, Bramble made alive

Lane `claude/prod-mount-b`, starting from integration `3dd7b6eb`. It follows on from prod-mount
(`docs/slice/prod-mount/README.md`) and closes the gaps listed there for collision, audio, dust, the night trade and
Maud's talk.

## What changed

### 1. The stable is solid
- **The stable** gets collision from its own voxels. `ValleyMounts.stable_boxes()` takes every voxel 3 to 30 voxels
  above the floor and groups them into 6x6-voxel columns. Each column becomes one box from the ground up, giving 72
  boxes in one `StaticBody3D` on the world layer (1), as polish-r4's grounded props do.
  - Solid: the walls, front posts, partition, mangers and racks, trough, rail, bale and pitchfork.
  - Open: the floor, straw and loose hay (lower than 3 voxels) and the roof (too high to reach).
  - The stalls, the yard between the stall fronts and the rail, and the way in round the rail's east end stay
    walkable.
- **Bramble is solid when she stands.** `HorseBody` has a `StaticBody3D` with two boxes: her barrel and legs, and her
  neck and head.
  - It is on the actor layer only, so the player and residents walk into her, but the camera's world probe and her own
    wall ray do not see her.
  - She is solid only while she stands still with nobody in the saddle (idle or stabled). Ridden, walking or called,
    she is not.
  - She becomes solid only after a 0.25 s overlap check finds nobody inside her boxes. She never closes round a
    player (no trap), and as a static body she never pushes anyone (no shove).
- **Saddled, she is tied at a hitching ring** on the road side of the rail, nose over it. She used to be put 2.2 m to
  the side, inside the stable's right wall and the bale.
  - The right-hand ring comes first, then the left, then a little further out from each: the first spot where her
    body is clear of world collision.
  - With seed 1, valley dressing sits by the right ring, so she ties at the left one.
- **Interact picks the nearest target.** The key takes the nearest of: a horse you can mount, the rail's card, and
  Maud. Maud only wins when she is clearly closer than the rail (by 0.5 m), because the rail is where business is done.

### 2. Bramble sounds and feels alive
- **20 procedural cues**, made by `tools/audio_synth` (new hoof, breath, snort and neigh recipes):
  - `hoof_turf`, `hoof_dirt`, `hoof_stone`, `hoof_wood`, `hoof_water` (×3 each)
  - `horse_breath` (×2), `horse_snort`
  - `horse_neigh_1` (the long call), `horse_neigh_2` (a short greeting)
  - The manifest is `game/audio/mount_sounds.json`, a sibling of `sounds.json`. This leaves the pinned 146-cue
    catalog, and the ~20 tests pinned to it, unchanged.
  - SoundBank plays the new cues from disk by name. `audio_audit` now validates sibling manifests.
- **Hoofbeats on each gait's beats.** `HorseBody.footfall(beat, gait)` fires when the stride phase (the same phase
  that swaps the `_a`/`_b` frames) crosses a beat.
  - Beats per stride: walk 4 even beats; trot 2 diagonal pairs, one on each frame; canter 3 beats close together, then
    suspension; gallop a 4-beat roll, then suspension.
  - Beat 0 falls on the swap to the `_a` frame. The signal fires after the swap, so each hoof lands in the frame
    being drawn.
- **`HorseVoice`** is a child of each HorseBody. It plays through `WorldAudioBridge.on_mount_sound`, which records
  each event as category `mount`.
  - **Hoof cue by the ground under that hoof**, from LivingValley's own surface lookup (the one the player's footsteps
    use): grass/leaf → turf (dirt on a road bed); stone → stone; wood → wood; seep or water depth → water; anything
    else → dirt.
  - **Hoof loudness by gait**, with soft turf a little quieter.
  - **Breath:** a hard exhale on the first beat of each gallop stride and a softer one at the canter. A blown horse
    (stamina under 20) blows hard while she walks it off.
  - **Neighs:** the long neigh when whistled for. It is played where she is and carries 90 m (hooves carry 30 m). A
    short greeting neigh plays on the first mount of a session.
  - **Snort:** now and then while she stands within 14 m of her rider, timed by RealmRng.
- **Dust (`HoofDust`)** is one pooled MultiMesh of voxel cubes (96 at most, one draw call, no shadow), modelled on
  CombatFeedbackVfx but separate from its 64-cube pool.
  - Each puff is a few lit earth-coloured cubes thrown low and back. Drag slows them, they settle, and they step down
    a voxel as they thin. Each lasts about a second.
  - Dust only at the canter and gallop, on beats 0 and 2.
  - No dust in rain, storm, snow or blizzard, at precipitation of 1500 bps or more, on mud, seep or water, or on a
    wooden deck.

### 3. Maud trades only while she is awake
- At night (21:00–05:30, asleep in the loft) the card still opens at the rail.
  - Buy and earn are listed but disabled, with the hint "Maud is asleep in the loft. She opens at half past five."
  - `choose("buy"|"earn")` is refused with `closed`.
  - The card's text is her voice from the loft: *"We're shut, whoever you are. Bramble's asleep, and so was I. Come
    back at first light; I open at half past five."*
- Saddling and stabling a horse you own still work at night ("You lead her out yourself; Maud sleeps on").

### 4. Maud talks through the valley talk (WS3)
- The interact key beside her, or "Talk with Maud" on the day card, opens `ValleyTalk`.
  - On first talk she joins Belorgard's people (`maud_harrow`, "Maud Harrow", a herder by role, who whistles).
  - She greets according to what her schedule has her doing (mucking out, minding the yard, watering, bedding down).
- **Her menu is her own:** Bramble, the south road, her family, how a stranger earns Bramble, what she has heard, and
  trade. Then "what do folk say of me" / "why" when they apply, and farewell. The town's generic charm / bribe /
  threaten are not offered to her.
- **Asking a topic again** gives her next line on it (three lines each, in `data/ai/mounts.json`
  `stablemaster.talk`).
- **"Heard anything"** adds the town's own rumours from DialogueService.
- **"How might a stranger earn her"** takes the orientation offer the way the card's "earn" does. If the crag is
  cleared, she hands Bramble over ("Then she's yours…"); otherwise she says what she wants done; once you own Bramble,
  she says so.
- **Trade** closes the talk and opens the card, so the card stays reachable both ways.
- She stops walking and faces the player while the panel is open.
- Her day route now goes through the gaps between the stall-front posts, along the yard line, and round walls
  (before, she walked straight through the partition). Her watering spot is at the west end of the yard, by the
  trough. She beds down Bramble's stall from beside her (`GROOM_AT`). Before, she stood on the horse's own spot,
  inside her.

### Decisions (one line each)
- The new cues go in a sibling manifest, not sounds.json, so the 146-cue pins in about 20 tests stay true.
- The horse is on ACTOR_LAYER, not layer 1, so the third-person camera and her own wall ray ignore her.
- Her solid body turns on only after an overlap check, and only while she stands. A static body cannot shove anyone.
- The stable's collision comes from the voxels in a 3–30 voxel height band, in 6-voxel columns, filled down to the
  ground. The rail therefore blocks like a fence, and the way into the yard is round the rail's east end.
- The tie spot is the first clear one of five, because valley dressing can sit by a ring.
- Dust gets its own pool, not CombatFeedbackVfx's: the combat lane owns that file and its 64-cube budget.
- Hoof cues play by exact variant name (`hoof_dirt_2`), which avoids the bank's per-cue 0.14 s throttle that would
  swallow a gallop's beats.
- Night: no trade, but your own horse can still be saddled or stabled. Locking a player's horse in overnight would be
  a trap.
- Maud's talk gets a trimmed menu: her topics plus deeds/why/farewell, without charm/bribe/threaten. She is a
  tradeswoman at her own door.
- Maud wins the interact key only when she is 0.5 m nearer than the rail, so OQ10 (the player standing at the rail)
  still opens the card.

## Shared-file edits (for the merge)
- `game/mounts/horse_body.gd`: the `footfall` signal, `BEATS`, `_beats()` called at the end of `_apply_frame` (after
  the frame swap), `stride_phase()`, and the solid body (`_update_solid` at the end of `tick`; `place` resets it).
  I did not touch `rider_pose()`. These are the combat-anim lane's lines.
- `game/scenes/valley/valley_mounts.gd`, function-scoped:
  - changed: `_place_stable` (body and trough marker), `saddle_horse` (tie spots), `try_interact` / `prompt_for`
    (now through `interact_target`), `card_choices`, `_present_card` (refreshes `master_entry`), `choose` (night),
    `_on_card_choice` (talk), `_tick_master` (route, hold while talking), `_ensure_bodies` (a HorseVoice per body),
    `_build`/teardown;
  - new: `stable_boxes`, `master_route`, `talk_to_master`, `master_answer`, and the HorseVoice context (`ground_kind`,
    `ground_wet`, `play_mount`, `dust`).
  - I did not touch the mount, dismount or call moments.
- `game/scenes/valley/valley_talk.gd`: `maud_person()`, and Maud branches at the top of `_decorate` and
  `_scene_choice`.
- `game/audio/world_audio_bridge.gd`: one new function, `on_mount_sound`.
- `data/ai/mounts.json`: the trough schedule slot is at `trough`; a new `asleep` line, `shut_hint`, the `talk` block,
  and the `talk_maud` prompt.
- `tools/audio_audit/audio_audit.py` (+ its test): sibling `*_sounds.json` manifests.
- `tools/audio_synth/generate_sfx_pack.py`: horse recipes.

## Gates (this branch, headless via gdrun)
| gate | result |
|---|---|
| test_horse_ride | 39/39 (was 27; +BEATS 4: walk 45 beats over 11.33 strides, trot 33/16.25, canter 60/20.00, gallop 88/21.82, each on its beat in its frame; +SOLID 8) |
| test_valley_mounts | 97/97 (was 58; +SOLID 15, SOUND 9, NIGHT 7, MAUD 8) |
| test_orientation_line | PASS, 25 checks |
| test_orientation_live | 16/16 (OQ10 the card's earn, OQ11 saddle and mount at the ring) |
| test_ws3_valley_talk_live | PASS, 11 checks |
| test_grounded_props | 54/54 |
| test_audio_bank / test_audio_pack_146 / test_world_audio_bridge | 120/120, 31/31, 83/83 |
| pytest tools/audio_audit/tests | 19 passed; the strict audit reports 146 catalogued + 20 sibling cues, 0 errors, 0 warnings |
| ai_props export --check | up to date (109 models) |
| input_lint --strict-raw | 0 schema errors, 0 raw-key matches |
| raw_rng_lint check | 0 errors |
| lint_player_singleton | 246 files, 0 hits |
| data_tools_ci.sh | 52/55 on the first run. 2 of the 3 failures were mine: save_audit flagged the new frames tool as an unmapped entry point. A `docs/SAVES.md` row now maps it, and `save_audit --check` is OK. The third, the fork_drift doc check, is the expected staleness; FORK_DRIFT.md is not committed, per the rules. |

Numbers from test_valley_mounts:
- 72 stable boxes.
- A walker going into the left stall stops at the manger (z −36 of a −47 back wall).
- The partition stops a walker at x −4.6 voxels from its face.
- Riding: 16 hoofbeats in 4 s at the walk with no dust. At the gallop, 65 bridge events, 9 breaths in 6 s and 18
  dust puffs. In the rain, 39 hoofbeats and 0 puffs.
- Cost per footfall: the ground kind 1.6 µs, the hoof cue through the bridge 47 µs (about 10 a second at a gallop).
- A ridden tick costs 64–69 µs (was 51); idle 4.2 µs (bound 10).

## Frames (`frames/`, 256-colour PNG, 1920x1080, from the real valley at seed 1)
Shot with `game/tools/visual_audit/mount_b_frames.gd` (windowed; `part=redo` reshoots the dusk stable, the call, the
dust and the deer).
| frame | what it shows |
|---|---|
| mb_m9_stable_0900 | M9 by day: the stable from the road, Bramble in her stall, Maud minding the yard by the right wall. Valley dressing (a hay wagon) stands beside the stable. |
| mb_m9_stable_2000 | M9 at dusk: Maud beside Bramble in the right stall, bedding her down (no longer inside the horse). The lantern gives no light yet. |
| mb_solid_rail | The player walked 2.5 s straight at the rail from the road and stopped against it (stable z 20.5; the rail is at 14–15). The prompt reads "Harrow's Stable". |
| mb_solid_stall | The player walked 3.5 s into the left stall between its posts and stopped at the manger (z −36.4); the partition is between him and Bramble. |
| mb_m10_card | M10: the day card with 120 cp: Buy Bramble disabled with its hint, Talk with Maud Harrow, Leave. |
| mb_night_card | The card at 23:00: her line from the loft, Buy shown disabled with "Maud is asleep in the loft. She opens at half past five." |
| mb_maud_talk_road | The valley talk with Maud: her greeting, her answer on the south road, and her seven topics. |
| mb_m1_turn_090 … 225 | M1: four views of Bramble tied at the left ring, nose over the rail, clear of the trough and the wall. 000, 045, 270 and 315 were dropped: there the camera is inside the stable wall. |
| mb_m11_call_00, _06 | M11: the whistle ("You whistle for Bramble.") with her 60 m out on the open ground, then 6 s on, her coming in down the road. She arrived at 0.9 m in 12 s. Later frames were dropped: the camera clips the stable roof once she is close. |
| mb_dust_gallop_1 | Side-on at the gallop on dry ground. The dust shows as a few pale flecks at her hooves, small at this distance (34–39 live cubes). |
| mb_dust_rain | The same gallop in rain: no dust (0 cubes). |
| mb_m7_turn_03, _06, _09 | M7: from above and behind, galloping and steering hard. A wide arc (−35° in 1 s at the canter), not a pivot. |
| mb_m8_fp_trot | M8: first person at the trot on the south road. Her neck and mane ahead, a villager on the road, no clipping. |

Not kept:
- **M13 (people and deer):** the people frames show the rider from behind at the forge with no clear step-aside. In
  the deer frames the deer are hidden under pines. test_valley_mounts' NPC gates prove both (a resident steps aside
  and remarks; a deer bolts), but I have no frame that shows it well.
- **M2–M6, M12:** owed by the combat-anim lane (the riding pose).

## Not done
- The dust reads faintly in still frames. Puffs are cubes 2.5–3.5 voxels across that live about a second, kept
  restrained on purpose (whimsical, not cartoony). A bigger or brighter puff is one line in `HoofDust.KINDS`.
- M13 has no good frame (see above).
- M2–M6 and M12 (mounting, the gait strips with the rider, dismounting) wait on the combat-anim lane's riding pose,
  as the brief says.
- The cues were checked by spectrogram and envelope, not by ear on speakers. Loudness is set against the bank's
  −14 dBFS sfx target.
- The stable's lantern still gives no light (WS9's light pool).
- No bridge-deck surface exists near the stable to prove `hoof_wood` in the live valley. The mapping is in
  `ground_kind` and the cues exist.
