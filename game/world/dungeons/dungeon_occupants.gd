class_name DungeonOccupants
extends RefCounted
## WS8: where the occupant faction of a generated dungeon stands (pure data, no nodes).
##
## The Hollowbone Barrow (ValleyWorld._build_embedded_dungeon) is a DungeonGrammar build. Its occupants come from
## the M5 bestiary (data/monsters/*.json via MonsterData): the restless dead hold the hero room (the crypt), a giant
## spider has strung its web hollow in one side room, and a goblin band camps in another with straw bedding and
## torches. Every occupant stands on a cell of the walkability flood (DungeonWalkability.lint with keep_reach), so
## nothing spawns inside rock, under water or where the player cannot reach it.
##
## Determinism: every choice is a counter-based RealmRng draw (STREAM_MON_SPAWN) keyed by the dungeon seed, so the
## same seed always gives the same layout (`layout_hash`). No raw RNG, no player state (MULTIPLAYER_READY.md).

const FACTION_ID := "hollowbone_barrow"
const FACTION_NAME := "the Hollowbone dead and their lodgers"
const FACTION_ENTITY := 0x0B0B
const ENTRANCE_CLEAR_VOX := 48.0      # no one stands within 3 m of the way in
const MIN_SPACING_VOX := 14.0         # nor closer than ~0.9 m to a fellow occupant
const ROOM_MARGIN_VOX := 6            # nor hard against a wall
const MAX_TRIES := 32
const LAIR_CORE_VOX := 24             # a matter lair's keepers stand near its centre (inside the MatterSim arena)

## The roster, in placement order. `where`: hero_room | side_room. `matter`: the MatterSim role of the lair.
const ROSTER: Array[Dictionary] = [
	{species = "skeleton", count = [2, 3], where = "hero_room", matter = ""},
	{species = "giant_spider", count = [1, 2], where = "side_room", matter = "web_hollow"},
	{species = "goblin_tribe", count = [2, 3], where = "side_room", matter = "warren_bedding"},
]


## The barrow's lines in a world whose rules bring more or fewer of them (cloud PR; TownWorld.levels): the halls stay as
## they were laid out, who stands in them follows monsters.undead and monsters.pressure. [] where both are as usual.
static func world_roster(levels: Dictionary) -> Array:
	var wild := int(levels.get("wild", 1))
	var dead := int(levels.get("undead", 2))   # theme-lint: ok (a rule's level, not shown)
	if wild <= 2 and dead == 2:
		return []
	var out: Array = []
	for line: Dictionary in ROSTER:
		var l := line.duplicate(true)
		var add := 0
		if String(l["where"]) == "hero_room":
			add = 2 if dead >= 3 else (-1 if dead <= 1 else 0)
		else:
			add = 1 if wild >= 3 else 0
			if wild >= 4 and String(l["matter"]) == "warren_bedding":
				add = 2
		l["count"] = [maxi(1, int(l["count"][0]) + add), maxi(1, int(l["count"][1]) + add)]
		out.append(l)
	return out


## The lines a site fields, from a DungeonRoster spec's `pack` (data/dungeons/site_kinds.json `packs`). Empty in,
## empty out (the caller then uses ROSTER). Two rules of the barrow's halls are kept whatever the data says:
##   - one line a species (a second line of the same species is dropped: one lair each);
##   - goblins live in a warren. A goblin line that names the hero room, where there are no burrows to come out of
##     and nothing to burn, is moved to a side room as a warren with its own count.
static func fieldable(pack: Array) -> Array:
	var out: Array = []
	var seen := {}
	for line_v: Variant in pack:
		if not (line_v is Dictionary):
			continue
		var line: Dictionary = (line_v as Dictionary).duplicate(true)
		var sid := String(line.get("species", ""))
		if sid == "" or seen.has(sid):
			continue
		seen[sid] = true
		if sid == "goblin_tribe" and String(line.get("where", "")) == "hero_room":
			line["where"] = "side_room"
			line["matter"] = "warren_bedding"
		out.append({species = sid, count = line.get("count", [1, 1]), where = String(line.get("where", "side_room")), matter = String(line.get("matter", ""))})
	return out


## The lines `plan` was laid out for: its own (BarrowHalls.plan_for's `roster`), or the Hollowbone Barrow's.
static func roster_of(plan: Variant) -> Array:
	if plan is DungeonGrammar.Plan and not (plan as DungeonGrammar.Plan).roster.is_empty():
		return (plan as DungeonGrammar.Plan).roster
	return ROSTER


## Plans the occupants of `built` (a DungeonGrammar.build result) on the stand cells in `reach`
## (DungeonWalkability.lint(built, {keep_reach = true}).reach, volume-local). `monster_data` (loaded) supplies
## display names and lair hoards; without it the plan still places bodies but leaves those fields empty.
## `roster`: this place's own lines in ROSTER's shape (the Sunken Vault: skeletons only); empty = ROSTER.
static func plan(built: Dictionary, reach: Dictionary, world_seed: int, monster_data: MonsterData = null, roster: Array = []) -> Dictionary:
	var lines: Array = roster if not roster.is_empty() else roster_of(built.get("plan", null))   # the default keeps the ids every save holds
	var out := {ok = false, occupants = [], lair_rooms = {}, errors = [], layout_hash = ""}
	if built.is_empty() or reach.is_empty():
		(out.errors as Array).append("empty_build_or_reach")
		return out
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var rooms: Dictionary = built.get("rooms", {})
	var ent: Vector3i = (built.get("entrance_pos", Vector3i.ZERO) as Vector3i) - origin

	# Stand cells per room (volume-local), sorted so dictionary order never matters.
	var rids: Array = rooms.keys()
	rids.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
	var cells_by_room: Dictionary = {}
	for rid: Variant in rids:
		cells_by_room[rid] = [] as Array[Vector3i]
	var keys: Array = reach.keys()
	for p_v: Variant in keys:
		var p: Vector3i = p_v
		for rid: Variant in rids:
			var r: Dictionary = rooms[rid]
			var lo: Vector3i = (r.lo as Vector3i) - origin
			var hi: Vector3i = (r.hi as Vector3i) - origin
			var fy := int(r.floor_y) - origin.y
			if p.x < lo.x + ROOM_MARGIN_VOX or p.x > hi.x - ROOM_MARGIN_VOX:
				continue
			if p.z < lo.z + ROOM_MARGIN_VOX or p.z > hi.z - ROOM_MARGIN_VOX:
				continue
			if p.y < fy - 2 or p.y > fy + 4:
				continue
			if not _has_clearance(reach, p):
				continue
			(cells_by_room[rid] as Array[Vector3i]).append(p)
			break
	for rid: Variant in rids:
		(cells_by_room[rid] as Array[Vector3i]).sort_custom(_cell_less)

	var chosen: Dictionary = {}          # BarrowHalls names the lairs it built; a plain plan has none
	var burrows: Array = []
	var bp: Variant = built.get("plan", null)
	if bp is DungeonGrammar.Plan:
		chosen = (bp as DungeonGrammar.Plan).lairs
		burrows = (bp as DungeonGrammar.Plan).burrows

	# Which room each roster line takes.
	var hero_rid: Variant = null
	var side: Array = []
	for rid: Variant in rids:
		var kind := String((rooms[rid] as Dictionary).get("kind", ""))
		if kind == "hero_room":
			hero_rid = rid
		elif kind != "vestibule" and (cells_by_room[rid] as Array).size() >= 24:
			side.append(rid)
	if typeof(hero_rid) == TYPE_NIL or (cells_by_room[hero_rid] as Array).size() < 8:
		# A plan without a usable crypt: the restless dead take the biggest side room instead.
		hero_rid = _biggest(side, cells_by_room)
	var lair_rooms: Dictionary = {}
	var taken: Dictionary = {}
	var side_i := 0
	for li in lines.size():
		var line: Dictionary = lines[li]
		var rid: Variant = null
		if String(line.where) == "hero_room":
			rid = hero_rid
		elif chosen.has(String(line.species)):
			rid = chosen[String(line.species)]
		else:
			var free: Array = side.filter(func(x: Variant) -> bool: return not taken.has(x) and str(x) != str(hero_rid))
			if free.is_empty():
				free = side.duplicate()
			if not free.is_empty():
				var pick := RealmRng.draw_int_range(world_seed, FACTION_ENTITY, RealmRng.STREAM_MON_SPAWN, 100 + li, side_i, 0, free.size() - 1)
				rid = free[pick]
				side_i += 1
		if typeof(rid) == TYPE_NIL:
			(out.errors as Array).append("no_room_for:%s" % String(line.species))
			continue
		taken[rid] = true
		lair_rooms[String(line.species)] = String(rid)

	# Bodies on cells.
	var placed: Array[Vector3i] = []
	var occupants: Array = []
	var next_id := 1
	for li in lines.size():
		var line: Dictionary = lines[li]
		var sid := String(line.species)
		if not lair_rooms.has(sid):
			continue
		var rid_s := String(lair_rooms[sid])
		var cells: Array = cells_by_room.get(StringName(rid_s), cells_by_room.get(rid_s, []))
		if String(line.matter) != "":
			var rr: Dictionary = rooms.get(StringName(rid_s), rooms.get(rid_s, {}))
			var rlo: Vector3i = (rr.lo as Vector3i) - origin
			var rhi: Vector3i = (rr.hi as Vector3i) - origin
			var cx := (rlo.x + rhi.x) / 2
			var cz := (rlo.z + rhi.z) / 2
			var core: Array = cells.filter(func(q: Vector3i) -> bool:
				return absi(q.x - cx) <= LAIR_CORE_VOX and absi(q.z - cz) <= LAIR_CORE_VOX)
			if not core.is_empty():
				cells = core
		if cells.is_empty():
			(out.errors as Array).append("no_cells:%s" % rid_s)
			continue
		var cnt_r: Array = line.count
		var n := RealmRng.draw_int_range(world_seed, FACTION_ENTITY, RealmRng.STREAM_MON_SPAWN, 200 + li, 0, int(cnt_r[0]), int(cnt_r[1]))
		var display := sid.capitalize()
		var hoard := ""
		if is_instance_valid(monster_data) and monster_data.loaded:
			var res := monster_data.resolve_species(sid)
			if bool(res.get("ok", false)):
				display = String(res.get("display_name", display))
				hoard = _hoard_of(res)
		for k in n:
			var cell := Vector3i(-1, -1, -1)
			if sid == "goblin_tribe" and k < burrows.size():
				cell = _nearest_stand(reach, burrows[k].home as Vector3i)     # it comes out of its hole
			for t in (MAX_TRIES if cell.x < 0 else 0):
				var ci := RealmRng.draw_int_range(world_seed, FACTION_ENTITY, RealmRng.STREAM_MON_SPAWN, 1000 + next_id, t, 0, cells.size() - 1)
				var cand: Vector3i = cells[ci]
				if Vector3(cand).distance_to(Vector3(ent)) < ENTRANCE_CLEAR_VOX:
					continue
				var crowded := false
				for q: Vector3i in placed:
					if Vector3(cand).distance_to(Vector3(q)) < MIN_SPACING_VOX:
						crowded = true
						break
				if crowded:
					continue
				cell = cand
				break
			if cell.x < 0:
				(out.errors as Array).append("crowded:%s#%d" % [sid, k])
				continue
			placed.append(cell)
			var yaw := RealmRng.draw_float_range(world_seed, FACTION_ENTITY, RealmRng.STREAM_MON_SPAWN, 3000 + next_id, 0, -PI, PI)
			occupants.append({
				id = "barrow_%s_%d" % [sid, next_id],
				uid = next_id,
				species = sid,
				display_name = display,
				room_id = rid_s,
				matter = String(line.matter),
				hoard = hoard,
				cell = cell,
				yaw = snappedf(yaw, 0.0001),
			})
			next_id += 1

	if bp is DungeonGrammar.Plan and not (bp as DungeonGrammar.Plan).refuge.is_empty():
		_post_a_guard(occupants, (bp as DungeonGrammar.Plan).refuge, cells_by_room, ent)
	out.occupants = occupants
	out.lair_rooms = lair_rooms
	out.layout_hash = layout_hash(occupants)
	out.ok = not occupants.is_empty()
	return out


const GUARD_VOX := [26.0, 70.0]       # how far from the chamber's door he sits: not in it, and in sight of it

## The last of the band camps before the door of the chamber somebody has shut himself in (BarrowHalls.dig_refuge: new journeys
## only). One of those there are, never one more; where nobody lives between that door and the way out, nobody would keep him in.
static func _post_a_guard(occupants: Array, refuge: Dictionary, cells_by_room: Dictionary, ent: Vector3i) -> void:
	var back: Array = refuge.back
	if occupants.any(func(o: Dictionary) -> bool: return back.has(String(o.room_id))):
		return
	var band := occupants.filter(func(o: Dictionary) -> bool: return String(o.matter) == "warren_bedding")
	if band.size() < 2:
		return
	var host := String(refuge.host)
	var door: Vector3i = refuge.face
	var best := Vector3i(-1, -1, -1)
	var bd := INF
	for q: Vector3i in cells_by_room.get(StringName(host), cells_by_room.get(host, [])):
		var d := Vector2(q.x - door.x, q.z - door.z).length()
		var near_ent := maxf(0.0, 96.0 - Vector3(q).distance_to(Vector3(ent)))      # (nobody is to be met at the foot of the stair if there is room)
		if d >= float(GUARD_VOX[0]) and d <= float(GUARD_VOX[1]) and Vector3(q).distance_to(Vector3(ent)) >= ENTRANCE_CLEAR_VOX and d + near_ent * 4.0 < bd:
			bd = d + near_ent * 4.0
			best = q
	if best.x < 0:
		return
	var him: Dictionary = band.back()
	him.cell = best
	him.room_id = host
	him.yaw = snappedf(atan2(float(door.x - best.x), float(door.z - best.z)), 0.0001)


## SHA of the occupant layout (species, room and cell of each, in order): the determinism gate compares these.
static func layout_hash(occupants: Array) -> String:
	var rows: Array[String] = []
	for o: Dictionary in occupants:
		var c: Vector3i = o.cell
		rows.append("%s|%s|%s|%d,%d,%d|%.4f" % [String(o.id), String(o.species), String(o.room_id), c.x, c.y, c.z, float(o.yaw)])
	return RealmRng.hash_variant(rows)


## True when `cell` (volume-local) is a stand cell of the flood, within 2 voxels of height.
static func is_reachable(reach: Dictionary, cell: Vector3i) -> bool:
	for dy in range(-2, 3):
		if reach.has(cell + Vector3i(0, dy, 0)):
			return true
	return false


## Distinct species in a plan's occupants.
static func species_of(occupants: Array) -> PackedStringArray:
	var seen: PackedStringArray = []
	for o: Dictionary in occupants:
		if not seen.has(String(o.species)):
			seen.append(String(o.species))
	return seen


static func _hoard_of(resolved: Dictionary) -> String:
	var lairs: Dictionary = resolved.get("lairs", {})
	var ids: Array = resolved.get("lair_ids", [])
	for lid: Variant in ids:
		var l: Dictionary = lairs.get(String(lid), {})
		var h := String(l.get("hoard", ""))
		if h != "" and h != "none":
			return h
	return "victims_pile"


static func _has_clearance(reach: Dictionary, p: Vector3i) -> bool:
	for d: Vector3i in [Vector3i(3, 0, 0), Vector3i(-3, 0, 0), Vector3i(0, 0, 3), Vector3i(0, 0, -3)]:
		if not is_reachable(reach, p + d):
			return false
	return true


## The stand cell with clearance nearest `c` within 10 voxels, or (-1, -1, -1).
static func _nearest_stand(reach: Dictionary, c: Vector3i) -> Vector3i:
	var best := Vector3i(-1, -1, -1)
	var bd := INF
	for dz in range(-10, 11):
		for dx in range(-10, 11):
			for dy in range(-2, 3):
				var p := c + Vector3i(dx, dy, dz)
				var d := Vector3(dx, dy * 2, dz).length()
				if d < bd and reach.has(p) and _has_clearance(reach, p):
					bd = d
					best = p
	return best


static func _biggest(rids: Array, cells_by_room: Dictionary) -> Variant:
	var best: Variant = null
	var best_n := -1
	for rid: Variant in rids:
		var n := (cells_by_room[rid] as Array).size()
		if n > best_n:
			best_n = n
			best = rid
	return best


static func _cell_less(a: Vector3i, b: Vector3i) -> bool:
	if a.y != b.y:
		return a.y < b.y
	if a.z != b.z:
		return a.z < b.z
	return a.x < b.x
