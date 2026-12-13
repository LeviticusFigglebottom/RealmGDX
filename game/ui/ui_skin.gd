class_name UiSkin
extends RefCounted
## RealmGDX UI Skin & Theme Factory (docs/UI_STYLE.md §1-§9).
##
## Builds data-driven Godot Theme resources keyed by (skin_id, text_scale, viewport_h) so every
## screen keeps one layout skeleton and swaps only ground, ink, accent, metal, frame, material,
## and culture display font.
##
## - Strictly MULTIPLAYER_READY: zero player singletons; pure stateless factory with read-only cache.
## - Loads external skin JSONs from data/themes/fantasy/ui/<skin_id>.json when present (JOB-036),
##   falling back cleanly to built-in specs for neutral, dark, and all 11 cultures.
## - Enforces §3 hard rules: upright text, content_margin >= 26 px at 1080p, WCAG 2.1 body contrast
##   >= 4.5:1 across every skin, and §4 typography scaling (body vs.y/48, dialogue vs.y/40, Cinzel
##   uppercase labels 11..14 px with 2 px tracking).

const DataRoot := preload("res://core/data_root.gd")
const Materials := preload("res://ui/ui_materials.gd")

const MIN_CONTENT_MARGIN_1080P := 26
const BASE_CONTENT_MARGIN_1080P := 36
const MIN_WCAG_BODY_CONTRAST := 4.5

const FONT_BODY_REGULAR := "res://fonts/EBGaramond-Regular.ttf"
const FONT_BODY_ITALIC := "res://fonts/EBGaramond-Italic.ttf"
const FONT_BODY_SEMIBOLD := "res://fonts/EBGaramond-SemiBold.ttf"
const FONT_LABEL_REGULAR := "res://fonts/Cinzel-Regular.ttf"
const FONT_TITLE_CINZEL := "res://fonts/Cinzel-Bold.ttf"
const FONT_RUNIC := "res://fonts/NotoSansRunic-Regular.ttf"

const SKIN_ORDER: PackedStringArray = [
	"neutral",
	"dark",
	"hearthfolk",
	"fjordfolk",
	"imperial",
	"clanfolk",
	"fenfolk",
	"hedgefolk",
	"forgefolk",
	"wellfolk",
	"steppe_riders",
	"canopy_kin",
	"goblin_warren",
]

const DARK_PLACE_KINDS: PackedStringArray = [
	"dungeon",
	"crypt",
	"gallows",
	"plague_pit",
	"battlefield",
	"rot_site",
	"dark",
	"execution",
	"death_chronicle",
	"execution_chronicle",
]

const NEUTRAL_SCREEN_KINDS: PackedStringArray = [
	"hud",
	"pause",
	"settings",
	"main_menu",
	"title",
	"credits",
]

static var _font_cache: Dictionary = {}       # path -> FontFile
static var _variation_cache: Dictionary = {}  # key -> FontVariation
static var _palette_cache: Dictionary = {}    # group_name -> Array[Color]
static var _palette_loaded := false
static var _theme_cache: Dictionary = {}      # cache_key -> Theme


static func clear_cache() -> void:
	_font_cache.clear()
	_variation_cache.clear()
	_palette_cache.clear()
	_palette_loaded = false
	_theme_cache.clear()
	Materials.clear_cache()


## Returns the 13 canonical skin ids (neutral, dark, and 11 cultures).
static func known_skin_ids() -> PackedStringArray:
	return SKIN_ORDER.duplicate()


## Default directory where JOB-036 external skin JSON files live.
static func default_skin_dir() -> String:
	return DataRoot.dir().path_join("themes/fantasy/ui")


# ------------------------------------------------------------------------------
# §2 "Whose skin" screen-owner resolver
# ------------------------------------------------------------------------------

## Resolves which skin_id a screen should wear per docs/UI_STYLE.md §2.
##
## screen_kind: "dialogue", "shop", "price_board", "market", "settlement", "chronicle", "letter",
##   "notice", "book", "inventory", "journal", "map", "item_card", "item_tag", "hud", "pause",
##   "settings", "main_menu", "dungeon", "gallows", "rot_site", etc.
## context: optional Dictionary carrying speaker_culture, settlement_culture, writer_culture,
##   origin_culture (or player_origin / player_culture), maker_culture, place_kind, dark_place.
static func resolve_skin_id(screen_kind: String, context: Dictionary = {}, json_dir: String = "") -> String:
	var kind: String = _norm_id(screen_kind)
	var place_kind: String = _norm_id(String(context.get("place_kind", "")))
	var is_dark_place: bool = (
		bool(context.get("dark_place", false))
		or bool(context.get("is_dark_place", false))
		or String(context.get("register_override", "")).to_lower() == "dark"
		or place_kind in DARK_PLACE_KINDS
		or kind in DARK_PLACE_KINDS
	)

	# Neutral system screens never take a culture skin; main_menu/pause/settings stay neutral.
	if kind in ["main_menu", "title", "pause", "settings", "credits"]:
		return "neutral"

	# Dark place override (§1.1, §2): overrides the owner's skin in dungeons, gallows, rot sites.
	if is_dark_place:
		return "dark"

	if kind in NEUTRAL_SCREEN_KINDS:
		return "neutral"

	var raw_owner := ""
	match kind:
		"dialogue", "conversation", "bark":
			# §2 & lead decision: dialogue ALWAYS follows the speaker's culture (not the settlement's).
			raw_owner = _first_non_empty(context, ["speaker_culture", "speaker", "culture"])
		"shop", "trade", "price_board", "market", "settlement":
			raw_owner = _first_non_empty(context, ["settlement_culture", "town_culture", "place_culture", "culture"])
		"chronicle", "letter", "notice", "book", "document":
			raw_owner = _first_non_empty(context, ["writer_culture", "author_culture", "chronicler_culture", "culture"])
		"inventory", "journal", "map", "character", "satchel":
			raw_owner = _first_non_empty(context, ["origin_culture", "player_origin", "player_culture", "culture"])
		"item_card", "item_tag", "item":
			raw_owner = _first_non_empty(context, ["maker_culture", "craft_culture", "culture"])
		_:
			raw_owner = _first_non_empty(context, ["skin_id", "culture"])

	var resolved: String = _norm_id(raw_owner)
	if resolved == "":
		return "neutral"
	if resolved in SKIN_ORDER:
		return resolved
	var search_dir: String = json_dir if json_dir != "" else default_skin_dir()
	if FileAccess.file_exists(search_dir.path_join(resolved + ".json")):
		return resolved
	return "neutral"


# ------------------------------------------------------------------------------
# §3 WCAG 2.1 contrast calculation & §4 typography / margin scaling
# ------------------------------------------------------------------------------

static func _srgb_channel_to_linear(c: float) -> float:
	if c <= 0.04045:
		return c / 12.92
	return pow((c + 0.055) / 1.055, 2.4)


## WCAG 2.1 relative luminance in [0.0, 1.0] for an sRGB Color.
static func relative_luminance(c: Color) -> float:
	return (
		0.2126 * _srgb_channel_to_linear(clampf(c.r, 0.0, 1.0))
		+ 0.7152 * _srgb_channel_to_linear(clampf(c.g, 0.0, 1.0))
		+ 0.0722 * _srgb_channel_to_linear(clampf(c.b, 0.0, 1.0))
	)


## WCAG 2.1 contrast ratio in [1.0, 21.0].
static func contrast_ratio(fg: Color, bg: Color) -> float:
	var l1: float = relative_luminance(fg)
	var l2: float = relative_luminance(bg)
	var hi: float = maxf(l1, l2)
	var lo: float = minf(l1, l2)
	return (hi + 0.05) / (lo + 0.05)


## Returns true iff contrast_ratio(fg, bg) >= min_ratio (default 4.5:1 per §3 rule 5).
static func passes_wcag_aa(fg: Color, bg: Color, min_ratio: float = MIN_WCAG_BODY_CONTRAST) -> bool:
	return contrast_ratio(fg, bg) >= min_ratio


## §4 body text size: vs.y / 48 scaled by accessibility text_scale (17..23 px at 1080p @ 1.0).
static func body_font_size(viewport_h: int = 1080, text_scale: float = 1.0) -> int:
	var ts: float = clampf(text_scale, 0.75, 1.75)
	var base: float = clampf(float(viewport_h) / 48.0, 15.0, 44.0)
	return maxi(14, int(round(base * ts)))


## §4 dialogue text size: vs.y / 40 scaled by accessibility text_scale.
static func dialogue_font_size(viewport_h: int = 1080, text_scale: float = 1.0) -> int:
	var ts: float = clampf(text_scale, 0.75, 1.75)
	var base: float = clampf(float(viewport_h) / 40.0, 16.0, 48.0)
	return maxi(15, int(round(base * ts)))


## §4 uppercase Cinzel label size: 11..14 px at 1080p, scaled cleanly by viewport & text_scale.
static func label_font_size(viewport_h: int = 1080, text_scale: float = 1.0) -> int:
	var ts: float = clampf(text_scale, 0.75, 1.75)
	var vp_scale: float = clampf(float(viewport_h) / 1080.0, 0.72, 2.2)
	return clampi(int(round(13.0 * vp_scale * ts)), 11, 28)


## Culture display title size: authoritative header over EB Garamond body.
static func title_font_size(viewport_h: int = 1080, text_scale: float = 1.0) -> int:
	var ts: float = clampf(text_scale, 0.75, 1.75)
	var vp_scale: float = clampf(float(viewport_h) / 1080.0, 0.72, 2.2)
	return clampi(int(round(36.0 * vp_scale * ts)), 24, 72)


## §3 rule 3: content margin keeping text >= 26 px clear of frame rules/corners at 1080p.
static func content_margin_px(viewport_h: int = 1080, text_scale: float = 1.0) -> int:
	var vp_scale: float = clampf(float(viewport_h) / 1080.0, 0.72, 2.2)
	var scaled: int = int(round(float(BASE_CONTENT_MARGIN_1080P) * vp_scale * clampf(text_scale, 0.9, 1.35)))
	return maxi(MIN_CONTENT_MARGIN_1080P, scaled)


# ------------------------------------------------------------------------------
# Font loading (cached, works both in headless tests and Vulkan Forward+)
# ------------------------------------------------------------------------------

## Loads a bundled .ttf FontFile cleanly from res:// or an absolute path.
## Uses direct dynamic loading on raw filesystem checkouts (avoids missing .godot/imported errors on
## cold runs) and ResourceLoader for exported .pck builds.
static func load_font(path: String) -> FontFile:
	if _font_cache.has(path):
		return _font_cache[path] as FontFile
	var ff: FontFile = null
	var abs_path: String = ProjectSettings.globalize_path(path) if path.begins_with("res://") else path
	if not OS.has_feature("template") and FileAccess.file_exists(abs_path):
		ff = FontFile.new()
		var err: Error = ff.load_dynamic_font(abs_path)
		if err != OK:
			ff = null
	if ff == null and ResourceLoader.exists(path):
		var res := ResourceLoader.load(path)
		if res is FontFile:
			ff = res as FontFile
	if ff == null and FileAccess.file_exists(abs_path):
		ff = FontFile.new()
		var err2: Error = ff.load_dynamic_font(abs_path)
		if err2 != OK:
			push_error("UiSkin: failed to load font %s (err=%d)" % [path, err2])
			ff = null
	if ff != null:
		_font_cache[path] = ff
	return ff


## Returns a tracked FontVariation (e.g. Cinzel labels with +2 px glyph spacing per §4).
static func tracked_font(path: String, glyph_spacing: int = 2) -> FontVariation:
	var key := "%s|%d" % [path, glyph_spacing]
	if _variation_cache.has(key):
		return _variation_cache[key] as FontVariation
	var base: FontFile = load_font(path)
	var fv := FontVariation.new()
	if base != null:
		fv.base_font = base
	fv.spacing_glyph = glyph_spacing
	_variation_cache[key] = fv
	return fv


# ------------------------------------------------------------------------------
# Palette group resolution (VoxelPalette + data/cultures/_shared.json)
# ------------------------------------------------------------------------------

static func _ensure_palette_loaded() -> void:
	if _palette_loaded:
		return
	_palette_loaded = true
	if ClassDB.class_exists(&"VoxelVolume"):
		var vp_script = load("res://world/voxel_palette.gd")
		if vp_script != null:
			for kit: StringName in [&"overworld", &"town", &"people", &"dungeon", &"matter"]:
				var vp = vp_script.new(kit)
				for gname: StringName in vp.groups:
					var key := String(gname)
					if _palette_cache.has(key):
						continue
					var ids: Array = vp.groups[gname]
					var cols: Array[Color] = []
					for id_val in ids:
						cols.append(vp.color_of(int(id_val)))
					if not cols.is_empty():
						_palette_cache[key] = cols
	if _palette_cache.is_empty():
		# Cross-platform fallback when GDExtension VoxelVolume is absent (e.g. cold cache or Linux CI)
		var vp_abs: String = ProjectSettings.globalize_path("res://world/voxel_palette.gd")
		if FileAccess.file_exists(vp_abs):
			var re := RegEx.new()
			re.compile('_add\\(&"([^"]+)",\\s*\\[([^\\]]+)\\]')
			var hex_re := RegEx.new()
			hex_re.compile('#[0-9a-fA-F]{6}')
			for m: RegExMatch in re.search_all(FileAccess.get_file_as_string(vp_abs)):
				var key: String = m.get_string(1)
				if _palette_cache.has(key):
					continue
				var cols: Array[Color] = []
				for hm: RegExMatch in hex_re.search_all(m.get_string(2)):
					cols.append(Color.html(hm.get_string(0)))
				if not cols.is_empty():
					_palette_cache[key] = cols

	var shared_path := DataRoot.dir().path_join("cultures/_shared.json")
	if FileAccess.file_exists(shared_path):
		var txt := FileAccess.get_file_as_string(shared_path)
		var parsed: Variant = JSON.parse_string(txt)
		if parsed is Dictionary:
			var req: Dictionary = parsed.get("requested_palette", {})
			var groups: Dictionary = req.get("groups", {})
			for gname: String in groups:
				var entry: Variant = groups[gname]
				if entry is Dictionary and entry.has("hex"):
					var cols: Array[Color] = []
					for h in entry["hex"]:
						cols.append(Color.html(String(h)))
					if not cols.is_empty():
						_palette_cache[gname] = cols


## Resolves a palette group name, hex string, or {group, shade/index, hex} spec to an sRGB Color.
static func resolve_color(value: Variant, fallback_hex: String = "#16110c", shade_index: int = 0) -> Color:
	_ensure_palette_loaded()
	if value is Color:
		return value as Color
	if value is Dictionary:
		var d: Dictionary = value
		if d.has("hex") and String(d["hex"]).begins_with("#"):
			return Color.html(String(d["hex"]))
		var grp: String = String(d.get("group", ""))
		var idx: int = int(d.get("index", d.get("shade", shade_index)))
		return resolve_color(grp, fallback_hex, idx)
	var s: String = String(value).strip_edges()
	if s == "":
		return Color.html(fallback_hex)
	if s.begins_with("#"):
		return Color.html(s)
	if _palette_cache.has(s):
		var ramp: Array = _palette_cache[s]
		if not ramp.is_empty():
			return ramp[clampi(shade_index, 0, ramp.size() - 1)] as Color
	return Color.html(fallback_hex)


# ------------------------------------------------------------------------------
# Built-in fallback specs (all 13 skins) + external JSON loading (JOB-036)
# ------------------------------------------------------------------------------

## Built-in fallback skin definitions grounded in VoxelPalette + data/cultures/_shared.json + UI_STYLE.md.
static func builtin_skin_specs() -> Dictionary:
	return {
		"neutral": {
			"id": "neutral",
			"register": "regal",
			"ground": "dark",
			"ground_hex": "#16110c",
			"ink": "linen",
			"ink_hex": "#ede6d6",
			"muted_ink_hex": "#c4b69e",
			"label_ink_hex": "#d4b06a",
			"accent": "hat",
			"accent_hex": "#7a2a22",
			"metal": "brass",
			"metal_hex": "#9e7a47",
			"material": "leather",
			"frame": "double_rule",
			"radius": 2,
			"title_font": FONT_TITLE_CINZEL,
		},
		"dark": {
			"id": "dark",
			"register": "dark",
			"ground": "drock",
			"ground_hex": "#1a1f22",
			"ink": "chalk",
			"ink_hex": "#d8ddd6",
			"muted_ink_hex": "#a8b4ae",
			"label_ink_hex": "#9cb0aa",
			"accent": "corrupt",
			"accent_hex": "#4a2650",
			"metal": "slate",
			"metal_hex": "#6c7a78",
			"material": "stone",
			"frame": "double_rule",
			"iron_rivets": true,
			"radius": 0,
			"title_font": FONT_TITLE_CINZEL,
		},
		"hearthfolk": {
			"id": "hearthfolk",
			"register": "whimsical",
			"ground": "linen",
			"ground_hex": "#e2d6ba",
			"ink": "black",
			"ink_hex": "#221e1a",
			"muted_ink_hex": "#4a3826",
			"label_ink_hex": "#6e261e",
			"accent": "paint",
			"accent_hex": "#7a2a22",
			"metal": "brass",
			"metal_hex": "#9a7632",
			"material": "vellum",
			"frame": "double_rule",
			"radius": 2,
			"title_font": "res://fonts/IMFellEnglishSC-Regular.ttf",
		},
		"fjordfolk": {
			"id": "fjordfolk",
			"register": "regal",
			"ground": "tar",
			"ground_hex": "#24201d",
			"ink": "undyed",
			"ink_hex": "#ded2b6",
			"muted_ink_hex": "#bfb090",
			"label_ink_hex": "#d8b048",
			"accent": "madder",
			"accent_hex": "#a8402e",
			"metal": "gold",
			"metal_hex": "#b08a22",
			"material": "plank",
			"frame": "knotwork",
			"radius": 0,
			"title_font": "res://fonts/PirataOne-Regular.ttf",
			"runic_font": FONT_RUNIC,
		},
		"imperial": {
			"id": "imperial",
			"register": "regal",
			"ground": "whitewash",
			"ground_hex": "#ece4d2",
			"ink": "black",
			"ink_hex": "#221e1a",
			"muted_ink_hex": "#463c34",
			"label_ink_hex": "#66365a",
			"accent": "plum",
			"accent_hex": "#7a4a6e",
			"metal": "gold",
			"metal_hex": "#b08a22",
			"material": "plaster",
			"frame": "meander",
			"radius": 0,
			"title_font": FONT_TITLE_CINZEL,
		},
		"clanfolk": {
			"id": "clanfolk",
			"register": "whimsical",
			"ground": "moss_dye",
			"ground_hex": "#242c18",
			"ink": "linen",
			"ink_hex": "#e6dcc2",
			"muted_ink_hex": "#c6ba9c",
			"label_ink_hex": "#dbb448",
			"accent": "madder",
			"accent_hex": "#a8402e",
			"metal": "gold",
			"metal_hex": "#b08a22",
			"material": "stone",
			"frame": "knotwork",
			"radius": 2,
			"title_font": "res://fonts/UncialAntiqua-Regular.ttf",
		},
		"fenfolk": {
			"id": "fenfolk",
			"register": "dark",
			"ground": "linen",
			"ground_hex": "#e2d9c2",
			"ink": "black",
			"ink_hex": "#171412",
			"muted_ink_hex": "#3a3632",
			"label_ink_hex": "#28446c",
			"accent": "woad",
			"accent_hex": "#3a5680",
			"metal": "brass",
			"metal_hex": "#9a7632",
			"material": "ledger",
			"frame": "double_rule",
			"radius": 0,
			"title_font": "res://fonts/Grenze-SemiBold.ttf",
		},
		"hedgefolk": {
			"id": "hedgefolk",
			"register": "whimsical",
			"ground": "plum",
			"ground_hex": "#2a1828",
			"ink": "linen",
			"ink_hex": "#e8dcc2",
			"muted_ink_hex": "#cbbba0",
			"label_ink_hex": "#df9a62",
			"accent": "copper",
			"accent_hex": "#c27840",
			"metal": "copper",
			"metal_hex": "#c27840",
			"material": "weave",
			"frame": "stitched",
			"radius": 4,
			"title_font": "res://fonts/Almendra-Bold.ttf",
		},
		"forgefolk": {
			"id": "forgefolk",
			"register": "dark",
			"ground": "black",
			"ground_hex": "#171412",
			"ink": "plast",
			"ink_hex": "#ded0b4",
			"muted_ink_hex": "#bfb094",
			"label_ink_hex": "#df9054",
			"accent": "copper",
			"accent_hex": "#a85e32",
			"metal": "gold",
			"metal_hex": "#e0b840",
			"material": "stone",
			"frame": "stepped",
			"radius": 0,
			"title_font": "res://fonts/GermaniaOne-Regular.ttf",
		},
		"wellfolk": {
			"id": "wellfolk",
			"register": "regal",
			"ground": "indigo",
			"ground_hex": "#1e264c",
			"ink": "linen",
			"ink_hex": "#ebe2ca",
			"muted_ink_hex": "#cbc0a6",
			"label_ink_hex": "#f0c254",
			"accent": "saffron",
			"accent_hex": "#e8b440",
			"metal": "gold",
			"metal_hex": "#b08a22",
			"material": "plaster",
			"frame": "stepped",
			"radius": 0,
			"title_font": "res://fonts/ReemKufi-Bold.ttf",
		},
		"steppe_riders": {
			"id": "steppe_riders",
			"register": "whimsical",
			"ground": "undyed",
			"ground_hex": "#d4c8aa",
			"ink": "tar",
			"ink_hex": "#221e1a",
			"muted_ink_hex": "#463a2e",
			"label_ink_hex": "#74281c",
			"accent": "madder",
			"accent_hex": "#8a3224",
			"metal": "brass",
			"metal_hex": "#9a7632",
			"material": "weave",
			"frame": "stitched",
			"radius": 2,
			"title_font": "res://fonts/KellySlab-Regular.ttf",
		},
		"canopy_kin": {
			"id": "canopy_kin",
			"register": "whimsical",
			"ground": "undyed",
			"ground_hex": "#d4c8aa",
			"ink": "indigo",
			"ink_hex": "#141a36",
			"muted_ink_hex": "#343b58",
			"label_ink_hex": "#842632",
			"accent": "hibiscus",
			"accent_hex": "#a03844",
			"metal": "saffron",
			"metal_hex": "#a87a24",
			"material": "weave",
			"frame": "stitched",
			"radius": 2,
			"title_font": "res://fonts/Aboreto-Regular.ttf",
		},
		"goblin_warren": {
			"id": "goblin_warren",
			"register": "dark",
			"ground": "tar",
			"ground_hex": "#22201a",
			"ink": "gold",
			"ink_hex": "#e4cc78",
			"muted_ink_hex": "#c2b278",
			"label_ink_hex": "#d89c4a",
			"accent": "paint",
			"accent_hex": "#7a2a22",
			"metal": "brass",
			"metal_hex": "#c49c4a",
			"material": "plank",
			"frame": "stitched",
			"scavenged_corners": true,
			"radius": 0,
			"title_font": "res://fonts/GrenzeGotisch-Bold.ttf",
		},
	}


## Loads a skin spec JSON file (supports both UI_STYLE.md §8 and JOB-036 field names).
static func load_skin_spec_from_json(json_path: String) -> Dictionary:
	if not FileAccess.file_exists(json_path):
		return {}
	var raw_text: String = FileAccess.get_file_as_string(json_path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if not (parsed is Dictionary):
		push_error("UiSkin: invalid JSON object at %s" % json_path)
		return {}
	var raw: Dictionary = parsed as Dictionary
	var skin_id: String = _norm_id(String(raw.get("id", json_path.get_file().get_basename())))
	var fallbacks: Dictionary = builtin_skin_specs()
	var base: Dictionary = (fallbacks.get(skin_id, fallbacks["neutral"]) as Dictionary).duplicate(true)
	base["id"] = skin_id
	base["source"] = json_path
	_merge_json_into_spec(base, raw)
	return _resolve_spec_colors(base)


## Returns the resolved skin spec Dictionary for skin_id, reading <json_dir>/<skin_id>.json if present.
static func get_skin_spec(skin_id: String, json_dir: String = "") -> Dictionary:
	var sid: String = _norm_id(skin_id)
	var search_dir: String = json_dir if json_dir != "" else default_skin_dir()
	var json_path: String = search_dir.path_join(sid + ".json")
	if FileAccess.file_exists(json_path):
		var loaded: Dictionary = load_skin_spec_from_json(json_path)
		if not loaded.is_empty():
			return loaded
	var fallbacks: Dictionary = builtin_skin_specs()
	var spec: Dictionary = (fallbacks.get(sid, fallbacks["neutral"]) as Dictionary).duplicate(true)
	spec["source"] = "builtin"
	return _resolve_spec_colors(spec)


## Validates a resolved skin spec against docs/UI_STYLE.md §3 and §4 rules.
## Returns {"ok": bool, "errors": Array[String], "contrast": float, "min_margin": int}.
static func validate_skin_spec(spec: Dictionary, viewport_h: int = 1080, text_scale: float = 1.0) -> Dictionary:
	var resolved: Dictionary = _resolve_spec_colors(spec.duplicate(true))
	var errors: Array[String] = []
	var ground: Color = resolved["ground_color"]
	var ink: Color = resolved["ink_color"]
	var ratio: float = contrast_ratio(ink, ground)
	if ratio < MIN_WCAG_BODY_CONTRAST:
		errors.append("body contrast %.2f:1 < %.1f:1 (%s on %s)" % [
			ratio, MIN_WCAG_BODY_CONTRAST, ink.to_html(false), ground.to_html(false)
		])
	var mat: String = String(resolved.get("material", ""))
	if not (mat in Materials.MATERIALS):
		errors.append("unknown material '%s'" % mat)
	var frm: String = String(resolved.get("frame", ""))
	if not (frm in Materials.FRAMES):
		errors.append("unknown frame '%s'" % frm)
	var font_path: String = String(resolved.get("title_font", ""))
	if font_path == "" or load_font(font_path) == null:
		errors.append("title_font missing or unreadable: '%s'" % font_path)
	var margin: int = content_margin_px(viewport_h, text_scale)
	if viewport_h >= 1080 and margin < MIN_CONTENT_MARGIN_1080P:
		errors.append("content_margin %d < %d px" % [margin, MIN_CONTENT_MARGIN_1080P])
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"contrast": ratio,
		"min_margin": margin,
	}


# ------------------------------------------------------------------------------
# Theme construction
# ------------------------------------------------------------------------------

## Builds a complete Godot Theme for skin_id scaled for viewport_h and accessibility text_scale.
static func build_theme(
	skin_id: String = "neutral",
	text_scale: float = 1.0,
	viewport_h: int = 1080,
	json_dir: String = ""
) -> Theme:
	var sid: String = _norm_id(skin_id)
	var search_dir: String = json_dir if json_dir != "" else default_skin_dir()
	var cache_key := "%s|%.3f|%d|%s" % [sid, text_scale, viewport_h, search_dir]
	if _theme_cache.has(cache_key):
		return _theme_cache[cache_key] as Theme
	var spec: Dictionary = get_skin_spec(sid, search_dir)
	var theme: Theme = build_theme_from_spec(spec, text_scale, viewport_h)
	_theme_cache[cache_key] = theme
	return theme


## Builds a Godot Theme directly from a skin spec Dictionary.
static func build_theme_from_spec(spec: Dictionary, text_scale: float = 1.0, viewport_h: int = 1080) -> Theme:
	var resolved: Dictionary = _resolve_spec_colors(spec.duplicate(true))
	var ground: Color = resolved["ground_color"]
	var ink: Color = resolved["ink_color"]
	var muted_ink: Color = resolved["muted_ink_color"]
	var label_ink: Color = resolved["label_ink_color"]
	var accent: Color = resolved["accent_color"]
	var metal: Color = resolved["metal_color"]
	var mat: String = String(resolved.get("material", "vellum"))
	var frm: String = String(resolved.get("frame", "double_rule"))
	var radius: int = int(resolved.get("radius", 2))
	var scavenged: bool = bool(resolved.get("scavenged_corners", false))
	var iron_rivets: bool = bool(resolved.get("iron_rivets", false))
	var is_dark: bool = relative_luminance(ground) < 0.25

	var body_px: int = body_font_size(viewport_h, text_scale)
	var dial_px: int = dialogue_font_size(viewport_h, text_scale)
	var lbl_px: int = label_font_size(viewport_h, text_scale)
	var title_px: int = title_font_size(viewport_h, text_scale)
	var margin_px: int = content_margin_px(viewport_h, text_scale)

	var body_reg: FontFile = load_font(FONT_BODY_REGULAR)
	var body_ital: FontFile = load_font(FONT_BODY_ITALIC)
	var body_semi: FontFile = load_font(FONT_BODY_SEMIBOLD)
	var label_font: FontVariation = tracked_font(FONT_LABEL_REGULAR, 2)
	var title_font: FontFile = load_font(String(resolved.get("title_font", FONT_TITLE_CINZEL)))
	if title_font == null:
		title_font = load_font(FONT_TITLE_CINZEL)

	var theme := Theme.new()
	if body_reg != null:
		theme.default_font = body_reg
	theme.default_font_size = body_px

	# Metadata for callers/tests inspecting the built Theme
	theme.set_meta("skin_id", String(resolved.get("id", "neutral")))
	theme.set_meta("register", String(resolved.get("register", "whimsical")))
	theme.set_meta("material", mat)
	theme.set_meta("frame", frm)
	theme.set_meta("ground_color", ground)
	theme.set_meta("ink_color", ink)
	theme.set_meta("accent_color", accent)
	theme.set_meta("metal_color", metal)
	theme.set_meta("body_contrast", contrast_ratio(ink, ground))
	theme.set_meta("content_margin", margin_px)

	# 1. Framed PanelContainer & Panel (9-slice procedural texture + handmade border)
	var panel_sb: StyleBoxTexture = Materials.build_panel_stylebox(
		ground, ink, accent, metal, mat, frm, margin_px, scavenged, iron_rivets
	)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "Panel", panel_sb)

	# Recessed inner box variation (inventory slots, stat rows, quote inset)
	var recess_sb: StyleBoxFlat = Materials.build_recess_stylebox(ground, metal, is_dark, radius)
	theme.set_type_variation("InnerRecessPanel", "PanelContainer")
	theme.set_stylebox("panel", "InnerRecessPanel", recess_sb)

	# 2. Label & typography variations (§4)
	if body_reg != null:
		theme.set_font("font", "Label", body_reg)
	theme.set_font_size("font_size", "Label", body_px)
	theme.set_color("font_color", "Label", ink)
	theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))

	# Culture TitleLabel
	theme.set_type_variation("TitleLabel", "Label")
	if title_font != null:
		theme.set_font("font", "TitleLabel", title_font)
	theme.set_font_size("font_size", "TitleLabel", title_px)
	theme.set_color("font_color", "TitleLabel", ink)

	# SubtitleLabel (EB Garamond Italic, muted high-contrast ink)
	theme.set_type_variation("SubtitleLabel", "Label")
	if body_ital != null:
		theme.set_font("font", "SubtitleLabel", body_ital)
	theme.set_font_size("font_size", "SubtitleLabel", maxi(14, body_px - 2))
	theme.set_color("font_color", "SubtitleLabel", muted_ink)

	# SectionLabel (Cinzel uppercase, 11..14 px, +2 px letter spacing)
	theme.set_type_variation("SectionLabel", "Label")
	theme.set_font("font", "SectionLabel", label_font)
	theme.set_font_size("font_size", "SectionLabel", lbl_px)
	theme.set_color("font_color", "SectionLabel", label_ink)

	# RunicBandLabel (Noto Sans Runic for Fjordfolk rune bands)
	var runic_path: String = String(resolved.get("runic_font", FONT_RUNIC))
	var runic_var: FontVariation = tracked_font(runic_path, 4)
	theme.set_type_variation("RunicBandLabel", "Label")
	theme.set_font("font", "RunicBandLabel", runic_var)
	theme.set_font_size("font_size", "RunicBandLabel", maxi(14, body_px - 1))
	theme.set_color("font_color", "RunicBandLabel", label_ink)

	# 3. RichTextLabel (EB Garamond regular / italic / semibold; dialogue sizing)
	if body_reg != null:
		theme.set_font("normal_font", "RichTextLabel", body_reg)
	if body_ital != null:
		theme.set_font("italics_font", "RichTextLabel", body_ital)
	if body_semi != null:
		theme.set_font("bold_font", "RichTextLabel", body_semi)
		theme.set_font("bold_italics_font", "RichTextLabel", body_ital if body_ital != null else body_semi)
	theme.set_font_size("normal_font_size", "RichTextLabel", dial_px)
	theme.set_font_size("italics_font_size", "RichTextLabel", dial_px)
	theme.set_font_size("bold_font_size", "RichTextLabel", dial_px)
	theme.set_color("default_color", "RichTextLabel", ink)

	# 4. Buttons (standard outlined Cinzel button + PrimaryButton + FlatChoiceButton)
	var btn_px: int = clampi(int(round(float(lbl_px) * 1.15)), 12, 26)
	theme.set_font("font", "Button", label_font)
	theme.set_font_size("font_size", "Button", btn_px)
	theme.set_color("font_color", "Button", ink)
	theme.set_color("font_hover_color", "Button", ink.lightened(0.08) if is_dark else ink)
	theme.set_color("font_focus_color", "Button", ink)
	theme.set_color("font_pressed_color", "Button", ink)
	theme.set_color("font_disabled_color", "Button", muted_ink)
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		theme.set_stylebox(st, "Button", Materials.build_button_stylebox(ground, accent, metal, is_dark, st, false, radius))

	# PrimaryButton (accent seal fill with crisp high-contrast ink)
	var prim_normal: StyleBoxFlat = Materials.build_button_stylebox(ground, accent, metal, is_dark, "normal", true, radius)
	var prim_ink: Color = _best_contrast_ink(prim_normal.bg_color)
	theme.set_type_variation("PrimaryButton", "Button")
	theme.set_font("font", "PrimaryButton", label_font)
	theme.set_font_size("font_size", "PrimaryButton", btn_px)
	theme.set_color("font_color", "PrimaryButton", prim_ink)
	theme.set_color("font_hover_color", "PrimaryButton", prim_ink)
	theme.set_color("font_focus_color", "PrimaryButton", prim_ink)
	theme.set_color("font_pressed_color", "PrimaryButton", prim_ink)
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		theme.set_stylebox(st, "PrimaryButton", Materials.build_button_stylebox(ground, accent, metal, is_dark, st, true, radius))

	# FlatChoiceButton (dialogue topic / menu choice row with hairline bottom rule)
	theme.set_type_variation("FlatChoiceButton", "Button")
	if title_font != null:
		theme.set_font("font", "FlatChoiceButton", title_font)
	theme.set_font_size("font_size", "FlatChoiceButton", maxi(16, body_px))
	theme.set_color("font_color", "FlatChoiceButton", ink)
	theme.set_color("font_hover_color", "FlatChoiceButton", label_ink)
	theme.set_color("font_focus_color", "FlatChoiceButton", label_ink)
	theme.set_color("font_pressed_color", "FlatChoiceButton", label_ink)
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		theme.set_stylebox(st, "FlatChoiceButton", Materials.build_choice_stylebox(accent, metal, st))

	# OptionButton & LineEdit
	if body_reg != null:
		theme.set_font("font", "OptionButton", body_reg)
		theme.set_font("font", "LineEdit", body_reg)
	theme.set_font_size("font_size", "OptionButton", maxi(15, body_px - 1))
	theme.set_font_size("font_size", "LineEdit", maxi(15, body_px - 1))
	theme.set_color("font_color", "OptionButton", ink)
	theme.set_color("font_color", "LineEdit", ink)
	theme.set_stylebox("normal", "LineEdit", recess_sb)
	theme.set_stylebox("focus", "LineEdit", recess_sb)

	# HSeparator & ProgressBar
	theme.set_stylebox("separator", "HSeparator", Materials.build_separator_stylebox(metal))
	theme.set_constant("separation", "HSeparator", 12)
	theme.set_stylebox("background", "ProgressBar", Materials.build_progress_bg_stylebox(ground, metal, is_dark))
	theme.set_stylebox("fill", "ProgressBar", Materials.build_progress_fill_stylebox(metal))

	return theme


# ------------------------------------------------------------------------------
# Internal helpers
# ------------------------------------------------------------------------------

static func _norm_id(s: String) -> String:
	return s.strip_edges().to_lower().replace(" ", "_").replace("-", "_")


static func _norm_font_path(p: String) -> String:
	var s: String = p.strip_edges().replace("\\", "/")
	if s.begins_with("game/fonts/"):
		return "res://fonts/" + s.trim_prefix("game/fonts/")
	if not s.begins_with("res://") and not s.begins_with("/") and s.ends_with(".ttf"):
		return "res://fonts/" + s.get_file()
	return s


static func _first_non_empty(d: Dictionary, keys: Array[String]) -> String:
	for k in keys:
		if d.has(k):
			var v: String = String(d[k]).strip_edges()
			if v != "":
				return v
	return ""


static func _merge_json_into_spec(base: Dictionary, raw: Dictionary) -> void:
	for k: String in ["register", "material", "radius", "scavenged_corners", "iron_rivets", "runic_font"]:
		if raw.has(k):
			base[k] = raw[k]
	# Accept both UI_STYLE.md §8 ("frame", "title_font") and JOB-036 ("frame_kind", "display_font")
	if raw.has("frame_kind"):
		base["frame"] = String(raw["frame_kind"])
	elif raw.has("frame"):
		base["frame"] = String(raw["frame"])
	if raw.has("display_font"):
		base["title_font"] = _norm_font_path(String(raw["display_font"]))
	elif raw.has("title_font"):
		base["title_font"] = _norm_font_path(String(raw["title_font"]))

	var hex_map: Dictionary = {}
	if raw.get("resolved", null) is Dictionary:
		hex_map = raw["resolved"] as Dictionary
	elif raw.get("hex", null) is Dictionary:
		hex_map = raw["hex"] as Dictionary

	# Colors: support raw palette group string, hex string, {group, hex}, resolved sub-dict, or explicit *_hex keys
	for ck: String in ["ground", "ink", "accent", "metal"]:
		if raw.has(ck):
			base[ck] = raw[ck]
			# Clear fallback *_hex when the JSON explicitly sets a new color/group without a matching *_hex
			if not raw.has(ck + "_hex") and not hex_map.has(ck):
				base.erase(ck + "_hex")
		if raw.has(ck + "_hex"):
			base[ck + "_hex"] = String(raw[ck + "_hex"])
		elif hex_map.has(ck):
			base[ck + "_hex"] = String(hex_map[ck])
	for opt_k: String in ["muted_ink_hex", "label_ink_hex"]:
		if raw.has(opt_k):
			base[opt_k] = String(raw[opt_k])
		else:
			# Re-derive muted/label ink if ground or ink changed in JSON
			if raw.has("ground") or raw.has("ground_hex") or raw.has("ink") or raw.has("ink_hex") or raw.has("accent") or raw.has("accent_hex"):
				base.erase(opt_k)


static func _resolve_spec_colors(spec: Dictionary) -> Dictionary:
	var ground_col: Color = _pick_color(spec, "ground", "#16110c")
	var ink_col: Color = _pick_color(spec, "ink", "#ede6d6")
	var accent_col: Color = _pick_color(spec, "accent", "#7a2a22")
	var metal_col: Color = _pick_color(spec, "metal", "#9e7a47")

	var muted_col: Color
	if spec.has("muted_ink_hex") and String(spec["muted_ink_hex"]).begins_with("#"):
		muted_col = Color.html(String(spec["muted_ink_hex"]))
	else:
		muted_col = _ensure_contrast(ink_col.lerp(ground_col, 0.22), ground_col, ink_col, MIN_WCAG_BODY_CONTRAST)

	var label_col: Color
	if spec.has("label_ink_hex") and String(spec["label_ink_hex"]).begins_with("#"):
		label_col = Color.html(String(spec["label_ink_hex"]))
	else:
		var cand: Color = metal_col if relative_luminance(ground_col) < 0.25 else accent_col
		label_col = _ensure_contrast(cand, ground_col, ink_col, MIN_WCAG_BODY_CONTRAST)

	spec["ground_color"] = ground_col
	spec["ink_color"] = ink_col
	spec["muted_ink_color"] = muted_col
	spec["label_ink_color"] = label_col
	spec["accent_color"] = accent_col
	spec["metal_color"] = metal_col
	return spec


static func _pick_color(spec: Dictionary, key: String, default_hex: String) -> Color:
	var hex_key: String = key + "_hex"
	if spec.has(hex_key) and String(spec[hex_key]).begins_with("#"):
		return Color.html(String(spec[hex_key]))
	if spec.has(key):
		return resolve_color(spec[key], default_hex)
	return Color.html(default_hex)


static func _ensure_contrast(fg: Color, bg: Color, target_ink: Color, min_ratio: float) -> Color:
	if contrast_ratio(fg, bg) >= min_ratio:
		return fg
	var c: Color = fg
	for i in range(1, 16):
		c = fg.lerp(target_ink, float(i) / 15.0)
		if contrast_ratio(c, bg) >= min_ratio:
			return c
	return target_ink


static func _best_contrast_ink(bg: Color) -> Color:
	var light_ink := Color.html("#f2e8d4")
	var dark_ink := Color.html("#171412")
	return light_ink if contrast_ratio(light_ink, bg) >= contrast_ratio(dark_ink, bg) else dark_ink
