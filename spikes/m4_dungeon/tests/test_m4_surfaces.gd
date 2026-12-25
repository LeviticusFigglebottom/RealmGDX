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
	# Gate 0: Standalone SwimController + CommandBus (BEFORE ValleySurfaces is ever instantiated!)
	# ------------------------------------------------------------------
	print("-- Gate 0: Standalone SwimController & CommandOps.BUILTIN(&\"swim\") --")
	var swim_builtin := CommandOps.has(&"swim")
	var sa_slots := PlayerSlots.new()
	var sa_bus := CommandBus.new(sa_slots)
	sa_slots.join(9001, 0, 0)
	var sa_src := CommandSource.new(sa_bus, 9001, 0)
	var swim_err := sa_src.send(&"swim", {"vertical": -1.0})
	check(swim_builtin and swim_err == "",
		"Standalone &'swim' op available before ValleySurfaces.new() (builtin=%s, send_err='%s')" % [swim_builtin, swim_err])

	# ------------------------------------------------------------------
	# Gate 1: 2-Player Isolation + CommandBus/PlayerSlots lifecycle + Rule 8 Time Compression
	# ------------------------------------------------------------------
	print("-- Gate 1: 2-Player Slot Isolation, CommandBus Lifecycle & Rule 8 Agreement --")
	var sim := ValleySurfaces.new(777)
	sim.join_player(0, 0x0001_0000_0000_0010, 100)
	sim.join_player(1, 0x0001_0000_0000_0020, 100)
	sim.set_hp(0, 45)
	sim.set_hp(1, 80)

	var p1_before := sim.player_state(1)
	var p1_hash_before := sim.slot_hash(1)
	var p1_needs_before := sim.needs.slot_hash(1)

	# Drive Slot 0 wet_cold exposure via authoritative tick_needs commands.
	for i in 60:
		sim.tick_needs(0, 0.1, {in_water = true, submersion = 0.85, ambient_temp_c = 5.0})
	sim.flush()
	var p0_wet_cold := sim.needs.state_of(0)
	check(float(p0_wet_cold.wetness) > 70.0 and float(p0_wet_cold.cold) > 40.0,
		"Slot 0 soaked & chilled via command queue (wet=%.1f, cold=%.1f)" % [float(p0_wet_cold.wetness), float(p0_wet_cold.cold)])

	# Reject sleep without lease first!
	sim.submit(0, &"sleep_rest", {hours = 8})
	sim.flush()
	check(int(sim.player_state(0).rest_count) == 0 and int(sim.player_state(0).hp) == 45,
		"Sleep without rented room lease is rejected (hp stays 45)")

	# Rule 8 (2+ players): Slot 0 alone requesting sleep_rest does NOT unilaterally advance world_hour!
	var hr0 := sim.world_hour
	sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	sim.submit(0, &"sleep_rest", {hours = 8})
	sim.flush()
	var held_clock := (sim.world_hour == hr0 and bool(sim.pending_compression.active) and int(sim.player_state(0).rest_count) == 0)
	check(held_clock,
		"MULTIPLAYER_READY Rule 8: 2-player sleep_rest holds world_hour=%d pending Slot 1 agreement" % sim.world_hour)

	# Day labour in 2-player mode pays Slot 0 exact wages without unilaterally jumping shared world_hour.
	var coin_before_work := int(sim.player_state(0).coin)
	sim.submit(0, &"day_labour", {workplace = &"smithy"})
	sim.submit(0, &"day_labour", {workplace = &"sawmill"})
	sim.submit(0, &"day_labour", {workplace = &"farmstead"})
	sim.flush()
	check(int(sim.player_state(0).coin) == coin_before_work + 56 and int(sim.player_state(0).shifts_worked) == 3 and sim.world_hour == hr0,
		"Slot 0 day labour paid exact wages (+56 cp) without unilateral 2-player clock jump (hour=%d)" % sim.world_hour)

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
	var seq0: int = int(sim.slots.row(0).get("last_client_seq", 0))

	check(int(p0_final.inventory[&"grain"]) == 3 and (p0_final.map_discovered as Dictionary).size() == 2 and (p0_final.journal as Array).size() >= 8 and seq0 > 60,
		"Slot 0 state populated & CommandBus advanced PlayerSlots seq (grain=3, tiles=2, seq=%d)" % seq0)
	check(p1_hash_before == p1_hash_after and p1_needs_before == p1_needs_after and JSON.stringify(p1_before) == JSON.stringify(p1_after),
		"2-PLAYER ISOLATION: Slot 1 is 100%% untouched (hash=%d, coin=%d, hp=%d, tiles=%d, journal=%d, wanted=%s)" % [
			p1_hash_after, int(p1_after.coin), int(p1_after.hp), (p1_after.map_discovered as Dictionary).size(),
			(p1_after.journal as Array).size(), p1_after.wanted])

	# Slot 1 now agrees to the pending sleep compression -> world_hour advances & Slot 0 finishes rest cleanly!
	sim.submit(1, &"agree_compression", {agree = true})
	sim.flush()
	var p0_rested := sim.player_state(0)
	var p0_needs_rest := sim.needs.state_of(0)
	check(sim.world_hour == hr0 + 8 and int(p0_rested.hp) == 100 and float(p0_needs_rest.wetness) == 0.0 and float(p0_needs_rest.cold) == 0.0 and int(p0_rested.rest_count) == 1 and sim.slot_hash(1) == p1_hash_before,
		"Rule 8 consensus: Slot 1 agreement resolves sleep (hour=%d->%d, Slot0 hp=100 dry/warm, Slot1 personal state untouched)" % [hr0, sim.world_hour])

	# Reverse isolation: Slot 1 discovers a tile & buys timber -> Slot 0 stays unaffected!
	var p0_hash_mid := sim.slot_hash(0)
	sim.submit(1, &"discover_tile", {tile = Vector2i(10, 12), kind = &"pine_ridge"})
	sim.submit(1, &"market_buy", {good = &"timber", qty = 2})
	sim.flush()
	check(sim.slot_hash(0) == p0_hash_mid and (sim.player_state(1).map_discovered as Dictionary).has(Vector2i(10, 12)) and not (sim.player_state(0).map_discovered as Dictionary).has(Vector2i(10, 12)),
		"Reverse isolation: Slot 1 actions do not leak into Slot 0")

	# PlayerSlots.leave() lifecycle enforcement: inactive slot MUST be rejected!
	sim.slots.leave(1)
	var left_err := sim.submit(1, &"day_labour", {workplace = &"smithy"})
	sim.flush()
	check(left_err != "" and int(sim.player_state(1).shifts_worked) == 0,
		"PlayerSlots.leave(1) blocks further commands (err='%s', shifts=0)" % left_err)

	# Single-player auto-agree check (now only Slot 0 is active -> slots.count() == 1):
	var sp_hr0 := sim.world_hour
	sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 1})
	sim.submit(0, &"sleep_rest", {hours = 8})
	sim.flush()
	check(sim.world_hour == sp_hr0 + 8 and int(sim.player_state(0).rest_count) == 2,
		"Rule 8 single-player auto-agree advances world_hour immediately (%d->%d)" % [sp_hr0, sim.world_hour])

	# ------------------------------------------------------------------
	# Gate 2: Dynamic Local Settlement Price Shop, Exploit Guards & Replay Determinism
	# ------------------------------------------------------------------
	print("-- Gate 2: Dynamic Price Multipliers (2x Famine), Bounds/Overflow Guards & Replay --")
	var shop_sim := ValleySurfaces.new(909)
	shop_sim.join_player(0, 0x2001, 500)
	var buy_1x := shop_sim.buy_price(&"grain")
	var sell_1x := shop_sim.sell_price(&"grain")
	shop_sim.submit(0, &"market_buy", {good = &"grain", qty = 2})
	shop_sim.flush()
	var coin_after_normal := int(shop_sim.player_state(0).coin)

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

	# Include tick_needs in shop_sim and verify replay reproduces bit-identical state_hash WITH needs ticks!
	for _ni in 10:
		shop_sim.tick_needs(0, 0.1, {in_water = true, submersion = 0.8, ambient_temp_c = 6.0})
	shop_sim.flush()
	var replayed := ValleySurfaces.replay(909, [{player_slot = 0, person_id = 0x2001, coin = 500}], shop_sim.command_log)
	check(replayed.state_hash() == shop_sim.state_hash() and replayed.slot_hash(0) == shop_sim.slot_hash(0),
		"Command replay reproduces bit-identical state_hash WITH tick_needs (%d)" % shop_sim.state_hash())

	# Negative controls: int64 overflows, negative/zero arg coercion, bad arg types, cross-inn lease merge!
	var sec_sim := ValleySurfaces.new(313)
	sec_sim.join_player(0, 0x3001, 100)
	sec_sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 800000000000000000})
	sec_sim.submit(0, &"market_buy", {good = &"grain", qty = -5})
	sec_sim.submit(0, &"market_buy", {good = &"grain", qty = 0})
	sec_sim.submit(0, &"market_sell", {good = &"grain", qty = -3})
	sec_sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = -4})
	sec_sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = -50, reason = &"neg"})
	var bad_type_err := sec_sim.submit(0, &"discover_tile", {tile = "not_a_vec2i", kind = &"forest"})
	sec_sim.submit(0, &"discover_tile", {tile = Vector2i(1, 2), kind = &"forest"})
	sec_sim.flush()
	var sec_p0 := sec_sim.player_state(0)
	var all_invalid_rejected := (int(sec_p0.coin) == 100 and (sec_p0.fines as Array).is_empty() and bad_type_err != "" and (sec_p0.map_discovered as Dictionary).has(Vector2i(1, 2)))
	check(all_invalid_rejected,
		"Exploit guards: rent overflow, 5 negative/zero args & bad-type arg rejected cleanly; valid queued cmd still flushed")

	# Resist-fine compounding overflow guard: 90 resists on 1000 cp fine MUST stay positive & capped (no int64 wrap!).
	sec_sim.submit(0, &"issue_fine", {jurisdiction = &"harrow_ford", amount = 1000, reason = &"heist"})
	sec_sim.flush()
	for _ri in 90:
		sec_sim.submit(0, &"resist_fine", {fine_id = 1})
		sec_sim.flush()
	var f_amt: int = int((sec_sim.player_state(0).fines as Array)[0].amount)
	sec_sim.submit(0, &"pay_fine", {fine_id = 1})
	sec_sim.flush()
	check(f_amt > 0 and f_amt <= ValleySurfaces.MAX_FINE and int(sec_sim.player_state(0).coin) == 100 and bool(sec_sim.player_state(0).wanted),
		"Resist-fine int64 overflow guard holds (capped amount=%d, coin=%d, wanted=true)" % [f_amt, int(sec_sim.player_state(0).coin)])

	# Cross-inn lease isolation: renting at a second inn does not merge Inn A's nights into Inn B.
	sec_sim.submit(0, &"rent_room", {inn_id = &"sunken_flagon", nights = 2})
	sec_sim.submit(0, &"rent_room", {inn_id = &"oak_hearth", nights = 1})
	sec_sim.flush()
	var leases: Dictionary = sec_sim.player_state(0).leases
	check(int(leases.get(&"sunken_flagon", 0)) == 2 and int(leases.get(&"oak_hearth", 0)) == 1 and int(sec_sim.player_state(0).rented_room.nights_left) == 1,
		"Cross-inn lease isolation holds (sunken_flagon=2, oak_hearth=1)")

	# ------------------------------------------------------------------
	# Gate 3: wet_cold Needs Cycle + Edge Cases + Negative Control (needs = off)
	# ------------------------------------------------------------------
	print("-- Gate 3: wet_cold Needs (water -> hearth, warm rain, zero hearth, off reset) --")
	var needs_on := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	var barks_seen: Array = []
	needs_on.bark_emitted.connect(func(sl: int, kind: StringName, txt: String) -> void: barks_seen.append([sl, kind, txt]))
	for i in 80:
		needs_on.tick_slot(0, 0.1, {in_water = true, submersion = 0.9, ambient_temp_c = 4.0, wind_chill = 0.5})
	var chilled := needs_on.state_of(0)
	check(float(chilled.wetness) >= 85.0 and float(chilled.cold) >= 50.0 and float(chilled.stamina_regen_mult) < 0.75 and not barks_seen.is_empty(),
		"wet_cold exposure: wet=%.1f cold=%.1f stam_mult=%.2f shiver_barks=%d" % [
			float(chilled.wetness), float(chilled.cold), float(chilled.stamina_regen_mult), barks_seen.size()])

	for i in 60:
		needs_on.tick_slot(0, 0.1, {in_water = false, near_hearth = true, hearth_strength = 1.2, ambient_temp_c = 18.0})
	var warmed := needs_on.state_of(0)
	check(float(warmed.wetness) < 1.0 and float(warmed.cold) < 1.0 and float(warmed.stamina_regen_mult) > 0.99,
		"Standing by hearth dries & warms cleanly (wet=%.1f cold=%.1f stam_mult=%.2f)" % [
			float(warmed.wetness), float(warmed.cold), float(warmed.stamina_regen_mult)])

	# Edge case A: 28 C warm rain wets the player WITHOUT causing hypothermia!
	var n_warm := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	for _i in 400:
		n_warm.tick_slot(0, 0.1, {in_water = false, rain = 0.8, ambient_temp_c = 28.0})
	var st_warm := n_warm.state_of(0)
	check(float(st_warm.wetness) > 80.0 and float(st_warm.cold) < 1.0 and not bool(st_warm.hypothermia_downed),
		"Warm rain (28C, 40s) wets cleanly without hypothermia (wet=%.1f, cold=%.1f, downed=%s)" % [
			float(st_warm.wetness), float(st_warm.cold), st_warm.hypothermia_downed])

	# Edge case B: near_hearth=true with hearth_strength=0.0 at -20 C MUST NOT block cold!
	var n_zero := NeedsSim.new(NeedsSim.MODE_WET_COLD)
	for _i in 50:
		n_zero.tick_slot(0, 0.1, {in_water = false, near_hearth = true, hearth_strength = 0.0, ambient_temp_c = -20.0})
	check(float(n_zero.state_of(0).cold) > 50.0,
		"Zero-strength hearth at -20C does not block cold (cold=%.1f)" % float(n_zero.state_of(0).cold))

	# Edge case C: switching set_mode(MODE_OFF) resets shiver_count to 0!
	needs_on.set_mode(NeedsSim.MODE_OFF)
	check(int(needs_on.state_of(0).shiver_count) == 0,
		"set_mode(MODE_OFF) resets shiver_count cleanly to 0")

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
	# Gate 4: Swimming Physics (buoyancy, dive, surface, breath, shore exit, heavy armour, NPC key isolation) + Negative Control
	# ------------------------------------------------------------------
	print("-- Gate 4: Swimming Physics + Heavy Armour Sink + NPC Isolation + Negative Control --")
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
	check(swim_res.heavy_sinks_ok,
		"Heavy armour (25 kg) sinks & resists surfacing (idle_y=%.2fm, surf_try_y=%.2fm, head_under=%s)" % [
			swim_res.heavy_idle_y, swim_res.heavy_surf_y, swim_res.heavy_head_under])
	check(swim_res.npc_isolated_ok,
		"NPC (slot=-1, actor_id=1) on shore never collides with Player Slot 1 swim state (p1_in_water=%s, exits=%d)" % [
			swim_res.p1_in_water_after_npc, swim_res.p1_exits_after_npc])
	check(swim_res.neg_sinks_to_bed,
		"Negative control (swim disabled): Slot 1 sinks to lakebed (feet=%.2fm vs bed=%.2fm, swimming=%s)" % [
			swim_res.neg_y, swim_res.bed_y, swim_res.neg_swimming])

	# ------------------------------------------------------------------
	# Gate 5: Material SFX, Isolated Per-Slot Bark Contours & Player Singleton Lint
	# ------------------------------------------------------------------
	print("-- Gate 5: Material SFX, Per-Slot Isolated Bark Voices & Zero Player-Singleton Lint --")
	var aud := sim.audio
	aud.play_surface(0, VoxelPalette.Surface.STONE, &"step")
	aud.play_surface(0, VoxelPalette.Surface.WOOD, &"step")
	aud.play_surface(0, VoxelPalette.Surface.SEEP, &"land")
	var s0_ev := aud.events_for_slot(0)
	var bark_ev := s0_ev.filter(func(e: Dictionary) -> bool: return e.kind == &"bark" and (e.notes_hz as Array).size() >= 2)
	check(aud.surface_cue(VoxelPalette.Surface.STONE) == &"step_stone" and aud.surface_cue(VoxelPalette.Surface.WOOD) == &"step_wood" and aud.surface_cue(VoxelPalette.Surface.SEEP, &"land") == &"splash" and bark_ev.size() >= 4,
		"Material SFX table & deterministic bark voice contours active (%d slot-0 audio events, %d voiced barks)" % [s0_ev.size(), bark_ev.size()])

	# Cross-slot MaterialAudio determinism: Slot 0 calls must NOT perturb Slot 1 pitch or bark notes!
	var a_clean := MaterialAudio.new()
	var s1_sfx_a := a_clean.play_sfx(1, &"step_stone")
	var s1_bark_a := a_clean.voice_bark(1, &"guard", &"guard", "Keep the peace.")
	var a_busy := MaterialAudio.new()
	for _k in 7:
		a_busy.play_sfx(0, &"coin_clink")
		a_busy.voice_bark(0, &"merchant", &"merchant", "Fine goods.")
	var s1_sfx_b := a_busy.play_sfx(1, &"step_stone")
	var s1_bark_b := a_busy.voice_bark(1, &"guard", &"guard", "Keep the peace.")
	check(absf(float(s1_sfx_a.pitch) - float(s1_sfx_b.pitch)) < 0.0001 and s1_bark_a.notes_hz == s1_bark_b.notes_hz,
		"MaterialAudio per-slot isolation: Slot 0 events never alter Slot 1 pitch (%.3f) or bark notes" % float(s1_sfx_b.pitch))

	var lint_hits := _lint_player_singletons(["res://dungeon", "res://surfaces"])
	check(lint_hits.is_empty(), "MULTIPLAYER_READY player-singleton lint: 0 hits across dungeon/ & surfaces/ (%s)" % [
		"CLEAN" if lint_hits.is_empty() else "; ".join(lint_hits)])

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

	var sz := Vector3i(96, 64, 96)
	var pal := VoxelPalette.new(&"overworld")
	var vol := VoxelVolume.new()
	vol.create(sz)
	pal.apply_to(vol)
	var stone_id: int = pal.groups[&"stone"][0]
	var sand_id: int = pal.groups[&"sand"][0]
	var grass_id: int = pal.groups[&"grass"][0]

	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, 3, sz.z - 1), stone_id)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(3, 44, sz.z - 1), stone_id)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(sz.x - 1, 44, 3), stone_id)
	vol.fill_box(Vector3i(0, 0, sz.z - 4), Vector3i(sz.x - 1, 44, sz.z - 1), stone_id)
	for step_i in 5:
		var x0 := 52 + step_i * 6
		var y_top := 20 + step_i * 4
		vol.fill_box(Vector3i(x0, 4, 4), Vector3i(x0 + 5, y_top - 1, sz.z - 5), sand_id)
	vol.fill_box(Vector3i(82, 4, 4), Vector3i(sz.x - 1, 35, sz.z - 5), grass_id)

	for ch: Dictionary in vol.build_chunks(64, S, Vector3.ZERO, true):
		var faces: PackedVector3Array = ch.faces
		if not faces.is_empty():
			RigWorld.add_collision(scene, faces)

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

	# Slot 0: Unarmoured swimmer
	var a0 := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 48.0) * S, PI * 0.5, mat, mat, RigParts.villager(), &"", 5001)
	a0.standalone = false
	a0.slot = slots.join(a0.actor_id, 0, 0)
	a0.swim_controller = swim
	bus.register_actor(a0.actor_id, a0.execute)
	var src0 := CommandSource.new(bus, a0.actor_id, 0)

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

	# Phase E1: Heavy armour (25 kg) on Slot 2 -> sinks underwater and CANNOT casually surface!
	var a_heavy := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 64.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5003)
	a_heavy.standalone = false
	a_heavy.slot = slots.join(a_heavy.actor_id, 0, 2)
	a_heavy.swim_controller = swim
	swim.set_armour_mass(2, 25.0)
	bus.register_actor(a_heavy.actor_id, a_heavy.execute)
	var src_h := CommandSource.new(bus, a_heavy.actor_id, 2)
	for f in 120:
		bus.step(t_idx)
		t_idx += 1
		a_heavy.tick(1.0 / 60.0)
		await physics_frame
	var heavy_idle_y := a_heavy.global_position.y
	src_h.send(&"swim", {"vertical": 1.0})
	for f in 90:
		bus.step(t_idx)
		t_idx += 1
		a_heavy.tick(1.0 / 60.0)
		await physics_frame
	var heavy_surf_y := a_heavy.global_position.y
	var st_heavy := swim.state_of(2)
	var heavy_sinks_ok := heavy_idle_y < bed_y + 0.35 and heavy_surf_y < bed_y + 0.45 and bool(st_heavy.head_under)

	# Phase E2: NPC (slot=-1, actor_id=1) on dry shore sharing `swim` with swimming Player Slot 1!
	var a_p1 := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 30.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5004)
	a_p1.standalone = false
	a_p1.slot = slots.join(a_p1.actor_id, 0, 1)
	a_p1.swim_controller = swim
	var a_npc := RigWorld.spawn_actor(scene, Vector3(88.0, 36.5, 48.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 1)
	a_npc.standalone = false
	a_npc.slot = -1  # NPC with actor_id == 1 (would collide with player_slot == 1 without disjoint keys!)
	a_npc.swim_controller = swim
	for f in 30:
		a_p1.tick(1.0 / 60.0)
		a_npc.tick(1.0 / 60.0)
		await physics_frame
	var st_p1_iso := swim.state_of(1)
	var npc_isolated_ok := bool(st_p1_iso.in_water) and int(st_p1_iso.exit_count) == 0

	# Phase F: Negative Control (swim disabled -> sinks straight to the lakebed!).
	var swim_off := SwimController.new(wf.query_world_y)
	swim_off.enabled = false
	var a1 := RigWorld.spawn_actor(scene, Vector3(28.0, 34.0, 18.0) * S, 0.0, mat, mat, RigParts.villager(), &"", 5002)
	a1.standalone = false
	a1.slot = slots.join(a1.actor_id, 0, 3)
	a1.swim_controller = swim_off
	bus.register_actor(a1.actor_id, a1.execute)
	for f in 120:
		bus.step(t_idx)
		t_idx += 1
		a1.tick(1.0 / 60.0)
		await physics_frame
	var neg_y := a1.global_position.y
	var st_neg := swim_off.state_of(3)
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
		heavy_sinks_ok = heavy_sinks_ok,
		heavy_idle_y = heavy_idle_y,
		heavy_surf_y = heavy_surf_y,
		heavy_head_under = bool(st_heavy.head_under),
		npc_isolated_ok = npc_isolated_ok,
		p1_in_water_after_npc = bool(st_p1_iso.in_water),
		p1_exits_after_npc = int(st_p1_iso.exit_count),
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
