extends SceneTree
## AI track gate: enemy brains read data/ai/combat_enemies.json. Every telegraph is at least 0.40 s (in the data, after
## the code floor, and as actually played in a simulated fight); nobody attacks before an ALERT beat; one enemy swings
## at a time; a committed blow cannot be re-aimed; bandits and wolves fight differently; both go home on a leash.
##   Godot --headless --path game --script res://ai/tests/test_combat_brains.gd

const _Log := preload("res://ai/tests/ai_test_log.gd")
const _Enc := preload("res://scenes/valley/valley_combat_encounters.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")
const DT := 1.0 / 60.0

var _passed := 0
var _failed := 0


func _initialize() -> void:
	call_deferred(&"_run")


func _gate(id: String, cond: bool, title: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s -- %s" % [id, title, detail])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s -- %s" % [id, title, detail])


func _new_encounters(seed_v: int) -> Node3D:
	var enc: Node3D = _Enc.new()
	root.add_child(enc)
	enc.call(&"build_encounters", null, seed_v, true)
	return enc


func _free_encounters(enc: Node3D) -> void:
	enc.call(&"prepare_for_teardown")
	root.remove_child(enc)
	enc.free()


func _by_id(enc: Node3D, id: String) -> Dictionary:
	return (enc.get(&"_targets_by_id") as Dictionary)[id] as Dictionary


func _run() -> void:
	var log_sink: Logger = _Log.new()
	OS.add_logger(log_sink)
	await process_frame
	var base_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ---- 1. the table ----
	var brain := CombatBrain.new(7)
	var rows := brain.all_attacks()
	var under: PackedStringArray = []
	var min_w := INF
	for r: Dictionary in rows:
		min_w = minf(min_w, float(r["windup_s"]))
		if float(r["windup_s"]) < 0.40 - 1e-6 or float(r["raw_windup_s"]) < 0.40 - 1e-6:
			under.append("%s.%s=%.2f" % [r["enemy"], r["attack"], float(r["raw_windup_s"])])
	var feint_ok := float((brain.enemy("duelist_ser_aldric").get("feint", {}) as Dictionary).get("windup_s", 1.0)) >= 0.40
	_gate("BRAIN-01", rows.size() >= 12 and under.is_empty() and feint_ok and is_equal_approx(brain.floor_s, 0.40),
		"Every enemy attack in combat_enemies.json telegraphs for at least 0.40 s, in the data and after the code floor",
		"attacks=%d shortest=%.2f s floor=%.2f under=%s" % [rows.size(), min_w, brain.floor_s, ", ".join(under)])

	# The floor is applied in code, not only trusted from the data.
	var doc: Dictionary = AiData.load_doc("combat_enemies")
	var saved := float(((doc["shared_attacks"] as Dictionary)["wolf"] as Array)[1]["windup_s"])
	((doc["shared_attacks"] as Dictionary)["wolf"] as Array)[1]["windup_s"] = 0.12
	var clamped := CombatBrain.new(7)
	var nip := clamped.attack("wolf_stalker", "nip")
	((doc["shared_attacks"] as Dictionary)["wolf"] as Array)[1]["windup_s"] = saved
	_gate("BRAIN-02", is_equal_approx(float(nip["windup_s"]), 0.40) and is_equal_approx(float(nip["raw_windup_s"]), 0.12),
		"A wind-up written under the floor is raised to 0.40 s when the specs load", "0.12 s in data -> %.2f s played" % float(nip["windup_s"]))

	# Pose: half way up by 0.2 s, and a committed swing cannot be re-aimed.
	var pose_ok := brain.pose_weight(0.2, 0.85) >= 0.5 and brain.pose_weight(0.2, 0.45) >= 0.5 and brain.pose_weight(0.0, 0.5) == 0.0
	var turn_ok := is_equal_approx(brain.turn_rate("windup", 0.1, 0.5), 6.0) and is_equal_approx(brain.turn_rate("windup", 0.31, 0.5), 1.5) \
		and is_equal_approx(brain.turn_rate("active", 0.0, 0.5), 0.0)
	_gate("BRAIN-03", pose_ok and turn_ok, "The wind-up pose is half raised by 0.2 s; turning drops to 1.5 rad/s at the commit point and 0 while the blow lands",
		"pose(0.2 s of 0.85)=%.2f pose(0.2 s of 0.45)=%.2f" % [brain.pose_weight(0.2, 0.85), brain.pose_weight(0.2, 0.45)])

	# ---- 2. the bandit camp, 70 s of fighting with the player standing among them ----
	var enc := _new_encounters(42)
	var camp: Vector3 = enc.get(&"_bandit_home")
	var player := camp + Vector3(2.0, 0.0, -3.0)
	var bandits: Array[Dictionary] = []
	for f: Dictionary in (enc.get(&"_fighters") as Array):
		if String(f["kind"]) == "bandit":
			bandits.append(f)
			if f.has("quiver"):
				f["quiver"] = 99                  # (how he fights while he has arrows; what he does without them is test_arrow_stock AQ9)
	var prev_state: Dictionary = {}
	var entered: Dictionary = {}
	var windups: Array = []                # [id, attack, seconds]
	var alert_before_first: Dictionary = {}
	var alert_len: Dictionary = {}
	var first_windup_seen: Dictionary = {}
	var peak_melee := 0
	var last_active_end := -100.0
	var last_active_id := ""
	var min_gap := INF
	var turn_after_commit := 0.0
	var turn_active := 0.0
	var prev_yaw: Dictionary = {}
	var dist_sum: Dictionary = {}
	var dist_n: Dictionary = {}
	var tangential: Dictionary = {}
	var prev_pos: Dictionary = {}
	var hits := 0
	var attack_ids: Dictionary = {}
	var t := 0.0
	while t < 70.0:
		var res: Dictionary = enc.call(&"tick_encounters", DT, player, false, false, false)
		hits += (res["events"] as Array).size()
		t += DT
		var melee_now := 0
		for f: Dictionary in bandits:
			var id := String(f["id"])
			var st := String(f["state"])
			var was := String(prev_state.get(id, "idle"))
			var yaw := float(f["yaw"])
			var pos: Vector3 = f["pos"]
			if st in ["windup", "active"] and String(f.get("attack_token", "melee")) != "ranged":
				melee_now += 1
			if st != was:
				if st == "alert":
					entered[id + ":alert"] = t
				if was == "alert":
					alert_len[id] = t - float(entered.get(id + ":alert", t))
				if st == "windup":
					entered[id + ":windup"] = t
					attack_ids[String(f["attack_id"])] = true
					if not first_windup_seen.has(id):
						first_windup_seen[id] = true
						alert_before_first[id] = alert_len.has(id)
					if String(f.get("attack_token", "melee")) != "ranged" and last_active_id != "" and last_active_id != id:
						min_gap = minf(min_gap, t - last_active_end)
				if was == "windup" and st == "active":
					windups.append([id, String(f["attack_id"]), t - float(entered[id + ":windup"])])
				if was == "active" and String(f.get("attack_token", "melee")) != "ranged":
					last_active_end = t
					last_active_id = id
			if prev_yaw.has(id):
				var dy := absf(wrapf(yaw - float(prev_yaw[id]), -PI, PI)) / DT
				if st == "active" and was == "active":
					turn_active = maxf(turn_active, dy)
				elif st == "windup" and was == "windup" and float(f["state_t"]) > float(f["windup_sec"]) * 0.6 + 2.0 * DT:
					turn_after_commit = maxf(turn_after_commit, dy)
			if st == "chase" and float(f["cooldown_t"]) > 0.2 and not FoeTemper.blown(f):      # (out of breath each stands off, whatever his kind)
				var d := Vector2(pos.x - player.x, pos.z - player.z)
				dist_sum[id] = float(dist_sum.get(id, 0.0)) + d.length()
				dist_n[id] = int(dist_n.get(id, 0)) + 1
				if prev_pos.has(id) and d.length() > 0.5:
					var mv := Vector2(pos.x - (prev_pos[id] as Vector3).x, pos.z - (prev_pos[id] as Vector3).z)
					tangential[id] = float(tangential.get(id, 0.0)) + absf(mv.dot(d.normalized().orthogonal()))
			prev_state[id] = st
			prev_yaw[id] = yaw
			prev_pos[id] = pos
		peak_melee = maxi(peak_melee, melee_now)
	var shortest := INF
	var shortest_what := ""
	for w: Array in windups:
		if float(w[2]) < shortest:
			shortest = float(w[2])
			shortest_what = "%s.%s" % [w[0], w[1]]
	_gate("BRAIN-04", windups.size() >= 12 and shortest >= 0.40 - DT and float(enc.get(&"min_windup_played_s")) >= 0.40,
		"In 70 s of fighting the camp, every wind-up that played lasted at least 0.40 s",
		"windups=%d shortest_measured=%.3f s (%s) attacks_seen=%s hits_on_player=%d" % [windups.size(), shortest, shortest_what, ",".join(attack_ids.keys()), hits])
	var alerts_ok := alert_before_first.size() == 3
	var min_alert := INF
	for id: String in alert_before_first.keys():
		alerts_ok = alerts_ok and bool(alert_before_first[id])
		min_alert = minf(min_alert, float(alert_len.get(id, 0.0)))
	_gate("BRAIN-05", alerts_ok and min_alert >= 0.6 - DT,
		"Each bandit takes an ALERT beat of at least 0.6 s before its first attack", "bandits=%d shortest_alert=%.2f s" % [alert_before_first.size(), min_alert])
	_gate("BRAIN-06", peak_melee <= 1 and min_gap >= 0.35 - 2.0 * DT,
		"Attack tokens: never two melee enemies in wind-up or active at once, and at least 0.35 s between one blow ending and the next starting",
		"peak_simultaneous=%d shortest_gap=%.2f s refusals=%d" % [peak_melee, min_gap, int((enc.get(&"_tokens") as CombatBrain.TokenPool).refusals)])
	# The player now circles the camp at a run, so a committed swing has something to turn after.
	turn_after_commit = 0.0
	turn_active = 0.0
	var commits_seen := 0
	t = 0.0
	while t < 30.0:
		var ang := t * 0.9
		var orbit := camp + Vector3(cos(ang) * 3.0, 0.0, sin(ang) * 3.0)
		enc.call(&"tick_encounters", DT, orbit, false, false, false)
		t += DT
		for f: Dictionary in bandits:
			var id := String(f["id"])
			var st := String(f["state"])
			var yaw := float(f["yaw"])
			var dy := absf(wrapf(yaw - float(prev_yaw.get(id, yaw)), -PI, PI)) / DT
			if st == "active" and String(prev_state.get(id, "")) == "active":
				turn_active = maxf(turn_active, dy)
			elif st == "windup" and String(prev_state.get(id, "")) == "windup" and float(f["state_t"]) > float(f["windup_sec"]) * 0.6 + 2.0 * DT:
				turn_after_commit = maxf(turn_after_commit, dy)
				commits_seen += 1
			prev_state[id] = st
			prev_yaw[id] = yaw
	_gate("BRAIN-07", commits_seen > 20 and turn_after_commit > 0.2 and turn_after_commit <= 1.5 + 0.05 and turn_active <= 0.001,
		"Against a circling player a bandit turns at most 1.5 rad/s after the commit point and not at all while the blow lands",
		"samples=%d max_turn_after_commit=%.2f rad/s max_turn_active=%.3f rad/s" % [commits_seen, turn_after_commit, turn_active])
	var d_skirm := float(dist_sum.get("bandit_skirmisher", 0.0)) / maxf(1.0, float(dist_n.get("bandit_skirmisher", 0)))
	var d_cleav := float(dist_sum.get("bandit_cleaver", 0.0)) / maxf(1.0, float(dist_n.get("bandit_cleaver", 0)))
	var marks: Dictionary = _by_id(enc, "bandit_marksman")
	var d_marks := Vector2((marks["pos"] as Vector3).x - player.x, (marks["pos"] as Vector3).z - player.z).length()
	_gate("BRAIN-08", d_skirm >= 2.4 and d_skirm <= 4.6 and d_cleav < d_skirm - 0.5 and float(tangential.get("bandit_skirmisher", 0.0)) > 8.0 and d_marks >= 8.0,
		"The three bandits fight differently: the skirmisher strafes at 3 to 4 m between pairs, the cleaver stays in the player's face, the marksman keeps his distance",
		"skirmisher_mean=%.1f m strafed=%.0f m cleaver_mean=%.1f m marksman_at=%.1f m" % [d_skirm, float(tangential.get("bandit_skirmisher", 0.0)), d_cleav, d_marks])

	# ---- 3. leash and reset ----
	var hurt: Dictionary = _by_id(enc, "bandit_cleaver")
	hurt["hp"] = float(hurt["max_hp"]) * 0.6
	var far := camp + Vector3(70.0, 0.0, 0.0)
	var in_combat_far := true
	t = 0.0
	while t < 45.0:
		enc.call(&"tick_encounters", DT, far, false, false, false)
		t += DT
	in_combat_far = bool(enc.call(&"is_player_in_combat"))
	var home_ok := true
	for f: Dictionary in bandits:
		home_ok = home_ok and String(f["state"]) in ["idle", "patrol"] and not bool(f["aggro"]) and is_equal_approx(float(f["hp"]), float(f["max_hp"]))
	_gate("BRAIN-09", home_ok and not in_combat_far,
		"When the player is 40 m from the camp the bandits walk home, recover and combat ends", "in_combat=%s states=%s" % [str(in_combat_far),
			", ".join(bandits.map(func(f: Dictionary) -> String: return String(f["state"])))])

	# ---- 4. morale: two of three down, the last one runs for the camp and regroups ----
	player = camp + Vector3(14.0, 0.0, 0.0)
	t = 0.0
	while t < 4.0:
		enc.call(&"tick_encounters", DT, player, false, false, false)
		t += DT
	for id: String in ["bandit_skirmisher", "bandit_marksman"]:
		enc.call(&"_apply_damage_to_target", _by_id(enc, id), {"raw_damage": 999.0, "armor_pierce": 0.9, "poise_damage": 0.0})
	var fled := false
	var attacked_while_fleeing := false
	var rallied := false
	t = 0.0
	while t < 30.0:
		enc.call(&"tick_encounters", DT, player, false, false, false)
		t += DT
		var st := String(hurt["state"])
		if st == "flee":
			fled = true
		if fled and not bool(hurt["rallied"]) and st in ["windup", "active"]:
			attacked_while_fleeing = true
		rallied = rallied or bool(hurt["rallied"])
	_gate("BRAIN-10", fled and rallied and not attacked_while_fleeing,
		"With half the camp down the last bandit breaks, runs for the camp without attacking, and regroups there",
		"fled=%s rallied=%s attacked_while_fleeing=%s" % [str(fled), str(rallied), str(attacked_while_fleeing)])
	_free_encounters(enc)

	# ---- 5. the wolf pack ----
	enc = _new_encounters(42)
	var den: Vector3 = enc.get(&"_wolf_home")
	player = den + Vector3(-6.0, 0.0, -4.0)
	var wolves: Array = enc.get(&"_wolves") as Array
	prev_state.clear()
	var howl_len: Dictionary = {}
	var howl_start: Dictionary = {}
	var first_attack_t := INF
	var howl_end_t := 0.0
	var peak_wolves := 0
	var lunges := 0
	var lunge_start: Dictionary = {}
	var lunge_dir: Dictionary = {}
	var lunge_len_min := INF
	var lunge_len_max := 0.0
	var lunge_bend := 0.0
	var wolf_windup_min := INF
	var flank_sum := 0.0
	var flank_n := 0
	var wolf_hits := 0
	t = 0.0
	while t < 60.0:
		var res: Dictionary = enc.call(&"tick_encounters", DT, player, false, false, false)
		wolf_hits += (res["events"] as Array).size()
		t += DT
		var swinging := 0
		var alpha_ang := 0.0
		var angs: Dictionary = {}
		for w: Dictionary in wolves:
			var id := String(w["id"])
			var st := String(w["state"])
			var was := String(prev_state.get(id, "patrol"))
			var pos: Vector3 = w["pos"]
			if st in ["windup", "active"]:
				swinging += 1
			if st != was:
				if st == "howl":
					howl_start[id] = t
				if was == "howl":
					howl_len[id] = t - float(howl_start.get(id, t))
					howl_end_t = maxf(howl_end_t, t)
				if st == "windup":
					first_attack_t = minf(first_attack_t, t)
					lunge_start[id + ":w"] = t
				if was == "windup" and st == "active":
					wolf_windup_min = minf(wolf_windup_min, t - float(lunge_start[id + ":w"]))
					if String(w["attack_id"]) == "lunge":
						lunge_start[id] = pos
						lunge_dir[id] = w["lunge_dir"]
				if was == "active" and lunge_start.has(id):
					var travelled := Vector2(pos.x - (lunge_start[id] as Vector3).x, pos.z - (lunge_start[id] as Vector3).z)
					lunges += 1
					lunge_len_min = minf(lunge_len_min, travelled.length())
					lunge_len_max = maxf(lunge_len_max, travelled.length())
					var ld: Vector3 = lunge_dir[id]
					lunge_bend = maxf(lunge_bend, absf(travelled.normalized().angle_to(Vector2(ld.x, ld.z))))
					lunge_start.erase(id)
			if st == "circle":
				angs[String(w["role"])] = atan2(pos.x - player.x, pos.z - player.z)
			prev_state[id] = st
		peak_wolves = maxi(peak_wolves, swinging)
		if angs.has("alpha") and t > 8.0:
			for role: String in ["stalker", "runner"]:
				if angs.has(role):
					flank_sum += absf(wrapf(float(angs[role]) - float(angs["alpha"]), -PI, PI))
					flank_n += 1
	var alpha_howl := float(howl_len.get("wolf_alpha", 0.0))
	_gate("BRAIN-11", howl_len.size() == 3 and alpha_howl >= 1.2 - DT and first_attack_t >= float(howl_start.get("wolf_alpha", 0.0)) + 1.2 - DT,
		"The pack howls first: 1.2 s from the alpha before any wolf attacks", "alpha_howl=%.2f s first_attack_after=%.2f s" % [alpha_howl, first_attack_t - float(howl_start.get("wolf_alpha", 0.0))])
	_gate("BRAIN-12", lunges >= 4 and lunge_len_min >= 2.45 and lunge_len_max <= 2.55 and lunge_bend <= 0.05 and wolf_windup_min >= 0.40 - DT and peak_wolves <= 1 and wolf_hits >= lunges / 2,
		"A lunge is a fixed, straight 2.5 m with a wind-up of at least 0.40 s, and only one wolf attacks at a time",
		"lunges=%d length=%.2f..%.2f m bend=%.3f rad shortest_windup=%.2f s peak_attacking=%d hits=%d" % [lunges, lunge_len_min, lunge_len_max, lunge_bend, wolf_windup_min, peak_wolves, wolf_hits])
	var flank_deg := rad_to_deg(flank_sum / maxf(1.0, float(flank_n)))
	_gate("BRAIN-13", flank_n > 200 and flank_deg >= 45.0 and flank_deg <= 100.0,
		"While circling, the stalker and the runner hold the flanks about 70 degrees off the alpha", "mean_flank=%.0f deg samples=%d" % [flank_deg, flank_n])

	# A sidestep after the commit point is a clean dodge: the lunge does not follow.
	var dodged := 0
	var tried := 0
	var dodge_hits := 0
	t = 0.0
	var base_player := player
	var stepping := ""
	while t < 60.0 and (tried < 5 or stepping != ""):
		var res: Dictionary = enc.call(&"tick_encounters", DT, player, false, false, false)
		t += DT
		for w: Dictionary in wolves:
			var st := String(w["state"])
			var id := String(w["id"])
			if stepping == "" and tried < 5 and st == "windup" and String(w["attack_id"]) == "lunge" and bool(w.get("committed", false)):
				var ld: Vector3 = w["lunge_dir"]
				var wp: Vector3 = w["pos"]
				var side := Vector3(ld.z, 0.0, -ld.x)
				# Step to the side the player is already on, away from the line of the lunge.
				if side.dot(base_player - wp) < 0.0:
					side = -side
				player = base_player + side * 2.2
				stepping = id
				tried += 1
				dodge_hits = 0
			if stepping == id:
				for ev: Dictionary in (res["events"] as Array):
					if String(ev.get("attacker_id", "")) == id:
						dodge_hits += 1
				if st == "recover":
					if dodge_hits == 0:
						dodged += 1
					stepping = ""
					base_player = player
	_gate("BRAIN-14", tried >= 3 and dodged == tried,
		"Stepping 2.2 m aside after a wolf commits avoids the lunge every time", "lunges_sidestepped=%d of %d" % [dodged, tried])

	# Leash and break-off.
	t = 0.0
	while t < 40.0:
		enc.call(&"tick_encounters", DT, den + Vector3(-300.0, 0.0, 0.0), false, false, false)
		t += DT
	var wolves_home := true
	for w: Dictionary in wolves:
		wolves_home = wolves_home and String(w["state"]) == "patrol" and not bool(w["aggro"])
	_gate("BRAIN-15", wolves_home and not bool(enc.call(&"is_player_in_combat")),
		"The pack breaks off 35 m from the den, trots home and combat ends, even with the player 300 m away (past the 95 m tick radius)", "states=%s" % ", ".join(wolves.map(func(w: Dictionary) -> String: return String(w["state"]))))

	# The red stags read the player's gait.
	var stag: Dictionary = (enc.get(&"_stags") as Array)[0]
	var sp: Vector3 = stag["pos"]
	enc.set(&"player_gait", "sneak")
	for _i in 30:
		enc.call(&"tick_encounters", DT, sp + Vector3(8.0, 0.0, 0.0), false, false, false)
	var calm_sneak := not bool(stag["fleeing"])
	enc.set(&"player_gait", "run")
	for _i in 30:
		enc.call(&"tick_encounters", DT, (stag["pos"] as Vector3) + Vector3(12.0, 0.0, 0.0), false, false, false)
	var flees_run := bool(stag["fleeing"])
	_gate("BRAIN-16", calm_sneak and flees_run, "A stag lets a sneaking player to 8 m and bolts from a running one at 12 m",
		"calm_at_8m_sneak=%s flees_at_12m_run=%s" % [str(calm_sneak), str(flees_run)])
	_free_encounters(enc)

	await process_frame
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiProps.clear_cache()
	AiData.clear_cache()
	await process_frame
	await process_frame
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) - base_orphans
	var errs := log_sink.call(&"error_count") as int
	_gate("BRAIN-17", errs == 0 and orphans == 0, "Zero script errors and zero orphan nodes", "errors=%d orphans=%d %s" % [errs, orphans, String(log_sink.call(&"first_errors", 3))])
	OS.remove_logger(log_sink)
	print("AI_COMBAT_BRAINS_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	quit(0 if _failed == 0 else 1)
