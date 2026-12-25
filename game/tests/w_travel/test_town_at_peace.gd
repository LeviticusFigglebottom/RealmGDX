extends "res://tests/w_travel/test_w_court_live.gd"
## Nobody walks a peaceful town with a drawn blade (people lane; QA LOOK_1 no. 9, the owner's word on arms "by the side/put
## away"). From a New Journey, by day, everybody drawn in the town is looked at:
##   T1  those who wait for work, the drill master and the townsfolk: bare blades 0, shields not raised, and there are such bodies
##   T2  planted: one of them told that there is a fight draws, and the count finds him; at peace again it is put away
##   T3  a blow asked of one with his blade put away starts on the same tick, with the blade in the hand
##   T4  the drill master draws for a bout, and puts it away after it
##   T5  a companion taken on keeps it put away beside a player at peace, draws when the player is on guard
##   T6  from the word to strike to the blade's stroke it is not one tick longer from the scabbard than from the hand
##   T7  a band told to hold keeps its arms put away while nobody is about, and draws when a foe is up near it
##   T8  at peace he is posed as often as the eye can see it (far: seldomer; behind it: hardly), in a fight at every step
##   godot --headless --path game --script res://tests/w_travel/test_town_at_peace.gd

const TOWN_M := 70.0
const DT := 1.0 / 30.0


func _run() -> void:
	print("== a town at peace ==")
	_tmp_root = OS.get_user_data_dir().path_join("town_peace_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var b := await _boot("peace", {}, false)
	var v: LivingValley = b["valley"]
	if v != null:
		await _look(v)
		await _free(b)
	_rm_tree(_tmp_root)
	print("TOWN_PEACE_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 and _passed > 0 else 1)


## Everybody with something in the right hand, within the town: [[who, archetype, bare], ...]. The player is left out.
func _armed(v: LivingValley) -> Array:
	var out: Array = []
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if not (n is Node3D) or not n.has_method(&"held") or v.player_actor.is_ancestor_of(n) or not (n as Node3D).is_visible_in_tree():
			continue
		var it := n.call(&"held", &"weapon_r") as Node3D
		if it == null or not is_instance_valid(it) or Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z).length() > TOWN_M:
			continue
		var arch := String(it.get_meta(&"archetype", ""))
		var raised: bool = n.get_parent() is RigActor and (n.get_parent() as RigActor).anim.shield_raised
		out.append([String(n.get_parent().name), arch, arch in ArmsWorn.BLADES and not bool(n.get(&"stowed")), raised])
	return out


func _bare(v: LivingValley) -> Array:
	return _armed(v).filter(func(r: Array) -> bool: return bool(r[2]))


## Both the frames that draw the town and enough of its time for a blade to be put away.
func _wait(s: float) -> void:
	var until := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < until:
		await process_frame


func _look(v: LivingValley) -> void:
	var life := ValleyLife.of(v).provider("companions") as ValleyCompanionLife
	await _wait(3.0)
	var bare := {}
	var raised := {}
	var seen := {}
	for cid: String in life._cand.keys():
		var a := life.candidate_body(cid)
		if a == null:
			continue
		await _stand(v, a.global_position + Vector3(2.5, 0.0, 2.5), a.global_position)
		await _wait(1.5)
		for r: Array in _armed(v):
			seen[r[0]] = r[1]
			if bool(r[2]):
				bare[r[0]] = r[1]
			if bool(r[3]):
				raised[r[0]] = true
	var enc: ValleyCombatEncounters = v.combat_encounters
	var master: Dictionary = enc._targets_by_id.get("duelist_ser_aldric", {})
	await _stand(v, (master["pos"] as Vector3) + Vector3(3.0, 0.0, 3.0), master["pos"])
	await _wait(4.0)
	for r: Array in _armed(v):
		seen[r[0]] = r[1]
		if bool(r[2]):
			bare[r[0]] = r[1]
	var blades := seen.keys().filter(func(k: String) -> bool: return seen[k] in ArmsWorn.BLADES)
	_gate("T1", bare.is_empty() and raised.is_empty() and blades.size() >= 3, "nobody in the town walks with a bare blade or a raised shield", "bare %s, raised %s, of %s" % [bare, raised.keys(), seen])

	var one: EncounterActor = null
	for cid: String in life._cand.keys():
		var a := life.candidate_body(cid)
		if one == null and a != null and a.weapon != null and String(a.weapon.get_meta(&"archetype", "")) in ArmsWorn.BLADES:
			one = a
	if one == null:
		_gate("T2", false, "somebody who waits has a blade")
		return
	one.at_peace(false)
	for i in 60:
		one.encounter_tick(DT)
	var drawn := one.bares_blade() and _bare(v).any(func(r: Array) -> bool: return String(r[0]) == String(one.name))
	one.at_peace(true)
	for i in 150:
		one.encounter_tick(DT)
	_gate("T2", drawn and not one.bares_blade(), "planted, one who is told of a fight draws and is found; at peace it is put away", "%s: drawn %s, then bare %s" % [one.name, drawn, one.bares_blade()])
	var struck := one.begin({"id": "t", "windup_s": 0.5, "active_s": 0.16, "recover_s": 0.5, "dir": "right", "heavy": false, "kind": &"swing", "seg": &"", "ranged": false})
	one.encounter_tick(DT)
	_gate("T3", struck and one.fsm.is_attack() and one.bares_blade(), "a blow starts at once, the blade is in the hand on the same tick", "%s %s" % [struck, one.rig.stowed])

	for i in 90:
		one.encounter_tick(DT)
	var ticks := {}
	for from: String in ["hand", "scabbard"]:
		one.at_peace(from == "scabbard")
		for i in 150:
			one.encounter_tick(DT)
		var was := one.bares_blade()
		one.at_peace(false)                     # the foe is up, and struck at on the same tick
		one.begin({"id": "t", "windup_s": 0.5, "active_s": 0.16, "recover_s": 0.5, "dir": "right", "heavy": false, "kind": &"swing", "seg": &"", "ranged": false})
		var n := 0
		while one.fsm.state != ActionFSM.State.ACTIVE and n < 200:
			one.encounter_tick(DT)
			n += 1
		ticks[from] = [n, was, one.bares_blade()]
		for i in 90:
			one.encounter_tick(DT)
	_gate("T6", ticks["hand"][0] == ticks["scabbard"][0] and int(ticks["hand"][0]) < 200 and ticks["hand"][1] and not ticks["scabbard"][1] and ticks["scabbard"][2],
		"the stroke falls as soon from the scabbard as from the hand", str(ticks))

	# How often he is posed, by who sees him: [metres before the eye (- behind it), a foe before him].
	one.at_peace(true)
	for i in 120:
		one.encounter_tick(DT)
	var cam := one.get_viewport().get_camera_3d()
	var home := one.global_position
	var poses := {}
	for how: Array in [["near", 8.0, false], ["far", 50.0, false], ["behind", -50.0, false], ["far, a foe up", 50.0, true], ["turned to", 50.0, false]]:
		one.place(cam.global_position - cam.global_basis.z * float(how[1]) + Vector3.DOWN, 0.0)
		one.targets = [v.player_actor] if how[2] else []
		var n := 0
		for i in (1 if how[0] == "turned to" else 60):
			one.encounter_tick(DT)
			n += int(one._pose_owed == 0.0)
		poses[how[0]] = n
		if how[0] == "far, a foe up":                    # ... and out of sight again before the eye turns to him
			one.targets = []
			one.place(cam.global_position + cam.global_basis.z * 50.0 + Vector3.DOWN, 0.0)
			one.encounter_tick(DT)
			one.encounter_tick(DT)
	one.place(home, one.rotation.y)
	_gate("T8", cam != null and poses["near"] == 60 and int(poses["far"]) in range(15, 31) and int(poses["behind"]) in range(2, 8) and poses["far, a foe up"] == 60 and poses["turned to"] == 1,
		"at peace he is posed as often as he is seen, in a fight every step, and at once when the eye turns to him", str(poses))

	var act := master["actor"] as EncounterActor
	enc.set_duelist_present(false)              # he comes to his post anew, whatever the hour of this journey
	enc.set_duelist_present(true)
	var before := act.bares_blade() or not act.visible
	master["spar_active"] = true
	await _wait(2.5)
	var at_it := act.bares_blade()
	master["spar_active"] = false
	for i in 150:                    # the encounter's own step for him, with the yard kept his for as long as that takes
		enc.set_duelist_present(true)
		enc._tick_humanoid_fighter(master, DT, [])
	_gate("T4", not before and at_it and not act.bares_blade(), "the drill master draws for a bout and puts it away after it", "%s %s %s" % [before, at_it, act.bares_blade()])

	var cp := life.party(v)
	var cid := String(one.get_meta(&"companion_id"))
	cp.recruit_gate = Callable()
	var res: Dictionary = v.session.call(&"submit_sim_command", v.local_slot, &"recruit_companion", {"companion_id": cid})
	life._join_band(v, cp, v.local_slot, cid, cid)
	var calmed := 0                  # the bout beside him has put the player on guard: until that is over a follower rightly is too
	for i in 60:
		await _wait(0.5)
		calmed = 0 if v.player_actor.anim.ready else calmed + 1
		if calmed >= 8:
			break
	var fol := ValleyWarBand.of(v).body_of(v.local_slot, cid).get("actor") as EncounterActor
	if fol == null:
		_gate("T5", false, "a companion joins", str(res))
		return
	var calm := not fol.bares_blade()
	var pc := v.player_actor
	var up := false
	for i in 90:                    # the player on guard, whatever the player's own readiness says between two frames
		pc.anim.ready = true
		ValleyWarBand.of(v).tick(DT)
		up = up or fol.bares_blade()
	pc.anim.ready = false
	var wb := ValleyWarBand.of(v)
	var bd := wb.body_of(v.local_slot, cid)
	var m := wb.band().member(v.local_slot, cid)
	var at: Vector3 = bd["pos"]
	var foe := {"id": "nobody", "aggro": true, "pos": at + Vector3(9.0, 0.0, 0.0), "radius": 0.45}      # near, out of a holder's reach
	var held := []
	for foes: Array in [[], [foe], []]:
		for i in 150:
			pc.anim.ready = false
			wb._tick_member(wb.band(), v.local_slot, bd, m, [at, 0.0], DT, foes, [], at + Vector3(2.0, 0.0, 0.0), "hold", false)
		held.append([fol.bares_blade(), fol.anim.shield_raised])
	_gate("T7", held[0] == [false, false] and held[1][0] and held[2] == [false, false], "a band that holds has its arms put away until a foe is up near it", str(held))
	_gate("T5", calm and up, "a companion keeps it put away beside a player at peace and draws with them", "calm %s, drawn %s, the player at ease for %d half seconds" % [calm, up, calmed])
