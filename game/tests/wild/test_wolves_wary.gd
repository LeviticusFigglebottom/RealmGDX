extends SceneTree
## Cloud Y (the lead, 25 December): by day, in a world that is not wild, the wood's pack starts on nobody, but he meets it. New Journey.
##   WW1  at noon he comes up to 24 m: they stand up, look at him, one gives voice; nobody springs in half a minute, his health is whole
##   WW2  he comes on: they go off, and are farther from him than he let them be
##   WW3  he limps: they come nearer than they let a sound man come, and still do not spring
##   WW4  a blow wakes them as ever
##   WW5  planted: the same man at the same spot with the rest called off is started on
## Run: godot --headless --path game --script res://tests/wild/test_wolves_wary.gd

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _nearest(ce: Object, at: Vector3) -> float:
	var d := INF
	for w: Dictionary in ce.get(&"_wolves"):
		if bool(w["alive"]):
			d = minf(d, Vector2((w["pos"] as Vector3).x - at.x, (w["pos"] as Vector3).z - at.z).length())
	return d


func _angry(ce: Object) -> bool:
	return (ce.get(&"_wolves") as Array).any(func(w: Dictionary) -> bool: return bool(w["aggro"]) or String(w["state"]) in ["windup", "active", "howl"])


func _run() -> void:
	var p := QP.new(self, "y_wolves")
	if not await p.boot(true, "free_cities", 11):
		_gate("WW0", false, "New Journey boots")
		quit(1)
		return
	var v: LivingValley = p.v
	var ce: Object = v.combat_encounters
	var pl := ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	v.session.chronicle.call(&"run_to_tick", int(v.session.chronicle.call(&"get_tick")) + posmod(11 * 60 - posmod(int(ValleyPlaces._tick(v)), 1440), 1440))
	await p.frames(30)
	var why := "hour %.1f, wild %d, den %d, %s" % [ValleyPlaces.hour(v), pl._wild_level(v), int(pl.history_den(v).get("beasts", 0)), pl.season_now(v)]
	var den: Vector3 = ce.get(&"_wolf_home")
	var place := func(m: float) -> void:
		var q := den + Vector3(-m, 0.0, 0.0)
		LJ.stand(v, Vector3(q.x, v.world.ground_y_at(q.x, q.z), q.z), den)
	var hp0: int = int(v.session.surfaces.call(&"player_state", v.local_slot).get("hp", 0))
	place.call(24.0)
	var howled := false
	var sprang := false
	var looked := 0
	for i in 420:
		await p.frames(1)
		sprang = sprang or _angry(ce)
		for w: Dictionary in ce.get(&"_wolves"):
			howled = howled or (String(w.get("wary", "")) == "look" and String(w["frame"]) == "howl")
			looked += int(String(w.get("wary", "")) == "look")
	var me: Vector3 = v.player_actor.global_position
	var at_first := _nearest(ce, me)
	_gate("WW1", bool(ce.get(&"wolves_wary")) and howled and looked > 60 and not sprang and int(v.session.surfaces.call(&"player_state", v.local_slot).get("hp", 0)) >= hp0,
		"by day they stand up, look and give voice, and nobody springs", "%s | howled %s, looked %d, sprang %s, nearest %.1f m" % [why, howled, looked, sprang, at_first])
	var lead: Vector3 = (ce.get(&"_wolves") as Array)[0]["pos"]      # straight at the foremost, to nine metres
	var to := (me - lead).normalized() * 9.0
	LJ.stand(v, Vector3(lead.x + to.x, v.world.ground_y_at(lead.x + to.x, lead.z + to.z), lead.z + to.z), lead)
	await p.frames(1)
	var near := _nearest(ce, v.player_actor.global_position)
	var t_off := Time.get_ticks_msec()
	var went_s := 0.0                                      # by the pack's own clock: a slow machine gives it four seconds in a minute
	while went_s < 30.0 and Time.get_ticks_msec() - t_off < 300000:
		await p.frames(1)
		went_s += minf(root.get_process_delta_time(), 0.1)
		sprang = sprang or _angry(ce)
		if _nearest(ce, v.player_actor.global_position) > 25.0:
			break
	var gone := _nearest(ce, v.player_actor.global_position)
	_gate("WW2", gone > 25.0 and gone > near and not sprang, "he comes on, and they go off", "%.1f m, then %.1f m after %.1f s of theirs (%.0f s here)" % [near, gone, went_s, (Time.get_ticks_msec() - t_off) / 1000.0])
	# a man who limps, met anew
	for w: Dictionary in ce.get(&"_wolves"):
		w.erase("wary")
		w["pos"] = w["home_pos"]
		w["state"] = "patrol"
		w["aggro"] = false
	v.session.surfaces.call(&"set_hp", v.local_slot, 25)
	place.call(24.0)
	var closest := INF
	for i in 700:
		await p.frames(1)
		sprang = sprang or _angry(ce)
		closest = minf(closest, _nearest(ce, v.player_actor.global_position))
	_gate("WW3", closest < 15.0 and not sprang, "to one who limps they come nearer, and do not spring", "%.1f m, lure %.1f" % [closest, float(ce.get(&"wolf_lure"))])
	ce.call(&"_alert_wolf_pack", "wolf_alpha")
	await p.frames(5)
	_gate("WW4", _angry(ce), "a blow wakes them")
	ce.call(&"stand_down")
	v.session.surfaces.call(&"set_hp", v.local_slot, 100)
	pl._rests = ["%d:%d:%d" % [v.session.get_instance_id(), ValleyPlaces.today(v), int(ValleyPlaces.hour(v) * 2.0)], false]
	ce.call(&"set_wolves_wary", false)
	for w: Dictionary in ce.get(&"_wolves"):
		w["pos"] = w["home_pos"]
		w["state"] = "patrol"
		w["aggro"] = false
	place.call(12.0)
	var woke := false
	for i in 300:
		await p.frames(1)
		woke = woke or _angry(ce)
	_gate("WW5", woke, "planted: with the rest called off the same man is started on")
	print("test_wolves_wary: %d/%d passed" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)
