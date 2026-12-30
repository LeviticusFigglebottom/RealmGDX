extends SceneTree
## Cloud Y, the bodies of the kinds of place, walked by the hero's own body (RigActor and PlayerController by their keys, the real
## physics) in an empty land: what a voxel count cannot tell, a stair he sticks on, a gap that holds him. A few seconds a kind.
##   PW1  from 6 m before it to its spot
##   PW2  from its spot to each thing an act is done at, and back to the spot
##   PW3  by the hooks `way` in to `inside`, up its stairs, and out again the same way
##   PW4  a man is not held by what is round it: from 3 m off its left side, he gets to its right side going round behind it
##   PW7  the same way in when everything a card offers there has been done and has left its mark
##   PW8  where the land falls away, off the laid way of W's kinds to both sides and up again
##   PW6  where the land falls away under it, to the front and to the side: from below, up to its spot and to each act's thing
##   PW5  planted: a wall across the way in is told
## Run: godot --headless --fixed-fps 60 --path game --script res://tests/wild/test_place_bodies_walk.gd [-- kinds=windmill lane=w seeds=8 first=3 toll=1 say=1]

var checks := 0
var fails := 0
var P: PlayerController
var A: RigActor
var ground: StaticBody3D
var say := false


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	PlayerController._ensure_actions()
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	say = a.has("say")
	var only := String(a.get("kinds", "")).split(",", false)
	PoiBody.warm()
	ground = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(200, 2, 200)
	cs.shape = bx
	cs.position.y = -1.0
	ground.add_child(cs)
	root.add_child(ground)
	var land := Node3D.new()
	root.add_child(land)
	var mat := StandardMaterial3D.new()
	P = RigWorld.spawn_player(land, Vector3(0, 0.1, 60), PI, mat, mat)
	A = P.actor
	for kind: String in PoiBody.rows():
		if (not only.is_empty() and kind not in only) or (a.has("lane") and String(a["lane"]) != String(PoiBody.row(kind)["lane"])):
			continue
		for i in range(int(a.get("first", "0")), int(a.get("seeds", "2"))):
			await _one(kind, 11 + i * 101)
			if i == 0 and String(PoiBody.row(kind).get("lay", "level")) == "level" and String(PoiBody.row(kind).get("ground", "level")) not in PoiBody.CROSSINGS:
				await _hang(kind)
		if String(PoiBody.row(kind)["lane"]) == "w" and (kind != "toll_bridge" or a.has("toll")):      # those with a laid way (WDraw.way); the toll bridge's is the people lane's
			for i in 3:
				await _off_the_way(kind, 11 + i * 101)
	await _plant()
	await _plant_island()
	print("test_place_bodies_walk: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _put(at: Vector3) -> void:
	A.global_position = at
	A.velocity = Vector3.ZERO
	A.reset_physics_interpolation()
	for i in 6:
		await physics_frame


## By the forward key toward (x, z), at a walk, until within `stop`; how far he is from it at the end, and his height when it matters.
func _go(to: Vector3, stop := 0.35, secs := 12.0) -> float:
	secs = maxf(secs, Vector2(to.x - A.global_position.x, to.z - A.global_position.z).length() / 2.0)      # a long body takes its time (he walks 2.8 m a second)
	Input.action_press(&"move_forward")
	var best := INF
	var since := 0
	var left := INF
	for f in int(secs * 60.0):
		var p := A.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop:
			break
		if left < best - 0.05:
			best = left
			since = 0
		else:
			since += 1
		if since > 90:
			break
		P.cam_yaw = atan2(-(to.x - p.x), -(to.z - p.z))
		await physics_frame
	Input.action_release(&"move_forward")
	for i in 8:
		await physics_frame
	if say:
		print("    to %s: %.2f left, at %s" % [to.snappedf(0.01), left, A.global_position.snappedf(0.01)])
	return left


func _stand(kind: String, seed_v: int, more := {}) -> Dictionary:
	var made := PoiBody.make(PoiBody.spec_of(kind, seed_v, "temperate_meadow", "hearthfolk", more), false)
	var u := PoiBodyStand.build(made, false, null, null, 100.0)
	root.add_child(u["node"])
	(u["node"] as Node3D).position.y = PoiBodyStand.LIFT_M
	u["made"] = made
	await physics_frame
	return u


static func _hooks(made: Dictionary, kind: String) -> Array:
	return (made["hooks"] as Array).filter(func(h: Dictionary) -> bool: return String(h["kind"]) == kind or String(h["kind"]).begins_with(kind + ":"))


## Is he at `p`, on its level?
func _is_at(p: Vector3, m := 0.6) -> bool:
	var q := A.global_position
	return Vector2(q.x - p.x, q.z - p.z).length() <= m and absf(q.y - p.y) <= 0.45


## To a thing: straight; if a wall or a floor is between (a room, an upper storey), by the hooks `way`. How far off he ends, flat.
func _to_thing(made: Dictionary, to: Vector3) -> float:
	var from := A.global_position
	var left := await _go(to)
	if left <= PoiBodyStand.ACT_M - 0.5 and absf(A.global_position.y - to.y) <= 2.0:
		return left
	await _put(from + Vector3(0, 0.1, 0))
	for w: Dictionary in _hooks(made, "way") + _hooks(made, "inside"):
		await _go(w["pos"])
		if absf(A.global_position.y - to.y) <= 0.35 and absf((w["pos"] as Vector3).y - to.y) <= 0.35:      # he leaves the stair on the thing's own floor
			left = await _go(to, 0.35, 3.0)
			if left <= PoiBodyStand.ACT_M - 0.5 and absf(A.global_position.y - to.y) <= 2.0:
				return left
	return left


## Back to the spot: straight, or where something lies between (a cook fire) by the way in, backwards.
func _back(made: Dictionary, spot: Vector3) -> float:
	var left := await _go(spot)
	if left <= 0.6:
		return left
	var ways := _hooks(made, "way")
	ways.reverse()
	for w: Dictionary in ways:
		await _go(w["pos"], 0.35, 4.0)
	return await _go(spot)


func _one(kind: String, seed_v: int) -> void:
	var u: Dictionary = await _stand(kind, seed_v)
	var made: Dictionary = u["made"]
	var half := PoiBody.half_of(kind)
	var sp := PoiBody.spot_of(kind)
	var spot := Vector3(sp.x, 0.0, sp.y)
	var tag := "%s %d" % [kind, seed_v]
	await _put(Vector3(sp.x, 0.1, half.y + 6.0))
	var left := await _go(spot)
	_gate("PW1 " + tag, left <= 0.4, "he walks up to it", "%.2f m short at %s" % [left, A.global_position.snappedf(0.1)])
	var bad: Array[String] = []
	for h: Dictionary in _hooks(made, "act"):
		await _put(spot + Vector3(0, 0.6, 0))
		var hp: Vector3 = h["pos"]
		if await _to_thing(made, hp) > PoiBodyStand.ACT_M - 0.5:
			bad.append("%s from the spot, stopped at %s" % [h["kind"], A.global_position.snappedf(0.1)])
		elif absf(A.global_position.y - hp.y) > 2.0:         # it is offered within 2.2 m of his height: not from under it
			bad.append("%s is %.1f m over or under him" % [h["kind"], hp.y - A.global_position.y])
		elif absf(A.global_position.y - spot.y) < 1.0 and await _back(made, spot) > 0.6:
			bad.append("back from %s, stopped at %s" % [h["kind"], A.global_position.snappedf(0.1)])
	_gate("PW2 " + tag, bad.is_empty(), "to each thing and back", ", ".join(bad))
	var ins := _hooks(made, "inside")
	if not ins.is_empty():
		await _put(spot + Vector3(0, 0.6, 0))
		var ways := _hooks(made, "way")
		var stuck := ""
		for h: Dictionary in ways + ins:
			await _go(h["pos"])
			if not _is_at(h["pos"]):
				stuck = "in, at %s, wanted %s" % [A.global_position.snappedf(0.1), (h["pos"] as Vector3).snappedf(0.1)]
				break
		if stuck == "":
			ways.reverse()
			for h: Dictionary in ways:
				await _go(h["pos"])
				if not _is_at(h["pos"]):
					stuck = "out, at %s, wanted %s" % [A.global_position.snappedf(0.1), (h["pos"] as Vector3).snappedf(0.1)]
					break
		_gate("PW3 " + tag, stuck == "", "in by its way and out again", stuck)
	await _put(Vector3(-half.x - 3.0, 0.1, 0.0))
	var round_ok := true
	for q: Vector2 in [Vector2(-half.x - 1.5, -half.y - 1.5), Vector2(half.x + 1.5, -half.y - 1.5), Vector2(half.x + 1.5, 0.0)]:
		round_ok = round_ok and await _go(Vector3(q.x, 0, q.y), 0.35, 8.0 + half.length() * 1.6) <= 0.6
	_gate("PW4 " + tag, round_ok, "round behind it", str(A.global_position.snappedf(0.1)))
	(u["node"] as Node).queue_free()
	await physics_frame
	if not ins.is_empty():
		await _when_done(kind, seed_v, tag)


## PW7: what he did there has left something standing (a stack of kindling, a gift): the way in is free all the same.
func _when_done(kind: String, seed_v: int, tag: String) -> void:
	var did := {}
	for h: Dictionary in _hooks((PoiBody.make(PoiBody.spec_of(kind, seed_v, "temperate_meadow", "hearthfolk"), false)), "act"):
		did[String(h["kind"]).get_slice(":", 1)] = 0
	var spec := PoiBody.spec_of(kind, seed_v, "temperate_meadow", "hearthfolk")
	(spec["marks"] as Dictionary)["did"] = did
	var made := PoiBody.make(spec, false)
	var u := PoiBodyStand.build(made, false, null, null, 100.0)
	root.add_child(u["node"])
	(u["node"] as Node3D).position.y = PoiBodyStand.LIFT_M
	await physics_frame
	var sp := PoiBody.spot_of(kind)
	await _put(Vector3(sp.x, 0.6, sp.y))
	var stuck := ""
	for h: Dictionary in _hooks(made, "way") + _hooks(made, "inside"):
		await _go(h["pos"])
		if not _is_at(h["pos"]):
			stuck = "at %s, wanted %s" % [A.global_position.snappedf(0.1), (h["pos"] as Vector3).snappedf(0.1)]
			break
	_gate("PW7 " + tag, stuck == "", "in by its way when all is done that can be done there", stuck)
	(u["node"] as Node).queue_free()
	await physics_frame


## PW8 (the people lane's find at the toll bridge): where the land falls away, whoever stands on the trodden way before a place can step
## off it to either side and up again: no island. A wall or a wagon may stand at one spot of it, not along all of it.
func _off_the_way(kind: String, seed_v: int) -> void:
	var half := PoiBody.half_of(kind)
	var hs := PackedFloat32Array()
	for j in 5:
		for i in 5:
			hs.append(_steep((float(i) * 0.5 - 1.0) * half.x, (float(j) * 0.5 - 1.0) * half.y))
	var y := PoiBody.floor_of(hs)
	var u: Dictionary = await _stand(kind, seed_v, {"relief": PoiBody.relief(kind, Vector2.ZERO, 0.0, y, _steep)})
	(u["node"] as Node3D).position.y = y + PoiBodyStand.LIFT_M
	var n := Vector3(0.08, 1.0, 0.16).normalized()
	var was := ground.global_transform
	ground.global_transform = Transform3D(Basis(Vector3(1.0, -0.08, 0.0).normalized(), n, Vector3(1.0, -0.08, 0.0).normalized().cross(n)), Vector3.ZERO)
	var sp := PoiBody.spot_of(kind)
	var shut := await _sides(sp.x, sp.y, half.y, y)
	_gate("PW8 %s %d" % [kind, seed_v], shut.is_empty(), "off its way to both sides and up again, where the land falls away", ", ".join(shut))
	ground.global_transform = was
	(u["node"] as Node).queue_free()
	await physics_frame


## From the middle line x between z0 and z1 to both sides and back: what does not go ([] when all does).
func _sides(x: float, z0: float, z1: float, y: float) -> Array[String]:
	var shut: Array[String] = []
	for side: float in [-1.0, 1.0]:
		var off := false
		var back := false
		for f: float in [0.35, 0.6, 0.85, 1.05]:
			var z := lerpf(z0, z1, f)
			await _put(Vector3(x, y + 0.4, z))
			await _go(Vector3(x + side * 4.5, 0.0, z), 0.5, 6.0)
			if absf(A.global_position.x - x) < 3.4:
				continue
			off = true
			back = back or await _go(Vector3(x, 0.0, z), 0.6, 6.0) <= 0.6
			if back:
				break
		if not (off and back):
			shut.append("%s: off %s, back %s" % ["left" if side < 0.0 else "right", off, back])
	return shut


## As steep as a place may lie (PoiBody.site: FALL_M, OPEN_FALL_M): 16 in 100 to the front, 8 to the side.
static func _steep(x: float, z: float) -> float:
	return -0.16 * z - 0.08 * x


## Land that falls 9 in 100 to the front and 5 to the side.
static func _land(x: float, z: float) -> float:
	return -0.09 * z - 0.05 * x


func _hang(kind: String) -> void:
	var half := PoiBody.half_of(kind)
	var hs := PackedFloat32Array()
	for j in 5:
		for i in 5:
			hs.append(_land((float(i) * 0.5 - 1.0) * half.x, (float(j) * 0.5 - 1.0) * half.y))
	var y := PoiBody.floor_of(hs)
	var u: Dictionary = await _stand(kind, 11, {"relief": PoiBody.relief(kind, Vector2.ZERO, 0.0, y, _land)})
	(u["node"] as Node3D).position.y = y + PoiBodyStand.LIFT_M
	var n := Vector3(0.05, 1.0, 0.09).normalized()
	var was := ground.global_transform
	ground.global_transform = Transform3D(Basis(Vector3(1.0, -0.05, 0.0).normalized(), n, Vector3(1.0, -0.05, 0.0).normalized().cross(n)), Vector3.ZERO)
	var sp := PoiBody.spot_of(kind)
	var bad: Array[String] = []
	var from := Vector3(sp.x, _land(sp.x, half.y + 6.0) + 0.2, half.y + 6.0)
	await _put(from)
	if await _go(Vector3(sp.x, 0, sp.y)) > 0.4:
		bad.append("its spot, stopped at %s" % A.global_position.snappedf(0.1))
	for h: Dictionary in _hooks(u["made"], "act"):
		await _put(from)
		await _go(Vector3(sp.x, 0, sp.y))
		var left := await _to_thing(u["made"], h["pos"])
		if left > PoiBodyStand.ACT_M - 0.5:
			bad.append("%s, stopped at %s" % [h["kind"], A.global_position.snappedf(0.1)])
	_gate("PW6 " + kind, bad.is_empty(), "up to it where the land falls away", ", ".join(bad))
	ground.global_transform = was
	(u["node"] as Node).queue_free()
	await physics_frame


func _plant() -> void:
	var u: Dictionary = await _stand("windmill", 11)
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(12, 3, 0.3)
	cs.shape = bx
	wall.add_child(cs)
	root.add_child(wall)
	wall.position = Vector3(0, 1.5, PoiBody.half_of("windmill").y + 1.0)
	await _put(Vector3(PoiBody.spot_of("windmill").x, 0.1, PoiBody.half_of("windmill").y + 6.0))
	var left := await _go(Vector3(PoiBody.spot_of("windmill").x, 0, PoiBody.spot_of("windmill").y))
	_gate("PW5", left > 1.0, "planted: a wall across the way in is told", "%.1f m short" % left)
	wall.queue_free()
	(u["node"] as Node).queue_free()


## PW8's fault: a slab a man's chest over the land, as the toll bridge's way was: he comes down and not up again.
func _plant_island() -> void:
	var isle := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(2.5, 0.3, 8.0)
	cs.shape = bx
	isle.add_child(cs)
	root.add_child(isle)
	isle.position = Vector3(0.0, 0.95, 4.0)
	await physics_frame
	var shut := await _sides(0.0, 1.0, 7.0, 1.1)
	_gate("PW8", shut.size() == 2, "planted: a way that is an island is told", ", ".join(shut))
	isle.queue_free()
