extends "res://tests/w_travel/test_w_court_live.gd"
## A court day at the valley's bench as a player meets it (ValleyCourtDay; people lane): real people of the town are fetched
## and come on their own feet, the card opens when they stand, the verdict is seen, and they go home with it.
##   D1  a case chosen at the bench is called: nobody is moved at once, the card does not open, nothing can be judged yet
##   D2  everybody walks (no step longer than a stride) and stands at a place of their own; then the case's card opens
##   D3  saved and loaded at each step (called, gathering, sitting, verdict, home) it goes on, and nobody is lost or held twice
##   D4  who sleeps, is away, is held by somebody else or stands by a fight is not taken but named; without the accused the case waits
##   D5  the player goes away: the reeve judges, never gaol
##   D6  to the stocks: the accused's own body is led there and kept, can be spoken to, their work says who is away; let out, they go back
##   D7  the talk of the evening knows the verdict: the accused, the wronged one, the town
##   D8  a newcomer's town holds its bench by itself on the second day; the player may speak for the accused
##   D10 the player may give gaol; it holds after a load, and they stay within reach
##   D11 the town's clock runs on while the bench sits, and neither the call nor the verdict makes it jump
##   D9  at the end nobody is held, nobody is staged
##   godot --headless --path game --script res://tests/w_travel/test_court_day.gd

const InStocksTest := preload("res://ai/tests/test_in_stocks.gd")
const DT := 0.1
var _stride := 0.0
var _who := ""
var _jump := false


func _run() -> void:
	print("== a court day at the bench ==")
	_tmp_root = OS.get_user_data_dir().path_join("court_day_tmp")
	_rm_tree(_tmp_root)
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var b := await _boot("day", {}, true)
	var v: LivingValley = b["valley"]
	if v != null:
		await _with_a_seat(v)
		await _free(b)
	b = await _boot("day_new", {}, false)
	v = b["valley"]
	if v != null:
		await _without(v)
		await _free(b)
	_rm_tree(_tmp_root)
	print("COURT_DAY_SUMMARY: passed=%d failed=%d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


## Seconds of the town, in steps of a tenth, until `done` or `most`; every step of the called ones is measured.
func _pump(day: ValleyCourtDay, most: float, done := Callable()) -> bool:
	var was := {}
	for i in int(most / DT):
		var r := day.residents()
		for id: int in day._held:
			was[id] = day._held[id].pos
		r.tick(DT)
		day.tick(DT)
		if _jump and not day._held.is_empty():
			(day._held.values()[0] as ValleyResidents.Agent).pos.x += 2.0
		for id: int in day._held:
			if was.has(id):
				var d := Vector2(was[id].x - day._held[id].pos.x, was[id].z - day._held[id].pos.z).length()
				if d > _stride:
					_stride = d
					_who = "%s at %s" % [day._held[id].key, day.step()]
		if done.is_valid() and bool(done.call()):
			return true
		if i % 200 == 199:
			await process_frame
	return false


## Builds the body of one of the residents, as with a window, and poses it once. A pose that breaks off does not count as drawn.
func _drawn(r: ValleyResidents, a: ValleyResidents.Agent) -> bool:
	if r._rigs == null:
		r._rigs = CrowdRigFactory.new(false, r.culture)
		r._own_rigs = true
	var until := Time.get_ticks_msec() + 60000
	while a.rig == null and Time.get_ticks_msec() < until:
		r._rigs.begin_frame()
		r._build_rig(a)
		await process_frame
	if a.rig == null:
		return false
	var was := a.draws
	r._pose_agent(a, DT, [], false)
	return a.draws == was + 1


## How far from upright the thing in their right hand is, by its longest side; 180 for an empty hand.
static func _lean(a: ValleyResidents.Agent) -> float:
	var it := a.rig.held(&"weapon_r") if a.rig != null else null
	if it == null:
		return 180.0
	var box := AABB()
	var from := it.global_transform.affine_inverse()
	for m: Node in it.find_children("*", "MeshInstance3D", true, false) + ([it] if it is MeshInstance3D else []):
		var b: AABB = from * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	var axis := it.global_basis * Basis.IDENTITY[box.get_longest_axis_index()]
	return rad_to_deg(axis.normalized().angle_to(Vector3.UP if axis.y >= 0.0 else Vector3.DOWN))


func _reload(v: LivingValley, forget := false) -> void:
	var ad := ValleyCourt.adapter_of(v.session)
	var enc := SaveGame.encode_json_payload(ad.save_shared_dict())
	var back: Variant = SaveGame.decode_json_payload(enc["bytes"])["value"]
	if forget:
		_strike(back)
	ad.begin_staged_load()
	ad.load_shared_dict(back)


## Planted: a save that knows nothing of the sitting.
func _strike(d: Variant) -> void:
	if d is Dictionary:
		(d as Dictionary).erase("sitting")
		for k: Variant in d:
			_strike(d[k])
	elif d is Array:
		for e: Variant in d:
			_strike(e)


func _held_right(day: ValleyCourtDay) -> bool:
	var r := day.residents()
	var n := 0
	for a: ValleyResidents.Agent in r.agents:
		n += 1 if a.summoned and a.kept == &"" else 0
	return n == day._held.size() and day._held.values().all(func(a: ValleyResidents.Agent) -> bool: return r.external_hold.has(a.eid))


## Does the town's clock move on by itself within twenty seconds of real frames?
## (The clock the player sees. The Chronicle's own tick stands until its next hour, whoever sits.)
func _clock_runs(v: LivingValley) -> bool:
	var from := _minute(v)
	var until := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < until:
		await process_frame
		if _minute(v) >= from + 1.0:
			return true
	return false


func _minute(v: LivingValley) -> float:
	return v.atmosphere_rig.get_hour() * 60.0


func _first_case(ct: ValleyCourt) -> Dictionary:
	for cs: Dictionary in ct.docket():
		if ct.day._agent(int(cs["accused"])) != null:
			return cs
	return {}


func _new_case(ct: ValleyCourt, accused_key: String, wronged_key: String) -> int:
	var store := ct._store()
	var t := ct.town(ct._sid())
	ct._add_case(t, store, ct._tick() / 1440, int(store.person_by_key(StringName(accused_key))), int(store.person_by_key(StringName(wronged_key))), "brawling with {victim}", "Assault", 15, "deed", 0, ct._tick())
	return int(t["docket"].back()["id"])


func _up(day: ValleyCourtDay, keys: Array) -> void:
	for k: String in keys:
		var a := day.residents().agent(k)
		if a.phase in [ValleyResidents.PH_INDOORS, ValleyResidents.PH_AWAY]:
			a.phase = ValleyResidents.PH_AT
			a.activity = "browsing"


func _with_a_seat(v: LivingValley) -> void:
	ValleyLordWorks.find(v).refresh()
	var ct := ValleyCourt.find(v)
	var day := ct.day
	await _until_court_hours(v, ct)
	ct.docket()
	ct.town(ct._sid())["docket"].clear()
	_up(day, ["wendel_marsh", "dain_copper", "harl_tenpenny", "torwald_reed", "garren_pike"])
	var c1 := _new_case(ct, "wendel_marsh", "dain_copper")
	var r := day.residents()
	var wendel := r.agent("wendel_marsh")
	await _open_bench(v)
	var pos0 := {}                                             # at the click: while the bench is opened they walk their own ways
	for a: ValleyResidents.Agent in r.agents:
		pos0[a.key] = a.pos
	var ok := _click(v, "case_%d" % c1)
	await _frames(1)
	var moved := 0.0
	for id: int in day._everyone() if not day._st.is_empty() else []:
		moved = maxf(moved, day._agent(id).pos.distance_to(pos0[day._agent(id).key]))
	_gate("D1", ok and day.step() == "called" and moved < 0.6 and not ct.is_card_open() and String(ct.judge(v.local_slot, c1, "acquit").get("error", "")) == "not_gathered",
		"a case chosen at the bench is called; nobody stands there yet, nothing can be judged", "%s, moved %.2f, card %s" % [day.step(), moved, ct.is_card_open()])
	await _pump(day, 6.0)
	_reload(v)
	await _pump(day, 0.3)
	_gate("D3", day.step() in ["called", "gathering"] and _held_right(day), "loaded while the watch is on its way: it goes on", "%s, %d held" % [day.step(), day._held.size()])
	var g := await _pump(day, 160.0, func() -> bool: return day.step() == "gathering")
	await _pump(day, 3.0)
	var cast: String = str(day._st.get("cast", {}))
	_reload(v)
	await _pump(day, 0.3)
	_gate("D3", g and day.step() in ["called", "gathering"] and str(day._st.get("cast", {})) == cast and _held_right(day), "loaded while they gather: they set out again, the same people", "%s %s" % [day.step(), cast])
	var early := {"card": false}
	var stood := await _pump(day, 380.0, func() -> bool:
		early["card"] = early["card"] or (ct.is_card_open() and day.step() != "sitting")
		return day.step() == "sitting")
	var off := 0.0
	var spots := {}
	for id: int in day._everyone():
		off = maxf(off, Vector2(day._agent(id).pos.x - day._as.stand(str(id)).pos.x, day._agent(id).pos.z - day._as.stand(str(id)).pos.z).length())
		spots[Vector2i(roundi(day._agent(id).pos.x * 2.0), roundi(day._agent(id).pos.z * 2.0))] = true
	_gate("D2", stood and off < 0.05 and spots.size() == day._everyone().size() and day._one("accused") != 0 and not early["card"], "they stand, everybody at a place of their own, and the card was shut until then",
		"%d people, %.2f m off, missing %s" % [day._everyone().size(), off, ValleyCourtDay.missing_words(day._st.get("missing", []))])
	var one: ValleyResidents.Agent = day._agent(day._one("accused"))
	var drawn := await _drawn(day.residents(), one)
	_gate("D2", drawn and one.anim.sit == day._as.stand(one.staged_as).sit, "drawn, the accused takes the pose of the place", "%s as %s" % [one.key, one.staged_as])
	var guard: ValleyResidents.Agent = day._agent(day._ids("guards")[0])
	drawn = await _drawn(day.residents(), guard)
	var leans := _lean(guard)
	if guard.rig != null:
		guard.rig.set_pose(guard.anim.evaluate(DT))
	_gate("D2", drawn and leans < 12.0, "the watch holds the spear upright before the bench", "%s, %s, %.0f degrees off" % [guard.key, guard.held_r, leans])
	_gate("D2", _lean(guard) > 50.0, "planted, a spear hanging in the hand lies level", "%.0f degrees off" % _lean(guard))
	_gate("D2", not day._as.seats.has(one.key), "planted, looked up by the name of the person instead of the place's, nobody is there")
	_gate("D2", _stride > 0.05 and _stride < 0.35, "they came on their own feet", "longest way in a tenth of a second %.2f m (%s)" % [_stride, _who])
	_reload(v)
	await _pump(day, 0.3)
	_gate("D3", day.step() == "sitting" and day._there.size() == day._everyone().size() and _held_right(day), "loaded while they stand: they stand", "%s, %d there" % [day.step(), day._there.size()])
	var t0 := _minute(v)
	var ran := await _clock_runs(v)
	var still := day.step()
	v.process_mode = Node.PROCESS_MODE_DISABLED
	var held := await _clock_runs(v)
	v.process_mode = Node.PROCESS_MODE_INHERIT
	_gate("D11", ran and still == "sitting", "the town's clock runs on while the bench sits", "%.1f minutes, %s" % [_minute(v) - t0, still])
	_gate("D11", not held, "planted, a valley that stands still is caught")
	var bench: Dictionary = day._bench()
	await _stand(v, (bench["use"] as Vector3) + Vector3(0.0, 0.0, 0.4), bench["pos"])
	var opened := await _pump(day, 40.0, func() -> bool: return ct.is_card_open())
	await _frames(2)
	_gate("D2", opened and _card_ids(v).has("v_acquit"), "when both have spoken the case's card opens by itself", str(_card_ids(v)))
	var t1 := ct._tick()
	var m1 := _minute(v)
	_click(v, "v_acquit")
	await _frames(2)
	_gate("D11", ct._tick() - t1 <= 2 and absf(_minute(v) - m1) <= 2.0, "the verdict takes no time out of the day: no jump of the clock", "%d minutes, %.1f by the sun" % [ct._tick() - t1, _minute(v) - m1])
	_click(v, "ok")
	await _pump(day, 6.0)
	_gate("D2", day.step() == "verdict" and day._as.now.outcome == "free", "the verdict is seen", day.step())
	_reload(v)
	await _pump(day, 0.3)
	_gate("D3", day.step() == "verdict" and String(day._st["verdict"]) == "acquit" and ct.case_by_id(c1).is_empty(), "loaded in the verdict: it is the same, and not judged twice", day.step())
	var over := await _pump(day, 60.0, func() -> bool: return day.step() == "")
	_gate("D9", over and day._held.is_empty() and not wendel.summoned and wendel.staged == null and not r.external_hold.has(wendel.eid), "everybody goes back to their day", "%s" % wendel.activity)
	var store := ct._store()
	var said := {}
	for k: String in ["wendel_marsh", "dain_copper", "vela_loom"]:
		for s in 6:
			var l := ct.talk_line(int(store.person_by_key(StringName(k))), s, 400)
			if not l.is_empty():
				said[k] = String(l["symbol"])
	_gate("D7", said.get("wendel_marsh", "") == "court.talk_accused_free" and said.get("dain_copper", "") == "court.talk_wronged_free" and String(said.get("vela_loom", "")).ends_with("_free"),
		"their talk knows the verdict, each from their side", str(said))
	# D4
	_up(day, ["wendel_marsh", "dain_copper", "harl_tenpenny"])
	var c2 := _new_case(ct, "wendel_marsh", "harl_tenpenny")
	var harl := r.agent("harl_tenpenny")
	var why := {}
	wendel.phase = ValleyResidents.PH_INDOORS
	wendel.activity = "asleep"
	why["abed"] = day.call_case(c2, v.local_slot)
	wendel.phase = ValleyResidents.PH_AWAY
	why["on_the_road"] = day.call_case(c2, v.local_slot)
	wendel.phase = ValleyResidents.PH_AT
	wendel.activity = "browsing"
	Trouble.tell(&"fight", "court_day", wendel.pos, 60.0)
	why["in_a_fight"] = day.call_case(c2, v.local_slot)
	Trouble.over(&"fight", "court_day")
	var named := true
	for k: String in why:
		named = named and not bool(why[k]["ok"]) and String(why[k]["why"]) == k and ValleyCourtDay.missing_words(why[k]["missing"]).contains("Wendel")
	_gate("D4", named and day.step() == "" and not ct.case_by_id(c2).is_empty(), "asleep, on the road or by a fight the accused is not fetched but named, and the case waits", str(why))
	r.external_hold[harl.eid] = true
	var part := day.call_case(c2, v.local_slot)
	_gate("D4", bool(part["ok"]) and ValleyCourtDay.missing_words(part["missing"]).contains("Harl") and int(day._st["cast"]["wronged"]) == 0 and r.external_hold[harl.eid] is bool and not harl.summoned,
		"the wronged one is held by somebody else: not taken, named, and the bench sits without them", ValleyCourtDay.missing_words(part["missing"]))
	r.external_hold.erase(harl.eid)
	# D5
	await _stand(v, (bench["pos"] as Vector3) + Vector3(60.0, 0.0, 10.0), bench["pos"])
	var judged := await _pump(day, 480.0, func() -> bool: return String(day._st.get("verdict", "")) != "")
	_gate("D5", judged and String(day._st["verdict"]) in ["acquit", "fine", "stocks"] and int(ct.town(ct._sid())["roll"].back()["judge_slot"]) == -1, "the player is gone: the reeve judges", str(day._st.get("verdict", "")))
	var words := {}
	for deed: String in ["Assault", "Wound", "Arson", "Yield", "Steal", "Murder"]:
		for source: String in ["deed", "watch"]:
			for lean: int in [-1, 0, 1]:
				for n in 120:
					var w := day.reeve_verdict({"id": n, "deed": deed, "source": source}, lean)
					words[w] = int(words.get(w, 0)) + 1
	_gate("D5", not words.has("gaol") and words.has("acquit") and words.has("fine"), "the reeve never says gaol, whatever the deed", str(words))
	await _pump(day, 220.0, func() -> bool: return day.step() == "")
	if not (ct.town(ct._sid())["stocks"] as Dictionary).is_empty():
		ct.free_stocks(v.local_slot)
		await _pump(day, 1.5)
	# D6
	_up(day, ["orin_forge", "dain_copper", "torwald_reed", "garren_pike"])
	var c3 := _new_case(ct, "orin_forge", "dain_copper")
	var orin := r.agent("orin_forge")
	day.call_case(c3, v.local_slot)
	await _pump(day, 6.0)
	_reload(v, true)
	await _pump(day, 0.3)
	_gate("D3", day.step() == "", "planted, a save without the sitting is caught", day.step())
	_up(day, ["orin_forge", "dain_copper", "torwald_reed", "garren_pike"])
	day.call_case(c3, v.local_slot)
	await _pump(day, 160.0, func() -> bool: return day.step() == "gathering")
	_stride = 0.0
	await _pump(day, 5.0)
	var walked := _stride
	_jump = true
	await _pump(day, DT * 1.5)
	_jump = false
	_gate("D2", walked > 0.05 and walked < 0.35 and _stride > 1.0, "planted, one who is put two metres on is caught", "%.2f m, then %.2f" % [walked, _stride])
	await _pump(day, 480.0, func() -> bool: return day.step() == "sitting")
	var jr := ct.judge(v.local_slot, c3, "stocks")
	await _pump(day, 14.0)
	var led := day.step() == "home" and day._held.has(int(jr.get("case", {}).get("accused", 0))) and ct._prisoner == null
	_reload(v)
	await _pump(day, 1.5)
	_gate("D3", day.step() == "" and orin.kept == &"stocks" and _held_right(day), "loaded on the way to the stocks: they are there", "%s %s" % [day.step(), orin.kept])
	var ins := ct.in_stocks()
	var sp: Vector3 = ValleyLordPlaces.find_lord(v).placed["stocks"]["pos"]
	# (standing by them the key opens the stocks' card, and that opens the conversation: neither hides the other)
	var vt := ValleyTalk.of(v)
	var hidden := vt._candidates().any(func(x: Dictionary) -> bool: return x["key"] == "orin_forge")
	ct.open_card("stocks", v.local_slot)
	var offers: Array = (ct.last_card["choices"] as Array).map(func(c: Dictionary) -> String: return String(c["id"]))
	ct._on_choice("talk")
	var talk := not hidden and offers.has("free") and vt.is_open() and vt.talking_key == "orin_forge"
	vt.close()
	_gate("D6", led and Vector2(orin.pos.x - sp.x, orin.pos.z - sp.z).length() < 1.2 and String(ins.get("name", "")).contains("Orin") and ct._prisoner == null and talk,
		"their own body was led to the stocks and is there, and can be spoken to", "led %s, %s, talk %s" % [led, orin.pos, talk])
	var stocks: Dictionary = ValleyLordPlaces.find_lord(v).placed["stocks"]
	var in_it := await _drawn(r, orin)
	var in_holes: Dictionary = InStocksTest.measure(orin.rig) if in_it else {}
	var looks: Vector3 = ((stocks["use"] as Vector3) - (stocks["pos"] as Vector3)).normalized()
	_gate("D6", in_it and in_holes.neck < 0.045 and in_holes.wrist_r < 0.035 and in_holes.wrist_l < 0.035 and orin.bare and Vector3(sin(orin.yaw), 0.0, cos(orin.yaw)).dot(looks) > 0.95,
		"drawn, neck and wrists are in the holes, the hat is off, and they look at who comes to look", str(in_holes))
	var ab := ct.absences()
	var post := ValleyLordWorks.find(v)._post_of("orin_forge")
	var asked := post == Vector2.INF or ValleyLordWorks.find(v).interact_candidates(Vector3(post.x, 0.0, post.y)).any(func(x: Dictionary) -> bool: return String(x["ref"]) == "away:orin_forge")
	_gate("D6", ab.size() == 1 and String(ab[0]["text"]).contains("Orin") and String(ab[0]["text"]).contains("day ") and asked, "at their work a word says who is away and until when", str(ab))
	ct.free_stocks(v.local_slot)
	await _pump(day, 2.0)
	_gate("D6", orin.kept == &"" and not orin.summoned and not r.external_hold.has(orin.eid) and ct.absences().is_empty(), "let out, they go back to their day", orin.activity)
	# D10
	_up(day, ["orin_forge", "dain_copper", "torwald_reed", "garren_pike"])
	var c4 := _new_case(ct, "orin_forge", "dain_copper")
	day.call_case(c4, v.local_slot)
	await _pump(day, 480.0, func() -> bool: return day.step() == "sitting")
	var gr := ct.judge(v.local_slot, c4, "gaol")
	await _pump(day, 220.0, func() -> bool: return day.step() == "")
	await _pump(day, 1.0)
	_reload(v)
	await _pump(day, 1.0)
	var hour := posmod(ct._tick(), 1440) / 60
	var outside := hour >= 6 and hour < 21
	talk = false
	for c: Node in v.find_children("*", "", true, false):
		if c is ValleyTalk:
			talk = (c as ValleyTalk)._candidates().any(func(x: Dictionary) -> bool: return x["key"] == "orin_forge")
	ab = ct.absences()
	_gate("D10", bool(gr.get("ok", false)) and orin.kept == &"gaol" and outside and talk and ab.size() == 1 and String(ab[0]["kind"]) == "gaol",
		"the player's own word of gaol holds after a load: by the watch post in the day, can be spoken to, named at their work", "%s, hour %d, talk %s, %s" % [orin.kept, hour, talk, ab])


func _without(v: LivingValley) -> void:
	ValleyLordWorks.find(v).refresh()
	var ct := ValleyCourt.find(v)
	var day := ct.day
	await _pump(day, 2.0)
	var t := ct.town(ct._sid())
	_gate("D8", day.step() == "" and int(t.get("first_day", -1)) >= 0, "a newcomer's first day is their own", str(t.get("first_day", "")))
	await _until_court_hours(v, ct)
	t["first_day"] = ct._tick() / 1440 - 1
	t["docket"].clear()
	t["last_day"] = ct._tick() / 1440
	_up(day, ["wendel_marsh", "dain_copper", "torwald_reed", "garren_pike", "rowan_ash"])
	_new_case(ct, "wendel_marsh", "dain_copper")
	var cfg := ValleyCourt.cfg()
	var hour: Variant = cfg["sit_hour"]
	cfg["sit_hour"] = posmod(ct._tick(), 1440) / 60
	var began := await _pump(day, 3.0, func() -> bool: return day.step() != "")
	cfg["sit_hour"] = hour
	await _pump(day, 480.0, func() -> bool: return day.step() == "sitting")
	var ids := await _open_bench(v)
	_gate("D8", began and ids.has("plead_for") and not ids.has("v_acquit"), "the town holds its bench by itself; the newcomer may speak at it, not judge", str(ids))
	_click(v, "plead_for")
	await _frames(2)
	var again := day.plead(v.local_slot, 1)
	await _pump(day, 60.0, func() -> bool: return String(day._st.get("verdict", "")) != "")
	_gate("D8", int(day._st.get("lean", 0)) == 1 and not again and String(day._st.get("verdict", "")) != "", "it is heard once, and the reeve judges", str(day._st.get("verdict", "")))
	await _pump(day, 220.0, func() -> bool: return day.step() == "")
	_gate("D9", day._held.is_empty(), "nobody is held afterwards", str(day._held.size()))
