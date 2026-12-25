class_name HeroLook
extends RefCounted
## The character creator's appearance -> the player's voxel body (docs/slice/creator/SCHEMA.md sections 1, 3, 5).
##
## appearance (plain JSON, saved with the journey) -> NpcLook (HeroBuilder's plan) -> a body volume in its own
## palette (the people kit plus the chosen skin, hair, beard, eye and mark ramps and the gear ramps) -> dressed
## by the discipline's `dress` with GearLayers' own pieces (repaints and one-voxel shells, rule L2) -> split into
## the 15 rig parts exactly as GearLayers.hero_desc does. Every scene that spawns the local player calls
## rig_desc_for(creator, slot); an empty creator gives today's hero (GearLayers.hero_desc), so quick launches
## and old saves look as they did.
##
## Per-slot: the creator chunk a slot plays is kept in a slot-keyed table (like GearLayers' kit per slot), set by
## whoever boots the journey (the launcher, the valley's session), read by the scenes' spawns.

const DATA_PATH := "res://people/data/creator/appearance.json"
const DRESSES: Array[String] = ["man_at_arms", "ranger", "hedge_mage", "spellblade", "plain"]
const DEFAULT_DRESS := "man_at_arms"
const MAX_MARKS := 2
## The clothes under each dress (VillagerBuilder's tunic/trous/boot/belt roles), so whatever the dress does not
## repaint (the shoulder row riding the head bone, the hem) is already the dress's own cloth.
const DRESS_BASE := {
	"man_at_arms": {tunic = &"gear_madder", trous = &"gear_hose", boot = &"gear_leather", belt = &"gear_leather"},
	"ranger": {tunic = &"gear_undyed", trous = &"gear_hose", boot = &"gear_hide", belt = &"gear_hide"},
	"hedge_mage": {tunic = &"gear_undyed", trous = &"gear_hose", boot = &"gear_leather", belt = &"gear_undyed"},
	"spellblade": {tunic = &"gear_leather", trous = &"gear_hose", boot = &"gear_leather", belt = &"gear_hide"},
	"plain": {tunic = &"gear_undyed", trous = &"gear_hose", boot = &"gear_hide", belt = &"gear_leather"},
}

static var _data: Dictionary = {}
static var _slot_creators: Dictionary = {}     # player_slot -> creator chunk (Dictionary)


# ---------- data ----------

static func options() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data.is_empty():
		var f := FileAccess.open(DATA_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if parsed is Dictionary:
				_data = parsed
	zzt = LoadTrace.zz(zzt, "hero_look.gd options:42")
	return _data


## Ids of one option table (`skin`, `hair_colour`, `eyes`, ...), in their authored order.
static func ids(table: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "hero_look.gd ids:48")
	for e: Variant in options().get(table, []):
		if e is Dictionary:
			out.append(String((e as Dictionary).get("id", "")))
	zzt = LoadTrace.zz(zzt, "hero_look.gd ids:51")
	return out


static func entry(table: String, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for e: Variant in options().get(table, []):
		if e is Dictionary and String((e as Dictionary).get("id", "")) == id:
			return e
	zzt = LoadTrace.zz(zzt, "hero_look.gd entry:58")
	return {}


static func label(table: String, id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(entry(table, id).get("label", id.capitalize()))


static func default_appearance() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (options().get("defaults", {}) as Dictionary).duplicate(true)


## A complete, valid appearance: unknown or missing keys take the default (never an error).
static func normalize(a: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := default_appearance()
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:72")
	if not (a is Dictionary):
		return d
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:74")
	var src: Dictionary = a
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:75")
	for k: String in ["body", "build", "height", "skin"]:
		var table := k
		if src.has(k) and String(src[k]) in ids(table):
			d[k] = String(src[k])
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:79")
	var face_src: Dictionary = src.get("face", {}) if src.get("face") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:80")
	for k: String in ["eyes", "eye_colour", "brows", "nose", "mouth"]:
		if face_src.has(k) and String(face_src[k]) in ids(k):
			d.face[k] = String(face_src[k])
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:83")
	var hair_src: Dictionary = src.get("hair", {}) if src.get("hair") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:84")
	if String(hair_src.get("style", "")) in ids("hair_style"):
		d.hair.style = String(hair_src.style)
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:86")
	if String(hair_src.get("colour", "")) in ids("hair_colour"):
		d.hair.colour = String(hair_src.colour)
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:88")
	var beard_src: Dictionary = src.get("beard", {}) if src.get("beard") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:89")
	if String(beard_src.get("style", "")) in ids("beard_style"):
		d.beard.style = String(beard_src.style)
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:91")
	var bc := String(beard_src.get("colour", ""))
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:92")
	d.beard.colour = bc if bc in ids("hair_colour") else ""
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:93")
	var marks: Array = []
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:94")
	for m: Variant in (src.get("marks", []) if src.get("marks") is Array else []):
		if String(m) in ids("marks") and not String(m) in marks and marks.size() < MAX_MARKS:
			marks.append(String(m))
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:97")
	d.marks = marks
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:98")
	var voice_src: Dictionary = src.get("voice", {}) if src.get("voice") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:99")
	if String(voice_src.get("id", "")) in ids("voice"):
		d.voice.id = String(voice_src.id)
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:101")
	d.voice.pitch = clampi(int(voice_src.get("pitch", 0)), -2, 2)
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:102")
	d.seed = int(src.get("seed", 0))
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:103")
	d.version = 1
	zzt = LoadTrace.zz(zzt, "hero_look.gd normalize:104")
	return d


static func presets() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "hero_look.gd presets:109")
	for p: Variant in options().get("presets", []):
		if p is Dictionary:
			var pd: Dictionary = p
			out.append({"id": String(pd.get("id", "")), "label": String(pd.get("label", "")),
					"appearance": normalize(pd.get("appearance", {}))})
	zzt = LoadTrace.zz(zzt, "hero_look.gd presets:114")
	return out


static func preset(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for p: Dictionary in presets():
		if p.id == id:
			return p.appearance
	zzt = LoadTrace.zz(zzt, "hero_look.gd preset:121")
	return {}


## A random but coherent appearance, deterministic in `seed` (RealmRng; never the global RNG). Beards mostly go
## with the masculine body, long styles with the feminine, grey and white hair with heavier brows and less
## colour; at most one mark in three.
static func random_appearance(seed_val: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := RealmRng.Cursor.new(seed_val, 0, RealmRng.STREAM_GEN_LOOK, 0x5C)
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:129")
	var a := default_appearance()
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:130")
	a.seed = seed_val
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:131")
	a.body = "fem" if c.next_f01() < 0.5 else "masc"
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:132")
	var fem: bool = a.body == "fem"
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:133")
	a.build = String(c.next_pick(["lean", "average", "average", "broad", "heavy"]))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:134")
	a.height = String(c.next_pick(["short", "average", "average", "tall"]))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:135")
	a.skin = String(c.next_pick(ids("skin")))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:136")
	a.face.eyes = String(c.next_pick(ids("eyes")))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:137")
	a.face.eye_colour = String(c.next_pick(ids("eye_colour")))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:138")
	a.face.brows = String(c.next_pick(ids("brows")))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:139")
	a.face.nose = String(c.next_pick(ids("nose")))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:140")
	a.face.mouth = String(c.next_pick(ids("mouth")))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:141")
	if fem:
		a.hair.style = String(c.next_pick(["long", "long", "tied", "braid", "braid", "topknot", "wild", "short", "cropped"]))
		a.beard.style = "none"
	else:
		a.hair.style = String(c.next_pick(["short", "short", "cropped", "long", "tied", "wild", "bald", "topknot"]))
		a.beard.style = String(c.next_pick(["none", "none", "stubble", "moustache", "short", "short", "full", "long", "forked"]))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:147")
	var dark_skin: bool = a.skin in ["bronze", "umber", "ebony"]
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:148")
	var hair_pool: Array = ["black", "black", "dark_brown", "dark_brown", "grey", "white"] if dark_skin else ids("hair_colour")
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:149")
	a.hair.colour = String(c.next_pick(hair_pool))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:150")
	a.beard.colour = ""
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:151")
	a.marks = []
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:152")
	if c.next_f01() < 0.34:
		a.marks.append(String(c.next_pick(ids("marks"))))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:154")
	a.voice.id = String(c.next_pick(["clear", "bright", "soft", "warm"] if fem else ["deep", "warm", "rough", "clear"]))
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:155")
	a.voice.pitch = c.next_int_range(-1, 1)
	zzt = LoadTrace.zz(zzt, "hero_look.gd random_appearance:156")
	return normalize(a)


# ---------- appearance -> NpcLook -> body ----------

static func _ramp(table: String, id: String, key := "ramp") -> Array:
	var zzt := Time.get_ticks_usec()
	var e := entry(table, id)
	zzt = LoadTrace.zz(zzt, "hero_look.gd _ramp:163")
	var r: Variant = e.get(key, [])
	zzt = LoadTrace.zz(zzt, "hero_look.gd _ramp:164")
	return (r as Array) if r is Array else []


## The NpcLook HeroBuilder builds from, with the creator's ramps registered on `pal` under hero groups.
static func to_npc_look(appearance: Dictionary, pal: VoxelPalette = null) -> NpcLook:
	var zzt := Time.get_ticks_usec()
	var a := normalize(appearance)
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:170")
	var l := NpcLook.from_reference_villager()
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:171")
	l.archetype = &"hero"
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:172")
	l.kit = &"people"
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:173")
	l.seed = int(a.seed)
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:174")
	var h: Dictionary = entry("height", String(a.height))
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:175")
	l.body = {leg_h = int(h.get("leg_h", 9)), torso_h = int(h.get("torso_h", 11))}
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:176")
	l.face = {
		hair_style = StringName(String(a.hair.style)), beard = StringName(String(a.beard.style)),
		eyes = String(a.face.eyes), brows = String(a.face.brows), nose = String(a.face.nose), mouth = String(a.face.mouth),
		marks = (a.marks as Array).duplicate(), body = String(a.body), build = String(a.build), ears = true, skin_shift = 0,
	}
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:181")
	l.accessories = {buckle = true, collar = &"open", apron = &"", hat = &""}
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:182")
	l.slots = {tunic = &"tunic", trous = &"trous", boot = &"boot", belt = &"belt", skin = &"skin_hero",
			hair = &"hero_hair", beard = &"hero_beard", eye = &"eye_hero", buckle = &"iron",
			mark_scar = &"skin_scar", mark_woad = &"skin_woad", mark_kohl = &"skin_kohl", feat = &"skin_feat"}
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:185")
	if pal != null:
		register_ramps(a, pal)
	zzt = LoadTrace.zz(zzt, "hero_look.gd to_npc_look:187")
	return l


## Registers the appearance's own ramps on a palette (names starting "skin" are treated as skin by the gear
## painter, so no kit paints over a face, a scar or a woad line).
static func register_ramps(appearance: Dictionary, pal: VoxelPalette) -> void:
	var zzt := Time.get_ticks_usec()
	var a := normalize(appearance)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:194")
	pal.register_group(&"skin_hero", _ramp("skin", String(a.skin)), 0.0, false, VoxelPalette.Surface.SKIN)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:195")
	pal.register_group(&"hero_hair", _ramp("hair_colour", String(a.hair.colour)), 0.0, false, VoxelPalette.Surface.CLOTH)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:196")
	var bc: String = String(a.beard.colour) if String(a.beard.colour) != "" else String(a.hair.colour)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:197")
	pal.register_group(&"hero_beard", _ramp("hair_colour", bc), 0.0, false, VoxelPalette.Surface.CLOTH)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:198")
	var iris := String(entry("eye_colour", String(a.face.eye_colour)).get("iris", "#4a2e1a"))
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:199")
	pal.register_group(&"eye_hero", [iris, String(options().get("eye_white", "#efe8da"))])
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:200")
	var mc: Dictionary = options().get("mark_colours", {})
	# A scar is the wearer's own skin, healed rough: a shade of it pulled toward the mark colour (a fixed pink read
	# as paint on olive and dark skins).
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:203")
	var sk: Array = _ramp("skin", String(a.skin))
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:204")
	var scar := Color(String(sk[1] if sk.size() > 1 else sk[0])).lerp(Color(String(mc.get("scar", "#e0b4a4"))), 0.45)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:205")
	pal.register_group(&"skin_scar", [scar.to_html(false)], 0.0, false, VoxelPalette.Surface.SKIN)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:206")
	pal.register_group(&"skin_feat", face_features(a), 0.0, false, VoxelPalette.Surface.SKIN)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:207")
	pal.register_group(&"skin_woad", [String(mc.get("woad", "#34507e"))], 0.0, false, VoxelPalette.Surface.SKIN)
	zzt = LoadTrace.zz(zzt, "hero_look.gd register_ramps:208")
	pal.register_group(&"skin_kohl", [String(mc.get("kohl", "#1a1614"))], 0.0, false, VoxelPalette.Surface.SKIN)


## Minimum luminance step between a face feature and the skin around it (Color.get_luminance, 0..1). The face
## reads by value, not hue: a brow, a lid, a lip line or a beard a step lighter or darker than the skin.
const FEATURE_STEP := 0.13
## Indices into the `feat` group HeroBuilder draws the face with (FEAT_*).
const FEAT_LID := 0
const FEAT_LIP := 1
const FEAT_LINE := 2
const FEAT_BROW := 3
const FEAT_BEARD := 4
const FEAT_WHITE := 5
const FEAT_BROW_SOFT := 6
const FEAT_STUBBLE := 7
const FEAT_BEARD_EDGE := 8


## `c` moved away from `ground` in value until they differ by `step` (darker when it starts darker or when it
## cannot get lighter, else lighter); hue kept.
static func value_step(c: Color, ground: Color, step := FEATURE_STEP) -> Color:
	var zzt := Time.get_ticks_usec()
	var lg := ground.get_luminance()
	zzt = LoadTrace.zz(zzt, "hero_look.gd value_step:230")
	var out := c
	zzt = LoadTrace.zz(zzt, "hero_look.gd value_step:231")
	var darker := c.get_luminance() <= lg or lg > 0.6
	zzt = LoadTrace.zz(zzt, "hero_look.gd value_step:232")
	for _i in 24:
		if absf(out.get_luminance() - lg) >= step:
			break
		out = out.darkened(0.12) if darker else out.lightened(0.12)
	zzt = LoadTrace.zz(zzt, "hero_look.gd value_step:236")
	if absf(out.get_luminance() - lg) < step and darker:
		out = c
		for _i in 24:
			if absf(out.get_luminance() - lg) >= step:
				break
			out = out.lightened(0.12)
	zzt = LoadTrace.zz(zzt, "hero_look.gd value_step:242")
	return out


## The face's feature colours for an appearance, each a value step from the skin (FEAT_* order): lid line, lip,
## mouth line, brow, beard on the face, eye white, soft brow, stubble, beard edge.
static func face_features(appearance: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var a := normalize(appearance)
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:249")
	var sk: Array = _ramp("skin", String(a.skin))
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:250")
	var skin := Color(String(sk[1]))
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:251")
	var hr: Array = _ramp("hair_colour", String(a.hair.colour))
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:252")
	var bc: String = String(a.beard.colour) if String(a.beard.colour) != "" else String(a.hair.colour)
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:253")
	var br: Array = _ramp("hair_colour", bc)
	# The lid line is a half step (it shapes the eye; the brow above it is the strong mark): two stacked dark rows
	# read as spectacles (round-two grid, D11).
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:256")
	var lid := value_step(skin.darkened(0.18), skin, 0.09)
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:257")
	var lip := value_step(skin.lerp(Color("#8c4638"), 0.45), skin, 0.10)
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:258")
	var line := value_step(skin.lerp(Color("#2e140f"), 0.68), skin, 0.18)   # the mouth line: always darker
	# The brow and the beard take the hair shade nearest in value to the skin that still stands a clear step (0.25)
	# from it, else the furthest, then a step more if needed. Round three (D14): the nearest clear shade, not the
	# furthest, so frost-white on deep skin is a soft grey-white, not a white mask over the face.
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:262")
	var pick := func(ramp: Array) -> Color:
		var sl := skin.get_luminance()
		var best := Color(String(ramp[0]))
		var clear := Color(0, 0, 0, 0)
		for h: Variant in ramp:
			var c := Color(String(h))
			var d := absf(c.get_luminance() - sl)
			if d > absf(best.get_luminance() - sl):
				best = c
			if d >= 0.25 and (clear.a == 0.0 or d < absf(clear.get_luminance() - sl)):
				clear = c
		return value_step(clear if clear.a > 0.0 else best, skin, 0.18)
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:274")
	var brow: Color = pick.call(hr)
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:275")
	var beard: Color = pick.call(br)
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:276")
	var white := Color(String(options().get("eye_white", "#efe8da")))
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:277")
	if white.get_luminance() - skin.get_luminance() < 0.12:
		white = Color("#fbf8f2")        # pale skins: the brightest white there is, so the eye still opens
	zzt = LoadTrace.zz(zzt, "hero_look.gd face_features:279")
	return [lid.to_html(false), lip.to_html(false), line.to_html(false), brow.to_html(false), beard.to_html(false),
		white.to_html(false), brow.lerp(skin, 0.45).to_html(false), beard.lerp(skin, 0.55).to_html(false),
		value_step(Color(String(br[2])), skin).to_html(false)]


## The dressed hero as a RigParts description (RigActor.setup / RigWorld.spawn_actor take it). `dress` is one of
## DRESSES ("" = the default). Adds `appearance` and `dress` to the description.
static func rig_desc(appearance: Dictionary, dress := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := normalize(appearance)
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:288")
	var p := VoxelPalette.new(&"people")
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:289")
	var look := to_npc_look(a, p)
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:290")
	GearLayers.register_groups(p)
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:291")
	var dr := dress if dress in DRESSES else DEFAULT_DRESS
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:292")
	var base_slots: Dictionary = DRESS_BASE.get(dr, {})
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:293")
	for role: StringName in base_slots:
		look.slots[role] = base_slots[role]
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:295")
	var hb := HeroBuilder.new(p, look)
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:296")
	var g := GearLayers.new()
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:297")
	g.pal = p
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:298")
	g.body = hb.build()
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:299")
	g._ty = int(look.dim(&"leg_h", 9)) - 1
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:300")
	g._tt = g._ty + int(look.dim(&"torso_h", 11)) - 1
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:301")
	g._classify = RigParts.villager_classifier(g._ty, g._tt)
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:302")
	g._begin()
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:303")
	_dress(g, dr)
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:304")
	hb.overlays()                     # a braid and a long beard lie over whatever the dress put on the trunk
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:305")
	var tagged := g.tags
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:306")
	var base := g._classify
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:307")
	var sources := [
		{volume = g.body, offset = Vector3i.ZERO, classify = base},
		{volume = g.layer, offset = -GearLayers.PAD, classify = func(x: int, y: int, z: int) -> StringName:
			return tagged.get(Vector3i(x, y, z), base.call(x, y, z))},
	]
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:312")
	var ty := g._ty
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:313")
	var tt := g._tt
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:314")
	var rd := RigParts.describe(RigParts.split_sources(sources, p), RigParts.villager_joints(ty, tt), Vector3(6.5, 0.0, 3.5),
			{&"weapon_r": [&"hand_r", Vector3(1.0, ty + 3, 4.0)], &"weapon_l": [&"hand_l", Vector3(12.0, ty + 3, 4.0)]},
			Vector3(6.5, tt + 3, 7.0), float(tt + 8))
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:317")
	rd.palette = p
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:318")
	rd.look = look
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:319")
	rd.gear_kit = StringName(dr)
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:320")
	rd.appearance = a
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:321")
	rd.dress = dr
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc:322")
	return RigPhysique.apply(rd, "f" if String(look.feature(&"body", "masc")) == "fem" else "m", String(look.recipe.get(&"age_band", &"adult")))


## The dress a creator chunk asks for: derived.dress, else the discipline's, else the default.
static func dress_for(creator: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var der: Dictionary = creator.get("derived", {}) if creator.get("derived") is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "hero_look.gd dress_for:328")
	var d := String(der.get("dress", ""))
	zzt = LoadTrace.zz(zzt, "hero_look.gd dress_for:329")
	if d in DRESSES:
		return d
	zzt = LoadTrace.zz(zzt, "hero_look.gd dress_for:331")
	match String(creator.get("discipline", "")):
		"bow":
			return "ranger"
		"staff":
			return "hedge_mage"
		"hybrid":
			return "spellblade"
	zzt = LoadTrace.zz(zzt, "hero_look.gd dress_for:338")
	return DEFAULT_DRESS


## The body every scene spawns for `slot`: from `creator` when it has an appearance, else from the slot's stored
## creator, else today's hero in the slot's kit.
static func rig_desc_for(creator: Dictionary, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := creator
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc_for:345")
	if not (c.get("appearance") is Dictionary):
		c = creator_for_slot(slot)
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc_for:347")
	if c.get("appearance") is Dictionary:
		return rig_desc(c.appearance, dress_for(c))
	zzt = LoadTrace.zz(zzt, "hero_look.gd rig_desc_for:349")
	return GearLayers.hero_desc(GearLayers.kit_for_slot(slot))


static func set_creator_for_slot(slot: int, creator: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	if creator.get("appearance") is Dictionary:
		_slot_creators[slot] = creator.duplicate(true)
	else:
		_slot_creators.erase(slot)


static func creator_for_slot(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _slot_creators.get(slot, {})


static func clear_slots() -> void:
	var zzt := Time.get_ticks_usec()
	_slot_creators.clear()


## Voice: the bark notes and cadence for ProceduralFoley.synthesize_bark (the preview's "Hear it" and barks).
static func voice_notes(appearance: Dictionary, syllables := 4) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := normalize(appearance)
	zzt = LoadTrace.zz(zzt, "hero_look.gd voice_notes:370")
	var v := entry("voice", String(a.voice.id))
	zzt = LoadTrace.zz(zzt, "hero_look.gd voice_notes:371")
	var f0 := float(v.get("f0", 140.0)) * pow(1.08, float(a.voice.pitch))
	zzt = LoadTrace.zz(zzt, "hero_look.gd voice_notes:372")
	var notes: Array = []
	zzt = LoadTrace.zz(zzt, "hero_look.gd voice_notes:373")
	var contour := [1.0, 1.12, 0.94, 1.05, 0.88, 1.0]
	zzt = LoadTrace.zz(zzt, "hero_look.gd voice_notes:374")
	for i in syllables:
		notes.append(f0 * float(contour[i % contour.size()]))
	zzt = LoadTrace.zz(zzt, "hero_look.gd voice_notes:376")
	return {"notes": notes, "cadence": float(v.get("cadence", 0.085))}


## One short line describing the look, for the summary page ("A tall, broad woman, copper braid, freckled").
static func describe(appearance: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var a := normalize(appearance)
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:382")
	var parts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:383")
	var who := "woman" if a.body == "fem" else "man"
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:384")
	var shape: Array[String] = []
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:385")
	if a.height != "average":
		shape.append(String(a.height))
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:387")
	if a.build != "average":
		shape.append(String(a.build))
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:389")
	parts.append(("A %s %s" % [", ".join(shape), who]) if not shape.is_empty() else ("A %s of middle height" % who))
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:390")
	var hair_phrase := {"cropped": "%s hair cropped close", "short": "short %s hair", "long": "long %s hair",
		"tied": "%s hair tied back", "braid": "%s hair in a braid", "topknot": "%s hair in a topknot", "wild": "wild %s hair"}
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:392")
	var hair_desc := "bald" if a.hair.style == "bald" else String(hair_phrase.get(String(a.hair.style), "%s hair")) % label("hair_colour", String(a.hair.colour)).to_lower()
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:393")
	parts.append(hair_desc)
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:394")
	if a.beard.style != "none":
		parts.append(label("beard_style", String(a.beard.style)).to_lower() + (" beard" if not a.beard.style in ["stubble", "moustache"] else ""))
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:396")
	parts.append("%s eyes" % label("eye_colour", String(a.face.eye_colour)).to_lower())
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:397")
	for m: Variant in a.marks:
		parts.append(label("marks", String(m)).to_lower())
	zzt = LoadTrace.zz(zzt, "hero_look.gd describe:399")
	return ", ".join(parts) + "."


# ---------- dresses ----------

## Voxel clothing per discipline, built from GearLayers' own pieces (every rule of VOXEL_GEAR_SPEC holds: repaints
## keep the form shade, added shells are one voxel and stop short of other bones). All leave the head bare, so
## the face and hair the player chose are what the world sees.
static func _dress(g: GearLayers, dress: String) -> void:
	var zzt := Time.get_ticks_usec()
	var ty := g._ty
	zzt = LoadTrace.zz(zzt, "hero_look.gd _dress:409")
	var tt := g._tt
	zzt = LoadTrace.zz(zzt, "hero_look.gd _dress:410")
	var cx := g._cx
	zzt = LoadTrace.zz(zzt, "hero_look.gd _dress:411")
	var not_skin := func(_p: Vector3i, shade: float, src: StringName) -> int:
		return -1 if (GearLayers._is_skin(src) or String(src) == "hero_beard") else int(round(shade * 3.0))
	zzt = LoadTrace.zz(zzt, "hero_look.gd _dress:413")
	match dress:
		"man_at_arms":
			# Quilted gambeson, mail at the collar and the upper sleeves, a short madder surcoat with a bone
			# chevron, one iron spaulder grade, leather gloves and boots. No helm.
			g._paint(GearLayers.LEGS, &"gear_hose")
			g._boots(3, &"gear_leather")
			g._paint(GearLayers.ARMS, &"gear_undyed")
			g._quilt_arms()
			g._mail(GearLayers.UPPER_ARMS, tt - 2, tt + 1)
			g._paint(GearLayers.HANDS, &"gear_leather")
			g._paint(GearLayers.TRUNK, &"gear_madder", -99, 999, 0, not_skin)
			g._paint([&"hips"], &"gear_madder", ty, ty, 1)
			g._mail([&"torso"], tt - 1, tt + 1)
			g._belt(&"gear_leather", &"gear_iron")
			g._badge(&"gear_bone")
			g._spaulders(1)
		"ranger":
			# Hose and hide boots, an oiled jerkin laced down the front, a moss-green mantle with its hood back.
			g._paint(GearLayers.LEGS, &"gear_hose")
			g._boots(2, &"gear_hide")
			g._paint(GearLayers.TRUNK + GearLayers.ARMS, &"gear_undyed", -99, 999, 0, not_skin)
			g._paint([&"torso"], &"gear_leather", ty + 3, tt - 2, 0, not_skin)
			g._paint([&"torso"], &"gear_leather", ty + 3, tt - 3, 0, func(p: Vector3i, _s: float, _g: StringName) -> int:
				return 3 if (p.x == cx and p.z >= 6) else -1)
			g._paint(GearLayers.LOWER_ARMS, &"gear_leather")
			g._belt(&"gear_hide", &"gear_iron")
			g._paint([&"torso"] + GearLayers.UPPER_ARMS, &"gear_moss", tt - 1, tt + 1, 0, not_skin)
			g._paint([&"torso"], &"gear_moss", tt - 2, tt - 2, 1, func(p: Vector3i, shade: float, src: StringName) -> int:
				if GearLayers._is_skin(src) or String(src) == "hero_beard":
					return -1
				return (2 if shade < 0.6 else 3) if absi(p.x - cx) >= 3 or p.z <= 1 else -1)
			for x in range(cx - 3, cx + 4):
				g._add(x, tt, 0, &"gear_moss", 2 if absi(x - cx) == 3 else 1, &"torso")
				g._add(x, tt, 1, &"gear_moss", 2, &"torso")
			for x in range(cx - 2, cx + 3):
				g._add(x, tt - 1, 0, &"gear_moss", 3, &"torso")
		"hedge_mage":
			# An undyed robe-tunic to the knee, an ochre mantle over the shoulders, a cord belt, soft shoes.
			g._paint(GearLayers.LEGS, &"gear_hose", -99, 999, 1)
			g._boots(1, &"gear_leather")
			g._paint(GearLayers.TRUNK + GearLayers.ARMS, &"gear_undyed", -99, 999, 0, not_skin)
			g._paint(GearLayers.UPPER_LEGS, &"gear_undyed", ty - 3, ty, 0, func(p: Vector3i, shade: float, _g: StringName) -> int:
				return (3 if p.y == ty - 3 else int(round(shade * 2.0))) if p.z >= 4 or p.z <= 1 or (p.x <= 3 or p.x >= 9) else -1)
			g._paint([&"torso"] + GearLayers.UPPER_ARMS, &"gear_ochre", tt - 1, tt + 1, 0, not_skin)
			g._paint([&"torso"], &"gear_ochre", tt - 2, tt - 3, 1, func(p: Vector3i, shade: float, src: StringName) -> int:
				if GearLayers._is_skin(src) or String(src) == "hero_beard":
					return -1
				return (1 if shade < 0.6 else 2) if absi(p.x - cx) >= 3 or p.z <= 1 else -1)
			g._paint(GearLayers.LOWER_ARMS, &"gear_undyed", -99, 999, 1)
			g._belt(&"gear_undyed", &"gear_latten")
			for x in range(cx - 3, cx + 4):
				g._add(x, tt, 0, &"gear_ochre", 1 if absi(x - cx) < 3 else 2, &"torso")
		"spellblade":
			# A leather jack over undyed sleeves, mail on the upper arms, a madder sash across the chest from
			# the right shoulder, one spaulder on the sword arm.
			g._paint(GearLayers.LEGS, &"gear_hose")
			g._boots(3, &"gear_leather")
			g._paint(GearLayers.ARMS, &"gear_undyed")
			g._mail(GearLayers.UPPER_ARMS, tt - 2, tt + 1)
			g._paint(GearLayers.HANDS, &"gear_leather")
			g._paint(GearLayers.TRUNK, &"gear_leather", -99, 999, 0, not_skin)
			g._paint([&"torso"], &"gear_madder", ty + 3, tt - 1, 0, func(p: Vector3i, shade: float, src: StringName) -> int:
				if GearLayers._is_skin(src) or String(src) == "hero_beard":
					return -1
				var d := p.x - (cx - 3) - (tt - 1 - p.y)
				return int(round(shade * 2.0)) if (d == 0 or d == 1) else -1)
			g._belt(&"gear_hide", &"gear_latten")
			g._spaulder(-1, &"gear_iron", 1)
		_:
			g._boots(2, &"gear_hide")
			g._belt(&"gear_leather", &"gear_iron")
