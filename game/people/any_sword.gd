class_name AnySword
extends RefCounted
## Cloud PR: "work for any sword". Where war is the land's habit (TownWorld `borders`: the rules make wars frequent, or many
## small realms stand and none is large) the recruiting serjeant by the training yard (cloud U, ValleyService) is FOUND:
## his notice hangs on the board from the first evening, first among the town's own, for as long as the war lasts and he
## takes men; taking it down puts him in the goal line and on the map; signing the roll settles it. The townsfolk name him
## (world.json, `world.muster`). Everything after the signing is ValleyService's.
##
## Keeps nothing of its own: the notice follows the Chronicle's war, ServiceLog and the player's journal. A ValleyLife
## provider without stations, for the frame alone. Per player slot; no draws.

const OldDeeds := preload("res://people/old_deeds.gd")
const SUB := "realm/muster_words.json"
const PREFIX := "muster:"
const POLL_S := 1.0

var _poll_t := 0.0
var _goal := Vector3.INF


static func word(key: String, args: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q41(key, args)
	ValleyLife.QE("any_sword.word", _qt)
	return _qr


static func word_q41(key: String, args: Dictionary = {}) -> String:
	return WaysDown.begin_well(String((ThemeData.table(SUB).get("words", {}) as Dictionary).get(key, key)), args)


## Who takes men here, and for what: {realm, realm_name, enemy, enemy_name, war: "war" (the town's own realm fights) | "roll"
## (others do)}, {} where war is no habit, none is on, or no wage is paid.
static func call_of(session: Object) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = call_of_q41(session)
	ValleyLife.QE("any_sword.call_of", _qt)
	return _qr


static func call_of_q41(session: Object) -> Dictionary:
	var ch: Variant = session.get(&"chronicle") if session != null else null
	if not (ch is Object) or not is_instance_valid(ch) or not (ch as Object).has_method(&"get_realms") or ServiceTerms.pay_mult(session) <= 0.0:
		return {}
	var w := TownWorld.of_session(session)
	if not bool(w.get("borders", false)) or not (int(w.get("wars", 0)) > 0 or w.has("far_a")):
		return {}
	var sid := int(session.get(&"active_settlement_id"))
	var owner := 0
	for s: Dictionary in (ch as Object).call(&"get_settlements"):
		if int(s["id"]) == sid:
			owner = int(s.get("owner", 0))
	var names := {}
	var foes: Array = []
	for r: Dictionary in (ch as Object).call(&"get_realms"):
		names[int(r["id"])] = String(r.get("name", ""))
		if int(r["id"]) == owner:
			foes = Array(r.get("at_war_with", []))
	if owner == 0 or not names.has(owner):
		return {}
	var foe := int(foes[0]) if not foes.is_empty() else 0
	return {"realm": owner, "realm_name": String(names[owner]), "enemy": foe, "enemy_name": String(names.get(foe, "")), "war": "war" if foe != 0 else "roll"}


static func quest_id(c: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = quest_id_q41(c)
	ValleyLife.QE("any_sword.quest_id", _qt)
	return _qr


static func quest_id_q41(c: Dictionary) -> String:
	return "%s%d:%d" % [PREFIX, int(c["realm"]), int(c["enemy"])]


static func _args(session: Object, c: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _args_q41(session, c)
	ValleyLife.QE("any_sword._args", _qt)
	return _qr


static func _args_q41(session: Object, c: Dictionary) -> Dictionary:
	var m := ServiceTerms.pay_mult(session)
	var t: Array = ServiceTerms.terms_offered()
	return {"realm": String(c["realm_name"]), "enemy": String(c["enemy_name"]), "wage": ServiceTerms.wage(0, m),
		"bounty": ServiceTerms.bounty(int((t[0] as Dictionary)["days"]), m) if not t.is_empty() else 0}


## Does `slot` carry a sword for somebody already (or owe for having stopped), or rule here? Then the notice is not for him.
static func _bound(session: Object, slot: int, c: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _bound_q41(session, slot, c)
	ValleyLife.QE("any_sword._bound", _qt)
	return _qr


static func _bound_q41(session: Object, slot: int, c: Dictionary) -> bool:
	if String(ServiceLog.of(session).slot(slot).get("status", "")) != ServiceTerms.NONE:
		return true
	var me := OldDeeds.person_of_slot(session.get(&"chronicle"), slot)
	for r: Dictionary in session.get(&"chronicle").call(&"get_realms"):
		if me != 0 and int(r.get("leader", 0)) == me and int(r["id"]) == int(c["realm"]):
			return true
	return false


## The board's row (ValleyQuestBoard.notices).
static func notices(session: Object, slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = notices_q41(session, slot)
	ValleyLife.QE("any_sword.notices", _qt)
	return _qr


static func notices_q41(session: Object, slot: int) -> Array:
	var c := call_of(session)
	if c.is_empty() or _bound(session, slot, c):
		return []
	var ql: Variant = session.get(&"quest_log")
	var had: Dictionary = (ql as Object).call(&"get_entry", slot, quest_id(c)) if ql is Object and ql != null else {}
	if not had.is_empty() and String(had.get("status", "")) != "active":
		return []                              # he has answered this war's call once
	var a := _args(session, c)
	return [{"quest_id": quest_id(c), "source": "muster", "title": word("title_" + String(c["war"]), a), "offer": word("offer_" + String(c["war"]), a),
		"objective": word("objective", a), "clock": word("clock"), "days_remaining": 0, "stage": "simmer", "settlement_id": int(session.get(&"active_settlement_id")),
		"settlement_name": String(session.call(&"settlement_name")), "local": true, "accepted": not had.is_empty()}]


static func accept(session: Object, slot: int, qid: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = accept_q41(session, slot, qid)
	ValleyLife.QE("any_sword.accept", _qt)
	return _qr


static func accept_q41(session: Object, slot: int, qid: String) -> bool:
	var c := call_of(session)
	if c.is_empty() or quest_id(c) != qid or _bound(session, slot, c):
		return false
	var a := _args(session, c)
	var ql: Object = session.get(&"quest_log")
	var ok := bool(ql.call(&"accept_quest", slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "muster", "settlement_id": int(session.get(&"active_settlement_id")),
		"player_linked": true, "surfaces": {"title": word("title_" + String(c["war"]), a), "objective": word("objective", a), "journal_full": word("offer_" + String(c["war"]), a)},
		"clock": {"days_remaining": 30, "stage": "simmer"}}, int(session.get(&"chronicle").call(&"get_tick"))))
	if ok:
		ql.call(&"pin_quest", slot, qid)
	return ok


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q41(lv, dt)
	ValleyLife.QE("any_sword.on_valley_tick", _qt)


func on_valley_tick_q41(lv: Node, dt: float) -> void:
	_poll_t -= dt
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
	var hud: Variant = lv.get(&"hud")
	if _goal != Vector3.INF and hud is Object and is_instance_valid(hud):
		(hud as Object).set(&"goal_point", _goal)


## An open call in the journal: marked at the serjeant's post while it stands, settled by his name on the roll, gone with
## the war.
func sync(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	sync_q41(lv)
	ValleyLife.QE("any_sword.sync", _qt)


func sync_q41(lv: Node) -> void:
	var s: Object = lv.get(&"session")
	var slot := int(lv.get(&"local_slot"))
	var ql: Variant = s.get(&"quest_log") if s != null else null
	var was := _goal
	_goal = Vector3.INF
	if not (ql is Object) or ql == null:
		return
	for e: Dictionary in (ql as Object).call(&"get_entries", slot, "active"):
		var qid := String(e.get("quest_id", ""))
		if not qid.begins_with(PREFIX):
			continue
		var tick := int(s.get(&"chronicle").call(&"get_tick"))
		var mk := MapKnowledge.of(s)
		var st: Dictionary = ServiceLog.of(s).slot(slot)
		var c := call_of(s)
		if String(st.get("status", "")) == ServiceTerms.SERVING:
			(ql as Object).call(&"complete_quest", slot, qid, tick, word("signed", {"realm": String(st.get("realm_name", ""))}))
		elif c.is_empty() or quest_id(c) != qid:
			(ql as Object).call(&"mark_moot", slot, qid, tick, "peace", word("over"))
		else:
			var at := ValleyService.of(lv).post_pos()
			ValleyWaysDown._mark(mk, slot, qid, at, word("pin"), tick)
			var hud: Variant = lv.get(&"hud")
			if hud is Object and is_instance_valid(hud) and String((hud as Object).call(&"goal_text")).begins_with(word("objective").left(9)):
				_goal = at
			continue
		mk.confirm(slot, qid, "faded", "", tick)
	if _goal == Vector3.INF and was != Vector3.INF:
		var h: Variant = lv.get(&"hud")
		if h is Object and is_instance_valid(h) and (h as Object).get(&"goal_point") == was:
			(h as Object).set(&"goal_point", Vector3.INF)
