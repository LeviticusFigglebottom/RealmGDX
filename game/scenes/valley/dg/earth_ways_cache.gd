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
	var zzt := Time.get_ticks_usec()
	return EarthWays.num("cache", key)


func hoard_pos(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var w: Object = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd hoard_pos:25")
	if _world != w.get_instance_id():
		_world = w.get_instance_id()
		var c := EarthWays.cfg("cache")
		_hoard = EarthWays.find_ground(lv, String(c.near), c.offset as Array, 1.5)
		if _hoard.is_finite():
			_hoard.y = EarthWaysEarth.base_y(lv, _hoard.x, _hoard.z)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd hoard_pos:31")
	return _hoard


func _pit(lv: Node, at: Vector3, half: float, deep: float) -> Array[Vector3i]:
	var zzt := Time.get_ticks_usec()
	var p := Vector3(at.x, EarthWaysEarth.base_y(lv, at.x, at.z), at.z)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _pit:36")
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(p, Vector3(1.0, 0.0, 0.0), -half, half, half, p.y + 0.5, p.y - deep))


## The chest lies a step beside the cairn.
func hoard_pit(lv: Node) -> Array[Vector3i]:
	var zzt := Time.get_ticks_usec()
	return _pit(lv, hoard_pos(lv) + Vector3(1.4, 0.0, 0.0), num("half_m"), num("deep_m"))


func _caches(lv: Node, slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var ss := EarthWays.state(lv).of_slot(slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _caches:46")
	if not (ss.get("caches") is Array):
		ss["caches"] = []
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _caches:48")
	return ss["caches"]


func _cache_pos(c: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return EarthWaysEarth.centre_of(Vector3i(int(c.x), int(c.y), int(c.z)))


func ew_changes(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return EarthWays.of(lv).ditch.changes() + EarthWays.state(lv).load_seq * 1000000


## The hole the player stands at (before him, or at his feet): its deepest point near by, or INF.
func hole_at(lv: Node, pos: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if EarthWaysEarth.node(lv) == null:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd hole_at:63")
	var best := Vector3.INF
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd hole_at:64")
	var bd := num("own_depth_m") - 0.01
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd hole_at:65")
	var r := num("own_reach_m")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd hole_at:66")
	var n := ceili(r / EarthWaysEarth.CELL_M)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd hole_at:67")
	for i in range(-n, n + 1):
		for j in range(-n, n + 1):
			var o := Vector2(float(i), float(j)) * EarthWaysEarth.CELL_M
			if o.length() > r:
				continue
			var d := EarthWaysEarth.dug_depth(lv, pos.x + o.x, pos.z + o.y)
			if d > bd:
				bd = d
				best = Vector3(pos.x + o.x, pos.y, pos.z + o.y)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd hole_at:76")
	return best


# ------------------------------------------------------------------ the key and the cards

func candidates(lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var slot := EarthWays.slot_of(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd candidates:83")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd candidates:84")
	for c: Dictionary in _caches(lv, slot):
		if int(c.get("room", 0)) == 1 and EarthWays.of(lv).cellar.stands(lv, c):
			continue                       # it lies in a cellar, which has its own card
		var p := _cache_pos(c)
		if Vector2(p.x - pos.x, p.z - pos.z).length() <= num("reach_m"):
			out.append({"ref": "own:%d" % int(c.id), "pos": Vector3(p.x, pos.y, p.z), "reach": num("reach_m"), "words": EarthWays.word("cache_prompt_own")})
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd candidates:90")
	var h := hoard_pos(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd candidates:91")
	if h.is_finite() and Vector2(h.x - pos.x, h.z - pos.z).length() <= num("reach_m"):
		out.append({"ref": "hoard", "pos": Vector3(h.x, pos.y, h.z), "reach": num("reach_m"), "words": EarthWays.word("hoard_prompt")})
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd candidates:93")
	if out.is_empty() and not _others_ground(lv, pos) and EarthWays.of(lv).cellar.room_at(lv, pos).is_empty():
		var k := [Vector2i(floori(pos.x * 4.0), floori(pos.z * 4.0)), ew_changes(lv)]      # asked every frame: looked at again when he or the ground has moved
		if k != _hole_key:
			_hole_key = k
			_hole_seen = hole_at(lv, pos)
		var at := _hole_seen
		if at.is_finite():
			out.append({"ref": "hole", "pos": at, "reach": num("own_reach_m") + 0.3, "words": EarthWays.word("cache_prompt"), "at": at, "bias_deg": -InteractPick.PRIORITY_DEG})
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd candidates:101")
	return out


## The holes the other ways speak for: the burying ground, the lock-up, the sap.
func _others_ground(lv: Node, pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	var ew := EarthWays.of(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _others_ground:107")
	var pts: Array = []
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _others_ground:108")
	var g := ew.grave.places(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _others_ground:109")
	if not g.is_empty():
		pts.append([g.spade, 8.0])
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _others_ground:111")
	var c := ew.cell.line_of(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _others_ground:112")
	if not c.is_empty():
		pts.append([c.at, 4.0])
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _others_ground:114")
	if not EarthWaysSiege.rec(lv.get(&"session")).is_empty():
		pts.append([ew.siege.run_at(lv, ew.siege.sap_run()).at, 6.0])
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _others_ground:116")
	for q: Array in pts:
		if Vector2((q[0] as Vector3).x - pos.x, (q[0] as Vector3).z - pos.z).length() < float(q[1]):
			return true
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _others_ground:119")
	return false


func _goods(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _goods:124")
	var surf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _goods:125")
	var inv: Dictionary = surf.player_state(slot).get("inventory", {})
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _goods:126")
	for g: Variant in inv:
		if int(inv[g]) > 0:
			out[String(g)] = int(inv[g])
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _goods:129")
	return out


static func _count(d: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _count:134")
	for k: Variant in d:
		n += int(d[k])
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _count:136")
	return n


func card(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var id := String(ref.get("ref", ""))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:141")
	var t := EarthWays.best_tool(lv, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:142")
	var leave := {"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:143")
	if id == "hoard":
		var h := EarthWays.state(lv).part("hoard")
		if int(h.get("taken", 0)) == 1:
			return {"title": EarthWays.word("hoard_title"), "subtitle": EarthWays.word("hoard_sub"), "body": EarthWays.word("hoard_done"), "choices": [leave]}
		var clear := EarthWaysEarth.gone(lv, hoard_pit(lv)) >= 0.95
		var row := {"id": "open", "text": EarthWays.word("hoard_open"), "enabled": true, "hint": ""} if clear \
			else {"id": "dig", "text": EarthWays.word("hoard_dig"), "enabled": t != "", "hint": "" if t != "" else EarthWays.word("hoard_need")}
		return {"title": EarthWays.word("hoard_title"), "subtitle": EarthWays.word("hoard_sub"),
			"body": EarthWays.word("hoard_body_known" if int(EarthWays.state(lv).of_slot(slot).get("clue", 0)) == 1 else "hoard_body"), "choices": [row, leave]}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:152")
	if id.begins_with("own:"):
		var c := _own(lv, slot, int(id.trim_prefix("own:")))
		if c.is_empty():
			return {}
		var bare := EarthWaysEarth.gone(lv, _own_pit(lv, c)) >= 0.6
		return {"title": EarthWays.word("cache_title_own"), "subtitle": "", "body": EarthWays.word("cache_body_own"),
			"choices": [{"id": "take", "text": EarthWays.word("cache_take"), "enabled": t != "" or bare, "hint": "" if t != "" or bare else EarthWays.word("cache_need")}, leave]}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:159")
	var purse := EarthWays.purse(lv, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:160")
	var goods := _count(_goods(lv, slot))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:161")
	var room := _caches(lv, slot).size() < int(num("own_max"))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:162")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:163")
	for v: Variant in EarthWays.cfg("cache").coins:
		if purse > int(v):
			rows.append({"id": "coin:%d" % int(v), "text": EarthWays.word("cache_put") % VoiceWords.money(int(v)), "enabled": room, "hint": EarthWays.word("cache_put_hint" if room else "cache_many")})
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:166")
	if purse > 0:
		rows.append({"id": "coin:%d" % purse, "text": EarthWays.word("cache_put") % VoiceWords.money(purse), "enabled": room, "hint": EarthWays.word("cache_put_hint" if room else "cache_many")})
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:168")
	if goods > 0:
		rows.append({"id": "goods", "text": EarthWays.word("cache_put_goods") % goods, "enabled": room, "hint": EarthWays.word("cache_put_hint" if room else "cache_many")})
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:170")
	rows.append(leave)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd card:171")
	return {"title": EarthWays.word("cache_title"), "subtitle": "", "body": EarthWays.word("cache_body"),
		"facts": [{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(purse)}], "choices": rows}


func choose(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if id == "dig":
		return {"line": dig_spell(lv, slot)}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd choose:178")
	if id == "open":
		return {"line": open_hoard(lv, slot), "close": true}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd choose:180")
	if id == "take":
		return {"line": take(lv, slot, int(String(ref.ref).trim_prefix("own:"))), "close": true}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd choose:182")
	if id == "goods" or id.begins_with("coin:"):
		return {"line": bury(lv, slot, ref.get("at", Vector3.INF) as Vector3, 0 if id == "goods" else int(id.trim_prefix("coin:")), _goods(lv, slot) if id == "goods" else {}), "close": true}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd choose:184")
	return {}


# ------------------------------------------------------------------ the buried chest

func dig_spell(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var t := EarthWays.best_tool(lv, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd dig_spell:191")
	if t == "":
		return EarthWays.word("hoard_need")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd dig_spell:193")
	ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd dig_spell:194")
	var cells := hoard_pit(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd dig_spell:195")
	var left: Array[Vector3i] = []
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd dig_spell:196")
	for c: Vector3i in cells:
		if EarthWaysEarth.solid(lv, c):
			left.append(c)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd dig_spell:199")
	EarthWaysEarth.dig(lv, -1, left.slice(0, ceili(cells.size() / 2.0)), EarthWays.earth_tool(t))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd dig_spell:200")
	if EarthWaysEarth.gone(lv, cells) >= 0.95:
		return EarthWays.word("hoard_hit")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd dig_spell:202")
	return EarthWays.word("hoard_dug" if int(EarthWays.state(lv).of_slot(slot).get("clue", 0)) == 1 else "hoard_dug_blind")


func open_hoard(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var h := EarthWays.state(lv).part("hoard")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:207")
	if int(h.get("taken", 0)) == 1 or EarthWaysEarth.gone(lv, hoard_pit(lv)) < 0.95:
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:209")
	h["taken"] = 1
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:210")
	h["by"] = slot
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:211")
	var r: Array = EarthWays.cfg("cache").hoard_cp
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:212")
	var cp := EarthWays.draw_int(lv, slot, COIN, int(r[0]), int(r[1]))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:213")
	EarthWays.pay(lv, slot, cp)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:214")
	var gear: Variant = lv.get(&"valley_gear")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:215")
	if gear is ValleyGear:
		(gear as ValleyGear).open_find("earth_hoard|leaning_cairn", int(num("hoard_tier")))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd open_hoard:217")
	return EarthWays.word("hoard_found") % VoiceWords.money(cp)


# ------------------------------------------------------------------ his own

func _own(lv: Node, slot: int, id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for c: Dictionary in _caches(lv, slot):
		if int(c.id) == id:
			return c
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _own:226")
	return {}


## The earth over a cache, half a metre round it.
func _own_pit(lv: Node, c: Dictionary) -> Array[Vector3i]:
	var zzt := Time.get_ticks_usec()
	var p := _cache_pos(c)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _own_pit:232")
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(p, Vector3(1.0, 0.0, 0.0), -0.4, 0.4, 0.4, EarthWaysEarth.base_y(lv, p.x, p.z) + 0.25, p.y - 0.1))


## Coin and goods go into the hole at `at` and the earth over them. Whoever stands in it is set beside it first.
func bury(lv: Node, slot: int, at: Vector3, cp: int, goods: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var list := _caches(lv, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:238")
	if not at.is_finite() or list.size() >= int(num("own_max")) or (cp <= 0 and goods.is_empty()) \
			or EarthWaysEarth.dug_depth(lv, at.x, at.z) < num("own_depth_m") - 0.01:
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:241")
	var floor_y := EarthWaysEarth.base_y(lv, at.x, at.z) - EarthWaysEarth.dug_depth(lv, at.x, at.z)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:242")
	var cell := EarthWaysEarth.cell_of(Vector3(at.x, floor_y + 0.05, at.z))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:243")
	if not _lay_down(lv, slot, cell, cp, goods, 0):
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:245")
	_beside(lv, at)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:246")
	var cells := EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(at, Vector3(1.0, 0.0, 0.0), -1.6, 1.6, 1.6, EarthWaysEarth.base_y(lv, at.x, at.z) + 0.5, floor_y))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:247")
	cells.reverse()
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:248")
	EarthWays.of(lv).close_ground(lv, cells, EarthWaysEarth.MAT_EARTH)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd bury:249")
	return EarthWays.word("cache_buried")


## Coin and goods leave the pack for the place `cell`. `room` 1: it is a cellar, and nothing is put over them.
func _lay_down(lv: Node, slot: int, cell: Vector3i, cp: int, goods: Dictionary, room: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if cp > 0 and not EarthWays.pay(lv, slot, -cp):
		return false
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:256")
	var fish := mini(ValleyLand.of(lv)._unsalted(slot), int(goods.get(FISH, 0)))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:257")
	var surf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:258")
	for g: Variant in goods:
		surf.credit_goods(slot, StringName(String(g)), -int(goods[g]))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:260")
	EarthWays.pay(lv, slot, 0)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:261")
	var ss := EarthWays.state(lv).of_slot(slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:262")
	ss["cache_seq"] = int(ss.get("cache_seq", 0)) + 1
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:263")
	var rec := {"id": int(ss["cache_seq"]), "x": cell.x, "y": cell.y, "z": cell.z, "cp": cp, "goods": goods.duplicate(), "tick": EarthWays.tick_of(lv)}
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:264")
	if room == 1:
		rec["room"] = 1
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:266")
	if fish > 0:
		rec["fish"] = fish                    # of the meat, what was caught and not salted away: it goes on ageing in his hands
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:268")
	_caches(lv, slot).append(rec)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _lay_down:269")
	return true


## Puts coin and goods by in the cellar he stands in.
func put_by(lv: Node, slot: int, at: Vector3, cp: int, goods: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if _caches(lv, slot).size() >= int(num("own_max")) or (cp <= 0 and goods.is_empty()) or EarthWays.of(lv).cellar.room_at(lv, at).is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd put_by:276")
	if not _lay_down(lv, slot, EarthWaysEarth.cell_of(at + Vector3(0.0, 0.05, 0.0)), cp, goods, 1):
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd put_by:278")
	return EarthWays.word("cellar_put")


## Has the food in it gone bad? In a cellar it keeps; in a hole in the ground it has some days.
func spoilt(lv: Node, c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	if int((c.goods as Dictionary).get(FISH, 0)) <= 0 or EarthWays.tick_of(lv) - int(c.tick) < int(num("hole_days") * 1440.0):
		return false
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd spoilt:285")
	return int(c.get("room", 0)) != 1 or not EarthWays.of(lv).cellar.stands(lv, c)


func what_words(c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var parts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd what_words:290")
	if int(c.cp) > 0:
		parts.append(VoiceWords.money(int(c.cp)))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd what_words:292")
	for g: Variant in (c.goods as Dictionary):
		parts.append("%d %s" % [int(c.goods[g]), ValleySurfaces.display_name(StringName(String(g))).to_lower()])
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd what_words:294")
	return ", ".join(parts)


func take(lv: Node, slot: int, id: int) -> String:
	var zzt := Time.get_ticks_usec()
	var c := _own(lv, slot, id)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:299")
	if c.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:301")
	var pit := _own_pit(lv, c)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:302")
	var cellar := int(c.get("room", 0)) == 1 and EarthWays.of(lv).cellar.stands(lv, c)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:303")
	if not cellar and EarthWaysEarth.gone(lv, pit) < 0.6:
		var t := EarthWays.best_tool(lv, slot)
		if t == "":
			return EarthWays.word("cache_need")
		ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
		EarthWaysEarth.dig(lv, -1, pit, EarthWays.earth_tool(t))
		if EarthWaysEarth.gone(lv, pit) < 0.6:
			return EarthWays.word("hoard_dug_blind")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:311")
	var surf: ValleySurfaces = (lv.get(&"session") as Object).get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:312")
	var bad := spoilt(lv, c)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:313")
	if bad:
		(c.goods as Dictionary).erase(FISH)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:315")
	var words := what_words(c)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:316")
	var fish := mini(int(c.get("fish", 0)), int((c.goods as Dictionary).get(FISH, 0)))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:317")
	for g: Variant in (c.goods as Dictionary):
		surf.credit_goods(slot, StringName(String(g)), int(c.goods[g]) - (fish if String(g) == FISH else 0))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:319")
	EarthWays.pay(lv, slot, int(c.cp))
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:320")
	ValleyLand.of(lv)._land_catch(slot, fish)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:321")
	_caches(lv, slot).erase(c)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:322")
	if bad:
		return EarthWays.word("cache_spoilt") + ("" if words == "" else " " + EarthWays.word("cache_taken") % words)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd take:324")
	return EarthWays.word("cache_taken") % words


func _beside(lv: Node, at: Vector3) -> void:
	var zzt := Time.get_ticks_usec()
	var a := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _beside:329")
	if a == null or EarthWaysEarth.dug_depth(lv, a.global_position.x, a.global_position.z) < 0.2:
		return
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd _beside:331")
	for k in 16:
		var ang := TAU * float(k) / 16.0
		var p := at + Vector3(cos(ang), 0.0, sin(ang)) * 2.4
		if EarthWaysEarth.dug_depth(lv, p.x, p.z) < 0.01 and bool((lv.get(&"world") as Object).call(&"is_walkable", Vector3(p.x, 0.0, p.z))):
			(lv.get(&"world") as Object).call(&"teleport_player", a, Vector3(p.x, EarthWaysEarth.ground_y(lv, p.x, p.z) + 0.1, p.z))
			return


func tick(lv: Node, _slot: int, _ew: EarthWays) -> void:
	var zzt := Time.get_ticks_usec()
	if DisplayServer.get_name() == "headless" or (_props != null and is_instance_valid(_props)):
		return
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd tick:342")
	var h := hoard_pos(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd tick:343")
	if not h.is_finite():
		return
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd tick:345")
	_props = Node3D.new()
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd tick:346")
	_props.name = "EarthWaysCairn"
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd tick:347")
	lv.add_child(_props)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd tick:348")
	var mi := AiVoxelModels.make("waycairn", true)
	zzt = LoadTrace.zz(zzt, "earth_ways_cache.gd tick:349")
	if mi != null:
		mi.position = h
		mi.rotation.z = 0.16
		_props.add_child(mi)
