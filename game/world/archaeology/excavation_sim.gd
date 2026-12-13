class_name ExcavationSim
extends RefCounted
## Pure Fixed-Point Integer Archaeological Excavation, Multi-Era Stratigraphy & Lost-Age Artifact
## Restoration Engine natively inside `game/world/archaeology/` for REALM: Living World (`RealmGDX`).
##
## Features:
##   - Chronicle-Anchored Multi-Era Dig Sites (3 Geological Strata):
##       Stratum 1 (Upper):   `war_of_ashes` — War of Ashes (scorched loam & ash)
##       Stratum 2 (Middle):  `old_empire`   — Old Empire (imperial mortar & mosaic ruins)
##       Stratum 3 (Deepest): `first_dawn`   — First Dawn (ochre clay & mythic monolith relics)
##     Anchored directly to live C++ `Chronicle` settlements (ruined & historical), vanished realms/
##     dynasties, historical years (plus optional `EpochScrubber` 300-year ruin lineage), and genuine
##     Rule-of-Tincture-compliant `HeraldryGenerator` vanished-house coats of arms / seals!
##   - Careful Brush vs Hasty Pickaxe Excavation (`VOXD` Strata Carving):
##       * `brush`:   +2500 bp (25%) progress/pass, 3 fine VOXD carved cells/pass, preserves fragile
##                    artifact integrity strictly in 9000..10000 bp (90..100% museum-grade!).
##       * `pickaxe`: +7500 bp (75%) progress/pass (3x faster!), 9 coarse VOXD carved cells/pass (3x!),
##                    risks shattering delicate relics (integrity drops sharply -> shattered negative control!).
##   - 5 Slot-Scoped `CommandOps`: `arch_survey_site`, `arch_excavate_layer`, `arch_restore_artifact`,
##     `arch_donate_museum`, `arch_sell_antiquities`.
##   - Restoring intact multi-fragment finds mints a named promoted `$i64` historical artifact into
##     `ItemLedger` bearing its exact era, vanished dynasty, historical year, and excavation year.
##   - 2-Player Isolated Scholarly Choice:
##       * Great Library / Museum donation -> unlocks Codex lore, permanent faction & scholarly prestige,
##         and `NoticeFeed` scholarly acclaim (0 gold windfall).
##       * Private collector sale -> immediate gold windfall (0 scholarly prestige, 0 Codex lore).
##       * Strict anti-double-restoration & anti-double-turnin guards.
##   - Lossless `$i64` + `VOXD` persistence via `export_state_dict()` / `import_state_dict()` (ZERO
##     `to_dict`/`from_dict`, ZERO `var_to_bytes`) round-tripped through `SaveGame` Format-3 `.rlmsav`.
##
## Strictly MULTIPLAYER_READY: ZERO player singletons, ZERO raw RNG, ZERO floats in core sim state.

const SCHEMA_FORMAT := "realm-archaeology-excavation-sim/1"
const VOXD_CHUNK_FORMAT := "realm-arch-voxd/1"
const SCHEMA_VERSION := 1
const BPS_MAX := 10000
const BRUSH_PROGRESS_BP := 2500         # 25% per careful brush pass (4 passes -> 100%)
const PICKAXE_PROGRESS_BP := 7500       # 75% per hasty pickaxe pass (3x faster!)
const BRUSH_VOXD_CELLS_PER_PASS := 3    # Fine controlled trowel/brush strata removal
const PICKAXE_VOXD_CELLS_PER_PASS := 9  # 3x coarser hasty pickaxe strata carving!
const MIN_RESTORABLE_INTEGRITY_BP := 4500
const MUSEUM_GRADE_INTEGRITY_BP := 8500
const FRAGMENTS_REQUIRED := 3
const GREAT_LIBRARY_CUSTODIAN_ID := 0x7A000001

const ARCHAEOLOGY_COMMANDS := [
	[&"arch_survey_site",      CommandOps.Route.SIM, ["site_id"]],
	[&"arch_excavate_layer",   CommandOps.Route.SIM, ["site_id", "stratum", "method"]],
	[&"arch_restore_artifact", CommandOps.Route.SIM, ["find_id"]],
	[&"arch_donate_museum",    CommandOps.Route.SIM, ["artifact_id"]],
	[&"arch_sell_antiquities", CommandOps.Route.SIM, ["artifact_id"]],
]

const VALID_METHODS: Array[String] = ["brush", "pickaxe"]

## Canonical 3-Era Geological Stratigraphy ordered surface -> bedrock (Stratum 1 -> 2 -> 3).
const STRATUM_SPECS := {
	1: {
		"depth": 1,
		"era_id": "war_of_ashes",
		"era_name": "War of Ashes",
		"soil_name": "Scorched Topsoil & Ash",
		"soil_palette_group": "stratum_topsoil",
		"age_offset_years": 35,
		"base_prestige": 65,
		"base_collector_cp": 240,
		"fragility_bp": 6500,
		"assembly_id": "stratified_dig_trench",
		"artifact_templates": [
			{"id": "ash_signet_ring",    "name": "Charred Ducal Signet Ring",     "kind": "signet",  "material": "gilded_bronze", "weight_dg": 3,  "doc": "Signet ring recovered from the War of Ashes burn layer."},
			{"id": "cinder_banner_clasp","name": "War-Banners Gilded Clasp",      "kind": "clasp",   "material": "silvered_iron", "weight_dg": 6,  "doc": "Heraldic cloak clasp lost during the siege conflagrations."},
			{"id": "ashen_chronicle_box","name": "Scorched Dispatch Lockbox",     "kind": "coffer",  "material": "brass_oak",     "weight_dg": 14, "doc": "Wax-sealed wartime treaty dispatch coffer."},
		],
	},
	2: {
		"depth": 2,
		"era_id": "old_empire",
		"era_name": "Old Empire",
		"soil_name": "Ash Layer & Imperial Mortar",
		"soil_palette_group": "stratum_ash",
		"age_offset_years": 145,
		"base_prestige": 95,
		"base_collector_cp": 420,
		"fragility_bp": 8000,
		"assembly_id": "overgrown_sunken_archway",
		"artifact_templates": [
			{"id": "imperial_mosaic_seal", "name": "Imperial Mosaic Medallion",    "kind": "medallion", "material": "lapis_gold",    "weight_dg": 12, "doc": "Polychrome Imperial villa mosaic crest preserved beneath ash."},
			{"id": "senatorial_laurel",    "name": "Gilded Senatorial Laurel",     "kind": "diadem",    "material": "antique_gold",  "weight_dg": 8,  "doc": "Hammered laurel wreath worn by magistrates of the Old Empire."},
			{"id": "amphora_dynasty_urn",  "name": "Cobalt-Glazed Dynasty Amphora","kind": "vessel",    "material": "glazed_clay",   "weight_dg": 22, "doc": "Ceremonial amphora bearing the vanished house seal."},
		],
	},
	3: {
		"depth": 3,
		"era_id": "first_dawn",
		"era_name": "First Dawn",
		"soil_name": "Golden Ochre Clay & Mosaic Floor",
		"soil_palette_group": "stratum_dawn",
		"age_offset_years": 285,
		"base_prestige": 140,
		"base_collector_cp": 640,
		"fragility_bp": 9500,
		"assembly_id": "ancient_rune_obelisk_site",
		"artifact_templates": [
			{"id": "dawn_sovereign_crown",  "name": "Sovereign Bronze Crown of First Dawn", "kind": "crown",     "material": "runed_bronze", "weight_dg": 18, "doc": "Ancient sovereign bronze diadem inlaid with cyan Dawn glyphs."},
			{"id": "first_dawn_astrolabe",  "name": "Gilded Runic Sun-Astrolabe",           "kind": "astrolabe", "material": "electrum",     "weight_dg": 15, "doc": "Celestial brass-and-gold astrolabe calibrated to the First Dawn."},
			{"id": "monolith_oath_tablet",  "name": "Runed Foundation Oath Tablet",         "kind": "tablet",    "material": "gilded_slate", "weight_dg": 26, "doc": "Inscribed basalt oath-tablet naming the founding vanished house."},
		],
	},
}

const ERA_TO_DEPTH := {
	"war_of_ashes": 1,
	"old_empire": 2,
	"first_dawn": 3,
}

const FALLBACK_VANISHED_HOUSES := [
	{"name": "House Aurelian",   "culture": "imperial",   "faction_id": 9101, "division": "chevron",   "charge": "crown"},
	{"name": "House Valenmere",  "culture": "hearthfolk", "faction_id": 9102, "division": "per_pale",  "charge": "tower"},
	{"name": "House Skaldholm",  "culture": "fjordfolk",  "faction_id": 9103, "division": "saltire",   "charge": "eagle"},
	{"name": "House Cinderhall", "culture": "forgefolk",  "faction_id": 9104, "division": "cross",     "charge": "anvil"},
	{"name": "House Reedwatch",  "culture": "fenfolk",    "faction_id": 9105, "division": "bend",      "charge": "wave"},
	{"name": "House Starcrest",  "culture": "wellfolk",   "faction_id": 9106, "division": "quarterly", "charge": "star"},
]

var world_seed: int = 1403
var current_tick: int = 1440
var current_year: int = 305
var next_site_seq: int = 1
var next_find_seq: int = 1
var next_artifact_seq: int = 1
var next_notice_seq: int = 1

## Authoritative integer-keyed state tables (ZERO floats!)
var dig_sites: Dictionary = {}               # int site_id ($i64) -> Dictionary
var finds: Dictionary = {}                   # int find_id ($i64) -> Dictionary
var restored_artifacts: Dictionary = {}      # int artifact_id ($i64) -> Dictionary
var slots: Dictionary = {}                   # int player_slot -> Dictionary
var voxd_deltas: Dictionary = {}             # int site_id -> Dictionary("x,y,z" -> {x,y,z,stratum,method,slot,tick})
var voxd_log: Array[Dictionary] = []         # Chronological VOXD strata carve audit records
var museum_collection: Array[Dictionary] = []
var collector_sales: Array[Dictionary] = []
var epoch_lineage: Dictionary = {
	"epoch_bound": false,
	"chronicle_bound": false,
	"timeline_label": "",
	"ruined_peak": 0,
	"epoch_years": 0,
	"chronicle_state_hash": "",
}
var command_history: Array[Dictionary] = []

var notice_feed: NoticeFeed = null


func _init(p_world_seed: int = 1403, p_tick: int = 1440, p_year: int = 305) -> void:
	world_seed = p_world_seed
	current_tick = maxi(0, p_tick)
	current_year = maxi(1, p_year)
	ensure_commands_registered()


static func ensure_commands_registered() -> bool:
	var all_ok := true
	for row: Array in ARCHAEOLOGY_COMMANDS:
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


static func _cell_key(x: int, y: int, z: int) -> String:
	return "%d,%d,%d" % [x, y, z]


func _alloc_site_id(chronicle_setl_id: int) -> int:
	var seq := next_site_seq
	next_site_seq += 1
	var mix := RealmRng.draw_u64(world_seed, chronicle_setl_id ^ (seq * 1315423911), RealmRng.STREAM_WG_POI, seq, current_tick)
	# Bit 61 set -> guaranteed > MAX_JSON_SAFE_INT (2^53-1), strictly positive int64!
	return (1 << 61) | (mix & 0x0FFFFFFFFFFFFFFF)


func _alloc_find_id(player_slot: int, site_id: int, depth: int) -> int:
	var seq := next_find_seq
	next_find_seq += 1
	var mix := RealmRng.draw_u64(world_seed, site_id ^ (player_slot * 65537 + depth), RealmRng.STREAM_CNT_LOOT, seq, current_tick)
	return (1 << 60) | (mix & 0x07FFFFFFFFFFFFFF)


func _alloc_artifact_id(player_slot: int, find_id: int) -> int:
	var seq := next_artifact_seq
	next_artifact_seq += 1
	var mix := RealmRng.draw_u64(world_seed, find_id ^ (player_slot * 97), RealmRng.STREAM_SYS_ID_SALT, seq, current_tick)
	return (1 << 59) | (mix & 0x03FFFFFFFFFFFFFF)


static func resolve_stratum_depth(raw_stratum: Variant) -> int:
	if raw_stratum is int and not (raw_stratum is bool):
		var d := int(raw_stratum)
		return d if (d >= 1 and d <= 3) else -1
	var s := String(raw_stratum).strip_edges().to_lower()
	if ERA_TO_DEPTH.has(s):
		return int(ERA_TO_DEPTH[s])
	if s.is_valid_int():
		var di := s.to_int()
		return di if (di >= 1 and di <= 3) else -1
	return -1


# ===================================================================== Player Slot Lifecycle (2+ Players Isolated)

func join_slot(
	player_slot: int,
	person_id: int,
	display_name: String,
	start_coin_cp: int = 250,
	culture_id: String = "hearthfolk"
) -> Dictionary:
	if player_slot < 0 or player_slot >= SaveGame.SHARED_SECTION:
		return {"ok": false, "error": "invalid_player_slot"}
	if start_coin_cp < 0:
		return {"ok": false, "error": "negative_start_coin"}
	var clean_name := display_name.strip_edges()
	if clean_name == "":
		clean_name = "Scholar_%d" % player_slot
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
		"scholarly_prestige": 0,
		"faction_prestige": {},        # str(faction_id) -> int prestige
		"surveyed_site_ids": [],       # Array[int] ($i64)
		"find_ids": [],                # Array[int] ($i64)
		"artifact_ids": [],            # Array[int] ($i64)
		"codex_entries": [],           # Array[Dictionary]
		"museum_donations": 0,
		"collector_sales": 0,
		"collector_gold_earned_cp": 0,
		"brush_passes": 0,
		"pickaxe_passes": 0,
		"voxd_cells_carved": 0,
		"shattered_finds": 0,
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
	if not dig_sites.has(site_id):
		return {}
	return (dig_sites[site_id] as Dictionary).duplicate(true)


func get_find(find_id: int) -> Dictionary:
	if not finds.has(find_id):
		return {}
	return (finds[find_id] as Dictionary).duplicate(true)


func get_artifact(artifact_id: int) -> Dictionary:
	if not restored_artifacts.has(artifact_id):
		return {}
	return (restored_artifacts[artifact_id] as Dictionary).duplicate(true)


func list_site_ids() -> Array[int]:
	return _sorted_int_keys(dig_sites)


# ===================================================================== CommandOps Dispatch

func execute_command(cmd: GameCommand, ledger: ItemLedger = null) -> Dictionary:
	if cmd == null:
		return {"ok": false, "error": "null_game_command"}
	return submit_command(cmd.slot, cmd.op, cmd.args, ledger)


func submit_command(
	player_slot: int,
	op: StringName,
	args: Dictionary = {},
	ledger: ItemLedger = null
) -> Dictionary:
	var chk := CommandOps.check_args(op, args)
	if chk != "":
		return {"ok": false, "error": chk}
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}

	match op:
		&"arch_survey_site":
			return survey_site(player_slot, int(args["site_id"]))
		&"arch_excavate_layer":
			return excavate_layer(player_slot, int(args["site_id"]), args["stratum"], String(args["method"]))
		&"arch_restore_artifact":
			return restore_artifact(player_slot, int(args["find_id"]), ledger)
		&"arch_donate_museum":
			return donate_to_museum(player_slot, int(args["artifact_id"]), ledger)
		&"arch_sell_antiquities":
			return sell_to_collector(player_slot, int(args["artifact_id"]), ledger)
		_:
			return {"ok": false, "error": "unknown_archaeology_command:%s" % String(op)}


# ===================================================================== 1. Chronicle & EpochScrubber Multi-Era Dig Site Generation

## Anchors dig sites directly to a live C++ `Chronicle` world (plus optional `EpochScrubber`
## 300-year historical ruin lineage), creating 3-era stratified ruins with real Chronicle IDs,
## historical years, vanished dynasties, and Rule-of-Tincture `HeraldryGenerator` ancient house seals!
func generate_sites_from_chronicle(
	chronicle: Object,
	opts: Dictionary = {},
	epoch_scrubber: EpochScrubber = null
) -> Dictionary:
	if chronicle == null:
		return {"ok": false, "error": "null_chronicle"}

	var max_sites := clampi(int(opts.get("max_sites", 3)), 1, 12)
	var data_dir := String(opts.get("data_dir", ""))

	var c_year := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else current_year
	if c_year > 0:
		current_year = maxi(current_year, c_year)
	var c_tick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else current_tick
	if c_tick > 0:
		current_tick = maxi(current_tick, c_tick)
	var c_hash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

	# Optional EpochScrubber 300-year lineage binding
	if epoch_scrubber != null and epoch_scrubber.active_timeline_id != "":
		var tl := epoch_scrubber.get_timeline("")
		var kfs: Array = tl.get("keyframes", [])
		var r_peak := 0
		for kf_v in kfs:
			if kf_v is Dictionary:
				r_peak = maxi(r_peak, int((kf_v as Dictionary).get("ruined_settlements", 0)))
		epoch_lineage = {
			"epoch_bound": true,
			"chronicle_bound": true,
			"timeline_label": String(tl.get("label", "")),
			"ruined_peak": r_peak,
			"epoch_years": int(tl.get("target_years", 0)),
			"chronicle_state_hash": c_hash,
		}
	else:
		epoch_lineage["chronicle_bound"] = true
		epoch_lineage["chronicle_state_hash"] = c_hash

	# Gather & deterministically sort live Chronicle settlements (prioritizing ruined settlements first!)
	var setls: Array[Dictionary] = []
	if chronicle.has_method(&"get_settlements"):
		var raw_s: Variant = chronicle.call(&"get_settlements")
		if raw_s is Array:
			for sv in (raw_s as Array):
				if sv is Dictionary:
					setls.append(sv as Dictionary)
	setls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := 1 if int(a.get("ruined", 0)) > 0 else 0
		var rb := 1 if int(b.get("ruined", 0)) > 0 else 0
		if ra != rb:
			return ra > rb  # Ruined settlements rise to top!
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	# Gather & deterministically sort live Chronicle realms (prioritizing vanished/fallen realms!)
	var realms: Array[Dictionary] = []
	if chronicle.has_method(&"get_realms"):
		var raw_r: Variant = chronicle.call(&"get_realms")
		if raw_r is Array:
			for rv in (raw_r as Array):
				if rv is Dictionary:
					realms.append(rv as Dictionary)
	realms.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var aa := 0 if bool(a.get("alive", true)) else 1
		var ab := 0 if bool(b.get("alive", true)) else 1
		if aa != ab:
			return aa > ab  # Fallen / vanished dynasties rise to top!
		return int(a.get("id", 0)) < int(b.get("id", 0))
	)

	# Gather Chronicle notables for authentic vanished house surnames
	var notables: Array[Dictionary] = []
	if chronicle.has_method(&"get_notables"):
		var raw_n: Variant = chronicle.call(&"get_notables", 48)
		if raw_n is Array:
			for nv in (raw_n as Array):
				if nv is Dictionary:
					notables.append(nv as Dictionary)
	notables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("id", 0)) < int(b.get("id", 0)))

	# Scan Chronicle events for sackings, fires, battles, or fallen realms to enrich ruin lore
	var ruin_events: Array[Dictionary] = []
	if chronicle.has_method(&"events_since"):
		var raw_ev: Variant = chronicle.call(&"events_since", 0, 0.35, false)
		if raw_ev is Array:
			for ev_v in (raw_ev as Array):
				if not (ev_v is Dictionary):
					continue
				var ed: Dictionary = ev_v
				var txt := String(ed.get("text", "")).strip_edges()
				var low := txt.to_lower()
				if ("sack" in low or "burn" in low or "fell" in low or "war" in low or "battle" in low or "ruin" in low or "capture" in low) and ruin_events.size() < 24:
					ruin_events.append({
						"event_id": int(ed.get("id", 0)),
						"tick": int(ed.get("tick", 0)),
						"place": int(ed.get("place", 0)),
						"summary": ChronicleFormat.collapse_spaces(txt).substr(0, 92),
					})

	var created_ids: Array[int] = []
	var target_n := mini(max_sites, maxi(1, setls.size()))
	if setls.is_empty():
		return {"ok": false, "error": "chronicle_has_no_settlements"}

	for si in target_n:
		var sd: Dictionary = setls[si]
		var c_sid := int(sd.get("id", 1001 + si))
		var s_name := String(sd.get("name", "Old Barrow %d" % (si + 1))).strip_edges()
		if s_name == "":
			s_name = "Ruins of Site %d" % (si + 1)
		var is_ruined := int(sd.get("ruined", 0)) > 0
		var owner_realm_id := int(sd.get("owner", 0))

		# Resolve culture from Chronicle SiteDescriptor when available
		var base_culture := "imperial"
		if chronicle.has_method(&"get_site_descriptor"):
			var desc_v: Variant = chronicle.call(&"get_site_descriptor", c_sid)
			if desc_v is Dictionary and (desc_v as Dictionary).has("culture"):
				base_culture = HeraldryGenerator.culture_id_from_index(int((desc_v as Dictionary)["culture"]), data_dir)

		var site_id := _alloc_site_id(c_sid)
		var strata_map := {}

		# Build all 3 historical strata (1=war_of_ashes, 2=old_empire, 3=first_dawn) with vanished-house Heraldry seals!
		for depth: int in [1, 2, 3]:
			var sp: Dictionary = STRATUM_SPECS[depth]
			var dynasty_info := _resolve_vanished_dynasty(si, depth, c_sid, owner_realm_id, base_culture, realms, notables, data_dir)
			var hist_year := maxi(1, current_year - int(sp["age_offset_years"]) - si * 7)
			var tpls: Array = sp["artifact_templates"]
			var tpl_idx := RealmRng.draw_int_range(world_seed, site_id, RealmRng.STREAM_CNT_LOOT, depth, si, 0, tpls.size() - 1)
			var tpl: Dictionary = tpls[tpl_idx]

			var ev_note := ""
			for rev: Dictionary in ruin_events:
				if int(rev["place"]) == c_sid:
					ev_note = String(rev["summary"])
					break
			if ev_note == "" and not ruin_events.is_empty():
				ev_note = String((ruin_events[(si + depth) % ruin_events.size()] as Dictionary)["summary"])
			if ev_note == "":
				ev_note = "Buried during the %s beneath %s" % [String(sp["era_name"]), s_name]

			strata_map[str(depth)] = {
				"depth": depth,
				"era_id": String(sp["era_id"]),
				"era_name": String(sp["era_name"]),
				"soil_name": String(sp["soil_name"]),
				"soil_palette_group": String(sp["soil_palette_group"]),
				"assembly_id": String(sp["assembly_id"]),
				"historical_year": hist_year,
				"chronicle_realm_id": int(dynasty_info["realm_id"]),
				"chronicle_dynasty_id": int(dynasty_info["dynasty_id"]),
				"vanished_dynasty": String(dynasty_info["dynasty_name"]),
				"vanished_realm": String(dynasty_info["realm_name"]),
				"culture_id": String(dynasty_info["culture_id"]),
				"dynasty_seal": (dynasty_info["seal"] as Dictionary).duplicate(true),
				"artifact_template_id": String(tpl["id"]),
				"artifact_base_name": String(tpl["name"]),
				"artifact_kind": String(tpl["kind"]),
				"artifact_material": String(tpl["material"]),
				"artifact_weight_dg": int(tpl["weight_dg"]),
				"artifact_doc": String(tpl["doc"]),
				"base_prestige": int(sp["base_prestige"]),
				"base_collector_cp": int(sp["base_collector_cp"]),
				"fragility_bp": int(sp["fragility_bp"]),
				"chronicle_event_note": ev_note,
			}

		var ruin_title := "Ruins of %s" % s_name if not s_name.begins_with("Ruins") else s_name
		var site_rec := {
			"site_id": site_id,
			"site_name": ruin_title,
			"chronicle_settlement_id": c_sid,
			"chronicle_settlement_name": s_name,
			"chronicle_owner_realm_id": owner_realm_id,
			"is_chronicle_ruined": is_ruined,
			"chronicle_bound": true,
			"discovered_year": current_year,
			"culture_id": base_culture,
			"strata": strata_map,        # "1", "2", "3" -> stratum spec + vanished-house seal
			"slot_progress": {},         # str(slot) -> { "surveyed": bool, "layers": { "1".."3": {progress_bp, integrity_bp, fragments_found, cleared, find_id, brush_passes, pickaxe_passes} } }
		}
		dig_sites[site_id] = site_rec
		voxd_deltas[site_id] = {}
		created_ids.append(site_id)

	return {
		"ok": true,
		"site_count": created_ids.size(),
		"site_ids": created_ids,
		"chronicle_year": current_year,
		"chronicle_state_hash": c_hash,
		"epoch_bound": bool(epoch_lineage["epoch_bound"]),
	}


func _resolve_vanished_dynasty(
	site_idx: int,
	depth: int,
	c_sid: int,
	owner_realm_id: int,
	base_culture: String,
	realms: Array[Dictionary],
	notables: Array[Dictionary],
	data_dir: String
) -> Dictionary:
	var realm_id := owner_realm_id
	var realm_name := ""
	var dynasty_id := 0
	var dynasty_name := ""
	var cult := base_culture

	if not realms.is_empty():
		var r: Dictionary = realms[(site_idx + depth - 1) % realms.size()]
		realm_id = int(r.get("id", realm_id))
		realm_name = String(r.get("name", "")).strip_edges()
		var ldr := String(r.get("leader_name", "")).strip_edges()
		if ldr != "":
			var parts := ldr.split(" ", false)
			dynasty_name = "House %s" % (parts[-1] if parts.size() >= 2 else parts[0])
		dynasty_id = int(r.get("leader", 0))

	if not notables.is_empty():
		var n: Dictionary = notables[(site_idx * 3 + depth - 1) % notables.size()]
		var nid := int(n.get("id", 0))
		var nname := String(n.get("name", "")).strip_edges()
		if nid != 0 and nname != "":
			dynasty_id = nid
			var nparts := nname.split(" ", false)
			var h_stem := nparts[-1] if nparts.size() >= 2 else nparts[0]
			dynasty_name = "House %s" % h_stem

	var fb: Dictionary = FALLBACK_VANISHED_HOUSES[(site_idx + depth - 1) % FALLBACK_VANISHED_HOUSES.size()]
	if dynasty_name == "":
		dynasty_name = String(fb["name"])
	if realm_name == "":
		realm_name = "Old %s" % dynasty_name.replace("House ", "")
	if realm_id == 0:
		realm_id = int(fb["faction_id"])
	if dynasty_id == 0:
		dynasty_id = (c_sid * 31 + depth * 997) & 0x7FFFFFFF

	# Distinct ancient entity id per stratum so each era carries a distinct vanished-house seal!
	var seal_entity_id := RealmRng.draw_u64(world_seed, dynasty_id ^ (c_sid * 17), RealmRng.STREAM_WG_FACTIONS, depth, site_idx) & 0x7FFFFFFF
	if seal_entity_id == 0:
		seal_entity_id = 7000 + site_idx * 10 + depth
	if cult == "":
		cult = String(fb["culture"])

	var seal := HeraldryGenerator.generate_arms(world_seed, seal_entity_id, cult, {
		"data_dir": data_dir,
		"entity_kind": "vanished_dynasty",
		"entity_name": dynasty_name,
	})
	return {
		"realm_id": realm_id,
		"realm_name": realm_name,
		"dynasty_id": dynasty_id,
		"dynasty_name": dynasty_name,
		"culture_id": cult,
		"seal": seal,
	}


func _ensure_slot_site_progress(site: Dictionary, player_slot: int) -> Dictionary:
	var sp_map: Dictionary = site["slot_progress"]
	var sk := str(player_slot)
	if not sp_map.has(sk):
		var layers := {}
		for d: int in [1, 2, 3]:
			layers[str(d)] = {
				"depth": d,
				"progress_bp": 0,
				"integrity_bp": BPS_MAX,
				"fragments_found": 0,
				"fragments_required": FRAGMENTS_REQUIRED,
				"cleared": false,
				"find_id": 0,
				"brush_passes": 0,
				"pickaxe_passes": 0,
				"voxd_carved_count": 0,
			}
		sp_map[sk] = {
			"surveyed": false,
			"surveyed_tick": 0,
			"layers": layers,
		}
	return sp_map[sk] as Dictionary


# ===================================================================== 2. Survey & Careful Brush vs Hasty Pickaxe Excavation

## `arch_survey_site`: Surveys a Chronicle-anchored ruin site for `player_slot`, revealing all 3
## geological strata, historical years, and vanished-house HeraldryGenerator seals!
func survey_site(player_slot: int, site_id: int) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not dig_sites.has(site_id):
		return {"ok": false, "error": "unknown_site_id"}

	var site: Dictionary = dig_sites[site_id]
	var sl: Dictionary = slots[player_slot]
	var prog := _ensure_slot_site_progress(site, player_slot)

	var already := bool(prog["surveyed"])
	prog["surveyed"] = true
	if not already:
		prog["surveyed_tick"] = current_tick
		if not (site_id in (sl["surveyed_site_ids"] as Array)):
			(sl["surveyed_site_ids"] as Array).append(site_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1
	current_tick += 1

	var report: Array[Dictionary] = []
	var strata: Dictionary = site["strata"]
	for d: int in [1, 2, 3]:
		var st_d: Dictionary = strata[str(d)]
		report.append({
			"depth": d,
			"era_id": String(st_d["era_id"]),
			"era_name": String(st_d["era_name"]),
			"soil_name": String(st_d["soil_name"]),
			"historical_year": int(st_d["historical_year"]),
			"vanished_dynasty": String(st_d["vanished_dynasty"]),
			"seal_blazon": String((st_d["dynasty_seal"] as Dictionary)["blazon"]),
			"fragility_bp": int(st_d["fragility_bp"]),
		})

	command_history.append({
		"op": "arch_survey_site",
		"player_slot": player_slot,
		"site_id": site_id,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"site_id": site_id,
		"site_name": String(site["site_name"]),
		"already_surveyed": already,
		"strata_report": report,
	}


## `arch_excavate_layer`: Excavates Stratum `1..3` (strict top-down stratigraphy!) using either:
##   - `"brush"`   (Careful Brush: +2500 bp/pass, 3 VOXD cells, preserves 90..100% integrity -> museum-grade!)
##   - `"pickaxe"` (Hasty Pickaxe: +7500 bp/pass = 3x faster, 9 VOXD cells, fractures delicate relics!)
func excavate_layer(
	player_slot: int,
	site_id: int,
	raw_stratum: Variant,
	method: String
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not dig_sites.has(site_id):
		return {"ok": false, "error": "unknown_site_id"}

	var depth := resolve_stratum_depth(raw_stratum)
	if depth < 1 or depth > 3:
		return {"ok": false, "error": "invalid_stratum"}
	var meth := method.strip_edges().to_lower()
	if not (meth in VALID_METHODS):
		return {"ok": false, "error": "invalid_excavation_method"}

	var site: Dictionary = dig_sites[site_id]
	var prog := _ensure_slot_site_progress(site, player_slot)
	if not bool(prog["surveyed"]):
		return {"ok": false, "error": "site_not_surveyed"}

	var layers: Dictionary = prog["layers"]
	# Strict top-down geological stratigraphy guard: must clear upper stratum before cutting deeper!
	if depth > 1:
		var upper: Dictionary = layers[str(depth - 1)]
		if not bool(upper["cleared"]):
			return {"ok": false, "error": "upper_stratum_not_cleared", "required_stratum": depth - 1}

	var layer: Dictionary = layers[str(depth)]
	if bool(layer["cleared"]):
		return {"ok": false, "error": "stratum_already_cleared"}

	var sl: Dictionary = slots[player_slot]
	var st_meta: Dictionary = (site["strata"] as Dictionary)[str(depth)]
	var pass_num := int(layer["brush_passes"]) + int(layer["pickaxe_passes"]) + 1
	current_tick += 1

	var delta_bp := BRUSH_PROGRESS_BP if meth == "brush" else PICKAXE_PROGRESS_BP
	var voxd_n := BRUSH_VOXD_CELLS_PER_PASS if meth == "brush" else PICKAXE_VOXD_CELLS_PER_PASS
	var prev_prog := int(layer["progress_bp"])
	var next_prog := mini(BPS_MAX, prev_prog + delta_bp)
	layer["progress_bp"] = next_prog

	# Pure fixed-point integer integrity audit:
	#   Careful Brush: tiny gentle wear (-50..-200 bp), strictly floored >= 9000 bp (90..100%) on pure brush digs!
	#   Hasty Pickaxe: violent shock scaled by relic fragility (-3200..-4500 bp/pass), fracturing fragile finds!
	var prev_int := int(layer["integrity_bp"])
	var int_loss := 0
	if meth == "brush":
		var roll_b := RealmRng.draw_int_range(world_seed, site_id ^ (player_slot * 131), RealmRng.STREAM_PLR_GATHER, depth * 100 + pass_num, 1, 50, 200)
		int_loss = roll_b
		var next_int := prev_int - int_loss
		if int(layer["pickaxe_passes"]) == 0:
			next_int = maxi(9000, next_int)  # Pure Careful Brush strictly preserves 90..100% integrity!
		else:
			next_int = maxi(0, next_int)
		layer["integrity_bp"] = next_int
		layer["brush_passes"] = int(layer["brush_passes"]) + 1
		sl["brush_passes"] = int(sl["brush_passes"]) + 1
	else:
		var frag := int(st_meta["fragility_bp"])
		var base_shock := 2400 + (frag * 18) / 100  # 3570..4110 bp per hasty pickaxe pass!
		var jitter := RealmRng.draw_int_range(world_seed, site_id ^ (player_slot * 131), RealmRng.STREAM_PLR_GATHER, depth * 100 + pass_num, 2, -250, 450)
		int_loss = maxi(2600, base_shock + jitter)
		layer["integrity_bp"] = maxi(800, prev_int - int_loss)
		layer["pickaxe_passes"] = int(layer["pickaxe_passes"]) + 1
		sl["pickaxe_passes"] = int(sl["pickaxe_passes"]) + 1

	# Record exact deterministic `VOXD` strata carving deltas!
	var carved_cells := _record_voxd_carve(site_id, player_slot, depth, meth, int(layer["voxd_carved_count"]), voxd_n)
	layer["voxd_carved_count"] = int(layer["voxd_carved_count"]) + carved_cells.size()
	sl["voxd_cells_carved"] = int(sl["voxd_cells_carved"]) + carved_cells.size()

	# Multi-fragment unearthing milestones (33% -> 1/3, 66% -> 2/3, 100% -> 3/3)
	var frags := (next_prog * FRAGMENTS_REQUIRED) / BPS_MAX
	layer["fragments_found"] = maxi(int(layer["fragments_found"]), frags)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	var find_out := {}
	if next_prog >= BPS_MAX:
		layer["cleared"] = true
		layer["fragments_found"] = FRAGMENTS_REQUIRED
		var fid := _alloc_find_id(player_slot, site_id, depth)
		var final_int := int(layer["integrity_bp"])
		var grade := _classify_integrity_grade(final_int)
		var meth_summary := "careful_brush" if int(layer["pickaxe_passes"]) == 0 else ("hasty_pickaxe" if int(layer["brush_passes"]) == 0 else "mixed_excavation")
		var find_rec := {
			"find_id": fid,
			"owner_slot": player_slot,
			"site_id": site_id,
			"site_name": String(site["site_name"]),
			"chronicle_settlement_id": int(site["chronicle_settlement_id"]),
			"chronicle_settlement_name": String(site["chronicle_settlement_name"]),
			"stratum_depth": depth,
			"era_id": String(st_meta["era_id"]),
			"era_name": String(st_meta["era_name"]),
			"soil_name": String(st_meta["soil_name"]),
			"historical_year": int(st_meta["historical_year"]),
			"excavation_year": current_year,
			"excavated_tick": current_tick,
			"chronicle_realm_id": int(st_meta["chronicle_realm_id"]),
			"chronicle_dynasty_id": int(st_meta["chronicle_dynasty_id"]),
			"vanished_dynasty": String(st_meta["vanished_dynasty"]),
			"vanished_realm": String(st_meta["vanished_realm"]),
			"culture_id": String(st_meta["culture_id"]),
			"dynasty_seal": (st_meta["dynasty_seal"] as Dictionary).duplicate(true),
			"artifact_template_id": String(st_meta["artifact_template_id"]),
			"artifact_base_name": String(st_meta["artifact_base_name"]),
			"artifact_kind": String(st_meta["artifact_kind"]),
			"artifact_material": String(st_meta["artifact_material"]),
			"artifact_weight_dg": int(st_meta["artifact_weight_dg"]),
			"artifact_doc": String(st_meta["artifact_doc"]),
			"chronicle_event_note": String(st_meta["chronicle_event_note"]),
			"base_prestige": int(st_meta["base_prestige"]),
			"base_collector_cp": int(st_meta["base_collector_cp"]),
			"fragments_found": FRAGMENTS_REQUIRED,
			"fragments_required": FRAGMENTS_REQUIRED,
			"integrity_bp": final_int,
			"integrity_pct": final_int / 100,
			"condition_grade": grade,
			"method_summary": meth_summary,
			"brush_passes": int(layer["brush_passes"]),
			"pickaxe_passes": int(layer["pickaxe_passes"]),
			"voxd_carved_count": int(layer["voxd_carved_count"]),
			"restored": false,
			"artifact_id": 0,
		}
		finds[fid] = find_rec
		layer["find_id"] = fid
		(sl["find_ids"] as Array).append(fid)
		if grade == "shattered":
			sl["shattered_finds"] = int(sl["shattered_finds"]) + 1
		find_out = find_rec.duplicate(true)

	command_history.append({
		"op": "arch_excavate_layer",
		"player_slot": player_slot,
		"site_id": site_id,
		"stratum": depth,
		"method": meth,
		"progress_bp": next_prog,
		"integrity_bp": int(layer["integrity_bp"]),
		"voxd_cells": carved_cells.size(),
		"tick": current_tick,
	})
	return {
		"ok": true,
		"site_id": site_id,
		"stratum": depth,
		"era_id": String(st_meta["era_id"]),
		"method": meth,
		"progress_delta_bp": delta_bp,
		"progress_bp": next_prog,
		"integrity_bp": int(layer["integrity_bp"]),
		"integrity_loss_bp": int_loss,
		"fragments_found": int(layer["fragments_found"]),
		"cleared": bool(layer["cleared"]),
		"voxd_cells_carved": carved_cells.size(),
		"carved_cells": carved_cells,
		"find": find_out,
	}


static func _classify_integrity_grade(integrity_bp: int) -> String:
	if integrity_bp >= MUSEUM_GRADE_INTEGRITY_BP:
		return "museum_grade"
	if integrity_bp >= MIN_RESTORABLE_INTEGRITY_BP:
		return "restorable"
	return "shattered"


func _record_voxd_carve(
	site_id: int,
	player_slot: int,
	depth: int,
	method: String,
	start_idx: int,
	count: int
) -> Array[Dictionary]:
	if not voxd_deltas.has(site_id):
		voxd_deltas[site_id] = {}
	var s_map: Dictionary = voxd_deltas[site_id]
	var out: Array[Dictionary] = []
	# Deterministic grid coordinates mapped per (player_slot quadrant, stratum depth, cell index)
	var base_y := 16 - (depth - 1) * 6
	var slot_x_off := (player_slot % 4) * 12
	for i in count:
		var idx := start_idx + i
		var cx := slot_x_off + (idx % 10)
		var cz := (idx / 10) % 10
		var cy := base_y - ((idx / 4) % 4)
		var ck := _cell_key(cx, cy, cz)
		var rec := {
			"site_id": site_id,
			"x": cx,
			"y": cy,
			"z": cz,
			"stratum": depth,
			"method": method,
			"slot": player_slot,
			"tick": current_tick,
		}
		s_map[ck] = rec
		voxd_log.append(rec.duplicate(true))
		out.append(rec)
	return out


## Realizes a dig site's recorded `VOXD` carved strata deltas directly onto a `VoxelVolume`
## (carving excavated air cavities in the stepped bench without introducing any floating voxels!).
func apply_site_voxd_to_volume(site_id: int, vol: VoxelVolume, origin: Vector3i) -> Dictionary:
	if vol == null or not voxd_deltas.has(site_id):
		return {"ok": false, "error": "missing_site_or_volume"}
	var s_map: Dictionary = voxd_deltas[site_id]
	var vsz := vol.get_size()
	var keys := _sorted_str_keys(s_map)
	var carved := 0
	for k: String in keys:
		var rec: Dictionary = s_map[k]
		var wx := origin.x + 24 + (int(rec["x"]) % 80)
		var wy := origin.y + clampi(int(rec["y"]), 1, 18)
		var wz := origin.z + 20 + (int(rec["z"]) % 50)
		if wx >= 0 and wy >= 0 and wz >= 0 and wx < vsz.x and wy < vsz.y and wz < vsz.z:
			# Carve top-down column cleanly so zero floating voxels can ever appear above a carved cell!
			for uy in range(wy, mini(vsz.y, origin.y + 20)):
				if vol.get_voxel(wx, uy, wz) != 0:
					vol.set_voxel(wx, uy, wz, 0)
			carved += 1
	return {"ok": true, "site_id": site_id, "cells_applied": carved}


# ===================================================================== 3. Artifact Restoration -> Live ItemLedger $i64 Minting

## `arch_restore_artifact`: Restores an intact multi-fragment find belonging to `player_slot`
## and mints a named, promoted `$i64` historical artifact into `ItemLedger`!
## Strictly rejects shattered pickaxe-damaged finds (`integrity_bp < 4500`) and double-restorations!
func restore_artifact(
	player_slot: int,
	find_id: int,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not finds.has(find_id):
		return {"ok": false, "error": "unknown_find_id"}

	var f: Dictionary = finds[find_id]
	if int(f["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_find_owner"}
	if bool(f["restored"]):
		return {"ok": false, "error": "find_already_restored"}
	if int(f["fragments_found"]) < int(f["fragments_required"]):
		return {"ok": false, "error": "incomplete_fragments"}

	var integrity_bp := int(f["integrity_bp"])
	if integrity_bp < MIN_RESTORABLE_INTEGRITY_BP or String(f["condition_grade"]) == "shattered":
		return {
			"ok": false,
			"error": "artifact_shattered_unrestorable",
			"integrity_bp": integrity_bp,
			"condition_grade": String(f["condition_grade"]),
		}

	var sl: Dictionary = slots[player_slot]
	current_tick += 1
	var art_id := _alloc_artifact_id(player_slot, find_id)
	var is_museum_grade := integrity_bp >= MUSEUM_GRADE_INTEGRITY_BP
	var grade_tag := "Museum-Grade" if is_museum_grade else "Restored"
	var display_name := "%s of %s (%s, Yr %d)" % [
		String(f["artifact_base_name"]),
		String(f["vanished_dynasty"]),
		String(f["era_name"]),
		int(f["historical_year"]),
	]

	# Scale scholarly prestige & private collector value strictly in integer fixed-point!
	var prestige_val := (int(f["base_prestige"]) * integrity_bp) / BPS_MAX
	if is_museum_grade:
		prestige_val += 25
	var collector_cp := (int(f["base_collector_cp"]) * integrity_bp) / BPS_MAX

	# Mint named promoted `$i64` historical artifact directly into canonical ItemLedger!
	var ledger_item_id := 0
	var seal_d: Dictionary = f["dynasty_seal"]
	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		ledger_item_id = ledger._alloc_item_id(player_slot)
		var loot_row := {
			"display_name": display_name,
			"era_id": String(f["era_id"]),
			"era_name": String(f["era_name"]),
			"vanished_dynasty": String(f["vanished_dynasty"]),
			"vanished_realm": String(f["vanished_realm"]),
			"dynasty_blazon": String(seal_d.get("blazon", "")),
			"historical_year": int(f["historical_year"]),
			"excavation_year": int(f["excavation_year"]),
			"site_name": String(f["site_name"]),
			"integrity_bp": integrity_bp,
			"museum_grade": is_museum_grade,
			"material": String(f["artifact_material"]),
			"artifact_kind": String(f["artifact_kind"]),
			"tags": ["archaeology", String(f["era_id"]), "historical_relic", "museum_grade" if is_museum_grade else "restored"],
			"uses": ["museum_exhibit", "scholarly_codex"],
			"doc": "%s Excavated from %s (%s) in Year %d." % [
				String(f["artifact_doc"]), String(f["site_name"]), String(f["era_name"]), int(f["excavation_year"])
			],
			"value": float(collector_cp),
		}
		var item := ItemModel.create_loot_unique(ledger_item_id, String(f["artifact_template_id"]), loot_row, {
			"world_seed": world_seed,
			"maker_id": int(f["chronicle_dynasty_id"]),
			"maker_name": "Artisans of %s" % String(f["vanished_dynasty"]),
			"origin_settlement": String(f["chronicle_settlement_name"]),
			"display_name": display_name,
			"weight_kg": float(int(f["artifact_weight_dg"])) / 10.0,
			"volume_l": 1.4,
			"year": int(f["historical_year"]),
			"tick": maxi(current_tick, ledger.current_tick),
			"owner_of_record": int(sl["person_id"]),
			"holder_id": int(sl["person_id"]),
			"looter_name": String(sl["name"]),
			"found_place": String(f["site_name"]),
		})
		item.promote(
			"archaeology_restoration:%s" % String(f["era_id"]),
			maxi(current_tick, ledger.current_tick),
			int(f["excavation_year"]),
			int(sl["person_id"]),
			String(sl["name"]),
			String(f["site_name"])
		)
		item.record_event(
			"named",
			maxi(current_tick, ledger.current_tick),
			int(f["excavation_year"]),
			int(sl["person_id"]),
			String(sl["name"]),
			String(f["site_name"]),
			"Restored %s %s relic of %s (Yr %d, excavated Yr %d, integrity %d%%, seal \"%s\")" % [
				grade_tag, String(f["era_name"]), String(f["vanished_dynasty"]),
				int(f["historical_year"]), int(f["excavation_year"]), integrity_bp / 100,
				String(seal_d.get("blazon", "")),
			]
		)
		(ldst["items"] as Dictionary)[ledger_item_id] = item
		ledger._track_promotion(ldst, ledger_item_id)
		ledger._recompute_encumbrance(ldst)

	f["restored"] = true
	f["artifact_id"] = art_id
	var art_rec := {
		"artifact_id": art_id,
		"find_id": find_id,
		"ledger_item_id": ledger_item_id,
		"owner_slot": player_slot,
		"restorer_name": String(sl["name"]),
		"display_name": display_name,
		"artifact_template_id": String(f["artifact_template_id"]),
		"artifact_kind": String(f["artifact_kind"]),
		"artifact_material": String(f["artifact_material"]),
		"site_id": int(f["site_id"]),
		"site_name": String(f["site_name"]),
		"chronicle_settlement_id": int(f["chronicle_settlement_id"]),
		"chronicle_settlement_name": String(f["chronicle_settlement_name"]),
		"chronicle_realm_id": int(f["chronicle_realm_id"]),
		"stratum_depth": int(f["stratum_depth"]),
		"era_id": String(f["era_id"]),
		"era_name": String(f["era_name"]),
		"vanished_dynasty": String(f["vanished_dynasty"]),
		"vanished_realm": String(f["vanished_realm"]),
		"dynasty_seal": seal_d.duplicate(true),
		"historical_year": int(f["historical_year"]),
		"excavation_year": int(f["excavation_year"]),
		"restored_tick": current_tick,
		"integrity_bp": integrity_bp,
		"integrity_pct": integrity_bp / 100,
		"museum_grade": is_museum_grade,
		"prestige_value": prestige_val,
		"collector_value_cp": collector_cp,
		"chronicle_event_note": String(f["chronicle_event_note"]),
		"disposition": "held",         # "held" -> "donated_museum" | "sold_collector"
		"disposed_tick": 0,
	}
	restored_artifacts[art_id] = art_rec
	(sl["artifact_ids"] as Array).append(art_id)
	sl["command_seq"] = int(sl["command_seq"]) + 1

	command_history.append({
		"op": "arch_restore_artifact",
		"player_slot": player_slot,
		"find_id": find_id,
		"artifact_id": art_id,
		"ledger_item_id": ledger_item_id,
		"integrity_bp": integrity_bp,
		"museum_grade": is_museum_grade,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"artifact_id": art_id,
		"ledger_item_id": ledger_item_id,
		"museum_grade": is_museum_grade,
		"artifact": art_rec.duplicate(true),
	}


# ===================================================================== 4. Scholarly Choice: Donate to Museum vs Sell to Private Collectors

## `arch_donate_museum`: Donates a held restored artifact to the Great Library / Museum!
## Unlocks Codex lore, grants permanent faction & scholarly prestige, emits NoticeFeed acclaim,
## awards 0 gold windfall, and strictly guards against double-donation or post-donation sale!
func donate_to_museum(
	player_slot: int,
	artifact_id: int,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not restored_artifacts.has(artifact_id):
		return {"ok": false, "error": "unknown_artifact_id"}

	var art: Dictionary = restored_artifacts[artifact_id]
	if int(art["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_artifact_owner"}
	if String(art["disposition"]) != "held":
		return {"ok": false, "error": "artifact_already_disposed", "disposition": String(art["disposition"])}

	var sl: Dictionary = slots[player_slot]
	current_tick += 1

	# Atomic disposition lock -> prevents ANY second donation or collector sale!
	art["disposition"] = "donated_museum"
	art["disposed_tick"] = current_tick

	var prestige_gain := int(art["prestige_value"])
	var fac_key := str(int(art["chronicle_realm_id"]))
	sl["scholarly_prestige"] = int(sl["scholarly_prestige"]) + prestige_gain
	var fpmap: Dictionary = sl["faction_prestige"]
	fpmap[fac_key] = int(fpmap.get(fac_key, 0)) + prestige_gain
	sl["museum_donations"] = int(sl["museum_donations"]) + 1
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Transfer physical relic custody in ItemLedger cleanly to Great Library archive
	var liid := int(art["ledger_item_id"])
	if ledger != null and liid != 0 and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		var it: ItemModel = (ldst["items"] as Dictionary).get(liid, null)
		if it != null:
			it.holder_id = GREAT_LIBRARY_CUSTODIAN_ID
			it.record_event(
				"traded",
				maxi(current_tick, ledger.current_tick),
				current_year,
				int(sl["person_id"]),
				String(sl["name"]),
				"Great Library Museum",
				"Donated to Great Library Wing of %s (+%d scholarly prestige)" % [String(art["era_name"]), prestige_gain]
			)
		(ldst["items"] as Dictionary).erase(liid)
		(ldst["promoted_item_ids"] as Array).erase(liid)
		ledger._recompute_encumbrance(ldst)

	var seal_d: Dictionary = art["dynasty_seal"]
	var codex_entry := {
		"codex_id": "codex_%s_%s" % [String(art["era_id"]), RealmRng.to_hex64(artifact_id).substr(0, 8)],
		"artifact_id": artifact_id,
		"donor_slot": player_slot,
		"donor_name": String(sl["name"]),
		"title": "%s — %s Archive" % [String(art["display_name"]), String(art["era_name"])],
		"era_id": String(art["era_id"]),
		"era_name": String(art["era_name"]),
		"vanished_dynasty": String(art["vanished_dynasty"]),
		"dynasty_blazon": String(seal_d.get("blazon", "")),
		"historical_year": int(art["historical_year"]),
		"excavation_year": int(art["excavation_year"]),
		"site_name": String(art["site_name"]),
		"integrity_pct": int(art["integrity_pct"]),
		"prestige_awarded": prestige_gain,
		"lore_text": "Recovered from %s (%s, Year %d). Bears the vanished seal of %s (\"%s\"). %s" % [
			String(art["site_name"]),
			String(art["era_name"]),
			int(art["historical_year"]),
			String(art["vanished_dynasty"]),
			String(seal_d.get("blazon", "")),
			String(art["chronicle_event_note"]),
		],
		"tick": current_tick,
	}
	(sl["codex_entries"] as Array).append(codex_entry)
	museum_collection.append(codex_entry.duplicate(true))

	# Broadcast scholarly acclaim via canonical NoticeFeed!
	#   1) Immediate personal toast + journal entry (`event.SpellDiscovered`: urgency="now", toast_when="always: it is yours")
	#   2) Settlement Notice Board + Arrival News proclamation (`event.EraBegan`: urgency="next_visit", channels includes notice_board)
	var setl_id := int(art["chronicle_settlement_id"])
	if setl_id == 0:
		setl_id = 1001
	var acclaim_msg := "Great Library Acclaim: %s donated \"%s\" (%d%% integrity) — Codex lore unlocked (+%d scholarly prestige)!" % [
		String(sl["name"]), String(art["display_name"]), int(art["integrity_pct"]), prestige_gain
	]
	if notice_feed != null:
		if notice_feed.has_slot(player_slot):
			notice_feed.push_event(player_slot, "event.SpellDiscovered", _make_notice_ctx(
				player_slot, setl_id, 0.92, acclaim_msg, true
			))
		for s_id: int in notice_feed.slot_ids():
			notice_feed.push_event(s_id, "event.EraBegan", _make_notice_ctx(
				s_id, setl_id, 0.84,
				"Museum Exhibition at the Great Library: %s unveils \"%s\" from the %s." % [
					String(sl["name"]), String(art["display_name"]), String(art["era_name"])
				],
				s_id == player_slot
			))

	command_history.append({
		"op": "arch_donate_museum",
		"player_slot": player_slot,
		"artifact_id": artifact_id,
		"prestige_awarded": prestige_gain,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"artifact_id": artifact_id,
		"disposition": "donated_museum",
		"prestige_awarded": prestige_gain,
		"gold_awarded_cp": 0,
		"codex_entry": codex_entry.duplicate(true),
	}


## `arch_sell_antiquities`: Sells a held restored artifact to private collectors!
## Grants immediate gold windfall, ZERO scholarly prestige, ZERO Codex lore, and strictly guards
## against double-sale or post-sale museum donation!
func sell_to_collector(
	player_slot: int,
	artifact_id: int,
	ledger: ItemLedger = null
) -> Dictionary:
	if not is_slot_active(player_slot):
		return {"ok": false, "error": "inactive_player_slot"}
	if not restored_artifacts.has(artifact_id):
		return {"ok": false, "error": "unknown_artifact_id"}

	var art: Dictionary = restored_artifacts[artifact_id]
	if int(art["owner_slot"]) != player_slot:
		return {"ok": false, "error": "not_artifact_owner"}
	if String(art["disposition"]) != "held":
		return {"ok": false, "error": "artifact_already_disposed", "disposition": String(art["disposition"])}

	var sl: Dictionary = slots[player_slot]
	current_tick += 1

	# Atomic disposition lock -> prevents ANY second sale or museum donation!
	art["disposition"] = "sold_collector"
	art["disposed_tick"] = current_tick

	var gold_cp := int(art["collector_value_cp"])
	sl["coin_cp"] = int(sl["coin_cp"]) + gold_cp
	sl["collector_sales"] = int(sl["collector_sales"]) + 1
	sl["collector_gold_earned_cp"] = int(sl["collector_gold_earned_cp"]) + gold_cp
	sl["command_seq"] = int(sl["command_seq"]) + 1

	# Credit gold & remove physical artifact from ItemLedger slot cleanly
	var liid := int(art["ledger_item_id"])
	if ledger != null and ledger.is_slot_active(player_slot):
		var ldst: Dictionary = ledger.slot_state(player_slot)
		ldst["coin"] = int(ldst["coin"]) + gold_cp
		if liid != 0:
			(ldst["items"] as Dictionary).erase(liid)
			(ldst["promoted_item_ids"] as Array).erase(liid)
		ledger._recompute_encumbrance(ldst)

	var sale_rec := {
		"artifact_id": artifact_id,
		"seller_slot": player_slot,
		"seller_name": String(sl["name"]),
		"display_name": String(art["display_name"]),
		"era_id": String(art["era_id"]),
		"vanished_dynasty": String(art["vanished_dynasty"]),
		"gold_paid_cp": gold_cp,
		"prestige_awarded": 0,
		"tick": current_tick,
	}
	collector_sales.append(sale_rec)

	command_history.append({
		"op": "arch_sell_antiquities",
		"player_slot": player_slot,
		"artifact_id": artifact_id,
		"gold_paid_cp": gold_cp,
		"tick": current_tick,
	})
	return {
		"ok": true,
		"artifact_id": artifact_id,
		"disposition": "sold_collector",
		"gold_paid_cp": gold_cp,
		"prestige_awarded": 0,
		"sale": sale_rec.duplicate(true),
	}


# ===================================================================== NoticeFeed Helpers

func _make_notice_ctx(
	_player_slot: int,
	settlement_id: int,
	importance: float,
	text: String,
	player_caused: bool
) -> Dictionary:
	var eid := (19 << 56) | next_notice_seq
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


# ===================================================================== Deterministic Digest, VOXD & Lossless $i64 Persistence

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Exports canonical `VOXD` carved strata chunk dictionary for `SaveGame` Format-3 (`VOXD` tag).
func export_voxd_chunk_dict(include_checksum := true) -> Dictionary:
	var sites_out := {}
	var total_cells := 0
	for sid: int in _sorted_int_keys(voxd_deltas):
		var smap: Dictionary = voxd_deltas[sid]
		var cells_sorted := {}
		for ck: String in _sorted_str_keys(smap):
			cells_sorted[ck] = (smap[ck] as Dictionary).duplicate(true)
			total_cells += 1
		sites_out[RealmRng.to_hex64(sid)] = {
			"site_id": sid,
			"cell_count": cells_sorted.size(),
			"cells": cells_sorted,
		}
	var body := {
		"format": VOXD_CHUNK_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"total_cells": total_cells,
		"sites": sites_out,
		"log_count": voxd_log.size(),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Validates & imports a `VOXD` chunk dictionary back into `voxd_deltas`.
func import_voxd_chunk_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "voxd_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != VOXD_CHUNK_FORMAT:
		return {"ok": false, "error": "invalid_voxd_format"}
	if require_checksum:
		var got_chk: Variant = d.get("checksum_sha256", null)
		if not (got_chk is String):
			return {"ok": false, "error": "missing_voxd_checksum"}
		var no_chk := d.duplicate(true)
		no_chk.erase("checksum_sha256")
		if String(got_chk) != RealmRng.hash_variant(no_chk):
			return {"ok": false, "error": "voxd_checksum_mismatch"}

	var new_deltas := {}
	var sites_in: Dictionary = d.get("sites", {})
	for sk: String in sites_in.keys():
		var sd: Dictionary = sites_in[sk]
		var sid := int(sd["site_id"])
		new_deltas[sid] = (sd.get("cells", {}) as Dictionary).duplicate(true)
	voxd_deltas = new_deltas
	return {"ok": true, "sites_restored": voxd_deltas.size()}


## Lossless `$i64`-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict!).
func export_state_dict(include_checksum := true) -> Dictionary:
	var sites_out := {}
	for sid: int in _sorted_int_keys(dig_sites):
		sites_out[RealmRng.to_hex64(sid)] = (dig_sites[sid] as Dictionary).duplicate(true)

	var finds_out := {}
	for fid: int in _sorted_int_keys(finds):
		finds_out[RealmRng.to_hex64(fid)] = (finds[fid] as Dictionary).duplicate(true)

	var arts_out := {}
	for aid: int in _sorted_int_keys(restored_artifacts):
		arts_out[RealmRng.to_hex64(aid)] = (restored_artifacts[aid] as Dictionary).duplicate(true)

	var slots_out := {}
	for sl: int in _sorted_int_keys(slots):
		slots_out[str(sl)] = (slots[sl] as Dictionary).duplicate(true)

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"current_tick": current_tick,
		"current_year": current_year,
		"next_site_seq": next_site_seq,
		"next_find_seq": next_find_seq,
		"next_artifact_seq": next_artifact_seq,
		"next_notice_seq": next_notice_seq,
		"dig_sites": sites_out,
		"finds": finds_out,
		"restored_artifacts": arts_out,
		"slots": slots_out,
		"voxd_chunk": export_voxd_chunk_dict(false),
		"voxd_log": voxd_log.duplicate(true),
		"museum_collection": museum_collection.duplicate(true),
		"collector_sales": collector_sales.duplicate(true),
		"epoch_lineage": epoch_lineage.duplicate(true),
		"command_history": command_history.duplicate(true),
	}
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact `ExcavationSim` state from `export_state_dict`, strictly rejecting tampered snapshots!
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_archaeology_sim_format"}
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

	world_seed = int(d.get("world_seed", 1403))
	current_tick = int(d.get("current_tick", 1440))
	current_year = int(d.get("current_year", 305))
	next_site_seq = int(d.get("next_site_seq", 1))
	next_find_seq = int(d.get("next_find_seq", 1))
	next_artifact_seq = int(d.get("next_artifact_seq", 1))
	next_notice_seq = int(d.get("next_notice_seq", 1))

	dig_sites.clear()
	var ds_in: Dictionary = d.get("dig_sites", {})
	for sk: String in ds_in.keys():
		var sd: Dictionary = (ds_in[sk] as Dictionary).duplicate(true)
		dig_sites[int(sd["site_id"])] = sd

	finds.clear()
	var fn_in: Dictionary = d.get("finds", {})
	for fk: String in fn_in.keys():
		var fd: Dictionary = (fn_in[fk] as Dictionary).duplicate(true)
		finds[int(fd["find_id"])] = fd

	restored_artifacts.clear()
	var ra_in: Dictionary = d.get("restored_artifacts", {})
	for ak: String in ra_in.keys():
		var ad: Dictionary = (ra_in[ak] as Dictionary).duplicate(true)
		restored_artifacts[int(ad["artifact_id"])] = ad

	slots.clear()
	var sl_in: Dictionary = d.get("slots", {})
	for sk: String in sl_in.keys():
		var sld: Dictionary = (sl_in[sk] as Dictionary).duplicate(true)
		slots[int(sld["player_slot"])] = sld

	var vres := import_voxd_chunk_dict(d.get("voxd_chunk", {}), false)
	if not bool(vres["ok"]):
		return vres

	voxd_log.clear()
	for r in (d.get("voxd_log", []) as Array):
		if r is Dictionary:
			voxd_log.append((r as Dictionary).duplicate(true))

	museum_collection.clear()
	for r in (d.get("museum_collection", []) as Array):
		if r is Dictionary:
			museum_collection.append((r as Dictionary).duplicate(true))

	collector_sales.clear()
	for r in (d.get("collector_sales", []) as Array):
		if r is Dictionary:
			collector_sales.append((r as Dictionary).duplicate(true))

	epoch_lineage = (d.get("epoch_lineage", {}) as Dictionary).duplicate(true)

	command_history.clear()
	for r in (d.get("command_history", []) as Array):
		if r is Dictionary:
			command_history.append((r as Dictionary).duplicate(true))

	return {"ok": true, "state_hash": state_hash()}


## Packs this `ExcavationSim` (plus `VOXD` carved strata chunk & optional `ItemLedger`) into a
## canonical `SaveGame` Format-3 `.rlmsav` binary envelope (`KNOB`, `PSLT`, `VOXD`, optional `LDGR`,
## `RSCH`, `END_`, literal `$i64` tags, CRC-32).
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
		"game_build": "realmgdx-archaeology",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "archaeology_excavation_sim_state",
	}

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_json_chunk("VOXD", export_voxd_chunk_dict(true), 1, SaveGame.F_OPTIONAL),
	]
	if ledger != null:
		var ldgr_sections: Array = ledger.to_ldgr_sections()
		if not ldgr_sections.is_empty():
			chunks.append(SaveGame.make_sectioned_chunk("LDGR", ldgr_sections, 1, SaveGame.F_OPTIONAL))
	chunks.append(SaveGame.make_json_chunk("RSCH", export_state_dict(true), 1, SaveGame.F_OPTIONAL))

	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores an `ExcavationSim` (including `VOXD` strata chunk & optional `ItemLedger`)
## from a `SaveGame` Format-3 `.rlmsav` binary envelope, verifying CRCs & checksums!
static func unpack_format3_envelope(bytes: PackedByteArray, restore_ledger: ItemLedger = null) -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("RSCH"):
		return {"ok": false, "error": "missing_RSCH_chunk"}
	if not by_tag.has("VOXD"):
		return {"ok": false, "error": "missing_VOXD_chunk"}

	var rsch_json: Variant = (by_tag["RSCH"] as Dictionary).get("json", null)
	var voxd_json: Variant = (by_tag["VOXD"] as Dictionary).get("json", null)

	var sim := ExcavationSim.new(1403, 1440, 305)
	var imp := sim.import_state_dict(rsch_json, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_rsch_failed"))}
	var vimp := sim.import_voxd_chunk_dict(voxd_json, true)
	if not bool(vimp.get("ok", false)):
		return {"ok": false, "error": String(vimp.get("error", "import_voxd_failed"))}

	var ledger_ok := true
	if restore_ledger != null and by_tag.has("LDGR"):
		var lres := restore_ledger.load_ldgr_chunk(by_tag["LDGR"])
		ledger_ok = bool(lres.get("ok", false))
		if not ledger_ok:
			return {"ok": false, "error": String(lres.get("error", "ldgr_restore_failed"))}

	return {
		"ok": true,
		"sim": sim,
		"voxd_cells_total": int((voxd_json as Dictionary).get("total_cells", 0)) if voxd_json is Dictionary else 0,
		"ledger_restored": restore_ledger != null and by_tag.has("LDGR") and ledger_ok,
		"state_hash": sim.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}
