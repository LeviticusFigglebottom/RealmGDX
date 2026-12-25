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
	var zzt := Time.get_ticks_usec()
	return d.get("animals", {}) as Dictionary


static func clamp_knob(d: Dictionary, k: float) -> float:
	var zzt := Time.get_ticks_usec()
	var a := adoc(d)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd clamp_knob:27")
	if not is_finite(k):
		return float(a.get("knob_default", 1.0))
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd clamp_knob:29")
	return clampf(k, 0.0, float(a.get("knob_max", 3.0)))


static func hour_class(d: Dictionary, hour: float) -> String:
	var zzt := Time.get_ticks_usec()
	for c: String in ["dawn", "dusk", "night"]:
		if WaysideModel.in_span(d, c, hour):
			return c
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd hour_class:36")
	return "day"


static func weights(d: Dictionary, biome: String, hour: float, season: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd weights:41")
	var hc := hour_class(d, hour)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd weights:42")
	var sp: Dictionary = adoc(d).get("species", {})
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd weights:43")
	var ids: Array = sp.keys()
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd weights:44")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd weights:45")
	for id: String in ids:
		var s: Dictionary = sp[id]
		var bw := float((s.get("biomes", {}) as Dictionary).get(biome, 0.6))
		var hw := float((s.get("hours", {}) as Dictionary).get(hc, 1.0))
		var sw := float((s.get("seasons", {}) as Dictionary).get(season, 1.0))
		var w := bw * hw * sw
		if w > 0.0:
			out[id] = w
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd weights:53")
	return out


static func activity(d: Dictionary, biome: String, hour: float, season: String) -> float:
	var zzt := Time.get_ticks_usec()
	var a := adoc(d)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd activity:58")
	var tot := 0.0
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd activity:59")
	for w: Variant in weights(d, biome, hour, season).values():
		tot += float(w)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd activity:61")
	var band: Array = a.get("activity_band", [0.4, 1.6])
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd activity:62")
	var act := tot / maxf(0.01, float(a.get("norm", 3.0)))
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd activity:63")
	if season == "winter":
		act *= float(a.get("winter_activity", 1.3))
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd activity:65")
	return clampf(act, float(band[0]), float(band[1]))


## Is a sighting due after `view.walked_m` metres? The quiet stretch (quiet_m / (knob * act), never under floor_m),
## then each check is p = knob * act * check_m / extra_m, at most max_check_p.
static func due(d: Dictionary, view: Dictionary, knob: float, act: float, seed: int, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := adoc(d)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:72")
	var k := clamp_knob(d, knob)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:73")
	if k <= 0.0:
		return {"due": false, "p": 0.0, "reason": "knob_off"}
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:75")
	var rate := maxf(0.01, k * act)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:76")
	var quiet := maxf(float(a.get("floor_m", 90.0)), float(a.get("quiet_m", 150.0)) / rate)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:77")
	var since := float(view.get("walked_m", 0.0)) - float(view.get("last_m", -1.0e9))
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:78")
	if since < quiet:
		return {"due": false, "p": 0.0, "reason": "quiet"}
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:80")
	var p := minf(float(a.get("max_check_p", 0.5)), rate * float(a.get("check_m", 20.0)) / maxf(1.0, float(a.get("extra_m", 150.0))))
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:81")
	var hit := RealmRng.draw_f01(seed, SALT ^ slot, STREAM, int(view.get("checks", 0)), 0) < p
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd due:82")
	return {"due": hit, "p": p, "reason": "drawn" if hit else "missed"}


static func draw(d: Dictionary, biome: String, hour: float, season: String, seed: int, slot: int, n: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := adoc(d)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:87")
	var ws := weights(d, biome, hour, season)
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:88")
	var ids: Array = ws.keys()
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:89")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:90")
	if ids.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:92")
	var arr: Array = []
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:93")
	for id: String in ids:
		arr.append(float(ws[id]))
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:95")
	var sid := String(ids[RealmRng.pick_weighted(arr, seed, SALT ^ slot, STREAM, n, 1)])
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:96")
	var s: Dictionary = (a.get("species", {}) as Dictionary)[sid]
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:97")
	var cr: Array = s.get("count", [1, 1])
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:98")
	var count := RealmRng.draw_int_range(seed, SALT ^ slot, STREAM, n, 2, int(cr[0]), int(cr[1]))
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:99")
	count += int((s.get("season_count", {}) as Dictionary).get(season, 0))
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:100")
	var spr: Array = s.get("speed", [3.0, 4.0])
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:101")
	var w: Dictionary = s.get("words", {})
	zzt = LoadTrace.zz(zzt, "wayside_animals.gd draw:102")
	return {"species": sid, "body": String(s.get("body", sid)), "count": count,
		"speed": RealmRng.draw_float_range(seed, SALT ^ slot, STREAM, n, 3, float(spr[0]), float(spr[1])),
		"line": String((s.get("season_lines", {}) as Dictionary).get(season, "")), "name": String(w.get("name", sid)),
		"plural": String(w.get("plural", sid)), "flock": bool(s.get("flock", false)), "side": 1.0 if RealmRng.draw_f01(seed, SALT ^ slot, STREAM, n, 4) < 0.5 else -1.0,
		"ahead": RealmRng.draw_float_range(seed, SALT ^ slot, STREAM, n, 5, float((a.get("ahead_m", [22, 34]) as Array)[0]), float((a.get("ahead_m", [22, 34]) as Array)[1]))}
