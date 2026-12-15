class_name UiMaterials
extends RefCounted
## Deterministic procedural UI surface materials and handmade 9-slice frames for RealmGDX.
## Implements docs/UI_STYLE.md §1, §3, §6 and §8 using pure GDScript Image synthesis:
##   - 8 low-opacity surface materials: vellum, leather, plank, slate, plaster, weave, stone, ledger
##   - 5 surface grains: grain, fibre, mottle, stone, chalk (scaled by material.noise_opacity)
##   - 6 handmade frame styles: double_rule, knotwork, meander, stitched, stepped, scavenged
##   - Scavenged mismatched corners mode for Goblin warren (upright, >= 26 px text clearance)
##
## Strictly deterministic (integer hash noise only; zero randf/randi) and MULTIPLAYER_READY
## (stateless/cached pure resource factory, zero player singletons).

const TEX_SIZE := 160       # 32 corner + 96 tileable center + 32 corner
const SLICE_MARGIN := 32    # 9-slice margin; center span = 96 (divisible by 32, 24, 16, 12, 8)
const CENTER_SPAN := 96

const MATERIALS: PackedStringArray = [
	"vellum", "leather", "plank", "slate", "plaster", "weave", "stone", "ledger"
]
const GRAINS: PackedStringArray = [
	"grain", "fibre", "mottle", "stone", "chalk"
]
const FRAMES: PackedStringArray = [
	"double_rule", "knotwork", "meander", "stitched", "stepped", "scavenged"
]

## Texture-art skins (game/ui/textures/culture + detail): the frame art each legacy frame name maps to.
const _Art := preload("res://ui/kit/ui_art.gd")
const ART_FRAMES: PackedStringArray = ["double_rule", "knotwork", "meander", "stitched", "iron"]
const ART_FRAME_FOR := {
	"double_rule": "double_rule", "knotwork": "knotwork", "meander": "meander", "stitched": "stitched",
	"stepped": "meander", "scavenged": "double_rule", "iron": "iron",
}
## The four frames a goblin screen steals a corner from, and the metal each was made of.
const SCAVENGED_SOURCES: Array[Dictionary] = [
	{"frame": "meander", "metal": "#c9a24a"},      # imperial gilt
	{"frame": "knotwork", "metal": "#8f9aa6"},     # fjord steel
	{"frame": "double_rule", "metal": "#a8763a"},  # hearthfolk brass
	{"frame": "stitched", "metal": "#6f8a54"},     # verdigris from the hedge
]

static var _panel_tex_cache: Dictionary = {}  # key -> ImageTexture
static var _panel_img_cache: Dictionary = {}  # key -> Image


static func clear_cache() -> void:
	_panel_tex_cache.clear()
	_panel_img_cache.clear()


## Pure deterministic 2D integer hash in [0.0, 1.0]. Never calls randf/randi.
static func _hash2i(x: int, y: int, seed_val: int) -> float:
	var h: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	h = h ^ (h >> 16)
	return float(h & 0xffff) / 65535.0


## Periodic value noise wrapped cleanly on [0, period) so center tiles seamlessly.
static func _periodic_value_noise(x: int, y: int, cell: int, period_cells: int, seed_val: int) -> float:
	var gx: int = int(floor(float(x) / float(cell)))
	var gy: int = int(floor(float(y) / float(cell)))
	var fx: float = float(x - gx * cell) / float(cell)
	var fy: float = float(y - gy * cell) / float(cell)
	var u: float = fx * fx * (3.0 - 2.0 * fx)
	var v: float = fy * fy * (3.0 - 2.0 * fy)
	var x0: int = ((gx % period_cells) + period_cells) % period_cells
	var y0: int = ((gy % period_cells) + period_cells) % period_cells
	var x1: int = (x0 + 1) % period_cells
	var y1: int = (y0 + 1) % period_cells
	var n00: float = _hash2i(x0, y0, seed_val)
	var n10: float = _hash2i(x1, y0, seed_val)
	var n01: float = _hash2i(x0, y1, seed_val)
	var n11: float = _hash2i(x1, y1, seed_val)
	var nx0: float = lerpf(n00, n10, u)
	var nx1: float = lerpf(n01, n11, u)
	return lerpf(nx0, nx1, v)


static func _material_seed(material_name: String) -> int:
	var s: int = 17
	for i in material_name.length():
		s = ((s * 31) + material_name.unicode_at(i)) & 0x7fffffff
	return s


static func _cache_key(
	ground: Color,
	ink: Color,
	accent: Color,
	metal: Color,
	material_name: String,
	frame_name: String,
	scavenged: bool,
	iron_rivets: bool,
	noise_opacity: float = -1.0,
	grain_kind: String = ""
) -> String:
	return "%s|%s|%s|%s|%s|%s|%d|%d|%.3f|%s" % [
		ground.to_html(false),
		ink.to_html(false),
		accent.to_html(false),
		metal.to_html(false),
		material_name,
		frame_name,
		1 if scavenged else 0,
		1 if iron_rivets else 0,
		noise_opacity,
		grain_kind,
	]


## Returns the deterministic Image backing a skinned panel (cached by resolved parameters).
static func get_panel_image(
	ground: Color,
	ink: Color,
	accent: Color,
	metal: Color,
	material_name: String,
	frame_name: String,
	scavenged: bool = false,
	iron_rivets: bool = false,
	noise_opacity: float = -1.0,
	grain_kind: String = ""
) -> Image:
	var mat: String = material_name if material_name in MATERIALS else "vellum"
	var frm: String = frame_name if frame_name in FRAMES else "double_rule"
	var eff_scavenged: bool = scavenged or frm == "scavenged"
	var op: float = clampf(noise_opacity, 0.0, 0.25) if noise_opacity >= 0.0 else -1.0
	var gr: String = grain_kind if grain_kind in GRAINS else ""
	var key: String = _cache_key(ground, ink, accent, metal, mat, frm, eff_scavenged, iron_rivets, op, gr)
	if _panel_img_cache.has(key):
		return _panel_img_cache[key] as Image
	var img: Image = _synthesize_panel_image(ground, ink, accent, metal, mat, frm, eff_scavenged, iron_rivets, op, gr)
	_panel_img_cache[key] = img
	return img


## Returns the deterministic ImageTexture backing a skinned panel.
static func get_panel_texture(
	ground: Color,
	ink: Color,
	accent: Color,
	metal: Color,
	material_name: String,
	frame_name: String,
	scavenged: bool = false,
	iron_rivets: bool = false,
	noise_opacity: float = -1.0,
	grain_kind: String = ""
) -> ImageTexture:
	var mat: String = material_name if material_name in MATERIALS else "vellum"
	var frm: String = frame_name if frame_name in FRAMES else "double_rule"
	var eff_scavenged: bool = scavenged or frm == "scavenged"
	var op: float = clampf(noise_opacity, 0.0, 0.25) if noise_opacity >= 0.0 else -1.0
	var gr: String = grain_kind if grain_kind in GRAINS else ""
	var key: String = _cache_key(ground, ink, accent, metal, mat, frm, eff_scavenged, iron_rivets, op, gr)
	if _panel_tex_cache.has(key):
		return _panel_tex_cache[key] as ImageTexture
	var img: Image = get_panel_image(ground, ink, accent, metal, mat, frm, eff_scavenged, iron_rivets, op, gr)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_panel_tex_cache[key] = tex
	return tex


## Deterministic SHA-256 hex digest of the synthesized panel bytes (for determinism verification).
static func panel_image_hash(
	ground: Color,
	ink: Color,
	accent: Color,
	metal: Color,
	material_name: String,
	frame_name: String,
	scavenged: bool = false,
	iron_rivets: bool = false,
	noise_opacity: float = -1.0,
	grain_kind: String = ""
) -> String:
	var img: Image = get_panel_image(ground, ink, accent, metal, material_name, frame_name, scavenged, iron_rivets, noise_opacity, grain_kind)
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA256)
	ctx.update(img.get_data())
	return ctx.finish().hex_encode()


## Builds a 9-slice StyleBoxTexture for a main UI panel.
static func build_panel_stylebox(
	ground: Color,
	ink: Color,
	accent: Color,
	metal: Color,
	material_name: String,
	frame_name: String,
	content_margin: int = 36,
	scavenged: bool = false,
	iron_rivets: bool = false,
	noise_opacity: float = -1.0,
	grain_kind: String = ""
) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = get_panel_texture(ground, ink, accent, metal, material_name, frame_name, scavenged, iron_rivets, noise_opacity, grain_kind)
	sb.texture_margin_left = SLICE_MARGIN
	sb.texture_margin_right = SLICE_MARGIN
	sb.texture_margin_top = SLICE_MARGIN
	sb.texture_margin_bottom = SLICE_MARGIN
	var stretch_mode := (
		StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
		if frame_name == "double_rule"
		else StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	)
	sb.axis_stretch_horizontal = stretch_mode
	sb.axis_stretch_vertical = stretch_mode
	var cm: int = maxi(26, content_margin)
	sb.content_margin_left = cm
	sb.content_margin_right = cm
	sb.content_margin_top = cm
	sb.content_margin_bottom = cm
	return sb


## Recessed inner card / slot container (e.g. inventory slots, stat inset boxes, dropdowns).
static func build_recess_stylebox(ground: Color, metal: Color, is_dark: bool, radius: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	if is_dark:
		sb.bg_color = ground.darkened(0.28)
		sb.border_color = Color(metal.r, metal.g, metal.b, 0.42)
	else:
		sb.bg_color = ground.darkened(0.08)
		sb.border_color = Color(metal.r, metal.g, metal.b, 0.55)
	sb.bg_color.a = 0.92
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(clampi(radius, 0, 6))
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb


## Styled button (primary accent wax/gilt button OR secondary outlined button).
static func build_button_stylebox(
	ground: Color,
	accent: Color,
	metal: Color,
	is_dark: bool,
	state: String,
	primary: bool = false,
	radius: int = 2
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	var r: int = clampi(radius, 0, 6)
	sb.set_corner_radius_all(r)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 9
	sb.content_margin_bottom = 9
	if primary:
		var accent_luma: float = 0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b
		var base_bg: Color
		var border_col: Color
		if is_dark and accent_luma > 0.60:
			# Solemn dark-register panels with pale/coldlamp accents keep a dark stone fill rimmed by accent.
			base_bg = ground.lerp(accent, 0.22)
			if state == "hover" or state == "focus":
				base_bg = ground.lerp(accent, 0.32)
			elif state == "pressed":
				base_bg = ground.lerp(accent, 0.14)
			elif state == "disabled":
				base_bg = ground.lerp(accent, 0.12)
				base_bg.a = 0.65
			border_col = accent if (state == "hover" or state == "focus") else Color(accent.r, accent.g, accent.b, 0.72)
		else:
			base_bg = accent.darkened(0.14)
			if state == "hover" or state == "focus":
				base_bg = accent.lightened(0.08)
			elif state == "pressed":
				base_bg = accent.darkened(0.26)
			elif state == "disabled":
				base_bg = accent.darkened(0.35)
				base_bg.a = 0.65
			border_col = metal.lightened(0.15) if state == "hover" else metal
		sb.bg_color = base_bg
		sb.border_color = border_col
		sb.set_border_width_all(1)
		sb.border_width_bottom = 2 if state != "pressed" else 1
	else:
		var bg: Color = ground.lightened(0.08) if is_dark else ground.darkened(0.06)
		if state == "hover" or state == "focus":
			bg = ground.lightened(0.16) if is_dark else ground.darkened(0.12)
		elif state == "pressed":
			bg = ground.darkened(0.12) if is_dark else ground.darkened(0.18)
		elif state == "disabled":
			bg.a = 0.45
		sb.bg_color = bg
		sb.border_color = metal if (state == "hover" or state == "focus") else Color(metal.r, metal.g, metal.b, 0.65)
		sb.set_border_width_all(1)
	return sb


## Flat choice button with crisp underline rule (dialogue topic rows, menu list items).
static func build_choice_stylebox(accent: Color, metal: Color, state: String) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(metal.r, metal.g, metal.b, 0.12 if state == "hover" else (0.18 if state == "pressed" else 0.0))
	sb.border_width_left = 0
	sb.border_width_right = 0
	sb.border_width_top = 0
	sb.border_width_bottom = 1
	if state == "hover" or state == "focus":
		sb.border_color = accent
	elif state == "pressed":
		sb.border_color = metal
	else:
		sb.border_color = Color(metal.r, metal.g, metal.b, 0.36)
	sb.content_margin_left = 6
	sb.content_margin_right = 8
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


## Fine hairline divider rule (HSeparator).
static func build_separator_stylebox(metal: Color) -> StyleBoxLine:
	var sb := StyleBoxLine.new()
	sb.color = Color(metal.r, metal.g, metal.b, 0.72)
	sb.thickness = 1
	sb.grow_begin = 0.0
	sb.grow_end = 0.0
	return sb


## Progress bar / storehouse stock bar background & fill.
static func build_progress_bg_stylebox(ground: Color, metal: Color, is_dark: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = ground.darkened(0.35) if is_dark else ground.darkened(0.14)
	sb.border_color = Color(metal.r, metal.g, metal.b, 0.55)
	sb.set_border_width_all(1)
	return sb


static func build_progress_fill_stylebox(metal: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = metal
	return sb


# ------------------------------------------------------------------------------
# Internal image synthesis
# ------------------------------------------------------------------------------

static func _synthesize_panel_image(
	ground: Color,
	ink: Color,
	accent: Color,
	metal: Color,
	mat: String,
	frm: String,
	scavenged: bool,
	iron_rivets: bool,
	noise_opacity: float = -1.0,
	grain_kind: String = ""
) -> Image:
	var w: int = TEX_SIZE
	var h: int = TEX_SIZE
	var buf := PackedByteArray()
	buf.resize(w * h * 4)

	var seed_val: int = _material_seed(mat + "|" + grain_kind)
	var is_dark: bool = (0.2126 * ground.r + 0.7152 * ground.g + 0.0722 * ground.b) < 0.25

	# Precompute a 96x96 tileable material offset field (periodic in X and Y!).
	# Offsets are low-opacity subtle shifts so body text contrast never degrades.
	var tile_r := PackedFloat32Array()
	var tile_g := PackedFloat32Array()
	var tile_b := PackedFloat32Array()
	tile_r.resize(CENTER_SPAN * CENTER_SPAN)
	tile_g.resize(CENTER_SPAN * CENTER_SPAN)
	tile_b.resize(CENTER_SPAN * CENTER_SPAN)

	for ty in CENTER_SPAN:
		for tx in CENTER_SPAN:
			var c: Color = _sample_material_pixel(ground, ink, accent, mat, tx, ty, seed_val, is_dark, noise_opacity, grain_kind)
			var tidx: int = ty * CENTER_SPAN + tx
			tile_r[tidx] = c.r
			tile_g[tidx] = c.g
			tile_b[tidx] = c.b

	# Fill full 160x160 image from tileable field + smooth edge vignette confined strictly to margin [0..SLICE_MARGIN).
	for y in h:
		var ty: int = ((y - SLICE_MARGIN) % CENTER_SPAN + CENTER_SPAN) % CENTER_SPAN
		var dy_edge: int = mini(y, h - 1 - y)
		for x in w:
			var tx: int = ((x - SLICE_MARGIN) % CENTER_SPAN + CENTER_SPAN) % CENTER_SPAN
			var dx_edge: int = mini(x, w - 1 - x)
			var d: int = mini(dx_edge, dy_edge)
			var tidx: int = ty * CENTER_SPAN + tx
			var cr: float = tile_r[tidx]
			var cg: float = tile_g[tidx]
			var cb: float = tile_b[tidx]

			# Gentle perimeter vignette strictly inside the 9-slice margin so center stays calm.
			if d < SLICE_MARGIN:
				var t: float = 1.0 - float(d) / float(SLICE_MARGIN)
				var vig: float = t * t * (0.09 if not is_dark else 0.14)
				cr = maxf(0.0, cr * (1.0 - vig))
				cg = maxf(0.0, cg * (1.0 - vig))
				cb = maxf(0.0, cb * (1.0 - vig))

			# Outer rim bevel (0..1 px)
			if d == 0:
				cr *= 0.45
				cg *= 0.45
				cb *= 0.45
			elif d == 1:
				var rim_mix: float = 0.18 if is_dark else 0.14
				cr = lerpf(cr, metal.r, rim_mix)
				cg = lerpf(cg, metal.g, rim_mix)
				cb = lerpf(cb, metal.b, rim_mix)

			var bidx: int = (y * w + x) * 4
			buf[bidx] = clampi(int(round(cr * 255.0)), 0, 255)
			buf[bidx + 1] = clampi(int(round(cg * 255.0)), 0, 255)
			buf[bidx + 2] = clampi(int(round(cb * 255.0)), 0, 255)
			buf[bidx + 3] = 255

	# Paint handmade frame on top of perimeter margin (strictly inside d <= 22 px so text clearance >= 26 px).
	match frm:
		"double_rule":
			_draw_frame_double_rule(buf, w, h, ground, metal, iron_rivets)
		"knotwork":
			_draw_frame_knotwork(buf, w, h, ground, metal)
		"meander":
			_draw_frame_meander(buf, w, h, accent, metal)
		"stitched":
			_draw_frame_stitched(buf, w, h, ground, accent, metal, scavenged)
		"scavenged":
			_draw_frame_scavenged(buf, w, h, ground, accent, metal)
		"stepped":
			_draw_frame_stepped(buf, w, h, ground, accent, metal)

	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, buf)


static func _sample_material_pixel(
	ground: Color,
	_ink: Color,
	accent: Color,
	mat: String,
	tx: int,
	ty: int,
	seed_val: int,
	is_dark: bool,
	noise_opacity: float = -1.0,
	grain_kind: String = ""
) -> Color:
	var r: float = ground.r
	var g: float = ground.g
	var b: float = ground.b
	# Ultra-subtle, high-frequency organic micro-grain: keep coarse amplitude whisper-quiet
	# (<= 0.008) and damp dark surfaces so leather/stone panels NEVER produce a quilted grid!
	var coarse: float = _periodic_value_noise(tx, ty, 24, 4, seed_val + 11) - 0.5
	var mid: float = _periodic_value_noise(tx, ty, 8, 12, seed_val + 29) - 0.5
	var micro: float = _periodic_value_noise(tx, ty, 3, 32, seed_val + 47) - 0.5
	var fine: float = _hash2i(tx, ty, seed_val + 73) - 0.5
	var amp: float = clampf(noise_opacity / 0.12, 0.0, 2.0) if noise_opacity >= 0.0 else 1.0
	var surface_scale: float = 0.42 if is_dark else 0.72

	var dr: float = 0.0
	var dg: float = 0.0
	var db: float = 0.0
	match mat:
		"vellum":
			# Warm gallery-clean parchment fibre with whisper-subtle micro-grain
			var fibre: float = _periodic_value_noise(tx, (ty * 3) % CENTER_SPAN, 12, 8, seed_val + 53) - 0.5
			var delta: float = coarse * 0.008 + mid * 0.008 + fibre * 0.009 + fine * 0.009
			dr = delta * 1.04
			dg = delta * 0.96
			db = delta * 0.82
		"leather":
			# Refined matte leather micro-pebble (zero quilted dark/light blobs)
			var pebble: float = _periodic_value_noise(tx, ty, 4, 24, seed_val + 41) - 0.5
			var delta: float = coarse * 0.006 + pebble * 0.011 + micro * 0.008 + fine * 0.009
			dr = delta * 1.04
			dg = delta * 0.92
			db = delta * 0.78
		"plank":
			# Fine horizontal wood fibre + faint restrained plank join every 48px
			var grain: float = _periodic_value_noise(tx, (ty * 4) % CENTER_SPAN, 16, 6, seed_val + 61) - 0.5
			var delta: float = grain * 0.012 + coarse * 0.005 + fine * 0.008
			var seam: float = -0.016 if (ty % 48 == 0) else (0.007 if (ty % 48 == 1) else 0.0)
			dr = delta + seam
			dg = delta * 0.92 + seam
			db = delta * 0.80 + seam
		"slate":
			# Quiet matte mineral chalkboard with micro-speckle
			var dust: float = maxf(0.0, mid + 0.10) * 0.012
			var delta: float = micro * 0.009 + fine * 0.010 + dust
			dr = delta
			dg = delta * 1.02
			db = delta * 1.04
		"plaster":
			# Calm troweled limewash, quietest texture for Regal clarity
			var delta: float = coarse * 0.005 + mid * 0.007 + fine * 0.007
			dr = delta
			dg = delta * 0.98
			db = delta * 0.94
		"weave":
			# Fine warp/weft linen threads (3px pitch divides 96 cleanly)
			var warp: float = 0.007 if (tx % 3 == 0) else -0.003
			var weft: float = -0.006 if (ty % 3 == 0) else 0.003
			var delta: float = coarse * 0.005 + (warp + weft) * (0.75 if is_dark else 0.65) + fine * 0.006
			dr = delta
			dg = delta
			db = delta
		"stone":
			# Dressed mineral micro-grain (cool, quiet, low-saturation)
			var pit: float = _periodic_value_noise(tx, ty, 4, 24, seed_val + 89) - 0.5
			var delta: float = coarse * 0.006 + mid * 0.008 + pit * 0.010 + fine * 0.009
			dr = delta
			dg = delta * 1.01
			db = delta * 1.03
		"ledger":
			# Fine paper fibre + crisp restrained ledger lines every 24px
			var delta: float = coarse * 0.006 + micro * 0.006 + fine * 0.007
			dr = delta
			dg = delta * 0.96
			db = delta * 0.88
		_:
			var delta: float = coarse * 0.006 + fine * 0.008
			dr = delta
			dg = delta
			db = delta

	# Optional structured grain hint from JOB-036 material.grain
	if grain_kind != "":
		var g_delta: float = 0.0
		match grain_kind:
			"fibre":
				g_delta = (_periodic_value_noise(tx, (ty * 3) % CENTER_SPAN, 12, 8, seed_val + 101) - 0.5) * 0.007
			"grain":
				g_delta = (_periodic_value_noise(tx, (ty * 4) % CENTER_SPAN, 16, 6, seed_val + 103) - 0.5) * 0.008
			"mottle":
				g_delta = (coarse * 0.004 + mid * 0.006)
			"stone":
				g_delta = (_periodic_value_noise(tx, ty, 4, 24, seed_val + 107) - 0.5) * 0.008
			"chalk":
				g_delta = (maxf(0.0, mid + 0.12) * 0.008) + fine * 0.005
		dr += g_delta
		dg += g_delta
		db += g_delta

	var eff_scale: float = amp * surface_scale
	r += dr * eff_scale
	g += dg * eff_scale
	b += db * eff_scale

	if mat == "ledger" and ty % 24 == 23:
		var rule_mix: float = 0.09 * clampf(0.55 + 0.45 * amp, 0.08, 1.0)
		r = lerpf(r, accent.r, rule_mix)
		g = lerpf(g, accent.g, rule_mix)
		b = lerpf(b, accent.b, rule_mix)

	return Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0)


static func _blend_px(buf: PackedByteArray, w: int, h: int, x: int, y: int, col: Color, alpha: float) -> void:
	if x < 0 or x >= w or y < 0 or y >= h or alpha <= 0.0:
		return
	var a: float = clampf(alpha, 0.0, 1.0)
	var idx: int = (y * w + x) * 4
	var br: float = float(buf[idx]) / 255.0
	var bg: float = float(buf[idx + 1]) / 255.0
	var bb: float = float(buf[idx + 2]) / 255.0
	buf[idx] = clampi(int(round(lerpf(br, col.r, a) * 255.0)), 0, 255)
	buf[idx + 1] = clampi(int(round(lerpf(bg, col.g, a) * 255.0)), 0, 255)
	buf[idx + 2] = clampi(int(round(lerpf(bb, col.b, a) * 255.0)), 0, 255)


static func _draw_rect_outline(buf: PackedByteArray, w: int, h: int, inset: int, col: Color, alpha: float) -> void:
	var x0: int = inset
	var x1: int = w - 1 - inset
	var y0: int = inset
	var y1: int = h - 1 - inset
	for x in range(x0, x1 + 1):
		_blend_px(buf, w, h, x, y0, col, alpha)
		_blend_px(buf, w, h, x, y1, col, alpha)
	for y in range(y0 + 1, y1):
		_blend_px(buf, w, h, x0, y, col, alpha)
		_blend_px(buf, w, h, x1, y, col, alpha)


## Paint one pixel symmetrically into all 4 corners using corner-local (u, v).
static func _blend_corners4(buf: PackedByteArray, w: int, h: int, u: int, v: int, col: Color, alpha: float) -> void:
	_blend_px(buf, w, h, u, v, col, alpha)
	_blend_px(buf, w, h, w - 1 - u, v, col, alpha)
	_blend_px(buf, w, h, u, h - 1 - v, col, alpha)
	_blend_px(buf, w, h, w - 1 - u, h - 1 - v, col, alpha)


## Frame 1: Fine double rules + delicate corner flourish brackets (or cold iron rivets for dark variant).
static func _draw_frame_double_rule(
	buf: PackedByteArray,
	w: int,
	h: int,
	ground: Color,
	metal: Color,
	iron_rivets: bool
) -> void:
	var shadow: Color = ground.darkened(0.55)
	_draw_rect_outline(buf, w, h, 7, metal, 0.92)
	_draw_rect_outline(buf, w, h, 8, shadow, 0.35)
	_draw_rect_outline(buf, w, h, 12, metal, 0.52)

	if iron_rivets:
		# Quiet cold-iron corner plate & hammered rivet stud (no gore, dark solemnity)
		for i in range(6, 20):
			_blend_corners4(buf, w, h, i, 6, metal, 0.80)
			_blend_corners4(buf, w, h, 6, i, metal, 0.80)
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var dist_sq: int = dx * dx + dy * dy
				if dist_sq <= 4:
					var c: Color = metal.lightened(0.28) if (dx <= 0 and dy <= 0) else metal.darkened(0.35)
					_blend_corners4(buf, w, h, 15 + dx, 15 + dy, c, 0.90)
	else:
		# Delicate storybook/regal corner bracket & tiny brass stud (echoes skins.html / mainmenu.html)
		for i in range(7, 22):
			_blend_corners4(buf, w, h, i, 7, metal.lightened(0.15), 0.95)
			_blend_corners4(buf, w, h, 7, i, metal.lightened(0.15), 0.95)
		for i in range(12, 19):
			_blend_corners4(buf, w, h, i, 12, metal, 0.82)
			_blend_corners4(buf, w, h, 12, i, metal, 0.82)
		# Small 3x3 diamond stud at (16, 16)
		_blend_corners4(buf, w, h, 16, 16, metal.lightened(0.20), 0.95)
		_blend_corners4(buf, w, h, 15, 16, metal, 0.70)
		_blend_corners4(buf, w, h, 17, 16, metal, 0.70)
		_blend_corners4(buf, w, h, 16, 15, metal, 0.70)
		_blend_corners4(buf, w, h, 16, 17, metal, 0.70)


## Frame 2: Carved braided double-strand knotwork (period 32 divides 96 cleanly).
static func _draw_frame_knotwork(buf: PackedByteArray, w: int, h: int, ground: Color, metal: Color) -> void:
	var dark_bg: Color = ground.darkened(0.45)
	var strand_a: Color = metal.lightened(0.12)
	var strand_b: Color = metal.darkened(0.25)

	# Framing rules around the 11px knotwork channel (d = 6..18)
	_draw_rect_outline(buf, w, h, 5, dark_bg, 0.75)
	_draw_rect_outline(buf, w, h, 6, metal, 0.65)
	_draw_rect_outline(buf, w, h, 18, metal, 0.60)
	_draw_rect_outline(buf, w, h, 19, dark_bg, 0.45)

	# Paint exact integer periods of braided sine strands strictly inside [SLICE_MARGIN .. w - SLICE_MARGIN)
	for p in range(SLICE_MARGIN, w - SLICE_MARGIN):
		var phase: float = float(p - SLICE_MARGIN) / 32.0 * TAU
		var s1: float = 12.0 + 3.6 * sin(phase)
		var s2: float = 12.0 - 3.6 * sin(phase)
		var a_over: bool = cos(phase) >= 0.0
		for d in range(7, 18):
			var da: float = absf(float(d) - s1)
			var db: float = absf(float(d) - s2)
			var aa: float = clampf(1.35 - da, 0.0, 1.0)
			var ab: float = clampf(1.35 - db, 0.0, 1.0)
			_blend_edge4(buf, w, h, p, d, dark_bg, 0.35)
			if a_over:
				if ab > 0.0:
					_blend_edge4(buf, w, h, p, d, strand_b, ab * 0.85)
				if da < 2.2 and ab > 0.0:
					_blend_edge4(buf, w, h, p, d, dark_bg, 0.55)
				if aa > 0.0:
					_blend_edge4(buf, w, h, p, d, strand_a, aa * 0.95)
			else:
				if aa > 0.0:
					_blend_edge4(buf, w, h, p, d, strand_a, aa * 0.85)
				if db < 2.2 and aa > 0.0:
					_blend_edge4(buf, w, h, p, d, dark_bg, 0.55)
				if ab > 0.0:
					_blend_edge4(buf, w, h, p, d, strand_b, ab * 0.95)

	# Clean symmetrical bridge bars connecting corner boss (u=22) into exact wave origin (u=31)
	for p in range(22, SLICE_MARGIN):
		for d in range(7, 18):
			_blend_edge4_sym(buf, w, h, p, d, dark_bg, 0.35)
		_blend_edge4_sym(buf, w, h, p, 12, strand_a, 0.92)
		_blend_edge4_sym(buf, w, h, p, 9, strand_b, 0.55)
		_blend_edge4_sym(buf, w, h, p, 15, strand_b, 0.55)
		if p == 25 or p == 28:
			for d in range(9, 16):
				_blend_edge4_sym(buf, w, h, p, d, strand_a, 0.80)

	# Carved square knotwork corner bosses (u, v in 7..21)
	for v in range(7, 21):
		for u in range(7, 21):
			_blend_corners4(buf, w, h, u, v, dark_bg, 0.45)
			var ring_outer: bool = (u == 8 or u == 19 or v == 8 or v == 19) and u >= 8 and u <= 19 and v >= 8 and v <= 19
			var ring_inner: bool = (u == 11 or u == 16 or v == 11 or v == 16) and u >= 11 and u <= 16 and v >= 11 and v <= 16
			if ring_outer:
				_blend_corners4(buf, w, h, u, v, strand_a, 0.92)
			elif ring_inner:
				_blend_corners4(buf, w, h, u, v, strand_b, 0.90)
			elif abs(u - 13) + abs(v - 13) <= 1:
				_blend_corners4(buf, w, h, u, v, strand_a, 0.95)


## Frame 3: Classical Roman/Imperial meander key fret (period 24 divides 96 cleanly).
static func _draw_frame_meander(buf: PackedByteArray, w: int, h: int, accent: Color, metal: Color) -> void:
	_draw_rect_outline(buf, w, h, 5, metal, 0.58)
	_draw_rect_outline(buf, w, h, 19, metal, 0.55)

	# Exact 4 full 24-wide x 11-tall crisp Greek-key repeats strictly in [SLICE_MARGIN .. w - SLICE_MARGIN)
	for p in range(SLICE_MARGIN, w - SLICE_MARGIN):
		var dx: int = (p - SLICE_MARGIN) % 24
		for dy in 11:
			var on_key: bool = false
			if dy == 10 and dx <= 19:
				on_key = true
			elif dx == 19 and dy >= 1 and dy <= 10:
				on_key = true
			elif dy == 1 and dx >= 6 and dx <= 19:
				on_key = true
			elif dx == 6 and dy >= 1 and dy <= 7:
				on_key = true
			elif dy == 7 and dx >= 6 and dx <= 14:
				on_key = true
			elif dx == 14 and dy >= 4 and dy <= 7:
				on_key = true
			elif dy == 4 and dx >= 10 and dx <= 14:
				on_key = true
			elif dy == 10 and dx >= 20:
				on_key = true
			if on_key:
				_blend_edge4(buf, w, h, p, 7 + dy, accent, 0.85)
				if dy == 1:
					_blend_edge4(buf, w, h, p, 6, metal, 0.35)

	# Symmetrical Roman end-cap connector between corner square (u=19) and tile start (u=31)
	for p in range(21, SLICE_MARGIN):
		_blend_edge4_sym(buf, w, h, p, 17, accent, 0.85)
		if p >= 23 and p <= 29:
			_blend_edge4_sym(buf, w, h, p, 8, accent, 0.82)
			_blend_edge4_sym(buf, w, h, p, 13, accent, 0.72)
		if p == 23 or p == 29:
			for d in range(8, 14):
				_blend_edge4_sym(buf, w, h, p, d, accent, 0.82)

	# Corner nested square key (u, v in 7..19)
	for v in range(7, 20):
		for u in range(7, 20):
			var on_c: bool = (
				((u == 7 or u == 19) and v >= 7 and v <= 19)
				or ((v == 7 or v == 19) and u >= 7 and u <= 19)
				or ((u == 11 or u == 15) and v >= 11 and v <= 15)
				or ((v == 11 or v == 15) and u >= 11 and u <= 15)
			)
			if on_c:
				_blend_corners4(buf, w, h, u, v, accent, 0.88)


## Frame 4: Hand-stitched satchel/felt/barkcloth border (period 16 divides 96 cleanly).
## When scavenged=true (Goblin warren), adds 4 distinct salvaged mismatched corners while staying upright.
static func _draw_frame_stitched(
	buf: PackedByteArray,
	w: int,
	h: int,
	ground: Color,
	accent: Color,
	metal: Color,
	scavenged: bool
) -> void:
	var crease_dark: Color = ground.darkened(0.50)
	var crease_light: Color = ground.lightened(0.14)
	_draw_rect_outline(buf, w, h, 5, crease_dark, 0.65)
	_draw_rect_outline(buf, w, h, 6, crease_light, 0.30)

	# Running thread dashes along d = 11..12 (period 16)
	var thread_col: Color = metal.lightened(0.10)
	for p in range(20, w - 20):
		var dx: int = ((p - SLICE_MARGIN) % 16 + 16) % 16
		var is_dash: bool = dx >= 2 and dx <= 10
		var is_hole: bool = dx == 1 or dx == 11
		if is_dash:
			_blend_edge4(buf, w, h, p, 11, thread_col, 0.88)
			_blend_edge4(buf, w, h, p, 12, thread_col.darkened(0.20), 0.72)
			_blend_edge4(buf, w, h, p, 13, crease_dark, 0.40)
		elif is_hole:
			_blend_edge4(buf, w, h, p, 11, crease_dark, 0.75)
			_blend_edge4(buf, w, h, p, 12, crease_dark, 0.75)

	if not scavenged:
		# Neat corner cross-tack stitches (all 4 corners)
		for k in range(-3, 4):
			_blend_corners4(buf, w, h, 12 + k, 12 + k, thread_col, 0.90)
			_blend_corners4(buf, w, h, 12 + k, 12 - k, thread_col, 0.90)
	else:
		_draw_scavenged_corners(buf, w, h, ground, accent, metal)


## Frame 6 (JOB-036 Goblin Warren): Lashed stitched border + 4 distinct salvaged culture corners:
##   top_left: Imperial meander + twine | top_right: Fjordfolk knotwork + rust_nail
##   bottom_left: Hearthfolk double_rule + bent_tack | bottom_right: Steppe riders stitched + leather_thong
## Strictly inside [4..22] so panel stays upright (text_column_rotation_deg = 0) and clearance >= 26 px.
static func _draw_frame_scavenged(
	buf: PackedByteArray,
	w: int,
	h: int,
	ground: Color,
	accent: Color,
	metal: Color
) -> void:
	_draw_frame_stitched(buf, w, h, ground, accent, metal, true)


static func _draw_scavenged_corners(
	buf: PackedByteArray,
	w: int,
	h: int,
	ground: Color,
	accent: Color,
	metal: Color
) -> void:
	var crease_dark: Color = ground.darkened(0.50)
	var iron := Color.html("#4a4a4c")
	var iron_hi := Color.html("#7a7a7e")
	var rust := Color.html("#8c4428")
	var gilt := Color.html("#c49c4a")
	var twine := Color.html("#b09a68")
	var brass := metal.lightened(0.10)
	var leather_thong := Color.html("#6e4426")

	# Top-left: stolen Imperial meander gilt scrap bound with twine lashings
	for y in range(5, 20):
		for x in range(5, 20):
			var lx: int = x - 5
			var ly: int = y - 5
			if lx == 0 or lx == 14 or ly == 0 or ly == 14 or ((lx == 4 or lx == 10) and ly >= 4 and ly <= 10) or ((ly == 4 or ly == 10) and lx >= 4 and lx <= 10):
				_blend_px(buf, w, h, x, y, gilt, 0.92)
	for k in range(0, 8):
		_blend_px(buf, w, h, 4 + k, 20 - k, twine, 0.90)
		_blend_px(buf, w, h, 6 + k, 21 - k, twine.darkened(0.20), 0.80)

	# Top-right: stolen Fjordfolk carved knotwork boss pinned by a rust nail
	for y in range(5, 20):
		for x in range(w - 20, w - 5):
			var lx: int = x - (w - 20)
			var ly: int = y - 5
			_blend_px(buf, w, h, x, y, iron, 0.45)
			if lx == 1 or lx == 13 or ly == 1 or ly == 13:
				_blend_px(buf, w, h, x, y, brass, 0.90)
			elif (lx == 4 or lx == 10) and ly >= 4 and ly <= 10:
				_blend_px(buf, w, h, x, y, iron_hi, 0.85)
			elif (ly == 4 or ly == 10) and lx >= 4 and lx <= 10:
				_blend_px(buf, w, h, x, y, iron_hi, 0.85)
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			_blend_px(buf, w, h, w - 13 + dx, 12 + dy, rust, 0.95)
	_blend_px(buf, w, h, w - 13, 12, iron_hi, 0.90)

	# Bottom-left: stolen Hearthfolk double_rule brass bracket with bent tack
	for y in range(h - 21, h - 4):
		for x in range(4, 21):
			if (x - 4) + (h - 5 - y) < 16:
				_blend_px(buf, w, h, x, y, ground.lerp(accent, 0.25), 0.72)
	for i in range(6, 21):
		_blend_px(buf, w, h, i, h - 7, brass, 0.95)
		_blend_px(buf, w, h, 6, h - 1 - i, brass, 0.95)
	for i in range(11, 18):
		_blend_px(buf, w, h, i, h - 12, gilt, 0.85)
		_blend_px(buf, w, h, 11, h - 1 - i, gilt, 0.85)
	# Bent tack stud at (15, h - 15)
	for pt: Vector2i in [Vector2i(14, h - 15), Vector2i(15, h - 15), Vector2i(16, h - 14)]:
		_blend_px(buf, w, h, pt.x, pt.y, iron_hi, 0.95)
		_blend_px(buf, w, h, pt.x, pt.y + 1, crease_dark, 0.80)

	# Bottom-right: stolen Steppe riders stitched hide patch bound with leather thong
	for y in range(h - 20, h - 5):
		for x in range(w - 20, w - 5):
			if (w - 6 - x) + (h - 6 - y) < 16:
				_blend_px(buf, w, h, x, y, leather_thong, 0.82)
	for k in range(0, 14):
		_blend_px(buf, w, h, w - 6 - k, h - 20 + k, twine, 0.92)
		_blend_px(buf, w, h, w - 9 - k, h - 18 + k, leather_thong.lightened(0.22), 0.88)
		_blend_px(buf, w, h, w - 6 - k, h - 14 + (k / 2), twine, 0.80)


## Frame 5: Woven tapestry / cast-plate stepped crenellation border (period 24 divides 96 cleanly).
static func _draw_frame_stepped(
	buf: PackedByteArray,
	w: int,
	h: int,
	ground: Color,
	accent: Color,
	metal: Color
) -> void:
	var band_bg: Color = ground.lerp(accent, 0.34).darkened(0.18)
	var hi_metal: Color = metal.lightened(0.12)

	# Band backdrop d = 3..17
	for y in h:
		var dy: int = mini(y, h - 1 - y)
		for x in w:
			var dx: int = mini(x, w - 1 - x)
			var d: int = mini(dx, dy)
			if d >= 3 and d <= 17:
				_blend_px(buf, w, h, x, y, band_bg, 0.82)

	# Fine inner gilt double-rule (echoes settlement.html tapestry inset)
	_draw_rect_outline(buf, w, h, 3, metal.darkened(0.25), 0.78)
	_draw_rect_outline(buf, w, h, 18, hi_metal, 0.92)
	_draw_rect_outline(buf, w, h, 21, metal, 0.50)

	# Exact 4 full stepped merlon repeats strictly inside [SLICE_MARGIN .. w - SLICE_MARGIN)
	for p in range(SLICE_MARGIN, w - SLICE_MARGIN):
		var dx: int = (p - SLICE_MARGIN) % 24
		var step_d: int = 14
		if dx < 5:
			step_d = 14
		elif dx < 10:
			step_d = 10
		elif dx < 15:
			step_d = 6
		elif dx < 20:
			step_d = 10
		else:
			step_d = 14
		_blend_edge4(buf, w, h, p, step_d, hi_metal, 0.95)
		_blend_edge4(buf, w, h, p, step_d + 1, metal, 0.72)
		if dx == 5 or dx == 20:
			for r_d in range(10, 15):
				_blend_edge4(buf, w, h, p, r_d, hi_metal, 0.92)
		elif dx == 10 or dx == 15:
			for r_d in range(6, 11):
				_blend_edge4(buf, w, h, p, r_d, hi_metal, 0.92)

	# Symmetrical bridge connecting corner diamond (u=19) into exact stepped rail (u=31)
	for p in range(19, SLICE_MARGIN):
		_blend_edge4_sym(buf, w, h, p, 14, hi_metal, 0.95)
		_blend_edge4_sym(buf, w, h, p, 15, metal, 0.72)
		if p >= 23 and p <= 27:
			_blend_edge4_sym(buf, w, h, p, 9, metal, 0.85)

	# Stepped diamond corner emblem (u, v in 5..17)
	for v in range(5, 18):
		for u in range(5, 18):
			var manh: int = abs(u - 11) + abs(v - 11)
			if manh == 5 or manh == 4:
				_blend_corners4(buf, w, h, u, v, hi_metal, 0.92)
			elif manh <= 1:
				_blend_corners4(buf, w, h, u, v, hi_metal, 0.95)


## Paint one edge pixel symmetrically onto top, bottom, left, and right sides at position p and inset d.
static func _blend_edge4(buf: PackedByteArray, w: int, h: int, p: int, d: int, col: Color, alpha: float) -> void:
	_blend_px(buf, w, h, p, d, col, alpha)
	_blend_px(buf, w, h, p, h - 1 - d, col, alpha)
	_blend_px(buf, w, h, d, p, col, alpha)
	_blend_px(buf, w, h, w - 1 - d, p, col, alpha)


## Paint symmetrically at both ends (p and w-1-p) of all 4 edges (for corner-to-edge bridge caps).
static func _blend_edge4_sym(buf: PackedByteArray, w: int, h: int, p: int, d: int, col: Color, alpha: float) -> void:
	_blend_edge4(buf, w, h, p, d, col, alpha)
	_blend_edge4(buf, w, h, w - 1 - p, d, col, alpha)


# ==============================================================================
# Texture-art skins: checked-in relief art tinted per culture (UI spec 2.3-2.5)
# ==============================================================================

## The relief art is mid-grey 0.78; this is the tint that makes its flats the culture's metal colour.
static func relief_tint(metal: Color, gain: float = 1.0) -> Color:
	return Color(metal.r / 0.78 * gain, metal.g / 0.78 * gain, metal.b / 0.78 * gain, metal.a)


static func art_frame_name(frame_name: String) -> String:
	return String(ART_FRAME_FOR.get(frame_name, "double_rule"))


## A culture panel: the ground colour, the material's detail tile over it, and the group's frame in the
## culture's metal. `scavenged_seed` >= 0 gives the goblin frame: tarnished iron edges and one stolen corner
## from each of four other frames, the order fixed by the seed.
static func build_art_panel_stylebox(
	ground: Color,
	metal: Color,
	material_name: String,
	frame_name: String,
	content_margin: int = 30,
	scavenged_seed: int = -1
) -> StyleBox:
	var mat: String = material_name if material_name in MATERIALS else "vellum"
	var art := "culture/frame_" + art_frame_name(frame_name)
	var is_dark := ground.get_luminance() < 0.3
	var opts := {modulate = relief_tint(metal)}
	if scavenged_seed >= 0:
		art = "culture/frame_iron"
		opts = {modulate = relief_tint(Color("#6a6458"))}
	var sb: StyleBox = _Art.slice(art, opts)
	sb.set(&"ground_color", ground)
	sb.set(&"ground", _Art.tex("detail/" + mat))
	sb.set(&"ground_scale", 0.5)
	sb.set(&"ground_inset", 2.0)
	# The detail overlay is black and white flecks with alpha: visible grain, well short of a pattern.
	sb.set(&"ground_modulate", Color(1, 1, 1, 0.5 if is_dark else 0.55))
	if scavenged_seed >= 0:
		var texs: Array[Texture2D] = []
		var mods := PackedColorArray()
		for i in 4:
			var src: Dictionary = SCAVENGED_SOURCES[(i + scavenged_seed) % SCAVENGED_SOURCES.size()]
			texs.append(_Art.tex("culture/frame_" + String(src["frame"])))
			mods.append(relief_tint(Color(String(src["metal"]))))
		sb.set(&"corner_textures", texs)
		sb.set(&"corner_modulates", mods)
	var cm := float(maxi(26, content_margin))
	sb.content_margin_left = cm
	sb.content_margin_right = cm
	sb.content_margin_top = cm
	sb.content_margin_bottom = cm
	return sb


## A sunk well cut into the panel (lists, slots, line edits).
static func build_art_recess_stylebox(metal: Color) -> StyleBox:
	return _Art.slice("culture/recess", {modulate = relief_tint(metal, 0.8)})


## A raised plaque with the culture's metal rim. state: normal, hover, focus, pressed, disabled.
static func build_art_button_stylebox(ground: Color, accent: Color, metal: Color, state: String, primary: bool = false) -> StyleBox:
	var is_dark := ground.get_luminance() < 0.3
	var fill := ground.lerp(metal, 0.16) if is_dark else ground.lerp(metal, 0.22)
	if primary:
		fill = accent
	var rim := metal
	match state:
		"hover", "focus":
			fill = fill.lerp(accent if not primary else Color.WHITE, 0.22 if not primary else 0.10)
			rim = metal.lightened(0.25)
		"pressed":
			fill = fill.darkened(0.22)
		"disabled":
			fill = fill.lerp(ground, 0.6)
			fill.a = 0.55
			rim = Color(metal.r, metal.g, metal.b, 0.45)
	var sb: StyleBox = _Art.slice("culture/button_rim_pressed" if state == "pressed" else "culture/button_rim", {modulate = relief_tint(rim)})
	sb.set(&"ground_color", fill)
	sb.set(&"ground_inset", 2.0)
	return sb


static func art_button_fill(ground: Color, accent: Color, metal: Color, primary: bool) -> Color:
	if primary:
		return accent
	return ground.lerp(metal, 0.16) if ground.get_luminance() < 0.3 else ground.lerp(metal, 0.22)


static func build_art_tab_stylebox(ground: Color, metal: Color, active: bool, hover: bool = false) -> StyleBox:
	var sb: StyleBox = _Art.slice("culture/tab_active" if active else "culture/tab",
			{modulate = relief_tint(metal.lightened(0.2) if (active or hover) else metal)})
	if active:
		var is_dark := ground.get_luminance() < 0.3
		sb.set(&"ground_color", ground.lightened(0.10) if is_dark else ground.darkened(0.06))
		sb.set(&"ground_inset", 2.0)
	return sb


static func build_art_bar_stylebox(metal: Color, fill: bool) -> StyleBox:
	return _Art.slice("culture/bar_fill" if fill else "culture/bar_track", {modulate = relief_tint(metal)})
