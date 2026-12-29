extends SceneTree
## Foes who throw a net or a flask of oil (FoeThrows, ThrownWorks), in the real Living Valley at the bandits' camp.
##   FT1  the skirmisher has a net and stands off with it; he winds up for as long as every telegraph must be seen, and throws it once
##   FT2  it comes down on a hero who stands: he crawls and cannot roll; planted, one who has walked aside is free
##   FT3  a blow and a try to roll tear it: he who fights it is out sooner than he who does nothing
##   FT4  a blow breaks his throw off, and his weapon is in his hand again
##   FT5  a flask breaks where the hero stood and burns him there, nobody's house and not in the hero's name
##   FT6  who has none throws none; the draw is the same twice and gives some men one, not all
##   FT7  a net in the hero's own hand is told how it is thrown
##   godot --headless --fixed-fps 60 --path game --script res://ai/tests/test_foe_throws.gd

const U := preload("res://people/tests/t_util.gd")
const FOE := "bandit_skirmisher"
var u = null
var lv: LivingValley
var ce: ValleyCombatEncounters


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _foe() -> Dictionary:
	return ce._targets_by_id[FOE]


## He and the hero whole, `dist` apart on open ground, he with `name` in reserve.
func _before(dist: float, name: String) -> void:
	var f := _foe()
	var a := lv.player_actor
	f["hp"] = f["max_hp"]
	f["poise"] = f["max_poise"]
	f["stagger_t"] = 0.0
	f["state"] = "chase"
	f["aggro"] = true
	f["cooldown_t"] = 0.0
	if name == "":
		f.erase("throws")
	else:
		f["throws"] = {"name": name, "left": 1, "at": ce.sim_time}
	var at: Vector3 = f["pos"]
	var best := at + Vector3(0.0, 0.1, dist)
	var bd := INF
	for i in 24:
		var p := at + Vector3(sin(i * TAU / 24.0), 0.0, cos(i * TAU / 24.0)) * dist
		p.y = lv.world.ground_y_at(p.x, p.z)
		if lv.thrown_works()._clear(at + Vector3(0.0, 1.2, 0.0), p + Vector3(0.0, 1.2, 0.0)) and absf(p.y - at.y) < bd:
			bd = absf(p.y - at.y)
			best = p + Vector3(0.0, 0.1, 0.0)
	lv.world.teleport_player(a, best)
	a.vitals.hp = a.vitals.max_hp
	a.vitals.stamina = a.vitals.max_stamina
	a.net_t = 0.0
	a.move_dir = Vector3.ZERO
	lv._revive_grace_t = 0.0
	await _settle(2)


## Until he winds up to throw; the seconds it took, or -1.
func _until_winds(most := 6.0) -> float:
	for i in int(most * 60.0):
		await physics_frame
		if String(_foe()["state"]) == "windup" and String(_foe()["attack_id"]) == FoeThrows.ATTACK:
			return i / 60.0
	return -1.0


## Until the thing has come down; {wind, flew}.
func _until_down() -> Dictionary:
	var out := {"wind": 0.0, "flew": false, "spot": lv.player_actor.global_position}
	for i in 360:
		await physics_frame
		if String(_foe()["state"]) == "windup":
			out.wind = float(out.wind) + 1.0 / 60.0
		var up := ce._enemy_arrows.any(func(r: Dictionary) -> bool: return r.has("throw") and ce._live_arrow(r) != null and ce._live_arrow(r).is_flying())
		out.flew = out.flew or up
		if out.flew and not up:
			break
	return out


func _run() -> void:
	u = U.new("foe_throws")
	var base := OS.get_user_data_dir().path_join("foe_throws")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base.path_join("saves")
	lv.prefs_dir = base.path_join("prefs")
	lv.enable_autosave = false
	root.add_child(lv)
	var t0 := Time.get_ticks_msec()
	while not lv._ready_done and Time.get_ticks_msec() - t0 < 240000:
		await process_frame
	await _settle(20)
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
		await _settle(3)
	lv.player_ctrl.input_enabled = false
	lv.session.weather_sim.weather_state = "clear"
	ce = lv.combat_encounters
	for f: Dictionary in ce._fighters:
		if String(f["id"]) != FOE:
			f["present"] = false
			f["pos"] = (f["pos"] as Vector3) + Vector3(0.0, -200.0, 0.0)
	await _net()
	await _broken()
	await _flask()
	_draws()
	await _told()
	lv.prepare_for_teardown()
	lv.queue_free()
	await _settle(8)
	quit(u.finish())


func _net() -> void:
	var a := lv.player_actor
	u.check(String((_foe().get("throws", {}) as Dictionary).get("name", "")) == "casting_net", "FT1 the skirmisher of the camp has a net", _foe().get("throws"))
	await _before(6.0, "casting_net")
	var began := await _until_winds()
	var down := await _until_down()
	u.check(began >= 0.0 and bool(down.flew) and float(down.wind) >= CombatProfiles.telegraph_min_sec() - 0.02, "FT1 he winds up in sight, and throws", [began, down])
	u.check(a.net_t > 0.0, "FT2 it is on the hero who stood", a.net_t)
	var dodged := a.dodge(Vector3.RIGHT)
	a.command(&"move", {"dir": Vector3.RIGHT})
	await _settle(2)
	u.check(not dodged and a.move_speed <= RigActor.WALK * RigActor.NET_PACE + 0.01, "FT2 he cannot roll, and crawls", [dodged, a.move_speed])
	a.net_t = 0.0
	await _settle(3)
	u.check(int((_foe()["throws"] as Dictionary).left) == 0, "FT1 he had one", _foe()["throws"])
	# planted: he is a step and a half aside when it comes
	await _before(6.0, "casting_net")
	await _until_winds()
	while String(_foe()["state"]) == "windup":
		await physics_frame
	var side := (a.global_position - (_foe()["pos"] as Vector3)).normalized().cross(Vector3.UP)
	lv.world.teleport_player(a, a.global_position + side * 2.0)
	await _until_down()
	u.check(a.net_t <= 0.0, "FT2 planted, he has gone aside: it lies beside him", a.net_t)
	# FT3
	var secs := {}
	for how: String in ["still", "fights"]:
		await _before(30.0, "")
		_foe()["aggro"] = false
		a.net_t = 3.0
		var t := 0.0
		while a.net_t > 0.0 and t < 5.0:
			if how == "fights" and int(t * 60.0) % 30 == 0:
				a.dodge(Vector3.RIGHT)
			await physics_frame
			t += 1.0 / 60.0
		secs[how] = t
	u.check(float(secs.still) > 2.8 and float(secs.fights) < float(secs.still) * 0.6, "FT3 he who fights it is out sooner", secs)


func _broken() -> void:
	await _before(6.0, "casting_net")
	await _until_winds()
	var f := _foe()
	ce._stagger_target(f, 0.6)
	await _settle(6)
	var w := (f["actor"] as EncounterActor).weapon
	u.check(String(f["state"]) != "windup" and int((f["throws"] as Dictionary).left) == 1 and w.visible and not f.has("throw_node")
		and (f["actor"] as EncounterActor).throws_model == "", "FT4 a blow breaks it off, and he has his weapon again", [f["state"], f["throws"], w.visible])


func _flask() -> void:
	var a := lv.player_actor
	await _before(6.5, "oil_flask")
	await _until_winds()
	await _until_down()
	var works := lv.thrown_works()
	u.check(works.fires.size() == 1 and int(works.fires[0].slot) == -1 and (works.fires[0].at as Vector3).distance_to(a.global_position) < 1.5,
		"FT5 it breaks where he stands, in nobody's name", works.fires.map(func(x: Dictionary) -> Array: return [x.slot, x.at]))
	_foe()["aggro"] = false
	_foe()["state"] = "idle"
	var hp := a.vitals.hp
	for i in 70:
		await physics_frame
	u.check(a.vitals.hp < hp - 4.0, "FT5 and burns him who stays in it", [hp, a.vitals.hp])
	works.clear()


func _draws() -> void:
	var has := 0
	var same := true
	for i in 200:
		var spec := {"id": "ft_%d" % i, "brain_id": FOE}
		var x := {"hostile": true}
		var y := {"hostile": true}
		FoeThrows.give(x, spec, 42)
		FoeThrows.give(y, spec, 42)
		same = same and x == y
		has += int(x.has("throws"))
	var archer := {"hostile": true, "ranged": true}
	FoeThrows.give(archer, {"id": FOE}, 42)
	u.check(same and has > 30 and has < 110 and not archer.has("throws"), "FT6 some have one, the same ones every time", has)


func _told() -> void:
	var g := lv.valley_gear.gear
	var it := GearMaker.make(g.ledger.data, "wpn.thrown.net", GearMaker.context(lv.session, 0, "middling", 700))
	g.take_new(it, false)
	g.equip(it.item_id)
	var want := Throwing.line("casting_net", "how")
	var read := false
	for i in 900:
		await physics_frame
		read = read or (want != "" and lv.hud._status_toast_lbl.text.contains(want))
		if read:
			break
	u.check(read, "FT7 he reads how a net is thrown", lv.hud._status_toast_lbl.text)
