extends SceneTree
## Slice gate S10 on the GPU (docs/RELEASE_BUILD.md 0.4): the valley's Flame, Tide and Storm in the living valley, cast by
## the hero's own staff at a cottage: the bolt in the air, the thatch catching, the fire's spread, the bucket crew, the
## burnt remains; then a second cottage lit and doused, and Storm on wet ground. Frame times are taken over each cast.
##   godot --path game --script res://tools/visual_audit/s10_spell_frames.gd -- out=<dir> [burn_s=75] [hour=11] [composed]
## Writes s10_NN_<what>.jpg and s10_perf.json.

var _out := "."
var _args := {}
var _lv: LivingValley
var _cam: Camera3D
var _n := 0
var _perf := {}
var _own := false


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var p := a.split("=", true, 1)
		_args[p[0]] = p[1] if p.size() > 1 else "1"
	_out = String(_args.get("out", "."))
	DirAccess.make_dir_recursive_absolute(_out)
	OS.set_environment("REALM_REGION", "0")
	AudioServer.set_bus_mute(0, true)
	create_timer(1000.0).timeout.connect(func() -> void: OS.kill(OS.get_process_id()))
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		if _own:
			_cam.make_current()
		await process_frame


## Runs `s` seconds of play and records its frame times under `tag`.
func _play(s: float, tag := "") -> void:
	var ms: Array = []
	var end := Time.get_ticks_usec() + int(s * 1e6)
	var last := Time.get_ticks_usec()
	while Time.get_ticks_usec() < end:
		if _own:
			_cam.make_current()
		await process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
	if tag != "" and ms.size() > 4:
		ms.sort()
		_perf[tag] = {frames = ms.size(), avg_fps = snappedf(1000.0 * ms.size() / (s * 1000.0), 0.1), p50 = snappedf(ms[ms.size() / 2], 0.01),
			p99 = snappedf(ms[int(ms.size() * 0.99)], 0.01), worst = snappedf(ms[-1], 0.01), draws = int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))}
		print("s10 perf ", tag, " ", _perf[tag])


func _save(what: String) -> void:
	_n += 1
	if DisplayServer.get_name() == "headless":
		print("s10 dry ", what)                    # a dry run: does the staff really cast, does the house really burn
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/s10_%02d_%s.jpg" % [_out, _n, what], 0.92)
	print("s10 frame ", what)


func _look(from: Vector3, at: Vector3) -> void:
	_own = true
	_cam.global_position = from
	_cam.look_at(at)
	_cam.make_current()


func _aim(at: Vector3) -> void:
	_own = false
	var pc := _lv.player_ctrl
	pc.cam.make_current()
	for i in 12:
		var d := at - pc.cam.global_position
		var yaw := atan2(d.x, d.z)
		pc.set("cam_yaw", wrapf(yaw + PI, -PI, PI))
		pc.set("cam_pitch", clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -1.2, 1.2) * float(_args.get("pitch_sign", "1")))
		_lv.player_actor.face_yaw = yaw
		await process_frame
	var hit := _lv._solve_shot(34.0, 0.0, 0.4)
	print("s10 aim wanted ", at, " gets ", hit["aim_point"])


func _run() -> void:
	root.size = Vector2i(1920, 1080)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	_lv.valley_seed = 1
	_lv.enable_autosave = false
	var tmp := OS.get_user_data_dir().path_join("s10_frames")
	DirAccess.make_dir_recursive_absolute(tmp)
	_lv.autosave_root = tmp
	_lv.prefs_dir = tmp
	_lv.quick_save_base = tmp.path_join("quick.rlmsav")
	root.add_child(_lv)
	current_scene = _lv
	await _frames(20)
	var t0 := Time.get_ticks_msec()
	while _lv.world.is_held(_lv.player_actor) and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
	_cam = Camera3D.new()
	_cam.fov = 60.0
	root.add_child(_cam)
	_lv.set_live_weather("clear")
	if _args.has("hour") and _lv.atmosphere_rig != null:
		_lv.atmosphere_rig.set_hour(float(_args["hour"]), true)
	_lv.action_equip_weapon_in_slot(4, "spell_staff")      # (he sets out with what he owns: a staff is no longer among it)
	_lv.action_select_weapon_slot(4)
	var sp := _lv._valley_spells()
	if _lv._fire_crew != null:
		_lv._fire_crew.thrown.connect(func(_a: Vector3, _b: Vector3) -> void: set_meta(&"thrown", true))
	var cots: Array = sp.plan_sites.filter(func(s: Dictionary) -> bool: return String(s.get("type", "")) == "cottage")
	print("s10 cottages ", cots.map(func(s: Dictionary) -> String: return "%s %s" % [s.id, s.pos]))
	var first := int(_args.get("cottage", "0"))
	await _burn(sp, cots[first])
	if cots.size() > first + 1 and not _args.has("burn_only"):
		await _douse(sp, cots[first + 1])
	if _args.has("composed"):
		await _composed(sp)
	var f := FileAccess.open(_out + "/s10_perf.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(_perf, "  "))
	f.close()
	print("s10 done")
	OS.kill(OS.get_process_id())


func _stand(sp: ValleySpellCaster, st: Dictionary, d: float) -> Array:
	var xf := sp.site_xf(st)
	var site := sp.ensure_site_near(xf.origin)
	var t := 0.0
	while site == null and t < 20.0:
		await _play(0.25)
		t += 0.25
		site = sp.ensure_site_near(xf.origin)
	var sz := Vector3(site.region.size) * site.region.voxel_m
	var c := site.xf * (Vector3(sz.x * 0.5, 0.0, sz.z * 0.5) + Vector3(site.region.origin) * site.region.voxel_m if site.xf.origin.distance_to(xf.origin) < 0.1 else Vector3.ZERO)
	c = site.xf.origin
	# the first side from which the hero's chest sees the wall
	for k in 16:
		var a := TAU * k / 16.0
		var p := c + Vector3(sin(a), 0.0, cos(a)) * d
		p.y = float(sp.ground_fn.call(p.x, p.z)) + 0.2 if sp.ground_fn.is_valid() else c.y
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.4, 0), c + Vector3(0, 1.6, 0), 1)
		var h := _lv.get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty() or (h.position as Vector3).distance_to(p) > d * 0.45:
			_lv.world.teleport_player(_lv.player_actor, p)
			await _play(1.2)
			return [site, c, p]
	_lv.world.teleport_player(_lv.player_actor, c + Vector3(d, 0.4, 0))
	await _play(1.2)
	return [site, c, c + Vector3(d, 0.4, 0)]


func _burn(sp: ValleySpellCaster, st: Dictionary) -> void:
	var r := await _stand(sp, st, 9.0)
	var site: ValleyMatterSite = r[0]
	var c: Vector3 = r[1]
	var p: Vector3 = r[2]
	await _play(4.0, "standing")
	_lv.action_select_spell(0)
	await _aim(c + Vector3(0, 2.9, 0))
	var res := _lv.action_cast_spell(1.0)
	print("s10 cast ", res.get("spell", res))
	await _frames(5)
	await _save("bolt_in_air")
	await _play(1.0, "flame_cast")
	await _save("flame_lands")
	for i in 3:
		_lv.action_cast_spell(1.0)
		await _play(0.9)
	var out := (p - c).normalized()
	var side := Vector3(out.z, 0, -out.x)
	var eye := c + out * 11.0 + side * 5.0
	eye.y = maxf(p.y, c.y) + 3.4
	_look(eye, c + Vector3(0, 1.9, 0))
	var burn := float(_args.get("burn_s", "75"))
	var steps := 6
	for i in steps:
		await _play(burn / steps, "burning_%d" % i)
		await _save("spread_%02ds" % int(burn / steps * (i + 1)))
		print("s10 hot ", site.region.hot_spots(64).size(), " crew ", _crew(sp))
		if i == 1 or i == 3:
			var who := _bucket(sp)
			if who != Vector3.INF:
				var to := (c - who).normalized()
				var side_v := Vector3(to.z, 0, -to.x)
				_look(who + side_v * 3.6 - to * 0.6 + Vector3(0, 1.7, 0), who + to * 0.7 + Vector3(0, 0.9, 0))
				await _play(0.1)
				for w in 60:                       # until a bucket goes over
					var rs := _bucket(sp)
					if rs != Vector3.INF and rs.distance_to(who) > 0.7:
						who = rs
						_look(who + side_v * 3.6 - to * 0.6 + Vector3(0, 1.7, 0), who + to * 0.7 + Vector3(0, 0.9, 0))
					if has_meta(&"thrown"):
						remove_meta(&"thrown")
						await _play(0.2)
						break
					await _play(0.1)
				await _save("buckets_%d" % i)
				_look(eye, c + Vector3(0, 1.9, 0))
	await _play(20.0, "late_fire")
	await _save("remains_far")
	_look(c + out * 5.0 + Vector3(0, 2.2, 0), c + Vector3(0, 0.8, 0))
	await _play(0.6)
	await _save("remains_near")


func _crew(sp: ValleySpellCaster) -> Dictionary:
	var n := {}
	for rid: int in sp.residents:
		var s := String(sp.resident_state(rid).get("state", ""))
		n[s] = int(n.get(s, 0)) + 1
	return n


func _bucket(sp: ValleySpellCaster) -> Vector3:
	for want: String in ["throw", "carry", "fetch", "fill", "flee"]:
		for rid: int in sp.residents:
			var st := sp.resident_state(rid)
			if String(st.get("state", "")).contains(want):
				return st.pos
	return Vector3.INF


func _douse(sp: ValleySpellCaster, st: Dictionary) -> void:
	var r := await _stand(sp, st, 6.5)
	var site: ValleyMatterSite = r[0]
	var c: Vector3 = r[1]
	var p: Vector3 = r[2]
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 1.4, 0), c + Vector3(0, 1.2, 0), 1)
	var h := _lv.get_world_3d().direct_space_state.intersect_ray(q)
	var wall: Vector3 = h.position if not h.is_empty() else c + Vector3(0, 1.2, 0)
	_lv.action_select_spell(0)
	await _aim(wall)
	_lv.action_cast_spell(1.0)
	await _play(5.0)
	await _save("wall_alight")
	_lv.action_select_spell(1)
	await _aim(wall)
	var off := (p - wall).normalized()
	var beside := Vector3(off.z, 0, -off.x)
	var lens := wall + off * 5.0 + beside * 4.2
	lens.y = p.y + 2.0
	_lv.action_cast_spell(1.0)
	_look(lens, wall.lerp(p, 0.35) + Vector3(0, 0.6, 0))
	await _frames(5)
	await _save("tide_in_air")
	await _play(0.25, "tide_cast")
	await _save("tide_lands")
	for k in 4:
		await _play(0.5)
		(sp.will_of(_lv.player_actor.actor_id) as Dictionary)["cur"] = 74.0
		await _aim(wall + Vector3(0, 0.5 * (k % 3), 0))
		_lv.action_cast_spell(1.0)
	_look(lens, wall + Vector3(0, 0.6, 0))
	await _play(1.6)
	await _save("doused")
	print("s10 hot after tide ", site.region.hot_spots(64).size())
	_lv.action_select_spell(2)
	var foot := wall.lerp(p, 0.15)
	foot.y = p.y
	await _aim(foot)
	(sp.will_of(_lv.player_actor.actor_id) as Dictionary)["cur"] = 74.0
	_lv.action_cast_spell(1.0)
	_look(lens, foot + Vector3(0, 0.8, 0))
	await _frames(4)
	await _save("storm_on_wet")
	await _play(1.0, "storm_cast")


func _composed(sp: ValleySpellCaster) -> void:
	for pair: Array in [["heat", "wave"], ["cold", "cone"], ["sanctity", "ward"], ["charge", "rune"], ["water", "aura"], ["rot", "bolt"], ["earth", "touch"]]:
		var rec := sp.compose_spell(_lv.local_slot, pair[0], pair[1])
		(sp.will_of(_lv.player_actor.actor_id) as Dictionary)["cur"] = 74.0
		var res := _lv.action_cast_composed()
		print("s10 composed ", pair, " ok ", rec.get("ok"), " ", res.get("ok"), " ", res.get("why"))
		await _play(0.45 if pair[1] in ["wave", "bolt", "cone"] else 1.1, "cast_%s_%s" % pair)
		await _save("composed_%s_%s" % pair)
		await _play(1.0)
