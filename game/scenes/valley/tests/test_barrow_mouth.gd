extends SceneTree
## The archway on the hill is the Hollowbone Barrow: one goes in there and comes up there (audit of playtest 2: the road's
## last step led to a wall of dark, and the only stair down was a grindstone in the smith's yard).
##   BM1  from before the arch to the foot of its stair the key's words stand and lead in; on the mound above and at the old
##        place in the village there are none, and the key does nothing
##   BM2  by the keys, from the road, in under the arch and down the stair to its foot, and back up and out
##   BM3  he comes up inside the arch, on his feet, looking out; the horse he left there stands there, and the nearer of the
##        two has the key
##   BM4  saved below and loaded: up at the arch, the horse beside it
##   BM5  one name: the road, its pin, the district and the place below all say what the barrow's own file says
## Plants (`-- plant=<name>`, must go red): `wall` (the stair is filled), `village` (he comes up on the green).
## Run: godot --headless --path game --script res://scenes/valley/tests/test_barrow_mouth.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var _passed := 0
var _failed := 0
var _plant := ""


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("plant="):
			_plant = a.substr(6)
	_run.call_deferred()


func _ok(gid: String, cond: bool, what: String) -> void:
	_passed += 1 if cond else 0
	_failed += 0 if cond else 1
	print("  [%s] %s %s" % ["PASS" if cond else "FAIL", gid, what])


func _settle(n := 4) -> void:
	for _i in n:
		await physics_frame
	for _i in 2:
		await process_frame


func _spawn(base: String, cfg := {}) -> LivingValley:
	var lv := (load(VALLEY_SCENE) as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	if not cfg.is_empty():
		lv.apply_session_config(cfg)
	root.add_child(lv)
	return lv


func _free(lv: LivingValley) -> void:
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle()


func _at(lv: LivingValley, p: Vector3) -> String:
	lv.world.teleport_player(lv.player_actor, p)
	await _settle(2)
	lv.hud._sync_compass_and_prompt_from_parent()
	return lv.hud.prompt_text()


## By the forward key toward `goal`; how near he came (flat) and how high he stands.
func _walk(lv: LivingValley, goal: Vector3) -> float:
	var a := lv.player_actor
	var best := INF
	Input.action_press(&"move_forward")
	for _i in 900:
		var to := goal - a.global_position
		best = Vector2(to.x, to.z).length()
		if best < 0.35:
			break
		lv.player_ctrl.cam_yaw = atan2(-to.x, -to.z)
		await physics_frame
	Input.action_release(&"move_forward")
	await _settle(10)
	return best


func _run() -> void:
	var base := OS.get_user_data_dir().path_join("test_barrow_mouth")
	DirAccess.make_dir_recursive_absolute(base)
	var lv := _spawn(base)
	await _settle(6)
	var w := lv.world
	var out := w.barrow_out()
	var bp := w.barrow_pos
	var on := func(along: float, side := 0.0) -> Vector3:
		var p := bp + out * along + out.cross(Vector3.UP) * side
		return Vector3(p.x, w.ground_y_at(p.x, p.z) + 0.1, p.z)
	var want := "[@interact] " + String((BarrowEnd.text()["prompts"] as Dictionary)["mouth"])

	var wrong: Array[String] = []
	for along: float in [5.5, 3.5, 1.0, -1.0, -3.0, -4.5]:
		var said: String = await _at(lv, on.call(along))
		if said != want:
			wrong.append("%.1f m: '%s'" % [along, said])
	var green := w.world_pos(Vector3(w.anchors.dungeon_portal))
	for p: Vector3 in [bp + Vector3(0.0, 6.6, 0.0), green, green + Vector3(1.5, 0.2, 0.0), on.call(11.0)]:
		var said: String = await _at(lv, p)
		lv.action_context_interact()
		await _settle(2)
		if said.contains(String(BarrowEnd.text()["name"])) or lv._in_dungeon:
			wrong.append("%s: '%s', below %s" % [str(p.round()), said, str(lv._in_dungeon)])
	_ok("BM1", wrong.is_empty(), "its words from before the arch to the foot of the stair and nowhere else %s" % str(wrong))

	if _plant == "wall":
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		(cs.shape as BoxShape3D).size = Vector3(4, 6, 1)
		body.add_child(cs)
		w.add_child(body)
		body.global_position = bp - out * 1.5
	await _at(lv, on.call(12.0))
	var top: float = (on.call(2.0) as Vector3).y - 0.1
	var in_m := await _walk(lv, on.call(-4.8))
	var foot_y := lv.player_actor.global_position.y
	await _walk(lv, on.call(0.8))
	var out_m := await _walk(lv, on.call(10.0))
	_ok("BM2", in_m < 0.5 and foot_y < top - 1.85 and out_m < 0.5, "from the road to the foot of the stair (%.2f m short, %.2f m below the sill) and out again (%.2f m short)" % [in_m, top - foot_y, out_m])

	var m := ValleyMounts.of(lv)
	var slot := lv.local_slot
	m.grant_horse(slot)
	m.saddle_horse(slot)
	var hb := m.body(slot)
	hb.place(on.call(4.6, 1.2), PI)
	await _at(lv, on.call(5.2, -0.4))
	var rode := bool(m.mount(slot).get("ok", false))      # he comes riding and gets down before the arch
	await _settle(20)
	rode = bool(m.dismount(slot).get("ok", false)) and rode and String(m.horse_state(slot, "bramble")["state"]) == "at_large"
	await _settle(20)
	var horse := hb.global_position
	await _at(lv, on.call(5.2, -0.4))
	var by_her := String(m.interact_target(slot).get("kind", ""))
	await _at(lv, on.call(2.6))
	var by_arch := String(m.interact_target(slot).get("kind", ""))
	lv.action_context_interact()
	await _settle(4)
	var below := lv._in_dungeon and lv.player_actor.global_position.distance_to(w.dungeon_entrance_world()) < 1.0
	lv.action_context_interact()
	await _settle(30)
	if _plant == "village":
		w.teleport_player(lv.player_actor, green)
	var way := w.barrow_way_up()
	var facing := Vector3(sin(lv.player_actor.face_yaw), 0.0, cos(lv.player_actor.face_yaw)).dot(out)
	var off := lv.player_actor.global_position.distance_to(way["pos"])
	_ok("BM3", rode and below and by_her == "mount" and by_arch == "" and not lv._in_dungeon and off < 0.5 and lv.player_actor.is_on_floor() and facing > 0.99 and hb.global_position.distance_to(horse) < 0.5,
		"rode there %s, down %s; up %.2f m from the sill, looking out %.2f, the horse moved %.2f m; beside her the key is '%s', in the arch '%s'" % [rode, below, off, facing, hb.global_position.distance_to(horse), by_her, by_arch])

	lv.action_context_interact()
	await _settle(4)
	var path := base.path_join("barrow_mouth.rlmsav")
	lv.quick_save_base = path
	var saved := lv._in_dungeon and bool(lv.action_quick_save(true).get("ok", false))
	await _free(lv)
	lv = _spawn(base, {"save_path": path, "enable_autosave": false})      # what Continue on the title page does
	await _settle(10)
	lv.quick_save_base = path                      # and saved and loaded once more, from what was loaded
	saved = saved and lv._in_dungeon and bool(lv.action_quick_save(true).get("ok", false))
	await _free(lv)
	lv = _spawn(base, {"save_path": path, "enable_autosave": false})
	await _settle(10)
	lv.quick_save_base = path
	w = lv.world
	if _plant == "stray":
		ValleyMounts.of(lv).body(slot).place(green, 0.0)
		saved = saved and bool(lv.action_quick_save(true).get("ok", false))
	ValleyMounts.of(lv).body(slot).place(green, 0.0)
	saved = bool(lv.action_quick_load().get("ok", false)) and saved      # the quick load of the same journey brings her back too
	await _settle(10)
	var inside := lv._in_dungeon
	lv.action_context_interact()
	await _settle(30)
	if _plant == "village":
		w.teleport_player(lv.player_actor, green)
	off = lv.player_actor.global_position.distance_to(w.barrow_way_up()["pos"])
	var hb2 := ValleyMounts.of(lv).body(slot)
	var strayed := hb2.global_position.distance_to(horse)
	_ok("BM4", saved and inside and not lv._in_dungeon and off < 0.5 and strayed < 0.5, "saved below twice %s, loaded below %s, up %.2f m from the sill, the horse %.2f m from where he left her" % [saved, inside, off, strayed])

	var name_v := String(BarrowEnd.text()["name"])
	var road := FileAccess.get_file_as_string("res://quests/data/orientation.json")
	var there := w.landscape.get_district_at(w.barrow_pos)
	_ok("BM5", road.contains("\"label\": \"%s\"" % name_v) and not road.contains("Sunken Barrow") and there.contains(name_v) and want.contains(name_v), "the road, the district '%s' and the words say %s" % [there, name_v])
	await _free(lv)
	DirAccess.remove_absolute(path)
	print("SUMMARY test_barrow_mouth: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
