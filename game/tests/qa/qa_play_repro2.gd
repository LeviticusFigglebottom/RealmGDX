extends SceneTree
## QA play audit, round 2, repros part 2 (after qa_play_repro.gd stood one step off the forge's prompt):
##   (a) the forge: walk until the HUD says "[E] Work at the Smithy", then E five times - purse / clock / skill per press
##   (e2) the barrow: seek the nearest foe by keys round the walls, swing, F5 mid-fight, fight on 10 s, F9
## Run: godot --headless --path game --script res://tests/qa/qa_play_repro2.gd   (about 5 min)

const QP := preload("res://tests/qa/qa_play_lib.gd")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func snap(p: QP) -> String:
	var a := p.v.player_actor
	return "place %s | sky %s chron-day-min %d | purse %d hp %d downed %s | in_dungeon %s | foes %d (nearest %.1f m) | panel '%s' | HUD '%s' | pick '%s' | items %d" % [
		p.place(), p.clock_str(), posmod(p.chron(), 1440), p.purse(), roundi(a.hp), str(a.downed_t >= 0.0), str(p.v._in_dungeon), p.foes().size(),
		(a.global_position.distance_to(p.nearest_foe(200.0)["pos"]) if not p.nearest_foe(200.0).is_empty() else -1.0), p.panel(), p.hud_prompt(),
		p.v.interact_prompt(), p.items().size()]


func _run() -> void:
	var p := QP.new(self, "repro2")
	if not await p.boot(false):
		quit(1)
		return
	p.log_row("arrive", snap(p) + " | skills " + str(p.skills()))
	# (a) the forge.
	var found := false
	for spot: Vector3 in [Vector3(17.5, 0, 18), Vector3(18, 0, 18.5), Vector3(17, 0, 19), Vector3(18.5, 0, 17.5), Vector3(19, 0, 18)]:
		await p.go(spot, 0.4, false)
		await p.frames(6)
		p.log_row("REPRO-A looking for the smithy's prompt at (%.1f,%.1f)" % [spot.x, spot.z], snap(p) + " legacy '%s'" % String(p.v.legacy_key_action(p.v.player_actor.global_position)))
		if p.hud_prompt().findn("Smithy") >= 0:
			found = true
			break
	if found:
		for i in 5:
			var c0 := p.tick()
			var ch0 := p.chron()
			var p0 := p.purse()
			var s0 := p.skills()
			var hp_s := p.hud_prompt()
			await p.key("E")
			await p.frames(20)
			p.log_row("REPRO-A E #%d at the smithy (HUD '%s', pick '%s')" % [i + 1, hp_s, p.v.interact_prompt()],
				"purse %+d sky-clock %+d chron %+d skills %s panel '%s' toast '%s'" % [p.purse() - p0, p.tick() - c0, p.chron() - ch0,
				p.diff_state({"skills": s0}, {"skills": p.skills()}), p.panel(), str(p.toasts.back()) if not p.toasts.is_empty() else ""], "key")
			await p.close_all()
	await p.idle(2.0)
	p.log_row("REPRO-A done", snap(p))
	# (e2) a real fight below ground, F5 in it, F9.
	await p.go(Vector3(12, 0, 16), 1.0)
	await p.key("E")
	await p.frames(30)
	p.log_row("down the barrow", snap(p), "key")
	var engaged := false
	for tries in 4:
		var f := p.nearest_foe(120.0)
		if f.is_empty():
			break
		var left := await p.seek(f["pos"], 2.2, 40.0)
		p.log_row("REPRO-E2 seek the nearest foe by keys", "%.1f m to go | %s" % [left, snap(p)], "keys")
		if left <= 3.0:
			engaged = true
			break
	if engaged:
		for k in 3:
			await p.click_left(3)
			await p.frames(10)
		await p.key("F5")
		await p.frames(10)
		var saved := snap(p)
		p.log_row("REPRO-E2 F5 mid-fight", saved, "key")
		await p.fight(10.0, "after F5")
		var before := snap(p)
		await p.key("F9")
		await p.frames(60)
		p.log_row("REPRO-E2 F9 (saved: %s) (before: %s)" % [saved, before], snap(p), "key")
		await p.idle(5.0)
		p.log_row("REPRO-E2 5 s after F9", snap(p))
	print("  errors %d warn %d: %s" % [p.trap.count, p.trap.warn, str(p.trap.lines)])
	p.write_json()
	await p.finish()
	quit(0)
