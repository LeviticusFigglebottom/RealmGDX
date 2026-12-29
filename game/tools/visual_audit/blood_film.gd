extends SceneTree
## Pictures of a fight with blood in it, in the game's own places, by the hero's own keys: two cuts and a heavy one that kills,
## one picture every 1/15 s round each blow, then the place as it lies some seconds after, from both views.
## godot --path game --script res://tools/visual_audit/blood_film.gd -- out=C:/dir [place=stone|meadow|camp|wolf|barrow|inn|bow] [who=skeleton|mail]
##        [kits=arming_sword,great_dane_axe] [level=full] [view=tp|fp] [hour=12] [snow=1]      (needs a window)

var _args := {"place": "camp", "kits": "arming_sword", "level": "full", "view": "tp", "hour": "12", "snow": "0", "who": ""}
var _out := ""
var _lv: LivingValley
var _host: Node                  # whose Blood it is
var _a: RigActor
var _pc: PlayerController
var _shot := 0


func _initialize() -> void:
	for s: String in OS.get_cmdline_user_args():
		_args[s.get_slice("=", 0)] = s.get_slice("=", 1)
	_run.call_deferred()


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


## Deep snow on every land, as RegionBiomeLook draws it (told again each time: the sim's own weather comes over it).
func _snow() -> void:
	if _args.snow != "1" or _lv == null:
		return
	var look: RegionBiomeLook = _lv.world.region.look
	var rows := {}
	for s in look.slot_ids.size() + 1:
		rows[s] = Color(0.95, 0.0, 0.0, 1.0)
	look.set_weather(rows, 0)


func _save(tag: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_out, tag, _shot], 0.93)
	_shot += 1


func _run() -> void:
	_out = String(_args.get("out", OS.get_user_data_dir()))
	DirAccess.make_dir_recursive_absolute(_out)
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	AudioServer.set_bus_mute(0, true)
	if _args.place == "inn":
		await _inn()
	else:
		await _valley()
	print("film done, %d pictures" % _shot)
	OS.kill(OS.get_process_id())


## Until the ground under him is live and the loading card is down.
func _settled() -> void:
	for i in 7200:
		var card := _lv.get_node_or_null(^"ArrivalCard")
		if not _lv.world.is_held(_a) and (card == null or not bool(card.veil.is_up())) and i > 20:
			break
		_a.vitals.hp = _a.vitals.max_hp
		await physics_frame
	await _phys(40)


func _look(at: Vector3, pitch := -0.12, k := 0.35) -> void:
	var d := at - _a.global_position
	_pc.cam_yaw = lerp_angle(_pc.cam_yaw, wrapf(atan2(d.x, d.z) + PI, -PI, PI), k)
	_pc.cam_pitch = lerpf(_pc.cam_pitch, pitch, k)
	_a.face_yaw = wrapf(_pc.cam_yaw - PI, -PI, PI)


func _valley() -> void:
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 42
	var tmp := OS.get_user_data_dir().path_join("blood_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	_lv.enable_autosave = false
	root.add_child(_lv)
	await _phys(40)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	_lv.set_live_weather("clear")
	if _lv.atmosphere_rig != null:
		_lv.atmosphere_rig.call("set_hour", float(_args.hour), true)
	_host = _lv
	_a = _lv.player_actor
	_pc = _lv.player_ctrl
	if _args.place == "barrow":
		_lv.action_toggle_dungeon()
		await _phys(60)
	Blood.on(_host).level = func() -> String: return String(_args.level)
	_pc.set_view(StringName(String(_args.view)))
	if _args.place == "bow":
		await _bow()
		return
	for kit: String in String(_args.kits).split(",", false):
		_lv.action_equip_weapon_in_slot(1, kit, "steel", "")
		_lv.action_select_weapon_slot(1)
		await _phys(50)
		var foe: Dictionary = await _victim(kit) if _args.place in ["stone", "meadow"] else _next_foe()
		if foe.is_empty():
			print("nobody left to fight")
			break
		await _fight(kit, foe)


func _foes() -> Variant:
	return _lv._melee_foes()


## The nearest wide paving to the town's middle, away from the bridge (its warden stops whoever stands there).
func _paved() -> Vector2:
	for ring in range(2, 60):
		for k in 24:
			var c := Vector2.from_angle(TAU * float(k) / 24.0) * float(ring) * 3.0
			if c.distance_to(ValleyLandscapeBuilder.BRIDGE_CENTER) < 40.0:
				continue
			var ok := true
			for o: Vector2 in [Vector2.ZERO, Vector2(1.6, 0.0), Vector2(-1.6, 0.0), Vector2(0.0, 1.6), Vector2(0.0, -1.6)]:
				var q := c + o
				ok = ok and ValleyGround.surface_at(_lv.world, Vector3(q.x, _lv.world.ground_y_at(q.x, q.y), q.y)) == VoxelPalette.Surface.STONE
			if ok:
				return c
	return ValleyLandscapeBuilder.BRIDGE_CENTER


## One robber by himself, who does not strike back: on laid stone out of doors, or in the meadow west of the camp.
func _victim(kit: String) -> Dictionary:
	var c := _paved() if _args.place == "stone" else Vector2(-90.0, 150.0)
	var at := Vector3(c.x, _lv.world.ground_y_at(c.x, c.y), c.y)
	_lv.world.teleport_player(_a, at + Vector3(0.0, 0.3, 1.5))
	_snow()
	await _phys(60)
	await _settled()
	at.y = _lv.world.ground_y_at(at.x, at.z)
	var id := "film:" + kit
	if _args.who == "mail":                   # one in a sergeant's mail: what steel does on steel
		_lv.combat_encounters.spawn_battle_fighter({"id": id, "display_name": "Sergeant", "kind": "soldier", "faction": "x", "role": &"guard", "gear_kit": &"sergeant", "archetype": "arming_sword",
			"material_tier": "iron", "hp": 90.0, "poise": 40.0, "hostile": false, "mortal": true, "side": "b", "pos": at, "person_seed": 77, "impact_material": "metal", "armor_type": "mail"})
		await _phys(20)
		return _row(id)
	_lv.combat_encounters.spawn_battle_fighter({"id": id, "display_name": "Robber", "kind": "bandit", "faction": "bandit", "role": &"commoner", "archetype": "falchion",
		"material_tier": "iron", "hp": 70.0, "poise": 20.0, "hostile": false, "mortal": true, "side": "b", "pos": at, "person_seed": 77 + kit.length()})
	await _phys(20)
	return _row(id)


func _next_foe() -> Dictionary:
	var best := {}
	var near := INF
	for r: Dictionary in _foes().get_lock_on_candidates(_lv.local_slot, false):
		var id := String(r.id)
		var what := String(_foes().blood_of(id).get("species", ""))
		if not bool(r.valid) or (_args.place == "camp" and what != "bandit") or (_args.place == "wolf" and what != "wolf") or (_args.who != "" and what != _args.who):
			continue
		var d := (r.point as Vector3).distance_to(_a.global_position)
		if d < near:
			near = d
			best = r
	return best


func _row(id: String) -> Dictionary:
	for r: Dictionary in _foes().get_lock_on_candidates(_lv.local_slot, false):
		if String(r.id) == id:
			return r
	return {}


func _fight(kit: String, foe: Dictionary) -> void:
	var id := String(foe.id)
	var at: Vector3 = foe.get("feet", foe.point)
	print("%s against %s at %s" % [kit, id, at])
	_lv.world.teleport_player(_a, at + Vector3(0.0, 0.3, 1.5))
	await _settled()
	var last := at
	for blow in 7:
		for i in 600:                     # till he stands and may strike
			if not _a.is_down() and _a.fsm.state == ActionFSM.State.IDLE and i > 10:
				break
			_a.vitals.hp = _a.vitals.max_hp
			await physics_frame
		for i in 30:                      # up to him
			var r := _row(id)
			if not r.is_empty():
				last = r.get("feet", r.point)
			_a.vitals.hp = _a.vitals.max_hp
			_look(last)
			var gap := Vector2(last.x - _a.global_position.x, last.z - _a.global_position.z).length()
			_a.command(&"move", {"dir": Vector3.ZERO})
			if gap > 1.7:
				_lv.world.teleport_player(_a, last + (_a.global_position - last).normalized() * 1.4 + Vector3(0.0, 0.1, 0.0))
			await physics_frame
		if blow >= 2:
			_weaken(id)
		_snow()
		_a.vitals.stamina = _a.vitals.max_stamina
		_a.command(&"attack_press", {"dir": &"right" if blow == 0 else (&"left" if blow == 1 else &"overhead")})
		for i in 80:
			if i == (2 if blow < 2 else 34):
				_a.command(&"attack_release", {})
			var r := _row(id)
			if not r.is_empty():
				last = r.get("feet", r.point)
			_a.vitals.hp = maxf(_a.vitals.hp, 60.0)
			_look(last)
			await physics_frame
			if i % 4 == 0 and i > 8:
				await _save("%s_%s_%s_b%d" % [_args.place, kit, _args.view, blow])
		if blow >= 2 and not bool(_row(id).get("valid", false)):
			print("killed by blow %d" % blow)
			break
	await _phys(300)
	for v: StringName in [&"tp", &"fp"]:
		_pc.set_view(v)
		_snow()
		for i in 40:
			_look(last, -0.75 if v == &"fp" else -0.5)
			await physics_frame
		await _save("%s_%s_after_%s" % [_args.place, kit, v])
	_pc.set_view(StringName(String(_args.view)))


func _weaken(id: String) -> void:
	var f: Variant = _foes()
	if f is DungeonBestiary:
		for rec: Dictionary in (f as DungeonBestiary).occupants:
			if String(rec.id) == id:
				(rec.ai as MonsterAI).hp = minf((rec.ai as MonsterAI).hp, 8.0)
	else:
		var t: Dictionary = f._targets_by_id.get(id, {})
		t["hp"] = minf(float(t.get("hp", 8.0)), 8.0)
		t["blocking"] = false


func _inn() -> void:
	var sc := (load("res://scenes/inn/inn_evening.tscn") as PackedScene).instantiate()
	root.add_child(sc)
	for i in 1200:
		await physics_frame
		if sc.get("pc") != null and sc.get("bubble") != null and not (sc.bubble.npcs as Dictionary).is_empty():
			break
	await _phys(120)
	_host = sc
	_pc = sc.pc
	_a = _pc.actor
	Blood.on(sc).level = func() -> String: return String(_args.level)
	_pc.set_view(StringName(String(_args.view)))
	var fams := {"arming_sword": &"blade", "great_dane_axe": &"heavy", "unarmed": &"unarmed", "flanged_mace": &"blunt"}
	for kit: String in String(_args.kits).split(",", false):
		_a.set_family(fams.get(kit, &"blade"))
		var t: RigActor = null
		var near := INF
		var stand := Vector3.ZERO
		for id: int in sc.bubble.npcs:
			var n: RigActor = sc.bubble.npcs[id]
			var spot := _beside(n)
			if not n.is_down() and not n.sitting and not Blood._young(n.rig) and spot != Vector3.INF and n.global_position.distance_to(_a.global_position) < near:
				near = n.global_position.distance_to(_a.global_position)
				t = n
				stand = spot
		if t == null:
			print("nobody stands in the inn")
			return
		print("%s against %s" % [kit, t.name])
		_a.global_position = stand
		await _phys(20)
		for blow in 5:
			_a.vitals.stamina = _a.vitals.max_stamina
			_a.command(&"attack_press", {"dir": &"right" if blow % 2 == 0 else &"overhead"})
			for i in 80:
				if i == 2:
					_a.command(&"attack_release", {})
				_a.vitals.hp = _a.vitals.max_hp
				_look(t.global_position, -0.12 if not t.is_down() else -0.6)
				await physics_frame
				if i % 4 == 0 and i > 8:
					await _save("inn_%s_%s_b%d" % [kit, _args.view, blow])
			if t.dead:
				break
		await _phys(300)
		for v: StringName in [&"tp", &"fp"]:
			_pc.set_view(v)
			for i in 40:
				_look(t.global_position, -0.75 if v == &"fp" else -0.5)
				await physics_frame
			await _save("inn_%s_after_%s" % [kit, v])
		_pc.set_view(StringName(String(_args.view)))


## Where he can stand within a sword's length of someone: a floor as high as theirs, room for his body, nothing between the two.
func _beside(n: RigActor) -> Vector3:
	var space := n.get_world_3d().direct_space_state
	var skip: Array[RID] = [n.get_rid(), _a.get_rid()]
	var body := CapsuleShape3D.new()
	body.radius = 0.34
	body.height = 1.3
	for i in 12:
		var at := n.global_position + Vector3(1.3, 0.0, 0.0).rotated(Vector3.UP, TAU * i / 12.0)
		var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 0.5, 1, skip))
		if down.is_empty() or absf(float((down.position as Vector3).y) - n.global_position.y) > 0.12:
			continue
		var room := PhysicsShapeQueryParameters3D.new()
		room.shape = body
		room.transform.origin = down.position + Vector3.UP * 1.0
		room.exclude = skip
		if space.intersect_shape(room, 1).is_empty() and space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP, n.global_position + Vector3.UP, 1, skip)).is_empty():
			return down.position + Vector3.UP * 0.05
	return Vector3.INF


## The mark at the crosshair as the string is drawn: at rest, half, full, and when his arm shakes.
func _bow() -> void:
	_lv.action_equip_weapon_in_slot(1, "recurve_bow", "steel", "")
	_lv.action_select_weapon_slot(1)
	var post: Vector3 = _lv.combat_encounters.get_target_status("dummy_timber").pos
	_lv.world.teleport_player(_a, post + Vector3(0.0, 0.3, 10.0))
	await _settled()
	for v: StringName in [&"tp", &"fp"]:
		_pc.set_view(v)
		for i in 60:
			_look(post, 0.0)
			await physics_frame
		await _save("bow_%s_rest" % v)
		_a.vitals.reset()
		_a.command(&"attack_press", {"dir": &"auto"})
		var half := false
		var full := false
		for i in 900:
			_look(post, 0.0)
			await physics_frame
			var d := _a.fsm.draw_amount()
			if not half and d >= 0.5:
				half = true
				await _save("bow_%s_half" % v)
			elif not full and d >= 1.0 and _a.fsm.hold > 0.7:
				full = true
				await _save("bow_%s_full" % v)
			elif full and BowDraw.over_s(_a.fsm) > 0.8:
				for k in 3:
					for j in 25:
						_look(post, 0.0)
						await physics_frame
					await _save("bow_%s_shaking" % v)
				break
		_a.command(&"attack_release", {})
		await _phys(90)
