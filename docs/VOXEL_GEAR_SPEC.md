# Voxel Gear Spec (Package B)

*Status: design spec, 2026-12-14, written against `origin/main` fb3428b (Godot 4.8-beta5). Nothing in this document was run or rendered: the GDExtensions are Windows-only. Every number taken from code carries a file and line. Every number that depends on how the game looks or moves is marked **VERIFY IN LIVE PLAY**. The clearance figures in §5.6 come from a static forward-kinematics estimate written for this spec (Python, outside the repo). They are estimates, not measurements.*

Scope: the hero's body, armour and clothing layers, the 12 weapon archetypes and 3 shield kinds, how they attach to the rig, how clipping is checked, and how the hero's size is read against villagers and props. It extends `docs/STYLE_RULES.md` (§1.2–1.3 proportions, §3 palette, §4 depth rules), `docs/CRAFTING.md` §8 and `data/crafting/parts.json` (voxel item conventions), `docs/RIG.md` and `docs/SCALE.md`. Where this spec and those documents disagree, §8 lists the disagreement and who resolves it.

Owner (from the handoff): the Gear track owns `game/rig/**` (except the camera code in `view_model.gd`), `game/world/{villager_builder,character_kit,patron_builder}.gd`, `game/combat/{weapon_mesh_factory,weapon_kit}.gd`, `data/combat/{weapons,shields,gear_materials,armour_pieces}.json`, and the player spawn and loadout functions in `game/scenes/valley/living_valley.gd`. The World track owns `game/shaders/voxel.gdshader`. The Camera/combat track owns the camera code in `view_model.gd`, `weapon_loadout_controller.gd`, the action FSM and the hit sweeper. Where a change here needs a file another track owns, this spec states it as a requirement on that track.

Units: 1 voxel = 1/16 m = 0.0625 m ("vox"). Figure coordinates are the reference villager's (`villager_builder.gd`, STYLE_RULES §1.3): x across (x = 0 is the figure's right side), y up from the soles, z front-to-back with the face toward +z. `VillagerBodyBuilder` uses the same coordinates shifted by `(OX, 0, OZ) = (1, 0, 3)` in its grid (`game/people/villagers/villager_body_builder.gd:22-23`); this spec quotes un-shifted figure coordinates unless it says "grid".

---

## 1. Audit of today's pipeline

### 1.1 Two different hero bodies

The valley hero and the valley villagers are built by different code, with different materials, at different sizes.

| | Valley villagers and bandits | Valley hero (`living_valley.gd`) | RigActor NPCs (inn, dungeon, hamlet, `RigWorld`) |
|---|---|---|---|
| Body builder | `NpcAssembler` → `VillagerBodyBuilder` (per-voxel bone and layer tags) | `RigParts.villager()` → old `VillagerBuilder` (`rig_parts.gd:136`) | `RigParts.villager(look)` (`rig_world.gd` spawn_actor/spawn_player/spawn_dummy) |
| Built at | `valley_world.gd:788`, `:894`; `valley_combat_encounters.gd:575` | `living_valley.gd:1238` | `rig_actor.gd:150-200` (setup) |
| Material | `ShaderMaterial` with `voxel.gdshader`, `conditions` 0, `sky_occlusion` 0 (`valley_world.gd:171-176`) | `StandardMaterial3D`, vertex colour, roughness 0.94 (`living_valley.gd:1232-1238`) | material passed by the caller |
| Craft_* overlays | none | yes (`rig_actor.gd:181`) | yes (`rig_actor.gd:181`) |
| Rig scale | 1.0 | `Vector3(1.26, 1.36, 1.26)` (`living_valley.gd:1241`) | 1.0 |
| Standing height | 26 vox (1.625 m) | 26 × 1.36 = 35.4 vox (**2.21 m**) | 26 vox |
| Weapon sockets | fist outer-front corner: wrist + (−1.0, −2.5, +1.5) vox (`npc_assembler.gd:308-309`) | 2 vox below the wrist joint: (1.0, ty+3, 4.0) (`rig_parts.gd:159`) | same as hero; `kit_figure` uses hand + (0, −1, 0) (`rig_parts.gd:248`) |

So the hero differs from the villagers in builder, palette, material, overlays and size. The shading difference alone (StandardMaterial3D at roughness 0.94 versus the voxel shader) makes the hero look like it comes from another game when it stands beside a villager. **VERIFY IN LIVE PLAY** (capture the hero beside a villager before any change; see §7.3).

### 1.2 Body construction (reference proportions)

From `game/world/villager_builder.gd` (319 lines; the builder `RigParts.villager()` uses) and STYLE_RULES §1.3:

| Part | Voxels (x × y × z) | Figure position | Bone |
|---|---|---|---|
| Legs | 3 × 9 × 5 each, boot toe at z 6 | x 3–5 and 7–9, y 0–8, z 1–5 | upper_leg / lower_leg / foot |
| Torso | 11 × 11 × 6 (arm columns taken by the arms at arm height) | x 1–11, y 8–18, z 1–6 | hips (y 8–10), torso (y 11–18) |
| Arms | 2 × 8 × 4 each, fist y 10–12, cuff y 13 | x 0–1 (right), 11–12 (left), y 10–17, z 2–5 | upper_arm / lower_arm / hand |
| Head | 7 × 8 × 7, nose at z 7 | x 3–9, y 18–25, z 0–6 | head |
| Hat | cap / hood / brim (brim radius 6.2 → x 1–11, z 0–7) | y 26–27 | head |

Grid 13 × (26 + hat) × 8. Head 8 / 26 = 31 % of the height (STYLE_RULES keeps it at 28 % or more).

Joints (`rig_parts.gd:180`, `VILLAGER_JOINTS`): hips (6.5, 9, 3.5), torso (6.5, 11, 3.5), head (6.5, 18, 3.5), upper_arm_r (1, 17, 4), lower_arm_r (1, 15, 4), hand_r (1, 13, 4); left arm mirrored at x 12; legs at x 4.5 / 8.5, knee y 5, foot y 2. `VillagerBodyBuilder.joints()` (`villager_body_builder.gd:88`) puts the shoulders at tt − 0.25 = 17.75 and otherwise matches.

Arm lengths that matter for gear: shoulder → elbow 2 vox, elbow → wrist **2 vox** (0.125 m), wrist → fist centre 1.5 vox. Shoulder-to-fist-centre is 6.25 vox (0.39 m) in `VillagerBodyBuilder` and 5.5 vox (0.34 m) in the old builder. RIG.md already notes the short reach ("shoulder-to-fist only 6 vox"). Every weapon and shield must be designed around a forearm that is only two voxels long.

`VillagerBodyBuilder` (1494 lines) already writes a bone and a layer tag on every voxel (`L_SKIN 1, L_HAIR 2, L_EYE 3, L_BEARD 4, L_HAT 5, L_CLOTH 6, L_ACC 7`, lines 24-30), has garments (tunic, dress, robe, kilt), overs (apron, coat, cloak at line 571, mantle, stole, tabard, plaid, collar), headwear including a steel cap with rim and nasal, and back-carried items (`_items`, line 1250: shield disc, sack, creel, tools). It is the right base for the armour layers in §3.

`CharacterKit` (`game/world/character_kit.gd`) shades ellipsoids and capsules into voxels for organic figures; it is not used for people. `PatronBuilder` (`game/world/patron_builder.gd`) builds a 24 × 24 × 26 body plus a 24³ head; a standing patron reaches about 30.8 vox (1.92 m), taller than a villager. **VERIFY IN LIVE PLAY** where patrons appear; they are outside the hero-villager comparison but will be read against the hero in the inn.

### 1.3 Rig, bones and sockets

`game/rig/voxel_rig.gd` (164 lines): a plain `Node3D` tree, 15 bones (hips, torso, head, upper/lower arm and hand ×2, upper/lower leg and foot ×2), one `MeshInstance3D` per bone built from the bone's split volume (`v.build_mesh(..., S, p.offset)` with a glow surface override). Bone positions are `(joint − parent joint) × S`. Sockets are `Node3D` children of a bone at `(socket − joint) × S`. `hold()` replaces a socket's children. `reach()` is a two-bone IK with shoulder protraction. Poses are Euler degrees, applied as `Basis.from_euler` in YXZ order.

`RigParts.split_sources` (`rig_parts.gd:56`) pads one empty layer under each part, because the mesher culls faces whose neighbour has y < 0. Every gear volume needs the same padding (§3.4).

Sockets today:

| Socket | Bone | Builder | Position (figure vox) | Relative to wrist (1, 13, 4) |
|---|---|---|---|---|
| weapon_r | hand_r | `RigParts.villager` (`rig_parts.gd:159`) | (1.0, ty+3 = 11, 4.0) | (0, −2, 0): bottom of the fist |
| weapon_l | hand_l | same | (12.0, 11, 4.0) | (0, −2, 0) |
| weapon_r | hand_r | `kit_figure` (`rig_parts.gd:248`) | hand + (0, −1, 0) | (0, −1, 0) |
| weapon_r / weapon_l | hand_r / hand_l | `NpcAssembler` (`npc_assembler.gd:308-309`) | (0+OX, ty+2.5, 5.5+OZ) | (−1.0, −2.5, +1.5): outer front corner of the fist |

No builder has a shield socket. The valley hero's shield is held on `weapon_l`, the left fist (`living_valley.gd:2402`). Three builders put the grip in three different places, none of them the fist centre.

### 1.4 The Craft_* SurfaceTool overlays

`RigParts.apply_visual_craft(rig, rig_desc, options)` (`rig_parts.gd:605-705`) adds smooth, bevelled `SurfaceTool` meshes with PBR materials (`craft_material`, line 578: `OrganicPropMaterials` tempered_steel, forged_iron, polished_brass, leather_brown, banner_* by tunic colour) on top of the voxel bones. It is called once, from `RigActor.setup` (`game/actors/player/rig_actor.gd:181`), so every RigActor gets it: the valley hero, `NpcDummy`, and inn, dungeon and hamlet actors. Valley villagers and bandits are not RigActors and do not get it.

Profiles: `_villager_craft_profile` (line 539) turns everything on; `_archetype_craft_profile` (line 552) turns it off for skeletons, partly on for prisoners, and gives others surcoat and cloak, plus greaves except for innkeeper and priest.

| Node | Line | Parent bone | Offset (S = 1/16 m) | Mesh builder | Material |
|---|---|---|---|---|---|
| Craft_PauldronR / Craft_PauldronL | 639 / 644 | upper_arm_r / upper_arm_l | (±0.35 S, 0.45 S, 0) | `_build_pauldron_mesh` (802) | forged iron |
| Craft_Surcoat | 653 | torso | (0, 3 S, 0.45 S) | `_build_tapered_surcoat_mesh` (817) | banner by tunic |
| Craft_Belt | 659 | hips | | `_build_beveled_frustum_mesh` (785) | leather |
| Craft_BeltBuckle | 663 | hips | (0, 1 S, 3.55 S) | | polished brass |
| Craft_CloakCollar | 671 | torso | (0, 6.4 S, 0.2 S) | `_build_cloak_collar_mesh` (832) | cloak |
| Craft_CloakDrape | 675 | torso | (0, 2.5 S, −2.9 S) | `_build_cloak_drape_mesh` (846) | cloak |
| Craft_Greave_R / _L | 685 | lower_leg | | frustum | leather |
| Craft_BootCap_R / _L | 691 | foot | | | leather |
| Craft_HelmVisor | 699 | head | (0, 5.8 S, 0.1 S) | `_build_helm_visor_mesh` (860) | tempered steel |

Helpers: `set_craft_layers` (709), `get_craft_meshes` (724), `clear_craft_caches` (739), `_make_craft_mesh` (743), `_cached_craft_mesh` (753), `_emit_chamfered_loft` (882, an 8-sided loft), `_emit_tri` (941). Other callers: `player_controller.gd:197` (`set_craft_layers` to hide them in first person) and the test `game/actors/player/tests/test_overhaul_p5_locomotion.gd:559-590`, which asserts that the Craft_* nodes exist.

Why they clip and look wrong:
- They are smooth lofts at fractional-voxel offsets over a blocky body. The surcoat's ring widths run 9.2–10.9 S over an 11-wide torso, so the shell sits inside the voxel faces in some places and outside in others: z-fighting and patches where the body shows through. **VERIFY IN LIVE PLAY.**
- They are rigid on one bone each while the body volumes they cover are split across bones (the surcoat on `torso` covers the hips region; the cloak drape is on `torso` while the legs swing behind it).
- They use PBR materials while the bones use vertex colour. The overlays are the "asset-pack look" the owner complained about.
- They add 12 `MeshInstance3D` nodes per character (§7.1).

### 1.5 The smooth weapon and shield meshes

`WeaponKit.make()` (`game/combat/weapon_kit.gd`, 83 lines) calls `WeaponMeshFactory.build_weapon(arch, "steel")`. The loadout path calls `WeaponLoadoutController.build_active_weapon_node` (line 334) and the shield builder (line 339), which call `WeaponMeshFactory` too. `WeaponMeshFactory` (`game/combat/weapon_mesh_factory.gd`, 2100 lines) builds smooth cylinders, lofts and triplanar PBR surfaces (`OrganicPropMaterials.pbr_surface_triplanar`), with the same marker convention as the voxel spike (origin at the grip, +z along the weapon, −y the striking edge; markers `Base`/`Tip`, `BaseSocket`/`TipSocket`, `GripL`, `Mesh`, `ShieldCenter`; `_attach_weapon_sockets`, line 1073). The bow (`RecurveBowRig`, line 95, built at 1648) and staff (`SpellStaffRig`, line 140) are separate classes.

Triangle counts: the brief says 600–1,130 triangles per weapon. That was not counted here. Acceptance line G-2 (§7.2) replaces these meshes, so the count only matters for the before capture; count it with `mesh.surface_get_array_len()` summed over surfaces. **VERIFY IN LIVE PLAY.**

Dimensions read from the factory's socket returns (metres, weapon space):

| Archetype | Base z | Tip | GripL z | Note |
|---|---|---|---|---|
| arming_sword | 0.25 | (0, 0, 1.125) | – | pommel to −0.172: overall ≈ 1.30 m, 80 % of a 1.625 m body |
| bastard_longsword | | (0, 0, 1.24) | −0.15 | |
| falchion | | (0, −0.06, 0.93) | – | |
| battle_axe | 0.52 | (0, −0.21, 0.74) | – | |
| great_dane_axe | 0.9375 | (0, −0.3125, 1.375) | 0.25 | |
| flanged_mace | | (0, 0, 0.725) | – | |
| lucerne_warhammer | | (0, −0.14, 1.50) | 0.30 | two-handed mesh |
| ash_spear | | (0, 0, 1.54) | 0.42 | shaft drawn as 2.18 m (comment at line 1553) |
| halberd | | (0, −0.22, 1.66) | 0.38 | |
| rondel_dagger | | (0, 0, 0.385) | – | |
| buckler | – | – | – | radius 0.185 m, boss to z 0.132, grip bar at origin |
| heater_shield | – | – | – | ±0.265 m wide, y −0.34…0.31 |
| kite_shield | – | – | – | ±0.25 m wide, y −0.60…0.34 |

Shields: the curved face lies in the socket's xy plane, back at z ≈ 0.041 m, front to about 0.14 m, enarmes at y −0.08 and +0.10. With the origin on the fist, the face spans the hand's lateral axis.

How they attach: the weapon goes on `weapon_r` (`living_valley.gd:2401`, `rig_actor.gd:215`), the shield on `weapon_l` (`living_valley.gd:2402`). For families heavy, heavy_2h, blade_2h and polearm, `RigActor._pose` pulls the left hand to the weapon's `GripL` with `rig.reach(&"_l", grip.global_position, pole, 2.0*S, 4.0*S)` (`rig_actor.gd:775-779`). The first-person view model attaches a second copy of the weapon to its own arm (`view_model.gd:338` `set_weapon`) and shows no shield.

The bow is held on `weapon_r` like every other weapon (`living_valley.gd:2401`), while the `bow_draw` stance (`rig_animator.gd`, `_weapon_family_pose`) extends the left arm as the bow arm and pulls the right arm back as the string arm. The bow is in the drawing hand. **VERIFY IN LIVE PLAY.**

### 1.6 The non-uniform scale and what depends on it

`living_valley.gd:1241`: `player_actor.rig.scale = Vector3(1.26, 1.36, 1.26)`. Only the visual rig node is scaled. Consumers found by grep (`rig.scale`, `1.36`, `1.26`, `FP_EYE`, `tp_height`, interaction radii):

| Consumer | What happens today | At scale 1.0 |
|---|---|---|
| Bone meshes | 2.21 m tall, 16.4 vox wide | 1.625 m, matches villagers |
| Held weapon and shield (children of scaled bones) | inherit a non-uniform parent scale: as bones rotate, the weapon's local axes are scaled differently and the mesh shears; a 1.30 m sword reads about 1.6–1.8 m | no shear |
| `Base`/`Tip` markers (world positions used by `RigActor._segment` and the hit sweeper) | the hit segment is 1.26–1.36 × longer than the mesh's own numbers | as authored |
| Hurtboxes | children of rig bones, so they grow with the rig (reported by `docs/COMBAT_CONTROLS_AUDIT_SPEC.md` §1; not re-checked here) | match the body |
| Collision capsule | not scaled: `HEIGHT := 26.0 * S` (`rig_actor.gd:26`, used at 171-175): a 1.625 m capsule inside a 2.21 m body; the head passes through lintels and lanterns the capsule clears | body and capsule agree |
| First-person eye | `FP_EYE := Vector3(0, 3.5, −2.5) / 16` in head-bone space (`player_controller.gd:37`, used at 646): with the y scale the eye sits at about 29.2 vox (1.83 m) instead of SCALE.md's 21.5 (1.34 m); it looks over window heads (SCALE W1 puts them at +25) | 21.5 vox |
| Third-person camera | `tp_height = 1.62`, `tp_distance = 2.65`, `tp_shoulder = 0.46`, `tp_fov_offset = −4.0`, `cam_pitch = −0.09` (`living_valley.gd:1252-1256`), tuned for the stretched body; `player_controller.gd:69` default is 1.52 | must be retuned (§6.4; the Camera track owns it) |
| Door and headroom fit | v2 cottage door opening 32 vox (2.0 m) and SCALE H1 headroom 32: the stretched hero is 3.4 vox taller than every v2 door and every rule-compliant ceiling | 6 vox clearance under a v2 door |
| Interaction ranges | none read the rig scale: `INTERACT_RADIUS_M` 3.6 (`realm_travel_waypost_3d.gd:60`), 4.2 (`hamlet_activity_stations.gd:39`), NPC make-way at 1.15 m (SCALE N1) all measure from the body origin | unchanged |

Live melee in the valley does not use the weapon's geometry at all: `valley_combat_encounters.gd:974` hits with a cone of reach `max(reach_m, 0.55) + 1.15` plus the target's radius. The weapon's visual length therefore does not change valley damage, only how believable a hit looks. RigActor scenes (inn, dungeon, hamlet) sweep `Base`/`Tip`.

### 1.7 Why things clip (summary)

1. **The shield is on the wrong bone.** Its face is in the fist socket's xy plane, so with the arm hanging it lies across the body: a heater on the left fist socket spans x 7.8–16.2, y 5.1–15.5, z 4.7–6.2 (figure frame), which is about 2.3 vox inside the torso and 1.0 vox into the left upper arm. In `shield_guard` the estimate is 3.0 vox into the torso (§5.6). This is the largest single cause of the shield clipping.
2. **The pose keys put the fist inside the chest.** In the cross-body swing keys (`blade_right_end`, `blade_left_wind`, `heavy_right_end`, `heavy_left_wind`; `rig_style_defaults.gd:87-155`) the right fist ends at about (6.8, 15.4, 6.3): inside the torso box (z front face 7). The pommel and blade root follow it in, 2.0–2.4 vox deep, whatever the weapon's length. `heavy_ready` runs a two-handed haft diagonally through the face (2.1 vox into the head). These are pose problems, not weapon problems.
3. **Weapons are too long for the body.** The smooth arming sword is 80 % of the body's height; any swing that brings the blade back past the shoulder line passes through the head or torso.
4. **Overlays are rigid on one bone** while the body they cover bends (§1.4).
5. **The non-uniform scale shears held items** as bones rotate (§1.6).
6. **Block always uses the shield pose.** `RigAnimator._stance` (`rig_animator.gd:445`) uses `shield_guard` for any explicit stance's block, even a two-handed weapon with no shield, so the haft is held where a shield would be.

---

## 2. Retirement plan

### 2.1 The switch

One per-player client preference keeps the old path reachable until the replacement passes the Gear gate:

- Key `display.legacy_gear`, type bool, scope per_player, default `false`, declared in `data/config/client_prefs.json` next to the other `display.*` keys and read with `ClientPrefsStore.get_pref(slot, "display.legacy_gear")` (`game/core/client_prefs_store.gd`). It is visual only and must not enter the world hash (the file's own scope rule, MULTIPLAYER_READY rule 10).
- `data/config/client_prefs.json` is not in the Gear track's file list. Adding one row there is the only edit this plan needs outside Gear-owned files; the lead assigns it.
- No settings UI row. It is a developer switch for before/after captures.

### 2.2 Default path (switch off)

1. **Body.** The valley hero is spawned through `NpcAssembler` / `VillagerBodyBuilder`, the same builder as valley villagers, with the valley's voxel-shader NPC material (`valley_world.gd:171-176`), instead of `RigParts.villager()` with a `StandardMaterial3D` (`living_valley.gd:1232-1238`). `RigWorld` actors follow in the same pass so the inn, dungeon and hamlet get the same body.
2. **No Craft_* meshes.** `RigActor.setup` (`rig_actor.gd:181`) calls `apply_visual_craft` only when the switch is on. Armour and clothing come from the voxel layers in §3, inside the bone volumes.
3. **No smooth weapon meshes.** `WeaponKit` gains a voxel builder (§4.1) that returns a `Node3D` with the same markers. `WeaponKit.make` and the loadout path call it; `WeaponMeshFactory` is called only when the switch is on. The loadout controller is a Camera/combat file: that track switches its two calls (`weapon_loadout_controller.gd:334`, `:339`) to `WeaponKit.build(archetype, tier)` and `WeaponKit.build_shield(kind, tier, heraldry_seed)`.
4. **Rig scale 1.0 on every axis.** Delete `living_valley.gd:1241`.
5. **Sockets.** Fist-centre sockets and a forearm shield socket in every builder (§5.1).

### 2.3 Old path (switch on)

Today's behaviour unchanged, including the 1.26 / 1.36 scale, so before/after captures can be taken from one build.

### 2.4 Deletion (same overhaul, once the gate passes)

Delete in one commit after the clipping script, the captures and the perf line pass:
- `rig_parts.gd` craft code: `_villager_craft_profile`, `_archetype_craft_profile`, `craft_material`, `apply_visual_craft`, `set_craft_layers`, `get_craft_meshes`, `clear_craft_caches`, and the mesh builders and loft helpers (lines 539 to the end of `_emit_tri`, about 947). Remove the `craft_profile` keys that `villager()` and `kit_figure` set.
- `player_controller.gd:197` (`set_craft_layers`). First-person hiding of the head and hat is done with the bone mesh layers the controller already sets.
- `test_overhaul_p5_locomotion.gd:559-590`: replace the assertions that Craft_* nodes exist with assertions that none exist and that the rig scale is `Vector3.ONE`.
- The smooth builders in `weapon_mesh_factory.gd`, after grepping every caller (capture tools and the combat-feel arena use it too; their captures are re-taken with voxel gear or the tools are retired with them). The PR lists each removed caller.
- The `display.legacy_gear` row.

---

## 3. Voxel armour and clothing layers (1/16 m)

### 3.1 Principle

Armour is voxels in the body volume, written by the body builder after the garment pass, tagged with the bone and a layer, split per bone like every other body voxel. No separate nodes, no extra draw calls, the same palette and shader as the body. This extends CRAFTING.md §8 ("pieces are 1-voxel-proud shells over the rig's 15 part volumes ... mail is a 2-shade checker of the metal ramp ... scale is offset rows with a darker bottom voxel") with layer order, thickness limits and kits.

New layer tags, appended after `L_ACC 7` (`villager_body_builder.gd:24-30`): `L_UNDER 8`, `L_MAIL 9`, `L_PLATE 10`, `L_SURCOAT 11`, `L_CLOAK 12`, `L_HELM 13`. Append, never renumber.

### 3.2 Layer order and thickness

Draw order is the order below. Each layer either recolours the outer shell already there (0 proud) or adds voxels outside it. "Proud" counts from the bare body surface.

| # | Layer | armour_pieces.json layer / pieces | Proud | Faces allowed | Look |
|---|---|---|---|---|---|
| 0 | Body (skin, hair, base garment) | – | 0 | – | `VillagerBodyBuilder` as today |
| 1 | Cloth / under | under: gambeson, coif; mid cloth: jerkin, hood, hat, gloves, boots | 0 (recolour); hood and hat may add +1 on the head | all | gambeson: J2 quilting seam every 2 rows; jerkin: leather ramp, 1 dark stitch row at each edge (N5) |
| 2 | Mail / scale | mid: mail_shirt, hauberk, chausses, scale_coat, brigandine | 0 on torso and arms; hauberk and scale skirt add a 1-vox ring round the thighs from y 8 down to y 5 | all | mail: 2-shade checker of the metal ramp (never per-voxel noise, J4); scale: offset rows with a darker bottom voxel; brigandine: cloth ramp with J5 rivet accents every 3 vox |
| 3 | Plate | over: breastplate (front only), cuirass, spaulders, vambraces, gauntlets, cuisses, greaves, sabatons | +1 | outward faces only (rule P1) | bright or blackened metal ramp, darker trim row at each edge (N5), J5 rivets |
| 4 | Surcoat | over (cloak slot): tabard | +1 over the outermost layer below it | torso front and back planes only | dye ramp; heraldic tabard takes the heraldry seed (two tinctures) |
| 5 | Cloak | cloak: cloak, fur_mantle | +1 behind the outermost back layer | back plane, shoulders | as `VillagerBodyBuilder._cloak` (line 571): back plane from ty+2 to tt−1; fur_mantle adds the fur collar row |
| 6 | Helm | head: cap (mid), open_helm, great_helm (over) | +1 shell round the head | all head faces except the face opening | cap: rim and nasal as the existing steel cap; open helm: face opening 5 × 4; great helm: closed, one dark vision-slit row at eye height, J5 breath holes |

Rules:
- **P1 (no proud face against a neighbour).** A proud layer never goes on a face that touches another bone's volume: not on the torso's sides at arm height (the arms are flush against them), not on the inner faces of arms or legs (legs are 1 vox apart at x 6). This keeps every proud voxel outside every neighbour's swept path in walk and sprint.
- **P2 (maximum build-up).** Torso front and back: at most 2 proud (plate + surcoat = 0.125 m). Arms, legs, head: at most 1. Silhouette width with spaulders: 13 + 2 = 15 vox at the shoulders (spaulders sit on top of the arm, +1 up and +1 out).
- **P3 (hanging cloth splits per leg).** Anything below the hip joint (tabard skirt, hauberk skirt front and back panels, long coat tails) is bound to the upper-leg bone it covers, split on the centre line x = 6.5, so it moves with the leg instead of being crossed by it. Cloth never sways (STYLE_RULES); the split replaces sway.
- **P4 (cloak clearance).** A cloak ending above the hips (bottom at ty+2, the existing `_cloak`) is bound to torso. A long cloak (bottom at ty−3, 0.19 m below the hips) is bound to hips and keeps at least 2 vox of z clearance behind the backs of the legs (local z ≤ −2). **VERIFY IN LIVE PLAY** in sprint, where the heel travels back about 4 vox.
- **P5 (height).** Helms add 1 to the head (27 vox). A crest or plume may add at most 1 more (28). With headgear the figure stays inside the villager range of 25–28 (SCALE.md §0).
- **P6 (grid room).** `VillagerBodyBuilder`'s grid already has room: x margin OX = 1 each side (one proud layer on the arms' outer faces), z from local −3 to 10 (cloak behind, plate and surcoat in front), and y up to h0 + 14 (helms and plumes). No grid change is needed.

### 3.3 Authoring

Layers are written as operations on the body's `VoxelVolume`, in code, by `VillagerBodyBuilder` (or a sibling `GearLayerBuilder` it calls) after the garment and over passes and before the hat pass. Per STYLE_RULES §0 they are operations, never hand-placed voxel lists:

- `shell(bone_mask, faces, proud, ramp, pattern)`: recolour (proud 0) or extrude (proud 1) the outer shell of the voxels tagged with the given bones, on the allowed faces, with a pattern (`plain`, `checker2`, `scale_rows`, `quilt`, `rivets(step)`).
- `trim(bone_mask, edge_rows, ramp_shade)`: the N5 darker edge row.
- `panel(plane, x0, x1, y0, y1, ramp, bind)`: front/back planes (tabard, cloak), with the bone binding from P3/P4.
- `helm(kind, ramp)`: cap, open, great.
- `accent(x, y, z, group)`: J5 single accents (rivets, buckle, maker's mark).

Each piece in `armour_pieces.json` gets a `"look"` block (Gear owns the file) naming its op list, for example `"arm.breastplate": {"look": [{"op": "shell", "bones": ["torso"], "faces": ["front"], "proud": 1, "ramp": "metal", "pattern": "plain"}, {"op": "trim", ...}]}`. The builder reads the kit, sorts the pieces by §3.2 layer number and applies them. Construction overrides in kit strings (`"arm.cap/con.plate"`, `"arm.scale_coat/gear.alloy_soft"`, `"arm.scale_coat/con.lamellar/gear.bone"`) pick the pattern and the ramp.

### 3.4 Palette

Body gear uses the figure's own palette, `VillagerPalette` = the `people` kit plus `EXTRA` (`game/people/villagers/villager_palette.gd:12-50`). Counted from the source: 1 air + 57 base + 62 people + 111 EXTRA = 231 ids, leaving 24 under the 255 limit. Gear must fit in that.

| Material | Group (existing unless marked new) | Shades, lit → dark | Surface |
|---|---|---|---|
| Bright steel (plate, helms, mail light shade) | `steel` (EXTRA) | #a8acb0 #8a8e92 #6c7074 #4e5256 | METAL |
| Blackened steel (bandit, cultist, northern raider, "dark" kits) | **new** `gear_bsteel`, from `data/crafting/palettes.json` `metal.steel` variant `blackened` | #5a5c60 #3e4044 #2a2c30 #1c1d20 | METAL |
| Bronze / soft alloy (desert rider scale) | **new** `gear_bronze`, from `metal.bronze` | #e0b870 #b88c4c #8c6634 #604424 | METAL |
| Mail | the metal ramp's shades 1 and 3 in a checker (J4) | – | METAL |
| Rivets, buckles, fittings | `brass` (people; stored dark → light, read as declared), `gold`, `copper` | – | METAL |
| Leather (jerkin, bracers, gloves, boots, straps) | `leather` (people, 4) | – | WOOD per `VoxelPalette` SURFACE map |
| Gambeson | `undyed`, `linen`, `wool` | – | CLOTH |
| Tabard and cloak dyes | `madder`, `woad`, `saffron`, `indigo`, `moss_dye`, `damask` | – | CLOTH |
| Fur mantle | `fur` | #9a8466 … #46392a | CLOTH |
| Bone lamellar (cultist) | `bone` (people) | – | STONE |
| Rust and age | `rust` (3) | – | METAL |

New ids: 8 (`gear_bsteel` 4, `gear_bronze` 4), appended with `register_group` (never inserted). Total 239. Each new group declares its order (lit_to_dark) and surface. A palette lint (G-7) fails any figure volume over 255 ids.

Rules carried from STYLE_RULES §3: never raw RGB; J1 jitter darker only; J2 one dark seam accent; J5 single-voxel accents; glow only for small light cores (armour has none, except a `blessed` treatment's one glow accent voxel and `cursed`'s one cold purple accent, from `gear_materials.json`).

A shader requirement on the World track: `voxel.gdshader` gives every surface kind the same dry response (`rough = 0.92`, `spec = 0.25`, lines 107-108); METAL differs only when wet (the `WET` table, line 33). Steel will read as grey paint until METAL gets a dry response. Requested: a DRY per-kind table beside `WET`, with METAL around rough 0.5, spec 0.55 (bright) and the blackened ramp kept matte by its albedo. The value is the World track's call. **VERIFY IN LIVE PLAY.**

### 3.5 Kits

From `data/combat/armour_pieces.json` `archetype_kits`. The three kits used for the turnaround captures are marked.

| Kit | Pieces (data) | Layers used | Metal ramp | Proud at torso front |
|---|---|---|---|---|
| peasant | hat, gambeson (30 %), boots | 0, 1 | – | 0 |
| **bandit (light)** | hood, jerkin, bracers, boots, cloak | 1, 5 | `gear_bsteel` buckles only | 0 |
| town_guard | cap (plate), gambeson, mail_shirt, tabard, boots | 1, 2, 4, 6 | `steel` | 1 |
| **soldier (medium)** | open_helm, gambeson, hauberk, gloves, boots, tabard | 1, 2, 4, 6 | `steel` | 1 |
| **knight (heavy)** | great_helm, coif, gambeson, hauberk, cuirass, vambraces, gauntlets, chausses, greaves, sabatons, tabard | 1, 2, 3, 4, 6 | `steel` (gold rivets on a noble's kit) | 2 |
| northern_raider | cap, mail_shirt, fur_mantle, boots | 1, 2, 5, 6 | `gear_bsteel` | 0 |
| desert_rider | hood, scale_coat (soft alloy), cloak, boots | 1, 2, 5 | `gear_bronze` | 0 |
| cultist | hood, scale_coat (lamellar, bone), cloak | 1, 2, 5 | `bone` lamellar, `gear_bsteel` fittings | 0 |

Tone: the bandit and cultist kits are where the dark side shows (blackened buckles, tar-dark cloaks, bone lamellar). The knight is where the regal side shows (bright steel, a heraldic tabard, gold rivets for nobles). The peasant stays homespun. Nothing glows except a blessed or cursed accent.

---

## 4. Weapons and shields

### 4.1 Conventions (extends parts.json and CRAFTING.md §8)

- One `VoxelVolume` per item at 1/16 m, meshed with the same mesher, palette rules and `voxel.gdshader` as the body. Each volume pads one empty layer below (§1.3).
- **Axes.** Volume z = along the weapon (pommel or butt at z 0). Volume y = the edge axis, with the striking edge at the lowest y (−y), as in `parts.json` `conventions.axis`. Volume x = thickness. (`parts.json` calls x "flat width"; for a blade whose edge faces −y, x is the flat-to-flat thickness. The grids below use that meaning. §8 lists the wording fix.)
- **Pivot.** The weapon's origin is the centre of the fist that holds it: the mesh offset is −(pivot). Markers: `Base` and `Tip` (the hitting segment), `BaseSocket` and `TipSocket` (aliases), `GripL` (second hand), `Mesh`; shields add `ShieldCenter`; bows add `StringNock`. HitSweeper, Hurtbox zones and the view model keep working.
- **Length.** `parts.json` `conventions.length_from_reach`: total length in vox = round(reach_m × 16 × 0.95), or × 0.8 for polearms ("the arm supplies the rest"). Every item below follows it.
- **Caps** (`parts.json` `fp_viewmodel` and `palette_budget`): one-handed blade width ≤ 3 vox (+1 guard); head cross-section ≤ 7 × 5; ≤ 4 ramps + 1 accent group per item; ≤ 3 glow voxels; volumes ≤ 7 × 12 × 40. `ViewModel.coverage()` (`view_model.gd:624`) ≤ 15 % screen coverage per item.
- **Edge row.** The −y edge row takes the lit shade of the blade ramp (`parts.json` `palette.edge_row`).
- **1/32 trim.** Only the bowstring and the dagger's point. A trim is a second small `VoxelVolume` meshed at S/2 = 1/32 m with the same palette and shader, parented to the weapon at its marker.
- **Material tiers** (`WeaponMeshFactory.MATERIAL_TIERS`: iron, steel, bronze, silvered, masterwork_gilt) map to `data/crafting/palettes.json` ramps: iron → `metal.iron`, steel → `metal.steel`, bronze → `metal.bronze`, silvered → `metal.silver`, masterwork_gilt → `metal.steel` blade with `metal.gold` fittings and the masterwork "maker's mark decal + 1 accent voxel" from `weapons.json`. Weapon volumes have their own palette (not the body's), registered from those ramps, so they do not use the body's 24 free ids.
- **Condition** (`weapons.json` `durability_states`, `parts.json` `palette.condition`): notched = notched shade on 10 % of edge voxels; chipped / damaged = 1–2 voxels removed from the edge row; snapped = the blade cut at 55 % of its length. The grids show sound items.

### 4.2 Legend for the grids

Grids are side views, one character per voxel, the tip at the top. Columns are y: the left column is −y (the striking edge). Row labels are z. Shields are front views: columns are x across the face, rows are y.

| Char | Meaning |
|---|---|
| `.` | air |
| `E` | blade ramp shade 0 (lit): the edge row, spear and spike points |
| `S` / `s` | blade ramp shades 1 / 2 (flats) |
| `F` | blade ramp shade 3 (fuller, midrib) |
| `K` | dark metal: tier ramp shade 2–3, or the `blackened` variant for iron and steel heads, sockets, langets |
| `B` / `b` | fitting ramp (brass for iron and steel tiers, bronze, silver, gold for gilt), shades 1 / 2 |
| `L` / `l` | leather wrap, `hide.leather` shades 1 / 2, alternating along z |
| `R` | cord wrap, `fibre.linen` shade 2 |
| `W` / `w` | haft wood, `wood.ash` shades 0 / 1 (grain: shade 2 every 5th row, not shown) |
| `Y` / `y` | `wood.yew` shades 1 / 2 (bow limbs) |
| `H` | horn (`bone` shade 2) |
| `C` | crystal (`stone.crystal`, GLASS, not glowing) |
| `*` | glow voxel (`glow.storm`, `glow.ember`, `glow.holy` or `glow.profane` by school); at most 3 per item |
| `o` | J5 rivet (fitting ramp shade 2) |
| `:` | 1/32 trim |
| `r` `g` `n` `u` | shield field and charge tinctures (heraldry seed): field / charge |

### 4.3 Size table

Body for comparison: 26 vox (1.625 m). Data rows from `data/combat/weapons.json` and the archetype → row map in `weapon_loadout_controller.gd:17-30`.

| Archetype | Data row (reach_m, hands) | Rule | Length vox (m) | % of body | Pivot z | GripL z | Base → Tip (from pivot, vox) | Socket |
|---|---|---|---|---|---|---|---|---|
| arming_sword | wpn.blade.arming (0.95, 1) | 14.4 → 14 | 14 (0.875) | 54 % | 2.5 | – | +2.5 → +11.5 | weapon_r |
| bastard_longsword | wpn.blade.long (1.1, [1,2]) | 16.7 → 17 | 17 (1.06) | 65 % | 4.5 | 1.5 | +2.5 → +12.5 | weapon_r |
| falchion | wpn.blade.curved (0.9, 1) | 13.7 → 14 | 14 (0.875) | 54 % | 2.5 | – | +2.5 → +11.5 | weapon_r |
| battle_axe | wpn.heavy.axe (0.85, 1) | 12.9 → 13 | 13 (0.81) | 50 % | 2.5 | – | +4.5 → +10.5 | weapon_r |
| great_dane_axe | wpn.heavy.great_axe (1.3, 2) | 19.8 → 20 | 20 (1.25) | 77 % | 2.5 | 7.5 | +10.5 → +17.5 | weapon_r |
| flanged_mace | wpn.blunt.mace (0.8, 1) | 12.2 → 12 | 12 (0.75) | 46 % | 2.5 | – | +5.5 → +9.5 | weapon_r |
| lucerne_warhammer | proposed wpn.polearm.lucerne (1.9, 2), see §8 | 1.9 × 16 × 0.8 = 24.3 → 24 | 24 (1.5) | 92 % | 3.5 | 9.5 | +14.5 → +20.5 | weapon_r |
| ash_spear | wpn.polearm.spear (2.0, [1,2]) | 25.6 → 26 | 26 (1.625) | 100 % | 3.5 | 9.5 | +17.5 → +22.5 | weapon_r |
| halberd | wpn.polearm.halberd (2.2, 2) | 28.2 → 28 | 28 (1.75) | 108 % | 3.5 | 10.5 | +15.5 → +24.5 | weapon_r |
| rondel_dagger | wpn.short.dagger (0.5, 1) | 7.6 → 8 | 8 + 1/32 point (0.53) | 33 % | 2.5 | – | +2.5 → +6.0 | weapon_r |
| recurve_bow | wpn.ranged.longbow (no reach) | – | 18 tall (1.125) | 69 % | 9.0 (grip) | – | – | weapon_l (bow hand), §5.4 |
| spell_staff | wpn.blunt.staff (1.6, 2; not a polearm, so × 0.95) | 24.3 → 24 | 24 (1.5) | 92 % | 9.5 | 13.5 | +10.5 → +14.5 | weapon_r |

Shields:

| Kind | Data row | Size w × h × thick (vox) | m | Mount |
|---|---|---|---|---|
| buckler | shd.buckler (fist shield, parry 1.5, cover 40°) | 7 × 7 × 2 (+1 boss) | 0.44 round | weapon_l (fist) |
| heater_shield | shd.heater (7 planks, cover 110°, heraldic) | 9 × 12 × 1 (+1 curve) | 0.56 × 0.75 | shield_l (forearm) |
| kite_shield | shd.tower today (no kite row), see §8 | 11 × 17 × 1 (+1 curve) | 0.69 × 1.06 | shield_l (forearm) |

Sanity checks:
- The arming sword is about half the body's height (a real 0.9 m sword is about 51 % of a 1.75 m man), against today's 80 %.
- With the shoulder-to-fist distance of 6.25 vox (0.39 m), the arming sword's tip is 0.39 + 11.5/16 = 1.11 m from the shoulder; weapons.json gives reach 0.95. The rule in parts.json makes reach_m the weapon's own length, not shoulder-to-tip, so the two agree by construction. The live valley hit cone (`reach_m + 1.15`, §1.6) is the Combat track's to keep or change.
- The heater fits between the shoulder (y 17.75) and the knee (y 5) when strapped on the forearm (§5.2). The kite reaches from the chin to the shin, which is what a 160° plantable shield should look like.
- Polearms at 100–108 % of body height and the lucerne at 92 % are within what period sources show for spears and pole-hammers against a 1.7 m man (110–125 %), shortened slightly for the short Barony-style figure.

### 4.4 Grids

#### 4.4.1 arming_sword

14 rows (0.875 m). Blade 3 wide, 1 thick, fullered (`fullered` profile; precision ≥ 0.75 or it falls back to `straight_taper` without the F column). Bar guard, 5 span, 2 thick. Wheel pommel, 2 thick.

```
      y: 01234
z13      ..E..    tip
z12      .ES..
z11      .ESs.
z10      .EFs.
z09      .EFs.
z08      .EFs.
z07      .EFs.
z06      .EFs.
z05      .ESs.    ricasso      <- Base (z 5.0)
z04      BBBBB    bar guard
z03      ..L..
z02      ..l..    <- pivot z 2.5 (fist centre, weapon_r)
z01      ..L..
z00      .bBb.    wheel pommel
                                <- Tip at z 14.0
```
Materials: blade tier ramp; guard and pommel fitting ramp; leather wrap. Character: the plain soldier's sword; the one to compare everything else against.

#### 4.4.2 bastard_longsword

17 rows (1.06 m). Hand-and-a-half grip of 5 rows; the right hand under the guard, the left hand low on the grip and partly on the pommel. Crescent guard (ends turn +1 z toward the blade), span 7. Wheel pommel with a dark centre.

```
      y: 0123456
z16      ...E...    tip
z15      ..ES...
z14      ..ESs..
z13      ..EFs..
z12      ..EFs..
z11      ..EFs..
z10      ..EFs..
z09      ..EFs..
z08      ..EFs..
z07      b.ESs.b    ricasso, guard ends curl up    <- Base (z 7.0)
z06      .BBBBB.    crescent guard
z05      ...L...
z04      ...l...    <- pivot z 4.5 (right fist, weapon_r)
z03      ...L...
z02      ...l...
z01      ...L...    <- GripL z 1.5 (left fist)
z00      ..bKb..    wheel pommel, blackened centre
                                                 <- Tip at z 17.0
```
Character: regal. The longsword is the knight's weapon; a masterwork_gilt one takes gold `B` and the maker's mark accent on the ricasso.

#### 4.4.3 falchion

14 rows (0.875 m). Single-edged; the edge steps out by one voxel at z 8 (the `curved` profile: "the edge row offsets −y by 1 vox every 5"), widening the blade toward the clipped point. Width stays at 3 (the one-handed cap). Short bar guard, disc pommel. The grip sits on the back line (axis column 3), so the blade hangs forward of the hand.

```
      y: 01234
z13      .EE..    clipped point: the back falls away
z12      .EsS.
z11      .EsS.
z10      .EsS.
z09      .EsS.
z08      .EsS.    edge steps out by 1
z07      ..ES.
z06      ..ES.
z05      ..ES.    <- Base (z 5.0)
z04      ..BBB    short bar guard (centred on column 3)
z03      ...L.
z02      ...l.    <- pivot z 2.5 (axis column 3)
z01      ...L.
z00      ..bBb    disc pommel
                  <- Tip at (y −2.5, z 14.0) relative to the axis
```
`Tip` moves −y by 2 vox (−0.125 m), as the smooth falchion's tip does (−0.06 m). Character: a brigand's or butcher's sword; heavy-ended and ugly in a good way.

#### 4.4.4 battle_axe

13 rows (0.81 m). One-handed bearded axe: the bit is 4 vox out on −y with a beard dropping 2 rows below the eye; a short poll on +y. Head 7 × 6, blackened cheeks with a bright bevelled edge (the "woodsman's axe gone to war" from the spike).

```
      y: 0123456
z12      EKK.K..    upper horn; socket cap
z11      EKKKKK.    cheek joins the eye; poll
z10      EKKKKKK    poll face
z09      EKKKKK.
z08      EK..W..    beard (open curve between beard and haft)
z07      E...W..    beard tip                  <- Base (z 7.0)
z06      ....W..
z05      ....w..
z04      ....W..
z03      ....L..
z02      ....l..    <- pivot z 2.5 (axis column 4)
z01      ....L..
z00      ...wWw.    swelled butt
                                               <- Tip at (y −4, z 13.0)
```
Head thickness (x): edge 1, cheeks 1, eye 3 (a ring round the haft).

#### 4.4.5 great_dane_axe

20 rows (1.25 m). Two-handed; a thin bright crescent bit 5 out on −y, 7 tall, with symmetric horns; no poll. Langets with a rivet below the head. Two wrapped hand positions.

```
      y: 012345
z19      EE...K    upper horn sweeps past the socket top
z18      ESs..K
z17      ESsKKK    neck to the eye
z16      ESsKKK
z15      ESsKKK
z14      ESs..K
z13      EE...K    lower horn (beard)       <- Base (z 13.0)
z12      .....K    langet
z11      .....o    langet rivet
z10      .....K    langet
z09      .....W
z08      .....L
z07      .....l    <- GripL z 7.5 (left fist)
z06      .....L
z05      .....w
z04      .....W
z03      .....L
z02      .....l    <- pivot z 2.5 (right fist, weapon_r; axis column 5)
z01      .....L
z00      .....K    iron butt ferrule
                                           <- Tip at (y −5, z 20.0)
```
Character: northern, wide and light; the dark-fantasy reaver's weapon. Bright `S`/`s` flats against the blackened socket.

#### 4.4.6 flanged_mace

12 rows (0.75 m). Head 5 × 5 × 4: seven flanges read in side view as three lit edges (the two side flanges and the one facing the viewer) with dark recesses between. All-iron haft (blackened), leather grip.

```
      y: 01234
z11      .sEs.    crown
z10      EsEsE    flanges
z09      EsEsE
z08      .EsE.    flanges taper into the collar   <- Base (z 8.0)
z07      .bBb.    collar ring
z06      ..K..
z05      ..K..
z04      ..K..
z03      ..L..
z02      ..l..    <- pivot z 2.5
z01      ..L..
z00      .bBb.    knob pommel
                                                  <- Tip at z 12.0
```
Character: the town guard's and the priest's weapon; squat and serious.

#### 4.4.7 lucerne_warhammer

24 rows (1.5 m). Pole-hammer: a top spike, a four-prong hammer crown on −y (prongs at x 0 and 2, z 18 and 20; the side view shows the near pair), a down-curving beak on +y. Langets with a rivet. Butt spike.

```
      y: 0123456
z23      ...E...    top spike point
z22      ...S...
z21      ..sSs..    spike root
z20      EKKKKK.    upper prongs; beak root
z19      .KKKKKs    hammer body; beak runs out
z18      EKKK..E    lower prongs; beak point turns down   <- Base (z 18.0)
z17      ...K...    socket
z16      ...K...
z15      ...K...
z14      ...K...    langet
z13      ...o...    langet rivet
z12      ...K...    langet
z11      ...W...
z10      ...L...
z09      ...l...    <- GripL z 9.5 (left fist)
z08      ...L...
z07      ...W...
z06      ...w...
z05      ...W...
z04      ...L...
z03      ...l...    <- pivot z 3.5 (right fist; axis column 3)
z02      ...L...
z01      ...K...    butt spike
z00      ...E...
                                                         <- Tip at z 24.0 (spike)
```
`Base`/`Tip` cover the hammer and spike (z 18 → 24). Character: the most "dark fantasy" of the set: black iron, a cruel beak, a bright spike point.

#### 4.4.8 ash_spear

26 rows (1.625 m, the body's height). Leaf head 3 wide with a dark midrib; iron socket; a brass binding ring; cord wraps at the hand positions; iron butt ferrule.

```
      y: 012
z25      .E.    point
z24      EFE
z23      EFE
z22      EFE
z21      .s.    neck            <- Base (z 21.0)
z20      .K.    socket
z19      .K.
z18      .b.    binding ring
z17      .W.
 ...     .W.    (ash, rows 11-17; grain shade every 5th row)
z11      .W.
z10      .R.
z09      .R.    <- GripL z 9.5
z08      .R.
z07      .W.
 ...     .W.    (rows 5-7)
z04      .R.
z03      .R.    <- pivot z 3.5 (rear fist, weapon_r)
z02      .R.
z01      .W.
z00      .K.    butt ferrule
                <- Tip at z 26.0
```
Character: the villager's war weapon; plain ash, regional binding colours (madder or woad cord by culture).

#### 4.4.9 halberd

28 rows (1.75 m). Top spike, an axe blade 4 out on −y with a rising top horn and a cut-back lower corner, a fluke on +y hooking down, langets.

```
      y: 0123456
z27      ....E..    top spike point
z26      ....S..
z25      ....S..
z24      E...S..    axe top horn rises at the edge
z23      ESsKKKK    blade; fluke root runs out
z22      ESsKK.K    fluke
z21      ESsKK.E    fluke point hooks down
z20      ESsKK..
z19      .EsKK..    lower corner cut back        <- Base (z 19.0)
z18      ....K..    socket
z17      ....K..
z16      ....K..    langet
z15      ....o..    langet rivet
z14      ....K..    langet
z13      ....W..
z12      ....W..
z11      ....L..
z10      ....l..    <- GripL z 10.5 (left fist)
z09      ....L..
z08      ....W..
 ...     ....W..    (rows 5-7)
z04      ....L..
z03      ....l..    <- pivot z 3.5 (right fist; axis column 4)
z02      ....L..
z01      ....W..
z00      ....K..    butt cap
                                                  <- Tip at z 28.0 (spike)
```
Character: town-guard and gate-warden; regal when the tier is gilt (gold langets).

#### 4.4.10 rondel_dagger

8 rows plus a 1/32 point (0.53 m). Rondel discs at guard and pommel (3 × 3 in y × x), a needle blade 1 wide, 1 thick, and a 1/32 point (one sub-voxel, 1/32 × 1/32 × 1/32 m) on the tip.

```
      y: 012
z08      .:.    1/32 trim point (half a voxel long)
z07      .E.
z06      .E.
z05      .S.    blade root          <- Base (z 5.0)
z04      BKB    rondel guard disc
z03      .L.
z02      .l.    <- pivot z 2.5
z01      .L.
z00      BKB    rondel pommel disc
                                    <- Tip at z 8.5
```
Character: the assassin's and the cultist's tool; small, mean, blackened discs.

#### 4.4.11 recurve_bow

18 rows tall (1.125 m). Yew limbs, a leather grip, horn tips recurved toward −y, the string as a 1/32 trim line at column 5 (a 1 × 1 × 30 sub-voxel volume at 1/32 m from nock to nock). Brace height (grip back to string) 3 vox = 0.19 m.

```
      y: 012345
z17      ...HH.    horn tip, recurved toward −y
z16      ....YH    nock (string tied at column 5)
z15      ....Y:
z14      ...Yy:
z13      ...Y.:
z12      ..Yy.:
z11      ..Y..:
z10      .yY..:    arrow rest on column 1
z09      .LL..:    grip
z08      .LL..:    <- pivot z 9.0 (between rows 8 and 9, weapon_l)
z07      .yY..:
z06      ..Y..:
z05      ..Yy.:
z04      ...Y.:
z03      ...Yy:
z02      ....Y:
z01      ....YH    nock
z00      ...HH.    horn tip
```
Bow volume axes are not the blade convention: volume +z runs up the limb and +y points at the archer. The mount (§5.4) rotates it so the limbs stand vertical in the left fist. Draw: three authored frames (rest, half, full) swapped by draw fraction; at full draw the tips move +1 y and the string trim becomes two segments meeting at `StringNock`. No smooth deformation. Arrow: 1 × 1 × 9 vox (0.56 m) at 1/16: head `E`, shaft `y`, fletching `madder` 3 wide in the last row.

#### 4.4.12 spell_staff

24 rows (1.5 m). A gnarled ash haft that drifts one column twice (whimsical, not cartoony: two knots, not a zigzag), cord wraps at the hands, a three-prong claw cage of blackened iron (gold on masterwork_gilt) holding a crystal with three glow voxels (the cap) down its front centre.

```
      y: 01234
z23      KK.KK    claw tips curl inward
z22      KC*CK    crystal top, glow
z21      KC*CK    glow
z20      KC*CK    glow                        <- Base (z 20.0)
z19      .KKK.    collar (gold ring on masterwork_gilt)
z18      ..W..
z17      .WW..    knot
z16      .W...
z15      .WW..    knot
z14      ..R..
z13      ..R..    <- GripL z 13.5 (block only)
z12      ..R..
z11      ..W..
z10      ..R..
z09      ..R..    <- pivot z 9.5 (right fist)
z08      ..R..
z07      ..W..
z06      ..WW.    knot
z05      ...W.
z04      ..WW.    knot
z03      ..W..
z02      ..W..
z01      ..b..    ring
z00      ..K..    iron ferrule
                                              <- Tip at z 24.0
```
Glow group by school: `glow.storm` (default), `glow.ember`, `glow.holy`, `glow.profane` (cultists). The third prong is on the far side (x 2, y 2). Held one-handed in `staff_channel`; the left hand casts free.

#### 4.4.13 buckler

7 × 7 front view, all steel: rolled rim (lit), dished blackened face, a plus-shaped boss proud +1 with a lit centre. A fist grip bar (1 × 3, `K`) behind the boss. Thickness 1, rim +1 to the front, boss +1.

```
      x: 0123456
y06      ..SSS..
y05      .SKKKS.
y04      SKKSKKS
y03      SKSESKS    <- ShieldCenter; pivot = grip bar behind it (weapon_l)
y02      SKKSKKS
y01      .SKKKS.
y00      ..SSS..
```

#### 4.4.14 heater_shield

9 wide × 12 tall (0.56 × 0.75 m). Seven board columns (the seven planks of `shd.heater`, visible as wood on the back face), a 1-vox rim, a painted field from the heraldry seed (two tinctures; example: madder field `r`, saffron pale `g`). The face is curved: the centre column stands +1 to the front of the edge columns.

```
      x: 012345678
y11      BBBBBBBBB    top rim
y10      BrrrgrrrB
y09      BrrrgrrrB
y08      BrrrgrrrB
y07      BrrrgrrrB    <- ShieldCenter (x 4, y 6.5)
y06      BrrrgrrrB
y05      BrrrgrrrB
y04      .BrrgrrB.
y03      .BrrgrrB.
y02      ..BrgrB..
y01      ...BgB...
y00      ....B....    point
```
Back face: board `wood.oak`, two enarmes (`L`): the forearm strap at y 9 and the hand grip at y 4 (positions in §5.2). Heraldry must read at 30 m (`shields.json` note): two tinctures only, the charge at least 1 vox wide.

#### 4.4.15 kite_shield

11 wide × 17 tall (0.69 × 1.06 m). Rounded top, long taper to a point; blackened rim; indigo field `n` with an undyed cross `u` (example tinctures). Curved like the heater.

```
      x: 0123456789A
y16      ...BBBBB...
y15      .BBnnnnnBB.
y14      BnnnnunnnnB
y13      BnnnnunnnnB
y12      BnnnnunnnnB
y11      BnuuuuuuunB    cross bar
y10      BnnnnunnnnB    <- ShieldCenter (x 5, y 9.5)
y09      BnnnnunnnnB
y08      .BnnnunnnB.
y07      .BnnnunnnB.
y06      ..BnnunnB..
y05      ..BnnunnB..
y04      ...BnunB...
y03      ...BnunB...
y02      ....BuB....
y01      ....BBB....
y00      .....B.....    point
```
Enarmes at y 12 (forearm strap) and y 7 (hand grip).

---

## 5. Sockets, grips and clearance

### 5.1 Bone-space transforms

All values in voxels relative to the named bone's joint, in that bone's local frame at rest (x toward the figure's left, y up, z forward). Multiply by S for metres. One table for every builder (`RigParts.villager`, `kit_figure`, `NpcAssembler`), replacing the three versions in §1.3.

| Socket | Bone | Origin (from joint) | Basis (weapon axes in bone space) | Holds |
|---|---|---|---|---|
| weapon_r | hand_r | (0, −1.5, 0): fist centre | identity: weapon +z = bone +z, −y edge = bone −y | every weapon in §4 except the bow |
| weapon_l | hand_l | (0, −1.5, 0) | identity | buckler; bow (with the bow basis below); a second one-handed weapon |
| shield_l (new) | lower_arm_l | heater: (+2.0, −2.5, 0); kite: (+2.0, −3.5, 0) | shield face normal = bone +x (outward); shield up = bone +y; shield across = bone z | heater, kite |
| (2H second hand) | – | the weapon's `GripL` marker | – | IK target for the left fist |
| (bow string hand) | – | the bow's `StringNock` marker | – | IK target for the right fist during `bow_draw` |

Notes:
- The fist centre is (0, −1.5, 0) from the wrist because the fist voxels are y 10–12 and the wrist joint is at y 13 (`villager_builder.gd`; `VillagerBodyBuilder` hand at wrist 13). The weapon's pivot (§4.3) lands there.
- **Shield on the forearm.** The forearm's outer face is at x 13 (left arm voxels x 11–12). The socket origin's x (+2.0 from the elbow joint, figure x 14) is the plane of the board's inner (back) face at its edge columns: 1 vox of air between forearm and board. The strap marker sits on the forearm's outer face. The curve (§4.4.14) brings the board's edge columns 1 vox nearer the body than the centre; keep the edge columns' inner face at x ≥ 14 too, so the centre column's inner face sits at x 15.
- **Heater placement.** Board centre at elbow + (2, −2.5, 0) puts the centre at figure (14, 12.5, 4) with the arm hanging: the board spans y 6.5–18.5 and z −0.5…8.5. Top at the shoulder, bottom above the knee.
- **Kite placement.** Centre lower by 1 (elbow + (2, −3.5, 0)): spans y 3–20 hanging; the point stays 3 vox above the ground in idle. **VERIFY IN LIVE PLAY** on slopes and stairs (G1 rises up to 4 per step).
- **Buckler** stays on the fist (`weapon_l`), boss forward, as `shields.json` describes it ("fist shield: punches").
- **Second hand.** `GripL` is forward of the pivot (+z) on axes, polearms and the staff, and behind it (−z) on the longsword, as the existing code assumes (`rig_actor.gd:775-779`). `reach()` solves to the fist point (its second segment includes hand and fist, `voxel_rig.gd`), so the target is `GripL` itself. **VERIFY IN LIVE PLAY** that the left fist closes on the grip and does not stop at the wrist.
- **Bow basis.** In `weapon_l`, the bow volume's +z (limb) maps to bone +y (up) and volume +y (string side) to bone −z (toward the archer). The arrow rest (volume column 1 at z 10) faces bone −x (the inside of the left hand).
- **Bow in the left hand.** The Camera/combat loadout path (`living_valley.gd:2401` today) must hold the bow on `weapon_l` and leave `weapon_r` empty for the string. `StringNock` at rest is volume (y 5, z 9); at full draw it is 8 vox behind the grip (the right fist at the jaw: shoulder-to-fist 6.25 plus the shoulder offset). **VERIFY IN LIVE PLAY.**
- **Staff.** `weapon_r` at pivot z 9.5: with the arm hanging, the butt is 9.5 vox below the fist (y ≈ 2, clear of the ground). In `staff_channel` the staff tilts forward with the right arm; the left hand is free.

### 5.2 Body clearance boxes

Boxes are the axis-aligned bounds of each bone's voxels after the gear layers, in that bone's frame. The clipping script computes them from the built volume (`VillagerBodyBuilder` body types change the torso width). Reference values for the 13-wide figure with no armour (figure frame, voxel extents):

| Box | Figure extents (x, y, z) | Relative to its joint |
|---|---|---|
| head | 3–10, 18–26, 0–7 | x ±3.5, y 0…+8, z ±3.5 |
| torso (arm height; the arms take columns 1 and 11) | 2–11, 11–18, 1–7 | x ±4.5, y 0…+7, z −2.5…+3.5 |
| hips | 1–12, 8–11, 1–7 | x ±5.5, y −1…+2, z −2.5…+3.5 |
| upper_arm_r / _l | 0–2 / 11–13, 15–18, 2–6 | x ±1, y −2…+1, z ±2 |
| lower_arm_r / _l (forearm) | 0–2 / 11–13, 13–15, 2–6 | x ±1, y −2…0, z ±2 |

Armour grows these by its proud voxels (§3.2): heavy kit torso front +2, back +1, head +1 all round, arms +1 on outer, front and back faces.

Weapon and shield boxes are oriented boxes in the item's frame, one per part, from the item's voxels: blade (or head), guard, grip and pommel; shields one box for the board. Reference sizes (y × x × z, vox): arming blade 3 × 1 × 9, guard 5 × 2 × 1, grip 1 × 1 × 3; great_dane head 6 × 3 × 7, haft 1 × 1 × 20; halberd head 7 × 3 × 9; heater board 9 × 2 × 12 (x × thick × y); kite 11 × 2 × 17; buckler 7 × 3 × 7.

### 5.3 Gate thresholds

From the handoff Gear gate:
- Deepest penetration of any weapon box into the forearm, upper arm, torso or head boxes: **≤ 1 voxel (0.0625 m)**, in every sampled frame.
- Shield box into the torso box: **0**.
- Not counted: the weapon against the hand that holds it, and the off-hand fist on its `GripL` (contact is the point).

### 5.4 Per-pose sampling

Ten frames per pose (t = 0, 1/9, …, 1 across the pose's timeline), every archetype that can enter the pose, with the light, medium and heavy kit bodies.

| Pose | Driven by | Items sampled |
|---|---|---|
| idle | `RigAnimator` idle breathing | all |
| walk | locomotion cycle, phase 0…0.9 | all |
| sprint | locomotion cycle, phase 0…0.9 | all |
| block | the FSM's block state: `shield_guard` when a shield is held, `blade_block` / `heavy_block` otherwise (requires the `_stance` change in §1.7 item 6) | all melee, all shields |
| parry | the FSM's parry state | 1H weapons, buckler, heater |
| bow draw | `bow_draw`, draw 0 → 1 | recurve_bow |
| staff cast | `staff_channel` | spell_staff |
| light swing | `blade_right_wind → mid → end` (1H); `heavy_right_*` (2H, polearm) | all melee |
| heavy swing | `blade_overhead_wind → mid → end`; `heavy_overhead_*` | all melee |

### 5.5 Sweep-check pseudo-GDScript

Not a script to create here; the Gear track writes it under `game/rig/tests/` (or `tools/` per repo convention) and makes it write a JSON report and a non-zero exit on failure.

```gdscript
# Gear clipping gate: sample poses, test OBBs, report the deepest penetration.
const S := 1.0 / 16.0
const POSES := [&"idle", &"walk", &"sprint", &"block", &"parry", &"bow_draw",
		&"staff_cast", &"light_swing", &"heavy_swing"]
const BODY_BOXES := [&"lower_arm_r", &"lower_arm_l", &"upper_arm_r", &"upper_arm_l", &"torso", &"head"]
const FRAMES := 10
const LIMIT_WEAPON := 1.0 * S
const LIMIT_SHIELD_TORSO := 0.0

func run(kits: Array, loadouts: Array) -> Dictionary:
	var worst := {}
	for kit in kits:                          # light, medium, heavy
		for lo in loadouts:                   # {archetype, shield_kind, tier}
			var actor := spawn_test_actor(kit, lo)          # scale 1.0, voxel gear
			var body := bone_boxes(actor.rig)                # AABB of each bone's voxels, bone space
			var items := item_boxes(actor)                   # per-part OBBs, item space
			for pose in POSES:
				if not pose_applies(pose, lo):
					continue
				for i in FRAMES:
					var t := float(i) / float(FRAMES - 1)
					drive_pose(actor, pose, t)               # RigAnimator + FSM state, then rig IK
					for it in items:
						for bone in BODY_BOXES:
							if it.holder_bone == bone:       # the holding hand is excluded by design
								continue
							var d := obb_penetration(world_obb(it), world_obb(body[bone]))
							var limit := LIMIT_SHIELD_TORSO if (it.is_shield and bone == &"torso") else LIMIT_WEAPON
							record(worst, kit, lo, pose, i, it.name, bone, d, d > limit + 1e-4)
			actor.free()
	return worst                                             # written to JSON; exit 1 if any fail

# Separating-axis test on two oriented boxes; returns 0 if separated,
# else the smallest overlap over the 15 axes (the depth to push them apart).
func obb_penetration(a: OBB, b: OBB) -> float:
	var axes := [a.x, a.y, a.z, b.x, b.y, b.z]
	for u in [a.x, a.y, a.z]:
		for v in [b.x, b.y, b.z]:
			var c := u.cross(v)
			if c.length_squared() > 1e-8:
				axes.append(c.normalized())
	var depth := INF
	for ax in axes:
		var ra := a.radius_on(ax)                            # sum |half_i * (axis_i . ax)|
		var rb := b.radius_on(ax)
		var dist := absf((b.center - a.center).dot(ax))
		var overlap := ra + rb - dist
		if overlap <= 0.0:
			return 0.0
		depth = minf(depth, overlap)
	return depth
```

The report lists, per (kit, loadout, pose), the worst frame, item part, body box and depth in voxels, and the overall pass/fail. Box sources are the built volumes, not the tables in §5.2, so body types and kits are covered.

### 5.6 Static estimate (not a measurement)

Python forward kinematics over the reference joints (`rig_parts.gd:180`), the pose keys in `rig_style_defaults.gd:87-155` and `_weapon_family_pose` (`rig_animator.gd:340-443`), YXZ Euler order, no hips offset, no IK, no protraction, the boxes in §5.2 (no armour), weapons as segments of radius 0.5 vox from the fist-centre socket. Depths in voxels. **All VERIFY IN LIVE PLAY**; the script in §5.5 replaces these numbers.

| Pose | Item | Today's mount / pose | Depth | With §5.1 mount / §5.7 pose rules |
|---|---|---|---|---|
| idle | heater | fist socket, face across the body | 2.3 into torso, 1.0 into left upper arm | forearm mount: 0 |
| shield_guard | heater | fist socket | 3.0 into torso | forearm mount: 0 |
| idle, walk ±22°, sprint ±45–50° | heater 9 × 12, kite 11 × 17 | – | – | forearm mount: 0 torso, 0 arms |
| shield_guard | buckler | fist socket | 0.8 into head | needs the hand_l yaw in `shield_guard` eased (−48° → about −30°) for a buckler; within the 1-vox weapon limit, not a shield-torso case |
| blade_ready, blade_carry, overhead_wind | arming 14 | fist-centre socket | 0 | 0 |
| blade_block | arming 14 | | 0.75 against the head | within limit |
| blade_right_end / blade_left_wind | arming 14 (old smooth sword: same) | pose puts the fist at about (6.8, 15.4, 6.3), inside the torso | 2.2 / 2.4 (pommel), 1.2 / 1.8 (blade root) | rule PR1 (§5.7) |
| blade_thrust_mid / _end | arming 14 | pommel behind the fist | 0.8 / 0.95 | within limit; marginal |
| heavy_ready | great_dane 20, halberd 28 | haft runs diagonally across the face | 2.1 into head | rule PR2 |
| heavy_block | great_dane 20 | | 1.6 into torso | rule PR2 |
| heavy_right_end / heavy_left_wind | great_dane 20, halberd 28 | fist inside the torso | 2.0 / 2.2 | rule PR1 |
| heavy_thrust_mid, heavy_shove_wind | great_dane 20 | | 1.2, 1.9 into torso | rule PR1 |

Two conclusions. The forearm mount alone removes every shield-torso hit in the estimate. The large weapon depths come from where the poses put the fist and the haft, not from weapon length: shortening the arming sword from 18 to 11.5 vox past the fist changes the cross-body depth by less than 0.1 vox.

### 5.7 Pose rules (Gear track; `rig_style_defaults.gd`, `rig_animator.gd`)

- **PR1.** In every key, the fist centre stays at least 2 vox outside the torso and hips boxes (with armour). Cross-body ends and winds get shoulder protraction (`reach()` already supports up to 4 vox, RIG.md) or the torso yaw does the travel instead of the arm.
- **PR2.** Two-handed ready and block keys hold the haft at least 2 vox in front of the face and chest: the haft crosses the body below the chin (y ≤ 16 where it passes x 3–10) or is angled up and out past the head's side (x ≤ 2 or x ≥ 11 at head height).
- **PR3.** Block uses `shield_guard` only when a shield is held (`rig_animator.gd:445`).
- **PR4.** The pommel counts as part of the weapon: wrist pitches of 80–100° (the `*_mid` and `*_end` keys) put it behind the fist; keep it out of the torso box too.

---

## 6. Hero versus villager height

### 6.1 The body at scale 1.0

| | vox | m | source |
|---|---|---|---|
| Hero, bare head | 26 | 1.625 | STYLE_RULES §1.3, `VillagerBodyBuilder` |
| Hero with open or great helm | 27 (28 with a crest) | 1.69 (1.75) | §3.2 P5 |
| Villagers | 25–28 | 1.6–1.75 | SCALE.md §0 (`scale_audit.gd people`) |
| Capsule | 26 (17 crouched), radius 4.5 | 1.625 | `rig_actor.gd:26-28` |
| First-person eye | 21.5 | 1.34 | SCALE.md §0, `player_controller.gd:37` |
| Shoulder | 17.75 | 1.11 | `villager_body_builder.gd:88` |
| Patron (inn) | ≈ 30.8 | ≈ 1.92 | `patron_builder.gd` (estimate; **VERIFY IN LIVE PLAY**) |

The hero is one of the villagers. Height and heroism are read through the camera, the gear and the props, not through scale.

### 6.2 Prop reference sizes (from code)

| Prop | Code | Size (vox) | m | Against the 26-vox body |
|---|---|---|---|---|
| Cottage door, v2 | `cottage_builder.gd:106` (`_door_top = 38`), anchors `h = _door_top − 6` (`:1062-1083`) | opening 32 tall × 12–14 wide | 2.0 × 0.75–0.875 | 6 vox above the head |
| Cottage door, reference | `cottage_builder.gd:59` (`_door_top = 32`) | 26 × 12 | 1.625 | head touches the head beam (SCALE.md §9 marks it under D1) |
| Inn bar counter (dungeon inn) | `dungeon_inn.gd:13-17` (`BAR_TOP := FY + 18`) | top surface 18 | 1.125 | at the shoulder line (17.75): too high, see §8 |
| Tavern bar (interior kit) | `furniture_ops.gd:892-906` (top y 12, footrail y 1–2) | top surface 13 | 0.81 | at the hips-torso line: right |
| Table | SCALE.md §6; `furniture_ops.gd:413-450` (`top_y := 11`) | top 12 | 0.75 | |
| Bench | `furniture_ops.gd:464-470` (plank at y 6) | seat 7 | 0.44 | SCALE.md seat 7 |
| Field fence | `region_structures.gd:273-296` (posts gy−2 … gy+14, rails at 6 and 11; gate posts to +18) | top 14 | 0.875 | lower chest |
| Window head | SCALE.md W1 | +25 (v2 lines 19 / 32) | 1.56 | above the eye |
| Lantern bottom | SCALE.md H4 | ≥ 32 | 2.0 | |

### 6.3 What the scale did to these

At 2.21 m the hero was taller than the v2 door (2.0 m), level with lantern bottoms, and its eye (1.83 m) looked over window heads. At 1.625 m every prop above reads as SCALE.md intends.

### 6.4 Requirements on the camera (for `docs/COMBAT_CONTROLS_AUDIT_SPEC.md`)

That spec owns the numbers (it proposes a 1.40 m third-person pivot, between the 1.34 m eye and the 1.625 m head top); these are the requirements from the gear side.

- **C1.** Third-person pivot height is retuned for a 1.625 m body; today's `tp_height = 1.62` (`living_valley.gd:1252`) was set for the stretched one. In the "hero beside a villager" capture, both heads sit at the same screen height within 2 % of frame height.
- **C2.** At the default third-person distance, with the hero standing 1 m in front of a v2 cottage door, the whole door frame (32 + head beam) and the hero's feet are in frame at default pitch. Height is read from the door.
- **C3.** First-person eye 21.5 ± 0.5 vox above the soles at scale 1.0.
- **C4.** First person shows the shield's edge in guard (the view model shows no shield today, `view_model.gd:338`). `WeaponKit.build_shield` returns a node the view model can draw at its 0.42 scale.
- **C5.** The hero is never framed against a bare horizon in the default exploration view: something with a known height (a door, fence, villager or tree trunk) is visible in at least 90 % of frames of the capture walk. **VERIFY IN LIVE PLAY.**

---

## 7. Performance, acceptance, captures

### 7.1 Draw calls

Counted from the node layout (not measured):

| Character | Today | Default path after this spec |
|---|---|---|
| Valley villager | 15 bone meshes | 15 (armour is inside the bone volumes) |
| RigActor NPC with Craft_* | 15 + 12 Craft_* = 27 | 15 |
| Valley hero with sword and heater | 15 + 12 + weapon (one per factory surface bucket) + shield (one per bucket) ≈ 30+ | 15 + 1 weapon + 1 shield = 17 |

A glow surface (staff crystal) adds one surface to the item's mesh. Shadow passes add more; count with `Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME`.

Against the 350 budget (60 FPS, 1 % lows, 1080p High): 17 per armed character means 10 armed characters in view cost 170 before the world. Recommended next step, in order of cost:
1. **Merge per character.** One `ArrayMesh` per character with a per-vertex bone index, driven by a `Skeleton3D` with rigid weights (one bone per vertex): 1 draw for the body + 1 per held item. `VoxelRig` is Gear-owned; `hold()`, `reach()` and sockets keep their API on top of the skeleton. **VERIFY IN LIVE PLAY** that Godot's skinning cost on the target machine stays under the draw-call saving.
2. **Distance tiers.** Beyond 35 m (the town square's far side), villagers swap to a merged static mesh of their current pose updated at 4 Hz; beyond 60 m, `MultiMeshInstance3D` buckets of shared pose meshes keyed by a deterministic look hash (crowds at a festival or a market). Held items under 1.5 vox on screen are dropped.
3. **Shared item meshes.** Weapons and shields are cached by (archetype, tier, condition bucket, heraldry seed), as CRAFTING.md §8 caches `ItemLook` plans by craft key.

### 7.2 Acceptance lines (match the handoff Gear gate)

Each line is checked by a script or a screenshot.

| ID | Line | Check |
|---|---|---|
| G-1 | No Craft_* `SurfaceTool` meshes on the default path. | Script: with `display.legacy_gear` false, spawn the valley hero, 10 valley villagers and one RigActor of each archetype; assert no descendant named `Craft_*`. |
| G-2 | No smooth weapon or shield meshes on the default path. | Script: every held item's root has meta `&"gear_voxel" == true` and no descendant mesh built by `WeaponMeshFactory`; grep the default path for `WeaponMeshFactory.build_` and list the remaining callers. |
| G-3 | Rig scale 1.0 on every axis. | Script: `rig.scale == Vector3.ONE` for the hero and every RigActor; `living_valley.gd` has no `rig.scale =` line. |
| G-4 | Clipping: 9 poses × 10 frames, weapon and shield boxes against forearm, upper arm, torso and head boxes; deepest weapon penetration ≤ 1 vox, shield into torso 0. | §5.5 script, JSON report, exit 0. |
| G-5 | One body for hero and villagers. | Script: the hero's rig is built by `NpcAssembler`/`VillagerBodyBuilder` and its bone meshes use the voxel-shader material. Screenshot: hero beside a villager. |
| G-6 | Heights: bare-head rig AABB height 26 ± 1 vox; with helm ≤ 28; first-person eye 21.5 ± 0.5. | Script. |
| G-7 | Palette: every figure volume ≤ 255 ids; every item volume ≤ 4 ramps + 1 accent and ≤ 3 glow voxels; no raw RGB. | Palette lint script. |
| G-8 | Weapon lengths equal `parts.json` `length_from_reach` within ±1 vox; markers `Base`, `Tip`, `BaseSocket`, `TipSocket` on every weapon, `GripL` on two-handed ones, `ShieldCenter` on shields, `StringNock` on the bow. | Script. |
| G-9 | `ViewModel.coverage()` ≤ 15 % for every weapon. | Script (`view_model.gd:624`). |
| G-10 | Draw calls: ≤ 17 per armed character on the default path; total ≤ 350 in the capture scenes at 1080p High. | `Performance` monitor in the capture runs. |
| G-11 | Captures in §7.3 exist in `docs/visual-audit/gear/before/` and `docs/visual-audit/gear/after/`. | File check. |

### 7.3 Required captures

Before (switch on, today's look) and after (default path), same camera and lighting, `docs/visual-audit/gear/before|after/`:
1. 8-angle turnaround (every 45°) in the light (bandit), medium (soldier) and heavy (knight) kits, with arming sword and heater.
2. Every archetype in idle and at the main attack's mid frame (12 weapons; buckler, heater and kite in `shield_guard`).
3. The hero beside a villager, side on, feet visible.
4. The hero in a v2 cottage doorway.
5. The hero at the inn counter (the dungeon inn bar, and a `tavern_bar_kegs` interior if the valley inn uses it).
6. One frame of each §5.4 pose that the §5.5 report lists as the worst for that pose, so the reviewer sees the deepest case.

### 7.4 Verify in live play

- Hero and villagers share one builder, palette and material; no visible shading difference side by side.
- Plate reads as metal only after the World track adds a dry METAL response (§3.4).
- Shield on the forearm: no clipping in walk, sprint, block and parry; the kite point never digs into slopes or stairs.
- The left fist closes on `GripL` for every two-handed weapon (not stopping at the wrist).
- The bow is in the left hand and the string comes back to the jaw at full draw.
- Cross-body swings after PR1 and two-handed ready after PR2 still read as powerful.
- Split tabard and hauberk skirts (P3) look like cloth, not like plates, in walk and sprint.
- Long cloaks clear the heels in sprint (P4).
- Heraldry on the heater and kite reads at 30 m.
- 1/32 trims (bowstring, dagger point) do not shimmer at distance.
- Camera: the C1–C5 requirements hold at default settings.
- Draw calls and the 1 % lows in the market and the inn with ten armed characters in view.

---

## 8. Disagreements and open items for other owners

| Item | Where | Proposal | Owner |
|---|---|---|---|
| lucerne_warhammer is a 2H pole-hammer mesh but maps to `wpn.blunt.warhammer` (1H, reach 0.8); the loadout controller's fallback says 2H, reach 1.25 (`weapon_loadout_controller.gd:53`), contradicting the data | `weapons.json`, `weapon_loadout_controller.gd:24` | Add `wpn.polearm.lucerne` (hands 2, reach 1.9, crush + pierce) to `weapons.json`; point the archetype at it | Gear (data row), Camera/combat (map) |
| kite_shield maps to `shd.tower`; there is no kite row | `shields.json`, controller `SHIELD_KIND_DEFAULT_ID` | Keep the mapping and draw the kite as the tower's look (§4.4.15), or add `shd.kite` between heater and tower | Gear |
| recurve_bow maps to `wpn.ranged.longbow` | controller line 28 | Keep; the bow grid is a recurve by look only | – |
| Bow held in the right (drawing) hand | `living_valley.gd:2401` | Bow on `weapon_l` (§5.1) | Gear (spawn/loadout in living_valley), Camera/combat (controller) |
| `parts.json` says x is "flat width"; for blades with the edge on −y, x is thickness | `data/crafting/parts.json` `conventions.axis` | Reword to "x = thickness (flat to flat)" | Crafting owner |
| Dungeon inn bar top at 18 vox, at the hero's shoulder; SCALE.md workbenches are 12–13 and the interior-kit bar is 13 | `dungeon_inn.gd:17` | Lower to 13–14 | World |
| No dry METAL response in the voxel shader | `voxel.gdshader:107-108` | DRY per-kind table | World |
| Block always uses `shield_guard` | `rig_animator.gd:445` | PR3 | Gear |
| `display.legacy_gear` needs a row in `data/config/client_prefs.json` | | One row, visual only | Lead assigns |

---

## 9. Decisions the local session makes in live play

1. Whether plate reads as metal with the World track's dry METAL values, or the blackened and bright ramps need more contrast.
2. The final third-person pivot height and distance (C1, C2), with the Camera track.
3. Whether the forearm shield offsets (heater (+2, −2.5, 0), kite (+2, −3.5, 0)) look strapped-on or floating; ±0.5 vox is the expected adjustment.
4. Whether the PR1 and PR2 pose changes keep the swings' weight, or the clearance limit needs protraction instead of repositioning.
5. Long cloak (to ty−3) or short cloak (to ty+2) as the default for the bandit and cultist kits (P4).
6. Whether the falchion's clipped point and the staff's knots read as intended at gameplay distance, and whether the lucerne's beak reads at 10 m.
7. Whether to take the rigid-skinned single-mesh step (§7.1) now or after measuring the 17-draw version.
