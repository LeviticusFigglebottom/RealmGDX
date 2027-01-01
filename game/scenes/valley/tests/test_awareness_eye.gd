extends SceneTree
## The awareness eye on the HUD (docs/GAPS.md G-28), from New Journey, by keys and pad:
##   AE1  the eye keeps the witness rule's word: over many rolls of CrimeWitness as often somebody sees the deed as it says
##   AE2  upright and doing nothing wrong there is no eye; the crouch key brings it, letting go puts it away; so does the pad
##   AE3  in the market it names somebody, and its number is the crime path's own at that moment; far from everybody it says nobody
##   AE4  the lid alone tells the readings apart (no colour): shut, slit, half, wide, wide with strokes
##   AE5  it steps aside for the pause menu
##   AE6  a kept stall's card brings it, the keeper left out; after the theft it says who saw it (the deed's own
##        witnesses), and goes when it is no longer news
##   AE7  outlaws: out of their reach it says they have not noticed him; the moment they do it says so
##   AE8  it lies in its own place at the smallest and the largest text, over nothing else
##   AE9  PLANTED FAULTS: an eye that says somebody sees him when nobody does, and one that forgets the back of a head
##   godot --headless --path game --script res://scenes/valley/tests/test_awareness_eye.gd   (exit = failures)

const QPL := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const Witness := preload("res://people/crime_witness.gd")
const Layout := preload("res://ui/kit/hud_layout.gd")
const Metrics := preload("res://ui/kit/ui_metrics.gd")

var _p := 0
var _f := 0
var q: RefCounted
var v: LivingValley


class Store extends RefCounted:
	var seed := 77
	var tick := 0
	var events := {}                       # no deed yet at this tick (CrimeWitness.deeds_this_tick)
	func knob(_k: String, d: Variant) -> Variant:
		return d
	func first_name(id: int) -> String:
		return "P%d" % id


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String, detail := "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])
	_p += int(ok)
	_f += int(not ok)


func _eye() -> AwarenessEye:
	return v.hud.awareness_eye


func _hold(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func _pad(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = down
	e.pressure = 1.0 if down else 0.0
	Input.parse_input_event(e)


## Waits on a state, not on a clock.
func _until(what: Callable, frames := 600) -> bool:
	for _i in frames:
		if bool(what.call()):
			return true
		await process_frame
	return false


## The crime path's own chance that somebody sees a deed of the player's here and now, reckoned apart from Awareness.
func _rule_pm(victim := 0) -> int:
	var dp := v.deeds_presenter
	var st: Object = v.session.deeds.store
	var mode := String(st.call(&"knob", "player.crime_witnesses", "realistic"))
	var miss := 1.0
	for o: Dictionary in dp.observers():
		if int(o.id) != victim and int(o.id) != v.session.deeds.person_of(0):
			miss *= 1.0 - Witness.notice_pm(o, v.player_actor.global_position, dp._los, mode) / 1000.0
	return roundi((1.0 - miss) * 1000.0)


## How far off the rolls of the witness rule the eye's number is (share of 4000 minutes).
func _word_kept(obs: Array, pm: int) -> float:
	var st := Store.new()
	var seen := 0
	for t in 4000:
		st.tick = t
		seen += int(not Witness.witnesses(st, 1, 2, Vector3.ZERO, obs, Callable()).is_empty())
	return absf(seen / 4000.0 - pm / 1000.0)


## The eye says what the rule says, now.
func _honest() -> bool:
	return _eye().on and absi(int(ValleyAwareness.of(v).reading.get("pm", -1)) - _rule_pm()) <= 60 and _eye().level == Awareness.level_of(_rule_pm())


func _run() -> void:
	var back := Vector3(0.0, 0.0, -1.0)
	var obs: Array = [{"id": 1, "pos": Vector3(0, 0, 1), "facing": back}, {"id": 2, "pos": Vector3(0, 0, 1), "facing": back},
		{"id": 3, "pos": Vector3(0.0, 0.0, 14.0), "facing": back}, {"id": 4, "pos": Vector3(0.0, 0.0, 16.0), "facing": back},
		{"id": 5, "pos": Vector3(0.0, 0.0, 8.0), "facing": -back}, {"id": 6, "pos": Vector3(0.0, 0.0, 2.0), "facing": back, "awake": false}]
	var st := Store.new()
	var seen := Awareness.people(st, 1, 2, Vector3.ZERO, obs, Callable())
	_ok("AE1", _word_kept(obs, int(seen.pm)) < 0.03 and seen.who == [3, 4], "as often as it says, somebody sees it; doer, victim, sleeper and a turned back are no eyes", "%d per mille, %s" % [int(seen.pm), str(seen.who)])
	var forgot := obs.duplicate(true)
	forgot[4].facing = back
	_ok("AE9", _word_kept(obs, int(Awareness.people(st, 1, 2, Vector3.ZERO, forgot, Callable()).pm)) > 0.03, "PLANTED: an eye that forgets the turned back breaks its word")

	root.size = Vector2i(1600, 900)
	q = QPL.new(self, "awareness_eye")
	if not await q.boot():
		_ok("boot", false, "New Journey")
		quit(1)
		return
	v = q.v
	await q.close_all()
	var law := ValleyLaw.of(v.session)
	_ok("AE2", not _eye().on and not _eye().visible, "upright there is no eye")
	# among people: the market by day
	var spot := Vector3.INF
	for _i in 40:
		for o: Dictionary in v._deeds_presenter().observers():
			var at := (o.pos as Vector3) + (o.facing as Vector3) * 6.0
			if v.world.is_walkable(at):
				spot = at
				break
		if spot != Vector3.INF:
			break
		await q.frames(30)
	await q.teleport(spot)
	_hold(KEY_C, true)
	var came := await _until(func() -> bool: return _eye().visible and _eye().level > 0)
	_ok("AE2", came and v.player_actor.crouched, "crouched by the key: the eye is there", _eye().words())
	var honest := await _until(_honest, 120)
	var who := String(ValleyAwareness.of(v).reading.get("line", ""))
	_ok("AE3", honest and who != "" and not who.begins_with("Nobody"), "it says what the crime path would say here", "%d per mille, '%s', law %s" % [_rule_pm(), who, law != null])
	var lied := {"level": 0, "pm": 0, "line": "Nobody sees you", "over_card": false}
	ValleyAwareness.of(v).reading = lied
	_eye().show_row(lied)
	_ok("AE9", not _honest(), "PLANTED: an eye that says nobody while they look is caught")
	await _until(_honest, 120)
	await q.key("ESC")
	_ok("AE5", v.pause_menu.visible and not _eye().visible, "the pause menu puts it aside")
	await q.key("ESC")
	_hold(KEY_C, false)
	_ok("AE2", await _until(func() -> bool: return not _eye().on and not _eye().visible), "the key let go: gone")
	_pad(JOY_BUTTON_DPAD_DOWN, true)
	_ok("AE2", await _until(func() -> bool: return _eye().visible and v.player_actor.crouched), "the pad's crouch brings it too", _eye().words())
	# the layout, at both ends of the text's size, with the longest words
	var bad: Array = []
	await _until(func() -> bool: return not v.hud._status_toast_panel.visible, 2400)      # its own place is that of a HUD at rest
	for ts: float in [0.85, 1.75]:
		v.hud.set_text_scale(ts)
		_eye().show_row({"level": 4, "pm": 1000, "line": "Bartholomew and 12 more saw what you did, but not your face"})
		await q.frames(1)
		var r := _eye().get_global_rect()
		var reg := Layout.region(Layout.AWARENESS, Metrics.canvas_size(root))
		if not reg.grow(1.5).encloses(r):
			bad.append("%.2f: %s in %s, a notice stands: %s '%s'" % [ts, str(r), str(reg), v.hud._status_toast_panel.visible, v.hud._status_toast_lbl.text])
		for s: String in Layout.audit_canvas(v.hud).pairs:
			if s.contains("awareness"):
				bad.append(s)
	v.hud.set_text_scale(1.75)
	v.hud.show_toast("Somebody by the well calls across the green for more buckets\nand nobody has any")
	await q.frames(3)
	for s: String in Layout.audit_canvas(v.hud).pairs:
		if s.contains("awareness"):
			bad.append("over two lines: " + s)
	v.hud.set_text_scale(1.0)
	_ok("AE8", bad.is_empty(), "in its own place at the smallest and largest text", str(bad))
	_pad(JOY_BUTTON_DPAD_DOWN, false)
	await _until(func() -> bool: return not _eye().on)

	var lids := {}
	for lv in 5:
		_eye().level = lv
		lids["%.2f/%s" % [_eye().openness(), lv >= 4]] = true
	_ok("AE4", lids.size() == 5, "five lids, five readings", str(lids.keys()))

	# a kept stall
	await _theft()
	await _foes()
	_ok("ERR", q.trap.lines.is_empty(), "no script error", str(q.trap.lines.slice(0, 3)))
	await q.finish()
	print("AWARENESS EYE: %d passed, %d failed" % [_p, _f])
	quit(_f)


func _theft() -> void:
	var dp := v._deeds_presenter()
	var st: Object = v.session.deeds.store
	var keeper := 0
	for _i in 200:
		var places: Object = v.ai_director.residents.get(&"places")
		for i in int(places.call(&"anchor_count", "market", "stall_front")):
			var front := dp.stall_front_at(i, v.player_actor.global_position.y)
			keeper = ValleyPeople.stall_keeper_near(st, dp.observers(), front, 2.4)
			if keeper != 0 and int(st.persons[keeper].wealth) >= 4 * 65536:
				await q.teleport(front)
				break
			keeper = 0
		if keeper != 0:
			for o: Dictionary in dp.observers():
				if int(o.id) == keeper:
					q.look_at(o.pos)
			await q.frames(20)
			await q.key("E")
			var w: Variant = v.valley_gear._exchange          # the stall opens its window (1 January); Steal stands in it and asks first
			if v.valley_gear.is_exchange_open() and is_instance_valid(w):
				((w as Node).find_child("Also_steal", true, false) as Button).pressed.emit()
				await q.frames(6)
			if "steal" in q.card_ids():
				break
			await q.close_all()
		await q.frames(30)
	var open: bool = "steal" in q.card_ids()
	var kn := String(st.call(&"first_name", int(dp.wrong_card().get("victim", 0)))) if open else "?"
	# One telling (1 January): the card says who sees him, in the eye's own words, and the eye is silent while it stands.
	var asks := String((v.hud_orchestrator.interaction_card.get(&"_spec") as Dictionary).get("body", "")).get_slice("\n", 0) if open else ""
	await q.frames(10)
	_ok("AE6", open and asks.contains("see") and asks.contains("you") and not asks.contains(kn) and not _eye().visible, "at a kept stall the card says who sees him, the keeper left out, and the eye is silent",
		"'%s' at %s's, eye '%s'" % [asks, kn, _eye().words()])
	if not open:
		return
	await q.press_card("steal")
	await _until(func() -> bool: return _eye().visible and not _eye().over_card)
	var rec: Dictionary = v.session.deeds.log.back()
	var wit: Array = rec.get("witnesses", [])
	var said := _eye().words()
	# One event, one notice (31 December): who saw it stands in the deed's notice, and the eye stands open without repeating it.
	var told := String(dp.last_notice)
	var knows: Array = (wit + [int(rec.get("victim", 0))]).filter(func(p: Variant) -> bool: return int(p) != 0).map(func(p: Variant) -> String: return String(st.call(&"first_name", int(p))))
	_ok("AE6", String(rec.get("kind", "")) == "Theft" and said == "" and (_eye().level == 0 and told.contains("body saw") or not wit.is_empty() and _eye().level == 4) and (wit.is_empty() or knows.any(func(w: String) -> bool: return told.begins_with(w))),
		"after it, the deed's own witnesses, by name in the one notice", "eye '%s' level %d, notice '%s', %s" % [said, _eye().level, told, str(knows)])
	_ok("AE6", await _until(func() -> bool: return not _eye().on, 6000), "and then it goes")


func _foes() -> void:
	await q.close_all()
	var ce := v.combat_encounters
	var foe := {}
	for r: Dictionary in ce.awareness_rows(Vector3.ZERO):
		if not bool(r.knows) and String(r.id).begins_with("bandit"):
			foe = r
			break
	var at := Vector3.INF
	for r2: Dictionary in ce.get_lock_on_candidates():
		if String(r2.id) == String(foe.get("id", "")):
			at = r2.pos
	# stand off them, away from the town, between what they notice and what the eye looks out for
	var out := Vector3(at.x, 0.0, at.z).normalized()
	var stood := false
	for k in 24:
		var p := at + out.rotated(Vector3.UP, TAU * k / 24.0) * 32.0
		var near := INF
		for r3: Dictionary in ce.awareness_rows(p):
			near = minf(near, float(r3.dist) / float(r3.notice_m))
		if v.world.is_walkable(p) and near > 1.15:
			await q.teleport(p)
			stood = true
			break
	_hold(KEY_C, true)
	await _until(func() -> bool: return _eye().visible and _eye().words().contains("noticed") or _eye().words().contains("noticing"))
	var far := _eye().words()
	_ok("AE7", stood and _eye().level in [1, 2, 3] and (far.contains("has not noticed") or far.contains("close to noticing")), "near the outlaws, unseen: it says so", far)
	var told := false
	var early := false
	for _i in 2700:          # crouched he is noticed from 13 m by day, not from 22 (ValleyStealth.share), and he creeps
		q.look_at(at)
		_hold(KEY_W, true)
		await process_frame
		var knows := ce.awareness_rows(v.player_actor.global_position).any(func(r: Dictionary) -> bool: return bool(r.knows))
		if _eye().level == 4 and not knows:
			early = true
		if _eye().level == 4 and knows:
			told = true
			break
	_hold(KEY_W, false)
	_hold(KEY_C, false)
	_ok("AE7", told and not early, "the moment they notice him it says so, not before", _eye().words())
