extends "res://tests/wild/test_place_bodies_walk.gd"
## Lane DG, the places that bring a floor of their own, on ground that falls as the open country's does: the hero's own body, by
## his keys, at a run, from before the place to its things and into its room, as Y's test_place_bodies_stand.gd does it in the
## living country (its spot, its hooks `way` in their order, `inside`; four tries). No country is loaded: a few seconds a place.
##   ST1  into its room (hook `inside`): within 1.3 m of it and 0.6 m of its height
##   ST2  to each thing of its card, within the key's reach (1.2 m, 2.2 m up or down), straight or by the hooks `way`
##   ST3  every hook `way` and `inside` has a floor under it and room over it
##   ST4  planted: a place grown as if its ground were level is told on the same ground
##   ST5  its budgets hold on such ground too (triangles near and far, walls: six tenths more than on level ground; places of a dump which the country itself calls unfit are only told)
##   ST6  what is done at each of its things is seen there too
## Run: godot --headless --fixed-fps 60 --path game --script res://world/pois/bodies/dg/tests/test_dg_bodies_steep.gd
##      [-- kinds=hillfort say=1 seeds=5,11] [file=<dump of real ground> least=<fall in metres> most=<places>]

const KINDS: Array[String] = ["cliff_dwellings", "hillfort", "bandit_camp"]
const MORE := 1.6
const N := 121
## Metres over the middle, by (x, z) of the body. As steep as PoiBody.site lets a place lie.
const LANDS_OF := ["down_front", "down_back", "side", "hollow", "aslant"]


static func ground_of(what: String, x: float, z: float) -> float:
	match what:
		"down_front": return -0.15 * z
		"down_back": return 0.15 * z
		"side": return 0.14 * x
		"hollow": return 0.006 * x * x + (0.01 * z * z if z > 0.0 else 0.004 * z * z)
		"aslant": return -0.075 * z - 0.085 * x + 0.4 * sin(x * 0.35) * sin(z * 0.3)
	return 0.0


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	PlayerController._ensure_actions()
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	say = a.has("say")
	var only := String(a.get("kinds", ",".join(KINDS))).split(",", false)
	PoiBody.warm()
	ground = StaticBody3D.new()
	root.add_child(ground)
	var land := Node3D.new()
	root.add_child(land)
	var mat := StandardMaterial3D.new()
	P = RigWorld.spawn_player(land, Vector3(0, 0.1, 60), PI, mat, mat)
	A = P.actor
	if a.has("file"):
		var f := FileAccess.open(String(a["file"]), FileAccess.READ)
		var rows: Array = f.get_var()
		var least := float(a.get("least", "2.5"))
		for kind in only:
			var got := rows.filter(func(r: Dictionary) -> bool: return String(r["kind"]) == kind and (float(r["lie"]["fall"]) >= least or String(r["row"]["poi"]) == kind))
			if a.has("near"):
				var to := Vector2(float(String(a["near"]).get_slice(",", 0)), float(String(a["near"]).get_slice(",", 1)))
				got.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return Vector2(p["row"]["pos"].x, p["row"]["pos"].z).distance_to(to) < Vector2(q["row"]["pos"].x, q["row"]["pos"].z).distance_to(to))
			var every := maxi(got.size() / int(a.get("most", "8")), 1)
			for i in mini(int(a.get("most", "8")), got.size()):
				var r: Dictionary = got[i * every if not a.has("near") else i]
				var at3: Vector3 = r["row"]["pos"]
				var at := PoiBody.turn(Vector2(at3.x, at3.z) - (r["lie"]["mid"] as Vector2), -float(r["lie"]["yaw"]))
				await _place(kind, hash([String(r["row"]["id"]), 5]) & 0xFFFFF, r["fine"], at, "%s fall %.1f%s" % [Vector2(at3.x, at3.z).round(), r["lie"]["fall"], "" if r["lie"]["clear"] else " unclear"])
	else:
		for kind in only:
			for q in LANDS_OF.size():
				for sd: String in String(a.get("seeds", str(11 + q * 101))).split(","):
					var fine := _fine(LANDS_OF[q], kind)
					# He comes to a spot that lies a few steps beside the body's own, as PoiBody.site may lay it.
					var at: Vector2 = PoiBody.spot_of(kind) + [Vector2.ZERO, Vector2(PoiBody.SHIFT_M, 0), Vector2(0, PoiBody.SHIFT_M), Vector2(-4, 4), Vector2.ZERO][q]
					await _place(kind, int(sd), fine, at, "%s %s" % [LANDS_OF[q], sd])
			await _planted_level(kind)
	print("test_dg_bodies_steep: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


## The land round a body in half metres, less its floor.
static func _fine(what: String, kind: String) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for j in N:
		for i in N:
			out.append(ground_of(what, float(i - N / 2) * 0.5, float(j - N / 2) * 0.5))
	if String(PoiBody.row(kind).get("lay", "level")) == "level":
		var h := PoiBody.half_of(kind)
		var hs := PackedFloat32Array()
		for j in 5:
			for i in 5:
				hs.append(at_fine(out, (float(i) * 0.5 - 1.0) * h.x, (float(j) * 0.5 - 1.0) * h.y))
		var y := PoiBody.floor_of(hs)
		for q in out.size():
			out[q] -= y
	return out


static func at_fine(g: PackedFloat32Array, x: float, z: float) -> float:
	var u := clampf(x * 2.0 + float(N / 2), 0.0, float(N) - 1.001)
	var v := clampf(z * 2.0 + float(N / 2), 0.0, float(N) - 1.001)
	var i := int(u)
	var j := int(v)
	return lerpf(lerpf(g[j * N + i], g[j * N + i + 1], u - i), lerpf(g[(j + 1) * N + i], g[(j + 1) * N + i + 1], u - i), v - j)


func _lay(g: PackedFloat32Array) -> void:
	for ch in ground.get_children():
		ch.free()
	var f := PackedVector3Array()
	for j in N - 1:
		for i in N - 1:
			var p := [Vector3(i, 0, j), Vector3(i + 1, 0, j), Vector3(i, 0, j + 1), Vector3(i + 1, 0, j + 1)].map(func(q: Vector3) -> Vector3: return Vector3((q.x - N / 2) * 0.5, g[int(q.z) * N + int(q.x)], (q.z - N / 2) * 0.5))
			f.append_array([p[0], p[1], p[2], p[1], p[3], p[2]])
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(f)
	sh.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = sh
	ground.add_child(cs)


## By the keys at a run, as the players of the living country go (pr_play_hands.gd, walk_keys).
func _run_to(to: Vector3, stop: float, secs := 12.0) -> float:
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var best := INF
	var since := 0
	var left := INF
	for f in int(secs * 60.0):
		var p := A.global_position
		left = Vector2(to.x - p.x, to.z - p.z).length()
		if left <= stop:
			break
		since += 1
		if left < best - 0.5:
			best = left
			since = 0
		if since > 150:
			break
		P.cam_yaw = atan2(-(to.x - p.x), -(to.z - p.z))
		await physics_frame
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	for i in 4:
		await physics_frame
	if say:
		print("    to %s: %.2f left, at %s" % [to.snappedf(0.01), left, A.global_position.snappedf(0.01)])
	return left


func _off(to: Vector3) -> Vector2:
	var q := A.global_position
	return Vector2(Vector2(q.x - to.x, q.z - to.z).length(), absf(q.y - to.y))


## What lies before him on the straight way, voxel by voxel: the land and the highest thing under his head, over the floor.
func _told_line(made: Dictionary, a: Vector3, b: Vector3) -> void:
	var c: PoiCanvas = made["canvas"]
	var out: Array[String] = []
	for t in 24:
		var p := a + (b - a).slide(Vector3.UP).normalized() * float(t) * 0.125
		var i := c.vi(p.x)
		var k := c.vk(p.z)
		var y := c.vy(a.y) + 13
		while y > 0 and c.vol.get_voxel(i, y, k) == 0:
			y -= 1
		out.append("%d/%d" % [(made["land"][i + k * c.sx] if i >= 0 and k >= 0 and i < c.sx and k < c.sz else c.gy) - c.gy, y + 1 - c.gy])
	print("    he stands at layer %d; land/top before him: %s" % [c.vy(a.y) - c.gy, " ".join(out)])


func _judge(id: String, tag: String, kind: String, ok: bool, what: String, detail: String) -> void:
	if tag.ends_with("unclear") and not ok:
		print("NOTE %s %s %s: not %s, where the country found no fitting ground  [%s]" % [id, kind, tag, what, detail])
	else:
		_gate("%s %s %s" % [id, kind, tag], ok, what, detail)


func _place(kind: String, seed_v: int, g: PackedFloat32Array, at2: Vector2, tag: String, blind := false) -> bool:
	_lay(g)
	var more := {} if blind else {"relief": PoiBody.relief(kind, Vector2.ZERO, 0.0, 0.0, func(x: float, z: float) -> float: return at_fine(g, x, z))}
	more["state"] = ["intact", "ruined", "abandoned", "occupied"][seed_v % 4]
	more["keep_canvas"] = true
	var made := PoiBody.make(PoiBody.spec_of(kind, seed_v, "temperate_meadow", "hearthfolk", more), not blind)
	var u := PoiBodyStand.build(made, false, null, null, 100.0)
	root.add_child(u["node"])
	(u["node"] as Node3D).position.y = PoiBodyStand.LIFT_M
	await physics_frame
	var at := Vector3(at2.x, 0.0, at2.y)
	var from := at2 + (Vector2(0.0, 28.0) - at2).limit_length(26.0)
	await _put(Vector3(from.x, at_fine(g, from.x, from.y) + 0.3, from.y))
	await _run_to(at, 3.0, 20.0)
	var ways := _hooks(made, "way")
	var ins := _hooks(made, "inside")
	var ok := true
	var bad: Array[String] = []
	for h: Dictionary in _hooks(made, "act"):
		var hp: Vector3 = h["pos"]
		await _run_to(hp, 0.7, 20.0)
		if _off(hp).x > 1.2 or _off(hp).y >= 2.2:
			await _run_to(at, 0.6, 15.0)
			await _run_to(hp, 0.7, 20.0)
		if _off(hp).x > 1.2 or _off(hp).y >= 2.2:
			await _run_to(at, 0.6, 15.0)
			for w: Dictionary in ways:
				await _run_to(w["pos"], 0.5)
				if Vector2(w["pos"].x - hp.x, w["pos"].z - hp.z).length() < 2.5 and absf(w["pos"].y - hp.y) < 0.8:
					break
			await _run_to(hp, 0.7, 20.0)
		if _off(hp).x > 1.2 or _off(hp).y >= 2.2:
			if say:
				_told_line(made, A.global_position, hp)
			bad.append("%s at %s, he at %s" % [h["kind"], hp.snappedf(0.1), A.global_position.snappedf(0.1)])
	ok = bad.is_empty()
	if not blind:
		_judge("ST2", tag, kind, bad.is_empty(), "to its things", ", ".join(bad))
	await _run_to(at, 3.0, 20.0)
	var tries := 0
	var to: Vector3 = ins[0]["pos"]
	while tries < 4 and (_off(to).x > 1.2 or _off(to).y > 0.6 or tries == 0):
		tries += 1
		await _run_to(at, 0.6, 15.0)
		for w: Dictionary in ways:
			await _run_to(w["pos"], 0.5)
		await _run_to(to, 0.8)
	var isin := _off(to).x <= 1.3 and _off(to).y <= 0.6
	ok = ok and isin
	if blind:                                                    # asked as ST3 asks, of the ground that is there
		var c0: PoiCanvas = made["canvas"]
		var land := PackedInt32Array()
		land.resize(c0.sx * c0.sz)
		for k in c0.sz:
			for i in c0.sx:
				land[i + k * c0.sx] = clampi(c0.gy + int(roundf(at_fine(g, float(i - c0.cx) * PoiCanvas.S, float(k - c0.cz) * PoiCanvas.S) * PoiCanvas.INV)), 2, c0.sy - 4)
		for h: Dictionary in ways + ins:
			var q0: Vector3 = h["pos"]
			var y0 := T.stands(c0, land, q0.x, q0.z, q0.y)
			ok = ok and y0 != INF and absf(y0 - q0.y) <= 0.4
	if not blind:
		_judge("ST1", tag, kind, isin, "into its room", "at %s, its inside at %s, tries %d" % [A.global_position.snappedf(0.1), to.snappedf(0.1), tries])
		var shut: Array[String] = []
		for h: Dictionary in ways + ins:
			var q: Vector3 = h["pos"]
			var y := T.stands(made["canvas"], made["land"], q.x, q.z, q.y)
			if y == INF or absf(y - q.y) > 0.4:
				if say:
					var c: PoiCanvas = made["canvas"]
					print("    column at %s, land %d, floor %d: %s" % [q, made["land"][c.vi(q.x) + c.vk(q.z) * c.sx] - c.gy, c.gy, range(-20, 40).map(func(t: int) -> int: return c.vol.get_voxel(c.vi(q.x), clampi(c.gy + t, 0, c.sy - 1), c.vk(q.z)))])
				shut.append("%s %s: %s" % [h["kind"], q.snappedf(0.1), y])
		_judge("ST3", tag, kind, shut.is_empty(), "its way has a floor and room", ", ".join(shut))
		var near := T.tris(made["mesh"])
		var far := T.tris(made["far"])
		for p: Dictionary in made["parts"]:
			near += T.tris(p["mesh"])
			far += T.tris(p["far"])
		var walls := (made["faces"] as PackedVector3Array).size() / 3
		_judge("ST5", tag, kind, near <= T.NEAR_TRIS * MORE and far <= T.FAR_TRIS * MORE and walls <= T.WALL_TRIS * MORE, "its budgets hold", "near %d far %d walls %d, %.0f ms" % [near, far, walls, made["ms"]])
		var unseen: Array[String] = []
		for h: Dictionary in _hooks(made, "act"):
			var told := more.duplicate()
			told["marks"] = {"did": {String(h["kind"]).get_slice(":", 1): 0}}
			if PoiBody.make(PoiBody.spec_of(kind, seed_v, "temperate_meadow", "hearthfolk", told), false)["vdigest"] == made["vdigest"]:
				unseen.append(String(h["kind"]))
		_judge("ST6", tag, kind, unseen.is_empty(), "what is done there is seen", ", ".join(unseen))
	(u["node"] as Node).queue_free()
	await physics_frame
	return ok


const T := preload("res://tests/wild/test_place_bodies.gd")


func _planted_level(kind: String) -> void:
	# (On the hills he has just been over: a skin without stairs lets him up on some of them all the same.)
	var ok := true
	for q in range(LANDS_OF.size() - 1, -1, -1):
		ok = ok and await _place(kind, 11, _fine(LANDS_OF[q], kind), PoiBody.spot_of(kind), "planted", true)
		if not ok:
			break
	_gate("ST4 " + kind, not ok, "planted: one that does not know its ground is told")
