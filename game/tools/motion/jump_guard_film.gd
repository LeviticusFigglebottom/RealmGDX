extends SceneTree
## Lane prod-motion: the hero's jump and his guard in the real valley, by his own camera and from beside him.
##   godot --path game --fixed-fps 60 --script res://tools/motion/jump_guard_film.gd -- out=<dir> [what=jump,guard] [body=masc|fem] [worn=|cloak|mail+cloak] [calm=1 (no fight about)] [kit=unarmed,arming_sword+kite_shield,great_axe]
## jump_<still|run>_<kit>.jpg: a row for each view (his side, behind him as the game shows him, before him, his own eyes), a picture every few ticks from the push to the landing.
## jump_ledge_<kit>.jpg: run off a wall; struck_<hard|dead_light|dead_firm|dead_heavy|dead_behind|dead_side>.jpg (what=struck,deaths).
## guard_<kit>.jpg: the same rows; at rest, ready, guard going up, up, a blow taken on it, after it, and the guard broken.

const Arms := preload("res://tools/motion/stand_sheet.gd")
const VIEWS := ["side", "back", "front", "eyes"]
const TICKS: Array[int] = [2, 6, 12, 18, 23, 28, 34, 40, 45, 49, 58]
const W := 300
const H := 400

var _own: Camera3D
var _calm := false
var _side := ""               # side=right,...: the guard of the directional style; else the plain one


func _initialize() -> void:
	_run.call_deferred()


## Level ground with nothing on it for ten metres round.
func _open_ground(w: ValleyWorld, from: Vector3) -> Vector3:
	var ball := SphereShape3D.new()
	ball.radius = 7.0
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = ball
	for i in 4000:
		var p := from + Vector3.FORWARD.rotated(Vector3.UP, float(i) * 2.399) * (12.0 + 2.2 * sqrt(float(i)))
		p.y = w.ground_y_at(p.x, p.z)
		var flat := true
		for k in 12:
			var e := p + Vector3(sin(k * TAU / 12.0), 0.0, cos(k * TAU / 12.0)) * (3.0 if k % 2 == 0 else 7.0)
			flat = flat and absf(w.ground_y_at(e.x, e.z) - p.y) < 0.12 and not is_finite(w.query_water_y(e)) and w.road_edge_at(e.x, e.z) > 0.5
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3.UP * 7.6)
		if flat and w.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			return p + Vector3.UP * 0.02
	return from


func _wait(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var args := {"out": "user://jump_guard", "what": "jump,guard", "body": "masc", "worn": "", "side": "", "kit": "unarmed,arming_sword+kite_shield,great_axe"}
	for s: String in OS.get_cmdline_user_args():
		args[s.get_slice("=", 0)] = s.get_slice("=", 1)
	_calm = args.has("calm")
	_side = args.side
	DirAccess.make_dir_recursive_absolute(String(args.out))
	var look := {"body": args.body, "build": "broad" if args.body == "masc" else "lean", "height": "average", "skin": "olive", "hair": {"style": "cropped", "colour": "black"}, "beard": {"style": "none"}}
	var lv: Node = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate()
	var cfg: Dictionary = lv.get("session_config") if lv.get("session_config") is Dictionary else {}
	cfg["creator"] = {"appearance": look, "derived": {"dress": "plain"}}
	lv.set("session_config", cfg)
	lv.set("enable_autosave", false)
	root.add_child(lv)
	await _wait(150)
	var pc: PlayerController = lv.get("player_ctrl")
	var a: RigActor = lv.get("player_actor")
	pc.input_enabled = false
	lv.call("set_live_weather", "clear")
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1600, 900))
	MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	lv.get("atmosphere_rig").call("set_hour", 11.0, true)
	var world: ValleyWorld = lv.get("world")
	var at := _open_ground(world, a.global_position)
	world.teleport_player(a, at)
	for c: Node in lv.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	await _wait(60)
	at.y = a.global_position.y
	print("FILM at ", at, ", the stable at ", (lv.get("valley_mounts") as ValleyMounts).stable_anchor() if lv.get("valley_mounts") != null else ValleyMounts.of(lv).stable_anchor(), ", the barrow at ", world.barrow_pos)
	_own = Camera3D.new()
	_own.fov = 42.0
	root.add_child(_own)
	var kit := {}
	for k: String in String(args.worn).split("+", false):
		for base: String in Arms.WORN[k]:
			if kit.is_empty():
				kit = {"pieces": {}}
				WornLook._lay(kit, GearCatalog.doc().get("body", {}))
			WornLook._lay(kit, (GearCatalog.doc().get("gear_look", {}) as Dictionary).get(base, {}))
	if not kit.is_empty():
		while not WornLook.dress(a.rig, kit):
			await process_frame
		await _wait(300)
	if String(args.what).contains("struck"):
		for how: String in (["hard"] if not String(args.what).contains("deaths") else ["dead_light", "dead_firm", "dead_heavy", "dead_behind", "dead_side"]):
			_sheet(await _struck(pc, a, at, how), "%s/struck_%s.jpg" % [args.out, how])
	for arch: String in String(args.kit).split(",", false):
		if arch != "unarmed":
			lv.call("action_equip_weapon_in_slot", 2, arch.get_slice("+", 0), "steel", arch.get_slice("+", 1) if arch.contains("+") else "")
			lv.call("action_select_weapon_slot", 1)
			await _wait(20)
			lv.call("action_select_weapon_slot", 2)
		else:
			var g: Object = lv.get("valley_gear").gear
			if g.in_hand() != null:
				lv.call("action_press_quick", int(g.quick_cell_of(g.in_hand().item_id)))
		await _wait(90)
		print("FILM %s: stance %s, family %s" % [arch, a.anim.weapon_stance, a.family])
		if String(args.what).contains("jump"):
			for how: String in ["still", "run", "ledge"]:
				var rows: Array = []
				for v: String in VIEWS:
					rows.append(await _jump(pc, a, at, v, how))
				_sheet(rows, "%s/jump_%s_%s%s.jpg" % [args.out, how, arch.get_slice("+", 0), "" if args.worn == "" else "_" + String(args.worn).replace("+", "_")])
		if String(args.what).contains("guard") and arch != "unarmed":
			var rows: Array = []
			for v: String in VIEWS:
				rows.append(await _guard(pc, a, at, v))
			_sheet(rows, "%s/guard_%s.jpg" % [args.out, arch.get_slice("+", 0)])
	quit()


func _stand(pc: PlayerController, a: RigActor, at: Vector3, v: String) -> void:
	a.move_dir = Vector3.ZERO
	a.sprint = false
	a.global_position = at
	a.velocity = Vector3.ZERO
	a.face_yaw = PI
	a.rotation.y = PI
	pc.cam_yaw = 0.0
	pc.cam_pitch = -0.05
	pc.set_view(&"fp" if v == "eyes" else &"tp")
	a.vitals.stamina = a.vitals.max_stamina
	a.vitals.hp = a.vitals.max_hp
	a.anim.ready = not _calm
	await _wait(45)


## `ledge`: at a run off a wall of 1.6 m, no key pressed.
func _jump(pc: PlayerController, a: RigActor, at: Vector3, v: String, how: String) -> Array:
	var run := how != "still"
	var block: StaticBody3D = null
	if how == "ledge":
		block = StaticBody3D.new()
		var x := BoxShape3D.new()
		x.size = Vector3(3.0, 1.6, 5.0)
		var c := CollisionShape3D.new()
		c.shape = x
		var m := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = x.size
		m.mesh = bm
		block.add_child(c)
		block.add_child(m)
		root.add_child(block)
		block.global_position = at + Vector3(0, 0.78, 2.3)
	await _stand(pc, a, at + (Vector3(0, 0, 3.5) if how == "run" else Vector3(0, 1.62, 4.0) if how == "ledge" else Vector3.ZERO), v)
	if run:
		a.command(&"move", {"dir": Vector3(0, 0, -1), "sprint": true})
		if how == "run":
			await _wait(40)
	if how == "ledge":
		for i in 200:
			await process_frame
			if not a.is_on_floor():
				break
	else:
		a.command(&"jump")
	var out: Array = []
	for i in TICKS[-1] + 1:
		await process_frame
		if i in TICKS:
			out.append(await _shot(a, pc, v))
	a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
	await _wait(30)
	if block != null:
		block.free()
	return out


## Somebody of the inn's sort struck: staggered by a heavy blow, or killed by it; from beside, from before, from behind.
func _struck(pc: PlayerController, hero: RigActor, at: Vector3, how: String) -> Array:
	var rows: Array = []
	var dies := how != "hard"
	var from := -1.0 if how == "dead_behind" else 1.0          # (he looks at -z; the blow comes from there, or from behind him)
	var way := Vector3(1, 0, 0.1).normalized() if how == "dead_side" else Vector3(0, 0, from)
	pc.set_view(&"tp")
	hero.global_position = at + Vector3(0, 0, 14)
	for v: String in ["side", "front", "eyes"]:
		var n: RigActor = RigWorld.spawn_actor(root, at, PI, RigBake.material(), RigBake.material(), RigParts.villager(), &"", 9900 + absi(hash(how)) % 97)
		n.standalone = false
		var row: Array = []
		for i in 200 if dies else 100:
			await process_frame
			n.tick(1.0 / 60.0)
			if i == 40:
				if how == "dead_firm":                       # (a firm blow before this one: he sits back off his knees)
					n.anim.last_hit_strength = 0.9
				n.receive_hit({"attacker": null, "attacker_id": 0, "target": n, "target_id": n.actor_id, "zone": &"torso", "bone": &"torso", "point": at + Vector3(0, 1.2, -0.3),
					"from": at - way * 1.4, "dir": way, "push": way, "swing": &"right", "heavy": how in ["hard", "dead_heavy", "dead_behind", "dead_side"], "family": &"blade", "kind": &"swing",
					"style": &"simple", "stance": &"press", "from_back": from < 0.0, "damage": 900.0 if dies else 8.0, "dtype": "cut", "knock": 2.0, "guard_break": true, "poise": 200.0, "riposte": false, "clip_t": 0.5})
			if i in ([39, 42, 47, 54, 62, 68, 74, 80, 90, 110, 199] if dies else [39, 41, 43, 46, 50, 55, 61, 68, 76, 86, 99]):
				row.append(await _shot(n, pc, ("behind" if v == "eyes" else v) + ("_far" if dies else "")))
		print("   struck %s: state %d" % [how, n.fsm.state])
		rows.append(row)
		n.free()
	return rows


func _guard(pc: PlayerController, a: RigActor, at: Vector3, v: String) -> Array:
	await _stand(pc, a, at, v)
	var out: Array = [await _shot(a, pc, v)]
	a.anim.ready = true
	await _wait(40)
	out.append(await _shot(a, pc, v))
	a.command(&"block", {"on": true, "dir": StringName(_side)})
	await _wait(5)
	out.append(await _shot(a, pc, v))
	await _wait(40)
	out.append(await _shot(a, pc, v))
	for broken: bool in [false, true]:
		if broken:
			a.vitals.stamina = 1.0
		a.receive_hit({"attacker": null, "attacker_id": 0, "target": a, "target_id": a.actor_id, "zone": &"torso", "bone": &"torso", "point": a.global_position + Vector3(0, 1.2, -0.4),
			"from": a.global_position + Vector3(0, 0, -1.4), "dir": Vector3(0, 0, 1), "push": Vector3(0, 0, 1), "swing": &"right", "heavy": broken, "family": &"blade", "kind": &"swing",
			"style": &"simple", "stance": &"press", "from_back": false, "damage": 24.0 if broken else 12.0, "dtype": "cut", "knock": 2.0, "guard_break": broken, "poise": 30.0, "riposte": false, "clip_t": 0.5})
		for n: int in [2, 6, 12]:
			await _wait(n)
			out.append(await _shot(a, pc, v))
		print("   %s, blow %s: state %d, hp %.0f, stamina %.0f" % [v, "that breaks it" if broken else "taken", a.fsm.state, a.vitals.hp, a.vitals.stamina])
		await _wait(30)
	a.command(&"block", {"on": false, "dir": &""})
	await _wait(60)
	return out


func _shot(a: RigActor, pc: PlayerController, v: String) -> Image:
	var cam := pc.cam
	var mid := a.global_position + Vector3(0, 0.95, 0)
	if v.ends_with("_far"):                    # (one who falls: the whole of his length, wherever it goes)
		mid = a.rig.drawn_world(&"hips").origin if a.rig.has_method(&"drawn_world") else (a.rig.bones[&"hips"] as Node3D).global_position
		mid.y = a.global_position.y + 0.6
		_own.look_at_from_position(mid + (Vector3(4.6, 0.6, 0.0) if v == "side_far" else Vector3(1.8, 0.9, -4.2) if v == "front_far" else Vector3(-1.4, 0.9, 4.2)), mid)
		_own.make_current()
		cam = _own
	elif v in ["side", "front", "behind"]:
		_own.look_at_from_position(mid + (Vector3(3.1, 0.25, -0.3) if v == "side" else Vector3(1.2, 0.25, -2.8) if v == "front" else Vector3(-0.9, 0.35, 2.9)), mid)
		_own.make_current()
		cam = _own
	else:
		pc.cam.make_current()
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	if v == "eyes":
		im.resize(int(H * 1.6), int(H * 0.9))
		return im
	var k := float(im.get_height()) / float(root.get_visible_rect().size.y)
	var c := cam.unproject_position(mid) * k
	var h := int((820.0 if v != "back" else 760.0) * im.get_height() / 900.0)
	var w := h * W / H
	var cut := im.get_region(Rect2i(clampi(int(c.x) - w / 2, 0, im.get_width() - w), clampi(int(c.y) - h / 2, 0, im.get_height() - h), w, h))
	cut.resize(W, H, Image.INTERPOLATE_LANCZOS)
	return cut


func _sheet(rows: Array, to: String) -> void:
	var wide := 0
	var high := 0
	for r: Array in rows:
		wide = maxi(wide, mini(r.size(), 6 if (r[0] as Image).get_width() > W else 99) * (r[0] as Image).get_width())
		high += (r[0] as Image).get_height() * (ceili(r.size() / 6.0) if (r[0] as Image).get_width() > W else 1)
	var out := Image.create(wide, high, false, Image.FORMAT_RGB8)
	var y := 0
	for r: Array in rows:
		var per := 6 if (r[0] as Image).get_width() > W else 99
		for i in r.size():
			var im: Image = r[i]
			out.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(i % per * im.get_width(), y + i / per * im.get_height()))
		y += (r[0] as Image).get_height() * (ceili(r.size() / float(per)) if per == 6 else 1)
	out.save_jpg(to, 0.88)
	print("FILM ", to)
