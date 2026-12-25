class_name NpcAssembler
extends RefCounted
## M3 deterministic NPC assembler (docs/VILLAGERS.md).
## Contract:
##   static func look_for(person: Dictionary, ctx: Dictionary = {}) -> NpcLook
##   static func spawn(look, parent: Node, opts: Dictionary = {}) -> Node3D
##
## No player singleton is read (MULTIPLAYER_READY.md); all randomness flows through canonical RealmRng
## (STREAM_CNT_NPC_LOOK) keyed only by person_seed and lineage_seed. Same inputs always produce
## byte-identical NpcLook plans, voxel volumes, bone tags, and VoxelRig meshes.

const S := 1.0 / 16.0
const AGE_BANDS: Array[StringName] = [&"child", &"youth", &"adult", &"elder"]
const WEALTH_TIERS: Array[StringName] = [&"poor", &"common", &"wealthy", &"noble"]
const TRAIT_ORDER: Array[StringName] = [&"bold", &"kind", &"honest", &"greedy", &"pious", &"ambitious", &"loyal", &"hot"]

## Bare standing height bounds (voxels, 1 vox = 1/16 m) per age band (SCALE.md §0: adults 25-28).
const HEIGHT_BOUNDS := {
	&"child": Vector2i(20, 22),
	&"youth": Vector2i(23, 25),
	&"adult": Vector2i(25, 28),
	&"elder": Vector2i(24, 26),
}
## Body width bounds with arms (tw + 2 voxels) per age band.
const WIDTH_BOUNDS := {
	&"child": Vector2i(11, 11),
	&"youth": Vector2i(11, 13),
	&"adult": Vector2i(11, 15),
	&"elder": Vector2i(11, 15),
}

## SIM_CONTRACT §6.2 / data/combat/hit_zones.json wound bit names.
const WOUND_BITS := {
	&"face_scar": 0, &"lost_eye": 1, &"broken_nose": 2, &"torn_ear": 3,
	&"lost_fingers": 4, &"broken_arm": 5, &"lame_leg": 6, &"broken_ribs": 7,
	&"concussion": 8, &"burn_scars": 9, &"frostbite": 10, &"chest_scar": 11,
	&"lost_teeth": 12, &"shaky_hands": 13, &"brand": 14, &"lost_hand": 15,
}
## Wounds never shown on children (STYLE_RULES §7.2: never gore/combat injuries on children).
const CHILD_FORBIDDEN_WOUNDS := 0xFFFF
## Violent/mutilating wounds suppressed when ctx.gore == "off" (leaves only non-gore posture/medical cues).
const GORE_OFF_FORBIDDEN_WOUNDS := (1 << 0) | (1 << 1) | (1 << 3) | (1 << 4) | (1 << 9) | (1 << 10) | (1 << 11) | (1 << 12) | (1 << 14) | (1 << 15)

const ROLE_ALIASES := {
	&"blacksmith": &"smith", &"weaponsmith": &"smith", &"armourer": &"smith", &"carpenter": &"artisan",
	&"mason": &"artisan", &"weaver": &"artisan", &"tanner": &"artisan", &"potter": &"artisan",
	&"watch": &"guard", &"soldier": &"guard", &"militia": &"guard", &"warden": &"guard",
	&"cleric": &"priest", &"monk": &"priest", &"shaman": &"priest",
	&"herbalist": &"healer", &"apothecary": &"healer", &"midwife": &"healer",
	&"cook": &"baker", &"brewer": &"innkeeper", &"tavernkeeper": &"innkeeper",
	&"trader": &"merchant", &"peddler": &"merchant", &"shopkeeper": &"merchant",
	&"entertainer": &"bard", &"minstrel": &"bard", &"musician": &"bard",
	&"scribe": &"scholar", &"chronicler": &"scholar", &"clerk": &"official", &"bailiff": &"official",
	&"forester": &"woodcutter", &"lumberjack": &"woodcutter",
	&"ranger": &"hunter", &"trapper": &"hunter",
	&"fisherman": &"fisher", &"ferryman": &"fisher",
	&"shepherd": &"herder", &"drover": &"herder",
	&"pauper": &"beggar", &"vagrant": &"beggar",
	&"labourer": &"farmer", &"peasant": &"farmer", &"miller": &"farmer",
	&"lord": &"noble", &"lady": &"noble", &"chief": &"ruler", &"jarl": &"ruler", &"king": &"ruler", &"queen": &"ruler",
}

static var _shared_mat: ShaderMaterial
static var _shared_glow: ShaderMaterial


class _LookDraw extends RefCounted:
	var _seed: int
	var _stream: int

	func _init(person_seed: int, stream: int = RealmRng.STREAM_CNT_NPC_LOOK) -> void:
		_seed = person_seed
		_stream = stream

	func _key(stream_name: StringName) -> int:
		return RealmRng.hash_string(String(stream_name))

	func chance(stream_name: StringName, p: float, n := 0) -> bool:
		return RealmRng.draw_chance(0, _seed, _stream, _key(stream_name), n, p)

	func range_i(stream_name: StringName, lo: int, hi: int, n := 0) -> int:
		return RealmRng.draw_int_range(0, _seed, _stream, _key(stream_name), n, lo, hi)

	func pick(stream_name: StringName, items: Array, n := 0) -> Variant:
		return RealmRng.pick_from(items, 0, _seed, _stream, _key(stream_name), n)

	func pick_weighted(stream_name: StringName, weights: Dictionary, fallback: Variant = null, n := 0) -> Variant:
		var keys: Array = []
		for k in weights:
			var w := float(weights[k])
			if is_finite(w) and w > 0.0:
				keys.append(k)
		if keys.is_empty():
			return fallback
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		var ws: Array = []
		for k in keys:
			ws.append(float(weights[k]))
		var idx := RealmRng.pick_weighted(ws, 0, _seed, _stream, _key(stream_name), n)
		return keys[idx] if idx >= 0 else fallback


# ================================================================== PUBLIC API

## Deterministic look generator: same (person, ctx) -> byte-identical NpcLook.
static func look_for(person: Dictionary, ctx: Dictionary = {}) -> NpcLook:
	var pal := VillagerPalette.shared()
	var pseed := _norm_int(person.get("person_seed", person.get("seed", person.get("id", 0))), 0)
	var raw_lin := _norm_int(person.get("lineage_seed", 0), 0)
	var lin_seed := raw_lin if raw_lin != 0 else pseed
	var has_lineage := raw_lin != 0

	var culture_raw: Variant = person.get("culture", null)
	if typeof(culture_raw) == TYPE_NIL:
		culture_raw = ctx.get("culture", &"hearthfolk")
	var culture := CultureDress.resolve_id(culture_raw)
	var dress := CultureDress.dress(culture)
	var heraldry := CultureDress.heraldry(culture)
	var values := CultureDress.values(culture)

	var variety := clampf(_norm_float(ctx.get("variety", 1.0), 1.0), 0.0, 2.0)
	var gore_raw: Variant = ctx.get("gore", "low")
	var gore := StringName(String(gore_raw).strip_edges().to_lower()) if (gore_raw is String or gore_raw is StringName) else &"low"
	if gore not in [&"off", &"low", &"full"]:
		gore = &"low"
	var pol_raw: Variant = ctx.get("policies", [])
	var policies: Array = pol_raw if pol_raw is Array else []

	var age := _norm_age(person.get("age_band", &"adult"))
	var wealth_raw: Variant = person.get("wealth", null)
	if typeof(wealth_raw) == TYPE_NIL:
		wealth_raw = ctx.get("wealth", &"common")
	var wealth := _norm_wealth(wealth_raw)
	var role := _norm_role(person.get("role", person.get("job", &"commoner")))
	if role in [&"noble", &"ruler"] and wealth in [&"poor", &"common"]:
		wealth = &"wealthy"
	var traits := _norm_traits(person.get("traits", {}), culture)
	var wounds := _norm_wounds(person.get("wounds", 0))
	if age == &"child":
		wounds &= ~CHILD_FORBIDDEN_WOUNDS
	var cond := _norm_condition(person.get("condition", 255))
	var deeds := _norm_deeds(person.get("epithets", person.get("deeds", 0)))

	# When variety == 0, suppress per-person_seed randomness so identical demographic/lineage specs
	# produce one canonical template (STYLE_RULES §13).
	var zero_var := variety <= 0.001
	var sex_rng := _LookDraw.new(pseed) if not zero_var else _LookDraw.new(RealmRng.hash_string("v0_sex:%s:%s:%s:%d" % [culture, age, role, raw_lin]))
	var sex := _norm_sex(person.get("sex", null), sex_rng)
	var prng := _LookDraw.new(pseed) if not zero_var else _LookDraw.new(RealmRng.hash_string("v0:%s:%s:%s:%s:%s:%d" % [culture, sex, age, role, wealth, raw_lin]))

	# 1. Heritable lineage genome (depends ONLY on lineage_seed + culture).
	var eff_lin_seed := lin_seed if (has_lineage or not zero_var) else RealmRng.hash_string("v0_lin:%s" % culture)
	var lin := _lineage_genome(eff_lin_seed, culture, dress, heraldry)

	# 2. Construct frozen NpcLook.
	var look := NpcLook.new()
	look.archetype = &"villager"
	look.seed = pseed
	look.kit = VillagerPalette.KIT

	# 3. Body proportions within SCALE.md human bounds per age band.
	var body_d := _choose_body(age, sex, role, wealth, dress, lin, prng, variety)
	look.body = body_d

	# 4. Heritable pigment & face geometry + age/trait expression.
	var skin_g: StringName = lin.skin
	var skin_shift: int = lin.skin_shift
	if variety > 0.3 and prng.chance(&"skin_shift_var", clampf(0.22 * variety, 0.0, 0.75)):
		skin_shift = clampi(skin_shift + (1 if prng.chance(&"skin_shift_dir", 0.5) else -1), 0, 2)
	var hair_g: StringName = lin.hair
	if age == &"elder":
		if prng.chance(&"elder_grey", 0.78):
			hair_g = &"beard" if prng.chance(&"elder_white", 0.52) else &"grey"
	elif variety > 0.3 and prng.chance(&"hair_var", clampf(0.12 * variety, 0.0, 0.45)):
		hair_g = _pick_group(prng, &"hair_alt", dress.get("hair_groups", {hair = 1.0}), pal, lin.hair)

	var eye_g: StringName = lin.eye
	if variety > 0.3 and prng.chance(&"eye_var", clampf(0.10 * variety, 0.0, 0.40)):
		eye_g = _pick_eye_group(prng, &"eye_alt", skin_g, hair_g)

	var inh_nose := 1.0 if zero_var else clampf(0.88 - maxf(0.0, variety - 1.0) * 0.25, 0.55, 1.0)
	var inh_face := 1.0 if zero_var else clampf(0.85 - maxf(0.0, variety - 1.0) * 0.25, 0.50, 1.0)
	var nose: StringName = lin.nose if prng.chance(&"inherit_nose", inh_nose) else prng.pick(&"nose_alt", [&"button", &"long", &"broad", &"hooked"])
	var jaw: StringName = lin.jaw if prng.chance(&"inherit_jaw", inh_face) else prng.pick(&"jaw_alt", [&"narrow", &"square", &"round"])
	var chin: StringName = lin.chin if prng.chance(&"inherit_chin", inh_face) else prng.pick(&"chin_alt", [&"plain", &"cleft", &"jut"])
	var brow: StringName = lin.brow if prng.chance(&"inherit_brow", inh_face) else prng.pick(&"brow_alt", [&"thin", &"hair", &"heavy"])
	var eyes_set: StringName = lin.eyes if prng.chance(&"inherit_eyes", inh_face) else prng.pick(&"eyes_alt", [&"wide", &"close", &"deep"])
	var ears: StringName = lin.ears if prng.chance(&"inherit_ears", inh_face) else prng.pick(&"ears_alt", [&"normal", &"large", &"hidden"])
	var freckles: bool = lin.freckles if zero_var else prng.chance(&"freckles", (0.85 if age != &"elder" else 0.40) if lin.freckles else 0.05)

	var hair_style := _choose_hair_style(sex, age, culture, dress, prng)
	var beard := _choose_beard(sex, age, dress, prng)
	var beard_g := hair_g
	if age == &"elder" and beard != &"" and hair_g != &"beard" and prng.chance(&"elder_beard_grey", 0.6):
		beard_g = &"grey"

	# Facial expression from traits + age.
	var kind_v := int(traits.get(&"kind", 0))
	var hot_v := int(traits.get(&"hot", 0))
	var honest_v := int(traits.get(&"honest", 0))
	var mouth := &"neutral"
	if kind_v >= 25 and hot_v < 40:
		mouth = &"smile"
	elif hot_v >= 35 or kind_v <= -25:
		mouth = &"frown" if prng.chance(&"frown_vs_grim", 0.6) else &"grim"
	elif not zero_var and prng.chance(&"mouth_rand", clampf(0.35 * variety, 0.0, 0.70)):
		mouth = prng.pick(&"mouth_pick", [&"smile", &"neutral", &"grim"])
	var brow_set := &"furrow" if (hot_v >= 25 or kind_v <= -25 or mouth == &"frown") else &"level"
	var squint := honest_v <= -25 or (age == &"elder" and prng.chance(&"elder_squint", 0.25))
	var rosy := (age in [&"child", &"youth"] and prng.chance(&"youth_rosy", 0.55)) or (kind_v >= 45 and skin_g in [&"skin_fair", &"skin"])
	var wrinkles := age == &"elder"

	look.slots = {
		&"skin": skin_g,
		&"hair": hair_g,
		&"eye": eye_g,
		&"beard": beard_g,
		&"brow": hair_g,
	}
	look.face = {
		&"skin_shift": skin_shift,
		&"hair_style": hair_style,
		&"beard": beard,
		&"nose": nose,
		&"eyes": eyes_set,
		&"brow": brow,
		&"brow_set": brow_set,
		&"jaw": jaw,
		&"chin": chin,
		&"ears": ears,
		&"mouth": mouth,
		&"squint": squint,
		&"freckles": freckles,
		&"rosy": rosy,
		&"wrinkles": wrinkles,
	}

	# 5. Culture tier clothing, signature garments, role dress, and accessories.
	_choose_dress_and_items(look, culture, dress, values, lin, sex, age, wealth, role, traits, cond, deeds, policies, prng, pal)

	# 6. Visible wounds (SIM_CONTRACT §6.2 / data/combat/hit_zones.json).
	_apply_wounds(look, wounds, gore, culture, role, wealth, prng)

	# A named person's own face lies over what the seed drew (looks only).
	var named := NamedFaces.of(String(person.get("named", "")))
	if not named.is_empty():
		look.face[&"sculpt"] = named
	if person.get("bare_head", false):
		var own := (look.face.get(&"sculpt", {}) as Dictionary).merged({"hat": ""}, true)
		if String(own.get("hair_style", look.face.get(&"hair_style", ""))) in ["tied", "braid", "bun", "long", "braids", "wild"]:
			own["hair_style"] = "topknot"              # pinned up: no tail through the board of the stocks
		look.face[&"sculpt"] = own
		look.accessories.merge({&"back": &"", &"held": &"", &"belt_items": []}, true)      # and the watch took what they carried

	# 7. Store clean introspection/posture metadata in recipe.
	look.recipe = {
		&"culture": culture,
		&"sex": sex,
		&"age_band": age,
		&"role": role,
		&"wealth": wealth,
		&"gear_kit": StringName(String(person.get("gear_kit", ""))),
		&"lineage_seed": raw_lin,
		&"has_lineage": has_lineage,
		&"wounds": wounds,
		&"condition": cond.level,
		&"posture": _posture_tag(age, wounds),
		&"rel_h": body_d.rel_h,
		&"rel_w": body_d.rel_w,
	}
	for k: StringName in [&"climate", &"calling"]:           # LandDress: the land and the weather he is dressed for; what he is by his dress
		var v := String(person.get(k, person.get(String(k), ctx.get(String(k), ctx.get(k, "")))))
		if v != "":
			look.recipe[k] = StringName(v)
	if int(person.get("turn", 0)) != 0:           # PlaceLooks: so many steps on in his people's wardrobe, not to be his neighbour's twin
		look.recipe[&"turn"] = int(person["turn"])
	return look


## Build voxel volume + exact per-voxel bone/layer arrays + deterministic 64-bit hash (includes held item).
static func build_volume(look_in: Variant, debug: Dictionary = {}) -> Dictionary:
	var look := _resolve_look(look_in)
	var pal := VillagerPalette.shared()
	GearLayers.register_groups(pal, GearLayers.NPC_GROUPS)   # the worn armour ramps: in the palette before anything is built
	var builder := VillagerBodyBuilder.new(look, pal)
	builder.debug = debug
	var vol := builder.build()
	var held_d := builder.held_item()
	var h := _hash_volume(vol, builder.bones, builder.size, held_d)
	return {
		volume = vol,
		bones = builder.bones,
		layers = builder.layers,
		builder = builder,
		palette = pal,
		hash = h,
		oob = builder.oob,
		held = held_d,
	}


## Build a RigParts-compatible description for VoxelRig.build() / game/rig actors.
static func build_rig_desc(look_in: Variant, debug: Dictionary = {}) -> Dictionary:
	var look := _resolve_look(look_in)
	var built := build_volume(look, debug)
	var b: VillagerBodyBuilder = built.builder
	var pal: VillagerPalette = built.palette
	var vol: VoxelVolume = built.volume
	var sz := b.size
	var bone_arr: PackedByteArray = built.bones
	var misassign_skirt: bool = debug.get("misassign_skirt", false)
	var classify := func(x: int, y: int, z: int) -> StringName:
		var bi := bone_arr[x + sz.x * (y + sz.y * z)]
		if bi <= 0 or bi > RigParts.BONES.size():
			return &"torso"
		var bn: StringName = RigParts.BONES[bi - 1]
		if misassign_skirt and y < b.ty and int(built.layers[x + sz.x * (y + sz.y * z)]) == VillagerBodyBuilder.L_CLOTH:
			var fx := x - b.OX
			var fz := z - b.OZ
			if fz >= 6 or fz <= 0 or fx < b.cx - 3 or fx > b.cx + 3:
				return &"torso"
		return bn

	# Those who carry arms for a living wear a voxel armour layer over their culture's dress (GearLayers):
	# the body's voxels repainted, plus a few added ones (spaulders) that ride their own bones. Everyone else
	# wears working dress over it (GearLayers.CIVIL_KITS: repaints only).
	var kit := GearLayers.npc_kit_for(look)
	var gear: Dictionary = GearLayers.dress_npc(kit, b, vol, pal, classify) if kit != &"" else {}
	var sp: Dictionary
	if (gear.get("tags", {}) as Dictionary).is_empty():
		sp = RigParts.split(vol, pal, classify)
	else:
		var tagged: Dictionary = gear.tags
		sp = RigParts.split_sources([
			{volume = vol, offset = Vector3i.ZERO, classify = classify},
			{volume = gear.volume, offset = gear.offset, classify = func(x: int, y: int, z: int) -> StringName:
				return tagged.get(Vector3i(x, y, z), &"")},
		], pal)
	var joints := b.joints()
	var sockets := {
		&"weapon_r": [&"hand_r", Vector3(0.0 + b.OX, b.ty + 2.5, 5.5 + b.OZ)],
		&"weapon_l": [&"hand_l", Vector3(b.tw + 2.0 + b.OX, b.ty + 2.5, 5.5 + b.OZ)],
	}
	var rd := RigParts.describe(sp, joints, b.root(), sockets, b.eye_point(), float(b.h0 + 8))
	RigPhysique.apply(rd, String(look.recipe.get(&"sex", &"m")), String(look.recipe.get(&"age_band", &"adult")), RigPhysique.own(look))
	if debug.get("break_joint_offset", false):
		# Negative control: corrupt upper_leg_r mesh offset so the thigh jams straight into the torso.
		if rd.parts.has(&"upper_leg_r"):
			rd.parts[&"upper_leg_r"].offset = (rd.parts[&"upper_leg_r"].offset as Vector3) + Vector3(0.0, 4.5, 0.0)
	rd.palette = pal
	rd.look = look
	rd.gear_kit = kit
	rd.gear_painted = int(gear.get("painted", 0))
	rd.voxel_hash = built.hash
	rd.held = built.held
	rd.posture_pose = posture_pose(look)
	rd.bounds_vox = _measure_bounds(vol, b)
	rd.oob = b.oob
	return rd


## Spawn a game/rig-compatible VoxelRig Node3D under `parent`.
static func spawn(look_in: Variant, parent: Node, opts: Dictionary = {}) -> Node3D:
	var look := _resolve_look(look_in)
	var rd := build_rig_desc(look, opts.get("debug", {}))
	var mat: Material = opts.get("mat", _default_mat())
	var glow: Material = opts.get("glow", _default_glow())
	var rig := VoxelRig.new()
	rig.name = String(opts.get("name", "Villager_%d" % look.seed))
	rig.build(rd, mat, glow)

	# Mount held item (book, tablet, bowl, basket, sickle) in right-hand socket if present.
	var held_d: Dictionary = rd.get("held", {})
	if not held_d.is_empty():
		var hv: VoxelVolume = held_d.volume
		var hs := hv.get_size()
		var mi := MeshInstance3D.new()
		mi.name = "HeldItem"
		mi.mesh = hv.build_mesh(Vector2i.ZERO, Vector2i(hs.x, hs.z), S, held_d.offset)
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, glow if mi.mesh.surface_get_name(i) == "glow" else mat)
		rig.hold(&"weapon_r", mi)

	var base_pose: Dictionary = rd.posture_pose
	rig.set_pose(base_pose)
	rig.set_meta(&"look", look)
	rig.set_meta(&"rig_desc", rd)
	rig.set_meta(&"posture_pose", base_pose)
	rig.set_meta(&"voxel_hash", rd.voxel_hash)
	rig.set_meta(&"age_band", look.recipe.get(&"age_band", &"adult"))
	if parent != null:
		parent.add_child(rig)
	return rig


## Age + wound baseline rest posture in radians (compatible with VoxelRig.set_pose).
## Standing legs stay grounded (y >= 0, zero rigid knee/ankle cracks); stoop/limp read cleanly in upper body.
static func posture_pose(look_in: Variant) -> Dictionary:
	var look := _resolve_look(look_in)
	var age := StringName(String(look.recipe.get(&"age_band", look.dim(&"age_band", &"adult"))))
	var p := {}
	match age:
		&"child":
			p[&"torso"] = Vector3(deg_to_rad(-3.0), 0.0, 0.0)
			p[&"head"] = Vector3(deg_to_rad(-2.0), 0.0, 0.0)
			p[&"upper_arm_r"] = Vector3(0.0, 0.0, deg_to_rad(-4.0))
			p[&"upper_arm_l"] = Vector3(0.0, 0.0, deg_to_rad(4.0))
		&"youth":
			p[&"torso"] = Vector3(deg_to_rad(-2.0), 0.0, 0.0)
			p[&"upper_arm_r"] = Vector3(0.0, 0.0, deg_to_rad(-2.0))
			p[&"upper_arm_l"] = Vector3(0.0, 0.0, deg_to_rad(2.0))
		&"adult":
			# how a person carries himself: upright, slouched, chest out
			var stoop := float(RigPhysique.own(look).stoop)
			if stoop != 0.0:
				p[&"torso"] = Vector3(deg_to_rad(stoop), 0.0, 0.0)
				p[&"head"] = Vector3(deg_to_rad(-stoop * 0.7), 0.0, 0.0)
		&"elder":
			var bent := float(RigPhysique.own(look).stoop) + 2.0
			p[&"torso"] = Vector3(deg_to_rad(bent), 0.0, 0.0)
			p[&"head"] = Vector3(deg_to_rad(-bent * 0.6), 0.0, 0.0)
			p[&"upper_arm_r"] = Vector3(deg_to_rad(6.0), 0.0, deg_to_rad(-3.0))
			p[&"upper_arm_l"] = Vector3(deg_to_rad(6.0), 0.0, deg_to_rad(3.0))
			p[&"lower_arm_r"] = Vector3(deg_to_rad(-12.0), 0.0, 0.0)
			p[&"lower_arm_l"] = Vector3(deg_to_rad(-12.0), 0.0, 0.0)

	if bool(look.feature(&"broken_ribs", false)):
		_add_rad(p, &"torso", Vector3(deg_to_rad(8.0), 0.0, 0.0))
		_add_rad(p, &"head", Vector3(deg_to_rad(-4.0), 0.0, 0.0))
	if bool(look.feature(&"lame_leg", false)):
		# Express limp via braced upper-body list without cracking rigid shins or sinking feet below y = 0.
		_add_rad(p, &"torso", Vector3(deg_to_rad(3.0), 0.0, deg_to_rad(3.5)))
		_add_rad(p, &"upper_arm_r", Vector3(0.0, 0.0, deg_to_rad(-5.0)))
	# Clamp stacked forward stoop (e.g. elder + broken_ribs) so chest never drives into head or raised thighs.
	if p.has(&"torso"):
		var tv: Vector3 = p[&"torso"]
		tv.x = minf(tv.x, deg_to_rad(15.0))
		p[&"torso"] = tv
	if bool(look.feature(&"sling", false)):
		# Broken right arm tucked cleanly forward in front of the linen sling (clears slim/stout/belly chests).
		p[&"upper_arm_r"] = Vector3(deg_to_rad(-24.0), 0.0, deg_to_rad(-10.0))
		p[&"lower_arm_r"] = Vector3(deg_to_rad(-66.0), deg_to_rad(8.0), 0.0)
	if bool(look.feature(&"bandage", false)):
		_add_rad(p, &"head", Vector3(deg_to_rad(5.0), 0.0, deg_to_rad(4.0)))
	return p


## Combine an animated pose (from RigAnimator.evaluate) with the person's age/wound posture.
## When seated (sitting = true), hips_offset is calibrated to a SCALE.md bench of height `seat_h_vox`
## (default 7.0 voxels) so hips sit flush on the seat and boots stay cleanly at y >= 0 for all age bands.
## `bearing`: this person's posture_pose(), kept by whoever poses the same person all day (it never changes for one look).
static func apply_posture(anim_pose: Dictionary, look_in: Variant, sitting := false, seat_h_vox := 7.0, bearing: Variant = null) -> Dictionary:
	var out := anim_pose.duplicate()
	var look := _resolve_look(look_in)
	var base: Dictionary = posture_pose(look) if bearing == null else bearing
	var has_sling := bool(look.feature(&"sling", false))
	for k: StringName in base:
		if sitting and k in [&"upper_leg_r", &"upper_leg_l", &"lower_leg_r", &"lower_leg_l", &"foot_r", &"foot_l", &"hips_offset", &"hips"]:
			continue
		if k == &"hips_offset":
			out[k] = (out.get(k, Vector3.ZERO) as Vector3) + (base[k] as Vector3)
		elif k in [&"upper_arm_r", &"lower_arm_r"] and has_sling:
			out[k] = base[k]
		elif sitting and k == &"torso":
			# Keep seated torso upright enough to clear thighs/aprons on all ages and builds.
			var bv: Vector3 = base[k]
			var av: Vector3 = out.get(k, Vector3.ZERO)
			out[k] = Vector3(minf(av.x + maxf(0.0, bv.x) * 0.05, deg_to_rad(6.5)), av.y, av.z)
		elif sitting and k == &"head":
			var bv: Vector3 = base[k]
			var av: Vector3 = out.get(k, Vector3.ZERO)
			out[k] = av + bv * 0.35
		else:
			out[k] = (out.get(k, Vector3.ZERO) as Vector3) + (base[k] as Vector3) * 0.7
	if not sitting and out.has(&"torso"):
		var tv: Vector3 = out[&"torso"]
		tv.x = minf(tv.x, deg_to_rad(16.0))
		out[&"torso"] = tv
	# Moderate rigid hip/knee walk swing slightly on floor-length robes/dresses to eliminate waist/knee splits
	# while preserving crisp stride readability (walk_swing >= 45 deg).
	if not sitting and StringName(String(look.acc(&"garb", &"tunic"))) in [&"robe", &"dress"]:
		for ul: StringName in [&"upper_leg_r", &"upper_leg_l"]:
			if out.has(ul):
				var v: Vector3 = out[ul]
				out[ul] = Vector3(v.x * 0.74, v.y, v.z)
		for ll: StringName in [&"lower_leg_r", &"lower_leg_l"]:
			if out.has(ll):
				var v: Vector3 = out[ll]
				out[ll] = Vector3(v.x * 0.55, v.y, v.z)
	if sitting:
		# Seated for a rig of this look (RigPhysique): the thighs lie on the seat, the shins hang to the floor.
		# set_pose scales hips_offset by the rig's leg_k, so divide it out here.
		var fig := _leg_table(look)
		out[&"hips_offset"] = Vector3(0.0, (seat_h_vox + 0.6 - fig.x) * S / fig.y, -2.0 * S / fig.y)
	return out


## (hip joint height in voxels, leg_k) of the body RigPhysique gives this look.
static func _leg_table(look: NpcLook) -> Vector2:
	var ty := float(int(look.dim(&"leg_h", 9)) - 1)
	var tt := ty + float(int(look.dim(&"torso_h", 11)) - 1)
	return RigPhysique.legs(ty, tt, tt + 8.0, String(look.recipe.get(&"age_band", &"adult")), ty - 2.5)


# ================================================================== DISTANCE METRICS

## Overall perceptual visual distance in [0, 1] between two NpcLooks (for distinctness gate).
## Combines CIELAB colour distance on garment/pigment slots with silhouette, head, prop, and wound features.
static func look_distance(a: NpcLook, b: NpcLook) -> float:
	var pal := VillagerPalette.shared()
	var w_sum := 0.0
	var d_sum := 0.0

	# Colour channels (CIELAB deltaE normalized by 40.0, capped at 1.0).
	var slot_weights := {
		&"tunic": 2.4, &"trous": 1.6, &"over": 2.0, &"hat": 1.4,
		&"skin": 1.4, &"hair": 1.6, &"eye": 0.6, &"boot": 0.6, &"belt": 0.5, &"sash": 0.8, &"skirt": 1.2,
	}
	for role: StringName in slot_weights:
		var w: float = slot_weights[role]
		var ga := StringName(String(a.slots.get(role, &"")))
		var gb := StringName(String(b.slots.get(role, &"")))
		if ga == &"" and gb == &"":
			continue
		w_sum += w
		if ga == &"" or gb == &"":
			d_sum += w * 0.9
		else:
			var sa := roundi(float(a.feature(&"skin_shift", 0))) if role == &"skin" else 0
			var sb := roundi(float(b.feature(&"skin_shift", 0))) if role == &"skin" else 0
			var de := _group_delta_e(pal, ga, gb, sa, sb)
			d_sum += w * clampf(de / 38.0, 0.0, 1.0)

	# Categorical silhouette & garment features.
	var acc_weights := {
		&"garb": 1.8, &"over": 1.8, &"hat": 1.8, &"back": 1.6, &"chest": 0.8,
		&"held": 1.2, &"sleeves": 0.6, &"collar": 0.4, &"veil": 0.8, &"patches": 0.5, &"tattoo": 0.6,
	}
	for k: StringName in acc_weights:
		var w: float = acc_weights[k]
		w_sum += w
		if _norm_val(a.acc(k, "")) != _norm_val(b.acc(k, "")):
			d_sum += w

	# List accessories (Jaccard distance).
	for lk: StringName in [&"belt_items", &"face_items"]:
		var la: Array = a.acc(lk, [])
		var lb: Array = b.acc(lk, [])
		if not la.is_empty() or not lb.is_empty():
			w_sum += 1.0
			d_sum += _set_dist(la, lb)

	# Face & hair features.
	var face_weights := {
		&"hair_style": 1.6, &"beard": 1.4, &"nose": 0.8, &"jaw": 0.6, &"chin": 0.5,
		&"brow": 0.6, &"eyes": 0.6, &"ears": 0.5, &"mouth": 0.6, &"freckles": 0.4, &"wrinkles": 0.5,
		&"scar": 0.6, &"eyepatch": 0.8, &"milky_eye": 0.6, &"bandage": 0.7, &"sling": 0.8, &"lost_hand": 0.8,
	}
	for fk: StringName in face_weights:
		var w: float = face_weights[fk]
		w_sum += w
		if _norm_val(a.feature(fk, "")) != _norm_val(b.feature(fk, "")):
			d_sum += w

	# Body proportions.
	var dh := absf(float(a.dim(&"height_vox", 26)) - float(b.dim(&"height_vox", 26))) / 6.0
	var dw := absf(float(a.dim(&"tw", 11)) - float(b.dim(&"tw", 11))) / 4.0
	w_sum += 1.6
	d_sum += 0.9 * clampf(dh, 0.0, 1.0) + 0.7 * clampf(dw, 0.0, 1.0)
	if bool(a.dim(&"belly", false)) != bool(b.dim(&"belly", false)):
		w_sum += 0.5
		d_sum += 0.5
	else:
		w_sum += 0.5

	return d_sum / maxf(w_sum, 0.001)


## Heritable family resemblance distance in [0, 1] (lower = closer kin).
## Uses ONLY observable heritable physical traits (skin, hair, eyes, nose, jaw, chin, brow,
## eye-set, ears, freckles, and age-normalized build). Clothing, role, wealth, and hats are ignored.
static func family_distance(a: NpcLook, b: NpcLook) -> float:
	var pal := VillagerPalette.shared()
	var w_sum := 0.0
	var d_sum := 0.0

	# Skin tone (CIELAB deltaE).
	var skin_de := _group_delta_e(pal, StringName(String(a.slot(&"skin"))), StringName(String(b.slot(&"skin"))), roundi(float(a.feature(&"skin_shift", 0))), roundi(float(b.feature(&"skin_shift", 0))))
	w_sum += 3.0
	d_sum += 3.0 * clampf(skin_de / 28.0, 0.0, 1.0)

	# Hair pigment (down-weighted when comparing an elder against a younger relative, because real hair greys).
	var a_elder := String(a.recipe.get(&"age_band", &"adult")) == "elder"
	var b_elder := String(b.recipe.get(&"age_band", &"adult")) == "elder"
	var hw := 0.6 if (a_elder != b_elder) else 2.2
	var hair_de := _group_delta_e(pal, StringName(String(a.slot(&"hair"))), StringName(String(b.slot(&"hair"))), 0, 0)
	w_sum += hw
	d_sum += hw * clampf(hair_de / 35.0, 0.0, 1.0)

	# Eye iris colour.
	var eye_de := _group_delta_e(pal, StringName(String(a.slot(&"eye"))), StringName(String(b.slot(&"eye"))), 0, 0)
	w_sum += 2.0
	d_sum += 2.0 * clampf(eye_de / 28.0, 0.0, 1.0)

	# Heritable facial structure.
	var feat_w := {
		&"nose": 2.0, &"jaw": 1.6, &"chin": 1.1, &"brow": 1.5,
		&"eyes": 1.5, &"ears": 1.1, &"freckles": 0.9,
	}
	for k: StringName in feat_w:
		var w: float = feat_w[k]
		w_sum += w
		if _norm_val(a.feature(k, "")) != _norm_val(b.feature(k, "")):
			d_sum += w

	# Age-normalized build tendency (relative height & width inside own age band).
	var rh := absf(float(a.recipe.get(&"rel_h", 0.5)) - float(b.recipe.get(&"rel_h", 0.5)))
	var rw := absf(float(a.recipe.get(&"rel_w", 0.5)) - float(b.recipe.get(&"rel_w", 0.5)))
	w_sum += 1.4
	d_sum += 0.8 * clampf(rh, 0.0, 1.0) + 0.6 * clampf(rw, 0.0, 1.0)

	return d_sum / maxf(w_sum, 0.001)


# ================================================================== LINEAGE & BODY

static func _lineage_genome(lin_seed: int, culture: StringName, dress: Dictionary, heraldry: Dictionary) -> Dictionary:
	var pal := VillagerPalette.shared()
	var lrng := _LookDraw.new(lin_seed)
	var skin := _pick_group(lrng, &"lin_skin", dress.get("skin_ramps", {skin = 1.0}), pal, &"skin")
	var hair := _pick_group(lrng, &"lin_hair", dress.get("hair_groups", {hair = 1.0}), pal, &"hair")
	var eye := _pick_eye_group(lrng, &"lin_eye", skin, hair)
	var tinctures: Array = heraldry.get("tinctures", [&"madder", &"woad"])
	var valid_t: Array[StringName] = []
	for t in tinctures:
		var tn := StringName(String(t))
		if pal.groups.has(tn):
			valid_t.append(tn)
	if valid_t.is_empty():
		valid_t = [&"madder", &"woad"]
	var sett_a: StringName = lrng.pick(&"lin_sett_a", valid_t)
	var sett_b: StringName = valid_t[(valid_t.find(sett_a) + 1) % valid_t.size()]
	var freckle_p := 0.55 if hair == &"ginger" else (0.28 if skin == &"skin_fair" else 0.08)
	return {
		skin = skin,
		skin_shift = 1 if lrng.chance(&"lin_skin_shift", 0.32) else 0,
		hair = hair,
		eye = eye,
		nose = lrng.pick(&"lin_nose", [&"button", &"long", &"broad", &"hooked"]),
		jaw = lrng.pick(&"lin_jaw", [&"narrow", &"square", &"round"]),
		chin = lrng.pick_weighted(&"lin_chin", {plain = 4.0, cleft = 2.0, jut = 2.0}, &"plain"),
		brow = lrng.pick_weighted(&"lin_brow", {thin = 2.5, hair = 3.0, heavy = 2.2}, &"hair"),
		eyes = lrng.pick_weighted(&"lin_eyes", {wide = 5.0, close = 2.0, deep = 2.0}, &"wide"),
		ears = lrng.pick_weighted(&"lin_ears", {normal = 4.5, large = 2.5, hidden = 1.0}, &"normal"),
		freckles = lrng.chance(&"lin_freckles", freckle_p),
		height_bias = lrng.range_i(&"lin_h_bias", -1, 1),
		width_bias = lrng.range_i(&"lin_w_bias", -1, 1),
		sett_a = sett_a,
		sett_b = sett_b,
		culture = culture,
	}


static func _pick_eye_group(rng: _LookDraw, stream: StringName, skin: StringName, hair: StringName) -> StringName:
	var w := {
		&"eye": 1.5,         # blue-grey
		&"eye_brown": 3.0,
		&"eye_dark": 2.0,
		&"eye_green": 1.2,
		&"eye_hazel": 1.8,
		&"eye_grey": 1.4,
	}
	if skin in [&"skin_fair", &"skin"] and hair in [&"blond", &"ginger"]:
		w[&"eye"] = 4.0
		w[&"eye_green"] = 3.0
		w[&"eye_grey"] = 2.5
		w[&"eye_dark"] = 0.4
	elif skin in [&"skin_brown", &"skin_deep"] or hair == &"black":
		w[&"eye_dark"] = 4.5
		w[&"eye_brown"] = 4.0
		w[&"eye_hazel"] = 1.5
		w[&"eye"] = 0.4
		w[&"eye_grey"] = 0.5
	return StringName(rng.pick_weighted(stream, w, &"eye_brown"))


static func _choose_body(age: StringName, sex: StringName, role: StringName, wealth: StringName,
		dress: Dictionary, lin: Dictionary, prng: _LookDraw, variety: float) -> Dictionary:
	var girth_arr: Array = dress.get("body", {}).get("girth", [0.95, 1.15])
	var g_mid := (float(girth_arr[0]) + float(girth_arr[1])) * 0.5
	var hb: int = lin.height_bias
	var wb: int = lin.width_bias
	var leg_h := 9
	var torso_h := 11
	var tw := 11
	var belly := false

	match age:
		&"child":
			leg_h = 6 if (hb < 0 or (hb == 0 and prng.chance(&"ch_leg", 0.5))) else 7
			torso_h = 8 if (hb <= 0 and prng.chance(&"ch_torso", 0.65)) else 9
			tw = 9
		&"youth":
			leg_h = 8 if (hb < 0 or (hb == 0 and prng.chance(&"yo_leg", 0.45))) else 9
			torso_h = 9 if (hb <= 0 and prng.chance(&"yo_torso", 0.55)) else 10
			tw = 11 if (sex == &"m" and (wb > 0 or g_mid >= 1.12)) else 9
		&"adult":
			var leg_p := 0.55 + hb * 0.25 + (0.12 if sex == &"m" else -0.10)
			leg_h = 10 if (variety > 0.2 and prng.chance(&"ad_leg", clampf(leg_p, 0.15, 0.85))) else 9
			var t_score := hb + (1 if sex == &"m" and prng.chance(&"ad_tm", 0.4) else 0) + (prng.range_i(&"ad_t", -1, 1) if variety > 0.2 else 0)
			torso_h = clampi(11 + clampi(t_score, -1, 1), 10, 12)
			var w_score := wb + (1 if g_mid >= 1.10 else (-1 if g_mid <= 0.96 else 0)) + (1 if sex == &"m" else -1)
			if role in [&"smith", &"guard", &"woodcutter", &"miner"]:
				w_score += 1
			elif role in [&"beggar", &"scholar"]:
				w_score -= 1
			if w_score >= 2:
				tw = 13
			elif w_score <= -1:
				tw = 9
			else:
				tw = 11
			var belly_p := 0.14 + (0.16 if role in [&"innkeeper", &"baker", &"merchant", &"noble", &"ruler"] else 0.0) + (0.10 if wb > 0 else 0.0)
			if wealth == &"poor" or role == &"beggar" or tw == 9:
				belly_p = 0.0
			belly = prng.chance(&"belly", belly_p)
		&"elder":
			leg_h = 8 if (hb <= 0 and prng.chance(&"el_leg", 0.6)) else 9
			torso_h = 10 if (hb < 0 or prng.chance(&"el_torso", 0.55)) else 11
			var ew_score := wb + (1 if sex == &"m" and g_mid >= 1.10 else 0) + (-1 if sex == &"f" else 0)
			tw = 13 if ew_score >= 2 else (9 if ew_score <= -1 else 11)
			belly = tw >= 11 and wealth != &"poor" and prng.chance(&"el_belly", 0.22)

	# Enforce exact SCALE.md height bounds per age band.
	var hbnd: Vector2i = HEIGHT_BOUNDS[age]
	var h_vox := leg_h + torso_h + 6
	while h_vox < hbnd.x:
		torso_h += 1
		h_vox = leg_h + torso_h + 6
	while h_vox > hbnd.y:
		if torso_h > 8:
			torso_h -= 1
		else:
			leg_h -= 1
		h_vox = leg_h + torso_h + 6

	var wbnd: Vector2i = WIDTH_BOUNDS[age]
	var width_vox := clampi(tw + 2, wbnd.x, wbnd.y)
	tw = width_vox - 2
	var rel_h := float(h_vox - hbnd.x) / maxf(1.0, float(hbnd.y - hbnd.x))
	var rel_w := float(width_vox - wbnd.x) / maxf(1.0, float(wbnd.y - wbnd.x)) if wbnd.y > wbnd.x else (0.5 + 0.25 * float(wb))
	return {
		&"leg_h": leg_h,
		&"torso_h": torso_h,
		&"tw": tw,
		&"belly": belly,
		&"age_band": age,
		&"height_vox": h_vox,
		&"width_vox": width_vox,
		&"rel_h": clampf(rel_h, 0.0, 1.0),
		&"rel_w": clampf(rel_w, 0.0, 1.0),
	}


# ================================================================== HAIR & BEARD

static func _choose_hair_style(sex: StringName, age: StringName, culture: StringName, dress: Dictionary, prng: _LookDraw) -> StringName:
	var base_w: Dictionary = (dress.get("hair_styles", {short = 3, long = 2, tied = 2, bald = 1}) as Dictionary).duplicate()
	var w := {}
	for k in base_w:
		w[StringName(String(k))] = float(base_w[k])

	if sex == &"f":
		w.erase(&"bald")
		w[&"long"] = float(w.get(&"long", 1.5)) * 1.6
		w[&"tied"] = float(w.get(&"tied", 1.5)) * 1.3
		w[&"bun"] = 2.6 if age in [&"adult", &"elder"] else 0.8
		w[&"braids"] = 2.8 if culture in [&"fjordfolk", &"clanfolk", &"hearthfolk", &"steppe_riders", &"canopy_kin"] else 1.8
		w[&"curls"] = 1.6
		w[&"short"] = float(w.get(&"short", 1.0)) * 0.45
	else:
		w[&"cropped"] = 2.2 if culture in [&"imperial", &"fenfolk", &"forgefolk"] else 1.0
		w[&"curls"] = 1.0 if age in [&"child", &"youth"] else 0.6
		if age == &"child" or age == &"youth":
			w.erase(&"bald")
			w.erase(&"receding")
			w[&"shaved"] = 0.0
		elif age == &"elder":
			w[&"bald"] = float(w.get(&"bald", 1.0)) * 2.2
			w[&"receding"] = 2.8
		else:
			w[&"receding"] = 0.7
			if culture == &"steppe_riders" or culture == &"forgefolk":
				w[&"shaved"] = 0.9
	return StringName(prng.pick_weighted(&"hair_style", w, &"short"))


static func _choose_beard(sex: StringName, age: StringName, dress: Dictionary, prng: _LookDraw) -> StringName:
	if sex != &"m" or age == &"child":
		return &""
	if age == &"youth":
		return &"stubble" if prng.chance(&"youth_stubble", 0.20) else &""
	var bw: Dictionary = dress.get("beards", {"": 3, "stubble": 2, "full": 2, "long": 1})
	var w := {}
	for k in bw:
		w[StringName(String(k))] = float(bw[k])
	w[&"short"] = float(w.get(&"short", 1.5))
	w[&"moustache"] = float(w.get(&"moustache", 1.0))
	if age == &"elder":
		w[&"full"] = float(w.get(&"full", 1.5)) * 1.5
		w[&"long"] = float(w.get(&"long", 1.0)) * 1.8
	return StringName(prng.pick_weighted(&"beard", w, &""))


# ================================================================== DRESS & ITEMS

static func _choose_dress_and_items(look: NpcLook, culture: StringName, dress: Dictionary, values: Dictionary,
		lin: Dictionary, sex: StringName, age: StringName, wealth: StringName, role: StringName,
		traits: Dictionary, cond: Dictionary, deeds: int, policies: Array, prng: _LookDraw, pal: VillagerPalette) -> void:
	var tiers: Dictionary = dress.get("tiers", {})
	var tier_d: Dictionary = tiers.get(String(wealth), tiers.get("common", {}))
	var role_all: Dictionary = dress.get("role_dress", {})
	var role_d: Dictionary = role_all.get(String(role), {})

	var tunic_g := _pick_group_or_empty(prng, &"tunic", tier_d.get("tunic", {tunic = 1.0}), pal, &"tunic")
	var trous_g := _pick_group_or_empty(prng, &"trous", tier_d.get("trous", {trous = 1.0}), pal, &"trous")
	var boot_g := _pick_group_or_empty(prng, &"boot", tier_d.get("boot", {boot = 1.0}), pal, &"boot")
	var belt_g := _pick_group_or_empty(prng, &"belt", tier_d.get("belt", {belt = 1.0}), pal, &"belt")
	var over_g := _pick_group_or_empty(prng, &"over", tier_d.get("over", {"": 1.0}), pal, &"")
	var accent_g := StringName(String(dress.get("accent_metal", {}).get(String(wealth), "iron")))
	if not pal.groups.has(accent_g):
		accent_g = &"iron"
	if culture == &"hedgefolk" and accent_g == &"iron":
		accent_g = &"copper"

	# Imperial sumptuary law: only nobles wear plum.
	if &"sumptuary" in policies and wealth != &"noble":
		if tunic_g == &"plum":
			tunic_g = &"madder"
		if over_g == &"plum":
			over_g = &"linen"

	# Apply culture role_dress palette overrides.
	if role_d.has("tunic") and (role_d.tunic as Array).size() > 0:
		var cand := StringName(String(prng.pick(&"role_tunic", role_d.tunic)))
		if pal.groups.has(cand):
			tunic_g = cand
	if role_d.has("over") and (role_d.over as Array).size() > 0:
		var cand := StringName(String(prng.pick(&"role_over", role_d.over)))
		if pal.groups.has(cand):
			over_g = cand

	# Base garment form & over kind.
	var garb := &"tunic"
	var over_kind := &""
	var skirt_g := &""
	var trim_g: StringName = lin.sett_b
	var sash_g := &""
	var hat_kind := &""
	var hat_g := &""
	var veil := false
	var feather := false
	var crown := false
	var lamp := false
	var sleeves := &"long"
	var collar := &"open" if prng.chance(&"collar", 0.62) else &"closed"
	var buckle := belt_g != &"" and prng.chance(&"buckle", 0.85)
	var back_item := &""
	var belt_items: Array[StringName] = []
	var chest_item := &""
	var face_items: Array[StringName] = []
	var held_item := &""
	var rings := false
	var beard_rings := false
	var tattoo := 0
	var soot := false

	# Interpret culture tier `over` group token (respect culture/role colour severity rather than forcing forest green).
	if over_g == &"apron":
		over_kind = &"apron"
		over_g = &"apron"
	elif over_g == &"coat":
		over_kind = &"coat"
		if culture == &"fenfolk" and (wealth in [&"wealthy", &"noble"] or role == &"priest" or tunic_g == &"black"):
			over_g = &"black"
		elif culture == &"forgefolk" and wealth == &"noble":
			over_g = tunic_g if tunic_g in [&"damask", &"madder"] else &"damask"
		elif culture == &"hedgefolk" and tunic_g in [&"plum", &"moss_dye", &"damask", &"mustard"]:
			over_g = tunic_g
	elif over_g == &"fur":
		over_kind = &"fur_cloak"
	elif over_g == &"feather_cape":
		over_kind = &"cloak"
	elif over_g != &"":
		over_kind = &"cloak" if prng.chance(&"over_cloak", 0.55) else &"coat"

	# Culture signature garment.
	var sg: Dictionary = dress.get("signature_garment", {})
	var sg_tok := StringName(String(sg.get("token", "")))
	var sg_tiers: Array = sg.get("tiers", [])
	var sg_rate := float(sg.get("rate", 0.0))
	if sg_tok != &"" and String(wealth) in sg_tiers and prng.chance(&"sig_garment", sg_rate):
		match sg_tok:
			&"wrap_skirt":
				garb = &"wrap_skirt"
				skirt_g = trous_g if trous_g != &"" else &"saffron"
			&"belted_plaid":
				garb = &"kilt"
				skirt_g = lin.sett_a
				over_kind = &"plaid"
				over_g = lin.sett_a
				trim_g = lin.sett_b
			&"starched_collar":
				over_kind = &"collar"
				over_g = &"linen"
			&"brooched_cloak":
				over_kind = &"fur_cloak" if (over_g == &"fur" or wealth in [&"wealthy", &"noble"]) else &"cloak"
				if over_g == &"":
					over_g = &"woad" if prng.chance(&"fjord_cloak_col", 0.5) else &"madder"
			&"leather_apron_with_tool_loops":
				if age != &"child":
					over_kind = &"leather_apron"
					over_g = &"apron"
			&"smock":
				over_kind = &"smock"
				if tunic_g == &"":
					tunic_g = &"undyed"
			&"patchwork_pointed_hood":
				hat_kind = &"pointed_hood"
				hat_g = tunic_g if tunic_g != &"" else &"moss_dye"
				trim_g = &"mustard" if hat_g != &"mustard" else &"plum"
			&"draped_mantle":
				over_kind = &"mantle"
				if over_g == &"" or over_g == tunic_g:
					var imp_cands: Array[StringName] = [&"madder", &"saffron", &"indigo", &"wool", &"linen"]
					if wealth == &"noble" or not (&"sumptuary" in policies):
						imp_cands.append(&"plum")
					imp_cands.erase(tunic_g)
					over_g = prng.pick(&"imp_mantle_col", imp_cands) if not imp_cands.is_empty() else &"madder"
			&"wrap_coat_with_sash":
				over_kind = &"wrap_coat"
				if over_g == &"":
					over_g = &"felt" if wealth == &"poor" else &"coat"
				sash_g = belt_g if belt_g != &"" else &"madder"
			&"head_wrap_and_veil":
				hat_kind = &"wrap"
				hat_g = over_g if over_g != &"" else &"linen"
				veil = (sex == &"f") or prng.chance(&"well_veil", 0.35)
				if garb == &"tunic":
					garb = &"robe"

	# Sex-appropriate base garment when not overridden by signature garment or uniform role.
	if garb == &"tunic" and sex == &"f" and role not in [&"guard", &"miner", &"executioner"]:
		if prng.chance(&"female_dress", 0.68):
			garb = &"dress"
			if tunic_g == &"":
				tunic_g = &"undyed"
	if garb == &"tunic" and trous_g == &"" and culture in [&"wellfolk", &"imperial"]:
		garb = &"robe" if culture == &"wellfolk" else &"tunic"
		if trous_g == &"":
			trous_g = &"undyed"

	# Culture-specific footwear, tattoos, and beard rings.
	if culture == &"fenfolk" and wealth in [&"poor", &"common"] and boot_g != &"" and prng.chance(&"clogs", 0.55):
		boot_g = &"plank"
	if culture == &"canopy_kin" and age != &"child":
		var tat_d: Dictionary = dress.get("tattoo", {})
		var rba: Dictionary = tat_d.get("rate_by_age", {})
		var tp := float(rba.get(String(age), 0.5 if age == &"youth" else 0.6))
		if deeds > 0 or prng.chance(&"canopy_tattoo", tp):
			tattoo = clampi(1 + (1 if (deeds >= 2 or age == &"elder") else 0), 1, 2)
	if str(culture) == "forgefolk" and str(look.feature(&"beard", &"")) == "long" and prng.chance(&"beard_rings", 0.65):
		beard_rings = true

	# Headwear from culture table (if not already set by signature garment).
	if hat_kind == &"":
		if role_d.has("headwear"):
			hat_kind = StringName(String(role_d.headwear))
		else:
			var hw: Dictionary = (dress.get("headwear", {"": 3, "cap": 2, "brim": 1, "hood": 1}) as Dictionary).duplicate()
			# European-style coifs/kerchiefs only for cultures where they fit (not tropical/steppe/desert/imperial).
			if sex == &"f" and age != &"child" and culture in [&"hearthfolk", &"fjordfolk", &"clanfolk", &"fenfolk", &"hedgefolk", &"forgefolk"]:
				hw[&"kerchief"] = 2.0
				hw[&"coif"] = 1.4
			if culture == &"steppe_riders":
				hw[&"fur_hat"] = 3.0
			if culture == &"hearthfolk" and role == &"farmer":
				hw[&"straw"] = 3.5
			hat_kind = StringName(prng.pick_weighted(&"headwear", hw, &""))

	# Role-driven clothing & occupation accessories.
	match role:
		&"smith", &"artisan":
			if age != &"child":
				over_kind = &"leather_apron" if role == &"smith" else &"apron"
				over_g = &"apron" if role == &"smith" else &"canvas"
				sleeves = &"rolled"
				belt_items.append(&"hammer" if prng.chance(&"smith_tool", 0.65) else &"tongs")
				if culture == &"forgefolk" or role == &"smith":
					soot = true
		&"baker", &"innkeeper":
			over_kind = &"apron"
			over_g = &"linen"
			sleeves = &"rolled"
			if role == &"baker":
				held_item = &"bowl"
			else:
				belt_items.append(&"purse")
		&"guard":
			if age != &"child":
				garb = &"tunic"
				over_kind = &"tabard"
				over_g = lin.sett_a if str(lin.sett_a) != str(tunic_g) else &"madder"
				sash_g = &""
				trim_g = accent_g
				hat_kind = &"helmet" if culture != &"wellfolk" else &"wrap"
				hat_g = (accent_g if accent_g in [&"iron", &"steel"] else &"steel") if hat_kind == &"helmet" else &"indigo"
				back_item = &"bow_case" if culture == &"steppe_riders" else &"shield"
				belt_items.append(&"dirk")
		&"priest":
			garb = &"robe"
			if over_kind == &"" or over_kind == &"apron":
				over_kind = &"stole"
				over_g = &"linen" if tunic_g != &"linen" else &"saffron"
			collar = &"closed"
			chest_item = &"beads" if prng.chance(&"priest_chest", 0.55) else &"pendant"
			held_item = &"book"
		&"healer":
			over_kind = &"apron"
			over_g = &"linen"
			chest_item = &"posy"
			held_item = &"basket"
		&"miner":
			if age != &"child":
				hat_kind = &"cap"
				hat_g = boot_g if boot_g != &"" else &"leather"
				lamp = true
				back_item = &"pick"
				sleeves = &"rolled"
				soot = true
		&"farmer":
			sleeves = &"rolled"
			if hat_kind == &"" and prng.chance(&"farm_straw", 0.55):
				hat_kind = &"straw"
				hat_g = &"straw"
			if age != &"child":
				if prng.chance(&"farm_tool", 0.55):
					back_item = &"spade"
				else:
					held_item = &"sickle"
				if prng.chance(&"farm_chew", 0.4):
					face_items.append(&"straw")
		&"herder":
			over_kind = &"cloak" if over_kind == &"" else over_kind
			if over_g == &"":
				over_g = &"undyed"
			belt_items.append(&"horn")
		&"fisher":
			sleeves = &"rolled"
			back_item = &"creel"
			if hat_kind == &"":
				hat_kind = &"cap"
		&"woodcutter":
			sleeves = &"rolled"
			if age != &"child":
				back_item = &"axe"
		&"hunter":
			if over_kind == &"":
				over_kind = &"cloak"
				over_g = &"moss_dye"
			if age != &"child":
				back_item = &"bow_case"
				belt_items.append(&"dirk")
		&"merchant":
			if over_kind == &"":
				over_kind = &"coat"
				over_g = &"black" if culture == &"fenfolk" and wealth in [&"wealthy", &"noble"] else (&"coat" if tunic_g != &"coat" else &"wool")
			belt_items.append(&"purse")
			if wealth in [&"poor", &"common"]:
				back_item = &"sack"
			else:
				rings = true
		&"bard":
			back_item = &"lute"
			hat_kind = &"brim"
			hat_g = trim_g if trim_g != &"" and trim_g != look.slot(&"hair") else (&"hat" if tunic_g != &"hat" else &"plum")
			feather = true
			collar = &"open"
		&"scholar", &"official":
			garb = &"robe" if role == &"scholar" else garb
			if over_kind == &"":
				over_kind = &"coat" if role == &"scholar" else &"mantle"
				over_g = &"linen" if culture == &"imperial" else (&"black" if culture == &"fenfolk" else &"wool")
			if age != &"child":
				face_items.append(&"spectacles")
				belt_items.append(&"scroll_case")
				held_item = &"tablet" if culture == &"imperial" else &"book"
		&"noble", &"ruler":
			hat_kind = &"circlet"
			hat_g = &"gold"
			crown = (role == &"ruler")
			rings = true
			chest_item = &"brooch" if prng.chance(&"noble_chest", 0.55) else &"pendant"
			if over_kind == &"":
				over_kind = &"fur_cloak" if culture in [&"fjordfolk", &"clanfolk", &"forgefolk"] else &"mantle"
				over_g = &"damask" if tunic_g != &"damask" else &"plum"
		&"executioner":
			if age != &"child":
				garb = &"tunic"
				tunic_g = &"black"
				trous_g = &"black"
				over_kind = &""
				over_g = &""
				hat_kind = &"exec_hood"
				hat_g = &"black"
				back_item = &"axe"
		&"beggar":
			tunic_g = &"rag"
			trous_g = &"rag"
			over_kind = &""
			if prng.chance(&"beggar_barefoot", 0.5):
				boot_g = &""
			held_item = &"bowl"

	# Culture flavour props & trait tells (keeping clutter clean and readable, STYLE_RULES N7).
	if age != &"child":
		var belt_cap := 1 if back_item != &"" else 2
		if culture == &"clanfolk" and belt_items.size() < belt_cap and prng.chance(&"sporran", 0.45):
			belt_items.append(&"sporran")
		if culture == &"fjordfolk" and back_item == &"" and belt_items.size() < belt_cap and prng.chance(&"fjord_horn", 0.35):
			belt_items.append(&"horn")
		if culture == &"canopy_kin" and face_items.is_empty() and prng.chance(&"ear_flower", 0.55):
			face_items.append(&"flower")
		if culture == &"imperial" and wealth in [&"wealthy", &"noble"] and hat_kind == &"" and face_items.is_empty() and prng.chance(&"laurel", 0.35):
			face_items.append(&"laurel")
		if culture in [&"hearthfolk", &"fenfolk"] and face_items.is_empty() and sex == &"m" and prng.chance(&"pipe", 0.25):
			face_items.append(&"pipe")

		# Trait visual tells.
		if int(traits.get(&"greedy", 0)) >= 35:
			rings = true
			if not (&"purse" in belt_items) and belt_items.size() < belt_cap:
				belt_items.append(&"purse")
		if int(traits.get(&"pious", 0)) >= 35:
			collar = &"closed"
			if chest_item == &"":
				chest_item = &"beads"
		if int(traits.get(&"bold", 0)) >= 40 and not (&"dirk" in belt_items) and belt_items.size() < belt_cap:
			belt_items.append(&"dirk")
		if int(traits.get(&"ambitious", 0)) >= 35 and chest_item == &"":
			chest_item = &"brooch"
		if int(traits.get(&"hot", 0)) >= 40:
			sleeves = &"rolled"
			collar = &"open"
	else:
		# Children keep lightweight, safe visual props only (no adult crowns, executioner masks, or bare chests).
		back_item = &""
		belt_items.clear()
		face_items.clear()
		chest_item = &""
		rings = false
		beard_rings = false
		lamp = false
		crown = false
		veil = false
		feather = false
		if culture == &"canopy_kin" and prng.chance(&"child_flower", 0.5):
			face_items.append(&"flower")
		elif prng.chance(&"child_basket", 0.25):
			held_item = &"basket"
		if hat_kind in [&"helmet", &"exec_hood", &"circlet"]:
			hat_kind = &""
			hat_g = &""
		if tunic_g == &"":
			tunic_g = prng.pick(&"child_tunic", [&"hibiscus", &"saffron", &"indigo"]) if culture == &"canopy_kin" else &"linen"

	# Veils belong strictly to head wraps; executioner masks hide face items & decorative headwear extras.
	if hat_kind != &"wrap":
		veil = false
	if hat_kind == &"exec_hood":
		face_items.clear()
		veil = false
		crown = false
		feather = false
		lamp = false

	# Ensure Canopy Kin wrap skirts contrast cleanly with bare/olive skin (never flesh-toned skirt on olive/fair skin).
	if garb == &"wrap_skirt" and skirt_g == &"undyed" and (look.slot(&"skin") in [&"skin_olive", &"skin", &"skin_fair"] or age == &"child" or tunic_g == &""):
		skirt_g = &"indigo" if tunic_g != &"indigo" else &"saffron"
	if garb == &"wrap_skirt" and skirt_g == tunic_g and tunic_g != &"":
		skirt_g = &"indigo" if tunic_g != &"indigo" else &"saffron"

	# Palette group pre-harmonization BEFORE hat colour selection (STYLE_RULES §9 N6):
	if belt_g in [&"belt", &"leather"] and boot_g in [&"boot", &"leather", &"plank"] and boot_g != tunic_g:
		belt_g = boot_g
	if garb in [&"kilt", &"wrap_skirt"] and skirt_g != &"":
		trous_g = skirt_g
	elif garb in [&"robe", &"dress"]:
		trous_g = boot_g if boot_g != &"" else (tunic_g if tunic_g != &"" else &"undyed")
	if over_kind != &"wrap_coat":
		sash_g = &""

	# Pick hat colour if hat_kind was chosen without an explicit hat_g (prefer existing outfit palette for N6 cohesion).
	if hat_kind != &"" and hat_g == &"":
		match hat_kind:
			&"straw":
				hat_g = &"straw"
			&"helmet":
				hat_g = accent_g if accent_g in [&"iron", &"steel"] else &"steel"
			&"circlet":
				hat_g = accent_g
			&"fur_hat":
				hat_g = &"fur"
			&"kerchief", &"coif":
				hat_g = &"linen" if prng.chance(&"ker_white", 0.6) else (over_g if over_g != &"" else (tunic_g if tunic_g != &"" else &"madder"))
			&"wrap":
				hat_g = &"linen" if prng.chance(&"wrap_white", 0.5) else &"indigo"
			_:
				var cands: Array[StringName] = []
				for existing: StringName in [over_g, belt_g, boot_g, trous_g, tunic_g, lin.sett_a]:
					if existing != &"" and existing != look.slot(&"hair") and pal.groups.has(existing) and not (existing in cands):
						cands.append(existing)
				if cands.size() < 2:
					for fallback_c: StringName in [&"hat", &"coat", &"leather", &"wool"]:
						if cands.size() < 3 and fallback_c != look.slot(&"hair") and not (fallback_c in cands):
							cands.append(fallback_c)
				hat_g = prng.pick(&"hat_col", cands) if not cands.is_empty() else &"hat"

	# Contrast guards so layers read cleanly at Barony scale (STYLE_RULES N5/N6).
	if tunic_g != &"" and trous_g == tunic_g and garb == &"tunic" and not (culture == &"fenfolk" and tunic_g == &"black") and role != &"executioner":
		trous_g = &"trous" if tunic_g != &"trous" else &"leather"
	if tunic_g != &"" and belt_g == tunic_g:
		belt_g = boot_g if (boot_g != &"" and boot_g != tunic_g) else (&"belt" if tunic_g != &"belt" else &"leather")
	if hat_kind != &"" and hat_kind != &"exec_hood" and hat_g == look.slot(&"hair"):
		hat_g = over_g if (over_g != &"" and over_g != look.slot(&"hair")) else (tunic_g if (tunic_g != &"" and tunic_g != look.slot(&"hair")) else &"hat")
	if over_kind in [&"cloak", &"fur_cloak", &"mantle", &"stole", &"tabard", &"apron", &"leather_apron"] and over_g == tunic_g:
		if tunic_g == &"linen":
			var alt_o: Array[StringName] = [&"madder", &"indigo", &"saffron", &"wool"]
			over_g = prng.pick(&"over_contrast_col", alt_o)
		else:
			over_g = &"linen"

	# Final N6 garment slot budget guard (<= 6 distinct garment/material slot groups on 100% of figures).
	var uses_trim := garb == &"kilt" or over_kind in [&"tabard", &"plaid"] or hat_kind == &"pointed_hood" or (hat_kind == &"brim" and feather) or back_item == &"shield"
	if not uses_trim:
		trim_g = &""
	var _count_slots := func() -> int:
		var s := {}
		for g_item: StringName in [tunic_g, trous_g, boot_g, belt_g, accent_g,
				over_g if over_kind != &"" else &"", hat_g if hat_kind != &"" else &"",
				skirt_g, trim_g, sash_g]:
			if g_item != &"":
				s[g_item] = true
		return s.size()
	if float(_count_slots.call()) > 6 and trim_g != &"" and trim_g != accent_g:
		trim_g = accent_g
	if float(_count_slots.call()) > 6 and sash_g != &"" and belt_g != &"":
		sash_g = belt_g
	if float(_count_slots.call()) > 6 and hat_kind != &"" and hat_kind not in [&"exec_hood", &"circlet", &"helmet"]:
		for cand_h: StringName in [over_g, tunic_g, boot_g, trous_g]:
			if cand_h != &"" and cand_h != look.slot(&"hair"):
				hat_g = cand_h
				break
	if float(_count_slots.call()) > 6 and belt_g != &"" and boot_g != &"" and boot_g != tunic_g:
		belt_g = boot_g

	# Wear & patches from wealth, condition, and thrift culture value.
	var patches := 0
	var thrift_raw: Variant = values.get("thrift", 0.0)
	var thrift_v := float(thrift_raw) if (thrift_raw is int or thrift_raw is float) else 0.0
	if role == &"beggar":
		patches = prng.range_i(&"beggar_patch", 3, 4)
	elif int(cond.level) < 180:
		patches = clampi((220 - int(cond.level)) / 50, 1, 4)
	elif wealth == &"poor" and prng.chance(&"poor_patch", 0.55):
		patches = prng.range_i(&"poor_patch_n", 1, 2)
	elif thrift_v >= 0.6 and prng.chance(&"thrift_patch", 0.28):
		patches = 1
	if bool(cond.sooty):
		soot = true

	# Commit garment slots (empty string = bare/absent).
	if tunic_g != &"":
		look.slots[&"tunic"] = tunic_g
	if trous_g != &"":
		look.slots[&"trous"] = trous_g
	if boot_g != &"":
		look.slots[&"boot"] = boot_g
	if belt_g != &"":
		look.slots[&"belt"] = belt_g
	look.slots[&"accent"] = accent_g
	if over_kind != &"" and over_g != &"":
		look.slots[&"over"] = over_g
		if over_kind in [&"apron", &"leather_apron"]:
			look.slots[&"apron"] = over_g
	if hat_kind != &"" and hat_g != &"":
		look.slots[&"hat"] = hat_g
	if skirt_g != &"":
		look.slots[&"skirt"] = skirt_g
	if trim_g != &"" and pal.groups.has(trim_g):
		look.slots[&"trim"] = trim_g
	if sash_g != &"" and pal.groups.has(sash_g):
		look.slots[&"sash"] = sash_g
	if veil:
		look.slots[&"veil"] = hat_g if hat_g != &"" else &"linen"

	look.accessories = {
		&"garb": garb,
		&"over": over_kind,
		&"collar": collar,
		&"sleeves": sleeves,
		&"buckle": buckle,
		&"hat": hat_kind,
		&"veil": veil,
		&"feather": feather,
		&"crown": crown,
		&"lamp": lamp,
		&"back": back_item,
		&"belt_items": belt_items,
		&"chest": chest_item,
		&"face_items": face_items,
		&"held": held_item,
		&"rings": rings,
		&"beard_rings": beard_rings,
		&"tattoo": tattoo,
		&"patches": patches,
		&"soot": soot,
	}


static func _apply_wounds(look: NpcLook, wounds: int, gore: StringName, culture: StringName, role: StringName, wealth: StringName, prng: _LookDraw) -> void:
	if wounds == 0:
		return
	var eff := wounds
	if gore == &"off":
		eff &= ~GORE_OFF_FORBIDDEN_WOUNDS
	if eff == 0:
		return
	var masked := StringName(String(look.acc(&"hat", &""))) == &"exec_hood"
	if (eff & (1 << 0)) != 0 and not masked:
		look.face[&"scar"] = true
	if (eff & (1 << 1)) != 0 and not masked:
		if prng.chance(&"eyepatch_vs_milky", 0.65):
			look.face[&"eyepatch"] = true
		else:
			look.face[&"milky_eye"] = true
	if (eff & (1 << 2)) != 0 and not masked:
		look.face[&"crooked_nose"] = true
	if (eff & (1 << 3)) != 0 and not masked:
		look.face[&"torn_ear"] = true
	if (eff & (1 << 4)) != 0:
		look.face[&"lost_fingers"] = true
	if (eff & (1 << 5)) != 0:
		look.face[&"sling"] = true
		look.accessories[&"held"] = &""    # broken right arm cannot hold a basket/book
	if (eff & (1 << 6)) != 0:
		look.face[&"lame_leg"] = true
	if (eff & (1 << 7)) != 0:
		look.face[&"broken_ribs"] = true
	if (eff & (1 << 8)) != 0:
		look.face[&"bandage"] = true
		if not masked:
			look.accessories[&"hat"] = &"" # show the head bandage clearly and clear dead hat metadata
			look.accessories[&"veil"] = false
			look.accessories[&"crown"] = false
			look.accessories[&"feather"] = false
			look.accessories[&"lamp"] = false
			look.slots.erase(&"hat")
			look.slots.erase(&"veil")
	if (eff & (1 << 9)) != 0:
		look.face[&"burn"] = true
	if (eff & (1 << 10)) != 0:
		look.face[&"frostbite"] = true
	if (eff & (1 << 11)) != 0:
		look.face[&"chest_scar"] = true
	if (eff & (1 << 12)) != 0 and not masked:
		look.face[&"lost_teeth"] = true
	if (eff & (1 << 13)) != 0:
		look.face[&"shaky_hands"] = true
	if (eff & (1 << 14)) != 0 and not masked:
		look.face[&"brand"] = true
	if (eff & (1 << 15)) != 0:
		look.face[&"lost_hand"] = true
		var hook_p := 0.85 if (culture == &"forgefolk" or role in [&"smith", &"artisan"] or wealth in [&"wealthy", &"noble"]) else 0.5
		look.face[&"hook"] = prng.chance(&"hook_prosthetic", hook_p)
		look.accessories[&"held"] = &""


# ================================================================== HELPERS

static func _norm_int(v: Variant, fallback: int) -> int:
	if typeof(v) == TYPE_NIL:
		return fallback
	if v is int:
		return int(v)
	if v is float:
		return roundi(float(v))
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_int():
			return int(s)
	return fallback


static func _norm_float(v: Variant, fallback: float) -> float:
	if typeof(v) == TYPE_NIL:
		return fallback
	if v is float or v is int:
		return float(v)
	if v is String or v is StringName:
		var s := String(v).strip_edges()
		if s.is_valid_float():
			return float(s)
	return fallback


static func _norm_val(v: Variant) -> String:
	if v == null:
		return ""
	if v is bool:
		return "true" if bool(v) else "false"
	if v is int:
		return str(int(v))
	if v is float:
		var fv := float(v)
		if is_equal_approx(fv, round(fv)):
			return str(roundi(fv))
		return str(fv)
	return String(v)


static func _resolve_look(look_in: Variant) -> NpcLook:
	if look_in is NpcLook:
		return look_in
	if look_in is Dictionary:
		var d: Dictionary = look_in
		if d.has("archetype") and d.has("slots") and d.has("face"):
			return NpcLook.from_dict(d)
		return look_for(d)
	return look_for({person_seed = 1})


static func _norm_sex(v: Variant, prng: _LookDraw) -> StringName:
	if typeof(v) == TYPE_NIL:
		return &"m" if prng.chance(&"sex", 0.5) else &"f"
	if v is int or v is float:
		return &"f" if roundi(float(v)) == 1 else &"m"
	if v is String or v is StringName:
		var s := String(v).strip_edges().to_lower()
		if s == "f" or s == "female" or s == "woman":
			return &"f"
		if s == "m" or s == "male" or s == "man":
			return &"m"
	return &"m" if prng.chance(&"sex", 0.5) else &"f"


static func _norm_age(v: Variant) -> StringName:
	if typeof(v) == TYPE_NIL:
		return &"adult"
	if v is int or v is float:
		return AGE_BANDS[clampi(roundi(float(v)), 0, AGE_BANDS.size() - 1)]
	if not (v is String or v is StringName):
		return &"adult"
	var s := String(v).strip_edges().to_lower()
	match s:
		"child", "kid", "0":
			return &"child"
		"youth", "teen", "young", "1":
			return &"youth"
		"elder", "old", "aged", "3":
			return &"elder"
		_:
			return &"adult"


static func _norm_wealth(v: Variant) -> StringName:
	if typeof(v) == TYPE_NIL:
		return &"common"
	if v is int or v is float:
		var idx := clampi(roundi(float(v)), 0, WEALTH_TIERS.size() - 1)
		return WEALTH_TIERS[idx]
	if not (v is String or v is StringName):
		return &"common"
	var s := String(v).strip_edges().to_lower()
	for t: StringName in WEALTH_TIERS:
		if s == String(t):
			return t
	return &"common"


static func _norm_role(v: Variant) -> StringName:
	if typeof(v) == TYPE_NIL or not (v is String or v is StringName):
		return &"commoner"
	var s := String(v).strip_edges().to_lower()
	if s.begins_with("role."):
		s = s.substr(5)
	if s == "":
		return &"commoner"
	var sn := StringName(s)
	return ROLE_ALIASES.get(sn, sn)


static func _norm_traits(v: Variant, culture: StringName) -> Dictionary:
	var means := CultureDress.trait_means(culture)
	var out := {}
	for t: StringName in TRAIT_ORDER:
		out[t] = roundi(float(means.get(String(t), 0.0)) * 0.4)
	if typeof(v) == TYPE_NIL:
		return out
	if v is Array:
		var arr: Array = v
		for i in mini(arr.size(), TRAIT_ORDER.size()):
			if typeof(arr[i]) != TYPE_NIL:
				out[TRAIT_ORDER[i]] = clampi(_norm_int(arr[i], int(out[TRAIT_ORDER[i]])), -100, 100)
	elif v is Dictionary:
		var d: Dictionary = v
		for k in d:
			if typeof(d[k]) == TYPE_NIL:
				continue
			var kn := StringName(String(k).to_lower())
			if out.has(kn):
				out[kn] = clampi(_norm_int(d[k], int(out[kn])), -100, 100)
	return out


static func _norm_wounds(v: Variant) -> int:
	if typeof(v) == TYPE_NIL:
		return 0
	if v is int or v is float:
		return roundi(float(v)) & 0xFFFF
	var mask := 0
	if v is Array:
		for item in v:
			if typeof(item) == TYPE_NIL:
				continue
			if item is int or item is float:
				mask |= (1 << clampi(roundi(float(item)), 0, 15))
			elif item is String or item is StringName:
				var s := String(item).strip_edges().to_lower()
				if s.begins_with("wound."):
					s = s.substr(6)
				var sn := StringName(s)
				if WOUND_BITS.has(sn):
					mask |= (1 << int(WOUND_BITS[sn]))
	return mask & 0xFFFF


static func _norm_condition(v: Variant) -> Dictionary:
	if typeof(v) == TYPE_NIL:
		return {level = 255, sooty = false}
	if v is int or v is float:
		var fv := float(v)
		# Only strictly fractional floats in (0.0, 1.0) are treated as normalized [0, 1] ratios;
		# integer-valued floats (e.g. JSON-decoded `1.0` from `{condition: 1}`) stay in 0..255!
		var lvl := roundi(fv * 255.0) if (v is float and fv > 0.0 and fv < 1.0) else clampi(roundi(fv), 0, 255)
		return {level = lvl, sooty = false}
	if not (v is String or v is StringName):
		return {level = 255, sooty = false}
	var s := String(v).strip_edges().to_lower()
	match s:
		"worn":
			return {level = 140, sooty = false}
		"ragged", "tattered":
			return {level = 55, sooty = false}
		"sooty", "ashy":
			return {level = 165, sooty = true}
		"injured", "battered":
			return {level = 110, sooty = false}
		_:
			return {level = 255, sooty = false}


static func _norm_deeds(v: Variant) -> int:
	if typeof(v) == TYPE_NIL:
		return 0
	if v is Array:
		return (v as Array).size()
	return maxi(0, _norm_int(v, 0))


static func _pick_group(rng: _LookDraw, stream: StringName, weights: Dictionary, pal: VillagerPalette, fallback: StringName) -> StringName:
	var clean := {}
	for k in weights:
		var sn := StringName(String(k))
		if sn != &"" and pal.groups.has(sn):
			clean[sn] = float(weights[k])
	if clean.is_empty():
		return fallback
	return StringName(rng.pick_weighted(stream, clean, fallback))


static func _pick_group_or_empty(rng: _LookDraw, stream: StringName, weights: Dictionary, pal: VillagerPalette, fallback: StringName) -> StringName:
	var clean := {}
	for k in weights:
		var sn := StringName(String(k))
		if sn == &"" or pal.groups.has(sn):
			clean[sn] = float(weights[k])
	if clean.is_empty():
		return fallback
	return StringName(rng.pick_weighted(stream, clean, fallback))


static func _posture_tag(age: StringName, wounds: int) -> StringName:
	if (wounds & (1 << 5)) != 0:
		return &"sling"
	if (wounds & (1 << 7)) != 0:
		return &"hunched"
	if (wounds & (1 << 6)) != 0:
		return &"limp"
	if age == &"elder":
		return &"stooped"
	if age == &"child":
		return &"lively"
	return &"upright"


static func _add_rad(p: Dictionary, bone: StringName, v: Vector3) -> void:
	p[bone] = (p.get(bone, Vector3.ZERO) as Vector3) + v


static func _hash_volume(vol: VoxelVolume, bones: PackedByteArray, sz: Vector3i, held_d: Dictionary = {}) -> int:
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	var hdr := PackedByteArray()
	hdr.resize(12)
	hdr.encode_s32(0, sz.x)
	hdr.encode_s32(4, sz.y)
	hdr.encode_s32(8, sz.z)
	hc.update(hdr)
	hc.update(vol.get_data())
	hc.update(bones)
	if not held_d.is_empty() and held_d.has("volume"):
		var hv: VoxelVolume = held_d.volume
		var off: Vector3 = held_d.get("offset", Vector3.ZERO)
		var ohdr := PackedByteArray()
		ohdr.resize(12)
		ohdr.encode_s32(0, roundi(off.x * 16.0))
		ohdr.encode_s32(4, roundi(off.y * 16.0))
		ohdr.encode_s32(8, roundi(off.z * 16.0))
		hc.update(ohdr)
		hc.update(hv.get_data())
	return hc.finish().decode_s64(0)


static func _measure_bounds(vol: VoxelVolume, b: VillagerBodyBuilder) -> Dictionary:
	var sz := vol.get_size()
	var data := vol.get_data()
	var plane := sz.x * sz.z
	var min_p := Vector3i(sz.x, sz.y, sz.z)
	var max_p := Vector3i(-1, -1, -1)
	var body_min_x := sz.x
	var body_max_x := -1
	var bare_max_y := -1
	var solid := 0
	for y in sz.y:
		var yoff := y * plane
		for z in sz.z:
			var zoff := yoff + z * sz.x
			for x in sz.x:
				var id := data[zoff + x]
				if id == 0:
					continue
				solid += 1
				min_p = min_p.min(Vector3i(x, y, z))
				max_p = max_p.max(Vector3i(x, y, z))
				var layer := b.layers[x + sz.x * (y + sz.y * z)]
				if y <= b.h0 + 7 and layer != VillagerBodyBuilder.L_ACC:
					bare_max_y = maxi(bare_max_y, y)
				if layer != VillagerBodyBuilder.L_HAT and layer != VillagerBodyBuilder.L_ACC:
					if y < b.h0 and y >= b.ty + 2:
						body_min_x = mini(body_min_x, x)
						body_max_x = maxi(body_max_x, x)
	return {
		solid = solid,
		min = min_p,
		max = max_p,
		total_h = max_p.y - min_p.y + 1 if solid > 0 else 0,
		bare_h = bare_max_y - min_p.y + 1 if bare_max_y >= 0 else 0,
		body_w = body_max_x - body_min_x + 1 if body_max_x >= 0 else 0,
		head_h = 8,
	}


static func _default_mat() -> ShaderMaterial:
	if _shared_mat == null:
		_shared_mat = ShaderMaterial.new()
		_shared_mat.shader = load("res://shaders/voxel.gdshader")
		_shared_mat.set_shader_parameter(&"conditions", 0.0)
		_shared_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	return _shared_mat


static func _default_glow() -> ShaderMaterial:
	if _shared_glow == null:
		_shared_glow = ShaderMaterial.new()
		_shared_glow.shader = load("res://shaders/voxel_glow.gdshader")
	return _shared_glow


static func _set_dist(a: Array, b: Array) -> float:
	var u := {}
	var inter := 0
	for x in a:
		u[_norm_val(x)] = 1
	for y in b:
		var sy := _norm_val(y)
		if u.has(sy):
			inter += 1
		else:
			u[sy] = 1
	if u.is_empty():
		return 0.0
	return 1.0 - float(inter) / float(u.size())


## Approximate CIELAB (D65) Euclidean deltaE between primary shades of two palette groups.
static func _group_delta_e(pal: VillagerPalette, ga: StringName, gb: StringName, shift_a: int, shift_b: int) -> float:
	if not pal.groups.has(ga) or not pal.groups.has(gb):
		return 40.0 if ga != gb else 0.0
	var arr_a: Array = pal.groups[ga]
	var arr_b: Array = pal.groups[gb]
	var ca := pal.color_of(int(arr_a[clampi(shift_a, 0, arr_a.size() - 1)]))
	var cb := pal.color_of(int(arr_b[clampi(shift_b, 0, arr_b.size() - 1)]))
	return _srgb_to_lab(ca).distance_to(_srgb_to_lab(cb))


static func _srgb_to_lab(c: Color) -> Vector3:
	var lin := c.srgb_to_linear()
	var x := (lin.r * 0.4124564 + lin.g * 0.3575761 + lin.b * 0.1804375) / 0.95047
	var y := (lin.r * 0.2126729 + lin.g * 0.7151522 + lin.b * 0.0721750) / 1.00000
	var z := (lin.r * 0.0193339 + lin.g * 0.1191920 + lin.b * 0.9503041) / 1.08883
	var fx := _lab_f(x)
	var fy := _lab_f(y)
	var fz := _lab_f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


static func _lab_f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else (7.787 * t + 16.0 / 116.0)
