extends SceneTree
## What gives way and what does not, as a player sees it: the plain locked door of a site dungeon, struck and down; the
## door bound with iron, struck in vain; a crate, chopped open. First person, by his own blows with a great axe.
## godot --path game --script res://tools/visual_audit/break_film.gd -- out=C:/dir      (needs a window)

var lv: LivingValley
var sd: ValleySiteDungeons
var a: RigActor
var out := OS.get_user_data_dir()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _shot(nm: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, nm], 0.9)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with("out="):
			out = s.trim_prefix("out=")
	root.size = Vector2i(1920, 1080)
	DirAccess.make_dir_recursive_absolute(out)
	OS.set_environment("REALM_REGION", "1")
	var tmp := OS.get_user_data_dir().path_join("break_film")
	DirAccess.make_dir_recursive_absolute(tmp)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(20)
	load("res://polish/graphics_quality.gd").call("apply_preset", "High", lv, root)
	a = lv.player_actor
	lv.world.arrival_timeout_s = 200.0
	lv.world.ensure_dungeon(0)
	lv.player_ctrl.set_view(&"fp")
	var g := PlayerGear.of(lv.session, lv.local_slot)
	var it := GearMaker.make(g.ledger.data, "wpn.heavy.great_axe", GearMaker.context(lv.session, int(g.ledger.slot_state(lv.local_slot)["person_id"])))
	g.equip(int(g.take_new(it)["item_id"]))
	lv.valley_gear.sync()
	for want: Array in [["door", false, "1_plain"], ["door", true, "2_bound"], ["crate", false, "3_crate"]]:
		await _one(String(want[0]), bool(want[1]), String(want[2]))
	print("BREAK FILM done")
	quit()


func _one(kind: String, bound: bool, nm: String) -> void:
	var f := _find(kind, bound)
	if f.is_empty():
		print("BREAK FILM %s: none to stand before" % nm)
		return
	var slot := int(f.slot)
	lv.world.teleport_player(a, f.at)
	lv._in_dungeon = true
	await _look(f, 40)
	var foes: Variant = sd.state(slot).get("bestiary", null)
	if foes is DungeonBestiary:
		for rec: Dictionary in (foes as DungeonBestiary).occupants:
			rec.reel_t = 1.0e9
	await _look(f, 40)
	await _shot(nm + "_a_before")
	var n := 0
	while n < 6 and not (sd.state(slot).cleared as Dictionary).has(String(f.thing.id)):
		a.vitals.reset()
		a.command(&"attack_press", {"dir": &"auto"})
		await _look(f, 2)
		a.command(&"attack_release")
		for i in 150:
			await _look(f, 1)
			if i > 20 and a.fsm.state == ActionFSM.State.IDLE:
				break
		n += 1
		if n <= 4 or n == 6:
			await _shot("%s_b_blow_%d" % [nm, n])
	await _look(f, 6)
	await _shot(nm + "_c_after")
	print("BREAK FILM %s: %s, %d blows, down %s" % [nm, String(f.thing.id), n, (sd.state(slot).cleared as Dictionary).has(String(f.thing.id))])


func _look(f: Dictionary, n: int) -> void:
	for _i in n:
		var c := _mid(int(f.slot), f.thing)
		var eye := a.global_position + Vector3.UP * 1.6
		var to := c - eye
		lv.player_ctrl.cam_yaw = wrapf(atan2(to.x, to.z) + PI, -PI, PI)
		lv.player_ctrl.cam_pitch = clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.9, 0.4)
		a.face_yaw = atan2(to.x, to.z)
		await physics_frame


func _corner(slot: int, c: Vector3i) -> Vector3:
	return sd.cell_world(slot, Vector3(c - ((sd.slots[slot] as Dictionary).built as Dictionary).get("origin", Vector3i.ZERO)))


func _mid(slot: int, t: Dictionary) -> Vector3:
	return (_corner(slot, t.lo) + _corner(slot, t.hi)) * 0.5


## The first level that holds one with room before it: {slot, thing, at}.
func _find(kind: String, bound: bool) -> Dictionary:
	for e: Dictionary in lv.world.region.design.entrances:
		var slot := int(e["slot"])
		if lv.world.site_dungeon_slot(slot) == null:
			continue
		sd = lv.world.site_dungeons
		var levels := maxi(1, ((sd.state(slot).get("plan", {}) as Dictionary).get("levels", []) as Array).size())
		for l in levels:
			if lv.world.site_dungeon_slot(slot, l) == null:
				continue
			for t: Dictionary in SiteBreak.things(sd, slot):
				if String(t.kind) != kind or (kind == "door" and (not String(t.id).begins_with("lock:") or bool(t.get("bound", false)) != bound)):
					continue
				var at := _before(slot, t)
				if at.is_finite():
					return {slot = slot, thing = t, at = at}
	return {}


func _before(slot: int, t: Dictionary) -> Vector3:
	var lo := _corner(slot, t.lo)
	var hi := _corner(slot, t.hi)
	var mid := (lo + hi) * 0.5
	var space := lv.get_world_3d().direct_space_state
	for k: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var half := absf((hi - lo).dot(k)) * 0.5
		if String(t.kind) == "door" and half > 0.5:
			continue                              # (the door's own plane is no side to stand on)
		var p := Vector3(mid.x, lo.y + 0.4, mid.z) + k * (half + 1.1)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p - Vector3.UP, 1))
		var clear := space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.7, Vector3(mid.x, p.y + 0.7, mid.z) + k * (half + 0.06), 1)).is_empty()
		if not hit.is_empty() and clear and absf((hit.position as Vector3).y - lo.y) < 0.3:
			return (hit.position as Vector3) + Vector3.UP * 0.05
	return Vector3.INF
