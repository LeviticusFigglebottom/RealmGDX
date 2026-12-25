class_name SiegeTurncoat
extends RefCounted
## A man who storms his own town beside its besiegers (spec ledger S27; docs/cloud/u/SIEGE.md, "The man who storms his own
## town"). ValleySiege's "Join the besiegers' assault" asks this script who he is to the town, says on the card what it will
## cost him, and has it done when he goes at the walls. Nothing here is a system of its own:
##
##   TIE       whose town it is to him (`tie`): the town his life or his journey began in, one where he is sworn to the
##             realm that holds it, or one whose people think well of him (FactionLedger's settlement standing). With no
##             tie he is one of the enemy's men, as before: the fight, its coin and its dead, and no more.
##   STANDING  FactionLedger: `ledger_deed` against the realm that holds the town, and with the town itself. A smaller loss
##             for each further day he goes at the same walls.
##   MEMORY    one Betray deed (subkind own_town) a siege in the people's store: its victim is the captain of the watch, its
##             witnesses the watch at the works. The town's own talk carries it, and DeedJudge turns each mind that hears.
##   LAW       that deed is a crime (DeedJudge.CRIME_SUBKINDS): ValleyLaw puts its price on the one sheet, `fine_cp` above the
##             petty crimes' cap, and the watch takes the warrant. A price paid is paid for that deed; the next storm is another.
##   FALL      once somebody else holds the town than the realm he wronged (`let_go`, every Chronicle tick), the charge is
##             lifted and no guard takes it up again. What the people know, and the standing, stay.
##
## A hood does not hide him: the men at the works meet him nearer than ValleyLaw.IDENTIFY_M, and the existing rule sees
## through it. Numbers: data/combat/walked_siege.json `own_town`; words: game/ui/strings/en_ui.json `siege.own.*`.
## SAVE: ValleySiege.State.slots[slot]["turns"] (TRVL); the rest is saved by the systems above. Per slot; no draws.

const SUBKIND := "own_town"
const TURNS_KEEP := 8

## Tests only (test_siege_own_town, the planted faults): "standing" | "memory" | "law": that part is left undone.
static var planted := ""


static func cfg(key: String, dflt: Variant) -> Variant:
	var zzt := Time.get_ticks_usec()
	return (ValleySiege.doc().get("own_town", {}) as Dictionary).get(key, dflt)


static func text(key: String, params: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return UiPanelModel.shared_strings().tr_key("siege.own." + key, params)


## What the watch asks for it (ValleyLaw, before the slot's own perks).
static func fine_cp() -> int:
	var zzt := Time.get_ticks_usec()
	return clampi(int(cfg("fine_cp", 180)), ValleyLaw.BOUNTY_CAP_CP, ValleyLaw.GRANARY_MAX_CP)


# ------------------------------------------------------------------ whose town it is

## The town the slot's life or journey began in (0: not known, a journey without the wizard).
static func home_of(session: Object) -> int:
	var zzt := Time.get_ticks_usec()
	var j: Variant = session.get(&"journey") if session != null else null
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd home_of:48")
	var bg: Variant = (j as Dictionary).get("background", {}) if j is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd home_of:49")
	return int((bg as Dictionary).get("settlement_id", 0)) if bg is Dictionary else 0


## "home", "sworn", "known" or "" (an outsider) for town `sid`, where the slot stands.
static func tie(session: Object, slot: int, sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	if session == null or sid == 0:
		return ""
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd tie:56")
	if home_of(session) == sid:
		return "home"
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd tie:58")
	var rv := ValleyRankVerbs.of(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd tie:59")
	if rv != null and rv.place_of(slot) == sid and int(rv.rep(slot).get("rank_index", 0)) > 0:
		return "sworn"
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd tie:61")
	var led := _ledger(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd tie:62")
	if led != null and led.has_slot(slot) and led.settlements.has(sid) \
			and int(led.get_settlement_rep(slot, sid).get("standing", 0)) >= int(cfg("known_standing", 50)):
		return "known"
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd tie:65")
	if not _open_turn(session, slot, sid).is_empty():
		return "known"                       # the first storm cost him their good opinion; they know him no less
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd tie:67")
	return ""


static func _ledger(session: Object) -> FactionLedger:
	var zzt := Time.get_ticks_usec()
	var prog: Variant = session.get(&"progression") if session != null else null
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _ledger:72")
	return (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null


static func price(session: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd price:77")
	return law.bounty_for(slot, fine_cp()) if law != null else fine_cp()


## What the card says under "Join the besiegers' assault", before he commits.
static func hint(session: Object, slot: int, sid: int, host_id: int, town: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := tie(session, slot, sid)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd hint:83")
	if t == "":
		return text("hint.stranger", {"town": town})
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd hint:85")
	if int(_open_turn(session, slot, sid).get("host", -1)) == host_id:
		return text("hint.again", {"town": town})
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd hint:87")
	return text("hint.why." + t, {"town": town}) + " " + text("hint.cost", {"price": VoiceWords.money(price(session, slot))})


# ------------------------------------------------------------------ the deed

## He goes at the walls of `sid` beside the host `host_id`; `pos` is where the lines meet. {} for a man with no tie, else
## {tie, ev, again, standing}: the deed's event, whether it is another day of the same siege, the standing it cost him.
static func storm(session: Object, slot: int, sid: int, realm: int, host_id: int, pos: Vector3, town: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := tie(session, slot, sid)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:96")
	if t == "":
		return {}
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:98")
	var open := _open_turn(session, slot, sid)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:99")
	var again := int(open.get("host", -1)) == host_id
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:100")
	var out := {"tie": t, "again": again, "ev": int(open.get("ev", 0)) if again else 0, "standing": 0}
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:101")
	if planted != "standing":
		out["standing"] = _lose_standing(session, slot, sid, float(cfg("again_magnitude" if again else "magnitude", 0.4 if again else 1.0)))
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:103")
	if not again and planted != "memory":
		out["ev"] = _deed(session, slot, pos)
		if int(out.ev) != 0:
			var ss := ValleySiege.state_of(session).slot_state(slot)
			var turns: Array = ss.get("turns", [])
			turns.append({"ev": int(out.ev), "sid": sid, "realm": realm, "host": host_id})
			ss["turns"] = turns.slice(maxi(0, turns.size() - TURNS_KEEP))
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:110")
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:111")
	if law != null and not again:
		law._journal(slot, text("journal", {"town": town}), text("told", {"town": town}))
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd storm:113")
	return out


static func _lose_standing(session: Object, slot: int, sid: int, magnitude: float) -> int:
	var zzt := Time.get_ticks_usec()
	var led := _ledger(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _lose_standing:118")
	if led == null or not led.settlements.has(sid):
		return 0
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _lose_standing:120")
	var fid := String((led.settlements[sid] as Dictionary).get("controlling_faction", ""))
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _lose_standing:121")
	var r: Dictionary = (session.get(&"progression") as ProgressionWorld).dispatch_deed(slot, fid, String(cfg("ledger_deed", "betray_ally")), sid,
		magnitude, {"note": SUBKIND})
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _lose_standing:123")
	return int((r.get("faction", r) as Dictionary).get("standing_delta", 0)) if bool(r.get("ok", false)) else 0


## The deed in the people's store and on the watch's sheet; its event (0 without a store).
static func _deed(session: Object, slot: int, pos: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	var dl := session.get(&"deeds") as ValleyDeeds
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:129")
	if dl == null:
		return 0
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:131")
	var store: Object = dl.ensure()
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:132")
	var men := _watch(store, pos)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:133")
	if men.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:135")
	var captain := int(store.call(&"person_by_key", StringName(ValleyDeeds.WATCH_CAPTAIN_KEY)))
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:136")
	if not men.any(func(o: Dictionary) -> bool: return int(o.id) == captain):
		captain = int((men[0] as Dictionary).id)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:138")
	var rec := dl.record(slot, &"Betray", {"victim": captain, "pos": pos, "observers": men, "magnitude": 1.0, "subkind": SUBKIND, "place_key": "east_road"})
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:139")
	var ev := int(rec.get("event", 0))
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:140")
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:141")
	if law != null and ev != 0:
		law.post_bounty(slot, ev)                 # the captain names him, were no other man of the watch alive
		if planted == "law":
			law.forgive(slot, ev)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _deed:145")
	return ev


## The watch at the works as CrimeWitness rows: in a siege every living man of it stands there, face to face with who comes on.
static func _watch(store: Object, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _watch:151")
	var persons: Dictionary = store.get(&"persons")
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _watch:152")
	var extra: Dictionary = store.get(&"extra")
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _watch:153")
	var ids: Array = persons.keys()
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _watch:154")
	ids.sort()
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _watch:155")
	for id: int in ids:
		if StringName((extra.get(id, {}) as Dictionary).get("job", &"")) != &"guard":
			continue
		if (int(persons[id].flags) & PeopleEnums.P_ALIVE) == 0 or (int(persons[id].flags) & PeopleEnums.P_CAPTIVE) != 0:
			continue
		var side := Vector3.RIGHT.rotated(Vector3.UP, float(out.size()) * 0.8)
		out.append({"id": id, "key": String(extra[id].get("key", "")), "pos": pos + side * 1.5, "facing": -side, "awake": true})
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _watch:162")
	return out


# ------------------------------------------------------------------ while it stands, and when the town falls

## The slot's storm of `sid` the watch still wants him for, {} when there is none.
static func _open_turn(session: Object, slot: int, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var law := ValleyLaw.of(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _open_turn:170")
	var st := ValleySiege.state_of(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _open_turn:171")
	if law == null or st == null or not st.slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _open_turn:173")
	for r: Dictionary in (st.slots[slot] as Dictionary).get("turns", []):
		if int(r.sid) == sid and law.open_charges(slot).any(func(c: Dictionary) -> bool: return int(c.ev) == int(r.ev)):
			return r
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd _open_turn:176")
	return {}


## Every storm whose town another realm holds now: that realm does not hunt who opened its way in. The lines to say, by slot.
static func let_go(session: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd let_go:182")
	var st := ValleySiege.state_of(session)
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd let_go:183")
	if st == null:
		return out
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd let_go:185")
	for slot_v: Variant in st.slots.keys():
		var slot := int(slot_v)
		var turns: Array = (st.slots[slot] as Dictionary).get("turns", [])
		if turns.is_empty():
			continue
		var kept: Array = []
		for r: Dictionary in turns:
			var row := ValleySiege.town_row(session, int(r.sid))
			if row.is_empty() or int(row.get("owner", 0)) == int(r.realm):
				kept.append(r)
				continue
			var law := ValleyLaw.of(session)
			var was: Dictionary = _open_turn(session, slot, int(r.sid))
			if law != null:
				law.forgive(slot, int(r.ev))
			if not was.is_empty():
				out[slot] = text("let_go", {"town": String(session.call(&"settlement_name", int(r.sid)))})
		if kept.size() != turns.size():
			(st.slots[slot] as Dictionary)["turns"] = kept
	zzt = LoadTrace.zz(zzt, "siege_turncoat.gd let_go:204")
	return out
