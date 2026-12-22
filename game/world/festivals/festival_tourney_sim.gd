class_name FestivalTourneySim
extends RefCounted
## Pure Fixed-Point Integer Simulator for Seasonal Town Festivals, 8-Competitor Jousting
## Tournaments, Tavern Knucklebones / Crown-and-Anchor Dice & Chronicle-Driven Bardic Ballads
## natively inside `game/world/festivals/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - 4 Seasonal Town Festivals bound to `CalendarHud.decompose_tick`:
##     `Spring Maytide`, `Summer Grand Tourney`, `Autumn Harvest Fair`, `Winter Frostfeast`
##     surging local tavern & market trade (pure integer basis points) + `NoticeFeed` proclamations.
##   - 8-Competitor Single-Elimination Jousting Tournament Bracket seeded with real C++ `Chronicle`
##     notables + player entrants (`slot 0` & `slot 1`) carrying real `HeraldryGenerator` coats of arms;
##     optional `MountedCombatSim` mount/barding/stirrups/spurs integration; deterministic tilt passes
##     (stance / aim / lance break / unhorsing) crowning a champion with atomic escrow purse payout +
##     promoted `$i64` trophy crowned helm in `ItemLedger` + `NoticeFeed` fame!
##   - Tavern Knucklebones & Crown-and-Anchor Dice Wager Engine: provably fair `RealmRng`-seeded
##     rounds, house bankroll guard, anti-cheat loaded-dice detection (`DisguiseSim`/perception catch
##     -> `NoticeFeed` scandal & fine!), and strict 2-player (`slot 0` vs `slot 1`) isolation.
##   - Chronicle-Driven Bardic Ballads: dynamically weaves REAL `Chronicle` wars, heroes, settlements,
##     slain monsters/threats, and player tournament victories into 4-stanza rhyming medieval ballads!
##   - 4 slot-scoped `CommandOps`: `festival_enter_tourney`, `festival_joust_pass`,
##     `festival_dice_wager`, `festival_commission_ballad`.
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO `to_dict`/`from_dict`)
##     and `SaveGame` Format-3 `.rlmsav` round-trip (`pack_format3_envelope` / `unpack_format3_envelope`).
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO `var_to_bytes`.

const SCHEMA_FORMAT := "realm-festival-tourney-sim/1"
const SCHEMA_VERSION := 1
const BPS_BASE := 10000
const DEFAULT_ENTRY_FEE_CP := 50
const DEFAULT_HOUSE_PURSE_CP := 400
const DEFAULT_HOUSE_BANKROLL_CP := 5000
const DEFAULT_MAX_WAGER_CP := 250
const DEFAULT_BALLAD_FEE_CP := 15

const FESTIVAL_COMMANDS := [
	[&"festival_enter_tourney",     CommandOps.Route.SIM, ["tournament_id"]],
	[&"festival_joust_pass",        CommandOps.Route.SIM, ["tournament_id", "stance", "aim"]],
	[&"festival_dice_wager",        CommandOps.Route.SIM, ["wager_cp", "game_mode", "bet_choice"]],
	[&"festival_commission_ballad", CommandOps.Route.SIM, ["subject_kind"]],
]

## 4 Canonical Seasonal Town Festivals mapped 1-to-1 to CalendarHud.SEASON_NAMES!
const SEASONAL_FESTIVALS := {
	"Spring": {
		"id": "spring_maytide",
		"name": "Spring Maytide",
		"season": "Spring",
		"assembly_id": "harvest_maypole_square",
		"tavern_surge_bps": 2200,
		"market_surge_bps": 1800,
		"merriment_bonus": 25,
		"featured_goods": ["ale", "cloth", "grain"],
		"proclamation": "Ribbons rise upon the Maypole! Spring Maytide opens with cider casks, dancing, and surging market stalls.",
	},
	"Summer": {
		"id": "summer_grand_tourney",
		"name": "Summer Grand Tourney",
		"season": "Summer",
		"assembly_id": "jousting_tilt_yard",
		"tavern_surge_bps": 3500,
		"market_surge_bps": 2800,
		"merriment_bonus": 35,
		"featured_goods": ["ale", "iron", "tools", "cloth"],
		"proclamation": "Heralds sound the brass! The Summer Grand Tourney opens at the tilt yard — shields aloft and lances couched!",
	},
	"Autumn": {
		"id": "autumn_harvest_fair",
		"name": "Autumn Harvest Fair",
		"season": "Autumn",
		"assembly_id": "harvest_maypole_square",
		"tavern_surge_bps": 3000,
		"market_surge_bps": 3200,
		"merriment_bonus": 30,
		"featured_goods": ["grain", "ale", "salt", "spices"],
		"proclamation": "Sheaves stacked high and cider pressed! The Autumn Harvest Fair crowns the town square with feast tables and market wares.",
	},
	"Winter": {
		"id": "winter_frostfeast",
		"name": "Winter Frostfeast",
		"season": "Winter",
		"assembly_id": "midwinter_bonfire_ring",
		"tavern_surge_bps": 4000,
		"market_surge_bps": 2000,
		"merriment_bonus": 28,
		"featured_goods": ["ale", "spices", "timber", "cloth"],
		"proclamation": "Kindle the Yule pyre and pour mulled wine! Winter Frostfeast gathers townsfolk round the bonfire and minstrel wagon.",
	},
}

const VALID_STANCES: Array[String] = ["brace", "balanced", "couch_charge"]
const VALID_AIMS: Array[String] = ["helm", "shield", "crest"]

## Pure integer tactical modifiers for tilt passes.
const STANCE_MODS := {
	"brace":        {"speed_bonus_dmps": -10, "accuracy_mod": 4,  "impact_mod": -8,  "stability_mod": 22},
	"balanced":     {"speed_bonus_dmps": 6,   "accuracy_mod": 8,  "impact_mod": 4,   "stability_mod": 10},
	"couch_charge": {"speed_bonus_dmps": 24,  "accuracy_mod": -2, "impact_mod": 22,  "stability_mod": -10},
}

const AIM_MODS := {
	"shield": {"accuracy_mod": 12, "break_mod": 14, "unhorse_mod": 4,  "points_on_break": 2},
	"crest":  {"accuracy_mod": 6,  "break_mod": 10, "unhorse_mod": 10, "points_on_break": 2},
	"helm":   {"accuracy_mod": -6, "break_mod": 18, "unhorse_mod": 20, "points_on_break": 3},
}

const VALID_DICE_MODES: Array[String] = ["knucklebones", "crown_and_anchor"]
const KNUCKLEBONES_BETS: Array[String] = ["high", "low", "seven", "duel"]
const CROWN_ANCHOR_FACES: Array[String] = ["crown", "anchor", "heart", "spade", "club", "diamond"]
const VALID_BALLAD_SUBJECTS: Array[String] = ["grand_chronicle", "war", "hero", "monster", "tourney"]

## Non-core seasonal holidays modulated by `culture.holiday_density` (`0.0` = core only, `2.0` = expanded roster).
const NON_CORE_HOLIDAYS: Array[Dictionary] = [
	{"id": "thaw_lanterns",       "name": "Thaw Lantern Night",  "season": "Spring", "day": 18, "tier": "standard", "merriment_bonus": 12},
	{"id": "solstice_beacon",     "name": "High Sun Beacon",     "season": "Summer", "day": 45, "tier": "standard", "merriment_bonus": 16},
	{"id": "first_sheaf_eve",     "name": "First Sheaf Eve",     "season": "Autumn", "day": 20, "tier": "standard", "merriment_bonus": 14},
	{"id": "frost_hearth_eve",    "name": "Hearth Spark Eve",    "season": "Winter", "day": 22, "tier": "standard", "merriment_bonus": 15},
	{"id": "blossom_vigil",       "name": "Blossom Dawn Vigil",  "season": "Spring", "day": 64, "tier": "expanded", "merriment_bonus": 10},
	{"id": "river_boat_race",     "name": "River Skiff Regatta", "season": "Summer", "day": 72, "tier": "expanded", "merriment_bonus": 14},
	{"id": "ember_remembrance",   "name": "Ember Remembrance",   "season": "Autumn", "day": 75, "tier": "expanded", "merriment_bonus": 12},
	{"id": "longest_night_watch", "name": "Longest Night Watch", "season": "Winter", "day": 68, "tier": "expanded", "merriment_bonus": 13},
]

## Weekly & fortnightly local observances modulated by `culture.minor_observances` (`0.0` = none, `2.0` = dense + doubled crowds).
const MINOR_OBSERVANCES_CATALOG: Array[Dictionary] = [
	{"id": "market_bell_gathering", "name": "Market Bell Gathering",   "cadence_days": 7,  "base_crowd": 24},
	{"id": "hearth_song_circle",    "name": "Hearth Song Circle",      "cadence_days": 7,  "base_crowd": 18},
	{"id": "lantern_walk",          "name": "Evening Lantern Walk",    "cadence_days": 14, "base_crowd": 30},
	{"id": "boundary_blessing",     "name": "Boundary Stone Blessing", "cadence_days": 14, "base_crowd": 22},
	{"id": "candle_vigil",          "name": "Evening Candle Vigil",    "cadence_days": 14, "base_crowd": 26},
	{"id": "commons_ring_meet",     "name": "Commons Ring Meet",       "cadence_days": 7,  "base_crowd": 34},
]

const _SEASON_ORDER := {"Spring": 0, "Summer": 1, "Autumn": 2, "Winter": 3}

## Fallback noble roster when a standalone test doesn't pass enough live Chronicle notables.
const FALLBACK_KNIGHTS := [
	{"name": "Ser Anselm Thorne",    "role": "knight",  "culture": "hearthfolk", "skill": 72},
	{"name": "Dame Aveline Ashford",  "role": "captain", "culture": "imperial",   "skill": 76},
	{"name": "Ser Brennan Blackoak", "role": "noble",   "culture": "clanfolk",   "skill": 69},
	{"name": "Lady Rosamund Redmere",   "role": "noble",   "culture": "fenfolk",    "skill": 74},
	{"name": "Ser Ulfgar Frosthelm", "role": "champion","culture": "fjordfolk",  "skill": 78},
	{"name": "Ser Gareth Ironwood",  "role": "knight",  "culture": "forgefolk",  "skill": 71},
	{"name": "Dame Morwenna Vale",   "role": "noble",   "culture": "hedgefolk",  "skill": 70},
	{"name": "Ser Tristram Sunlance",   "role": "knight",  "culture": "imperial",   "skill": 75},
]

var world_seed: int = 1
var current_tick: int = 1440
var current_year: int = 1
var current_season: String = "Spring"
var house_bankroll_cp: int = DEFAULT_HOUSE_BANKROLL_CP
var max_wager_cp: int = DEFAULT_MAX_WAGER_CP
var ballad_fee_cp: int = DEFAULT_BALLAD_FEE_CP

# Live runtime config knobs (100% backward compatible at defaults!)
var knob_culture_holiday_density: float = 1.0
var knob_culture_minor_observances: float = 1.0

var next_tourney_seq: int = 1
var next_ballad_seq: int = 1
var next_notice_seq: int = 1
var next_dice_seq: int = 1

## Authoritative integer-indexed state tables
var active_festivals: Dictionary = {}        # int settlement_id -> Dictionary
var town_trade_bps: Dictionary = {}          # int settlement_id -> {tavern_bps, market_bps, merriment, festival_id, settlement_name}
var tournaments: Dictionary = {}             # int tournament_id ($i64) -> Dictionary
var slots: Dictionary = {}                   # int player_slot -> Dictionary
var festival_history: Array[Dictionary] = []
var tourney_victories: Array[Dictionary] = []
var dice_scandals: Array[Dictionary] = []
var ballads: Array[Dictionary] = []
var chronicle_lore: Dictionary = {
	"chronicle_bound": false,
	"world_year": 1,
	"settlements": [],
	"wars": [],
	"heroes": [],
	"monsters": [],
}
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null
var disguise_sim: DisguiseSim = null


func _init(p_world_seed: int = 1, p_tick: int = 1440) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	var cal := CalendarHud.decompose_tick(current_tick)
	current_year = int(cal["year"])
	current_season = String(cal["season"])
	ensure_commands_registered()


static func ensure_commands_registered() -> void:
	for row: Array in FESTIVAL_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_disguise_sim(dsim: DisguiseSim) -> void:
	disguise_sim = dsim
	if disguise_sim != null:
		for sl: int in _sorted_int_keys(slots):
			disguise_sim.ensure_slot(sl)


## Tolerant runtime config ingestion (`culture.holiday_density`, `culture.minor_observances` in [0.0, 2.0]).
func apply_knobs(overrides: Dictionary) -> Dictionary:
	if not overrides.is_empty():
		if overrides.has("culture.holiday_density"):
			var raw_hd: Variant = overrides["culture.holiday_density"]
			if (raw_hd is float or raw_hd is int) and not (raw_hd is bool) and is_finite(float(raw_hd)):
				knob_culture_holiday_density = clampf(float(raw_hd), 0.0, 2.0)
		if overrides.has("culture.minor_observances"):
			var raw_mo: Variant = overrides["culture.minor_observances"]
			if (raw_mo is float or raw_mo is int) and not (raw_mo is bool) and is_finite(float(raw_mo)):
				knob_culture_minor_observances = clampf(float(raw_mo), 0.0, 2.0)
	return {
		"ok": true,
		"culture.holiday_density": knob_culture_holiday_density,
		"culture.minor_observances": knob_culture_minor_observances,
	}


## Generates the deterministic holiday calendar for `year_num` under `culture.holiday_density`
## (`0.0` = 4 core seasonal holidays only; `1.0` = 4 core + 4 standard; `2.0` = 4 core + 8 expanded).
func scheduled_holidays_for_year(year_num: int = -1, settlement_id: int = 1001) -> Array[Dictionary]:
	var yr := current_year if year_num < 0 else year_num
	var out: Array[Dictionary] = []
	for s_name: String in ["Spring", "Summer", "Autumn", "Winter"]:
		var fdef: Dictionary = SEASONAL_FESTIVALS[s_name]
		out.append({
			"id": String(fdef["id"]),
			"name": String(fdef["name"]),
			"season": s_name,
			"day": 42,
			"year": yr,
			"core": true,
			"merriment_bonus": int(fdef["merriment_bonus"]),
		})

	if knob_culture_holiday_density > 0.0:
		var std_pool: Array[Dictionary] = []
		var exp_pool: Array[Dictionary] = []
		for h: Dictionary in NON_CORE_HOLIDAYS:
			if String(h["tier"]) == "standard":
				std_pool.append(h)
			else:
				exp_pool.append(h)

		var std_take := std_pool.size() if knob_culture_holiday_density >= 1.0 \
			else clampi(int(round(float(std_pool.size()) * knob_culture_holiday_density)), 0, std_pool.size())
		var exp_take := 0 if knob_culture_holiday_density <= 1.0 \
			else clampi(int(round(float(exp_pool.size()) * (knob_culture_holiday_density - 1.0))), 0, exp_pool.size())

		var chosen_std := _pick_deterministic_subset(std_pool, std_take, settlement_id, yr, 11)
		var chosen_exp := _pick_deterministic_subset(exp_pool, exp_take, settlement_id, yr, 29)
		for h: Dictionary in chosen_std:
			var rec := h.duplicate(true)
			rec["year"] = yr
			rec["core"] = false
			out.append(rec)
		for h: Dictionary in chosen_exp:
			var rec := h.duplicate(true)
			rec["year"] = yr
			rec["core"] = false
			out.append(rec)

	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := int(_SEASON_ORDER.get(String(a["season"]), 0))
		var sb := int(_SEASON_ORDER.get(String(b["season"]), 0))
		if sa != sb:
			return sa < sb
		if int(a["day"]) != int(b["day"]):
			return int(a["day"]) < int(b["day"])
		return String(a["id"]) < String(b["id"])
	)
	return out


func _pick_deterministic_subset(pool: Array[Dictionary], count: int, settlement_id: int, year_num: int, salt: int) -> Array[Dictionary]:
	var n := clampi(count, 0, pool.size())
	if n <= 0:
		return []
	if n >= pool.size():
		return pool.duplicate(true)
	var rem: Array[Dictionary] = pool.duplicate(true)
	var picked: Array[Dictionary] = []
	for i in n:
		var idx := RealmRng.draw_int_range(world_seed, settlement_id, RealmRng.STREAM_WG_CALENDAR, year_num * 32 + salt, i, 0, rem.size() - 1)
		picked.append(rem[idx])
		rem.remove_at(idx)
	return picked


## Computes weekly/fortnightly minor local observances & crowd attendance under `culture.minor_observances`
## (`0.0` = zero minor observances & 0 crowd; `2.0` = dense observances & doubled crowd attendance).
@warning_ignore("integer_division")
func minor_observances_for_season(settlement_id: int = 1001, season_name: String = "", settlement_pop: int = 120) -> Dictionary:
	var eff_season := season_name if season_name != "" else current_season
	if knob_culture_minor_observances <= 0.0:
		return {
			"ok": true,
			"settlement_id": settlement_id,
			"season": eff_season,
			"observance_count": 0,
			"events_per_season": 0,
			"crowd_multiplier": 0.0,
			"total_crowd": 0,
			"observances": [] as Array[Dictionary],
		}
	var type_count := clampi(int(round(3.0 * knob_culture_minor_observances)), 1, MINOR_OBSERVANCES_CATALOG.size())
	var s_salt := 100 + int(_SEASON_ORDER.get(eff_season, 0))
	var chosen := _pick_deterministic_subset(MINOR_OBSERVANCES_CATALOG, type_count, settlement_id, current_year, s_salt)
	var pop_scale := clampf(float(maxi(30, settlement_pop)) / 120.0, 0.5, 4.0)
	var total_events := 0
	var total_crowd := 0
	var rows: Array[Dictionary] = []
	for obs: Dictionary in chosen:
		var cadence := maxi(7, int(obs["cadence_days"]))
		var occ := maxi(1, 90 / cadence)
		var crowd_each := maxi(1, int(round(float(int(obs["base_crowd"])) * pop_scale * knob_culture_minor_observances)))
		total_events += occ
		total_crowd += crowd_each * occ
		rows.append({
			"id": String(obs["id"]),
			"name": String(obs["name"]),
			"cadence_days": cadence,
			"occurrences": occ,
			"crowd_per_event": crowd_each,
			"season_crowd": crowd_each * occ,
		})
	return {
		"ok": true,
		"settlement_id": settlement_id,
		"season": eff_season,
		"observance_count": rows.size(),
		"events_per_season": total_events,
		"crowd_multiplier": snappedf(knob_culture_minor_observances, 0.001),
		"total_crowd": total_crowd,
		"observances": rows,
	}


# ===================================================================== Integer Helpers & ID Minting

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


func _alloc_tourney_id(settlement_id: int) -> int:
	var seq := next_tourney_seq
	next_tourney_seq += 1
	var mix := RealmRng.draw_u64(world_seed, settlement_id, RealmRng.STREAM_POL_BATTLE, seq, current_tick)
	# Bit 60 set (> 2^53-1, strictly positive int64) to exercise lossless $i64 persistence!
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_ballad_id(player_slot: int, settlement_id: int) -> int:
	var seq := next_ballad_seq
	next_ballad_seq += 1
	var mix := RealmRng.draw_u64(world_seed, settlement_id ^ (player_slot * 65537), RealmRng.STREAM_CNT_TEXT, seq, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


# ===================================================================== Player Slot Lifecycle (2+ Players Isolated)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 500,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Contestant_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	var arms := HeraldryGenerator.generate_arms(world_seed, person_id, clean_cult, {
		"entity_kind": "player",
		"entity_name": clean_name,
	})
	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"coin_cp": start_coin_cp,
		"fines_owed_cp": 0,
		"renown": 20,
		"riding_skill": 74,
		"lance_skill": 74,
		"arms": arms,
		"tourney_entries": 0,
		"tourney_wins": 0,
		"purses_won_cp": 0,
		"trophy_item_ids": [],
		"dice_rounds_used": {},     # str(round_id) -> true (anti-replay)
		"dice_ledger": [],          # Array[Dictionary]
		"dice_wins": 0,
		"dice_losses": 0,
		"dice_pushes": 0,
		"dice_net_cp": 0,
		"scandal_count": 0,
		"ballads_commissioned": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	if disguise_sim != null:
		disguise_sim.ensure_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "arms_blazon": String(arms["blazon"])}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


# ===================================================================== CommandOps Entry Points

func execute_command(
	cmd: GameCommand,
	ledger: ItemLedger = null,
	chronicle: Object = null,
	mounted_sim: MountedCombatSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ledger, chronicle, mounted_sim)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	chronicle: Object = null,
	mounted_sim: MountedCombatSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"festival_enter_tourney":
			return enter_tourney(player_slot, int(args["tournament_id"]), args, mounted_sim)
		&"festival_joust_pass":
			return perform_joust_pass(
				player_slot,
				int(args["tournament_id"]),
				String(args["stance"]),
				String(args["aim"]),
				args,
				ledger
			)
		&"festival_dice_wager":
			return place_dice_wager(
				player_slot,
				int(args["wager_cp"]),
				String(args["game_mode"]),
				String(args["bet_choice"]),
				args
			)
		&"festival_commission_ballad":
			return commission_ballad(
				player_slot,
				String(args["subject_kind"]),
				args,
				chronicle
			)
		_:
			return {"ok": false, "error": "unknown_festival_command:%s" % String(op)}


# ===================================================================== 1. Seasonal Town Festivals (Calendar Bound)

## Synchronizes active seasonal town festival directly from a canonical Realm tick (`CalendarHud.decompose_tick`),
## surging local tavern & market trade (pure integer bps) and emitting a `NoticeFeed` proclamation!
func sync_season_from_tick(
	tick: int,
	settlement_id: int = 1001,
	settlement_name: String = "",
	chronicle: Object = null
) -> Dictionary:
	if tick < 0:
		return {"ok": false, "error": "negative_tick"}
	current_tick = tick
	var cal := CalendarHud.decompose_tick(tick)
	current_year = int(cal["year"])
	current_season = String(cal["season"])

	var sname := settlement_name.strip_edges()
	if sname == "" and chronicle != null and chronicle.has_method(&"get_settlements"):
		var setls_v: Variant = chronicle.call(&"get_settlements")
		if setls_v is Array:
			for sv in (setls_v as Array):
				if sv is Dictionary and int((sv as Dictionary).get("id", 0)) == settlement_id:
					sname = String((sv as Dictionary).get("name", ""))
					break
	if sname == "":
		sname = "Harrow Ford"

	var fdef: Dictionary = SEASONAL_FESTIVALS.get(current_season, SEASONAL_FESTIVALS["Spring"])
	var tav_surge := int(fdef["tavern_surge_bps"])
	var mkt_surge := int(fdef["market_surge_bps"])
	var mer := int(fdef["merriment_bonus"])
	if not is_equal_approx(knob_culture_holiday_density, 1.0):
		var hd_mult := lerpf(0.75, 1.0, knob_culture_holiday_density) if knob_culture_holiday_density < 1.0 \
			else lerpf(1.0, 1.35, knob_culture_holiday_density - 1.0)
		tav_surge = int(round(float(tav_surge) * hd_mult))
		mkt_surge = int(round(float(mkt_surge) * hd_mult))
		mer = maxi(1, int(round(float(mer) * hd_mult)))
	var tav_bps := BPS_BASE + tav_surge
	var mkt_bps := BPS_BASE + mkt_surge

	var fest := {
		"festival_id": String(fdef["id"]),
		"festival_name": String(fdef["name"]),
		"season": current_season,
		"year": current_year,
		"date_display": String(cal["date_display"]),
		"tick": current_tick,
		"settlement_id": settlement_id,
		"settlement_name": sname,
		"assembly_id": String(fdef["assembly_id"]),
		"tavern_trade_bps": tav_bps,
		"market_trade_bps": mkt_bps,
		"tavern_surge_pct": (int(fdef["tavern_surge_bps"]) if is_equal_approx(knob_culture_holiday_density, 1.0) else tav_surge) / 100,
		"market_surge_pct": mkt_surge / 100,
		"merriment_bonus": mer,
		"featured_goods": (fdef["featured_goods"] as Array).duplicate(),
		"proclamation": "[%s, Year %d] %s: %s" % [
			String(cal["date_display"]), current_year, sname, String(fdef["proclamation"])
		],
	}
	active_festivals[settlement_id] = fest
	town_trade_bps[settlement_id] = {
		"settlement_id": settlement_id,
		"settlement_name": sname,
		"festival_id": String(fdef["id"]),
		"festival_name": String(fdef["name"]),
		"tavern_trade_bps": tav_bps,
		"market_trade_bps": mkt_bps,
		"merriment": mer,
		"year": current_year,
		"season": current_season,
	}
	festival_history.append({
		"tick": current_tick,
		"year": current_year,
		"season": current_season,
		"settlement_id": settlement_id,
		"settlement_name": sname,
		"festival_id": String(fdef["id"]),
		"festival_name": String(fdef["name"]),
		"tavern_trade_bps": tav_bps,
		"market_trade_bps": mkt_bps,
	})

	# Broadcast town festival proclamation via NoticeFeed (`event.PolicyEnacted` -> notice_board + arrival news!)
	_surface_notice_all_slots(
		"event.PolicyEnacted",
		settlement_id,
		0.82,
		String(fest["proclamation"]),
		false
	)
	return {"ok": true, "festival": fest.duplicate(true)}


func get_active_festival(settlement_id: int) -> Dictionary:
	if not active_festivals.has(settlement_id):
		return {}
	return (active_festivals[settlement_id] as Dictionary).duplicate(true)


func get_town_trade_surge(settlement_id: int) -> Dictionary:
	if not town_trade_bps.has(settlement_id):
		return {
			"settlement_id": settlement_id,
			"tavern_trade_bps": BPS_BASE,
			"market_trade_bps": BPS_BASE,
			"merriment": 0,
		}
	return (town_trade_bps[settlement_id] as Dictionary).duplicate(true)


# ===================================================================== 2. 8-Competitor Jousting Tournament Bracket

## Creates a deterministic 8-competitor single-elimination Jousting Tournament seeded with live
## C++ `Chronicle` notables carrying authentic `HeraldryGenerator` coats of arms.
func create_tournament(
	settlement_id: int = 1001,
	chronicle: Object = null,
	opts: Dictionary = {}
) -> Dictionary:
	var entry_fee := maxi(0, int(opts.get("entry_fee_cp", DEFAULT_ENTRY_FEE_CP)))
	var house_purse := maxi(50, int(opts.get("house_purse_cp", DEFAULT_HOUSE_PURSE_CP)))
	var sname := String(opts.get("settlement_name", "")).strip_edges()

	if chronicle != null:
		ingest_chronicle_lore(chronicle)
		if sname == "" and chronicle.has_method(&"get_settlements"):
			var setls_v: Variant = chronicle.call(&"get_settlements")
			if setls_v is Array:
				for sv in (setls_v as Array):
					if sv is Dictionary and int((sv as Dictionary).get("id", 0)) == settlement_id:
						sname = String((sv as Dictionary).get("name", ""))
						break
				if sname == "" and not (setls_v as Array).is_empty() and (setls_v as Array)[0] is Dictionary:
					var first_s: Dictionary = (setls_v as Array)[0]
					settlement_id = int(first_s.get("id", settlement_id))
					sname = String(first_s.get("name", "Harrow Ford"))
	if sname == "":
		sname = String(get_active_festival(settlement_id).get("settlement_name", "Harrow Ford"))

	var tid := _alloc_tourney_id(settlement_id)
	var competitors: Array[Dictionary] = []
	var seen_pids := {}

	# Seed from real live Chronicle notables first!
	if chronicle != null and chronicle.has_method(&"get_notables"):
		var nots_v: Variant = chronicle.call(&"get_notables", 64)
		var nots: Array[Dictionary] = []
		if nots_v is Array:
			for nv in (nots_v as Array):
				if nv is Dictionary:
					nots.append(nv as Dictionary)
		nots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
		for n: Dictionary in nots:
			if competitors.size() >= 8:
				break
			var pid := int(n.get("id", 0))
			var pname := String(n.get("name", "")).strip_edges()
			if pid == 0 or pname == "" or seen_pids.has(pid):
				continue
			seen_pids[pid] = true
			var cid := "hearthfolk"
			var res_id := int(n.get("residence", 0))
			if res_id != 0 and chronicle.has_method(&"get_site_descriptor"):
				var sd_v: Variant = chronicle.call(&"get_site_descriptor", res_id)
				if sd_v is Dictionary and (sd_v as Dictionary).has("culture"):
					cid = HeraldryGenerator.culture_id_from_index(int((sd_v as Dictionary)["culture"]))
			var role_s := String(n.get("role", "notable"))
			var skill := 62 + RealmRng.draw_int_range(world_seed, pid, RealmRng.STREAM_GEN_SKILLS, 901, competitors.size(), 0, 22)
			var arms := HeraldryGenerator.generate_arms(world_seed, pid, cid, {
				"entity_kind": "tourney_knight",
				"entity_name": pname,
			})
			competitors.append(_make_competitor_rec(competitors.size(), -1, pid, pname, role_s, cid, skill, skill, 128, 72, arms, true))

	# Fill remaining bracket slots (if < 8) with curated fallback medieval tourney knights
	var fk_idx := 0
	while competitors.size() < 8:
		var fk: Dictionary = FALLBACK_KNIGHTS[fk_idx % FALLBACK_KNIGHTS.size()]
		fk_idx += 1
		var pid := 88000 + next_tourney_seq * 100 + competitors.size()
		var cid := String(fk["culture"])
		var arms := HeraldryGenerator.generate_arms(world_seed, pid, cid, {
			"entity_kind": "tourney_knight",
			"entity_name": String(fk["name"]),
		})
		var sk := int(fk["skill"])
		competitors.append(_make_competitor_rec(competitors.size(), -1, pid, String(fk["name"]), String(fk["role"]), cid, sk, sk, 126, 70, arms, false))

	var title := String(opts.get("title", "Grand Tourney of %s (Year %d)" % [sname, current_year]))
	var tourney := {
		"tournament_id": tid,
		"title": title,
		"settlement_id": settlement_id,
		"settlement_name": sname,
		"year": current_year,
		"season": current_season,
		"created_tick": current_tick,
		"status": "registration",     # registration -> active -> completed
		"entry_fee_cp": entry_fee,
		"house_purse_cp": house_purse,
		"escrow_purse_cp": house_purse,
		"total_purse_cp": house_purse,
		"purse_paid_out": false,
		"competitors": competitors,
		"player_seed_by_slot": {},    # str(slot) -> seed_idx (0..7)
		"rounds": _init_empty_bracket(competitors),
		"current_round": 0,           # 0=Quarterfinals, 1=Semifinals, 2=Finals
		"champion_seed": -1,
		"champion_name": "",
		"champion_slot": -1,
		"champion_arms": {},
		"trophy_item_id": 0,
		"trophy_name": "",
		"total_lances_broken": 0,
		"total_unhorsings": 0,
	}
	tournaments[tid] = tourney
	return {
		"ok": true,
		"tournament_id": tid,
		"title": title,
		"settlement_name": sname,
		"competitor_count": competitors.size(),
		"escrow_purse_cp": house_purse,
	}


static func _make_competitor_rec(
	seed_idx: int,
	player_slot: int,
	person_id: int,
	cname: String,
	role_s: String,
	culture_id: String,
	riding_skill: int,
	lance_skill: int,
	charge_dmps: int,
	seat_stability: int,
	arms: Dictionary,
	from_chronicle: bool
) -> Dictionary:
	return {
		"seed": seed_idx,
		"player_slot": player_slot,
		"person_id": person_id,
		"name": cname,
		"role": role_s,
		"culture_id": culture_id,
		"riding_skill": riding_skill,
		"lance_skill": lance_skill,
		"charge_dmps": charge_dmps,
		"seat_stability": seat_stability,
		"arms": arms.duplicate(true),
		"from_chronicle": from_chronicle,
		"lances_broken": 0,
		"unhorsings_scored": 0,
		"points_scored": 0,
		"eliminated": false,
	}


static func _init_empty_bracket(_competitors: Array[Dictionary]) -> Array:
	# Classic seeded 8-competitor single-elimination bracket:
	# QF0: Seed 0 vs 7, QF1: Seed 3 vs 4, QF2: Seed 1 vs 6, QF3: Seed 2 vs 5
	# (So Slot 0 at Seed 0 and Slot 1 at Seed 1 sit in opposite halves and meet in the Grand Final!)
	var qf_pairs := [[0, 7], [3, 4], [1, 6], [2, 5]]
	var qf: Array[Dictionary] = []
	for mi in 4:
		var pair: Array = qf_pairs[mi]
		qf.append(_make_match_rec(0, mi, int(pair[0]), int(pair[1])))
	var sf: Array[Dictionary] = [
		_make_match_rec(1, 0, -1, -1),
		_make_match_rec(1, 1, -1, -1),
	]
	var fin: Array[Dictionary] = [
		_make_match_rec(2, 0, -1, -1),
	]
	return [qf, sf, fin]


static func _make_match_rec(round_idx: int, match_idx: int, seed_a: int, seed_b: int) -> Dictionary:
	return {
		"round": round_idx,
		"match_index": match_idx,
		"seed_a": seed_a,
		"seed_b": seed_b,
		"points_a": 0,
		"points_b": 0,
		"lances_broken_a": 0,
		"lances_broken_b": 0,
		"unhorsed_seed": -1,
		"winner_seed": -1,
		"status": "pending",     # pending -> in_progress -> completed
		"passes": [],
	}


## Enters a player slot (`0`, `1`, ...) into an open Jousting Tournament, collecting entry fee into escrow
## and optionally reading live mount barding/stirrups/spurs bonuses from `MountedCombatSim`!
func enter_tourney(
	player_slot: int,
	tournament_id: int,
	args: Dictionary = {},
	mounted_sim: MountedCombatSim = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not tournaments.has(tournament_id):
		return {"ok": false, "error": "unknown_tournament_id"}

	var t: Dictionary = tournaments[tournament_id]
	if String(t["status"]) != "registration":
		return {"ok": false, "error": "tournament_registration_closed"}
	var pmap: Dictionary = t["player_seed_by_slot"]
	var sk := str(player_slot)
	if pmap.has(sk):
		return {"ok": false, "error": "slot_already_entered"}

	var fee := int(t["entry_fee_cp"])
	var sl: Dictionary = slots[player_slot]
	if int(sl["coin_cp"]) < fee:
		return {"ok": false, "error": "insufficient_coin_for_entry_fee"}

	# Choose opposing bracket halves for Player 0 (seed 0) and Player 1 (seed 1) so 2-player Finals are possible!
	var seat_order := [0, 1, 2, 3, 4, 5, 6, 7]
	var chosen_seed := -1
	var comps: Array = t["competitors"]
	for s_idx: int in seat_order:
		if int((comps[s_idx] as Dictionary)["player_slot"]) < 0:
			chosen_seed = s_idx
			break
	if chosen_seed < 0:
		return {"ok": false, "error": "tournament_bracket_full"}

	# Compute integer tilt ratings (incorporating MountedCombatSim warhorse/stirrups/spurs/barding when present!)
	var r_skill := int(args.get("riding_skill", sl["riding_skill"]))
	var l_skill := int(args.get("lance_skill", sl["lance_skill"]))
	var charge_dmps := 134
	var stability := 76
	if mounted_sim != null and mounted_sim.has_slot(player_slot):
		var mst := mounted_sim.get_slot_state(player_slot)
		r_skill = maxi(r_skill, int(round(float(mst.get("riding_skill", float(r_skill))))))
		var mid := int(mst.get("active_mount_id", 0))
		var mounts_d: Dictionary = mst.get("mounts", {})
		if mid != 0 and mounts_d.has(mid):
			var m: Dictionary = mounts_d[mid]
			var sp_tier := String(m.get("spurs", "none"))
			var st_tier := String(m.get("stirrups", "none"))
			var sp_spec: Dictionary = MountedCombatSim.SPUR_TIERS.get(sp_tier, MountedCombatSim.SPUR_TIERS["none"])
			var st_spec: Dictionary = MountedCombatSim.STIRRUP_TIERS.get(st_tier, MountedCombatSim.STIRRUP_TIERS["none"])
			charge_dmps += int(round(float(sp_spec["accel_bonus"]) * 80.0))
			if String(m.get("breed", "")) == "warhorse":
				charge_dmps += 12
				stability += 10
			stability += int(round(float(st_spec["stability_bonus"]) * 0.5))
			if not (m.get("barding", {}) as Dictionary).is_empty():
				stability += 8

	# Atomic entry fee debit into tournament escrow
	sl["coin_cp"] = int(sl["coin_cp"]) - fee
	sl["tourney_entries"] = int(sl["tourney_entries"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1
	t["escrow_purse_cp"] = int(t["escrow_purse_cp"]) + fee
	t["total_purse_cp"] = int(t["total_purse_cp"]) + fee

	var p_arms: Dictionary = (sl["arms"] as Dictionary).duplicate(true)
	comps[chosen_seed] = _make_competitor_rec(
		chosen_seed,
		player_slot,
		int(sl["person_id"]),
		String(sl["name"]),
		"player_champion",
		String(sl["culture_id"]),
		r_skill,
		l_skill,
		charge_dmps,
		stability,
		p_arms,
		false
	)
	pmap[sk] = chosen_seed

	command_history.append({
		"op": "festival_enter_tourney",
		"player_slot": player_slot,
		"tournament_id": tournament_id,
		"seed": chosen_seed,
		"fee_cp": fee,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"player_slot": player_slot,
		"tournament_id": tournament_id,
		"seed": chosen_seed,
		"entry_fee_cp": fee,
		"escrow_purse_cp": int(t["escrow_purse_cp"]),
		"charge_dmps": charge_dmps,
		"seat_stability": stability,
		"blazon": String(p_arms["blazon"]),
	}


## Executes one deterministic tilt pass for `player_slot`'s active match in `tournament_id`.
## When a round's matches finish, automatically seeds the next round (QF -> SF -> Final) and crowns
## the champion (escrow payout + promoted `$i64` crowned helm in `ItemLedger` + `NoticeFeed` fame!).
func perform_joust_pass(
	player_slot: int,
	tournament_id: int,
	stance: String,
	aim: String,
	args: Dictionary = {},
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not tournaments.has(tournament_id):
		return {"ok": false, "error": "unknown_tournament_id"}
	if not (stance in VALID_STANCES):
		return {"ok": false, "error": "invalid_joust_stance"}
	if not (aim in VALID_AIMS):
		return {"ok": false, "error": "invalid_joust_aim"}

	var t: Dictionary = tournaments[tournament_id]
	if String(t["status"]) == "completed":
		return {"ok": false, "error": "tournament_already_completed"}
	if String(t["status"]) == "registration":
		t["status"] = "active"

	var pmap: Dictionary = t["player_seed_by_slot"]
	var sk := str(player_slot)
	if not pmap.has(sk):
		return {"ok": false, "error": "slot_not_entered_in_tournament"}
	var p_seed := int(pmap[sk])

	var r_idx := int(t["current_round"])
	var round_matches: Array = (t["rounds"] as Array)[r_idx]
	var target_m: Dictionary = {}
	for m_v in round_matches:
		var md: Dictionary = m_v
		if int(md["seed_a"]) == p_seed or int(md["seed_b"]) == p_seed:
			target_m = md
			break
	if target_m.is_empty():
		return {"ok": false, "error": "player_eliminated_or_no_active_match"}
	if String(target_m["status"]) == "completed":
		return {"ok": false, "error": "player_match_already_completed_this_round"}

	var player_is_a := (int(target_m["seed_a"]) == p_seed)
	var opp_seed := int(target_m["seed_b"]) if player_is_a else int(target_m["seed_a"])
	var opp_stance := String(args.get("opponent_stance", _pick_npc_stance(tournament_id, opp_seed, r_idx, (target_m["passes"] as Array).size())))
	var opp_aim := String(args.get("opponent_aim", _pick_npc_aim(tournament_id, opp_seed, r_idx, (target_m["passes"] as Array).size())))
	if not (opp_stance in VALID_STANCES):
		opp_stance = "balanced"
	if not (opp_aim in VALID_AIMS):
		opp_aim = "shield"

	var st_a := stance if player_is_a else opp_stance
	var aim_a := aim if player_is_a else opp_aim
	var st_b := opp_stance if player_is_a else stance
	var aim_b := opp_aim if player_is_a else aim

	var pass_rec := _resolve_single_tilt_pass(t, target_m, st_a, aim_a, st_b, aim_b)
	(slots[player_slot] as Dictionary)["command_seq"] = int((slots[player_slot] as Dictionary)["command_seq"]) + 1

	var award_info := {}
	if bool(args.get("auto_advance_round", false)) and String(target_m["status"]) == "completed":
		award_info = _advance_round_if_ready(t, true, ledger)
	else:
		award_info = _advance_round_if_ready(t, false, ledger)

	command_history.append({
		"op": "festival_joust_pass",
		"player_slot": player_slot,
		"tournament_id": tournament_id,
		"round": r_idx,
		"match_index": int(target_m["match_index"]),
		"stance": stance,
		"aim": aim,
		"pass_num": int(pass_rec["pass_num"]),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"tournament_id": tournament_id,
		"round": r_idx,
		"match_status": String(target_m["status"]),
		"winner_seed": int(target_m["winner_seed"]),
		"pass": pass_rec,
		"tournament_status": String(t["status"]),
		"champion_award": award_info,
	}


## Deterministically runs all remaining passes/matches in `tournament_id` until a Champion is crowned!
## Respects any player tactical preferences passed in `slot_tactics` (`{slot: {"stance": ..., "aim": ...}}`).
func resolve_tournament_to_champion(
	tournament_id: int,
	ledger: ItemLedger = null,
	slot_tactics: Dictionary = {}
) -> Dictionary:
	if not tournaments.has(tournament_id):
		return {"ok": false, "error": "unknown_tournament_id"}
	var t: Dictionary = tournaments[tournament_id]
	if String(t["status"]) == "completed":
		return {
			"ok": true,
			"already_completed": true,
			"champion_seed": int(t["champion_seed"]),
			"champion_name": String(t["champion_name"]),
			"champion_slot": int(t["champion_slot"]),
			"trophy_item_id": int(t["trophy_item_id"]),
		}
	t["status"] = "active"

	var final_award := {}
	for _guard in 16:
		if String(t["status"]) == "completed":
			break
		var r_idx := int(t["current_round"])
		var round_matches: Array = (t["rounds"] as Array)[r_idx]
		var comps: Array = t["competitors"]
		for m_v in round_matches:
			var md: Dictionary = m_v
			if String(md["status"]) == "completed":
				continue
			var sa := int(md["seed_a"])
			var sb := int(md["seed_b"])
			var ca: Dictionary = comps[sa]
			var cb: Dictionary = comps[sb]
			while String(md["status"]) != "completed":
				var pnum := (md["passes"] as Array).size()
				var slot_a := int(ca["player_slot"])
				var slot_b := int(cb["player_slot"])
				var tac_a: Dictionary = slot_tactics.get(slot_a, {}) if slot_a >= 0 else {}
				var tac_b: Dictionary = slot_tactics.get(slot_b, {}) if slot_b >= 0 else {}
				var st_a := String(tac_a.get("stance", _pick_npc_stance(tournament_id, sa, r_idx, pnum)))
				var aim_a := String(tac_a.get("aim", _pick_npc_aim(tournament_id, sa, r_idx, pnum)))
				var st_b := String(tac_b.get("stance", _pick_npc_stance(tournament_id, sb, r_idx, pnum)))
				var aim_b := String(tac_b.get("aim", _pick_npc_aim(tournament_id, sb, r_idx, pnum)))
				_resolve_single_tilt_pass(t, md, st_a, aim_a, st_b, aim_b)
		final_award = _advance_round_if_ready(t, false, ledger)

	return {
		"ok": String(t["status"]) == "completed",
		"tournament_id": tournament_id,
		"champion_seed": int(t["champion_seed"]),
		"champion_name": String(t["champion_name"]),
		"champion_slot": int(t["champion_slot"]),
		"champion_blazon": String((t["champion_arms"] as Dictionary).get("blazon", "")),
		"purse_awarded_cp": int(final_award.get("purse_awarded_cp", int(t["total_purse_cp"]))),
		"trophy_item_id": int(t["trophy_item_id"]),
		"trophy_name": String(t["trophy_name"]),
		"total_lances_broken": int(t["total_lances_broken"]),
		"total_unhorsings": int(t["total_unhorsings"]),
	}


func get_tournament(tournament_id: int) -> Dictionary:
	if not tournaments.has(tournament_id):
		return {}
	return (tournaments[tournament_id] as Dictionary).duplicate(true)


func _pick_npc_stance(tid: int, seed_idx: int, r_idx: int, pass_idx: int) -> String:
	var idx := RealmRng.draw_int_range(world_seed, tid ^ (seed_idx * 97), RealmRng.STREAM_POL_BATTLE, r_idx * 10 + pass_idx, 1, 0, VALID_STANCES.size() - 1)
	return VALID_STANCES[idx]


func _pick_npc_aim(tid: int, seed_idx: int, r_idx: int, pass_idx: int) -> String:
	var idx := RealmRng.draw_int_range(world_seed, tid ^ (seed_idx * 131), RealmRng.STREAM_POL_BATTLE, r_idx * 10 + pass_idx, 2, 0, VALID_AIMS.size() - 1)
	return VALID_AIMS[idx]


func _resolve_single_tilt_pass(
	t: Dictionary,
	m: Dictionary,
	stance_a: String,
	aim_a: String,
	stance_b: String,
	aim_b: String
) -> Dictionary:
	m["status"] = "in_progress"
	var comps: Array = t["competitors"]
	var sa := int(m["seed_a"])
	var sb := int(m["seed_b"])
	var ca: Dictionary = comps[sa]
	var cb: Dictionary = comps[sb]
	var pass_num := (m["passes"] as Array).size() + 1
	var tid := int(t["tournament_id"])
	var r_idx := int(m["round"])
	var m_idx := int(m["match_index"])
	var key := r_idx * 100 + m_idx * 10 + pass_num

	var hit_a := _evaluate_rider_strike(tid, ca, cb, stance_a, aim_a, stance_b, key, 10)
	var hit_b := _evaluate_rider_strike(tid, cb, ca, stance_b, aim_b, stance_a, key, 20)

	m["points_a"] = int(m["points_a"]) + int(hit_a["points"])
	m["points_b"] = int(m["points_b"]) + int(hit_b["points"])
	ca["points_scored"] = int(ca["points_scored"]) + int(hit_a["points"])
	cb["points_scored"] = int(cb["points_scored"]) + int(hit_b["points"])
	if bool(hit_a["lance_broken"]):
		m["lances_broken_a"] = int(m["lances_broken_a"]) + 1
		ca["lances_broken"] = int(ca["lances_broken"]) + 1
		t["total_lances_broken"] = int(t["total_lances_broken"]) + 1
	if bool(hit_b["lance_broken"]):
		m["lances_broken_b"] = int(m["lances_broken_b"]) + 1
		cb["lances_broken"] = int(cb["lances_broken"]) + 1
		t["total_lances_broken"] = int(t["total_lances_broken"]) + 1

	var a_unhorsed := bool(hit_b["defender_unhorsed"])
	var b_unhorsed := bool(hit_a["defender_unhorsed"])
	if b_unhorsed and not a_unhorsed:
		m["unhorsed_seed"] = sb
		m["winner_seed"] = sa
		m["status"] = "completed"
		ca["unhorsings_scored"] = int(ca["unhorsings_scored"]) + 1
		cb["eliminated"] = true
		t["total_unhorsings"] = int(t["total_unhorsings"]) + 1
	elif a_unhorsed and not b_unhorsed:
		m["unhorsed_seed"] = sa
		m["winner_seed"] = sb
		m["status"] = "completed"
		cb["unhorsings_scored"] = int(cb["unhorsings_scored"]) + 1
		ca["eliminated"] = true
		t["total_unhorsings"] = int(t["total_unhorsings"]) + 1
	elif a_unhorsed and b_unhorsed:
		# Dramatic double-unhorsing! Higher impact score stays champion of the tilt!
		t["total_unhorsings"] = int(t["total_unhorsings"]) + 2
		var a_wins := int(hit_a["impact_force"]) >= int(hit_b["impact_force"])
		m["unhorsed_seed"] = sb if a_wins else sa
		m["winner_seed"] = sa if a_wins else sb
		m["status"] = "completed"
		if a_wins:
			ca["unhorsings_scored"] = int(ca["unhorsings_scored"]) + 1
			cb["eliminated"] = true
		else:
			cb["unhorsings_scored"] = int(cb["unhorsings_scored"]) + 1
			ca["eliminated"] = true
	elif pass_num >= 3:
		# Standard 3-pass bout (sudden death up to pass 5 if points tied!)
		var pa := int(m["points_a"])
		var pb := int(m["points_b"])
		if pa != pb or pass_num >= 5:
			var a_wins := (pa > pb) or (pa == pb and int(m["lances_broken_a"]) > int(m["lances_broken_b"])) \
				or (pa == pb and int(m["lances_broken_a"]) == int(m["lances_broken_b"]) and int(hit_a["impact_force"]) >= int(hit_b["impact_force"]))
			m["winner_seed"] = sa if a_wins else sb
			m["status"] = "completed"
			if a_wins:
				cb["eliminated"] = true
			else:
				ca["eliminated"] = true

	var rec := {
		"pass_num": pass_num,
		"stance_a": stance_a,
		"aim_a": aim_a,
		"stance_b": stance_b,
		"aim_b": aim_b,
		"hit_a": hit_a,
		"hit_b": hit_b,
		"points_a_total": int(m["points_a"]),
		"points_b_total": int(m["points_b"]),
		"match_completed": String(m["status"]) == "completed",
		"winner_seed": int(m["winner_seed"]),
	}
	(m["passes"] as Array).append(rec)
	return rec


func _evaluate_rider_strike(
	tid: int,
	atk: Dictionary,
	def: Dictionary,
	atk_stance: String,
	atk_aim: String,
	def_stance: String,
	key: int,
	n_salt: int
) -> Dictionary:
	var sm: Dictionary = STANCE_MODS[atk_stance]
	var am: Dictionary = AIM_MODS[atk_aim]
	var dsm: Dictionary = STANCE_MODS[def_stance]

	var closing_dmps := maxi(75, int(atk["charge_dmps"]) + int(sm["speed_bonus_dmps"]))
	var roll_hit := RealmRng.draw_int_range(world_seed, tid ^ int(atk["person_id"]), RealmRng.STREAM_POL_BATTLE, key, n_salt, 1, 100)
	var hit_chance := clampi(44 + (int(atk["lance_skill"]) / 3) + int(sm["accuracy_mod"]) + int(am["accuracy_mod"]), 20, 95)
	var connected := roll_hit <= hit_chance

	var impact_force := 0
	var lance_broken := false
	var defender_unhorsed := false
	var points := 0

	if connected:
		var roll_imp := RealmRng.draw_int_range(world_seed, tid ^ int(atk["person_id"]), RealmRng.STREAM_POL_BATTLE, key, n_salt + 1, -10, 14)
		impact_force = (closing_dmps / 2) + (int(atk["lance_skill"]) / 3) + int(sm["impact_mod"]) + int(am["unhorse_mod"]) + roll_imp
		var break_roll := RealmRng.draw_int_range(world_seed, tid ^ int(atk["person_id"]), RealmRng.STREAM_POL_BATTLE, key, n_salt + 2, 1, 100)
		var break_chance := clampi(32 + (closing_dmps - 100) / 2 + int(am["break_mod"]), 15, 90)
		lance_broken = break_roll <= break_chance

		var def_seat := int(def["seat_stability"]) + (int(def["riding_skill"]) / 4) + int(dsm["stability_mod"])
		var unhorse_roll := RealmRng.draw_int_range(world_seed, tid ^ int(def["person_id"]), RealmRng.STREAM_POL_BATTLE, key, n_salt + 3, 1, 100)
		var unhorse_margin := impact_force - def_seat
		var unhorse_chance := clampi(12 + (unhorse_margin / 2) + (8 if lance_broken else 0), 4, 65)
		defender_unhorsed = unhorse_roll <= unhorse_chance

		if defender_unhorsed:
			points = 5
		elif lance_broken:
			points = int(am["points_on_break"])
		else:
			points = 1

	return {
		"connected": connected,
		"closing_dmps": closing_dmps,
		"impact_force": impact_force,
		"lance_broken": lance_broken,
		"defender_unhorsed": defender_unhorsed,
		"points": points,
	}


func _advance_round_if_ready(t: Dictionary, finish_npc_matches: bool, ledger: ItemLedger) -> Dictionary:
	var r_idx := int(t["current_round"])
	var round_matches: Array = (t["rounds"] as Array)[r_idx]
	var comps: Array = t["competitors"]

	if finish_npc_matches:
		for m_v in round_matches:
			var md: Dictionary = m_v
			if String(md["status"]) == "completed":
				continue
			var sa := int(md["seed_a"])
			var sb := int(md["seed_b"])
			if int((comps[sa] as Dictionary)["player_slot"]) < 0 and int((comps[sb] as Dictionary)["player_slot"]) < 0:
				while String(md["status"]) != "completed":
					var pn := (md["passes"] as Array).size()
					_resolve_single_tilt_pass(
						t, md,
						_pick_npc_stance(int(t["tournament_id"]), sa, r_idx, pn),
						_pick_npc_aim(int(t["tournament_id"]), sa, r_idx, pn),
						_pick_npc_stance(int(t["tournament_id"]), sb, r_idx, pn),
						_pick_npc_aim(int(t["tournament_id"]), sb, r_idx, pn)
					)

	# Check whether EVERY match in this round is completed
	for m_v in round_matches:
		if String((m_v as Dictionary)["status"]) != "completed":
			return {}

	if r_idx < 2:
		var next_r := r_idx + 1
		var next_matches: Array = (t["rounds"] as Array)[next_r]
		for mi in next_matches.size():
			var nm: Dictionary = next_matches[mi]
			nm["seed_a"] = int((round_matches[mi * 2] as Dictionary)["winner_seed"])
			nm["seed_b"] = int((round_matches[mi * 2 + 1] as Dictionary)["winner_seed"])
		t["current_round"] = next_r
		return {}

	# Round 2 (Grand Final) completed -> Crown the Champion atomically!
	var fin_m: Dictionary = round_matches[0]
	var champ_seed := int(fin_m["winner_seed"])
	return _crown_tournament_champion(t, champ_seed, ledger)


func _crown_tournament_champion(t: Dictionary, champ_seed: int, ledger: ItemLedger) -> Dictionary:
	if bool(t["purse_paid_out"]):
		return {}
	var comps: Array = t["competitors"]
	var champ: Dictionary = comps[champ_seed]
	var champ_slot := int(champ["player_slot"])
	var champ_name := String(champ["name"])
	var champ_arms: Dictionary = (champ["arms"] as Dictionary).duplicate(true)
	var purse_cp := int(t["escrow_purse_cp"])

	# Atomic escrow release (prevents double-payout & maintains strict coin conservation!)
	t["escrow_purse_cp"] = 0
	t["purse_paid_out"] = true
	t["status"] = "completed"
	t["champion_seed"] = champ_seed
	t["champion_name"] = champ_name
	t["champion_slot"] = champ_slot
	t["champion_arms"] = champ_arms

	var trophy_name := "Gilded Crowned Tourney Helm of %s (Year %d)" % [String(t["settlement_name"]), int(t["year"])]
	var trophy_item_id := 0

	if champ_slot >= 0 and slots.has(champ_slot):
		var sl: Dictionary = slots[champ_slot]
		sl["coin_cp"] = int(sl["coin_cp"]) + purse_cp
		sl["purses_won_cp"] = int(sl["purses_won_cp"]) + purse_cp
		sl["tourney_wins"] = int(sl["tourney_wins"]) + 1
		sl["renown"] = int(sl["renown"]) + 45

		# Mint a promoted `$i64` named tournament trophy crowned helm directly into ItemLedger!
		if ledger != null and ledger.is_slot_active(champ_slot):
			var ldst: Dictionary = ledger.slot_state(champ_slot)
			trophy_item_id = ledger._alloc_item_id(champ_slot)
			var trophy_row := {
				"display_name": trophy_name,
				"material": "gilded_steel",
				"base": "armour.crowned_helm",
				"band": "masterwork",
				"value_cp": maxi(250, purse_cp),
				"blazon": String(champ_arms.get("blazon", "")),
				"tournament_title": String(t["title"]),
				"lances_broken": int(champ["lances_broken"]),
				"unhorsings": int(champ["unhorsings_scored"]),
			}
			var item := ItemModel.create_loot_unique(trophy_item_id, "tourney_crowned_helm", trophy_row, {
				"world_seed": world_seed,
				"maker_id": int(t["settlement_id"]),
				"maker_name": "Royal Armourers of %s" % String(t["settlement_name"]),
				"origin_settlement": String(t["settlement_name"]),
				"display_name": trophy_name,
				"weight_kg": 2.4,
				"volume_l": 3.2,
				"year": maxi(1, current_year),
				"tick": maxi(current_tick, ledger.current_tick),
				"owner_of_record": int(sl["person_id"]),
				"holder_id": int(sl["person_id"]),
				"looter_name": champ_name,
				"found_place": String(t["title"]),
			})
			item.promote(
				"tourney_champion",
				maxi(current_tick, ledger.current_tick),
				maxi(1, current_year),
				int(sl["person_id"]),
				champ_name,
				String(t["settlement_name"])
			)
			item.record_event(
				"named",
				maxi(current_tick, ledger.current_tick),
				maxi(1, current_year),
				int(sl["person_id"]),
				champ_name,
				String(t["settlement_name"]),
				"Won %s bearing arms \"%s\" (%d lances broken)" % [
					String(t["title"]), String(champ_arms.get("blazon", "")), int(champ["lances_broken"])
				]
			)
			(ldst["items"] as Dictionary)[trophy_item_id] = item
			ldst["coin"] = int(ldst["coin"]) + purse_cp
			ledger._track_promotion(ldst, trophy_item_id)
			ledger._recompute_encumbrance(ldst)
			(sl["trophy_item_ids"] as Array).append(trophy_item_id)

	t["trophy_item_id"] = trophy_item_id
	t["trophy_name"] = trophy_name

	var victory_rec := {
		"tournament_id": int(t["tournament_id"]),
		"title": String(t["title"]),
		"settlement_id": int(t["settlement_id"]),
		"settlement_name": String(t["settlement_name"]),
		"year": int(t["year"]),
		"champion_name": champ_name,
		"champion_slot": champ_slot,
		"champion_blazon": String(champ_arms.get("blazon", "")),
		"purse_cp": purse_cp,
		"trophy_item_id": trophy_item_id,
		"trophy_name": trophy_name,
		"lances_broken": int(champ["lances_broken"]),
		"unhorsings": int(champ["unhorsings_scored"]),
	}
	tourney_victories.append(victory_rec)

	# Broadcast NoticeFeed tournament champion fame proclamation (immediate toast + town notice board)!
	var fame_msg := "Hail %s, Champion of the %s! Purse %d cp & \"%s\" awarded beneath arms: %s." % [
		champ_name, String(t["title"]), purse_cp, trophy_name, String(champ_arms.get("blazon", ""))
	]
	_surface_notice_all_slots("event.Duel", int(t["settlement_id"]), 0.94, fame_msg, champ_slot >= 0)
	_surface_notice_all_slots("event.OfficeGranted", int(t["settlement_id"]), 0.90, fame_msg, champ_slot >= 0)

	return {
		"champion_name": champ_name,
		"champion_slot": champ_slot,
		"purse_awarded_cp": purse_cp,
		"trophy_item_id": trophy_item_id,
		"trophy_name": trophy_name,
	}


# ===================================================================== 3. Tavern Dice Wager Engine (Knucklebones & Crown-and-Anchor)

## Provably fair `RealmRng`-seeded tavern dice engine supporting `knucklebones` (2d6 high/low/seven/duel)
## and `crown_and_anchor` (3d6 6-symbol tavern board) with house bankroll guard, strict 2-player isolation,
## and `DisguiseSim`/perception loaded-dice anti-cheat scandal & fine!
func place_dice_wager(
	player_slot: int,
	wager_cp: int,
	game_mode: String,
	bet_choice: String,
	args: Dictionary = {}
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if wager_cp <= 0:
		return {"ok": false, "error": "non_positive_wager"}
	if wager_cp > max_wager_cp:
		return {"ok": false, "error": "wager_exceeds_table_limit"}

	var mode := game_mode.strip_edges().to_lower()
	var bet := bet_choice.strip_edges().to_lower()
	if not (mode in VALID_DICE_MODES):
		return {"ok": false, "error": "unknown_dice_game_mode"}
	if mode == "knucklebones" and not (bet in KNUCKLEBONES_BETS):
		return {"ok": false, "error": "invalid_knucklebones_bet"}
	if mode == "crown_and_anchor" and not (bet in CROWN_ANCHOR_FACES):
		return {"ok": false, "error": "invalid_crown_and_anchor_bet"}

	# Hard rejection of explicit forced-roll / forced-outcome tampering!
	if args.has("forced_roll") or args.has("forced_outcome") or bool(args.get("rigged", false)):
		return {"ok": false, "error": "rigged_dice_rejected"}

	var sl: Dictionary = slots[player_slot]
	if wager_cp > int(sl["coin_cp"]):
		return {"ok": false, "error": "insufficient_coin"}

	var max_mult := 4 if (mode == "knucklebones" and bet == "seven") else (3 if mode == "crown_and_anchor" else 1)
	if wager_cp * max_mult > house_bankroll_cp:
		return {"ok": false, "error": "house_cannot_cover_payout"}

	var round_id := int(args.get("round_id", next_dice_seq))
	if round_id <= 0:
		return {"ok": false, "error": "invalid_round_id"}
	var used: Dictionary = sl["dice_rounds_used"]
	var rkey := str(round_id)
	if used.has(rkey):
		return {"ok": false, "error": "duplicate_round_replay"}
	next_dice_seq = maxi(next_dice_seq + 1, round_id + 1)

	var settlement_id := int(args.get("settlement_id", 1001))

	# ---- Anti-Cheat Loaded-Dice Detection (`DisguiseSim` / Tavern Vigilance Perception Catch!) ----
	if bool(args.get("loaded_dice", false)) or String(args.get("cheat_mode", "")) == "loaded_dice":
		return _resolve_loaded_dice_scandal(player_slot, wager_cp, mode, bet, round_id, settlement_id, args)

	# ---- Provably Fair RealmRng Dice Roll ----
	var eid := RealmRng.hash_string("fest_dice:%d:%s:%s" % [player_slot, mode, bet])
	var dice: Array[int] = []
	var house_dice: Array[int] = []
	var outcome := "loss"
	var net_cp := -wager_cp
	var detail := ""

	if mode == "knucklebones":
		var d1 := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 0, 1, 6)
		var d2 := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 1, 1, 6)
		var h1 := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 2, 1, 6)
		var h2 := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, 3, 1, 6)
		dice = [d1, d2]
		house_dice = [h1, h2]
		var total := d1 + d2
		var htotal := h1 + h2
		match bet:
			"high":
				if total >= 8:
					outcome = "win"
					net_cp = wager_cp
			"low":
				if total <= 6:
					outcome = "win"
					net_cp = wager_cp
			"seven":
				if total == 7:
					outcome = "win"
					net_cp = wager_cp * 4
			"duel":
				if total > htotal:
					outcome = "win"
					net_cp = wager_cp
				elif total == htotal:
					outcome = "push"
					net_cp = 0
		detail = "2d6=%d vs House=%d (%s)" % [total, htotal, bet]
	else:
		# Classic 3-die Crown-and-Anchor tavern board
		var faces_rolled: Array[String] = []
		var matches := 0
		for di in 3:
			var f_idx := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_PLR_GAMBLE, round_id, di, 0, CROWN_ANCHOR_FACES.size() - 1)
			dice.append(f_idx + 1)
			var fname: String = CROWN_ANCHOR_FACES[f_idx]
			faces_rolled.append(fname)
			if fname == bet:
				matches += 1
		if matches > 0:
			outcome = "win"
			net_cp = wager_cp * matches
		detail = "[%s] (%d match%s on %s)" % [", ".join(faces_rolled), matches, "" if matches == 1 else "es", bet]

	# Strict coin conservation between player slot & house bankroll!
	used[rkey] = true
	sl["coin_cp"] = int(sl["coin_cp"]) + net_cp
	house_bankroll_cp -= net_cp
	sl["dice_net_cp"] = int(sl["dice_net_cp"]) + net_cp
	sl["command_seq"] = int(sl["command_seq"]) + 1
	if outcome == "win":
		sl["dice_wins"] = int(sl["dice_wins"]) + 1
	elif outcome == "push":
		sl["dice_pushes"] = int(sl["dice_pushes"]) + 1
	else:
		sl["dice_losses"] = int(sl["dice_losses"]) + 1

	var proof := RealmRng.hash_variant({
		"seed": world_seed,
		"slot": player_slot,
		"round_id": round_id,
		"mode": mode,
		"bet": bet,
		"dice": dice,
		"house_dice": house_dice,
		"net_cp": net_cp,
	})
	var rec := {
		"round_id": round_id,
		"player_slot": player_slot,
		"game_mode": mode,
		"bet_choice": bet,
		"wager_cp": wager_cp,
		"dice": dice,
		"house_dice": house_dice,
		"outcome": outcome,
		"net_cp": net_cp,
		"detail": detail,
		"coin_after_cp": int(sl["coin_cp"]),
		"house_after_cp": house_bankroll_cp,
		"fairness_proof": proof.substr(0, 16),
		"tick": current_tick,
	}
	var ledger_arr: Array = sl["dice_ledger"]
	ledger_arr.append(rec)
	if ledger_arr.size() > 64:
		ledger_arr.pop_front()

	command_history.append({
		"op": "festival_dice_wager",
		"player_slot": player_slot,
		"round_id": round_id,
		"game_mode": mode,
		"bet_choice": bet,
		"wager_cp": wager_cp,
		"outcome": outcome,
		"net_cp": net_cp,
		"tick": current_tick,
	})
	return {"ok": true, "round": rec.duplicate(true)}


func _resolve_loaded_dice_scandal(
	player_slot: int,
	wager_cp: int,
	mode: String,
	bet: String,
	round_id: int,
	settlement_id: int,
	args: Dictionary
) -> Dictionary:
	var sl: Dictionary = slots[player_slot]
	var keeper_vigilance := clampi(int(args.get("tavern_vigilance", 78)), 25, 100)
	var disguise_mitigation := 0
	var disguise_pierced := false

	# Integrate directly with DisguiseSim when attached!
	if disguise_sim != null:
		var rec_res := disguise_sim.evaluate_recognition(player_slot, {
			"npc_id": 7701,
			"role": "innkeeper",
			"faction": "tavern_guild",
			"rank": 2,
			"distance_m": 2.0,
			"familiarity": 0.45,
			"is_eyewitness": true,
			"spoke_to_npc": true,
			"light_level": 0.9,
			"settlement_id": settlement_id,
		}, current_tick)
		if bool(rec_res.get("ok", false)):
			var d_cur := disguise_sim.get_disguise(player_slot)
			if bool(d_cur.get("active", false)) and not bool(rec_res.get("recognized", true)):
				disguise_mitigation = int(round(float(d_cur.get("integrity", 0.0)) * 18.0))
			else:
				disguise_pierced = true

	var eid := RealmRng.hash_string("loaded_dice_check:%d:%d" % [player_slot, round_id])
	var perception_roll := RealmRng.draw_int_range(world_seed, eid, RealmRng.STREAM_PPL_WITNESS, round_id, 0, 1, 100)
	var catch_score := keeper_vigilance - disguise_mitigation + (15 if disguise_pierced else 0)
	var caught := (perception_roll <= clampi(catch_score + 20, 60, 100)) or bool(args.get("force_witness", true))

	# Loaded dice are NEVER allowed to score a rigged win!
	if not caught:
		return {"ok": false, "error": "loaded_dice_rejected", "caught": false}

	# Caught red-handed with weighted bones -> confiscate stake, levy fine, mark DisguiseSim wanted & emit NoticeFeed scandal!
	var fine_cp := maxi(40, wager_cp * 2)
	var total_due := wager_cp + fine_cp
	var avail := int(sl["coin_cp"])
	var paid_cp := mini(avail, total_due)
	var unpaid_fine := total_due - paid_cp

	(sl["dice_rounds_used"] as Dictionary)[str(round_id)] = true
	sl["coin_cp"] = avail - paid_cp
	sl["fines_owed_cp"] = int(sl["fines_owed_cp"]) + unpaid_fine
	sl["scandal_count"] = int(sl["scandal_count"]) + 1
	sl["renown"] = maxi(0, int(sl["renown"]) - 18)
	sl["dice_net_cp"] = int(sl["dice_net_cp"]) - paid_cp
	sl["command_seq"] = int(sl["command_seq"]) + 1
	house_bankroll_cp += paid_cp

	if disguise_sim != null:
		var prev_w := disguise_sim.get_wanted_profile(player_slot)
		disguise_sim.set_wanted_profile(
			player_slot,
			true,
			int(prev_w.get("bounty_cp", 0)) + fine_cp,
			-1.0,
			int(prev_w.get("contraband_count", 0)) + 1,
			[7701],
			settlement_id,
			current_tick
		)

	var scandal_msg := "Tavern scandal! %s caught palming loaded %s dice — %d cp stake seized & %d cp fine levied by the watch." % [
		String(sl["name"]), mode, wager_cp, fine_cp
	]
	var scandal_rec := {
		"round_id": round_id,
		"player_slot": player_slot,
		"player_name": String(sl["name"]),
		"game_mode": mode,
		"bet_choice": bet,
		"seized_wager_cp": wager_cp,
		"fine_cp": fine_cp,
		"paid_cp": paid_cp,
		"unpaid_fine_cp": unpaid_fine,
		"disguise_pierced": disguise_pierced,
		"settlement_id": settlement_id,
		"message": scandal_msg,
		"tick": current_tick,
	}
	dice_scandals.append(scandal_rec)

	if notice_feed != null and notice_feed.has_slot(player_slot):
		var ctx := _make_notice_ctx(player_slot, settlement_id, 0.92, scandal_msg, true)
		ctx["acted_on"] = true
		ctx["caught"] = true
		notice_feed.push_deed(player_slot, "Accuse", ctx)
		notice_feed.push_event(player_slot, "BountyPosted", _make_notice_ctx(
			player_slot, settlement_id, 0.85,
			"Tavern watch notice: %s fined %d cp for loaded dice at the tables." % [String(sl["name"]), fine_cp],
			true
		))

	command_history.append({
		"op": "festival_dice_wager",
		"player_slot": player_slot,
		"round_id": round_id,
		"game_mode": mode,
		"bet_choice": bet,
		"wager_cp": wager_cp,
		"outcome": "caught_cheating",
		"fine_cp": fine_cp,
		"tick": current_tick,
	})
	return {
		"ok": false,
		"error": "loaded_dice_caught",
		"caught": true,
		"scandal": scandal_rec.duplicate(true),
	}


# ===================================================================== 4. Chronicle-Driven Bardic Ballads

## Extracts real wars, heroes, settlements, and monster/threat perils from a live C++ `Chronicle`
## into pure deterministic integer/string lore buckets powering dynamic medieval Bardic Ballads!
func ingest_chronicle_lore(chronicle: Object) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	var w_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if w_year > 0:
		current_year = w_year

	var setls_out: Array[Dictionary] = []
	var setl_names := {}
	if chronicle.has_method(&"get_settlements"):
		var raw_s: Variant = chronicle.call(&"get_settlements")
		if raw_s is Array:
			var sorted_s: Array[Dictionary] = []
			for sv in (raw_s as Array):
				if sv is Dictionary:
					sorted_s.append(sv as Dictionary)
			sorted_s.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
			for sd: Dictionary in sorted_s:
				var sid := int(sd.get("id", 0))
				var sname := String(sd.get("name", "")).strip_edges()
				if sid != 0 and sname != "":
					setl_names[sid] = sname
					setls_out.append({"id": sid, "name": sname, "owner": int(sd.get("owner", 0))})

	var realms_by_id := {}
	var wars_out: Array[Dictionary] = []
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			var sorted_r: Array[Dictionary] = []
			for rv in (raw_r as Array):
				if rv is Dictionary:
					sorted_r.append(rv as Dictionary)
			sorted_r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
			for rd: Dictionary in sorted_r:
				var rid := int(rd.get("id", 0))
				var rname := String(rd.get("name", "")).strip_edges()
				var leader := String(rd.get("leader_name", "")).strip_edges()
				if rid != 0 and rname != "":
					realms_by_id[rid] = {"id": rid, "name": rname, "leader": leader}
					if int(rd.get("wars", 0)) > 0:
						wars_out.append({
							"realm_name": rname,
							"leader_name": leader,
							"summary": "War banners of %s" % rname,
						})

	var heroes_out: Array[Dictionary] = []
	if chronicle.has_method(&"get_notables"):
		var raw_n: Variant = chronicle.call(&"get_notables", 64)
		if raw_n is Array:
			var sorted_n: Array[Dictionary] = []
			for nv in (raw_n as Array):
				if nv is Dictionary:
					sorted_n.append(nv as Dictionary)
			sorted_n.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))
			for nd: Dictionary in sorted_n:
				var pname := String(nd.get("name", "")).strip_edges()
				if pname == "":
					continue
				var res_id := int(nd.get("residence", 0))
				heroes_out.append({
					"id": int(nd.get("id", 0)),
					"name": pname,
					"role": String(nd.get("role", "notable")),
					"settlement": String(setl_names.get(res_id, setls_out[0]["name"] if not setls_out.is_empty() else "Harrow Ford")),
				})
				if heroes_out.size() >= 16:
					break

	var monsters_out: Array[Dictionary] = []
	if chronicle.has_method(&"events_since"):
		var evs_v: Variant = chronicle.call(&"events_since", 0, 0.0, false)
		if evs_v is Array:
			for ev_v in (evs_v as Array):
				if not (ev_v is Dictionary):
					continue
				var ev: Dictionary = ev_v
				var txt := String(ev.get("text", "")).strip_edges()
				var low := txt.to_lower()
				var place_id := int(ev.get("place", 0))
				var place_name := String(setl_names.get(place_id, ""))
				if ("war" in low or "battle" in low or "capture" in low or "sacked" in low or "rout" in low) and wars_out.size() < 12:
					wars_out.append({
						"realm_name": place_name if place_name != "" else (realms_by_id.values()[0]["name"] if not realms_by_id.is_empty() else "the Marchlands"),
						"leader_name": heroes_out[0]["name"] if not heroes_out.is_empty() else "the Bannerlord",
						"summary": ChronicleFormat.collapse_spaces(txt).substr(0, 72),
					})
				if ("monster" in low or "beast" in low or "lair" in low or "goblin" in low or "threat" in low or "cleared" in low or "dragon" in low or "wolf" in low or "raider" in low) and monsters_out.size() < 12:
					var foe := "the shadow-fen beast"
					if "goblin" in low:
						foe = "the Goblin Warren raiders"
					elif "wolf" in low or "wolves" in low:
						foe = "the winter dire-pack"
					elif "dragon" in low or "wyrm" in low:
						foe = "the cinder-scaled wyrm"
					elif "lair" in low or "threat" in low or "cleared" in low:
						foe = "the barrow-lair terror"
					monsters_out.append({
						"foe": foe,
						"place": place_name if place_name != "" else (setls_out[0]["name"] if not setls_out.is_empty() else "the Old Barrow"),
						"summary": ChronicleFormat.collapse_spaces(txt).substr(0, 72),
					})

	# Ensure war & monster lore buckets always anchor cleanly onto real Chronicle realms/settlements!
	if wars_out.is_empty() and not realms_by_id.is_empty():
		var rkeys := _sorted_int_keys(realms_by_id)
		var r0: Dictionary = realms_by_id[rkeys[0]]
		var r1: Dictionary = realms_by_id[rkeys[mini(1, rkeys.size() - 1)]]
		wars_out.append({
			"realm_name": String(r0["name"]),
			"rival_name": String(r1["name"]),
			"leader_name": String(r0["leader"]),
			"summary": "Border steel between %s and %s" % [String(r0["name"]), String(r1["name"])],
		})
	if monsters_out.is_empty() and not setls_out.is_empty():
		var s0: Dictionary = setls_out[0]
		monsters_out.append({
			"foe": "the fen-stalking wyvern",
			"place": String(s0["name"]),
			"summary": "The beast driven from the hills of %s" % String(s0["name"]),
		})

	chronicle_lore = {
		"chronicle_bound": true,
		"world_year": current_year,
		"settlements": setls_out,
		"wars": wars_out,
		"heroes": heroes_out,
		"monsters": monsters_out,
	}
	return {
		"ok": true,
		"settlements": setls_out.size(),
		"wars": wars_out.size(),
		"heroes": heroes_out.size(),
		"monsters": monsters_out.size(),
	}


## Commissions a 4-stanza medieval rhyming Bardic Ballad dynamically referencing REAL `Chronicle`
## wars, heroes, settlements, slain monsters, and player tournament victories!
func commission_ballad(
	player_slot: int,
	subject_kind: String = "grand_chronicle",
	args: Dictionary = {},
	chronicle: Object = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	var subj := subject_kind.strip_edges().to_lower()
	if not (subj in VALID_BALLAD_SUBJECTS):
		return {"ok": false, "error": "unknown_ballad_subject"}

	var sl: Dictionary = slots[player_slot]
	var fee := maxi(0, int(args.get("fee_cp", ballad_fee_cp)))
	if int(sl["coin_cp"]) < fee:
		return {"ok": false, "error": "insufficient_coin_for_ballad"}

	if chronicle != null:
		ingest_chronicle_lore(chronicle)

	var settlement_id := int(args.get("settlement_id", 1001))
	var setls: Array = chronicle_lore.get("settlements", [])
	var wars: Array = chronicle_lore.get("wars", [])
	var heroes: Array = chronicle_lore.get("heroes", [])
	var monsters: Array = chronicle_lore.get("monsters", [])

	var bid := _alloc_ballad_id(player_slot, settlement_id)
	var pick_s := func(arr: Array, salt: int) -> Dictionary:
		if arr.is_empty():
			return {}
		var idx := RealmRng.draw_int_range(world_seed, bid, RealmRng.STREAM_CNT_TEXT, current_tick, salt, 0, arr.size() - 1)
		return arr[idx] as Dictionary

	var setl_d: Dictionary = pick_s.call(setls, 1)
	var war_d: Dictionary = pick_s.call(wars, 2)
	var hero_d: Dictionary = pick_s.call(heroes, 3)
	var mon_d: Dictionary = pick_s.call(monsters, 4)

	var town_name := String(args.get("settlement_name", setl_d.get("name", "Harrow Ford"))).strip_edges()
	var war_realm := String(war_d.get("realm_name", town_name)).strip_edges()
	var hero_name := String(hero_d.get("name", String(sl["name"]))).strip_edges()
	var hero_home := String(hero_d.get("settlement", town_name)).strip_edges()
	var monster_foe := String(mon_d.get("foe", "the barrow-lair wyrm")).strip_edges()
	var monster_place := String(mon_d.get("place", town_name)).strip_edges()

	# Pull real tournament victory if one has been crowned!
	var has_tourney := not tourney_victories.is_empty()
	var tv: Dictionary = tourney_victories[-1] if has_tourney else {}
	var champ_name := String(tv.get("champion_name", String(sl["name"])))
	var tourney_place := String(tv.get("settlement_name", town_name))
	var tourney_blazon := String(tv.get("champion_blazon", String((sl["arms"] as Dictionary).get("blazon", "Gules, a Lion Or"))))
	var trophy_title := String(tv.get("trophy_name", "Gilded Crowned Helm"))
	var lances_n := int(tv.get("lances_broken", 3))

	var fest_name := String(SEASONAL_FESTIVALS.get(current_season, SEASONAL_FESTIVALS["Summer"])["name"])
	var title := ""
	match subj:
		"war":
			title = "The Banners of %s" % war_realm
		"hero":
			title = "The Lay of %s of %s" % [hero_name, hero_home]
		"monster":
			title = "The Felling of %s" % monster_foe.capitalize()
		"tourney":
			title = "The Shattered Lances of %s" % champ_name
		_:
			title = "Ballad of %s & %s" % [town_name, champ_name]

	# 4 vibrant AABB rhyming medieval stanzas dynamically incorporating REAL Chronicle entities + Tourney glory!
	var s1 := [
		"Strike up the lute by %s's square, where %s lanterns gleam," % [town_name, fest_name],
		"And raise the cider cup on high to sing a living theme;",
		"In Year %d of chronicle lore, the minstrel strings ring clear," % current_year,
		"Of war and beast and shattered lance that all the realm shall hear!"
	]
	var s2 := [
		"When iron banners rose in wrath across %s's stone," % war_realm,
		"Bold %s of %s stood fast before the gilded throne;" % [hero_name, hero_home],
		"Through clash of steel and marching drum their steadfast oath held true,",
		"Till dawn broke gold above the walls and peace returned anew."
	]
	var s3 := [
		"From darkened wilds near %s came %s in the night," % [monster_place, monster_foe],
		"With roaring breath and rending claw to put the farms to flight;",
		"Yet blades were drawn beneath the moon until the terror fell,",
		"And quiet fell on shepherd hills where safe the villagers dwell."
	]
	var s4 := [
		"Now hail %s of the lists at %s's tilt of fame," % [champ_name, tourney_place],
		"Beneath \"%s\" the heralds cried their name;" % tourney_blazon,
		"With %d ash lances splintered wide, they claimed the royal crown," % maxi(1, lances_n),
		"And bore the %s through cheering streets of town!" % trophy_title
	]

	var stanzas: Array = [s1, s2, s3, s4]
	var refrain := "Hey nonny, pour the spiced wine bright — the Chronicle lives in song tonight!"
	var lines_flat: Array[String] = []
	for si in stanzas.size():
		for ln: String in (stanzas[si] as Array):
			lines_flat.append(ln)
		if si < stanzas.size() - 1:
			lines_flat.append("")
	lines_flat.append("— %s" % refrain)
	var full_text := "\n".join(lines_flat)

	var refs: Array[String] = []
	for candidate: String in [town_name, war_realm, hero_name, hero_home, monster_foe, monster_place, champ_name, tourney_place]:
		if candidate != "" and not (candidate in refs):
			refs.append(candidate)

	# Debit bard commission fee & award renown
	sl["coin_cp"] = int(sl["coin_cp"]) - fee
	sl["renown"] = int(sl["renown"]) + 6
	sl["ballads_commissioned"] = int(sl["ballads_commissioned"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var ballad := {
		"ballad_id": bid,
		"player_slot": player_slot,
		"commissioner_name": String(sl["name"]),
		"subject_kind": subj,
		"title": title,
		"season": current_season,
		"festival_name": fest_name,
		"year": current_year,
		"settlement_id": settlement_id,
		"settlement_name": town_name,
		"fee_cp": fee,
		"stanzas": stanzas,
		"refrain": refrain,
		"full_text": full_text,
		"referenced_entities": refs,
		"chronicle_bound": bool(chronicle_lore.get("chronicle_bound", false)),
		"includes_tourney_victory": has_tourney,
		"tick": current_tick,
	}
	ballads.append(ballad)

	_surface_notice_all_slots(
		"event.EraBegan",
		settlement_id,
		0.76,
		"A minstrel debuts \"%s\" in %s's square, singing of %s and %s." % [title, town_name, hero_name, champ_name],
		true
	)

	command_history.append({
		"op": "festival_commission_ballad",
		"player_slot": player_slot,
		"ballad_id": bid,
		"subject_kind": subj,
		"title": title,
		"fee_cp": fee,
		"tick": current_tick,
	})
	return {"ok": true, "ballad": ballad.duplicate(true)}


# ===================================================================== NoticeFeed Helpers

func _make_notice_ctx(
	player_slot: int,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> Dictionary:
	var eid := (15 << 56) | next_notice_seq
	next_notice_seq += 1
	return {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"in_settlement": true,
		"is_actor": player_caused,
		"witnessed": true,
		"acted_on": true,
		"tick": current_tick,
		"now_ms": (current_tick + next_notice_seq * 4) * 1000,
		"importance": importance,
		"player_caused": player_caused,
		"text": text,
	}


func _surface_notice_all_slots(
	event_kind: String,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> void:
	if notice_feed == null:
		return
	for sl: int in notice_feed.slot_ids():
		notice_feed.push_event(sl, event_kind, _make_notice_ctx(sl, settlement_id, importance, text, player_caused))


# ===================================================================== Deterministic Digest & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict!).
func export_state_dict(include_checksum := true) -> Dictionary:
	var fest_out := {}
	for sid: int in _sorted_int_keys(active_festivals):
		fest_out[str(sid)] = (active_festivals[sid] as Dictionary).duplicate(true)

	var trade_out := {}
	for sid: int in _sorted_int_keys(town_trade_bps):
		trade_out[str(sid)] = (town_trade_bps[sid] as Dictionary).duplicate(true)

	var tourney_out := {}
	for tid: int in _sorted_int_keys(tournaments):
		tourney_out[str(tid)] = (tournaments[tid] as Dictionary).duplicate(true)

	var slot_out := {}
	for sl: int in _sorted_int_keys(slots):
		slot_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_season": current_season,
		"house_bankroll_cp": house_bankroll_cp,
		"max_wager_cp": max_wager_cp,
		"ballad_fee_cp": ballad_fee_cp,
		"next_tourney_seq": next_tourney_seq,
		"next_ballad_seq": next_ballad_seq,
		"next_notice_seq": next_notice_seq,
		"next_dice_seq": next_dice_seq,
		"active_festivals": fest_out,
		"town_trade_bps": trade_out,
		"tournaments": tourney_out,
		"slots": slot_out,
		"festival_history": festival_history.duplicate(true),
		"tourney_victories": tourney_victories.duplicate(true),
		"dice_scandals": dice_scandals.duplicate(true),
		"ballads": ballads.duplicate(true),
		"chronicle_lore": chronicle_lore.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if not is_equal_approx(knob_culture_holiday_density, 1.0):
		body["knob_culture_holiday_density_bps"] = clampi(int(round(knob_culture_holiday_density * float(BPS_BASE))), 0, 20000)
	if not is_equal_approx(knob_culture_minor_observances, 1.0):
		body["knob_culture_minor_observances_bps"] = clampi(int(round(knob_culture_minor_observances * float(BPS_BASE))), 0, 20000)
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `FestivalTourneySim` state from `export_state_dict`, rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_festival_sim_format"}
	if int(d.get("schema_version", -1)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "checksum_mismatch"}

	world_seed = int(d.get("world_seed", 1))
	current_tick = int(d.get("current_tick", 1440))
	current_year = int(d.get("current_year", 1))
	current_season = String(d.get("current_season", "Spring"))
	house_bankroll_cp = int(d.get("house_bankroll_cp", DEFAULT_HOUSE_BANKROLL_CP))
	max_wager_cp = int(d.get("max_wager_cp", DEFAULT_MAX_WAGER_CP))
	ballad_fee_cp = int(d.get("ballad_fee_cp", DEFAULT_BALLAD_FEE_CP))
	knob_culture_holiday_density = clampf(float(int(d.get("knob_culture_holiday_density_bps", BPS_BASE))) / float(BPS_BASE), 0.0, 2.0)
	knob_culture_minor_observances = clampf(float(int(d.get("knob_culture_minor_observances_bps", BPS_BASE))) / float(BPS_BASE), 0.0, 2.0)
	next_tourney_seq = int(d.get("next_tourney_seq", 1))
	next_ballad_seq = int(d.get("next_ballad_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))
	next_dice_seq = int(d.get("next_dice_seq", 1))

	active_festivals.clear()
	var af_in: Dictionary = d.get("active_festivals", {})
	for fk: String in af_in.keys():
		var fd: Dictionary = (af_in[fk] as Dictionary).duplicate(true)
		active_festivals[int(fd["settlement_id"])] = fd

	town_trade_bps.clear()
	var tt_in: Dictionary = d.get("town_trade_bps", {})
	for tk: String in tt_in.keys():
		var td: Dictionary = (tt_in[tk] as Dictionary).duplicate(true)
		town_trade_bps[int(td["settlement_id"])] = td

	tournaments.clear()
	var t_in: Dictionary = d.get("tournaments", {})
	for tk: String in t_in.keys():
		var td: Dictionary = (t_in[tk] as Dictionary).duplicate(true)
		tournaments[int(td["tournament_id"])] = td

	slots.clear()
	var sl_in: Dictionary = d.get("slots", {})
	for sk: String in sl_in.keys():
		var sld: Dictionary = (sl_in[sk] as Dictionary).duplicate(true)
		slots[int(sld["player_slot"])] = sld

	festival_history.clear()
	for r in (d.get("festival_history", []) as Array):
		if r is Dictionary:
			festival_history.append((r as Dictionary).duplicate(true))
	tourney_victories.clear()
	for r in (d.get("tourney_victories", []) as Array):
		if r is Dictionary:
			tourney_victories.append((r as Dictionary).duplicate(true))
	dice_scandals.clear()
	for r in (d.get("dice_scandals", []) as Array):
		if r is Dictionary:
			dice_scandals.append((r as Dictionary).duplicate(true))
	ballads.clear()
	for r in (d.get("ballads", []) as Array):
		if r is Dictionary:
			ballads.append((r as Dictionary).duplicate(true))
	chronicle_lore = (d.get("chronicle_lore", {}) as Dictionary).duplicate(true)
	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs this `FestivalTourneySim` (and optional `ItemLedger`) into a canonical `SaveGame` Format-3 `.rlmsav`
## binary envelope (`KNOB`, `PSLT`, optional `LDGR`, `NOTB` section 255 + per-slot slices, `END_`, `$i64`, CRC-32).
func pack_format3_envelope(active_slots: Array = [0, 1], ledger: ItemLedger = null) -> Dictionary:
	var slots_clean: Array[int] = []
	for sv: Variant in active_slots:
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
		"game_build": "realmgdx-festivals",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "festival_tourney_sim_state",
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


## Unpacks & restores a `FestivalTourneySim` (and optional `ItemLedger`) from a `SaveGame` Format-3 `.rlmsav` envelope.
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

	var sim := FestivalTourneySim.new(1, 1440)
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
