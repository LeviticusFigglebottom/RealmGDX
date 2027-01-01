class_name PlacesRule
extends RefCounted
## What each place sounds like: data/audio/places.json (how it is written stands there), read once and turned into
## numbers. The same sums as tools/audio_synth/place_mix.py; places_agree.json holds both to it. Nothing here plays.

const DATA := "audio/places.json"
const NAMES: Array[String] = ["hour", "night", "wind", "gust", "rain", "lightning", "temp", "woods", "shut", "town", "people", "market", "siege",
	"hearth", "room", "hush", "level", "swell", "ebb", "mouth", "asleep", "sun"]
const X_HOUR := 0
const X_NIGHT := 1
const X_GUST := 3
const X_SHUT := 8
const X_TOWN := 9
const X_HUSH := 15
const X_SWELL := 17
const X_EBB := 18


class Row extends RefCounted:              # a layer or a call: how loud it is, now
	var id: StringName
	var cue: StringName
	var amp := 1.0                         # its db, as an amplitude
	var facts: PackedInt32Array = []
	var curves: Array[PackedFloat64Array] = []
	var season: Dictionary = {}
	var weather: Dictionary = {}
	var inside := false                    # heard in the room itself, not through its walls
	var spec: Dictionary = {}
	var kind: Row = null                   # a call's kind (bird, beast, land): its own curves count too

	func level(x: PackedFloat64Array, p_season: String, p_weather: String) -> float:
		var g := 1.0
		for i in facts.size():
			g *= PlacesRule.curve(curves[i], x[facts[i]])
			if g == 0.0:
				return 0.0
		if not season.is_empty():
			g *= float(season.get(p_season, season.get("*", 1.0)))
		if not weather.is_empty():
			g *= float(weather.get(p_weather, weather.get("*", 1.0)))
		return g


var doc: Dictionary = {}
var rule: Dictionary = {}
var layers: Dictionary = {}                # String -> Row
var calls: Dictionary = {}
var _kinds: Dictionary = {}
var c: Dictionary = {}                     # the rule's own curves by name, as numbers ("singers", "house.wet" ...)
var _shut_gain: PackedFloat64Array = []
var _under_ebb: PackedFloat64Array = []
var _shut: Array = [0.35, 0.65]


func _init(p_doc: Dictionary = {}) -> void:
	var v: Variant = DataRoot.load_json(DATA) if p_doc.is_empty() else p_doc
	doc = v if v is Dictionary else {}
	rule = doc.get("rule", {})
	for key: String in ["shut_gain", "under_ebb", "shut_cut_log", "singers"]:
		c[key] = numbers(rule.get(key, [0, 1]))
	for key: String in ["a_minute", "skew"]:
		c[key] = numbers((rule.get("thunder", {}) as Dictionary).get(key, [0, 0]))
	for where: String in ["house", "under"]:
		for key: String in ["size", "wet"]:
			c["%s.%s" % [where, key]] = numbers(((doc.get("rooms", {}) as Dictionary).get(where, {}) as Dictionary).get(key, [0, 0]))
	_shut_gain = c["shut_gain"]
	_under_ebb = c["under_ebb"]
	_shut = rule.get("shut", _shut)
	for key: String in rule.get("kinds", {}):
		_kinds[key] = _row(key, rule["kinds"][key])
	for key: String in doc.get("layers", {}):
		layers[key] = _row(key, doc["layers"][key])
	for key: String in doc.get("calls", {}):
		var r := _row(key, doc["calls"][key])
		r.kind = _kinds.get(String(r.spec.get("kind", "land")), null)
		calls[key] = r


func _row(id: String, spec: Dictionary) -> Row:
	var r := Row.new()
	r.id = StringName(id)
	r.cue = StringName(String(spec.get("cue", "")))
	r.amp = db_to_linear(float(spec.get("db", 0.0)))
	r.season = spec.get("season", {})
	r.weather = spec.get("weather", {})
	r.inside = String(spec.get("side", "out")) == "in"
	r.spec = spec
	for pair: Array in spec.get("by", []):
		var at := NAMES.find(String(pair[0]))
		if at < 0:
			push_error("places.json: %s reads a fact that is not there: %s" % [id, pair[0]])
			continue
		r.facts.append(at)
		r.curves.append(numbers(pair[1]))
	return r


static func numbers(a: Array) -> PackedFloat64Array:
	return PackedFloat64Array(a)


static func curve(p: PackedFloat64Array, x: float) -> float:
	if x <= p[0]:
		return p[1]
	for i in range(2, p.size(), 2):
		if x <= p[i]:
			return p[i - 1] + (p[i + 1] - p[i - 1]) * (x - p[i - 2]) / (p[i] - p[i - 2])
	return p[p.size() - 1]


static func waves(rows: Array, t: float) -> float:
	var s := 0.0
	for w: Array in rows:
		s += float(w[1]) * sin(TAU * t / float(w[0]) + float(w[2]))
	return s


func shut_of(roof: float, walls: float) -> float:
	return roof * (float(_shut[0]) + float(_shut[1]) * walls)


## The numbers the curves read, in NAMES' order. `shut` and `hush` come in smoothed by the caller, `t` is its clock.
func numbers_of(f: SoundFacts, shut: float, hush: float, t: float) -> PackedFloat64Array:
	var g: Dictionary = rule.get("gust", {})
	var gust := clampf(f.wind * (1.0 + float(g.get("depth", 0.0)) * waves(g.get("waves", []), t)), 0.0, 1.3)
	return PackedFloat64Array([f.hour, SoundFacts.night_of(f.hour), f.wind, gust, f.rain, f.lightning, f.temp_c, f.woods, shut, f.town_near, float(f.town_people),
		1.0 if f.market_day else 0.0, 1.0 if f.siege else 0.0, 1.0 if f.hearth else 0.0, f.room_m, hush, float(f.dungeon_level),
		clampf(0.5 + waves(rule.get("swell", []), t), 0.0, 1.0), clampf(0.5 + waves(rule.get("ebb", []), t), 0.0, 1.0), f.mouth, f.asleep, DayLight.sun_hour(f.hour)])


## `place`: a biome's id, or "under:<kind>". One that is not there sounds like the meadow, or like a cave.
func recipe(place: String) -> Dictionary:
	if place.begins_with("under:"):
		var ds: Dictionary = doc.get("dungeons", {})
		return ds.get(place, ds.get("under:cave", {}))
	var bs: Dictionary = doc.get("biomes", {})
	return bs.get(place, bs.get("temperate_meadow", {}))    # land: ok, the sounds of a land that has none of its own


func is_under(place: String) -> bool:
	return place.begins_with("under:") or bool(recipe(place).get("under", false))


## The row of `airs` a room of this place has, by what the room is known by (SoundFacts.room): the first in the order of the
## data whose name is among `keys`. "": the room sounds as its kind does.
func air_of(place: String, keys: Array[String]) -> String:
	if keys.is_empty() or not is_under(place):
		return ""
	for key: String in doc.get("airs", {}):
		if keys.has(key):
			return key
	return ""


func _air(air: String) -> Dictionary:
	return (doc.get("airs", {}) as Dictionary).get(air, {})


## layer -> [weight, pitch]: the recipe's own and, above ground, the sky's. In a room with an air of its own the kind's bed is
## that much quieter (`bed`), and what the room says of a layer stands in place of what the kind says.
func layers_of(place: String, air := "") -> Dictionary:
	var out: Dictionary = {}
	if not is_under(place):
		for key: String in doc.get("sky", {}):
			out[key] = [float(doc["sky"][key]), 1.0]
	var own: Dictionary = recipe(place).get("layers", {})
	for key: String in own:
		var w: Variant = own[key]
		out[key] = [float((w as Array)[0]), float((w as Array)[1])] if w is Array else [float(w), 1.0]
		if float((out[key] as Array)[0]) <= 0.0:
			out.erase(key)
	var a := _air(air)
	if a.is_empty():
		return out
	for key: String in out:
		out[key][0] *= float(a.get("bed", 1.0))
	for key: String in a.get("layers", {}):
		var v: Variant = a["layers"][key]
		var kept := float((out[key] as Array)[1]) if out.has(key) else 1.0      # a loop that goes on keeps its pitch
		out[key] = [float((v as Array)[0]), float((v as Array)[1])] if v is Array else [float(v), kept]
	for key: String in out.keys():
		if float((out[key] as Array)[0]) <= 0.0:
			out.erase(key)
	return out


## call -> weight, the same way: the kind's, `say` times as often, and the room's own in their place.
func calls_of(place: String, air := "") -> Dictionary:
	var out: Dictionary = (recipe(place).get("calls", {}) as Dictionary).duplicate()
	var a := _air(air)
	if a.is_empty():
		return out
	for key: String in out:
		out[key] = float(out[key]) * float(a.get("say", 1.0))
	out.merge(a.get("calls", {}), true)
	for key: String in out.keys():
		if float(out[key]) <= 0.0:
			out.erase(key)
	return out


## How loud a layer is now, without its recipe's weight.
func layer_level(id: String, x: PackedFloat64Array, season: String, weather: String, under: bool) -> float:
	var r: Row = layers[id]
	var g := r.level(x, season, weather) * r.amp
	if g == 0.0:
		return 0.0
	if under:
		return g * curve(_under_ebb, x[X_EBB])
	return g if r.inside else g * curve(_shut_gain, x[X_SHUT])


func call_level(id: String, x: PackedFloat64Array, season: String, weather: String) -> float:
	var r: Row = calls[id]
	var g := r.level(x, season, weather)
	return g * r.kind.level(x, season, weather) if g > 0.0 and r.kind != null else g


## So many loops may sound at once; among houses fewer, for a quiet bed.
func most(x: PackedFloat64Array) -> int:
	var n := int(rule.get("max_loops", 10))
	return mini(n, int(rule.get("town_loops", n))) if x[X_TOWN] >= float(rule.get("town_from", 0.75)) else n


## The loops one would hear: layer -> amplitude, the loudest `max_loops` of those above the floor.
func heard(place: String, x: PackedFloat64Array, season: String, weather: String, air := "") -> Dictionary:
	var under := is_under(place)
	var rows: Array = []
	var own := layers_of(place, air)
	for key: String in own:
		var g := float((own[key] as Array)[0]) * layer_level(key, x, season, weather, under) * turn_of(place, key, season, x)
		if g >= float(rule.get("floor", 0.03)):
			rows.append([g, key])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	var out: Dictionary = {}
	for i in mini(rows.size(), most(x)):
		out[rows[i][1]] = rows[i][0]
	return out


## What the year and the night do to one layer or call of this biome alone (`turn` in its recipe).
func turn_of(place: String, key: String, season: String, x: PackedFloat64Array) -> float:
	var t: Variant = recipe(place).get("turn")
	if t == null:
		return 1.0
	var by_season: Dictionary = (t as Dictionary).get(season, {})
	var by_night: Dictionary = (t as Dictionary).get("night", {})
	return float(by_season.get(key, 1.0)) * lerpf(1.0, float(by_night.get(key, 1.0)), x[X_NIGHT])


func calls_now(place: String, x: PackedFloat64Array, season: String, weather: String, air := "") -> Dictionary:
	var out: Dictionary = {}
	var own := calls_of(place, air)
	for key: String in own:
		var g := float(own[key]) * turn_of(place, key, season, x) * call_level(key, x, season, weather)
		if g > 0.0:
			out[key] = g
	return out
