class_name NpcLook
extends RefCounted
## A frozen, serialisable plan for how one person looks (GAME_PLAN §4.11 `NpcLook`, STYLE_RULES §9/§11).
## The people builders consume it and never read a world seed. Colours come only from curated palette
## ramps (slots map a role to a palette group); proportions and face parts are small integers.
##
## Presets `from_reference_<name>()` reproduce today's figures byte-for-byte (tools/golden.gd).
## `generate(seed)` makes varied villagers within the style (the first taste of variety).

const VERSION := 1

var archetype := &"villager"   # villager | innkeeper | trader | priest | prisoner | patron | skeleton
var seed := 0
var kit := &""                 # palette kit the figure builds its own palette from ("" = the caller's)
var body := {}                 # proportions (archetype-specific integer/float knobs)
var slots := {}                # role -> palette group (garments, skin, hair ramps). Missing role = itself.
var accessories := {}          # signature props and garment layers: name -> value
var face := {}                 # face parts: name -> choice
var recipe := {}               # patron / skeleton recipe keys (pose, held, action ...), passed through


func slot(role: StringName) -> StringName:
	return slots.get(role, role)


func acc(name: StringName, default: Variant = false) -> Variant:
	return accessories.get(name, default)


func dim(name: StringName, default: Variant) -> Variant:
	return body.get(name, default)


func feature(name: StringName, default: Variant) -> Variant:
	return face.get(name, default)


# ---------- reference presets ----------

## VillagerBuilder's Barony-proportioned villager (13 x 26 x 8 grid).
static func from_reference_villager() -> NpcLook:
	var l := NpcLook.new()
	l.archetype = &"villager"
	l.body = {leg_h = 9, torso_h = 11}
	l.slots = {tunic = &"tunic", trous = &"trous", boot = &"boot", belt = &"belt", skin = &"skin",
			hair = &"hair", eye = &"eye", buckle = &"iron"}
	l.accessories = {buckle = true, collar = &"open", apron = &"", hat = &""}
	l.face = {hair_style = &"short", beard = &"short", brow = &"skin", skin_shift = 0, ears = true}
	return l


## The Sunken Flagon's innkeeper (InnkeeperBuilder).
static func from_reference_innkeeper() -> NpcLook:
	var l := NpcLook.new()
	l.archetype = &"innkeeper"
	l.body = {body_size = Vector3i(24, 18, 20), head_size = Vector3i(22, 18, 20), hands_size = Vector3i(14, 12, 10),
			neck = Vector3(12.0, 17.0, 9.0), pivot = Vector3(11.0, 1.0, 9.0), hands_pivot = Vector3(7.0, 4.0, 5.0),
			hands_at = Vector3(12.0, 14.0, 17.0)}
	l.slots = {skirt = &"hat", bodice = &"coat", blouse = &"linen", apron = &"linen", hair = &"ginger",
			freckle = &"ginger", brow = &"ginger", kerchief = &"coat", earring = &"brass"}
	l.accessories = {ladle = true, rag = true, earrings = true, kerchief = true, lacing = true, held = &"tankard"}
	l.face = {freckles = true, smile = true}
	l.recipe = {action = &"wipe"}
	return l


## The shopkeeper on his crate (TraderBuilder).
static func from_reference_trader() -> NpcLook:
	var l := NpcLook.new()
	l.archetype = &"trader"
	l.body = {body_size = Vector3i(22, 18, 20), head_size = Vector3i(22, 34, 21), neck = Vector3(11.0, 15.0, 8.5),
			pivot = Vector3(11.0, 9.0, 9.0), pipe_at = Vector3(16.5, 16.0, 19.5)}
	l.slots = {coat = &"coat", apron = &"apron", beard = &"beard", brow = &"beard", hat = &"hat", scarf = &"rug",
			patch = &"rug", spectacles = &"brass"}
	l.accessories = {pipe = true, spectacles = true, tassel = true, hat_patch = true, scroll = true, keys = true}
	l.face = {}
	return l


## The goblin priest in the sunken chapel (GoblinPriestBuilder).
static func from_reference_priest() -> NpcLook:
	var l := NpcLook.new()
	l.archetype = &"priest"
	l.body = {body_size = Vector3i(24, 18, 24), head_size = Vector3i(32, 30, 24), neck = Vector3(12.0, 16.0, 11.0),
			pivot = Vector3(16.0, 2.0, 11.0)}
	l.slots = {skin = &"goblin", robe = &"damask", stole = &"linen", trim = &"gold", eye = &"gobeye", mitre = &"linen"}
	l.accessories = {mitre = true, stole = true, fang = true}
	l.face = {}
	return l


## The prisoner at his cell bars (PrisonerBuilder).
static func from_reference_prisoner() -> NpcLook:
	var l := NpcLook.new()
	l.archetype = &"prisoner"
	l.body = {body_size = Vector3i(22, 19, 22), head_size = Vector3i(20, 22, 20), neck = Vector3(11.0, 17.0, 10.0),
			pivot = Vector3(10.0, 2.0, 9.0)}
	l.slots = {rags = &"rag", hair = &"beard", skin = &"skin"}
	l.accessories = {shackles = true, chain = true}
	l.face = {}
	return l


## The inn's patrons, by name, in the order the inn seats them (DungeonInn._patrons).
## The recipe dictionaries are the reference data verbatim (key order included).
static func patron_recipes() -> Array:
	return [
		[&"dice_drover", {girth = 1.2, shirt = &"mustard", legs = &"leather", hair = &"ginger", beard = &"full", held = &"dice", action = &"dice"}],
		[&"hooded_drinker", {girth = 0.85, shirt = &"grey", legs = &"trous", hair = &"black", hat = &"hood", hat_group = &"coat", beard = &"stubble",
				held = &"mug", action = &"drink", phase = 3.0}],
		[&"old_friend_bald", {shirt = &"wool", hair = &"beard", hair_style = &"bald", beard = &"long", held = &"mug", action = &"talk"}],
		[&"old_friend_cap", {girth = 1.1, shirt = &"plum", hair = &"hair", hat = &"cap", hat_group = &"leather", skin = 1, held = &"mug", action = &"drink", phase = 5.0}],
		[&"lone_drinker", {shirt = &"coat", hair = &"blond", hair_style = &"tied", held = &"mug", action = &"drink", phase = 1.5}],
		[&"sleeper", {girth = 1.15, shirt = &"tunic", hair = &"hair", hair_style = &"long", beard = &"stubble", held = &"none",
				action = &"sleep", eyes = &"shut", head_rest = Vector3(1.05, 0.35, 0.1)}],
		[&"storyteller", {shirt = &"leather", hair = &"black", beard = &"full", held = &"mug", action = &"talk", phase = 2.0}],
		[&"listener", {girth = 0.9, shirt = &"wool", hair = &"ginger", hair_style = &"long", held = &"mug", action = &"drink", phase = 4.0}],
		[&"pipe_elder", {girth = 0.95, shirt = &"grey", legs = &"leather", hair = &"beard", hair_style = &"bald", beard = &"full",
				pipe = true, held = &"mug", action = &"drink", phase = 7.0}],
		[&"bard", {pose = &"stand", girth = 0.9, shirt = &"plum", trim = &"mustard", legs = &"wool", hair = &"blond", hair_style = &"long",
				hat = &"brim", hat_group = &"hat", feather = true, held = &"lute", action = &"strum"}],
		[&"carter", {pose = &"stand", girth = 1.15, shirt = &"canvas", legs = &"trous", hair = &"hair", hat = &"brim", hat_group = &"leather",
				beard = &"stubble", held = &"mug", action = &"drink", phase = 6.0}],
		[&"balcony_guest", {pose = &"stand", shirt = &"coat", hair = &"ginger", hair_style = &"tied", held = &"mug", action = &"drink", phase = 8.0}],
	]


## The recipe of a named reference patron (a fresh copy).
static func patron_recipe(name: StringName) -> Dictionary:
	for e: Array in patron_recipes():
		if e[0] == name:
			return (e[1] as Dictionary).duplicate()
	push_error("NpcLook: no reference patron %s" % name)
	return {}


## A patron look wrapping a PatronBuilder recipe (keys as documented in patron_builder.gd).
static func from_patron_recipe(r: Dictionary) -> NpcLook:
	var l := NpcLook.new()
	l.archetype = &"patron"
	l.kit = &"people"
	l.recipe = r.duplicate()
	return l


static func from_reference_patron(name: StringName) -> NpcLook:
	return from_patron_recipe(patron_recipe(name))


## The crypt's dead (SkeletonBuilder); pose &"slumped" or &"hung".
static func from_reference_skeleton(pose := &"slumped") -> NpcLook:
	var l := NpcLook.new()
	l.archetype = &"skeleton"
	l.kit = &"people"
	l.recipe = {pose = pose}
	return l


# ---------- generator ----------

## Curated ramps a generated villager may wear (the people kit). Only groups the target palette has
## are used, so the same generator works on the overworld palette (fewer choices).
const RAMPS := {
	tunic = [&"tunic", &"wool", &"mustard", &"plum", &"coat", &"linen", &"grey", &"leather"],
	trous = [&"trous", &"trous", &"leather", &"grey", &"wool", &"black"],
	boot = [&"boot", &"boot", &"leather", &"black"],
	belt = [&"belt", &"belt", &"leather", &"black"],
	hair = [&"hair", &"hair", &"black", &"blond", &"ginger", &"grey", &"beard"],
	hat = [&"hat", &"coat", &"leather", &"wool", &"linen", &"mustard"],
	apron = [&"linen", &"leather", &"canvas"],
}


## A varied villager. Deterministic in (rng_seed, params). The look is made *for* a palette kit: only
## ramps that kit has are ever emitted (overworld has no hat/apron groups of its own, so there a figure
## wears neither unless a shared group fits), and `kit` records it, so VillagerBuilder.new(null, look)
## rebuilds the right palette. `palette` = null means the people kit (the richest ramps).
## Params: variety (0..1, content.variety), hat_chance, apron_chance, bald_chance.
static func generate(rng_seed: int, palette: VoxelPalette = null, params := {}) -> NpcLook:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, &"npc_look", VERSION])
	var v: float = params.get("variety", 1.0)
	var l := from_reference_villager()
	l.seed = rng_seed
	if palette == null:
		palette = VoxelPalette.new(&"people")
	l.kit = palette._kit
	# `fallback` is the reference group (shared by every kit) or &"" = "this kit has nothing for the role".
	var pick := func(role: String, fallback: StringName) -> StringName:
		var ok: Array = []
		for g: StringName in RAMPS[role]:
			if palette.groups.has(g):
				ok.append(g)
		if ok.is_empty() or rng.randf() > v:
			return fallback if (fallback == &"" or palette.groups.has(fallback)) else &""
		return ok[rng.randi() % ok.size()]
	l.slots.tunic = pick.call("tunic", &"tunic")
	l.slots.trous = pick.call("trous", &"trous")
	while l.slots.trous == l.slots.tunic:
		l.slots.trous = pick.call("trous", &"trous")
	l.slots.boot = pick.call("boot", &"boot")
	l.slots.belt = pick.call("belt", &"belt")
	while l.slots.belt == l.slots.tunic and l.slots.belt != &"belt":
		l.slots.belt = &"belt"
	l.slots.hair = pick.call("hair", &"hair")
	l.body.leg_h = 9 + (rng.randi_range(-1, 1) if rng.randf() < v else 0)
	l.body.torso_h = 11 + (rng.randi_range(-1, 1) if rng.randf() < v else 0)
	l.face.skin_shift = 1 if rng.randf() < 0.35 * v else 0
	var styles := [&"short", &"short", &"long", &"bald", &"tied"]
	l.face.hair_style = styles[rng.randi() % styles.size()] if rng.randf() < v else &"short"
	if l.face.hair_style == &"bald" and rng.randf() > params.get("bald_chance", 0.7):
		l.face.hair_style = &"short"
	var beards := [&"short", &"none", &"none", &"full", &"moustache"]
	l.face.beard = beards[rng.randi() % beards.size()] if rng.randf() < v else &"short"
	l.face.brow = &"hair" if rng.randf() < 0.4 * v else &"skin"
	l.accessories.collar = &"open" if rng.randf() < 0.7 else &"closed"
	l.accessories.buckle = rng.randf() < 0.85
	if rng.randf() < params.get("apron_chance", 0.25) * v:
		var ap: StringName = pick.call("apron", &"")
		if ap != &"":
			l.accessories.apron = ap
			l.slots.apron = ap
	# Colour budget (STYLE_RULES N6): a hat or an apron, not both.
	if l.accessories.apron == &"" and rng.randf() < params.get("hat_chance", 0.35) * v:
		var kind: StringName = [&"cap", &"hood", &"brim"][rng.randi() % 3]
		var hat: StringName = pick.call("hat", &"")
		for tries in 8:                    # never the hair's own group (it would read as hair)
			if hat != l.slots.hair:
				break
			hat = pick.call("hat", &"")
		if hat != &"" and hat != l.slots.hair:
			l.accessories.hat = kind
			l.slots.hat = hat
	return l


# ---------- serialisation ----------

func to_dict() -> Dictionary:
	return {version = VERSION, archetype = archetype, seed = seed, kit = kit, body = body.duplicate(),
			slots = slots.duplicate(), accessories = accessories.duplicate(), face = face.duplicate(),
			recipe = recipe.duplicate()}


static func from_dict(d: Dictionary) -> NpcLook:
	var l := NpcLook.new()
	for k: String in d:
		if k != "version" and k in l:
			l.set(k, d[k])
	return l
