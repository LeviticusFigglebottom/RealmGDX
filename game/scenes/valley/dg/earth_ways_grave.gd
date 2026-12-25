class_name EarthWaysGrave
extends RefCounted
## The old burying ground. A man lies by it whom nobody has buried: a grave is dug for him (a real hole; one the player
## dug himself beside the body serves), he is laid in it, and his kin in the town hear who did it. The mounds beside him
## can be dug up: a crime (Desecrate, witnessed like any), what lay with the dead, and a curse of tongues: every day more
## people have heard of it (the town's own rumours and judgement), until what was taken is put back. The spade is bought
## from the box by the post. Places are found on open ground near a landmark, the same for a seed.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const KIN := 21
const LOOT := 22
const TELL := 23
const DEEP := 0.95                 # so much of the hole is out: a body can be laid in it

var _at: Dictionary = {}            # {spade, dead, mounds: [Vector3]} on this world
var _world := 0
var _props: Node3D = null
var _guarded: WeakRef = null           # the ValleyEarth that has our guard
var _lv: WeakRef = null


static func num(key: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num_q49(key)
	ValleyLife.QE("earth_ways_grave.num", _qt)
	return _qr


static func num_q49(key: String) -> float:
	return EarthWays.num("grave", key)


func places(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = places_q49(lv)
	ValleyLife.QE("earth_ways_grave.places", _qt)
	return _qr


func places_q49(lv: Node) -> Dictionary:
	var w: Object = lv.get(&"world")
	if _world == w.get_instance_id() and not _at.is_empty():
		return _at
	_world = w.get_instance_id()
	_at = {}
	var c := EarthWays.cfg("grave")
	var g := EarthWays.find_ground(lv, String(c.near), c.offset as Array, 3.0)
	if not g.is_finite():
		return {}
	var mounds: Array = []
	var gap := num("spacing_m")
	for i in int(num("mounds")):
		mounds.append(_on(lv, g + Vector3((float(i) - (num("mounds") - 1.0) * 0.5) * gap, 0.0, -2.2)))
	_at = {"spade": _on(lv, g), "dead": _on(lv, g + Vector3(0.0, 0.0, 3.6)), "mounds": mounds}
	return _at


func _on(lv: Node, p: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _on_q49(lv, p)
	ValleyLife.QE("earth_ways_grave._on", _qt)
	return _qr


func _on_q49(lv: Node, p: Vector3) -> Vector3:
	return Vector3(p.x, EarthWaysEarth.base_y(lv, p.x, p.z), p.z)


## The new grave lies beside the body.
func new_grave(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = new_grave_q49(lv)
	ValleyLife.QE("earth_ways_grave.new_grave", _qt)
	return _qr


func new_grave_q49(lv: Node) -> Vector3:
	return _on(lv, (places(lv).dead as Vector3) + Vector3(1.6, 0.0, 0.0))


func hole(lv: Node, at: Vector3) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = hole_q49(lv, at)
	ValleyLife.QE("earth_ways_grave.hole", _qt)
	return _qr


func hole_q49(lv: Node, at: Vector3) -> Array[Vector3i]:
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(at, Vector3(0.0, 0.0, 1.0), -num("long_m") * 0.5, num("long_m") * 0.5, num("wide_m") * 0.5, at.y + 0.5, at.y - num("deep_m")))


# ------------------------------------------------------------------ who he was

## His kin in the town: a grown resident, the same one for a seed. 0 before the town has people.
func kin(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = kin_q49(lv)
	ValleyLife.QE("earth_ways_grave.kin", _qt)
	return _qr


func kin_q49(lv: Node) -> int:
	var d := EarthWays.deeds(lv)
	if d == null:
		return 0
	var st: Object = d.ensure()
	var ids: Array = []
	for id: int in st.persons.keys():
		if st.is_player(id) or int(st.persons[id].flags) & PeopleEnums.P_OUTLAW != 0 or int(st.persons[id].flags) & PeopleEnums.P_ALIVE == 0:
			continue
		if String((st.extra[id] as Dictionary).get("age_band", "adult")) == "child" or st.token(int(st.persons[id].role)) == &"role.guard":
			continue
		var words := String(st.display_name(id)).split(" ", false)
		if words.size() < 2 or words[words.size() - 2] == "of":
			continue                                # a man called after a place has no family name to share
		ids.append(id)
	ids.sort()
	return int(ids[RealmRng.draw_int_range(EarthWays._seed(lv), EarthWays.DRAW_ENTITY + 900, EarthWays.STREAM, KIN, 0, 0, ids.size() - 1)]) if not ids.is_empty() else 0


func dead_name(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = dead_name_q49(lv)
	ValleyLife.QE("earth_ways_grave.dead_name", _qt)
	return _qr


func dead_name_q49(lv: Node) -> String:
	var given: Array = EarthWays.cfg("names").get("given", ["Wat"])  # l10n: ok (a name, when the list is empty)
	var g := String(given[RealmRng.draw_int_range(EarthWays._seed(lv), EarthWays.DRAW_ENTITY + 900, EarthWays.STREAM, KIN, 1, 0, given.size() - 1)])
	var k := kin(lv)
	var words := String(EarthWays.deeds(lv).store.display_name(k)).split(" ", false) if k != 0 else PackedStringArray()
	return "%s %s" % [g, words[words.size() - 1]] if words.size() > 1 else g


func _mound(lv: Node, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _mound_q49(lv, id)
	ValleyLife.QE("earth_ways_grave._mound", _qt)
	return _qr


func _mound_q49(lv: Node, id: String) -> Dictionary:
	var m := EarthWays.state(lv).part("mounds")
	if not (m.get(id) is Dictionary):
		m[id] = {"state": "whole", "by": -1, "cp": 0}
	return m[id]


func _dead(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _dead_q49(lv)
	ValleyLife.QE("earth_ways_grave._dead", _qt)
	return _qr


func _dead_q49(lv: Node) -> Dictionary:
	var d := EarthWays.state(lv).part("dead")
	if d.is_empty():
		d.merge({"state": "lying", "by": -1, "tick": 0, "told": 0})
	return d


func _mound_at(lv: Node, id: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _mound_at_q49(lv, id)
	ValleyLife.QE("earth_ways_grave._mound_at", _qt)
	return _qr


func _mound_at_q49(lv: Node, id: String) -> Vector3:
	return new_grave(lv) if id == "new" else ((places(lv).mounds as Array)[int(id)] as Vector3)


# ------------------------------------------------------------------ the key and the cards

func candidates(lv: Node, pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q49(lv, pos)
	ValleyLife.QE("earth_ways_grave.candidates", _qt)
	return _qr


func candidates_q49(lv: Node, pos: Vector3) -> Array:
	var pl := places(lv)
	if pl.is_empty() or Vector2((pl.spade as Vector3).x - pos.x, (pl.spade as Vector3).z - pos.z).length() > 14.0:
		return []
	var r := num("reach_m")
	var out: Array = [{"ref": "spade", "at": pl.spade, "reach": 1.8, "words": EarthWays.word("ground_prompt_spade")}]
	if String(_dead(lv).state) == "lying":
		out.append({"ref": "dead", "at": pl.dead, "reach": r, "words": EarthWays.word("dead_prompt")})
	else:
		out.append({"ref": "mound:new", "at": new_grave(lv), "reach": 1.8, "words": EarthWays.word("mound_prompt_new")})
	for i in (pl.mounds as Array).size():
		out.append({"ref": "mound:%d" % i, "at": pl.mounds[i], "reach": 1.8, "words": EarthWays.word("mound_prompt")})
	var near: Array = []
	for c: Dictionary in out:
		var a: Vector3 = c.at
		c["pos"] = Vector3(a.x, pos.y, a.z)
		if Vector2(a.x - pos.x, a.z - pos.z).length() <= float(c.reach):
			near.append(c)
	return near


func card(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_q49(lv, slot, ref)
	ValleyLife.QE("earth_ways_grave.card", _qt)
	return _qr


func card_q49(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var id := String(ref.get("ref", ""))
	var t := EarthWays.best_tool(lv, slot)
	var leave := {"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""}
	if id == "spade":
		var has := EarthWays.tool_item(EarthWays.ledger(lv), slot, "spade") != null
		var cp := int(num("spade_cp"))
		return {"title": EarthWays.word("ground_title"), "subtitle": EarthWays.word("ground_sub"), "body": EarthWays.word("ground_body"),
			"facts": [{"k": ScreenWords.w("valley.road_encounters.your_purse"), "v": VoiceWords.money(EarthWays.purse(lv, slot))}],
			"choices": [{"id": "buy", "text": EarthWays.word("ground_spade") % VoiceWords.money(cp), "enabled": not has and EarthWays.purse(lv, slot) >= cp,
				"hint": EarthWays.word("ground_spade_have") if has else ""}, leave]}
	if id == "dead":
		if String(_dead(lv).state) != "lying":
			return {}
		var deep := EarthWaysEarth.gone(lv, hole(lv, new_grave(lv)))
		var rows: Array = []
		if deep < 0.95:
			rows.append({"id": "dig", "text": EarthWays.word("dead_dig"), "enabled": t != "", "hint": "" if t != "" else EarthWays.word("dead_need")})
		rows.append({"id": "lay", "text": EarthWays.word("dead_lay"), "enabled": deep >= 0.95, "hint": EarthWays.word("dead_lay_hint" if deep >= 0.95 else "dead_lay_shallow")})
		rows.append({"id": "look", "text": EarthWays.word("dead_look"), "enabled": true, "hint": EarthWays.word("dead_look_hint")})
		rows.append(leave)
		return {"title": EarthWays.word("dead_title"), "subtitle": EarthWays.word("dead_sub"), "body": EarthWays.word("dead_body") % dead_name(lv), "choices": rows}
	var mid := id.trim_prefix("mound:")
	var m := _mound(lv, mid)
	var open := String(m.state) == "open"
	var rows2: Array = []
	if open:
		var enough := EarthWays.purse(lv, slot) >= int(m.cp)
		rows2.append({"id": "mend", "text": EarthWays.word("mound_mend"), "enabled": enough and t != "",
			"hint": (EarthWays.word("mound_mend_hint") if enough else EarthWays.word("mound_mend_short")) % VoiceWords.money(int(m.cp))})
	elif String(m.state) == "whole":
		rows2.append({"id": "rob", "text": EarthWays.word("mound_rob"), "enabled": t != "", "hint": EarthWays.word("mound_rob_hint") if t != "" else EarthWays.word("dead_need")})
	rows2.append(leave)
	return {"title": EarthWays.word("mound_title"), "subtitle": dead_name(lv) if mid == "new" else EarthWays.word("ground_title"),
		"body": EarthWays.word("mound_body_open" if open else "mound_body"), "choices": rows2}


func choose(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q49(lv, slot, ref, id)
	ValleyLife.QE("earth_ways_grave.choose", _qt)
	return _qr


func choose_q49(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var what := String(ref.get("ref", ""))
	match id:
		"buy":
			if EarthWays.tool_item(EarthWays.ledger(lv), slot, "spade") != null or not EarthWays.pay(lv, slot, -int(num("spade_cp"))):
				return {"line": ""}
			if not EarthWays.give_thing(lv, slot, "spade"):
				EarthWays.pay(lv, slot, int(num("spade_cp")))
				return {"line": ""}
			return {"line": EarthWays.word("ground_spade_took")}
		"dig":
			return {"line": dig_spell(lv, slot)}
		"lay":
			return {"line": lay(lv, slot), "close": true}
		"look":
			var ss := EarthWays.state(lv).of_slot(slot)
			var again := int(ss.get("clue", 0)) == 1
			ss["clue"] = 1
			if not again:
				EarthWays.journal(lv, slot, EarthWays.word("hoard_title"), EarthWays.word("dead_paper"))
			return {"line": EarthWays.word("dead_paper_again" if again else "dead_paper")}
		"rob":
			return {"line": rob(lv, slot, what.trim_prefix("mound:"))}
		"mend":
			return {"line": mend(lv, slot, what.trim_prefix("mound:"))}
	return {}


# ------------------------------------------------------------------ the work

## `at`: another grave than the wayside's (ValleyHamletFallen).
func dig_spell(lv: Node, slot: int, at := Vector3.INF) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = dig_spell_q49(lv, slot, at)
	ValleyLife.QE("earth_ways_grave.dig_spell", _qt)
	return _qr


func dig_spell_q49(lv: Node, slot: int, at := Vector3.INF) -> String:
	var t := EarthWays.best_tool(lv, slot)
	if t == "":
		return EarthWays.word("dead_need")
	var cells := hole(lv, at if at.is_finite() else new_grave(lv))
	ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
	var left: Array[Vector3i] = []
	for c: Vector3i in cells:
		if EarthWaysEarth.solid(lv, c):
			left.append(c)
	EarthWaysEarth.dig(lv, -1, left.slice(0, ceili(float(cells.size()) / maxf(1.0, num("spells")))), EarthWays.earth_tool(t))
	return EarthWays.word("dead_dug")


func lay(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = lay_q49(lv, slot)
	ValleyLife.QE("earth_ways_grave.lay", _qt)
	return _qr


func lay_q49(lv: Node, slot: int) -> String:
	var d := _dead(lv)
	var at := new_grave(lv)
	if String(d.state) != "lying" or EarthWaysEarth.gone(lv, hole(lv, at)) < DEEP:
		return EarthWays.word("dead_lay_shallow")
	close_grave(lv, slot, at)
	d["state"] = "buried"
	d["by"] = slot
	d["tick"] = EarthWays.tick_of(lv)
	var k := kin(lv)
	return EarthWays.word("dead_laid") % (String(EarthWays.deeds(lv).store.first_name(k)) if k != 0 else ScreenWords.w("valley.upland.somebody"))


## The earth goes back over whoever lies in it; `slot` is who did it, -1 others than a player.
func close_grave(lv: Node, slot: int, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	close_grave_q49(lv, slot, at)
	ValleyLife.QE("earth_ways_grave.close_grave", _qt)


func close_grave_q49(lv: Node, slot: int, at: Vector3) -> void:
	_step_back(lv, at)
	EarthWays.of(lv).close_ground(lv, hole(lv, at), EarthWaysEarth.MAT_EARTH)
	if slot >= 0:
		EarthWays.deeds(lv).record(slot, &"Consecrate", {"pos": at, "observers": EarthWays.observers(lv), "los": EarthWays.sight(lv), "magnitude": 0.7, "subkind": "burial"})


## A crime, and what lay with the dead. `id`: a mound, or "new" (the man the player buried: his kin's to forgive).
func rob(lv: Node, slot: int, id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = rob_q49(lv, slot, id)
	ValleyLife.QE("earth_ways_grave.rob", _qt)
	return _qr


func rob_q49(lv: Node, slot: int, id: String) -> String:
	var t := EarthWays.best_tool(lv, slot)
	var m := _mound(lv, id)
	if t == "" or String(m.state) != "whole":
		return EarthWays.word("dead_need") if t == "" else ""
	var at := _mound_at(lv, id)
	var obs := EarthWays.observers(lv)             # who is about when he begins
	EarthWaysEarth.dig(lv, -1, hole(lv, at), EarthWays.earth_tool(t))
	var rec: Dictionary = EarthWays.deeds(lv).record(slot, &"Desecrate", {"pos": at, "observers": obs, "los": EarthWays.sight(lv), "magnitude": 1.0,
		"subkind": "grave", "victim": kin(lv) if id == "new" else 0})
	ValleyLawLife.pass_minutes(lv, int(num("rob_min")))
	var lr: Array = EarthWays.cfg("grave").loot_cp
	var cp := EarthWays.draw_int(lv, slot, LOOT, int(lr[0]), int(lr[1]))
	m["state"] = "open"
	m["by"] = slot
	m["cp"] = cp
	EarthWays.pay(lv, slot, cp)
	EarthWays.state(lv).of_slot(slot)["curse"] = {"left": int(num("curse_days")), "day": EarthWays.tick_of(lv) / 1440, "id": id, "ev": int(rec.get("event", 0))}
	return EarthWays.word("mound_robbed") % VoiceWords.money(cp)


## What was taken goes back, and the talk with it.
func mend(lv: Node, slot: int, id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = mend_q49(lv, slot, id)
	ValleyLife.QE("earth_ways_grave.mend", _qt)
	return _qr


func mend_q49(lv: Node, slot: int, id: String) -> String:
	var m := _mound(lv, id)
	if String(m.state) != "open" or EarthWays.best_tool(lv, slot) == "":
		return ""
	if not EarthWays.pay(lv, slot, -int(m.cp)):
		return EarthWays.word("mound_mend_short") % VoiceWords.money(int(m.cp))
	var at := _mound_at(lv, id)
	_step_back(lv, at)
	EarthWays.of(lv).close_ground(lv, hole(lv, at), EarthWaysEarth.MAT_EARTH)
	ValleyLawLife.pass_minutes(lv, int(num("rob_min")))
	m["state"] = "mended"
	m["cp"] = 0
	var ss := EarthWays.state(lv).of_slot(slot)
	if String((ss.get("curse", {}) as Dictionary).get("id", "")) == id:
		ss["curse"] = {}
	EarthWays.of(lv).say(lv, EarthWays.word("curse_lifted"), slot)
	return EarthWays.word("mound_mended")


## Nobody is closed into a grave: whoever stands over it is set beside it first.
func _step_back(lv: Node, at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	_step_back_q49(lv, at)
	ValleyLife.QE("earth_ways_grave._step_back", _qt)


func _step_back_q49(lv: Node, at: Vector3) -> void:
	var a := lv.get(&"player_actor") as Node3D
	if a == null or Vector2(a.global_position.x - at.x, a.global_position.z - at.z).length() > num("long_m") * 0.5 + 0.5:
		return
	var p := at + Vector3(-(num("wide_m") * 0.5 + 1.0), 0.0, 0.0)
	(lv.get(&"world") as Object).call(&"teleport_player", a, Vector3(p.x, EarthWaysEarth.ground_y(lv, p.x, p.z) + 0.1, p.z))


# ------------------------------------------------------------------ the days after

func tick(lv: Node, slot: int, ew: EarthWays) -> void:
	var _qt := ValleyLife.QB()
	tick_q49(lv, slot, ew)
	ValleyLife.QE("earth_ways_grave.tick", _qt)


func tick_q49(lv: Node, slot: int, ew: EarthWays) -> void:
	_draw_props(lv)
	var e := EarthWaysEarth.node(lv)
	if e != null and (_guarded == null or _guarded.get_ref() != e):
		_guarded = weakref(e)
		_lv = weakref(lv)
		e.call(&"add_guard", &"earth_ways", guard)
	var st := EarthWays.state(lv)
	var now := EarthWays.tick_of(lv)
	var d := st.part("dead")
	if String(d.get("state", "")) == "buried" and int(d.get("told", 0)) == 0 and now >= int(d.get("tick", 0)) + 360:
		d["told"] = 1
		_tell_kin(lv, int(d.by), ew)
	var curse: Dictionary = st.of_slot(slot).get("curse", {})
	if not curse.is_empty() and now / 1440 > int(curse.day):
		curse["day"] = now / 1440
		curse["left"] = int(curse.left) - 1
		spread(lv, slot, int(curse.get("ev", 0)))
		if int(curse.left) <= 0:
			st.of_slot(slot)["curse"] = {}
			ew.say(lv, EarthWays.word("curse_over"), slot)
		else:
			ew.say(lv, EarthWays.word("curse_day"), slot)


## ValleyEarth's guard: a stray stroke opens no grave. Whoever means to, does it by the card, and answers for it.
func guard(slot: int, c: Vector3i) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = guard_q49(slot, c)
	ValleyLife.QE("earth_ways_grave.guard", _qt)
	return _qr


func guard_q49(slot: int, c: Vector3i) -> Dictionary:
	var lv := _lv.get_ref() as Node if _lv != null else null
	if slot < 0 or lv == null or not is_instance_valid(lv) or places(lv).is_empty():
		return {}
	var p := EarthWaysEarth.centre_of(c)
	var ids: Array[String] = []
	for i in (places(lv).mounds as Array).size():
		ids.append(str(i))
	if String(_dead(lv).state) == "buried":
		ids.append("new")
	for id: String in ids:
		var at := _mound_at(lv, id)
		if absf(p.x - at.x) <= num("wide_m") * 0.5 + 0.25 and absf(p.z - at.z) <= num("long_m") * 0.5 + 0.25 and String(_mound(lv, id).state) != "open":
			return {"ok": false, "reason": EarthWays.word("mound_guard"), "deed": &""}
	return {}


func _tell_kin(lv: Node, by: int, ew: EarthWays) -> void:
	var _qt := ValleyLife.QB()
	_tell_kin_q49(lv, by, ew)
	ValleyLife.QE("earth_ways_grave._tell_kin", _qt)


func _tell_kin_q49(lv: Node, by: int, ew: EarthWays) -> void:
	var dd := EarthWays.deeds(lv)
	var k := kin(lv)
	var pid := dd.person_of(by)
	if k == 0 or pid == 0:
		return
	var s: Object = dd.store
	var ev: int = s.emit_event(&"Burial", [[pid, PeopleEnums.R_AGENT], [k, PeopleEnums.R_BENEFICIARY]], int(s.venue), PeopleEnums.FX_ONE, &"burial")
	s.add_info(k, ev, 1, 220, 0, 0, 220)
	s.nudge_rel(k, pid, int(num("kin_opinion")), 40)
	ew.say(lv, EarthWays.word("dead_kin") % [s.first_name(k), dead_name(lv)], by)


## The curse of tongues: more people have heard, by the town's own rumours and judged as each judges.
func spread(lv: Node, slot: int, ev: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = spread_q49(lv, slot, ev)
	ValleyLife.QE("earth_ways_grave.spread", _qt)
	return _qr


func spread_q49(lv: Node, slot: int, ev: int) -> int:
	var s: Object = EarthWays.deeds(lv).ensure()
	if ev == 0 or not s.events.has(ev):
		return 0
	var ids: Array = []
	for id: int in s.persons.keys():
		if not s.is_player(id) and int(s.persons[id].flags) & PeopleEnums.P_ALIVE != 0 and (s.info_row(id, ev) as Dictionary).is_empty():
			ids.append(id)
	ids.sort()
	var n := 0
	for i in int(num("curse_tellers")):
		if ids.is_empty():
			break
		var j := EarthWays.draw_int(lv, slot, TELL, 0, ids.size() - 1)
		if s.add_info(int(ids[j]), ev, 2, 160, 0, 0, 200):
			n += 1
		ids.remove_at(j)
	return n


# ------------------------------------------------------------------ what is drawn (with a display only)

func _draw_props(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_draw_props_q49(lv)
	ValleyLife.QE("earth_ways_grave._draw_props", _qt)


func _draw_props_q49(lv: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var pl := places(lv)
	if pl.is_empty():
		return
	if _props == null or not is_instance_valid(_props):
		_props = Node3D.new()
		_props.name = "EarthWaysGraves"
		lv.add_child(_props)
		for i in (pl.mounds as Array).size():
			_model("waycairn", (pl.mounds[i] as Vector3) + Vector3(0.0, 0.0, -1.3), 0.55, "Stone%d" % i, 0.4 * i)  # l10n: ok (a node's name)
		_model("hoe", (pl.spade as Vector3), 1.0, "Spade", 0.3)  # l10n: ok (a node's name)
		_model("bedroll", (pl.dead as Vector3), 1.0, "Dead", PI * 0.5)  # l10n: ok (a node's name)
	var body := _props.get_node_or_null(^"Dead") as Node3D
	if body != null:
		body.visible = String(_dead(lv).state) == "lying"


func _model(model: String, at: Vector3, scale_v: float, nm: String, yaw: float) -> void:
	var _qt := ValleyLife.QB()
	_model_q49(model, at, scale_v, nm, yaw)
	ValleyLife.QE("earth_ways_grave._model", _qt)


func _model_q49(model: String, at: Vector3, scale_v: float, nm: String, yaw: float) -> void:
	var mi := AiVoxelModels.make(model, true)
	if mi == null:
		return
	mi.name = nm
	mi.position = at
	mi.scale = Vector3.ONE * scale_v
	mi.rotation.y = yaw
	_props.add_child(mi)
