class_name DirectiveDesk
extends RefCounted
## The realm's directive desk (GAME_PLAN §1 P5, §4.5): "as a leader you give directives (raise taxes, make peace)
## that bias the AI". Per player slot it says which directives the slot's person may issue and submits them as
## commands; Chronicle is the authority (OP_P_DIRECTIVE, chronicle/src/players.cpp), this desk only explains and
## routes.
##
## Who may issue (the mapping between Chronicle's rule and the GDScript faction rank):
##   Chronicle (authoritative, `Chronicle.directive_check`): a living person sworn to the realm (liege) who is its
##     ruler or heir, holds an office, has a ruler/heir/noble/official role, or has fame >= politics.directive_min_fame;
##     one decree of each kind at a time (per town for walls and wars; raising the taxes repeals a lowering and the
##     reverse); make peace needs a war, muster needs coin, build a wall needs an own town
##     below politics.directive_wall_max and politics.directive_wall_cost in the treasury.
##   FactionLedger (GDScript): a commoner whose only Chronicle standing is fame must also hold rank Elder (index 4,
##     the rank that unlocks "Sponsor Decree") in the realm's ledger faction `chron_realm_<serial>`. A person who
##     holds Chronicle office, crown or a noble/official role (an adopted notable) is an officer by birth and needs
##     no ledger rank.
## Results are visible: the PolicyEnacted event (notice board, news, the station's notice), and the realm's
## treasury, tax rate, host and walls in the F11 Chronicle book (ChronicleBook realm line, `get_realm_policy`).
##
## MULTIPLAYER_READY: every call names a player slot; the command goes through the session's CommandBus (slot owns
## actor, client_seq) and on to Chronicle.submit_directive with the slot's Chronicle client_seq. No singletons.

const OP := &"realm_directive"
const UNLOCK_RANK_INDEX := 4            # FactionLedger.RANK_LADDER "elder"
const UNLOCK_RANK_LABEL := "Elder"

## Directive kinds in Chronicle order (DirectiveKind, core_tokens.h): id, kind, player-facing words.
## "price": what the measure costs while it holds (the card shows it with the hint, after the sum the Chronicle will
## take from the treasury at once: price_words). Several measures hold at once,
## one of each kind (Chronicle directive_check); raising the taxes repeals a lowering and the reverse.
const KINDS: Array[Dictionary] = [
	{"id": "raise_taxes", "kind": 1, "label": "Raise the taxes", "hint": "More coin for the treasury", "price": "the towns grow restless"},
	{"id": "lower_taxes", "kind": 2, "label": "Lower the taxes", "hint": "The towns grow calmer; ends a raise", "price": "less coin for the treasury"},
	{"id": "make_peace", "kind": 3, "label": "Seek peace", "hint": "The court leans toward ending its wars", "price": "the court is seen to want terms"},
	{"id": "muster", "kind": 4, "label": "Muster the levies", "hint": "The host is called up at once and kept under arms", "price": "the treasury keeps the host"},
	{"id": "build_wall", "kind": 5, "label": "Raise the town walls", "hint": "The town's walls rise one level", "price": "the treasury pays the masons"},
	{"id": "declare_war", "kind": 6, "label": "Declare war", "hint": "Only the ruler declares war, on a realm that borders yours; the host follows", "price": "their realm answers in arms"},
]
## VISION section 2.1 (owner direction 2026-12-21): a ruler's war. One choice per bordering realm, "declare_war:<town>".
const WAR_ID := "declare_war"
## Cloud U: a small crown's league against a neighbour that outweighs it (Chronicle DIR_CALL_LEAGUE). One choice for each such
## neighbour, "call_league:<town>"; applied at once.
const LEAGUE_ID := "call_league"
## "leave_league:<town>": out of the league against that town's realm (Chronicle DIR_LEAVE_LEAGUE); the answer to a call to arms he will not follow.
const LEAVE_ID := "leave_league"
const LEAVE_KIND := 15
## Envoys in peace, "<id>:<town of the realm they ride to>" (Chronicle DIR_ENVOY_GIFT, DIR_ENVOY_PACT, DIR_BREAK_PACT; EnvoyDesk's card).
const ENVOY_KINDS := {"envoy_gift": 16, "envoy_pact": 17, "break_pact": 18, "pay_demand": 19, "send_home": 20}
const LEAGUE_KIND := 14


## The decree kind of an option id: "declare_war:<town>" -> "declare_war"; every other id is its own kind.
static func kind_of(directive_id: String) -> String:
	var zzt := Time.get_ticks_usec()
	return directive_id.get_slice(":", 0)


## True when `directive_id` names a realm decree (with or without a target).
static func is_directive(directive_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for k: Dictionary in KINDS:
		if String(k["id"]) == directive_id:
			return true
	zzt = LoadTrace.zz(zzt, "directive_desk.gd is_directive:63")
	if directive_id.begins_with("terms_") and directive_id.get_slice(":", 1).is_valid_int():
		return TERMS.any(func(t: Dictionary) -> bool: return String(t["id"]) == kind_of(directive_id))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd is_directive:65")
	if ENVOY_KINDS.has(kind_of(directive_id)):
		return directive_id.get_slice(":", 1).is_valid_int()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd is_directive:67")
	return (directive_id.begins_with(WAR_ID + ":") or directive_id.begins_with(LEAGUE_ID + ":") or directive_id.begins_with(LEAVE_ID + ":")) and directive_id.get_slice(":", 1).is_valid_int()


## Chronicle refusal tokens (DirectiveReject) in the words a player reads.
const REASONS := {
	"no_actor": "You cannot give orders now.",
	"bad_kind": "There is no such decree.",
	"bad_realm": "You serve no realm that can be ordered.",
	"not_sworn": "You are not sworn to this realm.",
	"not_officer": "The court does not heed you: you hold no office and your name is not yet known.",
	"active": "A decree of this kind already holds.",
	"at_peace": "The realm is at peace.",
	"treasury": "The treasury cannot pay for it.",
	"bad_settlement": "This town does not belong to the realm.",
	"walls_max": "This town's walls are already as high as they go.",
	"rank": "Your standing in the realm's ledger is too low (needs %s)." % UNLOCK_RANK_LABEL,
	"no_slot": "That player slot is not in the world.",
	"no_binding": "This Chronicle cannot take decrees.",
	"not_ruler": "Only the ruler can declare war.",
	"not_neighbour": "That realm does not border yours.",
	"at_war": "You are already at war with them.",
	"pacted": "A pact binds you to them: no war can be declared while it holds.",
	"no_neighbour": "No realm borders yours.",
	"cant_feed": "The treasury cannot keep another host: a second war needs a season's upkeep for every war.",
	"terms": "They will not hear of these terms now.",
	"no_partner": "Nobody who fears them has a free hand to answer.",
	"not_feared": "They do not outweigh your realm.",
	"cold": "Their ruler does not think well enough of you.",
}

## Terms of peace (cloud U, AUDIT_2 #1): Chronicle directive kinds 7-11, applied at once (players.cpp terms_check
## decides by the war's score: battles won less lost, and two for each town taken). One choice per open term and war,
## "terms_<token>:<enemy town>"; the label says the price.
static var TERMS: Array[Dictionary] = [
	{"id": "terms_take_tribute", "kind": 8, "label": ValleyWarCampaign.words("terms_take_tribute.label"), "price": "the court is pleased; theirs is shamed"},
	{"id": "terms_take_town", "kind": 10, "label": "Make peace with %s: they give up %s", "price": ValleyWarCampaign.words("terms_take_town.price")},
	{"id": "terms_white", "kind": 7, "label": "Make peace with %s; nothing changes hands", "price": "the war ends; its cost is not repaid"},
	{"id": "terms_pay_tribute", "kind": 9, "label": ValleyWarCampaign.words("terms_pay_tribute.label"), "price": ValleyWarCampaign.words("terms_pay_tribute.price")},
	{"id": "terms_recall_war", "kind": 12, "label": ValleyWarCampaign.words("terms_recall_war.label"), "price": ValleyWarCampaign.words("terms_recall_war.price")},
	{"id": "terms_cede_town", "kind": 11, "label": "Buy peace from %s with the town of %s", "price": ValleyWarCampaign.words("terms_cede_town.price")},
]

var session: Object = null              # ValleySession (duck-typed: chronicle, game_session, progression, slot_locations)
var _sink: Callable = Callable()
var _prev_sink: Callable = Callable()
var _results: Dictionary = {}           # player_slot -> last issue() result


func _init(p_session: Object = null) -> void:
	var zzt := Time.get_ticks_usec()
	session = p_session
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _init:117")
	CommandOps.register(OP, CommandOps.Route.SIM, ["kind", "settlement"])


func _chronicle() -> Object:
	var zzt := Time.get_ticks_usec()
	return session.get(&"chronicle") as Object if session != null else null


## The Chronicle person of `player_slot` (0 if the slot has not joined).
func person_of(player_slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd person_of:127")
	if ch == null:
		return 0
	zzt = LoadTrace.zz(zzt, "directive_desk.gd person_of:129")
	for row_v: Variant in ch.call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == player_slot and bool(row.get("active", false)):
			return int(row.get("person", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd person_of:133")
	return 0


func _chronicle_seq(player_slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	for row_v: Variant in _chronicle().call(&"players"):
		var row: Dictionary = row_v
		if int(row.get("slot", -1)) == player_slot:
			return int(row.get("last_client_seq", 0)) + 1
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _chronicle_seq:141")
	return 1


## The settlement a build_wall from this slot fortifies: where the slot stands.
func home_settlement(player_slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var locs: Variant = session.get(&"slot_locations") if session != null else null
	zzt = LoadTrace.zz(zzt, "directive_desk.gd home_settlement:147")
	if locs is Dictionary and (locs as Dictionary).has(player_slot):
		return int((locs as Dictionary)[player_slot])
	zzt = LoadTrace.zz(zzt, "directive_desk.gd home_settlement:149")
	return int(session.get(&"active_settlement_id")) if session != null else 0


## The slot's ledger rank in the realm (FactionLedger key chron_realm_<serial>), -1 when unknown.
func ledger_rank(player_slot: int, faction_id: int) -> int:
	var zzt := Time.get_ticks_usec()
	var prog: Object = session.get(&"progression") as Object if session != null else null
	zzt = LoadTrace.zz(zzt, "directive_desk.gd ledger_rank:155")
	if prog == null or faction_id == 0:
		return -1
	zzt = LoadTrace.zz(zzt, "directive_desk.gd ledger_rank:157")
	var ledger: Object = prog.get(&"faction_ledger") as Object
	zzt = LoadTrace.zz(zzt, "directive_desk.gd ledger_rank:158")
	if ledger == null:
		return -1
	zzt = LoadTrace.zz(zzt, "directive_desk.gd ledger_rank:160")
	var serial := 0
	zzt = LoadTrace.zz(zzt, "directive_desk.gd ledger_rank:161")
	for r_v: Variant in _chronicle().call(&"get_realms"):
		if int((r_v as Dictionary).get("id", 0)) == faction_id:
			serial = int((r_v as Dictionary).get("serial", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd ledger_rank:164")
	var rep: Dictionary = ledger.call(&"get_faction_rep", player_slot, "chron_realm_%d" % serial)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd ledger_rank:165")
	return int(rep.get("rank_index", -1)) if not rep.is_empty() else -1


## The realm numbers a player reads before and after a decree (P3: every number visible).
func realm_state(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:171")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:172")
	if ch == null or pid == 0 or not ch.has_method(&"directive_check"):
		return {}
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:174")
	var chk: Dictionary = ch.call(&"directive_check", pid, 1, 0)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:175")
	var fid := int(chk.get("faction", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:176")
	if fid == 0:
		return {"faction": 0}
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:178")
	var pol: Dictionary = ch.call(&"get_realm_policy", fid)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:179")
	pol["fame"] = float(chk.get("fame", 0.0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:180")
	pol["min_fame"] = float(chk.get("min_fame", 1.0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:181")
	pol["officer"] = bool(chk.get("officer", false))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:182")
	pol["station"] = bool(chk.get("station", false))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:183")
	pol["rank"] = ledger_rank(player_slot, fid)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd realm_state:184")
	return pol


## Every directive kind for `player_slot`: {id, kind, label, hint, enabled, reason, reason_text}.
func options(player_slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "directive_desk.gd options:190")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd options:191")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd options:192")
	var held := decrees_in_force(player_slot) if pid != 0 and ch != null and ch.has_method(&"directive_check") else []
	zzt = LoadTrace.zz(zzt, "directive_desk.gd options:193")
	for k: Dictionary in KINDS:
		if String(k["id"]) == WAR_ID:
			out.append_array(_war_options(player_slot, k))
			out.append_array(league_options(player_slot))
			out.append_array(terms_options(player_slot))
			continue
		var row := k.duplicate()
		var quote := {}
		var why := ""
		if ch == null or not ch.has_method(&"directive_check"):
			why = "no_binding"
		elif pid == 0:
			why = "no_slot"
		else:
			var target := home_settlement(player_slot) if String(k["id"]) == "build_wall" else 0
			var chk: Dictionary = ch.call(&"directive_check", pid, int(k["kind"]), target)
			quote = chk
			why = "" if bool(chk.get("ok", false)) else String(chk.get("reason", "bad_kind"))
			if why == "" or why == "active" or why == "at_peace" or why == "treasury" or why == "walls_max" or why == "bad_settlement":
				# The officer test passed in Chronicle; a commoner directing by fame alone also needs the ledger rank.
				# `station`: office, crown, heir or a noble/official role (Chronicle) - an officer by birth needs no rank.
				if not bool(chk.get("station", false)) and ledger_rank(player_slot, int(chk.get("faction", 0))) < UNLOCK_RANK_INDEX:
					why = "rank"
		row["enabled"] = why == ""
		row["reason"] = why
		row["reason_text"] = _reason_with_days(why, String(k["id"]), held)
		row["cost"] = int(quote.get("cost", 0))
		row["hint"] = "%s. Price: %s." % [String(k["hint"]), price_text(player_slot, String(k["id"]), price_words(k, quote), quote)]
		out.append(row)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd options:222")
	return out


## A decree's price in words: the sum the Chronicle takes from the treasury when it is enacted, then what it costs
## while it holds. `quote` is the Chronicle's own answer (directive_check / war_targets: "cost" and "host", the figure
## its applier charges), never reckoned here; an older binding without it leaves the words alone.
static func price_words(k: Dictionary, quote: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var cost := int(quote.get("cost", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_words:230")
	var host := int(quote.get("host", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_words:231")
	if cost <= 0:
		return String(k["price"])
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_words:233")
	if host > 0:
		return "%d from the treasury to raise %d men; %s" % [cost, host, String(k["price"])]
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_words:235")
	return "%d from the treasury; %s" % [cost, String(k["price"])]


const COIN_PER_MAN := 2                 # Chronicle raise_realm_army: the treasury pays this for each man called up
const HOST_MIN_MEN := 40                # raise_realm_army raises no host smaller than this
const LEVY_PER_THOUSAND := 25           # apply_directive: the men a realm can call, before cohesion and the muster


## The price of a decree in numbers, for its card before the click (AUDIT_2 lord R3-L2; cloud W). The sums follow
## chronicle/src/players.cpp apply_directive; a decree this cannot reckon keeps its words (`fallback`). Where the Chronicle
## itself names the sum (`quote`, price_words) that one is told, with what the treasury holds beside it: one source.
func price_text(player_slot: int, directive_id: String, fallback: String, quote: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var rs := realm_state(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_text:248")
	if int(rs.get("faction", 0)) == 0 or not rs.has("treasury") or _dw("held") == "":
		return fallback                 # no realm to reckon with, or a theme without the words
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_text:250")
	var held := _dw("held") % int(rs["treasury"])
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_text:251")
	if int(quote.get("cost", 0)) > 0:
		return "%s; %s" % [fallback, held]
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_text:253")
	match directive_id:
		"build_wall":
			return _dw("wall") % [int(RealmKnobs.value(session, RealmKnobs.DIRECTIVE_WALL_COST)), held]
		"muster":
			if int(rs.get("army_troops", 0)) > 0:
				return _dw("muster_kept") % int(rs["army_troops"])
			var men := muster_men(player_slot, rs)
			if men < HOST_MIN_MEN:
				return _dw("muster_none")
			return _dw("muster") % [men * COIN_PER_MAN, men, COIN_PER_MAN, held]
		"raise_taxes", "lower_taxes":
			var up := directive_id == "raise_taxes"
			var base := float(rs.get("tax_rate", 0.0))
			for d_v: Variant in (rs.get("directives", []) as Array):
				match String((d_v as Dictionary).get("kind_token", "")):
					"raise_taxes":
						base /= maxf(0.01, float(RealmKnobs.value(session, RealmKnobs.DIRECTIVE_TAX_RAISE)))
					"lower_taxes":
						base /= maxf(0.01, float(RealmKnobs.value(session, RealmKnobs.DIRECTIVE_TAX_LOWER)))
			var to := base * float(RealmKnobs.value(session, RealmKnobs.DIRECTIVE_TAX_RAISE if up else RealmKnobs.DIRECTIVE_TAX_LOWER))
			var txt := _dw("tax") % [float(rs.get("tax_rate", 0.0)) * 100.0, to * 100.0]
			if up:
				txt += _dw("tax_unrest") % int(round(float(RealmKnobs.value(session, RealmKnobs.DIRECTIVE_UNREST_RAISE)) * 100.0))
			return txt
	zzt = LoadTrace.zz(zzt, "directive_desk.gd price_text:277")
	return fallback


static func _dw(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((ThemeData.table("realm/decree_words.json").get("words", {}) as Dictionary).get(key, ""))


## The men a muster would call up now: the realm's people, its cohesion and the muster's levy, never more than half
## the treasury counts coins.
func muster_men(player_slot: int, rs: Dictionary = {}) -> int:
	var zzt := Time.get_ticks_usec()
	if rs.is_empty():
		rs = realm_state(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd muster_men:289")
	var pop := 0
	zzt = LoadTrace.zz(zzt, "directive_desk.gd muster_men:290")
	for r_v: Variant in _chronicle().call(&"get_realms"):
		if int((r_v as Dictionary).get("id", 0)) == int(rs.get("faction", 0)):
			pop = int((r_v as Dictionary).get("population", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd muster_men:293")
	var levy := (0.6 + 0.4 * float(rs.get("cohesion", 0.0))) * float(RealmKnobs.value(session, RealmKnobs.DIRECTIVE_MUSTER_LEVY))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd muster_men:294")
	return clampi(int(floor(float(pop * LEVY_PER_THOUSAND / 1000) * levy)), 0, maxi(0, int(float(rs.get("treasury", 0.0)) / 2.0)))


## The decrees the slot's realm holds now (Chronicle get_realm_policy "directives"; an older binding gives one).
func decrees_in_force(player_slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var rs := realm_state(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd decrees_in_force:300")
	if rs.get("directives") is Array:
		return rs["directives"] as Array
	zzt = LoadTrace.zz(zzt, "directive_desk.gd decrees_in_force:302")
	return [rs["directive"]] if rs.get("directive") is Dictionary else []


## "A decree of this kind already holds (172 days left)." for a refusal by kind; any other reason in plain words.
func _reason_with_days(why: String, kind_id: String, held: Array, target: int = 0) -> String:
	var zzt := Time.get_ticks_usec()
	var text := String(REASONS.get(why, why))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _reason_with_days:308")
	if why != "active":
		return text
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _reason_with_days:310")
	for d_v: Variant in held:
		var d: Dictionary = d_v
		if String(d.get("kind_token", "")) == kind_of(kind_id) and (target == 0 or int(d.get("target", 0)) == target):
			return "%s (%d days left)." % [text.trim_suffix("."), int(d.get("days_left", 0))]
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _reason_with_days:314")
	return text


## The declare-war choices: one per bordering realm ({id "declare_war:<town>", label "Declare war on <realm>", ...}),
## or one refused row when the slot's person cannot declare war or no realm borders theirs.
func _war_options(player_slot: int, k: Dictionary) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _war_options:321")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _war_options:322")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _war_options:323")
	var why := "no_binding" if ch == null or not ch.has_method(&"war_targets") else ("no_slot" if pid == 0 else "")
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _war_options:324")
	if why == "":
		var targets := targets_of(ch, pid)
		for t: Dictionary in targets:
			var row := k.duplicate()
			row["id"] = "%s:%d" % [WAR_ID, int(t.get("settlement", 0))]
			row["label"] = "Declare war on %s" % String(t.get("realm_name", ""))
			row["realm_name"] = String(t.get("realm_name", ""))
			row["town_name"] = String(t.get("town", ""))
			row["cost"] = int(t.get("cost", 0))
			row["hint"] = "%s borders your realm; the host follows. Price: %s." % [String(t.get("town", "")), price_words(k, t)]
			if t.has("cost_now"):           # cloud U: the price in numbers, before the click
				row["hint"] = war_price_text(t)
				row["cost_now"] = int(t.get("cost_now", 0))
				row["upkeep_week"] = int(t.get("upkeep_week", 0))
			var r := "" if bool(t.get("ok", false)) else String(t.get("reason", "bad_kind"))
			row["enabled"] = r == ""
			row["reason"] = r
			row["reason_text"] = _reason_with_days(r, WAR_ID, decrees_in_force(player_slot) if r == "active" else [], int(t.get("settlement", 0)))
			if r == "cant_feed":
				row["reason_text"] = ValleyWarCampaign.words("cant_feed") % [
					int(t.get("feed_need", 0)), int(t.get("treasury", 0))]
			elif r == "pacted":
				row["reason_text"] = ValleyWarCampaign.words("pacted")
			row["target"] = int(t.get("settlement", 0))
			row["realm_name"] = String(t.get("realm_name", ""))
			row["town"] = String(t.get("town", ""))
			out.append(row)
		if targets.is_empty():
			why = "no_neighbour"
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _war_options:353")
	if out.is_empty():
		var row := k.duplicate()
		row["enabled"] = false
		row["reason"] = why
		row["reason_text"] = String(REASONS.get(why, why))
		out.append(row)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _war_options:359")
	return out


## The bordering realms a war can name (Chronicle.war_targets), each with the men it would send: the Chronicle counts the
## levy still at home, and that is none for a realm whose host is out already (`enemy_out`): then the host is what comes.
static func targets_of(ch: Object, pid: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = ch.call(&"war_targets", pid)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd targets_of:366")
	for t: Dictionary in out:
		var host := int((ch.call(&"get_realm_policy", int(t.get("realm", 0))) as Dictionary).get("army_troops", 0))
		if host > 0:
			t["enemy_levy"] = host
			t["enemy_out"] = true
	zzt = LoadTrace.zz(zzt, "directive_desk.gd targets_of:371")
	return out


## The leagues a ruler may call: one row for each bordering realm that outweighs his, with those who would answer, their
## men and the price; or, once called, those bound to him (not enabled: it stands).
func league_options(player_slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "directive_desk.gd league_options:378")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd league_options:379")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd league_options:380")
	if ch == null or pid == 0 or not ch.has_method(&"war_targets"):
		return out
	zzt = LoadTrace.zz(zzt, "directive_desk.gd league_options:382")
	for t: Dictionary in targets_of(ch, pid):
		var why := String(t.get("league_reason", "not_feared"))
		if why in ["not_feared", "not_ruler", "bad_settlement"]:
			continue
		var bound: Array = t.get("league", [])
		var would: Array = t.get("league_would", [])
		var them := String(t.get("realm_name", ""))
		var row := {"id": "%s:%d" % [LEAGUE_ID, int(t.get("settlement", 0))], "kind": LEAGUE_KIND, "label": ValleyWarCampaign.words("league.label") % them,
			"realm_name": them, "target": int(t.get("settlement", 0)), "cost": int(t.get("league_cost", 0)), "enabled": bool(t.get("league_ok", false)),
			"reason": "" if bool(t.get("league_ok", false)) else why, "would": would, "bound": bound}
		row["hint"] = ValleyWarCampaign.words("league.price") % [int(t.get("league_realms", would.size())), answer_names(would), answer_men(would), int(t.get("own_men", 0)), int(t.get("enemy_levy", 0)), them,
			int(t.get("league_cost", 0)), int(t.get("treasury", 0)), them]
		row["reason_text"] = ""
		if not bound.is_empty():
			row["hint"] = ValleyWarCampaign.words("league.stands_hint") % [int(t.get("league_realms", bound.size())), answer_names(bound), answer_men(bound)]
			row["label"] = ValleyWarCampaign.words("league.label_stands") % them
			row["reason_text"] = ValleyWarCampaign.words("league.stands")
		elif row["reason"] != "":
			row["reason_text"] = String(REASONS.get(why, why))
			if would.is_empty():
				row["hint"] = row["reason_text"]
		out.append(row)
		if not bound.is_empty():
			out.append({"id": "%s:%d" % [LEAVE_ID, int(t.get("settlement", 0))], "kind": LEAVE_KIND, "label": ValleyWarCampaign.words("league.leave") % them, "realm_name": them,
				"target": int(t.get("settlement", 0)), "enabled": true, "reason": "", "reason_text": "", "hint": ValleyWarCampaign.words("league.leave_hint")})
	zzt = LoadTrace.zz(zzt, "directive_desk.gd league_options:407")
	return out


## The calls to arms of league partners the slot's ruler has not answered (Chronicle.war_calls).
func calls(player_slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd calls:413")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd calls:414")
	return ch.call(&"war_calls", pid) if ch != null and pid != 0 and ch.has_method(&"war_calls") else []


## True when the slot's person wears the crown of the realm he is sworn to.
func is_ruler(player_slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd is_ruler:420")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd is_ruler:421")
	return ch != null and pid != 0 and (ch.call(&"get_realms") as Array).any(func(r: Dictionary) -> bool: return int(r.get("leader", 0)) == pid and bool(r.get("alive", false)))


## The courts the slot's ruler may send to (Chronicle.envoys); empty for one who does not rule.
func courts(player_slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd courts:427")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd courts:428")
	return ch.call(&"envoys", pid) if ch != null and pid != 0 and ch.has_method(&"envoys") else []


## The embassies that wait for the slot's ruler (Chronicle.embassies).
func embassies(player_slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd embassies:434")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd embassies:435")
	return ch.call(&"embassies", pid) if ch != null and pid != 0 and ch.has_method(&"embassies") else []


## Issues directive `directive_id` for `player_slot`. Goes CommandBus -> Chronicle.submit_directive; with
## opts.apply_now (default true) the Chronicle runs one minute so P0 applies it and the result can be read at once.
## Returns {ok, reason, reason_text, event_id, text, directive, realm}.
func issue(player_slot: int, directive_id: String, opts: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var kind_row := {}
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:443")
	var war_town := 0
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:444")
	if ENVOY_KINDS.has(kind_of(directive_id)):
		war_town = int(directive_id.get_slice(":", 1))
		kind_row = {"id": kind_of(directive_id), "kind": int(ENVOY_KINDS[kind_of(directive_id)])}
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:447")
	if directive_id.begins_with(WAR_ID + ":") or directive_id.begins_with(LEAGUE_ID + ":") or directive_id.begins_with(LEAVE_ID + ":") or directive_id.begins_with("terms_"):
		war_town = int(directive_id.get_slice(":", 1))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:449")
	for k: Dictionary in TERMS:
		if String(k["id"]) == kind_of(directive_id):
			kind_row = k
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:452")
	for k: Dictionary in KINDS:
		if String(k["id"]) == directive_id or (directive_id.begins_with(WAR_ID + ":") and String(k["id"]) == WAR_ID):
			kind_row = k
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:455")
	if directive_id.begins_with(LEAGUE_ID + ":"):
		kind_row = {"id": LEAGUE_ID, "kind": LEAGUE_KIND}
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:457")
	if directive_id.begins_with(LEAVE_ID + ":"):
		kind_row = {"id": LEAVE_ID, "kind": LEAVE_KIND}
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:459")
	if kind_row.is_empty():
		return _fail(player_slot, "bad_kind")
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:461")
	for o: Dictionary in options(player_slot):
		if String(o["id"]) == directive_id and not bool(o["enabled"]):
			return _fail(player_slot, String(o["reason"]))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:464")
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:465")
	var gs: Object = session.get(&"game_session") as Object
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:466")
	var target := int(opts.get("settlement_id", home_settlement(player_slot) if directive_id == "build_wall" else war_town))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:467")
	var ev_before := int(ch.call(&"event_count"))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:468")
	var rej_before: int = (ch.call(&"directive_rejections", 0) as Array).size()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:469")
	_ensure_sink(gs)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:470")
	var bus: CommandBus = gs.get(&"bus") as CommandBus if gs != null else null
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:471")
	var bus_slots: PlayerSlots = bus.slots if bus != null else null
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:472")
	if bus != null and bus_slots != null and bus_slots.is_active(player_slot):
		var seq := int(bus_slots.row(player_slot).get("last_client_seq", 0)) + 1
		var cmd := GameCommand.make(bus_slots.person_of(player_slot), OP, {"kind": int(kind_row["kind"]), "settlement": target}, player_slot, seq)
		var err := bus.submit(cmd)
		if err != "":
			return _fail(player_slot, err)
		bus.flush()
	else:
		_to_chronicle(player_slot, int(kind_row["kind"]), target)     # no bus slot (a bare Chronicle test host)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:481")
	if bool(opts.get("apply_now", true)):
		# get_tick is the last minute that was stepped, up to an hour behind the valley's clock: the order is taken at
		# the first minute not yet passed, so the Chronicle goes on, minute by minute, until the court has answered.
		var t0 := int(ch.call(&"get_tick"))
		for i in range(1, 62):
			ch.call(&"run_to_tick", t0 + i)
			if int(ch.call(&"get_tick")) > t0:
				break
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:489")
	var res := {"ok": false, "directive": directive_id}
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:490")
	for ev_v: Variant in ch.call(&"events_since", ev_before, 0.0, false):
		var ev: Dictionary = ev_v
		if String(_event_kind_name(int(ev.get("kind", 0)))) == "PolicyEnacted":
			res["ok"] = true
			res["event_id"] = int(ev.get("id", 0))
			res["text"] = RealmLawBook.with_motive(session, ev, _body(String(ev.get("text", "")), int(ev.get("tick", 0))))
			res["place"] = int(ev.get("place", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:497")
	if not bool(res["ok"]):
		var rej: Array = ch.call(&"directive_rejections", 0)
		var why := String((rej.back() as Dictionary).get("reason", "pending")) if rej.size() > rej_before else "pending"
		res["reason"] = why
		res["reason_text"] = String(REASONS.get(why, "The order is on its way to the court."))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:502")
	res["realm"] = realm_state(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:503")
	_results[player_slot] = res
	zzt = LoadTrace.zz(zzt, "directive_desk.gd issue:504")
	return res


func last_result(player_slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (_results.get(player_slot, {}) as Dictionary).duplicate(true)


func _fail(player_slot: int, why: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var r := {"ok": false, "reason": why, "reason_text": String(REASONS.get(why, why))}
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _fail:513")
	_results[player_slot] = r
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _fail:514")
	return r


## Chains the session's SIM sink: realm_directive commands go to Chronicle, every other op where it went before.
func _ensure_sink(gs: Object) -> void:
	var zzt := Time.get_ticks_usec()
	if gs == null:
		return
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _ensure_sink:521")
	var bus: CommandBus = gs.get(&"bus") as CommandBus
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _ensure_sink:522")
	if bus == null:
		return
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _ensure_sink:524")
	if bus.sink_has(self):
		return
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _ensure_sink:526")
	_prev_sink = bus.sim_sink
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _ensure_sink:527")
	_sink = _on_sim_command
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _ensure_sink:528")
	bus.sim_sink = _sink


func _on_sim_command(cmd: GameCommand) -> void:
	var zzt := Time.get_ticks_usec()
	if cmd.op == OP:
		_to_chronicle(cmd.slot, int(cmd.args.get("kind", 0)), int(cmd.args.get("settlement", 0)))
		return
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _on_sim_command:535")
	if _prev_sink.is_valid():
		_prev_sink.call(cmd)


func _to_chronicle(player_slot: int, kind: int, target: int) -> void:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _to_chronicle:541")
	if ch == null or not ch.has_method(&"submit_directive"):
		return
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _to_chronicle:543")
	ch.call(&"submit_directive", person_of(player_slot), player_slot, kind, target, _chronicle_seq(player_slot))


static func _event_kind_name(kind: int) -> StringName:
	var zzt := Time.get_ticks_usec()
	var kinds: Array = (load("res://people/people_enums.gd") as GDScript).get(&"EVENT_KINDS")
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _event_kind_name:548")
	return kinds[kind] if kind >= 0 and kind < kinds.size() else &""


static func _body(text: String, tick: int) -> String:
	var zzt := Time.get_ticks_usec()
	var fmt: GDScript = load("res://core/chronicle_format.gd")
	zzt = LoadTrace.zz(zzt, "directive_desk.gd _body:553")
	return String((fmt.call(&"parse_event_line", text, tick) as Dictionary).get("body", text))


# ------------------------------------------------------------------ cloud U: a war's price and its terms

## The declare-war row's hint in numbers: "Price: 366 from the treasury now (183 men at 2 a man), about 1281 a week while it
## lasts; Corobrook calls out about 56 men. The treasury holds 25830."
static func war_price_text(t: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var txt := ValleyWarCampaign.words("war_price_out" if bool(t.get("enemy_out", false)) else "war_price") % [
		String(t.get("town", "")), int(t.get("cost_now", 0)), int(t.get("levy", 0)), int(t.get("upkeep_week", 0)),
		String(t.get("realm_name", "their realm")), int(t.get("enemy_levy", 0)), int(t.get("treasury", 0))]
	zzt = LoadTrace.zz(zzt, "directive_desk.gd war_price_text:564")
	var answer: Array = t.get("answer", [])
	zzt = LoadTrace.zz(zzt, "directive_desk.gd war_price_text:565")
	if not answer.is_empty():
		txt += ValleyWarCampaign.words("war_price_answer") % [answer_names(answer), int(t.get("enemy_levy", 0)) + answer_men(answer), int(t.get("own_men", 0))]
	zzt = LoadTrace.zz(zzt, "directive_desk.gd war_price_text:567")
	var bound: Array = t.get("league", [])
	zzt = LoadTrace.zz(zzt, "directive_desk.gd war_price_text:568")
	if not bound.is_empty():
		txt += ValleyWarCampaign.words("league.beside") % [answer_names(bound), answer_men(bound)]
	zzt = LoadTrace.zz(zzt, "directive_desk.gd war_price_text:570")
	if int(t.get("wars", 0)) > 0:
		txt += ValleyWarCampaign.words("war_price_second") % int(t.get("feed_need", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd war_price_text:572")
	return txt


## The realms of an "answer" list ([{realm, realm_name, men}], Chronicle war_targets / war_terms) in one phrase.
static func answer_names(answer: Array) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyWarCampaign.words("answer_join").join(PackedStringArray(answer.map(func(a: Dictionary) -> String: return String(a.get("realm_name", "")))))


static func answer_men(answer: Array) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "directive_desk.gd answer_men:582")
	for a: Dictionary in answer:
		n += int(a.get("men", 0))
	zzt = LoadTrace.zz(zzt, "directive_desk.gd answer_men:584")
	return n


## The realm's wars with their score and terms (Chronicle.war_terms), [] without a binding or a person.
func wars(player_slot: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var ch := _chronicle()
	zzt = LoadTrace.zz(zzt, "directive_desk.gd wars:590")
	var pid := person_of(player_slot)
	zzt = LoadTrace.zz(zzt, "directive_desk.gd wars:591")
	if ch == null or pid == 0 or not ch.has_method(&"war_terms"):
		return []
	zzt = LoadTrace.zz(zzt, "directive_desk.gd wars:593")
	return ch.call(&"war_terms", pid)


## The terms the slot's ruler may offer or accept now: one enabled row per open term of each war; for a war with
## none open, one refused row saying why ("No terms yet: ..."). Only the ruler is shown terms.
func terms_options(player_slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "directive_desk.gd terms_options:600")
	for w_v: Variant in wars(player_slot):
		var w: Dictionary = w_v
		var any := false
		var not_ruler := false
		for t_v: Variant in (w.get("terms", []) as Array):
			var t: Dictionary = t_v
			if String(t.get("reason", "")) == "not_ruler":
				not_ruler = true
			if not bool(t.get("ok", false)):
				continue
			for k: Dictionary in TERMS:
				if int(k["kind"]) != int(t.get("kind", 0)):
					continue
				var label := String(k["label"])
				var en := String(w.get("realm_name", "them"))
				var tn := String(t.get("town_name", ""))
				label = label % ([en, int(t.get("amount", 0))] if label.count("%d") == 1 else ([en, tn] if label.count("%s") == 2 else [en]))
				out.append({"id": "%s:%d" % [String(k["id"]), int(w.get("town", 0))], "kind": int(k["kind"]), "label": label,
					"hint": "%s. The war's score: %s. Price: %s." % [_score_text(w), str(int(w.get("score", 0))), String(k["price"])],
					"enabled": true, "reason": "", "reason_text": "", "amount": int(t.get("amount", 0)), "realm_name": en,
					"terms": true, "town_name": tn})
				any = true
		if not any and not not_ruler:
			out.append({"id": "terms_none:%d" % int(w.get("town", 0)), "kind": 0, "label": "No terms with %s yet" % String(w.get("realm_name", "them")),
				"hint": "", "enabled": false, "reason": "terms", "terms": true,
				"reason_text": "%s. Terms come after a battle won or lost; an even war may end in a plain peace after a week (%d days so far)." % [
					_score_text(w), int(w.get("days", 0))]})
	zzt = LoadTrace.zz(zzt, "directive_desk.gd terms_options:627")
	return out


static func _score_text(w: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return ValleyWarCampaign.words("score") % [
		int(w.get("days", 0)), String(w.get("realm_name", "them")), int(w.get("won", 0)), int(w.get("lost", 0)),
		int(w.get("took", 0)), int(w.get("gave", 0)), int(w.get("upkeep_day", 0))]
