class_name ValleyCouncil
extends RefCounted
## B2 cloud X factions: the realm's hall and council as a life the player lives in the walked valley
## (docs/cloud/x/factions.md; words and numbers in data/progression/faction_hall.json). The model is FactionLedger
## (ranks, motions, councillors, votes); this is the town's side of it:
##   ask_rank      joining and promotion granted at the hall: the ledger's ladder (standing, trust, good deeds, and
##                 infamy for a lawful realm) with the reason spoken when refused, an oath and dues from the one purse.
##   propose / lobby / vote   FactionLedger.propose_motion (an Elder's), lobby_councillor (once a councillor a motion),
##                 cast_player_vote (a Councillor's).
##   the sitting   on the living clock (LivingClock.day_rolled), every sits_every_days days, resolve_council_vote runs
##                 for every open motion; the outcome is a crier line (outcomes, read by the hall's provider) and a
##                 proclamation on the notice board.
##   the evening   the council sits in its chamber (TownCouncilHall) the evening before that day turns: a vote taken there
##                 (sit_tonight) is that sitting, the day's turn takes whatever nobody heard. Whoever stands in the chamber
##                 may speak once a motion (speak), which wins a bounded number of votes; the town's own business
##                 (next_item) is put only before somebody from outside the council (open_sitting).
##   effects       two motions change the town, bounded and reversible: lower_tariff (buy-price relief at the home
##                 market, ValleySurfaces.policy_buy_relief_bp) and fund_watch (the watch's paid shift pays more,
##                 ValleyRankVerbs). Each starts at its peak and falls linearly to nothing over its days (the mean
##                 is no policy at all), then lapses (FactionLedger.lapse_policy) so it can be asked for again.
##   the door      the members' rooms behind the hall's door: rank door_min_rank, standing that holds that rank, and
##                 infamy the realm allows; refused with the reason.
## A GameSession subsystem ("faction_council", PROG, mixed): shared = the effects, the outcomes, the last day seen;
## per slot = whom the slot has lobbied on which motion, dues paid. Per player slot; no singletons; no RNG (the vote's
## noise is the ledger's own counter-based draw).

const SUB_NAME := "faction_council"
const SCHEMA_VERSION := 1
const DATA_PATH := "progression/faction_hall.json"
const TICKS_PER_DAY := 1440
const BP := 10000

static var _data: Dictionary = {}

var _session_ref: WeakRef = null
var last_day_seen := -1
var effects: Dictionary = {}         # motion_kind -> {faction_id, motion_id, title, enacted_day, peak_bp, days}
var outcomes: Array = []             # newest last: {seq, day, kind, faction_id, motion_id, motion_kind, title, passed, ayes, nays, text}
var outcome_seq := 0
var sittings := 0
var sat_for := 0                     # the sitting day whose council has sat already, the evening before
var _slots: Dictionary = {}          # slot -> {lobbied: {motion_id: [councillor ids]}, dues_paid, spoken: {motion_id: {side, sway: {councillor id: moved}}}}
var _clock_ref: WeakRef = null


# ------------------------------------------------------------------ registry

static func register(p_session: Object) -> ValleyCouncil:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is ValleyCouncil:
		(cur as ValleyCouncil)._session_ref = weakref(p_session)
		return cur as ValleyCouncil
	var c := ValleyCouncil.new()
	c._session_ref = weakref(p_session)
	gs.register_subsystem(SUB_NAME, c)
	return c


static func of(p_session: Object) -> ValleyCouncil:
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	if gs == null:
		return null
	var cur: Object = gs.get_subsystem(SUB_NAME)
	if cur is ValleyCouncil:
		return cur as ValleyCouncil
	return register(p_session)


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = (raw as Dictionary) if raw is Dictionary else {"words": {}, "council": {"motions": {}}}
	return _data


static func word(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, key)), args)


static func council_cfg() -> Dictionary:
	return data().get("council", {}) as Dictionary


static func motion_cfg(kind: String) -> Dictionary:
	return (council_cfg().get("motions", {}) as Dictionary).get(kind, {}) as Dictionary


## The motions the hall offers (those with a real effect in town), in a fixed order.
static func wired_motions() -> Array[String]:
	var out: Array[String] = []
	for k: Variant in (council_cfg().get("motions", {}) as Dictionary).keys():
		if FactionLedger.MOTION_CATALOG.has(String(k)):
			out.append(String(k))
	out.sort()
	return out


## What `kind` does in this town, in the data's words (the ledger's own summary when the data has none).
func motion_summary(kind: String) -> String:
	var sm := String(motion_cfg(kind).get("summary", ""))
	if sm == "":
		return String((FactionLedger.MOTION_CATALOG.get(kind, {}) as Dictionary).get("policy_summary", ""))
	return sm.format({"place": place_name()})


static func sits_every() -> int:
	return maxi(1, int(council_cfg().get("sits_every_days", 7)))


func session() -> Object:
	return _session_ref.get_ref() if _session_ref != null else null


func ledger() -> FactionLedger:
	var s := session()
	var prog: Variant = s.get(&"progression") if s != null else null
	return (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null


func rank_verbs() -> ValleyRankVerbs:
	return ValleyRankVerbs.of(session())


func now_tick() -> int:
	var s := session()
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


func today() -> int:
	return now_tick() / TICKS_PER_DAY


## Days until the council's next vote (1..sits_every; more once it has sat the evening before): on the day it says 1 the
## council sits in the evening.
func sits_in_days() -> int:
	return next_sitting_day() - today()


func next_sitting_day() -> int:
	var e := sits_every()
	var n := today() + e - posmod(today(), e)
	return n + e if sat_for >= n else n


## When it next sits, as people say it.
func sits_when() -> String:
	var n := sits_in_days() - 1
	var from := int(TownCouncilHall.cfg().get("from_hour", 17))
	return word("sits_today" if n == 0 else ("sits_tomorrow" if n == 1 else "sits_in"), {"days": n, "hour": from})


func place_name() -> String:
	var s := session()
	return String(s.call(&"settlement_name")) if s != null and s.has_method(&"settlement_name") else "the town"


## The ledger faction of the realm holding the slot's place ("" when none).
func home(slot: int) -> String:
	var rv := rank_verbs()
	return rv.home_faction(slot) if rv != null else ""


func realm_name(fid: String) -> String:
	var rv := rank_verbs()
	return rv.realm_name(fid) if rv != null else "the realm"


## The realm that holds the session's own market town ("" when none).
func town_faction() -> String:
	var fl := ledger()
	var s := session()
	if fl == null or s == null:
		return ""
	var sid := int(s.get(&"active_settlement_id"))
	if fl.settlements.has(sid):
		var fid := String((fl.settlements[sid] as Dictionary).get("controlling_faction", ""))
		return fid if fl.factions.has(fid) else ""
	return ""


func _st(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {"lobbied": {}, "dues_paid": 0, "spoken": {}}
	return _slots[slot]


static func rank_label(idx: int) -> String:
	return RankPrivileges.rank_label(idx)


# ------------------------------------------------------------------ the purse

func coin_of(slot: int) -> int:
	var s := session()
	var surf: Variant = s.get(&"surfaces") if s != null else null
	if not (surf is ValleySurfaces) or not (surf as ValleySurfaces).has_player(slot):
		return 0
	var purse: Variant = s.get(&"purse")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	return (surf as ValleySurfaces).coin_of(slot)


func _charge(slot: int, cp: int) -> bool:
	if cp <= 0:
		return true
	var s := session()
	var surf: Variant = s.get(&"surfaces") if s != null else null
	if not (surf is ValleySurfaces) or not (surf as ValleySurfaces).has_player(slot) or coin_of(slot) < cp:
		return false
	(surf as ValleySurfaces).credit_coin(slot, -cp)
	var purse: Variant = s.get(&"purse")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	var deeds: Variant = s.get(&"deeds")
	if deeds is Object and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	return true


# ------------------------------------------------------------------ joining and promotion

static func dues_for(rank_index: int) -> int:
	return maxi(0, int(data().get("dues_cp_per_rank", 5))) * maxi(0, rank_index)


## Who put a motion before the council, as it is said to `slot`.
func sponsor_of(m: Dictionary, slot: int) -> String:
	var by := String(m.get("tabled_by", ""))
	return by if by != "" else word("sponsor_you" if int(m.get("sponsor_slot", -1)) == slot else "sponsor_other")


## What the slot's next rank asks and whether it is met: {ok, reason, text, next_index, need, have, dues}.
## reason: "" | standing | trust | deeds | infamy | dues | max | no_realm.
func rank_check(slot: int) -> Dictionary:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "" or not fl.has_slot(slot):
		return {"ok": false, "reason": "no_realm", "text": word("refused_off")}
	var r := fl.get_faction_rep(slot, fid)
	var cur := int(r.get("rank_index", 0))
	var realm := realm_name(fid)
	if cur >= FactionLedger.RANK_LADDER.size() - 1:
		return {"ok": false, "reason": "max", "text": word("refused_max"), "next_index": cur}
	var nx: Dictionary = FactionLedger.RANK_LADDER[cur + 1]
	var dues := dues_for(cur + 1)
	var out := {"ok": false, "next_index": cur + 1, "dues": dues}
	var fac: Dictionary = fl.factions[fid]
	var checks := [
		["standing", int(r.get("standing", 0)), int(nx["min_standing"]), "refused_standing"],
		["trust", int(r.get("trust", 0)), int(nx["min_trust"]), "refused_trust"],
		["deeds", int(r.get("positive_deeds", 0)), int(nx["min_deeds"]), "refused_deeds"],
	]
	for c: Array in checks:
		if int(c[1]) < int(c[2]):
			out.merge({"reason": c[0], "have": c[1], "need": c[2], "text": word(String(c[3]), {"realm": realm, "have": c[1], "need": c[2]})}, true)
			return out
	if bool(fac.get("lawful", false)) and int(r.get("infamy", 0)) > int(fac.get("max_infamy_for_rank", 1000)):
		var inf := int(r.get("infamy", 0))
		var mx := int(fac.get("max_infamy_for_rank", 1000))
		out.merge({"reason": "infamy", "have": inf, "need": mx, "text": word("refused_infamy", {"realm": realm, "have": inf, "need": mx})}, true)
		return out
	var purse := coin_of(slot)
	if purse < dues:
		out.merge({"reason": "dues", "have": purse, "need": dues, "text": word("refused_dues", {"have": purse, "need": dues})}, true)
		return out
	out["ok"] = true
	out["reason"] = ""
	out["text"] = ""
	return out


## Asks the hall for the next rank (joining from Outsider). One rank a visit; dues paid only when granted.
## {ok, joined, rank_index, rank_id, text, oath, reason}.
func ask_rank(slot: int) -> Dictionary:
	var c := rank_check(slot)
	if not bool(c.get("ok", false)):
		return {"ok": false, "reason": String(c.get("reason", "")), "text": String(c.get("text", ""))}
	var fl := ledger()
	var fid := home(slot)
	var before := int(fl.get_faction_rep(slot, fid).get("rank_index", 0))
	var pr := fl.promote_rank(slot, fid, false, now_tick())
	if not bool(pr.get("ok", false)):
		return {"ok": false, "reason": String(pr.get("error", "refused")), "text": word("refused_off")}
	var dues := int(c.get("dues", 0))
	if not _charge(slot, dues):
		dues = 0
	var st := _st(slot)
	st["dues_paid"] = int(st["dues_paid"]) + dues
	var idx := int(pr.get("rank_index", before))
	var realm := realm_name(fid)
	var joined := before == 0
	var text := word("joined" if joined else "promoted", {"realm": realm, "rank": rank_label(idx), "dues": dues})
	return {"ok": true, "joined": joined, "rank_index": idx, "rank_id": String(pr.get("rank_id", "")), "dues": dues,
		"text": text, "oath": word("oath", {"realm": realm}) if joined else ""}


# ------------------------------------------------------------------ the council

## The open motions before `fid`'s council, oldest first.
func open_motions(fid: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var fl := ledger()
	if fl == null or not fl.factions.has(fid):
		return out
	var ms: Dictionary = (fl.factions[fid] as Dictionary).get("motions", {})
	var keys := ms.keys()
	keys.sort()
	for k: Variant in keys:
		var m: Dictionary = ms[k]
		if String(m.get("status", "")) == "open":
			out.append(m.duplicate(true))
	return out


func _rank_refusal(slot: int, fid: String, verb_id: String, key: String) -> String:
	var fl := ledger()
	var r := fl.get_faction_rep(slot, fid)
	var need := int((FactionLedger.RANK_VERBS[verb_id] as Dictionary)["min_rank"])
	return word(key, {"need": rank_label(need), "realm": realm_name(fid), "have": rank_label(int(r.get("rank_index", 0)))})


## Why the council would not take `kind` from the slot now: {ok false, error, text}; {} when it would. This, and the two
## below, are the one rule for the deed and for its button in the hall (S12); the ledger is their gate.
func propose_refusal(slot: int, kind: String) -> Dictionary:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "" or not wired_motions().has(kind):
		return {"ok": false, "error": "not_offered", "text": word("refused_off")}
	var no := fl.motion_refusal(slot, fid, kind)
	if no.is_empty():
		return {}
	var err := String(no.get("error", ""))
	var text := ""
	match err:
		"rank_too_low", "standing_too_low":
			text = _rank_refusal(slot, fid, "sponsor_decree", "motion_refused")
		"duplicate_open_motion":
			text = word("motion_duplicate")
		"policy_already_enacted":
			text = word("motion_enacted")
		_:
			text = word("refused_off")
	return {"ok": false, "error": err, "text": text}


## Why the slot may put no motion at all: the first one's refusal when every one is refused; {} when one may be put.
func any_motion_refusal(slot: int) -> Dictionary:
	var first := {}
	for k: String in wired_motions():
		var no := propose_refusal(slot, k)
		if no.is_empty():
			return {}
		if first.is_empty():
			first = no
	return first


func lobby_refusal(slot: int, motion_id: String) -> Dictionary:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	var no := fl.lobby_refusal(slot, fid, motion_id)
	if no.is_empty():
		return {}
	var err := String(no.get("error", ""))
	return {"ok": false, "error": err, "text": _rank_refusal(slot, fid, "petition_council", "lobby_refused") if err in ["rank_too_low", "standing_too_low"] else word("lobby_none")}


func vote_refusal(slot: int, motion_id: String) -> Dictionary:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	var no := fl.vote_refusal(slot, fid, motion_id)
	if no.is_empty():
		return {}
	var err := String(no.get("error", ""))
	if err.begins_with("unauthorized"):
		return {"ok": false, "error": err, "text": _rank_refusal(slot, fid, "cast_council_vote", "vote_refused")}
	return {"ok": false, "error": err, "text": word("vote_again" if err == "duplicate_vote" else "lobby_none")}


## Puts `kind` before the council of the slot's realm (FactionLedger.propose_motion gates it: an Elder's verb).
func propose(slot: int, kind: String) -> Dictionary:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	if not wired_motions().has(kind):
		return {"ok": false, "error": "not_offered", "text": word("refused_off")}
	var no := propose_refusal(slot, kind)
	if not no.is_empty():
		return no
	var r := fl.propose_motion(slot, fid, kind)
	var title := String((r["motion"] as Dictionary).get("title", kind))
	return {"ok": true, "motion_id": String(r["motion_id"]), "text": word("motion_put", {"title": title, "when": sits_when()})}


## Whether an Elder could put `kind` before `fid`'s council now: it is neither before it nor in force.
func may_be_put(fid: String, kind: String) -> bool:
	var fl := ledger()
	if fl == null or not fl.factions.has(fid):
		return false
	for m: Dictionary in open_motions(fid):
		if String(m.get("motion_kind", m.get("kind", ""))) == kind:
			return false
	for ep: Variant in fl.get_enacted_policies(fid):
		if ep is Dictionary and String((ep as Dictionary).get("motion_kind", "")) == kind:
			return false
	return true


## The first councillor the slot has not yet spoken to about `motion_id` (Chronicle id), 0 when all have heard him.
func unheard_councillor(slot: int, motion_id: String) -> int:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "":
		return 0
	var done := lobbied(slot, motion_id)
	for c_v: Variant in (fl.factions[fid] as Dictionary).get("councillors", []):
		if not done.has(int((c_v as Dictionary).get("id", 0))):
			return int((c_v as Dictionary).get("id", 0))
	return 0


func lobbied(slot: int, motion_id: String) -> Array:
	return ((_st(slot)["lobbied"] as Dictionary).get(motion_id, []) as Array).duplicate()


## Lobbies one councillor on an open motion (once a councillor a motion; FactionLedger gates it: Sworn and up).
func lobby(slot: int, motion_id: String, councillor_id: int, against := false) -> Dictionary:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	var name := str(councillor_id)
	for c_v: Variant in (fl.factions[fid] as Dictionary).get("councillors", []):
		if int((c_v as Dictionary).get("id", 0)) == councillor_id:
			name = String((c_v as Dictionary).get("name", name))
	var done: Dictionary = _st(slot)["lobbied"]
	if (done.get(motion_id, []) as Array).has(councillor_id):
		return {"ok": false, "error": "already_lobbied", "text": word("lobby_again", {"name": name})}
	var no := lobby_refusal(slot, motion_id)
	if not no.is_empty():
		return no
	var r := fl.lobby_councillor(slot, fid, motion_id, councillor_id, "persuade", against)
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "text": word("lobby_none")}
	if not done.has(motion_id):
		done[motion_id] = []
	(done[motion_id] as Array).append(councillor_id)
	var m := fl.get_motion(fid, motion_id)
	return {"ok": true, "sway": int(r.get("sway_delta", 0)), "text": word("lobby_done", {"name": name, "title": String(m.get("title", "")),
		"sway": "%+d" % int(r.get("sway_delta", 0))})}


## A Councillor's ballot (FactionLedger.cast_player_vote gates it).
func vote(slot: int, motion_id: String, choice: String) -> Dictionary:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	var no := vote_refusal(slot, motion_id)
	if not no.is_empty():
		return no
	var r := fl.cast_player_vote(slot, fid, motion_id, choice)
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "text": word("lobby_none")}
	return {"ok": true, "text": word("vote_done", {"vote": word("vote_" + choice)})}


# ------------------------------------------------------------------ the door

## The members' rooms: rank door_min_rank, the standing that rank asks, infamy the realm allows.
## {ok, reason, text}; reason: "" | rank | standing | infamy | no_realm.
func door_check(slot: int) -> Dictionary:
	var fl := ledger()
	var fid := home(slot)
	if fl == null or fid == "" or not fl.has_slot(slot):
		return {"ok": false, "reason": "no_realm", "text": word("refused_off")}
	var r := fl.get_faction_rep(slot, fid)
	var need := int(data().get("door_min_rank", 2))
	var realm := realm_name(fid)
	var have := int(r.get("rank_index", 0))
	if have < need:
		return {"ok": false, "reason": "rank", "text": word("door_refused_rank", {"rank": rank_label(need), "realm": realm, "have": rank_label(have)})}
	var need_st := RankPrivileges.rank_min_standing(need)
	if int(r.get("standing", 0)) < need_st:
		return {"ok": false, "reason": "standing", "text": word("door_refused_standing", {"rank": rank_label(need), "realm": realm,
			"need": need_st, "have": int(r.get("standing", 0))})}
	var fac: Dictionary = fl.factions[fid]
	if bool(fac.get("lawful", false)) and int(r.get("infamy", 0)) > int(fac.get("max_infamy_for_rank", 1000)):
		return {"ok": false, "reason": "infamy", "text": word("door_refused_infamy", {"have": int(r.get("infamy", 0)),
			"need": int(fac.get("max_infamy_for_rank", 1000))})}
	return {"ok": true, "reason": "", "text": ""}


# ------------------------------------------------------------------ the clock

func bind_clock(clock: Object) -> void:
	if clock == null or not clock.has_signal(&"day_rolled"):
		return
	if not clock.is_connected(&"day_rolled", _on_day_rolled):
		clock.connect(&"day_rolled", _on_day_rolled)
	_clock_ref = weakref(clock)
	if last_day_seen < 0:
		last_day_seen = today()


func is_clock_bound() -> bool:
	return _clock_ref != null and _clock_ref.get_ref() != null


func _on_day_rolled(_day_start: int, _days: int) -> void:
	var s := session()
	if s == null or ValleyCouncil.of(s) != self:   # a load replaced this council: the new one sits now
		var clk: Object = _clock_ref.get_ref() if _clock_ref != null else null
		if clk != null and clk.is_connected(&"day_rolled", _on_day_rolled):
			clk.disconnect(&"day_rolled", _on_day_rolled)
		return
	on_day()


## The day's work: the council sits when a sitting day was crossed since the last day seen; effects fade and lapse.
## Returns {sat, outcomes (this day's), lapsed}.
func on_day() -> Dictionary:
	var d := today()
	var res := {"sat": false, "outcomes": [], "lapsed": []}
	if last_day_seen < 0:
		last_day_seen = d
	var e := sits_every()
	if floori(float(d) / e) > floori(float(last_day_seen) / e) and sat_for < floori(float(d) / e) * e:
		res["outcomes"] = sit()
		res["sat"] = true
	if d > last_day_seen and sits_in_days() == 1:
		_proclaim(word("notice_title"), word("notice", {"place": place_name(), "when": sits_when()}), "notice:%d" % d)
	last_day_seen = maxi(last_day_seen, d)
	res["lapsed"] = _fade(d)
	apply_effects()
	return res


## The council sits: every open motion of every council is resolved (FactionLedger.resolve_council_vote). Each
## outcome is told (outcomes, the notice board) and a passed wired motion takes effect.
func sit() -> Array:
	var fl := ledger()
	var out: Array = []
	if fl == null:
		return out
	sittings += 1
	var fkeys := fl.factions.keys()
	fkeys.sort()
	var d := today()
	for fk: Variant in fkeys:
		var fid := String(fk)
		for m: Dictionary in open_motions(fid):
			var spoke := _words_on(fid, String(m["motion_id"]))
			var r := fl.resolve_council_vote(fid, String(m["motion_id"]), now_tick())
			if not bool(r.get("ok", false)):
				continue
			var res: Dictionary = r["result"]
			var passed := bool(res.get("passed", false))
			var kind := String(res.get("motion_kind", ""))
			var title := String(res.get("title", kind))
			var verdict := word("verdict_passed" if passed else "verdict_failed")
			var text := word("crier", {"place": place_name(), "realm": realm_name(fid), "verdict": verdict, "title": title,
				"ayes": int(res.get("ayes", 0)), "nays": int(res.get("nays", 0)),
				"summary": motion_summary(kind) if passed else String(res.get("policy_summary", ""))})
			if passed and not motion_cfg(kind).is_empty():
				var mc := motion_cfg(kind)
				effects[kind] = {"faction_id": fid, "motion_id": String(m["motion_id"]), "title": title, "enacted_day": d,
					"peak_bp": clampi(int(mc.get("peak_bp", 0)), 0, BP), "days": maxi(1, int(mc.get("days", 28)))}
			var rec := _outcome("sitting", fid, String(m["motion_id"]), kind, title, text, d)
			rec["passed"] = passed
			rec["ayes"] = int(res.get("ayes", 0))
			rec["nays"] = int(res.get("nays", 0))
			rec["swung_by_player"] = bool(res.get("swung_by_player", false))
			rec["words"] = spoke
			rec["votes"] = (res.get("ballots", []) as Array).map(func(b: Dictionary) -> Array: return [("p:" if String(b["voter_kind"]) == "player" else "") + str(b["id"]), String(b["name"]), String(b["vote"])])
			_proclaim(word("proclamation_title", {"title": title, "verdict": verdict}), text, String(m["motion_id"]))
			out.append(rec.duplicate(true))
	return out


# ------------------------------------------------------------------ the evening in the chamber

## The council votes now, the evening before its day turns; that day's turn will not call it again. The outcomes.
func sit_tonight() -> Array:
	if sits_in_days() != 1:
		return []
	sat_for = next_sitting_day()
	var out := sit()
	apply_effects()
	return out


## The motion the town itself would bring to the next sitting ("" when a member's is before it, or all is in force).
func next_item() -> String:
	var fid := town_faction()
	var fl := ledger()
	if fid == "" or fl == null or not open_motions(fid).is_empty():
		return ""
	var in_force: Array = fl.get_enacted_policies(fid).map(func(p: Dictionary) -> String: return String(p["motion_kind"]))
	var can: Array = wired_motions().filter(func(k: String) -> bool: return not in_force.has(k) and effect_for(k, fid) == 0)      # nor what the chosen councillor's promise gives already
	return String(can[posmod(next_sitting_day() / sits_every(), can.size())]) if not can.is_empty() else ""


## Somebody has come to hear the sitting: with nothing of a member's before it the council takes up the town's own
## business. The open motions.
func open_sitting() -> Array[Dictionary]:
	var kind := next_item()
	if kind != "" and sits_in_days() == 1:
		ledger().table_motion(town_faction(), kind)
	return open_motions(town_faction())


## How the vote stands: {aye, nay, abstain: [ballots], ayes, nays, passed}, the members' own ballots counted.
func standing_vote(fid: String, motion_id: String, less: Dictionary = {}) -> Dictionary:
	var out := {"aye": [], "nay": [], "abstain": []}
	var n := {"aye": 0, "nay": 0, "abstain": 0}
	for b: Dictionary in ledger().council_ballots(fid, motion_id, less)["ballots"]:
		(out[b["vote"]] as Array).append(b)
		n[b["vote"]] = int(n[b["vote"]]) + 1
	for pv: Dictionary in (ledger().get_motion(fid, motion_id).get("player_votes", {}) as Dictionary).values():
		(out[pv["vote"]] as Array).append({"id": "p:%d" % int(pv["player_slot"]), "name": "", "vote": String(pv["vote"])})
		n[pv["vote"]] = int(n[pv["vote"]]) + int(pv["weight"])
	out.merge({"ayes": n["aye"], "nays": n["nay"], "passed": int(n["aye"]) > int(n["nay"])})
	return out


## The name a voter goes by to `slot`: a member of the council by his own, a player as "you" or another member.
static func voter_name(id: String, name: String, slot: int) -> String:
	return name if not id.begins_with("p:") else word("sponsor_you" if id == "p:%d" % slot else "sponsor_other")


func has_spoken(slot: int, motion_id: String) -> bool:
	return (_st(slot)["spoken"] as Dictionary).has(motion_id)


func spoken_side(slot: int, motion_id: String) -> String:
	return String(((_st(slot)["spoken"] as Dictionary).get(motion_id, {}) as Dictionary).get("side", ""))


## Whom the slot's word for ("aye") or against ("nay") would win: [{id, name, sway}], those least sure of their own mind
## first; at most `speech.votes` of them (`votes_member` for a sworn member), nobody further than `speech.reach` from it.
func would_win(slot: int, motion_id: String, side: String) -> Array:
	var fid := town_faction()
	var sp: Dictionary = TownCouncilHall.cfg().get("speech", {})
	var member := int(ledger().get_faction_rep(slot, fid).get("rank_index", 0)) >= int(sp.get("member_rank", 2))
	var most := int(sp.get("votes_member" if member else "votes", 1))
	var dir := 1.0 if side == "aye" else -1.0
	var near: Array = []
	for b: Dictionary in ledger().council_ballots(fid, motion_id)["ballots"]:
		var short := FactionLedger.VOTE_AT - float(b["score"]) * dir
		var sway := ceili(short + 0.01)
		if String(b["vote"]) == side or sway > int(sp.get("reach", 30)) or absf(float(b["lobby_sway"]) + sway * dir) > FactionLedger.SWAY_MAX:
			continue
		near.append({"id": int(b["id"]), "name": String(b["name"]), "sway": sway * int(dir)})
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absi(int(a["sway"])) < absi(int(b["sway"])) if absi(int(a["sway"])) != absi(int(b["sway"])) else int(a["id"]) < int(b["id"]))
	return near.slice(0, most)


## The slot has its say on an open motion, once: {ok, error, won: [names]}.
func speak(slot: int, motion_id: String, side: String) -> Dictionary:
	var fl := ledger()
	var fid := town_faction()
	if fl == null or not fl.has_slot(slot) or not (side in ["aye", "nay"]) or String(fl.get_motion(fid, motion_id).get("status", "")) != "open":
		return {"ok": false, "error": "not_before_it"}
	if has_spoken(slot, motion_id):
		return {"ok": false, "error": "spoken"}
	var won: Array = []
	var sway: Dictionary = {}
	for w: Dictionary in would_win(slot, motion_id, side):
		sway[str(int(w["id"]))] = fl.sway_councillor(fid, motion_id, int(w["id"]), int(w["sway"]))
		won.append(String(w["name"]))
	(_st(slot)["spoken"] as Dictionary)[motion_id] = {"side": side, "sway": sway}
	return {"ok": true, "won": won}


## What was said on a motion about to be voted on, and whether it counted: [{slot, side, won: [ids], counted}]. A word
## counted when the same vote without it goes the other way.
func _words_on(fid: String, motion_id: String) -> Array:
	var out: Array = []
	var slots := _slots.keys()
	slots.sort()
	for sl: Variant in slots:
		var sp: Dictionary = (_slots[sl]["spoken"] as Dictionary).get(motion_id, {})
		if not sp.is_empty():
			var with_it := standing_vote(fid, motion_id)
			out.append({"slot": int(sl), "side": String(sp["side"]), "won": (sp["sway"] as Dictionary).keys(),
				"counted": bool(with_it["passed"]) != bool(standing_vote(fid, motion_id, sp["sway"])["passed"])})
			(_slots[sl]["spoken"] as Dictionary).erase(motion_id)      # it is in the outcome now
	return out


## The outcomes of the last sitting, oldest first.
func last_outcomes() -> Array:
	var out: Array = []
	for i in range(outcomes.size() - 1, -1, -1):
		var o: Dictionary = outcomes[i]
		if String(o["kind"]) != "sitting" or String(o["faction_id"]) != town_faction() or (not out.is_empty() and int(o["day"]) != int(out[0]["day"])):
			continue
		out.push_front(o)
	return out


## A chosen councillor's promise (TownElection): the effect a passed motion of `kind` has, for `days`, but no enactment of the
## council's: a motion may still be put, and takes its place when it passes; what the council has in force is left as it is.
## False when there is nothing to do or no such motion.
func enact_pledge(kind: String, ref: String, days: int) -> bool:
	var fid := town_faction()
	var mc := motion_cfg(kind)
	if fid == "" or mc.is_empty() or (strength_bp(kind) > 0 and not bool((effects[kind] as Dictionary).get("pledge", false))):
		return false
	effects[kind] = {"faction_id": fid, "motion_id": ref, "title": String((FactionLedger.MOTION_CATALOG[kind] as Dictionary)["title"]),
		"enacted_day": today(), "peak_bp": clampi(int(mc.get("peak_bp", 0)), 0, BP), "days": maxi(1, days), "pledge": true}
	apply_effects()
	return true


func _outcome(kind: String, fid: String, motion_id: String, motion_kind: String, title: String, text: String, d: int) -> Dictionary:
	outcome_seq += 1
	var rec := {"seq": outcome_seq, "day": d, "kind": kind, "faction_id": fid, "motion_id": motion_id, "motion_kind": motion_kind,
		"title": title, "passed": false, "ayes": 0, "nays": 0, "text": text}
	outcomes.append(rec)
	var keep := maxi(1, int(council_cfg().get("outcomes_kept", 8)))
	while outcomes.size() > keep:
		outcomes.pop_front()
	return rec


func _proclaim(title: String, text: String, ref: String) -> void:
	var s := session()
	var bd: Variant = s.get(&"quest_board") if s != null else null
	if not (bd is Object) or bd == null:
		return
	var procs: Variant = (bd as Object).get(&"proclamations")
	if not (procs is Array):
		return
	var now := now_tick()
	(procs as Array).push_front({"quest_id": "council:" + ref, "kind": "council", "source": "council", "title": title, "text": text,
		"tick": now, "date": ChronicleFormat.format_calendar_tick(now), "clock": "", "settlement_id": int(s.get(&"active_settlement_id"))})
	var cap := int(ValleyQuestBoard.MAX_PROCLAMATIONS)
	if (procs as Array).size() > cap:
		(procs as Array).resize(cap)


## Strength of an effect now, in basis points (0 when none or lapsed): linear from peak_bp on the day it was enacted
## to 0 after its days.
func strength_bp(kind: String, d: int = -1) -> int:
	if not effects.has(kind):
		return 0
	var e: Dictionary = effects[kind]
	var dd := today() if d < 0 else d
	var days := maxi(1, int(e.get("days", 1)))
	var left := clampi(days - (dd - int(e.get("enacted_day", dd))), 0, days)
	return int(e.get("peak_bp", 0)) * left / days


func days_left(kind: String) -> int:
	if not effects.has(kind):
		return 0
	var e: Dictionary = effects[kind]
	return maxi(0, int(e.get("days", 0)) - (today() - int(e.get("enacted_day", 0))))


## The effect `kind` has for the realm `fid` (0 when the policy is another realm's).
func effect_for(kind: String, fid: String) -> int:
	if not effects.has(kind) or String((effects[kind] as Dictionary).get("faction_id", "")) != fid:
		return 0
	return strength_bp(kind)


func _fade(d: int) -> Array:
	var lapsed: Array = []
	var fl := ledger()
	var keys := effects.keys()
	keys.sort()
	for k: Variant in keys:
		if strength_bp(String(k), d) > 0:
			continue
		var e: Dictionary = effects[k]
		effects.erase(k)
		if fl != null:
			fl.lapse_policy(String(e.get("faction_id", "")), String(k))
		var text := word("lapsed", {"title": String(e.get("title", k)), "place": place_name()})
		_outcome("lapsed", String(e.get("faction_id", "")), String(e.get("motion_id", "")), String(k), String(e.get("title", k)), text, d)
		_proclaim(String(e.get("title", k)), text, String(e.get("motion_id", "")) + ":lapsed")
		lapsed.append(String(k))
	return lapsed


## Pushes the effects into the town: the home market's tariff relief (ValleySurfaces). The watch's pay is read at the
## shift (ValleyRankVerbs._watch_shift -> watch_pay_bp). Idempotent; called each day, after a load and each frame.
func apply_effects() -> void:
	var s := session()
	var surf: Variant = s.get(&"surfaces") if s != null else null
	if surf is ValleySurfaces:
		var bp := 0
		for k: Variant in effects.keys():
			if String(motion_cfg(String(k)).get("effect", "")) == "market_relief":
				bp = maxi(bp, effect_for(String(k), town_faction()))
		if not (surf as ValleySurfaces).room_terms.is_valid():      # cloud X rank: a Warden's room at the Flagon
			(surf as ValleySurfaces).room_terms = func(slot: int, inn_id: StringName, rate: int) -> int:
				return ValleyRegard.room_terms(session(), slot, inn_id, rate)
		(surf as ValleySurfaces).policy_buy_relief_bp = clampi(bp, 0, ValleySurfaces.MAX_POLICY_RELIEF_BP)


## The watch's shift pay with a funded watch of realm `fid`: base x (1 + the fund_watch effect).
func watch_pay(base_cp: int, fid: String) -> int:
	var bp := 0
	for k: Variant in effects.keys():
		if String(motion_cfg(String(k)).get("effect", "")) == "watch_pay":
			bp = maxi(bp, effect_for(String(k), fid))
	return base_cp * (BP + clampi(bp, 0, BP)) / BP


## The hall's "in force" lines for realm `fid`.
func effect_lines(fid: String) -> Array[String]:
	var out: Array[String] = []
	var keys := effects.keys()
	keys.sort()
	for k: Variant in keys:
		var bp := effect_for(String(k), fid)
		if bp <= 0:
			continue
		var eff := String(motion_cfg(String(k)).get("effect", ""))
		out.append(word("effect_" + eff, {"place": place_name(), "pct": int(round(float(bp) / 100.0)), "days": days_left(String(k))}))
	return out


# ------------------------------------------------------------------ GameSession subsystem (PROG, mixed)

func save_chunk_tag() -> String:
	return "PROG"


func save_chunk_scope() -> String:
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	pass


func on_leave_slot(slot: int) -> void:
	_slots.erase(slot)


func save_shared_dict() -> Dictionary:
	var eff: Dictionary = {}
	var keys := effects.keys()
	keys.sort()
	for k: Variant in keys:
		var e: Dictionary = effects[k]
		eff[String(k)] = {"faction_id": String(e["faction_id"]), "motion_id": String(e["motion_id"]), "title": String(e["title"]),
			"enacted_day": int(e["enacted_day"]), "peak_bp": int(e["peak_bp"]), "days": int(e["days"])}
		if bool(e.get("pledge", false)):
			eff[String(k)]["pledge"] = true
	return {"schema_version": SCHEMA_VERSION, "last_day_seen": last_day_seen, "effects": eff, "outcomes": outcomes.duplicate(true),
		"outcome_seq": outcome_seq, "sittings": sittings, "sat_for": sat_for}


func load_shared_dict(d: Variant) -> Dictionary:
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "faction_council shared section: bad schema"}
	var dd: Dictionary = d
	if not (dd.get("effects", {}) is Dictionary) or not (dd.get("outcomes", []) is Array):
		return {"ok": false, "error": "faction_council shared section: bad effects/outcomes"}
	effects.clear()
	for k: Variant in (dd["effects"] as Dictionary).keys():
		var e: Variant = (dd["effects"] as Dictionary)[k]
		if not (e is Dictionary) or not FactionLedger.MOTION_CATALOG.has(String(k)):
			return {"ok": false, "error": "faction_council: bad effect %s" % String(k)}
		var ed: Dictionary = e
		effects[String(k)] = {"faction_id": String(ed.get("faction_id", "")), "motion_id": String(ed.get("motion_id", "")),
			"title": String(ed.get("title", "")), "enacted_day": int(ed.get("enacted_day", 0)),
			"peak_bp": clampi(int(ed.get("peak_bp", 0)), 0, BP), "days": maxi(1, int(ed.get("days", 1)))}
		if bool(ed.get("pledge", false)):
			effects[String(k)]["pledge"] = true
	outcomes.clear()
	for o: Variant in (dd["outcomes"] as Array):
		if o is Dictionary:
			var od: Dictionary = (o as Dictionary).duplicate(true)
			for ik: String in ["seq", "day", "ayes", "nays"]:
				od[ik] = int(od.get(ik, 0))
			for w: Variant in (od.get("words", []) as Array if od.get("words", []) is Array else []):
				if w is Dictionary:
					(w as Dictionary)["slot"] = int((w as Dictionary).get("slot", 0))
			outcomes.append(od)
	last_day_seen = int(dd.get("last_day_seen", -1))
	outcome_seq = int(dd.get("outcome_seq", 0))
	sittings = int(dd.get("sittings", 0))
	sat_for = int(dd.get("sat_for", 0))
	apply_effects()
	return {"ok": true, "error": ""}


func to_dict(slot: int = -1) -> Dictionary:
	if slot < 0 or not _slots.has(slot):
		return {}
	var st: Dictionary = _slots[slot]
	var lob: Dictionary = {}
	var ks := (st["lobbied"] as Dictionary).keys()
	ks.sort()
	for k: Variant in ks:
		var ids: Array = []
		for c: Variant in ((st["lobbied"] as Dictionary)[k] as Array):
			ids.append(str(int(c)))   # Chronicle person ids are 64-bit: strings in JSON
		lob[String(k)] = ids
	return {"schema_version": SCHEMA_VERSION, "lobbied": lob, "dues_paid": int(st["dues_paid"]),
		"spoken": (st["spoken"] as Dictionary).duplicate(true)}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	if not (slot is int):
		return {"ok": false, "error": "PROG.faction_council needs a slot"}
	var s := int(slot)
	if not (d is Dictionary):
		return {"ok": false, "error": "PROG[%d].faction_council is not a Dictionary" % s}
	var dd: Dictionary = d
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("lobbied") is Dictionary):
		return {"ok": false, "error": "PROG[%d].faction_council: bad schema" % s}
	var lob: Dictionary = {}
	for k: Variant in (dd["lobbied"] as Dictionary).keys():
		var ids: Array = []
		var raw: Variant = (dd["lobbied"] as Dictionary)[k]
		if raw is Array:
			for c: Variant in raw:
				ids.append(String(c).to_int() if c is String else int(c))
		lob[String(k)] = ids
	var spoken: Dictionary = {}
	for k: Variant in (dd.get("spoken", {}) as Dictionary if dd.get("spoken", {}) is Dictionary else {}):
		var w: Variant = (dd["spoken"] as Dictionary)[k]
		if w is Dictionary and String((w as Dictionary).get("side", "")) in ["aye", "nay"] and (w as Dictionary).get("sway") is Dictionary:
			var sway: Dictionary = {}
			for ck: Variant in ((w as Dictionary)["sway"] as Dictionary):
				sway[String(ck)] = int(((w as Dictionary)["sway"] as Dictionary)[ck])
			spoken[String(k)] = {"side": String((w as Dictionary)["side"]), "sway": sway}
	_slots[s] = {"lobbied": lob, "dues_paid": int(dd.get("dues_paid", 0)), "spoken": spoken}
	return {"ok": true, "error": ""}
