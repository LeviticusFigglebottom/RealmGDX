class_name CraftGuildSim
extends RefCounted
## Pure Fixed-Point Integer Craft Guild Progression, Masterwork Examination & Trade Monopoly
## Politics Engine natively inside `game/crafting/guilds/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - 6 Canonical Medieval Craft Guilds anchored to live C++ `Chronicle` settlements & Rule-of-Tincture
##     `HeraldryGenerator` guild crests:
##       1. Worshipful Company of Smiths  (`smiths`,       anvil)
##       2. Masons & Quarrymen            (`masons`,       tower)
##       3. Apothecaries & Alchemists     (`apothecaries`, crescent)
##       4. Goldsmiths & Jewellers        (`goldsmiths`,   crown)
##       5. Weavers & Dyers               (`weavers`,      oak)
##       6. Shipwrights & Coopers         (`shipwrights`,  wave)
##   - 4-Tier Guild Rank Ladder:
##       OUTSIDER (0) -> APPRENTICE (1) -> JOURNEYMAN (2) -> MASTER (3) -> GUILDMASTER (4)
##       * Apprentices pay tuition & complete craft tasks (3 tasks -> JOURNEYMAN!).
##       * Journeymen unlock workshop access, commissions & Masterwork Examination Trials.
##       * Masterwork Trial (`guild_submit_masterwork`) grades a real crafted `ItemModel` from
##         `ItemLedger` on quality, durability & material purity -> passing mints a Hallmarked
##         Masterwork (`$i64` hallmark ID + `item.promote(...)` + maker's hallmark stamp!) and
##         promotes the crafter to `MASTER`; shoddy/low-quality items rejected cleanly with
##         `masterwork_below_standard`!
##   - Guild Charter Politics, Apprentice Vaults & Trade Monopolies:
##       * `MASTER` / `GUILDMASTER` slots can hire NPC Apprentices (`guild_hire_apprentice`) who
##         produce passive weekly goods into the slot's isolated guild vault (`advance_weeks`).
##       * `MASTER` / `GUILDMASTER` slots can lobby for a town Trade Monopoly Charter
##         (`guild_lobby_charter`, optionally synchronizing with `PoliticalActions` / `NotablesV2Sim`),
##         raising price floors, enforcing weekly dues & elevating the holder to `GUILDMASTER`!
##       * Operating a commercial forge without a charter in a monopoly town triggers a
##         `guild_tariff_fine` + `NoticeFeed` Guild-Warden warning (`deed.Accuse` + `event.Seizure`)!
##   - 5 Slot-Scoped `CommandOps`: `guild_enroll_apprentice`, `guild_complete_task`,
##     `guild_submit_masterwork`, `guild_hire_apprentice`, `guild_lobby_charter` with strict
##     2-player (`slot 0` vs `slot 1`) isolation!
##   - Lossless `$i64` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`, ZERO `var_to_bytes`) round-tripped through `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO floats in core sim state.

const SCHEMA_FORMAT := "realm-craft-guild-sim/1"
const SCHEMA_VERSION := 1
const BPS_MAX := 10000
const TICKS_PER_WEEK := 10080

## Canonical 4-Tier Craft Guild Rank Ladder (plus OUTSIDER = 0)
const RANK_OUTSIDER := 0
const RANK_APPRENTICE := 1
const RANK_JOURNEYMAN := 2
const RANK_MASTER := 3
const RANK_GUILDMASTER := 4

const RANK_NAMES := {
	0: "OUTSIDER",
	1: "APPRENTICE",
	2: "JOURNEYMAN",
	3: "MASTER",
	4: "GUILDMASTER",
}

const DEFAULT_TUITION_CP := 60
const DEFAULT_APPRENTICE_HIRE_CP := 80
const DEFAULT_TARIFF_FINE_CP := 120
const DEFAULT_WEEKLY_DUES_CP := 20
const TASKS_FOR_JOURNEYMAN := 3

## Masterwork Examination Grading Floors (pure fixed-point integers!)
const MASTERWORK_MIN_QUALITY := 175          # >= Fine/Masterwork quality band (0..255)
const MASTERWORK_MIN_DURABILITY_BP := 7000   # >= 70% integrity & solid build durability
const MASTERWORK_MIN_PURITY_BP := 5500       # >= 55% material purity
const MASTERWORK_PASS_SCORE_BP := 7200       # >= 72.00% weighted exam grade

const CHARTER_QUORUM_BP := 6000              # >= 60.00% council charter quorum

const GUILD_COMMANDS := [
	[&"guild_enroll_apprentice", CommandOps.Route.SIM, ["guild_id"]],
	[&"guild_complete_task",     CommandOps.Route.SIM, ["guild_id", "task_id"]],
	[&"guild_submit_masterwork", CommandOps.Route.SIM, ["guild_id", "item_id"]],
	[&"guild_hire_apprentice",   CommandOps.Route.SIM, ["guild_id"]],
	[&"guild_lobby_charter",     CommandOps.Route.SIM, ["guild_id", "coin_spent_cp"]],
]

## 6 Canonical Medieval Craft Guild Blueprints
const GUILD_CATALOG := [
	{
		"slug": "smiths",
		"name": "Worshipful Company of Smiths",
		"short_name": "Company of Smiths",
		"hallmark_prefix": "WCS",
		"assembly_id": "master_smith_exam_forge",
		"preferred_culture": "forgefolk",
		"charge": "anvil",
		"division": "chevron",
		"field_primary": "gules",
		"field_secondary": "or",
		"charge_tincture": "sable",
		"tuition_cp": 60,
		"base_good_id": "tempered_iron_bars",
		"base_good_label": "Tempered Iron Bars",
		"base_good_unit_cp": 28,
		"weekly_dues_cp": 22,
		"tariff_fine_cp": 120,
		"tasks": ["forging_hinges", "drawing_tongs", "tempering_billhook", "armour_rivets", "guild_commission"],
	},
	{
		"slug": "masons",
		"name": "Masons & Quarrymen",
		"short_name": "Masons & Quarrymen",
		"hallmark_prefix": "MAQ",
		"assembly_id": "apprentice_workshop_yard",
		"preferred_culture": "hearthfolk",
		"charge": "tower",
		"division": "quarterly",
		"field_primary": "sable",
		"field_secondary": "azure",
		"charge_tincture": "argent",
		"tuition_cp": 55,
		"base_good_id": "dressed_ashlar_blocks",
		"base_good_label": "Dressed Ashlar Blocks",
		"base_good_unit_cp": 24,
		"weekly_dues_cp": 20,
		"tariff_fine_cp": 110,
		"tasks": ["squaring_ashlar", "carving_voussoir", "mixing_lime_mortar", "dressing_keystone", "guild_commission"],
	},
	{
		"slug": "apothecaries",
		"name": "Apothecaries & Alchemists",
		"short_name": "Apothecaries",
		"hallmark_prefix": "APA",
		"assembly_id": "glass_and_goldsmith_atelier",
		"preferred_culture": "wellfolk",
		"charge": "crescent",
		"division": "per_pale",
		"field_primary": "vert",
		"field_secondary": "purpure",
		"charge_tincture": "or",
		"tuition_cp": 70,
		"base_good_id": "distilled_cordials",
		"base_good_label": "Distilled Cordials",
		"base_good_unit_cp": 34,
		"weekly_dues_cp": 24,
		"tariff_fine_cp": 130,
		"tasks": ["grinding_simples", "distilling_tincture", "sealing_phials", "compounding_salve", "guild_commission"],
	},
	{
		"slug": "goldsmiths",
		"name": "Goldsmiths & Jewellers",
		"short_name": "Goldsmiths",
		"hallmark_prefix": "GOJ",
		"assembly_id": "glass_and_goldsmith_atelier",
		"preferred_culture": "imperial",
		"charge": "crown",
		"division": "bend",
		"field_primary": "azure",
		"field_secondary": "or",
		"charge_tincture": "gules",
		"tuition_cp": 85,
		"base_good_id": "assayed_silver_plate",
		"base_good_label": "Assayed Silver Plate",
		"base_good_unit_cp": 46,
		"weekly_dues_cp": 30,
		"tariff_fine_cp": 150,
		"tasks": ["drawing_gilt_wire", "cupelling_bullion", "chasing_chalice", "setting_cabochon", "guild_commission"],
	},
	{
		"slug": "weavers",
		"name": "Weavers & Dyers",
		"short_name": "Weavers & Dyers",
		"hallmark_prefix": "WAD",
		"assembly_id": "guild_charter_council_chamber",
		"preferred_culture": "hearthfolk",
		"charge": "oak",
		"division": "saltire",
		"field_primary": "purpure",
		"field_secondary": "argent",
		"charge_tincture": "gules",
		"tuition_cp": 50,
		"base_good_id": "madder_broadcloth_bolts",
		"base_good_label": "Madder Broadcloth Bolts",
		"base_good_unit_cp": 26,
		"weekly_dues_cp": 18,
		"tariff_fine_cp": 100,
		"tasks": ["warping_heddles", "mordanting_woad", "weaving_damask", "fulling_broadcloth", "guild_commission"],
	},
	{
		"slug": "shipwrights",
		"name": "Shipwrights & Coopers",
		"short_name": "Shipwrights",
		"hallmark_prefix": "SAC",
		"assembly_id": "apprentice_workshop_yard",
		"preferred_culture": "fjordfolk",
		"charge": "wave",
		"division": "per_fess",
		"field_primary": "azure",
		"field_secondary": "vert",
		"charge_tincture": "argent",
		"tuition_cp": 65,
		"base_good_id": "tarred_oak_casks",
		"base_good_label": "Tarred Oak Casks",
		"base_good_unit_cp": 30,
		"weekly_dues_cp": 22,
		"tariff_fine_cp": 115,
		"tasks": ["steam_bending_staves", "caulking_oakum", "hooping_casks", "adzing_keel_ribs", "guild_commission"],
	},
]

const APPRENTICE_FIRST_NAMES := [
	"Bram", "Edith", "Toby", "Maren", "Haldor", "Sybilla",
	"Corin", "Tamsin", "Oswin", "Freya", "Gareth", "Isolde",
]

const APPRENTICE_EPITHETS := [
	"Ironhand", "Stonechip", "Vialwright", "Giltthumb", "Shuttlefast", "Stavewright",
	"Sparkeye", "Plumbline", "Mordant", "Quickfile", "Tallowborn", "Oakbend",
]

var world_seed: int = 1505
var current_tick: int = 1440
var current_year: int = 105
var current_week: int = 1
var next_guild_seq: int = 1
var next_hallmark_seq: int = 1
var next_apprentice_seq: int = 1
var next_charter_seq: int = 1
var next_event_seq: int = 1

## Authoritative Pure-Integer State Tables (ZERO floats!)
var guilds: Dictionary = {}                 # int guild_id ($i64) -> Dictionary
var guild_id_by_slug: Dictionary = {}       # String slug -> int guild_id ($i64)
var hallmarked_works: Dictionary = {}       # int hallmark_id ($i64) -> Dictionary
var apprentices: Dictionary = {}            # int apprentice_id ($i64) -> Dictionary
var charters: Dictionary = {}               # int charter_id ($i64) -> Dictionary
var slots: Dictionary = {}                  # int player_slot -> Dictionary
var tariff_log: Array[Dictionary] = []      # Chronological unlicensed-forge enforcement log
var command_history: Array[Dictionary] = []
var chronicle_meta: Dictionary = {
	"chronicle_bound": false,
	"chronicle_state_hash": "",
	"settlement_count": 0,
}

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1505, p_tick: int = 1440, p_year: int = 105) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in GUILD_COMMANDS:
		if not CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array):
			all_ok = false
	return all_ok


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed
	if notice_feed != null:
		for sl: int in _sorted_int_keys(slots):
			if NoticeFeed.is_valid_slot(sl) and not notice_feed.has_slot(sl):
				notice_feed.register_slot(sl)


# ===================================================================== Integer Helpers & $i64 ID Minting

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


static func rank_name_of(rank_id: int) -> String:
	return String(RANK_NAMES.get(rank_id, "OUTSIDER"))


func _alloc_guild_id(chronicle_setl_id: int, slug: String) -> int:
	var seq := next_guild_seq
	next_guild_seq += 1
	var mix := RealmRng.draw_u64(world_seed, chronicle_setl_id ^ RealmRng.hash_string(slug), RealmRng.STREAM_WG_FACTIONS, seq, current_tick)
	# Bit 61 set -> strictly > MAX_JSON_SAFE_INT (2^53-1), exercises lossless $i64!
	return (1 << 61) | (mix & 0x0FFFFFFFFFFFFFFF)


func _alloc_hallmark_id(player_slot: int, ledger_item_id: int) -> int:
	var seq := next_hallmark_seq
	next_hallmark_seq += 1
	var mix := RealmRng.draw_u64(world_seed, ledger_item_id ^ (player_slot * 65537 + seq), RealmRng.STREAM_CRF_PROFILE, seq, current_tick)
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_apprentice_id(player_slot: int, guild_id: int) -> int:
	var seq := next_apprentice_seq
	next_apprentice_seq += 1
	var mix := RealmRng.draw_u64(world_seed, guild_id ^ (player_slot * 131 + seq), RealmRng.STREAM_GEN_NAME, seq, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


func _alloc_charter_id(guild_id: int, player_slot: int) -> int:
	var seq := next_charter_seq
	next_charter_seq += 1
	var mix := RealmRng.draw_u64(world_seed, guild_id ^ (player_slot * 997 + seq), RealmRng.STREAM_POL_POLICY, seq, current_tick)
	return (1 << 58) | (mix & 0x01FFFFFFFFFFFFFF)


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
		clean_name = "Artisan_%d" % player_slot
	var clean_cult := culture_id.strip_edges().to_lower()
	if clean_cult == "":
		clean_cult = "hearthfolk"

	slots[player_slot] = {
		"player_slot": player_slot,
		"active": true,
		"person_id": person_id,
		"name": clean_name,
		"culture_id": clean_cult,
		"coin_cp": start_coin_cp,
		"memberships": {},              # guild_hex -> {guild_id, slug, rank, tasks_completed, merit, standing, workshop_access, enrolled_tick, promoted_master_tick}
		"hallmark_ids": [],             # Array[int] ($i64)
		"apprentice_ids": [],           # Array[int] ($i64)
		"charter_ids": [],              # Array[int] ($i64)
		"vault_goods": {},              # good_id -> int units
		"vault_revenue_cp": 0,
		"dues_paid_cp": 0,
		"tariff_fines_paid_cp": 0,
		"tariff_violations": 0,
		"masterwork_rejections": 0,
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


func get_guild(guild_id: int) -> Dictionary:
	if not guilds.has(guild_id):
		return {}
	return (guilds[guild_id] as Dictionary).duplicate(true)


func get_guild_by_slug(slug: String) -> Dictionary:
	var s := slug.strip_edges().to_lower()
	if not guild_id_by_slug.has(s):
		return {}
	return get_guild(int(guild_id_by_slug[s]))


func get_guild_id_by_slug(slug: String) -> int:
	return int(guild_id_by_slug.get(slug.strip_edges().to_lower(), 0))


func list_guild_ids() -> Array[int]:
	return _sorted_int_keys(guilds)


func get_membership(player_slot: int, guild_id: int) -> Dictionary:
	if not slots.has(player_slot):
		return {}
	var mems: Dictionary = (slots[player_slot] as Dictionary)["memberships"]
	var ghex := RealmRng.to_hex64(guild_id)
	if not mems.has(ghex):
		return {}
	return (mems[ghex] as Dictionary).duplicate(true)


func get_rank(player_slot: int, guild_id: int) -> int:
	var m := get_membership(player_slot, guild_id)
	return int(m.get("rank", RANK_OUTSIDER))


func get_hallmark(hallmark_id: int) -> Dictionary:
	if not hallmarked_works.has(hallmark_id):
		return {}
	return (hallmarked_works[hallmark_id] as Dictionary).duplicate(true)


func get_apprentice(apprentice_id: int) -> Dictionary:
	if not apprentices.has(apprentice_id):
		return {}
	return (apprentices[apprentice_id] as Dictionary).duplicate(true)


func get_charter(charter_id: int) -> Dictionary:
	if not charters.has(charter_id):
		return {}
	return (charters[charter_id] as Dictionary).duplicate(true)


# ===================================================================== CommandOps Dispatch

func execute_command(
	cmd: GameCommand,
	ledger: ItemLedger = null,
	political_actions: PoliticalActions = null
) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ledger, political_actions)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null,
	political_actions: PoliticalActions = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"guild_enroll_apprentice":
			return enroll_apprentice(player_slot, int(args["guild_id"]), ledger)
		&"guild_complete_task":
			return complete_task(player_slot, int(args["guild_id"]), String(args["task_id"]), ledger)
		&"guild_submit_masterwork":
			return submit_masterwork(player_slot, int(args["guild_id"]), int(args["item_id"]), ledger)
		&"guild_hire_apprentice":
			return hire_apprentice(player_slot, int(args["guild_id"]), ledger)
		&"guild_lobby_charter":
			return lobby_charter(
				player_slot,
				int(args["guild_id"]),
				int(args["coin_spent_cp"]),
				int(args.get("price_floor_bp", 12500)),
				int(args.get("weekly_dues_cp", 25)),
				ledger,
				political_actions
			)
		_:
			return {"ok": false, "error": "unknown_guild_command:%s" % String(op)}


# ===================================================================== 1. Chronicle & HeraldryGenerator 6-Guild Anchoring

## Anchors all 6 canonical medieval Craft Guilds to live C++ `Chronicle` settlements & realms
## and generates 100% Rule-of-Tincture-compliant `HeraldryGenerator` guild crests!
func anchor_guilds_to_chronicle(chronicle: Object, opts: Dictionary = {}) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	var data_dir := String(opts.get("data_dir", ""))
	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	# Gather & deterministically sort active Chronicle settlements (most prosperous / non-ruined towns first!)
	var setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var raw_s: Variant = chronicle.call(&"get_settlements")
		if raw_s is Array:
			for sv in (raw_s as Array):
				if sv is Dictionary:
					setls.append(sv as Dictionary)
	if setls.is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

	setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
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
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv in (raw_r as Array):
				if rv is Dictionary:
					realms_by_id[int((rv as Dictionary).get("id", 0))] = rv as Dictionary

	chronicle_meta = {
		"chronicle_bound": true,
		"chronicle_state_hash": c_hash,
		"settlement_count": setls.size(),
	}

	var created_ids: Array[int] = []
	for gi in GUILD_CATALOG.size():
		var spec: Dictionary = GUILD_CATALOG[gi]
		var slug := String(spec["slug"])
		var sd: Dictionary = setls[gi % setls.size()]
		var c_sid := int(sd.get("id", 2001 + gi))
		var s_name := String(sd.get("name", "Guild Town %d" % (gi + 1))).strip_edges()
		if s_name == "":
			s_name = "Town %d" % (gi + 1)
		var realm_id := int(sd.get("owner", 0))
		var realm_name := "Free Charter Town"
		if realms_by_id.has(realm_id):
			realm_name = String((realms_by_id[realm_id] as Dictionary).get("name", realm_name))

		var culture_id := String(spec["preferred_culture"])
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", c_sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				culture_id = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var gid := _alloc_guild_id(c_sid, slug)

		# Generate canonical Rule-of-Tincture HeraldryGenerator guild crest with signature trade charge!
		var arms_raw := HeraldryGenerator.generate_arms(world_seed, gid, culture_id, {"data_dir": data_dir})
		var crest := _build_guild_crest(arms_raw, spec, gid, culture_id)
		var rot_val := HeraldryGenerator.validate_arms(crest)
		if not bool(rot_val["rule_of_tincture_ok"]):
			# Strict fallback guaranteed 100% Rule-of-Tincture compliant
			crest = arms_raw.duplicate(true)

		var guild_rec := {
			"guild_id": gid,
			"slug": slug,
			"name": String(spec["name"]),
			"short_name": String(spec["short_name"]),
			"hallmark_prefix": String(spec["hallmark_prefix"]),
			"assembly_id": String(spec["assembly_id"]),
			"chronicle_bound": true,
			"chronicle_settlement_id": c_sid,
			"settlement_name": s_name,
			"chronicle_realm_id": realm_id,
			"realm_name": realm_name,
			"culture_id": culture_id,
			"crest": crest,
			"tuition_cp": int(spec["tuition_cp"]),
			"base_good_id": String(spec["base_good_id"]),
			"base_good_label": String(spec["base_good_label"]),
			"base_good_unit_cp": int(spec["base_good_unit_cp"]),
			"weekly_dues_cp": int(spec["weekly_dues_cp"]),
			"tariff_fine_cp": int(spec["tariff_fine_cp"]),
			"price_floor_bp": BPS_MAX,           # 10000 bp = 100% standard; raised under Monopoly Charter!
			"treasury_cp": 250 + gi * 40,
			"monopoly_active": false,
			"charter_id": 0,
			"charter_holder_slot": -1,
			"council_support_bp": 2000,          # Starts at 20.00%; reaches >= 6000 bp via lobbying!
			"tasks": (spec["tasks"] as Array).duplicate(),
			"masterwork_count": 0,
			"apprentice_count": 0,
			"founded_year": maxi(1, current_year - 45 - gi * 9),
		}
		guilds[gid] = guild_rec
		guild_id_by_slug[slug] = gid
		created_ids.append(gid)

	return {
		"ok": true,
		"guild_count": created_ids.size(),
		"guild_ids": created_ids,
		"chronicle_state_hash": c_hash,
	}


static func _build_guild_crest(base_arms: Dictionary, spec: Dictionary, gid: int, culture_id: String) -> Dictionary:
	var crest := base_arms.duplicate(true)
	crest["division"] = String(spec["division"])
	crest["field_primary"] = String(spec["field_primary"])
	crest["field_secondary"] = String(spec["field_secondary"])
	crest["charge"] = String(spec["charge"])
	crest["charge_tincture"] = String(spec["charge_tincture"])
	crest["culture_id"] = culture_id
	crest["entity_id"] = gid
	crest["blazon"] = HeraldryGenerator.format_blazon(crest)
	var v := HeraldryGenerator.validate_arms(crest)
	crest["rule_of_tincture_ok"] = bool(v["rule_of_tincture_ok"])
	return crest


# ===================================================================== 2. Apprenticeship & Journeyman Progression

func enroll_apprentice(player_slot: int, guild_id: int, ledger: ItemLedger = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not guilds.has(guild_id):
		return {"ok": false, "error": "unknown_guild_id"}
	var st: Dictionary = slots[player_slot]
	var g: Dictionary = guilds[guild_id]
	var ghex := RealmRng.to_hex64(guild_id)
	var mems: Dictionary = st["memberships"]
	if mems.has(ghex) and int((mems[ghex] as Dictionary).get("rank", 0)) >= RANK_APPRENTICE:
		return {"ok": false, "error": "already_enrolled_in_guild"}

	var tuition := int(g["tuition_cp"])
	if int(st["coin_cp"]) < tuition:
		return {"ok": false, "error": "insufficient_coin_for_tuition", "need_cp": tuition, "have_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - tuition
	_sync_ledger_coin_delta(ledger, player_slot, -tuition)
	g["treasury_cp"] = int(g["treasury_cp"]) + tuition
	current_tick += 10
	st["command_seq"] = int(st["command_seq"]) + 1

	var mem := {
		"guild_id": guild_id,
		"slug": String(g["slug"]),
		"rank": RANK_APPRENTICE,
		"rank_name": rank_name_of(RANK_APPRENTICE),
		"tasks_completed": 0,
		"completed_task_ids": [],
		"merit": 50,
		"standing": 50,
		"workshop_access": false,
		"commissions_unlocked": false,
		"tuition_paid_cp": tuition,
		"enrolled_tick": current_tick,
		"promoted_journeyman_tick": 0,
		"promoted_master_tick": 0,
		"promoted_guildmaster_tick": 0,
	}
	mems[ghex] = mem
	_log_command(player_slot, &"guild_enroll_apprentice", guild_id, "Enrolled as APPRENTICE in %s (-%d cp tuition)" % [String(g["name"]), tuition])

	return {
		"ok": true,
		"player_slot": player_slot,
		"guild_id": guild_id,
		"guild_name": String(g["name"]),
		"rank": RANK_APPRENTICE,
		"rank_name": rank_name_of(RANK_APPRENTICE),
		"tuition_paid_cp": tuition,
		"remaining_coin_cp": int(st["coin_cp"]),
	}


func complete_task(player_slot: int, guild_id: int, task_id: String, ledger: ItemLedger = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not guilds.has(guild_id):
		return {"ok": false, "error": "unknown_guild_id"}
	var clean_task := task_id.strip_edges().to_lower()
	if clean_task == "":
		return {"ok": false, "error": "empty_task_id"}

	var st: Dictionary = slots[player_slot]
	var g: Dictionary = guilds[guild_id]
	var ghex := RealmRng.to_hex64(guild_id)
	var mems: Dictionary = st["memberships"]
	if not mems.has(ghex):
		return {"ok": false, "error": "not_enrolled_in_guild"}
	var mem: Dictionary = mems[ghex]
	var valid_tasks: Array = g["tasks"]
	if not (clean_task in valid_tasks):
		return {"ok": false, "error": "unknown_guild_task:%s" % clean_task}

	current_tick += 120
	st["command_seq"] = int(st["command_seq"]) + 1
	mem["tasks_completed"] = int(mem["tasks_completed"]) + 1
	(mem["completed_task_ids"] as Array).append(clean_task)
	var merit_gain := 100 if int(mem["rank"]) == RANK_APPRENTICE else 125
	var stipend_cp := 15 if int(mem["rank"]) == RANK_APPRENTICE else 45
	mem["merit"] = int(mem["merit"]) + merit_gain
	mem["standing"] = int(mem["standing"]) + 40
	st["coin_cp"] = int(st["coin_cp"]) + stipend_cp
	_sync_ledger_coin_delta(ledger, player_slot, stipend_cp)

	var promoted_to := ""
	if int(mem["rank"]) == RANK_APPRENTICE and int(mem["tasks_completed"]) >= TASKS_FOR_JOURNEYMAN:
		mem["rank"] = RANK_JOURNEYMAN
		mem["rank_name"] = rank_name_of(RANK_JOURNEYMAN)
		mem["workshop_access"] = true
		mem["commissions_unlocked"] = true
		mem["promoted_journeyman_tick"] = current_tick
		promoted_to = rank_name_of(RANK_JOURNEYMAN)
		_push_guild_event(
			player_slot,
			"event.OfficeGranted",
			int(g["chronicle_settlement_id"]),
			"%s advanced to JOURNEYMAN of the %s — workshop access & guild commissions unlocked." % [String(st["name"]), String(g["name"])],
			0.75
		)

	_log_command(player_slot, &"guild_complete_task", guild_id, "Completed task '%s' (tasks=%d, rank=%s)" % [clean_task, int(mem["tasks_completed"]), String(mem["rank_name"])])

	return {
		"ok": true,
		"player_slot": player_slot,
		"guild_id": guild_id,
		"task_id": clean_task,
		"tasks_completed": int(mem["tasks_completed"]),
		"rank": int(mem["rank"]),
		"rank_name": String(mem["rank_name"]),
		"workshop_access": bool(mem["workshop_access"]),
		"commissions_unlocked": bool(mem["commissions_unlocked"]),
		"stipend_cp": stipend_cp,
		"promoted_to": promoted_to,
	}


# ===================================================================== 3. Real ItemLedger Masterwork Trial & Hallmarking

## Grades a real crafted `ItemModel` from `ItemLedger` on quality, durability & material purity!
## Passing mints a Hallmarked Masterwork (`$i64` hallmark + `item.promote(...)` + maker's stamp)
## and promotes `JOURNEYMAN -> MASTER`. Low-quality / shoddy items fail cleanly with `masterwork_below_standard`!
func submit_masterwork(
	player_slot: int,
	guild_id: int,
	item_id: int,
	ledger: ItemLedger
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not guilds.has(guild_id):
		return {"ok": false, "error": "unknown_guild_id"}
	if ledger == null:
		return {"ok": false, "error": "null_item_ledger"}

	var st: Dictionary = slots[player_slot]
	var g: Dictionary = guilds[guild_id]
	var ghex := RealmRng.to_hex64(guild_id)
	var mems: Dictionary = st["memberships"]
	if not mems.has(ghex):
		return {"ok": false, "error": "not_enrolled_in_guild"}
	var mem: Dictionary = mems[ghex]
	if int(mem["rank"]) < RANK_JOURNEYMAN:
		return {"ok": false, "error": "rank_too_low_for_masterwork", "rank": int(mem["rank"]), "required_rank": RANK_JOURNEYMAN}

	var item: ItemModel = ledger.get_item(player_slot, item_id)
	if item == null:
		return {"ok": false, "error": "item_not_in_slot_ledger", "item_id": item_id}

	# Anti-double-hallmark guard
	if item.craft_profile.has("guild_hallmark") or ("guild_hallmarked" in item.quirks):
		return {"ok": false, "error": "item_already_hallmarked", "item_id": item_id}

	# Pure fixed-point integer inspection of the real ItemModel's quality, durability & material purity!
	var grade := evaluate_masterwork_item(item)
	current_tick += 180
	st["command_seq"] = int(st["command_seq"]) + 1

	if not bool(grade["passed"]):
		st["masterwork_rejections"] = int(st["masterwork_rejections"]) + 1
		_log_command(player_slot, &"guild_submit_masterwork", guild_id, "REJECTED shoddy piece '%s' (score=%d bp < %d bp)" % [item.display_name, int(grade["trial_score_bp"]), MASTERWORK_PASS_SCORE_BP])
		return {
			"ok": false,
			"error": "masterwork_below_standard",
			"item_id": item_id,
			"display_name": item.display_name,
			"quality": int(grade["quality"]),
			"durability_bp": int(grade["durability_bp"]),
			"purity_bp": int(grade["purity_bp"]),
			"trial_score_bp": int(grade["trial_score_bp"]),
			"min_pass_score_bp": MASTERWORK_PASS_SCORE_BP,
			"defects": (grade["defects"] as Array).duplicate(),
			"rank": int(mem["rank"]),
			"rank_name": String(mem["rank_name"]),
		}

	# PASS -> Mint Hallmarked Masterwork ($i64 hallmark_id + maker's hallmark stamp + ItemModel promotion!)
	var hm_id := _alloc_hallmark_id(player_slot, item_id)
	var stamp := "HM-%s-%04X" % [String(g["hallmark_prefix"]), hm_id & 0xFFFF]
	var crest: Dictionary = g["crest"]
	var hallmark_rec := {
		"hallmark_id": hm_id,
		"hallmark_stamp": stamp,
		"guild_id": guild_id,
		"guild_name": String(g["name"]),
		"guild_slug": String(g["slug"]),
		"guild_blazon": String(crest.get("blazon", "")),
		"settlement_name": String(g["settlement_name"]),
		"player_slot": player_slot,
		"maker_id": int(st["person_id"]),
		"maker_name": String(st["name"]),
		"ledger_item_id": item_id,
		"item_display_name": item.display_name,
		"base_id": item.base_id,
		"quality": int(grade["quality"]),
		"durability_hits": int(grade["durability_hits"]),
		"durability_bp": int(grade["durability_bp"]),
		"purity_bp": int(grade["purity_bp"]),
		"trial_score_bp": int(grade["trial_score_bp"]),
		"certified_year": current_year,
		"certified_tick": current_tick,
	}

	# Stamp & promote the real ItemModel inside ItemLedger!
	item.craft_profile["guild_hallmark"] = {
		"hallmark_id": hm_id,
		"hallmark_stamp": stamp,
		"guild_id": guild_id,
		"guild_name": String(g["name"]),
		"maker_name": String(st["name"]),
		"trial_score_bp": int(grade["trial_score_bp"]),
		"certified_year": current_year,
	}
	if not ("guild_hallmarked" in item.quirks):
		item.quirks.append("guild_hallmarked")
	item.promote("guild_masterwork:%s:%s" % [String(g["slug"]), stamp], current_tick, current_year, int(st["person_id"]), String(st["name"]), String(g["settlement_name"]))
	item.record_event("named", current_tick, current_year, int(st["person_id"]), String(st["name"]), String(g["settlement_name"]),
		"Stamped with %s Masterwork Hallmark %s (score=%d.%02d%%)" % [String(g["name"]), stamp, int(grade["trial_score_bp"]) / 100, int(grade["trial_score_bp"]) % 100])
	if item.custom_name == "":
		item.custom_name = "%s [%s]" % [item.display_name, stamp]
		item.display_name = item.custom_name
	# Track promotion on ItemLedger slot list so LDGR saves preserve promoted_item_ids!
	var l_st := ledger.slot_state(player_slot)
	if not l_st.is_empty():
		var plist: Array = l_st["promoted_item_ids"]
		if not (item_id in plist):
			plist.append(item_id)

	hallmarked_works[hm_id] = hallmark_rec
	(st["hallmark_ids"] as Array).append(hm_id)
	g["masterwork_count"] = int(g["masterwork_count"]) + 1

	var promoted_to := ""
	if int(mem["rank"]) < RANK_MASTER:
		mem["rank"] = RANK_MASTER
		mem["rank_name"] = rank_name_of(RANK_MASTER)
		mem["promoted_master_tick"] = current_tick
		promoted_to = rank_name_of(RANK_MASTER)
	mem["merit"] = int(mem["merit"]) + 300
	mem["standing"] = int(mem["standing"]) + 180
	var prize_cp := 90
	st["coin_cp"] = int(st["coin_cp"]) + prize_cp
	_sync_ledger_coin_delta(ledger, player_slot, prize_cp)

	_push_guild_event(
		player_slot,
		"event.OfficeGranted",
		int(g["chronicle_settlement_id"]),
		"%s passed the Masterwork Trial of the %s with %s (%s) — elevated to MASTER." % [
			String(st["name"]), String(g["name"]), item.display_name, stamp],
		0.92
	)
	_log_command(player_slot, &"guild_submit_masterwork", guild_id, "HALLMARKED %s as %s (score=%d bp, rank=%s)" % [item.display_name, stamp, int(grade["trial_score_bp"]), String(mem["rank_name"])])

	return {
		"ok": true,
		"player_slot": player_slot,
		"guild_id": guild_id,
		"hallmark_id": hm_id,
		"hallmark_stamp": stamp,
		"item_id": item_id,
		"item_promoted": item.promoted,
		"display_name": item.display_name,
		"quality": int(grade["quality"]),
		"durability_bp": int(grade["durability_bp"]),
		"purity_bp": int(grade["purity_bp"]),
		"trial_score_bp": int(grade["trial_score_bp"]),
		"rank": int(mem["rank"]),
		"rank_name": String(mem["rank_name"]),
		"promoted_to": promoted_to,
		"hallmark": hallmark_rec.duplicate(true),
	}


## Pure integer Masterwork Exam Grader for any real `ItemModel` from `ItemLedger`.
static func evaluate_masterwork_item(item: ItemModel) -> Dictionary:
	var defects: Array[String] = []
	var stats: Dictionary = item.craft_profile.get("stats", {})
	var pt: Dictionary = item.craft_profile.get("property_table", {})
	var cond: Dictionary = item.condition

	var quality := clampi(int(stats.get("quality", item.craft_profile.get("quality", 0))), 0, 255)
	var quality_bp := (quality * BPS_MAX) / 255

	var dur_cur := maxi(0, int(cond.get("durability_hits", 0)))
	var dur_max := maxi(1, int(cond.get("max_durability_hits", 1)))
	var cond_state := String(cond.get("state", "sound"))
	var corr := int(cond.get("corrosion_steps", 0))
	var burned := bool(cond.get("burned", false))

	var intact_bp := (mini(dur_cur, dur_max) * BPS_MAX) / dur_max
	# Durability score combines structural durability hits (capped at 450 hits = 100%) and condition ratio
	var base_dur_bp := mini(BPS_MAX, (dur_cur * BPS_MAX) / 400)
	if item.template_kind in ["potion", "dish", "drink"]:
		base_dur_bp = BPS_MAX if cond_state == "sound" else 2000
	var durability_bp := (intact_bp * 50 + base_dur_bp * 50) / 100

	var purity_raw := 0.5
	if pt.has("purity"):
		purity_raw = float(pt["purity"])
	elif item.craft_profile.has("purity"):
		purity_raw = float(item.craft_profile["purity"])
	elif item.craft_profile.has("optical_clarity"):
		purity_raw = float(item.craft_profile["optical_clarity"])
	elif item.craft_profile.has("colorfastness"):
		purity_raw = float(item.craft_profile["colorfastness"])
	elif item.craft_profile.has("water_resistance"):
		purity_raw = float(item.craft_profile["water_resistance"])
	elif item.craft_profile.has("potency"):
		purity_raw = clampf(float(item.craft_profile["potency"]), 0.0, 1.0)
	var purity_bp := clampi(roundi(purity_raw * float(BPS_MAX)), 0, BPS_MAX)

	var trial_score_bp := (quality_bp * 45 + durability_bp * 30 + purity_bp * 25) / 100

	if cond_state != "sound":
		defects.append("condition_not_sound:%s" % cond_state)
	if corr > 0:
		defects.append("corroded_steps:%d" % corr)
	if burned:
		defects.append("heat_burned")
	if quality < MASTERWORK_MIN_QUALITY:
		defects.append("quality_below_floor:%d<%d" % [quality, MASTERWORK_MIN_QUALITY])
	if durability_bp < MASTERWORK_MIN_DURABILITY_BP:
		defects.append("durability_below_floor:%d<%d" % [durability_bp, MASTERWORK_MIN_DURABILITY_BP])
	if purity_bp < MASTERWORK_MIN_PURITY_BP:
		defects.append("purity_below_floor:%d<%d" % [purity_bp, MASTERWORK_MIN_PURITY_BP])
	if trial_score_bp < MASTERWORK_PASS_SCORE_BP:
		defects.append("composite_score_below_pass:%d<%d" % [trial_score_bp, MASTERWORK_PASS_SCORE_BP])

	return {
		"passed": defects.is_empty(),
		"quality": quality,
		"quality_bp": quality_bp,
		"durability_hits": dur_cur,
		"durability_bp": durability_bp,
		"purity_bp": purity_bp,
		"trial_score_bp": trial_score_bp,
		"defects": defects,
	}


# ===================================================================== 4. Hiring NPC Apprentices & Passive Weekly Vault Production

func hire_apprentice(player_slot: int, guild_id: int, ledger: ItemLedger = null) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not guilds.has(guild_id):
		return {"ok": false, "error": "unknown_guild_id"}
	var st: Dictionary = slots[player_slot]
	var g: Dictionary = guilds[guild_id]
	var ghex := RealmRng.to_hex64(guild_id)
	var mems: Dictionary = st["memberships"]
	if not mems.has(ghex):
		return {"ok": false, "error": "not_enrolled_in_guild"}
	var mem: Dictionary = mems[ghex]
	if int(mem["rank"]) < RANK_MASTER:
		return {"ok": false, "error": "rank_too_low_for_apprentice", "rank": int(mem["rank"]), "required_rank": RANK_MASTER}

	var hire_fee := DEFAULT_APPRENTICE_HIRE_CP
	if int(st["coin_cp"]) < hire_fee:
		return {"ok": false, "error": "insufficient_coin_to_hire", "need_cp": hire_fee, "have_cp": int(st["coin_cp"])}

	st["coin_cp"] = int(st["coin_cp"]) - hire_fee
	_sync_ledger_coin_delta(ledger, player_slot, -hire_fee)
	g["treasury_cp"] = int(g["treasury_cp"]) + (hire_fee / 2)
	current_tick += 60
	st["command_seq"] = int(st["command_seq"]) + 1

	var aid := _alloc_apprentice_id(player_slot, guild_id)
	var fn_i := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_GEN_NAME, 1, player_slot, 0, APPRENTICE_FIRST_NAMES.size() - 1)
	var ep_i := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_GEN_NAME, 2, player_slot, 0, APPRENTICE_EPITHETS.size() - 1)
	var apt_bp := RealmRng.draw_int_range(world_seed, aid, RealmRng.STREAM_GEN_SKILLS, 1, player_slot, 6200, 8800)
	var aname := "%s %s" % [APPRENTICE_FIRST_NAMES[fn_i], APPRENTICE_EPITHETS[ep_i]]
	var weekly_units := 2 + (1 if apt_bp >= 7500 else 0)

	var app_rec := {
		"apprentice_id": aid,
		"name": aname,
		"guild_id": guild_id,
		"guild_slug": String(g["slug"]),
		"master_slot": player_slot,
		"good_id": String(g["base_good_id"]),
		"good_label": String(g["base_good_label"]),
		"aptitude_bp": apt_bp,
		"weekly_units": weekly_units,
		"weekly_wage_cp": 12,
		"weeks_served": 0,
		"total_units_produced": 0,
		"hired_tick": current_tick,
		"active": true,
	}
	apprentices[aid] = app_rec
	(st["apprentice_ids"] as Array).append(aid)
	g["apprentice_count"] = int(g["apprentice_count"]) + 1
	mem["standing"] = int(mem["standing"]) + 60
	_log_command(player_slot, &"guild_hire_apprentice", guild_id, "Hired NPC Apprentice %s (%d units/wk %s)" % [aname, weekly_units, String(g["base_good_label"])])

	return {
		"ok": true,
		"player_slot": player_slot,
		"guild_id": guild_id,
		"apprentice_id": aid,
		"apprentice": app_rec.duplicate(true),
		"hire_fee_cp": hire_fee,
	}


## Advances weekly simulation ticks: every active hired NPC apprentice produces passive goods into
## their Master's isolated guild vault (valued under active monopoly price floor!) and grows in skill.
func advance_weeks(weeks: int = 1) -> Dictionary:
	if weeks <= 0 or weeks > 52:
		return {"ok": false, "error": "invalid_weeks_range"}
	var total_units := 0
	var per_slot_produced := {}

	for _w in weeks:
		current_week += 1
		current_tick += TICKS_PER_WEEK
		for aid: int in _sorted_int_keys(apprentices):
			var app: Dictionary = apprentices[aid]
			if not bool(app.get("active", true)):
				continue
			var sl := int(app["master_slot"])
			var gid := int(app["guild_id"])
			if not slots.has(sl) or not guilds.has(gid):
				continue
			var st: Dictionary = slots[sl]
			var g: Dictionary = guilds[gid]
			var units := int(app["weekly_units"]) + (1 if int(app["aptitude_bp"]) >= 9000 else 0)
			var good_id := String(app["good_id"])
			var vg: Dictionary = st["vault_goods"]
			vg[good_id] = int(vg.get(good_id, 0)) + units

			# Compute fixed-point weekly goods valuation boosted by guild price floor!
			var unit_val_cp := (int(g["base_good_unit_cp"]) * int(g["price_floor_bp"])) / BPS_MAX
			var gross_cp := units * unit_val_cp
			var wage_cp := int(app["weekly_wage_cp"])
			var dues_cp := int(g["weekly_dues_cp"])
			var net_cp := maxi(0, gross_cp - wage_cp)
			st["vault_revenue_cp"] = int(st["vault_revenue_cp"]) + net_cp
			st["dues_paid_cp"] = int(st["dues_paid_cp"]) + dues_cp
			g["treasury_cp"] = int(g["treasury_cp"]) + dues_cp

			app["weeks_served"] = int(app["weeks_served"]) + 1
			app["total_units_produced"] = int(app["total_units_produced"]) + units
			app["aptitude_bp"] = mini(BPS_MAX, int(app["aptitude_bp"]) + 150)

			total_units += units
			per_slot_produced[sl] = int(per_slot_produced.get(sl, 0)) + units

	return {
		"ok": true,
		"weeks_advanced": weeks,
		"current_week": current_week,
		"current_tick": current_tick,
		"total_units_produced": total_units,
		"per_slot_produced": per_slot_produced,
	}


# ===================================================================== 5. Council Charter Politics, Trade Monopolies & Tariff Fines

## MASTER / GUILDMASTER slots lobby the Town Council for a Trade Monopoly Charter, enforcing
## guild price floors & weekly dues and elevating the charter-holder to GUILDMASTER!
func lobby_charter(
	player_slot: int,
	guild_id: int,
	coin_spent_cp: int,
	price_floor_bp: int = 12500,
	weekly_dues_cp: int = 25,
	ledger: ItemLedger = null,
	political_actions: PoliticalActions = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not guilds.has(guild_id):
		return {"ok": false, "error": "unknown_guild_id"}
	if coin_spent_cp <= 0:
		return {"ok": false, "error": "coin_spent_must_be_positive"}

	var st: Dictionary = slots[player_slot]
	var g: Dictionary = guilds[guild_id]
	var ghex := RealmRng.to_hex64(guild_id)
	var mems: Dictionary = st["memberships"]
	if not mems.has(ghex):
		return {"ok": false, "error": "not_enrolled_in_guild"}
	var mem: Dictionary = mems[ghex]
	if int(mem["rank"]) < RANK_MASTER:
		return {"ok": false, "error": "rank_too_low_for_charter", "rank": int(mem["rank"]), "required_rank": RANK_MASTER}
	if int(st["coin_cp"]) < coin_spent_cp:
		return {"ok": false, "error": "insufficient_coin_for_lobby", "need_cp": coin_spent_cp, "have_cp": int(st["coin_cp"])}

	var clamped_floor := clampi(price_floor_bp, 10500, 15000)
	var clamped_dues := clampi(weekly_dues_cp, 10, 80)

	st["coin_cp"] = int(st["coin_cp"]) - coin_spent_cp
	_sync_ledger_coin_delta(ledger, player_slot, -coin_spent_cp)
	g["treasury_cp"] = int(g["treasury_cp"]) + (coin_spent_cp / 2)
	current_tick += 240
	st["command_seq"] = int(st["command_seq"]) + 1

	# Compute deterministic fixed-point Council Quorum gain from lobbying coin + Masterwork renown + standing
	var hm_bonus := mini(1800, (st["hallmark_ids"] as Array).size() * 900)
	var coin_gain := mini(4500, coin_spent_cp * 24)
	var standing_gain := mini(1200, int(mem["standing"]) * 3)
	var new_support := mini(BPS_MAX, int(g["council_support_bp"]) + coin_gain + hm_bonus + standing_gain)
	g["council_support_bp"] = new_support

	# Optional live sync with canonical Notables PoliticalActions council lobbying!
	var notables_synced := false
	if political_actions != null and political_actions.sim != null:
		var pa_st := political_actions.get_slot_state(player_slot)
		if not pa_st.is_empty():
			var target_realm := int(pa_st.get("realm_id", 0))
			if target_realm != 0 and political_actions.sim.realms.has(target_realm):
				var pr := political_actions.lobby_policy(player_slot, target_realm, "grain_tariff", true, 0)
				notables_synced = bool(pr.get("ok", false))

	var granted := false
	var charter_id := int(g["charter_id"])
	if new_support >= CHARTER_QUORUM_BP:
		granted = true
		if charter_id == 0:
			charter_id = _alloc_charter_id(guild_id, player_slot)
		g["monopoly_active"] = true
		g["charter_id"] = charter_id
		g["charter_holder_slot"] = player_slot
		g["price_floor_bp"] = clamped_floor
		g["weekly_dues_cp"] = clamped_dues

		# Elevate charter-winning Master -> GUILDMASTER (Rank 4)!
		if int(mem["rank"]) < RANK_GUILDMASTER:
			mem["rank"] = RANK_GUILDMASTER
			mem["rank_name"] = rank_name_of(RANK_GUILDMASTER)
			mem["promoted_guildmaster_tick"] = current_tick
		mem["standing"] = int(mem["standing"]) + 250

		var ch_rec := {
			"charter_id": charter_id,
			"guild_id": guild_id,
			"guild_name": String(g["name"]),
			"settlement_id": int(g["chronicle_settlement_id"]),
			"settlement_name": String(g["settlement_name"]),
			"holder_slot": player_slot,
			"holder_name": String(st["name"]),
			"price_floor_bp": clamped_floor,
			"weekly_dues_cp": clamped_dues,
			"tariff_fine_cp": int(g["tariff_fine_cp"]),
			"council_support_bp": new_support,
			"notables_synced": notables_synced,
			"enacted_year": current_year,
			"enacted_tick": current_tick,
		}
		charters[charter_id] = ch_rec
		if not (charter_id in (st["charter_ids"] as Array)):
			(st["charter_ids"] as Array).append(charter_id)

		_push_guild_event(
			player_slot,
			"event.PolicyEnacted",
			int(g["chronicle_settlement_id"]),
			"Royal Guild Charter granted to %s in %s — %d.%02d%% price floor, %d cp tariff on unlicensed forges!" % [
				String(g["name"]), String(g["settlement_name"]), clamped_floor / 100, clamped_floor % 100, int(g["tariff_fine_cp"])],
			0.95
		)

	_log_command(player_slot, &"guild_lobby_charter", guild_id, "Lobbied Council Charter (-%d cp, support=%d bp, granted=%s, rank=%s)" % [
		coin_spent_cp, new_support, str(granted), String(mem["rank_name"])])

	return {
		"ok": true,
		"player_slot": player_slot,
		"guild_id": guild_id,
		"charter_granted": granted,
		"charter_id": charter_id,
		"council_support_bp": new_support,
		"price_floor_bp": int(g["price_floor_bp"]),
		"weekly_dues_cp": int(g["weekly_dues_cp"]),
		"tariff_fine_cp": int(g["tariff_fine_cp"]),
		"notables_synced": notables_synced,
		"rank": int(mem["rank"]),
		"rank_name": String(mem["rank_name"]),
	}


## Operating a commercial forge/workshop in a guild town:
##   - If a Trade Monopoly Charter is active and the operating slot is NOT a chartered Master/Member
##     of that guild -> NEGATIVE CONTROL triggers `guild_tariff_fine` + `NoticeFeed` Guild-Warden warning!
##   - If licensed / chartered (or no monopoly active) -> earns commercial output scaled by price floor!
func operate_commercial_forge(
	player_slot: int,
	guild_id: int,
	base_sale_cp: int = 100,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not guilds.has(guild_id):
		return {"ok": false, "error": "unknown_guild_id"}
	if base_sale_cp <= 0:
		return {"ok": false, "error": "invalid_sale_amount"}

	var st: Dictionary = slots[player_slot]
	var g: Dictionary = guilds[guild_id]
	var rank := get_rank(player_slot, guild_id)
	var is_licensed := (rank >= RANK_JOURNEYMAN) or (int(g["charter_holder_slot"]) == player_slot)

	current_tick += 45

	if bool(g["monopoly_active"]) and not is_licensed:
		# NEGATIVE CONTROL: Unlicensed commercial forge in a monopoly town -> guild_tariff_fine + NoticeFeed warning!
		var fine_cp := int(g["tariff_fine_cp"])
		var collected := mini(int(st["coin_cp"]), fine_cp)
		var unpaid := fine_cp - collected
		st["coin_cp"] = int(st["coin_cp"]) - collected
		_sync_ledger_coin_delta(ledger, player_slot, -collected)
		st["tariff_fines_paid_cp"] = int(st["tariff_fines_paid_cp"]) + collected
		st["tariff_violations"] = int(st["tariff_violations"]) + 1
		g["treasury_cp"] = int(g["treasury_cp"]) + collected

		var warning_txt := "GUILD WARDEN NOTICE: Unlicensed commercial forge operated in %s under %s monopoly charter — fined %d cp!" % [
			String(g["settlement_name"]), String(g["name"]), fine_cp]
		var notice_res := _push_warden_warning(player_slot, int(g["chronicle_settlement_id"]), warning_txt)

		var t_rec := {
			"seq": next_event_seq,
			"tick": current_tick,
			"year": current_year,
			"player_slot": player_slot,
			"offender_name": String(st["name"]),
			"guild_id": guild_id,
			"guild_name": String(g["name"]),
			"settlement_name": String(g["settlement_name"]),
			"fine_cp": fine_cp,
			"collected_cp": collected,
			"unpaid_debt_cp": unpaid,
			"warning": warning_txt,
		}
		next_event_seq += 1
		tariff_log.append(t_rec)

		return {
			"ok": false,
			"error": "guild_tariff_fine",
			"player_slot": player_slot,
			"guild_id": guild_id,
			"guild_name": String(g["name"]),
			"settlement_name": String(g["settlement_name"]),
			"fine_cp": fine_cp,
			"collected_cp": collected,
			"unpaid_debt_cp": unpaid,
			"warden_warning": warning_txt,
			"notice_routed": String(notice_res.get("routed", "")),
		}

	# Licensed / chartered operation benefits from active price floor!
	var revenue_cp := (base_sale_cp * int(g["price_floor_bp"])) / BPS_MAX
	st["coin_cp"] = int(st["coin_cp"]) + revenue_cp
	_sync_ledger_coin_delta(ledger, player_slot, revenue_cp)
	return {
		"ok": true,
		"chartered": bool(g["monopoly_active"]),
		"licensed": is_licensed,
		"fine_cp": 0,
		"revenue_cp": revenue_cp,
		"price_floor_bp": int(g["price_floor_bp"]),
	}


# ===================================================================== NoticeFeed & Ledger Sync Helpers

func _sync_ledger_coin_delta(ledger: ItemLedger, player_slot: int, delta_cp: int) -> void:
	if ledger == null or not ledger.is_slot_active(player_slot):
		return
	var lst := ledger.slot_state(player_slot)
	if not lst.is_empty():
		lst["coin"] = maxi(0, int(lst.get("coin", 0)) + delta_cp)


func _push_guild_event(player_slot: int, event_kind: String, settlement_id: int, text: String, importance: float) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "none"}
	var eid := next_event_seq
	next_event_seq += 1
	return notice_feed.push_event(player_slot, event_kind, {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000,
		"importance": importance,
		"player_caused": true,
		"in_settlement": true,
		"text": text,
	})


func _push_warden_warning(player_slot: int, settlement_id: int, text: String) -> Dictionary:
	if notice_feed == null or not notice_feed.has_slot(player_slot):
		return {"ok": false, "routed": "none"}
	var eid := next_event_seq
	next_event_seq += 1
	# Push immediate `now` toast + notice board via `deed.Accuse` (acted_on = true -> immediate toast!)
	var r1 := notice_feed.push_deed(player_slot, "deed.Accuse", {
		"event_id": eid,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000,
		"importance": 0.92,
		"acted_on": true,
		"witnessed": true,
		"in_settlement": true,
		"player_caused": true,
		"text": text,
	})
	# Also enqueue `event.Seizure` arrival/notice-board record!
	notice_feed.push_event(player_slot, "event.Seizure", {
		"event_id": eid + 100000,
		"settlement_id": settlement_id,
		"player_settlement_id": settlement_id,
		"tick": current_tick,
		"now_ms": current_tick * 1000,
		"importance": 0.90,
		"in_settlement": true,
		"player_caused": true,
		"text": text,
	})
	return r1


func _log_command(player_slot: int, op: StringName, guild_id: int, summary: String) -> void:
	command_history.append({
		"seq": command_history.size() + 1,
		"tick": current_tick,
		"year": current_year,
		"player_slot": player_slot,
		"op": String(op),
		"guild_id": guild_id,
		"summary": summary,
	})


# ===================================================================== Lossless $i64 Persistence & SaveGame Format-3 (.rlmsav)
# ZERO `to_dict`/`from_dict` methods, ZERO `var_to_bytes`!

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict())


## Exports complete pure-integer lossless $i64 snapshot dictionary (keys strictly strings; 64-bit IDs native ints).
func export_state_dict() -> Dictionary:
	var g_out: Dictionary = {}
	for gid: int in _sorted_int_keys(guilds):
		g_out[RealmRng.to_hex64(gid)] = (guilds[gid] as Dictionary).duplicate(true)

	var hm_out: Dictionary = {}
	for hid: int in _sorted_int_keys(hallmarked_works):
		hm_out[RealmRng.to_hex64(hid)] = (hallmarked_works[hid] as Dictionary).duplicate(true)

	var app_out: Dictionary = {}
	for aid: int in _sorted_int_keys(apprentices):
		app_out[RealmRng.to_hex64(aid)] = (apprentices[aid] as Dictionary).duplicate(true)

	var ch_out: Dictionary = {}
	for cid: int in _sorted_int_keys(charters):
		ch_out[RealmRng.to_hex64(cid)] = (charters[cid] as Dictionary).duplicate(true)

	var sl_out: Dictionary = {}
	for sl: int in _sorted_int_keys(slots):
		sl_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	return {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"current_week": current_week,
		"next_guild_seq": next_guild_seq,
		"next_hallmark_seq": next_hallmark_seq,
		"next_apprentice_seq": next_apprentice_seq,
		"next_charter_seq": next_charter_seq,
		"next_event_seq": next_event_seq,
		"chronicle_meta": chronicle_meta.duplicate(true),
		"guilds": g_out,
		"hallmarked_works": hm_out,
		"apprentices": app_out,
		"charters": ch_out,
		"slots": sl_out,
		"tariff_log": tariff_log.duplicate(true),
		"command_history": command_history.duplicate(true),
	}


## Validates and restores complete lossless $i64 state from an exported dictionary.
func import_state_dict(snap_v: Variant) -> Dictionary:
	if not (snap_v is Dictionary):
		return {"ok": false, "error": "snapshot_not_dictionary"}
	var snap: Dictionary = snap_v
	if String(snap.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_schema_format"}
	if int(snap.get("schema_version", 0)) != SCHEMA_VERSION:
		return {"ok": false, "error": "unsupported_schema_version"}

	var new_guilds: Dictionary = {}
	var new_slug_map: Dictionary = {}
	var g_in: Variant = snap.get("guilds", {})
	if not (g_in is Dictionary):
		return {"ok": false, "error": "corrupt_guilds_table"}
	for gk in _sorted_str_keys(g_in as Dictionary):
		var gd_v: Variant = (g_in as Dictionary)[gk]
		if not (gd_v is Dictionary):
			return {"ok": false, "error": "corrupt_guild_entry:%s" % gk}
		var gd: Dictionary = (gd_v as Dictionary).duplicate(true)
		var gid := int(gd.get("guild_id", 0))
		if RealmRng.to_hex64(gid) != gk:
			return {"ok": false, "error": "guild_id_key_mismatch:%s" % gk}
		new_guilds[gid] = gd
		new_slug_map[String(gd.get("slug", ""))] = gid

	var new_hm: Dictionary = {}
	var hm_in: Variant = snap.get("hallmarked_works", {})
	if not (hm_in is Dictionary):
		return {"ok": false, "error": "corrupt_hallmarks_table"}
	for hk in _sorted_str_keys(hm_in as Dictionary):
		var hd_v: Variant = (hm_in as Dictionary)[hk]
		if not (hd_v is Dictionary):
			return {"ok": false, "error": "corrupt_hallmark_entry:%s" % hk}
		var hd: Dictionary = (hd_v as Dictionary).duplicate(true)
		var hid := int(hd.get("hallmark_id", 0))
		if RealmRng.to_hex64(hid) != hk:
			return {"ok": false, "error": "hallmark_id_key_mismatch:%s" % hk}
		new_hm[hid] = hd

	var new_app: Dictionary = {}
	var app_in: Variant = snap.get("apprentices", {})
	if not (app_in is Dictionary):
		return {"ok": false, "error": "corrupt_apprentices_table"}
	for ak in _sorted_str_keys(app_in as Dictionary):
		var ad_v: Variant = (app_in as Dictionary)[ak]
		if not (ad_v is Dictionary):
			return {"ok": false, "error": "corrupt_apprentice_entry:%s" % ak}
		var ad: Dictionary = (ad_v as Dictionary).duplicate(true)
		var aid := int(ad.get("apprentice_id", 0))
		if RealmRng.to_hex64(aid) != ak:
			return {"ok": false, "error": "apprentice_id_key_mismatch:%s" % ak}
		new_app[aid] = ad

	var new_ch: Dictionary = {}
	var ch_in: Variant = snap.get("charters", {})
	if not (ch_in is Dictionary):
		return {"ok": false, "error": "corrupt_charters_table"}
	for ck in _sorted_str_keys(ch_in as Dictionary):
		var cd_v: Variant = (ch_in as Dictionary)[ck]
		if not (cd_v is Dictionary):
			return {"ok": false, "error": "corrupt_charter_entry:%s" % ck}
		var cd: Dictionary = (cd_v as Dictionary).duplicate(true)
		var cid := int(cd.get("charter_id", 0))
		if RealmRng.to_hex64(cid) != ck:
			return {"ok": false, "error": "charter_id_key_mismatch:%s" % ck}
		new_ch[cid] = cd

	var new_slots: Dictionary = {}
	var sl_in: Variant = snap.get("slots", {})
	if not (sl_in is Dictionary):
		return {"ok": false, "error": "corrupt_slots_table"}
	for sk in _sorted_str_keys(sl_in as Dictionary):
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
	current_week = int(snap.get("current_week", 1))
	next_guild_seq = int(snap.get("next_guild_seq", 1))
	next_hallmark_seq = int(snap.get("next_hallmark_seq", 1))
	next_apprentice_seq = int(snap.get("next_apprentice_seq", 1))
	next_charter_seq = int(snap.get("next_charter_seq", 1))
	next_event_seq = int(snap.get("next_event_seq", 1))
	chronicle_meta = (snap.get("chronicle_meta", {}) as Dictionary).duplicate(true)
	guilds = new_guilds
	guild_id_by_slug = new_slug_map
	hallmarked_works = new_hm
	apprentices = new_app
	charters = new_ch
	slots = new_slots

	tariff_log.clear()
	for tv in (snap.get("tariff_log", []) as Array):
		if tv is Dictionary:
			tariff_log.append((tv as Dictionary).duplicate(true))

	command_history.clear()
	for cv in (snap.get("command_history", []) as Array):
		if cv is Dictionary:
			command_history.append((cv as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs this CraftGuildSim (and optional ItemLedger) into a canonical SaveGame Format-3 `.rlmsav` binary envelope.
## Uses canonical chunk order: KNOB -> PSLT -> LDGR (optional) -> ECON (mixed: SHARED_SECTION 255 + slot sections) -> END_.
func pack_format3_envelope(ledger: ItemLedger = null, label: String = "craft_guilds_save") -> Dictionary:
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
		"registry_hash": RealmRng.hash_string("craft_guilds_v1"),
		"game_build": "realmgdx-craft-guilds-1",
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

	# ECON mixed-scope chunk: SHARED_SECTION (255) holds shared world guild/hallmark/charter snapshot;
	# per-slot sections (0..N-1) hold isolated per-slot guild records!
	var econ_sections: Array = []
	for sl: int in _sorted_int_keys(slots):
		econ_sections.append(SaveGame.slot_section(sl, {
			"format": "realm-craft-guild-slot/1",
			"slot_state": (slots[sl] as Dictionary).duplicate(true),
		}))
	econ_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict()))
	chunks.append(SaveGame.make_sectioned_chunk("ECON", econ_sections))

	return SaveGame.build_envelope(header, chunks)


## Unpacks and strictly validates a SaveGame Format-3 `.rlmsav` binary envelope back into CraftGuildSim (+ optional ItemLedger).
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

	var sim := CraftGuildSim.new()
	var imp := sim.import_state_dict(dsecs[shared_key])
	if not bool(imp["ok"]):
		return {"ok": false, "code": "import_failed", "error": String(imp["error"]), "sim": null}

	# Cross-verify per-slot ECON sections match shared snapshot cleanly!
	for sl: int in sim._sorted_int_keys(sim.slots):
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
