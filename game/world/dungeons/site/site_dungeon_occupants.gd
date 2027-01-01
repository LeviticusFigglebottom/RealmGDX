class_name SiteDungeonOccupants
extends RefCounted
## Where the occupants of one built level of a site dungeon stand (pure data, no nodes; safe on a worker).
##
## Every pack of the plan (`occupants.packs[]`, PLAN_FORMAT.md) stands in the room the planner gave it: guards on the
## spine, lairs in set pieces and side rooms, the boss and its escort in the boss room. Bodies stand on cells of the
## walk flood (SiteDungeonWalk.lint(..., {keep_reach = true}).reach), off the walls, apart from each other, clear of
## the way in, of link stands (stairs, shafts, lifts) and of mission points (keys, levers, rewards). A room too small
## for its pack relaxes the spacing in steps (a spire storey is tight); a room with no stand cell at all hands its pack
## to the nearest room that has one, and says so in `moved`. DungeonOccupants (the Hollowbone Barrow's placer) is not
## used: its rules are the barrow's (one lair per species, ids every barrow save holds) and must not change.
##
## Determinism: SiteRng on the plan's own seed, keyed by level and pack index. Core code: species ids come from the plan.

const ROOM_MARGIN := 5
const SEAT_CLEAR := 28.0          # cells between a lord's seat and whoever stands there already
const SPACING := [28.0, 20.0, 14.0, 10.0, 7.0, 5.0]   # tried in order until the pack fits
const ENTRANCE_CLEAR := [48.0, 32.0, 20.0]
const POINT_CLEAR := 10.0                 # nor on a key, lever, reward or stair landing
const TRIES := 24
const KEY := 0x0CC


## `b`: SiteDungeonBuilder.build_level(p, level). `reach`: the walk flood (volume-local stand cells).
## Returns {ok, occupants [{id, pack_key, species, role, boss, room_id, cell, yaw}], moved [{pack_key, to}] (bodies
## spilled to a neighbouring room), trimmed [body ids a tight level had no stand for; every pack keeps one], errors,
## spared (bodies left out of a full pack of the heaviest: DelveNumbers.crowd),
## layout_hash}. `cell` is volume-local, like the flood.
static func plan(p: Dictionary, level: int, b: Dictionary, reach: Dictionary) -> Dictionary:
	var out := {ok = false, occupants = [], moved = [], trimmed = [], errors = [], layout_hash = ""}
	if b.is_empty() or reach.is_empty():
		(out.errors as Array).append("empty_build_or_reach")
		return out
	var origin: Vector3i = b.get("origin", Vector3i.ZERO)
	var rooms: Dictionary = b.get("rooms", {})
	var ent: Vector3 = Vector3((b.get("entrance_pos", Vector3i.ZERO) as Vector3i) - origin)
	var avoid: Array[Vector3] = []
	for v: Variant in (b.get("link_points", {}) as Dictionary).values():
		avoid.append(Vector3((v as Vector3i) - origin))
	for m: Variant in (b.get("mission_points", {}) as Dictionary).values():
		avoid.append(Vector3(((m as Dictionary).get("was", (m as Dictionary).pos) as Vector3i) - origin))

	var rids: Array = rooms.keys()
	rids.sort()
	var cells := _cells_by_room(rooms, rids, reach, origin)

	var doors: Array = []                    # [low, high] of every shut door, gate and seal, in the level's own cells
	for bl: Dictionary in b.get("blockers", []):
		doors.append([Vector3((bl.lo as Vector3i) - origin), Vector3((bl.hi as Vector3i) - origin)])

	var packs: Array = []
	for pk: Dictionary in (p.get("occupants", {}) as Dictionary).get("packs", []):
		if int(pk.get("level", -1)) == level:
			packs.append(pk)
	var R := SiteRng.new(int(p.get("seed", 0)), KEY).fork(level)
	var placed: Array[Vector3] = []
	var occ: Array = []
	var spared := 0
	for pi in packs.size():
		var pk: Dictionary = packs[pi]
		var pr := R.fork(pi)
		var key := SiteDungeonSave.pack_key(pk)
		var rid := String(pk.get("room", ""))
		if not cells.has(rid) or (cells[rid] as Array).is_empty():
			var to := _nearest_with_cells(rooms, rid, cells)
			if to == "":
				(out.errors as Array).append("no_room_for:%s" % key)
				continue
			(out.moved as Array).append({pack_key = key, to = to})
			rid = to
		var bodies: Array = []
		var n := maxi(1, pr.ir(pk.get("count", [1, 1])))
		for k in n:
			bodies.append(String(pk.species))
		if String(pk.get("role", "")) == "boss":
			var esc := pr.ir(pk.get("escort", [0, 0]))
			var esc_sp := String(pk.get("live_species", ""))
			for k in esc:
				bodies.append(esc_sp if esc_sp != "" else String(pk.species))
		var pool: Array = cells[rid]
		var got := 0
		for bi in bodies.size():
			var cell := _place(pool, pr, placed, avoid, ent)
			var at := rid
			var stand := SiteScenes.stand(pk, bi, pool)      # laid out by hand: he stands where the author put him
			if stand.x >= 0:
				cell = stand
			if cell.x < 0:
				# The room is full: the body waits in the nearest room that has a free stand (spill, not failure).
				for nb: String in _neighbours(rooms, rid, cells):
					cell = _place(cells[nb], pr, placed, avoid, ent)
					if cell.x >= 0:
						at = nb
						(out.moved as Array).append({pack_key = key, to = nb})
						break
			if cell.x < 0:
				# No stand left anywhere near: a tight place fields fewer bodies (the pack keeps at least one).
				(out.trimmed as Array).append("%s#%d" % [key, bi])
				continue
			if _by_a_door(cell, doors):              # nobody stands with his nose to a shut door: he waits a few steps back
				var clear: Array = (cells[at] as Array).filter(func(c2: Vector3i) -> bool: return not _by_a_door(c2, doors))
				var back := _place(clear, pr.fork(77 + bi), placed, avoid, ent)
				if back.x >= 0:
					cell = back
			if bi == 0 and stand.x < 0 and at == rid and String(pk.get("role", "")) == "boss" and String(p.get("preset", "")) != "":
				cell = _seat(pool, rooms[rid], origin, placed, cell)
			got += 1
			placed.append(Vector3(cell))
			if bi >= DelveNumbers.crowd(pk, int(p.get("tier", 1))):
				spared += 1                          # (his stand is kept, so everybody else stands where he stood before)
				continue
			occ.append({id = "%s#%d" % [key, bi], pack_key = key, species = String(bodies[bi]), role = String(pk.get("role", "")),
				boss = String(pk.get("role", "")) == "boss" and bi == 0, room_id = at, cell = cell,
				yaw = snappedf(lerpf(-PI, PI, pr.f()), 0.0001)})
			SiteScenes.lay(occ.back(), pk, bi)
		if got == 0:
			(out.errors as Array).append("unplaced:%s" % key)
	out.occupants = occ
	out["spared"] = spared
	out.layout_hash = layout_hash(occ)
	out.ok = (out.errors as Array).is_empty() and (packs.is_empty() or not occ.is_empty())
	return out


static func layout_hash(occ: Array) -> String:
	var rows: Array[String] = []
	for o: Dictionary in occ:
		var c: Vector3i = o.cell
		rows.append("%s|%s|%s|%d,%d,%d|%.4f" % [String(o.id), String(o.species), String(o.room_id), c.x, c.y, c.z, float(o.yaw)])
	return RealmRng.hash_variant(rows)


## Stand cells per room: inside the room's box less the margin, near its floor, with room to stand round them.
static func _cells_by_room(rooms: Dictionary, rids: Array, reach: Dictionary, origin: Vector3i) -> Dictionary:
	var boxes: Array = []
	var cells := {}
	for rid: Variant in rids:
		var r: Dictionary = rooms[rid]
		var lo: Vector3i = (r.lo as Vector3i) - origin
		var hi: Vector3i = (r.hi as Vector3i) - origin
		var m := mini(ROOM_MARGIN, maxi(1, mini(hi.x - lo.x, hi.z - lo.z) / 6))
		boxes.append([String(rid), lo.x + m, hi.x - m, lo.z + m, hi.z - m, int(r.floor_y) - origin.y])
		cells[String(rid)] = []
	var keys: Array = reach.keys()
	keys.sort()
	for pv: Variant in keys:
		var q: Vector3i = pv
		for bx: Array in boxes:
			if q.x < int(bx[1]) or q.x > int(bx[2]) or q.z < int(bx[3]) or q.z > int(bx[4]):
				continue
			if q.y < int(bx[5]) - 3 or q.y > int(bx[5]) + 6:
				continue
			if _clear(reach, q):
				(cells[String(bx[0])] as Array).append(q)
			break
	return cells


## Does who stands at `c` stand nearer than DOOR_CLEAR to a shut door on his floor?
const DOOR_CLEAR := 34.0                 # cells: a little over two metres

static func _by_a_door(c: Vector3i, doors: Array) -> bool:
	for d: Array in doors:
		var lo: Vector3 = d[0]
		var hi: Vector3 = d[1]
		if absf(float(c.y) - lo.y) > 24.0:
			continue
		if Vector2(c.x - clampf(c.x, lo.x, hi.x), c.z - clampf(c.z, lo.z, hi.z)).length() < DOOR_CLEAR:
			return true
	return false


## Where the lord of a hand-laid place waits: nearest the middle of his hall, for that is what its first view looks at.
static func _seat(pool: Array, r: Dictionary, origin: Vector3i, placed: Array[Vector3], drawn: Vector3i) -> Vector3i:
	var mid := (Vector3(r.lo as Vector3i) + Vector3(r.hi as Vector3i)) * 0.5 - Vector3(origin)
	var best := drawn
	var bd := INF
	for c: Vector3i in pool:
		var d := Vector2(c.x - mid.x, c.z - mid.z).length()
		if d >= bd:
			continue
		var free := true
		for q: Vector3 in placed:
			var apart: float = q.distance_to(Vector3(c))
			free = free and apart >= SEAT_CLEAR
		if free:
			bd = d
			best = c
	return best


## The first cell of `pool`, scanned from a drawn start with a drawn stride coprime to its size (so every cell is
## tried once), that keeps every rule; the rules relax in steps (spacing, then the clearance round the way in).
static func _place(pool: Array, R: SiteRng, placed: Array[Vector3], avoid: Array[Vector3], ent: Vector3) -> Vector3i:
	var n := pool.size()
	if n == 0:
		return Vector3i(-1, -1, -1)
	var start := R.i(0, n - 1)
	var stride := _coprime_stride(n, R.i(1, maxi(1, n - 1)))
	for sp: float in SPACING:
		for ec: float in ENTRANCE_CLEAR:
			var idx := start
			for t in n:
				var c: Vector3i = pool[idx]
				idx = (idx + stride) % n
				var cv := Vector3(c)
				if cv.distance_to(ent) < ec:
					continue
				var bad := false
				for q: Vector3 in placed:
					if cv.distance_to(q) < sp:
						bad = true
						break
				if not bad:
					for q: Vector3 in avoid:
						if cv.distance_to(q) < POINT_CLEAR:
							bad = true
							break
				if not bad:
					return c
	return Vector3i(-1, -1, -1)


static func _coprime_stride(n: int, s: int) -> int:
	var k := s
	while k > 1 and _gcd(k, n) != 1:
		k -= 1
	return maxi(1, k)


static func _gcd(a: int, b: int) -> int:
	while b != 0:
		var t := b
		b = a % b
		a = t
	return a


## The rooms with stand cells nearest `rid` first (rid itself excluded), for bodies its own room cannot hold.
static func _neighbours(rooms: Dictionary, rid: String, cells: Dictionary) -> Array:
	var from: Vector3 = Vector3((rooms.get(rid, {}) as Dictionary).get("centre", Vector3i.ZERO))
	var ids: Array = []
	for id: String in cells.keys():
		if id != rid and not (cells[id] as Array).is_empty():
			ids.append(id)
	ids.sort_custom(func(x: String, y: String) -> bool:
		var dx := from.distance_to(Vector3((rooms[x] as Dictionary).get("centre", Vector3i.ZERO)))
		var dy := from.distance_to(Vector3((rooms[y] as Dictionary).get("centre", Vector3i.ZERO)))
		return dx < dy or (dx == dy and x < y))
	return ids


static func _nearest_with_cells(rooms: Dictionary, rid: String, cells: Dictionary) -> String:
	var from: Vector3 = Vector3((rooms.get(rid, {}) as Dictionary).get("centre", Vector3i.ZERO))
	var best := ""
	var bd := INF
	var ids: Array = cells.keys()
	ids.sort()
	for id: String in ids:
		if (cells[id] as Array).is_empty():
			continue
		var d := from.distance_to(Vector3((rooms[id] as Dictionary).get("centre", Vector3i.ZERO)))
		if d < bd:
			bd = d
			best = id
	return best


static func _clear(reach: Dictionary, q: Vector3i) -> bool:
	for d: Vector3i in [Vector3i(2, 0, 0), Vector3i(-2, 0, 0), Vector3i(0, 0, 2), Vector3i(0, 0, -2)]:
		var ok := false
		for dy in range(-2, 3):
			if reach.has(q + d + Vector3i(0, dy, 0)):
				ok = true
				break
		if not ok:
			return false
	return true
