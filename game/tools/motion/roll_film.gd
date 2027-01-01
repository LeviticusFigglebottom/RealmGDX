extends "res://tools/motion/ride_probe.gd"
## The roll in the real valley as the player sees it, through his own lens and by his own keys: with sword and shield and with the great
## axe; ahead, aside and back, and ahead in first person. Then a roll asked for with no breath left, with the HUD on.
##   godot --path game --fixed-fps 60 --script res://tools/motion/roll_film.gd -- out=<dir> [parts=roll|ride]
## Last, he rides: trot and canter up a hill and down it.
## <dir>/<gear>_<way>_<nnn>.jpg, every second frame, from the press on; <dir>/breath_<nn>.jpg

const GEAR := {"sword_shield": ["arming_sword", "heater_shield"], "great_axe": ["great_dane_axe", ""]}
const WAYS := {"ahead": &"move_forward", "aside": &"move_right", "back": &"move_back", "fp_ahead": &"move_forward"}
const TAKE := 56                      # frames

var _seen := DisplayServer.get_name() != "headless"      # (headless: a rehearsal, no pictures)


func _root() -> void:
	if "parts=ride" in OS.get_cmdline_user_args():
		await _hill()
		return
	var way := _found("level", 0.0)
	var pc: PlayerController = lv.player_ctrl
	var act: RigActor = lv.player_actor
	for g: String in GEAR:
		await _arm(g)
		for w: String in WAYS:
			if g == "great_axe" and w == "fp_ahead":      # (one first person is enough: the hands are hid)
				continue
			await _ready_at(way, &"fp" if w.begins_with("fp") else &"tp")
			if _holds(g):
				await _press(WAYS[w], "%s_%s" % [g, w], TAKE)
	await _laden()
	await _ready_at(way, &"tp")
	await _press(&"move_forward", "mail_ahead", TAKE)
	await _ready_at(way, &"tp")
	for n: Node in root.find_children("*", "ValleyHUD", true, false):
		(n as CanvasLayer).visible = true
	act.vitals.stamina = 2.0
	await _press(&"move_forward", "breath", 36)
	for n: Node in root.find_children("*", "ValleyHUD", true, false):
		(n as CanvasLayer).visible = false
	if not "parts=roll" in OS.get_cmdline_user_args():
		await _hill()


## The rider at the trot and the canter, uphill and down, two and a half seconds each: from beside him, the lens on the hill's own line
## (what goes up and down against it is he). <dir>/ride_<gait>_<way>_<nnn>.jpg, every second frame
func _hill() -> void:
	var hb := _bramble()
	await _mount(hb)
	await _frames(120)
	var pc: PlayerController = lv.player_ctrl
	for w: Array in [["up", _found("up", 0.22)], ["down", _found("down", -0.22)]]:
		var way: Array = w[1]
		if way.is_empty():
			print("  ride %s: no such slope" % w[0])
			continue
		for gait: String in ["trot", "canter"]:
			var a: Vector2 = way[0]
			var yaw := float(way[1])
			var spare: bool = gait == "canter" and w[0] == "down"      # (winded she keeps to the canter; uphill the hill sees to that)
			hb.winded = spare
			hb.stamina = 45.0 if spare else 100.0
			hb.place(_ground(a.x, a.y), yaw)
			hb.speed = MountData.gait_speed(StringName(gait))
			_keys([&"move_forward"] if gait == "trot" else [&"move_forward", &"sprint"])
			hb.sprint_t = 5.0
			for i in 40:
				pc.cam_yaw = yaw + PI
				await process_frame
			var side := _clear(hb.global_position + hb.forward() * 6.0 + Vector3(0, 1.3, 0), yaw + PI * 0.5, 5.2, 0.1)
			var y := TickSmooth.at(hb).origin.y
			var over := 0.0
			for i in 150:
				pc.cam_yaw = yaw + PI
				await process_frame
				var at := TickSmooth.at(hb).origin
				var g := 0.0
				for k in 7:
					var q := at + hb.forward() * (float(k) - 3.0) * 0.8
					g += lv.world.ground_y_at(q.x, q.z) / 7.0
				y = lerpf(y, g, 0.08) if absf(g - y) < 1.5 and i > 0 else g
				over = maxf(over, absf(at.y - g))
				_look(Vector3(at.x, y + 1.4, at.z), side, 5.2, 0.1, 42.0)
				if i % 2 == 0 and _seen:
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_jpg(_out.path_join("ride_%s_%s_%03d.jpg" % [gait, w[0], i / 2]), 0.85)
			print("  at %.0f s ride %s %s: %.1f m/s %s, she at most %.2f m from the ground under her" % [Time.get_ticks_msec() / 1000.0, gait, w[0], hb.speed, hb.gait, over])
	_keys([])
	ValleyMounts.of(lv).dismount(lv.local_slot, true)
	await _frames(10)


## The run of this steepness; the search over the whole basin takes long, so what a rehearsal found is kept beside the pictures.
func _found(what: String, grade: float) -> Array:
	print("  at %.0f s: %s" % [Time.get_ticks_msec() / 1000.0, what])
	var f := _out.path_join("ways.cfg")
	var kept := ConfigFile.new()
	kept.load(f)
	if not kept.has_section_key("ways", what):
		kept.set_value("ways", what, _run_of(grade))
		kept.save(f)
	return kept.get_value("ways", what)


## Through his own things (PlayerGear): what the loadout alone is given, his quick bar takes back at once.
func _arm(g: String) -> void:
	var cell := 1 + GEAR.keys().find(g)
	lv.action_equip_weapon_in_slot(cell, GEAR[g][0], "steel", GEAR[g][1])
	var own: PlayerGear = lv.valley_gear.gear
	own.equip(int(own.quick(cell).get("item_id", 0)), "main_hand")
	await _frames(90)


## Drawn, and as the row says: the shield on his arm beside the sword, on his back beside the axe (both his hands are on that).
func _holds(g: String) -> bool:
	var act: RigActor = lv.player_actor
	var has: Node3D = act.rig.held(&"weapon_r")
	var off: Node3D = act.rig.held(&"weapon_l")
	var st: Dictionary = lv.weapon_loadout.get_active_loadout()
	var at := String(off.get_parent().name) if off != null else ""
	var ok: bool = has != null and not act.rig.stowed and String(st.get("archetype")) == GEAR[g][0] and off != null and (at == "shield_back") == (GEAR[g][1] == "")
	print("  %s: %s, put away %s, the shield at '%s', the loadout says %s, burden %.2f: %s" % [g, has.name if has != null else &"nothing", act.rig.stowed, at, st.get("archetype"), act.burden(), "as it should be" if ok else "NOT what the row says, no pictures of it"])
	return ok


## Mail and plate on him, bought by nobody: does what he wears reach his roll?
func _laden() -> void:
	var own: PlayerGear = lv.valley_gear.gear
	var salt := 900
	for id: String in ["arm.mail_shirt", "arm.greaves", "arm.open_helm", "arm.bracers"]:
		salt += 1
		var it := GearMaker.make(own.ledger.data, id, {"seed": 7, "person": "film", "year": 1, "tick": 0, "place": "film", "wealth": "middling", "culture": "", "salt": salt})
		if it != null:
			own.equip(int(own.ledger.add_item(lv.local_slot, it).get("item_id", 0)))
	await _frames(90)
	var how := (lv.player_actor as RigActor).dodge_how()
	print("  in mail: burden %.2f, %s" % [(lv.player_actor as RigActor).burden(), how])


## In the middle of the level run, his weapon out, looking along it, going at a walk's pace a moment before.
func _ready_at(way: Array, view: StringName) -> void:
	var pc: PlayerController = lv.player_ctrl
	var yaw := float(way[1])
	var a: Vector2 = way[0] + Vector2(sin(yaw), cos(yaw)) * 12.0
	pc.set_view(view)
	_stand(Vector3(a.x, 0.0, a.y), yaw)
	pc.cam_yaw = yaw + PI
	await _frames(20)
	Input.action_press(&"attack")
	await _frames(3)
	Input.action_release(&"attack")
	await _frames(70)
	lv.player_actor.vitals.stamina = 100.0


func _press(key: StringName, tag: String, n: int) -> void:
	var pc: PlayerController = lv.player_ctrl
	var act: RigActor = lv.player_actor
	var said: Array = []
	var hear := func(what: StringName, waited: float) -> void: said.append([what, waited])
	act.roll_said.connect(hear)
	var yaw := pc.cam_yaw
	Input.action_press(key)
	await _frames(12)
	var from := act.global_position
	Input.action_press(&"dodge")
	var most := 0.0
	for i in n:
		if i == 4:
			Input.action_release(&"dodge")
		pc.cam_yaw = yaw
		await process_frame
		most = maxf(most, act.global_position.distance_to(from))
		if i == 6:
			print("  %s: %s %s, %.2f s, bears %.1f kg, family %s" % [tag, said, act.dodge_how().get("kind"), act.fsm.dodge_time(), act.bears_kg, act.family])
		if i % 2 == 0 and _seen:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg(_out.path_join("%s_%03d.jpg" % [tag, i / 2]), 0.85)
	Input.action_release(key)
	print("  %s: gone %.2f m, at %.0f s" % [tag, most, Time.get_ticks_msec() / 1000.0])
	act.roll_said.disconnect(hear)
	await _frames(20)
