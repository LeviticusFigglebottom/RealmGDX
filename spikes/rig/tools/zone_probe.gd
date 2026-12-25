extends SceneTree
## Probe: which body zone each swing direction lands on (and where), in the test yard.
##   godot --headless --fixed-fps 60 --path spikes/rig --script res://tools/zone_probe.gd [-- heavy] [pitch=-0.5]

var arena: RigArena


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	arena = RigArena.new()
	root.add_child(arena)
	var fam := &"blade"
	var pitch := 0.0
	var crouch := false
	for a in OS.get_cmdline_user_args():
		if a == "heavy":
			fam = &"heavy"
		if a.begins_with("pitch="):
			pitch = float(a.substr(6))
		if a == "crouch":
			crouch = true
	for d: StringName in [&"right", &"left", &"overhead", &"thrust"]:
		for held in [false, true]:
			var p := RigWorld.spawn_player(arena, arena.ground(60, 100, 0.5), PI, arena.mat, arena.glow)
			if fam != p.family:
				p.set_family(fam)
			var dm := RigWorld.spawn_dummy(arena, p.global_position + Vector3(0, 0, -1.05), 0.0, arena.mat, arena.glow, {}, 2, &"")
			p.cam_pitch = pitch
			if crouch:
				Input.action_press(&"crouch")
			for i in 15:
				await physics_frame
			p.hit_dealt.connect(func(info: Dictionary) -> void:
				var inv: Transform3D = dm.global_transform.affine_inverse()
				print("  at hit: base %s tip %s prev %s clip_t %.3f" % [inv * (p.weapon.get_node("Base") as Node3D).global_position, inv * (p.weapon.get_node("Tip") as Node3D).global_position, [inv * (p._seg_prev[0] as Vector3), inv * (p._seg_prev[1] as Vector3)] if not p._seg_prev.is_empty() else [], p.fsm.clip_t]))
			p.fsm.begin_attack(d, held)
			for i in (30 if held else 2):
				await physics_frame
			p.fsm.release_attack()
			for i in 50:
				await physics_frame
			var s := "%s %s [dummy y %.2f p y %.2f]: " % [d, "heavy" if held else "light", dm.global_position.y, p.global_position.y]
			for h: Dictionary in p.hits_log:
				s += "%s at %s (%s) " % [h.zone, h.local_point, h.result]
			if p.hits_log.is_empty():
				s += "MISS"
			print(s)
			Input.action_release(&"crouch")
			p.queue_free()
			dm.queue_free()
			await physics_frame
			await physics_frame
	quit()
