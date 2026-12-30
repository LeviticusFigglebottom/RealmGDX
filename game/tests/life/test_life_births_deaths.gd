extends "res://tests/life/test_fix_crime.gd"
## People with lives (docs/cloud/x/lives.md, V129), from New Journey: a neighbour dies, the town speaks of it, the player
## stands at the graveside, an heir takes the post and the house, a child is born and he leaves a few coppers. Keys, the
## Flagon's bed and card, the talk panel. The rules' years are in test_lives_rules (seconds).
## STAGED: which day. The rules are asked for the next death and birth (TownLives.next_death, on a copy; asked again on the way) and the days
## up to the eve pass by the valley's one way (ValleyLawLife.pass_minutes); no death or birth is made or moved.
##   LB0  New Journey: the town's lives begin, nineteen posts kept, nobody spoken of
##   LB1  after a night at the Flagon a neighbour has died: the toast and the journal say who, why and when the burial is;
##        the post is empty and nobody by that key walks the town
##   LB2  a neighbour, asked, speaks of the dead by name, once
##   LB3  the next day the bereaved stand at the graveside before noon, by the shrine; the key stands with them; those
##        there think better of him, once; after that the stone is read
##   LB4  F5 and F9 keep the dead, the grave and who came
##   LB5  the heir has the post within days: another name in the town and over the talk, their own face, and a word about
##        the late keeper; the heir stands where the late keeper stood
##   LB6  a child is born: told, a cradle by the door by day, a gift once, and the parent (one of the walked) keeps home
##   LB7  a season away is caught up in under 0.1 s and told in one line
##   LB8  PLANTED: a town whose heirs never come is caught by LB5's look at the posts
##   CR12 zero script errors, zero orphan nodes (the shared end)
##   godot --headless --path game --script res://tests/life/test_life_births_deaths.gd

const SEED := 11


func _res() -> ValleyResidents:
	return v.ai_director.residents


func _st() -> Dictionary:
	return v.session.deeds.store.lives


func _life() -> ValleyLivesLife:
	return ValleyLife.of(v).provider("lives") as ValleyLivesLife


func _today() -> int:
	return tick() / 1440


## Lets time pass by the valley's one way until `minute` of day `day`.
func _until(day: int, minute: int) -> void:
	await _esc()
	while day * 1440 + minute > tick():
		ValleyLawLife.pass_minutes(v, mini(1440, day * 1440 + minute - tick()))
		await _frames(4)
	await _frames(30)


## Posts nobody has kept for longer than the rules allow.
func _overdue() -> Array:
	var out: Array = []
	for key: String in _st()["empty"]:
		if _today() > int(_st()["empty"][key]):
			out.append(key)
	return out


func _journal_has(text: String) -> bool:
	return text in JSON.stringify(v.session.surfaces.player_state(slot)) or text in var_to_str(v.session.surfaces._players[slot])


## Waits until the town has told of `text`.
func _heard(text: String) -> void:
	for _i in 60:
		if text in _life().last_text:
			return
		await _frames(30)


## Somebody out and about to speak to (not `not_key`), E, the panel's opening lines of kind "lives"; "" when nobody would.
func _talk_lives(want: Callable, tries := 30) -> Dictionary:
	for _t in tries:
		await _esc()
		var best: ValleyResidents.Agent = null
		for a: ValleyResidents.Agent in _res().agents:
			if a.phase in [ValleyResidents.PH_AT, ValleyResidents.PH_WALK] and a.activity != "stall_front" and want.call(a) \
					and (best == null or a.pos.distance_to(v.player_actor.global_position) < best.pos.distance_to(v.player_actor.global_position)):
				best = a
		if best == null:
			ValleyLawLife.pass_minutes(v, 30)
			await _frames(30)
			continue
		var key := best.key
		for _s in 4:                               # they walk on meanwhile: after them
			await LJ.walk_to(self, v, best.pos, 0.9)
			if best.pos.distance_to(v.player_actor.global_position) < 1.8:
				break
		LJ.face(v, best.pos)
		await _frames(1)
		await _key(&"interact")
		var tk := ValleyTalk.of(v)
		if tk.is_open() and tk.talking_key == key:
			var said := ""
			for l: Dictionary in tk.last_response.get("lines", []):
				if String(l.get("kind", "")) == "lives":
					said = String(l["text"])
			return {"key": key, "said": said, "speaker": String(tk.last_response.get("speaker", ""))}
		await _esc()
		ValleyLawLife.pass_minutes(v, 20)
		await _frames(40)
	return {}


func _run() -> void:
	_log = _Log.new()
	OS.add_logger(_log)
	await _frames(2)
	var base := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	var j: Dictionary = await LJ.begin(self, "life_lives", "old_empire", SEED)
	v = j.get("v")
	if _gate("LB0", bool(j.get("ok", false)) and not _st().is_empty() and (_st()["born"] as Dictionary).size() == 19 and (_st()["posts"] as Dictionary).is_empty(),
			"New Journey: the town's lives begin, every post kept", String(j.get("error", ""))):
		slot = v.local_slot
		await _live()
	await _end(j, base)


func _live() -> void:
	var dl: ValleyDeeds = v.session.deeds
	var places := _res().places
	await _frames(30)

	var flat := true
	var ys: Array = []
	for i in places.anchor_count("burying", "grave"):
		var at := places.anchor("burying", "grave", i)
		var lo := 1e9
		var hi := -1e9
		for o: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, 2), Vector2(-1, -1)]:
			lo = minf(lo, places.ground_y(at + o))
			hi = maxf(hi, places.ground_y(at + o))
		flat = flat and hi - lo < 1.2 and _res().nav.box_index_at(at, 0.4) < 0
		ys.append("%.1f/%.1f%s" % [lo, hi, "" if _res().nav.box_index_at(at, 0.4) < 0 else "!"])
	_gate("LB0b", flat, "the burying ground is open, even ground", str(ys))

	# ---- LB1: a night, and one is gone ----
	var nx := TownLives.next_death(_st(), dl.lives_ctx())
	print("  next: %s; today %d, head count %d" % [str(nx), _today(), int(dl.lives_ctx().get("pop", 0))])
	if not _gate("LB1a", not nx.is_empty(), "the rules know whom the town loses next"):
		return
	# The answer holds while hunger, sickness and the head count stand as they are: asked again on the way there.
	for _i in 60:
		if nx.is_empty() or int(nx["day"]) <= _today() + 1:
			break
		await _until(_today() + maxi(1, (int(nx["day"]) - _today() - 1) / 2), 12 * 60)
		nx = TownLives.next_death(_st(), dl.lives_ctx())
	print("  the eve: %s; today %d" % [str(nx), _today()])
	var key := String(nx.get("key", ""))
	var late := String(TownLives.holder(_st(), key)["name"])
	await _until(int(nx["day"]) - 1, 20 * 60)
	var slept := await _rest()
	if _today() < int(nx["day"]):
		await _until(int(nx["day"]), 7 * 60)
	await _heard(late)
	var f: Dictionary = {}
	for g: Dictionary in _st()["funerals"]:
		if String(g["key"]) == key:
			f = g
	var ag := _res().agent(key)
	_gate("LB1", slept > 0 and not f.is_empty() and late in _life().last_text and "tomorrow at noon" in _life().last_text and _journal_has(late)
		and (_st()["empty"] as Dictionary).has(key) and (ag.phase == ValleyResidents.PH_INDOORS or ag.phase == ValleyResidents.PH_WALK),
		"a neighbour has died in the night: told, in the journal, the post empty", "slept %d; '%s'; phase %s" % [slept, _life().last_text, ag.phase])
	if f.is_empty():
		return

	# ---- LB2: the town speaks of it ----
	var t := await _talk_lives(func(a: ValleyResidents.Agent) -> bool: return a.age != "child" and a.key != key)
	var said1 := String(t.get("said", ""))
	await _esc()
	var t2 := await _talk_lives(func(a: ValleyResidents.Agent) -> bool: return a.key == String(t.get("key", "")), 8)
	_gate("LB2", String(f["first"]) in said1 and not (String(f["first"]) in String(t2.get("said", ""))), "asked, a neighbour speaks of the dead, once",
		"%s: '%s' then '%s'" % [t.get("speaker", ""), said1, t2.get("said", "")])

	# ---- LB3: the graveside ----
	await _until(int(f["day"]), 9 * 60 + 35)
	var t0 := Time.get_ticks_msec()
	while ValleyLivesLife.minute(v) < 11 * 60 + 5 and Time.get_ticks_msec() - t0 < 240000:
		await _frames(30)
	var grave := ValleyLivesLife.grave_at(v, int(f["grave"]))
	await LJ.walk_to(self, v, grave + Vector3(0.6, 0.0, 3.2), 0.0)
	LJ.face(v, grave)
	await _frames(20)
	var there: Array = []
	for a: ValleyResidents.Agent in _res().agents:
		if a.activity == "mourning" and a.pos.distance_to(grave) < 6.0:
			there.append(a.key)
	var p1 := LJ.prompt(v)
	var pid := dl.person_of(slot)
	var one := int(dl.store.person_by_key(StringName(String((f["with"] as Array)[0]))))
	var op0 := int(dl.store.opinion(one, pid))
	await _key(&"interact")
	await _frames(4)
	var op1 := int(dl.store.opinion(one, pid))
	var line := _life().last_text
	var p2 := LJ.prompt(v)
	await LJ.walk_to(self, v, grave + Vector3(0.0, 0.0, 1.2), 0.0)
	LJ.face(v, grave)
	await _frames(4)
	if "Read the stone" in LJ.prompt(v):
		await _key(&"interact")
	_gate("LB3", there.size() >= 3 and String(f["first"]) in p1 and "Stand with them" in p1 and op1 > op0 and slot in (f["came"] as Array) and not ("Stand with them" in p2)
		and late in _life().last_text and "aged %d" % int(f["age"]) in _life().last_text, "the bereaved stand there at noon, he stands with them once, and the stone stays",
		"there %s, '%s' -> '%s' opinion %d to %d; '%s'; stone '%s'" % [there, p1, p2, op0, op1, line, _life().last_text])

	# ---- LB4: F5, F9 ----
	await _esc()
	var was := var_to_str(_st()["graves"]) + var_to_str(_st()["funerals"]) + var_to_str(_st()["born"])
	await LJ.press(self, v, &"quick_save")
	await _frames(3)
	dl.store.lives["graves"] = []                      # PLANTED: what the load must bring back
	await LJ.press(self, v, &"quick_load")
	await _frames(20)
	dl = v.session.deeds
	_gate("LB4", was == var_to_str(_st()["graves"]) + var_to_str(_st()["funerals"]) + var_to_str(_st()["born"]), "F5 and F9 keep the dead, the grave and who came")

	# ---- LB5: the heir ----
	TownLives.planted_no_heirs = true
	var due := int((_st()["empty"] as Dictionary)[key])
	await _until(due + 1, 8 * 60)
	_gate("LB8", key in _overdue(), "PLANTED: a town whose heirs never come leaves the post overdue")
	TownLives.planted_no_heirs = false
	await _until(due + 2, 10 * 60)
	await _heard("taken" if not (key in (TownLives.cfg()["sworn"]["keys"] as Array)) else "named")
	var h := TownLives.holder(_st(), key)
	ag = _res().agent(key)
	var told := _life().last_text
	var t3 := await _talk_lives(func(a: ValleyResidents.Agent) -> bool: return a.key == key, 60)
	_gate("LB5", _overdue().is_empty() and String(h["name"]) != late and ag.speaker == String(h["speaker"]) and int(ag.person.get("gen", 0)) >= 2 and _journal_has(String(h["name"]))
		and String(t3.get("speaker", "")) == String(h["name"]) and String(f["first"]) in String(t3.get("said", "")) and ag.activity != "asleep",
		"another has the post: named, seen, and speaking of the late keeper", "%s; '%s'; %s says '%s', %s" % [h["name"], told, t3.get("speaker", ""), t3.get("said", ""), ag.activity])
	await _esc()

	# ---- LB6: a child ----
	var b: Dictionary = {}
	for _d in 400:
		if not (_st()["babies"] as Array).is_empty():
			b = _st()["babies"][0]
			if _today() - int(b["born"]) <= 5:
				break
		await _until(_today() + 1, 10 * 60)
	if b.is_empty():
		_gate("LB6", false, "a child is born within a year")
	else:
		await _until(_today() + (0 if ValleyLivesLife._by_day(v) else 1), maxi(10 * 60, posmod(tick(), 1440)))
		var cr := ValleyLivesLife.cradle_at(v, b)
		await LJ.walk_to(self, v, cr, 0.8)
		LJ.face(v, cr)
		await _frames(10)
		var q1 := LJ.prompt(v)
		law().pay(slot, 40)
		var c0 := purse()
		await _key(&"interact")
		await _frames(4)
		var c1 := purse()
		var q2 := LJ.prompt(v)
		await _key(&"interact")
		await _frames(4)
		_gate("LB6", String(b["first"]) in q1 and "Leave" in q1 and c0 - c1 == int(TownLives.rule("gift_cost")) and purse() == c1 and "Look in on" in q2 and _journal_has(String(b["first"])),
			"a child by the door: a gift once, then a look", "'%s' -> '%s'; %d then %d; '%s'; parent %s" % [q1, q2, c0 - c1, c1 - purse(), _life().last_text, b["parent"]])
	# The walked parent's week at home, by the table the residents live by.
	var plan := TownLives.plan({"empty": {}, "funerals": [], "babies": [{"born": _today(), "key": "vela_loom", "minds": "tessa_road"}]}, "vela_loom", _today(), 720)
	_gate("LB6b", String(plan["activity"]) == "seated_home_door" and places.homes.has(String(_res().agent("vela_loom").person["home"])), "a walked parent sits at the door that week")

	# ---- LB7: a month away ----
	var t9 := Time.get_ticks_usec()
	TownLives.advance(_st().duplicate(true), null, dl.lives_ctx(), _today() + 120)
	var ms := (Time.get_ticks_usec() - t9) / 1000.0
	var from := _today()
	v.session.chronicle.call(&"run_to_tick", tick() + 120 * 1440)
	t9 = Time.get_ticks_usec()
	dl.live_on(_today())
	var ms2 := (Time.get_ticks_usec() - t9) / 1000.0
	dl.sync()
	_life().last_text = ""
	await _heard("While you were away")
	var news := (_st()["news"] as Array).filter(func(x: Dictionary) -> bool: return int(x["day"]) > from and int(x["day"]) < _today() - 1)
	_gate("LB7", ms < 100.0 and ms2 < 100.0 and int(_st()["day"]) == _today() and not news.is_empty() and _life().last_text.begins_with("While you were away"),
		"a season away is lived in one go, in a moment, and told in one line", "%.1f and %.1f ms, %d pieces of news; '%s'" % [ms, ms2, news.size(), _life().last_text])
