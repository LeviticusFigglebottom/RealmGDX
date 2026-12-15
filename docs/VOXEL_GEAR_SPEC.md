# Voxel Gear Spec (Package B)

*Status: revision 2, 2026-12-15, as built on `claude/overhaul-gear` and measured in the live game (Godot 4.8-beta5, Forward+). Revision 1 (2026-12-14) was a design draft written without running anything; §0 lists what the baseline and the build changed. Sections marked "as built" describe code that exists and passed its gate. Sections marked "design, not built" are still plans. The numbers in §5.6 are the draft's static estimate and are superseded by the probe (`game/tests/overhaul_checks/gear_clearance_probe.gd`).*

Scope: the hero's body, armour and clothing layers, the 12 weapon archetypes and 3 shield kinds, how they attach to the rig, how clipping is checked, and how the hero's size is read against villagers and props. It extends `docs/STYLE_RULES.md` (§1.2–1.3 proportions, §3 palette, §4 depth rules), `docs/CRAFTING.md` §8 and `data/crafting/parts.json` (voxel item conventions), `docs/RIG.md` and `docs/SCALE.md`. Where this spec and those documents disagree, §8 lists the disagreement and who resolves it.

Owner (from the handoff): the Gear track owns `game/rig/**` (except the camera code in `view_model.gd`), `game/world/{villager_builder,character_kit,patron_builder}.gd`, `game/combat/{weapon_mesh_factory,weapon_kit}.gd`, `data/combat/{weapons,shields,gear_materials,armour_pieces}.json`, and the player spawn and loadout functions in `game/scenes/valley/living_valley.gd`. The World track owns `game/shaders/voxel.gdshader`. The Camera/combat track owns the camera code in `view_model.gd`, `weapon_loadout_controller.gd`, the action FSM and the hit sweeper. Where a change here needs a file another track owns, this spec states it as a requirement on that track.

Units: 1 voxel = 1/16 m = 0.0625 m ("vox"). Figure coordinates are the reference villager's (`villager_builder.gd`, STYLE_RULES §1.3): x across (x = 0 is the figure's right side), y up from the soles, z front-to-back with the face toward +z. `VillagerBodyBuilder` uses the same coordinates shifted by `(OX, 0, OZ) = (1, 0, 3)` in its grid (`game/people/villagers/villager_body_builder.gd:22-23`); this spec quotes un-shifted figure coordinates unless it says "grid".

---

## 0. Revision 2: what the baseline and the build changed

The Phase 0 baseline (`docs/visual-audit/BASELINE.md`) measured 28 clipping item/bone pairs (deepest 4.0 voxels), 15 smooth gear meshes, 12 Craft_* overlays, and a hero of 29 visible meshes costing 165 draw calls with shadows. That moved four things in this spec:

| Draft said | Baseline or build showed | Revision |
|---|---|---|
| 17 draws per armed character is acceptable; merging is a later step (§7.1) | Each shadow cascade a mesh falls in adds a call: 15 limb meshes cost about 75 calls, not 15 | Single-draw rigs are required now (decision G-1): one baked mesh and one material per character, one more per held item. Built (§7.1). |
| Poses are Euler keys with protraction added where they clip (§5.7) | 28 pairs clipped; Euler keys cannot be blended without passing through the body | Stances and swings are authored as fist targets and solved by IK every frame (§5.7). Built. |
| Armour comes from `armour_pieces.json` look blocks through `VillagerBodyBuilder` (§3.3) | The hero needed armour before that data pass exists | `GearLayers` builds three hero kits in code on the reference villager body (§3.5). The data-driven layer system (§3.2–3.4) stays the design for NPC kits and is not built. |
| ASCII grids in this file are the sculpts (§4.4) | The grids were re-sculpted against renders | The grids live in `data/combat/voxel_gear_grids.json` and are checked and exported by `tools/gear_grids/gear_grids.py`. §4.4 now points there. |

Status by section: §1 is the audit of the old pipeline (history; that code is deleted). §2 done. §3.1 and §3.5 as built; §3.2–3.4 design, not built. §4 as built. §5.1–5.3 and §5.7 as built; §5.4–5.6 are the draft's plan, replaced by the probe. §6 as built (scale 1.0); the camera requirements in §6.4 are the Camera track's. §7 measured. §9 decided.

---

## 1. Audit of the old pipeline (history)

*Everything in this section describes the code as it was at the baseline. It is kept as the record of why the change was made. The Craft_* overlays, the smooth smithy and the 1.26 / 1.36 scale are deleted.*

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

## 2. Retirement (done)

The old path was kept behind a static switch (`VoxelRig.legacy_gear`, standing in for the planned `display.legacy_gear` preference) while the replacement was built, and deleted in commit `c64ee24` once `gear_clearance` passed. There is no switch now and no preference row is needed.

Deleted:
- `rig_parts.gd`: every Craft_* builder (`_villager_craft_profile`, `_archetype_craft_profile`, `craft_material`, the loft and bevel mesh builders, about 400 lines) and the `craft_profile` keys.
- `weapon_mesh_factory.gd`: the smooth smithy (12 `_forge_*` weapons, the bow and staff rigs, 3 shields, about 1,400 lines). The file keeps the archetype catalogue and id mapping, and `build_weapon` / `build_shield` now return voxel gear from `VoxelGear`.
- `living_valley.gd`: the `rig.scale = Vector3(1.26, 1.36, 1.26)` line and the plain-villager hero body.
- `rig_animator.gd` and `rig_style_defaults.gd`: the Euler stance code and the 28 Euler swing keys.

Left behind on purpose, for other tracks to remove (`requests/gear.md`):
- `RigParts.apply_visual_craft`, `set_craft_layers`, `get_craft_meshes`, `clear_craft_caches` are empty functions, because `rig_actor.gd:181`, `player_controller.gd:197` and one test still call them.
- `WeaponMeshFactory._make_buckets`, `_commit_buckets`, `_add_loft`, `_add_bevel_box`, `_ellipse_ring` and the triplanar weapon material stay because `ranged_arrow_projectile.gd` builds its ember and tracer effects with them. They build effects, not gear.

Tests that asserted the old look now assert the new one: `test_overhaul_p5_locomotion.gd` P5-05A (no Craft_* node, one skin mesh, scale `Vector3.ONE`, three kits build), `test_overhaul_p6a_weapons.gd` (single surface, shared rig material, voxel markers), `test_rig.gd` death_respawn (closes the distance, see §4.3).

---

## 3. Voxel armour and clothing layers (1/16 m)

*§3.1 and §3.5 are as built. §3.2–3.4 are the design for data-driven NPC kits and are not built: `GearLayers` writes the hero's kits in code and keeps rules P1–P3 and P5.*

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

### 3.5 Kits (as built)

`game/rig/gear/gear_layers.gd` (`GearLayers`). `hero_desc(kit)` returns a rig description for the reference villager body wearing the kit; `kit_for_slot(slot)` / `set_kit_for_slot(slot, kit)` hold the choice per player slot (default `soldier`). A kit either repaints the body's own voxels (mail, a surcoat, bracers: 0 proud) or adds voxels one layer proud of it in a second padded volume, each tagged with the bone it rides on. Both volumes are split per bone and baked into the one rig mesh, so armour costs no draw.

Rules every kit keeps: **L1** nothing smooth, every face on the voxel grid in its bone's frame. **L2** an added voxel never sits against another bone's voxels (rule P1). **L3** added shells are one voxel thick. **L4** helms are painted on the head, not built round it: the head stays the villagers' size (the kettle hat's brim made the hero's head 9 wide and 11 tall, which read as a toy), and the face stays readable in every kit but the knight's closed visor.

| Kit | Pieces | Palette groups | Triangles (all of the built rig's meshes, feel pass count) |
|---|---|---|---|
| traveller | undyed wool, an oiled leather jerkin laced down the front, leather bracers, a woad mantle on the shoulders with its hood rolled behind the neck, hide boots; bare head and hands | `gear_undyed`, `gear_leather`, `gear_hide`, `gear_woad`, `gear_hose`, `gear_iron` (buckle) | 6,704 |
| **soldier** (default) | quilted gambeson sleeves, a mail collar and shoulder, a short madder surcoat with a darker hem and a three-voxel undyed chevron on the left breast, leather gloves and boots, a belt with an iron buckle, iron spaulders, a nasal helm over a mail coif painted on the head (no added height) | `gear_undyed`, `gear_mail`, `gear_madder`, `gear_iron`, `gear_leather`, `gear_hose`, `gear_bone` | 6,848 |
| knight | plate drawn plate by plate (sabaton, greave, poleyn, cuisse, two fauld lames, plackart, breastplate with a lit ridge, rerebrace, couter, vambrace, gauntlet), each with a lit top edge, a flat face and a dark line where the next plate starts; mail at the throat; two-lame spaulders; a bascinet with the visor down, a dark sight, two breaths and a latten brow band | `gear_iron`, `gear_mail`, `gear_dark`, `gear_latten`, `gear_leather` | 6,880 |

People's kits (`NPC_KITS`, put on by `NpcAssembler.build_rig_desc` through `GearLayers.dress_npc`; `npc_kit_for(look)` picks by role, or the person names one with `gear_kit`):

| Kit | Who | Pieces |
|---|---|---|
| watch | role `guard`, wealth poor or common | the culture's own tabard and hat, repainted in the worn ramp of the same hue; quilted undyed sleeves and flanks; a mail collar and coif under the helmet; leather gloves and boots; iron spaulders |
| sergeant | role `guard`, wealthy or noble (the duelist) | the toned tabard over a full mail shirt, iron bracers and shin plates, two-lame spaulders, mail coif |
| outlaw | role `bandit`, `outlaw`, `brigand`, or `gear_kit = &"outlaw"` | a hide jack with dark seams over rag sleeves, hide bracers, a rope belt, one rusted spaulder on the left shoulder, a kerchief over the mouth |

Everyone else wears what their culture's dress table gives them: a baker in mail would be wrong. Inn patrons (`RigParts.patron`, `PatronBuilder`) are seated capsule-kit figures, not `VillagerBodyBuilder` bodies; `GearLayers` works on that body only, so patrons are unchanged (see section 8).

Palette budget: the hero's palette is his own (all 15 `gear_*` ramps, 57 entries). The villagers' shared palette had 24 free entries, so the people's kits register five ramps (`gear_iron`, `gear_mail`, `gear_madder`, `gear_woad`, `gear_undyed`: 21 entries, 3 left) and borrow the rest from ramps the villagers already carry (`GearLayers.NPC_BORROW`).

Tone (feel pass): every ramp is a dull, road-worn material, authored dark and grey because the valley's noon sun lifts a mid tone by about 40 %. Heraldry is a badge of three voxels on the soldier and five on his shield, not a field. Nothing is speckled: a repaint keeps the form shade the body's builder gave each voxel (lit front, shadowed flanks and undersides); mail is shaded by row, plate by plate. The knight is where the regal side shows, and it shows as clean plate and one latten band. Nothing glows.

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

### 4.3 Size table (as built)

Generated from `data/combat/voxel_gear_volumes.json`. Body for comparison: 26 vox (1.625 m). "Rear fist" is the z of the fist that holds the weapon's origin (the right hand); on two-handed weapons the left hand is the forward one (rule PR5, §5.7), so the longsword, whose grid marks `GripL` on the pommel side, is held with the two swapped.

| Archetype | Length vox (m) | % of body | Rear fist z | Forward hand (from rear fist) | Base → Tip (from rear fist, vox) | Tip reach from fist (m) | Socket |
|---|---|---|---|---|---|---|---|
| arming_sword | 14 (0.875) | 54 % | 2.5 | – | +2.5 → +11.5 | 0.72 | weapon_r |
| bastard_longsword | 17 (1.06) | 65 % | 1.5 | +3 | +5.5 → +15.5 | 0.97 | weapon_r |
| falchion | 14 (0.875) | 54 % | 2.5 | – | +2.5 → +11.5 | 0.72 | weapon_r |
| battle_axe | 13 (0.812) | 50 % | 2.5 | – | +4.5 → +10.5 | 0.66 | weapon_r |
| great_dane_axe | 20 (1.25) | 77 % | 2.5 | +5 | +9.5 → +17.5 | 1.09 | weapon_r |
| flanged_mace | 12 (0.75) | 46 % | 2.5 | – | +5.5 → +9.5 | 0.59 | weapon_r |
| lucerne_warhammer | 24 (1.5) | 92 % | 3.5 | +6 | +14.5 → +20.5 | 1.28 | weapon_r |
| ash_spear | 26 (1.62) | 100 % | 3.5 | +6 | +16.5 → +22.5 | 1.41 | weapon_r |
| halberd | 28 (1.75) | 108 % | 3.5 | +7 | +15.5 → +24.5 | 1.53 | weapon_r |
| rondel_dagger | 9 (0.562) | 35 % | 2.5 | – | +2.5 → +6 | 0.38 | weapon_r |
| recurve_bow | 18 tall (1.12) | 69 % | grip 9 | string (`StringNock`) | – | – | weapon_l |
| spell_staff | 24 (1.5) | 92 % | 9.5 | +4 | +10.5 → +14.5 | 0.91 | weapon_r |

Shields:

| Kind | Size w × h × depth (vox) | m | Mount |
|---|---|---|---|
| buckler | 7 × 7 × 4 (boss and grip bar included) | 0.44 round | `weapon_l` (the fist) |
| heater_shield | 9 × 12 × 3 | 0.56 × 0.75 | `shield_l` (the forearm) |
| kite_shield | 11 × 17 × 4 | 0.69 × 1.06 | `shield_l` (the forearm) |

Changes from the draft's table: the falchion's `Tip` is on the clipped point (column 0); the Dane axe's `Base` is at z 12 and the spear's at z 20 (the hitting segment is the head, not the haft); the shields have real depth (3–4) instead of a 1-voxel board.

**Reach is shorter than the old smooth gear, and combat numbers were tuned for the old gear.** Measured in `test_rig.gd`: the old Dane axe struck a dummy 1.88 m away; the voxel one reaches about 1.3 m (fist reach 0.4 m + 1.09 m to the tip, less the swing's arc). A heavy hit knocks a target back about 0.7 m, so a second heavy from the same spot now misses and the fighter has to step in. The old arming sword's `Tip` was 1.125 m from the grip; the voxel one's is 0.72 m. Knockback, enemy attack ranges and the lunge on attacks belong to the Combat track and should be re-tuned to these lengths.

### 4.4 Grids (as built: the data file is the source)

The sculpts are layer grids in `data/combat/voxel_gear_grids.json` (12 weapons, 3 shields, the arrow), using the legend in §4.2. `tools/gear_grids/gear_grids.py check` validates them (palette roles, markers, sizes; 35 unit tests in `tools/gear_grids/tests/`), `export` writes `data/combat/voxel_gear_volumes.json`, which `VoxelGear` reads, and `render` draws previews. The ASCII grids that stood here in revision 1 were the first draft and were all re-sculpted; they are removed so that there is one source.

![steel tier](gear-grids/contact_sheet.png)
![masterwork gilt tier](gear-grids/contact_sheet_masterwork_gilt.png)

Per item, what the sculpt has to read as at gameplay distance:
- **arming_sword, bastard_longsword**: a straight blade with a lighter edge column and a darker fuller, a cross-guard wider than the fist, a wheel pommel. The longsword's grip takes two fists.
- **falchion**: single-edged, widening to a clipped point. The only blade with a `blade_cap` shade.
- **battle_axe, great_dane_axe**: a bearded head on one side of a wooden haft; the Dane axe's head is long and thin.
- **flanged_mace**: a 5 × 5 head of four flanges round a core.
- **lucerne_warhammer**: hammer face one way, beak the other, top spike. It has no row in `weapons.json` (§8).
- **ash_spear, halberd**: leaf head on a pale haft with a cord binding; the halberd adds an axe blade and a back hook.
- **rondel_dagger**: disc guard and pommel; a 1/32 m point (the only weapon trim).
- **recurve_bow**: three authored frames (rest, half, full draw) with a 1/32 m string, swapped by `BowRig.set_draw_amount`; the nocked arrow follows `StringNock`.
- **spell_staff**: knotted wood, a dark cage, a glow-voxel crystal that brightens with `StaffRig.set_charge_amount` (an instance shader parameter, so it stays one draw). The cage stays dark at the gilt tier.
- **buckler**: steel bowl with a boss, held by a bar behind it. **heater, kite**: oak boards with a steel rim, a field and a charge; `build_shield(kind, tier, heraldry_seed)` recolours field and charge from a tincture pair.

---

## 5. Sockets, grips and clearance

### 5.1 Bone-space transforms

**As built** (`voxel_rig.gd`, `voxel_gear.gd`): `weapon_r` and `weapon_l` are at the fist centre, wrist + (0, −1.5, 0) (`FIST_DROP`). `shield_l` is on `lower_arm_l` at elbow + (1.0, −1.0, 0) (`SHIELD_MOUNT`), the middle of the forearm's outer face, for both strapped shields; the shield's own origin is its strap point (`StrapCenter`), so the board sits against the forearm with no gap to tune. A held item carries a `gear_mount` meta naming the socket it belongs on, and `VoxelRig.hold` moves it there whatever hand slot it was given to: the bow goes to `weapon_l`, strapped shields to `shield_l`. The table and notes below are the draft; where they differ (the per-shield offsets), the constants above are what runs.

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

### 5.7 Pose rules and authoring (as built)

Files: `rig_pose_kit.gd` (`RigPoseKit`), `rig_stances.gd` (`RigStances`), `rig_animator.gd`, `voxel_rig.gd`.

**Authoring.** A stance or a swing key is not bone angles. It is where each fist is and which way the weapon points, in the torso's frame in voxels (x toward the figure's left, y up, z forward): `{fist, fwd, up}` for a weapon hand, or `{wrist, out}` for a strapped shield arm, with optional `pole` (elbow side) and `shoulder` (roll) hints. `RigPoseKit.arm()` solves the two-bone arm analytically (upper arm 2, forearm 2, fist 1.5 below the wrist, up to 2.5 of shoulder protraction) into bone angles. Blending between keys happens on the targets (`RigPoseKit.mix`) and is solved every frame, so an in-between frame is a reachable arm position and never a straight line through the chest. Euler blending was what clipped at the baseline.

**Stances** (`RigStances.STANCES`, each with rest, ready and block): `blade_1h` (low guard, point up and forward, fist beside the hip), `shield_guard` (shield strapped to the forearm, quartered to the front-left, board clear of the torso), `blade_2h` (longsword across the body below the chin), `heavy_2h` and `polearm` (port arms and a levelled haft, both fists on it), `dagger`, `staff_channel` (staff upright in the right hand, cast forward), `bow_draw` (bow arm out to the left side, string to the jaw).

**Second hand.** A pose carries `gear_ik`: x > 0.5 puts the left fist on the weapon's `GripL`, sliding it along the haft toward the rear hand until it can reach (never closer than 2.5 vox); y is the bow's draw, which moves the right fist to `StringNock`. While a pose carries `gear_ik`, outside calls to `VoxelRig.reach()` are ignored.

Rules:
- **PR1.** In every key the fist centre stays at least 2 vox outside the torso and hips boxes. Cross-body travel comes from torso and hips yaw, not from the arm crossing the chest.
- **PR2.** Two-handed ready and block keys hold the haft in front of the chest and below the chin, or up and out past the side of the head. The haft never crosses the face.
- **PR3.** The block pose is `shield_guard` only when a shield is held and raised; without a shield the weapon's own block is used.
- **PR4.** The pommel counts as part of the weapon and stays out of the torso box too.
- **PR5.** On a two-handed weapon the right hand is the rear hand and the left the forward one. With arms this short (5.5 vox shoulder to fist) that is the only grip in which both fists reach in every guard. A two-handed weapon cannot be pointed to the fighter's right or straight ahead of the right shoulder; heavy swings turn the hips and torso instead.
- **PR6.** A swing has to land where the fighter faces. Heavy overhead and thrust keys keep the hips within 6° to 18° of square so the head comes down the centre line; the side cut enters at chest height. A one-handed cut follows the eyes down: looking below the horizon rotates the arc about the shoulder by 0.22 of the pitch (20° at most), so a cut aimed at the feet hits a leg.

Measured by the probe (2,025 rows: 15 items, 9 scenarios, every bone): deepest penetration 1.0 vox, 0 pairs past the limit, 0 shield-against-torso pairs. The margin is exactly the limit, so any change to a key needs a probe run.

### 5.9 First-person framing (as built in the feel pass)

`game/rig/view_model.gd`. The view model is its own small rig in camera space: two forearms built from the hero's kit (so the sleeve and glove are the ones he wears), the held weapon under the right hand's socket, a strapped shield on the left forearm or a bow in the left hand. Poses are data, in anchor units where the visible region at depth 1 is |x| < 1.07, |y| < 0.60:

- `KIT_POSES[kit]` gives the right fist (`grip`) and the weapon's direction (`blade`) for `ready`, `block` and `lowered`; kits are `one_hand`, `shield`, `two_hand`, `polearm`, `staff`, `dagger`, `bow`, chosen by `ViewModel.kit_for(weapon, family, has_shield)` from the item's own `family` and `hands` meta.
- `OFF_POSES[kit]` gives the left fist, the hand's up (a shield's top edge, a bow's upper limb) and the way the forearm leaves it, for `shield`, `buckler`, `empty` and `bow` (`ready`, `drawn`).
- Both forearms come from shoulders below the bottom corners of the screen, so an arm always enters from the frame edge and never floats; the wrist is flexed 0.55 rad so the weapon is not a straight extension of the forearm.
- A two-handed weapon's left hand closes on its `GripL` marker. The bow's string hand goes to `StringNock` as the draw rises.
- Rules the frames keep: at rest everything but a staff head or a raised axe is in the lower third; the crosshair is never covered; a shield at rest shows its top edge at the bottom left and on guard rises to cover the lower left, below the crosshair.

Gate G-9 (7.2) measures every weapon. Frames: `docs/visual-audit/feel/after/13*.png`.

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

Measured in the feel pass (60 hearthfolk adults through `NpcAssembler.build_volume`, five roles, both sexes): bare height 25 voxels for 13 of them, 26 for 12, 27 for 17, 28 for 18; head 8 voxels for all; torso 9 wide for 17, 11 for 33, 13 for 10. The hero is 26 tall, head 8, torso 11: inside the villagers' range on every axis and at the mode for width, so his proportions are not changed. What made him read as a toy was on top of the body: the kettle hat's brim (head 9 wide and 11 tall), saturated dyes and per-voxel speckle. Those are gone (3.5).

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

### 7.1 Draw calls (measured)

`game/tools/visual_audit/draw_call_calibration.gd`, 1080p High, the valley at spawn, sun with four shadow splits:

| | Baseline | Now |
|---|---|---|
| Hero: visible mesh instances | 29 | 2 |
| Hero: draw calls with sun shadows | 165 | 20 |
| Hero: draw calls without sun shadows | 33 | 4 |
| Valley at spawn, hero shown | 624 | 255 |
| Valley at spawn, hero hidden | 459 | 235 |
| Valley at spawn, no sun shadow | 135 | 76 |

Remeasured at the end of the feel pass (same tool, same settings): hero 2 mesh instances; valley at spawn 232 with the hero, 216 without (the hero costs 16 calls), 72 with no sun shadow.

How it is drawn (`rig_bake.gd`, `voxel_rig.gd`, `rig_voxel.gdshader`): each bone still builds its own voxel mesh, kept hidden as the part's box for tools and the probe. `RigBake.merge` folds them into one `ArrayMesh` with one surface, each vertex weighted to one bone. A `RenderingServer` skeleton is filled from the bone nodes' transforms every frame, so the bone `Node3D` tree stays the source of truth: poses, sockets, hurtboxes and IK are unchanged and nothing imports an animation. Every rig and every held item uses the one `RigBake.material()` (surface kind and glow ride in vertex data), so a character is one draw and each held item one more. The local player is two draws: the parts hidden from the first-person camera (head, chest, arms) are on their own render layer and bake into a second skin.

Every valley villager and bandit is a `VoxelRig`, so they went from 15 draws to 1 each as well; that is most of the 459 → 235 drop with the hero hidden.

Still open for the crowd: distance tiers (a posed static mesh at 4 Hz past 35 m, `MultiMesh` buckets past 60 m). Not built; the valley at spawn is inside the 350 budget without them.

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
| G-9 | `ViewModel.coverage()` ≤ 15 % for every weapon. | Script (`game/rig/tests/test_viewmodel_coverage.gd`). |
| G-10 | Draw calls: ≤ 17 per armed character on the default path; total ≤ 350 in the capture scenes at 1080p High. | `Performance` monitor in the capture runs. |
| G-11 | Captures in §7.3 exist in `docs/visual-audit/gear/before/` and `docs/visual-audit/gear/after/`. | File check. |

Status of these lines on `claude/overhaul-gear`:

| ID | Status |
|---|---|
| G-1 | Pass. Probe: 0 Craft_* nodes. The builders are deleted. |
| G-2 | Pass. Probe: 0 smooth meshes; every held item has `gear_voxel`. |
| G-3 | Pass. `rig_scale` probe reads 1.0; the scale line is deleted. |
| G-4 | Pass. Deepest 1.0 vox, 0 shield-against-torso pairs. |
| G-5 | Part. The hero is the reference villager body (`VillagerBuilder`) in a `GearLayers` kit, drawn with the same rig shader as every other rig. He is not built by `NpcAssembler`; that file is not Gear's. |
| G-6 | Not scripted. The body is the 26-vox reference villager; helms are built to add one voxel (rule L3 allows two on a crown or brim). |
| G-7 | Pass for items (`gear_grids.py check`). Not scripted for figures. |
| G-8 | Pass for markers (`test_overhaul_p6a_weapons.gd`). Lengths follow §4.3. |
| G-9 | Pass (feel pass). `game/rig/tests/test_viewmodel_coverage.gd`: 12 archetypes, the four one-handed ones with and without the heater, ready and block frames (the bow: rest and full draw), 32 frames; worst 14.4 % (falchion and heater at rest), crosshair clear in all 32. The first build of the per-family poses measured 16.3 % for the halberd and the shield on guard; those frames were lowered. |
| G-10 | Pass: hero 2 instances, 20 calls with shadows; valley at spawn 255. |
| G-11 | Pass: `docs/visual-audit/gear/before/` and `after/`. |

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

## 9. Decisions (settled 2026-12-15)

1. **Metal.** Plate reads as metal with the rig shader's own METAL response (roughness 0.62, specular 0.32) and a darker steel ramp (`#5a626c` to `#9aa3ad`); it does not wait for a World-track change.
2. **Camera.** Not a Gear decision: the pivot height and distance for a 1.625 m hero are the Camera track's (request filed).
3. **Shield mount.** One mount for both strapped shields, elbow + (1.0, −1.0, 0), with the shield's origin on its strap point; no per-shield offset.
4. **Swing weight.** Clearance comes from repositioning (fist targets, hips and torso yaw), not from protraction alone; protraction is capped at 2.5 vox.
5. **Cloaks.** Short (to the hips) for every kit; no long cloak until a kit needs one.
6. **Readability.** The falchion's point, the staff's knots and the lucerne's beak read at gameplay distance in the turnarounds and are kept.
7. **Single mesh.** Taken now. Measured: 165 → 20 calls for the hero (§7.1).
8. **Grid.** 1/16 m everywhere; 1/32 m trim only on the bowstring and the dagger's point.
9. **Hero armour source.** Kits in code (`GearLayers`) now; the `armour_pieces.json` look blocks of §3.3 are deferred to the NPC kit pass.
10. **Two-handed grip.** Right hand rear, left hand forward, for every two-handed weapon (PR5).
11. **Bow hand.** The bow is always in the left hand; `VoxelRig.hold` enforces it from the item's `gear_mount`.
12. **Old path.** Deleted, with no switch left.

Feel pass (2026-12-15, `claude/overhaul-feel`), one line each:

13. **Tone.** Road-worn, natural-dyed ramps authored dark and grey (madder `#74352a` at its lightest, hose `#6b6252`); the saffron cross, brass edging and green hood are gone; no per-voxel speckle anywhere (3.5).
14. **Helms are painted on the head.** No brim, no added height: the soldier's nasal helm and the knight's bascinet keep the villagers' 8-voxel head.
15. **Heraldry is a badge.** Three undyed voxels on the soldier's breast, a five-voxel chevron on the heater; the shield's rim is blackened iron, not brass.
16. **Blades are dull.** Iron tier is the grey ramp with scaled fittings, steel a grey blade with tarnished-silver fittings; the lit edge is the only bright line.
17. **Proportions unchanged.** Measured against 60 villagers (6.1): the hero is inside their range on every axis.
18. **People's kits** (watch, sergeant, outlaw) are put on in `NpcAssembler.build_rig_desc`; a person's own dress is kept and only toned (bright dye ramps are mapped by hue to their worn ramp). Patrons are not `VillagerBodyBuilder` bodies and are unchanged.
19. **Villager palette.** Five gear ramps (21 entries) are registered in the shared palette, 252 of 255 used; the other kit colours borrow ramps the villagers already have.
20. **Rest pose.** One-handed ready is a low guard, blade down and forward; the bow rests below the chin, off the face from behind, and draws to the jaw.
21. **First person.** Per-family frames (5.9); G-9 measured (7.2).
22. **Dead code removed.** `RigParts.apply_visual_craft`, `set_craft_layers`, `get_craft_meshes`, `clear_craft_caches`, RigActor's own two-handed reach (the pose's `gear_ik` does it), and the factory's loft, bevel and triplanar-material code.
