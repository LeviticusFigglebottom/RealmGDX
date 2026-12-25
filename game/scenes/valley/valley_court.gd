class_name ValleyCourt
extends Node
## W lord play, the court (docs/cloud/w/reach/travel.md, item 4): the town's bench, where its lord hears cases.
##
## Who judges: the slot's Chronicle person, sworn to the realm that holds the town, with a station in it (its ruler or
## heir, an office, a noble or official role: Chronicle.directive_check `station`). Anyone else reads the roll.
## The bench (ValleyLordPlaces "court_bench": the clerk's table, the lord's stool, the dock bench, the realm's banner)
## sits by the assize waystone from open_hour to close_hour, not while the town is besieged or burning.
##
## The docket, drawn once a day (bounded: cases_per_day waiting, cases_per_week heard), from the town's own
## PersonStore (ValleyPeople, the residents the player meets):
##   deed   a resident's crime deed in the store (Theft, Assault, ...), or an outlaw who yielded, in the last
##          lookback_days, not yet heard;
##   watch  only where no deed waits: one of the watch's charges (data) against a resident of the working trades,
##          brought by another resident.
## The verdict (the card's choices): acquit, fine (capped; the bench keeps fine_share_bp), the stocks on the green,
## gaol, or a pardon for a price paid from the accused's purse. Each is a Deed of the judge in the store
## (verdict_deed: Free, Accuse, Imprison): the canonical judgement moves the opinion of the accused, of the people
## who saw it at the bench (CrimeWitness by sight line) and of the accused's people (kin, spouse, lover, close
## friends), who are told; the plaintiff's opinion moves by plaintiff_pm. The coin moves through the one purse.
## The town sees it: the verdict is cried (NoticeFeed event.Verdict: on screen, the notice board), written in the
## journal and on the bench's roll; the stocks on the green hold the sentenced for stocks_hours; the bench's repute
## (mercy, severity, venal) is read out on its card. Disruptable: anyone may let a prisoner out of the stocks (a Free
## deed; not the bench's officer: the court's fine). Host override: the journey's politics.law_harshness scales the
## fines and gaol days (clamped).
## Held before one's eyes (ValleyCourtDay): a case chosen at the bench is called; the watch fetches the accused, everybody
## walks to their place, and the case's card opens only when they stand. A sitting's hour passes by itself; the card's
## `sit_minutes` are for a bench without people (a paper court). What was judged is talked of for the rest of the day
## (talk_line), and who comes back from gaol or the stocks speaks of that for `back_days`.
## Saved: the court's state (docket, roll, week, stocks, gaol, repute) is the town's, in CRIM (`valley_court`, mixed:
## shared section; the slot sections carry the cases the slot has heard). Per player slot: the judge is the slot that
## chose; no singletons; no RNG (the watch's picks hash the world seed and the day); words from
## data/progression/court_live.json.

const NODE_NAME := "ValleyCourt"
const DATA_PATH := "progression/court_live.json"
const META := &"w_court"
const META_ADAPTER := &"w_court_save"
const SCHEMA_VERSION := 1
const DAY := 1440
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _JourneyKnobs := preload("res://core/journey_knobs.gd")
const E := preload("res://people/people_enums.gd")
const Judge := preload("res://people/deed_judge.gd")
const People := preload("res://people/valley_people.gd")
const VERDICTS: Array[String] = ["acquit", "fine", "stocks", "gaol", "pardon"]
const HARSH_KNOB := "politics.law_harshness"

static var _cfg: Dictionary = {}

var host: Node = null
var last_card: Dictionary = {}
var last_verdict: Dictionary = {}
var _card: InteractionCardPresenter = null
var _card_slot := 0
var _case_open := 0
var _prisoner: Node3D = null
var day: ValleyCourtDay = null


static func live_cfg() -> Dictionary:
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"court": {}, "words": {}}
	return _cfg


static func cfg() -> Dictionary:
	return live_cfg().get("court", {}) as Dictionary


static func word(key: String, args: Dictionary = {}) -> String:
	var w: Variant = (live_cfg().get("words", {}) as Dictionary).get(key, key)
	return VoiceWords.fill(String(w), args)


static func find(p_host: Node) -> ValleyCourt:
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	return n as ValleyCourt


static func of(p_host: Node) -> ValleyCourt:
	var n := find(p_host)
	if n != null:
		return n
	var c := ValleyCourt.new()
	c.name = NODE_NAME
	c.host = p_host
	c.day = ValleyCourtDay.new()
	c.day.name = ValleyCourtDay.NODE_NAME
	c.day.court = c
	c.day.host = p_host
	c.add_child(c.day)
	p_host.add_child(c)
	return c


func _exit_tree() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _session() -> ValleySession:
	var s: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	return s as ValleySession if s is ValleySession else null


func _store() -> Object:
	var s := _session()
	if s == null or s.deeds == null:
		return null
	return s.deeds.ensure()


func _tick() -> int:
	var s := _session()
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


# ------------------------------------------------------------------ the court's state (saved: CRIM valley_court)

## The court's state on the session: {schema_version, towns: {sid(str): town}} (created on first use).
static func state_of(session: Object) -> Dictionary:
	if session == null:
		return {}
	if not session.has_meta(META):
		session.set_meta(META, {"schema_version": SCHEMA_VERSION, "towns": {}, "heard": {}})
	return session.get_meta(META) as Dictionary


func town(sid: int) -> Dictionary:
	var st := state_of(_session())
	var towns: Dictionary = st["towns"]
	var k := str(sid)
	if not towns.has(k):
		towns[k] = {"docket": [], "roll": [], "heard_ticks": [], "last_day": -1, "seen": [], "stocks": {},
			"gaol": [], "repute": {"mercy": 0, "severity": 0, "venal": 0}, "next": 1}
	_from_law(towns[k], sid)
	return towns[k]


## Who sits in the stocks and in gaol is the law's record (ValleyLaw.sentenced, docs/cloud/x/night.md); `stocks` and `gaol`
## here are its reading, for the bench. A row without the law's mark (an old save, a hand that wrote it here) is taken
## into the record first.
func _from_law(t: Dictionary, sid: int) -> void:
	var law := ValleyLaw.of(_session())
	if law == null:
		return
	var now := _tick()
	var strays: Array = (t["gaol"] as Array).duplicate()
	strays.append(t["stocks"])
	for i in strays.size():
		var g: Dictionary = strays[i]
		if g.is_empty() or bool(g.get("law", false)) or int(g["until"]) <= now:
			continue
		var what := ValleyLaw.STOCKS if i == strays.size() - 1 else ValleyLaw.GAOL
		law.sentence_person(int(g["accused"]), what, int(g["until"]) - now, {"charge": String(g.get("charge", ""))})
	t["stocks"] = {}
	t["gaol"] = []
	for r: Dictionary in law.sentenced(sid):
		var row := {"accused": int(r.person), "name": String(r.name), "charge": String(r.charge), "until": int(r.until), "law": true}
		if String(r.what) != ValleyLaw.STOCKS:
			t["gaol"].append(row)
		elif (t["stocks"] as Dictionary).is_empty():
			t["stocks"] = row


## How harsh the journey's law is (the host's politics.law_harshness, New Journey), clamped by the data.
func harshness() -> float:
	var c := cfg()
	var ov := _JourneyKnobs.overrides_of(_session())
	var h := 1.0
	var v: Variant = ov.get(HARSH_KNOB, 1.0)
	if (v is float or v is int) and not (v is bool):
		h = float(v)
	return clampf(h, float(c.get("harshness_min", 0.25)), float(c.get("harshness_max", 3.0)))


func _sid() -> int:
	var s := _session()
	return s.active_settlement_id if s != null else 0


func _settlement_row(sid: int) -> Dictionary:
	var s := _session()
	if s == null or s.chronicle == null:
		return {}
	for st: Variant in s.chronicle.call(&"get_settlements"):
		if st is Dictionary and int((st as Dictionary).get("id", 0)) == sid:
			return st
	return {}


## The slot's Chronicle person.
func person_of(slot: int) -> int:
	var s := _session()
	if s == null or s.chronicle == null:
		return 0
	for row_v: Variant in s.chronicle.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot and bool(row.get("active", false)):
			return int(row.get("person", 0))
	return 0


## May `slot` judge in the town the valley stands in? {ok, realm, realm_name}: a station in the realm that holds it.
func may_judge(slot: int) -> Dictionary:
	var s := _session()
	var rec := _settlement_row(_sid())
	var owner := int(rec.get("owner", 0))
	var rname := ""
	if s != null and owner != 0:
		rname = String((s.chronicle.call(&"get_realm_policy", owner) as Dictionary).get("name", ""))
	var pid := person_of(slot)
	if s == null or pid == 0 or owner == 0 or not s.chronicle.has_method(&"directive_check"):
		return {"ok": false, "realm": owner, "realm_name": rname}
	var chk: Dictionary = s.chronicle.call(&"directive_check", pid, 1, 0)
	var ok := bool(chk.get("station", false)) and int(chk.get("faction", 0)) == owner
	return {"ok": ok, "realm": owner, "realm_name": rname}


## Why the bench does not sit now ("" when it sits).
func closed_why() -> String:
	var c := cfg()
	if not bool(c.get("enabled", true)):
		return word("closed_off")
	var hour := posmod(_tick(), DAY) / 60
	if hour < int(c.get("open_hour", 8)) or hour >= int(c.get("close_hour", 18)):
		return word("closed_hours", {"open": int(c.get("open_hour", 8)), "close": int(c.get("close_hour", 18))})
	var rec := _settlement_row(_sid())
	var shut: Array = c.get("closed_when", [])
	if "siege" in shut and bool(rec.get("besieged", false)):
		return word("closed_siege")
	if "fire" in shut and bool(rec.get("fire", false)):
		return word("closed_fire")
	if heard_this_week(_sid()) >= int(c.get("cases_per_week", 6)):
		return word("closed_week")
	return ""


## Cases heard in the town in the last seven days (a rolling week: the bench's bound).
func heard_this_week(sid: int) -> int:
	var t := town(sid)
	var since := _tick() - DAY * 7
	var keep: Array = []
	for at: Variant in t["heard_ticks"]:
		if int(at) > since:
			keep.append(int(at))
	t["heard_ticks"] = keep
	return keep.size()


# ------------------------------------------------------------------ the docket

static func _mix(a: int, b: int, c: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return (h ^ (h >> 16)) & 0x7FFFFFFF


func _role(store: Object, id: int) -> String:
	return String(store.token(int((store.persons[id] as Dictionary).get("role", 0))))


func _alive_resident(store: Object, id: int) -> bool:
	var p: Dictionary = store.persons.get(id, {})
	return not p.is_empty() and (int(p.flags) & E.P_ALIVE) != 0 and (int(p.flags) & E.P_PLAYER) == 0 and not store.is_visitor(id)


func _busy(t: Dictionary, id: int) -> bool:
	if ValleyFriends.on_road(_store(), id):      # out with a player: charged when they are home again
		return true
	for c: Dictionary in t["docket"]:
		if int(c["accused"]) == id:
			return true
	if not (t["stocks"] as Dictionary).is_empty() and int(t["stocks"].get("accused", 0)) == id:
		return true
	for g: Dictionary in t["gaol"]:
		if int(g["accused"]) == id and int(g["until"]) > _tick():
			return true
	return false


## Draws the day's docket for the town once a day (bounded). Returns the docket.
func docket(sid: int = -1) -> Array:
	if sid < 0:
		sid = _sid()
	var t := town(sid)
	var store := _store()
	if store == null:
		return t["docket"]
	var now := _tick()
	var day := now / DAY
	if int(t["last_day"]) == day:
		return t["docket"]
	t["last_day"] = day
	var c := cfg()
	var keep: Array = []
	for cs: Dictionary in t["docket"]:
		if day - int(cs["day"]) < int(c.get("docket_days", 3)) and _alive_resident(store, int(cs["accused"])):
			keep.append(cs)
	t["docket"] = keep
	# Released from gaol, out of the stocks: the sentences that ran out.
	var gl: Array = []
	for g: Dictionary in t["gaol"]:
		if int(g["until"]) > now:
			gl.append(g)
	t["gaol"] = gl
	var want := int(c.get("cases_per_day", 2)) - keep.size()
	if want <= 0:
		return t["docket"]
	# 1. the town's own crime deeds (newest first), and outlaws who yielded
	var seen: Array = t["seen"]
	var since := int(store.tick) - int(c.get("lookback_days", 14)) * DAY
	var ids: Array = Array(store.events_since(0, {"kind": "Deed"}, 4096))  # l10n: ok (kinds of deeds, as the Chronicle files them)
	ids.reverse()
	for ev_id: Variant in ids:
		if want <= 0:
			break
		var ev: Dictionary = store.event(int(ev_id))
		if ev.is_empty() or int(ev.tick) < since or int(ev_id) in seen or (ev.actors as Array).is_empty():
			continue
		var kind: StringName = E.DEED_KINDS[int(ev.deed_kind)]
		var agent := int(ev.actors[0][0])
		if not _alive_resident(store, agent) or _busy(t, agent):
			continue
		var outlaw := (int(store.persons[agent].flags) & E.P_OUTLAW) != 0
		var dc: Dictionary = (live_cfg().get("deed_charges", {}) as Dictionary).get(String(kind), {})
		if dc.is_empty() or not (Judge.is_crime(kind) or (kind == &"Yield" and outlaw)):
			continue
		var victim := 0
		for a: Variant in ev.actors:
			if int(a[1]) == E.R_VICTIM or int(a[1]) == E.R_TARGET:
				victim = int(a[0])
				break
		if ValleyNight.unknown_deed(_session(), int(ev_id)):      # done in the dark, and nobody has told of it
			continue
		seen.append(int(ev_id))
		_add_case(t, store, day, agent, victim, String(dc.get("words", String(kind))), String(kind), int(dc.get("fine_cp", 20)),
			"yield" if kind == &"Yield" else "deed", int(ev_id), int(ev.tick))
		want -= 1
	while seen.size() > 64:
		seen.remove_at(0)
	# 2. the watch's charges, against residents of the working trades
	if want > 0:
		var roles: Array = c.get("accused_roles", [])
		var pool: Array[int] = []
		var everyone: Array[int] = []
		var keys: Array = store.persons.keys()
		keys.sort()
		for id: Variant in keys:
			if not _alive_resident(store, int(id)) or (int(store.persons[id].flags) & E.P_OUTLAW) != 0:
				continue
			everyone.append(int(id))
			if _role(store, int(id)) in roles and not _busy(t, int(id)):
				pool.append(int(id))
		var charges: Array = live_cfg().get("charges", [])
		var ws := _session().world_seed
		var k := 0
		while want > 0 and not pool.is_empty() and not charges.is_empty() and k < 8:
			var accused := pool[_mix(ws, day, k * 2) % pool.size()]
			var ch: Dictionary = charges[_mix(ws, day, k * 2 + 1) % charges.size()]
			var proles: Array = ch.get("plaintiff_roles", [])
			var cands: Array[int] = []
			for id2: int in everyone:
				if id2 != accused and (proles.is_empty() or _role(store, id2) in proles):
					cands.append(id2)
			if cands.is_empty():
				for id3: int in everyone:
					if id3 != accused:
						cands.append(id3)
			k += 1
			if cands.is_empty():
				continue
			var plaintiff := cands[_mix(ws, day, k + 97) % cands.size()]
			_add_case(t, store, day, accused, plaintiff, String(ch.get("words", "")), String(ch.get("deed", ScreenWords.w("valley.court.theft"))),
				int(ch.get("fine_cp", 20)), "watch", 0, now)
			pool.erase(accused)
			want -= 1
	return t["docket"]


func _add_case(t: Dictionary, store: Object, day: int, accused: int, victim: int, words: String, deed: String,
		fine_cp: int, source: String, ev_id: int, at_tick: int) -> void:
	var vname: String = store.display_name(victim) if victim != 0 and store.persons.has(victim) else ScreenWords.w("valley.court.the_town")
	t["docket"].append({"id": int(t["next"]), "day": day, "accused": accused, "name": store.display_name(accused),
		"plaintiff": victim, "plaintiff_name": vname, "charge": words.format({"victim": vname}), "deed": deed,
		"fine_cp": fine_cp, "source": source, "event": ev_id, "at": at_tick})
	t["next"] = int(t["next"]) + 1


## A townsman reported to the bench (ValleyNight): his case is on the docket at once, before the day's draw. `more` rides in
## the case ({proof 0..100, report_slot, coin taken}). Returns the case.
func add_report(accused: int, victim: int, charge: String, deed: String, fine_cp: int, ev_id: int, more: Dictionary) -> Dictionary:
	var store := _store()
	if store == null or not _alive_resident(store, accused):
		return {}
	docket()
	var t := town(_sid())
	_add_case(t, store, _tick() / DAY, accused, victim, charge, deed, fine_cp, "report", ev_id, _tick())
	if ev_id != 0 and not ev_id in (t["seen"] as Array):
		(t["seen"] as Array).append(ev_id)
	var cs: Dictionary = (t["docket"] as Array).back()
	cs.merge(more, true)
	return cs


func case_by_id(id: int) -> Dictionary:
	for cs: Dictionary in town(_sid())["docket"]:
		if int(cs["id"]) == id:
			return cs
	return {}


## The accused's people: kin, spouse or lover, and close friends (opinion >= friend_opinion_pm).
func kin_of(accused: int) -> Array[int]:
	var store := _store()
	var out: Array[int] = []
	if store == null:
		return out
	var friend := int(cfg().get("friend_opinion_pm", 400))
	var keys: Array = store.persons.keys()
	keys.sort()
	for id: Variant in keys:
		var q := int(id)
		if q == accused or not _alive_resident(store, q):
			continue
		if (int(store.bonds(q, accused)) & (E.B_KIN | E.B_SPOUSE | E.B_LOVER)) != 0 or int(store.opinion(q, accused)) >= friend:
			out.append(q)
	return out


func _wealth(store: Object, id: int) -> int:
	return int((store.persons[id] as Dictionary).get("wealth", 0)) / E.FX_ONE


func _take_wealth(store: Object, id: int, cp: int) -> void:
	var p: Dictionary = store.persons[id]
	p["wealth"] = maxi(0, int(p.get("wealth", 0)) - cp * E.FX_ONE)
	store._touch("persons", id)


## The numbers of a verdict on a case (fine, the bench's share, gaol days, the pardon's price).
func terms(cs: Dictionary) -> Dictionary:
	var c := cfg()
	var h := harshness()
	var store := _store()
	var purse := _wealth(store, int(cs["accused"])) if store != null and store.persons.has(int(cs["accused"])) else 0
	var fine := clampi(int(round(float(cs["fine_cp"]) * h)), 1, int(c.get("fine_cap_cp", 60)))
	var price := mini(int(c.get("pardon_price_cp", 40)), purse)
	return {"fine": fine, "share": fine * int(c.get("fine_share_bp", 5000)) / 10000, "hours": int(c.get("stocks_hours", 24)),
		"days": clampi(int(round(float(c.get("gaol_days", 7)) * h)), 1, int(c.get("gaol_max_days", 21))), "price": price,
		"min": int(c.get("pardon_min_cp", 10)), "purse": purse, "harshness": h,
		"can_pardon": price >= int(c.get("pardon_min_cp", 10))}


func repute_word(t: Dictionary) -> String:
	var r: Dictionary = t["repute"]
	var best := "fair"
	var bv := 1
	for k: String in ["venal", "severity", "mercy"]:
		if int(r.get(k, 0)) > bv:
			bv = int(r[k])
			best = k
	return word("repute_" + best)


# ------------------------------------------------------------------ the verdict

## `slot` judges case `case_id` with `verdict` (acquit | fine | stocks | gaol | pardon). Returns {ok, error?, ...}.
## `reeve`: the town's own judge, a Person of its store, where no player sits (slot -1): the fine is then the town's.
func judge(slot: int, case_id: int, verdict: String, reeve: int = 0) -> Dictionary:
	var s := _session()
	var store := _store()
	if s == null or store == null:
		return {"ok": false, "error": "no_session"}
	if reeve == 0 and not bool(may_judge(slot).get("ok", false)):
		return {"ok": false, "error": "no_right"}
	var seen := day != null and day.can_sit()
	if seen and not day.stands_for(case_id):
		return {"ok": false, "error": "not_gathered", "why": word("not_gathered")}
	var why := "" if seen else closed_why()
	if why != "":
		return {"ok": false, "error": "closed", "why": why}
	var cs := case_by_id(case_id)
	if cs.is_empty() or not (verdict in VERDICTS):
		return {"ok": false, "error": "no_case"}
	var tm := terms(cs)
	if verdict == "pardon" and not bool(tm["can_pardon"]):
		return {"ok": false, "error": "cannot_pay"}
	var c := cfg()
	var sid := _sid()
	var t := town(sid)
	var accused := int(cs["accused"])
	var plaintiff := int(cs["plaintiff"])
	var deeds: ValleyDeeds = s.deeds
	var judge_pid := reeve if reeve != 0 else deeds.join_slot(slot)
	var kin := kin_of(accused)
	var before: Dictionary = {}
	for q: int in kin + [accused, plaintiff]:
		if q != 0:
			before[q] = int(store.opinion(q, judge_pid))
	# The coin.
	var coin := 0
	match verdict:
		"fine":
			var paid := mini(int(tm["fine"]), _wealth(store, accused))
			_take_wealth(store, accused, paid)
			coin = paid * int(c.get("fine_share_bp", 5000)) / 10000
		"pardon":
			_take_wealth(store, accused, int(tm["price"]))
			coin = int(tm["price"])
	if coin > 0 and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.credit_coin(slot, coin)
		if s.purse != null:
			s.purse.reconcile(slot)
	# The deed of the judge, seen by whoever stands about the bench; the accused's people are told.
	var lp := ValleyLordPlaces.find_lord(host)
	var bench: Vector3 = lp.placed["court_bench"]["use"] if lp != null and lp.placed.has("court_bench") else Vector3.ZERO
	var dk := String((c.get("verdict_deed", {}) as Dictionary).get(verdict, ScreenWords.w("valley.court.free")))
	var observers: Array = []
	var dp: Variant = host.get(&"deeds_presenter")
	if dp is ValleyDeedsPresenter and is_instance_valid(dp):
		observers = (dp as ValleyDeedsPresenter).observers()
	var rec := deeds.record(slot, StringName(dk), {"victim": accused, "pos": bench, "observers": observers,
		"flags": E.DF_PUBLIC if verdict == "stocks" else 0, "subkind": "court_" + verdict}) if reeve == 0 else _reeve_deed(deeds, reeve, dk, accused, verdict)
	var ev_id := int(rec.get("event", 0))
	if ev_id != 0:
		for q: int in kin:
			if store.info_row(q, ev_id).is_empty():
				store.learn_fact(q, ev_id, judge_pid, 230, 0)
		store.advance_ticks(0)
	if plaintiff != 0 and store.persons.has(plaintiff):
		store.nudge_rel(plaintiff, judge_pid, int((c.get("plaintiff_pm", {}) as Dictionary).get(verdict, 0)), 2)
	# The sentence.
	var now := _tick()
	match verdict:
		"stocks":
			ValleyLaw.of(s).sentence_person(accused, ValleyLaw.STOCKS, int(tm["hours"]) * 60, {"charge": String(cs["charge"]), "judge": judge_pid, "judge_slot": slot})
		"gaol":
			ValleyLaw.of(s).sentence_person(accused, ValleyLaw.GAOL, int(tm["days"]) * DAY, {"charge": String(cs["charge"]), "judge": judge_pid, "judge_slot": slot})
		_:
			ValleyLaw.of(s).end_sentence_of(accused)       # held for the bench: the bench has spoken
	var rk := String((c.get("repute", {}) as Dictionary).get(verdict, ""))
	if rk != "":
		t["repute"][rk] = int(t["repute"].get(rk, 0)) + 1
	(t["heard_ticks"] as Array).append(now)
	t["docket"].erase(cs)
	var vword := word("verdict_" + verdict, tm)
	var roll: Array = t["roll"]
	roll.append({"tick": now, "name": String(cs["name"]), "charge": String(cs["charge"]), "verdict": vword, "judge_slot": slot})
	while roll.size() > int(c.get("roll_keep", 12)):
		roll.remove_at(0)
	var heard: Dictionary = state_of(s)["heard"]
	if reeve == 0:
		heard[str(slot)] = int(heard.get(str(slot), 0)) + 1
	_remember(t, cs, verdict, vword, kin, now)
	# How the accused's people take it.
	var kin_delta := 0
	var kin_names: PackedStringArray = []
	for q: int in kin:
		kin_delta += int(store.opinion(q, judge_pid)) - int(before.get(q, 0))
		kin_names.append(store.display_name(q))
	var town_name := s.settlement_name(sid)
	var line := word("notice", {"town": town_name, "name": String(cs["name"]), "charge": String(cs["charge"]), "verdict": vword})
	var cried := slot if reeve == 0 else int(host.get(&"local_slot"))
	if s.notice_feed != null and s.notice_feed.has_slot(cried) and (reeve == 0 or day._player_near(ValleyCourtDay.LEFT_M)):
		s.notice_feed.push_notice(cried, "event.Verdict", {"text": line, "settlement_id": sid, "player_settlement_id": sid,
			"in_settlement": true, "tick": now, "now_ms": now * 1000, "importance": 0.5, "player_caused": reeve == 0,
			"event_id": ev_id if ev_id != 0 else int(cs["id"])})
	if s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": &"court", "title": word("journal_title", {"town": town_name}), "body": line})
		s.surfaces.flush()
	# An hour of the court's time on the living clock (the Chronicle steps whole hours).
	var rt := ValleyRoadTravel.find(host)
	if seen:
		day.verdict_said(verdict)
	elif rt != null and int(c.get("sit_minutes", 60)) > 0:
		rt._advance_clock(int(c.get("sit_minutes", 60)))
	refresh_visuals()
	ValleyNight.on_verdict(s, cs, verdict, slot)
	last_verdict = {"ok": true, "case": cs.duplicate(), "verdict": verdict, "verdict_words": vword, "coin": coin, "event": ev_id,
		"deed": dk, "kin": kin.duplicate(), "kin_delta": kin_delta, "kin_names": ", ".join(kin_names), "terms": tm,
		"accused_delta": int(store.opinion(accused, judge_pid)) - int(before.get(accused, 0)),
		"plaintiff_delta": int(store.opinion(plaintiff, judge_pid)) - int(before.get(plaintiff, 0)) if plaintiff != 0 else 0,
		"witnesses": (rec.get("witnesses", []) as Array).size(), "line": line}
	return last_verdict


## The reeve's judgement as a deed of theirs: the town's opinions move by the same rules as after a player's.
func _reeve_deed(deeds: ValleyDeeds, reeve: int, kind: String, accused: int, verdict: String) -> Dictionary:
	var store: Object = deeds.ensure()
	var saw: Array = day._everyone().filter(func(id: int) -> bool: return id != reeve and id != accused)
	store.submit_deed(ValleyDeeds.Witness.deed(kind, reeve, [accused], int(store.venue), 1.0, saw, 2 if not saw.is_empty() else 1,
		[0, E.DF_PUBLIC if verdict == "stocks" else 0], -1, "court_" + verdict))
	store.advance_ticks(0)
	return {"event": deeds._last_deed_event(reeve, E.deed_kind(StringName(kind))), "witnesses": saw}


# ------------------------------------------------------------------ what the town says of it

## Keeps what the last sittings decided, and who was there, for the talk of the day.
func _remember(t: Dictionary, cs: Dictionary, verdict: String, vword: String, kin: Array[int], now: int) -> void:
	var told: Array = t.get("told", [])
	told.append({"tick": now, "accused": int(cs["accused"]), "name": day._short(int(cs["accused"])) if day.can_sit() else String(cs["name"]),
		"wronged": int(cs["plaintiff"]), "charge": String(cs["charge"]), "verdict": vword, "kin": kin.duplicate(),
		"how": "free" if verdict in ValleyCourtDay.FREE else ("fined" if verdict == "fine" else "guilty"),
		"there": Array(day._everyone()) if day.can_sit() else []})
	while told.size() > 4:
		told.remove_at(0)
	t["told"] = told
	if verdict in ["stocks", "gaol"]:
		var back: Dictionary = t.get("back", {})
		back[str(int(cs["accused"]))] = {"until": now + (int(cfg().get("stocks_hours", 24)) * 60 if verdict == "stocks" else int(terms(cs)["days"]) * DAY), "how": verdict}
		t["back"] = back


## One line of a pool of the court's words, not longer than `most` (the shortest pools have two short ones), "" when none fits.
static func pick_line(pool: String, seed: int, args: Dictionary, most := 400) -> String:
	var fits: Array[String] = []
	for l: Variant in (live_cfg().get("lines", {}) as Dictionary).get(pool, []):
		var line := VoiceWords.fill(String(l), args)
		if line.length() <= most:
			fits.append(line)
	return fits[_mix(seed, fits.size(), 7919) % fits.size()] if not fits.is_empty() else ""


## What `speaker` says of the bench today: who was there by the part they had, others as hearsay; who was locked up, of
## that, for `back_days`. {text, symbol} or {}.
func talk_line(speaker: int, seed: int, most := 400) -> Dictionary:
	var t := town(_sid())
	var now := _tick()
	var b: Dictionary = (t.get("back", {}) as Dictionary).get(str(speaker), {})
	if not b.is_empty() and now < int(b["until"]) + int(cfg().get("back_days", 3)) * DAY:
		var pool := "talk_back" if now >= int(b["until"]) else "talk_kept"
		var said := pick_line(pool, seed, {}, most)
		return {"text": said, "symbol": "court." + pool} if said != "" else {}
	var told: Array = t.get("told", [])
	for i in range(told.size() - 1, -1, -1):
		var r: Dictionary = told[i]
		if now - int(r["tick"]) > int(cfg().get("talk_hours", 16)) * 60:
			break
		var how := String(r["how"])
		var pool := ""
		if speaker == int(r["accused"]):
			pool = "talk_accused_" + how
		elif speaker == int(r["wronged"]):
			pool = "talk_wronged_" + ("free" if how == "free" else "guilty")
		elif speaker in r["kin"]:
			pool = "talk_kin_" + how
		elif speaker in r["there"] or _mix(seed, speaker, 53) % 3 == 0:
			pool = "talk_town_" + how
		else:
			continue
		var line := pick_line(pool, seed + i, {"name": r["name"], "charge": r["charge"], "verdict": r["verdict"]}, most)
		if line != "":
			return {"text": line, "symbol": "court." + pool}
	return {}


## Who is kept from their work now: [{key, name, kind, text}] with until when and who stands in.
func absences() -> Array:
	var out: Array = []
	var store := _store()
	if day == null or store == null or not day.can_sit():
		return out
	var t := town(_sid())
	for id: int in day._kept:
		var a: ValleyResidents.Agent = day._kept[id]
		var until := int(t["stocks"].get("until", 0)) if a.kept == &"stocks" else 0
		for g: Dictionary in t["gaol"]:
			if a.kept == &"gaol" and int(g["accused"]) == id:
				until = maxi(until, int(g["until"]))
		var stand_in := ""
		for o: ValleyResidents.Agent in day.residents().agents:
			if o != a and o.kept == &"" and o.age != "child" and (String(o.person.get("role", "")) == String(a.person.get("role", "")) or day._person(o) in kin_of(id)):
				stand_in = o.speaker
				break
		var args := {"name": a.speaker, "until": word("until", {"day": until / DAY, "hour": "%02d:00" % (posmod(until, DAY) / 60)}), "other": stand_in}
		out.append({"key": a.key, "name": a.speaker, "kind": String(a.kept),
			"text": word("away_" + String(a.kept), args) + " " + word("stands_in" if stand_in != "" else "nobody_stands_in", args)})
	return out


## Lets the prisoner out of the stocks before their time (anyone may: a Free deed; not the bench's officer: the
## court's fine). Returns {ok, fined}.
func free_stocks(slot: int) -> Dictionary:
	var s := _session()
	var t := town(_sid())
	var st: Dictionary = t["stocks"]
	if s == null or st.is_empty():
		return {"ok": false}
	var deeds: ValleyDeeds = s.deeds
	var dp: Variant = host.get(&"deeds_presenter")
	var observers: Array = (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter and is_instance_valid(dp) else []
	var lp := ValleyLordPlaces.find_lord(host)
	var at: Vector3 = lp.placed["stocks"]["use"] if lp != null and lp.placed.has("stocks") else Vector3.ZERO
	deeds.record(slot, &"Free", {"victim": int(st.get("accused", 0)), "pos": at, "observers": observers, "subkind": "court_stocks_freed"})
	var fined := false
	if not bool(may_judge(slot).get("ok", false)) and s.surfaces != null and s.surfaces.has_player(slot):
		var amt := int(cfg().get("fine_cap_cp", 60))
		fined = s.surfaces.submit(slot, &"issue_fine", {"jurisdiction": "court", "amount": amt, "reason": ScreenWords.w("valley.court.freed_a_prisoner_from_the")}) == ""
		s.surfaces.flush()
	ValleyLaw.of(s).end_sentence_of(int(st.get("accused", 0)))
	refresh_visuals()
	return {"ok": true, "fined": fined, "name": String(st.get("name", ""))}


# ------------------------------------------------------------------ what stands: the bench, the stocks and who is in them

## The court's places for ValleyLordPlaces.show_only: the bench, and the stocks on the green.
func place_wants() -> Dictionary:
	var on := bool(cfg().get("enabled", true))
	return {"court_bench": "court_bench" if on else "", "stocks": "stocks" if on else ""}


## The prisoner in the stocks (or nobody, once the sentence ran out). Called from ValleyLordWorks.refresh.
func refresh_visuals() -> void:
	var t := town(_sid())
	var st: Dictionary = t["stocks"]
	var lp := ValleyLordPlaces.find_lord(host)
	var spot: Variant = lp.placed["stocks"]["pos"] if lp != null and lp.placed.has("stocks") else null
	if st.is_empty() or not (spot is Vector3) or (day != null and (day.on_the_way(int(st["accused"])) or day.in_person(int(st["accused"])))):      # (their own body is there, or on its way)
		if _prisoner != null and is_instance_valid(_prisoner):
			_prisoner.queue_free()
		_prisoner = null
		return
	if _prisoner != null and is_instance_valid(_prisoner) and int(_prisoner.get_meta(&"accused", 0)) == int(st["accused"]):
		return
	if _prisoner != null and is_instance_valid(_prisoner):
		_prisoner.queue_free()
	var yaw := float(lp.placed["stocks"]["yaw"])
	_prisoner = Node3D.new()
	_prisoner.name = "StocksPrisoner"
	_prisoner.set_meta(&"accused", int(st["accused"]))
	_prisoner.set_meta(&"person_name", String(st.get("name", "")))
	add_child(_prisoner)
	_prisoner.global_position = InStocks.place(spot)
	_prisoner.rotation.y = yaw
	if DisplayServer.get_name() != "headless":
		var ws := _session().world_seed
		var look: NpcLook = NpcAssembler.look_for({person_seed = ws * 389 + int(st["accused"]), lineage_seed = ws * 7 + int(st["accused"]),
			culture = &"hearthfolk", role = &"commoner", wealth = &"poor", age_band = &"adult", bare_head = true},
			{culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
		rig.name = "Rig"
		_prisoner.add_child(rig)
		var anim := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
		anim.on_floor = true
		var pose: Dictionary = anim.evaluate(0.016)
		InStocks.pose(pose, rig, 0.0)
		rig.set_pose(pose)
		InStocks.arms(rig, 0.0)


## Who is in the stocks now: {name, accused, until, pos} or {}.
func in_stocks() -> Dictionary:
	var st: Dictionary = town(_sid())["stocks"]
	if st.is_empty():
		return {}
	var out := st.duplicate()
	if day != null and day._kept.has(int(st["accused"])):
		out["pos"] = (day._kept[int(st["accused"])] as ValleyResidents.Agent).pos
		return out
	if _prisoner == null or not is_instance_valid(_prisoner):
		return {}
	out["pos"] = _prisoner.global_position
	return out


# ------------------------------------------------------------------ the cards

func prompt(model: String, slot: int) -> String:
	if model == "stocks":
		return word("stocks_prompt")
	if day != null and day.step() == "sitting":
		return word("bench_prompt_hear" if bool(may_judge(slot).get("ok", false)) else "bench_prompt_plead" if day.can_plead() else "bench_prompt_other")
	return word("bench_prompt" if bool(may_judge(slot).get("ok", false)) else "bench_prompt_other")


func open_card(ref: String, slot: int) -> Dictionary:
	_card_slot = slot
	if ref == "stocks":
		return _present(_stocks_spec())
	if ref.begins_with("away:"):
		return _present(_away_spec(ref.substr(5)))
	_case_open = 0
	if day != null and day.step() == "sitting" and bool(may_judge(slot).get("ok", false)):
		return open_case(slot, int(day.sitting()["case"]))
	return _present(_bench_spec(slot))


## The card of the case that stands before the bench.
func open_case(slot: int, case_id: int) -> Dictionary:
	var cs := case_by_id(case_id)
	if cs.is_empty() or not bool(may_judge(slot).get("ok", false)):
		return {"ok": false}
	_card_slot = slot
	_case_open = case_id
	return _present(_case_spec(cs))


func _roll_facts(t: Dictionary) -> Array[Dictionary]:
	var lines: PackedStringArray = []
	var roll: Array = t["roll"]
	for i in range(roll.size() - 1, maxi(-1, roll.size() - 5), -1):
		var r: Dictionary = roll[i]
		lines.append(word("roll_v", {"date": ScreenWords.w("valley.court.day", {"tick": int((int(r["tick"]) / DAY))}), "name": r["name"], "charge": r["charge"], "verdict": r["verdict"]}))
	if lines.is_empty():
		return []
	return [{"k": word("roll_k"), "v": "\n".join(lines)}]


func _bench_spec(slot: int) -> Dictionary:
	var sid := _sid()
	var t := town(sid)
	var c := cfg()
	var right := may_judge(slot)
	var a := {"town": _session().settlement_name(sid), "realm": String(right.get("realm_name", "")), "open": int(c.get("open_hour", 8)),
		"close": int(c.get("close_hour", 18)), "judged": 0, "week_cap": int(c.get("cases_per_week", 6)), "repute": repute_word(t)}
	var choices: Array = []
	var body := ""
	if not bool(right.get("ok", false)):
		body = word("bench_body_other", a)
		if day != null and day.step() != "":
			body += "\n" + _sitting_words()
			if day.can_plead():
				choices.append({"id": "plead_for", "text": word("plead_for"), "hint": word("h_plead_for"), "enabled": true})
				choices.append({"id": "plead_against", "text": word("plead_against"), "hint": word("h_plead_against"), "enabled": true})
	else:
		var why := closed_why()
		var dk := docket(sid)
		a["waiting"] = word("waiting_one" if dk.size() == 1 else ("waiting_none" if dk.is_empty() else "waiting_many"), {"n": dk.size()})
		a["judged"] = heard_this_week(sid)
		body = word("bench_body_judge", a)
		if day != null and day.step() != "":
			body += "\n" + _sitting_words()
		elif why != "":
			body += "\n" + word("bench_closed", {"why": why})
		elif dk.is_empty():
			body += "\n" + word("no_cases")
		else:
			for cs: Dictionary in dk:
				choices.append({"id": "case_%d" % int(cs["id"]), "text": word("case_choice", cs), "hint": "", "enabled": true})
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	return {"title": word("bench_title", a), "subtitle": String(a["realm"]), "body": body, "facts": _roll_facts(t), "choices": choices,
		"ref": "court_bench"}


## How far the sitting is, and who does not come to it.
func _sitting_words() -> String:
	var st := day.sitting()
	var cs := case_by_id(int(st["case"]))
	return (word("sitting_" + String(st["step"]), {"name": String(cs.get("name", ""))}) + " " + ValleyCourtDay.missing_words(st["missing"])).strip_edges()


func _case_spec(cs: Dictionary) -> Dictionary:
	var store := _store()
	var tm := terms(cs)
	var kin := kin_of(int(cs["accused"]))
	var kn: PackedStringArray = []
	for q: int in kin:
		kn.append(store.display_name(q))
	var ev := ""
	match String(cs["source"]):
		"deed":
			ev = word("evidence_deed", {"when": ScreenWords.w("valley.court.day_2", {"at": int((int(cs["at"]) / DAY))})})
		"yield":
			ev = word("evidence_yield", {"victim": cs["plaintiff_name"]})
		_:
			ev = word("evidence_watch")
	var args := tm.duplicate()
	args["plaintiff"] = String(cs["plaintiff_name"])
	var choices: Array = []
	for v: String in VERDICTS:
		var on := v != "pardon" or bool(tm["can_pardon"])
		choices.append({"id": "v_" + v, "text": word("v_" + v if on else "v_pardon_poor", args), "hint": word("h_" + v, args), "enabled": on})
	choices.append({"id": "back", "text": word("back"), "hint": "", "enabled": true})
	var facts: Array[Dictionary] = [
		{"k": word("case_k_kin"), "v": ", ".join(kn) if not kn.is_empty() else word("kin_none")},
		{"k": word("case_k_purse"), "v": VoiceWords.money(int(tm["purse"]))},
		{"k": word("case_k_fine"), "v": VoiceWords.money(int(tm["fine"]))},
	]
	return {"title": word("case_title", cs), "subtitle": String(cs["charge"]),
		"body": (word("case_body", {"charge": cs["charge"], "plaintiff": cs["plaintiff_name"], "evidence": ev})
			+ " " + (ValleyCourtDay.missing_words(day.sitting().get("missing", [])) if day != null else "")).strip_edges(), "facts": facts,
		"choices": choices, "ref": "court_case"}


func _done_spec(r: Dictionary) -> Dictionary:
	var cs: Dictionary = r["case"]
	var coin := word("done_coin", {"coin": int(r["coin"])}) if int(r["coin"]) > 0 else ""
	var op := ""
	if String(r["kin_names"]) != "" and int(r["kin_delta"]) != 0:
		op = word("done_opinion" if int(r["kin_delta"]) < 0 else "done_opinion_up", {"kin": r["kin_names"]})
	return {"title": word("done_title"), "subtitle": String(cs["name"]),
		"body": word("done_body", {"name": cs["name"], "charge": cs["charge"], "verdict": r["verdict_words"], "coin": coin, "opinion": op}),
		"facts": [], "choices": [{"id": "ok", "text": word("ok"), "hint": "", "enabled": true}], "ref": "court_done"}


func _stocks_spec() -> Dictionary:
	var st: Dictionary = town(_sid())["stocks"]
	var choices: Array = []
	var body := word("stocks_body_empty")
	if not st.is_empty():
		var hours := maxi(1, (int(st["until"]) - _tick() + 59) / 60)
		body = word("stocks_body", {"name": st["name"], "charge": st["charge"], "hours": hours})
		if day != null and day._kept.has(int(st["accused"])):
			choices.append({"id": "talk", "text": word("stocks_talk", st), "hint": "", "enabled": true})
		choices.append({"id": "free", "text": word("stocks_free"), "hint": "", "enabled": true})
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	return {"title": word("stocks_title"), "subtitle": _session().settlement_name(_sid()), "body": body, "facts": [], "choices": choices,
		"ref": "stocks"}


func _away_spec(key: String) -> Dictionary:
	for ab: Dictionary in absences():
		if String(ab["key"]) == key:
			return {"title": word("away_title", ab), "subtitle": _session().settlement_name(_sid()), "body": String(ab["text"]), "facts": [],
				"choices": [{"id": "leave", "text": word("leave"), "hint": "", "enabled": true}], "ref": "away"}
	return _bench_spec(_card_slot)


func _present(spec: Dictionary) -> Dictionary:
	spec["realm_material"] = "forge_iron"
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CourtCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(func() -> void:
			if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
				host.call(&"sync_modal_input_state", true))
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, _card_slot)
	last_card = spec.duplicate(true)
	_card.present(spec)
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	return {"ok": true, "ref": String(spec.get("ref", ""))}


func _on_choice(id: String) -> void:
	var slot := _card_slot
	if id.begins_with("case_"):
		var cs := case_by_id(int(id.substr(5)))
		if not cs.is_empty() and day != null and day.can_sit():
			_call(slot, cs)
			return
		if not cs.is_empty():
			_case_open = int(cs["id"])
			_present(_case_spec(cs))
			return
	elif id.begins_with("v_") and _case_open != 0:
		var r := judge(slot, _case_open, id.substr(2))
		_case_open = 0
		if bool(r.get("ok", false)):
			_present(_done_spec(r))
			return
		_toast(String(r.get("why", r.get("error", ""))))
		_present(_bench_spec(slot))
		return
	elif id.begins_with("plead_"):
		if day.plead(slot, 1 if id == "plead_for" else -1):
			_toast(word("pled_for" if id == "plead_for" else "pled_against"))
	elif id == "back" and day != null and day.step() == "sitting":
		pass                               # they stand there still: the bench's key opens the case again
	elif id == "back":
		_case_open = 0
		_present(_bench_spec(slot))
		return
	elif id == "talk":
		var a: ValleyResidents.Agent = day._kept.get(int(town(_sid())["stocks"].get("accused", 0)))
		close_card()
		if a != null:
			ValleyTalk.of(host).talk_to_key(a.key)
		return
	elif id == "free":
		var fr := free_stocks(slot)
		if bool(fr.get("ok", false)):
			_toast(word("stocks_freed", fr))
	close_card()


## The watch is sent for the accused; the card opens again when they stand.
func _call(slot: int, cs: Dictionary) -> void:
	var r := day.call_case(int(cs["id"]), slot)
	var who := ValleyCourtDay.missing_words(r["missing"])
	if bool(r["ok"]):
		_toast((word("called", cs) + " " + who).strip_edges())
	else:
		_toast((who + " " + word("case_waits")).strip_edges())
	close_card()


func _toast(line: String) -> void:
	var h: Variant = host.get(&"hud") if host != null else null
	if line != "" and h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


func close_card() -> void:
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()


func is_card_open() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


# ------------------------------------------------------------------ saved with the journey (CRIM, valley_court)

class SaveAdapter extends RefCounted:
	## The ValleySession, held weakly (the session holds this adapter in its meta: a strong ref back would leak).
	var session: Object:
		get:
			return _sref.get_ref() if _sref != null else null
		set(v):
			_sref = weakref(v) if v != null else null
	var _sref: WeakRef = null

	func save_chunk_tag() -> String:
		return "CRIM"  # l10n: ok (a tag of the save file)

	func save_chunk_scope() -> String:
		return "mixed"

	func save_shared_dict() -> Dictionary:
		var st := ValleyCourt.state_of(session)
		return {"schema_version": SCHEMA_VERSION, "towns": (st.get("towns", {}) as Dictionary).duplicate(true),
			"sentences": (st.get("sentences", []) as Array).duplicate(true), "night": (st.get("night", {}) as Dictionary).duplicate(true)}

	func load_shared_dict(d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_court shared section is not a Dictionary"}
		var towns: Variant = (d as Dictionary).get("towns", {})
		if not (towns is Dictionary):
			return {"ok": false, "error": "valley_court towns is not a Dictionary"}
		var st := ValleyCourt.state_of(session)
		st["towns"] = ValleyCourt._ints((towns as Dictionary).duplicate(true))
		var sen: Variant = (d as Dictionary).get("sentences", [])          # cloud X night: optional, absent in older saves
		var ngt: Variant = (d as Dictionary).get("night", {})
		st["sentences"] = ValleyCourt._ints((sen as Array).duplicate(true)) if sen is Array else []
		st["night"] = ValleyCourt._ints((ngt as Dictionary).duplicate(true)) if ngt is Dictionary else {}
		return {"ok": true, "error": ""}

	func to_dict(slot: int) -> Dictionary:
		var heard: Dictionary = ValleyCourt.state_of(session).get("heard", {})
		return {"heard": int(heard.get(str(slot), 0))}

	func from_dict(slot: int, d: Variant) -> Dictionary:
		if not (d is Dictionary):
			return {"ok": false, "error": "valley_court[%d] is not a Dictionary" % slot}
		(ValleyCourt.state_of(session)["heard"] as Dictionary)[str(slot)] = int((d as Dictionary).get("heard", 0))
		return {"ok": true, "error": ""}

	## GameSession snapshot/rollback around a load: a save without a court leaves none.
	func begin_staged_load() -> void:
		var st := ValleyCourt.state_of(session)
		st["towns"] = {}
		st["heard"] = {}
		st["sentences"] = []
		st["night"] = {}


## JSON gives numbers back as floats: the court's ids, ticks and counts are whole numbers again.
static func _ints(v: Variant) -> Variant:
	if v is float and float(v) == floorf(float(v)):
		return int(v)
	if v is Dictionary:
		for k: Variant in (v as Dictionary).keys():
			(v as Dictionary)[k] = _ints((v as Dictionary)[k])
	elif v is Array:
		for i in (v as Array).size():
			(v as Array)[i] = _ints((v as Array)[i])
	return v


static func adapter_of(session: Object) -> SaveAdapter:
	if session == null:
		return null
	if session.has_meta(META_ADAPTER):
		var a_v: Variant = session.get_meta(META_ADAPTER)
		if a_v is SaveAdapter:
			return a_v as SaveAdapter
	var a := SaveAdapter.new()
	a.session = session
	session.set_meta(META_ADAPTER, a)
	return a


## ValleySession._register_session_subsystems.
static func register(session: Object) -> void:
	var gs: Variant = session.get(&"game_session")
	if gs != null:
		(gs as Object).call(&"register_subsystem", "valley_court", adapter_of(session))


## ValleySession.load_valley, before anything is read.
static func begin_load(session: Object) -> void:
	var a := adapter_of(session)
	if a != null:
		a.begin_staged_load()
