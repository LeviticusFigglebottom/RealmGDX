class_name WorldCodexModel
extends RefCounted
## Deterministic Live-Indexed Illustrated World Codex & Per-Slot Discovery Tracker
## natively inside `game/ui/codex/` for REALM: Living World (`RealmGDX`).
##
## Aggregates REAL live canonical game systems (strictly read-only!) across 6 chapters:
##   1. Architecture       (132 structures live from `StructureRegistry.load_catalog()`)
##   2. Biomes & Climate   (37 biomes live from `WeatherClimateSim` + `BiomeSoundscapeSynth`)
##   3. Wildlife & Bestiary (live `FaunaEcologySim` species + `data/monsters/{species,lairs}.json`)
##   4. Sovereign Heraldry (live C++ `Chronicle` realms + `HeraldryGenerator` 2D shields & blazons)
##   5. Arcana & Alchemy   (live `M9SpellComposer` 7 schools & 7 forms + `M9AlchemyForge` formulas)
##   6. Landmarks & POIs   (88 POIs live from `PoiRegistry` + 5 voxel `BacklogPoisBuilder` POIs)
##
## Guarantees:
##   - Strict multiplayer per-slot isolation (`slot: int` in 0..254; ZERO player singletons!)
##   - Slot-scoped `CommandOps` (`codex_discover_entry`, `codex_bookmark_entry`)
##   - Deterministic SHA-256 state hashing & lossless `$i64` Format-3 `.rlmsav` persistence via
##     `export_state_dict` / `import_state_dict` (ZERO `to_dict`/`from_dict`, ZERO `var_to_bytes`)
##   - ZERO raw RNG calls (uses canonical `RealmRng` exclusively), ZERO raw key/mouse checks.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const SCHEMA_FORMAT := "realm-world-codex/1"
const SCHEMA_VERSION := 1
# The hamlet's names in its entries come from the one field in RealmTravelSignpost.
const _HN := RealmTravelSignpost.HAMLET_PLACE_NAME
const _HT := RealmTravelSignpost.HAMLET_TITLE
const MAX_SLOT := 254

const CHAPTER_ARCHITECTURE := "architecture"
const CHAPTER_BIOMES := "biomes"
const CHAPTER_WILDLIFE := "wildlife"
const CHAPTER_HERALDRY := "heraldry"
const CHAPTER_ARCANA := "arcana"
const CHAPTER_LANDMARKS := "landmarks"
const CHAPTER_INSTITUTIONS := "institutions"
const CHAPTER_CRAFTWORKS := "craftworks"
const CHAPTER_LIVELIHOODS := "livelihoods"
const CHAPTER_ALMANAC := "almanac"

const CHAPTER_ORDER: Array[String] = [
	CHAPTER_ARCHITECTURE,
	CHAPTER_BIOMES,
	CHAPTER_WILDLIFE,
	CHAPTER_HERALDRY,
	CHAPTER_ARCANA,
	CHAPTER_LANDMARKS,
]

const CHAPTER_ORDER_WAVE4: Array[String] = [
	CHAPTER_ARCHITECTURE,
	CHAPTER_BIOMES,
	CHAPTER_WILDLIFE,
	CHAPTER_HERALDRY,
	CHAPTER_ARCANA,
	CHAPTER_LANDMARKS,
	CHAPTER_INSTITUTIONS,
]

const CHAPTER_ORDER_ALL: Array[String] = [
	CHAPTER_ARCHITECTURE,
	CHAPTER_BIOMES,
	CHAPTER_WILDLIFE,
	CHAPTER_HERALDRY,
	CHAPTER_ARCANA,
	CHAPTER_LANDMARKS,
	CHAPTER_INSTITUTIONS,
	CHAPTER_CRAFTWORKS,
	CHAPTER_LIVELIHOODS,
	CHAPTER_ALMANAC,
]

const CHAPTER_META := {
	CHAPTER_ARCHITECTURE: {
		"id": CHAPTER_ARCHITECTURE,
		"roman": "I",
		"title": "codex.entry.architecture",
		"short_title": "codex.entry.i_architecture",
		"compact_title": "codex.entry.i_arch",
		"subtitle": "codex.entry.n_132_canonical_edifices_across",
		"accent_hex": "#9b5e2e",
	},
	CHAPTER_BIOMES: {
		"id": CHAPTER_BIOMES,
		"roman": "II",
		"title": "codex.entry.biomes_climate",
		"short_title": "codex.entry.ii_biomes",
		"compact_title": "codex.entry.ii_biomes",
		"subtitle": "codex.entry.n_37_living_biomes_5_climate",
		"accent_hex": "#2f6b48",
	},
	CHAPTER_WILDLIFE: {
		"id": CHAPTER_WILDLIFE,
		"roman": "III",
		"title": "codex.entry.wildlife_bestiary",
		"short_title": "codex.entry.iii_bestiary",
		"compact_title": "codex.entry.iii_beasts",
		"subtitle": "codex.entry.regional_fauna_herds_bestiary",
		"accent_hex": "#7b3a2e",
	},
	CHAPTER_HERALDRY: {
		"id": CHAPTER_HERALDRY,
		"roman": "IV",
		"title": "codex.entry.sovereign_heraldry",
		"short_title": "codex.entry.iv_heraldry",
		"compact_title": "codex.entry.iv_arms",
		"subtitle": "codex.entry.live_chronicle_realms_rule_of",
		"accent_hex": "#7f2424",
	},
	CHAPTER_ARCANA: {
		"id": CHAPTER_ARCANA,
		"roman": "V",
		"title": "codex.entry.arcana_alchemy",
		"short_title": "codex.entry.v_arcana",
		"compact_title": "codex.entry.v_arcana",
		"subtitle": "codex.entry.n_7_m9_schools_7_spell_forms",
		"accent_hex": "#4a3b82",
	},
	CHAPTER_LANDMARKS: {
		"id": CHAPTER_LANDMARKS,
		"roman": "VI",
		"title": "codex.entry.landmarks_pois",
		"short_title": "codex.entry.vi_landmarks",
		"compact_title": "codex.entry.vi_pois",
		"subtitle": "codex.entry.n_88_world_points_of_interest",
		"accent_hex": "#8a6827",
	},
	CHAPTER_INSTITUTIONS: {
		"id": CHAPTER_INSTITUTIONS,
		"roman": "VII",
		"title": "codex.entry.institutions_realms",
		"short_title": "codex.entry.vii_institutions",
		"compact_title": "codex.entry.vii_inst",
		"subtitle": "codex.entry.guilds_colleges_syndicates_ore",
		"accent_hex": "#5f3e78",
	},
	CHAPTER_CRAFTWORKS: {
		"id": CHAPTER_CRAFTWORKS,
		"roman": "codex.entry.viii",
		"title": "codex.entry.craftworks_arts",
		"short_title": "codex.entry.viii_crafts",
		"compact_title": "codex.entry.viii_crafts",
		"subtitle": "codex.entry.horology_armoury_majolica",
		"accent_hex": "#8c4a27",
	},
	CHAPTER_LIVELIHOODS: {
		"id": CHAPTER_LIVELIHOODS,
		"roman": "IX",
		"title": "codex.entry.civic_livelihoods",
		"short_title": "codex.entry.ix_civic",
		"compact_title": "codex.entry.ix_civic",
		"subtitle": "codex.entry.abbeys_physick_mills_mint",
		"accent_hex": "#346050",
	},
	CHAPTER_ALMANAC: {
		"id": CHAPTER_ALMANAC,
		"roman": "X",
		"title": "codex.entry.wayfaring_almanac",
		"short_title": "codex.entry.x_almanac",
		"compact_title": "codex.entry.x_almanac",
		"subtitle": "codex.entry.cross_realm_waypost_routes",
		"accent_hex": "#35537a",
	},
}

const CODEX_COMMANDS := [
	[&"codex_discover_entry", CommandOps.Route.SIM, ["entry_id"]],
	[&"codex_bookmark_entry", CommandOps.Route.SIM, ["entry_id"]],
]

# Authoritative state persisted losslessly via export_state_dict / Format-3 .rlmsav
var world_seed: int = 1
var codex_epoch_id: int = 0
var current_tick: int = 0
var include_institutions: bool = false
var include_living_pillars: bool = false
var _slots: Dictionary = {}              # int slot -> per-slot discovery & bookmark state
var command_history: Array[Dictionary] = []

# Live read-only aggregated catalog index (rebuilt deterministically from canonical systems + Chronicle)
var _entries: Dictionary = {}            # canonical entry_id -> Dictionary
var _chapter_entries: Dictionary = {}    # chapter_id -> Array[String]
var _slug_index: Dictionary = {}         # bare slug -> Array[String] ordered by CHAPTER_ORDER
var _chapter_stats: Dictionary = {}      # telemetry breakdown counts
var _chronicle_meta: Dictionary = {}     # live Chronicle year/tick/seed/hash summary

# Lazy deterministic render caches for 2D heraldry shields (derived, never persisted)
var _shield_image_cache: Dictionary = {}    # entry_id -> Image
var _shield_texture_cache: Dictionary = {}  # entry_id -> ImageTexture

var notice_feed: NoticeFeed = null


func _init(
	p_world_seed: int = 1,
	chronicle: Object = null,
	auto_index: bool = true,
	data_dir: String = "",
	p_include_institutions: bool = false,
	p_include_living_pillars: bool = false
) -> void:
	world_seed = p_world_seed
	codex_epoch_id = _derive_epoch_id(p_world_seed)
	include_institutions = p_include_institutions
	include_living_pillars = p_include_living_pillars
	ensure_commands_registered()
	if auto_index:
		rebuild_index(chronicle, data_dir)


func get_chapter_order() -> Array[String]:
	if include_institutions and include_living_pillars:
		return CHAPTER_ORDER_ALL.duplicate()
	if include_institutions:
		return CHAPTER_ORDER_WAVE4.duplicate()
	if include_living_pillars:
		var out: Array[String] = CHAPTER_ORDER.duplicate()
		out.append(CHAPTER_CRAFTWORKS)
		out.append(CHAPTER_LIVELIHOODS)
		out.append(CHAPTER_ALMANAC)
		return out
	return CHAPTER_ORDER.duplicate()


func enable_institutions(enabled: bool = true, chronicle: Object = null, data_dir: String = "") -> Dictionary:
	include_institutions = enabled
	return rebuild_index(chronicle, data_dir)


func enable_living_pillars(enabled: bool = true, chronicle: Object = null, data_dir: String = "") -> Dictionary:
	include_living_pillars = enabled
	if enabled:
		include_institutions = true
	return rebuild_index(chronicle, data_dir)


static func ensure_commands_registered() -> void:
	for row: Array in CODEX_COMMANDS:
		CommandOps.register(row[0] as StringName, int(row[1]) as CommandOps.Route, row[2] as Array)


static func _derive_epoch_id(p_seed: int) -> int:
	var raw := RealmRng.draw_u64(p_seed, RealmRng.hash_string(SCHEMA_FORMAT), RealmRng.STREAM_CNT_TEXT, 1, 0)
	# Positive 64-bit integer > 2^53 so every Format-3 save round-trip genuinely exercises lossless $i64!
	return (1 << 58) | (raw & 0x03FFFFFFFFFFFFFF)


static func _derive_note_id(p_seed: int, slot: int, entry_id: String, seq: int) -> int:
	var raw := RealmRng.draw_u64(p_seed, RealmRng.hash_string("%d:%s" % [slot, entry_id]), RealmRng.STREAM_CNT_TEXT, 701, seq)
	return (1 << 58) | (raw & 0x03FFFFFFFFFFFFFF)


static func is_valid_slot(slot: Variant) -> bool:
	return (slot is int) and not (slot is bool) and int(slot) >= 0 and int(slot) <= MAX_SLOT


static func _sorted_str_keys(d: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for k in d.keys():
		out.append(String(k))
	out.sort()
	return out


static func _sorted_int_keys(d: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for k in d.keys():
		out.append(int(k))
	out.sort()
	return out


static func _titleize_slug(raw: String) -> String:
	var clean := raw.strip_edges().replace(".", " ").replace("-", " ").replace("_", " ")
	var parts := clean.split(" ", false)
	var out: Array[String] = []
	for p: String in parts:
		if p.length() == 0:
			continue
		if p.length() <= 3 and p.to_upper() in ["M3", "M4", "M5", "M7", "M8", "M9", "M12", "POI", "V1"]:
			out.append(p.to_upper())
		else:
			out.append(p.substr(0, 1).to_upper() + p.substr(1).to_lower())
	return " ".join(out)


static func _slugify(raw: String) -> String:
	var s := raw.strip_edges().to_lower()
	var out := ""
	var prev_us := false
	for i in s.length():
		var c := s.unicode_at(i)
		var is_alnum := (c >= 48 and c <= 57) or (c >= 97 and c <= 122)
		if is_alnum:
			out += char(c)
			prev_us = false
		elif not prev_us and out.length() > 0:
			out += "_"
			prev_us = true
	return out.trim_suffix("_")


static func _read_json_abs(data_dir: String, rel_path: String) -> Variant:
	if data_dir.strip_edges() == "":
		return DataRoot.load_json(rel_path)
	var full := data_dir.path_join(rel_path)
	var layered := DataPacks.overlaid_rel(full)
	if layered != "":
		# Layered read (docs/prod/packs/DESIGN.md): a theme override or a data pack touches this file.
		return DataPacks.load_json(layered)
	if not FileAccess.file_exists(full):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(full))


func attach_notice_feed(feed: NoticeFeed) -> void:
	notice_feed = feed


# ==============================================================================
# Live 6-Chapter Canonical World Indexing (Strictly Read-Only!)
# ==============================================================================

func rebuild_index(chronicle: Object = null, data_dir: String = "", atlas: FactionTerritoryAtlas = null) -> Dictionary:
	_entries.clear()
	_chapter_entries.clear()
	_slug_index.clear()
	_chapter_stats.clear()
	_shield_image_cache.clear()
	_shield_texture_cache.clear()
	for cid: String in get_chapter_order():
		_chapter_entries[cid] = []

	_index_architecture(data_dir)
	var biome_poi_map := _index_biomes(data_dir)
	_index_wildlife_and_bestiary(data_dir)
	_index_heraldry(chronicle, data_dir, atlas)
	_index_arcana_and_alchemy(data_dir)
	_index_landmarks_and_pois(biome_poi_map, data_dir)
	if include_institutions:
		_index_institutions()
	if include_living_pillars:
		_index_craftworks_and_arts()
		_index_civic_and_livelihoods()
		_index_wayfaring_and_almanac(data_dir)

	var counts := chapter_counts()
	_chapter_stats["total_entries"] = _entries.size()
	_chapter_stats["chapter_counts"] = counts
	return {
		"ok": true,
		"total_entries": _entries.size(),
		"chapter_counts": counts,
		"stats": _chapter_stats.duplicate(true),
	}


func sync_from_chronicle(chronicle: Object, data_dir: String = "", atlas: FactionTerritoryAtlas = null) -> Dictionary:
	if chronicle == null or not chronicle.has_method(&"get_realms"):
		return {"ok": false, "error": "chronicle_unavailable"}
	# Remove existing heraldry entries cleanly before re-indexing live Chronicle realms
	var old_ids: Array = _chapter_entries.get(CHAPTER_HERALDRY, [])
	for eid_v in old_ids:
		var eid := String(eid_v)
		_entries.erase(eid)
		_shield_image_cache.erase(eid)
		_shield_texture_cache.erase(eid)
	_chapter_entries[CHAPTER_HERALDRY] = []
	_rebuild_slug_index_without_chapter(CHAPTER_HERALDRY)

	_index_heraldry(chronicle, data_dir, atlas)
	_chapter_stats["total_entries"] = _entries.size()
	_chapter_stats["chapter_counts"] = chapter_counts()
	return {
		"ok": true,
		"heraldry_count": (_chapter_entries[CHAPTER_HERALDRY] as Array).size(),
		"chronicle_meta": _chronicle_meta.duplicate(true),
	}


func _rebuild_slug_index_without_chapter(drop_chapter: String) -> void:
	var fresh: Dictionary = {}
	for cid: String in get_chapter_order():
		if cid == drop_chapter:
			continue
		for eid_v in (_chapter_entries.get(cid, []) as Array):
			var eid := String(eid_v)
			if not _entries.has(eid):
				continue
			var entry: Dictionary = _entries[eid]
			for alias_v in (entry.get("aliases", []) as Array):
				var al := String(alias_v).strip_edges().to_lower()
				if al == "":
					continue
				if not fresh.has(al):
					fresh[al] = []
				var arr: Array = fresh[al]
				if not (eid in arr):
					arr.append(eid)
	_slug_index = fresh


func _register_entry(entry: Dictionary) -> void:
	var eid := String(entry["id"])
	var chap := String(entry["chapter"])
	var slug := String(entry.get("slug", "")).strip_edges().to_lower()
	var aliases: Array[String] = []
	if slug != "":
		aliases.append(slug)
	for extra_v in (entry.get("aliases", []) as Array):
		var ex := String(extra_v).strip_edges().to_lower()
		if ex != "" and not (ex in aliases):
			aliases.append(ex)
	entry["aliases"] = aliases

	# Build deterministic lowercase search blob covering id, slug, title, subtitle, tags, lore & meta
	var blob_parts: Array[String] = [
		eid.to_lower(),
		slug,
		String(entry.get("title", "")).to_lower(),
		String(entry.get("subtitle", "")).to_lower(),
		String(entry.get("kind", "")).to_lower(),
		String(entry.get("rollout", "")).to_lower(),
		String(entry.get("group", "")).to_lower(),
		String(entry.get("summary", "")).to_lower(),
		String(entry.get("field_notes", "")).to_lower(),
	]
	for t_v in (entry.get("tags", []) as Array):
		blob_parts.append(String(t_v).to_lower())
	# Search finds the key the action has now as well as its words ("F7" finds the waypost): markers filled.
	entry["search_blob"] = InputPrompt.fill(" ".join(blob_parts)).to_lower() + " " + " ".join(blob_parts)

	_entries[eid] = entry
	(_chapter_entries[chap] as Array).append(eid)
	for al: String in aliases:
		if not _slug_index.has(al):
			_slug_index[al] = []
		var arr: Array = _slug_index[al]
		if not (eid in arr):
			arr.append(eid)


# ---- Chapter 1: Architecture (132 Structures live from StructureRegistry) ----

func _index_architecture(data_dir: String) -> void:
	var cat := StructureRegistry.load_catalog(data_dir)
	var theme_raw: Variant = _read_json_abs(data_dir, ThemeData.resolve_rel("structures/types.json", data_dir))
	var theme_types: Dictionary = (theme_raw as Dictionary).get("types", {}) if (theme_raw is Dictionary) else {}

	var sorted_ids: Array[String] = []
	for tid_v in cat.keys():
		sorted_ids.append(String(tid_v))
	sorted_ids.sort()

	var by_rollout: Dictionary = {}
	var by_group: Dictionary = {}
	var dark_count := 0

	for sid: String in sorted_ids:
		var sn := StringName(sid)
		var row: Dictionary = cat[sn]
		var rollout := String(row.get("rollout", "M4")).to_upper()
		var group := String(row.get("group", "rural"))
		var role := String(row.get("role", group))
		var setting := String(row.get("setting", "both"))
		var bkey := String(row.get("builder_key", ""))
		var is_dark := bool(row.get("dark", false))
		var is_tall := bool(row.get("tall", false))
		var lot := StructureRegistry.lot_size_for(sn)
		var furnishable := StructureRegistry.furnish_archetypes().has(sn)

		by_rollout[rollout] = int(by_rollout.get(rollout, 0)) + 1
		by_group[group] = int(by_group.get(group, 0)) + 1
		if is_dark:
			dark_count += 1

		var tinfo: Dictionary = theme_types.get(sid, {}) if theme_types.get(sid) is Dictionary else {}
		var title := String(tinfo.get("name", _titleize_slug(sid)))
		var blurb := String(tinfo.get("blurb", ScreenWords.w("codex.entry.canonical_edifice_constructed", {"group": group, "bkey": bkey})))

		var room_names: Array[String] = []
		for rm_v in (row.get("rooms", []) as Array):
			if rm_v is Dictionary and (rm_v as Dictionary).has("room"):
				room_names.append(_titleize_slug(String((rm_v as Dictionary)["room"])))
			elif rm_v is String:
				room_names.append(_titleize_slug(String(rm_v)))
		var ext_names: Array[String] = []
		for ex_v in (row.get("exterior", []) as Array):
			ext_names.append(_titleize_slug(String(ex_v)))

		var tags: Array[String] = [rollout, group, role, setting, bkey]
		if is_dark:
			tags.append("dark")
		if is_tall:
			tags.append("tall")
		if furnishable:
			tags.append("furnishable")

		var room_txt := ", ".join(room_names.slice(0, 6)) if not room_names.is_empty() else ScreenWords.w("codex.entry.open_structural_shell")
		var ext_txt := ", ".join(ext_names.slice(0, 6)) if not ext_names.is_empty() else ScreenWords.w("codex.entry.timber_dressed_masonry")
		var field_notes := ScreenWords.w("codex.entry.lot_footprint_vox_builder_rooms", {"blurb": blurb, "x": int(lot.x), "y": int(lot.y), "z": int(lot.z), "bkey": bkey, "room_txt": room_txt, "ext_txt": ext_txt})

		_register_entry({
			"id": "arch:%s" % sid,
			"slug": sid,
			"chapter": CHAPTER_ARCHITECTURE,
			"kind": "structure",
			"title": title,
			"subtitle": "%s · %s · %s" % [rollout, _titleize_slug(group), _titleize_slug(setting)],
			"rollout": rollout,
			"group": group,
			"role": role,
			"setting": setting,
			"dark": is_dark,
			"tall": is_tall,
			"builder_key": bkey,
			"lot_size": [lot.x, lot.y, lot.z],
			"furnishable": furnishable,
			"rooms": room_names,
			"exterior": ext_names,
			"summary": blurb,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.uncharted_blueprint_rollout", {"titleize_slug": _titleize_slug(group), "rollout": rollout}),
			"tags": tags,
			"badge_primary": rollout,
			"badge_secondary": _titleize_slug(group),
			"accent_hex": "#7f2d2d" if is_dark else "#9b5e2e",
			"meta": {
				"rollout": rollout,
				"group": group,
				"role": role,
				"setting": setting,
				"builder_key": bkey,
				"dark": is_dark,
				"tall": is_tall,
				"lot_vox": "%dx%dx%d" % [lot.x, lot.y, lot.z],
				"furnishable": furnishable,
			},
		})

	_chapter_stats["structures_total"] = sorted_ids.size()
	_chapter_stats["structures_by_rollout"] = by_rollout
	_chapter_stats["structures_by_group"] = by_group
	_chapter_stats["structures_dark"] = dark_count


# ---- Chapter 2: Biomes & Climate (37 Biomes live from WeatherClimateSim + BiomeSoundscapeSynth) ----

func _index_biomes(data_dir: String) -> Dictionary:
	var wsim := WeatherClimateSim.new(world_seed, "temperate_meadow", 720, true)
	var synth := BiomeSoundscapeSynth.new(true)
	var bids := wsim.biome_ids()

	var by_band: Dictionary = {}
	var by_acoustic: Dictionary = {}
	var poi_to_biomes: Dictionary = {}  # poi_id -> Array[String] biome_ids

	for bid: String in bids:
		var wm := wsim.get_biome_meta(bid)
		var ap := synth.resolve_biome_profile(bid)
		var raw_v: Variant = _read_json_abs(data_dir, "biomes/%s.json" % [bid])
		var raw_b: Dictionary = raw_v if (raw_v is Dictionary) else {}

		# Harvest biome -> POI links for Chapter 6 cross-reference
		if raw_b.get("pois") is Array:
			for pv in (raw_b["pois"] as Array):
				if pv is Dictionary and (pv as Dictionary).has("poi"):
					var pid := String((pv as Dictionary)["poi"]).strip_edges().to_lower()
					if pid != "":
						if not poi_to_biomes.has(pid):
							poi_to_biomes[pid] = []
						var barr: Array = poi_to_biomes[pid]
						if not (bid in barr):
							barr.append(bid)

		var band := String(wm.get("climate_band", "temperate"))
		var family := String(wm.get("family", "temperate"))
		var layer := String(wm.get("layer", "surface"))
		var bed_fam := String(ap.get("bed_family", "meadow_breeze_birds"))
		var bed_label := BiomeSoundscapeSynth.layer_display_name(StringName(bed_fam))
		var reverb := String(ap.get("default_reverb", "open_meadow"))
		var rollout := String(raw_b.get("rollout", "v1")).to_upper()
		var tagline := String(raw_b.get("tagline", ScreenWords.w("codex.entry.a_distinct_biome_of_the_living")))

		by_band[band] = int(by_band.get(band, 0)) + 1
		by_acoustic[bed_fam] = int(by_acoustic.get(bed_fam, 0)) + 1

		var day_c := float(int(wm.get("day_temp_dc", 160))) / 10.0
		var night_c := float(int(wm.get("night_temp_dc", 80))) / 10.0
		var swing_c := float(int(wm.get("season_swing_dc", 90))) / 10.0
		var hum_pct := int(wm.get("humidity_bps", 5500)) / 100
		var fog_pct := int(wm.get("fog_bps", 2000)) / 100
		var wind_pct := int(wm.get("wind_mult_pct", 100))
		var sub_block := bool(wm.get("surface_precipitation_blocked", false))
		var freezes := bool(wm.get("freezes_in_winter", false))
		var is_dark := (family == "dark") or sub_block

		# Collect seasonal wildlife species present in this biome from FaunaEcologySim
		var fauna_list: Array[String] = []
		var raw_sp: Array = FaunaEcologySim.BIOME_SPECIES_MAP.get(bid, [])
		for pair_v in raw_sp:
			if pair_v is Array and (pair_v as Array).size() >= 1:
				var sp_id := String((pair_v as Array)[0])
				var sp_row: Dictionary = FaunaEcologySim.SPECIES_CATALOG.get(sp_id, {})
				fauna_list.append(String(sp_row.get("display_name", _titleize_slug(sp_id))))

		if fauna_list.is_empty() and raw_b.get("fauna") is Dictionary:      # the country's lands and a mod's say it themselves
			for sort: String in ["game", "birds", "critters"]:
				for sp: Variant in ((raw_b["fauna"] as Dictionary).get(sort, []) as Array).slice(0, 2):
					fauna_list.append(_titleize_slug(String(sp)))

		var features: Array[String] = []
		var terr: Dictionary = raw_b.get("terrain", {}) if raw_b.get("terrain") is Dictionary else {}
		if terr.get("features") is Array:
			for fv in (terr["features"] as Array):
				features.append(_titleize_slug(String(fv)))

		var precip_note := ScreenWords.w("codex.entry.subterranean_ceiling_blocks") if sub_block else (
			ScreenWords.w("codex.entry.freezes_in_winter_snow_gale") if freezes else ScreenWords.w("codex.entry.open_sky_seasonal_weather")
		)
		var fauna_txt := ", ".join(fauna_list) if not fauna_list.is_empty() else ScreenWords.w("codex.entry.sparse_local_fauna")
		var field_notes := ScreenWords.w("codex.entry.climate_band_by_day_by_night", {"tagline": tagline, "titleize_slug": _titleize_slug(band), "weather_words": _weather_words(day_c), "weather_words2": _weather_words(night_c), "swing_c": ScreenWords.w("codex.entry.much_the_same") if swing_c < 6.0 else ScreenWords.w("codex.entry.changing_with_the_seasons") if swing_c < 14.0 else ScreenWords.w("codex.entry.hot_summers_and_hard_winters"), "hum_pct": hum_pct, "wind_pct": wind_pct, "bed_label": bed_label, "titleize_slug2": _titleize_slug(reverb), "precip_note": precip_note, "fauna_txt": fauna_txt})

		var tags: Array[String] = [band, family, layer, bed_fam, reverb, rollout]
		if sub_block:
			tags.append("subterranean")
		if freezes:
			tags.append("freezes_in_winter")
		if bool(wm.get("is_desert", false)):
			tags.append("arid")
		if bool(wm.get("is_cold_biome", false)):
			tags.append("cold")

		_register_entry({
			"id": "biome:%s" % bid,
			"slug": bid,
			"chapter": CHAPTER_BIOMES,
			"kind": "biome",
			"title": String(wm.get("name", _titleize_slug(bid))),
			"subtitle": "%s · %s · %s" % [_titleize_slug(band), bed_label, _titleize_slug(layer)],
			"rollout": rollout,
			"group": band,
			"dark": is_dark,
			"summary": tagline,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.unexplored_region_cross_into", {"titleize_slug": _titleize_slug(band)}),
			"tags": tags,
			"badge_primary": _titleize_slug(band),
			"badge_secondary": bed_label,
			"accent_hex": String(wm.get("sky_tint", "#2f6b48")),
			"meta": {
				"climate_band": band,
				"family": family,
				"layer": layer,
				"acoustic_family": bed_fam,
				"acoustic_label": bed_label,
				"reverb": reverb,
				"day_temp_dc": int(wm.get("day_temp_dc", 160)),
				"night_temp_dc": int(wm.get("night_temp_dc", 80)),
				"season_swing_dc": int(wm.get("season_swing_dc", 90)),
				"humidity_bps": int(wm.get("humidity_bps", 5500)),
				"fog_bps": int(wm.get("fog_bps", 2000)),
				"wind_mult_pct": wind_pct,
				"surface_precipitation_blocked": sub_block,
				"freezes_in_winter": freezes,
				"sky_tint": String(wm.get("sky_tint", "#9cc8ee")),
				"light_tint": String(wm.get("light_tint", "#fff2d8")),
				"fauna": fauna_list,
				"features": features,
			},
		})

	_chapter_stats["biomes_total"] = bids.size()
	_chapter_stats["biomes_by_climate_band"] = by_band
	_chapter_stats["biomes_by_acoustic_family"] = by_acoustic
	return poi_to_biomes


# ---- Chapter 3: Wildlife & Bestiary (FaunaEcologySim + data/monsters/{species,lairs}.json) ----

func _index_wildlife_and_bestiary(data_dir: String) -> void:
	# Build reverse map species_id -> sorted habitat biome IDs from FaunaEcologySim.BIOME_SPECIES_MAP
	var fauna_habitats: Dictionary = {}
	for bid_v in FaunaEcologySim.BIOME_SPECIES_MAP.keys():
		var bid := String(bid_v)
		for pair_v in (FaunaEcologySim.BIOME_SPECIES_MAP[bid_v] as Array):
			if pair_v is Array and (pair_v as Array).size() >= 1:
				var sid := String((pair_v as Array)[0])
				if not fauna_habitats.has(sid):
					fauna_habitats[sid] = []
				var arr: Array = fauna_habitats[sid]
				if not (bid in arr):
					arr.append(bid)
	for sid_k in fauna_habitats.keys():
		(fauna_habitats[sid_k] as Array).sort()

	# 3A. Canonical Wildlife Ecology species (FaunaEcologySim.SPECIES_CATALOG)
	var fauna_ids := _sorted_str_keys(FaunaEcologySim.SPECIES_CATALOG)
	for sp_id: String in fauna_ids:
		var sp: Dictionary = FaunaEcologySim.SPECIES_CATALOG[sp_id]
		var habs: Array = fauna_habitats.get(sp_id, [])
		var hab_labels: Array[String] = []
		for h_v in habs:
			hab_labels.append(_titleize_slug(String(h_v)))
		var role := String(sp.get("role", "prey"))
		var activity := String(sp.get("activity", "diurnal"))
		var meat_lbl := String(sp.get("harvest_meat_label", ""))
		var meat_qty := int(sp.get("harvest_meat_qty", 0))
		var mat_lbl := String(sp.get("harvest_material_label", ""))
		var mat_qty := int(sp.get("harvest_material_qty", 0))
		var bounty := int(sp.get("bounty_cp", 0))

		var yields: Array[String] = []
		if meat_qty > 0 and meat_lbl != "":
			yields.append("%dx %s" % [meat_qty, _titleize_slug(meat_lbl)])
		if mat_qty > 0 and mat_lbl != "":
			yields.append("%dx %s" % [mat_qty, _titleize_slug(mat_lbl)])
		if bounty > 0:
			yields.append(ScreenWords.w("codex.entry.ranger_bounty", {"money": VoiceWords.money(bounty)}))
		var yield_txt := ", ".join(yields) if not yields.is_empty() else ScreenWords.w("codex.entry.forage_only")

		var summary := ScreenWords.w("codex.entry.active_across_biomes_yields", {"titleize_slug": _titleize_slug(activity), "titleize_slug2": _titleize_slug(role), "activity": (ScreenWords.w("codex.entry.day_night") if activity == "all_day" else activity), "habs": habs.size(), "yield_txt": yield_txt})
		var field_notes := ScreenWords.w("codex.entry.diurnal_rhythm_herd_capacity", {"summary": summary, "titleize_slug": _titleize_slug(activity), "base_capacity": int(sp.get("base_capacity", 10)), "sheltered_zone": _titleize_slug(String(sp.get("sheltered_zone", ""))), "open_zone": _titleize_slug(String(sp.get("open_zone", ""))), "habs": habs.size(), "join": ", ".join(hab_labels.slice(0, 8)), "yield_txt": yield_txt})
		var tags: Array[String] = ["fauna", role, activity]
		for h_v in habs:
			tags.append(String(h_v))

		_register_entry({
			"id": "fauna:%s" % sp_id,
			"slug": sp_id,
			"chapter": CHAPTER_WILDLIFE,
			"kind": "fauna",
			"title": String(sp.get("display_name", _titleize_slug(sp_id))),
			"subtitle": ScreenWords.w("codex.entry.wildlife", {"titleize_slug": _titleize_slug(role), "titleize_slug2": _titleize_slug(activity)}),
			"rollout": "M8",
			"group": role,
			"dark": role == "cave_fauna",
			"summary": summary,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.untracked_wild_track_herds_in", {"role": role}),
			"tags": tags,
			"badge_primary": _titleize_slug(role),
			"badge_secondary": _titleize_slug(activity),
			"accent_hex": "#5f6e34" if role != "predator" else "#8f3228",
			"meta": {
				"role": role,
				"activity": activity,
				"habitats": habs.duplicate(),
				"base_capacity": int(sp.get("base_capacity", 10)),
				"harvest_yields": yield_txt,
				"bounty_cp": bounty,
				"sheltered_zone": String(sp.get("sheltered_zone", "")),
				"open_zone": String(sp.get("open_zone", "")),
			},
		})

	# 3B. Bestiary Species (`data/monsters/species.json` + fantasy theme lore)
	var sp_doc: Variant = _read_json_abs(data_dir, "monsters/species.json")
	var sp_theme_doc: Variant = _read_json_abs(data_dir, ThemeData.resolve_rel("monsters/species.json", data_dir))
	var monster_map: Dictionary = (sp_doc as Dictionary).get("species", {}) if (sp_doc is Dictionary) else {}
	var monster_theme: Dictionary = (sp_theme_doc as Dictionary).get("species", {}) if (sp_theme_doc is Dictionary) else {}
	var monster_ids := _sorted_str_keys(monster_map)

	for mid: String in monster_ids:
		var mrow: Dictionary = monster_map[mid]
		var mth: Dictionary = monster_theme.get(mid, {}) if monster_theme.get(mid) is Dictionary else {}
		var title := String(mth.get("name", _titleize_slug(mid)))
		var family := String(mrow.get("family", "beast"))
		var archetype := String(mrow.get("archetype", "solitary"))
		var night_only := bool(mrow.get("night_only", false))
		var rhythm := ScreenWords.w("codex.entry.nocturnal") if night_only else ScreenWords.w("codex.entry.diurnal_dusk")
		var hab_dict: Dictionary = mrow.get("habitat", {}) if mrow.get("habitat") is Dictionary else {}
		var habs := _sorted_str_keys(hab_dict)
		var lairs_arr: Array[String] = []
		for lv in (mrow.get("lairs", []) as Array):
			lairs_arr.append(String(lv))
		lairs_arr.sort()
		var loot_names: Array[String] = []
		for ltv in (mrow.get("loot", []) as Array):
			if ltv is Dictionary and (ltv as Dictionary).has("item"):
				loot_names.append(_titleize_slug(String((ltv as Dictionary)["item"])))
		var tells: Array[String] = []
		for tv in (mrow.get("tells", []) as Array):
			tells.append(String(tv))
		var tone: Dictionary = mrow.get("tone", {}) if mrow.get("tone") is Dictionary else {}
		var dread := float(tone.get("dread", 0.4))
		var blurb := String(mth.get("blurb", ScreenWords.w("codex.entry.a_creature_of_the_family", {"titleize_slug": _titleize_slug(archetype), "family": family})))

		var hab_disp: Array[String] = []
		for h: String in habs:
			hab_disp.append(_titleize_slug(h))
		var field_notes := ScreenWords.w("codex.entry.archetype_family_activity", {"blurb": blurb, "titleize_slug": _titleize_slug(archetype), "titleize_slug2": _titleize_slug(family), "rhythm": rhythm, "join": (", ".join(hab_disp.slice(0, 6)) if not hab_disp.is_empty() else ScreenWords.w("codex.entry.wandering")), "join2": (", ".join(lairs_arr.slice(0, 4)) if not lairs_arr.is_empty() else ScreenWords.w("codex.entry.none")), "join3": (", ".join(loot_names.slice(0, 5)) if not loot_names.is_empty() else ScreenWords.w("codex.entry.none"))})
		if not tells.is_empty():
			field_notes += ScreenWords.w("codex.entry.field_tells", {"tells": tells[0]})

		var tags: Array[String] = ["bestiary", family, archetype, ("nocturnal" if night_only else "day_active")]
		for h: String in habs:
			tags.append(h)

		_register_entry({
			"id": "bestiary:%s" % mid,
			"slug": mid,
			"chapter": CHAPTER_WILDLIFE,
			"kind": "bestiary",
			"title": title,
			"subtitle": ScreenWords.w("codex.entry.bestiary", {"titleize_slug": _titleize_slug(family), "rhythm": rhythm}),
			"rollout": "M8",
			"group": family,
			"dark": dread >= 0.65,
			"summary": blurb,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.unconfirmed_bestiary_rumour", {"family": family}),
			"tags": tags,
			"badge_primary": _titleize_slug(family),
			"badge_secondary": rhythm,
			"accent_hex": "#7b3a2e" if dread < 0.65 else "#5b2434",
			"meta": {
				"archetype": archetype,
				"family": family,
				"night_only": night_only,
				"habitats": habs,
				"lairs": lairs_arr,
				"loot": loot_names,
				"dread_bps": int(round(dread * 10000.0)),
			},
		})

	# 3C. Monster Lairs (`data/monsters/lairs.json` + fantasy theme names)
	var lair_doc: Variant = _read_json_abs(data_dir, "monsters/lairs.json")
	var lair_theme_doc: Variant = _read_json_abs(data_dir, ThemeData.resolve_rel("monsters/lairs.json", data_dir))
	var lair_classes: Dictionary = (lair_doc as Dictionary).get("classes", {}) if (lair_doc is Dictionary) else {}
	var lair_map: Dictionary = (lair_doc as Dictionary).get("lairs", {}) if (lair_doc is Dictionary) else {}
	var lair_theme: Dictionary = (lair_theme_doc as Dictionary).get("lairs", {}) if (lair_theme_doc is Dictionary) else {}
	var lair_ids := _sorted_str_keys(lair_map)

	for lid: String in lair_ids:
		var lrow: Dictionary = lair_map[lid]
		var lth: Dictionary = lair_theme.get(lid, {}) if lair_theme.get(lid) is Dictionary else {}
		var lclass := String(lrow.get("class", "den"))
		var cmeta: Dictionary = lair_classes.get(lclass, {}) if lair_classes.get(lclass) is Dictionary else {}
		var title := String(lth.get("name", _titleize_slug(lid)))
		var cap := int(lrow.get("capacity", 10))
		var raid_km := float(lrow.get("raid_radius_km", 6.0))
		var notes := String(lrow.get("notes", String(cmeta.get("doc", ScreenWords.w("codex.entry.a_monster_lair_of_class", {"lclass": lclass})))))
		var is_dark := bool(lrow.get("poi_dark", false)) or (lclass in ["burial", "dread", "haunt"])
		var cleared := String(lrow.get("on_cleared", "ruin_then_recolonise"))

		var field_notes := ScreenWords.w("codex.entry.lair_class_capacity_raid_radius", {"notes": notes, "titleize_slug": _titleize_slug(lclass), "cap": cap, "raid_km": "%.1f" % [raid_km], "titleize_slug2": _titleize_slug(cleared)})

		_register_entry({
			"id": "lair:%s" % lid,
			"slug": lid,
			"chapter": CHAPTER_WILDLIFE,
			"kind": "lair",
			"title": title,
			"subtitle": ScreenWords.w("codex.entry.lair_raid_km", {"titleize_slug": _titleize_slug(lclass), "raid_km": "%.0f" % [raid_km]}),
			"rollout": "M8",
			"group": lclass,
			"dark": is_dark,
			"summary": notes,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.rumoured_lair_scout_its_outer", {"lclass": lclass}),
			"tags": ["lair", lclass, cleared],
			"badge_primary": ScreenWords.w("codex.entry.lair") + _titleize_slug(lclass),
			"badge_secondary": ScreenWords.w("codex.entry.cap", {"cap": cap}),
			"accent_hex": "#6a342a",
			"meta": {
				"lair_class": lclass,
				"capacity": cap,
				"raid_radius_km_tenths": int(round(raid_km * 10.0)),
				"on_cleared": cleared,
				"builder": String(lrow.get("builder", "")),
			},
		})

	_chapter_stats["fauna_species_count"] = fauna_ids.size()
	_chapter_stats["monster_species_count"] = monster_ids.size()
	_chapter_stats["lair_count"] = lair_ids.size()
	_chapter_stats["wildlife_total"] = fauna_ids.size() + monster_ids.size() + lair_ids.size()


# ---- Chapter 4: Sovereign Heraldry & Realms (Live C++ Chronicle + HeraldryGenerator) ----

func _index_heraldry(chronicle: Object, data_dir: String, atlas: FactionTerritoryAtlas = null) -> void:
	_chronicle_meta.clear()
	var realm_count := 0

	if chronicle != null and chronicle.has_method(&"get_realms"):
		var wseed := int(chronicle.call(&"get_seed")) if chronicle.has_method(&"get_seed") else world_seed
		var cyear := int(chronicle.call(&"get_year")) if chronicle.has_method(&"get_year") else 0
		var ctick := int(chronicle.call(&"get_tick")) if chronicle.has_method(&"get_tick") else 0
		var cdate := String(chronicle.call(&"get_date")).strip_edges() if chronicle.has_method(&"get_date") else (ScreenWords.w("codex.entry.year", {"cyear": cyear}))
		var chash := String(chronicle.call(&"state_hash")) if chronicle.has_method(&"state_hash") else ""

		# Sync live FactionTerritoryAtlas when available for exact town counts, territory cells & arms parity
		var live_atlas: FactionTerritoryAtlas = atlas
		if live_atlas == null:
			live_atlas = FactionTerritoryAtlas.new()
			live_atlas.sync_from_chronicle(chronicle, data_dir)

		# Count settlements & capital names per faction directly from live Chronicle settlements
		var town_counts: Dictionary = {}
		var town_names: Dictionary = {}
		var setl_by_id: Dictionary = {}
		if chronicle.has_method(&"get_settlements"):
			var raw_s: Variant = chronicle.call(&"get_settlements")
			if raw_s is Array:
				for sv in (raw_s as Array):
					if sv is Dictionary and (sv as Dictionary).has("id"):
						var sd: Dictionary = sv
						var sid := int(sd["id"])
						var sname := String(sd.get("name", ScreenWords.w("codex.entry.town", {"sid": int((sid & 0xFFFF))})))
						setl_by_id[sid] = sname
						var oid := int(sd.get("owner", 0))
						if oid != 0:
							town_counts[oid] = int(town_counts.get(oid, 0)) + 1
							if not town_names.has(oid):
								town_names[oid] = []
							(town_names[oid] as Array).append(sname)

		var raw_realms: Variant = chronicle.call(&"get_realms")
		var realms_arr: Array[Dictionary] = []
		if raw_realms is Array:
			for rv in (raw_realms as Array):
				if rv is Dictionary and (rv as Dictionary).has("id"):
					realms_arr.append(rv as Dictionary)

		# Deterministic ranking: alive & landed first, then descending town count, descending pop, ascending id
		realms_arr.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var aid := int(a["id"])
			var bid := int(b["id"])
			var ta := int(town_counts.get(aid, int(a.get("settlements", 0))))
			var tb := int(town_counts.get(bid, int(b.get("settlements", 0))))
			var al_a := 1 if (bool(a.get("alive", true)) and ta > 0) else 0
			var al_b := 1 if (bool(b.get("alive", true)) and tb > 0) else 0
			if al_a != al_b:
				return al_a > al_b
			if ta != tb:
				return ta > tb
			var pa := int(a.get("population", 0))
			var pb := int(b.get("population", 0))
			if pa != pb:
				return pa > pb
			return aid < bid
		)

		for r: Dictionary in realms_arr:
			var fid := int(r["id"])
			var fname_raw := String(r.get("name", ScreenWords.w("codex.entry.realm", {"fid": int((fid & 0xFFFF))}))).strip_edges()
			var fname := fname_raw.substr(0, 1).to_upper() + fname_raw.substr(1) if fname_raw.length() > 0 else ScreenWords.w("codex.entry.realm_2")
			var cap_id := int(r.get("capital", 0))
			var cap_name := String(setl_by_id.get(cap_id, ScreenWords.w("codex.entry.seat_unclaimed")))
			var tcount := int(town_counts.get(fid, int(r.get("settlements", 0))))
			var pop := int(r.get("population", 0))
			var wars := int(r.get("wars", 0))
			var alive := bool(r.get("alive", true))
			var leader := String(r.get("leader_name", "")).strip_edges()

			var cid := ""
			if live_atlas != null and live_atlas.factions.has(fid):
				cid = String((live_atlas.factions[fid] as Dictionary).get("culture_id", ""))
			if cid == "" and cap_id != 0 and chronicle.has_method(&"get_site_descriptor"):
				var sdesc: Variant = chronicle.call(&"get_site_descriptor", cap_id)
				if sdesc is Dictionary and (sdesc as Dictionary).has("culture"):
					cid = HeraldryGenerator.culture_id_from_index(int((sdesc as Dictionary)["culture"]), data_dir)

			var arms: Dictionary
			if live_atlas != null and live_atlas.faction_arms.has(fid):
				arms = (live_atlas.faction_arms[fid] as Dictionary).duplicate(true)
			else:
				arms = HeraldryGenerator.generate_for_faction(r, wseed, cid, {"data_dir": data_dir})

			var shield_img := HeraldryGenerator.render_shield_image(arms, HeraldryGenerator.SHIELD_W, HeraldryGenerator.SHIELD_H)
			var shield_sha := HeraldryGenerator.image_sha256(shield_img)
			var eid := "heraldry:realm_%d" % fid
			_shield_image_cache[eid] = shield_img

			var div := String(arms.get("division", "plain"))
			var chg := String(arms.get("charge", "lion"))
			var blazon := String(arms.get("blazon", ""))
			var f1 := String(arms.get("field_primary", "azure"))
			var tspec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["azure"])
			var cells := int(live_atlas.faction_cell_counts.get(fid, 0)) if live_atlas != null else 0
			var borders := int(live_atlas.faction_border_counts.get(fid, 0)) if live_atlas != null else 0
			var towns_list: Array = town_names.get(fid, [])
			towns_list.sort()

			var status_str := (ScreenWords.w("codex.entry.at_war", {"wars": wars})) if wars > 0 else (ScreenWords.w("codex.entry.sovereign") if alive else ScreenWords.w("codex.entry.fallen"))
			var summary := ScreenWords.w("codex.entry.blazon_souls", {"blazon": blazon, "tcount": tcount, "tcount2": ("town" if tcount == 1 else "towns"), "pop": pop, "status_str": status_str})
			var field_notes := ScreenWords.w("codex.entry.official_blazon_division_charge", {"blazon": blazon, "titleize_slug": _titleize_slug(div), "titleize_slug2": _titleize_slug(chg), "culture_id": _titleize_slug(String(arms.get("culture_id", "hearthfolk"))), "rule_of_tincture_ok": (ScreenWords.w("codex.entry.verified") if bool(arms.get("rule_of_tincture_ok", false)) else ScreenWords.w("codex.entry.flagged")), "cap_name": cap_name, "leader": (leader if leader != "" else ScreenWords.w("codex.entry.council_regency")), "tcount": tcount, "join": (", ".join(towns_list.slice(0, 6)) if not towns_list.is_empty() else ScreenWords.w("codex.entry.unlanded")), "pop": pop, "wars": wars, "cells": cells, "borders": borders})

			# Worldgen v2 (docs/prod/worldgen/RECORDS.md section 3): how the realm is ruled, when it was founded, its story.
			var gov := String(r.get("government", ""))
			var story := String(r.get("story", "")).strip_edges()
			if gov != "" and r.has("founded_year"):
				var fy := int(r["founded_year"])
				field_notes += ScreenWords.w("codex.entry.government_founded", {"titleize_slug": _titleize_slug(gov), "fy": ("year %d" % fy) if fy >= 0 else (ScreenWords.w("codex.entry.years_before_the_chronicle", {"n": -fy}))})
			if story != "":
				field_notes += "\n\n" + story
			var aliases: Array[String] = ["realm_%d" % fid]
			var name_slug := _slugify(fname)
			if name_slug != "":
				aliases.append(name_slug)

			_register_entry({
				"id": eid,
				"slug": "realm_%d" % fid,
				"aliases": aliases,
				"chapter": CHAPTER_HERALDRY,
				"kind": "sovereign_realm",
				"title": fname,
				"subtitle": "%s · %d %s · %s" % [_titleize_slug(String(arms.get("culture_id", "hearthfolk"))), tcount, (ScreenWords.w("codex.entry.town_2") if tcount == 1 else ScreenWords.w("codex.entry.towns")), status_str],
				"rollout": ScreenWords.w("codex.entry.live"),
				"group": String(arms.get("culture_id", "hearthfolk")),
				"dark": not alive,
				"summary": summary,
				"field_notes": field_notes,
				"fog_hint": ScreenWords.w("codex.entry.unrecorded_sovereign_banner"),
				"tags": ["heraldry", "realm", div, chg, f1, String(arms.get("culture_id", ""))],
				"badge_primary": _titleize_slug(div),
				"badge_secondary": _titleize_slug(chg),
				"accent_hex": String(tspec.get("hex", "#7f2424")),
				"arms": arms,
				"shield_sha256": shield_sha,
				"meta": {
					"faction_id": fid,
					"blazon": blazon,
					"division": div,
					"charge": chg,
					"field_primary": f1,
					"field_secondary": String(arms.get("field_secondary", f1)),
					"charge_tincture": String(arms.get("charge_tincture", "or")),
					"culture_id": String(arms.get("culture_id", "")),
					"town_count": tcount,
					"population": pop,
					"wars": wars,
					"alive": alive,
					"capital_name": cap_name,
					"leader_name": leader,
					"government": gov,
					"founded_year": int(r.get("founded_year", 0)),
					"heraldry_seed": int(r.get("heraldry_seed", 0)),
					"story": story,
					"territory_cells": cells,
					"border_cells": borders,
					"rule_of_tincture_ok": bool(arms.get("rule_of_tincture_ok", false)),
					"shield_sha256": shield_sha,
				},
			})
			realm_count += 1

		_chronicle_meta = {
			"bound": true,
			"seed": wseed,
			"year": cyear,
			"tick": ctick,
			"date": cdate,
			"state_hash": chash,
			"realm_count": realm_count,
		}
	else:
		# Deterministic fallback when no live Chronicle is attached yet: index all 11 cultural heraldic archetypes
		var hcat := HeraldryGenerator.read_heraldry_catalog(data_dir)
		var corder: Array = hcat.get("culture_order", [])
		for ci in corder.size():
			var cid := String(corder[ci])
			var arms := HeraldryGenerator.generate_arms(world_seed, 4000 + ci, cid, {
				"data_dir": data_dir,
				"entity_kind": "culture_archetype",
				"entity_name": ScreenWords.w("codex.entry.banner", {"titleize_slug": _titleize_slug(cid)}),
			})
			var shield_img := HeraldryGenerator.render_shield_image(arms, HeraldryGenerator.SHIELD_W, HeraldryGenerator.SHIELD_H)
			var shield_sha := HeraldryGenerator.image_sha256(shield_img)
			var eid := "heraldry:culture_%s" % cid
			_shield_image_cache[eid] = shield_img
			var blazon := String(arms.get("blazon", ""))
			var f1 := String(arms.get("field_primary", "azure"))
			var tspec: Dictionary = HeraldryGenerator.TINCTURE_SPEC.get(f1, HeraldryGenerator.TINCTURE_SPEC["azure"])

			_register_entry({
				"id": eid,
				"slug": "culture_%s" % cid,
				"chapter": CHAPTER_HERALDRY,
				"kind": "culture_archetype",
				"title": ScreenWords.w("codex.entry.heraldic_tradition", {"titleize_slug": _titleize_slug(cid)}),
				"subtitle": "%s · %s" % [_titleize_slug(String(arms["division"])), _titleize_slug(String(arms["charge"]))],
				"rollout": "M8",
				"group": cid,
				"dark": cid == "goblin_warren",
				"summary": ScreenWords.w("codex.entry.exemplar_blazon", {"blazon": blazon}),
				"field_notes": ScreenWords.w("codex.entry.exemplar_blazon_bind_a_live", {"blazon": blazon}),
				"fog_hint": ScreenWords.w("codex.entry.cultural_armorial_tradition"),
				"tags": ["heraldry", "culture", cid, String(arms["division"]), String(arms["charge"])],
				"badge_primary": _titleize_slug(String(arms["division"])),
				"badge_secondary": _titleize_slug(String(arms["charge"])),
				"accent_hex": String(tspec.get("hex", "#7f2424")),
				"arms": arms,
				"shield_sha256": shield_sha,
				"meta": {
					"faction_id": 0,
					"blazon": blazon,
					"division": String(arms["division"]),
					"charge": String(arms["charge"]),
					"culture_id": cid,
					"town_count": 0,
					"rule_of_tincture_ok": bool(arms.get("rule_of_tincture_ok", false)),
					"shield_sha256": shield_sha,
				},
			})
			realm_count += 1
		_chronicle_meta = {"bound": false, "realm_count": realm_count}

	_chapter_stats["heraldry_realms_count"] = realm_count
	_chapter_stats["heraldry_chronicle_bound"] = bool(_chronicle_meta.get("bound", false))


# ---- Chapter 5: Arcana & Alchemy (Live M9SpellComposer + M9AlchemyForge) ----

func _index_arcana_and_alchemy(data_dir: String) -> void:
	var composer := M9SpellComposer.new(world_seed)
	var forge := M9AlchemyForge.new(null, null, world_seed)
	var reag_theme_raw: Variant = _read_json_abs(data_dir, ThemeData.resolve_rel("magic/reagents.json", data_dir))
	var reag_nouns: Dictionary = (reag_theme_raw as Dictionary).get("reagents", {}) if (reag_theme_raw is Dictionary) else {}
	var spell_theme_raw: Variant = _read_json_abs(data_dir, ThemeData.resolve_rel("magic/spells.json", data_dir))
	var spell_themes: Dictionary = (spell_theme_raw as Dictionary).get("spells", {}) if (spell_theme_raw is Dictionary) else {}

	# 5A. 7 Canonical M9 Magic Schools
	var school_ids := composer.m9_school_ids()
	for sid: String in school_ids:
		var srow: Dictionary = composer.substances.get(sid, {})
		var sth: Dictionary = composer.theme_schools.get(sid, {}) if composer.theme_schools.get(sid) is Dictionary else {}
		var school_name := String(sth.get("school", _titleize_slug(sid)))
		var subst_name := String(sth.get("substance", _titleize_slug(sid)))
		var pract := String(sth.get("practitioner", "caster"))
		var legal := String(srow.get("legality_base", "utility"))
		var cost := int(srow.get("base_cost", 6))
		var verb := String(srow.get("verb", "shape"))
		var prop := String(srow.get("property", sid))
		var does_txt := String(srow.get("does", ""))
		var glyph := String(sth.get("glyph", ScreenWords.w("codex.entry.arcane_sigil")))
		var cols: Array = sth.get("colour", []) if sth.get("colour") is Array else []
		var swatch := String(cols[0]) if not cols.is_empty() else "#4a3b82"

		# Find paired reagents & sample catalogue spells
		var paired_reag: Array[String] = []
		for rtag: String in _sorted_str_keys(composer.reagents):
			var rr: Dictionary = composer.reagents[rtag]
			var subs_arr: Array = rr.get("substances", [])
			if sid in subs_arr or "*" in subs_arr:
				paired_reag.append(rtag)
		var sample_spells: Array[String] = []
		for spid: String in _sorted_str_keys(composer.catalogue_spells):
			var sp_r: Dictionary = composer.catalogue_spells[spid]
			if String(sp_r.get("substance", "")) == sid:
				var st_d: Dictionary = spell_themes.get(spid, {}) if spell_themes.get(spid) is Dictionary else {}
				sample_spells.append(String(st_d.get("name", _titleize_slug(spid))))
				if sample_spells.size() >= 5:
					break

		var field_notes := ScreenWords.w("codex.entry.substance_verb_practitioner", {"does_txt": does_txt, "subst_name": subst_name, "prop": prop, "titleize_slug": _titleize_slug(verb), "titleize_slug2": _titleize_slug(pract), "cost": cost, "titleize_slug3": _titleize_slug(legal), "glyph": glyph, "join": (", ".join(paired_reag) if not paired_reag.is_empty() else ScreenWords.w("codex.entry.none")), "join2": (", ".join(sample_spells) if not sample_spells.is_empty() else ScreenWords.w("codex.entry.composed_live"))})

		_register_entry({
			"id": "arcana:school_%s" % sid,
			"slug": "school_%s" % sid,
			"aliases": [sid, school_name.to_lower()],
			"chapter": CHAPTER_ARCANA,
			"kind": "school",
			"title": "%s (%s)" % [school_name, subst_name],
			"subtitle": ScreenWords.w("codex.entry.magic_school_legality", {"titleize_slug": _titleize_slug(prop), "titleize_slug2": _titleize_slug(legal)}),
			"rollout": "M9",
			"group": "school",
			"dark": sid == "rot",
			"summary": does_txt,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.unstudied_arcane_school_witness"),
			"tags": ["arcana", "school", sid, school_name.to_lower(), legal, "M9"],
			"badge_primary": ScreenWords.w("codex.entry.school") + school_name,
			"badge_secondary": _titleize_slug(legal),
			"accent_hex": swatch,
			"meta": {
				"school_id": sid,
				"school_name": school_name,
				"substance": subst_name,
				"practitioner": pract,
				"legality_base": legal,
				"base_cost": cost,
				"paired_reagents": paired_reag,
				"sample_spells": sample_spells,
				"swatch_hex": swatch,
			},
		})

	# 5B. 7 Canonical M9 Spell Forms
	var form_count := 0
	for fid: String in M9SpellComposer.M9_FORMS:
		if not composer.forms.has(fid):
			continue
		form_count += 1
		var frow: Dictionary = composer.forms[fid]
		var fth: Dictionary = composer.theme_forms.get(fid, {}) if composer.theme_forms.get(fid) is Dictionary else {}
		var fname := String(fth.get("name", _titleize_slug(fid)))
		var glyph := String(fth.get("glyph", ScreenWords.w("codex.entry.form_sigil")))
		var fverb := String(fth.get("verb", "cast"))
		var cmult := float(frow.get("cost_mult", 1.0))
		var rng_m := float(frow.get("range_m", 0.0))
		var rad := int(frow.get("radius_cells", 0))
		var shape := String(frow.get("shape", ""))
		var witness := int(frow.get("witness_radius_m", 15))
		var doc := String(frow.get("doc", ""))

		var field_notes := ScreenWords.w("codex.entry.form_geometry_range_m_cost", {"doc": doc, "shape": shape, "rng_m": "%.1f" % [rng_m], "cmult": "%.1f" % [cmult], "witness": witness, "titleize_slug": _titleize_slug(fverb), "glyph": glyph})

		_register_entry({
			"id": "arcana:form_%s" % fid,
			"slug": "form_%s" % fid,
			"aliases": [fid],
			"chapter": CHAPTER_ARCANA,
			"kind": "form",
			"title": ScreenWords.w("codex.entry.form", {"fname": fname, "titleize_slug": _titleize_slug(fid)}),
			"subtitle": ScreenWords.w("codex.entry.spell_form_range_m_x_will", {"rng_m": "%.0f" % [rng_m], "cmult": "%.1f" % [cmult]}),
			"rollout": "M9",
			"group": "form",
			"dark": false,
			"summary": doc,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.uncharted_spell_geometry"),
			"tags": ["arcana", "form", fid, fname.to_lower(), "M9"],
			"badge_primary": ScreenWords.w("codex.entry.form_2") + fname,
			"badge_secondary": ScreenWords.w("codex.entry.x_will", {"cmult": "%.1f" % [cmult]}),
			"accent_hex": "#3b5682",
			"meta": {
				"form_id": fid,
				"form_name": fname,
				"cost_mult_tenths": int(round(cmult * 10.0)),
				"range_m_tenths": int(round(rng_m * 10.0)),
				"radius_cells": rad,
				"witness_radius_m": witness,
				"shape": shape,
			},
		})

	# 5C. Canonical Arcane Reagents & Substance Pairings
	var reag_keys := _sorted_str_keys(composer.reagents)
	for rtag: String in reag_keys:
		var rrow: Dictionary = composer.reagents[rtag]
		var subs: Array[String] = []
		for sv in (rrow.get("substances", []) as Array):
			subs.append(String(sv))
		var nouns: Array[String] = []
		for nv in (reag_nouns.get(rtag, []) as Array):
			nouns.append(String(nv))
		var srcs: Array[String] = []
		for sr_v in (rrow.get("sources", []) as Array):
			srcs.append(String(sr_v))
		var mult := float(rrow.get("intensity_mult", 1.0))
		var extra := String(rrow.get("extra", ""))
		var title := _titleize_slug(rtag.trim_prefix("reagent.")) + ScreenWords.w("codex.entry.reagent")
		var field_notes := ScreenWords.w("codex.entry.paired_schools_intensity", {"extra": extra, "join": ", ".join(subs), "mult": "%.1f" % [mult], "join2": (", ".join(nouns) if not nouns.is_empty() else rtag), "join3": (", ".join(srcs) if not srcs.is_empty() else ScreenWords.w("codex.entry.wild_forage"))})

		_register_entry({
			"id": "arcana:reagent_%s" % _slugify(rtag),
			"slug": _slugify(rtag),
			"aliases": [rtag],
			"chapter": CHAPTER_ARCANA,
			"kind": "reagent",
			"title": title,
			"subtitle": ScreenWords.w("codex.entry.reagent_x_intensity", {"join": ", ".join(subs), "mult": "%.1f" % [mult]}),
			"rollout": "M9",
			"group": "reagent",
			"dark": rtag == "reagent.grave",
			"summary": extra,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.uncatalogued_arcane_reagent"),
			"tags": ["arcana", "reagent", rtag, "M9"] + subs,
			"badge_primary": ScreenWords.w("codex.entry.reagent_2"),
			"badge_secondary": "%.1fx" % mult,
			"accent_hex": "#6a4c93",
			"meta": {
				"reagent_tag": rtag,
				"substances": subs,
				"intensity_mult_tenths": int(round(mult * 10.0)),
				"nouns": nouns,
				"sources": srcs,
			},
		})

	# 5D. M9 Alchemy Formulas (Brew Archetypes backed by live CraftingData processes & bases)
	var arch_keys := _sorted_str_keys(M9AlchemyForge.BREW_ARCHETYPES)
	for akey: String in arch_keys:
		var arch: Dictionary = M9AlchemyForge.BREW_ARCHETYPES[akey]
		var proc_id := String(arch["process"])
		var base_id := String(arch["default_base"])
		var delivery := String(arch["delivery"])
		var prow: Dictionary = forge.craft_data.alchemy_processes.get(proc_id, {})
		var brow: Dictionary = forge.craft_data.alchemy_bases.get(base_id, {})
		var hc: Array = prow.get("heat_c", [60, 100])
		var lo_c := int(hc[0]) if hc.size() >= 2 else 60
		var hi_c := int(hc[1]) if hc.size() >= 2 else 100
		var hazard := String(prow.get("hazard", ScreenWords.w("codex.entry.standard_workshop_ventilation")))
		var base_note := String(brow.get("notes", ""))
		var summary := ScreenWords.w("codex.entry.alchemical_via_to_on_for", {"titleize_slug": _titleize_slug(akey), "titleize_slug2": _titleize_slug(proc_id), "heat_words": _heat_words(lo_c), "heat_words2": _heat_words(hi_c), "titleize_slug3": _titleize_slug(base_id), "delivery": delivery})
		var field_notes := ScreenWords.w("codex.entry.extraction_concentration_base", {"summary": summary, "extract": "%.2f" % [float(prow.get("extract", 0.5))], "concentrate": "%.2f" % [float(prow.get("concentrate", 1.0))], "base_note": (base_note if base_note != "" else ScreenWords.w("codex.entry.standard_solvent")), "hazard": hazard})

		_register_entry({
			"id": "arcana:formula_%s" % akey,
			"slug": "formula_%s" % akey,
			"aliases": ["alchemy_" + akey],
			"chapter": CHAPTER_ARCANA,
			"kind": "alchemy_formula",
			"title": ScreenWords.w("codex.entry.alchemical", {"titleize_slug": _titleize_slug(akey)}),
			"subtitle": ScreenWords.w("codex.entry.alchemy_formula_to", {"titleize_slug": _titleize_slug(delivery), "heat_words": _heat_words(lo_c), "heat_words2": _heat_words(hi_c)}),
			"rollout": "M9",
			"group": "alchemy",
			"dark": false,
			"summary": summary,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.unbrewed_alchemical_formula"),
			"tags": ["arcana", "alchemy", akey, proc_id, base_id, delivery, "M9"],
			"badge_primary": ScreenWords.w("codex.entry.alchemy"),
			"badge_secondary": _titleize_slug(delivery),
			"accent_hex": "#2e786c",
			"meta": {
				"archetype": akey,
				"process": proc_id,
				"default_base": base_id,
				"delivery": delivery,
				"heat_lo_c": lo_c,
				"heat_hi_c": hi_c,
			},
		})

	# 5E. Exotic Forges (M9AlchemyForge.EXOTIC_FORGE_PRESETS + live CraftingData heat_sources)
	var forge_keys := _sorted_str_keys(M9AlchemyForge.EXOTIC_FORGE_PRESETS)
	for fkey: String in forge_keys:
		var frow: Dictionary = M9AlchemyForge.EXOTIC_FORGE_PRESETS[fkey]
		var hs_id := String(frow.get("heat_source", ""))
		var hs_row: Dictionary = forge.craft_data.heat_sources.get(hs_id, {})
		var peak_c := int(hs_row.get("max_c", hs_row.get("temp_c", 1200)))
		var min_sk := int(frow.get("min_skill", 30))
		var site_tag := String(frow.get("requires_site_tag", ""))
		var label := String(frow.get("label", _titleize_slug(fkey)))
		var summary := ScreenWords.w("codex.entry.exotic_forge_hearth_requires", {"hs_id": hs_id.trim_prefix("hs.").replace("_", " "), "heat_words": _heat_words(peak_c), "titleize_slug": _titleize_slug(site_tag), "min_sk": min_sk})
		var field_notes := ScreenWords.w("codex.entry.station_heat_source_site", {"summary": summary, "station": String(frow.get("station", "")), "hs_id": hs_id, "titleize_slug": _titleize_slug(site_tag), "min_sk": min_sk})

		_register_entry({
			"id": "arcana:forge_%s" % fkey,
			"slug": "forge_%s" % fkey,
			"aliases": [fkey],
			"chapter": CHAPTER_ARCANA,
			"kind": "exotic_forge",
			"title": label,
			"subtitle": ScreenWords.w("codex.entry.exotic_forge_skill", {"heat_words": _heat_words(peak_c), "min_sk": min_sk}),
			"rollout": "M9",
			"group": "exotic_forge",
			"dark": false,
			"summary": summary,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.rumoured_exotic_hearth_discover"),
			"tags": ["arcana", "alchemy", "forge", fkey, hs_id, site_tag, "M9"],
			"badge_primary": ScreenWords.w("codex.entry.exotic_forge"),
			"badge_secondary": _heat_words(peak_c).capitalize(),
			"accent_hex": "#b04c24",
			"meta": {
				"forge_key": fkey,
				"heat_source": hs_id,
				"peak_c": peak_c,
				"min_skill": min_sk,
				"requires_site_tag": site_tag,
			},
		})

	_chapter_stats["magic_schools_count"] = school_ids.size()
	_chapter_stats["magic_forms_count"] = form_count
	_chapter_stats["reagents_count"] = reag_keys.size()
	_chapter_stats["alchemy_formulas_count"] = arch_keys.size()
	_chapter_stats["exotic_forges_count"] = forge_keys.size()
	_chapter_stats["arcana_total"] = school_ids.size() + form_count + reag_keys.size() + arch_keys.size() + forge_keys.size()


# ---- Chapter 6: Landmarks & POIs (88 POIs live from PoiRegistry + 5 Backlog POIs) ----

func _index_landmarks_and_pois(biome_poi_map: Dictionary, _data_dir: String) -> void:
	var poi_reg := PoiRegistry.new(world_seed, current_tick, true)
	var sorted_pids: Array[String] = []
	for pid_v in poi_reg.catalogue.keys():
		sorted_pids.append(String(pid_v))
	sorted_pids.sort()

	var backlog_count := 0
	var dark_poi_count := 0

	for pid: String in sorted_pids:
		var sn := StringName(pid)
		var row: Dictionary = poi_reg.catalogue[sn]
		var is_backlog := sn in BacklogPoisBuilder.ALL_POIS
		var is_dark := bool(row.get("dark", false))
		if is_backlog:
			backlog_count += 1
		if is_dark:
			dark_poi_count += 1

		var title := String(row.get("name", _titleize_slug(pid)))
		var builder := String(row.get("builder", ""))
		var placement := String(row.get("placement", "wild"))
		var spacing := float(row.get("min_spacing_km", 1.0))
		var doc := String(row.get("doc", ScreenWords.w("codex.entry.notable_point_of_interest")))
		var sits: Array[String] = []
		for sv in (row.get("situations", []) as Array):
			sits.append(String(sv))
		var ptags: Array[String] = []
		for tv in (row.get("tags", []) as Array):
			ptags.append(String(tv))
		var biomes: Array[String] = []
		for bv in (biome_poi_map.get(pid, []) as Array):
			biomes.append(String(bv))
		biomes.sort()

		var rollout := "M8_BACKLOG" if is_backlog else ScreenWords.w("codex.entry.catalog")
		var lot_str := ""
		if is_backlog and BacklogPoisBuilder.LOT_SIZES.has(sn):
			var ls: Vector3i = BacklogPoisBuilder.LOT_SIZES[sn]
			lot_str = ScreenWords.w("codex.entry.voxel_lot", {"x": int(ls.x), "y": int(ls.y), "z": int(ls.z)})

		var biomes_disp: Array[String] = []
		for b: String in biomes:
			biomes_disp.append(_titleize_slug(b))
		var field_notes := ScreenWords.w("codex.entry.placement_min_spacing_km", {"doc": doc, "titleize_slug": _titleize_slug(placement), "spacing": "%.1f" % [spacing], "builder": builder, "lot_str": lot_str, "join": (", ".join(biomes_disp.slice(0, 8)) if not biomes_disp.is_empty() else ScreenWords.w("codex.entry.regional")), "join2": (", ".join(sits) if not sits.is_empty() else ScreenWords.w("codex.entry.none"))})

		var tags: Array[String] = ["poi", "landmark", placement]
		tags.append_array(ptags)
		tags.append_array(biomes)
		if is_backlog:
			tags.append("backlog_poi")
		if is_dark:
			tags.append("dark")

		_register_entry({
			"id": "poi:%s" % pid,
			"slug": pid,
			"chapter": CHAPTER_LANDMARKS,
			"kind": "backlog_poi" if is_backlog else "poi",
			"title": title,
			"subtitle": ScreenWords.w("codex.entry.km_spacing", {"is_backlog": (ScreenWords.w("codex.entry.voxel_poi") if is_backlog else ScreenWords.w("codex.entry.landmark")), "titleize_slug": _titleize_slug(placement), "spacing": "%.1f" % [spacing]}),
			"rollout": rollout,
			"group": placement,
			"dark": is_dark,
			"summary": doc,
			"field_notes": field_notes,
			"fog_hint": ScreenWords.w("codex.entry.uncharted_landmark_travel_off", {"titleize_slug": _titleize_slug(placement)}),
			"tags": tags,
			"badge_primary": ScreenWords.w("codex.entry.backlog_poi") if is_backlog else ScreenWords.w("codex.entry.landmark"),
			"badge_secondary": ScreenWords.w("codex.entry.dark_site") if is_dark else _titleize_slug(placement),
			"accent_hex": "#722b2b" if is_dark else "#8a6827",
			"meta": {
				"poi_id": pid,
				"is_backlog_poi": is_backlog,
				"dark": is_dark,
				"builder": builder,
				"placement": placement,
				"min_spacing_km_tenths": int(round(spacing * 10.0)),
				"situations": sits,
				"biomes": biomes,
			},
		})

	_chapter_stats["pois_total"] = sorted_pids.size()
	_chapter_stats["backlog_pois_count"] = backlog_count
	_chapter_stats["dark_pois_count"] = dark_poi_count


# ==============================================================================
# Chapter 7: Institutions & Realms (38 Live Canonical Subsystem Entries)
# ==============================================================================

func _index_institutions() -> void:
	var guild_cnt := 0
	var college_cnt := 0
	var syndicate_cnt := 0
	var ore_cnt := 0
	var law_cnt := 0
	var road_cnt := 0
	var breed_cnt := 0

	# 7A. 6 Canonical Medieval Craft Guilds (CraftGuildSim.GUILD_CATALOG)
	for g_v in CraftGuildSim.GUILD_CATALOG:
		var g: Dictionary = g_v
		var slug := String(g.get("slug", "")).strip_edges().to_lower()
		if slug == "":
			continue
		guild_cnt += 1
		var gname := String(g.get("name", _titleize_slug(slug)))
		var prefix := String(g.get("hallmark_prefix", "GLD"))
		var good_lbl := String(g.get("base_good_label", ScreenWords.w("codex.entry.guild_wares")))
		var tuition := int(g.get("tuition_cp", 60))
		var dues := int(g.get("weekly_dues_cp", 20))
		var fine := int(g.get("tariff_fine_cp", 120))
		var cult := String(g.get("preferred_culture", "hearthfolk"))
		var tasks: Array = g.get("tasks", []) as Array
		var summary := ScreenWords.w("codex.entry.chartered_craft_brotherhood", {"titleize_slug": _titleize_slug(cult), "prefix": prefix, "good_lbl": good_lbl})
		var notes := ScreenWords.w("codex.entry.hallmark_assay_prefix_staple", {"prefix": prefix, "good_lbl": good_lbl, "base_good_unit_cp": VoiceWords.money(int(g.get("base_good_unit_cp", 25))), "money": VoiceWords.money(tuition), "money2": VoiceWords.money(dues), "money3": VoiceWords.money(fine), "join": ", ".join(tasks)})
		_register_entry({
			"id": "inst:guild_%s" % slug,
			"slug": "guild_%s" % slug,
			"aliases": [gname.to_lower(), prefix.to_lower()],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "guild",
			"title": gname,
			"subtitle": ScreenWords.w("codex.entry.craft_guild_hallmark", {"prefix": prefix, "titleize_slug": _titleize_slug(cult)}),
			"rollout": "W4",
			"group": "guild",
			"dark": false,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.chartered_craft_guild_visit_the"),
			"tags": ["institution", "guild", slug, prefix.to_lower(), cult],
			"badge_primary": ScreenWords.w("codex.entry.craft_guild"),
			"badge_secondary": ScreenWords.w("codex.entry.hallmark") + prefix,
			"accent_hex": "#8c4a27",
			"meta": {
				"category": ScreenWords.w("codex.entry.craft_guild"),
				"slug": slug,
				"hallmark_prefix": prefix,
				"staple_good": good_lbl,
				"tuition_cp": tuition,
				"weekly_dues_cp": dues,
				"tariff_fine_cp": fine,
				"preferred_culture": cult,
			},
		})

	# 7B. 4 Canonical Arcane Collegium Colleges (ArcaneAcademySim.COLLEGE_CATALOG)
	for ckey: String in ArcaneAcademySim.COLLEGE_ORDER:
		if not ArcaneAcademySim.COLLEGE_CATALOG.has(ckey):
			continue
		college_cnt += 1
		var c: Dictionary = ArcaneAcademySim.COLLEGE_CATALOG[ckey]
		var cname := String(c.get("name", _titleize_slug(ckey)))
		var spec := String(c.get("specialty", ScreenWords.w("codex.entry.arcane_discipline")))
		var motto := String(c.get("motto", ""))
		var sanctioned := bool(c.get("orthodox_sanctioned", true))
		var summary := ScreenWords.w("codex.entry.collegium_seat_devoted_to_motto", {"spec": spec, "motto": motto})
		var notes := ScreenWords.w("codex.entry.specialty_collegium_motto", {"spec": spec, "motto": motto, "sanctioned": (ScreenWords.w("codex.entry.orthodox_sanctioned") if sanctioned else ScreenWords.w("codex.entry.restricted_under_scrutiny")), "charge": _titleize_slug(String(c.get("charge", "star"))), "field_primary": _titleize_slug(String(c.get("field_primary", "azure"))), "field_secondary": _titleize_slug(String(c.get("field_secondary", "sable")))})
		_register_entry({
			"id": "inst:college_%s" % ckey,
			"slug": "college_%s" % ckey,
			"aliases": [cname.to_lower(), ckey],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "college",
			"title": cname,
			"subtitle": ScreenWords.w("codex.entry.arcane_college", {"spec": spec}),
			"rollout": "W4",
			"group": "college",
			"dark": not sanctioned,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.collegium_faculty_of_the_arcane"),
			"tags": ["institution", "college", "academy", ckey, "sanctioned" if sanctioned else "forbidden"],
			"badge_primary": ScreenWords.w("codex.entry.arcane_college_2"),
			"badge_secondary": ScreenWords.w("codex.entry.sanctioned") if sanctioned else ScreenWords.w("codex.entry.restricted"),
			"accent_hex": "#4a3b82" if sanctioned else "#5d234a",
			"meta": {
				"category": ScreenWords.w("codex.entry.arcane_college_2"),
				"college_key": ckey,
				"specialty": spec,
				"motto": motto,
				"orthodox_sanctioned": sanctioned,
				"diorama_id": String(c.get("diorama_id", "")),
			},
		})

	# 7C. 3 Canonical Underworld Syndicates (UnderworldHeistSim.SYNDICATE_SPECS)
	for sid: String in UnderworldHeistSim.SYNDICATE_ORDER:
		if not UnderworldHeistSim.SYNDICATE_SPECS.has(sid):
			continue
		syndicate_cnt += 1
		var s: Dictionary = UnderworldHeistSim.SYNDICATE_SPECS[sid]
		var sname := String(s.get("name", _titleize_slug(sid)))
		var spec := _titleize_slug(String(s.get("specialty", "contraband")))
		var cant := String(s.get("cant_mark", ScreenWords.w("codex.entry.chalk_mark")))
		var fence_pct := int(s.get("base_fence_cut_bp", 2000)) / 100
		var tithe_pct := float(int(s.get("tithe_rate_bp", 800))) / 100.0
		var summary := ScreenWords.w("codex.entry.clandestine_underworld", {"spec": spec, "cant": cant})
		var notes := ScreenWords.w("codex.entry.syndicate_specialty_thieves", {"spec": spec, "cant": cant, "fence_pct": fence_pct, "tithe_pct": "%.1f" % [tithe_pct], "masterwork_pick_cost": VoiceWords.money(int(s.get("masterwork_pick_cost_cp", 220))), "den_diorama": _titleize_slug(String(s.get("den_diorama", "cellar")))})
		_register_entry({
			"id": "inst:syndicate_%s" % sid,
			"slug": "syndicate_%s" % sid,
			"aliases": [sname.to_lower(), sid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "syndicate",
			"title": sname,
			"subtitle": ScreenWords.w("codex.entry.underworld_syndicate", {"spec": spec}),
			"rollout": "W4",
			"group": "syndicate",
			"dark": true,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.shadow_syndicate_operating"),
			"tags": ["institution", "syndicate", "underworld", sid, "dark"],
			"badge_primary": ScreenWords.w("codex.entry.syndicate"),
			"badge_secondary": ScreenWords.w("codex.entry.fence", {"fence_pct": fence_pct}),
			"accent_hex": "#4d2738",
			"meta": {
				"category": ScreenWords.w("codex.entry.underworld_syndicate_2"),
				"syndicate_id": sid,
				"specialty": spec,
				"cant_mark": cant,
				"fence_cut_pct": fence_pct,
				"tithe_pct_tenths": int(round(tithe_pct * 10.0)),
			},
		})

	# 7D. 7 Canonical Geological Ore Strata & Veins (MiningFoundrySim.ORE_SPECS)
	for oid: String in MiningFoundrySim.ORE_ORDER:
		if not MiningFoundrySim.ORE_SPECS.has(oid):
			continue
		ore_cnt += 1
		var o: Dictionary = MiningFoundrySim.ORE_SPECS[oid]
		var oname := String(o.get("name", _titleize_slug(oid)))
		var terrain := _titleize_slug(String(o.get("terrain", "hill")))
		var strat_id := String(o.get("preferred_stratum", "shallow_drift"))
		var strat_spec: Dictionary = MiningFoundrySim.STRATA_SPECS.get(strat_id, {}) as Dictionary
		var strat_lbl := String(strat_spec.get("label", _titleize_slug(strat_id)))
		var purity_pct := int(o.get("base_purity_bp", 7000)) / 100
		var val_cp := int(o.get("value_per_ton_cp", 40))
		var res_tons := int(o.get("base_reserve_tons", 40))
		var summary := ScreenWords.w("codex.entry.mineral_deposit_anchored_in", {"oname": oname, "terrain": terrain, "strat_lbl": strat_lbl, "purity_pct": purity_pct})
		var notes := ScreenWords.w("codex.entry.preferred_stratum_host_terrain", {"strat_lbl": strat_lbl, "terrain": terrain, "craft_material": String(o.get("craft_material", "")), "purity_pct": purity_pct, "res_tons": res_tons, "money": VoiceWords.money(val_cp), "methane_add_bp": int(int(o.get("methane_add_bp", 0)) / 100), "water_add_bp": int(int(o.get("water_add_bp", 0)) / 100)})
		_register_entry({
			"id": "inst:ore_%s" % oid,
			"slug": "ore_%s" % oid,
			"aliases": [oname.to_lower(), oid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "ore",
			"title": oname,
			"subtitle": ScreenWords.w("codex.entry.ore_stratum_a_ton", {"strat_lbl": strat_lbl, "money": VoiceWords.money(val_cp)}),
			"rollout": "W4",
			"group": "ore",
			"dark": strat_id == "deep_seam",
			"summary": summary,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.subsurface_mineral_vein"),
			"tags": ["institution", "ore", "mining", oid, strat_id, terrain.to_lower()],
			"badge_primary": ScreenWords.w("codex.entry.ore_stratum"),
			"badge_secondary": ScreenWords.w("codex.entry.purity", {"purity_pct": purity_pct}),
			"accent_hex": "#6a5c46" if oid != "silver_galena" else "#5c6d80",
			"meta": {
				"category": ScreenWords.w("codex.entry.geological_ore_stratum"),
				"ore_id": oid,
				"terrain": terrain,
				"stratum_label": strat_lbl,
				"purity_pct": purity_pct,
				"value_per_ton_cp": val_cp,
				"reserve_tons": res_tons,
			},
		})

	# 7E. 4 Canonical Medieval Inheritance Laws (NobleDynastySim.VALID_SUCCESSION_LAWS)
	const LAW_SUMMARIES := {
		"agnatic_primogeniture": "codex.entry.eldest_legitimate_son_inherits",
		"absolute_primogeniture": "codex.entry.eldest_legitimate_child",
		"elective_witan": "codex.entry.realm_magnates_and_witan",
		"gavelkind_partition": "codex.entry.sovereign_title_passes_to_the",
	}
	for lid: String in NobleDynastySim.VALID_SUCCESSION_LAWS:
		law_cnt += 1
		var llbl := String(NobleDynastySim.SUCCESSION_LAW_LABELS.get(lid, _titleize_slug(lid)))
		var lsum := ScreenWords.w(LAW_SUMMARIES.get(lid, ScreenWords.w("codex.entry.medieval_crown_succession")))
		var notes := ScreenWords.w("codex.entry.coronation_consecration", {"lsum": lsum, "consecration_legitim": int(NobleDynastySim.CONSECRATION_LEGITIMACY_BONUS_BP / 100), "homage_base_legitima": int(NobleDynastySim.HOMAGE_BASE_LEGITIMACY_BONUS_BP / 100), "contested_legitimacy": int(NobleDynastySim.CONTESTED_LEGITIMACY_CEILING_BP / 100)})
		_register_entry({
			"id": "inst:law_%s" % lid,
			"slug": "law_%s" % lid,
			"aliases": [llbl.to_lower(), lid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "law",
			"title": llbl,
			"subtitle": ScreenWords.w("codex.entry.succession_law_crown_fief"),
			"rollout": "W4",
			"group": "law",
			"dark": false,
			"summary": lsum,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.constitutional_realm_law_attend"),
			"tags": ["institution", "law", "dynasty", "succession", lid],
			"badge_primary": ScreenWords.w("codex.entry.inheritance_law"),
			"badge_secondary": ScreenWords.w("codex.entry.dynasty_charter"),
			"accent_hex": "#7f2424",
			"meta": {
				"category": ScreenWords.w("codex.entry.inheritance_law"),
				"law_id": lid,
				"law_label": llbl,
				"consecration_bonus_pct": NobleDynastySim.CONSECRATION_LEGITIMACY_BONUS_BP / 100,
				"contested_ceiling_pct": NobleDynastySim.CONTESTED_LEGITIMACY_CEILING_BP / 100,
			},
		})

	# 7F. 8 Canonical Road Encounter Archetypes (RoadEncounterDirector.ARCHETYPE_SPECS)
	for aid: String in RoadEncounterDirector.ARCHETYPE_ORDER:
		if not RoadEncounterDirector.ARCHETYPE_SPECS.has(aid):
			continue
		road_cnt += 1
		var a: Dictionary = RoadEncounterDirector.ARCHETYPE_SPECS[aid]
		var albl := String(a.get("label", _titleize_slug(aid)))
		var threat_pct := int(a.get("threat_bp", 2000)) / 100
		var bounty := int(a.get("clear_bounty_cp", 0))
		var toll := int(a.get("base_toll_cp", 0))
		var pin_t := String(a.get("carto_pin_type", "quest"))
		var apps: Array = a.get("approaches", []) as Array
		var summary := ScreenWords.w("codex.entry.wayfarer_highway_encounter", {"threat_pct": threat_pct, "titleize_slug": _titleize_slug(pin_t)})
		var notes := ScreenWords.w("codex.entry.threat_rating_clear_bounty_base", {"threat_pct": threat_pct, "money": VoiceWords.money(bounty), "money2": VoiceWords.money(toll), "titleize_slug": _titleize_slug(pin_t), "join": ", ".join(apps)})
		_register_entry({
			"id": "inst:road_%s" % aid,
			"slug": "road_%s" % aid,
			"aliases": [albl.to_lower(), aid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "road",
			"title": albl,
			"subtitle": ScreenWords.w("codex.entry.road_encounter_threat", {"threat_pct": threat_pct, "apps": apps.size()}),
			"rollout": "W4",
			"group": "road",
			"dark": aid == "blood_moon_revenant",
			"summary": summary,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.highway_encounter_along_inter"),
			"tags": ["institution", "road", "encounter", aid, pin_t],
			"badge_primary": ScreenWords.w("codex.entry.road_encounter"),
			"badge_secondary": ScreenWords.w("codex.entry.threat", {"threat_pct": threat_pct}),
			"accent_hex": "#7b3a2e" if threat_pct >= 45 else "#2f6b48",
			"meta": {
				"category": ScreenWords.w("codex.entry.road_encounter_archetype"),
				"archetype_id": aid,
				"threat_pct": threat_pct,
				"clear_bounty_cp": bounty,
				"base_toll_cp": toll,
				"carto_pin_type": pin_t,
				"approaches": apps.duplicate(),
			},
		})

	# 7G. 6 Canonical Companion Breed Lines (StablesFalconrySim.COMPANION_SPECS)
	for sp: String in StablesFalconrySim.VALID_SPECIES:
		if not StablesFalconrySim.COMPANION_SPECS.has(sp):
			continue
		breed_cnt += 1
		var b: Dictionary = StablesFalconrySim.COMPANION_SPECS[sp]
		var blbl := String(b.get("label", _titleize_slug(sp)))
		var bcat := _titleize_slug(String(b.get("category", "companion")))
		var val_cp := int(b.get("base_value_cp", 600))
		var traits: Dictionary = b.get("base_traits", {}) as Dictionary
		var morphs: Array = b.get("morph_pool", []) as Array
		var summary := ScreenWords.w("codex.entry.pedigree_breed_line_valued_at", {"bcat": bcat, "money": VoiceWords.money(val_cp)})
		var notes := ScreenWords.w("codex.entry.breed_class_base_valuation", {"bcat": bcat, "money": VoiceWords.money(val_cp), "daily_fodder": int(b.get("daily_fodder", 1)), "winter_ailment": _titleize_slug(String(b.get("winter_ailment", ""))), "speed_bp": int(int(traits.get("speed_bp", 7000)) / 100), "stamina_bp": int(int(traits.get("stamina_bp", 7000)) / 100), "courage_bp": int(int(traits.get("courage_bp", 7000)) / 100), "temperament_bp": int(int(traits.get("temperament_bp", 7000)) / 100), "join": ", ".join(morphs)})
		_register_entry({
			"id": "inst:breed_%s" % sp,
			"slug": "breed_%s" % sp,
			"aliases": [blbl.to_lower(), sp],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "breed",
			"title": blbl,
			"subtitle": ScreenWords.w("codex.entry.breed_line_base", {"bcat": bcat, "money": VoiceWords.money(val_cp)}),
			"rollout": "W4",
			"group": "breed",
			"dark": false,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.champion_pedigree_bloodline"),
			"tags": ["institution", "breed", "stables", sp, bcat.to_lower()],
			"badge_primary": ScreenWords.w("codex.entry.breed_line"),
			"badge_secondary": bcat,
			"accent_hex": "#8a6827",
			"meta": {
				"category": ScreenWords.w("codex.entry.companion_breed_line"),
				"species": sp,
				"breed_class": bcat,
				"base_value_cp": val_cp,
				"speed_pct": int(traits.get("speed_bp", 7000)) / 100,
				"stamina_pct": int(traits.get("stamina_bp", 7000)) / 100,
				"courage_pct": int(traits.get("courage_bp", 7000)) / 100,
				"temperament_pct": int(traits.get("temperament_bp", 7000)) / 100,
			},
		})

	# 7H. 3 Canonical Manor Estate Tiers (ManorEstateSim.TIER_ORDER)
	var estate_cnt := 0
	for tid: String in ManorEstateSim.TIER_ORDER:
		if not ManorEstateSim.ESTATE_TIERS.has(tid):
			continue
		estate_cnt += 1
		var t: Dictionary = ManorEstateSim.ESTATE_TIERS[tid]
		var tname := String(t.get("name", _titleize_slug(tid)))
		var price := int(t.get("deed_price_cp", 240))
		var rooms := int(t.get("room_slot_cap", 2))
		var tenants := int(t.get("tenant_holdings", 1))
		_register_entry({
			"id": "inst:estate_%s" % tid,
			"slug": "estate_%s" % tid,
			"aliases": [tname.to_lower(), tid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "estate",
			"title": tname,
			"subtitle": ScreenWords.w("codex.entry.manor_estate_tier_deed_rooms", {"money": VoiceWords.money(price), "rooms": rooms}),
			"rollout": "W4",
			"group": "estate",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.freehold_deed_tier_rooms_tenant", {"rooms": rooms, "tenants": tenants}),
			"field_notes": ScreenWords.w("codex.entry.deed_valuation_room_slots", {"money": VoiceWords.money(price), "rooms": rooms, "tenants": tenants}),
			"fog_hint": ScreenWords.w("codex.entry.landed_freehold_tier_inspect_a"),
			"tags": ["institution", "estate", "manor", tid],
			"badge_primary": ScreenWords.w("codex.entry.estate_tier"),
			"badge_secondary": ScreenWords.w("codex.entry.deed", {"money": VoiceWords.money(price)}),
			"accent_hex": "#7a5b32",
			"meta": {"category": ScreenWords.w("codex.entry.manor_estate_tier"), "tier_id": tid, "deed_price_cp": price, "room_slot_cap": rooms, "tenant_holdings": tenants},
		})

	# 7I. 5 Canonical Printing Press & Library Literary Genres (LibraryPressSim.VALID_GENRES)
	var press_cnt := 0
	for gid: String in LibraryPressSim.VALID_GENRES:
		if not LibraryPressSim.GENRE_SPECS.has(gid):
			continue
		press_cnt += 1
		var g: Dictionary = LibraryPressSim.GENRE_SPECS[gid]
		var glbl := String(g.get("label", _titleize_slug(gid)))
		var xp := int(g.get("base_study_xp", 80))
		var sk := _titleize_slug(String(g.get("skill_family", "lore")))
		_register_entry({
			"id": "inst:press_%s" % gid,
			"slug": "press_%s" % gid,
			"aliases": [glbl.to_lower(), gid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "press",
			"title": glbl,
			"subtitle": ScreenWords.w("codex.entry.printed_treatise_genre_to_study", {"sk": sk, "xp": xp}),
			"rollout": "W4",
			"group": "press",
			"dark": gid == "satirical_pamphlet",
			"summary": ScreenWords.w("codex.entry.movable_type_scriptorium_genre", {"sk": sk}),
			"field_notes": ScreenWords.w("codex.entry.skill_family_study_a_quarter", {"sk": sk, "xp": xp}),
			"fog_hint": ScreenWords.w("codex.entry.printed_literary_tradition"),
			"tags": ["institution", "press", "library", gid],
			"badge_primary": ScreenWords.w("codex.entry.press_genre"),
			"badge_secondary": ScreenWords.w("codex.entry.study", {"xp": xp}),
			"accent_hex": "#3d586e",
			"meta": {"category": ScreenWords.w("codex.entry.literary_genre"), "genre_id": gid, "skill_family": sk, "base_study_xp": xp},
		})

	# 7J. 4 Canonical Mercenary Company Unit Arms (MercenaryCompanySim.UNIT_ARM_ORDER)
	var merc_cnt := 0
	for uid: String in MercenaryCompanySim.UNIT_ARM_ORDER:
		if not MercenaryCompanySim.UNIT_ARM_SPECS.has(uid):
			continue
		merc_cnt += 1
		var u: Dictionary = MercenaryCompanySim.UNIT_ARM_SPECS[uid]
		var ulbl := String(u.get("label", _titleize_slug(uid)))
		var wage := int(u.get("daily_wage_cp", 10))
		var pwr := int(u.get("combat_power", 12))
		_register_entry({
			"id": "inst:merc_%s" % uid,
			"slug": "merc_%s" % uid,
			"aliases": [ulbl.to_lower(), uid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "merc",
			"title": ulbl,
			"subtitle": ScreenWords.w("codex.entry.free_company_arm_wage_a_day", {"money": VoiceWords.money(wage), "pwr": pwr}),
			"rollout": "W4",
			"group": "merc",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.chartered_mercenary_company_arm"),
			"field_notes": ScreenWords.w("codex.entry.daily_wage_a_soldier_combat", {"money": VoiceWords.money(wage), "pwr": pwr}),
			"fog_hint": ScreenWords.w("codex.entry.mercenary_arm_of_the_free"),
			"tags": ["institution", "merc", "mercenary", uid],
			"badge_primary": ScreenWords.w("codex.entry.free_company"),
			"badge_secondary": ScreenWords.w("codex.entry.a_day", {"money": VoiceWords.money(wage)}),
			"accent_hex": "#6c3024",
			"meta": {"category": ScreenWords.w("codex.entry.mercenary_unit_arm"), "arm_id": uid, "daily_wage_cp": wage, "combat_power": pwr},
		})

	_chapter_stats["institutions_total"] = guild_cnt + college_cnt + syndicate_cnt + ore_cnt + law_cnt + road_cnt + breed_cnt + estate_cnt + press_cnt + merc_cnt
	_chapter_stats["institutions_by_kind"] = {
		"guild": guild_cnt,
		"college": college_cnt,
		"syndicate": syndicate_cnt,
		"ore": ore_cnt,
		"law": law_cnt,
		"road": road_cnt,
		"breed": breed_cnt,
		"estate": estate_cnt,
		"press": press_cnt,
		"merc": merc_cnt,
	}


# ==============================================================================
# Wave 5 Helpers & Chapters VIII–X: All Post-Wave-4 Living-World Pillars + Almanac
# ==============================================================================

func _register_pillar_dict_catalog(
	chapter_id: String,
	id_prefix: String,
	pillar_id: String,
	pillar_title: String,
	sim_class: String,
	kind_id: String,
	badge_primary: String,
	accent_hex: String,
	catalog: Dictionary,
	order_keys: Array = [],
	is_dark: bool = false,
	rollout_tag: String = "W5"
) -> int:
	var keys: Array[String] = []
	if not order_keys.is_empty():
		for kv in order_keys:
			var ks := String(kv)
			if catalog.has(kv) or catalog.has(ks):
				keys.append(ks)
	if keys.is_empty():
		keys = _sorted_str_keys(catalog)
	var added := 0
	for k: String in keys:
		var raw_v: Variant = catalog.get(k, catalog.get(StringName(k), null))
		var row: Dictionary = raw_v as Dictionary if (raw_v is Dictionary) else {"id": k, "label": _titleize_slug(k)}
		var slug := _slugify("%s_%s" % [id_prefix, k])
		var eid := "%s:%s" % [chapter_id.left(5), slug]
		if _entries.has(eid):
			continue
		var title := str(row.get("title", row.get("label", row.get("display_name", row.get("name", row.get("coin_name", _titleize_slug(k)))))))
		var spec_facts: Array[String] = []
		var meta_out: Dictionary = {
			"pillar_id": pillar_id,
			"pillar_title": pillar_title,
			"sim_class": sim_class,
			"entry_key": k,
		}
		var rkeys := _sorted_str_keys(row)
		for rk: String in rkeys:
			if rk in ["id", "title", "label", "display_name", "name", "coin_name", "diorama_id", "assembly_id", "ledger_kind"]:
				continue
			var rv: Variant = row[rk]
			if rv is bool or rv is int or rv is float or rv is String or rv is StringName:
				var rs := str(rv)
				if rs.length() > 0 and rs.length() <= 44:
					if spec_facts.size() < 5:
						spec_facts.append("%s: %s" % [_titleize_slug(rk), rs])
					if meta_out.size() < 10:
						meta_out[rk] = rv
		var sub_detail := spec_facts[0] if not spec_facts.is_empty() else sim_class
		var summary := ScreenWords.w("codex.entry.canonical_entry_from", {"pillar_title": pillar_title, "sim_class": sim_class, "sub_detail": sub_detail})
		var notes := ScreenWords.w("codex.entry.live_pillar_registry", {"pillar_title": pillar_title, "sim_class": sim_class, "join": (" · ".join(spec_facts) if not spec_facts.is_empty() else title)})
		var tags: Array[String] = [chapter_id, pillar_id, kind_id, _slugify(sim_class), _slugify(k), rollout_tag]
		_register_entry({
			"id": eid,
			"slug": slug,
			"aliases": [title.to_lower(), "%s_%s" % [pillar_id, _slugify(k)]],
			"chapter": chapter_id,
			"kind": kind_id,
			"title": title,
			"subtitle": "%s · %s" % [pillar_title, sub_detail],
			"rollout": rollout_tag,
			"group": pillar_id,
			"dark": is_dark or bool(row.get("dark", false)) or bool(row.get("forbidden", false)),
			"summary": summary,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.living_world_entry_inspect", {"pillar_title": pillar_title, "sim_class": sim_class}),
			"tags": tags,
			"badge_primary": badge_primary,
			"badge_secondary": pillar_title,
			"accent_hex": accent_hex,
			"meta": meta_out,
		})
		added += 1
	return added


func _register_pillar_array_catalog(
	chapter_id: String,
	id_prefix: String,
	pillar_id: String,
	pillar_title: String,
	sim_class: String,
	kind_id: String,
	badge_primary: String,
	accent_hex: String,
	items: Array,
	is_dark: bool = false
) -> int:
	var added := 0
	for idx in items.size():
		var item_v: Variant = items[idx]
		var k := ""
		var title := ""
		var row: Dictionary = {}
		if item_v is Dictionary:
			row = item_v as Dictionary
			k = str(row.get("slug", row.get("code", row.get("id", "item_%d" % idx))))
			title = str(row.get("title", row.get("coin_name", row.get("label", row.get("name", _titleize_slug(k))))))
		else:
			k = str(item_v)
			title = _titleize_slug(k)
		var slug := _slugify("%s_%s" % [id_prefix, k])
		var eid := "%s:%s" % [chapter_id.left(5), slug]
		if _entries.has(eid):
			continue
		var spec_facts: Array[String] = []
		var meta_out: Dictionary = {
			"pillar_id": pillar_id,
			"pillar_title": pillar_title,
			"sim_class": sim_class,
			"entry_key": k,
		}
		if not row.is_empty():
			for rk: String in _sorted_str_keys(row):
				if rk in ["slug", "code", "id", "title", "coin_name", "label", "name"]:
					continue
				var rv: Variant = row[rk]
				if rv is bool or rv is int or rv is float or rv is String or rv is StringName:
					var rs := str(rv)
					if rs.length() > 0 and rs.length() <= 44:
						if spec_facts.size() < 5:
							spec_facts.append("%s: %s" % [_titleize_slug(rk), rs])
						if meta_out.size() < 10:
							meta_out[rk] = rv
		var sub_detail := spec_facts[0] if not spec_facts.is_empty() else sim_class
		var summary := ScreenWords.w("codex.entry.canonical_entry_registered_live", {"pillar_title": pillar_title, "sim_class": sim_class, "sub_detail": sub_detail})
		var notes := ScreenWords.w("codex.entry.live_pillar_registry", {"pillar_title": pillar_title, "sim_class": sim_class, "join": (" · ".join(spec_facts) if not spec_facts.is_empty() else title)})
		_register_entry({
			"id": eid,
			"slug": slug,
			"aliases": [title.to_lower(), "%s_%s" % [pillar_id, _slugify(k)]],
			"chapter": chapter_id,
			"kind": kind_id,
			"title": title,
			"subtitle": "%s · %s" % [pillar_title, sub_detail],
			"rollout": "W5",
			"group": pillar_id,
			"dark": is_dark,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": ScreenWords.w("codex.entry.living_world_tradition_visit", {"pillar_title": pillar_title, "sim_class": sim_class}),
			"tags": [chapter_id, pillar_id, kind_id, _slugify(sim_class), _slugify(k), "W5"],
			"badge_primary": badge_primary,
			"badge_secondary": pillar_title,
			"accent_hex": accent_hex,
			"meta": meta_out,
		})
		added += 1
	return added


func _register_curated_wave_entries(chapter_id: String, specs: Array[Dictionary]) -> int:
	var added := 0
	for spec: Dictionary in specs:
		var slug := _slugify(String(spec.get("slug", "")))
		if slug == "":
			continue
		var eid := String(spec.get("id", "%s:%s" % [chapter_id.left(5), slug]))
		if _entries.has(eid):
			continue
		var title := String(spec.get("title", _titleize_slug(slug)))
		var raw_aliases: Array = spec.get("aliases", []) as Array
		var aliases: Array[String] = [title.to_lower()]
		for av in raw_aliases:
			var s_av := String(av).strip_edges().to_lower()
			if s_av != "" and not (s_av in aliases):
				aliases.append(s_av)
		var raw_tags: Array = spec.get("tags", []) as Array
		var tags: Array[String] = [chapter_id]
		for tv in raw_tags:
			var s_tv := String(tv).strip_edges().to_lower()
			if s_tv != "" and not (s_tv in tags):
				tags.append(s_tv)
		var rollout := String(spec.get("rollout", "W10")).to_upper()
		if not (rollout.to_lower() in tags):
			tags.append(rollout.to_lower())
		_register_entry({
			"id": eid,
			"slug": slug,
			"aliases": aliases,
			"chapter": chapter_id,
			"kind": String(spec.get("kind", "realm_landmark")),
			"title": title,
			"subtitle": String(spec.get("subtitle", ScreenWords.w("codex.entry.living_realm_landmark"))),
			"rollout": rollout,
			"group": String(spec.get("group", "playable_realms")),
			"dark": bool(spec.get("dark", false)),
			"summary": String(spec.get("summary", title)),
			"field_notes": String(spec.get("field_notes", String(spec.get("summary", title)))),
			"fog_hint": String(spec.get("fog_hint", ScreenWords.w("codex.entry.visit_this_landmark_in_the"))),
			"tags": tags,
			"badge_primary": String(spec.get("badge_primary", ScreenWords.w("codex.entry.realm_landmark"))),
			"badge_secondary": String(spec.get("badge_secondary", rollout)),
			"accent_hex": String(spec.get("accent_hex", "#8c4a27")),
			"meta": (spec.get("meta", {}) as Dictionary).duplicate(true),
		})
		added += 1
	return added


# ---- Chapter VIII: Craftworks & Arts (14 Merged Craft & Artistic Guild Pillars) ----

func _index_craftworks_and_arts() -> void:
	var by_kind: Dictionary = {}
	var total := 0
	var c := CHAPTER_CRAFTWORKS

	var n_hor := _register_pillar_dict_catalog(c, "horology_train", "horology", ScreenWords.w("codex.entry.horology_bells"), "HorologyBellSim", "horology", ScreenWords.w("codex.entry.clockwork"), "#8c6227", HorologyBellSim.TRAIN_SPECS, HorologyBellSim.TRAIN_ORDER)
	n_hor += _register_pillar_dict_catalog(c, "horology_inst", "horology", ScreenWords.w("codex.entry.horology_bells"), "HorologyBellSim", "horology", ScreenWords.w("codex.entry.timepiece"), "#8c6227", HorologyBellSim.INSTRUMENT_SPECS)
	by_kind["horology"] = n_hor
	total += n_hor

	var n_arm := _register_pillar_dict_catalog(c, "armoury_tier", "armoury", ScreenWords.w("codex.entry.royal_armoury"), "RoyalArmourySim", "armoury", ScreenWords.w("codex.entry.armour"), "#5a6470", RoyalArmourySim.ARMOUR_TIER_SPECS, RoyalArmourySim.ARMOUR_TIER_ORDER)
	n_arm += _register_pillar_dict_catalog(c, "armoury_billet", "armoury", ScreenWords.w("codex.entry.royal_armoury"), "RoyalArmourySim", "armoury", ScreenWords.w("codex.entry.steel_billet"), "#5a6470", RoyalArmourySim.BILLET_SPECS)
	by_kind["armoury"] = n_arm
	total += n_arm

	var n_cer := _register_pillar_dict_catalog(c, "ceramics_clay", "ceramics", ScreenWords.w("codex.entry.ceramics_majolica"), "CeramicsMajolicaSim", "ceramics", ScreenWords.w("codex.entry.clay_body"), "#a35432", CeramicsMajolicaSim.CLAY_SPECS, CeramicsMajolicaSim.CLAY_ORDER)
	n_cer += _register_pillar_dict_catalog(c, "ceramics_glaze", "ceramics", ScreenWords.w("codex.entry.ceramics_majolica"), "CeramicsMajolicaSim", "ceramics", ScreenWords.w("codex.entry.tin_glaze"), "#a35432", CeramicsMajolicaSim.GLAZE_CATALOG, CeramicsMajolicaSim.GLAZE_ORDER)
	by_kind["ceramics"] = n_cer
	total += n_cer

	var n_pap := _register_pillar_dict_catalog(c, "papermill_ink", "papermills", ScreenWords.w("codex.entry.papermills_vellum"), "PapermillVellumSim", "scriptorium", ScreenWords.w("codex.entry.archival_ink"), "#6e5638", PapermillVellumSim.INK_SPECS)
	n_pap += _register_pillar_array_catalog(c, "papermill_prod", "papermills", ScreenWords.w("codex.entry.papermills_vellum"), "PapermillVellumSim", "scriptorium", ScreenWords.w("codex.entry.folio_stock"), "#6e5638", PapermillVellumSim.VALID_PRODUCT_KINDS)
	by_kind["scriptorium"] = n_pap
	total += n_pap

	var n_lut := _register_pillar_dict_catalog(c, "luthier_inst", "luthiers", ScreenWords.w("codex.entry.luthiers_pipe_organs"), "LuthierOrganSim", "music_craft", ScreenWords.w("codex.entry.instrument"), "#8b4e2b", LuthierOrganSim.INSTRUMENT_SPECS, LuthierOrganSim.INSTRUMENT_ORDER)
	n_lut += _register_pillar_dict_catalog(c, "luthier_wood", "luthiers", ScreenWords.w("codex.entry.luthiers_pipe_organs"), "LuthierOrganSim", "music_craft", ScreenWords.w("codex.entry.tonewood"), "#8b4e2b", LuthierOrganSim.WOOD_SPECS, LuthierOrganSim.WOOD_ORDER)
	by_kind["music_craft"] = n_lut
	total += n_lut

	var n_opt := _register_pillar_dict_catalog(c, "optics_inst", "optics", ScreenWords.w("codex.entry.optics_lighthouses"), "OpticsLensSim", "optics", ScreenWords.w("codex.entry.optics"), "#376582", OpticsLensSim.INSTRUMENT_SPECS, OpticsLensSim.INSTRUMENT_ORDER)
	n_opt += _register_pillar_dict_catalog(c, "optics_glass", "optics", ScreenWords.w("codex.entry.optics_lighthouses"), "OpticsLensSim", "optics", ScreenWords.w("codex.entry.crown_glass"), "#376582", OpticsLensSim.GLASS_SPECS, OpticsLensSim.GLASS_ORDER)
	by_kind["optics"] = n_opt
	total += n_opt

	var n_tan := _register_pillar_dict_catalog(c, "tannery_hide", "tannery", ScreenWords.w("codex.entry.tannery_saddlery"), "TannerySaddlerySim", "leathercraft", ScreenWords.w("codex.entry.hide"), "#754829", TannerySaddlerySim.HIDE_SPECS)
	n_tan += _register_pillar_dict_catalog(c, "tannery_arm", "tannery", ScreenWords.w("codex.entry.tannery_saddlery"), "TannerySaddlerySim", "leathercraft", ScreenWords.w("codex.entry.leatherwork"), "#754829", TannerySaddlerySim.ARMOUR_FORM_SPECS)
	by_kind["leathercraft"] = n_tan
	total += n_tan

	var n_whl := _register_pillar_dict_catalog(c, "wheel_cls", "wheelwrights", ScreenWords.w("codex.entry.wheelwrights_coaches"), "WheelwrightCarriageSim", "coachcraft", ScreenWords.w("codex.entry.wheel"), "#7a5b32", WheelwrightCarriageSim.WHEEL_CLASS_SPECS, WheelwrightCarriageSim.WHEEL_CLASS_ORDER)
	n_whl += _register_pillar_dict_catalog(c, "carriage_cls", "wheelwrights", ScreenWords.w("codex.entry.wheelwrights_coaches"), "WheelwrightCarriageSim", "coachcraft", ScreenWords.w("codex.entry.coach"), "#7a5b32", WheelwrightCarriageSim.CARRIAGE_CLASS_SPECS, WheelwrightCarriageSim.CARRIAGE_CLASS_ORDER)
	by_kind["coachcraft"] = n_whl
	total += n_whl

	var n_ch := _register_pillar_dict_catalog(c, "chandler_bot", "chandlers", ScreenWords.w("codex.entry.wax_chandlers_perfumery"), "ChandlersPerfumerySim", "perfumery", ScreenWords.w("codex.entry.botanical"), "#945a78", ChandlersPerfumerySim.BOTANICAL_SPECS, ChandlersPerfumerySim.BOTANICAL_ORDER)
	by_kind["perfumery"] = n_ch
	total += n_ch

	var n_gld := _register_pillar_dict_catalog(c, "goldsmith_alloy", "goldsmiths", ScreenWords.w("codex.entry.goldsmiths_lapidaries"), "GoldsmithLapidarySim", "goldsmith", ScreenWords.w("codex.entry.precious_alloy"), "#a37b24", GoldsmithLapidarySim.ALLOY_SPECS, GoldsmithLapidarySim.ALLOY_ORDER)
	n_gld += _register_pillar_dict_catalog(c, "goldsmith_gem", "goldsmiths", ScreenWords.w("codex.entry.goldsmiths_lapidaries"), "GoldsmithLapidarySim", "goldsmith", ScreenWords.w("codex.entry.gemstone"), "#a37b24", GoldsmithLapidarySim.GEM_SPECS, GoldsmithLapidarySim.GEM_ORDER)
	by_kind["goldsmith"] = n_gld
	total += n_gld

	var n_scu := _register_pillar_dict_catalog(c, "sculptor_marble", "sculptors", ScreenWords.w("codex.entry.marble_sculptors_bronze"), "SculptorFoundrySim", "fine_arts", ScreenWords.w("codex.entry.statuary_marble"), "#6f6860", SculptorFoundrySim.MARBLE_SPECS, SculptorFoundrySim.MARBLE_VARIETIES)
	n_scu += _register_pillar_dict_catalog(c, "sculptor_statue", "sculptors", ScreenWords.w("codex.entry.marble_sculptors_bronze"), "SculptorFoundrySim", "fine_arts", ScreenWords.w("codex.entry.monument"), "#6f6860", SculptorFoundrySim.STATUE_SPECS)
	n_scu += _register_pillar_dict_catalog(c, "fresco_pigment", "frescoes", ScreenWords.w("codex.entry.buon_fresco_pigments"), "BuonFrescoSim", "fine_arts", ScreenWords.w("codex.entry.fresco_pigment"), "#345c8a", BuonFrescoSim.PIGMENT_SPECS, BuonFrescoSim.PIGMENT_ORDER)
	n_scu += _register_pillar_dict_catalog(c, "glassworks_col", "forestry", ScreenWords.w("codex.entry.forestry_glassworks"), "ForestryGlassworksSim", "fine_arts", ScreenWords.w("codex.entry.stained_glass"), "#8c3535", ForestryGlassworksSim.GLASS_COLOR_SPECS, ForestryGlassworksSim.GLASS_COLOR_ORDER)
	by_kind["fine_arts"] = n_scu
	total += n_scu

	var n_tex := _register_pillar_dict_catalog(c, "textile_dye", "textiles", ScreenWords.w("codex.entry.textiles_sericulture"), "TextileSumptuarySim", "textiles", ScreenWords.w("codex.entry.guild_dye"), "#753864", TextileSumptuarySim.DYE_CATALOG, TextileSumptuarySim.DYE_ORDER)
	n_tex += _register_pillar_dict_catalog(c, "textile_attire", "textiles", ScreenWords.w("codex.entry.textiles_sericulture"), "TextileSumptuarySim", "textiles", "Sumptuary Robe", "#753864", TextileSumptuarySim.ATTIRE_CATALOG)  # l10n: ok (the kind of entry, an id CodexWords reads)
	by_kind["textiles"] = n_tex
	total += n_tex

	# Wave 6 Interactive Mechanics: Wardlocks & Dungeon Traps (LockpickTrapStealthSim)
	var n_heist := _register_pillar_dict_catalog(c, "heist_lock", "stealth_heists", ScreenWords.w("codex.entry.lockpicking_wardlocks"), "LockpickTrapStealthSim", "lockcraft", "Wardlock Tier", "#5c506b", LockpickTrapStealthSim.LOCK_TIERS, LockpickTrapStealthSim.LOCK_TIER_ORDER, false, "W6")  # l10n: ok (the kind of entry, an id CodexWords reads)
	n_heist += _register_pillar_dict_catalog(c, "heist_trap", "stealth_heists", ScreenWords.w("codex.entry.dungeon_manor_traps"), "LockpickTrapStealthSim", "lockcraft", "Trap Mechanism", "#7a3636", LockpickTrapStealthSim.TRAP_SPECS, LockpickTrapStealthSim.TRAP_TYPE_ORDER, true, "W6")  # l10n: ok (the kind of entry, an id CodexWords reads)
	by_kind["stealth_heists"] = n_heist
	total += n_heist

	# Wave 6 Interactive Mechanics: 5 Reliquary Dungeon Mechanisms (DungeonPuzzleEngine)
	var puzzle_mech_specs := {
		"rune_dial_obelisk": {
			"label": ScreenWords.w("codex.entry.rotating_rune_dial_obelisk"),
			"rings": DungeonPuzzleEngine.RING_NAMES.size(),
			"symbols": DungeonPuzzleEngine.RUNE_SYMBOLS.size(),
			"accessibility": ScreenWords.w("codex.entry.g_33_geometric_reliefs"),
			"vault": ScreenWords.w("codex.entry.sunken_reliquary"),
		},
		"counterweight_portcullis": {
			"label": ScreenWords.w("codex.entry.counterweight_portcullis"),
			"target_kg": DungeonPuzzleEngine.PORTCULLIS_TARGET_MILLI_KG / 1000,
			"plates": DungeonPuzzleEngine.PLATE_IDS.size(),
			"ballast_kinds": DungeonPuzzleEngine.CRATE_MASS_SPECS_MILLI_KG.size(),
			"vault": ScreenWords.w("codex.entry.sunken_reliquary"),
		},
		"floodgate_sluice_cistern": {
			"label": ScreenWords.w("codex.entry.floodgate_sluice_cistern"),
			"cisterns": DungeonPuzzleEngine.CISTERN_IDS.size(),
			"valves": DungeonPuzzleEngine.VALVE_SPECS.size(),
			"raft_min_mm": DungeonPuzzleEngine.RAFT_LEDGE_MIN_MM,
			"quench_mm": DungeonPuzzleEngine.FIRE_QUENCH_MIN_MM,
		},
		"brazier_mirror_relay": {
			"label": ScreenWords.w("codex.entry.brazier_mirror_ray_relay"),
			"mirrors": DungeonPuzzleEngine.MIRROR_LAYOUT.size(),
			"grid": "%dx%d" % [DungeonPuzzleEngine.MIRROR_GRID_W, DungeonPuzzleEngine.MIRROR_GRID_H],
			"step_deg": 45,
			"target": ScreenWords.w("codex.entry.sealed_wax_clasp"),
		},
		"acoustic_bell_flagstones": {
			"label": ScreenWords.w("codex.entry.acoustic_bell_flagstones"),
			"flagstones": DungeonPuzzleEngine.FLAGSTONE_IDS.size(),
			"accessibility": ScreenWords.w("codex.entry.g_33_visual_pulse_glyphs"),
			"vault": ScreenWords.w("codex.entry.sunken_reliquary"),
		},
	}
	var n_puz := _register_pillar_dict_catalog(c, "puzzle_mech", "dungeon_puzzles", ScreenWords.w("codex.entry.reliquary_dungeon_mechanisms"), "DungeonPuzzleEngine", "dungeon_puzzles", "Dungeon Mechanism", "#6c5b3b", puzzle_mech_specs, DungeonPuzzleEngine.MECHANISM_IDS, true, "W6")  # l10n: ok (the kind of entry, an id CodexWords reads)
	by_kind["dungeon_puzzles"] = n_puz
	total += n_puz

	# Wave 7-10 Playable Realm Craftworks, Delve Mechanisms, Tavern Games & Scriptorium Entries (10)
	var w10_craft_specs: Array[Dictionary] = [
		{
			"id": "craft:w7_guild_strongbox",
			"slug": "w7_guild_strongbox",
			"aliases": ["guild_strongbox", "guild_practice_strongbox", "tripwire_frame"],
			"kind": "lockcraft",
			"title": ScreenWords.w("codex.entry.guild_practice_strongbox"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_5_pin"),
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.iron_bound_locksmiths_practice"),
			"field_notes": ScreenWords.w("codex.entry.mounted_along_the_living_valley"),
			"fog_hint": ScreenWords.w("codex.entry.seek_the_iron_strapped_guild"),
			"tags": ["valley", "living_valley", "guild_strongbox", "wardlock", "lockpicking", "tripwire", "station"],
			"badge_primary": ScreenWords.w("codex.entry.valley_station"),
			"badge_secondary": ScreenWords.w("codex.entry.lockcraft"),
			"accent_hex": "#5c506b",
			"meta": {
				"pillar_id": "stealth_heists",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_rpg_stations"),
				"sim_class": "ValleyActivityStations",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"controls": ScreenWords.raw("codex.entry.press_near_village_green_bench"),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "craft:w7_hamlet_smithy_hearth",
			"slug": "w7_hamlet_smithy_hearth",
			"aliases": ["smithy_anvil", "hamlet_smithy_anvil", "whetstone_bench", "wayfarer_hearth", "courtyard_brazier_hearth"],
			"kind": "armoury",
			"title": ScreenWords.w("codex.entry.smithy_anvil_wayfarer_hearth", {"hn": _HN}),
			"subtitle": ScreenWords.w("codex.entry.whetstone_blade_care_courtyard", {"ht": _HT}),
			"rollout": "W7",
			"group": "hamlet_stations",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.s_twin_village_square_care", {"hn": _HN}),
			"field_notes": ScreenWords.w("codex.entry.at_the_smithy_anvil_whetstone"),
			"fog_hint": ScreenWords.w("codex.entry.follow_the_hammer_ring_and", {"ht": _HT}),
			"tags": ["hamlet", "belorgard", "smithy", "anvil", "whetstone", "wayfarer_hearth", "brazier", "hitching_post"],
			"badge_primary": ScreenWords.w("codex.entry.hamlet_craft"),
			"badge_secondary": "%s" % _HN,
			"accent_hex": "#8c4a27",
			"meta": {
				"pillar_id": "hamlet_stations",
				"pillar_title": ScreenWords.w("codex.entry.village_stations", {"hn": _HN}),
				"sim_class": "HamletActivityStations",
				"realm": "%s" % _HT,
				"controls": ScreenWords.raw("codex.entry.press_at_anvil_or_hearth"),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "craft:w8_knucklebones_table",
			"slug": "w8_knucklebones_table",
			"aliases": ["knucklebones", "knucklebones_table", "hazard_dice", "tavern_dice"],
			"kind": "fine_arts",
			"title": ScreenWords.w("codex.entry.tavern_knucklebones_hazard_dice"),
			"subtitle": ScreenWords.w("codex.entry.the_sunken_flagon_inn_2d6_bone"),
			"rollout": "W8",
			"group": "inn_activities",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.a_heavy_oak_table_in_the_sunken", {"money": VoiceWords.money(5), "money2": VoiceWords.money(10), "money3": VoiceWords.money(20)}),
			"field_notes": ScreenWords.w("codex.entry.lit_by_guttering_tallow_beside"),
			"fog_hint": ScreenWords.w("codex.entry.listen_for_the_rattle_of_carved"),
			"tags": ["inn", "sunken_flagon", "knucklebones", "hazard", "dice", "tavern", "wager"],
			"badge_primary": ScreenWords.w("codex.entry.tavern_game"),
			"badge_secondary": ScreenWords.w("codex.entry.sunken_flagon"),
			"accent_hex": "#8a5a18",
			"meta": {
				"pillar_id": "inn_activities",
				"pillar_title": ScreenWords.w("codex.entry.sunken_flagon_hearthside_arts"),
				"sim_class": "InnHearthActivities",
				"realm": ScreenWords.w("codex.entry.the_sunken_flagon_inn"),
				"stakes": ScreenWords.w("codex.entry.or_two_dice", {"money": VoiceWords.money(5), "money2": VoiceWords.money(10), "money3": VoiceWords.money(20)}),
				"milestone": ScreenWords.w("codex.entry.wave_8c"),
			},
		},
		{
			"id": "craft:w10_hearth_skald_harp",
			"slug": "w10_hearth_skald_harp",
			"aliases": ["hearth_skald_harp", "skald_harp", "flagon_harp", "hearth_skald"],
			"kind": "music_craft",
			"title": ScreenWords.w("codex.entry.hearth_skalds_harp"),
			"subtitle": ScreenWords.w("codex.entry.the_sunken_flagon_inn_fireside"),
			"rollout": "W10",
			"group": "inn_activities",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.carved_ashwood_frame_harp"),
			"field_notes": ScreenWords.w("codex.entry.rested_on_an_inlaid_walnut"),
			"fog_hint": ScreenWords.w("codex.entry.look_beside_the_warm_chimney"),
			"tags": ["inn", "sunken_flagon", "skald", "harp", "ballad", "music", "hearthside"],
			"badge_primary": ScreenWords.w("codex.entry.hearth_music"),
			"badge_secondary": ScreenWords.w("codex.entry.sunken_flagon"),
			"accent_hex": "#8b4e2b",
			"meta": {
				"pillar_id": "inn_hearthside_w10",
				"pillar_title": ScreenWords.w("codex.entry.sunken_flagon_hearthside_arts"),
				"sim_class": "InnHearthActivities",
				"realm": ScreenWords.w("codex.entry.the_sunken_flagon_inn"),
				"instrument": ScreenWords.w("codex.entry.ashwood_gut_strung_lap_harp"),
				"milestone": ScreenWords.w("codex.entry.wave_10b"),
			},
		},
		{
			"id": "craft:w7_sunken_reliquary_altar",
			"slug": "w7_sunken_reliquary_altar",
			"aliases": ["sunken_reliquary_altar", "reliquary_altar", "reliquary_5_chamber_altar", "saint_aldric_reliquary"],
			"kind": "dungeon_puzzles",
			"title": ScreenWords.w("codex.entry.sunken_reliquary_5_chamber"),
			"subtitle": ScreenWords.w("codex.entry.sunken_vault_dungeon_saint"),
			"rollout": "W7",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": ScreenWords.w("codex.entry.stepped_ashlar_stone_altar_in"),
			"field_notes": ScreenWords.w("codex.entry.at_the_sunken_reliquary_altar"),
			"fog_hint": ScreenWords.w("codex.entry.descend_into_the_main_hall_of"),
			"tags": ["dungeon", "sunken_vault", "reliquary", "altar", "5_chamber", "puzzle", "saint_aldric", "coffer"],
			"badge_primary": ScreenWords.w("codex.entry.vault_altar"),
			"badge_secondary": ScreenWords.w("codex.entry.n_5_mechanisms"),
			"accent_hex": "#6c5b3b",
			"meta": {
				"pillar_id": "dungeon_puzzles",
				"pillar_title": ScreenWords.w("codex.entry.sunken_vault_reliquary"),
				"sim_class": "DungeonReliquaryBridge",
				"realm": ScreenWords.w("codex.entry.the_sunken_vault_dungeon"),
				"reward": ScreenWords.w("codex.entry.a_coffer_of_four_relics_worth", {"money": VoiceWords.money(900)}),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "craft:w8_sunken_braziers_traps",
			"slug": "w8_sunken_braziers_traps",
			"aliases": ["ignitable_braziers", "sunken_braziers", "vault_traps", "pressure_plate_traps", "disarmable_traps"],
			"kind": "dungeon_puzzles",
			"title": ScreenWords.w("codex.entry.ignitable_sunken_braziers"),
			"subtitle": ScreenWords.w("codex.entry.sunken_vault_dungeon_4_nave"),
			"rollout": "W8",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": ScreenWords.w("codex.entry.four_cold_wrought_iron_nave"),
			"field_notes": ScreenWords.w("codex.entry.kindling_the_four_ashlar_plinth", {"money": VoiceWords.money(DungeonHazardsWarden.BRONZE_SALVAGE_PENCE)}),
			"fog_hint": ScreenWords.w("codex.entry.carry_flame_through_the_dark"),
			"tags": ["dungeon", "sunken_vault", "braziers", "traps", "pressure_plate", "disarm", "sightline", "salvage"],
			"badge_primary": ScreenWords.w("codex.entry.vault_hazards"),
			"badge_secondary": ScreenWords.w("codex.entry.n_4_braziers_3_traps"),
			"accent_hex": "#8c382e",
			"meta": {
				"pillar_id": "dungeon_hazards",
				"pillar_title": ScreenWords.w("codex.entry.sunken_vault_hazards"),
				"sim_class": "DungeonHazardsWarden",
				"realm": ScreenWords.w("codex.entry.the_sunken_vault_dungeon"),
				"bonuses": ScreenWords.w("codex.entry.n_15_sightline_brazier_140p"),
				"milestone": ScreenWords.w("codex.entry.wave_8b"),
			},
		},
		{
			"id": "craft:w10_vault_alembic_bench",
			"slug": "w10_vault_alembic_bench",
			"aliases": ["alembic_bench", "alchemist_alembic_bench", "vault_alembic", "crypt_alembic"],
			"kind": "ceramics",
			"title": ScreenWords.w("codex.entry.sunken_vault_alchemists_alembic"),
			"subtitle": ScreenWords.w("codex.entry.sunken_vault_dungeon_copper"),
			"rollout": "W10",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": ScreenWords.w("codex.entry.subterranean_oak_apothecary"),
			"field_notes": ScreenWords.w("codex.entry.tucked_into_a_dry_side_alcove"),
			"fog_hint": ScreenWords.w("codex.entry.search_the_vaulted_side_alcoves"),
			"tags": ["dungeon", "sunken_vault", "alembic", "alchemist", "alchemy", "tincture", "delve"],
			"badge_primary": ScreenWords.w("codex.entry.delve_bench"),
			"badge_secondary": ScreenWords.w("codex.entry.alchemy"),
			"accent_hex": "#2e786c",
			"meta": {
				"pillar_id": "dungeon_delve_w10",
				"pillar_title": ScreenWords.w("codex.entry.sunken_vault_delve_sanctuaries"),
				"sim_class": "SunkenVaultDungeon",
				"realm": ScreenWords.w("codex.entry.the_sunken_vault_dungeon"),
				"craft": ScreenWords.w("codex.entry.restorative_tonics_antivenom"),
				"milestone": ScreenWords.w("codex.entry.wave_10a"),
			},
		},
		{
			"id": "craft:w10_sanctified_font_lectern",
			"slug": "w10_sanctified_font_lectern",
			"aliases": ["sanctified_font", "restorative_font", "crypt_lore_lectern", "crypt_lore_tablets", "lore_lectern"],
			"kind": "scriptorium",
			"title": ScreenWords.w("codex.entry.sanctified_restorative_font"),
			"subtitle": ScreenWords.w("codex.entry.sunken_vault_dungeon"),
			"rollout": "W10",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": ScreenWords.w("codex.entry.paired_vault_sanctuaries_a"),
			"field_notes": ScreenWords.w("codex.entry.the_sanctified_restorative_font"),
			"fog_hint": ScreenWords.w("codex.entry.listen_for_trickling_spring"),
			"tags": ["dungeon", "sunken_vault", "sanctified_font", "font", "lore_lectern", "tablets", "crypt_lore"],
			"badge_primary": ScreenWords.w("codex.entry.vault_sanctuary"),
			"badge_secondary": ScreenWords.w("codex.entry.n_4_lore_tablets"),
			"accent_hex": "#4a6378",
			"meta": {
				"pillar_id": "dungeon_delve_w10",
				"pillar_title": ScreenWords.w("codex.entry.sunken_vault_delve_sanctuaries"),
				"sim_class": "SunkenVaultDungeon",
				"realm": ScreenWords.w("codex.entry.the_sunken_vault_dungeon"),
				"tablets": ScreenWords.w("codex.entry.n_4_carved_crypt_lore_tablets"),
				"milestone": ScreenWords.w("codex.entry.wave_10a"),
			},
		},
		{
			"id": "craft:w9_old_quarry_outcrop",
			"slug": "w9_old_quarry_outcrop",
			"aliases": ["old_quarry_outcrop", "quarry_ore_outcrop", "ore_outcrop", "old_quarry"],
			"kind": "goldsmith",
			"title": ScreenWords.w("codex.entry.old_quarry_ore_outcrop"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_exposed_iron"),
			"rollout": "W9",
			"group": "valley_wilderness",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.terraced_hillside_limestone_cut"),
			"field_notes": ScreenWords.w("codex.entry.carved_decades_ago_to_dress_the"),
			"fog_hint": ScreenWords.w("codex.entry.follow_the_rutted_stone_cart"),
			"tags": ["valley", "living_valley", "wilderness", "quarry", "ore", "outcrop", "prospecting", "mining"],
			"badge_primary": ScreenWords.w("codex.entry.wilderness_site"),
			"badge_secondary": ScreenWords.w("codex.entry.ore_outcrop"),
			"accent_hex": "#6a5c46",
			"meta": {
				"pillar_id": "valley_wilderness_w9",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_wilderness_sites"),
				"sim_class": "MiningFoundrySim",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"yield": ScreenWords.w("codex.entry.bog_iron_galena_assay_ore"),
				"milestone": ScreenWords.w("codex.entry.wave_9c"),
			},
		},
		{
			"id": "craft:w8_l10n_runtime_bridge",
			"slug": "w8_l10n_runtime_bridge",
			"aliases": ["l10n_runtime_bridge", "l10n_bridge", "pseudo_locale", "locale_switcher"],
			"kind": "scriptorium",
			"title": ScreenWords.w("codex.entry.l10n_runtime_bridge_pseudo"),
			"subtitle": ScreenWords.w("codex.entry.scriptorium_bridge_375"),
			"rollout": "W8",
			"group": "ui_craft",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.live_multilingual_scriptorium"),
			"field_notes": ScreenWords.w("codex.entry.accessible_from_the_main_menu"),
			"fog_hint": ScreenWords.w("codex.entry.toggle_the_en_pseudo_35_pill_on"),
			"tags": ["l10n", "l10n_runtime_bridge", "localization", "pseudo", "en", "icu", "scriptorium", "accessibility"],
			"badge_primary": ScreenWords.w("codex.entry.l10n_bridge"),
			"badge_secondary": ScreenWords.w("codex.entry.n_375_keys_35"),
			"accent_hex": "#3d586e",
			"meta": {
				"pillar_id": "l10n_bridge",
				"pillar_title": ScreenWords.w("codex.entry.l10n_runtime_bridge_g_35"),
				"sim_class": "L10nRuntimeBridge",
				"keys": ScreenWords.w("codex.entry.n_375_canonical_keys_19_icu"),
				"locales": ScreenWords.w("codex.entry.en_pseudo_35_hot_swap"),
				"milestone": ScreenWords.w("codex.entry.wave_8d"),
			},
		},
	]
	var n_w10_craft := _register_curated_wave_entries(c, w10_craft_specs)
	by_kind["realm_craft_landmarks"] = n_w10_craft
	total += n_w10_craft

	_chapter_stats["craftworks_total"] = total
	_chapter_stats["craftworks_by_kind"] = by_kind


# ---- Chapter IX: Civic & Livelihoods (22 Merged Agrarian, Civic, Medical, Judiciary & Martial Pillars) ----

func _index_civic_and_livelihoods() -> void:
	var by_kind: Dictionary = {}
	var total := 0
	var c := CHAPTER_LIVELIHOODS

	var n_faith := _register_pillar_dict_catalog(c, "monastery_ord", "monasteries", ScreenWords.w("codex.entry.monastic_abbeys"), "MonasticAbbeySim", "civic_faith", ScreenWords.w("codex.entry.monastic_order"), "#584673", MonasticAbbeySim.MONASTIC_ORDERS, MonasticAbbeySim.ORDER_SEQUENCE)
	n_faith += _register_pillar_dict_catalog(c, "university_fac", "universities", ScreenWords.w("codex.entry.scholastic_universities"), "UniversityScholasticSim", "civic_faith", ScreenWords.w("codex.entry.faculty"), "#43537a", UniversityScholasticSim.FACULTY_SPECS, UniversityScholasticSim.FACULTY_ORDER)
	n_faith += _register_pillar_dict_catalog(c, "cathedral_stg", "cathedrals", ScreenWords.w("codex.entry.cathedral_megaprojects"), "CathedralMegaprojectSim", "civic_faith", ScreenWords.w("codex.entry.cathedral_stage"), "#7d623b", CathedralMegaprojectSim.STAGE_SPECS, CathedralMegaprojectSim.STAGE_ORDER)
	by_kind["civic_faith"] = n_faith
	total += n_faith

	var n_med := _register_pillar_dict_catalog(c, "plague_malady", "medicine", ScreenWords.w("codex.entry.plague_physick"), "PlagueMedicineSim", "medicine", ScreenWords.w("codex.entry.malady"), "#7a3030", PlagueMedicineSim.MALADY_SPECS, PlagueMedicineSim.MALADY_ORDER, true)
	n_med += _register_pillar_dict_catalog(c, "bathhouse_arch", "baths", ScreenWords.w("codex.entry.thermal_bathhouses"), "ThermalBathhouseSim", "medicine", ScreenWords.w("codex.entry.bathhouse"), "#2d6f6e", ThermalBathhouseSim.ARCHETYPE_SPECS, ThermalBathhouseSim.ARCHETYPE_ORDER)
	by_kind["medicine"] = n_med
	total += n_med

	var n_law := _register_pillar_dict_catalog(c, "assize_case", "judiciary", ScreenWords.w("codex.entry.royal_assize_judiciary"), "RoyalAssizeSim", "governance", ScreenWords.w("codex.entry.assize_writ"), "#6b2e2e", RoyalAssizeSim.CASE_CLASSES)
	n_law += _register_pillar_dict_catalog(c, "cadastral_parcel", "cadastral", ScreenWords.w("codex.entry.cadastral_domesday_survey"), "CadastralDomesdaySim", "governance", ScreenWords.w("codex.entry.land_parcel"), "#6a5c34", CadastralDomesdaySim.PARCEL_CLASSES, CadastralDomesdaySim.PARCEL_CLASS_ORDER)
	n_law += _register_pillar_array_catalog(c, "mint_currency", "mint", ScreenWords.w("codex.entry.royal_mint_bullion"), "RoyalMintSim", "governance", ScreenWords.w("codex.entry.coinage"), "#9c7c28", RoyalMintSim.SOVEREIGN_CURRENCY_TEMPLATES)
	by_kind["governance"] = n_law
	total += n_law

	var n_mar := _register_pillar_dict_catalog(c, "chivalry_ord", "chivalry", ScreenWords.w("codex.entry.chivalric_orders"), "ChivalricOrderSim", "martial", ScreenWords.w("codex.entry.chivalric_order"), "#7f2828", ChivalricOrderSim.CHIVALRIC_ORDERS, ChivalricOrderSim.ORDER_SEQUENCE)
	n_mar += _register_pillar_dict_catalog(c, "archery_wpn", "archery", ScreenWords.w("codex.entry.shire_archery_militia"), "ArcheryMilitiaSim", "martial", ScreenWords.w("codex.entry.warbow"), "#5f4c2c", ArcheryMilitiaSim.WEAPON_SPECS)
	n_mar += _register_pillar_dict_catalog(c, "tourney_season", "tournaments", ScreenWords.w("codex.entry.grand_tournaments"), "GrandTournamentSim", "martial", "Tilt Circuit", "#8a4822", GrandTournamentSim.SEASON_SPECS, GrandTournamentSim.SEASON_CIRCUIT_ORDER)  # l10n: ok (the kind of entry, an id CodexWords reads)
	n_mar += _register_pillar_dict_catalog(c, "siege_fort", "fortifications", ScreenWords.w("codex.entry.siege_fortifications"), "SiegeFortificationSim", "martial", ScreenWords.w("codex.entry.fortification"), "#4e545c", SiegeFortificationSim.GRADE_SPECS, SiegeFortificationSim.GRADE_ORDER)
	by_kind["martial"] = n_mar
	total += n_mar

	var n_agr := _register_pillar_dict_catalog(c, "mills_fac", "mills", ScreenWords.w("codex.entry.hydropower_mills"), "HydropowerMillsSim", "agrarian", ScreenWords.w("codex.entry.watermill"), "#3d6952", HydropowerMillsSim.FACILITY_SPECS, HydropowerMillsSim.FACILITY_ORDER)
	n_agr += _register_pillar_dict_catalog(c, "saltworks_fish", "saltworks", ScreenWords.w("codex.entry.saltworks_fisheries"), "SaltworksFisherySim", "agrarian", ScreenWords.w("codex.entry.fishery_catch"), "#336278", SaltworksFisherySim.FISH_SPECIES_SPECS)
	n_agr += _register_pillar_dict_catalog(c, "viticulture_terr", "viticulture", ScreenWords.w("codex.entry.viticulture_estates"), "ViticultureSim", "agrarian", "Vineyard Terroir", "#6e2e46", ViticultureSim.TERROIR_SPECS, ViticultureSim.TERROIR_ORDER)  # l10n: ok (the kind of entry, an id CodexWords reads)
	n_agr += _register_pillar_dict_catalog(c, "polder_crop", "polders", ScreenWords.w("codex.entry.coastal_polders"), "PolderDykeSim", "agrarian", ScreenWords.w("codex.entry.polder_crop"), "#3a6e4c", PolderDykeSim.CROP_SPECS)
	n_agr += _register_pillar_dict_catalog(c, "orangery_cult", "orangeries", ScreenWords.w("codex.entry.botanical_orangeries"), "BotanicalOrangerySim", "agrarian", "Citrus Cultivar", "#b56a24", BotanicalOrangerySim.CULTIVAR_SPECS, BotanicalOrangerySim.CULTIVAR_ORDER)  # l10n: ok (the kind of entry, an id CodexWords reads)
	n_agr += _register_pillar_array_catalog(c, "amber_site", "amber", ScreenWords.w("codex.entry.baltic_amber_coral"), "AmberCoralSim", "agrarian", ScreenWords.w("codex.entry.amber_strand"), "#a86b1e", AmberCoralSim.SITE_ARCHETYPES)
	by_kind["agrarian"] = n_agr
	total += n_agr

	var n_pro := _register_pillar_dict_catalog(c, "apiary_honey", "apiaries", ScreenWords.w("codex.entry.royal_apiaries"), "RoyalApiarySim", "provisions", "Apiary Honey", "#b58624", RoyalApiarySim.HONEY_FLORA_SPECS, RoyalApiarySim.HONEY_FLORA_ORDER)  # l10n: ok (the kind of entry, an id CodexWords reads)
	n_pro += _register_pillar_dict_catalog(c, "apiary_spice", "apiaries", ScreenWords.w("codex.entry.royal_apiaries"), "RoyalApiarySim", "provisions", ScreenWords.w("codex.entry.metheglin_spice"), "#b58624", RoyalApiarySim.METHEGLIN_SPICE_SPECS, RoyalApiarySim.METHEGLIN_SPICE_ORDER)
	n_pro += _register_pillar_dict_catalog(c, "icehouse_sorb", "icehouses", ScreenWords.w("codex.entry.royal_icehouses"), "RoyalIcehouseSim", "provisions", ScreenWords.w("codex.entry.sorbetto"), "#467594", RoyalIcehouseSim.SORBETTO_FLAVOR_SPECS)
	n_pro += _register_pillar_dict_catalog(c, "distillery_kiln", "distilleries", ScreenWords.w("codex.entry.highland_distilleries"), "DistilleryAquavitaeSim", "provisions", ScreenWords.w("codex.entry.aquavitae"), "#874e26", DistilleryAquavitaeSim.DISTILLERY_SPECS, DistilleryAquavitaeSim.DISTILLERY_ORDER)
	n_pro += _register_pillar_dict_catalog(c, "distillery_bot", "distilleries", ScreenWords.w("codex.entry.highland_distilleries"), "DistilleryAquavitaeSim", "provisions", ScreenWords.w("codex.entry.distillate_herb"), "#874e26", DistilleryAquavitaeSim.BOTANICAL_SPECS, DistilleryAquavitaeSim.BOTANICAL_ORDER)
	n_pro += _register_pillar_dict_catalog(c, "banquet_toxin", "banquets", ScreenWords.w("codex.entry.royal_banquets_tasters"), "RoyalBanquetSim", "provisions", ScreenWords.w("codex.entry.court_toxin"), "#692842", RoyalBanquetSim.TOXIN_PROFILES, [], true)
	by_kind["provisions"] = n_pro
	total += n_pro

	# Wave 6 Interactive Mechanics: Tactile Combat Feel (Stances, Guards & Weapons)
	var n_cbt := _register_pillar_dict_catalog(c, "combat_guard", "combat_feel", ScreenWords.w("codex.entry.tactile_duel_stances_guards"), "CombatFeelDirector", "combat_feel", ScreenWords.w("codex.entry.duel_guard"), "#8c382e", CombatFeelDirector.TELEGRAPH_SPECS, CombatFeelDirector.TELEGRAPH_ARCS, false, "W6")
	n_cbt += _register_pillar_dict_catalog(c, "combat_weapon", "combat_feel", ScreenWords.w("codex.entry.tactile_weapon_families"), "CombatFeelDirector", "combat_feel", "Weapon Class", "#78442a", CombatFeelDirector.WEAPON_SPECS, CombatFeelDirector.WEAPON_FAMILIES, false, "W6")  # l10n: ok (the kind of entry, an id CodexWords reads)
	by_kind["combat_feel"] = n_cbt
	total += n_cbt

	# Wave 6 Interactive Mechanics: Sworn Companion Retinue (6 Archetypes & 5 Formations)
	var n_ret := _register_pillar_dict_catalog(c, "retinue_arch", "companion_retinue", ScreenWords.w("codex.entry.sworn_retinue_archetypes"), "CompanionRetinueSim", "companion_retinue", "Retinue Companion", "#3d5e7a", CompanionRetinueSim.ARCHETYPE_DEFS, CompanionRetinueSim.ARCHETYPE_ORDER, false, "W6")  # l10n: ok (the kind of entry, an id CodexWords reads)
	n_ret += _register_pillar_dict_catalog(c, "retinue_form", "companion_retinue", ScreenWords.w("codex.entry.tactical_retinue_formations"), "CompanionRetinueSim", "companion_retinue", ScreenWords.w("codex.entry.party_formation"), "#49694a", CompanionRetinueSim.FORMATION_DEFS, CompanionRetinueSim.FORMATION_ORDER, false, "W6")
	by_kind["companion_retinue"] = n_ret
	total += n_ret

	# Wave 6 Interactive Mechanics: Wilderness Campcraft (8 Hearth Recipes & 4 Shelters)
	var n_cmp := _register_pillar_dict_catalog(c, "camp_recipe", "campcraft", ScreenWords.w("codex.entry.campfire_hearth_recipes"), "CampcraftHearthSim", "campcraft", ScreenWords.w("codex.entry.hearth_recipe"), "#a65d28", CampcraftHearthSim.RECIPE_SPECS, CampcraftHearthSim.RECIPES, false, "W6")
	n_cmp += _register_pillar_dict_catalog(c, "camp_shelter", "campcraft", ScreenWords.w("codex.entry.wilderness_camp_shelters"), "CampcraftHearthSim", "campcraft", ScreenWords.w("codex.entry.camp_shelter"), "#6b5438", CampcraftHearthSim.SHELTER_SPECS, CampcraftHearthSim.SHELTER_TIERS, false, "W6")
	by_kind["campcraft"] = n_cmp
	total += n_cmp

	# Wave 7-10 Playable Realm Civic Stations, Fair Events, Hearthside Arts & Crypt Duels (10)
	var w10_live_specs: Array[Dictionary] = [
		{
			"id": "livel:w7_sparring_ring",
			"slug": "w7_sparring_ring",
			"aliases": ["sparring_ring", "tilting_pell", "captains_tilting_pell"],
			"kind": "combat_feel",
			"title": ScreenWords.w("codex.entry.captains_tilting_pell_sparring"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_directional"),
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.sawdust_strewn_timber_sparring"),
			"field_notes": ScreenWords.w("codex.entry.presided_over_by_the_valleys"),
			"fog_hint": ScreenWords.w("codex.entry.look_for_the_banded_oak_pell"),
			"tags": ["valley", "living_valley", "sparring_ring", "pell", "parry", "riposte", "combat", "station"],
			"badge_primary": ScreenWords.w("codex.entry.valley_station"),
			"badge_secondary": ScreenWords.w("codex.entry.duel_ring"),
			"accent_hex": "#8c382e",
			"meta": {
				"pillar_id": "combat_feel",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_rpg_stations"),
				"sim_class": "ValleyActivityStations",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"drills": ScreenWords.w("codex.entry.perfect_parry_riposte_g_33_arcs"),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "livel:w7_travellers_hearth",
			"slug": "w7_travellers_hearth",
			"aliases": ["travellers_hearth", "travellers_campfire", "campfire_cauldron"],
			"kind": "campcraft",
			"title": ScreenWords.w("codex.entry.travellers_campfire_cauldron"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_oak_hearth"),
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.ringed_stone_campfire_and_iron"),
			"field_notes": ScreenWords.w("codex.entry.beside_the_travellers_campfire"),
			"fog_hint": ScreenWords.w("codex.entry.follow_the_scent_of_oak_smoke"),
			"tags": ["valley", "living_valley", "travellers_hearth", "campfire", "cauldron", "pottage", "campcraft", "station"],
			"badge_primary": ScreenWords.w("codex.entry.valley_station"),
			"badge_secondary": ScreenWords.w("codex.entry.campcraft"),
			"accent_hex": "#a65d28",
			"meta": {
				"pillar_id": "campcraft",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_rpg_stations"),
				"sim_class": "ValleyActivityStations",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"actions": ScreenWords.w("codex.entry.stoke_oak_venison_pottage_hone"),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "livel:w7_war_council_table",
			"slug": "w7_war_council_table",
			"aliases": ["war_council_table", "retinue_banner", "sworn_retinue_map_table"],
			"kind": "companion_retinue",
			"title": ScreenWords.w("codex.entry.sworn_retinue_banner_map_table"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_tactical"),
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.painted_oak_campaign_table"),
			"field_notes": ScreenWords.w("codex.entry.backed_live_by"),
			"fog_hint": ScreenWords.w("codex.entry.find_the_crimson_command"),
			"tags": ["valley", "living_valley", "war_council", "retinue", "formations", "rally_horn", "companions", "station"],
			"badge_primary": ScreenWords.w("codex.entry.valley_station"),
			"badge_secondary": ScreenWords.w("codex.entry.war_council"),
			"accent_hex": "#7f2828",
			"meta": {
				"pillar_id": "companion_retinue",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_rpg_stations"),
				"sim_class": "ValleyActivityStations",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"orders": ScreenWords.w("codex.entry.shield_wall_wedge_ambush"),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "livel:w7_hamlet_notice_market",
			"slug": "w7_hamlet_notice_market",
			"aliases": ["hamlet_notice_board", "village_notice_board", "canopied_market_stall", "hamlet_market_stall", "grain_slate"],
			"kind": "governance",
			"title": ScreenWords.w("codex.entry.notice_board_canopied_market", {"hn": _HN}),
			"subtitle": ScreenWords.w("codex.entry.rumour_contracts_live_5_staple", {"ht": _HT}),
			"rollout": "W7",
			"group": "hamlet_stations",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.s_civic_square_hub_combining", {"ht": _HT}),
			"field_notes": ScreenWords.raw("codex.entry.pinned_under_a_shingled_eaves", {"hn": _HN}),
			"fog_hint": ScreenWords.w("codex.entry.walk_s_central_square_to", {"ht": _HT}),
			"tags": ["hamlet", "belorgard", "notice_board", "market_stall", "grain_slate", "bounties", "staples", "trade"],
			"badge_primary": ScreenWords.w("codex.entry.hamlet_civic"),
			"badge_secondary": ScreenWords.w("codex.entry.market_writs"),
			"accent_hex": "#346050",
			"meta": {
				"pillar_id": "hamlet_stations",
				"pillar_title": ScreenWords.w("codex.entry.village_stations", {"hn": _HN}),
				"sim_class": "HamletActivityStations",
				"realm": "%s" % _HT,
				"staples": ScreenWords.w("codex.entry.grain_timber_meat_wool_iron"),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "livel:w9_hamlet_town_crier",
			"slug": "w9_hamlet_town_crier",
			"aliases": ["town_crier", "proclamation_bell", "belorgard_town_crier", "courtyard_goose_hound"],
			"kind": "governance",
			"title": ScreenWords.w("codex.entry.town_crier_proclamation_bell", {"hn": _HN}),
			"subtitle": ScreenWords.w("codex.entry.seasonal_fair_decrees_charity", {"ht": _HT}),
			"rollout": "W9",
			"group": "hamlet_fair",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.crimson_and_ochre_tabard_town", {"hn": _HN}),
			"field_notes": ScreenWords.w("codex.entry.pacing_a_measured_square_around", {"hn": _HN, "money": VoiceWords.money(HamletLivingEvents.CHARITY_DONATION_SILVER), "hn2": _HN}),
			"fog_hint": ScreenWords.w("codex.entry.listen_for_a_brass_hand_bell", {"ht": _HT}),
			"tags": ["hamlet", "belorgard", "town_crier", "proclamation", "charity_box", "fair", "goose", "hound"],
			"badge_primary": ScreenWords.w("codex.entry.seasonal_fair"),
			"badge_secondary": ScreenWords.w("codex.entry.town_crier"),
			"accent_hex": "#9b3d1e",
			"meta": {
				"pillar_id": "hamlet_living_events",
				"pillar_title": ScreenWords.w("codex.entry.seasonal_fair_2", {"hn": _HN}),
				"sim_class": "HamletLivingEvents",
				"realm": "%s" % _HT,
				"goodwill": ScreenWords.w("codex.entry.charity_box_15_goodwill_goose"),
				"milestone": ScreenWords.w("codex.entry.wave_9a"),
			},
		},
		{
			"id": "livel:w9_hamlet_archery_butts",
			"slug": "w9_hamlet_archery_butts",
			"aliases": ["archery_butts", "fairground_shoot", "belorgard_archery_butts", "marksman_ribbon"],
			"kind": "martial",
			"title": ScreenWords.w("codex.entry.archery_butts_fairground_shoot", {"hn": _HN}),
			"subtitle": ScreenWords.w("codex.entry.n_3_arrow_shire_militia_shoot", {"ht": _HT}),
			"rollout": "W9",
			"group": "hamlet_fair",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.woven_straw_target_butt_mounted"),
			"field_notes": ScreenWords.w("codex.entry.backed_live_by_2", {"hn": _HN, "money": VoiceWords.money(HamletLivingEvents.ARCHERY_ENTRY_SILVER)}),
			"fog_hint": ScreenWords.w("codex.entry.spot_the_concentric_red_and", {"ht": _HT}),
			"tags": ["hamlet", "belorgard", "archery_butts", "fairground", "archery", "marksman", "ribbon", "militia"],
			"badge_primary": ScreenWords.w("codex.entry.seasonal_fair"),
			"badge_secondary": ScreenWords.w("codex.entry.n_3_arrow_shoot"),
			"accent_hex": "#5f4c2c",
			"meta": {
				"pillar_id": "hamlet_living_events",
				"pillar_title": ScreenWords.w("codex.entry.seasonal_fair_2", {"hn": _HN}),
				"sim_class": "HamletLivingEvents",
				"realm": "%s" % _HT,
				"contest": ScreenWords.w("codex.entry.n_5s_entry_3_arrows_marksman"),
				"milestone": ScreenWords.w("codex.entry.wave_9a"),
			},
		},
		{
			"id": "livel:w8_taproom_kettle",
			"slug": "w8_taproom_kettle",
			"aliases": ["taproom_kettle", "mead_cask", "taproom_hearth", "spiced_hearth_ale", "mutton_stew"],
			"kind": "provisions",
			"title": ScreenWords.w("codex.entry.taproom_kettle_mead_cask"),
			"subtitle": ScreenWords.w("codex.entry.the_sunken_flagon_inn_spiced"),
			"rollout": "W8",
			"group": "inn_activities",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.steaming_copper_hearth_kettle"),
			"field_notes": ScreenWords.w("codex.entry.at_the_taproom_kettle_and_mead", {"money": VoiceWords.money(InnHearthActivities.PRICE_SPICED_ALE), "money2": VoiceWords.money(InnHearthActivities.PRICE_MUTTON_STEW), "money3": VoiceWords.money(InnHearthActivities.PRICE_BUY_ROUND)}),
			"fog_hint": ScreenWords.w("codex.entry.approach_the_steaming_hearth"),
			"tags": ["inn", "sunken_flagon", "taproom", "kettle", "mead", "spiced_ale", "mutton_stew", "marta"],
			"badge_primary": ScreenWords.w("codex.entry.tavern_hearth"),
			"badge_secondary": ScreenWords.w("codex.entry.sunken_flagon"),
			"accent_hex": "#9b3d1e",
			"meta": {
				"pillar_id": "inn_activities",
				"pillar_title": ScreenWords.w("codex.entry.sunken_flagon_hearthside_arts"),
				"sim_class": "InnHearthActivities",
				"realm": ScreenWords.w("codex.entry.the_sunken_flagon_inn"),
				"fare": ScreenWords.w("codex.entry.spiced_ale_3s_mutton_stew_6s"),
				"milestone": ScreenWords.w("codex.entry.wave_8c"),
			},
		},
		{
			"id": "livel:w8_flagon_bounty_guestbook",
			"slug": "w8_flagon_bounty_guestbook",
			"aliases": ["bounty_post", "flagon_bounty_post", "guest_book", "wayfarer_chest", "flagon_guest_book"],
			"kind": "governance",
			"title": ScreenWords.w("codex.entry.flagon_bounty_post_guest_book"),
			"subtitle": ScreenWords.w("codex.entry.the_sunken_flagon_inn_valley"),
			"rollout": "W10",
			"group": "inn_activities",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.the_sunken_flagons_doorway"),
			"field_notes": ScreenWords.w("codex.entry.pinned_with_belorgard_road_salt", {"money": VoiceWords.money(InnHearthActivities.PROVISION_SILVER_STIPEND)}),
			"fog_hint": ScreenWords.w("codex.entry.check_the_pinned_timber_bounty"),
			"tags": ["inn", "sunken_flagon", "bounty_post", "guest_book", "wayfarer_chest", "contracts", "rumours"],
			"badge_primary": ScreenWords.w("codex.entry.inn_ledger"),
			"badge_secondary": ScreenWords.w("codex.entry.bounties_chest"),
			"accent_hex": "#7a2a22",
			"meta": {
				"pillar_id": "inn_activities",
				"pillar_title": ScreenWords.w("codex.entry.sunken_flagon_hearthside_arts"),
				"sim_class": "InnHearthActivities",
				"realm": ScreenWords.w("codex.entry.the_sunken_flagon_inn"),
				"services": ScreenWords.w("codex.entry.valley_contracts_guest_book"),
				"milestone": ScreenWords.w("codex.entry.wave_8c_10b"),
			},
		},
		{
			"id": "livel:w10_travelling_peddler_pack",
			"slug": "w10_travelling_peddler_pack",
			"aliases": ["travelling_peddler_pack", "peddler_pack", "fireside_peddler"],
			"kind": "provisions",
			"title": ScreenWords.w("codex.entry.travelling_peddlers_pack"),
			"subtitle": ScreenWords.w("codex.entry.the_sunken_flagon_inn_fireside_2"),
			"rollout": "W10",
			"group": "inn_activities",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.strapped_ashwood_merchants_pack"),
			"field_notes": ScreenWords.w("codex.entry.whenever_evening_frost_closes"),
			"fog_hint": ScreenWords.w("codex.entry.look_for_a_canvas_wrapped"),
			"tags": ["inn", "sunken_flagon", "peddler", "peddler_pack", "barter", "curios", "hearthside"],
			"badge_primary": ScreenWords.w("codex.entry.fireside_trade"),
			"badge_secondary": ScreenWords.w("codex.entry.sunken_flagon"),
			"accent_hex": "#8c6227",
			"meta": {
				"pillar_id": "inn_hearthside_w10",
				"pillar_title": ScreenWords.w("codex.entry.sunken_flagon_hearthside_arts"),
				"sim_class": "InnHearthActivities",
				"realm": ScreenWords.w("codex.entry.the_sunken_flagon_inn"),
				"wares": ScreenWords.w("codex.entry.road_curios_spices_tapers"),
				"milestone": ScreenWords.w("codex.entry.wave_10b"),
			},
		},
		{
			"id": "livel:w8_vault_warden_duel",
			"slug": "w8_vault_warden_duel",
			"aliases": ["vault_warden", "vault_warden_duel", "crypt_sentinel", "iron_seal"],
			"kind": "combat_feel",
			"title": ScreenWords.w("codex.entry.vault_warden_crypt_sentinel"),
			"subtitle": ScreenWords.w("codex.entry.sunken_vault_dungeon_armoured"),
			"rollout": "W8",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": ScreenWords.w("codex.entry.towering_stone_and_iron_crypt"),
			"field_notes": ScreenWords.w("codex.entry.speaking_to_the_vault_warden"),
			"fog_hint": ScreenWords.w("codex.entry.seek_the_amber_visored_armoured"),
			"tags": ["dungeon", "sunken_vault", "vault_warden", "crypt_sentinel", "duel", "parry", "iron_seal", "boss"],
			"badge_primary": ScreenWords.w("codex.entry.crypt_duel"),
			"badge_secondary": ScreenWords.w("codex.entry.iron_seal_450p"),
			"accent_hex": "#7f2424",
			"meta": {
				"pillar_id": "dungeon_hazards",
				"pillar_title": ScreenWords.w("codex.entry.sunken_vault_guardian"),
				"sim_class": "DungeonHazardsWarden",
				"realm": ScreenWords.w("codex.entry.the_sunken_vault_dungeon"),
				"reward": ScreenWords.w("codex.entry.the_wardens_iron_seal"),
				"milestone": ScreenWords.w("codex.entry.wave_8b"),
			},
		},
	]
	var n_w10_live := _register_curated_wave_entries(c, w10_live_specs)
	by_kind["realm_civic_activities"] = n_w10_live
	total += n_w10_live

	_chapter_stats["livelihoods_total"] = total
	_chapter_stats["livelihoods_by_kind"] = by_kind


# ---- Chapter X: Wayfaring, Seas & Almanac (12 Travel/Maritime/Spectacle Pillars + Calendar + 146 Audio) ----

func _index_wayfaring_and_almanac(data_dir: String) -> void:
	var by_kind: Dictionary = {}
	var total := 0
	var c := CHAPTER_ALMANAC

	var n_sea := _register_pillar_dict_catalog(c, "shipyard_hull", "shipyards", ScreenWords.w("codex.entry.shipyards_armadas"), "ShipyardArmadaSim", "maritime", ScreenWords.w("codex.entry.warship_class"), "#295473", ShipyardArmadaSim.VESSEL_SPECS, ShipyardArmadaSim.VESSEL_CLASS_ORDER)
	n_sea += _register_pillar_dict_catalog(c, "salvage_wreck", "salvage", ScreenWords.w("codex.entry.shipwreck_salvage"), "ShipwreckSalvageSim", "maritime", ScreenWords.w("codex.entry.sunken_wreck"), "#2e4c63", ShipwreckSalvageSim.WRECK_ARCHETYPES, ShipwreckSalvageSim.WRECK_ARCHETYPE_ORDER)
	n_sea += _register_pillar_array_catalog(c, "canal_corridor", "canals", ScreenWords.w("codex.entry.pound_lock_canals"), "CanalLocksSim", "maritime", "Canal Reach", "#35667a", CanalLocksSim.CORRIDOR_ARCHETYPES)  # l10n: ok (the kind of entry, an id CodexWords reads)
	by_kind["maritime"] = n_sea
	total += n_sea

	var n_way := _register_pillar_array_catalog(c, "postroad_disp", "postroads", ScreenWords.w("codex.entry.post_roads_couriers"), "PostRoadsSim", "wayfaring", ScreenWords.w("codex.entry.post_dispatch"), "#755832", PostRoadsSim.VALID_DISPATCH_KINDS)
	n_way += _register_pillar_dict_catalog(c, "expedition_th", "expeditions", ScreenWords.w("codex.entry.wilderness_expeditions"), "WildernessExpeditionSim", "wayfaring", "Expedition Theatre", "#4a633b", WildernessExpeditionSim.THEATRE_SPECS, WildernessExpeditionSim.VALID_THEATRES)  # l10n: ok (the kind of entry, an id CodexWords reads)
	n_way += _register_pillar_dict_catalog(c, "signal_fuel", "signals", ScreenWords.w("codex.entry.signal_beacons_relays"), "SignalRelaySim", "wayfaring", ScreenWords.w("codex.entry.beacon_fuel"), "#a65522", SignalRelaySim.FUEL_SPECS, SignalRelaySim.VALID_FUEL_KINDS)
	n_way += _register_pillar_dict_catalog(c, "caravanserai_st", "caravanserai", ScreenWords.w("codex.entry.caravanserais_silk"), "CaravanseraiSim", "wayfaring", ScreenWords.w("codex.entry.caravanserai"), "#94682b", CaravanseraiSim.STATION_ARCHETYPES, CaravanseraiSim.STATION_ARCHETYPE_ORDER)
	n_way += _register_pillar_dict_catalog(c, "caravanserai_lux", "caravanserai", ScreenWords.w("codex.entry.caravanserais_silk"), "CaravanseraiSim", "wayfaring", ScreenWords.w("codex.entry.silk_road_good"), "#94682b", CaravanseraiSim.LUXURY_GOODS, CaravanseraiSim.LUXURY_GOOD_ORDER)
	n_way += _register_pillar_array_catalog(c, "bridge_mortar", "bridges", ScreenWords.w("codex.entry.stone_bridges_pontage"), "StoneBridgeSim", "wayfaring", ScreenWords.w("codex.entry.bridge_masonry"), "#6b6257", StoneBridgeSim.VALID_MORTAR_KINDS)
	n_way += _register_pillar_array_catalog(c, "alpine_pass", "alpine", ScreenWords.w("codex.entry.alpine_hospices"), "AlpineHospiceSim", "wayfaring", ScreenWords.w("codex.entry.alpine_pass"), "#486882", AlpineHospiceSim.PASS_ARCHETYPES)
	by_kind["wayfaring"] = n_way
	total += n_way

	var n_spec := _register_pillar_dict_catalog(c, "troupe_arch", "troupes", ScreenWords.w("codex.entry.travelling_troupes"), "TravellingTroupeSim", "spectacle", ScreenWords.w("codex.entry.troupe_role"), "#8c3b5b", TravellingTroupeSim.ARCHETYPE_SPECS, TravellingTroupeSim.VALID_ARCHETYPES)
	n_spec += _register_pillar_dict_catalog(c, "troupe_genre", "troupes", ScreenWords.w("codex.entry.travelling_troupes"), "TravellingTroupeSim", "spectacle", ScreenWords.w("codex.entry.stage_genre"), "#8c3b5b", TravellingTroupeSim.GENRE_SPECS, TravellingTroupeSim.VALID_GENRES)
	n_spec += _register_pillar_dict_catalog(c, "menagerie_sp", "menagerie", ScreenWords.w("codex.entry.royal_menageries"), "RoyalMenagerieSim", "spectacle", ScreenWords.w("codex.entry.exotic_beast"), "#7a5324", RoyalMenagerieSim.EXOTIC_SPECIES, RoyalMenagerieSim.ALL_SPECIES_IDS)
	n_spec += _register_pillar_dict_catalog(c, "pageant_carn", "pageants", ScreenWords.w("codex.entry.royal_pageants_fireworks"), "PageantFireworksSim", "spectacle", ScreenWords.w("codex.entry.pageant"), "#9c4034", PageantFireworksSim.CARNIVAL_SPECS, PageantFireworksSim.CARNIVAL_ORDER)
	n_spec += _register_pillar_dict_catalog(c, "pageant_pyro", "pageants", ScreenWords.w("codex.entry.royal_pageants_fireworks"), "PageantFireworksSim", "spectacle", ScreenWords.w("codex.entry.pyrotechnic"), "#9c4034", PageantFireworksSim.PYRO_SPECS, PageantFireworksSim.PYRO_ORDER)
	by_kind["spectacle"] = n_spec
	total += n_spec

	# Calendar & Festival Almanac entries (live from CalendarSeasonHud + data/cultures/_observances.json)
	var n_cal := 0
	for s_idx in CalendarSeasonHud.SEASONS.size():
		var sname := CalendarSeasonHud.SEASONS[s_idx]
		var months: Array = CalendarSeasonHud.season_months(sname)
		var m_str := ", ".join(months)
		var eid := "alman:season_%s" % sname.to_lower()
		if not _entries.has(eid):
			_register_entry({
				"id": eid,
				"slug": "season_%s" % sname.to_lower(),
				"aliases": [sname.to_lower(), "almanac_" + sname.to_lower()],
				"chapter": c,
				"kind": "calendar",
				"title": ScreenWords.w("codex.entry.quarter", {"sname": sname, "m_str": m_str}),
				"subtitle": ScreenWords.w("codex.entry.calendar_almanac_g_48_90_days_3"),
				"rollout": "W5",
				"group": "calendar_almanac",
				"dark": false,
				"summary": ScreenWords.w("codex.entry.canonical_90_day_realm_season", {"m_str": m_str}),
				"field_notes": ScreenWords.w("codex.entry.season_index_4_months_30_days", {"s_idx": s_idx + 1, "m_str": m_str}),
				"fog_hint": ScreenWords.w("codex.entry.canonical_realm_seasonal", {"sname": sname}),
				"tags": [c, "calendar", "season", sname.to_lower(), "g48", "W5"],
				"badge_primary": ScreenWords.w("codex.entry.season_almanac"),
				"badge_secondary": sname,
				"accent_hex": String(CalendarSeasonHud.SEASON_ACCENT_HEX.get(sname, "#6fa868")),
				"meta": {"pillar_id": "calendar_almanac", "pillar_title": ScreenWords.w("codex.entry.calendar_almanac_g_48"), "sim_class": "CalendarSeasonHud", "season": sname, "months": m_str, "days": 90},
			})
			n_cal += 1

	var obs_raw: Variant = _read_json_abs(data_dir, "cultures/_observances.json")
	if obs_raw is Dictionary and (obs_raw as Dictionary).get("kinds") is Dictionary:
		var okinds: Dictionary = (obs_raw as Dictionary)["kinds"] as Dictionary
		var ocyc: Dictionary = (obs_raw as Dictionary).get("cycle_days", {}) as Dictionary
		for ok: String in _sorted_str_keys(okinds):
			var orow: Dictionary = okinds[ok] as Dictionary
			var cyc := int(ocyc.get(ok, 7))
			var dur_h := int(orow.get("duration_h", 6))
			var vis := String(orow.get("visible", ScreenWords.w("codex.entry.settlement_civic_gathering")))
			var eid := "alman:observance_%s" % _slugify(ok)
			if not _entries.has(eid):
				_register_entry({
					"id": eid,
					"slug": "observance_%s" % _slugify(ok),
					"aliases": [ok.to_lower()],
					"chapter": c,
					"kind": "calendar",
					"title": ScreenWords.w("codex.entry.observance", {"titleize_slug": _titleize_slug(ok)}),
					"subtitle": ScreenWords.w("codex.entry.settlement_observance_every", {"cyc": cyc, "dur_h": dur_h}),
					"rollout": "W5",
					"group": "calendar_almanac",
					"dark": false,
					"summary": ScreenWords.w("codex.entry.recurring_day_cultural", {"cyc": cyc, "vis": vis}),
					"field_notes": ScreenWords.w("codex.entry.cycle_every_days_duration_hours", {"cyc": cyc, "dur_h": dur_h, "vis": vis}),
					"fog_hint": ScreenWords.w("codex.entry.local_civic_observance_from"),
					"tags": [c, "calendar", "observance", ok, "W5"],
					"badge_primary": ScreenWords.w("codex.entry.observance_2"),
					"badge_secondary": ScreenWords.w("codex.entry.every_d", {"cyc": cyc}),
					"accent_hex": "#8c6d36",
					"meta": {"pillar_id": "calendar_almanac", "pillar_title": ScreenWords.w("codex.entry.calendar_almanac_g_48"), "sim_class": "CalendarSeasonHud", "cycle_days": cyc, "duration_h": dur_h},
				})
				n_cal += 1
	by_kind["calendar"] = n_cal
	total += n_cal

	# Audio SoundBank Atlas (live indexed from game/audio/sounds.json -> 146/146 on-disk MP3s)
	var n_aud := 0
	var aud_total_cues := 0
	var sjson_path := SoundBank.DEFAULT_SOUNDS_JSON
	if FileAccess.file_exists(sjson_path):
		var parsed_s: Variant = JSON.parse_string(FileAccess.get_file_as_string(sjson_path))
		if parsed_s is Dictionary and (parsed_s as Dictionary).get("sounds") is Array:
			var by_cat: Dictionary = {}
			for item_v in ((parsed_s as Dictionary)["sounds"] as Array):
				if not (item_v is Dictionary):
					continue
				var sd: Dictionary = item_v as Dictionary
				var cname := String(sd.get("name", ""))
				if cname == "":
					continue
				aud_total_cues += 1
				var cat := String(sd.get("category", "")).strip_edges().to_lower()
				if cat == "":
					var kd := String(sd.get("kind", "sfx")).strip_edges().to_lower()
					cat = "music_themes" if kd == "music" else ("studio_ambience" if kd == "amb" else "studio_foley")
				if not by_cat.has(cat):
					by_cat[cat] = []
				(by_cat[cat] as Array).append(cname)
			for cat_k: String in _sorted_str_keys(by_cat):
				var clist: Array = by_cat[cat_k] as Array
				clist.sort()
				var eid := "alman:audio_%s" % _slugify(cat_k)
				if not _entries.has(eid):
					var sample_s := ", ".join(clist.slice(0, 6))
					_register_entry({
						"id": eid,
						"slug": "audio_%s" % _slugify(cat_k),
						"aliases": ["soundbank_" + cat_k, cat_k + "_audio"],
						"chapter": c,
						"kind": "audio",
						"title": ScreenWords.w("codex.entry.soundbank_cues", {"titleize_slug": _titleize_slug(cat_k), "clist": clist.size()}),
						"subtitle": ScreenWords.w("codex.entry.job_034_live_mp3_pack_on_disk", {"clist": clist.size()}),
						"rollout": "W5",
						"group": "audio_pack",
						"dark": false,
						"summary": ScreenWords.w("codex.entry.live_acoustic_cue_bank_on_disk", {"titleize_slug": _titleize_slug(cat_k), "clist": clist.size()}),
						"field_notes": ScreenWords.w("codex.entry.category_registered_on_disk", {"titleize_slug": _titleize_slug(cat_k), "clist": clist.size(), "aud_total_cues": int(aud_total_cues), "sample_s": sample_s}),
						"fog_hint": ScreenWords.w("codex.entry.audio_cue_bank_registered_in"),
						"tags": [c, "audio", "soundbank", cat_k, "job034", "W5"],
						"badge_primary": ScreenWords.w("codex.entry.audio_bank"),
						"badge_secondary": ScreenWords.w("codex.entry.mp3s", {"clist": clist.size()}),
						"accent_hex": "#3d5e7a",
						"meta": {"pillar_id": "audio_pack", "pillar_title": ScreenWords.w("codex.entry.soundbank_146_146_job_034"), "sim_class": "SoundBank", "category": cat_k, "cue_count": clist.size(), "total_bank_cues": aud_total_cues},
					})
					n_aud += 1
	by_kind["audio"] = n_aud
	total += n_aud

	# Wave 6 Interactive Mechanics: 6-Biome Food-Webs & G-33 Tracking Spoor (WildlifeEcologySim)
	var n_eco := _register_pillar_dict_catalog(c, "eco_foodweb", "wildlife_ecology", ScreenWords.w("codex.entry.living_biome_food_webs"), "WildlifeEcologySim", "wildlife_ecology", "Biome Food-Web", "#2f6b48", WildlifeEcologySim.BIOME_DEFS, WildlifeEcologySim.BIOME_ORDER, false, "W6")  # l10n: ok (the kind of entry, an id CodexWords reads)
	n_eco += _register_pillar_dict_catalog(c, "eco_spoor", "wildlife_ecology", ScreenWords.w("codex.entry.hunters_g_33_tracking_spoor"), "WildlifeEcologySim", "wildlife_ecology", ScreenWords.w("codex.entry.tracking_spoor"), "#5b6e34", WildlifeEcologySim.SPOOR_GLYPHS, [], false, "W6")
	by_kind["wildlife_ecology"] = n_eco
	total += n_eco

	# Optional dynamic Horsemanship & Stables indexing if present in the build
	var horse_script_path := "res://travel/horsemanship/horsemanship_stables_sim.gd"
	if ResourceLoader.exists(horse_script_path):
		var h_scr: Variant = ResourceLoader.load(horse_script_path)
		if h_scr is Script:
			var h_consts := (h_scr as Script).get_script_constant_map()
			var n_horse := 0
			for ck: String in ["BREED_SPECS", "MOUNT_SPECS", "GAIT_SPECS"]:
				if h_consts.has(ck) and h_consts[ck] is Dictionary:
					n_horse += _register_pillar_dict_catalog(c, "horse_" + ck.to_lower(), "horsemanship", ScreenWords.w("codex.entry.horsemanship_stables"), "HorsemanshipStablesSim", "horsemanship", ScreenWords.w("codex.entry.horsemanship"), "#7a5328", h_consts[ck] as Dictionary, [], false, "W6")
			if n_horse > 0:
				by_kind["horsemanship"] = n_horse
				total += n_horse

	# Wave 7-10 Cross-Realm Waypost, Stables, Road Encounters, Wilderness Sites & Perf Telemetry (10)
	var w10_alm_specs: Array[Dictionary] = [
		{
			"id": "alman:w9_cross_realm_waypost",
			"slug": "w9_cross_realm_waypost",
			"aliases": ["cross_realm_waypost", "waypost", "carriage_routes", "realm_travel_signpost", "f7_waypost"],
			"kind": "wayfaring",
			"title": ScreenWords.raw("codex.entry.cross_realm_waypost_carriage"),
			"subtitle": ScreenWords.w("codex.entry.all_4_playable_realms_4_arm"),
			"rollout": "W9",
			"group": "realm_travel",
			"dark": false,
			"summary": ScreenWords.raw("codex.entry.carved_four_arm_oak_fingerpost", {"ht": _HT}),
			"field_notes": "Mounted at a grounded crossroads in every playable realm, the 4-Arm Waypost Signpost (and the small waypost pill at the top centre) opens the upright Waypost & Carriage Route Overlay via canonical `open_travel`.\nRoute cards show league distances (2 to 7 leagues), carriage times, and current HERE markers, auto-switching between Hearthfolk parchment and Sunken Vault dark-stone registers while recording lossless `$i64` hop logs per player slot.",
			"fog_hint": ScreenWords.raw("codex.entry.press_or_approach_the_lantern"),
			"tags": ["waypost", "fast_travel", "f7", "signpost", "carriage", "routes", "cross_realm", "open_travel"],
			"badge_primary": ScreenWords.w("codex.entry.fast_travel"),
			"badge_secondary": ScreenWords.raw("codex.entry.n_4_realms"),
			"accent_hex": "#c8963e",
			"meta": {
				"pillar_id": "realm_travel",
				"pillar_title": ScreenWords.w("codex.entry.cross_realm_fast_travel"),
				"sim_class": "RealmTravelSignpost",
				"realms": ScreenWords.w("codex.entry.valley_flagon_vault", {"hn": _HN}),
				"hotkey": ScreenWords.raw("codex.entry.or_the_signpost_itself"),
				"milestone": ScreenWords.w("codex.entry.wave_9b"),
			},
		},
		{
			"id": "alman:w7_royal_stables",
			"slug": "w7_royal_stables",
			"aliases": ["royal_stables", "coaching_stables", "farrier_anvil", "winter_calkins"],
			"kind": "horsemanship",
			"title": ScreenWords.w("codex.entry.coaching_stables_post_farrier"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_destrier"),
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.timber_hitching_bay_and_hot"),
			"field_notes": ScreenWords.w("codex.entry.at_the_coaching_stables_post"),
			"fog_hint": ScreenWords.w("codex.entry.follow_the_smell_of_hoof_horn"),
			"tags": ["valley", "living_valley", "royal_stables", "stables", "farrier", "destrier", "calkins", "horsemanship"],
			"badge_primary": ScreenWords.w("codex.entry.valley_station"),
			"badge_secondary": ScreenWords.w("codex.entry.horsemanship"),
			"accent_hex": "#c47a46",
			"meta": {
				"pillar_id": "horsemanship",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_rpg_stations"),
				"sim_class": "ValleyActivityStations",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"actions": ScreenWords.w("codex.entry.groom_destrier_winter_calkins"),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "alman:w7_hunters_trailhead",
			"slug": "w7_hunters_trailhead",
			"aliases": ["hunters_trailhead", "woodland_hunters_spoor_post", "spoor_post"],
			"kind": "wildlife_ecology",
			"title": ScreenWords.w("codex.entry.woodland_hunters_spoor_post"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_g_33_spoor"),
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.carved_woodland_ranger_post_at"),
			"field_notes": ScreenWords.w("codex.entry.at_the_woodland_hunters_spoor"),
			"fog_hint": ScreenWords.w("codex.entry.seek_the_antler_topped_timber"),
			"tags": ["valley", "living_valley", "hunters_trailhead", "spoor", "g33", "wildlife", "scent", "food_web"],
			"badge_primary": ScreenWords.w("codex.entry.valley_station"),
			"badge_secondary": ScreenWords.w("codex.entry.g_33_tracking"),
			"accent_hex": "#58b068",
			"meta": {
				"pillar_id": "wildlife_ecology",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_rpg_stations"),
				"sim_class": "ValleyActivityStations",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"tools": ScreenWords.w("codex.entry.g_33_spoor_wind_scent_food_web"),
				"milestone": ScreenWords.w("codex.entry.wave_7"),
			},
		},
		{
			"id": "alman:w8_salt_merchant_caravan",
			"slug": "w8_salt_merchant_caravan",
			"aliases": ["salt_caravan", "salt_merchant_caravan", "east_caravan_pullout"],
			"kind": "wayfaring",
			"title": ScreenWords.w("codex.entry.salt_merchant_caravan"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_east_caravan"),
			"rollout": "W8",
			"group": "valley_encounters",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.canvas_hooded_salt_wain_and"),
			"field_notes": ScreenWords.w("codex.entry.anchored_along_the_belorgard", {"money": VoiceWords.money(12)}),
			"fog_hint": ScreenWords.w("codex.entry.walk_the_east_caravan_pullout"),
			"tags": ["valley", "living_valley", "encounter", "roadside", "salt_caravan", "caravan", "barter", "trade"],
			"badge_primary": ScreenWords.w("codex.entry.road_encounter"),
			"badge_secondary": ScreenWords.w("codex.entry.salt_trade"),
			"accent_hex": "#e0a13e",
			"meta": {
				"pillar_id": "valley_encounters",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_roadside"),
				"sim_class": "ValleyRoadEncounters",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"location": ScreenWords.w("codex.entry.east_caravan_pullout"),
				"milestone": ScreenWords.w("codex.entry.wave_8a"),
			},
		},
		{
			"id": "alman:w8_hearthguard_road_patrol",
			"slug": "w8_hearthguard_road_patrol",
			"aliases": ["road_patrol", "hearthguard_patrol", "hearthguard_road_patrol"],
			"kind": "wayfaring",
			"title": ScreenWords.w("codex.entry.hearthguard_road_patrol"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_twin"),
			"rollout": "W8",
			"group": "valley_encounters",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.pair_of_kettle_helmed"),
			"field_notes": ScreenWords.w("codex.entry.stepping_deterministically"),
			"fog_hint": ScreenWords.w("codex.entry.watch_for_twin_spears_and"),
			"tags": ["valley", "living_valley", "encounter", "roadside", "hearthguard", "patrol", "wolves", "bounty"],
			"badge_primary": ScreenWords.w("codex.entry.road_encounter"),
			"badge_secondary": ScreenWords.w("codex.entry.road_watch"),
			"accent_hex": "#c9534b",
			"meta": {
				"pillar_id": "valley_encounters",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_roadside"),
				"sim_class": "ValleyRoadEncounters",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"location": ScreenWords.w("codex.entry.belorgard_east_road"),
				"milestone": ScreenWords.w("codex.entry.wave_8a"),
			},
		},
		{
			"id": "alman:w8_wandering_minstrel",
			"slug": "w8_wandering_minstrel",
			"aliases": ["wandering_minstrel", "wandering_ballad_minstrel", "ballad_minstrel"],
			"kind": "spectacle",
			"title": ScreenWords.w("codex.entry.wandering_ballad_minstrel"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_west"),
			"rollout": "W8",
			"group": "valley_encounters",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.travelling_lutist_resting"),
			"field_notes": ScreenWords.w("codex.entry.driven_by_festivaltourneysim"),
			"fog_hint": ScreenWords.w("codex.entry.listen_for_lute_chords_beside"),
			"tags": ["valley", "living_valley", "encounter", "roadside", "minstrel", "ballad", "lute", "chronicle"],
			"badge_primary": ScreenWords.w("codex.entry.road_encounter"),
			"badge_secondary": ScreenWords.w("codex.entry.ballad_lore"),
			"accent_hex": "#66b576",
			"meta": {
				"pillar_id": "valley_encounters",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_roadside"),
				"sim_class": "ValleyRoadEncounters",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"location": ScreenWords.w("codex.entry.west_crossroads_milestone"),
				"milestone": ScreenWords.w("codex.entry.wave_8a"),
			},
		},
		{
			"id": "alman:w9_moonwort_herbalist_glade",
			"slug": "w9_moonwort_herbalist_glade",
			"aliases": ["moonwort_glade", "moonwort_herbalist_glade", "herbalist_glade"],
			"kind": "wayfaring",
			"title": ScreenWords.w("codex.entry.moonwort_herbalist_glade"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_wild"),
			"rollout": "W9",
			"group": "valley_wilderness",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.sun_dappled_birch_and_fern"),
			"field_notes": ScreenWords.w("codex.entry.hidden_past_the_meadow"),
			"fog_hint": ScreenWords.w("codex.entry.step_off_the_living_valley"),
			"tags": ["valley", "living_valley", "wilderness", "moonwort", "herbalist", "glade", "apothecary", "forage"],
			"badge_primary": ScreenWords.w("codex.entry.wilderness_site"),
			"badge_secondary": ScreenWords.w("codex.entry.herbalism"),
			"accent_hex": "#3b7a57",
			"meta": {
				"pillar_id": "valley_wilderness_w9",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_wilderness_sites"),
				"sim_class": "LivingValley",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"forage": ScreenWords.w("codex.entry.moonwort_fronds_apothecary"),
				"milestone": ScreenWords.w("codex.entry.wave_9c"),
			},
		},
		{
			"id": "alman:w9_elder_moss_wayshrine",
			"slug": "w9_elder_moss_wayshrine",
			"aliases": ["elder_moss_wayshrine", "standing_stone_wayshrine", "wayshrine"],
			"kind": "wayfaring",
			"title": ScreenWords.w("codex.entry.elder_moss_standing_stone"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_lichen"),
			"rollout": "W9",
			"group": "valley_wilderness",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.weathered_lichen_draped"),
			"field_notes": ScreenWords.w("codex.entry.older_than_belorgards_timber"),
			"fog_hint": ScreenWords.w("codex.entry.look_along_the_mossy_upland"),
			"tags": ["valley", "living_valley", "wilderness", "elder_moss", "standing_stone", "wayshrine", "omen"],
			"badge_primary": ScreenWords.w("codex.entry.wilderness_site"),
			"badge_secondary": ScreenWords.w("codex.entry.wayshrine"),
			"accent_hex": "#4a6b52",
			"meta": {
				"pillar_id": "valley_wilderness_w9",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_wilderness_sites"),
				"sim_class": "LivingValley",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"blessing": ScreenWords.w("codex.entry.wayfarer_reflection_seasonal"),
				"milestone": ScreenWords.w("codex.entry.wave_9c"),
			},
		},
		{
			"id": "alman:w9_stag_hollow_spoor_blind",
			"slug": "w9_stag_hollow_spoor_blind",
			"aliases": ["stag_hollow", "stag_hollow_spoor_blind", "g33_spoor_blind", "spoor_blind"],
			"kind": "wildlife_ecology",
			"title": ScreenWords.w("codex.entry.stag_hollow_g_33_spoor_blind"),
			"subtitle": ScreenWords.w("codex.entry.the_living_valley_concealed"),
			"rollout": "W9",
			"group": "valley_wilderness",
			"dark": false,
			"summary": ScreenWords.w("codex.entry.woven_willow_hunting_blind"),
			"field_notes": ScreenWords.w("codex.entry.built_downwind_of_a_seasonal"),
			"fog_hint": ScreenWords.w("codex.entry.trace_cleft_deer_tracks_into"),
			"tags": ["valley", "living_valley", "wilderness", "stag_hollow", "spoor_blind", "g33", "hunting", "wildlife"],
			"badge_primary": ScreenWords.w("codex.entry.wilderness_site"),
			"badge_secondary": ScreenWords.w("codex.entry.g_33_blind"),
			"accent_hex": "#4d6b38",
			"meta": {
				"pillar_id": "valley_wilderness_w9",
				"pillar_title": ScreenWords.w("codex.entry.living_valley_wilderness_sites"),
				"sim_class": "WildlifeEcologySim",
				"realm": ScreenWords.w("codex.entry.the_living_valley"),
				"accessibility": ScreenWords.w("codex.entry.g_33_shape_coded_spoor_markers"),
				"milestone": ScreenWords.w("codex.entry.wave_9c"),
			},
		},
		{
			"id": "alman:w7_perf_telemetry_hud",
			"slug": "w7_perf_telemetry_hud",
			"aliases": ["perf_telemetry_hud", "perf_hud", "min_spec_monitor", "debug_render_overlay"],
			"kind": "calendar",
			"title": ScreenWords.raw("codex.entry.live_perf_telemetry_hud_min"),
			"subtitle": ScreenWords.w("codex.entry.chronicle_observatory_i64_p50"),
			"rollout": "W8",
			"group": "telemetry_observatory",
			"dark": false,
			"summary": ScreenWords.raw("codex.entry.obsidian_and_gold_telemetry_hud"),
			"field_notes": ScreenWords.w("codex.entry.mounted_unobtrusively_beneath"),
			"fog_hint": ScreenWords.raw("codex.entry.press_or_type_perf_status_in"),
			"tags": ["perf", "perf_telemetry_hud", "telemetry", "fps", "60fps", "min_spec", "f3", "f12", "debug_render_overlay"],
			"badge_primary": ScreenWords.w("codex.entry.perf_monitor"),
			"badge_secondary": ScreenWords.raw("codex.entry.n_60_fps"),
			"accent_hex": "#d4b06a",
			"meta": {
				"pillar_id": "perf_telemetry",
				"pillar_title": ScreenWords.w("codex.entry.perf_telemetry_hud_60_fps"),
				"sim_class": "PerfTelemetryHud",
				"grades": ScreenWords.w("codex.entry.gold_60fps_silver_30fps_warn"),
				"hotkey": "[@debug_render_overlay]",
				"milestone": ScreenWords.w("codex.entry.wave_7_8d"),
			},
		},
	]
	var n_w10_alm := _register_curated_wave_entries(c, w10_alm_specs)
	by_kind["realm_wayfaring_sites"] = n_w10_alm
	total += n_w10_alm

	_chapter_stats["almanac_total"] = total
	_chapter_stats["almanac_by_kind"] = by_kind
	_chapter_stats["soundbank_indexed_cues"] = aud_total_cues
	_chapter_stats["wave10_curated_entries"] = int((_chapter_stats.get("craftworks_by_kind", {}) as Dictionary).get("realm_craft_landmarks", 0)) + int((_chapter_stats.get("livelihoods_by_kind", {}) as Dictionary).get("realm_civic_activities", 0)) + n_w10_alm


# ==============================================================================
# Catalog Queries, Search & Filtering
# ==============================================================================

func total_entry_count() -> int:
	return _entries.size()


func chapter_counts() -> Dictionary:
	var out: Dictionary = {}
	for cid: String in get_chapter_order():
		out[cid] = (_chapter_entries.get(cid, []) as Array).size()
	return out


func get_stats() -> Dictionary:
	return _chapter_stats.duplicate(true)


func get_chronicle_meta() -> Dictionary:
	return _chronicle_meta.duplicate(true)


func resolve_entry_id(raw_id: String, preferred_chapter: String = "") -> String:
	var clean := raw_id.strip_edges().to_lower()
	if clean == "":
		return ""
	if _entries.has(clean):
		return clean
	if _slug_index.has(clean):
		var cands: Array = _slug_index[clean]
		var pref := preferred_chapter.strip_edges().to_lower()
		if pref != "":
			for eid_v in cands:
				var eid := String(eid_v)
				if _entries.has(eid) and String((_entries[eid] as Dictionary)["chapter"]) == pref:
					return eid
		if not cands.is_empty():
			return String(cands[0])
	return ""


func has_entry(raw_id: String, preferred_chapter: String = "") -> bool:
	return resolve_entry_id(raw_id, preferred_chapter) != ""


func get_entry(raw_id: String, preferred_chapter: String = "") -> Dictionary:
	var eid := resolve_entry_id(raw_id, preferred_chapter)
	if eid == "":
		return {}
	return (_entries[eid] as Dictionary).duplicate(true)


func get_chapter_entry_ids(chapter: String) -> Array[String]:
	var cid := chapter.strip_edges().to_lower()
	var out: Array[String] = []
	for eid_v in (_chapter_entries.get(cid, []) as Array):
		out.append(String(eid_v))
	return out


## Returns the cached deterministic 128x152 RGBA8 heater-shield Image for a Heraldry entry, or null.
func get_heraldry_shield_image(raw_id: String) -> Image:
	var eid := resolve_entry_id(raw_id, CHAPTER_HERALDRY)
	if eid == "" or not _entries.has(eid):
		return null
	if _shield_image_cache.has(eid):
		return _shield_image_cache[eid] as Image
	var entry: Dictionary = _entries[eid]
	if entry.get("arms") is Dictionary:
		var img := HeraldryGenerator.render_shield_image(entry["arms"] as Dictionary, HeraldryGenerator.SHIELD_W, HeraldryGenerator.SHIELD_H)
		_shield_image_cache[eid] = img
		return img
	return null


## Returns a cached 2D ImageTexture for a Heraldry entry's coat of arms shield, or null.
func get_heraldry_shield_texture(raw_id: String) -> ImageTexture:
	var eid := resolve_entry_id(raw_id, CHAPTER_HERALDRY)
	if eid == "":
		return null
	if _shield_texture_cache.has(eid):
		return _shield_texture_cache[eid] as ImageTexture
	var img := get_heraldry_shield_image(eid)
	if img == null or img.is_empty():
		return null
	var tex := ImageTexture.create_from_image(img)
	_shield_texture_cache[eid] = tex
	return tex


## Case-insensitive multi-token search across the live Codex.
## Empty/whitespace query cleanly returns [] unless `opts["empty_returns_all"] == true`.
func search(query: String, opts: Dictionary = {}) -> Array[Dictionary]:
	var q := query.strip_edges().to_lower()
	var empty_all := bool(opts.get("empty_returns_all", false))
	if q == "" and not empty_all:
		return []

	var chap_filter := String(opts.get("chapter", "")).strip_edges().to_lower()
	var rollout_filter := String(opts.get("rollout", "")).strip_edges().to_upper()
	var kind_filter := String(opts.get("kind", "")).strip_edges().to_lower()
	var group_filter := String(opts.get("group", "")).strip_edges().to_lower()
	var dark_only := bool(opts.get("dark_only", false))
	var discovered_only := bool(opts.get("discovered_only", false))
	var bookmarked_only := bool(opts.get("bookmarked_only", false))
	var slot := int(opts.get("slot", 0))

	var tokens := q.split(" ", false) if q != "" else PackedStringArray()
	var chapters_to_scan: Array[String] = []
	if chap_filter != "" and _chapter_entries.has(chap_filter):
		chapters_to_scan.append(chap_filter)
	else:
		chapters_to_scan.append_array(get_chapter_order())
	var results: Array[Dictionary] = []

	for cid: String in chapters_to_scan:
		for eid_v in (_chapter_entries.get(cid, []) as Array):
			var eid := String(eid_v)
			var entry: Dictionary = _entries[eid]
			if rollout_filter != "" and String(entry.get("rollout", "")).to_upper() != rollout_filter:
				continue
			if kind_filter != "" and String(entry.get("kind", "")).to_lower() != kind_filter:
				continue
			if group_filter != "" and String(entry.get("group", "")).to_lower() != group_filter:
				continue
			if dark_only and not bool(entry.get("dark", false)):
				continue
			if discovered_only and not is_discovered(slot, eid):
				continue
			if bookmarked_only and not is_bookmarked(slot, eid):
				continue
			if not tokens.is_empty():
				var blob := String(entry.get("search_blob", ""))
				var all_match := true
				for tok: String in tokens:
					if blob.find(tok) == -1:
						all_match = false
						break
				if not all_match:
					continue
			results.append(get_entry_for_slot(slot, eid))
	return results


## Filters entries inside `chapter` by optional `rollout`, `discovered_only`, `slot`, and `extra` options
## (`kind`, `group`, `dark_only`, `bookmarked_only`, `query`).
func filter_chapter(
	chapter: String,
	rollout: String = "",
	discovered_only: bool = false,
	slot: int = 0,
	extra: Dictionary = {}
) -> Array[Dictionary]:
	var cid := chapter.strip_edges().to_lower()
	if not _chapter_entries.has(cid):
		return []
	var opts := extra.duplicate(true)
	opts["chapter"] = cid
	opts["rollout"] = rollout
	opts["discovered_only"] = discovered_only
	opts["slot"] = slot
	opts["empty_returns_all"] = true
	return search(String(opts.get("query", "")), opts)


func filter_discovered_only(slot: int, chapter: String = "") -> Array[Dictionary]:
	return search("", {
		"chapter": chapter,
		"discovered_only": true,
		"slot": slot,
		"empty_returns_all": true,
	})


func filter_bookmarked_only(slot: int, chapter: String = "") -> Array[Dictionary]:
	return search("", {
		"chapter": chapter,
		"bookmarked_only": true,
		"slot": slot,
		"empty_returns_all": true,
	})


# ==============================================================================
# Per-Slot Discovery, Bookmarking & Lore Progression (Strictly Slot-Scoped!)
# ==============================================================================

func _ensure_slot_record(slot: int) -> Dictionary:
	if not _slots.has(slot):
		_slots[slot] = {
			"slot": slot,
			"discovered": {},
			"bookmarked": {},
			"last_chapter": CHAPTER_ARCHITECTURE,
			"last_entry_id": "",
			"discovery_seq": 0,
		}
	return _slots[slot] as Dictionary


func register_slot(slot: int, opts: Dictionary = {}) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	var rec := _ensure_slot_record(slot)
	if opts.has("last_chapter"):
		var ch := String(opts["last_chapter"]).strip_edges().to_lower()
		if ch in get_chapter_order():
			rec["last_chapter"] = ch
	return {"ok": true, "slot": slot}


func unregister_slot(slot: int) -> Dictionary:
	if not _slots.has(slot):
		return {"ok": false, "error": "unregistered_slot"}
	_slots.erase(slot)
	return {"ok": true, "slot": slot}


func has_slot(slot: int) -> bool:
	return _slots.has(slot)


func active_slots() -> Array[int]:
	return _sorted_int_keys(_slots)


func discover_entry(
	slot: int,
	raw_entry_id: String,
	source: String = "field_observation",
	tick: int = -1,
	preferred_chapter: String = ""
) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	var eid := resolve_entry_id(raw_entry_id, preferred_chapter)
	if eid == "":
		return {"ok": false, "error": "unknown_entry_id", "raw_id": raw_entry_id}
	var cmd_err := CommandOps.check_args(&"codex_discover_entry", {"entry_id": eid})
	if cmd_err != "":
		return {"ok": false, "error": cmd_err}

	var rec := _ensure_slot_record(slot)
	var disc: Dictionary = rec["discovered"]
	var use_tick := current_tick if tick < 0 else tick
	if disc.has(eid):
		return {
			"ok": true,
			"slot": slot,
			"entry_id": eid,
			"already_discovered": true,
			"record": (disc[eid] as Dictionary).duplicate(true),
		}

	var next_seq := int(rec["discovery_seq"]) + 1
	rec["discovery_seq"] = next_seq
	var note_id := _derive_note_id(world_seed, slot, eid, next_seq)
	var drec := {
		"entry_id": eid,
		"tick": use_tick,
		"seq": next_seq,
		"source": source.strip_edges(),
		"note_id": note_id,
	}
	disc[eid] = drec
	var entry: Dictionary = _entries[eid]
	rec["last_chapter"] = String(entry["chapter"])
	rec["last_entry_id"] = eid
	command_history.append({
		"op": "codex_discover_entry",
		"slot": slot,
		"entry_id": eid,
		"tick": use_tick,
		"note_id": note_id,
	})
	return {
		"ok": true,
		"slot": slot,
		"entry_id": eid,
		"already_discovered": false,
		"note_id": note_id,
		"record": drec.duplicate(true),
	}


func discover_batch(slot: int, raw_ids: Array, source: String = "chronicle_lore", tick: int = -1) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot", "discovered": 0, "rejected": []}
	var ok_cnt := 0
	var rejected: Array[String] = []
	for rid_v in raw_ids:
		var res := discover_entry(slot, String(rid_v), source, tick)
		if bool(res.get("ok", false)):
			ok_cnt += 1
		else:
			rejected.append(String(rid_v))
	return {"ok": rejected.is_empty(), "discovered": ok_cnt, "rejected": rejected}


func bookmark_entry(
	slot: int,
	raw_entry_id: String,
	bookmarked: bool = true,
	preferred_chapter: String = "",
	tick: int = -1
) -> Dictionary:
	if not is_valid_slot(slot):
		return {"ok": false, "error": "invalid_slot"}
	var eid := resolve_entry_id(raw_entry_id, preferred_chapter)
	if eid == "":
		return {"ok": false, "error": "unknown_entry_id", "raw_id": raw_entry_id}
	var cmd_err := CommandOps.check_args(&"codex_bookmark_entry", {"entry_id": eid})
	if cmd_err != "":
		return {"ok": false, "error": cmd_err}

	var rec := _ensure_slot_record(slot)
	var bmarks: Dictionary = rec["bookmarked"]
	var use_tick := current_tick if tick < 0 else tick
	if bookmarked:
		if not bmarks.has(eid):
			var next_seq := int(rec["discovery_seq"]) + 1
			rec["discovery_seq"] = next_seq
			bmarks[eid] = {"entry_id": eid, "tick": use_tick, "seq": next_seq}
	else:
		bmarks.erase(eid)

	command_history.append({
		"op": "codex_bookmark_entry",
		"slot": slot,
		"entry_id": eid,
		"bookmarked": bookmarked,
		"tick": use_tick,
	})
	return {
		"ok": true,
		"slot": slot,
		"entry_id": eid,
		"bookmarked": bookmarked,
	}


func toggle_bookmark(slot: int, raw_entry_id: String, preferred_chapter: String = "") -> Dictionary:
	var cur := is_bookmarked(slot, raw_entry_id, preferred_chapter)
	return bookmark_entry(slot, raw_entry_id, not cur, preferred_chapter)


func is_discovered(slot: int, raw_entry_id: String, preferred_chapter: String = "") -> bool:
	if not _slots.has(slot):
		return false
	var eid := resolve_entry_id(raw_entry_id, preferred_chapter)
	if eid == "":
		return false
	return ((_slots[slot] as Dictionary)["discovered"] as Dictionary).has(eid)


func is_bookmarked(slot: int, raw_entry_id: String, preferred_chapter: String = "") -> bool:
	if not _slots.has(slot):
		return false
	var eid := resolve_entry_id(raw_entry_id, preferred_chapter)
	if eid == "":
		return false
	return ((_slots[slot] as Dictionary)["bookmarked"] as Dictionary).has(eid)


func get_slot_discovered_ids(slot: int, chapter: String = "") -> Array[String]:
	var out: Array[String] = []
	if not _slots.has(slot):
		return out
	var disc: Dictionary = (_slots[slot] as Dictionary)["discovered"]
	var cf := chapter.strip_edges().to_lower()
	for eid: String in _sorted_str_keys(disc):
		if cf != "" and _entries.has(eid) and String((_entries[eid] as Dictionary)["chapter"]) != cf:
			continue
		out.append(eid)
	return out


func get_slot_bookmarked_ids(slot: int, chapter: String = "") -> Array[String]:
	var out: Array[String] = []
	if not _slots.has(slot):
		return out
	var bmarks: Dictionary = (_slots[slot] as Dictionary)["bookmarked"]
	var cf := chapter.strip_edges().to_lower()
	for eid: String in _sorted_str_keys(bmarks):
		if cf != "" and _entries.has(eid) and String((_entries[eid] as Dictionary)["chapter"]) != cf:
			continue
		out.append(eid)
	return out


## Returns an entry decorated with per-slot fog-of-lore vs unlocked field-note presentation.
func get_entry_for_slot(slot: int, raw_entry_id: String, preferred_chapter: String = "") -> Dictionary:
	var eid := resolve_entry_id(raw_entry_id, preferred_chapter)
	if eid == "" or not _entries.has(eid):
		return {}
	var view: Dictionary = (_entries[eid] as Dictionary).duplicate(true)
	var disc_flag := false
	var bmark_flag := false
	var disc_tick := -1
	var disc_source := ""
	if _slots.has(slot):
		var srec: Dictionary = _slots[slot]
		var disc: Dictionary = srec["discovered"]
		if disc.has(eid):
			disc_flag = true
			var dr: Dictionary = disc[eid]
			disc_tick = int(dr.get("tick", 0))
			disc_source = String(dr.get("source", ""))
		bmark_flag = (srec["bookmarked"] as Dictionary).has(eid)

	view["slot"] = slot
	view["discovered"] = disc_flag
	view["bookmarked"] = bmark_flag
	view["discovered_tick"] = disc_tick
	view["discovery_source"] = disc_source
	view["visible_summary"] = String(view["summary"]) if disc_flag else String(view["fog_hint"])
	view["visible_field_notes"] = String(view["field_notes"]) if disc_flag else (
		ScreenWords.w("codex.entry.fog_of_lore_uncharted_entry") + String(view["fog_hint"])
	)
	# Action markers ("[@interact]") read as the slot's present key or pad button (InputPrompt).
	for k: String in ["title", "summary", "field_notes", "fog_hint", "badge_secondary", "visible_summary", "visible_field_notes"]:
		if view.get(k) is String:
			view[k] = InputPrompt.fill(String(view[k]), slot)
	if view.get("meta") is Dictionary:
		var meta: Dictionary = view["meta"]
		for mk: Variant in meta.keys():
			if meta[mk] is String:
				meta[mk] = InputPrompt.fill(String(meta[mk]), slot)
	return view


@warning_ignore("integer_division")
func get_completion_summary(slot: int) -> Dictionary:
	var by_chapter: Dictionary = {}
	var total_all := 0
	var disc_all := 0
	var bmark_all := 0

	var disc_map: Dictionary = ((_slots[slot] as Dictionary)["discovered"] as Dictionary) if _slots.has(slot) else {}
	var bmark_map: Dictionary = ((_slots[slot] as Dictionary)["bookmarked"] as Dictionary) if _slots.has(slot) else {}

	for cid: String in get_chapter_order():
		var ids: Array = _chapter_entries.get(cid, [])
		var tot := ids.size()
		var dc := 0
		var bc := 0
		for eid_v in ids:
			var eid := String(eid_v)
			if disc_map.has(eid):
				dc += 1
			if bmark_map.has(eid):
				bc += 1
		var bps := (dc * 10000) / maxi(1, tot) if tot > 0 else 0
		by_chapter[cid] = {
			"chapter": cid,
			"title": String((ScreenWords.said(CHAPTER_META[cid]) as Dictionary)["title"]),
			"discovered": dc,
			"total": tot,
			"bookmarked": bc,
			"completion_bps": bps,
			"completion_pct": float(bps) / 100.0,
		}
		total_all += tot
		disc_all += dc
		bmark_all += bc

	var total_bps := (disc_all * 10000) / maxi(1, total_all) if total_all > 0 else 0
	return {
		"slot": slot,
		"discovered_total": disc_all,
		"total_entries": total_all,
		"bookmarked_total": bmark_all,
		"completion_bps": total_bps,
		"completion_pct": float(total_bps) / 100.0,
		"by_chapter": by_chapter,
	}


# ==============================================================================
# Deterministic Hashing & Lossless $i64 Persistence (Format-3 .rlmsav)
# ==============================================================================

func state_hash() -> String:
	return RealmRng.hash_variant(export_state_dict(false))


## Lossless $i64-safe state export (ZERO var_to_bytes, ZERO to_dict/from_dict).
func export_state_dict(include_checksum := true) -> Dictionary:
	var slots_out: Dictionary = {}
	for sl: int in _sorted_int_keys(_slots):
		var srec: Dictionary = _slots[sl]
		var disc_out: Dictionary = {}
		var disc_in: Dictionary = srec["discovered"]
		for eid: String in _sorted_str_keys(disc_in):
			disc_out[eid] = (disc_in[eid] as Dictionary).duplicate(true)
		var bmark_out: Dictionary = {}
		var bmark_in: Dictionary = srec["bookmarked"]
		for eid: String in _sorted_str_keys(bmark_in):
			bmark_out[eid] = (bmark_in[eid] as Dictionary).duplicate(true)
		slots_out[str(sl)] = {
			"slot": sl,
			"discovered": disc_out,
			"bookmarked": bmark_out,
			"last_chapter": String(srec.get("last_chapter", CHAPTER_ARCHITECTURE)),
			"last_entry_id": String(srec.get("last_entry_id", "")),
			"discovery_seq": int(srec.get("discovery_seq", 0)),
		}

	var body := {
		"format": SCHEMA_FORMAT,
		"schema_version": SCHEMA_VERSION,
		"world_seed": world_seed,
		"codex_epoch_id": codex_epoch_id,
		"current_tick": current_tick,
		"slots": slots_out,
		"command_history": command_history.duplicate(true),
	}
	if include_institutions:
		body["include_institutions"] = true
	if include_living_pillars:
		body["include_living_pillars"] = true
	if include_checksum:
		body["checksum_sha256"] = RealmRng.hash_variant(body)
	return body


## Restores exact per-slot discovery & bookmark state from `export_state_dict` with SHA-256 tamper guard.
func import_state_dict(snap: Variant, require_checksum := true) -> Dictionary:
	if not (snap is Dictionary):
		return {"ok": false, "error": "snapshot_not_dict"}
	var d: Dictionary = (snap as Dictionary).duplicate(true)
	if String(d.get("format", "")) != SCHEMA_FORMAT:
		return {"ok": false, "error": "invalid_codex_format"}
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

	var raw_slots: Variant = d.get("slots", {})
	if not (raw_slots is Dictionary):
		return {"ok": false, "error": "invalid_slots_table"}

	var parsed_slots: Dictionary = {}
	for k in (raw_slots as Dictionary).keys():
		var ks := String(k).strip_edges()
		if not ks.is_valid_int():
			return {"ok": false, "error": "invalid_slot_key:%s" % ks}
		var sl := ks.to_int()
		if not is_valid_slot(sl):
			return {"ok": false, "error": "slot_out_of_range:%d" % sl}
		var sv: Variant = (raw_slots as Dictionary)[k]
		if not (sv is Dictionary):
			return {"ok": false, "error": "invalid_slot_record:%d" % sl}
		var sd: Dictionary = sv
		parsed_slots[sl] = {
			"slot": sl,
			"discovered": (sd.get("discovered", {}) as Dictionary).duplicate(true),
			"bookmarked": (sd.get("bookmarked", {}) as Dictionary).duplicate(true),
			"last_chapter": String(sd.get("last_chapter", CHAPTER_ARCHITECTURE)),
			"last_entry_id": String(sd.get("last_entry_id", "")),
			"discovery_seq": int(sd.get("discovery_seq", 0)),
		}

	var parsed_hist: Array[Dictionary] = []
	for hv in (d.get("command_history", []) as Array):
		if hv is Dictionary:
			parsed_hist.append((hv as Dictionary).duplicate(true))

	world_seed = int(d.get("world_seed", 1))
	codex_epoch_id = int(d.get("codex_epoch_id", _derive_epoch_id(world_seed)))
	current_tick = int(d.get("current_tick", 0))
	if d.has("include_institutions"):
		include_institutions = bool(d.get("include_institutions", false))
	if d.has("include_living_pillars"):
		include_living_pillars = bool(d.get("include_living_pillars", false))
	_slots = parsed_slots
	command_history = parsed_hist
	return {"ok": true, "state_hash": state_hash()}


func _export_slot_slice(slot: int) -> Dictionary:
	var comp := get_completion_summary(slot)
	return {
		"player_slot": slot,
		"discovered_ids": get_slot_discovered_ids(slot),
		"bookmarked_ids": get_slot_bookmarked_ids(slot),
		"completion_bps": int(comp["completion_bps"]),
	}


## Packs this WorldCodexModel into a canonical `SaveGame` Format-3 `.rlmsav` binary envelope
## using `KNOB`, `PSLT`, `PROG` (mixed chunk: shared section 255 + per-slot sections), and `END_`.
func pack_format3_envelope(slot_list: Array = []) -> Dictionary:
	var slots_clean: Array[int] = []
	var src: Array = slot_list if not slot_list.is_empty() else active_slots()
	for s_v in src:
		var si := int(s_v)
		if is_valid_slot(si) and not (si in slots_clean):
			slots_clean.append(si)
	slots_clean.sort()
	if slots_clean.is_empty():
		slots_clean.append(0)

	var max_slot := slots_clean[-1]
	var header := {
		"world_seed": world_seed,
		"tick": current_tick,
		"theme_id": ThemeData.active_id(),
		"registry_hash": RealmRng.hash_string(SCHEMA_FORMAT),
		"game_build": "realmgdx-world-codex",
		"schema_version": SCHEMA_VERSION,
		"knob_table": "default",
		"journal_cursor": command_history.size(),
		"player_slot_count": max_slot + 1,
		"state_hash": RealmRng.hash_string(state_hash()),
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "world_codex_state",
	}

	var prog_sections: Array = []
	prog_sections.append(SaveGame.slot_section(SaveGame.SHARED_SECTION, export_state_dict(true), 1))
	for s: int in slots_clean:
		prog_sections.append(SaveGame.slot_section(s, _export_slot_slice(s), 1))

	var chunks: Array = [
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),  # l10n: ok (a tag of the save file)
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),  # l10n: ok (an id CodexWords reads)
		SaveGame.make_sectioned_chunk("PROG", prog_sections, 1, SaveGame.F_OPTIONAL),  # l10n: ok (an id CodexWords reads)
	]
	return SaveGame.build_envelope(header, chunks)


## Unpacks & restores a `WorldCodexModel` from a `SaveGame` Format-3 `.rlmsav` binary envelope.
static func unpack_format3_envelope(bytes: PackedByteArray, chronicle: Object = null, data_dir: String = "") -> Dictionary:
	var read_res := SaveGame.read_envelope(bytes)
	if not bool(read_res.get("ok", false)):
		return {"ok": false, "error": String(read_res.get("error", "read_envelope_failed")), "code": String(read_res.get("code", ""))}
	var env: Dictionary = read_res["envelope"]
	var by_tag: Dictionary = env.get("chunks_by_tag", {})
	if not by_tag.has("PROG"):
		return {"ok": false, "error": "missing_PROG_chunk"}
	var prog: Dictionary = by_tag["PROG"]
	var decoded: Dictionary = prog.get("decoded_sections", {})
	var shared_key := str(SaveGame.SHARED_SECTION)
	if not decoded.has(shared_key):
		return {"ok": false, "error": "missing_PROG_shared_section_255"}

	var shared_dict: Variant = decoded[shared_key]
	var wseed := int((shared_dict as Dictionary).get("world_seed", 1)) if (shared_dict is Dictionary) else 1
	var inc_inst := bool((shared_dict as Dictionary).get("include_institutions", false)) if (shared_dict is Dictionary) else false
	var inc_pillars := bool((shared_dict as Dictionary).get("include_living_pillars", false)) if (shared_dict is Dictionary) else false
	var model := WorldCodexModel.new(wseed, chronicle, true, data_dir, inc_inst, inc_pillars)
	var imp := model.import_state_dict(shared_dict, true)
	if not bool(imp.get("ok", false)):
		return {"ok": false, "error": String(imp.get("error", "import_failed"))}
	return {
		"ok": true,
		"model": model,
		"state_hash": model.state_hash(),
		"header": env.get("header", {}),
		"chunks_by_tag": by_tag,
	}


## Heat in words for the codex (VOICE: no degrees): a forge or a still is "hot", "red-hot", "white-hot".
static func _heat_words(c: int) -> String:
	return "warm" if c < 60 else "hot" if c < 250 else "searing" if c < 600 else "red-hot" if c < 1000 else "white-hot"


## Weather in words: "mild", "cold", "hot".
static func _weather_words(c: float) -> String:
	return ScreenWords.w("codex.entry.bitter_cold") if c <= -10.0 else "freezing" if c <= 0.0 else "cold" if c <= 8.0 else "cool" if c <= 14.0 else "mild" if c <= 21.0 else "warm" if c <= 29.0 else "hot"
