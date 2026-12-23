class_name EarthWaysHole
extends RefCounted
## Out of a cell underground by its wall (docs/cloud/dg/WAYS.md (c)): one place in each cell of a site dungeon where one
## can dig through. A cell all of whose ways have a door is dug out of round the door, into the passage before it; one that
## stands open is dug on to the nearest room or passage it has no way to. Which rooms are cells, how far, how long: data
## hole.*.
##   lay(...)      on prepare's worker, before the walk: finds the place and leaves it in built.blockers as one more
##                 blocker, `moment:hole:<room>`, its `boxes` the stone to take away. So whatever knows blockers knows it:
##                 the walk (open for its geometry, shut in closed_blockers), the occupants' ways (shut_door, open_door),
##                 the voxels and their chunks (sync_blockers). One that is dug already is cut and is no blocker any more
##   prove(...)    after the walk: a hole nobody could walk through is taken back
##   verdict(...)  whether it may be dug as the locks stand now: never past a key, to the boss or to a treasure
##   press(...)    one press of the interact key inside the cell
## Kept as a tag `hole:<room>` in SiteDungeonSave's `moment` set, by their bus command. How far a hole is that is not
## through yet is not kept. Nobody is shut in: with no open way out of the cell, bare hands do it too, slowly.

const S := 1.0 / 16.0
const ID := "moment:hole:"
const TAG := "hole:"
const POINT := "d|"                      # our point ids in ValleySiteDungeons: d|<room>
const HALF := 10                         # voxels: the hole is a tight crawl, 20 wide and 34 high (DungeonSpace.CRAWL_*)
const HIGH := 34
const ROOM := 10                         # clear floor before and behind it
const RECESS := 34                       # a cell may be a cross: its wall may stand this far within its box
const PIECE := 6                         # it is cut in pieces this long, each a little wider or higher than it need be
const STAGES := 4                        # the wall gives way in so many goes


# ------------------------------------------------------------------ the place (worker)

## The rooms of `level` that are cells: what a room is used for is SiteFurnish's word (the banner's), not the plan's.
static func rooms_of(plan: Dictionary, level: int) -> Array[String]:
	var out: Array[String] = []
	var purposes: Array = EarthWays.cfg("hole").get("purposes", [])
	var made := SiteFurnish.level(plan, level)
	var ids := made.keys()
	ids.sort()
	for id: String in ids:
		if purposes.has(String((made[id] as Dictionary).get("purpose", ""))):
			out.append(id)
	return out


## Lays the holes of `level` into `built.blockers`; one that `opened` names is dug at once and noted in `cleared`.
static func lay(built: Dictionary, plan: Dictionary, level: int, opened: Array, cleared: Dictionary) -> void:
	var rooms := rooms_of(plan, level)
	for t: String in opened:                     # (a place that has changed hands may use its rooms otherwise: a hole stays)
		var was := t.trim_prefix(ID)
		if t.begins_with(ID) and not rooms.has(was):
			rooms.append(was)
	var laid: Array[Dictionary] = []
	for id: String in rooms:
		var b := _best(built, plan, level, id)
		if not b.is_empty():
			laid.append(b)
	built["holes"] = laid                        # (the walk reads the ground along them, dug or not)
	for b2: Dictionary in laid:
		if opened.has(String(b2.id)):
			_cut(built, b2, 1.0)
			cleared[String(b2.id)] = true
		else:
			(built.blockers as Array).append(b2)


## Takes back a hole through which the walk found no way.
static func prove(built: Dictionary, reach: Dictionary) -> void:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var keep: Array = []
	for b: Dictionary in built.get("blockers", []):
		if not String(b.id).begins_with(ID) or walked(b, o, reach):
			keep.append(b)
	built["blockers"] = keep


## Whether the cells `reach` lead through hole `b` from end to end.
static func walked(b: Dictionary, o: Vector3i, reach: Dictionary) -> bool:
	for p: Vector3i in b.path:
		var got := false
		for dx: int in [0, -2, 2, -4, 4]:
			for dz: int in [0, -2, 2, -4, 4]:
				for y in range(-5, 6):
					got = got or reach.has(p - o + Vector3i(dx, y, dz))
		if not got:
			return false
	return true


static func _best(built: Dictionary, plan: Dictionary, level: int, id: String) -> Dictionary:
	if not (built.rooms as Dictionary).has(id):
		return {}
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var rm: Dictionary = built.rooms[id]
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	var fy := int(rm.floor_y) - o.y
	var vol: VoxelVolume = built.volume
	var closes := _closes(built, plan, level, id)
	var beside := _beside(plan, level, id)
	var inside := _way_to_it(plan, id, false)       # the doors on the way to the cell stand open, its own does not
	var leaving := _way_to_it(plan, id, true)       # ... and its own does
	var judged := {}                                # room -> how much is against it
	var best := {}
	var rank := 1 << 20
	for out: Vector3i in [Vector3i.RIGHT, Vector3i.LEFT, Vector3i(0, 0, 1), Vector3i(0, 0, -1)] as Array[Vector3i]:
		var x_wall := out.x != 0
		var side := Vector3i(0, 0, 1) if x_wall else Vector3i(1, 0, 0)
		var face: int = hi.x if out.x > 0 else (lo.x if out.x < 0 else (hi.z if out.z > 0 else lo.z))
		var a := (lo.z if x_wall else lo.x) + HALF + 4
		var e := (hi.z if x_wall else hi.x) - HALF - 4
		for u in range(a, e, 4):
			var foot := _foot(vol, Vector3i(face, fy, u) if x_wall else Vector3i(u, fy, face), out)
			if foot.x < 0:
				continue
			var tries: Array[Dictionary] = []
			tries.append(_bore(vol, foot, out, int(EarthWays.num("hole", "on_max")), foot, out, 0))
			if closes:
				for d in range(HALF + 6, HALF + 54, 4):
					var corner := foot + out * d
					if not _rock(vol, foot, out, d + HALF):
						break
					for s: Vector3i in [side, -side] as Array[Vector3i]:
						tries.append(_bore(vol, corner, s, int(EarthWays.num("hole", "round_max")) - d, foot, out, d))
			for g: Dictionary in tries:
				if g.is_empty():
					continue
				var to := _whose(built, plan, level, o, (g.path as Array)[-1] as Vector3i, id)
				if to == "" or to == id or (beside.has(to) and not bool(g.round)):
					continue
				if not judged.has(to):
					judged[to] = (0 if bool(verdict(plan, inside, id, to).ok) else 2000) + (0 if bool(verdict(plan, leaving, id, to).ok) else 1000)
				var r := int(g.deep) + int(judged[to]) + (0 if bool(g.round) or not closes else 400)
				if r < rank and not _by_a_door(built, o, g):
					rank = r
					best = g
					best["to"] = to
					best["out"] = out
					best["foot"] = foot
	if best.is_empty():
		return {}
	var boxes: Array = []
	var blo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var bhi := -blo
	for bx: Array in best.boxes:
		boxes.append([(bx[0] as Vector3i) + o, (bx[1] as Vector3i) + o])
		blo = blo.min(boxes[-1][0] as Vector3i)
		bhi = bhi.max(boxes[-1][1] as Vector3i)
	var path: Array[Vector3i] = []
	for p: Vector3i in best.path:
		path.append(p + o)
	return {id = ID + id, edge = "", kind = "hole", lo = blo, hi = bhi, boxes = boxes, path = path, room = id, to = String(best.to),
		foot = (best.foot as Vector3i) + o, out = best.out, deep = int(best.deep), at = (best.foot as Vector3i) - (best.out as Vector3i) * 6 + o}


## Whether every way into the cell has a door, gate or hidden wall in it.
static func _closes(built: Dictionary, plan: Dictionary, level: int, id: String) -> bool:
	var doors := {}
	for bk: Dictionary in built.get("blockers", []):
		doors[String(bk.get("edge", ""))] = true
	for e: Dictionary in (plan.levels[level] as Dictionary).get("edges", []):
		if (String(e.a) == id or String(e.b) == id) and String(e.kind) != "walled" and not doors.has(String(e.id)):
			return false
	for k: Dictionary in plan.get("links", []):
		if String(k.from_room) == id or String(k.to_room) == id:
			return false
	return true


## The rooms to which the cell has a way already.
static func _beside(plan: Dictionary, level: int, id: String) -> Dictionary:
	var out := {}
	for e: Dictionary in (plan.levels[level] as Dictionary).get("edges", []):
		if String(e.kind) != "walled" and (String(e.a) == id or String(e.b) == id):
			out[String(e.b) if String(e.a) == id else String(e.a)] = true
	return out


## The first stone of the room's wall outward from `base` (on the floor by the room's side); x -1 where something stands
## before it, or it is a doorway.
static func _foot(vol: VoxelVolume, base: Vector3i, out: Vector3i) -> Vector3i:
	var side := Vector3i(absi(out.z), 0, absi(out.x))
	var k := -RECESS - ROOM
	while k <= 12 and _clear(vol, base + out * k, side):
		k += 1
	return base + out * k if k >= -RECESS and k <= 12 else Vector3i(-1, -1, -1)


## The stone from `from` along `dir` is whole for `n` voxels, a hole's width and height of it.
static func _rock(vol: VoxelVolume, from: Vector3i, dir: Vector3i, n: int) -> bool:
	var side := Vector3i(absi(dir.z), 0, absi(dir.x))
	for k in range(3, n, 3):                  # (its first voxels may be a post or a niche)
		var c := from + dir * k
		if not _in(vol, c):
			return false
		for s: int in [-HALF - 2, 0, HALF + 2]:
			for y: int in [-1, 2, 16, HIGH]:
				if vol.get_voxel(c.x + side.x * s, c.y + y, c.z + side.z * s) == 0:
					return false
	return true


## A bore from `from` along `dir` to where there is room again: {path (its middle, on the floor, each fourth voxel, and
## on into the open), boxes ([lo, hi) in the order they are cut), deep (all of it)}; {} where there is none within `most`,
## or it would break into something narrower on the way. Before it goes `turn` voxels from `foot` along `out`, when it is
## to go round a corner.
static func _bore(vol: VoxelVolume, from: Vector3i, dir: Vector3i, most: int, foot: Vector3i, out: Vector3i, turn: int) -> Dictionary:
	var side := Vector3i(absi(dir.z), 0, absi(dir.x))
	var n := HALF if turn > 0 else 2
	var end := -1
	var y1 := from.y
	while n <= most and end < 0:
		var c := from + dir * n
		if not _in(vol, c) or not _in(vol, c + dir * ROOM):
			return {}
		if vol.get_voxel(c.x, c.y + 16, c.z) == 0:
			var y := c.y + 5                 # (the floor over there may lie a step higher or lower)
			while y > c.y - 5 and vol.get_voxel(c.x, y, c.z) == 0:
				y -= 1
			var far := Vector3i(c.x, y + 1, c.z)
			if absi(far.y - from.y) <= 4 and range(ROOM).all(func(i: int) -> bool: return _clear(vol, far + dir * i, side)):
				end = n
				y1 = far.y
		n += 1
	if end < 2 or not _rock(vol, from if turn == 0 else from + dir * HALF, dir, end - (0 if turn == 0 else HALF) - 8):
		return {}
	var fy := maxi(from.y, y1)
	var path: Array[Vector3i] = []
	var boxes: Array = []
	if turn > 0:
		_pieces(boxes, Vector3i(foot.x, fy, foot.z), out, turn + HALF)
		for i in range(-4, turn, 4):
			path.append(foot + out * i)
	_pieces(boxes, Vector3i(from.x, fy, from.z) + dir * (HALF if turn > 0 else 0), dir, end - (HALF if turn > 0 else 0))
	for i2 in range(0 if turn > 0 else -4, end + 9, 4):
		path.append(from + dir * i2)
	return {path = path, boxes = boxes, deep = end + turn, round = turn > 0}


static func _pieces(boxes: Array, from: Vector3i, dir: Vector3i, n: int) -> void:
	var side := Vector3i(absi(dir.z), 0, absi(dir.x))
	var k := 0
	while k < n:
		var m := mini(PIECE, n - k)
		var h := VoxelVolume.hash3(from.x + k, from.z, 7)
		var a := from + dir * k - side * (HALF + int(h * 2.99))
		var b := from + dir * (k + m - 1) + side * (HALF - 1 + int(VoxelVolume.hash3(from.x, from.z + k, 3) * 2.99))
		boxes.append([a.min(b), a.max(b) + Vector3i(1, HIGH + int(h * 4.99), 1)])
		k += m


static func _in(vol: VoxelVolume, c: Vector3i) -> bool:
	var sz := vol.get_size()
	return c.x > HALF + 4 and c.z > HALF + 4 and c.x < sz.x - HALF - 4 and c.z < sz.z - HALF - 4 and c.y > 6 and c.y < sz.y - HIGH - 6


## A slice as wide and high as the hole is all air, and has a floor.
static func _clear(vol: VoxelVolume, c: Vector3i, side: Vector3i) -> bool:
	if not _in(vol, c):
		return false
	for s in range(-HALF, HALF + 1, 4):
		var p := c + side * s
		if vol.get_voxel(p.x, p.y - 1, p.z) == 0:
			return false
		for y in range(4, HIGH, 5):
			if vol.get_voxel(p.x, p.y + y, p.z) != 0:
				return false
	return true


static func _by_a_door(built: Dictionary, o: Vector3i, g: Dictionary) -> bool:
	for bx: Array in g.boxes:
		var lo := (bx[0] as Vector3i) - Vector3i(2, 0, 2)
		var hi := (bx[1] as Vector3i) + Vector3i(2, 0, 2)
		for bk: Dictionary in built.get("blockers", []):
			var bl := (bk.lo as Vector3i) - o
			var bh := (bk.hi as Vector3i) - o
			if bl.x < hi.x and bh.x > lo.x and bl.z < hi.z and bh.z > lo.z and bl.y < hi.y and bh.y > lo.y:
				return true
	return false


## The room to which the place `c` belongs: the one it is in, or, in a passage, the one on this side of its door. "" when
## it is neither.
static func _whose(built: Dictionary, plan: Dictionary, level: int, o: Vector3i, c: Vector3i, cell: String) -> String:
	var ids: Array = (built.rooms as Dictionary).keys()
	ids.sort()
	for id: String in ids:
		var r: Dictionary = built.rooms[id]
		var lo := (r.lo as Vector3i) - o
		var hi := (r.hi as Vector3i) - o
		if c.x >= lo.x and c.x < hi.x and c.z >= lo.z and c.z < hi.z and c.y >= lo.y - 6 and c.y < hi.y:
			return id
	var best := ""
	var bd := 1.0e9
	for e: Dictionary in (plan.levels[level] as Dictionary).get("edges", []):
		if String(e.kind) == "walled" or (e.path as Array).size() < 2:
			continue
		var at := _along(e.path, c)
		if at.y > float(int(e.w)) * 0.5 + 4.0 or at.y >= bd:
			continue
		bd = at.y
		best = String(e.a) if String(e.a) != cell else String(e.b)     # (without a door it is as much the one's as the other's)
		for bk: Dictionary in built.get("blockers", []):
			if String(bk.get("edge", "")) == String(e.id):
				var mid := ((bk.lo as Vector3i) + (bk.hi as Vector3i)) / 2 - o
				best = String(e.b) if at.x > _along(e.path, mid).x else String(e.a)
	return best


## How far along the way `path` the place nearest to `c` is, and how far `c` is from it (flat; a height apart is far).
static func _along(path: Array, c: Vector3i) -> Vector2:
	var run := 0.0
	var got := Vector2(0.0, 1.0e9)
	for i in range(1, path.size()):
		var a := Vector3(path[i - 1] as Vector3i)
		var b := Vector3(path[i] as Vector3i)
		var ab := Vector2(b.x - a.x, b.z - a.z)
		var l := ab.length()
		var t := clampf((Vector2(c.x - a.x, c.z - a.z)).dot(ab) / maxf(l * l, 1.0), 0.0, 1.0)
		var p := a.lerp(b, t)
		var d := Vector2(c.x - p.x, c.z - p.z).length()
		if absf(p.y - c.y) > 14.0:
			d += 1000.0
		if d < got.y:
			got = Vector2(run + l * t, d)
		run += l
	return got


# ------------------------------------------------------------------ what may be dug

## The state of the doors that `verdict` reads, of a site's row in the save.
static func doors_of(row: Dictionary) -> Dictionary:
	return {locks = row.get("locks_opened", []), secrets = row.get("secrets_opened", []), oneways = row.get("oneways_opened", [])}


## The rooms one comes to from `from` through what stands open, over every level.
static func open_rooms(plan: Dictionary, from: String, doors: Dictionary) -> Dictionary:
	var hidden := {}
	for s: Dictionary in (plan.mission as Dictionary).get("secrets", []):
		if not (doors.secrets as Array).has(String(s.id)):
			hidden[String(s.edge)] = true
	var to := {}
	for L: Dictionary in plan.levels:
		for e: Dictionary in L.edges:
			var kind := String(e.kind)
			if kind == "walled" or hidden.has(String(e.id)) or (String(e.lock) != "" and not (doors.locks as Array).has(String(e.lock))):
				continue
			var one := kind == "oneway" and not (doors.oneways as Array).has(String(e.id))
			var deep := String(e.get("from", e.a))
			if not one or deep == String(e.a):
				(to.get_or_add(String(e.a), []) as Array).append(String(e.b))
			if not one or deep == String(e.b):
				(to.get_or_add(String(e.b), []) as Array).append(String(e.a))
	for k: Dictionary in plan.get("links", []):
		if bool(k.get("shortcut", false)) or String(k.from_room) == "" or String(k.to_room) == "":
			continue
		(to.get_or_add(String(k.from_room), []) as Array).append(String(k.to_room))
		if not bool(k.get("oneway", false)):
			(to.get_or_add(String(k.to_room), []) as Array).append(String(k.from_room))
	var seen := {from: true}
	var q: Array[String] = [from]
	while not q.is_empty():
		for n: String in to.get(q.pop_back(), []):
			if not seen.has(n):
				seen[n] = true
				q.append(n)
	return seen


## Whether a hole from the cell `id` to the side of room `to` may be dug while `doors` stand as they do: {ok, why
## ("boss", "treasure", "lock"), shut_in}. Whoever is shut in may dig to where a way out is. Whoever is not may dig to
## where he can go already: anything else lies behind a door that has a key of its own.
static func verdict(plan: Dictionary, doors: Dictionary, id: String, to: String) -> Dictionary:
	var gate := String((plan.levels[0] as Dictionary).entry)
	var shut_in := not open_rooms(plan, id, doors).has(gate)
	var there := open_rooms(plan, to, doors)
	var have := open_rooms(plan, gate, doors)
	var ok := there.has(gate) if shut_in else true
	var why := ""
	if not (shut_in and ok):
		var m: Dictionary = plan.mission
		for r: String in there:
			if have.has(r) or r == id:
				continue
			ok = false
			if r == String((m.get("boss", {}) as Dictionary).get("room", "")):
				why = "boss"
			elif why != "boss" and (m.get("rewards", []) as Array).any(func(w: Dictionary) -> bool: return String(w.room) == r):
				why = "treasure"
			elif why == "":
				why = "lock"
	return {ok = ok, why = "" if ok else ("lock" if why == "" else why), shut_in = shut_in}


## The doors as they stand for one who is in the cell: every lock, secret and one-way door open without which nobody comes
## there; `own`: the cell's own door too.
static func _way_to_it(plan: Dictionary, id: String, own: bool) -> Dictionary:
	var all := {locks = [], secrets = [], oneways = []}
	var mine := {}
	for L: Dictionary in plan.levels:
		for e: Dictionary in L.edges:
			mine[String(e.id)] = String(e.a) == id or String(e.b) == id
			if String(e.lock) != "":
				(all.locks as Array).append(String(e.lock))
	for s: Dictionary in (plan.mission as Dictionary).get("secrets", []):
		(all.secrets as Array).append(String(s.id))
	var gate := String((plan.levels[0] as Dictionary).entry)
	var out := {locks = [], secrets = [], oneways = []}
	for l: Dictionary in (plan.mission as Dictionary).get("locks", []):
		if bool(mine.get(String(l.edge), false)):
			if own:
				(out.locks as Array).append(String(l.id))
			continue
		var less := {locks = (all.locks as Array).duplicate(), secrets = all.secrets, oneways = []}
		(less.locks as Array).erase(String(l.id))
		if not open_rooms(plan, gate, less).has(id):
			(out.locks as Array).append(String(l.id))
	return out


# ------------------------------------------------------------------ the key

static func _hole(sd: ValleySiteDungeons, slot: int, room: String) -> Dictionary:
	var st := sd.state(slot)
	if st.is_empty():
		return {}
	for b: Dictionary in (st.built as Dictionary).get("blockers", []):
		if String(b.id) == ID + room and not (st.cleared as Dictionary).has(String(b.id)):
			return b
	return {}


## ValleySiteDungeons.nearest_use (one line): the hole of the cell in which `w` stands, when it is nearer than `bd`.
static func nearest(sd: ValleySiteDungeons, slot: int, w: Vector3, best: Dictionary, bd: float) -> Dictionary:
	var st := sd.state(slot)
	for b: Dictionary in (st.built as Dictionary).get("blockers", []):
		if not String(b.id).begins_with(ID) or (st.cleared as Dictionary).has(String(b.id)):
			continue
		var p := sd._stand_world(slot, b.at as Vector3i)
		var d := p.distance_to(w)
		if d < bd and d <= ValleySiteDungeons.POINT_REACH_M and (w - sd._stand_world(slot, b.foot as Vector3i)).dot(Vector3(b.out as Vector3i)) < 0.0:
			bd = d
			best = {kind = "d", id = POINT + String(b.room), pos = p, d = d}
	return best


static func _judge(sd: ValleySiteDungeons, slot: int, b: Dictionary) -> Dictionary:
	var st := sd.state(slot)
	var save := ValleySiteDungeons.save_of(sd.world.get(&"session"))
	var doors := doors_of(save.shared.get(String(st.site_id), {}) as Dictionary if save != null else {})
	var key := "%d|%d|%d" % [(doors.locks as Array).size(), (doors.secrets as Array).size(), (doors.oneways as Array).size()]
	if String(b.get("judged", "")) != key:           # (asked every frame he stands there)
		b["judged"] = key
		b["verdict"] = verdict(st.plan, doors, String(b.room), String(b.to))
	return b.verdict


## What he has to dig with: a pick, a spade, the spoon up his sleeve, "" his hands.
static func tool(sd: ValleySiteDungeons, player_slot: int) -> String:
	var session: Object = sd.world.get(&"session")
	var t := EarthWays.tool_in(EarthWays.ledger_of(session), player_slot)
	if t == "" and int((EarthWaysSave.state_of(session).slots.get(player_slot, {}) as Dictionary).get("spoon", 0)) == 1:
		return "spoon"
	return t


## How many presses hole `b` takes with `t`.
static func presses(b: Dictionary, t: String) -> int:
	return maxi(2, ceili(float((EarthWays.cfg("hole").get("per_m", {}) as Dictionary).get(t if t != "" else "hands", 1.0)) * int(b.deep) * S))


static func prompt(sd: ValleySiteDungeons, slot: int, player_slot: int, room: String) -> String:
	var b := _hole(sd, slot, room)
	if b.is_empty():
		return ""
	var v := _judge(sd, slot, b)
	var t := tool(sd, player_slot)
	var w := "hole_prompt_look"
	if bool(v.ok) and (t != "" or bool(v.shut_in)):
		w = "hole_prompt_%s" % (t if t != "" else "hands")
	return "[@interact] %s" % EarthWays.word(w)


## ValleySiteDungeons.use_point (one line): one press at the wall by `player_slot`, in use_point's own shape.
static func press(sd: ValleySiteDungeons, slot: int, player_slot: int, room: String) -> Dictionary:
	var out := {ok = false, why = "no_such_point", opened = [], events = [], results = [], text = ""}
	var b := _hole(sd, slot, room)
	if b.is_empty():
		return out
	var v := _judge(sd, slot, b)
	if not bool(v.ok):
		out.why = "hole_" + String(v.why)
		out.text = EarthWays.word("hole_no_%s" % String(v.why))
		return out
	var t := tool(sd, player_slot)
	if t == "" and not bool(v.shut_in):
		out.why = "hole_need"
		out.text = EarthWays.word("hole_need")
		return out
	out.ok = true
	out.why = ""
	var was := float(b.get("done", 0.0))
	var now := was + 1.0 / float(presses(b, t))
	b["done"] = now
	_sound(sd, b, slot)
	if now >= 0.999:
		var st := sd.state(slot)
		(out.results as Array).append((sd.world.get(&"session") as Object).call(&"submit_sim_command", player_slot, &"site_dungeon_progress",
			{site_id = String(st.site_id), action = "moment", arg = TAG + room}))
		out.opened = sd.sync_blockers(slot)
		out.text = EarthWays.word("hole_through")
		return out
	if floori(now * STAGES) > floori(was * STAGES):
		_cut(sd.state(slot).built, b, float(floori(now * STAGES)) / STAGES)
		var o: Vector3i = (sd.state(slot).built as Dictionary).get("origin", Vector3i.ZERO)
		remake(sd, slot, ValleySiteDungeons.chunks_of((b.lo as Vector3i) - o, (b.hi as Vector3i) - o))
	out.text = EarthWays.word("hole_dug_%s" % (t if t != "" else "hands"))
	return out


## Takes the first `share` of the hole's stone away, from the cell on.
static func _cut(built: Dictionary, b: Dictionary, share: float) -> void:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var boxes: Array = b.boxes
	for i in ceili(boxes.size() * share):
		(built.volume as VoxelVolume).fill_box((boxes[i][0] as Vector3i) - o, (boxes[i][1] as Vector3i) - o - Vector3i.ONE, 0)


# ------------------------------------------------------------------ the level made anew, without a hitch

## Asks for the collision and the drawn pieces of `chunks` to be made again from the voxels: on a worker, then set down one
## a frame (`advance`). ValleySiteDungeons._rebuild_chunks does the same at once, which costs 80 to 120 ms for a hole.
static func remake(sd: ValleySiteDungeons, slot: int, chunks: Array) -> void:
	var want: Dictionary = sd.state(slot).get_or_add("remake", {})
	for c: Vector2i in chunks:
		want[c] = true


## ValleySiteDungeons.advance (one line), once a frame on the main thread. A job begun before the level was changed again
## (`rebuilt`: somebody's _rebuild_chunks) is made anew.
static func advance(sd: ValleySiteDungeons) -> void:
	for slot: int in sd.slots:
		var st: Dictionary = sd.slots[slot]
		var job: Dictionary = st.get("remaking", {})
		if not job.is_empty():
			if int(job.task) >= 0:
				if not WorkerThreadPool.is_task_completed(int(job.task)):
					continue
				WorkerThreadPool.wait_for_task_completion(int(job.task))
				job.task = -1
			if int(job.seq) != int(st.get("rebuilt", 0)):
				remake(sd, slot, job.chunks as Array)
				st["remaking"] = {}
			elif not (job.out as Array).is_empty():
				_set_down(sd, st, (job.out as Array).pop_front() as Array)
			else:
				st["remaking"] = {}
		elif not (st.get("remake", {}) as Dictionary).is_empty():
			var chunks: Array = (st.remake as Dictionary).keys()
			st["remake"] = {}
			var made: Array = []
			var drawn := (st.node as Node).get_node_or_null(^"DungeonVisuals") != null
			st["remaking"] = {chunks = chunks, seq = int(st.get("rebuilt", 0)), out = made,
				task = WorkerThreadPool.add_task(EarthWaysHole._make.bind((st.built as Dictionary).volume as VoxelVolume, chunks, drawn, st.local_off as Vector3, made), true, "a hole's chunks")}


## Whether slot `slot` still waits for chunks to be made or set down.
static func is_remaking(sd: ValleySiteDungeons, slot: int) -> bool:
	return not (sd.state(slot).get("remake", {}) as Dictionary).is_empty() or not (sd.state(slot).get("remaking", {}) as Dictionary).is_empty()


## ValleySiteDungeons.unmount (one line): the worker is waited for before the level goes.
static func let_go(st: Dictionary) -> void:
	var job: Dictionary = st.get("remaking", {})
	if not job.is_empty() and int(job.task) >= 0:
		WorkerThreadPool.wait_for_task_completion(int(job.task))
	st["remaking"] = {}


## Worker: [["shape", chunk, faces] or ["mesh", piece, mesh], ...], the collision first. (A press on the main thread while
## this reads changes single voxels, never the volume's size; the pieces it touches are asked for again.)
static func _make(vol: VoxelVolume, chunks: Array, drawn: bool, off: Vector3, made: Array) -> void:
	var sz := vol.get_size()
	var pieces: Dictionary[Vector2i, bool] = {}
	for c: Vector2i in chunks:
		var at := c * ValleySiteDungeons.CHUNK
		if at.x >= sz.x or at.y >= sz.z:
			continue
		made.append(["shape", c, vol.build_collision(at, Vector2i(mini(sz.x, at.x + ValleySiteDungeons.CHUNK), mini(sz.z, at.y + ValleySiteDungeons.CHUNK)), S, off)])
		pieces[at / ValleySiteDungeons.VIS_CHUNK] = true
	if drawn:
		for v: Vector2i in pieces:
			made.append(["mesh", v, ValleySiteDungeons.vis_mesh(vol, v * ValleySiteDungeons.VIS_CHUNK, off)])


static func _set_down(sd: ValleySiteDungeons, st: Dictionary, q: Array) -> void:
	var t := Time.get_ticks_usec()
	var sz := ((st.built as Dictionary).volume as VoxelVolume).get_size()
	var at: Vector2i = q[1]
	if String(q[0]) == "shape":
		var body := (st.node as Node).get_node(^"DungeonCollision") as StaticBody3D
		var i := at.y * ceili(float(sz.x) / ValleySiteDungeons.CHUNK) + at.x
		var was := body.get_node_or_null(NodePath("Chunk_%d" % i))
		if was != null:
			body.remove_child(was)
			was.free()
		if not (q[2] as PackedVector3Array).is_empty():
			ValleySiteDungeons._as_shape(body, i, q[2] as PackedVector3Array)
	else:
		var vis := (st.node as Node).get_node(^"DungeonVisuals")
		var i2 := at.y * ceili(float(sz.x) / ValleySiteDungeons.VIS_CHUNK) + at.x
		var mi := vis.get_node_or_null(NodePath("Vis_%d" % i2)) as MeshInstance3D
		var m: ArrayMesh = q[2]
		if mi != null and m != null:
			mi.mesh = m
			ValleySiteDungeons._dress_mesh(mi, sd.world.get(&"dungeon_view"))
		elif mi != null:
			mi.queue_free()
		elif m != null:
			vis.add_child(ValleySiteDungeons._vis_node(i2, m, sd.world.get(&"dungeon_view")))
	sd._note("hole %s" % String(q[0]), t)


static func _sound(sd: ValleySiteDungeons, b: Dictionary, slot: int) -> void:
	var s: Array = EarthWays.cfg("hole").get("sound", [])
	var v: Node = sd.world.get_parent() if sd.world != null else null
	var bank: Variant = v.get(&"sound_bank") if v != null else null
	if s.size() == 3 and bank is SoundBank and is_instance_valid(bank):
		(bank as SoundBank).play_3d(StringName(String(s[0])), sd._stand_world(slot, b.foot as Vector3i) + Vector3(0.0, 0.8, 0.0), SoundBank.BUS_SFX,
			hash(String(b.id)) & 0xffff, slot, float(s[1]), float(s[2]), 34.0, "")
