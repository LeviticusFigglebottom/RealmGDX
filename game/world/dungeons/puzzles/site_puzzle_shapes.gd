class_name SitePuzzleShapes
extends RefCounted
## What moves of a puzzle worked by hand: the bells, flames, weights, mirrors, rings, levers and slabs, their shapes and where
## each stands for a state. The shapes are cut on the level's worker (`warm`, in ValleySiteDungeons.prepare) and only hung up
## on the main thread. Finer than the walls (F, 1/32 m). SitePuzzleStage owns the nodes.

const DARK_METAL := &"iron"        # theme-lint: ok (VoxelPalette group id)
const WARM_METAL := &"brass"        # theme-lint: ok (VoxelPalette group id)
const BRIGHT := &"gold"        # theme-lint: ok (VoxelPalette group id)
const S := SitePuzzleStage.S
const F := SitePuzzleStage.F
const QUARTER := PI * 0.5
const GRAVE_RIM := 13               # how high a grave stands, in its own fine voxels


## Cuts every shape this level's puzzles need: `built.work_shapes` {key: [ArrayMesh, ...]}. Worker-safe.
static func warm(built: Dictionary, plan: Dictionary) -> void:
	var out := {}
	for w: Dictionary in built.get("works", []):
		var pz := SiteLive.puzzle_of(plan, String(w.id))
		for key: String in _keys(w, pz):
			if not out.has(key):
				out[key] = _cut(key, built.pal)
	built["work_shapes"] = out


static func _keys(w: Dictionary, pz: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var P: Dictionary = pz.params
	for p: Dictionary in w.pieces:
		out.append_array(key_of(w, pz, p))
	if not bool(w.here):
		return out
	match String(pz.model):
		"plates":
			out.append("rim:%d" % int((w.board as Dictionary).pitch))
		"pipes":
			var rot: Array = P.rot_cells
			for c in int(P.w) * int(P.h):
				if not rot.has(c):
					out.append("gutter:%d:%d" % [int((P.base as Array)[c]), int((w.board as Dictionary).pitch)])
			out.append("spout")
			out.append("mouth")
		"beam":
			out.append("lamp:%d" % int(bool((w.board as Dictionary).table)))
			out.append("crystal:%d" % int(bool((w.board as Dictionary).table)))
		"push":
			out.append("goal:%d" % int((w.board as Dictionary).pitch))
	return out


## The shapes of one thing, each "<kind>[:<what sets it apart>]".
static func key_of(w: Dictionary, pz: Dictionary, p: Dictionary) -> Array[String]:
	var P: Dictionary = pz.params
	var n := int(p.n)
	var out: Array[String] = []
	match String(p.get("shape", p.kind)):
		"frieze": out.append("flame")
		"chair": out.append("glass")
		"face": out.append("wheel:tap")
		"peg": out.append("hung:%d" % n)
		"figure": out.append("hand")
		"bell": out.append("bell:%d" % int((P.pitch as Array)[n]))
		"fire": out.append("flame")
		"weight": out.append("weight:%d" % int((P.masses as Array)[n]))
		"scale":
			out.append("arm")
			out.append("pan")
			out.append("pointer")
		"mirror": out.append("mirror:%d" % int(bool((w.board as Dictionary).table)))
		"ring": out.append("ring:%d:%d" % [int(P.positions), n])
		"dial": out.append("ring:%d:%d" % [((P.options as Array)[n] as Array).size(), 9 + n])
		"press": out.append("press")
		"niche": out.append("bones:%d" % n)
		"lock", "key": out.append("key")
		"lever": out.append("lever")
		"handle":
			out.append("lever")
			out.append("pointer")
		"plate": out.append("plate:%d:%d" % [int(p.w), int(n == int((pz.start as Array)[0]))])
		"gutter": out.append("gutter:%d:%d" % [int((P.base as Array)[int((P.rot_cells as Array)[n])]), int(p.w)])
		"statue": out.append("statue:%d" % int(bool((w.board as Dictionary).table)))
		"winch": out.append("drum")
		"tap", "gate", "plug": out.append("wheel:%s" % String(p.kind))
		"heart": out.append("bolt")
	return out


# ------------------------------------------------------------------ hanging them up

static func build(st: SitePuzzleStage, w: Dictionary, p: Dictionary) -> void:
	var pz: Dictionary = w.pz
	var keys := key_of(w, pz, p)
	if keys.is_empty() and String(p.kind) != "basin":
		return
	var host := Node3D.new()
	host.name = "%s_%s" % [String(w.id), String(p.id)]
	st.add_child(host)
	host.position = _spot(st, p.at)
	var out: Vector2i = p.out
	if out != Vector2i.ZERO:
		host.rotation.y = atan2(float(out.x), float(out.y))
	var nodes: Dictionary = w.nodes
	var high := float(p.high) * S
	if String(p.get("shape", "")) == "frieze":
		_bearers(st, w, p, host)
		return
	var at := Vector3.ZERO
	match String(p.get("shape", p.kind)):
		"chair": at = Vector3(6.0 * S, 17.0 * S, 4.0 * S)
		"face": at = Vector3(0.0, 13.0 * S, 0.08)
		"peg": at = Vector3(0.0, 21.0 * S, 0.0)
		"figure": at = Vector3(0.0, 19.0 * S, 0.16)
		"bell": at = Vector3(0.0, 28.0 * S, 0.0)
		"fire": at = Vector3(0.0, 12.0 * S, 0.0)
		"weight": at = Vector3(0.0, 9.0 * S, 0.0)
		"ring", "dial": at = Vector3(0.0, 18.0 * S, -0.04)
		"press": at = Vector3(0.0, 13.0 * S, 0.0)
		"niche": at = Vector3(-0.03, 7.0 * S, 0.0)
		"lock": at = Vector3(0.0, 12.0 * S, 0.16)
		"key": at = Vector3(0.0, 18.0 * S, -0.04)
		"lever": at = Vector3(0.0, 7.0 * S, 0.0)
		"handle": at = Vector3(0.28, 10.0 * S, 0.06)
		"winch": at = Vector3(0.0, 12.0 * S, 0.0)
		"tap", "gate", "plug": at = Vector3(0.0, (9.0 if String(p.kind) != "plug" else 5.0) * S, 0.46)
	if String(p.kind) == "scale":
		var arm := _hang(st, "arm", host, Vector3(0.0, 26.0 * S, 0.17))
		nodes["scale"] = arm
		for i in 2:
			nodes["pan%d" % i] = _hang(st, "pan", arm, Vector3(-0.94 if i == 0 else 0.94, 0.0, 0.0))
		nodes["scale_pointer"] = _hang(st, "pointer", arm, Vector3(0.0, 0.0, 0.05))
		return
	if String(p.kind) == "basin":
		nodes[String(p.id)] = _water(st, host, Vector3(18.0 * S, 1.0, 10.0 * S), Vector3(0.0, 2.0 * S, 0.0))
		return
	var n := _hang(st, keys[0], host, at)
	nodes[String(p.id)] = n
	match String(p.kind):
		"handle":
			nodes["needle"] = _hang(st, "pointer", host, Vector3(-0.12, 17.0 * S, -0.02))
		"fire":
			var lamp := OmniLight3D.new()
			lamp.light_color = Color.html(String((SitePuzzleStage.words().get("colours", {}) as Dictionary).get("fire", "ffffff")))
			lamp.light_energy = 1.6
			lamp.omni_range = 6.5
			lamp.position = Vector3(0.0, high + 0.35, 0.1)
			host.add_child(lamp)
			nodes["%s_lamp" % String(p.id)] = lamp
		"gutter":
			_wet(st, w, p, n, int((((pz.params as Dictionary).base) as Array)[int((pz.params.rot_cells as Array)[int(p.n)])]), int((pz.params.rot_cells as Array)[int(p.n)]))
		"statue":
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = Vector3(0.62, 1.5, 0.62)
			cs.shape = box
			cs.position.y = 0.75
			body.add_child(cs)
			if not bool((w.board as Dictionary).table):
				n.add_child(body)
			else:
				body.free()


## A bowl takes fire and loses it again: a second of flame that shrinks, while the flame on the wall whose turn it is leaps up.
static func gutter(st: SitePuzzleStage, w: Dictionary, id: String) -> void:
	var N: Dictionary = w.nodes
	if not N.has(id) or not st.is_inside_tree():
		return
	var n: Node3D = N[id]
	var lamp: OmniLight3D = N["%s_lamp" % id]
	n.visible = true
	lamp.visible = true
	var e := lamp.light_energy
	var tw := st.create_tween()
	tw.tween_property(n, ^"scale", Vector3(1.15, 1.3, 1.15), 0.25)
	tw.tween_property(n, ^"scale", Vector3(0.7, 0.1, 0.7), 0.9)
	tw.parallel().tween_property(lamp, ^"light_energy", 0.0, 0.9)
	tw.tween_callback(func() -> void:
		n.scale = Vector3.ONE
		lamp.light_energy = e
		w["shown"] = ""
		st._show(w, true))
	for k: String in N:
		if k.begins_with("bearer") and (N[k] as Node3D).visible:
			var t2 := st.create_tween()
			t2.tween_property(N[k], ^"scale", Vector3.ONE * 2.0, 0.5)
			t2.tween_property(N[k], ^"scale", Vector3.ONE, 0.9)


## The flames the bearers on the wall carry, each over the bowl it stands for.
static func _bearers(st: SitePuzzleStage, w: Dictionary, p: Dictionary, host: Node3D) -> void:
	var nodes: Dictionary = w.nodes
	nodes[String(p.id)] = host
	var at: Array = (p.frieze as Dictionary).at
	for i in at.size():
		var n := _hang(st, "flame", host, SitePuzzlePieces.bearer_flame(p, i) * S)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color.html(String((SitePuzzleStage.words().get("colours", {}) as Dictionary).get("fire", "ffffff")))
		lamp.light_energy = 1.1
		lamp.omni_range = 3.2
		lamp.position = Vector3(0.0, 0.3, 0.35)
		n.add_child(lamp)
		nodes["bearer%d" % i] = n


## Which bearers carry fire: those whose bowl burns, and, where the wall is to teach (`tells`), the one whose turn it is.
static func _procession(p: Dictionary, P: Dictionary, v: Array, N: Dictionary, done: bool) -> void:
	var lit := 0
	for i in int(P.n):
		lit += int(v[i])
	var next := int((P.order as Array)[lit]) if lit < int(P.n) and bool((p.frieze as Dictionary).get("tells", false)) else -1
	for i2 in int(P.n):
		(N["bearer%d" % i2] as Node3D).visible = done or int(v[i2]) == 1 or i2 == next


## What of a field stands still, and what draws its light and water.
static func field(st: SitePuzzleStage, w: Dictionary) -> void:
	if not w.has("board"):
		return
	var pz: Dictionary = w.pz
	var P: Dictionary = pz.params
	var b: Dictionary = w.board
	var cols := int(P.w)
	var nodes: Dictionary = w.nodes
	match String(pz.model):
		"plates":
			for c: Array in P.cells:
				_hang(st, "rim:%d" % int(b.pitch), st, _spot(st, SitePuzzlePieces.cell_at(b, Vector2i(int(c[0]), int(c[1])))))
		"pipes":
			var rot: Array = P.rot_cells
			for i in cols * int(P.h):
				if rot.has(i):
					continue
				var mask := int((P.base as Array)[i])
				var n := _hang(st, "gutter:%d:%d" % [mask, int(b.pitch)], st, _spot(st, SitePuzzlePieces.cell_at(b, SitePuzzleHands.cell_of(i, cols))))
				_wet(st, w, {}, n, mask, i)
			_hang(st, "spout", st, _spot(st, SitePuzzlePieces.cell_at(b, Vector2i(-1, int(P.src_row)))) + Vector3(0.25, 0.0, 0.0))
			_hang(st, "mouth", st, _spot(st, SitePuzzlePieces.cell_at(b, Vector2i(cols, int(P.sink_row)))) - Vector3(0.25, 0.0, 0.0))
		"beam":
			var small := int(bool(b.table))
			var lamp := _hang(st, "lamp:%d" % small, st, _spot(st, SitePuzzlePieces.cell_at(b, Vector2i(-1, int(P.src_row)))))
			lamp.rotation.y = QUARTER
			var at := _outside(P, P.recv)
			nodes["crystal"] = _hang(st, "crystal:%d" % small, st, _spot(st, SitePuzzlePieces.cell_at(b, at)))
			var ray := Node3D.new()
			st.add_child(ray)
			nodes["ray"] = ray
		"push":
			_hang(st, "goal:%d" % int(b.pitch), st, _spot(st, SitePuzzlePieces.cell_at(b, SitePuzzleHands.cell_of(int(P.plate), cols))))


## The square outside the field where light goes that leaves it at [side, index].
static func _outside(P: Dictionary, e: Array) -> Vector2i:
	var i := int(e[1])
	match String(e[0]):
		"n": return Vector2i(i, -1)
		"s": return Vector2i(i, int(P.h))
		"w": return Vector2i(-1, i)
	return Vector2i(int(P.w), i)


static func _spot(st: SitePuzzleStage, cell: Vector3) -> Vector3:
	return (cell + ValleySiteDungeons.local_off_of((st.built.volume as VoxelVolume).get_size()) + Vector3(0.5 if fposmod(cell.x, 1.0) == 0.0 else 0.0, 0.0, 0.5 if fposmod(cell.z, 1.0) == 0.0 else 0.0)) * S


static func _hang(st: SitePuzzleStage, key: String, host: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	host.add_child(n)
	n.position = at
	var shapes: Dictionary = st.built.get("work_shapes", {})
	if not shapes.has(key):
		shapes[key] = _cut(key, st.built.pal)
	var mesh: ArrayMesh = shapes[key]
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		ValleySiteDungeons._dress_mesh(mi, st.sd.world.get(&"dungeon_view"))
		n.add_child(mi)
	return n


static func _paint(what: String, alpha: float, glow: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var c := Color.html(String((SitePuzzleStage.words().get("colours", {}) as Dictionary).get(what, "ffffff")))
	m.albedo_color = Color(c, alpha)
	m.roughness = 0.12
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


static func _water(st: SitePuzzleStage, host: Node3D, size: Vector3, at: Vector3) -> Node3D:
	var n := Node3D.new()
	host.add_child(n)
	n.position = at
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position.y = size.y * 0.5
	mi.material_override = _paint("water", 0.8, 0.0)
	n.add_child(mi)
	return n


## The water in a gutter's arms, hidden while none comes to it.
static func _wet(st: SitePuzzleStage, w: Dictionary, _p: Dictionary, n: Node3D, mask: int, cell: int) -> void:
	var wet := Node3D.new()
	n.add_child(wet)
	var half := float((w.board as Dictionary).pitch) * S * 0.5
	for d in 4:
		if (mask >> d) & 1 == 0:
			continue
		var dir := SitePuzzleModels.DIRS[d]
		var arm := _water(st, wet, Vector3(0.14 + absf(dir.x) * half, 0.02, 0.14 + absf(dir.y) * half), Vector3(dir.x * half * 0.5, 0.075, dir.y * half * 0.5))
		arm.name = "Arm%d" % d
	wet.visible = false
	(w.nodes as Dictionary)["wet%d" % cell] = wet


# ------------------------------------------------------------------ how they stand

static func pose(st: SitePuzzleStage, w: Dictionary, s: Dictionary, at_once: bool) -> void:
	var pz: Dictionary = w.pz
	var P: Dictionary = pz.params
	var v: Array = s.v
	var N: Dictionary = w.nodes
	var done := bool(s.solved)
	for p: Dictionary in w.pieces:
		var id := String(p.id)
		if not N.has(id):
			continue
		var n: Node3D = N[id]
		var i := int(p.n)
		if p.has("frieze"):
			_procession(p, P, v, N, done)
			continue
		match String(p.kind):
			"fire":
				n.visible = int(v[i]) == 1 or done
				(N["%s_lamp" % id] as OmniLight3D).visible = n.visible
			"weight": _weight(st, w, p, s, n, at_once)
			"scale":
				var tilt := clampf(float(SitePuzzleModels.balance_diff(P, v)) * 0.045, -0.24, 0.24)
				_turn(st, n, ^"rotation:z", tilt, at_once)
				for k in 2:
					_turn(st, N["pan%d" % k], ^"rotation:z", -tilt, at_once)
			"mirror": _turn(st, n, ^"rotation:y", PI * 0.25 if int(v[i]) == 0 else -PI * 0.25, at_once)
			"ring": _turn(st, n, ^"rotation:z", -TAU * float(int(v[i])) / float(P.positions), at_once)
			"dial": _turn(st, n, ^"rotation:z", -TAU * float(int(v[i])) / float(((P.options as Array)[i] as Array).size()), at_once)
			"press": _turn(st, n, ^"position:y", (12.4 if done else 13.0) * S, at_once)
			"niche": _bones(st, w, p, s, n, at_once)
			"key": n.visible = int(v[0]) == 0 and not done
			"lock":
				n.visible = int(v[1]) == 1 or done
				_turn(st, n, ^"rotation:z", QUARTER if n.visible else 0.0, at_once)
			"lever": _turn(st, n, ^"rotation:x", -0.6 if int(v[i + SitePuzzleHands.lever_from(pz)]) == 1 else 0.6, at_once)
			"handle":
				_turn(st, n, ^"rotation:x", 1.0 if done else 0.0, at_once)
				if N.has("needle"):                      # it stays where the last try left it
					var of := maxf(1.0, float(int(P.n)))
					_turn(st, N["needle"], ^"rotation:z", 1.1 - 2.2 * (of if done else maxf(0.0, float(int(s.hold)))) / of, at_once)
			"plate":
				var down := (int(v[1]) >> i) & 1 == 1 and int(s.hold) >= 0 or done
				_turn(st, n, ^"position:y", -0.055 if down else 0.0, at_once)
			"gutter": _turn(st, n, ^"rotation:y", -QUARTER * float(int(v[i])), at_once)
			"statue":
				var to := _spot(st, SitePuzzlePieces.cell_at(w.board, SitePuzzleHands.cell_of(int(v[1]), int(P.w))))
				var host := n.get_parent() as Node3D
				if at_once or not st.is_inside_tree():
					host.position = to
				else:
					st.create_tween().tween_property(host, ^"position", to, 0.8).set_trans(Tween.TRANS_SINE)
			"basin":
				var full := float(int(v[i])) / maxf(1.0, _deepest(P))
				n.visible = full > 0.0
				_turn(st, n, ^"scale:y", maxf(0.02, full * 8.5 * S), at_once)
			"heart":
				var worn := float(int(s.force)) / maxf(1.0, float(SitePuzzleHands.blows(pz)))
				_turn(st, n, ^"rotation:z", 1.35 if worn >= 1.0 else worn * 0.3, at_once)
	if N.has("ray"):
		_ray(st, w, v)
	if String(pz.model) == "pipes":
		var wet := reached(P, v)
		for c in int(P.w) * int(P.h):
			if N.has("wet%d" % c):
				(N["wet%d" % c] as Node3D).visible = wet.has(c)


static func _deepest(P: Dictionary) -> float:
	var most := 1.0
	for c: int in P.caps:
		most = maxf(most, float(c))
	return most


static func _turn(st: SitePuzzleStage, n: Node3D, what: NodePath, to: float, at_once: bool) -> void:
	if at_once or not st.is_inside_tree():
		n.set_indexed(what, to)
		return
	var from: float = n.get_indexed(what)
	if absf(from - to) < 0.0005:
		return
	if String(what).begins_with("rotation"):                    # the short way round
		to = from + wrapf(to - from, -PI, PI)
	st.create_tween().tween_property(n, what, to, SitePuzzleStage.EASE_S).set_trans(Tween.TRANS_BACK if String(what) == "rotation:z" else Tween.TRANS_SINE)


## A weight stands on its block, in a pan, or goes with whoever carries it (SitePuzzleStage.carry).
static func _weight(st: SitePuzzleStage, w: Dictionary, p: Dictionary, s: Dictionary, n: Node3D, _at_once: bool) -> void:
	var i := int(p.n)
	var v: Array = s.v
	var host := st.get_node_or_null(NodePath("%s_%s" % [String(w.id), String(p.id)])) as Node3D
	var to: Node3D = host
	var at := Vector3(0.0, 9.0 * S, 0.0)
	if int(v[i]) != 0:
		to = (w.nodes as Dictionary)["pan%d" % (int(v[i]) - 1)]
		var before := 0
		for k in i:
			before += int(int(v[k]) == int(v[i]))
		at = Vector3((float(posmod(before, 3)) - 1.0) * 0.17, -0.86 + 0.2 * floorf(before / 3.0), 0.0)
	if n.get_parent() != to:
		n.reparent(to, false)
	n.position = at
	n.rotation = Vector3.ZERO
	n.scale = Vector3.ONE
	st.carried(w, String(p.id), n, int(s.hold) == i)


static func _bones(st: SitePuzzleStage, w: Dictionary, p: Dictionary, s: Dictionary, n: Node3D, _at_once: bool) -> void:
	# the bundle is the ancestor's own and goes from niche to niche: node n is bundle n
	var v: Array = s.v
	var at := v.find(int(p.n))
	var host := st.get_node_or_null(NodePath("%s_niche%d" % [String(w.id), at])) as Node3D
	if host != null and n.get_parent() != host:
		n.reparent(host, false)
	n.position = Vector3(-0.03, 7.0 * S, 0.0) if String(p.get("shape", "")) != "peg" else Vector3(0.0, 21.0 * S, 0.0)
	n.rotation = Vector3.ZERO
	st.carried(w, String(p.id), n, int(s.hold) == at)


## The squares water comes to from the spout.
static func reached(P: Dictionary, v: Array) -> Dictionary:
	var cols := int(P.w)
	var rows := int(P.h)
	var masks: Array[int] = []
	for m: int in P.base:
		masks.append(m)
	var rot: Array = P.rot_cells
	for i in rot.size():
		masks[int(rot[i])] = SitePuzzleModels.rot_mask(masks[int(rot[i])], int(v[i]))
	var s := int(P.src_row) * cols
	if masks[s] & 8 == 0:
		return {}
	var seen := {s: true}
	var q: Array[int] = [s]
	while not q.is_empty():
		var c: int = q.pop_back()
		var at := SitePuzzleHands.cell_of(c, cols)
		for d in 4:
			if (masks[c] >> d) & 1 == 0:
				continue
			var to := at + SitePuzzleModels.DIRS[d]
			var k := to.y * cols + to.x
			if to.x < 0 or to.y < 0 or to.x >= cols or to.y >= rows or seen.has(k) or (masks[k] >> ((d + 2) & 3)) & 1 == 0:
				continue
			seen[k] = true
			q.append(k)
	return seen


## The squares the light passes, from the lamp to where it ends.
static func light_way(P: Dictionary, v: Array) -> Array[Vector2i]:
	var cols := int(P.w)
	var rows := int(P.h)
	var turns := {}
	for k in (P.mirrors as Array).size():
		turns[Vector2i(int(P.mirrors[k][0]), int(P.mirrors[k][1]))] = int(v[k])
	var stops := {}
	for b: Array in P.get("pillars", []):
		stops[Vector2i(int(b[0]), int(b[1]))] = true
	var at := Vector2i(-1, int(P.src_row))
	var out: Array[Vector2i] = [at]
	var d := 1
	for _guard in cols * rows * 4 + 4:
		at += SitePuzzleModels.DIRS[d]
		out.append(at)
		if at.x < 0 or at.y < 0 or at.x >= cols or at.y >= rows or stops.has(at):
			break
		if turns.has(at):
			var o: int = turns[at]
			d = ([1, 0, 3, 2] if o == 0 else [3, 2, 1, 0])[d]
	return out


static func _ray(st: SitePuzzleStage, w: Dictionary, v: Array) -> void:
	var ray: Node3D = (w.nodes as Dictionary)["ray"]
	for c in ray.get_children():
		c.queue_free()
	var b: Dictionary = w.board
	var P: Dictionary = (w.pz as Dictionary).params
	var up := (3.0 if bool(b.table) else 14.0) * S
	var way := light_way(P, v)
	var mat := _paint("beam", 0.85, 3.0)
	for i in range(1, way.size()):
		var a := _spot(st, SitePuzzlePieces.cell_at(b, way[i - 1]))
		var e := _spot(st, SitePuzzlePieces.cell_at(b, way[i]))
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		var thick := 0.02 if bool(b.table) else 0.035
		box.size = Vector3(absf(e.x - a.x) + thick, thick, absf(e.z - a.z) + thick)
		mi.mesh = box
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = (a + e) * 0.5 + Vector3(0.0, up, 0.0)
		ray.add_child(mi)
	var lit: bool = way[way.size() - 1] == _outside(P, P.recv)
	var crystal: Node3D = (w.nodes as Dictionary)["crystal"]
	var lamp := crystal.get_node_or_null(^"Lit") as OmniLight3D
	if lamp == null:
		lamp = OmniLight3D.new()
		lamp.name = "Lit"
		lamp.light_color = Color.html(String((SitePuzzleStage.words().get("colours", {}) as Dictionary).get("beam", "ffffff")))
		lamp.omni_range = 5.0
		lamp.light_energy = 1.8
		lamp.position.y = up + 0.2
		crystal.add_child(lamp)
	lamp.visible = lit


# ------------------------------------------------------------------ the shapes themselves

## A shape as fine voxels round its pivot.
class Chisel extends RefCounted:
	var vol := VoxelVolume.new()
	var pal: VoxelPalette
	var c: Vector3i

	func _init(p_pal: VoxelPalette, half: Vector3i, up: int) -> void:
		pal = p_pal
		c = Vector3i(half.x + 1, up, half.z + 1)
		vol.create(Vector3i(half.x * 2 + 3, half.y, half.z * 2 + 3))
		pal.apply_to(vol)

	func dot(x: int, y: int, z: int, group: StringName, idx := -1) -> void:
		var ids: Array = pal.groups.get(group, pal.groups[&"dflag"])
		vol.set_voxel(x + c.x, y + c.y, z + c.z, int(ids[posmod(x * 7 + y * 13 + z * 5, ids.size())]) if idx < 0 else int(ids[mini(idx, ids.size() - 1)]))

	func box(a: Vector3i, b: Vector3i, group: StringName, idx := -1) -> void:
		for x in range(a.x, b.x + 1):
			for y in range(a.y, b.y + 1):
				for z in range(a.z, b.z + 1):
					dot(x, y, z, group, idx)

	func off(x: int, y: int, z: int) -> void:
		vol.set_voxel(x + c.x, y + c.y, z + c.z, 0)

	## A round of radius r(y) about the pivot, hollow when `wall` > 0.
	func turned(y0: int, y1: int, radius: Callable, group: StringName, wall := 0.0) -> void:
		for y in range(y0, y1 + 1):
			var r := float(radius.call(y))
			var n := ceili(r)
			for x in range(-n, n + 1):
				for z in range(-n, n + 1):
					var d := sqrt(float(x * x + z * z))
					if d <= r + 0.2 and (wall <= 0.0 or d > r - wall):
						dot(x, y, z, group)

	func mesh() -> ArrayMesh:
		var sz := vol.get_size()
		return vol.build_mesh_merged(Vector2i.ZERO, Vector2i(sz.x, sz.z), F, Vector3(-c.x - 0.5, -c.y, -c.z - 0.5))


static func _cut(key: String, pal: VoxelPalette) -> ArrayMesh:
	var a := key.split(":")
	var n := a[1].to_int() if a.size() > 1 else 0
	var m := a[2].to_int() if a.size() > 2 else 0
	var k: Chisel = null
	match a[0]:
		"bell":                                       # the deeper the voice the bigger; its notches stand on its shoulder
			var tall := 20 - n * 2
			var wide := 8.6 - n * 0.7
			k = Chisel.new(pal, Vector3i(10, 30, 10), 28)
			k.box(Vector3i(-1, -4, -1), Vector3i(1, 0, 1), DARK_METAL)
			k.turned(-4 - tall, -4, func(y: int) -> float:
				var t := float(-4 - y) / tall
				return wide * (0.42 + 0.33 * sqrt(t) + 0.25 * pow(t, 6.0)), WARM_METAL, 1.6)
			k.turned(-5, -4, func(_y: int) -> float: return wide * 0.5, WARM_METAL)
			for i in n + 1:
				var x := -n + i * 2
				for y in range(-4 - floori(tall * 0.62), -4 - floori(tall * 0.38)):
					var z := 0
					for q in range(10, 0, -1):
						if k.vol.get_voxel(x + k.c.x, y + k.c.y, q + k.c.z) != 0:
							z = q
							break
					k.dot(x, y, z, &"dark" if z > 0 else WARM_METAL, 0)
			k.box(Vector3i(0, -4 - tall - 2, 0), Vector3i(0, -6, 0), DARK_METAL)
			k.box(Vector3i(-1, -4 - tall - 2, -1), Vector3i(1, -4 - tall, 1), DARK_METAL)
		"flame":
			k = Chisel.new(pal, Vector3i(6, 16, 6), 0)
			k.turned(0, 14, func(y: int) -> float: return 5.0 * (1.0 - y / 15.0) * (1.0 if posmod(y, 3) > 0 else 0.7), &"ember")
		"grate":
			k = Chisel.new(pal, Vector3i(n, 3, n), 0)
			for i in range(-n, n + 1):
				if posmod(i + n, 4) == 0 or i == n:
					k.box(Vector3i(i, 0, -n), Vector3i(i, 0, n), DARK_METAL)
					k.box(Vector3i(-n, 1, i), Vector3i(n, 1, i), DARK_METAL)
		"bale":                                       # broken stones in a net of rope
			k = Chisel.new(pal, Vector3i(10, 24, 10), 11)
			for x in range(-9, 10):
				for y in range(-9, 10):
					for z in range(-9, 10):
						var lump := VoxelVolume.hash3(floori(x / 5.0) + 7, floori(y / 4.0) + 7, floori(z / 5.0) + 7) * 1.6
						if sqrt(float(x * x + y * y + z * z)) <= 9.0 - lump:
							k.dot(x, y, z, &"dcobble" if lump < 0.9 else &"drock")
			for i in 48:
				var t := TAU * i / 48.0
				for q: Vector3 in [Vector3(cos(t), sin(t), 0), Vector3(0, sin(t), cos(t)), Vector3(cos(t), 0, sin(t))]:
					k.dot(roundi(q.x * 9.0), roundi(q.y * 9.0), roundi(q.z * 9.0), &"rope")
		"campfire":
			k = Chisel.new(pal, Vector3i(8, 8, 8), 0)
			for i in 11:
				var t := TAU * i / 11.0
				var h := i % 3
				k.box(Vector3i(roundi(cos(t) * 6.0) - 1, 0, roundi(sin(t) * 6.0) - 1), Vector3i(roundi(cos(t) * 6.0), 1 + mini(h, 1), roundi(sin(t) * 6.0)), &"dcobble")
			for i in range(-5, 5):                       # two logs across, half burnt, and the bed under them
				k.box(Vector3i(i, 2, floori(i * 0.5)), Vector3i(i, 3, floori(i * 0.5) + 1), &"dtimber" if absi(i) > 2 else &"dark")
				k.box(Vector3i(floori(-i * 0.4), 1, i), Vector3i(floori(-i * 0.4) + 1, 2, i), &"dtimber" if absi(i) > 2 else &"dark")
			k.turned(0, 0, func(_y: int) -> float: return 4.0, &"dark")
		"grave":                                      # a grave set in stone slabs, its lid slid off beside it ("grave:1": robbed, and its owner gone)
			k = Chisel.new(pal, Vector3i(26, GRAVE_RIM + 4, 30), 0)
			k.box(Vector3i(-14, 0, -28), Vector3i(14, 2, 28), &"dflag")
			for y in range(3, GRAVE_RIM):
				for x in range(-14, 15):
					for z in range(-28, 29):
						if absi(x) >= 11 or absi(z) >= 25:
							if not (y == GRAVE_RIM - 1 and VoxelVolume.hash3(floori(x / 3.0) + 9, 3, floori(z / 3.0) + 9) > 0.8):       # (a worn rim)
								k.dot(x, y, z, &"dflag" if posmod(z + 28, 14) > 0 else &"dcobble")
			for i in range(3, 12):                       # the lid leans on its side
				k.box(Vector3i(15 + floori((12 - i) * 0.7), i - 3, -25), Vector3i(17 + floori((12 - i) * 0.7), i - 2, 25), &"dflag")
			if n == 0:
				k.box(Vector3i(-9, 3, -23), Vector3i(9, 3, 23), &"dcloth")
				for z in range(-20, 12, 4):              # he who lies there, under it
					k.box(Vector3i(-5, 4, z), Vector3i(5, 4, z), &"bone")
				k.box(Vector3i(-1, 4, -22), Vector3i(1, 5, 12), &"bone")
				k.box(Vector3i(-3, 4, 15), Vector3i(3, 8, 20), &"bone")
				k.box(Vector3i(-2, 6, 14), Vector3i(-1, 7, 14), &"dark")
				k.box(Vector3i(1, 6, 14), Vector3i(2, 7, 14), &"dark")
			else:
				k.box(Vector3i(-10, 3, -24), Vector3i(10, 3, 24), &"dark")
				for i in 5:
					k.box(Vector3i(-7 + i * 3, 4, -18 + i * 7), Vector3i(-5 + i * 3, 4, -12 + i * 7), &"dcloth")
		"turnwheel":                                  # a sluice's wheel lying on its post, as high as a man's hands
			k = Chisel.new(pal, Vector3i(15, 38, 15), 0)
			k.box(Vector3i(-5, 0, -5), Vector3i(5, 3, 5), &"dflag")
			k.box(Vector3i(-2, 3, -2), Vector3i(2, 32, 2), DARK_METAL)
			for i in 40:
				var t := TAU * i / 40.0
				var at := Vector3i(roundi(cos(t) * 12.0), 31, roundi(sin(t) * 12.0))
				k.box(at - Vector3i(1, 1, 1), at + Vector3i(1, 1, 1), DARK_METAL)
			for i in range(-11, 12):
				k.box(Vector3i(i, 31, 0), Vector3i(i, 32, 1), DARK_METAL)
				k.box(Vector3i(0, 31, i), Vector3i(1, 32, i), DARK_METAL)
			for i in 4:                                 # its handles stand up
				var h := Vector3i([12, -12, 0, 0][i], 32, [0, 0, 12, -12][i])
				k.box(h - Vector3i(1, 0, 1), h + Vector3i(1, 4, 1), &"dtimber")
			k.turned(33, 35, func(_y: int) -> float: return 3.0, WARM_METAL)
		"prop":                                       # a pit frame over a passage n wide and m high (the level's own voxels), split from top to foot
			var hw := n - 6
			var top := m * 2 - 2
			k = Chisel.new(pal, Vector3i(hw + 4, top + 2, 5), 0)
			for s: int in [-1, 1]:
				var x0 := s * (hw - 4)
				k.box(Vector3i(x0 - 4, 0, -4), Vector3i(x0 + 4, top - 9, 4), &"dtimber")
				var cx := x0
				for y in range(4, top - 9):             # the split, wandering, open to the dark
					cx = clampi(cx + int(VoxelVolume.hash3(floori(y / 4.0), 9, s + 3) * 3.0) - 1, x0 - 2, x0 + 2)
					for z: int in [-4, -3, 3, 4]:
						k.off(cx, y, z)
				k.box(Vector3i(x0 - 6, 0, -5), Vector3i(x0 + 6, 2, 5), &"dplank")
			for x in range(-hw - 3, hw + 4):            # the beam sags in the middle, and has gone there
				var sag := roundi(4.0 * (1.0 - pow(float(x) / float(hw), 2.0)))
				for y in range(top - 9 - sag, top - 1 - sag):
					for z in range(-4, 5):
						if absi(x - floori((y - top) * 0.5)) > 0 or z < 1:
							k.dot(x, y, z, &"dtimber")
		"slab":                                       # a leaning slab somebody has scratched on
			k = Chisel.new(pal, Vector3i(12, 34, 5), 0)
			for y in range(0, 31):
				var lean := floori(y / 9.0) - 1
				var half := 10 if y < 26 else 10 - (y - 25)
				k.box(Vector3i(-half, y, lean - 1), Vector3i(half, y, lean + 1), &"dflag")
			for row in 4:
				for x in range(-7, 7 - row * 2):
					if posmod(x * 5 + row * 3, 4) != 0:
						var y2 := 23 - row * 4 - posmod(x, 2)
						k.dot(x, y2, floori(y2 / 9.0), &"dark", 0)
		"weight":
			var r := 2.4 + minf(3.0, n * 0.3)
			k = Chisel.new(pal, Vector3i(6, 16, 6), 0)
			k.turned(0, 7, func(y: int) -> float: return r + (0.6 if y == 0 or y == 7 else 0.0), DARK_METAL)
			k.box(Vector3i(-2, 8, 0), Vector3i(-2, 10, 0), DARK_METAL)
			k.box(Vector3i(2, 8, 0), Vector3i(2, 10, 0), DARK_METAL)
			k.box(Vector3i(-2, 11, 0), Vector3i(2, 11, 0), DARK_METAL)
			for i in n:                                 # as many marks as stone it weighs
				k.dot(posmod(i, 5) - 2, 5 - floori(i / 5.0) * 2, ceili(r) + 1, BRIGHT, 2)
		"arm":
			k = Chisel.new(pal, Vector3i(31, 6, 2), 2)
			k.box(Vector3i(-30, -1, -1), Vector3i(30, 1, 1), &"dtimber")
			k.box(Vector3i(-31, -2, -1), Vector3i(-29, 2, 1), DARK_METAL)
			k.box(Vector3i(29, -2, -1), Vector3i(31, 2, 1), DARK_METAL)
		"pan":
			k = Chisel.new(pal, Vector3i(11, 34, 7), 32)
			for s: int in [-1, 1]:
				for y in range(-28, 1):
					k.dot(s * roundi(10.0 * -y / 28.0), y, 0, &"rope")
			k.turned(-30, -29, func(y: int) -> float: return 6.8 if y == -29 else 5.0, WARM_METAL)
			k.box(Vector3i(-10, -29, -1), Vector3i(10, -29, 1), WARM_METAL)
		"pointer":
			k = Chisel.new(pal, Vector3i(1, 12, 1), 1)
			k.box(Vector3i(0, 0, 0), Vector3i(0, 9, 0), BRIGHT, 2)
		"mirror":
			var h := 5 if n == 1 else 9
			k = Chisel.new(pal, Vector3i(h, 44, 2), 0)
			var low := 1 if n == 1 else 19
			k.box(Vector3i(-1, 0, 0), Vector3i(0, low, 0), DARK_METAL)
			k.box(Vector3i(-h, low, -1), Vector3i(h, low + h * 2, 0), WARM_METAL)
			k.box(Vector3i(-h + 1, low + 1, 1), Vector3i(h - 1, low + h * 2 - 1, 1), &"ice", 1)
			k.box(Vector3i(-h + 1, low + 1, -2), Vector3i(h - 1, low + h * 2 - 1, -2), &"ice", 1)
		"ring":
			var r := 11.0 if m < 9 else 9.0
			k = Chisel.new(pal, Vector3i(12, 26, 2), 12)
			for x in range(-12, 13):
				for y in range(-12, 13):
					var d := sqrt(float(x * x + y * y))
					if d <= r + 0.2:
						k.box(Vector3i(x, y, -1), Vector3i(x, y, 1 if d > r - 2.0 else 0), &"dflag" if d > r - 2.0 else &"dcobble")
			for i in n:                                 # a cut for every place it stops at, a deep bright one for its first
				var t := TAU * float(i) / maxf(1.0, float(n))
				var far := r - 0.6 if i > 0 else r
				for q in range(0 if i > 0 else -4, 2):
					k.dot(roundi(sin(t) * (far - 1.0 + q)), roundi(cos(t) * (far - 1.0 + q)), 1, &"dark" if i > 0 else BRIGHT, 2)
			k.box(Vector3i(-2, -2, 1), Vector3i(2, 2, 2), DARK_METAL)
		"press":
			k = Chisel.new(pal, Vector3i(6, 6, 6), 0)
			k.turned(0, 3, func(y: int) -> float: return 5.4 - (0.8 if y == 3 else 0.0), WARM_METAL)
			k.box(Vector3i(-1, 4, -1), Vector3i(1, 4, 1), BRIGHT, 2)
		"bones":
			k = Chisel.new(pal, Vector3i(9, 20, 6), 0)
			k.box(Vector3i(-9, 0, -4), Vector3i(8, 1, 4), &"dcloth")
			for i in 4:
				k.box(Vector3i(-8, 2 + (i >> 1), -3 + i * 2), Vector3i(7 - i, 2 + (i >> 1), -3 + i * 2), &"bone")
			k.turned(4, 11, func(y: int) -> float: return 3.6 - absf(y - 8.0) * 0.35, &"bone")
			k.box(Vector3i(-2, 7, 3), Vector3i(-1, 8, 4), &"dark")
			k.box(Vector3i(1, 7, 3), Vector3i(2, 8, 4), &"dark")
			k.box(Vector3i(-3, 4, 1), Vector3i(3, 4, 3), &"bone")
			var band: StringName = [BRIGHT, DARK_METAL, &"rug", &"dmoss", &"clay", &"book", &"potion"][posmod(n, 7)]   # theme-lint: ok (VoxelPalette group ids)
			k.turned(10, 10, func(_y: int) -> float: return 3.9, band, 1.2)
		"glass":
			k = Chisel.new(pal, Vector3i(3, 14, 3), 0)
			k.turned(0, 0, func(_y: int) -> float: return 2.4, &"ice")
			k.turned(1, 4, func(_y: int) -> float: return 0.6, &"ice")
			k.turned(5, 11, func(y: int) -> float: return 1.4 + (y - 5) * 0.25, &"ice", 0.9)
		"hand":                                       # an arm on its wrist, the fingers out: up is on the book
			k = Chisel.new(pal, Vector3i(4, 28, 4), 4)
			k.box(Vector3i(-2, -2, -1), Vector3i(2, 3, 2), &"dflag")      # the sleeve, wide at the cuff
			k.box(Vector3i(-2, 4, -1), Vector3i(2, 9, 2), &"dflag")
			k.box(Vector3i(-3, 8, -1), Vector3i(3, 10, 3), &"dflag")
			k.box(Vector3i(-1, 11, 0), Vector3i(1, 12, 1), &"dplaster")
			k.box(Vector3i(-2, 13, 0), Vector3i(2, 17, 1), &"dplaster")
			k.box(Vector3i(-1, 18, 0), Vector3i(-1, 24, 0), &"dplaster")  # one finger points, the others are bent into the palm
			k.box(Vector3i(0, 16, 2), Vector3i(2, 17, 2), &"dplaster")
			k.box(Vector3i(-3, 14, 1), Vector3i(-3, 17, 1), &"dplaster")
		"hung":
			k = Chisel.new(pal, Vector3i(8, 34, 4), 30)
			match posmod(n, 4):
				0:                                         # a kettle
					k.box(Vector3i(-3, -4, 1), Vector3i(3, -4, 1), DARK_METAL)
					k.box(Vector3i(-3, -8, 1), Vector3i(-3, -5, 1), DARK_METAL)
					k.box(Vector3i(3, -8, 1), Vector3i(3, -5, 1), DARK_METAL)
					k.turned(-15, -9, func(y: int) -> float: return 3.8 - absf(y + 12.0) * 0.3, WARM_METAL)
					k.box(Vector3i(4, -11, 0), Vector3i(6, -10, 1), WARM_METAL)
				1:                                         # a coat white with flour
					k.box(Vector3i(-4, -8, 0), Vector3i(4, -2, 2), &"dplaster")
					k.box(Vector3i(-5, -26, 0), Vector3i(5, -9, 2), &"dplaster")
					k.box(Vector3i(-7, -18, 0), Vector3i(-6, -4, 2), &"dplaster")
					k.box(Vector3i(6, -18, 0), Vector3i(7, -4, 2), &"dplaster")
					k.box(Vector3i(0, -26, 3), Vector3i(0, -4, 3), &"dcloth")
				2:                                         # a ring on a thread
					k.box(Vector3i(0, -8, 1), Vector3i(0, 0, 1), &"rope")
					for q in 12:
						k.dot(roundi(cos(TAU * q / 12.0) * 2.4), -11 + roundi(sin(TAU * q / 12.0) * 2.4), 1, BRIGHT, 3)
				3:                                         # a lantern
					k.box(Vector3i(0, -4, 1), Vector3i(0, 0, 1), DARK_METAL)
					k.box(Vector3i(-3, -6, -1), Vector3i(3, -5, 3), DARK_METAL)
					k.box(Vector3i(-3, -15, -1), Vector3i(3, -14, 3), DARK_METAL)
					for x: int in [-3, 3]:
						k.box(Vector3i(x, -13, -1), Vector3i(x, -7, -1), DARK_METAL)
						k.box(Vector3i(x, -13, 3), Vector3i(x, -7, 3), DARK_METAL)
					k.box(Vector3i(-1, -13, 0), Vector3i(1, -9, 2), &"wax")
		"key":
			k = Chisel.new(pal, Vector3i(4, 20, 2), 16)
			for q in 12:
				var t := TAU * q / 12.0
				k.box(Vector3i(roundi(cos(t) * 2.6), roundi(sin(t) * 2.6), 0), Vector3i(roundi(cos(t) * 2.6), roundi(sin(t) * 2.6), 1), DARK_METAL)
			k.box(Vector3i(0, -13, 0), Vector3i(0, -3, 1), DARK_METAL)
			k.box(Vector3i(1, -13, 0), Vector3i(3, -12, 1), DARK_METAL)
			k.box(Vector3i(1, -10, 0), Vector3i(2, -10, 1), DARK_METAL)
		"lever":
			k = Chisel.new(pal, Vector3i(2, 28, 2), 2)
			k.box(Vector3i(-1, -2, -1), Vector3i(1, 1, 1), DARK_METAL)
			k.box(Vector3i(0, 2, 0), Vector3i(0, 18, 0), DARK_METAL)
			k.box(Vector3i(-1, 19, -1), Vector3i(1, 24, 1), &"dtimber")
		"rim":
			var h := n - 1
			k = Chisel.new(pal, Vector3i(h, 2, h), 0)
			for x in range(-h, h + 1):
				for z in range(-h, h + 1):
					if maxi(absi(x), absi(z)) >= h - 1:
						k.dot(x, 0, z, &"dark" if maxi(absi(x), absi(z)) == h - 1 else &"dcobble")
		"plate":
			var h := n - 3
			k = Chisel.new(pal, Vector3i(h, 5, h), 0)
			k.box(Vector3i(-h, 0, -h), Vector3i(h, 1, h), &"dplaster" if m == 0 else &"dflag")
			k.box(Vector3i(-h + 1, 2, -h + 1), Vector3i(h - 1, 2, h - 1), &"dplaster" if m == 0 else &"dflag")
			if m == 1:                                   # a foot is cut into the first
				for s: int in [-1, 1]:
					k.box(Vector3i(s * 3 - 1, 2, -3 - s), Vector3i(s * 3 + 1, 2, 2 - s), &"dark")
					k.box(Vector3i(s * 3 - 1, 2, 4 - s), Vector3i(s * 3 + 1, 2, 5 - s), &"dark")
		"gutter":
			var h := m - 1
			k = Chisel.new(pal, Vector3i(h, 5, h), 0)
			k.box(Vector3i(-h, 0, -h), Vector3i(h, 3, h), &"dcobble")
			for d in 4:
				var dir := SitePuzzleModels.DIRS[d]
				for q in range(0, h + 1):
					for u in range(-2, 3):
						for y in range(1, 4):
							if (n >> d) & 1 == 1 or q <= 2:
								k.off(dir.x * q + dir.y * u, y, dir.y * q + dir.x * u)
						if (n >> d) & 1 == 1:
							k.dot(dir.x * q + dir.y * u, 0, dir.y * q + dir.x * u, &"dark")
		"spout", "mouth":
			k = Chisel.new(pal, Vector3i(6, 22, 6), 0)
			k.box(Vector3i(-5, 0, -5), Vector3i(5, 14 if a[0] == "spout" else 4, 5), &"dflag")
			k.box(Vector3i(-5, 3, -2), Vector3i(5, 4, 2), &"dwater")
			if a[0] == "spout":
				k.box(Vector3i(3, 5, -2), Vector3i(5, 11, 2), &"dwater")
		"lamp", "crystal":
			var small := n == 1
			var up := 6 if small else 28
			k = Chisel.new(pal, Vector3i(7, 48, 7), 0)
			k.box(Vector3i(-2, 0, -2), Vector3i(2, up - 5, 2) if not small else Vector3i(2, 1, 2), &"dflag")
			if a[0] == "lamp":
				k.turned(up - 5, up + 5, func(y: int) -> float: return (3.0 if small else 5.0) - (1.0 if absi(y - up) >= 5 else 0.0), WARM_METAL, 1.4)
				k.box(Vector3i(-1, up - 1, 1), Vector3i(1, up + 1, 6 if not small else 4), &"ember", 2)
			else:
				k.turned(up - 5, up + 7, func(y: int) -> float: return maxf(0.6, (2.4 if small else 3.8) - absf(y - up) * 0.42), &"crystal")
		"goal":
			var h := n - 1
			k = Chisel.new(pal, Vector3i(h, 2, h), 0)
			for x in range(-h, h + 1):
				for z in range(-h, h + 1):
					var e := maxi(absi(x), absi(z))
					if e >= h - 2 or absi(x) == absi(z) and e > h - 7:
						k.dot(x, 0, z, BRIGHT, 1)
		"statue":
			var big := n == 0
			k = Chisel.new(pal, Vector3i(11, 56, 11), 0)
			if big:
				k.box(Vector3i(-10, 0, -10), Vector3i(10, 5, 10), &"dcobble")
				k.turned(6, 30, func(y: int) -> float: return 7.5 - (y - 6) * 0.1, &"dflag")
				k.turned(31, 37, func(y: int) -> float: return 6.5 - (y - 31) * 0.55, &"dflag")
				k.turned(38, 47, func(y: int) -> float: return 4.2 - absf(y - 42.0) * 0.22, &"dplaster")
				k.box(Vector3i(-6, 14, 6), Vector3i(6, 17, 8), &"dflag")                              # folded arms
				k.box(Vector3i(-2, 43, 4), Vector3i(-1, 43, 4), &"dark")
				k.box(Vector3i(1, 43, 4), Vector3i(2, 43, 4), &"dark")
			else:
				k.box(Vector3i(-4, 0, -4), Vector3i(4, 1, 4), &"dcobble")
				k.turned(2, 10, func(y: int) -> float: return 3.2 - (y - 2) * 0.12, &"dflag")
				k.turned(11, 15, func(_y: int) -> float: return 1.8, &"dplaster")
		"drum":
			k = Chisel.new(pal, Vector3i(12, 14, 8), 7)
			for x in range(-10, 11):
				for y in range(-3, 4):
					for z in range(-3, 4):
						if y * y + z * z <= 10:
							k.dot(x, y, z, &"rope" if absi(x) < 7 and y * y + z * z > 5 else &"dtimber")
			k.box(Vector3i(11, -1, -1), Vector3i(12, 1, 1), DARK_METAL)
			k.box(Vector3i(12, 0, 0), Vector3i(12, 0, 6), DARK_METAL)
		"wheel":
			k = Chisel.new(pal, Vector3i(6, 14, 2), 6)
			for q in 32:
				var t := TAU * q / 32.0
				k.box(Vector3i(roundi(cos(t) * 5.0), roundi(sin(t) * 5.0), 0), Vector3i(roundi(cos(t) * 5.0), roundi(sin(t) * 5.0), 1), DARK_METAL)
			k.box(Vector3i(-5, 0, 0), Vector3i(5, 0, 1), DARK_METAL)
			k.box(Vector3i(0, -5, 0), Vector3i(0, 5, 1), DARK_METAL)
			k.box(Vector3i(-1, -1, -1), Vector3i(1, 1, 2), &"dwater" if a[1] == "tap" else (&"rust" if a[1] == "plug" else WARM_METAL))
		"bolt":
			k = Chisel.new(pal, Vector3i(6, 36, 6), 0)
			k.turned(0, 24, func(y: int) -> float: return 3.4 if posmod(y, 8) > 1 else 4.4, &"rust" if pal.groups.has(&"rust") else DARK_METAL)
			k.turned(25, 28, func(_y: int) -> float: return 5.2, DARK_METAL)
			for y in range(6, 20):                          # the crack that shows it gives
				k.dot(posmod(floori(y / 3.0), 3) - 1, y, 4, &"dark")
	return k.mesh()
