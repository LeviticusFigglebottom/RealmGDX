class_name FactionLedger
extends RefCounted
## Integrated Reputation Ledger, Faction Rank Verbs & Council Votes (Step 5 / M7).
## - Strictly player_slot-keyed reputation per faction & settlement (separate fame/infamy/trust/standing axes)
## - Deed-driven deltas reading canonical morality from data/dialogue/deed_surfacing.json + cross-faction rivalry spillover
## - 6-tier Faction Rank Ladder unlocking rank- & standing-gated Faction Rank Verbs
## - Shared-world Council Votes with deterministic 8-axis trait-weighted NPC councillors + lobbying + player vote swing
## - Live Chronicle realm/settlement/notable binding (64-bit IDs) & NoticeFeed surfacing
## Strictly MULTIPLAYER_READY.md compliant: zero player singletons, zero raw RNG, lossless $i64 JSON.

const SCHEMA_VERSION := 1
const _INT64_MAX_STR := "9223372036854775807"

const RANK_LADDER: Array[Dictionary] = [
	{"index": 0, "id": "outsider",   "label": "Outsider",   "min_standing": -1000, "min_trust": -1000, "min_deeds": 0},
	{"index": 1, "id": "initiate",   "label": "Initiate",   "min_standing": 100,   "min_trust": 40,    "min_deeds": 1},
	{"index": 2, "id": "sworn",      "label": "Sworn",      "min_standing": 250,   "min_trust": 120,   "min_deeds": 2},
	{"index": 3, "id": "warden",     "label": "Warden",     "min_standing": 450,   "min_trust": 240,   "min_deeds": 4},
	{"index": 4, "id": "elder",      "label": "Elder",      "min_standing": 650,   "min_trust": 380,   "min_deeds": 6},
	{"index": 5, "id": "councillor", "label": "Councillor", "min_standing": 820,   "min_trust": 520,   "min_deeds": 8},
]

const RANK_VERBS: Dictionary = {
	"requisition_supplies": {
		"id": "requisition_supplies",
		"label": "Requisition Supplies",
		"min_rank": 1,
		"min_standing": 100,
		"effect": "Grants faction rations & repair kit voucher",
	},
	"call_escort": {
		"id": "call_escort",
		"label": "Call Road Escort",
		"min_rank": 2,
		"min_standing": 250,
		"effect": "Dispatches a 2-guard faction escort along local roads",
	},
	"petition_council": {
		"id": "petition_council",
		"label": "Petition Council",
		"min_rank": 2,
		"min_standing": 250,
		"effect": "Lobbies a seated councillor before an active council ballot",
	},
	"inspect_vault": {
		"id": "inspect_vault",
		"label": "Inspect Vault",
		"min_rank": 3,
		"min_standing": 450,
		"effect": "Audits treasury reserves and sealed faction ledgers",
	},
	"sponsor_decree": {
		"id": "sponsor_decree",
		"label": "Sponsor Decree",
		"min_rank": 4,
		"min_standing": 650,
		"effect": "Places a policy motion onto the faction council docket",
	},
	"cast_council_vote": {
		"id": "cast_council_vote",
		"label": "Cast Council Vote",
		"min_rank": 5,
		"min_standing": 820,
		"effect": "Casts an authoritative councillor ballot on an active council motion",
	},
}

const MOTION_CATALOG: Dictionary = {
	"lower_tariff": {
		"id": "lower_tariff",
		"title": "Lower Market Tariff",
		"base_score": -16,
		"trait_weights": {"greedy": -0.55, "honest": 0.25, "kind": 0.45, "ambitious": 0.20, "loyal": 0.15},
		"policy_summary": "Cuts caravan gate tariffs by 5%, raising trade volume",
	},
	"fund_watch": {
		"id": "fund_watch",
		"title": "Fund Town Watch",
		"base_score": -8,
		"trait_weights": {"loyal": 0.65, "bold": 0.45, "honest": 0.40, "greedy": -0.50, "hot": -0.10},
		"policy_summary": "Expands road patrols and watch garrison by +25%",
	},
	"declare_truce": {
		"id": "declare_truce",
		"title": "Declare Border Truce",
		"base_score": -12,
		"trait_weights": {"kind": 0.70, "hot": -0.65, "bold": -0.25, "pious": 0.35, "loyal": 0.20},
		"policy_summary": "Suspends border raids and guarantees safe caravan passage",
	},
	"charter_guild": {
		"id": "charter_guild",
		"title": "Charter Craft Guild",
		"base_score": -6,
		"trait_weights": {"ambitious": 0.65, "greedy": 0.45, "honest": 0.20, "pious": -0.20, "bold": 0.15},
		"policy_summary": "Charters a town guildhall and boosts tool production by +20%",
	},
}

const COUNCIL_SEATS := 5

const DEED_ALIASES: Dictionary = {
	"help_poor": "deed.Gift",
	"defend_town": "deed.Rescue",
	"escort_caravan": "deed.Escort",
	"extinguish_fire": "deed.Extinguish",
	"civic_service": "deed.Build",
	"mediate_feud": "deed.Mediate",
	"spare_foe": "deed.Spared",
	"burn_granary": "deed.Arson",
	"raid_caravan": "deed.Theft",
	"steal": "deed.Theft",
	"bribe": "deed.Bribe",
	"betray_ally": "deed.Betray",
	"smuggle_cargo": "deed.Theft",
	"desecrate_shrine": "deed.Desecrate",
	"consecrate_shrine": "deed.Consecrate",
	"heal_wounded": "deed.Heal",
}

## How many living Chronicle persons bind_chronicle reads to seat each realm's council (0 = all).
const COUNCIL_NOTABLE_SCAN := 512
const COUNCIL_ROLE_ORDER: Array[String] = ["ruler", "heir", "noble", "official", "priest", "guard", "merchant", "scholar"]

const VOTE_AT := 4.0                 # a councillor votes aye from this score, nay from its opposite
const PLEDGE_SCORE := 12.0           # how surely a chosen councillor is for the motion he was chosen on
const SWAY_MAX := 60                 # what talk can move one councillor on one motion, either way

const RIVALRY_SPILLOVER_RATIO := 0.45
const ALLY_SPILLOVER_RATIO := 0.25

const FACTION_DENSITY_VALUES := {
	"off": 0.0,
	"few": 0.5,
	"normal": 1.0,
	"many": 1.8,
}

var world_seed: int = 1
var notice_feed: NoticeFeed = null
var _judgement_deeds: Dictionary = {}
var factions: Dictionary = {}           # faction_id -> Dictionary (shared world faction state)
var settlements: Dictionary = {}        # settlement_id (int64) -> {id, name, controlling_faction}
var _slots: Dictionary = {}             # player_slot (0..254) -> per-slot isolated reputation, ranks, verbs, history
var _next_motion_seq: int = 1
## P5: (player_slot, faction_id) -> Array of the standing page's rank-verb lines (set by ValleyRankVerbs).
var page_lines_provider: Callable = Callable()
## Cloud X rank, set by ValleyRankVerbs in the walked valley: hall_fn(player_slot, faction_id) -> {text}: rank is given at
## the realm's hall, with its oath and dues, and this is what a page says instead of giving it; rations_fn(player_slot,
## faction_id) -> {ok, outcome}: "requisition_supplies" gives the realm's real bread. Unset (a model alone): as before.
var hall_fn: Callable = Callable()
var rations_fn: Callable = Callable()

# Cross-cutting faction density knobs (aligned to data/config/schema.json)
var knob_factions_guilds: String = "normal"
var knob_factions_cults: String = "few"
var knob_factions_bandits: String = "normal"
var knob_factions_orders: String = "few"
var knob_factions_monster_tribes: String = "normal"


func _init(seed_val: int = 1) -> void:
	world_seed = seed_val
	_load_deed_judgement()
	_init_default_world()


static func canonical_faction_category(raw_kind: String) -> String:
	var k := raw_kind.strip_edges().to_lower()
	match k:
		"guild", "guilds", "merchant_guild", "craft_guild", "mage_guild":
			return "guild"
		"cult", "cults", "heresy", "sect":
			return "cult"
		"bandit", "bandits", "bandit_company", "outlaw", "raiders":
			return "bandit"
		"order", "orders", "knightly_order", "holy_order", "watch_order":
			return "order"
		"monster_tribe", "monster_tribes", "tribe", "goblin_tribe", "warband":
			return "monster_tribe"
		_:
			return ""


func apply_knobs(knobs: Dictionary) -> Dictionary:
	var next_guilds := knob_factions_guilds
	var next_cults := knob_factions_cults
	var next_bandits := knob_factions_bandits
	var next_orders := knob_factions_orders
	var next_monsters := knob_factions_monster_tribes
	var applied: Array[String] = []

	var key_map := {
		"factions.guilds": "guilds",
		"factions.cults": "cults",
		"factions.bandits": "bandits",
		"factions.orders": "orders",
		"factions.monster_tribes": "monster_tribes",
	}
	for k: String in key_map.keys():
		if not knobs.has(k):
			continue
		var v: Variant = knobs[k]
		if not (v is String or v is StringName):
			return {"ok": false, "error": "invalid %s value" % k}
		var norm := String(v).strip_edges().to_lower()
		if not FACTION_DENSITY_VALUES.has(norm):
			return {"ok": false, "error": "invalid %s option: %s" % [k, norm]}
		match k:
			"factions.guilds":
				next_guilds = norm
			"factions.cults":
				next_cults = norm
			"factions.bandits":
				next_bandits = norm
			"factions.orders":
				next_orders = norm
			"factions.monster_tribes":
				next_monsters = norm
		applied.append(k)

	knob_factions_guilds = next_guilds
	knob_factions_cults = next_cults
	knob_factions_bandits = next_bandits
	knob_factions_orders = next_orders
	knob_factions_monster_tribes = next_monsters
	return {"ok": true, "applied": applied}


func faction_density_level(category: String) -> String:
	match canonical_faction_category(category):
		"guild":
			return knob_factions_guilds
		"cult":
			return knob_factions_cults
		"bandit":
			return knob_factions_bandits
		"order":
			return knob_factions_orders
		"monster_tribe":
			return knob_factions_monster_tribes
		_:
			return "normal"


func faction_density_scale(category: String) -> float:
	var cat := canonical_faction_category(category)
	if cat.is_empty():
		return 1.0
	return float(FACTION_DENSITY_VALUES.get(faction_density_level(cat), 1.0))


func is_faction_category_enabled(category: String) -> bool:
	return faction_density_scale(category) > 0.0


func council_presence_weight(faction_id: String) -> float:
	if not factions.has(faction_id):
		return 0.0
	var fac: Dictionary = factions[faction_id]
	return faction_density_scale(String(fac.get("kind", "realm")))


func active_roster_count(category: String, base_count: int = -1) -> int:
	var scale := faction_density_scale(category)
	if scale <= 0.0:
		return 0
	var n := base_count
	if n < 0:
		n = 0
		var target_cat := canonical_faction_category(category)
		for fid: String in factions.keys():
			var fac: Dictionary = factions[fid]
			if canonical_faction_category(String(fac.get("kind", ""))) == target_cat:
				n += 1
	if n <= 0:
		return 0
	return maxi(1, int(round(float(n) * scale)))


func list_active_factions(category_filter: String = "") -> Array[String]:
	var target_cat := canonical_faction_category(category_filter) if not category_filter.is_empty() else ""
	var out: Array[String] = []
	var fkeys := factions.keys()
	fkeys.sort()
	for fk: Variant in fkeys:
		var fid := String(fk)
		var fac: Dictionary = factions[fid]
		var kind := String(fac.get("kind", "realm"))
		if not is_faction_category_enabled(kind):
			continue
		if not target_cat.is_empty() and canonical_faction_category(kind) != target_cat:
			continue
		out.append(fid)
	return out


func seed_faction_roster(specs: Array) -> Dictionary:
	var seeded: Array[String] = []
	var skipped_off: Array[String] = []
	for sv: Variant in specs:
		if not (sv is Dictionary):
			continue
		var spec: Dictionary = sv
		var fid := String(spec.get("id", "")).strip_edges()
		var kind := String(spec.get("kind", "realm"))
		if not is_faction_category_enabled(kind):
			skipped_off.append(fid)
			continue
		var reg := register_faction(spec)
		if bool(reg.get("ok", false)):
			seeded.append(fid)
	return {"ok": true, "seeded_ids": seeded, "skipped_off_ids": skipped_off}


func apply_deed(player_slot: int, faction_id: String, deed_kind: String, settlement_id: int = 0, magnitude: float = 1.0, opts: Dictionary = {}) -> Dictionary:
	return record_deed(player_slot, faction_id, deed_kind, settlement_id, magnitude, opts)


static func _is_valid_finite_number(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		return is_finite(float(v))
	return false


static func _is_valid_int(v: Variant) -> bool:
	if v is bool:
		return false
	if v is int:
		return true
	if v is float:
		var f := float(v)
		return is_finite(f) and absf(f - round(f)) < 1e-9 and absf(f) <= float(RealmRng.MAX_JSON_SAFE_INT)
	return false


static func is_valid_slot(v: Variant) -> bool:
	if not _is_valid_int(v):
		return false
	var s := int(v)
	return s >= 0 and s < SaveGame.SHARED_SECTION


static func _parse_slot_key(k: Variant) -> Dictionary:
	if not (k is String or k is StringName or k is int) or k is bool:
		return {"ok": false, "slot": -1, "error": "slot key must be String or int"}
	var s := str(k)
	if s.is_empty() or s != s.strip_edges() or (s.length() > 1 and s.unicode_at(0) == 48) or s.length() > 3:
		return {"ok": false, "slot": -1, "error": "invalid slot key: %s" % s}
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return {"ok": false, "slot": -1, "error": "non-digit slot key: %s" % s}
	var val := s.to_int()
	if val < 0 or val >= SaveGame.SHARED_SECTION or str(val) != s:
		return {"ok": false, "slot": -1, "error": "slot key out of range: %s" % s}
	return {"ok": true, "slot": val, "error": ""}


static func _parse_pos_i64_key(k: Variant) -> Dictionary:
	if not (k is String or k is StringName or k is int) or k is bool:
		return {"ok": false, "id": 0, "error": "id key must be String or int"}
	var s := str(k)
	if s.is_empty() or s != s.strip_edges() or (s.length() > 1 and s.unicode_at(0) == 48) or s.length() > 19:
		return {"ok": false, "id": 0, "error": "invalid id key: %s" % s}
	for i in s.length():
		var c := s.unicode_at(i)
		if c < 48 or c > 57:
			return {"ok": false, "id": 0, "error": "non-digit id key: %s" % s}
	if s.length() == 19 and s > _INT64_MAX_STR:
		return {"ok": false, "id": 0, "error": "id key int64 overflow: %s" % s}
	var val := s.to_int()
	if val <= 0 or str(val) != s:
		return {"ok": false, "id": 0, "error": "id key must be positive: %s" % s}
	return {"ok": true, "id": val, "error": ""}


func _load_deed_judgement() -> void:
	_judgement_deeds.clear()
	var raw: Variant = DataRoot.load_json("dialogue/deed_surfacing.json")
	if raw is Dictionary:
		var j: Variant = (raw as Dictionary).get("judgement")
		if j is Dictionary and (j as Dictionary).get("deeds") is Dictionary:
			_judgement_deeds = ((j as Dictionary)["deeds"] as Dictionary).duplicate(true)


func _init_default_world() -> void:
	factions.clear()
	settlements.clear()
	_next_motion_seq = 1

	settlements[1001] = {"id": 1001, "name": "Draidor",   "controlling_faction": "iron_crown"}
	settlements[1002] = {"id": 1002, "name": "Belorgard", "controlling_faction": "free_guild"}
	settlements[1003] = {"id": 1003, "name": "Wilarwyn",  "controlling_faction": "hearth_watch"}

	register_faction({
		"id": "iron_crown",
		"name": "Council of the Iron Crown",
		"kind": "realm",
		"lawful": true,
		"max_infamy_for_rank": 300,
		"rivals": ["free_guild", "red_lanterns"],
		"allies": ["hearth_watch"],
		"ethos": {"bold": 35, "kind": 20, "honest": 55, "greedy": 25, "pious": 30, "ambitious": 50, "loyal": 70, "hot": -10},
		"councillors": [
			{"id": 500001, "name": "Lord Halric Vance",     "role": "chancellor",   "traits": {"bold": 20, "kind": -25, "honest": 30,  "greedy": 75,  "pious": 10,  "ambitious": 65, "loyal": 55,  "hot": 15}},
			{"id": 500002, "name": "Magistrate Sera Thorne","role": "justiciar",    "traits": {"bold": 40, "kind": 55,  "honest": 80,  "greedy": -45, "pious": 40,  "ambitious": 10, "loyal": 75,  "hot": -35}},
			{"id": 500003, "name": "Alderman Corvin Bell",  "role": "steward",      "traits": {"bold": -10,"kind": -10, "honest": -15, "greedy": 70,  "pious": -20, "ambitious": 40, "loyal": 20,  "hot": 25}},
			{"id": 500004, "name": "Dame Isolde Kestrel",   "role": "marshal",      "traits": {"bold": 75, "kind": 40,  "honest": 65,  "greedy": -30, "pious": 35,  "ambitious": 25, "loyal": 85,  "hot": -10}},
			{"id": 500005, "name": "Prior Ossian Grey",     "role": "prelate",      "traits": {"bold": -25,"kind": 25,  "honest": 50,  "greedy": 35,  "pious": 85,  "ambitious": 15, "loyal": 40,  "hot": -40}},
		],
	})

	register_faction({
		"id": "hearth_watch",
		"name": "Wardens of the Hearth Watch",
		"kind": "order",
		"lawful": true,
		"max_infamy_for_rank": 220,
		"rivals": ["red_lanterns"],
		"allies": ["iron_crown"],
		"ethos": {"bold": 70, "kind": 50, "honest": 75, "greedy": -45, "pious": 35, "ambitious": 10, "loyal": 85, "hot": -20},
		"councillors": [
			{"id": 500101, "name": "Captain Torwald Reed",  "role": "commander",    "traits": {"bold": 80, "kind": 45,  "honest": 75,  "greedy": -40, "pious": 25,  "ambitious": 20, "loyal": 90,  "hot": 10}},
			{"id": 500102, "name": "Warden Lyra Fenwick",   "role": "quartermaster","traits": {"bold": 35, "kind": 60,  "honest": 70,  "greedy": -20, "pious": 30,  "ambitious": 5,  "loyal": 80,  "hot": -45}},
			{"id": 500103, "name": "Sergeant Garren Pike",  "role": "drillmaster",  "traits": {"bold": 70, "kind": -15, "honest": 40,  "greedy": 35,  "pious": 10,  "ambitious": 30, "loyal": 65,  "hot": 55}},
			{"id": 500104, "name": "Clerk Rowan Ash",       "role": "auditor",      "traits": {"bold": -20,"kind": 20,  "honest": 85,  "greedy": 45,  "pious": 15,  "ambitious": 35, "loyal": 50,  "hot": -50}},
			{"id": 500105, "name": "Matron Edyth Barrow",   "role": "almoner",      "traits": {"bold": 15, "kind": 85,  "honest": 60,  "greedy": -65, "pious": 70,  "ambitious": -20,"loyal": 70,  "hot": -30}},
		],
	})

	register_faction({
		"id": "free_guild",
		"name": "Belorgard Free Merchants' Guild",
		"kind": "guild",
		"lawful": true,
		"max_infamy_for_rank": 400,
		"rivals": ["iron_crown"],
		"allies": [],
		"ethos": {"bold": 15, "kind": 10, "honest": 20, "greedy": 65, "pious": -10, "ambitious": 75, "loyal": 25, "hot": -15},
		"councillors": [
			{"id": 500201, "name": "Factor Maelis Pryor",    "role": "syndic",       "traits": {"bold": 10, "kind": 5,   "honest": 25,  "greedy": 80,  "pious": -15, "ambitious": 80, "loyal": 30,  "hot": -25}},
			{"id": 500202, "name": "Mastersmith Orin Hartley","role": "guildmaster",  "traits": {"bold": 45, "kind": 35,  "honest": 70,  "greedy": 20,  "pious": 15,  "ambitious": 50, "loyal": 60,  "hot": 20}},
			{"id": 500203, "name": "Mistress Vela Ashcombe",    "role": "factor",       "traits": {"bold": 20, "kind": 50,  "honest": 40,  "greedy": 40,  "pious": 10,  "ambitious": 65, "loyal": 35,  "hot": -15}},
			{"id": 500204, "name": "Broker Dain Holloway",    "role": "broker",       "traits": {"bold": -10,"kind": -25, "honest": -40, "greedy": 90,  "pious": -30, "ambitious": 75, "loyal": -15, "hot": 10}},
			{"id": 500205, "name": "Caravaner Tessa Merrow",  "role": "outfitter",    "traits": {"bold": 60, "kind": 40,  "honest": 55,  "greedy": 15,  "pious": 5,   "ambitious": 40, "loyal": 55,  "hot": -10}},
		],
	})

	register_faction({
		"id": "red_lanterns",
		"name": "Brotherhood of the Red Lantern",
		"kind": "bandit_company",
		"lawful": false,
		"max_infamy_for_rank": 1000,
		"rivals": ["iron_crown", "hearth_watch"],
		"allies": [],
		"ethos": {"bold": 60, "kind": -55, "honest": -70, "greedy": 85, "pious": -60, "ambitious": 65, "loyal": -25, "hot": 45},
		"councillors": [
			{"id": 500301, "name": "Sable Jack Harrow",     "role": "fence_boss",   "traits": {"bold": 65, "kind": -50, "honest": -75, "greedy": 90,  "pious": -55, "ambitious": 75, "loyal": -20, "hot": 35}},
			{"id": 500302, "name": "Kestrel Nyx",           "role": "smuggler",     "traits": {"bold": 55, "kind": -20, "honest": -60, "greedy": 70,  "pious": -40, "ambitious": 55, "loyal": 10,  "hot": -15}},
			{"id": 500303, "name": "Red Marek",             "role": "enforcer",     "traits": {"bold": 85, "kind": -80, "honest": -45, "greedy": 60,  "pious": -65, "ambitious": 45, "loyal": -10, "hot": 80}},
			{"id": 500304, "name": "Whispering Lorne",       "role": "spy",          "traits": {"bold": -15,"kind": -35, "honest": -90, "greedy": 75,  "pious": -30, "ambitious": 60, "loyal": -45, "hot": -60}},
			{"id": 500305, "name": "Mother Cinder",         "role": "quartermaster","traits": {"bold": 40, "kind": -40, "honest": -50, "greedy": 80,  "pious": -50, "ambitious": 50, "loyal": 25,  "hot": 20}},
		],
	})


## Bind live Chronicle realms, settlements, and seated notable councillors (exact 64-bit EntityIds).
## Councillors are the realm's own sworn notables (liege == realm id), rulers/heirs/nobles/officials first.
## Safe to call again (ValleyRankVerbs refreshes it each Chronicle day): motions and enacted policies are kept.
## One-shot form of the resumable bind (bind_chronicle_begin + bind_chronicle_step until done): the same result.
func bind_chronicle(chronicle: Object) -> Dictionary:
	var job := bind_chronicle_begin(chronicle)
	while not bind_chronicle_step(job):
		pass
	return job["result"]


## Realms registered per bind_chronicle_step; settlements bound per step (ValleyRankVerbs slices the daily re-read
## across frames, ValleySession.pump_p5_day).
const BIND_REALMS_PER_STEP := 4
const BIND_SETTLEMENTS_PER_STEP := 48


## A resumable bind_chronicle: run bind_chronicle_step(job) until it returns true; job["result"] is then what
## bind_chronicle returns. The Chronicle is read in the first steps (realms and settlements together, then the
## notables), so a job split over frames binds one Chronicle state as long as the Chronicle does not move between them.
func bind_chronicle_begin(chronicle: Object) -> Dictionary:
	var job := {"phase": "read", "chronicle": chronicle, "result": {}}
	if chronicle == null or not chronicle.has_method(&"get_realms") or not chronicle.has_method(&"get_settlements"):
		job["phase"] = "done"
		job["result"] = {"ok": false, "error": "invalid Chronicle object", "faction_keys": [], "settlement_ids": []}
	return job


## One slice of a bind_chronicle_begin job. True when the job is done (job["result"] set).
func bind_chronicle_step(job: Dictionary) -> bool:
	match String(job["phase"]):
		"done":
			return true
		"read":
			var ch: Object = job["chronicle"]
			job["realms"] = ch.call(&"get_realms")
			job["setls"] = ch.call(&"get_settlements")
			job["phase"] = "notables"
		"notables":
			var ch2: Object = job["chronicle"]
			var notables: Array = ch2.call(&"get_notables", COUNCIL_NOTABLE_SCAN) if ch2.has_method(&"get_notables") else []
			# P5: each realm's council is its own sworn notables (liege == realm id), the realm's officers first.
			var sworn_by_realm: Dictionary = {}
			for n_v: Variant in notables:
				if not (n_v is Dictionary):
					continue
				var lg := int((n_v as Dictionary).get("liege", 0))
				if lg == 0 or int((n_v as Dictionary).get("id", 0)) <= 0 or String((n_v as Dictionary).get("role", "")) == "child":
					continue
				if not sworn_by_realm.has(lg):
					sworn_by_realm[lg] = []
				(sworn_by_realm[lg] as Array).append(n_v)
			job["sworn_by_realm"] = sworn_by_realm
			job["sort_keys"] = sworn_by_realm.keys()
			job["i"] = 0
			job["phase"] = "sort"
		"sort":
			var sbr: Dictionary = job["sworn_by_realm"]
			var sk: Array = job["sort_keys"]
			var i0 := int(job["i"])
			var i1 := mini(sk.size(), i0 + BIND_REALMS_PER_STEP * 2)
			for k in range(i0, i1):
				sbr[sk[k]] = _council_order(sbr[sk[k]])
			job["i"] = i1
			if i1 >= sk.size():
				job["i"] = 0
				job["realm_key_by_id"] = {}
				job["faction_keys"] = [] as Array[String]
				job["realm_ids"] = [] as Array[int]
				job["phase"] = "realms"
		"realms":
			var realms: Array = job["realms"]
			var i0 := int(job["i"])
			var i1 := mini(realms.size(), i0 + BIND_REALMS_PER_STEP)
			for k in range(i0, i1):
				_bind_realm(job, realms[k])
			job["i"] = i1
			if i1 >= realms.size():
				job["i"] = 0
				job["setl_ids"] = [] as Array[int]
				job["slot_ids"] = active_slots()
				job["phase"] = "settlements"
		"settlements":
			var setls: Array = job["setls"]
			var i0 := int(job["i"])
			var i1 := mini(setls.size(), i0 + BIND_SETTLEMENTS_PER_STEP)
			var rkbi: Dictionary = job["realm_key_by_id"]
			var setl_ids: Array[int] = job["setl_ids"]
			for k in range(i0, i1):
				var s_v: Variant = setls[k]
				if not (s_v is Dictionary):
					continue
				var s: Dictionary = s_v
				var sid := int(s.get("id", 0))
				if sid <= 0:
					continue
				var owner_id := int(s.get("owner", 0))
				var ctrl := String(rkbi.get(owner_id, "iron_crown"))
				var chair: Variant = (settlements.get(sid, {}) as Dictionary).get("chair", null)
				settlements[sid] = {
					"id": sid,
					"name": String(s.get("name", "Settlement")),
					"controlling_faction": ctrl,
				}
				if chair is Dictionary:        # whom the town chose sits on, through the daily refresh and under a new lord
					settlements[sid]["chair"] = chair
					_seat_chair(sid)
				setl_ids.append(sid)
				for slot_id: int in job["slot_ids"]:
					if not _slots.has(slot_id):
						continue
					var smap: Dictionary = _slots[slot_id]["settlements"]
					if not smap.has(sid):
						smap[sid] = _make_blank_settlement_rep(sid)
			job["i"] = i1
			if i1 >= setls.size():
				job["result"] = {
					"ok": true,
					"realm_ids": job["realm_ids"],
					"faction_keys": job["faction_keys"],
					"settlement_ids": setl_ids,
				}
				for k2: String in ["chronicle", "realms", "setls", "sworn_by_realm", "sort_keys", "realm_key_by_id", "slot_ids"]:
					job.erase(k2)
				job["phase"] = "done"
				return true
	return false


func _bind_realm(job: Dictionary, r_v: Variant) -> void:
	if not (r_v is Dictionary):
		return
	var r: Dictionary = r_v
	if not bool(r.get("alive", true)):
		return
	var rid := int(r.get("id", 0))
	if rid <= 0:
		return
	var axes := CompanionParty.TRAIT_AXES
	var fid := "chron_realm_%d" % int(r.get("serial", rid & 0xFFFF))
	(job["realm_key_by_id"] as Dictionary)[rid] = fid
	(job["realm_ids"] as Array).append(rid)

	var councillors: Array = []
	for n_v: Variant in ((job["sworn_by_realm"] as Dictionary).get(rid, []) as Array):
		if councillors.size() >= COUNCIL_SEATS:
			break
		if not (n_v is Dictionary):
			continue
		var n: Dictionary = n_v
		var nid := int(n.get("id", 0))
		if nid <= 0:
			continue
		var n_traits: Dictionary = {}
		var raw_t: Variant = n.get("traits", PackedInt32Array())
		for i in axes.size():
			var tv := 0
			if raw_t is PackedInt32Array and i < (raw_t as PackedInt32Array).size():
				tv = clampi(int((raw_t as PackedInt32Array)[i]), -100, 100)
			elif raw_t is Array and i < (raw_t as Array).size():
				tv = clampi(int((raw_t as Array)[i]), -100, 100)
			n_traits[axes[i]] = tv
		councillors.append({
			"id": nid,
			"name": String(n.get("name", "Councillor")),
			"role": String(n.get("role", "councillor")),
			"traits": n_traits,
		})

	var prev_motions: Variant = (factions[fid] as Dictionary).get("motions") if factions.has(fid) else null
	var prev_enacted: Variant = (factions[fid] as Dictionary).get("enacted_policies") if factions.has(fid) else null
	var delegate: Dictionary = (factions[fid] as Dictionary).get("delegate", {}) if factions.has(fid) else {}
	register_faction({
		"id": fid,
		"name": String(r.get("name", fid)),
		"kind": "realm",
		"lawful": true,
		"max_infamy_for_rank": 350,
		"rivals": [],
		"allies": [],
		"ethos": {"bold": 35, "kind": 20, "honest": 55, "greedy": 20, "pious": 25, "ambitious": 45, "loyal": 65, "hot": -10},
		"councillors": councillors,
		"chronicle_faction_id": rid,
		"chronicle_capital_id": int(r.get("capital", 0)),
		"chronicle_leader_id": int(r.get("leader", 0)),
	})
	# A re-bind (the daily refresh) keeps the council's open motions and enacted policies.
	if prev_motions is Dictionary:
		(factions[fid] as Dictionary)["motions"] = prev_motions
	if prev_enacted is Array:
		(factions[fid] as Dictionary)["enacted_policies"] = prev_enacted
	if not delegate.is_empty():
		seat_delegate(fid, delegate)
	(factions[fid] as Dictionary)["chronicle_wars"] = int(r.get("wars", 0))
	(factions[fid] as Dictionary)["chronicle_alive"] = true
	(job["faction_keys"] as Array).append(fid)


## `sworn` (notable rows) in council order: role priority (COUNCIL_ROLE_ORDER), then id. The order of a
## sort_custom on (priority, id), done as native sorts per role (ids are unique EntityIds): a few times faster.
static func _council_order(sworn: Array) -> Array:
	var by_prio: Dictionary = {}
	for n_v: Variant in sworn:
		var n: Dictionary = n_v
		var pr := _council_role_priority(String(n.get("role", "")))
		if not by_prio.has(pr):
			by_prio[pr] = {}
		(by_prio[pr] as Dictionary)[int(n.get("id", 0))] = n
	var prios := by_prio.keys()
	prios.sort()
	var out: Array = []
	for pr_v: Variant in prios:
		var rows: Dictionary = by_prio[pr_v]
		var ids := rows.keys()
		ids.sort()
		for id_v: Variant in ids:
			out.append(rows[id_v])
	if out.size() != sworn.size():          # a repeated id (never from the Chronicle): the plain comparator sort
		out = sworn.duplicate()
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var pa := _council_role_priority(String(a.get("role", "")))
			var pb := _council_role_priority(String(b.get("role", "")))
			if pa != pb:
				return pa < pb
			return int(a.get("id", 0)) < int(b.get("id", 0))
		)
	return out


static func _council_role_priority(role: String) -> int:
	var i := COUNCIL_ROLE_ORDER.find(role.to_lower())
	return i if i >= 0 else COUNCIL_ROLE_ORDER.size()


func register_faction(spec: Dictionary) -> Dictionary:
	if not (spec.get("id") is String):
		return {"ok": false, "error": "faction id required"}
	var fid := String(spec["id"]).strip_edges()
	if fid.is_empty():
		return {"ok": false, "error": "faction id required"}
	if spec.has("lawful") and not (spec["lawful"] is bool):
		return {"ok": false, "error": "lawful must be bool"}
	if spec.has("max_infamy_for_rank") and (not _is_valid_int(spec["max_infamy_for_rank"]) or int(spec["max_infamy_for_rank"]) < 0):
		return {"ok": false, "error": "max_infamy_for_rank must be non-negative int"}
	if spec.has("rivals"):
		if not (spec["rivals"] is Array):
			return {"ok": false, "error": "rivals must be Array"}
		for rv: Variant in spec["rivals"]:
			if not (rv is String) or String(rv).strip_edges().is_empty():
				return {"ok": false, "error": "rivals entries must be non-empty Strings"}
	if spec.has("allies"):
		if not (spec["allies"] is Array):
			return {"ok": false, "error": "allies must be Array"}
		for av: Variant in spec["allies"]:
			if not (av is String) or String(av).strip_edges().is_empty():
				return {"ok": false, "error": "allies entries must be non-empty Strings"}
	if spec.has("ethos"):
		if not (spec["ethos"] is Dictionary):
			return {"ok": false, "error": "ethos must be Dictionary"}
		for ek: Variant in (spec["ethos"] as Dictionary).keys():
			if not (ek is String) or not _is_valid_int((spec["ethos"] as Dictionary)[ek]):
				return {"ok": false, "error": "ethos values must be ints"}
	if spec.has("councillors"):
		if not (spec["councillors"] is Array):
			return {"ok": false, "error": "councillors must be Array"}
		for cv: Variant in spec["councillors"]:
			if not (cv is Dictionary) or not _is_valid_int((cv as Dictionary).get("id")):
				return {"ok": false, "error": "councillor entries must be Dictionaries with int id"}
			var cd: Dictionary = cv
			if cd.has("traits"):
				if not (cd["traits"] is Dictionary):
					return {"ok": false, "error": "councillor traits must be Dictionary"}
				for tk: Variant in (cd["traits"] as Dictionary).keys():
					if not (tk is String) or not _is_valid_int((cd["traits"] as Dictionary)[tk]):
						return {"ok": false, "error": "councillor trait values must be ints"}

	var entry := {
		"id": fid,
		"name": String(spec["name"]) if (spec.get("name") is String) else fid,
		"kind": String(spec["kind"]) if (spec.get("kind") is String) else "realm",
		"lawful": bool(spec.get("lawful", true)),
		"max_infamy_for_rank": int(spec.get("max_infamy_for_rank", 350)),
		"rivals": (spec.get("rivals", []) as Array).duplicate(),
		"allies": (spec.get("allies", []) as Array).duplicate(),
		"ethos": (spec.get("ethos", {}) as Dictionary).duplicate(true),
		"councillors": (spec.get("councillors", []) as Array).duplicate(true),
		"chronicle_faction_id": int(spec.get("chronicle_faction_id", 0)),
		"chronicle_capital_id": int(spec.get("chronicle_capital_id", 0)),
		"chronicle_leader_id": int(spec.get("chronicle_leader_id", 0)),
		"motions": {},
		"enacted_policies": [],
	}
	factions[fid] = entry
	for slot_id: int in active_slots():
		var fdict: Dictionary = _slots[slot_id]["factions"]
		if not fdict.has(fid):
			fdict[fid] = _make_blank_faction_rep(fid)
	return {"ok": true, "faction_id": fid}


func register_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot"}
	if _slots.has(player_slot):
		return {"ok": false, "error": "player_slot already registered"}
	var facs: Dictionary = {}
	for fid: String in factions.keys():
		facs[fid] = _make_blank_faction_rep(fid)
	var setls: Dictionary = {}
	for sid_v: Variant in settlements.keys():
		var sid := int(sid_v)
		setls[sid] = _make_blank_settlement_rep(sid)
	_slots[player_slot] = {
		"player_slot": player_slot,
		"factions": facs,
		"settlements": setls,
		"deed_log": [],
		"verb_log": [],
	}
	return {"ok": true, "player_slot": player_slot}


func unregister_slot(player_slot: int) -> Dictionary:
	if not is_valid_slot(player_slot) or not _slots.has(player_slot):
		return {"ok": false, "error": "unknown player_slot"}
	_slots.erase(player_slot)
	return {"ok": true, "player_slot": player_slot}


func has_slot(player_slot: int) -> bool:
	return is_valid_slot(player_slot) and _slots.has(player_slot)


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for k: Variant in _slots.keys():
		out.append(int(k))
	out.sort()
	return out


func _make_blank_faction_rep(fid: String) -> Dictionary:
	return {
		"faction_id": fid,
		"fame": 0,
		"infamy": 0,
		"trust": 0,
		"standing": 0,
		"rank_index": 0,
		"rank_id": "outsider",
		"positive_deeds": 0,
		"negative_deeds": 0,
		"verbs_used": {},
	}


func _make_blank_settlement_rep(sid: int) -> Dictionary:
	return {
		"settlement_id": sid,
		"fame": 0,
		"infamy": 0,
		"trust": 0,
		"standing": 0,
	}


func _faction_settlement_id(faction_id: String) -> int:
	if factions.has(faction_id):
		var cap := int((factions[faction_id] as Dictionary).get("chronicle_capital_id", 0))
		if cap > 0:
			return cap
	var skeys: Array = settlements.keys()
	skeys.sort()
	for sk: Variant in skeys:
		var s: Dictionary = settlements[sk]
		if String(s.get("controlling_faction", "")) == faction_id:
			return int(sk)
	return 1001


func resolve_canonical_deed(deed_kind: String) -> String:
	if _judgement_deeds.has(deed_kind):
		return deed_kind
	if DEED_ALIASES.has(deed_kind):
		return String(DEED_ALIASES[deed_kind])
	var pref := "deed." + deed_kind
	if _judgement_deeds.has(pref):
		return pref
	return ""


func score_deed_for_ethos(deed_kind: String, ethos: Dictionary) -> Dictionary:
	var canon := resolve_canonical_deed(deed_kind)
	if canon.is_empty():
		return {"ok": false, "error": "unknown deed_kind: %s" % deed_kind}
	var row: Dictionary = _judgement_deeds[canon]
	var base := float(row.get("base", 0))
	var poles: Dictionary = row.get("poles", {})
	var j := base
	for pole_k: Variant in poles.keys():
		var pk := String(pole_k)
		var w := float(poles[pole_k])
		var strength := _pole_strength(ethos, pk)
		j += w * (strength / 100.0)
	if deed_kind == "raid_caravan":
		j += -12.0 + 0.35 * _pole_strength(ethos, "greedy") + 0.35 * _pole_strength(ethos, "cruel") - 0.25 * _pole_strength(ethos, "honest")
	elif deed_kind == "smuggle_cargo":
		j += 0.35 * _pole_strength(ethos, "greedy") + 0.30 * _pole_strength(ethos, "deceitful") - 0.25 * _pole_strength(ethos, "loyal")
	elif deed_kind == "help_poor":
		j += 15.0 + 0.25 * _pole_strength(ethos, "kind") + 0.20 * _pole_strength(ethos, "generous") - 0.15 * _pole_strength(ethos, "greedy")
	j = clampf(j, -100.0, 100.0)
	return {"ok": true, "canonical": canon, "score": j, "violent": bool(row.get("violent", false))}


static func _pole_strength(traits: Dictionary, pole: String) -> float:
	match pole:
		"bold":      return maxf(0.0, float(traits.get("bold", 0)))
		"timid":     return maxf(0.0, -float(traits.get("bold", 0)))
		"kind":      return maxf(0.0, float(traits.get("kind", 0)))
		"cruel":     return maxf(0.0, -float(traits.get("kind", 0)))
		"honest":    return maxf(0.0, float(traits.get("honest", 0)))
		"deceitful": return maxf(0.0, -float(traits.get("honest", 0)))
		"greedy":    return maxf(0.0, float(traits.get("greedy", 0)))
		"generous":  return maxf(0.0, -float(traits.get("greedy", 0)))
		"pious":     return maxf(0.0, float(traits.get("pious", 0)))
		"profane":   return maxf(0.0, -float(traits.get("pious", 0)))
		"ambitious": return maxf(0.0, float(traits.get("ambitious", 0)))
		"content":   return maxf(0.0, -float(traits.get("ambitious", 0)))
		"loyal":     return maxf(0.0, float(traits.get("loyal", 0)))
		"fickle":    return maxf(0.0, -float(traits.get("loyal", 0)))
		"hot":       return maxf(0.0, float(traits.get("hot", 0)))
		"calm":      return maxf(0.0, -float(traits.get("hot", 0)))
		_:           return 0.0


func record_deed(player_slot: int, faction_id: String, deed_kind: String, settlement_id: int = 0, magnitude: float = 1.0, opts: Dictionary = {}) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	if not _is_valid_finite_number(magnitude) or magnitude <= 0.0 or magnitude > 10.0:
		return {"ok": false, "error": "magnitude must be finite in (0, 10]"}
	if settlement_id < 0:
		return {"ok": false, "error": "invalid settlement_id"}
	if settlement_id > 0 and not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown settlement_id: %d" % settlement_id}

	var fac: Dictionary = factions[faction_id]
	var sc := score_deed_for_ethos(deed_kind, fac["ethos"] as Dictionary)
	if not bool(sc["ok"]):
		return sc

	var sdata: Dictionary = _slots[player_slot]
	var frep: Dictionary = (sdata["factions"] as Dictionary)[faction_id]
	var density_scale := faction_density_scale(String(fac.get("kind", "realm")))
	if density_scale <= 0.0:
		return {
			"ok": true,
			"suppressed": true,
			"reason": "faction_category_off",
			"player_slot": player_slot,
			"faction_id": faction_id,
			"deed_kind": deed_kind,
			"standing_delta": 0,
			"trust_delta": 0,
			"fame_delta": 0,
			"infamy_delta": 0,
			"faction_rep": frep.duplicate(true),
			"settlement_rep": get_settlement_rep(player_slot, settlement_id) if settlement_id > 0 else {},
			"spillovers": [],
		}

	var raw_j := float(sc["score"])
	var standing_delta := int(round(raw_j * 2.2 * magnitude * density_scale))
	if raw_j >= 0.0 and standing_delta == 0:
		standing_delta = maxi(1, int(round(12.0 * magnitude * density_scale)))
	elif raw_j < 0.0 and standing_delta == 0:
		standing_delta = -maxi(1, int(round(12.0 * magnitude * density_scale)))

	var trust_delta := int(round(float(standing_delta) * 0.72))
	var fame_delta := 0
	var infamy_delta := 0
	if standing_delta >= 0:
		fame_delta = maxi(4, int(round(absf(float(standing_delta)) * 0.55)))
	else:
		infamy_delta = maxi(6, int(round(absf(float(standing_delta)) * 0.75)))
	if not bool(fac["lawful"]) and (deed_kind in ["raid_caravan", "burn_granary", "steal", "smuggle_cargo", "deed.Arson", "deed.Theft", "deed.Kill"]):
		infamy_delta = maxi(infamy_delta, int(round(28.0 * magnitude * density_scale)))

	frep["standing"] = clampi(int(frep["standing"]) + standing_delta, -1000, 1000)
	frep["trust"] = clampi(int(frep["trust"]) + trust_delta, -1000, 1000)
	frep["fame"] = clampi(int(frep["fame"]) + fame_delta, 0, 1000)
	frep["infamy"] = clampi(int(frep["infamy"]) + infamy_delta, 0, 1000)
	if standing_delta > 0:
		frep["positive_deeds"] = int(frep["positive_deeds"]) + 1
	elif standing_delta < 0:
		frep["negative_deeds"] = int(frep["negative_deeds"]) + 1

	var spillovers: Array[Dictionary] = []
	for rival_v: Variant in fac["rivals"]:
		var rfid := String(rival_v)
		if not factions.has(rfid):
			continue
		var r_scale := faction_density_scale(String((factions[rfid] as Dictionary).get("kind", "realm")))
		if r_scale <= 0.0:
			continue
		var rdelta := -int(round(float(standing_delta) * RIVALRY_SPILLOVER_RATIO * r_scale))
		if rdelta == 0 and standing_delta != 0:
			rdelta = -1 if standing_delta > 0 else 1
		var rrep: Dictionary = (sdata["factions"] as Dictionary)[rfid]
		rrep["standing"] = clampi(int(rrep["standing"]) + rdelta, -1000, 1000)
		rrep["trust"] = clampi(int(rrep["trust"]) + int(round(float(rdelta) * 0.6)), -1000, 1000)
		if rdelta < 0:
			rrep["infamy"] = clampi(int(rrep["infamy"]) + int(round(absf(float(rdelta)) * 0.35)), 0, 1000)
		spillovers.append({"faction_id": rfid, "relation": "rival", "standing_delta": rdelta, "new_standing": int(rrep["standing"])})

	for ally_v: Variant in fac["allies"]:
		var afid := String(ally_v)
		if not factions.has(afid):
			continue
		var a_scale := faction_density_scale(String((factions[afid] as Dictionary).get("kind", "realm")))
		if a_scale <= 0.0:
			continue
		var adelta := int(round(float(standing_delta) * ALLY_SPILLOVER_RATIO * a_scale))
		var arep: Dictionary = (sdata["factions"] as Dictionary)[afid]
		arep["standing"] = clampi(int(arep["standing"]) + adelta, -1000, 1000)
		arep["trust"] = clampi(int(arep["trust"]) + int(round(float(adelta) * 0.6)), -1000, 1000)
		if adelta > 0:
			arep["fame"] = clampi(int(arep["fame"]) + int(round(float(adelta) * 0.3)), 0, 1000)
		spillovers.append({"faction_id": afid, "relation": "ally", "standing_delta": adelta, "new_standing": int(arep["standing"])})

	var setl_result: Dictionary = {}
	if settlement_id > 0:
		var srep: Dictionary = (sdata["settlements"] as Dictionary)[settlement_id]
		var s_standing_delta := int(round(float(standing_delta) * 0.85))
		srep["standing"] = clampi(int(srep["standing"]) + s_standing_delta, -1000, 1000)
		srep["trust"] = clampi(int(srep["trust"]) + int(round(float(trust_delta) * 0.85)), -1000, 1000)
		srep["fame"] = clampi(int(srep["fame"]) + fame_delta, 0, 1000)
		srep["infamy"] = clampi(int(srep["infamy"]) + infamy_delta, 0, 1000)
		setl_result = srep.duplicate(true)

	var log_entry := {
		"faction_id": faction_id,
		"settlement_id": settlement_id,
		"deed_kind": deed_kind,
		"canonical_deed": String(sc["canonical"]),
		"standing_delta": standing_delta,
		"trust_delta": trust_delta,
		"fame_delta": fame_delta,
		"infamy_delta": infamy_delta,
		"note": String(opts.get("note", "")),
	}
	(sdata["deed_log"] as Array).append(log_entry)

	return {
		"ok": true,
		"player_slot": player_slot,
		"faction_id": faction_id,
		"deed_kind": deed_kind,
		"standing_delta": standing_delta,
		"trust_delta": trust_delta,
		"fame_delta": fame_delta,
		"infamy_delta": infamy_delta,
		"faction_rep": frep.duplicate(true),
		"settlement_rep": setl_result,
		"spillovers": spillovers,
	}


func promote_rank(player_slot: int, faction_id: String, step_all: bool = false, tick: int = 0) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}

	var fac: Dictionary = factions[faction_id]
	if not is_faction_category_enabled(String(fac.get("kind", "realm"))):
		return {"ok": false, "error": "faction_category_off"}
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	var cur := int(frep["rank_index"])
	if cur >= RANK_LADDER.size() - 1:
		return {"ok": false, "error": "already_max_rank", "rank_index": cur, "rank_id": String(frep["rank_id"])}

	var promoted_steps: Array[String] = []
	while cur < RANK_LADDER.size() - 1:
		var next_def: Dictionary = RANK_LADDER[cur + 1]
		if int(frep["standing"]) < int(next_def["min_standing"]):
			if promoted_steps.is_empty():
				return {"ok": false, "error": "standing_too_low", "required": int(next_def["min_standing"]), "current": int(frep["standing"])}
			break
		if int(frep["trust"]) < int(next_def["min_trust"]):
			if promoted_steps.is_empty():
				return {"ok": false, "error": "trust_too_low", "required": int(next_def["min_trust"]), "current": int(frep["trust"])}
			break
		if int(frep["positive_deeds"]) < int(next_def["min_deeds"]):
			if promoted_steps.is_empty():
				return {"ok": false, "error": "insufficient_deeds", "required": int(next_def["min_deeds"]), "current": int(frep["positive_deeds"])}
			break
		if bool(fac["lawful"]) and int(frep["infamy"]) > int(fac["max_infamy_for_rank"]):
			if promoted_steps.is_empty():
				return {"ok": false, "error": "infamy_too_high", "max_infamy": int(fac["max_infamy_for_rank"]), "current": int(frep["infamy"])}
			break
		cur += 1
		frep["rank_index"] = cur
		frep["rank_id"] = String(next_def["id"])
		promoted_steps.append(String(next_def["id"]))
		if not step_all:
			break

	if notice_feed != null and notice_feed.has_slot(player_slot):
		var rank_label := String((RANK_LADDER[cur] as Dictionary)["label"])
		notice_feed.push_event(player_slot, "event.OfficeGranted", {
			"settlement_id": _faction_settlement_id(faction_id),
			"player_caused": true,
			"importance": 0.72,
			"tick": tick,
			"text": "Promoted to %s in %s." % [rank_label, String(fac["name"])],
		})

	return {
		"ok": true,
		"player_slot": player_slot,
		"faction_id": faction_id,
		"rank_index": cur,
		"rank_id": String(frep["rank_id"]),
		"promoted_steps": promoted_steps,
		"unlocked_verbs": get_unlocked_rank_verbs(player_slot, faction_id),
	}


func get_unlocked_rank_verbs(player_slot: int, faction_id: String) -> Array[String]:
	var out: Array[String] = []
	if not has_slot(player_slot) or not factions.has(faction_id):
		return out
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	var ridx := int(frep["rank_index"])
	var standing := int(frep["standing"])
	var keys: Array = RANK_VERBS.keys()
	keys.sort()
	for vk: Variant in keys:
		var vd: Dictionary = RANK_VERBS[vk]
		if ridx >= int(vd["min_rank"]) and standing >= int(vd["min_standing"]):
			out.append(String(vk))
	return out


func invoke_rank_verb(player_slot: int, faction_id: String, verb_id: String, args: Dictionary = {}) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	if not RANK_VERBS.has(verb_id):
		return {"ok": false, "error": "unknown rank verb: %s" % verb_id}

	var vd: Dictionary = RANK_VERBS[verb_id]
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	var cur_rank := int(frep["rank_index"])
	var cur_standing := int(frep["standing"])
	if cur_rank < int(vd["min_rank"]):
		return {
			"ok": false,
			"error": "rank_too_low",
			"verb_id": verb_id,
			"required_rank": int(vd["min_rank"]),
			"current_rank": cur_rank,
		}
	if cur_standing < int(vd["min_standing"]):
		return {
			"ok": false,
			"error": "standing_too_low",
			"verb_id": verb_id,
			"required_standing": int(vd["min_standing"]),
			"current_standing": cur_standing,
		}

	if verb_id == "sponsor_decree":
		if not (args.get("motion_kind", "") is String):
			return {"ok": false, "error": "motion_kind must be String"}
		if args.has("title") and not (args["title"] is String):
			return {"ok": false, "error": "title must be String"}
		return propose_motion(player_slot, faction_id, String(args.get("motion_kind", "")), String(args.get("title", "")))
	if verb_id == "petition_council":
		if not (args.get("motion_id", "") is String):
			return {"ok": false, "error": "motion_id must be String"}
		if not _is_valid_int(args.get("councillor_id")):
			return {"ok": false, "error": "councillor_id must be an int"}
		if args.has("method") and not (args["method"] is String):
			return {"ok": false, "error": "method must be String"}
		return lobby_councillor(
			player_slot, faction_id,
			String(args.get("motion_id", "")),
			int(args["councillor_id"]),
			String(args.get("method", "persuade"))
		)
	if verb_id == "cast_council_vote":
		if not (args.get("motion_id", "") is String) or not (args.get("vote", "") is String):
			return {"ok": false, "error": "motion_id and vote must be String"}
		return cast_player_vote(
			player_slot, faction_id,
			String(args.get("motion_id", "")),
			String(args.get("vote", ""))
		)

	if verb_id == "requisition_supplies" and rations_fn.is_valid():
		var got: Dictionary = rations_fn.call(player_slot, faction_id)
		if not bool(got.get("ok", false)):
			return {"ok": false, "error": String(got.get("error", "refused")), "verb_id": verb_id, "outcome": String(got.get("outcome", ""))}
		args = {"outcome": String(got.get("outcome", ""))}
	var vused: Dictionary = frep["verbs_used"]
	vused[verb_id] = int(vused.get(verb_id, 0)) + 1
	var outcome := ""
	match verb_id:
		"requisition_supplies":
			outcome = String(args["outcome"]) if rations_fn.is_valid() else "Issued 3 days field rations, bandages, and iron whetstone from %s depot." % String((factions[faction_id] as Dictionary)["name"])
		"call_escort":
			outcome = "Two sworn outriders assigned to escort Slot %d across province roads." % player_slot
		"inspect_vault":
			outcome = "Vault audit granted: treasury reserves verified sealed and solvent."
		_:
			outcome = String(vd["effect"])

	(_slots[player_slot]["verb_log"] as Array).append({
		"faction_id": faction_id,
		"verb_id": verb_id,
		"rank_id": String(frep["rank_id"]),
		"outcome": outcome,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"faction_id": faction_id,
		"verb_id": verb_id,
		"rank_id": String(frep["rank_id"]),
		"outcome": outcome,
	}


## Why the slot may not put `motion_kind` before the council now, as propose_motion answers it; {} when it may.
func motion_refusal(player_slot: int, faction_id: String, motion_kind: String) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	if not MOTION_CATALOG.has(motion_kind):
		return {"ok": false, "error": "unknown motion_kind: %s" % motion_kind}

	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	var req_rank := int((RANK_VERBS["sponsor_decree"] as Dictionary)["min_rank"])
	var req_stand := int((RANK_VERBS["sponsor_decree"] as Dictionary)["min_standing"])
	if int(frep["rank_index"]) < req_rank:
		return {"ok": false, "error": "rank_too_low", "required_rank": req_rank, "current_rank": int(frep["rank_index"])}
	if int(frep["standing"]) < req_stand:
		return {"ok": false, "error": "standing_too_low", "required_standing": req_stand, "current_standing": int(frep["standing"])}

	var fac: Dictionary = factions[faction_id]
	if not is_faction_category_enabled(String(fac.get("kind", "realm"))):
		return {"ok": false, "error": "faction_category_off"}
	var motions: Dictionary = fac["motions"]
	for ex_mid: Variant in motions.keys():
		var ex_m: Dictionary = motions[ex_mid]
		if String(ex_m.get("motion_kind", "")) == motion_kind and String(ex_m.get("status", "")) == "open":
			return {"ok": false, "error": "duplicate_open_motion", "existing_motion_id": String(ex_mid), "motion_kind": motion_kind}
	for ep_v: Variant in fac["enacted_policies"]:
		var ep: Dictionary = ep_v
		if String(ep.get("motion_kind", "")) == motion_kind:
			return {"ok": false, "error": "policy_already_enacted", "motion_kind": motion_kind}
	return {}


func propose_motion(player_slot: int, faction_id: String, motion_kind: String, title_override: String = "") -> Dictionary:
	var no := motion_refusal(player_slot, faction_id, motion_kind)
	if not no.is_empty():
		return no
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	var mdef: Dictionary = MOTION_CATALOG[motion_kind]
	var mid := "mot_%s_%03d" % [faction_id, _next_motion_seq]
	_next_motion_seq += 1

	var motion := {
		"motion_id": mid,
		"faction_id": faction_id,
		"motion_kind": motion_kind,
		"title": title_override if not title_override.strip_edges().is_empty() else String(mdef["title"]),
		"sponsor_slot": player_slot,
		"status": "open",
		"lobby_sway": {},
		"player_votes": {},
		"result": {},
	}
	((factions[faction_id] as Dictionary)["motions"] as Dictionary)[mid] = motion
	var vused: Dictionary = frep["verbs_used"]
	vused["sponsor_decree"] = int(vused.get("sponsor_decree", 0)) + 1
	return {"ok": true, "motion_id": mid, "motion": motion.duplicate(true)}


## Cloud MQ (docs/cloud/mq/DRAWN_IN.md): somebody of the realm, not a player, puts `motion_kind` before its council. It is
## nobody's slot (TOWN_SPONSOR: no standing sways it) and is resolved, voted on and saved like any other; `tabled_by` names the
## councillor who wants it most.
const TOWN_SPONSOR := 254


func table_motion(faction_id: String, motion_kind: String) -> Dictionary:
	var why := table_why(faction_id, motion_kind)
	if why != "":
		return {"ok": false, "error": why}
	var mid := "mot_%s_%03d" % [faction_id, _next_motion_seq]
	_next_motion_seq += 1
	var mot := {"motion_id": mid, "faction_id": faction_id, "motion_kind": motion_kind, "title": String((MOTION_CATALOG[motion_kind] as Dictionary)["title"]),
		"sponsor_slot": TOWN_SPONSOR, "tabled_by": "", "status": "open", "lobby_sway": {}, "player_votes": {}, "result": {}}
	((factions[faction_id] as Dictionary)["motions"] as Dictionary)[mid] = mot
	var best := {}
	for bl: Dictionary in council_ballots(faction_id, mid)["ballots"]:
		if best.is_empty() or float(bl["score"]) > float(best["score"]):
			best = bl
	mot["tabled_by"] = String(best.get("name", ""))
	return {"ok": true, "motion_id": mid}


## Why `motion_kind` cannot be put before the council now ("" when it can): propose_motion's reasons without the slot's.
func table_why(faction_id: String, motion_kind: String) -> String:
	if not factions.has(faction_id) or not MOTION_CATALOG.has(motion_kind):
		return "unknown"
	var fac: Dictionary = factions[faction_id]
	if not is_faction_category_enabled(String(fac.get("kind", "realm"))):
		return "faction_category_off"
	if (fac["councillors"] as Array).is_empty():
		return "no_council"
	for m: Variant in (fac["motions"] as Dictionary).values():
		if String((m as Dictionary).get("motion_kind", "")) == motion_kind and String((m as Dictionary).get("status", "")) == "open":
			return "duplicate_open_motion"
	for ep: Variant in fac["enacted_policies"]:
		if String((ep as Dictionary).get("motion_kind", "")) == motion_kind:
			return "policy_already_enacted"
	return ""


## The seat a town's trades hold beside the realm's own councillors (cloud MQ, the matter "guild_seat"): one voter more, kept
## when the council is read again from the Chronicle. `row`: {id, name, role, traits, mandate: {motion_kind: score}}; the
## mandate is what the holder promised for the seat and is added to every score of theirs. {} empties the seat.
func seat_delegate(faction_id: String, row: Dictionary) -> bool:
	if not factions.has(faction_id):
		return false
	var fac: Dictionary = factions[faction_id]
	var was := int((fac.get("delegate", {}) as Dictionary).get("id", 0))
	var cs: Array = (fac["councillors"] as Array).filter(func(c: Variant) -> bool: return int((c as Dictionary)["id"]) != was or was == 0)
	fac["councillors"] = cs
	if row.is_empty():
		fac.erase("delegate")
		return true
	fac["delegate"] = row.duplicate(true)
	cs.append(row.duplicate(true))
	return true


static func _mandate(cd: Dictionary, motion_kind: String) -> float:
	return float((cd.get("mandate", {}) as Dictionary).get(motion_kind, 0))


## What was said or handed in before the vote: every councillor leans by `sway` (within the lobby's own bounds).
func petition(faction_id: String, motion_id: String, sway: int) -> bool:
	if not factions.has(faction_id):
		return false
	var fac: Dictionary = factions[faction_id]
	var mot: Dictionary = (fac["motions"] as Dictionary).get(motion_id, {})
	if String(mot.get("status", "")) != "open":
		return false
	var lmap: Dictionary = mot["lobby_sway"]
	for c: Variant in fac["councillors"]:
		var k := str(int((c as Dictionary)["id"]))
		lmap[k] = clampi(int(lmap.get(k, 0)) + sway, -SWAY_MAX, SWAY_MAX)
	return true


## How many councillors would vote aye and nay as things stand (resolve_council_vote's own sum, nothing changed).
func leaning(faction_id: String, motion_id: String) -> Vector2i:
	if not factions.has(faction_id):
		return Vector2i.ZERO
	if String(get_motion(faction_id, motion_id).get("status", "")) != "open":
		return Vector2i.ZERO
	var out := Vector2i.ZERO
	for b: Dictionary in council_ballots(faction_id, motion_id)["ballots"]:
		out += Vector2i(int(String(b["vote"]) == "aye"), int(String(b["vote"]) == "nay"))
	return out


## What `cd` will say to `mot` as it stands now, by the one count of the council (council_ballots).
func councillor_score(cd: Dictionary, mot: Dictionary, faction_id: String) -> float:
	for b: Dictionary in council_ballots(faction_id, String(mot["motion_id"]))["ballots"]:
		if int(b["id"]) == int(cd["id"]):
			return float(b["score"])
	return 0.0


## Why no councillor would hear the slot on `motion_id` now, as lobby_councillor answers it; {} when they would.
func lobby_refusal(player_slot: int, faction_id: String, motion_id: String) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	if int(frep["rank_index"]) < int((RANK_VERBS["petition_council"] as Dictionary)["min_rank"]):
		return {"ok": false, "error": "rank_too_low"}
	if int(frep["standing"]) < int((RANK_VERBS["petition_council"] as Dictionary)["min_standing"]):
		return {"ok": false, "error": "standing_too_low"}

	var fac: Dictionary = factions[faction_id]
	if not is_faction_category_enabled(String(fac.get("kind", "realm"))):
		return {"ok": false, "error": "faction_category_off"}
	var motions: Dictionary = fac["motions"]
	if not motions.has(motion_id):
		return {"ok": false, "error": "unknown motion_id: %s" % motion_id}
	if String((motions[motion_id] as Dictionary)["status"]) != "open":
		return {"ok": false, "error": "motion_closed"}
	return {}


func lobby_councillor(player_slot: int, faction_id: String, motion_id: String, councillor_id: int, method: String = "persuade", against: bool = false) -> Dictionary:
	if not (method in ["persuade", "favor", "appeal_honour"]):
		return {"ok": false, "error": "unknown lobby method: %s" % method}
	var no := lobby_refusal(player_slot, faction_id, motion_id)
	if not no.is_empty():
		return no
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	var fac: Dictionary = factions[faction_id]
	var mot: Dictionary = (fac["motions"] as Dictionary)[motion_id]

	var target_c: Dictionary = {}
	for c_v: Variant in fac["councillors"]:
		var cd: Dictionary = c_v
		if int(cd["id"]) == councillor_id:
			target_c = cd
			break
	if target_c.is_empty():
		return {"ok": false, "error": "unknown councillor_id: %d" % councillor_id}

	var tr: Dictionary = target_c["traits"]
	var sway := 0
	match method:
		"persuade":
			sway = 22 + int(round(float(frep["trust"]) / 35.0)) + int(round(_pole_strength(tr, "calm") * 0.15))
		"favor":
			sway = int(round(_pole_strength(tr, "greedy") * 0.45 - _pole_strength(tr, "honest") * 0.50)) + 10
		"appeal_honour":
			sway = int(round(_pole_strength(tr, "honest") * 0.35 + _pole_strength(tr, "loyal") * 0.30)) + 8
	if against:                       # the same word, asked for the other ballot
		sway = -sway

	var lmap: Dictionary = mot["lobby_sway"]
	var ckey := str(councillor_id)
	lmap[ckey] = clampi(int(lmap.get(ckey, 0)) + sway, -60, 60)
	var vused: Dictionary = frep["verbs_used"]
	vused["petition_council"] = int(vused.get("petition_council", 0)) + 1
	return {
		"ok": true,
		"motion_id": motion_id,
		"councillor_id": councillor_id,
		"councillor_name": String(target_c["name"]),
		"method": method,
		"sway_delta": sway,
		"total_sway": int(lmap[ckey]),
	}


## Why the slot has no ballot on `motion_id` now, as cast_player_vote answers it; {} when it has.
func vote_refusal(player_slot: int, faction_id: String, motion_id: String) -> Dictionary:
	if not has_slot(player_slot):
		return {"ok": false, "error": "unregistered or invalid player_slot"}
	if not factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	var req_rank := int((RANK_VERBS["cast_council_vote"] as Dictionary)["min_rank"])
	var req_stand := int((RANK_VERBS["cast_council_vote"] as Dictionary)["min_standing"])
	var chosen := holds_chair(player_slot, faction_id)           # a town's chair is a seat, whatever his rank
	if not chosen and int(frep["rank_index"]) < req_rank:
		return {"ok": false, "error": "unauthorized_voter_rank_too_low", "required_rank": req_rank, "current_rank": int(frep["rank_index"])}
	if not chosen and int(frep["standing"]) < req_stand:
		return {"ok": false, "error": "unauthorized_voter_standing_too_low", "required_standing": req_stand, "current_standing": int(frep["standing"])}

	var motions: Dictionary = (factions[faction_id] as Dictionary)["motions"]
	if not motions.has(motion_id):
		return {"ok": false, "error": "unknown motion_id: %s" % motion_id}
	var mot: Dictionary = motions[motion_id]
	if String(mot["status"]) != "open":
		return {"ok": false, "error": "motion_closed"}

	if (mot["player_votes"] as Dictionary).has(str(player_slot)):
		return {"ok": false, "error": "duplicate_vote"}
	return {}


func cast_player_vote(player_slot: int, faction_id: String, motion_id: String, vote: String) -> Dictionary:
	if not (vote in ["aye", "nay", "abstain"]):
		return {"ok": false, "error": "invalid vote choice: %s" % vote}
	var no := vote_refusal(player_slot, faction_id, motion_id)
	if not no.is_empty():
		return no
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	var pvotes: Dictionary = ((factions[faction_id]["motions"] as Dictionary)[motion_id] as Dictionary)["player_votes"]
	var skey := str(player_slot)
	var weight := 2 if (int(frep["standing"]) >= 850 and int(frep["fame"]) >= 250) else 1
	pvotes[skey] = {
		"player_slot": player_slot,
		"vote": vote,
		"weight": weight,
	}
	var vused: Dictionary = frep["verbs_used"]
	vused["cast_council_vote"] = int(vused.get("cast_council_vote", 0)) + 1
	return {
		"ok": true,
		"motion_id": motion_id,
		"player_slot": player_slot,
		"vote": vote,
		"weight": weight,
	}


## How each councillor would vote on an open motion now, by the one rule resolve_council_vote counts with: {ballots,
## standing_sway, baseline_ayes, baseline_nays}. `less` (councillor id as a string -> sway) is taken off first: the same
## vote without somebody's word.
func council_ballots(faction_id: String, motion_id: String, less: Dictionary = {}) -> Dictionary:
	var fac: Dictionary = factions[faction_id]
	var mot: Dictionary = (fac["motions"] as Dictionary)[motion_id]
	var mdef: Dictionary = MOTION_CATALOG[String(mot["motion_kind"])]
	var base_score := float(mdef["base_score"])
	var weights: Dictionary = mdef["trait_weights"]
	var sponsor_slot := int(mot["sponsor_slot"])
	var sponsor_standing := 0
	if has_slot(sponsor_slot):
		sponsor_standing = int(((_slots[sponsor_slot]["factions"] as Dictionary)[faction_id] as Dictionary)["standing"])
	var standing_sway := clampf(float(sponsor_standing) / 80.0, -10.0, 12.0)
	var lmap: Dictionary = mot["lobby_sway"]
	var mhash := RealmRng.hash_string(motion_id)
	var out := {"ballots": [], "standing_sway": standing_sway, "baseline_ayes": 0, "baseline_nays": 0}
	for c_v: Variant in fac["councillors"]:
		var cd: Dictionary = c_v
		var cid := int(cd["id"])
		var tr: Dictionary = cd["traits"]
		var trait_term := 0.0
		for tk: Variant in weights.keys():
			trait_term += float(weights[tk]) * float(tr.get(String(tk), 0))
		var noise := RealmRng.draw_bell(world_seed, cid, RealmRng.STREAM_POL_SUCCESSION, mhash, 1.5, 0)
		var baseline_score := base_score + trait_term + noise + _mandate(cd, String(mot["motion_kind"]))
		if String(cd.get("pledge", "")) == String(mot["motion_kind"]):
			baseline_score = maxf(baseline_score, PLEDGE_SCORE)      # chosen on it: for it, unless he is talked out of it
		if baseline_score >= VOTE_AT:
			out["baseline_ayes"] = int(out["baseline_ayes"]) + 1
		elif baseline_score <= -VOTE_AT:
			out["baseline_nays"] = int(out["baseline_nays"]) + 1

		var lobby := float(int(lmap.get(str(cid), 0)) - int(less.get(str(cid), 0)))
		var final_score := baseline_score + standing_sway + lobby
		var ballot := "abstain"
		if final_score >= VOTE_AT:
			ballot = "aye"
		elif final_score <= -VOTE_AT:
			ballot = "nay"

		(out["ballots"] as Array).append({
			"voter_kind": "npc",
			"id": cid,
			"name": String(cd["name"]),
			"role": String(cd["role"]),
			"vote": ballot,
			"weight": 1,
			"score": snappedf(final_score, 0.01),
			"baseline_score": snappedf(baseline_score, 0.01),
			"standing_sway": snappedf(standing_sway, 0.01),
			"lobby_sway": int(lobby),
		})
	return out


## Moves one councillor's mind on an open motion by `sway`, inside the bounds a lobby keeps. Returns what was moved.
func sway_councillor(faction_id: String, motion_id: String, councillor_id: int, sway: int) -> int:
	var lmap: Dictionary = (((factions[faction_id] as Dictionary)["motions"] as Dictionary)[motion_id] as Dictionary)["lobby_sway"]
	var was := int(lmap.get(str(councillor_id), 0))
	lmap[str(councillor_id)] = clampi(was + sway, -SWAY_MAX, SWAY_MAX)
	return int(lmap[str(councillor_id)]) - was


func resolve_council_vote(faction_id: String, motion_id: String, tick: int = 0) -> Dictionary:
	if not factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	var fac: Dictionary = factions[faction_id]
	if not is_faction_category_enabled(String(fac.get("kind", "realm"))):
		return {"ok": false, "error": "faction_category_off"}
	var motions: Dictionary = fac["motions"]
	if not motions.has(motion_id):
		return {"ok": false, "error": "unknown motion_id: %s" % motion_id}
	var mot: Dictionary = motions[motion_id]
	if String(mot["status"]) != "open":
		return {"ok": false, "error": "motion_already_resolved"}

	var mdef: Dictionary = MOTION_CATALOG[String(mot["motion_kind"])]
	var sponsor_slot := int(mot["sponsor_slot"])
	var npc := council_ballots(faction_id, motion_id)
	var standing_sway := float(npc["standing_sway"])
	var ballots: Array[Dictionary] = []
	ballots.assign(npc["ballots"] as Array)
	var npc_ayes_baseline := int(npc["baseline_ayes"])
	var npc_nays_baseline := int(npc["baseline_nays"])
	var ayes := 0
	var nays := 0
	var abstains := 0
	for bl: Dictionary in ballots:
		match String(bl["vote"]):
			"aye": ayes += 1
			"nay": nays += 1
			_: abstains += 1

	var pvotes: Dictionary = mot["player_votes"]
	var pkeys: Array = pvotes.keys()
	pkeys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a).to_int() < String(b).to_int())
	var notify_slots: Array[int] = []
	if is_valid_slot(sponsor_slot):
		notify_slots.append(sponsor_slot)
	for pk: Variant in pkeys:
		var pv: Dictionary = pvotes[pk]
		var ps := int(pv["player_slot"])
		if is_valid_slot(ps) and not notify_slots.has(ps):
			notify_slots.append(ps)
		var vchoice := String(pv["vote"])
		var wt := int(pv["weight"])
		if vchoice == "aye":
			ayes += wt
		elif vchoice == "nay":
			nays += wt
		else:
			abstains += wt
		ballots.append({
			"voter_kind": "player",
			"id": ps,
			"name": "Player Slot %d (Councillor)" % ps,
			"role": "councillor",
			"vote": vchoice,
			"weight": wt,
			"score": 100.0 if vchoice == "aye" else (-100.0 if vchoice == "nay" else 0.0),
			"baseline_score": 0.0,
			"lobby_sway": 0,
		})

	var baseline_passed := npc_ayes_baseline > npc_nays_baseline
	var passed := ayes > nays
	var swung_by_player := (passed != baseline_passed)
	var result := {
		"motion_id": motion_id,
		"faction_id": faction_id,
		"motion_kind": String(mot["motion_kind"]),
		"title": String(mot["title"]),
		"passed": passed,
		"ayes": ayes,
		"nays": nays,
		"abstains": abstains,
		"baseline_npc_ayes": npc_ayes_baseline,
		"baseline_npc_nays": npc_nays_baseline,
		"baseline_passed": baseline_passed,
		"standing_sway": snappedf(standing_sway, 0.01),
		"swung_by_player": swung_by_player,
		"policy_enacted": String(mot["motion_kind"]) if passed else "",
		"policy_summary": String(mdef["policy_summary"]) if passed else "Motion defeated in council.",
		"ballots": ballots,
	}
	mot["status"] = "passed" if passed else "failed"
	mot["result"] = result
	if passed:
		(fac["enacted_policies"] as Array).append({
			"motion_id": motion_id,
			"motion_kind": String(mot["motion_kind"]),
			"title": String(mot["title"]),
			"sponsor_slot": sponsor_slot,
			"summary": String(mdef["policy_summary"]),
			"ayes": ayes,
			"nays": nays,
		})

	if notice_feed != null:
		notify_slots.sort()
		var setl_id := _faction_settlement_id(faction_id)
		var ev_kind := "event.PolicyEnacted" if passed else "event.Judgement"
		var outcome_word := "ENACTED" if passed else "DEFEATED"
		for ns: int in notify_slots:
			if notice_feed.has_slot(ns):
				notice_feed.push_event(ns, ev_kind, {
					"settlement_id": setl_id,
					"player_caused": (ns == sponsor_slot),
					"importance": 0.85,
					"tick": tick,
					"text": "Council vote (%s): '%s' %s (%d-%d)." % [String(fac["name"]), String(mot["title"]), outcome_word, ayes, nays],
				})

	return {"ok": true, "result": result.duplicate(true)}


## A town's chair on its realm's council goes to whom the town chose (TownElection): `who` {id, name, role, traits}, or a
## player ({slot, name}; the rank is the player's own ladder, the chair then has no councillor's voice but theirs). The council
## keeps its size: the last of the realm's own gives up the chair.
func set_town_chair(settlement_id: int, who: Dictionary) -> Dictionary:
	if not settlements.has(settlement_id) or not (_is_valid_int(who.get("id")) or is_valid_slot(who.get("slot"))):
		return {"ok": false, "error": "unknown settlement or nobody named"}
	settlements[settlement_id]["chair"] = who.duplicate(true)
	return {"ok": true, "faction_id": _seat_chair(settlement_id)}


func town_chair(settlement_id: int) -> Dictionary:
	return ((settlements.get(settlement_id, {}) as Dictionary).get("chair", {}) as Dictionary).duplicate(true)


## True when a town of this realm has chosen the slot for its chair.
func holds_chair(player_slot: int, faction_id: String) -> bool:
	for st: Dictionary in settlements.values():
		var chair: Dictionary = st.get("chair", {})
		if chair.has("slot") and int(chair["slot"]) == player_slot and String(st.get("controlling_faction", "")) == faction_id:
			return true
	return false


## True when the slot has a ballot on the council of `faction_id` (cast_player_vote's own terms): a Councillor's, or a town's chair.
func has_ballot(player_slot: int, faction_id: String) -> bool:
	var rep := get_faction_rep(player_slot, faction_id)
	var seat: Dictionary = RANK_VERBS["cast_council_vote"]
	return not rep.is_empty() and (holds_chair(player_slot, faction_id)
		or (int(rep["rank_index"]) >= int(seat["min_rank"]) and int(rep["standing"]) >= int(seat["min_standing"])))


## Puts the holder of the town's chair on the council of the realm that rules it. Returns that realm ("" when none).
func _seat_chair(settlement_id: int) -> String:
	var st: Dictionary = settlements[settlement_id]
	var fid := String(st.get("controlling_faction", ""))
	if not factions.has(fid):
		return ""
	var who: Dictionary = st["chair"]
	var seats: Array = (factions[fid] as Dictionary)["councillors"]
	var at := -1
	for i in seats.size():
		if int((seats[i] as Dictionary).get("town", 0)) == settlement_id:
			at = i
	if at < 0 and seats.size() >= COUNCIL_SEATS:
		for i in seats.size():
			if int((seats[i] as Dictionary).get("town", 0)) == 0:
				at = i                         # the last that is not another town's
	if at >= 0:
		seats.remove_at(at)
	if who.has("id"):
		seats.append({"id": int(who["id"]), "name": String(who.get("name", "")), "role": String(who.get("role", "councillor")),
			"traits": (who.get("traits", {}) as Dictionary).duplicate(), "town": settlement_id, "pledge": String(who.get("pledge", ""))})
	return fid


## A person who holds a station in the realm by birth (the ruler, an heir, a noble or official the player steps into)
## is known at its hall: the slot's standing, trust and deeds there are raised to what `rank_index` asks, and the
## rank is theirs. Never lowers a rank or a number already above it. {ok, rank_index, rank_id}.
func seat_by_station(player_slot: int, faction_id: String, rank_index: int) -> Dictionary:
	if not has_slot(player_slot) or not factions.has(faction_id):
		return {"ok": false, "error": "unknown slot or faction"}
	var ri := clampi(rank_index, 0, RANK_LADDER.size() - 1)
	var def: Dictionary = RANK_LADDER[ri]
	var frep: Dictionary = (_slots[player_slot]["factions"] as Dictionary)[faction_id]
	frep["standing"] = maxi(int(frep["standing"]), int(def["min_standing"]))
	frep["trust"] = maxi(int(frep["trust"]), int(def["min_trust"]))
	frep["positive_deeds"] = maxi(int(frep["positive_deeds"]), int(def["min_deeds"]))
	if int(frep["rank_index"]) < ri:
		frep["rank_index"] = ri
		frep["rank_id"] = String(def["id"])
	return {"ok": true, "rank_index": int(frep["rank_index"]), "rank_id": String(frep["rank_id"])}


func get_faction_rep(player_slot: int, faction_id: String) -> Dictionary:
	if not has_slot(player_slot) or not factions.has(faction_id):
		return {}
	return ((_slots[player_slot]["factions"] as Dictionary)[faction_id] as Dictionary).duplicate(true)


func get_settlement_rep(player_slot: int, settlement_id: int) -> Dictionary:
	if not has_slot(player_slot) or not (_slots[player_slot]["settlements"] as Dictionary).has(settlement_id):
		return {}
	return ((_slots[player_slot]["settlements"] as Dictionary)[settlement_id] as Dictionary).duplicate(true)


## B2 (cloud X factions): an enacted policy whose effect has run its course lapses, so the council may be asked for
## it again. Removes the motion_kind's entry from the faction's enacted policies. {ok, lapsed: Dictionary}.
func lapse_policy(faction_id: String, motion_kind: String) -> Dictionary:
	if not factions.has(faction_id):
		return {"ok": false, "error": "unknown faction_id: %s" % faction_id}
	var eps: Array = (factions[faction_id] as Dictionary)["enacted_policies"]
	for i in eps.size():
		var ep: Dictionary = eps[i]
		if String(ep.get("motion_kind", "")) == motion_kind:
			eps.remove_at(i)
			return {"ok": true, "lapsed": ep.duplicate(true)}
	return {"ok": false, "error": "policy_not_enacted", "motion_kind": motion_kind}


func get_enacted_policies(faction_id: String) -> Array:
	if not factions.has(faction_id):
		return []
	return ((factions[faction_id] as Dictionary)["enacted_policies"] as Array).duplicate(true)


func get_motion(faction_id: String, motion_id: String) -> Dictionary:
	if not factions.has(faction_id):
		return {}
	var ms: Dictionary = (factions[faction_id] as Dictionary)["motions"]
	if not ms.has(motion_id):
		return {}
	return (ms[motion_id] as Dictionary).duplicate(true)


# ---- Deterministic Hashing via Canonical RealmRng ----

func slot_hash(player_slot: int) -> String:
	if not has_slot(player_slot):
		return ""
	return RealmRng.hash_variant(to_slot_save_dict(player_slot))


func state_hash() -> String:
	return RealmRng.hash_variant(to_save_dict())


# ---- Lossless $i64 Serialization (SaveGame PROG Chunk; plain 64-bit ints, ZERO *_hex keys) ----

## Section 255 shared world state: factions, seated councillors, council motions/votes, enacted policies, settlements.
func to_shared_save_dict() -> Dictionary:
	var facs_out: Dictionary = {}
	var fkeys: Array = factions.keys()
	fkeys.sort()
	for fk: Variant in fkeys:
		facs_out[String(fk)] = (factions[fk] as Dictionary).duplicate(true)

	var setls_out: Dictionary = {}
	var skeys: Array = settlements.keys()
	skeys.sort()
	for sk: Variant in skeys:
		setls_out[str(sk)] = (settlements[sk] as Dictionary).duplicate(true)

	var out_shared := {
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"next_motion_seq": _next_motion_seq,
		"factions": facs_out,
		"settlements": setls_out,
	}
	if knob_factions_guilds != "normal" or knob_factions_cults != "few" \
		or knob_factions_bandits != "normal" or knob_factions_orders != "few" \
		or knob_factions_monster_tribes != "normal":
		out_shared["faction_knobs"] = {
			"guilds": knob_factions_guilds,
			"cults": knob_factions_cults,
			"bandits": knob_factions_bandits,
			"orders": knob_factions_orders,
			"monster_tribes": knob_factions_monster_tribes,
		}
	return out_shared


func from_shared_save_dict(d: Variant, clear_slots: bool = true) -> Dictionary:
	if not (d is Dictionary):
		return {"ok": false, "error": "faction_ledger shared snapshot must be a Dictionary"}
	var snap: Dictionary = d
	if not _is_valid_int(snap.get("schema_version")) or int(snap["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported faction_ledger schema_version"}
	if not _is_valid_int(snap.get("world_seed")):
		return {"ok": false, "error": "invalid world_seed in faction_ledger"}
	if not _is_valid_int(snap.get("next_motion_seq")) or int(snap["next_motion_seq"]) < 1:
		return {"ok": false, "error": "invalid next_motion_seq"}
	if not (snap.get("factions") is Dictionary):
		return {"ok": false, "error": "missing factions in faction_ledger"}

	var parsed_factions: Dictionary = {}
	var raw_f: Dictionary = snap["factions"]
	for fk: Variant in raw_f.keys():
		if not (fk is String):
			return {"ok": false, "error": "faction key must be String"}
		var fid := String(fk)
		var fv: Variant = raw_f[fk]
		if fid.is_empty() or not (fv is Dictionary):
			return {"ok": false, "error": "malformed faction entry"}
		var fd: Dictionary = (fv as Dictionary).duplicate(true)
		if not (fd.get("rivals") is Array) or not (fd.get("allies") is Array) or not (fd.get("councillors") is Array) or not (fd.get("motions") is Dictionary) or not (fd.get("enacted_policies") is Array):
			return {"ok": false, "error": "incomplete faction fields for %s" % fid}
		if fd.has("lawful") and not (fd["lawful"] is bool):
			return {"ok": false, "error": "invalid lawful flag for %s" % fid}
		if fd.has("max_infamy_for_rank") and (not _is_valid_int(fd["max_infamy_for_rank"]) or int(fd["max_infamy_for_rank"]) < 0):
			return {"ok": false, "error": "invalid max_infamy_for_rank for %s" % fid}
		if fd.has("ethos"):
			if not (fd["ethos"] is Dictionary):
				return {"ok": false, "error": "invalid ethos in %s" % fid}
			var ce: Dictionary = {}
			for ek: Variant in (fd["ethos"] as Dictionary).keys():
				var ev: Variant = (fd["ethos"] as Dictionary)[ek]
				if not (ek is String) or not _is_valid_int(ev):
					return {"ok": false, "error": "invalid ethos entry in %s" % fid}
				ce[String(ek)] = int(ev)
			fd["ethos"] = ce
		else:
			fd["ethos"] = {}
		var clean_c: Array = []
		for cv: Variant in fd["councillors"]:
			if not (cv is Dictionary) or not _is_valid_int((cv as Dictionary).get("id")):
				return {"ok": false, "error": "invalid councillor entry"}
			var cc: Dictionary = (cv as Dictionary).duplicate(true)
			cc["id"] = int(cc["id"])
			if cc.has("traits"):
				if not (cc["traits"] is Dictionary):
					return {"ok": false, "error": "invalid councillor traits"}
				var ct: Dictionary = {}
				for tk: Variant in (cc["traits"] as Dictionary).keys():
					var tv: Variant = (cc["traits"] as Dictionary)[tk]
					if not (tk is String) or not _is_valid_int(tv):
						return {"ok": false, "error": "invalid councillor trait value"}
					ct[String(tk)] = int(tv)
				cc["traits"] = ct
			else:
				cc["traits"] = {}
			clean_c.append(cc)
		fd["councillors"] = clean_c
		fd["max_infamy_for_rank"] = int(fd.get("max_infamy_for_rank", 350))
		for ck_id: String in ["chronicle_faction_id", "chronicle_capital_id", "chronicle_leader_id"]:
			if fd.has(ck_id):
				if not _is_valid_int(fd[ck_id]) or int(fd[ck_id]) < 0:
					return {"ok": false, "error": "invalid %s in faction %s" % [ck_id, fid]}
				fd[ck_id] = int(fd[ck_id])
			else:
				fd[ck_id] = 0

		var clean_m: Dictionary = {}
		for mk: Variant in (fd["motions"] as Dictionary).keys():
			if not (mk is String):
				return {"ok": false, "error": "motion key must be String"}
			var mv: Variant = (fd["motions"] as Dictionary)[mk]
			if not (mv is Dictionary):
				return {"ok": false, "error": "malformed motion entry"}
			var mm: Dictionary = (mv as Dictionary).duplicate(true)
			if not (mm.get("motion_kind") is String) or not MOTION_CATALOG.has(String(mm["motion_kind"])):
				return {"ok": false, "error": "unknown motion_kind in snapshot: %s" % str(mm.get("motion_kind", ""))}
			if not (mm.get("status") is String) or not (String(mm["status"]) in ["open", "passed", "failed"]):
				return {"ok": false, "error": "invalid motion status in snapshot"}
			if not is_valid_slot(mm.get("sponsor_slot", 0)):
				return {"ok": false, "error": "invalid sponsor_slot in motion"}
			mm["sponsor_slot"] = int(mm.get("sponsor_slot", 0))
			if not (mm.get("tabled_by", "") is String):
				return {"ok": false, "error": "motion tabled_by must be a String"}
			if not (mm.get("lobby_sway") is Dictionary):
				return {"ok": false, "error": "motion lobby_sway must be Dictionary"}
			var cl: Dictionary = {}
			for lk: Variant in (mm["lobby_sway"] as Dictionary).keys():
				var lv: Variant = (mm["lobby_sway"] as Dictionary)[lk]
				if not (lk is String) or not _is_valid_int(lv) or int(lv) < -60 or int(lv) > 60:
					return {"ok": false, "error": "invalid lobby_sway entry"}
				cl[String(lk)] = int(lv)
			mm["lobby_sway"] = cl
			if not (mm.get("player_votes") is Dictionary):
				return {"ok": false, "error": "motion player_votes must be Dictionary"}
			var cpv: Dictionary = {}
			for pvk: Variant in (mm["player_votes"] as Dictionary).keys():
				var pvv: Variant = (mm["player_votes"] as Dictionary)[pvk]
				if not (pvv is Dictionary):
					return {"ok": false, "error": "malformed player_vote entry"}
				var pvd: Dictionary = (pvv as Dictionary).duplicate(true)
				if not is_valid_slot(pvd.get("player_slot")):
					return {"ok": false, "error": "invalid player_slot in player_votes"}
				if not (pvd.get("vote") is String) or not (String(pvd["vote"]) in ["aye", "nay", "abstain"]):
					return {"ok": false, "error": "invalid vote choice in player_votes"}
				if not _is_valid_int(pvd.get("weight")) or int(pvd["weight"]) <= 0:
					return {"ok": false, "error": "invalid vote weight in player_votes"}
				pvd["player_slot"] = int(pvd["player_slot"])
				pvd["weight"] = int(pvd["weight"])
				cpv[String(pvk)] = pvd
			mm["player_votes"] = cpv
			if mm.has("result"):
				if not (mm["result"] is Dictionary):
					return {"ok": false, "error": "motion result must be Dictionary"}
				if not (mm["result"] as Dictionary).is_empty():
					var res: Dictionary = (mm["result"] as Dictionary).duplicate(true)
					for ik: String in ["ayes", "nays", "abstains", "baseline_npc_ayes", "baseline_npc_nays"]:
						if res.has(ik):
							if not _is_valid_int(res[ik]) or int(res[ik]) < 0:
								return {"ok": false, "error": "invalid tally field %s in motion result" % ik}
							res[ik] = int(res[ik])
					if res.has("standing_sway"):
						if not _is_valid_finite_number(res["standing_sway"]):
							return {"ok": false, "error": "invalid standing_sway in motion result"}
						res["standing_sway"] = float(res["standing_sway"])
					if res.has("ballots"):
						if not (res["ballots"] is Array):
							return {"ok": false, "error": "motion result ballots must be Array"}
						var cb: Array = []
						for bv: Variant in res["ballots"]:
							if not (bv is Dictionary):
								return {"ok": false, "error": "malformed ballot entry in motion result"}
							var bd: Dictionary = (bv as Dictionary).duplicate(true)
							if not _is_valid_int(bd.get("id", 0)) or not _is_valid_int(bd.get("weight", 1)) or not _is_valid_int(bd.get("lobby_sway", 0)):
								return {"ok": false, "error": "invalid integer field in ballot entry"}
							bd["id"] = int(bd.get("id", 0))
							bd["weight"] = int(bd.get("weight", 1))
							bd["lobby_sway"] = int(bd.get("lobby_sway", 0))
							cb.append(bd)
						res["ballots"] = cb
					mm["result"] = res
			clean_m[String(mk)] = mm
		fd["motions"] = clean_m
		var clean_ep: Array = []
		for epv: Variant in fd["enacted_policies"]:
			if not (epv is Dictionary):
				return {"ok": false, "error": "malformed enacted policy"}
			var epd: Dictionary = (epv as Dictionary).duplicate(true)
			if not _is_valid_int(epd.get("sponsor_slot", 0)) or not _is_valid_int(epd.get("ayes", 0)) or not _is_valid_int(epd.get("nays", 0)):
				return {"ok": false, "error": "invalid integer field in enacted policy"}
			epd["sponsor_slot"] = int(epd.get("sponsor_slot", 0))
			epd["ayes"] = int(epd.get("ayes", 0))
			epd["nays"] = int(epd.get("nays", 0))
			clean_ep.append(epd)
		fd["enacted_policies"] = clean_ep
		parsed_factions[fid] = fd

	var parsed_setls: Dictionary = {}
	if snap.has("settlements"):
		if not (snap["settlements"] is Dictionary):
			return {"ok": false, "error": "settlements must be a Dictionary"}
		var raw_st: Dictionary = snap["settlements"]
		for stk: Variant in raw_st.keys():
			var pk := _parse_pos_i64_key(stk)
			if not bool(pk["ok"]):
				return {"ok": false, "error": "invalid settlement key: %s" % str(stk)}
			var sid := int(pk["id"])
			var stv: Variant = raw_st[stk]
			if not (stv is Dictionary):
				return {"ok": false, "error": "malformed settlement entry"}
			var std: Dictionary = (stv as Dictionary).duplicate(true)
			if std.has("id") and (not _is_valid_int(std["id"]) or int(std["id"]) != sid):
				return {"ok": false, "error": "mismatched settlement id %d" % sid}
			std["id"] = sid
			if std.has("chair"):
				var ch: Variant = std["chair"]
				if not (ch is Dictionary) or not (_is_valid_int((ch as Dictionary).get("id")) or is_valid_slot((ch as Dictionary).get("slot"))):
					return {"ok": false, "error": "invalid chair of settlement %d" % sid}
				for ck2: String in ["id", "slot"]:
					if (ch as Dictionary).has(ck2):
						ch[ck2] = int(ch[ck2])
				for tk2: Variant in ((ch as Dictionary).get("traits", {}) as Dictionary).keys():
					ch["traits"][tk2] = int(ch["traits"][tk2])
			parsed_setls[sid] = std
	else:
		parsed_setls = settlements.duplicate(true)

	var next_k_guilds := "normal"
	var next_k_cults := "few"
	var next_k_bandits := "normal"
	var next_k_orders := "few"
	var next_k_monsters := "normal"
	if snap.has("faction_knobs"):
		if not (snap["faction_knobs"] is Dictionary):
			return {"ok": false, "error": "faction_knobs must be a Dictionary"}
		var fk_d: Dictionary = snap["faction_knobs"]
		var fk_defaults := {
			"guilds": "normal",
			"cults": "few",
			"bandits": "normal",
			"orders": "few",
			"monster_tribes": "normal",
		}
		for fkk: String in fk_defaults.keys():
			if fk_d.has(fkk):
				var fv_s := String(fk_d[fkk]).strip_edges().to_lower()
				if not (fk_d[fkk] is String) or not FACTION_DENSITY_VALUES.has(fv_s):
					return {"ok": false, "error": "invalid faction_knobs.%s" % fkk}
				fk_defaults[fkk] = fv_s
		next_k_guilds = String(fk_defaults["guilds"])
		next_k_cults = String(fk_defaults["cults"])
		next_k_bandits = String(fk_defaults["bandits"])
		next_k_orders = String(fk_defaults["orders"])
		next_k_monsters = String(fk_defaults["monster_tribes"])

	world_seed = int(snap["world_seed"])
	_next_motion_seq = int(snap["next_motion_seq"])
	factions = parsed_factions
	settlements = parsed_setls
	knob_factions_guilds = next_k_guilds
	knob_factions_cults = next_k_cults
	knob_factions_bandits = next_k_bandits
	knob_factions_orders = next_k_orders
	knob_factions_monster_tribes = next_k_monsters
	if clear_slots:
		_slots.clear()
	return {"ok": true, "error": ""}


## Per-slot faction & settlement reputation, ranks, deed log, and verb log (PROG section 0..254).
func to_slot_save_dict(player_slot: int) -> Dictionary:
	if not has_slot(player_slot):
		return {}
	var sd: Dictionary = (_slots[player_slot] as Dictionary).duplicate(true)
	var setl_str: Dictionary = {}
	var raw_setls: Dictionary = sd["settlements"]
	var skeys: Array = raw_setls.keys()
	skeys.sort()
	for st_id: Variant in skeys:
		setl_str[str(st_id)] = raw_setls[st_id]
	sd["settlements"] = setl_str
	sd["schema_version"] = SCHEMA_VERSION
	sd["player_slot"] = player_slot
	return sd


func from_slot_save_dict(player_slot: int, d: Variant) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	if not (d is Dictionary):
		return {"ok": false, "error": "faction_ledger slot snapshot must be a Dictionary"}
	var sd: Dictionary = d
	if sd.has("schema_version") and (not _is_valid_int(sd["schema_version"]) or int(sd["schema_version"]) != SCHEMA_VERSION):
		return {"ok": false, "error": "unsupported faction_ledger slot schema_version"}
	if sd.has("player_slot") and (not _is_valid_int(sd["player_slot"]) or int(sd["player_slot"]) != player_slot):
		return {"ok": false, "error": "mismatched player_slot in faction_ledger"}
	if not (sd.get("factions") is Dictionary) or not (sd.get("settlements") is Dictionary):
		return {"ok": false, "error": "slot missing factions/settlements"}

	var raw_sf: Dictionary = sd["factions"]
	for efk: Variant in raw_sf.keys():
		if not (efk is String) or not factions.has(String(efk)):
			return {"ok": false, "error": "unknown faction %s in slot %d" % [str(efk), player_slot]}
	var clean_sf: Dictionary = {}
	for fid: String in factions.keys():
		if not (raw_sf.get(fid) is Dictionary):
			return {"ok": false, "error": "slot %d missing faction %s" % [player_slot, fid]}
		var fr: Dictionary = raw_sf[fid]
		if not _is_valid_int(fr.get("rank_index")) or int(fr["rank_index"]) < 0 or int(fr["rank_index"]) >= RANK_LADDER.size():
			return {"ok": false, "error": "invalid rank_index in faction %s" % fid}
		var ridx := int(fr["rank_index"])
		if not (fr.get("rank_id") is String) or String(fr["rank_id"]) != String((RANK_LADDER[ridx] as Dictionary)["id"]):
			return {"ok": false, "error": "mismatched rank_id in faction %s" % fid}
		if not _is_valid_int(fr.get("fame", 0)) or not _is_valid_int(fr.get("infamy", 0)) \
			or not _is_valid_int(fr.get("trust", 0)) or not _is_valid_int(fr.get("standing", 0)) \
			or not _is_valid_int(fr.get("positive_deeds", 0)) or not _is_valid_int(fr.get("negative_deeds", 0)):
			return {"ok": false, "error": "invalid numeric reputation field in faction %s" % fid}
		var f_fame := int(fr.get("fame", 0))
		var f_infamy := int(fr.get("infamy", 0))
		var f_trust := int(fr.get("trust", 0))
		var f_standing := int(fr.get("standing", 0))
		var f_pos := int(fr.get("positive_deeds", 0))
		var f_neg := int(fr.get("negative_deeds", 0))
		if f_fame < 0 or f_fame > 1000 or f_infamy < 0 or f_infamy > 1000 \
			or f_trust < -1000 or f_trust > 1000 or f_standing < -1000 or f_standing > 1000 \
			or f_pos < 0 or f_neg < 0:
			return {"ok": false, "error": "out-of-range reputation value in faction %s" % fid}
		var clean_vu: Dictionary = {}
		if fr.has("verbs_used"):
			if not (fr["verbs_used"] is Dictionary):
				return {"ok": false, "error": "verbs_used must be Dictionary"}
			for vk: Variant in (fr["verbs_used"] as Dictionary).keys():
				var vv: Variant = (fr["verbs_used"] as Dictionary)[vk]
				if not (vk is String) or not _is_valid_int(vv) or int(vv) < 0:
					return {"ok": false, "error": "invalid verbs_used entry"}
				clean_vu[String(vk)] = int(vv)
		clean_sf[fid] = {
			"faction_id": fid,
			"fame": f_fame,
			"infamy": f_infamy,
			"trust": f_trust,
			"standing": f_standing,
			"rank_index": ridx,
			"rank_id": String((RANK_LADDER[ridx] as Dictionary)["id"]),
			"positive_deeds": f_pos,
			"negative_deeds": f_neg,
			"verbs_used": clean_vu,
		}

	var clean_st: Dictionary = {}
	for stk: Variant in (sd["settlements"] as Dictionary).keys():
		var stpk := _parse_pos_i64_key(stk)
		if not bool(stpk["ok"]):
			return {"ok": false, "error": "invalid settlement key: %s" % str(stk)}
		var st_id := int(stpk["id"])
		if not settlements.has(st_id):
			return {"ok": false, "error": "unknown settlement_id %d in snapshot" % st_id}
		var srv: Variant = (sd["settlements"] as Dictionary)[stk]
		if not (srv is Dictionary):
			return {"ok": false, "error": "malformed settlement entry for %d" % st_id}
		var sr: Dictionary = srv
		if not _is_valid_int(sr.get("fame", 0)) or not _is_valid_int(sr.get("infamy", 0)) \
			or not _is_valid_int(sr.get("trust", 0)) or not _is_valid_int(sr.get("standing", 0)):
			return {"ok": false, "error": "invalid settlement reputation numbers for %d" % st_id}
		var s_fame := int(sr.get("fame", 0))
		var s_infamy := int(sr.get("infamy", 0))
		var s_trust := int(sr.get("trust", 0))
		var s_standing := int(sr.get("standing", 0))
		if s_fame < 0 or s_fame > 1000 or s_infamy < 0 or s_infamy > 1000 \
			or s_trust < -1000 or s_trust > 1000 or s_standing < -1000 or s_standing > 1000:
			return {"ok": false, "error": "out-of-range settlement reputation for %d" % st_id}
		clean_st[st_id] = {
			"settlement_id": st_id,
			"fame": s_fame,
			"infamy": s_infamy,
			"trust": s_trust,
			"standing": s_standing,
		}

	var clean_dl: Array = []
	if sd.has("deed_log"):
		if not (sd["deed_log"] is Array):
			return {"ok": false, "error": "deed_log must be Array"}
		for dlv: Variant in sd["deed_log"]:
			if not (dlv is Dictionary):
				return {"ok": false, "error": "malformed deed_log entry"}
			var dld: Dictionary = (dlv as Dictionary).duplicate(true)
			for ik: String in ["settlement_id", "standing_delta", "trust_delta", "fame_delta", "infamy_delta"]:
				if dld.has(ik):
					if not _is_valid_int(dld[ik]):
						return {"ok": false, "error": "invalid int field %s in deed_log" % ik}
					dld[ik] = int(dld[ik])
			clean_dl.append(dld)

	var clean_vl: Array = []
	if sd.has("verb_log"):
		if not (sd["verb_log"] is Array):
			return {"ok": false, "error": "verb_log must be Array"}
		for vlv: Variant in sd["verb_log"]:
			if not (vlv is Dictionary):
				return {"ok": false, "error": "malformed verb_log entry"}
			clean_vl.append((vlv as Dictionary).duplicate(true))

	_slots[player_slot] = {
		"player_slot": player_slot,
		"factions": clean_sf,
		"settlements": clean_st,
		"deed_log": clean_dl,
		"verb_log": clean_vl,
	}
	return {"ok": true, "error": ""}


func to_save_dict() -> Dictionary:
	var slots_out: Dictionary = {}
	for sid: int in active_slots():
		slots_out[str(sid)] = to_slot_save_dict(sid)
	return {
		"schema_version": SCHEMA_VERSION,
		"shared": to_shared_save_dict(),
		"slots": slots_out,
	}


func from_save_dict(snap: Variant) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "faction snapshot must be a Dictionary"}
	var d: Dictionary = snap
	if not _is_valid_int(d.get("schema_version")) or int(d["schema_version"]) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported faction_ledger schema_version"}
	if not (d.get("shared") is Dictionary) or not (d.get("slots") is Dictionary):
		return {"ok": false, "error": "missing shared/slots in faction_ledger"}

	var staged := FactionLedger.new(world_seed)
	var sres := staged.from_shared_save_dict(d["shared"], true)
	if not bool(sres["ok"]):
		return sres

	var raw_s: Dictionary = d["slots"]
	var seen_slots: Dictionary = {}
	for sk: Variant in raw_s.keys():
		var pk := _parse_slot_key(sk)
		if not bool(pk["ok"]):
			return {"ok": false, "error": String(pk["error"])}
		var slot_id := int(pk["slot"])
		if seen_slots.has(slot_id):
			return {"ok": false, "error": "duplicate slot_id %d in faction_ledger" % slot_id}
		seen_slots[slot_id] = true
		var lr := staged.from_slot_save_dict(slot_id, raw_s[sk])
		if not bool(lr["ok"]):
			return lr

	world_seed = staged.world_seed
	_next_motion_seq = staged._next_motion_seq
	factions = staged.factions
	settlements = staged.settlements
	_slots = staged._slots
	knob_factions_guilds = staged.knob_factions_guilds
	knob_factions_cults = staged.knob_factions_cults
	knob_factions_bandits = staged.knob_factions_bandits
	knob_factions_orders = staged.knob_factions_orders
	knob_factions_monster_tribes = staged.knob_factions_monster_tribes
	return {"ok": true, "error": ""}
