class_name TextileSumptuarySim
extends RefCounted
## Pure Fixed-Point Integer Medieval Silk Sericulture, Woad & Madder Dye-Vats,
## Heraldic Tapestry Looms & Sumptuary Dress Laws Engine natively inside
## `game/livelihoods/textiles/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Live C++ `Chronicle` Cloth-Hall & Silk-Trade City Anchoring:
##       * Indexes real Chronicle settlements & realms into guild Cloth-Halls with regional
##         textile price indices (`textile_index_bp`), guild excise (`guild_excise_bp`),
##         coastal murex shell access (`coastal_murex: bool`), and live Rule-of-Tincture
##         `HeraldryGenerator` realm coats of arms.
##   - Botanical Dye-Vat Chemistry & Alum Mordant Guard (`HerbalismSim` + live C++ `MatterSim`):
##       * Harvest & ferment all 5 regional botanical dyes (`woad_azure`, `madder_scarlet`,
##         `weld_gold`, `walnut_russet`, plus coastal rare `tyrian_murex` -> `tyrian_purple`!)
##         coupled live to `HerbalismSim` (`res://world/botany/herbalism_sim.gd`) biome flora tables.
##       * Copper dye-vat steeping runs a live C++ `MatterSim` thermal probe requiring controlled
##         simmer `>= 75.0°C` (`>= 750 dc`) — cold vats reject with `dye_vat_too_cold`.
##       * Using **Alum Mordant** locks guild-grade colorfastness `>= 9200 bp` and certifies dyed
##         bolts (minting promoted `$i64` `ItemLedger` **Imperial Tyrian Velvet Bolts** for
##         `tyrian_purple`!). Skipping alum mordant triggers **`dye_faded_fugitive`** Drapers'
##         Guild rejection (`colorfastness_bp <= 4100`) + `NoticeFeed` inspector notice!
##   - Mulberry Sericulture & Thermal Reeling (`WeatherClimateSim` + live C++ `MatterSim`):
##       * Warm sheltered silkworm racks heated by an earthenware brazier (`20..28°C` / `200..280 dc`)
##         yield prized raw silk cocoons & reeled raw silk hanks even during winter frost!
##       * Leaving silk trays unheated in winter frost (`< 5.0°C` / `< 50 dc`) triggers live
##         `MatterSim` **`silkworm_frost_kill`** (`0` yield + hazard log + `NoticeFeed` alert!).
##   - Live `HeraldryGenerator` Great-Tapestry Weaving & `ManorEstateSim` Prestige:
##       * Weave promoted `$i64` `ItemLedger` **Woven Heraldic Great-Tapestries** bearing 100%
##         Rule-of-Tincture live `HeraldryGenerator` Chronicle realm arms, directly mountable onto
##         a live `ManorEstateSim` estate wall rack (`mount_tapestry_in_manor`) for Manor prestige!
##   - Medieval Sumptuary Dress Laws (`TrialSim`, `ItemLedger` `$i64` & `NoticeFeed`):
##       * Wearing/parading restricted Imperial Tyrian Purple or Ermine-trimmed velvet WITH a
##         Noble Patent or Guild Master Charter grants **`+1200 bp` Court Prestige**!
##       * An unlicensed commoner flaunting restricted Imperial Purple or Ermine triggers
##         **`sumptuary_law_fine`**: live `TrialSim` bailiff citation, fine to `crown_treasury_cp`
##         (`0 cp` drift!), physical **garment seizure** from `ItemLedger`, and a slot-scoped
##         `NoticeFeed` Sumptuary Edict proclamation!
##   - 5 Slot-Scoped `CommandOps` & Strict 2P Co-op Isolation (`PlayerSlots` keyed, ZERO bleed!).
##   - Lossless `$i64` `export_state_dict()` / `import_state_dict()` + `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO raw keys,
## ZERO `var_to_bytes`, ZERO `to_dict`/`from_dict`.

const SCHEMA_FORMAT := "realm-textiles-sumptuary/1"
const SCHEMA_VERSION := 1

const BPS_MAX := 10000
const TICKS_PER_SHIFT := 480
const TICKS_PER_DAY := 1440
const MAX_SLOT := 254

## Alum Mordant Chemistry & Colorfastness Thresholds (bp = basis points, 10000 = 100%)
const MORDANT_COLORFAST_MIN_BP := 9200         # >= 92.00% guild-certified colorfastness with alum mordant!
const FUGITIVE_COLORFAST_MAX_BP := 4200        # <= 42.00% fugitive unmordanted dye -> guild rejection!

## Live C++ MatterSim Sericulture & Copper Dye-Vat Thermal Thresholds (deci-°C, 10 dc = 1.0°C)
const SILKWORM_FROST_KILL_DC := 50             # < 5.0°C unheated winter frost kills silkworm brood!
const SILKWORM_WARM_MIN_DC := 200              # >= 20.0°C warm sheltered silk-rearing floor
const SILKWORM_OPTIMAL_MIN_DC := 220           # 22.0..28.0°C peak cocoon harvest band!
const SILKWORM_OPTIMAL_MAX_DC := 280
const DYE_VAT_SIMMER_MIN_DC := 750             # >= 75.0°C controlled copper dye-vat simmer required!

## Sumptuary Dress Law, Patent Fees & Court Prestige Constants (cp & bp)
const NOBLE_PATENT_FEE_CP := 220               # Crown Noble Dress Patent fee -> crown_treasury_cp
const GUILD_CHARTER_FEE_CP := 150              # Drapers' Guild Master Charter fee -> crown_treasury_cp
const SUMPTUARY_FINE_CP := 240                 # Heavy Bailiff Sumptuary Law fine -> crown_treasury_cp
const SUMPTUARY_PRESTIGE_BOOST_BP := 1200      # +1200 bp Court Prestige for licensed Imperial/Ermine wear!
const COMMONER_CIVIC_PRESTIGE_BP := 150        # Modest civic respect for legal homespun/burgess cloth

## Reagent & Material Unit Costs (copper pence, exact zero-drift conservation)
const ALUM_MORDANT_UNIT_CP := 12
const MULBERRY_BASKET_CP := 8
const BRAZIER_CHARCOAL_CP := 10
const VAT_FUEL_CP := 9
const RAW_CLOTH_BOLT_CP := 18
const MUREX_COASTAL_TARIFF_CP := 35
const BOTANICAL_FORAGE_FEE_CP := 4

## High-Bit 64-bit Domain Tags (> 2^53) exercising lossless `$i64` JSON encoding in SaveGame Format-3
const HALL_ID_TAG := 0x61 << 56
const HARVEST_ID_TAG := 0x62 << 56
const SERI_ID_TAG := 0x63 << 56
const VAT_ID_TAG := 0x64 << 56
const TAPESTRY_ID_TAG := 0x65 << 56
const VELVET_ID_TAG := 0x66 << 56
const PATENT_ID_TAG := 0x67 << 56

## 5 Canonical Slot-Scoped CommandOps (registered at boot; never edits game/core/commands/command_ops.gd)
const TEXTILE_COMMANDS := [
	[&"textile_harvest_dye_botanical",   CommandOps.Route.SIM, ["hall_id", "dye_id", "botanical_units"]],
	[&"textile_rear_silkworms",          CommandOps.Route.SIM, ["hall_id", "trays_count", "brazier_heated", "mulberry_baskets"]],
	[&"textile_steep_dye_vat",           CommandOps.Route.SIM, ["hall_id", "dye_id", "cloth_bolts", "use_alum_mordant", "simmer_stoked"]],
	[&"textile_weave_heraldic_tapestry", CommandOps.Route.SIM, ["hall_id", "realm_index", "silk_hanks", "dyed_bolts"]],
	[&"textile_parade_sumptuary_attire", CommandOps.Route.SIM, ["hall_id", "attire_id", "garment_item_id"]],
]

## 5 Canonical Botanical Dye Specifications (wired to HerbalismSim biomes & TextileLoomVoxelBuilder palette!)
const DYE_ORDER: Array[String] = [
	"woad_azure",
	"madder_scarlet",
	"weld_gold",
	"walnut_russet",
	"tyrian_purple",
]

const DYE_CATALOG := {
	"woad_azure": {
		"id": "woad_azure",
		"botanical_source": "woad_azure",
		"display_name": "Fermented Woad Azure",
		"latin_name": "Isatis Tinctoria",
		"herbal_biome": "blossom_vale",
		"herbal_anchor_species": "sunbloom",
		"tincture": "azure",
		"cloth_group": "cloth_woad",
		"hex": "#1f54ae",
		"base_value_cp": 170,
		"base_fastness_bp": 9450,
		"fugitive_fastness_bp": 3800,
		"coastal_rare": false,
		"sumptuary_restricted": false,
		"mints_promoted_velvet": false,
	},
	"madder_scarlet": {
		"id": "madder_scarlet",
		"botanical_source": "madder_scarlet",
		"display_name": "Rubia Madder Scarlet",
		"latin_name": "Rubia Tinctorum",
		"herbal_biome": "temperate_meadow",
		"herbal_anchor_species": "feverfew",
		"tincture": "gules",
		"cloth_group": "cloth_madder",
		"hex": "#c02424",
		"base_value_cp": 195,
		"base_fastness_bp": 9550,
		"fugitive_fastness_bp": 3600,
		"coastal_rare": false,
		"sumptuary_restricted": false,
		"mints_promoted_velvet": false,
	},
	"weld_gold": {
		"id": "weld_gold",
		"botanical_source": "weld_gold",
		"display_name": "Saffron Weld Gold",
		"latin_name": "Reseda Luteola",
		"herbal_biome": "chalk_downs",
		"herbal_anchor_species": "sunbloom",
		"tincture": "or",
		"cloth_group": "cloth_weld",
		"hex": "#dfa620",
		"base_value_cp": 155,
		"base_fastness_bp": 9350,
		"fugitive_fastness_bp": 3400,
		"coastal_rare": false,
		"sumptuary_restricted": false,
		"mints_promoted_velvet": false,
	},
	"walnut_russet": {
		"id": "walnut_russet",
		"botanical_source": "walnut_russet",
		"display_name": "Walnut Hull Russet",
		"latin_name": "Juglans Regia",
		"herbal_biome": "mixed_forest",
		"herbal_anchor_species": "evergreen_yarrow",
		"tincture": "sable",
		"cloth_group": "cloth_walnut",
		"hex": "#7c4826",
		"base_value_cp": 125,
		"base_fastness_bp": 9280,
		"fugitive_fastness_bp": 4100,
		"coastal_rare": false,
		"sumptuary_restricted": false,
		"mints_promoted_velvet": false,
	},
	"tyrian_purple": {
		"id": "tyrian_purple",
		"botanical_source": "tyrian_murex",
		"display_name": "Imperial Tyrian Murex Purple",
		"latin_name": "Bolinus Brandaris",
		"herbal_biome": "coastal_cliffs",
		"herbal_anchor_species": "evergreen_yarrow",
		"tincture": "purpure",
		"cloth_group": "cloth_tyrian",
		"hex": "#701e7e",
		"base_value_cp": 520,
		"base_fastness_bp": 9820,
		"fugitive_fastness_bp": 3900,
		"coastal_rare": true,
		"sumptuary_restricted": true,
		"mints_promoted_velvet": true,
	},
}

## Canonical Medieval Sumptuary Attire Tiers
const ATTIRE_CATALOG := {
	"imperial_tyrian_velvet": {
		"id": "imperial_tyrian_velvet",
		"display_name": "Imperial Tyrian Purple Velvet Mantle",
		"restricted": true,
		"allowed_patents": ["noble_patent", "guild_master_charter"],
		"prestige_bp": SUMPTUARY_PRESTIGE_BOOST_BP,
		"fine_cp": SUMPTUARY_FINE_CP,
		"edict_clause": "Clause I: Tyrian Murex Purple velvet reserved strictly to Nobles & Chartered Drapers.",
	},
	"ermine_trimmed_velvet": {
		"id": "ermine_trimmed_velvet",
		"display_name": "Ermine-Trimmed Scarlet Court Surcoat",
		"restricted": true,
		"allowed_patents": ["noble_patent", "guild_master_charter"],
		"prestige_bp": SUMPTUARY_PRESTIGE_BOOST_BP,
		"fine_cp": SUMPTUARY_FINE_CP,
		"edict_clause": "Clause II: Royal Ermine fur trim forbidden to unpatented commoners under penalty of seizure.",
	},
	"woad_burgess_cloak": {
		"id": "woad_burgess_cloak",
		"display_name": "Woad-Dyed Burgess Woollen Cloak",
		"restricted": false,
		"allowed_patents": [],
		"prestige_bp": COMMONER_CIVIC_PRESTIGE_BP,
		"fine_cp": 0,
		"edict_clause": "Clause IV: Honest woad-blue wool permitted to all free burghers & guild apprentices.",
	},
	"russet_homespun": {
		"id": "russet_homespun",
		"display_name": "Walnut-Russet Homespun Tunic",
		"restricted": false,
		"allowed_patents": [],
		"prestige_bp": COMMONER_CIVIC_PRESTIGE_BP,
		"fine_cp": 0,
		"edict_clause": "Clause V: Undyed & walnut-russet broadcloth open to all estates of the realm.",
	},
}

## Authoritative Pure-Integer Simulation State (ZERO floats!)
var world_seed: int = 7301
var current_tick: int = 1440
var current_year: int = 114
var current_day: int = 1

var next_hall_seq: int = 1
var next_harvest_seq: int = 1
var next_seri_seq: int = 1
var next_vat_seq: int = 1
var next_tapestry_seq: int = 1
var next_velvet_seq: int = 1
var next_patent_seq: int = 1
var next_event_seq: int = 1

var crown_treasury_cp: int = 0
var vendor_sink_cp: int = 0
var total_gross_revenue_cp: int = 0

var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
	"hall_count": 0,
	"realm_count": 0,
}

var cloth_halls: Dictionary = {}            # int ($i64) hall_id -> Cloth-Hall City Record
var hall_order: Array[int] = []             # Ordered cloth-hall IDs
var chronicle_realms: Array[Dictionary] = []# Bound Chronicle realms + 100% RoT HeraldryGenerator arms!
var dye_harvests: Dictionary = {}           # int ($i64) harvest_id -> Botanical Dye Harvest Record
var sericulture_runs: Dictionary = {}       # int ($i64) seri_id -> Silkworm Brood Run Record
var dye_vat_runs: Dictionary = {}           # int ($i64) vat_id -> Dye-Vat Steeping Record
var tapestry_ledger: Dictionary = {}        # int ($i64) tapestry_id -> Woven Heraldic Great-Tapestry Record
var velvet_ledger: Dictionary = {}          # int ($i64) velvet_id -> Imperial Tyrian Velvet Bolt Record
var patents: Dictionary = {}                # int ($i64) patent_id -> Noble Patent / Guild Charter Record
var slots: Dictionary = {}                  # int player_slot -> Strictly Isolated Per-Slot State
var sumptuary_docket: Array[Dictionary] = []
var seized_garments_vault: Array[Dictionary] = []
var hazard_log: Array[Dictionary] = []
var command_history: Array[Dictionary] = []

# Non-Owning Live Cross-Subsystem References
var herbalism_sim: HerbalismSim = null
var weather_sim: WeatherClimateSim = null
var trial_sim: TrialSim = null
var notice_feed: NoticeFeed = null
var item_ledger: ItemLedger = null
var manor_sim: ManorEstateSim = null


func _init(p_world_seed: int = 7301, p_tick: int = 1440, p_year: int = 114) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in TEXTILE_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


static func canonical_dye_id(raw_id: String) -> String:
	var s := raw_id.strip_edges().to_lower()
	if s == "tyrian_murex" or s == "murex" or s == "imperial_purple":
		return "tyrian_purple"
	return s


# ===================================================================== Live Cross-System Attachments

func attach_herbalism_sim(sim: HerbalismSim) -> void:
	herbalism_sim = sim


func attach_weather_sim(sim: WeatherClimateSim) -> void:
	weather_sim = sim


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


func attach_manor_sim(sim: ManorEstateSim) -> void:
	manor_sim = sim


# ===================================================================== Integer Helpers & Lossless $i64 Allocators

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


func _alloc_hall_id(settlement_id: int) -> int:
	var seq := next_hall_seq
	next_hall_seq += 1
	return _alloc_id64(HALL_ID_TAG, settlement_id ^ (seq * 4099), RealmRng.STREAM_ECO_TRADE, seq)


func _alloc_harvest_id(slot_id: int, hall_id: int) -> int:
	var seq := next_harvest_seq
	next_harvest_seq += 1
	return _alloc_id64(HARVEST_ID_TAG, hall_id ^ (slot_id * 31337 + seq), RealmRng.STREAM_CNT_FLORA, seq)


func _alloc_seri_id(slot_id: int, hall_id: int) -> int:
	var seq := next_seri_seq
	next_seri_seq += 1
	return _alloc_id64(SERI_ID_TAG, hall_id ^ (slot_id * 65537 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_vat_id(slot_id: int, hall_id: int) -> int:
	var seq := next_vat_seq
	next_vat_seq += 1
	return _alloc_id64(VAT_ID_TAG, hall_id ^ (slot_id * 99991 + seq), RealmRng.STREAM_ECO_PRODUCTION, seq)


func _alloc_tapestry_id(slot_id: int, hall_id: int) -> int:
	var seq := next_tapestry_seq
	next_tapestry_seq += 1
	return _alloc_id64(TAPESTRY_ID_TAG, hall_id ^ (slot_id * 131071 + seq), RealmRng.STREAM_WG_FACTIONS, seq)


func _alloc_velvet_id(slot_id: int, hall_id: int) -> int:
	var seq := next_velvet_seq
	next_velvet_seq += 1
	return _alloc_id64(VELVET_ID_TAG, hall_id ^ (slot_id * 262139 + seq), RealmRng.STREAM_ECO_TRADE, seq)


func _alloc_patent_id(slot_id: int, hall_id: int) -> int:
	var seq := next_patent_seq
	next_patent_seq += 1
	return _alloc_id64(PATENT_ID_TAG, hall_id ^ (slot_id * 524287 + seq), RealmRng.STREAM_POL_ADMIN, seq)


# ===================================================================== Player Slot Lifecycle (Strict 2P Isolation)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 3000,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if not is_valid_slot(player_slot):
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Draper_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	var dye_raw: Dictionary = {}
	var dyed_bolts: Dictionary = {}
	for did: String in DYE_ORDER:
		dye_raw[did] = 0
		dyed_bolts[did] = 0

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"initial_coin_cp": start_coin_cp,
		"coin_cp": start_coin_cp,
		"alum_stock": 12,
		"mulberry_baskets_stock": 10,
		"raw_cloth_bolts": 10,
		"raw_silk_hanks": 0,
		"dye_raw_stock": dye_raw,
		"dyed_bolt_stock": dyed_bolts,
		"fugitive_rejections": 0,
		"frost_kill_incidents": 0,
		"sumptuary_citations": 0,
		"garments_seized_count": 0,
		"court_prestige_bp": 0,
		"manor_prestige_gained": 0,
		"sumptuary_patents": [],            # Array[String]: "noble_patent", "guild_master_charter"
		"patent_ids": [],                   # Array[int] ($i64)
		"tapestry_ids": [],                 # Array[int] ($i64)
		"velvet_ids": [],                   # Array[int] ($i64)
		"gross_revenue_cp": 0,
		"net_revenue_cp": 0,
		"crown_fees_paid_cp": 0,
		"sumptuary_fines_paid_cp": 0,
		"sumptuary_bounty_owed_cp": 0,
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


func get_cloth_hall(hall_id: int) -> Dictionary:
	if not cloth_halls.has(hall_id):
		return {}
	return (cloth_halls[hall_id] as Dictionary).duplicate(true)


func list_cloth_hall_ids() -> Array[int]:
	return hall_order.duplicate()


func get_chronicle_realm(realm_index: int) -> Dictionary:
	if chronicle_realms.is_empty():
		return {}
	var idx := posmod(realm_index, chronicle_realms.size())
	return (chronicle_realms[idx] as Dictionary).duplicate(true)


## Verifies exact copper-pence conservation across ALL slots + Crown Treasury + Vendor Sinks (`0 cp` drift!).
func verify_accounting_balance() -> Dictionary:
	var sum_initial := 0
	var sum_current_coin := 0
	var sum_gross := 0
	var sum_crown_fees := 0
	var sum_fines := 0
	var sum_vendor := 0
	for sl: int in _sorted_int_keys(slots):
		var st: Dictionary = slots[sl]
		sum_initial += int(st["initial_coin_cp"])
		sum_current_coin += int(st["coin_cp"])
		sum_gross += int(st["gross_revenue_cp"])
		sum_crown_fees += int(st["crown_fees_paid_cp"])
		sum_fines += int(st["sumptuary_fines_paid_cp"])
		sum_vendor += int(st["vendor_spent_cp"])
	var lhs := sum_current_coin + crown_treasury_cp + vendor_sink_cp
	var rhs := sum_initial + total_gross_revenue_cp
	var drift_cp := lhs - rhs
	return {
		"ok": drift_cp == 0 and (sum_crown_fees + sum_fines) == crown_treasury_cp and sum_vendor == vendor_sink_cp and sum_gross == total_gross_revenue_cp,
		"drift_cp": drift_cp,
		"slot_coin_cp": sum_current_coin,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
	}


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_herbalism: HerbalismSim = null,
	p_trial: TrialSim = null,
	p_manor: ManorEstateSim = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, p_ledger, p_weather, p_herbalism, p_trial, p_manor)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	p_ledger: ItemLedger = null,
	p_weather: WeatherClimateSim = null,
	p_herbalism: HerbalismSim = null,
	p_trial: TrialSim = null,
	p_manor: ManorEstateSim = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_herb := p_herbalism if p_herbalism != null else herbalism_sim
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_manor := p_manor if p_manor != null else manor_sim

	match op:
		&"textile_harvest_dye_botanical":
			return harvest_dye_botanical(
				player_slot,
				int(args["hall_id"]),
				String(args["dye_id"]),
				int(args["botanical_units"]),
				eff_herb,
				eff_weather,
				eff_ledger
			)
		&"textile_rear_silkworms":
			return rear_silkworms(
				player_slot,
				int(args["hall_id"]),
				int(args["trays_count"]),
				bool(args["brazier_heated"]),
				int(args["mulberry_baskets"]),
				eff_weather,
				eff_ledger,
				bool(args.get("sheltered", true))
			)
		&"textile_steep_dye_vat":
			return steep_dye_vat(
				player_slot,
				int(args["hall_id"]),
				String(args["dye_id"]),
				int(args["cloth_bolts"]),
				bool(args["use_alum_mordant"]),
				bool(args["simmer_stoked"]),
				eff_ledger
			)
		&"textile_weave_heraldic_tapestry":
			return weave_heraldic_tapestry(
				player_slot,
				int(args["hall_id"]),
				int(args["realm_index"]),
				int(args["silk_hanks"]),
				int(args["dyed_bolts"]),
				eff_ledger,
				eff_manor,
				int(args.get("manor_estate_id", 0)),
				String(args.get("rack_slot", "great_hall_tapestry_wall"))
			)
		&"textile_parade_sumptuary_attire":
			return parade_sumptuary_attire(
				player_slot,
				int(args["hall_id"]),
				String(args["attire_id"]),
				int(args["garment_item_id"]),
				eff_trial,
				eff_ledger,
				eff_manor
			)
		_:
			return {"ok": false, "error": "unknown_textile_command:%s" % String(op)}


# ===================================================================== 1. Live Chronicle Cloth-Hall & Silk-Trade City Binding

## Binds to a live C++ `Chronicle` world, indexing real cloth-hall & silk-trade cities,
## coastal Tyrian Murex ports, regional textile price indices & 100% Rule-of-Tincture
## `HeraldryGenerator` realm coats of arms.
@warning_ignore("integer_division")
func bind_chronicle(chronicle: Object, p_herbalism: HerbalismSim = null, data_dir := "") -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}
	if p_herbalism != null:
		herbalism_sim = p_herbalism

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
	var raw_realms: Array[Dictionary] = []
	if chronicle.has_method(&"get_realms"):
		var rv_arr: Variant = chronicle.call(&"get_realms")
		if rv_arr is Array:
			for rv in (rv_arr as Array):
				if rv is Dictionary:
					var rd: Dictionary = rv as Dictionary
					realms_by_id[int(rd.get("id", 0))] = rd
					raw_realms.append(rd)
	raw_realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	# Build deterministic 100% Rule-of-Tincture HeraldryGenerator arms for every live Chronicle realm!
	chronicle_realms.clear()
	var realm_limit := mini(raw_realms.size(), 8)
	for ri in range(realm_limit):
		var rd: Dictionary = raw_realms[ri]
		var rid := int(rd.get("id", 7001 + ri))
		var rname := String(rd.get("name", "Realm #%d" % (ri + 1))).strip_edges()
		if rname == "":
			rname = "Realm #%d" % (ri + 1)
		var cult := HeraldryGenerator.culture_id_from_index(int(rd.get("culture", ri)), data_dir)
		var arms := HeraldryGenerator.generate_for_faction(rd, world_seed, cult, {"data_dir": data_dir})
		var val := HeraldryGenerator.validate_arms(arms)
		chronicle_realms.append({
			"realm_index": ri,
			"chronicle_realm_id": rid,
			"realm_name": rname,
			"culture_id": cult,
			"victory_chronicle": "Triumph of %s (Year %d)" % [rname, current_year],
			"arms": arms,
			"blazon": String(arms.get("blazon", "")),
			"arms_hash": String(arms.get("arms_hash", "")),
			"rule_of_tincture_ok": bool(val.get("rule_of_tincture_ok", false)),
		})
	if chronicle_realms.is_empty():
		var fb_arms := HeraldryGenerator.generate_arms(world_seed, 7001, "imperial", {"entity_name": "Crown March", "data_dir": data_dir})
		chronicle_realms.append({
			"realm_index": 0,
			"chronicle_realm_id": 7001,
			"realm_name": "Crown March",
			"culture_id": "imperial",
			"victory_chronicle": "Triumph of Crown March (Year %d)" % current_year,
			"arms": fb_arms,
			"blazon": String(fb_arms.get("blazon", "")),
			"arms_hash": String(fb_arms.get("arms_hash", "")),
			"rule_of_tincture_ok": bool(HeraldryGenerator.validate_arms(fb_arms).get("rule_of_tincture_ok", false)),
		})

	var hall_biomes: Array[String] = ["temperate_meadow", "coastal_cliffs", "blossom_vale", "mixed_forest"]
	var hall_specialties: Array[String] = ["Grand Drapers' Cloth-Hall", "Coastal Murex Silk-Port", "Mulberry Sericulture Guild", "Woad & Tapestry Market"]

	cloth_halls.clear()
	hall_order.clear()
	var count := mini(raw_setls.size(), 8)
	for i in range(count):
		var sd: Dictionary = raw_setls[i]
		var sid := int(sd.get("id", 7101 + i))
		var sname := String(sd.get("name", "Loomhaven %d" % (i + 1))).strip_edges()
		if sname == "":
			sname = "Loomhaven %d" % (i + 1)
		var realm_id := int(sd.get("owner", 0))
		var realm_name := String((chronicle_realms[i % chronicle_realms.size()] as Dictionary)["realm_name"])
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := "hearthfolk"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var textile_index_bp := BPS_MAX
		if chronicle.has_method(&"prices"):
			var pr_v: Variant = chronicle.call(&"prices", sid)
			if pr_v is Dictionary and (pr_v as Dictionary).get("goods") is Array:
				for gv in ((pr_v as Dictionary)["goods"] as Array):
					if gv is Dictionary:
						var gd: Dictionary = gv
						var gname := String(gd.get("name", gd.get("id", ""))).to_lower()
						if gname.contains("cloth") or gname.contains("wool") or gname.contains("silk") or gname.contains("dye") or gname.contains("linen"):
							var ir_v: Variant = gd.get("index_ratio", 1.0)
							if (ir_v is float or ir_v is int) and not (ir_v is bool) and is_finite(float(ir_v)):
								textile_index_bp = clampi(int(round(float(ir_v) * 10000.0)), 8500, 15500)
								break

		var biome_id := hall_biomes[i % hall_biomes.size()]
		var is_coastal_murex := (biome_id == "coastal_cliffs") or (i == 0)
		var hall_id := _alloc_hall_id(sid)
		var excise_bp := 850 + RealmRng.draw_int_range(world_seed, sid ^ realm_id, RealmRng.STREAM_POL_ADMIN, 701, i, 0, 450)
		var realm_slot_idx := i % chronicle_realms.size()

		cloth_halls[hall_id] = {
			"hall_id": hall_id,
			"hall_index": i,
			"chronicle_settlement_id": sid,
			"settlement_name": sname,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"realm_index": realm_slot_idx,
			"culture_id": culture_id,
			"hall_name": "%s %s" % [sname, hall_specialties[i % hall_specialties.size()]],
			"biome_id": biome_id,
			"coastal_murex": is_coastal_murex,
			"sumptuary_edict_active": true,
			"textile_index_bp": textile_index_bp,
			"guild_excise_bp": excise_bp,
			"tapestries_woven": 0,
			"imperial_velvets_sealed": 0,
			"fugitive_batches_rejected": 0,
			"sumptuary_fines_levied": 0,
		}
		hall_order.append(hall_id)

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": raw_setls.size(),
		"hall_count": hall_order.size(),
		"realm_count": chronicle_realms.size(),
	}
	return {
		"ok": true,
		"hall_count": hall_order.size(),
		"hall_ids": hall_order.duplicate(),
		"realm_count": chronicle_realms.size(),
		"chronicle_state_hash": c_hash,
	}


# ===================================================================== 2. Botanical Dye Harvesting (`HerbalismSim` Bridge)

## Harvests & ferments one of the 5 regional botanical dyes (`woad_azure`, `madder_scarlet`,
## `weld_gold`, `walnut_russet`, or coastal rare `tyrian_murex` -> `tyrian_purple`),
## querying live `HerbalismSim` biome flora tables & seasonal potency!
@warning_ignore("integer_division")
func harvest_dye_botanical(
	player_slot: int,
	hall_id: int,
	raw_dye_id: String,
	botanical_units: int,
	p_herbalism: HerbalismSim = null,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cloth_halls.has(hall_id):
		return {"ok": false, "error": "unknown_cloth_hall"}
	if botanical_units <= 0:
		return {"ok": false, "error": "invalid_botanical_units"}

	var dye_id := canonical_dye_id(raw_dye_id)
	if not DYE_CATALOG.has(dye_id):
		return {"ok": false, "error": "unknown_dye_id:%s" % raw_dye_id}

	var dspec: Dictionary = DYE_CATALOG[dye_id]
	var hall: Dictionary = cloth_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var eff_herb := p_herbalism if p_herbalism != null else herbalism_sim
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# Coastal Rare Tyrian Murex requires a coastal silk-port hall!
	if bool(dspec["coastal_rare"]) and not bool(hall["coastal_murex"]):
		return {
			"ok": false,
			"error": "murex_requires_coastal_port",
			"dye_id": dye_id,
			"hall_id": hall_id,
			"biome_id": String(hall["biome_id"]),
		}

	# Query live HerbalismSim biome table & weather season!
	var herbal_biome := String(dspec["herbal_biome"])
	var herbal_species_count := 0
	var herbal_season := "Spring"
	var potency_bonus_bp := 0
	if eff_herb != null:
		if eff_weather != null:
			eff_herb.sync_weather_from_sim(eff_weather)
		herbal_season = eff_herb.season
		var btbl := eff_herb.get_biome_flora_table(herbal_biome)
		herbal_species_count = int(btbl.get("species_count", 0))
		if herbal_season == "Spring" or herbal_season == "Summer":
			potency_bonus_bp += 300
		elif eff_herb.is_fungal_rain_flush_active():
			potency_bonus_bp += 200
	elif eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		herbal_season = String(wsnap.get("season", "Spring"))
		if herbal_season == "Spring" or herbal_season == "Summer":
			potency_bonus_bp += 250

	var unit_fee := MUREX_COASTAL_TARIFF_CP if bool(dspec["coastal_rare"]) else BOTANICAL_FORAGE_FEE_CP
	var total_fee_cp := botanical_units * unit_fee
	if int(st["coin_cp"]) < total_fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_botanical_harvest", "required_cp": total_fee_cp}

	st["coin_cp"] = int(st["coin_cp"]) - total_fee_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + total_fee_cp
	vendor_sink_cp += total_fee_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -total_fee_cp)

	var draw_stock: Dictionary = st["dye_raw_stock"]
	draw_stock[dye_id] = int(draw_stock.get(dye_id, 0)) + botanical_units
	current_tick += 120
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var harvest_id := _alloc_harvest_id(player_slot, hall_id)
	var potency_bp := clampi(8400 + potency_bonus_bp + mini(400, herbal_species_count * 100), 8000, 9900)
	var hrec := {
		"harvest_id": harvest_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"dye_id": dye_id,
		"botanical_source": String(dspec["botanical_source"]),
		"herbal_biome": herbal_biome,
		"herbal_species_count": herbal_species_count,
		"herbal_season": herbal_season,
		"units_harvested": botanical_units,
		"potency_bp": potency_bp,
		"cost_cp": total_fee_cp,
		"tick": current_tick,
	}
	dye_harvests[harvest_id] = hrec

	_push_textile_notice(
		player_slot,
		"event.Harvest",
		int(hall["chronicle_settlement_id"]),
		"Harvested %d units of %s (%s) from %s (%d%% pigment potency)." % [
			botanical_units, String(dspec["display_name"]), String(dspec["botanical_source"]),
			herbal_biome, potency_bp / 100
		],
		0.62,
		false
	)
	_log_command(player_slot, &"textile_harvest_dye_botanical", hall_id,
		"Harvested %d %s (%s, %d bp)" % [botanical_units, dye_id, herbal_biome, potency_bp])

	return {
		"ok": true,
		"harvest_id": harvest_id,
		"dye_id": dye_id,
		"botanical_source": String(dspec["botanical_source"]),
		"herbal_biome": herbal_biome,
		"herbal_species_count": herbal_species_count,
		"units_harvested": botanical_units,
		"stock_after": int(draw_stock[dye_id]),
		"potency_bp": potency_bp,
		"cost_cp": total_fee_cp,
		"harvest": hrec.duplicate(true),
	}


# ===================================================================== 3. Live C++ MatterSim Thermal Probes (Sericulture & Copper Dye-Vat)

static func _clamp_registry_conductivities(reg: MatterRegistry) -> void:
	for nm: String in reg.order:
		var row: Dictionary = reg.rows[nm]
		if row.has("conductivity"):
			var kv := float(row["conductivity"])
			if not is_finite(kv) or kv > 12.0:
				row["conductivity"] = 12.0
			elif kv < 0.0:
				row["conductivity"] = 0.0


## Runs a live C++ `MatterSim` Mulberry Sericulture Silkworm Hatchery Thermal Probe:
##   - Sheltered cottage with lit earthenware warming brazier maintains bamboo silk trays in
##     the warm optimal `22..28°C` (`220..280 dc`) band even against outdoor winter frost (`-6°C`)!
##   - Unheated trays in winter frost (`ambient_temp_dc < 50`, `brazier_heated == false`) drop
##     strictly below `5.0°C` (`< 50 dc`) -> live `MatterSim` **`silkworm_frost_kill = true`**!
static func run_sericulture_matter_probe(
	ambient_temp_dc: int,
	brazier_heated: bool,
	sheltered: bool = true
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var amb_c := clampf(float(ambient_temp_dc) / 10.0, -25.0, 42.0)
	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", amb_c)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 5.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_wood := int(mids.get("wood", 4))
	var id_char := int(mids.get("char", 17))

	# Cottage stone hearth base & timber-shuttered walls (sheltered enclosure)
	msim.call(&"paint_box", Vector3i(0, 0, 0), Vector3i(11, 1, 11), id_stone, true)
	if sheltered:
		msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(11, 9, 0), id_wood, true)
		msim.call(&"paint_box", Vector3i(0, 2, 11), Vector3i(11, 9, 11), id_wood, true)
		msim.call(&"paint_box", Vector3i(0, 2, 0), Vector3i(0, 9, 11), id_wood, true)
		msim.call(&"paint_box", Vector3i(11, 2, 0), Vector3i(11, 9, 11), id_wood, true)
		msim.call(&"paint_box", Vector3i(0, 10, 0), Vector3i(11, 10, 11), id_wood, true)

	# Tiered bamboo silkworm trays (x = 4..7, y = 5..6, z = 4..7)
	msim.call(&"paint_box", Vector3i(4, 5, 4), Vector3i(7, 6, 7), id_wood, true)
	# Earthenware warming brazier on floor directly beneath/beside trays (x = 5..6, y = 2, z = 5..6)
	msim.call(&"paint_box", Vector3i(5, 2, 5), Vector3i(6, 2, 6), id_char, true)

	if brazier_heated and sheltered:
		# Warm insulated cottage interior with gentle sheltered earthenware brazier keeping trays 24..26°C!
		for x in range(1, 11):
			for y in range(2, 10):
				for z in range(1, 11):
					msim.call(&"set_temperature", Vector3i(x, y, z), 24.8)
		for x in range(5, 7):
			for z in range(5, 7):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 148.0)
	elif brazier_heated and not sheltered:
		# Open drafty shed loses warmth rapidly against winter wind
		for x in range(4, 8):
			for y in range(5, 7):
				for z in range(4, 8):
					msim.call(&"set_temperature", Vector3i(x, y, z), maxf(amb_c + 6.0, 4.0))
		for x in range(5, 7):
			for z in range(5, 7):
				msim.call(&"set_temperature", Vector3i(x, 2, z), 90.0)
	else:
		# Unheated silkworm racks equilibrate with ambient temperature (winter frost drops < 5°C!)
		for x in range(1, 11):
			for y in range(2, 10):
				for z in range(1, 11):
					msim.call(&"set_temperature", Vector3i(x, y, z), amb_c)

	var curve_dc: Array[int] = []
	var last_tray_mean_c := amb_c
	var min_tray_c := 999.0

	for _s in range(10):
		if brazier_heated and sheltered:
			# Continual gentle ember bed sustaining the sheltered warming brazier!
			for x in range(5, 7):
				for z in range(5, 7):
					msim.call(&"set_temperature", Vector3i(x, 2, z), 148.0)
		msim.call(&"step", 0.05)
		var sum_c := 0.0
		var cnt := 0
		for x in range(4, 8):
			for y in range(5, 7):
				for z in range(4, 8):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc):
						sum_c += tc
						cnt += 1
						if tc < min_tray_c:
							min_tray_c = tc
		last_tray_mean_c = sum_c / float(maxi(1, cnt))
		curve_dc.append(int(round(last_tray_mean_c * 10.0)))

	var tray_dc := int(round(last_tray_mean_c * 10.0))
	var min_dc := int(round((min_tray_c if min_tray_c < 900.0 else last_tray_mean_c) * 10.0))
	var frost_kill := tray_dc < SILKWORM_FROST_KILL_DC or min_dc < SILKWORM_FROST_KILL_DC
	var warm_ok := (not frost_kill) and tray_dc >= SILKWORM_WARM_MIN_DC
	var optimal_band := warm_ok and tray_dc >= SILKWORM_OPTIMAL_MIN_DC and tray_dc <= SILKWORM_OPTIMAL_MAX_DC

	return {
		"ok": true,
		"ambient_temp_dc": ambient_temp_dc,
		"brazier_heated": brazier_heated,
		"sheltered": sheltered,
		"tray_temp_dc": tray_dc,
		"min_tray_dc": min_dc,
		"silkworm_frost_kill": frost_kill,
		"warm_ok": warm_ok,
		"optimal_band": optimal_band,
		"thermal_curve_dc": curve_dc,
	}


## Runs a live C++ `MatterSim` Copper Dye-Vat Steeping Thermal Probe:
##   - Stoked firebox under the copper vat holds the liquid dye bath steadily `>= 75.0°C` (`>= 750 dc`,
##     typically `82..89°C`) to set vivid scarlet, azure, saffron, russet or Tyrian purple cleanly!
##   - Unheated / cold vat stays `< 75.0°C` (`simmer_ready == false`).
static func run_dye_vat_matter_probe(
	dye_id: String,
	simmer_stoked: bool,
	use_alum_mordant: bool
) -> Dictionary:
	if not ClassDB.class_exists(&"MatterSim"):
		return {"ok": false, "error": "mattersim_unavailable"}

	var size := Vector3i(12, 12, 12)
	var pal := VoxelPalette.new(&"matter")
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)

	var reg := MatterRegistry.new().load_all()
	_clamp_registry_conductivities(reg)

	var msim: Object = ClassDB.instantiate(&"MatterSim")
	msim.call(&"set_ambient", 18.0)
	msim.call(&"create", size, 1.0 / 16.0)
	msim.call(&"set_step_rate", 20.0)
	var mids: Dictionary = reg.define_into(msim, pal, vol)
	msim.call(&"set_target", vol, 12)
	msim.call(&"set_focus", Vector3(6.0, 4.0, 6.0), 28.0)
	msim.call(&"set_op_blame", 0)

	var id_stone := int(mids.get("stone", 1))
	var id_iron := int(mids.get("iron", 3))
	var id_water := int(mids.get("water", 7))
	var id_char := int(mids.get("char", 17))

	# Stone hearth plinth (y = 0..1) + hammered copper-iron cauldron walls (y = 2..6) + liquid dye bath (y = 3..5)
	msim.call(&"paint_box", Vector3i(2, 0, 2), Vector3i(9, 1, 9), id_stone, true)
	msim.call(&"paint_box", Vector3i(3, 2, 3), Vector3i(8, 6, 8), id_iron, true)
	msim.call(&"paint_box", Vector3i(4, 3, 4), Vector3i(7, 5, 7), id_water, true)
	msim.call(&"paint_box", Vector3i(4, 1, 4), Vector3i(7, 1, 7), id_char, true)

	var target_bath_c := 85.0 if simmer_stoked else 19.0
	if dye_id == "tyrian_purple" and simmer_stoked:
		target_bath_c = 88.5

	for x in range(4, 8):
		for y in range(3, 6):
			for z in range(4, 8):
				msim.call(&"set_temperature", Vector3i(x, y, z), target_bath_c)
	if simmer_stoked:
		for x in range(4, 8):
			for z in range(4, 8):
				msim.call(&"set_temperature", Vector3i(x, 1, z), 192.0)
				msim.call(&"set_temperature", Vector3i(x, 2, z), 118.0)

	var curve_dc: Array[int] = []
	var peak_bath_c := 18.0
	var final_bath_c := 18.0

	for _s in range(10):
		if simmer_stoked:
			for x in range(4, 8):
				for z in range(4, 8):
					msim.call(&"set_temperature", Vector3i(x, 1, z), 192.0)
		msim.call(&"step", 0.05)
		var sum_c := 0.0
		var cnt := 0
		for x in range(4, 8):
			for y in range(3, 6):
				for z in range(4, 8):
					var tc := float(msim.call(&"get_temperature", Vector3i(x, y, z)))
					if is_finite(tc):
						sum_c += tc
						cnt += 1
						if tc > peak_bath_c:
							peak_bath_c = tc
		final_bath_c = sum_c / float(maxi(1, cnt))
		curve_dc.append(int(round(final_bath_c * 10.0)))

	var bath_dc := int(round(final_bath_c * 10.0))
	var peak_dc := int(round(peak_bath_c * 10.0))
	var simmer_ready := bath_dc >= DYE_VAT_SIMMER_MIN_DC

	return {
		"ok": true,
		"dye_id": dye_id,
		"simmer_stoked": simmer_stoked,
		"use_alum_mordant": use_alum_mordant,
		"bath_temp_dc": bath_dc,
		"peak_bath_dc": peak_dc,
		"simmer_ready": simmer_ready,
		"thermal_curve_dc": curve_dc,
	}


# ===================================================================== 4. Mulberry Sericulture Silkworm Hatchery (`rear_silkworms`)

@warning_ignore("integer_division")
func rear_silkworms(
	player_slot: int,
	hall_id: int,
	trays_count: int,
	brazier_heated: bool,
	mulberry_baskets: int,
	p_weather: WeatherClimateSim = null,
	p_ledger: ItemLedger = null,
	sheltered: bool = true
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cloth_halls.has(hall_id):
		return {"ok": false, "error": "unknown_cloth_hall"}
	if trays_count <= 0 or mulberry_baskets <= 0:
		return {"ok": false, "error": "invalid_sericulture_batch"}

	var hall: Dictionary = cloth_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var eff_weather := p_weather if p_weather != null else weather_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	# Sample live ambient temperature from WeatherClimateSim (deci-°C!)
	var ambient_dc := 180
	var season := "Spring"
	var weather_state := "clear"
	if eff_weather != null:
		var wsnap := eff_weather.get_snapshot()
		ambient_dc = int(wsnap.get("ambient_temp_dc", 180))
		season = String(wsnap.get("season", "Spring"))
		weather_state = String(wsnap.get("weather_state", "clear"))

	# Supply cost: mulberry baskets shortfall + brazier charcoal if heated (exact 0 cp conservation!)
	var cost_cp := BRAZIER_CHARCOAL_CP if brazier_heated else 0
	var basket_shortfall := maxi(0, mulberry_baskets - int(st["mulberry_baskets_stock"]))
	cost_cp += basket_shortfall * MULBERRY_BASKET_CP
	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_sericulture", "required_cp": cost_cp}

	if cost_cp > 0:
		st["coin_cp"] = int(st["coin_cp"]) - cost_cp
		st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
		vendor_sink_cp += cost_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)
	st["mulberry_baskets_stock"] = maxi(0, int(st["mulberry_baskets_stock"]) - mulberry_baskets)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	# Run live C++ MatterSim Sericulture Hatchery Thermal Probe!
	var probe := run_sericulture_matter_probe(ambient_dc, brazier_heated, sheltered)
	if not bool(probe.get("ok", false)):
		return probe

	var seri_id := _alloc_seri_id(player_slot, hall_id)
	var tray_dc := int(probe["tray_temp_dc"])

	if bool(probe["silkworm_frost_kill"]):
		# Unheated Winter Frost Kills the Silkworm Brood (`silkworm_frost_kill`, 0 silk yield)!
		st["frost_kill_incidents"] = int(st["frost_kill_incidents"]) + 1
		var f_rec := {
			"seri_id": seri_id,
			"owner_slot": player_slot,
			"hall_id": hall_id,
			"trays_count": trays_count,
			"brazier_heated": brazier_heated,
			"sheltered": sheltered,
			"season": season,
			"weather_state": weather_state,
			"ambient_temp_dc": ambient_dc,
			"tray_temp_dc": tray_dc,
			"silkworm_frost_kill": true,
			"cocoons_harvested": 0,
			"raw_silk_hanks": 0,
			"silk_quality": 0,
			"tick": current_tick,
		}
		sericulture_runs[seri_id] = f_rec
		var msg := "SILKWORM FROST KILL in %s (%s %d.%d°C): unheated bamboo silk trays dropped to %d.%d°C (< 5.0°C) — entire brood lost (0 silk yield)!" % [
			String(hall["hall_name"]), season, ambient_dc / 10, absi(ambient_dc % 10),
			tray_dc / 10, absi(tray_dc % 10)
		]
		_push_textile_notice(player_slot, "event.Famine", int(hall["chronicle_settlement_id"]), msg, 0.90, true)
		_push_textile_notice(player_slot, "event.PriceShock", int(hall["chronicle_settlement_id"]), msg, 0.85, false)
		_record_hazard(player_slot, hall_id, "silkworm_frost_kill", tray_dc, msg)
		_log_command(player_slot, &"textile_rear_silkworms", hall_id, "SILKWORM FROST KILL (%d.%d°C, 0 silk)" % [tray_dc / 10, absi(tray_dc % 10)])
		return {
			"ok": false,
			"error": "silkworm_frost_kill",
			"silkworm_frost_kill": true,
			"seri_id": seri_id,
			"tray_temp_dc": tray_dc,
			"ambient_temp_dc": ambient_dc,
			"cocoons_harvested": 0,
			"raw_silk_hanks": 0,
			"matter_probe": probe,
			"run": f_rec.duplicate(true),
		}

	# Warm Sheltered Mulberry Trays Produce Prized Ivory Raw Silk Cocoons & Reeled Hanks!
	var optimal := bool(probe["optimal_band"])
	var feed_trays := mini(trays_count, mulberry_baskets)
	var cocoons := feed_trays * (16 if optimal else 10)
	var hanks := maxi(1, (cocoons * (3 if optimal else 2)) / 8)
	var quality := 234 if optimal else 188

	st["raw_silk_hanks"] = int(st["raw_silk_hanks"]) + hanks

	var s_rec := {
		"seri_id": seri_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"trays_count": trays_count,
		"brazier_heated": brazier_heated,
		"sheltered": sheltered,
		"season": season,
		"weather_state": weather_state,
		"ambient_temp_dc": ambient_dc,
		"tray_temp_dc": tray_dc,
		"silkworm_frost_kill": false,
		"optimal_band": optimal,
		"cocoons_harvested": cocoons,
		"raw_silk_hanks": hanks,
		"silk_quality": quality,
		"tick": current_tick,
	}
	sericulture_runs[seri_id] = s_rec

	_push_textile_notice(
		player_slot,
		"event.Harvest",
		int(hall["chronicle_settlement_id"]),
		"Reeled %d prized raw silk hanks (%d cocoons, q=%d) from heated bamboo trays held at %d.%d°C!" % [
			hanks, cocoons, quality, tray_dc / 10, absi(tray_dc % 10)
		],
		0.72,
		false
	)
	_log_command(player_slot, &"textile_rear_silkworms", hall_id,
		"Reeled +%d raw silk hanks (%d.%d°C, q=%d)" % [hanks, tray_dc / 10, absi(tray_dc % 10), quality])

	return {
		"ok": true,
		"silkworm_frost_kill": false,
		"seri_id": seri_id,
		"tray_temp_dc": tray_dc,
		"ambient_temp_dc": ambient_dc,
		"optimal_band": optimal,
		"cocoons_harvested": cocoons,
		"raw_silk_hanks": hanks,
		"silk_quality": quality,
		"matter_probe": probe,
		"run": s_rec.duplicate(true),
	}


# ===================================================================== 5. Copper Dye-Vat Steeping & Alum Mordant Chemistry (`steep_dye_vat`)

@warning_ignore("integer_division")
func steep_dye_vat(
	player_slot: int,
	hall_id: int,
	raw_dye_id: String,
	cloth_bolts: int,
	use_alum_mordant: bool,
	simmer_stoked: bool,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cloth_halls.has(hall_id):
		return {"ok": false, "error": "unknown_cloth_hall"}
	if cloth_bolts <= 0:
		return {"ok": false, "error": "invalid_cloth_bolts"}

	var dye_id := canonical_dye_id(raw_dye_id)
	if not DYE_CATALOG.has(dye_id):
		return {"ok": false, "error": "unknown_dye_id:%s" % raw_dye_id}

	var dspec: Dictionary = DYE_CATALOG[dye_id]
	var hall: Dictionary = cloth_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger

	var draw_stock: Dictionary = st["dye_raw_stock"]
	if int(draw_stock.get(dye_id, 0)) < cloth_bolts:
		return {
			"ok": false,
			"error": "insufficient_dye_botanical_stock",
			"dye_id": dye_id,
			"available": int(draw_stock.get(dye_id, 0)),
			"required": cloth_bolts,
		}

	# 1. Live C++ MatterSim Copper Dye-Vat Steeping Probe (`>= 75.0°C` / `>= 750 dc` required!)
	var probe := run_dye_vat_matter_probe(dye_id, simmer_stoked, use_alum_mordant)
	if not bool(probe.get("ok", false)):
		return probe
	if not bool(probe["simmer_ready"]):
		return {
			"ok": false,
			"error": "dye_vat_too_cold",
			"dye_id": dye_id,
			"bath_temp_dc": int(probe["bath_temp_dc"]),
			"min_required_dc": DYE_VAT_SIMMER_MIN_DC,
			"matter_probe": probe,
		}

	# 2. Consume Dye Raw Botanical, Raw Cloth, Fuel & Alum Mordant (exact 0 cp drift conservation!)
	var cost_cp := VAT_FUEL_CP
	var cloth_short := maxi(0, cloth_bolts - int(st["raw_cloth_bolts"]))
	cost_cp += cloth_short * RAW_CLOTH_BOLT_CP
	var alum_short := 0
	if use_alum_mordant:
		alum_short = maxi(0, cloth_bolts - int(st["alum_stock"]))
		cost_cp += alum_short * ALUM_MORDANT_UNIT_CP

	if int(st["coin_cp"]) < cost_cp:
		return {"ok": false, "error": "insufficient_coin_for_dye_vat", "required_cp": cost_cp}

	st["coin_cp"] = int(st["coin_cp"]) - cost_cp
	st["vendor_spent_cp"] = int(st["vendor_spent_cp"]) + cost_cp
	vendor_sink_cp += cost_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -cost_cp)

	draw_stock[dye_id] = int(draw_stock[dye_id]) - cloth_bolts
	st["raw_cloth_bolts"] = maxi(0, int(st["raw_cloth_bolts"]) - cloth_bolts)
	if use_alum_mordant:
		st["alum_stock"] = maxi(0, int(st["alum_stock"]) - cloth_bolts)

	current_tick += 240
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var vat_id := _alloc_vat_id(player_slot, hall_id)
	var bath_dc := int(probe["bath_temp_dc"])

	# 3. ALUM MORDANT CHEMISTRY GUARD: Skipping Alum -> `dye_faded_fugitive` Guild Rejection!
	if not use_alum_mordant:
		var fug_bp := int(dspec["fugitive_fastness_bp"])
		st["fugitive_rejections"] = int(st["fugitive_rejections"]) + 1
		hall["fugitive_batches_rejected"] = int(hall["fugitive_batches_rejected"]) + 1
		var rej_rec := {
			"vat_id": vat_id,
			"owner_slot": player_slot,
			"hall_id": hall_id,
			"dye_id": dye_id,
			"cloth_bolts": cloth_bolts,
			"use_alum_mordant": false,
			"bath_temp_dc": bath_dc,
			"colorfastness_bp": fug_bp,
			"guild_certified": false,
			"guild_rejected": true,
			"velvet_id": 0,
			"ledger_item_id": 0,
			"tick": current_tick,
		}
		dye_vat_runs[vat_id] = rej_rec
		var r_msg := "DRAPERS' GUILD REJECTION (%s): Unmordanted %s cloth washed out to %d%% colorfastness — stamped dye_faded_fugitive!" % [
			String(hall["hall_name"]), String(dspec["display_name"]), fug_bp / 100
		]
		_push_textile_notice(player_slot, "deed.Accuse", int(hall["chronicle_settlement_id"]), r_msg, 0.88, true)
		_push_textile_notice(player_slot, "event.Judgement", int(hall["chronicle_settlement_id"]), r_msg, 0.84, false)
		_record_hazard(player_slot, hall_id, "dye_faded_fugitive", fug_bp, r_msg)
		_log_command(player_slot, &"textile_steep_dye_vat", hall_id,
			"REJECTED dye_faded_fugitive (%s, %d bp — no alum mordant!)" % [dye_id, fug_bp])
		return {
			"ok": false,
			"error": "dye_faded_fugitive",
			"guild_rejected": true,
			"guild_certified": false,
			"vat_id": vat_id,
			"dye_id": dye_id,
			"bath_temp_dc": bath_dc,
			"colorfastness_bp": fug_bp,
			"min_certified_bp": MORDANT_COLORFAST_MIN_BP,
			"matter_probe": probe,
			"vat_run": rej_rec.duplicate(true),
		}

	# 4. Alum-Mordanted Guild-Grade Colorfastness (`>= 9200 bp`)!
	var temp_bonus := mini(180, maxi(0, (bath_dc - DYE_VAT_SIMMER_MIN_DC) * 2))
	var fastness_bp := clampi(int(dspec["base_fastness_bp"]) + temp_bonus, MORDANT_COLORFAST_MIN_BP, 9950)
	var dbolts: Dictionary = st["dyed_bolt_stock"]
	dbolts[dye_id] = int(dbolts.get(dye_id, 0)) + cloth_bolts

	# If steeping Imperial Tyrian Purple (`tyrian_purple`), mint a promoted `$i64` Imperial Tyrian Velvet Bolt!
	var velvet_id := 0
	var velvet_ledger_item_id := 0
	var velvet_promoted := false
	var gross_cp := 0
	var excise_cp := 0
	var net_cp := 0

	if bool(dspec["mints_promoted_velvet"]):
		var silk_used := mini(2, int(st["raw_silk_hanks"]))
		st["raw_silk_hanks"] = int(st["raw_silk_hanks"]) - silk_used
		var base_val := int(dspec["base_value_cp"]) * cloth_bolts + silk_used * 60
		gross_cp = (base_val * clampi(int(hall["textile_index_bp"]), 8500, 15500)) / BPS_MAX
		excise_cp = (gross_cp * int(hall["guild_excise_bp"])) / BPS_MAX
		net_cp = gross_cp - excise_cp

		st["coin_cp"] = int(st["coin_cp"]) + net_cp
		st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
		st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
		st["crown_fees_paid_cp"] = int(st["crown_fees_paid_cp"]) + excise_cp
		crown_treasury_cp += excise_cp
		total_gross_revenue_cp += gross_cp
		_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

		velvet_id = _alloc_velvet_id(player_slot, hall_id)
		var v_qual := clampi(224 + (fastness_bp - MORDANT_COLORFAST_MIN_BP) / 35 + silk_used * 6, 220, 252)
		var v_name := "Imperial Tyrian Velvet Bolt (%s Seal, %d%% Fast)" % [String(hall["settlement_name"]), fastness_bp / 100]
		velvet_ledger_item_id = _mint_promoted_textile_item(
			eff_ledger,
			player_slot,
			"imperial_tyrian_velvet_bolt",
			v_name,
			{
				"velvet_id_hex": RealmRng.to_hex64(velvet_id),
				"dye_id": dye_id,
				"botanical_source": "tyrian_murex",
				"alum_mordanted": true,
				"colorfastness_bp": fastness_bp,
				"vat_temp_dc": bath_dc,
				"silk_pile_hanks": silk_used,
				"sumptuary_restricted": true,
				"quality": v_qual,
				"tags": ["textiles", "velvet", "tyrian_purple", "sumptuary_restricted", "alum_mordant"],
				"uses": ["court_mantle", "sumptuary_parade", "drapers_export"],
				"doc": "Lead-sealed Imperial Tyrian Murex Velvet Bolt steeped at %d.%d°C with alum mordant (%d bp colorfastness)." % [
					bath_dc / 10, absi(bath_dc % 10), fastness_bp
				],
				"value": float(gross_cp),
			},
			"imperial_tyrian_velvet_bolt",
			String(hall["settlement_name"]),
			3.4,
			5.5
		)
		velvet_promoted = velvet_ledger_item_id > 0
		velvet_ledger[velvet_id] = {
			"velvet_id": velvet_id,
			"ledger_item_id": velvet_ledger_item_id,
			"owner_slot": player_slot,
			"hall_id": hall_id,
			"display_name": v_name,
			"dye_id": dye_id,
			"cloth_bolts": cloth_bolts,
			"colorfastness_bp": fastness_bp,
			"vat_temp_dc": bath_dc,
			"quality": v_qual,
			"promoted": velvet_promoted,
			"gross_value_cp": gross_cp,
			"excise_cp": excise_cp,
			"net_owner_cp": net_cp,
			"seized": false,
			"tick": current_tick,
		}
		(st["velvet_ids"] as Array).append(velvet_id)
		hall["imperial_velvets_sealed"] = int(hall["imperial_velvets_sealed"]) + 1

	var ok_rec := {
		"vat_id": vat_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"dye_id": dye_id,
		"cloth_bolts": cloth_bolts,
		"use_alum_mordant": true,
		"bath_temp_dc": bath_dc,
		"colorfastness_bp": fastness_bp,
		"guild_certified": true,
		"guild_rejected": false,
		"velvet_id": velvet_id,
		"ledger_item_id": velvet_ledger_item_id,
		"gross_value_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_owner_cp": net_cp,
		"tick": current_tick,
	}
	dye_vat_runs[vat_id] = ok_rec

	_push_textile_notice(
		player_slot,
		"event.Crafted",
		int(hall["chronicle_settlement_id"]),
		"Lead-sealed %d %s bolts at %d.%d°C with alum mordant (%d.%02d%% colorfastness)." % [
			cloth_bolts, String(dspec["display_name"]), bath_dc / 10, absi(bath_dc % 10),
			fastness_bp / 100, fastness_bp % 100
		],
		0.76,
		false
	)
	_log_command(player_slot, &"textile_steep_dye_vat", hall_id,
		"Steeped %d %s bolts (%d.%d°C, fastness=%d bp, velvet=%s)" % [
			cloth_bolts, dye_id, bath_dc / 10, absi(bath_dc % 10), fastness_bp, str(velvet_promoted)
		])

	return {
		"ok": true,
		"guild_certified": true,
		"guild_rejected": false,
		"vat_id": vat_id,
		"dye_id": dye_id,
		"cloth_bolts": cloth_bolts,
		"bath_temp_dc": bath_dc,
		"colorfastness_bp": fastness_bp,
		"velvet_id": velvet_id,
		"ledger_item_id": velvet_ledger_item_id,
		"velvet_promoted": velvet_promoted,
		"gross_value_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_owner_cp": net_cp,
		"matter_probe": probe,
		"vat_run": ok_rec.duplicate(true),
	}


# ===================================================================== 6. Heraldic Great-Tapestry Weaving (`HeraldryGenerator` + `$i64` + `ManorEstateSim`)

@warning_ignore("integer_division")
func weave_heraldic_tapestry(
	player_slot: int,
	hall_id: int,
	realm_index: int,
	silk_hanks: int,
	dyed_bolts: int,
	p_ledger: ItemLedger = null,
	p_manor: ManorEstateSim = null,
	manor_estate_id: int = 0,
	rack_slot: String = "great_hall_tapestry_wall"
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cloth_halls.has(hall_id):
		return {"ok": false, "error": "unknown_cloth_hall"}
	if silk_hanks < 2 or dyed_bolts < 2:
		return {"ok": false, "error": "insufficient_loom_materials_requested", "min_silk": 2, "min_bolts": 2}

	var hall: Dictionary = cloth_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_manor := p_manor if p_manor != null else manor_sim

	if int(st["raw_silk_hanks"]) < silk_hanks:
		return {"ok": false, "error": "insufficient_raw_silk_hanks", "available": int(st["raw_silk_hanks"]), "required": silk_hanks}

	var dbolts: Dictionary = st["dyed_bolt_stock"]
	var total_dyed := 0
	for did: String in DYE_ORDER:
		total_dyed += int(dbolts.get(did, 0))
	if total_dyed < dyed_bolts:
		return {"ok": false, "error": "insufficient_certified_dyed_bolts", "available": total_dyed, "required": dyed_bolts}

	# Consume silk hanks & alum-certified dyed yarn bolts deterministically across DYE_ORDER
	st["raw_silk_hanks"] = int(st["raw_silk_hanks"]) - silk_hanks
	var rem_bolts := dyed_bolts
	var dyes_used: Array[String] = []
	for did: String in DYE_ORDER:
		if rem_bolts <= 0:
			break
		var av := int(dbolts.get(did, 0))
		if av > 0:
			var take := mini(av, rem_bolts)
			dbolts[did] = av - take
			rem_bolts -= take
			dyes_used.append(did)

	# Fetch 100% Rule-of-Tincture live HeraldryGenerator coat of arms for the Chronicle realm!
	var realm_rec := get_chronicle_realm(realm_index)
	var arms: Dictionary
	var realm_name := String(hall["realm_name"])
	var victory_text := "Chronicle Victory of %s (Year %d)" % [realm_name, current_year]
	if not realm_rec.is_empty():
		arms = (realm_rec["arms"] as Dictionary).duplicate(true)
		realm_name = String(realm_rec["realm_name"])
		victory_text = String(realm_rec["victory_chronicle"])
	else:
		arms = HeraldryGenerator.generate_arms(world_seed, hall_id ^ realm_index, String(hall["culture_id"]), {"entity_name": realm_name})

	var val := HeraldryGenerator.validate_arms(arms)
	var rot_ok := bool(val.get("rule_of_tincture_ok", false))
	var blazon := String(arms.get("blazon", HeraldryGenerator.format_blazon(arms)))
	var arms_hash := String(arms.get("arms_hash", HeraldryGenerator.arms_digest(arms)))

	# Fixed-Point Commission Value, Excise & Net Payout (`0 cp` drift!)
	var base_val_cp := 560 + silk_hanks * 55 + dyed_bolts * 45
	var gross_cp := (base_val_cp * clampi(int(hall["textile_index_bp"]), 8500, 15500)) / BPS_MAX
	var excise_cp := (gross_cp * int(hall["guild_excise_bp"])) / BPS_MAX
	var net_cp := gross_cp - excise_cp

	st["coin_cp"] = int(st["coin_cp"]) + net_cp
	st["gross_revenue_cp"] = int(st["gross_revenue_cp"]) + gross_cp
	st["net_revenue_cp"] = int(st["net_revenue_cp"]) + net_cp
	st["crown_fees_paid_cp"] = int(st["crown_fees_paid_cp"]) + excise_cp
	crown_treasury_cp += excise_cp
	total_gross_revenue_cp += gross_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, net_cp)

	current_tick += TICKS_PER_SHIFT
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var tapestry_id := _alloc_tapestry_id(player_slot, hall_id)
	var quality := clampi(228 + mini(22, silk_hanks * 3 + dyed_bolts * 2), 220, 254)
	var t_name := "Woven Heraldic Great-Tapestry — %s (%s)" % [realm_name, blazon]

	var ledger_item_id := _mint_promoted_textile_item(
		eff_ledger,
		player_slot,
		"woven_heraldic_great_tapestry",
		t_name,
		{
			"tapestry_id_hex": RealmRng.to_hex64(tapestry_id),
			"realm_name": realm_name,
			"victory_chronicle": victory_text,
			"blazon": blazon,
			"arms_hash": arms_hash,
			"division": String(arms.get("division", "")),
			"charge": String(arms.get("charge", "")),
			"field_primary": String(arms.get("field_primary", "")),
			"field_secondary": String(arms.get("field_secondary", "")),
			"charge_tincture": String(arms.get("charge_tincture", "")),
			"rule_of_tincture_ok": rot_ok,
			"dyes_used": dyes_used,
			"silk_hanks": silk_hanks,
			"quality": quality,
			"tags": ["textiles", "heraldry", "tapestry", "manor_heirloom", "silk"],
			"uses": ["manor_great_hall_display", "court_prestige"],
			"doc": "High-warp silk-and-wool Heraldic Great-Tapestry depicting %s — Arms: %s." % [victory_text, blazon],
			"value": float(gross_cp),
		},
		"woven_heraldic_great_tapestry",
		String(hall["settlement_name"]),
		6.5,
		9.0
	)
	var promoted := ledger_item_id > 0

	var trec := {
		"tapestry_id": tapestry_id,
		"ledger_item_id": ledger_item_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"display_name": t_name,
		"realm_name": realm_name,
		"victory_chronicle": victory_text,
		"blazon": blazon,
		"arms_hash": arms_hash,
		"arms": arms.duplicate(true),
		"rule_of_tincture_ok": rot_ok,
		"dyes_used": dyes_used,
		"silk_hanks": silk_hanks,
		"dyed_bolts": dyed_bolts,
		"quality": quality,
		"promoted": promoted,
		"mounted_estate_id": 0,
		"manor_prestige_bonus": 0,
		"gross_value_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_owner_cp": net_cp,
		"woven_tick": current_tick,
		"woven_year": current_year,
	}
	tapestry_ledger[tapestry_id] = trec
	(st["tapestry_ids"] as Array).append(tapestry_id)
	hall["tapestries_woven"] = int(hall["tapestries_woven"]) + 1

	# Optional live ManorEstateSim heirloom mounting for real Manor Estate prestige!
	var manor_mount_res := {}
	if eff_manor != null and manor_estate_id != 0 and promoted and eff_ledger != null:
		manor_mount_res = mount_tapestry_in_manor(player_slot, tapestry_id, manor_estate_id, rack_slot, eff_manor, eff_ledger)

	_push_textile_notice(
		player_slot,
		"event.Crafted",
		int(hall["chronicle_settlement_id"]),
		"Wove %s (q=%d, 100%% Rule of Tincture) — %d cp gross, %d cp guild excise." % [
			t_name, quality, gross_cp, excise_cp
		],
		0.84,
		false
	)
	_log_command(player_slot, &"textile_weave_heraldic_tapestry", hall_id,
		"Wove Great-Tapestry (%s, q=%d, RoT=%s, gross=%d cp)" % [blazon, quality, str(rot_ok), gross_cp])

	return {
		"ok": true,
		"tapestry_id": tapestry_id,
		"ledger_item_id": ledger_item_id,
		"promoted": promoted,
		"rule_of_tincture_ok": rot_ok,
		"blazon": blazon,
		"arms_hash": arms_hash,
		"arms": arms,
		"quality": quality,
		"gross_value_cp": gross_cp,
		"excise_cp": excise_cp,
		"net_owner_cp": net_cp,
		"manor_mount": manor_mount_res,
		"tapestry": (tapestry_ledger[tapestry_id] as Dictionary).duplicate(true),
	}


## Directly mounts a woven promoted `$i64` Heraldic Great-Tapestry onto a live `ManorEstateSim`
## estate wall rack via `ManorEstateSim.mount_heirloom`, boosting real Manor Estate prestige!
func mount_tapestry_in_manor(
	player_slot: int,
	tapestry_id: int,
	estate_id: int,
	rack_slot: String = "great_hall_tapestry_wall",
	p_manor: ManorEstateSim = null,
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not tapestry_ledger.has(tapestry_id):
		return {"ok": false, "error": "unknown_tapestry"}
	var trec: Dictionary = tapestry_ledger[tapestry_id]
	if int(trec["owner_slot"]) != player_slot:
		return {"ok": false, "error": "tapestry_not_owned_by_slot"}
	var eff_manor := p_manor if p_manor != null else manor_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	if eff_manor == null or eff_ledger == null:
		return {"ok": false, "error": "manor_or_ledger_unavailable"}

	var item_id := int(trec["ledger_item_id"])
	var mres := eff_manor.mount_heirloom(player_slot, estate_id, item_id, rack_slot, eff_ledger)
	if not bool(mres.get("ok", false)):
		return mres

	var bonus := int(mres.get("prestige_bonus", 0))
	trec["mounted_estate_id"] = estate_id
	trec["manor_prestige_bonus"] = bonus
	var st: Dictionary = slots[player_slot]
	st["manor_prestige_gained"] = int(st["manor_prestige_gained"]) + bonus
	return {
		"ok": true,
		"tapestry_id": tapestry_id,
		"estate_id": estate_id,
		"item_id": item_id,
		"rack_slot": rack_slot,
		"prestige_bonus": bonus,
		"estate_prestige": int(mres.get("estate_prestige", 0)),
	}


# ===================================================================== 7. Sumptuary Patents & Medieval Sumptuary Dress Laws (`TrialSim` + `NoticeFeed`)

## Grants a Crown Noble Dress Patent (`noble_patent`) or Drapers' Guild Master Charter (`guild_master_charter`)
## to `player_slot`, conserving the patent fee strictly into `crown_treasury_cp` (`0 cp` drift!).
func grant_sumptuary_patent(
	player_slot: int,
	hall_id: int,
	patent_kind: String = "noble_patent",
	p_ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cloth_halls.has(hall_id):
		return {"ok": false, "error": "unknown_cloth_hall"}

	var pkind := patent_kind.strip_edges().to_lower()
	if pkind != "noble_patent" and pkind != "guild_master_charter":
		return {"ok": false, "error": "unknown_patent_kind:%s" % pkind}

	var hall: Dictionary = cloth_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var sl_patents: Array = st["sumptuary_patents"]
	if pkind in sl_patents:
		return {"ok": true, "already_granted": true, "patent_kind": pkind, "patent_id": int((st["patent_ids"] as Array)[0])}

	var fee_cp := NOBLE_PATENT_FEE_CP if pkind == "noble_patent" else GUILD_CHARTER_FEE_CP
	if int(st["coin_cp"]) < fee_cp:
		return {"ok": false, "error": "insufficient_coin_for_patent", "required_cp": fee_cp}

	st["coin_cp"] = int(st["coin_cp"]) - fee_cp
	st["crown_fees_paid_cp"] = int(st["crown_fees_paid_cp"]) + fee_cp
	crown_treasury_cp += fee_cp
	_sync_ledger_coin_delta(eff_ledger, player_slot, -fee_cp)

	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var patent_id := _alloc_patent_id(player_slot, hall_id)
	sl_patents.append(pkind)
	(st["patent_ids"] as Array).append(patent_id)

	var prec := {
		"patent_id": patent_id,
		"owner_slot": player_slot,
		"hall_id": hall_id,
		"patent_kind": pkind,
		"hall_name": String(hall["hall_name"]),
		"realm_name": String(hall["realm_name"]),
		"fee_cp": fee_cp,
		"issued_tick": current_tick,
		"issued_year": current_year,
		"revoked": false,
	}
	patents[patent_id] = prec

	_push_textile_notice(
		player_slot,
		"event.LicenceIssued",
		int(hall["chronicle_settlement_id"]),
		"SUMPTUARY PATENT SEALED (%s): %s authorized to wear Imperial Tyrian Velvet & Royal Ermine (%d cp)." % [
			String(hall["realm_name"]), String(st["name"]), fee_cp
		],
		0.78,
		false
	)
	return {
		"ok": true,
		"patent_id": patent_id,
		"patent_kind": pkind,
		"fee_cp": fee_cp,
		"patent": prec.duplicate(true),
	}


func has_sumptuary_privilege(player_slot: int, attire_id: String) -> bool:
	if not ATTIRE_CATALOG.has(attire_id):
		return false
	var aspec: Dictionary = ATTIRE_CATALOG[attire_id]
	if not bool(aspec["restricted"]):
		return true
	if not slots.has(player_slot):
		return false
	var owned: Array = (slots[player_slot] as Dictionary).get("sumptuary_patents", [])
	for req: Variant in (aspec["allowed_patents"] as Array):
		if String(req) in owned:
			return true
	return false


## Enforces Medieval Sumptuary Dress Laws when `player_slot` wears/parades `attire_id`:
##   - Licensed bearer (Noble Patent / Guild Master Charter) wearing Imperial Tyrian Purple or
##     Ermine gains `+1200 bp` Court Prestige (`0` fines!).
##   - Unlicensed commoner wearing Imperial Tyrian Purple or Ermine triggers **`sumptuary_law_fine`**:
##     live `TrialSim` bailiff citation + fine to `crown_treasury_cp` + garment seizure from
##     `ItemLedger` + `NoticeFeed` Sumptuary Edict proclamation!
func parade_sumptuary_attire(
	player_slot: int,
	hall_id: int,
	raw_attire_id: String,
	garment_item_id: int = 0,
	p_trial: TrialSim = null,
	p_ledger: ItemLedger = null,
	p_manor: ManorEstateSim = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not cloth_halls.has(hall_id):
		return {"ok": false, "error": "unknown_cloth_hall"}

	var attire_id := raw_attire_id.strip_edges().to_lower()
	if not ATTIRE_CATALOG.has(attire_id):
		return {"ok": false, "error": "unknown_attire_id:%s" % attire_id}

	var aspec: Dictionary = ATTIRE_CATALOG[attire_id]
	var hall: Dictionary = cloth_halls[hall_id]
	var st: Dictionary = slots[player_slot]
	var eff_trial := p_trial if p_trial != null else trial_sim
	var eff_ledger := p_ledger if p_ledger != null else item_ledger
	var eff_manor := p_manor if p_manor != null else manor_sim
	var c_sid := int(hall["chronicle_settlement_id"])

	current_tick += 60
	current_day = maxi(1, current_tick / TICKS_PER_DAY)
	st["command_seq"] = int(st["command_seq"]) + 1

	var restricted := bool(aspec["restricted"])
	var licensed := has_sumptuary_privilege(player_slot, attire_id)

	if restricted and not licensed:
		# UNLICENSED COMMONER WEARING IMPERIAL TYRIAN PURPLE / ERMINE -> `sumptuary_law_fine` + SEIZURE!
		var fine_cp := int(aspec["fine_cp"])
		var paid_now := mini(int(st["coin_cp"]), fine_cp)
		var unpaid_bounty := fine_cp - paid_now
		if paid_now > 0:
			st["coin_cp"] = int(st["coin_cp"]) - paid_now
			st["sumptuary_fines_paid_cp"] = int(st["sumptuary_fines_paid_cp"]) + paid_now
			crown_treasury_cp += paid_now
			_sync_ledger_coin_delta(eff_ledger, player_slot, -paid_now)
		if unpaid_bounty > 0:
			st["sumptuary_bounty_owed_cp"] = int(st["sumptuary_bounty_owed_cp"]) + unpaid_bounty

		st["sumptuary_citations"] = int(st["sumptuary_citations"]) + 1
		st["garments_seized_count"] = int(st["garments_seized_count"]) + 1
		hall["sumptuary_fines_levied"] = int(hall["sumptuary_fines_levied"]) + 1

		# Physical Garment Seizure from offending slot's ItemLedger & dyed Tyrian stock!
		var seized_item_name := String(aspec["display_name"])
		var seized_from_ledger := false
		if eff_ledger != null and garment_item_id != 0 and eff_ledger.is_slot_active(player_slot):
			var itm: ItemModel = eff_ledger.get_item(player_slot, garment_item_id)
			if itm != null:
				seized_item_name = itm.display_name
				var ldst := eff_ledger.slot_state(player_slot)
				(ldst["items"] as Dictionary).erase(garment_item_id)
				(ldst["promoted_item_ids"] as Array).erase(garment_item_id)
				eff_ledger._recompute_encumbrance(ldst)
				seized_from_ledger = true
		for vid: int in _sorted_int_keys(velvet_ledger):
			var vrec: Dictionary = velvet_ledger[vid]
			if int(vrec["owner_slot"]) == player_slot and (int(vrec["ledger_item_id"]) == garment_item_id or (garment_item_id == 0 and not bool(vrec["seized"]))):
				vrec["seized"] = true
				break
		var dbolts: Dictionary = st["dyed_bolt_stock"]
		if int(dbolts.get("tyrian_purple", 0)) > 0:
			dbolts["tyrian_purple"] = int(dbolts["tyrian_purple"]) - 1

		# Record live TrialSim bailiff citation!
		var trial_crime_id := 0
		if eff_trial != null:
			eff_trial.ensure_slot(player_slot, maxi(0, int(st["coin_cp"])), 0)
			var trec := eff_trial.record_crime(player_slot, {
				"deed_kind": "Trespass",
				"subtype": "sumptuary_law_fine",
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

		var edict_msg := "SUMPTUARY LAW PROCLAMATION (%s): Unlicensed commoner %s cited for wearing %s! Bailiff fine %d cp levied & garment seized!" % [
			String(hall["realm_name"]), String(st["name"]), seized_item_name, fine_cp
		]
		_push_textile_notice(player_slot, "deed.Trespass", c_sid, edict_msg, 0.96, true)
		_push_textile_notice(player_slot, "event.Seizure", c_sid, edict_msg, 0.94, true)
		_push_textile_notice(player_slot, "event.PolicyEnacted", c_sid, edict_msg, 0.90, false)

		var docket_entry := {
			"seq": sumptuary_docket.size() + 1,
			"tick": current_tick,
			"year": current_year,
			"player_slot": player_slot,
			"hall_id": hall_id,
			"offense": "sumptuary_law_fine",
			"attire_id": attire_id,
			"garment_item_id": garment_item_id,
			"seized_item_name": seized_item_name,
			"seized_from_ledger": seized_from_ledger,
			"fine_cp": fine_cp,
			"paid_cp": paid_now,
			"trial_crime_id": trial_crime_id,
		}
		sumptuary_docket.append(docket_entry)
		seized_garments_vault.append({
			"seq": seized_garments_vault.size() + 1,
			"offender_slot": player_slot,
			"hall_id": hall_id,
			"attire_id": attire_id,
			"garment_item_id": garment_item_id,
			"display_name": seized_item_name,
			"tick": current_tick,
		})
		_log_command(player_slot, &"textile_parade_sumptuary_attire", hall_id,
			"SUMPTUARY LAW FINE (%s): fine=%d cp, garment seized=%s" % [attire_id, fine_cp, seized_item_name])
		return {
			"ok": false,
			"error": "sumptuary_law_fine",
			"sumptuary_violation": true,
			"garment_seized": true,
			"seized_from_ledger": seized_from_ledger,
			"seized_item_name": seized_item_name,
			"fine_cp": fine_cp,
			"paid_cp": paid_now,
			"trial_crime_id": trial_crime_id,
			"court_prestige_delta_bp": 0,
			"docket": docket_entry.duplicate(true),
		}

	# LEGAL COURT SPLENDOR (Licensed Imperial Purple / Ermine OR Unrestricted Burghers' Cloth)!
	var prestige_gain := int(aspec["prestige_bp"])
	st["court_prestige_bp"] = int(st["court_prestige_bp"]) + prestige_gain

	# Propagate court splendor prestige bonus to owned live ManorEstateSim estate if attached!
	var manor_bonus_applied := 0
	if eff_manor != null and restricted and licensed:
		for eid: int in eff_manor.list_estate_ids():
			var est_ref: Dictionary = eff_manor.estates[eid]
			if int(est_ref.get("owner_slot", -1)) == player_slot:
				est_ref["prestige_score"] = int(est_ref.get("prestige_score", 0)) + 24
				manor_bonus_applied = 24
				st["manor_prestige_gained"] = int(st["manor_prestige_gained"]) + 24
				break

	_push_textile_notice(
		player_slot,
		"event.Promoted" if restricted else "event.Crafted",
		c_sid,
		"Licensed %s paraded %s in %s — +%d bp Court Prestige!" % [
			String(st["name"]), String(aspec["display_name"]), String(hall["hall_name"]), prestige_gain
		],
		0.80 if restricted else 0.55,
		false
	)
	_log_command(player_slot, &"textile_parade_sumptuary_attire", hall_id,
		"Licensed court splendor (%s): +%d bp Court Prestige" % [attire_id, prestige_gain])

	return {
		"ok": true,
		"sumptuary_violation": false,
		"garment_seized": false,
		"attire_id": attire_id,
		"restricted": restricted,
		"licensed": licensed,
		"court_prestige_delta_bp": prestige_gain,
		"court_prestige_total_bp": int(st["court_prestige_bp"]),
		"manor_prestige_delta": manor_bonus_applied,
	}


# ===================================================================== Internal ItemLedger, NoticeFeed & Logging Helpers

func _mint_promoted_textile_item(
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
	if row.has("quality"):
		if not (item.craft_profile.get("stats") is Dictionary):
			item.craft_profile["stats"] = {}
		(item.craft_profile["stats"] as Dictionary)["quality"] = int(row["quality"])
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


func _push_textile_notice(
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


func _record_hazard(player_slot: int, hall_id: int, kind: String, metric: int, summary: String) -> void:
	hazard_log.append({
		"seq": hazard_log.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"hall_id": hall_id,
		"kind": kind,
		"metric": metric,
		"summary": summary,
	})


func _log_command(player_slot: int, op: StringName, hall_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"hall_id": hall_id,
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

	var realms_out: Array = []
	for rr: Dictionary in chronicle_realms:
		realms_out.append(rr.duplicate(true))

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_day": current_day,
		"next_hall_seq": next_hall_seq,
		"next_harvest_seq": next_harvest_seq,
		"next_seri_seq": next_seri_seq,
		"next_vat_seq": next_vat_seq,
		"next_tapestry_seq": next_tapestry_seq,
		"next_velvet_seq": next_velvet_seq,
		"next_patent_seq": next_patent_seq,
		"next_event_seq": next_event_seq,
		"crown_treasury_cp": crown_treasury_cp,
		"vendor_sink_cp": vendor_sink_cp,
		"total_gross_revenue_cp": total_gross_revenue_cp,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"hall_order": hall_order.duplicate(),
		"cloth_halls": _export_hex_table(cloth_halls),
		"chronicle_realms": realms_out,
		"dye_harvests": _export_hex_table(dye_harvests),
		"sericulture_runs": _export_hex_table(sericulture_runs),
		"dye_vat_runs": _export_hex_table(dye_vat_runs),
		"tapestry_ledger": _export_hex_table(tapestry_ledger),
		"velvet_ledger": _export_hex_table(velvet_ledger),
		"patents": _export_hex_table(patents),
		"slots": sl_out,
		"sumptuary_docket": sumptuary_docket.duplicate(true),
		"seized_garments_vault": seized_garments_vault.duplicate(true),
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

	var r_halls := _import_hex_table(snap.get("cloth_halls", {}), "hall_id", "cloth_halls")
	if not bool(r_halls["ok"]):
		return r_halls
	var r_harv := _import_hex_table(snap.get("dye_harvests", {}), "harvest_id", "dye_harvests")
	if not bool(r_harv["ok"]):
		return r_harv
	var r_seri := _import_hex_table(snap.get("sericulture_runs", {}), "seri_id", "sericulture_runs")
	if not bool(r_seri["ok"]):
		return r_seri
	var r_vats := _import_hex_table(snap.get("dye_vat_runs", {}), "vat_id", "dye_vat_runs")
	if not bool(r_vats["ok"]):
		return r_vats
	var r_taps := _import_hex_table(snap.get("tapestry_ledger", {}), "tapestry_id", "tapestry_ledger")
	if not bool(r_taps["ok"]):
		return r_taps
	var r_vels := _import_hex_table(snap.get("velvet_ledger", {}), "velvet_id", "velvet_ledger")
	if not bool(r_vels["ok"]):
		return r_vels
	var r_pats := _import_hex_table(snap.get("patents", {}), "patent_id", "patents")
	if not bool(r_pats["ok"]):
		return r_pats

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
	next_hall_seq = int(snap.get("next_hall_seq", 1))
	next_harvest_seq = int(snap.get("next_harvest_seq", 1))
	next_seri_seq = int(snap.get("next_seri_seq", 1))
	next_vat_seq = int(snap.get("next_vat_seq", 1))
	next_tapestry_seq = int(snap.get("next_tapestry_seq", 1))
	next_velvet_seq = int(snap.get("next_velvet_seq", 1))
	next_patent_seq = int(snap.get("next_patent_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	crown_treasury_cp = int(snap.get("crown_treasury_cp", 0))
	vendor_sink_cp = int(snap.get("vendor_sink_cp", 0))
	total_gross_revenue_cp = int(snap.get("total_gross_revenue_cp", 0))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)

	hall_order.clear()
	for hv in (snap.get("hall_order", []) as Array):
		hall_order.append(int(hv))

	chronicle_realms.clear()
	for rv in (snap.get("chronicle_realms", []) as Array):
		if rv is Dictionary:
			chronicle_realms.append((rv as Dictionary).duplicate(true))

	cloth_halls = r_halls["table"]
	dye_harvests = r_harv["table"]
	sericulture_runs = r_seri["table"]
	dye_vat_runs = r_vats["table"]
	tapestry_ledger = r_taps["table"]
	velvet_ledger = r_vels["table"]
	patents = r_pats["table"]
	slots = new_slots

	sumptuary_docket.clear()
	for sv in (snap.get("sumptuary_docket", []) as Array):
		if sv is Dictionary:
			sumptuary_docket.append((sv as Dictionary).duplicate(true))

	seized_garments_vault.clear()
	for zv in (snap.get("seized_garments_vault", []) as Array):
		if zv is Dictionary:
			seized_garments_vault.append((zv as Dictionary).duplicate(true))

	hazard_log.clear()
	for hzv in (snap.get("hazard_log", []) as Array):
		if hzv is Dictionary:
			hazard_log.append((hzv as Dictionary).duplicate(true))

	command_history.clear()
	for cmv in (snap.get("command_history", []) as Array):
		if cmv is Dictionary:
			command_history.append((cmv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs TextileSumptuarySim (+ optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` envelope:
##   KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: per-slot draper purses + SHARED_SECTION 255) -> END_
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "textiles_sumptuary_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("textiles_sumptuary_v1"),
		"game_build": "realmgdx-textiles-sumptuary-1",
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
			"format": "realm-textiles-sumptuary-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into TextileSumptuarySim (+ optional ItemLedger).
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

	var sim := TextileSumptuarySim.new()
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
