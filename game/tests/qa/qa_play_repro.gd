extends SceneTree
## QA play audit, round 2: minimal repros of round 1's key bugs, by keys through the real scene (LifeJourney
## defaults, seed 11). Each block logs exact lines:
##   (a) forge shift: E five times at "[E] Work at the Smithy" - purse / clock / smithing per press
##   (e1) F5 on the green, the forge presses, then F9 - what comes back (place, purse, clock, skills)
##   (d) the barrow: hold W along the corridor - does the body leave the level (position, FALL-THROUGH warnings)
##   (e2) F5 in a barrow fight, fight on, F9 - what comes back
##   (c) sleep at 23:5x at the Flagon - wake time and minutes advanced (the Chronicle's tick and the sky's hour logged)
##   (b) E at the Flagon forecourt where the HUD names the performer's barrel - what E does
## Run: godot --headless --path game --script res://tests/qa/qa_play_repro.gd   (about 15 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")

const SMITHY := Vector3(16, 0, 18)
const BARROW := Vector3(12, 0, 16)


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func snap(p: QP) -> String:
	var sk := p.skills()
	return "place %s y %.1f | sky %s chron %d (chron day-min %d) | purse %d hp %d | smithing %s | in_dungeon %s | foes %d | panel '%s' | HUD '%s' | pick '%s' | warn %d" % [
		p.place(), p.v.player_actor.global_position.y, p.clock_str(), p.chron(), posmod(p.chron(), 1440), p.purse(),
		roundi(p.v.player_actor.hp), str(sk.get("t:smithing", "-")), str(p.v._in_dungeon), p.foes().size(), p.panel(),
		p.hud_prompt(), p.v.interact_prompt(), p.trap.warn]


func _run() -> void:
	var p := QP.new(self, "repro")
	var wall := Time.get_ticks_msec()
	if not await p.boot(false):
		quit(1)
		return
	print("== REPRO: boot %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.log_row("arrive", snap(p))

	# (e1) F5 on the green.
	await p.key("F5")
	await p.frames(10)
	var save_pos := p.v.player_actor.global_position
	p.log_row("REPRO-E1 F5 on the green", snap(p), "key")

	# (a) The forge, five presses.
	p.doing = "to the smithy"
	var via := await p.go(SMITHY, 1.0)
	p.log_row("at the smithy", snap(p), via)
	for i in 5:
		var c0 := p.tick()
		var ch0 := p.chron()
		var p0 := p.purse()
		var s0 := float(p.skills().get("t:smithing", 0.0))
		var hp_s := p.hud_prompt()
		var act := String(p.v.legacy_key_action(p.v.player_actor.global_position))
		await p.key("E")
		await p.frames(20)
		p.log_row("REPRO-A E #%d at the smithy (HUD '%s', pick '%s', legacy '%s')" % [i + 1, hp_s, p.v.interact_prompt(), act],
			"purse %+d sky-clock %+d chron %+d smithing %+.1f panel '%s'" % [p.purse() - p0, p.tick() - c0, p.chron() - ch0,
			float(p.skills().get("t:smithing", 0.0)) - s0, p.panel()], "key")
		await p.close_all()
	await p.idle(3.0)
	p.log_row("REPRO-A after five presses and 3 s", snap(p))

	# (e1) F9 mid-town.
	var before := snap(p)
	await p.key("F9")
	await p.frames(60)
	p.log_row("REPRO-E1 F9 at the smithy (before: %s)" % before, snap(p) + " | moved from save spot %.1f m" % p.v.player_actor.global_position.distance_to(save_pos), "key")
	await p.idle(3.0)
	p.log_row("REPRO-E1 3 s after F9", snap(p))

	# (d) The barrow: down, hold W along the corridor.
	p.doing = "to the barrow"
	via = await p.go(BARROW, 1.0)
	p.log_row("at the barrow's stair", snap(p), via)
	await p.key("E")
	await p.frames(30)
	p.log_row("REPRO-D E at the stair", snap(p), "key")
	if p.v._in_dungeon:
		var in_pos := p.v.player_actor.global_position
		var yaw0: float = p.v.player_ctrl.cam_yaw if p.v.player_ctrl != null else 0.0
		for leg in 4:
			if not p.v._in_dungeon or p.v.player_actor.downed_t >= 0.0:
				break
			if p.v.player_ctrl != null:
				p.v.player_ctrl.cam_yaw = yaw0 + leg * PI * 0.5
			var w0 := p.trap.warn
			var from := p.v.player_actor.global_position
			Input.action_press(&"move_forward")
			for sec in 10:
				var t_end := Time.get_ticks_msec() + 1000
				while Time.get_ticks_msec() < t_end:
					await physics_frame
					p.observe()
				var q := p.v.player_actor.global_position
				print("    REPRO-D leg %d t+%ds pos (%.1f, %.1f, %.1f) from entry %.1f m, warn +%d, hp %d, in_dungeon %s" % [leg, sec + 1, q.x, q.y, q.z,
					q.distance_to(in_pos), p.trap.warn - w0, roundi(p.v.player_actor.hp), str(p.v._in_dungeon)])
			Input.action_release(&"move_forward")
			await p.frames(4)
			p.log_row("REPRO-D hold W 10 s, yaw %+.0f deg" % rad_to_deg(leg * PI * 0.5), "moved %.1f m, from entry %.1f m, FALL-THROUGH/warnings +%d | %s" % [
				from.distance_to(p.v.player_actor.global_position), p.v.player_actor.global_position.distance_to(in_pos), p.trap.warn - w0, snap(p)], "keys")
		# (e2) F5 in a fight, fight on, F9.
		if p.v._in_dungeon and p.v.player_actor.downed_t < 0.0:
			var f := p.nearest_foe(60.0)
			if not f.is_empty():
				await p.walk_keys(f["pos"], 2.0, 15.0)
			for k in 3:
				await p.click_left(3)
				await p.frames(10)
			await p.key("F5")
			await p.frames(10)
			p.log_row("REPRO-E2 F5 mid-fight below ground", snap(p) + " | toast '%s'" % (p.toasts.back() if not p.toasts.is_empty() else {}), "key")
			var r := await p.fight(12.0, "after F5")
			before = snap(p)
			await p.key("F9")
			await p.frames(60)
			p.log_row("REPRO-E2 F9 after fighting on (before: %s)" % before, snap(p), "key")
			await p.idle(4.0)
			p.log_row("REPRO-E2 4 s after F9", snap(p))
		if p.v._in_dungeon:
			await p.key("E")
			await p.frames(30)
			p.log_row("E to go back up", snap(p), "key")
		if p.v._in_dungeon:
			await p.idle(10.0)
			p.log_row("still below?", snap(p))

	# (c) Sleep at 23:5x.
	p.doing = "waiting near the Flagon for 23:50"
	var e := FlagonDoor.of(p.v).entry()
	await p.go((e["door"] as Vector3) + (e["out_dir"] as Vector3) * 9.0, 1.0)
	var guard := Time.get_ticks_msec()
	while posmod(p.tick(), 1440) < 23 * 60 + 50 and posmod(p.tick(), 1440) >= 12 * 60 and Time.get_ticks_msec() - guard < 900000:
		await p.idle(2.0)
	p.log_row("REPRO-C before the sleep", snap(p))
	var t0 := p.tick()
	var c0 := p.chron()
	var slept := await p.sleep_flagon("(23:5x)")
	p.log_row("REPRO-C after the sleep", "sky-clock +%d, chron +%d | %s" % [p.tick() - t0, p.chron() - c0, snap(p)])

	# (b) The barrel's prompt at the forecourt: walk a small grid there, press E wherever the HUD names the barrel.
	p.doing = "looking for the barrel's prompt"
	var tried := 0
	for spot: Vector3 in [Vector3(-20, 0, -15), Vector3(-18, 0, -14), Vector3(-19, 0, -16), Vector3(-21, 0, -14), Vector3(-17, 0, -15), Vector3(-20, 0, -13)]:
		await p.walk_keys(spot, 0.5, 12.0)
		await p.frames(6)
		var hp_s := p.hud_prompt()
		var line := "HUD '%s' pick '%s' legacy '%s' at (%.1f,%.1f)" % [hp_s, p.v.interact_prompt(), String(p.v.legacy_key_action(p.v.player_actor.global_position)),
			p.v.player_actor.global_position.x, p.v.player_actor.global_position.z]
		if hp_s.findn("barrel") < 0:
			p.log_row("REPRO-B at (%d,%d): no barrel prompt" % [roundi(spot.x), roundi(spot.z)], line)
			continue
		tried += 1
		var tk := p.tick()
		var pu := p.purse()
		await p.key("E")
		await p.frames(12)
		p.log_row("REPRO-B E under the barrel's prompt (%s)" % line, "clock %+d purse %+d panel '%s' card '%s' last toast '%s'" % [p.tick() - tk, p.purse() - pu, p.panel(), p.card_text(),
			str(p.toasts.back()) if not p.toasts.is_empty() else ""], "key")
		await p.close_all()
	p.log_row("REPRO done", "barrel tries %d, slept %d" % [tried, slept])
	print("  errors %d warn %d: %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	print("  wall %.0f s" % ((Time.get_ticks_msec() - wall) / 1000.0))
	p.write_json()
	await p.finish()
	quit(0)
