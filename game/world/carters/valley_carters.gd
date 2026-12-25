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
	var zzt := Time.get_ticks_usec()
	return VoiceWords.count(n, "measure")


static func _tick_now(s: ValleySession) -> int:
	var zzt := Time.get_ticks_usec()
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


static func _open_road(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	return ValleyRoadTravel.of(lv).roads_shut() == ""


static func hours_to(s: ValleySession, slot: int, sid: int) -> float:
	var zzt := Time.get_ticks_usec()
	var plan := s.plan_settlement_travel(slot, sid, "walk")
	zzt = LoadTrace.zz(zzt, "valley_carters.gd hours_to:32")
	return GrainCarts.cart_hours(float(plan.get("travel_hours", GrainCarts.rule("min_hours"))))


## The choices a card offers for grain another town wants: [{id: "send:<sid>", text, hint, enabled}] ("" cart: any at the granary).
static func choices(lv: Node, slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_carters.gd choices:38")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_carters.gd choices:39")
	if s == null or s.quest_board == null or s.deeds == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_carters.gd choices:41")
	var have := s.deeds.pack_grain(slot)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd choices:42")
	for w: Dictionary in s.quest_board.far_wants().slice(0, 2):
		out.append({"id": "send:%d" % int(w["settlement_id"]), "text": GrainCarts.word("send", {"place": w["name"]}), "enabled": have > 0,
			"hint": GrainCarts.word("send_hint", {"carry": GrainCarts.word("carry", {"n": _measures(have)}) if have > 0 else GrainCarts.word("carry_none"),
				"need": _measures(int(w["measures"])), "hours": String.num(hours_to(s, slot, int(w["settlement_id"])), 1).trim_suffix(".0")})})
	zzt = LoadTrace.zz(zzt, "valley_carters.gd choices:46")
	return out


## Everything he carries goes on a cart for `sid`: the one he stands before (`cart_id`), else the next to leave the town.
static func send(lv: Node, slot: int, sid: int, cart_id := -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:52")
	var to := {}
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:53")
	for w: Dictionary in s.quest_board.far_wants():
		if int(w["settlement_id"]) == sid:
			to = w
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:56")
	var n := s.deeds.pack_grain(slot)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:57")
	if to.is_empty() or n <= 0:
		return {"ok": false, "error": GrainCarts.word("carry_none")}
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:59")
	var carts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:60")
	var eco := ValleyEconomyBinding.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:61")
	var held := {}
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:62")
	if eco != null and eco.caravans != null:
		for p: Dictionary in eco.caravans.parties():
			if String(p["status"]) == "raided":
				held[int(p["traffic_id"])] = true
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:66")
	var ai := lv.get(&"ai_director") as AiDirector
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:67")
	if ai != null and ai.traffic != null:
		for g: Dictionary in ai.traffic.roster():
			if String(g["type"]) in ValleyCaravanParties.CART_TYPES and not held.has(int(g["id"])) and (cart_id < 0 or int(g["id"]) == cart_id):
				carts.append(g)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:71")
	carts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]) if is_equal_approx(float(a["s"]), float(b["s"])) else float(a["s"]) < float(b["s"]))
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:72")
	var cart: Dictionary = carts[0] if not carts.is_empty() else {}
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:73")
	var hours := hours_to(s, slot, sid)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:74")
	var danger := GrainCarts.rule("risk_calm" if bool(s.get_structure_state(s.active_settlement_id).get("bandits_cleared", false)) else "risk_bandits")
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:75")
	var l := GrainCarts.of(s).send(s.world_seed, slot, to, n, cart, hours, _tick_now(s), danger)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:76")
	var args := _args(l)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:77")
	args["hours"] = String.num(hours, 1).trim_suffix(".0")
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:78")
	s.deeds._pack_adjust(slot, 0, -n, GrainCarts.word("journal_title", args), GrainCarts.word("journal_sent", args))
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:79")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:80")
	var dp := lv.get(&"deeds_presenter") as ValleyDeedsPresenter
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:81")
	s.deeds.record(slot, &"Gift", {"victim_key": "wendel_marsh", "pos": body.global_position if body != null else Vector3.ZERO, "observers": dp.observers() if dp != null else [],
		"magnitude": 0.6, "subkind": "grain", "place_key": "granary"})
	zzt = LoadTrace.zz(zzt, "valley_carters.gd send:83")
	return {"ok": true, "load": l, "text": GrainCarts.word("loaded", args)}


static func _args(l: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var road := String(l["road"])
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _args:88")
	return {"n": _measures(int(l["sent"])), "left": _measures(int(l["left"])), "place": l["name"], "road": road,
		"carter": String(l["carter"]) if String(l["carter"]) != "" else GrainCarts.word("unknown_carter")}


# ------------------------------------------------------------------ the day

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_poll -= dt
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:96")
	if _poll > 0.0:
		return
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:98")
	_poll = POLL_S
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:99")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:100")
	var g := GrainCarts.of(s) if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:101")
	if g == null or g.loads.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:103")
	_watch_escorts(lv, g)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:104")
	_watch_fight(lv, s, g)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:105")
	for e: Dictionary in g.advance(_tick_now(s)):
		if e.has("attack"):
			_attacked(lv, s, g, e["attack"])
		else:
			_arrived(lv, s, e["arrived"])
	zzt = LoadTrace.zz(zzt, "valley_carters.gd on_valley_tick:110")
	for l: Dictionary in g.loads:                   # an attack left hanging (he left the valley in the middle of it)
		if String(l["attack"]) == "on" and int(_fight.get("load", 0)) != int(l["id"]):
			g.resolve(s.world_seed, l, g.guards_hold(s.world_seed, l))


## Whoever walks his stretch beside the cart that carries his grain has seen it safely past the worst of the road.
func _watch_escorts(lv: Node, g: GrainCarts) -> void:
	var zzt := Time.get_ticks_usec()
	var eco := ValleyEconomyBinding.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_escorts:118")
	if eco == null or eco.caravans == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_escorts:120")
	for l: Dictionary in g.loads:
		if bool(l["with"]) or int(l["carrier"]) < 0:
			continue
		var st: Dictionary = eco.caravans._st(int(l["carrier"]))
		if int(st.get("escorted_by", -1)) == int(l["slot"]) or int(eco.caravans.escort_of(int(l["slot"])).get("traffic_id", -1)) == int(l["carrier"]):
			l["with"] = true


static func _cart_at(lv: Node, cart_id: int) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var ai := lv.get(&"ai_director") as AiDirector
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _cart_at:130")
	if ai != null and ai.traffic != null:
		for r: Dictionary in ai.traffic.roster():
			if int(r["id"]) == cart_id and bool(r["moving"]):
				return r["pos"]
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _cart_at:134")
	return Vector3.INF


func _attacked(lv: Node, s: ValleySession, g: GrainCarts, l: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var at := _cart_at(lv, int(l["carrier"]))
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:139")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:140")
	var enc := lv.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:141")
	if at == Vector3.INF or body == null or enc == null or bool(lv.get(&"_in_dungeon")) or int(l["slot"]) != int(lv.get(&"local_slot")) or body.global_position.distance_to(at) > GrainCarts.rule("fight_m"):
		g.resolve(s.world_seed, l, g.guards_hold(s.world_seed, l))
		return
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:144")
	var foes: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:145")
	var to_me := (body.global_position - at)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:146")
	to_me.y = 0.0
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:147")
	var side := to_me.normalized().cross(Vector3.UP) if to_me.length() > 0.5 else Vector3.RIGHT
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:148")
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
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:162")
	if foes.is_empty():
		g.resolve(s.world_seed, l, g.guards_hold(s.world_seed, l))
		return
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:165")
	_fight = {"fall": lv.get(&"last_defeat"), "load": int(l["id"]), "foes": foes, "at": at}
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _attacked:166")
	_toast(lv, GrainCarts.word("ambush", _args(l)))


func _watch_fight(lv: Node, s: ValleySession, g: GrainCarts) -> void:
	var zzt := Time.get_ticks_usec()
	if _fight.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:172")
	var l := {}
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:173")
	for x: Dictionary in g.loads:
		if int(x["id"]) == int(_fight["load"]):
			l = x
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:176")
	var enc := lv.get(&"combat_encounters") as ValleyCombatEncounters
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:177")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:178")
	var standing := 0
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:179")
	for f: String in _fight["foes"]:
		var st := enc.get_target_status(f) if enc != null and is_instance_valid(enc) else {}
		standing += int(not st.is_empty() and bool(st.get("alive", true)))
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:182")
	var gone := body == null or body.global_position.distance_to(_fight["at"]) > GrainCarts.rule("fight_m") * 1.3
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:183")
	var downed := not is_same(lv.get(&"last_defeat"), _fight.get("fall"))   # a fall is a new record, wherever he wakes
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _watch_fight:184")
	if l.is_empty() or standing == 0 or gone or downed:
		_fight = {}
		if not l.is_empty():
			g.resolve(s.world_seed, l, standing == 0)
			if standing == 0:
				l["with"] = true
			_toast(lv, GrainCarts.word("saved" if standing == 0 else "taken", _args(l)))


static func _toast(lv: Node, text: String) -> void:
	var zzt := Time.get_ticks_usec()
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _toast:195")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", text, 5.0)


## The hours are over: the grain is there, in the Chronicle, on the board, and in somebody's mouth.
func _arrived(lv: Node, s: ValleySession, l: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var eco := ValleyEconomyBinding.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:202")
	if eco != null and eco.caravans != null and int(l["carrier"]) >= 0 and String(eco.caravans._st(int(l["carrier"])).get("status", "")) == "raided" and String(l["attack"]) != "held":
		l["left"] = 0                              # somebody (he himself, perhaps) fell on that very cart
		l["attack"] = "robbed"
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:205")
	var lifted := false
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:206")
	if int(l["left"]) > 0:
		lifted = book(s, int(l["slot"]), int(l["sid"]), int(l["left"]), GrainCarts.rule("standing_escorted" if bool(l["with"]) else "standing_sent"))
		_proclaim(s, l, lifted)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:209")
	var args := _args(l)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:210")
	args["end"] = GrainCarts.word("end_lifted" if lifted else "end_open")
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:211")
	var key := "told_whole"
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:212")
	if String(l["attack"]) == "held":
		key = "told_held"
	elif String(l["attack"]) == "robbed":
		key = "told_part" if int(l["left"]) > 0 else "told_none"
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:216")
	TownMatters.of(s).add_word(int(l["slot"]), GrainCarts.word("arrived_title", args), GrainCarts.word(key, args))
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _arrived:217")
	log.append({"id": int(l["id"]), "left": int(l["left"]), "attack": String(l["attack"]), "lifted": lifted, "with": bool(l["with"])})


## The Chronicle's deed for the town `sid`; true when its shortage is over. Standing with the realm that holds it, by how it came.
static func book(s: ValleySession, slot: int, sid: int, measures: int, standing: float) -> bool:
	var zzt := Time.get_ticks_usec()
	s.deeds._chronicle_deed(slot, "deliver_grain", {"settlement_id": sid, "amount": maxi(400, measures * ValleyDeedConsequences.UNITS_PER_MEASURE)}, 0)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd book:223")
	var t := _tick_now(s)                                      # the Chronicle takes a deed in at its next step, up to an hour off when it stands between two
	zzt = LoadTrace.zz(zzt, "valley_carters.gd book:224")
	for k in range(1, 62):
		if _tick_now(s) != t:
			break
		s.chronicle.call(&"run_to_tick", t + k)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd book:228")
	s.sync_all()
	zzt = LoadTrace.zz(zzt, "valley_carters.gd book:229")
	var fl: FactionLedger = s.progression.faction_ledger if s.progression != null else null
	zzt = LoadTrace.zz(zzt, "valley_carters.gd book:230")
	if fl != null and fl.settlements.has(sid):
		var fid := String((fl.settlements[sid] as Dictionary).get("controlling_faction", ""))
		if fl.factions.has(fid):
			s.progression.dispatch_deed(slot, fid, "help_poor", sid, standing)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd book:234")
	return not bool(ValleyDeedConsequences.shortage(s, sid).get("open", false))


static func _proclaim(s: ValleySession, l: Dictionary, lifted: bool) -> void:
	var zzt := Time.get_ticks_usec()
	var procs: Array = s.quest_board.proclamations
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _proclaim:239")
	var now := _tick_now(s)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _proclaim:240")
	var args := _args(l)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _proclaim:241")
	args["n"] = args["left"]
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _proclaim:242")
	args["home"] = s.settlement_name(s.active_settlement_id)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _proclaim:243")
	args["state"] = GrainCarts.word("state_lifted" if lifted else "state_open")
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _proclaim:244")
	procs.push_front({"quest_id": "carters:%d" % int(l["id"]), "kind": "carters", "source": "carters", "title": GrainCarts.word("arrived_title", args), "text": GrainCarts.word("arrived", args),
		"tick": now, "date": ChronicleFormat.format_calendar_tick(now), "clock": "", "settlement_id": s.active_settlement_id})
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _proclaim:246")
	if procs.size() > ValleyQuestBoard.MAX_PROCLAMATIONS:
		procs.resize(ValleyQuestBoard.MAX_PROCLAMATIONS)


## What the notice of a want elsewhere says about the way.
static func way_words(roads_shut: bool) -> String:
	var zzt := Time.get_ticks_usec()
	return GrainCarts.word("notice_way" if roads_shut else "notice_way_open")


# ------------------------------------------------------------------ brought by his own hand (another town's talk)

static func _brings(lv: Node, slot: int, sid: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := lv.get(&"session") as ValleySession if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_carters.gd _brings:259")
	return s != null and s.deeds != null and sid != 0 and s.deeds.pack_grain(slot) > 0 and bool(ValleyDeedConsequences.shortage(s, sid).get("open", false))


## SettlementTalk._decorate: whoever he talks to in a town that wants grain, while he carries some.
static func far_decorate(lv: Node, slot: int, sid: int, resp: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if bool(resp.get("closed", false)) or not _brings(lv, slot, sid):
		return resp
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_decorate:266")
	var menu: Array = (resp.get("menu", []) as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_decorate:267")
	var at := menu.size()
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_decorate:268")
	for i in menu.size():
		if String((menu[i] as Dictionary).get("id", "")) == BROUGHT:
			return resp
		if String((menu[i] as Dictionary).get("id", "")) == "farewell":
			at = i
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_decorate:273")
	menu.insert(at, {"id": BROUGHT, "label": GrainCarts.word("brought_row")})
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_decorate:274")
	resp["menu"] = menu
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_decorate:275")
	return resp


## The row above, answered: all he carries, there and then. "" when he has none to give.
static func far_give(lv: Node, slot: int, sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	if not _brings(lv, slot, sid):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_give:282")
	var s := lv.get(&"session") as ValleySession
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_give:283")
	var n := s.deeds.pack_grain(slot)
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_give:284")
	var args := {"n": _measures(n), "place": s.settlement_name(sid)}
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_give:285")
	s.deeds._pack_adjust(slot, 0, -n, GrainCarts.word("journal_title", args), GrainCarts.word("arrived_title", args))
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_give:286")
	TownMemory.note(s, slot, sid, TownMemory.ALL, "helped")
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_give:287")
	args["end"] = GrainCarts.word("end_lifted" if book(s, slot, sid, n, GrainCarts.rule("standing_brought")) else "end_open")
	zzt = LoadTrace.zz(zzt, "valley_carters.gd far_give:288")
	return GrainCarts.word("brought", args)
