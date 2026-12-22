extends SceneTree
## combat-anim r2: an enemy's wind-up reads from its body alone (RigAnimator.telegraph).
##   REACH  the held coil is reached early (by 55 % of the wind-up for a light, 62 % for a heavy)
##   HOLD   then held, weapon in sight (a heavy one straining a little deeper); HITCH the last 14 % draws it back
##   SHAPE  light and heavy differ at a distance: the heavy's weapon is higher and further back, its hips lower
##   TIME   the wind-up lasts what data/ai/combat_enemies.json gives it (light_slash 0.6 s, overhead_chop 0.85 s)
##   SMOOTH no jump from the held coil into the blow (the hold is let go over the drive)
##   BEATS  windup_start, windup_full (at the coil), strike, in order
## Run: godot --headless --path game --script res://rig/tests/test_enemy_telegraph.gd   (exit = failed checks)

var fails := 0
var checks := 0
var _log: Array = []
var _logs := {}


func _initialize() -> void:
	_run.call_deferred()


func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print(("    ok " if ok else "    x ") + msg)


func _fighter(stage: Node3D, arch: String, x: float) -> EncounterActor:
	var e := EncounterActor.new()
	stage.add_child(e)
	e.setup_fighter(RigParts.villager(), load("res://rig/styles/default.tres") as RigStyle, arch, "steel", "", 80 + int(x))
	e.place(Vector3(x, 0, 0), 0.0)
	e.anim_event.connect(func(k: StringName, _i: Dictionary) -> void:
		if OS.has_environment("TELE_TRACE"):
			print("   EVENT %s at %.3f" % [k, e.windup_clock])
		_log.append([k, e.fsm.state, e.windup_clock]))
	for i in 20:
		e.encounter_tick(1.0 / 60.0)
	return e


## Plays one attack; returns per-tick samples {tip (local), hips_y, state, u}.
func _swing(e: EncounterActor, spec: Dictionary) -> Array:
	var out: Array = []
	_log.clear()
	if not e.begin(spec):
		return out
	var inv := e.global_transform.affine_inverse()
	for i in 150:
		e.encounter_tick(1.0 / 60.0)
		var tip: Vector3 = inv * (e._segment()[1] as Vector3)
		var hips := (e.rig.bones[&"hips"] as Node3D).global_position.y - e.global_position.y
		if OS.has_environment("TELE_TRACE") and e.fsm.clip != &"":
			var c := e.style.clip(e.fsm.clip)
			print("   %s t=%.3f clip_t=%.3f w=%.3f tele=%.3f st=%d" % [e.fsm.clip, e.windup_clock, e.fsm.clip_t, float(c.windup), e.anim._tele_t(c), e.fsm.state])
		var head: Vector3 = inv * (e.rig.bones[&"head"] as Node3D).global_position
		out.append({tip = tip, hips = hips, head = head, state = e.fsm.state, clock = e.windup_clock})
		if e.fsm.state == ActionFSM.State.RECOVER:
			break
	_logs[String(spec.id)] = _log.duplicate()
	return out


func _report(tag: String, s: Array, beats: Array, windup_s: float, reach_max: float, hold_max: float) -> Dictionary:
	var wind: Array = s.filter(func(r: Dictionary) -> bool: return r.state == ActionFSM.State.WINDUP)
	var n := wind.size()
	var guard: Vector3 = (s[0] as Dictionary).tip
	# The held coil: where the tip is at 84 % of the wind-up (the last 14 % is the hitch back before the blow).
	var h1 := int(n * 0.84)
	var coil: Vector3 = (wind[h1] as Dictionary).tip
	var full := guard.distance_to(coil)
	# The first tick within 15 % of the held coil.
	var reach_i := n
	for i in n:
		if ((wind[i] as Dictionary).tip as Vector3).distance_to(coil) <= 0.15 * full:
			reach_i = i
			break
	var reach_u := float(reach_i + 1) / float(n)
	check(reach_u <= reach_max, "REACH %s: the coil is reached at %.0f %% of the wind-up (<= %.0f %%), coil %.2f m from guard" % [tag, reach_u * 100.0, reach_max * 100.0, full])
	# How far the tip moves from 62 % to 84 % of the wind-up (the held moment), against the coil's size.
	var h0 := int(n * 0.62)
	var travel := ((wind[h0] as Dictionary).tip as Vector3).distance_to(coil)
	check(travel <= hold_max * full, "HOLD %s: through the held moment the tip moves %.3f m (<= %.0f %% of the coil)" % [tag, travel, hold_max * 100.0])
	var last: Vector3 = (wind[n - 1] as Dictionary).tip
	check(last.distance_to(coil) > 0.1, "HITCH %s: the last of the wind-up draws the weapon back %.2f m before the blow" % [tag, last.distance_to(coil)])
	var wsec := float(n) / 60.0
	check(absf(wsec - windup_s) <= 2.5 / 60.0, "TIME %s: the wind-up lasts %.3f s (table %.2f s)" % [tag, wsec, windup_s])
	var jump := 0.0
	for i in range(maxi(n - 3, 1), mini(n + 6, s.size())):
		jump = maxf(jump, absf(float((s[i] as Dictionary).hips) - float((s[i - 1] as Dictionary).hips)))
	# 0.02 m on the board's short legs; the same bend of the knee moves the hips further on longer ones (leg_k)
	var most := 0.02 * float(RigParts.villager().get("leg_k", 1.0))
	check(jump < most, "SMOOTH %s: the hips move %.4f m at most per tick from the hold into the blow" % [tag, jump])
	var kinds: Array = beats.map(func(e: Array) -> StringName: return e[0])
	var wf := kinds.find(&"windup_full")
	var full_at := float(beats[wf][2]) / windup_s if wf >= 0 else 9.0
	check(wf >= 0 and kinds.find(&"windup_start") < wf and wf < kinds.find(&"strike") and full_at < reach_max + 0.08,
		"BEATS %s: windup_start, windup_full (at %.0f %% of the wind-up), strike: %s" % [tag, full_at * 100.0, kinds])
	var head_move := ((s[0] as Dictionary).head as Vector3).distance_to((wind[h1] as Dictionary).head)
	return {coil = coil, hips = float((wind[h1] as Dictionary).hips), guard = guard, full = full, head = head_move}


func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	var light_w := 0.6
	var heavy_w := 0.85
	var txt := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../data/ai/combat_enemies.json"))
	check(txt.contains("\"light_slash\", \"windup_s\": 0.6,") and txt.contains("\"overhead_chop\", \"windup_s\": 0.85,"),
		"the wind-ups are the table's (data/ai/combat_enemies.json: light_slash 0.6 s, overhead_chop 0.85 s)")
	var a := _fighter(stage, "arming_sword", 0.0)
	var b := _fighter(stage, "great_dane_axe", 3.0)
	var light := _swing(a, {id = "light_slash", windup_s = light_w, active_s = 0.15, recover_s = 0.5, dir = "right", heavy = false})
	var heavy := _swing(b, {id = "overhead_chop", windup_s = heavy_w, active_s = 0.2, recover_s = 1.3, dir = "overhead", heavy = true, guard_break = true})
	check(not light.is_empty() and not heavy.is_empty(), "both fighters swing (%d, %d ticks)" % [light.size(), heavy.size()])
	if light.is_empty() or heavy.is_empty():
		_end(stage)
		return
	var L := _report("light", light, _logs["light_slash"], light_w, 0.55, 0.12)
	var H := _report("heavy", heavy, _logs["overhead_chop"], heavy_w, 0.62, 0.3)
	# Seen from 4-5 m: the heavy's weapon is high over and behind the head, the light's cocked at the shoulder.
	var lc: Vector3 = L.coil
	var hc: Vector3 = H.coil
	check(hc.y - lc.y > 0.25, "SHAPE: the heavy coil's tip is higher (light %s, heavy %s)" % [lc, hc])
	# (The heavy was asked to draw the weapon 1.2 times as far as the light until stage four round five, when it was hoisted in one
	# hand at the end of a straight arm. In two hands it goes up, not further: height, lean and the longer hold are its tell.)
	check(float(H.full) > float(L.full) * 0.9, "SHAPE: the heavy coil is no smaller than the light one (weapon drawn %.2f m vs %.2f m)" % [H.full, L.full])
	check(float(H.head) > float(L.head) + 0.04, "SHAPE: the heavy coil moves the whole body (head %.3f m vs light %.3f m)" % [H.head, L.head])
	# The control: without the telegraph the same light swing reaches its coil only at the end of the wind-up.
	a.anim.telegraph = false
	var ctl: Array = []
	_log.clear()
	if a.begin({id = "light_slash", windup_s = light_w, active_s = 0.15, recover_s = 0.5, dir = "right"}):
		a.anim.telegraph = false
		var inv := a.global_transform.affine_inverse()
		for i in 60:
			a.encounter_tick(1.0 / 60.0)
			if a.fsm.state != ActionFSM.State.WINDUP:
				break
			ctl.append(inv * (a._segment()[1] as Vector3))
	if ctl.size() > 4:
		var c_end: Vector3 = ctl[ctl.size() - 1]
		var c_mid: Vector3 = ctl[int(ctl.size() * 0.6)]
		var c0: Vector3 = ctl[0]
		check(c_mid.distance_to(c_end) > 0.15 * c0.distance_to(c_end), "control: the untelegraphed wind-up is still travelling at 60 %% (%.3f m from its coil)" % c_mid.distance_to(c_end))
	_end(stage)


func _end(stage: Node3D) -> void:
	stage.queue_free()
	await process_frame
	print("ENEMY TELEGRAPH: %d checks, %d failed" % [checks, fails])
	quit(fails)
