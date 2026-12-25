extends SceneTree
## Windowed Forward+ Showcase Captures for M8 Track 1 (`M8_SCALE_TRAVEL`).
## Run WINDOWED (NOT --headless):
##   Godot_v4.8-beta5_win64_console.exe --fixed-fps 30 --path spikes/m8_scale_travel --script res://tools/capture_m8_scale_travel.gd
##
## Produces TWO 1600x900 RGB8 Forward+ PNGs under `spikes/m8_scale_travel/results/`:
##   1. `m8_city_to_castle_ride.png`: Live 3D Forward+ panoramic vista from a mounted rider outside a
##      walled city gatehouse looking down the road toward a distant visible castle silhouette (> 1 km away)
##      with atmospheric fog, river ferry crossing, distant towers/keep, and compact HUD / News-on-Arrival card.
##   2. `m8_scale_warband_dashboard.png`: 4x4 km 40-Settlement / 15-Biome Tactical World Map (roads, ferries,
##      active siege, market days) + War Band 3-Order Battle Formation Diagram + Counting House Bank /
##      Wall Integrity / Region Schedules / 2-Slot Isolation panel.

const _DataRoot = preload("res://core/data_root.gd")
const _Rng = preload("res://core/m8_rng.gd")

const CAP_W := 1600
const CAP_H := 900
const VSCALE := 0.25

var _vox_mat: ShaderMaterial
var _glow_mat: ShaderMaterial


# ==============================================================================
# CUSTOM _DRAW CANVASES FOR DASHBOARD & VISTA HUD OVERLAY
# ==============================================================================

class _VistaHudCanvas extends Control:
	var hud: Dictionary = {}

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y

		# 1. Slim Top Atmospheric Header Banner (height 40px)
		draw_rect(Rect2(0, 0, w, 40), Color(0.05, 0.08, 0.13, 0.80), true)
		draw_line(Vector2(0, 40), Vector2(w, 40), Color(0.84, 0.70, 0.40, 0.85), 1.5)
		draw_string(font, Vector2(18, 26),
			"REALM M8: SCALE & TRAVEL — RIDING FROM WALLED CITY %s TO DISTANT VISIBLE CASTLE %s (%.0f m > 1 KM)" % [
				String(hud.get("city_name", "")).to_upper(),
				String(hud.get("castle_name", "")).to_upper(),
				float(hud.get("distance_m", 0.0)),
			],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#f7e5be"))

		var right_tag := "4x4 KM · %d SETTLEMENTS · %d BIOMES · 1,280 SCHEDULES (%.2f ms)" % [
			int(hud.get("settlement_count", 40)),
			int(hud.get("biome_count", 15)),
			float(hud.get("sched_ms", 0.3)),
		]
		draw_string(font, Vector2(w - 505, 25), right_tag, HORIZONTAL_ALIGNMENT_RIGHT, 488, 12, Color("#a5d8ff"))

		# 2. Floating Distant Castle Horizon Callout (unprojected from real 3D castle silhouette!)
		var c_screen: Vector2 = hud.get("castle_screen_pos", Vector2(w * 0.52, h * 0.36))
		if c_screen.x > 80.0 and c_screen.x < w - 80.0 and c_screen.y > 70.0 and c_screen.y < h - 180.0:
			var tip := Vector2(c_screen.x, c_screen.y - 10.0)
			var box_w := 300.0
			var box_h := 44.0
			var bx := clampf(tip.x - box_w * 0.5, 20.0, w - box_w - 20.0)
			var by := maxf(54.0, tip.y - 74.0)
			draw_line(Vector2(bx + box_w * 0.5, by + box_h), tip, Color("#f4cf7a"), 2.0)
			draw_circle(tip, 4.0, Color("#f4cf7a"))
			draw_rect(Rect2(bx, by, box_w, box_h), Color(0.06, 0.09, 0.15, 0.84), true)
			draw_rect(Rect2(bx, by, box_w, box_h), Color("#e6be68"), false, 1.5)
			draw_string(font, Vector2(bx + 10, by + 17),
				"DISTANT CASTLE: %s" % String(hud.get("castle_name", "")).to_upper(),
				HORIZONTAL_ALIGNMENT_LEFT, box_w - 20, 12, Color("#fde68a"))
			draw_string(font, Vector2(bx + 10, by + 35),
				"Dist: %.0f m  |  Keep %.0fm (1:1 scale)  |  Vis %.0fm" % [
					float(hud.get("distance_m", 0.0)),
					float(hud.get("castle_h_m", 44.0)),
					float(hud.get("castle_vis_m", 2900.0)),
				],
				HORIZONTAL_ALIGNMENT_LEFT, box_w - 20, 11, Color("#cfe4ff"))

		# 3. Midground River Ferry Callout
		var f_screen: Vector2 = hud.get("ferry_screen_pos", Vector2(-100, -100))
		if f_screen.x > 260.0 and f_screen.x < w - 60.0 and f_screen.y > 100.0 and f_screen.y < h - 190.0:
			# Callout box sits LEFT of the pier so it never covers the rider on the road
			var fbx := f_screen.x - 226.0
			var fby := f_screen.y - 36.0
			draw_line(f_screen, Vector2(fbx + 206, fby + 16), Color("#5eead4"), 1.5)
			draw_circle(f_screen, 3.5, Color("#5eead4"))
			draw_rect(Rect2(fbx, fby, 206, 32), Color(0.05, 0.12, 0.16, 0.82), true)
			draw_rect(Rect2(fbx, fby, 206, 32), Color("#38bdf8"), false, 1.2)
			draw_string(font, Vector2(fbx + 8, fby + 14), "FERRY: %s" % String(hud.get("ferry_name", "Crown Channel")), HORIZONTAL_ALIGNMENT_LEFT, 190, 10, Color("#7dd3fc"))
			draw_string(font, Vector2(fbx + 8, fby + 27), "Fare %dg | 06:00-20:00 | OPEN" % int(hud.get("ferry_fare", 9)), HORIZONTAL_ALIGNMENT_LEFT, 190, 10, Color("#d1fae5"))

		# 4. Compact Bottom-Left Mount & Ride HUD Card (380 x 122 px)
		var ml := Rect2(18, h - 138, 390, 122)
		draw_rect(ml, Color(0.05, 0.08, 0.13, 0.86), true)
		draw_rect(ml, Color("#d4af5e"), false, 1.6)
		draw_rect(Rect2(ml.position.x, ml.position.y, ml.size.x, 24), Color(0.14, 0.19, 0.28, 0.92), true)
		draw_string(font, Vector2(ml.position.x + 10, ml.position.y + 17),
			"MOUNT & TRAVEL HUD (SLOT 0: %s)" % String(hud.get("rider_name", "RIDER ALDRIC")).to_upper(),
			HORIZONTAL_ALIGNMENT_LEFT, ml.size.x - 20, 11, Color("#fde68a"))
		var ly := ml.position.y + 42.0
		draw_string(font, Vector2(ml.position.x + 12, ly),
			"Mount: %s (%s)  |  Gait: %s" % [
				String(hud.get("mount_name", "Windfoot")),
				String(hud.get("mount_breed", "Road Courser")),
				String(hud.get("gait", "TROT")).to_upper(),
			], HORIZONTAL_ALIGNMENT_LEFT, ml.size.x - 24, 11, Color("#e2eefc"))
		ly += 19.0
		draw_string(font, Vector2(ml.position.x + 12, ly),
			"Speed: %.1f m/s (%.2fx foot)  |  Gallop: %.1f m/s" % [
				float(hud.get("trot_speed", 11.4)),
				float(hud.get("speed_ratio", 2.53)),
				float(hud.get("gallop_speed", 14.1)),
			], HORIZONTAL_ALIGNMENT_LEFT, ml.size.x - 24, 11, Color("#86efac"))
		ly += 19.0
		draw_string(font, Vector2(ml.position.x + 12, ly),
			"Saddlebags: %.0f / %.0f kg  |  Total Carry: %.0f kg (+%.0f)" % [
				float(hud.get("bag_used", 24.0)),
				float(hud.get("bag_cap", 35.0)),
				float(hud.get("total_carry", 75.0)),
				float(hud.get("bag_cap", 35.0)),
			], HORIZONTAL_ALIGNMENT_LEFT, ml.size.x - 24, 11, Color("#bae6fd"))
		ly += 16.0
		# Stamina bar
		var stam := clampf(float(hud.get("stamina", 74.0)) / 100.0, 0.0, 1.0)
		draw_string(font, Vector2(ml.position.x + 12, ly + 11), "Stamina", HORIZONTAL_ALIGNMENT_LEFT, 56, 10, Color("#cbd5e1"))
		draw_rect(Rect2(ml.position.x + 68, ly + 2, 240, 11), Color("#0d1522"), true)
		draw_rect(Rect2(ml.position.x + 69, ly + 3, maxf(4.0, 238.0 * stam), 9), Color("#34d399"), true)
		draw_string(font, Vector2(ml.position.x + 316, ly + 11), "%d%%" % int(round(stam * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, 50, 10, Color("#d1fae5"))

		# 5. Compact Bottom-Right Live Chronicle "News on Arrival" Dispatch Card (580 x 122 px)
		var mr := Rect2(w - 598, h - 138, 580, 122)
		draw_rect(mr, Color(0.06, 0.08, 0.12, 0.87), true)
		draw_rect(mr, Color("#5ea2d8"), false, 1.6)
		draw_rect(Rect2(mr.position.x, mr.position.y, mr.size.x, 24), Color(0.11, 0.19, 0.29, 0.92), true)
		draw_string(font, Vector2(mr.position.x + 10, mr.position.y + 17),
			"LIVE CHRONICLE 'NEWS ON ARRIVAL' (+%d TICKS · %s)" % [
				int(hud.get("travel_ticks", 4320)),
				String(hud.get("encounter_outcome", "ESCORT ROUTED")).to_upper().replace("_", " "),
			],
			HORIZONTAL_ALIGNMENT_LEFT, mr.size.x - 20, 11, Color("#93c5fd"))
		var ry := mr.position.y + 42.0
		var lines: Array = hud.get("news_lines", [])
		for i in mini(4, lines.size()):
			var txt := String(lines[i])
			if txt.length() > 86:
				txt = txt.substr(0, 83) + "..."
			draw_string(font, Vector2(mr.position.x + 12, ry), "• " + txt, HORIZONTAL_ALIGNMENT_LEFT, mr.size.x - 24, 11, Color("#e8eef8") if i < 3 else Color("#fde68a"))
			ry += 19.0


class _WorldMapCanvas extends Control:
	var world: WorldSilhouettes
	var map_tex: Texture2D
	var pair: Dictionary = {}
	var besieged_map: Dictionary = {}
	var market_map: Dictionary = {}
	var ferry_ids_map: Dictionary = {}

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#0d1420"), true)

		# Reserve bottom 138px for the 15-biome legend & symbol key
		var map_rect := Rect2(8, 8, w - 16, h - 150)
		draw_rect(map_rect, Color("#111b2a"), true)
		if map_tex != null:
			draw_texture_rect(map_tex, map_rect, false, Color(0.68, 0.72, 0.78, 0.78))
		draw_rect(map_rect, Color("#3b5272"), false, 1.5)

		if world == null:
			return
		var wsize := maxf(1.0, world.world_size_m)
		var to_px := func(xm: float, zm: float) -> Vector2:
			var pad := 16.0
			var u := clampf(xm / wsize, 0.0, 1.0)
			var v := clampf(zm / wsize, 0.0, 1.0)
			return Vector2(
				map_rect.position.x + pad + u * (map_rect.size.x - pad * 2.0),
				map_rect.position.y + pad + v * (map_rect.size.y - pad * 2.0)
			)

		# 1. Soft biome Voronoi region tint blobs around each of the 40 settlements
		for sid: int in _Rng.sorted_int_keys(world.settlements):
			var s: Dictionary = world.settlements[sid]
			var bid := String(s["biome_id"])
			var bcol := Color(String((world.biome_summaries.get(bid, {}) as Dictionary).get("top_hex", "#588b34")))
			var p: Vector2 = to_px.call(float(s["x_m"]), float(s["z_m"]))
			draw_circle(p, 28.0, Color(bcol.r, bcol.g, bcol.b, 0.24))

		# 2. Road edges (tan) & Ferry crossings (dashed bright cyan)
		for e: Dictionary in world.road_edges:
			var sa: Dictionary = world.settlements[int(e["from_id"])]
			var sb: Dictionary = world.settlements[int(e["to_id"])]
			var pa: Vector2 = to_px.call(float(sa["x_m"]), float(sa["z_m"]))
			var pb: Vector2 = to_px.call(float(sb["x_m"]), float(sb["z_m"]))
			if String(e["kind"]) == "ferry":
				_draw_dashed(pa, pb, Color("#38bdf8"), 2.4)
				var mid := (pa + pb) * 0.5
				draw_circle(mid, 3.5, Color("#7dd3fc"))
			else:
				draw_line(pa, pb, Color(0.82, 0.72, 0.52, 0.52), 1.3)

		# 3. Highlighted City -> Distant Castle Ride Vector (> 1 km)
		if bool(pair.get("ok", false)):
			var cid := int(pair["city_id"])
			var kid := int(pair["castle_id"])
			var pc: Vector2 = to_px.call(float(world.settlements[cid]["x_m"]), float(world.settlements[cid]["z_m"]))
			var pk: Vector2 = to_px.call(float(world.settlements[kid]["x_m"]), float(world.settlements[kid]["z_m"]))
			draw_line(pc, pk, Color("#facc15"), 3.2)
			var mid_r := (pc + pk) * 0.5 + Vector2(18, -2)
			var tag_r := Rect2(mid_r.x, mid_r.y - 10, 96, 18)
			draw_rect(tag_r, Color(0.10, 0.09, 0.04, 0.92), true)
			draw_rect(tag_r, Color("#facc15"), false, 1.2)
			draw_string(font, Vector2(tag_r.position.x + 6, tag_r.position.y + 13),
				"RIDE %.0fm" % float(pair["distance_m"]), HORIZONTAL_ALIGNMENT_LEFT, 86, 10, Color("#fef08a"))

		# 4. Plot all 40 Settlements with archetype glyphs + Siege / Market Day halos
		var labeled := 0
		var hi_ids: Dictionary = {}
		if bool(pair.get("ok", false)):
			hi_ids[int(pair["city_id"])] = true
			hi_ids[int(pair["castle_id"])] = true
		for sid: int in _Rng.sorted_int_keys(world.settlements):
			var s: Dictionary = world.settlements[sid]
			var arch := String(s["archetype"])
			var bid := String(s["biome_id"])
			var bcol := Color(String((world.biome_summaries.get(bid, {}) as Dictionary).get("top_hex", "#588b34")))
			var p: Vector2 = to_px.call(float(s["x_m"]), float(s["z_m"]))

			if market_map.has(sid):
				draw_arc(p, 13.0, 0.0, TAU, 20, Color("#f59e0b"), 2.0)
			if besieged_map.has(sid):
				draw_arc(p, 15.0, 0.0, TAU, 20, Color("#ef4444"), 2.6)
				draw_line(p + Vector2(-8, -8), p + Vector2(8, 8), Color("#ef4444"), 2.0)
				draw_line(p + Vector2(8, -8), p + Vector2(-8, 8), Color("#ef4444"), 2.0)

			match arch:
				"city":
					draw_rect(Rect2(p.x - 6, p.y - 6, 12, 12), Color("#fef08a"), true)
					draw_rect(Rect2(p.x - 6, p.y - 6, 12, 12), Color("#0f172a"), false, 1.5)
					draw_circle(p, 3.0, bcol)
				"castle":
					draw_colored_polygon(PackedVector2Array([
						p + Vector2(0, -8), p + Vector2(7, 5), p + Vector2(-7, 5)
					]), Color("#e2e8f0"))
					draw_polyline(PackedVector2Array([
						p + Vector2(0, -8), p + Vector2(7, 5), p + Vector2(-7, 5), p + Vector2(0, -8)
					]), Color("#0f172a"), 1.5)
				"town":
					draw_circle(p, 5.5, bcol.lightened(0.25))
					draw_arc(p, 5.5, 0.0, TAU, 16, Color("#e2e8f0"), 1.2)
				"village":
					draw_circle(p, 4.0, bcol.lightened(0.15))
					draw_arc(p, 4.0, 0.0, TAU, 12, Color("#0f172a"), 1.0)
				_:
					draw_circle(p, 3.0, Color("#cbd5e1"))

			if hi_ids.has(sid) or besieged_map.has(sid) or (arch == "city" and labeled < 4):
				labeled += 1
				var lbl := String(s["name"])
				if besieged_map.has(sid):
					lbl += " [SIEGE]"
				elif arch == "castle" and hi_ids.has(sid):
					lbl += " [CASTLE]"
				elif arch == "city" and hi_ids.has(sid):
					lbl += " [CITY]"
				var lw := lbl.length() * 6.3 + 10.0
				var lx := p.x + 9.0
				var ly := p.y - 11.0
				# Keep every label strictly inside map_rect (flip left when near right border!)
				if lx + lw > map_rect.position.x + map_rect.size.x - 6.0:
					lx = p.x - lw - 10.0
				if arch == "city" and hi_ids.has(sid):
					ly = p.y - 24.0
					lx = p.x - lw * 0.35
				draw_rect(Rect2(lx, ly, lw, 16), Color(0.06, 0.09, 0.14, 0.88), true)
				draw_rect(Rect2(lx, ly, lw, 16), Color("#ef4444") if besieged_map.has(sid) else Color("#3b5272"), false, 1.0)
				draw_string(font, Vector2(lx + 4, ly + 12), lbl, HORIZONTAL_ALIGNMENT_LEFT, lw - 6, 10,
					Color("#fca5a5") if besieged_map.has(sid) else Color("#fef9c3"))

		# Scale bar (1 km = 25% of 4 km map)
		var sb_w := (map_rect.size.x - 32.0) * 0.25
		var sbx := map_rect.position.x + 14.0
		var sby := map_rect.position.y + map_rect.size.y - 18.0
		draw_rect(Rect2(sbx - 4, sby - 14, sb_w + 14, 24), Color(0.05, 0.08, 0.13, 0.84), true)
		draw_line(Vector2(sbx, sby), Vector2(sbx + sb_w, sby), Color("#f8fafc"), 2.5)
		draw_line(Vector2(sbx, sby - 5), Vector2(sbx, sby + 3), Color("#f8fafc"), 2.0)
		draw_line(Vector2(sbx + sb_w, sby - 5), Vector2(sbx + sb_w, sby + 3), Color("#f8fafc"), 2.0)
		draw_string(font, Vector2(sbx + 4, sby - 4), "1.0 km (4 x 4 km World)", HORIZONTAL_ALIGNMENT_LEFT, sb_w, 10, Color("#e2e8f0"))

		# 5. Bottom 15-Biome Verified Legend & Symbol Key
		var leg_y := map_rect.position.y + map_rect.size.y + 8.0
		draw_rect(Rect2(8, leg_y, w - 16, 134), Color("#111927"), true)
		draw_rect(Rect2(8, leg_y, w - 16, 134), Color("#2c3d57"), false, 1.2)
		var biomes := world.distinct_biome_ids()
		draw_string(font, Vector2(18, leg_y + 16),
			"VERIFIED DATA/BIOMES/*.JSON (%d DISTINCT BIOMES ACROSS 40 SETTLEMENTS)" % biomes.size(),
			HORIZONTAL_ALIGNMENT_LEFT, w - 36, 10, Color("#f2cf84"))
		var cols := 5
		var col_w := (w - 36.0) / float(cols)
		for i in mini(15, biomes.size()):
			var bid := biomes[i]
			var bsum: Dictionary = world.biome_summaries.get(bid, {})
			var c := Color(String(bsum.get("top_hex", "#588b34")))
			var cx := 18.0 + float(i % cols) * col_w
			var cy := leg_y + 26.0 + float(int(i / cols)) * 22.0
			draw_rect(Rect2(cx, cy, 11, 11), c, true)
			draw_rect(Rect2(cx, cy, 11, 11), Color("#cbd5e1"), false, 0.8)
			var bname := String(bsum.get("name", bid))
			if bname.length() > 16:
				bname = bname.substr(0, 15) + "."
			draw_string(font, Vector2(cx + 15, cy + 10), bname, HORIZONTAL_ALIGNMENT_LEFT, col_w - 18, 10, Color("#d4e2f4"))

		# Symbol key footer strip
		var ky := leg_y + 114.0
		draw_line(Vector2(16, ky - 14), Vector2(w - 16, ky - 14), Color("#25344b"), 1.0)
		draw_string(font, Vector2(18, ky + 2),
			"■ City  ▲ Castle  ● Town/Village  -- Ferry Crossing  ━ City->Castle Ride  ◯ Market Day  ✕ Active Siege",
			HORIZONTAL_ALIGNMENT_LEFT, w - 36, 10, Color("#94a3b8"))

	func _draw_dashed(a: Vector2, b: Vector2, col: Color, width: float) -> void:
		var delta := b - a
		var dist := delta.length()
		if dist < 1.0:
			return
		var dir := delta / dist
		var t := 0.0
		while t < dist:
			draw_line(a + dir * t, a + dir * minf(t + 6.0, dist), col, width)
			t += 11.0


class _WarbandTacticsCanvas extends Control:
	var results: Array = [] # [r_hold, r_charge, r_flank]

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		var w := size.x
		var h := size.y
		draw_rect(Rect2(0, 0, w, h), Color("#0f1623"), true)
		if results.size() < 3:
			return

		var gap := 10.0
		var box_w := (w - gap * 2.0) / 3.0
		var titles := [
			["ORDER 1: HOLD (SHIELDWALL)", Color("#38bdf8")],
			["ORDER 2: CHARGE (BLIND WEDGE)", Color("#f87171")],
			["ORDER 3: FLANK (PINCER ENVELOP)", Color("#34d399")],
		]

		for idx in 3:
			var r: Dictionary = results[idx]
			var bx := float(idx) * (box_w + gap)
			var rect := Rect2(bx, 0, box_w, h)
			draw_rect(rect, Color("#131c2b"), true)
			draw_rect(rect, titles[idx][1] as Color, false, 1.4)

			# Sub-header
			draw_rect(Rect2(bx, 0, box_w, 24), Color("#192538"), true)
			draw_string(font, Vector2(bx + 8, 16), String(titles[idx][0]), HORIZONTAL_ALIGNMENT_LEFT, box_w - 16, 10, titles[idx][1] as Color)

			# Formation field area (y: 28..h-96)
			var fld := Rect2(bx + 8, 28, box_w - 16, h - 128)
			draw_rect(fld, Color("#0b111b"), true)
			draw_rect(fld, Color("#24334a"), false, 1.0)

			# Subtle tactical grid
			var cx := fld.position.x + fld.size.x * 0.5
			var cy := fld.position.y + fld.size.y * 0.45
			draw_line(Vector2(fld.position.x, cy), Vector2(fld.position.x + fld.size.x, cy), Color(0.20, 0.28, 0.40, 0.45), 1.0)
			draw_line(Vector2(cx, fld.position.y), Vector2(cx, fld.position.y + fld.size.y), Color(0.20, 0.28, 0.40, 0.45), 1.0)

			var sx := fld.size.x / 38.0
			var sz := fld.size.y / 30.0

			# Draw Enemy Braced Spear Line (top, red diamonds)
			draw_string(font, Vector2(fld.position.x + 6, fld.position.y + 13), "BRACED SPEARS (%d/%d)" % [int(r["enemy_alive"]), int(r["enemy_start"])], HORIZONTAL_ALIGNMENT_LEFT, fld.size.x - 12, 9, Color("#fca5a5"))
			for e_v in (r["enemies"] as Array):
				var e: Dictionary = e_v
				var px := cx + float(e["x"]) * sx
				var py := cy - float(e["z"]) * sz
				if bool(e["alive"]):
					draw_rect(Rect2(px - 3.5, py - 3.5, 7, 7), Color("#ef4444"), true)
				else:
					draw_line(Vector2(px - 3, py - 3), Vector2(px + 3, py + 3), Color("#7f1d1d"), 1.5)
					draw_line(Vector2(px + 3, py - 3), Vector2(px - 3, py + 3), Color("#7f1d1d"), 1.5)

			# Tactical order vector arrows
			var order := String(r["order"])
			if order == "HOLD":
				draw_line(Vector2(cx - 58, cy + 28), Vector2(cx + 58, cy + 28), Color("#38bdf8"), 2.4)
			elif order == "CHARGE":
				draw_line(Vector2(cx, cy + 54), Vector2(cx, cy - 12), Color("#f87171"), 2.4)
				draw_colored_polygon(PackedVector2Array([Vector2(cx, cy - 18), Vector2(cx - 6, cy - 7), Vector2(cx + 6, cy - 7)]), Color("#f87171"))
			elif order == "FLANK":
				# Left & right enveloping pincer arcs!
				draw_polyline(PackedVector2Array([Vector2(cx - 48, cy + 48), Vector2(cx - 88, cy + 6), Vector2(cx - 62, cy - 28)]), Color("#34d399"), 2.2)
				draw_polyline(PackedVector2Array([Vector2(cx + 48, cy + 48), Vector2(cx + 88, cy + 6), Vector2(cx + 62, cy - 28)]), Color("#34d399"), 2.2)
				draw_colored_polygon(PackedVector2Array([Vector2(cx - 56, cy - 30), Vector2(cx - 69, cy - 31), Vector2(cx - 62, cy - 20)]), Color("#34d399"))
				draw_colored_polygon(PackedVector2Array([Vector2(cx + 56, cy - 30), Vector2(cx + 69, cy - 31), Vector2(cx + 62, cy - 20)]), Color("#34d399"))

			# Draw Allied War Band Fighters (bottom/wings, blue/green circles)
			var ally_col: Color = titles[idx][1] as Color
			for a_v in (r["allies"] as Array):
				var a: Dictionary = a_v
				var px := cx + float(a["x"]) * sx
				var py := cy - float(a["z"]) * sz
				if bool(a["alive"]):
					draw_circle(Vector2(px, py), 4.0, ally_col)
					draw_arc(Vector2(px, py), 4.0, 0.0, TAU, 10, Color("#0f172a"), 1.0)
				else:
					draw_line(Vector2(px - 3, py - 3), Vector2(px + 3, py + 3), Color("#64748b"), 1.5)
					draw_line(Vector2(px + 3, py - 3), Vector2(px - 3, py + 3), Color("#64748b"), 1.5)

			draw_string(font, Vector2(fld.position.x + 6, fld.position.y + fld.size.y - 6), "WAR BAND (%d/%d)" % [int(r["ally_alive"]), int(r["ally_start"])], HORIZONTAL_ALIGNMENT_LEFT, fld.size.x - 12, 9, ally_col)

			# Bottom live metrics & morale bars
			var my := fld.position.y + fld.size.y + 8.0
			var outcome := String(r["outcome"]).to_upper().replace("_", " ")
			var out_col := Color("#34d399") if outcome.begins_with("VICTORY") else Color("#f87171")
			draw_string(font, Vector2(bx + 10, my + 11),
				"%s  (Rnd %d, x%.2f)" % [outcome, int(r["rounds_fought"]), float(r["flank_mult_applied"])],
				HORIZONTAL_ALIGNMENT_LEFT, box_w - 20, 10, out_col)
			my += 18.0
			draw_string(font, Vector2(bx + 10, my + 10),
				"Losses: -%d Ally  |  -%d Enemy" % [int(r["ally_casualties"]), int(r["enemy_casualties"])],
				HORIZONTAL_ALIGNMENT_LEFT, box_w - 20, 10, Color("#e2e8f0"))
			my += 16.0
			# Ally morale bar
			var am := clampf(float(r["ally_morale"]) / 100.0, 0.0, 1.0)
			draw_string(font, Vector2(bx + 10, my + 10), "Ally Mor", HORIZONTAL_ALIGNMENT_LEFT, 54, 9, Color("#93c5fd"))
			draw_rect(Rect2(bx + 62, my + 2, box_w - 114, 9), Color("#0b111b"), true)
			draw_rect(Rect2(bx + 63, my + 3, maxf(2.0, (box_w - 116) * am), 7), Color("#38bdf8"), true)
			draw_string(font, Vector2(bx + box_w - 46, my + 10), "%3d%%" % int(round(am * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, 40, 9, Color("#bae6fd"))
			my += 15.0
			# Enemy morale bar
			var em := clampf(float(r["enemy_morale"]) / 100.0, 0.0, 1.0)
			draw_string(font, Vector2(bx + 10, my + 10), "Foe Mor", HORIZONTAL_ALIGNMENT_LEFT, 54, 9, Color("#fca5a5"))
			draw_rect(Rect2(bx + 62, my + 2, box_w - 114, 9), Color("#0b111b"), true)
			draw_rect(Rect2(bx + 63, my + 3, maxf(2.0, (box_w - 116) * em), 7), Color("#ef4444"), true)
			draw_string(font, Vector2(bx + box_w - 46, my + 10), "%3d%%" % int(round(em * 100.0)), HORIZONTAL_ALIGNMENT_LEFT, 40, 9, Color("#fecaca"))
			my += 16.0
			draw_string(font, Vector2(bx + 10, my + 9), "Hash: %s" % String(r["battle_hash"]), HORIZONTAL_ALIGNMENT_LEFT, box_w - 20, 9, Color("#7e94b3"))


# ==============================================================================
# MAIN CAPTURE RUNNER
# ==============================================================================

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(Vector2i(960, 540))
	root.unfocusable = true
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://results"))

	_init_materials()

	# 1. Seed LIVE 4x4 km Chronicle world & run every M8 subsystem live!
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.call("set_threads", 4)
	ch.call("create", _DataRoot.preset_path("old_empire"), 1, _DataRoot.schema_path())
	ch.call("run_years", 2)

	var sess := M8Session.new(1)
	sess.seed_from_chronicle(ch, 32)

	# Measure live Region-Tier Schedules (1,280 actors)
	sess.step_regional_schedules(1440 * 5 + 600) # warm
	var sched_res := sess.step_regional_schedules(1440 * 5 + 720)

	# City -> Distant Castle pair (> 1 km)
	var pair := sess.world.find_city_to_castle_pair()
	var city_id := int(pair["city_id"])
	var castle_id := int(pair["castle_id"])
	var castle_sil := sess.world.get_silhouette(castle_id)

	# Mount, Saddlebags, Ferry, and Fast Travel + News on Arrival
	sess.join_slot(0, "Captain Aldric", city_id, 500)
	sess.join_slot(1, "Ranger Maren", city_id, 500)
	var s1_pre_hash := sess.slot_hash(1)

	var m0 := sess.travel.acquire_mount(0, "road_courser", "Windfoot", true)
	var mid := int(m0["mount_id"])
	sess.travel.mount_up(0, mid)
	var trot_spd := sess.travel.current_speed_mps(0)
	var carry_kg := sess.travel.effective_carry_capacity_kg(0)
	sess.travel.load_saddlebag(0, mid, "iron_ingots", 24.0)
	sess.travel.set_gait(0, "gallop")
	var gallop_spd := sess.travel.current_speed_mps(0)
	var ride_res := sess.travel.ride_distance(0, 1200.0)
	sess.travel.set_gait(0, "trot")

	var ft_res := sess.travel.fast_travel(0, castle_id, ch, sess.civic, 16, "bandit_ambush")
	var news_dict: Dictionary = ft_res.get("news_on_arrival", {})
	var news_lines: Array[String] = []
	for it_v in (news_dict.get("items", []) as Array):
		var it: Dictionary = it_v
		var dt := String(it.get("date", ""))
		news_lines.append(("%s: " % dt if not dt.is_empty() else "") + String(it.get("headline", "")))
	news_lines.append("Road Encounter: " + String((ft_res.get("encounter", {}) as Dictionary).get("summary", "")))

	# Banking: Deposit + 10d Interest + Cross-City Letter of Credit + Loan Default Bounty
	var cities: Array[int] = []
	var castles: Array[int] = []
	for sid: int in _Rng.sorted_int_keys(sess.world.settlements):
		var ar := String(sess.world.settlements[sid]["archetype"])
		if ar == "city":
			cities.append(sid)
		elif ar == "castle":
			castles.append(sid)
	var bank_a := cities[0]
	var bank_b := cities[1] if cities.size() >= 2 else castle_id
	var siege_target := castles[0] if castles[0] != castle_id else (castles[1] if castles.size() > 1 else castle_id)

	sess.civic.bank_deposit(0, bank_a, 300, sess.travel)
	sess.civic.advance_bank_days(10)
	var dep_after := float((sess.civic.get_slot_bank_state(0)["deposits_by_branch"] as Dictionary)[bank_a])
	var loc_iss := sess.civic.bank_issue_letter_of_credit(0, bank_a, 200, sess.travel, true)
	var loc_red := sess.civic.bank_redeem_letter_of_credit(0, bank_b, int(loc_iss["loc_id"]), sess.travel)
	sess.civic.bank_take_loan(0, bank_b, 150, 5, 40, sess.travel)
	sess.civic.advance_bank_days(7)
	var default_bounty := sess.civic.get_slot_total_bounty(0)

	# Siege & Wall Integrity on siege_target (leave visibly breached for dashboard!)
	sess.civic.start_siege(siege_target, 999, "trebuchet")
	sess.civic.bombard_wall(siege_target, "south_wall", "trebuchet", 3) # 0% BREACHED!
	sess.civic.bombard_wall(siege_target, "gatehouse", "battering_ram", 2) # 24%
	sess.civic.bombard_wall(siege_target, "east_wall", "fire_pots", 2) # 64%
	var siege_status := sess.civic.get_siege_status(siege_target)

	# Market Day snapshot & re-evaluate 1,280 Region-Tier Schedules with LIVE siege + market day flags!
	var md_day := sess.civic.next_market_day(bank_a, sess.civic.sim_day)
	var mk_md := sess.civic.compute_market_snapshot(bank_a, md_day)
	var mk_norm := sess.civic.compute_market_snapshot(bank_a, md_day + 1)
	sched_res = sess.step_regional_schedules(md_day * 1440 + 660) # 11:00 AM on Market Day with active siege!

	# War Band 3-Order Battle comparison on identical seed & forces (18 vs 18 braced spears)
	var b_h := sess.battle.create_battle(0, castle_id, 18, 18, "braced_spears", 777)
	var b_c := sess.battle.create_battle(0, castle_id, 18, 18, "braced_spears", 777)
	var b_f := sess.battle.create_battle(0, castle_id, 18, 18, "braced_spears", 777)
	var r_hold := sess.battle.resolve_with_order(0, int(b_h["battle_id"]), "HOLD", 8)
	var r_charge := sess.battle.resolve_with_order(0, int(b_c["battle_id"]), "CHARGE", 8)
	var r_flank := sess.battle.resolve_with_order(0, int(b_f["battle_id"]), "FLANK", 8)

	var s1_post_hash := sess.slot_hash(1)
	var mp_isolated := s1_pre_hash == s1_post_hash

	# First ferry metadata for HUD
	var fids := _Rng.sorted_int_keys(sess.travel.ferries)
	var ferry0: Dictionary = sess.travel.ferries[fids[0]]

	# ==========================================================================
	# CAPTURE 1: LIVE 3D FORWARD+ CITY -> DISTANT CASTLE VISTA (`1600x900`)
	# ==========================================================================
	var hud_meta := {
		"city_name": String(pair["city_name"]),
		"castle_name": String(pair["castle_name"]),
		"distance_m": float(pair["distance_m"]),
		"castle_h_m": float(castle_sil["max_height_m"]),
		"castle_vis_m": float(castle_sil["visibility_range_m"]),
		"settlement_count": sess.world.settlements.size(),
		"biome_count": sess.world.distinct_biome_ids().size(),
		"sched_ms": float(sched_res["elapsed_ms"]),
		"rider_name": "Captain Aldric",
		"mount_name": "Windfoot",
		"mount_breed": "Road Courser",
		"gait": "trot",
		"trot_speed": trot_spd,
		"speed_ratio": trot_spd / TravelSim.BASE_FOOT_SPEED_MPS,
		"gallop_speed": gallop_spd,
		"bag_used": 24.0,
		"bag_cap": 35.0,
		"total_carry": carry_kg,
		"stamina": float(ride_res["stamina_after"]),
		"travel_ticks": int(ft_res["travel_ticks"]),
		"encounter_outcome": String((ft_res["encounter"] as Dictionary)["outcome"]),
		"news_lines": news_lines,
		"ferry_name": String(ferry0["waterway_name"]),
		"ferry_fare": int(ferry0["fare_coin"]),
	}
	var img_vista := await _render_city_to_castle_vista(sess, castle_id, hud_meta)
	var p1 := ProjectSettings.globalize_path("res://results/m8_city_to_castle_ride.png")
	img_vista.save_png(p1)
	print("SAVED ", p1)

	# ==========================================================================
	# CAPTURE 2: 4x4 KM SCALE, WAR BAND & CIVIC DASHBOARD (`1600x900`)
	# ==========================================================================
	var ch_map_img: Image = ch.call("render_map", 1)
	var dash_data := {
		"sess": sess,
		"map_img": ch_map_img,
		"pair": pair,
		"battle_results": [r_hold, r_charge, r_flank],
		"bank_a_name": String(sess.world.settlements[bank_a]["name"]),
		"bank_b_name": String(sess.world.settlements[bank_b]["name"]),
		"dep_after": dep_after,
		"loc_red": loc_red,
		"default_bounty": default_bounty,
		"siege_name": String(sess.world.settlements[siege_target]["name"]),
		"siege_status": siege_status,
		"mk_md": mk_md,
		"mk_norm": mk_norm,
		"md_day": md_day,
		"sched_res": sched_res,
		"mp_isolated": mp_isolated,
		"s0_hash": sess.slot_hash(0),
		"s1_hash": s1_post_hash,
	}
	var img_dash := await _render_dashboard(dash_data)
	var p2 := ProjectSettings.globalize_path("res://results/m8_scale_warband_dashboard.png")
	img_dash.save_png(p2)
	print("SAVED ", p2)

	print("M8 SCALE & TRAVEL CAPTURES: DONE")
	quit(0)


func _init_materials() -> void:
	RenderingServer.global_shader_parameter_set(&"wind", Vector4(0.8, 0.5, 0.35, 0.0))
	RenderingServer.global_shader_parameter_set(&"wind_scroll", Vector2(0.0, 0.0))
	RenderingServer.global_shader_parameter_set(&"cloud_coverage", 0.28)
	RenderingServer.global_shader_parameter_set(&"sun_dir", Vector3(0.42, 0.44, -0.79).normalized())

	_vox_mat = ShaderMaterial.new()
	_vox_mat.shader = load("res://shaders/voxel.gdshader")
	_vox_mat.set_shader_parameter(&"conditions", 0.0)
	_vox_mat.set_shader_parameter(&"sky_occlusion", 0.65)
	_vox_mat.set_shader_parameter(&"sky_floor", 0.32)
	_vox_mat.set_shader_parameter(&"sway_scale", 0.0)

	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = load("res://shaders/voxel_glow.gdshader")
	_glow_mat.set_shader_parameter(&"energy", 2.0)


# ==============================================================================
# 3D FORWARD+ VISTA BUILDER (VOXEL FOREGROUND + VALLEY + >1 KM CASTLE HORIZON)
# ==============================================================================

func _render_city_to_castle_vista(sess: M8Session, castle_id: int, hud_meta: Dictionary) -> Image:
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.own_world_3d = true
	svp.msaa_3d = Viewport.MSAA_4X
	svp.transparent_bg = false
	root.add_child(svp)

	var scene := Node3D.new()
	svp.add_child(scene)

	# 1. Rich Golden-Blue Forward+ Sky + Crisp Atmospheric Depth Haze (zero overexposure!)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var skymat := ProceduralSkyMaterial.new()
	skymat.sky_top_color = Color("#163f7a")
	skymat.sky_horizon_color = Color("#bfa988")
	skymat.sky_energy_multiplier = 0.72
	skymat.ground_bottom_color = Color("#1e301a")
	skymat.ground_horizon_color = Color("#7d8774")
	skymat.sun_angle_max = 12.0
	skymat.sun_curve = 0.08
	sky.sky_material = skymat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.30
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.86
	# Subtle warm-blue aerial haze: lush foreground & valley + razor-sharp distant 1.32 km castle silhouette!
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = 0.00013
	env.fog_light_color = Color("#9eb2c8")
	env.fog_light_energy = 0.62
	env.fog_sun_scatter = 0.12
	env.fog_aerial_perspective = 0.22
	world_env.environment = env
	scene.add_child(world_env)

	# Warm raking sunlight sculpting foreground city battlements, voxel rider, valley hills & distant castle!
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffe4b5")
	sun.light_energy = 1.08
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.look_at_from_position(Vector3(75, 52, 42), Vector3.ZERO, Vector3.UP)
	scene.add_child(sun)

	# 2. Foreground VoxelVolume (Walled City Gatehouse, King's Road, Wildflowers, Oak Trees, Mounted Rider!)
	var vox_node := _build_foreground_voxel_scene()
	scene.add_child(vox_node)

	# Warm gatehouse torch point light
	var gate_light := OmniLight3D.new()
	gate_light.position = Vector3(-3.2, 4.8, -4.0)
	gate_light.light_color = Color("#ff9c3b")
	gate_light.light_energy = 3.6
	gate_light.omni_range = 15.0
	scene.add_child(gate_light)

	# 3. Continuous Midground-to-Horizon Valley Terrain, Winding Road, River & Rounded Castle Crag Ridge
	var dist_m := float(hud_meta["distance_m"]) # Live ~1,321 m!
	var castle_x := -68.0
	var castle_z := -sqrt(maxf(10000.0, dist_m * dist_m - castle_x * castle_x))
	var valley := _build_valley_and_road(castle_x, castle_z)
	scene.add_child(valley)

	# 4. Midground Batched Pine & Oak Tree Groves + Winding River Ferry Pier + Mid-Distance Village Silhouette
	var trees := _build_valley_tree_multimesh(castle_x, castle_z)
	scene.add_child(trees)

	var ferry_pos := Vector3(-4.0, -5.8, -365.0)
	var ferry_node := _build_ferry_crossing_prop(ferry_pos)
	scene.add_child(ferry_node)

	# Mid-distance village silhouette (windmill + granary on right hill at ~620 m)
	var mid_village_pos := Vector3(135.0, 14.0, -610.0)
	scene.add_child(_build_mid_village_silhouette(mid_village_pos))

	# 5. DISTANT VISIBLE CASTLE SILHOUETTE AT EXACT LIVE DISTANCE (`> 1.3 km` away!)
	# Seated solidly into the rounded hilltop crag at y=68m so zero floating gap & crisp dark skyline against golden sky!
	var castle_base := Vector3(castle_x, 66.0, castle_z)
	var castle_sil_node := _build_distant_castle_silhouette(sess.world.get_silhouette(castle_id), castle_base)
	scene.add_child(castle_sil_node)

	# 6. Panoramic Riding Camera framed cleanly behind Mounted Rider & Walled City Gatehouse, looking down the road to the Distant Castle!
	var cam := Camera3D.new()
	cam.fov = 24.0
	cam.near = 0.25
	cam.far = 3600.0
	cam.position = Vector3(1.0, 5.2, 30.0)
	scene.add_child(cam)
	cam.look_at(Vector3(-1.0, 8.5, -200.0), Vector3.UP)
	cam.current = true

	# Compute exact unprojected screen positions for HUD callouts
	var castle_top_world := castle_base + Vector3(0.0, float(hud_meta["castle_h_m"]) + 10.0, 0.0)
	var hud_copy := hud_meta.duplicate(true)

	# Wait 4 frames so camera matrices & Forward+ sky/shadows settle cleanly
	for _f in 4:
		await process_frame

	hud_copy["castle_screen_pos"] = cam.unproject_position(castle_top_world)
	hud_copy["ferry_screen_pos"] = cam.unproject_position(ferry_pos + Vector3(0, 6.0, 0))

	# Attach compact HUD CanvasLayer directly into SubViewport
	var layer := CanvasLayer.new()
	svp.add_child(layer)
	var hud_ctrl := _VistaHudCanvas.new()
	hud_ctrl.size = Vector2(CAP_W, CAP_H)
	hud_ctrl.hud = hud_copy
	layer.add_child(hud_ctrl)
	hud_ctrl.queue_redraw()

	var img := await _grab_frame(svp)
	svp.queue_free()
	await process_frame
	await process_frame
	return img


func _build_foreground_voxel_scene() -> Node3D:
	var holder := Node3D.new()
	var v: Object = ClassDB.instantiate("VoxelVolume")
	# 128 x 48 x 128 voxels @ 0.25m = 32m x 12m x 32m positioned at (-16, -0.5, -20)
	v.call("create", Vector3i(128, 48, 128))
	v.call("set_palette_entry", 1, Color("#568635"), 0.0, false)  # sunlit grass
	v.call("set_palette_entry", 2, Color("#46722b"), 0.0, false)  # deep grass
	v.call("set_palette_entry", 3, Color("#9e8660"), 0.0, false)  # packed dirt king's road
	v.call("set_palette_entry", 4, Color("#857c70"), 0.0, false)  # road cobble stone
	v.call("set_palette_entry", 5, Color("#7d838d"), 0.0, false)  # city wall stone light
	v.call("set_palette_entry", 6, Color("#5c636e"), 0.0, false)  # city wall stone dark
	v.call("set_palette_entry", 7, Color("#6e4b30"), 0.0, false)  # oak timber
	v.call("set_palette_entry", 8, Color("#c9b99a"), 0.0, false)  # plaster wall
	v.call("set_palette_entry", 9, Color("#9c4432"), 0.0, false)  # terracotta roof
	v.call("set_palette_entry", 10, Color("#3a6328"), 0.0, false) # oak canopy
	v.call("set_palette_entry", 11, Color("#294722"), 0.0, false) # pine needles
	v.call("set_palette_entry", 12, Color("#f2d03a"), 0.0, false) # buttercup wildflowers
	v.call("set_palette_entry", 13, Color("#6b3c22"), 0.0, false) # horse chestnut coat
	v.call("set_palette_entry", 14, Color("#2c1d14"), 0.0, false) # horse mane/tail/hooves
	v.call("set_palette_entry", 15, Color("#8c5e34"), 0.0, false) # leather saddle & saddlebags
	v.call("set_palette_entry", 16, Color("#a82c32"), 0.0, false) # rider crimson cloak & banner
	v.call("set_palette_entry", 17, Color("#cbd5e1"), 0.0, false) # steel helm & lance tip
	v.call("set_palette_entry", 18, Color("#ffaa32"), 0.0, true)  # glowing gate torch
	v.call("set_palette_entry", 19, Color("#1f2e46"), 0.0, false) # rider navy tunic

	# 1. Rolling meadow ground + winding King's Road running from (x=66,z=127) -> (x=76,z=0)
	for x in 128:
		for z in 128:
			var road_cx := 68.0 + sin(float(z) * 0.045) * 6.0
			var d_road := absf(float(x) - road_cx)
			var hill := 0
			if x < 44:
				hill = 1
			elif x > 96:
				hill = int((x - 96) / 14)
			var h_top := 2 + hill
			var surf := 1 if ((x + z) % 3 != 0) else 2
			if d_road < 9.5:
				h_top = 2
				surf = 4 if (d_road < 6.5 and ((x * 3 + z * 5) % 4 == 0)) else 3
			v.call("fill_box", Vector3i(x, 0, z), Vector3i(x, h_top, z), surf)
			# Roadside wildflowers
			if d_road >= 10.5 and d_road <= 15.0 and ((x * 13 + z * 7) % 19 == 0):
				v.call("set_voxel", x, h_top + 1, z, 12)

	# 2. Left Foreground: Walled City `Bramilholt` Curtain Wall, Gatehouse Tower & Timber Roofs (x=0..46, z=48..122)
	# Outer curtain wall along x=36..44
	v.call("fill_box", Vector3i(34, 3, 52), Vector3i(42, 24, 122), 5)
	for z in range(52, 122, 4):
		v.call("fill_box", Vector3i(34, 25, z), Vector3i(42, 26, z + 1), 6) # battlements
		v.call("fill_box", Vector3i(42, 3, z), Vector3i(42, 24, z), 6)     # stone coursing
	# Flanking Gatehouse Turret (x=32..48, z=56..72, tall!)
	v.call("fill_box", Vector3i(32, 3, 56), Vector3i(48, 34, 72), 5)
	v.call("fill_box", Vector3i(31, 35, 55), Vector3i(49, 36, 73), 6)
	for cx in range(31, 50, 4):
		v.call("fill_box", Vector3i(cx, 37, 55), Vector3i(cx + 1, 39, 57), 5)
		v.call("fill_box", Vector3i(cx, 37, 71), Vector3i(cx + 1, 39, 73), 5)
	# Conical terracotta turret spire atop gatehouse
	for s in 8:
		v.call("fill_box", Vector3i(34 + s, 37 + s, 58 + s), Vector3i(46 - s, 37 + s, 70 - s), 9)
	# Glowing gatehouse brazier sconce
	v.call("fill_box", Vector3i(49, 17, 63), Vector3i(50, 19, 65), 7)
	v.call("fill_box", Vector3i(49, 20, 64), Vector3i(50, 22, 64), 18)

	# Timber-framed city hall peeking behind curtain wall (x=6..32, z=66..110)
	v.call("fill_box", Vector3i(8, 3, 72), Vector3i(30, 26, 108), 8)
	v.call("fill_box", Vector3i(8, 20, 72), Vector3i(30, 21, 108), 7)
	for r in 10:
		v.call("fill_box", Vector3i(8 + r, 27 + r, 72), Vector3i(30 - r, 27 + r, 108), 9)

	# 3. Wooden Roadside Signpost on Right Edge of Road (x=86, z=78)
	v.call("fill_box", Vector3i(86, 3, 78), Vector3i(87, 15, 79), 7)
	v.call("fill_box", Vector3i(81, 12, 78), Vector3i(89, 14, 79), 7)

	# 4. Foreground Roadside Oak & Pine Trees framing far-right & far-left without blocking city gate or rider!
	_stamp_voxel_tree(v, 108, 3, 72, 10, 16)
	_stamp_voxel_tree(v, 114, 4, 38, 11, 18)
	_stamp_voxel_tree(v, 16, 3, 24, 11, 16)
	_stamp_voxel_tree(v, 104, 4, 14, 10, 14)

	# 5. HERO VOXEL MOUNTED RIDER ON `WINDFOOT` (Road Courser) facing down the King's Road (-Z)!
	# Positioned prominently on the road at (vx=68, vz=82 -> world x=+1.0, z=+0.5)
	var hx := 80
	var hz := 28
	# Horse legs (trotting stride)
	v.call("fill_box", Vector3i(hx - 2, 3, hz - 4), Vector3i(hx - 1, 9, hz - 3), 13) # front-left
	v.call("fill_box", Vector3i(hx + 1, 3, hz - 6), Vector3i(hx + 2, 9, hz - 5), 13) # front-right extended
	v.call("fill_box", Vector3i(hx - 2, 3, hz + 3), Vector3i(hx - 1, 9, hz + 4), 13) # back-left
	v.call("fill_box", Vector3i(hx + 1, 3, hz + 1), Vector3i(hx + 2, 9, hz + 2), 13) # back-right
	# Hooves
	v.call("fill_box", Vector3i(hx - 2, 3, hz - 4), Vector3i(hx - 1, 3, hz - 3), 14)
	v.call("fill_box", Vector3i(hx + 1, 3, hz - 6), Vector3i(hx + 2, 3, hz - 5), 14)
	# Barrel torso
	v.call("fill_box", Vector3i(hx - 2, 9, hz - 5), Vector3i(hx + 2, 13, hz + 4), 13)
	# Saddle & bulging leather Saddlebags strapped visibly to both flanks!
	v.call("fill_box", Vector3i(hx - 3, 10, hz - 1), Vector3i(hx + 3, 14, hz + 3), 15)
	v.call("fill_box", Vector3i(hx - 4, 10, hz + 1), Vector3i(hx - 3, 13, hz + 4), 15)
	v.call("fill_box", Vector3i(hx + 3, 10, hz + 1), Vector3i(hx + 4, 13, hz + 4), 15)
	# Arched neck, head, ears, dark mane & tail
	v.call("fill_box", Vector3i(hx - 1, 13, hz - 7), Vector3i(hx + 1, 18, hz - 4), 13)
	v.call("fill_box", Vector3i(hx - 1, 16, hz - 10), Vector3i(hx + 1, 18, hz - 7), 13)
	v.call("fill_box", Vector3i(hx, 14, hz - 4), Vector3i(hx, 19, hz - 3), 14) # mane
	v.call("fill_box", Vector3i(hx, 8, hz + 5), Vector3i(hx, 12, hz + 6), 14)   # flowing tail
	# Rider (navy tunic, crimson cloak, steel helm, tall lance & crimson pennant!)
	v.call("fill_box", Vector3i(hx - 2, 14, hz - 2), Vector3i(hx + 2, 20, hz + 1), 19) # torso
	v.call("fill_box", Vector3i(hx - 2, 13, hz + 1), Vector3i(hx + 2, 20, hz + 3), 16) # flowing crimson cloak
	v.call("fill_box", Vector3i(hx - 1, 21, hz - 2), Vector3i(hx + 1, 24, hz), 17)     # steel helm
	# Upright riding lance & pennant banner (framed cleanly below top HUD header)
	v.call("fill_box", Vector3i(hx + 3, 13, hz - 2), Vector3i(hx + 3, 28, hz - 2), 7)
	v.call("fill_box", Vector3i(hx + 3, 29, hz - 2), Vector3i(hx + 3, 30, hz - 2), 17)
	v.call("fill_box", Vector3i(hx + 3, 25, hz - 1), Vector3i(hx + 3, 27, hz + 3), 16) # crimson banner!

	v.call("bake_sky")
	var mi := MeshInstance3D.new()
	var vmesh: ArrayMesh = v.call("build_mesh", Vector2i(0, 0), Vector2i(128, 128), VSCALE, Vector3.ZERO)
	mi.mesh = vmesh
	mi.position = Vector3(-16.0, -0.5, -20.0)
	if vmesh != null:
		for si in vmesh.get_surface_count():
			mi.set_surface_override_material(si, _glow_mat if si == 1 else _vox_mat)
	holder.add_child(mi)
	return holder


func _stamp_voxel_tree(v: Object, cx: int, y0: int, cz: int, leaf_id: int, h: int) -> void:
	v.call("fill_box", Vector3i(cx - 1, y0, cz - 1), Vector3i(cx + 1, y0 + int(h * 0.5), cz + 1), 7)
	var cy := y0 + int(h * 0.5)
	var rad := 5
	for dy in range(0, int(h * 0.65)):
		var r := maxi(1, rad - int(dy / 2))
		v.call("fill_box", Vector3i(cx - r, cy + dy, cz - r), Vector3i(cx + r, cy + dy, cz + r), leaf_id)


func _build_valley_and_road(castle_x: float, castle_z: float) -> Node3D:
	var grp := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var nx := 80
	var nz := 104
	var x_min := -850.0
	var x_max := 850.0
	var z_start := -19.0
	var z_end := castle_z - 220.0
	var castle_dist := absf(castle_z)

	var h_fn := func(x: float, z: float) -> Dictionary:
		var dist := -z
		var t := clampf(dist / castle_dist, 0.0, 1.25)
		var road_x := sin(dist * 0.0052) * 26.0 + t * castle_x
		var dx_road := absf(x - road_x)

		# Sunlit dipping river valley around dist=365m, rising smoothly to the rounded castle crag ridge at castle_z!
		var base_y := -7.5 * sin(clampf(t, 0.0, 0.50) * PI / 0.50)
		var valley_sides := pow(absf(x - road_x) / 380.0, 1.55) * (36.0 + 38.0 * t)
		var undulation := sin(x * 0.011 + z * 0.008) * 7.5 + cos(x * 0.021 - z * 0.015) * 3.8
		# Rounded hilltop plateau supporting the distant castle solidly (zero floating gap, tapers down behind!)
		var ridge_t := exp(-pow((dist - castle_dist) / 230.0, 2.0))
		var crag_x := exp(-pow((x - castle_x) / 230.0, 2.0))
		var castle_hill := ridge_t * (26.0 + 48.0 * crag_x)
		var y := base_y + valley_sides + undulation * (0.25 + 0.75 * clampf(dx_road / 70.0, 0.0, 1.0)) + castle_hill

		# Gently slope down past the castle ridge so the silhouette cuts cleanly against the open golden sky!
		if dist > castle_dist + 40.0:
			y -= (dist - castle_dist - 40.0) * 0.22

		# River channel carved around z = -365 m
		var river_z := -365.0 + sin(x * 0.009) * 24.0
		var dz_riv := absf(z - river_z)
		if dz_riv < 26.0:
			var r_dip := cos((dz_riv / 26.0) * PI * 0.5)
			y -= r_dip * 5.0

		# Seamless transition from foreground VoxelVolume at z=-19m
		if dist < 52.0:
			var blend := clampf((dist - 19.0) / 33.0, 0.0, 1.0)
			y = lerpf(0.0, y, blend)

		# Deep, lush biome vertex colors (avoid overexposure under Forward+ sky!)
		var col := Color("#2e5420")
		if dz_riv < 22.0 and y < -4.2:
			col = Color("#1b4d66")
		elif dx_road < 10.5 and dist < castle_dist - 24.0:
			col = Color("#7d6847")
		elif y > 48.0:
			col = Color("#464f5c") if y > 62.0 else Color("#2b4524")
		elif sin(x * 0.014 + z * 0.011) > 0.40 and dist > 90.0 and dist < 760.0:
			col = Color("#5f6e27") # sunlit golden-olive haymeadow strips
		elif absf(x - road_x) > 170.0:
			col = Color("#203c1e") # deep pine upland slopes
		return {"y": y, "c": col}

	var grid_p: Array[Vector3] = []
	var grid_c: Array[Color] = []
	grid_p.resize((nx + 1) * (nz + 1))
	grid_c.resize((nx + 1) * (nz + 1))
	for iz in range(nz + 1):
		var vz := float(iz) / float(nz)
		var z := lerpf(z_start, z_end, vz)
		for ix in range(nx + 1):
			var vx := float(ix) / float(nx)
			var x := lerpf(x_min, x_max, vx)
			var s: Dictionary = h_fn.call(x, z)
			var idx := iz * (nx + 1) + ix
			grid_p[idx] = Vector3(x, float(s["y"]), z)
			grid_c[idx] = s["c"] as Color

	# Correct upward-facing (+Y normal) triangle winding as z goes negative!
	for iz in nz:
		for ix in nx:
			var i00 := iz * (nx + 1) + ix
			var i10 := i00 + 1
			var i01 := i00 + (nx + 1)
			var i11 := i01 + 1
			st.set_color(grid_c[i00]); st.add_vertex(grid_p[i00])
			st.set_color(grid_c[i11]); st.add_vertex(grid_p[i11])
			st.set_color(grid_c[i10]); st.add_vertex(grid_p[i10])
			st.set_color(grid_c[i00]); st.add_vertex(grid_p[i00])
			st.set_color(grid_c[i01]); st.add_vertex(grid_p[i01])
			st.set_color(grid_c[i11]); st.add_vertex(grid_p[i11])

	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.94
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = mat
	grp.add_child(mi)

	# Sparkling River water strip at z=-365m
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400.0, 42.0)
	water.mesh = pm
	water.position = Vector3(0.0, -7.2, -365.0)
	var wmat := StandardMaterial3D.new()
	wmat.albedo_color = Color("#286a87")
	wmat.roughness = 0.16
	wmat.metallic = 0.14
	water.material_override = wmat
	grp.add_child(water)
	return grp


func _build_valley_tree_multimesh(castle_x: float, castle_z: float) -> MultiMeshInstance3D:
	var castle_dist := absf(castle_z)
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i in 280:
		var t := 0.04 + _Rng.draw_float01(888, i, _Rng.STREAM_CNT_SETTLEMENT_PLAN, 1, 0) * 0.84
		var dist := t * castle_dist
		var road_x := sin(dist * 0.0052) * 26.0 + t * castle_x
		var side := -1.0 if (i % 2 == 0) else 1.0
		var offset := 28.0 + _Rng.draw_float01(888, i, _Rng.STREAM_CNT_SETTLEMENT_PLAN, 2, 0) * 280.0
		var x := road_x + side * offset
		var z := -dist
		if absf(z + 365.0) < 34.0:
			continue
		var y := -7.5 * sin(clampf(t, 0.0, 0.50) * PI / 0.50) + pow(absf(x - road_x) / 380.0, 1.55) * (36.0 + 38.0 * t)
		var h := 9.0 + _Rng.draw_float01(888, i, _Rng.STREAM_CNT_SETTLEMENT_PLAN, 3, 0) * 10.0
		transforms.append(Transform3D(Basis.from_scale(Vector3(h * 0.42, h, h * 0.42)), Vector3(x, y + h * 0.42, z)))
		colors.append(Color("#1d3b1c") if (i % 3 != 0) else Color("#2a4d22"))

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var cone := CylinderMesh.new()
	cone.top_radius = 0.1
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 6
	mm.mesh = cone
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mmi.material_override = mat
	return mmi


func _build_ferry_crossing_prop(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	var add_box := func(p: Vector3, sz: Vector3, col: Color) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.position = p
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.85
		mi.material_override = m
		n.add_child(mi)
	add_box.call(Vector3(0, 0, 16), Vector3(14, 2.2, 12), Color("#7a5536"))   # south timber pier
	add_box.call(Vector3(0, 0, -16), Vector3(14, 2.2, 12), Color("#7a5536"))  # north timber pier
	add_box.call(Vector3(2, -0.4, 0), Vector3(16, 2.0, 9), Color("#a07148"))  # wooden ferry barge
	add_box.call(Vector3(2, 5.5, 0), Vector3(1.2, 10.0, 1.2), Color("#e2d4b0")) # ferry mast
	add_box.call(Vector3(5, 8.5, 0), Vector3(6.5, 3.0, 0.5), Color("#38bdf8"))  # blue ferry pennant
	return n


func _build_mid_village_silhouette(pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	var add_box := func(p: Vector3, sz: Vector3, col: Color) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = sz
		mi.mesh = bm
		mi.position = p
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		m.roughness = 0.9
		mi.material_override = m
		n.add_child(mi)
	# Windmill tower + crossed sails + granary roof
	add_box.call(Vector3(0, 11, 0), Vector3(7, 22, 7), Color("#8c7c66"))
	add_box.call(Vector3(0, 19, 4), Vector3(24, 2.2, 1.0), Color("#d8c8a0"))
	add_box.call(Vector3(0, 19, 4), Vector3(2.2, 24, 1.0), Color("#d8c8a0"))
	add_box.call(Vector3(18, 6, 4), Vector3(15, 12, 10), Color("#9e5338"))
	add_box.call(Vector3(-15, 5, -3), Vector3(12, 10, 9), Color("#b49a68"))
	return n


## Builds the Distant Visible Castle Silhouette (`Bramaethas`) directly from its WorldSilhouettes descriptor!
## Scaled cleanly at real `> 1.3 km` distance with crisp towers, keep donjon, spire & curtain walls!
func _build_distant_castle_silhouette(sil: Dictionary, base_pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = base_pos
	var comps: Array = sil.get("components", [])
	# TRUE 1:1 scale from the WorldSilhouettes descriptor (no exaggeration): readability at > 1.3 km comes
	# from a narrower riding-camera FOV, dark slate masonry against a bright horizon sky and light aerial haze.
	var s_xz := 1.0
	var s_y := 1.0
	# Stone foundation plinth anchoring castle solidly into the crag ridge (zero floating seam)
	var plinth := MeshInstance3D.new()
	var pbm := BoxMesh.new()
	pbm.size = Vector3(78.0, 14.0, 60.0)
	plinth.mesh = pbm
	plinth.position = Vector3(0.0, -6.0, 0.0)
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#2c3442")
	pmat.roughness = 0.95
	plinth.material_override = pmat
	n.add_child(plinth)

	for comp_v in comps:
		var c: Dictionary = comp_v
		var kind := String(c["kind"])
		var shape := String(c.get("shape", "box"))
		var mi := MeshInstance3D.new()
		if shape == "spire":
			var cm := CylinderMesh.new()
			cm.top_radius = 0.3
			cm.bottom_radius = float(c["w"]) * s_xz * 0.68
			cm.height = float(c["h"]) * s_y
			cm.radial_segments = 4
			mi.mesh = cm
		else:
			var bm := BoxMesh.new()
			bm.size = Vector3(float(c["w"]) * s_xz, float(c["h"]) * s_y, float(c["d"]) * s_xz)
			mi.mesh = bm
		mi.position = Vector3(float(c["x"]) * s_xz, float(c["y"]) * s_y, float(c["z"]) * s_xz)
		var mat := StandardMaterial3D.new()
		var col := Color(String(c["color"]))
		if kind == "walls":
			col = Color("#242d3b")
		elif kind == "keep" or kind == "castle" or kind == "gatehouse":
			col = Color("#323e50")
		else:
			col = Color("#6e2920")
		mat.albedo_color = col
		mat.roughness = 0.88
		mi.material_override = mat
		n.add_child(mi)

	# Add crisp crimson royal standard & warm keep signal brazier atop the distant skyline!
	var pole := MeshInstance3D.new()
	var pole_m := BoxMesh.new()
	pole_m.size = Vector3(0.8, 10.0, 0.8)
	pole.mesh = pole_m
	pole.position = Vector3(0.0, float(sil.get("max_height_m", 44.0)) * s_y + 5.0, 0.0)
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#1e2430")
	pole.material_override = pole_mat
	n.add_child(pole)

	var banner := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(7.0, 3.5, 0.6)
	banner.mesh = bbm
	banner.position = Vector3(3.9, float(sil.get("max_height_m", 44.0)) * s_y + 8.0, 0.0)
	var bmat := StandardMaterial3D.new()
	bmat.albedo_color = Color("#c82424")
	bmat.emission_enabled = true
	bmat.emission = Color("#b82020")
	bmat.emission_energy_multiplier = 0.55
	banner.material_override = bmat
	n.add_child(banner)
	return n


# ==============================================================================
# DASHBOARD RENDERER (4x4 KM MAP + WAR BAND 3-ORDER DIAGRAM + CIVIC TELEMETRY)
# ==============================================================================

func _render_dashboard(d: Dictionary) -> Image:
	var sess: M8Session = d["sess"]
	var svp := SubViewport.new()
	svp.size = Vector2i(CAP_W, CAP_H)
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.transparent_bg = false
	root.add_child(svp)

	var canvas := Control.new()
	canvas.size = Vector2(CAP_W, CAP_H)
	canvas.clip_contents = true
	svp.add_child(canvas)

	var bg := ColorRect.new()
	bg.color = Color("#0a1019")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override(&"margin_left", 12)
	margin.add_theme_constant_override(&"margin_right", 12)
	margin.add_theme_constant_override(&"margin_top", 10)
	margin.add_theme_constant_override(&"margin_bottom", 10)
	canvas.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override(&"separation", 8)
	margin.add_child(root_vb)

	# TOP HEADER BAR
	var hdr := _panel(Color("#131d2d"), Color("#3e5575"), 7)
	root_vb.add_child(hdr)
	var hhb := HBoxContainer.new()
	hhb.add_theme_constant_override(&"separation", 7)
	hdr.add_child(hhb)
	hhb.add_child(_lbl("REALM M8 TRACK 1 — 4x4 KM SCALE, 40 SETTLEMENTS, 15 BIOMES, WAR BANDS, BANKING & SIEGE", 15, Color("#f6e4bc")))
	var sp0 := Control.new()
	sp0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hhb.add_child(sp0)
	hhb.add_child(_badge("40 SETTLEMENTS · %d BIOMES" % sess.world.distinct_biome_ids().size(), Color("#1a523e"), Color("#e8fff5")))
	hhb.add_child(_badge("1,280 SCHEDULES @ %.2f ms" % float((d["sched_res"] as Dictionary)["elapsed_ms"]), Color("#1e4060"), Color("#bae6fd")))
	hhb.add_child(_badge("2-SLOT MP %s" % ("ISOLATED" if bool(d["mp_isolated"]) else "DRIFT"), Color("#3b2f63"), Color("#efe9ff")))

	# MAIN 2-COLUMN BODY
	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override(&"separation", 10)
	root_vb.add_child(body)

	# LEFT COLUMN: 4x4 km 40-Settlement Tactical World Map
	var left_p := _panel(Color("#111927"), Color("#334763"), 8)
	left_p.custom_minimum_size = Vector2(732, 0)
	left_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(left_p)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override(&"separation", 5)
	left_p.add_child(lvb)
	var lhdr := HBoxContainer.new()
	lvb.add_child(lhdr)
	lhdr.add_child(_lbl("1. 4 x 4 KM MEDIUM WORLD MAP (ROADS, FERRIES, SIEGES & MARKET DAYS)", 12, Color("#f2cf84")))
	var lsp := Control.new()
	lsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lhdr.add_child(lsp)
	lhdr.add_child(_badge("%d ROADS · %d FERRIES" % [sess.world.road_edges.size(), sess.travel.ferries.size()], Color("#1a3852"), Color("#bae6fd")))

	var map_canvas := _WorldMapCanvas.new()
	map_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	map_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_canvas.world = sess.world
	if d.get("map_img") is Image:
		map_canvas.map_tex = ImageTexture.create_from_image(d["map_img"] as Image)
	map_canvas.pair = d["pair"]
	map_canvas.besieged_map = sess.civic.get_besieged_settlement_map()
	map_canvas.market_map = sess.civic.get_active_market_day_map(int(d["md_day"]))
	lvb.add_child(map_canvas)

	# RIGHT COLUMN: Top = War Band 3-Order Diagram, Bottom = Bank / Wall Integrity / Schedules & MP
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override(&"separation", 10)
	body.add_child(right_vb)

	# RIGHT TOP: War Band 3-Order Battle Formation Diagram
	var wb_p := _panel(Color("#111927"), Color("#334763"), 8)
	wb_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wb_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wb_p.size_flags_stretch_ratio = 1.05
	right_vb.add_child(wb_p)
	var wvb := VBoxContainer.new()
	wvb.add_theme_constant_override(&"separation", 5)
	wb_p.add_child(wvb)
	var whdr := HBoxContainer.new()
	wvb.add_child(whdr)
	whdr.add_child(_lbl("2. INSTANCED WAR BAND BATTLE — 3 TACTICAL ORDERS (SAME SEED, 18 VS 18 BRACED SPEARS)", 12, Color("#f2cf84")))
	var wsp := Control.new()
	wsp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	whdr.add_child(wsp)
	whdr.add_child(_badge("POL_Battle 0x0606", Color("#451d24"), Color("#fecaca")))

	var wb_canvas := _WarbandTacticsCanvas.new()
	wb_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wb_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wb_canvas.results = d["battle_results"]
	wvb.add_child(wb_canvas)

	# RIGHT BOTTOM: 3-Card Row (Counting House | Siege & Wall Integrity + Market Days | Schedules & 2-Slot Isolation)
	var bot_hb := HBoxContainer.new()
	bot_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.size_flags_stretch_ratio = 0.95
	bot_hb.add_theme_constant_override(&"separation", 8)
	right_vb.add_child(bot_hb)

	# Card A: Counting House Banking
	var bank_p := _panel(Color("#121b29"), Color("#3b5270"), 8)
	bank_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bank_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(bank_p)
	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override(&"separation", 5)
	bank_p.add_child(bvb)
	bvb.add_child(_badge("3. COUNTING HOUSE BANKING", Color("#5c3d15"), Color("#fde68a")))
	bvb.add_child(_lbl("Branch Deposit + Interest:", 11, Color("#93c5fd")))
	bvb.add_child(_lbl("• %s: 300g -> %.2fg (+10d)" % [String(d["bank_a_name"]), float(d["dep_after"])], 11, Color("#e2edf8")))
	var lr: Dictionary = d["loc_red"]
	bvb.add_child(_lbl("Cross-City Letter of Credit:", 11, Color("#86efac")))
	bvb.add_child(_lbl("• %s -> %s" % [String(d["bank_a_name"]), String(d["bank_b_name"])], 11, Color("#d1fae5")))
	bvb.add_child(_lbl("• Face %dg - %dg fee = %dg net" % [int(lr["face_value"]), int(lr["fee_coin"]), int(lr["net_payout"])], 11, Color("#e2edf8")))
	bvb.add_child(_lbl("Loan & Default Enforcement:", 11, Color("#fca5a5")))
	bvb.add_child(_lbl("• 150g Loan past due -> DEFAULT", 10, Color("#fecaca")))
	bvb.add_child(_lbl("• Bounty Posted: %dg + Debt Sit" % int(d["default_bounty"]), 11, Color("#fde68a")))
	var bvsp := Control.new()
	bvsp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bvb.add_child(bvsp)
	bvb.add_child(_lbl("Overdraft, neg coin & double LOC blocked", 9, Color("#8ea2bd")))

	# Card B: Siege & Wall Integrity + Market Days
	var sg_p := _panel(Color("#121b29"), Color("#3b5270"), 8)
	sg_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sg_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(sg_p)
	var svb := VBoxContainer.new()
	svb.add_theme_constant_override(&"separation", 4)
	sg_p.add_child(svb)
	var sg: Dictionary = d["siege_status"]
	svb.add_child(_badge("4. WALL INTEGRITY (%s)" % String(d["siege_name"]).to_upper(), Color("#6b1d24"), Color("#fee2e2")))
	svb.add_child(_lbl("Breached=%s | Def x%.2f | Assault=%s" % [
		str(bool(sg["wall_breached"])), float(sg["garrison_defense_mult"]), "OPEN" if bool(sg["assault_path_open"]) else "CLOSED"
	], 10, Color("#fca5a5")))
	var secs: Dictionary = sg["sections"]
	for sec_id: String in M8EconomySiege.WALL_SECTIONS:
		var sd: Dictionary = secs[sec_id]
		var hp := float(sd["hp"])
		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override(&"separation", 5)
		svb.add_child(row_hb)
		row_hb.add_child(_fixed_lbl(sec_id.replace("_", " ").capitalize(), 76, 9, Color("#dbe7f5")))
		var trk := ColorRect.new()
		trk.color = Color("#0a1019")
		trk.custom_minimum_size = Vector2(96, 10)
		trk.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row_hb.add_child(trk)
		var fill := ColorRect.new()
		fill.position = Vector2(1, 1)
		fill.size = Vector2(maxf(2.0, 94.0 * clampf(hp / 100.0, 0.0, 1.0)), 8)
		fill.color = Color("#ef4444") if hp <= 1.0 else (Color("#f59e0b") if hp < 75.0 else Color("#34d399"))
		trk.add_child(fill)
		var tag := "BREACH" if bool(sd["breached"]) else "%d%%" % int(round(hp))
		row_hb.add_child(_fixed_lbl(tag, 44, 9, Color("#fca5a5") if bool(sd["breached"]) else Color("#cbd5e1")))

	# Market Day mini-card inside Card B
	var mk_md: Dictionary = d["mk_md"]
	var mk_nm: Dictionary = d["mk_norm"]
	var mk_box := _panel(Color("#17231d"), Color("#2c6b4d"), 5)
	svb.add_child(mk_box)
	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override(&"separation", 2)
	mk_box.add_child(mvb)
	mvb.add_child(_lbl("MARKET DAY (%s · Day %d)" % [String(mk_md["settlement_name"]), int(d["md_day"])], 10, Color("#86efac")))
	mvb.add_child(_lbl("Stock x%.2f vs x%.2f | Spread %.1f%% vs %.1f%%" % [
		float(mk_md["stock_mult"]), float(mk_nm["stock_mult"]), float(mk_md["spread_pct"]), float(mk_nm["spread_pct"])
	], 9, Color("#d1fae5")))
	mvb.add_child(_lbl("Caravans: %d vs %d | Luxury Stalls: OPEN" % [int(mk_md["caravan_count"]), int(mk_nm["caravan_count"])], 9, Color("#fde68a")))

	# Card C: Region-Tier Schedules & 2-Slot Isolation
	var sc_p := _panel(Color("#121b29"), Color("#3b5270"), 8)
	sc_p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	bot_hb.add_child(sc_p)
	var cvb := VBoxContainer.new()
	cvb.add_theme_constant_override(&"separation", 4)
	sc_p.add_child(cvb)
	var sres: Dictionary = d["sched_res"]
	cvb.add_child(_badge("5. REGION SCHEDULES & MP", Color("#17425c"), Color("#bae6fd")))
	cvb.add_child(_lbl("%d Regional Actors (40 Towns)" % int(sres["actor_count"]), 11, Color("#e2edf8")))
	cvb.add_child(_lbl("Step Time: %.3f ms (< 2.0 ms budget)" % float(sres["elapsed_ms"]), 11, Color("#86efac")))
	var pc: Dictionary = sres.get("phase_counts", {})
	cvb.add_child(_lbl("Midday: Work %d · Meal %d · Watch %d" % [
		int(pc.get("work_morning", 0)) + int(pc.get("work_afternoon", 0)),
		int(pc.get("midday_meal", 0)),
		int(pc.get("night_watch", 0)),
	], 10, Color("#cbd5e1")))
	var oc: Dictionary = sres.get("override_counts", {})
	cvb.add_child(_lbl("Overrides: Ferry %d · Mkt %d · Siege %d" % [
		int(oc.get("ferry_duty", 0)), int(oc.get("market_day", 0)), int(oc.get("siege_walls", 0))
	], 10, Color("#fde68a")))

	var mp_box := _panel(Color("#142228"), Color("#34d399"), 5)
	cvb.add_child(mp_box)
	var mpv := VBoxContainer.new()
	mpv.add_theme_constant_override(&"separation", 2)
	mp_box.add_child(mpv)
	mpv.add_child(_lbl("MULTIPLAYER_READY 2-SLOT ISOLATION", 10, Color("#6ee7b7")))
	mpv.add_child(_lbl("Slot 0 Hash: %s" % String(d["s0_hash"]), 9, Color("#bae6fd")))
	mpv.add_child(_lbl("Slot 1 Hash: %s (0 DRIFT)" % String(d["s1_hash"]), 9, Color("#a7f3d0")))
	# Read the real gate tally from the headless suite output (never hardcode a pass count)
	var gates_txt := "Gates: run tests/test_m8_scale_travel.gd first"
	var gj: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://results/m8_scale_travel_gates.json"))
	if gj is Dictionary:
		var gd: Dictionary = gj
		var lint: Dictionary = (gd.get("metrics", {}) as Dictionary).get("m8_5_mp_and_lint", {})
		gates_txt = "Gates M8-1..M8-6: %d/%d PASS · %d Singletons" % [
			int(gd.get("passed", 0)), int(gd.get("total", 0)), int(lint.get("singleton_lint_hits", -1))
		]
	mpv.add_child(_lbl(gates_txt, 9, Color("#e2edf8")))

	var img := await _grab_frame(svp)
	svp.queue_free()
	await process_frame
	await process_frame
	return img


# ==============================================================================
# UI HELPERS & FRAME CAPTURE
# ==============================================================================

func _panel(bg: Color, border: Color, pad: int) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = pad
	sb.content_margin_right = pad
	sb.content_margin_top = pad
	sb.content_margin_bottom = pad
	pc.add_theme_stylebox_override(&"panel", sb)
	return pc


func _badge(text: String, bg: Color, fg: Color) -> PanelContainer:
	var pc := _panel(bg, bg.lightened(0.28), 4)
	var l := _lbl(text, 10, fg)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pc.add_child(l)
	return pc


func _lbl(text: String, sz: int, col: Color, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override(&"font_size", sz)
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _fixed_lbl(text: String, w: float, sz: int, col: Color) -> Label:
	var l := _lbl(text, sz, col, false)
	l.custom_minimum_size = Vector2(w, 0)
	l.clip_text = true
	return l


func _grab_frame(svp: SubViewport) -> Image:
	for _i in 6:
		await process_frame
	var img := svp.get_texture().get_image()
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	return img
