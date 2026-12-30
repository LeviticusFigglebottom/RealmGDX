extends RefCounted
## Cloud X part "locks" (docs/cloud/x/stealth.md, ledger A30): a town house's back door, its alms box, its strongbox. An act whose
## `handler` is this part is a lock: its card tells of what sort it is (the means of whoever owns it, ValleyThiefLife.tier_of), and it is
## picked in the places the strongbox behind the stall is picked in (ValleyThiefLife.probe, the same picks), turned with a key, or
## broken open. Behind it lies what the act's `chance` names under `win`, out of the house's own shelf and till; being caught costs
## its `lose`. The dice of the act itself (`p`) are not thrown.
##
## Who catches him: whoever is about and sees it (the witnesses' own rule, as at the strongbox), and the house itself, which may
## wake at a sound (`stir_bp`; many times likelier while somebody minds it). Seen, he is charged, once a night at one lock, and
## may still go on. Caught by the house it is over for the night.
##
## A key: a keeper who thinks well of him lends the spare one (then he may let himself in after hours and buy; robbing the house
## with it costs him that keeper), or he slips it off its hook by day where the lock is a fine one. It fits until the lock is changed.
##
## The record (PLYR town_life.parts.locks, per slot; numbers and words: towns/locks.json):
##   rows  "bid|act id" -> {day: the night it was begun, wrong: tries gone wrong, draws: dice thrown, seen, open, out: the night from
##         which he may try again (-1: now), why: the word that says why not}
##   keys  bid -> {how: "lent" or "taken", until: the last night it fits (-1: as long as he is thought well of)}
##   hook  bid -> the day he last reached for the key there
## The catches themselves are the lock model's own rows (the session's heist sim). A night begins at `NIGHT_FROM` in the morning.

const PART := "locks"
const MONEY := "coin"                  # theme-lint: ok (the effect schema's key, and the strongbox's own)
const NIGHT_FROM := 300                # minutes: five in the morning, when no shutter is forced any more


var _act: Dictionary = {}              # the act whose lock the card shows
var last: Dictionary = {}              # tests: the last thing done here {op, ...}
var planted := ""                      # tests: "all_plain", every lock is a plain one; "free_again", an emptied house is full the same night


static func night(lv: Node) -> int:
	return floori((TownLife.now_min(lv) - float(NIGHT_FROM)) / 1440.0)


static func num(key: String) -> int:
	return int(ValleyThiefLife.lock_doc().get(key, 0))


static func _key(key: String) -> int:
	return int((ValleyThiefLife.lock_doc().get("key", {}) as Dictionary).get(key, 0))


static func word(key: String, b: Dictionary = {}, v := {}) -> String:
	return ValleyThiefLife.lock_word(key, {"keeper": String(b.get("keeper", "")).get_slice(" ", 0)}.merged(v))


## Whether `act` is one of this part's, a lock.
static func is_lock(act: Dictionary) -> bool:
	return String(act.get("handler", "")) == PART and act.get("lock") is Dictionary


## What sort of lock the house pays for: by its till on a usual day.
func tier_at(b: Dictionary) -> String:
	return "plain" if planted == "all_plain" else ValleyThiefLife.tier_of(TownModel.till_mean(b))


# ------------------------------------------------------------------ the record

static func _rec(lv: Node) -> Dictionary:
	var r := TownLifeLog.of(lv.get(&"session")).part(TownLife._slot(lv), PART)
	for k: String in ["rows", "keys", "hook"]:
		if not (r.get(k) is Dictionary):
			r[k] = {}
	return r


static func _id(b: Dictionary, act: Dictionary) -> String:
	return "%s|%s" % [String(b["bid"]), String(act["id"])]


## Why he may not try this lock now, in words; "" when he may.
func refusal(lv: Node, b: Dictionary, act: Dictionary) -> String:
	if not is_lock(act):
		return ""
	var r: Dictionary = (_rec(lv)["rows"] as Dictionary).get(_id(b, act), {})
	var left := _out(lv, r) - night(lv)
	if left <= 0:
		return ""
	var why := String(r.get("why", "mended")) if String(r.get("why", "")) != "" else "mended"
	return word("mended_one" if why == "mended" and left == 1 else why, b, {"n": left})


## The night from which the lock of the row `r` may be tried again. Forced and left standing open, it is found in the morning.
static func _out(lv: Node, r: Dictionary) -> int:
	if bool(r.get("open", false)) and int(r.get("day", 0)) < night(lv):
		return int(r["day"]) + num("refill_days")
	return int(r.get("out", -1))


## This night's row for the lock, begun anew when the last one is over.
func _row(lv: Node, b: Dictionary, act: Dictionary) -> Dictionary:
	var rows: Dictionary = _rec(lv)["rows"]
	var id := _id(b, act)
	var tonight := night(lv)
	for k: String in rows.keys():
		var r: Dictionary = rows[k]
		if int(r.get("day", 0)) < tonight and _out(lv, r) <= tonight:
			_drop(lv, _lock_id(lv, k, int(r.get("day", 0))))
			rows.erase(k)
	if not rows.has(id):
		rows[id] = {"day": tonight, "wrong": 0, "draws": 0, "seen": false, "open": false, "out": -1, "why": ""}
	return rows[id]


static func _lock_id(lv: Node, id: String, day: int) -> String:
	return "town:%d:%s:%d" % [TownLife._slot(lv), id, day]


## The lock itself, in the same model as the strongbox's.
func _lock(lv: Node, b: Dictionary, act: Dictionary) -> String:
	var id := _lock_id(lv, _id(b, act), int(_row(lv, b, act)["day"]))
	var h := ValleyThiefLife._heist(lv)
	if h.get_lock_state(id).is_empty():
		var at: Vector3 = b.get("pos", Vector3.ZERO)
		h.add_lock(id, String(ValleyThiefLife.tier(tier_at(b)).get("lock", "")), int(at.x * 1000.0), int(at.z * 1000.0), String(b.get("keeper", "")))
	return id


## A lock that is done with leaves nothing in the save.
static func _drop(lv: Node, id: String) -> void:
	var h := ValleyThiefLife._heist(lv)
	h._locks.erase(id)
	((h._slots.get(TownLife._slot(lv), {}) as Dictionary).get("unlocked_locks", []) as Array).erase(id)


# ------------------------------------------------------------------ keys

## The key to the house `b` he carries: "lent", "taken" or "" for none.
static func holds(lv: Node, b: Dictionary) -> String:
	var keys: Dictionary = _rec(lv)["keys"]
	var k: Dictionary = keys.get(String(b["bid"]), {})
	if k.is_empty():
		return ""
	var how := String(k.get("how", ""))
	var over := int(TownLifeLog.of(lv.get(&"session")).biz(TownLife._slot(lv), String(b["bid"])).get("friend", 0)) <= 0 if how == "lent" else night(lv) > int(k.get("until", -1))
	if over:
		keys.erase(String(b["bid"]))
		return ""
	return how


## With the keeper's own spare key he may let himself in after hours, and buys as by day (TownLife.buy).
func lets_in(lv: Node, b: Dictionary) -> bool:
	return holds(lv, b) == "lent"


## A house with a back door to be tried by night: it has a key.
static func _has_door(tl: TownLife, lv: Node, b: Dictionary) -> bool:
	return is_lock(TownModel.break_in().get("act", {}) as Dictionary) and TownModel.breaks_in(TownCatalog.kind(String(b["kind"]))) \
		and not tl._owns(lv, TownLife._slot(lv), b)


func extra_choices(tl: TownLife, lv: Node, b: Dictionary, st: Dictionary) -> Array:
	if tl.banned(st) or not _has_door(tl, lv, b):
		return []
	var out: Array = []
	var how := holds(lv, b)
	if tl.is_open_now(lv, b):
		if how == "" and int(st.get("friend", 0)) >= _key("friend_at"):
			out.append({"id": "locks:ask", "text": word("ask"), "enabled": true, "hint": word("ask_hint", b)})
		elif how == "" and tier_at(b) == "fine":
			var a := _hook_act()
			var again := int((_rec(lv)["hook"] as Dictionary).get(String(b["bid"]), -1)) != TownLife.today(lv)
			out.append({"id": "locks:hook", "text": String(a["label"]), "enabled": again, "hint": String(a["hint"]) if again else TownCatalog.word("hint_done"), "harm": true})
	elif how == "lent" and not TownModel.rows_of(b, tl.crises_at(lv, String(b["sid"]))).is_empty():
		out.append({"id": "buy", "text": TownCatalog.word("buy"), "enabled": true, "hint": word("let_in_hint", b)})
	return out


static func _hook_act() -> Dictionary:
	return (ValleyThiefLife.lock_doc().get("key", {}) as Dictionary).get("act", {}) as Dictionary


## The hand on the hook by day: any thief's act, by its dice.
func _hook(tl: TownLife, lv: Node, b: Dictionary, st: Dictionary) -> Dictionary:
	var act := _hook_act()
	(_rec(lv)["hook"] as Dictionary)[String(b["bid"])] = TownLife.today(lv)
	var busy := 1.0 if int(TownLife.hour_of(lv)) in [11, 12, 13, 17, 18] else 0.0
	var res := TownModel.resolve(b, act, {"seed": TownLife._seed(lv.get(&"session")), "slot": TownLife._slot(lv), "serial": int(st.get("serial", 0)), "friend": int(st.get("friend", 0)), "busy": busy})
	if bool(res["won"]):
		(_rec(lv)["keys"] as Dictionary)[String(b["bid"])] = {"how": "taken", "until": night(lv) + _key("days") - 1}
	res["told"] = true
	return tl.finish_act(lv, b, st, act, "thief", res)


# ------------------------------------------------------------------ the lock's card

## What the town card's row adds about the lock.
func note(b: Dictionary, act: Dictionary) -> String:
	return " " + word("note_" + tier_at(b), b) if is_lock(act) else ""


func handle(tl: TownLife, lv: Node, b: Dictionary, act: Dictionary, _ctx: Dictionary) -> Dictionary:
	var why := refusal(lv, b, act)
	if why != "":
		return {"ok": false, "text": why}
	_act = act
	if not bool(_row(lv, b, act)["open"]):
		_lock(lv, b, act)
	_page(tl, lv, b, "")
	return {"ok": true, "pending": true, "text": ""}


func _page(tl: TownLife, lv: Node, b: Dictionary, line: String) -> void:
	var minded := tl.is_open_now(lv, b)
	var look := {"k": ValleyStealth.word("fact_look"), "v": ValleyStealth.word_at("looking", ValleyStealth.look(lv))}
	var house := {"k": word("fact_house"), "v": word("house_minded" if minded else "house_asleep", b)}
	var spec := {"title": String(b["name"]), "subtitle": String((_act["lock"] as Dictionary).get("what", "")), "show_hints": true}
	var leave := {"id": "back", "text": ValleyStealth.word("box_leave"), "enabled": true, "hint": ""}
	if bool(_row(lv, b, _act)["open"]):
		var what := ValleyThiefLife._holds_words(holds_now(lv, b, _act))
		spec["body"] = (line + " " if line != "" else "") + (word("open_body", b, {"what": what}) if what != "" else word("open_none"))
		spec["facts"] = [house, look]
		spec["choices"] = ([{"id": "locks:take", "text": word("take"), "enabled": true, "hint": word("take_hint", b), "harm": true}] if what != "" else []) + [leave]
		tl.show_page(lv, PART, spec)
		return
	var lk := ValleyThiefLife._heist(lv).get_lock_state(_lock(lv, b, _act))
	var picks := ValleyThiefLife.picks_left(lv)
	spec["body"] = word("body_" + tier_at(b), b) + " " + (line if line != "" else (ValleyStealth.word("try_first", {"n": int(lk["pin_count"]) - int(lk["active_pin_index"])}) if picks > 0 else ValleyStealth.word("try_none")))
	spec["facts"] = [{"k": ValleyStealth.word("fact_picks"), "v": str(picks)}, house, look]
	var choices: Array = []
	var key := holds(lv, b)
	if key != "":
		choices.append({"id": "locks:key", "text": word("key_row"), "enabled": true, "hint": word("key_hint_" + key, b), "harm": true})
	for r: Dictionary in ValleyThiefLife.try_rows(String(lk["tier"]), picks, "locks:try:"):
		choices.append(r.merged({"harm": true}))
	choices.append({"id": "locks:break", "text": ValleyStealth.word("box_break"), "enabled": true, "hint": word("break_minded" if minded else "break_asleep", b), "harm": true})
	choices.append(leave)
	spec["choices"] = choices
	tl.show_page(lv, PART, spec)


func choose(tl: TownLife, lv: Node, b: Dictionary, id: String) -> Dictionary:
	var op := id.get_slice(":", 1)
	var st := tl.state_of(lv, b)
	if tl.banned(st):
		return {"ok": false, "text": ""}
	match op:
		"ask":
			if int(st.get("friend", 0)) < _key("friend_at") or holds(lv, b) != "" or not tl.is_open_now(lv, b):
				return {"ok": false, "text": ""}
			(_rec(lv)["keys"] as Dictionary)[String(b["bid"])] = {"how": "lent", "until": -1}
			tl.present_main(lv, word("asked", b))
			return {"ok": true, "text": word("asked", b)}
		"hook":
			var out := _hook(tl, lv, b, st)
			tl.present_main(lv, String(out.get("text", "")))
			return out
	if _act.is_empty() or refusal(lv, b, _act) != "":
		return {"ok": false, "text": ""}
	var r := _row(lv, b, _act)
	last = {"op": op}
	if op == "take":
		return _take(tl, lv, b, st, r) if bool(r["open"]) else {"ok": false, "text": ""}
	if bool(r["open"]):
		return {"ok": false, "text": ""}
	match op:
		"try":
			return _try(tl, lv, b, st, r, int(id.get_slice(":", 2)))
		"break":
			var orch: Variant = lv.get(&"hud_orchestrator")
			if orch != null and is_instance_valid(orch):
				orch.call(&"play_ui_foley", &"button_click")
			if _wakes(tl, lv, b, r, "break"):
				return _caught(tl, lv, b, st, r)
			return _opens(tl, lv, b, r, word("break_done"), _seen(tl, lv, b, r, &"Vandalism", float(ValleyThiefLife.lock_doc().get("break_m", 0.0)), true, true))
		"key":
			return _opens(tl, lv, b, r, word("key_turn"), false) if holds(lv, b) != "" else {"ok": false, "text": ""}
	return {"ok": false, "text": ""}


func _try(tl: TownLife, lv: Node, b: Dictionary, st: Dictionary, r: Dictionary, i: int) -> Dictionary:
	var p := ValleyThiefLife.probe(lv, _lock(lv, b, _act), i)
	var line := String(p["line"])
	last["probe"] = p
	if not bool(p.get("ok", false)):
		_page(tl, lv, b, line)
		return {"ok": false, "text": line}
	var out := String(p["outcome"])
	if _wakes(tl, lv, b, r, out):
		return _caught(tl, lv, b, st, r)
	var saw := _seen(tl, lv, b, r, &"LockPicked", ValleyStealth.num2("box", "noise_m", out, 2.0), false, false)
	if out in ["UNLOCKED", "ALREADY_UNLOCKED"]:
		return _opens(tl, lv, b, r, line, saw)
	r["wrong"] = int(r["wrong"]) + int(out != "SET_PIN")
	if int(r["wrong"]) >= int(ValleyThiefLife.tier(tier_at(b)).get("wrong", 5)):
		_shut(lv, b, r, night(lv) + 1, "stiff")
		line += " " + word("stiff")
		if not saw:
			tl.present_main(lv, line)
	elif not saw:
		_page(tl, lv, b, line)
	return {"ok": true, "text": line}


func _opens(tl: TownLife, lv: Node, b: Dictionary, r: Dictionary, line: String, saw: bool) -> Dictionary:
	r["open"] = true
	_drop(lv, _lock_id(lv, _id(b, _act), int(r["day"])))
	if not saw:                            # seen, the card is down: he has his heels to think of, and may still go in
		_page(tl, lv, b, line)
	return {"ok": true, "text": line, "open": true}


## The lock is out of his reach until the night `until`.
func _shut(lv: Node, b: Dictionary, r: Dictionary, until: int, why: String) -> void:
	_drop(lv, _lock_id(lv, _id(b, _act), int(r["day"])))
	r["open"] = false
	r["out"] = until
	r["why"] = why


# ------------------------------------------------------------------ who hears and who sees

## Whether the house wakes (or looks round, by day) at the sound `what`. Each sound has its own throw, the same again after a load.
func _wakes(tl: TownLife, lv: Node, b: Dictionary, r: Dictionary, what: String) -> bool:
	var bp := int((ValleyThiefLife.lock_doc().get("stir_bp", {}) as Dictionary).get(what, 0)) * (num("minded") if tl.is_open_now(lv, b) else 1)
	r["draws"] = int(r["draws"]) + 1
	var ent := absi(_lock_id(lv, _id(b, _act), int(r["day"])).hash())
	return RealmRng.draw_f01(TownLife._seed(lv.get(&"session")), ent, RealmRng.STREAM_TWN_ACT, int(r["draws"]), 0x10C) * 10000.0 < float(bp)


## The house has him: what the act's own `lose` costs, and no more of it tonight.
func _caught(tl: TownLife, lv: Node, b: Dictionary, st: Dictionary, r: Dictionary) -> Dictionary:
	_shut(lv, b, r, night(lv) + 1, "woken")
	last["caught"] = true
	var c: Dictionary = _act["chance"]
	var lose: Array = (c["lose"] as Array).duplicate(true)
	if not _abroad(tl, lv, b):                # at home a town house's own crime had no witness and so no charge: its keeper is one
		for e: Dictionary in lose.filter(func(x: Dictionary) -> bool: return x.has("law")):
			_cry(lv, b, StringName(String(e["law"])), e != lose.filter(func(x: Dictionary) -> bool: return x.has("law"))[0])
			lose.erase(e)
	var out := tl.finish_act(lv, b, st, _act, "thief", {"ok": true, "won": false, "text": String(c.get("lose_text", "")),
		"effects": (_act.get("effects", []) as Array).duplicate(true) + lose})
	tl.present_main(lv, String(out["text"]))
	return out


## The deed `kind` at the lock, when somebody sees it (`noise_m`: how far it is heard and makes them look round). One charge a
## night for one lock; a blow (`again`) is a deed of its own. True when it was seen: the card goes down.
func _seen(tl: TownLife, lv: Node, b: Dictionary, r: Dictionary, kind: StringName, noise_m: float, upright: bool, again: bool) -> bool:
	if bool(r["seen"]) and not again:
		return false
	var eyes := ValleyThiefLife.eyes_on(lv, noise_m, upright)
	if eyes.is_empty():
		return false
	r["seen"] = true
	last["seen"] = true
	_deed(tl, lv, b, kind, eyes)
	tl.put_down()
	return true


static func _abroad(tl: TownLife, lv: Node, b: Dictionary) -> bool:
	return int(tl.town_of(lv, String(b["sid"])).get("settlement_id", 0)) != 0


## The keeper of a house of the home town has him by the sleeve: they know the face and cry out, and the watch hears of it. They are
## entered among the people the first time, as the night watchman is (ValleyDeeds.know_night_watch).
static func _cry(lv: Node, b: Dictionary, kind: StringName, quiet: bool) -> void:
	var dl := ValleyThiefLife._dl(lv)
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	var st: Object = dl.ensure()
	var key := StringName(String((b["house"] as Dictionary).get("keeper_key", "")) if b.get("house") is Dictionary else "house_%s_%s" % [String(b["kind"]), String(b["keeper"]).to_snake_case()])
	var id := int(st.person_by_key(key))
	if id == 0:
		id = int(st.add_person({"key": key, "name": String(b["keeper"]), "first": String(b["keeper"]).get_slice(" ", 0), "sex": "n", "age_band": "adult", "role": "role.merchant",
			"job": "merchant", "traits": [0, 0, 0, 0, 0, 0, 0, 0], "attributes": [50, 50, 50, 50, 50], "wealth": 40, "home": int(st.venue), "location": int(st.venue)}))
	var rec: Dictionary = dl.record(TownLife._slot(lv), kind, {"victim": id, "pos": ValleyStealth.body_of(lv).global_position, "observers": pr.observers(), "los": pr._los,
		"magnitude": 0.6, "subkind": "lockbox", "by_stealth": true, "caught": true, "cries": true})
	pr._done(rec, quiet)


## A deed at the house `b`: a town of the country hears of it as of any theft there; at home it goes the strongbox's way.
func _deed(tl: TownLife, lv: Node, b: Dictionary, kind: StringName, eyes: Array = []) -> Dictionary:
	if _abroad(tl, lv, b):
		ValleyLawLife.of(lv).towns_of(lv).business_deed(b, String(kind), false, eyes)
		return {}
	var pr: ValleyDeedsPresenter = lv.call(&"_deeds_presenter")
	var rec: Dictionary = ValleyThiefLife._dl(lv).record(TownLife._slot(lv), kind, {"pos": ValleyStealth.body_of(lv).global_position, "observers": eyes if not eyes.is_empty() else pr.observers(),
		"los": pr._los, "magnitude": 0.6, "subkind": "lockbox", "by_stealth": true})
	pr._done(rec)
	return rec


# ------------------------------------------------------------------ what lies behind it

## {goods {id: n}, coin, row}: what the act's `win` comes to in this house today: a share of its till, a thing off its shelf.
func holds_now(lv: Node, b: Dictionary, act: Dictionary) -> Dictionary:
	var tl := ValleyLife.of(lv).provider("townlife") as TownLife
	var st := tl.state_of(lv, b)
	var out := {"goods": {}, MONEY: 0, "row": ""}
	var till := int(st.get("till", 0))
	for e: Dictionary in ((act["chance"] as Dictionary)["win"] as Array):
		var k := String(e.keys()[0])
		match k:
			MONEY:
				out[MONEY] += mini(int(e[k]), till)
			"till_take":
				out[MONEY] += roundi(float(till) * float(e[k]))
			"good":
				out["goods"][String((e[k] as Array)[0])] = int((e[k] as Array)[1])
			"steal":
				for r: Dictionary in TownModel.rows_of(b, tl.crises_at(lv, String(b["sid"]))):
					var use: Variant = r.get("use", {})
					if not (use is Dictionary) or not ((use as Dictionary).has("good") or (use as Dictionary).has("eat") or (use as Dictionary).has("keep")) \
							or int((st["stock"] as Dictionary).get(String(r["id"]), 0)) <= 0:
						continue
					var g: Variant = (use as Dictionary).get("good")
					if g is Array and int((g as Array)[1]) > 0:
						out["goods"][String((g as Array)[0])] = 1
					else:
						out["goods"]["%s%s:%s" % [ValleyThiefLife.WARE, String(b["kind"]), String(r["id"])]] = 1
					out["row"] = String(r["id"])
					break
	return out


## He empties it: one Theft, the goods marked in his pack, the coin out of the house's till; the house changes its lock.
func _take(tl: TownLife, lv: Node, b: Dictionary, st: Dictionary, r: Dictionary) -> Dictionary:
	if _wakes(tl, lv, b, r, "take"):
		return _caught(tl, lv, b, st, r)
	var got := holds_now(lv, b, _act)
	var what := ValleyThiefLife._holds_words(got)
	var rec := _deed(tl, lv, b, &"Theft")
	var law := ValleyThiefLife._law(lv)
	for g: String in (got["goods"] as Dictionary):
		law.pocket(TownLife._slot(lv), g, int(got["goods"][g]), 0.5)
	if String(got["row"]) != "":
		(st["stock"] as Dictionary)[got["row"]] = maxi(0, int((st["stock"] as Dictionary)[got["row"]]) - 1)
	st["till"] = int(st.get("till", 0)) - int(got[MONEY])
	tl.pay(lv, int(got[MONEY]))
	var c: Dictionary = _act["chance"]
	var eff: Array = (_act.get("effects", []) as Array).duplicate(true)
	eff.append_array((c["win"] as Array).filter(func(e: Dictionary) -> bool: return not String(e.keys()[0]) in [MONEY, "till_take", "good", "steal"]))
	var text := "%s %s" % [String(c.get("win_text", "")), word("took", b, {"what": what})]
	if holds(lv, b) == "lent":
		eff.append({"friend": _key("betrayed")})
		text += " " + word("lent_out", b)
	(_rec(lv)["keys"] as Dictionary).erase(String(b["bid"]))
	_shut(lv, b, r, night(lv) + (0 if planted == "free_again" else num("refill_days")), "mended")
	if not rec.is_empty():
		_will_be_missed(lv, b, rec, what)
	last["took"] = got
	var out := tl.finish_act(lv, b, st, _act, "thief", {"ok": true, "won": true, "told": true, "text": text, "effects": eff})
	tl.present_main(lv, String(out["text"]))
	return out


## At home its keeper finds it some hours later and says so, as with the strongbox (ValleyThiefLife._missed). A town of the country
## has its own talk of a loss (TownMemory).
func _will_be_missed(lv: Node, b: Dictionary, rec: Dictionary, what: String) -> void:
	if not (rec.get("witnesses", []) as Array).is_empty():
		return
	var h: Array = (ValleyStealth.doc().get("purse", {}) as Dictionary).get("miss_h", [1, 3])      # theme-lint: ok (a table's name)
	var hours := RealmRng.draw_int_range(TownLife._seed(lv.get(&"session")), absi(String(b["bid"]).hash()), RealmRng.STREAM_PPL_WITNESS, int(rec["tick"]), 0x52, int(h[0]), int(h[1]))
	(ValleyThiefLife._law(lv).thief(TownLife._slot(lv))["missing"] as Array).append({"ev": int(rec.get("event", 0)), "who": 0, "at": int(rec["tick"]) + hours * 60, "what": what, "by": String(b["keeper"])})
