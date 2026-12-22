# VILLAGERS — the M3 deterministic NPC assembler (contract + results)

Status: **spike complete (fix pass verified)**, 2026-12-11. Code: `spikes/villagers/` (self-contained Godot 4.8 project with `bin/`). Track: VILLAGERS (GAME_PLAN §4.11 & §6 M3: deterministic NPC assembler + 48-villager, family-row, and walk/sit pose contact sheets). Builds on `NpcLook`, `VoxelPalette`, `RigParts`, `VoxelRig`, `RigAnimator` (copied byte-identical from `game/` at `a3468d8`), `SCALE.md`, `STYLE_RULES.md` §1.3, §7.2, §9, §12 & §13, `CULTURES.md` §8, `SIM_CONTRACT.md` §6.2, `data/combat/hit_zones.json`, and `MULTIPLAYER_READY.md`.

## 1. Interface contract (other tracks code against this)

```gdscript
# spikes/villagers/villagers/npc_assembler.gd   class_name NpcAssembler
static func look_for(person: Dictionary, ctx: Dictionary = {}) -> NpcLook
static func spawn(look, parent: Node, opts: Dictionary = {}) -> Node3D
```

Additional helpers exposed for rig/test/integration callers:

```gdscript
static func build_rig_desc(look, debug: Dictionary = {}) -> Dictionary   # RigParts-compatible desc for VoxelRig.build()
static func build_volume(look, debug: Dictionary = {}) -> Dictionary     # {volume, bones, layers, builder, palette, hash, oob, held}
static func posture_pose(look) -> Dictionary                             # {bone: Vector3 radians} age + wound rest posture
static func apply_posture(anim_pose: Dictionary, look, sitting := false, seat_h_vox := 7.0) -> Dictionary
static func look_distance(a: NpcLook, b: NpcLook) -> float               # [0, 1] overall perceptual CIELAB + feature distance (JSON-RT safe)
static func family_distance(a: NpcLook, b: NpcLook) -> float             # [0, 1] heritable pigment + face + build distance (JSON-RT safe)

# spikes/villagers/villagers/culture_dress.gd   class_name CultureDress
static func set_dir(path: String) -> void                                # Optional data/cultures override (auto-resolves res://data/cultures, <exe>/data/cultures, res://../data/cultures)
static func people_cultures() -> Array[StringName]                       # Sorted list of all 10 `kind == "people"` cultures
static func resolve_id(spec: Variant) -> StringName                      # Rejects non-people & `_`-prefixed files, falls back to &"hearthfolk"
```

### 1.1 `person`: input descriptor for one NPC

No player singleton is read anywhere (`MULTIPLAYER_READY.md`). All randomness flows through counter-based named streams (`PlanRng`, full 64-bit seed folding into split-16-bit Murmur3 `fmix32` arithmetic) seeded solely by `person_seed` and `lineage_seed`. Full 64-bit `SIM_CONTRACT` `EntityId`s (bits 0..63) stay collision-free, `null` fields degrade cleanly with zero script errors, and identical inputs always produce byte-identical `NpcLook`, voxel volume, bone tags, held-item volume, and `VoxelRig` geometry across processes and dictionary key orders.

| key | type | default | used for |
|---|---|---|---|
| `person_seed` | `int` (full 64-bit) | `0` | Primary deterministic seed for individual choices (hairstyle, garments, props, expression, minor jitter). Aliases: `seed`, `id`. All 64 bits are mixed into `PlanRng`. |
| `lineage_seed` | `int` (full 64-bit) | `0` (falls back to `person_seed`) | Shared family seed (`NameRef.lineage_seed`, SIM_CONTRACT §6.1). Drives heritable traits: skin ramp, hair pigment, eye colour, nose, jaw, chin, brow, eye set, ears, freckles, build/height bias, and clan sett colours. |
| `culture` | `String \| StringName \| int` | `ctx.culture` else `&"hearthfolk"` | Human `kind == "people"` culture id from `data/cultures/*.json` (`canopy_kin`, `clanfolk`, `fenfolk`, `fjordfolk`, `forgefolk`, `hearthfolk`, `hedgefolk`, `imperial`, `steppe_riders`, `wellfolk`). Non-people files (`goblin_warren`), `_`-prefixed metadata (`_shared`, `_index`, ...), and unknown/`null` specs fall back safely to `&"hearthfolk"`. |
| `sex` | `String \| StringName \| int` | drawn from `person_seed` | `"m"` / `"f"` (aliases `"male"`, `"female"`, `0`/`1`). Affects build width bias, garment form (`dress`/`wrap_skirt`/`tunic`/`kilt`), hairstyle pool, beard eligibility, and culturally appropriate headwear. |
| `age_band` | `String \| StringName \| int` | `&"adult"` | `"child"` (0), `"youth"` (1), `"adult"` (2), `"elder"` (3). Sets human-scale height/width bounds (`SCALE.md`), greying/receding hair, wrinkles/rosy cheeks, child safety (`STYLE_RULES.md` §7.2: zero wounds, no beards/crowns/executioner garb/bare chests), and age posture. |
| `role` / `job` | `String \| StringName` | `&"commoner"` | Occupation (`farmer`, `smith`, `artisan`, `baker`, `innkeeper`, `merchant`, `guard`, `priest`, `healer`, `miner`, `hunter`, `fisher`, `woodcutter`, `bard`, `scholar`, `official`, `noble`, `ruler`, `beggar`, `executioner`, `herder`, `commoner`; `"role."` prefix stripped; aliases resolved). `noble`/`ruler` promote `"poor"`/`"common"` wealth to `"wealthy"` upfront so clothing and `recipe.wealth` stay consistent. |
| `wealth` | `String \| StringName \| int` | `ctx.wealth` else `&"common"` | `"poor"` (0), `"common"` (1), `"wealthy"` (2), `"noble"` (3). Selects culture `dress.tiers[tier]`, `accent_metal`, signature garment eligibility, rings/circlet, and patches. |
| `traits` | `Dictionary \| Array[int]` | culture `trait_means * 0.4` | The 8 SIM_CONTRACT §7.1 traits (`bold`, `kind`, `honest`, `greedy`, `pious`, `ambitious`, `loyal`, `hot`, range `-100..+100`). Drives facial expression (`smile`/`frown`/`grim`/`furrow`/`squint`) and trait tells (rings, purse, beads, dirk, rolled sleeves, brooch). |
| `wounds` | `int` (u16 bitmask) \| `Array` | `0` | SIM_CONTRACT §6.2 lasting-injury bitmask (`data/combat/hit_zones.json` bits `0..15`) or wound names (`face_scar`, `lost_eye`, `broken_nose`, `torn_ear`, `lost_fingers`, `broken_arm`, `lame_leg`, `broken_ribs`, `concussion`, `burn_scars`, `frostbite`, `chest_scar`, `lost_teeth`, `shaky_hands`, `brand`, `lost_hand`). All wounds suppressed on `child`; violent/mutilating marks suppressed when `ctx.gore == "off"`. |
| `condition` | `int` (`0..255`) \| `float` \| `String` | `255` | Garment/body wear (`255` = fresh; lower adds patches; strictly fractional floats in `(0.0, 1.0)` scale by `255`, while integer-valued floats like JSON-decoded `1.0` stay `1`; `"worn"`, `"ragged"`, `"sooty"`, `"injured"` accepted). |
| `epithets` / `deeds` | `int \| Array` | `0` | Deed/epithet count (drives Canopy Kin arm/face tattoo bands, `CULTURES.md` §8). |

### 1.2 `ctx`: settlement / world context (optional)

`{culture?: StringName, wealth?: StringName|int, variety?: float (0..2, default 1.0), gore?: "off"|"low"|"full" (default "low"), policies?: Array[StringName] (e.g. ["sumptuary"])}`.

- `variety == 0.0` suppresses per-`person_seed` randomization so identical `(lineage_seed, culture, sex, age_band, role, wealth, traits, wounds, condition)` descriptors yield one canonical template (`STYLE_RULES.md` §13).
- `gore == "off"` suppresses all violent/mutilating wound visuals (`scar`, `eyepatch`, `milky_eye`, `torn_ear`, `lost_fingers`, `burn`, `frostbite`, `chest_scar`, `lost_teeth`, `brand`, `lost_hand`, `hook`), retaining only non-gore posture/medical cues (`sling`, `bandage`, `lame_leg`, `broken_ribs`, `shaky_hands`, `crooked_nose`).

### 1.3 `look_for(person, ctx) -> NpcLook`

Returns a frozen, serialisable `NpcLook` (`archetype = &"villager"`, `kit = &"villagers"`, `seed = person_seed`) with:

- `body`: `{leg_h, torso_h, tw, belly, age_band, height_vox, width_vox, rel_h, rel_w}`
- `slots`: role -> curated `VillagerPalette` group (`skin`, `hair`, `eye`, `tunic`, `trous`, `boot`, `belt`, `accent`, plus optional `over`, `apron`, `hat`, `skirt`, `trim`, `sash`, `veil`, `beard`, `brow`; garment slots strictly `<= 6` per `STYLE_RULES.md` §9 N6 / §12 Lint 6)
- `face`: heritable geometry + expression + wounds (`skin_shift`, `hair_style`, `beard`, `nose`, `eyes`, `brow`, `brow_set`, `jaw`, `chin`, `ears`, `mouth`, `squint`, `freckles`, `rosy`, `wrinkles`, plus wound flags)
- `accessories`: `{garb, over, collar, sleeves, buckle, hat, veil, feather, crown, lamp, back, belt_items, chest, face_items, held, rings, beard_rings, tattoo, patches, soot}`
- `recipe`: metadata for serialization, posture, and metrics (`culture`, `sex`, `age_band`, `role`, `wealth`, `lineage_seed`, `has_lineage`, `wounds`, `condition`, `posture`, `rel_h`, `rel_w`)

Real JSON round-trips (`JSON.parse_string(JSON.stringify(look.to_dict())) -> NpcLook.from_dict()`) preserve identical volume/bone/held hashes (`48/48`) and exact `0.0000` `look_distance` and `family_distance`.

### 1.4 `spawn(look, parent, opts := {}) -> Node3D`

- Accepts `NpcLook` or `Dictionary` (`NpcLook.to_dict()` or raw `person` dict).
- Builds the figure with `VillagerBodyBuilder` on `VillagerPalette.shared()` (`231 / 255` entries; every shaded multi-entry ramp normalized strictly `lit -> dark` by sRGB luminance), splits voxels into the 15 `RigParts.BONES` using exact per-voxel bone tags (skirts/aprons/tabards/coat tails follow their legs; rigid back props live wholly on `torso` and belt props wholly on `hips`; long hair, veils, and beards stay wholly on `head` with `torso` clearance).
- Builds a `VoxelRig` (`Node3D`, origin between feet at `y = 0`, facing `+z`, 1 voxel = `1/16 m`), attaches `opts.mat` / `opts.glow` (recommended in `game/` so live world wetness/weather shader parameters drive the rig; falls back to shared `voxel.gdshader` / `voxel_glow.gdshader` materials), mounts any `held` item (`book`, `tablet`, `bowl`, `basket`, `sickle`) into the outer-front `weapon_r` socket, applies `posture_pose(look)`, attaches metadata (`look`, `rig_desc`, `posture_pose`, `voxel_hash`, `age_band`), and adds the rig to `parent`.
- `CultureDress` auto-resolves `res://data/cultures/`, `<exe>/data/cultures/`, and `res://../data/cultures/` (matching `game/core/data_root.gd`) and supports `CultureDress.set_dir(path)` for custom roots.

### 1.5 Example

```gdscript
var person := {
	person_seed = 4102,
	lineage_seed = 7701,
	culture = "fjordfolk",
	sex = "m",
	age_band = "adult",
	role = "smith",
	wealth = "common",
	traits = {bold = 50, kind = 10, honest = 30, hot = 20},
	wounds = (1 << 0) | (1 << 9), # face_scar + burn_scars
	condition = 210,
}
var ctx := {culture = "fjordfolk", wealth = "common", variety = 1.0, gore = "low"}
var look: NpcLook = NpcAssembler.look_for(person, ctx)
var rig: VoxelRig = NpcAssembler.spawn(look, parent_node)

# Drive with game/rig RigAnimator (walk or sit on a SCALE.md 7-voxel bench):
var anim := RigAnimator.new(load("res://rig/styles/default.tres"))
anim.speed = 1.7
rig.set_pose(NpcAssembler.apply_posture(anim.evaluate(dt), look, false))
# Seated on a 7-voxel bench:
# rig.set_pose(NpcAssembler.apply_posture(sit_anim.evaluate(dt), look, true, 7.0))
```

---

## 2. Human-scale bounds (`SCALE.md`)

1 voxel = `1/16 m` (`6.25 cm`). Reference standing adult in `SCALE.md` §0 is `25–28` voxels (`1.56–1.75 m`) with doorways `32` tall (`2.0 m`). Head height is `8` voxels on all bands, preserving Barony proportions (`head >= 28%` of bare height, `STYLE_RULES.md` §1.3 & §12 lint 6).

| Age band | Bare height (vox) | Metres | Body width w/ arms (vox) | Head ratio | Posture & cues |
|---|---|---|---|---|---|
| `child` | `20–22` | `1.25–1.38 m` | `11` (`0.69 m`) | `36.4–40.0%` | Lively upright (`-3°` torso), rosy cheeks, no beards/wounds/crowns/bare chests |
| `youth` | `23–25` | `1.44–1.56 m` | `11–13` (`0.69–0.81 m`) | `32.0–34.8%` | Upright (`-2°` torso), slim build, light stubble at most |
| `adult` | `25–28` | `1.56–1.75 m` | `11–15` (`0.69–0.94 m`) | `28.6–32.0%` | Neutral standing, culture girth (`tw` 9/11/13), optional belly |
| `elder` | `24–26` | `1.50–1.63 m` | `11–15` (`0.69–0.94 m`) | `30.8–33.3%` | Grounded standing legs (zero shin cracks), upper stoop (`+13°` torso, `-7°` head), wrinkles, grey/white hair |
| Hat headroom | `<= 32` total | `<= 2.00 m` | — | — | Fits `SCALE.md` D1/H1 `32`-voxel doors and ceilings |

---

## 3. Automated verification gates + negative controls

How to run (on a fresh checkout without `.godot/`, run the `--import` line once first so Godot builds the global class cache):

```powershell
# First-time class cache import on a fresh checkout (headless, exit code 0)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' --headless --path 'C:\Users\<user>\Documents\GitHub\RealmGDX\spikes\villagers' --import

# Automated gates (headless, ~33 s, exit code 0 = PASS)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' --headless --path 'C:\Users\<user>\Documents\GitHub\RealmGDX\spikes\villagers' --script res://tests/test_villagers.gd

# Contact sheets (windowed Forward+, writes spikes/villagers/results/*.png)
& 'C:\Users\<user>\Tools\godot-4.8-beta5\Godot_v4.8-beta5_win64_console.exe' --fixed-fps 30 --path 'C:\Users\<user>\Documents\GitHub\RealmGDX\spikes\villagers' --script res://tools/render_sheets.gd
```

Latest run (`test_villagers.gd`, `33245 ms`, `0` engine/script errors, **8/8 PASS**):

| Gate | Requirement | Measured result | Negative control | Status |
|---|---|---|---|---|
| `G1_determinism` | Identical JSON + voxel/bone/held hash, real `JSON.parse_string` round-trip (`hash` + `look_distance == 0`), held-item hashing, 64-bit `EntityId` collision resistance | `48/48` hash, `48/48` JSON, `48/48` JSON-RT hash, `48/48` JSON-RT `dist == 0`, `held_hash=true`, `u64=true` | `person_seed + 1` changed `48/48`; 32-bit mask collision `true` (**CAUGHT**) | **PASS** |
| `G2_geometry_style` | 627 figures (124 base + 3 regressions + 500 combinatorial stress): pal `<= 255` & monotonic lit->dark, `oob=0`, whole & per-bone `detached=0`, `head>=28%`, non-wall-eyed faces + recessed exec eye-holes, child safety, Hedgefolk no-iron, coat belly coverage, no orphaned veils, wound/mask/hood hygiene, N6 budget (`<= 6` garment slots, `<= 7` rendered mat+prop groups on roster) | `627 figs`, `pal=231/255 (mono=0)`, `det=0`, `bone_det=0`, `wall_eye=0`, `hedge_fe=0`, `belly=0`, `veil=0`, `wh=0`, `garment_slots<=6` (`mean=4.6`, `rendered_mat<=7`) | Floating voxel -> `det=1`; wall-eyed injection -> `true`; reversed ramp -> `mono_err` (**CAUGHT**) | **PASS** |
| `G3_distinctness_48` | 48-roster pairwise `min >= 0.16`, `mean >= 0.40`, full `10c/4a/4w/2s/>=15r` coverage + 48 same-culture Hearthfolk hamlet distinctness | 48-roster `min=0.288` (pair `13,41`), `mean=0.583`; Hearthfolk hamlet `min=0.180` (`0/1128 < 0.16`), `mean=0.466`; `10c/4a/4w/22r` | Duplicate person `#0` into `#47` -> `min=0.000 < 0.16` (**CAUGHT**) | **PASS** |
| `G4_family_resemblance` | Within-family `family_distance` closer than same-culture strangers by margin `>= 0.18` (2 showcase families + 20-family sweep across **all 10 human cultures**) | Hearthfolk `0.136` vs `0.638` (`+0.502`); Clanfolk `0.153` vs `0.619` (`+0.466`); 10-cul 20-fam sweep `0.179` vs `0.612` (`+0.433`, `20/20`) | Shuffled `lineage_seed` across all 10 cultures -> margin `0.003 < 0.18` (**CAUGHT**) | **PASS** |
| `G5_human_scale` | Actual voxel `bare_h` and `body_w` within per-age-band `SCALE.md` bounds, monotonic age means, `total_h <= 32` | `child 20–22v (w11, <=24)`, `youth 23–25v (w11, <=29)`, `adult 25–28v (w11–15, <=31)`, `elder 24–26v (w11–13, <=30)`; means `21.2 < 24.1 < 26.9` (`e=24.9`), `door>32=0` | Oversized adult (`leg_h=14, torso_h=14`) -> `bare_h=34 > 28` (**CAUGHT**) | **PASS** |
| `G6_rig_walk_sit` | **54 rigs** (all 48 roster + 6 stress rigs) with exact `1.6v` hinge sphere across rest, `±20°` head yaw, walk, sit, `HeldItem`/body, standing grounding/leg gaps, and **true `SCALE.md` `7.0v × 4.0v` bench** | `rest<=2`, `walk<=0`, `sit<=0`, `yaw<=2`, `held=0` (`tol 2`), `swing>=59.0°`, `sit_err<=0.0°`, `stoop=15.0°`, `floor_err=0/0`, `gap=0`, `bench7v_err=0` | Broken offset -> `25` clips; torso skirt -> `32` clips; raw `default.tres` sit on child -> `y=-1.50v, bench_pen=130` (**CAUGHT**) | **PASS** |
| `G7_mp_det_lint` | Zero `Player` singletons (`get_first_node_in_group("player")` etc.) and zero raw `randf`/`randi`/`RandomNumberGenerator`/`hash()`/`Time.get_ticks_` in `villagers/*.gd` | `0` violations across `villagers/*.gd` | Synthetic bad file with 6 banned patterns -> `6/6` caught (**CAUGHT**) | **PASS** |
| `G8_input_contract_safety` | Non-people/underscore culture rejection, all-`null` person/ctx safety, JSON float `condition = 1.0 == 1`, `gore = "off"` violent-wound suppression, `variety = 0.0` canonical determinism, noble wealth & concussion metadata hygiene | `11/11` non-people -> `hearthfolk`, `null_ok`, `cond(1.0)=1`, `gore_off_leaks=0`, `var0=1/20` uniq, `noble_w=wealthy`, `cultures=10` | `gore=low` activates `10/12` violent marks; `var1=20/20` uniq (**CAUGHT**) | **PASS** |

### Palette budget reconciliation (`STYLE_RULES.md` §9 N6 & §12 Lint 6)

`STYLE_RULES.md` §9 N6 specifies *"at most about 6 palette groups per figure, all from curated ramps: skin, hair, tunic, trous, boot, belt + iron"* (the reference villager itself uses 8 total voxel groups: `skin`, `hair`, `eye` + 5 garment/metal groups). `NpcAssembler` enforces **strictly `<= 6` garment/material slot groups** across 100% of figures (627/627, roster mean `4.6`), and **strictly `<= 7` rendered material+prop groups** across all 48 roster figures (excluding biological `skin`/`hair`/`eye` and body/wound marks `cheek`/`tar`/`tattoo`/`dark`), down from `max 16` / `mean 10.77` prior to the fix pass.

---

## 4. Rendered contact sheets (visually inspected)

All three PNGs under `spikes/villagers/results/` were re-rendered after the fix pass and visually inspected directly via `read_file`:

1. **`spikes/villagers/results/sheet_48_villagers.png`** (`2400 × 1800`, 8 × 6 shelves, front + 3/4 back views):
   - All 48 figures and two-line captions are crisp with zero label overlap and **zero wall-eyed faces**.
   - Every culture reads cleanly with authentic colours: Hearthfolk smocks/aprons/straw hats, Fjordfolk cloaks/braids/crowned jarl (clean back woodcutter axe behind shoulder), Imperial draped mantles/laurel/**readable recessed eye-holes on `Imp exec`**, Clanfolk kilts/tartan plaids/lute bard, Fenfolk **severe black (`Fen priest`, `Fen merch`, `Fen noble`)** with crisp white stoles/starched collars and wooden clogs, Steppe Riders wrap coats/sashes/bow cases/sling guard, Wellfolk indigo & linen head wraps/veils/spectacles, Canopy Kin barefoot hibiscus/saffron/indigo wrap skirts (clothed `Canopy kid`, distinct yellow `Canopy fish*` vs indigo `Canopy farm`), Hedgefolk patchwork pointed hoods/plum-coated `Hedge sage*` (cleanly covered belly)/no-iron copper & brass accents, Forgefolk stout leather-apron smiths/glowing-lamp miner/**visible steel prosthetic hook on `Forge mast*`**/damask-red `Forge nobl`.
   - All standing elders (`Hearth innkeep`, `Fjord jarl*`, `Imp scholar`, `Clan chief*`, `Fen priest`, `Steppe khan`, `Well priest`, `Canopy eld`, `Hedge sage*`, `Forge mast*`) stand solidly grounded with zero shin cracks while visibly stooping; held items hang cleanly beside the right fist without hip clipping.
2. **`spikes/villagers/results/sheet_family_row.png`** (`2400 × 1120`, 2 × 8 shelves, front + front-3/4 views):
   - **Row 1 (Hearthfolk `lineage 7701`, within-family dist `0.136` vs strangers `0.638`):** Grandpa, Father, Mother, Child 1 (`youth`), and 2 younger children all visibly share `skin`, brown `hair`, `hooked` noses, and `round` jaws (Father narrow jaw), zero elder shin cracks, zero wall-eyes — contrasted sharply across the gold divider against two unrelated Hearthfolk strangers (`skin_olive`/black hair/broad nose in green coat; `skin`/blond/broad nose in blue dress).
   - **Row 2 (Clanfolk `lineage 4429`, within-family dist `0.153` vs strangers `0.619`):** Grandma, Father, Mother, and 3 children (`youth` + 2 `child`) all visibly share `skin_fair`, bright `ginger` hair, `hooked` noses, `round` jaws, forward-focused eyes (zero wall-eyes), and moss-green/madder clan tartan — contrasted cleanly across the gold bar against Stranger A (brown-haired red-tartan bard) and Stranger B (long-nosed square-jawed green-dress merchant).
3. **`spikes/villagers/results/sheet_walk_sit_poses.png`** (`2200 × 1200`, 2 × 4 cells × 3 poses = 24 spawned `VoxelRig` instances):
   - Shows `Hearth child (lively)`, `Hearth baker (upright)`, `Hearth innkeep (stooped)`, `Clan bard (upright)`, `Fen noble (upright)`, `Steppe grd* (sling)`, `Well schol (upright)`, and `Forge smth* (upright)` side-by-side in **rest posture**, **mid-walk stride**, and **seated on an exact `SCALE.md` §6 `7`-voxel-tall × `4`-voxel-deep wooden bench**.
   - Confirms hips seated flush on the 7-voxel bench across every age band (`child` through `adult`/`elder`), zero boots sinking into the floor, zero bench penetration, zero shoulder Z-fighting, held bowls/books clearing the lap and thighs cleanly, aprons/tabards hugging thighs in mid-stride, and broken-arm sling resting naturally in front of the chest.

---

## 5. Known limitations / honest notes

- **Rigid-bone knee step on floor-length robes in mid-stride:** Because `VoxelRig` uses rigid per-bone voxel volumes (no vertex skinning), floor-length robes (`Well schol`) still show a visible rigid hinge step at the knee at peak `~45°` walk bend (reduced by slimming the below-knee skirt to `z = 1..5`), with `0` clipping voxels and clean seated lap drape.
- **Seated boot hover on 7-voxel `SCALE.md` benches:** Because Barony-proportioned legs are short (`leg_h = 6..10` voxels) relative to a `7`-voxel (`0.44 m`) `SCALE.md` bench, seating the hips cleanly at `y = 7.0v` leaves seated boot soles `0.5–3.5v` above the floor (`0` floor penetration and `0` bench penetration; children's boots dangle naturally on adult-height benches).
- **Deep `crouch` (`140°` knee bend) on floor-length robes:** `default.tres`'s `crouch` pose folds knees `140°`, which compresses rigid below-knee robe voxels against the hips/back of thighs; everyday village NPCs use rest, walk, idle yaw, and sit poses (all verified at `0–2` clips across 54 rigs).
- **Non-human monster tribes (`goblin_warren`):** Deliberately out of scope for human villager assembly (`CultureDress.people_cultures()` filters `kind == "people"`; goblins use `GoblinPriestBuilder` / bestiary builders).
- **Held two-handed staves/spears:** Current `held_item()` supports single-hand `weapon_r` props (`book`, `tablet`, `bowl`, `basket`, `sickle`); culture pole props (`fishing_spear`, `feather_staff`, `walking_stick`, `crook`, `eel_spear`) are represented via back/belt/held substitutes until polearm sockets land in M5.
