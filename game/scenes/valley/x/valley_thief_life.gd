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
const PLACES := 5                 # where a pin of a plain lock can be tried: 18, 54, 90, 126, 162 degrees (places_of)
const LOCKS := "towns/locks.json"
const KEY := "box_key"
const WARE := "ware:"             # a thing off a house's shelf: ware:<kind of house>:<row>
const BOX_ID := "stall_box_%d"

static var _kinds: Dictionary = {}

var last_line := ""               # tests: the last thing said to the player here
var last_odds := 0.0              # tests: the odds of the last pocket tried
var _card: InteractionCardPresenter = null
var _kind := ""
var _mark := ""                   # the key of whose pockets the card shows
var _stood_low := false           # he was crouched before a house's card came up
var _low := false                 # he was crouched when the card opened: he stays so while it is up
var _t := 0.0
var _box: Node3D = null


static func of(lv: Node) -> ValleyThiefLife:
	var vl := ValleyLife.of(lv)
	return vl.provider("thief") as ValleyThiefLife if vl != null else null


static func _law(lv: Node) -> ValleyLaw:
	return ValleyLaw.of(lv.get(&"session")) if lv.get(&"session") != null else null


static func _dl(lv: Node) -> ValleyDeeds:
	var s: Object = lv.get(&"session")
	return s.get(&"deeds") as ValleyDeeds if s != null else null


static func _residents(lv: Node) -> ValleyResidents:
	var d: Variant = lv.get(&"ai_director")
	return (d as AiDirector).residents if d is AiDirector and is_instance_valid(d) else null


## {name, value} of stolen goods `id` as a fence knows them: a belonging (stealth.json) or a market good; {} for neither.
static func kind_of(id: String) -> Dictionary:
	if _kinds.is_empty():
		for role: Variant in (ValleyStealth.doc().get("pockets", {}) as Dictionary).values():
			for it: Dictionary in (role as Array):
				_kinds[String(it["id"])] = {"name": String(it["name"]), "value": int(it["value"])}
		for g: StringName in ValleySurfaces.BASE_PRICES:
			_kinds[String(g)] = {"name": ValleySurfaces.display_name(g).to_lower(), "value": int(ValleySurfaces.BASE_PRICES[g])}
	if id.begins_with(WARE) and not _kinds.has(id):
		_kinds[id] = _ware(id.get_slice(":", 1), id.get_slice(":", 2))
	return _kinds.get(id, {})


## A row of a town house's shelf as the fence knows it: its own words, half its price, never above ware_max.
static func _ware(house: String, row: String) -> Dictionary:
	var k := TownCatalog.kind(house)
	var rows: Array = (k.get("stock", []) as Array).duplicate()
	for more: Variant in (k.get("wealth", []) as Array) + (k.get("culture", {}) as Dictionary).values():
		rows.append_array((more as Dictionary).get("add", []) as Array)
	for r: Dictionary in rows:
		if String(r.get("id", "")) == row:
			return {"name": String(r["words"]), "value": clampi(int(r["price"]) / 2, 1, int(lock_doc().get("ware_max", 20)))}
	return {}


# ------------------------------------------------------------------ locks, whoever's they are (this box, a town's houses: TownLocks)

static func lock_doc() -> Dictionary:
	var d: Variant = ThemeData.cached_json(LOCKS)
	return d as Dictionary if d is Dictionary else {}


## The lock somebody of these means pays for: "plain" or "fine".
static func tier_of(means: int) -> String:
	return "fine" if means >= int(lock_doc().get("fine_from", 1 << 30)) else "plain"


static func tier(name: String) -> Dictionary:
	return (lock_doc().get("tiers", {}) as Dictionary).get(name, {}) as Dictionary


static func lock_word(key: String, vars := {}) -> String:
	return String((lock_doc().get("words", {}) as Dictionary).get(key, "")).format(vars)


## In how many places the pick is tried at a lock of the model's tier `t`: as few as leave none of its catches out of reach.
static func places_of(t: String) -> int:
	var half := int((LockpickTrapStealthSim.LOCK_TIERS[t] as Dictionary)["sweet_half_mdeg"]) + int((LockpickTrapStealthSim.PICK_TIERS["iron_pick"] as Dictionary)["forgiveness_mdeg"])
	for n: int in [PLACES, 7, 9]:
		if 90000 / n <= half:
			return n
	return 9


## One try of the pick at place `i` of the lock `id`: the sim's own answer {ok, outcome}, with `line`: what his fingers tell him.
static func probe(lv: Node, id: String, i: int) -> Dictionary:
	var h := _heist(lv)
	var before := h.get_lock_state(id)
	var t := String(before["tier"])
	var pin: Dictionary = (before["pins"] as Array)[int(before["active_pin_index"])]
	var n := places_of(t)
	var deg := (90000 + 180000 * clampi(i, 0, n - 1)) / n
	var r := h.apply_lockpick_tension(_slot(lv), id, deg, int((LockpickTrapStealthSim.LOCK_TIERS[t] as Dictionary)["ideal_torque_milli"]))
	match String(r.get("outcome", "")):
		"":
			r["line"] = ValleyStealth.word("try_none")
		"SET_PIN":
			r["line"] = ValleyStealth.word("try_set", {"n": int(r["pin_count"]) - int(r["pins_set"])})
		"UNLOCKED", "ALREADY_UNLOCKED":
			r["line"] = ValleyStealth.word("try_open")
		"PICK_SNAP":
			r["line"] = ValleyStealth.word("try_snap")
		"FALSE_SET":
			r["line"] = ValleyStealth.word("try_false")
		_:
			r["line"] = ValleyStealth.word("try_right" if int(pin["sweet_spot_mdeg"]) > deg else "try_left")
	return r


## The card's rows for a lock of tier `t`: every place to try, `prefix` before its number.
static func try_rows(t: String, picks: int, prefix := "try:") -> Array:
	var out: Array = []
	var n := places_of(t)
	for i in n:
		out.append({"id": "%s%d" % [prefix, i], "text": ValleyStealth.word_at("try" if n == PLACES else "try_%d" % n, i), "enabled": picks > 0, "hint": ""})
	return out


static func _list(parts: Array) -> String:
	if parts.size() < 2:
		return String(parts[0]) if not parts.is_empty() else ""
	return ", ".join(PackedStringArray(parts.slice(0, parts.size() - 1))) + " and " + String(parts[parts.size() - 1])


static func _their(store: Object, pid: int, form: int) -> String:      # 0 her, 1 them
	var sex := clampi(int(store.persons[pid].sex), 0, 2)
	return (["her", "his", "their"] if form == 0 else ["her", "him", "them"])[sex]


# ------------------------------------------------------------------ whose pocket

## The person close by whom he could reach now: {agent, pid, ok, why}. `ok`: crouched and behind them. {} with nobody.
## It is `want` (their key) while they are in reach: whom the words named. Else whom the prompt beside it names ("Talk to
## Harl"), else the one he looks at.
static func mark(lv: Node, want := "") -> Dictionary:
	var a := ValleyStealth.body_of(lv)
	var r := _residents(lv)
	var dl := _dl(lv)
	if a == null or r == null or dl == null or dl.store == null or a.is_riding() or a.is_down() or bool(lv.get(&"_in_dungeon")):
		return {}
	var at := a.global_position
	var fwd := KeyChoice.look_in(lv, a)
	var best: ValleyResidents.Agent = null
	var reach := ValleyStealth.num("purse", "reach_m", 1.8)
	var bd := INF
	var beside: Dictionary = lv.get(&"last_interact_target") if lv.get(&"last_interact_target") is Dictionary else {}
	if want == "" and String(beside.get("kind", "")) == "talk":
		want = String(beside["key"])
	for g: ValleyResidents.Agent in r.agents:
		if (g.phase != ValleyResidents.PH_AT and g.phase != ValleyResidents.PH_WALK) or g.age == "child":
			continue
		var to := Vector2(g.pos.x - at.x, g.pos.z - at.z)
		if to.length() >= reach or absf(g.pos.y - at.y) >= 1.5:
			continue
		if g.key == want:
			best = g
			break
		if to.normalized().dot(Vector2(fwd.x, fwd.z)) > 0.3 and KeyChoice.eyed(Vector3(to.x, 0.0, to.y), fwd) < bd:
			bd = KeyChoice.eyed(Vector3(to.x, 0.0, to.y), fwd)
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


static var _worded := ""               # whom the prompt last offered to lift from: the key goes for them


## The words of the interact key with the steal key's beside them, when crouched behind somebody.
static func with_steal(lv: Node, use_words: String) -> String:
	var a := ValleyStealth.body_of(lv)
	_worded = ""
	if a == null or not a.crouched:
		return use_words
	var m := mark(lv)
	if m.is_empty() or not bool(m["ok"]):
		return use_words
	_worded = (m["agent"] as ValleyResidents.Agent).key
	var w := ValleyStealth.word("prompt_lift", {"who": _dl(lv).store.first_name(int(m["pid"]))})
	return w if use_words == "" else use_words + "   " + w


## The steal key in the walked valley.
func steal_key(lv: Node) -> void:
	var law := _law(lv)
	if law == null or ValleyTalk.of(lv).is_open() or law.serving(_slot(lv)):
		return
	if at_box(lv):
		open_box(lv)
		return
	var m := mark(lv, _worded)
	if m.is_empty():
		return
	if not bool(m["ok"]):
		var st: Object = _dl(lv).store
		_say(lv, ValleyStealth.word(String(m["why"]), {"who": st.first_name(int(m["pid"])), "them": _their(st, int(m["pid"]), 1)}))
		return
	open_pockets(lv, m)


static func _slot(lv: Node) -> int:
	return int(lv.get(&"local_slot"))


## What `pid` has about him today: his purse (a share of his real coin) and two belongings, as PickpocketSim keeps them.
static func pockets(lv: Node, pid: int) -> Array[Dictionary]:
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
	var th := _state(lv)
	if pid == box_owner(lv) and not bool(th["box_open"]) and int(th["box_key"]) != int(th["box_n"]):      # whose the strongbox is has its key about them
		out.append({"item_id": KEY, "name": ValleyStealth.word("key_name"), "value_cp": 1, "weight_kg": 0.05})      # (a pocket with a worthless thing in it is no pocket to the sim)
	return out


## PickpocketSim's own odds for `item_id` out of the pockets of `m`, from where he stands and in this light.
## A purse is never felt by whoever has the perk (cloud SK, roguery.act_purse): only eyes can give him away then.
func odds(lv: Node, m: Dictionary, items: Array[Dictionary], item_id: String) -> float:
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
	var me := ValleyStealth.body_of(lv)
	me.face_yaw = ResidentTalk.yaw_toward(me.global_position, (m["agent"] as ValleyResidents.Agent).pos)
	return _present(lv, "pockets", {"title": ValleyStealth.word("lift_title", {"who": who}), "subtitle": ValleyStealth.word("lift_sub"),
		"body": ValleyStealth.word("lift_body", {"who": who}) + " " + ValleyStealth.word_at("looking", ValleyStealth.look(lv)), "choices": choices})


## The hand goes in. Who notices is the witness rule's to say; the owner also feels a clumsy finger (the sim's odds).
func lift(lv: Node, item_id: String) -> Dictionary:
	var dl := _dl(lv)
	var st: Object = dl.store
	var law := _law(lv)
	var slot := _slot(lv)
	var m := mark(lv, _mark)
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
	elif item_id == KEY:
		_state(lv)["box_key"] = int(_state(lv)["box_n"])
	else:
		law.pocket(slot, item_id, 1, float(it["weight_kg"]))
	_will_miss(lv, rec, what if not purse else VoiceWords.money(coin))
	_tell(lv, rec, ValleyStealth.word("lifted", {"who": who, "what": what}))
	return rec


# ------------------------------------------------------------------ who misses what

## Nobody saw it: its owner notices some hours later that it is gone (told then, _missed).
func _will_miss(lv: Node, rec: Dictionary, what: String) -> void:
	if bool(rec.get("identified", true)) or int(rec.get("event", 0)) == 0:
		return
	var h: Array = (ValleyStealth.doc().get("purse", {}) as Dictionary).get("miss_h", [1, 3])
	var pid := int(rec["victim"])
	var hours := RealmRng.draw_int_range(_dl(lv).store_seed, pid, RealmRng.STREAM_PPL_WITNESS, int(rec["tick"]), 0x52, int(h[0]), int(h[1]))
	(_law(lv).thief(_slot(lv))["missing"] as Array).append({"ev": int(rec["event"]), "who": pid, "at": int(rec["tick"]) + hours * 60, "what": what})


func _missed(lv: Node) -> void:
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
		if who == 0 and String(m.get("by", "")) != "":      # a house of the town (TownLocks): its keeper by name
			var found := lock_word("missed", {"who": String(m["by"]).get_slice(" ", 0), "what": String(m["what"])})
			_say(lv, found)
			law._journal(_slot(lv), ValleyStealth.word("missed_title"), found)
			continue
		if not st.persons.has(who) or not st.events.has(int(m["ev"])) or (int(st.persons[who].flags) & ValleyDeeds.E.P_ALIVE) == 0:
			continue
		st.add_info(who, int(m["ev"]), 0, 200, 0, 0, 200)      # he knows he was robbed; the deed names nobody
		var line := ValleyStealth.word("missed_box" if String(st.token(int(st.events[int(m["ev"])].subkind))) == "lockbox" else "missed",
			{"who": st.first_name(who), "what": String(m["what"])})
		_say(lv, line)
		law._journal(_slot(lv), ValleyStealth.word("missed_title"), line)


# ------------------------------------------------------------------ the strongbox

static func _bnum(key: String, fallback: float) -> float:
	return ValleyStealth.num("box", key, fallback)


static func _bcfg() -> Dictionary:
	return ValleyStealth.doc().get("box", {})


## Whose box it is: the first of its owners alive (0: nobody's, no box).
static func box_owner(lv: Node) -> int:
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
	var a := ValleyStealth.body_of(lv)
	var b := box_at(lv)
	return a != null and b != Vector3.INF and Vector2(a.global_position.x - b.x, a.global_position.z - b.z).length() <= BOX_REACH_M \
		and box_owner(lv) != 0 and not bool(_state(lv).get("box_empty", false))


static func _state(lv: Node) -> Dictionary:
	var law := _law(lv)
	return law.thief(_slot(lv)) if law != null else {}


static func _heist(lv: Node) -> LockpickTrapStealthSim:
	return (lv.get(&"session") as ValleySession).ensure_heist_sim(_slot(lv))


## The lock it wears now (a new one each time it is filled again).
static func _lock(lv: Node) -> String:
	var id := BOX_ID % int(_state(lv)["box_n"])
	var h := _heist(lv)
	if h.get_lock_state(id).is_empty():
		var b := box_at(lv)
		var t := tier(tier_of(int(_dl(lv).store.persons[box_owner(lv)].wealth) / ValleyDeeds.E.FX_ONE))
		h.add_lock(id, String(t.get("lock", _bcfg().get("lock", "padlock_iron"))), int(b.x * 1000.0), int(b.z * 1000.0), String(_dl(lv).store.first_name(box_owner(lv))))
	return id


## What lies in it: the stall's own goods, as many as the market really has, and a share of its owner's coin.
static func box_holds(lv: Node) -> Dictionary:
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
	var parts: Array = []
	for g: String in (h["goods"] as Dictionary):
		var n := int(h["goods"][g])
		parts.append(String(kind_of(g)["name"]) if n == 1 else "%d of %s" % [n, String(kind_of(g)["name"])])
	if int(h["coin"]) > 0:
		parts.append(VoiceWords.money(int(h["coin"])))
	return _list(parts)


static func picks_left(lv: Node) -> int:
	var sd := _heist(lv).get_slot_state(_slot(lv))
	return int((sd.get("pick_inventory", {}) as Dictionary).get(String(sd.get("active_pick_tier", "")), 0))


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var b := box_at(lv)
	if b == Vector3.INF or Vector2(pos.x - b.x, pos.z - b.z).length() > 4.0 or box_owner(lv) == 0:
		return []
	return [{"id": "thief:box", "pos": Vector3(b.x, pos.y, b.z), "reach": BOX_REACH_M, "fixed": true}]


func interact_prompt(lv: Node, _t2: Dictionary) -> String:
	var th := _state(lv)
	var key := "box_prompt_empty" if bool(th["box_empty"]) else ("box_prompt_open" if bool(th["box_open"]) else "box_prompt")
	return ValleyStealth.word(key, {"who": _dl(lv).store.first_name(box_owner(lv))})


func use_interact_target(lv: Node, _t2: Dictionary) -> bool:
	open_box(lv)
	return true


## The box's card: its lock (where to try the pick, or break it), or what lies in it. `line`: what the last try told.
func open_box(lv: Node, line := "") -> Dictionary:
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
	spec["body"] = ValleyStealth.word("box_body" if places_of(String(lk["tier"])) == PLACES else "box_body_fine", v) + " " + (line if line != "" else (ValleyStealth.word("try_first", {"n": left}) if picks > 0 else ValleyStealth.word("try_none")))
	spec["facts"] = [{"k": ValleyStealth.word("fact_picks"), "v": str(picks)}, look]
	var choices: Array = []
	if int(th["box_key"]) == int(th["box_n"]):
		choices.append({"id": "key", "text": lock_word("key_row"), "enabled": true, "hint": lock_word("key_hint_taken")})
	choices.append_array(try_rows(String(lk["tier"]), picks))
	choices.append({"id": "break", "text": ValleyStealth.word("box_break"), "enabled": true, "hint": ValleyStealth.word("box_break_hint")})
	choices.append({"id": "leave", "text": ValleyStealth.word("box_leave"), "enabled": true, "hint": ""})
	spec["choices"] = choices
	return _present(lv, "lock", spec)


## One try of the pick at place `i`. What it tells is the sim's own answer; each try is heard as far as the sim's noise.
func try_lock(lv: Node, i: int) -> Dictionary:
	var r := probe(lv, _lock(lv), i)
	var line := String(r["line"])
	if not bool(r.get("ok", false)):
		open_box(lv, line)
		return r
	var out := String(r["outcome"])
	if out in ["UNLOCKED", "ALREADY_UNLOCKED"]:
		_opened(lv)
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
	var th := _state(lv)
	th["box_open"] = true
	th["box_day"] = _law(lv).today()


## The witness rows of those who would see him at it here and now, after `noise_m` made them look round; [] when nobody does.
static func eyes_on(lv: Node, noise_m: float, upright: bool) -> Array:
	var dl := _dl(lv)
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	var at := ValleyStealth.body_of(lv).global_position
	var rows := ValleyStealth.turned(pr.observers(false, upright), at, noise_m)
	return [] if CrimeWitness.witnesses(dl.ensure(), dl.join_slot(_slot(lv)), 0, at, rows, pr._los).is_empty() else rows


## A deed at the box that only counts when somebody saw it ({} when nobody did): those within `noise_m` look round first.
func _seen_at(lv: Node, kind: StringName, noise_m: float, upright: bool) -> Dictionary:
	var dl := _dl(lv)
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	var at := ValleyStealth.body_of(lv).global_position
	var rows := eyes_on(lv, noise_m, upright)
	if rows.is_empty():
		return {}
	return dl.record(_slot(lv), kind, {"victim": box_owner(lv), "pos": at, "observers": rows, "los": pr._los, "magnitude": 0.4,
		"subkind": "lockbox", "place_key": "market", "by_stealth": true})


## Everything in it: one Theft from its owner. The goods leave the market's stock and go in the pack, marked.
func take_all(lv: Node) -> Dictionary:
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
	var p: Dictionary = ValleyStealth.doc().get("picks", {})
	var have := picks_left(lv)
	if have >= int(p.get("enough", 4)):
		return {}
	var price := int(p.get("price", 12))
	return {"id": "buy_picks", "text": ValleyStealth.word("picks_row", {"n": int(p.get("count", 2)), "sum": VoiceWords.money(price)}),
		"enabled": _law(lv).purse(slot) >= price, "hint": ValleyStealth.word("picks_hint", {"n": have})}


static func buy_picks(lv: Node, slot: int) -> Dictionary:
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
	var me := of(lv)
	if me != null and me.is_open() and me._kind == "pockets":
		return {"victim": int(_dl(lv).store.person_by_key(StringName(me._mark)))}
	return {"victim": box_owner(lv)} if at_box(lv) else {}


func is_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open() and _kind != ""


func _on_choice(id: String, lv_ref: WeakRef) -> void:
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
			elif id == "key":
				_opened(lv)
				open_box(lv, lock_word("key_turn"))
			else:
				try_lock(lv, int(id.get_slice(":", 1)))
		"open_box":
			take_all(lv)


func _say(lv: Node, line: String) -> void:
	last_line = line
	var hud: Variant = lv.get(&"hud")
	if line != "" and hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)


## What he did, and where he stands for it (ValleyDeedsPresenter's own words: who saw, whether the watch comes).
func _tell(lv: Node, rec: Dictionary, line: String) -> void:
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	_say(lv, (line + " " + pr.where_you_stand(rec)).strip_edges())
	pr.deed_done.emit(rec)


func on_valley_tick(lv: Node, dt: float) -> void:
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
	var a := ValleyStealth.body_of(lv)
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	var at_door := tl != null and tl.card_open()      # at a house's back door (TownLocks) as at the strongbox
	_low = _low or (at_door and _stood_low)
	if not at_door and not is_open():
		_stood_low = a != null and a.crouched
	if not _low:
		return
	if a == null:
		_low = false
		return
	if is_open() or at_door:
		a.want_crouch = true
		return
	_low = false
	a.want_crouch = false
	var pc: Variant = lv.get(&"player_ctrl")
	if pc is PlayerController and is_instance_valid(pc):
		(pc as PlayerController)._sent.erase(&"crouch")


func _draw(lv: Node) -> void:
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
