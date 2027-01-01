extends SceneTree
## What of a stone, a log, a cactus or a shrub stops a man (Fine.solids, VoxelFloraBank.boxes_for): what is drawn solid, and nothing else.
##   PB1  every kind that is no tree and has a body: level rays from eight sides, 0.3 and 1.0 m up, across its whole width: where one
##        meets the body, drawn stone or wood is at most 0.15 m away
##   PB2  and the other way: a ray that meets a drawn stone at that height is stopped, 97 in 100 at least
##   PB3  a shrub of leaves and canes has no body
##   PB4  planted: yesterday's box of a fallen trunk (one over every frond and twig) fails PB1
##   PB5  a fallen trunk is no higher than it is drawn, and a man who jumps over it from the front lands behind it
##   PB6  nobody is caught: who has walked at a stone, a cactus or a log for three seconds, from eight sides, gets away from it again,
##        whichever way, at worst with a jump; planted: a ring of posts closed round him holds him
##        (6 m high: since he pulls himself onto ledges, one of 2 m holds nobody)
##   PB7  nor under what leans over him: ninety-six walks at a prickly pear turned and set off its place each time; planted: without
##        RigActor._slip_out some of them stand there for good
## godot --headless --fixed-fps 60 --path game --script res://world/nature/tests/test_plant_bodies.gd [-- only=<kind>]

const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const FloraSet := preload("res://world/foliage/biome_flora_set.gd")
const NEAR_M := 0.15
const HEIGHTS := [0.3, 1.0]
const SOFT := ["mound", "tangle", "thicket"]

var _fails := 0
var _host := Node3D.new()


func _initialize() -> void:
	_run.call_deferred()


func _ok(good: bool, what: String) -> void:
	_fails += 0 if good else 1
	print("%s %s" % ["ok  " if good else "FAIL", what])


## The corners of what is drawn solid of a plant, three to a side.
static func _drawn(arr: Array, all: bool) -> PackedVector3Array:
	var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var ii: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var kinds: Variant = arr[Mesh.ARRAY_TEX_UV]
	var out := PackedVector3Array()
	for t in range(0, ii.size(), 3):
		if all or (kinds as PackedVector2Array)[ii[t]].y > 1.5:
			out.append_array([vv[ii[t]], vv[ii[t + 1]], vv[ii[t + 2]]])
	return out


static func _off(p: Vector3, tris: PackedVector3Array) -> float:
	var best := INF
	for t in range(0, tris.size(), 3):
		var mid := (tris[t] + tris[t + 1] + tris[t + 2]) / 3.0
		var wide := maxf(mid.distance_to(tris[t]), maxf(mid.distance_to(tris[t + 1]), mid.distance_to(tris[t + 2])))
		if mid.distance_to(p) - wide < best:
			best = minf(best, _to_side(p, tris[t], tris[t + 1], tris[t + 2]))
	return best


static func _to_side(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> float:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-12:
		n = n.normalized()
		var q := p - n * n.dot(p - a)
		if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
			return p.distance_to(q)
	var out := INF
	for e: Array in [[a, b], [b, c], [c, a]]:
		out = minf(out, p.distance_to(Geometry3D.get_closest_point_to_segment(p, e[0], e[1])))
	return out


func _body(boxes: Array, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	for bx: Array in boxes:
		var cs := CollisionShape3D.new()
		cs.shape = Bank.shape_of(bx[1], Bank.is_round(bx), Bank.corners_of(bx))
		cs.transform = Transform3D(Bank.lie_of(bx), bx[0])
		b.add_child(cs)
	b.position = at
	_host.add_child(b)
	return b


## [rays that met the body, the furthest any met it from the drawn solid, rays that met a drawn solid, of those the ones not stopped]
func _ask(boxes: Array, tris: PackedVector3Array) -> Array:
	var body := _body(boxes, Vector3.ZERO)
	await physics_frame
	await physics_frame
	var space := _host.get_world_3d().direct_space_state
	var tm := TriangleMesh.new()
	tm.create_from_faces(tris)
	var out := [0, 0.0, 0, 0, Vector3.ZERO]
	for h: float in HEIGHTS:
		for a8 in 8:
			var way := Vector3(sin(a8 * TAU / 8.0), 0, cos(a8 * TAU / 8.0))
			for k in range(-30, 31):
				var from := way.cross(Vector3.UP) * (float(k) * 0.1) - way * 8.0 + Vector3(0, h, 0)
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + way * 16.0, 1))
				if not hit.is_empty():
					out[0] += 1
					var off := _off(hit.position, tris)
					if off > float(out[1]):
						out[1] = off
						out[4] = hit.position
				var seen := tm.intersect_segment(from, from + way * 16.0)
				if not seen.is_empty():
					out[2] += 1
					out[3] += 1 if hit.is_empty() else 0
	body.free()
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	root.add_child(_host)
	var only := ""
	for a in OS.get_cmdline_user_args():
		only = a.trim_prefix("only=") if a.begins_with("only=") else only
	var lands := FloraSet.new()
	var bank := Bank.new()
	bank.start()
	bank.finish(null)
	var kinds: Array[String] = []
	for v: String in lands.variants:
		if lands.is_solid(v) and (not lands.is_tree(v) or String((lands.variants[v] as Dictionary)["form"]) == "ice"):
			kinds.append(v)
	lands.start(kinds, null)
	lands.ensure()
	for v: String in ["thicket", "rocks", "deadfall"]:
		kinds.append(v)
	var form_of := func(v: String) -> String: return String((lands.variants[v] if lands.variants.has(v) else Bank.fine_spec(v))["form"])
	var soft: Array[String] = []
	var wide: Array[String] = []
	var holes: Array[String] = []
	var none: Array[String] = []
	var n := 0
	var most := 0
	for v in kinds:
		if only != "" and v != only:
			continue
		var form: String = form_of.call(v)
		var src: Variant = bank if bank.boxes.has(v) else lands
		var bl: Array = src.boxes[v]
		if form in SOFT:
			if not bl.is_empty():
				soft.append(v)
			continue
		var arr: Array = src.arrays.get(v + "@near", src.arrays[v])
		var fine := Bank.Fine.knows(form)
		var got: Array = await _ask(bl, _drawn(arr, not fine or form in ["paddles", "rosette"]))
		n += 1
		most = maxi(most, bl.size())
		print("     %-16s %-9s %2d bodies: %3d rays meet them, at most %.2f m from what is drawn %s; of %3d that meet what is drawn %d go through" % [v, form, bl.size(), got[0], got[1], (got[4] as Vector3).snappedf(0.01), got[2], got[3]])
		if bl.is_empty() or int(got[0]) == 0:
			none.append(v)
		if float(got[1]) > NEAR_M:
			wide.append("%s %.2f" % [v, got[1]])
		if form in ["rounded", "tor", "rocks", "bedded", "hoodoo"] and int(got[3]) * 100 > int(got[2]) * 3:
			holes.append("%s %d of %d" % [v, got[3], got[2]])
	_ok(n > 0 and none.is_empty(), "PB1 %d kinds of stone, wood and cactus have a body (%d pieces at most); none: %s" % [n, most, none])
	_ok(wide.is_empty(), "PB1 no body reaches more than %.2f m past what is drawn solid: %s" % [NEAR_M, wide])
	_ok(holes.is_empty(), "PB2 who runs at a drawn stone is stopped by it: %s" % [holes])
	_ok(soft.is_empty(), "PB3 leaves and canes stop nobody: %s" % [soft])
	var log_arr: Array = bank.arrays["deadfall@near"]
	var old: Array = await _ask(Bank.boxes_of(bank.arrays["deadfall"], 5), _drawn(log_arr, false))
	_ok(float(old[1]) > NEAR_M * 2.0, "PB4 yesterday's box of a fallen trunk is caught: %.2f m from the wood" % old[1])
	await _over(bank)
	await _away(only, kinds, form_of, bank, lands)
	print("PLANT BODIES %s, %d fails" % ["PASS" if _fails == 0 else "FAIL", _fails])
	quit(1 if _fails > 0 else 0)


func _over(bank: Bank) -> void:
	var top := 0.0
	for bx: Array in bank.boxes["deadfall"]:
		top = maxf(top, (bx[0] as Vector3).y + (bx[1] as Vector3).y * 0.5)
	_ok(top > 0.2 and top < 0.55, "PB5 the log's body is %.2f m high" % top)
	PlayerController._ensure_actions()
	var at := Vector3(0, 0, 40)
	var floor_b := _body([[Vector3(0, -0.5, 0), Vector3(20, 1, 20)]], at)
	var trunk := _body(bank.boxes["deadfall"], at)
	var mat := StandardMaterial3D.new()
	await physics_frame
	await physics_frame
	for jump: bool in [false, true]:
		var p := RigWorld.spawn_player(_host, at + Vector3(0, 0.02, 2.0), 0.0, mat, mat)
		for _i in 20:
			await physics_frame
		p.cam_yaw = 0.0
		Input.action_press(&"move_forward")
		var over := false
		var most := 0.0
		for f in 150:
			var z := p.actor.global_position.z - at.z
			most = maxf(most, p.actor.global_position.y)
			if jump and z < 1.1 and z > 0.0 and p.actor.is_on_floor():
				Input.action_press(&"jump")
			else:
				Input.action_release(&"jump")
			await physics_frame
			if z < -1.0 and p.actor.is_on_floor() and p.actor.global_position.y < 0.1:
				over = true
				break
		Input.action_release(&"move_forward")
		Input.action_release(&"jump")
		if jump:
			_ok(over, "PB5 he jumps over it and stands behind it: %s (highest %.2f m)" % [over, most])
		else:
			print("     walking at it without a jump he is over it: %s (highest %.2f m)" % [over, most])
		p.free()
		await physics_frame
	floor_b.free()
	trunk.free()


const SIDES := 8


## Every kind from eight sides, each with a man of its own, side by side: the move key moves them all.
func _away(only: String, kinds: Array[String], form_of: Callable, bank: Bank, lands: FloraSet) -> void:
	var of := kinds.filter(func(v: String) -> bool: return (only == "" or v == only) and not form_of.call(v) in SOFT)
	var stood: Array[Node3D] = []
	var ats: Array[Vector3] = []
	for i in of.size() * SIDES:
		var v := String(of[i / SIDES])
		var at := Vector3(float(posmod(i, 16)) * 14.0, 0, 80.0 + float(i / 16) * 14.0)
		ats.append(at)
		stood.append(_body((bank if bank.boxes.has(v) else lands).boxes[v], at))
		stood.append(_body([[Vector3(0, -0.5, 0), Vector3(14, 1, 14)]], at))
	var got := await _in_and_out(ats, false)
	var held: Array[String] = []
	var leapt: Array[String] = []
	for i in ats.size():
		var name_ := "%s from side %d" % [of[i / SIDES], posmod(i, SIDES)]
		if got[i] < 0:
			held.append(name_)
		elif got[i] > 3:
			leapt.append(name_)
	_ok(not of.is_empty() and held.is_empty(), "PB6 of %d walks at them none ends held fast: %s (only with a jump: %s)" % [ats.size(), held, leapt])
	await _under(lands)
	var caught := await _in_and_out(ats.slice(0, 1), true)
	_ok(caught[0] < 0, "PB6 planted: one shut in is seen to be held (%d)" % caught[0])
	for b in stood:
		b.free()


func _under(lands: FloraSet) -> void:
	var stood: Array[Node3D] = []
	var ats: Array[Vector3] = []
	for i in 96:
		var at := Vector3(float(posmod(i, 16)) * 14.0, 0, 300.0 + floorf(float(i) / 16.0) * 14.0)
		ats.append(at)
		var b := _body(lands.boxes["prickly_pear"], at + Vector3(sin(float(i) * 2.4) * 0.25, 0, cos(float(i) * 2.4) * 0.25))
		b.rotation.y = TAU * float(i) * 0.0879
		stood.append(b)
		stood.append(_body([[Vector3(0, -0.5, 0), Vector3(14, 1, 14)]], at))
	var n := [0, 0]
	for off: int in 2:
		for g: int in await _in_and_out(ats, false, off == 1):
			n[off] += 1 if g < 0 else 0
	_ok(n[0] == 0, "PB7 of 96 walks at a prickly pear, each turned another way, %d end held fast" % n[0])
	_ok(n[1] > 0, "PB7 planted: without the finer margin %d do" % n[1])
	for b2 in stood:
		b2.free()


## Three seconds at each from its own side, then out: back, ahead, to either side, and the same with jumps. The first way that brought each
## man two metres from where he had got to, -1 for none. `shut`: posts close round him first.
func _in_and_out(ats: Array[Vector3], shut: bool, no_slip := false) -> PackedInt32Array:
	var mat := StandardMaterial3D.new()
	var men: Array[PlayerController] = []
	var yaws := PackedFloat32Array()
	var backs := PackedVector3Array()
	for i in ats.size():
		yaws.append(TAU * (float(posmod(i, SIDES)) + 0.25) / float(SIDES))
		backs.append(Vector3(sin(yaws[i]), 0, cos(yaws[i])))
		men.append(RigWorld.spawn_player(_host, ats[i] + backs[i] * 2.6 + Vector3(0, 0.02, 0), 0.0, mat, mat))
		if no_slip:
			men[i].actor.slip_look_m = 0.0
	for _i in 10:
		await physics_frame
	Input.action_press(&"move_forward")
	for _i in 180:
		for i in men.size():
			men[i].cam_yaw = yaws[i] if (men[i].actor.global_position - ats[i]).dot(backs[i]) > -2.6 else yaws[i] + PI      # past it: he turns at its far side
		await physics_frame
	Input.action_release(&"move_forward")
	var there := PackedVector3Array()
	var ring: Array[StaticBody3D] = []
	for i in men.size():
		there.append(men[i].actor.global_position)
		for k in (12 if shut else 0):
			ring.append(_body([[Vector3(0, 3, 0), Vector3(0.5, 6, 0.5)]], there[i] + Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0))))
	var out := PackedInt32Array()
	out.resize(men.size())
	out.fill(-1)
	Input.action_press(&"move_forward")
	for way in 8:
		for f in 100:
			if way > 3 and posmod(f, 40) == 5:
				Input.action_press(&"jump")
			elif posmod(f, 40) == 10:
				Input.action_release(&"jump")
			for i in men.size():
				if out[i] >= 0:
					continue
				men[i].cam_yaw = yaws[i] + (PI if (there[i] - ats[i]).dot(backs[i]) > 0.0 else 0.0) + [0.0, PI, PI * 0.5, -PI * 0.5][posmod(way, 4)]
				var p := men[i].actor.global_position
				if Vector2(p.x - there[i].x, p.z - there[i].z).length() >= 2.0:
					out[i] = way
			await physics_frame
	Input.action_release(&"jump")
	Input.action_release(&"move_forward")
	for i in men.size():
		if out[i] < 0 and not shut:
			print("     he is held at %s of its middle, on his feet: %s" % [(men[i].actor.global_position - ats[i]).snappedf(0.01), men[i].actor.is_on_floor()])
		men[i].free()
	for b in ring:
		b.free()
	await physics_frame
	return out
