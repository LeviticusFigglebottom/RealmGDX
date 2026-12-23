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
		"title": "Architecture",
		"short_title": "I. Architecture",
		"compact_title": "I. Arch",
		"subtitle": "132 Canonical Edifices Across M3–M12 Rollouts & 9 Builders",
		"accent_hex": "#9b5e2e",
	},
	CHAPTER_BIOMES: {
		"id": CHAPTER_BIOMES,
		"roman": "II",
		"title": "Biomes & Climate",
		"short_title": "II. Biomes",
		"compact_title": "II. Biomes",
		"subtitle": "37 Living Biomes, 5 Climate Bands & 8 Acoustic Soundscape Beds",
		"accent_hex": "#2f6b48",
	},
	CHAPTER_WILDLIFE: {
		"id": CHAPTER_WILDLIFE,
		"roman": "III",
		"title": "Wildlife & Bestiary",
		"short_title": "III. Bestiary",
		"compact_title": "III. Beasts",
		"subtitle": "Regional Fauna Herds, Bestiary Species & Monster Lairs",
		"accent_hex": "#7b3a2e",
	},
	CHAPTER_HERALDRY: {
		"id": CHAPTER_HERALDRY,
		"roman": "IV",
		"title": "Sovereign Heraldry",
		"short_title": "IV. Heraldry",
		"compact_title": "IV. Arms",
		"subtitle": "Live Chronicle Realms, Rule-of-Tincture Arms & Blazons",
		"accent_hex": "#7f2424",
	},
	CHAPTER_ARCANA: {
		"id": CHAPTER_ARCANA,
		"roman": "V",
		"title": "Arcana & Alchemy",
		"short_title": "V. Arcana",
		"compact_title": "V. Arcana",
		"subtitle": "7 M9 Schools, 7 Spell Forms, Reagents & Exotic Forges",
		"accent_hex": "#4a3b82",
	},
	CHAPTER_LANDMARKS: {
		"id": CHAPTER_LANDMARKS,
		"roman": "VI",
		"title": "Landmarks & POIs",
		"short_title": "VI. Landmarks",
		"compact_title": "VI. POIs",
		"subtitle": "88 World Points of Interest & Backlog Voxel Sites",
		"accent_hex": "#8a6827",
	},
	CHAPTER_INSTITUTIONS: {
		"id": CHAPTER_INSTITUTIONS,
		"roman": "VII",
		"title": "Institutions & Realms",
		"short_title": "VII. Institutions",
		"compact_title": "VII. Inst",
		"subtitle": "Guilds, Colleges, Syndicates, Ore Strata, Inheritance Laws, Roads & Breeds",
		"accent_hex": "#5f3e78",
	},
	CHAPTER_CRAFTWORKS: {
		"id": CHAPTER_CRAFTWORKS,
		"roman": "VIII",
		"title": "Craftworks & Arts",
		"short_title": "VIII. Crafts",
		"compact_title": "VIII. Crafts",
		"subtitle": "Horology, Armoury, Majolica, Vellum, Luthiers, Optics, Wardlocks, Reliquary & Delve Craftworks, Hearth Dice & L10n Scriptorium",
		"accent_hex": "#8c4a27",
	},
	CHAPTER_LIVELIHOODS: {
		"id": CHAPTER_LIVELIHOODS,
		"roman": "IX",
		"title": "Civic & Livelihoods",
		"short_title": "IX. Civic",
		"compact_title": "IX. Civic",
		"subtitle": "Abbeys, Physick, Mills, Mint, Cathedrals, Duels, Retinues, Campcraft, Hamlet Fair Events, Taproom Hearths & Vault Warden",
		"accent_hex": "#346050",
	},
	CHAPTER_ALMANAC: {
		"id": CHAPTER_ALMANAC,
		"roman": "X",
		"title": "Wayfaring & Almanac",
		"short_title": "X. Almanac",
		"compact_title": "X. Almanac",
		"subtitle": "Cross-Realm Waypost Routes, Shipyards, Post Roads, Roadside Encounters, Wilderness Sites, Calendar, Audio & Perf Telemetry",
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
		var blurb := String(tinfo.get("blurb", "Canonical %s edifice constructed by the %s mason guild." % [group, bkey]))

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

		var room_txt := ", ".join(room_names.slice(0, 6)) if not room_names.is_empty() else "Open structural shell"
		var ext_txt := ", ".join(ext_names.slice(0, 6)) if not ext_names.is_empty() else "Timber & dressed masonry"
		var field_notes := "%s\nLot Footprint: %d × %d × %d vox · Builder: %s · Rooms: %s · Exterior: %s." % [
			blurb, lot.x, lot.y, lot.z, bkey, room_txt, ext_txt,
		]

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
			"fog_hint": "Uncharted %s blueprint (%s rollout). Inspect settlements or guild plans to unlock masonry notes." % [_titleize_slug(group), rollout],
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
		var raw_v: Variant = _read_json_abs(data_dir, "biomes/%s.json" % bid)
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
		var tagline := String(raw_b.get("tagline", "A distinct biome of the living world."))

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

		var features: Array[String] = []
		var terr: Dictionary = raw_b.get("terrain", {}) if raw_b.get("terrain") is Dictionary else {}
		if terr.get("features") is Array:
			for fv in (terr["features"] as Array):
				features.append(_titleize_slug(String(fv)))

		var precip_note := "Subterranean ceiling blocks surface rain & snow" if sub_block else (
			"Freezes in Winter; snow & gale fronts" if freezes else "Open-sky seasonal weather fronts"
		)
		var fauna_txt := ", ".join(fauna_list) if not fauna_list.is_empty() else "Sparse local fauna"
		var field_notes := "%s\nClimate Band: %s (%s by day, %s by night, %s through the year, %d%% humidity, %d%% wind).\nAcoustic Bed: %s · Reverb: %s · %s.\nNative Wildlife: %s." % [
			tagline,
			_titleize_slug(band),
			_weather_words(day_c),
			_weather_words(night_c),
			"much the same" if swing_c < 6.0 else "changing with the seasons" if swing_c < 14.0 else "hot summers and hard winters",
			hum_pct,
			wind_pct,
			bed_label,
			_titleize_slug(reverb),
			precip_note,
			fauna_txt,
		]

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
			"fog_hint": "Unexplored %s region. Cross into this biome to record climate bands & acoustic soundscapes." % _titleize_slug(band),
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
			yields.append("%s ranger bounty" % VoiceWords.money(bounty))
		var yield_txt := ", ".join(yields) if not yields.is_empty() else "Forage only"

		var summary := "%s %s active %s across %d biomes; yields %s." % [
			_titleize_slug(activity), _titleize_slug(role),
			("day & night" if activity == "all_day" else activity),
			habs.size(), yield_txt,
		]
		var field_notes := "%s\nDiurnal Rhythm: %s · Herd Capacity: %d · Sheltered Zone: %s / Open Zone: %s.\nHabitats (%d): %s.\nHarvest Yields: %s." % [
			summary,
			_titleize_slug(activity),
			int(sp.get("base_capacity", 10)),
			_titleize_slug(String(sp.get("sheltered_zone", ""))),
			_titleize_slug(String(sp.get("open_zone", ""))),
			habs.size(),
			", ".join(hab_labels.slice(0, 8)),
			yield_txt,
		]
		var tags: Array[String] = ["fauna", role, activity]
		for h_v in habs:
			tags.append(String(h_v))

		_register_entry({
			"id": "fauna:%s" % sp_id,
			"slug": sp_id,
			"chapter": CHAPTER_WILDLIFE,
			"kind": "fauna",
			"title": String(sp.get("display_name", _titleize_slug(sp_id))),
			"subtitle": "Wildlife · %s · %s" % [_titleize_slug(role), _titleize_slug(activity)],
			"rollout": "M8",
			"group": role,
			"dark": role == "cave_fauna",
			"summary": summary,
			"field_notes": field_notes,
			"fog_hint": "Untracked wild %s. Track herds in the field to log diurnal rhythm and harvest yields." % role,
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
		var rhythm := "Nocturnal" if night_only else "Diurnal & Dusk"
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
		var blurb := String(mth.get("blurb", "A %s creature of the %s family." % [_titleize_slug(archetype), family]))

		var hab_disp: Array[String] = []
		for h: String in habs:
			hab_disp.append(_titleize_slug(h))
		var field_notes := "%s\nArchetype: %s · Family: %s · Activity: %s.\nHabitats: %s · Lairs: %s.\nHarvest / Spoils: %s." % [
			blurb,
			_titleize_slug(archetype),
			_titleize_slug(family),
			rhythm,
			(", ".join(hab_disp.slice(0, 6)) if not hab_disp.is_empty() else "Wandering"),
			(", ".join(lairs_arr.slice(0, 4)) if not lairs_arr.is_empty() else "None"),
			(", ".join(loot_names.slice(0, 5)) if not loot_names.is_empty() else "None"),
		]
		if not tells.is_empty():
			field_notes += "\nField Tells: %s." % tells[0]

		var tags: Array[String] = ["bestiary", family, archetype, ("nocturnal" if night_only else "day_active")]
		for h: String in habs:
			tags.append(h)

		_register_entry({
			"id": "bestiary:%s" % mid,
			"slug": mid,
			"chapter": CHAPTER_WILDLIFE,
			"kind": "bestiary",
			"title": title,
			"subtitle": "Bestiary · %s · %s" % [_titleize_slug(family), rhythm],
			"rollout": "M8",
			"group": family,
			"dark": dread >= 0.65,
			"summary": blurb,
			"field_notes": field_notes,
			"fog_hint": "Unconfirmed bestiary rumour (%s family). Encounter or study field tells to unlock full entry." % family,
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
		var notes := String(lrow.get("notes", String(cmeta.get("doc", "A monster lair of class %s." % lclass))))
		var is_dark := bool(lrow.get("poi_dark", false)) or (lclass in ["burial", "dread", "haunt"])
		var cleared := String(lrow.get("on_cleared", "ruin_then_recolonise"))

		var field_notes := "%s\nLair Class: %s · Capacity: %d · Raid Radius: %.1f km · On Cleared: %s." % [
			notes, _titleize_slug(lclass), cap, raid_km, _titleize_slug(cleared),
		]

		_register_entry({
			"id": "lair:%s" % lid,
			"slug": lid,
			"chapter": CHAPTER_WILDLIFE,
			"kind": "lair",
			"title": title,
			"subtitle": "Lair · %s · Raid %.0f km" % [_titleize_slug(lclass), raid_km],
			"rollout": "M8",
			"group": lclass,
			"dark": is_dark,
			"summary": notes,
			"field_notes": field_notes,
			"fog_hint": "Rumoured %s lair. Scout its outer signs to assess threat stage and raid radius." % lclass,
			"tags": ["lair", lclass, cleared],
			"badge_primary": "Lair: " + _titleize_slug(lclass),
			"badge_secondary": "Cap %d" % cap,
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
		var cdate := String(chronicle.call(&"get_date")).strip_edges() if chronicle.has_method(&"get_date") else ("Year %d" % cyear)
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
						var sname := String(sd.get("name", "Town #%d" % (sid & 0xFFFF)))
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
			var fname_raw := String(r.get("name", "Realm #%d" % (fid & 0xFFFF))).strip_edges()
			var fname := fname_raw.substr(0, 1).to_upper() + fname_raw.substr(1) if fname_raw.length() > 0 else "Realm"
			var cap_id := int(r.get("capital", 0))
			var cap_name := String(setl_by_id.get(cap_id, "Seat Unclaimed"))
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

			var status_str := ("At War (%d)" % wars) if wars > 0 else ("Sovereign" if alive else "Fallen")
			var summary := "Blazon: %s — %d %s, %d souls (%s)." % [
				blazon, tcount, ("town" if tcount == 1 else "towns"), pop, status_str,
			]
			var field_notes := "Official Blazon: %s.\nDivision: %s · Charge: %s · Culture: %s · Rule of Tincture: %s.\nCapital: %s · Sovereign: %s · Towns (%d): %s.\nPopulation: %d · Active Wars: %d · Territory Cells: %d (Borders: %d)." % [
				blazon,
				_titleize_slug(div),
				_titleize_slug(chg),
				_titleize_slug(String(arms.get("culture_id", "hearthfolk"))),
				("Verified" if bool(arms.get("rule_of_tincture_ok", false)) else "Flagged"),
				cap_name,
				(leader if leader != "" else "Council / Regency"),
				tcount,
				(", ".join(towns_list.slice(0, 6)) if not towns_list.is_empty() else "Unlanded"),
				pop,
				wars,
				cells,
				borders,
			]

			# Worldgen v2 (docs/prod/worldgen/RECORDS.md section 3): how the realm is ruled, when it was founded, its story.
			var gov := String(r.get("government", ""))
			var story := String(r.get("story", "")).strip_edges()
			if gov != "" and r.has("founded_year"):
				var fy := int(r["founded_year"])
				field_notes += "\nGovernment: %s · Founded: %s." % [_titleize_slug(gov), ("year %d" % fy) if fy >= 0 else ("%d years before the chronicle opens" % -fy)]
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
				"subtitle": "%s · %d %s · %s" % [_titleize_slug(String(arms.get("culture_id", "hearthfolk"))), tcount, ("Town" if tcount == 1 else "Towns"), status_str],
				"rollout": "LIVE",
				"group": String(arms.get("culture_id", "hearthfolk")),
				"dark": not alive,
				"summary": summary,
				"field_notes": field_notes,
				"fog_hint": "Unrecorded sovereign banner. Encounter emissaries or enter this realm's marches to record its blazon.",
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
				"entity_name": "%s Banner" % _titleize_slug(cid),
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
				"title": "%s Heraldic Tradition" % _titleize_slug(cid),
				"subtitle": "%s · %s" % [_titleize_slug(String(arms["division"])), _titleize_slug(String(arms["charge"]))],
				"rollout": "M8",
				"group": cid,
				"dark": cid == "goblin_warren",
				"summary": "Exemplar Blazon: %s." % blazon,
				"field_notes": "Exemplar Blazon: %s.\nBind a live Chronicle to enumerate sovereign realms, capitals, and town counts." % blazon,
				"fog_hint": "Cultural armorial tradition awaiting Chronicle chronicle synchronization.",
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
		var glyph := String(sth.get("glyph", "arcane sigil"))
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

		var field_notes := "%s\nSubstance: %s (%s) · Verb: %s · Practitioner: %s · Base Will Cost: %d · Legality: %s.\nSigil: %s.\nPaired Reagents: %s.\nCanonical Spells: %s." % [
			does_txt,
			subst_name,
			prop,
			_titleize_slug(verb),
			_titleize_slug(pract),
			cost,
			_titleize_slug(legal),
			glyph,
			(", ".join(paired_reag) if not paired_reag.is_empty() else "None"),
			(", ".join(sample_spells) if not sample_spells.is_empty() else "Composed live"),
		]

		_register_entry({
			"id": "arcana:school_%s" % sid,
			"slug": "school_%s" % sid,
			"aliases": [sid, school_name.to_lower()],
			"chapter": CHAPTER_ARCANA,
			"kind": "school",
			"title": "%s (%s)" % [school_name, subst_name],
			"subtitle": "Magic School · %s · Legality: %s" % [_titleize_slug(prop), _titleize_slug(legal)],
			"rollout": "M9",
			"group": "school",
			"dark": sid == "rot",
			"summary": does_txt,
			"field_notes": field_notes,
			"fog_hint": "Unstudied arcane school. Witness spellcraft or read a treatise to record its MatterSim laws.",
			"tags": ["arcana", "school", sid, school_name.to_lower(), legal, "M9"],
			"badge_primary": "School: " + school_name,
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
		var glyph := String(fth.get("glyph", "form sigil"))
		var fverb := String(fth.get("verb", "cast"))
		var cmult := float(frow.get("cost_mult", 1.0))
		var rng_m := float(frow.get("range_m", 0.0))
		var rad := int(frow.get("radius_cells", 0))
		var shape := String(frow.get("shape", ""))
		var witness := int(frow.get("witness_radius_m", 15))
		var doc := String(frow.get("doc", ""))

		var field_notes := "%s\nForm Geometry: %s · Range: %.1f m · Cost Multiplier: %.1fx · Witness Radius: %d m.\nGesture Verb: %s · Glyph: %s." % [
			doc, shape, rng_m, cmult, witness, _titleize_slug(fverb), glyph,
		]

		_register_entry({
			"id": "arcana:form_%s" % fid,
			"slug": "form_%s" % fid,
			"aliases": [fid],
			"chapter": CHAPTER_ARCANA,
			"kind": "form",
			"title": "%s Form (%s)" % [fname, _titleize_slug(fid)],
			"subtitle": "Spell Form · Range %.0fm · %.1fx Will" % [rng_m, cmult],
			"rollout": "M9",
			"group": "form",
			"dark": false,
			"summary": doc,
			"field_notes": field_notes,
			"fog_hint": "Uncharted spell geometry. Observe casters shaping this form to record its radius and witness footprint.",
			"tags": ["arcana", "form", fid, fname.to_lower(), "M9"],
			"badge_primary": "Form: " + fname,
			"badge_secondary": "%.1fx Will" % cmult,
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
		var title := _titleize_slug(rtag.trim_prefix("reagent.")) + " Reagent"
		var field_notes := "%s\nPaired Schools: %s · Intensity Multiplier: %.1fx.\nKnown Specimens: %s.\nPrimary Sources: %s." % [
			extra,
			", ".join(subs),
			mult,
			(", ".join(nouns) if not nouns.is_empty() else rtag),
			(", ".join(srcs) if not srcs.is_empty() else "Wild forage"),
		]

		_register_entry({
			"id": "arcana:reagent_%s" % _slugify(rtag),
			"slug": _slugify(rtag),
			"aliases": [rtag],
			"chapter": CHAPTER_ARCANA,
			"kind": "reagent",
			"title": title,
			"subtitle": "Reagent · %s · %.1fx Intensity" % [", ".join(subs), mult],
			"rollout": "M9",
			"group": "reagent",
			"dark": rtag == "reagent.grave",
			"summary": extra,
			"field_notes": field_notes,
			"fog_hint": "Uncatalogued arcane reagent. Gather or buy specimens to learn school pairings.",
			"tags": ["arcana", "reagent", rtag, "M9"] + subs,
			"badge_primary": "Reagent",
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
		var hazard := String(prow.get("hazard", "Standard workshop ventilation."))
		var base_note := String(brow.get("notes", ""))
		var summary := "Alchemical %s via %s (%s to %s) on %s for %s delivery." % [
			_titleize_slug(akey), _titleize_slug(proc_id), _heat_words(lo_c), _heat_words(hi_c), _titleize_slug(base_id), delivery,
		]
		var field_notes := "%s\nExtraction: %.2f · Concentration: %.2f · Base Notes: %s.\nDeep-Mode Hazard: %s" % [
			summary,
			float(prow.get("extract", 0.5)),
			float(prow.get("concentrate", 1.0)),
			(base_note if base_note != "" else "Standard solvent"),
			hazard,
		]

		_register_entry({
			"id": "arcana:formula_%s" % akey,
			"slug": "formula_%s" % akey,
			"aliases": ["alchemy_" + akey],
			"chapter": CHAPTER_ARCANA,
			"kind": "alchemy_formula",
			"title": "Alchemical %s" % _titleize_slug(akey),
			"subtitle": "Alchemy Formula · %s · %s to %s" % [_titleize_slug(delivery), _heat_words(lo_c), _heat_words(hi_c)],
			"rollout": "M9",
			"group": "alchemy",
			"dark": false,
			"summary": summary,
			"field_notes": field_notes,
			"fog_hint": "Unbrewed alchemical formula. Experiment at an alembic to record temperatures and still hazards.",
			"tags": ["arcana", "alchemy", akey, proc_id, base_id, delivery, "M9"],
			"badge_primary": "Alchemy",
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
		var summary := "Exotic forge hearth (%s), %s; requires %s & skill %d+." % [
			hs_id.trim_prefix("hs.").replace("_", " "), _heat_words(peak_c), _titleize_slug(site_tag), min_sk,
		]
		var field_notes := "%s\nStation: %s · Heat Source: %s · Site Requirement: %s · Minimum Smithing Skill: %d." % [
			summary, String(frow.get("station", "")), hs_id, _titleize_slug(site_tag), min_sk,
		]

		_register_entry({
			"id": "arcana:forge_%s" % fkey,
			"slug": "forge_%s" % fkey,
			"aliases": [fkey],
			"chapter": CHAPTER_ARCANA,
			"kind": "exotic_forge",
			"title": label,
			"subtitle": "Exotic Forge · %s · Skill %d+" % [_heat_words(peak_c), min_sk],
			"rollout": "M9",
			"group": "exotic_forge",
			"dark": false,
			"summary": summary,
			"field_notes": field_notes,
			"fog_hint": "Rumoured exotic hearth. Discover a compatible forge site to unlock metallurgical notes.",
			"tags": ["arcana", "alchemy", "forge", fkey, hs_id, site_tag, "M9"],
			"badge_primary": "Exotic Forge",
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
		var doc := String(row.get("doc", "Notable point of interest."))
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

		var rollout := "M8_BACKLOG" if is_backlog else "CATALOG"
		var lot_str := ""
		if is_backlog and BacklogPoisBuilder.LOT_SIZES.has(sn):
			var ls: Vector3i = BacklogPoisBuilder.LOT_SIZES[sn]
			lot_str = " · Voxel Lot: %d×%d×%d" % [ls.x, ls.y, ls.z]

		var biomes_disp: Array[String] = []
		for b: String in biomes:
			biomes_disp.append(_titleize_slug(b))
		var field_notes := "%s\nPlacement: %s · Min Spacing: %.1f km · Builder: %s%s.\nBiomes: %s.\nTriggered Situations: %s." % [
			doc,
			_titleize_slug(placement),
			spacing,
			builder,
			lot_str,
			(", ".join(biomes_disp.slice(0, 8)) if not biomes_disp.is_empty() else "Regional"),
			(", ".join(sits) if not sits.is_empty() else "None"),
		]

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
			"subtitle": "%s · %s · %.1f km spacing" % [("Voxel POI" if is_backlog else "Landmark"), _titleize_slug(placement), spacing],
			"rollout": rollout,
			"group": placement,
			"dark": is_dark,
			"summary": doc,
			"field_notes": field_notes,
			"fog_hint": "Uncharted landmark (%s). Travel off the main road to discover and map this site." % _titleize_slug(placement),
			"tags": tags,
			"badge_primary": "Backlog POI" if is_backlog else "Landmark",
			"badge_secondary": "Dark Site" if is_dark else _titleize_slug(placement),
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
		var good_lbl := String(g.get("base_good_label", "Guild Wares"))
		var tuition := int(g.get("tuition_cp", 60))
		var dues := int(g.get("weekly_dues_cp", 20))
		var fine := int(g.get("tariff_fine_cp", 120))
		var cult := String(g.get("preferred_culture", "hearthfolk"))
		var tasks: Array = g.get("tasks", []) as Array
		var summary := "%s chartered craft brotherhood (%s hallmark) regulating %s and commercial workshop licences." % [
			_titleize_slug(cult), prefix, good_lbl,
		]
		var notes := "Hallmark Assay Prefix: %s · Staple Good: %s (%s a unit).\nApprentice Tuition: %s · Weekly Dues: %s · Unlicensed Tariff Fine: %s.\nJourneyman Trials: %s." % [
			prefix, good_lbl, VoiceWords.money(int(g.get("base_good_unit_cp", 25))), VoiceWords.money(tuition), VoiceWords.money(dues), VoiceWords.money(fine),
			", ".join(tasks),
		]
		_register_entry({
			"id": "inst:guild_%s" % slug,
			"slug": "guild_%s" % slug,
			"aliases": [gname.to_lower(), prefix.to_lower()],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "guild",
			"title": gname,
			"subtitle": "Craft Guild · Hallmark %s · %s" % [prefix, _titleize_slug(cult)],
			"rollout": "W4",
			"group": "guild",
			"dark": false,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": "Chartered craft guild. Visit the guildhall or examine a hallmarked masterwork to record its bylaws.",
			"tags": ["institution", "guild", slug, prefix.to_lower(), cult],
			"badge_primary": "Craft Guild",
			"badge_secondary": "Hallmark " + prefix,
			"accent_hex": "#8c4a27",
			"meta": {
				"category": "Craft Guild",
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
		var spec := String(c.get("specialty", "Arcane Discipline"))
		var motto := String(c.get("motto", ""))
		var sanctioned := bool(c.get("orthodox_sanctioned", true))
		var summary := "Collegium seat devoted to %s. Motto: \"%s\"." % [spec, motto]
		var notes := "Specialty: %s\nCollegium Motto: \"%s\"\nOrthodox Standing: %s · Charge: %s on %s/%s.\nLey-Line Dead-Zone Threshold: 15%% flux; recharge +8.5%%/day." % [
			spec, motto, ("Orthodox Sanctioned" if sanctioned else "Restricted / Under Scrutiny"),
			_titleize_slug(String(c.get("charge", "star"))),
			_titleize_slug(String(c.get("field_primary", "azure"))),
			_titleize_slug(String(c.get("field_secondary", "sable"))),
		]
		_register_entry({
			"id": "inst:college_%s" % ckey,
			"slug": "college_%s" % ckey,
			"aliases": [cname.to_lower(), ckey],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "college",
			"title": cname,
			"subtitle": "Arcane College · %s" % spec,
			"rollout": "W4",
			"group": "college",
			"dark": not sanctioned,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": "Collegium faculty of the Arcane Academy. Defend a thesis or inspect a ley-node to log its rites.",
			"tags": ["institution", "college", "academy", ckey, "sanctioned" if sanctioned else "forbidden"],
			"badge_primary": "Arcane College",
			"badge_secondary": "Sanctioned" if sanctioned else "Restricted",
			"accent_hex": "#4a3b82" if sanctioned else "#5d234a",
			"meta": {
				"category": "Arcane College",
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
		var cant := String(s.get("cant_mark", "Chalk Mark"))
		var fence_pct := int(s.get("base_fence_cut_bp", 2000)) / 100
		var tithe_pct := float(int(s.get("tithe_rate_bp", 800))) / 100.0
		var summary := "Clandestine underworld syndicate specializing in %s, marked in Thieves' Cant by the %s." % [spec, cant]
		var notes := "Syndicate Specialty: %s · Thieves' Cant Sign: %s.\nFence Cut: %d%% · Syndicate Tithe: %.1f%% · Masterwork Skeleton Pick: %s.\nKnown Safehouse Archetype: %s." % [
			spec, cant, fence_pct, tithe_pct, VoiceWords.money(int(s.get("masterwork_pick_cost_cp", 220))),
			_titleize_slug(String(s.get("den_diorama", "cellar"))),
		]
		_register_entry({
			"id": "inst:syndicate_%s" % sid,
			"slug": "syndicate_%s" % sid,
			"aliases": [sname.to_lower(), sid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "syndicate",
			"title": sname,
			"subtitle": "Underworld Syndicate · %s" % spec,
			"rollout": "W4",
			"group": "syndicate",
			"dark": true,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": "Shadow syndicate operating beneath city watch patrols. Decode Thieves' Cant chalk marks to uncover them.",
			"tags": ["institution", "syndicate", "underworld", sid, "dark"],
			"badge_primary": "Syndicate",
			"badge_secondary": "Fence %d%%" % fence_pct,
			"accent_hex": "#4d2738",
			"meta": {
				"category": "Underworld Syndicate",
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
		var summary := "%s mineral deposit anchored in %s regions (%s), assayed at %d%% base purity." % [
			oname, terrain, strat_lbl, purity_pct,
		]
		var notes := "Preferred Stratum: %s · Host Terrain: %s · Craft Material: %s.\nBase Purity: %d%% · Typical Reserve: %d tons · Assay Valuation: %s a ton.\nFiredamp Add: +%d%% · Seepage Add: +%d%%." % [
			strat_lbl, terrain, String(o.get("craft_material", "")), purity_pct, res_tons, VoiceWords.money(val_cp),
			int(o.get("methane_add_bp", 0)) / 100, int(o.get("water_add_bp", 0)) / 100,
		]
		_register_entry({
			"id": "inst:ore_%s" % oid,
			"slug": "ore_%s" % oid,
			"aliases": [oname.to_lower(), oid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "ore",
			"title": oname,
			"subtitle": "Ore Stratum · %s · %s a ton" % [strat_lbl, VoiceWords.money(val_cp)],
			"rollout": "W4",
			"group": "ore",
			"dark": strat_id == "deep_seam",
			"summary": summary,
			"field_notes": notes,
			"fog_hint": "Subsurface mineral vein. Prospect a Chronicle hill, bog, or mountain claim to assay its purity.",
			"tags": ["institution", "ore", "mining", oid, strat_id, terrain.to_lower()],
			"badge_primary": "Ore Stratum",
			"badge_secondary": "%d%% Purity" % purity_pct,
			"accent_hex": "#6a5c46" if oid != "silver_galena" else "#5c6d80",
			"meta": {
				"category": "Geological Ore Stratum",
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
		"agnatic_primogeniture": "Eldest legitimate son inherits the crown and undivided demesne; collateral male lines follow.",
		"absolute_primogeniture": "Eldest legitimate child inherits regardless of sex, preserving undivided realm sovereignty.",
		"elective_witan": "Realm magnates and Witan electors vote among royal claimants; patronage and legitimacy decide the throne.",
		"gavelkind_partition": "Sovereign title passes to the eldest heir while subsidiary fiefs divide equitably among younger siblings.",
	}
	for lid: String in NobleDynastySim.VALID_SUCCESSION_LAWS:
		law_cnt += 1
		var llbl := String(NobleDynastySim.SUCCESSION_LAW_LABELS.get(lid, _titleize_slug(lid)))
		var lsum := String(LAW_SUMMARIES.get(lid, "Medieval crown succession charter governing dynastic transfer."))
		var notes := "%s\nCoronation Consecration Legitimacy Bonus: +%d%% · Homage Bonus: +%d%%.\nContested Succession Ceiling: %d%% · Marshalled Arms Modes: Quarterly & Impaled." % [
			lsum,
			NobleDynastySim.CONSECRATION_LEGITIMACY_BONUS_BP / 100,
			NobleDynastySim.HOMAGE_BASE_LEGITIMACY_BONUS_BP / 100,
			NobleDynastySim.CONTESTED_LEGITIMACY_CEILING_BP / 100,
		]
		_register_entry({
			"id": "inst:law_%s" % lid,
			"slug": "law_%s" % lid,
			"aliases": [llbl.to_lower(), lid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "law",
			"title": llbl,
			"subtitle": "Succession Law · Crown & Fief Jurisprudence",
			"rollout": "W4",
			"group": "law",
			"dark": false,
			"summary": lsum,
			"field_notes": notes,
			"fog_hint": "Constitutional realm law. Attend a royal coronation or inspect a noble charter to study its clauses.",
			"tags": ["institution", "law", "dynasty", "succession", lid],
			"badge_primary": "Inheritance Law",
			"badge_secondary": "Dynasty Charter",
			"accent_hex": "#7f2424",
			"meta": {
				"category": "Inheritance Law",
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
		var summary := "Wayfarer highway encounter along Chronicle trade corridors (threat %d%%, map pin: %s)." % [
			threat_pct, _titleize_slug(pin_t),
		]
		var notes := "Threat Rating: %d%% · Clear Bounty: %s · Base Toll: %s · Cartography Pin: %s.\nResolution Approaches: %s." % [
			threat_pct, VoiceWords.money(bounty), VoiceWords.money(toll), _titleize_slug(pin_t), ", ".join(apps),
		]
		_register_entry({
			"id": "inst:road_%s" % aid,
			"slug": "road_%s" % aid,
			"aliases": [albl.to_lower(), aid],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "road",
			"title": albl,
			"subtitle": "Road Encounter · Threat %d%% · %d Approaches" % [threat_pct, apps.size()],
			"rollout": "W4",
			"group": "road",
			"dark": aid == "blood_moon_revenant",
			"summary": summary,
			"field_notes": notes,
			"fog_hint": "Highway encounter along inter-settlement corridors. Scout trade roads to chart regional encounter weights.",
			"tags": ["institution", "road", "encounter", aid, pin_t],
			"badge_primary": "Road Encounter",
			"badge_secondary": "Threat %d%%" % threat_pct,
			"accent_hex": "#7b3a2e" if threat_pct >= 45 else "#2f6b48",
			"meta": {
				"category": "Road Encounter Archetype",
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
		var summary := "%s pedigree breed line valued at %s, bred for noble stables, hawking mews, and royal chases." % [
			bcat, VoiceWords.money(val_cp),
		]
		var notes := "Breed Class: %s · Base Valuation: %s · Daily Fodder: %d units · Winter Ailment: %s.\nBaseline Genetics — Speed %d%% · Stamina %d%% · Courage %d%% · Temperament %d%%.\nCoat / Plumage Morphs: %s." % [
			bcat, VoiceWords.money(val_cp), int(b.get("daily_fodder", 1)), _titleize_slug(String(b.get("winter_ailment", ""))),
			int(traits.get("speed_bp", 7000)) / 100, int(traits.get("stamina_bp", 7000)) / 100,
			int(traits.get("courage_bp", 7000)) / 100, int(traits.get("temperament_bp", 7000)) / 100,
			", ".join(morphs),
		]
		_register_entry({
			"id": "inst:breed_%s" % sp,
			"slug": "breed_%s" % sp,
			"aliases": [blbl.to_lower(), sp],
			"chapter": CHAPTER_INSTITUTIONS,
			"kind": "breed",
			"title": blbl,
			"subtitle": "Breed Line · %s · Base %s" % [bcat, VoiceWords.money(val_cp)],
			"rollout": "W4",
			"group": "breed",
			"dark": false,
			"summary": summary,
			"field_notes": notes,
			"fog_hint": "Champion pedigree bloodline. Visit a royal stud estate, falconry mews, or hunting kennel to record its traits.",
			"tags": ["institution", "breed", "stables", sp, bcat.to_lower()],
			"badge_primary": "Breed Line",
			"badge_secondary": bcat,
			"accent_hex": "#8a6827",
			"meta": {
				"category": "Companion Breed Line",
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
			"subtitle": "Manor Estate Tier · Deed %s · %d Rooms" % [VoiceWords.money(price), rooms],
			"rollout": "W4",
			"group": "estate",
			"dark": false,
			"summary": "Freehold deed tier (%d rooms, %d tenant holdings) supporting hearths, retainers, and heirloom halls." % [rooms, tenants],
			"field_notes": "Deed Valuation: %s · Room Slots: %d · Tenant Holdings: %d.\nSteward reduces upkeep waste by 20%%; Groom discounts caravan deliveries by 30%%." % [VoiceWords.money(price), rooms, tenants],
			"fog_hint": "Landed freehold tier. Inspect a manor charter or speak with a bailiff to record its upkeep terms.",
			"tags": ["institution", "estate", "manor", tid],
			"badge_primary": "Estate Tier",
			"badge_secondary": "Deed %s" % VoiceWords.money(price),
			"accent_hex": "#7a5b32",
			"meta": {"category": "Manor Estate Tier", "tier_id": tid, "deed_price_cp": price, "room_slot_cap": rooms, "tenant_holdings": tenants},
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
			"subtitle": "Printed Treatise Genre · %s (%d to study)" % [sk, xp],
			"rollout": "W4",
			"group": "press",
			"dark": gid == "satirical_pamphlet",
			"summary": "Movable-type & scriptorium genre printed across Chronicle presses, advancing literacy and %s mastery." % sk,
			"field_notes": "Skill Family: %s · Study: %d (a quarter more when bound as gold-leaf manuscript).\nBanned underground pamphlets command 3.0x black-market margins under watch raid risk." % [sk, xp],
			"fog_hint": "Printed literary tradition. Visit a Chronicle library or printshop to catalogue its editions.",
			"tags": ["institution", "press", "library", gid],
			"badge_primary": "Press Genre",
			"badge_secondary": "Study %d" % xp,
			"accent_hex": "#3d586e",
			"meta": {"category": "Literary Genre", "genre_id": gid, "skill_family": sk, "base_study_xp": xp},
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
			"subtitle": "Free Company Arm · Wage %s a day · Power %d" % [VoiceWords.money(wage), pwr],
			"rollout": "W4",
			"group": "merc",
			"dark": false,
			"summary": "Chartered mercenary company arm mustered for Chronicle realm campaigns, sieges, and road escorts.",
			"field_notes": "Daily Wage: %s a soldier · Combat Power: %d · Mutiny Floor: 25%% morale.\nUnpaid companies risk desertion, camp mutiny, or turncoat bribes from rival sovereigns." % [VoiceWords.money(wage), pwr],
			"fog_hint": "Mercenary arm of the Free Companies. Inspect a war contract or muster camp to record its pay scale.",
			"tags": ["institution", "merc", "mercenary", uid],
			"badge_primary": "Free Company",
			"badge_secondary": "%s a day" % VoiceWords.money(wage),
			"accent_hex": "#6c3024",
			"meta": {"category": "Mercenary Unit Arm", "arm_id": uid, "daily_wage_cp": wage, "combat_power": pwr},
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
		var summary := "%s canonical entry from %s (%s)." % [pillar_title, sim_class, sub_detail]
		var notes := "%s — Live Pillar Registry (%s).\nSpecification: %s." % [
			pillar_title,
			sim_class,
			(" · ".join(spec_facts) if not spec_facts.is_empty() else title),
		]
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
			"fog_hint": "Living-world %s entry (%s). Inspect regional guild halls or Chronicle notices to log full craft & civic notes." % [pillar_title, sim_class],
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
		var summary := "%s canonical entry registered live in %s (%s)." % [pillar_title, sim_class, sub_detail]
		var notes := "%s — Live Pillar Registry (%s).\nSpecification: %s." % [
			pillar_title, sim_class, (" · ".join(spec_facts) if not spec_facts.is_empty() else title),
		]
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
			"fog_hint": "Living-world %s tradition (%s). Visit the local workshop or waystone to unlock full notes." % [pillar_title, sim_class],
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
			"subtitle": String(spec.get("subtitle", "Living Realm Landmark")),
			"rollout": rollout,
			"group": String(spec.get("group", "playable_realms")),
			"dark": bool(spec.get("dark", false)),
			"summary": String(spec.get("summary", title)),
			"field_notes": String(spec.get("field_notes", String(spec.get("summary", title)))),
			"fog_hint": String(spec.get("fog_hint", "Visit this landmark in the playable realms to record full Chronicle notes.")),
			"tags": tags,
			"badge_primary": String(spec.get("badge_primary", "Realm Landmark")),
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

	var n_hor := _register_pillar_dict_catalog(c, "horology_train", "horology", "Horology & Bells", "HorologyBellSim", "horology", "Clockwork", "#8c6227", HorologyBellSim.TRAIN_SPECS, HorologyBellSim.TRAIN_ORDER)
	n_hor += _register_pillar_dict_catalog(c, "horology_inst", "horology", "Horology & Bells", "HorologyBellSim", "horology", "Timepiece", "#8c6227", HorologyBellSim.INSTRUMENT_SPECS)
	by_kind["horology"] = n_hor
	total += n_hor

	var n_arm := _register_pillar_dict_catalog(c, "armoury_tier", "armoury", "Royal Armoury", "RoyalArmourySim", "armoury", "Armour", "#5a6470", RoyalArmourySim.ARMOUR_TIER_SPECS, RoyalArmourySim.ARMOUR_TIER_ORDER)
	n_arm += _register_pillar_dict_catalog(c, "armoury_billet", "armoury", "Royal Armoury", "RoyalArmourySim", "armoury", "Steel Billet", "#5a6470", RoyalArmourySim.BILLET_SPECS)
	by_kind["armoury"] = n_arm
	total += n_arm

	var n_cer := _register_pillar_dict_catalog(c, "ceramics_clay", "ceramics", "Ceramics & Majolica", "CeramicsMajolicaSim", "ceramics", "Clay Body", "#a35432", CeramicsMajolicaSim.CLAY_SPECS, CeramicsMajolicaSim.CLAY_ORDER)
	n_cer += _register_pillar_dict_catalog(c, "ceramics_glaze", "ceramics", "Ceramics & Majolica", "CeramicsMajolicaSim", "ceramics", "Tin Glaze", "#a35432", CeramicsMajolicaSim.GLAZE_CATALOG, CeramicsMajolicaSim.GLAZE_ORDER)
	by_kind["ceramics"] = n_cer
	total += n_cer

	var n_pap := _register_pillar_dict_catalog(c, "papermill_ink", "papermills", "Papermills & Vellum", "PapermillVellumSim", "scriptorium", "Archival Ink", "#6e5638", PapermillVellumSim.INK_SPECS)
	n_pap += _register_pillar_array_catalog(c, "papermill_prod", "papermills", "Papermills & Vellum", "PapermillVellumSim", "scriptorium", "Folio Stock", "#6e5638", PapermillVellumSim.VALID_PRODUCT_KINDS)
	by_kind["scriptorium"] = n_pap
	total += n_pap

	var n_lut := _register_pillar_dict_catalog(c, "luthier_inst", "luthiers", "Luthiers & Pipe Organs", "LuthierOrganSim", "music_craft", "Instrument", "#8b4e2b", LuthierOrganSim.INSTRUMENT_SPECS, LuthierOrganSim.INSTRUMENT_ORDER)
	n_lut += _register_pillar_dict_catalog(c, "luthier_wood", "luthiers", "Luthiers & Pipe Organs", "LuthierOrganSim", "music_craft", "Tonewood", "#8b4e2b", LuthierOrganSim.WOOD_SPECS, LuthierOrganSim.WOOD_ORDER)
	by_kind["music_craft"] = n_lut
	total += n_lut

	var n_opt := _register_pillar_dict_catalog(c, "optics_inst", "optics", "Optics & Lighthouses", "OpticsLensSim", "optics", "Optics", "#376582", OpticsLensSim.INSTRUMENT_SPECS, OpticsLensSim.INSTRUMENT_ORDER)
	n_opt += _register_pillar_dict_catalog(c, "optics_glass", "optics", "Optics & Lighthouses", "OpticsLensSim", "optics", "Crown Glass", "#376582", OpticsLensSim.GLASS_SPECS, OpticsLensSim.GLASS_ORDER)
	by_kind["optics"] = n_opt
	total += n_opt

	var n_tan := _register_pillar_dict_catalog(c, "tannery_hide", "tannery", "Tannery & Saddlery", "TannerySaddlerySim", "leathercraft", "Hide", "#754829", TannerySaddlerySim.HIDE_SPECS)
	n_tan += _register_pillar_dict_catalog(c, "tannery_arm", "tannery", "Tannery & Saddlery", "TannerySaddlerySim", "leathercraft", "Leatherwork", "#754829", TannerySaddlerySim.ARMOUR_FORM_SPECS)
	by_kind["leathercraft"] = n_tan
	total += n_tan

	var n_whl := _register_pillar_dict_catalog(c, "wheel_cls", "wheelwrights", "Wheelwrights & Coaches", "WheelwrightCarriageSim", "coachcraft", "Wheel", "#7a5b32", WheelwrightCarriageSim.WHEEL_CLASS_SPECS, WheelwrightCarriageSim.WHEEL_CLASS_ORDER)
	n_whl += _register_pillar_dict_catalog(c, "carriage_cls", "wheelwrights", "Wheelwrights & Coaches", "WheelwrightCarriageSim", "coachcraft", "Coach", "#7a5b32", WheelwrightCarriageSim.CARRIAGE_CLASS_SPECS, WheelwrightCarriageSim.CARRIAGE_CLASS_ORDER)
	by_kind["coachcraft"] = n_whl
	total += n_whl

	var n_ch := _register_pillar_dict_catalog(c, "chandler_bot", "chandlers", "Wax Chandlers & Perfumery", "ChandlersPerfumerySim", "perfumery", "Botanical", "#945a78", ChandlersPerfumerySim.BOTANICAL_SPECS, ChandlersPerfumerySim.BOTANICAL_ORDER)
	by_kind["perfumery"] = n_ch
	total += n_ch

	var n_gld := _register_pillar_dict_catalog(c, "goldsmith_alloy", "goldsmiths", "Goldsmiths & Lapidaries", "GoldsmithLapidarySim", "goldsmith", "Precious Alloy", "#a37b24", GoldsmithLapidarySim.ALLOY_SPECS, GoldsmithLapidarySim.ALLOY_ORDER)
	n_gld += _register_pillar_dict_catalog(c, "goldsmith_gem", "goldsmiths", "Goldsmiths & Lapidaries", "GoldsmithLapidarySim", "goldsmith", "Gemstone", "#a37b24", GoldsmithLapidarySim.GEM_SPECS, GoldsmithLapidarySim.GEM_ORDER)
	by_kind["goldsmith"] = n_gld
	total += n_gld

	var n_scu := _register_pillar_dict_catalog(c, "sculptor_marble", "sculptors", "Marble Sculptors & Bronze", "SculptorFoundrySim", "fine_arts", "Statuary Marble", "#6f6860", SculptorFoundrySim.MARBLE_SPECS, SculptorFoundrySim.MARBLE_VARIETIES)
	n_scu += _register_pillar_dict_catalog(c, "sculptor_statue", "sculptors", "Marble Sculptors & Bronze", "SculptorFoundrySim", "fine_arts", "Monument", "#6f6860", SculptorFoundrySim.STATUE_SPECS)
	n_scu += _register_pillar_dict_catalog(c, "fresco_pigment", "frescoes", "Buon Fresco & Pigments", "BuonFrescoSim", "fine_arts", "Fresco Pigment", "#345c8a", BuonFrescoSim.PIGMENT_SPECS, BuonFrescoSim.PIGMENT_ORDER)
	n_scu += _register_pillar_dict_catalog(c, "glassworks_col", "forestry", "Forestry & Glassworks", "ForestryGlassworksSim", "fine_arts", "Stained Glass", "#8c3535", ForestryGlassworksSim.GLASS_COLOR_SPECS, ForestryGlassworksSim.GLASS_COLOR_ORDER)
	by_kind["fine_arts"] = n_scu
	total += n_scu

	var n_tex := _register_pillar_dict_catalog(c, "textile_dye", "textiles", "Textiles & Sericulture", "TextileSumptuarySim", "textiles", "Guild Dye", "#753864", TextileSumptuarySim.DYE_CATALOG, TextileSumptuarySim.DYE_ORDER)
	n_tex += _register_pillar_dict_catalog(c, "textile_attire", "textiles", "Textiles & Sericulture", "TextileSumptuarySim", "textiles", "Sumptuary Robe", "#753864", TextileSumptuarySim.ATTIRE_CATALOG)
	by_kind["textiles"] = n_tex
	total += n_tex

	# Wave 6 Interactive Mechanics: Wardlocks & Dungeon Traps (LockpickTrapStealthSim)
	var n_heist := _register_pillar_dict_catalog(c, "heist_lock", "stealth_heists", "Lockpicking & Wardlocks", "LockpickTrapStealthSim", "lockcraft", "Wardlock Tier", "#5c506b", LockpickTrapStealthSim.LOCK_TIERS, LockpickTrapStealthSim.LOCK_TIER_ORDER, false, "W6")
	n_heist += _register_pillar_dict_catalog(c, "heist_trap", "stealth_heists", "Dungeon & Manor Traps", "LockpickTrapStealthSim", "lockcraft", "Trap Mechanism", "#7a3636", LockpickTrapStealthSim.TRAP_SPECS, LockpickTrapStealthSim.TRAP_TYPE_ORDER, true, "W6")
	by_kind["stealth_heists"] = n_heist
	total += n_heist

	# Wave 6 Interactive Mechanics: 5 Reliquary Dungeon Mechanisms (DungeonPuzzleEngine)
	var puzzle_mech_specs := {
		"rune_dial_obelisk": {
			"label": "Rotating Rune Dial Obelisk",
			"rings": DungeonPuzzleEngine.RING_NAMES.size(),
			"symbols": DungeonPuzzleEngine.RUNE_SYMBOLS.size(),
			"accessibility": "G-33 Geometric Reliefs",
			"vault": "Sunken Reliquary",
		},
		"counterweight_portcullis": {
			"label": "Counterweight Portcullis",
			"target_kg": DungeonPuzzleEngine.PORTCULLIS_TARGET_MILLI_KG / 1000,
			"plates": DungeonPuzzleEngine.PLATE_IDS.size(),
			"ballast_kinds": DungeonPuzzleEngine.CRATE_MASS_SPECS_MILLI_KG.size(),
			"vault": "Sunken Reliquary",
		},
		"floodgate_sluice_cistern": {
			"label": "Floodgate Sluice Cistern",
			"cisterns": DungeonPuzzleEngine.CISTERN_IDS.size(),
			"valves": DungeonPuzzleEngine.VALVE_SPECS.size(),
			"raft_min_mm": DungeonPuzzleEngine.RAFT_LEDGE_MIN_MM,
			"quench_mm": DungeonPuzzleEngine.FIRE_QUENCH_MIN_MM,
		},
		"brazier_mirror_relay": {
			"label": "Brazier-Mirror Ray Relay",
			"mirrors": DungeonPuzzleEngine.MIRROR_LAYOUT.size(),
			"grid": "%dx%d" % [DungeonPuzzleEngine.MIRROR_GRID_W, DungeonPuzzleEngine.MIRROR_GRID_H],
			"step_deg": 45,
			"target": "Sealed Wax Clasp",
		},
		"acoustic_bell_flagstones": {
			"label": "Acoustic Bell Flagstones",
			"flagstones": DungeonPuzzleEngine.FLAGSTONE_IDS.size(),
			"accessibility": "G-33 Visual Pulse Glyphs",
			"vault": "Sunken Reliquary",
		},
	}
	var n_puz := _register_pillar_dict_catalog(c, "puzzle_mech", "dungeon_puzzles", "Reliquary Dungeon Mechanisms", "DungeonPuzzleEngine", "dungeon_puzzles", "Dungeon Mechanism", "#6c5b3b", puzzle_mech_specs, DungeonPuzzleEngine.MECHANISM_IDS, true, "W6")
	by_kind["dungeon_puzzles"] = n_puz
	total += n_puz

	# Wave 7-10 Playable Realm Craftworks, Delve Mechanisms, Tavern Games & Scriptorium Entries (10)
	var w10_craft_specs: Array[Dictionary] = [
		{
			"id": "craft:w7_guild_strongbox",
			"slug": "w7_guild_strongbox",
			"aliases": ["guild_strongbox", "guild_practice_strongbox", "tripwire_frame"],
			"kind": "lockcraft",
			"title": "Guild Practice Strongbox & Tripwire Frame",
			"subtitle": "The Living Valley · 5-Pin Wardlock & Rigged Crossbow Bench",
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": "Iron-bound locksmith's practice chest and sprung crossbow frame on the Village Green for shear-line tension drills and trap salvage.",
			"field_notes": "Mounted along the Living Valley Village Green perimeter by the Master Locksmiths' Ward.\nPractise setting 5-pin Treasury Wardlock shear lines, probe false-set spool counter-rotation without snapping picks, and disarm rigged tripwire crossbows for salvaged Bowstring Coils.\nBacked live by LockpickTrapStealthSim with strict per-slot progress isolation.",
			"fog_hint": "Seek the iron-strapped guild strongbox beside the Village Green perimeter to study 5-pin wardlocks.",
			"tags": ["valley", "living_valley", "guild_strongbox", "wardlock", "lockpicking", "tripwire", "station"],
			"badge_primary": "Valley Station",
			"badge_secondary": "Lockcraft",
			"accent_hex": "#5c506b",
			"meta": {
				"pillar_id": "stealth_heists",
				"pillar_title": "Living Valley RPG Stations",
				"sim_class": "ValleyActivityStations",
				"realm": "The Living Valley",
				"controls": "Press [@interact] near Village Green bench",
				"milestone": "Wave 7",
			},
		},
		{
			"id": "craft:w7_hamlet_smithy_hearth",
			"slug": "w7_hamlet_smithy_hearth",
			"aliases": ["smithy_anvil", "hamlet_smithy_anvil", "whetstone_bench", "wayfarer_hearth", "courtyard_brazier_hearth"],
			"kind": "armoury",
			"title": "%s Smithy Anvil & Wayfarer Hearth" % _HN,
			"subtitle": "%s · Whetstone Blade Care & Courtyard Brazier Hitching Post" % _HT,
			"rollout": "W7",
			"group": "hamlet_stations",
			"dark": false,
			"summary": "%s's twin village-square care benches: the ringing Smithy Anvil & Whetstone Bench paired with the Courtyard Brazier Hearth & Hitching Post." % _HN,
			"field_notes": "At the Smithy Anvil & Whetstone Bench, travellers hone notched swords, rivet-patch dented mail, and dress hunting bowstrings with warm beeswax over the anvil's ringing horn.\nSteps away stands the Courtyard Brazier Hearth & Hitching Post, where wayfarers ladle trail stew over oak coals, groom weary mounts, and draw sweet trough water before crossing the upland ridge.",
			"fog_hint": "Follow the hammer-ring and woodsmoke on %s's square to locate the smithy anvil and wayfarer hearth." % _HT,
			"tags": ["hamlet", "belorgard", "smithy", "anvil", "whetstone", "wayfarer_hearth", "brazier", "hitching_post"],
			"badge_primary": "Hamlet Craft",
			"badge_secondary": "%s" % _HN,
			"accent_hex": "#8c4a27",
			"meta": {
				"pillar_id": "hamlet_stations",
				"pillar_title": "%s Village Stations" % _HN,
				"sim_class": "HamletActivityStations",
				"realm": "%s" % _HT,
				"controls": "Press [@interact] at Anvil or Hearth",
				"milestone": "Wave 7",
			},
		},
		{
			"id": "craft:w8_knucklebones_table",
			"slug": "w8_knucklebones_table",
			"aliases": ["knucklebones", "knucklebones_table", "hazard_dice", "tavern_dice"],
			"kind": "fine_arts",
			"title": "Tavern Knucklebones & Hazard Dice Table",
			"subtitle": "The Sunken Flagon Inn · 2d6 Bone Dice, Brass Cup & Silver Wagers",
			"rollout": "W8",
			"group": "inn_activities",
			"dark": false,
			"summary": "A heavy oak table in the Sunken Flagon where patrons stake %s, %s or %s on two bone dice, and may double the pot before they stand." % [VoiceWords.money(5), VoiceWords.money(10), VoiceWords.money(20)],
			"field_notes": "Lit by guttering tallow beside the taproom pillars, the Knucklebones Table invites travellers to set a stake, shake the brass dice cup, double the pot up to twice a hand at the risk of a bust on two or three, or stand against the house.",
			"fog_hint": "Listen for the rattle of carved sheep-knuckle dice in the south taproom of The Sunken Flagon Inn.",
			"tags": ["inn", "sunken_flagon", "knucklebones", "hazard", "dice", "tavern", "wager"],
			"badge_primary": "Tavern Game",
			"badge_secondary": "Sunken Flagon",
			"accent_hex": "#8a5a18",
			"meta": {
				"pillar_id": "inn_activities",
				"pillar_title": "Sunken Flagon Hearthside Arts",
				"sim_class": "InnHearthActivities",
				"realm": "The Sunken Flagon Inn",
				"stakes": "%s, %s or %s (two dice)" % [VoiceWords.money(5), VoiceWords.money(10), VoiceWords.money(20)],
				"milestone": "Wave 8C",
			},
		},
		{
			"id": "craft:w10_hearth_skald_harp",
			"slug": "w10_hearth_skald_harp",
			"aliases": ["hearth_skald_harp", "skald_harp", "flagon_harp", "hearth_skald"],
			"kind": "music_craft",
			"title": "Hearth Skald's Harp",
			"subtitle": "The Sunken Flagon Inn · Fireside Frame-Harp & Chronicle Ballads",
			"rollout": "W10",
			"group": "inn_activities",
			"dark": false,
			"summary": "Carved ashwood frame-harp strung with twisted gut beside the Flagon fireplace, played to lift tavern morale with regional laments and Chronicle deeds.",
			"field_notes": "Rested on an inlaid walnut stool near Marta's chimney-breast, the Hearth Skald's Harp resonates across the timber rafters of The Sunken Flagon.\nTravellers may pluck seasonal airs, commission verses celebrating recent Chronicle battles and fires, or trade melodies with visiting skalds to brighten the taproom hearth.",
			"fog_hint": "Look beside the warm chimney bench of The Sunken Flagon for a gut-strung skaldic frame-harp.",
			"tags": ["inn", "sunken_flagon", "skald", "harp", "ballad", "music", "hearthside"],
			"badge_primary": "Hearth Music",
			"badge_secondary": "Sunken Flagon",
			"accent_hex": "#8b4e2b",
			"meta": {
				"pillar_id": "inn_hearthside_w10",
				"pillar_title": "Sunken Flagon Hearthside Arts",
				"sim_class": "InnHearthActivities",
				"realm": "The Sunken Flagon Inn",
				"instrument": "Ashwood gut-strung lap-harp",
				"milestone": "Wave 10B",
			},
		},
		{
			"id": "craft:w7_sunken_reliquary_altar",
			"slug": "w7_sunken_reliquary_altar",
			"aliases": ["sunken_reliquary_altar", "reliquary_altar", "reliquary_5_chamber_altar", "saint_aldric_reliquary"],
			"kind": "dungeon_puzzles",
			"title": "Sunken Reliquary 5-Chamber Puzzle Altar",
			"subtitle": "Sunken Vault Dungeon · Saint Aldric's Five Linked Seals & 4-Relic Coffer",
			"rollout": "W7",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": "Stepped ashlar stone altar in the Sunken Vault nave binding five ancient mechanisms around the crimson-sealed Reliquary Coffer of Saint Aldric.",
			"field_notes": "At the Sunken Reliquary Altar you can work all five linked vault mechanisms in dark-stone folio view: the 3-Ring Rune Dial Obelisk, Counterweight Balance Arch, Brass Sluice Valve & Steam Grate, Sacred Lantern & Bronze Mirror Beam, and the Acoustic Bell Flagstones.\nBreaking all five seals swings open the iron-bound coffer to show the Gilded Chalice and three more relics, worth %s in all." % VoiceWords.money(10650),
			"fog_hint": "Descend into the main hall of Sunken Vault Dungeon and approach the glowing stepped altar beneath the vaulted nave.",
			"tags": ["dungeon", "sunken_vault", "reliquary", "altar", "5_chamber", "puzzle", "saint_aldric", "coffer"],
			"badge_primary": "Vault Altar",
			"badge_secondary": "5 Mechanisms",
			"accent_hex": "#6c5b3b",
			"meta": {
				"pillar_id": "dungeon_puzzles",
				"pillar_title": "Sunken Vault Reliquary",
				"sim_class": "DungeonReliquaryBridge",
				"realm": "The Sunken Vault Dungeon",
				"reward": "A coffer of four relics (%s)" % VoiceWords.money(10650),
				"milestone": "Wave 7",
			},
		},
		{
			"id": "craft:w8_sunken_braziers_traps",
			"slug": "w8_sunken_braziers_traps",
			"aliases": ["ignitable_braziers", "sunken_braziers", "vault_traps", "pressure_plate_traps", "disarmable_traps"],
			"kind": "dungeon_puzzles",
			"title": "Ignitable Sunken Braziers & Pressure-Plate Vault Traps",
			"subtitle": "Sunken Vault Dungeon · 4 Nave Fire-Bowls & 3 Disarmable Brass-Slit Traps",
			"rollout": "W8",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": "Four cold wrought-iron nave braziers (+15% tactical sightline each when lit) and three carved stone pressure-plate traps guarding the Sunken Vault flagstones.",
			"field_notes": "Kindling the four ashlar-plinth braziers (West-North, West-South, East-North, East-South) floods the crypt with flickering ember light and raises vault sightline clarity up to +60%%.\nBetween the columns lie three armed floor hazards — Bronze Dart Plate, Venom Needle Plate, and Spring-Latch Portcullis Plate — that spring when stepped upon or can be carefully inspected, disarmed, and salvaged for their bronze dart coils (%s)." % VoiceWords.money(DungeonHazardsWarden.BRONZE_SALVAGE_PENCE),
			"fog_hint": "Carry flame through the dark nave of Sunken Vault Dungeon and watch the flagstones for brass dart-slits.",
			"tags": ["dungeon", "sunken_vault", "braziers", "traps", "pressure_plate", "disarm", "sightline", "salvage"],
			"badge_primary": "Vault Hazards",
			"badge_secondary": "4 Braziers · 3 Traps",
			"accent_hex": "#8c382e",
			"meta": {
				"pillar_id": "dungeon_hazards",
				"pillar_title": "Sunken Vault Hazards",
				"sim_class": "DungeonHazardsWarden",
				"realm": "The Sunken Vault Dungeon",
				"bonuses": "+15% sightline/brazier · 140p salvage",
				"milestone": "Wave 8B",
			},
		},
		{
			"id": "craft:w10_vault_alembic_bench",
			"slug": "w10_vault_alembic_bench",
			"aliases": ["alembic_bench", "alchemist_alembic_bench", "vault_alembic", "crypt_alembic"],
			"kind": "ceramics",
			"title": "Sunken Vault Alchemist's Alembic Bench",
			"subtitle": "Sunken Vault Dungeon · Copper Retort, Sand-Bath & Delve Tinctures",
			"rollout": "W10",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": "Subterranean oak apothecary workbench fitted with a coiled copper alembic, charcoal sand-bath, and stoppered phials for distilling delve tonics.",
			"field_notes": "Tucked into a dry side alcove of Sunken Vault Dungeon, the Alchemist's Alembic Bench lets delvers decant luminous crypt moss, sulphur ash, and moonwort into restorative draughts, antivenom salves, and oil-fire flasks without abandoning the delve.\nCareful heat regulation keeps the glass swan-neck from cracking under crypt drafts.",
			"fog_hint": "Search the vaulted side alcoves of Sunken Vault Dungeon for green glass retorts and glowing charcoal trays.",
			"tags": ["dungeon", "sunken_vault", "alembic", "alchemist", "alchemy", "tincture", "delve"],
			"badge_primary": "Delve Bench",
			"badge_secondary": "Alchemy",
			"accent_hex": "#2e786c",
			"meta": {
				"pillar_id": "dungeon_delve_w10",
				"pillar_title": "Sunken Vault Delve Sanctuaries",
				"sim_class": "SunkenVaultDungeon",
				"realm": "The Sunken Vault Dungeon",
				"craft": "Restorative tonics & antivenom salves",
				"milestone": "Wave 10A",
			},
		},
		{
			"id": "craft:w10_sanctified_font_lectern",
			"slug": "w10_sanctified_font_lectern",
			"aliases": ["sanctified_font", "restorative_font", "crypt_lore_lectern", "crypt_lore_tablets", "lore_lectern"],
			"kind": "scriptorium",
			"title": "Sanctified Restorative Font & Carved Crypt Lore Lectern",
			"subtitle": "Sunken Vault Dungeon · Consecrated Basin & 4 Carved Crypt Lore Tablets",
			"rollout": "W10",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": "Paired vault sanctuaries: a spring-fed consecrated limestone basin restoring delve vigour alongside an iron lectern holding four carved crypt lore tablets.",
			"field_notes": "The Sanctified Restorative Font channels cool filtered groundwater through inlaid runnels to mend bruised stamina and cleanse crypt poison between warden bouts.\nNearby, the Carved Crypt Lore Lectern preserves four chiseled slate tablets recounting the consecration of Saint Aldric's reliquary, the forging of the Vault Warden, and the floodgate seal.",
			"fog_hint": "Listen for trickling spring water and read the chiseled slate inscriptions inside Sunken Vault Dungeon.",
			"tags": ["dungeon", "sunken_vault", "sanctified_font", "font", "lore_lectern", "tablets", "crypt_lore"],
			"badge_primary": "Vault Sanctuary",
			"badge_secondary": "4 Lore Tablets",
			"accent_hex": "#4a6378",
			"meta": {
				"pillar_id": "dungeon_delve_w10",
				"pillar_title": "Sunken Vault Delve Sanctuaries",
				"sim_class": "SunkenVaultDungeon",
				"realm": "The Sunken Vault Dungeon",
				"tablets": "4 Carved Crypt Lore Tablets",
				"milestone": "Wave 10A",
			},
		},
		{
			"id": "craft:w9_old_quarry_outcrop",
			"slug": "w9_old_quarry_outcrop",
			"aliases": ["old_quarry_outcrop", "quarry_ore_outcrop", "ore_outcrop", "old_quarry"],
			"kind": "goldsmith",
			"title": "Old Quarry Ore Outcrop",
			"subtitle": "The Living Valley · Exposed Iron Seam, Wedge Marks & Prospecting Cut",
			"rollout": "W9",
			"group": "valley_wilderness",
			"dark": false,
			"summary": "Terraced hillside limestone cut on the valley fringe revealing bog-iron nodules, quartz veins, and discarded mason wedges for live ore prospecting.",
			"field_notes": "Carved decades ago to dress the bridge piers of Belorgard, the Old Quarry Ore Outcrop still exposes workable ironstone and galena seams along its lower bench.\nWayfarers who inspect the cut can chip assay samples, log mineral purity into their field ledger, and supply village smithies with raw ore.",
			"fog_hint": "Follow the rutted stone-cart tracks toward the rocky valley rim to locate the terraced Old Quarry Ore Outcrop.",
			"tags": ["valley", "living_valley", "wilderness", "quarry", "ore", "outcrop", "prospecting", "mining"],
			"badge_primary": "Wilderness Site",
			"badge_secondary": "Ore Outcrop",
			"accent_hex": "#6a5c46",
			"meta": {
				"pillar_id": "valley_wilderness_w9",
				"pillar_title": "Living Valley Wilderness Sites",
				"sim_class": "MiningFoundrySim",
				"realm": "The Living Valley",
				"yield": "Bog-iron & galena assay ore",
				"milestone": "Wave 9C",
			},
		},
		{
			"id": "craft:w8_l10n_runtime_bridge",
			"slug": "w8_l10n_runtime_bridge",
			"aliases": ["l10n_runtime_bridge", "l10n_bridge", "pseudo_locale", "locale_switcher"],
			"kind": "scriptorium",
			"title": "L10n Runtime Bridge & Pseudo-Locale Switcher (EN / PSEUDO +35%)",
			"subtitle": "Scriptorium Bridge · 375 Canonical Keys, 19 ICU Plurals & Zero-Clip Audit",
			"rollout": "W8",
			"group": "ui_craft",
			"dark": false,
			"summary": "Live multilingual scriptorium bridge hot-swapping 375 canonical UI keys between English (EN) and +35% expanded accented Pseudo-Locale (PSEUDO +35%) per player slot.",
			"field_notes": "Accessible from the Main Menu locale pill or via DevConsole (`l10n status`, `l10n en`, `l10n pseudo`, `l10n toggle`), L10nRuntimeBridge binds live Labels, Buttons, TabBars, and tooltips to L10nStringTable with 19 ICU plural rules.\nEvery bound screen passes automated layout clipping, uprightness (0 rotation), and WCAG >= 4.5:1 contrast audits at 1280x720 and 1920x1080 with strict per-slot co-op isolation.",
			"fog_hint": "Toggle the EN / PSEUDO +35% pill on the Main Menu or enter `l10n status` in the Dev Console.",
			"tags": ["l10n", "l10n_runtime_bridge", "localization", "pseudo", "en", "icu", "scriptorium", "accessibility"],
			"badge_primary": "L10n Bridge",
			"badge_secondary": "375 Keys · +35%",
			"accent_hex": "#3d586e",
			"meta": {
				"pillar_id": "l10n_bridge",
				"pillar_title": "L10n Runtime Bridge (G-35)",
				"sim_class": "L10nRuntimeBridge",
				"keys": "375 canonical keys · 19 ICU plurals",
				"locales": "EN <-> PSEUDO +35% hot-swap",
				"milestone": "Wave 8D",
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

	var n_faith := _register_pillar_dict_catalog(c, "monastery_ord", "monasteries", "Monastic Abbeys", "MonasticAbbeySim", "civic_faith", "Monastic Order", "#584673", MonasticAbbeySim.MONASTIC_ORDERS, MonasticAbbeySim.ORDER_SEQUENCE)
	n_faith += _register_pillar_dict_catalog(c, "university_fac", "universities", "Scholastic Universities", "UniversityScholasticSim", "civic_faith", "Faculty", "#43537a", UniversityScholasticSim.FACULTY_SPECS, UniversityScholasticSim.FACULTY_ORDER)
	n_faith += _register_pillar_dict_catalog(c, "cathedral_stg", "cathedrals", "Cathedral Megaprojects", "CathedralMegaprojectSim", "civic_faith", "Cathedral Stage", "#7d623b", CathedralMegaprojectSim.STAGE_SPECS, CathedralMegaprojectSim.STAGE_ORDER)
	by_kind["civic_faith"] = n_faith
	total += n_faith

	var n_med := _register_pillar_dict_catalog(c, "plague_malady", "medicine", "Plague & Physick", "PlagueMedicineSim", "medicine", "Malady", "#7a3030", PlagueMedicineSim.MALADY_SPECS, PlagueMedicineSim.MALADY_ORDER, true)
	n_med += _register_pillar_dict_catalog(c, "bathhouse_arch", "baths", "Thermal Bathhouses", "ThermalBathhouseSim", "medicine", "Bathhouse", "#2d6f6e", ThermalBathhouseSim.ARCHETYPE_SPECS, ThermalBathhouseSim.ARCHETYPE_ORDER)
	by_kind["medicine"] = n_med
	total += n_med

	var n_law := _register_pillar_dict_catalog(c, "assize_case", "judiciary", "Royal Assize Judiciary", "RoyalAssizeSim", "governance", "Assize Writ", "#6b2e2e", RoyalAssizeSim.CASE_CLASSES)
	n_law += _register_pillar_dict_catalog(c, "cadastral_parcel", "cadastral", "Cadastral Domesday Survey", "CadastralDomesdaySim", "governance", "Land Parcel", "#6a5c34", CadastralDomesdaySim.PARCEL_CLASSES, CadastralDomesdaySim.PARCEL_CLASS_ORDER)
	n_law += _register_pillar_array_catalog(c, "mint_currency", "mint", "Royal Mint & Bullion", "RoyalMintSim", "governance", "Coinage", "#9c7c28", RoyalMintSim.SOVEREIGN_CURRENCY_TEMPLATES)
	by_kind["governance"] = n_law
	total += n_law

	var n_mar := _register_pillar_dict_catalog(c, "chivalry_ord", "chivalry", "Chivalric Orders", "ChivalricOrderSim", "martial", "Chivalric Order", "#7f2828", ChivalricOrderSim.CHIVALRIC_ORDERS, ChivalricOrderSim.ORDER_SEQUENCE)
	n_mar += _register_pillar_dict_catalog(c, "archery_wpn", "archery", "Shire Archery Militia", "ArcheryMilitiaSim", "martial", "Warbow", "#5f4c2c", ArcheryMilitiaSim.WEAPON_SPECS)
	n_mar += _register_pillar_dict_catalog(c, "tourney_season", "tournaments", "Grand Tournaments", "GrandTournamentSim", "martial", "Tilt Circuit", "#8a4822", GrandTournamentSim.SEASON_SPECS, GrandTournamentSim.SEASON_CIRCUIT_ORDER)
	n_mar += _register_pillar_dict_catalog(c, "siege_fort", "fortifications", "Siege Fortifications", "SiegeFortificationSim", "martial", "Fortification", "#4e545c", SiegeFortificationSim.GRADE_SPECS, SiegeFortificationSim.GRADE_ORDER)
	by_kind["martial"] = n_mar
	total += n_mar

	var n_agr := _register_pillar_dict_catalog(c, "mills_fac", "mills", "Hydropower Mills", "HydropowerMillsSim", "agrarian", "Watermill", "#3d6952", HydropowerMillsSim.FACILITY_SPECS, HydropowerMillsSim.FACILITY_ORDER)
	n_agr += _register_pillar_dict_catalog(c, "saltworks_fish", "saltworks", "Saltworks & Fisheries", "SaltworksFisherySim", "agrarian", "Fishery Catch", "#336278", SaltworksFisherySim.FISH_SPECIES_SPECS)
	n_agr += _register_pillar_dict_catalog(c, "viticulture_terr", "viticulture", "Viticulture & Estates", "ViticultureSim", "agrarian", "Vineyard Terroir", "#6e2e46", ViticultureSim.TERROIR_SPECS, ViticultureSim.TERROIR_ORDER)
	n_agr += _register_pillar_dict_catalog(c, "polder_crop", "polders", "Coastal Polders", "PolderDykeSim", "agrarian", "Polder Crop", "#3a6e4c", PolderDykeSim.CROP_SPECS)
	n_agr += _register_pillar_dict_catalog(c, "orangery_cult", "orangeries", "Botanical Orangeries", "BotanicalOrangerySim", "agrarian", "Citrus Cultivar", "#b56a24", BotanicalOrangerySim.CULTIVAR_SPECS, BotanicalOrangerySim.CULTIVAR_ORDER)
	n_agr += _register_pillar_array_catalog(c, "amber_site", "amber", "Baltic Amber & Coral", "AmberCoralSim", "agrarian", "Amber Strand", "#a86b1e", AmberCoralSim.SITE_ARCHETYPES)
	by_kind["agrarian"] = n_agr
	total += n_agr

	var n_pro := _register_pillar_dict_catalog(c, "apiary_honey", "apiaries", "Royal Apiaries", "RoyalApiarySim", "provisions", "Apiary Honey", "#b58624", RoyalApiarySim.HONEY_FLORA_SPECS, RoyalApiarySim.HONEY_FLORA_ORDER)
	n_pro += _register_pillar_dict_catalog(c, "apiary_spice", "apiaries", "Royal Apiaries", "RoyalApiarySim", "provisions", "Metheglin Spice", "#b58624", RoyalApiarySim.METHEGLIN_SPICE_SPECS, RoyalApiarySim.METHEGLIN_SPICE_ORDER)
	n_pro += _register_pillar_dict_catalog(c, "icehouse_sorb", "icehouses", "Royal Icehouses", "RoyalIcehouseSim", "provisions", "Sorbetto", "#467594", RoyalIcehouseSim.SORBETTO_FLAVOR_SPECS)
	n_pro += _register_pillar_dict_catalog(c, "distillery_kiln", "distilleries", "Highland Distilleries", "DistilleryAquavitaeSim", "provisions", "Aquavitae", "#874e26", DistilleryAquavitaeSim.DISTILLERY_SPECS, DistilleryAquavitaeSim.DISTILLERY_ORDER)
	n_pro += _register_pillar_dict_catalog(c, "distillery_bot", "distilleries", "Highland Distilleries", "DistilleryAquavitaeSim", "provisions", "Distillate Herb", "#874e26", DistilleryAquavitaeSim.BOTANICAL_SPECS, DistilleryAquavitaeSim.BOTANICAL_ORDER)
	n_pro += _register_pillar_dict_catalog(c, "banquet_toxin", "banquets", "Royal Banquets & Tasters", "RoyalBanquetSim", "provisions", "Court Toxin", "#692842", RoyalBanquetSim.TOXIN_PROFILES, [], true)
	by_kind["provisions"] = n_pro
	total += n_pro

	# Wave 6 Interactive Mechanics: Tactile Combat Feel (Stances, Guards & Weapons)
	var n_cbt := _register_pillar_dict_catalog(c, "combat_guard", "combat_feel", "Tactile Duel Stances & Guards", "CombatFeelDirector", "combat_feel", "Duel Guard", "#8c382e", CombatFeelDirector.TELEGRAPH_SPECS, CombatFeelDirector.TELEGRAPH_ARCS, false, "W6")
	n_cbt += _register_pillar_dict_catalog(c, "combat_weapon", "combat_feel", "Tactile Weapon Families", "CombatFeelDirector", "combat_feel", "Weapon Class", "#78442a", CombatFeelDirector.WEAPON_SPECS, CombatFeelDirector.WEAPON_FAMILIES, false, "W6")
	by_kind["combat_feel"] = n_cbt
	total += n_cbt

	# Wave 6 Interactive Mechanics: Sworn Companion Retinue (6 Archetypes & 5 Formations)
	var n_ret := _register_pillar_dict_catalog(c, "retinue_arch", "companion_retinue", "Sworn Retinue Archetypes", "CompanionRetinueSim", "companion_retinue", "Retinue Companion", "#3d5e7a", CompanionRetinueSim.ARCHETYPE_DEFS, CompanionRetinueSim.ARCHETYPE_ORDER, false, "W6")
	n_ret += _register_pillar_dict_catalog(c, "retinue_form", "companion_retinue", "Tactical Retinue Formations", "CompanionRetinueSim", "companion_retinue", "Party Formation", "#49694a", CompanionRetinueSim.FORMATION_DEFS, CompanionRetinueSim.FORMATION_ORDER, false, "W6")
	by_kind["companion_retinue"] = n_ret
	total += n_ret

	# Wave 6 Interactive Mechanics: Wilderness Campcraft (8 Hearth Recipes & 4 Shelters)
	var n_cmp := _register_pillar_dict_catalog(c, "camp_recipe", "campcraft", "Campfire Hearth Recipes", "CampcraftHearthSim", "campcraft", "Hearth Recipe", "#a65d28", CampcraftHearthSim.RECIPE_SPECS, CampcraftHearthSim.RECIPES, false, "W6")
	n_cmp += _register_pillar_dict_catalog(c, "camp_shelter", "campcraft", "Wilderness Camp Shelters", "CampcraftHearthSim", "campcraft", "Camp Shelter", "#6b5438", CampcraftHearthSim.SHELTER_SPECS, CampcraftHearthSim.SHELTER_TIERS, false, "W6")
	by_kind["campcraft"] = n_cmp
	total += n_cmp

	# Wave 7-10 Playable Realm Civic Stations, Fair Events, Hearthside Arts & Crypt Duels (10)
	var w10_live_specs: Array[Dictionary] = [
		{
			"id": "livel:w7_sparring_ring",
			"slug": "w7_sparring_ring",
			"aliases": ["sparring_ring", "tilting_pell", "captains_tilting_pell"],
			"kind": "combat_feel",
			"title": "Captain's Tilting Pell & Sparring Ring",
			"subtitle": "The Living Valley · Directional Guard, Perfect Parry & Riposte Drills",
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": "Sawdust-strewn timber sparring ring on the Village Green with a bound oak tilting pell for practicing directional parries, poise-break ripostes, and G-33 arc drills.",
			"field_notes": "Presided over by the valley's militia captain, the Sparring Ring bridges CombatFeelDirector directly into live 3D play.\nDuelists rehearse matching incoming HIGH, LEFT, RIGHT, and THRUST guard arcs to trigger golden Perfect Parry sparks, follow up with critical poise-break ripostes, and test steel-on-plate hit-stop across weapon stances.",
			"fog_hint": "Look for the banded oak pell and timber railing along the west edge of the Living Valley Village Green.",
			"tags": ["valley", "living_valley", "sparring_ring", "pell", "parry", "riposte", "combat", "station"],
			"badge_primary": "Valley Station",
			"badge_secondary": "Duel Ring",
			"accent_hex": "#8c382e",
			"meta": {
				"pillar_id": "combat_feel",
				"pillar_title": "Living Valley RPG Stations",
				"sim_class": "ValleyActivityStations",
				"realm": "The Living Valley",
				"drills": "Perfect Parry · Riposte · G-33 Arcs",
				"milestone": "Wave 7",
			},
		},
		{
			"id": "livel:w7_travellers_hearth",
			"slug": "w7_travellers_hearth",
			"aliases": ["travellers_hearth", "travellers_campfire", "campfire_cauldron"],
			"kind": "campcraft",
			"title": "Traveller's Campfire & Cauldron",
			"subtitle": "The Living Valley · Oak Hearth, Venison Pottage & Blade Whetstone",
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": "Ringed stone campfire and iron tripod cauldron on the Living Valley commons for stoking low-smoke oak, simmering venison pottage, and honing steel.",
			"field_notes": "Beside the Traveller's Campfire & Cauldron you can warm yourself and mend your gear.\nStoke seasoned split oak for extended burn hours, ladle steaming venison pottage for sustained stamina and morale buffs, and dress dull sword edges across an oiled sandstone whetstone before setting out along the valley roads.",
			"fog_hint": "Follow the scent of oak smoke and venison broth near the south-west margin of the Living Valley Green.",
			"tags": ["valley", "living_valley", "travellers_hearth", "campfire", "cauldron", "pottage", "campcraft", "station"],
			"badge_primary": "Valley Station",
			"badge_secondary": "Campcraft",
			"accent_hex": "#a65d28",
			"meta": {
				"pillar_id": "campcraft",
				"pillar_title": "Living Valley RPG Stations",
				"sim_class": "ValleyActivityStations",
				"realm": "The Living Valley",
				"actions": "Stoke Oak · Venison Pottage · Hone",
				"milestone": "Wave 7",
			},
		},
		{
			"id": "livel:w7_war_council_table",
			"slug": "w7_war_council_table",
			"aliases": ["war_council_table", "retinue_banner", "sworn_retinue_map_table"],
			"kind": "companion_retinue",
			"title": "Sworn Retinue Banner & Map-Table",
			"subtitle": "The Living Valley · Tactical Formations, Rally Horn & Party Council",
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": "Painted oak campaign table beneath a crimson retinue banner where commanders switch party formations, sound the brass Rally Horn, and hear sworn companion council.",
			"field_notes": "Backed live by CompanionRetinueSim, the War Council Table lets slot commanders cycle between SHIELD_WALL, WEDGE_CHARGE, and AMBUSH_CRESCENT formations on the Village Green.\nSounding the brass Rally Horn steadies sworn shieldbearers' battle morale, while convening table banter deepens companion pair rapport across campaigns.",
			"fog_hint": "Find the crimson command pennant and carved wooden map-table on the north edge of the Living Valley Green.",
			"tags": ["valley", "living_valley", "war_council", "retinue", "formations", "rally_horn", "companions", "station"],
			"badge_primary": "Valley Station",
			"badge_secondary": "War Council",
			"accent_hex": "#7f2828",
			"meta": {
				"pillar_id": "companion_retinue",
				"pillar_title": "Living Valley RPG Stations",
				"sim_class": "ValleyActivityStations",
				"realm": "The Living Valley",
				"orders": "Shield Wall · Wedge · Ambush Crescent",
				"milestone": "Wave 7",
			},
		},
		{
			"id": "livel:w7_hamlet_notice_market",
			"slug": "w7_hamlet_notice_market",
			"aliases": ["hamlet_notice_board", "village_notice_board", "canopied_market_stall", "hamlet_market_stall", "grain_slate"],
			"kind": "governance",
			"title": "%s Notice Board & Canopied Market Stall" % _HN,
			"subtitle": "%s · Rumour Contracts & Live 5-Staple Grain Slate" % _HT,
			"rollout": "W7",
			"group": "hamlet_stations",
			"dark": false,
			"summary": "%s's civic square hub combining the Village Notice Board for timber-wolf bounties and harvest hauls with the Canopied Market Stall's live staple pricing." % _HT,
			"field_notes": "Pinned under a shingled eaves-roof, %s's Village Notice Board posts live Chronicle rumours, wolf-pack bounties, and harvest wagon escorts whose payouts shift after regional crises.\nAcross the cobbles, the Canopied Market Stall & Grain Slate trades upland barley, seasoned pine timber, smoked venison, Hearthfolk wool, and bog-smelted iron — visibly reflecting Control versus Year-20 Fire scarcity when toggled with [@debug_toggle_history]." % _HN,
			"fog_hint": "Walk %s's central square to inspect the shingled notice board and striped market canopy." % _HT,
			"tags": ["hamlet", "belorgard", "notice_board", "market_stall", "grain_slate", "bounties", "staples", "trade"],
			"badge_primary": "Hamlet Civic",
			"badge_secondary": "Market & Writs",
			"accent_hex": "#346050",
			"meta": {
				"pillar_id": "hamlet_stations",
				"pillar_title": "%s Village Stations" % _HN,
				"sim_class": "HamletActivityStations",
				"realm": "%s" % _HT,
				"staples": "Grain · Timber · Meat · Wool · Iron",
				"milestone": "Wave 7",
			},
		},
		{
			"id": "livel:w9_hamlet_town_crier",
			"slug": "w9_hamlet_town_crier",
			"aliases": ["town_crier", "proclamation_bell", "belorgard_town_crier", "courtyard_goose_hound"],
			"kind": "governance",
			"title": "%s Town Crier & Proclamation Bell" % _HN,
			"subtitle": "%s · Seasonal Fair Decrees, Charity Box & Courtyard Fauna" % _HT,
			"rollout": "W9",
			"group": "hamlet_fair",
			"dark": false,
			"summary": "Crimson-and-ochre tabard Town Crier ringing a brass hand-bell around %s's Proclamation Post amid festive fair bunting and a lively courtyard goose and village hound." % _HN,
			"field_notes": "Pacing a measured square around the timber Proclamation Post, %s's Town Crier calls out seasonal fair decrees and regional caravan price rumours.\nTravellers may stop to hear today's Chronicle proclamation, inquire after harvest word, or drop %s into the Harvest Charity Box (the village of %s remembers who gave) while the courtyard goose and hound patrol the green." % [_HN, VoiceWords.money(HamletLivingEvents.CHARITY_DONATION_SILVER), _HN],
			"fog_hint": "Listen for a brass hand-bell and calls of 'Oyez!' beneath the overhead fair bunting in %s." % _HT,
			"tags": ["hamlet", "belorgard", "town_crier", "proclamation", "charity_box", "fair", "goose", "hound"],
			"badge_primary": "Seasonal Fair",
			"badge_secondary": "Town Crier",
			"accent_hex": "#9b3d1e",
			"meta": {
				"pillar_id": "hamlet_living_events",
				"pillar_title": "%s Seasonal Fair" % _HN,
				"sim_class": "HamletLivingEvents",
				"realm": "%s" % _HT,
				"goodwill": "Charity Box +15 Goodwill · Goose & Hound",
				"milestone": "Wave 9A",
			},
		},
		{
			"id": "livel:w9_hamlet_archery_butts",
			"slug": "w9_hamlet_archery_butts",
			"aliases": ["archery_butts", "fairground_shoot", "belorgard_archery_butts", "marksman_ribbon"],
			"kind": "martial",
			"title": "%s Archery Butts & Fairground Shoot" % _HN,
			"subtitle": "%s · 3-Arrow Shire Militia Shoot & Marksman Ribbons" % _HT,
			"rollout": "W9",
			"group": "hamlet_fair",
			"dark": false,
			"summary": "Woven straw target butt mounted on an oak tripod with painted rings, quiver rack, and chalk score-slate hosting 3-arrow fairground archery contests.",
			"field_notes": "Backed live by ArcheryMilitiaSim and deterministic RealmRng wind-profile ballistics (Calm Upland Air through Crisp Valley Gust), the %s Archery Butts invite bowmen to pay %s for a 3-arrow round.\nChoose between Steady Aim for tight grouping or Quick Snap for +2 bullseye flair, then claim your Marksman Ribbon and its purse." % [_HN, VoiceWords.money(HamletLivingEvents.ARCHERY_ENTRY_SILVER)],
			"fog_hint": "Spot the concentric red-and-gold straw target butt and bow stand on the fairground verge of %s." % _HT,
			"tags": ["hamlet", "belorgard", "archery_butts", "fairground", "archery", "marksman", "ribbon", "militia"],
			"badge_primary": "Seasonal Fair",
			"badge_secondary": "3-Arrow Shoot",
			"accent_hex": "#5f4c2c",
			"meta": {
				"pillar_id": "hamlet_living_events",
				"pillar_title": "%s Seasonal Fair" % _HN,
				"sim_class": "HamletLivingEvents",
				"realm": "%s" % _HT,
				"contest": "5s entry · 3 arrows · Marksman Ribbon",
				"milestone": "Wave 9A",
			},
		},
		{
			"id": "livel:w8_taproom_kettle",
			"slug": "w8_taproom_kettle",
			"aliases": ["taproom_kettle", "mead_cask", "taproom_hearth", "spiced_hearth_ale", "mutton_stew"],
			"kind": "provisions",
			"title": "Taproom Kettle & Mead Cask",
			"subtitle": "The Sunken Flagon Inn · Spiced Ale, Mutton Stew & Flagon Cheer",
			"rollout": "W8",
			"group": "inn_activities",
			"dark": false,
			"summary": "Steaming copper hearth-kettle and oak mead casks beside Marta's bar serving Spiced Hearth Ale, Roasted Mutton Stew, and evening rounds for all nine regulars.",
			"field_notes": "At the taproom kettle and mead cask in the Sunken Flagon you can order a spiced hearth ale (%s) to warm you and lift your spirits, eat a bowl of mutton stew (%s), or stand the Flagon's nine regulars a round (%s) for their goodwill and a story told about you." % [VoiceWords.money(InnHearthActivities.PRICE_SPICED_ALE), VoiceWords.money(InnHearthActivities.PRICE_MUTTON_STEW), VoiceWords.money(InnHearthActivities.PRICE_BUY_ROUND)],
			"fog_hint": "Approach the steaming hearth-kettle and tapped mead casks near Marta's bar in The Sunken Flagon Inn.",
			"tags": ["inn", "sunken_flagon", "taproom", "kettle", "mead", "spiced_ale", "mutton_stew", "marta"],
			"badge_primary": "Tavern Hearth",
			"badge_secondary": "Sunken Flagon",
			"accent_hex": "#9b3d1e",
			"meta": {
				"pillar_id": "inn_activities",
				"pillar_title": "Sunken Flagon Hearthside Arts",
				"sim_class": "InnHearthActivities",
				"realm": "The Sunken Flagon Inn",
				"fare": "Spiced Ale 3s · Mutton Stew 6s · Round 12s",
				"milestone": "Wave 8C",
			},
		},
		{
			"id": "livel:w8_flagon_bounty_guestbook",
			"slug": "w8_flagon_bounty_guestbook",
			"aliases": ["bounty_post", "flagon_bounty_post", "guest_book", "wayfarer_chest", "flagon_guest_book"],
			"kind": "governance",
			"title": "Flagon Bounty Post & Guest-Book Wayfarer Chest",
			"subtitle": "The Sunken Flagon Inn · Valley Escort Bills, Rumours & Inn Ledger Chest",
			"rollout": "W10",
			"group": "inn_activities",
			"dark": false,
			"summary": "The Sunken Flagon's doorway Bounty & Rumour Post paired with Marta's leather-bound Guest-Book and iron-banded Wayfarer Chest for road notices and stashed kit.",
			"field_notes": "Pinned with Belorgard road-salt escort notices, east-road caravan watches, and Marta's warmth provision (%s), the Hearthside Bounty Post is where the Flagon's work is found.\nBeside the entry bench rests the Flagon Guest-Book & Wayfarer Chest, where passing travellers sign their names and keep road provisions dry between journeys." % VoiceWords.money(InnHearthActivities.PROVISION_SILVER_STIPEND),
			"fog_hint": "Check the pinned timber bounty post and iron-banded wayfarer chest beside the entrance of The Sunken Flagon Inn.",
			"tags": ["inn", "sunken_flagon", "bounty_post", "guest_book", "wayfarer_chest", "contracts", "rumours"],
			"badge_primary": "Inn Ledger",
			"badge_secondary": "Bounties & Chest",
			"accent_hex": "#7a2a22",
			"meta": {
				"pillar_id": "inn_activities",
				"pillar_title": "Sunken Flagon Hearthside Arts",
				"sim_class": "InnHearthActivities",
				"realm": "The Sunken Flagon Inn",
				"services": "Valley Contracts · Guest-Book · Chest",
				"milestone": "Wave 8C / 10B",
			},
		},
		{
			"id": "livel:w10_travelling_peddler_pack",
			"slug": "w10_travelling_peddler_pack",
			"aliases": ["travelling_peddler_pack", "peddler_pack", "fireside_peddler"],
			"kind": "provisions",
			"title": "Travelling Peddler's Pack",
			"subtitle": "The Sunken Flagon Inn · Fireside Curios, Whetstones & Regional Barter",
			"rollout": "W10",
			"group": "inn_activities",
			"dark": false,
			"summary": "Strapped ashwood merchant's pack unfolded near the Flagon taproom hearth brimming with dried herbs, brass needles, road spices, and pocket curios.",
			"field_notes": "Whenever evening frost closes the valley toll-gates, itinerant chapmen unstrap the Travelling Peddler's Pack beside Marta's fire to barter hearth-salves, beeswax tapers, whetstones, and news from distant shires.\nInspecting the pack reveals shifting scarcity markups tied to the Chronicle's live caravan trade.",
			"fog_hint": "Look for a canvas-wrapped chapman's frame pack propped beside the warm hearth benches of The Sunken Flagon.",
			"tags": ["inn", "sunken_flagon", "peddler", "peddler_pack", "barter", "curios", "hearthside"],
			"badge_primary": "Fireside Trade",
			"badge_secondary": "Sunken Flagon",
			"accent_hex": "#8c6227",
			"meta": {
				"pillar_id": "inn_hearthside_w10",
				"pillar_title": "Sunken Flagon Hearthside Arts",
				"sim_class": "InnHearthActivities",
				"realm": "The Sunken Flagon Inn",
				"wares": "Road curios, spices, tapers & whetstones",
				"milestone": "Wave 10B",
			},
		},
		{
			"id": "livel:w8_vault_warden_duel",
			"slug": "w8_vault_warden_duel",
			"aliases": ["vault_warden", "vault_warden_duel", "crypt_sentinel", "iron_seal"],
			"kind": "combat_feel",
			"title": "Vault Warden Crypt Sentinel Duel",
			"subtitle": "Sunken Vault Dungeon · Armoured Basalt Sentinel & Warden's Iron Seal",
			"rollout": "W8",
			"group": "dungeon_landmarks",
			"dark": true,
			"summary": "Towering stone-and-iron Crypt Sentinel standing watch over Sunken Vault's basalt plinth with tower shield, halberd, and telegraphed directional guard bouts.",
			"field_notes": "Speaking to the Vault Warden opens a per-slot isolated CombatFeelDirector duel featuring G-33 colour-blind-safe shape-glyph telegraphs across HIGH, LEFT, RIGHT, THRUST, and UNBLOCKABLE_HEAVY arcs.\nChoose Quick Slash, Heavy Overhead, Timed Parry, Sidestep Dodge, or Yield; besting the Sentinel awards the Warden's Iron Seal with clean sparring reset for rematches.",
			"fog_hint": "Seek the amber-visored armoured sentinel mounted on the basalt plinth inside Sunken Vault Dungeon.",
			"tags": ["dungeon", "sunken_vault", "vault_warden", "crypt_sentinel", "duel", "parry", "iron_seal", "boss"],
			"badge_primary": "Crypt Duel",
			"badge_secondary": "Iron Seal (450p)",
			"accent_hex": "#7f2424",
			"meta": {
				"pillar_id": "dungeon_hazards",
				"pillar_title": "Sunken Vault Guardian",
				"sim_class": "DungeonHazardsWarden",
				"realm": "The Sunken Vault Dungeon",
				"reward": "The Warden's iron seal",
				"milestone": "Wave 8B",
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

	var n_sea := _register_pillar_dict_catalog(c, "shipyard_hull", "shipyards", "Shipyards & Armadas", "ShipyardArmadaSim", "maritime", "Warship Class", "#295473", ShipyardArmadaSim.VESSEL_SPECS, ShipyardArmadaSim.VESSEL_CLASS_ORDER)
	n_sea += _register_pillar_dict_catalog(c, "salvage_wreck", "salvage", "Shipwreck Salvage", "ShipwreckSalvageSim", "maritime", "Sunken Wreck", "#2e4c63", ShipwreckSalvageSim.WRECK_ARCHETYPES, ShipwreckSalvageSim.WRECK_ARCHETYPE_ORDER)
	n_sea += _register_pillar_array_catalog(c, "canal_corridor", "canals", "Pound-Lock Canals", "CanalLocksSim", "maritime", "Canal Reach", "#35667a", CanalLocksSim.CORRIDOR_ARCHETYPES)
	by_kind["maritime"] = n_sea
	total += n_sea

	var n_way := _register_pillar_array_catalog(c, "postroad_disp", "postroads", "Post Roads & Couriers", "PostRoadsSim", "wayfaring", "Post Dispatch", "#755832", PostRoadsSim.VALID_DISPATCH_KINDS)
	n_way += _register_pillar_dict_catalog(c, "expedition_th", "expeditions", "Wilderness Expeditions", "WildernessExpeditionSim", "wayfaring", "Expedition Theatre", "#4a633b", WildernessExpeditionSim.THEATRE_SPECS, WildernessExpeditionSim.VALID_THEATRES)
	n_way += _register_pillar_dict_catalog(c, "signal_fuel", "signals", "Signal Beacons & Relays", "SignalRelaySim", "wayfaring", "Beacon Fuel", "#a65522", SignalRelaySim.FUEL_SPECS, SignalRelaySim.VALID_FUEL_KINDS)
	n_way += _register_pillar_dict_catalog(c, "caravanserai_st", "caravanserai", "Caravanserais & Silk", "CaravanseraiSim", "wayfaring", "Caravanserai", "#94682b", CaravanseraiSim.STATION_ARCHETYPES, CaravanseraiSim.STATION_ARCHETYPE_ORDER)
	n_way += _register_pillar_dict_catalog(c, "caravanserai_lux", "caravanserai", "Caravanserais & Silk", "CaravanseraiSim", "wayfaring", "Silk-Road Good", "#94682b", CaravanseraiSim.LUXURY_GOODS, CaravanseraiSim.LUXURY_GOOD_ORDER)
	n_way += _register_pillar_array_catalog(c, "bridge_mortar", "bridges", "Stone Bridges & Pontage", "StoneBridgeSim", "wayfaring", "Bridge Masonry", "#6b6257", StoneBridgeSim.VALID_MORTAR_KINDS)
	n_way += _register_pillar_array_catalog(c, "alpine_pass", "alpine", "Alpine Hospices", "AlpineHospiceSim", "wayfaring", "Alpine Pass", "#486882", AlpineHospiceSim.PASS_ARCHETYPES)
	by_kind["wayfaring"] = n_way
	total += n_way

	var n_spec := _register_pillar_dict_catalog(c, "troupe_arch", "troupes", "Travelling Troupes", "TravellingTroupeSim", "spectacle", "Troupe Role", "#8c3b5b", TravellingTroupeSim.ARCHETYPE_SPECS, TravellingTroupeSim.VALID_ARCHETYPES)
	n_spec += _register_pillar_dict_catalog(c, "troupe_genre", "troupes", "Travelling Troupes", "TravellingTroupeSim", "spectacle", "Stage Genre", "#8c3b5b", TravellingTroupeSim.GENRE_SPECS, TravellingTroupeSim.VALID_GENRES)
	n_spec += _register_pillar_dict_catalog(c, "menagerie_sp", "menagerie", "Royal Menageries", "RoyalMenagerieSim", "spectacle", "Exotic Beast", "#7a5324", RoyalMenagerieSim.EXOTIC_SPECIES, RoyalMenagerieSim.ALL_SPECIES_IDS)
	n_spec += _register_pillar_dict_catalog(c, "pageant_carn", "pageants", "Royal Pageants & Fireworks", "PageantFireworksSim", "spectacle", "Pageant", "#9c4034", PageantFireworksSim.CARNIVAL_SPECS, PageantFireworksSim.CARNIVAL_ORDER)
	n_spec += _register_pillar_dict_catalog(c, "pageant_pyro", "pageants", "Royal Pageants & Fireworks", "PageantFireworksSim", "spectacle", "Pyrotechnic", "#9c4034", PageantFireworksSim.PYRO_SPECS, PageantFireworksSim.PYRO_ORDER)
	by_kind["spectacle"] = n_spec
	total += n_spec

	# Calendar & Festival Almanac entries (live from CalendarSeasonHud + data/cultures/_observances.json)
	var n_cal := 0
	for s_idx in CalendarSeasonHud.SEASONS.size():
		var sname := CalendarSeasonHud.SEASONS[s_idx]
		var months: Array = CalendarSeasonHud.SEASON_MONTHS.get(sname, []) as Array
		var m_str := ", ".join(months)
		var eid := "alman:season_%s" % sname.to_lower()
		if not _entries.has(eid):
			_register_entry({
				"id": eid,
				"slug": "season_%s" % sname.to_lower(),
				"aliases": [sname.to_lower(), "almanac_" + sname.to_lower()],
				"chapter": c,
				"kind": "calendar",
				"title": "%s Quarter (%s)" % [sname, m_str],
				"subtitle": "Calendar Almanac (G-48) · 90 Days · 3 Canonical Months",
				"rollout": "W5",
				"group": "calendar_almanac",
				"dark": false,
				"summary": "Canonical 90-day Realm season (%s) driving WeatherClimateSim temperatures, crop yields, road travel, and cultural holidays." % m_str,
				"field_notes": "Season Index: %d/4 · Months: %s (30 days each, 1440 ticks/day).\nBound live to CalendarSeasonHud (G-48), WeatherClimateSim seasonal climate tables, and AstronomyOmensSim lunar tides." % [s_idx + 1, m_str],
				"fog_hint": "Canonical Realm seasonal almanac entry. Observe the passing of %s in the Living Valley." % sname,
				"tags": [c, "calendar", "season", sname.to_lower(), "g48", "W5"],
				"badge_primary": "Season Almanac",
				"badge_secondary": sname,
				"accent_hex": String(CalendarSeasonHud.SEASON_ACCENT_HEX.get(sname, "#6fa868")),
				"meta": {"pillar_id": "calendar_almanac", "pillar_title": "Calendar Almanac (G-48)", "sim_class": "CalendarSeasonHud", "season": sname, "months": m_str, "days": 90},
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
			var vis := String(orow.get("visible", "Settlement civic gathering"))
			var eid := "alman:observance_%s" % _slugify(ok)
			if not _entries.has(eid):
				_register_entry({
					"id": eid,
					"slug": "observance_%s" % _slugify(ok),
					"aliases": [ok.to_lower()],
					"chapter": c,
					"kind": "calendar",
					"title": "%s Observance" % _titleize_slug(ok),
					"subtitle": "Settlement Observance · Every %d Days (%dh)" % [cyc, dur_h],
					"rollout": "W5",
					"group": "calendar_almanac",
					"dark": false,
					"summary": "Recurring %d-day cultural observance tracked live in CalendarSeasonHud: %s." % [cyc, vis],
					"field_notes": "Cycle: Every %d days · Duration: %d hours.\nVisible Sign: %s." % [cyc, dur_h, vis],
					"fog_hint": "Local civic observance from data/cultures/_observances.json.",
					"tags": [c, "calendar", "observance", ok, "W5"],
					"badge_primary": "Observance",
					"badge_secondary": "Every %dd" % cyc,
					"accent_hex": "#8c6d36",
					"meta": {"pillar_id": "calendar_almanac", "pillar_title": "Calendar Almanac (G-48)", "sim_class": "CalendarSeasonHud", "cycle_days": cyc, "duration_h": dur_h},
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
						"title": "SoundBank: %s (%d Cues)" % [_titleize_slug(cat_k), clist.size()],
						"subtitle": "JOB-034 Live MP3 Pack · %d On-Disk Cues · 5-Bus Mixer" % clist.size(),
						"rollout": "W5",
						"group": "audio_pack",
						"dark": false,
						"summary": "Live %s acoustic cue bank (%d on-disk .mp3 files) dispatched through SoundBank & WorldAudioBridge." % [_titleize_slug(cat_k), clist.size()],
						"field_notes": "Category: %s · Registered On-Disk MP3s: %d (of %d total SoundBank cues).\nSample Cues: %s." % [_titleize_slug(cat_k), clist.size(), aud_total_cues, sample_s],
						"fog_hint": "Audio cue bank registered in game/audio/sounds.json.",
						"tags": [c, "audio", "soundbank", cat_k, "job034", "W5"],
						"badge_primary": "Audio Bank",
						"badge_secondary": "%d MP3s" % clist.size(),
						"accent_hex": "#3d5e7a",
						"meta": {"pillar_id": "audio_pack", "pillar_title": "SoundBank 146/146 (JOB-034)", "sim_class": "SoundBank", "category": cat_k, "cue_count": clist.size(), "total_bank_cues": aud_total_cues},
					})
					n_aud += 1
	by_kind["audio"] = n_aud
	total += n_aud

	# Wave 6 Interactive Mechanics: 6-Biome Food-Webs & G-33 Tracking Spoor (WildlifeEcologySim)
	var n_eco := _register_pillar_dict_catalog(c, "eco_foodweb", "wildlife_ecology", "Living Biome Food-Webs", "WildlifeEcologySim", "wildlife_ecology", "Biome Food-Web", "#2f6b48", WildlifeEcologySim.BIOME_DEFS, WildlifeEcologySim.BIOME_ORDER, false, "W6")
	n_eco += _register_pillar_dict_catalog(c, "eco_spoor", "wildlife_ecology", "Hunter's G-33 Tracking Spoor", "WildlifeEcologySim", "wildlife_ecology", "Tracking Spoor", "#5b6e34", WildlifeEcologySim.SPOOR_GLYPHS, [], false, "W6")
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
					n_horse += _register_pillar_dict_catalog(c, "horse_" + ck.to_lower(), "horsemanship", "Horsemanship & Stables", "HorsemanshipStablesSim", "horsemanship", "Horsemanship", "#7a5328", h_consts[ck] as Dictionary, [], false, "W6")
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
			"title": "Cross-Realm Waypost & Carriage Routes ([@open_travel])",
			"subtitle": "All 4 Playable Realms · 4-Arm Timber Signpost & Journey Itinerary Log",
			"rollout": "W9",
			"group": "realm_travel",
			"dark": false,
			"summary": "Carved four-arm oak fingerpost and [@open_travel] Waypost overlay linking The Living Valley, %s, The Sunken Flagon Inn, and Sunken Vault Dungeon seamlessly." % _HT,
			"field_notes": "Mounted at a grounded crossroads in every playable realm, the 4-Arm Waypost Signpost (and the small waypost pill at the top centre) opens the upright Waypost & Carriage Route Overlay via canonical `open_travel`.\nRoute cards show league distances (2 to 7 leagues), carriage times, and current HERE markers, auto-switching between Hearthfolk parchment and Sunken Vault dark-stone registers while recording lossless `$i64` hop logs per player slot.",
			"fog_hint": "Press [@open_travel] or approach the lantern-lit 4-arm timber fingerpost standing at any realm's crossroads.",
			"tags": ["waypost", "fast_travel", "f7", "signpost", "carriage", "routes", "cross_realm", "open_travel"],
			"badge_primary": "Fast Travel",
			"badge_secondary": "[@open_travel] · 4 Realms",
			"accent_hex": "#c8963e",
			"meta": {
				"pillar_id": "realm_travel",
				"pillar_title": "Cross-Realm Fast-Travel",
				"sim_class": "RealmTravelSignpost",
				"realms": "Valley · %s · Flagon · Vault" % _HN,
				"hotkey": "[@open_travel] or the signpost itself [@interact]",
				"milestone": "Wave 9B",
			},
		},
		{
			"id": "alman:w7_royal_stables",
			"slug": "w7_royal_stables",
			"aliases": ["royal_stables", "coaching_stables", "farrier_anvil", "winter_calkins"],
			"kind": "horsemanship",
			"title": "Coaching Stables Post & Farrier Anvil",
			"subtitle": "The Living Valley · Destrier Grooming, Winter Calkins & Charge Drills",
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": "Timber hitching bay and hot-shoeing farrier anvil on the Village Green for bonding your Destrier, forging winter calkin shoes, and testing lance charge momentum.",
			"field_notes": "At the Coaching Stables Post & Farrier Anvil you can tend your horse and ride drills.\nCurry-comb your Ironclad Destrier to lift mount Bond Tier, hammer winter calkin horseshoes (+270 snow and mud traction grip), and clock fixed-point `$i64` couched-lance charge shock in kilojoules.",
			"fog_hint": "Follow the smell of hoof-horn and glowing farrier coals along the east side of the Living Valley Green.",
			"tags": ["valley", "living_valley", "royal_stables", "stables", "farrier", "destrier", "calkins", "horsemanship"],
			"badge_primary": "Valley Station",
			"badge_secondary": "Horsemanship",
			"accent_hex": "#c47a46",
			"meta": {
				"pillar_id": "horsemanship",
				"pillar_title": "Living Valley RPG Stations",
				"sim_class": "ValleyActivityStations",
				"realm": "The Living Valley",
				"actions": "Groom Destrier · Winter Calkins · Charge",
				"milestone": "Wave 7",
			},
		},
		{
			"id": "alman:w7_hunters_trailhead",
			"slug": "w7_hunters_trailhead",
			"aliases": ["hunters_trailhead", "woodland_hunters_spoor_post", "spoor_post"],
			"kind": "wildlife_ecology",
			"title": "Woodland Hunter's Spoor Post",
			"subtitle": "The Living Valley · G-33 Spoor Tracks, Wind-Scent & Food-Web Raids",
			"rollout": "W7",
			"group": "valley_stations",
			"dark": false,
			"summary": "Carved woodland ranger post at the north-east edge of the Village Green charting Red Stag & Dire Wolf G-33 spoor glyphs, wind-scent cones, and predator raids.",
			"field_notes": "At the Woodland Hunter's Spoor Post you can learn to read tracks.\nRead colour-blind-safe G-33 hoofprint and claw-bark glyphs, calculate upwind versus downwind olfactory detection radii across the active wind vector, and survey Lotka-Volterra herd balances affecting caravan road-raid risk.",
			"fog_hint": "Seek the antler-topped timber spoor post at the north-east woodland margin of the Living Valley Green.",
			"tags": ["valley", "living_valley", "hunters_trailhead", "spoor", "g33", "wildlife", "scent", "food_web"],
			"badge_primary": "Valley Station",
			"badge_secondary": "G-33 Tracking",
			"accent_hex": "#58b068",
			"meta": {
				"pillar_id": "wildlife_ecology",
				"pillar_title": "Living Valley RPG Stations",
				"sim_class": "ValleyActivityStations",
				"realm": "The Living Valley",
				"tools": "G-33 Spoor · Wind-Scent · Food-Web",
				"milestone": "Wave 7",
			},
		},
		{
			"id": "alman:w8_salt_merchant_caravan",
			"slug": "w8_salt_merchant_caravan",
			"aliases": ["salt_caravan", "salt_merchant_caravan", "east_caravan_pullout"],
			"kind": "wayfaring",
			"title": "Salt-Merchant Caravan",
			"subtitle": "The Living Valley · East Caravan Pullout, Cured Salt & Trade Rumours",
			"rollout": "W8",
			"group": "valley_encounters",
			"dark": false,
			"summary": "Canvas-hooded salt wain and pack-mules resting at the East Caravan Pullout, offering cured rations, pelt barter, trade rumours, and live cargo manifests.",
			"field_notes": "Anchored along the Belorgard trade corridor and wired into CaravanRouteSim, ItemLedger, and RumourContractEngine.\nTravellers may buy cured mine-salt provisions, sell valley pelts at the road's going rate, buy a trade lead for %s, or look over the wagons and their escort." % VoiceWords.money(12),
			"fog_hint": "Walk the East Caravan Pullout road beyond the Living Valley commons to spot amber-lantern salt wagons.",
			"tags": ["valley", "living_valley", "encounter", "roadside", "salt_caravan", "caravan", "barter", "trade"],
			"badge_primary": "Road Encounter",
			"badge_secondary": "Salt Trade",
			"accent_hex": "#e0a13e",
			"meta": {
				"pillar_id": "valley_encounters",
				"pillar_title": "Living Valley Roadside Encounters",
				"sim_class": "ValleyRoadEncounters",
				"realm": "The Living Valley",
				"location": "East Caravan Pullout",
				"milestone": "Wave 8A",
			},
		},
		{
			"id": "alman:w8_hearthguard_road_patrol",
			"slug": "w8_hearthguard_road_patrol",
			"aliases": ["road_patrol", "hearthguard_patrol", "hearthguard_road_patrol"],
			"kind": "wayfaring",
			"title": "Hearthguard Road Patrol",
			"subtitle": "The Living Valley · Twin Belorgard Watchmen, Wolf-Raid Reports & Bounties",
			"rollout": "W8",
			"group": "valley_encounters",
			"dark": false,
			"summary": "Pair of kettle-helmed Hearthguard spear-and-shield watchmen pacing the Belorgard East Road to guard merchant wains against wolf packs and poachers.",
			"field_notes": "Stepping deterministically along grounded valley road waypoints, the Hearthguard Road Patrol connects WildlifeEcologySim predator pressure with MercenaryCompanySim musters.\nHail them to read live wolf-raid threat odds, claim road-clearance bounty stipends, file poaching spoor sightings, or run an escort rally check.",
			"fog_hint": "Watch for twin spears and hooded road-lanterns patrolling the Belorgard East Road in The Living Valley.",
			"tags": ["valley", "living_valley", "encounter", "roadside", "hearthguard", "patrol", "wolves", "bounty"],
			"badge_primary": "Road Encounter",
			"badge_secondary": "Road Watch",
			"accent_hex": "#c9534b",
			"meta": {
				"pillar_id": "valley_encounters",
				"pillar_title": "Living Valley Roadside Encounters",
				"sim_class": "ValleyRoadEncounters",
				"realm": "The Living Valley",
				"location": "Belorgard East Road",
				"milestone": "Wave 8A",
			},
		},
		{
			"id": "alman:w8_wandering_minstrel",
			"slug": "w8_wandering_minstrel",
			"aliases": ["wandering_minstrel", "wandering_ballad_minstrel", "ballad_minstrel"],
			"kind": "spectacle",
			"title": "Wandering Ballad Minstrel",
			"subtitle": "The Living Valley · West Crossroads Milestone, Lute Songs & Road Tales",
			"rollout": "W8",
			"group": "valley_encounters",
			"dark": false,
			"summary": "Travelling lutist resting beside the carved West Crossroads milestone who plays seasonal Hearthfolk ballads, composes Chronicle verses, and swaps road tales.",
			"field_notes": "Driven by FestivalTourneySim and AdaptiveMusicDirector, the Wandering Ballad Minstrel turns live Chronicle wars, heroes, and settlements into four-stanza songs.\nRequest a seasonal lute ballad, commission a Chronicle verse with victory flourish, or trade valley road tales such as 'The Lantern at Redmere Salt Ford' to lift morale and record lore.",
			"fog_hint": "Listen for lute chords beside the moss-carved West Crossroads milestone in The Living Valley.",
			"tags": ["valley", "living_valley", "encounter", "roadside", "minstrel", "ballad", "lute", "chronicle"],
			"badge_primary": "Road Encounter",
			"badge_secondary": "Ballad Lore",
			"accent_hex": "#66b576",
			"meta": {
				"pillar_id": "valley_encounters",
				"pillar_title": "Living Valley Roadside Encounters",
				"sim_class": "ValleyRoadEncounters",
				"realm": "The Living Valley",
				"location": "West Crossroads Milestone",
				"milestone": "Wave 8A",
			},
		},
		{
			"id": "alman:w9_moonwort_herbalist_glade",
			"slug": "w9_moonwort_herbalist_glade",
			"aliases": ["moonwort_glade", "moonwort_herbalist_glade", "herbalist_glade"],
			"kind": "wayfaring",
			"title": "Moonwort Herbalist Glade",
			"subtitle": "The Living Valley · Wild Apothecary Clearing & Silvery Moonwort Fronds",
			"rollout": "W9",
			"group": "valley_wilderness",
			"dark": false,
			"summary": "Sun-dappled birch and fern clearing off the Living Valley footpath where herbalists gather pale moonwort, lungwort, and dew-fresh poultice simples.",
			"field_notes": "Hidden past the meadow hedgerows, the Moonwort Herbalist Glade rewards curious wayfarers with fresh medicinal fronds, apothecary lore, and restorative herbal bundles prized by both village physicks and subterranean alembic brewers.\nBotanical abundance shifts gently with the 4-season lunar calendar.",
			"fog_hint": "Step off the Living Valley verge into the quiet birch hollows to smell crushed moonwort and wild thyme.",
			"tags": ["valley", "living_valley", "wilderness", "moonwort", "herbalist", "glade", "apothecary", "forage"],
			"badge_primary": "Wilderness Site",
			"badge_secondary": "Herbalism",
			"accent_hex": "#3b7a57",
			"meta": {
				"pillar_id": "valley_wilderness_w9",
				"pillar_title": "Living Valley Wilderness Sites",
				"sim_class": "LivingValley",
				"realm": "The Living Valley",
				"forage": "Moonwort fronds & apothecary herbs",
				"milestone": "Wave 9C",
			},
		},
		{
			"id": "alman:w9_elder_moss_wayshrine",
			"slug": "w9_elder_moss_wayshrine",
			"aliases": ["elder_moss_wayshrine", "standing_stone_wayshrine", "wayshrine"],
			"kind": "wayfaring",
			"title": "Elder Moss Standing-Stone Wayshrine",
			"subtitle": "The Living Valley · Lichen Monolith, Wayfarer Blessing & Ancient Boundary",
			"rollout": "W9",
			"group": "valley_wilderness",
			"dark": false,
			"summary": "Weathered lichen-draped standing stone overlooking the Living Valley hills where travellers pause for seasonal blessings, omens, and older-age boundary inscriptions.",
			"field_notes": "Older than Belorgard's timber palisades, the Elder Moss Standing-Stone Wayshrine marks an ancient shire boundary aligned to the solstice ridge.\nWayfarers who kindle a pine-twig offering or study its weathered spiral carvings receive quiet hearth-morale steadiness and Chronicle omen notes.",
			"fog_hint": "Look along the mossy upland knolls of The Living Valley for a tall lichen-veined monolith.",
			"tags": ["valley", "living_valley", "wilderness", "elder_moss", "standing_stone", "wayshrine", "omen"],
			"badge_primary": "Wilderness Site",
			"badge_secondary": "Wayshrine",
			"accent_hex": "#4a6b52",
			"meta": {
				"pillar_id": "valley_wilderness_w9",
				"pillar_title": "Living Valley Wilderness Sites",
				"sim_class": "LivingValley",
				"realm": "The Living Valley",
				"blessing": "Wayfarer reflection & seasonal omens",
				"milestone": "Wave 9C",
			},
		},
		{
			"id": "alman:w9_stag_hollow_spoor_blind",
			"slug": "w9_stag_hollow_spoor_blind",
			"aliases": ["stag_hollow", "stag_hollow_spoor_blind", "g33_spoor_blind", "spoor_blind"],
			"kind": "wildlife_ecology",
			"title": "Stag-Hollow G-33 Spoor Blind",
			"subtitle": "The Living Valley · Concealed Willow Hide & Colour-Blind-Safe Game Run",
			"rollout": "W9",
			"group": "valley_wilderness",
			"dark": false,
			"summary": "Woven willow hunting blind overlooking a quiet woodland hollow laced with distinct G-33 geometric stag-hoof, antler-rub, and timber-wolf tracking glyphs.",
			"field_notes": "Built downwind of a seasonal red-stag crossing, the Stag-Hollow G-33 Spoor Blind pairs quiet wilderness scouting with RealmGDX's colour-blind-safe tracking symbols.\nObserving from the woven hide lets hunters chart herd migrations, gauge wind-scent drift, and anticipate nocturnal wolf packs before they threaten valley roads.",
			"fog_hint": "Trace cleft deer tracks into the wooded hollow beyond the Living Valley commons to discover the woven willow blind.",
			"tags": ["valley", "living_valley", "wilderness", "stag_hollow", "spoor_blind", "g33", "hunting", "wildlife"],
			"badge_primary": "Wilderness Site",
			"badge_secondary": "G-33 Blind",
			"accent_hex": "#4d6b38",
			"meta": {
				"pillar_id": "valley_wilderness_w9",
				"pillar_title": "Living Valley Wilderness Sites",
				"sim_class": "WildlifeEcologySim",
				"realm": "The Living Valley",
				"accessibility": "G-33 shape-coded spoor markers",
				"milestone": "Wave 9C",
			},
		},
		{
			"id": "alman:w7_perf_telemetry_hud",
			"slug": "w7_perf_telemetry_hud",
			"aliases": ["perf_telemetry_hud", "perf_hud", "min_spec_monitor", "debug_render_overlay"],
			"kind": "calendar",
			"title": "Live Perf Telemetry HUD ([@debug_render_overlay] Min-Spec Monitor)",
			"subtitle": "Chronicle Observatory · $i64 p50/p95/p99 Frame Pacing & 60 FPS Budget Grade",
			"rollout": "W8",
			"group": "telemetry_observatory",
			"dark": false,
			"summary": "Obsidian-and-gold telemetry HUD toggled via [@debug_render_overlay] or `perf toggle`, measuring `$i64` microsecond p50/p95/p99 pacing, memory MB, and orphan nodes.",
			"field_notes": "Mounted unobtrusively beneath CalendarHud inside WorldHudOrchestrator and auto-suppressed cleanly during Photo Mode and blocking modals, PerfTelemetryHud maintains a per-slot deterministic `$i64` microsecond ring buffer.\nGrades live frame pacing against min-spec thresholds (`GOLD_60FPS` <= 16.67 ms, `SILVER_30FPS` <= 33.33 ms, `WARN_SPIKE` > 50 ms) with live sparkline, active pillar count, and zero-orphan verification.",
			"fog_hint": "Press [@debug_render_overlay] or type `perf status` in the Dev Console during any realm session.",
			"tags": ["perf", "perf_telemetry_hud", "telemetry", "fps", "60fps", "min_spec", "f3", "f12", "debug_render_overlay"],
			"badge_primary": "Perf Monitor",
			"badge_secondary": "[@debug_render_overlay] · 60 FPS",
			"accent_hex": "#d4b06a",
			"meta": {
				"pillar_id": "perf_telemetry",
				"pillar_title": "Perf Telemetry HUD (60 FPS)",
				"sim_class": "PerfTelemetryHud",
				"grades": "GOLD_60FPS / SILVER_30FPS / WARN_SPIKE",
				"hotkey": "[@debug_render_overlay]",
				"milestone": "Wave 7 / 8D",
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
		"FOG OF LORE — UNCHARTED ENTRY\n" + String(view["fog_hint"])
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
			"title": String((CHAPTER_META[cid] as Dictionary)["title"]),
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
		SaveGame.make_chunk("KNOB", PackedByteArray(), 2, SaveGame.F_CONTRACT),
		SaveGame.make_chunk("PSLT", SaveGame.pslt_payload(slots_clean), 1, SaveGame.F_CONTRACT),
		SaveGame.make_sectioned_chunk("PROG", prog_sections, 1, SaveGame.F_OPTIONAL),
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
	return "bitter cold" if c <= -10.0 else "freezing" if c <= 0.0 else "cold" if c <= 8.0 else "cool" if c <= 14.0 else "mild" if c <= 21.0 else "warm" if c <= 29.0 else "hot"
