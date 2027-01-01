extends RefCounted
## The rooms behind a trade's door in the walked town (towns/homes.json rows with a `trade`): CottageInterior hands its
## floor over to this instead of furnishing a household, so the hearth, the stair, the keep-clear zones and the walk
## check are the house's own. Most trades stand at a STATION: a table or counter toward the room, 11 voxels where the
## keeper stands, the trade's tall piece on the wall behind. The keeper's spot is a use point of its own (kind "keeper",
## with the way they face), reached round the counter's end and never within 0.9 m of the way in from the door.
## Every piece goes through CottageInterior's own placement, so nothing overlaps and everything is walked to.
## Runs on the craft workers.

const GAP_FROM := 7            # the counter is this deep
const GAP := 11
const BACK := 6                # and the piece behind the keeper this
const DEEP := 24
const KEEPER_OFF := 15.0       # voxels from the way in (0.9 m)
const METAL := &"iron"         # theme-lint: ok (a palette group's key)
const BRASS := &"brass"        # theme-lint: ok (a palette group's key)
const GILT := &"gold"          # theme-lint: ok (a palette group's key)

var ci: CottageInterior
## Where the station stands: {f, o, a, d, w}; {} when no wall took one.
var station := {}
var _rooms: Array[StringName] = []


func _init(interior: CottageInterior) -> void:
	ci = interior


func furnish_trade(trade: StringName, two: bool) -> void:
	var fine := int(ci.plan.interior.get("fine", 0)) > 0
	_rooms.assign([&"main", &"wing", &"lean"])
	match trade:
		&"general_shop":
			_station(26, 28, _counter, &"counter", _goods, &"goods")
			_wall(16, 5, 27, _goods_shelf, &"goods", ci._any())
			_wall(11, 11, 12, ci._barrel, &"barrel", ci._near_door())
			_wall(12, 8, 9, ci._sacks, &"sacks", ci._any())
			_wall(8, 8, 8, ci._baskets, &"basket", ci._near_door())
			_wall(10, 10, 10, ci._crate, &"crate", ci._any())
		&"bakery":          # theme-lint: ok (a trade id of town_life.json)
			if fine:                                     # who comes in sees bread: the rack behind the counter, across from the door; the oven is the house's one fire
				_across(24, 6, 27, _bread_wall, &"bread")      # theme-lint: ok (a kind of look)
				_station(24, 28, _loaves_counter, &"counter", _proving, &"")
				_wall(18, 7, 10, ci._trough, &"trough", ci._near_hearth(false))
				_wall(12, 8, 9, ci._sacks, &"flour", ci._near_hearth(false))
				_under_the_stair()
			else:
				_station(24, 28, _loaves_counter, &"counter", _oven, &"oven")
				_wall(16, 5, 27, _bread_rack, &"bread", ci._any())     # theme-lint: ok (a kind of look)
				_wall(18, 7, 10, ci._trough, &"trough", ci._any())
				_wall(12, 8, 9, ci._sacks, &"flour", ci._any())
			_wall(11, 11, 12, ci._barrel, &"barrel", ci._near_hearth(false))
		&"temple":
			_station(20, 28, _altar, &"altar", _shrine_back, &"shrine")
			_pews()
			_wall(14, 6, 28, ci._bookcase, &"books", ci._near_door())        # theme-lint: ok (a use point's kind)
		&"guard_tower":
			_station(24, 29, _map_table, &"map_table", _rack_back, &"weapon_rack")
			_wall(16, 12, 28, _cell, &"cell", ci._far_from_door(&"g"))
			var beds: Array = [[&"u", &"up"]] if two else []
			beds.append_array([[&"g", &"wing"], [&"g", &"main"]])
			for n in 2:
				if not ci._sleep_piece(&"bed_bunk", beds, true, n * 2):
					ci._sleep_piece(&"bed", beds, true, n * 2)
			_wall(13, 8, 34, ci._harness_stand, &"harness_stand", ci._any())
		&"stable":
			_wall(30, 18, 19, _stalls, &"stalls", ci._far_from_door(&"g"))
			_wall(14, 12, 13, _hay, &"hay", ci._any())
			_wall(18, 9, 19, _saddle_rack, &"saddle", ci._any())     # theme-lint: ok (a kind of look)
			_wall(14, 3, 30, ci._tools, &"tools", ci._any())
			_wall(18, 7, 10, ci._trough, &"trough", ci._any())
			_wall(11, 11, 12, ci._barrel, &"barrel", ci._near_door())
	if station.is_empty():
		_keeper_by_a_piece()
	if two:
		if fine and trade == &"bakery":          # theme-lint: ok (a trade id of town_life.json)
			ci._sleep_piece(&"bed", [[&"u", &"up"]], true, 0)            # the apprentice's: he sleeps over the oven, by his flour
			ci._wall(&"u", &"up", 16, 5, 27, _larder, &"larder", ci._any())
			ci._wall(&"u", &"up", 14, 9, 12, _receipts, &"receipts", ci._any())
		ci._wall(&"u", &"up", 14, 10, 11, ci._chest, &"chest", ci._any())
		match trade:
			&"general_shop":
				ci._wall(&"u", &"up", 10, 10, 10, ci._crate, &"crate", ci._any())
				ci._wall(&"u", &"up", 16, 5, 27, _goods_shelf, &"goods", ci._any())
				ci._wall(&"u", &"up", 11, 11, 12, ci._barrel, &"barrel", ci._any())
			&"bakery":          # theme-lint: ok (a trade id of town_life.json)
				ci._wall(&"u", &"up", 12, 8, 9, ci._sacks, &"flour", ci._any())
				ci._wall(&"u", &"up", 12, 8, 9, ci._sacks, &"flour", ci._any())
				if fine:
					ci._wall(&"u", &"up", 12, 8, 9, ci._sacks, &"flour", ci._any())
					ci._free_small(&"u", &"up", 8, 7, 3, _cat_bowl, &"cat", true)
			&"stable":
				ci._wall(&"u", &"up", 14, 12, 13, _hay, &"hay", ci._any())
				ci._wall(&"u", &"up", 14, 12, 13, _hay, &"hay", ci._any())
	_wall(14, 3, 25, ci._pegs, &"pegs", ci._near_door())
	if trade != &"stable" and not (fine and trade == &"bakery"):          # theme-lint: ok (a trade id; flour and a rug do not go together)
		ci._rug(&"g", &"main")
	if not (fine and trade == &"bakery"):          # theme-lint: ok (its lamp stands on the counter)
		ci._lights(two)


## A wall piece in the first ground-floor room that takes it.
func _wall(w: int, dep: int, h: int, draw: Callable, kind: StringName, score: Callable) -> bool:
	for r: StringName in _rooms:
		if ci._wall(&"g", r, w, dep, h, draw, kind, score):
			return true
	return false


## How far `p` stands from the way in: the front door's strip, as wide as the door, `door_clear` deep.
func strip_gap(p: Vector2i) -> float:
	for dr: Dictionary in ci.c.anchors.get(&"doors", []):
		if String(dr["kind"]) == "front":
			var at: Vector3i = dr["at"]
			var n: Vector3i = dr["n"]
			return preload("res://world/grammar/builder_looks.gd").strip_gap(p, Vector2i(at.x, at.z), Vector2i(n.x, n.z), int(dr["w"]) / 2 + 2)
	return INF


## The station: tried along every wall of the ground floor's rooms, narrower where the full width does not go; kept only
## where the keeper walks in behind the counter and everything placed so far is still reached.
func _station(w0: int, back_h: int, front: Callable, front_kind: StringName, back: Callable, back_kind: StringName) -> void:
	for w: int in [w0, w0 - 3, w0 - 6]:
		for room: StringName in _rooms:
			if ci.fl.g.rooms.has(room) and _station_in(room, w, back_h, front, front_kind, back, back_kind):
				return
	ci.notes.append("station: no place")
	_wall(w0, GAP_FROM, 13, front.bind(w0), front_kind, ci._any())
	_wall(w0, BACK, back_h, back.bind(w0), back_kind, ci._any())


func _station_in(room: StringName, w: int, back_h: int, front: Callable, front_kind: StringName, back: Callable, back_kind: StringName) -> bool:
	var F: Dictionary = ci.fl.g
	var r: Rect2i = F.rooms[room]
	var y: int = F.y
	var occ: PackedByteArray = F.occ
	var walk: PackedByteArray = F.walk
	var clear: PackedInt32Array = F.clear
	var cands: Array = []
	for d: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var a := Vector2i(-d.y, d.x)
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var p0 := Vector2i(x, z)
				if r.has_point(p0 + d) or not r.has_point(p0 + a * (w - 1)) or not r.has_point(p0 - d * (DEEP - 1)) or not r.has_point(p0 + a * (w - 1) - d * (DEEP - 1)):
					continue
				var o := p0 - d * (DEEP - 1)
				var keeper := o + a * (w / 2) + d * (GAP_FROM + GAP / 2)
				if strip_gap(keeper) < KEEPER_OFF or not _wall_behind(p0, a, d, w, y, back_h):
					continue
				var cells: Array = []
				var fits := true
				for i in w:
					for j in DEEP:
						var q := o + a * i + d * j
						var k := ci._i(q)
						if occ[k] != 0 or walk[k] == 0:
							fits = false
							break
						if j < GAP_FROM or j >= GAP_FROM + GAP:
							cells.append(q)
							if j >= GAP_FROM + GAP and clear[k] < back_h + 1:
								fits = false
								break
					if not fits:
						break
				if fits:
					cands.append([ci.rng.randf() * 6.0 - float(strip_gap(keeper)) * 0.1, o, a, d, cells, keeper])
	cands.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	for cd: Array in cands.slice(0, 60):
		var o: Vector2i = cd[1]
		var a: Vector2i = cd[2]
		var d: Vector2i = cd[3]
		var cells: Array = cd[4]
		var keeper: Vector2i = cd[5]
		var use := o + a * (w / 2) - d * 6
		if not ci._ok(&"g", cells, [[use], [keeper]]) or not _keeper_gets_in(cells, keeper):
			continue
		var bb := Rect2i(o, Vector2i.ONE).expand(o + a * (w - 1)).expand(o + d * (DEEP - 1)).expand(o + a * (w - 1) + d * (DEEP - 1)).grow(3)
		var before := ci._walk_copy(&"g", bb)
		var o3 := Vector3i(o.x, y, o.y)
		var a3 := Vector3i(a.x, 0, a.y)
		var d3 := Vector3i(d.x, 0, d.y)
		front.call(o3, a3, d3, w)
		back.call(o3 + d3 * (GAP_FROM + GAP), a3, d3, w)
		ci.note_fine(String(front.get_method()), o3, a3, d3, w, GAP_FROM, 18)
		ci.note_fine(String(back.get_method()), o3 + d3 * (GAP_FROM + GAP), a3, d3, w, BACK, back_h)
		for q: Vector2i in cells:
			ci._mark(&"g", q, 1, false)
		for i in w:                                    # nothing is put down where the keeper stands
			for j in range(GAP_FROM, GAP_FROM + GAP):
				ci._mark(&"g", o + a * i + d * j, 2, true)
		ci._target(&"g", [use], front_kind)
		ci._target(&"g", [keeper - a * (w / 4)], back_kind)
		ci.keeper(keeper, -d)
		ci._rescan(&"g", bb)
		ci._overhang(&"g", bb, before, cells, front_kind)
		station = {"o": o, "a": a, "d": d, "w": w}
		ci._table_top = o3 + a3 * (w / 2) + d3 * 3 + Vector3i(0, 12, 0)
		ci.notes.append("station %s in %s at %s (%d wide)" % [front_kind, room, str(o), w])
		return true
	return false


## What tells the trade, set before the eyes of whoever comes in: against the wall, or the stair's boarded side, across from the front door.
func _across(w0: int, dep: int, h: int, draw: Callable, kind: StringName) -> bool:
	var doors: Array = ci.c.anchors.get(&"doors", [])
	if doors.is_empty() or String(doors[0].kind) != "front":
		return _wall(w0, dep, h, draw.bind(w0), kind, ci._any())
	var door := Vector2i((doors[0].at as Vector3i).x, (doors[0].at as Vector3i).z)
	var d := -Vector2i((doors[0].n as Vector3i).x, (doors[0].n as Vector3i).z)
	var a := Vector2i(-d.y, d.x)
	var F: Dictionary = ci.fl.g
	var r: Rect2i = F.rooms.main
	var y: int = F.y
	for w: int in [w0, w0 - 4, w0 - 8]:
		var cands: Array = []
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				var p0 := Vector2i(x, z)
				if not _by_the_stair(p0, a, d, w) and (r.has_point(p0 + d) or not _wall_behind(p0, a, d, w, y, h)):
					continue
				var cells: Array = []
				var fits := true
				for i in w:
					for j in dep:
						var q := p0 + a * i - d * j
						fits = fits and r.has_point(q) and int(F.occ[ci._i(q)]) == 0 and int(F.clear[ci._i(q)]) >= h + 1
						cells.append(q)
				if fits:
					var mid := p0 + a * (w / 2)
					cands.append([absi((mid - door).x * a.x + (mid - door).y * a.y) - (16 if _by_the_stair(p0, a, d, w) else 0), p0 - d * (dep - 1), cells])
		cands.sort_custom(func(p: Array, q: Array) -> bool: return int(p[0]) < int(q[0]))
		for cd: Array in cands.slice(0, 30):
			var o: Vector2i = cd[1]
			var use := o + a * (w / 2) - d * 6
			if not ci._ok(&"g", cd[2], [[use]]):
				continue
			var bb := Rect2i(o, Vector2i.ONE).expand(o + a * (w - 1)).expand(o + d * (dep - 1)).expand(o + a * (w - 1) + d * (dep - 1)).grow(3)
			var before := ci._walk_copy(&"g", bb)
			var o3 := Vector3i(o.x, y, o.y)
			draw.call(o3, Vector3i(a.x, 0, a.y), Vector3i(d.x, 0, d.y), w)
			ci.note_fine(String(draw.get_method()), o3, Vector3i(a.x, 0, a.y), Vector3i(d.x, 0, d.y), w, dep, h)
			for q2: Vector2i in cd[2]:
				ci._mark(&"g", q2, 1, false)
			ci._target(&"g", [use], kind)
			ci._rescan(&"g", bb)
			ci._overhang(&"g", bb, before, cd[2], kind)
			return true
	ci.notes.append("across: no place")
	return _wall(w0, dep, h, draw.bind(w0), kind, ci._any())


## What a house keeps under the high end of its stair, where one sees it: sacks with their backs to the wall, and the wood for the oven.
func _under_the_stair() -> void:
	var high: Array[Vector2i] = []
	for tr: Vector3i in ci.stair.get("path", []):
		if tr.y - int(ci.fl.g.y) >= ci.UNDER - 4:
			high.append(Vector2i(tr.x, tr.z))
	if high.size() < 4:
		return
	var along := (high[-1] - high[-2]).sign()                        # the last flight's way
	while high.size() > 1 and (high[1] - high[0]).sign() != along:
		high.remove_at(0)
	var mid := (ci.fl.g.rooms.main as Rect2i).get_center()
	var d := Vector2i(signi(high[0].x - mid.x), 0) if along.x == 0 else Vector2i(0, signi(high[0].y - mid.y))
	var a := Vector2i(-d.y, d.x)
	var a_from := high[0] if a == along else high[-1]
	var run := absi((high[-1] - high[0]).x + (high[-1] - high[0]).y)
	var back := int(ci.stair.width) / 2 - 2
	for k in mini(2, (run + 8) / 12):
		var o := a_from + a * (k * 13) + d * (back - 7)
		var o3 := Vector3i(o.x, int(ci.fl.g.y), o.y)
		var a3 := Vector3i(a.x, 0, a.y)
		var d3 := Vector3i(d.x, 0, d.y)
		if k == 0:
			ci._sacks(o3, a3, d3)
		else:
			_vb(o3, a3, d3, Vector3i.ZERO, Vector3i(7, 7, 7), &"oak", 1)
		ci.note_fine("_sacks" if k == 0 else "_logs", o3, a3, d3, 12 if k == 0 else 8, 8, 9)


## The boarded side of the stair, `w` along: as good as a wall to stand a rack against.
func _by_the_stair(p0: Vector2i, a: Vector2i, d: Vector2i, w: int) -> bool:
	var side: Array = ci._fine_stair.get("side", [])
	for i: int in [0, w / 2, w - 1]:
		var q := p0 + a * i + d
		if not side.any(func(c: Array) -> bool: return int(c[0]) == q.x and int(c[1]) == q.y and int(c[2]) - int(ci.fl.g.y) < ci.UNDER + 8):
			return false
	return true


## A whole wall behind the station's tall piece, no window in it.
func _wall_behind(p0: Vector2i, a: Vector2i, d: Vector2i, w: int, y: int, h: int) -> bool:
	for i in w:
		var b := p0 + a * i + d
		if not ci._s(b.x, y + 6, b.y) or not ci._s(b.x, y + 20, b.y):
			return false
		for k in range(1, h + 2):
			if ci._glass[ci.vol.get_voxel(b.x, y + k, b.y)] == 1:
				return false
	return true


func _keeper_gets_in(cells: Array, keeper: Vector2i) -> bool:
	var walk: PackedByteArray = (ci.fl.g.walk as PackedByteArray).duplicate()
	for p: Vector2i in cells:
		walk[ci._i(p)] = 0
	return ci._served(ci._reach(&"g", walk), keeper, 2)


## Without a station: the keeper stands with their back to the first of the trade's pieces that is far enough from the way in.
func _keeper_by_a_piece() -> void:
	var seen := ci._reach(&"g", ci.fl.g.walk)
	for u: Array in ci.placed:
		var at: Vector2i = u[1]
		if strip_gap(at) >= KEEPER_OFF and ci._in(at) and ci._served(seen, at, 2):
			ci.keeper(at, -(u[2] as Vector2i))
			return


## Benches before the altar, one behind the other, as many of three as the floor takes.
func _pews() -> void:
	if station.is_empty():
		return
	var o: Vector2i = station["o"]
	var a: Vector2i = station["a"]
	var d: Vector2i = station["d"]
	var w: int = station["w"]
	var F: Dictionary = ci.fl.g
	var wide := w - 2
	for n in 3:
		var at := o + a - d * (16 + n * 15)
		var cells: Array = []
		for i in wide:
			for j in 5:
				var q := at + a * i + d * j
				if ci._in(q) and (F.occ as PackedByteArray)[ci._i(q)] == 0 and (F.walk as PackedByteArray)[ci._i(q)] == 1:
					cells.append(q)
		var use := at + a * (wide / 2) + d * 10
		if cells.size() < wide * 5 or not ci._ok(&"g", cells, [[use]]):
			continue
		var bb := Rect2i(at, Vector2i.ONE).expand(at + a * (wide - 1) + d * 4).grow(3)
		var before := ci._walk_copy(&"g", bb)
		_pew(Vector3i(at.x, F.y, at.y), Vector3i(a.x, 0, a.y), Vector3i(d.x, 0, d.y), wide)
		for q: Vector2i in cells:
			ci._mark(&"g", q, 1, false)
		ci._target(&"g", [use], &"bench")
		ci._rescan(&"g", bb)
		ci._overhang(&"g", bb, before, cells, &"bench")
		ci.notes.append("bench g at %s" % str(at))


# ---------- pieces: o front-left-bottom, a along, d toward the wall, k up; the station's take their width ----------

func _v(o: Vector3i, a: Vector3i, d: Vector3i, i: int, j: int, k: int, g: StringName, shade: int) -> void:
	ci._v(o, a, d, i, j, k, g, shade)


func _vb(o: Vector3i, a: Vector3i, d: Vector3i, lo: Vector3i, hi: Vector3i, g: StringName, shade: int) -> void:
	ci._vb(o, a, d, lo, hi, g, shade)


## The boarded counter itself, its top at 12.
func _boards(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	_vb(o, a, d, Vector3i(1, 1, 0), Vector3i(w - 2, 5, 10), &"dplank", 1)
	for i in range(1, w - 1, 6):
		_vb(o, a, d, Vector3i(i, 1, 0), Vector3i(i, 1, 10), &"dtimber", 1)
	_vb(o, a, d, Vector3i(1, 1, 5), Vector3i(w - 2, 1, 5), &"dtimber", 2)
	_vb(o, a, d, Vector3i(0, 0, 11), Vector3i(w - 1, 6, 11), &"dplank", 2)


## The shop's counter: a balance, a coil of rope, a folded blanket, a jar, the day's book.
func _counter(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	_boards(o, a, d, w)
	_vb(o, a, d, Vector3i(4, 3, 12), Vector3i(4, 3, 17), BRASS, 1)
	_vb(o, a, d, Vector3i(3, 2, 12), Vector3i(5, 4, 12), BRASS, 1)
	_vb(o, a, d, Vector3i(1, 3, 18), Vector3i(7, 3, 18), BRASS, 0)
	for i: int in [1, 7]:
		_vb(o, a, d, Vector3i(i, 3, 15), Vector3i(i, 3, 17), &"rope", 0)
		_vb(o, a, d, Vector3i(maxi(i - 1, 0), 2, 14), Vector3i(i + 1, 4, 14), BRASS, 0)
	for k in 3:                                                              # the coil
		for i in range(0, 5):
			for j in range(0, 5):
				var e := (i == 0 or i == 4) != (j == 0 or j == 4)
				if e:
					_v(o, a, d, 10 + i, 1 + j, 12 + k, &"rope", k % 2)
	_vb(o, a, d, Vector3i(w - 9, 1, 12), Vector3i(w - 6, 5, 14), &"rug", 1)
	_vb(o, a, d, Vector3i(w - 9, 1, 13), Vector3i(w - 6, 5, 13), &"rug", 2)
	_vb(o, a, d, Vector3i(w - 4, 2, 12), Vector3i(w - 2, 4, 15), &"clay", 0)
	_vb(o, a, d, Vector3i(w - 4, 2, 16), Vector3i(w - 2, 4, 16), &"linen", 0)


## Three boards of goods the length of the counter: jars, cloth, boxes, bottles, a lantern.
func _goods(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	for i: int in [0, w - 1]:
		_vb(o, a, d, Vector3i(i, 1, 0), Vector3i(i, 5, 27), &"dtimber", 1)
	_vb(o, a, d, Vector3i(0, 5, 0), Vector3i(w - 1, 5, 27), &"dplank", 0)
	for k: int in [1, 10, 19, 27]:
		_vb(o, a, d, Vector3i(0, 1, k), Vector3i(w - 1, 5, k), &"dplank", 1)
	for row in 3:
		var k: int = [2, 11, 20][row]
		var i := 2
		var n := row * 2
		while i + 4 < w:
			match n % 5:
				0:                                                        # a jar with its cap
					_vb(o, a, d, Vector3i(i, 2, k), Vector3i(i + 2, 4, k + 3), &"clay", n % 2)
					_vb(o, a, d, Vector3i(i, 2, k + 4), Vector3i(i + 2, 4, k + 4), &"linen", 0)
				1:                                                        # folded cloth, three colours
					for s in 3:
						_vb(o, a, d, Vector3i(i, 2, k + s * 2), Vector3i(i + 3, 4, k + s * 2 + 1), &"rug", s)
				2:                                                        # a box
					_vb(o, a, d, Vector3i(i, 2, k), Vector3i(i + 3, 4, k + 3), &"dplank", 3)
					_v(o, a, d, i + 1, 2, k + 2, METAL, 0)
				3:                                                        # two bottles
					for b: int in [0, 2]:
						_vb(o, a, d, Vector3i(i + b, 3, k), Vector3i(i + b, 3, k + 4), &"tunic", b / 2)
						_v(o, a, d, i + b, 3, k + 5, &"dtimber", 0)
				4:                                                        # a cheese, a loaf on it
					_vb(o, a, d, Vector3i(i, 2, k), Vector3i(i + 3, 4, k + 2), &"straw", 0)
					_vb(o, a, d, Vector3i(i + 1, 2, k + 3), Vector3i(i + 2, 4, k + 4), &"dplank", 3)
			i += 5
			n += 1


func _goods_shelf(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	_goods(o - d, a, d, 16)


## The baker's counter: loaves in a row, a basket of rolls, a peel laid across the end.
func _loaves_counter(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	_boards(o, a, d, w)
	_vb(o, a, d, Vector3i(1, 1, 12), Vector3i(w - 9, 5, 12), &"linen", 0)
	for i in range(2, w - 11, 5):
		_loaf(o, a, d, i, 2, 13)
	for i in range(w - 7, w - 1):
		for j in range(1, 6):
			var e := i == w - 7 or i == w - 2 or j == 1 or j == 5
			_vb(o, a, d, Vector3i(i, j, 12), Vector3i(i, j, 14 if e else 13), &"rope" if e else &"straw", (i + j) % 2)
	_vb(o, a, d, Vector3i(w - 5, 3, 14), Vector3i(w - 4, 3, 14), &"straw", 1)


func _loaf(o: Vector3i, a: Vector3i, d: Vector3i, i: int, j: int, k: int) -> void:
	_vb(o, a, d, Vector3i(i, j, k), Vector3i(i + 3, j + 2, k + 1), &"straw", 2)
	_vb(o, a, d, Vector3i(i + 1, j, k + 2), Vector3i(i + 2, j + 2, k + 2), &"straw", 3)
	_v(o, a, d, i + 1, j + 1, k + 2, &"linen", 0)


## The bread oven: a brick front with an arched mouth, embers deep in it, an iron door swung aside, a wood hole below.
func _oven(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	var mid := w / 2
	for k in 28:
		var half := mid if k < 17 else maxi(4, mid - (k - 16))
		for i in range(maxi(mid - half, 0), mini(mid + half, w)):
			for j in range(0, 6):
				var arch := k >= 8 and k <= 15 and absi(i - mid) <= (5 if k < 13 else 5 - (k - 12))
				var hole := k < 5 and absi(i - mid) <= 4
				if (arch or hole) and j < 5:
					continue
				var course := (k % 3 == 2) or (i + (k / 3) % 2 * 3) % 6 == 0
				_v(o, a, d, i, j, k, &"mortar" if course and not (k == 16) else &"brick", 0 if course and k != 16 else (i / 6 + k / 3) % 3)
	_vb(o, a, d, Vector3i(mid - 4, 2, 8), Vector3i(mid + 4, 4, 8), &"ember", 1)
	for i in range(mid - 3, mid + 4, 2):
		_v(o, a, d, i, 3, 9, &"ember", 0)
	_vb(o, a, d, Vector3i(mid - 7, 0, 7), Vector3i(mid + 6, 0, 7), &"stone", 1)
	for i in range(mid - 4, mid + 5, 2):                                     # split wood in the hole
		_vb(o, a, d, Vector3i(i, 1, 0), Vector3i(i, 4, 1 + i % 2), &"dtimber", 2)
	_vb(o, a, d, Vector3i(mid + 7, 0, 8), Vector3i(mid + 8, 0, 15), METAL, 0)


## A rack of bread (16 x 5 x 27): four slatted boards, loaves on them, the lowest half sold out.
func _bread_rack(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i: int in [0, 15]:
		for j: int in [0, 4]:
			_vb(o, a, d, Vector3i(i, j, 0), Vector3i(i, j, 26), &"dtimber", 1)
	for row in 4:
		var k: int = [3, 10, 17, 24][row]
		for j in range(0, 5):
			_vb(o, a, d, Vector3i(0, j, k), Vector3i(15, j, k), &"dplank", 1 + j % 2)
		if row < 3:
			for n in 3:
				if row > 0 or n == 0:
					_loaf(o, a, d, 1 + n * 5, 1, k + 1)


## The shelves behind the counter (w x 6 x 27): the dough of the next batch, rising in its baskets.
func _proving(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	for i: int in [0, w - 1]:
		_vb(o, a, d, Vector3i(i, 1, 0), Vector3i(i, 5, 26), &"dtimber", 1)
	for k: int in [2, 9, 16, 23]:
		_vb(o, a, d, Vector3i(1, 1, k), Vector3i(w - 2, 5, k), &"dplank", 1)
		if k < 23:
			for n in range(2, w - 5, 5):
				_vb(o, a, d, Vector3i(n, 2, k + 1), Vector3i(n + 3, 5, k + 2), &"straw", 1)


## The long rack (w x 6 x 27): the morning's bread.
func _bread_wall(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	for i: int in [0, w - 1]:
		for j: int in [1, 5]:
			_vb(o, a, d, Vector3i(i, j, 0), Vector3i(i, j, 26), &"dtimber", 1)
	for k: int in [3, 10, 17, 24]:
		for j2 in range(1, 6):
			_vb(o, a, d, Vector3i(0, j2, k), Vector3i(w - 1, j2, k), &"dplank", 1 + j2 % 2)
		if k < 24:
			for n in range(1, w - 4, 5):
				_loaf(o, a, d, n, 2, k + 1)


## A small table: the book of receipts, a candle (14 x 9 x 12).
func _receipts(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i: int in [1, 12]:
		for j: int in [1, 7]:
			_vb(o, a, d, Vector3i(i, j, 0), Vector3i(i, j, 10), &"dtimber", 1)
	_vb(o, a, d, Vector3i(0, 0, 11), Vector3i(13, 8, 11), &"dplank", 1)
	_vb(o, a, d, Vector3i(1, 1, 7), Vector3i(12, 7, 10), &"dplank", 1)            # its drawer
	_vb(o, a, d, Vector3i(4, 3, 12), Vector3i(8, 5, 12), &"canvas", 0)


## A shelf of crocks and moulds (16 x 5 x 27).
func _larder(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i: int in [0, 15]:
		_vb(o, a, d, Vector3i(i, 0, 0), Vector3i(i, 4, 26), &"dtimber", 1)
	for k: int in [1, 9, 17, 26]:
		_vb(o, a, d, Vector3i(1, 0, k), Vector3i(14, 4, k), &"dplank", 1)
	for i2 in range(2, 13, 4):
		_vb(o, a, d, Vector3i(i2, 1, 10), Vector3i(i2 + 2, 3, 13), &"clay", 1)


## An empty sack on the floor, the cat's, and its bowl.
func _cat_bowl(o: Vector3i, w: int, dep: int) -> void:
	for i in range(1, w):
		for j in range(2, dep):
			for h in 2:
				ci.host.put(o.x + i, o.y + h, o.z + j, &"rope", 1)


## The chapel's altar: a stone table under a white cloth with a gold hem, two candles, a book, a bowl.
func _altar(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	_vb(o, a, d, Vector3i(2, 1, 0), Vector3i(w - 3, 5, 10), &"ashlar", 1)
	_vb(o, a, d, Vector3i(1, 1, 0), Vector3i(w - 2, 5, 0), &"ashlar", 0)
	_vb(o, a, d, Vector3i(0, 0, 11), Vector3i(w - 1, 6, 11), &"ashlar", 3)
	_vb(o, a, d, Vector3i(4, 0, 5), Vector3i(w - 5, 0, 10), &"linen", 0)
	_vb(o, a, d, Vector3i(4, 0, 4), Vector3i(w - 5, 0, 4), GILT, 0)
	_vb(o, a, d, Vector3i(4, 0, 12), Vector3i(w - 5, 6, 12), &"linen", 0)
	_vb(o, a, d, Vector3i(w / 2 - 3, 2, 13), Vector3i(w / 2 + 2, 5, 13), &"linen", 1)
	_vb(o, a, d, Vector3i(w / 2, 2, 13), Vector3i(w / 2, 5, 13), &"dark", 0)
	for i: int in [1, w - 2]:
		ci.kit.candle(o + a * i + d * 3 + Vector3i(0, 12, 0), 5)
	_vb(o, a, d, Vector3i(w - 7, 2, 13), Vector3i(w - 5, 4, 13), BRASS, 1)


func _shrine_back(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	ci._wall_shrine(o + a * ((w - 13) / 2), a, d)


## A bench with a low back, turned to the altar (five deep, the seat on the altar's side).
func _pew(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	_vb(o, a, d, Vector3i(0, 1, 6), Vector3i(w - 1, 4, 6), &"dplank", 2)
	_vb(o, a, d, Vector3i(0, 0, 11), Vector3i(w - 1, 0, 13), &"dplank", 1)
	for i: int in [0, w - 1]:
		_vb(o, a, d, Vector3i(i, 0, 0), Vector3i(i, 0, 12), &"dtimber", 1)
		_vb(o, a, d, Vector3i(i, 4, 0), Vector3i(i, 4, 5), &"dtimber", 1)
		_vb(o, a, d, Vector3i(i, 1, 5), Vector3i(i, 3, 5), &"dtimber", 1)


## The watch's table: the valley on a sheet, held down by a dagger and a mug, a lantern beside it.
func _map_table(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	_vb(o, a, d, Vector3i(0, 0, 11), Vector3i(w - 1, 6, 11), &"dplank", 1)
	for i: int in [1, w - 2]:
		for j: int in [1, 5]:
			_vb(o, a, d, Vector3i(i, j, 0), Vector3i(i, j, 10), &"dtimber", 1)
		_vb(o, a, d, Vector3i(i, 1, 3), Vector3i(i, 5, 3), &"dtimber", 2)
	_vb(o, a, d, Vector3i(1, 3, 3), Vector3i(w - 2, 3, 3), &"dtimber", 2)
	for i in range(3, w - 7):
		for j in range(0, 7):
			var river := absi(j - 3 - int(roundf(sin(float(i) * 0.6) * 1.6))) == 0
			_v(o, a, d, i, j, 12, &"tunic" if river else &"canvas", 0 if river else (1 if j == 0 or j == 6 else 0))
	for m: Vector2i in [Vector2i(6, 5), Vector2i(10, 1), Vector2i(w - 10, 5)]:
		_v(o, a, d, m.x, m.y, 13, &"paint", 0)
	_vb(o, a, d, Vector3i(4, 1, 13), Vector3i(7, 1, 13), METAL, 0)          # the dagger
	_vb(o, a, d, Vector3i(8, 1, 13), Vector3i(9, 1, 13), &"belt", 0)
	_vb(o, a, d, Vector3i(w - 5, 2, 12), Vector3i(w - 4, 3, 14), &"clay", 1)
	ci.kit.candle(o + a * (w - 3) + d * 5 + Vector3i(0, 12, 0), 3)


func _rack_back(o: Vector3i, a: Vector3i, d: Vector3i, w: int) -> void:
	ci._weapon_rack(o + a * maxi((w - 20) / 2, 0) + d * 2, a, d)


## A barred corner (16 x 12 x 28): iron bars and a cross-rail before a straw pallet and a bucket, the lock on its door.
func _cell(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for k: int in [0, 14, 27]:
		_vb(o, a, d, Vector3i(0, 0, k), Vector3i(15, 0, k), METAL if k == 14 else &"dtimber", 1)
		for i: int in [0, 15]:
			_vb(o, a, d, Vector3i(i, 0, k), Vector3i(i, 11, k), METAL if k == 14 else &"dtimber", 1)
	for i in range(1, 15, 2):
		_vb(o, a, d, Vector3i(i, 0, 1), Vector3i(i, 0, 26), METAL, i / 2 % 2)
	for j in range(2, 12, 2):
		for i: int in [0, 15]:
			_vb(o, a, d, Vector3i(i, j, 1), Vector3i(i, j, 26), METAL, 0)
	for i: int in [4, 10]:                                                   # the door's posts and lock
		_vb(o, a, d, Vector3i(i, 0, 1), Vector3i(i, 0, 26), &"dtimber", 0)
	_vb(o, a, d, Vector3i(9, 0, 11), Vector3i(10, 0, 13), BRASS, 1)
	_vb(o, a, d, Vector3i(2, 7, 0), Vector3i(13, 11, 1), &"straw", 1)
	_vb(o, a, d, Vector3i(2, 7, 2), Vector3i(5, 11, 2), &"canvas", 0)
	_vb(o, a, d, Vector3i(11, 3, 0), Vector3i(13, 5, 3), &"dplank", 1)


## Two stalls (30 x 18 x 19): boarded sides on posts, straw on the floor, hay in the mangers, a halter on the middle post.
func _stalls(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i: int in [0, 14, 29]:
		for j: int in [0, 9, 17]:
			_vb(o, a, d, Vector3i(i, j, 0), Vector3i(i, j, 18 if j == 0 else 15), &"dtimber", 1)
		for k in range(2, 14):
			if k % 4 != 1:
				_vb(o, a, d, Vector3i(i, 1, k), Vector3i(i, 16, k), &"dplank", 1 + k / 4 % 2)
	for bay: int in [1, 15]:
		var hi := bay + 12 + (1 if bay == 15 else 0)
		for i in range(bay, hi + 1):
			for j in range(1, 18):
				if VoxelVolume.hash3(o.x + i, 5, o.z + j) < 0.8:
					_v(o, a, d, i, j, 0, &"straw", int(VoxelVolume.hash3(o.x + i, 6, o.z + j) * 3.9))
		_vb(o, a, d, Vector3i(bay, 13, 7), Vector3i(hi, 13, 11), &"dplank", 2)     # the manger
		_vb(o, a, d, Vector3i(bay, 14, 7), Vector3i(hi, 17, 7), &"dplank", 1)
		for i in range(bay, hi + 1):
			_vb(o, a, d, Vector3i(i, 14, 8), Vector3i(i, 17, 10 + int(VoxelVolume.hash3(o.x + i, 7, o.z) * 3.0)), &"hay", i % 4)
	_vb(o, a, d, Vector3i(1, 0, 11), Vector3i(13, 0, 12), &"dtimber", 2)     # the bar across the first stall
	_vb(o, a, d, Vector3i(15, 0, 10), Vector3i(15, 0, 16), &"belt", 0)      # the halter
	_vb(o, a, d, Vector3i(16, 0, 10), Vector3i(17, 0, 10), &"belt", 0)
	_v(o, a, d, 17, 0, 11, METAL, 0)


## A heap of hay (14 x 12 x 13) with a fork stood in it.
func _hay(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i in 14:
		for j in 12:
			var edge := minf(minf(float(i), 13.0 - i), float(j))
			var h := int(minf(3.0 + edge * 2.2, 10.0) + VoxelVolume.hash3(o.x + i, 9, o.z + j) * 2.0)
			for k in h:
				_v(o, a, d, i, j, k, &"hay", int(VoxelVolume.hash3(o.x + i, k, o.z + j) * 3.9))
	_vb(o, a, d, Vector3i(4, 3, 8), Vector3i(4, 3, 12), &"dplank", 3)


## Two saddles on a rail with their girths hanging, bridles on the pegs behind (18 x 9 x 19).
func _saddle_rack(o: Vector3i, a: Vector3i, d: Vector3i) -> void:
	for i: int in [0, 17]:
		_vb(o, a, d, Vector3i(i, 4, 0), Vector3i(i, 4, 9), &"dtimber", 1)
		_vb(o, a, d, Vector3i(i, 2, 0), Vector3i(i, 6, 0), &"dtimber", 1)
	_vb(o, a, d, Vector3i(0, 4, 10), Vector3i(17, 4, 10), &"dtimber", 2)
	for n in 2:
		var i := 2 + n * 8
		_vb(o, a, d, Vector3i(i, 2, 11), Vector3i(i + 5, 6, 11), &"rug", n)      # the blanket
		_vb(o, a, d, Vector3i(i, 1, 7), Vector3i(i + 5, 1, 11), &"rug", n)
		_vb(o, a, d, Vector3i(i + 1, 2, 12), Vector3i(i + 4, 6, 12), &"belt", 0)
		_vb(o, a, d, Vector3i(i, 2, 13), Vector3i(i, 6, 14), &"belt", 1)
		_vb(o, a, d, Vector3i(i + 5, 3, 13), Vector3i(i + 5, 5, 13), &"belt", 1)
		_vb(o, a, d, Vector3i(i + 1, 0, 5), Vector3i(i + 3, 0, 11), &"belt", 0)
		_vb(o, a, d, Vector3i(i + 2, 0, 3), Vector3i(i + 2, 0, 4), METAL, 0)     # the stirrup
	_vb(o, a, d, Vector3i(0, 8, 18), Vector3i(17, 8, 18), &"dtimber", 1)
	for i: int in [4, 9, 14]:
		for k in range(12, 18):
			_v(o, a, d, i - (1 if k < 15 else 0), 8, k, &"belt", 1)
			_v(o, a, d, i + (1 if k < 15 else 0), 8, k, &"belt", 0)
		_v(o, a, d, i, 8, 12, METAL, 0)
