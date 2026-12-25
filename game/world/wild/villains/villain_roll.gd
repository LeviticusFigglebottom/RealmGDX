class_name VillainRoll
extends RefCounted
## Cloud Y part 2: villains with a life (docs/cloud/y/VILLAINS.md). Bandit chiefs, robber barons, cult leaders,
## usurpers and tyrants cast from real people of the live Chronicle, each with a goal, followers, a lair, a rival, a
## rise and a fall, and a grudge per player slot.
##
## Pure and deterministic: nothing here reads the Chronicle or the scene. ValleyVillains builds a snapshot (snap) of
## the Chronicle's rows and hands it in; the same snapshots and the same player acts give the same villains
## (randomness only through RealmRng keyed by world seed, person, stream, day).
##
## snap: {seed, day, home (settlement id), home_name, realm (the valley's realm id), realm_name,
##        settlements: {sid: {x, z, unrest, name}}, realms: [get_realms rows], notables: [get_notables rows],
##        lairs: [get_sites("lair") rows], kept_out: [role slots the journey's rules leave empty]}
##
## The model (VISION 2.1: regulated, disruptable, bounded):
##   followers f of a villain grow logistically toward the cap of their kind (ignored villains grow):
##       growth = GROWTH_PER_DAY * f * (1 - f / cap)
##   success draws a response: heat h (patrols, a rival, a bounty) builds with the villain's power p = f / cap and
##   fades on its own; heat bites into the band:
##       h' = h + HEAT_GAIN * p - HEAT_DECAY * h          loss = HEAT_BITE * h * f
##   The named mean: growth = loss gives p* = GROWTH / (GROWTH + HEAT_BITE * HEAT_GAIN / HEAT_DECAY) ~ 0.38 of the
##   cap (MEAN_POWER): an ignored villain rises to about there, overshoots a little and settles. A failed raid (a
##   keyed draw that grows with heat) cuts the band. Causes push it off the mean: exposing a villain adds heat (the
##   realm hunts them, they fall within about a month), paying them feeds the band, a won fight against their men
##   cuts it, a ruler's patrols (a tyrant's loyalists) fight the town's resistance.
##   Fall: followers below FALL_SHARE of the cap, or the person dies or loses their seat in the Chronicle. After a
##   fall the kind's place stays empty for VACUUM_DAYS, then a new person rises from the vacuum (bounded:
##   MAX_ACTIVE villains near the valley at once, MAX_HISTORY kept).
##
## Who rules decides who the villain is (cloud PR): where a council or a free city rules (TRADE_RULES, read off the
## realm's own row) there is no throne to abuse or to take. The seat's villain is a syndic who sells his office and the
## plotter is a guild master who buys up the trade; they stand in the same role slots as the tyrant and the usurper.
## The guild master has a door in the town (kinds.<kind>.met "counter") and holds his goods dear while he lasts (dear_bp).
##
## Per player slot (MULTIPLAYER_READY): grudges, evidence, band membership, a captive and the levy week live in
## slots[slot]; the villains themselves are shared world state. Saved as LAIR (mixed): section 255 the villains,
## each slot's section its own grudges.

const SUB_NAME := "villains"
const SCHEMA_VERSION := 1
const DATA_PATH := "surfacing/villains.json"
const TICKS_PER_DAY := 1440

## Trait indices of the Chronicle's Person.traits (chronicle/src/core_tokens.h enum Trait).
const T_BOLD := 0
const T_KIND := 1
const T_HONEST := 2
const T_GREEDY := 3
const T_PIOUS := 4
const T_AMBITIOUS := 5
const T_LOYAL := 6

## Who is cast (fixed rules, named for the doc). Traits are i8 around each culture's mean (spread about 18).
const CRUEL_AT := -12          # a ruler this unkind is a tyrant (about one ruler in four)
const GREEDY_AT := 14          # ... or this greedy
const UNREST_AT := 0.4         # ... or whose valley town is this restless (the town makes the tyrant felt)
const USURP_MARGIN := 30       # a noble whose ambition beats loyalty by this much plots for the seat
const ROBBER_GREED := 5        # an outlaw chief of noble birth this greedy is a robber baron
const OUTLAW_OCCUPANTS: Array[String] = ["raider_hold", ""]   # a lair the Chronicle names no occupant for is held by men
const CULT_OCCUPANTS: Array[String] = ["sect_sanctum"]
## Chronicle role tokens (theme::role_name) and the notable row's realm key, as the binding spells them.
const ROLE_NOBLE := "noble"  # theme-lint: ok (Chronicle role token from get_notables)
const ROLE_CLERIC := "priest"  # theme-lint: ok (Chronicle role token from get_notables)
const FIELD_REALM_OF := "liege"  # theme-lint: ok (get_notables dictionary key)
const NOT_OUTLAWS: Array[String] = ["ruler", "heir", "child", ROLE_CLERIC]
## Realms without a throne (get_realms government tokens), and what a townsman must be to buy up the trade there.
const TRADE_RULES: Array[String] = ["free_city", "council"]
const ROLE_TRADER := "merchant"
const TRADERS: Array[String] = [ROLE_TRADER, "artisan", ROLE_NOBLE]
## How dear the guild master makes his goods at the height of his power (basis points on the stall's price).
const DEAR_BP := 3000
## Role slots, cast in this order; each holds one villain at a time.
const ROLE_SLOTS: Array[String] = ["tyrant", "usurper", "outlaw", "cult"]
const MAX_ACTIVE := 3          # near the valley at once (fun: a few faces the player can learn, never a crowd)
const MAX_HISTORY := 8         # fallen villains kept for the board's memory and the doc's photo list
const MAX_SPENT := 32          # people who were villains once and do not rise again

## The life (named mean and loop, see the header).
const CAP := {"tyrant": 80.0, "usurper": 60.0, "bandit_chief": 30.0, "outlaw_lord": 45.0, "cult_leader": 40.0,
	"syndic": 60.0, "monopolist": 50.0}
const START_SHARE := 0.2       # a new villain starts with a fifth of what they could have
const GROWTH_PER_DAY := 0.05   # logistic rate: an ignored band doubles in about two weeks while small
const HEAT_GAIN := 0.02        # the response a villain at full power draws per day
const HEAT_DECAY := 0.01       # the response forgets in about 100 days
const HEAT_BITE := 0.04        # share of the band one unit of heat takes per day
const MEAN_POWER := 0.385      # p* = 0.05 / (0.05 + 0.04 * 0.02 / 0.01): where an ignored villain settles
const PEAK_AT := 0.33          # above this share of the cap a villain is at their height
const FALL_SHARE := 0.1        # below this share the band breaks up and the villain falls
const RAID_FAIL_P := 0.02      # per day per unit of heat: a raid goes wrong
const RAID_FAIL_CUT := 0.3     # ... and costs this share of the band
const CAPTIVE_BLEED := 0.03    # a band without its chief loses this share a day
const CAPTIVE_DAYS := 20       # a captive not handed over or ransomed escapes after this
const VACUUM_DAYS := 45        # a fallen villain's place stays empty this long before a new one rises
## Rivals (rival_of): two villains with a quarrel bleed each other, and one's fall is the other's gain.
const CLASH_P := 0.1           # per day, times the weaker one's power: about once a month when both are at their mean
const CLASH_LOSS := 0.15       # share of the band the beaten side loses
const CLASH_COST := 0.05       # ... and the winner's
const TAKE_IN := 3.0           # stragglers of a fallen band who go over to its rival
const INCITE_LOSS := 0.2       # a camp told where its rival's men will be costs that rival this share
const MAX_CATCHUP_DAYS := 400  # one advance never steps more days than this (a long sleep is bounded work)

## Player acts (the causes).
const EXPOSE_HEAT := 1.5       # the realm hunts an exposed villain: they fall within about a month
const PAY_FOLLOWERS := 1.0     # paying a villain off feeds their band
const SEIZE_AT := 0.25         # a chief can be seized only when the band is this weak
const FIGHT_CUT := 2.0         # followers lost per won fight against their men on the road
const GIVE_SUPPORT := 0.15     # one gift to the resistance
const HEAR_SUPPORT := 0.03
const SUPPORT_HEAT := 0.6      # the resistance's support adds to a tyrant's heat (it is the town's response)
const SUPPORT_FADE := 0.005    # support fades a little a day without help
const RISE_BASE := 0.1         # odds of a rising: RISE_BASE + support - power / 2, clamped
const RISE_MIN := 0.05
const RISE_MAX := 0.9
## Grudges (per slot, 0..GRUDGE_MAX): a wronged villain sends highwaymen after the player.
const GRUDGE_MAX := 5.0
const GRUDGE_FADE_DAYS := 20.0 # one step of grudge forgiven every 20 days
const HOOK_BASE := 0.8         # encounter weight from power alone (they rob anyone)
const HOOK_GRUDGE := 0.5       # ... plus per step of grudge (they hunt you)

## Purse amounts, copper. A New Journey purse holds about 130: paying a band off is a real bite, a week's levy a
## smaller one, so the tyrant is felt without ruining a new traveller.
const PAY_CP := 50
const LEVY_CP := 30
const LEVY_DAYS := 7
const GIVE_CP := 40
const RANSOM_CP := 120
const BOUNTY_CP := 100

const ACTIVE_STATES: Array[String] = ["rising", "peak", "waning"]
const ALL_STATES: Array[String] = ["rising", "peak", "waning", "fallen", "slain", "captured", "overthrown"]

var day := -1                       # the last day stepped (Chronicle tick / TICKS_PER_DAY); -1 before the first cast
var serial := 0
var villains: Dictionary = {}       # id -> record
var order: Array[String] = []       # ids, oldest first
var vacuum: Dictionary = {}         # role slot -> first day a new villain may rise there
var spent: Array[int] = []          # person ids that were villains
var slots: Dictionary = {}          # player slot -> {grudge: {id: float}, evidence: {id: int}, joined: {id: day},
                                    #   levy_day: int, captive: id, bounty: {id: day}}
var posted: Dictionary = {}         # "day:id:what" -> true once told (the board's proclamation is shared, told once)
var log: Array[Dictionary] = []     # recent changes {day, id, what} for notices (the provider drains it)
var session: Object = null          # set by register(); never read by the pure model

static var _words: Dictionary = {}


# ------------------------------------------------------------------ registry (GameSession subsystem)

static func register(p_session: Object) -> VillainRoll:
	var zzt := Time.get_ticks_usec()
	var gs: Object = p_session.get(&"game_session") as Object if p_session != null else null
	zzt = LoadTrace.zz(zzt, "villain_roll.gd register:151")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "villain_roll.gd register:153")
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd register:154")
	if cur is VillainRoll:
		(cur as VillainRoll).session = p_session
		return cur as VillainRoll
	zzt = LoadTrace.zz(zzt, "villain_roll.gd register:157")
	var r := VillainRoll.new()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd register:158")
	r.session = p_session
	zzt = LoadTrace.zz(zzt, "villain_roll.gd register:159")
	gs.call(&"register_subsystem", SUB_NAME, r)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd register:160")
	return r


static func of(p_session: Object) -> VillainRoll:
	var zzt := Time.get_ticks_usec()
	var gs: Object = p_session.get(&"game_session") as Object if p_session != null else null
	zzt = LoadTrace.zz(zzt, "villain_roll.gd of:165")
	if gs == null:
		return null
	zzt = LoadTrace.zz(zzt, "villain_roll.gd of:167")
	var cur: Object = gs.call(&"get_subsystem", SUB_NAME)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd of:168")
	return cur as VillainRoll if cur is VillainRoll else register(p_session)


static func words() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _words.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_words = raw if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd words:175")
	return _words


## `path`'s words for a villain of `args.kind`: the kind's own (kinds.<kind>.words.<path>) where it has some.
static func word(path: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	var own := String(args.get("kind", ""))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd word:181")
	if own != "":
		var k: Dictionary = (words().get("kinds", {}) as Dictionary).get(own, {})
		var said: Variant = (k.get("words", {}) as Dictionary).get(path, null)
		if said is String:
			return String(said).format(args)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd word:186")
	var cur: Variant = words()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd word:187")
	for part in path.split("."):
		if not (cur is Dictionary):
			return path
		cur = (cur as Dictionary).get(part, null)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd word:191")
	return String(cur).format(args) if cur is String else path


# ------------------------------------------------------------------ casting (pure)

static func _traits(n: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	var t: Variant = n.get("traits", [])
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _traits:198")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _traits:199")
	if t is Array or t is PackedInt32Array or t is PackedInt64Array:
		for v: Variant in t:
			out.append(int(v))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _traits:202")
	while out.size() < 8:
		out.append(0)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _traits:204")
	return out


static func _realm_row(snap: Dictionary, realm: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for r: Variant in snap.get("realms", []):
		if r is Dictionary and int((r as Dictionary).get("id", 0)) == realm:
			return r
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _realm_row:211")
	return {}


static func _notable(snap: Dictionary, pid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if pid == 0:
		return {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _notable:217")
	for n: Variant in snap.get("notables", []):
		if n is Dictionary and int((n as Dictionary).get("id", 0)) == pid:
			return n
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _notable:220")
	return {}


static func _home_xz(snap: Dictionary) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var s: Dictionary = (snap.get("settlements", {}) as Dictionary).get(int(snap.get("home", 0)), {})
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _home_xz:225")
	return Vector2(float(s.get("x", 0)), float(s.get("z", 0)))


## Is the valley's ruler a tyrant, and why ("cruel" | "greedy" | "unrest" | "").
static func tyrant_reason(snap: Dictionary, ruler: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	if ruler.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "villain_roll.gd tyrant_reason:232")
	var t := _traits(ruler)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd tyrant_reason:233")
	if int(t[T_KIND]) <= CRUEL_AT:
		return "cruel"
	zzt = LoadTrace.zz(zzt, "villain_roll.gd tyrant_reason:235")
	if int(t[T_GREEDY]) >= GREEDY_AT:
		return "greedy"
	zzt = LoadTrace.zz(zzt, "villain_roll.gd tyrant_reason:237")
	var s: Dictionary = (snap.get("settlements", {}) as Dictionary).get(int(snap.get("home", 0)), {})
	zzt = LoadTrace.zz(zzt, "villain_roll.gd tyrant_reason:238")
	if float(s.get("unrest", 0.0)) >= UNREST_AT:
		return "unrest"
	zzt = LoadTrace.zz(zzt, "villain_roll.gd tyrant_reason:240")
	return ""


## No throne in this realm: a council or a free city rules it.
static func trade_rule(rrow: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return String(rrow.get("government", "")) in TRADE_RULES


## The town's own man who would own all its trade: greedy, ambitious and not honest; a trader first, one who lives in the
## valley's town before one of its realm. {} when the realm has nobody of that sort.
static func _trade_master(snap: Dictionary, realm: int, ruler_id: int, taken: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best := {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _trade_master:252")
	var best_s := -100000
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _trade_master:253")
	for n_v: Variant in snap.get("notables", []):
		var n: Dictionary = n_v
		var pid := int(n.get("id", 0))
		if int(n.get(FIELD_REALM_OF, 0)) != realm or not (String(n.get("role", "")) in TRADERS) or taken.has(pid) or pid == ruler_id \
				or pid in (snap.get("players", []) as Array):
			continue
		var t := _traits(n)
		var sc := int(t[T_GREEDY]) + int(t[T_AMBITIOUS]) - int(t[T_HONEST]) + (60 if String(n["role"]) == ROLE_TRADER else 0) \
			+ (60 if int(n.get("residence", 0)) == int(snap.get("home", 0)) else 0)
		if sc > best_s or (sc == best_s and pid < int(best.get("id", 0))):
			best_s = sc
			best = n
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _trade_master:265")
	return best


## The lairs nearest the valley's town first (ties by id), filtered by occupant.
static func lairs_near(snap: Dictionary, occupants: Array[String]) -> Array:
	var zzt := Time.get_ticks_usec()
	var home := _home_xz(snap)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd lairs_near:271")
	var rows: Array = []
	zzt = LoadTrace.zz(zzt, "villain_roll.gd lairs_near:272")
	for l: Variant in snap.get("lairs", []):
		if l is Dictionary and String((l as Dictionary).get("occupant", "")) in occupants:
			rows.append(l)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd lairs_near:275")
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := home.distance_squared_to(Vector2(float(a.get("x", 0)), float(a.get("z", 0))))
		var db := home.distance_squared_to(Vector2(float(b.get("x", 0)), float(b.get("z", 0))))
		return da < db or (da == db and int(a.get("id", 0)) < int(b.get("id", 0))))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd lairs_near:279")
	return rows


func _taken_people() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _taken_people:284")
	for id: String in order:
		out[int((villains[id] as Dictionary).get("person", 0))] = true
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _taken_people:286")
	for p: int in spent:
		out[p] = true
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _taken_people:288")
	return out


func _taken_lairs() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _taken_lairs:293")
	for id: String in order:
		var r: Dictionary = villains[id]
		if String(r.get("state", "")) in ACTIVE_STATES or String(r.get("state", "")) == "captured":
			out[int((r.get("lair", {}) as Dictionary).get("site", 0))] = true
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _taken_lairs:297")
	return out


## The candidate for one role slot from the snapshot, or {} (pure: reads only snap and who is taken).
func candidate(snap: Dictionary, role_slot: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var realm := int(snap.get("realm", 0))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd candidate:303")
	var rrow := _realm_row(snap, realm)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd candidate:304")
	var taken := _taken_people()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd candidate:305")
	var ruler_id := int(rrow.get("leader", 0))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd candidate:306")
	match role_slot:
		"tyrant":
			var ruler := _notable(snap, ruler_id)
			var why := tyrant_reason(snap, ruler)
			if why == "" or taken.has(ruler_id):
				return {}
			return {"person": ruler_id, "name": String(ruler.get("name", "")), "kind": "syndic" if trade_rule(rrow) else "tyrant", "why": why,
				"rival": int(rrow.get("crisis_claimant", 0)) if int(rrow.get("crisis_claimant", 0)) != 0 else int(rrow.get("heir", 0)),
				"lair": {"site": int(rrow.get("capital", 0)), "x": 0, "z": 0, "occupant": "seat"}}
		"usurper":
			if trade_rule(rrow):
				var m := _trade_master(snap, realm, ruler_id, taken)
				return {} if m.is_empty() else {"person": int(m["id"]), "name": String(m.get("name", "")), "kind": "monopolist", "why": String(m.get("role", "")),
					"rival": ruler_id, "lair": {"site": int(m.get("residence", 0)), "x": 0, "z": 0, "occupant": "hall"}}
			var cl := int(rrow.get("crisis_claimant", 0))
			if cl != 0 and not taken.has(cl) and not _notable(snap, cl).is_empty():
				return {"person": cl, "name": String(_notable(snap, cl).get("name", "")), "kind": "usurper", "why": "claimant",
					"rival": ruler_id, "lair": {"site": int(_notable(snap, cl).get("residence", 0)), "x": 0, "z": 0, "occupant": "hall"}}
			var best := {}
			var best_s := USURP_MARGIN - 1
			for n_v: Variant in snap.get("notables", []):
				var n: Dictionary = n_v
				var pid := int(n.get("id", 0))
				if int(n.get(FIELD_REALM_OF, 0)) != realm or String(n.get("role", "")) != ROLE_NOBLE or taken.has(pid) or pid == ruler_id:
					continue
				var t := _traits(n)
				var sc := int(t[T_AMBITIOUS]) - int(t[T_LOYAL])
				if sc > best_s:
					best_s = sc
					best = n
			if best.is_empty():
				return {}
			return {"person": int(best["id"]), "name": String(best.get("name", "")), "kind": "usurper", "why": "plotting",
				"rival": ruler_id, "lair": {"site": int(best.get("residence", 0)), "x": 0, "z": 0, "occupant": "hall"}}
		"outlaw":
			var lair := {}
			var used := _taken_lairs()
			for l: Dictionary in lairs_near(snap, OUTLAW_OCCUPANTS):
				if not used.has(int(l.get("id", 0))):
					lair = l
					break
			if lair.is_empty():
				return {}
			var best := {}
			var best_s := -100000
			for n_v: Variant in snap.get("notables", []):
				var n: Dictionary = n_v
				var pid := int(n.get("id", 0))
				var role := String(n.get("role", ""))
				if role in NOT_OUTLAWS or taken.has(pid) or pid == ruler_id or int(n.get("office", 0)) != 0:
					continue
				var t := _traits(n)
				# The hard man of the country: bold, unkind, dishonest; a criminal first, one who lives by the lair next.
				var sc := int(t[T_BOLD]) - int(t[T_KIND]) - int(t[T_HONEST]) + (50 if role == "criminal" else 0) \
					+ (20 if int(n.get("residence", 0)) == int(lair.get("near", 0)) else 0)
				if sc > best_s or (sc == best_s and pid < int(best.get("id", 0))):
					best_s = sc
					best = n
			if best.is_empty():
				return {}
			var lordly := String(best.get("role", "")) == ROLE_NOBLE and int(_traits(best)[T_GREEDY]) >= ROBBER_GREED
			return {"person": int(best["id"]), "name": String(best.get("name", "")), "kind": "outlaw_lord" if lordly else "bandit_chief",
				"why": String(best.get("role", "")), "rival": ruler_id,
				"lair": {"site": int(lair.get("id", 0)), "x": int(lair.get("x", 0)), "z": int(lair.get("z", 0)),
					"occupant": String(lair.get("occupant", "")), "near": int(lair.get("near", 0)), "threat": float(lair.get("threat", 0.0))}}
		"cult":
			var used := _taken_lairs()
			var lair := {}
			for l: Dictionary in lairs_near(snap, CULT_OCCUPANTS) + lairs_near(snap, OUTLAW_OCCUPANTS):
				if not used.has(int(l.get("id", 0))):
					lair = l
					break
			if lair.is_empty():
				return {}
			var best := {}
			var best_s := -100000
			for n_v: Variant in snap.get("notables", []):
				var n: Dictionary = n_v
				var pid := int(n.get("id", 0))
				if String(n.get("role", "")) != ROLE_CLERIC or taken.has(pid):
					continue
				var t := _traits(n)
				# Fervent, false and hungry: pious, dishonest, ambitious.
				var sc := int(t[T_PIOUS]) - int(t[T_HONEST]) + int(t[T_AMBITIOUS])
				if sc > best_s or (sc == best_s and pid < int(best.get("id", 0))):
					best_s = sc
					best = n
			if best.is_empty():
				return {}
			return {"person": int(best["id"]), "name": String(best.get("name", "")), "kind": "cult_leader", "why": ROLE_CLERIC,
				"rival": ruler_id, "lair": {"site": int(lair.get("id", 0)), "x": int(lair.get("x", 0)), "z": int(lair.get("z", 0)),
					"occupant": String(lair.get("occupant", "")), "near": int(lair.get("near", 0)), "threat": float(lair.get("threat", 0.0))}}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd candidate:398")
	return {}


static func role_slot_of(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	match kind:
		"bandit_chief", "outlaw_lord":
			return "outlaw"
		"cult_leader":
			return "cult"
		"syndic":
			return "tyrant"
		"monopolist":
			return "usurper"
	zzt = LoadTrace.zz(zzt, "villain_roll.gd role_slot_of:411")
	return kind


func active_ids() -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "villain_roll.gd active_ids:416")
	for id: String in order:
		if String((villains[id] as Dictionary).get("state", "")) in ACTIVE_STATES or String((villains[id] as Dictionary).get("state", "")) == "captured":
			out.append(id)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd active_ids:419")
	return out


func _slot_filled(role_slot: String) -> bool:
	var zzt := Time.get_ticks_usec()
	for id: String in active_ids():
		if role_slot_of(String((villains[id] as Dictionary).get("kind", ""))) == role_slot:
			return true
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _slot_filled:426")
	return false


## Fills empty role slots from the snapshot (at most MAX_ACTIVE live, each slot past its vacuum). Returns new ids.
func cast(snap: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "villain_roll.gd cast:432")
	var d := int(snap.get("day", 0))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd cast:433")
	if d < int(vacuum.get("any", -1)):
		return out
	zzt = LoadTrace.zz(zzt, "villain_roll.gd cast:435")
	for rs: String in ROLE_SLOTS:
		if active_ids().size() >= MAX_ACTIVE:
			break
		if _slot_filled(rs) or d < int(vacuum.get(rs, -1)) or rs in (snap.get("kept_out", []) as Array):   # New Journey's rules
			continue
		var c := candidate(snap, rs)
		if c.is_empty():
			continue
		serial += 1
		var id := "v%d" % serial
		var kind := String(c["kind"])
		var cap := float(CAP.get(kind, 30.0))
		var rival_n := _notable(snap, int(c.get("rival", 0)))
		villains[id] = {"id": id, "person": int(c["person"]), "name": String(c["name"]), "kind": kind, "why": String(c.get("why", "")),
			"realm": int(snap.get("realm", 0)), "home": int(snap.get("home", 0)), "lair": c["lair"],
			"rival": int(c.get("rival", 0)), "rival_name": String(rival_n.get("name", "")),
			"followers": snapped(cap * START_SHARE, 0.001), "cap": cap, "heat": 0.0, "support": 0.0,
			"state": "rising", "since": d, "peak_day": -1, "fell_day": -1, "exposed": false, "fate": "", "by_slot": -1,
			"captive_of": -1, "captive_day": -1}
		order.append(id)
		out.append(id)
		_note(d, id, "risen")
	zzt = LoadTrace.zz(zzt, "villain_roll.gd cast:457")
	return out


# ------------------------------------------------------------------ the daily step (pure)

func _note(d: int, id: String, what: String, extra: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	var rec := {"day": d, "id": id, "what": what}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _note:464")
	rec.merge(extra)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _note:465")
	log.append(rec)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _note:466")
	if log.size() > 64:
		log = log.slice(log.size() - 64)


func power(id: String) -> float:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = villains.get(id, {})
	zzt = LoadTrace.zz(zzt, "villain_roll.gd power:472")
	return clampf(float(r.get("followers", 0.0)) / maxf(1.0, float(r.get("cap", 1.0))), 0.0, 1.0)


func _fall(id: String, d: int, state: String, fate: String, by_slot := -1) -> void:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = villains[id]
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:477")
	r["state"] = state
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:478")
	r["fate"] = fate
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:479")
	r["fell_day"] = d
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:480")
	r["by_slot"] = by_slot
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:481")
	vacuum[role_slot_of(String(r["kind"]))] = d + VACUUM_DAYS
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:482")
	vacuum["any"] = d + VACUUM_DAYS        # nobody new rises anywhere until the vacuum has lasted a while
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:483")
	var pid := int(r.get("person", 0))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:484")
	if not (pid in spent):
		spent.append(pid)
		if spent.size() > MAX_SPENT:
			spent = spent.slice(spent.size() - MAX_SPENT)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:488")
	var foe := rival_of(id)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:489")
	if foe != "":
		villains[foe]["followers"] = minf(float(villains[foe]["cap"]), float(villains[foe]["followers"]) + TAKE_IN)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _fall:491")
	_note(d, id, state, {"fate": fate})


func _alive_ids(snap: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _alive_ids:496")
	for n: Variant in snap.get("notables", []):
		if n is Dictionary:
			out[int((n as Dictionary).get("id", 0))] = true
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _alive_ids:499")
	return out


## The live villain `id` has a quarrel with, or "": the one whose person is their rival (an outlaw or a usurper against a
## tyrant), whoever holds them for a rival, else outlaw and cult, who want the same lost people and the same holes.
func rival_of(id: String) -> String:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = villains.get(id, {})
	zzt = LoadTrace.zz(zzt, "villain_roll.gd rival_of:506")
	if r.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "villain_roll.gd rival_of:508")
	for o: String in order:
		if o != id and is_active(o) and int((villains[o] as Dictionary)["person"]) == int(r.get("rival", 0)):
			return o
	zzt = LoadTrace.zz(zzt, "villain_roll.gd rival_of:511")
	for o: String in order:
		if o != id and is_active(o) and int((villains[o] as Dictionary).get("rival", 0)) == int(r["person"]):
			return o
	zzt = LoadTrace.zz(zzt, "villain_roll.gd rival_of:514")
	var mine := role_slot_of(String(r["kind"]))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd rival_of:515")
	return live_of("cult") if mine == "outlaw" and is_active(live_of("cult")) else (live_of("outlaw") if mine == "cult" and is_active(live_of("outlaw")) else "")


## The day's quarrels: each pair of rivals may come to blows (a keyed draw, likelier the stronger the weaker one is).
## The side with more men in the field is likelier to win; both pay for it.
func _clashes(seed_v: int, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var done := {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _clashes:522")
	for id: String in order.duplicate():
		if not is_active(id):
			continue
		var foe := rival_of(id)
		if foe == "" or done.has(foe + id):
			continue
		done[id + foe] = true
		var pid := int(villains[id]["person"])
		if not RealmRng.draw_chance(seed_v, pid, RealmRng.STREAM_POL_BATTLE, d, 0, CLASH_P * minf(power(id), power(foe))):
			continue
		var a := float(villains[id]["followers"])
		var b := float(villains[foe]["followers"])
		var won := RealmRng.draw_chance(seed_v, pid, RealmRng.STREAM_POL_BATTLE, d, 1, a / maxf(0.001, a + b))
		var beaten := foe if won else id
		var winner := id if won else foe
		villains[beaten]["followers"] = snapped(float(villains[beaten]["followers"]) * (1.0 - CLASH_LOSS), 0.001)
		villains[winner]["followers"] = snapped(float(villains[winner]["followers"]) * (1.0 - CLASH_COST), 0.001)
		_note(d, beaten, "clash", {"foe": String(villains[winner]["name"])})


## One day of every villain's life (the loop), then the casting of the empty places. Pure in snap and state.
func step_day(snap: Dictionary, d: int) -> void:
	var zzt := Time.get_ticks_usec()
	var seed_v := int(snap.get("seed", 1))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd step_day:545")
	var alive := _alive_ids(snap)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd step_day:546")
	var rrow := _realm_row(snap, int(snap.get("realm", 0)))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd step_day:547")
	for id: String in order.duplicate():
		var r: Dictionary = villains[id]
		var st := String(r["state"])
		if not (st in ACTIVE_STATES) and st != "captured":
			continue
		var pid := int(r["person"])
		if not alive.has(pid):
			_fall(id, d, "slain" if int(r.get("by_slot", -1)) >= 0 else "fallen", "dead", int(r.get("by_slot", -1)))
			continue
		var kind := String(r["kind"])
		var seated := role_slot_of(kind) == "tyrant"
		if seated and not rrow.is_empty() and int(rrow.get("leader", 0)) != pid:
			_fall(id, d, "fallen", "lost_seat")
			continue
		if kind == "usurper" and int(rrow.get("leader", 0)) == pid and not _slot_filled("tyrant"):
			r["kind"] = "tyrant"                       # the claimant has the seat, and holds it the way it was taken
			kind = "tyrant"
			r["cap"] = float(CAP["tyrant"])
			r["rival"] = 0
			r["rival_name"] = ""
			_note(d, id, "crowned")
		var cap := float(r["cap"])
		var f := float(r["followers"])
		var h := float(r["heat"])
		if st == "captured":
			f -= f * CAPTIVE_BLEED
			r["followers"] = snapped(maxf(0.0, f), 0.001)
			if d - int(r.get("captive_day", d)) >= CAPTIVE_DAYS:
				var holder := int(r.get("captive_of", -1))
				r["state"] = "waning"
				r["captive_of"] = -1
				if holder >= 0:
					_grudge_add(holder, id, 2.0)
					if String(_slot(holder).get("captive", "")) == id:
						_slot(holder)["captive"] = ""
				_note(d, id, "escaped")
			continue
		var p := clampf(f / cap, 0.0, 1.0)
		var growth := GROWTH_PER_DAY * f * (1.0 - f / cap)
		var gain := HEAT_GAIN * p + (SUPPORT_HEAT * HEAT_GAIN * float(r.get("support", 0.0)) if seated else 0.0)
		h = maxf(0.0, h + gain - HEAT_DECAY * h)
		var loss := HEAT_BITE * h * f
		f = clampf(f + growth - loss, 0.0, cap)
		if RealmRng.draw_chance(seed_v, pid, RealmRng.STREAM_MON_RAID, d, 0, clampf(RAID_FAIL_P * h, 0.0, 0.5)):
			f -= f * RAID_FAIL_CUT
			_note(d, id, "raid_failed")
		if seated:
			r["support"] = snapped(maxf(0.0, float(r.get("support", 0.0)) - SUPPORT_FADE), 0.0001)
		var prev := float(r["followers"])
		r["followers"] = snapped(f, 0.001)
		r["heat"] = snapped(h, 0.0001)
		var np := f / cap
		if np < FALL_SHARE:
			_fall(id, d, "fallen", "band_broke")
		elif np >= PEAK_AT:
			if st != "peak":
				r["peak_day"] = d
			r["state"] = "peak"
		elif f < prev and int(r.get("peak_day", -1)) >= 0:
			r["state"] = "waning"
		elif f >= prev:
			r["state"] = "rising" if int(r.get("peak_day", -1)) < 0 else st
	zzt = LoadTrace.zz(zzt, "villain_roll.gd step_day:609")
	_clashes(seed_v, d)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd step_day:610")
	for s: Variant in slots.keys():
		var g: Dictionary = (slots[s] as Dictionary).get("grudge", {})
		for k: Variant in g.keys():
			g[k] = snapped(maxf(0.0, float(g[k]) - 1.0 / GRUDGE_FADE_DAYS), 0.0001)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd step_day:614")
	_trim_history()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd step_day:615")
	cast(snap)


func _trim_history() -> void:
	var zzt := Time.get_ticks_usec()
	var dead: Array[String] = []
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _trim_history:620")
	for id: String in order:
		if not (String((villains[id] as Dictionary).get("state", "")) in ACTIVE_STATES) and String((villains[id] as Dictionary).get("state", "")) != "captured":
			dead.append(id)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _trim_history:623")
	while dead.size() > MAX_HISTORY:
		var id: String = dead.pop_front()
		villains.erase(id)
		order.erase(id)
		for k: Variant in posted.keys():
			if String(k).get_slice(":", 1) == id:
				posted.erase(k)


## Steps from the last day to snap.day (at most MAX_CATCHUP_DAYS steps; the rest of a long gap is skipped, the
## villains having lived it at their mean). The first call casts without stepping. Returns the days stepped.
func advance(snap: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var to := int(snap.get("day", 0))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd advance:636")
	if day < 0:
		day = to
		cast(snap)
		return 0
	zzt = LoadTrace.zz(zzt, "villain_roll.gd advance:640")
	if to <= day:
		return 0
	zzt = LoadTrace.zz(zzt, "villain_roll.gd advance:642")
	var from := maxi(day + 1, to - MAX_CATCHUP_DAYS + 1)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd advance:643")
	for d in range(from, to + 1):
		step_day(snap, d)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd advance:645")
	var n := to - from + 1
	zzt = LoadTrace.zz(zzt, "villain_roll.gd advance:646")
	day = to
	zzt = LoadTrace.zz(zzt, "villain_roll.gd advance:647")
	return n


# ------------------------------------------------------------------ per slot

func _slot(s: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not slots.has(s):
		slots[s] = {"grudge": {}, "evidence": {}, "joined": {}, "bounty": {}, "levy_day": -1000, "captive": ""}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _slot:655")
	return slots[s]


func grudge(s: int, id: String) -> float:
	var zzt := Time.get_ticks_usec()
	return float((_slot(s)["grudge"] as Dictionary).get(id, 0.0))


func _grudge_add(s: int, id: String, n: float) -> void:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = _slot(s)["grudge"]
	zzt = LoadTrace.zz(zzt, "villain_roll.gd _grudge_add:664")
	g[id] = clampf(float(g.get(id, 0.0)) + n, 0.0, GRUDGE_MAX)


func evidence(s: int, id: String) -> int:
	var zzt := Time.get_ticks_usec()
	return int((_slot(s)["evidence"] as Dictionary).get(id, 0))


func add_evidence(s: int, id: String, n := 1) -> void:
	var zzt := Time.get_ticks_usec()
	var e: Dictionary = _slot(s)["evidence"]
	zzt = LoadTrace.zz(zzt, "villain_roll.gd add_evidence:673")
	e[id] = mini(9, int(e.get(id, 0)) + n)


func joined(s: int, id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return (_slot(s)["joined"] as Dictionary).has(id)


func captive(s: int) -> String:
	var zzt := Time.get_ticks_usec()
	return String(_slot(s).get("captive", ""))


func is_active(id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return String((villains.get(id, {}) as Dictionary).get("state", "")) in ACTIVE_STATES


## The live villain of `kind` (or of the role slot when kind is a slot name), "" when none.
func live_of(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
	for id: String in active_ids():
		var k := String((villains[id] as Dictionary).get("kind", ""))
		if k == kind or role_slot_of(k) == kind:
			return id
	zzt = LoadTrace.zz(zzt, "villain_roll.gd live_of:694")
	return ""


# ------------------------------------------------------------------ player acts (causes; each returns {ok, why})

## act: talk | pay | join | leave | seize | expose | handover | ransom | fight_won | levy | refuse | hear | give |
## incite (their rival) | rise (args.won from the caller's keyed draw, see rise_odds) | bounty
func act(s: int, id: String, what: String, args: Dictionary = {}) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not villains.has(id):
		return {"ok": false, "why": "no_villain"}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd act:704")
	var r: Dictionary = villains[id]
	zzt = LoadTrace.zz(zzt, "villain_roll.gd act:705")
	var d := int(args.get("day", day))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd act:706")
	var st := String(r["state"])
	zzt = LoadTrace.zz(zzt, "villain_roll.gd act:707")
	var live := st in ACTIVE_STATES
	zzt = LoadTrace.zz(zzt, "villain_roll.gd act:708")
	match what:
		"talk", "hear":
			if not live:
				return {"ok": false, "why": "gone"}
			add_evidence(s, id)
			if what == "hear":
				r["support"] = clampf(float(r.get("support", 0.0)) + HEAR_SUPPORT, 0.0, 1.0)
		"pay":
			if not live:
				return {"ok": false, "why": "gone"}
			r["followers"] = minf(float(r["cap"]), float(r["followers"]) + PAY_FOLLOWERS)
			_grudge_add(s, id, -1.0)
		"join":
			if not live or joined(s, id):
				return {"ok": false, "why": "gone" if not live else "already"}
			(_slot(s)["joined"] as Dictionary)[id] = d
			r["followers"] = minf(float(r["cap"]), float(r["followers"]) + 1.0)
			_grudge_add(s, id, -GRUDGE_MAX)
		"leave":
			if not joined(s, id):
				return {"ok": false, "why": "not_joined"}
			(_slot(s)["joined"] as Dictionary).erase(id)
			r["followers"] = maxf(0.0, float(r["followers"]) - 1.0)
			_grudge_add(s, id, 1.0)
		"seize":
			if not live:
				return {"ok": false, "why": "gone"}
			if power(id) >= SEIZE_AT:
				return {"ok": false, "why": "too_strong"}
			if captive(s) != "":
				return {"ok": false, "why": "hands_full"}
			r["state"] = "captured"
			r["captive_of"] = s
			r["captive_day"] = d
			_slot(s)["captive"] = id
			(_slot(s)["joined"] as Dictionary).erase(id)
			_grudge_add(s, id, 2.0)
			_note(d, id, "captured", {"slot": s})
		"expose":
			if not live:
				return {"ok": false, "why": "gone"}
			if bool(r.get("exposed", false)):
				return {"ok": false, "why": "already"}
			if evidence(s, id) <= 0:
				return {"ok": false, "why": "no_evidence"}
			r["exposed"] = true
			r["heat"] = float(r["heat"]) + EXPOSE_HEAT
			_grudge_add(s, id, 2.0)
			_note(d, id, "exposed", {"slot": s})
		"handover", "ransom":
			if captive(s) != id or st != "captured":
				return {"ok": false, "why": "not_captive"}
			_slot(s)["captive"] = ""
			r["captive_of"] = -1
			if what == "handover":
				_fall(id, d, "fallen", "handed_over", s)
			else:
				r["state"] = "waning"
				_grudge_add(s, id, 1.0)
				_note(d, id, "ransomed", {"slot": s})
		"fight_won":
			if not live:
				return {"ok": false, "why": "gone"}
			r["followers"] = maxf(0.0, float(r["followers"]) - float(args.get("cut", FIGHT_CUT)))
			_grudge_add(s, id, 1.0)
			add_evidence(s, id)
			if power(id) < FALL_SHARE:
				_fall(id, d, "fallen", "band_broke", s)
		"slain":
			if not (live or st == "captured"):
				return {"ok": false, "why": "gone"}
			if st == "captured":
				_slot(s)["captive"] = ""
			_fall(id, d, "slain", "slain", s)
		"incite":
			# Told where their rival's men will be: what you know of the one is spent on the other.
			var foe := rival_of(id)
			if not live or foe == "":
				return {"ok": false, "why": "no_rival" if live else "gone"}
			if evidence(s, foe) <= 0:
				return {"ok": false, "why": "no_evidence"}
			(_slot(s)["evidence"] as Dictionary)[foe] = evidence(s, foe) - 1
			var fr: Dictionary = villains[foe]
			fr["followers"] = maxf(0.0, float(fr["followers"]) * (1.0 - INCITE_LOSS))
			r["followers"] = maxf(0.0, float(r["followers"]) * (1.0 - CLASH_COST))
			(_slot(s)["joined"] as Dictionary).erase(foe)
			_grudge_add(s, foe, 1.0)
			_grudge_add(s, id, -1.0)
			_note(d, foe, "clash", {"foe": String(r["name"]), "slot": s})
			if power(foe) < FALL_SHARE:
				_fall(foe, d, "fallen", "band_broke", s)
		"levy":
			_slot(s)["levy_day"] = d
			r["followers"] = minf(float(r["cap"]), float(r["followers"]) + 0.5)
		"refuse":
			_grudge_add(s, id, 1.0)
		"give":
			if not live:
				return {"ok": false, "why": "gone"}
			r["support"] = clampf(float(r.get("support", 0.0)) + GIVE_SUPPORT, 0.0, 1.0)
		"rise":
			if not live:
				return {"ok": false, "why": "gone"}
			if bool(args.get("won", false)):
				_fall(id, d, "overthrown", "rising", s)
			else:
				r["support"] = float(r.get("support", 0.0)) * 0.5
				_grudge_add(s, id, 3.0)
				_note(d, id, "rising_failed", {"slot": s})
		"bounty":
			(_slot(s)["bounty"] as Dictionary)[id] = d
		_:
			return {"ok": false, "why": "bad_act"}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd act:821")
	return {"ok": true, "why": ""}


func levy_paid(s: int, d: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return d - int(_slot(s).get("levy_day", -1000)) < LEVY_DAYS


## Odds of the town's rising against a tyrant (the abstract revolt when the court's levers are not bound).
func rise_odds(id: String) -> float:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = villains.get(id, {})
	zzt = LoadTrace.zz(zzt, "villain_roll.gd rise_odds:831")
	return clampf(RISE_BASE + float(r.get("support", 0.0)) - power(id) * 0.5, RISE_MIN, RISE_MAX)


## The keyed draw for a rising (deterministic: seed, person, POL_PLOT stream, day, slot).
func rise_draw(seed_v: int, id: String, s: int, d: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var r: Dictionary = villains.get(id, {})
	zzt = LoadTrace.zz(zzt, "villain_roll.gd rise_draw:837")
	return RealmRng.draw_chance(seed_v, int(r.get("person", 0)), RealmRng.STREAM_POL_PLOT, d, s, rise_odds(id))


## Fear in the town a live tyrant holds (0..1): their power, less what the resistance takes from it.
func fear_of(home_sid: int) -> float:
	var zzt := Time.get_ticks_usec()
	for id: String in order:
		var r: Dictionary = villains[id]
		if role_slot_of(String(r["kind"])) == "tyrant" and is_active(id) and (home_sid == 0 or int(r.get("home", 0)) == home_sid):
			return clampf(power(id) * (1.0 - 0.5 * float(r.get("support", 0.0))) + 0.25, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd fear_of:846")
	return 0.0


## What a guild master who has bought up the trade adds to his goods at the town's stalls: {good: basis points}.
func dear_bp(home_sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd dear_bp:852")
	for id: String in order:
		var r: Dictionary = villains[id]
		if String(r["kind"]) != "monopolist" or not is_active(id) or (home_sid != 0 and int(r.get("home", 0)) != home_sid):
			continue
		for g: Variant in ((words().get("kinds", {}) as Dictionary).get("monopolist", {}) as Dictionary).get("goods", []):
			out[String(g)] = int(round(float(DEAR_BP) * power(id)))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd dear_bp:858")
	return out


## The TownPressure term for that fear (a mood offset, <= 0).
func fear_term(home_sid: int) -> int:
	var zzt := Time.get_ticks_usec()
	return int(round(TownPressure.W_TYRANT * fear_of(home_sid)))


# ------------------------------------------------------------------ the encounter contract (COMMON.md)

## Hooks for the "wild" director: a live band robs the roads, a grudge sends them after this slot.
func hooks(s: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "villain_roll.gd hooks:871")
	for id: String in active_ids():
		var r: Dictionary = villains[id]
		if String(r["state"]) == "captured":
			continue
		var kind := String(r["kind"])
		var enc := ""
		match kind:
			"bandit_chief", "outlaw_lord":
				enc = "highwaymen"
			"cult_leader":
				enc = "cultists"
			"tyrant":
				enc = "patrol"
			"syndic":
				enc = "toll_clerk"
		if enc == "" or (joined(s, id) and enc == "highwaymen"):
			continue
		var g := grudge(s, id)
		var w := clampf(HOOK_BASE * power(id) + HOOK_GRUDGE * g, 0.0, 3.0)
		if w < 0.05:
			continue
		out.append({"kind": enc, "weight": snapped(w, 0.001), "source": SUB_NAME, "ref": id,
			"facts": {"chief": String(r["name"]), "band": word("kinds.%s.band" % kind), "grudge": int(ceil(g)), "kind": kind,
				"followers": int(round(float(r["followers"])))}})
	zzt = LoadTrace.zz(zzt, "villain_roll.gd hooks:895")
	return out


## What came of a hook: a won fight costs the band men and earns a grudge, paying feeds them, robbing them angers them.
func on_outcome(s: int, ref: String, choice: String, outcome: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not villains.has(ref):
		return {"ok": false, "why": "no_villain"}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd on_outcome:902")
	var d := int(outcome.get("day", day))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd on_outcome:903")
	match choice:
		"fight":
			if bool(outcome.get("won", String(outcome.get("result", "")) == "won")):
				return act(s, ref, "fight_won", {"day": d, "cut": float(outcome.get("killed", FIGHT_CUT))})
			var r: Dictionary = villains[ref]
			r["followers"] = minf(float(r["cap"]), float(r["followers"]) + 0.5)
		"pay":
			return act(s, ref, "pay", {"day": d})
		"rob":
			_grudge_add(s, ref, 1.0)
		"join":
			return act(s, ref, "join", {"day": d})
		"talk":
			add_evidence(s, ref)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd on_outcome:917")
	return {"ok": true, "why": ""}


# ------------------------------------------------------------------ save (LAIR, mixed; docs/SAVES.md)

func save_chunk_tag() -> String:
	var zzt := Time.get_ticks_usec()
	return "LAIR"


func save_chunk_scope() -> String:
	var zzt := Time.get_ticks_usec()
	return "mixed"


func on_join_slot(_slot_i: int, _person_id: int = 0, _tick: int = 0) -> void:
	var zzt := Time.get_ticks_usec()
	pass


func on_leave_slot(slot_i: int) -> void:
	var zzt := Time.get_ticks_usec()
	slots.erase(slot_i)


func save_shared_dict() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vs: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd save_shared_dict:940")
	for id: String in order:
		vs[id] = (villains[id] as Dictionary).duplicate(true)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd save_shared_dict:942")
	return RealmRng.encode_json_safe({"schema_version": SCHEMA_VERSION, "day": day, "serial": serial, "order": order.duplicate(),
		"villains": vs, "vacuum": vacuum.duplicate(), "spent": spent.duplicate(), "posted": posted.keys()}, false)


func load_shared_dict(d_in: Variant) -> Dictionary:
	# The envelope hands the section back decoded (native int64s); JSON text from a tool still carries $i64 tags.
	var zzt := Time.get_ticks_usec()
	var dec: Dictionary = RealmRng.decode_json_safe_checked(d_in) if d_in is Dictionary else {"ok": false}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:949")
	var d: Variant = dec["value"] if bool(dec.get("ok", false)) else (d_in if d_in is Dictionary else null)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:950")
	if not (d is Dictionary) or int((d as Dictionary).get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR.villains: bad schema"}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:952")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:953")
	day = int(dd.get("day", -1))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:954")
	serial = int(dd.get("serial", 0))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:955")
	order.clear()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:956")
	villains.clear()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:957")
	for id_v: Variant in dd.get("order", []):
		var id := String(id_v)
		var r: Variant = (dd.get("villains", {}) as Dictionary).get(id, null)
		if not (r is Dictionary):
			return {"ok": false, "error": "LAIR.villains: missing %s" % id}
		var rec: Dictionary = (r as Dictionary).duplicate(true)
		for k: String in ["person", "realm", "home", "rival", "since", "peak_day", "fell_day", "by_slot", "captive_of", "captive_day"]:
			rec[k] = int(rec.get(k, 0))
		for k: String in ["followers", "cap", "heat", "support"]:
			rec[k] = float(rec.get(k, 0.0))
		var lair: Dictionary = rec.get("lair", {})
		for k: String in ["site", "x", "z", "near"]:
			if lair.has(k):
				lair[k] = int(lair[k])
		if not (String(rec.get("state", "")) in ALL_STATES):
			return {"ok": false, "error": "LAIR.villains: bad state for %s" % id}
		villains[id] = rec
		order.append(id)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:975")
	vacuum.clear()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:976")
	for k: Variant in (dd.get("vacuum", {}) as Dictionary).keys():
		vacuum[String(k)] = int((dd["vacuum"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:978")
	spent.clear()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:979")
	for p: Variant in dd.get("spent", []):
		spent.append(int(p))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:981")
	posted.clear()
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:982")
	for k: Variant in dd.get("posted", []):
		posted[String(k)] = true
	zzt = LoadTrace.zz(zzt, "villain_roll.gd load_shared_dict:984")
	return {"ok": true, "error": ""}


func to_dict(slot_i: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if slot_i < 0 or not slots.has(slot_i):
		return {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd to_dict:990")
	var s: Dictionary = slots[slot_i]
	zzt = LoadTrace.zz(zzt, "villain_roll.gd to_dict:991")
	var ear: Dictionary = VillainEars.to_save(s["ear"]) if VillainEars.has_ear(self, slot_i) else {}   # only once there is a crime to hear of
	zzt = LoadTrace.zz(zzt, "villain_roll.gd to_dict:992")
	return {"schema_version": SCHEMA_VERSION, "grudge": (s["grudge"] as Dictionary).duplicate(), "evidence": (s["evidence"] as Dictionary).duplicate(),
		"joined": (s["joined"] as Dictionary).duplicate(), "bounty": (s["bounty"] as Dictionary).duplicate(),
		"levy_day": int(s["levy_day"]), "captive": String(s["captive"])}.merged({"ear": ear} if not ear.is_empty() else {})


func from_dict(slot_v: Variant, d: Variant = null) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not (slot_v is int):
		return {"ok": false, "error": "LAIR.villains needs a slot"}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1000")
	var s := int(slot_v)
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1001")
	if not (d is Dictionary):
		return {"ok": false, "error": "LAIR[%d].villains is not a Dictionary" % s}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1003")
	var dd: Dictionary = d
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1004")
	if dd.is_empty():
		slots.erase(s)
		return {"ok": true, "error": ""}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1007")
	if int(dd.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "LAIR[%d].villains: bad schema" % s}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1009")
	var rec := {"grudge": {}, "evidence": {}, "joined": {}, "bounty": {}, "levy_day": int(dd.get("levy_day", -1000)), "captive": String(dd.get("captive", ""))}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1010")
	for k: Variant in (dd.get("grudge", {}) as Dictionary).keys():
		(rec["grudge"] as Dictionary)[String(k)] = float((dd["grudge"] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1012")
	for part: String in ["evidence", "joined", "bounty"]:
		for k: Variant in (dd.get(part, {}) as Dictionary).keys():
			(rec[part] as Dictionary)[String(k)] = int((dd[part] as Dictionary)[k])
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1015")
	var ear := VillainEars.from_save(dd.get("ear", {}))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1016")
	if not ear.is_empty():
		rec["ear"] = ear
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1018")
	slots[s] = rec
	zzt = LoadTrace.zz(zzt, "villain_roll.gd from_dict:1019")
	return {"ok": true, "error": ""}


## A digest of the whole state (determinism checks).
func digest() -> String:
	var zzt := Time.get_ticks_usec()
	var ps: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "villain_roll.gd digest:1025")
	for s: Variant in slots.keys():
		ps[str(s)] = to_dict(int(s))
	zzt = LoadTrace.zz(zzt, "villain_roll.gd digest:1027")
	return RealmRng.canonical_json({"w": save_shared_dict(), "s": ps}).sha256_text()
