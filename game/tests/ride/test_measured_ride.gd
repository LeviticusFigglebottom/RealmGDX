extends SceneTree
## Cloud U part 6: the measured ride. A headless rider starts a New Journey in each world preset and rides the walked
## roads out and back (Belorgard's valley: six roads, 1.2 km in all, so 20 km is about eight laps), from 06:00 on, the
## valley clock moved on as a 6 m/s rider would spend it (20 km = about 18.5 game hours at the clock's time scale 20).
## On the way it counts what it meets: road parties (RoadTraffic groups, and the "roadlife" provider's parties when
## present), life beside the road ("wayside" features), animals (WildlifeHerds, and "wayside" animals when present),
## session Y's road encounters (WildEncounterLog) and rumours told on the road. A thing is met once per approach
## (inside MEET_M; met again only after it was farther than REARM_M).
##
## It reports, per preset: met per km (all and by source), how varied (distinct kinds, Shannon evenness), the longest
## stretch with nothing met, and what a frame costs (headless wall time per physics frame: llvmpipe / NOT GPU-verified,
## a regression guard only). Then judges each preset against BANDS. The band judge is checked with planted faults (an
## empty road, a flood, a monotonous road, a long bare gap, a costly frame) before any ride, and a live planted fault
## rides a short stretch with the road's life switched off and must fail the bands.
##
## Run: XDG_DATA_HOME="$(mktemp -d)" godot --headless --path game --script res://tests/ride/test_measured_ride.gd
##   -- km=20 presets=old_empire,dark_age  (defaults: km=20, all six presets; out=<file.json> writes the report)

const LJ := preload("res://tests/life/life_journey.gd")

const PRESETS: Array[String] = ["old_empire", "dark_age", "free_cities", "frontier_colonies", "shattered_provinces", "daggerfall_classic"]
const SEED := 11
const RIDE_MPS := 6.0          # a rider at a canter-walk mix; sets how much valley time the ride spends
const STEP_M := 2.0            # metres per physics frame (space-sampled; the clock is moved to match, see above)
const CLOCK_EVERY_M := 100.0   # the valley clock is set this often (about 5.6 game minutes)
const START_MIN := 360.0       # 06:00
const MEET_M := 30.0
const REARM_M := 60.0
const LIVE_FAULT_KM := 2.0

## What a living road must give, per preset (VISION 2.1: a named mean with a band around it). met_per_km counts
## every source; kinds_min distinct kinds met over the ride; evenness_min the Shannon evenness of the kinds met (1 =
## all kinds equally often; a road of one kind is 0); empty_max_m the longest ride with nothing met; frame_ms_p95_max
## the 95th percentile headless frame (regression guard, not a GPU budget).
const BANDS := {
	"met_per_km": [12.0, 80.0],
	"source_min_per_km": {"road": 6.0, "wayside": 4.0, "animal": 1.0},
	"animal_max_per_km": 25.0,
	"kinds_min": 8,
	"road_kinds_min": 6,
	"evenness_min": 0.45,
	"empty_max_m": 250.0,
	"frame_ms_p95_max": 120.0,
}

var _pass := 0
var _fail := 0
var _args := {}


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, id: String, what: String, detail := "") -> void:
	if cond:
		_pass += 1
		print("  PASS %s %s %s" % [id, what, detail])
	else:
		_fail += 1
		print("  FAIL %s %s %s" % [id, what, detail])


func _parse_args() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			_args[kv[0]] = kv[1]


# ------------------------------------------------------------------ the band judge (pure)

## Returns the list of broken bands for one preset's result (empty = inside every band).
static func judge(r: Dictionary, bands: Dictionary = BANDS) -> Array[String]:
	var bad: Array[String] = []
	var mpk := float(r.get("met_per_km", 0.0))
	var b: Array = bands["met_per_km"]
	if mpk < float(b[0]):
		bad.append("met_per_km %.1f < %.1f (an empty road)" % [mpk, float(b[0])])
	if mpk > float(b[1]):
		bad.append("met_per_km %.1f > %.1f (a crowd, not a road)" % [mpk, float(b[1])])
	var src: Dictionary = r.get("by_source_per_km", {})
	var smin: Dictionary = bands.get("source_min_per_km", {})
	for k: String in smin.keys():
		if float(src.get(k, 0.0)) < float(smin[k]):
			bad.append("%s %.1f/km < %.1f/km" % [k, float(src.get(k, 0.0)), float(smin[k])])
	if float(src.get("animal", 0.0)) > float(bands.get("animal_max_per_km", INF)):
		bad.append("animals %.1f/km > %.1f/km (a zoo)" % [float(src.get("animal", 0.0)), float(bands["animal_max_per_km"])])
	var road_kinds := 0
	for k: String in (r.get("by_kind", {}) as Dictionary).keys():
		if k.begins_with("road:"):
			road_kinds += 1
	if r.has("by_kind") and road_kinds < int(bands.get("road_kinds_min", 0)):
		bad.append("road kinds %d < %d (the same few walkers)" % [road_kinds, int(bands["road_kinds_min"])])
	if int(r.get("kinds", 0)) < int(bands["kinds_min"]):
		bad.append("kinds %d < %d" % [int(r.get("kinds", 0)), int(bands["kinds_min"])])
	if float(r.get("evenness", 0.0)) < float(bands["evenness_min"]):
		bad.append("evenness %.2f < %.2f (monotonous)" % [float(r.get("evenness", 0.0)), float(bands["evenness_min"])])
	if float(r.get("empty_max_m", INF)) > float(bands["empty_max_m"]):
		bad.append("longest empty stretch %.0f m > %.0f m" % [float(r.get("empty_max_m", INF)), float(bands["empty_max_m"])])
	if float(r.get("frame_ms_p95", INF)) > float(bands["frame_ms_p95_max"]):
		bad.append("frame p95 %.1f ms > %.1f ms" % [float(r.get("frame_ms_p95", INF)), float(bands["frame_ms_p95_max"])])
	return bad


static func evenness(by_kind: Dictionary) -> float:
	var total := 0.0
	for k: String in by_kind.keys():
		total += float(by_kind[k])
	if total <= 0.0 or by_kind.size() < 2:
		return 0.0
	var h := 0.0
	for k: String in by_kind.keys():
		var p := float(by_kind[k]) / total
		if p > 0.0:
			h -= p * log(p)
	return h / log(float(by_kind.size()))


func _judge_faults() -> void:
	print("-- band judge, with planted faults")
	var good := {"met_per_km": 20.0, "kinds": 9, "evenness": 0.7, "empty_max_m": 120.0, "frame_ms_p95": 30.0,
		"by_source_per_km": {"road": 9.0, "wayside": 6.0, "animal": 4.0, "encounter": 1.0}}
	_ok(judge(good).is_empty(), "RB1", "a lively road is inside every band", str(judge(good)))
	var empty := good.duplicate()
	empty["met_per_km"] = 1.0
	_ok(not judge(empty).is_empty(), "RB2", "planted fault: an empty road is caught")
	var flood := good.duplicate()
	flood["met_per_km"] = 300.0
	_ok(not judge(flood).is_empty(), "RB3", "planted fault: a flood is caught")
	var samey := good.duplicate(true)
	samey["by_kind"] = {"road:traveller": 9, "road:cart": 9, "wayside:camp": 4, "animal:deer": 3}
	_ok(not judge(samey).is_empty(), "RB4d", "planted fault: the same two kinds of traveller is caught")
	var mono := good.duplicate()
	mono["kinds"] = 1
	mono["evenness"] = 0.0
	_ok(not judge(mono).is_empty(), "RB4", "planted fault: a road of one kind is caught")
	var bare := good.duplicate(true)
	(bare["by_source_per_km"] as Dictionary)["wayside"] = 0.0
	_ok(not judge(bare).is_empty(), "RB4b", "planted fault: people but nothing beside the road is caught")
	var zoo := good.duplicate(true)
	(zoo["by_source_per_km"] as Dictionary)["animal"] = 60.0
	_ok(not judge(zoo).is_empty(), "RB4c", "planted fault: a road crowded with animals is caught")
	var gap := good.duplicate()
	gap["empty_max_m"] = 900.0
	_ok(not judge(gap).is_empty(), "RB5", "planted fault: a long bare stretch is caught")
	var cost := good.duplicate()
	cost["frame_ms_p95"] = 500.0
	_ok(not judge(cost).is_empty(), "RB6", "planted fault: a costly frame is caught")
	_ok(absf(evenness({"a": 5, "b": 5}) - 1.0) < 0.001 and evenness({"a": 9}) == 0.0, "RB7", "evenness: even is 1, one kind is 0")


# ------------------------------------------------------------------ the route

## Out and back along every road, town end first. Returns an Array of Vector2 points spaced <= STEP_M.
static func route(splines: Dictionary) -> PackedVector2Array:
	var out := PackedVector2Array()
	var ids: Array = splines.keys()
	ids.sort()
	for id: String in ids:
		var p: PackedVector2Array = splines[id]
		if p.size() < 2:
			continue
		var leg := PackedVector2Array()
		for i in range(1, p.size()):
			var a := p[i - 1]
			var b := p[i]
			var n := maxi(1, ceili(a.distance_to(b) / STEP_M))
			for k in n:
				leg.append(a.lerp(b, float(k) / n))
		leg.append(p[p.size() - 1])
		out.append_array(leg)
		leg.reverse()
		out.append_array(leg)
	return out


# ------------------------------------------------------------------ what is near

func _life(v: LivingValley, name: String) -> Object:
	var vl := ValleyLife.of(v)
	return vl.provider(name) if vl != null else null


## [{key, kind, source, pos: Vector2}] within REARM_M of p.
func _near(v: LivingValley, p: Vector3) -> Array:
	var out: Array = []
	var p2 := Vector2(p.x, p.z)
	var ad: AiDirector = v.ai_director
	var rl := _life(v, "roadlife")
	var have_parties := rl != null and rl.has_method(&"parties_near")
	if ad != null and ad.traffic != null:   # RoadTraffic's walkers and carts are not in parties_near
		for g: Dictionary in ad.traffic.roster():
			var gp: Vector3 = g["pos"]
			if Vector2(gp.x, gp.z).distance_to(p2) <= REARM_M:
				out.append({"key": "rt%d" % int(g["id"]), "kind": "road:" + String(g["type"]), "source": "road", "pos": Vector2(gp.x, gp.z)})
	if have_parties:
		for q: Variant in rl.call(&"parties_near", v, p, REARM_M):
			var d := q as Dictionary
			var qp: Variant = d.get("pos", Vector3.ZERO)
			var q2 := Vector2((qp as Vector3).x, (qp as Vector3).z) if qp is Vector3 else qp as Vector2
			out.append({"key": "rl" + str(d.get("id", "")), "kind": "road:" + String(d.get("kind", "?")), "source": "road", "pos": q2})
	var ws := _life(v, "wayside")
	if ws != null and ws.has_method(&"features_near"):
		for q: Variant in ws.call(&"features_near", v, p, REARM_M):
			var d := q as Dictionary
			var qp: Vector3 = d.get("pos", Vector3.ZERO)
			out.append({"key": "wf" + str(d.get("id", "")), "kind": "wayside:" + String(d.get("kind", "?")), "source": "wayside", "pos": Vector2(qp.x, qp.z)})
	var have_animals := ws != null and ws.has_method(&"animals_near")
	if have_animals:
		for q: Variant in ws.call(&"animals_near", v, p, REARM_M):
			var d := q as Dictionary
			var qp: Vector3 = d.get("pos", Vector3.ZERO)
			out.append({"key": "wa" + str(d.get("id", "")), "kind": "animal:" + String(d.get("kind", "?")), "source": "animal", "pos": Vector2(qp.x, qp.z)})
	elif ad != null and ad.wildlife != null:
		for a: Variant in ad.wildlife.animals:
			var ap: Vector2 = a.get(&"pos")
			if ap.distance_to(p2) <= REARM_M:
				# One sighting per herd or flock, not per bird.
				out.append({"key": "wh%d" % int(a.get(&"herd")), "kind": "animal:" + String(a.get(&"species")), "source": "animal", "pos": ap})
	return out


func _encounters(v: LivingValley) -> int:
	var lg := WildEncounterLog.of(v.session)
	return lg.entries(v.local_slot).size() if lg != null else 0


func _rumours(v: LivingValley) -> int:
	var ql: Variant = v.session.get(&"quest_log") if v.session != null else null
	if ql is Object and (ql as Object).has_method(&"get_rumors"):
		return ((ql as Object).call(&"get_rumors", v.local_slot) as Array).size()
	return 0


func _set_clock(v: LivingValley, minute: float) -> void:
	var m := fposmod(minute, 1440.0)
	var ws: Variant = v.session.get(&"weather_sim") if v.session != null else null
	if ws is Object:
		(ws as Object).set(&"hour", int(m / 60.0))
		(ws as Object).set(&"minute", int(fposmod(m, 60.0)))
	var rig: Variant = v.get(&"atmosphere_rig")
	if rig is Object and is_instance_valid(rig):
		(rig as Object).set(&"hour_of_day", m / 60.0)
	if v.ai_director != null and v.ai_director.clock != null:
		v.ai_director.clock.set_minute(m)


# ------------------------------------------------------------------ one ride

func _ride(preset: String, km: float, kill_life := false) -> Dictionary:
	var j := await LJ.begin(self, "ride_" + preset + ("_dead" if kill_life else ""), preset, SEED)
	if not bool(j.get("ok", false)):
		return {"ok": false, "error": String(j.get("error", "no valley"))}
	var v: LivingValley = j["v"]
	if kill_life:
		_kill_life(v)
	var pts := route(v.world.get_road_splines())
	var want_m := km * 1000.0
	var armed := {}          # key -> true while it counts as met and not yet left
	var by_kind := {}
	var by_source := {"road": 0, "wayside": 0, "animal": 0, "encounter": 0, "rumour": 0}
	var met := 0
	var ridden := 0.0
	var since_met := 0.0
	var empty_max := 0.0
	var next_clock := 0.0
	var frames: PackedFloat32Array = []
	var enc0 := _encounters(v)
	var rum0 := _rumours(v)
	var i := 0
	var prev := pts[0]
	while ridden < want_m and pts.size() > 1:
		var q := pts[i % pts.size()]
		ridden += prev.distance_to(q)
		since_met += prev.distance_to(q)
		prev = q
		i += 1
		if ridden >= next_clock:
			_set_clock(v, START_MIN + ridden / RIDE_MPS * 20.0 / 60.0)
			next_clock += CLOCK_EVERY_M
		var t0 := Time.get_ticks_usec()
		LJ.stand(v, Vector3(q.x, 0.0, q.y), Vector3(pts[(i + 1) % pts.size()].x, 0.0, pts[(i + 1) % pts.size()].y))
		await physics_frame
		frames.append(float(Time.get_ticks_usec() - t0) / 1000.0)
		var seen := {}
		for n: Dictionary in _near(v, v.player_actor.global_position):
			var key := String(n["key"])
			seen[key] = true
			if armed.has(key):
				continue
			if (n["pos"] as Vector2).distance_to(q) <= MEET_M:
				armed[key] = true
				met += 1
				since_met = 0.0
				by_kind[String(n["kind"])] = int(by_kind.get(String(n["kind"]), 0)) + 1
				by_source[String(n["source"])] = int(by_source[String(n["source"])]) + 1
		for key: String in armed.keys():
			if not seen.has(key):
				armed.erase(key)
		var enc := _encounters(v)
		if enc > enc0:
			for _k in enc - enc0:
				met += 1
				by_kind["encounter"] = int(by_kind.get("encounter", 0)) + 1
				by_source["encounter"] = int(by_source["encounter"]) + 1
			enc0 = enc
			since_met = 0.0
		var rum := _rumours(v)
		if rum > rum0:
			by_source["rumour"] = int(by_source["rumour"]) + (rum - rum0)
			rum0 = rum
		empty_max = maxf(empty_max, since_met)
	frames.sort()
	var mean := 0.0
	for f: float in frames:
		mean += f
	mean /= maxf(1.0, float(frames.size()))
	var r := {
		"ok": true, "preset": preset, "km": ridden / 1000.0, "met": met,
		"met_per_km": float(met) / maxf(0.001, ridden / 1000.0),
		"by_source_per_km": {}, "by_kind": by_kind, "kinds": by_kind.size(), "evenness": evenness(by_kind),
		"empty_max_m": empty_max,
		"frame_ms_mean": mean, "frame_ms_p95": frames[int(frames.size() * 0.95)] if frames.size() > 0 else 0.0,
		"render": "headless (no GPU): llvmpipe / NOT GPU-verified",
	}
	for s: String in by_source.keys():
		(r["by_source_per_km"] as Dictionary)[s] = float(by_source[s]) / maxf(0.001, ridden / 1000.0)
	await LJ.finish(self, j)
	return r


## The live planted fault: every source of road life switched off (traffic groups cleared, animals cleared, the
## U providers and Y's encounters removed). The bands must catch the result.
func _kill_life(v: LivingValley) -> void:
	var ad: AiDirector = v.ai_director
	if ad != null and ad.traffic != null:
		ad.traffic.groups.clear()
	if ad != null and ad.wildlife != null:
		ad.wildlife.animals.clear()
	var vl := ValleyLife.of(v)
	for n: String in ["roadlife", "wayside", "wild", "places", "rumours"]:
		if vl.provider(n) != null:
			vl.add_provider(n, RefCounted.new())


func _run() -> void:
	_parse_args()
	var km := float(_args.get("km", "20"))
	var presets: Array = PRESETS
	if _args.has("presets"):
		presets = String(_args["presets"]).split(",")
	print("== test_measured_ride: %.0f km per preset, presets %s" % [km, str(presets)])
	_judge_faults()
	var report := {"km": km, "bands": BANDS, "rides": []}
	for preset: String in presets:
		print("-- ride: %s" % preset)
		var r := await _ride(preset, km)
		if not bool(r.get("ok", false)):
			_ok(false, "RR-" + preset, "the journey started", String(r.get("error", "")))
			continue
		(report["rides"] as Array).append(r)
		print("   %.1f km, met %d (%.1f/km), kinds %d, evenness %.2f, longest empty %.0f m, frame mean %.1f ms p95 %.1f ms" % [
			float(r["km"]), int(r["met"]), float(r["met_per_km"]), int(r["kinds"]), float(r["evenness"]),
			float(r["empty_max_m"]), float(r["frame_ms_mean"]), float(r["frame_ms_p95"])])
		print("   per km by source: %s" % str(r["by_source_per_km"]))
		print("   by kind: %s" % str(r["by_kind"]))
		var bad := judge(r)
		_ok(bad.is_empty(), "RR-" + preset, "inside the bands", "; ".join(bad))
	print("-- live planted fault: the road with its life switched off, %.0f km" % LIVE_FAULT_KM)
	var dead := await _ride(String(presets[0]), LIVE_FAULT_KM, true)
	_ok(bool(dead.get("ok", false)) and not judge(dead).is_empty(), "RF1", "planted fault: a dead road fails the bands",
		"; ".join(judge(dead)) if bool(dead.get("ok", false)) else String(dead.get("error", "")))
	report["dead_road"] = dead
	if _args.has("out"):
		var f := FileAccess.open(String(_args["out"]), FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(report, "  "))
	print("== test_measured_ride: %d passed, %d failed" % [_pass, _fail])
	quit(0 if _fail == 0 else 1)
