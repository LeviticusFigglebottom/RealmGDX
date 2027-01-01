extends SceneTree
## PeopleVoice (cloud AU): steps, blows, tools, doors, crowds, bells and hosts, by the numbers. Each check that guards a
## rule carries a planted fault that it must catch.
##   godot --headless --path game --script res://audio/world/tests/test_people_voice.gd

const MagicHarness := preload("res://magic/tests/harness.gd")
const Voice := preload("res://audio/world/people_voice.gd")

var _fails := 0
var _n := 0
var bank: SoundBank
var bridge: WorldAudioBridge
var ws: WorldSound
var pv: Voice
var f: SoundFacts


func _check(ok: bool, what: String) -> void:
	_n += 1
	if not ok:
		_fails += 1
	print("  %s %s" % ["ok  " if ok else "FAIL", what])


class Folk extends RefCounted:              # as much of an agent as the layer looks at
	var eid := 1
	var pos := Vector3.ZERO
	var yaw := 0.0
	var speed_now := 0.0
	var anim: RigAnimator = null
	var phase: StringName = &"at"
	var pose_kind: StringName = &""
	var t := 0.0
	var talk_look := NAN
	var held_r: StringName = &""
	var age := "adult"
	var act := {}
	var cycle_main := true
	var drawn := true


func _initialize() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	_run.call_deferred()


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
	f = ws.facts
	f.place = SoundFacts.OPEN
	_check(bridge.people == pv, "the bridge asks this layer first")
	_loading()
	pv.load_all()
	_manifest()
	_steps()
	_blows()
	_hands_follow_the_pose()
	_one_trade()
	_others_feet()
	_doors()
	_crowds()
	_bells()
	_alarms()
	_ten_peoples()
	_own_songs()
	_hosts()
	_caps()
	_captions()
	_ears()
	_matter()
	_shift()
	_costs()
	ws.host = host
	host.free()
	for i in 4:                                        # (the mixer lets go of what it still plays)
		await process_frame
	_check(bridge.people == null, "gone, the bridge is itself again")
	bridge.free()
	bank.free()
	await process_frame
	print("PEOPLE VOICE: %d checks, %d failed" % [_n, _fails])
	quit(1 if _fails > 0 else 0)


func _go(seconds: float, step := 1.0 / 60.0) -> void:
	for i in roundi(seconds / step):
		pv.tick(step, f)


func _quiet() -> void:
	_go(0.02)
	pv.said.clear()
	pv._live.clear()
	pv._gap.clear()
	pv._queue.clear()
	pv._far_till.fill(0.0)
	pv.now += 30.0


# ------------------------------------------------------------------ files

func _loading() -> void:
	# Nothing read yet: a blow is not answered, so the old cue plays; and nothing is read on this thread.
	var r := bridge.on_combat_hit("plate", Vector3(1, 1, 0))
	_check(String(r.get("resolved_name", "")) == "hit_plate" and bool(r.get("ok", false)), "before the files are read the old cue plays: %s" % r.get("resolved_name", ""))
	var t0 := Time.get_ticks_msec()
	while not pv.is_loaded() and Time.get_ticks_msec() - t0 < 60000:
		pv.now += 0.0
		pv._load_some()
		OS.delay_msec(1)
	_check(pv.is_loaded() and pv._streams.size() > 680, "the loader's threads read %d files in %d ms" % [pv._streams.size(), Time.get_ticks_msec() - t0])
	bank.clear_slot_logs()


func _manifest() -> void:
	var c: Dictionary = pv.cfg
	var missing: Array[String] = []
	var need: Array[String] = ["pe_weight", "pe_fall", "pe_cheer", "pe_laugh", "pe_march", "pe_crowd_battle"]
	for g: String in ["stone", "wood", "dirt", "mud", "metal", "glass", "cloth", "grass", "water", "snow", "sand", "gravel", "leaves"]:
		need.append_array(["pe_run_" + g, "pe_land_" + g, "pe_step_%s_common" % g] as Array[String])
	for v: Variant in (c["strokes"] as Dictionary).values():
		if v is Dictionary:
			need.append(String(v["cue"]))
	for v: Variant in (c["works"] as Dictionary).values():
		if v is Array:
			need.append(String(v[0]))
	for row: Array in c["town"]["murmur"]:
		need.append(String(row[1]))
	for k: String in ["market", "inn", "council"]:
		need.append(String(c["crowd"][k]["cue"]))
	_check(["murmur_few", "murmur_some"].all(func(m: String) -> bool: return Voice._first("pe_" + m) == 0), "the murmurs are read first: a town is met in the first minute")
	for k: String in (c["doors"]["ways"] as Dictionary).values() + (c["doors"]["out"] as Dictionary).values():
		need.append("pe_door_" + k)
	for k: String in (c["host"]["horn"] as Dictionary).values():
		need.append("pe_horn_" + k)
	for k: String in (c["host"]["drum"] as Dictionary).values():
		need.append("pe_drum_" + k)
	for w: String in ["edge", "blunt", "point", "fist"]:
		for m: String in ["flesh", "cloth", "leather", "mail", "plate", "wood", "shield", "stone", "earth", "bone"]:
			need.append("pe_hit_%s_%s" % [w, m])
	for k: String in (c["stuff"]["break"] as Dictionary).values():
		need.append("pe_break_" + k)
	for k: String in (c["stuff"]["burn"] as Dictionary).values():
		need.append("pe_burn_" + k)
	for b: String in need:
		if not pv.has_base(b):
			missing.append(b)
	_check(missing.is_empty(), "every cue the data names is there: %s" % [missing])
	var thin: Array[String] = []
	for b: String in pv._variants:
		if (b.begins_with("pe_step") or b.begins_with("pe_land") or b.begins_with("pe_run")) and (pv._variants[b] as Array).size() < 4:
			thin.append(b)
		if b.begins_with("pe_hit") and (pv._variants[b] as Array).size() < 3:
			thin.append(b)
	_check(thin.is_empty(), "four variants of a step, three of a blow at the least: %s" % [thin])


# ------------------------------------------------------------------ steps

func _steps() -> void:
	_quiet()
	pv.ground_fn = func(_at: Vector3) -> Array: return [VoxelPalette.Surface.GRASS, VoxelTerrainField.Mat.MEADOW, 0.0]
	for i in 60:
		pv.now += 0.4
		pv.answer(&"step_grass", Vector3.ZERO, 0, 1.0, -4.0, {"action": "step"})
	var cues := pv.said.map(func(r: Dictionary) -> String: return r["cue"]).filter(func(c: String) -> bool: return c.begins_with("pe_step"))
	_check(cues.size() == 60 and _repeats(cues) == 0, "60 steps on turf, no two in a row alike (%d repeats)" % _repeats(cues))
	var free: Array = []
	for i in 60:
		free.append(["a", "b", "c", "d", "e"][int(pv._u("planted") * 4.99)])
	_check(_repeats(free) > 0, "planted: a free draw does repeat (%d), and is caught" % _repeats(free))
	# The ground by its material, the season and the weather.
	var rows := [
		[VoxelPalette.Surface.STONE, VoxelTerrainField.Mat.GRAVEL, 0.0, "summer", "clear", 0.0, 12.0, "gravel"],
		[VoxelPalette.Surface.SOIL, VoxelTerrainField.Mat.SAND, 0.0, "summer", "clear", 0.0, 12.0, "sand"],
		[VoxelPalette.Surface.GRASS, VoxelTerrainField.Mat.FOREST, 0.0, "autumn", "clear", 0.0, 9.0, "leaves"],
		[VoxelPalette.Surface.GRASS, VoxelTerrainField.Mat.FOREST, 0.0, "summer", "clear", 0.0, 9.0, "grass"],
		[VoxelPalette.Surface.GRASS, VoxelTerrainField.Mat.MEADOW, 0.0, "winter", "snow", 0.4, -4.0, "snow"],
		[VoxelPalette.Surface.SOIL, VoxelTerrainField.Mat.DIRT, 0.0, "spring", "rain", 0.8, 9.0, "mud"],
		[VoxelPalette.Surface.SOIL, VoxelTerrainField.Mat.DIRT, 0.0, "spring", "clear", 0.0, 9.0, "dirt"],
		[VoxelPalette.Surface.SEEP, VoxelTerrainField.Mat.GRAVEL, 0.0, "winter", "snow", 0.4, -4.0, "water"],
		[VoxelPalette.Surface.SOIL, VoxelTerrainField.Mat.YARD, 0.8, "spring", "rain", 0.9, 9.0, "wood"],
		[VoxelPalette.Surface.STONE, VoxelTerrainField.Mat.FLAG, 0.0, "winter", "snow", 0.4, -4.0, "stone"]]
	var bad: Array[String] = []
	for r: Array in rows:
		pv.ground_fn = func(_at: Vector3) -> Array: return [r[0], r[1], r[2]]
		f.season = r[3]
		f.weather = r[4]
		f.rain = r[5]
		f.temp_c = r[6]
		var got := pv.ground_at(Vector3.ZERO)
		if got != r[7]:
			bad.append("%s for %s" % [got, r[7]])
	_check(bad.is_empty(), "the ground by material, season and weather: %s" % [bad])
	f.season = "spring"
	f.weather = "clear"
	f.rain = 0.0
	f.temp_c = 12.0
	pv.ground_fn = func(_at: Vector3) -> Array: return [VoxelPalette.Surface.STONE, VoxelTerrainField.Mat.FLAG, 0.0]
	_quiet()
	pv.ears.load = {"weight": "heavy", "gear": "mail"}
	for i in 6:
		_go(0.5, 0.25)
		pv.answer(&"step_stone", Vector3.ZERO, 0, 1.0, -4.0, {"action": "step"})
	var g := pv.said.filter(func(r: Dictionary) -> bool: return r["base"] == "pe_gear_mail").size()
	_check(pv.said[0]["base"] == "pe_step_stone_heavy" and g == 3, "in mail he steps heavily and the rings speak at every other step (%d of 6)" % g)
	pv.ears.load = {"weight": "common", "gear": ""}
	_quiet()
	pv.answer(&"land_stone", Vector3.ZERO, 0, 1.0, -1.0, {"action": "land"})
	_check(pv.said[-1]["base"] == "pe_land_stone", "landing is not a step")


static func _repeats(a: Array) -> int:
	var n := 0
	for i in range(1, a.size()):
		if a[i] == a[i - 1]:
			n += 1
	return n


# ------------------------------------------------------------------ blows

func _blows() -> void:
	var want := {"flesh": "flesh", "gear.fiber": "cloth", "leather": "leather", "mail": "mail", "gear.ferrous": "plate", "timber": "wood", "gear.bone": "bone", "stone": "stone"}
	var heard := {}
	for m: String in want:
		_quiet()
		bridge.on_combat_hit(m, Vector3(1, 1, 0))
		heard[m] = pv.said[-1]["base"] if not pv.said.is_empty() else ""
	var bad := want.keys().filter(func(m: String) -> bool: return not String(heard[m]).ends_with("_" + want[m]))
	_check(bad.is_empty(), "a blow is heard as what it struck: %s" % [heard])
	_quiet()
	var stage := _FeelHost.new(bridge)
	var hooks := CombatFeelHooks.new().bind(stage, 0)
	var hit := {"target_id": "bandit_1", "target_kind": "bandit", "impact_material": "mail", "damage": 12.0, "hp": 40.0, "max_hp": 60.0, "spark_pos": Vector3(1, 1, 0), "source": "melee"}
	hooks.on_player_hit(hit, {"archetype": "flanged_mace", "heavy": true, "dir": Vector3.FORWARD})
	var bases := pv.said.map(func(r: Dictionary) -> String: return r["base"])
	_check(bases.has("pe_hit_blunt_mail") and bases.count("pe_weight") <= 1 and bridge.blow.is_empty(), "through the feel hooks: a mace on mail: %s" % [bases])
	_quiet()
	hooks.on_player_hit(hit.merged({"blocked": true, "impact_material": "wood"}, true), {"archetype": "arming_sword", "dir": Vector3.FORWARD})
	_check(pv.said.any(func(r: Dictionary) -> bool: return r["base"] == "pe_hit_edge_shield"), "a blow on a guard of wood is a shield: %s" % [pv.said.map(func(r: Dictionary) -> String: return r["base"])])
	_quiet()
	pv.ears.load = {"weight": "heavy", "gear": "plate"}
	hooks.on_enemy_blow({"result": "hit", "attacker_id": "wolf_3", "species": "wolf"}, Vector3(0, 1, 0))
	_check(pv.said.any(func(r: Dictionary) -> bool: return r["base"] == "pe_hit_point_plate"), "a wolf's teeth on the hero's plate: %s" % [pv.said.map(func(r: Dictionary) -> String: return r["base"])])
	pv.ears.load = {"weight": "common", "gear": ""}
	# One blow told twice in one frame (the body's own signal and the feel hooks) is heard once.
	_quiet()
	for i in 2:
		pv.strike("leather", "blade", Vector3.ZERO, false, 0)
	_check(pv.said.size() == 1, "one blow, one sound")
	pv._gap.clear()
	pv.strike("leather", "blade", Vector3.ZERO, false, 0)
	_check(pv.said.size() == 2, "planted: without its gap it is heard twice")
	_quiet()
	_check(pv.answer(&"clang_metal", Vector3.ZERO, 0, 1.0, 0.0, {"material": "metal", "kind": "block"}).is_empty(), "steel on steel stays the old clang")
	_check(pv.what_is(null, Vector3.UP, Vector3.ZERO) == "stone", "a miss that meets flagstones is stone")
	pv.ground_fn = func(_at: Vector3) -> Array: return [VoxelPalette.Surface.GRASS, VoxelTerrainField.Mat.MEADOW, 0.0]
	pv._on_arrow({"position": Vector3(4, 0, 0), "normal": Vector3.UP, "collider": null})
	_check(pv.said[-1]["base"] == "pe_arrow_earth", "an arrow in the turf: %s" % pv.said[-1]["base"])
	var post := Node3D.new()
	post.name = "FencePost"
	_quiet()
	pv._on_arrow({"position": Vector3(4, 1, 0), "normal": Vector3.RIGHT, "collider": post})
	_check(pv.said[-1]["base"] == "pe_arrow_wood", "an arrow in a post")
	post.free()
	# Without the layer the old cue answers.
	bridge.people = null
	_check(String(bridge.on_combat_hit("plate", Vector3.ZERO)["resolved_name"]) == "hit_plate", "without the layer: hit_plate, as ever")
	bridge.people = pv
	stage.free()


class _FeelHost extends Node:
	var audio_bridge: WorldAudioBridge
	var _hitstop_t := 0.0
	func _init(b: WorldAudioBridge) -> void: audio_bridge = b


# ------------------------------------------------------------------ hands

## The moment the hand is down, read off ResidentPoses itself: where the right arm's swing (or the trunk's turn) says so.
func _true_moments(kind: StringName, per: float) -> Array[float]:
	var out: Array[float] = []
	var bone := {&"hammer": &"upper_arm_r", &"hoe": &"torso", &"sweep": &"torso", &"mow": &"torso", &"drill": &"torso", &"stoke": &"upper_arm_r", &"pack": &"upper_arm_r"}[kind] as StringName
	var axis: int = {&"hammer": 0, &"hoe": 0, &"sweep": 1, &"mow": 1, &"drill": 0, &"stoke": 0, &"pack": 0}[kind]
	var v: PackedFloat32Array = []
	var n := 2400
	for i in n:
		var p := {}
		ResidentPoses.apply(p, kind, per * float(i) / n)
		v.append((p.get(bone, Vector3.ZERO) as Vector3)[axis])
	match kind:
		&"hammer":                                     # the arm has come all the way down (-28 degrees) after being up
			for i in range(1, n):
				if v[i] >= deg_to_rad(-28.5) and v[i - 1] < deg_to_rad(-28.5):
					out.append(per * i / n)
		&"hoe", &"drill":                              # the trunk is bent farthest, first reached
			var top := -INF
			for x in v:
				top = maxf(top, x)
			for i in range(1, n):
				if v[i] >= top - 0.002 and v[i - 1] < top - 0.002:
					out.append(per * i / n)
		&"sweep", &"mow":                              # the stroke goes through the middle (the scythe: on its way across)
			for i in n:
				var a := v[posmod(i - 1, n)]
				if (a < 0.0 and v[i] >= 0.0 and (kind == &"sweep" or i > 0)) or (a > 0.0 and v[i] <= 0.0):
					out.append(per * i / n)
			if kind == &"mow":
				out = out.filter(func(x: float) -> bool: return x > per * 0.5)
		_:                                             # the farthest reach either way
			for i in n:
				var a := v[posmod(i - 1, n)]
				var b := v[(i + 1) % n]
				if v[i] < a and v[i] <= b or (kind == &"pack" and v[i] > a and v[i] >= b):
					out.append(per * i / n)
	return out


func _hands_follow_the_pose() -> void:
	var strokes: Dictionary = pv.cfg["strokes"]
	var worst := 0.0
	var worst_of := ""
	for kind: StringName in [&"hammer", &"hoe", &"sweep", &"mow", &"drill", &"stoke", &"pack"]:
		var row: Dictionary = strokes[String(kind)]
		var per := float(row["period_s"])
		var truth := _true_moments(kind, per)
		_check(truth.size() == (row["at_s"] as Array).size(), "%s: %d blows a round, as the arm makes them (%s)" % [kind, (row["at_s"] as Array).size(), truth])
		for off in _offsets(kind, row, truth, 1.0, 60.0):
			if absf(off) > worst:
				worst = absf(off)
				worst_of = String(kind)
	_check(worst < 0.0334, "a minute of each: the sound's blow is at most %.0f ms from the drawn hand's (%s), within one frame of the slowest (33 ms)" % [worst * 1000.0, worst_of])
	# Planted fault: a clock of our own, 2 % quick, drifts away from the hand and is caught.
	var row: Dictionary = strokes["hammer"]
	var off := 0.0
	for x in _offsets(&"hammer", row, _true_moments(&"hammer", 1.1), 1.02, 60.0):
		off = maxf(off, absf(x))
	_check(off > 0.0334, "planted: a free clock 2 %% quick is %.0f ms off within a minute, and is caught" % (off * 1000.0))


## Plays one worker for `seconds` at an uneven frame rate; every sound against the nearest true blow of his own pose time.
func _offsets(kind: StringName, row: Dictionary, truth: Array[float], clock: float, seconds: float) -> Array[float]:
	_quiet()
	var a := Folk.new()
	a.eid = 77
	a.pose_kind = kind
	a.pos = Vector3(3, 0, 0)
	a.t = 0.31
	pv.ears.folk = [a]
	pv.ears.folk_n = 1
	pv.ears.folk_wide = 1
	var real := a.t
	var out: Array[float] = []
	var per := float(row["period_s"])
	var i := 0
	var t0 := real
	while real - t0 < seconds:
		var dt: float = [0.0167, 0.0167, 0.0333, 0.0167, 0.0111][i % 5]
		i += 1
		real += dt
		a.t = 0.31 + (real - 0.31) * clock            # what the layer reads; 1.0 = the pose's own time
		var had := pv.said.size()
		pv.tick(dt, f)
		for r: Dictionary in pv.said.slice(had):
			if r["cls"] != &"tool":
				continue
			var at := real + float(row.get("sound_at_s", 0.0))
			var best := INF
			for m in truth:
				var e := fposmod(at - m + per * 0.5, per) - per * 0.5
				best = e if absf(e) < absf(best) else best
			out.append(best)
	pv.ears.folk = []
	return out


## Out of doors one trade at a time, the one he passes.
func _one_trade() -> void:
	_quiet()
	f.pos = Vector3.ZERO
	f.place = SoundFacts.TOWN
	pv._bouts.clear()
	var smith := Folk.new()
	smith.eid = 71
	smith.pose_kind = &"hammer"
	smith.pos = Vector3(6, 0, 0)
	var sweeper := Folk.new()
	sweeper.eid = 72
	sweeper.pose_kind = &"sweep"
	sweeper.pos = Vector3(9, 0, 0)
	pv.ears.folk = [smith, sweeper]
	pv.ears.works = [{"id": "w1", "kind": "weaver", "pos": Vector3(12, 1, 0), "n": 1}, {"id": "w2", "kind": "sawmill", "pos": Vector3(30, 1, 0), "n": 2}]
	var heard := func(seconds: float) -> Dictionary:
		pv.said.clear()
		for i in roundi(seconds * 60.0):
			smith.t += 1.0 / 60.0
			sweeper.t += 1.0 / 60.0
			pv.tick(1.0 / 60.0, f)
		var by := {}
		for r: Dictionary in pv.said:
			by[r["base"]] = int(by.get(r["base"], 0)) + 1
		return by
	var at_smith: Dictionary = heard.call(20.0)
	_check(at_smith.keys() == ["pe_tool_anvil"], "beside the smith only his hammer: %s" % [at_smith])
	f.pos = Vector3(8.8, 0, 0)                              # nearer to the sweeper by more than two metres
	var between: Dictionary = heard.call(5.0)
	f.pos = Vector3(7.8, 0, 0)
	_check(between.keys() == ["pe_tool_sweep"] and (heard.call(5.0) as Dictionary).keys() == ["pe_tool_sweep"], "a little nearer to the other it does not change back: %s" % [between])
	f.pos = Vector3(14, 0, 0)
	var weaver: Dictionary = heard.call(40.0)
	_check(weaver.keys() == ["pe_tool_loom"], "farther on the weaver's loom, and it alone: %s" % [weaver])
	f.pos = Vector3(60, 0, 0)
	_check((heard.call(30.0) as Dictionary).is_empty(), "thirty metres from the saw it is not heard")
	f.pos = Vector3(10.5, 0, 0)                             # planted: with everybody's work at once two or three are heard, and it is caught
	pv._bouts.clear()
	var all := {}
	for k: String in ["hand:71", "hand:72", "house:w1"]:
		pv._trade = k
		pv._bouts["w1"] = 0.0
		pv._work_behind_walls()
		all[k] = pv._queue.size()
	_check(int(all["house:w1"]) > int(all["hand:72"]), "planted: whose turn it is decides, not who works: %s" % [all])
	pv._queue.clear()
	pv.ears.works = []
	pv.ears.folk = []
	f.pos = Vector3.ZERO


func _others_feet() -> void:
	_quiet()
	pv.ears.folk = []
	for i in 8:
		var a := Folk.new()
		a.eid = 100 + i
		a.pos = Vector3(2.0 + i, 0, 0)
		a.speed_now = 1.4
		pv.ears.folk.append(a)
	(pv.ears.folk[0] as Folk).held_r = &"spear"
	_go(4.0)
	var who := {}
	for r: Dictionary in pv.said:
		if r["cls"] == &"step":
			who[r["key"]] = int(who.get(r["key"], 0)) + 1
	var guard := pv.said.filter(func(r: Dictionary) -> bool: return String(r["base"]).ends_with("_heavy"))
	_check(who.size() == 2 and int(who.values().max()) <= 9 and int(who.values().min()) >= 5, "of eight walkers the nearest two are heard, at 1.4 m/s about two steps a second: %s" % [who])
	_check(guard.size() > 3 and pv.said.any(func(r: Dictionary) -> bool: return r["base"] == "pe_gear_mail"), "the one with the spear steps heavily, in mail")
	for a: Folk in pv.ears.folk:
		a.speed_now = 0.0
	pv.said.clear()
	_go(3.0)
	_check(pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"step").is_empty(), "who stands makes no step")
	pv.ears.folk = []


# ------------------------------------------------------------------ doors, crowds

func _doors() -> void:
	_quiet()
	pv.ears.doors = [{"id": 4, "pos": Vector3(5, 0, 0), "in": true}, {"id": 5, "pos": Vector3(50, 0, 0), "in": true}]
	_go(3.0)
	var b := pv.said.map(func(r: Dictionary) -> String: return r["base"])
	_check(b == ["pe_door_open", "pe_door_shut"], "one goes in near him: opened, then shut; the far one is not heard: %s" % [b])
	_quiet()
	f.place = SoundFacts.TOWN
	_go(0.5)
	f.place = SoundFacts.DUNGEON
	f.dungeon_kind = "sewer"
	_go(0.5)
	_check(pv.said.any(func(r: Dictionary) -> bool: return r["base"] == "pe_door_grate") and pv.captions[-1]["key"] == "door_behind", "a grate falls to behind him who goes down")
	f.place = SoundFacts.OPEN
	_go(0.5)
	f.dungeon_kind = ""


## A street of people: `rows` is [x, how many stand together there, walking].
func _street(rows: Array) -> void:
	pv.ears.folk = []
	for row: Array in rows:
		for i in int(row[1]):
			var a := Folk.new()
			a.eid = 200 + pv.ears.folk.size() * 3
			a.pos = Vector3(float(row[0]), 0, 0.3 * i)
			a.speed_now = 1.4 if row.size() > 2 else 0.0
			pv.ears.folk.append(a)
	pv.ears.folk.sort_custom(func(p: Folk, q: Folk) -> bool: return p.pos.length() < q.pos.length())
	pv.ears.folk_n = pv.ears.folk.size()
	pv.ears.folk_wide = pv.ears.folk.size()


## The murmurs that sound now: [cue, metres from him, dB with his distance in it].
func _murmur() -> Array:
	var out: Array = []
	for l: Dictionary in pv._murmurs:
		if float(l["lin"]) * float(l["near"]) > 0.0002:
			out.append([String(l["cue"]), ((l["who"] as Object).get(&"pos") as Vector3).distance_to(f.pos), linear_to_db(float(l["lin"]) * float(l["near"]))])
	return out


func _crowds() -> void:
	f.hour = 11.0
	f.pos = Vector3.ZERO
	f.place = SoundFacts.TOWN
	bank.bind_prefs(ClientPrefsStore.new())
	_check(pv.passing() == "off", "made-up voices in passing are off until he asks for them")
	_quiet()
	_street([[3.0, 1]])
	_go(6.0)
	_check(_murmur().is_empty(), "one alone murmurs nothing")
	_street([[3.0, 3], [7.0, 4], [8.5, 3], [30.0, 40]])
	_go(6.0)
	var m := _murmur()
	_check(m.size() == 2 and float(m[0][1]) < 5.0 and float(m[1][1]) >= 5.0 and float(m[1][1]) <= 10.0 and float(m[0][2]) > float(m[1][2]) + 3.0, "of four groups two are heard, one near and one afar, that one softer: %s" % [m])
	_check(pv._murmurs.all(func(l: Dictionary) -> bool: return (l["player"] as Node3D).global_position.distance_to(((l["who"] as Object).get(&"pos") as Vector3) + Vector3.UP * 1.55) < 0.01), "each at the mouth of one of them")
	_check(pv._murmurs.all(func(l: Dictionary) -> bool: return (l["player"] as AudioStreamPlayer3D).max_db <= -6.0), "and held down, though his lens stand beside that mouth")
	# He walks up to a pair, past it and away: one murmur all the way, from the same mouth, louder and softer without a break.
	_street([])
	_go(6.0)
	_street([[0.0, 2]])
	var mouths := {}
	var holes := 0
	var tops: Array[float] = []
	for i in 160:
		f.pos = Vector3(-9.0 + 0.1125 * i, 0, 0)
		pv.ears.folk.sort_custom(func(p: Folk, q: Folk) -> bool: return p.pos.distance_to(f.pos) < q.pos.distance_to(f.pos))
		_go(0.08)
		var now_ := _murmur()
		if now_.is_empty() and i > 25 and i < 140:
			holes += 1
		for l: Dictionary in pv._murmurs:
			if l["who"] != null:
				mouths[(l["who"] as Folk).eid] = true
		tops.append(float(now_[0][2]) if not now_.is_empty() else -80.0)
	_check(holes == 0 and mouths.size() == 1 and tops[80] > tops[14] + 6.0 and tops[80] > tops[148] + 6.0, "he walks by a pair: one murmur from one mouth, without a hole (%d holes, %d mouths, %.0f / %.0f / %.0f dB)" % [holes, mouths.size(), tops[14], tops[80], tops[148]])
	f.pos = Vector3.ZERO
	_street([[11.0, 30], [30.0, 40]])
	_go(6.0)
	_check(_murmur().is_empty(), "past ten metres nothing, however many they are")
	var at_edge := Voice.near_gain(10.0, 2.5, 10.0)
	_check(at_edge == 0.0 and Voice.near_gain(2.0, 2.5, 10.0) == 1.0 and Voice.near_gain(6.0, 2.5, 10.0) < 0.6, "it fades on the way there")
	_street([[3.0, 5, true]])
	_go(6.0)
	_check(_murmur().is_empty(), "who walks by does not stand and murmur")
	_street([[3.0, 5]])
	for a: Folk in pv.ears.folk:
		a.drawn = false
	_go(6.0)
	_check(_murmur().is_empty(), "whom nobody draws nobody hears")
	# Planted: the old way, a murmur in the middle of everybody within 55 metres.
	var middle := Vector3(15, 0, 0)
	_check(pv.ears.folk.all(func(a: Folk) -> bool: return a.pos.distance_to(middle) > 2.2), "planted: a murmur in the middle of all stands at nobody's mouth, and the measure of the walk says so")
	# Under a talk.
	_street([[3.0, 3], [7.0, 3]])
	_go(6.0)
	_check(_murmur().size() == 2, "they murmur again")
	pv.later(0.3, &"tool", "pe_tool_anvil", Vector3(3, 0, 0))
	f.talking = true
	_go(0.5)
	_check(_murmur().is_empty() and pv._queue.is_empty(), "a talk opens: within half a second no murmur, and no stroke on its way")
	var n0 := pv.said.size()
	for c: StringName in [&"step", &"tool", &"work", &"voice", &"door"]:
		pv.play(c, "pe_tool_anvil", Vector3(2, 0, 0), {"key": "talk"})
	_go(8.0)
	_check(pv.said.size() == n0 and int(pv.refused["talk"]) >= 5, "and while it is open nothing of theirs begins")
	pv.play(&"bell", "pe_bell_small", Vector3(2, 0, 0))
	_go(0.2)
	_check(pv.said.size() == n0 + 1, "a bell still rings")
	f.talking = false
	# A few syllables, only for him who wants them.
	var syl := {}
	for mode: String in ["off", "few", "many"]:
		bank._prefs.set_pref(0, "audio.passing_voices", mode)
		_quiet()
		pv._throat.clear()
		pv._voice_at = 0.0
		_go(120.0, 0.05)
		syl[mode] = pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"voice").size()
	_check(syl["off"] == 0 and syl["few"] >= 2 and syl["few"] <= 9 and syl["many"] > syl["few"], "syllables in two minutes: %s" % [syl])
	bank._prefs.set_pref(0, "audio.passing_voices", "off")
	f.market_day = true
	_street([[4.0, 9]])
	_go(8.0)
	_check(_murmur().size() == 1 and _murmur()[0][0] == "pe_crowd_market", "on market day, by nine who stand together, it is the market: %s" % [_murmur()])
	f.market_day = false
	_street([])
	_go(8.0)
	_check(_murmur().is_empty() and pv.voices() == 0, "all gone: silence (%d)" % pv.voices())
	# No throat twice within again_s, whoever asks.
	pv._throat.clear()
	var last := {}
	var soonest := INF
	for i in 400:
		pv.now += 1.0
		var k := pv.throat_for(i % 5)
		if k < 0:
			continue
		if last.has(k):
			soonest = minf(soonest, pv.now - float(last[k]))
		last[k] = pv.now
		pv._throat[k] = pv.now
	_check(soonest >= float(pv.cfg["crowd"]["again_s"]), "no voice comes back within %.0f s (soonest %.0f)" % [float(pv.cfg["crowd"]["again_s"]), soonest])
	last.clear()
	soonest = INF
	for i in 400:
		var k := 1 + (i % 5) * 7
		if last.has(k):
			soonest = minf(soonest, i - float(last[k]))
		last[k] = float(i)
	_check(soonest < 25.0, "planted: each keeping only their own throat comes back after %.0f s, and is caught" % soonest)
	pv.ears.inn = {"pos": Vector3(4, 0, 4), "n": 9}
	f.hour = 20.0
	_go(6.0)
	_check(String(pv._loops[1]["cue"]) == "", "in the street before it the inn's room is not heard")
	f.place = SoundFacts.INSIDE
	_go(6.0)
	_check(String(pv._loops[1]["cue"]) == "pe_crowd_inn", "in the inn in the evening it is")
	var in_it := float(pv._loops[1]["near"])
	f.pos = Vector3(16, 0, 4)
	_go(0.05)
	_check(in_it == 1.0 and float(pv._loops[1]["near"]) == 0.0, "twelve metres from its guests it is gone at once, not when it has faded")
	# At the threshold: two murmur in the street, and he steps in to the guests. Never three at once.
	f.pos = Vector3.ZERO
	f.place = SoundFacts.OPEN
	_street([[2.0, 3], [7.5, 3]])
	_go(8.0)
	var two := pv._murmurs_on()
	f.place = SoundFacts.INSIDE
	_street([])
	var most := 0
	var came := INF
	for i in 160:
		_go(0.05)
		most = maxi(most, pv._murmurs_on())
		if String(pv._loops[1]["cue"]) == "pe_crowd_inn":
			came = minf(came, i * 0.05)
	_check(two == 2 and most == 2 and came < 6.0, "at an inn's threshold never three murmurs at once (street %d, most %d), the room's comes after %.1f s" % [two, most, came])
	f.place = SoundFacts.OPEN
	pv.ears.inn = {}
	_go(6.0)
	pv.ears.battle = {"pos": Vector3(30, 0, 0), "n": 25, "culture": "imperial"}
	_go(8.0)
	_check(String(pv._loops[1]["cue"]) == "pe_crowd_battle" and pv.said.any(func(r: Dictionary) -> bool: return r["cls"] == &"clash"), "a battle, and single blows in it")
	pv.ears.battle = {}
	_go(6.0)


# ------------------------------------------------------------------ bells

func _features(row: Array) -> Array:                   # what the ear has to go by: how fast, how even, how many notes, how struck
	var s := Voice.strokes_of(row, 12 if (row[1] as Array).size() == 1 and float(row[2][0]) == 2.5 else 0)
	var gaps: Array[float] = []
	for i in range(1, s.size()):
		gaps.append(float(s[i][0]) - float(s[i - 1][0]))
	var mean := 0.0
	for g in gaps:
		mean += g / maxf(gaps.size(), 1.0)
	var notes := {}
	for x: Array in s:
		notes[x[1]] = true
	return [log(mean) / log(2.0) * 1.5, (gaps.max() / gaps.min()) * 0.5, float(notes.size()), 2.0 if row[0] == "toll" else 0.0]


func _alike(p: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var keys := p.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			var a := _features(p[keys[i]])
			var b := _features(p[keys[j]])
			var d := 0.0
			for q in a.size():
				d += absf(float(a[q]) - float(b[q]))
			if d < 0.75:
				out.append("%s = %s (%.2f)" % [keys[i], keys[j], d])
	return out


func _bells() -> void:
	var pat: Dictionary = pv.cfg["bells"]["patterns"]
	_check(_alike(pat).is_empty(), "nine ways of ringing, no two alike: %s" % [_alike(pat)])
	var planted := pat.duplicate(true)
	planted["siege"] = ["bell", [1.0, 1.0], [0.45, 0.5], 14, 0.05]
	_check(not _alike(planted).is_empty(), "planted: a siege rung like an alarm is caught: %s" % [_alike(planted)])
	_quiet()
	f.pos = Vector3.ZERO
	f.siege = false
	pv.ears.crises = []
	pv.ears.towns = [{"id": "t1", "pos": Vector3(0, 0, -686), "tier": "town", "size": "town", "bell": Vector3(0, 0, -686), "culture": "hearthfolk"}]
	f.hour = 8.9
	_go(1.0)
	f.hour = 9.02
	var t0 := pv.now
	_go(30.0)
	var hits := pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"bell")
	var first := float(hits[0]["t"]) - t0 if not hits.is_empty() else -1.0
	_check(hits.size() == 9 and first >= 2.0 and first < 2.4, "nine o'clock from 686 m: nine strokes, the first after %.2f s (the way takes 2.0)" % first)
	_check(pv.cut_hz(686.0, 1200.0) < 2500.0 and pv.cut_hz(20.0, 1200.0) > 9000.0, "far off it is duller: %.0f Hz against %.0f near by" % [pv.cut_hz(686.0, 1200.0), pv.cut_hz(20.0, 1200.0)])
	_quiet()
	f.hour = 10.0
	_go(1.0)
	_check(pv.said.is_empty(), "ten is not struck")
	f.hour = 3.0
	_go(1.0)
	f.hour = 9.0
	_go(2.0)
	_check(pv.said.is_empty() and pv._queue.is_empty(), "a night slept through rings nothing afterwards")
	f.hour = 23.9
	_go(0.5)
	f.hour = 0.1
	_go(3.0)
	_check(pv.said.is_empty(), "no bell strikes in the night")
	f.hour = 11.9
	_go(0.5)
	f.talking = true
	f.hour = 12.1
	_go(3.0)
	_check(pv.said.is_empty() and pv._queue.is_empty(), "no hour is struck into a talk")
	f.talking = false
	pv.ears.towns[0]["bell"] = Vector3(4, 8, 0)             # right under it
	_quiet()
	f.hour = 14.9
	_go(0.5)
	f.hour = 15.1
	_go(1.0)
	var hour_top: float = pv._far.slice(Voice.FAR_PLAYERS).filter(func(q: AudioStreamPlayer3D) -> bool: return q.stream != null).map(func(q: AudioStreamPlayer3D) -> float: return q.max_db).min()
	pv._queue.clear()
	pv.ring("alarm", pv.ears.towns[0])
	_go(1.0)
	var call_top: float = pv._far.slice(Voice.FAR_PLAYERS).map(func(q: AudioStreamPlayer3D) -> float: return q.max_db).max()
	_check(hour_top <= -9.0 and call_top >= 3.0, "right under the bell the hour is held down (%.0f dB), a call for help is not (%.0f dB)" % [hour_top, call_top])
	_quiet()
	f.hour = 14.0
	_go(0.3)


func _alarms() -> void:
	_quiet()
	pv.ears.towns = [{"id": "home", "pos": Vector3(20, 0, 0), "tier": "village", "size": "small", "bell": Vector3(20, 8, 0), "culture": "hearthfolk"}]
	_go(0.5)
	pv.ears.crises = ["burning"]
	_go(3.0)
	var n := pv.said.filter(func(r: Dictionary) -> bool: return r["base"] == "pe_bell_small").size()
	_check(n >= 5 and pv.captions[-1]["key"] == "bell_alarm", "fire in a hearthfolk town: the bell, quickly (%d strokes in 3 s)" % n)
	_go(2.0)
	pv.ears.crises = []
	_go(0.5)
	pv.ears.crises = ["burning"]
	var q := pv._queue.size()
	_go(0.5)
	_check(pv._queue.size() <= q, "the same alarm is not raised twice in %d s" % int(pv.cfg["bells"]["again_s"]))
	pv.ears.crises = []
	_quiet()
	pv.now += 400.0
	f.siege = true
	_go(3.0)
	var ts := pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"bell")
	_check(ts.size() == 3 and pv.captions[-1]["key"] == "bell_siege", "a siege: three strokes and a rest (%d in 3 s)" % ts.size())
	f.siege = false
	_quiet()
	pv.now += 400.0
	var how := {}
	for c: String in ["hearthfolk", "fjordfolk", "steppe_riders", "clanfolk", "forgefolk", "goblin_warren"]:
		_quiet()
		pv.now += 400.0
		pv.raise_alarm({"id": c, "pos": Vector3(30, 0, 0), "size": "small", "bell": Vector3(30, 8, 0), "culture": c})
		_go(3.0)
		how[c] = pv.said[0]["base"] if not pv.said.is_empty() else ""
	var kinds := {}
	for v: String in how.values():
		kinds[v] = true
	_check(kinds.size() == 6, "six peoples call for help in six ways: %s" % [how])
	_quiet()
	pv.now += 400.0
	WorldSound.tell(null, "wedding", Vector3.ZERO)
	WorldSound.tell(ws.get_parent(), "wedding", Vector3(5, 0, 0))
	_go(6.0)
	var notes := {}
	for r: Dictionary in pv.said:
		if r["cls"] == &"bell":
			notes[snappedf(r["pitch"], 0.01)] = true
	_check(notes.size() == 3 and pv.said.any(func(r: Dictionary) -> bool: return r["base"] == "pe_cheer"), "a wedding: three notes, and people cheer")
	_quiet()
	pv.now += 400.0
	pv.hear("death", Vector3(5, 0, 0))
	_go(12.0)
	_check(pv.said.size() == 3 and pv.said[0]["base"] == "pe_toll_small", "a death: a slow toll (%d in 12 s)" % pv.said.size())
	pv._queue.clear()
	pv.ears.towns = []


# ------------------------------------------------------------------ ten peoples

const PEOPLES := ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "steppe_riders", "wellfolk", "canopy_kin", "hedgefolk", "forgefolk"]


## What a people's town strikes: its cues and the times between, as they came, in one word.
func _struck() -> String:
	var hits := pv.said.filter(func(r: Dictionary) -> bool: return String(r["cls"]) in ["bell", "horn", "drum"])
	var out := ""
	for i in mini(hits.size(), 12):
		out += "%s*%.2f+%.1f " % [String(hits[i]["base"]).trim_suffix("_town"), hits[i]["pitch"] if hits[i]["cls"] == &"bell" else 1.0, hits[i]["t"] - hits[i - 1]["t"] if i > 0 else 0.0]
	return out


static func _same(by: Dictionary) -> Array:
	var out: Array = []
	var keys := by.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			if by[keys[i]] == by[keys[j]]:
				out.append("%s = %s" % [keys[i], keys[j]])
	return out


func _ten_peoples() -> void:
	var hours := {}
	var calls := {}
	var horns := {}
	for c: String in PEOPLES:
		for what: String in ["hour", "alarm"]:
			_quiet()
			pv.now += 400.0
			pv.ears.towns = [{"id": c, "pos": Vector3(30, 0, 0), "tier": "town", "size": "town", "bell": Vector3(30, 8, 0), "culture": c}]
			f.hour = 11.9
			_go(0.5)
			if what == "hour":
				f.hour = 12.1
			else:
				pv.raise_alarm(pv.ears.towns[0])
			_go(16.0, 1.0 / 20.0)
			(hours if what == "hour" else calls)[c] = _struck()
		horns[c] = pv.cfg["host"]["horn"].get(c, "")
	_check(_same(hours).is_empty() and not hours.values().has(""), "noon in ten towns: no two peoples tell it alike: %s" % [_same(hours)])
	_check(_same(calls).is_empty() and not calls.values().has(""), "ten peoples call for help in ten ways: %s" % [_same(calls)])
	hours["steppe_riders"] = hours["hearthfolk"]
	_check(_same(hours) == (["hearthfolk = steppe_riders"] as Array), "planted: a church bell on the steppe is caught")
	var churches := PEOPLES.filter(func(c: String) -> bool: return String(pv.tongue_of({"culture": c}).get("call", "")) == "")
	_check(churches == ["hearthfolk", "imperial", "fenfolk"], "church bells only where there are churches with bells: %s" % [churches])
	_quiet()
	pv.now += 400.0
	pv.ring("siege", {"id": "w", "pos": Vector3(30, 0, 0), "size": "town", "bell": Vector3(30, 8, 0), "culture": "steppe_riders"})
	_go(1.0)
	_check(String(pv.captions[-1]["text"]).begins_with("The great drum tells of a siege") and pv.said[0]["base"] == "pe_call_steppe_riders", "and the words say what it is: %s" % pv.captions[-1]["text"])
	pv._queue.clear()
	var b: Dictionary = pv.cfg["bells"]
	var bare := {"tier": "town", "pos": Vector2(7, 9), "buildings": [{"type": "cottage", "pos": Vector2.ZERO}]}
	_check(PeopleEars._belfry(bare.merged({"culture": "steppe_riders"}), b, 0.0) == ["town", Vector3(7, 2, 9)] and PeopleEars._belfry(bare.merged({"culture": "clanfolk"}), b, 0.0)[0] == ""
		and PeopleEars._belfry(bare.merged({"culture": "steppe_riders", "tier": "hamlet"}), b, 0.0)[0] == "", "a drum stands in the camp's middle, a hand bell wants its chapel, a hamlet has neither")
	pv.ears.towns = []
	pv._queue.clear()
	f.hour = 14.0


class Worker extends RefCounted:
	var eid := 5
	var pos := Vector3(4, 0, 0)
	var speed_now := 0.0
	var yaw := 0.0
	var t := 0.0
	var anim := &"mow"
	var phase := 0
	var drawn := true
	var age := "adult"


func _sung() -> Array:
	return pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] in [&"song", &"rite"]).map(func(r: Dictionary) -> String: return String(r["cue"]))


func _own_songs() -> void:
	var was := [f.people, f.town_near, f.place]
	_quiet()
	var none: Array[String] = []
	for c: String in PEOPLES:
		for cue: String in ["sc_work_man_" + c, "sc_work_woman_" + c, "sc_rite_" + c]:
			if not ResourceLoader.exists(pv.file_of(cue)):
				none.append(cue)
	_check(none.is_empty(), "each of the ten has a song for a man and for a woman at work, and its temple's own: %s" % [none])
	f.town_near = 1.0
	f.place = SoundFacts.TOWN
	f.people = "fenfolk"
	var who := Worker.new()
	pv.ears.folk = [who]
	_go(0.3)
	pv.load_all()
	_go(60.0, 1.0 / 20.0)
	var got := _sung()
	_check(got.size() == 1 and String(got[0]).begins_with("sc_work_") and String(got[0]).ends_with("_fenfolk") and pv.singer == 5, "who mows before him sings once in a minute, his people's song: %s" % [got])
	_go(400.0, 1.0 / 20.0)
	_check(_sung().size() in range(2, 6), "and seldom: %d in eight minutes" % _sung().size())
	pv.said.clear()
	f.talking = true
	pv._own_at["song"] = 0.0
	_go(5.0)
	_check(_sung().is_empty(), "not under a talk")
	f.talking = false
	who.drawn = false
	_go(5.0)
	_check(_sung().is_empty(), "nobody he cannot see sings")
	who.drawn = true
	who.age = "child"
	_go(5.0)
	_check(_sung().is_empty(), "a child has not the voice for it")
	who.age = "adult"
	pv.ears.crises = ["famine"]
	_go(5.0)
	_check(_sung().is_empty(), "nobody sings in a famine")
	pv.ears.crises = []
	_go(5.0)
	_check(_sung().size() == 1, "planted back: with none of these he does")
	pv.ears.folk = []
	pv.ears.temple = {"pos": Vector3(12, 2, 0), "culture": "fenfolk"}
	pv.said.clear()
	_go(60.0, 1.0 / 20.0)
	_check(_sung() == ["sc_rite_fenfolk"], "by the temple's door, its own: %s" % [_sung()])
	_check(pv.own_sounds() == (pv.now < pv._own_until - 4.0), "and the score is told of it")
	pv.ears.temple = {}
	f.people = was[0]
	f.town_near = was[1]
	f.place = was[2]
	_quiet()


# ------------------------------------------------------------------ hosts

func _hosts() -> void:
	_quiet()
	pv.now += 400.0
	pv._host_at.clear()
	pv.ears.hosts = [{"id": 9, "pos": Vector3(1500, 0, 0), "dist": 1500.0, "culture": "fjordfolk", "hostile": true}]
	var t0 := pv.now
	_go(60.0)
	var horns := pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"horn")
	_check(horns.size() == 1 and horns[0]["base"] == "pe_horn_lur" and float(horns[0]["t"]) - t0 > 4.3 and (horns[0]["pos"] as Vector3).x > 0.0, "a host 1500 m off: one horn of its own people in a minute, from its side, after the way there")
	_check(pv.captions.any(func(c: Dictionary) -> bool: return c["key"] == "horn" and String(c["text"]).contains("east")), "and its words say where: %s" % [pv.captions[-1]])
	_check(pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"drum").is_empty() and String(pv._loops[1]["cue"]) == "", "no drum and no tread from so far")
	_quiet()
	pv.ears.hosts[0]["dist"] = 250.0
	pv.ears.hosts[0]["pos"] = Vector3(250, 0, 0)
	pv.ears.hosts[0]["culture"] = "steppe_riders"
	pv._host_at.clear()
	_go(45.0)
	_check(pv.said.any(func(r: Dictionary) -> bool: return r["base"] == "pe_drum_skin") and String(pv._loops[1]["cue"]) == "pe_march", "at 250 m the drums of the steppe and the tread of feet")
	pv.ears.hosts = []
	_go(5.0)


# ------------------------------------------------------------------ measure

func _caps() -> void:
	# Everything at once: forty at work and on their way, blows, a bell, a host.
	_quiet()
	pv.ears.folk = []
	for i in 40:
		var a := Folk.new()
		a.eid = 500 + i
		a.pos = Vector3(1.0 + 0.2 * i, 0, 0)
		a.speed_now = 1.5 if i % 2 == 0 else 0.0
		a.pose_kind = &"hammer" if i % 2 == 1 else &""
		a.t = 0.1 * i
		pv.ears.folk.append(a)
	pv.ears.folk_n = 40
	pv.ears.folk_wide = 40
	pv.ears.towns = [{"id": "x", "pos": Vector3(20, 0, 0), "tier": "town", "size": "town", "bell": Vector3(20, 8, 0), "culture": ""}]
	pv.ears.battle = {"pos": Vector3(10, 0, 0), "n": 25, "culture": ""}
	pv.now += 500.0
	pv.ring("wedding", pv.ears.towns[0])
	var most := 0
	var played := 0
	for i in 60 * 20:
		for a: Folk in pv.ears.folk:
			a.t += 1.0 / 60.0
		if i % 9 == 0:
			pv.strike("plate", "blade", Vector3(1, 1, 0), true, i % 3)
		pv.tick(1.0 / 60.0, f)
		most = maxi(most, pv.voices())
	played = pv.said.size()
	_check(most <= int(pv.cfg["voices"]) and most >= 8, "all at once: at most %d voices (the cap is %d)" % [most, int(pv.cfg["voices"])])
	var blows := pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"blow").size()
	_check(blows > 60, "and the blows still come through (%d of 134 asked)" % blows)
	pv.cfg["voices"] = 40
	most = 0
	pv._gap.clear()
	for i in 60 * 6:
		if i % 4 == 0:
			for c: StringName in [&"blow", &"tool", &"step", &"gear", &"door", &"work"]:
				pv.play(c, {&"blow": "pe_hit_edge_plate", &"tool": "pe_tool_anvil", &"step": "pe_step_stone_common", &"gear": "pe_gear_mail", &"door": "pe_door_locked", &"work": "pe_tool_loom"}[c], Vector3(2, 0, 0), {"key": i})
		pv.tick(1.0 / 60.0, f)
		most = maxi(most, pv.voices())
	_check(most > 12, "planted: with the cap taken off there are %d, and it is caught" % most)
	pv.cfg["voices"] = 12
	pv.ears.folk = []
	pv.ears.folk_n = 0
	pv.ears.folk_wide = 0
	pv.ears.towns = []
	pv.ears.battle = {}
	pv._queue.clear()
	_go(6.0)
	# A quiet place stays quiet.
	_quiet()
	var had := pv.said.size()
	_go(60.0)
	_check(pv.said.size() == had, "nobody there, nothing befalls: a minute of silence")
	f.paused = true
	pv.now += 1.0
	var was := pv.now
	_go(1.0)
	_check(pv.now == was, "the pause holds it")
	f.paused = false


func _captions() -> void:
	_quiet()
	pv.captions.clear()
	pv.now += 500.0
	_check(pv.caption("horn", Vector3(0, 0, -900)) and String(pv.captions[-1]["text"]).ends_with("to the north"), "words: %s" % pv.captions[-1]["text"])
	_check(not pv.caption("horn", Vector3(0, 0, -900)) and not pv.caption("drums", Vector3(0, 0, -900)), "not the same again, nor another on its heels")
	_check(not bank.captions_for_slot(0).is_empty() and bank.captions_for_slot(1).is_empty(), "to the slot whose ears these are, and to no other")
	var ways := {}
	for i in 8:
		ways[pv.way_to(Vector3(sin(TAU * i / 8.0), 0, -cos(TAU * i / 8.0)) * 100.0)] = true
	_check(ways.size() == 8, "eight ways, eight words")


class _Res extends RefCounted:
	var agents: Array[ValleyResidents.Agent] = []


## The looking round itself, over the residents' own class: who is out, who went in, who sits at the inn; and which house
## of a settlement's record carries the bell.
func _ears() -> void:
	var e := PeopleEars.new()
	e.inn_zones = ["inn_tables"]
	var res := _Res.new()
	for i in 4:
		var a := ValleyResidents.Agent.new()
		a.eid = 10 + i
		a.pos = Vector3(4.0 * i + 2.0, 0, 0)
		a.phase = ValleyResidents.PH_AT
		a.zone = "inn_tables" if i == 3 else "market"
		res.agents.append(a)
	res.agents[2].pos = Vector3(200, 0, 0)
	f.pos = Vector3.ZERO
	e._read_folk(res, null, f)
	_check(e.folk.size() == 3 and e.folk[0] == res.agents[0] and e.folk_n == 2 and int(e.inn.get("n", 0)) == 1 and e.doors.is_empty(), "looking round: three near, nearest first, one of them at the inn")
	res.agents[0].phase = ValleyResidents.PH_INDOORS
	e._read_folk(res, null, f)
	_check(e.doors.size() == 1 and bool(e.doors[0]["in"]) and e.folk.size() == 2, "one went in: a door, and he is not in the street any more")
	e.doors.clear()
	e._read_folk(res, null, f)
	_check(e.doors.is_empty(), "and that is told once")
	res.agents[0].phase = ValleyResidents.PH_WALK
	e._read_folk(res, null, f)
	_check(e.doors.size() == 1 and not bool(e.doors[0]["in"]) and Voice.pose_of(res.agents[0]) == "", "he comes out again, walking, his hands idle")
	res.agents[1].pose_kind = &"hammer"
	_check(Voice.pose_of(res.agents[1]) == "hammer", "a smith at his anvil hammers")
	res.agents[1].talk_look = 0.4
	_check(Voice.pose_of(res.agents[1]) == "", "and rests his hands while he talks")
	var b: Dictionary = pv.cfg["bells"]
	var rec := {"tier": "city", "buildings": [{"type": "moot_hall", "pos": Vector2(1, 1), "y": 2.0}, {"type": "cathedral", "pos": Vector2(9, 9), "y": 3.0}, {"type": "cottage", "pos": Vector2(5, 5), "y": 0.0}]}
	var got := PeopleEars._belfry(rec, b, 0.0)
	_check(got[0] == "great" and (got[1] as Vector3).x == 9.0, "a city's great bell hangs in its cathedral")
	_check(PeopleEars._belfry({"tier": "village", "buildings": [{"type": "cottage", "pos": Vector2.ZERO}]}, b, 0.0)[0] == "", "a village of cottages has no bell")


class _Site extends RefCounted:
	var watch: MatterWatch


## What breaks and burns, on a real MatterRegion: by its matter.
func _matter() -> void:
	_quiet()
	var h: RefCounted = MagicHarness.new()
	h.setup()
	var fx: Variant = h.fx
	var site := _Site.new()
	site.watch = fx.watch
	var region: MatterRegion = fx.region
	pv.ears.sites = [site]
	f.pos = fx.door_centre()
	pv.tick(0.21, f)
	var heard := {}
	var size := region.size
	for m: String in ["wood", "thatch", "stone", "glass", "iron", "dirt", "ice"]:
		var a := Vector3i(size.x - 9, size.y - 9, size.z - 9)
		region.paint_box(0, a, a + Vector3i.ONE * 6, m)
		pv._gap.clear()
		var had := pv.said.size()
		site.watch.route_opened.emit(&"x", {"from": a, "to": a + Vector3i.ONE * 6})
		heard[m] = pv.said[-1]["base"] if pv.said.size() > had else ""
		pv.now += 5.0
	_check(heard == {"wood": "pe_break_wood", "thatch": "pe_break_thatch", "stone": "pe_break_stone", "glass": "pe_break_glass", "iron": "pe_break_metal", "dirt": "pe_break_earth", "ice": "pe_break_ice"}, "a thing breaks as what it was: %s" % [heard])
	var flat := heard.duplicate()
	for m: String in flat:
		flat[m] = "impact_wood"
	_check(flat != heard and flat.values().count("impact_wood") == 7, "planted: one cue for all, as before, is caught")
	_quiet()
	h.body(1, fx.yard(1.5, 4.0), true)
	h.cast(1, "ember_dart", {point = fx.door_centre()})
	for i in 420:
		h.run(1)
		pv.tick(1.0 / 30.0, f)
	var burns := pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"burn")
	var gaps_ok := true
	for i in range(1, burns.size()):
		if burns[i]["key"] == burns[i - 1]["key"] and float(burns[i]["t"]) - float(burns[i - 1]["t"]) < 2.2:
			gaps_ok = false
	_check(burns.size() >= 2 and burns.size() <= 24 and gaps_ok and String(burns[0]["base"]) in ["pe_burn_wood", "pe_burn_coal"], "a door set alight burns as wood does, again and again: %d, %s" % [burns.size(), burns.map(func(r: Dictionary) -> String: return r["base"]).slice(0, 4)])
	var six := {}
	for m: String in ["wood", "thatch", "cloth", "foliage", "lamp_oil", "char"]:
		pv._gap.clear()
		pv._live.clear()
		pv.now += 4.0
		pv._begun = 0
		pv.stuff("burn", m, f.pos)
		six[pv.said[-1]["base"]] = true
	_check(six.size() == 6, "six fires by what they eat: %s" % [six.keys()])
	pv.ears.sites = []
	f.pos = Vector3.ZERO


## His own shift: the game tells it by one cue and no place; it is heard where he stands, in the rhythm of the work.
func _shift() -> void:
	f.pos = Vector3(33, 0, 5)
	var ma := MaterialAudio.new()
	bank.bridge_material_audio(ma)
	var ground := bank.body_fn
	bank.body_fn = func(_slot: int) -> Variant: return Vector3(33, 1, 5)
	pv.said.clear()
	ma.play_sfx(0, &"anvil_hit")
	for i in 480:
		pv.tick(1.0 / 60.0, f)
	var mine: Array = pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"own_work")
	var gaps: Array = []
	for i in range(1, mine.size()):
		gaps.append(snappedf(float(mine[i]["t"]) - float(mine[i - 1]["t"]), 0.01))
	_check(mine.size() == 8 and mine.all(func(r: Dictionary) -> bool: return (r["pos"] as Vector3).distance_to(f.pos) < 2.0) and String(mine[7]["base"]) == "pe_tool_quench",
		"a shift at the forge: seven strokes where he stands and the iron in the tub: %d, %s" % [mine.size(), gaps])
	_check(gaps.min() > 0.5 and gaps.max() < 1.0, "in the hammer's rhythm: %s" % [gaps])
	bank.body_fn = Callable()                          # planted: nobody says where he stands
	pv.said.clear()
	ma.play_sfx(0, &"anvil_hit")
	for i in 480:
		pv.tick(1.0 / 60.0, f)
	_check(pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"own_work").is_empty(), "planted: at the world's origin, 33 m off, he hears none of it")
	for row: Array in [["work:field_till", "pe_tool_hoe", 6], ["work:field_water", "pe_tool_pour", 2], ["work:no_such", "", 0]]:
		pv.said.clear()
		pv.hear(String(row[0]), Vector3.INF)
		for i in 480:
			pv.tick(1.0 / 60.0, f)
		var got := pv.said.filter(func(r: Dictionary) -> bool: return r["cls"] == &"own_work")
		_check(got.size() == int(row[2]) and got.all(func(r: Dictionary) -> bool: return String(r["base"]) == String(row[1])), "%s: %d strokes%s" % [row[0], got.size(), " (planted: a work nobody wrote down)" if int(row[2]) == 0 else ""])
	bank.body_fn = ground
	bank.unbridge_material_audio(ma)
	f.pos = Vector3.ZERO


func _costs() -> void:
	pv.ears.folk = []
	for i in 60:
		var a := Folk.new()
		a.eid = 900 + i
		a.pos = Vector3(1.0 + 0.4 * i, 0, 0)
		a.speed_now = 1.5 if i % 2 == 0 else 0.0
		a.pose_kind = &"hammer" if i % 2 == 1 else &""
		pv.ears.folk.append(a)
	pv.ears.folk_n = 60
	pv.ears.folk_wide = 60
	var us: PackedInt64Array = []
	for i in 1200:
		for a: Folk in pv.ears.folk:
			a.t += 1.0 / 60.0
		var t0 := Time.get_ticks_usec()
		pv.tick(1.0 / 60.0, f)
		us.append(Time.get_ticks_usec() - t0)
	us.sort()
	print("  cost of a frame among sixty: median %d us, 99 of 100 below %d us, worst %d us" % [us[600], us[1188], us[1199]])
	_check(us[600] < 1500, "a frame's work is small")
	pv.ears.folk = []
