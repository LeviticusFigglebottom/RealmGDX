extends SceneTree
## A step where the weather lies on the ground: the hero's, others' and a hoof's (people_voice.gd, horse_voice.gd, ValleyMounts.under_weather).
##   MD1  in mud every weight, a run and a landing ask for a mud step whose file exists; so do others near him
##   MD2  mud lets go again: a pull follows each step that was heard, by weight, and none on dry, damp, snowy or thawing ground
##   MD3  dry, damp, mud, snow and slush are five different things to hear, for a foot and for a hoof
##   MD4  a hoof: the heavy step in mud and its pull (one a stride at speed), snow and slush crushed, all files there
##   MD5  one rule says what the weather makes of bare ground, for foot and hoof; laid stone is never mud
## Each with a planted fault.
## godot --headless --path game --script res://audio/world/tests/test_mud_heard.gd

const CHECKS := 21                      # so many there are: one that an error swallowed is missed
const Voice := preload("res://audio/world/people_voice.gd")
const LIES: Array[StringName] = [&"", &"damp", &"mud", &"snow", &"slush"]


class Folk extends RefCounted:
	var eid := 1
	var pos := Vector3.ZERO
	var yaw := 0.0
	var speed_now := 1.4
	var anim: RigAnimator = null
	var phase: StringName = &"walk"
	var pose_kind: StringName = &""
	var t := 0.0
	var talk_look := NAN
	var held_r: StringName = &""
	var age := "adult"
	var act := {}
	var cycle_main := true


class Ground extends Node:                 # what HorseVoice asks of ValleyMounts
	var kind := &"mud"
	var hoof_lies := &"mud"
	var played: Array = []
	func ground_kind(_p: Vector3, _on_road: bool) -> StringName: return kind
	func ground_wet(_p: Vector3, _kind: StringName) -> bool: return true
	func play_mount(cue: StringName, _p: Vector3, _slot: int, db: float, _reach: float, pitch := 1.0) -> void: played.append([String(cue), db, pitch])


var _pass := 0
var _fail := 0
var bank: SoundBank
var bridge: WorldAudioBridge
var ws: WorldSound
var pv: Voice


func _initialize() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String, got: Variant = "") -> void:
	print("  [%s] %s %s%s" % ["PASS" if cond else "FAIL", id, what, "" if str(got) == "" else ": " + str(got)])
	_pass += int(cond)
	_fail += int(not cond)


func _run() -> void:
	bank = SoundBank.new()
	root.add_child(bank)
	bank.setup()
	bridge = WorldAudioBridge.new()
	bridge.auto_tick = false
	root.add_child(bridge)
	bridge.setup(bank, null, 0, 7)
	var host := Node3D.new()
	root.add_child(host)
	ws = WorldSound.mount(host, bank, bridge, 7, 0, [&"people"] as Array[StringName])
	ws.host = null
	ws.set_process(false)
	pv = ws.layer(&"people")
	pv.ears_off = true
	ws.facts.place = SoundFacts.OPEN
	pv.load_all()
	_on(VoxelPalette.Surface.SOIL, VoxelTerrainField.Mat.DIRT)
	_hero()
	_others()
	_told_apart()
	_hooves()
	_one_rule()
	ws.host = host
	host.free()
	for i in 4:
		await process_frame
	bridge.free()
	bank.free()
	await process_frame
	print("MUD HEARD: %d of %d" % [_pass, _pass + _fail])
	quit(1 if _fail > 0 or _pass < CHECKS else 0)


func _on(surface: int, mat: int) -> void:
	pv.ground_fn = func(_at: Vector3) -> Array: return [surface, mat, 0.0]


func _quiet() -> void:
	pv.tick(0.02, ws.facts)
	pv.said.clear()
	pv._live.clear()
	pv._gap.clear()
	pv._queue.clear()
	pv.now += 30.0


func _go(s: float) -> void:
	for i in roundi(s * 60.0):
		pv.tick(1.0 / 60.0, ws.facts)


func _file(cue: String) -> bool:
	return ResourceLoader.exists("res://audio/sfx/%s.ogg" % cue) or ResourceLoader.exists("res://audio/sfx/%s.mp3" % cue)


## One step of the hero's on this ground: what was heard, in order [base, cue, db, pitch, when].
func _step(lies: StringName, weight := "common", cue := &"step_mud", actor: RigActor = null) -> Array:
	_quiet()
	ws.facts.lies = lies
	pv.ears.load = {"weight": weight, "gear": ""}
	var t0 := pv.now
	pv.answer(cue, Vector3.ZERO, 0, 1.0, -4.0, {"actor": actor, "action": "step"})
	_go(0.5)
	return pv.said.map(func(r: Dictionary) -> Array: return [r["base"], r["cue"], r["db"], r["pitch"], float(r["t"]) - t0])


func _hero() -> void:
	var bad: Array = []
	var pulls := {}
	for w: String in ["light", "common", "heavy"]:
		var h := _step(&"mud", w)
		if h.size() != 2 or h[0][0] != "pe_step_mud_" + w or not _file(h[0][1]) or not _file(h[1][1]):
			bad.append([w, h])
			continue
		pulls[w] = h[1]
	_ok("MD1", bad.is_empty(), "light, common, heavy: each its own step in mud, with its file", bad)
	var a := RigActor.new()
	a.sprint = true
	var run := _step(&"mud", "common", &"step_mud", a)
	var land := _step(&"mud", "common", &"land_mud")
	a.free()
	_ok("MD1", run.size() == 2 and run[0][0] == "pe_run_mud" and _file(run[0][1]) and land.size() == 2 and land[0][0] == "pe_land_mud" and _file(land[0][1]), "a run and a landing too", [run, land])
	_ok("MD2", pulls.size() == 3 and pulls.values().all(func(p: Array) -> bool: return p[0] == "pe_pull_mud" and float(p[4]) > 0.08 and float(p[4]) < 0.2), "a moment after each step the mud lets go", pulls)
	_ok("MD2", pulls.size() == 3 and float(pulls["heavy"][2]) > float(pulls["common"][2]) and float(pulls["common"][2]) > float(pulls["light"][2]), "the heavier the louder")
	var others := {}
	for l: StringName in [&"", &"damp", &"snow", &"slush"]:
		others[l] = _step(l, "common", &"step_dirt").map(func(r: Array) -> String: return r[0])
	_ok("MD2", others.values().all(func(b: Array) -> bool: return not b.has("pe_pull_mud") and not b.any(func(x: String) -> bool: return x.contains("step_mud"))), "(planted) no pull and no mud step on any other ground", others)
	_quiet()                                    # a step that is refused leaves no pull behind: two calls in one frame are one step
	ws.facts.lies = &"mud"
	for i in 2:
		pv.answer(&"step_mud", Vector3.ZERO, 0, 1.0, -4.0, {"action": "step"})
	_go(0.5)
	_ok("MD2", pv.said.filter(func(r: Dictionary) -> bool: return r["base"] == "pe_pull_mud").size() == 1, "a step that was not heard pulls nothing")


func _others() -> void:
	_quiet()
	ws.facts.lies = &"mud"
	ws.facts.pos = Vector3.ZERO
	var a := Folk.new()
	a.pos = Vector3(3, 0, 0)
	var guard := Folk.new()
	guard.eid = 2
	guard.pos = Vector3(5, 0, 0)
	guard.held_r = &"spear"
	var far := Folk.new()
	far.eid = 3
	far.pos = Vector3(14, 0, 0)
	pv.ears.folk = [a, guard, far]
	_go(4.0)
	var by := {}
	for r: Dictionary in pv.said:
		by[r["base"]] = int(by.get(r["base"], 0)) + 1
	var near := pv.said.filter(func(r: Dictionary) -> bool: return r["base"] == "pe_pull_mud" and (r["pos"] as Vector3).x > 12.0).size()
	_ok("MD1", int(by.get("pe_step_mud_common", 0)) >= 8 and int(by.get("pe_step_mud_heavy", 0)) >= 4 and int(by.get("pe_pull_mud", 0)) >= 6, "others near him tread mud and are held by it, a guard heavily", by)
	_ok("MD2", near == 0, "who walks 14 m off is heard to step, not to be held", near)
	ws.facts.lies = &""
	_quiet()
	_go(2.0)
	_ok("MD1", pv.said.any(func(r: Dictionary) -> bool: return r["base"] == "pe_step_dirt_common") and not pv.said.any(func(r: Dictionary) -> bool: return String(r["base"]).contains("mud")), "(planted) when it has dried nobody treads mud")
	pv.ears.folk = []


static func _alike(m: Dictionary) -> Array:
	var out: Array = []
	for a: StringName in m:
		for b: StringName in m:
			if a < b and str(m[a]) == str(m[b]):
				out.append([a, b])
	return out


func _told_apart() -> void:
	var m := {}
	for l: StringName in LIES:
		m[l] = _step(l, "common", &"step_dirt").map(func(r: Array) -> Array: return [r[0], snappedf(r[2], 0.1), snappedf(r[3], 0.1)])
	_ok("MD3", _alike(m).is_empty() and m.size() == 5, "five kinds of ground, five things to hear", m)
	_ok("MD3", m[&"slush"].map(func(r: Array) -> String: return r[0]) == ["pe_step_snow_common", "pe_step_water_common"], "slush: snow crushed, with water in it")
	_ok("MD3", float(m[&"damp"][0][1]) < float(m[&""][0][1]) - 3.0 and float(m[&"damp"][0][2]) < 0.97, "damp earth: softer and lower than dry")
	var st: Dictionary = pv.cfg["steps"]
	var kept := st.duplicate()
	st["damp_db"] = 0.0
	st["damp_pitch"] = 1.0
	m[&"damp"] = _step(&"damp", "common", &"step_dirt").map(func(r: Array) -> Array: return [r[0], snappedf(r[2], 0.1), snappedf(r[3], 0.1)])
	_ok("MD3", _alike(m).size() == 1, "(planted) damp earth that sounds like dry is found", _alike(m))
	st.merge(kept, true)


func _hoof(kind: StringName, lies: StringName, gait := &"walk", beats := 4) -> Array:
	var g := Ground.new()
	g.kind = kind
	g.hoof_lies = lies
	root.add_child(g)
	var hb := HorseBody.new()
	hb.set_physics_process(false)
	root.add_child(hb)
	var hv := HorseVoice.new()
	hb.add_child(hv)
	hv.set_process(false)
	hv.setup(hb, g, 0, 1)
	for i in beats:
		hv._on_footfall(i % 4, gait)
		for k in 15:
			hv._process(0.02)
	var out := g.played.filter(func(r: Array) -> bool: return not String(r[0]).begins_with("horse_"))
	hb.free()
	g.free()
	return out


func _hooves() -> void:
	var mud := _hoof(&"mud", &"mud")
	var steps := mud.filter(func(r: Array) -> bool: return String(r[0]).begins_with("pe_step_mud_heavy"))
	var pulls := mud.filter(func(r: Array) -> bool: return String(r[0]).begins_with("pe_pull_mud"))
	_ok("MD4", steps.size() == 4 and pulls.size() == 4 and mud.all(func(r: Array) -> bool: return _file(r[0]) and float(r[2]) < 0.9), "at the walk each hoof goes into the mud and is drawn out, deeper than a man's", mud)
	_ok("MD4", _hoof(&"mud", &"mud", &"gallop").filter(func(r: Array) -> bool: return String(r[0]).begins_with("pe_pull")).size() == 1, "at the gallop one pull in a stride")
	var m := {}
	for row: Array in [[&"dirt", &""], [&"turf", &"damp"], [&"mud", &"mud"], [&"turf", &"snow"], [&"mud", &"slush"]]:
		var h := _hoof(row[0], row[1], &"walk", 1)
		m[row[1]] = h.map(func(r: Array) -> String: return String(r[0]).left(String(r[0]).rfind("_")))
		if not h.all(func(r: Array) -> bool: return _file(r[0])):
			m["no file"] = h
	_ok("MD3", _alike(m).is_empty() and m.size() == 5 and not m.has("no file"), "a hoof tells the five apart too", m)
	_ok("MD4", _hoof(&"stone", &"").all(func(r: Array) -> bool: return String(r[0]).begins_with("hoof_stone")), "(planted) on laid stone it rings whatever the weather")


func _one_rule() -> void:
	var s := VoxelPalette.Surface
	var bad: Array = []
	for l: StringName in LIES:
		pv.facts.lies = l
		for u: int in [s.SOIL, s.GRASS, s.STONE, s.WOOD, s.SEEP, s.LEAF, s.GLASS]:
			var got := ValleyMounts.under_weather(u, l)
			_on(u, VoxelTerrainField.Mat.DIRT if u == s.SOIL else (VoxelTerrainField.Mat.MEADOW if u == s.GRASS else VoxelTerrainField.Mat.FLAG))
			if (got == s.MUD) != (pv.ground_at(Vector3.ZERO) == "mud") and u != s.LEAF:       # (dead leaves are the ear's own ground: a hoof has no leaves)
				bad.append([l, u, got, pv.ground_at(Vector3.ZERO)])
			if u in [s.STONE, s.WOOD, s.SEEP, s.GLASS] and got != u:
				bad.append([l, u, got])
	_ok("MD5", bad.is_empty(), "where the hoof finds mud the ear does, and nowhere else", bad)
	_ok("MD5", ValleyMounts.under_weather(s.SOIL, &"mud") == s.MUD and ValleyMounts.under_weather(s.GRASS, &"mud") == s.GRASS and ValleyMounts.under_weather(s.SOIL, &"damp") == s.SOIL
		and ValleyMounts.under_weather(s.GRASS, &"slush") == s.MUD and ValleyMounts.under_weather(s.SOIL, &"snow") == s.GRASS, "earth turns to mud and turf does not; damp is no mud; slush is wet on both")
	# From the weather itself: wet earth under the depth of mire is no mud to either (it was to the hoof: MUD_FELT, 0.15).
	var sim := WeatherClimateSim.new(3, "temperate_meadow", 720, true)
	sim.set_weather_override("clear", null, -1, -1, -1, 120)
	sim.ground_soak_bps = 6500
	_ok("MD5", WeatherActs.mud01(sim) > 0.15 and ValleyMounts.under_weather(s.SOIL, WeatherActs.lies(sim)) == s.SOIL, "(planted) the old threshold would have called this damp earth mud", [WeatherActs.mud01(sim), WeatherActs.lies(sim)])
	sim.ground_soak_bps = 9000
	_ok("MD5", ValleyMounts.under_weather(s.SOIL, WeatherActs.lies(sim)) == s.MUD, "and this is mud", WeatherActs.lies(sim))
