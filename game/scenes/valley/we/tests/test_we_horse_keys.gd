extends SceneTree
## Cloud WE: the horses and the kept hunting with the player's own hands, from New Journey. He walks (LJ.walk_to: the body
## over the ground at a walking pace), and everything else is an input action through the window or the pressed signal of a
## button on a card or the talk panel. The test reads state and changes none, but for his purse, filled once (SETUP).
##   TAKE    Crumb's words name her owner; the key and the card's button put him on her back
##   RIDE    the move keys alone take her out from the rail, away, and home again
##   SAVE    F5 and F9 while he rides her: he is on her still, she is still Tessa's
##   TIE     down with the key, the rail's words, the key: she is home
##   BAGS    Bramble and her saddlebags off the stable's card; behind the saddle the key opens them; a thing in, a thing out
##   HOLLOW  the post is read with the key; the clerk is found and writes a licence in talk; the hunt is on the key till a deer
##           falls, and no charge stands
##   COST    what the three extra horses cost a frame (microseconds, with them and without)
##   PLANTED with the horses' provider pulled out of the key's list Crumb has no words: the check above would fail
## Run: godot --headless --path game --script res://scenes/valley/we/tests/test_we_horse_keys.gd

const LJ := preload("res://tests/life/life_journey.gd")
const HID := "own_caravaner"
const MOVES: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"sprint"]

var _passed := 0
var _failed := 0
var v: LivingValley = null
var slot := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail := "") -> bool:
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


func _key(action: StringName) -> void:
	root.push_input(LJ.action_event(action, true))
	await _frames(1)
	root.push_input(LJ.action_event(action, false))
	await _frames(3)


func _card(id: String) -> bool:
	var ok := LJ.press_card(v, id)
	await _frames(4)
	return ok


func _talk(id: String) -> bool:
	for b: Button in ValleyTalk.of(v).panel.choice_buttons():
		if String(b.get_meta(&"choice_id", "")) == id and not b.disabled:
			b.pressed.emit()
			await _frames(4)
			return true
	return false


func _words() -> String:
	return v.hud.prompt_text()


func _vm() -> ValleyMounts:
	return ValleyMounts.of(v)


func _law() -> ValleyLaw:
	return ValleyLaw.of(v.session)


func _me() -> Vector3:
	return v.player_actor.global_position


## Walks to stand by the horse, `along` her length from her middle, looking at her.
func _walk_beside(hid: String, along := 0.2) -> void:
	var hb := _vm().body(slot, hid)
	var f := hb.forward()
	var r := Vector3(f.z, 0.0, -f.x)
	var side := 1.0 if (_me() - hb.global_position).dot(r) >= 0.0 else -1.0
	await LJ.walk_to(self, v, hb.global_position + f * along + r * 1.2 * side, 0.0)
	LJ.face(v, hb.global_position + f * along)
	await _frames(6)


func _let_go() -> void:
	for a: StringName in MOVES:
		Input.action_release(a)


## Rides to `to` with the move keys as a rider does: the key that lies nearest the way he wants to go by his own view, and round
## to the side first when it lies behind her. True when she came within `near`.
## The way a rider with eyes takes toward `want`: straight on, or round what stands before her, keeping to the side he chose.
var _side := 1.0
var _trail: Array[Vector3] = []          # where he rode, a point every two metres

func _round(hb: HorseBody, want: Vector3) -> Vector3:
	if hb._blocked_along(want, 2.5) == &"":
		return want
	for off: float in [0.5, 1.0, 1.6, 2.2, -0.5, -1.0, -1.6, -2.2]:
		var c := want.rotated(Vector3.UP, off * _side)
		if hb._blocked_along(c, 2.5) == &"":
			_side *= signf(off)
			return c
	return want


func _ride(to: Vector3, near: float, seconds := 60.0) -> bool:
	var hb := _vm().body(slot, String(_vm().riding.get(slot, "")))
	for i in int(seconds * 60.0):
		if _trail.is_empty() or _trail.back().distance_to(hb.global_position) > 2.0:
			_trail.append(hb.global_position)
		var want := Vector3(to.x - hb.global_position.x, 0.0, to.z - hb.global_position.z)
		if want.length() <= near:
			_let_go()
			await _frames(60)
			return true
		want = _round(hb, want.normalized())
		var err := wrapf(atan2(want.x, want.z) - hb.heading, -PI, PI)
		if absf(err) > 1.9:
			want = hb.forward().rotated(Vector3.UP, 1.4 * signf(err))
		var yaw := v.player_ctrl.cam_yaw
		var right := Vector3(cos(yaw), 0.0, -sin(yaw))
		var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var x := want.dot(right)
		var z := want.dot(fwd)
		for k: Array in [[&"move_right", x], [&"move_left", -x], [&"move_forward", z], [&"move_back", -z]]:
			if float(k[1]) > 0.38:
				Input.action_press(k[0])
			else:
				Input.action_release(k[0])
		await physics_frame
	_let_go()
	var ways: Array = []
	for k in 16:
		ways.append(hb._blocked_along(Vector3.FORWARD.rotated(Vector3.UP, TAU * k / 16.0), 2.5))
	print("    she stands at %s, wanted %s, refused %s, round her %s" % [hb.global_position, to, hb.refusals, ways])
	return false


func _hour() -> int:
	return ValleyHorseDealings._minute(v) / 60


## The wait key and its card, an hour at a time, until `test` holds (at most `most` hours).
func _wait_until(test: Callable, most := 26) -> bool:
	for _i in most:
		if bool(test.call()):
			return true
		await _key(&"rest_wait")
		if not await _card("wait_hour"):
			print("    no wait: %s" % ValleyRest.of(v).last_line)
			return false
		await _frames(10)
	return bool(test.call())


func _run() -> void:
	var j := await LJ.begin(self, "we_keys", "old_empire", 11)
	v = j.get("v") as LivingValley
	if not _ok("TAKE", "New Journey begins in the valley", bool(j["ok"]), String(j.get("error", ""))):
		quit(1)
		return
	slot = v.local_slot
	await _frames(30)
	print("    he starts at %s, %02d o'clock, purse %d" % [_me(), _hour(), _law().purse(slot)])
	_law().pay(slot, 400 - _law().purse(slot))           # SETUP: the one thing done for him
	await _take_ride_tie()
	await _bags()
	await _hollow()
	await _cost()
	_let_go()
	await LJ.finish(self, j)
	await _frames(4)
	var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok("ORPHANS", "no orphan nodes", orphans == 0, str(orphans))
	print("SUMMARY %d/%d" % [_passed, _passed + _failed])
	quit(_failed)


func _take_ride_tie() -> void:
	await _walk_beside(HID)
	_ok("TAKE", "beside Crumb the key's words say whose she is", _words().contains("Crumb") and _words().contains("Tessa"), _words())
	var vl := ValleyLife.of(v)
	var p: Object = vl.provider("horses")
	var had := (vl.get(&"_order") as Array).find("horses")
	(vl.get(&"_order") as Array).erase("horses")
	vl.call(&"_rebuild_provider_lists")      # the key asks the lists made from it
	await _frames(40)                        # as long as for her coming back: the words are asked a piece a frame, and four were not always the whole of it
	_ok("PLANTED", "pulled out of the key's list, she has no words", not _words().contains("Crumb"), _words())
	(vl.get(&"_order") as Array).insert(had, "horses")
	vl.call(&"_rebuild_provider_lists")      # the key asks the lists made from it
	await _frames(40)
	_ok("PLANTED", "and has them again when it is back", vl.provider("horses") == p and _words().contains("Crumb"), _words())
	await _key(&"interact")
	_ok("TAKE", "the key opens her card", LJ.card_ids(v).has("ride"), str(LJ.card_ids(v)))
	await _card("ride")
	if not _ok("TAKE", "its button puts him on her back", String(_vm().riding.get(slot, "")) == HID):
		return
	await _frames(80)
	var home: Vector3 = _vm().rails[HID]["stand"]
	# Away: the open ground on the town's side of her.
	var to_town := (Vector3(home.x * 0.45, 0.0, home.z * 0.45) - home).normalized()
	var hb0 := _vm().body(slot, HID)
	var out := home + to_town * 22.0
	for k in 16:                                    # the first open way, the town's side first: each world's ground turns the yard its own way
		var d := to_town.rotated(Vector3.UP, float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0) * TAU / 16.0)
		var clear := true
		for step in 34:
			var q := home + d * (0.75 * float(step))
			q.y = hb0.terrain.ground_y(q.x, q.z)
			if is_finite(hb0.terrain.water_y(q)) or hb0._blocked_along(d, 1.0, q) != &"":
				clear = false
				break
		if clear:
			out = home + d * 22.0
			break
	_ok("RIDE", "the move keys take her out from the rail", await _ride(out, 3.0), "%.1f m from home" % _vm().body(slot, HID).global_position.distance_to(home))
	await _key(&"quick_save")
	await _frames(30)
	var at := _vm().body(slot, HID).global_position
	Input.action_press(&"move_left")
	await _frames(90)
	_let_go()
	var moved := _vm().body(slot, HID).global_position.distance_to(at)
	await _key(&"quick_load")
	await _frames(60)
	_ok("SAVE", "F5, a few steps on, F9: he sits on her where he saved", moved > 0.8 and String(_vm().riding.get(slot, "")) == HID
		and _vm().body(slot, HID).global_position.distance_to(at) < 1.5, "moved %.1f, now %.2f off, riding %s" % [moved, _vm().body(slot, HID).global_position.distance_to(at), _vm().riding])
	_ok("SAVE", "and she is still not his", not _vm().owns_horse(slot) and String(HorseBook.of(v.session).other(slot, HID)["st"]) == "taken")
	home = _vm().rails[HID]["stand"]
	var way := _trail.duplicate()            # home by the way he came
	way.reverse()
	for past: Vector3 in way:
		if _vm().body(slot, HID).global_position.distance_to(home) > 6.0:
			await _ride(past, 1.6, 12.0)
	var back := await _ride(home, 6.0)
	_ok("TIE", "the move keys bring her home", back)
	await _key(&"interact")
	_ok("TIE", "the key sets him down", not _vm().is_mounted(slot), str(_vm().riding))
	await _frames(80)
	var rail: Vector3 = _vm().rails[HID]["pos"]
	var use: Vector3 = _vm().rails[HID]["use"]
	await LJ.walk_to(self, v, use, 0.0)
	LJ.face(v, rail)
	await _frames(6)
	_ok("TIE", "at the rail the words offer to tie her up", _words().contains("Tie") and _words().contains("Crumb"), _words())
	await _key(&"interact")
	_ok("TIE", "and the key does it: home, nothing against him", String(HorseBook.of(v.session).other(slot, HID)["st"]) == "home"
		and _vm().body(slot, HID).global_position.distance_to(home) < 0.3 and _law().open_charges(slot).is_empty(), str(_law().open_charges(slot)))


func _bags() -> void:
	_ok("BAGS", "Maud is about", await _wait_until(func() -> bool: return _vm().master_awake()), "%d" % _hour())
	await LJ.walk_to(self, v, _vm().stable_anchor(), 0.6)
	await _frames(6)
	_ok("BAGS", "at the stable's rail the words are the stable's", _words().contains("Stable"), _words())
	await _key(&"interact")
	await _card("buy")
	_ok("BAGS", "Bramble is his off the card", _vm().owns_horse(slot), str(LJ.card_ids(v)))
	await _card("horse_bags:bramble")
	_ok("BAGS", "and a pair of saddlebags", HorseBook.of(v.session).has_bags(slot, "bramble"), "purse %d" % _law().purse(slot))
	await _card("saddle")
	await _frames(20)
	await _walk_beside("bramble", -0.9)
	_ok("BAGS", "behind the saddle the words are the bags'", _words().contains("saddlebags"), _words())
	await _key(&"interact")
	var put := ""
	for id: String in LJ.card_ids(v):
		if put == "" and id.begins_with("put"):
			put = id
	var led := _law().ledger(slot)
	var cid := HorseBook.bag_id("bramble")
	var n0 := led.list_away(slot, cid).size() + led.goods_rows(slot, cid).size()
	await _card(put)
	_ok("BAGS", "a thing goes in", put != "" and led.list_away(slot, cid).size() + led.goods_rows(slot, cid).size() == n0 + 1, put)
	var take := ""
	for id2: String in LJ.card_ids(v):
		if id2.begins_with("take"):
			take = id2
	await _card(take)
	_ok("BAGS", "and comes out again", take != "" and led.list_away(slot, cid).size() + led.goods_rows(slot, cid).size() == n0, take)
	await _card("leave")
	_ok("BAGS", "buckled up, the card is gone", LJ.card_ids(v).is_empty())


func _clerk() -> ValleyResidents.Agent:
	return ValleyHorseDealings._residents(v).agent("rowan_ash")


func _hollow() -> void:
	var hl := ValleyHuntingLaw.of(v)
	# The clerk first: he is out and about by day.
	var out := func() -> bool: return _clerk().phase == ValleyResidents.PH_AT and _hour() >= 8 and _hour() < 20
	await _wait_until(out)
	var spoke := false
	for i in 8:
		var a := _clerk()
		await LJ.walk_to(self, v, a.pos + Vector3(sin(a.yaw + float(i) * 0.8), 0.0, cos(a.yaw + float(i) * 0.8)) * 1.3, 0.0)
		LJ.face(v, a.pos)
		await _frames(4)
		if _words().contains("Rowan"):
			await _key(&"interact")
			spoke = ValleyTalk.of(v).is_open()
			break
		print("    at the clerk (%s, %s): %s" % [a.activity, a.phase, _words()])
	_ok("HOLLOW", "the clerk is found and answers the key", spoke, "%d o'clock, %s" % [_hour(), _clerk().activity])
	await _talk("hunt:licence")
	_ok("HOLLOW", "he writes a licence for the asking and the fee", hl.licence_days(v, slot) > 0, "%d days, purse %d" % [hl.licence_days(v, slot), _law().purse(slot)])
	await _talk("farewell")
	await _frames(150)
	if ValleyTalk.of(v).is_open():
		await _key(&"ui_cancel")
	_ok("HOLLOW", "the talk is over", not ValleyTalk.of(v).is_open())
	var post := hl.post_at(v, "stag_hollow")
	await LJ.walk_to(self, v, post, 1.4)
	await _frames(6)
	_ok("HOLLOW", "the post at Stag Hollow has words", _words().contains("Read the post"), _words())
	await _key(&"interact")
	_ok("HOLLOW", "and can be read", LJ.card_ids(v).size() == 1 and bool(v.hud_orchestrator.interaction_card.get(&"visible")))
	await _card("leave")
	await LJ.walk_to(self, v, hl._ground_pos(v, "stag_hollow"), 0.0)
	await _frames(6)
	_ok("HOLLOW", "in the hollow the key reads the tracks, and says the licence covers it", _words().contains("tracks") and _words().contains("licence"), _words())
	var n0 := (v.session.deeds.log as Array).size()
	var h := WildHunt.of(v)
	var hunt := ValleyLand.of(v).hunt
	await _wait_until(func() -> bool: return not h.members(hunt.herds(), "stag_hollow").is_empty())
	var ms := h.members(hunt.herds(), "stag_hollow")
	if not ms.is_empty():
		hunt._fall(ms[0])                              # HARNESS: the shot itself is test_wild_hunt_journey's
		h.tick(v, 10.0)
	var got := bool(hl.last_kill.get("licensed", false))
	_ok("HOLLOW", "a deer falls to him, and it is no deed", got and (v.session.deeds.log as Array).size() == n0 and _law().open_charges(slot).is_empty(), "%d pieces, deeds %d -> %d" % [hl._game_count(v, slot), n0, (v.session.deeds.log as Array).size()])


## The middle of many frames: microseconds from a tick's start to the end of its process frame.
func _frame_us(n: int) -> int:
	var t: Array[int] = []
	for _i in n:
		await physics_frame
		var a := Time.get_ticks_usec()
		await process_frame
		t.append(Time.get_ticks_usec() - a)
	t.sort()
	return t[n / 2]


func _cost() -> void:
	var vm := _vm()
	await LJ.walk_to(self, v, vm.rails["own_knight"]["use"], 1.0)
	var with_us: Array[int] = []
	var without: Array[int] = []
	for _r in 5:
		for on: bool in [true, false]:
			for hid: String in vm.rails:
				vm.show_horse(vm.body(slot, hid), on)
			await _frames(10)
			(with_us if on else without).append(await _frame_us(120))
	for hid2: String in vm.rails:
		vm.show_horse(vm.body(slot, hid2), true)
	with_us.sort()
	without.sort()
	# Each one's own work, called by hand: her tick and pose (bodies that are drawn pose themselves; headless ones do not, so one is
	# made with her visuals on), and the provider's look, twice a second.
	var phys := 0
	for hid3: String in vm.rails:
		var hb := vm.body(slot, hid3)
		var t0 := Time.get_ticks_usec()
		for _i in 200:
			hb._physics_process(1.0 / 60.0)
		phys += Time.get_ticks_usec() - t0
	var drawn := HorseBody.new()
	vm.add_child(drawn)
	drawn.setup("own_knight", vm.terrain, true)
	drawn.set_physics_process(false)
	drawn.place(_me() + Vector3(2.0, 0.0, 0.0), 0.0)
	await _frames(4)
	var t1 := Time.get_ticks_usec()
	for _i in 200:
		drawn._physics_process(1.0 / 60.0)
	var pose := Time.get_ticks_usec() - t1
	drawn.queue_free()
	var hd := ValleyHorseDealings.of(v)
	var t2 := Time.get_ticks_usec()
	for _i in 50:
		hd.on_valley_tick(v, ValleyHorseDealings.TICK_S)
	var look := Time.get_ticks_usec() - t2
	var t3 := Time.get_ticks_usec()
	for _i in 50:
		hd.interact_candidates(v, _me(), Vector3.FORWARD)
	var cand := Time.get_ticks_usec() - t3
	print("COST frame (tick start to process end), middle of five rounds: with %d us, without %d us; rounds with %s without %s" % [with_us[2], without[2], with_us, without])
	print("COST the three horses' own tick together %.1f us; one drawn and posed near him %.1f us; the provider's look (twice a second) %.1f us; its part of the key's list %.1f us" % [phys / 200.0, pose / 200.0, look / 50.0, cand / 50.0])
	_ok("COST", "the three horses' ticks together stay under 150 us, one posed near him under 1 ms", phys / 200.0 < 150.0 and pose / 200.0 < 1000.0)
