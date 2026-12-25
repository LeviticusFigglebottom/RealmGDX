class_name ValleyMatters
extends RefCounted
## Cloud MQ, "the world draws him in" (docs/cloud/mq/DRAWN_IN.md): the ValleyLife provider "matters", the half of
## TownMatters a player sees. No marker, no list, no quest page:
##   the quarrel   once a day the matter's two people walk to the market square when he is about, and have it out in his hearing
##                 (AmbientBarkGate, line and answer); the interact key beside them lets him put in a word: a card with both
##                 sides, a word for either, a work for either
##   the paper     work that is a paper for names: the town's people are asked for theirs in their own talk
##   the hearing   the evening before the realm's council votes on it, both stand at the hall's door and he may speak there; a
##                 councillor casts his vote
##   the runner    whoever put himself in is found by somebody of the town with the day of the sitting and with the outcome
##   great events  a host, a peace, a feast to come: two people with opposite stakes have it out once (TownMatters.ev); he may
##                 take a side, and do what his rank lets him (acts: the decree desk, the plot desk, the watch's shift)
##   a week later  both sides have a word about it (in their talk; a keeper at a stall by the interact key)
## The two and the runner are Belorgard's drawn residents, held off their schedule while they are at it (external_hold
## {"matters": true}) and let go after. Everything lasting is in TownMatters. For lv.local_slot; MULTIPLAYER_READY by slot.

const NAME := "matters"
const PREFIX := "matters:"
const HOLD := {"matters": true}
const POLL_S := 1.0
const CALL_M := 42.0             # he is this near the square: they go there
const NEAR_M := 9.0              # the square's own places when he is this near them
const ASIDE_M := 6.5             # else they stop this far from him
const TOWN_M := 45.0             # ... while he is in the town
const LEAVE_M := 65.0            # farther than this: they give it up for now
const FETCH_M := 260.0           # nobody is called from farther off
const UNSEEN_M := 75.0           # farther from him than this nobody sees them walk: whoever comes from beyond is on his way already
const HEAR_M := 10.0             # they begin when he is this near
const WAIT_S := 80.0             # ... or let it be after this
const LINE_S := 4.7              # a caption's life and a breath
const LINGER_S := 28.0           # they stand a while after the last word: time to step up
const REACH_M := 3.4
const COOL_S := 150.0            # after a try that nobody heard
const STRIDE := 1.9
const RUN := 3.2
const FAR_M := 45.0              # out of his sight they step out
const RUN_STOP_M := 1.8
const RUN_LEASH_M := 110.0
const RUN_WAIT_S := 45.0
const STALE_MIN := 200           # game minutes: he waited or slept meanwhile, and nobody stands about for that
const AFTER_M := 2.6
const FACTIONS := "factions"
const VILLAINS := "villains"
static var _K_LOST: int = preload("res://people/people_enums.gd").EVENT_KINDS.find(&"CaravanLost")


## One held resident on his way to `goal`.
class Walker extends RefCounted:
	var key := ""
	var eid := 0
	var path := PackedVector2Array()
	var i := 0
	var goal := Vector2.INF
	var there := false
	var repath := 0.0


var _poll_t := 0.0
var _cool := 0.0
var _lv_ref: WeakRef = null
var _pair: Array[Walker] = []            # [a, b] (and c) while they are at it
var _of_ev := false                      # what they are at is the great event, not the quarrel
var _over := ""                          # which matter or event it is (its id)
var _spot: Array[Vector2] = []           # where each of them stands
var _phase := ""                         # "" | gather | wait | talk | linger
var _hearing := false
var _since := 0                          # the Chronicle minute they set out
var _run_since := 0
var _run_words := "runner_bark"
var _last_runner := ""                   # not the same one twice running
var _why := ""                           # why the last try came to nothing (tests)
var _moved := 0                          # how often they went after him, this time
var _t := 0.0
var _line := 0
var _lines: Array = []
var _run: Walker = null
var _run_t := 0.0
var _run_cool := 0.0
var _run_tries := 0
var _run_called := false
var _card: InteractionCardPresenter = null
var _ctx: Dictionary = {}                # the open card: {kind: "matter"|"hearing"|"news"|"after", ...}
var _said := ""                          # what the last choice brought, at the top of the card
var last: Dictionary = {}                # the last choice's result (tests)
var log: Array[Dictionary] = []          # {day, what, ...}: what happened in his hearing (tests, the thirty days)


# ------------------------------------------------------------------ the day

static func _session(lv: Node) -> ValleySession:
	var zzt := Time.get_ticks_usec()
	return lv.get(&"session") as ValleySession if lv != null else null


static func _tm(lv: Node) -> TownMatters:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tm:97")
	return TownMatters.of(s) if s != null else null


static func _res(lv: Node) -> ValleyResidents:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director") if lv != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _res:102")
	return (ai as Object).get(&"residents") as ValleyResidents if ai is Object and is_instance_valid(ai) else null


static func _slot(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	return int(lv.get(&"local_slot"))


## TownMatters' input: today's true things. {} without a Chronicle.
static func snapshot(session: ValleySession) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch: Object = session.chronicle if session != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:112")
	if ch == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:114")
	var sid := session.active_settlement_id
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:115")
	var bands := {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:116")
	for g: Dictionary in (ch.call(&"get_settlement_prices", sid) as Dictionary).get("goods", []):
		bands[String(g.get("theme_id", ""))] = String(g.get("band", ""))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:118")
	var sits: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:119")
	for q: Dictionary in ch.call(&"get_active_situations", sid):
		sits.append(str(q.get("kind_token", q.get("kind", ""))))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:121")
	var war := false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:122")
	var owner := 0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:123")
	for st: Dictionary in ch.call(&"get_settlements"):
		if int(st["id"]) == sid:
			owner = int(st.get("owner", 0))
			if bool(st.get("famine", false)):
				sits.append("famine")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:128")
	for r: Dictionary in ch.call(&"get_realms"):
		war = war or (int(r["id"]) == owner and owner != 0 and not (r.get("enemies", []) as Array).is_empty())
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:130")
	var motions := {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:131")
	var closed := {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:132")
	var can: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:133")
	var c := ValleyCouncil.of(session)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:134")
	var fid := c.town_faction() if c != null else ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:135")
	if fid != "":
		for m: Dictionary in c.open_motions(fid):
			motions[String(m["motion_kind"])] = String(m["motion_id"])
		for o: Dictionary in c.outcomes:
			if String(o.get("kind", "")) == "sitting":
				closed[String(o["motion_id"])] = bool(o.get("passed", false))
		if c.sits_in_days() >= 3:                    # time for him to hear of it, and for a paper to go round
			for k: String in ValleyCouncil.wired_motions():
				if c.ledger().table_why(fid, k) == "":
					can.append(k)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd snapshot:145")
	return {"seed": session.world_seed, "day": int(ch.call(&"get_tick")) / StoryEngine.TICKS_PER_DAY, "bands": bands, "situations": sits, "war": war,
		"motions": motions, "closed": closed, "can_table": can, "council": fid != "", "usurper": claimant(session), "absent": absent_of(session)}


## The residents who are not in the town: marched with the levy, or fallen (RealmWatch).
static func absent_of(session: ValleySession) -> Array:
	var zzt := Time.get_ticks_usec()
	var rw := session.get(&"realm_watch") as RealmWatch
	zzt = LoadTrace.zz(zzt, "valley_matters.gd absent_of:152")
	return rw.absent_keys.keys() if rw != null else []


## Whoever the wanted board names as after the realm's chair: {vid, person, who, first, realm, ruler}, {} when nobody. Only what
## the board says; a plot that is hidden is not looked at here.
static func claimant(session: ValleySession) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var roll := VillainRoll.of(session)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claimant:159")
	var vid := roll.live_of("usurper") if roll != null else ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claimant:160")
	if vid == "" or not roll.is_active(vid) or AwayTown.is_away(session):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claimant:162")
	var v: Dictionary = roll.villains[vid]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claimant:163")
	var realm := ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claimant:164")
	var ruler := String(v.get("rival_name", ""))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claimant:165")
	for r: Dictionary in session.chronicle.call(&"get_realms"):
		if int(r["id"]) == int(v["realm"]):
			realm = String(r.get("name", ""))
			ruler = String(r.get("leader_name", ruler))
			if int(r.get("leader", 0)) == int(v["person"]):      # the chair is theirs already
				return {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claimant:171")
	return {"vid": vid, "person": int(v["person"]), "who": String(v["name"]), "first": first_name(String(v["name"])), "realm": realm, "ruler": ruler}


## "Ser Aldric of X" -> "Aldric": the first word that is no title.
static func first_name(full: String) -> String:
	var zzt := Time.get_ticks_usec()
	for w: String in full.split(" ", false):
		if not (w in ((TownMatters.data()["rules"] as Dictionary).get("titles", []) as Array)):
			return w
	zzt = LoadTrace.zz(zzt, "valley_matters.gd first_name:179")
	return full


## The great events that are true now, newest first: what the herald cried in the last days (RealmWatch), a feast a day or two
## off (the town's own calendar), a caravan of the town's lost (the Chronicle's events, `t.lost`).
static func events(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd events:186")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd events:187")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd events:188")
	var rw: RealmWatch = s.get(&"realm_watch") as RealmWatch
	zzt = LoadTrace.zz(zzt, "valley_matters.gd events:189")
	var days := TownMatters.rule("event_days")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd events:190")
	for id: Variant in (TownMatters.data()["matters"] as Dictionary).keys():
		if not TownMatters.is_event(String(id)) or not TownMatters.all_here(String(id), absent_of(s)):
			continue
		var g: Dictionary = TownMatters.matter(String(id))["ground"]
		if g.has("cried") and rw != null:
			for i in range(rw.log.size() - 1, -1, -1):
				var h: Dictionary = rw.log[i]
				if String(h["kind"]) in (g["cried"] as Array) and t.day - int(h["tick"]) / StoryEngine.TICKS_PER_DAY <= days:
					out.append({"id": String(id), "ref": String(h["id"]), "tick": int(h["tick"]), "args": {"text": String(h["text"]).trim_prefix(TownMatters.word("crier_call"))}})
		if g.has("caravan"):
			for l: Dictionary in t.lost:
				if t.day - int(l["day"]) <= days:
					out.append({"id": String(id), "ref": String(l["ref"]), "tick": int(l["day"]) * StoryEngine.TICKS_PER_DAY, "args": {}})
		if g.has("feast"):
			var tl := ValleyLife.of(lv).provider("townlife") as TownLife if ValleyLife.of(lv) != null else null
			var town: Dictionary = tl.town_of(lv, TownLife.VALLEY_SID).duplicate() if tl != null else {}
			if town.is_empty():
				continue
			if String(town.get("culture", "")) == "":
				town["culture"] = String(s.settlement_culture())
			for ahead: int in [1, 2]:
				var f := TownRhythm.day_of(s.world_seed, town, t.day + ahead, 12.0)
				if String(f["feast"]) != "":
					out.append({"id": String(id), "ref": "feast|%d" % (t.day + ahead), "tick": t.day * StoryEngine.TICKS_PER_DAY, "args": {"feast": _cap(String(f["feast_name"])),
						"when": TownMatters.word("feast_tomorrow" if ahead == 1 else "feast_after")}})
					break
	zzt = LoadTrace.zz(zzt, "valley_matters.gd events:216")
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["tick"]) > int(y["tick"]) or (int(x["tick"]) == int(y["tick"]) and String(x["id"]) < String(y["id"])))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd events:217")
	return out


## The town's caravans lost since the last look (the Chronicle's events, read once a day).
static func _note_lost(s: ValleySession, t: TownMatters) -> void:
	var zzt := Time.get_ticks_usec()
	var ch: Object = s.chronicle
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _note_lost:223")
	var n := int(ch.call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _note_lost:224")
	if t.ev_index >= 0 and t.ev_index <= n:
		for e: Dictionary in ch.call(&"events_since", t.ev_index, 0.0, false):
			if int(e["kind"]) == _K_LOST and int(e.get("place", 0)) == s.active_settlement_id and not bool(e.get("secret", false)):
				t.lost.append({"ref": "caravan|%d" % int(e["id"]), "day": int(e["tick"]) / StoryEngine.TICKS_PER_DAY})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _note_lost:228")
	t.ev_index = n
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _note_lost:229")
	t.lost = t.lost.filter(func(l: Dictionary) -> bool: return t.day - int(l["day"]) <= TownMatters.rule("event_days"))


## Brings the matter up to the day. Returns what happened (TownMatters.advance).
func sync(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:235")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:236")
	if t == null or s.chronicle == null:
		return []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:238")
	var c := ValleyCouncil.of(s)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:239")
	var today := int(s.chronicle.call(&"get_tick")) / StoryEngine.TICKS_PER_DAY
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:240")
	var voted := false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:241")
	if not t.cur.is_empty() and String(t.cur["motion"]) != "" and c != null:
		voted = String(c.ledger().get_motion(c.town_faction(), String(t.cur["motion"])).get("status", "")) != "open"
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:243")
	_seat(s, t, c)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:244")
	_wants(s, t)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:245")
	_journal(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:246")
	if today <= t.day and not voted:
		if t.ev.is_empty() and t.talk_day != t.day and _cried_n != _cried_count(s):    # the herald cries later in the day than the day turns
			_cried_n = _cried_count(s)
			_offer(lv, t)
		return []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:251")
	var out := t.advance(snapshot(s))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:252")
	t.call_after()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:253")
	_note_lost(s, t)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:254")
	for e: Dictionary in out:
		if e.has("began"):
			_began(s, t, c)
		else:
			_ended(lv, t, e["ended"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:259")
	_offer(lv, t)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:260")
	_seat(s, t, c)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:261")
	if not t.cur.is_empty() and _eve(t, c) and int(t.cur.get("called", -1)) != today:
		t.cur["called"] = today
		for k in SaveGame.SHARED_SECTION:
			if t.involved(k) or (k == _slot(lv) and (int(t.cur["heard"]) > 0 or bool(t.cur.get("told", false)))):
				t.add_news(k, "sits", String(t.cur["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd sync:266")
	return out


var _cried_n := -1


static func _cried_count(s: ValleySession) -> int:
	var zzt := Time.get_ticks_usec()
	var rw := s.get(&"realm_watch") as RealmWatch
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _cried_count:274")
	return int((rw.log.back() as Dictionary)["tick"]) + rw.log.size() if rw != null and not rw.log.is_empty() else 0


func _offer(lv: Node, t: TownMatters) -> void:
	var zzt := Time.get_ticks_usec()
	var id := t.offer(events(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _offer:279")
	if id != "":
		log.append({"day": t.day, "what": "event", "id": id})


## Tomorrow the matter that is on is settled, and tonight people may be heard: the council sits, or the day named has come.
static func _eve(t: TownMatters, c: ValleyCouncil) -> bool:
	var zzt := Time.get_ticks_usec()
	if t.cur.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _eve:287")
	if String(t.cur["motion"]) != "":
		return c != null and c.sits_in_days() == 1
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _eve:289")
	return TownMatters.matter(String(t.cur["id"])).has("hearing") and int(t.cur["decide"]) - t.day == 1


## Whoever has the guild seat sits on the council of the realm that holds this town, and nobody else does.
static func _seat(s: ValleySession, t: TownMatters, c: ValleyCouncil) -> void:
	var zzt := Time.get_ticks_usec()
	var fl := c.ledger() if c != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _seat:295")
	if fl == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _seat:297")
	var fid := c.town_faction()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _seat:298")
	var row: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _seat:299")
	var key := t.seat
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _seat:300")
	if key != "":
		var m := TownMatters.matter(TownMatters.SEAT_ID)
		var side := TownMatters.side_of(TownMatters.SEAT_ID, key)
		if side != "":
			row = (m[side] as Dictionary)["seat"]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _seat:305")
	for f: Variant in fl.factions.keys():
		var has := int(((fl.factions[f] as Dictionary).get("delegate", {}) as Dictionary).get("id", 0))
		var want := int(row.get("id", 0)) if String(f) == fid else 0
		if has != want:
			fl.seat_delegate(String(f), row if want != 0 else {})


## What the seat's three say they want (the talk's own "about yourself"), by how it stands; the rest have theirs from
## TownMatters.ambition. And who is at odds with whom today, for whoever is asked about them.
static func _wants(s: ValleySession, t: TownMatters) -> void:
	var zzt := Time.get_ticks_usec()
	if s.deeds != null and s.deeds.store != null:
		var at_odds := {}
		if not t.cur.is_empty():
			var id := String(t.cur["id"])
			for x: String in TownMatters.sides(id):
				var foe: Dictionary = TownMatters.matter(id)["b" if x == "a" else "a"]
				at_odds[String((TownMatters.matter(id)[x] as Dictionary)["key"])] = {"other": String(foe["name"]), "title": String(TownMatters.matter(id)["title"])}
		s.deeds.store.set_meta(&"at_odds", at_odds)            # what is said of either when somebody is asked about them (PeopleTies)
		s.deeds.store.set_meta(&"town_seat", t.seat)          # who has it says so of himself (DialogueContext)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:324")
	var svc: Object = s.deeds.dialogue if s.deeds != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:325")
	if svc == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:327")
	var ov: Dictionary = svc.get(&"overrides")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:328")
	var held := t.seat
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:329")
	var on := String(t.cur.get("id", "")) == TownMatters.SEAT_ID
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:330")
	var state := "%s:%d" % [held, int(t.cur["decide"]) - t.day if on else -1]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:331")
	if String(ov.get("ambitions_for", "?")) == state:
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:333")
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:334")
	var ws: Dictionary = TownMatters.data().get("seat_lines", {})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:335")
	for k: Variant in ws.keys():
		if not (ws[k] is Dictionary):
			continue
		var w: Dictionary = ws[k]
		var side := TownMatters.side_of(TownMatters.SEAT_ID, held)
		out[String(k)] = {"line": String(w["want" if held == "" else ("holds" if held == String(k) else "other")]).format(
			{"who": String((TownMatters.matter(TownMatters.SEAT_ID)[side] as Dictionary)["name"]) if side != "" else ""})}
		if on:                                         # all three know the day
			out[String(k)]["line"] += " " + day_text(t)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:344")
	ov["ambitions"] = out
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _wants:345")
	ov["ambitions_for"] = state


## A matter of the council's: somebody puts it before them, unless it lies there already, and it ends with the vote.
func _began(s: ValleySession, t: TownMatters, c: ValleyCouncil) -> void:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = TownMatters.matter(String(t.cur["id"])).get("ground", {})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _began:351")
	log.append({"day": t.day, "what": "began", "id": String(t.cur["id"])})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _began:352")
	for k in SaveGame.SHARED_SECTION:                 # a man of the realm's is asked to hear them out, by one of the two
		if c != null and c.ledger() != null and c.ledger().has_slot(k) and int(c.ledger().get_faction_rep(k, c.town_faction()).get("rank_index", 0)) >= TownMatters.rule("ask_rank"):
			t.add_news(k, "asks", String(t.cur["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _began:355")
	if not g.has("council") or c == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _began:357")
	var fid := c.town_faction()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _began:358")
	for m: Dictionary in c.open_motions(fid):
		if String(m["motion_kind"]) == String(g["council"]):
			t.cur["motion"] = String(m["motion_id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _began:361")
	if String(t.cur["motion"]) == "":
		t.cur["motion"] = String(c.ledger().table_motion(fid, String(g["council"])).get("motion_id", ""))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _began:363")
	t.cur["decide"] = t.day + c.sits_in_days()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _began:364")
	if String(t.cur["motion"]) == "":
		t.cur = {}


func _ended(lv: Node, t: TownMatters, row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	log.append({"day": t.day, "what": "ended", "id": String(row["id"]), "won": String(row["won"])})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:370")
	_let_go(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:371")
	var his := {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:372")
	for k: Variant in (row["said"] as Dictionary).keys() + (row["worked"] as Dictionary).keys() + (row.get("acted", {}) as Dictionary).keys():
		his[int(String(k))] = true
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:374")
	var settled := _settle_wishes(lv, row)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:375")
	for k: int in his:
		t.add_news(k, "ends", String(row["id"]), String(row["won"]))
		if not settled:
			_remember(lv, row, k)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:379")
	for k in SaveGame.SHARED_SECTION:
		_journal_end(lv, t, row, k)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:381")
	_end_claimant(lv, row)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:382")
	_seat(_session(lv), t, ValleyCouncil.of(_session(lv)))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:383")
	if not his.has(_slot(lv)) and int(row.get("heard", 0)) > 0:
		ValleyFirstHour.tell(lv, String(row["text"]), "story")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:385")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ended:386")
	s.call(&"_sync_market_prices_from_chronicle", s.active_settlement_id)   # what the ending left in the prices holds from now


## What he has taken on for somebody is in his journal (the J screen, Active): a paper that goes round for names, and a hand
## lent to one whose own wish others stand in the way of ("wish": spec G047). What is left to do and the day it is settled;
## closed when it is settled, his way or not. An errand like any other there: nothing on the map.
static func _journal(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:394")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:395")
	var ql: Object = s.quest_log if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:396")
	if ql == null or t == null or t.cur.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:398")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:399")
	var id := String(t.cur["id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:400")
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:401")
	var side := t.task_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:402")
	if side == "" and bool(m.get("wish", false)):
		side = TownMatters.stood(t.cur, slot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:404")
	if side == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:406")
	var who := String((m[side] as Dictionary)["name"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:407")
	var args := {"who": who, "title": String(m["title"])}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:408")
	var qid := journal_id(id, int(t.cur["began"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:409")
	var worked := (t.cur["worked"] as Dictionary).has(str(slot))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:410")
	var todo := TownMatters.word("journal_word", args)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:411")
	if worked:
		todo = TownMatters.word("journal_wait", args)
		if _eve(t, ValleyCouncil.of(s)):
			todo += " " + TownMatters.word("journal_hall")
	elif t.task_of(slot) != "":
		todo = TownMatters.word("journal_names", args.merged({"n": t.names_on(slot).size(), "need": int(((m["work"] as Dictionary)[side] as Dictionary).get("need", 3))}))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:417")
	todo += " " + (day_text(t) if m.has("voters") else when_text(t))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:418")
	var left := maxi(0, int(t.cur["decide"]) - t.day)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:419")
	var goal := String((m[side] as Dictionary).get("goal", String((m[side] as Dictionary)["want"])))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:420")
	var have: Dictionary = (ql.call(&"ensure_slot", slot) as Dictionary)["accepted"]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:421")
	if not have.has(qid):
		ql.call(&"accept_quest", slot, {"quest_id": qid, "state": "active", "state_token": "open", "quest_kind": "matter", "situation_kind": "ambition_blocked" if bool(m.get("wish", false)) else "",
			"settlement_id": s.active_settlement_id, "giver_name": who, "player_linked": true, "surfaces": {"title": _cap(TownMatters.word("journal_title", args)), "objective": todo, "journal_full": goal},
			"clock": {"days_remaining": left}}, _now(lv))
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:426")
	var q: Dictionary = have[qid]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal:427")
	if String(q["status"]) == "active":
		q["objective"] = todo
		q["days_remaining"] = left


static func journal_id(id: String, began: int) -> String:
	var zzt := Time.get_ticks_usec()
	return "matter:%s:%d" % [id, began]


static func _journal_end(lv: Node, t: TownMatters, row: Dictionary, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ql: Object = _session(lv).quest_log
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal_end:438")
	if ql == null or not bool(ql.call(&"has_slot", slot)):
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal_end:440")
	var qid := journal_id(String(row["id"]), int(row.get("began", -1)))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _journal_end:441")
	if String(row["won"]) == TownMatters.stood(row, slot):
		ql.call(&"complete_quest", slot, qid, _now(lv), String(row["text"]))
	else:
		ql.call(&"fail_quest", slot, qid, _now(lv), String(row["text"]))


## The people lane's PeopleAmbitions, when this build has it (looked up by name, no hard reference); a test's stand-in first.
static var people_ambitions: Object = null


static func _ambitions() -> Object:
	var zzt := Time.get_ticks_usec()
	if people_ambitions != null:
		return people_ambitions
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ambitions:454")
	for c: Dictionary in ProjectSettings.get_global_class_list():
		if String(c["class"]) == "PeopleAmbitions":
			return load(String(c["path"])) as Object
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _ambitions:457")
	return null


## A matter that was somebody's own wish ("settles": the ambition's template) is told to PeopleAmbitions, once a claimant, won
## or not, with the player's deed that brought it about (0 when none did). It writes the event, the mood and the opinions, so
## where it is here nothing is written besides: true. False without it.
static func _settle_wishes(lv: Node, row: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var id := String(row["id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:465")
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:466")
	var pa := _ambitions() if m.has("settles") else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:467")
	var d := _session(lv).deeds
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:468")
	if pa == null or d == null or not pa.has_method(&"settle"):
		return false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:470")
	d.ensure()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:471")
	var won := String(row["won"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:472")
	var deed := 0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:473")
	for k: Variant in (row.get("deeds", {}) as Dictionary).keys():
		if String((row["worked"] as Dictionary).get(k, "")) == won:
			deed = int((row["deeds"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:476")
	for s: String in TownMatters.sides(id):
		var who := int(d.store.person_by_key(StringName(String((m[s] as Dictionary)["key"]))))
		if who != 0:
			pa.call(&"settle", d.store, who, StringName(String(m["settles"])), s == won, deed)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _settle_wishes:480")
	return true


## The people of a matter think of him by where he stood (their opinion in the town's own store): well when he stood by them,
## won or lost; ill of him when he stood by the one they lost to.
func _remember(lv: Node, row: Dictionary, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var his := TownMatters.stood(row, slot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _remember:487")
	var by: Dictionary = (TownMatters.data()["rules"] as Dictionary)["regard"]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _remember:488")
	for s: String in TownMatters.sides(String(row["id"])):
		var key := String((TownMatters.matter(String(row["id"]))[s] as Dictionary)["key"])
		if s == his:
			regard(lv, slot, key, int(by["stood_won" if String(row["won"]) == s else "stood_lost"]))
		elif his == String(row["won"]):
			regard(lv, slot, key, int(by["against"]))


static func regard(lv: Node, slot: int, key: String, permille: int) -> void:
	var zzt := Time.get_ticks_usec()
	var d := _session(lv).deeds
	zzt = LoadTrace.zz(zzt, "valley_matters.gd regard:498")
	if d == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd regard:500")
	d.ensure()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd regard:501")
	var npc := int(d.store.person_by_key(StringName(key)))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd regard:502")
	if npc != 0:
		d.store.nudge_rel(npc, d.join_slot(slot), permille, 4)


## What the town's open or shut doors do to the claimant (VillainRoll's own numbers).
static func _end_claimant(lv: Node, row: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = ((TownMatters.matter(String(row["id"]))["ends"] as Dictionary)[String(row["won"])] as Dictionary).get("claimant", {})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _end_claimant:509")
	var roll := VillainRoll.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _end_claimant:510")
	var vid := String((row.get("args", {}) as Dictionary).get("vid", ""))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _end_claimant:511")
	if e.is_empty() or roll == null or not roll.is_active(vid):
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _end_claimant:513")
	var v: Dictionary = roll.villains[vid]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _end_claimant:514")
	v["followers"] = minf(float(v["cap"]), float(v["followers"]) + float(e.get("followers", 0)))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _end_claimant:515")
	v["heat"] = float(v["heat"]) + float(e.get("heat", 0.0))


# ------------------------------------------------------------------ the frame

func on_valley_tick(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd on_valley_tick:522")
	_follow(lv.get(&"living_clock"))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd on_valley_tick:523")
	dt = minf(dt, 0.25)                      # the frame after a night or a load is no time in which anyone walked or waited
	zzt = LoadTrace.zz(zzt, "valley_matters.gd on_valley_tick:524")
	_poll_t -= dt
	zzt = LoadTrace.zz(zzt, "valley_matters.gd on_valley_tick:525")
	_cool = maxf(0.0, _cool - dt)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd on_valley_tick:526")
	_run_cool = maxf(0.0, _run_cool - dt)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd on_valley_tick:527")
	if _poll_t <= 0.0:
		_poll_t = POLL_S
		sync(lv)
		if _phase == "" and _cool <= 0.0:
			_call_pair(lv)
		if _run == null and _run_cool <= 0.0:
			_send_runner(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd on_valley_tick:534")
	_tick_pair(lv, dt)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd on_valley_tick:535")
	_tick_runner(lv, dt)


## The day's own turn brings the matter up to the day. Left to the poll below, a night or two passed between two polls was a day no
## matter began on, and which days those were hung on the machine's speed: one seed, and the council had passed a motion in one run
## and not in the next.
func _follow(clock: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	if clock is Object and is_instance_valid(clock) and (clock as Object).has_signal(&"day_rolled") and not (clock as Object).is_connected(&"day_rolled", _on_day_rolled):
		(clock as Object).connect(&"day_rolled", _on_day_rolled)


func _on_day_rolled(_day_start: int, _days: int) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _on_day_rolled:548")
	if lv != null:
		sync(lv)


static func _now(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _now:554")
	return int(s.chronicle.call(&"get_tick")) if s != null and s.chronicle != null else 0


static func _hour(lv: Node) -> float:
	var zzt := Time.get_ticks_usec()
	var ai: Variant = lv.get(&"ai_director")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _hour:559")
	return (ai as AiDirector).clock.hour_f() if ai is AiDirector and (ai as AiDirector).clock != null else 0.0


static func _player(lv: Node) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var p := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _player:564")
	return Vector2(p.global_position.x, p.global_position.z) if p != null and is_instance_valid(p) else Vector2.INF


## Is he somewhere a townsman could speak to him now: on his feet in the open, not fighting?
static func _free(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if _player(lv) == Vector2.INF or bool(lv.get(&"_in_dungeon")):
		return false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _free:571")
	var ce: Variant = lv.get(&"combat_encounters")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _free:572")
	return not (ce is Object and is_instance_valid(ce) and bool((ce as Object).call(&"is_player_in_combat", _slot(lv))))


## Tonight the council sits (or the matter is settled tomorrow): they stand at the hall's door.
func hearing_now(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd hearing_now:578")
	var c := ValleyCouncil.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd hearing_now:579")
	return t != null and _eve(t, c) \
		and _hour(lv) >= float(TownMatters.rule("hearing_from")) and _hour(lv) < float(TownMatters.rule("hearing_to"))


## The two places they stand: the hall's door for the hearing, else the pair of places on the square when he is beside it, else a
## few steps from where he is: a quarrel is heard in passing, not looked for.
func _places(lv: Node, res: ValleyResidents, hearing: bool, n: int) -> Array[Vector2]:
	var zzt := Time.get_ticks_usec()
	var out := _two_places(lv, res, hearing)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _places:587")
	if out.size() == 2 and n == 3:                       # the third stands across from the two
		var mid := (out[0] + out[1]) * 0.5
		var off := (out[1] - out[0]).normalized().orthogonal() * 1.1
		for p: Vector2 in [mid + off, mid - off, mid + off * 1.6, mid - off * 1.6]:
			if WalkRound.outside(p).distance_to(p) < 0.05 and res.nav.box_index_at(p, 0.4) < 0:
				out.append(p)
				break
		if out.size() == 2:
			return []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _places:596")
	return out


func _two_places(lv: Node, res: ValleyResidents, hearing: bool) -> Array[Vector2]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _two_places:601")
	if hearing:
		var hall := (ValleyLife.of(lv).provider(FACTIONS) as ValleyFactionHall).hall_pos(lv)
		if hall == Vector3.INF:
			return out
		var town := (res.places.zone_origin("market") - Vector2(hall.x, hall.z)).normalized()
		var mid := Vector2(hall.x, hall.z) + town * 3.2
		var side := town.orthogonal() * 0.75
		out.append(WalkRound.outside(mid + side))
		out.append(WalkRound.outside(mid - side))
		return out
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _two_places:611")
	var best := INF
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _two_places:612")
	for k in range(0, res.places.anchor_count("market", "quarrel") - 1, 2):
		var p := res.places.anchor("market", "quarrel", k)
		var q := res.places.anchor("market", "quarrel", k + 1)
		var d := _player(lv).distance_to((p + q) * 0.5)
		if d < best:
			best = d
			out.assign([p, q])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _two_places:619")
	if best > NEAR_M:
		var me := _player(lv)
		var town := res.places.zone_origin("market") - me
		if town.length() > TOWN_M:
			return []
		for deg: float in [0.0, 50.0, -50.0, 100.0, -100.0, 150.0]:
			var mid := me + (town.normalized() if town.length() > 1.0 else Vector2.RIGHT).rotated(deg_to_rad(deg)) * ASIDE_M
			var side := (mid - me).normalized().orthogonal() * 0.6
			if WalkRound.outside(mid + side).distance_to(mid + side) < 0.05 and WalkRound.outside(mid - side).distance_to(mid - side) < 0.05 \
					and res.nav.box_index_at(mid + side, 0.4) < 0 and res.nav.box_index_at(mid - side, 0.4) < 0 \
					and absf(res.places.ground_y(mid) - res.places.ground_y(me)) < 1.2:
				out.assign([mid + side, mid - side])
				break
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _two_places:632")
	return out


## May the town come to him of itself now: no great line of his has the day (OneVoice), and it has not come already, by two at
## odds or by a runner. One strong voice a day.
static func _may_come(lv: Node, t: TownMatters) -> bool:
	var zzt := Time.get_ticks_usec()
	return OneVoice.planted_crowd or (t.came_day(_slot(lv)) != t.day and OneVoice.may(lv, "matters"))


## May a runner set out: the town has not come today, unless this is the same word he would
## not stop for a while ago.
func _may_run(lv: Node, t: TownMatters) -> bool:
	var zzt := Time.get_ticks_usec()
	return _may_come(lv, t) or (_run_tries > 0 and OneVoice.may(lv, "matters"))


func _call_pair(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:649")
	var res := _res(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:650")
	if t == null or res == null or res.places == null or (t.cur.is_empty() and t.ev.is_empty()) or not _free(lv):
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:652")
	var hearing := hearing_now(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:653")
	var h := _hour(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:654")
	if not (hearing and t.involved(_slot(lv))) and (_run != null or not _may_come(lv, t)):      # his own great line has him today, or the town came to him already
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:656")
	if not hearing and String(t.next_news(_slot(lv)).get("kind", "")) == "sits":      # he is to be told of tonight first, and that is today's
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:658")
	var ev := not hearing and not t.ev.is_empty() and int(t.ev["heard"]) == 0           # the realm's news before the town's own quarrel
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:659")
	if not hearing and (t.talk_day == t.day or h < float(TownMatters.rule("from_hour")) or h >= float(TownMatters.rule("to_hour"))):
		return                                                       # once a day, whatever it is
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:661")
	if ev:
		pass
	elif t.cur.is_empty():
		return
	elif hearing:
		if int(t.cur.get("heard_at_hall", -1)) == t.day:
			return
	elif int(t.cur["heard"]) >= TownMatters.rule("hear_times") or (int(t.cur["talked_day"]) >= 0 and t.day < int(t.cur["talked_day"]) + TownMatters.rule("hear_gap_days")):
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:670")
	var it := t.ev if ev else t.cur
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:671")
	var ss := TownMatters.sides(String(it["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:672")
	var at := _places(lv, res, hearing, ss.size())
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:673")
	if at.size() != ss.size() or _player(lv).distance_to((at[0] + at[1]) * 0.5) > CALL_M:
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:675")
	var m := TownMatters.matter(String(it["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:676")
	var got: Array[Walker] = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:677")
	for k in ss.size():
		var w := _take(res, String((m[ss[k]] as Dictionary)["key"]), at[k], _player(lv))
		if w == null:
			for g: Walker in got:
				_release(res, g)
			_cool = COOL_S
			var who := res.agent(String((m[ss[k]] as Dictionary)["key"]))
			_why = "%s: %s" % [who.key if who != null else "nobody", [who.phase, res.external_hold.get(who.eid), who.pos] if who != null else ""]
			return
		got.append(w)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:687")
	_pair = got
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:688")
	_spot = at
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:689")
	_hearing = hearing
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:690")
	_of_ev = ev
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:691")
	_over = String(it["id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:692")
	_phase = "gather"
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:693")
	_since = _now(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:694")
	_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:695")
	var talks: Array = m["talk"]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:696")
	_lines = m["hearing"] if hearing and m.has("hearing") else talks[posmod(t.seed_v + t.count + int(it["heard"]), talks.size())]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:697")
	_moved = 0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _call_pair:698")
	_line = 0


## Takes a resident off his day for this; null when he is away, held by another, or too far.
func _take(res: ValleyResidents, key: String, goal: Vector2, me: Vector2) -> Walker:
	var zzt := Time.get_ticks_usec()
	var a := res.agent(key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:704")
	if a == null or a.phase == ValleyResidents.PH_AWAY or res.external_hold.has(a.eid) or Vector2(a.pos.x, a.pos.z).distance_to(goal) > FETCH_M:
		return null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:706")
	var w := Walker.new()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:707")
	w.key = key
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:708")
	w.eid = a.eid
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:709")
	w.goal = goal
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:710")
	res.external_hold[a.eid] = HOLD
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:711")
	res._slot_release(a)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:712")
	res.places.release_seat(key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:713")
	a.phase = ValleyResidents.PH_WALK
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:714")
	a.seated = false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:715")
	a.pose_kind = &""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:716")
	var here := Vector2(a.pos.x, a.pos.z)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:717")
	if here.distance_to(me) > UNSEEN_M and res.nav != null:
		w.path = res.nav.find_path(here, goal)
		w.repath = 1.0
		while w.i < w.path.size() and w.path[w.i].distance_to(me) > UNSEEN_M:
			here = w.path[w.i]
			w.i += 1
		if w.i < w.path.size():                      # along the last leg, up to the edge of what he sees
			var leg := w.path[w.i] - here
			var steps := int(leg.length())
			for n in steps:
				var p := here + leg.normalized()
				if p.distance_to(me) <= UNSEEN_M:
					break
				here = p
		a.pos = res.places.ground(here)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _take:732")
	return w


func _release(res: ValleyResidents, w: Walker) -> void:
	var zzt := Time.get_ticks_usec()
	if w == null or res == null or not is_instance_valid(res):
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _release:738")
	if res.external_hold.get(w.eid, null) is Dictionary and (res.external_hold[w.eid] as Dictionary).has("matters"):
		res.external_hold.erase(w.eid)
		var a := res.agent(w.key)
		if a != null:
			a.speed_now = 0.0
			a.zone = ""                      # his day plans him again on its next pass
			res._route(a, a.target)


func _let_go(lv: Node, why := "") -> void:
	var zzt := Time.get_ticks_usec()
	_why = why if why != "" else _why
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _let_go:749")
	var res := _res(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _let_go:750")
	for w: Walker in _pair:
		_release(res, w)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _let_go:752")
	_pair = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _let_go:753")
	_phase = ""


## One frame of walking toward `w.goal`; true when he stands within `stop` of it.
static func _walk(res: ValleyResidents, w: Walker, pace: float, stop: float, dt: float) -> bool:
	var zzt := Time.get_ticks_usec()
	var a := res.agent(w.key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:759")
	var here := Vector2(a.pos.x, a.pos.z)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:760")
	if here.distance_to(w.goal) <= stop:
		a.speed_now = 0.0
		return true
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:763")
	w.repath -= dt
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:764")
	if w.i >= w.path.size() or (w.repath <= 0.0 and w.path[w.path.size() - 1].distance_to(w.goal) > 1.5):
		w.path = res.nav.find_path(here, w.goal) if res.nav != null else PackedVector2Array([w.goal])
		if w.path.is_empty():
			w.path = PackedVector2Array([w.goal])
		w.i = 0
		w.repath = 1.0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:770")
	var step := pace * dt
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:771")
	while step > 0.0 and w.i < w.path.size():
		var d := here.distance_to(w.path[w.i])
		if d <= step:
			here = w.path[w.i]
			step -= d
			w.i += 1
		else:
			var dir := (w.path[w.i] - here) / d
			here += dir * step
			a.yaw = PathWalk.turn(a.yaw, atan2(dir.x, dir.y), dt)
			step = 0.0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:782")
	a.pos = res.places.ground(here)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:783")
	a.speed_now = pace
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _walk:784")
	return false


static func _face(a: ValleyResidents.Agent, to: Vector2, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	a.speed_now = 0.0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _face:789")
	a.yaw = PathWalk.turn(a.yaw, atan2(to.x - a.pos.x, to.y - a.pos.z), dt)


func _held(res: ValleyResidents, w: Walker) -> bool:
	var zzt := Time.get_ticks_usec()
	var h: Variant = res.external_hold.get(w.eid, null)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _held:794")
	return h is Dictionary and (h as Dictionary).has("matters")


func _tick_pair(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _phase == "":
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:800")
	var res := _res(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:801")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:802")
	var me := _player(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:803")
	var mid := _middle(_spot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:804")
	var held := res != null and _pair.all(func(w: Walker) -> bool: return _held(res, w))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:805")
	if res == null or t == null or String(_it(t).get("id", "")) != _over or not held or me.distance_to(mid) > LEAVE_M \
			or (_hearing != hearing_now(lv) and not (_of_ev and not _hearing) and _phase in ["gather", "wait"] and _ctx.is_empty()) \
			or (_hearing and not hearing_now(lv) and _ctx.is_empty()) or (_now(lv) - _since > STALE_MIN and _ctx.is_empty()):
		_let_go(lv, "off: held %s, %.0f m, %d min" % [held, me.distance_to(mid), _now(lv) - _since])  # the watch or the bucket crew took one of them, he walked off, or the night is over
		_cool = COOL_S if _now(lv) - _since <= STALE_MIN and not hearing_now(lv) else 0.0     # a night between: today is a new day; and tonight's hearing waits for nothing
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:811")
	_t += dt
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:812")
	var there := 0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:813")
	var heads: Array[Vector2] = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:814")
	for w: Walker in _pair:
		var p := res.agent(w.key).pos
		heads.append(Vector2(p.x, p.z))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:817")
	for k in _pair.size():
		var far := me.distance_to(Vector2(res.agent(_pair[k].key).pos.x, res.agent(_pair[k].key).pos.z)) > FAR_M
		if _walk(res, _pair[k], RUN if far else STRIDE, 0.25, dt):
			there += 1
			_face(res.agent(_pair[k].key), heads[1 - k] if heads.size() == 2 else _middle(heads), dt)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_pair:822")
	match _phase:
		"gather":
			if there == _pair.size():
				_phase = "wait"
				_t = 0.0
		"wait":
			if me.distance_to(mid) <= HEAR_M:
				_phase = "talk"
				_t = LINE_S
			elif _t > 6.0 and _moved < 3 and not _hearing and me.distance_to(mid) > HEAR_M + 4.0:
				var at := _places(lv, res, false, _pair.size())        # he has gone on: so do they, still at it
				_moved += 1
				_t = 0.0
				if at.size() == _pair.size():
					_spot = at
					for k in at.size():
						_pair[k].goal = at[k]
						_pair[k].path = PackedVector2Array()
						_pair[k].i = 0
					_phase = "gather"
			elif _t > WAIT_S:
				_let_go(lv, "nobody listened, %.0f m" % me.distance_to(mid))
				_cool = COOL_S
		"talk":
			if _t >= LINE_S and _speak(lv, res, me):
				_t = 0.0
				_line += 1
				if _line >= _lines.size():
					_phase = "linger"
					_heard(lv, t)
			elif _t > LINE_S * 6.0:          # the strip has been busy all this while: another time
				_let_go(lv, "no gap to speak in")
				_cool = COOL_S
		"linger":
			if not _ctx.is_empty():
				_t = 0.0
			elif _t > (LINGER_S if not _hearing else LINGER_S * 4.0):
				_let_go(lv)


static func _middle(ps: Array[Vector2]) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var sum := Vector2.ZERO
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _middle:864")
	for p: Vector2 in ps:
		sum += p
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _middle:866")
	return sum / float(maxi(1, ps.size()))


## What the people who stand there are at: the great event, or the town's quarrel.
func _it(t: TownMatters) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return t.ev if _of_ev else t.cur


## The next line, over the speaker's head or on the strip. False when the strip has something else up.
func _speak(lv: Node, res: ValleyResidents, _me: Vector2) -> bool:
	var zzt := Time.get_ticks_usec()
	var l: Array = _lines[_line]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _speak:877")
	var id := String(_it(_tm(lv))["id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _speak:878")
	var a := res.agent(_pair[TownMatters.sides(id).find(String(l[0]))].key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _speak:879")
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _speak:880")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _speak:881")
	var said := res.gate != null and res.gate.say(String((m[String(l[0])] as Dictionary)["name"]), String(l[1]), {"exchange": true, "speaker_pos": a.pos, "listener_pos": body.global_position,
		"head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _speak:883")
	if said and a.rig != null and is_instance_valid(a.rig) and (a.rig as Object).has_method(&"talk"):
		a.rig.call(&"talk", minf(LINE_S - 0.8, VoxelRig.speech_secs(String(l[1]))))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _speak:885")
	return said


## They have had it out in his hearing: once a day, once at the hall; the journal's rumours keep who and what.
func _heard(lv: Node, t: TownMatters) -> void:
	var zzt := Time.get_ticks_usec()
	var it := _it(t)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _heard:891")
	if _hearing:
		it["heard_at_hall"] = t.day
	else:
		it["talked_day"] = t.day
		t.talk_day = t.day
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _heard:896")
	it["heard"] = int(it["heard"]) + 1
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _heard:897")
	t.came[str(_slot(lv))] = t.day
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _heard:898")
	log.append({"day": t.day, "what": "hearing" if _hearing else ("event heard" if _of_ev else "heard"), "id": String(it["id"])})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _heard:899")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _heard:900")
	if s.quest_log != null:
		s.quest_log.record_rumor(_slot(lv), {"rumor_id": "matter_%s_%d" % [String(it["id"]), int(it["began"])], "settlement_id": s.active_settlement_id,
			"tick": int(s.chronicle.call(&"get_tick")), "text": word3("rumour", String(it["id"]))})


static func names(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd names:907")
	return {"a": String((m["a"] as Dictionary)["name"]), "b": String((m["b"] as Dictionary)["name"]), "c": String((m.get("c", {}) as Dictionary).get("name", "")), "title": String(m["title"])}


## A word that names the people of matter `id`: its own wording where there are three of them.
static func word3(key: String, id: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return TownMatters.word(key + ("3" if TownMatters.sides(id).size() == 3 else ""), names(id).merged(args, true))


# ------------------------------------------------------------------ the runner

## Somebody of the town is on his way to the player now (WarMessenger waits for him).
static func runner_out(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	if lv == null or not lv.has_meta(ValleyLife.META):
		return false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd runner_out:921")
	var vm := ValleyLife.of(lv).provider(NAME) as ValleyMatters
	zzt = LoadTrace.zz(zzt, "valley_matters.gd runner_out:922")
	return vm != null and vm._run != null


func _send_runner(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:927")
	var res := _res(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:928")
	if t == null or res == null or not _free(lv) or not _ctx.is_empty() or WarMessenger.afoot(lv, _slot(lv)):
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:930")
	var n := t.next_news(_slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:931")
	if n.is_empty() or _hour(lv) < 7.0 or _hour(lv) >= 21.0 or _phase != "" or (String(n["kind"]) != "sits" and not _may_run(lv, t)):
		return                                        # the day of a sitting cannot wait; the rest of the news can
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:933")
	var me := _player(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:934")
	var best := RUN_LEASH_M
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:935")
	var key := ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:936")
	if String(n["kind"]) == "after":
		key = t.seeker(_slot(lv), n)
		if key == "":
			t.news_told(_slot(lv))               # he has heard it from that one already
			return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:941")
	for a: ValleyResidents.Agent in res.agents:
		if String(n["kind"]) == "after":
			break
		if (a.phase != ValleyResidents.PH_AT and a.phase != ValleyResidents.PH_WALK) or res.external_hold.has(a.eid) or a.seated or a.speaker == "" or a.age == "child" or a.key == _last_runner \
				or String(a.person.get("role", "")) in ((TownMatters.data()["rules"] as Dictionary)["runner_not"] as Array) or a.activity == "stall_front" or TownMatters.side_of(String(n["id"]), a.key) != "":
			continue
		var d := me.distance_to(Vector2(a.pos.x, a.pos.z))
		if d < best:
			best = d
			key = a.key
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:951")
	if key != "":
		_run = _take(res, key, me, me)
		_run_words = "after_bark" if String(n["kind"]) == "after" else "runner_bark"
		if String(n["kind"]) != "after":
			_last_runner = key
		_run_since = _now(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:957")
	_run_t = 0.0
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:958")
	_run_called = false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _send_runner:959")
	_run_cool = 20.0


func _tick_runner(lv: Node, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _run == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:965")
	var res := _res(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:966")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:967")
	var me := _player(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:968")
	if res == null or t == null or (_now(lv) - _run_since > STALE_MIN and _ctx.is_empty()) or not _held(res, _run) or (not _free(lv)) or t.next_news(_slot(lv)).is_empty() and String(_ctx.get("kind", "")) != "news":
		_end_run(lv)
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:971")
	var a := res.agent(_run.key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:972")
	var here := Vector2(a.pos.x, a.pos.z)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:973")
	if here.distance_to(me) > RUN_LEASH_M:
		_end_run(lv)
		_run_cool = COOL_S
		return
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:977")
	_run.goal = WalkRound.outside(me)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _tick_runner:978")
	if _walk(res, _run, RUN if here.distance_to(me) > 7.0 else STRIDE, RUN_STOP_M, dt):
		_face(a, me, dt)
		_run_t += dt
		if not _run_called and res.gate != null:
			_run_called = res.gate.say(a.speaker, TownMatters.word(_run_words), {"exchange": true, "speaker_pos": a.pos, "listener_pos": (lv.get(&"player_actor") as Node3D).global_position,
				"head_node": a.rig if (a.drawn and a.rig != null) else null, "head_height": a.rig.height if a.rig != null else 1.7})
			if _run_called:
				t.came[str(_slot(lv))] = t.day
		if _run_t > RUN_WAIT_S and _ctx.is_empty():
			_end_run(lv)                     # he would not listen: he tries again later, and the third time calls it out
			_run_cool = COOL_S
			_run_tries += 1
			if _run_tries >= 3:
				ValleyFirstHour.tell(lv, news_text(t, t.next_news(_slot(lv)), _slot(lv)), "story")
				t.news_told(_slot(lv))
				_run_tries = 0


func _end_run(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	_release(_res(lv), _run)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _end_run:998")
	_run = null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _end_run:999")
	_run_called = false


static func news_text(t: TownMatters, n: Dictionary, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	if n.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1005")
	var id := String(n["id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1006")
	if String(n["kind"]) == "word":
		return String(n["text"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1008")
	if String(n["kind"]) == "after":
		return "\"%s\"" % String(t.after_line(slot, t.seeker(slot, n)).get("text", ""))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1010")
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1011")
	var won := String(n.get("won", ""))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1012")
	var s := won
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1013")
	if String(n["kind"]) == "sits":
		s = TownMatters.stood(t.cur, slot)
		if s == "":
			s = t.task_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1017")
	var args := names(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1018")
	for row: Dictionary in t.past:               # his own side sends to him, won or lost
		if String(n["kind"]) == "ends" and String(row["id"]) == id and int(row["day"]) == int(n["day"]):
			s = TownMatters.stood(row, slot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1021")
	args["who"] = String((m[s if s != "" else "a"] as Dictionary)["name"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1022")
	if String(n["kind"]) == "sits":
		return TownMatters.word("runner_sits" if String(t.cur.get("motion", "")) != "" else "runner_eve", args)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1024")
	if String(n["kind"]) == "asks":
		args["Title"] = _cap(String(args["title"]))
		return TownMatters.word("runner_asks", args)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1027")
	args["text"] = String(((m["ends"] as Dictionary)[won] as Dictionary)["text"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1028")
	for row: Dictionary in t.past:
		if String(row["id"]) == id and int(row["day"]) == int(n["day"]) and String(row["text"]) != "":      # its names are in the row
			args["text"] = String(row["text"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd news_text:1031")
	return TownMatters.word("runner_ends" if s == won else "runner_lost", args)


# ------------------------------------------------------------------ the interact key

func interact_candidates(lv: Node, pos: Vector3, _fwd: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd interact_candidates:1038")
	var res := _res(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd interact_candidates:1039")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd interact_candidates:1040")
	if res == null or t == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_matters.gd interact_candidates:1042")
	if _phase in ["talk", "linger"] and not _it(t).is_empty():
		var mid := _middle(_spot)
		out.append({"id": PREFIX + "pair", "what": "pair", "pos": Vector3(mid.x, pos.y, mid.y), "reach": REACH_M, "fixed": true, "bias_deg": 60.0})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd interact_candidates:1045")
	if _run != null and _run_called:
		var a := res.agent(_run.key)
		out.append({"id": PREFIX + "runner", "what": "runner", "who": a.speaker, "pos": Vector3(a.pos.x, pos.y, a.pos.z), "reach": 3.2, "fixed": true, "bias_deg": 60.0})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd interact_candidates:1048")
	for p: Dictionary in t.past:                 # a week later: a keeper at his stall (the others in their own talk)
		for s: String in TownMatters.sides(String(p["id"])):
			var k := String((TownMatters.matter(String(p["id"]))[s] as Dictionary)["key"])
			var a := res.agent(k)
			if a == null or a.activity != "stall_front" or a.phase != ValleyResidents.PH_AT or a.pos.distance_to(pos) > 8.0 or t.after_line(_slot(lv), k).is_empty():
				continue
			out.append({"id": PREFIX + "after:" + k, "what": "after", "key": k, "who": a.speaker, "pos": Vector3(a.pos.x, pos.y, a.pos.z), "reach": AFTER_M, "fixed": true, "bias_deg": 30.0})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd interact_candidates:1055")
	return out


func interact_prompt(lv: Node, c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	match String(c.get("what", "")):
		"pair":
			var t := _tm(lv)
			return "" if _it(t).is_empty() else "[@interact] " + word3("hearing_prompt" if _hearing else "prompt", String(_it(t)["id"]))
		"runner", "after":
			return "[@interact] " + TownMatters.word("runner_prompt", {"who": String(c.get("who", ""))})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd interact_prompt:1065")
	return ""


func use_interact_target(lv: Node, c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	_lv_ref = weakref(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd use_interact_target:1070")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd use_interact_target:1071")
	_said = ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd use_interact_target:1072")
	match String(c.get("what", "")):
		"pair":
			if _it(t).is_empty():
				return false
			_ctx = {"kind": "hearing" if _hearing else ("event" if _of_ev else "matter")}
			if _phase == "talk":                 # he broke in: they turn to him
				_phase = "linger"
				_heard(lv, t)
		"runner":
			var n := t.next_news(_slot(lv))
			if n.is_empty():
				return false
			_ctx = {"kind": "news", "who": String(c.get("who", "")), "text": news_text(t, n, _slot(lv)), "id": String(n["id"]), "title": String(n.get("title", ""))}
			if String(n["kind"]) == "after":
				var al := t.after_line(_slot(lv), t.seeker(_slot(lv), n))
				t.told(_slot(lv), int(al.get("row", -1)), String(al.get("side", "a")))
				log.append({"day": t.day, "what": "after", "id": String(n["id"]), "yours": bool(al.get("yours", false))})
			t.news_told(_slot(lv))
			t.came[str(_slot(lv))] = t.day
			_run_tries = 0
			log.append({"day": t.day, "what": "news", "id": String(n["id"]), "of": String(n["kind"])})
		"after":
			var al := t.after_line(_slot(lv), String(c["key"]))
			if al.is_empty():
				return false
			t.told(_slot(lv), int(al["row"]), String(al["side"]))
			_ctx = {"kind": "after", "who": String(c.get("who", "")), "text": "\"%s\"" % String(al["text"]), "id": String(al["id"])}
			log.append({"day": t.day, "what": "after", "id": String(al["id"]), "yours": bool(al["yours"])})
		_:
			return false
	zzt = LoadTrace.zz(zzt, "valley_matters.gd use_interact_target:1102")
	_present(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd use_interact_target:1103")
	return true


# ------------------------------------------------------------------ the card

static func _choice(id: String, text: String, hint := "", enabled := true) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"id": id, "text": text, "hint": hint, "enabled": enabled}


## Why his work for `s` cannot be done now, "" when it can.
static func work_refused(lv: Node, s: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd work_refused:1115")
	var why := t.work_why(_slot(lv), s)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd work_refused:1116")
	if why != "":
		return why
	zzt = LoadTrace.zz(zzt, "valley_matters.gd work_refused:1118")
	if t.task_of(_slot(lv)) == s:
		return "done"
	zzt = LoadTrace.zz(zzt, "valley_matters.gd work_refused:1120")
	var w: Dictionary = (TownMatters.matter(String(t.cur["id"]))["work"] as Dictionary)[s]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd work_refused:1121")
	if String(w["do"]) in ["buy_grain", "pay_in", "party"] and ValleyManor.of(_session(lv)).purse_of(_slot(lv)) < int(w["cost"]):
		return "cost"
	zzt = LoadTrace.zz(zzt, "valley_matters.gd work_refused:1123")
	if String(w["do"]) == "give_grain" and _session(lv).deeds.pack_grain(_slot(lv)) < int(w["grain"]):
		return "grain"
	zzt = LoadTrace.zz(zzt, "valley_matters.gd work_refused:1125")
	return ""


static func when_text(t: TownMatters) -> String:
	var zzt := Time.get_ticks_usec()
	var n := int(t.cur["decide"]) - t.day
	zzt = LoadTrace.zz(zzt, "valley_matters.gd when_text:1130")
	return TownMatters.word("today" if n <= 0 else ("tomorrow" if n == 1 else "days"), {"n": n})


## When the trades' book is read, in the words of whoever wants the seat.
static func day_text(t: TownMatters) -> String:
	var zzt := Time.get_ticks_usec()
	var n := int(t.cur["decide"]) - t.day
	zzt = LoadTrace.zz(zzt, "valley_matters.gd day_text:1136")
	return TownMatters.word("day_read_now" if n <= 0 else ("day_read_one" if n == 1 else "day_read"), {"n": n})


## Which way the councillors lean now, or how the trades' book stands, in words.
static func leans(lv: Node) -> String:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd leans:1142")
	if not t.cur.is_empty() and TownMatters.matter(String(t.cur["id"])).has("voters"):
		var b := t.tally()
		var rows: PackedStringArray = []
		for s: String in b.keys():
			rows.append(TownMatters.word("tally_row", {"who": (TownMatters.matter(String(t.cur["id"]))[s] as Dictionary)["name"], "n": b[s]}))
		return TownMatters.word("tally", {"rows": ", ".join(rows)})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd leans:1148")
	var c := ValleyCouncil.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd leans:1149")
	if t.cur.is_empty() or c == null or String(t.cur["motion"]) == "":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd leans:1151")
	var v := c.ledger().leaning(c.town_faction(), String(t.cur["motion"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd leans:1152")
	return TownMatters.word("leans_even" if v.x == v.y else ("leans_a" if v.x > v.y else "leans_b"), names(String(t.cur["id"])))


func card_spec(lv: Node) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kind := String(_ctx.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1157")
	if kind in ["news", "after"]:
		return {"title": (String(_ctx.get("title", "")) if String(_ctx.get("title", "")) != "" else TownMatters.word("runner_title")) if kind == "news" else String(_ctx["who"]), "subtitle": String(_ctx["who"]) if kind == "news" else _cap(String(names(String(_ctx["id"]))["title"])),
			"body": String(_ctx["text"]), "choices": [_choice("close", TownMatters.word("runner_close", {"who": String(_ctx["who"]).get_slice(" ", 0)}))], "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1160")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1161")
	if kind == "event":
		return _event_card(lv, t)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1163")
	if t.cur.is_empty():
		return {"title": "", "body": _said, "choices": [_choice("close", TownMatters.word("leave"))], "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1165")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1166")
	var id := String(t.cur["id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1167")
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1168")
	var body := String(m["about"]).format(t.cur.get("args", {}))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1169")
	var opens := ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1170")
	if kind == "hearing":
		opens = TownMatters.word("hearing" if String(t.cur["motion"]) != "" else ("hearing_tally" if m.has("voters") else "hearing_plain"), {"leans": leans(lv)})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1172")
	if m.has("voters"):
		opens = (opens + " " + leans(lv)).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1174")
	body = (opens + "\n\n" + body).strip_edges() if kind == "hearing" else (body + "\n\n" + opens).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1175")
	if _said != "":
		body = (_said + "\n\n" + opens).strip_edges()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1177")
	var facts: Array = [{"k": TownMatters.word("fact_when"), "v": when_text(t)}, {"k": TownMatters.word("fact_money"), "v": str(ValleyManor.of(_session(lv)).purse_of(slot))},
		{"k": TownMatters.word("fact_grain"), "v": str(_session(lv).deeds.pack_grain(slot))}]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1179")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1180")
	var three := m.has("c")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1181")
	for s: String in TownMatters.sides(id):
		var p: Dictionary = m[s]
		var spoken := String((t.cur["said"] as Dictionary).get(str(slot), ""))
		if spoken == "":
			choices.append(_choice("side:" + s, TownMatters.word("side", {"who": p["name"]}), String(p["want"])))
		if three and spoken != s:                    # of three, he works for the one he has spoken for
			continue
		var why := work_refused(lv, s)
		var w: Dictionary = (m["work"] as Dictionary)[s]
		if why != "done" and kind == "matter":
			choices.append(_choice("work:" + s, String(w["label"]).format(t.cur.get("args", {})), String(p["want"]) if why == "" else TownMatters.word("why_" + why), why == ""))
		if kind == "hearing" and _may_vote(lv):
			choices.append(_choice("vote:" + s, TownMatters.word("vote", {"who": p["name"]}), TownMatters.word("vote_hint")))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1194")
	for a: Dictionary in acts(lv, id, kind == "hearing"):
		choices.append(_choice(String(a["id"]), String(a["label"]), String(a["hint"]), bool(a["enabled"])))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1196")
	choices.append(_choice("close", TownMatters.word("leave")))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd card_spec:1197")
	return {"title": _cap(String(m["title"])), "subtitle": word3("subtitle", id), "body": body, "facts": facts, "choices": choices, "show_hints": true}


## The card beside two people who speak of a great event: what it is, a word with either, and what his rank lets him do.
func _event_card(lv: Node, t: TownMatters) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if t.ev.is_empty():
		return {"title": "", "body": _said, "choices": [_choice("close", TownMatters.word("leave"))], "show_hints": true}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _event_card:1204")
	var id := String(t.ev["id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _event_card:1205")
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _event_card:1206")
	var choices: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _event_card:1207")
	for s: String in TownMatters.SIDES:
		if not (t.ev["said"] as Dictionary).has(str(_slot(lv))):
			choices.append(_choice("side:" + s, TownMatters.word("event_side", {"who": (m[s] as Dictionary)["name"]}), String((m[s] as Dictionary)["want"])))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _event_card:1210")
	for a: Dictionary in acts(lv, id, false):
		choices.append(_choice(String(a["id"]), String(a["label"]), String(a["hint"]), bool(a["enabled"])))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _event_card:1212")
	choices.append(_choice("close", TownMatters.word("leave")))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _event_card:1213")
	return {"title": _cap(String(m["title"])), "subtitle": word3("subtitle", id), "body": _said if _said != "" else String(m["about"]).format(t.ev.get("args", {})), "choices": choices, "show_hints": true}


## What he can do about matter `id` here and now beyond a word and a side's work, by the verbs that exist: his decrees (the
## directive desk), a plot he may lawfully know of (the plot desk), terms of peace, a shift with the watch, a councillor taken
## aside, money or grain given. [{id, side, do, label, hint, enabled}]. Once a matter.
static func acts(lv: Node, id: String, at_hall: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1221")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1222")
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1223")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1224")
	var event := TownMatters.is_event(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1225")
	var it := t.ev if event else t.cur
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1226")
	if it.is_empty() or (it.get("worked" if event else "acted", {}) as Dictionary).has(str(slot)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1228")
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1229")
	var rank := _rank(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1230")
	var rows: Array = m.get("acts", [])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1231")
	for i in rows.size():
		var a: Dictionary = rows[i]
		var verb := String(a["do"]).get_slice(":", 0)
		var arg := String(a["do"]).get_slice(":", 1)
		if rank < int(a.get("min", 0)):
			continue
		var row := {"id": "act:%d" % i, "side": String(a["side"]), "do": String(a["do"]), "arg": "", "label": String(a.get("label", "")), "hint": TownMatters.word("act_hint"), "enabled": true}
		match verb:
			"decree", "terms":
				var found := false
				for o: Dictionary in s.directive_desk().options(slot):
					if (verb == "decree" and String(o["id"]) == arg) or (verb == "terms" and String(o["id"]).begins_with("terms_") and bool(o["enabled"])):
						row.merge({"arg": String(o["id"]), "label": String(o["label"]), "hint": String(o["hint"]) if bool(o["enabled"]) else String(o["reason_text"]), "enabled": bool(o["enabled"])}, true)
						found = true
						break
				if not found:
					continue
			"plot":
				var o := _plot_row(s, slot, arg, int((it.get("args", {}) as Dictionary).get("person", 0)))
				if o.is_empty():
					continue
				row.merge({"arg": String(o["id"]), "label": String(o["label"]), "hint": String(o["hint"])}, true)
			"watch_shift":
				var rv := ValleyRankVerbs.of(s)
				var g := rv.gate(slot, "watch_shift")
				var left := rv.cooldown_left(slot, "watch_shift", int(RankPrivileges.verb("watch_shift").get("cooldown_days", 1)))
				if not bool(g.get("ok", false)) or left > 0 or at_hall:
					continue
				row.merge({"label": String(RankPrivileges.verb("watch_shift")["label"]), "hint": String(RankPrivileges.verb("watch_shift")["hint"])}, true)
			"pay":
				if ValleyManor.of(s).purse_of(slot) < int(a["cost"]):
					row.merge({"enabled": false, "hint": TownMatters.word("why_cost")}, true)
				else:
					row["hint"] = String((m[String(a["side"])] as Dictionary)["want"])
			"give":
				if s.deeds.pack_grain(slot) < int(a["grain"]):
					row.merge({"enabled": false, "hint": TownMatters.word("why_grain")}, true)
				else:
					row["hint"] = String((m[String(a["side"])] as Dictionary)["want"])
		out.append(row)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1271")
	if at_hall and String(it.get("motion", "")) != "":           # the sworn may take a councillor aside before the vote
		var c := ValleyCouncil.of(s)
		var fid := c.town_faction()
		var need: Dictionary = FactionLedger.RANK_VERBS["petition_council"]
		var rep := c.ledger().get_faction_rep(slot, fid)
		if rank >= int(need["min_rank"]) and int(rep.get("standing", 0)) >= int(need["min_standing"]) and c.home(slot) == fid:
			var done := c.lobbied(slot, String(it["motion"]))
			var mot := c.ledger().get_motion(fid, String(it["motion"]))
			for side: String in TownMatters.SIDES:
				var best := {}
				var best_v := INF
				for cd: Dictionary in (c.ledger().factions[fid] as Dictionary)["councillors"]:
					var v := c.ledger().councillor_score(cd, mot, fid) * (-1.0 if side == "a" else 1.0)
					if v > -4.0 and v < best_v and not done.has(int(cd["id"])):          # the one nearest to coming over
						best_v = v
						best = cd
				if not best.is_empty():
					out.append({"id": "lobby:%s:%d" % [side, int(best["id"])], "side": side, "do": "lobby", "arg": "", "label": TownMatters.word("lobby", {"name": best["name"], "who": (m[side] as Dictionary)["name"]}),
						"hint": TownMatters.word("lobby_hint"), "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd acts:1290")
	return out


## The plot desk's own row for `what` about `person`, {} when it is shut to him. A plot of the realm's is named only when the
## desk lets him know of it (Chronicle's rule) and it would seat this very person: what is hidden stays hidden.
static func _plot_row(s: ValleySession, slot: int, what: String, person: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var desk := s.plot_desk()
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _plot_row:1297")
	if person == 0 or desk.person_of(slot) in [0, person]:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _plot_row:1299")
	var st := desk.state(slot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _plot_row:1300")
	if what != "back" and (int(st.get("plot", 0)) == 0 or not (person in [int(st.get("leader", 0)), int(st.get("claimant", 0))])):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _plot_row:1302")
	var want := "back:%d" % person if what == "back" else what
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _plot_row:1303")
	for o: Dictionary in desk.options(slot):
		if String(o["id"]) == want and bool(o["enabled"]):
			return o
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _plot_row:1306")
	return {}


static func _cap(s: String) -> String:
	var zzt := Time.get_ticks_usec()
	return s.left(1).to_upper() + s.substr(1)


static func _rank(lv: Node) -> int:
	var zzt := Time.get_ticks_usec()
	var c := ValleyCouncil.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _rank:1315")
	return int(c.ledger().get_faction_rep(_slot(lv), c.town_faction()).get("rank_index", 0)) if c != null and c.ledger() != null else 0


## A councillor of this realm who has not voted on it.
static func _may_vote(lv: Node) -> bool:
	var zzt := Time.get_ticks_usec()
	var c := ValleyCouncil.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _may_vote:1321")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _may_vote:1322")
	return c != null and String(t.cur.get("motion", "")) != "" and _rank(lv) >= int((FactionLedger.RANK_VERBS["cast_council_vote"] as Dictionary)["min_rank"]) \
		and not (c.ledger().get_motion(c.town_faction(), String(t.cur["motion"])).get("player_votes", {}) as Dictionary).has(str(_slot(lv)))


func _present(lv: Node) -> void:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "MattersCard"
		lv.add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(func() -> void: _ctx = {})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _present:1333")
	_card.bind(lv.get(&"hud_orchestrator"), _slot(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _present:1334")
	_card.present(card_spec(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _present:1335")
	if lv.has_method(&"sync_modal_input_state"):
		lv.call(&"sync_modal_input_state", true)


func _on_card_choice(id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var lv: Node = _lv_ref.get_ref() as Node if _lv_ref != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _on_card_choice:1341")
	if lv != null:
		choose(lv, id)


## One choice of the card for the local slot (its buttons call this).
func choose(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if id == "close":
		var was_run := String(_ctx.get("kind", "")) == "news"
		if _card != null and is_instance_valid(_card):
			_card.dismiss()
		_ctx = {}
		if was_run:
			_end_run(lv)
		if lv.has_method(&"sync_modal_input_state"):
			lv.call(&"sync_modal_input_state", false)
		return {"ok": true}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd choose:1357")
	last = act(lv, id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd choose:1358")
	_said = String(last.get("text", ""))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd choose:1359")
	if _card != null and is_instance_valid(_card) and not _ctx.is_empty():
		_present(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd choose:1361")
	return last


## His word, his work or his vote: what it does to the matter and to the world. {ok, why, text}
func act(lv: Node, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd act:1367")
	var s := id.get_slice(":", 1)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd act:1368")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd act:1369")
	if String(_ctx.get("kind", "")) == "event" or id.begins_with("event:"):
		return _act_event(lv, t, id.trim_prefix("event:"))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd act:1371")
	if id.begins_with("act:"):
		return _act_rank(lv, t, String(t.cur.get("id", "")), id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd act:1373")
	if t.cur.is_empty() or not (s in TownMatters.sides(String(t.cur["id"]))):
		return {"ok": false, "why": "none"}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd act:1375")
	var who := String((TownMatters.matter(String(t.cur["id"]))[s] as Dictionary)["name"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd act:1376")
	match id.get_slice(":", 0):
		"side":
			var strength := clampi(_rank(lv), 0, 2)
			var r := t.side(slot, s, strength)
			if not bool(r["ok"]):
				return r
			_sway(lv, s, int(((TownMatters.data()["rules"] as Dictionary)["sway"]["word"] as Array)[strength]))
			log.append({"day": t.day, "what": "side", "id": String(t.cur["id"]), "side": s})
			return {"ok": true, "text": TownMatters.word("side_said", {"who": who})}
		"work":
			return _work(lv, t, s)
		"lobby":
			var cid := id.get_slice(":", 2).to_int()
			if not acts(lv, String(t.cur["id"]), true).any(func(a: Dictionary) -> bool: return String(a["id"]) == id):
				return {"ok": false, "why": "rank"}
			var lr := ValleyCouncil.of(_session(lv)).lobby(slot, String(t.cur["motion"]), cid, s == "b")
			if bool(lr.get("ok", false)):
				t.acted(slot, s)
				log.append({"day": t.day, "what": "act", "id": String(t.cur["id"]), "side": s, "do": "lobby"})
			return lr
		"vote":
			if not _may_vote(lv):
				return {"ok": false, "why": "rank"}
			var v := ValleyCouncil.of(_session(lv)).vote(slot, String(t.cur["motion"]), "aye" if s == "a" else "nay")
			return {"ok": bool(v.get("ok", false)), "text": TownMatters.word("voted", {"who": who}) if bool(v.get("ok", false)) else String(v.get("text", ""))}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd act:1401")
	return {"ok": false, "why": "none"}


## A word with one of the two in a great event, or what his rank lets him do about it.
func _act_event(lv: Node, t: TownMatters, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if t.ev.is_empty():
		return {"ok": false, "why": "none"}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1408")
	if id.begins_with("act:"):
		return _act_rank(lv, t, String(t.ev["id"]), id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1410")
	var s := id.get_slice(":", 1)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1411")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1412")
	if not id.begins_with("side:") or not t.side_event(slot, s):
		return {"ok": false, "why": "said"}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1414")
	var m := TownMatters.matter(String(t.ev["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1415")
	var by: Dictionary = (TownMatters.data()["rules"] as Dictionary)["regard"]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1416")
	regard(lv, slot, String((m[s] as Dictionary)["key"]), int(by["event"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1417")
	regard(lv, slot, String((m[TownMatters.other(s)] as Dictionary)["key"]), int(by["event_against"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1418")
	log.append({"day": t.day, "what": "event side", "id": String(t.ev["id"]), "side": s})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_event:1419")
	return {"ok": true, "text": TownMatters.word("event_said", {"who": (m[s] as Dictionary)["name"]})}


## One of `acts`: done through the desk it belongs to; when it is done it counts for its side.
func _act_rank(lv: Node, t: TownMatters, id: String, act_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var row: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1425")
	for a: Dictionary in acts(lv, id, _hearing) if id != "" else []:
		if String(a["id"]) == act_id and bool(a["enabled"]):
			row = a
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1428")
	if row.is_empty():
		return {"ok": false, "why": "none"}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1430")
	var ses := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1431")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1432")
	var a: Dictionary = (TownMatters.matter(id)["acts"] as Array)[act_id.get_slice(":", 1).to_int()]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1433")
	var side := String(row["side"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1434")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1435")
	var out := {"ok": false, "text": ""}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1436")
	match String(row["do"]).get_slice(":", 0):
		"decree", "terms":
			var res := ses.directive_desk().issue(slot, String(row["arg"]))
			out = {"ok": bool(res.get("ok", false)), "text": String(res.get("text", res.get("reason_text", "")))}
		"plot":
			var pr := ses.plot_desk().issue(slot, String(row["arg"]))
			out = {"ok": bool(pr.get("ok", false)), "text": String(pr.get("notice_text", pr.get("text", pr.get("reason_text", ""))))}
		"watch_shift":
			var wr := ValleyRankVerbs.of(ses).perform("watch_shift", slot)
			out = {"ok": bool(wr.get("ok", false)), "text": String(wr.get("detail", wr.get("reason_text", "")))}
		"pay":
			if ValleyManor.of(ses).purse_move(slot, -int(a["cost"])):
				ses.deeds.record(slot, &"Gift", {"victim_key": String((TownMatters.matter(id)[side] as Dictionary)["key"]), "pos": body.global_position, "observers": _eyes(lv), "magnitude": 0.5,
					"coin": int(a["cost"]), "subkind": "matter"})  # theme-lint: ok (ValleyDeeds.record option key)
				out = {"ok": true, "text": String(a["text"])}
		"give":
			ses.deeds.deliver_grain(slot, body.global_position, _eyes(lv), int(a["grain"]))
			out = {"ok": true, "text": String(a["text"])}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1454")
	if bool(out["ok"]):
		if TownMatters.is_event(id):
			if not t.ev.is_empty():
				t.ev["worked"][str(slot)] = side
		else:
			t.acted(slot, side)
		log.append({"day": t.day, "what": "act", "id": id, "side": side, "do": String(row["do"])})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _act_rank:1461")
	return out


static func _eyes(lv: Node) -> Array:
	var zzt := Time.get_ticks_usec()
	var dp: Variant = lv.get(&"deeds_presenter")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _eyes:1466")
	return (dp as ValleyDeedsPresenter).observers() if dp is ValleyDeedsPresenter and is_instance_valid(dp) else []


## A matter of the council's: what was said for or against moves the councillors, within the ledger's bounds.
static func _sway(lv: Node, s: String, by: int) -> void:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _sway:1472")
	var c := ValleyCouncil.of(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _sway:1473")
	if c != null and String(t.cur.get("motion", "")) != "":
		c.ledger().petition(c.town_faction(), String(t.cur["motion"]), by if s == "a" else -by)


func _work(lv: Node, t: TownMatters, s: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var why := work_refused(lv, s)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1479")
	if why != "":
		return {"ok": false, "why": why, "text": TownMatters.word("why_" + why)}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1481")
	var ses := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1482")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1483")
	var id := String(t.cur["id"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1484")
	var m := TownMatters.matter(id)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1485")
	var w: Dictionary = (m["work"] as Dictionary)[s]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1486")
	var text := String(w["text"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1487")
	if String(w["do"]) == "names":
		t.take_task(slot, s)
		log.append({"day": t.day, "what": "paper", "id": id, "side": s})
		return {"ok": true, "text": text}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1491")
	var money := int(w.get("pay", 0)) - int(w.get("cost", 0))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1492")
	var body := lv.get(&"player_actor") as Node3D
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1493")
	var eyes := _eyes(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1494")
	var to := String((m[s] as Dictionary)["key"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1495")
	var opts := {"victim_key": to, "pos": body.global_position, "observers": eyes, "magnitude": 0.7, "coin": absi(money), "subkind": "matter"}  # theme-lint: ok (ValleyDeeds.record option key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1496")
	match String(w["do"]):
		"give_grain":
			ses.deeds.deliver_grain(slot, body.global_position, eyes, int(w["grain"]))
		"buy_grain":
			if not ValleyManor.of(ses).purse_move(slot, money):
				return {"ok": false, "why": "cost", "text": TownMatters.word("why_cost")}
			ses.deeds._pack_adjust(slot, 0, int(w["grain"]), String(w["label"]), text)
			ses.deeds.record(slot, &"Trade", opts)
		"witness":                                   # what he saw is evidence the wanted board takes (VillainRoll.act "expose")
			VillainRoll.of(ses).add_evidence(slot, String((t.cur["args"] as Dictionary)["vid"]))
			ses.deeds.record(slot, &"Inform", opts)
		"party":                                     # as at a hold: paying the claimant's people feeds them, and is a bribe
			if not ValleyManor.of(ses).purse_move(slot, money):
				return {"ok": false, "why": "cost", "text": TownMatters.word("why_cost")}
			VillainRoll.of(ses).act(slot, String((t.cur["args"] as Dictionary)["vid"]), "pay")
			var vv := ValleyLife.of(lv).provider(VILLAINS) as ValleyVillains
			if vv != null:
				vv._deed(lv, ValleyVillains.DK_BRIBE, int((t.cur["args"] as Dictionary)["person"]))
		_:
			if not ValleyManor.of(ses).purse_move(slot, money):
				return {"ok": false, "why": "cost", "text": TownMatters.word("why_cost")}
			if String(w["do"]) == "lie":
				opts["victim_key"] = String((m[TownMatters.other(s)] as Dictionary)["key"])
			var rec := ses.deeds.record(slot, {"lie": &"Lie", "pay_in": &"Gift"}.get(String(w["do"]), &"Trade"), opts)
			t.note_deed(slot, int(rec.get("event", 0)))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1521")
	t.work(slot, s)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1522")
	log.append({"day": t.day, "what": "work", "id": id, "side": s})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _work:1523")
	return {"ok": true, "text": text}


# ------------------------------------------------------------------ in a resident's own talk

static func _of_talk(talk: Object) -> ValleyMatters:
	var zzt := Time.get_ticks_usec()
	var host: Node = talk.get(&"host") as Node if talk != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _of_talk:1530")
	var vl := ValleyLife.of(host) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _of_talk:1531")
	return vl.provider(NAME) as ValleyMatters if vl != null else null


## ValleyTalk._decorate: a word about a matter a week old; for the two of one that he has heard, "what is it between you";
## for the rest, who is at odds and whom they hold with, and the paper he carries.
static func talk_decorate(talk: Object, out: Dictionary, npc: int, opening: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm := _of_talk(talk)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1538")
	if vm == null or bool(out.get("closed", false)):
		return out
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1540")
	var lv := talk.get(&"host") as Node
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1541")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1542")
	var key := String(talk.get(&"talking_key"))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1543")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1544")
	if t == null or key == "":
		return out
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1546")
	if opening and not OneVoice.spoken(out):
		var al := t.after_line(slot, key)
		if not al.is_empty():
			t.told(slot, int(al["row"]), String(al["side"]))
			var lines: Array = out.get("lines", [])
			lines.append({"who": npc, "text": String(al["text"]), "kind": "matters"})
			out["lines"] = lines
			vm.log.append({"day": t.day, "what": "after", "id": String(al["id"]), "yours": bool(al["yours"])})
		elif not t.cur.is_empty() and not vm._folk_said.has(_folk_key(t, key)) and TownMatters.side_of(String(t.cur["id"]), key) == "":
			var nth: int = vm._folk_said.size() + t.count      # not the same words from two mouths running
			vm._folk_said[_folk_key(t, key)] = true
			t.cur["told"] = true
			var says: Array = (TownMatters.data()["words"] as Dictionary)["folk_open3" if TownMatters.sides(String(t.cur["id"])).size() == 3 else "folk_open"]
			var ls: Array = out.get("lines", [])
			ls.append({"who": npc, "text": String(says[posmod(nth, says.size())]).format(_folk_args(t, key)), "kind": "matters"})
			out["lines"] = ls
			vm.log.append({"day": t.day, "what": "folk", "id": String(t.cur["id"]), "key": key})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1563")
	if String(out.get("outcome", "")) != "matters":      # what he may answer to an answer of ours stands already (talk_choice)
		out["menu"] = _with_rows(lv, out.get("menu", []), key, false)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_decorate:1565")
	return out


var _folk_said: Dictionary = {}          # who has brought up which matter to him (once each)


static func _folk_key(t: TownMatters, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s:%d:%s" % [String(t.cur["id"]), int(t.cur["began"]), key]


static func _folk_args(t: TownMatters, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var args := names(String(t.cur["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _folk_args:1577")
	args["Title"] = _cap(String(args["title"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _folk_args:1578")
	args["who"] = String((TownMatters.matter(String(t.cur["id"]))[t.holds_with(key)] as Dictionary)["name"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _folk_args:1579")
	args["when"] = when_text(t)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _folk_args:1580")
	return args


## A word in passing about the matter that is on, for the residents' own barks ("" when none is on or it is too long).
static func town_bark(lv: Node, key: String, max_chars: int) -> String:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd town_bark:1586")
	if t != null and not t.after_line(_slot(lv), key).is_empty():
		var call := TownMatters.word("after_bark")
		return call if call.length() <= max_chars else ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd town_bark:1589")
	if t == null or t.cur.is_empty() or TownMatters.sides(String(t.cur["id"])).size() == 3 or TownMatters.side_of(String(t.cur["id"]), key) != "" or posmod(t.day + key.hash(), 3) != 0:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd town_bark:1591")
	var says: Array = (TownMatters.data()["words"] as Dictionary)["folk_barks"]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd town_bark:1592")
	var out := String(says[posmod(key.hash() + t.day, says.size())]).format(_folk_args(t, key))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd town_bark:1593")
	return out if out.length() <= max_chars else ""


static func _with_rows(lv: Node, menu_in: Array, key: String, about: bool) -> Array:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1598")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1599")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1600")
	var es := TownMatters.side_of(String(t.ev["id"]), key) if not t.ev.is_empty() else ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1601")
	if es != "":                                     # one of the two who had the great event out
		if not about:
			rows.append({"id": PREFIX + "event", "label": TownMatters.word("event_row", {"title": TownMatters.matter(String(t.ev["id"]))["title"]})})
		elif not (t.ev["said"] as Dictionary).has(str(slot)):
			rows.append({"id": PREFIX + "event:side:" + es, "label": TownMatters.word("side_row_event")})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1606")
	var cl := claimant(_session(lv))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1607")
	if not cl.is_empty() and (t.cur.is_empty() or String(t.cur["id"]) != "usurper") and not about:      # the wanted board has it: whoever is asked knows it
		rows.append({"id": PREFIX + "claim", "label": TownMatters.word("claim_row", cl)})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1609")
	if not t.cur.is_empty():
		var m := TownMatters.matter(String(t.cur["id"]))
		for s: String in TownMatters.sides(String(t.cur["id"])):
			if String((m[s] as Dictionary)["key"]) != key:
				continue
			if not about:
				var rest: Array[String] = []
				for x: String in TownMatters.sides(String(t.cur["id"])):
					if x != s:
						rest.append(String((m[x] as Dictionary)["name"]))
				rows.append({"id": PREFIX + "about", "label": word3("about_row", String(t.cur["id"]), {"other": rest[0], "third": rest.back()})})
				continue
			if not (t.cur["said"] as Dictionary).has(str(slot)):
				rows.append({"id": PREFIX + "side:" + s, "label": TownMatters.word("side_row")})
			if work_refused(lv, s) == "":
				rows.append({"id": PREFIX + "work:" + s, "label": String(((m["work"] as Dictionary)[s] as Dictionary)["label"]).format(t.cur.get("args", {}))})
		if TownMatters.side_of(String(t.cur["id"]), key) == "" and not about:
			rows.append({"id": PREFIX + "folk", "label": word3("folk_row", String(t.cur["id"]))})
		var task := t.task_of(slot)
		if task != "" and not (t.cur["worked"] as Dictionary).has(str(slot)) and not (key in t.names_on(slot)) and not (key in t.asked(slot)) \
				and TownMatters.side_of(String(t.cur["id"]), key) == "":
			rows.append({"id": PREFIX + "name", "label": TownMatters.word("names_row", {"who": (m[task] as Dictionary)["name"]})})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1631")
	if rows.is_empty():
		return menu_in
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1633")
	var menu := menu_in.filter(func(r: Dictionary) -> bool: return not String(r.get("id", "")).begins_with(PREFIX))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1634")
	var at := 0 if about or menu.is_empty() or String((menu[0] as Dictionary).get("id", "")) != "topic:rumours" else 1      # what the town is at stands among the first: it has a number
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1635")
	for k in rows.size():
		menu.insert(at + k, rows[k])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _with_rows:1637")
	return menu


## ValleyTalk._scene_choice: the rows above. {} when it is not ours.
static func talk_choice(talk: Object, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vm := _of_talk(talk)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1643")
	if vm == null or not choice.begins_with(PREFIX):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1645")
	var lv := talk.get(&"host") as Node
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1646")
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1647")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1648")
	var key := String(talk.get(&"talking_key"))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1649")
	var svc: Object = talk.call(&"_service")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1650")
	var npc := int(talk.get(&"talking"))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1651")
	var pid := int(talk.call(&"_player_person"))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1652")
	var what := choice.trim_prefix(PREFIX)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1653")
	var elsewhere := what == "claim" or what.begins_with("event")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1654")
	if (t.cur.is_empty() and not elsewhere) or (t.ev.is_empty() and what.begins_with("event")) or svc == null or npc == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1656")
	var m := TownMatters.matter(String(t.cur["id"])) if not elsewhere else {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1657")
	var tell := String(m.get("about", "")).format(t.cur.get("args", {}))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1658")
	var text := ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1659")
	var more: Array[String] = []             # what is said after it, a line of its own each
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1660")
	if what == "claim":
		text = claim_text(lv, key)
		vm.log.append({"day": t.day, "what": "claim", "key": key})
	elif what == "event":
		text = String(TownMatters.matter(String(t.ev["id"]))["about"]).format(t.ev.get("args", {}))
	elif what == "about":
		more = vm._about(lv, t, key, tell)
		text = more.pop_front()
	elif what == "folk":
		more = vm._folk(lv, t, key, tell)
		text = more.pop_front()
	elif what == "name":
		text = vm.ask_name(lv, key)
	else:
		text = String(vm.act(lv, what).get("text", "")).replace("\"", "")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1675")
	var c: Dictionary = DialogueContext.build(talk.call(&"_store"), npc, pid, svc.call(&"memory", pid), svc.call(&"overrides_for", pid))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1676")
	var sess: Dictionary = (svc.get(&"sessions") as Dictionary).get("%d:%d" % [pid, npc], {})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd talk_choice:1677")
	return {"npc": npc, "player": pid, "speaker": talk.call(&"_giver_name", npc), "lines": ([text] + more).map(func(x: String) -> Dictionary: return {"who": npc, "text": x, "kind": "matters"}),
		"menu": _with_rows(lv, svc.call(&"_menu", pid, npc, c, sess), key, what != "name"), "closed": false, "outcome": "matters"}


var _asked_of: Dictionary = {}           # who has been asked how often about which matter: the second answer goes further


## The how-manieth time `key` is asked about the matter that is on (0 the first).
func _nth(t: TownMatters, key: String) -> int:
	var zzt := Time.get_ticks_usec()
	var k := _folk_key(t, key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _nth:1687")
	_asked_of[k] = int(_asked_of.get(k, -1)) + 1
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _nth:1688")
	return int(_asked_of[k])


## One of the matter's own is asked about it: the first time what it is, the day, and what he can do for them (the paper is
## theirs to give); after that how it stands, who would sign, and where he may be heard.
func _about(lv: Node, t: TownMatters, key: String, tell: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var s := TownMatters.side_of(String(t.cur["id"]), key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1695")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1696")
	var why := t.work_why(slot, s)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1697")
	var w: Dictionary = (TownMatters.matter(String(t.cur["id"]))["work"] as Dictionary)[s]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1698")
	var paper := String(w["do"]) == "names"
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1699")
	var on := t.task_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1700")
	var hand := ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1701")
	if why == "done":
		hand = TownMatters.word("self_done")
	elif why == "other":
		hand = TownMatters.word("self_other")
	elif on == s:
		hand = TownMatters.word("self_carrying")
	else:
		hand = TownMatters.word("self_paper" if paper else "self_work", {"need": int(w.get("need", 3))})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1709")
	if _nth(t, key) == 0:
		return [tell + " " + when_text(t), hand]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1711")
	var out := _further(lv, t, key, s, paper and why == "")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1712")
	out.append(hand)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _about:1713")
	return out


## Anybody else is asked: the first time what it is, whom he holds with, and where the paper is or what that one needs; after
## that what is to be had of the other, how it stands and who would sign.
func _folk(lv: Node, t: TownMatters, key: String, tell: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var mine := t.holds_with(key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _folk:1720")
	if _nth(t, key) == 0:
		return [tell + " " + TownMatters.word("folk_holds", _folk_args(t, key)), _where(t, mine)]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _folk:1722")
	var out := _further(lv, t, key, t.task_of(_slot(lv)) if t.task_of(_slot(lv)) != "" else mine, true)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _folk:1723")
	for s: String in TownMatters.sides(String(t.cur["id"])):
		if s != mine:
			out.append(_where(t, s))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _folk:1726")
	return out


## Who has the paper of side `s`, or that a hand is wanted there, and what he can do with it.
static func _where(t: TownMatters, s: String) -> String:
	var zzt := Time.get_ticks_usec()
	var m := TownMatters.matter(String(t.cur["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _where:1732")
	var w: Dictionary = (m["work"] as Dictionary)[s]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _where:1733")
	return TownMatters.word("where_paper" if String(w["do"]) == "names" else "where_work", {"who": (m[s] as Dictionary)["name"], "need": int(w.get("need", 3))})


## How it stands now, who would sign for `s` (three who are about today), and where he may be heard before it is settled.
func _further(lv: Node, t: TownMatters, key: String, s: String, names_too: bool) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var m := TownMatters.matter(String(t.cur["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1739")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1740")
	var stands := leans(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1741")
	out.append((stands + " " + when_text(t)).strip_edges())
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1742")
	var sign: PackedStringArray = []
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1743")
	var res := _res(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1744")
	if names_too and res != null and String(((m["work"] as Dictionary)[s] as Dictionary)["do"]) == "names":
		for a: ValleyResidents.Agent in res.agents:
			if sign.size() < 3 and a.speaker != "" and a.age != "child" and a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.key != key \
					and not (a.speaker in sign) and t.would_sign(a.key, s) and not (a.key in t.names_on(_slot(lv))) and not (a.key in t.asked(_slot(lv))):
				sign.append(a.speaker)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1749")
	if not sign.is_empty():
		var last := sign[sign.size() - 1]
		sign.remove_at(sign.size() - 1)
		out.append(TownMatters.word("would_sign", {"names": last if sign.is_empty() else TownMatters.word("and", {"some": ", ".join(sign), "last": last}), "who": (m[s] as Dictionary)["name"]}))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1753")
	if m.has("hearing"):
		out.append(TownMatters.word("where_heard"))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd _further:1755")
	return out


## The row on a stall's card that opens its keeper's own talk: a keeper who is a side of what the town is at now, or who may
## be asked for a name on the paper he carries. {} for any other.
static func stall_row(lv: Node, key: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd stall_row:1762")
	if t == null or key == "" or AwayTown.is_away(_session(lv)):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_matters.gd stall_row:1764")
	var on := not t.cur.is_empty() and TownMatters.side_of(String(t.cur["id"]), key) != ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd stall_row:1765")
	on = on or (not t.ev.is_empty() and TownMatters.side_of(String(t.ev["id"]), key) != "")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd stall_row:1766")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd stall_row:1767")
	on = on or (t.task_of(slot) != "" and not (t.cur["worked"] as Dictionary).has(str(slot)) and not (key in t.names_on(slot)) and not (key in t.asked(slot)))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd stall_row:1768")
	var res := _res(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd stall_row:1769")
	var a := res.agent(key) if res != null else null
	zzt = LoadTrace.zz(zzt, "valley_matters.gd stall_row:1770")
	return _choice("talk", TownMatters.word("stall_talk", {"who": a.speaker}), TownMatters.word("stall_talk_hint")) if on and a != null else {}


## What `key` says of the claimant on the wanted board: he would welcome it or he fears it, the same as long as it lasts.
static func claim_text(lv: Node, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claim_text:1776")
	var cl := claimant(s)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claim_text:1777")
	if cl.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claim_text:1779")
	var own := TownMatters.side_of("usurper", key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claim_text:1780")
	var k := RealmRng.hash_string("claim:" + key) & 0x7fffffff
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claim_text:1781")
	var welcome := own == "a" if own != "" else RealmRng.draw_chance(s.world_seed, k, RealmRng.STREAM_QST_COMPLICATION, int(cl["person"]) & 0x7fffffff, 3, 0.4)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claim_text:1782")
	var ws: Array = (TownMatters.data()["words"] as Dictionary)["claim_welcome" if welcome else "claim_fear"]
	zzt = LoadTrace.zz(zzt, "valley_matters.gd claim_text:1783")
	return String(ws[RealmRng.draw_int_range(s.world_seed, k, RealmRng.STREAM_QST_COMPLICATION, int(cl["person"]) & 0x7fffffff, 4, 0, ws.size() - 1)]).format(cl)


## `key` is asked for his name on the paper; the answer in words. The last name needed is the work done.
func ask_name(lv: Node, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := _tm(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1789")
	var slot := _slot(lv)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1790")
	var s := t.task_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1791")
	if s == "":
		return ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1793")
	var m := TownMatters.matter(String(t.cur["id"]))
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1794")
	var who := String((m[s] as Dictionary)["name"])
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1795")
	if not t.would_sign(key, s):
		t.refuse_name(slot, key)
		return TownMatters.word("names_no")
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1798")
	var r := t.add_name(slot, key)
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1799")
	if not bool(r["ok"]):
		return ""
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1801")
	log.append({"day": t.day, "what": "name", "id": String(t.cur["id"]), "n": int(r["n"])})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1802")
	var out := TownMatters.word("names_yes", {"who": who}) + " "
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1803")
	if bool(r["full"]):
		_sway(lv, s, int((TownMatters.data()["rules"] as Dictionary)["sway"]["work"]))
		log.append({"day": t.day, "what": "work", "id": String(t.cur["id"]), "side": s})
		return out + TownMatters.word("names_full", {"who": who})
	zzt = LoadTrace.zz(zzt, "valley_matters.gd ask_name:1807")
	return out + TownMatters.word("names_count", {"n": r["n"], "need": r["need"], "who": who})


## Tests: what the pair is doing now.
func state() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"phase": _phase, "hearing": _hearing, "spot": _spot, "event": _of_ev, "runner": _run.key if _run != null else "", "called": _run_called, "why": _why}
