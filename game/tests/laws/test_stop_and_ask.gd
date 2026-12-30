extends SceneTree
## Cloud U laws, G075 (docs/cloud/u/LAWS.md): the bridge-warden and the realm's collector stop the player, name the law
## they act by and wait for yes or no. Played from New Journey (QA's driver: buttons, stepping walk, keys, card clicks).
##   YES      he comes up to the bridge: the warden is in his way with the question on the card; nothing is taken before
##            the answer; the move key takes him nowhere while he is asked; "Pay": the purse is lighter, once that day
##   NO       the next day: "Refuse": nothing paid, the sum on the roll, the realm's regard lower, told; F5/F9 keeps it
##   OFF      the day after: Esc, and he walks on over the bridge: told that this is a refusal; what is owed has grown.
##            Walking straight at the warden he is stopped by a body
##   BACK     the day after that: Esc, and he turns back: nothing is asked or written; he comes again, is asked again,
##            and pays today's and all that was owed
##   BREATH   a wolf hunts him over the bridge: nobody asks; it gives up, and he has two seconds before he is asked
##            (planted: without the breath he is asked in the same tick)
##   TITHE    the collector crosses the square to him: once he pays (the realm's treasury has it), once he refuses (arrears,
##            unrest, regard), once he walks off without an answer, and is told that is a refusal
##   ONCE     he has pages open while the collector is on his way: the line of his coming is said once a visit, and he
##            waits near (planted: said again after every page)
## Setup that is not a player act is printed as [SETUP]: the purse, the days between.
##   godot --headless --path game --script res://tests/laws/test_stop_and_ask.gd

const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_common.gd")
const SEED := 11
const STEP := 0.12

var _checks := 0
var _fails := 0
var v: LivingValley = null
var p: QP = null
var nearest := INF            # the closest anyone's middle came to the player's while a question stood


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(gate: String, what: String, cond: bool, detail := "") -> bool:
	_checks += 1
	if not cond:
		_fails += 1
	print("%s [%s] %s%s" % ["PASS" if cond else "FAIL", gate, what, ("  (" + detail + ")") if detail != "" else ""])
	return cond


func _frames(n: int) -> void:
	for _i in n:
		await process_frame
		if v != null and not _view().ask.is_empty():
			_watch_room()


func _view() -> RealmArrivalsView:
	return v.get_node(RealmArrivalsView.NODE_NAME) as RealmArrivalsView


func _rc() -> RealmCollectors:
	return RealmCollectors.of(v.session)


func _me() -> Vector2:
	return Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)


func _watch_room() -> void:
	if not p.card_open():
		return
	for w: RealmArrivalsView.Walker in _view().walkers.values():
		nearest = minf(nearest, Vector2(w.pos.x, w.pos.z).distance_to(_me()))


func _asked() -> bool:
	return not _view().ask.is_empty() and p.card_open()


func _spec() -> Dictionary:
	return p.card().get(&"_spec") as Dictionary if p.card_open() else {}


## Waits for whoever asks to have come up to him (a few seconds of his walk).
func _faced() -> float:
	var end := Time.get_ticks_msec() + 8000
	var far := INF
	while Time.get_ticks_msec() < end and not _view().ask.is_empty():
		var w: RealmArrivalsView.Walker = _view().walkers[String(_view().ask.id)]
		far = Vector2(w.pos.x, w.pos.z).distance_to(_me())
		if w.path_i >= w.path.size():
			break
		await _frames(2)
	return far


## The move key held for half a second: how far it took him.
func _push() -> float:
	var at := _me()
	Input.parse_input_event(LJ.action_event(&"move_forward", true))
	Input.action_press(&"move_forward")
	for _i in 30:
		await physics_frame
	Input.action_release(&"move_forward")
	Input.parse_input_event(LJ.action_event(&"move_forward", false))
	await physics_frame
	return _me().distance_to(at)


func _click(id: String) -> bool:
	var ok: bool = p._press_on(p.card(), id)
	await _frames(6)
	return ok


## Walks in short steps toward `to`, as far as it goes or until he is stopped. True when he was stopped.
func _walk(to: Vector2, stop_when_asked := true) -> bool:
	while _me().distance_to(to) > STEP * 1.5:
		if stop_when_asked and _asked():
			return true
		var n := _me() + (to - _me()).normalized() * STEP
		LJ.stand(v, Vector3(n.x, 0.0, n.y), Vector3(to.x, 0.0, to.y))
		await physics_frame
		if not _view().ask.is_empty():
			_watch_room()
	return _asked()


func _standing() -> int:
	var fid := ValleyRankVerbs.of(v.session).home_faction(v.local_slot)
	return int(v.session.progression.faction_ledger.get_faction_rep(v.local_slot, fid).get("standing", 0))


func _pass(minutes: int) -> void:
	await p.close_all()
	ValleyLawLife.pass_minutes(v, minutes)
	await _frames(12)
	print("[SETUP] the clock runs on to %s" % p.clock())


## One half alone: the CI rows (test_stop_and_ask_toll.gd, test_stop_and_ask_tithe.gd) name it; both take longer than a row may.
func _only() -> String:
	return OS.get_environment("U_LAWS_ONLY")


func _run() -> void:
	print("== stopped, and asked ==")
	p = QP.new(self, "u_stop")
	var b: Dictionary = await p.boot("sandbox", SEED)
	v = p.v
	if not _ok("BOOT", "New Journey, \"The Open World\"", bool(b.get("ok", false)) and v != null):
		quit(1)
		return
	v.enable_autosave = false
	await _frames(20)
	var book := RealmLawBook.of(v.session)
	_ok("BOOT", "this realm tolls and tithes by its own book", book.stands("tolls") and book.stands("tithes"))
	ValleyManor.of(v.session).purse_move(0, 200 - p.purse())
	print("[SETUP] the purse holds %d" % p.purse())
	if _only() in ["", "toll"]:
		await _toll(book)
	if _only() in ["", "tithe"]:
		await _tithe(book)
	if _only() in ["", "once"]:
		await _once(false)
		await _once(true)
	_ok("ROOM", "nobody's body went through him while he was asked", nearest > 0.6, "nearest %.2f m" % nearest)
	print("stop_and_ask: %d/%d checks pass" % [_checks - _fails, _checks])
	p.launcher.queue_free()
	await _frames(4)
	quit(1 if _fails > 0 or _checks == 0 else 0)


# ------------------------------------------------------------------ the bridge

func _toll(book: RealmLawBook) -> void:
	var c := ValleyLandscapeBuilder.BRIDGE_CENTER
	var town := c + Vector2(34.0, 0.0)
	var far := c - Vector2(24.0, 0.0)
	var law := String(book.law("tolls").name)
	await p.run_to(Vector3(town.x, 0.0, town.y))
	var c0 := p.purse()
	var due := _rc().toll_due(0)
	if not _ok("YES", "he is stopped at the bridge", await _walk(far), "%s, warden %s" % [_me(), _view().walkers.keys()]):
		return
	_ok("YES", "by the law's name, with a price", String(_spec().body).contains(law) and String(_spec().body).contains("%d copper" % due), String(_spec().body))
	_ok("YES", "nothing is taken before he answers", p.purse() == c0 and _rc().toll_asks(0))
	var off := await _faced()
	var held := await _push()
	_ok("YES", "the warden stands before him", off < 2.2, "%.2f m" % off)
	await _click("pay")
	_ok("YES", "\"Pay\": the toll, and the way is free", p.purse() == c0 - due and _view().ask.is_empty() and not p.card_open(), "%d -> %d" % [c0, p.purse()])
	var free := await _push()
	_ok("YES", "the move key took him nowhere while he was asked, and does now", held < 0.15 and free > 0.3, "%.2f m, then %.2f m" % [held, free])
	_ok("YES", "and not again that day", not await _walk(far) and not await _walk(town) and p.purse() == c0 - due)

	await _pass(1440)
	var s0 := _standing()
	var c1 := p.purse()
	_ok("NO", "the next day he is asked again", await _walk(far))
	await _click("refuse")
	var st := _rc().slot_state(0)
	var said := String((_rc().log.back() as Dictionary).text)
	_ok("NO", "\"Refuse\": nothing paid, the sum on the roll, the realm's regard lower", p.purse() == c1 and int(st.toll_owed) == due and _standing() < s0,
		"owed %d, standing %d -> %d" % [int(st.toll_owed), s0, _standing()])
	_ok("NO", "and he is told, by the law's name", said.contains(law) and said.contains("refuse"), said)
	_ok("NO", "refused, he crosses all the same", not await _walk(far) and _me().distance_to(far) < 1.0)
	await _walk(town)
	await p.quick_save_load()
	v = p.v
	_ok("NO", "F5, F9: it is still owed", int(_rc().slot_state(0).get("toll_owed", 0)) == due and not _rc().toll_asks(0))

	await _pass(1440)
	await _walk(far)
	_ok("OFF", "the third day: today's and what is owed", String(_spec().get("body", "")).contains("%d copper" % (due * 2)), String(_spec().get("body", "")))
	await _faced()
	await p.press(&"ui_cancel")
	await _frames(4)
	_ok("OFF", "Esc puts the card away and the question stands", not p.card_open() and not _view().ask.is_empty())
	# Straight at the warden, by the physics: a body stops him.
	var w: RealmArrivalsView.Walker = _view().walkers["toll_keeper"]
	var to_him := Vector2(w.pos.x, w.pos.z) - _me()
	var hit := v.player_actor.test_move(v.player_actor.global_transform, Vector3(to_him.x, 0.0, to_him.y))
	_ok("OFF", "he cannot walk through the warden", hit, "%.2f m off" % to_him.length())
	var s1 := _standing()
	await _walk(far, false)
	said = String((_rc().log.back() as Dictionary).text)
	_ok("OFF", "he walks on without a word: a refusal, and he is told so", String((_rc().log.back() as Dictionary).kind) == "toll_refused" and said.contains("without an answer") and said.contains(law), said)
	_ok("OFF", "it is all still owed, and the realm minds", int(_rc().slot_state(0).toll_owed) == due * 2 and _standing() < s1, "owed %d, standing %d -> %d" % [int(_rc().slot_state(0).toll_owed), s1, _standing()])

	await _walk(town)
	await _pass(1440)
	var n := _rc().log.size()
	_ok("BACK", "the fourth day he is asked", await _walk(far))
	await _faced()
	await p.press(&"ui_cancel")
	await _frames(4)
	await _walk(town, false)
	_ok("BACK", "he turns back: no crossing, nothing written", _rc().log.size() == n and _rc().toll_asks(0) and _view().ask.is_empty())
	var c2 := p.purse()
	_ok("BACK", "he comes again and is asked again", await _walk(far))
	await _click("pay")
	_ok("BACK", "and pays the lot", p.purse() == c2 - due * 3 and int(_rc().slot_state(0).toll_owed) == 0, "%d -> %d" % [c2, p.purse()])
	await p.run_to(Vector3(town.x, 0.0, town.y))
	await _breath(far, town, true)
	await _breath(far, town, false)


## Hunted on to the bridge; seconds from the foe's giving up to the question. `planted`: as it was, without the breath.
func _breath(far: Vector2, town: Vector2, planted: bool) -> void:
	await _pass(1440)
	RealmArrivalsView.planted_no_breath = planted
	var ce := v.combat_encounters
	var at := v.player_actor.global_position + Vector3(7.0, 0.0, 0.0)
	var rec: Dictionary = ce.spawn_battle_beast("u_breath", String((ce._wolves[0] as Dictionary)["id"]), "u", at, at, "Wolf")
	print("[SETUP] a wolf has seen him")
	var hunted := {"on": true}
	var pin := func() -> void:
		v.player_actor.vitals.hp = v.player_actor.vitals.max_hp
		if hunted.on:
			rec["aggro"] = true
			rec["target_slot"] = 0
	physics_frame.connect(pin)
	var by := ValleyLandscapeBuilder.BRIDGE_CENTER + Vector2(6.0, 0.0)
	var stopped := await _walk(by)
	for _i in 60:
		await physics_frame
	var was := ce.is_player_in_combat(0)
	_ok("BREATH", "hunted, he is asked nothing on the bridge", was and not stopped and not _asked() and _rc().toll_asks(0), "hunted %s, asked %s" % [was, _asked()])
	hunted.on = false
	ce.remove_battle_beast("u_breath")
	while ce.is_player_in_combat(0):
		await physics_frame
	var t := 0
	while _view().ask.is_empty() and t < 600:
		await physics_frame
		t += 1
	physics_frame.disconnect(pin)
	RealmArrivalsView.planted_no_breath = false
	if planted:
		_ok("BREATH", "planted, no breath: he is asked at once", t < 30, "%.2f s" % (t / 60.0))
	else:
		_ok("BREATH", "two seconds of peace, then he is asked", t >= 105 and t < 300, "%.2f s" % (t / 60.0))
	await _frames(4)
	await _click("pay")
	await p.close_all()
	await _walk(town)


# ------------------------------------------------------------------ the tithe

## The next visit's morning, the player in the square; true once the collector has come across and asks.
func _met() -> bool:
	var rc := _rc()
	var day := p.tick() / 1440
	while not rc.is_visit_day(day) or day * 1440 + 545 <= p.tick():
		day += 1
	await p.run_to(Vector3(2.0, 0.0, -9.0))
	await _pass(day * 1440 + 560 - p.tick())
	var end := Time.get_ticks_msec() + 240000
	while Time.get_ticks_msec() < end:
		if _asked() and String(_view().ask.role) == "collector":
			await _faced()
			return true
		if p.card_open() or v._is_any_modal_open():
			await p.close_all()                       # some other matter's card
		await _frames(5)
	return false


func _tithe(book: RealmLawBook) -> void:
	var law := String(book.law("tithes").name)
	if not _ok("TITHE", "the collector comes to him and asks", await _met(), "%s here %s" % [_rc().visit.get("collector", "-"), _rc().collector_here()]):
		return
	_ok("TITHE", "by the law's name", String(_spec().body).contains(law), String(_spec().body))
	var c0 := p.purse()
	var due := int(_rc().assess(0).amount)
	await _click("pay")
	_ok("TITHE", "\"Pay\": the purse is lighter by the due and the treasury has it", p.purse() == c0 - due and due > 0 and String((_rc().log.back() as Dictionary).text).contains("treasury"),
		"%d -> %d; %s" % [c0, p.purse(), String((_rc().log.back() as Dictionary).text)])
	await p.close_all()
	if not _ok("TITHE", "a week on he comes again", await _met()):
		return
	var s0 := _standing()
	c0 = p.purse()
	await _click("refuse")
	var said := String((_rc().log.back() as Dictionary).text)
	_ok("TITHE", "\"Refuse\": arrears, unrest, the realm's regard", p.purse() == c0 and int(_rc().slot_state(0).arrears) > 0 and _standing() < s0 and said.contains("worse of you"), said)
	await p.close_all()
	await _once(true)
	await _once(false)
	if not _ok("TITHE", "and the week after, with the surcharge", await _met()):
		return
	var owed := int(_rc().assess(0).amount)
	await p.press(&"ui_cancel")
	await _frames(4)
	var warned := " ".join(PackedStringArray(p.new_toasts()))
	_ok("TITHE", "Esc: the question stands, and he is told what walking off means", not _view().ask.is_empty() and String(_rc().assess(0).outcome) == "" and warned.contains("it is a refusal"), warned)
	await _walk(_me() + Vector2(0.0, 9.0), false)
	await _frames(4)
	var told: Array = p.new_toasts()
	_ok("TITHE", "he walks off: a refusal, and he is told so", String(_rc().assess(0).outcome) == "refused" and int(_rc().slot_state(0).arrears) == owed
		and " ".join(PackedStringArray(told)).contains("without an answer"), " / ".join(PackedStringArray(told)))


## Three pages while the collector crosses the square: how often he says that he comes. He is sent back to his post and the visit
## forgotten afterwards, so that the next row meets him afresh.
func _once(planted: bool) -> void:
	var rc := _rc()
	var view := _view()
	RealmArrivalsView.planted_says_again = planted
	var line := rc._line("collector_hold").get_slice("}", 1).strip_edges()
	var day := p.tick() / 1440
	while not rc.is_visit_day(day) or day * 1440 + 545 <= p.tick():
		day += 1
	await p.run_to(Vector3(2.0, 0.0, -9.0))
	await _pass(day * 1440 + 560 - p.tick())
	p.new_toasts()
	var said := 0
	var pages := 0
	var nearest_wait := INF
	var end := Time.get_ticks_msec() + 200000
	while Time.get_ticks_msec() < end and view.ask.is_empty():
		var w: RealmArrivalsView.Walker = view.walkers.get("collector:%d" % int(rc.visit.get("day", -1)), null)
		if w != null and w.away and pages < 3 and not v._is_any_modal_open():
			pages += 1
			await p.press(&"open_journal")
			await _frames(90)
			nearest_wait = minf(nearest_wait, Vector2(w.pos.x, w.pos.z).distance_to(_me()))
			await p.close_all()
		await _frames(2)
		said += p.new_toasts().filter(func(x: Variant) -> bool: return String(x).contains(line)).size()
	RealmArrivalsView.planted_says_again = false
	if planted:
		_ok("ONCE", "planted: he says it again after a page", said > 1, "%d times over %d pages" % [said, pages])
	else:
		_ok("ONCE", "three pages, and he says once that he comes; then he asks", said == 1 and pages == 3 and not view.ask.is_empty(), "%d times over %d pages, waited %.1f m off" % [said, pages, nearest_wait])
	await _frames(4)
	await _click("pay")
	await p.close_all()
