extends SceneTree
## The mouths of the dungeons (SiteMouths) walked by the hero's own body, by his keys and in the real physics, each on a flat land
## with the cut the region makes under its stair (the voxels of a stair may look right and hold him all the same).
##   MW1  from four metres before the mouth to the foot of the way in, on its floor
##   MW2  and up again to the mouth
##   MW4  by the forward key alone, and never held up: at no place does he stand still for longer than HELD_S
##   MW5  no rise or drop of the way is higher than he walks up by himself (SiteMouths.steps), one piece of every kind, band and variant
##   MW6  every material a recipe names is there: one that no palette has comes out as plain stone, and nothing else tells
##   MW7  where the hill is the land's own ground (MouthGround): over it from behind to above the way in, on its skin and never under it;
##        down at the door he is under the hill and not taken for one who is buried in it
##   MW3  planted: land left uncut over a stair, a wall across the way and a piece without its sills are told
## godot --headless --fixed-fps 60 --path game --script res://world/dungeons/db/tests/test_db_mouths_walk.gd [-- ids=mine_adit,... n=2 look=2 say=1]
## look=1 the fronts of the journeys of before, look=2 the later ones (those recipes that have one); both when none is said.
## (After Y's test_place_bodies_walk.)

const CASES := [["hold", 1], ["delve", 3], ["den", 1], ["deep_delve", 6]]

const HELD_S := 0.4                    # a hero stopped at a step stands still; one who only slows down does not

var held := 0                          # the longest he stood still on the way, in physics frames
var held_at := Vector3.ZERO
var checks := 0
var fails := 0
var P: PlayerController
var A: RigActor
var say := false
static var look := 1
var hill: OwnGround                    # of the piece that stands
var hills := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(ok: bool, label: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, "" if detail == "" or ok else " -- " + detail])


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	PlayerController._ensure_actions()
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	say = a.has("say")
	var only := String(a.get("ids", "")).split(",", false)
	var n := int(a.get("n", 2))
	var looks: Array = [1, 2] if not a.has("look") else [int(a.look)]
	var land := Node3D.new()
	root.add_child(land)
	var mat := StandardMaterial3D.new()
	P = RigWorld.spawn_player(land, Vector3(0, 0.3, 60), PI, mat, mat)
	A = P.actor
	var eids: Array = (SiteDungeonEntrance.data().entrances as Dictionary).keys()
	eids.sort()
	var kept := {}
	for i in eids.size():
		var eid := String(eids[i])
		if not only.is_empty() and not only.has(eid):
			continue
		for jl in n * looks.size():
			var j := jl % n
			look = looks[jl / n]
			var c: Array = CASES[(i + j) % CASES.size()]
			var piece := _piece(eid, String(c[0]), int(c[1]), j)
			if look > 1 and not (SiteDungeonEntrance.data().entrances[eid] as Dictionary).has("later") and not SiteMouths.prefab(piece).has("hill"):
				continue
			var stood := await _stand(piece)
			var why := await _walk(piece)
			_ok(why == "", "MW %s %s %d: down to its door and out again" % [eid, c[0], c[1]] + (", the later look" if look > 1 else ""), why)
			_ok(why != "" or held <= int(HELD_S * 60.0), "MW4 %s %s %d: never held up" % [eid, c[0], c[1]], "%.1f s at %s" % [held / 60.0, held_at.snappedf(0.01)])
			if kept.is_empty() and float((piece.door as Vector3).y) < -1.5 and why == "":
				kept = piece
			if hill != null:
				hills += 1
				var over := await _over(piece)
				_ok(over == "", "MW7 %s %s %d: over its hill, and under it at the door" % [eid, c[0], c[1]], over)
				if hills == 1:
					var whole := hill.hollow
					hill.hollow = PackedFloat32Array()
					_ok(await _over(piece) != "", "MW3 planted: a hill that knows of no passage under it is told")
					hill.hollow = whole
				OwnGround.lift("mouth")
			stood.queue_free()
			await physics_frame
	var high: Array = []
	var proud := 0
	var lost := {}
	for lk in eids.size() * looks.size():
		var eid := String(eids[lk % eids.size()])
		look = looks[lk / eids.size()]
		if look > 1 and not (SiteDungeonEntrance.data().entrances[eid] as Dictionary).has("later"):
			continue
		if not only.is_empty() and not only.has(eid):
			continue
		for c: Array in CASES:
			for j in SiteMouths.KS:
				var b := SiteMouths.grow(_piece(eid, String(c[0]), int(c[1]), j)["spec"])
				for g: String in b.lost:
					lost["%s: %s" % [eid, g]] = true
				var dug := SiteMouths.strip(b, false)
				proud += SiteMouths.steps(b, dug).size()
				SiteMouths.lay_sills(b, dug)
				for st: Array in SiteMouths.steps(b, dug):
					high.append("%s %s %d/%d %s" % [eid, c[0], c[1], j, st])
	look = looks[0]
	_ok(high.is_empty(), "MW5 every step of a way in is one he walks up (%d were higher before their sills)" % proud, "%d: %s" % [high.size(), high.slice(0, 6)])
	_ok(lost.is_empty(), "MW6 every material of every mouth is there", str(lost.keys()))
	var bare_rec: Dictionary = SiteDungeonEntrance.data().duplicate(true)
	((bare_rec.entrances as Dictionary)["ice_mouth"]["materials"] as Dictionary)["rock"] = "no_such_ice"
	_ok((SiteDungeonEntrance.build({entrance_piece = "ice_mouth", seed = 5, tier = 1, family = "cold", size = "hold", era_layers = []}, bare_rec).lost as Array).has("no_such_ice"), "MW3 planted: a material no palette has is told")
	_ok(proud > 0 or not only.is_empty(), "MW3 planted: pieces without their sills are told")
	if not kept.is_empty():
		var bare := await _stand(kept, true)
		_ok(await _walk(kept) != "", "MW3 planted: land left uncut over the stair of %s is told" % String(kept.type).get_slice("/", 0))
		bare.queue_free()
		var shut := await _stand(kept)
		_box(shut, Vector3(0, 1.0, float(kept.mouth_m) + 1.0), Vector3(14, 4, 0.3))
		_ok(await _walk(kept) != "", "MW3 planted: a wall across the way is told")
		shut.queue_free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [checks - fails, checks, fails])
	quit(0 if fails == 0 else 1)


static func _piece(eid: String, band: String, tier: int, j: int) -> Dictionary:
	# the site's seed that gives variant j: the table's own rule
	for s in range(1, 200):
		var p := SiteMouths.piece({"seed": s}, {"entrance": eid, "size": band, "tier": tier, "family": ["temperate", "cold", "arid"][j % 3], "culture": ["", "imperial"][j % 2]}, look)
		if not p.is_empty() and int(p.seed) == SiteMouths.seed_of(eid, band, tier, j % SiteMouths.KS):
			return p
	return {}


static func _box(body: Node, at: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	body.add_child(cs)
	cs.position = at


## The piece on its land: the ground a plain with the cut in it, as the region's pads lay it (the cut's edge half a metre out).
func _stand(piece: Dictionary, uncut := false) -> StaticBody3D:
	var body := StaticBody3D.new()
	var pf := SiteMouths.prefab(piece)
	var col: PackedVector3Array = pf["col"]
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(col)
	sh.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = sh
	body.add_child(cs)
	hill = null
	if pf.has("hill"):
		hill = MouthGround.shape(pf["hill"], Transform3D.IDENTITY, int(piece.seed), func(_x: float, _z: float) -> float: return 0.0, 0)
	if hill != null:
		OwnGround.lay("mouth", hill)
		var hs := ConcavePolygonShape3D.new()
		hs.set_faces(hill.faces())
		hs.backface_collision = true
		var hc := CollisionShape3D.new()
		hc.shape = hs
		body.add_child(hc)
	var g: Rect2 = piece.dug
	if g.has_area() and not uncut:
		g = g.grow(0.5)
		var far := 40.0
		_box(body, Vector3((g.position.x - far) * 0.5, -1.0, 0), Vector3(far + g.position.x, 2, far * 2.0))
		_box(body, Vector3((g.end.x + far) * 0.5, -1.0, 0), Vector3(far - g.end.x, 2, far * 2.0))
		_box(body, Vector3(g.get_center().x, -1.0, (g.position.y - far) * 0.5), Vector3(g.size.x, 2, far + g.position.y))
		_box(body, Vector3(g.get_center().x, -1.0, (g.end.y + far) * 0.5), Vector3(g.size.x, 2, far - g.end.y))
		_box(body, Vector3(g.get_center().x, -float(piece.depth_m) - 1.0, g.get_center().y), Vector3(g.size.x, 2, g.size.y))
	else:
		_box(body, Vector3(0, -1, 0), Vector3(80, 2, 80))
	root.add_child(body)
	for _i in 3:
		await physics_frame
	return body


func _put(at: Vector3) -> void:
	A.global_position = at
	A.velocity = Vector3.ZERO
	A.reset_physics_interpolation()
	for i in 10:
		await physics_frame


## By the forward key toward (x, z) until within `stop` or he comes no nearer; how far he is from it then.
func _go(to: Vector3, stop: float, secs := 14.0) -> float:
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
			if since > held:
				held = since
				held_at = p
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


## From behind the hill up to where it lies over the way in, by the forward key; then down at the door: who is under it is told apart.
func _over(piece: Dictionary) -> String:
	var door: Vector3 = piece.door
	var z0 := hill.z0
	while z0 < door.z and hill.local_y(0.0, z0) <= OwnGround.GONE:
		z0 += 0.25
	await _put(Vector3(0, maxf(hill.local_y(0.0, z0), 0.0) + 0.3, z0 - 1.5))
	var to := Vector3(0, 0, minf(door.z, hill.z0 + hill.nz * OwnGround.CELL))
	while to.z > z0 + 1.0 and hill.local_y(0.0, to.z) <= OwnGround.GONE:
		to.z -= 0.25
	var left := await _go(to, 0.6)
	var at := A.global_position
	if left > maxf(0.9, (to.z - z0) * 0.4):         # (a kerb stone or a tree of the hill may stand in the straight way)
		return "%.2f m short of above the door, at %s" % [left, at.snappedf(0.01)]
	if at.y < hill.local_y(at.x, at.z) - 0.35:     # (on the rock in it he stands higher)
		return "he stands at %.2f, the hill at %.2f" % [at.y, hill.local_y(at.x, at.z)]
	if OwnGround.under_at(at):
		return "on top of it he is taken for one under it"
	await _put(door + Vector3(0, 0.2, 0))
	at = A.global_position
	if OwnGround.y_at(at.x, at.z) > at.y + 1.0 and not OwnGround.under_at(at):
		return "at the door, %s, he is taken for one buried in the hill" % at.snappedf(0.01)
	return ""


func _walk(piece: Dictionary) -> String:
	var door: Vector3 = piece.door
	held = 0
	var m := Vector3(0, 0, float(piece.mouth_m))
	await _put(m + Vector3(0, 0.3, 4.0))
	var left := await _go(door, 0.5)
	if left > 0.6:
		return "in: %.2f m short, at %s (the door %s)" % [left, A.global_position.snappedf(0.01), door.snappedf(0.01)]
	if absf(A.global_position.y - door.y) > 0.5:
		return "in: he stands at %.2f, its floor is at %.2f" % [A.global_position.y, door.y]
	left = await _go(m, 0.5)
	if left > 0.6 or absf(A.global_position.y) > 0.4:
		return "out: %.2f m short, at %s" % [left, A.global_position.snappedf(0.01)]
	return ""
