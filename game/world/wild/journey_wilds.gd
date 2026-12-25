class_name JourneyWilds
extends RefCounted
## What New Journey's rules do on the valley's roads and in its dens (data/surfacing/journey_wilds.json; the table is
## docs/cloud/t/KNOBS.md). The rules used to reach only the lair simulator behind a hidden page, so a journey with no
## monsters met as many as any other. Pure: it reads the journey's rules (JourneyKnobs.overrides_of) and answers with
## numbers; WildEncounters, ValleyPlaces and VillainRoll ask it. A rule that is not set answers 1, so an untouched
## journey is the journey it was. No RNG, no state but the cached file.

const DATA_REL := "surfacing/journey_wilds.json"
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
## Every rule read here (the data's own keys; test_config_live_wilds holds the two together).
const RULES: Array[String] = ["systems.monsters", "monsters.pressure", "monsters.night_bonus", "monsters.species_set",
	"monsters.undead",  # theme-lint: ok (schema key)
	"monsters.lair_growth", "monsters.raid_rate", "monsters.recolonize_years", "monsters.brood_pulse", "monsters.migration_rate",
	"monsters.sim_coupling", "monsters.fauna_density", "factions.bandits", "factions.cults"]
## One scaling hook multiplies by at most this (WildEncounterDirector.weights clamps the same).
const MOST := 3.0

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var d: Variant = DataRoot.load_json(DATA_REL)
		_doc = d if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd doc:26")
	return _doc


static func rules_of(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _JourneyKnobs.overrides_of(session) if session != null else {}


## The multiplier `row` ({value: number}, or "value" for the rule's own number) gives for the rule's value `v`.
static func _by(row: Variant, v: Variant) -> float:
	var zzt := Time.get_ticks_usec()
	if row is Dictionary:
		return float((row as Dictionary).get(str(v).to_lower(), 1.0))
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd _by:37")
	return maxf(0.0, float(v)) if v is float or v is int else 1.0


# ------------------------------------------------------------------ the roads

## How much more (or less) often each kind of meeting is drawn under `ov`: {kind: multiplier}, only the kinds a rule
## touches.
static func road_scales(ov: Dictionary, night: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:46")
	if ov.is_empty():
		return out
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:48")
	var roads: Dictionary = doc().get("roads", {})
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:49")
	for key: String in roads:
		if ov.has(key):
			_scale(out, (roads[key] as Dictionary)["kinds"], _by((roads[key] as Dictionary)["by"], ov[key]))
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:52")
	var dark: Dictionary = doc().get("night", {})
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:53")
	if night and ov.has(String(dark.get("rule", ""))):
		_scale(out, dark["kinds"], _by("value", ov[String(dark["rule"])]))
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:55")
	var fam: Dictionary = doc().get("families", {})
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:56")
	var allowed: Variant = ov.get(String(fam.get("rule", "")))
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:57")
	if allowed is Array:
		for kind: String in fam["kinds"]:
			var own: Array = fam["kinds"][kind]
			if not own.any(func(f: Variant) -> bool: return (allowed as Array).has(f)):
				_scale(out, [kind], 0.0)
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_scales:62")
	return out


static func _scale(into: Dictionary, kinds: Array, by: float) -> void:
	var zzt := Time.get_ticks_usec()
	for k: Variant in kinds:
		into[String(k)] = float(into.get(String(k), 1.0)) * by


## The same as scaling hooks for WildEncounterDirector.weights: they multiply after every other hook has added.
static func road_hooks(ov: Dictionary, night: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_hooks:73")
	var by := road_scales(ov, night)
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_hooks:74")
	for kind: String in by:
		var left := float(by[kind])
		if is_equal_approx(left, 1.0):
			continue
		while left > MOST:                         # one hook carries at most MOST; two rules may ask for more together
			out.append({"kind": kind, "mult": MOST, "weight": 0.0, "source": "journey", "ref": "rules"})
			left /= MOST
		out.append({"kind": kind, "mult": left, "weight": 0.0, "source": "journey", "ref": "rules"})
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd road_hooks:82")
	return out


# ------------------------------------------------------------------ the dens

## The numbers a journey's rules put on the dens: {keep, growth, raids, resettle, spring, hunger, world, game}, each 1
## when no rule touches it. {} when none does.
static func den_scales(ov: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd den_scales:91")
	var dens: Dictionary = doc().get("dens", {})
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd den_scales:92")
	for key: String in dens:
		if not ov.has(key):
			continue
		var row: Dictionary = dens[key]
		for what: String in row:
			if what == "default":
				continue
			var by := _by(row[what], ov[key])
			if row[what] is String and String(row[what]) == "share_of_default":
				by = maxf(0.0, float(ov[key])) / float(row["default"])
			out[what] = float(out.get(what, 1.0)) * by
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd den_scales:103")
	for what: Variant in out.keys():
		if is_equal_approx(float(out[what]), 1.0):
			out.erase(what)
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd den_scales:106")
	return out


# ------------------------------------------------------------------ the villains

## The villain slots (VillainRoll.ROLE_SLOTS) a journey's rules keep empty.
static func villains_kept_out(ov: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd villains_kept_out:114")
	var rows: Dictionary = doc().get("villains", {})
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd villains_kept_out:115")
	for key: String in rows:
		if ov.has(key):
			for s: Variant in (rows[key] as Dictionary).get(str(ov[key]).to_lower(), []):
				if not out.has(String(s)):
					out.append(String(s))
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd villains_kept_out:120")
	return out


# ------------------------------------------------------------------ what the land gives

const GATHER := "player.gather_yield"


## `qty` of what the hero dug or hunted under the journey's rule: a part of one more comes by `roll` (0..1), so half as
## much of a single deer is a deer every other time.
static func gathered(session: Object, qty: int, roll: float) -> int:
	var zzt := Time.get_ticks_usec()
	var ov := rules_of(session)
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd gathered:132")
	if qty <= 0 or not ov.has(GATHER):
		return qty
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd gathered:134")
	var x := float(qty) * clampf(float(ov[GATHER]), 0.0, 3.0)
	zzt = LoadTrace.zz(zzt, "journey_wilds.gd gathered:135")
	return int(floor(x)) + (1 if roll < x - floor(x) else 0)
