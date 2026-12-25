class_name RoadLifeMix
extends RefCounted
## Cloud U part 1: who travels the roads and how many, from the world's state (pure, static, no scene).
##
##   per_km(d, klass, hour, f, knob)   the named mean (data/surfacing/road_life.json density.classes: parties per km
##                                     of road, both directions, by class and hour band) times the world's
##                                     multipliers (war, armies near, a fair, market day, a storm, winter, danger the
##                                     travellers reported here) times the knob, never above cap_per_km.
##   weights(d, klass, hour, f, tags, dir)   each kind's share of the parties setting out at that hour: its road
##                                     weight, its own multipliers from the facts (war brings the watch and the levy,
##                                     famine brings families on the move, a fair brings pedlars and minstrels), its
##                                     departure hours, and whether this road leads to any place it goes to.
##   facts                             WildWorldRead.read(...).facts (the Chronicle, the season, the weather, the
##                                     player) plus day facts: fair, market_day, and per road danger (0..1).
## Every number is in the data; this file only combines them.

const DOC_PATH := "surfacing/road_life.json"
## Game seconds per real second when valley_clock.json cannot be read.
const DEFAULT_TIME_SCALE := 48.0

static var _doc_cache: Dictionary = {}
static var _scale_cache := -1.0


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc_cache.is_empty():
		var d: Variant = DataRoot.load_json(DOC_PATH)
		_doc_cache = d if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd doc:29")
	return _doc_cache


## Game seconds that pass per real second on the valley clock (data/ai/valley_clock.json time_scale).
static func time_scale() -> float:
	var zzt := Time.get_ticks_usec()
	if _scale_cache < 0.0:
		_scale_cache = float(AiData.load_doc("valley_clock").get("time_scale", DEFAULT_TIME_SCALE))
		if _scale_cache <= 0.0:
			_scale_cache = DEFAULT_TIME_SCALE
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd time_scale:38")
	return _scale_cache


## The rate the valley clock really runs at (it follows the sky, time.day_length_min).
static func set_time_scale(scale: float) -> void:
	var zzt := Time.get_ticks_usec()
	if scale > 0.0:
		_scale_cache = scale


## A walking speed in m/s (what the player sees) as metres per valley-clock minute.
static func m_per_game_min(speed_mps: float) -> float:
	var zzt := Time.get_ticks_usec()
	return speed_mps * 60.0 / time_scale()


static func knob_spec(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (d.get("density", {}) as Dictionary).get("scale", {}) as Dictionary


static func clamp_knob(d: Dictionary, k: float) -> float:
	var zzt := Time.get_ticks_usec()
	var ks := knob_spec(d)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd clamp_knob:58")
	return clampf(k, float(ks.get("min", 0.0)), float(ks.get("max", 3.0)))


static func kinds(d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return d.get("kinds", {}) as Dictionary


## The class's base mean at `hour` (0..24), parties per km both directions.
static func base_per_km(d: Dictionary, klass: String, hour: float) -> float:
	var zzt := Time.get_ticks_usec()
	var bands: Array = ((d.get("density", {}) as Dictionary).get("classes", {}) as Dictionary).get(klass, []) as Array
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd base_per_km:68")
	var out := 0.0
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd base_per_km:69")
	var h := fposmod(hour, 24.0)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd base_per_km:70")
	for b_v: Variant in bands:
		var b := b_v as Dictionary
		if h >= float(b.get("from", 0.0)):
			out = float(b.get("per_km", 0.0))
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd base_per_km:74")
	return out


static func cap_per_km(d: Dictionary, klass: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float(((d.get("density", {}) as Dictionary).get("cap_per_km", {}) as Dictionary).get(klass, 0.0))


## The world's multiplier on how many set out (the loop back). `f` carries the facts; danger is 0..1.
static func multiplier(d: Dictionary, f: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var m: Dictionary = (d.get("density", {}) as Dictionary).get("multipliers", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:84")
	var out := 1.0
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:85")
	if float(f.get("war", 0.0)) > 0.0:
		out *= float(m.get("war", 1.0))
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:87")
	if float(f.get("armies_near", 0.0)) > 0.0:
		out *= lerpf(1.0, float(m.get("armies_near", 1.0)), clampf(float(f["armies_near"]), 0.0, 1.0))
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:89")
	if float(f.get("fair", 0.0)) > 0.0:
		out *= float(m.get("fair", 1.0))
	elif float(f.get("market_day", 0.0)) > 0.0:
		out *= float(m.get("market_day", 1.0))
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:93")
	if float(f.get("storm", 0.0)) > 0.0:
		out *= float(m.get("storm", 1.0))
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:95")
	if float(f.get("season_winter", 0.0)) > 0.0:
		out *= float(m.get("winter", 1.0))
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:97")
	var dg := clampf(float(f.get("danger", 0.0)), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:98")
	if dg > 0.0:
		out *= lerpf(1.0, float(m.get("danger_full", 1.0)), dg)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd multiplier:100")
	return maxf(out, float(m.get("min_total", 0.0)))


## The mean parties per km (both directions) at `hour`, with the world's state and the knob: never above the cap.
static func per_km(d: Dictionary, klass: String, hour: float, f: Dictionary, knob: float) -> float:
	var zzt := Time.get_ticks_usec()
	var k := clamp_knob(d, knob)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd per_km:106")
	if k <= 0.0:
		return 0.0
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd per_km:108")
	return minf(base_per_km(d, klass, hour) * multiplier(d, f) * k, cap_per_km(d, klass))


## The hours [from, to] in which a kind camps: its own `camp_h` (a family stops at dusk) or everybody's.
static func camp_h(d: Dictionary, spec: Dictionary = {}) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var own: Array = spec.get("camp_h", []) as Array
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd camp_h:114")
	if own.size() == 2:
		return Vector2(float(own[0]), float(own[1]))
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd camp_h:116")
	var t: Dictionary = d.get("time", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd camp_h:117")
	return Vector2(float(t.get("camp_from_h", 21.0)), float(t.get("camp_to_h", 5.0)))


static func in_camp_hours(d: Dictionary, hour: float, spec: Dictionary = {}) -> bool:
	var zzt := Time.get_ticks_usec()
	var c := camp_h(d, spec)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd in_camp_hours:122")
	var a := c.x
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd in_camp_hours:123")
	var b := c.y
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd in_camp_hours:124")
	var h := fposmod(hour, 24.0)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd in_camp_hours:125")
	return (h >= a or h < b) if a > b else (h >= a and h < b)


static func is_fair(d: Dictionary, day: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var t: Dictionary = d.get("time", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd is_fair:130")
	var every := maxi(1, int(t.get("fair_every_days", 28)))
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd is_fair:131")
	return posmod(day, every) == posmod(int(t.get("fair_offset", 0)), every)


## Whether a kind may travel a road whose places carry `tags` ("*" = any: a region road between named places).
static func goes_to(spec: Dictionary, tags: Array) -> bool:
	var zzt := Time.get_ticks_usec()
	if "*" in tags:
		return true
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd goes_to:138")
	for p: Variant in spec.get("places", []) as Array:
		if p in tags:
			return true
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd goes_to:141")
	return false


## Each kind's weight among the parties setting out on a road of `klass` at `hour`, in stream `dir` (0 outward from
## the road's inner end, 1 inward). Zero for a kind that cannot be here now.
static func weights(d: Dictionary, klass: String, hour: float, f: Dictionary, tags: Array, dir: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd weights:148")
	var ks := kinds(d)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd weights:149")
	var ids: Array = ks.keys()
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd weights:150")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd weights:151")
	for id: String in ids:
		var spec: Dictionary = ks[id]
		var w := float((spec.get("roads", {}) as Dictionary).get(klass, 0.0))
		if w <= 0.0 or not goes_to(spec, tags):
			out[id] = 0.0
			continue
		var need := String(spec.get("needs", ""))
		if need != "" and float(f.get(need, 0.0)) <= 0.0:
			out[id] = 0.0
			continue
		if bool(spec.get("round_trip", false)) and dir != (1 if bool(spec.get("inbound", false)) else 0):
			out[id] = 0.0                      # a round trip sets out from its own end and comes back
			continue
		if in_camp_hours(d, hour, spec):
			w *= float(spec.get("night_weight", 0.0)) if not bool(spec.get("camps", true)) else 0.0
		var dh: Array = spec.get("depart_h", []) as Array
		if dh.size() == 2:
			var h := fposmod(hour, 24.0)
			if h < float(dh[0]) or h >= float(dh[1]):
				w = 0.0
		for fk: Variant in (spec.get("mult", {}) as Dictionary).keys():
			var fv := clampf(float(f.get(String(fk), 0.0)), 0.0, 1.0)
			if fv > 0.0:
				w *= lerpf(1.0, float((spec["mult"] as Dictionary)[fk]), fv)
		out[id] = maxf(w, 0.0)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd weights:176")
	return out


## The mean of 1/speed (game minutes per metre) over a weight table, for turning a density into a departure rate.
static func mean_min_per_m(d: Dictionary, w: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	var tot := 0.0
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd mean_min_per_m:182")
	var acc := 0.0
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd mean_min_per_m:183")
	var ks := kinds(d)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd mean_min_per_m:184")
	for id: Variant in w.keys():
		var x := float(w[id])
		if x <= 0.0:
			continue
		tot += x
		var spec: Dictionary = ks.get(id, {})
		var trip := 2.0 if bool(spec.get("round_trip", false)) else 1.0
		acc += x * trip / maxf(m_per_game_min(float(spec.get("speed_mps", 1.0))), 0.01)
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd mean_min_per_m:192")
	return acc / tot if tot > 0.0 else 0.0


## Picks a kind from a weight table with a draw in [0, 1). "" when nothing has weight.
static func pick(w: Dictionary, u: float) -> String:
	var zzt := Time.get_ticks_usec()
	var ids: Array = w.keys()
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd pick:198")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd pick:199")
	var tot := 0.0
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd pick:200")
	for id: String in ids:
		tot += float(w[id])
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd pick:202")
	if tot <= 0.0:
		return ""
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd pick:204")
	var x := u * tot
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd pick:205")
	for id: String in ids:
		x -= float(w[id])
		if x < 0.0 and float(w[id]) > 0.0:
			return id
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd pick:209")
	for i in range(ids.size() - 1, -1, -1):
		if float(w[ids[i]]) > 0.0:
			return String(ids[i])
	zzt = LoadTrace.zz(zzt, "road_life_mix.gd pick:212")
	return ""
