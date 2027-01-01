extends SceneTree
## Cloud WE: beasts, wayfarers and fires of the open country in hard weather, from New Journey (docs/cloud/we/country_days.md).
##   CK1  he walks off the road among a herd's grounds on a clear forenoon (W): beasts graze in the open, wayfarers walk
##   CK2  a storm: the beasts go under the trees near them on their own feet and stand there; nobody is moved in his sight; who has no tree stays
##   CK3  the wayfarers of the roads stand at the verge, a patrol goes on; the beasts of the lands do not vanish before him
##   CK4  F5, F9 in the middle of it: they are under the trees, not on their way there
##   CK5  it passes: back to where they grazed, the wayfarers go on from where they stood
##   CK6  a camp's fire by the road and a place's fire under the open sky go out in the rain and burn again after; one under a roof burns on;
##        the camp's card says so
##   CK8  a roof between the fields of home is told in the rain, and a small fire is allowed there; between the houses neither
##   CK7  (fault) weather.consequences 0: nothing of it, CK2 would fail
## WE_COUNTRY_PLANT=deaf  PLANTED: the beasts and the roads hear nothing of the weather; CK2 and CK3 must fail
## Run: godot --headless --path game --script res://tests/we/test_we_country_sky.gd

const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0
var v: LivingValley = null
var deaf := OS.get_environment("WE_COUNTRY_PLANT") == "deaf"


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: past 900 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(700)])


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _until(f: Callable, seconds: float) -> bool:
	for _i in int(seconds * 60.0):
		if bool(f.call()):
			return true
		await physics_frame
	return bool(f.call())


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	var j := await LJ.begin(self, "we_country_sky", "old_empire", int(OS.get_environment("WE_SEED")) if OS.get_environment("WE_SEED") != "" else 1)
	v = j.get("v")
	if not bool(j.get("ok", false)) or v.world.region == null:
		_gate("CK0", false, "New Journey boots with the country on", String(j.get("error", "")))
	else:
		(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
		await _frames(20)
		await _story()
		await _fires()
		await _home_fields()
	await LJ.finish(self, j)
	print("WE COUNTRY SKY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _sky(state: String) -> void:
	if deaf:
		v.session.weather_sim.knob_consequences = 0.0
	v.set_live_weather(state)


func _herds() -> WildlifeHerds:
	return v.ai_director.wildlife


func _me() -> Vector2:
	return Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)


func _tree(p: Vector2, r: float) -> Vector2:
	return ValleyOpenSky.tree_near(v.world, p, r)


## [under a tree, grazing in the open though a tree is near, all] of the beasts that stand in peace.
func _count() -> Array:
	var under := 0
	var out := 0
	var all := 0
	for a: WildlifeHerds.Animal in _herds().animals:
		if a.state == WildlifeHerds.FLEE or a.cell == -1:
			continue
		all += 1
		if a.open != Vector2.INF and a.walk_to == Vector2.INF and _tree(a.pos, 3.5) != Vector2.INF:
			under += 1
		elif a.open == Vector2.INF and _tree(a.home, WildlifeHerds.LEE_M * 0.6) != Vector2.INF:
			out += 1
	return [under, out, all]


## HARNESS: without a picture no wood is grown, only its trunks' places are missing here: a tree by every second herd, 14 m from it.
func _plant_trees() -> void:
	var ow := v.world.overworld as VoxelOverworld
	var done := {}
	for a: WildlifeHerds.Animal in _herds().animals:
		if done.has(a.herd) or a.herd % 2 == 1 or _tree(a.home, 20.0) != Vector2.INF:
			continue
		done[a.herd] = true
		var at := a.home + Vector2(14.0, 0.0)
		var ck := Vector2i(floori(at.x / VoxelOverworld.SHADOW_CELL_M), floori(at.y / VoxelOverworld.SHADOW_CELL_M))
		(ow._tree_hash.get_or_add("oak_0", {}) as Dictionary).get_or_add(ck, []).append(Transform3D(Basis.IDENTITY, Vector3(at.x, v.world.ground_y_at(at.x, at.y), at.y)))


## A spot in the country with trees and herds round it, off roads and villages: a tree of a wooded page some 60 m from a road.
func _spot() -> Vector2:
	var roads := (ValleyLife.of(v).provider("roadlife") as RoadLife).roads(v)
	var best := Vector2.INF
	for id: String in roads:
		var r: Dictionary = roads[id]
		if not bool(r.get("region", false)) or float(r["len"]) < 300.0:
			continue
		var p: Vector2 = (r["pts"] as PackedVector2Array)[(r["pts"] as PackedVector2Array).size() / 2]
		if maxf(absf(p.x), absf(p.y)) > 330.0 and (best == Vector2.INF or p.length() < best.length()):
			best = p
	return best


func _set_down(p: Vector2) -> void:
	LJ.stand(v, Vector3(p.x, 0.0, p.y))
	await _until(func() -> bool: return not v.world.is_held(v.player_actor), 90.0)


func _story() -> void:
	_sky("clear")
	ValleyOrientation.pass_minutes(v, posmod(10 * 60 - posmod(ValleyOrientation.visible_minute(v), 1440), 1440))
	await _set_down(_spot())
	await _frames(240)
	var was := _me()
	Input.action_press(&"move_forward")
	await _frames(240)
	Input.action_release(&"move_forward")
	await _frames(60)
	_plant_trees()
	var c0 := _count()
	_gate("CK1", was.distance_to(_me()) > 5.0 and int(c0[0]) == 0 and int(c0[1]) >= 3, "he walks a clear forenoon; beasts graze with trees near", "%.0f m, [under, out by a tree, all] %s" % [was.distance_to(_me()), c0])
	# the storm
	var sees := _herds()
	var before := {}
	for a: WildlifeHerds.Animal in sees.animals:
		before[a.id] = a.pos
	_sky("storm")
	var leaps := 0
	var fauna_seen := {}
	var fauna_lost: Array = []
	var fv := v.ai_director.region_fauna
	for _i in 60 * 75:
		await physics_frame
		for a: WildlifeHerds.Animal in sees.animals:
			if before.has(a.id) and a.pos.distance_to(before[a.id]) > 1.5 and a.pos.distance_to(_me()) < 60.0:
				leaps += 1
			before[a.id] = a.pos
		if fv != null:
			var now := {}
			for d: Dictionary in fv.drawn:
				if String(d["cls"]) == "ground":
					now[d["id"]] = d["d"]
			for id: int in fauna_seen:
				if not now.has(id) and float(fauna_seen[id]) < 120.0:
					fauna_lost.append([id, fauna_seen[id]])
			fauna_seen = now
	var c1 := _count()
	_gate("CK2", int(c1[0]) >= 3 and int(c1[1]) <= int(c1[0]) / 3, "a storm: they stand under the trees", c1)
	_gate("CK2", leaps == 0, "on their own feet, none set down there in his sight", leaps)
	var tv := v.ai_director.roadside_travellers
	var r0 := _roster(tv)
	await _frames(600)
	var r1 := _roster(tv)
	var gone := 0
	var stood := 0
	var patrols := 0
	for id: String in r0:
		if not r1.has(id):
			continue
		var d := (r0[id] as Vector2).distance_to(r1[id])
		if id.begins_with("patrol"):
			patrols += 1 if d > 3.0 else 0
		elif d < 0.3:
			stood += 1
		else:
			gone += 1
	_gate("CK3", tv.waits and stood > 0 and gone == 0, "the wayfarers of the roads stand at the verge", "%d stand, %d walk, %d patrols go on" % [stood, gone, patrols])
	_gate("CK3", fauna_lost.is_empty(), "no beast of the land vanishes before him", fauna_lost.slice(0, 4))
	# F5, F9
	var ch := v.session.chronicle.get_instance_id()
	await LJ.press(self, v, &"quick_save")
	await _frames(40)
	await LJ.press(self, v, &"quick_load")
	await _until(func() -> bool: return v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch and v._ready_done and not v.world.is_held(v.player_actor), 60.0)
	await _frames(180)                                     # the herds round him are placed a few a tick
	_plant_trees()
	v.ai_director.wildlife._asked_in = false              # HARNESS: they were asked before those trees stood
	v.ai_director.wildlife.sheltered_at_once = true
	await _frames(240)
	var c2 := _count()
	_gate("CK4", int(c2[0]) >= 3 and int(c2[1]) <= int(c2[0]) / 3 and v.ai_director.roadside_travellers.waits, "F5 and F9 in it: they stand there", c2)
	# over
	_sky("clear")
	await _frames(60 * 75)
	var c3 := _count()
	tv = v.ai_director.roadside_travellers
	r0 = _roster(tv)
	await _frames(600)
	r1 = _roster(tv)
	var on := r0.keys().filter(func(id: String) -> bool: return r1.has(id) and (r0[id] as Vector2).distance_to(r1[id]) > 3.0).size()
	_gate("CK5", int(c3[0]) == 0 and int(c3[1]) >= 3 and on > 0 and not tv.waits, "it passes: they graze again, the wayfarers go on", "%s, %d walk" % [c3, on])
	v.session.weather_sim.knob_consequences = 0.0
	_sky("storm")
	await _frames(60 * 40)
	_gate("CK7", int(_count()[0]) == 0, "(fault) weather without consequences moves none: CK2 would fail", _count())
	v.session.weather_sim.knob_consequences = 1.0
	_sky("clear")
	await _frames(30)


func _home_fields() -> void:
	ValleyOrientation.pass_minutes(v, posmod(11 * 60 - posmod(ValleyOrientation.visible_minute(v), 1440), 1440))
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	var sh := ValleyShelter.of(v)
	var tried: Array = []
	var told := false
	for id: String in pl.bodies.rows:
		var p: Vector3 = pl.bodies.rows[id]["pos"]
		if not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)) or Vector2(p.x, p.z).length() < 130.0 or not ValleyShelter._asked_in(pl, id):
			continue
		if tried.size() >= 4:
			break
		for k in 6:
			var from := p + Vector3(sin(TAU * k / 6.0), 0.0, cos(TAU * k / 6.0)) * 45.0
			if not ValleyLandscapeBuilder.WORLD_BOUNDS.grow(-10.0).has_point(Vector2(from.x, from.z)) or Vector2(from.x, from.z).length() < 95.0:
				continue
			_sky("clear")
			LJ.stand(v, from, p)
			await _until(func() -> bool: return not v.world.is_held(v.player_actor) and pl.bodies.is_up(id), 40.0)
			LJ.face(v, p)
			v.player_ctrl.cam_yaw = atan2(from.x - p.x, from.z - p.z)
			await _frames(60)
			if ValleyShelter.dry_spots(pl.bodies, id).is_empty():
				break
			sh.said.clear()
			sh._told.clear()
			_sky("rain")
			told = await _until(func() -> bool: return not sh.said.is_empty(), 25.0)
			tried.append([String(pl.bodies.rows[id]["kind"]), told])
			if told:
				break
		if told:
			break
	_gate("CK8", told, "a roof between the fields of home is told in the rain", "%s %s" % [tried, sh.said])
	var out_here := ValleyShelter._in_town(v)
	_sky("clear")
	LJ.stand(v, v.world.player_spawn)
	await _until(func() -> bool: return not v.world.is_held(v.player_actor), 40.0)
	_gate("CK8", told and not out_here and ValleyShelter._in_town(v), "out there is no town, home's square is one", [out_here, ValleyShelter._in_town(v)])


func _text(n: Node) -> String:
	var out := String(n.get(&"text")) + " " if n is Label or n is RichTextLabel else ""
	for c in n.get_children():
		out += _text(c)
	return out


## Where the first of every group of the roads' roster is now.
func _roster(tv: RoadsideTravellerView) -> Dictionary:
	var out := {}
	for i in tv.tv.roster.size():
		var id := String((tv.tv.roster[i] as Dictionary)["id"])
		var ms: Array = tv.tv.members(i, tv.last_t - float(tv._stood.get(id, 0.0)))
		if not ms.is_empty():
			out[id] = ms[0]["pos"]
	return out


func _fires() -> void:
	# a camp by the road at night
	ValleyOrientation.pass_minutes(v, posmod(23 * 60 - posmod(ValleyOrientation.visible_minute(v), 1440), 1440))
	await _frames(30)
	var wl := ValleyLife.of(v).provider("wayside") as WaysideLife
	var camp := {}
	for sc: Dictionary in wl.scenes_now(v):
		if String(sc["kind"]) == "camp" and bool(sc["fire"]):
			camp = sc
			break
	_gate("CK6", not camp.is_empty(), "a camp with a fire by some road at night", camp.get("id", ""))
	if not camp.is_empty():
		var b := wl._make_body(v, camp)
		var root: Node3D = b["root"]
		var seen: Array = []
		for st: String in ["clear", "rain", "snow", "clear"]:
			_sky(st)
			await _frames(20)
			WaysideLife.camp_fire(root, WeShelter.fire_burns(WeatherActs.state(v), WeatherActs.strength(v)))
			seen.append([st, (root.get_node(^"Fire") as OmniLight3D).visible, (root.get_node(^"Smoke") as CPUParticles3D).emitting])
		_gate("CK6", seen == [["clear", true, true], ["rain", false, false], ["snow", true, true], ["clear", true, true]], "its fire goes out in the rain, not in the snow, and burns again after", seen)
		var puff := ((root.get_node(^"Smoke") as CPUParticles3D).mesh as QuadMesh).material as ShaderMaterial
		_gate("CK6b", puff != null and not puff.shader.code.contains("unshaded"), "its smoke is soft and takes the night's light (it stood by the road as white cubes)", [puff])
		root.queue_free()
		_sky("rain")
		await _frames(20)
		var said := {}
		for st2: String in ["clear", "rain", "storm"]:
			_sky(st2)
			await _frames(20)
			var sc2 := wl.scene_by_id(v, String(camp["id"]))
			if not sc2.is_empty():
				wl.open_card(v, sc2)
				await _frames(4)
				said[st2] = _text(v.hud_orchestrator.interaction_card)
				await LJ.press(self, v, &"ui_cancel")
		_gate("CK6", said.size() == 3 and String(said["clear"]) != String(said["rain"]) and String(said["rain"]) != String(said["storm"]) and not String(said["rain"]).contains("A fire is lit"), "the camp's card says so", said)
	# a place's fire: under the sky and under a slab
	var stand := PoiBodyStand.new()
	v.add_child(stand)
	var here := v.player_actor.global_position + Vector3(0.0, 60.0, 0.0)
	var lit: Array = []
	var lamps: Array = []
	for roof: bool in [false, true]:
		var made := {"faces": PackedVector3Array(), "parts": [], "hooks": [], "lights": [{"pos": Vector3(0, 0.6, 0), "color": Color.ORANGE, "range": 6.0, "energy": 1.0}], "flames": [{"pos": Vector3(0, 0.3, 0), "size": 1.0}], "mesh": null, "far": null}
		var u := PoiBodyStand.build(made, true, null, null, 100.0)
		var node: Node3D = u["node"]
		stand.add_child(node)
		node.global_position = here + (Vector3(20, 0, 0) if roof else Vector3.ZERO)
		if roof:
			var cs := CollisionShape3D.new()
			var bx := BoxShape3D.new()
			bx.size = Vector3(5, 0.3, 5)
			cs.shape = bx
			(u["body"] as StaticBody3D).add_child(cs)
			cs.position = Vector3(0, 3.0, 0)
		(u["body"] as StaticBody3D).collision_layer = 1
		await _frames(4)
		var row: Array = []
		for st3: String in ["clear", "rain", "clear"]:
			stand._skies["x"] = {"acts": true, "state": st3}
			stand.rows["x"] = {"kind": "salt_pans"}
			for _k in 5:
				stand._tend_flames("x", u)
			var fl := u["flames"][0] as VoxelFlame
			row.append(fl.visible)
			lamps.append(PoiBodyStand._out_of_fire(u["lights"][0]["light"], [] if fl.visible else [fl]) != fl.visible)      # its light goes with it
		lit.append(row)
	_gate("CK6", lit == [[true, false, true], [true, true, true]] and not (false in lamps), "a place's fire goes out under the open sky, burns on under a roof", lit)
	stand.queue_free()
	_sky("clear")
