extends "res://scenes/valley/tests/test_spell_burns_house.gd"
## A house burns and the town knows it, in the live valley (ValleyFireAlarm):
##   FA0  planted: before the fire, and with the alarm unhooked during it, the town makes small talk
##   FA1  the fire calls the household, the watch and those near, and not the whole town
##   FA2  the Bold come close, the rest stand out of the heat, all facing it; nobody stands inside a house
##   FA3  while it burns not one ordinary line is said, and the fire is cried
##   FA4  the bucket crew takes whoever the call brought
##   FA5  when it is over they say so and go back to their day
## godot --headless --path game --script res://scenes/valley/tests/test_fire_alarm.gd

var res: ValleyResidents
var fire_lines: Array = []


func _go() -> void:
	OS.set_environment("REALM_REGION", "0")
	var base := OS.get_user_data_dir().path_join("test_fire_alarm")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _frames(10)
	res = lv.ai_director.residents
	var tm: ValleyTownMarks = lv.world.town_marks
	var sp: ValleySpellCaster = lv._valley_spells()
	var id := "cottage_nw"
	var at := tm.house_pos(id)
	for pool: Array in ((AiData.load_doc("ambient_barks") as Dictionary)["fire"] as Dictionary).values():
		fire_lines.append_array(pool)
	var before := _talk(at)
	_ok("FA0", _ordinary(before) > 0 and _cried(before) == 0, "planted: before the fire %d ordinary lines, %d about fire" % [_ordinary(before), _cried(before)])
	lv.action_equip_weapon_in_slot(1, "spell_staff")
	var out2: Vector2 = res.places.home(id)["out"]
	lv.world.teleport_player(lv.player_actor, at + Vector3(out2.x, 0.0, out2.y) * 9.0 + Vector3(0.0, 0.3, 0.0))
	var site: ValleyMatterSite = null
	for i in 1200:
		site = sp.ensure_site_near(at)
		if site != null:
			break
		await _frames(1)
	lv.set_live_weather("clear")
	lv.action_select_spell(0)
	var t0 := Time.get_ticks_msec()
	var al: ValleyFireAlarm = lv._fire_crew.alarm
	while al.fire.is_empty() and Time.get_ticks_msec() - t0 < 90000:
		await _cast_at(sp, at + Vector3(0.0, 2.9, 0.0))
	var guards := 0
	var own := 0
	for a: ValleyResidents.Agent in res.agents:
		if al.called.has(a.eid):
			guards += int(String(a.person.get("role", "")) == "guard")
			own += int(String(a.person.get("home", "")) == id)
	_ok("FA1", al.burns() and al.called.size() >= 4 and al.called.size() <= ValleyFireAlarm.CALLED_MAX + guards + own and guards > 0,
		"the fire at %s calls %d of %d: %d of the household, %d of the watch" % [String(al.fire.get("site", "")), al.called.size(), res.agents.size(), own, guards])
	var crew := {}
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 60000:
		await _frames(5)
		if Time.get_ticks_msec() - t0 > 20000 and crew.is_empty():
			_stand(al)
			crew["looked"] = true
		for eid: int in res.external_hold:
			if al.called.has(eid) and StringName(sp.resident_state(eid).get("state", &"idle")) in [&"fetch", &"throw"]:
				crew[eid] = true
	var during := _talk(at)
	_ok("FA3", al.burns() and _ordinary(during) == 0 and _cried(during) >= 10, "while it burns: %d ordinary lines, %d about the fire, as %s" % [_ordinary(during), _cried(during), str(during.slice(0, 4))])
	res.alarm = null
	var deaf := _talk(at)
	res.alarm = al
	_ok("FA0", _ordinary(deaf) > 0, "planted: with the alarm unhooked they say %d ordinary lines before a burning house" % _ordinary(deaf))
	_ok("FA4", crew.size() > 1, "%d of those called carry water" % (crew.size() - 1))
	sp.remove_site(site)
	site = null
	t0 = Time.get_ticks_msec()
	while al.burns() and Time.get_ticks_msec() - t0 < 40000:
		await _frames(5)
	var after := _talk(at)
	while not al.fire.is_empty() and Time.get_ticks_msec() - t0 < 120000:
		await _frames(5)
	await create_timer(2.0).timeout
	var still := 0
	for a2: ValleyResidents.Agent in res.agents:
		still += int(a2.activity == ValleyFireAlarm.ACTIVITY or res.external_hold.has(a2.eid))
	_ok("FA5", _ordinary(after) == 0 and _cried(after) > 0 and al.fire.is_empty() and al.called.is_empty() and still == 0,
		"over: they say %s; then %d are still at it" % [str(after.slice(0, 3)), still])
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _frames(5)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


## Ten minutes of standing beside one after the other of those round the house: what the gate lets through.
func _talk(at: Vector3) -> Array:
	var said: Array = []
	var strip: Variant = res.gate._strip
	res.gate._strip = null                 # (its captions leave in real time; these ten minutes pass at once)
	var near := res.agents.filter(func(a: ValleyResidents.Agent) -> bool:
		return a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.pos.distance_to(at) < ValleyFireAlarm.HEARD_M)
	for i in 600:
		if near.is_empty():
			break
		var a: ValleyResidents.Agent = near[int(float(i) / 20.0) % near.size()]
		var n := res.gate.shown
		res.gate.now_s += 1.0
		for b: ValleyResidents.Agent in near:
			b.t += 1.0                    # (the draw for a line is by the speaker's own time)
		res.tick_barks(1.0, a.pos + Vector3(1.0, 0.0, 0.0), Vector3.ZERO)
		if res.gate.shown > n:
			said.append(String(res.gate.last_record.text))
	res.gate._strip = strip
	return said


func _cried(lines: Array) -> int:
	return lines.filter(func(l: String) -> bool: return fire_lines.has(l)).size()


func _ordinary(lines: Array) -> int:
	return lines.size() - _cried(lines)


func _stand(al: ValleyFireAlarm) -> void:
	var c := Vector2((al.fire.at as Vector3).x, (al.fire.at as Vector3).z)
	var bad: Array[String] = []
	var n := 0
	for a: ValleyResidents.Agent in res.agents:
		if not al.called.has(a.eid) or a.phase != ValleyResidents.PH_AT or res.external_hold.has(a.eid):
			continue
		n += 1
		var p := Vector2(a.pos.x, a.pos.z)
		var d := p.distance_to(c)
		var bold := ValleyFireAlarm.bold_of(String(a.person.get("role", ""))) >= 50
		var off := absf(wrapf(atan2(c.x - p.x, c.y - p.y) - a.yaw, -PI, PI))
		if (bold and d > 20.0) or (not bold and d < 22.0) or off > 0.3 or res.nav.box_index_at(p, 0.0) >= 0:
			bad.append("%s %s %.1f m, %.2f rad off" % [a.key, "bold" if bold else "timid", d, off])
	_ok("FA2", n >= 2 and bad.is_empty(), "%d stand and watch, each in their place %s" % [n, str(bad)])
