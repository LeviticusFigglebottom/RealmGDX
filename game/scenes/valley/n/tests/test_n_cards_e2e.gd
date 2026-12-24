extends SceneTree
## Lane N cards (play review INBOX_Z 03:00 ET, items 12, 13, 15, 29, 30; docs/cloud/n/reach/review_cards.md), played
## from New Journey through the wizard (LifeJourney) with the player's own input: the interact action and the wait key
## through Input.parse_input_event, the cards' buttons pressed as a click sends them. The clock moves only by the
## wait card, the work itself, and the sky running while a card is open.
##   CD01 PROMPTS    at each of the six land places by day the HUD says what E does there ("[@interact] Sell your produce",
##                   "[@interact] Buy a rod at the mill race"), never the place's bare name ("[@interact] The produce buyer")
##   CD02 BOAT       aboard the hired skiff the rower's hands hold no sword and no shield (the rig's weapon_r and
##                   weapon_l sockets are empty); tied up at the jetty and ashore he has them again
##   CD03 HOURS      every land button that spends time says how long, and the clock moves exactly that much: the
##                   strip turned and sown in 1 h 30 min (the review: 09:07 to 20:49), a cast in 20 minutes
##   CD04 FACTS      the produce buyer's card lists only goods in the pack (not Cloth, Iron, Luxury Goods unheld)
##   CD05 CLOSING    a buyer's card open at 19:5x closes by itself when the buyer goes home at 20:00, saying so
##   CD06 NIGHT      at 21:00 nobody trades: the buyer's prompt and card say "The buyer has gone home; come back
##                   after six." and offer no sale; the farmer's hen and the foreman's pick are off with the keeper's
##                   hours on the button; the player's own work (casting) still goes on; the purse and the pack do not
##                   move; after the night (wait to dawn) the buyer buys again
##   CD07 LOCKUP     in the lock-up the prisoner's hands are empty and the door's prompt says what E does; sitting out
##                   the sentence by the card's button lets him out with his sword back. (The sentence itself is set
##                   by a code call: getting arrested by input is X's test_life_law.)
##   CD08 ERRORS     0 script errors
## Planted faults (CD_PLANT, run in this test on live state): the old name-only prompt (ValleyLand.prompt_for on a
## candidate without "words") must fail CD01's rule; the old buyer facts (every land good) must list a good not held;
## a keeper with no hours (always here) must leave the night's hen enabled. Exit code = failures.
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_cards_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const GONE := "The buyer has gone home; come back after six."


class ErrorTrap extends Logger:
	var lines: Array[String] = []
	var count := 0

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_WARNING:
			return
		count += 1
		if lines.size() < 20:
			lines.append("%s:%d %s %s %s" % [file.get_file(), line, function, code.left(160), rationale.left(160)])

	func _log_message(_message: String, _error: bool) -> void:
		pass


var _passed := 0
var _failed := 0
var v: LivingValley = null
var land: ValleyLand = null
var trap := ErrorTrap.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	else:
		_failed += 1
		printerr("  [FAIL] %s :: %s%s" % [gate, label, (" -- " + detail) if detail != "" else ""])
	return cond


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame
		await process_frame


func _wait_until(cond: Callable, timeout_s: float) -> bool:
	var end_ms := Time.get_ticks_msec() + int(timeout_s * 1000.0)
	while Time.get_ticks_msec() < end_ms:
		if bool(cond.call()):
			return true
		await process_frame
	return bool(cond.call())


# ------------------------------------------------------------------ eyes

## The minute the player sees: the Chronicle's minute refined by the sky's hour (as test_n_time_e2e).
func tick() -> int:
	var c := int(v.session._current_chronicle_tick())
	var rig: Variant = v.get(&"atmosphere_rig")
	if rig == null:
		return c
	var d := posmod(int(float(rig.call(&"get_hour")) * 60.0) - posmod(c, 1440), 1440)
	if d > 720:
		d -= 1440
	return c + d


func hm(t: int) -> String:
	var m := posmod(t, 1440)
	return "d%d %02d:%02d" % [int(t / 1440), int(m / 60), m % 60]


func hour() -> float:
	return land._hour()


func purse() -> int:
	return int(v.session.surfaces.coin_of(v.local_slot))


func pack() -> Dictionary:
	var out := {}
	for g: StringName in ValleyLand.LAND_GOODS:
		out[String(g)] = v.session.surfaces.goods_of(v.local_slot, g)
	return out


## What the rig's hands hold: [weapon_r, weapon_l] (null for empty), the state the body draws from.
func hands() -> Array:
	var rig := v.player_actor.rig
	return [rig.held(&"weapon_r"), rig.held(&"weapon_l")] if rig != null else [null, null]


func hands_word() -> String:
	var h := hands()
	return "weapon_r=%s weapon_l=%s actor.weapon=%s family=%s" % [str(h[0] != null), str(h[1] != null), str(v.player_actor.weapon != null), String(v.player_actor.family)]


# ------------------------------------------------------------------ the data's own numbers and words (not the code's)

## The minutes a choice spends, read from data/ai/land.json as the review asks ("taken from the same numbers").
func _min(cid: String) -> int:
	var d := ValleyLand.data()
	var f: Dictionary = d.get("field", {})
	var pn: Dictionary = d.get("pen", {})
	var e: Dictionary = d.get("eat", {})
	match cid:
		"till": return int(f.get("till_min", 0))
		"water": return int(f.get("water_min", 0))
		"harvest": return int(f.get("harvest_min", 0))
		"cast": return int((d.get("fishing", {}) as Dictionary).get("cast_min", 0))
		"eat": return int((e.get("meat_fish", {}) as Dictionary).get("minutes", 0))
		"dig": return int((d.get("quarry", {}) as Dictionary).get("dig_min", 0))
		"hunt": return int((d.get("hunt", {}) as Dictionary).get("hunt_min", 0))
		"feed", "fodder": return int(pn.get("feed_min", 0))
		"collect": return int(pn.get("collect_min", 0))
	if cid.begins_with("sow:"):
		return int(f.get("plant_min", 0))
	if cid.begins_with("eat:"):
		return int((e.get(cid.substr(4), {}) as Dictionary).get("minutes", 0))
	return 0


## "20 minutes", "1 hour", "2 hours", "1 hour 30 minutes".
static func _span(m: int) -> String:
	var h := m / 60
	var r := m % 60
	var hw := "%d hour%s" % [h, "" if h == 1 else "s"]
	var mw := "%d minute%s" % [r, "" if r == 1 else "s"]
	return mw if h == 0 else (hw if r == 0 else hw + " " + mw)


## Any of the place's prompt words in the data (own, trade or shut), "" when it has none.
func _words(id: String) -> String:
	var said := v.interact_prompt().trim_prefix("[@interact] ")
	for row: Variant in (ValleyLand.data().get("places", []) as Array):
		if String((row as Dictionary).get("id", "")) == id:
			for w: Variant in ((row as Dictionary).get("prompt", {}) as Dictionary).values():
				if said.begins_with(String(w)):
					return said
	return ""


# ------------------------------------------------------------------ hands (the player's)

func key(kc: Key, hold_frames := 1) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(hold_frames if pressed else 2)


func press_interact() -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventAction.new()
		ev.action = &"interact"
		ev.pressed = pressed
		ev.strength = 1.0 if pressed else 0.0
		Input.parse_input_event(ev)
		await _frames(2)


func close_all() -> void:
	for _i in 6:
		if not v._is_any_modal_open():
			return
		await key(KEY_ESCAPE)
	if v.pause_menu != null and v.pause_menu.visible:
		await key(KEY_ESCAPE)


## The wait key's card (lane N time) and one of its buttons.
func wait_by_key(choice: String) -> bool:
	await close_all()
	await key(KEY_N)
	var ok := LJ.card_ids(v).has(choice) and LJ.press_card(v, choice)
	await _frames(4)
	await close_all()
	return ok


## Stands the player a step from land place `id`, facing it (as test_n_land_e2e).
func go_land(id: String) -> void:
	await close_all()
	var at := land.place_pos(id)
	var back := Vector3(0.0, 0.0, 1.2)
	for dir: Vector3 in [Vector3(0, 0, 1.2), Vector3(1.2, 0, 0), Vector3(0, 0, -1.2), Vector3(-1.2, 0, 0)]:
		var p := at + dir
		if absf(v.world.ground_y_at(p.x, p.z) - at.y) < 0.6:
			back = dir
			break
	var stand := at + back
	v.world.teleport_player(v.player_actor, Vector3(stand.x, v.world.ground_y_at(stand.x, stand.z) + 0.05, stand.z))
	v.player_actor.velocity = Vector3.ZERO
	v.player_actor.face_yaw = atan2(-back.x, -back.z)
	if v.player_ctrl != null:
		v.player_ctrl.cam_yaw = atan2(back.x, back.z)
	await _frames(4)


func open_land(id: String) -> bool:
	await go_land(id)
	await press_interact()
	return land.card_open() and land._card_place == id


func choice(id: String) -> Dictionary:
	for c: Dictionary in land.card_choices:
		if String(c["id"]) == id:
			return c
	return {}


func offered() -> String:
	var ids: Array[String] = []
	for c: Dictionary in land.card_choices:
		ids.append("%s%s" % [String(c["id"]), "" if bool(c.get("enabled", true)) else "(off)"])
	return ",".join(ids)


## Presses the land card's button for `id` as a click does. The choice's result ({} when not pressable).
func press(id: String) -> Dictionary:
	var i := land.choice_index(id)
	if i < 0:
		return {}
	var b := land.card().choice_button_at(i)
	if b == null or b.disabled:
		return {}
	land.last_result = {}
	b.pressed.emit()
	await _frames(3)
	return land.last_result


func rest_breath(need: float) -> void:
	await _wait_until(func() -> bool: return v.player_actor.vitals.stamina >= need and v.player_actor.vitals.winded <= 0.0, 30.0)


# ------------------------------------------------------------------ the run

func _run() -> void:
	print("test_n_cards_e2e: play review items 12, 13, 15, 29, 30 by keys")
	var j: Dictionary = await LJ.begin(self, "n_cards")
	v = j.get("v")
	if not bool(j.get("ok", false)) or v == null:
		_ok("BOOT", "New Journey reaches the valley", false, String(j.get("error", "")))
		quit(1)
		return
	await _frames(90)
	await close_all()
	land = ValleyLand.of(v)
	print("  start %s, purse %d, %s" % [hm(tick()), purse(), hands_word()])
	# Morning light first (the wait key, as a player would).
	var guard := 0
	while (hour() >= 17.0 or hour() < 7.0) and guard < 16:
		guard += 1
		await wait_by_key("wait_hour")

	await _boat()
	await _prompts()
	await _hours_and_facts()
	await _closing()
	await _night()
	await _lockup()
	_plants()

	_ok("CD08", "0 script errors", trap.count == 0, str(trap.lines))
	await LJ.finish(self, j)
	print("test_n_cards_e2e: %d passed, %d failed" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


# CD02: the rower's hands.
func _boat() -> void:
	var slot := v.local_slot
	var vw := ValleyWater.of(v)
	var had_shield := hands()[1] != null
	_ok("CD02", "New Journey's hero holds a weapon (what the rower must put away)", hands()[0] != null, hands_word())
	if purse() < 40:
		v.session.surfaces.credit_coin(slot, 40 - purse())     # setup (not a player command): a hire's fee and deposit
		v.session.purse.reconcile(slot)
		if v.session.deeds != null:
			v.session.deeds.reconcile_purse(slot)
	var pp := vw.post_pos
	v.world.teleport_player(v.player_actor, Vector3(pp.x + 1.4, v.world.ground_y_at(pp.x + 1.4, pp.z) + 0.05, pp.z))
	LJ.face(v, pp)
	await _frames(20)
	var post_words := vw.prompt_for(slot)
	_ok("CD01", "Wade's post says what E does there", post_words.contains("Hire a boat"), post_words)
	await press_interact()
	var hired := LJ.press_card(v, "hire")
	await _frames(6)
	await close_all()
	var boats := vw.boats_of(slot)
	if not _ok("CD02", "a skiff is hired at the post (card button)", hired and boats.size() == 1, str(boats)):
		return
	var js := ValleyWater.JETTY_STEP
	v.world.teleport_player(v.player_actor, Vector3(js.x, v.world.ground_y_at(js.x, js.y) + 0.05, js.y))
	LJ.face(v, Vector3(ValleyWater.MOOR_AT.x, 0.0, ValleyWater.MOOR_AT.y))
	await _frames(20)
	await press_interact()
	await _frames(6)
	var h := hands()
	_ok("CD02", "aboard, the rower's hands hold no sword and no shield", vw.is_aboard(slot) and h[0] == null and h[1] == null and v.player_actor.weapon == null,
		"aboard=%s %s" % [str(vw.is_aboard(slot)), hands_word()])
	# The gear's own re-sync while aboard (what an inventory change runs) does not put the sword back in his hand.
	v.call(&"_apply_active_weapon_loadout_to_player", false)
	await _frames(4)
	h = hands()
	_ok("CD02", "a loadout re-sync at the oars leaves the hands empty", vw.is_aboard(slot) and h[0] == null and h[1] == null, hands_word())
	await press_interact()          # tie up at the jetty, step ashore
	await _frames(8)
	h = hands()
	_ok("CD02", "ashore, the weapon (and shield) are in hand again", not vw.is_aboard(slot) and h[0] != null and had_shield == (h[1] != null),
		"aboard=%s %s" % [str(vw.is_aboard(slot)), hands_word()])


# CD01: what E does at each land place.
func _prompts() -> void:
	var bare := 0
	for id: String in ["field", "pen", "fishing", "quarry", "hunt", "buyer"]:
		await go_land(id)
		var said := v.interact_prompt()
		var label := String((land.places[id] as Dictionary)["label"])
		var want := _words(id)
		var good := said == "[@interact] " + want and said != "[@interact] " + label
		bare += 0 if good else 1
		_ok("CD01", "at %s the prompt says what E does" % id, good, "'%s' (name: '%s')" % [said, label])
	print("  name-only prompts: %d" % bare)
	await go_land("buyer")
	_ok("CD01", "the produce buyer's prompt by day is 'Sell your produce'", v.interact_prompt() == "[@interact] Sell your produce", v.interact_prompt())


# CD03 and CD04 by day.
func _hours_and_facts() -> void:
	var slot := v.local_slot
	# The field: rent, turn, sow.
	if not await open_land("field"):
		_ok("CD03", "the strip's card opens", false)
		return
	await press("rent")
	await rest_breath(30.0)
	var till := choice("till")
	var till_min := _min("till")
	_ok("CD03", "the till button says how long", String(till.get("text", "")).contains("(%s)" % _span(till_min)) and till_min == int(ValleyLand.cfg("field")["till_min"]),
		String(till.get("text", "")))
	var t0 := tick()
	var r := await press("till")
	var t1 := tick()
	_ok("CD03", "turning the strip moves the clock the button's hours", bool(r.get("ok", false)) and absi(t1 - t0 - till_min) <= 1,
		"%s -> %s (%d min) %s" % [hm(t0), hm(t1), t1 - t0, String(r.get("line", ""))])
	var sow_id := ""
	for c: Dictionary in land.card_choices:
		if String(c["id"]).begins_with("sow:") and bool(c.get("enabled", true)):
			sow_id = String(c["id"])
			break
	var sow_min := _min(sow_id) if sow_id != "" else -1
	_ok("CD03", "a sow button says how long", sow_id != "" and String(choice(sow_id).get("text", "")).contains(_span(sow_min)), String(choice(sow_id).get("text", offered())))
	var t2 := tick()
	r = await press(sow_id)
	var t3 := tick()
	_ok("CD03", "sowing moves the clock the button's minutes", bool(r.get("ok", false)) and absi(t3 - t2 - sow_min) <= 1, "%d min %s" % [t3 - t2, String(r.get("line", ""))])
	_ok("CD03", "turning and sowing one strip takes 1 h 30 min of the day, not a day (review: 09:07 to 20:49)", absi(t3 - t0 - (till_min + sow_min)) <= 2,
		"%s -> %s" % [hm(t0), hm(t3)])
	var water := choice("water")
	_ok("CD03", "the water button says how long", String(water.get("text", "")).contains(_span(_min("water"))), String(water.get("text", offered())))
	await close_all()
	# The other places' time buttons, as their cards show them.
	await open_land("fishing")
	await press("buy:rod")
	var cast := choice("cast")
	_ok("CD03", "the cast button says how long", String(cast.get("text", "")) == "Lay a line and wait (%s)" % _span(_min("cast")), String(cast.get("text", offered())))
	var caught := 0
	var casts := 0
	while caught < 1 and casts < 12:
		await rest_breath(10.0)
		var c0 := tick()
		r = await press("cast")
		casts += 1
		caught += int(r.get("caught", 0))
		if casts == 1:
			_ok("CD03", "a cast moves the clock the button's minutes", absi(tick() - c0 - _min("cast")) <= 1, "%d min" % (tick() - c0))
	await close_all()
	print("  fish: %d in %d casts, %s" % [caught, casts, hm(tick())])
	# Every time-spending choice says its time (the words come from the same numbers the work passes).
	var spend := ["till", "water", "harvest", "cast", "eat", "dig", "hunt", "feed", "fodder", "collect", "sow:wheat", "eat:grain", "eat:meat_fish"]
	var zero: Array[String] = []
	for cid: String in spend:
		if _min(cid) <= 0:
			zero.append(cid)
	_ok("CD03", "every land choice that spends time has its minutes", zero.is_empty(), str(zero))
	# CD04: the buyer's facts.
	if not await open_land("buyer"):
		_ok("CD04", "the buyer's card opens", false)
		return
	var spec := land.card_spec(slot, "buyer")
	var held := pack()
	var listed: Array[String] = []
	var unheld: Array[String] = []
	for f: Dictionary in (spec["facts"] as Array):
		for g: StringName in ValleyLand.LAND_GOODS:
			if String(f["k"]) == ValleySurfaces.display_name(g):
				listed.append(String(g))
				if int(held[String(g)]) <= 0:
					unheld.append(String(g))
	var want: Array[String] = []
	for g2: StringName in ValleyLand.LAND_GOODS:
		if int(held[String(g2)]) > 0:
			want.append(String(g2))
	_ok("CD04", "the buyer's facts list only what is in the pack, and all of it", unheld.is_empty() and listed == want,
		"listed %s, pack %s" % [str(listed), str(held)])
	await close_all()


# CD05: a card open as the buyer goes home closes.
func _closing() -> void:
	# To the evening by the wait key: dusk (18:00), an hour more; then the field's own work to 19:5x.
	await wait_by_key("wait_dusk")
	while hour() < 19.0:
		if not await wait_by_key("wait_hour"):
			break
	await open_land("fishing")
	while hour() < 19.65:
		await rest_breath(10.0)
		if (await press("cast")).is_empty():
			break
	await close_all()
	print("  evening %s (hour %.2f)" % [hm(tick()), hour()])
	var opened := await open_land("buyer")
	var here := (hour() >= 6.0 and hour() < 20.0)
	_ok("CD05", "before 20:00 the buyer's card opens with the buyer there", opened and here and hour() < 20.0, "%s here=%s" % [hm(tick()), str(here)])
	var closed := await _wait_until(func() -> bool: return not land.card_open(), 60.0)
	_ok("CD05", "the buyer's card closes by itself when she goes home", closed and hour() >= 20.0 and hour() < 20.5, "%s" % hm(tick()))
	_ok("CD05", "and says so: '%s'" % GONE, land.last_toast == GONE and land.last_toast == "The buyer has gone home; come back after six.", land.last_toast)
	await close_all()


# CD06: nobody trades at night; own work goes on; after the night the buyer buys again.
func _night() -> void:
	var slot := v.local_slot
	while hour() < 21.0 and hour() >= 12.0:
		if not await wait_by_key("wait_hour"):
			break
	print("  night %s (hour %.2f) pack %s purse %d" % [hm(tick()), hour(), str(pack()), purse()])
	var p0 := purse()
	var g0 := pack()
	await go_land("buyer")
	var said := v.interact_prompt()
	_ok("CD06", "at night the buyer's prompt says she has gone and when she is back", said.begins_with("[@interact] ") and said.contains("back at six") and not said.contains("Sell"), said)
	await press_interact()
	var spec := land.card_spec(slot, "buyer")
	var sells_on := 0
	for c: Dictionary in land.card_choices:
		if String(c["id"]).begins_with("sell:") and bool(c.get("enabled", true)):
			sells_on += 1
	_ok("CD06", "the buyer's card at night: 'The buyer has gone home; come back after six.' and no sale", land.card_open() and String(spec["body"]) == "The buyer has gone home; come back after six." and sells_on == 0,
		"%s | %s" % [String(spec["body"]), offered()])
	await close_all()
	await open_land("pen")
	var hen := choice("buy:hen")
	_ok("CD06", "the farmer sells no hen at night: the button is off and says when he is back", not hen.is_empty() and not bool(hen.get("enabled", true)) and String(hen.get("hint", "")) == "The farmer is back at six",
		str(hen))
	var pressed := await press("buy:hen")
	_ok("CD06", "pressing it does nothing", pressed.is_empty() and int(land.slot_state(slot)["hens"]) == 0)
	await close_all()
	await open_land("quarry")
	var pick := choice("buy:pick")
	_ok("CD06", "the foreman sells no pick at night", not pick.is_empty() and not bool(pick.get("enabled", true)) and String(pick.get("hint", "")) == "The foreman is back at six", str(pick))
	_ok("CD06", "and the quarry's prompt says so", v.interact_prompt().contains("back at six"), v.interact_prompt())
	await close_all()
	_ok("CD06", "nothing was bought or sold at night: the purse and the pack are as they were", purse() == p0 and pack() == g0, "%d -> %d, %s -> %s" % [p0, purse(), str(g0), str(pack())])
	await open_land("fishing")
	var cast := choice("cast")
	_ok("CD06", "the player's own work (a cast) goes on at night", not cast.is_empty() and bool(cast.get("enabled", true)), offered())
	await close_all()
	# A whole night on, the buyer is back.
	await wait_by_key("wait_dawn")
	await LJ.through_night(self, v)
	var guard := 0
	while (hour() < 6.0 or hour() >= 20.0) and guard < 4:
		guard += 1
		await wait_by_key("wait_hour")
	await go_land("buyer")
	var day_words := v.interact_prompt()
	await press_interact()
	var sells := 0
	for c2: Dictionary in land.card_choices:
		if String(c2["id"]).begins_with("sell:") and bool(c2.get("enabled", true)):
			sells += 1
	var has_goods := false
	for g: String in pack().keys():
		has_goods = has_goods or int(pack()[g]) > 0
	_ok("CD06", "after the night (%s) the buyer is back: 'Sell your produce' and a sale offered" % hm(tick()), day_words == "[@interact] Sell your produce" and (sells > 0 or not has_goods),
		"%s | %s" % [day_words, offered()])
	await close_all()


# CD07: the lock-up.
func _lockup() -> void:
	var slot := v.local_slot
	var life := ValleyLawLife.of(v)
	var lw := life.law(v) if life != null else null
	if not _ok("CD07", "the law's lock-up is in the valley", lw != null and not life.places(v).is_empty()):
		return
	await close_all()
	var had_shield := hands()[1] != null
	lw.start_sentence(slot, 2, "taken up on the road")     # setup: the arrest (X's test_life_law gets there by input)
	await _frames(20)
	var cell: Vector3 = life.places(v).cell
	var in_cell := LJ.ground(v, cell).distance_to(v.player_actor.global_position) <= ValleyLawLife.CELL_R + 0.5
	var h := hands()
	_ok("CD07", "in the lock-up the prisoner's hands are empty (no sword, no shield)", lw.serving(slot) and in_cell and h[0] == null and h[1] == null,
		"serving=%s in_cell=%s %s" % [str(lw.serving(slot)), str(in_cell), hands_word()])
	LJ.face(v, cell)
	await _frames(4)
	var said := v.interact_prompt()
	_ok("CD07", "the lock-up door's prompt says what E does", said.get_slice("] ", 1) == "Call the guard at the lock-up door", said)
	await press_interact()
	await _frames(4)
	var ids := LJ.card_ids(v)
	var sat := ids.has("wait_out") and LJ.press_card(v, "wait_out")
	await _frames(10)
	await close_all()
	h = hands()
	_ok("CD07", "the sentence sat out by the card, he walks out with his weapon in hand", sat and not lw.serving(slot) and h[0] != null and had_shield == (h[1] != null),
		"ids=%s serving=%s %s" % [str(ids), str(lw.serving(slot)), hands_word()])


# CD_PLANT: each rule above catches its fault.
func _plants() -> void:
	var t := {"kind": "land", "ref": "buyer", "label": "The produce buyer"}
	var old_words := ValleyLand.prompt_for(t)          # a candidate without words: the old name-only prompt
	_ok("CD_PLANT", "the name-only prompt fails CD01's rule", old_words == "[@interact] The produce buyer" and old_words != "[@interact] Sell your produce", old_words)
	var unheld := 0
	for g: StringName in ValleyLand.LAND_GOODS:          # the old facts: every land good, held or not
		if v.session.surfaces.goods_of(v.local_slot, g) <= 0:
			unheld += 1
	_ok("CD_PLANT", "the old facts (every land good) would list a good the pack lacks", unheld > 0, "%d unheld" % unheld)
	var row: Dictionary = (land.places["pen"] as Dictionary)["row"]
	var k: Dictionary = row["keeper"]
	var hrs: Variant = k.get("hours")
	k["hours"] = [0, 24]                                 # a keeper with no hours: always here
	var sh := 0.0
	var rig := v.get(&"atmosphere_rig") as AtmosphereRig
	if rig != null:
		sh = rig.get_hour()
		rig.set_hour(21.5, rig.is_clock_held())
	var spec := land.card_spec(v.local_slot, "pen")
	var on := false
	for c: Dictionary in (spec["choices"] as Array):
		if String(c["id"]) == "buy:hen":
			on = bool(c.get("enabled", true))
	k["hours"] = hrs
	if rig != null:
		rig.set_hour(sh, rig.is_clock_held())
	_ok("CD_PLANT", "a keeper with no hours leaves the night's hen on sale (CD06 catches it)", on)
