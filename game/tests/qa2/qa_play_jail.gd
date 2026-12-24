extends SceneTree
## QA play 2, round 3 (AUDIT_2), the CHAOS-MAKER, second pass on cloud-z-all 8ad22a4b (X fix-crime merged): after
## the deeds the player STANDS and waits for the watch (up to 4 real minutes, as test_fix_crime CR4 does), then
## Resist, wait again, Pay; the Flagon; the assize; a night; a second theft and Pay. Helpers as chaos3. New Journey -> "The Open World" by button clicks; then keys (W held + camera turned, E, Esc, U) and card
## clicks: a loan never repaid; a theft; the granary set alight (charged?); the Crime screen (U) against the law's
## own record after each deed; the arrest at the Flagon: Resist (what does it cost?), then Pay (does the warrant
## clear?); the assize (plead guilty: does the fine clear the warrant?); the fence by night; a second theft and the
## lock-up; nights until the loan's term is past (default: who collects? what does U say?); last, the bandits' camp.
## Reading ValleyLaw and the session's player state is not a player act (logged as the law's record).
##   godot --headless --path game --script res://tests/qa2/qa_play_chaos4.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var samples: Array = []
var law_log: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _law(label: String) -> Dictionary:
	var lw := ValleyLaw.of(p.v.session)
	var slot := p.v.local_slot
	var ps: Dictionary = p.v.session.surfaces.player_state(slot)
	var r := {"label": label, "t": p.clock(), "purse": p.purse(), "hp": p.state().hp,
		"law_bounty": lw.bounty(slot) if lw != null else -1,
		"charges": str(lw.open_charges(slot).map(func(c: Dictionary) -> String: return "%s(%d)" % [String(c.get("kind", "")), int(c.get("bounty", 0))])) if lw != null else "",
		"serving": lw.serving(slot) if lw != null else false, "stolen": lw.stolen_goods(slot).size() if lw != null else -1,
		"session_wanted": bool(ps.get("wanted", false)), "session_bounty": int(ps.get("bounty", 0)),
		"fines": str(ps.get("fines", [])).left(240)}
	law_log.append(r)
	print("[jail] LAW " + JSON.stringify(r))
	return r


## The Crime screen (U) as the player reads it: the first lines.
func _crime_screen(label: String) -> String:
	var vis := await p.open_panel(&"open_crime")
	var s := " / ".join(vis.slice(0, 12)).left(400)
	p.log_row("Crime screen (U)", "", label, s)
	return s


## E where the HUD says "Rest at the Tavern": a room, or the watch's arrest card (answered with the first of `answer`).
func _flagon(answer: Array, label: String) -> Dictionary:
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var said := ""
	for dist: float in [2.0, 2.6, 1.5, 3.0, 1.0]:
		await p.run_to(door + od * dist, 0.0)
		LJ.face(p.v, door + od * (dist + 4.0))
		await p.frames(3)
		said = p.hud_prompt()
		if said.containsn("Rest at the Tavern"):
			break
	var t0 := p.tick()
	var b0 := p.state()
	var l0 := _law(label + ": before E")
	await p.press(&"interact")
	await p.frames(6)
	var c := p.read_card()
	var rq := ValleyRest.of(p.v)
	if rq != null and rq.card_open():
		# N fix-time: the Flagon asks first. Logged, then answered (wait until dusk by day, then sleep).
		p.log_row(label, said, "E", "the inn asks: card '%s'" % String(c.get("title", "")), {"card": c})
		await LJ.answer_inn(self, p.v)
		await p.frames(6)
		c = p.read_card()
	var out := {"said": said, "card": String(c.get("title", "")), "slept": 0, "clicked": ""}
	if not c.is_empty():
		p.log_row(label, said, "E", "card '%s'" % String(c.title), {"card": c})
		var id := await p.click_choice(answer)
		out["clicked"] = id
		var c2 := p.read_card()
		p.log_row(label, "", "click " + id, "%s; modal '%s'" % [p.delta(b0, p.state()), p.modal_state()], {"card": c2})
		await p.frames(30)
		_law(label + ": after " + id)
	else:
		out["slept"] = p.tick() - t0
		p.log_row(label, said, "E (rest)", "slept %d min; %s; modal '%s'" % [p.tick() - t0, p.delta(b0, p.state()), p.modal_state()])
	await p.close_all()
	return out


## Stands still up to `sec` real seconds (in reach of nothing) until the watch's arrest card opens. {} or the card.
func _wait_arrest(sec: float, label: String) -> Dictionary:
	var t0 := Time.get_ticks_msec()
	var m0 := p.tick()
	while Time.get_ticks_msec() - t0 < int(sec * 1000.0):
		await p.frames(10)
		if p.card_open():
			var c := p.read_card()
			if (c.get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x.id).begins_with("arrest:")):
				p.log_row(label, "", "(stood %.0f s real, %d in-game min)" % [(Time.get_ticks_msec() - t0) / 1000.0, p.tick() - m0], "the watch: card '%s'" % String(c.title), {"card": c})
				return c
	p.log_row(label, p.hud_prompt(), "stood %.0f s real (%d in-game min)" % [sec, p.tick() - m0], "nobody came; modal '%s'" % p.modal_state())
	return {}


func _answer(c: Dictionary, id: String, label: String) -> void:
	if c.is_empty():
		return
	var b0 := p.state()
	var got := await p.click_choice([id])
	await p.frames(20)
	p.log_row(label, "", "click " + got, "%s; modal '%s'" % [p.delta(b0, p.state()), p.modal_state()], {"card": p.read_card()})
	await p.close_all()
	_law(label)
	await _crime_screen(label)


func _run() -> void:
	p = QP.new(self, "jail")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	_law("arrival")
	await p.visit(["deeds:stall:"], [["steal"]], "steal at a stall")
	_law("after theft")
	await p.visit(["deeds:granary"], [["burn"]], "set the granary alight")
	_law("after arson")
	await _crime_screen("after arson")
	var c1 := await _wait_arrest(240.0, "wait for the watch #1")
	_law("after waiting #1")
	# Go quietly: how long, where, what is left on the sheet, does the town remember, does a save hold it.
	var b0 := p.state()
	var t0 := p.tick()
	var got := await p.click_choice(["arrest:jail"])
	for k in 10:
		await p.frames(60)
		var c := p.read_card()
		print("[jail] %d s after '%s': %s, +%d min, at %s, HUD '%s', card '%s' %s" % [k, got, p.clock(), p.tick() - t0, str(p.v.player_actor.global_position), p.hud_prompt(), str(c.get("title", "")), str((c.get("choices", []) as Array).map(func(x: Dictionary) -> String: return "%s=%s" % [x.id, x.text]))])
	_law("in the cells")
	print("[jail] changed: %s" % p.delta(b0, p.state()))
	var bed := await p.click_choice(["serve", "wait", "sleep", "sit"])
	await p.frames(60)
	print("[jail] then '%s': %s +%d min at %s" % [bed, p.clock(), p.tick() - t0, str(p.v.player_actor.global_position)])
	await p.close_all()
	var from := p.v.player_actor.global_position
	Input.action_press(&"move_forward")
	await p.frames(240)
	Input.action_release(&"move_forward")
	print("[jail] W for 4 s moved %.1f m; HUD '%s'" % [from.distance_to(p.v.player_actor.global_position), p.hud_prompt()])
	await p.press(&"quick_save")
	await p.frames(30)
	await p.press(&"quick_load")
	await p.frames(90)
	_law("after F5, F9")
	print("[jail] after the load at %s, HUD '%s'" % [str(p.v.player_actor.global_position), p.hud_prompt()])
	var later := await _wait_arrest(15.0, "does the watch come again?")
	_law("a minute later, card %s" % str(not later.is_empty()))
	await _crime_screen("afterwards")
	# The way out: E calls the guard; an hour first, then the whole sentence.
	for ask: Array in [["wait_hour"], ["wait_out"]]:
		var t1 := p.tick()
		await p.press(&"interact")
		await p.frames(20)
		var g := p.read_card()
		print("[jail] GUARD card %s" % JSON.stringify(g).left(900))
		var said := await p.click_choice(ask)
		await p.frames(90)
		await p.close_all()
		_law("guard: " + said)
		print("[jail] guard '%s': +%d min, now %s, at %s, HUD '%s'" % [said, p.tick() - t1, p.clock(), str(p.v.player_actor.global_position), p.hud_prompt()])
	from = p.v.player_actor.global_position
	Input.action_press(&"move_forward")
	await p.frames(240)
	Input.action_release(&"move_forward")
	print("[jail] let out: W for 4 s moved %.1f m" % from.distance_to(p.v.player_actor.global_position))
	print("[jail] notices %s" % str(p.toasts.slice(-14)) if p.get(&"toasts") != null else "")
	quit(0)
