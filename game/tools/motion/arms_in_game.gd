extends SceneTree
## Lane prod-motion: the hero in the real valley, seen by the game's own camera behind him: is he one body with a weapon in hand?
##   godot --path game --fixed-fps 60 --script res://tools/motion/arms_in_game.gd -- out=<dir> [body=fem|masc] [worn=,mail+cloak,plate+cloak] [kit=...]
## <body>_<worn>_<kit>.jpg: on guard, the blow raised, the blow landing (a bow: drawn up, level, down), each from the camera behind
## him, from before him and from his right.

const Sheet := preload("res://tools/motion/stand_sheet.gd")
const KITS := ["arming_sword+kite_shield", "ash_spear", "halberd", "recurve_bow", "unarmed"]
const POST := Vector3(-2.625, 0.0, -2.6875)      # the training yard's timber post, from its middle


func _initialize() -> void:
	_run.call_deferred()


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var args := {"out": "user://arms_in_game", "body": "masc", "worn": ",mail+cloak,plate+cloak", "kit": ",".join(KITS)}
	for s: String in OS.get_cmdline_user_args():
		args[s.get_slice("=", 0)] = s.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(String(args.out))
	var look := {"body": args.body, "build": "broad" if args.body == "masc" else "lean", "height": "average", "skin": "tan" if args.body == "fem" else "olive",
		"hair": {"style": "braid" if args.body == "fem" else "cropped", "colour": "black"}, "beard": {"style": "none"}}
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	var cfg: Dictionary = lv.get("session_config") if lv.get("session_config") is Dictionary else {}
	cfg["creator"] = {"appearance": look, "derived": {"dress": "plain"}}
	lv.set("session_config", cfg)
	root.add_child(lv)
	await _wait(150)
	var pc: PlayerController = lv.get("player_ctrl")
	var a: RigActor = lv.get("player_actor")
	pc.input_enabled = false
	lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	lv.get("atmosphere_rig").call("set_hour", 11.0, true)
	var world: Variant = lv.get("world")
	var yard: Dictionary = (world.call("get_combat_anchors") as Dictionary).get("village_training_yard", {})
	var at: Vector3 = (yard.get("center", Vector3(34.0, 0.0, 16.0)) as Vector3) + POST + Vector3(1.6, 0, 1.9)
	world.call("teleport_player", a, Vector3(at.x, float(world.call("ground_y_at", at.x, at.z)) + 0.4, at.z))
	print("ARMS IN GAME: body ", (a.rig.desc.get("figure", a.rig.desc.get("look", {}))) if a.rig != null else "none")
	pc.set_view(&"tp")
	pc.cam_pitch = -0.08
	for worn: String in String(args.worn).split(","):
		var kit := {}
		for k: String in worn.split("+", false):
			for base: String in Sheet.WORN[k]:
				if kit.is_empty():
					kit = {"pieces": {}}
					WornLook._lay(kit, GearCatalog.doc().get("body", {}))
				WornLook._lay(kit, (GearCatalog.doc().get("gear_look", {}) as Dictionary).get(base, {}))
		var was := a.rig.figure
		while not WornLook.dress(a.rig, kit):
			await process_frame
		for i in 600:
			await process_frame
			if a.rig.figure != was and a.rig._job == null and a.rig._full:
				break
		for arch: String in String(args.kit).split(","):
			if arch == "unarmed":        # put away what he holds: its own key once more
				var g: Object = lv.get("valley_gear").gear
				if g.in_hand() != null:
					lv.call("action_press_quick", int(g.quick_cell_of(g.in_hand().item_id)))
			else:
				lv.call("action_equip_weapon_in_slot", 2, arch.get_slice("+", 0), "steel", arch.get_slice("+", 1) if arch.contains("+") else "")
				lv.call("action_select_weapon_slot", 1)
				await _wait(20)
				lv.call("action_select_weapon_slot", 2)
			await _wait(70)
			var cells: Array[Image] = []
			a.face_yaw = PI
			pc.cam_yaw = 0.0
			for from: float in [0.0, 180.0, 90.0]:
				_from = from
				await _wait(30)
				if arch.contains("bow"):
					a.vitals.stamina = a.vitals.max_stamina
					a.fsm.begin_attack(&"right", true)
					for p: float in [0.35, 0.0, -0.35]:
						pc.cam_pitch = p
						await _wait(50 if p > 0.3 else 25)
						cells.append(await _shot(a, pc))
					pc.cam_pitch = -0.08
					a.fsm.release_attack()
					await _wait(60)
					continue
				a.command(&"block", {"on": true})
				await _wait(30)
				cells.append(await _shot(a, pc))
				a.command(&"block", {"on": false})
				await _wait(12)
				for heavy: bool in [true, false]:
					a.vitals.stamina = a.vitals.max_stamina
					a.fsm.begin_attack(&"right" if heavy else &"left", heavy, heavy)
					var to: int = ActionFSM.State.WINDUP if heavy else ActionFSM.State.ACTIVE
					for i in 90:
						await process_frame
						if a.fsm.state == to and (not heavy or i > 40):
							break
					cells.append(await _shot(a, pc))
					if heavy:
						a.fsm.release_attack()
					await _wait(70)
			var sheet := Image.create(3 * 640, 3 * 640, false, Image.FORMAT_RGB8)
			for n in cells.size():
				sheet.blit_rect(cells[n], Rect2i(0, 0, 640, 640), Vector2i((n % 3) * 640, (n / 3) * 640))
			var name := "%s_%s_%s" % [args.body, worn.replace("+", "_") if worn != "" else "shirt", arch.get_slice("+", 0)]
			sheet.save_jpg("%s/%s.jpg" % [args.out, name], 0.9)
			print("arms in game ", name)
	quit()


var _from := 0.0                                 # degrees round him from the game's camera
var _own: Camera3D


## The picture on his screen, cut out round his trunk.
func _shot(a: RigActor, pc: PlayerController) -> Image:
	var mid_at := (a.rig.bones[&"torso"] as Node3D).global_position + Vector3(0, 0.25, 0)
	var cam := pc.cam
	if _from != 0.0:
		if _own == null:
			_own = Camera3D.new()
			_own.fov = 40.0
			root.add_child(_own)
		_own.look_at_from_position(mid_at + a.global_basis.orthonormalized() * Vector3(-sin(deg_to_rad(_from)), 0.12, -cos(deg_to_rad(_from))) * 2.6, mid_at)
		_own.make_current()
		cam = _own
	await process_frame
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	var mid := cam.unproject_position(mid_at)
	pc.cam.make_current()
	var k := float(im.get_width()) / float(root.get_visible_rect().size.x)
	var side := int(560 * im.get_height() / 1080.0)
	var from := Vector2i(clampi(int(mid.x * k) - side / 2, 0, im.get_width() - side), clampi(int(mid.y * k) - side / 2, 0, im.get_height() - side))
	var cut := im.get_region(Rect2i(from, Vector2i(side, side)))
	cut.resize(640, 640, Image.INTERPOLATE_LANCZOS)
	return cut
