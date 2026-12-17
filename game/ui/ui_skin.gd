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
const FONT_TITLE_CINZEL_SEMIBOLD := "res://fonts/Cinzel-SemiBold.ttf"
const FONT_TITLE_CINZEL := "res://fonts/Cinzel-Bold.ttf"
const FONT_RUNIC := "res://fonts/NotoSansRunic-Regular.ttf"
const MAX_RADIUS_PX := 4
const SCAVENGED_CORNERS: PackedStringArray = ["top_left", "top_right", "bottom_left", "bottom_right"]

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
	"toasts",
	"pause",
	"settings",
	"main_menu",
	"title",
	"credits",
]

const ROT_PLACE_KINDS: PackedStringArray = [
	"rot_site",
	"rot",
	"blight",
	"plague_pit",
]

## One skin per style group first (UI spec 2.5). Colours, material and title font stay the culture's own; the
## frame and its corner ornament come from the group. Lives here until the skin JSONs carry "style_group".
const STYLE_GROUPS := {
	"neutral": "realm",
	"dark": "dark",
	"hearthfolk": "anglo", "fenfolk": "anglo", "clanfolk": "anglo",
	"fjordfolk": "norse", "forgefolk": "norse",
	"imperial": "latin", "wellfolk": "latin",
	"hedgefolk": "fey", "canopy_kin": "fey", "steppe_riders": "fey",
	"goblin_warren": "goblin",
}
const GROUP_FRAMES := {
	"realm": "double_rule", "anglo": "double_rule", "norse": "knotwork", "latin": "meander", "fey": "stitched",
	"dark": "iron", "goblin": "scavenged",
}
## Texture-art skins (the default). Off = the earlier GDScript-baked 160 px panels, kept as the switch
## until the UI gates pass; `set_art_skins_enabled(false)` brings them back.
static var art_skins_enabled: bool = true

static var _font_cache: Dictionary = {}       # path -> FontFile
static var _variation_cache: Dictionary = {}  # key -> FontVariation
static var _palette_cache: Dictionary = {}    # group_name -> Array[Color]
static var _palette_loaded := false
static var _theme_cache: Dictionary = {}      # cache_key -> Theme


static func style_group(skin_id: String) -> String:
	return String(STYLE_GROUPS.get(_norm_id(skin_id), "realm"))


static func group_frame(skin_id: String) -> String:
	return String(GROUP_FRAMES.get(style_group(skin_id), "double_rule"))


static func set_art_skins_enabled(on: bool) -> void:
	if on != art_skins_enabled:
		art_skins_enabled = on
		_theme_cache.clear()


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


## Default directory where JOB-036 external skin JSON files live (resolved via Step 0 DataRoot).
static func default_skin_dir() -> String:
	return DataRoot.path("themes/fantasy/ui")


## Returns true when the given screen/context represents a blighted/rot site that swaps
## dark.ground to dark.rot_ground (docs/UI_SCREENS.md §1.2).
static func is_rot_ground_context(screen_kind: String, context: Dictionary = {}) -> bool:
	var kind: String = _norm_id(screen_kind)
	var place_kind: String = _norm_id(String(context.get("place_kind", "")))
	return (
		bool(context.get("rot_ground", false))
		or bool(context.get("use_rot_ground", false))
		or bool(context.get("rot_site", false))
		or bool(context.get("is_rot_site", false))
		or place_kind in ROT_PLACE_KINDS
		or kind in ROT_PLACE_KINDS
	)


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
		"shop", "trade", "price_board", "market", "settlement", "counting_house", "court_trial", "trial", "arrival_news":
			raw_owner = _first_non_empty(context, ["destination_settlement", "settlement_culture", "town_culture", "place_culture", "culture"])
		"chronicle", "letter", "notice", "book", "document":
			raw_owner = _first_non_empty(context, ["writer_culture", "author_culture", "chronicler_culture", "settlement_culture", "culture"])
		"inventory", "journal", "map", "character", "satchel":
			raw_owner = _first_non_empty(context, ["origin_culture", "player_origin", "player_culture", "culture"])
		"item_card", "item_tag", "item":
			raw_owner = _first_non_empty(context, ["maker_culture", "craft_culture", "origin_culture", "culture"])
		_:
			raw_owner = _first_non_empty(context, ["skin_id", "culture"])

	var resolved: String = _norm_id(raw_owner)
	if resolved == "":
		return "neutral"
	if resolved in SKIN_ORDER:
		return resolved
	var search_dir: String = json_dir if json_dir != "" else default_skin_dir()
	if DataPacks.file_exists(search_dir.path_join(resolved + ".json")):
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
	return maxi(16, int(round(base * ts)))


## §4 dialogue text size: vs.y / 40 scaled by accessibility text_scale.
static func dialogue_font_size(viewport_h: int = 1080, text_scale: float = 1.0) -> int:
	var ts: float = clampf(text_scale, 0.75, 1.75)
	var base: float = clampf(float(viewport_h) / 40.0, 16.0, 48.0)
	return maxi(17, int(round(base * ts)))


## §4 uppercase Cinzel label size: 11..14 px at 1080p, scaled cleanly by viewport & text_scale.
static func label_font_size(viewport_h: int = 1080, text_scale: float = 1.0) -> int:
	var ts: float = clampf(text_scale, 0.75, 1.75)
	var vp_scale: float = clampf(float(viewport_h) / 1080.0, 0.72, 2.2)
	return clampi(int(round(13.0 * vp_scale * ts)), 12, 28)


## Culture display title size: authoritative header over EB Garamond body.
static func title_font_size(viewport_h: int = 1080, text_scale: float = 1.0) -> int:
	var ts: float = clampf(text_scale, 0.75, 1.75)
	var vp_scale: float = clampf(float(viewport_h) / 1080.0, 0.72, 2.2)
	return clampi(int(round(36.0 * vp_scale * ts)), 24, 72)


## §3 rule 3: content margin keeping text >= 26 px clear of frame rules/corners at 1080p.
static func content_margin_px(
	viewport_h: int = 1080,
	text_scale: float = 1.0,
	base_margin_1080p: int = BASE_CONTENT_MARGIN_1080P
) -> int:
	var vp_scale: float = clampf(float(viewport_h) / 1080.0, 0.72, 2.2)
	var base_m: int = maxi(MIN_CONTENT_MARGIN_1080P, base_margin_1080p)
	var scaled: int = int(round(float(base_m) * vp_scale * clampf(text_scale, 0.9, 1.35)))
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

	var shared_path := DataRoot.path("cultures/_shared.json")
	if DataPacks.file_exists(shared_path):
		var parsed: Variant = DataRoot.load_json("cultures/_shared.json")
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


## Resolves a palette group name, hex string, or {group, shade_index/shade/index, hex} spec to an sRGB Color.
static func resolve_color(value: Variant, fallback_hex: String = "#16110c", shade_index: int = 0) -> Color:
	_ensure_palette_loaded()
	if value is Color:
		return value as Color
	if value is Dictionary:
		var d: Dictionary = value
		if d.has("hex") and String(d["hex"]).begins_with("#"):
			return Color.html(String(d["hex"]))
		var grp: String = String(d.get("group", ""))
		var idx: int = int(d.get("shade_index", d.get("shade", d.get("index", shade_index))))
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
			"ground": "dwater",
			"ground_hex": "#1a2a28",
			"rot_ground": "corrupt",
			"rot_ground_hex": "#2a1430",
			"ink": "chalk",
			"ink_hex": "#d8d4c8",
			"muted_ink_hex": "#9fb4ac",
			"label_ink_hex": "#c8f0dc",
			"accent": "coldlamp",
			"accent_hex": "#c8f0dc",
			"metal": "iron",
			"metal_hex": "#4a4a4c",
			"material": "stone",
			"frame": "double_rule",
			"corner_ornament": "iron_clamp",
			"iron_rivets": true,
			"gore_frame_allowed": false,
			"radius": 0,
			"margin_px": 28,
			"upright_text": true,
			"title_font": FONT_TITLE_CINZEL_SEMIBOLD,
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
			"ground": "rag",
			"ground_hex": "#24221a",
			"ink": "gold",
			"ink_hex": "#f8e08a",
			"muted_ink_hex": "#c8bc9c",
			"label_ink_hex": "#e0b840",
			"accent": "gold",
			"accent_hex": "#e0b840",
			"metal": "brass",
			"metal_hex": "#c49c4a",
			"material": "leather",
			"frame": "scavenged",
			"scavenged_corners": true,
			"radius": 2,
			"margin_px": 28,
			"upright_text": true,
			"title_font": "res://fonts/GrenzeGotisch-Bold.ttf",
		},
	}


## Loads a skin spec JSON file (supports both JOB-036 realm-ui-skin/1 and UI_STYLE.md §8 fields).
static func load_skin_spec_from_json(json_path: String) -> Dictionary:
	if not DataPacks.file_exists(json_path):
		return {}
	var parsed: Variant = null
	var layered := DataPacks.overlaid_rel(json_path)
	if layered != "":
		# Layered read (docs/prod/packs/DESIGN.md): a theme override or a data pack touches this file.
		parsed = DataPacks.load_json(layered)
	else:
		parsed = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if not (parsed is Dictionary):
		push_error("UiSkin: invalid JSON object at %s" % json_path)
		return {}
	var raw: Dictionary = parsed as Dictionary
	var skin_id: String = _norm_id(String(raw.get("id", json_path.get_file().get_basename())))
	var fallbacks: Dictionary = builtin_skin_specs()
	var base: Dictionary = (fallbacks.get(skin_id, fallbacks["neutral"]) as Dictionary).duplicate(true)
	base["id"] = skin_id
	base["source"] = "data_json"
	base["source_path"] = json_path
	_merge_json_into_spec(base, raw)
	return _resolve_spec_colors(base)


## Swaps active ground to rot_ground (when present, e.g. dark.json in rot/blight sites) and re-resolves colors.
static func apply_rot_ground(spec: Dictionary) -> Dictionary:
	var copy: Dictionary = _resolve_spec_colors(spec.duplicate(true))
	if not bool(copy.get("has_rot_ground", false)):
		return copy
	copy["use_rot_ground"] = true
	if copy.has("rot_ground"):
		copy["ground"] = copy["rot_ground"]
	if copy.has("rot_ground_hex"):
		copy["ground_hex"] = String(copy["rot_ground_hex"])
	copy.erase("label_ink_hex")
	return _resolve_spec_colors(copy)


## Returns the resolved skin spec Dictionary for skin_id, reading <json_dir>/<skin_id>.json if present.
## When use_rot_ground is true (or skin_id == "dark_rot"), swaps ground to rot_ground if defined.
static func get_skin_spec(skin_id: String, json_dir: String = "", use_rot_ground: bool = false) -> Dictionary:
	var sid: String = _norm_id(skin_id)
	var rot: bool = use_rot_ground
	if sid == "dark_rot":
		sid = "dark"
		rot = true
	var search_dir: String = json_dir if json_dir != "" else default_skin_dir()
	var json_path: String = search_dir.path_join(sid + ".json")
	var spec: Dictionary
	if DataPacks.file_exists(json_path):
		var loaded: Dictionary = load_skin_spec_from_json(json_path)
		if not loaded.is_empty():
			spec = loaded
	if spec.is_empty():
		var fallbacks: Dictionary = builtin_skin_specs()
		spec = (fallbacks.get(sid, fallbacks["neutral"]) as Dictionary).duplicate(true)
		spec["source"] = "builtin"
		spec["source_path"] = ""
		spec = _resolve_spec_colors(spec)
	if rot:
		return apply_rot_ground(spec)
	return spec


## Alias matching docs/UI_SCREENS.md §2.2 contract.
static func load_skin(skin_id: String, json_dir: String = "", use_rot_ground: bool = false) -> Dictionary:
	return get_skin_spec(skin_id, json_dir, use_rot_ground)


## Validates a resolved skin spec against docs/UI_STYLE.md §3/§4 and JOB-036 schema rules.
## Returns {"ok": bool, "errors": Array[String], "contrast": float, "muted_contrast": float, "rot_contrast": float, "min_margin": int}.
static func validate_skin_spec(spec: Dictionary, viewport_h: int = 1080, text_scale: float = 1.0) -> Dictionary:
	var resolved: Dictionary = _resolve_spec_colors(spec.duplicate(true))
	var errors: Array[String] = []
	var ground: Color = resolved["ground_color"]
	var ink: Color = resolved["ink_color"]
	var muted: Color = resolved["muted_ink_color"]
	var ratio: float = contrast_ratio(ink, ground)
	var muted_ratio: float = contrast_ratio(muted, ground)
	if ratio < MIN_WCAG_BODY_CONTRAST:
		errors.append("body contrast %.2f:1 < %.1f:1 (%s on %s)" % [
			ratio, MIN_WCAG_BODY_CONTRAST, ink.to_html(false), ground.to_html(false)
		])
	if muted_ratio < MIN_WCAG_BODY_CONTRAST:
		errors.append("muted contrast %.2f:1 < %.1f:1 (%s on %s)" % [
			muted_ratio, MIN_WCAG_BODY_CONTRAST, muted.to_html(false), ground.to_html(false)
		])

	var rot_ratio: float = -1.0
	if bool(resolved.get("has_rot_ground", false)) and resolved.has("rot_ground_color"):
		var rot_ground: Color = resolved["rot_ground_color"]
		rot_ratio = contrast_ratio(ink, rot_ground)
		if rot_ratio < MIN_WCAG_BODY_CONTRAST:
			errors.append("rot_ground ink contrast %.2f:1 < %.1f:1" % [rot_ratio, MIN_WCAG_BODY_CONTRAST])
		var rot_muted_ratio: float = contrast_ratio(muted, rot_ground)
		if rot_muted_ratio < MIN_WCAG_BODY_CONTRAST:
			errors.append("rot_ground muted contrast %.2f:1 < %.1f:1" % [rot_muted_ratio, MIN_WCAG_BODY_CONTRAST])

	var mat: String = String(resolved.get("material", ""))
	if not (mat in Materials.MATERIALS):
		errors.append("unknown material '%s'" % mat)
	var grain: String = String(resolved.get("material_grain", ""))
	if grain != "" and not (grain in Materials.GRAINS):
		errors.append("unknown material grain '%s'" % grain)
	var op: float = float(resolved.get("material_noise_opacity", 0.12))
	if op < 0.0 or op > 0.25:
		errors.append("material noise_opacity %.3f out of [0.0, 0.25]" % op)

	var frm: String = String(resolved.get("frame", ""))
	if not (frm in Materials.FRAMES):
		errors.append("unknown frame '%s'" % frm)

	var rad: int = int(resolved.get("radius", 0))
	if rad < 0 or rad > MAX_RADIUS_PX:
		errors.append("radius %d out of 0..%d px" % [rad, MAX_RADIUS_PX])

	if not bool(resolved.get("upright_text", true)):
		errors.append("upright_text must be true")

	if String(resolved.get("id", "")) == "dark" and bool(resolved.get("gore_frame_allowed", false)):
		errors.append("dark skin must not allow gore_frame_allowed")

	if frm == "scavenged" or resolved.has("scavenged_frames"):
		var sf: Variant = resolved.get("scavenged_frames", null)
		if sf is Dictionary:
			var sf_d: Dictionary = sf as Dictionary
			if int(sf_d.get("text_column_rotation_deg", 0)) != 0:
				errors.append("scavenged_frames.text_column_rotation_deg must be 0")
			for corner: String in SCAVENGED_CORNERS:
				if not (sf_d.get(corner, null) is Dictionary):
					errors.append("scavenged_frames missing corner '%s'" % corner)
		elif resolved.has("scavenged_frames"):
			errors.append("scavenged_frames must be an object")

	var font_path: String = String(resolved.get("title_font", ""))
	if font_path == "" or load_font(font_path) == null:
		errors.append("title_font missing or unreadable: '%s'" % font_path)
	for fk: String in ["body_font", "body_font_italic", "body_font_semibold", "label_font"]:
		var fp: String = String(resolved.get(fk, ""))
		if fp != "" and load_font(fp) == null:
			errors.append("%s missing or unreadable: '%s'" % [fk, fp])
	var rfp: String = String(resolved.get("rune_font", resolved.get("runic_font", "")))
	if rfp != "" and load_font(rfp) == null:
		errors.append("rune_font missing or unreadable: '%s'" % rfp)

	var spec_margin: int = int(resolved.get("margin_px", BASE_CONTENT_MARGIN_1080P))
	if spec_margin < MIN_CONTENT_MARGIN_1080P:
		errors.append("spec margin_px %d < %d px" % [spec_margin, MIN_CONTENT_MARGIN_1080P])
	var margin: int = content_margin_px(viewport_h, text_scale, spec_margin)
	if viewport_h >= 1080 and margin < MIN_CONTENT_MARGIN_1080P:
		errors.append("content_margin %d < %d px" % [margin, MIN_CONTENT_MARGIN_1080P])
	return {
		"ok": errors.is_empty(),
		"errors": errors,
		"contrast": ratio,
		"muted_contrast": muted_ratio,
		"rot_contrast": rot_ratio,
		"min_margin": margin,
	}


# ------------------------------------------------------------------------------
# Theme construction
# ------------------------------------------------------------------------------

## Builds a complete Godot Theme for skin_id scaled for viewport_h and accessibility text_scale.
## Set use_rot_ground=true (or pass skin_id="dark_rot") for blighted/rot-site override panels.
static func build_theme(
	skin_id: String = "neutral",
	text_scale: float = 1.0,
	viewport_h: int = 1080,
	json_dir: String = "",
	use_rot_ground: bool = false
) -> Theme:
	var sid: String = _norm_id(skin_id)
	var rot: bool = use_rot_ground
	if sid == "dark_rot":
		sid = "dark"
		rot = true
	var search_dir: String = json_dir if json_dir != "" else default_skin_dir()
	var cache_key := "%s|%.3f|%d|%s|%d" % [sid, text_scale, viewport_h, search_dir, 1 if rot else 0]
	if _theme_cache.has(cache_key):
		return _theme_cache[cache_key] as Theme
	var spec: Dictionary = get_skin_spec(sid, search_dir, rot)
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
	var mat_grain: String = String(resolved.get("material_grain", ""))
	var mat_opacity: float = float(resolved.get("material_noise_opacity", -1.0))
	var frm: String = String(resolved.get("frame", "double_rule"))
	var radius: int = clampi(int(resolved.get("radius", 2)), 0, MAX_RADIUS_PX)
	var scavenged: bool = bool(resolved.get("scavenged_corners", false)) or frm == "scavenged"
	var iron_rivets: bool = bool(resolved.get("iron_rivets", false))
	var is_dark: bool = relative_luminance(ground) < 0.25

	var body_px: int = body_font_size(viewport_h, text_scale)
	var dial_px: int = dialogue_font_size(viewport_h, text_scale)
	var lbl_px: int = label_font_size(viewport_h, text_scale)
	var title_px: int = title_font_size(viewport_h, text_scale)
	var spec_margin: int = int(resolved.get("margin_px", BASE_CONTENT_MARGIN_1080P))
	var margin_px: int = content_margin_px(viewport_h, text_scale, spec_margin)

	var body_reg_path: String = String(resolved.get("body_font", FONT_BODY_REGULAR))
	var body_ital_path: String = String(resolved.get("body_font_italic", FONT_BODY_ITALIC))
	var body_semi_path: String = String(resolved.get("body_font_semibold", FONT_BODY_SEMIBOLD))
	var label_font_path: String = String(resolved.get("label_font", FONT_LABEL_REGULAR))
	var title_font_path: String = String(resolved.get("title_font", FONT_TITLE_CINZEL_SEMIBOLD))
	var runic_path: String = String(resolved.get("rune_font", resolved.get("runic_font", FONT_RUNIC)))

	var body_reg: FontFile = load_font(body_reg_path)
	if body_reg == null:
		body_reg = load_font(FONT_BODY_REGULAR)
	var body_ital: FontFile = load_font(body_ital_path)
	if body_ital == null:
		body_ital = load_font(FONT_BODY_ITALIC)
	var body_semi: FontFile = load_font(body_semi_path)
	if body_semi == null:
		body_semi = load_font(FONT_BODY_SEMIBOLD)
	var label_font: FontVariation = tracked_font(label_font_path if load_font(label_font_path) != null else FONT_LABEL_REGULAR, 2)
	var title_font: FontFile = load_font(title_font_path)
	if title_font == null:
		title_font = load_font(FONT_TITLE_CINZEL_SEMIBOLD)
	if title_font == null:
		title_font = load_font(FONT_TITLE_CINZEL)

	var theme := Theme.new()
	if body_reg != null:
		theme.default_font = body_reg
	theme.default_font_size = body_px

	# Metadata for callers/tests inspecting the built Theme
	theme.set_meta("skin_id", String(resolved.get("id", "neutral")))
	theme.set_meta("display_name", String(resolved.get("display_name", String(resolved.get("id", "neutral")))))
	theme.set_meta("source", String(resolved.get("source", "builtin")))
	theme.set_meta("source_path", String(resolved.get("source_path", "")))
	theme.set_meta("register", String(resolved.get("register", "whimsical")))
	theme.set_meta("material", mat)
	theme.set_meta("material_grain", mat_grain)
	theme.set_meta("material_noise_opacity", mat_opacity)
	theme.set_meta("frame", frm)
	theme.set_meta("corner_ornament", String(resolved.get("corner_ornament", "")))
	theme.set_meta("scavenged_corners", scavenged)
	if resolved.has("scavenged_frames") and resolved["scavenged_frames"] is Dictionary:
		theme.set_meta("scavenged_frames", (resolved["scavenged_frames"] as Dictionary).duplicate(true))
	theme.set_meta("rot_ground_active", bool(resolved.get("rot_ground_active", false)))
	if bool(resolved.get("has_rot_ground", false)) and resolved.has("rot_ground_color"):
		theme.set_meta("rot_ground_color", resolved["rot_ground_color"])
	theme.set_meta("ground_color", ground)
	theme.set_meta("ink_color", ink)
	theme.set_meta("muted_ink_color", muted_ink)
	theme.set_meta("accent_color", accent)
	theme.set_meta("metal_color", metal)
	theme.set_meta("body_contrast", contrast_ratio(ink, ground))
	theme.set_meta("content_margin", margin_px)
	theme.set_meta("spec_margin_px", spec_margin)
	theme.set_meta("radius", radius)
	theme.set_meta("upright_text", bool(resolved.get("upright_text", true)))
	var skin_id_n: String = _norm_id(String(resolved.get("id", "neutral")))
	theme.set_meta("style_group", style_group(skin_id_n))
	theme.set_meta("group_frame", group_frame(skin_id_n))
	if art_skins_enabled:
		_apply_art_skin(theme, resolved, skin_id_n, text_scale, viewport_h)
		return theme

	# 1. Framed PanelContainer & Panel (9-slice procedural texture + handmade border)
	var panel_sb: StyleBoxTexture = Materials.build_panel_stylebox(
		ground, ink, accent, metal, mat, frm, margin_px, scavenged, iron_rivets, mat_opacity, mat_grain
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
	var runic_var: FontVariation = tracked_font(runic_path if load_font(runic_path) != null else FONT_RUNIC, 4)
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


## The texture-art build of a culture skin: same type variations as before, drawn from checked-in art.
static func _apply_art_skin(theme: Theme, resolved: Dictionary, skin_id: String, text_scale: float, viewport_h: int) -> void:
	var ground: Color = resolved["ground_color"]
	var ink: Color = resolved["ink_color"]
	var muted_ink: Color = resolved["muted_ink_color"]
	var label_ink: Color = resolved["label_ink_color"]
	var accent: Color = resolved["accent_color"]
	var metal: Color = resolved["metal_color"]
	var mat: String = String(resolved.get("material", "vellum"))
	var is_dark: bool = relative_luminance(ground) < 0.25
	var group: String = style_group(skin_id)
	var frame: String = group_frame(skin_id)
	var body_px: int = body_font_size(viewport_h, text_scale)
	var dial_px: int = dialogue_font_size(viewport_h, text_scale)
	var lbl_px: int = label_font_size(viewport_h, text_scale)
	var title_px: int = title_font_size(viewport_h, text_scale)
	var spec_margin: int = int(resolved.get("margin_px", BASE_CONTENT_MARGIN_1080P))
	var margin_px: int = content_margin_px(viewport_h, text_scale, spec_margin)

	var body_reg: FontFile = load_font(String(resolved.get("body_font", FONT_BODY_REGULAR)))
	if body_reg == null:
		body_reg = load_font(FONT_BODY_REGULAR)
	var body_ital: FontFile = load_font(String(resolved.get("body_font_italic", FONT_BODY_ITALIC)))
	if body_ital == null:
		body_ital = load_font(FONT_BODY_ITALIC)
	var body_semi: FontFile = load_font(String(resolved.get("body_font_semibold", FONT_BODY_SEMIBOLD)))
	if body_semi == null:
		body_semi = load_font(FONT_BODY_SEMIBOLD)
	var label_font_path: String = String(resolved.get("label_font", FONT_LABEL_REGULAR))
	var label_font: FontVariation = tracked_font(label_font_path if load_font(label_font_path) != null else FONT_LABEL_REGULAR, 1)
	var title_font: FontFile = load_font(String(resolved.get("title_font", FONT_TITLE_CINZEL_SEMIBOLD)))
	if title_font == null:
		title_font = load_font(FONT_TITLE_CINZEL_SEMIBOLD)
	var runic_path: String = String(resolved.get("rune_font", resolved.get("runic_font", FONT_RUNIC)))

	# The goblin's stolen corners: the order is fixed per screen kind, so one ledger always looks the same.
	var scav_seed := -1
	if group == "goblin":
		scav_seed = absi(hash(String(resolved.get("screen_kind", skin_id)))) % 4
	var panel_sb: StyleBox = Materials.build_art_panel_stylebox(ground, metal, mat, frame, margin_px, scav_seed)
	theme.set_stylebox("panel", "PanelContainer", panel_sb)
	theme.set_stylebox("panel", "Panel", panel_sb)
	theme.set_stylebox("panel", "PopupPanel", panel_sb)
	var recess_sb: StyleBox = Materials.build_art_recess_stylebox(metal)
	for v: String in ["InnerRecessPanel", "CardPanel", "LeafPanel"]:
		theme.set_type_variation(v, "PanelContainer")
		theme.set_stylebox("panel", v, recess_sb)

	if body_reg != null:
		theme.default_font = body_reg
		theme.set_font("font", "Label", body_reg)
	theme.set_font_size("font_size", "Label", body_px)
	theme.set_color("font_color", "Label", ink)
	theme.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	for pair: Array in [["TitleLabel", title_px], ["HeadingLabel", maxi(20, int(round(float(title_px) * 0.66)))]]:
		theme.set_type_variation(String(pair[0]), "Label")
		if title_font != null:
			theme.set_font("font", String(pair[0]), title_font)
		theme.set_font_size("font_size", String(pair[0]), int(pair[1]))
		theme.set_color("font_color", String(pair[0]), ink)
	theme.set_type_variation("SubtitleLabel", "Label")
	if body_ital != null:
		theme.set_font("font", "SubtitleLabel", body_ital)
	theme.set_font_size("font_size", "SubtitleLabel", maxi(16, body_px - 2))
	theme.set_color("font_color", "SubtitleLabel", muted_ink)
	theme.set_type_variation("SectionLabel", "Label")
	theme.set_font("font", "SectionLabel", label_font)
	theme.set_font_size("font_size", "SectionLabel", lbl_px)
	theme.set_color("font_color", "SectionLabel", label_ink)
	var runic_var: FontVariation = tracked_font(runic_path if load_font(runic_path) != null else FONT_RUNIC, 4)
	theme.set_type_variation("RunicBandLabel", "Label")
	theme.set_font("font", "RunicBandLabel", runic_var)
	theme.set_font_size("font_size", "RunicBandLabel", maxi(14, body_px - 1))
	theme.set_color("font_color", "RunicBandLabel", label_ink)

	if body_reg != null:
		theme.set_font("normal_font", "RichTextLabel", body_reg)
	if body_ital != null:
		theme.set_font("italics_font", "RichTextLabel", body_ital)
	if body_semi != null:
		theme.set_font("bold_font", "RichTextLabel", body_semi)
		theme.set_font("bold_italics_font", "RichTextLabel", body_ital if body_ital != null else body_semi)
	for k: String in ["normal_font_size", "italics_font_size", "bold_font_size", "bold_italics_font_size"]:
		theme.set_font_size(k, "RichTextLabel", dial_px)
	theme.set_color("default_color", "RichTextLabel", ink)

	# Buttons: a plaque cut from the panel's own ground with the culture's metal rim.
	var btn_px: int = clampi(int(round(float(lbl_px) * 1.3)), 16, 28)
	var btn_ink: Color = _ensure_contrast(ink, Materials.art_button_fill(ground, accent, metal, false), _best_contrast_ink(ground), MIN_WCAG_BODY_CONTRAST)
	var prim_ink: Color = _best_contrast_ink(accent)
	for v: String in ["Button", "PrimaryButton", "OptionButton"]:
		var primary := v == "PrimaryButton"
		if v != "Button":
			theme.set_type_variation(v, "Button") if v == "PrimaryButton" else null
		theme.set_font("font", v, label_font)
		theme.set_font_size("font_size", v, btn_px)
		var c: Color = prim_ink if primary else btn_ink
		for ck: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
			theme.set_color(ck, v, c)
		theme.set_color("font_disabled_color", v, Color(c.r, c.g, c.b, 0.55))
		for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
			theme.set_stylebox(st, v, Materials.build_art_button_stylebox(ground, accent, metal, st, primary))
	theme.set_type_variation("FlatChoiceButton", "Button")
	if title_font != null:
		theme.set_font("font", "FlatChoiceButton", title_font)
	theme.set_font_size("font_size", "FlatChoiceButton", maxi(17, body_px))
	theme.set_color("font_color", "FlatChoiceButton", ink)
	for ck: String in ["font_hover_color", "font_focus_color", "font_pressed_color"]:
		theme.set_color(ck, "FlatChoiceButton", label_ink)
	for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
		theme.set_stylebox(st, "FlatChoiceButton", Materials.build_choice_stylebox(accent, metal, st))
	for v: String in ["TabButton", "TabButtonActive"]:
		var active := v == "TabButtonActive"
		theme.set_type_variation(v, "Button")
		theme.set_font("font", v, label_font)
		theme.set_font_size("font_size", v, maxi(13, lbl_px))
		for ck: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color"]:
			theme.set_color(ck, v, ink if active else muted_ink)
		for st: String in ["normal", "hover", "focus", "pressed", "disabled"]:
			theme.set_stylebox(st, v, Materials.build_art_tab_stylebox(ground, metal, active or st == "pressed", st == "hover" or st == "focus"))

	if body_reg != null:
		theme.set_font("font", "LineEdit", body_reg)
	theme.set_font_size("font_size", "LineEdit", maxi(16, body_px - 1))
	theme.set_color("font_color", "LineEdit", ink)
	theme.set_stylebox("normal", "LineEdit", recess_sb)
	theme.set_stylebox("focus", "LineEdit", recess_sb)
	theme.set_stylebox("separator", "HSeparator", Materials.build_separator_stylebox(metal))
	theme.set_constant("separation", "HSeparator", 12)
	theme.set_stylebox("background", "ProgressBar", Materials.build_art_bar_stylebox(metal, false))
	theme.set_stylebox("fill", "ProgressBar", Materials.build_art_bar_stylebox(metal.lightened(0.15), true))
	theme.set_color("font_color", "ProgressBar", ink)
	if is_dark:
		theme.set_color("font_outline_color", "ProgressBar", Color(0, 0, 0, 0.8))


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


static func _default_grain_for_material(mat_kind: String) -> String:
	match mat_kind:
		"vellum", "weave", "ledger":
			return "fibre"
		"plank":
			return "grain"
		"stone":
			return "stone"
		"slate":
			return "chalk"
		_:
			return "mottle"


static func _merge_material(target: Dictionary, mat_val: Variant) -> void:
	if mat_val is Dictionary:
		var md: Dictionary = mat_val as Dictionary
		var kind: String = String(md.get("kind", "vellum")).strip_edges().to_lower()
		var grain: String = String(md.get("grain", _default_grain_for_material(kind))).strip_edges().to_lower()
		var op: float = float(md.get("noise_opacity", 0.12))
		target["material"] = kind
		target["material_kind"] = kind
		target["material_grain"] = grain
		target["material_noise_opacity"] = op
		target["material_spec"] = {"kind": kind, "grain": grain, "noise_opacity": op}
	elif mat_val is String:
		var kind_s: String = String(mat_val).strip_edges().to_lower()
		var grain_s: String = _default_grain_for_material(kind_s)
		var op_s: float = float(target.get("material_noise_opacity", 0.12))
		target["material"] = kind_s
		target["material_kind"] = kind_s
		target["material_grain"] = grain_s
		target["material_noise_opacity"] = op_s
		target["material_spec"] = {"kind": kind_s, "grain": grain_s, "noise_opacity": op_s}


static func _merge_json_into_spec(base: Dictionary, raw: Dictionary) -> void:
	for k: String in [
		"format",
		"schema_version",
		"display_name",
		"scope",
		"register",
		"corner_ornament",
		"radius",
		"margin_px",
		"upright_text",
		"gore_frame_allowed",
		"motif_note",
		"scavenged_corners",
		"iron_rivets",
	]:
		if raw.has(k):
			base[k] = raw[k]

	# Material: supports JOB-036 structured {kind, grain, noise_opacity} AND UI_STYLE.md §8 string
	if raw.has("material"):
		if raw["material"] is String:
			base.erase("material_grain")
		_merge_material(base, raw["material"])

	# Frame: accept both JOB-036 ("frame_kind") and UI_STYLE.md §8 ("frame")
	if raw.has("frame_kind"):
		var fk: String = String(raw["frame_kind"]).strip_edges().to_lower()
		base["frame"] = fk
		base["frame_kind"] = fk
		if fk == "scavenged":
			base["scavenged_corners"] = true
	elif raw.has("frame"):
		var fs: String = String(raw["frame"]).strip_edges().to_lower()
		base["frame"] = fs
		base["frame_kind"] = fs
		if fs == "scavenged":
			base["scavenged_corners"] = true

	# Scavenged corner metadata (goblin_warren.json)
	if raw.has("scavenged_frames") and raw["scavenged_frames"] is Dictionary:
		base["scavenged_frames"] = (raw["scavenged_frames"] as Dictionary).duplicate(true)
		base["scavenged_corners"] = true

	# Cold-iron rivets heuristic from JOB-036 corner_ornament
	if not raw.has("iron_rivets"):
		var orn: String = String(base.get("corner_ornament", "")).strip_edges().to_lower()
		base["iron_rivets"] = (orn == "iron_clamp") or (String(base.get("id", "")) == "dark")

	# Fonts: display_font / title_font, body_font*, label_font, rune_font / runic_font
	if raw.has("display_font"):
		var df: String = _norm_font_path(String(raw["display_font"]))
		base["title_font"] = df
		base["display_font"] = df
	elif raw.has("title_font"):
		var tf: String = _norm_font_path(String(raw["title_font"]))
		base["title_font"] = tf
		base["display_font"] = tf
	for fk: String in ["body_font", "body_font_italic", "body_font_semibold", "label_font"]:
		if raw.has(fk):
			base[fk] = _norm_font_path(String(raw[fk]))
	if raw.has("rune_font"):
		var rf: String = _norm_font_path(String(raw["rune_font"]))
		base["rune_font"] = rf
		base["runic_font"] = rf
	elif raw.has("runic_font"):
		var rf2: String = _norm_font_path(String(raw["runic_font"]))
		base["rune_font"] = rf2
		base["runic_font"] = rf2

	var hex_map: Dictionary = {}
	if raw.get("resolved", null) is Dictionary:
		hex_map = raw["resolved"] as Dictionary
	elif raw.get("hex", null) is Dictionary:
		hex_map = raw["hex"] as Dictionary

	# Primary color slots: support {group, shade_index/shade/index, hex}, raw group string, hex string, or *_hex
	for ck: String in ["ground", "ink", "accent", "metal"]:
		if raw.has(ck):
			base[ck] = raw[ck]
			if raw[ck] is Dictionary:
				var cd: Dictionary = raw[ck] as Dictionary
				if cd.has("hex") and String(cd["hex"]).begins_with("#"):
					base[ck + "_hex"] = String(cd["hex"]).to_lower()
				else:
					base.erase(ck + "_hex")
			elif not raw.has(ck + "_hex") and not hex_map.has(ck):
				base.erase(ck + "_hex")
		if raw.has(ck + "_hex"):
			base[ck + "_hex"] = String(raw[ck + "_hex"]).to_lower()
		elif hex_map.has(ck):
			base[ck + "_hex"] = String(hex_map[ck]).to_lower()

	# JOB-036 ink_muted (structured color object or string) and legacy muted_ink_hex
	if raw.has("ink_muted"):
		base["ink_muted"] = raw["ink_muted"]
		if raw["ink_muted"] is Dictionary and (raw["ink_muted"] as Dictionary).has("hex"):
			var mh: String = String((raw["ink_muted"] as Dictionary)["hex"]).to_lower()
			base["muted_ink_hex"] = mh
			base["ink_muted_hex"] = mh
		else:
			base.erase("muted_ink_hex")
			base.erase("ink_muted_hex")
	elif raw.has("muted_ink_hex"):
		var mh2: String = String(raw["muted_ink_hex"]).to_lower()
		base["muted_ink_hex"] = mh2
		base["ink_muted_hex"] = mh2
		base.erase("ink_muted")
	elif raw.has("ground") or raw.has("ground_hex") or raw.has("ink") or raw.has("ink_hex"):
		base.erase("muted_ink_hex")
		base.erase("ink_muted_hex")
		base.erase("ink_muted")

	# JOB-036 dark.rot_ground (structured color object or string)
	if raw.has("rot_ground"):
		base["rot_ground"] = raw["rot_ground"]
		base["has_rot_ground"] = true
		if raw["rot_ground"] is Dictionary and (raw["rot_ground"] as Dictionary).has("hex"):
			base["rot_ground_hex"] = String((raw["rot_ground"] as Dictionary)["hex"]).to_lower()
		else:
			base.erase("rot_ground_hex")
	elif raw.has("rot_ground_hex"):
		base["rot_ground_hex"] = String(raw["rot_ground_hex"]).to_lower()
		base["has_rot_ground"] = true

	# Optional label_ink_hex override (otherwise derived cleanly from accent/ground contrast)
	if raw.has("label_ink_hex"):
		base["label_ink_hex"] = String(raw["label_ink_hex"]).to_lower()
	elif raw.has("ground") or raw.has("ground_hex") or raw.has("ink") or raw.has("ink_hex") or raw.has("accent") or raw.has("accent_hex"):
		base.erase("label_ink_hex")


static func _resolve_spec_colors(spec: Dictionary) -> Dictionary:
	# Normalize structured JOB-036 fields defensively even if caller passes a raw JSON Dictionary directly
	if spec.has("material") and (spec["material"] is Dictionary or not spec.has("material_grain")):
		_merge_material(spec, spec["material"])
	if spec.has("frame_kind") and not spec.has("frame"):
		spec["frame"] = String(spec["frame_kind"]).strip_edges().to_lower()
	if String(spec.get("frame", "")) == "scavenged" or spec.has("scavenged_frames"):
		spec["scavenged_corners"] = true
	if spec.has("display_font") and not spec.has("title_font"):
		spec["title_font"] = _norm_font_path(String(spec["display_font"]))
	if spec.has("rune_font") and not spec.has("runic_font"):
		spec["runic_font"] = _norm_font_path(String(spec["rune_font"]))
	if not spec.has("upright_text"):
		spec["upright_text"] = true

	var ground_col: Color = _pick_color(spec, "ground", "#16110c")
	var ink_col: Color = _pick_color(spec, "ink", "#ede6d6")
	var accent_col: Color = _pick_color(spec, "accent", "#7a2a22")
	var metal_col: Color = _pick_color(spec, "metal", "#9e7a47")

	var has_rot: bool = spec.has("rot_ground") or spec.has("rot_ground_hex") or spec.has("rot_ground_color")
	if has_rot:
		var rot_col: Color
		if spec.has("rot_ground_color") and spec["rot_ground_color"] is Color and not spec.has("rot_ground_hex") and not spec.has("rot_ground"):
			rot_col = spec["rot_ground_color"] as Color
		else:
			rot_col = _pick_color(spec, "rot_ground", "#2a1430")
		spec["rot_ground_color"] = rot_col
		spec["rot_ground_hex"] = "#" + rot_col.to_html(false).to_lower()
		spec["has_rot_ground"] = true
		if bool(spec.get("use_rot_ground", false)):
			ground_col = rot_col
			spec["rot_ground_active"] = true
		else:
			spec["rot_ground_active"] = false
	else:
		spec["has_rot_ground"] = false
		spec["rot_ground_active"] = false

	var muted_col: Color
	if spec.has("ink_muted"):
		muted_col = _pick_color(spec, "ink_muted", "#c4b69e")
	elif spec.has("muted_ink_hex") and String(spec["muted_ink_hex"]).begins_with("#"):
		muted_col = Color.html(String(spec["muted_ink_hex"]))
	else:
		muted_col = _ensure_contrast(ink_col.lerp(ground_col, 0.22), ground_col, ink_col, MIN_WCAG_BODY_CONTRAST)

	var label_col: Color
	if spec.has("label_ink_hex") and String(spec["label_ink_hex"]).begins_with("#"):
		label_col = Color.html(String(spec["label_ink_hex"]))
	else:
		label_col = _ensure_contrast(accent_col, ground_col, ink_col, MIN_WCAG_BODY_CONTRAST)

	spec["ground_color"] = ground_col
	spec["ink_color"] = ink_col
	spec["muted_ink_color"] = muted_col
	spec["ink_muted_color"] = muted_col
	spec["label_ink_color"] = label_col
	spec["accent_color"] = accent_col
	spec["metal_color"] = metal_col
	spec["ground_hex"] = "#" + ground_col.to_html(false).to_lower()
	spec["ink_hex"] = "#" + ink_col.to_html(false).to_lower()
	spec["muted_ink_hex"] = "#" + muted_col.to_html(false).to_lower()
	spec["ink_muted_hex"] = "#" + muted_col.to_html(false).to_lower()
	spec["accent_hex"] = "#" + accent_col.to_html(false).to_lower()
	spec["metal_hex"] = "#" + metal_col.to_html(false).to_lower()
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
