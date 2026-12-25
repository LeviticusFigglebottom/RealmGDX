class_name CombatData
extends RefCounted
## Read-only access to the combat design data (`data/combat/*.json`, COMBAT.md) and the `combat.*` knob
## defaults (`data/config/schema.json`). Loaded once per process and cached; everything here is plain
## data, so the same numbers drive the player, NPCs, the rig's clip timings and the tests.
##
## Data root: core/data_root.gd (the repo's data/ next to game/; in an export, data/ beside the exe), or CombatData.root = <dir> before
## first use. Missing files fall back to the rig spike's numbers so the rig still runs without data.
const DataRoot := preload("res://core/data_root.gd")

static var root := ""
static var _cache := {}
## Workers read this too: a cache several threads write without a lock is freed twice or read half made.
static var _lock := Mutex.new()

## Rig spike fallbacks (identical to data/combat at the time of the M2 port).
const FALLBACK_MOVES := {
	&"blade": {&"right": [0.20, 0.14, 0.24], &"left": [0.20, 0.14, 0.24], &"overhead": [0.24, 0.12, 0.26], &"thrust": [0.18, 0.10, 0.28]},
	&"heavy": {&"right": [0.32, 0.18, 0.40], &"left": [0.32, 0.18, 0.40], &"overhead": [0.36, 0.16, 0.44], &"thrust": [0.24, 0.10, 0.30]},
}
## The weapon each rig family holds (weapons.json ids).
const WEAPON_OF := {&"blade": "wpn.blade.arming", &"heavy": "wpn.heavy.great_axe", &"": "wpn.unarmed.fists", &"unarmed": "wpn.unarmed.fists"}


static func data_dir() -> String:
	if root != "":
		return root
	return DataRoot.dir()


static func file(rel: String) -> Dictionary:
	_lock.lock()
	var d := _file_locked(rel)
	_lock.unlock()
	return d


static func _file_locked(rel: String) -> Dictionary:
	if _cache.has(rel):
		return _cache[rel]
	var path := data_dir().path_join(rel)
	var d := {}
	if root == "" and DataPacks.has_overlay(rel):
		# A theme override or a data pack touches this file: take the layered document
		# (docs/prod/packs/DESIGN.md). Untouched files, and a test `root`, are read below as before.
		var merged: Variant = DataPacks.load_json(rel)
		if merged is Dictionary:
			d = merged
		else:
			push_warning("CombatData: missing %s" % path)
	elif FileAccess.file_exists(path):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if j is Dictionary:
			d = j
	else:
		push_warning("CombatData: missing %s" % path)
	_cache[rel] = d
	return d


static func combat(name: String) -> Dictionary:
	return file("combat/%s.json" % name)


# ---------- movesets ----------

## {windup, active, recover, dmg, uses, stamina, poise, reach, flags, aims_at} for a family's attack.
static func move(family: StringName, dir: StringName) -> Dictionary:
	var fam := _family(family)
	var dirs: Dictionary = (combat("movesets").get("families", {}) as Dictionary).get(String(fam), {}).get("directions", {})
	if dirs.has(String(dir)):
		return dirs[String(dir)]
	var fb: Array = (FALLBACK_MOVES.get(fam, FALLBACK_MOVES[&"blade"]) as Dictionary).get(dir, [0.2, 0.14, 0.24])
	return {windup = fb[0], active = fb[1], recover = fb[2], dmg = 1.0, uses = "swing", stamina = 10, poise = 1.0}


## [windup, active, recover] seconds.
static func timing(family: StringName, dir: StringName) -> Array:
	var m := move(family, dir)
	return [float(m.get("windup", 0.2)), float(m.get("active", 0.14)), float(m.get("recover", 0.24))]


static func simple_chain(family: StringName) -> Array:
	var fam := _family(family)
	var s: Dictionary = (combat("movesets").get("families", {}) as Dictionary).get(String(fam), {}).get("simple", {})
	var out: Array = []
	for d: String in s.get("chain", ["right", "left", "right", "thrust"]):
		out.append(StringName(d))
	return out


static func simple_heavy(family: StringName) -> StringName:
	var fam := _family(family)
	var s: Dictionary = (combat("movesets").get("families", {}) as Dictionary).get(String(fam), {}).get("simple", {})
	return StringName(s.get("heavy", "overhead"))


static func heavy_mods() -> Dictionary:
	var d: Dictionary = combat("movesets").get("heavy_mods", {})
	if d.is_empty():
		d = {windup = 1.8, active = 1.15, recover = 1.35, dmg = 1.75, stamina = 2.2, poise = 2.2, hold_threshold = 0.22}
	return d


static func family_heavy(family: StringName) -> Dictionary:
	var fam := _family(family)
	return (combat("movesets").get("families", {}) as Dictionary).get(String(fam), {}).get("heavy", {})


static func shove() -> Dictionary:
	var d: Dictionary = combat("movesets").get("shove", {})
	return d if not d.is_empty() else {windup = 0.16, active = 0.12, recover = 0.25, dmg_crush = 2, knock_mps = 3.4, reach = 0.55, radius = 0.28, stamina = 14, poise = 1.5}


static func dodge() -> Dictionary:
	var d: Dictionary = combat("movesets").get("dodge", {})
	return d if not d.is_empty() else {time = 0.28, iframes = 0.28, hop_m = 1.35, stamina = 18, cooldown = 0.25}


static func _family(f: StringName) -> StringName:
	return &"unarmed" if f == &"" else f


# ---------- weapons ----------

static func weapon(id: String) -> Dictionary:
	for w: Dictionary in combat("weapons").get("melee", []):
		if w.get("id", "") == id:
			return w
	return {}


static func weapon_for(family: StringName) -> Dictionary:
	return weapon(WEAPON_OF.get(family, WEAPON_OF[&"blade"]))


## The primary damage type and amount of a weapon's profile (`swing` / `thrust` / `bash`): [type, amount].
static func weapon_damage(family: StringName, uses: String) -> Array:
	var w := weapon_for(family)
	var prof: Dictionary = w.get(uses, {})
	if prof.is_empty() and uses == "bash":
		var sw: Dictionary = w.get("swing", {})
		return ["crush", float(sw.get("crush", 3))]
	if prof.is_empty():
		prof = w.get("swing", {"cut": 18})
	var best := ""
	var amt := -1.0
	for t: String in prof:
		if float(prof[t]) > amt:
			amt = float(prof[t])
			best = t
	return [best, amt]


# ---------- stances, vitals, zones, input modes, defeat ----------

static func stance(id: StringName) -> Dictionary:
	for s: Dictionary in combat("stances").get("stances", []):
		if s.get("id", "") == String(id):
			return s.get("mods", {})
	return {}


static func stance_ids() -> Array:
	var out: Array = []
	for s: Dictionary in combat("stances").get("stances", []):
		out.append(StringName(s.id))
	return out if not out.is_empty() else [&"guard", &"flow", &"press"]


static func stance_switch_time() -> float:
	return float(combat("stances").get("switch_time", 0.3))


static func vitals() -> Dictionary:
	return combat("vitals")


static func zone(id: StringName) -> Dictionary:
	var key: String = {&"arm": "arms", &"leg": "legs"}.get(id, String(id))
	for z: Dictionary in combat("hit_zones").get("zones", []):
		if z.get("id", "") == key:
			return z
	return {}


static func zone_mult(id: StringName) -> float:
	var z := zone(id)
	return float(z.get("mult", {&"head": 1.5, &"torso": 1.0, &"arm": 0.7, &"leg": 0.75}.get(id, 1.0)))


static func input_mode(style: StringName) -> Dictionary:
	return (combat("input_modes").get("modes", {}) as Dictionary).get(String(style), {})


static func direction_bias(family: StringName, dir: StringName) -> float:
	var db: Dictionary = input_mode(&"directional").get("direction_bias", {})
	return float((db.get(String(_family(family)), {}) as Dictionary).get(String(dir), 1.0))


static func defeat() -> Dictionary:
	return combat("defeat")


# ---------- knobs ----------

## Default value of every `combat.*` (and the few `player.*` combat reads) knob in schema.json, resolved
## through enum `values` where the schema gives numbers (combat.difficulty -> 1.0).
static func knob_defaults() -> Dictionary:
	if _cache.has("_knobs"):
		return _cache["_knobs"]
	var out := {}
	for k: Dictionary in file("config/schema.json").get("knobs", []):
		var key: String = k.get("key", "")
		if key.begins_with("combat.") or key in ["player.companion_death", "content.gore", "content.whimsy"]:
			out[key] = k.get("default")
	for key: String in ["combat.style", "combat.difficulty", "combat.directional_assist", "combat.hit_stop",
			"combat.permadeath", "combat.defeat_outcomes", "combat.wounds", "combat.npc_mercy"]:
		if not out.has(key):
			out[key] = {"combat.style": "simple", "combat.difficulty": "normal", "combat.directional_assist": 0.5,
				"combat.hit_stop": 1.0, "combat.permadeath": false, "combat.defeat_outcomes": ["robbed", "debt", "captured", "rescued"],
				"combat.wounds": "normal", "combat.npc_mercy": 1.0}[key]
	_cache["_knobs"] = out
	return out


## A knob's numeric value for enum knobs with `values` (combat.difficulty "hard" -> 1.4); others as given.
static func knob_value(key: String, v: Variant) -> Variant:
	for k: Dictionary in file("config/schema.json").get("knobs", []):
		if k.get("key", "") == key and k.has("values") and v is String:
			return (k.values as Dictionary).get(v, v)
	return v
