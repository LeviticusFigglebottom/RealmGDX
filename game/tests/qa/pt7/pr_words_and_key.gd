extends "res://tests/qa/pt7/pr_chest.gd"
## QA AUDIT_7: does E do what the words on the HUD say? Beside the Flagon's wall, where his bed lets him out: eight ways to look at
## each of nine spots 0.6 m apart, by day (hour=8) or as it comes. The words are read in the very frame before the key goes down.


func _run() -> void:
	p = PT.new(self, "words")
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.key("ENTER")
	await p.idle(1.0)
	await p.close_all()
	var la: RealmLauncher = p.j.launcher
	var wrong := 0
	var n := 0
	var seen := {}
	for r in 9:
		var at := Vector3(-24.0 + (r % 3 - 1) * 0.6, 0, -19.0 + (r / 3 - 1) * 0.6)
		await p.teleport(at)                                      # HARNESS
		for q in 8:
			p.look_at(p.v.player_actor.global_position + Vector3(sin(q * TAU / 8.0), 0, cos(q * TAU / 8.0)) * 3.0)
			await p.idle(0.25)
			var w := p.hud_prompt()
			await p.key("E")
			var w1 := p.hud_prompt()
			await p.idle(0.6)
			var did := "nothing"
			if la.active_scene_id != "valley" or la.is_veiled():
				did = "INTO " + la.active_scene_id
			elif p.v.valley_gear.is_exchange_open():
				did = "a chest or a trade"
			elif p.panel() != "":
				did = "panel %s: %s" % [p.panel(), p.card_text().left(60)]
			n += 1
			var k := "%s => %s" % [w, did]
			seen[k] = int(seen.get(k, 0)) + 1
			if (w.contains("chest") and did != "a chest or a trade") or (w == "" and did != "nothing"):
				wrong += 1
				print("[words] at %s looking %d: words '%s', after the key '%s' -> %s" % [str(p.v.player_actor.global_position.snappedf(0.01)), q * 45, w, w1, did])
			if did.begins_with("INTO"):
				await p.idle(20.0)
				la.leave_interior_veiled({})
				var t := Time.get_ticks_msec()
				while Time.get_ticks_msec() - t < 90000 and not (la.active_world is LivingValley and (la.active_world as LivingValley)._ready_done):
					await process_frame
				p.v = la.active_world as LivingValley
				await p.idle(3.0)
				await p.teleport(at)
			else:
				await p.close_all()
	for k: String in seen:
		print("[words] %d x %s" % [seen[k], k])
	print("[words] %d presses, %d not what the words said; errors %d" % [n, wrong, p.trap.count])
	quit(0)
