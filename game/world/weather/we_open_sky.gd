class_name WeOpenSky
extends RefCounted
## What the open sky does to one body in the country (cloud WE, docs/cloud/we/sky.md): heat, lightning on a height, a
## gale in the face, and what of the weather can be seen ahead. Pure functions over WeatherActs (how hard the air is) and
## the ground he stands on; nothing kept, no scene. ValleyWeCountry walks the world and asks. Numbers: "open" in
## data/world/weather_acts.json.

const FOOT_WORK := {&"idle": "idle", &"walk": "walk", &"hard": "hard"}
const SALT_DUE := 11
const SALT_MIN := 12


static func rules(part: String) -> Dictionary:
	return (WeatherActs.rules().get("open", {}) as Dictionary).get(part, {})


static func _f(d: Dictionary, k: String, v: float) -> float:
	return float(d.get(k, v))


# ------------------------------------------------------------------ heat

## How high the sun's own heat stands, 0..1: none at dawn and dusk, whole from mid-morning to mid-afternoon.
static func sun01(at_hour: float) -> float:
	var hour := DayLight.sun_hour(at_hour)
	var h := rules("heat")
	var up: Array = h.get("sun_up", [7.0, 10.0])
	var down: Array = h.get("sun_down", [16.0, 19.0])
	return smoothstep(float(up[0]), float(up[1]), hour) * (1.0 - smoothstep(float(down[0]), float(down[1]), hour))


## The heat a body has to bear now, 0..1: what NeedsSim's `heat` rises or falls toward. `at`: {hour, shade, water,
## work (&"idle" | &"walk" | &"hard"), insulation (his clothes', NeedsSim's own), rider (true: the horse does the work)}.
static func heat_load(from: Variant, at: Dictionary) -> float:
	var l := float(WeatherActs.loads(from)[&"heat"]) * WeatherActs.bears(from, &"heat")
	var k := minf(WeatherActs.strength(from), 1.25)
	if l <= 0.0 or k <= 0.0:
		return 0.0
	var h := rules("heat")
	var sky := 1.0 if WeatherActs.state(from) in ["clear", "heatwave"] else _f(h, "cloud", 0.6)
	var sun := lerpf(_f(h, "no_sun", 0.4), 1.0, sun01(float(at.get("hour", 12.0))) * sky)
	var work := _f(h.get("work", {}), String(at.get("work", &"walk")), 0.8)
	var ins := clampf((float(at.get("insulation", 0.15)) - 0.15) / 0.45, 0.0, 1.0)
	var out := l * sun * work * lerpf(1.0, _f(h, "warm_clothes", 1.35), ins)
	if bool(at.get("shade", false)):
		out *= _f(h, "shade", 0.4)
	if bool(at.get("water", false)):
		out *= _f(h, "water", 0.1)
	return clampf(out * k, 0.0, 1.0)


## The share of his wind he gets back with `heat` (0..100) in him: whole until it is felt, never under 1 - regen_loss.
static func wind_kept(heat: float) -> float:
	var h := rules("heat")
	var lo := _f(h, "felt", 35.0)
	return 1.0 - _f(h, "regen_loss", 0.3) * clampf((heat - lo) / maxf(1.0, 100.0 - lo), 0.0, 1.0)


## How much more a gait costs a horse under the same sky (1.0 = as ever).
static func horse_drain(from: Variant, hour: float, shade: bool, water: bool) -> float:
	return 1.0 + _f(rules("heat"), "mount", 0.45) * heat_load(from, {"hour": hour, "shade": shade, "water": water, "work": &"hard"})


## The air as his thirst has it (C): cooler in the shade.
static func thirst_c(air: float, shade: bool, heat_borne: float) -> float:
	return air - _f(rules("heat"), "shade_c", 6.0) if shade and heat_borne > 0.0 else air


## Whether the ground itself stands between him and the sun: a canyon's wall, a steep hill. `ground`: (x, z) -> height.
## The sun's way is the sky's own (AtmosphereRig: from the east by the south to the west).
static func ground_shades(ground: Callable, at: Vector3, at_hour: float) -> bool:
	var hour := DayLight.sun_hour(at_hour)
	var arc := sin(clampf((hour - 5.5) / 13.5, 0.0, 1.0) * PI)
	if arc <= 0.02:
		return true
	var rise := tan(deg_to_rad(clampf(5.0 + arc * 51.0, 5.0, 66.0)))
	var yaw := deg_to_rad(lerpf(AtmosphereRig.SUN_YAW_DAWN_DEG, AtmosphereRig.SUN_YAW_DUSK_DEG, clampf((hour - 6.0) / 13.0, 0.0, 1.0)))
	var d := Vector2(sin(yaw), cos(yaw))
	for m: float in [3.0, 6.0, 10.0, 16.0, 24.0, 36.0]:
		if float(ground.call(at.x + d.x * m, at.z + d.y * m)) > at.y + 1.7 + rise * m:
			return true
	return false


# ------------------------------------------------------------------ lightning on a height

## How he stands against the land round him: {rise (m above the mean of the ground 40 and 60 m off), over (m by which the
## highest ground within 60 m stands above his)}.
static func standing(ground: Callable, at: Vector3) -> Dictionary:
	var here := float(ground.call(at.x, at.z))
	var sum := 0.0
	var top := -INF
	for r: float in [20.0, 40.0, 60.0]:
		for i in 8:
			var a := TAU * float(i) / 8.0
			var y := float(ground.call(at.x + sin(a) * r, at.z + cos(a) * r))
			top = maxf(top, y)
			if r > 20.0:
				sum += y
	return {"rise": here - sum / 16.0, "over": top - here}


## What a bolt would find in him: &"height" (he stands highest), &"tree" (he shelters under a lone tree), or &"".
## `trees`: how far (m) each tree within 20 m stands. A wood draws no one bolt to him; a tree on the hilltop some way off
## takes it in his stead; crouching low saves him anywhere but under the tree.
static func danger(stand: Dictionary, trees: PackedFloat32Array, crouched: bool, mounted: bool) -> StringName:
	var s := rules("storm")
	if trees.size() >= int(s.get("wood_trees", 4)):
		return &""
	var near := INF
	for d in trees:
		near = minf(near, d)
	var tall := _f(s, "mounted_m", 1.0) if mounted else 0.0
	var rise := float(stand["rise"]) + tall
	if near <= _f(s, "tree_m", 4.5):
		return &"tree" if rise > _f(s, "hollow_m", -2.5) else &""
	if near < INF or crouched and not mounted:
		return &""
	return &"height" if rise >= _f(s, "rise_m", 1.5) and float(stand["over"]) <= _f(s, "over_m", 1.8) + tall else &""


## The minute (absolute) in the stretch of `slot_min` minutes that holds `minute` at which lightning comes down close by if
## there is a storm, or -1. By the world's seed and the clock alone: a load brings the same bolt.
static func strike_at(world_seed: int, minute: int, chance: float) -> int:
	var span := int(rules("storm").get("slot_min", 24))
	var n := floori(float(minute) / float(span))
	var eid := RealmRng.hash_string("lightning_height")
	if RealmRng.draw_f01(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, n, SALT_DUE) >= chance:
		return -1
	var lead := int(rules("storm").get("warn_min", 8))
	return n * span + RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_FIRE_IGNITE, n, SALT_MIN, lead, span - 1)


## The chance that a stretch of a storm has such a bolt in it.
static func strike_chance(from: Variant) -> float:
	if WeatherActs.state(from) != "storm":
		return 0.0
	return clampf(_f(rules("storm"), "chance", 0.6) * WeatherActs.strength(from), 0.0, 1.0) * WeatherActs.bears(from, &"thunder")


## What the bolt takes of `hp` (of `most`): a hard blow, and he is always left standing with `leaves` of his whole health.
static func strike_harm(hp: float, most: float) -> float:
	var s := rules("storm")
	return clampf(_f(s, "harm", 0.4) * most, 0.0, maxf(0.0, hp - _f(s, "leaves", 0.12) * most))


# ------------------------------------------------------------------ a gale in the face

## The share of his pace the wind leaves him as he goes along `way` (flat): only against it, only in a gale.
static func gale_pace(from: Variant, way: Vector3) -> float:
	var l := float(WeatherActs.loads(from)[&"gale"])
	var w := WeatherActs.wind_ms(from)
	var d := Vector3(way.x, 0.0, way.z)
	if l <= 0.0 or d.length() < 0.3 or w.length() < 0.1:
		return 1.0
	var against := maxf(0.0, -w.normalized().dot(d.normalized()))
	return 1.0 - clampf(_f(rules("gale"), "loss", 0.3) * l * against * WeatherActs.bears(from, &"gale") * WeatherActs.strength(from), 0.0, 0.45)


# ------------------------------------------------------------------ mist at dawn

## Whether land `bid` has a mist of its own at dawn (data/biomes weather.specials), and how often (its fog, 0..1).
static func mist_odds(ws: WeatherClimateSim, bid: String) -> float:
	var m: Dictionary = ws._biome_catalog[bid] if ws._biome_catalog.has(bid) else ws.get_biome_meta(bid)     # read only: asked many times a frame at dawn
	for sp: Variant in m.get("specials", []):
		if String(sp) in (rules("mist").get("specials", []) as Array):
			return clampf(float(m.get("fog_bps", 0)) / 10000.0 * _f(rules("mist"), "often", 1.0), 0.0, 0.95)
	return 0.0


## Whether mist lies on land `bid` on the morning of `day` if the sky is still: by the world's seed alone.
static func mist_morning(ws: WeatherClimateSim, bid: String, day: int) -> bool:
	var odds := mist_odds(ws, bid)
	return odds > 0.0 and RealmRng.draw_f01(ws.world_seed, RealmRng.hash_string("dawn_mist:" + bid), RealmRng.STREAM_TRV_WEATHER, day, 7) < odds


## When the dawn mist gathers, stands, begins to lift and is gone, by today's clock: the data has it by the sun.
static func mist_hours() -> Array:
	return (rules("mist").get("hours", [4.0, 5.5, 8.0, 10.0]) as Array).map(func(h: Variant) -> float: return DayLight.clock_hour(float(h)))


## How thick the dawn mist lies now, 0..1: it gathers before light, stands, and is gone by mid-morning. Only under a sky
## with nothing falling from it and no wind.
@warning_ignore("integer_division")
static func mist01(ws: WeatherClimateSim) -> float:
	if ws == null or ws._manual_override_active or not ws.systems_weather_enabled or ws.surface_precipitation_blocked \
			or not (ws.weather_state in ["clear", "overcast"]) or ws.ambient_temp_dc < -20:
		return 0.0
	var h := float(posmod(ws.current_tick, 1440)) / 60.0
	var hrs: Array = mist_hours()
	if h <= float(hrs[0]) or h >= float(hrs[3]) or not mist_morning(ws, ws.surface_land(), ws.current_tick / 1440):
		return 0.0
	return smoothstep(float(hrs[0]), float(hrs[1]), h) * (1.0 - smoothstep(float(hrs[2]), float(hrs[3]), h))


## How thick the dawn mist lies over land `bid` now, 0..1, seen from outside it (`mist01` for the land he is in).
static func mist_over(ws: WeatherClimateSim, bid: String) -> float:
	if ws == null or bid == "" or bid == ws.surface_land():
		return mist01(ws)
	if ws._manual_override_active or not ws.systems_weather_enabled or ws.surface_precipitation_blocked:
		return 0.0
	var h := float(posmod(ws.current_tick, 1440)) / 60.0
	var hrs: Array = mist_hours()
	@warning_ignore("integer_division")
	if h <= float(hrs[0]) or h >= float(hrs[3]) or not mist_morning(ws, bid, ws.current_tick / 1440):
		return 0.0
	var st := ws.land_state_now(bid)
	if not (st in ["clear", "overcast"]) or ws.day_warmth_dc(bid, st) < 0:
		return 0.0
	return smoothstep(float(hrs[0]), float(hrs[1]), h) * (1.0 - smoothstep(float(hrs[2]), float(hrs[3]), h))


## Whether the coming dawn has mist, as an evening can tell it: the seed's morning, and a sky that will be fair by then.
@warning_ignore("integer_division")
static func mist_ahead(ws: WeatherClimateSim) -> bool:
	if ws == null or ws._manual_override_active or WeatherActs.strength(ws) <= 0.0:
		return false
	var h := posmod(ws.current_tick, 1440) / 60
	var day := ws.current_tick / 1440 + (1 if h >= 10 else 0)
	if not mist_morning(ws, ws.surface_land(), day):
		return false
	var at := day * 1440 + roundi(DayLight.clock_hour(6.0) * 60.0) - ws.current_tick
	var st := ws.weather_state
	for t: Dictionary in ws.peek_turns(ceili(float(maxi(at, 0)) / 360.0) + 1):
		if int(t["in_ticks"]) <= at:
			st = String(t["state"])
	return st in ["clear", "overcast"]


## The weather as it is to eyes and ears and to every rule: the sim's own, or fog while the dawn mist lies thick.
static func shown_state(ws: WeatherClimateSim) -> String:
	return "fog" if ws.weather_state != "fog" and mist01(ws) >= 0.5 else ws.weather_state


## The snapshot with the dawn mist in it: what the sky, the sound and the calendar are given.
static func with_mist(ws: WeatherClimateSim, snap: Dictionary) -> Dictionary:
	var m := mist01(ws)
	if m > 0.0:
		snap["visibility_m"] = mini(int(snap["visibility_m"]), roundi(lerpf(400.0, 60.0, m)))
		snap["weather_state"] = shown_state(ws)
		snap["weather_label"] = ws.label_of(String(snap["weather_state"]))
	return snap


## The mist's own next turn: {state, in_hours} until it lies thick, or until it has lifted; {} when there is none about.
static func mist_turn(ws: WeatherClimateSim) -> Dictionary:
	var h := float(posmod(ws.current_tick, 1440)) / 60.0
	var hrs: Array = mist_hours()
	if mist01(ws) >= 0.5:
		return {"state": ws.weather_state, "in_hours": maxf(0.0, (float(hrs[2]) + float(hrs[3])) * 0.5 - h)}
	if h >= float(hrs[2]) and h < float(hrs[3]) or not mist_ahead(ws):
		return {}
	return {"state": "fog", "in_hours": fposmod(float(hrs[1]) - h, 24.0)}


# ------------------------------------------------------------------ what lies ahead

## The first other land on his way: {land, m (how far its edge), at (a point some way into it)} or {}. `land_at`: (x, z) -> biome.
static func land_ahead(land_at: Callable, at: Vector3, way: Vector3, here: String) -> Dictionary:
	var d := Vector2(way.x, way.z)
	if d.length() < 0.1:
		return {}
	d = d.normalized()
	var s := rules("signs")
	var step := _f(s, "step_m", 40.0)
	for i in range(1, int(_f(s, "far_m", 640.0) / step) + 1):
		var p := Vector2(at.x, at.z) + d * step * float(i)
		var b := String(land_at.call(p.x, p.y))
		if b != "" and b != here:
			var q := p + d * _f(s, "into_m", 180.0)
			return {"land": b, "m": step * float(i), "at": Vector3(q.x, 0.0, q.y)}
	return {}


## What stands over a land and can be seen from outside it: its own weather now when that is worth a word, else "".
static func seen_over(from: Variant, land: String) -> String:
	var ws := WeatherActs.sim_of(from)
	if ws == null or WeatherActs.strength(ws) <= 0.0 or land == "":
		return ""
	var st := ws.land_state_now(land)
	if mist_over(ws, land) >= 0.5:                       # a dawn mist counts while it will still lie there when he comes into it
		var hrs: Array = mist_hours()
		var left := (float(hrs[2]) + float(hrs[3])) * 0.5 - float(posmod(ws.current_tick, 1440)) / 60.0
		if left * 60.0 > float(WeatherClimateSim.LAND_TURN_TICKS):
			st = "fog"
	return st if st in (rules("signs").get("seen", []) as Array) and st != WeatherActs.state(ws) else ""
