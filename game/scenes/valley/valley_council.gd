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
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_council.gd register:50")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_council.gd register:52")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_council.gd register:53")
	if cur is ValleyCouncil:
		(cur as ValleyCouncil)._session_ref = weakref(p_session)
		return cur as ValleyCouncil
	zzt = LoadTrace.zz(zzt, "valley_council.gd register:56")
	var c := ValleyCouncil.new()
	zzt = LoadTrace.zz(zzt, "valley_council.gd register:57")
	c._session_ref = weakref(p_session)
	zzt = LoadTrace.zz(zzt, "valley_council.gd register:58")
	gs.register_subsystem(SUB_NAME, c)
	zzt = LoadTrace.zz(zzt, "valley_council.gd register:59")
	return c


static func of(p_session: Object) -> ValleyCouncil:
	var zzt := Time.get_ticks_usec()
	var gs: GameSession = p_session.get(&"game_session") as GameSession if p_session != null else null
	zzt = LoadTrace.zz(zzt, "valley_council.gd of:64")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_council.gd of:66")
	var cur: Object = gs.get_subsystem(SUB_NAME)
	zzt = LoadTrace.zz(zzt, "valley_council.gd of:67")
	if cur is ValleyCouncil:
		return cur as ValleyCouncil
	zzt = LoadTrace.zz(zzt, "valley_council.gd of:69")
	return register(p_session)


static func data() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_data = (raw as Dictionary) if raw is Dictionary else {"words": {}, "council": {"motions": {}}}
	zzt = LoadTrace.zz(zzt, "valley_council.gd data:76")
	return _data


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, key)), args)


static func council_cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return data().get("council", {}) as Dictionary


static func motion_cfg(kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (council_cfg().get("motions", {}) as Dictionary).get(kind, {}) as Dictionary


## The motions the hall offers (those with a real effect in town), in a fixed order.
static func wired_motions() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd wired_motions:94")
	for k: Variant in (council_cfg().get("motions", {}) as Dictionary).keys():
		if FactionLedger.MOTION_CATALOG.has(String(k)):
			out.append(String(k))
	zzt = LoadTrace.zz(zzt, "valley_council.gd wired_motions:97")
	out.sort()
	zzt = LoadTrace.zz(zzt, "valley_council.gd wired_motions:98")
	return out


## What `kind` does in this town, in the data's words (the ledger's own summary when the data has none).
func motion_summary(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	var sm := String(motion_cfg(kind).get("summary", ""))
	zzt = LoadTrace.zz(zzt, "valley_council.gd motion_summary:104")
	if sm == "":
		return String((FactionLedger.MOTION_CATALOG.get(kind, {}) as Dictionary).get("policy_summary", ""))
	zzt = LoadTrace.zz(zzt, "valley_council.gd motion_summary:106")
	return sm.format({"place": place_name()})


static func sits_every() -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, int(council_cfg().get("sits_every_days", 7)))


func session() -> Object:
	var zzt := Time.get_ticks_usec()
	return _session_ref.get_ref() if _session_ref != null else null


func ledger() -> FactionLedger:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd ledger:119")
	var prog: Variant = s.get(&"progression") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_council.gd ledger:120")
	return (prog as ProgressionWorld).faction_ledger if prog is ProgressionWorld else null


func rank_verbs() -> ValleyRankVerbs:
	var zzt := Time.get_ticks_usec()
	return ValleyRankVerbs.of(session())


func now_tick() -> int:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd now_tick:129")
	var ch: Object = s.get(&"chronicle") as Object if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_council.gd now_tick:130")
	return int(ch.call(&"get_tick")) if ch != null and ch.has_method(&"get_tick") else 0


func today() -> int:
	var zzt := Time.get_ticks_usec()
	return now_tick() / TICKS_PER_DAY


## Days until the council's next vote (1..sits_every; more once it has sat the evening before): on the day it says 1 the
## council sits in the evening.
func sits_in_days() -> int:
	var zzt := Time.get_ticks_usec()
	return next_sitting_day() - today()


func next_sitting_day() -> int:
	var zzt := Time.get_ticks_usec()
	var e := sits_every()
	zzt = LoadTrace.zz(zzt, "valley_council.gd next_sitting_day:145")
	var n := today() + e - posmod(today(), e)
	zzt = LoadTrace.zz(zzt, "valley_council.gd next_sitting_day:146")
	return n + e if sat_for >= n else n


## When it next sits, as people say it.
func sits_when() -> String:
	var zzt := Time.get_ticks_usec()
	var n := sits_in_days() - 1
	zzt = LoadTrace.zz(zzt, "valley_council.gd sits_when:152")
	var from := int(TownCouncilHall.cfg().get("from_hour", 17))
	zzt = LoadTrace.zz(zzt, "valley_council.gd sits_when:153")
	return word("sits_today" if n == 0 else ("sits_tomorrow" if n == 1 else "sits_in"), {"days": n, "hour": from})


func place_name() -> String:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd place_name:158")
	return String(s.call(&"settlement_name")) if s != null and s.has_method(&"settlement_name") else "the town"


## The ledger faction of the realm holding the slot's place ("" when none).
func home(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var rv := rank_verbs()
	zzt = LoadTrace.zz(zzt, "valley_council.gd home:164")
	return rv.home_faction(slot) if rv != null else ""


func realm_name(fid: String) -> String:
	var zzt := Time.get_ticks_usec()
	var rv := rank_verbs()
	zzt = LoadTrace.zz(zzt, "valley_council.gd realm_name:169")
	return rv.realm_name(fid) if rv != null else "the realm"


## The realm that holds the session's own market town ("" when none).
func town_faction() -> String:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd town_faction:175")
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd town_faction:176")
	if fl == null or s == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_council.gd town_faction:178")
	var sid := int(s.get(&"active_settlement_id"))
	zzt = LoadTrace.zz(zzt, "valley_council.gd town_faction:179")
	if fl.settlements.has(sid):
		var fid := String((fl.settlements[sid] as Dictionary).get("controlling_faction", ""))
		return fid if fl.factions.has(fid) else ""
	zzt = LoadTrace.zz(zzt, "valley_council.gd town_faction:182")
	return ""


func _st(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not _slots.has(slot):
		_slots[slot] = {"lobbied": {}, "dues_paid": 0, "spoken": {}}
	zzt = LoadTrace.zz(zzt, "valley_council.gd _st:188")
	return _slots[slot]


static func rank_label(idx: int) -> String:
	var zzt := Time.get_ticks_usec()
	return RankPrivileges.rank_label(idx)


# ------------------------------------------------------------------ the purse

func coin_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd coin_of:199")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_council.gd coin_of:200")
	if not (surf is ValleySurfaces) or not (surf as ValleySurfaces).has_player(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_council.gd coin_of:202")
	var purse: Variant = s.get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_council.gd coin_of:203")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd coin_of:205")
	return (surf as ValleySurfaces).coin_of(slot)


func _charge(slot: int, cp: int) -> bool:
	var zzt := Time.get_ticks_usec()
	if cp <= 0:
		return true
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:211")
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:212")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:213")
	if not (surf is ValleySurfaces) or not (surf as ValleySurfaces).has_player(slot) or coin_of(slot) < cp:
		return false
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:215")
	(surf as ValleySurfaces).credit_coin(slot, -cp)
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:216")
	var purse: Variant = s.get(&"purse")
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:217")
	if purse is ValleyPurse:
		(purse as ValleyPurse).reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:219")
	var deeds: Variant = s.get(&"deeds")
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:220")
	if deeds is Object and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd _charge:222")
	return true


# ------------------------------------------------------------------ joining and promotion

static func dues_for(rank_index: int) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(0, int(data().get("dues_cp_per_rank", 5))) * maxi(0, rank_index)


## Who put a motion before the council, as it is said to `slot`.
func sponsor_of(m: Dictionary, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var by := String(m.get("tabled_by", ""))
	zzt = LoadTrace.zz(zzt, "valley_council.gd sponsor_of:234")
	return by if by != "" else word("sponsor_you" if int(m.get("sponsor_slot", -1)) == slot else "sponsor_other")


## What the slot's next rank asks and whether it is met: {ok, reason, text, next_index, need, have, dues}.
## reason: "" | standing | trust | deeds | infamy | dues | max | no_realm.
func rank_check(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:241")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:242")
	if fl == null or fid == "" or not fl.has_slot(slot):
		return {"ok": false, "reason": "no_realm", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:244")
	var r := fl.get_faction_rep(slot, fid)
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:245")
	var cur := int(r.get("rank_index", 0))
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:246")
	var realm := realm_name(fid)
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:247")
	if cur >= FactionLedger.RANK_LADDER.size() - 1:
		return {"ok": false, "reason": "max", "text": word("refused_max"), "next_index": cur}
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:249")
	var nx: Dictionary = FactionLedger.RANK_LADDER[cur + 1]
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:250")
	var dues := dues_for(cur + 1)
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:251")
	var out := {"ok": false, "next_index": cur + 1, "dues": dues}
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:252")
	var fac: Dictionary = fl.factions[fid]
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:253")
	var checks := [
		["standing", int(r.get("standing", 0)), int(nx["min_standing"]), "refused_standing"],
		["trust", int(r.get("trust", 0)), int(nx["min_trust"]), "refused_trust"],
		["deeds", int(r.get("positive_deeds", 0)), int(nx["min_deeds"]), "refused_deeds"],
	]
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:258")
	for c: Array in checks:
		if int(c[1]) < int(c[2]):
			out.merge({"reason": c[0], "have": c[1], "need": c[2], "text": word(String(c[3]), {"realm": realm, "have": c[1], "need": c[2]})}, true)
			return out
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:262")
	if bool(fac.get("lawful", false)) and int(r.get("infamy", 0)) > int(fac.get("max_infamy_for_rank", 1000)):
		var inf := int(r.get("infamy", 0))
		var mx := int(fac.get("max_infamy_for_rank", 1000))
		out.merge({"reason": "infamy", "have": inf, "need": mx, "text": word("refused_infamy", {"realm": realm, "have": inf, "need": mx})}, true)
		return out
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:267")
	var purse := coin_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:268")
	if purse < dues:
		out.merge({"reason": "dues", "have": purse, "need": dues, "text": word("refused_dues", {"have": purse, "need": dues})}, true)
		return out
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:271")
	out["ok"] = true
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:272")
	out["reason"] = ""
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:273")
	out["text"] = ""
	zzt = LoadTrace.zz(zzt, "valley_council.gd rank_check:274")
	return out


## Asks the hall for the next rank (joining from Outsider). One rank a visit; dues paid only when granted.
## {ok, joined, rank_index, rank_id, text, oath, reason}.
func ask_rank(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := rank_check(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:281")
	if not bool(c.get("ok", false)):
		return {"ok": false, "reason": String(c.get("reason", "")), "text": String(c.get("text", ""))}
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:283")
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:284")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:285")
	var before := int(fl.get_faction_rep(slot, fid).get("rank_index", 0))
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:286")
	var pr := fl.promote_rank(slot, fid, false, now_tick())
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:287")
	if not bool(pr.get("ok", false)):
		return {"ok": false, "reason": String(pr.get("error", "refused")), "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:289")
	var dues := int(c.get("dues", 0))
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:290")
	if not _charge(slot, dues):
		dues = 0
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:292")
	var st := _st(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:293")
	st["dues_paid"] = int(st["dues_paid"]) + dues
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:294")
	var idx := int(pr.get("rank_index", before))
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:295")
	var realm := realm_name(fid)
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:296")
	var joined := before == 0
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:297")
	var text := word("joined" if joined else "promoted", {"realm": realm, "rank": rank_label(idx), "dues": dues})
	zzt = LoadTrace.zz(zzt, "valley_council.gd ask_rank:298")
	return {"ok": true, "joined": joined, "rank_index": idx, "rank_id": String(pr.get("rank_id", "")), "dues": dues,
		"text": text, "oath": word("oath", {"realm": realm}) if joined else ""}


# ------------------------------------------------------------------ the council

## The open motions before `fid`'s council, oldest first.
func open_motions(fid: String) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_motions:307")
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_motions:308")
	if fl == null or not fl.factions.has(fid):
		return out
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_motions:310")
	var ms: Dictionary = (fl.factions[fid] as Dictionary).get("motions", {})
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_motions:311")
	var keys := ms.keys()
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_motions:312")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_motions:313")
	for k: Variant in keys:
		var m: Dictionary = ms[k]
		if String(m.get("status", "")) == "open":
			out.append(m.duplicate(true))
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_motions:317")
	return out


func _rank_refusal(slot: int, fid: String, verb_id: String, key: String) -> String:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _rank_refusal:322")
	var r := fl.get_faction_rep(slot, fid)
	zzt = LoadTrace.zz(zzt, "valley_council.gd _rank_refusal:323")
	var need := int((FactionLedger.RANK_VERBS[verb_id] as Dictionary)["min_rank"])
	zzt = LoadTrace.zz(zzt, "valley_council.gd _rank_refusal:324")
	return word(key, {"need": rank_label(need), "realm": realm_name(fid), "have": rank_label(int(r.get("rank_index", 0)))})


## Why the council would not take `kind` from the slot now: {ok false, error, text}; {} when it would. This, and the two
## below, are the one rule for the deed and for its button in the hall (S12); the ledger is their gate.
func propose_refusal(slot: int, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose_refusal:331")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose_refusal:332")
	if fl == null or fid == "" or not wired_motions().has(kind):
		return {"ok": false, "error": "not_offered", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose_refusal:334")
	var no := fl.motion_refusal(slot, fid, kind)
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose_refusal:335")
	if no.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose_refusal:337")
	var err := String(no.get("error", ""))
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose_refusal:338")
	var text := ""
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose_refusal:339")
	match err:
		"rank_too_low", "standing_too_low":
			text = _rank_refusal(slot, fid, "sponsor_decree", "motion_refused")
		"duplicate_open_motion":
			text = word("motion_duplicate")
		"policy_already_enacted":
			text = word("motion_enacted")
		_:
			text = word("refused_off")
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose_refusal:348")
	return {"ok": false, "error": err, "text": text}


## Why the slot may put no motion at all: the first one's refusal when every one is refused; {} when one may be put.
func any_motion_refusal(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var first := {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd any_motion_refusal:354")
	for k: String in wired_motions():
		var no := propose_refusal(slot, k)
		if no.is_empty():
			return {}
		if first.is_empty():
			first = no
	zzt = LoadTrace.zz(zzt, "valley_council.gd any_motion_refusal:360")
	return first


func lobby_refusal(slot: int, motion_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby_refusal:365")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby_refusal:366")
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby_refusal:368")
	var no := fl.lobby_refusal(slot, fid, motion_id)
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby_refusal:369")
	if no.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby_refusal:371")
	var err := String(no.get("error", ""))
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby_refusal:372")
	return {"ok": false, "error": err, "text": _rank_refusal(slot, fid, "petition_council", "lobby_refused") if err in ["rank_too_low", "standing_too_low"] else word("lobby_none")}


func vote_refusal(slot: int, motion_id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote_refusal:377")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote_refusal:378")
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote_refusal:380")
	var no := fl.vote_refusal(slot, fid, motion_id)
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote_refusal:381")
	if no.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote_refusal:383")
	var err := String(no.get("error", ""))
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote_refusal:384")
	if err.begins_with("unauthorized"):
		return {"ok": false, "error": err, "text": _rank_refusal(slot, fid, "cast_council_vote", "vote_refused")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote_refusal:386")
	return {"ok": false, "error": err, "text": word("vote_again" if err == "duplicate_vote" else "lobby_none")}


## Puts `kind` before the council of the slot's realm (FactionLedger.propose_motion gates it: an Elder's verb).
func propose(slot: int, kind: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose:392")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose:393")
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose:395")
	if not wired_motions().has(kind):
		return {"ok": false, "error": "not_offered", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose:397")
	var no := propose_refusal(slot, kind)
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose:398")
	if not no.is_empty():
		return no
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose:400")
	var r := fl.propose_motion(slot, fid, kind)
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose:401")
	var title := String((r["motion"] as Dictionary).get("title", kind))
	zzt = LoadTrace.zz(zzt, "valley_council.gd propose:402")
	return {"ok": true, "motion_id": String(r["motion_id"]), "text": word("motion_put", {"title": title, "when": sits_when()})}


## Whether an Elder could put `kind` before `fid`'s council now: it is neither before it nor in force.
func may_be_put(fid: String, kind: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd may_be_put:408")
	if fl == null or not fl.factions.has(fid):
		return false
	zzt = LoadTrace.zz(zzt, "valley_council.gd may_be_put:410")
	for m: Dictionary in open_motions(fid):
		if String(m.get("motion_kind", m.get("kind", ""))) == kind:
			return false
	zzt = LoadTrace.zz(zzt, "valley_council.gd may_be_put:413")
	for ep: Variant in fl.get_enacted_policies(fid):
		if ep is Dictionary and String((ep as Dictionary).get("motion_kind", "")) == kind:
			return false
	zzt = LoadTrace.zz(zzt, "valley_council.gd may_be_put:416")
	return true


## The first councillor the slot has not yet spoken to about `motion_id` (Chronicle id), 0 when all have heard him.
func unheard_councillor(slot: int, motion_id: String) -> int:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd unheard_councillor:422")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd unheard_councillor:423")
	if fl == null or fid == "":
		return 0
	zzt = LoadTrace.zz(zzt, "valley_council.gd unheard_councillor:425")
	var done := lobbied(slot, motion_id)
	zzt = LoadTrace.zz(zzt, "valley_council.gd unheard_councillor:426")
	for c_v: Variant in (fl.factions[fid] as Dictionary).get("councillors", []):
		if not done.has(int((c_v as Dictionary).get("id", 0))):
			return int((c_v as Dictionary).get("id", 0))
	zzt = LoadTrace.zz(zzt, "valley_council.gd unheard_councillor:429")
	return 0


func lobbied(slot: int, motion_id: String) -> Array:
	var zzt := Time.get_ticks_usec()
	return ((_st(slot)["lobbied"] as Dictionary).get(motion_id, []) as Array).duplicate()


## Lobbies one councillor on an open motion (once a councillor a motion; FactionLedger gates it: Sworn and up).
func lobby(slot: int, motion_id: String, councillor_id: int, against := false) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:439")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:440")
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:442")
	var name := str(councillor_id)
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:443")
	for c_v: Variant in (fl.factions[fid] as Dictionary).get("councillors", []):
		if int((c_v as Dictionary).get("id", 0)) == councillor_id:
			name = String((c_v as Dictionary).get("name", name))
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:446")
	var done: Dictionary = _st(slot)["lobbied"]
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:447")
	if (done.get(motion_id, []) as Array).has(councillor_id):
		return {"ok": false, "error": "already_lobbied", "text": word("lobby_again", {"name": name})}
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:449")
	var no := lobby_refusal(slot, motion_id)
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:450")
	if not no.is_empty():
		return no
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:452")
	var r := fl.lobby_councillor(slot, fid, motion_id, councillor_id, "persuade", against)
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:453")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "text": word("lobby_none")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:455")
	if not done.has(motion_id):
		done[motion_id] = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:457")
	(done[motion_id] as Array).append(councillor_id)
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:458")
	var m := fl.get_motion(fid, motion_id)
	zzt = LoadTrace.zz(zzt, "valley_council.gd lobby:459")
	return {"ok": true, "sway": int(r.get("sway_delta", 0)), "text": word("lobby_done", {"name": name, "title": String(m.get("title", "")),
		"sway": "%+d" % int(r.get("sway_delta", 0))})}


## A Councillor's ballot (FactionLedger.cast_player_vote gates it).
func vote(slot: int, motion_id: String, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote:466")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote:467")
	if fl == null or fid == "":
		return {"ok": false, "error": "no_realm", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote:469")
	var no := vote_refusal(slot, motion_id)
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote:470")
	if not no.is_empty():
		return no
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote:472")
	var r := fl.cast_player_vote(slot, fid, motion_id, choice)
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote:473")
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("error", "")), "text": word("lobby_none")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd vote:475")
	return {"ok": true, "text": word("vote_done", {"vote": word("vote_" + choice)})}


# ------------------------------------------------------------------ the door

## The members' rooms: rank door_min_rank, the standing that rank asks, infamy the realm allows.
## {ok, reason, text}; reason: "" | rank | standing | infamy | no_realm.
func door_check(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:484")
	var fid := home(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:485")
	if fl == null or fid == "" or not fl.has_slot(slot):
		return {"ok": false, "reason": "no_realm", "text": word("refused_off")}
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:487")
	var r := fl.get_faction_rep(slot, fid)
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:488")
	var need := int(data().get("door_min_rank", 2))
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:489")
	var realm := realm_name(fid)
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:490")
	var have := int(r.get("rank_index", 0))
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:491")
	if have < need:
		return {"ok": false, "reason": "rank", "text": word("door_refused_rank", {"rank": rank_label(need), "realm": realm, "have": rank_label(have)})}
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:493")
	var need_st := RankPrivileges.rank_min_standing(need)
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:494")
	if int(r.get("standing", 0)) < need_st:
		return {"ok": false, "reason": "standing", "text": word("door_refused_standing", {"rank": rank_label(need), "realm": realm,
			"need": need_st, "have": int(r.get("standing", 0))})}
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:497")
	var fac: Dictionary = fl.factions[fid]
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:498")
	if bool(fac.get("lawful", false)) and int(r.get("infamy", 0)) > int(fac.get("max_infamy_for_rank", 1000)):
		return {"ok": false, "reason": "infamy", "text": word("door_refused_infamy", {"have": int(r.get("infamy", 0)),
			"need": int(fac.get("max_infamy_for_rank", 1000))})}
	zzt = LoadTrace.zz(zzt, "valley_council.gd door_check:501")
	return {"ok": true, "reason": "", "text": ""}


# ------------------------------------------------------------------ the clock

func bind_clock(clock: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if clock == null or not clock.has_signal(&"day_rolled"):
		return
	zzt = LoadTrace.zz(zzt, "valley_council.gd bind_clock:509")
	if not clock.is_connected(&"day_rolled", _on_day_rolled):
		clock.connect(&"day_rolled", _on_day_rolled)
	zzt = LoadTrace.zz(zzt, "valley_council.gd bind_clock:511")
	_clock_ref = weakref(clock)
	zzt = LoadTrace.zz(zzt, "valley_council.gd bind_clock:512")
	if last_day_seen < 0:
		last_day_seen = today()


func is_clock_bound() -> bool:
	var zzt := Time.get_ticks_usec()
	return _clock_ref != null and _clock_ref.get_ref() != null


func _on_day_rolled(_day_start: int, _days: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _on_day_rolled:522")
	if s == null or ValleyCouncil.of(s) != self:   # a load replaced this council: the new one sits now
		var clk: Object = _clock_ref.get_ref() if _clock_ref != null else null
		if clk != null and clk.is_connected(&"day_rolled", _on_day_rolled):
			clk.disconnect(&"day_rolled", _on_day_rolled)
		return
	zzt = LoadTrace.zz(zzt, "valley_council.gd _on_day_rolled:527")
	on_day()


## The day's work: the council sits when a sitting day was crossed since the last day seen; effects fade and lapse.
## Returns {sat, outcomes (this day's), lapsed}.
func on_day() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var d := today()
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:534")
	var res := {"sat": false, "outcomes": [], "lapsed": []}
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:535")
	if last_day_seen < 0:
		last_day_seen = d
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:537")
	var e := sits_every()
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:538")
	if floori(float(d) / e) > floori(float(last_day_seen) / e) and sat_for < floori(float(d) / e) * e:
		res["outcomes"] = sit()
		res["sat"] = true
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:541")
	if d > last_day_seen and sits_in_days() == 1:
		_proclaim(word("notice_title"), word("notice", {"place": place_name(), "when": sits_when()}), "notice:%d" % d)
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:543")
	last_day_seen = maxi(last_day_seen, d)
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:544")
	res["lapsed"] = _fade(d)
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:545")
	apply_effects()
	zzt = LoadTrace.zz(zzt, "valley_council.gd on_day:546")
	return res


## The council sits: every open motion of every council is resolved (FactionLedger.resolve_council_vote). Each
## outcome is told (outcomes, the notice board) and a passed wired motion takes effect.
func sit() -> Array:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit:553")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit:554")
	if fl == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit:556")
	sittings += 1
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit:557")
	var fkeys := fl.factions.keys()
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit:558")
	fkeys.sort()
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit:559")
	var d := today()
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit:560")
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
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit:588")
	return out


# ------------------------------------------------------------------ the evening in the chamber

## The council votes now, the evening before its day turns; that day's turn will not call it again. The outcomes.
func sit_tonight() -> Array:
	var zzt := Time.get_ticks_usec()
	if sits_in_days() != 1:
		return []
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit_tonight:597")
	sat_for = next_sitting_day()
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit_tonight:598")
	var out := sit()
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit_tonight:599")
	apply_effects()
	zzt = LoadTrace.zz(zzt, "valley_council.gd sit_tonight:600")
	return out


## The motion the town itself would bring to the next sitting ("" when a member's is before it, or all is in force).
func next_item() -> String:
	var zzt := Time.get_ticks_usec()
	var fid := town_faction()
	zzt = LoadTrace.zz(zzt, "valley_council.gd next_item:606")
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd next_item:607")
	if fid == "" or fl == null or not open_motions(fid).is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_council.gd next_item:609")
	var in_force: Array = fl.get_enacted_policies(fid).map(func(p: Dictionary) -> String: return String(p["motion_kind"]))
	zzt = LoadTrace.zz(zzt, "valley_council.gd next_item:610")
	var can: Array = wired_motions().filter(func(k: String) -> bool: return not in_force.has(k) and effect_for(k, fid) == 0)      # nor what the chosen councillor's promise gives already
	zzt = LoadTrace.zz(zzt, "valley_council.gd next_item:611")
	return String(can[posmod(next_sitting_day() / sits_every(), can.size())]) if not can.is_empty() else ""


## Somebody has come to hear the sitting: with nothing of a member's before it the council takes up the town's own
## business. The open motions.
func open_sitting() -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var kind := next_item()
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_sitting:618")
	if kind != "" and sits_in_days() == 1:
		ledger().table_motion(town_faction(), kind)
	zzt = LoadTrace.zz(zzt, "valley_council.gd open_sitting:620")
	return open_motions(town_faction())


## How the vote stands: {aye, nay, abstain: [ballots], ayes, nays, passed}, the members' own ballots counted.
func standing_vote(fid: String, motion_id: String, less: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {"aye": [], "nay": [], "abstain": []}
	zzt = LoadTrace.zz(zzt, "valley_council.gd standing_vote:626")
	var n := {"aye": 0, "nay": 0, "abstain": 0}
	zzt = LoadTrace.zz(zzt, "valley_council.gd standing_vote:627")
	for b: Dictionary in ledger().council_ballots(fid, motion_id, less)["ballots"]:
		(out[b["vote"]] as Array).append(b)
		n[b["vote"]] = int(n[b["vote"]]) + 1
	zzt = LoadTrace.zz(zzt, "valley_council.gd standing_vote:630")
	for pv: Dictionary in (ledger().get_motion(fid, motion_id).get("player_votes", {}) as Dictionary).values():
		(out[pv["vote"]] as Array).append({"id": "p:%d" % int(pv["player_slot"]), "name": "", "vote": String(pv["vote"])})
		n[pv["vote"]] = int(n[pv["vote"]]) + int(pv["weight"])
	zzt = LoadTrace.zz(zzt, "valley_council.gd standing_vote:633")
	out.merge({"ayes": n["aye"], "nays": n["nay"], "passed": int(n["aye"]) > int(n["nay"])})
	zzt = LoadTrace.zz(zzt, "valley_council.gd standing_vote:634")
	return out


## The name a voter goes by to `slot`: a member of the council by his own, a player as "you" or another member.
static func voter_name(id: String, name: String, slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	return name if not id.begins_with("p:") else word("sponsor_you" if id == "p:%d" % slot else "sponsor_other")


func has_spoken(slot: int, motion_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return (_st(slot)["spoken"] as Dictionary).has(motion_id)


func spoken_side(slot: int, motion_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String(((_st(slot)["spoken"] as Dictionary).get(motion_id, {}) as Dictionary).get("side", ""))


## Whom the slot's word for ("aye") or against ("nay") would win: [{id, name, sway}], those least sure of their own mind
## first; at most `speech.votes` of them (`votes_member` for a sworn member), nobody further than `speech.reach` from it.
func would_win(slot: int, motion_id: String, side: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var fid := town_faction()
	zzt = LoadTrace.zz(zzt, "valley_council.gd would_win:654")
	var sp: Dictionary = TownCouncilHall.cfg().get("speech", {})
	zzt = LoadTrace.zz(zzt, "valley_council.gd would_win:655")
	var member := int(ledger().get_faction_rep(slot, fid).get("rank_index", 0)) >= int(sp.get("member_rank", 2))
	zzt = LoadTrace.zz(zzt, "valley_council.gd would_win:656")
	var most := int(sp.get("votes_member" if member else "votes", 1))
	zzt = LoadTrace.zz(zzt, "valley_council.gd would_win:657")
	var dir := 1.0 if side == "aye" else -1.0
	zzt = LoadTrace.zz(zzt, "valley_council.gd would_win:658")
	var near: Array = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd would_win:659")
	for b: Dictionary in ledger().council_ballots(fid, motion_id)["ballots"]:
		var short := FactionLedger.VOTE_AT - float(b["score"]) * dir
		var sway := ceili(short + 0.01)
		if String(b["vote"]) == side or sway > int(sp.get("reach", 30)) or absf(float(b["lobby_sway"]) + sway * dir) > FactionLedger.SWAY_MAX:
			continue
		near.append({"id": int(b["id"]), "name": String(b["name"]), "sway": sway * int(dir)})
	zzt = LoadTrace.zz(zzt, "valley_council.gd would_win:665")
	near.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return absi(int(a["sway"])) < absi(int(b["sway"])) if absi(int(a["sway"])) != absi(int(b["sway"])) else int(a["id"]) < int(b["id"]))
	zzt = LoadTrace.zz(zzt, "valley_council.gd would_win:667")
	return near.slice(0, most)


## The slot has its say on an open motion, once: {ok, error, won: [names]}.
func speak(slot: int, motion_id: String, side: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd speak:673")
	var fid := town_faction()
	zzt = LoadTrace.zz(zzt, "valley_council.gd speak:674")
	if fl == null or not fl.has_slot(slot) or not (side in ["aye", "nay"]) or String(fl.get_motion(fid, motion_id).get("status", "")) != "open":
		return {"ok": false, "error": "not_before_it"}
	zzt = LoadTrace.zz(zzt, "valley_council.gd speak:676")
	if has_spoken(slot, motion_id):
		return {"ok": false, "error": "spoken"}
	zzt = LoadTrace.zz(zzt, "valley_council.gd speak:678")
	var won: Array = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd speak:679")
	var sway: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd speak:680")
	for w: Dictionary in would_win(slot, motion_id, side):
		sway[str(int(w["id"]))] = fl.sway_councillor(fid, motion_id, int(w["id"]), int(w["sway"]))
		won.append(String(w["name"]))
	zzt = LoadTrace.zz(zzt, "valley_council.gd speak:683")
	(_st(slot)["spoken"] as Dictionary)[motion_id] = {"side": side, "sway": sway}
	zzt = LoadTrace.zz(zzt, "valley_council.gd speak:684")
	return {"ok": true, "won": won}


## What was said on a motion about to be voted on, and whether it counted: [{slot, side, won: [ids], counted}]. A word
## counted when the same vote without it goes the other way.
func _words_on(fid: String, motion_id: String) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd _words_on:691")
	var slots := _slots.keys()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _words_on:692")
	slots.sort()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _words_on:693")
	for sl: Variant in slots:
		var sp: Dictionary = (_slots[sl]["spoken"] as Dictionary).get(motion_id, {})
		if not sp.is_empty():
			var with_it := standing_vote(fid, motion_id)
			out.append({"slot": int(sl), "side": String(sp["side"]), "won": (sp["sway"] as Dictionary).keys(),
				"counted": bool(with_it["passed"]) != bool(standing_vote(fid, motion_id, sp["sway"])["passed"])})
			(_slots[sl]["spoken"] as Dictionary).erase(motion_id)      # it is in the outcome now
	zzt = LoadTrace.zz(zzt, "valley_council.gd _words_on:700")
	return out


## The outcomes of the last sitting, oldest first.
func last_outcomes() -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd last_outcomes:706")
	for i in range(outcomes.size() - 1, -1, -1):
		var o: Dictionary = outcomes[i]
		if String(o["kind"]) != "sitting" or String(o["faction_id"]) != town_faction() or (not out.is_empty() and int(o["day"]) != int(out[0]["day"])):
			continue
		out.push_front(o)
	zzt = LoadTrace.zz(zzt, "valley_council.gd last_outcomes:711")
	return out


## A chosen councillor's promise (TownElection): the effect a passed motion of `kind` has, for `days`, but no enactment of the
## council's: a motion may still be put, and takes its place when it passes; what the council has in force is left as it is.
## False when there is nothing to do or no such motion.
func enact_pledge(kind: String, ref: String, days: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var fid := town_faction()
	zzt = LoadTrace.zz(zzt, "valley_council.gd enact_pledge:719")
	var mc := motion_cfg(kind)
	zzt = LoadTrace.zz(zzt, "valley_council.gd enact_pledge:720")
	if fid == "" or mc.is_empty() or (strength_bp(kind) > 0 and not bool((effects[kind] as Dictionary).get("pledge", false))):
		return false
	zzt = LoadTrace.zz(zzt, "valley_council.gd enact_pledge:722")
	effects[kind] = {"faction_id": fid, "motion_id": ref, "title": String((FactionLedger.MOTION_CATALOG[kind] as Dictionary)["title"]),
		"enacted_day": today(), "peak_bp": clampi(int(mc.get("peak_bp", 0)), 0, BP), "days": maxi(1, days), "pledge": true}
	zzt = LoadTrace.zz(zzt, "valley_council.gd enact_pledge:724")
	apply_effects()
	zzt = LoadTrace.zz(zzt, "valley_council.gd enact_pledge:725")
	return true


func _outcome(kind: String, fid: String, motion_id: String, motion_kind: String, title: String, text: String, d: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	outcome_seq += 1
	zzt = LoadTrace.zz(zzt, "valley_council.gd _outcome:730")
	var rec := {"seq": outcome_seq, "day": d, "kind": kind, "faction_id": fid, "motion_id": motion_id, "motion_kind": motion_kind,
		"title": title, "passed": false, "ayes": 0, "nays": 0, "text": text}
	zzt = LoadTrace.zz(zzt, "valley_council.gd _outcome:732")
	outcomes.append(rec)
	zzt = LoadTrace.zz(zzt, "valley_council.gd _outcome:733")
	var keep := maxi(1, int(council_cfg().get("outcomes_kept", 8)))
	zzt = LoadTrace.zz(zzt, "valley_council.gd _outcome:734")
	while outcomes.size() > keep:
		outcomes.pop_front()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _outcome:736")
	return rec


func _proclaim(title: String, text: String, ref: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _proclaim:741")
	var bd: Variant = s.get(&"quest_board") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_council.gd _proclaim:742")
	if not (bd is Object) or bd == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_council.gd _proclaim:744")
	var procs: Variant = (bd as Object).get(&"proclamations")
	zzt = LoadTrace.zz(zzt, "valley_council.gd _proclaim:745")
	if not (procs is Array):
		return
	zzt = LoadTrace.zz(zzt, "valley_council.gd _proclaim:747")
	var now := now_tick()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _proclaim:748")
	(procs as Array).push_front({"quest_id": "council:" + ref, "kind": "council", "source": "council", "title": title, "text": text,
		"tick": now, "date": ChronicleFormat.format_calendar_tick(now), "clock": "", "settlement_id": int(s.get(&"active_settlement_id"))})
	zzt = LoadTrace.zz(zzt, "valley_council.gd _proclaim:750")
	var cap := int(ValleyQuestBoard.MAX_PROCLAMATIONS)
	zzt = LoadTrace.zz(zzt, "valley_council.gd _proclaim:751")
	if (procs as Array).size() > cap:
		(procs as Array).resize(cap)


## Strength of an effect now, in basis points (0 when none or lapsed): linear from peak_bp on the day it was enacted
## to 0 after its days.
func strength_bp(kind: String, d: int = -1) -> int:
	var zzt := Time.get_ticks_usec()
	if not effects.has(kind):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_council.gd strength_bp:760")
	var e: Dictionary = effects[kind]
	zzt = LoadTrace.zz(zzt, "valley_council.gd strength_bp:761")
	var dd := today() if d < 0 else d
	zzt = LoadTrace.zz(zzt, "valley_council.gd strength_bp:762")
	var days := maxi(1, int(e.get("days", 1)))
	zzt = LoadTrace.zz(zzt, "valley_council.gd strength_bp:763")
	var left := clampi(days - (dd - int(e.get("enacted_day", dd))), 0, days)
	zzt = LoadTrace.zz(zzt, "valley_council.gd strength_bp:764")
	return int(e.get("peak_bp", 0)) * left / days


func days_left(kind: String) -> int:
	var zzt := Time.get_ticks_usec()
	if not effects.has(kind):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_council.gd days_left:770")
	var e: Dictionary = effects[kind]
	zzt = LoadTrace.zz(zzt, "valley_council.gd days_left:771")
	return maxi(0, int(e.get("days", 0)) - (today() - int(e.get("enacted_day", 0))))


## The effect `kind` has for the realm `fid` (0 when the policy is another realm's).
func effect_for(kind: String, fid: String) -> int:
	var zzt := Time.get_ticks_usec()
	if not effects.has(kind) or String((effects[kind] as Dictionary).get("faction_id", "")) != fid:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_council.gd effect_for:778")
	return strength_bp(kind)


func _fade(d: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var lapsed: Array = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd _fade:783")
	var fl := ledger()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _fade:784")
	var keys := effects.keys()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _fade:785")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_council.gd _fade:786")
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
	zzt = LoadTrace.zz(zzt, "valley_council.gd _fade:797")
	return lapsed


## Pushes the effects into the town: the home market's tariff relief (ValleySurfaces). The watch's pay is read at the
## shift (ValleyRankVerbs._watch_shift -> watch_pay_bp). Idempotent; called each day, after a load and each frame.
func apply_effects() -> void:
	var zzt := Time.get_ticks_usec()
	var s := session()
	zzt = LoadTrace.zz(zzt, "valley_council.gd apply_effects:804")
	var surf: Variant = s.get(&"surfaces") if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_council.gd apply_effects:805")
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
	var zzt := Time.get_ticks_usec()
	var bp := 0
	zzt = LoadTrace.zz(zzt, "valley_council.gd watch_pay:819")
	for k: Variant in effects.keys():
		if String(motion_cfg(String(k)).get("effect", "")) == "watch_pay":
			bp = maxi(bp, effect_for(String(k), fid))
	zzt = LoadTrace.zz(zzt, "valley_council.gd watch_pay:822")
	return base_cp * (BP + clampi(bp, 0, BP)) / BP


## The hall's "in force" lines for realm `fid`.
func effect_lines(fid: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_council.gd effect_lines:828")
	var keys := effects.keys()
	zzt = LoadTrace.zz(zzt, "valley_council.gd effect_lines:829")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_council.gd effect_lines:830")
	for k: Variant in keys:
		var bp := effect_for(String(k), fid)
		if bp <= 0:
			continue
		var eff := String(motion_cfg(String(k)).get("effect", ""))
		out.append(word("effect_" + eff, {"place": place_name(), "pct": int(round(float(bp) / 100.0)), "days": days_left(String(k))}))
	zzt = LoadTrace.zz(zzt, "valley_council.gd effect_lines:836")
	return out


# ------------------------------------------------------------------ GameSession subsystem (PROG, mixed)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "PROG"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "mixed"


func on_join_slot(_slot: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	_slots.erase(slot)


func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var eff: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd save_shared_dict:859")
	var keys := effects.keys()
	zzt = LoadTrace.zz(zzt, "valley_council.gd save_shared_dict:860")
	keys.sort()
	zzt = LoadTrace.zz(zzt, "valley_council.gd save_shared_dict:861")
	for k: Variant in keys:
		var e: Dictionary = effects[k]
		eff[String(k)] = {"faction_id": String(e["faction_id"]), "motion_id": String(e["motion_id"]), "title": String(e["title"]),
			"enacted_day": int(e["enacted_day"]), "peak_bp": int(e["peak_bp"]), "days": int(e["days"])}
		if bool(e.get("pledge", false)):
			eff[String(k)]["pledge"] = true
	zzt = LoadTrace.zz(zzt, "valley_council.gd save_shared_dict:867")
	return {"schema_version": SCHEMA_VERSION, "last_day_seen": last_day_seen, "effects": eff, "outcomes": outcomes.duplicate(true),
		"outcome_seq": outcome_seq, "sittings": sittings, "sat_for": sat_for}


func load_shared_dict(d: Variant) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "faction_council shared section: bad schema"}
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:874")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:875")
	if not (dd.get("effects", {}) is Dictionary) or not (dd.get("outcomes", []) is Array):
		return {"ok": false, "error": "faction_council shared section: bad effects/outcomes"}
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:877")
	effects.clear()
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:878")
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
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:888")
	outcomes.clear()
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:889")
	for o: Variant in (dd["outcomes"] as Array):
		if o is Dictionary:
			var od: Dictionary = (o as Dictionary).duplicate(true)
			for ik: String in ["seq", "day", "ayes", "nays"]:
				od[ik] = int(od.get(ik, 0))
			for w: Variant in (od.get("words", []) as Array if od.get("words", []) is Array else []):
				if w is Dictionary:
					(w as Dictionary)["slot"] = int((w as Dictionary).get("slot", 0))
			outcomes.append(od)
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:898")
	last_day_seen = int(dd.get("last_day_seen", -1))
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:899")
	outcome_seq = int(dd.get("outcome_seq", 0))
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:900")
	sittings = int(dd.get("sittings", 0))
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:901")
	sat_for = int(dd.get("sat_for", 0))
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:902")
	apply_effects()
	zzt = LoadTrace.zz(zzt, "valley_council.gd load_shared_dict:903")
	return {"ok": true, "error": ""}


func to_dict(slot: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot < 0 or not _slots.has(slot):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd to_dict:909")
	var st: Dictionary = _slots[slot]
	zzt = LoadTrace.zz(zzt, "valley_council.gd to_dict:910")
	var lob: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd to_dict:911")
	var ks := (st["lobbied"] as Dictionary).keys()
	zzt = LoadTrace.zz(zzt, "valley_council.gd to_dict:912")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_council.gd to_dict:913")
	for k: Variant in ks:
		var ids: Array = []
		for c: Variant in ((st["lobbied"] as Dictionary)[k] as Array):
			ids.append(str(int(c)))   # Chronicle person ids are 64-bit: strings in JSON
		lob[String(k)] = ids
	zzt = LoadTrace.zz(zzt, "valley_council.gd to_dict:918")
	return {"schema_version": SCHEMA_VERSION, "lobbied": lob, "dues_paid": int(st["dues_paid"]),
		"spoken": (st["spoken"] as Dictionary).duplicate(true)}


func from_dict(slot: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot is int):
		return {"ok": false, "error": "PROG.faction_council needs a slot"}
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:925")
	var s := int(slot)
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:926")
	if not (d is Dictionary):
		return {"ok": false, "error": "PROG[%d].faction_council is not a Dictionary" % s}
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:928")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:929")
	if dd.is_empty():
		_slots.erase(s)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:932")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION or not (dd.get("lobbied") is Dictionary):
		return {"ok": false, "error": "PROG[%d].faction_council: bad schema" % s}
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:934")
	var lob: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:935")
	for k: Variant in (dd["lobbied"] as Dictionary).keys():
		var ids: Array = []
		var raw: Variant = (dd["lobbied"] as Dictionary)[k]
		if raw is Array:
			for c: Variant in raw:
				ids.append(String(c).to_int() if c is String else int(c))
		lob[String(k)] = ids
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:942")
	var spoken: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:943")
	for k: Variant in (dd.get("spoken", {}) as Dictionary if dd.get("spoken", {}) is Dictionary else {}):
		var w: Variant = (dd["spoken"] as Dictionary)[k]
		if w is Dictionary and String((w as Dictionary).get("side", "")) in ["aye", "nay"] and (w as Dictionary).get("sway") is Dictionary:
			var sway: Dictionary = {}
			for ck: Variant in ((w as Dictionary)["sway"] as Dictionary):
				sway[String(ck)] = int(((w as Dictionary)["sway"] as Dictionary)[ck])
			spoken[String(k)] = {"side": String((w as Dictionary)["side"]), "sway": sway}
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:950")
	_slots[s] = {"lobbied": lob, "dues_paid": int(dd.get("dues_paid", 0)), "spoken": spoken}
	zzt = LoadTrace.zz(zzt, "valley_council.gd from_dict:951")
	return {"ok": true, "error": ""}
