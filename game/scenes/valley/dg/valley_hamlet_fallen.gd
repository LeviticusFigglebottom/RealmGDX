class_name ValleyHamletFallen
extends RefCounted
## Lane DG perils: who died in a raid of the place (docs/cloud/dg/HAMLET.md "The dead of a raid"). The Chronicle takes
## one grown member out of a household and says so (EK_PLACE_RAIDED, payload1); which one is read by comparing the
## households before and after. They lie where they fell while the raiders are there, then under a cloak behind the houses,
## beside the ground for a grave. A part of the ways (EarthWays), and its grave is the ways' own (EarthWaysGrave): a spade
## and two spells, or his own strokes; he lays them in it and closes it. If he does not, the others do on the next day.
## A row of the place's record each ("fallen", ValleyHamletSave), whole numbers only; numbers "fallen", words "words" of
## data/ai/player_hamlet.json.

enum {LYING, BY_HIM, BY_OTHERS}

const KEYS: Array[String] = ["hid", "mi", "sex", "age", "tick", "event", "state", "slot", "said", "x_cm", "z_cm"]
const KEEP := 24
const EARTH := &"hamlet_graves"

## Tests only: the rule of this name does not hold.
static var planted: StringName = &""

var hamlet: ValleyHamlet = null
var _rows := {}                            # slot -> the Chronicle's households as last seen
var _t := 0.0
var _props: Node3D = null
var _sig := ""
var _guarded: WeakRef = null


func _init(p_hamlet: ValleyHamlet) -> void:
	hamlet = p_hamlet


static func num(key: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num_q53(key)
	ValleyLife.QE("valley_hamlet_fallen.num", _qt)
	return _qr


static func num_q53(key: String) -> float:
	return float((ValleyHamlet.data().get("fallen", {}) as Dictionary).get(key, 0.0))


func of_slot(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = of_slot_q53(slot)
	ValleyLife.QE("valley_hamlet_fallen.of_slot", _qt)
	return _qr


func of_slot_q53(slot: int) -> Array:
	return (hamlet.state.get(slot, {}) as Dictionary).get("fallen", [])


# ------------------------------------------------------------------ who

## The households as they are now, to be compared with when the next raid has its dead.
func keep(slot: int) -> void:
	var _qt := ValleyLife.QB()
	keep_q53(slot)
	ValleyLife.QE("valley_hamlet_fallen.keep", _qt)


func keep_q53(slot: int) -> void:
	_rows[slot] = (hamlet.place(slot).get("people", []) as Array).duplicate(true)


## A raid with a dead (ValleyHamlet.tell_news).
func told(slot: int, ev: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	told_q53(slot, ev)
	ValleyLife.QE("valley_hamlet_fallen.told", _qt)


func told_q53(slot: int, ev: Dictionary) -> void:
	var who := missing(_rows.get(slot, []), hamlet.place(slot).get("people", []))
	var rec: Dictionary = hamlet.state[slot]
	if not rec.has("fallen"):
		rec["fallen"] = []
	var id := int(ev["id"]) & 0xFFFFFFFF
	if who.is_empty():                         # nobody had seen them before: a name all the same
		who = {"hid": id, "mi": 0, "sex": id & 1, "age": 30}
	who["mi"] = first_place(slot, int(who["hid"]), int(who["mi"]))
	who.merge({"tick": int(ev["tick"]), "event": id, "state": LYING, "slot": -1, "said": 0, "x_cm": 0, "z_cm": 0})
	who["hid"] = int(who["hid"]) & 0xFFFFFFFF
	var a: Array = rec["fallen"]
	a.append(who)
	if a.size() > KEEP:
		a.pop_front()


## Who of `was` is not in `now`: the first grown member whose household is one smaller, {hid, mi, sex, age}; {} for none.
static func missing(was: Array, now: Array) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = missing_q53(was, now)
	ValleyLife.QE("valley_hamlet_fallen.missing", _qt)
	return _qr


static func missing_q53(was: Array, now: Array) -> Dictionary:
	for h: Dictionary in was:
		for g: Dictionary in now:
			if int(g["id"]) != int(h["id"]):
				continue
			var a: Array = h["members"]
			var b: Array = g["members"]
			if b.size() >= a.size():
				continue
			for i in a.size():
				if i < b.size() and int(a[i]["sex"]) == int(b[i]["sex"]) and absi(int(a[i]["age"]) - int(b[i]["age"])) <= 1 and planted != &"any_of_them":
					continue
				if int(a[i]["age"]) >= 16:
					return {"hid": int(h["id"]), "mi": i, "sex": int(a[i]["sex"]), "age": int(a[i]["age"])}
	return {}


## Settlers' names go by their place in the household. Those after a dead one move up in the Chronicle's list; here they
## keep the place, and so the name, they had: the place that `mi` of today had at first.
func first_place(slot: int, hid: int, mi: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = first_place_q53(slot, hid, mi)
	ValleyLife.QE("valley_hamlet_fallen.first_place", _qt)
	return _qr


func first_place_q53(slot: int, hid: int, mi: int) -> int:
	var gone: Array[int] = []
	for r: Dictionary in of_slot(slot):
		if int(r["hid"]) == hid & 0xFFFFFFFF:
			gone.append(int(r["mi"]))
	gone.sort()
	for g in gone:
		if mi >= g:
			mi += 1
	return mi


func name_of(r: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = name_of_q53(r)
	ValleyLife.QE("valley_hamlet_fallen.name_of", _qt)
	return _qr


func name_of_q53(r: Dictionary) -> String:
	return hamlet.people.full_name(int(r["hid"]), int(r["mi"]), "f" if int(r["sex"]) == 1 else "m")


# ------------------------------------------------------------------ where

## Where they lie now: where they fell while the raid is on, else on the burying ground. INF when it is not to be had.
func at(slot: int, r: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = at_q53(slot, r)
	ValleyLife.QE("valley_hamlet_fallen.at", _qt)
	return _qr


func at_q53(slot: int, r: Dictionary) -> Vector3:
	if int(hamlet.raid.open_for(slot).get("event", 0)) == int(r["event"]) or hamlet.raid.on_now(slot):
		return _door(slot, r)
	return _ground(slot, r)


func _door(slot: int, r: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _door_q53(slot, r)
	ValleyLife.QE("valley_hamlet_fallen._door", _qt)
	return _qr


func _door_q53(slot: int, r: Dictionary) -> Vector3:
	var home := {}
	for f: ValleyHamletPeople.Folk in hamlet.people.folk:
		if f.hid & 0xFFFFFFFF == int(r["hid"]):
			home = f.home
	if home.is_empty():
		var let: Array = hamlet._survey_kept(slot).get("let", [])
		if not let.is_empty():
			home = let[int(r["hid"]) % let.size()]
	var fire := hamlet._hearth_of(slot)
	var q := Vector2(fire.x + 2.4, fire.z + 1.0)
	if home.has("door_out"):
		var c: Vector3 = home["centre"]
		var d: Vector2 = home["door_out"]
		var out := (d - Vector2(c.x, c.z)).normalized()
		q = HandBars.outside(d + out * 0.6 + out.orthogonal() * 1.1)
	return hamlet.people._on_ground(q)


## The burying ground: open, level, behind the houses and off the road, a row of its own beside the graves already there.
func _ground(slot: int, r: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _ground_q53(slot, r)
	ValleyLife.QE("valley_hamlet_fallen._ground", _qt)
	return _qr


func _ground_q53(slot: int, r: Dictionary) -> Vector3:
	if int(r["x_cm"]) == 0 and int(r["z_cm"]) == 0:
		var q := _find(slot)
		if not q.is_finite():
			return Vector3.INF
		r["x_cm"] = roundi(q.x * 100.0)
		r["z_cm"] = roundi(q.y * 100.0)
	return _still(Vector2(float(int(r["x_cm"])), float(int(r["z_cm"]))) / 100.0)


func _still(q: Vector2) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _still_q53(q)
	ValleyLife.QE("valley_hamlet_fallen._still", _qt)
	return _qr


func _still_q53(q: Vector2) -> Vector3:
	return Vector3(q.x, EarthWaysEarth.base_y(hamlet.host, q.x, q.y), q.y)


func _find(slot: int) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _find_q53(slot)
	ValleyLife.QE("valley_hamlet_fallen._find", _qt)
	return _qr


func _find_q53(slot: int) -> Vector2:
	var fire := hamlet._hearth_of(slot)
	var others: Array[Vector2] = []
	for r: Dictionary in of_slot(slot):
		if int(r["x_cm"]) != 0 or int(r["z_cm"]) != 0:
			others.append(Vector2(float(int(r["x_cm"])), float(int(r["z_cm"]))) / 100.0)
	var best := Vector2.INF
	var best_d := INF
	var ring := num("ground_from_m")
	while ring <= num("ground_to_m"):
		for i in 24:
			var q := Vector2(fire.x, fire.z) + Vector2.from_angle(TAU * float(i) / 24.0) * ring
			var d := ring - num("ground_from_m")
			if not others.is_empty():
				d = q.distance_to(others[-1])
				if others.any(func(o: Vector2) -> bool: return o.distance_to(q) < num("apart_m")):
					continue
			if d < best_d and _good(q):
				best_d = d
				best = q
		ring += 2.0
	return best


func _good(q: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _good_q53(q)
	ValleyLife.QE("valley_hamlet_fallen._good", _qt)
	return _qr


func _good_q53(q: Vector2) -> bool:
	for o: Vector2 in [Vector2.ZERO, Vector2(1.6, 0.0), Vector2(1.6, 1.2), Vector2(1.6, -1.2)]:
		if not hamlet.people.spot_ok(q + o) or hamlet.people.inside_house(q + o, 2.5) or hamlet.world.road_edge_at(q.x + o.x, q.y + o.y) < 2.5:
			return false
	var hr := hamlet.world.height_range_at(q.x + 0.8, q.y, 1.6, 1.6)
	return hr.y - hr.x <= 0.75


## The grave lies beside the body, as by the wayside.
func grave_at(p: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = grave_at_q53(p)
	ValleyLife.QE("valley_hamlet_fallen.grave_at", _qt)
	return _qr


func grave_at_q53(p: Vector3) -> Vector3:
	return _still(Vector2(p.x + 1.6, p.z))


# ------------------------------------------------------------------ the key and the card (a part of EarthWays)

func candidates(_lv: Node, pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q53(_lv, pos)
	ValleyLife.QE("valley_hamlet_fallen.candidates", _qt)
	return _qr


func candidates_q53(_lv: Node, pos: Vector3) -> Array:
	var slot := hamlet._slot()
	var out: Array = []
	if not hamlet._in_this_valley(slot) or hamlet.raid.on_now(slot):
		return out
	var rows := of_slot(slot)
	for i in rows.size():
		var r: Dictionary = rows[i]
		if int(r["state"]) != LYING:
			continue
		var p := at(slot, r)
		if p.is_finite() and Vector2(p.x - pos.x, p.z - pos.z).length() <= num("reach_m") and absf(p.y - pos.y) < 3.0:
			out.append({"ref": "fallen:%d" % i, "at": p, "pos": Vector3(p.x, pos.y, p.z), "reach": num("reach_m"), "words": ValleyHamlet.word("fallen_prompt", {"name": name_of(r)})})
	return out


func _row(slot: int, ref: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _row_q53(slot, ref)
	ValleyLife.QE("valley_hamlet_fallen._row", _qt)
	return _qr


func _row_q53(slot: int, ref: Dictionary) -> Dictionary:
	var rows := of_slot(slot)
	var i := int(String(ref.get("ref", "")).trim_prefix("fallen:"))
	return rows[i] if i < rows.size() and int((rows[i] as Dictionary)["state"]) == LYING else {}


func card(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_q53(lv, slot, ref)
	ValleyLife.QE("valley_hamlet_fallen.card", _qt)
	return _qr


func card_q53(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var r := _row(slot, ref)
	if r.is_empty():
		return {}
	var deep := _depth(lv, slot, r)
	var tool := EarthWays.best_tool(lv, slot) != ""
	var rows: Array = []
	if deep < EarthWaysGrave.DEEP:
		rows.append({"id": "dig", "text": EarthWays.word("dead_dig"), "enabled": tool, "hint": "" if tool else EarthWays.word("dead_need")})
	rows.append({"id": "lay", "text": EarthWays.word("dead_lay"), "enabled": deep >= EarthWaysGrave.DEEP, "hint": EarthWays.word("dead_lay_hint" if deep >= EarthWaysGrave.DEEP else "dead_lay_shallow")})
	rows.append({"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""})
	return {"title": name_of(r), "subtitle": ValleyHamlet.word("fallen_sub", {"place": hamlet.place_name(slot)}), "body": ValleyHamlet.word("fallen_body"), "choices": rows}


func choose(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q53(lv, slot, ref, id)
	ValleyLife.QE("valley_hamlet_fallen.choose", _qt)
	return _qr


func choose_q53(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var r := _row(slot, ref)
	if r.is_empty():
		return {"line": "", "close": true}
	match id:
		"dig":
			return {"line": EarthWays.of(lv).grave.dig_spell(lv, slot, grave_at(_ground(slot, r)))}
		"lay":
			return {"line": lay(lv, slot, r), "close": true}
	return {}


func _depth(lv: Node, slot: int, r: Dictionary) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _depth_q53(lv, slot, r)
	ValleyLife.QE("valley_hamlet_fallen._depth", _qt)
	return _qr


func _depth_q53(lv: Node, slot: int, r: Dictionary) -> float:
	return EarthWaysEarth.gone(lv, EarthWays.of(lv).grave.hole(lv, grave_at(_ground(slot, r))))


func lay(lv: Node, slot: int, r: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = lay_q53(lv, slot, r)
	ValleyLife.QE("valley_hamlet_fallen.lay", _qt)
	return _qr


func lay_q53(lv: Node, slot: int, r: Dictionary) -> String:
	if _depth(lv, slot, r) < EarthWaysGrave.DEEP:
		return EarthWays.word("dead_lay_shallow")
	EarthWays.of(lv).grave.close_grave(lv, slot, grave_at(_ground(slot, r)))
	r["state"] = BY_HIM
	r["slot"] = slot
	hamlet._journal(slot, ValleyHamlet.word("fallen_journal", {"name": name_of(r), "place": hamlet.place_name(slot)}), hamlet.place_name(slot))
	return ValleyHamlet.word("fallen_laid", {"name": name_of(r)})


# ------------------------------------------------------------------ the days after

func tick(dt: float) -> void:
	var _qt := ValleyLife.QB()
	tick_q53(dt)
	ValleyLife.QE("valley_hamlet_fallen.tick", _qt)


func tick_q53(dt: float) -> void:
	_t -= dt
	if _t > 0.0 or hamlet.world == null or hamlet.people == null:
		return
	_t = 1.0
	for slot: int in hamlet.state.keys():
		if hamlet._in_this_valley(slot):
			_after(slot)
	_guard_ground()
	_draw_all()


func _after(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_after_q53(slot)
	ValleyLife.QE("valley_hamlet_fallen._after", _qt)


func _after_q53(slot: int) -> void:
	for r: Dictionary in of_slot(slot):
		if int(r["state"]) != LYING or not hamlet.raid.open_for(slot).is_empty() or hamlet.raid.on_now(slot):
			continue
		var args := {"name": name_of(r), "place": hamlet.place_name(slot)}
		var late := hamlet._now() - int(r["tick"]) >= int(num("others_min"))
		if int(r["said"]) == 0:
			r["said"] = 1
			if not late:
				hamlet.say(slot, ValleyHamlet.word("fallen_lies", args), ValleyHamlet.EK_RAIDED, int(r["tick"]), int(r["event"]))
		if not late or int(hamlet.place(slot).get("population", 0)) <= 0 or planted == &"never_buried":
			continue
		var p := _ground(slot, r)
		if p.is_finite() and EarthWays.of(hamlet.host) != null and _depth(hamlet.host, slot, r) > 0.0:
			EarthWays.of(hamlet.host).grave.close_grave(hamlet.host, -1, grave_at(p))      # he had begun it: they finished it
		r["state"] = BY_OTHERS
		hamlet.say(slot, ValleyHamlet.word("fallen_by_others", args), ValleyHamlet.EK_RAIDED, -1, int(r["event"]))


## A household remembers who buried theirs: the line one of `hid` greets him with, "" for none.
func thanks(slot: int, hid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = thanks_q53(slot, hid)
	ValleyLife.QE("valley_hamlet_fallen.thanks", _qt)
	return _qr


func thanks_q53(slot: int, hid: int) -> String:
	for r: Dictionary in of_slot(slot):
		if int(r["hid"]) == hid & 0xFFFFFFFF and int(r["state"]) == BY_HIM and hamlet._now() - int(r["tick"]) < int(num("thanks_min")):
			return ValleyHamlet.word("fallen_thanks", {"name": name_of(r).get_slice(" ", 0)})
	return ""


## No stray stroke opens a grave of the place, whoever closed it.
func _guard_ground() -> void:
	var _qt := ValleyLife.QB()
	_guard_ground_q53()
	ValleyLife.QE("valley_hamlet_fallen._guard_ground", _qt)


func _guard_ground_q53() -> void:
	var e := EarthWaysEarth.node(hamlet.host)
	if e != null and (_guarded == null or _guarded.get_ref() != e):
		_guarded = weakref(e)
		e.call(&"add_guard", EARTH, guard)


func guard(digger: int, c: Vector3i) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = guard_q53(digger, c)
	ValleyLife.QE("valley_hamlet_fallen.guard", _qt)
	return _qr


func guard_q53(digger: int, c: Vector3i) -> Dictionary:
	if digger < 0 or hamlet.world == null:
		return {}
	var p := EarthWaysEarth.centre_of(c)
	for slot: int in hamlet.state.keys():
		if not hamlet._in_this_valley(slot):
			continue
		for r: Dictionary in of_slot(slot):
			var x := float(int(r["x_cm"])) / 100.0 + 1.6
			var z := float(int(r["z_cm"])) / 100.0
			if int(r["state"]) != LYING and absf(p.x - x) <= EarthWaysGrave.num("wide_m") * 0.5 + 0.25 and absf(p.z - z) <= EarthWaysGrave.num("long_m") * 0.5 + 0.25:
				return {"ok": false, "reason": EarthWays.word("mound_guard"), "deed": &""}
	return {}


# ------------------------------------------------------------------ what is drawn (with a display only)

func _draw_all() -> void:
	var _qt := ValleyLife.QB()
	_draw_all_q53()
	ValleyLife.QE("valley_hamlet_fallen._draw_all", _qt)


func _draw_all_q53() -> void:
	if not hamlet.people.visuals:
		return
	var slot := hamlet._slot()
	var rows: Array = of_slot(slot) if hamlet._in_this_valley(slot) else []
	var sig := ""
	for r: Dictionary in rows:
		sig += "%d:%s;" % [int(r["state"]), at(slot, r) if int(r["state"]) == LYING else _ground(slot, r)]
	if sig == _sig and is_instance_valid(_props):
		return
	_sig = sig
	if is_instance_valid(_props):
		_props.queue_free()
	_props = Node3D.new()
	_props.name = "Fallen"
	hamlet.add_child(_props)
	for r2: Dictionary in rows:
		var lying := int(r2["state"]) == LYING
		var p := at(slot, r2) if lying else _ground(slot, r2)
		if not p.is_finite():
			continue
		if not lying:
			p = grave_at(p) + Vector3(0.0, 0.0, -1.3)
		var mi := AiVoxelModels.make("bedroll" if lying else "waycairn", true)
		if mi != null:
			mi.position = p
			mi.scale = Vector3.ONE * (1.0 if lying else 0.55)
			mi.rotation.y = PI * 0.5 if lying else 0.4
			_props.add_child(mi)


func clear() -> void:
	var _qt := ValleyLife.QB()
	clear_q53()
	ValleyLife.QE("valley_hamlet_fallen.clear", _qt)


func clear_q53() -> void:
	_rows.clear()
	_sig = ""


# ------------------------------------------------------------------ saving

static func to_save(rows: Variant) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = to_save_q53(rows)
	ValleyLife.QE("valley_hamlet_fallen.to_save", _qt)
	return _qr


static func to_save_q53(rows: Variant) -> Array:
	var out: Array = []
	for r_v: Variant in (rows as Array if rows is Array else []):
		var r := {}
		for k in KEYS:
			r[k] = int((r_v as Dictionary).get(k, 0))
		out.append(r)
	return out


static func bad(rows: Variant) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = bad_q53(rows)
	ValleyLife.QE("valley_hamlet_fallen.bad", _qt)
	return _qr


static func bad_q53(rows: Variant) -> String:
	if not (rows is Array) or (rows as Array).size() > KEEP:
		return "fallen must be a short list"  # l10n: ok (a save's fault, for the log)
	for r_v: Variant in rows:
		if not (r_v is Dictionary):
			return "fallen must hold records"  # l10n: ok (a save's fault, for the log)
		for k in KEYS:
			var v: Variant = (r_v as Dictionary).get(k, 0)
			if not (v is int or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))):
				return "fallen.%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	return ""
