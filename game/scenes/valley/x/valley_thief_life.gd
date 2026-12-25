class_name ValleyThiefLife
extends RefCounted
## Cloud X stealth (docs/cloud/x/stealth.md): light fingers in the walked valley. A ValleyLife provider.
##   a purse    crouched, close behind somebody, the steal key opens what he has within reach (his purse and two of his
##              belongings, PickpocketSim's pockets); each is tried at PickpocketSim's odds. Once a person and day, and
##              never more coin than is his.
##   a chest    the strongbox behind the first market stall, with that stall's own goods and some of its keeper's coin.
##              Its lock is LockpickTrapStealthSim's (five places to try, "further to the right"), or it is broken open,
##              which everybody near hears.
## Seen (CrimeWitness, as every deed): a Pickpocket, LockPicked, Vandalism or Theft deed with its witnesses, charged by
## ValleyLaw. Unseen: the deed has no name on it, and its owner misses his things some hours later. What is taken bears
## the stolen mark and is the hooded man's to buy. State: ValleyLaw.thief (saved with PLYR valley_law) and the lock in
## the session's heist sim.

const TICK_S := 1.0
const BOX_REACH_M := 1.9
const PLACES := 5                 # where a pin can be tried: 18, 54, 90, 126, 162 degrees
const BOX_ID := "stall_box_%d"

static var _kinds: Dictionary = {}

var last_line := ""               # tests: the last thing said to the player here
var last_odds := 0.0              # tests: the odds of the last pocket tried
var _card: InteractionCardPresenter = null
var _kind := ""
var _mark := ""                   # the key of whose pockets the card shows
var _low := false                 # he was crouched when the card opened: he stays so while it is up
var _t := 0.0
var _box: Node3D = null


static func of(lv: Node) -> ValleyThiefLife:
	var _qt := ValleyLife.QB()
	var _qr: ValleyThiefLife = of_q99(lv)
	ValleyLife.QE("valley_thief_life.of", _qt)
	return _qr


static func of_q99(lv: Node) -> ValleyThiefLife:
	var vl := ValleyLife.of(lv)
	return vl.provider("thief") as ValleyThiefLife if vl != null else null


static func _law(lv: Node) -> ValleyLaw:
	var _qt := ValleyLife.QB()
	var _qr: ValleyLaw = _law_q99(lv)
	ValleyLife.QE("valley_thief_life._law", _qt)
	return _qr


static func _law_q99(lv: Node) -> ValleyLaw:
	return ValleyLaw.of(lv.get(&"session")) if lv.get(&"session") != null else null


static func _dl(lv: Node) -> ValleyDeeds:
	var _qt := ValleyLife.QB()
	var _qr: ValleyDeeds = _dl_q99(lv)
	ValleyLife.QE("valley_thief_life._dl", _qt)
	return _qr


static func _dl_q99(lv: Node) -> ValleyDeeds:
	var s: Object = lv.get(&"session")
	return s.get(&"deeds") as ValleyDeeds if s != null else null


static func _residents(lv: Node) -> ValleyResidents:
	var _qt := ValleyLife.QB()
	var _qr: ValleyResidents = _residents_q99(lv)
	ValleyLife.QE("valley_thief_life._residents", _qt)
	return _qr


static func _residents_q99(lv: Node) -> ValleyResidents:
	var d: Variant = lv.get(&"ai_director")
	return (d as AiDirector).residents if d is AiDirector and is_instance_valid(d) else null


## {name, value} of stolen goods `id` as a fence knows them: a belonging (stealth.json) or a market good; {} for neither.
static func kind_of(id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = kind_of_q99(id)
	ValleyLife.QE("valley_thief_life.kind_of", _qt)
	return _qr


static func kind_of_q99(id: String) -> Dictionary:
	if _kinds.is_empty():
		for role: Variant in (ValleyStealth.doc().get("pockets", {}) as Dictionary).values():
			for it: Dictionary in (role as Array):
				_kinds[String(it["id"])] = {"name": String(it["name"]), "value": int(it["value"])}
		for g: StringName in ValleySurfaces.BASE_PRICES:
			_kinds[String(g)] = {"name": ValleySurfaces.display_name(g).to_lower(), "value": int(ValleySurfaces.BASE_PRICES[g])}
	return _kinds.get(id, {})


static func _list(parts: Array) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _list_q99(parts)
	ValleyLife.QE("valley_thief_life._list", _qt)
	return _qr


static func _list_q99(parts: Array) -> String:
	if parts.size() < 2:
		return String(parts[0]) if not parts.is_empty() else ""
	return ", ".join(PackedStringArray(parts.slice(0, parts.size() - 1))) + " and " + String(parts[parts.size() - 1])


static func _their(store: Object, pid: int, form: int) -> String:      # 0 her, 1 them
	var _qt := ValleyLife.QB()
	var _qr: String = _their_q99(store, pid, form)
	ValleyLife.QE("valley_thief_life._their", _qt)
	return _qr


static func _their_q99(store: Object, pid: int, form: int) -> String:      # 0 her, 1 them
	var sex := clampi(int(store.persons[pid].sex), 0, 2)
	return (["her", "his", "their"] if form == 0 else ["her", "him", "them"])[sex]


# ------------------------------------------------------------------ whose pocket

## The person close by whom he could reach now: {agent, pid, ok, why}. `ok`: crouched and behind them. {} with nobody.
static func mark(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = mark_q99(lv)
	ValleyLife.QE("valley_thief_life.mark", _qt)
	return _qr


static func mark_q99(lv: Node) -> Dictionary:
	var a := ValleyStealth.body_of(lv)
	var r := _residents(lv)
	var dl := _dl(lv)
	if a == null or r == null or dl == null or dl.store == null or a.is_riding() or a.is_down() or bool(lv.get(&"_in_dungeon")):
		return {}
	var at := a.global_position
	var fwd := Vector2(sin(a.face_yaw), cos(a.face_yaw))
	var best: ValleyResidents.Agent = null
	var bd := ValleyStealth.num("purse", "reach_m", 1.8)
	for g: ValleyResidents.Agent in r.agents:
		if (g.phase != ValleyResidents.PH_AT and g.phase != ValleyResidents.PH_WALK) or g.age == "child":
			continue
		var to := Vector2(g.pos.x - at.x, g.pos.z - at.z)
		if to.length() < bd and absf(g.pos.y - at.y) < 1.5 and to.normalized().dot(fwd) > 0.3:
			bd = to.length()
			best = g
	if best == null:
		return {}
	var pid := int(dl.store.person_by_key(StringName(best.key)))
	if pid == 0:
		return {}
	var out := {"agent": best, "pid": pid, "ok": false, "why": ""}
	var back := Vector2(at.x - best.pos.x, at.z - best.pos.z).normalized().dot(Vector2(sin(best.yaw), cos(best.yaw))) < 0.1
	out["why"] = "stand_up" if not a.crouched else ("" if back else "face_him")
	out["ok"] = String(out["why"]) == ""
	return out


## The words of the interact key with the steal key's beside them, when crouched behind somebody.
static func with_steal(lv: Node, use_words: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = with_steal_q99(lv, use_words)
	ValleyLife.QE("valley_thief_life.with_steal", _qt)
	return _qr


static func with_steal_q99(lv: Node, use_words: String) -> String:
	var a := ValleyStealth.body_of(lv)
	if a == null or not a.crouched:
		return use_words
	var m := mark(lv)
	if m.is_empty() or not bool(m["ok"]):
		return use_words
	var w := ValleyStealth.word("prompt_lift", {"who": _dl(lv).store.first_name(int(m["pid"]))})
	return w if use_words == "" else use_words + "   " + w


## The steal key in the walked valley.
func steal_key(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	steal_key_q99(lv)
	ValleyLife.QE("valley_thief_life.steal_key", _qt)


func steal_key_q99(lv: Node) -> void:
	var law := _law(lv)
	if law == null or ValleyTalk.of(lv).is_open() or law.serving(_slot(lv)):
		return
	if at_box(lv):
		open_box(lv)
		return
	var m := mark(lv)
	if m.is_empty():
		return
	if not bool(m["ok"]):
		var st: Object = _dl(lv).store
		_say(lv, ValleyStealth.word(String(m["why"]), {"who": st.first_name(int(m["pid"])), "them": _their(st, int(m["pid"]), 1)}))
		return
	open_pockets(lv, m)


static func _slot(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q99(lv)
	ValleyLife.QE("valley_thief_life._slot", _qt)
	return _qr


static func _slot_q99(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


## What `pid` has about him today: his purse (a share of his real coin) and two belongings, as PickpocketSim keeps them.
static func pockets(lv: Node, pid: int) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = pockets_q99(lv, pid)
	ValleyLife.QE("valley_thief_life.pockets", _qt)
	return _qr


static func pockets_q99(lv: Node, pid: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var st: Object = _dl(lv).store
	var p: Dictionary = ValleyStealth.doc().get("purse", {})
	var have := maxi(0, int(st.persons[pid].wealth) / ValleyDeeds.E.FX_ONE)
	var coin := mini(have, ValleyDeeds.lift_coin(lv.get(&"session"), _slot(lv), mini(have / maxi(1, int(p.get("share", 6))), int(p.get("max", 15)))))
	if coin > 0:
		out.append({"item_id": "purse", "name": "purse", "value_cp": coin, "weight_kg": 0.25})
	var all: Array = (ValleyStealth.doc().get("pockets", {}) as Dictionary).get(String(st.token(int(st.persons[pid].role))), [])
	var day := int(st.tick) / 1440
	var first := RealmRng.draw_int_range(_dl(lv).store_seed, pid, RealmRng.STREAM_PPL_WITNESS, day, 0x51, 0, maxi(0, all.size() - 1)) if not all.is_empty() else 0
	for i in mini(int(p.get("items", 2)), all.size()):
		var it: Dictionary = all[(first + i) % all.size()]
		out.append({"item_id": String(it["id"]), "name": String(it["name"]), "value_cp": int(it["value"]), "weight_kg": float(it["kg"])})
	return out


## PickpocketSim's own odds for `item_id` out of the pockets of `m`, from where he stands and in this light.
## A purse is never felt by whoever has the perk (cloud SK, roguery.act_purse): only eyes can give him away then.
func odds(lv: Node, m: Dictionary, items: Array[Dictionary], item_id: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = odds_q99(lv, m, items, item_id)
	ValleyLife.QE("valley_thief_life.odds", _qt)
	return _qr


func odds_q99(lv: Node, m: Dictionary, items: Array[Dictionary], item_id: String) -> float:
	if item_id == "purse" and SkActs.has_act(lv.get(&"session"), _slot(lv), "roguery.act_purse"):      # theme-lint: ok (a perk's effect key)
		return 1.0
	var a := ValleyStealth.body_of(lv)
	var g: ValleyResidents.Agent = m["agent"]
	var clock := _residents(lv).clock
	var dark := WeatherActs.dark01(clock.minute_f()) if clock != null and not ValleyStealth.planted_no_dark else 0.0
	var lit := WeHandLight.burning(lv) or ValleyStealth.stands_lit(lv)
	var sim := StealthSim.new(_dl(lv).store_seed, 0.25, 1.0 - (0.0 if lit else 0.86) * dark)
	sim.set_actor_slot(_slot(lv), a.global_position, "crouch" if ValleyStealth.crouched(lv) else "stand", false)
	sim.add_observer(int(m["pid"]), g.speaker, "townsman", g.pos, Vector3(sin(g.yaw), 0.0, cos(g.yaw)))
	var pp := PickpocketSim.new(_dl(lv).store_seed)
	pp.set_npc_pocket(int(m["pid"]), items)
	return float(pp.evaluate_pickpocket(_slot(lv), int(m["pid"]), item_id, sim).get("chance", 0.0))


func open_pockets(lv: Node, m: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_pockets_q99(lv, m)
	ValleyLife.QE("valley_thief_life.open_pockets", _qt)
	return _qr


func open_pockets_q99(lv: Node, m: Dictionary) -> Dictionary:
	var st: Object = _dl(lv).store
	var pid := int(m["pid"])
	var who := String(st.first_name(pid))
	var th := _law(lv).thief(_slot(lv))
	if int((th["lifted"] as Dictionary).get(str(pid), -1)) == int(st.tick) / 1440:
		_say(lv, ValleyStealth.word("one_try", {"who": who, "their": _their(st, pid, 0)}))
		return {}
	var items := pockets(lv, pid)
	if items.is_empty():
		_say(lv, ValleyStealth.word("empty_pocket", {"who": who}))
		return {}
	var choices: Array = []
	for it: Dictionary in items:
		var c := odds(lv, m, items, String(it["item_id"]))
		var purse := String(it["item_id"]) == "purse"
		choices.append({"id": "lift:" + String(it["item_id"]), "enabled": true,
			"text": ValleyStealth.word("lift_purse" if purse else "lift_item", {"their": _their(st, pid, 0), "sum": VoiceWords.money(int(it["value_cp"])), "what": String(it["name"])}),
			"hint": ValleyStealth.word_at("odds", 0 if c >= 0.75 else (1 if c >= 0.5 else 2))})
	choices.append({"id": "leave", "text": ValleyStealth.word("lift_leave"), "enabled": true, "hint": ValleyStealth.word("lift_leave_hint")})
	_mark = (m["agent"] as ValleyResidents.Agent).key
	return _present(lv, "pockets", {"title": ValleyStealth.word("lift_title", {"who": who}), "subtitle": ValleyStealth.word("lift_sub"),
		"body": ValleyStealth.word("lift_body", {"who": who}) + " " + ValleyStealth.word_at("looking", ValleyStealth.look(lv)), "choices": choices})


## The hand goes in. Who notices is the witness rule's to say; the owner also feels a clumsy finger (the sim's odds).
func lift(lv: Node, item_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = lift_q99(lv, item_id)
	ValleyLife.QE("valley_thief_life.lift", _qt)
	return _qr


func lift_q99(lv: Node, item_id: String) -> Dictionary:
	var dl := _dl(lv)
	var st: Object = dl.store
	var law := _law(lv)
	var slot := _slot(lv)
	var m := mark(lv)
	var g := _residents(lv).agent(_mark)
	if m.is_empty() or m["agent"] != g or not bool(m["ok"]):
		_say(lv, ValleyStealth.word("walked_on", {"who": g.speaker.trim_prefix("Watchman ").get_slice(" ", 0) if g != null else ""}))
		return {}
	var pid := int(m["pid"])
	var items := pockets(lv, pid)
	var it: Dictionary = {}
	for x: Dictionary in items:
		if String(x["item_id"]) == item_id:
			it = x
	if it.is_empty():
		return {}
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	var at := ValleyStealth.body_of(lv).global_position
	var rows := pr.observers()
	last_odds = odds(lv, m, items, item_id)
	(law.thief(slot)["lifted"] as Dictionary)[str(pid)] = int(st.tick) / 1440
	var me := dl.join_slot(slot)
	var own: Array = rows.filter(func(o: Dictionary) -> bool: return int(o["id"]) == pid)
	var caught := RealmRng.draw_f01(dl.store_seed, pid, RealmRng.STREAM_PPL_WITNESS, int(st.tick), 0x5E) >= last_odds \
		or not CrimeWitness.witnesses(st, me, 0, at, own, pr._los).is_empty()
	var purse := item_id == "purse"
	var coin := int(it["value_cp"]) if purse and not caught else 0
	var what := ValleyStealth.word("purse_word", {"sum": VoiceWords.money(int(it["value_cp"]))}) if purse else String(it["name"])
	var who := String(st.first_name(pid))
	var rec := dl.record(slot, &"Pickpocket", {"victim": pid, "pos": at, "observers": rows, "los": pr._los, "magnitude": 0.4,
		"coin": coin, "subkind": "purse", "place_key": "market", "by_stealth": true, "caught": caught})
	rec["coin"] = coin
	rec["item"] = item_id
	if caught:
		_tell(lv, rec, ValleyStealth.word("caught", {"who": who}))
		return rec
	if purse:
		dl.pocket_coin(rec, coin, ValleyStealth.word("lift_title", {"who": who}), ValleyStealth.word("lifted", {"who": who, "what": what}))
	else:
		law.pocket(slot, item_id, 1, float(it["weight_kg"]))
	_will_miss(lv, rec, what if not purse else VoiceWords.money(coin))
	_tell(lv, rec, ValleyStealth.word("lifted", {"who": who, "what": what}))
	return rec


# ------------------------------------------------------------------ who misses what

## Nobody saw it: its owner notices some hours later that it is gone (told then, _missed).
func _will_miss(lv: Node, rec: Dictionary, what: String) -> void:
	var _qt := ValleyLife.QB()
	_will_miss_q99(lv, rec, what)
	ValleyLife.QE("valley_thief_life._will_miss", _qt)


func _will_miss_q99(lv: Node, rec: Dictionary, what: String) -> void:
	if bool(rec.get("identified", true)) or int(rec.get("event", 0)) == 0:
		return
	var h: Array = (ValleyStealth.doc().get("purse", {}) as Dictionary).get("miss_h", [1, 3])
	var pid := int(rec["victim"])
	var hours := RealmRng.draw_int_range(_dl(lv).store_seed, pid, RealmRng.STREAM_PPL_WITNESS, int(rec["tick"]), 0x52, int(h[0]), int(h[1]))
	(_law(lv).thief(_slot(lv))["missing"] as Array).append({"ev": int(rec["event"]), "who": pid, "at": int(rec["tick"]) + hours * 60, "what": what})


func _missed(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_missed_q99(lv)
	ValleyLife.QE("valley_thief_life._missed", _qt)


func _missed_q99(lv: Node) -> void:
	var law := _law(lv)
	var dl := _dl(lv)
	if law == null or dl == null or dl.store == null:
		return
	var list: Array = law.thief(_slot(lv))["missing"]
	for m: Dictionary in list.duplicate():
		if dl.chronicle_tick() < int(m["at"]):
			continue
		list.erase(m)
		var st: Object = dl.store
		var who := int(m["who"])
		if not st.persons.has(who) or not st.events.has(int(m["ev"])) or (int(st.persons[who].flags) & ValleyDeeds.E.P_ALIVE) == 0:
			continue
		st.add_info(who, int(m["ev"]), 0, 200, 0, 0, 200)      # he knows he was robbed; the deed names nobody
		var line := ValleyStealth.word("missed_box" if String(st.token(int(st.events[int(m["ev"])].subkind))) == "lockbox" else "missed",
			{"who": st.first_name(who), "what": String(m["what"])})
		_say(lv, line)
		law._journal(_slot(lv), ValleyStealth.word("missed_title"), line)


# ------------------------------------------------------------------ the strongbox

static func _bnum(key: String, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _bnum_q99(key, fallback)
	ValleyLife.QE("valley_thief_life._bnum", _qt)
	return _qr


static func _bnum_q99(key: String, fallback: float) -> float:
	return ValleyStealth.num("box", key, fallback)


static func _bcfg() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _bcfg_q99()
	ValleyLife.QE("valley_thief_life._bcfg", _qt)
	return _qr


static func _bcfg_q99() -> Dictionary:
	return ValleyStealth.doc().get("box", {})


## Whose box it is: the first of its owners alive (0: nobody's, no box).
static func box_owner(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = box_owner_q99(lv)
	ValleyLife.QE("valley_thief_life.box_owner", _qt)
	return _qr


static func box_owner_q99(lv: Node) -> int:
	var dl := _dl(lv)
	if dl == null or dl.store == null:
		return 0
	for k: Variant in (_bcfg().get("owners", []) as Array):
		var id := int(dl.store.person_by_key(StringName(String(k))))
		if id != 0 and (int(dl.store.persons[id].flags) & ValleyDeeds.E.P_ALIVE) != 0:
			return id
	return 0


## Where it stands: behind its stall, a step past the keeper's place. INF when there is none here.
static func box_at(lv: Node) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = box_at_q99(lv)
	ValleyLife.QE("valley_thief_life.box_at", _qt)
	return _qr


static func box_at_q99(lv: Node) -> Vector3:
	var r := _residents(lv)
	var w: Variant = lv.get(&"world")
	var i := int(_bnum("stall", 0.0))
	if r == null or r.places == null or not (w is Object) or not is_instance_valid(w) or AwayTown.is_away(lv) \
			or bool(lv.get(&"_in_dungeon")) or r.places.anchor_count("market", "stall_vendor") <= i:
		return Vector3.INF
	var keep := r.places.anchor("market", "stall_vendor", i)
	var p := keep + (keep - r.places.anchor("market", "stall_front", i)).normalized() * 1.1
	return Vector3(p.x, float((w as Object).get(&"landscape").call(&"ground_y_at", p.x, p.y)), p.y)


static func at_box(lv: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = at_box_q99(lv)
	ValleyLife.QE("valley_thief_life.at_box", _qt)
	return _qr


static func at_box_q99(lv: Node) -> bool:
	var a := ValleyStealth.body_of(lv)
	var b := box_at(lv)
	return a != null and b != Vector3.INF and Vector2(a.global_position.x - b.x, a.global_position.z - b.z).length() <= BOX_REACH_M \
		and box_owner(lv) != 0 and not bool(_state(lv).get("box_empty", false))


static func _state(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _state_q99(lv)
	ValleyLife.QE("valley_thief_life._state", _qt)
	return _qr


static func _state_q99(lv: Node) -> Dictionary:
	var law := _law(lv)
	return law.thief(_slot(lv)) if law != null else {}


static func _heist(lv: Node) -> LockpickTrapStealthSim:
	var _qt := ValleyLife.QB()
	var _qr: LockpickTrapStealthSim = _heist_q99(lv)
	ValleyLife.QE("valley_thief_life._heist", _qt)
	return _qr


static func _heist_q99(lv: Node) -> LockpickTrapStealthSim:
	return (lv.get(&"session") as ValleySession).ensure_heist_sim(_slot(lv))


## The lock it wears now (a new one each time it is filled again).
static func _lock(lv: Node) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _lock_q99(lv)
	ValleyLife.QE("valley_thief_life._lock", _qt)
	return _qr


static func _lock_q99(lv: Node) -> String:
	var id := BOX_ID % int(_state(lv)["box_n"])
	var h := _heist(lv)
	if h.get_lock_state(id).is_empty():
		var b := box_at(lv)
		h.add_lock(id, String(_bcfg().get("lock", "padlock_iron")), int(b.x * 1000.0), int(b.z * 1000.0), String(_dl(lv).store.first_name(box_owner(lv))))
	return id


## What lies in it: the stall's own goods, as many as the market really has, and a share of its owner's coin.
static func box_holds(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = box_holds_q99(lv)
	ValleyLife.QE("valley_thief_life.box_holds", _qt)
	return _qr


static func box_holds_q99(lv: Node) -> Dictionary:
	var out := {"goods": {}, "coin": 0}
	var sf := (lv.get(&"session") as ValleySession).surfaces
	var lines: Array = (lv.call(&"_deeds_presenter") as ValleyDeedsPresenter).stall_cfg().get("lines", [])
	var i := int(_bnum("stall", 0.0))
	for g: Variant in ((lines[i % lines.size()] as Array) if not lines.is_empty() else []):
		var n := mini(int(_bnum("each", 1.0)), int(sf.market.stock.get(StringName(String(g)), 0)))
		if n > 0 and not kind_of(String(g)).is_empty():
			out["goods"][String(g)] = n
	var st: Object = _dl(lv).store
	out["coin"] = clampi(int(st.persons[box_owner(lv)].wealth) / ValleyDeeds.E.FX_ONE / maxi(1, int(_bnum("coin_share", 8.0))), 0, int(_bnum("coin_max", 20.0)))
	return out


static func _holds_words(h: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _holds_words_q99(h)
	ValleyLife.QE("valley_thief_life._holds_words", _qt)
	return _qr


static func _holds_words_q99(h: Dictionary) -> String:
	var parts: Array = []
	for g: String in (h["goods"] as Dictionary):
		var n := int(h["goods"][g])
		parts.append(String(kind_of(g)["name"]) if n == 1 else "%d of %s" % [n, String(kind_of(g)["name"])])
	if int(h["coin"]) > 0:
		parts.append(VoiceWords.money(int(h["coin"])))
	return _list(parts)


static func picks_left(lv: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = picks_left_q99(lv)
	ValleyLife.QE("valley_thief_life.picks_left", _qt)
	return _qr


static func picks_left_q99(lv: Node) -> int:
	var sd := _heist(lv).get_slot_state(_slot(lv))
	return int((sd.get("pick_inventory", {}) as Dictionary).get(String(sd.get("active_pick_tier", "")), 0))


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q99(lv, pos, _fwd)
	ValleyLife.QE("valley_thief_life.interact_candidates", _qt)
	return _qr


func interact_candidates_q99(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var b := box_at(lv)
	if b == Vector3.INF or Vector2(pos.x - b.x, pos.z - b.z).length() > 4.0 or box_owner(lv) == 0:
		return []
	return [{"id": "thief:box", "pos": Vector3(b.x, pos.y, b.z), "reach": BOX_REACH_M, "fixed": true}]


func interact_prompt(lv: Node, _t2: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = interact_prompt_q99(lv, _t2)
	ValleyLife.QE("valley_thief_life.interact_prompt", _qt)
	return _qr


func interact_prompt_q99(lv: Node, _t2: Dictionary) -> String:
	var th := _state(lv)
	var key := "box_prompt_empty" if bool(th["box_empty"]) else ("box_prompt_open" if bool(th["box_open"]) else "box_prompt")
	return ValleyStealth.word(key, {"who": _dl(lv).store.first_name(box_owner(lv))})


func use_interact_target(lv: Node, _t2: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = use_interact_target_q99(lv, _t2)
	ValleyLife.QE("valley_thief_life.use_interact_target", _qt)
	return _qr


func use_interact_target_q99(lv: Node, _t2: Dictionary) -> bool:
	open_box(lv)
	return true


## The box's card: its lock (where to try the pick, or break it), or what lies in it. `line`: what the last try told.
func open_box(lv: Node, line := "") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_box_q99(lv, line)
	ValleyLife.QE("valley_thief_life.open_box", _qt)
	return _qr


func open_box_q99(lv: Node, line := "") -> Dictionary:
	var th := _state(lv)
	var who := String(_dl(lv).store.first_name(box_owner(lv)))
	var v := {"who": who}
	if bool(th["box_empty"]):
		_say(lv, ValleyStealth.word("box_none", v))
		return {}
	var look := {"k": ValleyStealth.word("fact_look"), "v": ValleyStealth.word_at("looking", ValleyStealth.look(lv))}
	var spec := {"title": ValleyStealth.word("box_name", v), "subtitle": ValleyStealth.word("box_sub")}
	if bool(th["box_open"]):
		spec["body"] = (line + " " if line != "" else "") + ValleyStealth.word("box_open_body", {"what": _holds_words(box_holds(lv))})
		spec["facts"] = [look]
		spec["choices"] = [{"id": "take", "text": ValleyStealth.word("box_take"), "enabled": true, "hint": ValleyStealth.word("box_take_hint", v)},
			{"id": "leave", "text": ValleyStealth.word("box_leave"), "enabled": true, "hint": ""}]
		return _present(lv, "open_box", spec)
	var lk := _heist(lv).get_lock_state(_lock(lv))
	var left := int(lk["pin_count"]) - int(lk["active_pin_index"])
	var picks := picks_left(lv)
	spec["body"] = ValleyStealth.word("box_body") + " " + (line if line != "" else (ValleyStealth.word("try_first", {"n": left}) if picks > 0 else ValleyStealth.word("try_none")))
	spec["facts"] = [{"k": ValleyStealth.word("fact_picks"), "v": str(picks)}, look]
	var choices: Array = []
	for i in PLACES:
		choices.append({"id": "try:%d" % i, "text": ValleyStealth.word_at("try", i), "enabled": picks > 0, "hint": ""})
	choices.append({"id": "break", "text": ValleyStealth.word("box_break"), "enabled": true, "hint": ValleyStealth.word("box_break_hint")})
	choices.append({"id": "leave", "text": ValleyStealth.word("box_leave"), "enabled": true, "hint": ""})
	spec["choices"] = choices
	return _present(lv, "lock", spec)


## One try of the pick at place `i`. What it tells is the sim's own answer; each try is heard as far as the sim's noise.
func try_lock(lv: Node, i: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = try_lock_q99(lv, i)
	ValleyLife.QE("valley_thief_life.try_lock", _qt)
	return _qr


func try_lock_q99(lv: Node, i: int) -> Dictionary:
	var h := _heist(lv)
	var id := _lock(lv)
	var before := h.get_lock_state(id)
	var pin: Dictionary = (before["pins"] as Array)[int(before["active_pin_index"])]
	var deg := 18000 + 36000 * clampi(i, 0, PLACES - 1)
	var r := h.apply_lockpick_tension(_slot(lv), id, deg, int((LockpickTrapStealthSim.LOCK_TIERS[String(before["tier"])] as Dictionary)["ideal_torque_milli"]))
	if not bool(r.get("ok", false)):
		open_box(lv, ValleyStealth.word("try_none"))
		return r
	var out := String(r["outcome"])
	var line := ""
	match out:
		"SET_PIN":
			line = ValleyStealth.word("try_set", {"n": int(r["pin_count"]) - int(r["pins_set"])})
		"UNLOCKED", "ALREADY_UNLOCKED":
			_opened(lv)
			line = ValleyStealth.word("try_open")
		"PICK_SNAP":
			line = ValleyStealth.word("try_snap")
		_:
			line = ValleyStealth.word("try_right" if int(pin["sweet_spot_mdeg"]) > deg else "try_left")
	var th := _state(lv)
	var seen := {}
	if int(th["box_seen"]) != int(th["box_n"]):      # seen at the lock: one charge for one lock
		seen = _seen_at(lv, &"LockPicked", ValleyStealth.num2("box", "noise_m", out, 2.0), false)
		if not seen.is_empty():
			th["box_seen"] = int(th["box_n"])
	if seen.is_empty():
		open_box(lv, line)
	else:
		_tell(lv, seen, line)
	return r


## One blow: open at once, and everybody within earshot looks round.
func break_box(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = break_box_q99(lv)
	ValleyLife.QE("valley_thief_life.break_box", _qt)
	return _qr


func break_box_q99(lv: Node) -> Dictionary:
	_opened(lv)
	var orch: Variant = lv.get(&"hud_orchestrator")
	if orch != null and is_instance_valid(orch):
		orch.call(&"play_ui_foley", &"button_click")
	var line := ValleyStealth.word("box_break_done")
	var seen := _seen_at(lv, &"Vandalism", _bnum("break_m", 20.0), true)
	if seen.is_empty():
		open_box(lv, line)
	else:
		_tell(lv, seen, line)
	return seen


func _opened(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_opened_q99(lv)
	ValleyLife.QE("valley_thief_life._opened", _qt)


func _opened_q99(lv: Node) -> void:
	var th := _state(lv)
	th["box_open"] = true
	th["box_day"] = _law(lv).today()


## A deed at the box that only counts when somebody saw it ({} when nobody did): those within `noise_m` look round first.
func _seen_at(lv: Node, kind: StringName, noise_m: float, upright: bool) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _seen_at_q99(lv, kind, noise_m, upright)
	ValleyLife.QE("valley_thief_life._seen_at", _qt)
	return _qr


func _seen_at_q99(lv: Node, kind: StringName, noise_m: float, upright: bool) -> Dictionary:
	var dl := _dl(lv)
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	var at := ValleyStealth.body_of(lv).global_position
	var rows := ValleyStealth.turned(pr.observers(false, upright), at, noise_m)
	if CrimeWitness.witnesses(dl.ensure(), dl.join_slot(_slot(lv)), 0, at, rows, pr._los).is_empty():
		return {}
	return dl.record(_slot(lv), kind, {"victim": box_owner(lv), "pos": at, "observers": rows, "los": pr._los, "magnitude": 0.4,
		"subkind": "lockbox", "place_key": "market", "by_stealth": true})


## Everything in it: one Theft from its owner. The goods leave the market's stock and go in the pack, marked.
func take_all(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = take_all_q99(lv)
	ValleyLife.QE("valley_thief_life.take_all", _qt)
	return _qr


func take_all_q99(lv: Node) -> Dictionary:
	var dl := _dl(lv)
	var law := _law(lv)
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	var slot := _slot(lv)
	var holds := box_holds(lv)
	var owner := box_owner(lv)
	var who := String(dl.store.first_name(owner))
	var what := _holds_words(holds)
	var coin := int(holds["coin"])
	var at := ValleyStealth.body_of(lv).global_position
	var rec := dl.record(slot, &"Theft", {"victim": owner, "pos": at, "observers": pr.observers(), "los": pr._los, "magnitude": 0.8,
		"coin": coin, "subkind": "lockbox", "place_key": "market", "by_stealth": true})
	var sf := (lv.get(&"session") as ValleySession).surfaces
	for g: String in (holds["goods"] as Dictionary):
		var n := law.pocket(slot, g, int(holds["goods"][g]), 0.5)
		sf.market.stock[StringName(g)] = maxi(0, int(sf.market.stock.get(StringName(g), 0)) - n)
	rec["coin"] = coin
	rec["goods"] = (holds["goods"] as Dictionary).duplicate()
	_state(lv)["box_empty"] = true
	var line := ValleyStealth.word("took", {"who": who, "what": what})
	dl.pocket_coin(rec, coin, ValleyStealth.word("box_name", {"who": who}), line)
	_will_miss(lv, rec, what)
	_tell(lv, rec, line)
	return rec


## Some days after it was opened it is mended, filled and locked again (a new lock).
func _refill(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_refill_q99(lv)
	ValleyLife.QE("valley_thief_life._refill", _qt)


func _refill_q99(lv: Node) -> void:
	var law := _law(lv)
	if law == null:
		return
	var th := law.thief(_slot(lv))
	if bool(th["box_open"]) and law.today() - int(th["box_day"]) >= int(_bnum("refill_days", 3.0)):
		_heist(lv)._locks.erase(BOX_ID % int(th["box_n"]))
		th["box_n"] = int(th["box_n"]) + 1
		th["box_open"] = false
		th["box_empty"] = false
		th["box_day"] = -1


# ------------------------------------------------------------------ the hooded man's picks

static func pick_offer(lv: Node, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = pick_offer_q99(lv, slot)
	ValleyLife.QE("valley_thief_life.pick_offer", _qt)
	return _qr


static func pick_offer_q99(lv: Node, slot: int) -> Dictionary:
	var p: Dictionary = ValleyStealth.doc().get("picks", {})
	var have := picks_left(lv)
	if have >= int(p.get("enough", 4)):
		return {}
	var price := int(p.get("price", 12))
	return {"id": "buy_picks", "text": ValleyStealth.word("picks_row", {"n": int(p.get("count", 2)), "sum": VoiceWords.money(price)}),
		"enabled": _law(lv).purse(slot) >= price, "hint": ValleyStealth.word("picks_hint", {"n": have})}


static func buy_picks(lv: Node, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = buy_picks_q99(lv, slot)
	ValleyLife.QE("valley_thief_life.buy_picks", _qt)
	return _qr


static func buy_picks_q99(lv: Node, slot: int) -> Dictionary:
	var p: Dictionary = ValleyStealth.doc().get("picks", {})
	var price := int(p.get("price", 12))
	var sum := VoiceWords.money(price)
	if _law(lv).purse(slot) < price:
		return {"ok": false, "line": ValleyStealth.word("picks_poor", {"sum": sum})}
	_law(lv).pay(slot, -price)
	_heist(lv).add_picks(slot, int(p.get("count", 2)))
	return {"ok": true, "line": ValleyStealth.word("picks_bought", {"sum": sum, "n": int(p.get("count", 2))})}


# ------------------------------------------------------------------ the card and the words

func _present(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_q99(lv, kind, spec)
	ValleyLife.QE("valley_thief_life._present", _qt)
	return _qr


func _present_q99(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	var orch: Variant = lv.get(&"hud_orchestrator")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "ThiefCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(func() -> void: _kind = "")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot(lv))
	_kind = kind
	var a := ValleyStealth.body_of(lv)
	_low = _low or (a != null and a.crouched)
	spec["show_hints"] = true
	spec["realm_material"] = "forge_iron"
	return _card.present(spec)


## For the HUD's eye (ValleyAwareness): {victim: who is no witness of it} while his hand is at somebody's pocket or the
## box, else {}.
static func wrong_card(lv: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = wrong_card_q99(lv)
	ValleyLife.QE("valley_thief_life.wrong_card", _qt)
	return _qr


static func wrong_card_q99(lv: Node) -> Dictionary:
	var me := of(lv)
	if me != null and me.is_open() and me._kind == "pockets":
		return {"victim": int(_dl(lv).store.person_by_key(StringName(me._mark)))}
	return {"victim": box_owner(lv)} if at_box(lv) else {}


func is_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_open_q99()
	ValleyLife.QE("valley_thief_life.is_open", _qt)
	return _qr


func is_open_q99() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open() and _kind != ""


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q99(id, lv_ref)
	ValleyLife.QE("valley_thief_life._on_choice", _qt)


func _on_choice_q99(id: String, lv_ref: WeakRef) -> void:
	var lv := lv_ref.get_ref() as Node
	if lv == null or not is_instance_valid(lv):
		return
	var kind := _kind
	_card.dismiss()
	_kind = ""
	if id == "leave":
		return
	match kind:
		"pockets":
			lift(lv, id.trim_prefix("lift:"))
		"lock":
			if id == "break":
				break_box(lv)
			else:
				try_lock(lv, int(id.get_slice(":", 1)))
		"open_box":
			take_all(lv)


func _say(lv: Node, line: String) -> void:
	var _qt := ValleyLife.QB()
	_say_q99(lv, line)
	ValleyLife.QE("valley_thief_life._say", _qt)


func _say_q99(lv: Node, line: String) -> void:
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if line != "" and hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)


## What he did, and where he stands for it (ValleyDeedsPresenter's own words: who saw, whether the watch comes).
func _tell(lv: Node, rec: Dictionary, line: String) -> void:
	var _qt := ValleyLife.QB()
	_tell_q99(lv, rec, line)
	ValleyLife.QE("valley_thief_life._tell", _qt)


func _tell_q99(lv: Node, rec: Dictionary, line: String) -> void:
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	_say(lv, (line + " " + pr.where_you_stand(rec)).strip_edges())
	pr.deed_done.emit(rec)


func on_valley_tick(lv: Node, dt: float) -> void:
	var _qt := ValleyLife.QB()
	on_valley_tick_q99(lv, dt)
	ValleyLife.QE("valley_thief_life.on_valley_tick", _qt)


func on_valley_tick_q99(lv: Node, dt: float) -> void:
	_hold_low(lv)
	_t += dt
	if _t < TICK_S:
		return
	_t = 0.0
	_missed(lv)
	_refill(lv)
	_draw(lv)


## The keys are the card's while it is up, so the crouch he holds is let go: he stays down till it closes, and then his
## own key says again how he stands.
func _hold_low(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_hold_low_q99(lv)
	ValleyLife.QE("valley_thief_life._hold_low", _qt)


func _hold_low_q99(lv: Node) -> void:
	if not _low:
		return
	var a := ValleyStealth.body_of(lv)
	if a == null:
		_low = false
		return
	if is_open():
		a.want_crouch = true
		return
	_low = false
	a.want_crouch = false
	var pc: Variant = lv.get(&"player_ctrl")
	if pc is PlayerController and is_instance_valid(pc):
		(pc as PlayerController)._sent.erase(&"crouch")


func _draw(lv: Node) -> void:
	var _qt := ValleyLife.QB()
	_draw_q99(lv)
	ValleyLife.QE("valley_thief_life._draw", _qt)


func _draw_q99(lv: Node) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var b := box_at(lv)
	if _box != null and is_instance_valid(_box):
		_box.visible = b != Vector3.INF
		return
	if b == Vector3.INF:
		return
	_box = AiVoxelModels.make("guild_strongbox", true)
	if _box == null:
		return
	_box.name = "StallStrongbox"
	_box.position = b
	var keep := _residents(lv).places.anchor("market", "stall_vendor", int(_bnum("stall", 0.0)))
	_box.rotation.y = atan2(keep.x - b.x, keep.y - b.z) + PI      # its lock away from the counter
	PropSolids.on(_box, "guild_strongbox")
	lv.add_child(_box)
