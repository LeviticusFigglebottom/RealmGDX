class_name FigureSpec
extends RefCounted
## Reads a rig description (RigParts.describe's shape, with the NpcLook, palette and kit it was built from) and says
## what FigureBody / FigureHead / FigureGear should sculpt: one flat dictionary of sizes, materials, clothes, kit
## pieces and face parts. Nothing new is decided about a person here except what the old figure could not show
## (which of four eye shapes a villager has), and that comes from the look's own seed, so the same look always gives
## the same person. `look.face.sculpt` (a dictionary) overrides any face part by name: how the named cast are drawn.

const HERO_KITS := {
	&"man_at_arms": {tunic = &"gear_madder", trous = &"gear_hose", boot = &"gear_leather", belt = &"gear_leather", glove = &"gear_leather", metal = &"gear_iron",
		pieces = {boots = 3, arms = "quilt", mail_sleeve = true, mail_collar = true, badge = true, spaulder_r = 1, spaulder_l = 1}},
	&"ranger": {tunic = &"gear_undyed", trous = &"gear_hose", boot = &"gear_hide", belt = &"gear_hide", metal = &"gear_iron",
		pieces = {boots = 2, jerkin = &"gear_leather", bracers = &"gear_leather", mantle = &"gear_moss", hood_roll = true}},
	&"hedge_mage": {tunic = &"gear_undyed", trous = &"gear_hose", boot = &"gear_leather", belt = &"gear_hide", metal = &"gear_latten",
		pieces = {boots = 1, mantle = &"gear_ochre", cord = true, hem = 3.4}, wide_sleeve = true},
	&"spellblade": {tunic = &"gear_leather", trous = &"gear_hose", boot = &"gear_leather", belt = &"gear_hide", glove = &"gear_leather", metal = &"gear_latten",
		pieces = {boots = 3, arms = "quilt", mail_sleeve = true, sash = true, spaulder_r = 1, spaulder_l = 1}},
	&"plain": {tunic = &"gear_undyed", trous = &"gear_hose", boot = &"gear_hide", belt = &"gear_leather", metal = &"gear_iron", pieces = {boots = 2}},
	&"traveller": {tunic = &"gear_undyed", trous = &"gear_hose", boot = &"gear_hide", belt = &"gear_hide", metal = &"gear_iron",
		pieces = {boots = 2, jerkin = &"gear_leather", bracers = &"gear_leather", mantle = &"gear_woad", hood_roll = true}},
	&"soldier": {tunic = &"gear_madder", trous = &"gear_hose", boot = &"gear_leather", belt = &"gear_leather", glove = &"gear_leather", metal = &"gear_iron", hat = "nasal_helm",
		pieces = {boots = 3, arms = "quilt", mail_sleeve = true, mail_collar = true, badge = true, spaulder_r = 1, spaulder_l = 1}},
	&"knight": {tunic = &"gear_mail", trous = &"gear_mail", boot = &"gear_iron", belt = &"gear_leather", glove = &"gear_iron", metal = &"gear_latten", hat = "bascinet",
		pieces = {boots = 1, plate = true, arms = "mail", spaulder_r = 2, spaulder_l = 2}},
}
const NPC_KITS := {
	&"watch": {boot = &"gear_leather", glove = &"gear_leather", pieces = {boots = 3, arms = "quilt", mail_collar = true, spaulder_r = 1, spaulder_l = 1}, worn = true},
	&"sergeant": {boot = &"gear_leather", glove = &"gear_leather", pieces = {boots = 1, arms = "mail", mail_collar = true, mail_shirt = true, greaves = true, bracers = &"gear_iron", spaulder_r = 2, spaulder_l = 2}, worn = true},
	&"outlaw": {tunic = &"gear_rag", trous = &"gear_hose", boot = &"gear_hide", belt = &"gear_undyed", pieces = {boots = 2, bracers = &"gear_hide", jerkin = &"gear_hide", laced = false, cord = true, half_mask = true}},
	&"working": {boot = &"gear_hide", belt = &"gear_leather", pieces = {boots = 2}},
	&"aproned": {boot = &"gear_leather", belt = &"gear_leather", pieces = {boots = 1}, over = "apron", over_group = &"gear_undyed"},
	&"smith": {boot = &"gear_leather", belt = &"gear_hide", pieces = {boots = 3}, over = "leather_apron", over_group = &"gear_leather"},
	&"robed": {boot = &"gear_leather", belt = &"gear_undyed", pieces = {boots = 1, cord = true}},
	&"child": {boot = &"gear_hide", belt = &"gear_undyed", pieces = {boots = 1, cord = true}},
}
const BASE_GROUPS := {iron = &"gear_iron", mail = &"gear_mail", padding = &"gear_undyed", latten = &"gear_latten", dark = &"gear_dark", leather = &"gear_leather",
	rag = &"gear_rag", badge = &"gear_bone", cord = &"gear_bone", sash_cloth = &"gear_madder", linen = &"linen", fur = &"fur"}
const FALLBACK := {
	iron = ["#a9a7a0", "#7c7b76", "#63625f", "#4b4a48"], mail = ["#6d6c69", "#51504e", "#3c3c3b", "#29292a"], padding = ["#8d826b", "#776d59", "#615948", "#4a4438"],
	latten = ["#a88c48", "#826c34", "#5c4b24"], dark = ["#262627", "#19191a", "#101011"], leather = ["#573b2b", "#452e22", "#34231a", "#251912"],
	rag = ["#5a4a40", "#483b33", "#362c27", "#26201c"], badge = ["#b0a58a", "#948a73", "#786f5d"], cord = ["#b0a58a", "#948a73", "#786f5d"], sash_cloth = ["#74352a", "#602b22", "#4d231d", "#3b1b17"],
	linen = ["#e0d6c0", "#c4b89e", "#a0947c", "#7c715c"], fur = ["#9a8466", "#7e6a50", "#62523e", "#46392a"],
}
const METALS := [&"iron", &"mail", &"latten", &"metal"]

var o: FigureOps
var pal: VoxelPalette
var out := {}


## All that makes one side of a person differ from the other. None of it changes a limb: it lies on top.
const ONE_SIDED := {
	patches = "rags sewn on the right thigh and the left arm",
	wounds = "a lost hand, lost fingers, a burnt forearm",
	sash = "the sash's end hangs on the left thigh",
	spaulders = "a soldier of fortune's single shoulder plate",
	drapes = "a toga or a palla over the left shoulder, a coat folded to the right, a satchel, a brooch, patches of patchwork",
}


static func even(s: Dictionary) -> void:
	s.patches = 0
	s.wounds = {}
	s.mats.erase(&"sash")
	for x: String in ["toga", "palla", "patchwork", "brooch"]:
		(s.get("extras", {}) as Dictionary).erase(x)
	s.bands = (s.get("bands", []) as Array).filter(func(e: Array) -> bool: return str(e[0]) != "overwrap")
	if str(s.back) == "satchel":
		s.back = ""
	if float(s.pieces.get("spaulder_r", 0)) != float(s.pieces.get("spaulder_l", 0)):
		s.pieces.erase("spaulder_r")
		s.pieces.erase("spaulder_l")


## The spec of a description, its materials registered on `ops`; {} when the figure is not one this sculptor draws.
static func from_desc(rd: Dictionary, ops: FigureOps) -> Dictionary:
	var look: NpcLook = rd.get("look")
	if not is_instance_valid(look) or not is_instance_valid(rd.get("palette")) or not (rd.get("bind", {}) as Dictionary).is_empty():
		return {}
	if not look.archetype in [&"villager", &"hero"]:
		return {}
	var f := FigureSpec.new()
	f.o = ops
	f.pal = rd.palette
	return f._read(rd, look)


func _group(name: StringName) -> StringName:
	if pal.groups.has(name) and not (pal.groups[name] as Array).is_empty():
		return name
	var b: StringName = GearLayers.NPC_BORROW.get(name, &"")
	return b if pal.groups.has(b) else &""


func _mat(role: StringName, group: StringName) -> void:
	var g := _group(group)
	if g == &"gear_mail":
		# Its darkest paint is met only where the light is gone too (under a belt, inside an arm): shade upon shade, and it read as a hole
		# (25 December). Two thirds of the lit rings is as dark as the paint goes; the rest is the light's own.
		var ramp := FigureOps.full_ramp(_colours(g))
		for i in range(2, ramp.size()):
			ramp[i] = (ramp[1] as Color).lerp(Color.BLACK, 0.11 * (i - 1))
		out.mats[role] = o.mat(role, ramp, GearLayers.GROUPS[g][1])
	elif g != &"":
		out.mats[role] = o.mat_group(pal, g, role)
	elif GearLayers.GROUPS.has(group):
		out.mats[role] = o.mat(role, FigureOps.full_ramp(GearLayers.GROUPS[group][0]), GearLayers.GROUPS[group][1])


func _colours(group: StringName, shift := 0) -> Array:
	var ids: Array = pal.groups.get(group, [])
	var r: Array = []
	for i in ids.size():
		r.append(pal.color_of(int(ids[clampi(i + shift, 0, ids.size() - 1)])))
	return r


func _read(rd: Dictionary, look: NpcLook) -> Dictionary:
	var hero: bool = look.archetype == &"hero"
	var joints := {}
	for b: StringName in rd.joints:
		joints[b] = (rd.design[b] as Vector3) if rd.has("design") else (rd.joints[b] as Vector3) - (rd.root as Vector3)
	var kit: StringName = rd.get("gear_kit", &"")
	out = {
		joints = joints, ty = (joints[&"upper_leg_l"] as Vector3).y + 0.5, mats = {}, pieces = {},
		sex = String(look.recipe.get(&"sex", &"m")), age = String(look.recipe.get(&"age_band", &"adult")),
		garb = String(look.acc(&"garb", &"tunic")), over = String(look.acc(&"over", &"")), collar = String(look.acc(&"collar", &"open")),
		rolled = str(look.acc(&"sleeves", &"long")) == "rolled", buckle = bool(look.acc(&"buckle", true)), hat = String(look.acc(&"hat", &"")),
		veil = bool(look.acc(&"veil", false)), feather = bool(look.acc(&"feather", false)), crown = bool(look.acc(&"crown", false)), lamp = bool(look.acc(&"lamp", false)),
		back = String(look.acc(&"back", &"")), chest = String(look.acc(&"chest", &"")), belt_items = [], face_items = [],
		rings = bool(look.acc(&"rings", false)), tattoo = int(look.acc(&"tattoo", 0)), patches = int(look.acc(&"patches", 0)), soot = bool(look.acc(&"soot", false)),
		belly = bool(look.dim(&"belly", false)), stout = 0.0, smock = false, wide_sleeve = false, clogs = look.slot(&"boot") == &"plank", hem_trim = false, wounds = {}, cut = absi(look.seed) / 7,
	}
	for k: Variant in look.acc(&"belt_items", []):
		out.belt_items.append(String(k))
	for k: Variant in look.acc(&"face_items", []):
		out.face_items.append(String(k))
	for w: StringName in [&"chest_scar", &"burn", &"frostbite", &"lost_fingers", &"lost_hand", &"hook", &"sling", &"bandage"]:
		if look.feature(w, false):
			out.wounds[String(w)] = true
	if str(look.acc(&"apron", &"")) != "" and str(out.over) == "":
		out.over = "apron"
	if str(out.over) == "smock":
		out.over = ""
		out.smock = true
	if str(out.garb) == "robe" and String(look.recipe.get(&"role", "")) in ["priest", "scholar", "noble", "ruler", "official"]:
		out.wide_sleeve = true
	if String(look.recipe.get(&"wealth", "")) in ["wealthy", "noble"] and look.slots.has(&"accent"):
		out.hem_trim = ["robe", "dress"].has(out.garb)
	# build
	if hero:
		out.sex = "f" if String(look.feature(&"body", "masc")) == "fem" else "m"
		out.stout = {"lean": -0.6, "broad": 0.35, "heavy": 0.95}.get(String(look.feature(&"build", "average")), 0.0)
		out.belly = String(look.feature(&"build", "")) == "heavy" and str(out.sex) == "m"
	else:
		out.stout = float(RigPhysique.own(look).stout)
		out.belly = (out.belly or float(out.stout) > 0.95) and str(out.age) != "child"
	# cloth
	for role: StringName in [&"tunic", &"trous", &"boot", &"belt", &"over", &"hat", &"skirt", &"trim", &"sash", &"veil"]:
		if look.slots.has(role) and str(look.slots[role]) != "":
			_mat(role, look.slots[role])
	if not look.slots.has(&"trim") and out.hem_trim:
		_mat(&"trim", look.slots[&"accent"])
	if look.slots.has(&"apron") and ["apron", "leather_apron"].has(out.over) and not bool(out.mats.has(&"over")):
		_mat(&"over", look.slots[&"apron"])
	for role: StringName in BASE_GROUPS:
		_mat(role, BASE_GROUPS[role])
		if not bool(out.mats.has(role)):
			out.mats[role] = o.mat(role, (FALLBACK[String(role)] as Array), VoxelPalette.Surface.METAL if role in METALS else VoxelPalette.Surface.CLOTH)
	_mat(&"metal", look.slots.get(&"accent", look.slots.get(&"buckle", &"iron")))
	if not bool(out.mats.has(&"metal")):
		out.mats[&"metal"] = out.mats[&"iron"]
	_kit(look, kit, rd)
	out.role_ruler = String(look.recipe.get(&"role", "")) == "ruler"
	out.soft_hands = str(out.age) == "child" or String(look.recipe.get(&"wealth", "")) in ["wealthy", "noble"] or String(look.recipe.get(&"role", "")) in ["ruler", "noble", "official", "scholar", "priest", "healer"]
	FigureGarb.dress(self, look, kit if rd.get("kit_def", {}).is_empty() and rd.get("worn_kit", {}).is_empty() else &"own")
	_face(look, hero)
	var won: Dictionary = rd.get("body_marks", {})        # cloud SK: the scars his own fights left (BodyMarks)
	if not won.is_empty():
		out.face.marks = (out.face.marks as Array) + (won.face as Array)
		out.wounds["chest_scar"] = bool(won.chest) or bool(out.wounds.get("chest_scar", false))
	out.mats[&"skin"] = o.mat(&"skin", out.face.skin, VoxelPalette.Surface.SKIN)
	if not bool(out.mats.has(&"trous")):
		out.mats[&"trous"] = out.mats.get(&"skirt", out.mats.get(&"tunic", out.mats[&"skin"]))
	return out


func _kit(look: NpcLook, kit: StringName, rd: Dictionary) -> void:
	var k: Dictionary = rd.get("kit_def", HERO_KITS.get(StringName(String(rd.get("dress", kit))), NPC_KITS.get(kit, {})))      # kit_def: a foe's own (data/monsters/people.json)
	var worn: Dictionary = rd.get("worn_kit", {})        # items lane: what this person really has on (WornLook.kit_of)
	if not worn.is_empty():
		k = worn
		for role: StringName in [&"boot", &"glove", &"sash", &"hat"]:
			if not k.has(String(role)) and out.mats.has(role):
				out.mats.erase(role)                 # nothing on the feet is bare feet
		if k.has("hat_group"):
			_mat(&"hat", k["hat_group"])
	if k.is_empty():
		return
	if k.get("worn", false):
		# livery keeps its culture's hues, worn by the road (GearLayers' own rule)
		var g := GearLayers.new()
		g.pal = pal
		for role: StringName in [&"tunic", &"trous", &"over", &"trim", &"hat"]:
			if look.slots.has(role) and str(look.slots[role]) != "":
				var to: StringName = g._worn_ramp(look.slots[role])
				if to != &"":
					o.mats.erase(role)
					_mat(role, to)
	for role: StringName in [&"tunic", &"trous", &"boot", &"belt", &"glove", &"metal"]:
		if k.has(String(role)):
			if role == &"boot" and (out.clogs or not bool(out.mats.has(&"boot"))) and look.archetype != &"hero" and HERO_KITS.get(kit, {}).is_empty():
				continue                        # clogs stay clogs, bare feet stay bare
			o.mats.erase(role)
			_mat(role, k[String(role)])
	var p: Dictionary = (k.pieces as Dictionary).duplicate()
	for key: String in ["jerkin", "bracers", "mantle", "spaulder_mat"]:
		if p.has(key):
			var role := StringName("piece_" + key)
			_mat(role, p[key])
			p[key] = out.mats.get(role, 0)
	if k.has("hat"):
		out.hat = k.hat
	if k.get("wide_sleeve", false):
		out.wide_sleeve = true
	if k.has("over") and str(out.over) == "":
		out.over = k.over
		o.mats.erase(&"over")
		_mat(&"over", k.get("over_group", &""))
	if p.get("half_mask", false):
		# some pull the scarf up over the nose; some do not care who sees them
		p.half_mask = posmod(look.seed, 3) == 0 and not bool(look.feature(&"sculpt", {}).get("bare_face", false)) or bool(look.feature(&"sculpt", {}).get("always_mask", false))
	if str(out.age) == "child":
		p.erase("mantle")
	for role: String in (k.get("ramps", {}) as Dictionary):          # its own colours: role -> [hexes lit to dark, surface]
		var r: Array = k.ramps[role]
		o.mats.erase(StringName(role))
		out.mats[StringName(role)] = o.mat(StringName(role), FigureOps.full_ramp(r[0]), int(r[1]))
	out.pieces = p


## Skin and hair in shade stay warm and keep a colour: under a blue sky a yellow-brown shadow turns olive, and the last
## step of a ramp was near black under a chin or a nose.
static func warm_shade(r: Array, hair := false) -> Array:
	var o := r.duplicate()
	if o.size() > 3:
		o[3] = (o[2] as Color).lerp(o[3], 0.45)
	for i in range(1, o.size()):
		var c: Color = o[i]
		if c.s > 0.2 and c.h > 0.055 and c.h < 0.18:
			c.h = lerpf(c.h, 0.055, ([0.0, 0.5, 0.85, 0.95] if hair else [0.0, 0.25, 0.6, 0.75])[mini(i, 3)])
			o[i] = c
	return o


## What living leaves on a face, from the seed: moles, a nose once broken, a gap in the teeth, pocks, weather. Looks only.
static func _life(f: Dictionary, sd: int) -> void:
	var r := func(salt: int) -> float: return FigureFaces.roll(sd, salt)
	if str(f.age) == "child":
		f["freckles"] = bool(f.get("freckles", false)) or float(r.call(60)) < 0.25
		f["gap_tooth"] = float(r.call(61)) < 0.45
		return
	f["mole"] = r.call(62) if float(r.call(63)) < 0.2 else 0.0
	f["gap_tooth"] = float(r.call(64)) < 0.12
	f["pocks"] = float(r.call(65)) < 0.05
	f["weathered"] = float(r.call(66)) < 0.22
	if str(f.sex) == "m":
		f["crooked"] = bool(f.get("crooked", false)) or float(r.call(67)) < 0.08
		if str(f.beard) == "" and float(r.call(68)) < 0.35:
			f["shadow"] = true
	if str(f.age) == "elder":
		f["spots"] = float(r.call(69)) < 0.5
		f["lost_teeth"] = bool(f.get("lost_teeth", false)) or float(r.call(70)) < 0.4


func _face(look: NpcLook, hero: bool) -> void:
	var seed_v: int = absi(look.seed)
	var own: Dictionary = look.feature(&"sculpt", {})
	if own.has("stout"):
		out.stout = float(own.stout)
	if own.has("hat") and not String(look.recipe.get(&"gear_kit", "")) in ["watch", "sergeant"]:
		out.hat = String(own.hat)
	var f := {sex = out.sex, age = out.age, stout = out.stout, seed = seed_v, lineage = int(look.recipe.get(&"lineage_seed", 0)), hat = out.hat, marks = [], beard_rings = bool(look.acc(&"beard_rings", false)), tattoo = out.tattoo, soot = out.soot}
	var sk := _colours(look.slot(&"skin"), int(look.feature(&"skin_shift", 0)))
	if sk.is_empty():
		sk = ["#eccaa8", "#d8ab85", "#b58260", "#8a5b42"]
	f.skin = FigureOps.full_ramp(sk)
	var hr := _colours(look.slot(&"hair"))
	f.hair = FigureOps.full_ramp(hr if not hr.is_empty() else ["#7a4e2a", "#5e3a1e", "#432914"])
	var br := _colours(look.slot(&"beard")) if look.slots.has(&"beard") else []
	f.beard_ramp = FigureOps.full_ramp(br if not br.is_empty() else f.hair)
	for k: String in ["skin", "hair", "beard_ramp"]:
		if own.has(k):
			f[k] = FigureOps.full_ramp(own[k])
	if own.has("hair") and not own.has("beard_ramp"):
		f.beard_ramp = f.hair
	elif own.has("beard_ramp") and not own.has("hair"):
		f.hair = f.beard_ramp
	for k: String in ["skin", "hair", "beard_ramp"]:
		f[k] = warm_shade(f[k], k != "skin")
	var eye := _colours(look.slot(&"eye"))
	f.iris = eye[0] if not eye.is_empty() else Color("#4a2e1a")
	f.hair_style = String(look.feature(&"hair_style", &"short"))
	f.beard = String(look.feature(&"beard", &""))
	f.jaw = String(look.feature(&"jaw", &"narrow"))
	f.chin = String(look.feature(&"chin", &"plain"))
	f.ears = String(look.feature(&"ears", &"normal")) if not look.feature(&"ears", &"normal") is bool else "normal"
	f.nose = String(look.feature(&"nose", &"straight"))
	f.mouth = String(look.feature(&"mouth", &"neutral"))
	for k: String in ["freckles", "rosy", "wrinkles", "scar", "burn", "brand", "eyepatch", "milky_eye", "torn_ear", "lost_teeth"]:
		f[k] = bool(look.feature(StringName(k), false))
	f.crooked = bool(look.feature(&"crooked_nose", false))
	if hero:
		f.no_type = true
		f.eyes = String(look.feature(&"eyes", "level"))
		f.brows = String(look.feature(&"brows", "soft"))
		f.marks = look.feature(&"marks", [])
		f.jaw = {"lean": "narrow", "broad": "square", "heavy": "round"}.get(String(look.feature(&"build", "average")), ["narrow", "square"][seed_v % 2] if str(out.sex) == "m" else "narrow")
		var wd := _colours(&"skin_woad")
		if not wd.is_empty():
			f.woad_colour = wd[0]
	else:
		# The villagers' tables say how the eyes are set; which shape they have is the person's own.
		var set_k := String(look.feature(&"eyes", &"wide"))
		f.eyes = set_k if set_k in ["close", "deep"] else ["level", "wide", "narrow", "level", "heavy", "level", "wide"][(seed_v / 7) % 7]
		if look.feature(&"squint", false):
			f.eyes = "narrow"
		f.brows = {"thin": "thin", "heavy": "heavy"}.get(String(look.feature(&"brow", &"hair")), ["soft", "thick", "arched"][(seed_v / 11) % 3])
		if str(out.sex) == "f" and str(f.brows) == "heavy":
			f.brows = "thick"
		f.brow_set = String(look.feature(&"brow_set", &"level"))
		if str(f.mouth) == "neutral":
			f.mouth = (["neutral", "full", "full", "thin"] if str(out.sex) == "f" else ["neutral", "thin", "wide", "neutral"])[(seed_v / 13) % 4]
	var bc: Color = (f.hair[1] as Color).darkened(0.12)
	if String(own.get("hair_style", f.hair_style)) == "bald" or str(out.age) == "elder":
		bc = f.beard_ramp[1]
	f.brow_colour = HeroLook.value_step(bc, f.skin[1], 0.14)
	f.scar_colour = (f.skin[1] as Color).lerp(Color("#d98a7c") if (f.skin[1] as Color).get_luminance() > 0.3 else Color("#b07a66"), 0.5)
	f.masked = ["exec_hood", "bascinet"].has(str(out.hat))
	if not hero:
		_life(f, seed_v)
		if out.get("paint", false):
			f.marks = (f.marks as Array) + ["woad"]
			f.woad_colour = Color({"canopy_kin": "#e8dcc0", "clanfolk": "#3a6a9a", "fjordfolk": "#2c3a4a", "steppe_riders": "#a8402e"}.get(String(look.recipe.get(&"culture", "")), "#3a6a9a"))
	for k: Variant in own:
		if String(k) in ["skin", "hair", "beard_ramp", "hat"]:
			continue
		var val: Variant = own[k]
		if String(k) in ["iris", "lip", "brow_colour"]:
			val = Color(String(val))
		f[String(k)] = val
	if own.get("no_pipe", false):
		out.face_items.erase("pipe")
	if out.pieces.get("half_mask", false) and ["full", "long", "forked", "goatee"].has(f.beard):
		f.beard = "short"                  # tucked into the scarf
	out.face = f
