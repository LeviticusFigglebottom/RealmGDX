class_name WaysideAnimals
extends RefCounted
## Cloud U part 3: wild animals that cross the road, the pure model (data/surfacing/wayside_life.json "animals").
## Which species by the road's biome, the hour and the season; when the next sighting falls by metres walked; what
## is drawn. The bodies are WildlifeHerds' own (WildlifeHerds.add_crossing): once across, a herd grazes, watches and
## flees like every herd there. Deterministic: RealmRng, STREAM_MON_SPAWN keyed by the slot's sighting counter.
##
##   hour_class(d, hour)                 "dawn" | "dusk" | "night" | "day"
##   weights(d, biome, hour, season)     {species: weight}
##   activity(d, biome, hour, season)    the sum of the weights over norm, clamped to activity_band (winter x winter_activity)
##   due(d, view, knob, activity, seed, slot)  {due, p, reason}; view = {walked_m, last_m, checks}
##   draw(d, biome, hour, season, seed, slot, n)  {species, body, count, speed, line, name, plural, flock}
##
## The mean: one sighting every quiet_m + extra_m / (knob * activity) metres walked outside the town (about 300 m at
## knob 1 and activity 1), never under floor_m; the knob is the journey override travel.wildlife (0..3, 0 = none).

const STREAM := RealmRng.STREAM_MON_SPAWN
const SALT := 0x5741594e494d0000


static func adoc(d: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = adoc_q111(d)
	ValleyLife.QE("wayside_animals.adoc", _qt)
	return _qr


static func adoc_q111(d: Dictionary) -> Dictionary:
	return d.get("animals", {}) as Dictionary


static func clamp_knob(d: Dictionary, k: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = clamp_knob_q111(d, k)
	ValleyLife.QE("wayside_animals.clamp_knob", _qt)
	return _qr


static func clamp_knob_q111(d: Dictionary, k: float) -> float:
	var a := adoc(d)
	if not is_finite(k):
		return float(a.get("knob_default", 1.0))
	return clampf(k, 0.0, float(a.get("knob_max", 3.0)))


static func hour_class(d: Dictionary, hour: float) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = hour_class_q111(d, hour)
	ValleyLife.QE("wayside_animals.hour_class", _qt)
	return _qr


static func hour_class_q111(d: Dictionary, hour: float) -> String:
	for c: String in ["dawn", "dusk", "night"]:
		if WaysideModel.in_span(d, c, hour):
			return c
	return "day"


static func weights(d: Dictionary, biome: String, hour: float, season: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = weights_q111(d, biome, hour, season)
	ValleyLife.QE("wayside_animals.weights", _qt)
	return _qr


static func weights_q111(d: Dictionary, biome: String, hour: float, season: String) -> Dictionary:
	var out: Dictionary = {}
	var hc := hour_class(d, hour)
	var sp: Dictionary = adoc(d).get("species", {})
	var ids: Array = sp.keys()
	ids.sort()
	for id: String in ids:
		var s: Dictionary = sp[id]
		var bw := float((s.get("biomes", {}) as Dictionary).get(biome, 0.6))
		var hw := float((s.get("hours", {}) as Dictionary).get(hc, 1.0))
		var sw := float((s.get("seasons", {}) as Dictionary).get(season, 1.0))
		var w := bw * hw * sw
		if w > 0.0:
			out[id] = w
	return out


static func activity(d: Dictionary, biome: String, hour: float, season: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = activity_q111(d, biome, hour, season)
	ValleyLife.QE("wayside_animals.activity", _qt)
	return _qr


static func activity_q111(d: Dictionary, biome: String, hour: float, season: String) -> float:
	var a := adoc(d)
	var tot := 0.0
	for w: Variant in weights(d, biome, hour, season).values():
		tot += float(w)
	var band: Array = a.get("activity_band", [0.4, 1.6])
	var act := tot / maxf(0.01, float(a.get("norm", 3.0)))
	if season == "winter":
		act *= float(a.get("winter_activity", 1.3))
	return clampf(act, float(band[0]), float(band[1]))


## Is a sighting due after `view.walked_m` metres? The quiet stretch (quiet_m / (knob * act), never under floor_m),
## then each check is p = knob * act * check_m / extra_m, at most max_check_p.
static func due(d: Dictionary, view: Dictionary, knob: float, act: float, seed: int, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = due_q111(d, view, knob, act, seed, slot)
	ValleyLife.QE("wayside_animals.due", _qt)
	return _qr


static func due_q111(d: Dictionary, view: Dictionary, knob: float, act: float, seed: int, slot: int) -> Dictionary:
	var a := adoc(d)
	var k := clamp_knob(d, knob)
	if k <= 0.0:
		return {"due": false, "p": 0.0, "reason": "knob_off"}
	var rate := maxf(0.01, k * act)
	var quiet := maxf(float(a.get("floor_m", 90.0)), float(a.get("quiet_m", 150.0)) / rate)
	var since := float(view.get("walked_m", 0.0)) - float(view.get("last_m", -1.0e9))
	if since < quiet:
		return {"due": false, "p": 0.0, "reason": "quiet"}
	var p := minf(float(a.get("max_check_p", 0.5)), rate * float(a.get("check_m", 20.0)) / maxf(1.0, float(a.get("extra_m", 150.0))))
	var hit := RealmRng.draw_f01(seed, SALT ^ slot, STREAM, int(view.get("checks", 0)), 0) < p
	return {"due": hit, "p": p, "reason": "drawn" if hit else "missed"}


static func draw(d: Dictionary, biome: String, hour: float, season: String, seed: int, slot: int, n: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = draw_q111(d, biome, hour, season, seed, slot, n)
	ValleyLife.QE("wayside_animals.draw", _qt)
	return _qr


static func draw_q111(d: Dictionary, biome: String, hour: float, season: String, seed: int, slot: int, n: int) -> Dictionary:
	var a := adoc(d)
	var ws := weights(d, biome, hour, season)
	var ids: Array = ws.keys()
	ids.sort()
	if ids.is_empty():
		return {}
	var arr: Array = []
	for id: String in ids:
		arr.append(float(ws[id]))
	var sid := String(ids[RealmRng.pick_weighted(arr, seed, SALT ^ slot, STREAM, n, 1)])
	var s: Dictionary = (a.get("species", {}) as Dictionary)[sid]
	var cr: Array = s.get("count", [1, 1])
	var count := RealmRng.draw_int_range(seed, SALT ^ slot, STREAM, n, 2, int(cr[0]), int(cr[1]))
	count += int((s.get("season_count", {}) as Dictionary).get(season, 0))
	var spr: Array = s.get("speed", [3.0, 4.0])
	var w: Dictionary = s.get("words", {})
	return {"species": sid, "body": String(s.get("body", sid)), "count": count,
		"speed": RealmRng.draw_float_range(seed, SALT ^ slot, STREAM, n, 3, float(spr[0]), float(spr[1])),
		"line": String((s.get("season_lines", {}) as Dictionary).get(season, "")), "name": String(w.get("name", sid)),
		"plural": String(w.get("plural", sid)), "flock": bool(s.get("flock", false)), "side": 1.0 if RealmRng.draw_f01(seed, SALT ^ slot, STREAM, n, 4) < 0.5 else -1.0,
		"ahead": RealmRng.draw_float_range(seed, SALT ^ slot, STREAM, n, 5, float((a.get("ahead_m", [22, 34]) as Array)[0]), float((a.get("ahead_m", [22, 34]) as Array)[1]))}
