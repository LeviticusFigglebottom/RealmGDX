extends SceneTree
## Belorgard's slopes with the plants that climb them and without (REALM_CLIMB=0), in the world as it is built: how much of the ground a
## walker still reaches, how near the new plants come to a road, and how many bow lines across a slope are stopped by wood or veiled by leaves.
## The places the new plants take from him are named by kind (which kind left out gives how many back), and each shot that wood stops is
## held against the drawn plant: one that stops beside what is drawn is a shot that looked free.
## Prints "SLOPE" lines, and the densest slopes with a place in the village and one on the road that look at them (crown_look slopes=1).
## godot --headless --path game --script res://world/nature/tools/slope_check.gd

const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const CELL := 0.5
const HALF := 240.0
const BODY_R := 0.4
const STEP := 0.55                    # the highest step a walker takes between two cells


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var worlds: Array = []
	for climb: String in ["0", "1"]:
		OS.set_environment("REALM_CLIMB", climb)
		var vw := ValleyWorld.new()
		root.add_child(vw)
		vw.build_valley(null, 0, {"region": false, "build_visuals": true, "build_dungeon": false, "build_nav": false})
		for i in 4:
			await physics_frame
		worlds.append(await _measure(vw, climb == "1", worlds[0] if climb == "1" else {}))
		vw.free()
		await process_frame
	quit()


func _measure(vw: ValleyWorld, now: bool, last: Dictionary) -> Dictionary:
	var before: Dictionary = last.get("plants", {})
	var said := "new" if now else "old"
	var ov := vw.overworld
	var f := ov.field
	var buckets := {}
	ov._scatter_flora(buckets, Rect2i(0, 0, int(512.0 / VoxelOverworld.SCATTER_M), int(512.0 / VoxelOverworld.SCATTER_M)), Rect2(-253.0, -253.0, 506.0, 506.0))
	var plants := {}
	var n := 0
	for key: String in buckets:
		for x: Transform3D in buckets[key]:
			plants[Vector2(x.origin.x, x.origin.z)] = key.get_slice("|", 2)
			n += 1
	# Every solid box of a drawn plant by where its middle is: [middle, kind, how the plant stands].
	var drawn := {}
	for v: String in ov.field_nodes._cells:
		var own_boxes: Array = ov.bank.boxes_for(v)
		for ck: Vector2i in ov.field_nodes._cells[v]:
			for buf: PackedFloat32Array in ov.field_nodes._cells[v][ck]:
				for o in range(0, buf.size(), FloraField.STRIDE):
					var x := Transform3D(Vector3(buf[o], buf[o + 4], buf[o + 8]), Vector3(buf[o + 1], buf[o + 5], buf[o + 9]), Vector3(buf[o + 2], buf[o + 6], buf[o + 10]), Vector3(buf[o + 3], buf[o + 7], buf[o + 11]))
					for bx: Array in own_boxes:
						var m: Vector3 = x * (bx[0] as Vector3)
						var k0 := Vector2i(floori(m.x), floori(m.z))
						if not drawn.has(k0):
							drawn[k0] = []
						(drawn[k0] as Array).append([m, v, x])
	# The ground a walker reaches from the green.
	var side := int(HALF * 2.0 / CELL)
	var shut := PackedByteArray()          # how many boxes stand on the cell
	shut.resize(side * side)
	var by_kind := {}                      # kind -> the cells its boxes shut, once a box
	var boxes := 0
	for b: StaticBody3D in ov.get_node(^"FloraCollision").get_children():
		for own: int in b.get_shape_owners():
			var xf := b.shape_owner_get_transform(own)
			var sz := Bank.size_of(b.shape_owner_get_shape(own, 0))
			var g := f.height_at(xf.origin.x, xf.origin.z)
			if xf.origin.y - sz.y * 0.5 - g > 1.8 or xf.origin.y + sz.y * 0.5 - g < 0.4:
				continue
			boxes += 1
			var r := BODY_R + maxf(sz.x, sz.z) * 0.5
			var kind := String(_whose(drawn, xf.origin)[0])
			if not by_kind.has(kind):
				by_kind[kind] = PackedInt32Array()
			for j in range(int((xf.origin.z - r + HALF) / CELL), int((xf.origin.z + r + HALF) / CELL) + 1):
				for i in range(int((xf.origin.x - r + HALF) / CELL), int((xf.origin.x + r + HALF) / CELL) + 1):
					if i < 0 or j < 0 or i >= side or j >= side:
						continue
					var p := xf.affine_inverse() * Vector3((i + 0.5) * CELL - HALF, xf.origin.y, (j + 0.5) * CELL - HALF)
					if absf(p.x) < sz.x * 0.5 + BODY_R and absf(p.z) < sz.z * 0.5 + BODY_R:
						shut[j * side + i] = mini(shut[j * side + i] + 1, 255)
						by_kind[kind].append(j * side + i)
	var high := PackedFloat32Array()
	high.resize(side * side)
	var steep := PackedByteArray()
	steep.resize(side * side)
	for j in side:
		for i in side:
			var at := Vector2((i + 0.5) * CELL - HALF, (j + 0.5) * CELL - HALF)
			high[j * side + i] = f.height_at(at.x, at.y)
			if i % 4 == 0 and j % 4 == 0:
				var hr := f.height_range(at.x, at.y, 0.7, 0.7)
				steep[j * side + i] = 1 if hr.y - hr.x > 0.55 else 0
	var start := int((vw.player_spawn.z + HALF) / CELL) * side + int((vw.player_spawn.x + HALF) / CELL)
	var seen := _fill(shut, high, side, start, f.water_level - 0.6)
	var slopes := 0
	var reached := 0
	var spots: Array[Vector2] = []
	var there := {}
	var lost: Array[Vector2i] = []
	for j in range(0, side, 4):
		for i in range(0, side, 4):
			if steep[j * side + i] == 1:
				slopes += 1
				var ok := _near(seen, side, i, j)
				if ok:
					there[Vector2i(i, j)] = true
				elif (last.get("there", {}) as Dictionary).has(Vector2i(i, j)):
					lost.append(Vector2i(i, j))
				reached += 1 if ok else 0
				if ok:
					spots.append(Vector2((i + 0.5) * CELL - HALF, (j + 0.5) * CELL - HALF))
	var free := 0
	for s in seen:
		free += s
	print("SLOPE %s: %d plants, %d boxes at a body's height; ground reached %d m2; of %d places on a slope %d reached (%.1f%%)" % [said, n, boxes, int(free * CELL * CELL), slopes, reached, 100.0 * reached / maxi(slopes, 1)])
	if not lost.is_empty():
		var under := 0
		for l: Vector2i in lost:
			under += 1 if shut[l.y * side + l.x] > 0 else 0
		print("SLOPE lost: %d places reached before and not now; on %d of them a plant stands, the others are walled in; %s" % [lost.size(), under, lost.map(func(q: Vector2i) -> String: return "(%.0f, %.0f)" % [(q.x + 0.5) * CELL - HALF, (q.y + 0.5) * CELL - HALF])])
		for kind: String in by_kind:
			var without := shut.duplicate()
			for c: int in by_kind[kind]:
				without[c] -= 1
			var open := _fill(without, high, side, start, f.water_level - 0.6)
			var back := 0
			for l2: Vector2i in lost:
				back += 1 if _near(open, side, l2.x, l2.y) else 0
			if back > 0:
				print("SLOPE lost: without %s %d of them are reached again" % [kind, back])
	# Bow lines: 25 m from each such place to the four sides, eye to breast.
	var space := vw.get_world_3d().direct_space_state
	var lines := 0
	var wood := 0
	var veiled := 0
	var by := {}                           # what stopped them
	var unseen: Array[String] = []         # stopped, and the line passes the drawn plant by more than an arrow's breadth and a half
	var widest := {}                       # kind -> by how much at most
	var shapes := {}                       # kind -> TriangleMesh of what is drawn
	for k in range(0, spots.size(), maxi(1, spots.size() / 1500)):
		for d: Vector2 in [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]:
			var a := Vector3(spots[k].x, f.height_at(spots[k].x, spots[k].y) + 1.55, spots[k].y)
			var e := spots[k] + d * 25.0
			var z := Vector3(e.x, f.height_at(e.x, e.y) + 1.2, e.y)
			var ground := false
			for m in range(1, 25):
				var w := a.lerp(z, m / 25.0)
				ground = ground or f.height_at(w.x, w.z) > w.y
			if ground:
				continue
			lines += 1
			var not_these: Array[RID] = []
			var leaves := false
			for tries in 24:
				var pq := PhysicsRayQueryParameters3D.create(a, z, 1, not_these)
				var hit := space.intersect_ray(pq)
				if hit.is_empty():
					break
				var who: Node = hit["collider"]
				if who.has_meta(Bank.SHOTS_PASS):
					leaves = true
				elif String(who.name).begins_with("Flora_"):
					wood += 1
					var body := who as StaticBody3D
					var at := body.shape_owner_get_transform(body.shape_find_owner(hit["shape"])).origin
					var its: Array = _whose(drawn, at)
					by[its[0]] = int(by.get(its[0], 0)) + 1
					var miss := _miss(ov, shapes, its, a, z) if its[0] != "" else 0.0
					if miss > 0.06:
						unseen.append("%s (%.1f, %.1f) by %.2f" % [its[0], at.x, at.z, miss])
						widest[its[0]] = maxf(float(widest.get(its[0], 0.0)), miss)
					break
				not_these.append(hit["rid"])
			veiled += 1 if leaves else 0
	print("SLOPE %s: %d bow lines of 25 m the ground leaves free: %d stopped by wood (%.1f%%), %d pass through leaves (%.1f%%)" % [said, lines, wood, 100.0 * wood / maxi(lines, 1), veiled, 100.0 * veiled / maxi(lines, 1)])
	print("SLOPE %s: stopped by %s; %d of them beside what is drawn, by at most %s: %s" % [said, by, unseen.size(), widest, unseen.slice(0, 8)])
	if now:
		await _cost(vw, spots)
		var near := INF
		var added: Array[Vector2] = []
		var kinds := {}
		for p: Vector2 in plants:
			if not before.has(p):
				added.append(p)
				near = minf(near, f.road_edge_at(p.x, p.y))
				kinds[plants[p]] = int(kinds.get(plants[p], 0)) + 1
		var gone := 0
		for p2: Vector2 in before:
			gone += 0 if plants.has(p2) else 1
		print("SLOPE %d plants came, %d went; the nearest new one stands %.1f m from a road's edge; %s" % [added.size(), gone, near, kinds])
		var ranked: Array = []
		for cj in range(-9, 10):
			for ci in range(-9, 10):
				var c := Vector2(ci, cj) * 24.0
				var cnt := 0
				for p3: Vector2 in added:
					cnt += 1 if p3.distance_to(c) < 24.0 else 0
				ranked.append([cnt, c])
		ranked.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
		for q3: Array in ranked.slice(0, 5):
			var to: Vector2 = q3[1]
			var best := Vector2.INF
			for j2 in range(-55, 56):
				for i2 in range(-55, 56):
					var p4 := Vector2(i2, j2) * 4.0
					if f.road_edge_at(p4.x, p4.y) > 0.0 or p4.distance_to(to) < 30.0 or p4.distance_to(to) >= best.distance_to(to):
						continue
					var clear := true
					for m2 in range(1, 20):
						var w2 := p4.lerp(to, m2 / 20.0)
						clear = clear and f.height_at(w2.x, w2.y) < lerpf(f.height_at(p4.x, p4.y) + 1.7, f.height_at(to.x, to.y) + 3.0, m2 / 20.0)
					if clear:
						best = p4
			print("SLOPE dense: %d new plants within 24 m of %s, seen from the road at %s" % [q3[0], to, best])
	return {"plants": plants, "there": there}


## [kind, how it stands] of the drawn plant whose solid box has its middle at `at`; "" if none.
func _whose(drawn: Dictionary, at: Vector3) -> Array:
	var best := 0.1
	var out: Array = ["", Transform3D.IDENTITY]
	for j in range(-1, 2):
		for i in range(-1, 2):
			for e: Array in drawn.get(Vector2i(floori(at.x) + i, floori(at.z) + j), []):
				var d := (e[0] as Vector3).distance_to(at)
				if d < best:
					best = d
					out = [e[1], e[2]]
	return out


## By how much the line a..z passes the plant as it is drawn (m): 0 if it meets it, 9 if by more than 60 cm.
func _miss(ov: VoxelOverworld, shapes: Dictionary, its: Array, a: Vector3, z: Vector3) -> float:
	var v: String = its[0]
	if not shapes.has(v):
		var arr: Array = ov.bank.arrays_of(v)
		var vv: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var faces := PackedVector3Array()
		for i: int in (arr[Mesh.ARRAY_INDEX] as PackedInt32Array):
			faces.append(vv[i])
		var tm := TriangleMesh.new()
		tm.create_from_faces(faces)
		shapes[v] = tm
	var inv := (its[1] as Transform3D).affine_inverse()
	var side := (z - a).cross(Vector3.UP).normalized()
	for by: float in [0.0, 0.03, 0.06, 0.1, 0.15, 0.2, 0.3, 0.45, 0.6]:
		for off: Vector3 in [side, -side, Vector3.UP, Vector3.DOWN]:
			if not (shapes[v] as TriangleMesh).intersect_segment(inv * (a + off * by), inv * (z + off * by)).is_empty():
				return by
	return 9.0


## The cells a walker reaches from `start`.
func _fill(shut: PackedByteArray, high: PackedFloat32Array, side: int, start: int, low: float) -> PackedByteArray:
	var seen := PackedByteArray()
	seen.resize(side * side)
	seen[start] = 1
	var todo := PackedInt32Array([start])
	while not todo.is_empty():
		var c := todo[todo.size() - 1]
		todo.remove_at(todo.size() - 1)
		for o: int in [-1, 1, -side, side]:
			var q := c + o
			if q < 0 or q >= side * side or absi(q % side - c % side) > 1 or seen[q] == 1 or shut[q] > 0 or absf(high[q] - high[c]) > STEP or high[q] < low:
				continue
			seen[q] = 1
			todo.append(q)
	return seen


## Whether he comes within a metre and a half of a cell.
func _near(seen: PackedByteArray, side: int, i: int, j: int) -> bool:
	for dj in range(maxi(-3, -j), mini(4, side - j)):
		for di in range(maxi(-3, -i), mini(4, side - i)):
			if seen[(j + dj) * side + i + di] == 1:
				return true
	return false


## What the boles of eight sides cost: the same lines and the same standing capsules asked in turn with them and with square boxes of
## their size in their place, five rounds of each; the middle one counts.
func _cost(vw: ValleyWorld, spots: Array[Vector2]) -> void:
	var f := vw.overworld.field
	var turned: Array = []                 # [body, shape owner, prism, box]
	var plain := 0
	var twin := {}                         # prism -> its box: shared as the prisms are
	for root_name: NodePath in [^"FloraCollision", ^"FloraWood"]:
		for b: StaticBody3D in vw.overworld.get_node(root_name).get_children():
			for own: int in b.get_shape_owners():
				var sh := b.shape_owner_get_shape(own, 0)
				if sh is BoxShape3D:
					plain += 1
					continue
				if not twin.has(sh):
					twin[sh] = Bank.shape_of(Bank.size_of(sh), false)
				turned.append([b, own, sh, twin[sh]])
	var space := vw.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.4
	body.height = 1.8
	var times := {"eight": [], "square": []}
	for turn in 10:
		var said := "eight" if turn % 2 == 0 else "square"
		for t: Array in turned:
			var b2 := t[0] as StaticBody3D
			b2.shape_owner_clear_shapes(t[1])
			b2.shape_owner_add_shape(t[1], t[2] if said == "eight" else t[3])
		for i in 3:
			await physics_frame
		var t0 := Time.get_ticks_usec()
		var asked := 0
		for k in range(0, spots.size(), maxi(1, spots.size() / 1500)):
			var y := f.height_at(spots[k].x, spots[k].y)
			var from := Vector3(spots[k].x, y + 1.5, spots[k].y)
			for a8 in 8:
				var to := from + Vector3(sin(a8 * TAU / 8.0), 0.05, cos(a8 * TAU / 8.0)) * 25.0
				space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
				asked += 1
		var t1 := Time.get_ticks_usec()
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.collision_mask = 1
		for k in range(0, spots.size(), maxi(1, spots.size() / 1500)):
			q.transform = Transform3D(Basis.IDENTITY, Vector3(spots[k].x, f.height_at(spots[k].x, spots[k].y) + 1.0, spots[k].y))
			for a8 in 8:
				q.motion = Vector3(sin(a8 * TAU / 8.0), 0.0, cos(a8 * TAU / 8.0)) * 2.0
				space.cast_motion(q)
		(times[said] as Array).append(Vector2(float(t1 - t0) / asked, float(Time.get_ticks_usec() - t1) / asked))
	var said2: Array[String] = []
	for w: String in times:
		var rays: Array = (times[w] as Array).map(func(v: Vector2) -> float: return v.x)
		var walks: Array = (times[w] as Array).map(func(v: Vector2) -> float: return v.y)
		rays.sort()
		walks.sort()
		said2.append("%s: %.2f us a line, %.2f us a walker's step of 2 m" % [w, rays[2], walks[2]])
	print("SLOPE cost: %d shapes in the valley, %d of them of eight sides from %d kinds; %s" % [plain + turned.size(), turned.size(), twin.size(), "; ".join(said2)])
	# As they were, for whoever asks after.
	for t3: Array in turned:
		(t3[0] as StaticBody3D).shape_owner_clear_shapes(t3[1])
		(t3[0] as StaticBody3D).shape_owner_add_shape(t3[1], t3[2])
	await physics_frame
