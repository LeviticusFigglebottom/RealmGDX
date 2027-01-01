extends SceneTree
## The drill yard's wooden arms at arm's length, in the real valley: a recruit's practice sword (before: the old prop of 1/16 m
## blocks, in the same fist), the recruits in their line, whoever drills them, the rack, and the hero's loan in both views.
##   godot --path game --fixed-fps 60 --script res://tools/combat_anim/practice_arms.gd -- out=<dir>
## A window (gdrun.sh -w). Writes <dir>/<name>.jpg.

const RES := Vector2i(1280, 720)

var _out := "user://practice_arms"
var _lv: Node
var _cam: Camera3D


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	_main.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg("%s/%s.jpg" % [_out, name], 0.92)
	print("PRACTICE ", name)


func _look(from: Vector3, at: Vector3, name: String, n := 25) -> void:
	_cam.make_current()
	_cam.look_at_from_position(from, at)
	await _wait(n)
	_cam.make_current()
	await _shot(name)


func _main() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("practice_arms: needs a real window")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(_out)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	root.add_child(_lv)
	await _wait(150)
	var pc: PlayerController = _lv.get("player_ctrl")
	pc.input_enabled = false
	_lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(RES)
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	_lv.get("atmosphere_rig").call("set_hour", 10.0, true)
	var world: Node = _lv.get("world")
	var hero: RigActor = _lv.get("player_actor")
	var yard: Vector3 = ((world.call("get_combat_anchors") as Dictionary)["village_training_yard"] as Dictionary)["center"]
	world.call("teleport_player", hero, yard + Vector3(1.0, 0.1, 1.5))
	await _wait(120)
	_cam = Camera3D.new()
	_cam.fov = 50.0
	_cam.near = 0.03
	root.add_child(_cam)
	var recruits := root.find_children("Recruit_*", "", true, false)
	print("PRACTICE recruits ", recruits.size())
	if not recruits.is_empty():
		var r := recruits[0] as CrowdRig
		var f := r.global_basis.z
		var s := r.global_basis.x
		var fine := r.held(&"weapon_r")
		var hand := (r.bones[&"hand_r"] as Node3D).global_position
		var old := AiVoxelModels.make("waster")
		for pass_no in 2:
			if pass_no == 0:
				r.hold(&"weapon_r", old)
			else:
				r.hold(&"weapon_r", AiProps.make_prop(&"waster"))
			await _wait(3)
			var held := r.held(&"weapon_r")
			var was := 0.0
			for i in 400:                                 # the moment of his drill when the fist stands before his chest
				await process_frame
				hand = (r.bones[&"hand_r"] as Node3D).global_position
				var up := hand.y - r.global_position.y
				if up > 0.95 and up < 1.2 and up < was:
					break
				was = up
			paused = true
			var c := held.global_transform * (Vector3(0, 0.3, 0) if pass_no == 1 else Vector3(0, 0, 0.3))
			await _look(c + f * 0.95 - s * 0.5 + Vector3(0, 0.2, 0), c, "%s_recruit" % ["before", "after"][pass_no], 6)
			paused = false
		var mid := Vector3.ZERO
		for q: Node in recruits:
			mid += (q as Node3D).global_position / float(recruits.size())
		await _look(mid + f * 3.0 + s * 0.8 + Vector3(0, 1.6, 0), mid + Vector3(0, 1.0, 0), "after_line")
		print("PRACTICE fine ", fine != null)
	var m := root.find_child("Stand_drill_master*", true, false) as CrowdRig
	if m != null and m.held(&"weapon_r") != null:
		var h := m.held(&"weapon_r") as Node3D
		await _look(h.global_position + m.global_basis.z * 1.3 - m.global_basis.x * 0.5 + Vector3(0, 0.4, 0), h.global_position, "after_drill_master")
	else:
		print("PRACTICE no drill master by the ring")
	var rack := yard + Vector3(4.0, 0.9, 4.3)
	await _look(rack + Vector3(-0.5, 0.75, -1.7), rack, "after_rack", 60)
	var g: Variant = _lv.get("valley_gear").gear
	for it: ItemModel in g.ledger.list_items(_lv.local_slot):
		if GearCatalog.kind(it) in [&"weapon", &"shield"]:
			g.ledger.remove_item(_lv.local_slot, it.item_id)
	print("PRACTICE lent ", _lv.get("valley_gear").lend_practice_arms("Ser Aldric"))
	for it: ItemModel in g.ledger.list_items(_lv.local_slot):
		if it.display_name == "wooden waster":
			g.equip(it.item_id)
	await _wait(90)
	print("PRACTICE held ", GearHolds.model(hero.weapon))
	hero.fsm.set_block(true)
	await _wait(50)
	if is_instance_valid(hero.weapon):
		var c := hero.weapon.global_position
		await _look(c + hero.global_basis.z * 2.0 - hero.global_basis.x * 0.9 + Vector3(0, 0.3, 0), c, "after_loan_body")
	_cam.clear_current(true)
	pc.set_view(&"fp")
	await _wait(60)
	await _shot("after_loan_first_person")
	quit()
