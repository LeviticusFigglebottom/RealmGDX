class_name BarrowHalls
extends RefCounted
## P3 combat-feel round five: the Hollowbone Barrow's halls, big enough to fight in.
##
## DungeonGrammar lays a barrow of 3.5 m rooms and 1.6 m passages: too small for a pack, a hero and a camera. `plan_for`
## takes the same seeded plan and spreads it to the sizes of DungeonSpace (docs/prod/dungeons/SPACE.md): the lairs are
## 10.5 m chambers, the crypt 10 m wide, the rest 9 m, the passages 3.25 m with 2.25 m doors, with the same rooms,
## doors, stairs and passages in the same places relative to one another. The lairs are dressed here (cover, bones and webs along the walls, the floor left open), the warren
## gets side burrows its goblins come out of, and each lair has its own pools of light (`plan.lair_lights`).
## The room at the end holds the hero the barrow was raised for (`lay_the_hero`; BarrowEnd is what a player does there).
## Pure data and seeded (RealmRng through DungeonGrammar); safe on a worker thread.

const LAIR_HALF := 84                # 10.5 m square
const LAIR_HEAD := 68                # 4.25 m
const HERO_HALF := 80
const ROOM_HALF := 72
const ROOM_HEAD := 60
const WAY_W := 52                    # passages and stairs, 3.25 m
const WAY_H := 52
const GATE_W := 36
const GAP := 60                      # wall to wall between neighbouring rooms of full width
const MARGIN := 44
const BURROW_W := 22                 # 1.4 m wide, 2.4 m high, 1.5 m deep
const BURROW_H := 38
const BURROW_D := 24
const BURROWS := 4
const FACTION_ENTITY := 0x0B0B


## `roster`: the site's occupant lines (a DungeonRoster spec's `pack`); empty = the Hollowbone Barrow's own three.
static func plan_for(seed_v: int, biome: StringName, theme: StringName, gore: StringName = &"low", roster: Array = []) -> DungeonGrammar.Plan:
	return widen(DungeonGrammar.generate(seed_v, biome, theme, gore), seed_v, roster)


static func build(seed_v: int, biome: StringName, theme: StringName) -> Dictionary:
	return DungeonGrammar.build(plan_for(seed_v, biome, theme), null, Vector3i.ZERO)


## Spreads a DungeonGrammar plan in place and names its lairs.
static func widen(plan: DungeonGrammar.Plan, seed_v: int, roster: Array = []) -> DungeonGrammar.Plan:
	plan.roster = DungeonOccupants.fieldable(roster)
	plan.lairs = _choose_lairs(plan, seed_v)
	var lair_ids: Array = plan.lairs.values()
	var old_rooms := {}
	for rid: StringName in plan.rooms:
		old_rooms[rid] = (plan.rooms[rid] as Dictionary).duplicate(true)

	# How far the rooms of each column and row reach from its centre, and the new centres.
	var half_x: Array[int] = [ROOM_HALF, ROOM_HALF, ROOM_HALF]
	var half_z: Array[int] = [ROOM_HALF, ROOM_HALF, ROOM_HALF]
	for rid: StringName in plan.rooms:
		var h := LAIR_HALF if rid in lair_ids else (HERO_HALF if rid == &"hero_room" else ROOM_HALF)
		for g: Vector2i in plan.rooms[rid].grid:
			half_x[g.x] = maxi(half_x[g.x], h)
			half_z[g.y] = maxi(half_z[g.y], h)
	var at_x := _centres(half_x)
	var at_z := _centres(half_z)
	plan.size = Vector3i(_round_up(at_x[2] + half_x[2] + MARGIN), plan.size.y, _round_up(at_z[2] + half_z[2] + MARGIN))

	for rid: StringName in plan.rooms:
		var r: Dictionary = plan.rooms[rid]
		var cells: Array = r.grid
		if cells.is_empty():
			continue
		var h := LAIR_HALF if rid in lair_ids else (HERO_HALF if rid == &"hero_room" else ROOM_HALF)
		var lo_g := Vector2i(3, 3)
		var hi_g := Vector2i(-1, -1)
		for g: Vector2i in cells:
			lo_g = lo_g.min(g)
			hi_g = hi_g.max(g)
		var top: int = r.hi.y
		if rid in lair_ids:
			top = int(r.floor_y) + LAIR_HEAD
			r.ceiling_h = LAIR_HEAD
			r.ceiling_style = &"rock"
			r.floor_style = &"dirt"
			r.wall_style = &"cobble"
		elif rid != &"hero_room" and str(r.kind) != "alcove":
			top = maxi(top, int(r.floor_y) + ROOM_HEAD)
			r.ceiling_h = top - int(r.floor_y)
		r.lo = Vector3i(at_x[lo_g.x] - h, r.lo.y, at_z[lo_g.y] - h)
		r.hi = Vector3i(at_x[hi_g.x] + h, top, at_z[hi_g.y] + h)

	# The alcove keeps its size and slides with its host's wall.
	for rid: StringName in plan.rooms:
		var r: Dictionary = plan.rooms[rid]
		if str(r.kind) != "alcove":
			continue
		var host: Dictionary = plan.rooms[r.host]
		var d: Vector2i = r.dir
		var mid := _mid(host)
		var deep := Vector3i(22, 44, 28) if d.x != 0 else Vector3i(28, 44, 22)
		var lo := Vector3i(mid.x - 14, r.lo.y, mid.y - 14)
		if d.x != 0:
			lo.x = (host.hi as Vector3i).x if d.x > 0 else (host.lo as Vector3i).x - 22
		else:
			lo.z = (host.hi as Vector3i).z if d.y > 0 else (host.lo as Vector3i).z - 22
		r.lo = lo
		r.hi = lo + deep
		r.exits = [Vector3i(lo.x + deep.x / 2, r.floor_y, lo.z + deep.z / 2)]
		# Round nine: the barrow's stone, its host's walls (the grammar's ashlar is big flat blocks of one shade: a hand
		# off the lens, in his own view, it read as grey placeholder panels with black lines).
		r.wall_style = host.get("wall_style", &"cobble") if str(host.get("wall_style", &"ashlar")) != "ashlar" else &"cobble"

	# Passages run between the same two walls, about the same centre line, as wide as a main way must be.
	var mid_shift := {}
	for c: Dictionary in plan.corridors:
		var along_x := int(c.axis) == 0
		var a: Dictionary = plan.rooms[c.from]
		var b: Dictionary = plan.rooms[c.to]
		if (along_x and (a.lo as Vector3i).x > (b.lo as Vector3i).x) or (not along_x and (a.lo as Vector3i).z > (b.lo as Vector3i).z):
			var t := a
			a = b
			b = t
		var old_mid := Vector3i(((c.lo as Vector3i).x + (c.hi as Vector3i).x) / 2, 0, ((c.lo as Vector3i).z + (c.hi as Vector3i).z) / 2)
		var lo: Vector3i = c.lo
		var hi: Vector3i = c.hi
		if along_x:
			var dz := at_z[_cell_of(old_mid.z)] - _old_centre(old_mid.z)
			lo = Vector3i(a.hi.x, lo.y, lo.z + dz)
			hi = Vector3i(b.lo.x, hi.y, hi.z + dz)
		else:
			var dx := at_x[_cell_of(old_mid.x)] - _old_centre(old_mid.x)
			lo = Vector3i(lo.x + dx, lo.y, a.hi.z)
			hi = Vector3i(hi.x + dx, hi.y, b.lo.z)
		if along_x:
			lo.z = (lo.z + hi.z) / 2 - WAY_W / 2
			hi.z = lo.z + WAY_W
		else:
			lo.x = (lo.x + hi.x) / 2 - WAY_W / 2
			hi.x = lo.x + WAY_W
		hi.y = maxi(int(c.from_y), int(c.to_y)) + WAY_H
		c.lo = lo
		c.hi = hi
		mid_shift[c.id] = Vector3i((lo.x + hi.x) / 2, 0, (lo.z + hi.z) / 2) - old_mid
	for dr: Dictionary in plan.doors:
		dr.base = (dr.base as Vector3i) + (mid_shift[dr.corridor_id] as Vector3i)
		dr.w = GATE_W
	for st: Dictionary in plan.stair_links:
		for c: Dictionary in plan.corridors:
			if str(c.id) == str(st.corridor_id):
				st.corr_lo = c.lo
				st.corr_hi = c.hi
				st.width = WAY_W
				st.ceiling_y = c.hi.y
				st.min_headroom = int(c.hi.y) - int(st.y_hi)

	# Where passages and the alcove open into each room.
	for rid: StringName in plan.rooms:
		var r: Dictionary = plan.rooms[rid]
		if str(r.kind) == "alcove":
			continue
		var was: Dictionary = old_rooms[rid]
		var ex_out: Array = []
		for e: Vector3i in was.exits:
			var p := Vector3i(at_x[_cell_of(e.x)] + e.x - _old_centre(e.x), e.y, at_z[_cell_of(e.z)] + e.z - _old_centre(e.z))
			if e.x == (was.lo as Vector3i).x or e.x == (was.hi as Vector3i).x:
				p.x = (r.lo as Vector3i).x if e.x == (was.lo as Vector3i).x else (r.hi as Vector3i).x
			elif e.z == (was.lo as Vector3i).z or e.z == (was.hi as Vector3i).z:
				p.z = (r.lo as Vector3i).z if e.z == (was.lo as Vector3i).z else (r.hi as Vector3i).z
			ex_out.append(p)
		r.exits = ex_out

	var ent := _mid(plan.rooms[plan.entrance_room_id])
	plan.entrance_pos = Vector3i(ent.x, plan.entrance_pos.y, ent.y)
	var hero: Dictionary = plan.rooms[&"hero_room"]
	var hm := _mid(hero)
	plan.hero_room_pos = Vector3i(hm.x, plan.hero_room_pos.y, hm.y)
	hero.ossuary_end = DungeonGrammar._pick_intact_short_end(hero)
	plan.loot_anchors.clear()
	plan.dark_anchors.clear()
	DungeonGrammar._plan_anchors(plan, seed_v)
	_plan_burrows(plan)
	return plan


## Which side room each lodger took (the alcove is nobody's lair). The same counter-based draw as DungeonOccupants.
static func _choose_lairs(plan: DungeonGrammar.Plan, seed_v: int) -> Dictionary:
	var free: Array = []
	for rid: StringName in plan.rooms:
		if not (str(plan.rooms[rid].kind) in ["hero_room", "vestibule", "alcove"]):
			free.append(rid)
	free.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var out := {}
	var side_i := 0
	var roster: Array = DungeonOccupants.roster_of(plan)
	for li in roster.size():
		var line: Dictionary = roster[li]
		if String(line.where) == "hero_room" or free.is_empty() or out.has(String(line.species)):
			continue
		var pick := RealmRng.draw_int_range(seed_v, FACTION_ENTITY, RealmRng.STREAM_MON_SPAWN, 100 + li, side_i, 0, free.size() - 1)
		out[String(line.species)] = free[pick]
		free.remove_at(pick)
		side_i += 1
	return out


## The warren's side burrows: short dark holes in walls that no passage, alcove or neighbour uses.
static func _plan_burrows(plan: DungeonGrammar.Plan) -> void:
	plan.burrows = []
	if not plan.lairs.has("goblin_tribe"):
		return
	var r: Dictionary = plan.rooms[plan.lairs["goblin_tribe"]]
	var mid := _mid(r)
	var fy: int = r.floor_y
	for off: int in [-54, 54, 0]:
		for side in 4:
			if plan.burrows.size() >= BURROWS:
				return
			var n: Vector3i = [Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 0), Vector3i(0, 0, -1)][side]
			var lat := off if side % 2 == 0 else -off
			var lo: Vector3i
			var hi: Vector3i
			if n.x != 0:
				lo = Vector3i((r.hi as Vector3i).x if n.x > 0 else (r.lo as Vector3i).x - BURROW_D, fy, mid.y + lat - BURROW_W / 2)
				hi = lo + Vector3i(BURROW_D, BURROW_H, BURROW_W)
			else:
				lo = Vector3i(mid.x + lat - BURROW_W / 2, fy, (r.hi as Vector3i).z if n.z > 0 else (r.lo as Vector3i).z - BURROW_D)
				hi = lo + Vector3i(BURROW_W, BURROW_H, BURROW_D)
			if lo.x < 8 or lo.z < 8 or hi.x > plan.size.x - 8 or hi.z > plan.size.z - 8:
				continue
			var clear := true
			for o: Dictionary in plan.rooms.values() + plan.corridors:
				if o != r and lo.x - 5 < (o.hi as Vector3i).x and hi.x + 5 > (o.lo as Vector3i).x and lo.z - 5 < (o.hi as Vector3i).z and hi.z + 5 > (o.lo as Vector3i).z:
					clear = false
					break
			if not clear:
				continue
			plan.burrows.append({lo = lo, hi = hi, n = n, home = Vector3i((lo.x + hi.x) / 2, fy, (lo.z + hi.z) / 2)})
			(r.exits as Array).append(Vector3i((lo.x + hi.x) / 2 - n.x * BURROW_D / 2, fy, (lo.z + hi.z) / 2 - n.z * BURROW_D / 2))


# ------------------------------------------------------------------ the refuge (DbBarrowRefuge hangs its door)

## [along the wall, deep, how far its door keeps from the ways in, clear floor before it]: the best first; where no wall has room, less.
const REFUGE_SIZES := [[48, 44, 44, 28], [48, 44, 32, 22], [40, 34, 28, 20], [34, 28, 24, 16], [30, 24, 20, 14]]
const REFUGE_H := 38
const REFUGE_WALL := 7                # the wall the door hangs in
const REFUGE_DOOR := Vector2i(18, 36)


## A small chamber off one of the first halls a newcomer walks through, never the king's nor the one before it: the first piece of bare wall,
## nearest the way in, with clear floor before it and solid ground behind. Fills `plan.refuge` {lo, hi, dir, face, wide, high, host, home, back
## (the halls between it and the way out)}. Dug when all else stands, and not in journeys from before it.
static func dig_refuge(b: DungeonBuilder, plan: DungeonGrammar.Plan) -> void:
	plan.refuge = {}
	if RegionSwitch.number() < RegionSwitch.GROUNDED:
		return                                          # (a new journey always has one: test_db_barrow_refuge RF1)
	var from := _ways_from(plan)
	var hosts: Array = from.keys().filter(func(id: String) -> bool:
		return id != String(plan.hero_room_id) and not ["hero_room", "alcove"].has(String((plan.rooms[StringName(id)] as Dictionary).kind)) and not (from[id] as Array).has(String(plan.hero_room_id)))
	var webs := String(plan.lairs.get("giant_spider", ""))
	hosts.sort_custom(func(x: String, y: String) -> bool:      # not the hall he comes down into if there is another; not through the webs
		var rx := _refuge_rank(from[x], webs)
		var ry := _refuge_rank(from[y], webs)
		return rx < ry or rx == ry and x < y)
	for size: Array in REFUGE_SIZES:
		for id: String in hosts:
			var u := _refuge_in(b, plan, plan.rooms[StringName(id)], size)
			if u.is_empty():
				continue
			u["host"] = id
			u["back"] = from[id]
			u["size"] = REFUGE_SIZES.find(size)
			plan.refuge = u
			_dig(b, u)
			return


## A journey whose king has clear air over his floor: no roots and no lamp hang before the lens there.
static func clear_air(plan: DungeonGrammar.Plan) -> bool:
	return not plan.lairs.is_empty() and RegionSwitch.number() >= RegionSwitch.GROUNDED


## A torch on either long wall, across from one another, where two lamps hung.
static func wall_lights(b: DungeonBuilder, r: Dictionary, about: Vector2i, along_x: bool) -> void:
	var lo: Vector3i = r.lo                       # (typed: a worker walks here, tools/op_lint)
	var hi: Vector3i = r.hi
	for s: int in [-1, 1]:
		var n := Vector3i(0, 0, s) if along_x else Vector3i(s, 0, 0)
		for shift: int in [36, 20, 52, 4, -12, -28]:
			var t := Vector3i(about.x + (s * shift if along_x else 0), int(r.floor_y) + 34, about.y + (0 if along_x else s * shift))
			while not b.solid(t.x + n.x, t.y, t.z + n.z) and t.x > lo.x and t.x < hi.x and t.z > lo.z and t.z < hi.z:
				t += n
			var clear := b.solid(t.x + n.x, t.y, t.z + n.z) and not b.solid(t.x, t.y, t.z)
			for e: Vector3i in r.exits:
				clear = clear and Vector2(e.x - t.x, e.z - t.z).length() > 30.0
			if clear:
				b.torch(t, -n)
				break


## Moss and roots along the walls of a hall only, a pace wide.
static func drape_edges(b: DungeonBuilder, r: Dictionary, profile: Dictionary, salt: int) -> void:
	const PACE := 18
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	for q: Array in [[lo, Vector3i(hi.x, hi.y, lo.z + PACE)], [Vector3i(lo.x, lo.y, hi.z - PACE), hi], [Vector3i(lo.x, lo.y, lo.z + PACE), Vector3i(lo.x + PACE, hi.y, hi.z - PACE)],
			[Vector3i(hi.x - PACE, lo.y, lo.z + PACE), Vector3i(hi.x, hi.y, hi.z - PACE)]]:
		b.drape_life(q[0], q[1], float(profile.hmoss_chance), &"hmoss", 5, salt)
		b.drape_life(q[0], q[1], float(profile.root_chance), &"root", 4, salt + 97)


static func _refuge_rank(way: Array, webs: String) -> int:
	return (way.size() if way.size() > 1 else 3) + (10 if webs != "" and way.has(webs) else 0)


## Each hall and the halls one walks through to it from the way in, itself the last.
static func _ways_from(plan: DungeonGrammar.Plan) -> Dictionary:
	var start := String(plan.entrance_room_id)
	var out := {start: [start]}
	var line: Array[String] = [start]
	while not line.is_empty():
		var here: String = line.pop_front()
		for c: Dictionary in plan.corridors:
			for ends: Array in [[String(c.from), String(c.to)], [String(c.to), String(c.from)]]:
				var near: String = ends[0]                 # (typed: a worker walks here, tools/op_lint)
				var far: String = ends[1]
				if near == here and not out.has(far):
					out[far] = (out[here] as Array) + [far]
					line.append(far)
	return out


static func _refuge_in(b: DungeonBuilder, plan: DungeonGrammar.Plan, r: Dictionary, size: Array) -> Dictionary:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	var mid := _mid(r)
	var offs: Array = [0]
	for k in range(1, 13):
		offs.append_array([k * 7, -k * 7])
	for off: int in offs:
		for dir: Vector3i in [Vector3i(1, 0, 0), Vector3i(0, 0, 1), Vector3i(-1, 0, 0), Vector3i(0, 0, -1)]:
			var side := Vector3i(absi(dir.z), 0, absi(dir.x))
			var face := Vector3i((hi.x if dir.x > 0 else lo.x) if dir.x != 0 else mid.x + off, fy, (hi.z if dir.z > 0 else lo.z) if dir.z != 0 else mid.y + off)
			if absi(off) > ((hi.z - lo.z) if dir.x != 0 else (hi.x - lo.x)) / 2 - 16:
				continue                                  # past the end of this wall
			var near_way := false
			for e: Vector3i in r.exits:
				near_way = near_way or Vector2(e.x - face.x, e.z - face.z).length() < float(size[2])
			if near_way:
				continue
			var a := face + dir * REFUGE_WALL - side * (int(size[0]) / 2)
			var z := face + dir * (REFUGE_WALL + int(size[1])) + side * (int(size[0]) / 2)
			var clo := Vector3i(mini(a.x, z.x), fy, mini(a.z, z.z))
			var chi := Vector3i(maxi(a.x, z.x), fy + REFUGE_H, maxi(a.z, z.z))
			if clo.x < 8 or clo.z < 8 or chi.x > plan.size.x - 8 or chi.z > plan.size.z - 8 or not _bare(b, clo - Vector3i(5, 5, 5), chi + Vector3i(5, 5, 5)):
				continue
			if not _open_before(b, face, dir, side, int(size[3])):
				continue
			return {lo = clo, hi = chi, dir = dir, face = face, wide = REFUGE_DOOR.x, high = REFUGE_DOOR.y, home = Vector3i((clo.x + chi.x) / 2, fy, (clo.z + chi.z) / 2)}
	return {}


## Nothing but ground from `lo` to `hi`.
static func _bare(b: DungeonBuilder, lo: Vector3i, hi: Vector3i) -> bool:
	for y in range(lo.y, hi.y, 4):
		for z in range(lo.z, hi.z, 3):
			for x in range(lo.x, hi.x, 3):
				if not b.solid(x, y, z):
					return false
	return true


## Clear floor of a man's width and more before the wall, up to the lintel, and wall all round the doorway.
static func _open_before(b: DungeonBuilder, face: Vector3i, dir: Vector3i, side: Vector3i, deep: int) -> bool:
	for u in range(-mini(14, deep), mini(14, deep) + 1, 2):
		for v in range(2, deep, 2):
			var q := face - dir * v + side * u - Vector3i(maxi(dir.x, 0), 0, maxi(dir.z, 0))
			if not b.solid(q.x, face.y - 1, q.z):
				return false
			for y in range(face.y + 1, face.y + REFUGE_DOOR.y, 4):
				if b.solid(q.x, y, q.z):
					return false
	return true


static func _dig(b: DungeonBuilder, u: Dictionary) -> void:
	b.carve(u.lo, u.hi)
	b.dress_m4({lo = u.lo, hi = u.hi}, &"dirt", &"rock", &"cobble", 0.0)
	var dir: Vector3i = u.dir
	var side := Vector3i(absi(dir.z), 0, absi(dir.x))
	var a: Vector3i = (u.face as Vector3i) - dir * 3 - side * (REFUGE_DOOR.x / 2)
	var z: Vector3i = (u.face as Vector3i) + dir * (REFUGE_WALL + 1) + side * (REFUGE_DOOR.x / 2)
	var lo := Vector3i(mini(a.x, z.x), (u.face as Vector3i).y, mini(a.z, z.z))
	var hi := Vector3i(maxi(a.x, z.x), (u.face as Vector3i).y + REFUGE_DOOR.y, maxi(a.z, z.z))
	# its frame, a finger proud of the wall, and the opening in it; the floor runs through
	var out := Vector3i(absi(dir.x), 0, absi(dir.z))
	b.box(lo + out * 2 - side * 3, hi - out * 2 + side * 3 + Vector3i(0, 3, 0), &"dtimber")
	b.carve(lo, hi)
	b.box(Vector3i(lo.x, lo.y - 1, lo.z), Vector3i(hi.x, lo.y, hi.z), &"dplank")


# ------------------------------------------------------------------ dressing (called by DungeonGrammar.build)

static func furnish(b: DungeonBuilder, k: BedroomKit, plan: DungeonGrammar.Plan, r: Dictionary) -> bool:
	if str(r.id) == str(plan.lairs.get("goblin_tribe", &"")):
		_warren(b, k, plan, r)
		return true
	if str(r.id) == str(plan.lairs.get("giant_spider", &"")):
		_web_hollow(b, k, plan, r)
		return true
	return false


static func _warren(b: DungeonBuilder, k: BedroomKit, plan: DungeonGrammar.Plan, r: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	for i in plan.burrows.size():
		var u: Dictionary = plan.burrows[i]
		b.carve(u.lo, u.hi)
		b.dress_m4({lo = u.lo, hi = u.hi}, &"dirt", &"rock", &"cobble", 0.1)
		# A crooked timber mouth with a torch beside it, and the torch's glow on whoever comes out.
		var n: Vector3i = u.n
		var side := Vector3i(absi(n.z), 0, absi(n.x))
		var mouth: Vector3i = (u.home as Vector3i) - n * (BURROW_D / 2 - 1)
		for s: int in [-BURROW_W / 2, BURROW_W / 2 - 3]:
			var p := mouth + side * s
			b.box(p - side * 0, p + side * 3 + Vector3i(absi(n.x), 0, absi(n.z)) * 3 + Vector3i(0, BURROW_H, 0), &"dtimber")
		var l := mouth - side * (BURROW_W / 2 + 2) + Vector3i(0, BURROW_H - 4 + i % 2, 0)
		b.box(l, l + side * (BURROW_W + 4) + Vector3i(absi(n.x), 0, absi(n.z)) * 3 + Vector3i(0, 4, 0), &"dtimber")
		for s2: int in [1, -1]:
			var t := mouth - n * 1 + side * s2 * (BURROW_W / 2 + 6) + Vector3i(0, 30, 0)
			if b.solid(t.x + n.x, t.y, t.z + n.z) and not b.solid(t.x, t.y, t.z):
				b.torch(t, -n)
				_pool(plan, Vector3(t) - Vector3(n) * 10.0 - Vector3(0.0, 8.0, 0.0), Color(1.0, 0.55, 0.22), 2.6, 4.2)
				break
	# The smoke hole: cold daylight on the middle of the floor, fire in the corners.
	var m := _mid(r)
	_pool(plan, Vector3(m.x, fy + 54, m.y), Color(0.58, 0.70, 0.96), 2.8, 5.6)
	# Plunder heaped along the walls; nothing stands in the middle.
	for q: Array in _corners(lo, hi):
		var c: Vector2i = q[0]
		var sx: int = q[1]
		var sz: int = q[2]
		if not DungeonGrammar._clear_of_exits(r, Vector3i(c.x - 9, fy, c.y - 9), Vector3i(c.x + 9, fy, c.y + 9), 4):
			continue
		match int(q[3]):
			0:
				b.brazier_at(c.x, c.y, fy)
				_pool(plan, Vector3(c.x + sx * 3, fy + 22, c.y + sz * 3), Color(1.0, 0.52, 0.20), 4.2, 6.5)
			1:
				k.crate(Vector3i(c.x - 8, fy, c.y - 8), Vector3i(9, 9, 9))
				k.crate(Vector3i(c.x + 2, fy, c.y - 6), Vector3i(7, 7, 7))
				k.sack(Vector3i(c.x - 3, fy, c.y + 6), 3)
			2:
				k.barrel(Vector3i(c.x - 4, fy, c.y - 3), 4, 11)
				k.barrel(Vector3i(c.x + 5, fy, c.y - 4), 4, 10)
				k.sack(Vector3i(c.x, fy, c.y + 6), 3)
				# The second fire, across the room from the first: wherever they fight, one of the two is behind them. A
				# torch on the wall, not a brazier: a brazier here stood in the way of the goblins' own burrow.
				for step in range(0, 40):
					var t := Vector3i(c.x + sx * step, fy + 30, c.y)
					if b.solid(t.x + sx, t.y, t.z) and not b.solid(t.x, t.y, t.z):
						b.torch(t, Vector3i(-sx, 0, 0))
						_pool(plan, Vector3(t) - Vector3(sx, 0.0, 0.0) * 10.0 - Vector3(0.0, 8.0, 0.0), Color(1.0, 0.52, 0.20), 3.6, 6.0)
						break
			3:
				k.crate(Vector3i(c.x - 6, fy, c.y - 4), Vector3i(10, 8, 8))
				k.barrel(Vector3i(c.x - 2, fy, c.y + 8), 4, 11)


static func _web_hollow(b: DungeonBuilder, k: BedroomKit, plan: DungeonGrammar.Plan, r: Dictionary) -> void:
	var lo: Vector3i = r.lo
	var hi: Vector3i = r.hi
	var fy: int = r.floor_y
	for q: Array in _corners(lo, hi):
		var c: Vector2i = q[0]
		var sx: int = q[1]
		var sz: int = q[2]
		var wx := lo.x if sx > 0 else hi.x - 1
		var wz := lo.z if sz > 0 else hi.z - 1
		for y: int in [hi.y - 1, fy + 50]:
			k.cobweb(Vector3i(wx, y, wz), Vector3i(sx, 0, 0), Vector3i(0, 0, sz), 22 if y > fy + 40 else 14)
		if not DungeonGrammar._clear_of_exits(r, Vector3i(c.x - 9, fy, c.y - 9), Vector3i(c.x + 9, fy, c.y + 9), 4):
			continue
		if int(q[3]) % 2 == 0:
			b.fungus(c.x - sx * 2, c.y - sz * 2, fy, 8)
			_pool(plan, Vector3(c.x + sx * 2, fy + 14, c.y + sz * 2), Color(0.30, 0.86, 0.80), 2.6, 5.0)
		else:
			_cocoon(b, Vector3i(c.x, fy, c.y), 1.5)
			_cocoon(b, Vector3i(c.x + sx * 11, fy, c.y - sz * 4), 1.0)
	# Moonlight through a crack in the roof: the one clear pool, over the middle of the floor.
	var m := _mid(r)
	_pool(plan, Vector3(m.x, fy + 56, m.y), Color(0.56, 0.68, 0.95), 3.4, 6.0)


# ------------------------------------------------------------------ the end of it: the hero on his bier

const HERO_TEXT := "dungeons/hollowbone.json"


## The bier of the barrow's hero at `c` (on the floor) and the stone behind it (BarrowHero lies on it), `toward` the way
## from the doors to him. The chest itself is BarrowEnd's (it opens); its place is left free. Fills `r.bier`.
static func lay_the_hero(b: DungeonBuilder, k: BedroomKit, plan: DungeonGrammar.Plan, r: Dictionary, c: Vector3i, toward: Vector3i) -> void:
	var t := ThemeData.table(HERO_TEXT)
	var right := Vector3i(-toward.z, 0, toward.x)       # of one who stands before him and looks at him
	var put := func(across: int, deep: int, up: int, group: StringName, shade: int) -> void:
		var p := c + right * across + toward * deep + Vector3i(0, up, 0)
		b.put(p.x, p.y, p.z, group, shade)
	# Two steps of worn stone and the slab.
	for deep in range(-11, 12):
		for across in range(-22, 23):
			for up in 10:
				var half := Vector2i(22, 11) if up < 2 else (Vector2i(19, 8) if up < 8 else Vector2i(20, 9))
				if absi(across) > half.x or absi(deep) > half.y:
					continue
				if absi(across) == half.x and absi(deep) == half.y:
					continue                                # corners knocked off
				var worn := int(VoxelVolume.hash3(across / 3, up, deep / 3) * 1.99)
				var niche := up >= 3 and up < 7 and deep == -8 and posmod(across + 19, 8) >= 2 and posmod(across + 19, 8) < 6
				if niche:
					put.call(across, deep, up, &"dark", 0)
					continue
				put.call(across, deep, up, &"cstone", (3 if up >= 8 else 1) + worn)
	# A cloth under him, over the edge toward whoever comes.
	for across in range(-15, 16):
		for deep in range(-6, 7):
			put.call(across, deep, 10, &"rug", 0 if absi(across) == 15 or absi(deep) == 6 else 1 + int(VoxelVolume.value_noise(across / 5.0, deep / 4.0, 17) * 1.6))
	for across in range(-6, 7):
		for up in range(4, 11):
			put.call(across, -10, up, &"rug", 0 if absi(across) == 6 or up == 4 else 1 + int(VoxelVolume.value_noise(across / 5.0, up / 4.0, 17) * 1.6))
	# The body of the stone at his back. Its face, the words in it, himself and his shield are BarrowHero's.
	for up in 54:
		var half := BarrowHero.stone_half(up)
		for across in range(-half, half + 1):
			for deep in range(16, 20):
				put.call(across, deep, up, &"cstone", int(VoxelVolume.hash3(across / 4, up / 3, 9) * 1.99))
	# Candles that should have gone out long ago, and their light on him.
	var lamp: Array = (t["lights"] as Dictionary)["candle"]
	var over: Array = (t["lights"] as Dictionary)["over_him"]
	for side: int in [-1, 1]:
		var cp := c + right * side * 27 + toward * 6
		k.candelabra(cp)
		_pool(plan, Vector3(cp) + Vector3(0.0, 17.0, 0.0) - Vector3(toward) * 6.0, Color.html(String(lamp[0])), float(lamp[1]), float(lamp[2]))
	_pool(plan, Vector3(c) + Vector3(0.0, 46.0, 0.0) - Vector3(toward) * 12.0, Color.html(String(over[0])), float(over[1]), float(over[2]))
	# One walks round behind the stone: without a light of its own its back was a black slab.
	_pool(plan, Vector3(c) + Vector3(0.0, 34.0, 0.0) + Vector3(toward) * 46.0, Color.html(String(lamp[0])), 2.2, 5.0)
	r.bier = {at = c, toward = toward, right = right, chest = c + right * 34 - toward * 14, stone = c + toward * 14}


static func _cocoon(b: DungeonBuilder, c: Vector3i, size: float) -> void:
	var rad := Vector3(3.2, 6.0, 3.2) * size
	for dy in range(0, int(rad.y * 2.0)):
		for dz in range(-int(rad.z) - 1, int(rad.z) + 2):
			for dx in range(-int(rad.x) - 1, int(rad.x) + 2):
				if Vector3(dx / rad.x, (dy - rad.y + 0.5) / rad.y, dz / rad.z).length() <= 1.0:
					b.put(c.x + dx, c.y + dy, c.z + dz, &"linen", 1 + int(VoxelVolume.hash3((dx + dy) / 2, dy / 3, dz) * 1.99))


static func _pool(plan: DungeonGrammar.Plan, at: Vector3, color: Color, energy: float, range_m: float) -> void:
	plan.lair_lights.append({pos = at, color = color, energy = energy, range = range_m})


## [corner point 13 voxels in from both walls, direction into the room (x, z), index]
static func _corners(lo: Vector3i, hi: Vector3i) -> Array:
	return [
		[Vector2i(lo.x + 13, lo.z + 13), 1, 1, 0], [Vector2i(hi.x - 13, lo.z + 13), -1, 1, 1],
		[Vector2i(hi.x - 13, hi.z - 13), -1, -1, 2], [Vector2i(lo.x + 13, hi.z - 13), 1, -1, 3],
	]


static func _mid(r: Dictionary) -> Vector2i:
	return Vector2i(((r.lo as Vector3i).x + (r.hi as Vector3i).x) / 2, ((r.lo as Vector3i).z + (r.hi as Vector3i).z) / 2)


static func _centres(half: Array[int]) -> Array[int]:
	var a := MARGIN + half[0]
	var b := a + half[0] + GAP + half[1]
	return [a, b, b + half[1] + GAP + half[2]]


static func _cell_of(v: int) -> int:
	return clampi(roundi(float(v - DungeonGrammar.ORIGIN_XZ) / DungeonGrammar.PITCH), 0, 2)


static func _old_centre(v: int) -> int:
	return DungeonGrammar.ORIGIN_XZ + _cell_of(v) * DungeonGrammar.PITCH


static func _round_up(v: int) -> int:
	return ceili(v / 16.0) * 16
