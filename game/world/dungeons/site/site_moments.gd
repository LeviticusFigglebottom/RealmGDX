class_name SiteMoments
extends RefCounted
## What the room of a kind's moment is built with, and what stays when it has happened (moments.json; the plan's
## mission.moment, SiteJudge). Pure and typed: ValleySiteDungeons.prepare calls it on its worker, before the walk lint, so
## that everything made here is walked round and stood on like the rest of the level. SiteStage plays it.
##
##   lay(built, plan, level, tags)   builds the pieces into `built`, the end state for what `tags` say has happened, and
##                                   leaves `built.moment` for the stage; {} when the level has no moment that is staged
##   crew_rows(built, level, slain)  the sleepers' rows, as SiteDungeonOccupants makes them
##   after_plan(built)               takes the pieces out of the voxels that are drawn by themselves (the wreck floats)
##   water(built, field)             the basin's water in the level's field; its own mesh
##
## tags (SiteDungeonSave `moment`): "begun:<n>" it has happened (n: which way fell in), "dug" the way is clear again,
## "lit:<n>" the n-th of the fires that went out burns again.
## Whoever loads in the middle finds it done: the heap lies, the water stands, the crew is up.

const S := 1.0 / 16.0
const HEAD := 32
const SPILL := 18                      # voxels the stones of a fallen passage run out into the room
const RUBBLE := "moment:rubble"
const PACK := "moment_crew"

## The lowest and highest a longship's or wreck's box may be (voxels).
const SHIP := Vector3i(100, 18, 34)
const HULL := Vector3i(76, 30, 30)
const BASIN_DEEP := 11                 # voxels under the floor
const LOW_WATER := 2                   # what stands in it before the tide
const HIGH_WATER := 10


static func table() -> Dictionary:
	return ThemeData.table("dungeons/moments.json")


## The row of the kind of `plan`; {} for a dungeon laid out by hand with a moment of its own words, and for kinds without one.
static func row(plan: Dictionary) -> Dictionary:
	if SitePreset.word(plan, "moment") != "":
		return {}
	return (table().get("kinds", {}) as Dictionary).get(String(plan.get("kind", "")), {})


static func begun(tags: Array) -> int:
	for t: Variant in tags:
		if String(t).begins_with("begun:"):
			return int(String(t).trim_prefix("begun:"))
	return -1


static func lay(built: Dictionary, plan: Dictionary, level: int, tags: Array) -> Dictionary:
	var mo: Dictionary = (plan.get("mission", {}) as Dictionary).get("moment", {})
	var r := row(plan)
	var rid := String(mo.get("room", ""))
	if r.is_empty() or int(mo.get("level", -1)) != level or not (built.rooms as Dictionary).has(rid):
		return {}
	var rm: Dictionary = built.rooms[rid]
	var m := {stage = String(r.stage), room = rid, row = r, begun = begun(tags), dug = tags.has("dug"), over = false}
	match String(r.stage):
		"collapse": _ways(built, plan, level, rm, m)
		"crew": _ship(built, plan, level, rm, m)
		"tide": _berth(built, plan, level, rm, m)
		"dark", "kindle": _lamps(built, rm, m, tags)
		"watchers": _figures(built, plan, level, rm, m)
		"call": _boards(built, plan, level, rm, m)
		"machine": _orrery(built, plan, level, rm, m)
		"crack": _cracks(built, rm, m)
	if not bool(m.get("ok", false)):
		return {}
	built["moment"] = m
	return m


## The moment's tags among the ids ValleySiteDungeons.open_ids gives.
static func tags_of(opened: Array) -> Array:
	var out: Array = []
	for id: Variant in opened:
		if String(id).begins_with("moment:"):
			out.append(String(id).trim_prefix("moment:"))
	return out


# ------------------------------------------------------------------ the gallery that comes down

## Every way into the room, from its door outward: {edge, cells (packed x|y|z), lo, hi, at (the middle of its foot), out}.
static func _ways(built: Dictionary, plan: Dictionary, level: int, rm: Dictionary, m: Dictionary) -> void:
	var vol: VoxelVolume = built.volume
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	var deep := int(float((m.row as Dictionary).get("depth_m", 1.6)) / S)
	var ways: Array = []
	for d_v: Variant in rm.exits:
		var d: Vector3i = (d_v as Vector3i) - o
		# which wall of the room the door is in: the nearest side
		var gaps := [absi(d.x - lo.x), absi(d.x - hi.x), absi(d.z - lo.z), absi(d.z - hi.z)]
		var side := 0
		for i in 4:
			if int(gaps[i]) < int(gaps[side]):
				side = i
		var out: Vector3i = [Vector3i(-1, 0, 0), Vector3i(1, 0, 0), Vector3i(0, 0, -1), Vector3i(0, 0, 1)][side]
		var face: int = [lo.x, hi.x, lo.z, hi.z][side]
		var cells := _throat(vol, d, out, face, deep)
		if cells.is_empty():
			continue
		var a := Vector3i(1 << 20, 1 << 20, 1 << 20)
		var b := -a
		for c: Vector3i in cells:
			a = Vector3i(mini(a.x, c.x), mini(a.y, c.y), mini(a.z, c.z))
			b = Vector3i(maxi(b.x, c.x + 1), maxi(b.y, c.y + 1), maxi(b.z, c.z + 1))
		var shut := false                    # a door of its own stands in this passage: that one is not buried
		for bk: Dictionary in built.get("blockers", []):
			var bl: Vector3i = (bk.lo as Vector3i) - o
			var bh: Vector3i = (bk.hi as Vector3i) - o
			if bl.x < b.x + 2 and bh.x > a.x - 2 and bl.z < b.z + 2 and bh.z > a.z - 2 and bl.y < b.y and bh.y > a.y:
				shut = true
		if not shut:
			var way := {cells = cells, lo = a, hi = b, at = d, out = out}
			_pile(built, plan, level, way, face, deep)
			ways.append(way)
	m["ways"] = ways
	m["ok"] = not ways.is_empty()


## The air of a passage from the room's wall outward: slice by slice from the door's own column, as wide and high as it is;
## empty where it is wider than a passage (another room, a cavern) or no way at all.
static func _throat(vol: VoxelVolume, d: Vector3i, out: Vector3i, face: int, deep: int) -> Array[Vector3i]:
	var got: Array[Vector3i] = []
	var side := Vector3i(absi(out.z), 0, absi(out.x))
	var start := d
	if out.x != 0:
		start.x = face + (1 if out.x > 0 else -2)
	else:
		start.z = face + (1 if out.z > 0 else -2)
	var sz := vol.get_size()
	var y := start.y
	for k in deep:
		var c := start + out * k
		if c.x < 2 or c.z < 2 or c.x >= sz.x - 2 or c.z >= sz.z - 2:
			return []
		while y > 1 and vol.get_voxel(c.x, y - 1, c.z) == 0 and start.y - y < 24:
			y -= 1
		while y < sz.y - 2 and vol.get_voxel(c.x, y, c.z) != 0 and y - start.y < 24:
			y += 1
		if vol.get_voxel(c.x, y, c.z) != 0 or absi(y - start.y) >= 24:
			return []
		for s: int in [1, -1]:
			var w := 0 if s > 0 else 1
			while true:
				var p := c + side * (s * w)
				if w > 40 or p.x < 1 or p.z < 1 or p.x >= sz.x - 1 or p.z >= sz.z - 1:
					return []
				var any := false
				for yy in range(maxi(1, y - 6), mini(sz.y - 1, y + 64)):
					if vol.get_voxel(p.x, yy, p.z) == 0 and (yy >= y or vol.get_voxel(p.x, yy - 1, p.z) != 0 or any):
						any = true
						got.append(Vector3i(p.x, yy, p.z))
					elif any:
						break
				if not any:
					break
				w += 1
	return got


## What will lie in way `w` when it has come down, worked out on the worker: boulders with dark gaps between them in the
## passage, and a slope of them out into the room with broken props in it. Adds `heap` (the cells), `ids` (what each is),
## `slo`/`shi` (the box of it all) and `shift` (from the middle of the passage to where one digs from the room).
static func _pile(built: Dictionary, plan: Dictionary, level: int, w: Dictionary, face: int, deep: int) -> void:
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	var rock: Array = pal.groups[&"drock"]
	var wood: Array = pal.groups[&"dtimber"]
	var out: Vector3i = w.out
	var lo: Vector3i = w.lo
	var hi: Vector3i = w.hi
	var stones := {}
	var heap: Array[Vector3i] = []
	var ids := PackedInt32Array()
	for c: Vector3i in w.cells:
		var k := absi((c.x if out.x != 0 else c.z) - face)
		if k > 6 and k < deep - 5:
			heap.append(c)
			ids.append(int(rock[0]))
			continue
		var b := _boulder(stones, c)
		var gap := float(b[1]) < 1.1
		if gap and (k <= 3 or k >= deep - 2):
			continue
		heap.append(c)
		ids.append(int(rock[0]) if gap else int(rock[int(float(b[2]) * 0.999 * rock.size())]))
	# the slope into the room
	var across := Vector3i(absi(out.z), 0, absi(out.x))
	var a0 := lo.x if across.x != 0 else lo.z
	var a1 := hi.x if across.x != 0 else hi.z
	var mid := (a0 + a1) * 0.5
	var half := (a1 - a0) * 0.5
	var high := float(hi.y - lo.y) * 0.86
	var from := face if (out.x + out.z) < 0 else face - 1
	var step := out.x + out.z
	var tall := func(k: float, a: float) -> float:
		return high * pow(clampf(1.0 - k / SPILL, 0.0, 1.0), 0.8) - maxf(0.0, absf(a - mid) - half + 5.0) * 1.7
	var corner_a := Vector3i(floori(a0 - 14.0), lo.y, mini(from, from - step * SPILL)) if across.x != 0 else Vector3i(mini(from, from - step * SPILL), lo.y, floori(a0 - 14.0))
	var corner_b := Vector3i(ceili(a1 + 14.0), hi.y, maxi(from, from - step * SPILL) + 1) if across.x != 0 else Vector3i(maxi(from, from - step * SPILL) + 1, hi.y, ceili(a1 + 14.0))
	var sz := vol.get_size()
	w["slo"] = lo
	w["shi"] = hi
	w["shift"] = Vector3.ZERO
	if not _in_use(built, plan, level, corner_a, corner_b):
		var spill: Array[Vector3i] = []
		var spill_ids := PackedInt32Array()
		var where := {}
		var ground := {}
		for k in SPILL:
			for a in range(floori(a0 - 14.0), ceili(a1 + 14.0)):
				var x := a if across.x != 0 else from - step * k
				var z := a if across.z != 0 else from - step * k
				if x < 2 or z < 2 or x >= sz.x - 2 or z >= sz.z - 2:
					continue
				var fy := lo.y
				while fy > lo.y - 5 and vol.get_voxel(x, fy - 1, z) == 0:
					fy -= 1
				while fy < lo.y + 5 and vol.get_voxel(x, fy, z) != 0:
					fy += 1
				if vol.get_voxel(x, fy, z) != 0 or vol.get_voxel(x, fy - 1, z) == 0:
					continue
				ground[Vector2i(x, z)] = fy
				var most: float = tall.call(float(k), float(a))
				for y in range(fy, mini(sz.y - 2, fy + ceili(most) + 5)):
					if vol.get_voxel(x, y, z) != 0:
						break
					var c2 := Vector3i(x, y, z)
					var b2 := _boulder(stones, c2)
					var o: Vector3 = b2[0]
					var lies: float = tall.call(absf((o.x if out.x != 0 else o.z) - from), o.x if across.x != 0 else o.z)
					if o.y - fy > lies or (float(b2[1]) < 1.1 and y - fy > most - 5.0):
						continue
					spill.append(c2)
					where[c2] = true
					spill_ids.append(int(rock[int(float(b2[2]) * 0.999 * rock.size())]))
		# three props that went with the roof: from the lintel down into the room, askew
		for q in 3:
			var h := VoxelVolume.hash3(lo.x + q * 7, lo.y, lo.z + q * 13)
			var h2 := VoxelVolume.hash3(lo.x + q * 5, lo.y + 3, lo.z - q)
			var a_top := mid + (h - 0.5) * half * 1.7
			var a_foot := clampf(a_top + (h2 - 0.5) * 34.0, a0 - 6.0, a1 + 6.0)
			for n in 97:
				var f := n / 96.0
				var kk := lerpf(1.0, SPILL - 3.0 + h * 2.0, f)
				var yy := lo.y + lerpf(high * (0.55 + 0.4 * h2), 1.0, f)
				var aa := lerpf(a_top, a_foot, f)
				for e in 9:
					var u := roundi(aa) + e % 3 - 1
					var v := roundi(from - step * kk)
					var c3 := Vector3i(u if across.x != 0 else v, roundi(yy) + floori(e / 3.0) - 1, u if across.z != 0 else v)
					if where.has(c3) or not ground.has(Vector2i(c3.x, c3.z)) or c3.y < int(ground[Vector2i(c3.x, c3.z)]) or vol.get_voxel(c3.x, c3.y, c3.z) != 0:
						continue
					where[c3] = true
					spill.append(c3)
					spill_ids.append(int(wood[int(h * 0.999 * wood.size())]))
		if spill.size() > 400:
			heap.append_array(spill)
			ids.append_array(spill_ids)
			for c4: Vector3i in spill:
				lo = Vector3i(mini(lo.x, c4.x), mini(lo.y, c4.y), mini(lo.z, c4.z))
				hi = Vector3i(maxi(hi.x, c4.x + 1), maxi(hi.y, c4.y + 1), maxi(hi.z, c4.z + 1))
			w["slo"] = lo
			w["shi"] = hi
			w["shift"] = -Vector3(out) * (deep * 0.5 + SPILL * 0.8) * S
	w["heap"] = heap
	w["ids"] = ids


## The boulder a cell belongs to: [its middle, how far the cell is from the next one's, a number of its own 0..1].
static func _boulder(stones: Dictionary, c: Vector3i) -> Array:
	var p := Vector3(c) + Vector3(0.5, 0.5, 0.5)
	var g := Vector3i(floori(p.x / 9.0 - 0.5), floori(p.y / 8.0 - 0.5), floori(p.z / 9.0 - 0.5))
	var d1 := INF
	var d2 := INF
	var at := Vector3.ZERO
	var own := 0.0
	for i in 8:
		var q := g + Vector3i(i & 1, (i >> 1) & 1, i >> 2)
		if not stones.has(q):
			stones[q] = [Vector3((q.x + 0.15 + 0.7 * VoxelVolume.hash3(q.x, q.y, q.z)) * 9.0, (q.y + 0.15 + 0.7 * VoxelVolume.hash3(q.z, q.x + 31, q.y)) * 8.0,
				(q.z + 0.15 + 0.7 * VoxelVolume.hash3(q.y + 17, q.z, q.x)) * 9.0), VoxelVolume.hash3(q.x + 5, q.y + 9, q.z + 2)]
		var st: Array = stones[q]
		var d := p.distance_to(st[0] as Vector3)
		if d < d1:
			d2 = d1
			d1 = d
			at = st[0]
			own = st[1]
		elif d < d2:
			d2 = d
	return [at, d2 - d1, own]


## Way `n` has come down: its stones are in the volume and a blocker of the level (SiteDungeonPlay: open once "dug").
static func heap(built: Dictionary, n: int) -> Dictionary:
	var m: Dictionary = built.moment
	var ways: Array = m.ways
	if n < 0 or n >= ways.size():
		return {}
	var w: Dictionary = ways[n]
	var vol: VoxelVolume = built.volume
	var cells: Array[Vector3i] = w.heap
	var ids: PackedInt32Array = w.ids
	for i in cells.size():
		var c := cells[i]
		vol.set_voxel(c.x, c.y, c.z, ids[i])
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var b := {id = RUBBLE, edge = "", kind = "rubble", lo = (w.slo as Vector3i) + o, hi = (w.shi as Vector3i) + o, cells = cells, ids = ids}
	(built.blockers as Array).append(b)
	return b


# ------------------------------------------------------------------ room for a piece

## A body and a bit, in voxels: so much stays free before every stair and door.
const WAY := 12

## The stair or door this box stands on or closer than WAY before ("" none): nothing of a moment may.
static func on_a_way(built: Dictionary, lo: Vector3i, hi: Vector3i) -> String:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	for st: Dictionary in built.get("stair_links", []):       # its whole flight or winding, not its two ends only
		var foot := (st.foot as Vector3i) - o
		var top := (st.top as Vector3i) - o
		var sl := foot.min(top)
		var sh := foot.max(top) + Vector3i(1, 24, 1)
		if st.has("lo") and st.has("hi"):
			sl = sl.min((st.lo as Vector3i) - o)
			sh = sh.max((st.hi as Vector3i) - o)
		if _near(sl, sh, lo, hi):
			return "stair %s" % String(st.id)
	for d: Dictionary in built.get("doors", []):
		var b := (d.base as Vector3i) - o
		var n: Vector3i = d.n
		var half := ceili(float(d.w) * 0.5)
		var r := Vector3i(half if n.x == 0 else 0, 0, half if n.z == 0 else 0)
		if _near(b - r, b + r + Vector3i(1, int(d.h), 1), lo, hi):
			return "door %s" % String(d.id)
	for g: Dictionary in built.get("bridges", []):
		if _near((g.lo as Vector3i) - o, (g.hi as Vector3i) - o, lo, hi):
			return "bridge at %s" % str((g.lo as Vector3i) - o)
	return ""


static func _near(a: Vector3i, b: Vector3i, lo: Vector3i, hi: Vector3i) -> bool:
	return a.x < hi.x + WAY and b.x > lo.x - WAY and a.z < hi.z + WAY and b.z > lo.z - WAY and a.y < hi.y and b.y > lo.y


## Whether something one uses (a chest, a lever, a clue, a stair) stands in this box.
static func _in_use(built: Dictionary, plan: Dictionary, level: int, lo: Vector3i, hi: Vector3i) -> bool:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var at: Array[Vector3i] = []
	var mps: Dictionary = built.get("mission_points", {})
	for id: String in mps:
		if String((mps[id] as Dictionary).get("kind", "")) != "set_piece":
			at.append(((mps[id] as Dictionary).pos as Vector3i) - o)
	var lps: Dictionary = built.get("link_points", {})
	for id2: String in lps:
		at.append((lps[id2] as Vector3i) - o)
	var sps := SiteLive.points(plan, level)
	for id3: String in sps:
		at.append(((sps[id3] as Dictionary).pos as Vector3i) - o)
	if on_a_way(built, lo, hi) != "":
		return true
	for p: Vector3i in at:
		if p.x >= lo.x - 10 and p.x < hi.x + 10 and p.z >= lo.z - 10 and p.z < hi.z + 10 and p.y >= lo.y - 4 and p.y < hi.y + 8:
			return true
	return false


## The middle nearest to the room's own where a piece of half size `half` fits: `rim` voxels from the walls, on the room's
## own floor, with nothing in use on it; (-1, -1) none.
static func _place(built: Dictionary, plan: Dictionary, level: int, lo: Vector3i, hi: Vector3i, fy: int, half: Vector2i, rim := 24, tall := 36) -> Vector2i:
	var c := Vector2i(floori((lo.x + hi.x) * 0.5), floori((lo.z + hi.z) * 0.5))
	var tries: Array[Vector2i] = []
	for dx in range(-9, 10):
		for dz in range(-9, 10):
			var q := c + Vector2i(dx, dz) * 8
			if q.x - half.x >= lo.x + rim and q.x + half.x <= hi.x - rim and q.y - half.y >= lo.z + rim and q.y + half.y <= hi.z - rim:
				tries.append(q)
	tries.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := (a - c).length_squared()
		var db := (b - c).length_squared()
		return da < db if da != db else (a.x < b.x if a.x != b.x else a.y < b.y))
	for q2: Vector2i in tries:
		if _on_floor(built.volume, q2, fy, half, rim) and not _in_use(built, plan, level, Vector3i(q2.x - half.x, fy, q2.y - half.y), Vector3i(q2.x + half.x, fy + tall, q2.y + half.y)) \
				and (tall <= 36 or _open_above(built.volume, q2, fy, half, mini(fy + tall, hi.y))):
			return q2
	return Vector2i(-1, -1)


## Whether the box and a way round it stand on the room's floor: a round room has none in its corners, a ravine none in its
## middle. What stands on the floor (a post, a heap) does not count; it is cleared away.
static func _on_floor(vol: VoxelVolume, c: Vector2i, fy: int, half: Vector2i, rim: int) -> bool:
	var r := half + Vector2i.ONE * mini(rim, 10)
	var bad := 0
	var all := 0
	for x in range(c.x - r.x, c.x + r.x + 1, 6):
		for z in range(c.y - r.y, c.y + r.y + 1, 6):
			all += 1
			var floor_here := false
			for y in range(fy - 3, fy + 3):
				floor_here = floor_here or vol.get_voxel(x, y, z) != 0
			if not floor_here or vol.get_voxel(x, fy + 26, z) != 0:
				bad += 1
	return bad * 12 <= all


## Nothing that bears a foot (a gallery, a bridge) hangs over the box below `top`; a post does not count.
static func _open_above(vol: VoxelVolume, c: Vector2i, fy: int, half: Vector2i, top: int) -> bool:
	var bad := 0
	var all := 0
	for x in range(c.x - half.x, c.x + half.x + 1, 4):
		for z in range(c.y - half.y, c.y + half.y + 1, 4):
			all += 1
			for y in range(fy + 20, top):
				if vol.get_voxel(x, y, z) != 0:
					bad += 1
					break
	return bad * 12 <= all


## The point the level calls the room's piece is what stands there now: `at`, beside it, where one can walk.
static func _name_piece(built: Dictionary, room: String, at: Vector3i) -> void:
	var mps: Dictionary = built.get("mission_points", {})
	if mps.has("set_piece:" + room):
		(mps["set_piece:" + room] as Dictionary)["pos"] = at + (built.get("origin", Vector3i.ZERO) as Vector3i)


## Takes away what stands on the floor of this box (a pillar to the roof), and its lights with it.
static func _clear(built: Dictionary, lo: Vector3i, hi: Vector3i, top: int) -> void:
	var vol: VoxelVolume = built.volume
	for x in range(lo.x, hi.x):
		for z in range(lo.z, hi.z):
			for y in range(lo.y, top):
				if vol.get_voxel(x, y, z) != 0:
					vol.set_voxel(x, y, z, 0)
				elif y >= hi.y:
					break
	var o := Vector3(built.get("origin", Vector3i.ZERO) as Vector3i)
	var an: Dictionary = built.get("anchors", {})
	for k: String in an:
		var keep: Array = []
		for v: Variant in an[k]:
			var p := Vector3.INF
			if v is Vector3 or v is Vector3i:
				p = Vector3(v) - o
			elif v is Dictionary and (v as Dictionary).get("pos", null) is Vector3:
				p = ((v as Dictionary).pos as Vector3) - o
			if p.is_finite() and p.x >= lo.x and p.x < hi.x and p.z >= lo.z and p.z < hi.z and p.y >= lo.y - 2 and p.y < hi.y:
				continue
			keep.append(v)
		an[k] = keep


# ------------------------------------------------------------------ hulls

## An open hull `length` long and `beam_w` wide from `c` along x or z, its bottom at c.y: ribs, planks that are gone here and
## there, stem and stern posts. `left`: how much of the planking is left (1: whole).
static func _hull(vol: VoxelVolume, pal: VoxelPalette, c: Vector3i, length: int, beam_w: int, high: int, along_x: bool, left: float) -> void:
	var plank: Array = pal.groups[&"dplank"]
	var beam: Array = pal.groups[&"dtimber"]
	var half := floori(length * 0.5)
	for u in range(-half, half + 1):
		var t := absf(float(u) / float(half))
		var wide := beam_w * 0.5 * sqrt(maxf(0.0, 1.0 - pow(t, 2.6)))
		var sheer := int(roundf(5.0 * t * t * t))                        # it rises to the stems
		var gone := VoxelVolume.value_noise(float(u) / 9.0, 3.0, 11)      # planks rotted away between the ribs
		var rib := posmod(u, 9) == 0
		for y in high + sheer:
			var hw := wide * sqrt(clampf((float(y) + 2.0) / (high * 0.8), 0.0, 1.0))
			if y > 4 and gone > left and not rib and t < 0.9:
				continue
			for s: int in [-1, 1]:
				var v := int(roundf(hw)) * s
				_put(vol, c, along_x, u, y, v, int(beam[0]) if rib else int(plank[posmod(floori(y * 0.5) + floori(u / 13.0), plank.size())]))
				if rib and hw > 2.0:
					_put(vol, c, along_x, u, y, v - s, int(beam[0]))
		for v3 in range(-int(wide * 0.45), int(wide * 0.45) + 1):          # the bottom boards
			_put(vol, c, along_x, u, 0, v3, int(plank[posmod(v3, plank.size())]))
	for e: int in [-1, 1]:                                              # stem and stern posts
		for y2 in high + 15:
			for w in 2:
				_put(vol, c, along_x, e * (half + int(roundf(3.0 * sin(float(y2) / 9.0)))), y2, w, int(beam[mini(1, beam.size() - 1)]))


static func _put(vol: VoxelVolume, c: Vector3i, along_x: bool, u: int, y: int, v: int, id: int) -> void:
	vol.set_voxel(c.x + (u if along_x else v), c.y + y, c.z + (v if along_x else u), id)


# ------------------------------------------------------------------ the burial ship and its crew

## The ship stands along the longer side of the room, its crew on the benches; there is a way round it on every side.
static func _ship(built: Dictionary, plan: Dictionary, level: int, rm: Dictionary, m: Dictionary) -> void:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	var fy := int(rm.floor_y) - o.y
	var along_x := hi.x - lo.x >= hi.z - lo.z
	var length := 0
	var half := Vector2i.ZERO
	var c := Vector2i(-1, -1)
	for tries in 8:                                    # as long as the floor lets it be, and across the room if need be
		along_x = (hi.x - lo.x >= hi.z - lo.z) == ((tries & 1) == 0)
		length = mini(SHIP.x, (hi.x - lo.x if along_x else hi.z - lo.z) - 60) - (tries >> 1) * 12
		if length < 56:
			break
		half = Vector2i(floori(length * 0.5) + 4, 20) if along_x else Vector2i(20, floori(length * 0.5) + 4)
		c = _place(built, plan, level, lo, hi, fy, half)
		if c.x >= 0:
			break
	if length < 56 or c.x < 0:
		return
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	_clear(built, Vector3i(c.x - half.x, fy, c.y - half.y), Vector3i(c.x + half.x, fy + 34, c.y + half.y), hi.y)
	var at := Vector3i(c.x, fy, c.y)
	_hull(vol, pal, at, length, 26, 11, along_x, 0.62)
	var plank: Array = pal.groups[&"dplank"]
	var beam: Array = pal.groups[&"dtimber"]
	var crew: Dictionary = (m.row as Dictionary).get("crew", {})
	var n := int(crew.get("n", 3)) + int(crew.get("still", 0))
	var benches := ceili(n / 2.0)
	var seats: Array = []
	for i in benches:
		var u := roundi(lerpf(-length * 0.33, length * 0.33, (i + 0.5) / benches))
		for v in range(-10, 11):
			for du in 3:
				_put(vol, at, along_x, u + du, 5, v, int(plank[posmod(v, plank.size())]))
		for s: int in [-1, 1]:
			var p := at + (Vector3i(u + 1, 6, s * 6) if along_x else Vector3i(s * 6, 6, u + 1))
			var foot := at + (Vector3i(u + 1, 0, s * 22) if along_x else Vector3i(s * 22, 0, u + 1))
			seats.append({at = p, foot = foot, yaw = PI * 0.5 if along_x else 0.0})
			for r in 15:                                               # his oar: from his hands over the side
				_put(vol, at, along_x, u + 7, 13 - floori(r / 4.0), s * (5 + r), int(beam[0]))
	m["seats"] = seats
	_name_piece(built, String(m.room), at + (Vector3i(0, 0, 24) if along_x else Vector3i(24, 0, 0)))
	m["lo"] = Vector3i(c.x - half.x, fy, c.y - half.y)
	m["hi"] = Vector3i(c.x + half.x, fy + 26, c.y + half.y)
	m["ok"] = true


static func crew_key(built: Dictionary) -> String:
	var m: Dictionary = built.get("moment", {})
	return "%d/%s/%s" % [int(built.level), String(m.room), PACK]


## The rows of those who rise (SiteDungeonOccupants' shape), each beside his bench on the floor; none once they are slain.
## Whose seats they are is kept in `built.moment.risers`.
static func crew_rows(built: Dictionary, reach: Dictionary, slain: Array) -> Array:
	var m: Dictionary = built.get("moment", {})
	var out: Array = []
	if String(m.get("stage", "")) != "crew":
		return out
	var key := crew_key(built)
	if slain.has(key):
		m["over"] = true
		return out
	var crew: Dictionary = (m.row as Dictionary).get("crew", {})
	var seats: Array = m.seats
	var taken: Array[Vector3i] = []
	for i in mini(int(crew.get("n", 3)), seats.size()):
		var want: Vector3i = (seats[i] as Dictionary).foot
		var best := Vector3i(-1, -1, -1)
		var bd := 1.0e9
		for dz in range(-14, 15):
			for dx in range(-14, 15):
				for dy in range(-2, 5):
					var c := want + Vector3i(dx, dy, dz)
					var d := float(dx * dx + dz * dz)
					if d < bd and reach.has(c) and not taken.any(func(t: Vector3i) -> bool: return Vector3(t - c).length() < 12.0):
						bd = d
						best = c
		if best.x < 0:
			continue
		taken.append(best)
		out.append({id = "%s#%d" % [key, out.size()], pack_key = key, species = String(crew.get("species", "")), role = "guard", boss = false,
			room_id = String(m.room), cell = best, yaw = float((seats[i] as Dictionary).yaw), seat = i})
	m["risers"] = out.map(func(r: Dictionary) -> int: return int(r.seat))
	return out


# ------------------------------------------------------------------ the berth and its tide

## A basin with sloping sides in the middle of the room, dry but for a little water, and a hull lying in it.
static func _berth(built: Dictionary, plan: Dictionary, level: int, rm: Dictionary, m: Dictionary) -> void:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	var fy := int(rm.floor_y) - o.y
	for w: Dictionary in built.get("water_pools", []):
		var wl: Vector3i = (w.lo as Vector3i) - o
		var wh: Vector3i = (w.hi as Vector3i) - o
		if wl.x < hi.x and wh.x > lo.x and wl.z < hi.z and wh.z > lo.z:
			return                                  # it has water of its own already
	var half := Vector2i.ZERO
	var c := Vector2i(-1, -1)
	for less in 3:                                     # as wide as there is floor for, with a way round it
		half = Vector2i(mini(52, floori((hi.x - lo.x) * 0.5) - 18) - less * 5, mini(52, floori((hi.z - lo.z) * 0.5) - 18) - less * 5)
		if mini(half.x, half.y) < 36 or fy < BASIN_DEEP + 4:
			return
		c = _place(built, plan, level, lo, hi, fy, half, 16)
		if c.x >= 0:
			break
	if c.x < 0:
		return
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	var sand: Array = pal.register_group(&"shore", (m.row as Dictionary).get("shore", []))
	if sand.is_empty():
		sand = pal.groups[&"ddirt"]
	pal.apply_to(vol)
	_clear(built, Vector3i(c.x - half.x, fy, c.y - half.y), Vector3i(c.x + half.x, fy + 34, c.y + half.y), hi.y)
	var wet: Array[Vector2i] = []
	for x in range(c.x - half.x, c.x + half.x):
		for z in range(c.y - half.y, c.y + half.y):
			var r := Vector2((x - c.x + 0.5) / half.x, (z - c.y + 0.5) / half.y).length()
			r += (VoxelVolume.value_noise(x / 9.0, z / 9.0, 5) - 0.5) * 0.12
			var deep := mini(BASIN_DEEP, int((1.0 - r) * 26.0))
			if deep <= 0:
				continue
			var through := false
			for y in range(fy - deep - 3, fy - deep):
				through = through or vol.get_voxel(x, y, z) == 0
			if through:                              # something lies under here
				continue
			for y2 in range(fy - deep, fy):
				vol.set_voxel(x, y2, z, 0)
			vol.set_voxel(x, fy - deep - 1, z, int(sand[int(VoxelVolume.hash3(x, 3, z) * 0.999 * sand.size())]))
			wet.append(Vector2i(x, z))
	if wet.size() < 2000:
		return
	var along_x := half.x >= half.y
	var hull := VoxelVolume.new()
	hull.create(HULL)
	pal.apply_to(hull)
	_hull(hull, pal, Vector3i(floori(HULL.x * 0.5), 1, floori(HULL.z * 0.5)), 60, 24, 13, true, 0.8)
	var plank: Array = pal.groups[&"dplank"]
	var beam: Array = pal.groups[&"dtimber"]
	for x3 in range(10, 27):                              # a half deck at the bow, and the stump of the mast
		for z3 in range(6, HULL.z - 6):
			if hull.get_voxel(x3, 6, z3) == 0 and hull.get_voxel(x3, 10, z3) == 0:
				hull.set_voxel(x3, 11, z3, int(plank[posmod(z3, plank.size())]))
	for y3 in range(1, 27):
		for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
			hull.set_voxel(40 + q.x, y3, floori(HULL.z * 0.5) + q.y, int(beam[0]))
	m["hull"] = hull
	m["along_x"] = along_x
	m["centre"] = Vector3i(c.x, fy, c.y)
	m["wet"] = wet
	m["lo"] = Vector3i(c.x - half.x, fy - BASIN_DEEP, c.y - half.y)
	m["hi"] = Vector3i(c.x + half.x, fy, c.y + half.y)
	# nobody of the level walks where it lies or floats: solid until the walk is known (after_plan)
	var gh := Vector2i(32, 15) if along_x else Vector2i(15, 32)
	var ghost: Array[Vector3i] = []
	for x4 in range(c.x - gh.x, c.x + gh.x):
		for z4 in range(c.y - gh.y, c.y + gh.y):
			for y4 in range(fy - BASIN_DEEP, fy + 12):
				if vol.get_voxel(x4, y4, z4) == 0:
					vol.set_voxel(x4, y4, z4, int(beam[0]))
					ghost.append(Vector3i(x4, y4, z4))
	m["ghost"] = ghost
	_name_piece(built, String(m.room), Vector3i(c.x + (0 if along_x else half.x + 6), fy, c.y + (half.y + 6 if along_x else 0)))
	m["ok"] = true


# ------------------------------------------------------------------ the fires that go out

## The room's fires, gathered to a few places where a hand can light them again.
static func _lamps(built: Dictionary, rm: Dictionary, m: Dictionary, tags: Array) -> void:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo := Vector3((rm.lo as Vector3i) - o) - Vector3.ONE * 3.0
	var hi := Vector3((rm.hi as Vector3i) - o) + Vector3.ONE * 3.0
	var fy := int(rm.floor_y) - o.y
	var lamps: Array = []
	var spots: Array = []
	for k: String in ["bowls", "braziers", "hearth", "torches", "candles"]:
		for v: Variant in (built.anchors as Dictionary).get(k, []):
			if not (v is Vector3 or v is Vector3i):
				continue
			var p := Vector3(v)                             # (anchors are the built volume's own cells, as SiteFx reads them)
			if p.x < lo.x or p.x >= hi.x or p.z < lo.z or p.z >= hi.z or p.y < lo.y or p.y >= hi.y:
				continue
			var near := -1
			for i in spots.size():
				if near < 0 and Vector2((spots[i] as Vector3i).x - p.x, (spots[i] as Vector3i).z - p.z).length() < 56.0:
					near = i
			if near < 0 and spots.size() >= 4:
				near = _nearest(spots, p)
			if near < 0:
				near = spots.size()
				spots.append(Vector3i(int(p.x), fy, int(p.z)))
			lamps.append({at = p, cluster = near})
	if lamps.size() < 3:
		return
	var lit: Array = []
	for t: Variant in tags:
		if String(t).begins_with("lit:"):
			lit.append(int(String(t).trim_prefix("lit:")))
	m["lamps"] = lamps
	m["spots"] = spots
	m["lit"] = lit
	m["ok"] = true


static func _nearest(spots: Array, p: Vector3) -> int:
	var got := 0
	for i in spots.size():
		if Vector3(spots[i] as Vector3i).distance_squared_to(p) < Vector3(spots[got] as Vector3i).distance_squared_to(p):
			got = i
	return got


# ------------------------------------------------------------------ those who watch

const FIGURE := Vector3i(14, 44, 14)

## Robed figures of stone on low plinths along the walls, their heads apart (SiteStage turns them); `tell`: the door of this
## room that is nearest to the end of the place.
static func _figures(built: Dictionary, plan: Dictionary, level: int, rm: Dictionary, m: Dictionary) -> void:
	var tell := _door_on(built, plan, rm, String(m.room))
	if tell.x < 0:
		return
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	var fy := int(rm.floor_y) - o.y
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	var stone: Array = pal.groups[&"dflag"]
	var heads: Array = []
	var ends: Array = [tell]
	for e: Variant in rm.exits:
		ends.append((e as Vector3i) - o)
	for side in 4:
		var x_wall := side < 2                               # which walls: the two across x, then the two across z
		var a := lo.z if x_wall else lo.x
		var b := hi.z if x_wall else hi.x
		var n := floori((b - a - 40) / 38.0)
		for i in n:
			if heads.size() >= int((m.row as Dictionary).get("n", 10)):
				break
			var u := roundi(a + 20.0 + (b - a - 40.0) * (i + 0.5) / n)
			var c := Vector2i.ZERO
			match side:
				0: c = Vector2i(lo.x + 13, u)
				1: c = Vector2i(hi.x - 13, u)
				2: c = Vector2i(u, lo.z + 13)
				3: c = Vector2i(u, hi.z - 13)
			if ends.any(func(d: Vector3i) -> bool: return Vector2(d.x - c.x, d.z - c.y).length() < 30.0):
				continue
			var half := Vector2i(7, 7)
			if not _on_floor(vol, c, fy, half, 2) or _in_use(built, plan, level, Vector3i(c.x - 7, fy, c.y - 7), Vector3i(c.x + 7, fy + 44, c.y + 7)):
				continue
			var taken := heads.any(func(h: Dictionary) -> bool: return Vector2((h.at as Vector3).x - c.x, (h.at as Vector3).z - c.y).length() < 30.0)
			if taken:
				continue
			_clear(built, Vector3i(c.x - 7, fy, c.y - 7), Vector3i(c.x + 7, fy + FIGURE.y, c.y + 7), fy + FIGURE.y)
			_robed(vol, stone, Vector3i(c.x, fy, c.y), x_wall)
			var yaw: float = [PI * 0.5, -PI * 0.5, 0.0, PI][side]
			heads.append({at = Vector3(c.x + 0.5, fy + 34.0, c.y + 0.5), yaw = yaw})
	if heads.size() < 4:                       # a cave has no wall to stand along: they stand about the floor
		for gx in range(lo.x + 26, hi.x - 25, 34):
			for gz in range(lo.z + 26, hi.z - 25, 34):
				var c2 := Vector2i(gx + int(VoxelVolume.hash3(gx, 1, gz) * 14.0) - 7, gz + int(VoxelVolume.hash3(gz, 2, gx) * 14.0) - 7)
				if heads.size() >= int((m.row as Dictionary).get("n", 10)) or VoxelVolume.hash3(gx, 3, gz) < 0.35:
					continue
				if ends.any(func(d2: Vector3i) -> bool: return Vector2(d2.x - c2.x, d2.z - c2.y).length() < 34.0) \
						or heads.any(func(h2: Dictionary) -> bool: return Vector2((h2.at as Vector3).x - c2.x, (h2.at as Vector3).z - c2.y).length() < 30.0):
					continue
				var y := fy                            # the floor of a cave is not level
				while y < fy + 8 and vol.get_voxel(c2.x, y, c2.y) != 0:
					y += 1
				if not _on_floor(vol, c2, y, Vector2i(7, 7), 9) or _in_use(built, plan, level, Vector3i(c2.x - 12, y, c2.y - 12), Vector3i(c2.x + 12, y + 44, c2.y + 12)):
					continue
				_clear(built, Vector3i(c2.x - 7, y, c2.y - 7), Vector3i(c2.x + 7, y + FIGURE.y, c2.y + 7), y + FIGURE.y)
				_robed(vol, stone, Vector3i(c2.x, y, c2.y), false)
				heads.append({at = Vector3(c2.x + 0.5, y + 34.0, c2.y + 0.5), yaw = floori(VoxelVolume.hash3(gx, 5, gz) * 4.0) * PI * 0.5})
	if heads.size() < 4:
		return
	var head := VoxelVolume.new()
	head.create(Vector3i(9, 10, 9))
	pal.apply_to(head)
	for x in 9:
		for y in 10:
			for z in 9:
				var r := Vector3((x - 4) / 3.9, (y - 4.5) / 5.0, (z - 3.6) / 4.2).length()
				var hood := r <= 1.0 and (z < 6 or absi(x - 4) >= 3 or y >= 8)
				var face := z <= 6 and absi(x - 4) <= 2 and y >= 1 and y <= 7 and not (z == 6 and (y == 5 and absi(x - 4) >= 1 or y == 2 and absi(x - 4) <= 1))
				var nose := z == 7 and x == 4 and (y == 3 or y == 4)
				if hood or face or nose:
					head.set_voxel(x, y, z, int(stone[int(VoxelVolume.hash3(x, y, z) * 0.999 * stone.size())]))
	m["heads"] = heads
	m["head"] = head
	m["tell"] = tell
	m["ok"] = true


## A plinth and a robed figure on it, its hands folded, without a head; as wide as it is deep, so it may face any way.
static func _robed(vol: VoxelVolume, stone: Array, c: Vector3i, x_wall: bool) -> void:
	for y in 34:
		var wide := 6.6 if y < 6 else lerpf(5.4, 4.0, clampf((y - 6) / 14.0, 0.0, 1.0))
		if y >= 25 and y < 31:
			wide = 5.6                                        # the shoulders
		elif y >= 31:
			wide = 2.2                                        # the neck
		for a in range(-7, 7):
			for b in range(-7, 7):
				var p := Vector2(a + 0.5, b + 0.5)
				var inside := maxf(absf(p.x), absf(p.y)) < wide if y < 6 else p.length() < wide * (1.0 if y >= 31 or posmod(int(p.angle() * 5.0), 2) == 0 or y > 24 else 0.9)
				if not inside:
					continue
				var arm := y >= 18 and y <= 20 and absf(p.x if x_wall else p.y) > 3.0
				vol.set_voxel(c.x + a, c.y + y, c.z + b, int(stone[posmod(y >> 3, 2) if y < 6 or arm else int(VoxelVolume.hash3(c.x + a, y >> 2, c.z + b) * 0.999 * stone.size())]))


## The door of the room from which it is the fewest rooms to the end of the place; (-1, ..) when no door leads there.
static func _door_on(built: Dictionary, plan: Dictionary, rm: Dictionary, room: String) -> Vector3i:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var goal := String(((plan.get("mission", {}) as Dictionary).get("boss", {}) as Dictionary).get("room", ""))
	if goal == "" or goal == room:
		for r: Dictionary in _rooms_of(plan):
			if String(r.role) == "boss":
				goal = String(r.id)
	var best := Vector3i(-1, -1, -1)
	var fewest := 1 << 20
	for L: Dictionary in plan.levels:
		for e: Dictionary in L.edges:
			if String(e.kind) == "walled" or (room != String(e.a) and room != String(e.b)):
				continue
			var other := String(e.b) if String(e.a) == room else String(e.a)
			var steps := int(SiteJudge._bfs(plan, other, false).get(goal, 1 << 20)) if other != goal else 0
			if steps >= fewest or not (built.rooms as Dictionary).has(other):
				continue
			var to: Dictionary = built.rooms[other]
			var mid := (Vector3(to.lo as Vector3i) + Vector3(to.hi as Vector3i)) * 0.5
			var near := INF
			for x: Variant in rm.exits:
				if Vector3(x as Vector3i).distance_to(mid) < near:
					near = Vector3(x as Vector3i).distance_to(mid)
					best = (x as Vector3i) - o
					fewest = steps
	return best


static func _rooms_of(plan: Dictionary) -> Array:
	var out: Array = []
	for L: Dictionary in plan.levels:
		out.append_array((L.rooms as Dictionary).values() if L.rooms is Dictionary else L.rooms as Array)
	return out


# ------------------------------------------------------------------ what goes over

## A long table with a bench on either side, where there is room for them and for their falling over; none is no fault.
static func _boards(built: Dictionary, plan: Dictionary, level: int, rm: Dictionary, m: Dictionary) -> void:
	m["ok"] = true
	m["boards"] = []
	if int((m.row as Dictionary).get("tables", 0)) <= 0:
		return
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	var fy := int(rm.floor_y) - o.y
	var along_x := hi.x - lo.x >= hi.z - lo.z
	var half := Vector2i(24, 26) if along_x else Vector2i(26, 24)
	var c := _place(built, plan, level, lo, hi, fy, half)
	if c.x < 0:
		return
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	_clear(built, Vector3i(c.x - half.x, fy, c.y - half.y), Vector3i(c.x + half.x, fy + 30, c.y + half.y), fy + 30)
	var yaw := 0.0 if along_x else PI * 0.5
	var side := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	var at := Vector3(c.x, fy, c.y)
	m["boards"] = [
		{vol = _trestle(pal, Vector3i(40, 13, 12)), at = at, yaw = yaw, over = 6.0},
		{vol = _trestle(pal, Vector3i(36, 7, 5)), at = at + side * 12.0, yaw = yaw, over = 2.5},
		{vol = _trestle(pal, Vector3i(36, 7, 5)), at = at - side * 12.0, yaw = yaw, over = -2.5}]
	var ghost: Array[Vector3i] = []                      # nobody of the level walks there, standing or fallen
	var g := Vector2i(21, 20) if along_x else Vector2i(20, 21)
	var beam: Array = pal.groups[&"dtimber"]
	for x in range(c.x - g.x, c.x + g.x):
		for z in range(c.y - g.y, c.y + g.y):
			for y in range(fy, fy + 14):
				if vol.get_voxel(x, y, z) == 0:
					vol.set_voxel(x, y, z, int(beam[0]))
					ghost.append(Vector3i(x, y, z))
	m["ghost"] = ghost
	_name_piece(built, String(m.room), Vector3i(c.x, fy, c.y) + (Vector3i(0, 0, 25) if along_x else Vector3i(25, 0, 0)))


## A board on two trestles.
static func _trestle(pal: VoxelPalette, sz: Vector3i) -> VoxelVolume:
	var v := VoxelVolume.new()
	v.create(sz)
	pal.apply_to(v)
	var plank: Array = pal.groups[&"dplank"]
	var beam: Array = pal.groups[&"dtimber"]
	for x in sz.x:
		for z in sz.z:
			v.set_voxel(x, sz.y - 1, z, int(plank[posmod(floori(z / 3.0) + (x >> 4), plank.size())]))
			var rail := x == 5 or x == 6 or x == sz.x - 7 or x == sz.x - 6
			var leg := rail and (z < 2 or z >= sz.z - 2)
			for y in sz.y - 1:
				if leg or (y == sz.y - 2 and rail):
					v.set_voxel(x, y, z, int(beam[0]))
	return v


# ------------------------------------------------------------------ the machine

## A great clockwork of rings on a railed plinth; `secret`: the hidden way of this level that its turning opens, "" none.
static func _orrery(built: Dictionary, plan: Dictionary, level: int, rm: Dictionary, m: Dictionary) -> void:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	var fy := int(rm.floor_y) - o.y
	var c := _place(built, plan, level, lo, hi, fy, Vector2i(21, 21), 24, 48)
	if c.x < 0:
		return
	var vol: VoxelVolume = built.volume
	var pal: VoxelPalette = built.pal
	var stone: Array = pal.groups[&"dflag"]
	var brass: Array = pal.groups[&"brass"]              # theme-lint: ok (VoxelPalette group id)
	var top := hi.y
	_clear(built, Vector3i(c.x - 21, fy, c.y - 21), Vector3i(c.x + 21, fy + 44, c.y + 21), fy + 44)
	var ghost: Array[Vector3i] = []
	for x in range(-19, 20):
		for z in range(-19, 20):
			var r := Vector2(x, z).length()
			if r > 18.5:
				continue
			for y in range(fy, fy + 14):
				var h := y - fy
				var rim := r > 17.0
				var id := 0
				if h < 3:
					id = int(brass[0]) if rim and h == 2 else int(stone[posmod(floori(r / 5.0) + floori(atan2(float(z), float(x)) * 3.0), stone.size())])
				elif r < 2.6 or rim and (h == 12 or posmod(roundi(atan2(float(z), float(x)) * 18.0 / PI), 3) == 0):
					id = int(brass[posmod(h, brass.size())])
				if id != 0:
					vol.set_voxel(c.x + x, y, c.y + z, id)
				elif vol.get_voxel(c.x + x, y, c.y + z) == 0:
					vol.set_voxel(c.x + x, y, c.y + z, int(stone[0]))
					ghost.append(Vector3i(c.x + x, y, c.y + z))
	for y2 in range(fy + 14, fy + 26):
		for q in 4:
			vol.set_voxel(c.x + (q & 1), y2, c.y + (q >> 1), int(brass[0]))
	m["ghost"] = ghost
	m["hub"] = Vector3(c.x + 0.5, mini(fy + 28, top - 8), c.y + 0.5)
	m["rings"] = [
		{vol = _ring(pal, 16, 3), tilt = Vector3(0.38, 0.0, 0.0), rate = 0.35},
		{vol = _ring(pal, 12, 2), tilt = Vector3(0.0, 0.0, -0.55), rate = -0.6},
		{vol = _ring(pal, 7, 2), tilt = Vector3(-0.3, 0.0, 0.7), rate = 1.1}]
	var ids: Array[String] = []
	for id2: String in built.get("mission_points", {}):
		if id2.begins_with("secret:"):
			ids.append(id2.trim_prefix("secret:"))
	ids.sort()
	m["secret"] = ids[0] if not ids.is_empty() else ""
	m["lo"] = Vector3i(c.x - 21, fy, c.y - 21)
	m["hi"] = Vector3i(c.x + 21, fy + 44, c.y + 21)
	_name_piece(built, String(m.room), Vector3i(c.x, fy, c.y + 24))
	m["ok"] = true


## A ring lying flat, `r` voxels wide from its middle, a globe of `globe` on it and marks round it.
static func _ring(pal: VoxelPalette, r: int, globe: int) -> VoxelVolume:
	var v := VoxelVolume.new()
	var n := (r + globe) * 2 + 3
	var mid := r + globe + 1
	v.create(Vector3i(n, globe * 2 + 3, n))
	pal.apply_to(v)
	var brass: Array = pal.groups[&"brass"]              # theme-lint: ok (VoxelPalette group id)
	var gold: Array = pal.groups[&"gold"]                # theme-lint: ok (VoxelPalette group id)
	for x in n:
		for z in n:
			var d := Vector2(x - mid, z - mid).length()
			if absf(d - r) <= 0.8:
				var mark := posmod(roundi(atan2(float(z - mid), float(x - mid)) * 24.0 / PI), 4) == 0
				v.set_voxel(x, globe + 1, z, int(gold[0]) if mark else int(brass[posmod(x + z, brass.size())]))
				if mark:
					v.set_voxel(x, globe + 2, z, int(brass[0]))
			for y in globe * 2 + 3:
				if Vector3(x - mid - r, y - globe - 1, z - mid).length() <= globe + 0.3:
					v.set_voxel(x, y, z, int(gold[posmod(y, gold.size())]))
	return v


# ------------------------------------------------------------------ the floor that opens

## From the middle of the room a jagged line to every way in: `cracks` [{cells: columns in order, y of the floor's top}].
static func _cracks(built: Dictionary, rm: Dictionary, m: Dictionary) -> void:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo: Vector3i = (rm.lo as Vector3i) - o
	var hi: Vector3i = (rm.hi as Vector3i) - o
	var fy := int(rm.floor_y) - o.y
	var vol: VoxelVolume = built.volume
	var row: Dictionary = m.row
	var pal: VoxelPalette = built.pal
	pal.register_group(&"moment_deep", row.get("deep", []), 0.0, row.has("light"))
	pal.register_group(&"moment_edge", row.get("edge", []))
	pal.apply_to(vol)
	var cracks: Array = []
	var from := Vector2((lo.x + hi.x) * 0.5, (lo.z + hi.z) * 0.5)
	for e: Variant in rm.exits:
		var d := (e as Vector3i) - o
		var to := Vector2(d.x, d.z)
		var far := from.distance_to(to)
		var along := (to - from).normalized()
		var side := Vector2(-along.y, along.x)
		var cells: Array[Vector3i] = []
		for i in maxi(0, int(far) - 14):
			var bend := (VoxelVolume.value_noise(i / 13.0, float(cracks.size()) * 7.0, 21) - 0.5) * 22.0 + (VoxelVolume.value_noise(i / 4.0, 3.0, 22) - 0.5) * 6.0
			var p := from + along * i + side * bend * smoothstep(0.0, 20.0, float(i)) * smoothstep(0.0, 20.0, far - i)
			var y := _floor_at(vol, int(p.x), int(p.y), fy)
			if y >= 0:
				cells.append(Vector3i(int(p.x), y, int(p.y)))
		if cells.size() >= 40:
			cracks.append({cells = cells, at = d})
	m["cracks"] = cracks
	m["lo"] = Vector3i(int(from.x) - 6, fy, int(from.y) - 6)
	m["hi"] = Vector3i(int(from.x) + 6, fy + 20, int(from.y) + 6)
	m["ok"] = not cracks.is_empty()


## The first air over the floor at this column near `fy`; -1 where there is none (water, a pit, a wall).
static func _floor_at(vol: VoxelVolume, x: int, z: int, fy: int) -> int:
	for y in range(fy + 10, fy - 10, -1):
		if y > 0 and vol.get_voxel(x, y, z) == 0 and vol.get_voxel(x, y - 1, z) != 0:
			return y if vol.get_voxel(x, y + 12, z) == 0 else -1
	return -1


## After the walk and the occupants' places are known, before anything is meshed: a hull is drawn and stood on by itself, its
## place in the level's own voxels is air again; a passage that has come down lies full of stones.
static func after_plan(built: Dictionary) -> void:
	var m: Dictionary = built.get("moment", {})
	if String(m.get("stage", "")) == "collapse" and int(m.begun) >= 0 and not bool(m.dug):
		heap(built, int(m.begun))
	var vol: VoxelVolume = built.volume
	for c: Vector3i in m.get("ghost", []):
		vol.set_voxel(c.x, c.y, c.z, 0)
	m.erase("ghost")


static func surface(built: Dictionary, k: float) -> float:
	var m: Dictionary = built.moment
	var bed := float((m.lo as Vector3i).y)
	return bed + lerpf(LOW_WATER, HIGH_WATER, clampf(k, 0.0, 1.0)) - 0.2


## Sets the basin's water in the field of the level: `k` 0 the ebb, 1 the flood.
static func set_water(built: Dictionary, field: RefCounted, k: float) -> void:
	var m: Dictionary = built.moment
	var lv: PackedFloat32Array = field.get("levels")
	var w := (built.volume as VoxelVolume).get_size().x
	var y := surface(built, k)
	for c: Vector2i in m.wet:
		lv[c.y * w + c.x] = y
	field.set("levels", lv)


## The basin's surface at the flood, as a mesh of its own (SiteStage lets it rise); null when there is none.
static func water_mesh(built: Dictionary, field: RefCounted) -> ArrayMesh:
	var m: Dictionary = built.moment
	var had: PackedFloat32Array = field.get("levels")
	var only := PackedFloat32Array()
	only.resize(had.size())
	only.fill(-64.0)
	var w := (built.volume as VoxelVolume).get_size().x
	var y := surface(built, 1.0)
	for c: Vector2i in m.wet:
		only[c.y * w + c.x] = y
	field.set("levels", only)
	var mesh: ArrayMesh = field.call(&"build_liquid_mesh", 8)
	field.set("levels", had)
	return mesh
