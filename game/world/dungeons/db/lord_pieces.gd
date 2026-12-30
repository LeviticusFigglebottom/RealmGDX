class_name LordPieces
extends Node3D
## Pieces of a lord's hall that have a state (docs/cloud/db/LORDS_THREE.md). The form is agreed with the PC's dungeons lane
## (LordBowls reads the bowls of the same list):
##   plan.mission.boss.lord.pieces = [{id, kind, at: [x, z] (the level's own voxels), states: [first, ...], on: {event: state, or "+" for the next},
##                                     tall?, half?: [x, z] voxels, high?: voxels, roof?: {lo: [x, z], hi: [x, z]}, heap?: {lo, hi}}]
## This class has the kinds in MINE. A standing piece is stone to everybody: blows, arrows and looks stop at it, bodies go round it
## (DungeonBestiary._walls, DungeonPaths.shut_door), the hero cannot pass. A pillar that goes "down" brings its part of the roof with it,
## `fall` seconds later, on whoever stands there, friend or foe; the heap stays.
## The static half is pure; the node hangs under DbBossLive and is asked with the fight's clock.

const MINE := ["pillar", "stone", "wheel", "quay"]
const S := 0.0625
const DOWN := "down"
const HIGH := 112                       # voxels, when neither the piece nor its room says more
const STUMP := 9
const GRIT := 260                          # pieces of it that run out of a roof before it comes

signal changed(id: String, was: String, now: String)
signal fell(id: String, hurt: Array)      # its roof is on the floor

var live: DbBossLive
var specs: Dictionary = {}                 # id -> piece
var state: Dictionary = {}                 # id -> its state
var falls: Array = []                      # [{id, at (sim time), roof: [lo, hi]}] on their way
var _org := Vector3i.ZERO
var _floor := 0
var _off := Vector3.ZERO
var _drawn := false
var _ceil := HIGH
var _shown: Dictionary = {}                # id -> Node3D
var _laid: Dictionary = {}                 # id -> [lo, hi] of the voxels it put into the level's stone
var _shades: Dictionary = {}               # id -> MeshInstance3D: where it will come down


# ------------------------------------------------------------------ pure

static func of(plan: Dictionary) -> Array:
	var lord: Dictionary = ((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("lord", {})
	return (lord.get("pieces", []) as Array).filter(func(p: Dictionary) -> bool: return MINE.has(String(p.get("kind", ""))))


static func has_kind(plan: Dictionary, kind: String) -> bool:
	return of(plan).any(func(p: Dictionary) -> bool: return String(p.kind) == kind)


## The state event `ev` takes `piece` to from `now`; `now` itself when it means nothing to it.
static func next_of(piece: Dictionary, now: String, ev: String) -> String:
	var to := String((piece.get("on", {}) as Dictionary).get(ev, ""))
	var all: Array = piece.get("states", [])
	if to == "+":
		var i := all.find(now)
		return String(all[i + 1]) if i >= 0 and i + 1 < all.size() else now
	return to if all.has(to) else now


## Four pillars on a square about the middle of `room` (a plan's room: lo, hi), `gap` voxels from middle to middle, each with its
## quarter of the roof and the heap that will lie there. For whoever lays a hall out, and for the tests.
static func square(room: Dictionary, gap := 144, half := 12) -> Array:
	var lo: Vector3i = room.lo
	var hi: Vector3i = room.hi
	var mx := (lo.x + hi.x) / 2
	var mz := (lo.z + hi.z) / 2
	var out: Array = []
	for i in 4:
		var sx := 1 if i % 2 == 1 else -1
		var sz := 1 if i / 2 == 1 else -1
		var x := mx + sx * gap / 2
		var z := mz + sz * gap / 2
		var rx := [mini(mx + sx * 16, hi.x - 6 if sx > 0 else lo.x + 6), maxi(mx + sx * 16, hi.x - 6 if sx > 0 else lo.x + 6)]
		var rz := [mini(mz + sz * 16, hi.z - 6 if sz > 0 else lo.z + 6), maxi(mz + sz * 16, hi.z - 6 if sz > 0 else lo.z + 6)]
		out.append({id = "p%d" % i, kind = "pillar", at = [x, z], half = [half, half], states = ["whole", "cracked", DOWN], on = {stroke = "+", tear = DOWN},
			roof = {lo = [rx[0], rz[0]], hi = [rx[1], rz[1]]}, heap = {lo = [x - 30, z - 30], hi = [x + 30, z + 30]}})
	return out


## Standing stones about the middle of `room`, `n` of them on a bow `r` voxels from it, each good for two breaths.
static func bow(room: Dictionary, n := 3, r := 128, half := 16) -> Array:
	var mid: Vector3 = (Vector3(room.lo as Vector3i) + Vector3(room.hi as Vector3i)) * 0.5
	var out: Array = []
	for i in n:
		var a := PI * 0.5 + TAU * float(i) / float(n)
		out.append({id = "s%d" % i, kind = "stone", at = [int(mid.x + cos(a) * r), int(mid.z + sin(a) * r)], half = [half, 7 + half / 4], high = 50, states = ["whole", "glowing", DOWN], on = {breath = "+"}})
	return out


## Four quays of a metre round the middle of `room`, `r` voxels from it, and a wheel by the wall beside the first.
static func quays(room: Dictionary, r := 112) -> Array:
	var mid: Vector3 = (Vector3(room.lo as Vector3i) + Vector3(room.hi as Vector3i)) * 0.5
	var out: Array = []
	for i in 4:
		var way: Vector2i = [Vector2i(0, -r), Vector2i(r, 0), Vector2i(0, r), Vector2i(-r, 0)][i]
		var x := int(mid.x) + way.x
		var z := int(mid.z) + way.y
		out.append({id = "q%d" % i, kind = "quay", at = [x, z], half = [30, 16] if i % 2 == 0 else [16, 30], high = 16, states = ["stands"], on = {}})
	out.append({id = "wheel", kind = "wheel", at = [int(mid.x) + 62, int(mid.z) - r], half = [5, 5], high = 20, states = ["runs", "held"], on = {key = "held", glass = "runs"}})
	return out


## What is wrong with the pieces of `plan` in its boss's room: a piece outside it, two in one another, one in the way of a door, states nobody can reach.
static func violations(plan: Dictionary) -> Array[String]:
	var v: Array[String] = []
	var b: Dictionary = (plan.mission as Dictionary).boss
	var L: Dictionary = plan.levels[int(b.level)]
	var r: Dictionary = L.rooms[String(b.room)]
	var r0: Vector3i = r.lo                                   # (workers lay the halls out: every number here has its type, op_lint)
	var r1: Vector3i = r.hi
	var seen := {}
	var boxes: Array = []
	for p: Dictionary in of(plan):
		var id := String(p.id)
		if seen.has(id):
			v.append("%s:twice" % id)
		seen[id] = true
		if String(p.kind) != "quay" and ((p.get("states", []) as Array).size() < 2 or (p.get("on", {}) as Dictionary).is_empty()):
			v.append("%s:nothing_happens_to_it" % id)
		for ev: String in p.get("on", {}):
			if String(p.on[ev]) != "+" and not (p.states as Array).has(String(p.on[ev])):
				v.append("%s:unknown_state:%s" % [id, p.on[ev]])
		for what: Array in [_box(p), _rect(p.get("heap", {}))]:
			if what.is_empty():
				continue
			var lo: Vector2i = what[0]
			var hi: Vector2i = what[1]
			if lo.x < r0.x + 4 or lo.y < r0.z + 4 or hi.x > r1.x - 4 or hi.y > r1.z - 4:
				v.append("%s:out_of_the_room" % id)
			for e: Dictionary in L.edges:
				if String(e.a) != String(r.id) and String(e.b) != String(r.id):
					continue
				var path: Array = e.path
				if path.is_empty():
					continue
				var d: Vector3i = path[0] if String(e.a) == String(r.id) else path[-1]
				if Vector2(d.x, d.z).distance_to(Vector2(clampf(d.x, lo.x, hi.x), clampf(d.z, lo.y, hi.y))) < 40.0:
					v.append("%s:before_a_door:%s" % [id, e.id])
		var bx := _box(p)
		var b0: Vector2i = bx[0]
		var b1: Vector2i = bx[1]
		for o: Array in boxes:
			var o0: Vector2i = o[0]
			var o1: Vector2i = o[1]
			if b0.x < o1.x + 20 and b1.x > o0.x - 20 and b0.y < o1.y + 20 and b1.y > o0.y - 20:
				v.append("%s:too_near_another" % id)
		boxes.append(bx)
	return v


## [lo, hi) of a standing piece on the floor's plan.
static func _box(p: Dictionary) -> Array:
	var h: Array = p.get("half", [12, 12])
	return [Vector2i(int(p.at[0]) - int(h[0]), int(p.at[1]) - int(h[1])), Vector2i(int(p.at[0]) + int(h[0]), int(p.at[1]) + int(h[1]))]


static func _rect(d: Dictionary) -> Array:
	return [Vector2i(int(d.lo[0]), int(d.lo[1])), Vector2i(int(d.hi[0]), int(d.hi[1]))] if d.has("lo") else []


# ------------------------------------------------------------------ in the hall

static func make(of_live: DbBossLive, saved: Dictionary = {}, drawn := false) -> LordPieces:
	var list := of(of_live.plan)
	if list.is_empty():
		return null
	var n := LordPieces.new()
	n.name = "LordPieces"
	n.live = of_live
	n.top_level = true
	n._drawn = drawn
	n._off = ValleySiteDungeons.local_off_of((of_live.built.volume as VoxelVolume).get_size())
	var rm: Dictionary = (of_live.built.rooms as Dictionary).get(String(of_live.card.room), {})
	n._org = of_live.built.get("origin", Vector3i.ZERO)
	n._floor = int(rm.floor_y) - n._org.y
	n._ceil = clampi(int((rm.hi as Vector3i).y) - int(rm.floor_y), 40, 200)
	for p: Dictionary in list:
		n.specs[String(p.id)] = p
		var was := String(saved.get(String(p.id), ""))
		n.state[String(p.id)] = was if (p.states as Array).has(was) else String(p.states[0])
		n._stand(String(p.id))
	return n


func standing() -> Array:
	return state.keys().filter(func(id: String) -> bool: return String(state[id]) != DOWN)


func count(what: String) -> int:
	return state.values().count(what)


## Event `ev` meets piece `id`. True when it took it to another state. `fall_s`: how long its roof holds yet.
func happens(id: String, ev: String, fall_s := 1.2) -> bool:
	if not specs.has(id):
		return false
	var was := String(state[id])
	var to := next_of(specs[id], was, ev)
	if to == was:
		return false
	state[id] = to
	var over := to == DOWN and (specs[id] as Dictionary).has("roof")
	if over:                                       # (before it is stood anew: until its roof has come there is a stump and no heap)
		falls.append({id = id, at = live.best.sim_time + fall_s, roof = _rect((specs[id] as Dictionary).roof), warned = live.best.sim_time, voice = live.grit_runs(roof_world(id))})
	_stand(id)
	if over:
		_shade(id, fall_s)
	changed.emit(id, was, to)
	return true


## The standing piece a stroke from `cell` along `yaw` meets within `reach` cells of its middle, "" for none. The nearest one.
func met(cell: Vector3, yaw: float, reach: float, cone_deg: float, ev: String) -> String:
	var best_id := ""
	var bd := INF
	for id: String in standing():
		if next_of(specs[id], String(state[id]), ev) == String(state[id]):
			continue
		var b := _box(specs[id])
		var at := Vector2(clampf(cell.x, b[0].x, b[1].x), clampf(cell.z, b[0].y, b[1].y))
		var to := at - Vector2(cell.x, cell.z)
		var d := to.length()
		var wide := deg_to_rad(maxf(cone_deg, 20.0) * 0.5) + atan2(float((b[1] - b[0]).x) * 0.5, maxf(d, 8.0)) if cone_deg > 0.0 else PI
		if d <= reach and d < bd and (d < 4.0 or absf(angle_difference(yaw, atan2(to.x, to.y))) <= wide):
			bd = d
			best_id = id
	return best_id


## The standing piece or heap a body of `r` cells runs into as it goes from `a` to `c`: not one it only stands by, or leaves.
func in_the_way(a: Vector3, c: Vector3, r: float) -> String:
	for id: String in specs:
		var b := _solid(id)
		if not b.is_empty() and _gap(b, c) < r and _gap(b, c) < _gap(b, a) - 0.1:
			return id
	return ""


## Does a standing piece or a heap take the floor at `c`, with `room` cells about it?
func takes(c: Vector3, room := 5.0) -> bool:
	for id: String in specs:
		var b := _solid(id)
		if not b.is_empty() and _gap(b, c) < room:
			return true
	return false


static func _gap(b: Array, c: Vector3) -> float:
	return Vector2(c.x - clampf(c.x, b[0].x, b[1].x), c.z - clampf(c.z, b[0].y, b[1].y)).length()


## The part of the floor `id` takes up now ([] none).
func _solid(id: String) -> Array:
	if String(state[id]) != DOWN:
		return _box(specs[id])
	if falls.any(func(f: Dictionary) -> bool: return String(f.id) == id):
		return []                                 # (the stump is a step; its roof is still up)
	return _rect((specs[id] as Dictionary).get("heap", {}))


## With the fight's clock: what is due comes down. `hurt` (Callable(id, roof [lo, hi] cells)) does to bodies what a roof does.
func tick(now: float, hurt: Callable) -> void:
	for f: Dictionary in falls.duplicate():
		if now < float(f.at):
			DbBossLive.grit_nears(f.get("voice"), float(f.at) - now, float(f.at) - float(f.get("warned", now)))
			continue
		falls.erase(f)
		DbBossLive.grit_ends(f.get("voice"))
		var got: Array = hurt.call(String(f.id), f.roof)
		_clear(String(f.id))
		fell.emit(String(f.id), got)


## The middle of the floor (world) on which the roof of `id` comes down; of a piece without one, its own.
func roof_world(id: String) -> Vector3:
	var b := _rect((specs[id] as Dictionary).get("roof", {}))
	if b.is_empty():
		b = _box(specs[id])
	return ValleyWorld.dungeon_origin(live.slot) + (Vector3((b[0].x + b[1].x) * 0.5, _floor, (b[0].y + b[1].y) * 0.5) + _off) * S


## The heap is there: whoever stands in it is set beside it.
func _clear(id: String) -> void:
	if _shades.has(id):
		(_shades[id] as Node).queue_free()
		_shades.erase(id)
	_stand(id)
	var b := _solid(id)
	if b.is_empty():
		return
	for row: Dictionary in live.best._rows:
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a):
			var c := beside(live.best.world_to_cell(a.global_position), b)
			if c.is_finite():
				a.global_position = live.best.cell_to_world(c)
	for rec: Dictionary in live.best.occupants:
		var c := beside(rec.cell as Vector3, b)
		if c.is_finite():
			rec.cell = c


## The nearest place with room beside box `b` for whoever stands at `c` in it; INF when he does not.
func beside(c: Vector3, b: Array) -> Vector3:
	if absf(c.y - _floor) > 40.0 or c.x < b[0].x - 6 or c.x > b[1].x + 6 or c.z < b[0].y - 6 or c.z > b[1].y + 6 or live.best.paths == null:
		return Vector3.INF
	var got := Vector3.INF
	for r in range(0, 90, 4):
		for a in 24:
			var p := c + Vector3(sin(TAU * a / 24.0), 0, cos(TAU * a / 24.0)) * r
			if live.best.paths.room_at(p) and (not got.is_finite() or p.distance_squared_to(c) < got.distance_squared_to(c)):
				got = Vector3(p.x, live.best.paths.stand(p), p.z)
		if got.is_finite():
			break
	return got


## The state of every piece that is not as it was, for the save: {id: state}.
func to_save() -> Dictionary:
	var out := {}
	for id: String in state:
		if id != "lord" and String(state[id]) != String((specs[id] as Dictionary).states[0]):
			out[id] = String(state[id])
	return out


# ------------------------------------------------------------------ its stone

## Puts piece `id` as it is now into what stops blows, bodies and the hero, and draws it.
func _stand(id: String) -> void:
	var p: Dictionary = specs[id]
	var walls: VoxelVolume = live.best._walls if live.best != null else null
	var full := _box(p)
	if walls != null and _laid.has(id):                        # (only what this class put there)
		walls.fill_box(_laid[id][0], _laid[id][1], 0)
		_laid.erase(id)
	if live.best != null and live.best.paths != null:
		live.best.paths.open_door("lord:" + id)
	if _shown.has(id):
		(_shown[id] as Node).queue_free()
		_shown.erase(id)
	var b := _solid(id)
	var down := String(state[id]) == DOWN
	var high := (36 if down else _high(p))
	if not b.is_empty():
		if walls != null:
			_laid[id] = [Vector3i(b[0].x, _floor, b[0].y), Vector3i(b[1].x - 1, _floor + high - 1, b[1].y - 1)]
			walls.fill_box(_laid[id][0], _laid[id][1], int(_ids(&"drock")[0]))
		if live.best != null and live.best.paths != null:
			live.best.paths.shut_door("lord:" + id, Vector3i(b[0].x, _floor, b[0].y), Vector3i(b[1].x, _floor + high, b[1].y))
	var n := Node3D.new()
	n.name = "Piece_" + id
	add_child(n)
	_shown[id] = n
	if not b.is_empty():
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(b[1].x - b[0].x, high, b[1].y - b[0].y) * S
		cs.shape = bx
		body.add_child(cs)
		n.add_child(body)
		_place(body, Vector3((b[0].x + b[1].x) * 0.5, _floor + high * 0.5, (b[0].y + b[1].y) * 0.5))
	if _drawn:
		_draw_piece(n, p, String(state[id]), b if down else full)


func _place(n: Node3D, cell: Vector3) -> void:
	n.position = ValleyWorld.dungeon_origin(live.slot) + (cell + _off) * S       # (with nobody of the level left alive, too)


func _high(p: Dictionary) -> int:
	return int(p.get("high", _ceil))


## The first palette group whose name holds `word`, else the stone.
func pal_group(word: StringName) -> Array:
	for g: Variant in (live.built.pal as VoxelPalette).groups:
		if String(g).contains(String(word)) and not ((live.built.pal as VoxelPalette).groups[g] as Array).is_empty():
			return (live.built.pal as VoxelPalette).groups[g]
	return _ids(&"drock")


func _ids(group: StringName) -> Array:
	var pal := live.built.pal as VoxelPalette
	return pal.groups.get(group, pal.groups[&"drock"])


## A pillar of cut courses, wider at its foot and its head; cracked: split from top to foot; down: a stump, and the heap when its roof has come.
## Stand-ins in the level's own stone: the look is the PC's to better.
func _draw_piece(n: Node3D, p: Dictionary, st: String, b: Array) -> void:
	var vol := VoxelVolume.new()
	var high := _high(p)
	var pad := 4
	var w: Vector2i = b[1] - b[0] if not b.is_empty() else _box(p)[1] - _box(p)[0]
	var lo: Vector2i = b[0] if not b.is_empty() else _box(p)[0]
	var tall := (44 if st == DOWN else high)
	vol.create(Vector3i(w.x + pad * 2, tall, w.y + pad * 2))
	(live.built.pal as VoxelPalette).apply_to(vol)
	var rock := _ids(&"drock")
	var mortar := _ids(&"dmortar")
	var far := Vector3i(w.x + pad * 2 - 1, 0, w.y + pad * 2 - 1)
	if st == DOWN:
		if b.is_empty():
			vol.fill_box(Vector3i(pad, 0, pad), Vector3i(pad + w.x - 1, STUMP - 1, pad + w.y - 1), int(rock[0]))
		else:
			for x in range(0, w.x, 2):                         # a mound of small stuff, high in the middle and ragged at its foot
				for z in range(0, w.y, 2):
					var r := Vector2((x - w.x * 0.5) / (w.x * 0.5), (z - w.y * 0.5) / (w.y * 0.5)).length()
					var lump := VoxelVolume.hash3(x / 8, 5, z / 8) * 0.6 + VoxelVolume.hash3(x / 4, 7, z / 4) * 0.4
					var h := int((1.05 - r) * 30.0 * (0.45 + 0.8 * lump))
					if h > 0:
						vol.fill_box(Vector3i(pad + x, 0, pad + z), Vector3i(pad + x + 1, h - 1, pad + z + 1), int(rock[int(VoxelVolume.hash3(x / 6, h / 5, z / 6) * 0.999 * rock.size())]))
			for i in 26:                                       # and what came down in one piece, half sunk in it
				var h1 := VoxelVolume.hash3(i, 3, 7) * 0.999
				var h2 := VoxelVolume.hash3(i, 11, 5) * 0.999
				var h3 := VoxelVolume.hash3(i, 17, 2) * 0.999
				var sz := Vector3i(5 + int(h1 * 8.0), 4 + int(h3 * 6.0), 5 + int(h2 * 8.0))
				var at := Vector3i(pad + int(h2 * maxf(1.0, w.x - sz.x)), 0, pad + int(h3 * maxf(1.0, w.y - sz.z)))
				var off := Vector2(at.x + sz.x * 0.5 - pad - w.x * 0.5, at.z + sz.z * 0.5 - pad - w.y * 0.5).length() / maxf(w.x * 0.5, 1.0)
				at.y = int(clampf(1.0 - off, 0.0, 1.0) * 20.0)
				vol.fill_box(Vector3i(at.x, maxi(0, at.y - 3), at.z), at + sz - Vector3i.ONE, int(rock[i % rock.size()]))
	elif bool(p.get("figure", false)):                         # a great one on one knee, his arms up, and the roof on them
		var r0 := int(rock[0])
		var r1 := int(rock[1 % rock.size()])
		var m := Vector2i(pad + w.x / 2, pad + w.y / 2)
		for part: Array in [[-10, 0, -8, -3, 12, 12, r0], [2, 0, -8, 9, 22, 2, r0], [2, 18, -2, 9, 23, 12, r0], [-11, 12, -8, 11, 44, 6, r1], [-6, 42, -5, 6, 54, 6, r0],
				[-13, 34, -5, -8, high - 6, 1, r0], [8, 34, -5, 13, high - 6, 1, r0], [-13, high - 7, -9, 13, high - 1, 9, r1]]:
			vol.fill_box(Vector3i(m.x + part[0], part[1], m.y + part[2]), Vector3i(m.x + part[3], maxi(part[4], part[1] + 1), m.y + part[5]), part[6])
	else:
		vol.fill_box(Vector3i(pad, 0, pad), Vector3i(pad + w.x - 1, high - 1, pad + w.y - 1), int(rock[0]))
		var y := 0
		var k := 0
		while y < high:                                            # courses, each of another stone, a line of mortar between
			var h := 7 + int(VoxelVolume.hash3(k, 1, lo.x) * 4.0)
			vol.fill_box(Vector3i(pad, y, pad), Vector3i(pad + w.x - 1, mini(y + h, high) - 1, pad + w.y - 1), int(rock[k % rock.size()]))
			if y + h < high:
				vol.fill_box(Vector3i(pad, y + h, pad), Vector3i(pad + w.x - 1, y + h, pad + w.y - 1), int(mortar[0]))
			y += h + 1
			k += 1
		vol.fill_box(Vector3i(1, 0, 1), Vector3i(far.x - 1, 6, far.z - 1), int(rock[1 % rock.size()]))
		vol.fill_box(Vector3i(0, high - 9, 0), Vector3i(far.x, high - 1, far.z), int(rock[2 % rock.size()]))
		if st == "glowing":                                       # it has had one breath: molten along its courses
			var hot: Array = pal_group(&"ember")
			for gy in range(3, high - 6, 9):
				vol.fill_box(Vector3i(pad - 1, gy, pad - 1), Vector3i(pad + w.x, gy, pad + w.y), int(hot[gy % hot.size()]))
		if st == "cracked":
			var cx := pad + w.x / 2
			for yy in range(0, high):
				cx = clampi(cx + int(VoxelVolume.hash3(yy / 3, 9, lo.y) * 3.0) - 1, pad + 3, pad + w.x - 4)
				vol.fill_box(Vector3i(cx, yy, 0), Vector3i(cx + 1, yy, pad + 2), 0)
				vol.fill_box(Vector3i(cx, yy, far.z - pad - 2), Vector3i(cx + 1, yy, far.z), 0)
				vol.fill_box(Vector3i(0, yy, cx), Vector3i(pad + 2, yy, cx + 1), 0)
				vol.fill_box(Vector3i(far.x - pad - 2, yy, cx), Vector3i(far.x, yy, cx + 1), 0)
	var size := vol.get_size()
	var mi := MeshInstance3D.new()
	mi.mesh = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(size.x, size.z), S, Vector3.ZERO)
	ValleySiteDungeons._dress_mesh(mi, live.sd.world.get(&"dungeon_view") if live.sd != null and live.sd.world != null else null)
	n.add_child(mi)
	_place(mi, Vector3(lo.x - pad, _floor, lo.y - pad))
	if st == DOWN and not b.is_empty() and p.has("roof"):          # the roof over it is gone: the day comes in, and one sees where it lies
		var day := SpotLight3D.new()
		day.light_color = Color(0.74, 0.84, 1.0)                   # theme-lint: ok (the sky)
		day.light_energy = 7.0
		day.spot_range = (high + 24) * S
		day.spot_angle = 34.0
		day.shadow_enabled = false
		day.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		n.add_child(day)
		_place(day, Vector3((b[0].x + b[1].x) * 0.5, _floor + high - 2, (b[0].y + b[1].y) * 0.5))


## A shade on the floor where the roof will come down, darker as it comes nearer.
func _shade(id: String, secs: float) -> void:
	if not _drawn:
		return
	var b := _rect((specs[id] as Dictionary).roof)
	var q := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(b[1] - b[0]) * S
	q.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.02, 0.02, 0.03, 0.15)          # theme-lint: ok (a shadow)
	q.material_override = m
	add_child(q)
	_place(q, Vector3((b[0].x + b[1].x) * 0.5, _floor + 0.6, (b[0].y + b[1].y) * 0.5))
	if q.is_inside_tree():
		q.create_tween().tween_property(m, "albedo_color:a", 0.72, secs)
	_shades[id] = q
	# grit runs out of the roof over all of it, thicker and thicker, and lies pale on the floor: that is seen in the dark as well
	var grit := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * S * 1.6
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.72, 0.68, 0.6)                # theme-lint: ok (dust)
	gm.emission_enabled = true                               # (a little of its own: a warning no lamp decides about)
	gm.emission = Color(0.3, 0.28, 0.24)                     # theme-lint: ok (dust)
	cube.material = gm
	mm.mesh = cube
	mm.instance_count = GRIT
	grit.multimesh = mm
	q.add_child(grit)
	var wide := Vector2(b[1] - b[0]) * S
	var high := (_ceil - 4) * S
	var falls_at := func(k: float) -> void:
		var t := k * secs
		for i in GRIT:
			var born := secs * pow(VoxelVolume.hash3(i, 1, 9), 0.6) * 0.9
			var x := (VoxelVolume.hash3(i, 2, 5) - 0.5) * wide.x
			var z := (VoxelVolume.hash3(i, 3, 7) - 0.5) * wide.y
			var y := high - 4.9 * maxf(0.0, t - born) * maxf(0.0, t - born)
			mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * (0.001 if t < born else 1.0)), Vector3(x, maxf(y, 0.02), z)))
	falls_at.call(0.0)
	if q.is_inside_tree():
		q.create_tween().tween_method(falls_at, 0.0, 1.0, secs)
