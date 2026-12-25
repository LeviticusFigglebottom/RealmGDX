extends SceneTree
## Scenes lane, round eight: the vault's voxels take InteriorView's cut (Dungeon.use_interior_view). With no view the
## vault's own material is untouched (the cut stays 0, so the look is as before); with a view in, its cut, hero and foe
## drive the voxel shader's CanopyFade test at the interior's radius; out again, the cut is 0. Headless, ~1 min.
##   godot --headless --path game --script res://scenes/dungeon/tests/test_vault_interior_cut.gd

var _passed := 0
var _failed := 0


func _ok(tag: String, cond: bool, detail: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS][%s] %s" % [tag, detail])
	else:
		_failed += 1
		printerr("  [FAIL][%s] %s" % [tag, detail])
		print("  [FAIL][%s] %s" % [tag, detail])


func _initialize() -> void:
	call_deferred(&"_run")


func _run() -> void:
	print("== test_vault_interior_cut ==")
	var d: Node = load("res://scenes/dungeon/dungeon.tscn").instantiate()
	d.set("player_session_override", 1)
	root.add_child(d)
	var t0 := Time.get_ticks_msec()            # wait on the vault's hero (a cap, not a clock)
	while d.get("vault_hero") == null and Time.get_ticks_msec() - t0 < 90000:
		await process_frame
	for i in 10:
		await process_frame
	var mat: ShaderMaterial = d.get("_mat_voxel")
	var hero: RigActor = d.get("vault_hero")
	_ok("setup", mat != null and hero != null, "the vault's voxel material and its hero")
	if mat == null or hero == null:
		_finish(d)
		return
	_ok("same_shader", mat.shader != null and mat.shader.resource_path == "res://shaders/voxel.gdshader",
		"the vault draws with its own voxel shader (%s)" % (mat.shader.resource_path if mat.shader else "none"))
	_ok("off_untouched", float(mat.get_shader_parameter(&"canopy_cut") if mat.get_shader_parameter(&"canopy_cut") != null else 0.0) == 0.0,
		"no view: the cut is 0, the look as before")
	var v := InteriorView.new()
	d.call(&"use_interior_view", v)
	var feet := hero.global_position
	var foe := feet + Vector3(1.2, 1.0, 0.0)
	v.follow(feet, true, 0.0, 0.0, foe)            # the controller's call each frame; dt 0: at once
	await process_frame
	await process_frame
	var cut := float(mat.get_shader_parameter(&"canopy_cut"))
	var h: Vector3 = mat.get_shader_parameter(&"canopy_hero")
	var foes: Variant = mat.get_shader_parameter(&"canopy_foes")
	var f0 := Vector4.ZERO
	if foes is PackedVector4Array and (foes as PackedVector4Array).size() > 0:
		f0 = (foes as PackedVector4Array)[0]
	var r: Vector2 = mat.get_shader_parameter(&"canopy_radius")
	_ok("on_cut", is_equal_approx(cut, 1.0), "with the view in: cut %.2f" % cut)
	_ok("on_bodies", h.distance_to(feet + Vector3(0, 1, 0)) < 0.01 and Vector3(f0.x, f0.y, f0.z).distance_to(foe) < 0.01 and f0.w > 0.5,
		"the hero's chest and the foe drive it (%s, %s)" % [str(h), str(f0)])
	_ok("on_radius", r.is_equal_approx(Vector2(0.45, 0.75)), "at the interior's radius %s" % str(r))
	var trunk := float(mat.get_shader_parameter(&"canopy_trunk_m"))
	_ok("on_floor_kept", absf(trunk - (feet.y - (d as Node3D).global_position.y + 0.15)) < 0.01, "nothing at his feet is cut (from %.2f m)" % trunk)
	v.follow(feet, false, 0.0)
	d.call(&"use_interior_view", null)
	await process_frame
	_ok("off_again", float(mat.get_shader_parameter(&"canopy_cut")) == 0.0, "view out: the cut is 0 again")
	_finish(d)


func _finish(d: Node) -> void:
	if d != null and is_instance_valid(d):
		if d.has_method(&"prepare_for_teardown"):
			d.call(&"prepare_for_teardown")
		d.queue_free()
	await process_frame
	await process_frame
	print("test_vault_interior_cut: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
