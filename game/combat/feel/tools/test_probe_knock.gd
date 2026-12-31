extends "res://tools/creatures/land_beasts.gd"
## TRIAL, never to be joined: at whom the dead man strikes before he reaches the door (the film's own scene), and whether knock and dog reach the strip.
## godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/test_probe_knock.gd


func _run() -> void:
	var tmp := OS.get_user_data_dir().path_join("probe_knock_%d" % Time.get_ticks_msec())
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (ResourceLoader.load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(240)
	lv.session.weather_sim.weather_state = "clear"
	lv.session.weather_sim.precipitation_bps = 0
	for far_off: bool in [false, true]:
		await _one(far_off)
	print("SUMMARY: probe done")
	quit(0)


func _one(far_off: bool) -> void:
	var what := "WELL AWAY" if far_off else "AS FILMED"
	var wild := lv.ai_director.wild
	var hs := (ValleyLife.of(lv).provider("home_visits") as HomeVisits).homes(lv)
	var doors: Array = hs.values().filter(func(h: Dictionary) -> bool: return h.has("door") and h.has("out"))
	doors.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a.door as Vector3).length() > (b.door as Vector3).length())
	for h: Dictionary in doors:
		var door: Vector3 = h.door
		var out := (h.out as Vector3).normalized()
		var side := out.cross(Vector3.UP)
		var stand := _floor(door.x + out.x * 0.9, door.z + out.z * 0.9)
		for a: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.0, -1.0]:
			var way := out.rotated(Vector3.UP, a)
			var from := stand + way * 28.0
			from.y = _y(from.x, from.z)
			var eye := stand + out * 6.5 + side * (4.0 if a <= 0.0 else -4.0)
			eye.y = _y(eye.x, eye.z) + 1.65
			if not _clear_way(stand + way * 11.0, stand + way) or not _clear_way(Vector3(eye.x, eye.y - 1.6, eye.z), stand + out * 0.4):
				continue
			var hero := stand + out * 14.0 + side * (24.0 if a <= 0.0 else -24.0)
			if far_off:
				hero = stand - way * 1.0 + way.cross(Vector3.UP) * 22.0
			hero.y = _y(hero.x, hero.z) + 0.1
			lv.player_actor.vitals.reset()
			lv.world.teleport_player(lv.player_actor, hero)
			lv.ai_director.set_hour(23.0)
			lv.atmosphere_rig.set_hour(23.0, true)
			await _frames(300)
			var b := wild.raise_at("vrykolakas", 1, from, 77 + int(far_off))
			if b == null:
				print("FAIL MEASURE %s: no body at a=%.2f" % [what, a])
				continue
			b.at_home = func(_bid: String) -> bool: return true
			b.stops = [[stand, door, "film_a"], [stand + way.rotated(Vector3.UP, 1.2) * 20.0, stand + way.rotated(Vector3.UP, 1.2) * 21.0, "film_b"]]
			b.life = WildArts.round_of_doors.bind(b)
			var bank := lv.audio_bridge._ensure_sound_bank()
			if bank._prefs != null:
				bank._prefs.set_pref(lv.local_slot, "accessibility.bark_captions", true)
			var strips := root.get_tree().get_nodes_in_group(&"caption_strips")
			var t := [0.0]
			var shows := func(r: Dictionary) -> void: print("FAIL MEASURE %s %.1f s STRIP %s" % [what, t[0], r])
			for s: Node in strips:
				s.connect("caption_displayed", shows)
			b.warned.connect(func(_sp: String, at: Vector3, how: String) -> void: print("FAIL MEASURE %s %.1f s WARNED %s, %.1f m from the hero" % [what, t[0], how, at.distance_to(lv.player_actor.global_position)]))
			var rec: Dictionary = b.occupants[0]
			var ai: MonsterAI = rec.ai
			var from_said := lv.ai_director.voices.said.size()
			print("FAIL MEASURE %s: a=%.2f raised %.1f m from the hero, wakes at %.1f m, strips %d, pref default %s" % [what, a, from.distance_to(lv.player_actor.global_position), b.wake_m, strips.size(),
					str(lv.world.in_dungeon(hero))])
			var last := ""
			while float(t[0]) < 75.0:
				await _frames(1)
				t[0] = float(t[0]) + 1.0 / 60.0
				var pa := lv.player_actor
				var is_now := "%s awake=%s target=%d down=%s grace=%s hp=%.0f" % [ai.state, rec.awake, ai.target_slot, pa.is_down(), lv._revive_grace_t > 0.0, pa.vitals.hp]
				if is_now.get_slice(" hp", 0) != last.get_slice(" hp", 0) or (is_now != last and int(pa.vitals.hp) % 5 == 0):
					print("FAIL MEASURE %s %.1f s: %s, %.1f m from him, %.1f m from the door" % [what, t[0], is_now, b.cell_to_world(rec.cell).distance_to(pa.global_position), b.cell_to_world(rec.cell).distance_to(stand)])
				last = is_now
			print("FAIL MEASURE %s said: %s" % [what, lv.ai_director.voices.said.slice(from_said).filter(func(q: Dictionary) -> bool: return q.species == "vrykolakas").map(func(q: Dictionary) -> String: return "%s %.0f m '%s'" % [q.kind, q.dist, q.caption])])
			for s: Node in strips:
				s.disconnect("caption_displayed", shows)
			wild.send_away(b)
			return
	print("FAIL MEASURE %s: no house of %d" % [what, doors.size()])
