extends SceneTree
## The yard's lessons count from wherever he stands (QA playtest 2: a spell cast nearer than 2.3 m to the straw man was
## a harmless touch, and the road waited for it). The spell is cast by its key, every blow goes through the body's own swing, the crosshair on the straw
## man, in both views:
##   YN1  the bolt strikes him from arm's length to 5.5 m
##   YN2  the arrow too
##   YN3  a quick cut and a heavy blow strike him from as near as he can stand
##   YN5  he presses, turns 50 degrees and lets go: the bolt goes where the crosshair is then, also at one who steps aside
##   YN6  on a wall 5 and 15 m off a tapped spell strikes within 0.2 m of what the crosshair was on, turned or not
##   YN7  a flicked javelin the same: from 1, 2 and 4 m, turned onto him and turned away
##   YN8  a cast is drawn from the staff's head, and scorches the ground but never hangs a scorch on him
##   YN4  the ground before his feet still takes the touch form; without a staff the cast says what is missing
## With a window, YARD_FILM=<dir>: only the tapped spells, both views, at 2 and 5 m, four frames each as he sees them.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_yard_lessons_near.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"
const NEAR: Array[float] = [0.8, 1.0, 2.0, 2.6, 4.0, 5.5]

var passes := 0
var fails := 0
var hits: Array[Dictionary] = []
var _tmp_dirs: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if cond:
		passes += 1
	else:
		fails += 1
	print("  [%s] %s" % ["PASS" if cond else "FAIL", what])


func _tmp(n: String) -> String:
	var d := OS.get_user_data_dir().path_join("yard_near_" + n)
	DirAccess.make_dir_recursive_absolute(d)
	_tmp_dirs.append(d)
	return d


func _both(n: int) -> void:
	for _i in n:
		await process_frame
		await physics_frame


## The key the player has for `action`, pressed.
func _key(action: StringName) -> InputEventKey:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := (ev as InputEventKey).duplicate() as InputEventKey
			k.pressed = true
			return k
	return null


## Turns the lens so that the crosshair lies on `at` from where it stands now.
func _lay_on(lv: LivingValley, at: Vector3) -> void:
	var ray: Dictionary = lv._player_aim_ray()
	var to := (at - (ray["origin"] as Vector3)).normalized()
	var f := (ray["forward"] as Vector3).normalized()
	lv.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
	lv.player_ctrl.cam_pitch += asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))


## The spell key, and what the player's hand does with the lens until the bolt is away.
func _cast_while(lv: LivingValley, hand: Callable, thrown := false) -> Dictionary:
	hits.clear()
	lv.last_projectile_fired = {}
	if thrown:
		lv.player_actor.command(&"attack_press", {"dir": &"auto"})
		await _both(2)
		lv.player_actor.command(&"attack_release", {})
	else:
		root.push_input(_key(&"cast_bolt"))
	for i in 60:
		await _both(1)
		if not lv.last_projectile_fired.is_empty():
			break
		hand.call(i)
	return lv.last_projectile_fired.duplicate()


func _turns(lv: LivingValley, dummy: Vector3, side: Vector3, view: StringName) -> void:
	var chest := dummy + Vector3(0.0, 1.1, 0.0)
	# Onto him: he presses looking 50 degrees past, and has the crosshair on him as it leaves.
	var on := {}
	for d: float in [1.0, 2.0, 4.0]:
		await _stand(lv, dummy, side, d)
		lv.player_ctrl.cam_yaw += deg_to_rad(50.0)
		await _both(6)
		await _cast_while(lv, func(i: int) -> void:
			if i >= 3:
				_lay_on(lv, chest))
		on[d] = await _struck("spell_bolt")
		await _rest(lv)
	_ok(not on.values().has(false), "YN5 %s: pressed looking past him and turned onto him, it strikes at %s m" % [view, on])
	# Off him: he presses on him and turns away.
	await _stand(lv, dummy, side, 4.0)
	var fired := await _cast_while(lv, func(i: int) -> void:
		if i >= 3 and i < 8:
			lv.player_ctrl.cam_yaw += deg_to_rad(10.0))
	var way := ((fired.get("aim_point", Vector3.ZERO) as Vector3) - (fired.get("muzzle", Vector3.ZERO) as Vector3)) * Vector3(1, 0, 1)
	var look := (lv._player_aim_ray()["forward"] as Vector3) * Vector3(1, 0, 1)
	var off := rad_to_deg(way.angle_to(look))
	var struck := await _struck("spell_bolt")
	_ok(not fired.is_empty() and not struck and off < 25.0, "YN5 %s: turned away before it leaves, it goes where he looks (%.0f degrees off) and spares him" % [view, off])
	await _rest(lv)
	# One who steps aside, 2 m/s, and the crosshair kept on him.
	var body := _hit_body(lv, "dummy_timber")
	var row: Dictionary = lv.combat_encounters._targets_by_id["dummy_timber"]
	var was := body.global_position
	var across := side.cross(Vector3.UP).normalized()
	var stepped := {}
	for way_s: float in [-1.0, 1.0]:
		await _stand(lv, dummy, side, 3.0)
		var step := {"s": 0.0}
		await _cast_while(lv, func(_i: int) -> void:
			step.s = float(step.s) + 2.0 / 60.0
			body.global_position = was + across * way_s * float(step.s)
			row["pos"] = dummy + across * way_s * float(step.s)
			_lay_on(lv, chest + across * way_s * float(step.s)))
		stepped["%.1f m %s" % [float(step.s), "left" if way_s < 0.0 else "right"]] = await _struck("spell_bolt")
		body.global_position = was
		row["pos"] = dummy
		await _rest(lv)
	_ok(not stepped.values().has(false), "YN5 %s: he steps aside as it is cast, the crosshair on him: %s" % [view, stepped])


## A tapped spell at a wall `d` metres off: how far from the point under the crosshair it strikes, and by how much the
## lens stands beside his hand (degrees, seen from the hand). `turn`: degrees his hand turns the lens within the cast.
func _wall_miss(lv: LivingValley, at: Vector3, out: Vector3, d: float, turn: float) -> Dictionary:
	var p := at
	p.y = float(lv.world.landscape.ground_y_at(p.x, p.z)) + 0.1
	lv.world.teleport_player(lv.player_actor, p)
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(out.x, out.z)
	var wall := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(d * 2.0, 8.0, 0.3)
	cs.shape = box
	wall.add_child(cs)
	root.add_child(wall)
	wall.global_position = p + out * (d + 0.15) + Vector3(0, 1.5, 0)
	wall.rotation.y = atan2(out.x, out.z)
	var mark := p + out * d + Vector3(0, 1.6, 0)
	await _both(24)
	for _i in 6:
		await _both(4)
		_lay_on(lv, mark)
	await _both(4)
	var under := {"p": _crosshair_on(lv)}
	var struck: Array[Vector3] = []
	var on := [""]
	var watch := func(h: Dictionary) -> void:
		struck.append(h.get("position", Vector3.INF) as Vector3)
		if h.get("collider") != wall:
			on[0] = " ON %s %s" % [str(h.get("target_id", "")), str(h.get("collider"))]
	var fired := await _cast_while(lv, func(i: int) -> void:
		if turn != 0.0 and i >= 3 and i < 8:
			lv.player_ctrl.cam_yaw += deg_to_rad(turn / 5.0)
		if turn != 0.0 or lv.player_ctrl.view == &"fp":       # (what it rests on as the bolt leaves; the eye sways a little)
			under.p = _crosshair_on(lv))
	var proj := fired.get("projectile") as RangedArrowProjectile
	var beside := 0.0
	var late := _crosshair_on(lv)
	if proj != null and is_instance_valid(proj):
		proj.impacted.connect(watch)
		var ray := lv._player_aim_ray()
		beside = rad_to_deg(((under.p as Vector3) - (fired["muzzle"] as Vector3)).angle_to(ray["forward"] as Vector3))
		for _i in 90:
			await _both(1)
			if not struck.is_empty():
				break
	wall.queue_free()
	await _rest(lv)
	return {"miss": struck[0].distance_to(under.p as Vector3) if not struck.is_empty() else INF, "beside": beside, "on": on[0],
		"late": struck[0].distance_to(late) if not struck.is_empty() else INF}


func _crosshair_on(lv: LivingValley) -> Vector3:
	var ray := lv._player_aim_ray()
	var from: Vector3 = ray["origin"]
	var q := PhysicsRayQueryParameters3D.create(from, from + (ray["forward"] as Vector3) * 60.0, 1)
	q.exclude = lv._player_shot_exclude()
	var hit := lv.world.get_world_3d().direct_space_state.intersect_ray(q)
	return hit.get("position", Vector3.INF)          # the wall, or what stands before it


## Where he stands and which way he looks for the wall: 17 m with nothing between, for the lens and for the bolt.
func _open_lane(lv: LivingValley, dummy: Vector3) -> Array[Vector3]:
	var dsp := lv.world.get_world_3d().direct_space_state
	for from_r: float in [2.0, 4.0, 6.0, 9.0]:
		for k in 24:
			var a := float(k) * TAU / 24.0
			var at := dummy + Vector3(sin(a), 0, cos(a)) * from_r
			at.y = float(lv.world.landscape.ground_y_at(at.x, at.z))
			for j in 24:
				var o := Vector3(sin(float(j) * TAU / 24.0), 0, cos(float(j) * TAU / 24.0))
				var side := o.cross(Vector3.UP)
				var free := true
				for x: float in [-3.0, 0.0, 3.0]:
					for y: float in [0.8, 1.7, 2.6]:
						free = free and not HitSweeper.world_blocks(dsp, at - o * 4.0 + Vector3(0, y, 0), at + o * 17.0 + side * x + Vector3(0, y, 0), lv._player_shot_exclude())
				# Nor anything a bolt would strike that the lens does not rest on (the yard's timber post since the skills came),
				# also to where he turns before he lets go (20 degrees either way, and some to spare: a low wall lies under the lens's ray).
				for turn: float in [-27.0, -20.0, -13.0, 0.0, 13.0, 20.0, 27.0]:
					var way := o.rotated(Vector3.UP, deg_to_rad(turn))
					for h: float in [0.7, 1.5]:
						var q := PhysicsRayQueryParameters3D.create(at + Vector3(0, 1.4, 0), at + way * 19.0 + Vector3(0, h, 0), RangedArrowProjectile.DEFAULT_COLLISION_MASK, lv._player_shot_exclude())
						free = free and dsp.intersect_ray(q).is_empty()
				if free:
					return [at, o]
	return []


func _flicks(lv: LivingValley, dummy: Vector3, side: Vector3, view: StringName) -> void:
	var g := lv.valley_gear.gear
	var had := g.in_hand()
	var first: ItemModel = null
	for i in 9:
		var it := GearMaker.make(g.ledger.data, "wpn.thrown.javelin", GearMaker.context(lv.session, 0, "middling", 900 + i))
		g.take_new(it, false)
		first = it if first == null else first
	g.equip(first.item_id)
	await _both(6)
	_ok(Throwing.model(lv._equipped_world_weapon) == "javelin", "YN7 %s: a javelin is in his hand" % view)
	var chest := dummy + Vector3(0.0, 1.1, 0.0)
	var straight := {}
	var onto := {}
	for d: float in [1.0, 2.0, 4.0]:
		await _stand(lv, dummy, side, d)
		var f := await _cast_while(lv, func(_i: int) -> void: pass, true)
		straight["%s m %s" % [d, "thrown" if not f.is_empty() else "thrust"]] = await _struck("")
		await _rest(lv)
		await _both(40)
		await _stand(lv, dummy, side, d)
		lv.player_ctrl.cam_yaw += deg_to_rad(50.0)
		await _both(6)
		f = await _cast_while(lv, func(i: int) -> void:
			if i >= 3:
				_lay_on(lv, chest), true)
		onto["%s m %s" % [d, "thrown" if not f.is_empty() else "thrust"]] = await _struck("")
		await _rest(lv)
		await _both(40)
	_ok(not straight.values().has(false), "YN7 %s: flicked at him it strikes: %s" % [view, straight])
	_ok(not onto.values().has(false), "YN7 %s: pressed looking past him and turned onto him it strikes: %s" % [view, onto])
	await _stand(lv, dummy, side, 4.0)
	var fired := await _cast_while(lv, func(i: int) -> void:
		if i >= 3 and i < 8:
			lv.player_ctrl.cam_yaw += deg_to_rad(10.0), true)
	_ok(not fired.is_empty() and not await _struck(""), "YN7 %s: turned away before it leaves, it spares him" % view)
	await _rest(lv)
	if had != null:
		g.equip(had.item_id)
		await _both(6)


## The tapped spell as the player sees it, every second frame.
func _film(lv: LivingValley, dummy: Vector3, side: Vector3, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	if lv.atmosphere_rig != null:
		lv.atmosphere_rig.set_hour(11.0, true)
	for view: StringName in [&"tp", &"fp"]:
		if lv.player_ctrl.view != view:
			lv.toggle_camera_view()
		await _both(20)
		await _take_up(lv, "spell_staff")
		for spell in 3:
			lv.action_select_spell(spell)
			for d: float in [2.0, 5.0]:
				await _stand(lv, dummy, side, d)
				await _both(150)                 # (the last one's smoke is gone)
				await _aim(lv, dummy)
				hits.clear()
				lv.last_projectile_fired = {}
				root.push_input(_key(&"cast_bolt"))
				var since := -1
				for i in 70:
					await _both(1)
					since += int(since >= 0 or not lv.last_projectile_fired.is_empty())
					if since in [1, 4, 9, 20]:
						root.get_texture().get_image().save_jpg("%s/%s_%s_%dm_%02d.jpg" % [dir, view, ["fire", "tide", "storm"][spell], int(d), since], 0.92)
				_ok(hits.any(func(h: Dictionary) -> bool: return String(h.get("source", "")) == "spell_bolt"), "FILM %s: spell %d strikes him at %d m" % [view, spell, int(d)])
				await _rest(lv)


## What is drawn of a cast: it starts at the staff's head, and a scorch lies on the ground, never on him.
func _drawn(lv: LivingValley, dummy: Vector3, side: Vector3, view: StringName) -> void:
	var fx := lv.spell_form_vfx()
	var marks := func() -> int: return fx._live.filter(func(e: Dictionary) -> bool: return int(e.form) == SpellFormVfx.RESIDUE).size()
	await _stand(lv, dummy, side, 4.0)
	fx.clear()
	await _cast_while(lv, func(_i: int) -> void: pass)
	var off := Vector3.ZERO
	for e: Dictionary in fx._live:
		off = e.get("off", off)
	var struck := await _struck("spell_bolt")
	await _both(75)                          # (he burns: a tick each half second is drawn on him as well)
	var on_him := int(marks.call())
	await _rest(lv)
	await _stand(lv, dummy, side, 5.5)
	var spot := dummy + side * 2.0
	spot.y = float(lv.world.landscape.ground_y_at(spot.x, spot.z))
	for _i in 4:
		_lay_on(lv, spot)
		await _both(4)
	fx.clear()
	await _cast_while(lv, func(_i: int) -> void: pass)
	await _both(40)
	var on_ground := int(marks.call())
	await _rest(lv)
	_ok(struck and on_him == 0 and on_ground == 1, "YN8 %s: no scorch hangs on the straw man (%d), one lies on the ground when that is struck (%d)" % [view, on_him, on_ground])
	_ok(off.length() > 0.1 and off.length() < SpellFormVfx.SEEN_OFF_M, "YN8 %s: the cast is drawn from the staff's head, %s m from where the shot starts" % [view, off])


func _hit_body(at: Node, id: String) -> Node3D:
	for n: Node in at.find_children("HitBody_" + id, "StaticBody3D", true, false):
		return n as Node3D
	return null


## He stands `d` metres from the straw man, on the open side `side`, with the crosshair on its chest.
func _stand(lv: LivingValley, dummy: Vector3, side: Vector3, d: float) -> void:
	var p := dummy + side * d
	p.y = float(lv.world.landscape.ground_y_at(p.x, p.z)) + 0.1
	lv.world.teleport_player(lv.player_actor, p)
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(-side.x, -side.z)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI
	await _both(24)
	await _aim(lv, dummy)


## Lays the crosshair on the straw man's chest, as the player's hand does.
func _aim(lv: LivingValley, dummy: Vector3) -> void:
	var chest := dummy + Vector3(0.0, 1.1, 0.0)
	for _i in 6:
		await _both(4)
		var ray: Dictionary = lv._player_aim_ray()
		var to := (chest - (ray["origin"] as Vector3)).normalized()
		var f := (ray["forward"] as Vector3).normalized()
		lv.player_ctrl.cam_yaw += wrapf(atan2(-to.x, -to.z) - atan2(-f.x, -f.z), -PI, PI)
		lv.player_ctrl.cam_pitch += asin(clampf(to.y, -1.0, 1.0)) - asin(clampf(f.y, -1.0, 1.0))
	await _both(4)


## Takes the first arm of the quick bar that is of `arch` ("" none: whatever cuts).
func _take_up(lv: LivingValley, arch: String) -> void:
	for i in range(1, 9):
		lv.action_select_weapon_slot(i)
		await _both(3)
		var a := lv._active_archetype()
		if a == arch or (arch == "" and not a in ["recurve_bow", "spell_staff"]):
			return


## Waits up to 2.5 s for a blow of `source` on a straw man.
func _struck(source: String) -> bool:
	for _i in 150:
		await _both(1)
		for h: Dictionary in hits:
			if String(h.get("target_kind", "")) == "dummy" and bool(h.get("hit", true)) and (source == "" or String(h.get("source", "melee")) == source):
				return true
	return false


func _rest(lv: LivingValley) -> void:
	for _i in 180:
		await _both(1)
		if lv.player_actor.fsm.state == ActionFSM.State.IDLE and lv._active_projectiles.is_empty():
			break
	lv.player_actor.vitals.reset()
	var w := lv._valley_spells().will_of(lv.player_actor.actor_id)      # his Will as his wind: this test asks where a spell goes (test_sk_no_will: what a spent man gets)
	w["cur"] = w["max"]
	lv.last_projectile_fired = {}
	hits.clear()


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var lv := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	await _both(20)
	var ce := lv.combat_encounters
	ce.combat_hit.connect(func(h: Dictionary) -> void: hits.append(h))
	lv._ensure_gear()
	lv.valley_gear.lend_practice_arms("Ser Aldric")
	await _both(4)
	var dummy: Vector3 = ce.get_target_status("dummy_timber")["pos"]
	var side := Vector3.BACK
	var dsp := lv.world.get_world_3d().direct_space_state
	for k in 12:
		var s := Vector3(sin(float(k) * TAU / 12.0), 0.0, cos(float(k) * TAU / 12.0))
		if not HitSweeper.world_blocks(dsp, dummy + s * 6.5 + Vector3(0, 1.1, 0), dummy + Vector3(0, 1.17, 0), lv._player_shot_exclude()):
			side = s
			break
	if OS.get_environment("YARD_FILM") != "" and DisplayServer.get_name() != "headless":
		await _film(lv, dummy, side, OS.get_environment("YARD_FILM"))
		await _done(lv)
		return
	var lane := _open_lane(lv, dummy)
	_ok(not lane.is_empty(), "YN6 there is an open lane of 17 m by the yard (%s)" % [lane])
	for view: StringName in [&"tp", &"fp"]:
		if lv.player_ctrl.view != view:
			lv.toggle_camera_view()
		await _both(20)
		await _take_up(lv, "spell_staff")
		_ok(lv._active_archetype() == "spell_staff", "YN1 %s: Aldric's practice staff is in his hand" % view)
		var bolts := {}
		var by_reach_only := 0
		for d: float in NEAR:
			await _stand(lv, dummy, side, d)
			hits.clear()
			var shot := lv._solve_shot(34.0, 0.0, 0.4)
			by_reach_only += int((shot["muzzle"] as Vector3).distance_to(shot["aim_point"] as Vector3) <= lv.spell_touch_reach())
			root.push_input(_key(&"cast_bolt"))
			bolts[d] = await _struck("spell_bolt")
			await _rest(lv)
		_ok(not bolts.values().has(false), "YN1 %s: the bolt strikes the straw man at %s m" % [view, bolts])
		await _stand(lv, dummy, side, 1.0)
		hits.clear()
		lv.action_cast_spell_touch()             # (what the key did here before; harmless then, it strikes since magic has bodies: SpellField._touch)
		_ok(by_reach_only >= 2 and await _struck("spell_bolt"), "YN1 %s: the touch, which %d of them were by reach alone, strikes him too" % [view, by_reach_only])
		await _rest(lv)
		await _stand(lv, dummy, side, 4.0)
		lv.player_ctrl.cam_yaw += deg_to_rad(50.0)
		await _both(6)
		hits.clear()
		root.push_input(_key(&"cast_bolt"))
		_ok(not await _struck("spell_bolt"), "YN1 %s planted: with the crosshair beside him the same look says nobody was struck" % view)
		await _rest(lv)
		await _turns(lv, dummy, side, view)
		if not lane.is_empty():
			var says := []
			var worst := 0.0
			var late := 0.0
			for d: float in [5.0, 15.0]:
				for turn: float in [0.0, 20.0, -20.0]:
					var w := await _wall_miss(lv, lane[0], lane[1], d, turn)
					worst = maxf(worst, float(w.miss))
					if turn == 0.0 and d == 5.0:
						late = w.late
					says.append("%d m turned %d: %.2f m%s (lens beside the hand %.1f deg)" % [int(d), int(turn), w.miss, w.on, w.beside])
			_ok(worst < 0.2, "YN6 %s: the tapped spell strikes the wall where the crosshair is -- %s" % [view, "; ".join(says)])
			if view == &"tp":
				_ok(late > 0.2, "YN6 tp planted: measured to where the lens has slid by the release, the same bolt is %.2f m off" % late)
		await _drawn(lv, dummy, side, view)
		await _flicks(lv, dummy, side, view)
		await _take_up(lv, "recurve_bow")
		var arrows := {}
		for d: float in NEAR:
			await _stand(lv, dummy, side, d)
			hits.clear()
			lv.player_actor.command(&"attack_press", {"dir": &"auto"})
			await _both(50)
			await _aim(lv, dummy)            # (a held draw: he lays the crosshair on again)
			lv.player_actor.command(&"attack_release", {})
			arrows[d] = await _struck("arrow")
			await _rest(lv)
		_ok(not arrows.values().has(false), "YN2 %s: the arrow strikes him at %s m" % [view, arrows])
		await _take_up(lv, "")
		for heavy: bool in [false, true]:
			var blows := {}
			for d: float in [0.8, 1.0, 1.4]:
				await _stand(lv, dummy, side, d)
				hits.clear()
				lv.player_actor.command(&"attack_press", {"dir": &"auto"})
				await _both(35 if heavy else 2)
				lv.player_actor.command(&"attack_release", {})
				blows[d] = await _struck("melee") and bool(lv.last_melee_swing.get("heavy", false)) == heavy
				await _rest(lv)
			_ok(not blows.values().has(false), "YN3 %s: a %s strikes him at %s m" % [view, "heavy blow" if heavy else "quick cut", blows])
	await _take_up(lv, "spell_staff")
	await _stand(lv, dummy, side, 5.5)
	lv.player_ctrl.cam_pitch = -1.45
	await _both(40)
	_ok(lv.spell_touch_wanted(), "YN4 the ground before his feet takes the touch form")
	await _take_up(lv, "")
	var no := lv.action_cast_spell()
	_ok(not bool(no.get("ok", true)), "YN4 no staff, no spell (%s)" % no.get("why", ""))
	await _done(lv)


func _done(lv: LivingValley) -> void:
	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.set_environment("REALM_REGION", "")
	for d2 in _tmp_dirs:
		OS.move_to_trash(d2)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
