class_name RegionFaunaView
extends Node3D
## Draws the region's fauna (RegionFauna, docs/cloud/l/FAUNA.md) near every viewer: a bounded pool of the nearest
## groups that show at this hour and weather, at most `classes.<class>.max` animals, birds and motes. Region on only
## (AiDirector makes it when the world has a region with a look).
##
## Cells are planned on a worker thread as viewers come near (never waited on) and let go beyond the farthest drop
## distance of every viewer, so nothing grows with the world. Drawing: one CreatureCrowd (MultiMesh, the clips posed
## in the vertex shader) per creature model, and one MultiMesh for every mote. Ground animals graze and bolt from the
## nearest viewer that comes inside their flee distance (scaled by that viewer's gait, as WildlifeHerds does), to a
## spot where every member may stand; birds circle or cross on paths that are pure functions of time; motes drift.

const MOTE_SHADER := """
shader_type spatial;
render_mode cull_disabled, shadows_disabled;
uniform float glow_gain = 4.0;
void fragment() {
	ALBEDO = COLOR.rgb;
	EMISSION = COLOR.rgb * COLOR.a * glow_gain;
	ROUGHNESS = 1.0;
}
"""
const HUSHED := ["lie", "rest", "sit", "stand", "perch"]      # cloud WE: with foul weather coming the herds leave off grazing, the cattle lie down
const IDLE_A := ["graze", "root", "peck", "sniff", "stand", "perch", "sit"]
const IDLE_B := ["stand", "perch", "sit", "alert"]
const ALERT := ["alert", "stand", "perch", "sit"]
const MOVE := ["run", "gallop", "walk"]
const STILL_M := 2.0            # nobody has moved further than this: the grid of cells is not walked again
const LIST_S := 0.25            # and the list of groups near a viewer is this old at most
const LIST_MARGIN_M := 16.0     # it reaches this much further than a class is ever drawn: more than a viewer (STILL_M) and a bolting group can make good meanwhile

var fauna: RegionFauna = null
var visuals := true
var threaded := true
var ground_fn := Callable()            # (x, z) -> ground height
var hour_fn := Callable()              # () -> hour 0..24
var weather_fn := Callable()           # () -> {state: String, wind: Vector2}
var now_t := 0.0                       # seconds this view has run (birds' and motes' paths are pure in it)
var phase := "day"
var weather := "clear"
var wind := Vector2(0.0, 1.0)
var drawn: Array = []                  # [{id, cls, kind, n, d}] drawn this frame (tests, telemetry)
var counts := {"ground": 0, "flock": 0, "motes": 0, "cells": 0, "planned": 0}
var plan_ms_max := 0.0                 # the slowest worker batch (ms)
var tick_ms_max := 0.0                 # the slowest main-thread tick (ms)
var tick_parts := {}                   # the slowest tick's parts (ms): stream, pick, behave, draw

var _cells := {}                       # cell key -> Array of groups (planned)
var _herds := {}                       # ground group id -> state
var _plays := {}                       # group id -> Array[CreatureCrowd.Play]
var _ys := {}                          # group id -> [PackedFloat32Array of member ground, age]
var _crowds := {}                      # creature -> CreatureCrowd
var _crowd_shadow := {}                # creature -> casts a shadow
var _motes: MultiMeshInstance3D = null
var _mote_buf := PackedFloat32Array()
var _task := -1
var _batch: Array = []
var _batch_out := {}
var _batch_ms := 0.0
var _warm := -1
var _models_ready := false
var _weather_wait := 0.0
var _scent: Array[float] = []           # per viewer: how well a beast finds him in this weather (cloud WE)
## Cloud WE, a sign to read: with rain or worse on its way (weather_fn "foul_ahead") the flocks come down and fly low.
const LOW_M := 7.0
var _fly_low := false
var _foul := false                      # it is upon them: they lie, or stand their heads down
var _here := {}                         # ground group id -> [the weather it was asked in, whether it was out in that]
var _pts: Array[Vector3] = []           # the viewers of this tick
var _low := 0.0
var _scan_at: Array[Vector3] = []      # where the viewers stood when the grid was last walked; empty = walk it
var _near: Array = []                  # the groups within reach of a viewer, with LIST_MARGIN_M to spare (_near_groups)
var _near_at: Array[Vector3] = []      # where the viewers stood then; empty = make it anew
var _near_age := 0.0
var _near_when := ""                    # and the phase of the day and the weather of that moment
var _pool := {}
var _creature_dir := ""


func setup(p_fauna: RegionFauna, opts: Dictionary = {}) -> void:
	name = "RegionFauna"
	fauna = p_fauna
	visuals = bool(opts.get("visuals", true))
	threaded = bool(opts.get("threaded", true))
	ground_fn = opts.get("ground_fn", Callable()) as Callable
	hour_fn = opts.get("hour_fn", Callable()) as Callable
	weather_fn = opts.get("weather_fn", Callable()) as Callable
	_pool = fauna.rules.get("pool", {}) as Dictionary
	if not visuals:
		return
	# The extra species (gull, vulture ...) are data in the lands folder: a creature folder searched before the game's.
	var cdir := String(fauna.rules.get("creature_dir", ""))
	if cdir != "":
		_creature_dir = DataRoot.path(cdir)
		CreatureSpec.add_dir(_creature_dir)
	var want := {}
	for k: String in fauna.kinds:
		var kd: Dictionary = fauna.kinds[k]
		var cr := String(kd.get("creature", ""))
		if cr != "":
			want[cr] = true
			_crowd_shadow[cr] = bool(_crowd_shadow.get(cr, false)) or bool(kd.get("shadow", false))
			for w: Array in kd.get("with", []):
				want[String(w[0])] = true
				_crowd_shadow[String(w[0])] = _crowd_shadow[cr]
	var list: Array = []
	var ks: Array = want.keys()
	ks.sort()
	for cr2: String in ks:
		if CreatureLibrary.has(cr2):
			list.append([cr2, []])
	# Built or loaded on a worker ahead of need, high priority: the pager's page work must not hold the herds back.
	_warm = WorkerThreadPool.add_task(func() -> void:
		for e: Array in list:
			var m := CreatureLibrary.get_model(String(e[0]), e[1])
			if is_instance_valid(m):
				m.crowd_mesh(), true, "region fauna creatures")      # its mesh, coats and clip texture too
	_motes = MultiMeshInstance3D.new()
	_motes.name = "Motes"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = MOTE_SHADER
	mat.shader = sh
	box.material = mat
	mm.mesh = box
	mm.instance_count = int((fauna.classes.get("motes", {}) as Dictionary).get("max", 320))
	mm.visible_instance_count = 0
	_motes.multimesh = mm
	_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motes.visible = false
	add_child(_motes)


func teardown() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
	if _warm != -1:
		WorkerThreadPool.wait_for_task_completion(_warm)
		_warm = -1
	if _creature_dir != "":
		CreatureSpec.remove_dir(_creature_dir)
		_creature_dir = ""
	_cells.clear()
	_herds.clear()
	_plays.clear()
	_crowds.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	_motes = null


func _exit_tree() -> void:
	teardown()


# ------------------------------------------------------------------ per frame

## `viewers`: one entry per player slot, a Vector3 or {pos: Vector3, gait: String}.
func tick(dt: float, viewers: Array) -> void:
	if fauna == null:
		return
	var t0 := Time.get_ticks_usec()
	now_t += dt
	var pts: Array[Vector3] = []
	var gaits: Array[String] = []
	_scent.clear()
	for v: Variant in viewers:
		if v is Vector3:
			pts.append(v as Vector3)
			gaits.append("run")
			_scent.append(1.0)
		elif v is Dictionary:
			pts.append((v as Dictionary)["pos"] as Vector3)
			gaits.append(String((v as Dictionary).get("gait", "run")))
			_scent.append(float((v as Dictionary).get("scent", 1.0)))
	_pts = pts
	if hour_fn.is_valid():
		phase = fauna.phase_at(float(hour_fn.call()))
	_weather_wait -= dt
	if _weather_wait <= 0.0 and weather_fn.is_valid():
		_weather_wait = 1.0
		var w: Variant = weather_fn.call()
		if w is Dictionary:
			weather = String((w as Dictionary).get("state", weather))
			wind = (w as Dictionary).get("wind", wind) as Vector2
			_foul = fauna.weather_share("ground", weather) < 0.6
			_fly_low = bool((w as Dictionary).get("foul_ahead", false))
	_low = move_toward(_low, 1.0 if _fly_low else 0.0, dt / 20.0)
	_stream(pts)
	var t1 := Time.get_ticks_usec()
	var picked := _pick(pts, dt)
	var t2 := Time.get_ticks_usec()
	drawn = []
	for e: Array in picked:
		var g: Dictionary = e[1]
		drawn.append({"id": int(g["id"]), "cls": String(g["cls"]), "kind": String(g["kind"]), "n": (g["m"] as Array).size(), "d": float(e[0])})
	_behave(picked, pts, gaits, dt)
	var t3 := Time.get_ticks_usec()
	if visuals:
		if not _models_ready and _warm != -1 and WorkerThreadPool.is_task_completed(_warm):
			WorkerThreadPool.wait_for_task_completion(_warm)
			_warm = -1
			_models_ready = true
		_draw(picked, dt)
	var t4 := Time.get_ticks_usec()
	var ms := float(t4 - t0) / 1000.0
	if ms > tick_ms_max:
		tick_ms_max = ms
		tick_parts = {"stream": (t1 - t0) / 1000.0, "pick": (t2 - t1) / 1000.0, "behave": (t3 - t2) / 1000.0, "draw": (t4 - t3) / 1000.0, "crowds_built": _built_this_tick}


## Plans the cells within reach of a viewer (on a worker, a batch at a time) and lets go of those beyond every
## viewer's reach.
func _stream(pts: Array[Vector3]) -> void:
	if _task != -1 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		for k: int in _batch_out:
			_cells[k] = _batch_out[k]
		counts["planned"] = int(counts["planned"]) + _batch_out.size()
		plan_ms_max = maxf(plan_ms_max, _batch_ms)
		_batch_out = {}
		_near_at.clear()
	if _still(pts, _scan_at):
		return
	_scan_at.clear()
	var reach := 0.0
	for cls: String in fauna.classes:
		reach = maxf(reach, float((fauna.classes[cls] as Dictionary).get("drop_m", 150.0)))
	var cm := fauna.cell_m
	var keep_r := reach + cm
	for k: int in _cells.keys():
		var c := Vector2i((k >> 13) - 4096, (k & 0x1fff) - 4096)
		var cc := fauna.cell_centre(c)
		var near := false
		for p in pts:
			if Vector2(p.x, p.z).distance_to(cc) <= keep_r:
				near = true
				break
		if not near:
			for g: Dictionary in (_cells[k] as Array):
				_herds.erase(int(g["id"]))
				_plays.erase(int(g["id"]))
				_ys.erase(int(g["id"]))
				_here.erase(int(g["id"]))
			_cells.erase(k)
			_near_at.clear()
	counts["cells"] = _cells.size()
	if _task != -1:
		return
	var want: Array = []
	var r := int(ceil(reach / cm))
	for p in pts:
		var q := fauna.cell_at(p.x, p.z)
		for cz in range(q.y - r, q.y + r + 1):
			for cx in range(q.x - r, q.x + r + 1):
				var c := Vector2i(cx, cz)
				var k := RegionFauna.cell_key(c)
				if _cells.has(k):
					continue
				var d := Vector2(p.x, p.z).distance_to(fauna.cell_centre(c))
				if d <= reach + cm * 0.71:
					want.append([d, k, c])
	if want.is_empty():
		_scan_at = pts.duplicate()              # all there: the next walk when somebody has moved
		return
	want.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and int(a[1]) < int(b[1])))
	_batch = []
	var seen := {}
	for w: Array in want:
		if seen.has(int(w[1])):
			continue
		seen[int(w[1])] = true
		_batch.append(w[2])
		if _batch.size() >= int(_pool.get("cells_per_tick", 6)):
			break
	if threaded:
		_task = WorkerThreadPool.add_task(_plan_batch, true, "region fauna cells")      # high: never queued behind page builds
	else:
		_plan_batch()
		_near_at.clear()
		for k2: int in _batch_out:
			_cells[k2] = _batch_out[k2]
		counts["planned"] = int(counts["planned"]) + _batch_out.size()
		plan_ms_max = maxf(plan_ms_max, _batch_ms)
		_batch_out = {}


func _plan_batch() -> void:
	var t0 := Time.get_ticks_usec()
	var out := {}
	for c: Vector2i in _batch:
		out[RegionFauna.cell_key(c)] = fauna.cell_plan(c)
	_batch_out = out
	_batch_ms = float(Time.get_ticks_usec() - t0) / 1000.0


## True when as many viewers as at `was` stand where they stood then, STILL_M more or less.
static func _still(pts: Array[Vector3], was: Array[Vector3]) -> bool:
	if was.is_empty() or pts.size() != was.size():
		return false
	for i in pts.size():
		if Vector2(pts[i].x - was[i].x, pts[i].z - was[i].z).length_squared() > STILL_M * STILL_M:
			return false
	return true


## The groups near enough to a viewer to be drawn before this list is made again. Whether one IS drawn is asked each frame (_choose).
func _near_groups(pts: Array[Vector3], dt: float) -> Array:
	_near_age += dt
	var when := phase + "/" + weather
	if _near_age < LIST_S and when == _near_when and _still(pts, _near_at):
		return _near
	_near_when = when
	_near_age = 0.0
	_near_at = pts.duplicate()
	_near = []
	for k: int in _cells:
		for g: Dictionary in (_cells[k] as Array):
			if not _shows(g):
				continue
			var cd: Dictionary = fauna.classes.get(String(g["cls"]), {}) as Dictionary
			var far := maxf(float(cd.get("draw_m", 120.0)), float(cd.get("drop_m", 140.0))) + LIST_MARGIN_M
			var c: Vector2 = g["c"]
			var hs: Variant = _herds.get(int(g["id"]))
			if hs is Dictionary:
				c += (hs as Dictionary)["off"] as Vector2
			for p in pts:
				if Vector2(p.x, p.z).distance_to(c) <= far:
					_near.append(g)
					break
	return _near


func _pick(pts: Array[Vector3], dt: float) -> Array:
	var out := _choose(_near_groups(pts, dt), pts)
	var seen := {}
	for e: Array in out:
		seen[int((e[1] as Dictionary)["id"])] = true
	for id: int in _plays.keys():
		if not seen.has(id):
			_plays.erase(id)
	return out


## Whether group `g` is out in this weather. Cloud WE: beasts on the ground do not come or go before his eyes when it turns: those he sees lie
## down where they are and stay, and those it keeps away come again when he has been out of their reach.
func _shows(g: Dictionary) -> bool:
	if String(g["cls"]) != "ground":
		return fauna.group_shows(g, phase, weather)
	var id := int(g["id"])
	if not (g["phases"] as Array).has(phase):
		_here.erase(id)
		return false
	if not _here.has(id) or String(_here[id][0]) != weather and not _in_reach(g):
		_here[id] = [weather, fauna.group_shows(g, phase, weather)]
	return bool(_here[id][1])


## Whether a viewer is so near that he would see it come or go.
func _in_reach(g: Dictionary) -> bool:
	var c: Vector2 = g["c"]
	var hs: Variant = _herds.get(int(g["id"]))
	if hs is Dictionary:
		c += (hs as Dictionary)["off"] as Vector2
	var far := float((fauna.classes.get("ground", {}) as Dictionary).get("drop_m", 140.0))
	return _pts.any(func(p: Vector3) -> bool: return Vector2(p.x, p.z).distance_to(c) <= far)


## Of `groups` those to draw: those that show now, nearest a viewer first, within their class's reach and caps.
func _choose(groups: Array, pts: Array[Vector3]) -> Array:
	var cands: Array = []
	for g: Dictionary in groups:
		if not _shows(g):
			continue
		var cls := String(g["cls"])
		var cd: Dictionary = fauna.classes.get(cls, {}) as Dictionary
		var c: Vector2 = g["c"]
		var hs: Variant = _herds.get(int(g["id"]))
		if hs is Dictionary:
			c += (hs as Dictionary)["off"] as Vector2
		var d := INF
		for p in pts:
			d = minf(d, Vector2(p.x, p.z).distance_to(c))
		var held := _plays.has(int(g["id"]))
		if d <= float(cd.get("draw_m", 120.0)) or (held and d <= float(cd.get("drop_m", 140.0))):
			cands.append([d, g])
	cands.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and int((a[1] as Dictionary)["id"]) < int((b[1] as Dictionary)["id"])))
	var left := {}
	for cls: String in fauna.classes:
		left[cls] = int((fauna.classes[cls] as Dictionary).get("max", 32))
	var out: Array = []
	for e: Array in cands:
		var g: Dictionary = e[1]
		var cls := String(g["cls"])
		var n := (g["m"] as Array).size()
		if n > int(left.get(cls, 0)):
			continue
		left[cls] = int(left[cls]) - n
		out.append(e)
	counts["ground"] = int((fauna.classes.get("ground", {}) as Dictionary).get("max", 0)) - int(left.get("ground", 0))
	counts["flock"] = int((fauna.classes.get("flock", {}) as Dictionary).get("max", 0)) - int(left.get("flock", 0))
	counts["motes"] = int((fauna.classes.get("motes", {}) as Dictionary).get("max", 0)) - int(left.get("motes", 0))
	return out


# ------------------------------------------------------------------ ground animals: graze, look up, bolt

func _behave(picked: Array, pts: Array[Vector3], gaits: Array[String], dt: float) -> void:
	var gf: Dictionary = fauna.rules.get("gait_flee", {}) as Dictionary
	for e: Array in picked:
		var g: Dictionary = e[1]
		if String(g["cls"]) != "ground":
			continue
		var id := int(g["id"])
		var kd: Dictionary = fauna.kinds[String(g["kind"])]
		if not _herds.has(id):
			_herds[id] = {"off": Vector2.ZERO, "from": Vector2.ZERO, "to": Vector2.ZERO, "moving": false, "t": 0.0, "n": 0, "wary": false, "look": Vector2.ZERO}
		var hs: Dictionary = _herds[id]
		var c: Vector2 = (g["c"] as Vector2) + (hs["off"] as Vector2)
		var near := INF
		var radius := 0.0
		var near_p := Vector2.ZERO
		for i in pts.size():
			var q := Vector2(pts[i].x, pts[i].z)
			var d := q.distance_to(c)
			var r := float(kd.get("flee_m", 16.0)) * float(gf.get(gaits[i], 1.0)) * _scent[i]
			if d - r < near - radius:
				near = d
				radius = r
				near_p = q
		hs["wary"] = near <= radius * 1.6
		hs["look"] = near_p
		if bool(hs["moving"]):
			var from: Vector2 = hs["from"]
			var to: Vector2 = hs["to"]
			var span := maxf(from.distance_to(to), 0.01)
			hs["t"] = float(hs["t"]) + dt * float(kd.get("speed", 7.0)) / span
			if float(hs["t"]) >= 1.0:
				hs["t"] = 1.0
				hs["moving"] = false
				hs["off"] = to
			else:
				hs["off"] = from.lerp(to, float(hs["t"]))
		elif near <= radius:
			_bolt(g, hs, kd, near_p)


## Sends a group off away from `from`: a seeded distance and swerve, turned along the edge until every member may
## stand at the far end; a group that finds no such spot stays where it is, watching.
func _bolt(g: Dictionary, hs: Dictionary, kd: Dictionary, from: Vector2) -> void:
	var id := int(g["id"])
	hs["n"] = int(hs["n"]) + 1
	var n := int(hs["n"])
	var c: Vector2 = (g["c"] as Vector2) + (hs["off"] as Vector2)
	var dr: Array = kd.get("flee_run_m", [20.0, 32.0]) as Array
	var dist := RealmRng.draw_float_range(fauna.seed_val, id, RealmRng.STREAM_MON_HUNT, n, 0, float(dr[0]), float(dr[1]))
	var away := c - from
	away = away.normalized() if away.length() > 0.05 else Vector2(1.0, 0.0)
	away = away.rotated(RealmRng.draw_float_range(fauna.seed_val, id, RealmRng.STREAM_MON_HUNT, n, 1, -0.35, 0.35))
	for tries in 7:
		var off: Vector2 = (hs["off"] as Vector2) + away * dist
		var ok := true
		for m: Dictionary in g["m"]:
			if not fauna.place_ok((m["p"] as Vector2) + off):
				ok = false
				break
		if ok:
			hs["from"] = hs["off"]
			hs["to"] = off
			hs["t"] = 0.0
			hs["moving"] = true
			return
		away = away.rotated(0.6 if (tries & 1) == 0 else -1.2 * float(tries))


# ------------------------------------------------------------------ drawing

func _ground_at(x: float, z: float) -> float:
	return float(ground_fn.call(x, z)) if ground_fn.is_valid() else 0.0


func _crowd(creature: String) -> CreatureCrowd:
	if _crowds.has(creature):
		return _crowds[creature] as CreatureCrowd
	if not _models_ready or not CreatureLibrary.has(creature):
		return null
	if _built_this_tick >= int(_pool.get("crowd_builds_per_tick", 1)):
		return null
	_built_this_tick += 1
	var cap := 0
	for cls: String in fauna.classes:
		cap = maxi(cap, int((fauna.classes[cls] as Dictionary).get("max", 32)))
	var c := CreatureCrowd.make("Fauna_" + creature, creature, [], mini(cap, 64), bool(_crowd_shadow.get(creature, false)))
	add_child(c)
	c.set_meta(&"creature", creature)
	_crowds[creature] = c
	return c


var _built_this_tick := 0


static func _first_clip(c: CreatureCrowd, names: Array) -> String:
	for n: Variant in names:
		if c.has_clip(String(n)):
			return String(n)
	return ""


## The ground's beasts as they stand this frame, for whoever listens (CreatureVoices): [id, creature, place, runs].
var heard: Array = []
const HEARD_M := 90.0
const LEAN_M := 45.0            # within this a beast stands along the slope it is on, hind feet and fore feet on the ground


func _draw(picked: Array, dt: float) -> void:
	heard.clear()
	_built_this_tick = 0
	for c: CreatureCrowd in _crowds.values():
		c.begin()
	var refresh := float(_pool.get("ground_y_refresh_s", 0.75))
	var mote_n := 0
	var mote_cap := _motes.multimesh.instance_count if _motes != null else 0
	if _mote_buf.size() != mote_cap * 16:
		_mote_buf.resize(mote_cap * 16)
	var box := AABB()
	for e: Array in picked:
		var g: Dictionary = e[1]
		var id := int(g["id"])
		var kd: Dictionary = fauna.kinds[String(g["kind"])]
		var cls := String(g["cls"])
		var mem: Array = g["m"]
		if cls == "motes" and GroundCarpet.on() and String(g["kind"]) in ["butterflies", "moths", "fireflies", "dragonflies"]:
			continue                                # these have wings now: the carpet's small life (nature_flier.gdshader)
		if cls == "motes":
			mote_n = _draw_motes(g, kd, mote_n, mote_cap, refresh, dt)
			continue
		var cr := _crowd(String(kd.get("creature", "")))
		if cr == null:
			continue
		if not _plays.has(id):
			var arr: Array = []
			for m: Dictionary in mem:
				var pl := CreatureCrowd.Play.new()
				pl.phase = float(m["ph"])
				arr.append(pl)
			_plays[id] = arr
		var plays: Array = _plays[id]
		var coat := maxi(0, cr.model.coats.find(String(kd.get("coat", ""))))
		var tint := Color(String(kd.get("tint", "#ffffff")))
		if cls == "ground":
			_draw_herd(g, kd, _of_herd(kd, cr, mem), plays, coat, tint, refresh, dt, float(e[0]))
		else:
			_draw_flock(g, kd, cr, plays, coat, tint, dt)
	for c2: CreatureCrowd in _crowds.values():
		c2.finish()
	if _motes != null:
		var mm := _motes.multimesh
		if mote_n > 0:
			mm.visible_instance_count = 0
			mm.buffer = _mote_buf
			mm.visible_instance_count = mote_n
			for i in mote_n:
				var o := Vector3(_mote_buf[i * 16 + 3], _mote_buf[i * 16 + 7], _mote_buf[i * 16 + 11])
				box = AABB(o, Vector3.ZERO) if i == 0 else box.expand(o)
			_motes.custom_aabb = box.grow(1.0)
		else:
			mm.visible_instance_count = 0
		_motes.visible = mote_n > 0


func _member_ys(g: Dictionary, refresh: float, dt: float, at: Array) -> PackedFloat32Array:
	var id := int(g["id"])
	var rec: Array = _ys.get(id, [])
	if rec.is_empty() or float(rec[1]) <= 0.0:
		var ys := PackedFloat32Array()
		for p: Vector2 in at:
			ys.append(_ground_at(p.x, p.y))
		rec = [ys, refresh]
		_ys[id] = rec
	else:
		rec[1] = float(rec[1]) - dt
	return rec[0] as PackedFloat32Array


## Which body each of a herd has: the kind's own, and by share those that run with it (`with`: [[creature, share]], cows and calves).
## The first is always of the kind's own.
func _of_herd(kd: Dictionary, own: CreatureCrowd, mem: Array) -> Array[CreatureCrowd]:
	var out: Array[CreatureCrowd] = []
	var others: Array = kd.get("with", [])
	for i in mem.size():
		var c := own
		if i > 0 and not others.is_empty():
			var at := fposmod(float((mem[i] as Dictionary)["ph"]) * 7.31, 1.0)
			for w: Array in others:
				at -= float(w[1])
				if at < 0.0:
					var o := _crowd(String(w[0]))
					c = o if o != null else own
					break
		out.append(c)
	return out


func _draw_herd(g: Dictionary, kd: Dictionary, crowds: Array[CreatureCrowd], plays: Array, coat: int, tint: Color, refresh: float, dt: float, far: float) -> void:
	var hs: Dictionary = _herds.get(int(g["id"]), {})
	var off: Vector2 = hs.get("off", Vector2.ZERO)
	var moving := bool(hs.get("moving", false))
	var wary := bool(hs.get("wary", false))
	var look: Vector2 = hs.get("look", Vector2.ZERO)
	var bird := bool(kd.get("bird", false))
	var at: Array = []
	for m: Dictionary in g["m"]:
		at.append((m["p"] as Vector2) + off)
	if moving:
		_ys.erase(int(g["id"]))
	var ys := _member_ys(g, refresh, dt, at)
	var leans: Array = hs.get("lean", [])
	var fresh := leans.size() != at.size() or moving or float((_ys[int(g["id"])] as Array)[1]) >= refresh
	if far > LEAN_M or bird or hs.is_empty():
		leans = []
		hs.erase("lean")
	elif leans.size() != at.size():
		leans = at.map(func(_p: Vector2) -> Vector2: return Vector2.INF)
		hs["lean"] = leans
	var dir := ((hs.get("to", Vector2.ZERO) as Vector2) - (hs.get("from", Vector2.ZERO) as Vector2)).normalized()
	var mem: Array = g["m"]
	for i in mem.size():
		var m: Dictionary = mem[i]
		var p: Vector2 = at[i]
		var play: CreatureCrowd.Play = plays[i]
		var cr := crowds[i]
		var clip := ""
		var yaw := float(m["yaw"])
		var lift := 0.0
		if moving:
			clip = "fly" if bird and cr.has_clip("fly") else _first_clip(cr, MOVE)
			yaw = atan2(dir.x, dir.y)
			if bird:
				lift = sin(clampf(float(hs["t"]), 0.0, 1.0) * PI) * 5.0
		elif wary:
			clip = _first_clip(cr, ALERT)
			yaw = atan2(look.x - p.x, look.y - p.y)
		else:
			clip = _first_clip(cr, HUSHED if _fly_low or _foul else IDLE_A if fposmod(now_t * 0.06 + float(m["ph"]), 1.0) < 0.65 else IDLE_B)
		cr.advance(play, clip, dt, float(kd.get("speed", 7.0)) * dt if moving else 0.0, 0.25)
		var s := float(m["s"])
		var y := ys[i] + lift
		var stand := Basis(Vector3.UP, yaw)
		if not leans.is_empty():
			var l: Vector2 = leans[i]
			if fresh or l == Vector2.INF or wary:
				var to := lean(_ground_at, p, yaw, CreatureGround.feet(String(cr.get_meta(&"creature"))) * s)
				l = to if l == Vector2.INF or not moving else l.lerp(to, minf(1.0, dt * 9.0))
				leans[i] = l
			y = l.x
			stand = stand * Basis(Vector3.RIGHT, l.y)
		if far <= HEARD_M:
			heard.append([int(g["id"]) * 32 + i, String(kd.get("voice", cr.get_meta(&"creature"))), Vector3(p.x, y, p.y), moving])
		cr.add(Transform3D(stand.scaled(Vector3(s, s, s)), Vector3(p.x, y, p.y)), play, coat, tint)


## How a beast stands on the ground under its fore and hind feet: (height of its middle, pitch). `reach`: CreatureGround.feet.
static func lean(ground: Callable, p: Vector2, yaw: float, reach: Vector3) -> Vector2:
	var fwd := Vector2(sin(yaw), cos(yaw))
	var fore := p + fwd * reach.y * 0.85
	var hind := p - fwd * reach.z * 0.85
	var a := float(ground.call(fore.x, fore.y))
	var b := float(ground.call(hind.x, hind.y))
	var span := maxf(0.1, (reach.y + reach.z) * 0.85)
	var pitch := clampf(-atan2(a - b, span), -0.45, 0.45)
	return Vector2(lerpf(b, a, reach.z / maxf(0.1, reach.y + reach.z)), pitch)


func _draw_flock(g: Dictionary, kd: Dictionary, cr: CreatureCrowd, plays: Array, coat: int, tint: Color, dt: float) -> void:
	var c: Vector2 = g["c"]
	var clip := String(kd.get("clip", "fly"))
	if not cr.has_clip(clip):
		clip = "fly"
	var cross := String(kd.get("path", "circle")) == "cross"
	var reach := float((fauna.classes.get("flock", {}) as Dictionary).get("draw_m", 200.0)) * 2.0
	var d := Vector2(cos(float(g["dir"])), sin(float(g["dir"])))
	var side := Vector2(-d.y, d.x)
	var mem: Array = g["m"]
	var sky: PackedFloat32Array = g["floor"]
	for i in mem.size():
		var m: Dictionary = mem[i]
		var p := Vector2.ZERO
		var v := Vector2.ZERO
		var sp := float(m["sp"])
		if cross:
			var along := fposmod(now_t * sp + float(m["ph"]) * 0.04 * reach, reach) - reach * 0.5
			p = c + d * along + side * float(m["lat"]) * float(m["r"])
			v = d
		else:
			var r := float(m["r"])
			var sgn := 1.0 if (int(g["id"]) & 1) == 0 else -1.0
			var ang := float(m["ph"]) * TAU + sgn * now_t * sp / r
			p = c + Vector2(cos(ang), sin(ang)) * r
			v = Vector2(-sin(ang), cos(ang)) * sgn
		var gy := sky[0]
		if cross:
			gy = sky[clampi(int(((p - c).dot(d) + reach * 0.5) / RegionFauna.FLOOR_STEP_M + 0.5), 0, sky.size() - 1)]
		var y := gy + lerpf(float(m["alt"]), minf(float(m["alt"]), LOW_M + 2.0 * float(m["ph"])), _low) + sin(now_t * 0.5 + float(m["ph"]) * TAU) * 1.2
		var play: CreatureCrowd.Play = plays[i]
		cr.advance(play, clip, dt, 0.0, 0.3)
		var s := float(m["s"])
		var bank := -0.35 * (0.0 if cross else (1.0 if (int(g["id"]) & 1) == 0 else -1.0))
		var b := Basis(Vector3.UP, atan2(v.x, v.y)) * Basis(Vector3.BACK, bank)
		cr.add(Transform3D(b.scaled(Vector3(s, s, s)), Vector3(p.x, y, p.y)), play, coat, tint)


func _draw_motes(g: Dictionary, kd: Dictionary, n: int, cap: int, refresh: float, dt: float) -> int:
	var c: Vector2 = g["c"]
	var ys := _member_ys(g, refresh * 2.0, dt, [c])
	var gy := ys[0]
	var cols: Array = kd.get("colours", [kd.get("colour", "#ffffff")]) as Array
	var size := float(kd.get("size_m", 0.05))
	var drift := float(kd.get("drift_mps", 0.5))
	var glow := clampf(float(kd.get("glow", 0.0)) / 4.0, 0.0, 1.0)
	var blink := float(kd.get("blink", 0.0))
	var stretch := float(kd.get("stretch", 1.0))
	var streak := bool(kd.get("streak", false))
	var flutter := bool(kd.get("flutter", false))
	var fall := float(kd.get("fall_mps", 0.0))
	var spread := float(kd.get("spread_m", 6.0))
	var al: Array = kd.get("alt_m", [0.5, 2.0]) as Array
	var wd := wind.normalized() if wind.length() > 0.01 else Vector2(cos(float(g["dir"])), sin(float(g["dir"])))
	var wside := Vector2(-wd.y, wd.x)
	for m: Dictionary in g["m"]:
		if n >= cap:
			break
		var ph := float(m["ph"])
		var o: Vector2 = m["o"]
		var p := c + o
		var y := gy + float(m["alt"])
		var basis := Basis.IDENTITY
		if streak:
			var span := spread * 2.0
			var along := fposmod(now_t * drift * float(m["s"]) + ph * span, span) - spread
			p = c + wside * o.x + wd * along
			basis = Basis(Vector3.UP, atan2(wd.x, wd.y))
		else:
			var amp := drift * 1.6
			p += Vector2(sin(now_t * 0.61 + ph * 17.0) + 0.5 * sin(now_t * 1.37 + ph * 5.0), cos(now_t * 0.53 + ph * 11.0) + 0.5 * cos(now_t * 1.21 + ph * 3.0)) * amp
			y += sin(now_t * 0.9 + ph * 23.0) * 0.3
			if flutter:
				y += sin(now_t * 11.0 + ph * 40.0) * 0.07
			if fall > 0.0:
				var rg := maxf(float(al[1]) - float(al[0]), 0.1)
				y = gy + float(al[1]) - fposmod(now_t * fall * float(m["s"]) + ph * rg, rg)
				p += wd * fposmod(now_t * fall * float(m["s"]) + ph * rg, rg) * 1.5
			if stretch > 1.0:
				basis = Basis(Vector3.UP, now_t * 0.7 + ph * TAU)
		var sz := size * float(m["s"])
		basis = basis.scaled_local(Vector3(sz, sz, sz * stretch)) if stretch > 1.0 else basis.scaled_local(Vector3(sz, sz, sz))
		var col := Color(String(cols[clampi(int(m["col"]), 0, cols.size() - 1)]))
		var a := glow
		if blink > 0.0:
			a = glow * (0.08 + 0.92 * pow(maxf(0.0, sin(now_t * 1.7 + ph * TAU * 3.0)), 6.0))
			col = col * (0.35 + 0.65 * a / maxf(glow, 0.001))
		var k := n * 16
		_mote_buf[k + 0] = basis.x.x
		_mote_buf[k + 1] = basis.y.x
		_mote_buf[k + 2] = basis.z.x
		_mote_buf[k + 3] = p.x
		_mote_buf[k + 4] = basis.x.y
		_mote_buf[k + 5] = basis.y.y
		_mote_buf[k + 6] = basis.z.y
		_mote_buf[k + 7] = y
		_mote_buf[k + 8] = basis.x.z
		_mote_buf[k + 9] = basis.y.z
		_mote_buf[k + 10] = basis.z.z
		_mote_buf[k + 11] = p.y
		_mote_buf[k + 12] = col.r
		_mote_buf[k + 13] = col.g
		_mote_buf[k + 14] = col.b
		_mote_buf[k + 15] = a
		n += 1
	return n


## Draw calls this view adds this frame (shadow passes aside): one per creature crowd on screen, one for the motes.
func drawn_mesh_count() -> int:
	var n := 0
	for c: CreatureCrowd in _crowds.values():
		if c.visible:
			n += 1
	if _motes != null and _motes.visible:
		n += 1
	return n


## Every fauna node this view holds (tests: none with the region off).
func node_count() -> int:
	return get_child_count()
