extends SceneTree
## M4 Player Surfaces Gate Suite + Negative Controls (strictly multiplayer-ready, ZERO player singletons!)
## Run:
##   godot --headless --fixed-fps 60 --path spikes/m4_dungeon --script res://tests/test_m4_surfaces.gd
## Exit code = number of failed checks (0 = PASS).

const S := 1.0 / 16.0
const SINGLETON_PATTERNS := [
	[r'static var (the_)?player ', "a static player variable"],
	[r'static var (local_)?(player|controller)s?\s*[:=]', "a static player/controller store"],
	[r'static var player_\w+', "a static per-player store"],
	[r'/root/(Player|player)', "a fixed /root/Player path"],
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "a node path to Player"],
	[r'get_first_node_in_group\(&?"player"\)', "the player group lookup"],
	[r'add_to_group\(&?"player"\)', "a player group"],
	[r'PlayerController\.(instance|current|singleton)', "a controller singleton"],
	[r'Engine\.(register|get)_singleton\(&?"Player', "an engine singleton for the player"],
	[r'\b(is_local_player|local_player)\b', "a local-player flag in sim code"],
]

var checks: Array = []


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks.append({ok = ok, msg = msg})
	print(("  [PASS] " if ok else "  [FAIL] ") + msg)


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	print("=== M4 PLAYER SURFACES GATES ===")
	var t0 := Time.get_ticks_msec()

	# ------------------------------------------------------------------
	# Gate 1: 2-Player Isolation (Slot 0 actions NEVER leak into Slot 1!)
	# ------------------------------------------------------------------
	print("-- Gate 1: 2-Player Slot Isolation (rent, rest, labour, fines, shop, map, journal, wet_cold) --")
	var sim := ValleySurfaces.new(777)
	sim.join_player(0, 0x0001_0000_0000_0010, 100)
	sim.join_player(1, 0x0001_0000_0000_0020, 100)
	sim.set_hp(0, 45)
	sim.set_hp(1, 80)

	var p1_before := sim.player_state(1)
	var p1_hash_before := sim.slot_hash(1)
	var p1_needs_before := sim.needs.slot_hash(1)

	# Drive Slot 0 through wet_cold exposure (swimming/rain), room rent, sleep, day labour, fines, shop, map, journal.
	for i in 60:
		sim.needs.tick_slot(0, 0.1, {in_water = true, submersion = 0.85, ambient_temp_c = 5.0})
	var p0_wet_cold := sim.needs.state_of(0)
	check(float(p0_wet_cold.wetness) > 70.0 and float(p0_wet_cold.cold) > 40.0,
		"Slot 0 soaked & chilled (wet=%.1f, cold=%.1f)" % [float(p0_wet_cold.wetness), float(p0_wet_cold.cold)])

	# Reject sleep without lease first!
	sim.submit(0, &"sleep_rest", {hours = 8})
	sim.flush()
	check(int(sim.player_state(0).rest_count) == 0 and int(sim.player_state(0).hp) == 45,
		"Sleep without rented room lease is rejected (hp stays 45)")

	# Rent room & sleep -> restores Slot 0 HP to 100, dries & warms Slot 0, advances time!
	var hr0 := sim.world_hour
	sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	sim.submit(0, &"sleep_rest", {hours = 8})
	sim.flush()
	var p0_after_rest := sim.player_state(0)
	var p0_needs_rest := sim.needs.state_of(0)
	check(int(p0_after_rest.hp) == 100 and float(p0_needs_rest.wetness) == 0.0 and float(p0_needs_rest.cold) == 0.0 and sim.world_hour == hr0 + 8,
		"Slot 0 rented room + slept: hp=%d wet=%.1f cold=%.1f hour=%d->%d" % [
			int(p0_after_rest.hp), float(p0_needs_rest.wetness), float(p0_needs_rest.cold), hr0, sim.world_hour])

	# Day labour at smithy, sawmill, farmstead -> pays 24 + 18 + 14 = 56 copper & advances 18h.
	var coin_before_work := int(sim.player_state(0).coin)
	sim.submit(0, &"day_labour", {workplace = &"smithy"})
	sim.submit(0, &"day_labour", {workplace = &"sawmill"})
	sim.submit(0, &"day_labour", {workplace = &"farmstead"})
	sim.flush()
	check(int(sim.player_state(0).coin) == coin_before_work + 56 and int(sim.player_state(0).shifts_worked) == 3,
		"Slot 0 day labour paid exact wages (+56 copper across smithy/sawmill/farmstead)")

	# Fines: issue & pay fine #1; issue & resist fine #2 -> wanted & escalated bounty on Slot 0 ONLY.
	sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = 16, reason = &"trespass"})
	sim.flush()
	sim.submit(0, &"pay_fine", {fine_id = 1})
	sim.flush()
	check(int(sim.player_state(0).bounty) == 0 and not bool(sim.player_state(0).wanted),
		"Slot 0 paid fine #1 cleanly (bounty=0, wanted=false)")
	sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = 20, reason = &"brawl"})
	sim.flush()
	sim.submit(0, &"resist_fine", {fine_id = 2})
	sim.flush()
	check(bool(sim.player_state(0).wanted) and int(sim.player_state(0).bounty) == 30,
		"Slot 0 resisted fine #2 -> wanted=true, bounty escalated 20->30")

	# Market buy/sell + per-player map fog-of-war + map pins + journal on Slot 0.
	sim.submit(0, &"market_buy", {good = &"grain", qty = 4})
	sim.submit(0, &"market_sell", {good = &"grain", qty = 1})
	sim.submit(0, &"discover_tile", {tile = Vector2i(3, 4), kind = &"reliquary_entrance"})
	sim.submit(0, &"discover_tile", {tile = Vector2i(4, 4), kind = &"ford"})
	sim.submit(0, &"add_map_pin", {pos = Vector2i(3, 4), label = "Flooded Reliquary", confidence = 90})
	sim.submit(0, &"add_journal", {kind = &"quest", title = "Find the stolen relic", body = "Rumour points past the mill."})
	sim.flush()

	var p0_final := sim.player_state(0)
	var p1_after := sim.player_state(1)
	var p1_hash_after := sim.slot_hash(1)
	var p1_needs_after := sim.needs.slot_hash(1)

	check(int(p0_final.inventory[&"grain"]) == 3 and (p0_final.map_discovered as Dictionary).size() == 2 and (p0_final.journal as Array).size() >= 9,
		"Slot 0 state populated (grain=3, map_tiles=2, pins=1, journal=%d)" % (p0_final.journal as Array).size())
	check(p1_hash_before == p1_hash_after and p1_needs_before == p1_needs_after and JSON.stringify(p1_before) == JSON.stringify(p1_after),
		"2-PLAYER ISOLATION: Slot 1 is 100%% untouched (hash=%d, coin=%d, hp=%d, tiles=%d, journal=%d, wanted=%s)" % [
			p1_hash_after, int(p1_after.coin), int(p1_after.hp), (p1_after.map_discovered as Dictionary).size(),
			(p1_after.journal as Array).size(), p1_after.wanted])

	# Slot 1 independently discovers a different tile & buys timber -> Slot 0 stays unaffected!
	var p0_hash_mid := sim.slot_hash(0)
	sim.submit(1, &"discover_tile", {tile = Vector2i(10, 12), kind = &"pine_ridge"})
	sim.submit(1, &"market_buy", {good = &"timber", qty = 2})
	sim.flush()
	check(sim.slot_hash(0) == p0_hash_mid and (sim.player_state(1).map_discovered as Dictionary).has(Vector2i(10, 12)) and not (sim.player_state(0).map_discovered as Dictionary).has(Vector2i(10, 12)),
		"Reverse isolation: Slot 1 actions do not leak into Slot 0")

	# ------------------------------------------------------------------
	# Gate 2: Dynamic Local Settlement Price Shop + Deterministic Replay
	# ------------------------------------------------------------------
	print("-- Gate 2: Dynamic Price Multipliers (2x Famine) + Replay Determinism --")
	var shop_sim := ValleySurfaces.new(909)
	shop_sim.join_player(0, 0x2001, 500)
	var buy_1x := shop_sim.buy_price(&"grain")
	var sell_1x := shop_sim.sell_price(&"grain")
	shop_sim.submit(0, &"market_buy", {good = &"grain", qty = 2})
	shop_sim.flush()
	var coin_after_normal := int(shop_sim.player_state(0).coin)

	# 2.0x Famine price multiplier (20000 bp)
	shop_sim.submit(0, &"set_price_mult", {good = &"grain", mult_bp = 20000, reason = &"famine"})
	shop_sim.flush()
	var buy_2x := shop_sim.buy_price(&"grain")
	var sell_2x := shop_sim.sell_price(&"grain")
	check(buy_2x == buy_1x * 2 and sell_2x == sell_1x * 2,
		"2x famine multiplier doubles grain prices cleanly (buy %d->%d, sell %d->%d)" % [buy_1x, buy_2x, sell_1x, sell_2x])

	shop_sim.submit(0, &"market_buy", {good = &"grain", qty = 5})
	shop_sim.flush()
	var coin_after_famine_buy := int(shop_sim.player_state(0).coin)
	shop_sim.submit(0, &"market_sell", {good = &"grain", qty = 3})
	shop_sim.flush()
	var coin_after_famine_sell := int(shop_sim.player_state(0).coin)
	check(coin_after_normal - coin_after_famine_buy == buy_2x * 5 and coin_after_famine_sell - coin_after_famine_buy == sell_2x * 3,
		"Famine buy (-%d) and sell (+%d) coin transfers exact" % [buy_2x * 5, sell_2x * 3])

	# Replay determinism check over full command_log.
	var replayed := ValleySurfaces.replay(909, [{player_slot = 0, person_id = 0x2001, coin = 500}], shop_sim.command_log)
	check(replayed.state_hash() == shop_sim.state_hash() and replayed.slot_hash(0) == shop_sim.slot_hash(0),
		"Command replay reproduces bit-identical state_hash (%d)" % shop_sim.state_hash())

	# ------------------------------------------------------------------
	# Gate 3: wet_cold Needs Cycle + Negative Control (needs = off)
	# ------------------------------------------------------------------
	print("-- Gate 3: wet_cold Needs (water -> cold + shiver bark -> hearth dries & warms; control: off) --")
	var needs_on := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	var barks_seen: Array = []
	needs_on.bark_emitted.connect(func(sl: int, kind: StringName, txt: String) -> void: barks_seen.append([sl, kind, txt]))
	for i in 80:
		needs_on.tick_slot(0, 0.1, {in_water = true, submersion = 0.9, ambient_temp_c = 4.0, wind_chill = 0.5})
	var chilled := needs_on.state_of(0)
	check(float(chilled.wetness) >= 85.0 and float(chilled.cold) >= 50.0 and float(chilled.stamina_regen_mult) < 0.75 and not barks_seen.is_empty(),
		"wet_cold exposure: wet=%.1f cold=%.1f stam_mult=%.2f shiver_barks=%d" % [
			float(chilled.wetness), float(chilled.cold), float(chilled.stamina_regen_mult), barks_seen.size()])

	# Stand near hearth -> dries and warms completely!
	for i in 60:
		needs_on.tick_slot(0, 0.1, {in_water = false, near_hearth = true, hearth_strength = 1.2, ambient_temp_c = 18.0})
	var warmed := needs_on.state_of(0)
	check(float(warmed.wetness) < 1.0 and float(warmed.cold) < 1.0 and float(warmed.stamina_regen_mult) > 0.99,
		"Standing by hearth dries & warms cleanly (wet=%.1f cold=%.1f stam_mult=%.2f)" % [
			float(warmed.wetness), float(warmed.cold), float(warmed.stamina_regen_mult)])

	# Negative control: player.needs = off stays 0 under identical cold water exposure!
	var needs_off := NeedsSim.new(NeedsSim.MODE_OFF)
	var off_barks := 0
	needs_off.bark_emitted.connect(func(_s: int, _k: StringName, _t: String) -> void: off_barks += 1)
	for i in 80:
		needs_off.tick_slot(0, 0.1, {in_water = true, submersion = 0.9, ambient_temp_c = 4.0, wind_chill = 0.5})
	var st_off := needs_off.state_of(0)
	check(float(st_off.wetness) == 0.0 and float(st_off.cold) == 0.0 and float(st_off.stamina_regen_mult) == 1.0 and off_barks == 0,
		"Negative control (needs=off): stays 0 (wet=%.1f cold=%.1f barks=%d)" % [float(st_off.wetness), float(st_off.cold), off_barks])

	# ------------------------------------------------------------------
	# Gate 4: Swimming Physics (buoyancy, dive, surface, breath, shore exit) + Negative Control
	# ------------------------------------------------------------------
	print("-- Gate 4: Swimming Physics + VoxelLiquid + Negative Control (swim disabled sinks) --")
	var swim_res: Dictionary = await _test_swimming_physics()
	check(swim_res.liquid_mesh_ok, "VoxelLiquid.build_mesh produces non-empty water surface mesh (%d surfaces)" % swim_res.liquid_surfaces)
	check(swim_res.floats_ok, "Buoyancy floats Slot 0 near surface (feet=%.2fm vs bed=%.2fm, water=%.2fm, swimming=%s)" % [
		swim_res.float_y, swim_res.bed_y, swim_res.water_y, swim_res.was_swimming])
	check(swim_res.dive_breath_ok, "Diving submerges head & drains breath (dive_y=%.2fm, breath %.0f->%.0f)" % [
		swim_res.dive_y, 100.0, swim_res.breath_after_dive])
	check(swim_res.surface_recover_ok, "Surfacing raises head & recovers breath (surf_y=%.2fm, breath->%.0f)" % [
		swim_res.surf_y, swim_res.breath_after_surface])
	check(swim_res.shore_exit_ok and swim_res.falls == 0,
		"Clean water->shore exit with 0 falls/stuck (exit_y=%.2fm, dry=%s, on_floor=%s, falls=%d)" % [
			swim_res.exit_y, not swim_res.exit_in_water, swim_res.exit_on_floor, swim_res.falls])
	check(swim_res.neg_sinks_to_bed,
		"Negative control (swim disabled): Slot 1 sinks to lakebed (feet=%.2fm vs bed=%.2fm, swimming=%s)" % [
			swim_res.neg_y, swim_res.bed_y, swim_res.neg_swimming])

	# ------------------------------------------------------------------
	# Gate 5: Material SFX + Bark Voices + Player Singleton Lint
	# ------------------------------------------------------------------
	print("-- Gate 5: Material SFX, Bark Voices & Zero Player-Singleton Lint --")
	var aud := sim.audio
	aud.play_surface(0, VoxelPalette.Surface.STONE, &"step")
	aud.play_surface(0, VoxelPalette.Surface.WOOD, &"step")
	aud.play_surface(0, VoxelPalette.Surface.SEEP, &"land")
	var s0_ev := aud.events_for_slot(0)
	var bark_ev := s0_ev.filter(func(e: Dictionary) -> bool: return e.kind == &"bark" and (e.notes_hz as Array).size() >= 2)
	check(aud.surface_cue(VoxelPalette.Surface.STONE) == &"step_stone" and aud.surface_cue(VoxelPalette.Surface.WOOD) == &"step_wood" and aud.surface_cue(VoxelPalette.Surface.SEEP, &"land") == &"splash" and bark_ev.size() >= 4,
		"Material SFX table & deterministic bark voice contours active (%d slot-0 audio events, %d voiced barks)" % [s0_ev.size(), bark_ev.size()])

	var lint_hits := _lint_player_singletons(["res://dungeon", "res://surfaces"])
	check(lint_hits.is_empty(), "MULTIPLAYER_READY player-singleton lint: 0 hits across dungeon/ & surfaces/ (%s)" % [
		"CLEAN" if lint_hits.is_empty() else "; ".join(lint_hits)])

	# Summarize & write JSON artifact.
	var fails := 0
	for c: Dictionary in checks:
		if not c.ok:
			fails += 1
	var elapsed := Time.get_ticks_msec() - t0
	var out_f := FileAccess.open("res://results/surfaces_gates.json", FileAccess.WRITE)
	if out_f:
		out_f.store_string(JSON.stringify({total = checks.size(), failed = fails, elapsed_ms = elapsed, checks = checks}, "  "))
	print("M4 SURFACES GATES: %s (%d/%d passed, %d ms)" % ["PASS" if fails == 0 else "FAIL", checks.size() - fails, checks.size(), elapsed])
	quit(fails)


func _test_swimming_physics() -> Dictionary:
	var scene := Node3D.new()
	root.add_child(scene)

	# Build a 96x64x96 voxel basin:
	#   x in [0..60): deep basin floor at y = 8 (0.50m)
	#   x in [60..76): gentle stepped shore ramp rising 4 voxels per 5 going from y = 20 -> 32
	#   x in [76..96): dry shore plateau at y = 32 (2.00m)
	#   Water surface at y = 30.5 (1.906m) over x in [4..72), depth in basin = 22.5 vox = 1.41m (wait: let's use y_bed=4, y_water=34 -> 30 vox = 1.875m deep!).
	var sz := Vector3i(96, 64, 96)
	var pal := VoxelPalette.new(&"overworld")
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)
	var stone_id: int = pal.groups[&"stone"][0]
	var sand_id: int = pal.groups[&"sand"][0]
	var grass_id: int = pal.groups[&"grass"][0]

	# Solid basin bed at y = 0..3 (surface y = 4).
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, 3, sz.z - 1), stone_id)
	# Perimeter outer retaining walls so nobody leaves the tank.
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(3, 44, sz.z - 1), stone_id)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, 44, 3), stone_id)
	vol.fill_box(Vector3i(0, 0, sz.z - 4), Vector3i(sz.x - 1, 44, sz.z - 1), stone_id)
	# Stepped shore ramp on +X side: rises by 4 vox every 6 vox from x=52 (y=20) up to x=76 (y=36).
	for step_i in 5:
		var x0 := 52 + step_i * 6
		var y_top := 20 + step_i * 4   # 20, 24, 28, 32, 36
		vol.fill_box(Vector3i(x0, 4, 4), Vector3i(x0 + 5, y_top - 1, sz.z - 5), sand_id)
	# Dry grass plateau x in [82..95] at y = 36 (top surface y = 36).
	vol.fill_box(Vector3i(82, 4, 4), Vector3i(sz.x - 1, 35, sz.z - 5), grass_id)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, true):
		var faces: PackedVector3Array = ch.faces
		if not faces.is_empty():
			RigWorld.add_collision(scene, faces)

	# Build VoxelLiquid WaterField at surface y = 34.0 voxels (2.125 m; basin depth = 30 vox = 1.875 m!).
	var water_vox := 34.0
	var wf := SwimController.WaterField.new(Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	wf.fill_rect(4, 4, 76, sz.z - 4, water_vox)
	var liq_mesh := wf.build_liquid_mesh(8)
	var liquid_ok := liq_mesh != null and liq_mesh.get_surface_count() > 0

	var swim := SwimController.new(wf.query_world_y)
	var slots := PlayerSlots.new()
	var bus := CommandBus.new(slots)
	var mat := StandardMaterial3D.new()

	await physics_frame
	await physics_frame

	# Spawn Slot 0 over deep water (x=28, z=48, y=34 -> 2.125m).
	var a0 := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 48.0) * S, PI * 0.5, mat, mat, RigParts.villager(), &"", 5001)
	a0.standalone = false
	a0.slot = slots.join(a0.actor_id, 0, 0)
	a0.swim_controller = swim
	bus.register_actor(a0.actor_id, a0.execute)
	var src0 := CommandSource.new(bus, a0.actor_id, 0)

	# Phase A: Float & tread water for 120 frames (2.0 s).
	var t_idx := 1
	for f in 120:
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		await physics_frame
	var float_y := a0.global_position.y
	var bed_y := 4.0 * S
	var water_y := water_vox * S
	var st_float := swim.state_of(0)
	var floats_ok := bool(st_float.swimming) and float_y > bed_y + 0.60 and float_y < water_y - 0.50 and float(st_float.breath) >= 99.0

	# Phase B: Dive underwater (vertical = -1.0) for 110 frames -> head goes under, breath drains!
	src0.send(&"swim", {"vertical": -1.0})
	for f in 110:
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		await physics_frame
	var dive_y := a0.global_position.y
	var st_dive := swim.state_of(0)
	var breath_dive := float(st_dive.breath)
	var dive_ok := dive_y < float_y - 0.35 and bool(st_dive.head_under) and breath_dive < 90.0

	# Phase C: Surface (vertical = +1.0) for 120 frames -> head rises above water, breath recovers!
	src0.send(&"swim", {"vertical": 1.0})
	for f in 120:
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		await physics_frame
	var surf_y := a0.global_position.y
	var st_surf := swim.state_of(0)
	var breath_surf := float(st_surf.breath)
	var surf_ok := surf_y > dive_y + 0.30 and not bool(st_surf.head_under) and breath_surf > breath_dive + 5.0

	# Phase D: Swim toward the +X stepped shore bank and exit cleanly onto dry ground (x >= 84, y = 36*S = 2.25m).
	src0.send(&"swim", {"vertical": 0.4})
	src0.send(&"move", {"dir": Vector3(1.0, 0.0, 0.0)})
	src0.send(&"look", {"yaw": PI * 0.5, "pitch": 0.0})
	var falls := 0
	for f in 360:
		if a0.global_position.x > 85.0 * S and a0.is_on_floor():
			break
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		if a0.global_position.y < 1.0 * S:
			falls += 1
		await physics_frame
	src0.send(&"move", {"dir": Vector3.ZERO})
	src0.send(&"swim", {"vertical": 0.0})
	for f in 20:
		bus.step(t_idx)
		t_idx += 1
		a0.tick(1.0 / 60.0)
		await physics_frame
	var exit_pos := a0.global_position
	var exit_on_floor := a0.is_on_floor()
	var st_exit := swim.state_of(0)
	var exit_ok := exit_pos.x >= 80.0 * S and not bool(st_exit.in_water) and exit_on_floor and absf(exit_pos.y - 36.0 * S) < 0.2

	# Phase E: Negative Control (swim disabled -> Slot 1 sinks straight to the lakebed!).
	var swim_off := SwimController.new(wf.query_world_y)
	swim_off.enabled = false
	var a1 := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 32.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5002)
	a1.standalone = false
	a1.slot = slots.join(a1.actor_id, 0, 1)
	a1.swim_controller = swim_off
	bus.register_actor(a1.actor_id, a1.execute)
	for f in 120:
		bus.step(t_idx)
		t_idx += 1
		a1.tick(1.0 / 60.0)
		await physics_frame
	var neg_y := a1.global_position.y
	var st_neg := swim_off.state_of(1)
	var neg_sinks := (not bool(st_neg.swimming)) and absf(neg_y - bed_y) < 0.15 and bool(st_neg.head_under)

	scene.queue_free()
	await physics_frame
	await physics_frame
	return {
		liquid_mesh_ok = liquid_ok,
		liquid_surfaces = liq_mesh.get_surface_count() if liq_mesh else 0,
		floats_ok = floats_ok,
		float_y = float_y,
		bed_y = bed_y,
		water_y = water_y,
		was_swimming = bool(st_float.swimming),
		dive_breath_ok = dive_ok,
		dive_y = dive_y,
		breath_after_dive = breath_dive,
		surface_recover_ok = surf_ok,
		surf_y = surf_y,
		breath_after_surface = breath_surf,
		shore_exit_ok = exit_ok,
		exit_y = exit_pos.y,
		exit_in_water = bool(st_exit.in_water),
		exit_on_floor = exit_on_floor,
		falls = falls,
		neg_sinks_to_bed = neg_sinks,
		neg_y = neg_y,
		neg_swimming = bool(st_neg.swimming),
	}


func _lint_player_singletons(dirs: Array) -> Array[String]:
	var regs := []
	for p: Array in SINGLETON_PATTERNS:
		var r := RegEx.new()
		r.compile(p[0])
		regs.append([r, p[1]])
	var hits: Array[String] = []
	for dir: String in dirs:
		var d := DirAccess.open(dir)
		if d == null:
			continue
		for f: String in d.get_files():
			if not f.ends_with(".gd"):
				continue
			var fp := dir.path_join(f)
			var lines := FileAccess.get_file_as_string(fp).split("\n")
			for i in lines.size():
				var line := lines[i]
				if line.strip_edges().begins_with("#"):
					continue
				for rp: Array in regs:
					if (rp[0] as RegEx).search(line):
						hits.append("%s:%d (%s)" % [fp, i + 1, rp[1]])
	return hits
