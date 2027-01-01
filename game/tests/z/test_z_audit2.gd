extends SceneTree
## Cloud Z, QA audit 2 (docs/cloud/qa/AUDIT_2.md #2, #5, #7; PLAY_1 B1, B2, B6; PLAY_2 #13): the leftovers of the first
## evening and of the interact key, played as QA's drivers play. New Journey by its buttons (seed 11), E, M and Esc as
## events through Input.parse_input_event, card buttons clicked, the body walked along the ground (LifeJourney's
## stand-walk). The wide country is off, as shipped.
##  Journey one, "guided" (the valley is shown):
##   ZA1  the journey begins at 15:00 with most stalls kept, the court sitting;
##   ZA2  the first goal is asked for by day; standing in the street with Marta does not welcome you to the Flagon;
##   ZA3  at the Flagon's open door the goal says to go in, no key is asked for anywhere on the step; in the hall the arrival is counted;
##   ZA4  met in the street she answers there, and the aim sends him into no house; he walks in by the door, into her hall;
##        (until 1 January ZA3 to ZA5 asked the old door for its words and its key: test_flagon_door still does)
##  Journey two, "sandbox":
##   ZB1  the wayfarers' waystone offers no trip and says why; its toast is one short line (no list of names);
##   ZB2  the hub's Map page: "Travel here" for another town is shut with the same words; the ledger's atlas too; the ferry says so;
##   ZB3  whatever asks (the card's trip, the map), the player is not moved and no hour goes by;
##   ZC1  at the wayside shrine one prompt, "Kneel at the wayside shrine", and E opens the wayside shrine's card, also
##        the second time;
##   ZC2  the sky is read there by night, once: plain words, no notice beside the card, the button shut the second time;
##   ZE1  walking up to and away from the sellswords, the muster and the stable, the words on the HUD are at every frame
##        what E would do there (they used to lag), and what is drawn never holds a raw "@";
##   ZA5  after dark the open goal no longer says "before full dark" (goal line and journal), a journey left at its first
##        goal; and it is met at the door by night as well;
##   ZD1  a player shown the valley meets one new system in ten minutes of the first hour (three things side by side:
##        one has words), all of them afterwards; planted: the pacing off, all three at once;
##   ZZ   no script error.
##
##   godot --headless --path game --script res://tests/z/test_z_audit2.gd      (about 5 min)

const QP := preload("res://tests/qa/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const QL := preload("res://tests/qa/qa_play_lib.gd")
const LineT := preload("res://quests/orientation/orientation_line.gd")

var checks := 0
var fails := 0
var p: QP
var trap := QL.ErrorTrap.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "0")
	OS.add_logger(trap)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> bool:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + str(detail).left(700) + "]") if str(detail) != "" else ""])
	return ok


func _goal() -> String:
	return p.v.hud.goal_text()


func _words() -> String:
	return p.v.hud.prompt_text() if p.v.hud.is_prompt_visible() else ""


## What the player reads: the label itself, not the text the prompt was given.
func _drawn() -> String:
	var l := p.v.hud.find_child("PromptWords", true, false) as Label
	return l.text if l != null else ""


func _step() -> String:
	var l := LineT.of(p.v.session)
	return l.current_step_id(p.v.local_slot) if l != null else ""


func _go(to: Vector3, face: Vector3, stop := 0.0) -> void:
	await p.run_to(to, stop)
	LJ.face(p.v, face)
	await p.frames(8)


func _boot(exp: String) -> bool:
	p = QP.new(self, "z_audit2_" + exp)
	var b := await p.boot(exp)
	if not bool(b.get("ok", false)):
		return false
	await p.frames(40)
	await p.close_all()          # the card a chosen way to begin opens with
	await p.frames(30)
	return true


func _minute() -> int:
	return posmod(p.fine_tick(), 1440)


## Presses the player's wait key and picks from the card until `hour` has come.
func _wait_until(hour: int) -> void:
	for _i in 16:
		var m := ValleyOrientation.visible_minute(p.v)
		if posmod(m, 1440) >= hour * 60:
			return
		await p.press(&"rest_wait")
		await p.frames(3)
		if await p.click_choice(["wait_hour"]) == "":
			break
		await p.close_all()
		await p.frames(5)


## And on, an hour at a time, until the sun is down for good: the light follows the season (DayLight), and at the harvest 21:00 is dusk.
func _wait_until_dark() -> void:
	for _i in 4:
		var h := DayLight.sun_hour(float(posmod(ValleyOrientation.visible_minute(p.v), 1440)) / 60.0)
		if h >= 21.0 or h < 4.0:
			return
		await p.press(&"rest_wait")
		await p.frames(3)
		if await p.click_choice(["wait_hour"]) == "":
			return
		await p.close_all()
		await p.frames(5)


func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await p.frames(2)


func _finish_journey() -> void:
	if p != null and p.launcher != null and is_instance_valid(p.launcher):
		p.launcher.queue_free()
	for _i in 6:
		await process_frame


# ------------------------------------------------------------------ journey one: the first evening

func _marta() -> Dictionary:
	var ai: Variant = p.v.get(&"ai_director")
	if ai is AiDirector and (ai as AiDirector).residents != null:
		for a: Variant in (ai as AiDirector).residents.agents:
			if String((a as Object).get(&"key")) == "marta_quillfeather":
				return {"pos": (a as Object).get(&"pos")}
	return {}


func _first_evening() -> void:
	if not _gate("ZA0", await _boot("guided"), "New Journey, guided, by its buttons reaches the valley"):
		return
	var v := p.v
	var places: Object = v.deeds_presenter._residents().get(&"places")
	var n := int(places.call(&"anchor_count", "market", "stall_front"))
	await p.frames(200)            # the keepers are at their stalls
	var kept := 0
	for i in n:
		if ValleyPeople.stall_keeper_near(v.session.deeds.ensure(), v.deeds_presenter.observers(), v.deeds_presenter.stall_front_at(i, 0.0), ValleyDeedsPresenter.KEEPER_REACH_M) != 0:
			kept += 1
	# A world may open at war (PR's six): who of the stalls' keepers marched with the levy is away for a reason the town
	# tells, and counts as accounted for; a stall empty for no reason still fails, and two at least are kept.
	var marched := 0
	for key: String in ["maelis_coin", "vela_loom", "dain_copper", "tessa_road", "harl_tenpenny"]:
		marched += 1 if RealmWatch.on_levy(v.session, key) else 0
	var h := p.start_tick % 1440
	var court_shut := ValleyCourt.of(v).closed_why()
	_gate("ZA1", h == 15 * 60 and kept >= 2 and (kept + marched) * 5 >= n * 3 and court_shut == "", "the journey begins at 15:00, the stalls kept, the court sitting",
		"%02d:%02d, %d of %d stalls, %d keepers on the levy, court '%s'" % [h / 60, h % 60, kept, n, marched, court_shut])
	var g0 := _goal()
	_gate("ZA2", g0 == WilkinLine.words("aim.flagon") and _step() == "flagon", "the first goal is asked for by day", "%s | %s" % [g0, p.clock()])
	# To the door, as he would come: from the green, straight at it.
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = (e["out_dir"] as Vector3).normalized()
	var side := Vector3(-od.z, 0.0, od.x)
	await _go(door + od * 6.0, door)
	var far := "%s @6m '%s'" % [_step(), _words()]
	await _go(door + od * 4.0, door)
	await p.frames(40)
	_gate("ZA3", FlagonDoor.of(v).own_hall() and LineT.of(v.session).fact(v.local_slot, "at_flagon") > 0 and _goal() == WilkinLine.words("aim.flagon_door"), "before the Flagon's open door the arrival is counted and the goal says to go in", "%s -> at the door %s, goal '%s', %s" % [far, _step(), _goal(), p.clock()])
	var bad: Array = []
	for along: float in [0.9, 1.3, 1.7]:
		for across: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for off: float in [0.0, 0.6, -0.6]:
				LJ.stand(v, door + od * along + side * across)
				v.player_actor.face_yaw = atan2(-od.x, -od.z) + off
				v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
				await p.frames(2)
				if _words().containsn("sunken flagon") or _words().containsn("rest at"):
					bad.append("%.1f/%.1f/%.1f '%s'" % [along, across, off, _words()])
	_gate("ZA3", bad.is_empty(), "an open door asks for no key, anywhere on its step", "%d of 45 do: %s" % [bad.size(), str(bad.slice(0, 6))])
	# Marta in the street: he waits (the wait key) until she is out and about, as QA met her at 09:22.
	var said := ""
	var talked := false
	for _h in 24:
		var mp: Vector3 = _marta().get("pos", Vector3.INF)
		if mp.is_finite() and not v.world.landscape.in_tavern(mp):
			for _try in 6:
				mp = _marta()["pos"]
				var off := v.player_actor.global_position - mp
				await _go(mp + Vector3(off.x, 0.0, off.z).normalized() * 1.3, mp)
				LJ.face(v, _marta()["pos"])
				await p.frames(2)
				said = _words()
				if said.contains("Talk to Marta"):
					await p.press(&"interact")
					await p.frames(12)
					talked = ValleyTalk.of(v).is_open()
					break
			if talked:
				break
		await p.press(&"rest_wait")
		await p.frames(3)
		await p.click_choice(["wait_hour"])
		await p.close_all()
		await p.frames(40)
	var out_of_doors := not v.world.landscape.in_tavern(v.player_actor.global_position)
	# The night went by while he waited for her, and the line passes the evening's steps then (playtest 2, "the first day's
	# card never sticks"): so it is asked whether her word in the street was counted, not which step stands.
	var counted := LineT.of(v.session).fact(v.local_slot, "at_flagon")
	var scene := String(ValleyTalk.of(v).last_response.get("scene", ""))
	_gate("ZA4", talked and out_of_doors and counted == 1 and _step() == "ask" and not _goal().contains("Flagon"), "met in the street she answers there, and the aim sends him into no house",
		"%s, talked %s ('%s'), counted %d, step %s, goal '%s', scene '%s'" % [p.clock(), talked, said, counted, _step(), _goal(), scene])
	await p.close_all()
	_gate("ZA4", await _walks_in(door, od), "W through the open door: he stands in the hall, in the same valley", [p.launcher.active_scene_id, v.player_actor.global_position])
	await _finish_journey()


# ------------------------------------------------------------------ journey two: the roads, the shrine, the words

## W held straight for the hall, from two metres before the open door.
func _walks_in(door: Vector3, od: Vector3) -> bool:
	var v := p.v
	await _go(door + od * 2.0, door)
	v.player_ctrl.cam_yaw = atan2(od.x, od.z)
	Input.action_press(&"move_forward")
	for _i in 240:
		await physics_frame
		if (v.player_actor.global_position - door).dot(od) < -1.5 or v._is_any_modal_open():
			break
	Input.action_release(&"move_forward")
	await p.frames(40)
	return p.launcher.active_world == v and bool(v.world.landscape.call(&"in_tavern", v.player_actor.global_position))


func _names_in(t: String) -> int:
	return ValleyFirstHour.names_in(t).size()


func _roads() -> void:
	var v := p.v
	var shut := ValleyRoadTravel.word("roads_shut")
	var st := ValleyWaystoneStones.find(v)
	if not _gate("ZB0", st != null and st.placed.has("waystone_wayfarer"), "the wayfarers' waystone stands"):
		return
	var rec: Dictionary = st.placed["waystone_wayfarer"]
	await _go(rec["use"], rec["pos"])
	p.new_toasts()
	await p.press(&"interact")
	await p.frames(6)
	if p.card_open() and str(p.read_card().get("choices", [])).contains("\"pay\""):   # the bridge's warden asked first (laws): paid, he goes
		LJ.press_card(v, "pay")
		await p.frames(6)
		await p.close_all()
		p.new_toasts()
		await _go(rec["use"], rec["pos"])
		await p.press(&"interact")
		await p.frames(6)
	var c := p.read_card()
	var trips := (c.get("choices", []) as Array).filter(func(x: Dictionary) -> bool: return String(x.id).begins_with("trip_"))
	var facts := str(p.card().get(&"_spec")) if p.card_open() else ""
	_gate("ZB1", p.card_open() and trips.is_empty() and facts.contains(shut), "the waystone offers no trip and says why", str(c))
	var line := String(v.last_waystone_receipt.get("status_line", ""))
	_gate("ZB1", line != "" and line.length() <= 60 and _names_in(line) == 0 and _names_in(String(c.get("body", ""))) <= 1,
		"reading it gives one short line, no list of names", "'%s' | '%s'" % [line, String(c.get("body", ""))])
	await p.close_all()
	var at0 := v.player_actor.global_position
	var t0 := p.fine_tick()
	var sid0 := int(v.session.active_settlement_id)
	# The map.
	await _key(KEY_I)                            # the hub, then its Map tab (M is the atlas sheet, which offers no trips)
	await p.frames(12)
	var tab := v.hud_orchestrator.screens_host.get_tab_button(&"map")
	if tab != null:
		tab.pressed.emit()
	await p.frames(12)
	var ms: MapScreen = v.hud_orchestrator.screens_host.get_screen(&"map") as MapScreen
	var other := {}
	for s: Dictionary in ms.get_sites():
		if String(s.get("kind", "")) == "settlement" and int(s.get("id", 0)) != sid0:
			other = s
			break
	ms.select_site(int(other.get("id", 0)))
	await p.frames(3)
	var btn := ms.find_child("TravelHereButton", true, false) as Button
	var why := ms.find_child("NoRoadWords", true, false) as Label
	_gate("ZB2", btn != null and btn.disabled and why != null and why.text == shut and why.is_visible_in_tree(),
		"the map does not offer 'Travel here' for %s and says why" % String(other.get("name", "?")), "button %s '%s', words '%s'; screen up %s" % [btn, btn.text if btn != null else "", why.text if why != null else "", ms.is_visible_in_tree()])
	var asked: Dictionary = ms.request_travel_to_selected()
	await p.close_all()
	var atlas := AtlasTravelModel.new(v.session, v.local_slot)
	var open_cards := atlas.settlement_cards().filter(func(x: Dictionary) -> bool: return bool(x.get("enabled", false)) and not bool(x.get("here", false)))
	var by_ledger := atlas.travel(int(other.get("id", 0)))
	_gate("ZB2", open_cards.is_empty() and not bool(by_ledger.get("ok", true)) and String(by_ledger.get("message", "")) == shut,
		"nor does the ledger's atlas", "%d open; %s" % [open_cards.size(), str(by_ledger.get("message", ""))])
	# The ferry.
	var tp := ValleyRoadTravel.of(v).ensure_places()
	var fu: Variant = tp.use_point("ferry_landing") if tp != null else null
	if _gate("ZB2", fu is Vector3, "the ferry landing stands"):
		await _go(fu, tp.placed["ferry_landing"]["pos"])
		await p.press(&"interact")
		await p.frames(6)
		var fc := p.read_card()
		var cross := (fc.get("choices", []) as Array).filter(func(x: Dictionary) -> bool: return String(x.id) == "ferry_cross" and bool(x.on))
		_gate("ZB2", String(fc.get("title", "")) == ValleyRoadTravel.word("ferry_title") and cross.is_empty() and str(p.card().get(&"_spec")).contains(ValleyRoadTravel.word("ferry_shut")),
			"the ferryman takes nobody over and says so", str(fc))
		await p.close_all()
	ValleyRoadTravel.of(v).perform_trip("trip_1", v.local_slot)
	await p.frames(10)
	_gate("ZB3", not bool(asked.get("ok", true)) and int(v.session.active_settlement_id) == sid0 and p.fine_tick() - t0 < 60 and v.player_actor.global_position.distance_to(at0) < 80.0,
		"asked all the same, he stays in Belorgard and no hours go by", "%s; %d min" % [str(asked.get("error", "")), p.fine_tick() - t0])


func _shrine() -> void:
	var v := p.v
	var pl: ValleyPlaces = ValleyLife.of(v).provider("places") as ValleyPlaces
	pl.ensure_plan(v)
	var sid := ""
	for r: Dictionary in pl.plan_list:
		if String(r.poi) == "wayshrine" and sid == "":
			sid = String(r.id)
	var at := pl.pos_of(v, sid)
	await _wait_until(21)
	await _wait_until_dark()
	var words := {}
	var kneel := at + Vector3(0.0, 0.0, -1.4)
	for i in 12:
		var ang := TAU * float(i) / 12.0
		for r: float in [1.2, 2.2]:
			LJ.stand(v, at + Vector3(sin(ang), 0.0, cos(ang)) * r, at)
			await p.frames(2)
			if _words() != "":
				words[_words()] = int(words.get(_words(), 0)) + 1
			if _words().contains("Kneel") and r < 2.0:
				kneel = v.player_actor.global_position
	# (The hearth-mother's house has its own door by the lane: its words name it, and it is no shrine.)
	var shrines := words.keys().filter(func(w: String) -> bool: return w.to_lower().contains("shrine"))
	_gate("ZC1", shrines == ["[@interact] Kneel at the wayside shrine"] and int(words[shrines[0]]) >= 18, "round the wayside shrine one shrine has the words", str(words))
	await _go(kneel, at)
	var titles: Array = []
	for _k in 2:
		await p.press(&"interact")
		await p.frames(5)
		titles.append(String(p.read_card().get("title", "")))
		if _k == 0:
			await p.close_all()
			await p.frames(5)
	_gate("ZC1", titles == ["The wayside shrine", "The wayside shrine"], "E opens the wayside shrine's own card, twice over", str(titles))
	var journal0 := v.session.notice_feed.get_journal(v.local_slot).size()
	var ast: Dictionary = v.wilderness_sites.astronomy_sim.get_slot_state(v.local_slot)
	var known0 := (ast.get("charted_constellations", []) as Array).size()
	await p.click_choice(["stars"])
	var first := String(p.read_card().get("notice", ""))
	await p.click_choice(["stars"])
	var shut: Array = (p.read_card().get("choices", []) as Array).filter(func(c: Dictionary) -> bool: return c["id"] == "stars")
	var known1 := (v.wilderness_sites.astronomy_sim.get_slot_state(v.local_slot).get("charted_constellations", []) as Array).size()
	_gate("ZC2", first.contains("moon") and first.contains("among the stars") and not first.contains("alignment") and not first.contains("charted") and known1 - known0 == 1
			and v.session.notice_feed.get_journal(v.local_slot).size() == journal0,
		"the sky is read in plain words on the card, one star shape learnt, no notice beside it", "'%s' known %d -> %d" % [first, known0, known1])
	_gate("ZC2", shut.size() == 1 and not bool(shut[0]["on"]) and (String(shut[0]["hint"]) + String(shut[0]["text"])).contains("today")
			and String(p.read_card().get("notice", "")) in ["", first] and known1 - known0 == 1, "a second reading the same night: the button is shut and says why", str(shut))
	await p.close_all()


## Walks a line past `at` and compares, frame by frame, the words on the HUD with what E would do (`would`).
func _pass_by(at: Vector3, would: Callable) -> Dictionary:
	var v := p.v
	var from := at + Vector3(5.0, 0.0, 0.0)
	var to := at + Vector3(-5.0, 0.0, 0.0)
	LJ.stand(v, from, at)
	await p.frames(30)
	var wrong := 0
	var spoke := 0
	var raw := 0
	var eg := ""
	for i in 121:
		LJ.stand(v, from.lerp(to, float(i) / 120.0), at)
		await process_frame                     # one drawn frame at this spot
		var want := String(would.call())
		var up := v.hud.prompt_text()
		if want != "":
			spoke += 1
		if (want != "" and up != want) or (want == "" and v.hud.prompt_is_manual()):
			wrong += 1
			if eg == "":
				eg = "want '%s' HUD '%s'" % [want, up]
		if _drawn().contains("@"):
			raw += 1
	return {"wrong": wrong, "spoke": spoke, "raw": raw, "eg": eg}


func _self_readers() -> void:
	var v := p.v
	await _wait_until(16)
	var wb := ValleyWarBand.of(v)
	var sw := ValleySellswords.of(v)
	var vm := ValleyMounts.of(v)
	var sites := {
		"the sellswords": [sw.captain_pos(), func() -> String: return "[@interact] %s" % SellswordContract.words("prompt") if sw.near_captain() else ""],
		"the muster": [wb._yard_pos(), func() -> String: return "[@interact] %s" % String(WarBandData.muster().get("prompt", "Hire swords")) if wb.near_muster(v.local_slot) else ""],
		"the stable": [vm.stable_anchor(), func() -> String: return vm.prompt_for(v.local_slot)],
	}
	for who: String in sites:
		var r := await _pass_by((sites[who] as Array)[0], (sites[who] as Array)[1])
		_gate("ZE1", int(r.wrong) == 0 and int(r.spoke) > 5 and int(r.raw) == 0, "past %s the words are what E does, every frame" % who, str(r))


## Stands by each of three systems of the valley's (the barrel's stage, the stray, the sellswords' captain) from four
## sides; which of them had words.
func _met_now() -> Array:
	var v := p.v
	var fam := ValleyFamily.of(v)
	var spots := {"stage": fam.stage_pos, "pets": fam.stray_pos.values()[0], "soldiers": ValleySellswords.of(v).captain_pos()}
	var out: Array = []
	for sys: String in spots:
		var at: Vector3 = spots[sys]
		for i in 4:
			var ang := TAU * float(i) / 4.0
			LJ.stand(v, at + Vector3(sin(ang), 0.0, cos(ang)) * 1.1, at)
			await p.frames(3)
			if v.hud.prompt_is_manual() and not out.has(sys):
				out.append(sys)
			var story := String(v.interact_target().get("provider", "")) == "stories"
			if story and not v.hud.prompt_is_manual() and not out.has("story"):
				out.append("story")              # he stands by the barrel; a great story is a new system too (V198)
	return out


func _late_goal() -> void:
	# A journey left at its first goal until dark (the goal line of a player who wandered).
	if not _gate("ZA5", await _boot("guided"), "a second guided journey"):
		return
	var v := p.v
	# The first hour of a player who is shown the valley: one new system at a time.
	var t0 := p.fine_tick()
	var one := await _met_now()
	var again := await _met_now()
	_gate("ZD1", one.size() == 1 and again == one and p.fine_tick() - t0 < 10, "in ten minutes of the first hour one new system comes up, the others keep still",
		"%s, again %s, %d min" % [str(one), str(again), p.fine_tick() - t0])
	ValleyFirstHour.planted_no_pacing = true
	var all := await _met_now()
	ValleyFirstHour.planted_no_pacing = false
	_gate("ZD1", all.size() >= 3 and all.has("pets") and all.has("soldiers"), "planted fault: with the pacing off all three come up", str(all))
	await _wait_until(17)
	var later := await _met_now()
	_gate("ZD1", later.size() >= 3 and later.has("pets") and later.has("soldiers"), "after the first hour nothing is held", str(later))
	await _wait_until(21)
	await p.frames(60)
	var g := _goal()
	var obj := String(v.session.quest_log.get_entry(v.local_slot, "orient_bed").get("objective", ""))
	_gate("ZA5", _step() == "flagon" and g != "" and not g.contains("before full dark") and obj == g, "after dark the goal asks for what can still be done", "%s '%s' | journal '%s'" % [p.clock(), g, obj])
	var e := FlagonDoor.of(v).entry()
	var od: Vector3 = (e["out_dir"] as Vector3).normalized()
	var inside := await _walks_in(e["door"], od)
	_gate("ZA5", inside and LineT.of(v.session).fact(v.local_slot, "at_flagon") > 0, "and is met in the hall by night too", _goal())
	await _finish_journey()


func _run() -> void:
	print("== Cloud Z: QA audit 2's leftovers, played ==")
	var only := ""                     # -- --only=evening | roads | late (one journey, while working on it)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	if only in ["", "evening"]:
		await _first_evening()
	if only in ["", "roads"] and _gate("ZB0", await _boot("sandbox"), "New Journey, my own way, by its buttons reaches the valley"):
		await _self_readers()
		await _roads()
		await _shrine()
		await _finish_journey()
	if only in ["", "late"]:
		await _late_goal()
	_gate("ZZ", trap.count == 0, "no script error", "%d %s" % [trap.count, str(trap.lines.slice(0, 5))])
	print("Z AUDIT2: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
