class_name SaltworksFisherySim
extends RefCounted
## Pure Fixed-Point Integer Medieval Saltworks, Brine Panning, Smoke-Curing Fishhouses,
## Hanseatic Herring Guilds & Royal Salt Gabelle Engine natively inside
## `game/livelihoods/saltworks/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Coastal Saltern, Inland Wich & Hanseatic Fair Port Anchoring:
##       * Binds real Chronicle settlements into 3 medieval saltworks & fishery archetypes:
##         `coastal_saltern` (tidal solar evaporation pans), `wich_brine_town` (inland mineral
##         brine-spring boiling sheds), and `hanseatic_fair_port` (Hanseatic herring coopering
##         wharf & Royal Gabelle customs quay), reading real regional salt/fish price indices
##         and culture IDs via `HeraldryGenerator.culture_id_from_index`.
##   - Live `WeatherClimateSim` + C++ `MatterSim` Solar Panning vs Rainproof Iron Brine-Boiling:
##       * **Coastal Solar Salt Pans** (`solar_pan`) evaporate tidal brine cleanly under hot dry
##         summer sun at `0` firewood cost (`100%+` yield), whereas coastal rainstorms dilute open
##         pans (`brine_rain_diluted`, cutting yield `-85%` -> `1500 bp` remaining!).
##       * **Indoor Wood-Fired Iron Brine-Boiling Cauldrons** (`iron_boil_pan`, `>= 105°C` /
##         `>= 1050 dc` live C++ `MatterSim` with canonical `"brine"` boiling into `"steam"`!)
##         produce full pure white salt yields even during storms; unstoked cold pans (`< 105°C`)
##         are cleanly rejected with `brine_pan_below_boil_temp`.
##   - Live C++ `MatterSim` Alder Cold-Smoking vs Grease Fire & `FullNeedsDiseaseSim` Preservation:
##       * **Alder-Wood Cold-Smoking Fishhouses** (`45..70°C` / `450..700 dc` live `MatterSim`)
##         cure fresh herring & cod into **180-day shelf-life** preserved rations (`0%` spoilage
##         over 90-day winter sieges & wilderness expeditions!).
##       * **Over-Stoking (`>= 450°C` / `>= 4500 dc`)** ignites rendered fish oil (`"lamp_oil"` in
##         live `MatterSim`) -> **`smokehouse_grease_fire`** destroying the curing rack batch +
##         firing `NoticeFeed` `event.FireStarted` & `event.BuildingBurned` alerts!
##       * Eating unpreserved fresh fish stored `> 4 days` triggers live `FullNeedsDiseaseSim`
##         **`food_poisoning`** (`event.FeastSickness`), whereas 90-day salted herring casks &
##         smoked stockfish nourish cleanly with `0%` spoilage and winter cold-resistance buffs!
##   - Royal Salt Gabelle Tax Monopoly (`1500 bp`, `0 cp` drift!) vs `faux_saunier` Smuggling:
##       * Lawful salters remit exact `1500 bp` Crown Gabelle tax (`0 cp` conservation drift!),
##         mint promoted `$i64` `ItemLedger` **Hanseatic Crown Herring Casks** & **Pure White
##         Saltern Loaves**, and fulfill lucrative Hanseatic Herring Fair, `M8EconomySiege` Winter
##         Siege Garrison & Wilderness Expedition supply contracts!
##       * Evading the Gabelle (`faux_saunier` untaxed sea-salt smuggling) triggers Salt-Warden
##         inspection -> **`gabelle_smuggling_seized`** (`TrialSim` `"Smuggling"` crime + Crown
##         fine + contraband confiscation + `NoticeFeed` salt-tax riot & seizure alerts!).
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys, ZERO
## `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-saltworks-fishery/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Fixed-Point Evaporation, Shelf-Life Preservation & Royal Gabelle Constants (cp & bp)
const SOLAR_RAIN_DILUTION_PENALTY_BP := 8500   # Rainstorm cuts open solar pan yield by -85% (1500 bp left)!
const SOLAR_HEATWAVE_BONUS_BP := 12000         # Hot dry summer sun yields 120% with 0 fuel cost!
const CROWN_GABELLE_RATE_BP := 1500            # 15.00% Royal Salt Gabelle Monopoly Excise (0 cp drift!)
const GABELLE_SMUGGLE_FINE_CP := 280           # Salt-Warden fine on faux-saunier untaxed salt smuggling!

const FRESH_FISH_SHELF_DAYS := 4               # Unsalted fresh fish spoils past day 4 -> food_poisoning!
const CURED_FISH_SHELF_DAYS := 180             # Salted/cold-smoked herring & stockfish hold 0% spoilage 180d!
const WINTER_SIEGE_BENCHMARK_DAYS := 90        # 90-day winter siege / expedition ration endurance test

## Live C++ MatterSim Thermal Thresholds (deci-°C, 10 dc = 1.0°C)
const BRINE_BOIL_MIN_DC := 1050                # >= 105.0°C required for indoor iron brine-boiling pan!
const COLD_SMOKE_MIN_DC := 450                 # 45.0°C lower alder cold-smoking band
const COLD_SMOKE_MAX_DC := 700                 # 70.0°C upper alder cold-smoking band
const GREASE_FIRE_MIN_DC := 4500               # >= 450.0°C ignites rendered fish oil -> smokehouse_grease_fire!

## Unit Costs & Valuations (exact copper pence)
const BOIL_FIREWOOD_CP_PER_VAT := 6            # Wood fuel for indoor iron boiling pan (solar = 0!)
const ALDER_WOOD_CP_PER_BATCH := 8             # Split alder curing billets
const OAK_COOPERAGE_CP_PER_CASK := 12          # Cooper's oak cask staves & iron hoops
const HERRING_CASK_BASE_VALUE_CP := 240        # Crown-branded Hanseatic Herring Cask base value
const SALTERN_LOAF_BASE_VALUE_CP := 160        # Crown-branded Pure White Saltern Loaf base value
const HANSEATIC_FAIR_BONUS_BP := 13000         # 1.30x Hanseatic Herring Fair contract premium
const WINTER_SIEGE_BONUS_BP := 14500           # 1.45x Winter Siege garrison preservation premium
const EXPEDITION_BONUS_BP := 13500             # 1.35x Wilderness Expedition ration premium

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const SITE_ID_TAG := 0x61 << 56
const HARVEST_ID_TAG := 0x62 << 56
const SMOKE_BATCH_ID_TAG := 0x63 << 56
const CASK_ID_TAG := 0x64 << 56
const LOAF_ID_TAG := 0x65 << 56
const CONTRACT_ID_TAG := 0x66 << 56

## 5 Canonical Slot-Scoped CommandOps (registered via CommandOps.register; never edits command_ops.gd)
const SALTWORKS_COMMANDS := [
	[&"saltworks_harvest_salt",                     CommandOps.Route.SIM, ["site_id", "method", "brine_vats"]],
	[&"saltworks_smoke_cure_fish",                  CommandOps.Route.SIM, ["site_id", "fish_species", "fresh_fish_units", "alder_stoking_mode"]],
	[&"saltworks_package_and_pay_gabelle",          CommandOps.Route.SIM, ["site_id", "product_kind", "units", "declare_gabelle"]],
	[&"saltworks_consume_or_provision_rations",     CommandOps.Route.SIM, ["ration_kind", "storage_days", "servings"]],
	[&"saltworks_fulfill_hanseatic_or_siege_contract", CommandOps.Route.SIM, ["site_id", "contract_kind", "cask_units"]],
]

const FISH_SPECIES_SPECS := {
	"herring": {
		"id": "herring",
		"title": "Baltic Silver Herring",
		"cured_title": "Alder-Smoked Hanseatic Herring",
		"salt_per_unit": 2,
		"nutrition_pts": 48,
		"stamina_bonus_bps": 2000,
		"cold_resist_bps": 2400,
		"buff_hours": 10,
	},
	"cod": {
		"id": "cod",
		"title": "North-Sea Coastal Cod",
		"cured_title": "Golden Alder-Cured Stockfish",
		"salt_per_unit": 2,
		"nutrition_pts": 52,
		"stamina_bonus_bps": 2200,
		"cold_resist_bps": 2600,
		"buff_hours": 12,
	},
}

## Authoritative Pure-Integer Simulation State (ZERO floats!)
var world_seed: int = 7201
var current_tick: int = 1440
var current_year: int = 114
var current_day: int = 1

var next_site_seq: int = 1
var next_harvest_seq: int = 1
var next_smoke_seq: int = 1
var next_cask_seq: int = 1
var next_loaf_seq: int = 1
var next_contract_seq: int = 1
var next_event_seq: int = 1

var crown_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"site_count": 0,
}

var sites: Dictionary = {}                 # int ($i64) site_id -> Saltern / Wich / Hanseatic Port Dictionary
var site_order: Array[int] = []            # Ordered site IDs matching Chronicle settlements
var harvest_runs: Dictionary = {}          # int ($i64) harvest_id -> Salt Harvest Record (solar vs boiled)
var smoke_batches: Dictionary = {}         # int ($i64) batch_id -> Alder Smokehouse Run Record
var crown_casks: Dictionary = {}           # int ($i64) cask_id -> Crown-Branded Hanseatic Herring Cask Record
var saltern_loaves: Dictionary = {}        # int ($i64) loaf_id -> Crown-Branded Pure White Saltern Loaf Record
var contracts: Dictionary = {}             # int ($i64) contract_id -> Hanseatic Fair / Winter Siege / Expedition Record
var slots: Dictionary = {}                 # int player_slot -> Per-Slot Isolated Saltworks & Fishery State
var gabelle_docket: Array[Dictionary] = [] # Salt-Warden faux_saunier enforcement & riot docket
var hazard_log: Array[Dictionary] = []     # Rain dilution, smokehouse grease fire, spoiled-fish poisoning log
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var weather_sim: WeatherClimateSim = null
var needs_sim: FullNeedsDiseaseSim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var culinary_sim: CulinaryBrewingSim = null
var market_auction_sim: MarketAuctionSim = null
var m8_economy: M8EconomySiege = null


func _init(p_world_seed: int = 7201, p_tick: int = 1440, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in SALTWORKS_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


# ===================================================================== Live Cross-System Attachments

func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


func attach_needs_sim(sim: FullNeedsDiseaseSim) -> void:
	needs_sim = sim


func attach_trial_sim(sim: TrialSim) -> void:
	trial_sim = sim


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


func attach_item_ledger(ledger: ItemLedger) -> void:
	item_ledger = ledger


func attach_culinary_sim(sim: CulinaryBrewingSim) -> void:
	culinary_sim = sim


func attach_market_auction_sim(sim: MarketAuctionSim) -> void:
	market_auction_sim = sim


func attach_m8_economy(econ: M8EconomySiege) -> void:
	m8_economy = econ


# ===================================================================== Pure Integer Helpers & Lossless $i64 Allocators

static func is_valid_slot(player_slot: int) -> bool:
	return player_slot >= 0 and player_slot <= MAX_SLOT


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


func _alloc_id64(tag: int, ent: int, stream: int, seq: int) -> int:
	var mix := RealmRng.draw_u64(world_seed, ent, stream, seq, current_tick)
	return tag | (mix & 0x00FFFFFFFFFFFFFF)


func _alloc_site_id(settlement_id: int) -> int:
	var seq := next_site_seq
	next_site_seq += 1
	return _alloc_id64(SITE_ID_TAG, settlement_id ^ (seq * 4099), RealmRng.STREAM_WG_RESOURCES, seq)


func _alloc_harvest_id(slot_id: int, site_id: int) -> int:
	var seq := next_harvest_seq
	next_harvest_seq += 1
	return _alloc_id64(HARVEST_ID_TAG, site_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_smoke_batch_id(slot_id: int, site_id: int) -> int:
	var seq := next_smoke_seq
	next_smoke_seq += 1
	return _alloc_id64(SMOKE_BATCH_ID_TAG, site_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_FIRE_IGNITE, seq)


func _alloc_cask_id(slot_id: int, site_id: int) -> int:
	var seq := next_cask_seq
	next_cask_seq += 1
	return _alloc_id64(CASK_ID_TAG, site_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_TRADE, seq)


func _alloc_loaf_id(slot_id: int, site_id: int) -> int:
	var seq := next_loaf_seq
	next_loaf_seq += 1
	return _alloc_id64(LOAF_ID_TAG, site_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_contract_id(slot_id: int, site_id: int) -> int:
	var seq := next_contract_seq
	next_contract_seq += 1
	return _alloc_id64(CONTRACT_ID_TAG, site_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_POL_ADMIN, seq)


# ===================================================================== Player Slot Lifecycle & Exact Zero-Drift Accounting

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 3000,
	culture_id: String = "fjordfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Salter_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "fjordfolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"sea_salt_stock": 0,
		"boiled_salt_stock": 0,
		"fresh_herring_stock": 36,
		"fresh_cod_stock": 24,
		"cured_herring_stock": 0,
		"smoked_stockfish_stock": 0,
		"crown_herring_casks": 0,
		"saltern_loaves_count": 0,
		"crown_cask_ids": [],              # Array[int] ($i64)
		"saltern_loaf_ids": [],            # Array[int] ($i64)
		"contract_ids": [],                # Array[int] ($i64)
		"hanseatic_charter_standing": 100,
		"rain_diluted_incidents": 0,
		"grease_fire_incidents": 0,
		"smuggling_seizures": 0,
		"confiscated_units_total": 0,
		"food_poisoning_incidents": 0,
		"safe_rations_consumed": 0,
		"gabelle_tax_paid_cp": 0,
		"smuggling_fines_paid_cp": 0,
		"gabelle_bounty_owed_cp": 0,
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"vendor_spent_cp": 0,
		"command_seq": 0,
	}
	if notice_feed != null and NoticeFeed.is_valid_slot(player_slot) and not notice_feed.has_slot(player_slot):
		notice_feed.register_slot(player_slot)
	return {"ok": true, "player_slot": player_slot, "name": clean_name}


func is_slot_active(player_slot: int) -> bool:
	return slots.has(player_slot) and bool((slots[player_slot] as Dictionary).get("active", false))


func get_slot_state(player_slot: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	return (slots[player_slot] as Dictionary).duplicate(true)


func get_site(site_id: int) -> Dictionary:
	if not sites.has(site_id):
		return {}
	return (sites[site_id] as Dictionary).duplicate(true)


func get_site_by_index(index: int) -> Dictionary:
	if index < 0 or index >= site_order.size():
		return {}
	return get_site(site_order[index])


func list_site_ids() -> Array[int]:
	return site_order.duplicate()


## Verifies exact copper-pence conservation across ALL slots + Crown Gabelle Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current_coin := 0
	var sum_gross := 0
	var sum_gabelle := 0
	var sum_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current_coin += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_gabelle += int(st["gabelle_tax_paid_cp"])
		sum_fines += int(st["smuggling_fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current_coin + crown_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and (sum_gabelle + sum_fines) == crown_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current_coin,
		"crown_treasury_cp": crown_treasury_cp,
		"gabelle_tax_cp": sum_gabelle,
		"smuggling_fines_cp": sum_fines,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_needs: FullNeedsDiseaseSim = null,
	p_trial: TrialSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_weather, p_needs, p_trial)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_needs: FullNeedsDiseaseSim = null,
	p_trial: TrialSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_needs := p_needs if p_needs != null else needs_sim
	var eff_trial := p_trial if p_trial != null else trial_sim

	match op:
		&"saltworks_harvest_salt":
			return harvest_salt(
				player_slot,
				int(args["site_id"]),
				String(args["method"]),
				int(args["brine_vats"]),
				eff_weather,
				eff_ledger,
				bool(args.get("fire_stoked", true)),
				bool(args.get("run_live_matter", true))
			)
		&"saltworks_smoke_cure_fish":
			return smoke_cure_fish(
				player_slot,
				int(args["site_id"]),
				String(args["fish_species"]),
				int(args["fresh_fish_units"]),
				String(args["alder_stoking_mode"]),
				eff_ledger,
				bool(args.get("run_live_matter", true))
			)
		&"saltworks_package_and_pay_gabelle":
			return package_and_pay_gabelle(
				player_slot,
				int(args["site_id"]),
				String(args["product_kind"]),
				int(args["units"]),
				bool(args["declare_gabelle"]),
				eff_trial,
				eff_ledger
			)
		&"saltworks_consume_or_provision_rations":
			return consume_or_provision_rations(
				player_slot,
				String(args["ration_kind"]),
				int(args["storage_days"]),
				int(args["servings"]),
				eff_needs,
				int(args.get("settlement_id", 1))
			)
		&"saltworks_fulfill_hanseatic_or_siege_contract":
			return fulfill_hanseatic_or_siege_contract(
				player_slot,
				int(args["site_id"]),
				String(args["contract_kind"]),
				int(args["cask_units"]),
				eff_ledger
			)
		_:
			return {"ok": false, "error": "unknown_saltworks_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Coastal Salterns, Inland Wich Towns & Hanseatic Fair Ports

## Binds to a live C++ `Chronicle` world, indexing real coastal salterns, inland brine-spring
## `wich` towns, and Hanseatic herring fair ports with regional salt/fish price indices.
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, data_dir := "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	var raw_setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var sv_arr: Variant = chronicle.call(&"get_settlements")
		if sv_arr is Array:
			for sv in (sv_arr as Array):
				if sv is Dictionary:
					raw_setls.append(sv as Dictionary)
	if raw_setls.is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

	raw_setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := 0 if int(a.get("ruined", 0)) > 0 else 1
		var rb := 0 if int(b.get("ruined", 0)) > 0 else 1
		if ra != rb:
			return ra > rb
		var pa := int(a.get("population", 0))
		var pb := int(b.get("population", 0))
		if pa != pb:
			return pa > pb
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	var realms_by_id: Dictionary = {}
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	# Cycle deterministically across all 3 historical saltworks & fishery site archetypes
	var site_types: Array[String] = ["coastal_saltern", "wich_brine_town", "hanseatic_fair_port"]
	var suffix_map := {
		"coastal_saltern": "Tidal Salterns",
		"wich_brine_town": "Brine-Wich Works",
		"hanseatic_fair_port": "Hanseatic Herring Fair Quay",
	}

	sites.clear()
	site_order.clear()
	var count := mini(raw_setls.size(), 9)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 7001 + i))
		var sname := String(sd.get("name", "Saltport %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Saltport %d" % (i + 1)
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Hanseatic Coastal League"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "fjordfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var salt_index_bp := BPS_MAX
		var fish_index_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				for gv in ((pr_v as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						var ir_v: Variant = gd.get("index_ratio", 1.0)
						if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
							var ir_bp := clampi(int(round(float(ir_v) * 10000.0)), 8500, 15500)
							if gname.contains("salt") or gname.contains("spice"):
								salt_index_bp = ir_bp
							elif gname.contains("fish") or gname.contains("herring") or gname.contains("food") or gname.contains("grain"):
								fish_index_bp = ir_bp

		var stype: String = site_types[i % site_types.size()]
		var site_id := _alloc_site_id(sid)
		var brine_salinity_bp := 2600 if stype == "wich_brine_town" else (350 if stype == "coastal_saltern" else 340)
		var has_solar_pans := (stype != "wich_brine_town")
		var has_boil_house := (stype == "wich_brine_town" or stype == "coastal_saltern" or i == 2)
		var is_hanseatic_fair := (stype == "hanseatic_fair_port")

		sites[site_id] = {
			"site_id": site_id,
			"site_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"site_kind": stype,
			"site_title": "%s %s" % [sname, String(suffix_map[stype])],
			"brine_salinity_bp": brine_salinity_bp,
			"has_solar_pans": has_solar_pans,
			"has_boil_house": has_boil_house,
			"has_smokehouse": true,
			"is_hanseatic_fair": is_hanseatic_fair,
			"gabelle_rate_bp": CROWN_GABELLE_RATE_BP,
			"salt_index_bp": salt_index_bp,
			"fish_index_bp": fish_index_bp,
			"total_salt_harvested": 0,
			"total_casks_branded": 0,
			"smokehouse_fires": 0,
			"gabelle_seizures": 0,
		}
		site_order.append(site_id)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"site_count": site_order.size(),
	}
	return {
		"ok": true,
		"site_count": site_order.size(),
		"site_ids": site_order.duplicate(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Live C++ MatterSim Brine-Boiling (`>= 105°C`) & Alder Smokehouse (`45..70°C` vs `>= 450°C`) Probes

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a live C++ `MatterSim` Indoor Iron Brine-Boiling Cauldron Probe (`>= 105.0°C` / `>= 1050 dc`):
##   - Uses canonical `"brine"` (`boil: 102.0 -> "steam"`), `"iron"` cauldron, `"stone"` roof & hearth!
##   - When `fire_stoked == true`: iron pan heats brine cleanly above `105°C` (`110..118°C`), actively
##     boiling brine into live `MatterSim` `steam` cells even during a coastal rainstorm (rainproof roof!).
##   - When `fire_stoked == false`: cold/weak hearth stays `< 105°C` (`brine_boil_ready == false`, 0 steam).
static func run_brine_boil_matter_probe(fire_stoked: bool, rainstorm: bool = false) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("brine_hearth_fuel") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["brine_hearth_fuel"] = {
			"name": "brine_hearth_fuel",
			"phase": "solid",
			"density": 0.75,
			"heat_capacity": 1.3,
			"conductivity": 2.4,
			"ignite": 260.0,
			"fuel": 10.0,
			"burn_temp": 180.0,
			"emit_temp": 165.0,
			"burn_into": "ash",
			"flame": "smoke",
			"smoke": "smoke",
		}
		reg.order.append("brine_hearth_fuel")
		reg.meta["brine_hearth_fuel"] = {
			"source": "saltworks_boil_probe", "school": "", "doc": "Steady brine-boiling hearth embers",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 14.0 if rainstorm else 20.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 7))
	var id_water := int(mids.get("water", 9))
	var id_steam := int(mids.get("steam", 11))
	var id_brine := int(mids.get("brine", id_water))
	var id_char := int(mids.get("char", 17))
	var id_fuel := int(mids.get("brine_hearth_fuel", id_char))

	# Stone hearth floor, protective side walls & solid rainproof roof (y = 11)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(11, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(11, 10, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 11), Vector3i(11, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(2, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(11, 2, 2), Vector3i(11, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(1, 11, 1), Vector3i(12, 11, 12), id_stone, true)

	# Rainstorm water falling onto the OUTSIDE of the wich-house roof (y = 12) — roof keeps pan 100% dry!
	if rainstorm:
		msim.call(&"paint_box", Vector3i(3, 12, 3), Vector3i(10, 12, 10), id_water, false)
		for rx in range(3, 11):
			for rz in range(3, 11):
				msim.call(&"set_temperature", Vector3i(rx, 12, rz), 11.0)

	# Shallow Riveted Wrought-Iron Brine Evaporation Pan (x = 4..9, y = 4, z = 4..9) + Brine Charge (y = 5..6)!
	msim.call(&"paint_box", Vector3i(4, 4, 4), Vector3i(9, 4, 9), id_iron, true)
	msim.call(&"paint_box", Vector3i(5, 5, 5), Vector3i(8, 6, 8), id_brine, false)

	if fire_stoked:
		msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 3, 9), id_fuel, true)
		for x in range(4, 10):
			for z in range(4, 10):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 158.0)
				msim.call(&"set_temperature", Vector3i(x, 3, z), 146.0)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 124.0)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 5, z), 112.0)
				msim.call(&"set_temperature", Vector3i(x, 6, z), 108.0)
	else:
		# Cold / unstoked hearth (< 105°C — brine never boils!)
		msim.call(&"paint_box", Vector3i(4, 2, 4), Vector3i(9, 2, 9), id_char, true)
		for x in range(4, 10):
			for z in range(4, 10):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 48.0)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 40.0)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 5, z), 34.0)
				msim.call(&"set_temperature", Vector3i(x, 6, z), 30.0)

	var curve_dc: Array[int] = []
	var peak_brine_c := 20.0
	var peak_pan_c := 20.0
	var steam_cells := 0
	for _s in range(10):
		msim.call(&"step", 0.05)
		var step_brine := 20.0
		var step_steam := 0
		for x in range(4, 10):
			for y in range(4, 10):
				for z in range(4, 10):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					var cid := int(msim.call(&"get_cell", p))
					if is_finite(tc):
						if y == 4 and tc > peak_pan_c:
							peak_pan_c = tc
						if y >= 5 and y <= 7 and tc > step_brine:
							step_brine = tc
					if cid == id_steam:
						step_steam += 1
		if step_brine > peak_brine_c:
			peak_brine_c = step_brine
		if step_steam > steam_cells:
			steam_cells = step_steam
		curve_dc.append(int(round(step_brine * 10.0)))

	var peak_brine_dc := int(round(peak_brine_c * 10.0))
	var peak_pan_dc := int(round(peak_pan_c * 10.0))
	var boil_ready := fire_stoked and peak_brine_dc >= BRINE_BOIL_MIN_DC and steam_cells > 0
	return {
		"ok": true,
		"fire_stoked": fire_stoked,
		"rainstorm_outside": rainstorm,
		"rainproof_sheltered": true,
		"peak_brine_dc": peak_brine_dc,
		"peak_pan_dc": peak_pan_dc,
		"steam_cells": steam_cells,
		"brine_boil_ready": boil_ready,
		"thermal_curve_dc": curve_dc,
	}


## Runs a live C++ `MatterSim` Alder-Wood Cold-Smoking Fishhouse vs Grease Fire Probe:
##   - `"cold_alder"`: gentle smouldering alder hearth holds curing rack chamber strictly in
##     `45.0..70.0°C` (`450..700 dc`), active cool `smoke` cells, `0` fire cells, `0` oil ignition ->
##     safe 180-day cured herring & stockfish!
##   - `"overstoked"`: over-stoked firebox drives rack >= `450.0°C` (`>= 4500 dc`), igniting rendered
##     fish oil (`"lamp_oil"`) into live `MatterSim` `fire` cells -> **`smokehouse_grease_fire`**!
##   - `"unlit"`: cold unlit chamber (`< 45.0°C`) -> fails to cure fish (`smokehouse_too_cold`).
static func run_smokehouse_matter_probe(alder_stoking_mode: String) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var mode := alder_stoking_mode.strip_edges().to_lower()
	var size := Vector3i(14, 14, 14)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)
	if not reg.rows.has("alder_smoulder") and reg.order.size() < MatterRegistry.MAX_MATERIALS:
		reg.rows["alder_smoulder"] = {
			"name": "alder_smoulder",
			"phase": "solid",
			"density": 0.55,
			"heat_capacity": 1.8,
			"conductivity": 0.35,
			"ignite": 380.0,
			"fuel": 6.0,
			"burn_temp": 60.0,
			"emit_temp": 58.0,
			"burn_into": "ash",
			"flame": "smoke",
			"smoke": "smoke",
			"smoke_rate": 0.65,
		}
		reg.order.append("alder_smoulder")
		reg.meta["alder_smoulder"] = {
			"source": "saltworks_smoke_probe", "school": "", "doc": "Cool smouldering alder curing logs",
			"shade_groups": [], "shade_custom": "char", "shade_token": "", "role_tags": [],
		}

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 18.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 14)
	msim.call(&"set_focus", Vector3(7.0, 5.0, 7.0), 32.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_fire := int(mids.get("fire", 15))
	var id_smoke := int(mids.get("smoke", 16))
	var id_oil := int(mids.get("lamp_oil", id_wood))
	var id_alder := int(mids.get("alder_smoulder", id_wood))

	# Stone smokehouse hearth floor & timber curing chamber walls + wooden hanging rack (y = 7)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(11, 1, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(11, 10, 2), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 11), Vector3i(11, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(2, 2, 2), Vector3i(2, 10, 11), id_stone, true)
	msim.call(&"paint_box", Vector3i(11, 2, 2), Vector3i(11, 10, 11), id_stone, true)
	# Overhead oak fish-curing rack + rendered fish-oil drip tray (y = 6..7)
	msim.call(&"paint_box", Vector3i(4, 7, 4), Vector3i(9, 7, 9), id_wood, true)
	msim.call(&"paint_box", Vector3i(5, 5, 5), Vector3i(8, 5, 8), id_oil, false)

	if mode == "cold_alder":
		# Controlled 58°C cool alder-wood smoke beneath stone heat-baffle shelf (y = 3)
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 2, 8), id_alder, true)
		msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(9, 3, 9), id_stone, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 64.0)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 59.0)
				msim.call(&"set_cell", Vector3i(x, 6, z), id_smoke, false)
				msim.call(&"set_temperature", Vector3i(x, 6, z), 57.0)
				msim.call(&"set_temperature", Vector3i(x, 7, z), 55.0)
	elif mode == "overstoked":
		# Recklessly over-stoked firebox (>= 450°C) ignites rendered fish oil -> smokehouse_grease_fire!
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 3, 8), id_wood, true)
		for x in range(5, 9):
			for z in range(5, 9):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 560.0)
				msim.call(&"set_temperature", Vector3i(x, 3, z), 545.0)
				msim.call(&"set_cell", Vector3i(x, 4, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 4, z), 555.0)
				msim.call(&"set_temperature", Vector3i(x, 5, z), 535.0)
				msim.call(&"set_cell", Vector3i(x, 6, z), id_fire, false)
				msim.call(&"set_temperature", Vector3i(x, 6, z), 540.0)
	else:
		# Cold unlit smokehouse (ambient ~18°C, unignited raw wood!)
		msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(8, 2, 8), id_wood, true)

	var curve_dc: Array[int] = []
	var peak_c := 18.0
	var rack_peak_c := 18.0
	var fire_cells := 0
	var smoke_cells := 0

	for _s in range(10):
		msim.call(&"step", 0.05)
		var step_peak := 18.0
		var step_fires := 0
		var step_smokes := 0
		for x in range(4, 10):
			for y in range(2, 9):
				for z in range(4, 10):
					var p := Vector3i(x, y, z)
					var tc := float(msim.call(&"get_temperature", p))
					var cid := int(msim.call(&"get_cell", p))
					if is_finite(tc):
						if tc > step_peak:
							step_peak = tc
						if y >= 5 and y <= 7 and tc > rack_peak_c:
							rack_peak_c = tc
					if cid == id_fire:
						step_fires += 1
					elif cid == id_smoke:
						step_smokes += 1
		if step_peak > peak_c:
			peak_c = step_peak
		if step_fires > fire_cells:
			fire_cells = step_fires
		if step_smokes > smoke_cells:
			smoke_cells = step_smokes
		curve_dc.append(int(round(step_peak * 10.0)))

	var peak_dc := int(round(peak_c * 10.0))
	var rack_dc := int(round(rack_peak_c * 10.0))
	var grease_fire := (mode == "overstoked") and peak_dc >= GREASE_FIRE_MIN_DC and fire_cells > 0
	var cold_smoke_safe := (not grease_fire) and peak_dc >= COLD_SMOKE_MIN_DC and peak_dc <= COLD_SMOKE_MAX_DC and fire_cells == 0 and smoke_cells > 0

	return {
		"ok": true,
		"alder_stoking_mode": mode,
		"peak_temp_dc": peak_dc,
		"rack_temp_dc": rack_dc,
		"fire_cells": fire_cells,
		"smoke_cells": smoke_cells,
		"cold_smoke_safe": cold_smoke_safe,
		"grease_fire": grease_fire,
		"thermal_curve_dc": curve_dc,
	}


# ===================================================================== 3. Salt Harvesting: Solar Salt Pans (0 Fuel, Rain Diluted -85%) vs Rainproof Iron Brine-Boiling (>= 105°C)

@warning_ignore("integer_division")
func harvest_salt(
	player_slot: int,
	site_id: int,
	method: String,
	brine_vats: int,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null,
	fire_stoked: bool = true,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if brine_vats <= 0:
		return {"ok": false, "error": "invalid_brine_vats"}

	var meth := method.strip_edges().to_lower()
	if meth != "solar_pan" and meth != "iron_boil_pan":
		return {"ok": false, "error": "unknown_salt_method:%s" % meth}

	var site: Dictionary = sites[site_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(site["chronicle_settlement_id"])

	# Inspect live WeatherClimateSim for Sunny Summer vs Coastal Rainstorm!
	var w_state := "clear"
	var season := "Summer"
	var amb_dc := 260
	var precip_bps := 0
	var hum_bps := 4200
	if eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		w_state = String(wsnap.get("weather_state", "clear"))
		season = String(wsnap.get("season", "Summer"))
		amb_dc = int(wsnap.get("ambient_temp_dc", 260))
		precip_bps = int(wsnap.get("precipitation_bps", 0))
		hum_bps = int(wsnap.get("humidity_bps", 4200))

	var is_rainstorm := (w_state == "rain" or w_state == "storm" or precip_bps >= 3500)
	var is_hot_dry_sun := (not is_rainstorm) and (w_state == "heatwave" or (w_state == "clear" and amb_dc >= 220 and hum_bps <= 5500))

	var harvest_id := _alloc_harvest_id(player_slot, site_id)
	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	if meth == "solar_pan":
		# Open Coastal Solar Salt Pans: ZERO firewood fuel cost!
		# Hot dry summer sun evaporates brine cleanly at 100-120%; rainstorm triggers `brine_rain_diluted` (-85% yield!).
		var base_yield := brine_vats * 10
		var yield_bp := BPS_MAX
		var rain_diluted := false
		if is_rainstorm:
			yield_bp = BPS_MAX - SOLAR_RAIN_DILUTION_PENALTY_BP   # 1500 bp = -85% yield!
			rain_diluted = true
		elif is_hot_dry_sun:
			yield_bp = SOLAR_HEATWAVE_BONUS_BP if w_state == "heatwave" else BPS_MAX
		else:
			yield_bp = 7000

		var salt_yield := maxi(1, (base_yield * yield_bp) / BPS_MAX)
		st["sea_salt_stock"] = int(st["sea_salt_stock"]) + salt_yield
		site["total_salt_harvested"] = int(site["total_salt_harvested"]) + salt_yield

		if rain_diluted:
			st["rain_diluted_incidents"] = int(st["rain_diluted_incidents"]) + 1
			var r_msg := "BRINE RAIN DILUTED (-85%% yield) at %s! Coastal %s flooded open solar salt pans (%d salt salvaged vs %d expected)." % [
				String(site["site_title"]), w_state, salt_yield, base_yield
			]
			_push_salt_notice(player_slot, "event.Flood", c_sid, r_msg, 0.84, true)
			_record_hazard(player_slot, site_id, "brine_rain_diluted", yield_bp, r_msg)
		else:
			_push_salt_notice(player_slot, "event.Harvest", c_sid,
				"Solar salt pans at %s crystallized +%d pure sea-salt under %s sun (0 cp firewood!)." % [
					String(site["site_title"]), salt_yield, season
				], 0.65, false)

		var rec := {
			"harvest_id": harvest_id,
			"site_id": site_id,
			"owner_slot": player_slot,
			"method": "solar_pan",
			"brine_vats": brine_vats,
			"fuel_cost_cp": 0,
			"weather_state": w_state,
			"rain_diluted": rain_diluted,
			"dilution_tag": "brine_rain_diluted" if rain_diluted else "",
			"yield_bp": yield_bp,
			"salt_yield": salt_yield,
			"tick": current_tick,
		}
		harvest_runs[harvest_id] = rec
		_log_command(player_slot, &"saltworks_harvest_salt", site_id,
			"Solar pan (%s): +%d salt, fuel=0 cp, rain_diluted=%s" % [w_state, salt_yield, str(rain_diluted)])
		return {
			"ok": true,
			"harvest_id": harvest_id,
			"method": "solar_pan",
			"fuel_cost_cp": 0,
			"salt_yield": salt_yield,
			"base_yield": base_yield,
			"yield_bp": yield_bp,
			"rain_diluted": rain_diluted,
			"hazard": "brine_rain_diluted" if rain_diluted else "",
			"weather_state": w_state,
			"harvest": rec.duplicate(true),
		}

	# Indoor Wood-Fired Iron Brine-Boiling Cauldron (`>= 105°C` live C++ MatterSim, 100% Rainproof!)
	var probe := {}
	if run_live_matter:
		probe = run_brine_boil_matter_probe(fire_stoked, is_rainstorm)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		probe = {
			"ok": true,
			"fire_stoked": fire_stoked,
			"rainstorm_outside": is_rainstorm,
			"rainproof_sheltered": true,
			"peak_brine_dc": 1120 if fire_stoked else 340,
			"peak_pan_dc": 1240 if fire_stoked else 400,
			"steam_cells": 18 if fire_stoked else 0,
			"brine_boil_ready": fire_stoked,
			"thermal_curve_dc": [1120] if fire_stoked else [340],
		}

	if not bool(probe.get("brine_boil_ready", false)) or int(probe.get("peak_brine_dc", 0)) < BRINE_BOIL_MIN_DC:
		return {
			"ok": false,
			"error": "brine_pan_below_boil_temp",
			"peak_brine_dc": int(probe.get("peak_brine_dc", 0)),
			"min_required_dc": BRINE_BOIL_MIN_DC,
			"matter_probe": probe,
		}

	var fuel_cost_cp := brine_vats * BOIL_FIREWOOD_CP_PER_VAT
	if int(st["coin_cp"]) < fuel_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_boil_fuel", "required_cp": fuel_cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - fuel_cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + fuel_cost_cp
	vendor_sink_cp += fuel_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -fuel_cost_cp)

	# Rainproof indoor boiling pan delivers full pure white crystal yield (inland wich brine gives +20% concentration bonus!)
	var wich_mult_bp := 12000 if String(site["site_kind"]) == "wich_brine_town" else BPS_MAX
	var salt_yield := maxi(1, (brine_vats * 10 * wich_mult_bp) / BPS_MAX)
	st["boiled_salt_stock"] = int(st["boiled_salt_stock"]) + salt_yield
	site["total_salt_harvested"] = int(site["total_salt_harvested"]) + salt_yield

	var rec := {
		"harvest_id": harvest_id,
		"site_id": site_id,
		"owner_slot": player_slot,
		"method": "iron_boil_pan",
		"brine_vats": brine_vats,
		"fuel_cost_cp": fuel_cost_cp,
		"weather_state": w_state,
		"rain_diluted": false,
		"rainproof_sheltered": true,
		"peak_brine_dc": int(probe["peak_brine_dc"]),
		"steam_cells": int(probe["steam_cells"]),
		"salt_yield": salt_yield,
		"tick": current_tick,
	}
	harvest_runs[harvest_id] = rec
	_push_salt_notice(player_slot, "event.Crafted", c_sid,
		"Iron brine cauldron boiled at %d.%d°C inside %s (%s outside) -> +%d pure white boiled salt (%d cp firewood)." % [
			int(probe["peak_brine_dc"]) / 10, absi(int(probe["peak_brine_dc"]) % 10),
			String(site["site_title"]), w_state, salt_yield, fuel_cost_cp
		], 0.72, false)
	_log_command(player_slot, &"saltworks_harvest_salt", site_id,
		"Iron boil pan (%d.%d°C, rainproof): +%d salt, fuel=%d cp" % [
			int(probe["peak_brine_dc"]) / 10, absi(int(probe["peak_brine_dc"]) % 10), salt_yield, fuel_cost_cp
		])
	return {
		"ok": true,
		"harvest_id": harvest_id,
		"method": "iron_boil_pan",
		"fuel_cost_cp": fuel_cost_cp,
		"salt_yield": salt_yield,
		"rain_diluted": false,
		"rainproof_sheltered": true,
		"peak_brine_dc": int(probe["peak_brine_dc"]),
		"steam_cells": int(probe["steam_cells"]),
		"matter_probe": probe,
		"harvest": rec.duplicate(true),
	}


# ===================================================================== 4. Alder-Wood Cold-Smoking (`45..70°C`) vs Smokehouse Grease Fire (`>= 450°C`)

@warning_ignore("integer_division")
func smoke_cure_fish(
	player_slot: int,
	site_id: int,
	fish_species: String,
	fresh_fish_units: int,
	alder_stoking_mode: String,
	p_ledger: ItemLedger = null,
	run_live_matter: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if fresh_fish_units <= 0:
		return {"ok": false, "error": "invalid_fresh_fish_units"}

	var sp_id := fish_species.strip_edges().to_lower()
	if not FISH_SPECIES_SPECS.has(sp_id):
		return {"ok": false, "error": "unknown_fish_species:%s" % sp_id}
	var mode := alder_stoking_mode.strip_edges().to_lower()
	if mode != "cold_alder" and mode != "overstoked" and mode != "unlit":
		return {"ok": false, "error": "unknown_alder_stoking_mode:%s" % mode}

	var site: Dictionary = sites[site_id]
	var st: Dictionary = slots[player_slot]
	var fspec: Dictionary = FISH_SPECIES_SPECS[sp_id]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(site["chronicle_settlement_id"])

	var fish_key := "fresh_herring_stock" if sp_id == "herring" else "fresh_cod_stock"
	var avail_fish := int(st[fish_key])
	if avail_fish < fresh_fish_units:
		return {"ok": false, "error": "insufficient_fresh_fish", "available": avail_fish, "requested": fresh_fish_units}

	var salt_needed := fresh_fish_units * int(fspec["salt_per_unit"])
	var total_salt := int(st["sea_salt_stock"]) + int(st["boiled_salt_stock"])
	if total_salt < salt_needed:
		return {"ok": false, "error": "insufficient_curing_salt", "available": total_salt, "required": salt_needed}

	var alder_cost_cp := 0 if mode == "unlit" else ALDER_WOOD_CP_PER_BATCH
	if int(st["coin_cp"]) < alder_cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_alder_wood", "required_cp": alder_cost_cp}

	# Run live C++ MatterSim Alder Smokehouse Thermal Probe!
	var probe := {}
	if run_live_matter:
		probe = run_smokehouse_matter_probe(mode)
		if not bool(probe.get("ok", false)):
			return probe
	else:
		var is_fire := (mode == "overstoked")
		var is_cold := (mode == "cold_alder")
		probe = {
			"ok": true,
			"alder_stoking_mode": mode,
			"peak_temp_dc": 5550 if is_fire else (590 if is_cold else 200),
			"rack_temp_dc": 5400 if is_fire else (560 if is_cold else 190),
			"fire_cells": 24 if is_fire else 0,
			"smoke_cells": 12 if is_cold else 0,
			"cold_smoke_safe": is_cold,
			"grease_fire": is_fire,
			"thermal_curve_dc": [5550] if is_fire else ([590] if is_cold else [200]),
		}

	if mode == "unlit" or (not bool(probe.get("grease_fire", false)) and int(probe.get("peak_temp_dc", 0)) < COLD_SMOKE_MIN_DC):
		return {
			"ok": false,
			"error": "smokehouse_too_cold",
			"peak_temp_dc": int(probe.get("peak_temp_dc", 0)),
			"min_required_dc": COLD_SMOKE_MIN_DC,
			"matter_probe": probe,
		}

	# Deduct alder wood fuel, curing salt & fresh fish charge on the rack!
	if alder_cost_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - alder_cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + alder_cost_cp
		vendor_sink_cp += alder_cost_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -alder_cost_cp)

	st[fish_key] = avail_fish - fresh_fish_units
	var take_sea := mini(salt_needed, int(st["sea_salt_stock"]))
	var take_boil := salt_needed - take_sea
	st["sea_salt_stock"] = int(st["sea_salt_stock"]) - take_sea
	st["boiled_salt_stock"] = int(st["boiled_salt_stock"]) - take_boil

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var batch_id := _alloc_smoke_batch_id(player_slot, site_id)

	if bool(probe.get("grease_fire", false)) or int(probe.get("peak_temp_dc", 0)) >= GREASE_FIRE_MIN_DC:
		# SMOKEHOUSE GREASE FIRE (>= 450°C)! Rendered fish oil ignites & destroys the entire curing rack!
		st["grease_fire_incidents"] = int(st["grease_fire_incidents"]) + 1
		site["smokehouse_fires"] = int(site["smokehouse_fires"]) + 1
		var peak_dc := int(probe["peak_temp_dc"])
		var f_msg := "SMOKEHOUSE GREASE FIRE (%d.%d°C) at %s! Over-stoked firebox ignited rendered fish oil — %d %s rack destroyed!" % [
			peak_dc / 10, absi(peak_dc % 10), String(site["site_title"]), fresh_fish_units, sp_id
		]
		_push_salt_notice(player_slot, "event.FireStarted", c_sid, f_msg, 0.95, true)
		_push_salt_notice(player_slot, "event.BuildingBurned", c_sid, f_msg, 0.92, true)
		_record_hazard(player_slot, site_id, "smokehouse_grease_fire", peak_dc, f_msg)

		var fire_rec := {
			"batch_id": batch_id,
			"site_id": site_id,
			"owner_slot": player_slot,
			"fish_species": sp_id,
			"fresh_fish_in": fresh_fish_units,
			"salt_used": salt_needed,
			"cured_produced": 0,
			"shelf_life_days": 0,
			"peak_temp_dc": peak_dc,
			"grease_fire": true,
			"tick": current_tick,
		}
		smoke_batches[batch_id] = fire_rec
		_log_command(player_slot, &"saltworks_smoke_cure_fish", site_id,
			"SMOKEHOUSE GREASE FIRE (%d.%d°C): destroyed %d %s rack!" % [peak_dc / 10, absi(peak_dc % 10), fresh_fish_units, sp_id])
		return {
			"ok": false,
			"error": "smokehouse_grease_fire",
			"hazard": "smokehouse_grease_fire",
			"batch_id": batch_id,
			"grease_fire": true,
			"cured_produced": 0,
			"peak_temp_dc": peak_dc,
			"matter_probe": probe,
			"batch": fire_rec.duplicate(true),
		}

	# Controlled Alder Cold-Smoking (45..70°C): 4-day fresh fish -> 180-day shelf-life preserved rations!
	var cured_key := "cured_herring_stock" if sp_id == "herring" else "smoked_stockfish_stock"
	st[cured_key] = int(st[cured_key]) + fresh_fish_units
	var ok_rec := {
		"batch_id": batch_id,
		"site_id": site_id,
		"owner_slot": player_slot,
		"fish_species": sp_id,
		"cured_title": String(fspec["cured_title"]),
		"fresh_fish_in": fresh_fish_units,
		"salt_used": salt_needed,
		"cured_produced": fresh_fish_units,
		"fresh_shelf_life_days": FRESH_FISH_SHELF_DAYS,
		"shelf_life_days": CURED_FISH_SHELF_DAYS,
		"spoilage_at_90d_bp": 0,
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"grease_fire": false,
		"tick": current_tick,
	}
	smoke_batches[batch_id] = ok_rec
	_push_salt_notice(player_slot, "event.Crafted", c_sid,
		"Alder cold-smoked +%d %s at %d.%d°C (shelf life extended 4d -> 180d, 0%% winter siege spoilage!)." % [
			fresh_fish_units, String(fspec["cured_title"]),
			int(probe["peak_temp_dc"]) / 10, absi(int(probe["peak_temp_dc"]) % 10)
		], 0.74, false)
	_log_command(player_slot, &"saltworks_smoke_cure_fish", site_id,
		"Cold-smoked +%d %s at %d.%d°C (180d shelf-life)" % [
			fresh_fish_units, sp_id, int(probe["peak_temp_dc"]) / 10, absi(int(probe["peak_temp_dc"]) % 10)
		])
	return {
		"ok": true,
		"batch_id": batch_id,
		"fish_species": sp_id,
		"cured_produced": fresh_fish_units,
		"fresh_shelf_life_days": FRESH_FISH_SHELF_DAYS,
		"shelf_life_days": CURED_FISH_SHELF_DAYS,
		"spoilage_at_90d_bp": 0,
		"grease_fire": false,
		"peak_temp_dc": int(probe["peak_temp_dc"]),
		"matter_probe": probe,
		"batch": ok_rec.duplicate(true),
	}


# ===================================================================== 5. Royal Salt Gabelle Tax (`1500 bp`, `0 cp` drift) vs `faux_saunier` Smuggling

@warning_ignore("integer_division")
func package_and_pay_gabelle(
	player_slot: int,
	site_id: int,
	product_kind: String,
	units: int,
	declare_gabelle: bool,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if units <= 0:
		return {"ok": false, "error": "invalid_units"}

	var pkind := product_kind.strip_edges().to_lower()
	if pkind != "herring_cask" and pkind != "saltern_loaf":
		return {"ok": false, "error": "unknown_product_kind:%s" % pkind}

	var site: Dictionary = sites[site_id]
	var st: Dictionary = slots[player_slot]
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(site["chronicle_settlement_id"])

	# Verify physical goods to pack or smuggle!
	if pkind == "herring_cask":
		var fish_needed := units * 6
		var avail_cured := int(st["cured_herring_stock"]) + int(st["smoked_stockfish_stock"])
		if avail_cured < fish_needed:
			return {"ok": false, "error": "insufficient_cured_fish", "available": avail_cured, "required": fish_needed}
		var take_h := mini(fish_needed, int(st["cured_herring_stock"]))
		var take_c := fish_needed - take_h
		st["cured_herring_stock"] = int(st["cured_herring_stock"]) - take_h
		st["smoked_stockfish_stock"] = int(st["smoked_stockfish_stock"]) - take_c
	else:
		var salt_needed := units * 8
		var avail_salt := int(st["boiled_salt_stock"]) + int(st["sea_salt_stock"])
		if avail_salt < salt_needed:
			return {"ok": false, "error": "insufficient_salt_stock", "available": avail_salt, "required": salt_needed}
		var take_b := mini(salt_needed, int(st["boiled_salt_stock"]))
		var take_s := salt_needed - take_b
		st["boiled_salt_stock"] = int(st["boiled_salt_stock"]) - take_b
		st["sea_salt_stock"] = int(st["sea_salt_stock"]) - take_s

	current_tick += 180
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# FAUX-SAUNIER SMUGGLING PATH (`declare_gabelle == false`):
	# Salt-Warden inspection seizes untaxed contraband, levies Crown fine, logs TrialSim Smuggling crime & NoticeFeed riot!
	if not declare_gabelle:
		var fine_cp := GABELLE_SMUGGLE_FINE_CP
		var paid_now := mini(int(st["coin_cp"]), fine_cp)
		var unpaid := fine_cp - paid_now
		if paid_now > 0:
			st["coin_cp"] = int(st["coin_cp"]) - paid_now
			st["smuggling_fines_paid_cp"] = int(st["smuggling_fines_paid_cp"]) + paid_now
			crown_treasury_cp += paid_now
			_sync_ledger_coin_delta(eff_ledger, player_slot, -paid_now)
		if unpaid > 0:
			st["gabelle_bounty_owed_cp"] = int(st["gabelle_bounty_owed_cp"]) + unpaid

		st["smuggling_seizures"] = int(st["smuggling_seizures"]) + 1
		st["confiscated_units_total"] = int(st["confiscated_units_total"]) + units
		st["hanseatic_charter_standing"] = maxi(0, int(st["hanseatic_charter_standing"]) - 40)
		site["gabelle_seizures"] = int(site["gabelle_seizures"]) + 1

		var trial_crime_id := 0
		if eff_trial != null:
			eff_trial.ensure_slot(player_slot, maxi(0, int(st["coin_cp"])), 0)
			var trec := eff_trial.record_crime(player_slot, {
				"deed_kind": "Smuggling",
				"subtype": "gabelle_smuggling_seized",
				"faction_id": "crown_watch",
				"hops": 0,
				"confidence": 250,
				"bounty_delta": fine_cp,
				"tick": current_tick,
				"traced": true,
				"witness_ids": [c_sid * 10 + 9],
			})
			if bool(trec.get("ok", false)):
				trial_crime_id = int((trec["crime"] as Dictionary).get("crime_id", 0))

		var s_msg := "GABELLE SMUGGLING SEIZED & SALT-TAX RIOT (%s): Faux-saunier caught evading Royal 15%% Salt Gabelle! %d %s confiscated, %d cp Salt-Warden fine levied!" % [
			String(site["site_title"]), units, pkind, fine_cp
		]
		_push_salt_notice(player_slot, "event.Seizure", c_sid, s_msg, 0.96, true)
		_push_salt_notice(player_slot, "event.Riot", c_sid, s_msg, 0.94, true)
		_push_salt_notice(player_slot, "event.BountyPosted", c_sid, s_msg, 0.92, true)
		gabelle_docket.append({
			"seq": gabelle_docket.size() + 1,
			"tick": current_tick,
			"year": current_year,
			"player_slot": player_slot,
			"site_id": site_id,
			"offense": "gabelle_smuggling_seized",
			"faux_saunier": true,
			"product_kind": pkind,
			"confiscated_units": units,
			"fine_cp": fine_cp,
			"paid_cp": paid_now,
			"trial_crime_id": trial_crime_id,
		})
		_log_command(player_slot, &"saltworks_package_and_pay_gabelle", site_id,
			"FAUX-SAUNIER BUST (%s): seized=%d, fine=%d cp, crime=%d" % [pkind, units, fine_cp, trial_crime_id])
		return {
			"ok": false,
			"error": "gabelle_smuggling_seized",
			"faux_saunier": true,
			"fine_cp": fine_cp,
			"paid_cp": paid_now,
			"confiscated_units": units,
			"trial_crime_id": trial_crime_id,
			"site_id": site_id,
		}

	# LAWFUL ROYAL GABELLE DECLARATION (`1500 bp` = exact 15% Crown salt tax, `0 cp` drift!)
	var base_val := (HERRING_CASK_BASE_VALUE_CP if pkind == "herring_cask" else SALTERN_LOAF_BASE_VALUE_CP) * units
	var idx_bp := int(site["fish_index_bp"]) if pkind == "herring_cask" else int(site["salt_index_bp"])
	var assessed_val_cp := (base_val * clampi(idx_bp, 8500, 15500)) / BPS_MAX
	var gabelle_tax_cp := (assessed_val_cp * CROWN_GABELLE_RATE_BP) / BPS_MAX
	var cooper_cost_cp := (OAK_COOPERAGE_CP_PER_CASK * units) if pkind == "herring_cask" else (4 * units)
	var total_outlay := gabelle_tax_cp + cooper_cost_cp
	if int(st["coin_cp"]) < total_outlay:
		# Refund consumed goods cleanly on insufficient coin
		if pkind == "herring_cask":
			st["cured_herring_stock"] = int(st["cured_herring_stock"]) + units * 6
		else:
			st["boiled_salt_stock"] = int(st["boiled_salt_stock"]) + units * 8
		return {"ok": false, "error": "insufficient_coin_for_gabelle_and_cooperage", "required_cp": total_outlay}

	st["coin_cp"] = int(st["coin_cp"]) - total_outlay
	st["gabelle_tax_paid_cp"] = int(st["gabelle_tax_paid_cp"]) + gabelle_tax_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cooper_cost_cp
	crown_treasury_cp += gabelle_tax_cp
	vendor_sink_cp += cooper_cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_outlay)

	var quality := 228 if pkind == "herring_cask" else 222
	var minted_id := 0
	var ledger_item_id := 0
	var disp_name := ""

	if pkind == "herring_cask":
		minted_id = _alloc_cask_id(player_slot, site_id)
		disp_name = "Crown-Branded Hanseatic Herring Cask (%d Casks — %s)" % [units, String(site["settlement_name"])]
		ledger_item_id = _mint_promoted_saltworks_item(
			eff_ledger,
			player_slot,
			"hanseatic_crown_herring_cask",
			disp_name,
			{
				"cask_id_hex": RealmRng.to_hex64(minted_id),
				"units": units,
				"shelf_life_days": CURED_FISH_SHELF_DAYS,
				"spoilage_bp": 0,
				"crown_gabelle_stamped": true,
				"gabelle_tax_cp": gabelle_tax_cp,
				"quality": quality,
				"tags": ["saltworks", "hanseatic", "herring_cask", "preserved_ration", "winter_siege", "expedition"],
				"uses": ["hanseatic_herring_fair", "winter_siege_rations", "wilderness_expedition_rations"],
				"doc": "Crown-branded oak-coopered Hanseatic Herring Cask cured over alder smoke (180-day 0%% spoilage; Royal 15%% Gabelle paid at %s)." % String(site["settlement_name"]),
				"value": float(assessed_val_cp),
			},
			"hanseatic_crown_herring_cask",
			String(site["settlement_name"]),
			16.0 * float(units),
			20.0 * float(units)
		)
		crown_casks[minted_id] = {
			"cask_id": minted_id,
			"ledger_item_id": ledger_item_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"units": units,
			"display_name": disp_name,
			"shelf_life_days": CURED_FISH_SHELF_DAYS,
			"spoilage_bp": 0,
			"crown_gabelle_stamped": true,
			"assessed_value_cp": assessed_val_cp,
			"gabelle_tax_cp": gabelle_tax_cp,
			"cooper_cost_cp": cooper_cost_cp,
			"quality": quality,
			"promoted": ledger_item_id > 0,
			"sealed_tick": current_tick,
		}
		st["crown_herring_casks"] = int(st["crown_herring_casks"]) + units
		(st["crown_cask_ids"] as Array).append(minted_id)
		site["total_casks_branded"] = int(site["total_casks_branded"]) + units
	else:
		minted_id = _alloc_loaf_id(player_slot, site_id)
		disp_name = "Pure White Saltern Loaves (%d Crown-Stamped Loaves — %s)" % [units, String(site["settlement_name"])]
		ledger_item_id = _mint_promoted_saltworks_item(
			eff_ledger,
			player_slot,
			"pure_white_saltern_loaf",
			disp_name,
			{
				"loaf_id_hex": RealmRng.to_hex64(minted_id),
				"units": units,
				"crown_gabelle_stamped": true,
				"gabelle_tax_cp": gabelle_tax_cp,
				"purity_bp": 9850,
				"quality": quality,
				"tags": ["saltworks", "salt", "saltern_loaf", "royal_gabelle"],
				"uses": ["fish_curing", "culinary_seasoning", "hanseatic_trade"],
				"doc": "Crown-stamped Pure White Saltern Loaves evaporated at %s (15%% Royal Gabelle paid)." % String(site["settlement_name"]),
				"value": float(assessed_val_cp),
			},
			"pure_white_saltern_loaf",
			String(site["settlement_name"]),
			5.0 * float(units),
			4.0 * float(units)
		)
		saltern_loaves[minted_id] = {
			"loaf_id": minted_id,
			"ledger_item_id": ledger_item_id,
			"owner_slot": player_slot,
			"site_id": site_id,
			"units": units,
			"display_name": disp_name,
			"crown_gabelle_stamped": true,
			"assessed_value_cp": assessed_val_cp,
			"gabelle_tax_cp": gabelle_tax_cp,
			"cooper_cost_cp": cooper_cost_cp,
			"quality": quality,
			"promoted": ledger_item_id > 0,
			"sealed_tick": current_tick,
		}
		st["saltern_loaves_count"] = int(st["saltern_loaves_count"]) + units
		(st["saltern_loaf_ids"] as Array).append(minted_id)

	st["hanseatic_charter_standing"] = mini(250, int(st["hanseatic_charter_standing"]) + 10)
	_push_salt_notice(player_slot, "event.LicenceIssued", c_sid,
		"ROYAL GABELLE PAID (%d cp @ 15%%): Crown-branded %s stamped & cleared for Hanseatic Herring Fair trade!" % [
			gabelle_tax_cp, disp_name
		], 0.76, false)
	_log_command(player_slot, &"saltworks_package_and_pay_gabelle", site_id,
		"Crown-branded %s (units=%d, gabelle=%d cp, cooper=%d cp)" % [pkind, units, gabelle_tax_cp, cooper_cost_cp])
	return {
		"ok": true,
		"product_kind": pkind,
		"units": units,
		"record_id": minted_id,
		"ledger_item_id": ledger_item_id,
		"promoted": ledger_item_id > 0,
		"crown_gabelle_stamped": true,
		"assessed_value_cp": assessed_val_cp,
		"gabelle_rate_bp": CROWN_GABELLE_RATE_BP,
		"gabelle_tax_cp": gabelle_tax_cp,
		"cooper_cost_cp": cooper_cost_cp,
		"display_name": disp_name,
	}


# ===================================================================== 6. 180-Day Shelf-Life Preservation vs 4-Day Spoilage & Live `FullNeedsDiseaseSim`

## Pure fixed-point spoilage evaluator (`bp`, 0..10000):
##   - Preserved salted herring casks / smoked stockfish: 0 bp (0%) through day 180 (0% across 90-day winter sieges!).
##   - Fresh unsalted fish: spoils rapidly past day 4 (10000 bp = 100% spoiled -> `food_poisoning`!).
@warning_ignore("integer_division")
static func compute_fish_spoilage_bp(is_preserved: bool, storage_days: int) -> int:
	var days := maxi(0, storage_days)
	if is_preserved:
		if days <= CURED_FISH_SHELF_DAYS:
			return 0
		return clampi((days - CURED_FISH_SHELF_DAYS) * 250, 0, BPS_MAX)
	if days <= 1:
		return 0
	if days <= FRESH_FISH_SHELF_DAYS:
		return (days - 1) * 2500
	return BPS_MAX


@warning_ignore("integer_division")
func consume_or_provision_rations(
	player_slot: int,
	ration_kind: String,
	storage_days: int,
	servings: int,
	p_needs: FullNeedsDiseaseSim = null,
	settlement_id: int = 1
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if servings <= 0:
		return {"ok": false, "error": "invalid_servings"}

	var rkind := ration_kind.strip_edges().to_lower()
	if rkind != "cured_herring_cask" and rkind != "smoked_stockfish" and rkind != "fresh_unsalted_fish":
		return {"ok": false, "error": "unknown_ration_kind:%s" % rkind}

	var st: Dictionary = slots[player_slot]
	var eff_needs := p_needs if p_needs != null else needs_sim
	var is_preserved := (rkind != "fresh_unsalted_fish")
	var spoilage_bp := compute_fish_spoilage_bp(is_preserved, storage_days)
	var spoiled := spoilage_bp >= 7500 or ((not is_preserved) and storage_days > FRESH_FISH_SHELF_DAYS)

	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var food_poisoning := false
	var needs_res: Dictionary = {}

	if spoiled:
		food_poisoning = true
		st["food_poisoning_incidents"] = int(st["food_poisoning_incidents"]) + 1
		if eff_needs != null:
			eff_needs.register_slot(player_slot)
			var f_before := eff_needs.state_of(player_slot)
			var em := eff_needs.eat_meal(player_slot, 6.0, true, {}, current_tick, settlement_id)
			var sick := bool(em.get("food_sickness", false))
			if not sick and eff_needs.mode == FullNeedsDiseaseSim.MODE_FULL:
				# Deterministic live FullNeedsDiseaseSim exposure via canonical public API (`p = 1.0`)
				var ex := eff_needs.expose_slot(player_slot, "swamp_ague", 1.0, current_tick + 11, settlement_id)
				sick = bool(ex.get("contracted", false)) or (eff_needs.state_of(player_slot)["diseases"] as Dictionary).has("swamp_ague")
			eff_needs.tick_hours(player_slot, 0.0, {"tick": current_tick, "settlement_id": settlement_id})
			var f_after := eff_needs.state_of(player_slot)
			needs_res = {
				"hunger_before": float(f_before["hunger"]),
				"hunger_after": float(f_after["hunger"]),
				"food_sickness": sick,
				"food_poisoning": true,
				"active_diseases": (f_after["diseases"] as Dictionary).keys(),
			}
		var p_msg := "FOOD POISONING from spoiled unsalted fish (%d days old, >4d shelf-life)! Cure fish with salt & alder smoke for 180-day storage!" % storage_days
		_push_salt_notice(player_slot, "event.FeastSickness", settlement_id, p_msg, 0.90, true)
		_record_hazard(player_slot, 0, "food_poisoning", storage_days, p_msg)
		_log_command(player_slot, &"saltworks_consume_or_provision_rations", 0,
			"FOOD POISONING: spoiled %s at %dd (spoilage=%d bp)" % [rkind, storage_days, spoilage_bp])
		return {
			"ok": true,
			"ration_kind": rkind,
			"is_preserved": false,
			"storage_days": storage_days,
			"shelf_life_days": FRESH_FISH_SHELF_DAYS,
			"spoilage_bp": spoilage_bp,
			"spoiled": true,
			"food_poisoning": food_poisoning,
			"needs": needs_res,
		}

	# Safe preserved or day-1 fresh ration -> nourishes live FullNeedsDiseaseSim with winter endurance buff!
	st["safe_rations_consumed"] = int(st["safe_rations_consumed"]) + servings
	if eff_needs != null:
		eff_needs.register_slot(player_slot)
		var f_before := eff_needs.state_of(player_slot)
		var buff := {
			"id": "hanseatic_preserved_fish",
			"label": "Salted Herring & Smoked Stockfish Ration",
			"stamina_bonus": 0.22,
			"warmth_bonus": 0.26,
			"remaining_hours": 10.0,
		}
		var em := eff_needs.eat_meal(player_slot, 50.0, false, buff, current_tick, settlement_id)
		eff_needs.tick_hours(player_slot, 0.0, {"tick": current_tick, "settlement_id": settlement_id})
		var f_after := eff_needs.state_of(player_slot)
		needs_res = {
			"hunger_before": float(f_before["hunger"]),
			"hunger_after": float(f_after["hunger"]),
			"stamina_mult_before": float(f_before["stamina_regen_mult"]),
			"stamina_mult_after": float(f_after["stamina_regen_mult"]),
			"cooked_buffs_count": (f_after["cooked_buffs"] as Array).size(),
			"food_sickness": bool(em.get("food_sickness", false)),
			"food_poisoning": false,
			"active_diseases": (f_after["diseases"] as Dictionary).keys(),
		}

	_log_command(player_slot, &"saltworks_consume_or_provision_rations", 0,
		"Provisioned safe %s at %dd (spoilage=%d bp, servings=%d)" % [rkind, storage_days, spoilage_bp, servings])
	return {
		"ok": true,
		"ration_kind": rkind,
		"is_preserved": is_preserved,
		"storage_days": storage_days,
		"shelf_life_days": CURED_FISH_SHELF_DAYS if is_preserved else FRESH_FISH_SHELF_DAYS,
		"spoilage_bp": spoilage_bp,
		"spoiled": false,
		"food_poisoning": false,
		"servings": servings,
		"needs": needs_res,
	}


# ===================================================================== 7. Hanseatic Herring Fair, Winter Siege & Wilderness Expedition Supply Contracts

@warning_ignore("integer_division")
func fulfill_hanseatic_or_siege_contract(
	player_slot: int,
	site_id: int,
	contract_kind: String,
	cask_units: int,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not sites.has(site_id):
		return {"ok": false, "error": "unknown_site"}
	if cask_units <= 0:
		return {"ok": false, "error": "invalid_cask_units"}

	var ckind := contract_kind.strip_edges().to_lower()
	if ckind != "hanseatic_herring_fair" and ckind != "winter_siege_garrison" and ckind != "wilderness_expedition":
		return {"ok": false, "error": "unknown_contract_kind:%s" % ckind}

	var site: Dictionary = sites[site_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var c_sid := int(site["chronicle_settlement_id"])

	# Only Crown-branded Gabelle-paid Herring Casks may fulfill Hanseatic Fair & Siege contracts!
	if int(st["crown_herring_casks"]) < cask_units:
		return {
			"ok": false,
			"error": "insufficient_crown_herring_casks",
			"available": int(st["crown_herring_casks"]),
			"requested": cask_units,
		}

	var bonus_bp := HANSEATIC_FAIR_BONUS_BP if ckind == "hanseatic_herring_fair" else (WINTER_SIEGE_BONUS_BP if ckind == "winter_siege_garrison" else EXPEDITION_BONUS_BP)
	# Live M8EconomySiege integration: an active siege boosts garrison demand premium!
	var siege_active := false
	if m8_economy != null and ckind == "winter_siege_garrison":
		var st_siege := m8_economy.get_siege_status(c_sid)
		if bool(st_siege.get("under_siege", false)):
			siege_active = true
			bonus_bp += 1500

	var base_gross := cask_units * HERRING_CASK_BASE_VALUE_CP
	var market_mult := clampi(int(site["fish_index_bp"]), 8500, 15500)
	var gross_cp := (((base_gross * market_mult) / BPS_MAX) * bonus_bp) / BPS_MAX
	var gabelle_excise_cp := (gross_cp * CROWN_GABELLE_RATE_BP) / BPS_MAX
	var net_owner_cp := gross_cp - gabelle_excise_cp

	st["crown_herring_casks"] = int(st["crown_herring_casks"]) - cask_units
	st["coin_cp"] = int(st["coin_cp"]) + net_owner_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_owner_cp
	st["gabelle_tax_paid_cp"] = int(st["gabelle_tax_paid_cp"]) + gabelle_excise_cp
	crown_treasury_cp += gabelle_excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_owner_cp)

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1
	var contract_id := _alloc_contract_id(player_slot, site_id)

	var crec := {
		"contract_id": contract_id,
		"owner_slot": player_slot,
		"site_id": site_id,
		"settlement_name": String(site["settlement_name"]),
		"contract_kind": ckind,
		"cask_units": cask_units,
		"endurance_days": WINTER_SIEGE_BENCHMARK_DAYS,
		"spoilage_bp": 0,
		"siege_active": siege_active,
		"gross_revenue_cp": gross_cp,
		"gabelle_tax_cp": gabelle_excise_cp,
		"net_owner_cp": net_owner_cp,
		"fulfilled_tick": current_tick,
		"fulfilled_year": current_year,
	}
	contracts[contract_id] = crec
	(st["contract_ids"] as Array).append(contract_id)

	_push_salt_notice(player_slot, "deed.Trade", c_sid,
		"Delivered %d Crown-branded Hanseatic Herring Casks (%s @ %s — 0%% 90d spoilage): gross %d cp, Crown Gabelle %d cp, net +%d cp!" % [
			cask_units, ckind, String(site["settlement_name"]), gross_cp, gabelle_excise_cp, net_owner_cp
		], 0.80, false)
	_log_command(player_slot, &"saltworks_fulfill_hanseatic_or_siege_contract", site_id,
		"Fulfilled %s (%d casks): gross=%d cp, gabelle=%d cp, net=%d cp" % [ckind, cask_units, gross_cp, gabelle_excise_cp, net_owner_cp])
	return {
		"ok": true,
		"contract_id": contract_id,
		"contract_kind": ckind,
		"cask_units": cask_units,
		"endurance_days": WINTER_SIEGE_BENCHMARK_DAYS,
		"spoilage_bp": 0,
		"siege_active": siege_active,
		"gross_revenue_cp": gross_cp,
		"gabelle_tax_cp": gabelle_excise_cp,
		"net_owner_cp": net_owner_cp,
		"contract": crec.duplicate(true),
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_saltworks_item(
	ledger: ItemLedger,
	slot_id: int,
	item_kind: String,
	disp_name: String,
	row: Dictionary,
	promotion_reason: String,
	origin_place: String,
	weight_kg: float,
	volume_l: float
) -> int:
	if ledger == null or not ledger.is_slot_active(slot_id):
		return 0
	var sl: Dictionary = slots[slot_id]
	var ldst: Dictionary = ledger.slot_state(slot_id)
	var item_id := ledger._alloc_item_id(slot_id)
	var full_row := row.duplicate(true)
	full_row["display_name"] = disp_name
	var tick_now := maxi(current_tick, ledger.current_tick)
	var item := ItemModel.create_loot_unique(item_id, item_kind, full_row, {
		"world_seed": world_seed,
		"maker_id": int(sl["person_id"]),
		"maker_name": String(sl["name"]),
		"origin_settlement": origin_place,
		"display_name": disp_name,
		"weight_kg": weight_kg,
		"volume_l": volume_l,
		"year": current_year,
		"tick": tick_now,
		"owner_of_record": int(sl["person_id"]),
		"holder_id": int(sl["person_id"]),
		"looter_name": String(sl["name"]),
		"found_place": origin_place,
	})
	item.promote(promotion_reason, tick_now, current_year, int(sl["person_id"]), String(sl["name"]), origin_place)
	(ldst["items"] as Dictionary)[item_id] = item
	ledger._track_promotion(ldst, item_id)
	ledger._recompute_encumbrance(ldst)
	return item_id


func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_salt_notice(
	player_slot: int,
	kind: String,
	settlement_id: int,
	text: String,
	importance: float,
	immediate_toast: bool
) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "none"}
	var eid := next_event_seq
	next_event_seq += 1
	var ctx := {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000 + eid * 4000,
		"importance": importance,
		"player_caused": false,
		"in_settlement": true,
		"witnessed": true,
		"toast_when_override": immediate_toast,
		"text": text,
	}
	if kind.begins_with("deed."):
		return notice_feed.push_deed(player_slot, kind, ctx)
	return notice_feed.push_event(player_slot, kind, ctx)


func _record_hazard(player_slot: int, site_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"site_id": site_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, site_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"site_id": site_id,
		"summary": summary,
	})


# ===================================================================== 8. Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`, ZERO save_audit.py reserved names!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


static func _export_hex_table(tbl: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: int in _sorted_int_keys(tbl):
		out[RealmRng.to_hex64(k)] = (tbl[k] as Dictionary).duplicate(true)
	return out


static func _import_hex_table(raw_v: Variant, id_field: String, label: String) -> Dictionary:
	if not (raw_v is Dictionary):
		return {"ok": false, "error": "corrupt_%s_table" % label}
	var out: Dictionary = {}
	for hk: String in _sorted_str_keys(raw_v as Dictionary):
		var ev: Variant = (raw_v as Dictionary)[hk]
		if not (ev is Dictionary):
			return {"ok": false, "error": "corrupt_%s_entry:%s" % [label, hk]}
		var ed: Dictionary = (ev as Dictionary).duplicate(true)
		var eid := int(ed.get(id_field, 0))
		if RealmRng.to_hex64(eid) != hk:
			return {"ok": false, "error": "%s_key_mismatch:%s" % [label, hk]}
		out[eid] = ed
	return {"ok": true, "table": out}


## Exports complete pure-integer lossless $i64 state dictionary (all Dictionary keys strictly Strings).
func export_state_dict() -> Dictionary:
	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_site_seq": next_site_seq,
		"next_harvest_seq": next_harvest_seq,
		"next_smoke_seq": next_smoke_seq,
		"next_cask_seq": next_cask_seq,
		"next_loaf_seq": next_loaf_seq,
		"next_contract_seq": next_contract_seq,
		"next_event_seq": next_event_seq,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"site_order": site_order.duplicate(),
		"sites": _export_hex_table(sites),
		"harvest_runs": _export_hex_table(harvest_runs),
		"smoke_batches": _export_hex_table(smoke_batches),
		"crown_casks": _export_hex_table(crown_casks),
		"saltern_loaves": _export_hex_table(saltern_loaves),
		"contracts": _export_hex_table(contracts),
		"slots": sl_out,
		"gabelle_docket": gabelle_docket.duplicate(true),
		"hazard_log": hazard_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


## Strictly validates & restores lossless `$i64` state from an exported dictionary.
func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var r_si := _import_hex_table(snap.get("sites", {}), "site_id", "sites")
	if not bool(r_si["ok"]):
		return r_si
	var r_hr := _import_hex_table(snap.get("harvest_runs", {}), "harvest_id", "harvest_runs")
	if not bool(r_hr["ok"]):
		return r_hr
	var r_sm := _import_hex_table(snap.get("smoke_batches", {}), "batch_id", "smoke_batches")
	if not bool(r_sm["ok"]):
		return r_sm
	var r_ck := _import_hex_table(snap.get("crown_casks", {}), "cask_id", "crown_casks")
	if not bool(r_ck["ok"]):
		return r_ck
	var r_lf := _import_hex_table(snap.get("saltern_loaves", {}), "loaf_id", "saltern_loaves")
	if not bool(r_lf["ok"]):
		return r_lf
	var r_ct := _import_hex_table(snap.get("contracts", {}), "contract_id", "contracts")
	if not bool(r_ct["ok"]):
		return r_ct

	var new_slots: Dictionary = {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk: String in _sorted_str_keys(sl_in as Dictionary):
		if not sk.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % sk}
		var sl := sk.to_int()
		var sd_v: Variant = (sl_in as Dictionary)[sk]
		if not (sd_v is Dictionary):
			return {"ok": false, "error": "corrupt_slot_entry:%s" % sk}
		new_slots[sl] = (sd_v as Dictionary).duplicate(true)

	world_seed = int(snap.get("world_seed", world_seed))
	current_tick = int(snap.get("current_tick", 0))
	current_year = int(snap.get("current_year", 1))
	current_day = int(snap.get("current_day", 1))
	next_site_seq = int(snap.get("next_site_seq", 1))
	next_harvest_seq = int(snap.get("next_harvest_seq", 1))
	next_smoke_seq = int(snap.get("next_smoke_seq", 1))
	next_cask_seq = int(snap.get("next_cask_seq", 1))
	next_loaf_seq = int(snap.get("next_loaf_seq", 1))
	next_contract_seq = int(snap.get("next_contract_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	site_order.clear()
	for sv in (snap.get("site_order", []) as Array):
		site_order.append(int(sv))

	sites = r_si["table"]
	harvest_runs = r_hr["table"]
	smoke_batches = r_sm["table"]
	crown_casks = r_ck["table"]
	saltern_loaves = r_lf["table"]
	contracts = r_ct["table"]
	slots = new_slots

	gabelle_docket.clear()
	for gv in (snap.get("gabelle_docket", []) as Array):
		if gv is Dictionary:
			gabelle_docket.append((gv as Dictionary).duplicate(true))

	hazard_log.clear()
	for hv in (snap.get("hazard_log", []) as Array):
		if hv is Dictionary:
			hazard_log.append((hv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs SaltworksFisherySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot saltworks purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "saltworks_fishery_save") -> Dictionary:
	var slot_list: Array[int] = _sorted_int_keys(slots)
	if ledger != null:
		for lsl: int in ledger.active_slots():
			if not (lsl in slot_list):
				slot_list.append(lsl)
	slot_list.sort()
	var slot_count := maxi(1, (slot_list[slot_list.size() - 1] + 1) if not slot_list.is_empty() else 1)

	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": "fantasy",
		"registry_hash": RealmRng.hash_string("saltworks_fishery_v1"),
		"game_build": "realmgdx-saltworks-fishery-1",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": slot_count,
		"label": label,
	}

	var chunks: Array = []
	chunks.append(SaveGame.make_chunk("KNOB", PackedByteArray([1, 0, 0, 0])))
	chunks.append(SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slot_list)))

	if ledger != null:
		var l_secs := ledger.to_ldgr_sections()
		if not l_secs.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", l_secs))

	var econ_sections: Array = []
	for sl: int in _sorted_int_keys(slots):
		econ_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-saltworks-fishery-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into SaltworksFisherySim (+ optional ItemLedger).
static func unpack_format3_envelope(data: PackedByteArray, target_ledger: ItemLedger = null) -> Dictionary:
	var env_res := SaveGame.read_envelope(data)
	if not bool(env_res["ok"]):
		return {
			"ok": false,
			"code": String(env_res.get("code", "envelope_error")),
			"error": String(env_res.get("error", "envelope_read_failed")),
			"sim": null,
		}
	var env: Dictionary = env_res["envelope"]
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not chunks_by_tag.has("ECON"):
		return {"ok": false, "code": "missing_econ", "error": "ECON chunk missing", "sim": null}

	var econ_chunk: Dictionary = chunks_by_tag["ECON"]
	var dsecs: Dictionary = econ_chunk.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not dsecs.has(shared_key):
		return {"ok": false, "code": "missing_shared", "error": "ECON missing shared section 255", "sim": null}

	var sim := SaltworksFisherySim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	for sl: int in _sorted_int_keys(sim.slots):
		var sk := str(sl)
		if dsecs.has(sk):
			var ssec: Dictionary = dsecs[sk]
			if ssec.has("slot_state") and ssec["slot_state"] is Dictionary:
				sim.slots[sl] = (ssec["slot_state"] as Dictionary).duplicate(true)

	var ledger_restored := false
	if target_ledger != null and chunks_by_tag.has("LDGR"):
		var l_res := target_ledger.load_ldgr_chunk(chunks_by_tag["LDGR"])
		if not bool(l_res["ok"]):
			return {"ok": false, "code": "ldgr_failed", "error": String(l_res["error"]), "sim": null}
		ledger_restored = true

	return {
		"ok": true,
		"code": "",
		"error": "",
		"sim": sim,
		"ledger_restored": ledger_restored,
		"header": env.get("header", {}),
	}
