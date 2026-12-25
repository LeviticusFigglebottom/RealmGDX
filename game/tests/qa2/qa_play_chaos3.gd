extends SceneTree
## QA play 2, round 3 (AUDIT_2), the CHAOS-MAKER on the repaired tree (X fix-crime NOT merged: item 9 graded as it
## stands). New Journey -> "The Open World" by button clicks; then keys (W held + camera turned, E, Esc, U) and card
## clicks: a loan never repaid; a theft; the granary set alight (charged?); the Crime screen (U) against the law's
## own record after each deed; the arrest at the Flagon: Resist (what does it cost?), then Pay (does the warrant
## clear?); the assize (plead guilty: does the fine clear the warrant?); the fence by night; a second theft and the
## lock-up; nights until the loan's term is past (default: who collects? what does U say?); last, the bandits' camp.
## Reading ValleyLaw and the session's player state is not a player act (logged as the law's record).
##   godot --headless --path game --script res://tests/qa2/qa_play_chaos3.gd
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
	print("[chaos3] LAW " + JSON.stringify(r))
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


func _run() -> void:
	p = QP.new(self, "chaos3")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	p.log_row("arrival", p.hud_prompt(), "(arrive)", "purse %d, who %s" % [p.purse(), String(b.who)])
	samples.append(p.sample("start"))
	await p.survey("arrival")
	_law("arrival")
	await p.visit(["travel:counting_house"], [["bank_loan", "loan"]], "a loan never to be repaid")
	# --- theft
	await p.visit(["deeds:stall"], [["steal"]], "steal at a stall")
	_law("after theft")
	await _crime_screen("after theft")
	# --- arson
	await p.visit(["deeds:granary"], [["burn"]], "set the granary alight")
	await p.frames(60)
	_law("after arson")
	await _crime_screen("after arson")
	await p.idle(15.0)
	_law("15 s after arson")
	await p.visit(["deeds:board"], [], "notice board after the fire")
	# --- the fence after dark
	await p.visit(["law:fence"], [["wait_dark"]], "the alley: wait until dark")
	await p.visit(["law:fence"], [["fence_sell"]], "the fence: sell")
	_law("after the fence")
	samples.append(p.sample("1h"))
	# --- the arrest at the Flagon: Resist, then again Resist, then Pay
	var r1 := await _flagon(["resist"], "Flagon E #1 (resist)")
	await _crime_screen("after resist #1")
	if String(r1.card) == "":
		# no arrest yet: the watch may come in the morning
		pass
	var r2 := await _flagon(["resist"], "Flagon E #2 (resist)")
	var r3 := await _flagon(["pay"], "Flagon E #3 (pay)")
	await _crime_screen("after pay")
	_law("after pay")
	# --- the assize
	await p.visit(["law:court"], [["plead_guilty", "guilty"]], "the assize: plead guilty")
	_law("after the assize")
	await _crime_screen("after the assize")
	await p.quick_save_load()
	# --- a second theft, then go quietly: the lock-up
	await p.visit(["deeds:stall"], [["steal"]], "steal again")
	_law("after theft 2")
	var r4 := await _flagon(["jail", "quiet", "go"], "Flagon E #4 (go quietly)")
	await p.visit(["law:court"], [["plead_not_guilty"]], "the assize: not guilty")
	_law("after the assize 2")
	if ValleyLaw.of(p.v.session).serving(p.v.local_slot):
		await p.press(&"interact")
		await p.frames(6)
		p.log_row("the lock-up", p.hud_prompt(), "E", "card '%s'" % String(p.read_card().get("title", "")), {"card": p.read_card()})
		await p.click_choice(["wait_out"])
		p.log_row("the lock-up", "", "click wait_out", "serving %s" % str(ValleyLaw.of(p.v.session).serving(p.v.local_slot)))
		await p.close_all()
		_law("after the lock-up")
	# --- nights until the loan's term is past
	var guard := 0
	var day0 := int(p.tick() / 1440)
	while int(p.tick() / 1440) - day0 < 9 and guard < 20:
		guard += 1
		var r := await _flagon(["pay", "quiet", "go"], "night %d" % guard)
		if int(r.slept) < 60:
			await _flagon(["pay", "quiet", "go"], "night %d again" % guard)
		if p.tick() - p.start_tick >= 1800 and not samples.any(func(x: Dictionary) -> bool: return String(x.label) == "30h"):
			samples.append(p.sample("30h"))
			_law("30h")
			await _crime_screen("at 30 h")
		if guard % 4 == 0:
			_law("night %d" % guard)
	_law("after 9 days")
	await p.visit(["travel:counting_house"], [["bank_repay", "repay"]], "counting house after the term")
	await _crime_screen("after the default")
	await p.visit(["villains:board"], [], "the wanted post")
	samples.append(p.sample("after the term"))
	# --- the bandits' camp: stand until downed (defeat, X fix-defeat not merged)
	var ce: Variant = p.v.combat_encounters
	var home: Vector3 = ce.get(&"_bandit_home") if ce != null else Vector3.ZERO
	var b0 := p.state()
	var d := await p.run_to(home)
	p.log_row("the bandits' camp", p.hud_prompt(), "run %.0f m to (%.0f,%.0f)" % [d, home.x, home.z], p.delta(b0, p.state()))
	var end := Time.get_ticks_msec() + 60000
	while Time.get_ticks_msec() < end:
		await physics_frame
		if p.v.player_actor.is_down() or p.modal_state() != "":
			break
	await p.frames(30)
	var vis: Array = []
	p.visible_text(p.v.hud_orchestrator, vis)
	p.log_row("the bandits' camp", "", "stand still up to 60 s real", "hp %d; modal '%s'; %s; screen %s" % [p.state().hp, p.modal_state(), p.delta(b0, p.state()), " / ".join(vis.slice(0, 10))], {"card": p.read_card()})
	var end2 := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end2:
		await physics_frame
		if not p.v.player_actor.is_down() and p.modal_state() == "":
			break
	p.log_row("after the fall", p.hud_prompt(), "wait up to 30 s", "hp %d; %s" % [p.state().hp, p.delta(b0, p.state())])
	await p.close_all()
	_law("end")
	samples.append(p.sample("end"))
	await p.finish({"samples": samples, "law": law_log})
	quit(0)
