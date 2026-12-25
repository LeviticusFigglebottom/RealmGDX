class_name EarthWaysCellar
extends RefCounted
## A room under the ground (docs/cloud/dg/WAYS.md). What makes a cellar is its shape and nothing else: a floor two metres
## down, headroom, whole ground over it, and water nowhere in it. Food put by there keeps; the same food in a plain hole
## rots in days. What is stored is EarthWaysCache's own record, with `room` set: there is no second store.
##   his own   in a house he has built (ValleyWorks) the key offers to dig one, spell by spell: a stair along one side and
##             a room beside it. The ground under the walls, the bed and the hearth is never taken (ValleyWorks.guard)
##   the old   one that everybody forgot, under the footings of a house that burnt. It is laid in the ground, real cells,
##             when somebody first comes near, and opened by whoever digs down to it

const COIN := 47
const HEAD := 6                    # cells of headroom that make it a room
const LAY_CELLS := 90              # of the old cellar, a tick of the ways (half a second)

var _key: Array = []
var _seen := {}
var _old := Vector3.INF
var _world := 0
var _plan_key: Array = []
var _plan: Array[Vector3i] = []
var _lay: Array = []               # [cell, material] still to be laid of the old cellar


static func num(key: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num_q48(key)
	ValleyLife.QE("earth_ways_cellar.num", _qt)
	return _qr


static func num_q48(key: String) -> float:
	return EarthWays.num("cellar", key)


# ------------------------------------------------------------------ what is a cellar

## The room a man at `pos` stands in: {"n": columns under cover, "at": its middle, "floor": height}, or {}.
func room_at(lv: Node, pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = room_at_q48(lv, pos)
	ValleyLife.QE("earth_ways_cellar.room_at", _qt)
	return _qr


func room_at_q48(lv: Node, pos: Vector3) -> Dictionary:
	var c := EarthWaysEarth.cell_of(pos + Vector3(0.0, 0.1, 0.0))
	var k := [c, EarthWays.of(lv).cache.ew_changes(lv)]
	if k != _key:
		_key = k
		_seen = measure(lv, c)
	return _seen


static func measure(lv: Node, from: Vector3i) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = measure_q48(lv, from)
	ValleyLife.QE("earth_ways_cellar.measure", _qt)
	return _qr


static func measure_q48(lv: Node, from: Vector3i) -> Dictionary:
	var e := EarthWaysEarth.node(lv) as ValleyEarth
	if e == null or e.world == null:
		return {}
	var led := e.ledger
	var deep := ceili(num("deep_m") / EarthWaysEarth.CELL_M)
	if led.base_top(from.x, from.z) - from.y < deep - 2:
		return {}
	var start := e._foot(from)
	var seen := {Vector2i(start.x, start.z): start.y}
	var q: Array[Vector3i] = [start]
	var i := 0
	var n := 0
	var sum := Vector3.ZERO
	while i < q.size() and q.size() < 700:
		var c := q[i]
		i += 1
		var top := led.base_top(c.x, c.z)
		var free := 0
		while free < HEAD and not led.solid(c + Vector3i(0, free, 0)):
			free += 1
		if free < HEAD or top - c.y < deep:
			continue
		var roof := false
		for y in range(c.y + HEAD, top):
			if led.solid(Vector3i(c.x, y, c.z)):
				roof = true
				break
		if not roof:
			continue                        # open to the sky or the floor above: a way in, not the room
		n += 1
		sum += Vector3(c)
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb := Vector2i(c.x + d.x, c.z + d.y)
			if seen.has(nb):
				continue
			var y2 := c.y + 2
			if led.solid(Vector3i(nb.x, y2, nb.y)):
				continue
			while y2 > c.y - 3 and not led.solid(Vector3i(nb.x, y2 - 1, nb.y)):
				y2 -= 1
			if y2 <= c.y - 3 or led.solid(Vector3i(nb.x, y2, nb.y)):
				continue
			seen[nb] = y2
			q.append(Vector3i(nb.x, y2, nb.y))
	if n < int(num("columns")):
		return {}
	var mid := (sum / float(n) + Vector3(0.5, 0.0, 0.5)) * EarthWaysEarth.CELL_M
	if e.world.query_water_y(Vector3(mid.x, mid.y, mid.z)) > mid.y:
		return {}                           # wet: nothing keeps there
	return {"n": n, "at": mid, "floor": mid.y}


## Does the room a stored thing lies in still stand?
func stands(lv: Node, c: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = stands_q48(lv, c)
	ValleyLife.QE("earth_ways_cellar.stands", _qt)
	return _qr


func stands_q48(lv: Node, c: Dictionary) -> bool:
	return not measure(lv, Vector3i(int(c.x), int(c.y), int(c.z))).is_empty()


# ------------------------------------------------------------------ digging one under his own house

## The whole house of his that he stands in, or {}.
func house_at(lv: Node, slot: int, pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = house_at_q48(lv, slot, pos)
	ValleyLife.QE("earth_ways_cellar.house_at", _qt)
	return _qr


func house_at_q48(lv: Node, slot: int, pos: Vector3) -> Dictionary:
	for b: Dictionary in ValleyWorks.of(lv).buildings(slot):
		var c: Vector3 = b["centre"]
		var h: Vector2 = b["half"]
		if absf(pos.x - c.x) < h.x and absf(pos.z - c.z) < h.y and absf(pos.y - c.y) < 1.6:
			return b
	return {}


## The cells of a cellar under house `b`, in the order they are dug: the stair first, then the room beside it. The one of
## eight ways to lay it that the house's own things stand least in the way of.
func plan(lv: Node, slot: int, b: Dictionary) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = plan_q48(lv, slot, b)
	ValleyLife.QE("earth_ways_cellar.plan", _qt)
	return _qr


func plan_q48(lv: Node, slot: int, b: Dictionary) -> Array[Vector3i]:
	var key := [b["id"], b["centre"], (b["pieces"] as Array).size(), ValleyWorks.of(lv).here(slot).size()]
	if key == _plan_key:
		return _plan
	var best: Array[Vector3i] = []
	var most := -1
	var keep := _kept(lv, slot)
	for way in 8:
		var all := _plan_way(lv, b, way)
		var ok: Array[Vector3i] = []
		var stair := 0
		var steps := stair_cells(_down(b, way))
		var cols := {}
		for i in all.size():
			var c := all[i]
			var col := Vector2i(c.x, c.z)
			if not cols.has(col):
				var spans: Array[Vector2i] = []
				for r: Array in keep:
					if (r[0] as Rect2).has_point(Vector2(col) + Vector2(0.5, 0.5)):
						spans.append(r[1])
				cols[col] = spans
			var free := true
			for s: Vector2i in cols[col]:
				free = free and (c.y < s.x or c.y > s.y)
			if free:
				ok.append(c)
				stair += int(i < steps)                # a stair he cannot get into is none
		var score := ok.size() + stair * 20
		if score > most:
			most = score
			best = ok
	_plan_key = key
	_plan = best
	return best


## The ground ValleyWorks.guard speaks for, as [columns, from and to which height] (cells).
func _kept(lv: Node, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _kept_q48(lv, slot)
	ValleyLife.QE("earth_ways_cellar._kept", _qt)
	return _qr


func _kept_q48(lv: Node, slot: int) -> Array:
	var out: Array = []
	for r: Dictionary in ValleyWorks.of(lv).here(slot):
		if String(r["kind"]) != "roof":
			out.append([WorksRules.rect_of_rec(r).grow(0.2), Vector2i(int(r["y"]) - int(r["foot"]) - 4, int(r["y"]))])
	return out


## How many steps down: as deep as the data says, or as the house is long with a landing of two cells at the foot.
static func _down(b: Dictionary, way: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _down_q48(b, way)
	ValleyLife.QE("earth_ways_cellar._down", _qt)
	return _qr


static func _down_q48(b: Dictionary, way: int) -> int:
	var h: Vector2 = b["half"]
	return clampi(mini(int(num("floor_cells")), floori((h.x if way % 4 < 2 else h.y) * 8.0 - 4.0) - 2), 8, 14)


## The stair's cells, which come first in a plan: a cell deeper every step, four columns wide.
static func stair_cells(down: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = stair_cells_q48(down)
	ValleyLife.QE("earth_ways_cellar.stair_cells", _qt)
	return _qr


static func stair_cells_q48(down: int) -> int:
	return down * (down + 1) * 2


func _plan_way(lv: Node, b: Dictionary, way: int) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = _plan_way_q48(lv, b, way)
	ValleyLife.QE("earth_ways_cellar._plan_way", _qt)
	return _qr


func _plan_way_q48(lv: Node, b: Dictionary, way: int) -> Array[Vector3i]:
	var c: Vector3 = b["centre"]
	var h: Vector2 = b["half"]
	var along_x := way % 4 < 2
	var side := 1 if way % 2 == 0 else -1
	var turn := 1 if way < 4 else -1              # which end of the wall it starts from
	var hl := (h.x if along_x else h.y) - 0.5
	var hw := (h.y if along_x else h.x) - 0.5
	var mid := EarthWaysEarth.cell_of(c)
	var top := roundi(EarthWaysEarth.base_y(lv, c.x, c.z) / EarthWaysEarth.CELL_M)
	var len := mini(floori(hl * 2.0 / EarthWaysEarth.CELL_M), 14)
	var wide := mini(floori(hw * 2.0 / EarthWaysEarth.CELL_M), 13)
	var down := _down(b, way)
	var at := func(a: int, w: int, y: int) -> Vector3i:
		var u := (a - len / 2) * turn
		var s := (w - wide / 2) * side
		return Vector3i(mid.x + u, y, mid.z + s) if along_x else Vector3i(mid.x + s, y, mid.z + u)
	var out: Array[Vector3i] = []
	for a in down:                                # one cell down a step, a metre wide, open above: a lintel would take his head
		for w in 4:
			var fl := top - 1 - a
			for y in range(top + 1, fl - 1, -1):
				out.append(at.call(a, w, y))
	for a in range(0, len):
		for w in range(0 if a >= down else 4, wide):
			for y in range(top - 3, top - down - 1, -1):
				out.append(at.call(a, w, y))
	return EarthWaysEarth.in_ground(lv, out)


## A spell of work at it. Half the house's floor is up before the hour is out.
func dig_spell(lv: Node, slot: int, b: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = dig_spell_q48(lv, slot, b)
	ValleyLife.QE("earth_ways_cellar.dig_spell", _qt)
	return _qr


func dig_spell_q48(lv: Node, slot: int, b: Dictionary) -> String:
	var t := EarthWays.best_tool(lv, slot)
	if t == "" or b.is_empty():
		return EarthWays.word("hoard_need")
	var e := EarthWaysEarth.node(lv) as ValleyEarth
	var cells := plan(lv, slot, b)
	var left: Array[Vector3i] = []
	var rock := 0
	for c: Vector3i in cells:
		if not e.solid(c):
			continue
		if t == "spade" and e.material(c) >= EarthStrata.STONE and e.material(c) != EarthStrata.SET_EARTH:
			rock += 1
			continue
		left.append(c)
	if left.is_empty():
		return EarthWays.word("cellar_rock" if rock > 0 else "cellar_done")
	ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
	EarthWaysEarth.dig(lv, -1, left.slice(0, ceili(cells.size() / num("spells"))), EarthWays.earth_tool(t))
	_stand_clear(lv)
	if EarthWaysEarth.gone(lv, cells) >= 0.98:
		return EarthWays.word("cellar_done")
	return EarthWays.word("cellar_dug")


## Whose feet the floor went from under is let down onto what is there now.
func _stand_clear(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_stand_clear_q48(lv)
	ValleyLife.QE("earth_ways_cellar._stand_clear", _qt)


func _stand_clear_q48(lv: Node) -> void:
	var a := lv.get(&"player_actor") as Node3D
	if a == null:
		return
	var y := EarthWaysEarth.ground_y(lv, a.global_position.x, a.global_position.z)
	if a.global_position.y > y + 0.6 and a.global_position.y < y + 4.0:
		(lv.get(&"world") as Object).call(&"teleport_player", a, Vector3(a.global_position.x, y + 0.1, a.global_position.z))


# ------------------------------------------------------------------ the old one

## The middle of the burnt house's footings, on the ground.
func old_pos(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = old_pos_q48(lv)
	ValleyLife.QE("earth_ways_cellar.old_pos", _qt)
	return _qr


func old_pos_q48(lv: Node) -> Vector3:
	var w: Object = lv.get(&"world")
	if _world != w.get_instance_id():
		_world = w.get_instance_id()
		var o: Dictionary = EarthWays.cfg("cellar")["old"]
		_old = EarthWays.find_ground(lv, String(o["near"]), o["offset"] as Array, 3.0)
		if _old.is_finite():
			_old.y = EarthWaysEarth.base_y(lv, _old.x, _old.z)
	return _old


## [cell, material]: the vault of laid stone, the dark in it, and the line of footings on the grass above.
func old_cells(lv: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = old_cells_q48(lv)
	ValleyLife.QE("earth_ways_cellar.old_cells", _qt)
	return _qr


func old_cells_q48(lv: Node) -> Array:
	var c := EarthWaysEarth.cell_of(old_pos(lv) + Vector3(0.0, 0.01, 0.0))
	var top := c.y
	var out: Array = []
	for z in range(-5, 7):
		for x in range(-6, 8):
			for y in range(top - 14, top - 5):
				var shell := x == -6 or x == 7 or z == -5 or z == 6 or y == top - 14 or y == top - 6
				out.append([Vector3i(c.x + x, y, c.z + z), EarthStrata.SET_STONE if shell else EarthStrata.AIR])
	for z in range(-8, 10):
		for x in range(-10, 12):
			var edge := x == -10 or x == 11 or z == -8 or z == 9
			if edge and EarthStrata.hash3(x, 0, z, 31) > 0.35:       # half of it robbed for other walls
				var col := Vector2i(c.x + x, c.z + z)
				var bt := roundi(EarthWaysEarth.base_y(lv, (float(col.x) + 0.5) * 0.25, (float(col.y) + 0.5) * 0.25) / EarthWaysEarth.CELL_M)
				out.append([Vector3i(col.x, bt - 1, col.y), EarthStrata.SET_STONE])
	return out


## The cells between the grass and the vault's inside, a metre square over its middle.
func old_shaft(lv: Node) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = old_shaft_q48(lv)
	ValleyLife.QE("earth_ways_cellar.old_shaft", _qt)
	return _qr


func old_shaft_q48(lv: Node) -> Array[Vector3i]:
	var p := old_pos(lv)
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(p, Vector3(1.0, 0.0, 0.0), -0.5, 0.5, 0.5, p.y + 0.5, p.y - 1.5))


func tick(lv: Node, _slot: int, _ew: EarthWays) -> void:
	var _qt := ValleyLife.QB()
	tick_q48(lv, _slot, _ew)
	ValleyLife.QE("earth_ways_cellar.tick", _qt)


func tick_q48(lv: Node, _slot: int, _ew: EarthWays) -> void:
	var st := EarthWays.state(lv).part("old_cellar")
	if int(st.get("made", 0)) == 1:
		return
	var a := lv.get(&"player_actor") as Node3D
	var p := old_pos(lv)
	var e := EarthWaysEarth.node(lv) as ValleyEarth
	if not p.is_finite() or e == null or e.world == null:
		return
	if _lay.is_empty():
		if Vector2(a.global_position.x - p.x, a.global_position.z - p.z).length() > num("lay_m"):
			return
		_lay = old_cells(lv)
	var took: Array[Vector3i] = []
	for r: Array in _lay.slice(0, LAY_CELLS):
		if int(r[1]) == EarthStrata.AIR:
			took.append(r[0])
		elif e.ledger.set_cell(r[0], int(r[1])):
			e._touch(r[0])
	if not took.is_empty():
		EarthWaysEarth.dig(lv, -1, took, &"")
	_lay = _lay.slice(LAY_CELLS)
	if _lay.is_empty():
		st["made"] = 1


# ------------------------------------------------------------------ the key and the cards

func candidates(lv: Node, pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q48(lv, pos)
	ValleyLife.QE("earth_ways_cellar.candidates", _qt)
	return _qr


func candidates_q48(lv: Node, pos: Vector3) -> Array:
	var slot := EarthWays.slot_of(lv)
	var out: Array = []
	var rm := room_at(lv, pos)
	var old := old_pos(lv)
	if not rm.is_empty():
		out.append({"ref": "room", "pos": pos, "reach": INF, "words": EarthWays.word("cellar_prompt")})
	elif old.is_finite() and Vector2(old.x - pos.x, old.z - pos.z).length() <= num("reach_m") and pos.y > old.y - 1.0 \
			and int(EarthWays.state(lv).part("old_cellar").get("found", 0)) == 0:
		out.append({"ref": "old", "pos": Vector3(old.x, pos.y, old.z), "reach": num("reach_m"), "words": EarthWays.word("old_prompt")})
	elif EarthWays.best_tool(lv, slot) != "":
		var b := house_at(lv, slot, pos)
		if not b.is_empty():
			out.append({"ref": "house", "pos": pos, "reach": INF, "words": EarthWays.word("cellar_dig_prompt"), "bias_deg": -InteractPick.PRIORITY_DEG})
	return out


func _is_old(lv: Node, at: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_old_q48(lv, at)
	ValleyLife.QE("earth_ways_cellar._is_old", _qt)
	return _qr


func _is_old_q48(lv: Node, at: Vector3) -> bool:
	var p := old_pos(lv)
	return p.is_finite() and Vector2(at.x - p.x, at.z - p.z).length() < 3.0


func card(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_q48(lv, slot, ref)
	ValleyLife.QE("earth_ways_cellar.card", _qt)
	return _qr


func card_q48(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var leave := {"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""}
	var t := EarthWays.best_tool(lv, slot)
	var a := lv.get(&"player_actor") as Node3D
	match String(ref.get("ref", "")):
		"old":
			return {"title": EarthWays.word("old_title"), "subtitle": "", "body": EarthWays.word("old_body"),
				"choices": [{"id": "dig_old", "text": EarthWays.word("old_dig"), "enabled": t == "pick", "hint": "" if t == "pick" else EarthWays.word("old_need")}, leave]}
		"house":
			var b := house_at(lv, slot, a.global_position)
			if b.is_empty():
				return {}
			var share := EarthWaysEarth.gone(lv, plan(lv, slot, b))
			var done := share >= 0.98
			return {"title": EarthWays.word("cellar_dig_title"), "subtitle": "", "body": EarthWays.word("cellar_dig_done" if done else "cellar_dig_body"),
				"facts": [{"k": EarthWays.word("cellar_fact"), "v": "%d%%" % int(share * 100.0)}],
				"choices": [leave] if done else [{"id": "dig", "text": EarthWays.word("cellar_dig"), "enabled": t != "", "hint": EarthWays.word("cellar_dig_hint")}, leave]}
	var rm := room_at(lv, a.global_position)
	if rm.is_empty():
		return {}
	var rows: Array = []
	var cache := EarthWays.of(lv).cache
	var is_old := _is_old(lv, a.global_position)
	if is_old and int(EarthWays.state(lv).part("old_cellar").get("taken", 0)) == 0:
		rows.append({"id": "search", "text": EarthWays.word("old_search"), "enabled": true, "hint": ""})
	var food := food_of(lv, slot)
	var n := 0
	for g: String in food:
		n += int(food[g])
	var room := cache._caches(lv, slot).size() < int(EarthWays.num("cache", "own_max"))
	if n > 0:
		rows.append({"id": "food", "text": EarthWays.word("cellar_food") % n, "enabled": room, "hint": EarthWays.word("cellar_food_hint" if room else "cache_many")})
	var goods := EarthWaysCache._count(cache._goods(lv, slot))
	if goods > n:
		rows.append({"id": "goods", "text": EarthWays.word("cache_put_goods") % goods, "enabled": room, "hint": EarthWays.word("cellar_goods_hint" if room else "cache_many")})
	for v: Variant in EarthWays.cfg("cache").coins:
		if EarthWays.purse(lv, slot) > int(v):
			rows.append({"id": "coin:%d" % int(v), "text": EarthWays.word("cache_put") % VoiceWords.money(int(v)), "enabled": room, "hint": EarthWays.word("cellar_goods_hint" if room else "cache_many")})
	for c: Dictionary in _here(lv, slot, rm):
		rows.append({"id": "take:%d" % int(c.id), "text": EarthWays.word("cellar_take") % cache.what_words(c), "enabled": true, "hint": ""})
	if _way_up(lv, a.global_position) != a.global_position:
		rows.append({"id": "climb", "text": EarthWays.word("cellar_climb"), "enabled": true, "hint": ""})
	rows.append(leave)
	return {"title": EarthWays.word("old_title_in" if is_old else "cellar_title"), "subtitle": "",
		"body": EarthWays.word("old_body_in" if is_old and int(EarthWays.state(lv).part("old_cellar").get("taken", 0)) == 0 else "cellar_body"), "choices": rows}


## Where he can be helped up to when no stair leads out, else where he stands.
func _way_up(lv: Node, pos: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _way_up_q48(lv, pos)
	ValleyLife.QE("earth_ways_cellar._way_up", _qt)
	return _qr


func _way_up_q48(lv: Node, pos: Vector3) -> Vector3:
	return (EarthWaysEarth.node(lv) as ValleyEarth).way_out(pos)


func food_of(lv: Node, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = food_of_q48(lv, slot)
	ValleyLife.QE("earth_ways_cellar.food_of", _qt)
	return _qr


func food_of_q48(lv: Node, slot: int) -> Dictionary:
	var out := {}
	var g := EarthWays.of(lv).cache._goods(lv, slot)
	for k: Variant in EarthWays.cfg("cellar")["food"]:
		if int(g.get(String(k), 0)) > 0:
			out[String(k)] = int(g[String(k)])
	return out


## His stores in the room he stands in.
func _here(lv: Node, slot: int, rm: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _here_q48(lv, slot, rm)
	ValleyLife.QE("earth_ways_cellar._here", _qt)
	return _qr


func _here_q48(lv: Node, slot: int, rm: Dictionary) -> Array:
	var cache := EarthWays.of(lv).cache
	return cache._caches(lv, slot).filter(func(c: Dictionary) -> bool:
		return int(c.get("room", 0)) == 1 and cache._cache_pos(c).distance_to(rm["at"]) < 6.0)


func choose(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q48(lv, slot, ref, id)
	ValleyLife.QE("earth_ways_cellar.choose", _qt)
	return _qr


func choose_q48(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var a := lv.get(&"player_actor") as Node3D
	var cache := EarthWays.of(lv).cache
	if id == "dig":
		return {"line": dig_spell(lv, slot, house_at(lv, slot, a.global_position))}
	if id == "dig_old":
		return {"line": dig_old(lv, slot), "close": true}
	if id == "climb":
		(EarthWaysEarth.node(lv) as ValleyEarth).climb_out(slot, _way_up(lv, a.global_position))
		return {"line": "", "close": true}
	if id == "search":
		return {"line": search(lv, slot)}
	if id == "food":
		return {"line": cache.put_by(lv, slot, a.global_position, 0, food_of(lv, slot))}
	if id == "goods":
		return {"line": cache.put_by(lv, slot, a.global_position, 0, cache._goods(lv, slot))}
	if id.begins_with("coin:"):
		return {"line": cache.put_by(lv, slot, a.global_position, int(id.trim_prefix("coin:")), {})}
	if id.begins_with("take:"):
		return {"line": cache.take(lv, slot, int(id.trim_prefix("take:")))}
	return {}


func dig_old(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = dig_old_q48(lv, slot)
	ValleyLife.QE("earth_ways_cellar.dig_old", _qt)
	return _qr


func dig_old_q48(lv: Node, slot: int) -> String:
	if EarthWays.best_tool(lv, slot) != "pick":
		return EarthWays.word("old_need")
	ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
	EarthWaysEarth.dig(lv, -1, old_shaft(lv), &"pick")
	EarthWays.state(lv).part("old_cellar")["found"] = 1
	_stand_clear(lv)
	return EarthWays.word("old_dug")


func search(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = search_q48(lv, slot)
	ValleyLife.QE("earth_ways_cellar.search", _qt)
	return _qr


func search_q48(lv: Node, slot: int) -> String:
	var st := EarthWays.state(lv).part("old_cellar")
	if int(st.get("taken", 0)) == 1:
		return ""
	st["taken"] = 1
	st["found"] = 1
	st["by"] = slot
	var r: Array = EarthWays.cfg("cellar")["old"]["coin_cp"]
	var cp := EarthWays.draw_int(lv, slot, COIN, int(r[0]), int(r[1]))
	EarthWays.pay(lv, slot, cp)
	var gear: Variant = lv.get(&"valley_gear")
	if gear is ValleyGear:
		(gear as ValleyGear).open_find("earth_hoard|old_cellar", int((EarthWays.cfg("cellar")["old"] as Dictionary)["tier"]))
	EarthWays.journal(lv, slot, EarthWays.word("old_title"), EarthWays.word("old_journal"))
	return EarthWays.word("old_found") % VoiceWords.money(cp)
