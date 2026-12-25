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
	var zzt := Time.get_ticks_usec()
	var vl := ValleyLife.of(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd of:34")
	return vl.provider("thief") as ValleyThiefLife if vl != null else null


static func _law(lv: Node) -> ValleyLaw:
	var zzt := Time.get_ticks_usec()
	return ValleyLaw.of(lv.get(&"session")) if lv.get(&"session") != null else null


static func _dl(lv: Node) -> ValleyDeeds:
	var zzt := Time.get_ticks_usec()
	var s: Object = lv.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _dl:43")
	return s.get(&"deeds") as ValleyDeeds if s != null else null


static func _residents(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var d: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _residents:48")
	return (d as AiDirector).residents if d is AiDirector and is_instance_valid(d) else null


## {name, value} of stolen goods `id` as a fence knows them: a belonging (stealth.json) or a market good; {} for neither.
static func kind_of(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _kinds.is_empty():
		for role: Variant in (ValleyStealth.doc().get("pockets", {}) as Dictionary).values():
			for it: Dictionary in (role as Array):
				_kinds[String(it["id"])] = {"name": String(it["name"]), "value": int(it["value"])}
		for g: StringName in ValleySurfaces.BASE_PRICES:
			_kinds[String(g)] = {"name": ValleySurfaces.display_name(g).to_lower(), "value": int(ValleySurfaces.BASE_PRICES[g])}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd kind_of:59")
	return _kinds.get(id, {})


static func _list(parts: Array) -> String:
	var zzt := Time.get_ticks_usec()
	if parts.size() < 2:
		return String(parts[0]) if not parts.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _list:65")
	return ", ".join(PackedStringArray(parts.slice(0, parts.size() - 1))) + " and " + String(parts[parts.size() - 1])


static func _their(store: Object, pid: int, form: int) -> String:      # 0 her, 1 them
	var zzt := Time.get_ticks_usec()
	var sex := clampi(int(store.persons[pid].sex), 0, 2)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _their:70")
	return (["her", "his", "their"] if form == 0 else ["her", "him", "them"])[sex]


# ------------------------------------------------------------------ whose pocket

## The person close by whom he could reach now: {agent, pid, ok, why}. `ok`: crouched and behind them. {} with nobody.
static func mark(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var a := ValleyStealth.body_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:78")
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:79")
	var dl := _dl(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:80")
	if a == null or r == null or dl == null or dl.store == null or a.is_riding() or a.is_down() or bool(lv.get(&"_in_dungeon")):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:82")
	var at := a.global_position
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:83")
	var fwd := Vector2(sin(a.face_yaw), cos(a.face_yaw))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:84")
	var best: ValleyResidents.Agent = null
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:85")
	var bd := ValleyStealth.num("purse", "reach_m", 1.8)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:86")
	for g: ValleyResidents.Agent in r.agents:
		if (g.phase != ValleyResidents.PH_AT and g.phase != ValleyResidents.PH_WALK) or g.age == "child":
			continue
		var to := Vector2(g.pos.x - at.x, g.pos.z - at.z)
		if to.length() < bd and absf(g.pos.y - at.y) < 1.5 and to.normalized().dot(fwd) > 0.3:
			bd = to.length()
			best = g
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:93")
	if best == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:95")
	var pid := int(dl.store.person_by_key(StringName(best.key)))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:96")
	if pid == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:98")
	var out := {"agent": best, "pid": pid, "ok": false, "why": ""}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:99")
	var back := Vector2(at.x - best.pos.x, at.z - best.pos.z).normalized().dot(Vector2(sin(best.yaw), cos(best.yaw))) < 0.1
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:100")
	out["why"] = "stand_up" if not a.crouched else ("" if back else "face_him")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:101")
	out["ok"] = String(out["why"]) == ""
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd mark:102")
	return out


## The words of the interact key with the steal key's beside them, when crouched behind somebody.
static func with_steal(lv: Node, use_words: String) -> String:
	var zzt := Time.get_ticks_usec()
	var a := ValleyStealth.body_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd with_steal:108")
	if a == null or not a.crouched:
		return use_words
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd with_steal:110")
	var m := mark(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd with_steal:111")
	if m.is_empty() or not bool(m["ok"]):
		return use_words
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd with_steal:113")
	var w := ValleyStealth.word("prompt_lift", {"who": _dl(lv).store.first_name(int(m["pid"]))})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd with_steal:114")
	return w if use_words == "" else use_words + "   " + w


## The steal key in the walked valley.
func steal_key(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var law := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd steal_key:120")
	if law == null or ValleyTalk.of(lv).is_open() or law.serving(_slot(lv)):
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd steal_key:122")
	if at_box(lv):
		open_box(lv)
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd steal_key:125")
	var m := mark(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd steal_key:126")
	if m.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd steal_key:128")
	if not bool(m["ok"]):
		var st: Object = _dl(lv).store
		_say(lv, ValleyStealth.word(String(m["why"]), {"who": st.first_name(int(m["pid"])), "them": _their(st, int(m["pid"]), 1)}))
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd steal_key:132")
	open_pockets(lv, m)


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


## What `pid` has about him today: his purse (a share of his real coin) and two belongings, as PickpocketSim keeps them.
static func pockets(lv: Node, pid: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:142")
	var st: Object = _dl(lv).store
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:143")
	var p: Dictionary = ValleyStealth.doc().get("purse", {})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:144")
	var have := maxi(0, int(st.persons[pid].wealth) / ValleyDeeds.E.FX_ONE)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:145")
	var coin := mini(have, ValleyDeeds.lift_coin(lv.get(&"session"), _slot(lv), mini(have / maxi(1, int(p.get("share", 6))), int(p.get("max", 15)))))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:146")
	if coin > 0:
		out.append({"item_id": "purse", "name": "purse", "value_cp": coin, "weight_kg": 0.25})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:148")
	var all: Array = (ValleyStealth.doc().get("pockets", {}) as Dictionary).get(String(st.token(int(st.persons[pid].role))), [])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:149")
	var day := int(st.tick) / 1440
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:150")
	var first := RealmRng.draw_int_range(_dl(lv).store_seed, pid, RealmRng.STREAM_PPL_WITNESS, day, 0x51, 0, maxi(0, all.size() - 1)) if not all.is_empty() else 0
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:151")
	for i in mini(int(p.get("items", 2)), all.size()):
		var it: Dictionary = all[(first + i) % all.size()]
		out.append({"item_id": String(it["id"]), "name": String(it["name"]), "value_cp": int(it["value"]), "weight_kg": float(it["kg"])})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pockets:154")
	return out


## PickpocketSim's own odds for `item_id` out of the pockets of `m`, from where he stands and in this light.
## A purse is never felt by whoever has the perk (cloud SK, roguery.act_purse): only eyes can give him away then.
func odds(lv: Node, m: Dictionary, items: Array[Dictionary], item_id: String) -> float:
	var zzt := Time.get_ticks_usec()
	if item_id == "purse" and SkActs.has_act(lv.get(&"session"), _slot(lv), "roguery.act_purse"):      # theme-lint: ok (a perk's effect key)
		return 1.0
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:162")
	var a := ValleyStealth.body_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:163")
	var g: ValleyResidents.Agent = m["agent"]
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:164")
	var clock := _residents(lv).clock
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:165")
	var dark := WeatherActs.dark01(clock.minute_f()) if clock != null and not ValleyStealth.planted_no_dark else 0.0
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:166")
	var lit := WeHandLight.burning(lv) or ValleyStealth.stands_lit(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:167")
	var sim := StealthSim.new(_dl(lv).store_seed, 0.25, 1.0 - (0.0 if lit else 0.86) * dark)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:168")
	sim.set_actor_slot(_slot(lv), a.global_position, "crouch" if ValleyStealth.crouched(lv) else "stand", false)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:169")
	sim.add_observer(int(m["pid"]), g.speaker, "townsman", g.pos, Vector3(sin(g.yaw), 0.0, cos(g.yaw)))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:170")
	var pp := PickpocketSim.new(_dl(lv).store_seed)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:171")
	pp.set_npc_pocket(int(m["pid"]), items)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd odds:172")
	return float(pp.evaluate_pickpocket(_slot(lv), int(m["pid"]), item_id, sim).get("chance", 0.0))


func open_pockets(lv: Node, m: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Object = _dl(lv).store
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:177")
	var pid := int(m["pid"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:178")
	var who := String(st.first_name(pid))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:179")
	var th := _law(lv).thief(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:180")
	if int((th["lifted"] as Dictionary).get(str(pid), -1)) == int(st.tick) / 1440:
		_say(lv, ValleyStealth.word("one_try", {"who": who, "their": _their(st, pid, 0)}))
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:183")
	var items := pockets(lv, pid)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:184")
	if items.is_empty():
		_say(lv, ValleyStealth.word("empty_pocket", {"who": who}))
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:187")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:188")
	for it: Dictionary in items:
		var c := odds(lv, m, items, String(it["item_id"]))
		var purse := String(it["item_id"]) == "purse"
		choices.append({"id": "lift:" + String(it["item_id"]), "enabled": true,
			"text": ValleyStealth.word("lift_purse" if purse else "lift_item", {"their": _their(st, pid, 0), "sum": VoiceWords.money(int(it["value_cp"])), "what": String(it["name"])}),
			"hint": ValleyStealth.word_at("odds", 0 if c >= 0.75 else (1 if c >= 0.5 else 2))})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:194")
	choices.append({"id": "leave", "text": ValleyStealth.word("lift_leave"), "enabled": true, "hint": ValleyStealth.word("lift_leave_hint")})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:195")
	_mark = (m["agent"] as ValleyResidents.Agent).key
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_pockets:196")
	return _present(lv, "pockets", {"title": ValleyStealth.word("lift_title", {"who": who}), "subtitle": ValleyStealth.word("lift_sub"),
		"body": ValleyStealth.word("lift_body", {"who": who}) + " " + ValleyStealth.word_at("looking", ValleyStealth.look(lv)), "choices": choices})


## The hand goes in. Who notices is the witness rule's to say; the owner also feels a clumsy finger (the sim's odds).
func lift(lv: Node, item_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _dl(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:203")
	var st: Object = dl.store
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:204")
	var law := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:205")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:206")
	var m := mark(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:207")
	var g := _residents(lv).agent(_mark)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:208")
	if m.is_empty() or m["agent"] != g or not bool(m["ok"]):
		_say(lv, ValleyStealth.word("walked_on", {"who": g.speaker.trim_prefix("Watchman ").get_slice(" ", 0) if g != null else ""}))
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:211")
	var pid := int(m["pid"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:212")
	var items := pockets(lv, pid)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:213")
	var it: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:214")
	for x: Dictionary in items:
		if String(x["item_id"]) == item_id:
			it = x
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:217")
	if it.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:219")
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:220")
	var at := ValleyStealth.body_of(lv).global_position
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:221")
	var rows := pr.observers()
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:222")
	last_odds = odds(lv, m, items, item_id)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:223")
	(law.thief(slot)["lifted"] as Dictionary)[str(pid)] = int(st.tick) / 1440
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:224")
	var me := dl.join_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:225")
	var own: Array = rows.filter(func(o: Dictionary) -> bool: return int(o["id"]) == pid)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:226")
	var caught := RealmRng.draw_f01(dl.store_seed, pid, RealmRng.STREAM_PPL_WITNESS, int(st.tick), 0x5E) >= last_odds \
		or not CrimeWitness.witnesses(st, me, 0, at, own, pr._los).is_empty()
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:228")
	var purse := item_id == "purse"
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:229")
	var coin := int(it["value_cp"]) if purse and not caught else 0
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:230")
	var what := ValleyStealth.word("purse_word", {"sum": VoiceWords.money(int(it["value_cp"]))}) if purse else String(it["name"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:231")
	var who := String(st.first_name(pid))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:232")
	var rec := dl.record(slot, &"Pickpocket", {"victim": pid, "pos": at, "observers": rows, "los": pr._los, "magnitude": 0.4,
		"coin": coin, "subkind": "purse", "place_key": "market", "by_stealth": true, "caught": caught})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:234")
	rec["coin"] = coin
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:235")
	rec["item"] = item_id
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:236")
	if caught:
		_tell(lv, rec, ValleyStealth.word("caught", {"who": who}))
		return rec
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:239")
	if purse:
		dl.pocket_coin(rec, coin, ValleyStealth.word("lift_title", {"who": who}), ValleyStealth.word("lifted", {"who": who, "what": what}))
	else:
		law.pocket(slot, item_id, 1, float(it["weight_kg"]))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:243")
	_will_miss(lv, rec, what if not purse else VoiceWords.money(coin))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:244")
	_tell(lv, rec, ValleyStealth.word("lifted", {"who": who, "what": what}))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd lift:245")
	return rec


# ------------------------------------------------------------------ who misses what

## Nobody saw it: its owner notices some hours later that it is gone (told then, _missed).
func _will_miss(lv: Node, rec: Dictionary, what: String) -> void:
	var zzt := Time.get_ticks_usec()
	if bool(rec.get("identified", true)) or int(rec.get("event", 0)) == 0:
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _will_miss:254")
	var h: Array = (ValleyStealth.doc().get("purse", {}) as Dictionary).get("miss_h", [1, 3])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _will_miss:255")
	var pid := int(rec["victim"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _will_miss:256")
	var hours := RealmRng.draw_int_range(_dl(lv).store_seed, pid, RealmRng.STREAM_PPL_WITNESS, int(rec["tick"]), 0x52, int(h[0]), int(h[1]))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _will_miss:257")
	(_law(lv).thief(_slot(lv))["missing"] as Array).append({"ev": int(rec["event"]), "who": pid, "at": int(rec["tick"]) + hours * 60, "what": what})


func _missed(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var law := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _missed:262")
	var dl := _dl(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _missed:263")
	if law == null or dl == null or dl.store == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _missed:265")
	var list: Array = law.thief(_slot(lv))["missing"]
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _missed:266")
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
	var zzt := Time.get_ticks_usec()
	return ValleyStealth.num("box", key, fallback)


static func _bcfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ValleyStealth.doc().get("box", {})


## Whose box it is: the first of its owners alive (0: nobody's, no box).
static func box_owner(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var dl := _dl(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_owner:294")
	if dl == null or dl.store == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_owner:296")
	for k: Variant in (_bcfg().get("owners", []) as Array):
		var id := int(dl.store.person_by_key(StringName(String(k))))
		if id != 0 and (int(dl.store.persons[id].flags) & ValleyDeeds.E.P_ALIVE) != 0:
			return id
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_owner:300")
	return 0


## Where it stands: behind its stall, a step past the keeper's place. INF when there is none here.
static func box_at(lv: Node) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var r := _residents(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_at:306")
	var w: Variant = lv.get(&"world")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_at:307")
	var i := int(_bnum("stall", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_at:308")
	if r == null or r.places == null or not (w is Object) or not is_instance_valid(w) or AwayTown.is_away(lv) \
			or bool(lv.get(&"_in_dungeon")) or r.places.anchor_count("market", "stall_vendor") <= i:
		return Vector3.INF
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_at:311")
	var keep := r.places.anchor("market", "stall_vendor", i)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_at:312")
	var p := keep + (keep - r.places.anchor("market", "stall_front", i)).normalized() * 1.1
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_at:313")
	return Vector3(p.x, float((w as Object).get(&"landscape").call(&"ground_y_at", p.x, p.y)), p.y)


static func at_box(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := ValleyStealth.body_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd at_box:318")
	var b := box_at(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd at_box:319")
	return a != null and b != Vector3.INF and Vector2(a.global_position.x - b.x, a.global_position.z - b.z).length() <= BOX_REACH_M \
		and box_owner(lv) != 0 and not bool(_state(lv).get("box_empty", false))


static func _state(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var law := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _state:325")
	return law.thief(_slot(lv)) if law != null else {}


static func _heist(lv: Node) -> LockpickTrapStealthSim:
	var zzt := Time.get_ticks_usec()
	return (lv.get(&"session") as ValleySession).ensure_heist_sim(_slot(lv))


## The lock it wears now (a new one each time it is filled again).
static func _lock(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var id := BOX_ID % int(_state(lv)["box_n"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _lock:335")
	var h := _heist(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _lock:336")
	if h.get_lock_state(id).is_empty():
		var b := box_at(lv)
		h.add_lock(id, String(_bcfg().get("lock", "padlock_iron")), int(b.x * 1000.0), int(b.z * 1000.0), String(_dl(lv).store.first_name(box_owner(lv))))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _lock:339")
	return id


## What lies in it: the stall's own goods, as many as the market really has, and a share of its owner's coin.
static func box_holds(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"goods": {}, "coin": 0}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_holds:345")
	var sf := (lv.get(&"session") as ValleySession).surfaces
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_holds:346")
	var lines: Array = (lv.call(&"_deeds_presenter") as ValleyDeedsPresenter).stall_cfg().get("lines", [])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_holds:347")
	var i := int(_bnum("stall", 0.0))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_holds:348")
	for g: Variant in ((lines[i % lines.size()] as Array) if not lines.is_empty() else []):
		var n := mini(int(_bnum("each", 1.0)), int(sf.market.stock.get(StringName(String(g)), 0)))
		if n > 0 and not kind_of(String(g)).is_empty():
			out["goods"][String(g)] = n
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_holds:352")
	var st: Object = _dl(lv).store
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_holds:353")
	out["coin"] = clampi(int(st.persons[box_owner(lv)].wealth) / ValleyDeeds.E.FX_ONE / maxi(1, int(_bnum("coin_share", 8.0))), 0, int(_bnum("coin_max", 20.0)))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd box_holds:354")
	return out


static func _holds_words(h: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var parts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _holds_words:359")
	for g: String in (h["goods"] as Dictionary):
		var n := int(h["goods"][g])
		parts.append(String(kind_of(g)["name"]) if n == 1 else "%d of %s" % [n, String(kind_of(g)["name"])])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _holds_words:362")
	if int(h["coin"]) > 0:
		parts.append(VoiceWords.money(int(h["coin"])))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _holds_words:364")
	return _list(parts)


static func picks_left(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var sd := _heist(lv).get_slot_state(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd picks_left:369")
	return int((sd.get("pick_inventory", {}) as Dictionary).get(String(sd.get("active_pick_tier", "")), 0))


func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var b := box_at(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd interact_candidates:374")
	if b == Vector3.INF or Vector2(pos.x - b.x, pos.z - b.z).length() > 4.0 or box_owner(lv) == 0:
		return []
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd interact_candidates:376")
	return [{"id": "thief:box", "pos": Vector3(b.x, pos.y, b.z), "reach": BOX_REACH_M, "fixed": true}]


func interact_prompt(lv: Node, _t2: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var th := _state(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd interact_prompt:381")
	var key := "box_prompt_empty" if bool(th["box_empty"]) else ("box_prompt_open" if bool(th["box_open"]) else "box_prompt")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd interact_prompt:382")
	return ValleyStealth.word(key, {"who": _dl(lv).store.first_name(box_owner(lv))})


func use_interact_target(lv: Node, _t2: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	open_box(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd use_interact_target:387")
	return true


## The box's card: its lock (where to try the pick, or break it), or what lies in it. `line`: what the last try told.
func open_box(lv: Node, line := "") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var th := _state(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:393")
	var who := String(_dl(lv).store.first_name(box_owner(lv)))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:394")
	var v := {"who": who}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:395")
	if bool(th["box_empty"]):
		_say(lv, ValleyStealth.word("box_none", v))
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:398")
	var look := {"k": ValleyStealth.word("fact_look"), "v": ValleyStealth.word_at("looking", ValleyStealth.look(lv))}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:399")
	var spec := {"title": ValleyStealth.word("box_name", v), "subtitle": ValleyStealth.word("box_sub")}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:400")
	if bool(th["box_open"]):
		spec["body"] = (line + " " if line != "" else "") + ValleyStealth.word("box_open_body", {"what": _holds_words(box_holds(lv))})
		spec["facts"] = [look]
		spec["choices"] = [{"id": "take", "text": ValleyStealth.word("box_take"), "enabled": true, "hint": ValleyStealth.word("box_take_hint", v)},
			{"id": "leave", "text": ValleyStealth.word("box_leave"), "enabled": true, "hint": ""}]
		return _present(lv, "open_box", spec)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:406")
	var lk := _heist(lv).get_lock_state(_lock(lv))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:407")
	var left := int(lk["pin_count"]) - int(lk["active_pin_index"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:408")
	var picks := picks_left(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:409")
	spec["body"] = ValleyStealth.word("box_body") + " " + (line if line != "" else (ValleyStealth.word("try_first", {"n": left}) if picks > 0 else ValleyStealth.word("try_none")))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:410")
	spec["facts"] = [{"k": ValleyStealth.word("fact_picks"), "v": str(picks)}, look]
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:411")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:412")
	for i in PLACES:
		choices.append({"id": "try:%d" % i, "text": ValleyStealth.word_at("try", i), "enabled": picks > 0, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:414")
	choices.append({"id": "break", "text": ValleyStealth.word("box_break"), "enabled": true, "hint": ValleyStealth.word("box_break_hint")})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:415")
	choices.append({"id": "leave", "text": ValleyStealth.word("box_leave"), "enabled": true, "hint": ""})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:416")
	spec["choices"] = choices
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd open_box:417")
	return _present(lv, "lock", spec)


## One try of the pick at place `i`. What it tells is the sim's own answer; each try is heard as far as the sim's noise.
func try_lock(lv: Node, i: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var h := _heist(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:423")
	var id := _lock(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:424")
	var before := h.get_lock_state(id)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:425")
	var pin: Dictionary = (before["pins"] as Array)[int(before["active_pin_index"])]
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:426")
	var deg := 18000 + 36000 * clampi(i, 0, PLACES - 1)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:427")
	var r := h.apply_lockpick_tension(_slot(lv), id, deg, int((LockpickTrapStealthSim.LOCK_TIERS[String(before["tier"])] as Dictionary)["ideal_torque_milli"]))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:428")
	if not bool(r.get("ok", false)):
		open_box(lv, ValleyStealth.word("try_none"))
		return r
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:431")
	var out := String(r["outcome"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:432")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:433")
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
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:443")
	var th := _state(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:444")
	var seen := {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:445")
	if int(th["box_seen"]) != int(th["box_n"]):      # seen at the lock: one charge for one lock
		seen = _seen_at(lv, &"LockPicked", ValleyStealth.num2("box", "noise_m", out, 2.0), false)
		if not seen.is_empty():
			th["box_seen"] = int(th["box_n"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:449")
	if seen.is_empty():
		open_box(lv, line)
	else:
		_tell(lv, seen, line)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd try_lock:453")
	return r


## One blow: open at once, and everybody within earshot looks round.
func break_box(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_opened(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd break_box:459")
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd break_box:460")
	if orch != null and is_instance_valid(orch):
		orch.call(&"play_ui_foley", &"button_click")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd break_box:462")
	var line := ValleyStealth.word("box_break_done")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd break_box:463")
	var seen := _seen_at(lv, &"Vandalism", _bnum("break_m", 20.0), true)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd break_box:464")
	if seen.is_empty():
		open_box(lv, line)
	else:
		_tell(lv, seen, line)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd break_box:468")
	return seen


func _opened(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var th := _state(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _opened:473")
	th["box_open"] = true
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _opened:474")
	th["box_day"] = _law(lv).today()


## A deed at the box that only counts when somebody saw it ({} when nobody did): those within `noise_m` look round first.
func _seen_at(lv: Node, kind: StringName, noise_m: float, upright: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _dl(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _seen_at:480")
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _seen_at:481")
	var at := ValleyStealth.body_of(lv).global_position
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _seen_at:482")
	var rows := ValleyStealth.turned(pr.observers(false, upright), at, noise_m)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _seen_at:483")
	if CrimeWitness.witnesses(dl.ensure(), dl.join_slot(_slot(lv)), 0, at, rows, pr._los).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _seen_at:485")
	return dl.record(_slot(lv), kind, {"victim": box_owner(lv), "pos": at, "observers": rows, "los": pr._los, "magnitude": 0.4,
		"subkind": "lockbox", "place_key": "market", "by_stealth": true})


## Everything in it: one Theft from its owner. The goods leave the market's stock and go in the pack, marked.
func take_all(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var dl := _dl(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:492")
	var law := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:493")
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:494")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:495")
	var holds := box_holds(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:496")
	var owner := box_owner(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:497")
	var who := String(dl.store.first_name(owner))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:498")
	var what := _holds_words(holds)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:499")
	var coin := int(holds["coin"])
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:500")
	var at := ValleyStealth.body_of(lv).global_position
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:501")
	var rec := dl.record(slot, &"Theft", {"victim": owner, "pos": at, "observers": pr.observers(), "los": pr._los, "magnitude": 0.8,
		"coin": coin, "subkind": "lockbox", "place_key": "market", "by_stealth": true})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:503")
	var sf := (lv.get(&"session") as ValleySession).surfaces
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:504")
	for g: String in (holds["goods"] as Dictionary):
		var n := law.pocket(slot, g, int(holds["goods"][g]), 0.5)
		sf.market.stock[StringName(g)] = maxi(0, int(sf.market.stock.get(StringName(g), 0)) - n)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:507")
	rec["coin"] = coin
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:508")
	rec["goods"] = (holds["goods"] as Dictionary).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:509")
	_state(lv)["box_empty"] = true
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:510")
	var line := ValleyStealth.word("took", {"who": who, "what": what})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:511")
	dl.pocket_coin(rec, coin, ValleyStealth.word("box_name", {"who": who}), line)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:512")
	_will_miss(lv, rec, what)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:513")
	_tell(lv, rec, line)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd take_all:514")
	return rec


## Some days after it was opened it is mended, filled and locked again (a new lock).
func _refill(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var law := _law(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _refill:520")
	if law == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _refill:522")
	var th := law.thief(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _refill:523")
	if bool(th["box_open"]) and law.today() - int(th["box_day"]) >= int(_bnum("refill_days", 3.0)):
		_heist(lv)._locks.erase(BOX_ID % int(th["box_n"]))
		th["box_n"] = int(th["box_n"]) + 1
		th["box_open"] = false
		th["box_empty"] = false
		th["box_day"] = -1


# ------------------------------------------------------------------ the hooded man's picks

static func pick_offer(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = ValleyStealth.doc().get("picks", {})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pick_offer:535")
	var have := picks_left(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pick_offer:536")
	if have >= int(p.get("enough", 4)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pick_offer:538")
	var price := int(p.get("price", 12))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd pick_offer:539")
	return {"id": "buy_picks", "text": ValleyStealth.word("picks_row", {"n": int(p.get("count", 2)), "sum": VoiceWords.money(price)}),
		"enabled": _law(lv).purse(slot) >= price, "hint": ValleyStealth.word("picks_hint", {"n": have})}


static func buy_picks(lv: Node, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = ValleyStealth.doc().get("picks", {})
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd buy_picks:545")
	var price := int(p.get("price", 12))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd buy_picks:546")
	var sum := VoiceWords.money(price)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd buy_picks:547")
	if _law(lv).purse(slot) < price:
		return {"ok": false, "line": ValleyStealth.word("picks_poor", {"sum": sum})}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd buy_picks:549")
	_law(lv).pay(slot, -price)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd buy_picks:550")
	_heist(lv).add_picks(slot, int(p.get("count", 2)))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd buy_picks:551")
	return {"ok": true, "line": ValleyStealth.word("picks_bought", {"sum": sum, "n": int(p.get("count", 2))})}


# ------------------------------------------------------------------ the card and the words

func _present(lv: Node, kind: String, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var orch: Variant = lv.get(&"hud_orchestrator")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _present:558")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "ThiefCardPresenter"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_choice.bind(weakref(lv)))
		_card.dismissed.connect(func() -> void: _kind = "")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _present:564")
	_card.bind(orch if orch != null and is_instance_valid(orch) else null, _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _present:565")
	_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _present:566")
	var a := ValleyStealth.body_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _present:567")
	_low = _low or (a != null and a.crouched)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _present:568")
	spec["show_hints"] = true
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _present:569")
	spec["realm_material"] = "forge_iron"
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _present:570")
	return _card.present(spec)


## For the HUD's eye (ValleyAwareness): {victim: who is no witness of it} while his hand is at somebody's pocket or the
## box, else {}.
static func wrong_card(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var me := of(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd wrong_card:577")
	if me != null and me.is_open() and me._kind == "pockets":
		return {"victim": int(_dl(lv).store.person_by_key(StringName(me._mark)))}
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd wrong_card:579")
	return {"victim": box_owner(lv)} if at_box(lv) else {}


func is_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open() and _kind != ""


func _on_choice(id: String, lv_ref: WeakRef) -> void:
	var zzt := Time.get_ticks_usec()
	var lv := lv_ref.get_ref() as Node
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _on_choice:588")
	if lv == null or not is_instance_valid(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _on_choice:590")
	var kind := _kind
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _on_choice:591")
	_card.dismiss()
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _on_choice:592")
	_kind = ""
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _on_choice:593")
	if id == "leave":
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _on_choice:595")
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
	var zzt := Time.get_ticks_usec()
	last_line = line
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _say:609")
	var hud: Variant = lv.get(&"hud")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _say:610")
	if line != "" and hud != null and is_instance_valid(hud) and hud.has_method(&"show_toast"):
		hud.call(&"show_toast", line)


## What he did, and where he stands for it (ValleyDeedsPresenter's own words: who saw, whether the watch comes).
func _tell(lv: Node, rec: Dictionary, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _tell:617")
	_say(lv, (line + " " + pr.where_you_stand(rec)).strip_edges())
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _tell:618")
	pr.deed_done.emit(rec)


func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_hold_low(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd on_valley_tick:623")
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd on_valley_tick:624")
	if _t < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd on_valley_tick:626")
	_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd on_valley_tick:627")
	_missed(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd on_valley_tick:628")
	_refill(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd on_valley_tick:629")
	_draw(lv)


## The keys are the card's while it is up, so the crouch he holds is let go: he stays down till it closes, and then his
## own key says again how he stands.
func _hold_low(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if not _low:
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _hold_low:637")
	var a := ValleyStealth.body_of(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _hold_low:638")
	if a == null:
		_low = false
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _hold_low:641")
	if is_open():
		a.want_crouch = true
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _hold_low:644")
	_low = false
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _hold_low:645")
	a.want_crouch = false
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _hold_low:646")
	var pc: Variant = lv.get(&"player_ctrl")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _hold_low:647")
	if pc is PlayerController and is_instance_valid(pc):
		(pc as PlayerController)._sent.erase(&"crouch")


func _draw(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if DisplayServer.get_name() == "headless":
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:654")
	var b := box_at(lv)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:655")
	if _box != null and is_instance_valid(_box):
		_box.visible = b != Vector3.INF
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:658")
	if b == Vector3.INF:
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:660")
	_box = AiVoxelModels.make("guild_strongbox", true)
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:661")
	if _box == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:663")
	_box.name = "StallStrongbox"
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:664")
	_box.position = b
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:665")
	var keep := _residents(lv).places.anchor("market", "stall_vendor", int(_bnum("stall", 0.0)))
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:666")
	_box.rotation.y = atan2(keep.x - b.x, keep.y - b.z) + PI      # its lock away from the counter
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:667")
	PropSolids.on(_box, "guild_strongbox")
	zzt = LoadTrace.zz(zzt, "valley_thief_life.gd _draw:668")
	lv.add_child(_box)
