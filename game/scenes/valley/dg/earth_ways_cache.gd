class_name EarthWaysCache
extends RefCounted
## Things in the ground. A cairn west of the old quarry with a chest a metre down beside it (the unburied man's paper
## tells of it; whoever digs there finds it without). And the player's own: E at any hole he has dug buries coin or his
## goods in it, the earth goes back over, and he finds the place again, after a load too. Found when the ground over it is
## gone, by the card or by his own strokes.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const COIN := 31
const FISH := "meat_fish"

var _hoard := Vector3.INF
var _world := 0
var _props: Node3D = null
var _hole_key: Array = []
var _hole_seen := Vector3.INF


static func num(key: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num_q47(key)
	ValleyLife.QE("earth_ways_cache.num", _qt)
	return _qr


static func num_q47(key: String) -> float:
	return EarthWays.num("cache", key)


func hoard_pos(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = hoard_pos_q47(lv)
	ValleyLife.QE("earth_ways_cache.hoard_pos", _qt)
	return _qr


func hoard_pos_q47(lv: Node) -> Vector3:
	var w: Object = lv.get(&"world")
	if _world != w.get_instance_id():
		_world = w.get_instance_id()
		var c := EarthWays.cfg("cache")
		_hoard = EarthWays.find_ground(lv, String(c.near), c.offset as Array, 1.5)
		if _hoard.is_finite():
			_hoard.y = EarthWaysEarth.base_y(lv, _hoard.x, _hoard.z)
	return _hoard


func _pit(lv: Node, at: Vector3, half: float, deep: float) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = _pit_q47(lv, at, half, deep)
	ValleyLife.QE("earth_ways_cache._pit", _qt)
	return _qr


func _pit_q47(lv: Node, at: Vector3, half: float, deep: float) -> Array[Vector3i]:
	var p := Vector3(at.x, EarthWaysEarth.base_y(lv, at.x, at.z), at.z)
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(p, Vector3(1.0, 0.0, 0.0), -half, half, half, p.y + 0.5, p.y - deep))


## The chest lies a step beside the cairn.
func hoard_pit(lv: Node) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = hoard_pit_q47(lv)
	ValleyLife.QE("earth_ways_cache.hoard_pit", _qt)
	return _qr


func hoard_pit_q47(lv: Node) -> Array[Vector3i]:
	return _pit(lv, hoard_pos(lv) + Vector3(1.4, 0.0, 0.0), num("half_m"), num("deep_m"))


func _caches(lv: Node, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _caches_q47(lv, slot)
	ValleyLife.QE("earth_ways_cache._caches", _qt)
	return _qr


func _caches_q47(lv: Node, slot: int) -> Array:
	var ss := EarthWays.state(lv).of_slot(slot)
	if not (ss.get("caches") is Array):
		ss["caches"] = []
	return ss["caches"]


func _cache_pos(c: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _cache_pos_q47(c)
	ValleyLife.QE("earth_ways_cache._cache_pos", _qt)
	return _qr


func _cache_pos_q47(c: Dictionary) -> Vector3:
	return EarthWaysEarth.centre_of(Vector3i(int(c.x), int(c.y), int(c.z)))


func ew_changes(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = ew_changes_q47(lv)
	ValleyLife.QE("earth_ways_cache.ew_changes", _qt)
	return _qr


func ew_changes_q47(lv: Node) -> int:
	return EarthWays.of(lv).ditch.changes() + EarthWays.state(lv).load_seq * 1000000


## The hole the player stands at (before him, or at his feet): its deepest point near by, or INF.
func hole_at(lv: Node, pos: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = hole_at_q47(lv, pos)
	ValleyLife.QE("earth_ways_cache.hole_at", _qt)
	return _qr


func hole_at_q47(lv: Node, pos: Vector3) -> Vector3:
	if EarthWaysEarth.node(lv) == null:
		return Vector3.INF
	var best := Vector3.INF
	var bd := num("own_depth_m") - 0.01
	var r := num("own_reach_m")
	var n := ceili(r / EarthWaysEarth.CELL_M)
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var o := Vector2(float(i), float(j)) * EarthWaysEarth.CELL_M
			if o.length() > r:
				continue
			var d := EarthWaysEarth.dug_depth(lv, pos.x + o.x, pos.z + o.y)
			if d > bd:
				bd = d
				best = Vector3(pos.x + o.x, pos.y, pos.z + o.y)
	return best


# ------------------------------------------------------------------ the key and the cards

func candidates(lv: Node, pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q47(lv, pos)
	ValleyLife.QE("earth_ways_cache.candidates", _qt)
	return _qr


func candidates_q47(lv: Node, pos: Vector3) -> Array:
	var slot := EarthWays.slot_of(lv)
	var out: Array = []
	for c: Dictionary in _caches(lv, slot):
		if int(c.get("room", 0)) == 1 and EarthWays.of(lv).cellar.stands(lv, c):
			continue                       # it lies in a cellar, which has its own card
		var p := _cache_pos(c)
		if Vector2(p.x - pos.x, p.z - pos.z).length() <= num("reach_m"):
			out.append({"ref": "own:%d" % int(c.id), "pos": Vector3(p.x, pos.y, p.z), "reach": num("reach_m"), "words": EarthWays.word("cache_prompt_own")})
	var h := hoard_pos(lv)
	if h.is_finite() and Vector2(h.x - pos.x, h.z - pos.z).length() <= num("reach_m"):
		out.append({"ref": "hoard", "pos": Vector3(h.x, pos.y, h.z), "reach": num("reach_m"), "words": EarthWays.word("hoard_prompt")})
	if out.is_empty() and not _others_ground(lv, pos) and EarthWays.of(lv).cellar.room_at(lv, pos).is_empty():
		var k := [Vector2i(floori(pos.x * 4.0), floori(pos.z * 4.0)), ew_changes(lv)]      # asked every frame: looked at again when he or the ground has moved
		if k != _hole_key:
			_hole_key = k
			_hole_seen = hole_at(lv, pos)
		var at := _hole_seen
		if at.is_finite():
			out.append({"ref": "hole", "pos": at, "reach": num("own_reach_m") + 0.3, "words": EarthWays.word("cache_prompt"), "at": at, "bias_deg": -InteractPick.PRIORITY_DEG})
	return out


## The holes the other ways speak for: the burying ground, the lock-up, the sap.
func _others_ground(lv: Node, pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _others_ground_q47(lv, pos)
	ValleyLife.QE("earth_ways_cache._others_ground", _qt)
	return _qr


func _others_ground_q47(lv: Node, pos: Vector3) -> bool:
	var ew := EarthWays.of(lv)
	var pts: Array = []
	var g := ew.grave.places(lv)
	if not g.is_empty():
		pts.append([g.spade, 8.0])
	var c := ew.cell.line_of(lv)
	if not c.is_empty():
		pts.append([c.at, 4.0])
	if not EarthWaysSiege.rec(lv.get(&"session")).is_empty():
		pts.append([ew.siege.run_at(lv, ew.siege.sap_run()).at, 6.0])
	for q: Array in pts:
		if Vector2((q[0] as Vector3).x - pos.x, (q[0] as Vector3).z - pos.z).length() < float(q[1]):
			return true
	return false


func _goods(lv: Node, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _goods_q47(lv, slot)
	ValleyLife.QE("earth_ways_cache._goods", _qt)
	return _qr


func _goods_q47(lv: Node, slot: int) -> Dictionary:
	var out := {}
	var surf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces")
	var inv: Dictionary = surf.player_state(slot).get("inventory", {})
	for g: Variant in inv:
		if int(inv[g]) > 0:
			out[String(g)] = int(inv[g])
	return out


static func _count(d: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _count_q47(d)
	ValleyLife.QE("earth_ways_cache._count", _qt)
	return _qr


static func _count_q47(d: Dictionary) -> int:
	var n := 0
	for k: Variant in d:
		n += int(d[k])
	return n


func card(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_q47(lv, slot, ref)
	ValleyLife.QE("earth_ways_cache.card", _qt)
	return _qr


func card_q47(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var id := String(ref.get("ref", ""))
	var t := EarthWays.best_tool(lv, slot)
	var leave := {"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""}
	if id == "hoard":
		var h := EarthWays.state(lv).part("hoard")
		if int(h.get("taken", 0)) == 1:
			return {"title": EarthWays.word("hoard_title"), "subtitle": EarthWays.word("hoard_sub"), "body": EarthWays.word("hoard_done"), "choices": [leave]}
		var clear := EarthWaysEarth.gone(lv, hoard_pit(lv)) >= 0.95
		var row := {"id": "open", "text": EarthWays.word("hoard_open"), "enabled": true, "hint": ""} if clear \
			else {"id": "dig", "text": EarthWays.word("hoard_dig"), "enabled": t != "", "hint": "" if t != "" else EarthWays.word("hoard_need")}
		return {"title": EarthWays.word("hoard_title"), "subtitle": EarthWays.word("hoard_sub"),
			"body": EarthWays.word("hoard_body_known" if int(EarthWays.state(lv).of_slot(slot).get("clue", 0)) == 1 else "hoard_body"), "choices": [row, leave]}
	if id.begins_with("own:"):
		var c := _own(lv, slot, int(id.trim_prefix("own:")))
		if c.is_empty():
			return {}
		var bare := EarthWaysEarth.gone(lv, _own_pit(lv, c)) >= 0.6
		return {"title": EarthWays.word("cache_title_own"), "subtitle": "", "body": EarthWays.word("cache_body_own"),
			"choices": [{"id": "take", "text": EarthWays.word("cache_take"), "enabled": t != "" or bare, "hint": "" if t != "" or bare else EarthWays.word("cache_need")}, leave]}
	var purse := EarthWays.purse(lv, slot)
	var goods := _count(_goods(lv, slot))
	var room := _caches(lv, slot).size() < int(num("own_max"))
	var rows: Array = []
	for v: Variant in EarthWays.cfg("cache").coins:
		if purse > int(v):
			rows.append({"id": "coin:%d" % int(v), "text": EarthWays.word("cache_put") % VoiceWords.money(int(v)), "enabled": room, "hint": EarthWays.word("cache_put_hint" if room else "cache_many")})
	if purse > 0:
		rows.append({"id": "coin:%d" % purse, "text": EarthWays.word("cache_put") % VoiceWords.money(purse), "enabled": room, "hint": EarthWays.word("cache_put_hint" if room else "cache_many")})
	if goods > 0:
		rows.append({"id": "goods", "text": EarthWays.word("cache_put_goods") % goods, "enabled": room, "hint": EarthWays.word("cache_put_hint" if room else "cache_many")})
	rows.append(leave)
	return {"title": EarthWays.word("cache_title"), "subtitle": "", "body": EarthWays.word("cache_body"),
		"facts": [{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(purse)}], "choices": rows}


func choose(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q47(lv, slot, ref, id)
	ValleyLife.QE("earth_ways_cache.choose", _qt)
	return _qr


func choose_q47(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	if id == "dig":
		return {"line": dig_spell(lv, slot)}
	if id == "open":
		return {"line": open_hoard(lv, slot), "close": true}
	if id == "take":
		return {"line": take(lv, slot, int(String(ref.ref).trim_prefix("own:"))), "close": true}
	if id == "goods" or id.begins_with("coin:"):
		return {"line": bury(lv, slot, ref.get("at", Vector3.INF) as Vector3, 0 if id == "goods" else int(id.trim_prefix("coin:")), _goods(lv, slot) if id == "goods" else {}), "close": true}
	return {}


# ------------------------------------------------------------------ the buried chest

func dig_spell(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = dig_spell_q47(lv, slot)
	ValleyLife.QE("earth_ways_cache.dig_spell", _qt)
	return _qr


func dig_spell_q47(lv: Node, slot: int) -> String:
	var t := EarthWays.best_tool(lv, slot)
	if t == "":
		return EarthWays.word("hoard_need")
	ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
	var cells := hoard_pit(lv)
	var left: Array[Vector3i] = []
	for c: Vector3i in cells:
		if EarthWaysEarth.solid(lv, c):
			left.append(c)
	EarthWaysEarth.dig(lv, -1, left.slice(0, ceili(cells.size() / 2.0)), EarthWays.earth_tool(t))
	if EarthWaysEarth.gone(lv, cells) >= 0.95:
		return EarthWays.word("hoard_hit")
	return EarthWays.word("hoard_dug" if int(EarthWays.state(lv).of_slot(slot).get("clue", 0)) == 1 else "hoard_dug_blind")


func open_hoard(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = open_hoard_q47(lv, slot)
	ValleyLife.QE("earth_ways_cache.open_hoard", _qt)
	return _qr


func open_hoard_q47(lv: Node, slot: int) -> String:
	var h := EarthWays.state(lv).part("hoard")
	if int(h.get("taken", 0)) == 1 or EarthWaysEarth.gone(lv, hoard_pit(lv)) < 0.95:
		return ""
	h["taken"] = 1
	h["by"] = slot
	var r: Array = EarthWays.cfg("cache").hoard_cp
	var cp := EarthWays.draw_int(lv, slot, COIN, int(r[0]), int(r[1]))
	EarthWays.pay(lv, slot, cp)
	var gear: Variant = lv.get(&"valley_gear")
	if gear is ValleyGear:
		(gear as ValleyGear).open_find("earth_hoard|leaning_cairn", int(num("hoard_tier")))
	return EarthWays.word("hoard_found") % VoiceWords.money(cp)


# ------------------------------------------------------------------ his own

func _own(lv: Node, slot: int, id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _own_q47(lv, slot, id)
	ValleyLife.QE("earth_ways_cache._own", _qt)
	return _qr


func _own_q47(lv: Node, slot: int, id: int) -> Dictionary:
	for c: Dictionary in _caches(lv, slot):
		if int(c.id) == id:
			return c
	return {}


## The earth over a cache, half a metre round it.
func _own_pit(lv: Node, c: Dictionary) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = _own_pit_q47(lv, c)
	ValleyLife.QE("earth_ways_cache._own_pit", _qt)
	return _qr


func _own_pit_q47(lv: Node, c: Dictionary) -> Array[Vector3i]:
	var p := _cache_pos(c)
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(p, Vector3(1.0, 0.0, 0.0), -0.4, 0.4, 0.4, EarthWaysEarth.base_y(lv, p.x, p.z) + 0.25, p.y - 0.1))


## Coin and goods go into the hole at `at` and the earth over them. Whoever stands in it is set beside it first.
func bury(lv: Node, slot: int, at: Vector3, cp: int, goods: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = bury_q47(lv, slot, at, cp, goods)
	ValleyLife.QE("earth_ways_cache.bury", _qt)
	return _qr


func bury_q47(lv: Node, slot: int, at: Vector3, cp: int, goods: Dictionary) -> String:
	var list := _caches(lv, slot)
	if not at.is_finite() or list.size() >= int(num("own_max")) or (cp <= 0 and goods.is_empty()) \
			or EarthWaysEarth.dug_depth(lv, at.x, at.z) < num("own_depth_m") - 0.01:
		return ""
	var floor_y := EarthWaysEarth.base_y(lv, at.x, at.z) - EarthWaysEarth.dug_depth(lv, at.x, at.z)
	var cell := EarthWaysEarth.cell_of(Vector3(at.x, floor_y + 0.05, at.z))
	if not _lay_down(lv, slot, cell, cp, goods, 0):
		return ""
	_beside(lv, at)
	var cells := EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(at, Vector3(1.0, 0.0, 0.0), -1.6, 1.6, 1.6, EarthWaysEarth.base_y(lv, at.x, at.z) + 0.5, floor_y))
	cells.reverse()
	EarthWays.of(lv).close_ground(lv, cells, EarthWaysEarth.MAT_EARTH)
	return EarthWays.word("cache_buried")


## Coin and goods leave the pack for the place `cell`. `room` 1: it is a cellar, and nothing is put over them.
func _lay_down(lv: Node, slot: int, cell: Vector3i, cp: int, goods: Dictionary, room: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _lay_down_q47(lv, slot, cell, cp, goods, room)
	ValleyLife.QE("earth_ways_cache._lay_down", _qt)
	return _qr


func _lay_down_q47(lv: Node, slot: int, cell: Vector3i, cp: int, goods: Dictionary, room: int) -> bool:
	if cp > 0 and not EarthWays.pay(lv, slot, -cp):
		return false
	var fish := mini(ValleyLand.of(lv)._unsalted(slot), int(goods.get(FISH, 0)))
	var surf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces")
	for g: Variant in goods:
		surf.credit_goods(slot, StringName(String(g)), -int(goods[g]))
	EarthWays.pay(lv, slot, 0)
	var ss := EarthWays.state(lv).of_slot(slot)
	ss["cache_seq"] = int(ss.get("cache_seq", 0)) + 1
	var rec := {"id": int(ss["cache_seq"]), "x": cell.x, "y": cell.y, "z": cell.z, "cp": cp, "goods": goods.duplicate(), "tick": EarthWays.tick_of(lv)}
	if room == 1:
		rec["room"] = 1
	if fish > 0:
		rec["fish"] = fish                    # of the meat, what was caught and not salted away: it goes on ageing in his hands
	_caches(lv, slot).append(rec)
	return true


## Puts coin and goods by in the cellar he stands in.
func put_by(lv: Node, slot: int, at: Vector3, cp: int, goods: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = put_by_q47(lv, slot, at, cp, goods)
	ValleyLife.QE("earth_ways_cache.put_by", _qt)
	return _qr


func put_by_q47(lv: Node, slot: int, at: Vector3, cp: int, goods: Dictionary) -> String:
	if _caches(lv, slot).size() >= int(num("own_max")) or (cp <= 0 and goods.is_empty()) or EarthWays.of(lv).cellar.room_at(lv, at).is_empty():
		return ""
	if not _lay_down(lv, slot, EarthWaysEarth.cell_of(at + Vector3(0.0, 0.05, 0.0)), cp, goods, 1):
		return ""
	return EarthWays.word("cellar_put")


## Has the food in it gone bad? In a cellar it keeps; in a hole in the ground it has some days.
func spoilt(lv: Node, c: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = spoilt_q47(lv, c)
	ValleyLife.QE("earth_ways_cache.spoilt", _qt)
	return _qr


func spoilt_q47(lv: Node, c: Dictionary) -> bool:
	if int((c.goods as Dictionary).get(FISH, 0)) <= 0 or EarthWays.tick_of(lv) - int(c.tick) < int(num("hole_days") * 1440.0):
		return false
	return int(c.get("room", 0)) != 1 or not EarthWays.of(lv).cellar.stands(lv, c)


func what_words(c: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = what_words_q47(c)
	ValleyLife.QE("earth_ways_cache.what_words", _qt)
	return _qr


func what_words_q47(c: Dictionary) -> String:
	var parts: Array[String] = []
	if int(c.cp) > 0:
		parts.append(VoiceWords.money(int(c.cp)))
	for g: Variant in (c.goods as Dictionary):
		parts.append("%d %s" % [int(c.goods[g]), ValleySurfaces.display_name(StringName(String(g))).to_lower()])
	return ", ".join(parts)


func take(lv: Node, slot: int, id: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = take_q47(lv, slot, id)
	ValleyLife.QE("earth_ways_cache.take", _qt)
	return _qr


func take_q47(lv: Node, slot: int, id: int) -> String:
	var c := _own(lv, slot, id)
	if c.is_empty():
		return ""
	var pit := _own_pit(lv, c)
	var cellar := int(c.get("room", 0)) == 1 and EarthWays.of(lv).cellar.stands(lv, c)
	if not cellar and EarthWaysEarth.gone(lv, pit) < 0.6:
		var t := EarthWays.best_tool(lv, slot)
		if t == "":
			return EarthWays.word("cache_need")
		ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
		EarthWaysEarth.dig(lv, -1, pit, EarthWays.earth_tool(t))
		if EarthWaysEarth.gone(lv, pit) < 0.6:
			return EarthWays.word("hoard_dug_blind")
	var surf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces")
	var bad := spoilt(lv, c)
	if bad:
		(c.goods as Dictionary).erase(FISH)
	var words := what_words(c)
	var fish := mini(int(c.get("fish", 0)), int((c.goods as Dictionary).get(FISH, 0)))
	for g: Variant in (c.goods as Dictionary):
		surf.credit_goods(slot, StringName(String(g)), int(c.goods[g]) - (fish if String(g) == FISH else 0))
	EarthWays.pay(lv, slot, int(c.cp))
	ValleyLand.of(lv)._land_catch(slot, fish)
	_caches(lv, slot).erase(c)
	if bad:
		return EarthWays.word("cache_spoilt") + ("" if words == "" else " " + EarthWays.word("cache_taken") % words)
	return EarthWays.word("cache_taken") % words


func _beside(lv: Node, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_beside_q47(lv, at)
	ValleyLife.QE("earth_ways_cache._beside", _qt)


func _beside_q47(lv: Node, at: Vector3) -> void:
	var a := lv.get(&"player_actor") as Node3D
	if a == null or EarthWaysEarth.dug_depth(lv, a.global_position.x, a.global_position.z) < 0.2:
		return
	for k in 16:
		var ang := TAU * float(k) / 16.0
		var p := at + Vector3(cos(ang), 0.0, sin(ang)) * 2.4
		if EarthWaysEarth.dug_depth(lv, p.x, p.z) < 0.01 and bool((lv.get(&"world") as Object).call(&"is_walkable", Vector3(p.x, 0.0, p.z))):
			(lv.get(&"world") as Object).call(&"teleport_player", a, Vector3(p.x, EarthWaysEarth.ground_y(lv, p.x, p.z) + 0.1, p.z))
			return


func tick(lv: Node, _slot: int, _ew: EarthWays) -> void:
	var _qt := ValleyLife.QB()
	tick_q47(lv, _slot, _ew)
	ValleyLife.QE("earth_ways_cache.tick", _qt)


func tick_q47(lv: Node, _slot: int, _ew: EarthWays) -> void:
	if DisplayServer.get_name() == "headless" or (_props != null and is_instance_valid(_props)):
		return
	var h := hoard_pos(lv)
	if not h.is_finite():
		return
	_props = Node3D.new()
	_props.name = "EarthWaysCairn"
	lv.add_child(_props)
	var mi := AiVoxelModels.make("waycairn", true)
	if mi != null:
		mi.position = h
		mi.rotation.z = 0.16
		_props.add_child(mi)
