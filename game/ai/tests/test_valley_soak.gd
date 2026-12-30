extends SceneTree
## AI track gate: five minutes of the real LivingValley running its own _process, with a fight in it. The hero stands
## in the square while the day passes, walks into the bandit camp and trades blows, goes on to the wolf den, then
## runs for the leash and comes home. Zero script errors, never more than one caption, nothing left behind.
## In the fight the hero takes turns: he swings, he holds his guard up, he raises it at the last moment of an enemy
## wind-up (a parry) and he dodges through a swing. The enemy's blows are swept against his own body, so those are
## answered by his real block, parry window and dodge i-frames; SOAK-08 counts each.
##   Godot --headless --path game --script res://ai/tests/test_valley_soak.gd            (5 game minutes, time x5)
##   Godot --headless --path game --script res://ai/tests/test_valley_soak.gd -- x1      (5 real minutes, no window)
##   Godot --path game --script res://ai/tests/test_valley_soak.gd -- real              (windowed, 5 real minutes)
## The parry and the dodge are timed to a tenth of a second, so SOAK-08 is only judged at real speed (x1 or real).

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const _Log := preload("res://ai/tests/ai_test_log.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const RUN_S := 300.0

var _passed := 0
var _failed := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(id: String, cond: bool, title: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s -- %s" % [id, title, detail])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s -- %s" % [id, title, detail])


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _run() -> void:
	var windowed := "real" in OS.get_cmdline_user_args()
	var real := windowed or "x1" in OS.get_cmdline_user_args()
	var log_sink: Logger = _Log.new()
	OS.add_logger(log_sink)
	await _settle(2)
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var tmp := OS.get_user_data_dir().path_join("ai_valley_soak_test")
	DirAccess.make_dir_recursive_absolute(tmp)
	var lv: LivingValley = (ResourceLoader.load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(4)
	if DisplayServer.get_name() == "headless":
		lv._mount_ai_stack(true)       # build the bodies too (headless boots without them)
	var d: AiDirector = lv.ai_director
	var ce: Node = lv.combat_encounters
	var strip: Node = lv.caption_strip
	var camp: Vector3 = ce.get(&"_bandit_home")
	var den: Vector3 = ce.get(&"_wolf_home")
	Engine.time_scale = 1.0 if real else 5.0

	var t := 0.0
	var frames := 0
	var peak_captions := 0
	var peak_in_swing := 0
	var in_combat_s := 0.0
	var results: Dictionary = {}
	var swings := 0
	var hits_dealt := 0
	var windups: Dictionary = {}
	var prev_state: Dictionary = {}
	var hours_seen: Dictionary = {}
	var walked := 0
	var phase := ""
	var swing_t := 0.0
	var peak_drawn := 0
	var combat_after_leash := true
	var mode := ""
	var guard_up := false
	var dodge_cd := 0.0
	var dodges_started := 0
	var hero: RigActor = lv.player_actor
	ce.connect(&"enemy_attack_resolved", func(ev: Dictionary) -> void:
		results[String(ev.get("result", "?"))] = int(results.get(String(ev.get("result", "?")), 0)) + 1
)
	while t < RUN_S:
		await process_frame
		var dt := minf(0.25, float(root.get_process_delta_time()))
		t += dt
		frames += 1
		# The day goes by while the hero is in town: one hour of the day every five seconds for the first minute.
		var want := ""
		if t < 60.0:
			want = "town"
			var hour := fmod(6.0 + floorf(t / 5.0) * 2.0, 24.0)
			if not hours_seen.has(hour):
				hours_seen[hour] = true
				d.set_hour(hour)
		elif t < 150.0:
			want = "bandits"
		elif t < 215.0:
			want = "wolves"
		elif t < 250.0:
			want = "leash"
		else:
			want = "home"
		if want != phase:
			phase = want
			match phase:
				"town":
					lv.world.teleport_player(lv.player_actor, Vector3(0.0, lv.world.ground_y_at(0.0, 7.0) + 0.4, 7.0))
				"bandits":
					d.set_hour(15.0)
					lv.world.teleport_player(lv.player_actor, camp + Vector3(3.0, 0.4, -4.0))
				"wolves":
					lv.world.teleport_player(lv.player_actor, den + Vector3(-6.0, 0.4, -4.0))
				"leash":
					lv.world.teleport_player(lv.player_actor, den + Vector3(-70.0, 0.4, -40.0))
				"home":
					combat_after_leash = bool(ce.call(&"is_player_in_combat"))
					# Evening at the tavern benches, close enough to be spoken to.
					d.set_hour(19.0)
					var at := Vector3(0.0, 0.0, 7.0)
					for a: ValleyResidents.Agent in d.residents.agents:
						if a.zone == "inn_tables":
							at = a.pos + Vector3(2.0, 0.0, 2.0)
							break
					lv.world.teleport_player(lv.player_actor, Vector3(at.x, lv.world.ground_y_at(at.x, at.z) + 0.4, at.z))
		# In a fight the hero takes four-second turns: swinging, parrying, dodging, holding his guard.
		var want_guard := false
		if phase == "bandits" or phase == "wolves":
			mode = ["swing", "parry", "dodge", "swing", "block", "dodge", "swing", "parry"][int(t / 4.0) % 8]
			var pp: Vector3 = hero.global_position
			var best := INF
			var best_pos := Vector3.ZERO
			var threat_left := INF          # seconds until the nearest wind-up aimed at him lands
			var threat_pos := Vector3.ZERO
			var threat_live := false        # somebody is in wind-up or mid-swing at him
			for f: Dictionary in (ce.get(&"_fighters") as Array) + (ce.get(&"_wolves") as Array):
				if not bool(f["alive"]) or String(f["kind"]) == "duelist":
					continue
				var fp: Vector3 = f["pos"]
				var dd := fp.distance_to(pp)
				if dd < best:
					best = dd
					best_pos = fp
				var fst := String(f["state"])
				if dd < 4.5 and fst in ["windup", "active"] and String(f.get("attack_token", "melee")) != "ranged":
					threat_live = true
					var left := 0.0 if fst == "active" else maxf(0.0, float(f.get("windup_sec", 0.5)) - float(f.get("windup_clock", f.get("state_t", 0.0))))
					if left < threat_left:
						threat_left = left
						threat_pos = fp
			var face_at := threat_pos if threat_live else best_pos
			if best < 30.0:
				var to := face_at - pp
				hero.face_yaw = atan2(to.x, to.z)
			dodge_cd -= dt
			match mode:
				"swing":
					swing_t -= dt
					if swing_t <= 0.0 and best < 30.0:
						swing_t = 1.0
						var res: Dictionary = lv.action_perform_melee_swing(false)
						swings += 1
						if bool(res.get("hit", false)) or int(res.get("hits", 0)) > 0:
							hits_dealt += 1
				"block":
					want_guard = best < 6.0
				"parry":
					# Up in the last instant of the wind-up, down again when the swing is over.
					want_guard = threat_live and threat_left <= 0.05
				"dodge":
					if threat_live and threat_left <= 0.08 and dodge_cd <= 0.0:
						# Into and past the attacker, through the swing: the i-frames have to do the work.
						var into := (threat_pos - pp)
						into.y = 0.0
						var side := (into.normalized() + Vector3(into.z, 0.0, -into.x).normalized() * 0.45).normalized() if into.length() > 0.05 else Vector3.RIGHT
						if hero.dodge(side):
							dodges_started += 1
							dodge_cd = 0.9
		if want_guard != guard_up and not hero.is_down():
			guard_up = want_guard
			hero._set_block(guard_up, &"")
		# What every frame must hold.
		if strip != null:
			peak_captions = maxi(peak_captions, int(strip.call(&"visible_caption_count")))
		if bool(ce.call(&"is_player_in_combat")):
			in_combat_s += dt
		var swinging := 0
		for f: Dictionary in (ce.get(&"_fighters") as Array) + (ce.get(&"_wolves") as Array):
			var id := String(f["id"])
			var st := String(f["state"])
			if st in ["windup", "active"] and String(f.get("attack_token", "melee")) != "ranged" and String(f["kind"]) == "bandit":
				swinging += 1
			if st == "windup" and String(prev_state.get(id, "")) != "windup":
				windups[id] = int(windups.get(id, 0)) + 1
			prev_state[id] = st
		peak_in_swing = maxi(peak_in_swing, swinging)
		if frames % 30 == 0:
			if d.drawn_mesh_count() > peak_drawn:
				peak_drawn = d.drawn_mesh_count()
				var who := PackedStringArray()
				for ra: ValleyResidents.Agent in d.residents.agents:
					if ra.rig != null and ra.rig.visible:
						who.append("%s%s(%s %s %.0fm)" % [ra.key, "+" .repeat(int(ra.held_r != &"") + int(ra.held_l != &"")), ra.zone, ra.activity, ra.pos.distance_to(hero.global_position)])
				var parts := {}
				for pn: String in ["residents", "traffic", "wildlife", "yard", "settlements", "settlement_animals", "roadside_travellers", "region_fauna"]:
					var po: Variant = d.get(pn)
					if po != null:
						parts[pn] = po.drawn_mesh_count()
				print("SOAKPART t=%.0f hour=%s phase=%s total=%d parts=%s agents=%d who=%s" % [t, d.clock.hhmm(), phase, peak_drawn, parts, d.residents.agents.size(), ", ".join(who)])
			for r: Dictionary in d.residents.roster():
				if String(r.get("phase", "")) == "walk":
					walked += 1
	Engine.time_scale = 1.0
	var total_windups := 0
	for k: String in windups.keys():
		total_windups += int(windups[k])
	_gate("SOAK-01", t >= RUN_S and frames > 600, "The valley ran its own frame loop for five minutes of play",
		"seconds=%.0f frames=%d mode=%s hours_set=%d" % [t, frames, "real time" if real else "headless x5", hours_seen.size()])
	_gate("SOAK-02", in_combat_s >= 30.0 and in_combat_s <= 200.0 and total_windups >= 10 and windups.size() >= 4 and swings >= 30 and int(results.get("hit", 0)) > 0,
		"The run includes a fight: bandits and wolves attack and the hero swings back",
		"in_combat=%.0f s enemy_windups=%d by=%d enemies hero_swings=%d enemy_blows=%s" % [in_combat_s, total_windups, windups.size(), swings, str(results)])
	_gate("SOAK-03", float(ce.get(&"min_windup_played_s")) >= 0.40 and peak_in_swing <= 1,
		"Every telegraph in that fight lasted at least 0.40 s and no two bandits swung at once",
		"shortest_windup=%.2f s peak_bandits_swinging=%d" % [float(ce.get(&"min_windup_played_s")), peak_in_swing])
	_gate("SOAK-04", not combat_after_leash, "Running 80 m from the den ends combat", "in_combat_after_leash=%s" % str(combat_after_leash))
	_gate("SOAK-05", strip != null and peak_captions <= 1 and d.gate.shown >= 1, "Never more than one caption on screen in any frame",
		"peak=%d shown=%d dropped=%d caption_strip=%s" % [peak_captions, d.gate.shown, d.gate.dropped, "present" if strip != null else "missing"])
	var sr: Dictionary = ce.get(&"swing_results")
	var n_block := int(sr.get("blocked", 0)) + int(sr.get("guard_broken", 0))
	var n_parry := int(sr.get("parry", 0))
	var n_dodge := int(sr.get("dodged", 0))
	_gate("SOAK-08", (n_block >= 1 and n_parry >= 1 and n_dodge >= 1) or not real,
		"The hero's own block, parry and dodge answered swept enemy swings" + ("" if real else " (counted only: timing needs real speed)"),
		"blocked=%d (guard broken %d) parried=%d dodged=%d hit=%d swept_blows=%d dodges_started=%d" % [
			int(sr.get("blocked", 0)), int(sr.get("guard_broken", 0)), n_parry, n_dodge, int(sr.get("hit", 0)), int(ce.get(&"swept_blows")), dodges_started])
	_gate("SOAK-06", walked > 0 and peak_drawn > 0 and peak_drawn <= 60, "Residents walked their routines and the AI drew at most 60 meshes",
		"walking_samples=%d peak_drawn_meshes=%d" % [walked, peak_drawn])
	# Round three: the AI director's own share of each frame (AiDirector.tick, by part) from the valley's first tick.
	var ap := d.perf_summary()
	_gate("SOAK-09", float(ap.get("max_ms", 0.0)) <= 33.0 or not real,
		"No frame spent more than 33 ms in the AI director" + ("" if real else " (counted only: headless ticks run 5x)"),
		"ticks=%d worst=%.1f ms %s over_8ms=%d over_16ms=%d rigs_built=%d slow=%s" % [int(ap.get("ticks", 0)), float(ap.get("max_ms", 0.0)),
			str(ap.get("max_parts", {})), int(ap.get("over_8ms", 0)), int(ap.get("over_16ms", 0)), d.rigs.built if d.rigs != null else 0,
			str((ap.get("slow", []) as Array).slice(0, 4))])

	var errs_run := log_sink.call(&"error_count") as int
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiProps.clear_cache()
	AiData.clear_cache()
	await _settle(3)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := log_sink.call(&"error_count") as int
	_gate("SOAK-07", errs == 0 and orphans == 0, "Zero script errors in the five minutes and zero orphan nodes after teardown",
		"errors=%d (during the run %d) orphans=%d %s" % [errs, errs_run, orphans, String(log_sink.call(&"first_errors", 4))])
	OS.remove_logger(log_sink)
	print("AI_VALLEY_SOAK_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
