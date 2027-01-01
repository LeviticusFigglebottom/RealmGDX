extends SceneTree
## A key never does what the screen does not say (QA playtest 2, row 4: E 4.4 m before the Flagon's door, nothing on the
## HUD, and the night and 12 copper were gone). The live valley, a real E key through the viewport, the HUD's own words:
##   KT1  4.4 m before the Flagon's door the HUD is empty, and E does nothing: no hour, no copper, no card
##   KT2  where the words "Rest at the tavern" stand, E asks: a card with the price and the hour he wakes; "Not now"
##        and Esc cost nothing
##        (KT1 to KT4, KT7 and KT8 in a journey from before the town's own hall, whose bed is let at the door)
##   KT2c a journey of today: the bed's words stand at the bar and not on the step; E asks there, "Not now" costs nothing
##   KT3  a purse too light for the room cannot press "sleep"
##   KT4  "sleep" takes the room's price once and he wakes at the hour the card named
##   KT5  all round the Flagon's door, the forge, the barrow's stair and every place of the valley that owns the key
##        itself (the muster yard, the stable, the jetties, the homestead, the board, the granary), 1 to 9 m out: wherever
##        the HUD is empty, E changes nothing (hour, purse, nights, windows, talk, saddle, above or below ground)
##   KT5c a fighter who steps into reach right after an asking, the screen still empty: the press brings his words up and is his;
##        PLANTED (planted_unsaid): the key that does not ask for the words begins the bout under an empty screen
##   KT5d somebody steps before the forge whose words stand there: the press is the forge's, as the screen said; PLANTED the same
##   KT6  the smithy and the barrow still answer where their words stand; below, the words for the way up stand at the stair
##        and E takes it; four metres on there are no words and E does nothing
##   KT7  standing still, the HUD asks the world ten times a second at most, not every frame
##   KT8  the key asks anew before it acts, so the words are never those of a moment ago
##   KT9  a fighter who walks into reach of a hero standing still has his words within a tenth of a second, and loses them so
##   KT10 PLANTED FAULT: the old wider reach back (LivingValley.planted_old_reach): KT5's own sweep catches it
##   KT11 asked a piece a frame (LivingValley.ask_step) he reads the same words as asked all at once, wherever he stands; the last
##        piece is the fifth. PLANTED FAULT: a piece left out (LivingValley.planted_ask_short) is seen
## test_key_as_told_country runs the same sweep with the country on.
##   godot --headless --path game --script res://scenes/valley/tests/test_key_as_told.gd   (exit = failures)

const ScreenWords := preload("res://ui/kit/screen_words.gd")

var _p := 0
var _f := 0
var lv: LivingValley


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _settle(n := 3) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		root.push_input(e)
	await _settle(2)


func _stand(p: Vector3, look: Vector3) -> void:
	var y := float(lv.world.ground_y_at(p.x, p.z)) + 0.1
	lv.world.teleport_player(lv.player_actor, Vector3(p.x, y, p.z))
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(look.x - p.x, look.z - p.z)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _settle(3)


func _stand_below(p: Vector3, look: Vector3) -> void:
	lv.world.teleport_player(lv.player_actor, p + Vector3(0.0, 0.1, 0.0))
	lv.player_actor.velocity = Vector3.ZERO
	lv.player_actor.face_yaw = atan2(look.x - p.x, look.z - p.z)
	lv.player_ctrl.cam_yaw = lv.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
	await _settle(8)


## What the player reads beside the key ("" when no prompt shows, or a key with no words).
func _words() -> String:
	var t := lv.hud.prompt_text() if lv.hud.is_prompt_visible() else ""
	return t.substr(t.find("]") + 1).strip_edges()


func _tick() -> int:
	return int(lv.session.chronicle.call(&"get_tick"))


func _purse() -> int:
	return lv.session.surfaces.coin_of(0)


func _card() -> Control:
	var c: Control = lv.hud_orchestrator.interaction_card
	return c if c != null and lv.hud_orchestrator.is_interaction_card_open() else null


## What a deed would change: the hour, the purse, the nights slept, windows, talk, the saddle, above or below ground.
func _state() -> String:
	return "%d min, %d copper, %s nights, window %s, talk %s, mounted %s, below %s" % [_tick(), _purse(), str(lv.session.surfaces.player_state(0).get("rest_count", 0)),
		str(lv.hud_orchestrator.is_any_modal_open()), str(ValleyTalk.of(lv).is_open() or SettlementTalk.of(lv).is_open()), str(ValleyMounts.of(lv).is_mounted(0)), str(lv._in_dungeon)]


## Nothing open: no card, no pause menu.
func _clear() -> void:
	if lv._in_dungeon:
		lv.action_toggle_dungeon()
	if ValleyMounts.of(lv).is_mounted(0):
		ValleyMounts.of(lv).dismount(0)
	for t: Object in [ValleyTalk.of(lv), SettlementTalk.of(lv)]:
		if bool(t.call(&"is_open")):
			await _key(KEY_ESCAPE)
			await _settle(4)
	lv.hud_orchestrator.close_interaction_card()
	for _i in 3:
		if not lv.pause_menu.visible:
			break
		await _key(KEY_ESCAPE)
	await _settle(2)


func _choose(id: String) -> bool:
	var b := _card().call(&"choice_button", id) as Button if _card() != null else null
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await _settle(3)
	return true


## A fighter walks up to a hero who stands still, and off again: his words come and go with him, a tenth of a second behind at most
## (and the frame or two in which it is asked and seen).
func _foe_walks_by() -> void:
	var ce := lv.combat_encounters
	lv.ai_director.set_hour(11.0)
	var al: Dictionary = ce._targets_by_id["duelist_ser_aldric"]
	for _i in 120:
		if bool(al.get("present", false)):
			break
		await _settle(1)
	var post: Vector3 = al["home_pos"]
	var out := Vector3.ZERO
	for k in 12:                           # a side of him where nothing else has words
		var d := Vector3(sin(TAU * k / 12.0), 0.0, cos(TAU * k / 12.0))
		await _stand(post + d * 6.0, post)
		if _words() == "":
			out = d
			break
	var me := lv.player_actor.global_position
	var from := -out                       # he comes from in front of the hero
	var late := {}
	var longest := 0
	for way: String in ["in", "out"]:
		var crossed := -1
		var t0 := Time.get_ticks_msec()
		var last := t0
		while Time.get_ticks_msec() - t0 < 4000:
			var now := Time.get_ticks_msec()
			longest = maxi(longest, now - last)
			last = now
			var gone := clampf((now - t0) / 1000.0, 0.0, 1.0) * 3.0
			var want := me + from * (5.0 - gone if way == "in" else 2.0 + gone)
			var at: Vector3 = al["pos"]
			ce.nudge_target("duelist_ser_aldric", Vector3(want.x - at.x, 0.0, want.z - at.z))
			var near := not ce.get_nearest_interactable(lv.player_actor.global_position, lv.interact_forward(), 3.2).is_empty()
			if crossed < 0 and near == (way == "in"):
				crossed = now
			await process_frame
			if crossed >= 0 and _words().contains("Ser Aldric") == (way == "in"):
				late[way] = Time.get_ticks_msec() - crossed
				break
	var still := Vector2(lv.player_actor.global_position.x - me.x, lv.player_actor.global_position.z - me.z).length()
	_ok("KT9", out != Vector3.ZERO and late.size() == 2 and still < 0.3 and int(late.get("in", 9999)) <= 100 + 2 * longest and int(late.get("out", 9999)) <= 100 + 2 * longest,
		"a fighter who walks into reach of a hero standing still has his words within a tenth of a second, and loses them so when he leaves",
		"ms late %s, longest frame %d ms, hero moved %.2f m, on his post %s" % [late, longest, still, al.get("present")])


## One press of E, all of it in this instant: the world has not moved a step when it is done.
func _press_now() -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_E
		e.physical_keycode = KEY_E
		e.pressed = down
		root.push_input(e)


## The instant after the HUD has asked the world: until the next asking it says what it says now.
func _just_asked() -> void:
	var n := lv.hud.asked
	for _i in 600:
		await process_frame
		if lv.hud.asked > n:
			return


## Ser Aldric set at `to` in this instant. True when a press of E there and then begins his bout (which is called off again).
func _press_with_him_at(to: Vector3) -> bool:
	var ce := lv.combat_encounters
	var al: Dictionary = ce._targets_by_id["duelist_ser_aldric"]
	var at: Vector3 = al["pos"]
	var state: Variant = al["state"]
	ce.nudge_target("duelist_ser_aldric", Vector3(to.x - at.x, 0.0, to.z - at.z))
	_press_now()
	var began := bool(al.get("spar_active", false))
	al["spar_active"] = false
	al["state"] = state
	ce.nudge_target("duelist_ser_aldric", Vector3(at.x - to.x, 0.0, at.z - to.z))
	return began


## Between two askings of the HUD somebody walks into reach: the key does what the screen says, not what the world knows.
func _steps_in_between() -> void:
	var ce := lv.combat_encounters
	lv.ai_director.set_hour(11.0)
	var al: Dictionary = ce._targets_by_id["duelist_ser_aldric"]
	for _i in 120:
		if bool(al.get("present", false)):
			break
		await _settle(1)
	var post: Vector3 = al["home_pos"]
	var free := false
	for k in 12:                           # a side of him where nothing else has words
		await _stand(post + Vector3(sin(TAU * k / 12.0), 0.0, cos(TAU * k / 12.0)) * 6.0, post)
		await _settle(18)
		if _words() == "":
			free = true
			break
	var me := lv.player_actor.global_position
	var before_him := me + lv.interact_forward() * 1.6
	var got := {}
	for planted: bool in [false, true]:
		await _just_asked()
		var empty := lv.hud.prompt_text() == ""
		LivingValley.planted_unsaid = planted
		var first := _press_with_him_at(before_him)
		LivingValley.planted_unsaid = false
		var up := lv.hud.prompt_text().contains("Ser Aldric")
		got[planted] = [empty, first, up]
		await _settle(12)
	_ok("KT5c", free and got[false] == [true, true, true], "a fighter steps into reach between two askings: his words come up with the press, and it is his",
		"[screen empty, bout, his words up] %s" % str(got[false]))
	_ok("KT5c", free and got[true] == [true, true, false], "PLANTED FAULT: a bout begins under an empty screen", str(got[true]))

	var forge: Vector3 = lv.world.smithy_pos
	var stood := false
	for k in 12:
		await _stand(forge + Vector3(sin(TAU * k / 12.0), 0.0, cos(TAU * k / 12.0)) * 5.0, forge)
		if _words().to_lower().ends_with("work at the smithy"):
			stood = true
			break
	await _just_asked()
	var his := _press_with_him_at(lv.player_actor.global_position + lv.interact_forward() * 1.6)
	await _settle(4)
	var asked := _card() != null and _card().call(&"choice_button", "shift_yes") != null
	_ok("KT5d", stood and asked and not his, "somebody steps before the forge whose words stand there: the press is the forge's", "words %s, bout %s, the forge's card %s" % [stood, his, asked])
	await _clear()
	await _settle(18)
	await _just_asked()
	LivingValley.planted_unsaid = true
	his = _press_with_him_at(lv.player_actor.global_position + lv.interact_forward() * 1.6)
	LivingValley.planted_unsaid = false
	_ok("KT5d", his, "PLANTED FAULT: without the screen's word the press is his", "bout %s" % his)
	await _clear()


func _boot(tag: String) -> void:
	root.size = Vector2i(1600, 900)
	var base := OS.get_user_data_dir().path_join(tag)
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 42
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _settle(6)
	lv.atmosphere_rig.set_hour(lv.atmosphere_rig.get_hour(), true)     # the hour moves only when something spends it


## Stands in rings about each place ([name, point]) and presses E wherever the HUD is empty: {silent, bad, seen}.
func _sweep(places: Array, rings: Array[float], per_ring := 6) -> Dictionary:
	var silent := 0
	var later := 0                         # what came up by itself a moment after the press
	var shut := 0                          # spots lost to a page that would not go away
	var bad: Array[String] = []
	var seen := {}
	for place: Array in places:
		for r: float in rings:
			for k in per_ring:
				var a := TAU * k / per_ring + r
				var c: Vector3 = place[1]
				await _stand(c + Vector3(sin(a), 0.0, cos(a)) * r, c)
				if lv.pause_menu.visible or lv.hud_orchestrator.is_any_modal_open():
					await _clear()             # somebody's card came up by itself: put away, and the spot is played all the same
				if lv.pause_menu.visible or lv.hud_orchestrator.is_any_modal_open():
					shut += 1
					continue
				if _words() == "":
					await _settle(18)          # a prompt that is only on its way (0.3 s) is not a silent key
				if _words() != "":
					seen[_words()] = int(seen.get(_words(), 0)) + 1
					continue
				# The press asks the world anew before it acts, and words that come up in that instant are words (KT5c). They are read here, just
				# before it: a card that the press then opens hides them again, and the spot was called silent (the bed at the bar, 7 of 20).
				lv.hud.ask_prompt_now()
				if _words() != "":
					seen[_words()] = int(seen.get(_words(), 0)) + 1
					continue
				silent += 1
				var s0 := _state()
				_press_now()
				var came := _words()
				var by_key := _state() != s0       # the key acts in the instant of the press; who calls him over, or a card of the first line, comes later and by itself
				await _settle(2)
				if _state() != s0 and not by_key:
					later += 1
					print("INFO it came after the press, not by it: %.1f m from %s: %s -> %s, '%s'" % [r, place[0], s0, _state(), came])
				if _state() != s0 and (came != "" or not by_key):
					# Somebody walked up in this very instant and his words came with the press: that is told. But a spot
					# where the screen is empty again and again and the key does something is a fault: he stands there anew.
					await _clear()
					await _stand(c + Vector3(sin(a), 0.0, cos(a)) * r, c)
					await _settle(18)
					if _words() != "" or lv.pause_menu.visible or lv.hud_orchestrator.is_any_modal_open():
						seen[came] = int(seen.get(came, 0)) + 1
						continue
					s0 = _state()
					_press_now()
					await _settle(2)
				if _state() != s0:
					var card: Control = lv.hud_orchestrator.interaction_card
					bad.append("%.1f m from %s, he at %s looks %s: %s -> %s; the card %s, after the press '%s', the key is for %s" % [r, place[0], lv.player_actor.global_position.snappedf(0.01),
						lv.interact_forward().snappedf(0.01), s0, _state(), (card.get(&"_spec") as Dictionary).get("title", "") if card != null and bool(card.call(&"is_open")) else "none", came, lv.key_use()])
					await _clear()
	return {"silent": silent, "bad": bad, "seen": seen, "shut": shut, "later": later}


## Round every place the words of the pieces against the words of the whole: {n, worded, differ, frames}.
func _pieces(places: Array) -> Dictionary:
	var r := {"n": 0, "worded": 0, "differ": [], "steps": {}}
	for place: Array in places:
		for k in 8:
			var a := TAU * k / 8.0
			var c: Vector3 = place[1]
			await _stand(c + Vector3(sin(a), 0.0, cos(a)) * (1.2 + 0.4 * (k % 4)), c)
			await _settle(3)                  # he stands: the road's quiet lets everyone speak
			var whole := lv.interact_prompt()
			var got: Variant = null
			var steps := 0
			while got == null and steps < 50:
				got = lv.ask_step()
				steps += 1
			r.n += 1
			r.worded += int(whole != "")
			r.steps[steps] = int(r.steps.get(steps, 0)) + 1
			if got != whole:
				(r.differ as Array).append("%s %d: '%s' for '%s'" % [place[0], k, got, whole])
	return r


## Places where ValleyLife's providers have something to say, two of each at most: walked for over the town and round it, for a list by hand
## knew none of the second half of them.
func _life_places() -> Array:
	var life := ValleyLife.of(lv)
	var out: Array = []
	var had := {}
	for gx in range(-90, 91, 5):
		for gz in range(-90, 91, 5):
			var at := Vector3(gx, lv.world.ground_y_at(gx, gz), gz)
			for k in LivingValley.ASK_LIFE:
				for c: Dictionary in life.candidates_part(lv, at, Vector3.FORWARD, k, LivingValley.ASK_LIFE):
					var who := String(c["provider"])
					var there: Variant = c.get("pos")
					if not (there is Vector3) or int(had.get(who, 0)) >= 2 or out.any(func(o: Array) -> bool: return (o[1] as Vector3).distance_to(there) < 1.0):
						continue
					had[who] = int(had.get(who, 0)) + 1
					out.append(["life %d, %s" % [k, who], there])
	print("  life's places: ", out.map(func(o: Array) -> String: return o[0]))
	return out


## The places of the valley that hear the key themselves, before the valley's own rule does.
func _own_key_places() -> Array:
	var out: Array = [["the board", ValleyDeeds.NOTICE_BOARD_POS], ["the granary", ValleyDeeds.GRANARY_POS],
		["the muster yard", ValleyWarBand.of(lv)._yard_pos()], ["the stable", ValleyMounts.of(lv).stable_anchor()]]
	for row: Array in [["ValleyFamily", "table_pos"], ["ValleyFamily", "stage_pos"], ["ValleyFamily", "green_pos"], ["ValleyWater", "post_pos"]]:
		var n := lv.get_node_or_null(NodePath(String(row[0])))
		var at: Variant = n.get(StringName(row[1])) if n != null else null
		if at is Vector3 and (at as Vector3).is_finite() and at != Vector3.ZERO:
			out.append([row[1], at])
	var hs := lv.get_node_or_null(^"ValleyHomestead")
	if hs != null:
		for sid: Variant in (hs.get(&"sites") as Dictionary):
			out.append(["the plot", (hs.get(&"sites") as Dictionary)[sid]["table"]])
	return out


func _run() -> void:
	await _boot("test_key_as_told")
	var early := ValleyOrientation.SLEEP_FROM_HOUR * 60 - FlagonDoor.valley_minute_of_day(lv)
	if early > 0:                      # a bed is let from dusk
		ValleyOrientation.pass_minutes(lv, early)
		await _settle(6)
	var e := FlagonDoor.of(lv).entry()
	var door: Vector3 = e["door"]
	var out: Vector3 = e["out_dir"]
	var today := lv.session.rooms_rev
	lv.session.rooms_rev = RoomsSwitch.OLD

	await _stand(door + out * 4.4, door)
	var w1 := _words()
	var s1 := _state()
	await _key(KEY_E)
	_ok("KT1", w1 == "" and _state() == s1, "4.4 m before the Flagon the HUD is empty and E does nothing", "'%s' | %s -> %s" % [w1, s1, _state()])

	await _clear()
	await _stand(door + out * 2.4, door)
	var w2 := _words()
	var s2 := _state()
	var c2 := _purse()
	var t2 := _tick()
	await _key(KEY_E)
	var card := _card()
	var said := JSON.stringify(card.get(&"_spec")) if card != null else ""
	var rate := lv.session.surfaces.room_rate(&"sunken_flagon")
	_ok("KT2", w2.to_lower().ends_with("rest at the tavern") and card != null and _tick() == t2 and _purse() == c2 and said.contains("(%d copper)" % rate) and said.contains("07:00"),
		"at the words E asks first, with the price and the hour of waking", "'%s' | %s" % [w2, said.left(420)])
	await _choose("leave")
	var s2b := _state()
	await _key(KEY_E)
	await _key(KEY_ESCAPE)
	_ok("KT2b", card != null and s2b == s2 and _state() == s2, "\"Not now\" and Esc cost nothing", "%s | %s | %s" % [s2, s2b, _state()])

	var row := lv.session.surfaces._players[0] as Dictionary
	row["coin"] = rate - 1
	await _key(KEY_E)
	var shut := _card() != null and (_card().call(&"choice_button", "sleep") as Button).disabled
	_ok("KT3", shut, "a purse of %d cannot press sleep" % (rate - 1), _state())
	await _choose("leave")
	row["coin"] = c2

	await _key(KEY_E)
	var slept := await _choose("sleep")
	var hour := FlagonDoor.valley_minute_of_day(lv)
	_ok("KT4", slept and _purse() == c2 - rate and _tick() > t2 and hour == 7 * 60 and _card() == null, "he sleeps when he says so: one price, awake at the hour named",
		"%d -> %d copper, %d min on, %02d:%02d" % [c2, _purse(), _tick() - t2, hour / 60, hour % 60])
	await _clear()
	lv.session.rooms_rev = today
	var bar := FlagonDoor.of(lv).rest_point(door)
	await _at_the_bar(bar, door + out * 2.4, door)

	var forge: Vector3 = lv.world.smithy_pos
	var stair := lv.world.barrow_way_up()["pos"] as Vector3
	var green := lv.world.world_pos(Vector3(lv.world.anchors.dungeon_portal))      # where its words stood by a grindstone
	var old: Array = [["the Flagon", door], ["the bar", bar], ["the forge", forge], ["the stair", stair], ["the green", green]]
	var sw := await _sweep(old, [1.0, 2.5, 3.5, 4.5, 5.5, 6.8, 7.8, 9.0])
	_ok("KT5", int(sw.silent) > 30 and (sw.bad as Array).is_empty(), "the old uses: where the HUD is empty E changes nothing (%d such spots)" % int(sw.silent), "%d bad: %s" % [(sw.bad as Array).size(), "; ".join((sw.bad as Array).slice(0, 5))])
	for a: String in OS.get_cmdline_user_args():             # bar=20: that many more rounds about the bar, for a spot that is red once in many
		for k in int(a.trim_prefix("bar=")) if a.begins_with("bar=") else 0:
			var more := await _sweep([["the bar", bar]], [2.5 + 0.1 * k, 3.5, 4.5 - 0.1 * k], 12)
			print("INFO bar round %d: %d silent, bad %s" % [k, int(more.silent), more.bad])
	var own := _own_key_places()
	var sw2 := await _sweep(own, [1.0, 2.0, 3.0, 4.5, 6.0])
	_ok("KT5b", own.size() >= 6 and int(sw2.silent) > 30 and (sw2.bad as Array).is_empty(), "%d places that hear the key themselves: the same (%d such spots)" % [own.size(), int(sw2.silent)],
		"%d bad: %s | words met: %s" % [(sw2.bad as Array).size(), "; ".join((sw2.bad as Array).slice(0, 5)), str(sw2.seen)])

	await _steps_in_between()
	var asked := false
	var worked := false
	for k in 12:
		await _stand(forge + Vector3(sin(TAU * k / 12.0), 0.0, cos(TAU * k / 12.0)) * 5.0, forge)
		if _words().to_lower().ends_with("work at the smithy"):
			var c6 := _purse()
			await _key(KEY_E)
			await _settle(4)
			asked = _card() != null and _purse() == c6      # lane X: the hours and the pay are asked first
			worked = await _choose("shift_yes") and _purse() > c6
			break
	_ok("KT6", asked and worked, "at \"Work at the smithy\" E asks, and the yes works a paid shift", _state())
	await _clear()
	await _stand(stair, stair + lv.world.barrow_out() * -3.0)
	var w6 := _words()
	await _key(KEY_E)
	await _settle(6)
	var below := lv._in_dungeon
	var foot := lv.player_actor.global_position
	var bier := lv.world.barrow_end.chest_at
	await _stand_below(bier + Vector3(foot.x - bier.x, 0.0, foot.z - bier.z).normalized() * 4.0, bier)          # in the hero's room, nothing in reach
	var w8 := _words()
	await _key(KEY_E)
	await _settle(6)
	var stayed := lv._in_dungeon
	await _stand_below(foot, foot + Vector3(0.0, 0.0, 1.0))
	var w7 := _words()
	await _key(KEY_E)
	_ok("KT6b", w6.contains("Hollowbone Barrow") and below and w8 == "" and stayed and w7.ends_with("Climb back up") and not lv._in_dungeon,
		"the stair goes down where it says so; below, the words for the way up stand at its foot and E takes it, and far from it there are none and E does nothing", "'%s' | '%s' | '%s', stayed %s" % [w6, w8, w7, stayed])

	# The world is asked ten times a second, not every frame; the key asks for itself first.
	await _clear()
	var till := ValleyOrientation.SLEEP_FROM_HOUR * 60 - FlagonDoor.valley_minute_of_day(lv)
	if till > 0:                       # it is morning since he slept, and a bed is let from dusk
		ValleyOrientation.pass_minutes(lv, till)
		await _settle(6)
	lv.session.rooms_rev = RoomsSwitch.OLD
	await _stand(door + out * 2.4, door)
	await create_timer(0.3).timeout
	var n0 := lv.hud.asked
	var f0 := Engine.get_process_frames()
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 2000:
		await process_frame
	var spent := (Time.get_ticks_msec() - t0) / 1000.0
	var n1 := lv.hud.asked - n0
	_ok("KT7", n1 >= 1 and n1 <= int(spent * 10.0) + 4 and _words().ends_with("Rest at the tavern"), "standing still he costs ten askings a second at most, and the words stay",
		"%d in %d frames, %.1f s, '%s'" % [n1, Engine.get_process_frames() - f0, spent, _words()])
	lv.hud._apply_prompt("[E] Words of a moment ago")
	lv.hud._ask_t = 0.0                    # no asking is due: only the key can set it right
	lv.action_context_interact()
	_ok("KT8", lv.hud.prompt_text().ends_with("Rest at the tavern"), "the key asks the world itself before it acts: the words are those of the act", "'%s'" % lv.hud.prompt_text())
	await _clear()
	lv.session.rooms_rev = today
	await _foe_walks_by()

	var all: Array = old + _own_key_places()
	for id: String in ["smith", "duelist_ser_aldric"]:
		if lv.combat_encounters._targets_by_id.has(id):
			all.append([id, lv.combat_encounters._targets_by_id[id]["pos"]])
	all.append_array(_life_places())
	var pc := await _pieces(all)
	var short: Array[int] = []
	for k in LivingValley.ASK_LIFE:
		LivingValley.planted_ask_short = k
		short.append(((await _pieces(all)).differ as Array).size())
	LivingValley.planted_ask_short = -1
	_ok("KT11", (pc.differ as Array).is_empty() and int(pc.worded) >= 10 and (pc.steps as Dictionary).keys() == [5] and short.min() > 0,
		"asked a piece a frame he reads what he reads asked all at once, and each piece of the life's left out is seen",
		"%d stands, %d with words, pieces %s, differ %s; planted %s" % [pc.n, pc.worded, pc.steps, (pc.differ as Array).slice(0, 4), short])

	lv.planted_old_reach = true
	var sw10 := await _sweep(old, [4.5, 5.5])
	lv.planted_old_reach = false
	_ok("KT10", (sw10.bad as Array).size() > 0, "PLANTED FAULT: with the old wide reach back the sweep catches it", "%d of %d, behind a page %d, words met %s" % [(sw10.bad as Array).size(), int(sw10.silent), int(sw10.shut), sw10.seen])
	await _end()


## Dusk in a journey of today: the step before the open door has no word of a bed, the bar has.
func _at_the_bar(bar: Vector3, step: Vector3, door: Vector3) -> void:
	ValleyOrientation.pass_minutes(lv, posmod(ValleyOrientation.SLEEP_FROM_HOUR * 60 - FlagonDoor.valley_minute_of_day(lv), 1440))
	await _settle(6)
	await _stand(step, door)
	var outside := _words()
	await _stand_below(bar, FlagonHall.of(lv).at("bed"))
	var words := _words()
	var before := _state()
	await _key(KEY_E)
	var asked := ValleyRest.of(lv).card_open() and ValleyRest.of(lv).choice_ids().has("sleep")
	await _choose("leave")
	_ok("KT2c", FlagonDoor.of(lv).own_hall() and not outside.to_lower().contains("rest at") and not outside.to_lower().contains("bed") and words.ends_with(ScreenWords.w("valley.hall.prompt_bed")) and asked and _state() == before,
		"a journey of today: the bed is asked for at the bar, not on the step, and asking costs nothing", "'%s' | '%s' | asked %s | %s -> %s" % [outside, words, asked, before, _state()])
	await _clear()


func _end() -> void:
	await _clear()
	lv.prepare_for_teardown()
	root.remove_child(lv)
	lv.free()
	await _settle(2)
	print("KEY AS TOLD: %d passed, %d failed" % [_p, _f])
	quit(_f)
