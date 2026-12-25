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


static func live_cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"court": {}, "words": {}}
	zzt = LoadTrace.zz(zzt, "valley_court.gd live_cfg:60")
	return _cfg


static func cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return live_cfg().get("court", {}) as Dictionary


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var w: Variant = (live_cfg().get("words", {}) as Dictionary).get(key, key)
	zzt = LoadTrace.zz(zzt, "valley_court.gd word:69")
	return VoiceWords.fill(String(w), args)


static func find(p_host: Node) -> ValleyCourt:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_court.gd find:74")
	return n as ValleyCourt


static func of(p_host: Node) -> ValleyCourt:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_court.gd of:79")
	if n != null:
		return n
	zzt = LoadTrace.zz(zzt, "valley_court.gd of:81")
	var c := ValleyCourt.new()
	zzt = LoadTrace.zz(zzt, "valley_court.gd of:82")
	c.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_court.gd of:83")
	c.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_court.gd of:84")
	p_host.add_child(c)
	zzt = LoadTrace.zz(zzt, "valley_court.gd of:85")
	return c


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "valley_court.gd _session:95")
	return s as ValleySession if s is ValleySession else null


func _store() -> Object:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _store:100")
	if s == null or s.deeds == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_court.gd _store:102")
	return s.deeds.ensure()


func _tick() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _tick:107")
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


# ------------------------------------------------------------------ the court's state (saved: CRIM valley_court)

## The court's state on the session: {schema_version, towns: {sid(str): town}} (created on first use).
static func state_of(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_court.gd state_of:116")
	if not session.has_meta(META):
		session.set_meta(META, {"schema_version": SCHEMA_VERSION, "towns": {}, "heard": {}})
	zzt = LoadTrace.zz(zzt, "valley_court.gd state_of:118")
	return session.get_meta(META) as Dictionary


func town(sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := state_of(_session())
	zzt = LoadTrace.zz(zzt, "valley_court.gd town:123")
	var towns: Dictionary = st["towns"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd town:124")
	var k := str(sid)
	zzt = LoadTrace.zz(zzt, "valley_court.gd town:125")
	if not towns.has(k):
		towns[k] = {"docket": [], "roll": [], "heard_ticks": [], "last_day": -1, "seen": [], "stocks": {},
			"gaol": [], "repute": {"mercy": 0, "severity": 0, "venal": 0}, "next": 1}
	zzt = LoadTrace.zz(zzt, "valley_court.gd town:128")
	_from_law(towns[k], sid)
	zzt = LoadTrace.zz(zzt, "valley_court.gd town:129")
	return towns[k]


## Who sits in the stocks and in gaol is the law's record (ValleyLaw.sentenced, docs/cloud/x/night.md); `stocks` and `gaol`
## here are its reading, for the bench. A row without the law's mark (an old save, a hand that wrote it here) is taken
## into the record first.
func _from_law(t: Dictionary, sid: int) -> void:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(_session())
	zzt = LoadTrace.zz(zzt, "valley_court.gd _from_law:137")
	if law == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_court.gd _from_law:139")
	var now := _tick()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _from_law:140")
	var strays: Array = (t["gaol"] as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _from_law:141")
	strays.append(t["stocks"])
	zzt = LoadTrace.zz(zzt, "valley_court.gd _from_law:142")
	for i in strays.size():
		var g: Dictionary = strays[i]
		if g.is_empty() or bool(g.get("law", false)) or int(g["until"]) <= now:
			continue
		var what := ValleyLaw.STOCKS if i == strays.size() - 1 else ValleyLaw.GAOL
		law.sentence_person(int(g["accused"]), what, int(g["until"]) - now, {"charge": String(g.get("charge", ""))})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _from_law:148")
	t["stocks"] = {}
	zzt = LoadTrace.zz(zzt, "valley_court.gd _from_law:149")
	t["gaol"] = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd _from_law:150")
	for r: Dictionary in law.sentenced(sid):
		var row := {"accused": int(r.person), "name": String(r.name), "charge": String(r.charge), "until": int(r.until), "law": true}
		if String(r.what) != ValleyLaw.STOCKS:
			t["gaol"].append(row)
		elif (t["stocks"] as Dictionary).is_empty():
			t["stocks"] = row


## How harsh the journey's law is (the host's politics.law_harshness, New Journey), clamped by the data.
func harshness() -> float:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_court.gd harshness:161")
	var ov := _JourneyKnobs.overrides_of(_session())
	zzt = LoadTrace.zz(zzt, "valley_court.gd harshness:162")
	var h := 1.0
	zzt = LoadTrace.zz(zzt, "valley_court.gd harshness:163")
	var v: Variant = ov.get(HARSH_KNOB, 1.0)
	zzt = LoadTrace.zz(zzt, "valley_court.gd harshness:164")
	if (v is float or v is int) and not (v is bool):
		h = float(v)
	zzt = LoadTrace.zz(zzt, "valley_court.gd harshness:166")
	return clampf(h, float(c.get("harshness_min", 0.25)), float(c.get("harshness_max", 3.0)))


func _sid() -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _sid:171")
	return s.active_settlement_id if s != null else 0


func _settlement_row(sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _settlement_row:176")
	if s == null or s.chronicle == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_court.gd _settlement_row:178")
	for st: Variant in s.chronicle.call(&"get_settlements"):
		if st is Dictionary and int((st as Dictionary).get("id", 0)) == sid:
			return st
	zzt = LoadTrace.zz(zzt, "valley_court.gd _settlement_row:181")
	return {}


## The slot's Chronicle person.
func person_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_court.gd person_of:187")
	if s == null or s.chronicle == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_court.gd person_of:189")
	for row_v: Variant in s.chronicle.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == slot and bool(row.get("active", false)):
			return int(row.get("person", 0))
	zzt = LoadTrace.zz(zzt, "valley_court.gd person_of:193")
	return 0


## May `slot` judge in the town the valley stands in? {ok, realm, realm_name}: a station in the realm that holds it.
func may_judge(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:199")
	var rec := _settlement_row(_sid())
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:200")
	var owner := int(rec.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:201")
	var rname := ""
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:202")
	if s != null and owner != 0:
		rname = String((s.chronicle.call(&"get_realm_policy", owner) as Dictionary).get("name", ""))
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:204")
	var pid := person_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:205")
	if s == null or pid == 0 or owner == 0 or not s.chronicle.has_method(&"directive_check"):
		return {"ok": false, "realm": owner, "realm_name": rname}
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:207")
	var chk: Dictionary = s.chronicle.call(&"directive_check", pid, 1, 0)
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:208")
	var ok := bool(chk.get("station", false)) and int(chk.get("faction", 0)) == owner
	zzt = LoadTrace.zz(zzt, "valley_court.gd may_judge:209")
	return {"ok": ok, "realm": owner, "realm_name": rname}


## Why the bench does not sit now ("" when it sits).
func closed_why() -> String:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:215")
	if not bool(c.get("enabled", true)):
		return word("closed_off")
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:217")
	var hour := posmod(_tick(), DAY) / 60
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:218")
	if hour < int(c.get("open_hour", 8)) or hour >= int(c.get("close_hour", 18)):
		return word("closed_hours", {"open": int(c.get("open_hour", 8)), "close": int(c.get("close_hour", 18))})
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:220")
	var rec := _settlement_row(_sid())
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:221")
	var shut: Array = c.get("closed_when", [])
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:222")
	if "siege" in shut and bool(rec.get("besieged", false)):
		return word("closed_siege")
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:224")
	if "fire" in shut and bool(rec.get("fire", false)):
		return word("closed_fire")
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:226")
	if heard_this_week(_sid()) >= int(c.get("cases_per_week", 6)):
		return word("closed_week")
	zzt = LoadTrace.zz(zzt, "valley_court.gd closed_why:228")
	return ""


## Cases heard in the town in the last seven days (a rolling week: the bench's bound).
func heard_this_week(sid: int) -> int:
	var zzt := Time.get_ticks_usec()
	var t := town(sid)
	zzt = LoadTrace.zz(zzt, "valley_court.gd heard_this_week:234")
	var since := _tick() - DAY * 7
	zzt = LoadTrace.zz(zzt, "valley_court.gd heard_this_week:235")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd heard_this_week:236")
	for at: Variant in t["heard_ticks"]:
		if int(at) > since:
			keep.append(int(at))
	zzt = LoadTrace.zz(zzt, "valley_court.gd heard_this_week:239")
	t["heard_ticks"] = keep
	zzt = LoadTrace.zz(zzt, "valley_court.gd heard_this_week:240")
	return keep.size()


# ------------------------------------------------------------------ the docket

static func _mix(a: int, b: int, c: int) -> int:
	var zzt := Time.get_ticks_usec()
	var h := (a * 73856093) ^ (b * 19349663) ^ (c * 83492791)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _mix:247")
	h = (h ^ (h >> 13)) * 1274126177
	zzt = LoadTrace.zz(zzt, "valley_court.gd _mix:248")
	return (h ^ (h >> 16)) & 0x7FFFFFFF


func _role(store: Object, id: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(store.token(int((store.persons[id] as Dictionary).get("role", 0))))


func _alive_resident(store: Object, id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = store.persons.get(id, {})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _alive_resident:257")
	return not p.is_empty() and (int(p.flags) & E.P_ALIVE) != 0 and (int(p.flags) & E.P_PLAYER) == 0 and not store.is_visitor(id)


func _busy(t: Dictionary, id: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if ValleyFriends.on_road(_store(), id):      # out with a player: charged when they are home again
		return true
	zzt = LoadTrace.zz(zzt, "valley_court.gd _busy:263")
	for c: Dictionary in t["docket"]:
		if int(c["accused"]) == id:
			return true
	zzt = LoadTrace.zz(zzt, "valley_court.gd _busy:266")
	if not (t["stocks"] as Dictionary).is_empty() and int(t["stocks"].get("accused", 0)) == id:
		return true
	zzt = LoadTrace.zz(zzt, "valley_court.gd _busy:268")
	for g: Dictionary in t["gaol"]:
		if int(g["accused"]) == id and int(g["until"]) > _tick():
			return true
	zzt = LoadTrace.zz(zzt, "valley_court.gd _busy:271")
	return false


## Draws the day's docket for the town once a day (bounded). Returns the docket.
func docket(sid: int = -1) -> Array:
	var zzt := Time.get_ticks_usec()
	if sid < 0:
		sid = _sid()
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:278")
	var t := town(sid)
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:279")
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:280")
	if store == null:
		return t["docket"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:282")
	var now := _tick()
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:283")
	var day := now / DAY
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:284")
	if int(t["last_day"]) == day:
		return t["docket"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:286")
	t["last_day"] = day
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:287")
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:288")
	var keep: Array = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:289")
	for cs: Dictionary in t["docket"]:
		if day - int(cs["day"]) < int(c.get("docket_days", 3)) and _alive_resident(store, int(cs["accused"])):
			keep.append(cs)
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:292")
	t["docket"] = keep
	# Released from gaol, out of the stocks: the sentences that ran out.
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:294")
	var gl: Array = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:295")
	for g: Dictionary in t["gaol"]:
		if int(g["until"]) > now:
			gl.append(g)
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:298")
	t["gaol"] = gl
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:299")
	var want := int(c.get("cases_per_day", 2)) - keep.size()
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:300")
	if want <= 0:
		return t["docket"]
	# 1. the town's own crime deeds (newest first), and outlaws who yielded
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:303")
	var seen: Array = t["seen"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:304")
	var since := int(store.tick) - int(c.get("lookback_days", 14)) * DAY
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:305")
	var ids: Array = Array(store.events_since(0, {"kind": "Deed"}, 4096))  # l10n: ok (kinds of deeds, as the Chronicle files them)
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:306")
	ids.reverse()
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:307")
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
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:332")
	while seen.size() > 64:
		seen.remove_at(0)
	# 2. the watch's charges, against residents of the working trades
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:335")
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
	zzt = LoadTrace.zz(zzt, "valley_court.gd docket:370")
	return t["docket"]


func _add_case(t: Dictionary, store: Object, day: int, accused: int, victim: int, words: String, deed: String,
		fine_cp: int, source: String, ev_id: int, at_tick: int) -> void:
	var zzt := Time.get_ticks_usec()
	var vname: String = store.display_name(victim) if victim != 0 and store.persons.has(victim) else ScreenWords.w("valley.court.the_town")
	zzt = LoadTrace.zz(zzt, "valley_court.gd _add_case:376")
	t["docket"].append({"id": int(t["next"]), "day": day, "accused": accused, "name": store.display_name(accused),
		"plaintiff": victim, "plaintiff_name": vname, "charge": words.format({"victim": vname}), "deed": deed,
		"fine_cp": fine_cp, "source": source, "event": ev_id, "at": at_tick})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _add_case:379")
	t["next"] = int(t["next"]) + 1


## A townsman reported to the bench (ValleyNight): his case is on the docket at once, before the day's draw. `more` rides in
## the case ({proof 0..100, report_slot, coin taken}). Returns the case.
func add_report(accused: int, victim: int, charge: String, deed: String, fine_cp: int, ev_id: int, more: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_court.gd add_report:386")
	if store == null or not _alive_resident(store, accused):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_court.gd add_report:388")
	docket()
	zzt = LoadTrace.zz(zzt, "valley_court.gd add_report:389")
	var t := town(_sid())
	zzt = LoadTrace.zz(zzt, "valley_court.gd add_report:390")
	_add_case(t, store, _tick() / DAY, accused, victim, charge, deed, fine_cp, "report", ev_id, _tick())
	zzt = LoadTrace.zz(zzt, "valley_court.gd add_report:391")
	if ev_id != 0 and not ev_id in (t["seen"] as Array):
		(t["seen"] as Array).append(ev_id)
	zzt = LoadTrace.zz(zzt, "valley_court.gd add_report:393")
	var cs: Dictionary = (t["docket"] as Array).back()
	zzt = LoadTrace.zz(zzt, "valley_court.gd add_report:394")
	cs.merge(more, true)
	zzt = LoadTrace.zz(zzt, "valley_court.gd add_report:395")
	return cs


func case_by_id(id: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for cs: Dictionary in town(_sid())["docket"]:
		if int(cs["id"]) == id:
			return cs
	zzt = LoadTrace.zz(zzt, "valley_court.gd case_by_id:402")
	return {}


## The accused's people: kin, spouse or lover, and close friends (opinion >= friend_opinion_pm).
func kin_of(accused: int) -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_court.gd kin_of:408")
	var out: Array[int] = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd kin_of:409")
	if store == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_court.gd kin_of:411")
	var friend := int(cfg().get("friend_opinion_pm", 400))
	zzt = LoadTrace.zz(zzt, "valley_court.gd kin_of:412")
	var keys: Array = store.persons.keys()
	zzt = LoadTrace.zz(zzt, "valley_court.gd kin_of:413")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_court.gd kin_of:414")
	for id: Variant in keys:
		var q := int(id)
		if q == accused or not _alive_resident(store, q):
			continue
		if (int(store.bonds(q, accused)) & (E.B_KIN | E.B_SPOUSE | E.B_LOVER)) != 0 or int(store.opinion(q, accused)) >= friend:
			out.append(q)
	zzt = LoadTrace.zz(zzt, "valley_court.gd kin_of:420")
	return out


func _wealth(store: Object, id: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int((store.persons[id] as Dictionary).get("wealth", 0)) / E.FX_ONE


func _take_wealth(store: Object, id: int, cp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = store.persons[id]
	zzt = LoadTrace.zz(zzt, "valley_court.gd _take_wealth:429")
	p["wealth"] = maxi(0, int(p.get("wealth", 0)) - cp * E.FX_ONE)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _take_wealth:430")
	store._touch("persons", id)


## The numbers of a verdict on a case (fine, the bench's share, gaol days, the pardon's price).
func terms(cs: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_court.gd terms:436")
	var h := harshness()
	zzt = LoadTrace.zz(zzt, "valley_court.gd terms:437")
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_court.gd terms:438")
	var purse := _wealth(store, int(cs["accused"])) if store != null and store.persons.has(int(cs["accused"])) else 0
	zzt = LoadTrace.zz(zzt, "valley_court.gd terms:439")
	var fine := clampi(int(round(float(cs["fine_cp"]) * h)), 1, int(c.get("fine_cap_cp", 60)))
	zzt = LoadTrace.zz(zzt, "valley_court.gd terms:440")
	var price := mini(int(c.get("pardon_price_cp", 40)), purse)
	zzt = LoadTrace.zz(zzt, "valley_court.gd terms:441")
	return {"fine": fine, "share": fine * int(c.get("fine_share_bp", 5000)) / 10000, "hours": int(c.get("stocks_hours", 24)),
		"days": clampi(int(round(float(c.get("gaol_days", 7)) * h)), 1, int(c.get("gaol_max_days", 21))), "price": price,
		"min": int(c.get("pardon_min_cp", 10)), "purse": purse, "harshness": h,
		"can_pardon": price >= int(c.get("pardon_min_cp", 10))}


func repute_word(t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = t["repute"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd repute_word:449")
	var best := "fair"
	zzt = LoadTrace.zz(zzt, "valley_court.gd repute_word:450")
	var bv := 1
	zzt = LoadTrace.zz(zzt, "valley_court.gd repute_word:451")
	for k: String in ["venal", "severity", "mercy"]:
		if int(r.get(k, 0)) > bv:
			bv = int(r[k])
			best = k
	zzt = LoadTrace.zz(zzt, "valley_court.gd repute_word:455")
	return word("repute_" + best)


# ------------------------------------------------------------------ the verdict

## `slot` judges case `case_id` with `verdict` (acquit | fine | stocks | gaol | pardon). Returns {ok, error?, ...}.
func judge(slot: int, case_id: int, verdict: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:463")
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:464")
	if s == null or store == null:
		return {"ok": false, "error": "no_session"}
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:466")
	if not bool(may_judge(slot).get("ok", false)):
		return {"ok": false, "error": "no_right"}
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:468")
	var why := closed_why()
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:469")
	if why != "":
		return {"ok": false, "error": "closed", "why": why}
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:471")
	var cs := case_by_id(case_id)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:472")
	if cs.is_empty() or not (verdict in VERDICTS):
		return {"ok": false, "error": "no_case"}
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:474")
	var tm := terms(cs)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:475")
	if verdict == "pardon" and not bool(tm["can_pardon"]):
		return {"ok": false, "error": "cannot_pay"}
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:477")
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:478")
	var sid := _sid()
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:479")
	var t := town(sid)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:480")
	var accused := int(cs["accused"])
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:481")
	var plaintiff := int(cs["plaintiff"])
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:482")
	var deeds: ValleyDeeds = s.deeds
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:483")
	var judge_pid := deeds.join_slot(slot)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:484")
	var kin := kin_of(accused)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:485")
	var before: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:486")
	for q: int in kin + [accused, plaintiff]:
		if q != 0:
			before[q] = int(store.opinion(q, judge_pid))
	# The coin.
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:490")
	var coin := 0
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:491")
	match verdict:
		"fine":
			var paid := mini(int(tm["fine"]), _wealth(store, accused))
			_take_wealth(store, accused, paid)
			coin = paid * int(c.get("fine_share_bp", 5000)) / 10000
		"pardon":
			_take_wealth(store, accused, int(tm["price"]))
			coin = int(tm["price"])
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:499")
	if coin > 0 and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.credit_coin(slot, coin)
		if s.purse != null:
			s.purse.reconcile(slot)
	# The deed of the judge, seen by whoever stands about the bench; the accused's people are told.
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:504")
	var lp := ValleyLordPlaces.find_lord(host)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:505")
	var bench: Vector3 = lp.placed["court_bench"]["use"] if lp != null and lp.placed.has("court_bench") else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:506")
	var dk := String((c.get("verdict_deed", {}) as Dictionary).get(verdict, ScreenWords.w("valley.court.free")))
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:507")
	var observers: Array = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:508")
	var dp: Variant = host.get(&"deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:509")
	if dp is ValleyDeedsPresenter and is_instance_valid(dp):
		observers = (dp as ValleyDeedsPresenter).observers()
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:511")
	var rec := deeds.record(slot, StringName(dk), {"victim": accused, "pos": bench, "observers": observers,
		"flags": E.DF_PUBLIC if verdict == "stocks" else 0, "subkind": "court_" + verdict})
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:513")
	var ev_id := int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:514")
	if ev_id != 0:
		for q: int in kin:
			if store.info_row(q, ev_id).is_empty():
				store.learn_fact(q, ev_id, judge_pid, 230, 0)
		store.advance_ticks(0)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:519")
	if plaintiff != 0 and store.persons.has(plaintiff):
		store.nudge_rel(plaintiff, judge_pid, int((c.get("plaintiff_pm", {}) as Dictionary).get(verdict, 0)), 2)
	# The sentence.
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:522")
	var now := _tick()
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:523")
	match verdict:
		"stocks":
			ValleyLaw.of(s).sentence_person(accused, ValleyLaw.STOCKS, int(tm["hours"]) * 60, {"charge": String(cs["charge"]), "judge": judge_pid, "judge_slot": slot})
		"gaol":
			ValleyLaw.of(s).sentence_person(accused, ValleyLaw.GAOL, int(tm["days"]) * DAY, {"charge": String(cs["charge"]), "judge": judge_pid, "judge_slot": slot})
		_:
			ValleyLaw.of(s).end_sentence_of(accused)       # held for the bench: the bench has spoken
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:530")
	var rk := String((c.get("repute", {}) as Dictionary).get(verdict, ""))
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:531")
	if rk != "":
		t["repute"][rk] = int(t["repute"].get(rk, 0)) + 1
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:533")
	(t["heard_ticks"] as Array).append(now)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:534")
	t["docket"].erase(cs)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:535")
	var vword := word("verdict_" + verdict, tm)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:536")
	var roll: Array = t["roll"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:537")
	roll.append({"tick": now, "name": String(cs["name"]), "charge": String(cs["charge"]), "verdict": vword, "judge_slot": slot})
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:538")
	while roll.size() > int(c.get("roll_keep", 12)):
		roll.remove_at(0)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:540")
	var heard: Dictionary = state_of(s)["heard"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:541")
	heard[str(slot)] = int(heard.get(str(slot), 0)) + 1
	# How the accused's people take it.
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:543")
	var kin_delta := 0
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:544")
	var kin_names: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:545")
	for q: int in kin:
		kin_delta += int(store.opinion(q, judge_pid)) - int(before.get(q, 0))
		kin_names.append(store.display_name(q))
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:548")
	var town_name := s.settlement_name(sid)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:549")
	var line := word("notice", {"town": town_name, "name": String(cs["name"]), "charge": String(cs["charge"]), "verdict": vword})
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:550")
	if s.notice_feed != null and s.notice_feed.has_slot(slot):
		s.notice_feed.push_notice(slot, "event.Verdict", {"text": line, "settlement_id": sid, "player_settlement_id": sid,
			"in_settlement": true, "tick": now, "now_ms": now * 1000, "importance": 0.5, "player_caused": true,
			"event_id": ev_id if ev_id != 0 else int(cs["id"])})
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:554")
	if s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": &"court", "title": word("journal_title", {"town": town_name}), "body": line})
		s.surfaces.flush()
	# An hour of the court's time on the living clock (the Chronicle steps whole hours).
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:558")
	var rt := ValleyRoadTravel.find(host)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:559")
	if rt != null and int(c.get("sit_minutes", 60)) > 0:
		rt._advance_clock(int(c.get("sit_minutes", 60)))
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:561")
	refresh_visuals()
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:562")
	ValleyNight.on_verdict(s, cs, verdict, slot)
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:563")
	last_verdict = {"ok": true, "case": cs.duplicate(), "verdict": verdict, "verdict_words": vword, "coin": coin, "event": ev_id,
		"deed": dk, "kin": kin.duplicate(), "kin_delta": kin_delta, "kin_names": ", ".join(kin_names), "terms": tm,
		"accused_delta": int(store.opinion(accused, judge_pid)) - int(before.get(accused, 0)),
		"plaintiff_delta": int(store.opinion(plaintiff, judge_pid)) - int(before.get(plaintiff, 0)) if plaintiff != 0 else 0,
		"witnesses": (rec.get("witnesses", []) as Array).size(), "line": line}
	zzt = LoadTrace.zz(zzt, "valley_court.gd judge:568")
	return last_verdict


## Lets the prisoner out of the stocks before their time (anyone may: a Free deed; not the bench's officer: the
## court's fine). Returns {ok, fined}.
func free_stocks(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:575")
	var t := town(_sid())
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:576")
	var st: Dictionary = t["stocks"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:577")
	if s == null or st.is_empty():
		return {"ok": false}
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:579")
	var deeds: ValleyDeeds = s.deeds
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:580")
	var dp: Variant = host.get(&"deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:581")
	var observers: Array = (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter and is_instance_valid(dp) else []
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:582")
	var lp := ValleyLordPlaces.find_lord(host)
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:583")
	var at: Vector3 = lp.placed["stocks"]["use"] if lp != null and lp.placed.has("stocks") else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:584")
	deeds.record(slot, &"Free", {"victim": int(st.get("accused", 0)), "pos": at, "observers": observers, "subkind": "court_stocks_freed"})
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:585")
	var fined := false
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:586")
	if not bool(may_judge(slot).get("ok", false)) and s.surfaces != null and s.surfaces.has_player(slot):
		var amt := int(cfg().get("fine_cap_cp", 60))
		fined = s.surfaces.submit(slot, &"issue_fine", {"jurisdiction": "court", "amount": amt, "reason": ScreenWords.w("valley.court.freed_a_prisoner_from_the")}) == ""
		s.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:590")
	ValleyLaw.of(s).end_sentence_of(int(st.get("accused", 0)))
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:591")
	refresh_visuals()
	zzt = LoadTrace.zz(zzt, "valley_court.gd free_stocks:592")
	return {"ok": true, "fined": fined, "name": String(st.get("name", ""))}


# ------------------------------------------------------------------ what stands: the bench, the stocks and who is in them

## The court's places for ValleyLordPlaces.show_only: the bench, and the stocks on the green.
func place_wants() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var on := bool(cfg().get("enabled", true))
	zzt = LoadTrace.zz(zzt, "valley_court.gd place_wants:600")
	return {"court_bench": "court_bench" if on else "", "stocks": "stocks" if on else ""}


## The prisoner in the stocks (or nobody, once the sentence ran out). Called from ValleyLordWorks.refresh.
func refresh_visuals() -> void:
	var zzt := Time.get_ticks_usec()
	var t := town(_sid())
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:606")
	var st: Dictionary = t["stocks"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:607")
	var lp := ValleyLordPlaces.find_lord(host)
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:608")
	var spot: Variant = lp.placed["stocks"]["pos"] if lp != null and lp.placed.has("stocks") else null
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:609")
	if st.is_empty() or not (spot is Vector3):
		if _prisoner != null and is_instance_valid(_prisoner):
			_prisoner.queue_free()
		_prisoner = null
		return
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:614")
	if _prisoner != null and is_instance_valid(_prisoner) and int(_prisoner.get_meta(&"accused", 0)) == int(st["accused"]):
		return
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:616")
	if _prisoner != null and is_instance_valid(_prisoner):
		_prisoner.queue_free()
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:618")
	var yaw := float(lp.placed["stocks"]["yaw"])
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:619")
	_prisoner = Node3D.new()
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:620")
	_prisoner.name = "StocksPrisoner"
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:621")
	_prisoner.set_meta(&"accused", int(st["accused"]))
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:622")
	_prisoner.set_meta(&"person_name", String(st.get("name", "")))
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:623")
	add_child(_prisoner)
	# Kneeling behind the board, on its z+ side, facing out over it.
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:625")
	_prisoner.global_position = (spot as Vector3) + Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, 0.38)
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:626")
	_prisoner.rotation.y = yaw + PI
	zzt = LoadTrace.zz(zzt, "valley_court.gd refresh_visuals:627")
	if DisplayServer.get_name() != "headless":
		var ws := _session().world_seed
		var look: NpcLook = NpcAssembler.look_for({person_seed = ws * 389 + int(st["accused"]), lineage_seed = ws * 7 + int(st["accused"]),
			culture = &"hearthfolk", role = &"commoner", wealth = &"poor", age_band = &"adult"},
			{culture = &"hearthfolk", wealth = &"common", variety = 1.0, gore = "off"})
		var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), RigBake.material(), null)
		rig.name = "Rig"
		_prisoner.add_child(rig)
		# On his knees behind the board, neck and wrists through its holes.
		var anim := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle)
		anim.on_floor = true
		var pose: Dictionary = anim.evaluate(0.016)
		ResidentPoses.apply(pose, &"kneel", 0.0, rig.leg_drop_m)
		for sd: String in ["r", "l"]:
			pose[StringName("upper_arm_" + sd)] = Vector3(deg_to_rad(-84.0), 0.0, 0.0)
			pose[StringName("lower_arm_" + sd)] = Vector3(deg_to_rad(-6.0), 0.0, 0.0)
		pose[&"head"] = Vector3(deg_to_rad(18.0), 0.0, 0.0)
		rig.set_pose(pose)


## Who is in the stocks now: {name, accused, until, pos} or {}.
func in_stocks() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = town(_sid())["stocks"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd in_stocks:650")
	if st.is_empty() or _prisoner == null or not is_instance_valid(_prisoner):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_court.gd in_stocks:652")
	var out := st.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_court.gd in_stocks:653")
	out["pos"] = _prisoner.global_position
	zzt = LoadTrace.zz(zzt, "valley_court.gd in_stocks:654")
	return out


# ------------------------------------------------------------------ the cards

func prompt(model: String, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if model == "stocks":
		return word("stocks_prompt")
	zzt = LoadTrace.zz(zzt, "valley_court.gd prompt:662")
	return word("bench_prompt" if bool(may_judge(slot).get("ok", false)) else "bench_prompt_other")


func open_card(ref: String, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_court.gd open_card:667")
	if ref == "stocks":
		return _present(_stocks_spec())
	zzt = LoadTrace.zz(zzt, "valley_court.gd open_card:669")
	_case_open = 0
	zzt = LoadTrace.zz(zzt, "valley_court.gd open_card:670")
	return _present(_bench_spec(slot))


func _roll_facts(t: Dictionary) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var lines: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd _roll_facts:675")
	var roll: Array = t["roll"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd _roll_facts:676")
	for i in range(roll.size() - 1, maxi(-1, roll.size() - 5), -1):
		var r: Dictionary = roll[i]
		lines.append(word("roll_v", {"date": ScreenWords.w("valley.court.day", {"tick": int((int(r["tick"]) / DAY))}), "name": r["name"], "charge": r["charge"], "verdict": r["verdict"]}))
	zzt = LoadTrace.zz(zzt, "valley_court.gd _roll_facts:679")
	if lines.is_empty():
		return []
	zzt = LoadTrace.zz(zzt, "valley_court.gd _roll_facts:681")
	return [{"k": word("roll_k"), "v": "\n".join(lines)}]


func _bench_spec(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var sid := _sid()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:686")
	var t := town(sid)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:687")
	var c := cfg()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:688")
	var right := may_judge(slot)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:689")
	var a := {"town": _session().settlement_name(sid), "realm": String(right.get("realm_name", "")), "open": int(c.get("open_hour", 8)),
		"close": int(c.get("close_hour", 18)), "judged": 0, "week_cap": int(c.get("cases_per_week", 6)), "repute": repute_word(t)}
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:691")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:692")
	var body := ""
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:693")
	if not bool(right.get("ok", false)):
		body = word("bench_body_other", a)
	else:
		var why := closed_why()
		var dk := docket(sid)
		a["waiting"] = dk.size()
		a["judged"] = heard_this_week(sid)
		body = word("bench_body_judge", a)
		if why != "":
			body += "\n" + word("bench_closed", {"why": why})
		elif dk.is_empty():
			body += "\n" + word("no_cases")
		else:
			for cs: Dictionary in dk:
				choices.append({"id": "case_%d" % int(cs["id"]), "text": word("case_choice", cs), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:708")
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _bench_spec:709")
	return {"title": word("bench_title", a), "subtitle": String(a["realm"]), "body": body, "facts": _roll_facts(t), "choices": choices,
		"ref": "court_bench"}


func _case_spec(cs: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var store := _store()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:715")
	var tm := terms(cs)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:716")
	var kin := kin_of(int(cs["accused"]))
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:717")
	var kn: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:718")
	for q: int in kin:
		kn.append(store.display_name(q))
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:720")
	var ev := ""
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:721")
	match String(cs["source"]):
		"deed":
			ev = word("evidence_deed", {"when": ScreenWords.w("valley.court.day_2", {"at": int((int(cs["at"]) / DAY))})})
		"yield":
			ev = word("evidence_yield", {"victim": cs["plaintiff_name"]})
		_:
			ev = word("evidence_watch")
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:728")
	var args := tm.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:729")
	args["plaintiff"] = String(cs["plaintiff_name"])
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:730")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:731")
	for v: String in VERDICTS:
		var on := v != "pardon" or bool(tm["can_pardon"])
		choices.append({"id": "v_" + v, "text": word("v_" + v if on else "v_pardon_poor", args), "hint": word("h_" + v, args), "enabled": on})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:734")
	choices.append({"id": "back", "text": word("back"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:735")
	var facts: Array[Dictionary] = [
		{"k": word("case_k_kin"), "v": ", ".join(kn) if not kn.is_empty() else word("kin_none")},
		{"k": word("case_k_purse"), "v": VoiceWords.money(int(tm["purse"]))},
		{"k": word("case_k_fine"), "v": VoiceWords.money(int(tm["fine"]))},
	]
	zzt = LoadTrace.zz(zzt, "valley_court.gd _case_spec:740")
	return {"title": word("case_title", cs), "subtitle": String(cs["charge"]),
		"body": word("case_body", {"charge": cs["charge"], "plaintiff": cs["plaintiff_name"], "evidence": ev}), "facts": facts,
		"choices": choices, "ref": "court_case"}


func _done_spec(r: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var cs: Dictionary = r["case"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd _done_spec:747")
	var coin := word("done_coin", {"coin": int(r["coin"])}) if int(r["coin"]) > 0 else ""
	zzt = LoadTrace.zz(zzt, "valley_court.gd _done_spec:748")
	var op := ""
	zzt = LoadTrace.zz(zzt, "valley_court.gd _done_spec:749")
	if String(r["kin_names"]) != "" and int(r["kin_delta"]) != 0:
		op = word("done_opinion" if int(r["kin_delta"]) < 0 else "done_opinion_up", {"kin": r["kin_names"]})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _done_spec:751")
	return {"title": word("done_title"), "subtitle": String(cs["name"]),
		"body": word("done_body", {"name": cs["name"], "charge": cs["charge"], "verdict": r["verdict_words"], "coin": coin, "opinion": op}),
		"facts": [], "choices": [{"id": "ok", "text": word("ok"), "hint": "", "enabled": true}], "ref": "court_done"}


func _stocks_spec() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st: Dictionary = town(_sid())["stocks"]
	zzt = LoadTrace.zz(zzt, "valley_court.gd _stocks_spec:758")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_court.gd _stocks_spec:759")
	var body := word("stocks_body_empty")
	zzt = LoadTrace.zz(zzt, "valley_court.gd _stocks_spec:760")
	if not st.is_empty():
		var hours := maxi(1, (int(st["until"]) - _tick() + 59) / 60)
		body = word("stocks_body", {"name": st["name"], "charge": st["charge"], "hours": hours})
		choices.append({"id": "free", "text": word("stocks_free"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _stocks_spec:764")
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_court.gd _stocks_spec:765")
	return {"title": word("stocks_title"), "subtitle": _session().settlement_name(_sid()), "body": body, "facts": [], "choices": choices,
		"ref": "stocks"}


func _present(spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	spec["realm_material"] = "forge_iron"
	zzt = LoadTrace.zz(zzt, "valley_court.gd _present:771")
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "CourtCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(func() -> void:
			if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
				host.call(&"sync_modal_input_state", true))
	zzt = LoadTrace.zz(zzt, "valley_court.gd _present:779")
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, _card_slot)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _present:780")
	last_card = spec.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _present:781")
	_card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _present:782")
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _present:784")
	return {"ok": true, "ref": String(spec.get("ref", ""))}


func _on_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _card_slot
	zzt = LoadTrace.zz(zzt, "valley_court.gd _on_choice:789")
	if id.begins_with("case_"):
		var cs := case_by_id(int(id.substr(5)))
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
	elif id == "back":
		_case_open = 0
		_present(_bench_spec(slot))
		return
	elif id == "free":
		var fr := free_stocks(slot)
		if bool(fr.get("ok", false)):
			_toast(word("stocks_freed", fr))
	zzt = LoadTrace.zz(zzt, "valley_court.gd _on_choice:812")
	close_card()


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h: Variant = host.get(&"hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_court.gd _toast:817")
	if line != "" and h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.dismiss()


func is_card_open() -> bool:
	var zzt := Time.get_ticks_usec()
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
	var zzt := Time.get_ticks_usec()
	if v is float and float(v) == floorf(float(v)):
		return int(v)
	zzt = LoadTrace.zz(zzt, "valley_court.gd _ints:889")
	if v is Dictionary:
		for k: Variant in (v as Dictionary).keys():
			(v as Dictionary)[k] = _ints((v as Dictionary)[k])
	elif v is Array:
		for i in (v as Array).size():
			(v as Array)[i] = _ints((v as Array)[i])
	zzt = LoadTrace.zz(zzt, "valley_court.gd _ints:895")
	return v


static func adapter_of(session: Object) -> SaveAdapter:
	var zzt := Time.get_ticks_usec()
	if session == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_court.gd adapter_of:901")
	if session.has_meta(META_ADAPTER):
		var a_v: Variant = session.get_meta(META_ADAPTER)
		if a_v is SaveAdapter:
			return a_v as SaveAdapter
	zzt = LoadTrace.zz(zzt, "valley_court.gd adapter_of:905")
	var a := SaveAdapter.new()
	zzt = LoadTrace.zz(zzt, "valley_court.gd adapter_of:906")
	a.session = session
	zzt = LoadTrace.zz(zzt, "valley_court.gd adapter_of:907")
	session.set_meta(META_ADAPTER, a)
	zzt = LoadTrace.zz(zzt, "valley_court.gd adapter_of:908")
	return a


## ValleySession._register_session_subsystems.
static func register(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var gs: Variant = session.get(&"game_session")
	zzt = LoadTrace.zz(zzt, "valley_court.gd register:914")
	if gs != null:
		(gs as Object).call(&"register_subsystem", "valley_court", adapter_of(session))


## ValleySession.load_valley, before anything is read.
static func begin_load(session: Object) -> void:
	var zzt := Time.get_ticks_usec()
	var a := adapter_of(session)
	zzt = LoadTrace.zz(zzt, "valley_court.gd begin_load:921")
	if a != null:
		a.begin_staged_load()
