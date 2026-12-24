extends SceneTree
## Cloud Z, QA audit 2 (docs/cloud/qa/AUDIT_2.md #2, #5, #7; PLAY_1 B1, B2, B6; PLAY_2 #13): the leftovers of the first
## evening and of the interact key, played as QA's drivers play. New Journey by its buttons (seed 11), E, M and Esc as
## events through Input.parse_input_event, card buttons clicked, the body walked along the ground (LifeJourney's
## stand-walk). The wide country is off, as shipped.
##  Journey one, "guided" (the valley is shown):
##   ZA1  the journey begins at 15:00 with most stalls kept, the court sitting;
##   ZA2  the first goal is asked for by day; standing in the street with Marta does not welcome you to the Flagon;
##   ZA3  at the Flagon's door the goal is met, and the HUD's words and E are the door's own, all along the step,
##        but his chest's where he looks at that and not at the door;
##   ZA4  a word with Marta outside does not meet "Go into the Flagon ..."; going in does;
##  Journey two, "sandbox":
##   ZB1  the wayfarers' waystone offers no trip and says why; its toast is one short line (no list of names);
##   ZB2  the hub's Map page: "Travel here" for another town is shut with the same words; the ledger's atlas too; the ferry says so;
##   ZB3  whatever asks (the card's trip, the map), the player is not moved and no hour goes by;
##   ZC1  at the wayside shrine one prompt, "Kneel at the wayside shrine", and E opens the wayside shrine's card, also
##        the second time;
##   ZC2  the sky is read there by night, once: plain words, no notice beside the card, refused the second time;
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


func _key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await p.frames(2)


const DOOR_WORDS := "[@interact] Enter the Sunken Flagon"
const CHEST_WORDS := "[@interact] Open your chest"
const EYES_DEG := 30.0
const CHEST_REACH_M := 1.9
const CHEST_PLACES := 4          # of the 45, by where chest and door stand


## Feet and eyes along `yaw`: the key goes by the look.
func _look(yaw: float) -> void:
	p.v.player_actor.face_yaw = yaw
	p.v.player_actor.rotation.y = yaw
	p.v.player_ctrl.cam_yaw = yaw + PI
	await p.frames(2)


func _off_his_look(to: Vector3) -> float:
	var a := p.v.player_actor
	return rad_to_deg(absf(angle_difference(a.face_yaw, atan2(to.x - a.global_position.x, to.z - a.global_position.z))))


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
	var h := p.start_tick % 1440
	var court_shut := ValleyCourt.of(v).closed_why()
	_gate("ZA1", h == 15 * 60 and kept * 5 >= n * 3 and court_shut == "", "the journey begins at 15:00, the stalls kept, the court sitting",
		"%02d:%02d, %d of %d stalls, court '%s'" % [h / 60, h % 60, kept, n, court_shut])
	var g0 := _goal()
	_gate("ZA2", g0 == "Reach the door of the Sunken Flagon before full dark." and _step() == "arrival", "the first goal is asked for by day", "%s | %s" % [g0, p.clock()])
	# To the door, as he would come: from the green, straight at it.
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = (e["out_dir"] as Vector3).normalized()
	var side := Vector3(-od.z, 0.0, od.x)
	await _go(door + od * 6.0, door)
	var far := "%s @6m '%s'" % [_step(), _words()]
	await _go(door + od * 4.0, door)      # QA's first-timer stood here and it did not count
	await p.frames(40)
	_gate("ZA3", _step() == "welcome" and _goal() != g0, "at the Flagon's door the goal is met", "%s -> at the door %s, goal '%s', %s" % [far, _step(), _goal(), p.clock()])
	# The key is for what he looks at (test_key_by_the_look KL1): where his chest is before his eyes and the door is not,
	# the words must be the chest's own; at every other place the door's. The number of chest places is pinned.
	var chest: Vector3 = v.valley_gear.get(&"_chest_pos")
	var bad: Array = []
	var chests: Array = []
	for along: float in [0.9, 1.3, 1.7]:
		for across: float in [-1.0, -0.5, 0.0, 0.5, 1.0]:
			for off: float in [0.0, 0.6, -0.6]:
				LJ.stand(v, door + od * along + side * across)
				await _look(atan2(-od.x, -od.z) + off)
				var at := v.player_actor.global_position
				var his_chest := _off_his_look(chest) <= EYES_DEG and _off_his_look(door) > EYES_DEG and Vector2(chest.x - at.x, chest.z - at.z).length() < CHEST_REACH_M
				if his_chest:
					chests.append(at)
				if _words() != (CHEST_WORDS if his_chest else DOOR_WORDS):
					bad.append("%.1f/%.1f/%.1f '%s'" % [along, across, off, _words()])
	_gate("ZA3", bad.is_empty(), "on the Flagon's step the words are the door's own, and his chest's where he looks at that",
		"%d places the door's, %d the chest's; %d wrong: %s" % [45 - chests.size(), chests.size(), bad.size(), str(bad.slice(0, 6))])
	_gate("ZA3", chests.size() == CHEST_PLACES, "and the chest's places are no more than they were", chests.size())
	var turned: Array = []
	for at: Vector3 in chests:                # to the door and back again, on the spot
		LJ.stand(v, at)
		for to: Array in [[chest, CHEST_WORDS], [door, DOOR_WORDS], [chest, CHEST_WORDS]]:
			await _look(atan2((to[0] as Vector3).x - at.x, (to[0] as Vector3).z - at.z))
			if _words() != to[1]:
				turned.append("%s at %s" % [_words(), at])
	_gate("ZA3", turned.is_empty() and not chests.is_empty(), "he turns to the door and has its words at once, and the chest's when he turns back", str(turned))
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
	var counted := LineT.of(v.session).count(v.local_slot, "welcome", "welcomed")
	_gate("ZA4", talked and out_of_doors and counted == 0, "a word with Marta in the street does not meet 'Go into the Flagon ...'",
		"%s, talked %s ('%s'), counted %d, step %s, goal '%s'" % [p.clock(), talked, said, counted, _step(), _goal()])
	await p.close_all()
	await _go(door + od * 1.4, door)
	await p.press(&"interact")
	for _i in 900:
		await process_frame
		if p.launcher.active_scene_id == "inn":
			break
	_gate("ZA4", p.launcher.active_scene_id == "inn", "E on the step goes into the Flagon", p.launcher.active_scene_id)
	await _finish_journey()


# ------------------------------------------------------------------ journey two: the roads, the shrine, the words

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
	var second := String(p.read_card().get("notice", ""))
	var known1 := (v.wilderness_sites.astronomy_sim.get_slot_state(v.local_slot).get("charted_constellations", []) as Array).size()
	_gate("ZC2", first.contains("moon") and first.contains("among the stars") and not first.contains("alignment") and not first.contains("charted") and known1 - known0 == 1
			and v.session.notice_feed.get_journal(v.local_slot).size() == journal0,
		"the sky is read in plain words on the card, one star shape learnt, no notice beside it", "'%s' known %d -> %d" % [first, known0, known1])
	_gate("ZC2", second.contains("today") and second != first, "a second reading the same night is refused", "'%s'" % second)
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
	var obj := String(v.session.quest_log.get_entry(v.local_slot, "orient_arrival").get("objective", ""))
	_gate("ZA5", _step() == "arrival" and g != "" and not g.contains("before full dark") and obj == g, "after dark the goal asks for what can still be done", "%s '%s' | journal '%s'" % [p.clock(), g, obj])
	var e := FlagonDoor.of(v).entry()
	var od: Vector3 = (e["out_dir"] as Vector3).normalized()
	await _go((e["door"] as Vector3) + od * 1.4, e["door"])
	await p.frames(40)
	_gate("ZA5", _step() == "welcome", "and is met at the door by night too", _goal())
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
