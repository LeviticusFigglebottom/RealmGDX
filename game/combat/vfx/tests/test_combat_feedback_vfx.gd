extends SceneTree
## CombatFeedbackVfx budgets and lifetimes (docs/COMBAT_CONTROLS_AUDIT_SPEC.md 6.1 and 6.3). Headless.
## Run: godot --headless --path game --script res://combat/vfx/tests/test_combat_feedback_vfx.gd   (exit = failed checks)

var fails := 0
var checks := 0


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


## Where two weapons meet (lead, 12-30): thin, along the blades, the metal's colours, gone in a quarter of a second, a light that is gone sooner.
func _clash(vfx: CombatFeedbackVfx, cam: Camera3D) -> void:
	var dt := 1.0 / 60.0
	var a := Vector3(1, 0.4, 0).normalized()
	var b := Vector3(-0.8, 0.7, 0.1).normalized()
	for planted: bool in [false, true]:
		var longest := 0.0
		var last := 0.0
		var core := 0
		var lit := 0
		var along := 0
		var flying := 0
		var n := 0
		for kind: String in ["parry", "steel", "shield", "stone", "wood"]:
			for dist: float in [1.6, 3.0, 9.0, 20.0]:
				vfx.clear_all()
				vfx.spawn_clash(kind, cam.global_position + Vector3(0, 0, -dist), Vector3.BACK, [a, b], ["steel", "steel"], "clash%d%s" % [n, planted])
				n += 1
				if planted:                    # as it was: a cube three voxels wide, a tenth of a second long, its sparks all toward the lens and half as long again
					for c: Dictionary in vfx._cubes:
						c["life"] = 0.30
						c["max_life"] = 0.30
						c["vel"] = Vector3.BACK * 3.6
						if float(c["hang"]) >= 1.0:
							c.erase("fine")
							c["size"] = 3.0 * CombatFeedbackVfx.VOXEL
				for i in 40:
					vfx.step(dt)
					var cubes := vfx.debug_drawn_cubes()
					if not cubes.is_empty():
						last = maxf(last, float(i + 1) * dt)
					var still := 0
					for row: Dictionary in cubes:
						if row["kind"] == "burst":
							longest = maxf(longest, float(row["size"]))
					for c: Dictionary in vfx._cubes:
						if float(c["hang"]) >= 1.0:
							still = i + 1
						elif i == 0 and not c.has("matter"):
							flying += 1
							var v := (c["vel"] as Vector3).normalized()
							along += int(maxf(absf(v.dot(a)), absf(v.dot(b))) > cos(deg_to_rad(35.0)))
					core = maxi(core, still)
					for li: OmniLight3D in vfx._lights:
						if li.visible:
							lit = maxi(lit, i + 1)
		var said := "the longest thing %.1f cm, the last of it gone after %.2f s, core %d frames, light %d, %d of %d sparks along the blades" % [longest * 100.0, last, core, lit, along, flying]
		if planted:
			check(longest > 0.06 and last > 0.25 and core > 3 and along < flying / 2, "SK1 planted, as it was, is caught: " + said)
		else:
			check(longest > 0.0 and longest <= 0.06 and last <= 0.25 and core >= 2 and core <= 3 and lit >= 3 and lit <= 7 and along == flying, "SK1 a clash from 1.6 to 20 m: " + said)
	# The colours are the metal's: no two metals alike, none white all over, and wood strikes no spark and no light.
	var seen := {}
	var white := 0
	for metal: String in CombatFeedbackVfx.CLASH_METAL:
		vfx.clear_all()
		vfx.spawn_clash("steel", cam.global_position + Vector3(0, 0, -3), Vector3.BACK, [a, b], [metal], "metal_" + metal)
		for i in 5:
			vfx.step(dt)
		var tone := ""
		for row: Dictionary in vfx.debug_drawn_cubes():
			var c: Color = row["color"]
			tone += c.to_html(false)
			white += int(minf(c.r, minf(c.g, c.b)) > 0.95)
		seen[tone] = true
	vfx.clear_all()
	vfx.spawn_clash("wood", cam.global_position + Vector3(0, 0, -3), Vector3.BACK, [a], ["steel"], "wood")
	vfx.step(dt)
	var fire := vfx._cubes.filter(func(c: Dictionary) -> bool: return not c.has("matter")).size() + vfx._lights.filter(func(l: OmniLight3D) -> bool: return l.visible).size()
	check(seen.size() == CombatFeedbackVfx.CLASH_METAL.size() and white == 0 and fire == 0 and vfx._cubes.size() > 3, "SK2 %d metals, %d different sparks, %d white ones; off wood %d splinters, no spark, no light (%d)" % [CombatFeedbackVfx.CLASH_METAL.size(), seen.size(), white, vfx._cubes.size(), fire])
	vfx.clear_all()


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var vfx := CombatFeedbackVfx.new()
	root.add_child(vfx)
	await process_frame
	# Telegraph: lasts exactly as long as it is refreshed.
	var floor_s := CombatProfiles.telegraph_min_sec()
	var frames := 0
	var t := 0.0
	var seen_strike := false
	while t < floor_s:
		vfx.set_telegraph("enc:bandit", Vector3(2, 0, 2), t / floor_s, false)
		vfx.step(1.0 / 60.0)
		frames += 1
		t += 1.0 / 60.0
		if vfx.telegraph_cube_count() != CombatFeedbackVfx.TELEGRAPH_CUBES:
			fails += 1
	check(frames >= 24 and vfx.has_telegraph("enc:bandit"), "a 0.40 s windup shows its telegraph for all %d frames (%d cubes each frame)" % [frames, CombatFeedbackVfx.TELEGRAPH_CUBES])
	vfx.step(1.0 / 60.0)
	vfx.step(1.0 / 60.0)
	check(not vfx.has_telegraph("enc:bandit") and vfx.telegraph_cube_count() == 0, "the tell is gone the frame after the enemy stops winding up")
	for i in 5:
		vfx.set_telegraph("e%d" % i, Vector3(float(i), 0, 0), 0.5, i % 2 == 0)
	vfx.step(1.0 / 60.0)
	check(vfx.telegraph_cube_count() == 3 * CombatFeedbackVfx.TELEGRAPH_CUBES_HEAVY + 2 * CombatFeedbackVfx.TELEGRAPH_CUBES and vfx.telegraph_cube_count() <= CombatFeedbackVfx.MAX_TELEGRAPH_CUBES and vfx.telegraph_count() == 5, "five enemies winding up at once (three heavy): %d boxes, cap %d" % [vfx.telegraph_cube_count(), CombatFeedbackVfx.MAX_TELEGRAPH_CUBES])
	vfx.clear_all()
	# Bursts.
	var n_block := vfx.spawn_block_spark(Vector3(0, 1, 0), Vector3.UP, false, "a")
	check(n_block == int(CombatFeedbackVfx.CLASH_SPARKS.steel) + 1 and vfx.live_cube_count() == n_block, "a blow on a blade: %d sparks and a core (%d)" % [int(CombatFeedbackVfx.CLASH_SPARKS.steel), n_block])
	var n_parry := vfx.spawn_parry_spark(Vector3(0, 1, 0), Vector3.UP, "a")
	check(n_parry > n_block, "a parry throws more than a block (%d)" % n_parry)
	check(vfx.spawn_hit(Vector3(0, 1, 0), Vector3.UP, "flesh", "a") == 0, "a hit on flesh strikes no light")
	var n_hit := vfx.spawn_hit(Vector3(0, 1, 0), Vector3.UP, "plate", "a")
	check(n_hit == 3, "a hit on plate: 3 splinters (%d)" % n_hit)
	check(vfx.spawn_block_spark(Vector3.ZERO, Vector3.UP, false, "a") == 0 and vfx.events_dropped == 1, "a 4th event inside a second from one source is dropped")
	check(vfx.spawn_guard_break(Vector3.ZERO, "b") == 8, "guard break: 8 cubes, the most one event may throw")
	for i in 30:
		vfx.spawn_guard_break(Vector3.ZERO, "src%d" % i)
	check(vfx.live_cube_count() <= CombatFeedbackVfx.MAX_BURST_CUBES, "30 guard breaks at once: %d live cubes, cap %d" % [vfx.live_cube_count(), CombatFeedbackVfx.MAX_BURST_CUBES])
	for i in 40:
		vfx.step(1.0 / 60.0)
	check(vfx.live_cube_count() == 0, "every cube is gone 0.67 s later")
	# Same events, same sparks (no RNG).
	var a := CombatFeedbackVfx.new()
	var b := CombatFeedbackVfx.new()
	a.spawn_parry_spark(Vector3(1, 1, 1), Vector3(0.3, 0.8, 0.1), "x")
	b.spawn_parry_spark(Vector3(1, 1, 1), Vector3(0.3, 0.8, 0.1), "x")
	a.step(0.05)
	b.step(0.05)
	var same := a._cubes.size() == b._cubes.size()
	for i in a._cubes.size():
		same = same and (a._cubes[i]["pos"] as Vector3).is_equal_approx(b._cubes[i]["pos"] as Vector3)
	check(same, "two runs of the same event throw the same cubes")
	a.free()
	b.free()
	# Hit flash on a target's meshes, restored afterwards.
	var body := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = BoxMesh.new()
	body.add_child(mi)
	root.add_child(body)
	check(vfx.flash_target(body) == 1 and mi.material_overlay != null, "hit flash overlays the target's meshes")
	for i in 8:
		vfx.step(1.0 / 60.0)
	check(mi.material_overlay == null, "and is taken off 0.09 s later")
	check(CombatFeedbackVfx.snap(Vector3(0.07, 0.10, -0.02)).is_equal_approx(Vector3(0.0625, 0.125, 0.0)), "cubes sit on the 1/16 m grid")
	body.free()
	# Near the lens (first person): no burst cube is drawn inside NEAR_CULL_M, and none is larger than one
	# voxel per NEAR_VOXEL_STEP_M of distance. From a boom's length the same spark keeps its 3-voxel cubes.
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.make_current()
	await process_frame
	vfx.clear_all()
	var worst_frac := 0.0
	var too_near := 0
	var drawn := 0
	for dist: float in [0.4, 1.0, 1.4, 2.0]:
		vfx.spawn_block_spark(Vector3(0, 0, -dist), Vector3.UP, false, "near%.1f" % dist)
		vfx.spawn_hit(Vector3(0.1, 0, -dist), Vector3.UP, "plate", "nearhit%.1f" % dist)
	for i in 30:
		vfx.step(1.0 / 60.0)
		for row: Dictionary in vfx.debug_drawn_cubes():
			if row["kind"] != "burst":
				continue
			var d := (row["pos"] as Vector3).length()
			drawn += 1
			if d < CombatFeedbackVfx.NEAR_CULL_M - 0.07:      # a cube snaps to the grid: allow one voxel
				too_near += 1
			worst_frac = maxf(worst_frac, float(row["size"]) / (2.0 * maxf(d, 0.01) * tan(deg_to_rad(cam.fov) * 0.5)))
	check(drawn > 0 and too_near == 0, "sparks thrown 0.4 to 2.0 m from the lens: none of %d drawn cubes is inside the near cull" % drawn)
	check(worst_frac <= 0.065, "and the largest covers %.1f%% of the screen height (limit 6.5%%; it was 19%%)" % (worst_frac * 100.0))
	# The star of a landed blow is one small thing before the lens, not five squares standing apart (seen at the wood's edge,
	# 2026-12-22). Planted: the star as it was, its points half its heart, farther out and held in one by one.
	var wide := {}
	for planted: bool in [false, true]:
		wide[planted] = 0.0
		for dist: float in [0.95, 1.05, 1.2, 1.4, 2.0]:
			vfx.clear_all()
			vfx._flash_star(Vector3(0, 0, -dist), CombatFeedbackVfx.IMPACT_STAR_SCREEN)
			if planted:
				for c: Dictionary in vfx._cubes:
					var off := (c["pos"] as Vector3) - (c["mid"] as Vector3)
					if off.length() > 0.001:
						c["pos"] = (c["mid"] as Vector3) + off * (0.8 / 0.6)
						c["size"] = float(c["size"]) * (0.5 / 0.4)
					c.erase("mid")
			vfx.step(1.0 / 60.0)
			var lo := INF
			var hi := -INF
			for row: Dictionary in vfx.debug_drawn_cubes():
				if row["kind"] == "burst":
					lo = minf(lo, (row["pos"] as Vector3).x - float(row["size"]) * 0.5)
					hi = maxf(hi, (row["pos"] as Vector3).x + float(row["size"]) * 0.5)
			if hi > lo:
				wide[planted] = maxf(wide[planted], (hi - lo) / (2.0 * dist * tan(deg_to_rad(cam.fov) * 0.5)))
	check(float(wide[false]) <= 0.10 and float(wide[true]) > 0.12, "a landed blow's star from 0.95 to 2 m before the lens is at most %.1f%% of the screen height across (limit 10%%; planted, as it was: %.1f%%)" % [float(wide[false]) * 100.0, float(wide[true]) * 100.0])
	vfx.clear_all()
	vfx.spawn_block_spark(Vector3(0, 0, -4.2), Vector3.UP, false, "far")
	vfx.step(1.0 / 60.0)
	var far_max := 0.0
	for row: Dictionary in vfx.debug_drawn_cubes():
		far_max = maxf(far_max, float(row["size"]))
	check(far_max > 0.0 and far_max <= CombatFeedbackVfx.VOXEL * 2.0, "from 4.2 m the longest spark is no longer than 2 voxels (%.3f m)" % far_max)
	# Splinters, not blocks: nothing a blow strikes is thicker than 5 cm (planted: a cube of the old size is caught).
	var thick := {}
	for planted: bool in [false, true]:
		vfx.clear_all()
		vfx.spawn_block_spark(Vector3(0, 0, -3.0), Vector3.UP, false, "thin%s" % planted)
		vfx.spawn_impact(Vector3(0, 0, -3.0), Vector3.UP, "sparks", CombatImpactFeel.doc().vfx.classes.sparks, 1.5, Vector3.RIGHT, CombatImpactFeel.doc().vfx.streak, "imp%s" % planted)
		if planted:
			for c: Dictionary in vfx._cubes:
				c["size"] = 2.0 * CombatFeedbackVfx.VOXEL
				c.erase("fine")
		vfx.step(1.0 / 60.0)
		thick[planted] = 0.0
		for s: Vector3 in vfx._drawn_scale:
			thick[planted] = maxf(thick[planted], minf(s.x, s.y))
	check(float(thick[false]) <= 0.05 and float(thick[true]) > 0.05, "the thickest spark 3 m off is %.3f m (limit 5 cm; planted %.3f)" % [thick[false], thick[true]])
	vfx.clear_all()
	vfx.spawn_block_spark(Vector3(0, 0, -4.2), Vector3.UP, false, "far2")
	vfx.step(1.0 / 60.0)
	_clash(vfx, cam)
	vfx.clear_all()
	vfx.spawn_block_spark(Vector3(0, 0, -4.2), Vector3.UP, false, "far3")
	vfx.step(1.0 / 60.0)
	# P3 (lead review: the block spark read as one flat yellow blob): the motes fly apart at once, on a hot ramp.
	for i in 4:
		vfx.step(1.0 / 60.0)
	var cells := {}
	var shades := {}
	for row: Dictionary in vfx.debug_drawn_cubes():
		cells[str(row["pos"])] = true
		shades[(row["color"] as Color).to_html(false)] = true
	check(cells.size() >= 7 and shades.size() >= 3, "4 frames after a block: %d separate motes in %d shades (not one blob)" % [cells.size(), shades.size()])
	# A dying cube cools to ember; it never darkens to brown.
	vfx.clear_all()
	vfx.spawn_block_spark(Vector3(0, 0, -6.0), Vector3.UP, false, "cool")
	var min_red := 1.0
	for i in 26:
		vfx.step(1.0 / 60.0)
		for row: Dictionary in vfx.debug_drawn_cubes():
			min_red = minf(min_red, (row["color"] as Color).r)
	check(min_red >= 0.75, "a spark's red channel never falls under 0.75 as it dies (%.2f)" % min_red)
	# The tell is one marker over the head: a 9-segment arc that lights from both ends to its crown, a chevron
	# (two for a heavy blow) and the glint; nothing of it between the lens and the body.
	vfx.clear_all()
	vfx.set_telegraph("marker", Vector3(0, -1.7, -3.0), 0.5, false)
	vfx.step(1.0 / 60.0)
	var parts := vfx.debug_drawn_cubes()
	var lit := 0
	var lowest := 99.0
	for i in CombatFeedbackVfx.ARC_SEGMENTS:
		var seg: Dictionary = parts[i * 2]
		lowest = minf(lowest, (seg["pos"] as Vector3).y)
		if (seg["color"] as Color).is_equal_approx(CombatFeedbackVfx.COLOR_TELEGRAPH_LIGHT):
			lit += 1
	check(parts.size() == CombatFeedbackVfx.TELEGRAPH_CUBES and lit == 6,
		"half way through a light windup: %d boxes, 6 of 9 arc segments lit (%d)" % [parts.size(), lit])
	check(lowest > 0.03, "the arc is above the head (lowest segment %.2f m over the head top)" % lowest)
	vfx.set_telegraph("marker", Vector3(0, -1.7, -3.0), 0.5, true)
	vfx.step(1.0 / 60.0)
	check(vfx.debug_drawn_cubes().size() == CombatFeedbackVfx.TELEGRAPH_CUBES_HEAVY, "a heavy blow adds a second chevron (%d boxes)" % vfx.debug_drawn_cubes().size())
	# It never reads as a disc: seen face on, the arc is a thin band at its radius, open below by a wide gap,
	# and its middle is empty but for the chevron. Seen from any side it is the same flat glyph turned to the
	# lens, never a ring lying on the ground or a plate seen edge-on.
	for view: Array in [[0.0, Vector3(0, -1.7, -3.0)], [PI * 0.5, Vector3(-3.0, -1.7, 0)], [PI * 0.25, Vector3(-2.12, -1.7, -2.12)]]:
		vfx.clear_all()
		cam.rotation = Vector3(0.0, float(view[0]), 0.0)
		var feet_at: Vector3 = view[1]
		vfx.set_telegraph("disc", feet_at, 0.9, false)
		vfx.step(1.0 / 60.0)
		var marker := vfx.debug_drawn_cubes()
		var to_lens := (-feet_at * Vector3(1, 0, 1)).normalized()
		var lens_right := Vector3.UP.cross(to_lens).normalized()
		# P3 round five: the marker is drawn nearer the lens on the same line of sight, so a near foe's hair never hides it.
		var arc_centre := vfx.toward_lens(feet_at + Vector3(0.0, 1.7 + CombatFeedbackVfx.ARC_LIFT_M, 0.0), CombatFeedbackVfx.TELL_PULL_M)
		var ms := vfx.marker_scale(arc_centre)
		var rad := CombatFeedbackVfx.ARC_RADIUS_VOX * CombatFeedbackVfx.VOXEL * ms
		var vx := CombatFeedbackVfx.VOXEL * ms
		var angles: Array[float] = []
		var band_ok := true
		for i in CombatFeedbackVfx.ARC_SEGMENTS:
			var rel: Vector3 = (marker[i * 2]["pos"] as Vector3) - arc_centre
			var flat := Vector2(rel.dot(lens_right), rel.y)
			angles.append(rad_to_deg(atan2(flat.y, flat.x)))
			band_ok = band_ok and absf(flat.length() - rad) <= 0.75 * vx
		angles.sort()
		var widest := 0.0
		var gap_mid := 0.0
		for i in angles.size():
			var nxt := angles[(i + 1) % angles.size()] + (360.0 if i == angles.size() - 1 else 0.0)
			if nxt - angles[i] > widest:
				widest = nxt - angles[i]
				gap_mid = wrapf(angles[i] + widest * 0.5, -180.0, 180.0)
		var inner_area := 0.0
		var flat_ok := true
		for k in marker.size():
			var row: Dictionary = marker[k]
			var rel2: Vector3 = (row["pos"] as Vector3) - arc_centre
			flat_ok = flat_ok and absf(rel2.dot(to_lens)) <= 0.5 * vx
			if k % 2 == 0 and Vector2(rel2.dot(lens_right), rel2.y).length() < 0.6 * rad:
				var sc: Vector3 = row["scale"]
				inner_area += sc.x * sc.y
		var fill := inner_area / (PI * rad * rad)
		check(band_ok and widest >= 120.0 and absf(gap_mid + 90.0) <= 15.0 and fill < 0.15 and flat_ok,
			"seen from %.0f deg: an arc, not a disc (band %s, open %.0f deg below at %.0f, middle %.0f%% filled, flat to the lens %s)" % [
			rad_to_deg(float(view[0])), str(band_ok), widest, gap_mid, fill * 100.0, str(flat_ok)])
	cam.rotation = Vector3.ZERO
	# P3 (lead review: in first person the arc was huge and covered the compass): the marker's extent on screen is
	# capped, near or far.
	var worst_marker := 0.0
	for dist: float in [1.0, 1.5, 2.5, 4.0, 8.0]:
		vfx.clear_all()
		vfx.set_telegraph("cap", Vector3(0, -1.7, -dist), 0.5, true)
		vfx.step(1.0 / 60.0)
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		var parts_c := vfx.debug_drawn_cubes()
		for k in CombatFeedbackVfx.ARC_SEGMENTS * 2 + CombatFeedbackVfx.CHEVRON_PARTS * 2:
			var pp: Vector3 = parts_c[k]["pos"]
			lo = Vector2(minf(lo.x, pp.x), minf(lo.y, pp.y))
			hi = Vector2(maxf(hi.x, pp.x), maxf(hi.y, pp.y))
		var view_h := 2.0 * dist * tan(deg_to_rad(cam.fov) * 0.5)
		worst_marker = maxf(worst_marker, maxf(hi.x - lo.x, hi.y - lo.y) / view_h)
	check(worst_marker <= CombatFeedbackVfx.MARKER_SCREEN_CAP + 0.01, "a wind-up marker 1 to 8 m away spans at most %.1f%% of the screen height (cap %.1f%%; it was about 17%% in third person)" % [worst_marker * 100.0, CombatFeedbackVfx.MARKER_SCREEN_CAP * 100.0])
	vfx.clear_all()
	vfx.set_telegraph("marker", Vector3(0, -1.7, -3.0), 0.5, true)
	vfx.step(1.0 / 60.0)
	check(vfx.telegraph_color(true, 0.5) != vfx.telegraph_color(false, 0.5) and vfx.telegraph_color(false, 0.9) == CombatFeedbackVfx.COLOR_TELEGRAPH_STRIKE,
		"light and heavy differ; the last frames are white")
	vfx.set_colour_blind_mode("deuteranopia")
	check(vfx.telegraph_color(false, 0.5) == CombatFeedbackVfx.COLOR_TELEGRAPH_LIGHT_CB and vfx.telegraph_color(true, 0.5) == CombatFeedbackVfx.COLOR_TELEGRAPH_HEAVY_CB,
		"the colour-vision cue pref swaps to sky blue and vermillion")
	vfx.set_colour_blind_mode("off")
	# A hit's cubes are gone in HIT_LIFE_S.
	vfx.clear_all()
	vfx.spawn_hit(Vector3(0, 0, -4.0), Vector3.UP, "plate", "hitlife")
	var steps := 0
	while vfx.live_cube_count() > 0 and steps < 60:
		vfx.step(1.0 / 60.0)
		steps += 1
	check(float(steps) / 60.0 <= CombatFeedbackVfx.HIT_LIFE_S + 0.02, "a hit's cubes are gone after %.2f s (limit %.2f)" % [float(steps) / 60.0, CombatFeedbackVfx.HIT_LIFE_S])
	cam.free()
	vfx.free()
	await process_frame
	print("COMBAT FEEDBACK VFX: %d checks, %d failed" % [checks, fails])
	quit(fails)
