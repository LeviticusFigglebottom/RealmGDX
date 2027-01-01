extends "res://tests/z/probe_reach.gd"
## Cloud Z: a journey saved in one build and opened in another. --phase=write --dir=D [--place=hamlet_1] in the old tree, --phase=read --dir=D in the new.
const Lib := preload("res://tests/saves/home_land_lib.gd")

func _now(what: String) -> Dictionary:
	var p := v.player_actor.global_position
	var l := OrientationLine.of(v.session)
	var d := {"pos": [snappedf(p.x, 0.1), snappedf(p.z, 0.1)], "purse": TownLife.money_of(v.session, v.local_slot), "hour": snappedf(TownLife.hour_of(v), 0.1),
		"line": l.status(0), "step": l.current_step_id(0), "goal": v.hud.goal_text(), "start": String((v.session.game_session.config_overrides as Dictionary).get("start.place", ""))}
	print("ACROSS %s %s" % [what, JSON.stringify(d)])
	return d

func _run() -> void:
	E = Eyes.new(self)
	var dir := String(opt["dir"])
	DirAccess.make_dir_recursive_absolute(dir)
	if opt["phase"] == "write":
		if not await _begin():
			quit(1)
			return
		await D.wait_ground()
		await D.frames(200)
		await D.run_to(LJ.ground(v, v.player_actor.global_position + Vector3(6, 0, 4)))
		await D.frames(120)
		v.quick_save_base = dir.path_join("old.rlmsav")
		var was := _now("written")
		var r: Dictionary = v.action_quick_save(true)
		print("ACROSS saved ", r.get("ok"), " ", v.quick_save_path(), " seed ", opt["seed"])
		var f := FileAccess.open(dir.path_join("was.json"), FileAccess.WRITE)
		f.store_string(JSON.stringify({"was": was, "path": v.quick_save_path()}))
		f.close()
		await D.finish()
		quit(0 if r.get("ok") else 1)
		return
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("was.json")))
	v = await Lib.open(self, dir, {"seed": int(opt["seed"]), "save_path": w["path"]})
	var held := 0
	while v.world.is_held(v.player_actor) and held < 3000:
		held += 1
		await physics_frame
	for _i in 300:
		await physics_frame
	var now := _now("read")
	var o: Dictionary = w["was"]
	var bad := 0
	for k: String in ["pos", "purse", "line", "step", "start"]:
		var same := str(now[k]) == str(o[k]) or (k == "pos" and Vector2(now[k][0], now[k][1]).distance_to(Vector2(o[k][0], o[k][1])) < 1.0) or (k == "purse" and int(now[k]) == int(o[k]))
		bad += int(not same)
		print("  %s %s: %s, was %s" % ["ok  " if same else "FAIL", k, now[k], o[k]])
	print("  INFO journal: ", ValleyOrientation.of(v).way_words())
	var sv: Dictionary = v.action_quick_save(true)
	bad += int(not sv.get("ok"))
	print("  %s saved again" % ("ok  " if sv.get("ok") else "FAIL"))
	await Lib.close(self, v)
	quit(bad)
