class_name EarthWaysSiege
extends RefCounted
## Under the besiegers' palisade (ValleySiege's camp): a sap dug by night from the town's side, with a pick or a spade.
## Through, its props can be fired (three runs of stakes lie down: fewer come at the next assaults, a day of relief) or
## the militia brought through it (a night raid, ValleyBattle's own field: won, two days of relief). What stands is asked
## of the ground: a run of the palisade falls whenever enough of the earth under it is gone, whoever took it and how.
## State: earth_ways shared `siege`, kept for one siege (its since tick) and gone with it.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const HEAR := 11
const RUNS := ValleySiegeProps.STAKES
const LAID := &"earth_ways_laid"


static func num(key: String) -> float:
	var zzt := Time.get_ticks_usec()
	return EarthWays.num("siege", key)


func _vs(lv: Node) -> ValleySiege:
	var zzt := Time.get_ticks_usec()
	return ValleySiege.of(lv)


## This siege's record; {} with no siege. A new siege starts a new one.
static func rec(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ws := ValleySiege.state_of(session)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd rec:26")
	var st := EarthWaysSave.state_of(session)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd rec:27")
	if ws == null or st == null or ws.siege.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd rec:29")
	var r := st.part("siege")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd rec:30")
	if int(r.get("since", -1)) != int(ws.siege.since_tick) or int(r.get("sid", -1)) != int(ws.siege.sid):
		r.clear()
		r.merge({"since": int(ws.siege.since_tick), "sid": int(ws.siege.sid), "down": 0, "raid_day": -1, "relieved": 0})
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd rec:33")
	return r


static func fallen(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var m := int(rec(session).get("down", 0))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd fallen:38")
	var n := 0
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd fallen:39")
	for i in RUNS:
		n += (m >> i) & 1
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd fallen:41")
	return n


## ValleySiege._assault (one line): how many come at the walls, or hold the camp's side, once their stakes are down.
static func besiegers(session: Object, n: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(2, n - int(num("fallen_besiegers_less"))) if fallen(session) >= int(num("runs")) else n


## The foot of the palisade's run `i` and the way from the town to the camp: {at, dir}.
func run_at(lv: Node, i: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vs := _vs(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd run_at:52")
	var d := vs.dir()
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd run_at:53")
	var side := Vector3(d.z, 0.0, -d.x)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd run_at:54")
	var f := float(i) - float(RUNS - 1) * 0.5
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd run_at:55")
	var p := vs.camp_pos() - d * 9.0 + side * ValleySiegeProps.PALISADE_M * f
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd run_at:56")
	if i == RUNS / 2 or i == RUNS / 2 - 1:
		p = vs.camp_pos() - d * 11.5 + side * ValleySiegeProps.PALISADE_M * f * 3.0
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd run_at:58")
	p.y = EarthWaysEarth.base_y(lv, p.x, p.z)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd run_at:59")
	return {"at": p, "dir": d}


func sap_run() -> int:
	var zzt := Time.get_ticks_usec()
	return int(num("run_from")) + int(num("runs")) / 2


## Where a man kneels to begin: on the town's side of the stakes.
func start_pos(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var r := run_at(lv, sap_run())
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd start_pos:69")
	var p: Vector3 = (r.at as Vector3) - (r.dir as Vector3) * (num("out_m") + 0.6)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd start_pos:70")
	p.y = EarthWaysEarth.ground_y(lv, p.x, p.z)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd start_pos:71")
	return p


func path(lv: Node) -> Array[Vector3i]:
	var zzt := Time.get_ticks_usec()
	var r := run_at(lv, sap_run())
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd path:76")
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.under(r.at, r.dir, num("out_m"), num("in_m"), num("half_w_m"), num("depth_m"), num("roof_m"), num("wall_half_m")))


func progress(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	return EarthWaysEarth.gone(lv, path(lv))


## The ground a run stands on.
func footing(lv: Node, i: int) -> Array[Vector3i]:
	var zzt := Time.get_ticks_usec()
	var r := run_at(lv, i)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd footing:86")
	var at: Vector3 = r.at
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd footing:87")
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(at, r.dir, -num("wall_half_m"), num("wall_half_m"), ValleySiegeProps.PALISADE_M * 0.5, at.y + 0.5, at.y - num("under_m")))


func _today(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return EarthWays.tick_of(lv) / 1440


func night(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return EarthWays.in_hours(EarthWays.minute_of_day(lv), EarthWays.cfg("siege").get("night", []) as Array)


# ------------------------------------------------------------------ the key and the card

func candidates(lv: Node, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	if not _vs(lv).is_besieged():
		return []
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd candidates:103")
	var p := start_pos(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd candidates:104")
	if Vector2(p.x - pos.x, p.z - pos.z).length() > num("reach_m") + 1.0:
		return []
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd candidates:106")
	return [{"ref": "sap", "pos": Vector3(p.x, pos.y, p.z), "reach": num("reach_m"), "words": EarthWays.word("siege_prompt")}]


func card(lv: Node, slot: int, _ref: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _vs(lv).is_besieged():
		return {}
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:112")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:113")
	var pr := progress(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:114")
	var t := EarthWays.best_tool(lv, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:115")
	var n := night(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:116")
	var down := fallen(s) >= int(num("runs"))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:117")
	var fact := EarthWays.word("siege_fact_down") if down else (EarthWays.word("siege_fact_done") if pr >= 0.999 else (EarthWays.word("siege_fact_part") % roundi(pr * 100.0) if pr > 0.001 else EarthWays.word("siege_fact_none")))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:118")
	var why := "" if n else EarthWays.word("siege_day")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:119")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:120")
	if not down and pr < 0.999:
		rows.append({"id": "dig", "text": EarthWays.word("siege_dig"), "enabled": n and t != "", "hint": EarthWays.word("siege_need") if t == "" else why})
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:122")
	if not down and pr >= 0.999:
		rows.append({"id": "fire", "text": EarthWays.word("siege_fire"), "enabled": n, "hint": why if why != "" else EarthWays.word("siege_fire_hint")})
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:124")
	if pr >= 0.999 and not down:
		var free := n and int(rec(s).get("raid_day", -1)) != _today(lv) and not ValleyBattle.of(lv).is_active()
		rows.append({"id": "raid", "text": EarthWays.word("siege_raid"), "enabled": free, "hint": why if why != "" else (EarthWays.word("siege_raid_hint") if free else ValleySiege.words("once_a_day"))})
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:127")
	rows.append({"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd card:128")
	return {"title": EarthWays.word("siege_title"), "subtitle": EarthWays.word("siege_sub"), "body": EarthWays.word("siege_body"),
		"facts": [{"k": EarthWays.word("siege_fact"), "v": fact}], "choices": rows, "realm_material": "forge_iron"}


func choose(lv: Node, slot: int, _ref: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	match id:
		"dig":
			return {"line": dig_spell(lv, slot)}
		"fire":
			return {"line": fire(lv, slot), "close": true}
		"raid":
			return {"line": raid(lv, slot), "close": true}
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd choose:140")
	return {}


## A spell of sapping. Heard, a spear comes down through the roof: some hurt, and part of the tunnel falls in.
func dig_spell(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var t := EarthWays.best_tool(lv, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd dig_spell:146")
	if t == "" or not night(lv) or not _vs(lv).is_besieged():
		return EarthWays.word("siege_need" if t == "" else "siege_day")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd dig_spell:148")
	ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd dig_spell:149")
	var cells := path(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd dig_spell:150")
	if EarthWays.draw(lv, slot, HEAR, num("hear") * float((EarthWays.cfg("tools").get(t, {}) as Dictionary).get("noise", 1.0))):
		var open: Array[Vector3i] = []
		for c: Vector3i in cells:
			if not EarthWaysEarth.solid(lv, c):
				open.append(c)
		open.reverse()
		EarthWays.of(lv).close_ground(lv, open.slice(0, ceili(open.size() * num("stamp_back"))), EarthWaysEarth.MAT_EARTH)
		var a := lv.get(&"player_actor") as RigActor
		if a != null and a.vitals != null:
			a.vitals.hp = maxf(1.0, a.vitals.hp - num("hurt_hp"))
		return EarthWays.word("siege_heard")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd dig_spell:161")
	var left: Array[Vector3i] = []
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd dig_spell:162")
	for c: Vector3i in cells:
		if EarthWaysEarth.solid(lv, c):
			left.append(c)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd dig_spell:165")
	EarthWaysEarth.dig(lv, -1, left.slice(0, ceili(float(cells.size()) / maxf(1.0, num("spells")))), EarthWays.earth_tool(t))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd dig_spell:166")
	return EarthWays.word("siege_through" if progress(lv) >= 0.999 else "siege_dug")


## The props burn: the ground under the sap's runs goes, and what stands on it (tick sees to the stakes).
func fire(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if progress(lv) < 0.999 or not night(lv):
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd fire:173")
	for i in range(int(num("run_from")), int(num("run_from")) + int(num("runs"))):
		EarthWaysEarth.dig(lv, -1, footing(lv, i), &"fire")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd fire:175")
	_fall(lv, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd fire:176")
	return EarthWays.word("siege_fallen")


func raid(lv: Node, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:181")
	var vs := _vs(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:182")
	if progress(lv) < 0.999 or not night(lv) or int(rec(s).get("raid_day", -1)) == _today(lv) or ValleyBattle.of(lv).is_active():
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:184")
	rec(s)["raid_day"] = _today(lv)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:185")
	var ws := ValleySiege.state_of(s)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:186")
	var town := String(s.call(&"settlement_name", int(ws.siege.sid)))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:187")
	var c := vs.camp_pos() - vs.dir() * 4.0
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:188")
	c.y = EarthWaysEarth.ground_y(lv, c.x, c.z)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:189")
	var them := vs._realm_name(s, int(ws.siege.besieger_realm))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:190")
	var r := ValleyBattle.of(lv).open_local(slot, {"why": "siege_raid", "names": [ScreenWords.w("valley.siege.the_militia_of", {"town": town}), them],
		"n": [int(num("raid_town_n")), int(num("raid_camp_n"))], "realms": [int(ws.siege.realm), int(ws.siege.besieger_realm)],
		"center": c, "dir": vs.dir(), "on_battle_over": _on_raid_closed.bind(slot, weakref(lv)),
		"open_text": EarthWays.word("siege_raid_open") % town})
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:194")
	if not bool(r.get("ok", false)):
		rec(s)["raid_day"] = -1
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:197")
	var a: Variant = lv.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:198")
	if a is Node3D:
		var g := run_at(lv, sap_run())
		var out: Vector3 = (g.at as Vector3) + (g.dir as Vector3) * (num("in_m") + 0.8)
		out.y = EarthWaysEarth.ground_y(lv, out.x, out.z)
		(lv.get(&"world") as Object).call(&"teleport_player", a, out + Vector3(0.0, 0.1, 0.0))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd raid:203")
	return EarthWays.word("siege_raid_open") % town


func _on_raid_closed(outcome: int, _lost: Array, _b: Dictionary, slot: int, lv_ref: WeakRef) -> String:
	var zzt := Time.get_ticks_usec()
	var lv := lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:208")
	if lv == null or not is_instance_valid(lv):
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:210")
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:211")
	var ws := ValleySiege.state_of(s)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:212")
	if ws.siege.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:214")
	var won := outcome == RealmBattle.OUT_OURS
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:215")
	if won:
		ws.siege["relief_days"] = int(ws.siege.get("relief_days", 0)) + int(num("raid_relief_days"))
	else:
		# the camp finds the hole and stops it
		EarthWays.of(lv).close_ground(lv, path(lv), EarthWaysEarth.MAT_STONE)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:220")
	s.call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:221")
	var line := EarthWays.word("siege_raid_won" if won else "siege_raid_lost")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:222")
	EarthWays.of(lv).say(lv, line, slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _on_raid_closed:223")
	return line


# ------------------------------------------------------------------ the stakes

## Marks the runs whose footing is gone. True when one fell now.
func _fall(lv: Node, _slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _fall:231")
	var r := rec(s)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _fall:232")
	var m := int(r.get("down", 0))
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _fall:233")
	var was := m
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _fall:234")
	for i in RUNS:
		if (m >> i) & 1 == 0 and EarthWaysEarth.gone(lv, footing(lv, i)) >= num("fall_share"):
			m |= 1 << i
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _fall:237")
	r["down"] = m
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _fall:238")
	if fallen(s) >= int(num("runs")) and int(r.get("relieved", 0)) == 0:
		r["relieved"] = 1
		var ws := ValleySiege.state_of(s)
		ws.siege["relief_days"] = int(ws.siege.get("relief_days", 0)) + int(num("fallen_relief_days"))
		s.call(&"sync_all")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _fall:243")
	_lay_down(lv, m)
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _fall:244")
	return m != was


## The fallen runs of the drawn palisade lie on the ground and stand in nobody's way.
func _lay_down(lv: Node, m: int) -> void:
	var zzt := Time.get_ticks_usec()
	var root := _vs(lv).props
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _lay_down:250")
	if root == null or not is_instance_valid(root):
		return
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd _lay_down:252")
	for i in RUNS:
		var n := root.get_node_or_null(NodePath("Stake%d" % i)) as Node3D
		if n == null or (m >> i) & 1 == 0 or n.has_meta(LAID):
			continue
		n.set_meta(LAID, true)
		for c: Node in n.get_children():
			if c is CollisionObject3D:
				c.queue_free()
		n.rotation.x = -PI * 0.47
		n.position.y -= 0.15


func tick(lv: Node, slot: int, ew: EarthWays) -> void:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd tick:266")
	if rec(s).is_empty() or EarthWaysEarth.node(lv) == null:
		return
	zzt = LoadTrace.zz(zzt, "earth_ways_siege.gd tick:268")
	if ew.ditch.moved_near(run_at(lv, sap_run()).at as Vector3, 20.0, &"siege"):
		if _fall(lv, slot):
			ew.say(lv, EarthWays.word("siege_fallen_self"), slot)
	elif int(rec(s).get("down", 0)) != 0:
		_lay_down(lv, int(rec(s).down))           # (the camp was built anew after a load)
