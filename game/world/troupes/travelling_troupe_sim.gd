class_name TravellingTroupeSim
extends RefCounted
## Pure Fixed-Point Integer Simulator for Travelling Minstrel Troupes, Miracle-Play Wagons,
## Puppet Theatres, Patronage Rivalries & Living Chronicle Ballad Spread natively inside
## `game/world/troupes/` for REALM: Living World (`RealmGDX`).
##
## Core Pillars (100% fixed-point `cp` & `bp` integer arithmetic — ZERO float drift!):
##   1. Troupe Chartering, 4 Performer Archetypes & Live Chronicle Songwriting:
##      - Charters named travelling companies (`The Gilded Moth Players`, `Ashwick Mystery Guild`,
##        `Copper-Bell Minstrels`, etc.) across 4 archetypes (`bard_lutenist`, `tragedian_actor`,
##        `puppeteer`, `acrobat_juggler`) anchored to real C++ `Chronicle` touring circuits.
##      - Composes 4 authentic script/ballad genres (`chanson_heroic`, `miracle_morality`,
##        `court_satire`, `folk_ballad`) directly from live Chronicle wars, heroes, towns & scandals.
##   2. Touring Box Office, Festival Synergy & Weather Rain-Out Physics:
##      - Live `FestivalTourneySim` synergy multiplies ticket box-office by exact `2.5x` (`25000 bp`)
##        and surges town crowd morale with exact `0 cp` coin conservation!
##      - Live `WeatherClimateSim` thunderstorms/blizzards/heavy rain cancel open-air performances
##        (`rained_out_cancelled` with atomic ticket refund & morale hit) unless relocated indoors
##        to a covered inn or `noble_masque_hall`!
##   3. Patronage Rivalries, Political Satire Spread & Magistrate Censor Crackdowns:
##      - Noble & Royal Patrons pay weekly retainers (`0 cp` drift!), lend live `HeraldryGenerator`
##        patron livery banners, and shield troupes from minor watch fines.
##      - Staging `court_satire` lampooning a Chronicle lord slashes their court standing (`-1800 bp`)
##        across toured towns (bridging live into `IntrigueNetworkSim` & `LibraryPressSim`!) AND
##        triggers Magistrate Censor Raid / Stage Ban (`troupe_censored_fined` + `NoticeFeed` edict!)
##        when staged unlicensed inside the lampooned lord's own realm, while rival realms applaud!
##   4. Promoted `$i64` Masterwork Instruments & Illuminated Prompt-Books (`ItemLedger`):
##      - Mints promoted `$i64` Masterwork Pearwood Lutes, Hurdy-Gurdies & Illuminated Prompt-Books
##        granting verified integer acoustic & acclaim bonuses.
##   5. 5 Slot-Scoped `CommandOps`, Strict 2P Co-op Isolation & Lossless Format-3 `.rlmsav`:
##      - ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-travelling-troupe-sim/1"
const SCHEMA_VERSION := 1
const BPS_SCALE := 10000
const MAX_SLOT := 254

## High-bit positive 64-bit ID tags (> 2^53 - 1) exercising lossless `$i64` JSON encoding!
const TROUPE_ID_TAG := 0x21 << 56
const SCRIPT_ID_TAG := 0x22 << 56
const PERF_ID_TAG   := 0x23 << 56
const BAN_ID_TAG    := 0x24 << 56
const SPREAD_ID_TAG := 0x25 << 56
const PATRON_ID_TAG := 0x26 << 56

const CHARTER_FEE_CP := 120
const DEFAULT_TICKET_BASE_CP := 96
const FESTIVAL_BOX_OFFICE_MULT_BP := 25000     # Exact 2.5x Festival synergy multiplier!
const RAINOUT_REFUND_CP := 35
const RAINOUT_MORALE_PENALTY_BP := 1200
const SATIRE_PRESTIGE_SLASH_BP := 1800         # -1800 bp prestige slash per satirized town!
const CENSOR_FINE_CP := 140
const BAN_APPEAL_BOND_CP := 180
const MASTERWORK_LUTE_FEE_CP := 220
const MASTERWORK_HURDY_FEE_CP := 200
const MASTERWORK_BOOK_FEE_CP := 160
const DEFAULT_PATRON_RETAINER_CP := 110
const ROYAL_PATRON_RETAINER_CP := 180

const TROUPE_COMMANDS := [
	[&"troupe_charter_company",   CommandOps.Route.SIM, ["troupe_name", "home_settlement_id"],                     {"troupe_name": TYPE_STRING, "home_settlement_id": TYPE_INT}],
	[&"troupe_compose_script",    CommandOps.Route.SIM, ["troupe_id", "genre"],                                    {"troupe_id": TYPE_INT, "genre": TYPE_STRING}],
	[&"troupe_stage_performance", CommandOps.Route.SIM, ["troupe_id", "script_id", "settlement_id", "venue_kind"], {"troupe_id": TYPE_INT, "script_id": TYPE_INT, "settlement_id": TYPE_INT, "venue_kind": TYPE_STRING}],
	[&"troupe_tour_next_town",    CommandOps.Route.SIM, ["troupe_id", "settlement_id"],                            {"troupe_id": TYPE_INT, "settlement_id": TYPE_INT}],
	[&"troupe_manage_patronage",  CommandOps.Route.SIM, ["troupe_id", "action", "patron_noble_id"],                {"troupe_id": TYPE_INT, "action": TYPE_STRING, "patron_noble_id": TYPE_INT}],
]

const VALID_ARCHETYPES: Array[String] = [
	"bard_lutenist",
	"tragedian_actor",
	"puppeteer",
	"acrobat_juggler",
]

const ARCHETYPE_SPECS := {
	"bard_lutenist": {
		"label": "Bard Lutenist",
		"box_bonus_bp": 800,
		"acclaim_bonus_bp": 900,
		"satire_bite_bp": 400,
		"specialty_genre": "chanson_heroic",
	},
	"tragedian_actor": {
		"label": "Tragedian Actor",
		"box_bonus_bp": 900,
		"acclaim_bonus_bp": 850,
		"satire_bite_bp": 700,
		"specialty_genre": "miracle_morality",
	},
	"puppeteer": {
		"label": "Master Puppeteer",
		"box_bonus_bp": 750,
		"acclaim_bonus_bp": 650,
		"satire_bite_bp": 1000,
		"specialty_genre": "court_satire",
	},
	"acrobat_juggler": {
		"label": "Acrobat & Juggler",
		"box_bonus_bp": 950,
		"acclaim_bonus_bp": 700,
		"satire_bite_bp": 300,
		"specialty_genre": "folk_ballad",
	},
}

const VALID_GENRES: Array[String] = [
	"chanson_heroic",
	"miracle_morality",
	"court_satire",
	"folk_ballad",
]

const GENRE_SPECS := {
	"chanson_heroic": {
		"label": "Chanson de Geste",
		"base_ticket_cp": 110,
		"morale_gain_bp": 900,
		"royal_fame_bp": 1200,
		"satire_slash_bp": 0,
		"censor_risk": false,
		"diorama_id": "noble_masque_banquet_stage",
	},
	"miracle_morality": {
		"label": "Miracle Morality Play",
		"base_ticket_cp": 120,
		"morale_gain_bp": 1100,
		"royal_fame_bp": 1000,
		"satire_slash_bp": 0,
		"censor_risk": false,
		"diorama_id": "miracle_play_pageant_wagon",
	},
	"court_satire": {
		"label": "Political Satire Lampoon",
		"base_ticket_cp": 104,
		"morale_gain_bp": 850,
		"royal_fame_bp": -300,
		"satire_slash_bp": SATIRE_PRESTIGE_SLASH_BP,
		"censor_risk": true,
		"diorama_id": "puppet_booth_and_busker_square",
	},
	"folk_ballad": {
		"label": "Townfolk Ballad",
		"base_ticket_cp": 92,
		"morale_gain_bp": 750,
		"royal_fame_bp": 450,
		"satire_slash_bp": 0,
		"censor_risk": false,
		"diorama_id": "minstrels_luthier_caravan",
	},
}

const VENUE_SPECS := {
	"open_air_wagon": {
		"label": "Pageant Wagon Square",
		"outdoor": true,
		"venue_cut_bp": 1000,
		"capacity_mult_bp": 10000,
		"diorama_id": "miracle_play_pageant_wagon",
	},
	"puppet_square": {
		"label": "Marionette Busker Square",
		"outdoor": true,
		"venue_cut_bp": 500,
		"capacity_mult_bp": 9000,
		"diorama_id": "puppet_booth_and_busker_square",
	},
	"caravan_camp": {
		"label": "Roadside Minstrel Camp",
		"outdoor": true,
		"venue_cut_bp": 0,
		"capacity_mult_bp": 8000,
		"diorama_id": "minstrels_luthier_caravan",
	},
	"covered_hall": {
		"label": "Covered Inn & Timber Hall",
		"outdoor": false,
		"venue_cut_bp": 1500,
		"capacity_mult_bp": 10500,
		"diorama_id": "noble_masque_banquet_stage",
	},
	"noble_masque_hall": {
		"label": "Noble Masque Banquet Stage",
		"outdoor": false,
		"venue_cut_bp": 1800,
		"capacity_mult_bp": 12000,
		"diorama_id": "noble_masque_banquet_stage",
	},
}

const VALID_PATRON_ACTIONS: Array[String] = [
	"petition_patron",
	"collect_retainer",
	"award_masterwork",
	"lift_ban_appeal",
]

const MASTERWORK_SPECS := {
	"pearwood_lute": {
		"label": "Masterwork Pearwood Lute",
		"fee_cp": MASTERWORK_LUTE_FEE_CP,
		"box_bonus_bp": 3500,
		"acclaim_bonus_bp": 1500,
		"satire_bonus_bp": 400,
		"loot_id": "troupe_masterwork_pearwood_lute",
		"weight_kg": 1.65,
	},
	"hurdy_gurdy": {
		"label": "Masterwork Carved Hurdy-Gurdy",
		"fee_cp": MASTERWORK_HURDY_FEE_CP,
		"box_bonus_bp": 3000,
		"acclaim_bonus_bp": 1200,
		"satire_bonus_bp": 600,
		"loot_id": "troupe_masterwork_hurdy_gurdy",
		"weight_kg": 2.40,
	},
	"illuminated_prompt_book": {
		"label": "Illuminated Prompt-Book Folio",
		"fee_cp": MASTERWORK_BOOK_FEE_CP,
		"box_bonus_bp": 2000,
		"acclaim_bonus_bp": 1600,
		"satire_bonus_bp": 900,
		"loot_id": "troupe_illuminated_prompt_book",
		"weight_kg": 1.15,
	},
}

const PRESET_TROUPE_NAMES: Array[String] = [
	"The Gilded Moth Players",
	"Ashwick Mystery Guild",
	"Copper-Bell Minstrels",
]

const PERFORMER_FIRST_NAMES: Array[String] = [
	"Alden", "Beatrix", "Cuthbert", "Elspeth", "Fulk", "Gisela",
	"Humphrey", "Isolde", "Jocelyn", "Margery", "Osbert", "Sybil",
]

const PERFORMER_BYNAMES: Array[String] = [
	"Goldstring", "Velvet-Tongue", "Bell-Cap", "Star-Mask",
	"Quick-Fingers", "Silver-Lute", "Red-Curtain", "Wry-Quill",
]

const FALLBACK_REALMS := [
	{"id": 201, "name": "Kingdom of Highcrown", "alive": true, "leader_id": 6001, "culture_id": "imperial"},
	{"id": 202, "name": "Margravate of Valenmere", "alive": true, "leader_id": 6002, "culture_id": "hearthfolk"},
	{"id": 203, "name": "Duchy of Ashwick", "alive": true, "leader_id": 6003, "culture_id": "fenfolk"},
]

const FALLBACK_SETTLEMENTS := [
	{"id": 2001, "name": "Highcrown Square", "owner_realm_id": 201, "population": 1600, "culture_id": "imperial"},
	{"id": 2002, "name": "Harrow Ford",      "owner_realm_id": 201, "population": 1150, "culture_id": "hearthfolk"},
	{"id": 2003, "name": "Valenmere Market", "owner_realm_id": 202, "population": 1280, "culture_id": "hearthfolk"},
	{"id": 2004, "name": "Ashwick Cross",    "owner_realm_id": 203, "population": 980,  "culture_id": "fenfolk"},
	{"id": 2005, "name": "Oakhaven Green",   "owner_realm_id": 202, "population": 890,  "culture_id": "hearthfolk"},
]

const FALLBACK_NOBLES := [
	{"id": 6001, "name": "Queen Aurelia of Highcrown", "role": "monarch",  "realm_id": 201, "settlement_id": 2001, "culture_id": "imperial",   "is_royal": true},
	{"id": 6002, "name": "Lord Malcor of Valenmere",   "role": "noble",    "realm_id": 202, "settlement_id": 2003, "culture_id": "hearthfolk", "is_royal": false},
	{"id": 6003, "name": "Countess Ysabel of Ashwick", "role": "noble",    "realm_id": 203, "settlement_id": 2004, "culture_id": "fenfolk",    "is_royal": false},
	{"id": 6004, "name": "Baron Godfrey Redtoll",      "role": "magistrate","realm_id": 202,"settlement_id": 2005, "culture_id": "hearthfolk", "is_royal": false},
]

const FALLBACK_EVENTS := [
	{"id": 9201, "kind": "war",     "place_id": 2003, "summary": "The Siege of Valenmere Bridge broke at dawn beneath gilded banners."},
	{"id": 9202, "kind": "scandal", "place_id": 2003, "summary": "Double salt-tolls levied by the Valenmere Chancery emptied bakeries."},
	{"id": 9203, "kind": "hero",    "place_id": 2001, "summary": "The Lantern Watch of Highcrown drove fen-raiders past the ford."},
]

# ==============================================================================
# Authoritative Pure Fixed-Point Integer State (Losslessly Persisted via `$i64`)
# ==============================================================================

var world_seed: int = 1
var current_tick: int = 1440 * 10
var current_day: int = 10
var current_year: int = 315
var chronicle_bound: bool = false
var chronicle_state_hash: String = ""

## Zero-sum coin conservation pools (pure integer cp — 0 cp drift guaranteed!)
var audience_pool_cp: int = 60000
var crown_treasury_cp: int = 20000
var guild_luthier_pool_cp: int = 10000

## Anchored Chronicle World Tables
var realms: Dictionary = {}             # int realm_id -> Dictionary
var settlements: Dictionary = {}        # int settlement_id -> Dictionary
var nobles: Dictionary = {}             # int noble_id -> Dictionary (includes coffer_cp, court_prestige_bp, patron_arms)
var chronicle_lore: Dictionary = {
	"wars": [],
	"heroes": [],
	"scandals": [],
}
var touring_circuit: Array[int] = []    # sorted Chronicle settlement IDs for touring

## Core Troupe, Repertoire, Performance, Ballad Spread & Censor Ban Registries ($i64 int IDs)
var troupes: Dictionary = {}            # int troupe_id ($i64) -> Dictionary
var scripts: Dictionary = {}            # int script_id ($i64) -> Dictionary
var performances: Array[Dictionary] = []
var rainout_log: Array[Dictionary] = []
var ballad_spreads: Dictionary = {}     # int script_id ($i64) -> Dictionary {town_ids, total_prestige_slashed_bp, town_logs}
var stage_bans: Dictionary = {}         # String "<troupe_id>|<settlement_id>" -> Dictionary (active Magistrate Censor Ban!)
var censor_raid_log: Array[Dictionary] = []
var patronage_ledger: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

## Strictly Isolated Per-Slot Ledgers (int slot_id 0..254 -> Dictionary)
var slots: Dictionary = {}

## Deterministic Monotonic Counters
var next_troupe_seq: int = 1
var next_script_seq: int = 1
var next_perf_seq: int = 1
var next_ban_seq: int = 1
var next_spread_seq: int = 1
var next_patron_seq: int = 1
var _notice_seq: int = 1

## Optional Live Cross-Subsystem Bridges (re-attachable, not serialized directly)
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var festival_sim: FestivalTourneySim = null
var weather_sim: WeatherClimateSim = null
var library_sim: LibraryPressSim = null
var intrigue_sim: IntrigueNetworkSim = null


func _init(p_world_seed: int = 6464646464646464, p_tick: int = 1440 * 10, p_year: int = 315) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_day = maxi(1, current_tick / 1440)
	current_year = maxi(1, p_year)
	ensure_commands_registered()
	_seed_fallback_world()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in TROUPE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array, row[3] as Dictionary):
			all_ok = false
	return all_ok


static func is_valid_slot(v: Variant) -> bool:
	return (v is int) and not (v is bool) and int(v) >= 0 and int(v) <= MAX_SLOT


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


func _alloc_id64(tag: int, slot_id: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, (slot_id + 1) * 197 + seq, RealmRng.STREAM_SYS_ID_SALT, seq, tag >> 56) & 0x0000FFFFFFFFFFFF
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func total_system_coin_cp() -> int:
	var total := audience_pool_cp + crown_treasury_cp + guild_luthier_pool_cp
	for sl_id: int in _sorted_int_keys(slots):
		total += int((slots[sl_id] as Dictionary).get("coin_cp", 0))
	for nid: int in _sorted_int_keys(nobles):
		total += int((nobles[nid] as Dictionary).get("coffer_cp", 0))
	return total


func _seed_fallback_world() -> void:
	realms.clear()
	settlements.clear()
	nobles.clear()
	touring_circuit.clear()
	for r: Dictionary in FALLBACK_REALMS:
		var rid := int(r["id"])
		realms[rid] = r.duplicate(true)
	for s: Dictionary in FALLBACK_SETTLEMENTS:
		var sid := int(s["id"])
		settlements[sid] = {
			"id": sid,
			"name": String(s["name"]),
			"owner_realm_id": int(s["owner_realm_id"]),
			"population": int(s["population"]),
			"culture_id": String(s["culture_id"]),
			"crowd_morale_bp": 5500,
			"performances_hosted": 0,
			"satires_heard": 0,
			"active_bans": 0,
		}
		touring_circuit.append(sid)
	touring_circuit.sort()
	for n: Dictionary in FALLBACK_NOBLES:
		var nid := int(n["id"])
		var cid := String(n["culture_id"])
		var arms := HeraldryGenerator.generate_arms(world_seed, nid, cid, {
			"entity_kind": "dynasty",
			"entity_name": String(n["name"]),
		})
		nobles[nid] = {
			"id": nid,
			"name": String(n["name"]),
			"role": String(n["role"]),
			"realm_id": int(n["realm_id"]),
			"settlement_id": int(n["settlement_id"]),
			"culture_id": cid,
			"is_royal": bool(n["is_royal"]),
			"court_prestige_bp": 7800 if bool(n["is_royal"]) else 7000,
			"coffer_cp": 5000 if bool(n["is_royal"]) else 3200,
			"satire_hits": 0,
			"sponsored_troupe_ids": [],
			"patron_arms": arms,
		}
	chronicle_lore = {
		"wars": [{"summary": String(FALLBACK_EVENTS[0]["summary"]), "place_id": int(FALLBACK_EVENTS[0]["place_id"])}],
		"scandals": [{"summary": String(FALLBACK_EVENTS[1]["summary"]), "place_id": int(FALLBACK_EVENTS[1]["place_id"])}],
		"heroes": [{"summary": String(FALLBACK_EVENTS[2]["summary"]), "place_id": int(FALLBACK_EVENTS[2]["place_id"])}],
	}


# ==============================================================================
# Live Canonical Subsystem Bridges (Read-Only / Public API Integration)
# ==============================================================================

func attach_subsystems(
	p_notice_feed: NoticeFeed = null,
	p_item_ledger: ItemLedger = null,
	p_festival_sim: FestivalTourneySim = null,
	p_weather_sim: WeatherClimateSim = null,
	p_library_sim: LibraryPressSim = null,
	p_intrigue_sim: IntrigueNetworkSim = null
) -> void:
	if p_notice_feed != null:
		notice_feed = p_notice_feed
		for sl: int in active_slots():
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)
	if p_item_ledger != null:
		item_ledger = p_item_ledger
	if p_festival_sim != null:
		festival_sim = p_festival_sim
	if p_weather_sim != null:
		weather_sim = p_weather_sim
	if p_library_sim != null:
		library_sim = p_library_sim
	if p_intrigue_sim != null:
		intrigue_sim = p_intrigue_sim


## Anchors touring circuits, realms, settlements, noble patrons & Chronicle lore directly onto
## a live C++ `Chronicle` GDExtension world!
func sync_from_chronicle(chronicle: Object, opts: Dictionary = {}) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	for req_m: String in ["get_realms", "get_settlements", "get_notables"]:
		if not chronicle.has_method(req_m):
			return {"ok": false, "error": "invalid_chronicle_missing:%s" % req_m}

	var data_dir := String(opts.get("data_dir", ""))
	var not_limit := clampi(int(opts.get("notable_limit", 48)), 6, 128)
	var ch_seed := int(chronicle.call(&"get_seed")) if chronicle.has_method(&"get_seed") else world_seed
	var ch_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""
	var ch_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	var ch_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if ch_tick > 0:
		current_tick = maxi(current_tick, ch_tick)
		current_day = maxi(1, current_tick / 1440)
	if ch_year > 0:
		current_year = maxi(current_year, ch_year)

	var raw_realms: Variant = chronicle.call(&"get_realms")
	var raw_setts: Variant = chronicle.call(&"get_settlements")
	var raw_nots: Variant = chronicle.call(&"get_notables", not_limit)
	if not (raw_realms is Array) or not (raw_setts is Array) or not (raw_nots is Array):
		return {"ok": false, "error": "chronicle_non_array_tables"}
	if (raw_setts as Array).is_empty():
		return {"ok": false, "error": "chronicle_empty_settlements"}

	realms.clear()
	settlements.clear()
	nobles.clear()
	touring_circuit.clear()
	chronicle_bound = true
	chronicle_state_hash = ch_hash

	# 1. Realms
	var s_realms: Array[Dictionary] = []
	for rv in (raw_realms as Array):
		if rv is Dictionary and (rv as Dictionary).has("id"):
			s_realms.append(rv as Dictionary)
	s_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var realm_leaders := {}
	for rd: Dictionary in s_realms:
		var rid := int(rd["id"])
		var cap_id := int(rd.get("capital", 0))
		var cid := "imperial"
		if cap_id != 0 and chronicle.has_method(&"get_site_descriptor"):
			var sd_v: Variant = chronicle.call(&"get_site_descriptor", cap_id)
			if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sd_v as Dictionary)["culture"]), data_dir)
		var lid := int(rd.get("leader", 0))
		if lid != 0:
			realm_leaders[lid] = rid
		realms[rid] = {
			"id": rid,
			"name": String(rd.get("name", "Realm %d" % rid)),
			"alive": bool(rd.get("alive", true)),
			"leader_id": lid,
			"capital_id": cap_id,
			"culture_id": cid,
		}

	# 2. Settlements -> Real Touring Circuit
	var s_setts: Array[Dictionary] = []
	for sv in (raw_setts as Array):
		if sv is Dictionary and (sv as Dictionary).has("id"):
			s_setts.append(sv as Dictionary)
	s_setts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var setl_names := {}
	for sd: Dictionary in s_setts:
		var sid := int(sd["id"])
		var owner_rid := int(sd.get("owner", 0))
		var cid := String((realms.get(owner_rid, {}) as Dictionary).get("culture_id", "hearthfolk"))
		if chronicle.has_method(&"get_site_descriptor"):
			var sdesc: Variant = chronicle.call(&"get_site_descriptor", sid)
			if sdesc is Dictionary and (sdesc as Dictionary).has("culture"):
				cid = HeraldryGenerator.culture_id_from_index(int((sdesc as Dictionary)["culture"]), data_dir)
		var sname := String(sd.get("name", "Town %d" % sid)).strip_edges()
		if sname == "":
			sname = "Town %d" % sid
		setl_names[sid] = sname
		settlements[sid] = {
			"id": sid,
			"name": sname,
			"owner_realm_id": owner_rid,
			"population": maxi(120, int(sd.get("population", 450))),
			"culture_id": cid,
			"crowd_morale_bp": 5500,
			"performances_hosted": 0,
			"satires_heard": 0,
			"active_bans": 0,
		}
		touring_circuit.append(sid)
	touring_circuit.sort()

	var fallback_sid := touring_circuit[0]
	var fallback_rid := _sorted_int_keys(realms)[0] if not realms.is_empty() else 1

	# 3. Notables -> Noble Patrons & Satire Targets with live HeraldryGenerator livery arms!
	var s_nots: Array[Dictionary] = []
	for nv in (raw_nots as Array):
		if nv is Dictionary and (nv as Dictionary).has("id"):
			s_nots.append(nv as Dictionary)
	s_nots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))

	var royal_assigned := false
	for nd: Dictionary in s_nots:
		var nid := int(nd["id"])
		var pname := String(nd.get("name", "Lord %d" % (nid & 0xFFFF))).strip_edges()
		if pname == "":
			pname = "Lord %d" % (nid & 0xFFFF)
		var res_sid := int(nd.get("residence", fallback_sid))
		if not settlements.has(res_sid):
			res_sid = fallback_sid
		var rid := int(nd.get("liege", int((settlements[res_sid] as Dictionary)["owner_realm_id"])))
		if rid == 0:
			rid = fallback_rid
		var role := String(nd.get("role", "noble")).to_lower()
		var is_royal := realm_leaders.has(nid) or role in ["monarch", "king", "queen", "emperor", "ruler"]
		if is_royal:
			royal_assigned = true
		var cid := String((settlements[res_sid] as Dictionary).get("culture_id", "imperial"))
		var arms := HeraldryGenerator.generate_arms(ch_seed, nid, cid, {
			"data_dir": data_dir,
			"entity_kind": "dynasty",
			"entity_name": pname,
		})
		nobles[nid] = {
			"id": nid,
			"name": pname,
			"role": role,
			"realm_id": rid,
			"settlement_id": res_sid,
			"culture_id": cid,
			"is_royal": is_royal,
			"court_prestige_bp": 7800 if is_royal else 7000,
			"coffer_cp": 5000 if is_royal else 3200,
			"satire_hits": 0,
			"sponsored_troupe_ids": [],
			"patron_arms": arms,
		}
	if not royal_assigned and not nobles.is_empty():
		var first_nid := _sorted_int_keys(nobles)[0]
		(nobles[first_nid] as Dictionary)["is_royal"] = true
		(nobles[first_nid] as Dictionary)["court_prestige_bp"] = 7800
		(nobles[first_nid] as Dictionary)["coffer_cp"] = 5000

	# 4. Ingest Real Chronicle Wars, Heroes & Court Scandals for Live Songwriting!
	var wars: Array[Dictionary] = []
	var heroes: Array[Dictionary] = []
	var scandals: Array[Dictionary] = []
	if chronicle.has_method(&"events_since"):
		var evs_v: Variant = chronicle.call(&"events_since", 0, 0.0, false)
		if evs_v is Array:
			for ev_v in (evs_v as Array):
				if not (ev_v is Dictionary):
					continue
				var ev: Dictionary = ev_v
				var txt := ChronicleFormat.collapse_spaces(String(ev.get("text", "")).strip_edges())
				if txt == "":
					continue
				var low := txt.to_lower()
				var pid := int(ev.get("place", fallback_sid))
				var pname_s := String(setl_names.get(pid, String((settlements[fallback_sid] as Dictionary)["name"])))
				if ("war" in low or "battle" in low or "siege" in low or "capture" in low or "rout" in low) and wars.size() < 10:
					wars.append({"summary": txt.substr(0, 84), "place_id": pid, "place_name": pname_s})
				elif ("plot" in low or "scandal" in low or "tax" in low or "feud" in low or "betray" in low or "policy" in low or "exil" in low or "bribe" in low) and scandals.size() < 10:
					scandals.append({"summary": txt.substr(0, 84), "place_id": pid, "place_name": pname_s})
				elif heroes.size() < 10:
					heroes.append({"summary": txt.substr(0, 84), "place_id": pid, "place_name": pname_s})

	var first_town_name := String((settlements[fallback_sid] as Dictionary)["name"])
	var rkeys := _sorted_int_keys(realms)
	var r0_name := String((realms[rkeys[0]] as Dictionary)["name"]) if not rkeys.is_empty() else "the High Realm"
	var r1_name := String((realms[rkeys[mini(1, rkeys.size() - 1)]] as Dictionary)["name"]) if not rkeys.is_empty() else "the Rival March"
	if wars.is_empty():
		wars.append({"summary": "Banners clashed between %s and %s near %s." % [r0_name, r1_name, first_town_name], "place_id": fallback_sid, "place_name": first_town_name})
	if heroes.is_empty():
		var hname := String((nobles[_sorted_int_keys(nobles)[0]] as Dictionary)["name"]) if not nobles.is_empty() else "the Bannerlord"
		heroes.append({"summary": "%s held the lantern gate of %s against winter raiders." % [hname, first_town_name], "place_id": fallback_sid, "place_name": first_town_name})
	if scandals.is_empty():
		scandals.append({"summary": "Heavy hearth-tolls and whispered favoritism shook the guildhall of %s." % first_town_name, "place_id": fallback_sid, "place_name": first_town_name})

	chronicle_lore = {"wars": wars, "heroes": heroes, "scandals": scandals}
	return {
		"ok": true,
		"chronicle_hash": ch_hash,
		"realms_loaded": realms.size(),
		"settlements_loaded": settlements.size(),
		"nobles_loaded": nobles.size(),
		"touring_circuit_len": touring_circuit.size(),
		"wars": wars.size(),
		"heroes": heroes.size(),
		"scandals": scandals.size(),
	}


# ==============================================================================
# Player Slot Lifecycle (Strictly 2+ Players Isolated — ZERO Singletons!)
# ==============================================================================

func join_slot(
	slot_id: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 1200,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(slot_id):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Impresario_%d" % slot_id
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[slot_id] = {
		"slot_id": slot_id,
		"active": true,
		"person_id": person_id,
		"display_name": clean_name,
		"culture_id": clean_cult,
		"coin_cp": start_coin_cp,
		"troupe_ids": [],
		"script_ids": [],
		"masterwork_item_ids": [],
		"royal_fame_bp": 1000,
		"box_office_earned_cp": 0,
		"retainers_collected_cp": 0,
		"censor_fines_paid_cp": 0,
		"active_ban_count": 0,
		"rainout_count": 0,
		"performances_staged": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(slot_id) and not notice_feed.has_slot(slot_id):
		notice_feed.register_slot(slot_id)
	return {"ok": true, "slot_id": slot_id, "display_name": clean_name}


func has_slot(slot_id: int) -> bool:
	return slots.has(slot_id) and bool((slots[slot_id] as Dictionary).get("active", false))


func active_slots() -> Array[int]:
	var out: Array[int] = []
	for sid: int in _sorted_int_keys(slots):
		if bool((slots[sid] as Dictionary).get("active", false)):
			out.append(sid)
	return out


func get_slot_state(slot_id: int) -> Dictionary:
	if not slots.has(slot_id):
		return {}
	return (slots[slot_id] as Dictionary).duplicate(true)


func slot_hash(slot_id: int) -> String:
	return RealmRng.hash_variant(get_slot_state(slot_id))


func list_settlement_ids() -> Array[int]:
	return touring_circuit.duplicate()


func list_noble_ids() -> Array[int]:
	return _sorted_int_keys(nobles)


func get_settlement(settlement_id: int) -> Dictionary:
	return (settlements.get(settlement_id, {}) as Dictionary).duplicate(true)


func get_noble(noble_id: int) -> Dictionary:
	return (nobles.get(noble_id, {}) as Dictionary).duplicate(true)


func get_troupe(troupe_id: int) -> Dictionary:
	return (troupes.get(troupe_id, {}) as Dictionary).duplicate(true)


func get_play_script(script_id: int) -> Dictionary:
	return (scripts.get(script_id, {}) as Dictionary).duplicate(true)


func get_ballad_spread(script_id: int) -> Dictionary:
	return (ballad_spreads.get(script_id, {}) as Dictionary).duplicate(true)


func is_troupe_banned_in_town(troupe_id: int, settlement_id: int) -> bool:
	var key := _ban_key(troupe_id, settlement_id)
	return stage_bans.has(key) and bool((stage_bans[key] as Dictionary).get("active", false))


static func _ban_key(troupe_id: int, settlement_id: int) -> String:
	return "%s|%d" % [RealmRng.to_hex64(troupe_id), settlement_id]


# ==============================================================================
# CommandOps Unified Entry Points (5 Slot-Scoped SIM Commands)
# ==============================================================================

func execute_command(cmd: GameCommand) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args)


func submit_command(slot_id: int, op: StringName, args: Dictionary = {}) -> Dictionary:
	if not has_slot(slot_id):
		return {"ok": false, "error": "unregistered_slot", "slot_id": slot_id}
	var err := CommandOps.check_args(op, args)
	if err != "":
		return {"ok": false, "error": err, "op": String(op)}
	match op:
		&"troupe_charter_company":
			return _cmd_charter_company(slot_id, args)
		&"troupe_compose_script":
			return _cmd_compose_script(slot_id, args)
		&"troupe_stage_performance":
			return _cmd_stage_performance(slot_id, args)
		&"troupe_tour_next_town":
			return _cmd_tour_next_town(slot_id, args)
		&"troupe_manage_patronage":
			return _cmd_manage_patronage(slot_id, args)
		_:
			return {"ok": false, "error": "unknown_troupe_command:%s" % String(op)}


# ==============================================================================
# 1. `troupe_charter_company` — Charter Travelling Troupe w/ 4 Archetypes
# ==============================================================================

func _cmd_charter_company(slot_id: int, args: Dictionary) -> Dictionary:
	var tname := String(args.get("troupe_name", "")).strip_edges()
	var home_sid := int(args.get("home_settlement_id", 0))
	if tname == "":
		return {"ok": false, "error": "empty_troupe_name"}
	if not settlements.has(home_sid):
		return {"ok": false, "error": "unknown_settlement_id", "settlement_id": home_sid}

	var sl: Dictionary = slots[slot_id]
	var fee := maxi(0, int(args.get("charter_fee_cp", CHARTER_FEE_CP)))
	if int(sl["coin_cp"]) < fee:
		return {"ok": false, "error": "insufficient_coin_cp", "required_cp": fee, "coin_cp": int(sl["coin_cp"])}

	var coin_before := total_system_coin_cp()
	current_tick += 1
	var troupe_id := _alloc_id64(TROUPE_ID_TAG, slot_id, next_troupe_seq)
	next_troupe_seq += 1

	# Atomic charter fee transfer -> crown_treasury_cp (0 cp drift!)
	sl["coin_cp"] = int(sl["coin_cp"]) - fee
	crown_treasury_cp += fee

	# Build deterministic 4-archetype performer roster via RealmRng
	var requested_arch: Array = args.get("archetype_roster", VALID_ARCHETYPES)
	var roster: Array[Dictionary] = []
	var arch_list: Array[String] = []
	if requested_arch is Array and not requested_arch.is_empty():
		for av in requested_arch:
			var a := String(av).strip_edges().to_lower()
			if a in VALID_ARCHETYPES:
				arch_list.append(a)
	if arch_list.is_empty():
		arch_list = VALID_ARCHETYPES.duplicate()

	for idx in arch_list.size():
		var arch := arch_list[idx]
		var f_i := RealmRng.draw_int_range(world_seed, troupe_id & 0xFFFFFFFF, RealmRng.STREAM_GEN_NAME, idx * 2 + 1, next_troupe_seq, 0, PERFORMER_FIRST_NAMES.size() - 1)
		var b_i := RealmRng.draw_int_range(world_seed, troupe_id & 0xFFFFFFFF, RealmRng.STREAM_GEN_NAME, idx * 2 + 2, next_troupe_seq, 0, PERFORMER_BYNAMES.size() - 1)
		var skill_bp := 6200 + RealmRng.draw_int_range(world_seed, troupe_id & 0xFFFFFFFF, RealmRng.STREAM_GEN_SKILLS, idx, next_troupe_seq, 0, 1800)
		roster.append({
			"name": "%s %s" % [PERFORMER_FIRST_NAMES[f_i], PERFORMER_BYNAMES[b_i]],
			"archetype": arch,
			"archetype_label": String((ARCHETYPE_SPECS[arch] as Dictionary)["label"]),
			"skill_bp": skill_bp,
		})

	var home_setl: Dictionary = settlements[home_sid]
	var cult := String(args.get("culture_id", home_setl.get("culture_id", sl["culture_id"]))).strip_edges().to_lower()
	var livery_arms := HeraldryGenerator.generate_arms(world_seed, troupe_id & 0x7FFFFFFF, cult, {
		"entity_kind": "guild",
		"entity_name": tname,
	})

	var troupe := {
		"troupe_id": troupe_id,
		"owner_slot": slot_id,
		"name": tname,
		"culture_id": cult,
		"home_settlement_id": home_sid,
		"current_settlement_id": home_sid,
		"visited_settlement_ids": [home_sid],
		"roster": roster,
		"morale_bp": 7500,
		"acclaim_bp": 2400,
		"patron_noble_id": 0,
		"patron_name": "",
		"royal_patronage": false,
		"patron_retainer_cp": 0,
		"livery_arms": livery_arms,
		"masterwork_item_ids": [],
		"masterwork_kinds": [],
		"masterwork_box_bonus_bp": 0,
		"masterwork_acclaim_bonus_bp": 0,
		"masterwork_satire_bonus_bp": 0,
		"shows_performed": 0,
		"rainouts_suffered": 0,
		"censor_raids": 0,
		"box_office_total_cp": 0,
		"chartered_tick": current_tick,
	}
	troupes[troupe_id] = troupe
	(sl["troupe_ids"] as Array).append(troupe_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Optional initial patron attachment if requested
	var init_patron := int(args.get("patron_noble_id", 0))
	if init_patron != 0 and nobles.has(init_patron):
		_bind_patron_to_troupe(troupe, nobles[init_patron])

	_emit_notice_event(slot_id, "event.NotableArrived", home_sid,
		"%s rolled into %s with %d players (%s)." % [tname, String(home_setl["name"]), roster.size(), ", ".join(arch_list)], true)

	var coin_after := total_system_coin_cp()
	command_history.append({
		"op": "troupe_charter_company",
		"slot_id": slot_id,
		"troupe_id": troupe_id,
		"troupe_name": tname,
		"home_settlement_id": home_sid,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"slot_id": slot_id,
		"troupe_id": troupe_id,
		"troupe": troupe.duplicate(true),
		"fee_paid_cp": fee,
		"coin_drift_cp": coin_after - coin_before,
	}


# ==============================================================================
# 2. `troupe_compose_script` — Live Chronicle Ballad & Play Composition (4 Genres)
# ==============================================================================

func _cmd_compose_script(slot_id: int, args: Dictionary) -> Dictionary:
	var troupe_id := int(args.get("troupe_id", 0))
	var genre := String(args.get("genre", "")).strip_edges().to_lower()
	if not troupes.has(troupe_id):
		return {"ok": false, "error": "unknown_troupe_id", "troupe_id": troupe_id}
	var troupe: Dictionary = troupes[troupe_id]
	if int(troupe["owner_slot"]) != slot_id:
		return {"ok": false, "error": "troupe_not_owned_by_slot", "slot_id": slot_id, "owner_slot": int(troupe["owner_slot"])}
	if not (genre in VALID_GENRES):
		return {"ok": false, "error": "invalid_script_genre:%s" % genre}

	var target_noble_id := int(args.get("target_noble_id", 0))
	if genre == "court_satire":
		if target_noble_id == 0:
			# Pick first non-royal Chronicle noble as satire target if unspecified
			for nid: int in _sorted_int_keys(nobles):
				if not bool((nobles[nid] as Dictionary).get("is_royal", false)):
					target_noble_id = nid
					break
			if target_noble_id == 0 and not nobles.is_empty():
				target_noble_id = _sorted_int_keys(nobles)[0]
		if not nobles.has(target_noble_id):
			return {"ok": false, "error": "unknown_target_noble_id", "target_noble_id": target_noble_id}

	current_tick += 1
	var sl: Dictionary = slots[slot_id]
	var script_id := _alloc_id64(SCRIPT_ID_TAG, slot_id, next_script_seq)
	next_script_seq += 1

	var cur_sid := int(troupe["current_settlement_id"])
	var town_name := String((settlements.get(cur_sid, {}) as Dictionary).get("name", "Harrow Ford"))
	var target_name := String((nobles[target_noble_id] as Dictionary)["name"]) if nobles.has(target_noble_id) else ""
	var target_realm_id := int((nobles[target_noble_id] as Dictionary)["realm_id"]) if nobles.has(target_noble_id) else 0

	var lore_line := _pick_chronicle_lore_line(genre, script_id)
	var custom_title := String(args.get("title", "")).strip_edges()
	var title := custom_title if custom_title != "" else _generate_script_title(genre, town_name, target_name, script_id)
	var stanzas := _compose_chronicle_verses(genre, title, town_name, target_name, lore_line, String(troupe["name"]))

	# Compute deterministic script craft quality from troupe roster specialty match!
	var gspec: Dictionary = GENRE_SPECS[genre]
	var quality_bp := 6800
	for m_v in (troupe["roster"] as Array):
		var m: Dictionary = m_v
		var arch := String(m["archetype"])
		var aspec: Dictionary = ARCHETYPE_SPECS[arch]
		if String(aspec["specialty_genre"]) == genre:
			quality_bp += 1100
		quality_bp += int(m["skill_bp"]) / 20
	quality_bp = clampi(quality_bp + int(troupe["masterwork_acclaim_bonus_bp"]) / 2, 5000, 14000)

	var script_rec := {
		"script_id": script_id,
		"troupe_id": troupe_id,
		"owner_slot": slot_id,
		"genre": genre,
		"genre_label": String(gspec["label"]),
		"title": title,
		"target_noble_id": target_noble_id,
		"target_noble_name": target_name,
		"target_realm_id": target_realm_id,
		"chronicle_anchor": lore_line,
		"verses": stanzas,
		"quality_bp": quality_bp,
		"performances_count": 0,
		"towns_spread_ids": [],
		"library_book_id": 0,
		"composed_tick": current_tick,
		"composed_year": current_year,
	}
	scripts[script_id] = script_rec
	(sl["script_ids"] as Array).append(script_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Initialize ballad spread tracker for this script
	ballad_spreads[script_id] = {
		"spread_id": _alloc_id64(SPREAD_ID_TAG, slot_id, next_spread_seq),
		"script_id": script_id,
		"troupe_id": troupe_id,
		"owner_slot": slot_id,
		"genre": genre,
		"title": title,
		"target_noble_id": target_noble_id,
		"target_noble_name": target_name,
		"town_ids": [],
		"town_names": [],
		"total_prestige_slashed_bp": 0,
		"total_morale_lifted_bp": 0,
		"audience_reached": 0,
	}
	next_spread_seq += 1

	command_history.append({
		"op": "troupe_compose_script",
		"slot_id": slot_id,
		"troupe_id": troupe_id,
		"script_id": script_id,
		"genre": genre,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"slot_id": slot_id,
		"script_id": script_id,
		"script": script_rec.duplicate(true),
	}


# ==============================================================================
# 3. `troupe_stage_performance` — Box Office, Festival 2.5x, Rain-Out, Satire & Censor Raid
# ==============================================================================

@warning_ignore("integer_division")
func _cmd_stage_performance(slot_id: int, args: Dictionary) -> Dictionary:
	var troupe_id := int(args.get("troupe_id", 0))
	var script_id := int(args.get("script_id", 0))
	var settlement_id := int(args.get("settlement_id", 0))
	var venue_kind := String(args.get("venue_kind", "")).strip_edges().to_lower()

	if not troupes.has(troupe_id):
		return {"ok": false, "error": "unknown_troupe_id", "troupe_id": troupe_id}
	var troupe: Dictionary = troupes[troupe_id]
	if int(troupe["owner_slot"]) != slot_id:
		return {"ok": false, "error": "troupe_not_owned_by_slot", "slot_id": slot_id, "owner_slot": int(troupe["owner_slot"])}
	if not scripts.has(script_id):
		return {"ok": false, "error": "unknown_script_id", "script_id": script_id}
	var sc: Dictionary = scripts[script_id]
	if int(sc["owner_slot"]) != slot_id:
		return {"ok": false, "error": "script_not_owned_by_slot", "slot_id": slot_id}
	if not settlements.has(settlement_id):
		return {"ok": false, "error": "unknown_settlement_id", "settlement_id": settlement_id}
	if not VENUE_SPECS.has(venue_kind):
		return {"ok": false, "error": "invalid_venue_kind:%s" % venue_kind}

	var sl: Dictionary = slots[slot_id]
	var setl: Dictionary = settlements[settlement_id]
	var vspec: Dictionary = VENUE_SPECS[venue_kind]
	var gspec: Dictionary = GENRE_SPECS[String(sc["genre"])]
	var coin_before := total_system_coin_cp()

	# 1. Negative Control: Magistrate Censor Stage Ban blocks public performance in banned town!
	var bkey := _ban_key(troupe_id, settlement_id)
	if stage_bans.has(bkey) and bool((stage_bans[bkey] as Dictionary).get("active", false)):
		return {
			"ok": false,
			"error": "stage_banned_in_town",
			"troupe_id": troupe_id,
			"settlement_id": settlement_id,
			"settlement_name": String(setl["name"]),
			"ban_edict_id": int((stage_bans[bkey] as Dictionary)["ban_edict_id"]),
			"coin_drift_cp": 0,
		}

	# Move troupe to settlement if not already there
	troupe["current_settlement_id"] = settlement_id
	if not (settlement_id in (troupe["visited_settlement_ids"] as Array)):
		(troupe["visited_settlement_ids"] as Array).append(settlement_id)

	# 2. Live `WeatherClimateSim` Open-Air Rain-Out Physics!
	var is_outdoor := bool(vspec["outdoor"])
	var weather_state := "clear"
	var precip_bps := 0
	var roof_bps := 0 if is_outdoor else BPS_SCALE
	if weather_sim != null:
		weather_state = String(weather_sim.weather_state)
		precip_bps = int(weather_sim.precipitation_bps)
		if is_outdoor:
			roof_bps = int(weather_sim.get_slot_shelter(slot_id))
	var severe_rainout := is_outdoor and roof_bps < 8000 and (
		weather_state in ["storm", "blizzard", "sandstorm"]
		or (weather_state == "rain" and precip_bps >= 5000)
	)
	if severe_rainout:
		current_tick += 1
		var refund_cp := mini(int(sl["coin_cp"]), RAINOUT_REFUND_CP)
		# Atomic ticket refund back to audience purse pool (0 cp drift!)
		sl["coin_cp"] = int(sl["coin_cp"]) - refund_cp
		audience_pool_cp += refund_cp
		troupe["morale_bp"] = maxi(1000, int(troupe["morale_bp"]) - RAINOUT_MORALE_PENALTY_BP)
		troupe["rainouts_suffered"] = int(troupe["rainouts_suffered"]) + 1
		sl["rainout_count"] = int(sl["rainout_count"]) + 1
		sl["command_seq"] = int(sl["command_seq"]) + 1
		var rrec := {
			"tick": current_tick,
			"slot_id": slot_id,
			"troupe_id": troupe_id,
			"script_id": script_id,
			"settlement_id": settlement_id,
			"settlement_name": String(setl["name"]),
			"venue_kind": venue_kind,
			"weather_state": weather_state,
			"precipitation_bps": precip_bps,
			"refund_cp": refund_cp,
			"morale_after_bp": int(troupe["morale_bp"]),
		}
		rainout_log.append(rrec)
		_emit_notice_event(slot_id, "event.NotableArrived", settlement_id,
			"%s rained out in %s (%s): refunded %d cp & morale fell; relocate to covered hall!" % [
				String(troupe["name"]), String(setl["name"]), weather_state, refund_cp
			], true)
		var coin_after_rain := total_system_coin_cp()
		return {
			"ok": false,
			"error": "rained_out_cancelled",
			"weather_state": weather_state,
			"precipitation_bps": precip_bps,
			"refund_cp": refund_cp,
			"morale_penalty_bp": RAINOUT_MORALE_PENALTY_BP,
			"morale_after_bp": int(troupe["morale_bp"]),
			"recommended_venue": "noble_masque_hall",
			"coin_drift_cp": coin_after_rain - coin_before,
		}

	# 3. Live `FestivalTourneySim` 2.5x Box-Office & Morale Synergy!
	var festival_active := false
	var festival_name := ""
	var festival_mult_bp := BPS_SCALE
	if festival_sim != null:
		var af := festival_sim.get_active_festival(settlement_id)
		if not af.is_empty():
			festival_active = true
			festival_name = String(af.get("festival_name", "Town Festival"))
			festival_mult_bp = FESTIVAL_BOX_OFFICE_MULT_BP

	current_tick += 1
	var perf_id := _alloc_id64(PERF_ID_TAG, slot_id, next_perf_seq)
	next_perf_seq += 1

	# 4. Pure Fixed-Point Integer Box-Office Revenue Computation (ZERO floats!)
	var base_cp := int(gspec["base_ticket_cp"])
	var cap_mult_bp := int(vspec["capacity_mult_bp"])
	var roster_bonus_bp := 0
	for m_v in (troupe["roster"] as Array):
		roster_bonus_bp += int((ARCHETYPE_SPECS[String((m_v as Dictionary)["archetype"])] as Dictionary)["box_bonus_bp"]) / 4
	var inst_bonus_bp := int(troupe["masterwork_box_bonus_bp"])
	var quality_mult_bp := clampi(int(sc["quality_bp"]), 6000, 14000)

	var pre_fest_gross_cp := (base_cp * cap_mult_bp) / BPS_SCALE
	pre_fest_gross_cp = (pre_fest_gross_cp * (BPS_SCALE + roster_bonus_bp + inst_bonus_bp)) / BPS_SCALE
	pre_fest_gross_cp = (pre_fest_gross_cp * quality_mult_bp) / BPS_SCALE
	pre_fest_gross_cp = maxi(20, pre_fest_gross_cp)

	var gross_box_office_cp := (pre_fest_gross_cp * festival_mult_bp) / BPS_SCALE
	gross_box_office_cp = mini(gross_box_office_cp, audience_pool_cp)
	var venue_cut_cp := (gross_box_office_cp * int(vspec["venue_cut_bp"])) / BPS_SCALE
	var net_troupe_cp := gross_box_office_cp - venue_cut_cp

	# Atomic Box-Office Settlement (audience_pool_cp -> slot.coin_cp + crown_treasury_cp, 0 cp drift!)
	audience_pool_cp -= gross_box_office_cp
	sl["coin_cp"] = int(sl["coin_cp"]) + net_troupe_cp
	crown_treasury_cp += venue_cut_cp

	# 5. Morale, Royal Fame & Acclaim Updates
	var morale_gain_bp := int(gspec["morale_gain_bp"]) + (1400 if festival_active else 0)
	var acclaim_gain_bp := 500 + int(troupe["masterwork_acclaim_bonus_bp"]) / 3 + (900 if festival_active else 0)
	var royal_fame_delta_bp := int(gspec["royal_fame_bp"]) + (600 if (festival_active and String(sc["genre"]) != "court_satire") else 0)

	setl["crowd_morale_bp"] = clampi(int(setl["crowd_morale_bp"]) + morale_gain_bp, 0, BPS_SCALE)
	setl["performances_hosted"] = int(setl["performances_hosted"]) + 1
	troupe["morale_bp"] = clampi(int(troupe["morale_bp"]) + 600 + (400 if festival_active else 0), 0, BPS_SCALE)
	troupe["acclaim_bp"] = clampi(int(troupe["acclaim_bp"]) + acclaim_gain_bp, 0, 20000)
	troupe["shows_performed"] = int(troupe["shows_performed"]) + 1
	troupe["box_office_total_cp"] = int(troupe["box_office_total_cp"]) + net_troupe_cp
	sl["box_office_earned_cp"] = int(sl["box_office_earned_cp"]) + net_troupe_cp
	sl["royal_fame_bp"] = clampi(int(sl["royal_fame_bp"]) + royal_fame_delta_bp, 0, 20000)
	sl["performances_staged"] = int(sl["performances_staged"]) + 1
	sc["performances_count"] = int(sc["performances_count"]) + 1
	if not (settlement_id in (sc["towns_spread_ids"] as Array)):
		(sc["towns_spread_ids"] as Array).append(settlement_id)

	# Track living ballad spread across towns
	var sp: Dictionary = ballad_spreads[script_id]
	if not (settlement_id in (sp["town_ids"] as Array)):
		(sp["town_ids"] as Array).append(settlement_id)
		(sp["town_names"] as Array).append(String(setl["name"]))
	sp["total_morale_lifted_bp"] = int(sp["total_morale_lifted_bp"]) + morale_gain_bp
	sp["audience_reached"] = int(sp["audience_reached"]) + maxi(40, int(setl["population"]) / (3 if festival_active else 6))

	# 6. Political Satire Prestige Slash, Live `IntrigueNetworkSim` & `LibraryPressSim` Bridges, & Magistrate Censor Raid!
	var satire_slashed_bp := 0
	var intrigue_synced := false
	var library_book_id := int(sc.get("library_book_id", 0))
	var censored_fined := false
	var censor_fine_cp := 0
	var ban_edict_id := 0
	var censor_status := "clear"
	var in_rival_jurisdiction := false

	if String(sc["genre"]) == "court_satire":
		var tgt_nid := int(sc["target_noble_id"])
		var tgt_realm := int(sc["target_realm_id"])
		var setl_realm := int(setl["owner_realm_id"])
		in_rival_jurisdiction = (tgt_realm != 0 and setl_realm != 0 and setl_realm != tgt_realm)
		setl["satires_heard"] = int(setl["satires_heard"]) + 1

		var slash := int(gspec["satire_slash_bp"]) + int(troupe["masterwork_satire_bonus_bp"]) / 3
		if nobles.has(tgt_nid):
			var nrec: Dictionary = nobles[tgt_nid]
			nrec["court_prestige_bp"] = maxi(0, int(nrec["court_prestige_bp"]) - slash)
			nrec["satire_hits"] = int(nrec["satire_hits"]) + 1
			satire_slashed_bp = slash
			sp["total_prestige_slashed_bp"] = int(sp["total_prestige_slashed_bp"]) + slash

		# Live `IntrigueNetworkSim` Bridge: slash matching court notable's live reputation_bps!
		if intrigue_sim != null:
			var inid := _find_intrigue_notable_id(tgt_nid, String(sc["target_noble_name"]))
			if inid != 0 and intrigue_sim.notables.has(inid):
				var irec: Dictionary = intrigue_sim.notables[inid]
				irec["reputation_bps"] = maxi(0, int(irec.get("reputation_bps", 7200)) - slash)
				irec["scandal_count"] = int(irec.get("scandal_count", 0)) + 1
				intrigue_synced = true

		# Live `LibraryPressSim` Bridge: publish companion satirical broadside script on premiere!
		if library_sim != null and library_sim.has_slot(slot_id) and library_book_id == 0:
			var lres := library_sim.compose_treatise(slot_id, "satirical_pamphlet", String(sc["title"]), {
				"settlement_id": settlement_id,
			})
			if bool(lres.get("ok", false)):
				library_book_id = int(lres.get("book_id", 0))
				sc["library_book_id"] = library_book_id

		# Magistrate Censor Crackdown check:
		# Performing unlicensed political satire INSIDE the lampooned lord's OWN realm triggers Censor Raid & Stage Ban!
		# Performing inside a RIVAL lord's realm avoids arrest (rival court applauds!).
		var licensed_safe := bool(args.get("licensed_court_pass", false))
		if not in_rival_jurisdiction and not licensed_safe:
			censored_fined = true
			censor_status = "troupe_censored_fined"
			# Royal Patronage shields minor watch fines by 50%, otherwise full CENSOR_FINE_CP
			var raw_fine := (CENSOR_FINE_CP / 2) if bool(troupe["royal_patronage"]) else CENSOR_FINE_CP
			censor_fine_cp = mini(int(sl["coin_cp"]), raw_fine)
			sl["coin_cp"] = int(sl["coin_cp"]) - censor_fine_cp
			crown_treasury_cp += censor_fine_cp
			sl["censor_fines_paid_cp"] = int(sl["censor_fines_paid_cp"]) + censor_fine_cp
			troupe["censor_raids"] = int(troupe["censor_raids"]) + 1

			ban_edict_id = _alloc_id64(BAN_ID_TAG, slot_id, next_ban_seq)
			next_ban_seq += 1
			stage_bans[bkey] = {
				"ban_edict_id": ban_edict_id,
				"active": true,
				"troupe_id": troupe_id,
				"troupe_name": String(troupe["name"]),
				"owner_slot": slot_id,
				"script_id": script_id,
				"script_title": String(sc["title"]),
				"settlement_id": settlement_id,
				"settlement_name": String(setl["name"]),
				"realm_id": setl_realm,
				"target_noble_id": tgt_nid,
				"fine_cp": censor_fine_cp,
				"issued_tick": current_tick,
			}
			setl["active_bans"] = int(setl["active_bans"]) + 1
			sl["active_ban_count"] = int(sl["active_ban_count"]) + 1
			censor_raid_log.append((stage_bans[bkey] as Dictionary).duplicate(true))

			# Bridge censorship ban into `LibraryPressSim` Forbidden Index if companion pamphlet exists!
			if library_sim != null and library_book_id != 0 and library_sim.has_slot(slot_id):
				library_sim.ban_pamphlet(slot_id, library_book_id,
					"Seditious stage lampoon of %s in %s" % [String(sc["target_noble_name"]), String(setl["name"])])

			# Surface dramatic Magistrate Censor Edict + Scandal strictly to offending slot via `NoticeFeed`!
			_emit_notice_event(slot_id, "event.LicenceRevoked", settlement_id,
				"CENSOR STAGE BAN (%s): %s fined %d cp & barred from staging '%s' in %s!" % [
					censor_status, String(troupe["name"]), censor_fine_cp, String(sc["title"]), String(setl["name"])
				], true)
			_emit_notice_event(slot_id, "event.FeudEscalated", settlement_id,
				"Court Scandal! Satire '%s' slashed %s standing by -%d bp before Watch Censors raided the wagon!" % [
					String(sc["title"]), String(sc["target_noble_name"]), satire_slashed_bp
				], true)
		else:
			censor_status = "rival_jurisdiction_applauded" if in_rival_jurisdiction else "licensed"
			_emit_notice_event(slot_id, "event.FeudEscalated", settlement_id,
				"Satire '%s' roared in rival town %s — %s standing slashed -%d bp with zero Watch arrest!" % [
					String(sc["title"]), String(setl["name"]), String(sc["target_noble_name"]), satire_slashed_bp
				], true)
	else:
		_emit_notice_event(slot_id, "event.Feast", settlement_id,
			"%s staged '%s' at %s (%s): net %d cp%s!" % [
				String(troupe["name"]), String(sc["title"]), String(setl["name"]), String(vspec["label"]),
				net_troupe_cp, (" · FESTIVAL 2.5x BOOM!" if festival_active else "")
			], true)

	sl["command_seq"] = int(sl["command_seq"]) + 1
	var coin_after := total_system_coin_cp()
	var perf_rec := {
		"perf_id": perf_id,
		"tick": current_tick,
		"slot_id": slot_id,
		"troupe_id": troupe_id,
		"troupe_name": String(troupe["name"]),
		"script_id": script_id,
		"script_title": String(sc["title"]),
		"genre": String(sc["genre"]),
		"settlement_id": settlement_id,
		"settlement_name": String(setl["name"]),
		"venue_kind": venue_kind,
		"outdoor": is_outdoor,
		"sheltered_rescue": (not is_outdoor) and (weather_state in ["storm", "blizzard", "sandstorm", "rain"]),
		"weather_state": weather_state,
		"festival_active": festival_active,
		"festival_name": festival_name,
		"festival_mult_bp": festival_mult_bp,
		"pre_festival_gross_cp": pre_fest_gross_cp,
		"gross_box_office_cp": gross_box_office_cp,
		"venue_cut_cp": venue_cut_cp,
		"net_troupe_cp": net_troupe_cp,
		"morale_gain_bp": morale_gain_bp,
		"acclaim_gain_bp": acclaim_gain_bp,
		"satire_slashed_bp": satire_slashed_bp,
		"intrigue_synced": intrigue_synced,
		"library_book_id": library_book_id,
		"in_rival_jurisdiction": in_rival_jurisdiction,
		"censored_fined": censored_fined,
		"censor_status": censor_status,
		"censor_fine_cp": censor_fine_cp,
		"ban_edict_id": ban_edict_id,
		"coin_drift_cp": coin_after - coin_before,
	}
	performances.append(perf_rec)
	command_history.append({
		"op": "troupe_stage_performance",
		"slot_id": slot_id,
		"troupe_id": troupe_id,
		"script_id": script_id,
		"settlement_id": settlement_id,
		"venue_kind": venue_kind,
		"perf_id": perf_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"slot_id": slot_id,
		"perf_id": perf_id,
		"performance": perf_rec.duplicate(true),
		"gross_box_office_cp": gross_box_office_cp,
		"net_troupe_cp": net_troupe_cp,
		"festival_active": festival_active,
		"festival_mult_bp": festival_mult_bp,
		"sheltered_rescue": bool(perf_rec["sheltered_rescue"]),
		"satire_slashed_bp": satire_slashed_bp,
		"intrigue_synced": intrigue_synced,
		"library_book_id": library_book_id,
		"in_rival_jurisdiction": in_rival_jurisdiction,
		"censored_fined": censored_fined,
		"censor_status": censor_status,
		"censor_fine_cp": censor_fine_cp,
		"ban_edict_id": ban_edict_id,
		"coin_drift_cp": coin_after - coin_before,
	}


# ==============================================================================
# 4. `troupe_tour_next_town` — Chronicle Circuit Touring & Town-to-Town Ballad Spread
# ==============================================================================

func _cmd_tour_next_town(slot_id: int, args: Dictionary) -> Dictionary:
	var troupe_id := int(args.get("troupe_id", 0))
	var dest_sid := int(args.get("settlement_id", 0))
	if not troupes.has(troupe_id):
		return {"ok": false, "error": "unknown_troupe_id", "troupe_id": troupe_id}
	var troupe: Dictionary = troupes[troupe_id]
	if int(troupe["owner_slot"]) != slot_id:
		return {"ok": false, "error": "troupe_not_owned_by_slot", "slot_id": slot_id}
	if not settlements.has(dest_sid):
		return {"ok": false, "error": "unknown_settlement_id", "settlement_id": dest_sid}

	current_tick += 1440  # 1 travel day along the Chronicle road circuit
	current_day = maxi(1, current_tick / 1440)
	var prev_sid := int(troupe["current_settlement_id"])
	troupe["current_settlement_id"] = dest_sid
	if not (dest_sid in (troupe["visited_settlement_ids"] as Array)):
		(troupe["visited_settlement_ids"] as Array).append(dest_sid)

	var dest_setl: Dictionary = settlements[dest_sid]
	var sl: Dictionary = slots[slot_id]
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Optional passive ballad rumor spread of an active script on road arrival!
	var spread_script_id := int(args.get("spread_script_id", 0))
	var spread_slash_bp := 0
	if spread_script_id != 0 and scripts.has(spread_script_id):
		var sc: Dictionary = scripts[spread_script_id]
		if int(sc["owner_slot"]) == slot_id:
			var sp: Dictionary = ballad_spreads[spread_script_id]
			if not (dest_sid in (sp["town_ids"] as Array)):
				(sp["town_ids"] as Array).append(dest_sid)
				(sp["town_names"] as Array).append(String(dest_setl["name"]))
				if not (dest_sid in (sc["towns_spread_ids"] as Array)):
					(sc["towns_spread_ids"] as Array).append(dest_sid)
				if String(sc["genre"]) == "court_satire":
					var tgt_nid := int(sc["target_noble_id"])
					spread_slash_bp = 900
					if nobles.has(tgt_nid):
						var nrec: Dictionary = nobles[tgt_nid]
						nrec["court_prestige_bp"] = maxi(0, int(nrec["court_prestige_bp"]) - spread_slash_bp)
						nrec["satire_hits"] = int(nrec["satire_hits"]) + 1
						sp["total_prestige_slashed_bp"] = int(sp["total_prestige_slashed_bp"]) + spread_slash_bp
					if intrigue_sim != null:
						var inid := _find_intrigue_notable_id(tgt_nid, String(sc["target_noble_name"]))
						if inid != 0 and intrigue_sim.notables.has(inid):
							var irec: Dictionary = intrigue_sim.notables[inid]
							irec["reputation_bps"] = maxi(0, int(irec.get("reputation_bps", 7200)) - spread_slash_bp)

	_emit_notice_event(slot_id, "event.NotableArrived", dest_sid,
		"%s arrived in %s along the touring circuit (towns visited: %d)." % [
			String(troupe["name"]), String(dest_setl["name"]), (troupe["visited_settlement_ids"] as Array).size()
		], true)

	command_history.append({
		"op": "troupe_tour_next_town",
		"slot_id": slot_id,
		"troupe_id": troupe_id,
		"from_settlement_id": prev_sid,
		"to_settlement_id": dest_sid,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"slot_id": slot_id,
		"troupe_id": troupe_id,
		"from_settlement_id": prev_sid,
		"to_settlement_id": dest_sid,
		"settlement_name": String(dest_setl["name"]),
		"visited_count": (troupe["visited_settlement_ids"] as Array).size(),
		"spread_slash_bp": spread_slash_bp,
	}


# ==============================================================================
# 5. `troupe_manage_patronage` — Patronage Charters, Retainers, $i64 Masterworks & Appeals
# ==============================================================================

func _cmd_manage_patronage(slot_id: int, args: Dictionary) -> Dictionary:
	var troupe_id := int(args.get("troupe_id", 0))
	var action := String(args.get("action", "")).strip_edges().to_lower()
	var patron_noble_id := int(args.get("patron_noble_id", 0))

	if not troupes.has(troupe_id):
		return {"ok": false, "error": "unknown_troupe_id", "troupe_id": troupe_id}
	var troupe: Dictionary = troupes[troupe_id]
	if int(troupe["owner_slot"]) != slot_id:
		return {"ok": false, "error": "troupe_not_owned_by_slot", "slot_id": slot_id}
	if not (action in VALID_PATRON_ACTIONS):
		return {"ok": false, "error": "invalid_patronage_action:%s" % action}

	var sl: Dictionary = slots[slot_id]
	var coin_before := total_system_coin_cp()
	current_tick += 1

	match action:
		"petition_patron":
			if not nobles.has(patron_noble_id):
				return {"ok": false, "error": "unknown_patron_noble_id", "patron_noble_id": patron_noble_id}
			var nrec: Dictionary = nobles[patron_noble_id]
			var is_royal := bool(nrec.get("is_royal", false))
			# Royal Patronage rewards high acclaim or heroic/miracle fame (or royal patron invitation)
			var min_acclaim := 2400 if is_royal else 1800
			if int(troupe["acclaim_bp"]) < min_acclaim:
				return {
					"ok": false,
					"error": "insufficient_acclaim_for_patron",
					"required_bp": min_acclaim,
					"acclaim_bp": int(troupe["acclaim_bp"]),
				}
			_bind_patron_to_troupe(troupe, nrec)
			sl["command_seq"] = int(sl["command_seq"]) + 1
			var prec := {
				"patron_grant_id": _alloc_id64(PATRON_ID_TAG, slot_id, next_patron_seq),
				"tick": current_tick,
				"slot_id": slot_id,
				"troupe_id": troupe_id,
				"patron_noble_id": patron_noble_id,
				"patron_name": String(nrec["name"]),
				"is_royal": is_royal,
				"retainer_cp": int(troupe["patron_retainer_cp"]),
				"blazon": String((nrec["patron_arms"] as Dictionary).get("blazon", "")),
			}
			next_patron_seq += 1
			patronage_ledger.append(prec)
			_emit_notice_event(slot_id, "event.LicenceIssued", int(troupe["current_settlement_id"]),
				"%s granted %s by %s (%d cp weekly retainer + Livery Arms)!" % [
					String(troupe["name"]),
					"ROYAL PATRONAGE" if is_royal else "Noble Patronage",
					String(nrec["name"]),
					int(troupe["patron_retainer_cp"]),
				], true)
			command_history.append({"op": "troupe_manage_patronage", "action": action, "slot_id": slot_id, "troupe_id": troupe_id, "patron_noble_id": patron_noble_id, "tick": current_tick})
			return {
				"ok": true,
				"action": action,
				"troupe_id": troupe_id,
				"patron_noble_id": patron_noble_id,
				"patron_name": String(nrec["name"]),
				"royal_patronage": is_royal,
				"retainer_cp": int(troupe["patron_retainer_cp"]),
				"patron_arms": (nrec["patron_arms"] as Dictionary).duplicate(true),
				"coin_drift_cp": total_system_coin_cp() - coin_before,
			}

		"collect_retainer":
			var bound_pid := int(troupe["patron_noble_id"])
			if bound_pid == 0 or not nobles.has(bound_pid):
				return {"ok": false, "error": "no_active_patron"}
			if patron_noble_id != 0 and patron_noble_id != bound_pid:
				return {"ok": false, "error": "patron_mismatch"}
			var nrec: Dictionary = nobles[bound_pid]
			var retainer := mini(int(troupe["patron_retainer_cp"]), int(nrec["coffer_cp"]))
			if retainer <= 0:
				return {"ok": false, "error": "patron_coffer_exhausted"}
			# Atomic retainer payout (patron coffer -> slot purse, 0 cp drift!)
			nrec["coffer_cp"] = int(nrec["coffer_cp"]) - retainer
			sl["coin_cp"] = int(sl["coin_cp"]) + retainer
			sl["retainers_collected_cp"] = int(sl["retainers_collected_cp"]) + retainer
			sl["command_seq"] = int(sl["command_seq"]) + 1
			_emit_notice_event(slot_id, "event.LicenceIssued", int(troupe["current_settlement_id"]),
				"%s collected %d cp patronage retainer from %s." % [String(troupe["name"]), retainer, String(nrec["name"])], true)
			command_history.append({"op": "troupe_manage_patronage", "action": action, "slot_id": slot_id, "troupe_id": troupe_id, "retainer_cp": retainer, "tick": current_tick})
			return {
				"ok": true,
				"action": action,
				"troupe_id": troupe_id,
				"patron_noble_id": bound_pid,
				"retainer_paid_cp": retainer,
				"coin_drift_cp": total_system_coin_cp() - coin_before,
			}

		"award_masterwork":
			var item_kind := String(args.get("item_kind", "pearwood_lute")).strip_edges().to_lower()
			if not MASTERWORK_SPECS.has(item_kind):
				return {"ok": false, "error": "invalid_masterwork_kind:%s" % item_kind}
			var mspec: Dictionary = MASTERWORK_SPECS[item_kind]
			var fee := int(mspec["fee_cp"])
			var patron_subsidized := bool(args.get("patron_gift", false)) and nobles.has(patron_noble_id) and int((nobles[patron_noble_id] as Dictionary)["coffer_cp"]) >= fee
			if patron_subsidized:
				var pdict: Dictionary = nobles[patron_noble_id]
				pdict["coffer_cp"] = int(pdict["coffer_cp"]) - fee
				guild_luthier_pool_cp += fee
			else:
				if int(sl["coin_cp"]) < fee:
					return {"ok": false, "error": "insufficient_coin_cp", "required_cp": fee, "coin_cp": int(sl["coin_cp"])}
				sl["coin_cp"] = int(sl["coin_cp"]) - fee
				guild_luthier_pool_cp += fee

			var custom_label := String(args.get("item_name", "")).strip_edges()
			var item_label := custom_label if custom_label != "" else ("%s of %s" % [String(mspec["label"]), String(troupe["name"])])
			var place_name := String((settlements.get(int(troupe["current_settlement_id"]), {}) as Dictionary).get("name", "Highcrown"))
			var minted_item_id := _mint_masterwork_into_ledger(slot_id, item_kind, item_label, fee, place_name, mspec)
			if minted_item_id == 0:
				minted_item_id = _alloc_id64(PATRON_ID_TAG, slot_id, next_patron_seq)
				next_patron_seq += 1

			(troupe["masterwork_item_ids"] as Array).append(minted_item_id)
			(sl["masterwork_item_ids"] as Array).append(minted_item_id)
			if not (item_kind in (troupe["masterwork_kinds"] as Array)):
				(troupe["masterwork_kinds"] as Array).append(item_kind)
				troupe["masterwork_box_bonus_bp"] = int(troupe["masterwork_box_bonus_bp"]) + int(mspec["box_bonus_bp"])
				troupe["masterwork_acclaim_bonus_bp"] = int(troupe["masterwork_acclaim_bonus_bp"]) + int(mspec["acclaim_bonus_bp"])
				troupe["masterwork_satire_bonus_bp"] = int(troupe["masterwork_satire_bonus_bp"]) + int(mspec["satire_bonus_bp"])
			sl["command_seq"] = int(sl["command_seq"]) + 1
			_emit_notice_event(slot_id, "event.Crafted", int(troupe["current_settlement_id"]),
				"Awarded promoted %s to %s (+%d bp box-office acoustics)!" % [item_label, String(troupe["name"]), int(mspec["box_bonus_bp"])], true)
			command_history.append({"op": "troupe_manage_patronage", "action": action, "slot_id": slot_id, "troupe_id": troupe_id, "item_id": minted_item_id, "item_kind": item_kind, "tick": current_tick})
			return {
				"ok": true,
				"action": action,
				"troupe_id": troupe_id,
				"item_kind": item_kind,
				"item_id": minted_item_id,
				"item_name": item_label,
				"box_bonus_bp": int(mspec["box_bonus_bp"]),
				"acclaim_bonus_bp": int(mspec["acclaim_bonus_bp"]),
				"coin_drift_cp": total_system_coin_cp() - coin_before,
			}

		"lift_ban_appeal":
			var target_sid := int(args.get("settlement_id", troupe["current_settlement_id"]))
			var bkey := _ban_key(troupe_id, target_sid)
			if not stage_bans.has(bkey) or not bool((stage_bans[bkey] as Dictionary).get("active", false)):
				return {"ok": false, "error": "no_active_ban_in_town"}
			if int(sl["coin_cp"]) < BAN_APPEAL_BOND_CP:
				return {"ok": false, "error": "insufficient_coin_cp", "required_cp": BAN_APPEAL_BOND_CP}
			sl["coin_cp"] = int(sl["coin_cp"]) - BAN_APPEAL_BOND_CP
			crown_treasury_cp += BAN_APPEAL_BOND_CP
			(stage_bans[bkey] as Dictionary)["active"] = false
			(stage_bans[bkey] as Dictionary)["lifted_tick"] = current_tick
			if settlements.has(target_sid):
				(settlements[target_sid] as Dictionary)["active_bans"] = maxi(0, int((settlements[target_sid] as Dictionary)["active_bans"]) - 1)
			sl["active_ban_count"] = maxi(0, int(sl["active_ban_count"]) - 1)
			sl["command_seq"] = int(sl["command_seq"]) + 1
			command_history.append({"op": "troupe_manage_patronage", "action": action, "slot_id": slot_id, "troupe_id": troupe_id, "settlement_id": target_sid, "tick": current_tick})
			return {
				"ok": true,
				"action": action,
				"troupe_id": troupe_id,
				"settlement_id": target_sid,
				"bond_paid_cp": BAN_APPEAL_BOND_CP,
				"coin_drift_cp": total_system_coin_cp() - coin_before,
			}

	return {"ok": false, "error": "unhandled_patronage_action"}


# ==============================================================================
# Internal Helpers (Patron Binding, Songwriting, ItemLedger Minting, NoticeFeed)
# ==============================================================================

func _bind_patron_to_troupe(troupe: Dictionary, nrec: Dictionary) -> void:
	var is_royal := bool(nrec.get("is_royal", false))
	troupe["patron_noble_id"] = int(nrec["id"])
	troupe["patron_name"] = String(nrec["name"])
	troupe["royal_patronage"] = is_royal
	troupe["patron_retainer_cp"] = ROYAL_PATRON_RETAINER_CP if is_royal else DEFAULT_PATRON_RETAINER_CP
	troupe["livery_arms"] = (nrec["patron_arms"] as Dictionary).duplicate(true)
	var tid := int(troupe["troupe_id"])
	if not (tid in (nrec["sponsored_troupe_ids"] as Array)):
		(nrec["sponsored_troupe_ids"] as Array).append(tid)


func _find_intrigue_notable_id(target_noble_id: int, target_name: String) -> int:
	if intrigue_sim == null:
		return 0
	if intrigue_sim.notables.has(target_noble_id):
		return target_noble_id
	for nid: int in _sorted_int_keys(intrigue_sim.notables):
		if String((intrigue_sim.notables[nid] as Dictionary).get("name", "")) == target_name:
			return nid
	return 0


func _pick_chronicle_lore_line(genre: String, script_id: int) -> String:
	var bucket := "heroes"
	if genre == "chanson_heroic":
		bucket = "wars"
	elif genre == "court_satire":
		bucket = "scandals"
	var arr: Array = chronicle_lore.get(bucket, [])
	if arr.is_empty():
		arr = chronicle_lore.get("wars", [])
	if arr.is_empty():
		return "The bells of the high shire rang out across the market cobbles."
	var idx := RealmRng.draw_int_range(world_seed, script_id & 0xFFFFFFFF, RealmRng.STREAM_CNT_TEXT, 1, next_script_seq, 0, arr.size() - 1)
	return String((arr[idx] as Dictionary).get("summary", "The chroniclers wrote the tale in iron-gall ink."))


func _generate_script_title(genre: String, town_name: String, target_name: String, script_id: int) -> String:
	var roll := RealmRng.draw_int_range(world_seed, script_id & 0xFFFFFFFF, RealmRng.STREAM_CNT_TEXT, 2, next_script_seq, 0, 2)
	match genre:
		"chanson_heroic":
			var pats := [
				"The Lay of %s's Banner",
				"Song of the Lantern Watch at %s",
				"Chanson of Steel & Crown at %s",
			]
			return String(pats[roll]) % town_name
		"miracle_morality":
			var pats := [
				"The Harrowing & Star of %s",
				"Everyman's Scales at %s",
				"The Lantern & Dragon Mystery of %s",
			]
			return String(pats[roll]) % town_name
		"court_satire":
			var tgt := target_name if target_name != "" else "My Lord Taxman"
			var pats := [
				"The Gilded Goose: A Lampoon of %s",
				"Three Empty Coffer-Keys of %s",
				"The Puppet's Crown of %s",
			]
			return String(pats[roll]) % tgt
		_:
			var pats := [
				"Cider & Cobbles of %s",
				"The Miller's Ribbon at %s",
				"Ballad of the Crossroads at %s",
			]
			return String(pats[roll]) % town_name


func _compose_chronicle_verses(genre: String, title: String, town_name: String, target_name: String, lore: String, troupe_name: String) -> Array[String]:
	match genre:
		"chanson_heroic":
			return [
				"Hear ye, good folk of %s, where tallow footlights gleam," % town_name,
				"%s strikes pearwood strings to sing a knightly theme:" % troupe_name,
				"\"%s\"" % lore,
				"Raise cups to crown and banner bright — our realm endures supreme!",
			]
		"miracle_morality":
			return [
				"Behold the gilded pageant cart rolled into %s square," % town_name,
				"Beneath the painted midnight stars and velvet curtains fair!",
				"From Chronicle deeds of old (%s)" % lore.substr(0, 56),
				"Let pride be weighed and mercy crowned before the lantern's glare!",
			]
		"court_satire":
			var tgt := target_name if target_name != "" else "the Chancery"
			return [
				"Draw near, draw near to %s's jest — mind where the bailiffs tread!" % troupe_name,
				"Our painted puppet wears the purse of %s on his head!" % tgt,
				"They whisper round %s: \"%s\"" % [town_name, lore.substr(0, 58)],
				"Coin climbs the keep while bread grows lean — laugh loud ere censors raid!",
			]
		_:
			return [
				"Come gather round the busker's hat on %s's sunlit stone," % town_name,
				"Where hurdy-gurdy drones in fifths and kettle-drums intone:",
				"\"%s\"" % lore,
				"Sing '%s' down every road till winter's frost has flown!" % title,
			]


func _mint_masterwork_into_ledger(
	slot_id: int,
	item_kind: String,
	display_name: String,
	value_cp: int,
	place_name: String,
	mspec: Dictionary
) -> int:
	if item_ledger == null or not item_ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = item_ledger.slot_state(slot_id)
	var ledger_item_id: int = item_ledger._alloc_item_id(slot_id)
	var loot_row := {
		"display_name": display_name,
		"item_kind": item_kind,
		"box_bonus_bp": int(mspec["box_bonus_bp"]),
		"acclaim_bonus_bp": int(mspec["acclaim_bonus_bp"]),
		"tags": ["troupe", "theatre", "music", item_kind],
		"uses": ["perform", "display", "patronage"],
		"doc": "%s — crafted for %s in %s (+%d bp acoustics)." % [display_name, String(sl["display_name"]), place_name, int(mspec["box_bonus_bp"])],
		"value": float(value_cp),
	}
	var item := ItemModel.create_loot_unique(ledger_item_id, String(mspec["loot_id"]), loot_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["display_name"]),
		"origin_settlement": place_name,
		"display_name": display_name,
		"weight_kg": float(mspec["weight_kg"]),
		"volume_l": 1.2,
		"year": current_year,
		"tick": maxi(current_tick, item_ledger.current_tick),
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["display_name"]),
		"found_place": place_name,
	})
	item.record_event(
		"named",
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		place_name,
		"%s (%s, appraised %d cp)" % [display_name, String(mspec["label"]), value_cp]
	)
	item.promote(
		"troupe_masterwork_" + item_kind,
		maxi(current_tick, item_ledger.current_tick),
		current_year,
		int(sl["person_id"]),
		String(sl["display_name"]),
		place_name
	)
	(ldst["items"] as Dictionary)[ledger_item_id] = item
	item_ledger._track_promotion(ldst, ledger_item_id)
	item_ledger._recompute_encumbrance(ldst)
	return ledger_item_id


func _emit_notice_event(slot_id: int, event_kind: String, settlement_id: int, text: String, player_caused: bool) -> String:
	if notice_feed == null or not notice_feed.has_slot(slot_id):
		return "no_feed"
	_notice_seq += 1
	var res := notice_feed.push_event(slot_id, event_kind, {
		"event_id": (0x29 << 56) | _notice_seq,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"tick": current_tick,
		"now_ms": (current_tick + _notice_seq * 6) * 1000,
		"importance": 0.85,
		"player_caused": player_caused,
		"is_actor": true,
		"toast_when_override": true,
		"text": text,
	})
	return String(res.get("routed", "failed"))


# ==============================================================================
# Deterministic Hashing & Lossless `$i64` Persistence (Format-3 `.rlmsav`)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`).
func export_state_dict(include_checksum := true) -> Dictionary:
	var r_out: Array = []
	for rid: int in _sorted_int_keys(realms):
		r_out.append((realms[rid] as Dictionary).duplicate(true))

	var s_out: Array = []
	for sid: int in _sorted_int_keys(settlements):
		s_out.append((settlements[sid] as Dictionary).duplicate(true))

	var n_out: Array = []
	for nid: int in _sorted_int_keys(nobles):
		n_out.append((nobles[nid] as Dictionary).duplicate(true))

	var tr_out: Array = []
	for tid: int in _sorted_int_keys(troupes):
		tr_out.append((troupes[tid] as Dictionary).duplicate(true))

	var sc_out: Array = []
	for scid: int in _sorted_int_keys(scripts):
		sc_out.append((scripts[scid] as Dictionary).duplicate(true))

	var sp_out: Array = []
	for scid: int in _sorted_int_keys(ballad_spreads):
		sp_out.append((ballad_spreads[scid] as Dictionary).duplicate(true))

	var ban_out: Array = []
	for bk: String in _sorted_str_keys(stage_bans):
		ban_out.append({"key": bk, "ban": (stage_bans[bk] as Dictionary).duplicate(true)})

	var sl_out: Array = []
	for slid: int in _sorted_int_keys(slots):
		sl_out.append((slots[slid] as Dictionary).duplicate(true))

	var payload := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_day": current_day,
		"current_year": current_year,
		"chronicle_bound": chronicle_bound,
		"chronicle_state_hash": chronicle_state_hash,
		"audience_pool_cp": audience_pool_cp,
		"crown_treasury_cp": crown_treasury_cp,
		"guild_luthier_pool_cp": guild_luthier_pool_cp,
		"realms": r_out,
		"settlements": s_out,
		"nobles": n_out,
		"chronicle_lore": chronicle_lore.duplicate(true),
		"touring_circuit": touring_circuit.duplicate(),
		"troupes": tr_out,
		"scripts": sc_out,
		"performances": performances.duplicate(true),
		"rainout_log": rainout_log.duplicate(true),
		"ballad_spreads": sp_out,
		"stage_bans": ban_out,
		"censor_raid_log": censor_raid_log.duplicate(true),
		"patronage_ledger": patronage_ledger.duplicate(true),
		"command_history": command_history.duplicate(true),
		"slots": sl_out,
		"next_troupe_seq": next_troupe_seq,
		"next_script_seq": next_script_seq,
		"next_perf_seq": next_perf_seq,
		"next_ban_seq": next_ban_seq,
		"next_spread_seq": next_spread_seq,
		"next_patron_seq": next_patron_seq,
		"_notice_seq": _notice_seq,
	}
	if include_checksum:
		payload["checksum"] = RealmRng.hash_variant(payload)
	return payload


## Lossless `$i64`-safe state import with strict schema & SHA-256 checksum verification!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(d.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var claimed_cs := String(d.get("checksum", ""))
	if d.has("checksum"):
		d.erase("checksum")
	if require_checksum:
		if claimed_cs == "":
			return {"ok": false, "error": "missing_checksum"}
		var actual_cs := RealmRng.hash_variant(d)
		if actual_cs != claimed_cs:
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d["world_seed"])
	current_tick = int(d["current_tick"])
	current_day = int(d["current_day"])
	current_year = int(d["current_year"])
	chronicle_bound = bool(d["chronicle_bound"])
	chronicle_state_hash = String(d["chronicle_state_hash"])
	audience_pool_cp = int(d["audience_pool_cp"])
	crown_treasury_cp = int(d["crown_treasury_cp"])
	guild_luthier_pool_cp = int(d["guild_luthier_pool_cp"])

	realms.clear()
	for rv in (d.get("realms", []) as Array):
		var rd: Dictionary = rv
		realms[int(rd["id"])] = rd.duplicate(true)

	settlements.clear()
	for sv in (d.get("settlements", []) as Array):
		var sd: Dictionary = sv
		settlements[int(sd["id"])] = sd.duplicate(true)

	nobles.clear()
	for nv in (d.get("nobles", []) as Array):
		var nd: Dictionary = nv
		nobles[int(nd["id"])] = nd.duplicate(true)

	chronicle_lore = (d.get("chronicle_lore", {"wars": [], "heroes": [], "scandals": []}) as Dictionary).duplicate(true)
	touring_circuit.clear()
	for cid_v in (d.get("touring_circuit", []) as Array):
		touring_circuit.append(int(cid_v))

	troupes.clear()
	for tv in (d.get("troupes", []) as Array):
		var td: Dictionary = tv
		troupes[int(td["troupe_id"])] = td.duplicate(true)

	scripts.clear()
	for scv in (d.get("scripts", []) as Array):
		var scd: Dictionary = scv
		scripts[int(scd["script_id"])] = scd.duplicate(true)

	performances.clear()
	for pv in (d.get("performances", []) as Array):
		performances.append((pv as Dictionary).duplicate(true))

	rainout_log.clear()
	for rlv in (d.get("rainout_log", []) as Array):
		rainout_log.append((rlv as Dictionary).duplicate(true))

	ballad_spreads.clear()
	for spv in (d.get("ballad_spreads", []) as Array):
		var spd: Dictionary = spv
		ballad_spreads[int(spd["script_id"])] = spd.duplicate(true)

	stage_bans.clear()
	for bv in (d.get("stage_bans", []) as Array):
		var bw: Dictionary = bv
		stage_bans[String(bw["key"])] = (bw["ban"] as Dictionary).duplicate(true)

	censor_raid_log.clear()
	for crv in (d.get("censor_raid_log", []) as Array):
		censor_raid_log.append((crv as Dictionary).duplicate(true))

	patronage_ledger.clear()
	for plv in (d.get("patronage_ledger", []) as Array):
		patronage_ledger.append((plv as Dictionary).duplicate(true))

	command_history.clear()
	for chv in (d.get("command_history", []) as Array):
		command_history.append((chv as Dictionary).duplicate(true))

	slots.clear()
	for slv in (d.get("slots", []) as Array):
		var sld: Dictionary = slv
		slots[int(sld["slot_id"])] = sld.duplicate(true)

	next_troupe_seq = int(d["next_troupe_seq"])
	next_script_seq = int(d["next_script_seq"])
	next_perf_seq = int(d["next_perf_seq"])
	next_ban_seq = int(d["next_ban_seq"])
	next_spread_seq = int(d["next_spread_seq"])
	next_patron_seq = int(d["next_patron_seq"])
	_notice_seq = int(d["_notice_seq"])

	return {"ok": true, "state_hash": state_hash()}


## Packs this `TravellingTroupeSim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `NOTB` section 255 + per-slot slices, `$i64`, CRC-32).
func pack_format3_envelope(p_active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in p_active_slots:
		var si := int(sv)
		if si >= 0 and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-troupes",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "travelling_troupe_sim_state",
	}

	var notb_sections: Array = []
	notb_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		notb_sections.append(SaveGame.slot_section(s, get_slot_state(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_sectioned_chunk("NOTB", notb_sections, 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `TravellingTroupeSim` (and optional `ItemLedger`) from a `SaveGame` Format-3 `.rlmsav` envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("NOTB"):
		return {"ok": false, "error": "missing_NOTB_chunk"}
	var notb: Dictionary = by_tag["NOTB"]
	var decoded: Dictionary = notb.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_NOTB_shared_section_255"}

	var sim := TravellingTroupeSim.new(1, 1440, 315)
	var imp := sim.import_state_dict(decoded[shared_key], true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "error": String(lres.get("error", "ldgr_restore_failed"))}
	return {
		"ok": true,
		"sim": sim,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
