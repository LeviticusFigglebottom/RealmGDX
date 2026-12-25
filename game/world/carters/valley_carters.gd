class_name ValleyCarters
extends RefCounted
## Cloud MQ: the ValleyLife provider "carters", the walked half of GrainCarts. He gives grain at the tithe granary or into the
## hands of a carter on the road; the load is on that cart from then on: its card says so, whoever walks beside it keeps it
## safe, two raiders may step out at it (a real fight when he is near, the guards' own luck when he is not). When its hours
## are over the Chronicle books the grain in THAT town, the board says so, and somebody of the town brings him the word
## (TownMatters' news, ValleyMatters' runner). In another town he hands it over himself (SettlementTalk), and that is worth more.

const NAME := "carters"
const POLL_S := 1.0
const BROUGHT := "carters:brought"

var _poll := 0.0
var _fight: Dictionary = {}                 # {load: id, foes: [combat ids], at}
var log: Array[Dictionary] = []             # tests: what came of every load


static func _measures(n: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _measures_q100(n)
	ValleyLife.QE("valley_carters._measures", _qt)
	return _qr


static func _measures_q100(n: int) -> String:
	return VoiceWords.count(n, "measure")


static func _tick_now(s: ValleySession) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_now_q100(s)
	ValleyLife.QE("valley_carters._tick_now", _qt)
	return _qr


static func _tick_now_q100(s: ValleySession) -> int:
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


static func _open_road(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _open_road_q100(lv)
	ValleyLife.QE("valley_carters._open_road", _qt)
	return _qr


static func _open_road_q100(lv: Node) -> bool:
	return ValleyRoadTravel.of(lv).roads_shut() == ""


static func hours_to(s: ValleySession, slot: int, sid: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = hours_to_q100(s, slot, sid)
	ValleyLife.QE("valley_carters.hours_to", _qt)
	return _qr


static func hours_to_q100(s: ValleySession, slot: int, sid: int) -> float:
	var plan := s.plan_settlement_travel(slot, sid, "walk")
	return GrainCarts.cart_hours(float(plan.get("travel_hours", GrainCarts.rule("min_hours"))))


## The choices a card offers for grain another town wants: [{id: "send:<sid>", text, hint, enabled}] ("" cart: any at the granary).
static func choices(lv: Node, slot: int) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = choices_q100(lv, slot)
	ValleyLife.QE("valley_carters.choices", _qt)
	return _qr


static func choices_q100(lv: Node, slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var s := lv.get(&"session") as ValleySession
	if s == null or s.quest_board == null or s.deeds == null:
		return out
	var have := s.deeds.pack_grain(slot)
	for w: Dictionary in s.quest_board.far_wants().slice(0, 2):
		out.append({"id": "send:%d" % int(w["settlement_id"]), "text": GrainCarts.word("send", {"place": w["name"]}), "enabled": have > 0,
			"hint": GrainCarts.word("send_hint", {"carry": GrainCarts.word("carry", {"n": _measures(have)}) if have > 0 else GrainCarts.word("carry_none"),
				"need": _measures(int(w["measures"])), "hours": String.num(hours_to(s, slot, int(w["settlement_id"])), 1).trim_suffix(".0")})})
	return out


## Everything he carries goes on a cart for `sid`: the one he stands before (`cart_id`), else the next to leave the town.
static func send(lv: Node, slot: int, sid: int, cart_id := -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = send_q100(lv, slot, sid, cart_id)
	ValleyLife.QE("valley_carters.send", _qt)
	return _qr


static func send_q100(lv: Node, slot: int, sid: int, cart_id := -1) -> Dictionary:
	var s := lv.get(&"session") as ValleySession
	var to := {}
	for w: Dictionary in s.quest_board.far_wants():
		if int(w["settlement_id"]) == sid:
			to = w
	var n := s.deeds.pack_grain(slot)
	if to.is_empty() or n <= 0:
		return {"ok": false, "error": GrainCarts.word("carry_none")}
	var carts: Array = []
	var eco := ValleyEconomyBinding.of(lv)
	var held := {}
	if eco != null and eco.caravans != null:
		for p: Dictionary in eco.caravans.parties():
			if String(p["status"]) == "raided":
				held[int(p["traffic_id"])] = true
	var ai := lv.get(&"ai_director") as AiDirector
	if ai != null and ai.traffic != null:
		for g: Dictionary in ai.traffic.roster():
			if String(g["type"]) in ValleyCaravanParties.CART_TYPES and not held.has(int(g["id"])) and (cart_id < 0 or int(g["id"]) == cart_id):
				carts.append(g)
	carts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]) if is_equal_approx(float(a["s"]), float(b["s"])) else float(a["s"]) < float(b["s"]))
	var cart: Dictionary = carts[0] if not carts.is_empty() else {}
	var hours := hours_to(s, slot, sid)
	var danger := GrainCarts.rule("risk_calm" if bool(s.get_structure_state(s.active_settlement_id).get("bandits_cleared", false)) else "risk_bandits")
	var l := GrainCarts.of(s).send(s.world_seed, slot, to, n, cart, hours, _tick_now(s), danger)
	var args := _args(l)
	args["hours"] = String.num(hours, 1).trim_suffix(".0")
	s.deeds._pack_adjust(slot, 0, -n, GrainCarts.word("journal_title", args), GrainCarts.word("journal_sent", args))
	var body := lv.get(&"player_actor") as Node3D
	var dp := lv.get(&"deeds_presenter") as ValleyDeedsPresenter
	s.deeds.record(slot, &"Gift", {"victim_key": "wendel_marsh", "pos": body.global_position if body != null else Vector3.ZERO, "observers": dp.observers() if dp != null else [],
		"magnitude": 0.6, "subkind": "grain", "place_key": "granary"})
	return {"ok": true, "load": l, "text": GrainCarts.word("loaded", args)}


static func _args(l: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _args_q100(l)
	ValleyLife.QE("valley_carters._args", _qt)
	return _qr


static func _args_q100(l: Dictionary) -> Dictionary:
	var road := String(l["road"])
	return {"n": _measures(int(l["sent"])), "left": _measures(int(l["left"])), "place": l["name"], "road": road,
		"carter": String(l["carter"]) if String(l["carter"]) != "" else GrainCarts.word("unknown_carter")}


# ------------------------------------------------------------------ the day

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q100(lv, dt)
	ValleyLife.QE("valley_carters.on_valley_tick", _qt)


func on_valley_tick_q100(lv: Node, dt: float) -> void:
	_poll -= dt
	if _poll > 0.0:
		return
	_poll = POLL_S
	var s := lv.get(&"session") as ValleySession
	var g := GrainCarts.of(s) if s != null else null
	if g == null or g.loads.is_empty():
		return
	_watch_escorts(lv, g)
	_watch_fight(lv, s, g)
	for e: Dictionary in g.advance(_tick_now(s)):
		if e.has("attack"):
			_attacked(lv, s, g, e["attack"])
		else:
			_arrived(lv, s, e["arrived"])
	for l: Dictionary in g.loads:                   # an attack left hanging (he left the valley in the middle of it)
		if String(l["attack"]) == "on" and int(_fight.get("load", 0)) != int(l["id"]):
			g.resolve(s.world_seed, l, g.guards_hold(s.world_seed, l))


## Whoever walks his stretch beside the cart that carries his grain has seen it safely past the worst of the road.
func _watch_escorts(lv: Node, g: GrainCarts) -> void:
	var _qt := ValleyLife.QB()
	_watch_escorts_q100(lv, g)
	ValleyLife.QE("valley_carters._watch_escorts", _qt)


func _watch_escorts_q100(lv: Node, g: GrainCarts) -> void:
	var eco := ValleyEconomyBinding.of(lv)
	if eco == null or eco.caravans == null:
		return
	for l: Dictionary in g.loads:
		if bool(l["with"]) or int(l["carrier"]) < 0:
			continue
		var st: Dictionary = eco.caravans._st(int(l["carrier"]))
		if int(st.get("escorted_by", -1)) == int(l["slot"]) or int(eco.caravans.escort_of(int(l["slot"])).get("traffic_id", -1)) == int(l["carrier"]):
			l["with"] = true


static func _cart_at(lv: Node, cart_id: int) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _cart_at_q100(lv, cart_id)
	ValleyLife.QE("valley_carters._cart_at", _qt)
	return _qr


static func _cart_at_q100(lv: Node, cart_id: int) -> Vector3:
	var ai := lv.get(&"ai_director") as AiDirector
	if ai != null and ai.traffic != null:
		for r: Dictionary in ai.traffic.roster():
			if int(r["id"]) == cart_id and bool(r["moving"]):
				return r["pos"]
	return Vector3.INF


func _attacked(lv: Node, s: ValleySession, g: GrainCarts, l: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_attacked_q100(lv, s, g, l)
	ValleyLife.QE("valley_carters._attacked", _qt)


func _attacked_q100(lv: Node, s: ValleySession, g: GrainCarts, l: Dictionary) -> void:
	var at := _cart_at(lv, int(l["carrier"]))
	var body := lv.get(&"player_actor") as Node3D
	var enc := lv.get(&"combat_encounters") as ValleyCombatEncounters
	if at == Vector3.INF or body == null or enc == null or bool(lv.get(&"_in_dungeon")) or int(l["slot"]) != int(lv.get(&"local_slot")) or body.global_position.distance_to(at) > GrainCarts.rule("fight_m"):
		g.resolve(s.world_seed, l, g.guards_hold(s.world_seed, l))
		return
	var foes: Array[String] = []
	var to_me := (body.global_position - at)
	to_me.y = 0.0
	var side := to_me.normalized().cross(Vector3.UP) if to_me.length() > 0.5 else Vector3.RIGHT
	for k in int(GrainCarts.rule("raiders")):
		var p := at + side * (3.0 if k == 0 else -3.0)
		var w: Object = lv.get(&"world")
		if w != null and w.get(&"landscape") != null:
			p.y = float(w.get(&"landscape").call(&"ground_y_at", p.x, p.z))
		var fid := "carters_%d_%d" % [int(l["id"]), k]
		var fr := enc.spawn_battle_fighter({"id": fid, "display_name": "Raider", "kind": "bandit", "faction": "carters_raiders", "role": &"bandit", "gear_kit": &"outlaw", "archetype": "falchion",
			"material_tier": "iron", "shield_kind": "", "armor_type": "leather", "armor_dr": 0.1, "impact_material": "flesh", "hp": GrainCarts.rule("raider_hp"), "poise": 30.0,  # theme-lint: ok (combat spec keys and material tier ids)
			"attack_damage": GrainCarts.rule("raider_damage"), "attack_poise": 12.0, "windup_sec": 0.6, "active_sec": 0.15, "recover_sec": 0.6, "guard_break": false, "move_speed": 3.0, "hostile": true,
			"pos": p, "patrol_points": [p], "person_seed": int(l["id"]) * 7 + k + 1, "loot_index": 0, "with_trail": false, "side": "b", "brain_id": "bandit_cleaver"})
		if not fr.is_empty():
			fr["aggro"] = true
			fr["state"] = "chase"
			foes.append(fid)
	if foes.is_empty():
		g.resolve(s.world_seed, l, g.guards_hold(s.world_seed, l))
		return
	_fight = {"fall": lv.get(&"last_defeat"), "load": int(l["id"]), "foes": foes, "at": at}
	_toast(lv, GrainCarts.word("ambush", _args(l)))


func _watch_fight(lv: Node, s: ValleySession, g: GrainCarts) -> void:
	var _qt := ValleyLife.QB()
	_watch_fight_q100(lv, s, g)
	ValleyLife.QE("valley_carters._watch_fight", _qt)


func _watch_fight_q100(lv: Node, s: ValleySession, g: GrainCarts) -> void:
	if _fight.is_empty():
		return
	var l := {}
	for x: Dictionary in g.loads:
		if int(x["id"]) == int(_fight["load"]):
			l = x
	var enc := lv.get(&"combat_encounters") as ValleyCombatEncounters
	var body := lv.get(&"player_actor") as Node3D
	var standing := 0
	for f: String in _fight["foes"]:
		var st := enc.get_target_status(f) if enc != null and is_instance_valid(enc) else {}
		standing += int(not st.is_empty() and bool(st.get("alive", true)))
	var gone := body == null or body.global_position.distance_to(_fight["at"]) > GrainCarts.rule("fight_m") * 1.3
	var downed := not is_same(lv.get(&"last_defeat"), _fight.get("fall"))   # a fall is a new record, wherever he wakes
	if l.is_empty() or standing == 0 or gone or downed:
		_fight = {}
		if not l.is_empty():
			g.resolve(s.world_seed, l, standing == 0)
			if standing == 0:
				l["with"] = true
			_toast(lv, GrainCarts.word("saved" if standing == 0 else "taken", _args(l)))


static func _toast(lv: Node, text: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q100(lv, text)
	ValleyLife.QE("valley_carters._toast", _qt)


static func _toast_q100(lv: Node, text: String) -> void:
	var hud: Variant = lv.get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text, 5.0)


## The hours are over: the grain is there, in the Chronicle, on the board, and in somebody's mouth.
func _arrived(lv: Node, s: ValleySession, l: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_arrived_q100(lv, s, l)
	ValleyLife.QE("valley_carters._arrived", _qt)


func _arrived_q100(lv: Node, s: ValleySession, l: Dictionary) -> void:
	var eco := ValleyEconomyBinding.of(lv)
	if eco != null and eco.caravans != null and int(l["carrier"]) >= 0 and String(eco.caravans._st(int(l["carrier"])).get("status", "")) == "raided" and String(l["attack"]) != "held":
		l["left"] = 0                              # somebody (he himself, perhaps) fell on that very cart
		l["attack"] = "robbed"
	var lifted := false
	if int(l["left"]) > 0:
		lifted = book(s, int(l["slot"]), int(l["sid"]), int(l["left"]), GrainCarts.rule("standing_escorted" if bool(l["with"]) else "standing_sent"))
		_proclaim(s, l, lifted)
	var args := _args(l)
	args["end"] = GrainCarts.word("end_lifted" if lifted else "end_open")
	var key := "told_whole"
	if String(l["attack"]) == "held":
		key = "told_held"
	elif String(l["attack"]) == "robbed":
		key = "told_part" if int(l["left"]) > 0 else "told_none"
	TownMatters.of(s).add_word(int(l["slot"]), GrainCarts.word("arrived_title", args), GrainCarts.word(key, args))
	log.append({"id": int(l["id"]), "left": int(l["left"]), "attack": String(l["attack"]), "lifted": lifted, "with": bool(l["with"])})


## The Chronicle's deed for the town `sid`; true when its shortage is over. Standing with the realm that holds it, by how it came.
static func book(s: ValleySession, slot: int, sid: int, measures: int, standing: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = book_q100(s, slot, sid, measures, standing)
	ValleyLife.QE("valley_carters.book", _qt)
	return _qr


static func book_q100(s: ValleySession, slot: int, sid: int, measures: int, standing: float) -> bool:
	s.deeds._chronicle_deed(slot, "deliver_grain", {"settlement_id": sid, "amount": maxi(400, measures * ValleyDeedConsequences.UNITS_PER_MEASURE)}, 0)
	var t := _tick_now(s)                                      # the Chronicle takes a deed in at its next step, up to an hour off when it stands between two
	for k in range(1, 62):
		if _tick_now(s) != t:
			break
		s.chronicle.call(&"run_to_tick", t + k)
	s.sync_all()
	var fl: FactionLedger = s.progression.faction_ledger if s.progression != null else null
	if fl != null and fl.settlements.has(sid):
		var fid := String((fl.settlements[sid] as Dictionary).get("controlling_faction", ""))
		if fl.factions.has(fid):
			s.progression.dispatch_deed(slot, fid, "help_poor", sid, standing)
	return not bool(ValleyDeedConsequences.shortage(s, sid).get("open", false))


static func _proclaim(s: ValleySession, l: Dictionary, lifted: bool) -> void:
	var _qt := ValleyLife.QB()
	_proclaim_q100(s, l, lifted)
	ValleyLife.QE("valley_carters._proclaim", _qt)


static func _proclaim_q100(s: ValleySession, l: Dictionary, lifted: bool) -> void:
	var procs: Array = s.quest_board.proclamations
	var now := _tick_now(s)
	var args := _args(l)
	args["n"] = args["left"]
	args["home"] = s.settlement_name(s.active_settlement_id)
	args["state"] = GrainCarts.word("state_lifted" if lifted else "state_open")
	procs.push_front({"quest_id": "carters:%d" % int(l["id"]), "kind": "carters", "source": "carters", "title": GrainCarts.word("arrived_title", args), "text": GrainCarts.word("arrived", args),
		"tick": now, "date": ChronicleFormat.format_calendar_tick(now), "clock": "", "settlement_id": s.active_settlement_id})
	if procs.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
		procs.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)


## What the notice of a want elsewhere says about the way.
static func way_words(roads_shut: bool) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = way_words_q100(roads_shut)
	ValleyLife.QE("valley_carters.way_words", _qt)
	return _qr


static func way_words_q100(roads_shut: bool) -> String:
	return GrainCarts.word("notice_way" if roads_shut else "notice_way_open")


# ------------------------------------------------------------------ brought by his own hand (another town's talk)

static func _brings(lv: Node, slot: int, sid: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _brings_q100(lv, slot, sid)
	ValleyLife.QE("valley_carters._brings", _qt)
	return _qr


static func _brings_q100(lv: Node, slot: int, sid: int) -> bool:
	var s := lv.get(&"session") as ValleySession if lv != null else null
	return s != null and s.deeds != null and sid != 0 and s.deeds.pack_grain(slot) > 0 and bool(ValleyDeedConsequences.shortage(s, sid).get("open", false))


## SettlementTalk._decorate: whoever he talks to in a town that wants grain, while he carries some.
static func far_decorate(lv: Node, slot: int, sid: int, resp: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = far_decorate_q100(lv, slot, sid, resp)
	ValleyLife.QE("valley_carters.far_decorate", _qt)
	return _qr


static func far_decorate_q100(lv: Node, slot: int, sid: int, resp: Dictionary) -> Dictionary:
	if bool(resp.get("closed", false)) or not _brings(lv, slot, sid):
		return resp
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	var at := menu.size()
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == BROUGHT:
			return resp
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
	menu.insert(at, {"id": BROUGHT, "label": GrainCarts.word("brought_row")})
	resp["menu"] = menu
	return resp


## The row above, answered: all he carries, there and then. "" when he has none to give.
static func far_give(lv: Node, slot: int, sid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = far_give_q100(lv, slot, sid)
	ValleyLife.QE("valley_carters.far_give", _qt)
	return _qr


static func far_give_q100(lv: Node, slot: int, sid: int) -> String:
	if not _brings(lv, slot, sid):
		return ""
	var s := lv.get(&"session") as ValleySession
	var n := s.deeds.pack_grain(slot)
	var args := {"n": _measures(n), "place": s.settlement_name(sid)}
	s.deeds._pack_adjust(slot, 0, -n, GrainCarts.word("journal_title", args), GrainCarts.word("arrived_title", args))
	TownMemory.note(s, slot, sid, TownMemory.ALL, "helped")
	args["end"] = GrainCarts.word("end_lifted" if book(s, slot, sid, n, GrainCarts.rule("standing_brought")) else "end_open")
	return GrainCarts.word("brought", args)
