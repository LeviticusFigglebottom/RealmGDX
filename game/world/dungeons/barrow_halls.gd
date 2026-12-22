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

## Letters three wide (four for an N) and five high, a row a string, for words cut in stone.
const LETTERS := {
	"A": ["010", "101", "111", "101", "101"], "D": ["110", "101", "101", "101", "110"], "E": ["111", "100", "110", "100", "111"],
	"F": ["111", "100", "110", "100", "100"], "H": ["101", "101", "111", "101", "101"], "I": ["111", "010", "010", "010", "111"],
	"L": ["100", "100", "100", "100", "111"], "N": ["1001", "1101", "1011", "1001", "1001"], "O": ["111", "101", "101", "101", "111"],
	"R": ["110", "101", "110", "101", "101"], "S": ["111", "100", "111", "001", "111"], "T": ["111", "010", "010", "010", "010"],
}
const HERO_TEXT := "dungeons/hollowbone.json"


## The hero of the barrow on his bier at `c` (on the floor), the stone with his name at his head-wall, `toward` the way
## from the doors to him. The chest itself is BarrowEnd's (it opens); its place is left free. Fills `r.bier`.
static func lay_the_hero(b: DungeonBuilder, k: BedroomKit, plan: DungeonGrammar.Plan, r: Dictionary, c: Vector3i, toward: Vector3i) -> void:
	var t := ThemeData.table(HERO_TEXT)
	var mail := StringName(String((t["stuff"] as Dictionary)["mail"]))
	var boss := StringName(String((t["stuff"] as Dictionary)["boss"]))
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
			put.call(across, deep, 10, &"rug", 0 if absi(across) == 15 or absi(deep) == 6 else 1 + posmod(across / 3 + deep / 3, 2))
	for across in range(-6, 7):
		for up in range(4, 11):
			put.call(across, -10, up, &"rug", 0 if absi(across) == 6 or up == 4 else 1 + posmod(across / 3 + up / 3, 2))
	# He lies with his head to the left: boots, mail, hands folded on nothing, helm.
	for across in range(-13, 14):
		for deep in range(-4, 5):
			for up in range(11, 17):
				var g := &""
				var s := 1
				var d := absf(deep + 0.0)
				var h := float(up - 11)
				if across >= 11:                                              # feet
					if (deep in [-2, -1, 1, 2]) and h < (5.0 if across == 13 else 3.0):
						g = &"dcloth"
				elif across >= 1:                                             # legs, bones under what is left of the mail
					if absi(deep) in [1, 2] and h < 2.0:
						g = &"bone" if across > 5 else mail
						s = 1 + posmod(across, 2)
				elif across >= -7:                                            # the mail coat
					if Vector2(d / 4.0, h / 3.4).length() <= 1.0:
						g = mail
						s = posmod(across + deep + up, 3)
				elif across == -8:
					if d <= 1.0 and h < 2.0:
						g = &"bone"
				elif Vector3((across + 11) / 2.6, (h - 2.0) / 2.6, d / 2.6).length() <= 1.05:      # skull in an open helm
					g = mail if across < -11 or h >= 4.0 else &"bone"
					s = 1 if g == mail else 2
				if g != &"":
					put.call(across, deep, up, g, s)
	for q: Array in [[-3, -3], [-3, -2], [-2, -1], [-3, 0], [-2, 1], [-3, 2], [-3, 3]]:                    # arms, and the hands together
		put.call(int(q[0]), int(q[1]), 15 if absi(int(q[1])) < 2 else 14, &"bone", 2)
	put.call(-11, -1, 15, &"dark", 0)
	put.call(-11, 1, 15, &"dark", 0)
	# His shield, leant against the slab at the feet.
	for up in range(-6, 7):
		for across in range(-6, 7):
			var ring := Vector2(across, up).length()
			if ring <= 6.4:
				put.call(16 + across, -11, 8 + up, mail if ring > 5.4 else (boss if ring < 1.5 else &"dtimber"), 1 + (0 if ring > 5.4 else posmod(across, 2)))
	# The stone at his back, and what is cut in it.
	var words: Array = t["cut"]
	for up in 54:
		for across in range(-19, 20):
			var round_top := 0 if up < 44 else (up - 43) * (up - 43) / 8
			if absi(across) > 19 - round_top:
				continue
			for deep in range(15, 20):
				var chip := VoxelVolume.hash3(across / 2, up / 2, 5) < 0.06 and (absi(across) > 15 or up > 48)
				if deep == 15 and chip:
					continue
				put.call(across, deep, up, &"cstone", 2 + int(VoxelVolume.hash3(across / 4, up / 3, 9) * 1.99))
	for li in words.size():
		var line := String(words[li])
		var wide := -1
		for ci in line.length():
			wide += String((LETTERS[line[ci]] as Array)[0]).length() + 1
		var at := -wide / 2
		for ci in line.length():
			var rows: Array = LETTERS[line[ci]]
			for row in rows.size():
				for col in String(rows[row]).length():
					if String(rows[row])[col] == "1":
						put.call(at + col, 15, 46 - li * 7 - row, &"dark", 0)
			at += String(rows[0]).length() + 1
	# Candles that should have gone out long ago, and their light on him.
	var lamp: Array = (t["lights"] as Dictionary)["candle"]
	var over: Array = (t["lights"] as Dictionary)["over_him"]
	for side: int in [-1, 1]:
		var cp := c + right * side * 27 + toward * 6
		k.candelabra(cp)
		_pool(plan, Vector3(cp) + Vector3(0.0, 17.0, 0.0) - Vector3(toward) * 6.0, Color.html(String(lamp[0])), float(lamp[1]), float(lamp[2]))
	_pool(plan, Vector3(c) + Vector3(0.0, 46.0, 0.0) - Vector3(toward) * 12.0, Color.html(String(over[0])), float(over[1]), float(over[2]))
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
