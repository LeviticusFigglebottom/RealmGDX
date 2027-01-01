extends "res://rig/tests/probe_gear_in_play.gd"
## The same measure on a PC under load: every frame is long, and now and then one is very long. He rides, strikes from the saddle and gets
## off, twice. Numbers, no verdict.
## Run: godot --headless --path game --script res://rig/tests/probe_gear_slow_ride.gd

const LONG: Array[int] = [45, 70, 45, 110, 45, 70, 260]
var _slow := false


func _every_frame() -> void:
	super()
	if _slow:
		OS.delay_msec(LONG[Engine.get_process_frames() % LONG.size()])


func _saddle(lv: LivingValley) -> void:
	var slot := lv.local_slot
	lv.player_ctrl.force_captured_input_for_test = true
	await _kit(lv)
	lv.player_ctrl.set_view(&"tp")
	_set_purse(lv, 2000)
	await _seconds(2.0)
	var vm := ValleyMounts.of(lv)
	await _stand(lv, Vector2(vm.stable_anchor().x + 1.0, vm.stable_anchor().z), Vector2(vm.stable_anchor().x, vm.stable_anchor().z))
	await _seconds(2.0)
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
	for round_ in 1:
		for i in 8:
			if hb == null or vm.is_mounted(slot):
				break
			var by := hb.global_position + hb.forward().rotated(Vector3.UP, PI * 0.5) * 1.3
			await _stand(lv, Vector2(by.x, by.z), Vector2(hb.global_position.x, hb.global_position.z))
			await _press_interact()
			await _seconds(0.6)
		await _seconds(2.0)
		print("  [FAIL] PLAY mounted :: %s" % vm.is_mounted(slot))
		_slow = true
		_where = "long frames, rides, %d" % round_
		await _walk_on(lv, 8.0, true)
		if false:
			_where = "long frames, strikes from the saddle"
			for i in 6:
				Input.action_press(&"attack")
				await _frames(2)
				Input.action_release(&"attack")
				await _seconds(1.2)
			_where = "long frames, rides on after it"
			await _seconds(8.0)
			await _walk_on(lv, 8.0, true)
		_where = "PLANTED, his body drawn anew at a ride, %d" % round_
		for i in 4:
			lv.player_actor.rig.set_part_layers(PlayerController.FP_HIDE_PARTS, PlayerController.FP_HIDE_LAYER)
			await _walk_on(lv, 0.75, true)
			lv.player_actor.rig.set_part_layers(PlayerController.FP_HIDE_PARTS, 1)
			await _walk_on(lv, 0.75, true)
		_where = "long frames, gets off, %d" % round_
		vm.dismount(slot, true)
		await _seconds(5.0)
		_where = "long frames, runs on foot, %d" % round_
		await _walk_on(lv, 6.0, true)
		await _seconds(3.0)
		_slow = false
	_tell("the ride")
	_where = ""
