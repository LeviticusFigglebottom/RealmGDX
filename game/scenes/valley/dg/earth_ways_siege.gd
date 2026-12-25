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
	var _qt := ValleyLife.QB()
	var _qr: float = num_q50(key)
	ValleyLife.QE("earth_ways_siege.num", _qt)
	return _qr


static func num_q50(key: String) -> float:
	return EarthWays.num("siege", key)


func _vs(lv: Node) -> ValleySiege:
	var _qt := ValleyLife.QB()
	var _qr: ValleySiege = _vs_q50(lv)
	ValleyLife.QE("earth_ways_siege._vs", _qt)
	return _qr


func _vs_q50(lv: Node) -> ValleySiege:
	return ValleySiege.of(lv)


## This siege's record; {} with no siege. A new siege starts a new one.
static func rec(session: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = rec_q50(session)
	ValleyLife.QE("earth_ways_siege.rec", _qt)
	return _qr


static func rec_q50(session: Object) -> Dictionary:
	var ws := ValleySiege.state_of(session)
	var st := EarthWaysSave.state_of(session)
	if ws == null or st == null or ws.siege.is_empty():
		return {}
	var r := st.part("siege")
	if int(r.get("since", -1)) != int(ws.siege.since_tick) or int(r.get("sid", -1)) != int(ws.siege.sid):
		r.clear()
		r.merge({"since": int(ws.siege.since_tick), "sid": int(ws.siege.sid), "down": 0, "raid_day": -1, "relieved": 0})
	return r


static func fallen(session: Object) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = fallen_q50(session)
	ValleyLife.QE("earth_ways_siege.fallen", _qt)
	return _qr


static func fallen_q50(session: Object) -> int:
	var m := int(rec(session).get("down", 0))
	var n := 0
	for i in RUNS:
		n += (m >> i) & 1
	return n


## ValleySiege._assault (one line): how many come at the walls, or hold the camp's side, once their stakes are down.
static func besiegers(session: Object, n: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = besiegers_q50(session, n)
	ValleyLife.QE("earth_ways_siege.besiegers", _qt)
	return _qr


static func besiegers_q50(session: Object, n: int) -> int:
	return maxi(2, n - int(num("fallen_besiegers_less"))) if fallen(session) >= int(num("runs")) else n


## The foot of the palisade's run `i` and the way from the town to the camp: {at, dir}.
func run_at(lv: Node, i: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = run_at_q50(lv, i)
	ValleyLife.QE("earth_ways_siege.run_at", _qt)
	return _qr


func run_at_q50(lv: Node, i: int) -> Dictionary:
	var vs := _vs(lv)
	var d := vs.dir()
	var side := Vector3(d.z, 0.0, -d.x)
	var f := float(i) - float(RUNS - 1) * 0.5
	var p := vs.camp_pos() - d * 9.0 + side * ValleySiegeProps.PALISADE_M * f
	if i == RUNS / 2 or i == RUNS / 2 - 1:
		p = vs.camp_pos() - d * 11.5 + side * ValleySiegeProps.PALISADE_M * f * 3.0
	p.y = EarthWaysEarth.base_y(lv, p.x, p.z)
	return {"at": p, "dir": d}


func sap_run() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = sap_run_q50()
	ValleyLife.QE("earth_ways_siege.sap_run", _qt)
	return _qr


func sap_run_q50() -> int:
	return int(num("run_from")) + int(num("runs")) / 2


## Where a man kneels to begin: on the town's side of the stakes.
func start_pos(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = start_pos_q50(lv)
	ValleyLife.QE("earth_ways_siege.start_pos", _qt)
	return _qr


func start_pos_q50(lv: Node) -> Vector3:
	var r := run_at(lv, sap_run())
	var p: Vector3 = (r.at as Vector3) - (r.dir as Vector3) * (num("out_m") + 0.6)
	p.y = EarthWaysEarth.ground_y(lv, p.x, p.z)
	return p


func path(lv: Node) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = path_q50(lv)
	ValleyLife.QE("earth_ways_siege.path", _qt)
	return _qr


func path_q50(lv: Node) -> Array[Vector3i]:
	var r := run_at(lv, sap_run())
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.under(r.at, r.dir, num("out_m"), num("in_m"), num("half_w_m"), num("depth_m"), num("roof_m"), num("wall_half_m")))


func progress(lv: Node) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = progress_q50(lv)
	ValleyLife.QE("earth_ways_siege.progress", _qt)
	return _qr


func progress_q50(lv: Node) -> float:
	return EarthWaysEarth.gone(lv, path(lv))


## The ground a run stands on.
func footing(lv: Node, i: int) -> Array[Vector3i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3i] = footing_q50(lv, i)
	ValleyLife.QE("earth_ways_siege.footing", _qt)
	return _qr


func footing_q50(lv: Node, i: int) -> Array[Vector3i]:
	var r := run_at(lv, i)
	var at: Vector3 = r.at
	return EarthWaysEarth.in_ground(lv, EarthWaysEarth.slab(at, r.dir, -num("wall_half_m"), num("wall_half_m"), ValleySiegeProps.PALISADE_M * 0.5, at.y + 0.5, at.y - num("under_m")))


func _today(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _today_q50(lv)
	ValleyLife.QE("earth_ways_siege._today", _qt)
	return _qr


func _today_q50(lv: Node) -> int:
	return EarthWays.tick_of(lv) / 1440


func night(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = night_q50(lv)
	ValleyLife.QE("earth_ways_siege.night", _qt)
	return _qr


func night_q50(lv: Node) -> bool:
	return EarthWays.in_hours(EarthWays.minute_of_day(lv), EarthWays.cfg("siege").get("night", []) as Array)


# ------------------------------------------------------------------ the key and the card

func candidates(lv: Node, pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = candidates_q50(lv, pos)
	ValleyLife.QE("earth_ways_siege.candidates", _qt)
	return _qr


func candidates_q50(lv: Node, pos: Vector3) -> Array:
	if not _vs(lv).is_besieged():
		return []
	var p := start_pos(lv)
	if Vector2(p.x - pos.x, p.z - pos.z).length() > num("reach_m") + 1.0:
		return []
	return [{"ref": "sap", "pos": Vector3(p.x, pos.y, p.z), "reach": num("reach_m"), "words": EarthWays.word("siege_prompt")}]


func card(lv: Node, slot: int, _ref: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_q50(lv, slot, _ref)
	ValleyLife.QE("earth_ways_siege.card", _qt)
	return _qr


func card_q50(lv: Node, slot: int, _ref: Dictionary) -> Dictionary:
	if not _vs(lv).is_besieged():
		return {}
	var s: Object = lv.get(&"session")
	var pr := progress(lv)
	var t := EarthWays.best_tool(lv, slot)
	var n := night(lv)
	var down := fallen(s) >= int(num("runs"))
	var fact := EarthWays.word("siege_fact_down") if down else (EarthWays.word("siege_fact_done") if pr >= 0.999 else (EarthWays.word("siege_fact_part") % roundi(pr * 100.0) if pr > 0.001 else EarthWays.word("siege_fact_none")))
	var why := "" if n else EarthWays.word("siege_day")
	var rows: Array = []
	if not down and pr < 0.999:
		rows.append({"id": "dig", "text": EarthWays.word("siege_dig"), "enabled": n and t != "", "hint": EarthWays.word("siege_need") if t == "" else why})
	if not down and pr >= 0.999:
		rows.append({"id": "fire", "text": EarthWays.word("siege_fire"), "enabled": n, "hint": why if why != "" else EarthWays.word("siege_fire_hint")})
	if pr >= 0.999 and not down:
		var free := n and int(rec(s).get("raid_day", -1)) != _today(lv) and not ValleyBattle.of(lv).is_active()
		rows.append({"id": "raid", "text": EarthWays.word("siege_raid"), "enabled": free, "hint": why if why != "" else (EarthWays.word("siege_raid_hint") if free else ValleySiege.words("once_a_day"))})
	rows.append({"id": "leave", "text": EarthWays.word("mound_leave"), "enabled": true, "hint": ""})
	return {"title": EarthWays.word("siege_title"), "subtitle": EarthWays.word("siege_sub"), "body": EarthWays.word("siege_body"),
		"facts": [{"k": EarthWays.word("siege_fact"), "v": fact}], "choices": rows, "realm_material": "forge_iron"}


func choose(lv: Node, slot: int, _ref: Dictionary, id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q50(lv, slot, _ref, id)
	ValleyLife.QE("earth_ways_siege.choose", _qt)
	return _qr


func choose_q50(lv: Node, slot: int, _ref: Dictionary, id: String) -> Dictionary:
	match id:
		"dig":
			return {"line": dig_spell(lv, slot)}
		"fire":
			return {"line": fire(lv, slot), "close": true}
		"raid":
			return {"line": raid(lv, slot), "close": true}
	return {}


## A spell of sapping. Heard, a spear comes down through the roof: some hurt, and part of the tunnel falls in.
func dig_spell(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = dig_spell_q50(lv, slot)
	ValleyLife.QE("earth_ways_siege.dig_spell", _qt)
	return _qr


func dig_spell_q50(lv: Node, slot: int) -> String:
	var t := EarthWays.best_tool(lv, slot)
	if t == "" or not night(lv) or not _vs(lv).is_besieged():
		return EarthWays.word("siege_need" if t == "" else "siege_day")
	ValleyLawLife.pass_minutes(lv, int(num("spell_min")))
	var cells := path(lv)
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
	var left: Array[Vector3i] = []
	for c: Vector3i in cells:
		if EarthWaysEarth.solid(lv, c):
			left.append(c)
	EarthWaysEarth.dig(lv, -1, left.slice(0, ceili(float(cells.size()) / maxf(1.0, num("spells")))), EarthWays.earth_tool(t))
	return EarthWays.word("siege_through" if progress(lv) >= 0.999 else "siege_dug")


## The props burn: the ground under the sap's runs goes, and what stands on it (tick sees to the stakes).
func fire(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = fire_q50(lv, slot)
	ValleyLife.QE("earth_ways_siege.fire", _qt)
	return _qr


func fire_q50(lv: Node, slot: int) -> String:
	if progress(lv) < 0.999 or not night(lv):
		return ""
	for i in range(int(num("run_from")), int(num("run_from")) + int(num("runs"))):
		EarthWaysEarth.dig(lv, -1, footing(lv, i), &"fire")
	_fall(lv, slot)
	return EarthWays.word("siege_fallen")


func raid(lv: Node, slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = raid_q50(lv, slot)
	ValleyLife.QE("earth_ways_siege.raid", _qt)
	return _qr


func raid_q50(lv: Node, slot: int) -> String:
	var s: Object = lv.get(&"session")
	var vs := _vs(lv)
	if progress(lv) < 0.999 or not night(lv) or int(rec(s).get("raid_day", -1)) == _today(lv) or ValleyBattle.of(lv).is_active():
		return ""
	rec(s)["raid_day"] = _today(lv)
	var ws := ValleySiege.state_of(s)
	var town := String(s.call(&"settlement_name", int(ws.siege.sid)))
	var c := vs.camp_pos() - vs.dir() * 4.0
	c.y = EarthWaysEarth.ground_y(lv, c.x, c.z)
	var them := vs._realm_name(s, int(ws.siege.besieger_realm))
	var r := ValleyBattle.of(lv).open_local(slot, {"why": "siege_raid", "names": [ScreenWords.w("valley.siege.the_militia_of", {"town": town}), them],
		"n": [int(num("raid_town_n")), int(num("raid_camp_n"))], "realms": [int(ws.siege.realm), int(ws.siege.besieger_realm)],
		"center": c, "dir": vs.dir(), "on_battle_over": _on_raid_closed.bind(slot, weakref(lv)),
		"open_text": EarthWays.word("siege_raid_open") % town})
	if not bool(r.get("ok", false)):
		rec(s)["raid_day"] = -1
		return ""
	var a: Variant = lv.get(&"player_actor")
	if a is Node3D:
		var g := run_at(lv, sap_run())
		var out: Vector3 = (g.at as Vector3) + (g.dir as Vector3) * (num("in_m") + 0.8)
		out.y = EarthWaysEarth.ground_y(lv, out.x, out.z)
		(lv.get(&"world") as Object).call(&"teleport_player", a, out + Vector3(0.0, 0.1, 0.0))
	return EarthWays.word("siege_raid_open") % town


func _on_raid_closed(outcome: int, _lost: Array, _b: Dictionary, slot: int, lv_ref: WeakRef) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _on_raid_closed_q50(outcome, _lost, _b, slot, lv_ref)
	ValleyLife.QE("earth_ways_siege._on_raid_closed", _qt)
	return _qr


func _on_raid_closed_q50(outcome: int, _lost: Array, _b: Dictionary, slot: int, lv_ref: WeakRef) -> String:
	var lv := lv_ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv):
		return ""
	var s: Object = lv.get(&"session")
	var ws := ValleySiege.state_of(s)
	if ws.siege.is_empty():
		return ""
	var won := outcome == RealmBattle.OUT_OURS
	if won:
		ws.siege["relief_days"] = int(ws.siege.get("relief_days", 0)) + int(num("raid_relief_days"))
	else:
		# the camp finds the hole and stops it
		EarthWays.of(lv).close_ground(lv, path(lv), EarthWaysEarth.MAT_STONE)
	s.call(&"sync_all")
	var line := EarthWays.word("siege_raid_won" if won else "siege_raid_lost")
	EarthWays.of(lv).say(lv, line, slot)
	return line


# ------------------------------------------------------------------ the stakes

## Marks the runs whose footing is gone. True when one fell now.
func _fall(lv: Node, _slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _fall_q50(lv, _slot)
	ValleyLife.QE("earth_ways_siege._fall", _qt)
	return _qr


func _fall_q50(lv: Node, _slot: int) -> bool:
	var s: Object = lv.get(&"session")
	var r := rec(s)
	var m := int(r.get("down", 0))
	var was := m
	for i in RUNS:
		if (m >> i) & 1 == 0 and EarthWaysEarth.gone(lv, footing(lv, i)) >= num("fall_share"):
			m |= 1 << i
	r["down"] = m
	if fallen(s) >= int(num("runs")) and int(r.get("relieved", 0)) == 0:
		r["relieved"] = 1
		var ws := ValleySiege.state_of(s)
		ws.siege["relief_days"] = int(ws.siege.get("relief_days", 0)) + int(num("fallen_relief_days"))
		s.call(&"sync_all")
	_lay_down(lv, m)
	return m != was


## The fallen runs of the drawn palisade lie on the ground and stand in nobody's way.
func _lay_down(lv: Node, m: int) -> void:
	var _qt := ValleyLife.QB()
	_lay_down_q50(lv, m)
	ValleyLife.QE("earth_ways_siege._lay_down", _qt)


func _lay_down_q50(lv: Node, m: int) -> void:
	var root := _vs(lv).props
	if root == null or not is_instance_valid(root):
		return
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
	var _qt := ValleyLife.QB()
	tick_q50(lv, slot, ew)
	ValleyLife.QE("earth_ways_siege.tick", _qt)


func tick_q50(lv: Node, slot: int, ew: EarthWays) -> void:
	var s: Object = lv.get(&"session")
	if rec(s).is_empty() or EarthWaysEarth.node(lv) == null:
		return
	if ew.ditch.moved_near(run_at(lv, sap_run()).at as Vector3, 20.0, &"siege"):
		if _fall(lv, slot):
			ew.say(lv, EarthWays.word("siege_fallen_self"), slot)
	elif int(rec(s).get("down", 0)) != 0:
		_lay_down(lv, int(rec(s).down))           # (the camp was built anew after a load)
