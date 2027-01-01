extends "res://scenes/valley/n/tests/test_valley_saddle.gd"
## Sword, heater shield and dagger through what a player does in the valley: walks, runs, goes in at the inn's door, talks, sleeps, gets on,
## rides, gets off, saves and loads. In every frame, as it would be drawn (TickSmooth on): how far what hangs on him is from where its
## place on his drawn trunk is ("off"), and how far behind his trunk the board hangs ("behind"). Of others about him the board alone.
## Numbers, no verdict: every line is a FAIL line, or it does not come back from the runners.
## Run: godot --headless --path game --script res://rig/tests/probe_gear_in_play.gd

const HANGS: Array[StringName] = [&"arms_back", &"stow_back", &"arms_back_l", &"shield_back", &"arms_hip", &"stow_hip", &"arms_hip_r"]
var _where := ""
var _most := {}                     # doing, place -> [off, behind, what]
var _others := {}
var _saw := {}                      # doing -> [frames, on TickSmooth's list, moved by it, his skin in the list, the near body, most it moved him]: is there anything to see


func _ride() -> void:
	TickSmooth.on = true
	process_frame.connect(_every_frame)


func _every_frame() -> void:
	var lv := _valley()
	if lv == null or _where == "" or lv.player_actor == null or not is_instance_valid(lv.player_actor) or lv.player_actor.rig == null:
		return
	var a := lv.player_actor
	var rig := a.rig
	if rig.skins.is_empty() or not rig.is_inside_tree():
		return
	var b: TickSmooth.Body = TickSmooth._me._bodies.get(a.get_instance_id()) if TickSmooth._me != null else null
	var listed := {}
	var move := Transform3D.IDENTITY
	if b != null:
		TickSmooth._me._put(b)
		move = TickSmooth._step(b) * a.global_transform.affine_inverse()
		for e: Array in b.list:
			if is_instance_valid(e[0]):
				listed[(e[0] as Node).get_instance_id()] = int(e[1])
	var c: Array = _saw.get_or_add(_where, [0, 0, 0, 0, 0, 0.0])
	c[0] += 1
	c[1] += int(b != null)
	c[2] += int(move.origin.length() > 0.001 or not move.basis.is_equal_approx(Basis.IDENTITY))
	c[3] += int(listed.has(rig.skins[0].get_instance_id()))
	c[4] += int(rig._full)
	c[5] = maxf(c[5], (move * a.global_position).distance_to(a.global_position))
	for place in HANGS:
		var at := rig.sockets.get(place) as Node3D
		if at == null or not is_instance_valid(at) or at.get_child_count() == 0:
			continue
		var bone := at.get_parent() as Node3D
		var i := rig._bone_list.find(bone)
		if i < 0:
			continue
		var skel: Transform3D = rig._put.get(i, rig._fb.call(&"last_set", i) if rig._fb != null else Transform3D.IDENTITY)
		var skin := (move if listed.has(rig.skins[0].get_instance_id()) else Transform3D.IDENTITY) * rig.skins[0].global_transform * skel
		for m: MeshInstance3D in at.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null:
				continue
			var has := bone.global_transform.affine_inverse() * m.global_transform
			var mid := m.mesh.get_aabb().get_center()
			var x := m.global_transform
			if listed.has(m.get_instance_id()):
				var on: int = listed[m.get_instance_id()]
				if on >= 0:
					x = rig.global_transform * rig.drawn_bone(on) * rig._bone_list[on].global_transform.affine_inverse() * x
				x = move * x
			_note("%s, %s" % [_where, place], (skin * has * mid).distance_to(x * mid), -(has * mid).z, "%s%s%s, %.1f m/s" % [m.get_parent().name, "" if listed.has(m.get_instance_id()) else ", not listed",
				"" if listed.has(rig.skins[0].get_instance_id()) else ", skin not listed", a.velocity.length()], _most)
	if Engine.get_process_frames() % 10 == 0:
		for n: Node in get_nodes_in_group(VoxelRig.GROUP):
			var r := n as VoxelRig
			if r == null or r == rig:
				continue
			for place: StringName in [&"shield_back", &"arms_back"]:
				var at := r.sockets.get(place) as Node3D
				if at == null or not is_instance_valid(at):
					continue
				for it: Node in at.get_children():
					var m := it.find_child("Mesh", true, false) as MeshInstance3D
					if m != null and m.mesh != null:
						var has := (at.get_parent() as Node3D).global_transform.affine_inverse() * m.global_transform
						_note(String(place), 0.0, -(has * m.mesh.get_aabb().get_center()).z, "%s %s" % [r.get_parent().name, it.get_meta(&"archetype", it.get_meta(&"shield_kind", it.name))], _others)


func _note(key: String, off: float, behind: float, what: String, into: Dictionary) -> void:
	var w: Array = into.get_or_add(key, [-INF, "", -INF, INF, ""])
	if off > w[0]:
		w[0] = off
		w[1] = what
	if behind > w[2]:
		w[2] = behind
		w[4] = what
	w[3] = minf(w[3], behind)


func _tell(what: String) -> void:
	for k: String in _most:
		var w: Array = _most[k]
		print("  [FAIL] PLAY %s :: off %.1f cm (%s); behind his trunk %.1f to %.1f cm" % [k, w[0] * 100.0, w[1], w[3] * 100.0, w[2] * 100.0])
	for k: String in _others:
		print("  [FAIL] PLAY others till %s, %s :: behind the trunk %.1f to %.1f cm (%s)" % [what, k, _others[k][3] * 100.0, _others[k][2] * 100.0, _others[k][4]])
	_most.clear()
	for k: String in _saw:
		print("  [FAIL] PLAY saw, %s :: %d frames, smoothed %d, moved by it %d (at most %.1f cm), his skin in the list %d, the near body %d" % [k, _saw[k][0], _saw[k][1], _saw[k][2], _saw[k][5] * 100.0, _saw[k][3], _saw[k][4]])
	_saw.clear()


func _kit(lv: LivingValley) -> void:
	lv.action_equip_weapon_in_slot(2, "rondel_dagger", "steel", "")
	lv.action_equip_weapon_in_slot(1, "arming_sword", "steel", "")
	lv.weapon_loadout.equip_shield(1, "heater_shield")
	lv.action_select_weapon_slot(2)
	await _frames(4)
	lv.action_select_weapon_slot(1)
	await _frames(4)
	var sh := lv.player_actor.rig.held(&"weapon_l")
	print("  [FAIL] PLAY kit :: left hand %s, right %s" % [sh.get_meta(&"shield_kind", "?") if sh != null else "nothing", lv.player_actor.rig.held(&"weapon_r")])


func _walk_on(lv: LivingValley, secs: float, fast := false) -> void:
	Input.action_press(&"move_forward")
	if fast:
		Input.action_press(&"sprint")
	for i in int(secs * 4.0):
		lv.player_ctrl.cam_yaw += 0.12
		await _seconds(0.25)
	_release_keys()


func _saddle(lv: LivingValley) -> void:
	var slot := lv.local_slot
	await _kit(lv)
	lv.player_ctrl.set_view(&"tp")
	_set_purse(lv, 2000)
	_where = "stands, puts it away"
	await _seconds(12.0)
	_where = "walks and runs"
	await _walk_on(lv, 5.0)
	await _walk_on(lv, 5.0, true)
	await _seconds(4.0)
	_where = "changes view"
	for i in 4:
		lv.player_ctrl.set_view(&"fp" if i % 2 == 0 else &"tp")
		await _walk_on(lv, 2.0, true)
	var e: Dictionary = lv.world.landscape.tavern_entry
	var o := e["outside"] as Vector3
	var n := e["inside"] as Vector3
	_where = "in at the inn's door"
	lv.world.teleport_player(lv.player_actor, o + Vector3.UP * 0.1)
	await _seconds(6.0)
	_look(lv, Vector2(n.x - o.x, n.z - o.z))
	Input.action_press(&"move_forward")
	await _seconds(3.0)
	_release_keys()
	await _seconds(6.0)
	_where = "talks"
	await _press_interact()
	await _seconds(4.0)
	print("  [FAIL] PLAY talk :: a card is open %s" % lv._is_any_modal_open())
	var esc := InputEventAction.new()
	esc.action = &"ui_cancel"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _seconds(4.0)
	_where = "sleeps"
	print("  [FAIL] PLAY sleep :: %s" % str(lv.action_rest_tavern()).left(120))
	await _seconds(10.0)
	await _walk_on(lv, 3.0)
	_tell("the night")
	_where = "at the stable"
	var vm := ValleyMounts.of(lv)
	await _stand(lv, Vector2(vm.stable_anchor().x + 1.0, vm.stable_anchor().z), Vector2(vm.stable_anchor().x, vm.stable_anchor().z))
	await _seconds(8.0)
	await _press_interact()
	vm._on_card_choice("buy")
	await _frames(2)
	if vm._card == null or not vm._card.is_open():
		await _press_interact()
	vm._on_card_choice("saddle")
	await _frames(4)
	if vm._card != null and vm._card.is_open():
		vm._on_card_choice("leave")
	var hb := vm.body(slot)
	for round_ in 2:
		_where = "gets on, %d" % round_
		for i in 8:
			if hb == null or vm.is_mounted(slot):
				break
			var by := hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3
			await _stand(lv, Vector2(by.x, by.z), Vector2(hb.global_position.x, hb.global_position.z))
			await _press_interact()
			await _seconds(0.6)
		await _seconds(3.0)
		print("  [FAIL] PLAY mounted :: %s" % vm.is_mounted(slot))
		_where = "rides, %d" % round_
		await _walk_on(lv, 8.0)
		await _walk_on(lv, 12.0, true)
		_where = "gets off, %d" % round_
		vm.dismount(slot, true)
		await _seconds(6.0)
		await _walk_on(lv, 4.0, true)
		await _seconds(3.0)
	_tell("the ride")
	_where = ""
	lv = await _save_and_continue()
	if lv == null:
		return
	_where = "loaded"
	await _seconds(10.0)
	lv.player_ctrl.set_view(&"tp")
	await _walk_on(lv, 6.0, true)
	await _seconds(6.0)
	var sh := lv.player_actor.rig.held(&"weapon_l")
	print("  [FAIL] PLAY kit after the load :: %s" % (sh.get_meta(&"shield_kind", "?") if sh != null else "nothing"))
	_tell("the load")
	_where = ""
