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
	var zzt := Time.get_ticks_usec()
	hamlet = p_hamlet


static func num(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((ValleyHamlet.data().get("fallen", {}) as Dictionary).get(key, 0.0))


func of_slot(slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	return (hamlet.state.get(slot, {}) as Dictionary).get("fallen", [])


# ------------------------------------------------------------------ who

## The households as they are now, to be compared with when the next raid has its dead.
func keep(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_rows[slot] = (hamlet.place(slot).get("people", []) as Array).duplicate(true)


## A raid with a dead (ValleyHamlet.tell_news).
func told(slot: int, ev: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var who := missing(_rows.get(slot, []), hamlet.place(slot).get("people", []))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:50")
	var rec: Dictionary = hamlet.state[slot]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:51")
	if not rec.has("fallen"):
		rec["fallen"] = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:53")
	var id := int(ev["id"]) & 0xFFFFFFFF
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:54")
	if who.is_empty():                         # nobody had seen them before: a name all the same
		who = {"hid": id, "mi": 0, "sex": id & 1, "age": 30}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:56")
	who["mi"] = first_place(slot, int(who["hid"]), int(who["mi"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:57")
	who.merge({"tick": int(ev["tick"]), "event": id, "state": LYING, "slot": -1, "said": 0, "x_cm": 0, "z_cm": 0})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:58")
	who["hid"] = int(who["hid"]) & 0xFFFFFFFF
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:59")
	var a: Array = rec["fallen"]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:60")
	a.append(who)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd told:61")
	if a.size() > KEEP:
		a.pop_front()


## Who of `was` is not in `now`: the first grown member whose household is one smaller, {hid, mi, sex, age}; {} for none.
static func missing(was: Array, now: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd missing:80")
	return {}


## Settlers' names go by their place in the household. Those after a dead one move up in the Chronicle's list; here they
## keep the place, and so the name, they had: the place that `mi` of today had at first.
func first_place(slot: int, hid: int, mi: int) -> int:
	var zzt := Time.get_ticks_usec()
	var gone: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd first_place:87")
	for r: Dictionary in of_slot(slot):
		if int(r["hid"]) == hid & 0xFFFFFFFF:
			gone.append(int(r["mi"]))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd first_place:90")
	gone.sort()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd first_place:91")
	for g in gone:
		if mi >= g:
			mi += 1
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd first_place:94")
	return mi


func name_of(r: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return hamlet.people.full_name(int(r["hid"]), int(r["mi"]), "f" if int(r["sex"]) == 1 else "m")


# ------------------------------------------------------------------ where

## Where they lie now: where they fell while the raid is on, else on the burying ground. INF when it is not to be had.
func at(slot: int, r: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if int(hamlet.raid.open_for(slot).get("event", 0)) == int(r["event"]) or hamlet.raid.on_now(slot):
		return _door(slot, r)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd at:107")
	return _ground(slot, r)


func _door(slot: int, r: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var home := {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _door:112")
	for f: ValleyHamletPeople.Folk in hamlet.people.folk:
		if f.hid & 0xFFFFFFFF == int(r["hid"]):
			home = f.home
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _door:115")
	if home.is_empty():
		var let: Array = hamlet._survey_kept(slot).get("let", [])
		if not let.is_empty():
			home = let[int(r["hid"]) % let.size()]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _door:119")
	var fire := hamlet._hearth_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _door:120")
	var q := Vector2(fire.x + 2.4, fire.z + 1.0)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _door:121")
	if home.has("door_out"):
		var c: Vector3 = home["centre"]
		var d: Vector2 = home["door_out"]
		var out := (d - Vector2(c.x, c.z)).normalized()
		q = HandBars.outside(d + out * 0.6 + out.orthogonal() * 1.1)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _door:126")
	return hamlet.people._on_ground(q)


## The burying ground: open, level, behind the houses and off the road, a row of its own beside the graves already there.
func _ground(slot: int, r: Dictionary) -> Vector3:
	var zzt := Time.get_ticks_usec()
	if int(r["x_cm"]) == 0 and int(r["z_cm"]) == 0:
		var q := _find(slot)
		if not q.is_finite():
			return Vector3.INF
		r["x_cm"] = roundi(q.x * 100.0)
		r["z_cm"] = roundi(q.y * 100.0)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _ground:137")
	return _still(Vector2(float(int(r["x_cm"])), float(int(r["z_cm"]))) / 100.0)


func _still(q: Vector2) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return Vector3(q.x, EarthWaysEarth.base_y(hamlet.host, q.x, q.y), q.y)


func _find(slot: int) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var fire := hamlet._hearth_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _find:146")
	var others: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _find:147")
	for r: Dictionary in of_slot(slot):
		if int(r["x_cm"]) != 0 or int(r["z_cm"]) != 0:
			others.append(Vector2(float(int(r["x_cm"])), float(int(r["z_cm"]))) / 100.0)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _find:150")
	var best := Vector2.INF
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _find:151")
	var best_d := INF
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _find:152")
	var ring := num("ground_from_m")
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _find:153")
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
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _find:165")
	return best


func _good(q: Vector2) -> bool:
	var zzt := Time.get_ticks_usec()
	for o: Vector2 in [Vector2.ZERO, Vector2(1.6, 0.0), Vector2(1.6, 1.2), Vector2(1.6, -1.2)]:
		if not hamlet.people.spot_ok(q + o) or hamlet.people.inside_house(q + o, 2.5) or hamlet.world.road_edge_at(q.x + o.x, q.y + o.y) < 2.5:
			return false
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _good:172")
	var hr := hamlet.world.height_range_at(q.x + 0.8, q.y, 1.6, 1.6)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _good:173")
	return hr.y - hr.x <= 0.75


## The grave lies beside the body, as by the wayside.
func grave_at(p: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	return _still(Vector2(p.x + 1.6, p.z))


# ------------------------------------------------------------------ the key and the card (a part of EarthWays)

func candidates(_lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var slot := hamlet._slot()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd candidates:185")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd candidates:186")
	if not hamlet._in_this_valley(slot) or hamlet.raid.on_now(slot):
		return out
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd candidates:188")
	var rows := of_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd candidates:189")
	for i in rows.size():
		var r: Dictionary = rows[i]
		if int(r["state"]) != LYING:
			continue
		var p := at(slot, r)
		if p.is_finite() and Vector2(p.x - pos.x, p.z - pos.z).length() <= num("reach_m") and absf(p.y - pos.y) < 3.0:
			out.append({"ref": "fallen:%d" % i, "at": p, "pos": Vector3(p.x, pos.y, p.z), "reach": num("reach_m"), "words": ValleyHamlet.word("fallen_prompt", {"name": name_of(r)})})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd candidates:196")
	return out


func _row(slot: int, ref: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var rows := of_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _row:201")
	var i := int(String(ref.get("ref", "")).trim_prefix("fallen:"))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _row:202")
	return rows[i] if i < rows.size() and int((rows[i] as Dictionary)["state"]) == LYING else {}


func card(lv: Node, slot: int, ref: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _row(slot, ref)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd card:207")
	if r.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd card:209")
	var deep := _depth(lv, slot, r)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd card:210")
	var tool := EarthWays.best_tool(lv, slot) != ""
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd card:211")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd card:212")
	if deep < EarthWaysGrave.DEEP:
		rows.append({"id": "dig", "text": EarthWays.word("dead_dig"), "enabled": tool, "hint": "" if tool else EarthWays.word("dead_need")})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd card:214")
	rows.append({"id": "lay", "text": EarthWays.word("dead_lay"), "enabled": deep >= EarthWaysGrave.DEEP, "hint": EarthWays.word("dead_lay_hint" if deep >= EarthWaysGrave.DEEP else "dead_lay_shallow")})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd card:215")
	rows.append({"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd card:216")
	return {"title": name_of(r), "subtitle": ValleyHamlet.word("fallen_sub", {"place": hamlet.place_name(slot)}), "body": ValleyHamlet.word("fallen_body"), "choices": rows}


func choose(lv: Node, slot: int, ref: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := _row(slot, ref)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd choose:221")
	if r.is_empty():
		return {"line": "", "close": true}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd choose:223")
	match id:
		"dig":
			return {"line": EarthWays.of(lv).grave.dig_spell(lv, slot, grave_at(_ground(slot, r)))}
		"lay":
			return {"line": lay(lv, slot, r), "close": true}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd choose:228")
	return {}


func _depth(lv: Node, slot: int, r: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	return EarthWaysEarth.gone(lv, EarthWays.of(lv).grave.hole(lv, grave_at(_ground(slot, r))))


func lay(lv: Node, slot: int, r: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if _depth(lv, slot, r) < EarthWaysGrave.DEEP:
		return EarthWays.word("dead_lay_shallow")
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd lay:238")
	EarthWays.of(lv).grave.close_grave(lv, slot, grave_at(_ground(slot, r)))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd lay:239")
	r["state"] = BY_HIM
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd lay:240")
	r["slot"] = slot
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd lay:241")
	hamlet._journal(slot, ValleyHamlet.word("fallen_journal", {"name": name_of(r), "place": hamlet.place_name(slot)}), hamlet.place_name(slot))
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd lay:242")
	return ValleyHamlet.word("fallen_laid", {"name": name_of(r)})


# ------------------------------------------------------------------ the days after

func tick(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd tick:249")
	if _t > 0.0 or hamlet.world == null or hamlet.people == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd tick:251")
	_t = 1.0
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd tick:252")
	for slot: int in hamlet.state.keys():
		if hamlet._in_this_valley(slot):
			_after(slot)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd tick:255")
	_guard_ground()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd tick:256")
	_draw_all()


func _after(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in of_slot(slot):
		if int(r["hid"]) == hid & 0xFFFFFFFF and int(r["state"]) == BY_HIM and hamlet._now() - int(r["tick"]) < int(num("thanks_min")):
			return ValleyHamlet.word("fallen_thanks", {"name": name_of(r).get_slice(" ", 0)})
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd thanks:283")
	return ""


## No stray stroke opens a grave of the place, whoever closed it.
func _guard_ground() -> void:
	var zzt := Time.get_ticks_usec()
	var e := EarthWaysEarth.node(hamlet.host)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _guard_ground:289")
	if e != null and (_guarded == null or _guarded.get_ref() != e):
		_guarded = weakref(e)
		e.call(&"add_guard", EARTH, guard)


func guard(digger: int, c: Vector3i) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if digger < 0 or hamlet.world == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd guard:297")
	var p := EarthWaysEarth.centre_of(c)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd guard:298")
	for slot: int in hamlet.state.keys():
		if not hamlet._in_this_valley(slot):
			continue
		for r: Dictionary in of_slot(slot):
			var x := float(int(r["x_cm"])) / 100.0 + 1.6
			var z := float(int(r["z_cm"])) / 100.0
			if int(r["state"]) != LYING and absf(p.x - x) <= EarthWaysGrave.num("wide_m") * 0.5 + 0.25 and absf(p.z - z) <= EarthWaysGrave.num("long_m") * 0.5 + 0.25:
				return {"ok": false, "reason": EarthWays.word("mound_guard"), "deed": &""}
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd guard:306")
	return {}


# ------------------------------------------------------------------ what is drawn (with a display only)

func _draw_all() -> void:
	var zzt := Time.get_ticks_usec()
	if not hamlet.people.visuals:
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:314")
	var slot := hamlet._slot()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:315")
	var rows: Array = of_slot(slot) if hamlet._in_this_valley(slot) else []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:316")
	var sig := ""
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:317")
	for r: Dictionary in rows:
		sig += "%d:%s;" % [int(r["state"]), at(slot, r) if int(r["state"]) == LYING else _ground(slot, r)]
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:319")
	if sig == _sig and is_instance_valid(_props):
		return
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:321")
	_sig = sig
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:322")
	if is_instance_valid(_props):
		_props.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:324")
	_props = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:325")
	_props.name = "Fallen"
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:326")
	hamlet.add_child(_props)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd _draw_all:327")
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
	var zzt := Time.get_ticks_usec()
	_rows.clear()
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd clear:344")
	_sig = ""


# ------------------------------------------------------------------ saving

static func to_save(rows: Variant) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd to_save:351")
	for r_v: Variant in (rows as Array if rows is Array else []):
		var r := {}
		for k in KEYS:
			r[k] = int((r_v as Dictionary).get(k, 0))
		out.append(r)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd to_save:356")
	return out


static func bad(rows: Variant) -> String:
	var zzt := Time.get_ticks_usec()
	if not (rows is Array) or (rows as Array).size() > KEEP:
		return "fallen must be a short list"  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd bad:362")
	for r_v: Variant in rows:
		if not (r_v is Dictionary):
			return "fallen must hold records"  # l10n: ok (a save's fault, for the log)
		for k in KEYS:
			var v: Variant = (r_v as Dictionary).get(k, 0)
			if not (v is int or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))):
				return "fallen.%s must be a whole number" % k  # l10n: ok (a save's fault, for the log)
	zzt = LoadTrace.zz(zzt, "valley_hamlet_fallen.gd bad:369")
	return ""
