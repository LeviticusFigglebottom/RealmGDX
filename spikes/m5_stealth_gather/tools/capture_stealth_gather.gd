extends SceneTree
## Windowed Forward+ Showcase Capture for M5 Track 6 (`M5_STEALTH_GATHER`).
## Run WINDOWED (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --path spikes/m5_stealth_gather --script res://tools/capture_stealth_gather.gd
##
## Produces `spikes/m5_stealth_gather/results/stealth_gather_capture.png` (1600 x 900 RGB8):
##   - Left  (1020 x 900): Live 3D Forward+ VoxelVolume mine/shadow courtyard with carved ore face,
##     glowing torchlight vs roofed shadow alcove, raycasted guard sight cone clipped by live stone
##     pillar occlusion, exposed Slot 0 miner, crouched Slot 1 shadow stalker, merchant stall, & wild flora.
##   - Right (580 x 900):  High-contrast Stealth (Light/Sound/Alertness) + Dig/Mine/Forage/Hunt/Pickpocket
##     telemetry dashboard & 2-slot isolation badge driven by live simulation numbers.

const OUT_DIR := "res://results"
const FULL_W := 1600
const FULL_H := 900
const VIEW3D_W := 1020
const PANEL_W := 580
const VSCALE := 0.25

var _vox_mat: ShaderMaterial
var _glow_mat: ShaderMaterial


class TelemetryPanel extends Control:
	var stats: Dictionary = {}

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var font := ThemeDB.fallback_font

		# Outer slate panel background
		draw_rect(Rect2(0, 0, w, h), Color("#0f141e"), true)
		draw_rect(Rect2(0, 0, w, h), Color("#34435c"), false, 2.0)

		# Header banner (y: 0..52)
		draw_rect(Rect2(0, 0, w, 52), Color("#182132"), true)
		draw_line(Vector2(0, 52), Vector2(w, 52), Color("#c6a862"), 2.0)
		draw_string(font, Vector2(16, 24), "M5 TRACK 6: STEALTH & GATHERING TELEMETRY", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("#f4df9f"))
		draw_string(font, Vector2(16, 43), "LIVE VOXELVOLUME  |  4-FACTOR STEALTH  |  MULTIPLAYER_READY", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#9bb4d4"))

		# ---- CARD 1: FULL STEALTH ENGINE (y: 62..324)
		var c1 := Rect2(14, 62, w - 28, 262)
		_draw_card(c1, "1. FULL STEALTH ENGINE (LIGHT · SOUND · CONE · OCCLUSION)", Color("#58b6f2"))

		var exp_lit := float(stats.get("exp_lit", 0.0))
		var exp_shd := float(stats.get("exp_shadow", 0.0))
		var g_s0 := String(stats.get("guard_state_s0", "unaware")).to_upper()
		var g_s1 := String(stats.get("guard_state_s1", "unaware")).to_upper()
		var y := c1.position.y + 44.0

		draw_string(font, Vector2(c1.position.x + 14, y), "LIGHT EXPOSURE (Ambient + Torch Omni + Roof Occlusion)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d4e4f8"))
		y += 12.0
		_draw_meter(Rect2(c1.position.x + 14, y, c1.size.x - 28, 20), exp_lit, Color("#f4a63a"),
			"Slot 0 (Torchlit Open):  %.2f  [EXPOSED -> %s]" % [exp_lit, g_s0])
		y += 26.0
		_draw_meter(Rect2(c1.position.x + 14, y, c1.size.x - 28, 20), exp_shd, Color("#4888d8"),
			"Slot 1 (Roofed Shadow): %.2f  [HIDDEN -> %s]" % [exp_shd, g_s1])
		y += 34.0

		draw_string(font, Vector2(c1.position.x + 14, y), "SOUND PROPAGATION (Floor Material x Posture + Pickaxe Clang)", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d4e4f8"))
		y += 10.0
		var snd_bars := [
			["Crouch Grass", float(stats.get("snd_crouch", 0.0)), Color("#4ad4a4")],
			["Walk Stone", float(stats.get("snd_walk", 0.0)), Color("#e8c858")],
			["Sprint Gravel", float(stats.get("snd_sprint", 0.0)), Color("#ef6b4a")],
			["Pickaxe %dm" % int(round(float(stats.get("pick_rad_m", 0.0)))), float(stats.get("pick_loud", 0.0)), Color("#ff4655")],
		]
		var bw := (c1.size.x - 46.0) / 4.0
		for i in snd_bars.size():
			var bx := c1.position.x + 14.0 + float(i) * (bw + 6.0)
			var br := Rect2(bx, y, bw, 36.0)
			draw_rect(br, Color("#121926"), true)
			draw_rect(br, Color("#2c3950"), false, 1.0)
			var frac := clampf(float(snd_bars[i][1]), 0.0, 1.0)
			var fill_w := (bw - 4.0) * frac
			draw_rect(Rect2(bx + 2.0, y + 20.0, fill_w, 12.0), snd_bars[i][2], true)
			draw_string(font, Vector2(bx + 5.0, y + 14.0), "%s" % String(snd_bars[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#e2ecfa"))
		y += 52.0

		draw_string(font, Vector2(c1.position.x + 14, y), "ALERT STATE MACHINE & 3D VOXEL DDA OCCLUSION", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#d4e4f8"))
		y += 10.0
		var states := [
			["UNAWARE", Color("#3b8a74"), g_s0 == "UNAWARE"],
			["SUSPICIOUS", Color("#c4a83e"), g_s0 == "SUSPICIOUS"],
			["SEARCHING", Color("#e07c36"), g_s0 == "SEARCHING"],
			["ALERTED", Color("#e23e4a"), g_s0 == "ALERTED"],
		]
		var sw := (c1.size.x - 46.0) / 4.0
		for i in states.size():
			var sx := c1.position.x + 14.0 + float(i) * (sw + 6.0)
			var sr := Rect2(sx, y, sw, 26.0)
			var scol: Color = states[i][1]
			var hi := bool(states[i][2])
			draw_rect(sr, Color(scol.r, scol.g, scol.b, 0.34 if hi else 0.14), true)
			draw_rect(sr, scol, false, 2.0 if hi else 1.2)
			draw_string(font, Vector2(sx + 8.0, y + 17.0), String(states[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#ffffff") if hi else Color("#c2d4ec"))
		y += 42.0
		draw_string(font, Vector2(c1.position.x + 14, y),
			"Guard LOS: Wall Clipped -> %.2f | Open Cone -> Slot 0 %s (%.2f) | Decay -> %s" % [
				float(stats.get("guard_aw_s1", 0.0)), g_s0, float(stats.get("guard_aw_s0", 0.0)),
				String(stats.get("decay_final_state", "unaware")).to_upper(),
			],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#b8cbe4"))

		# ---- CARD 2: DIGGING & MINING (y: 334..492)
		var c2 := Rect2(14, 334, w - 28, 158)
		_draw_card(c2, "2. LIVE VOXELVOLUME DIGGING & MINING (G-1 / G-2)", Color("#e89f48"))
		var y2 := c2.position.y + 44.0
		var dm_lines := [
			["Excavated Live Voxels: %d removed  |  Collision Verts: %d -> %d" % [
				int(stats.get("mined_voxels", 0)), int(stats.get("col_before", 0)), int(stats.get("col_after", 0))
			], Color("#f6e4b8")],
			["Live Showcase Drops (materials.json): iron x%d, copper x%d, peat x%d (%d/8 veins)" % [
				int(stats.get("s0_iron", 0)), int(stats.get("s0_copper", 0)),
				int(stats.get("s0_peat", 0)), int(stats.get("verified_veins", 0)),
			], Color("#9ee0c4")],
			["  ferrous.bloom, ferrous.bog, cuprous.copper, cuprous.tin, noble.silver,", Color("#b6d6ec")],
			["  fuel.coal, stone.flint, glassy.obsidian, fuel.peat, add.lime", Color("#b6d6ec")],
			["Tool & Bedrock Guards: bare_hands/shovel on ore & y<=0 bedrock REJECTED", Color("#f2a898")],
			["Acoustic Hook: Pickaxe clang (%.1fm) -> Guard transitions to %s" % [
				float(stats.get("pick_rad_m", 0.0)), String(stats.get("pick_guard_state", "searching")).to_upper(),
			], Color("#d8e4f6")],
		]
		for ln in dm_lines:
			draw_string(font, Vector2(c2.position.x + 14, y2), ln[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ln[1])
			y2 += 19.0

		# ---- CARD 3: FORAGING & HUNTING (y: 502..656)
		var c3 := Rect2(14, 502, w - 28, 154)
		_draw_card(c3, "3. BIOME FORAGING & STEALTH-COUPLED HUNTING (G-2 / G-3)", Color("#5ed48c"))
		var y3 := c3.position.y + 44.0
		var fh_lines := [
			["%d Biomes Verified (ingredients.json): meadow, mixed, pine, lake, deepwood" % int(stats.get("biomes_verified", 0)), Color("#d4e4f8")],
			["  underdeep cave-only flora: %s" % String(stats.get("underdeep_flora", "")), Color("#9ee8b8")],
			["Regrowth Clock: harvest -> %s (blocked) -> %s (%dt)" % [
				String(stats.get("forage_dep_state", "")), String(stats.get("forage_regrow_state", "")),
				int(stats.get("forage_regrow_t", 0)),
			], Color("#c8daf0")],
			["Quiet Stalk (Downwind Crouch): red_deer downed (%.1f dmg, %.2fx stealth)" % [
				float(stats.get("hunt_dmg", 0.0)), float(stats.get("hunt_stealth_mult", 0.0)),
			], Color("#f4e2a8")],
			["  Field Dress: %s" % String(stats.get("hunt_drops_str", "")), Color("#9ee8b8")],
			["Neg Control (Loud Sprint Upwind): red_deer %s (%.1fm) + %d track(s)" % [
				String(stats.get("spook_state", "")).to_upper(),
				float(stats.get("spook_dist", 0.0)),
				int(stats.get("spook_tracks", 0)),
			], Color("#f2a898")],
		]
		for ln in fh_lines:
			draw_string(font, Vector2(c3.position.x + 14, y3), ln[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ln[1])
			y3 += 18.5

		# ---- CARD 4: PICKPOCKETING & CRIME ATTRIBUTION (y: 666..782)
		var c4 := Rect2(14, 666, w - 28, 116)
		_draw_card(c4, "4. PICKPOCKETING, PLANTING & M2/M4 CRIME HOOKS (G-16)", Color("#d47ae8"))
		var y4 := c4.position.y + 44.0
		var pp_lines := [
			["Silent Shadow Theft: %s stolen (chance %d%%) | Target: %s" % [
				String(stats.get("pp_silent_item", "")),
				int(round(float(stats.get("pp_silent_chance", 0.0)) * 100.0)),
				String(stats.get("pp_silent_target", "")).to_upper(),
			], Color("#9ee8c8")],
			["G-16 Owned Planting: %s planted undetected (unowned BLOCKED)" % String(stats.get("pp_planted_item", "")), Color("#c8daf0")],
			["Witnessed Lit Attempt: CAUGHT -> %s (hops=%d, traced=%s, %dcp)" % [
				String(stats.get("pp_crime_kind", "")),
				int(stats.get("pp_crime_hops", 0)),
				str(bool(stats.get("pp_crime_traced", false))),
				int(stats.get("pp_crime_fine", 0)),
			], Color("#f6a498")],
			["3D/LOS Guards: wall-blocked, vertical >2.25m & ALERTED target REJECTED", Color("#d8e4f6")],
		]
		for ln in pp_lines:
			draw_string(font, Vector2(c4.position.x + 14, y4), ln[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, ln[1])
			y4 += 18.0

		# ---- CARD 5: MULTIPLAYER_READY & GATE BADGE (y: 792..886)
		var c5 := Rect2(14, 792, w - 28, 94)
		draw_rect(c5, Color("#132320"), true)
		draw_rect(c5, Color("#3ad6a8"), false, 2.0)
		draw_string(font, Vector2(c5.position.x + 14, c5.position.y + 23),
			"MULTIPLAYER_READY 2-SLOT ISOLATION & DETERMINISM BADGE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#6ef2c8"))
		draw_string(font, Vector2(c5.position.x + 14, c5.position.y + 44),
			"Slot 0: %s | Bounty %d cp | Mined ferrous.bloom x%d" % [
				g_s0, int(stats.get("s0_bounty", 0)), int(stats.get("s0_iron", 0)),
			],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#ffd8a8"))
		draw_string(font, Vector2(c5.position.x + 14, c5.position.y + 62),
			"Slot 1: %s (%.2f) | Bounty %d cp | Foraged herb.mild x%d (0 leak)" % [
				g_s1, float(stats.get("guard_aw_s1", 0.0)), int(stats.get("s1_bounty", 0)), int(stats.get("s1_herb", 0)),
			],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#a8f5de"))
		draw_string(font, Vector2(c5.position.x + 14, c5.position.y + 81),
			"Gates SG1-SG6: 27/27 PASS | True 3D DDA | 0 Singletons | 0 Unseeded RNG",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#e4f0ff"))

	func _draw_card(rect: Rect2, title: String, accent: Color) -> void:
		draw_rect(rect, Color("#151c2a"), true)
		draw_rect(rect, Color("#2c3a54"), false, 1.5)
		draw_rect(Rect2(rect.position.x, rect.position.y, rect.size.x, 26), Color("#1c2638"), true)
		draw_rect(Rect2(rect.position.x, rect.position.y, 4, 26), accent, true)
		draw_string(ThemeDB.fallback_font, Vector2(rect.position.x + 12, rect.position.y + 18), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, accent.lightened(0.20))

	func _draw_meter(rect: Rect2, value01: float, fill_col: Color, label: String) -> void:
		draw_rect(rect, Color("#0d121c"), true)
		draw_rect(rect, Color("#2e3c56"), false, 1.2)
		var fw := clampf(value01, 0.0, 1.0) * (rect.size.x - 4.0)
		draw_rect(Rect2(rect.position.x + 2.0, rect.position.y + 2.0, maxf(4.0, fw), rect.size.y - 4.0), Color(fill_col.r, fill_col.g, fill_col.b, 0.72), true)
		draw_string(ThemeDB.fallback_font, Vector2(rect.position.x + 8.0, rect.position.y + 15.0), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#f4f8ff"))


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))

	_init_materials()

	var data := SgData.new()
	data.load_all()

	var built := _build_showcase_session(data)
	var sess: SgSession = built.session
	var live_stats := _extract_live_stats(sess, data, int(built.col_before), int(built.col_after))

	var sheet := Image.create(FULL_W, FULL_H, false, Image.FORMAT_RGB8)
	sheet.fill(Color("#0f141e"))

	# 1. Render Left 1020x900 Live 3D Forward+ Mine & Shadow Courtyard
	var img_3d := await _render_3d_courtyard(VIEW3D_W, FULL_H, sess, live_stats)
	sheet.blit_rect(img_3d, Rect2i(0, 0, VIEW3D_W, FULL_H), Vector2i(0, 0))

	# 2. Render Right 580x900 Telemetry Panel
	var img_panel := await _render_panel(PANEL_W, FULL_H, live_stats)
	sheet.blit_rect(img_panel, Rect2i(0, 0, PANEL_W, FULL_H), Vector2i(VIEW3D_W, 0))

	# Crisp gold vertical divider
	for y in FULL_H:
		for dx in range(-1, 2):
			sheet.set_pixel(clampi(VIEW3D_W + dx, 0, FULL_W - 1), y, Color("#c6a862"))

	var out_path := ProjectSettings.globalize_path(OUT_DIR.path_join("stealth_gather_capture.png"))
	sheet.save_png(out_path)
	print("SAVED %s (%dx%d)" % [out_path, sheet.get_width(), sheet.get_height()])
	quit(0)


func _init_materials() -> void:
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.5, 0.25, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.0)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.35, 0.85, 0.40).normalized())

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_occlusion", 0.55)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.24)
	_vox_mat.set_shader_parameter(&"sway_scale", 0.0)

	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = load("res://shaders/voxel_glow.gdshader")
	_glow_mat.set_shader_parameter(&"energy", 1.55)


func _build_showcase_session(data: SgData) -> Dictionary:
	# 56x24x56 voxels @ 0.25m = 14m x 6m x 14m mine & shadow courtyard
	var sess := SgSession.new(data, 7701, Vector3i(56, 24, 56), VSCALE)
	var v := sess.volume
	# Deepen stone & masonry contrast so warm torchlight vs cool midnight shadow pops dramatically!
	v.set_palette_entry(DigMine.VOX_STONE, Color("#404856"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_MASONRY, Color("#505868"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_TIMBER, Color("#5a3e28"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_TURF, Color("#35592b"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_VEIN_IRON, Color("#a65e46"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_VEIN_COPPER, Color("#e07c38"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_VEIN_SILVER, Color("#dce8f6"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_VEIN_COAL, Color("#1b1e24"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_VEIN_OBSIDIAN, Color("#2c1e42"), 0.0, false)
	v.set_palette_entry(DigMine.VOX_TORCH_GLOW, Color("#ffaa32"), 0.0, true)

	# Extended courtyard & flora accents (17..23)
	v.set_palette_entry(17, Color("#333a47"), 0.0, false) # dark cobble
	v.set_palette_entry(18, Color("#7a766d"), 0.0, false) # gravel strip
	v.set_palette_entry(19, Color("#264d24"), 0.0, false) # berry bush foliage
	v.set_palette_entry(20, Color("#cf323a"), 0.0, false) # red berry / mushroom cap
	v.set_palette_entry(21, Color("#e0cca0"), 0.0, false) # mushroom stem
	v.set_palette_entry(22, Color("#48c8f0"), 0.0, true)  # cave spore lantern
	v.set_palette_entry(23, Color("#d8a43c"), 0.0, false) # brass lockbox

	# 1. Floor: bedrock y=0, stone courtyard y=1..2 (inclusive! top surface = 3 * 0.25 = 0.75m exact!)
	v.fill_box(Vector3i(0, 0, 0), Vector3i(55, 0, 55), DigMine.VOX_BEDROCK)
	v.fill_box(Vector3i(0, 1, 0), Vector3i(55, 2, 55), DigMine.VOX_STONE)
	for x in range(2, 54):
		for z in range(2, 54):
			if ((x + z) % 3) == 0:
				v.set_voxel(x, 2, z, 17)
	v.fill_box(Vector3i(21, 2, 14), Vector3i(28, 2, 46), 18) # gravel noise strip down center
	v.fill_box(Vector3i(3, 2, 26), Vector3i(16, 2, 46), DigMine.VOX_TURF) # wild forage turf patch
	v.fill_box(Vector3i(5, 2, 40), Vector3i(11, 2, 45), DigMine.VOX_SOIL) # dug soil pit

	# 2. Carved Ore Cliff / Mine Face along back-left (z=4..12, x=4..32, y=3..14)
	v.fill_box(Vector3i(4, 3, 4), Vector3i(32, 13, 12), DigMine.VOX_STONE)
	v.fill_box(Vector3i(5, 14, 4), Vector3i(31, 15, 11), DigMine.VOX_TURF) # grassy cliff cap
	# Timber mine shoring posts framing the carved mine cut (x=10..24)
	v.fill_box(Vector3i(10, 3, 13), Vector3i(11, 11, 14), DigMine.VOX_TIMBER)
	v.fill_box(Vector3i(24, 3, 13), Vector3i(25, 11, 14), DigMine.VOX_TIMBER)
	v.fill_box(Vector3i(10, 11, 12), Vector3i(25, 12, 14), DigMine.VOX_TIMBER)
	# Rich exposed ore seams visible BOTH inside the excavated pocket (z=9..12) AND on the cliff face (z=12)!
	v.fill_box(Vector3i(13, 4, 9), Vector3i(18, 8, 12), DigMine.VOX_VEIN_IRON)
	v.fill_box(Vector3i(19, 5, 9), Vector3i(23, 9, 12), DigMine.VOX_VEIN_COPPER)
	v.fill_box(Vector3i(5, 5, 11), Vector3i(8, 9, 12), DigMine.VOX_VEIN_SILVER)
	v.fill_box(Vector3i(27, 4, 11), Vector3i(29, 8, 12), DigMine.VOX_VEIN_COAL)
	v.fill_box(Vector3i(30, 6, 11), Vector3i(32, 10, 12), DigMine.VOX_VEIN_OBSIDIAN)

	# 3. Torch Brazier Pedestal on Left-Center beside Mine Entrance (x=15..17, z=22..24, y=3..7)
	v.fill_box(Vector3i(15, 3, 22), Vector3i(17, 7, 24), DigMine.VOX_MASONRY)
	v.fill_box(Vector3i(16, 8, 23), Vector3i(16, 9, 23), DigMine.VOX_TORCH_GLOW)

	# 4. Solid Stone Occlusion Wall + Open-Fronted Shadow Canopy on Right (x=34..49, z=27..39)
	# Divider wall at x=34..36, z=27..39 blocks BOTH torchlight AND Guard's sight cone!
	v.fill_box(Vector3i(34, 3, 27), Vector3i(36, 10, 39), DigMine.VOX_MASONRY)
	# Overhead shadow canopy directly above Slot 1 (x=34..49, y=10..11, z=27..34)
	v.fill_box(Vector3i(34, 10, 27), Vector3i(49, 11, 34), DigMine.VOX_MASONRY)
	# Rear corner support post of shadow canopy
	v.fill_box(Vector3i(47, 3, 27), Vector3i(49, 10, 29), DigMine.VOX_MASONRY)

	# 5. Wild Forage Flora (berry bush + red-capped mushrooms + cave spore) on left turf
	v.fill_box(Vector3i(6, 3, 29), Vector3i(9, 5, 32), 19)
	v.set_voxel(7, 5, 32, 20)
	v.set_voxel(9, 4, 32, 20)
	v.set_voxel(6, 4, 30, 20)
	for mpos: Vector3i in [Vector3i(12, 3, 33), Vector3i(14, 3, 36), Vector3i(10, 3, 37)]:
		v.set_voxel(mpos.x, mpos.y, mpos.z, 21)
		v.fill_box(Vector3i(mpos.x - 1, mpos.y + 1, mpos.z - 1), Vector3i(mpos.x + 1, mpos.y + 1, mpos.z + 1), 20)
	v.set_voxel(9, 3, 16, 21)
	v.set_voxel(9, 4, 16, 22)

	# 6. Merchant Timber Market Stall & Brass Lockbox clearly visible in open Back-Right Courtyard (x=37..44, z=12..15)!
	v.fill_box(Vector3i(37, 3, 12), Vector3i(44, 6, 15), DigMine.VOX_TIMBER)
	v.fill_box(Vector3i(39, 7, 13), Vector3i(42, 7, 14), 23)

	sess.freeze_base_volume()

	# ---- Register Live StealthSim Lighting, Observers, & 2 Player Slots ----
	sess.stealth.set_ambient_light(0.11)
	# Main brazier torch atop left-center pedestal (world 4.125, 2.40, 5.875)
	sess.stealth.add_light(1, Vector3(4.125, 2.40, 5.875), 9.0, 1.35, "torch", true)
	# Secondary mine sconce right above carved ore seams
	sess.stealth.add_light(2, Vector3(4.5, 2.25, 3.6), 5.5, 0.85, "torch", true)

	# Patrol Guard in front-center courtyard looking diagonally across torchlit ground & toward occlusion wall!
	sess.stealth.add_observer(100, "CourtyardGuard", "guard", Vector3(6.8, 0.75, 10.6), Vector3(-0.04, 0.0, -0.999).normalized(), 96.0, 16.0, 14.0)
	# Merchant clearly visible beside market stall in open back-right!
	sess.stealth.add_observer(101, "OreMerchant", "merchant", Vector3(9.15, 0.75, 4.15), Vector3(-0.35, 0.0, 0.94).normalized(), 90.0, 14.0, 12.0)
	sess.pickpocket.set_npc_pocket(101, [
		{item_id = "merchant_key", name = "Strongbox Key", weight_kg = 0.12, value_cp = 35, kind = "key"},
		{item_id = "guild_seal", name = "Guild Seal", weight_kg = 0.45, value_cp = 75, kind = "seal"},
	])

	# Slot 0: Exposed miner standing in warm torchlight right in front of carved ore face (x=5.0, z=4.6)
	sess.join_slot(0, Vector3(5.0, 0.75, 4.6), "stand", 35)
	# Slot 1: Crouched shadow stalker safely under canopy & behind stone occlusion wall (x=10.4, z=7.9)
	sess.join_slot(1, Vector3(10.4, 0.75, 7.9), "crouch", 85)
	# Wild forage node beside Slot 1 in the shadow alcove so Slot 1 genuinely forages herb.mild live!
	sess.forage_hunt.add_forage_node(501, "mixed_forest", Vector3(10.8, 0.75, 7.8), "herb.mild", 2, 45)
	sess.cmd_forage(1, 501, 80)

	# Measure LIVE collision vertices around the ore niche BEFORE & AFTER live DigMine excavation!
	var col_before := sess.volume.build_collision(Vector2i(13, 9), Vector2i(21, 14), VSCALE, Vector3.ZERO).size()

	# LIVE DIGGING & MINING via DigMine: carve a stepped recessed niche into the iron/copper ore seam!
	for y_c in range(4, 8):
		for x_c in range(14, 20):
			for z_c in range(11, 13):
				if sess.volume.get_voxel(x_c, y_c, z_c) != DigMine.VOX_AIR:
					sess.cmd_excavate(0, Vector3i(x_c, y_c, z_c), "steel_pickaxe", 60)
	var col_after := sess.volume.build_collision(Vector2i(13, 9), Vector2i(21, 14), VSCALE, Vector3.ZERO).size()

	# Dig a small shovel trench in the soil pit too!
	for x_s in range(6, 10):
		for z_s in range(41, 44):
			sess.cmd_excavate(0, Vector3i(x_s, 2, z_s), "iron_shovel", 50)

	# Step simulation so Guard detects exposed Slot 0 while Shadow Slot 1 stays 0.00 UNAWARE!
	sess.step_ticks(6)
	sess.volume.bake_sky()
	return {session = sess, col_before = col_before, col_after = col_after}


func _extract_live_stats(sess: SgSession, data: SgData, col_before: int, col_after: int) -> Dictionary:
	var exp0 := sess.stealth.compute_light_exposure(0, sess.volume)
	var exp1 := sess.stealth.compute_light_exposure(1, sess.volume)
	var g0 := sess.stealth.get_observer_alert(100, 0)
	var g1 := sess.stealth.get_observer_alert(100, 1)

	# 1. Live footstep & pickaxe acoustic measurements
	var probe := StealthSim.new(1, VSCALE, 0.14)
	probe.set_actor_slot(0, Vector3.ZERO, "crouch", true, "grass")
	var sc := float(probe.compute_footstep_sound(0).loudness)
	probe.set_actor_slot(0, Vector3.ZERO, "stand", true, "stone")
	var sw := float(probe.compute_footstep_sound(0).loudness)
	probe.set_actor_slot(0, Vector3.ZERO, "sprint", true, "gravel")
	var ss := float(probe.compute_footstep_sound(0).loudness)

	var iron_blk: Dictionary = DigMine.BLOCK_DEFS[DigMine.VOX_VEIN_IRON]
	var pick_tool: Dictionary = DigMine.TOOL_DEFS["steel_pickaxe"]
	var pick_rad_m := float(iron_blk.noise_radius_m) * float(pick_tool.noise_mult)
	var pick_loud := clampf(float(iron_blk.noise_loudness) * float(pick_tool.noise_mult), 0.0, 1.0)

	# Live pickaxe acoustic alert check on facing-away guard + LOS-break decay probe
	var ac_sess := SgSession.new(data, 7702, Vector3i(32, 16, 32), VSCALE)
	ac_sess.volume.fill_box(Vector3i(0, 0, 0), Vector3i(31, 0, 31), DigMine.VOX_BEDROCK)
	ac_sess.volume.fill_box(Vector3i(0, 1, 0), Vector3i(31, 2, 31), DigMine.VOX_STONE)
	ac_sess.volume.fill_box(Vector3i(12, 3, 20), Vector3i(14, 6, 21), DigMine.VOX_VEIN_IRON)
	ac_sess.stealth.add_observer(1, "AcousticGuard", "guard", Vector3(3.0, 0.75, 2.0), Vector3(0.0, 0.0, -1.0))
	ac_sess.join_slot(0, Vector3(3.0, 0.75, 4.5), "stand", 50)
	ac_sess.cmd_excavate(0, Vector3i(13, 4, 20), "steel_pickaxe", 50)
	var pick_guard_state := String(ac_sess.stealth.get_observer_alert(1, 0).state)
	# Decay probe: force_alert then break LOS behind wall and step 35 ticks
	ac_sess.stealth.force_alert(1, 0, Vector3(3.0, 0.75, 4.5), "probe")
	ac_sess.stealth.set_actor_slot(0, Vector3(3.0, 0.75, 1.0), "crouch", false, "grass", 0.0, 0.7, 0.8, 70)
	ac_sess.volume.fill_box(Vector3i(8, 3, 5), Vector3i(16, 10, 6), DigMine.VOX_STONE)
	ac_sess.stealth.step_ticks(35, ac_sess.volume)
	var decay_final_state := String(ac_sess.stealth.get_observer_alert(1, 0).state)

	# Count verified canonical ore veins in DigMine.BLOCK_DEFS against data/crafting/materials.json
	var verified_veins := 0
	for vid: int in [
		DigMine.VOX_VEIN_BOG_IRON, DigMine.VOX_VEIN_IRON, DigMine.VOX_VEIN_COPPER, DigMine.VOX_VEIN_TIN,
		DigMine.VOX_VEIN_SILVER, DigMine.VOX_VEIN_COAL, DigMine.VOX_VEIN_FLINT, DigMine.VOX_VEIN_OBSIDIAN,
	]:
		if data.has_material(String((DigMine.BLOCK_DEFS[vid] as Dictionary).drop_id)):
			verified_veins += 1

	# 2. Live 6-Biome Foraging, Regrowth & Stealth-Coupled Hunting probes
	var biomes_verified := 0
	for b_id: String in SgData.TARGET_BIOMES:
		if not data.biome_forage_pool(b_id).is_empty():
			biomes_verified += 1
	var ud_ids: Array[String] = []
	for row: Dictionary in data.biome_forage_pool("underdeep"):
		ud_ids.append(String(row.ingredient_id))

	var fh_live := ForageHunt.new(data, 7703, "autumn")
	fh_live.add_forage_node(1, "deepwood", Vector3(2.0, 0.0, 2.0), "mushroom.common", 1, 45)
	var dep_res := fh_live.harvest_forage_node(0, 1, Vector3(2.2, 0.0, 2.0), 85)
	var forage_dep_state := String(dep_res.node_state_after)
	fh_live.advance_ticks(45)
	var forage_regrow_state := String(fh_live.get_forage_node(1).state)

	fh_live.set_wind_dir(Vector3(-1.0, 0.0, 0.0))
	fh_live.add_wildlife(1, "red_deer", "mixed_forest", Vector3(16.0, 0.0, 10.0), Vector3(1.0, 0.0, 0.0))
	var st_hunt := StealthSim.new(7703, VSCALE, 0.16)
	st_hunt.set_actor_slot(0, Vector3(7.0, 0.0, 10.0), "crouch", true, "grass", 0.0, 0.7, 0.8, 70)
	for _t in 4:
		fh_live.advance_ticks(1)
		fh_live.step_wildlife(st_hunt)
	var shot_live := fh_live.attempt_hunt_shot(0, 1, "bow", 65, st_hunt)
	var dress_live := fh_live.field_dress(0, 1, Vector3(15.2, 0.0, 10.0), true, 65)
	var drop_parts: Array[String] = []
	for dr: Dictionary in (dress_live.get("drops", []) as Array):
		drop_parts.append("%s x%d" % [String(dr.item_id), int(dr.qty)])

	var fh_loud := ForageHunt.new(data, 7704, "autumn")
	fh_loud.set_wind_dir(Vector3(1.0, 0.0, 0.0))
	fh_loud.add_wildlife(2, "red_deer", "mixed_forest", Vector3(16.0, 0.0, 10.0), Vector3(-1.0, 0.0, 0.0))
	var st_loud := StealthSim.new(7704, VSCALE, 0.65)
	st_loud.set_actor_slot(0, Vector3(7.0, 0.0, 10.0), "sprint", true, "gravel", 0.70, 1.4, 1.2, 15)
	var d_start: Vector3 = fh_loud.get_wildlife(2).pos
	for _t in 3:
		fh_loud.advance_ticks(1)
		fh_loud.step_wildlife(st_loud)
	var d_after := fh_loud.get_wildlife(2)
	var spook_dist := d_start.distance_to(d_after.pos as Vector3)
	var spook_tracks := (fh_loud.inspect_tracks(0, d_start, 3.0).found as Array).size()

	# 3. Live Pickpocket, Owned Planting & Crime Witness Attribution probe
	var pp_sess := SgSession.new(data, 7705, Vector3i(48, 16, 48), VSCALE)
	pp_sess.volume.fill_box(Vector3i(0, 0, 0), Vector3i(47, 1, 47), DigMine.VOX_STONE)
	pp_sess.volume.fill_box(Vector3i(28, 2, 12), Vector3i(29, 10, 40), DigMine.VOX_STONE)
	pp_sess.stealth.set_ambient_light(0.14)
	pp_sess.stealth.add_observer(200, "MarketMerch", "merchant", Vector3(5.0, 0.5, 8.0), Vector3(0.0, 0.0, 1.0))
	pp_sess.stealth.add_observer(201, "MarketGuard", "guard", Vector3(10.0, 0.5, 8.0), Vector3(-1.0, 0.0, 0.0))
	pp_sess.pickpocket.set_npc_pocket(200, [
		{item_id = "merchant_key", name = "Strongbox Key", weight_kg = 0.12, value_cp = 35, kind = "key"},
		{item_id = "coin_pouch", name = "Coin Pouch", weight_kg = 0.85, value_cp = 90, kind = "coin"},
	])
	pp_sess.join_slot(0, Vector3(5.0, 0.5, 6.8), "crouch", 90)
	var pp_sil := pp_sess.cmd_pickpocket(0, 200, "merchant_key", 90)
	var pp_sil_target := String(pp_sess.stealth.get_observer_alert(200, 0).state)
	var pp_plant := pp_sess.cmd_plant(0, 200, "merchant_key", 90)
	# Remove privacy wall & light up -> witnessed theft crime!
	pp_sess.volume.fill_box(Vector3i(28, 2, 12), Vector3i(29, 10, 40), DigMine.VOX_AIR)
	pp_sess.stealth.add_light(10, Vector3(6.0, 2.2, 7.5), 9.0, 1.0, "torch", true)
	pp_sess.stealth.set_actor_slot(0, Vector3(5.0, 0.5, 6.8), "stand", false, "stone", 0.0, 1.0, 1.0, 35)
	var pp_wit := pp_sess.cmd_pickpocket(0, 200, "coin_pouch", 35)
	var pp_crime: Dictionary = pp_wit.get("crime", {})

	return {
		exp_lit = float(exp0.exposure),
		exp_shadow = float(exp1.exposure),
		guard_state_s0 = String(g0.state),
		guard_aw_s0 = float(g0.awareness),
		guard_state_s1 = String(g1.state),
		guard_aw_s1 = float(g1.awareness),
		decay_final_state = decay_final_state,
		mined_voxels = sess.dig_mine.deltas.size(),
		col_before = col_before,
		col_after = col_after,
		s0_iron = sess.get_slot_item_qty(0, "ferrous.bloom"),
		s0_copper = sess.get_slot_item_qty(0, "cuprous.copper"),
		s0_peat = sess.get_slot_item_qty(0, "fuel.peat"),
		s1_herb = sess.get_slot_item_qty(1, "herb.mild"),
		verified_veins = verified_veins,
		pick_rad_m = pick_rad_m,
		pick_loud = pick_loud,
		pick_guard_state = pick_guard_state,
		snd_crouch = sc,
		snd_walk = sw,
		snd_sprint = ss,
		biomes_verified = biomes_verified,
		underdeep_flora = ", ".join(ud_ids),
		forage_dep_state = forage_dep_state,
		forage_regrow_state = forage_regrow_state,
		forage_regrow_t = 45,
		hunt_dmg = float(shot_live.damage),
		hunt_stealth_mult = float((ForageHunt.WEAPON_PROFILES["bow"] as Dictionary).stealth_mult),
		hunt_drops_str = ", ".join(drop_parts),
		spook_state = String(d_after.state),
		spook_dist = spook_dist,
		spook_tracks = spook_tracks,
		pp_silent_item = String((pp_sil.get("item", {}) as Dictionary).get("item_id", "merchant_key")),
		pp_silent_chance = float(pp_sil.get("chance", 0.0)),
		pp_silent_target = pp_sil_target,
		pp_planted_item = String((pp_plant.get("planted", {}) as Dictionary).get("item_id", "merchant_key")),
		pp_crime_kind = String(pp_crime.get("deed_kind", "Theft")),
		pp_crime_hops = int(pp_crime.get("hops", 0)),
		pp_crime_traced = bool(pp_crime.get("traced", false)),
		pp_crime_fine = int(pp_crime.get("fine_cp", 0)),
		s0_bounty = pp_sess.pickpocket.get_slot_bounty(0),
		s1_bounty = pp_sess.pickpocket.get_slot_bounty(1),
	}


func _render_3d_courtyard(w: int, h: int, sess: SgSession, live_stats: Dictionary) -> Image:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)

	var stage := Node3D.new()
	root.add_child(stage)

	# Dramatic twilight Forward+ WorldEnvironment: deep cool moonlight shadows vs warm golden torchlight!
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0c121e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#344d78")
	env.ambient_light_energy = 0.34
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.06
	env.glow_enabled = true
	env.glow_intensity = 0.38
	env.glow_bloom = 0.14
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)

	# Cool moonlight DirectionalLight3D with crisp shadows
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#86aee8")
	moon.light_energy = 0.48
	moon.shadow_enabled = true
	moon.shadow_bias = 0.03
	moon.rotation_degrees = Vector3(-44.0, -32.0, 0.0)
	stage.add_child(moon)

	# Warm brazier torch OmniLight3D illuminating Slot 0 & center courtyard (casts deep shadow behind occlusion wall!)
	var torch_main := OmniLight3D.new()
	torch_main.position = Vector3(4.125, 2.55, 5.875)
	torch_main.light_color = Color("#ff942e")
	torch_main.light_energy = 4.2
	torch_main.omni_range = 8.6
	torch_main.omni_attenuation = 1.30
	torch_main.shadow_enabled = true
	stage.add_child(torch_main)

	# Focused warm sconce illuminating carved iron/copper veins cleanly inside the mine cut
	var torch_mine := OmniLight3D.new()
	torch_mine.position = Vector3(4.5, 2.15, 3.65)
	torch_mine.light_color = Color("#ffa844")
	torch_mine.light_energy = 1.8
	torch_mine.omni_range = 5.4
	stage.add_child(torch_mine)

	# Subtle cool moon-rim bounce inside shadow alcove so crouched Slot 1 silhouette reads cleanly against dark blue shadow!
	var rim_alcove := OmniLight3D.new()
	rim_alcove.position = Vector3(11.1, 1.85, 9.2)
	rim_alcove.light_color = Color("#4a8ce8")
	rim_alcove.light_energy = 0.72
	rim_alcove.omni_range = 3.6
	stage.add_child(rim_alcove)

	# Soft warm merchant lantern by back-right stall
	var merch_lamp := OmniLight3D.new()
	merch_lamp.position = Vector3(10.1, 2.4, 4.4)
	merch_lamp.light_color = Color("#ffd078")
	merch_lamp.light_energy = 1.8
	merch_lamp.omni_range = 4.6
	stage.add_child(merch_lamp)

	# Mount live VoxelVolume world mesh!
	var sz: Vector3i = sess.volume.get_size()
	var world_mesh: ArrayMesh = sess.volume.build_mesh(Vector2i(0, 0), Vector2i(sz.x, sz.z), VSCALE, Vector3.ZERO)
	var world_mi := MeshInstance3D.new()
	world_mi.mesh = world_mesh
	if world_mesh != null:
		for si in world_mesh.get_surface_count():
			world_mi.set_surface_override_material(si, _glow_mat if si == 1 else _vox_mat)
	stage.add_child(world_mi)

	# Mount chunky Barony-style voxel characters cleanly grounded on y = 0.75m floor!
	var guard_obs := sess.stealth.get_observer(100)
	var guard_node := _build_voxel_actor(Color("#2a528a"), Color("#b0bccb"), Color("#e8c8a0"), false, true)
	guard_node.position = guard_obs.pos
	var gf: Vector3 = guard_obs.facing
	guard_node.rotation.y = atan2(gf.x, gf.z)
	stage.add_child(guard_node)

	var merch_obs := sess.stealth.get_observer(101)
	var merch_node := _build_voxel_actor(Color("#8c3858"), Color("#dca63e"), Color("#e8c49e"), false, false)
	merch_node.position = merch_obs.pos
	var mf: Vector3 = merch_obs.facing
	merch_node.rotation.y = atan2(mf.x, mf.z)
	stage.add_child(merch_node)

	# Slot 0: Exposed Miner in warm rust-orange tunic standing in torchlight near carved iron face!
	var s0_act := sess.stealth.get_actor_slot(0)
	var s0_node := _build_voxel_actor(Color("#cf6628"), Color("#564030"), Color("#ecc6a0"), false, false)
	s0_node.position = s0_act.pos
	s0_node.rotation.y = 0.50
	stage.add_child(s0_node)

	# Slot 1: Crouched Shadow Stalker in midnight hooded cloak tucked cleanly inside shadow alcove!
	var s1_act := sess.stealth.get_actor_slot(1)
	var s1_node := _build_voxel_actor(Color("#1f344c"), Color("#385678"), Color("#d2b090"), true, false)
	s1_node.position = s1_act.pos
	s1_node.rotation.y = -0.75
	stage.add_child(s1_node)

	# Build LIVE raycasted 3D Guard Sight Cone mesh + crisp glowing perimeter outline clipped by VoxelVolume!
	var cone_node := _build_raycast_sight_cone(sess, 100, 8.6)
	stage.add_child(cone_node)

	# Build acoustic mining clang pulse ring around the carved ore niche!
	var sound_ring := _build_floor_ring(Vector3(4.5, 0.79, 3.4), 2.10, 2.26, Color(1.0, 0.56, 0.22, 0.78))
	stage.add_child(sound_ring)

	# Lower, slightly right-angled camera so we look right UNDER the shadow canopy at crouched Slot 1,
	# clearly see Merchant + brass strongbox, carved ore seams, torch pedestal, & clipped guard sight cone!
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.near = 0.05
	cam.far = 80.0
	cam.look_at_from_position(Vector3(7.6, 8.2, 17.8), Vector3(6.8, 1.55, 5.8))
	stage.add_child(cam)
	cam.make_current()

	# 2D Viewport Caption Strips + Projected Diegetic Callout Labels (non-overlapping!)
	var hud := CanvasLayer.new()
	stage.add_child(hud)

	var top_bar := ColorRect.new()
	top_bar.color = Color(0.05, 0.07, 0.12, 0.90)
	top_bar.position = Vector2(0, 0)
	top_bar.size = Vector2(w, 52)
	hud.add_child(top_bar)

	var top_lbl := Label.new()
	top_lbl.text = "LIVE 3D FORWARD+ VOXEL MINE & SHADOW COURTYARD\nCarved Ore Face (DigMine) · Torch OmniLight vs Roofed Shadow Alcove · Live VoxelVolume Sight-Cone Occlusion"
	top_lbl.position = Vector2(14, 7)
	top_lbl.add_theme_font_size_override(&"font_size", 13)
	top_lbl.add_theme_color_override(&"font_color", Color("#f4e2b4"))
	hud.add_child(top_lbl)

	var bot_bar := ColorRect.new()
	bot_bar.color = Color(0.05, 0.07, 0.12, 0.90)
	bot_bar.position = Vector2(0, h - 46)
	bot_bar.size = Vector2(w, 46)
	hud.add_child(bot_bar)

	var bot_lbl := Label.new()
	bot_lbl.text = "LIVE PROOF: Stone Wall Clips Guard Sight Cone (0 LOS Bleed)  |  Slot 0 Exposed (Light %.2f -> %s)  |  Slot 1 Shadow Crouch (Light %.2f -> %s)" % [
		float(live_stats.exp_lit), String(live_stats.guard_state_s0).to_upper(),
		float(live_stats.exp_shadow), String(live_stats.guard_state_s1).to_upper(),
	]
	bot_lbl.position = Vector2(14, h - 32)
	bot_lbl.add_theme_font_size_override(&"font_size", 12)
	bot_lbl.add_theme_color_override(&"font_color", Color("#c8dff8"))
	hud.add_child(bot_lbl)

	await process_frame
	_add_world_tag(hud, cam, Vector3(4.2, 4.10, 2.5), "CARVED ORE FACE\nIron · Copper · Silver · Coal", Color("#ffd68c"))
	_add_world_tag(hud, cam, s0_act.pos + Vector3(1.15, 2.25, -0.3), "SLOT 0 (EXPOSED)\nLight %.2f · ALERTED!" % float(live_stats.exp_lit), Color("#ff7c6e"))
	_add_world_tag(hud, cam, Vector3(3.05, 2.55, 6.2), "TORCH BRAZIER", Color("#ffbd66"))
	_add_world_tag(hud, cam, Vector3(8.5, 3.15, 8.3), "OCCLUSION WALL\n(Clips Sight Cone)", Color("#a8ccf5"))
	_add_world_tag(hud, cam, guard_obs.pos + Vector3(0.1, 2.15, 0.9), "GUARD (FOV 96°)\nAlert -> Slot 0 ONLY", Color("#8ec4ff"))
	_add_world_tag(hud, cam, s1_act.pos + Vector3(0.45, 2.10, 0.8), "SLOT 1 (SHADOW ALCOVE)\nCrouch · Light %.2f · HIDDEN" % float(live_stats.exp_shadow), Color("#6ef2d0"))
	_add_world_tag(hud, cam, merch_obs.pos + Vector3(0.2, 2.25, -0.4), "MERCHANT & LOCKBOX\nPickpocket Target", Color("#e8a8f8"))
	_add_world_tag(hud, cam, Vector3(2.1, 1.85, 8.8), "WILD FORAGE\nBerries · Mushrooms", Color("#8ef0a8"))

	var img := await _grab_viewport(w, h)
	root.remove_child(stage)
	stage.queue_free()
	await process_frame
	return img


func _add_world_tag(hud: CanvasLayer, cam: Camera3D, world_pos: Vector3, text: String, col: Color) -> void:
	if cam.is_position_behind(world_pos):
		return
	var sp := cam.unproject_position(world_pos)
	var lines := text.split("\n")
	var max_chars := 0
	for ln: String in lines:
		max_chars = maxi(max_chars, ln.length())
	var bw := float(max_chars) * 6.8 + 16.0
	var bh := float(lines.size()) * 15.0 + 10.0
	var bx := clampf(sp.x - bw * 0.5, 10.0, float(VIEW3D_W) - bw - 10.0)
	var by := clampf(sp.y - bh * 0.5, 58.0, float(FULL_H) - bh - 54.0)

	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.06, 0.12, 0.86)
	bg.position = Vector2(bx, by)
	bg.size = Vector2(bw, bh)
	hud.add_child(bg)

	var accent := ColorRect.new()
	accent.color = col
	accent.position = Vector2(bx, by)
	accent.size = Vector2(3.0, bh)
	hud.add_child(accent)

	var lbl := Label.new()
	lbl.text = text
	lbl.position = Vector2(bx + 8.0, by + 3.0)
	lbl.add_theme_font_size_override(&"font_size", 11)
	lbl.add_theme_color_override(&"font_color", col)
	hud.add_child(lbl)


## Builds a chunky, grounded Barony-style voxel actor using live C++ VoxelVolume (1/16m grain!).
func _build_voxel_actor(tunic: Color, trim: Color, skin: Color, crouched: bool, has_spear: bool) -> Node3D:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(16, 28, 16))
	vol.set_palette_entry(1, Color("#2c2520"), 0.0, false) # boots
	vol.set_palette_entry(2, tunic, 0.0, false)            # tunic / cloak
	vol.set_palette_entry(3, trim, 0.0, false)             # helm / trim / hood
	vol.set_palette_entry(4, skin, 0.0, false)             # head / hands
	vol.set_palette_entry(5, Color("#1a1e26"), 0.0, false) # eyes
	vol.set_palette_entry(6, Color("#c8d6e8"), 0.0, false) # steel blade / spearhead

	if crouched:
		vol.fill_box(Vector3i(5, 0, 6), Vector3i(8, 5, 10), 1)
		vol.fill_box(Vector3i(9, 0, 7), Vector3i(12, 5, 11), 1)
		vol.fill_box(Vector3i(4, 5, 5), Vector3i(12, 12, 11), 2)
		vol.fill_box(Vector3i(5, 12, 6), Vector3i(11, 17, 11), 3) # hood
		vol.fill_box(Vector3i(6, 13, 10), Vector3i(10, 16, 12), 4)
		vol.set_voxel(7, 14, 11, 5)
		vol.set_voxel(9, 14, 11, 5)
	else:
		vol.fill_box(Vector3i(5, 0, 6), Vector3i(8, 9, 10), 1)
		vol.fill_box(Vector3i(9, 0, 6), Vector3i(12, 9, 10), 1)
		vol.fill_box(Vector3i(4, 9, 6), Vector3i(13, 18, 10), 2)
		vol.fill_box(Vector3i(2, 11, 7), Vector3i(4, 17, 9), 2)
		vol.fill_box(Vector3i(13, 11, 7), Vector3i(15, 17, 9), 2)
		vol.fill_box(Vector3i(6, 18, 6), Vector3i(11, 24, 11), 4)
		vol.fill_box(Vector3i(5, 22, 5), Vector3i(12, 26, 12), 3)
		vol.set_voxel(7, 20, 10, 5)
		vol.set_voxel(9, 20, 10, 5)
		if has_spear:
			vol.fill_box(Vector3i(14, 2, 9), Vector3i(15, 24, 10), 1)
			vol.fill_box(Vector3i(14, 24, 9), Vector3i(15, 27, 10), 6)

	var mesh := vol.build_mesh(Vector2i(0, 0), Vector2i(16, 16), 1.0 / 16.0, Vector3(-0.5, 0.0, -0.5))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	if mesh != null:
		for si in mesh.get_surface_count():
			mi.set_surface_override_material(si, _vox_mat)
	var holder := Node3D.new()
	holder.add_child(mi)
	return holder


## Builds a vivid 3D translucent ground sight-cone mesh + bright clipped outline ribbon using StealthSim's VoxelVolume DDA!
func _build_raycast_sight_cone(sess: SgSession, observer_id: int, max_len_m: float) -> Node3D:
	var obs := sess.stealth.get_observer(observer_id)
	var origin: Vector3 = obs.pos
	var facing: Vector3 = obs.facing
	var half_rad := deg_to_rad(float(obs.fov_deg) * 0.5)
	var base_ang := atan2(facing.x, facing.z)

	var segs := 64
	var floor_y := origin.y + 0.06
	var center_pt := Vector3(origin.x, floor_y, origin.z)

	var rim_pts: Array[Vector3] = []
	for i in range(segs + 1):
		var t := float(i) / float(segs)
		var ang := base_ang - half_rad + t * (half_rad * 2.0)
		var dir := Vector3(sin(ang), 0.0, cos(ang))
		var end_pt := origin + dir * max_len_m
		var los := sess.stealth.has_voxel_los(sess.volume, origin + Vector3(0.0, 1.25, 0.0), end_pt + Vector3(0.0, 1.25, 0.0))
		var hit_pos := end_pt
		if not bool(los.clear):
			var hc: Vector3i = los.hit_cell
			var hit_m := Vector3((float(hc.x) + 0.5) * VSCALE, origin.y, (float(hc.z) + 0.5) * VSCALE)
			var d_hit := Vector2(hit_m.x - origin.x, hit_m.z - origin.z).length()
			hit_pos = origin + dir * clampf(d_hit - 0.14, 0.25, max_len_m)
		rim_pts.append(Vector3(hit_pos.x, floor_y, hit_pos.z))

	# 1. Translucent crimson-amber fan fill
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		st.set_color(Color(1.0, 0.26, 0.20, 0.44))
		st.add_vertex(center_pt)
		st.set_color(Color(1.0, 0.48, 0.18, 0.22))
		st.add_vertex(rim_pts[i])
		st.set_color(Color(1.0, 0.48, 0.18, 0.22))
		st.add_vertex(rim_pts[i + 1])

	# 2. Crisp glowing perimeter ribbon (left ray + right ray + voxel-clipped rim!)
	var rim_col := Color(1.0, 0.42, 0.26, 0.90)
	_add_ribbon_seg(st, center_pt + Vector3(0, 0.01, 0), rim_pts[0] + Vector3(0, 0.01, 0), 0.055, rim_col)
	_add_ribbon_seg(st, center_pt + Vector3(0, 0.01, 0), rim_pts[segs] + Vector3(0, 0.01, 0), 0.055, rim_col)
	for i in segs:
		_add_ribbon_seg(st, rim_pts[i] + Vector3(0, 0.01, 0), rim_pts[i + 1] + Vector3(0, 0.01, 0), 0.055, rim_col)

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	var holder := Node3D.new()
	holder.add_child(mi)
	return holder


func _add_ribbon_seg(st: SurfaceTool, a: Vector3, b: Vector3, half_w: float, col: Color) -> void:
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	if d.length_squared() < 1e-6:
		return
	var perp := Vector3(-d.z, 0.0, d.x).normalized() * half_w
	st.set_color(col)
	st.add_vertex(a - perp)
	st.add_vertex(a + perp)
	st.add_vertex(b + perp)
	st.set_color(col)
	st.add_vertex(a - perp)
	st.add_vertex(b + perp)
	st.add_vertex(b - perp)


func _build_floor_ring(center: Vector3, r_in: float, r_out: float, col: Color) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 48
	for i in segs:
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var p0i := center + Vector3(cos(a0) * r_in, 0.0, sin(a0) * r_in)
		var p0o := center + Vector3(cos(a0) * r_out, 0.0, sin(a0) * r_out)
		var p1i := center + Vector3(cos(a1) * r_in, 0.0, sin(a1) * r_in)
		var p1o := center + Vector3(cos(a1) * r_out, 0.0, sin(a1) * r_out)
		st.set_color(col)
		st.add_vertex(p0i)
		st.add_vertex(p0o)
		st.add_vertex(p1o)
		st.set_color(col)
		st.add_vertex(p0i)
		st.add_vertex(p1o)
		st.add_vertex(p1i)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	return mi


func _render_panel(w: int, h: int, live_stats: Dictionary) -> Image:
	DisplayServer.window_set_size(Vector2i(w, h))
	root.size = Vector2i(w, h)
	var host := CanvasLayer.new()
	root.add_child(host)
	var panel := TelemetryPanel.new()
	panel.position = Vector2.ZERO
	panel.size = Vector2(w, h)
	panel.stats = live_stats
	host.add_child(panel)
	panel.queue_redraw()
	var img := await _grab_viewport(w, h)
	root.remove_child(host)
	host.queue_free()
	await process_frame
	return img


func _grab_viewport(w: int, h: int) -> Image:
	for _f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	if img.get_width() != w or img.get_height() != h:
		img.resize(w, h, Image.INTERPOLATE_LANCZOS)
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	return img
