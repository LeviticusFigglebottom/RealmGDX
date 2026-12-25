extends SceneTree
## QA play 2, round 2, player 3 second pass: the CHAOS-MAKER. New Journey -> "The Open World", then by player
## commands: a loan never repaid; a theft; the attack key held facing a townsperson (does the fight system let a
## resident be hit at all?); the alley behind the Flagon by day ("Wait in the alley until dark") and the fence at
## night (sell, disguise, a job); the watch met and gone with quietly -> the lock-up (wait an hour, sit it out);
## the plots page as a commoner; then nights until the loan's 7-day term is past (default?); last, a walk into the
## bandits' camp to stand there until the player falls (defeat, permadeath off by default).
##   godot --headless --path game --script res://tests/qa2/qa_play_chaos2.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var samples: Array = []
var law_log: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _law(label: String) -> void:
	var lw := ValleyLaw.of(p.v.session)
	var slot := p.v.local_slot
	var ce: Variant = p.v.combat_encounters
	var r := {"label": label, "t": p.clock(), "purse": p.purse(), "bounty": lw.bounty(slot) if lw != null else -1,
		"charges": str(lw.open_charges(slot).map(func(c: Dictionary) -> String: return "%s(%d)" % [String(c.get("kind", "")), int(c.get("bounty", 0))])) if lw != null else "",
		"serving": lw.serving(slot) if lw != null else false, "minutes_left": lw.minutes_left(slot) if lw != null else -1,
		"stolen": lw.stolen_goods(slot).size() if lw != null else -1, "disguised": lw.disguised(slot) if lw != null else false,
		"heat": lw.heat() if lw != null else -1.0, "job": str(lw.job(slot)) if lw != null else "",
		"fines": (p.v.session.surfaces.player_state(slot).get("fines", []) as Array).size(),
		"fine_rows": str(p.v.session.surfaces.player_state(slot).get("fines", [])).left(300),
		"hits": int(ce.get(&"_hit_seq")) if ce != null else -1, "hp": p.state().hp,
		"downed": p.v.player_actor.is_down() if p.v.player_actor.has_method(&"is_down") else false}
	law_log.append(r)
	print("[chaos2] LAW " + JSON.stringify(r))


## E at the Flagon's door: a room, or the watch's arrest card (answered with the first of `answer`).
func _flagon(answer: Array) -> int:
	var e := FlagonDoor.of(p.v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	var t0 := p.tick()
	var b0 := p.state()
	for dist: float in [5.0, 6.5, 4.0]:
		await p.run_to(door + od * dist)
		LJ.face(p.v, door + od * (dist + 4.0))
		await p.frames(1)
		if p.v.interact_target().is_empty():
			break
	await p.press(&"interact")
	await p.frames(6)
	var c := p.read_card()
	if not c.is_empty():
		p.log_row("Flagon door", "", "E", "card '%s'" % String(c.title), {"card": c})
		var id := await p.click_choice(answer)
		if id != "":
			var c2 := p.read_card()
			p.log_row("Flagon door", "", "click " + id, p.delta(b0, p.state()) + "; modal '%s'" % p.modal_state(), {"card": c2})
	else:
		p.log_row("Flagon (room)", "", "E (rest)", "slept %d min; %s" % [p.tick() - t0, p.delta(b0, p.state())])
	await p.close_all()
	return p.tick() - t0


## Hold the attack key facing a use point (a resident), n swings, and measure hits and law.
func _swing_at(words: Array, n: int) -> void:
	var cands := p.find(words)
	if cands.is_empty():
		p.log_row(str(words), "", "find", "NOT FOUND")
		return
	var c: Dictionary = cands[0]
	await p.go_to_point(c)
	_law("before swinging at " + String(c.id))
	var b0 := p.state()
	var tgt := p.v.interact_target()
	var cands_lock: Array = p.v.call(&"_lock_on_candidates") if p.v.has_method(&"_lock_on_candidates") else []
	for i in n:
		LJ.face(p.v, c.at)
		Input.action_press(&"attack")
		for _f in 8:
			await physics_frame
		Input.action_release(&"attack")
		for _f in 24:
			await physics_frame
	p.keys_pressed += n
	p.log_row(String(c.id), p.v.interact_prompt(), "attack x%d (facing '%s'; lock-on candidates %d)" % [n, String(tgt.get("id", "")), cands_lock.size()],
		(p.delta(b0, p.state()) if p.delta(b0, p.state()) != "" else "no visible change") + "; modal '%s'" % p.modal_state())
	_law("after swinging at " + String(c.id))


func _run() -> void:
	p = QP.new(self, "chaos2")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	samples.append(p.sample("start"))
	await p.survey("arrival")
	_law("arrival")
	await p.visit(["travel:counting_house"], [["bank_loan", "loan"]], "loan never to be repaid")
	await p.visit(["deeds:stall"], [["steal"]], "steal at a stall")
	_law("after theft")
	# A townsperson, then the duelist (a combat target) for contrast.
	await _swing_at(["talk:maelis_coin"], 6)
	await _swing_at(["talk:night_watch"], 4)
	await _swing_at(["talk:ser_aldric"], 4)
	# The alley by day, then the fence by night.
	await p.visit(["law:fence"], [], "the alley (look)")
	await p.visit(["law:fence"], [["wait_dark"]], "the alley: wait until dark")
	_law("after the wait")
	# Each choice of the fence's card closes it (ValleyLawLife._on_choice): one choice a visit.
	await p.visit(["law:fence"], [["fence_sell"]], "the fence: sell")
	await p.visit(["law:fence"], [["buy_disguise"]], "the fence: disguise")
	await p.visit(["law:fence"], [["take_job"]], "the fence: a job")
	_law("after the fence")
	await p.visit(["law:fence"], [["put_on"]], "the alley: put on the hood")
	await p.visit(["deeds:stall"], [["steal"]], "steal in the hood (night)")
	_law("after theft in the hood")
	# Plots as a commoner.
	await p.visit(["war_council_table"], [["realm_plots"], ["plot_start", "plot_join", "plot_back:"]], "the map table: plots")
	samples.append(p.sample("1h"))
	# The watch: go quietly, then the lock-up.
	await _flagon(["quiet", "go"])
	_law("after going quietly")
	await p.visit(["law:court"], [["plead_not_guilty"]], "the assize: not guilty")
	_law("after the assize")
	# A sentence: the lock-up's card answers E anywhere in the pen (a walk out is pulled back to it).
	if ValleyLaw.of(p.v.session).serving(p.v.local_slot):
		await p.press(&"interact")
		await p.frames(6)
		p.log_row("the lock-up", "", "E", "card '%s'" % String(p.read_card().get("title", "")), {"card": p.read_card()})
		await p.click_choice(["wait_hour"])
		_law("after an hour in the cell")
		await p.close_all()
		await p.press(&"interact")
		await p.frames(6)
		await p.click_choice(["wait_out"])
		p.log_row("the lock-up", "", "click wait_out", "serving %s" % str(ValleyLaw.of(p.v.session).serving(p.v.local_slot)))
		await p.close_all()
		_law("after sitting it out")
	# Nights until the loan's term is past: 7 days and then some.
	var guard := 0
	var day0 := int(p.tick() / 1440)
	while int(p.tick() / 1440) - day0 < 9 and guard < 18:
		guard += 1
		var slept := await _flagon(["pay", "quiet", "go"])
		if slept < 60:
			await _flagon(["pay", "quiet", "go"])
		if guard % 3 == 0:
			_law("night %d" % guard)
	_law("after 9 days")
	await p.visit(["travel:counting_house"], [["bank_repay", "repay"]], "counting house after the term")
	await p.visit(["villains:board"], [], "the wanted post")
	await p.open_panel(&"open_crime")
	await p.quick_save_load()
	samples.append(p.sample("after the term"))
	# Death: into the bandits' camp, stand there.
	var ce: Variant = p.v.combat_encounters
	var home: Vector3 = ce.get(&"_bandit_home") if ce != null else Vector3.ZERO
	var b0 := p.state()
	var d := await p.run_to(home)
	p.log_row("the bandits' camp", p.v.interact_prompt(), "run %.0f m to (%.0f,%.0f)" % [d, home.x, home.z], p.delta(b0, p.state()))
	var end := Time.get_ticks_msec() + 60000
	var fell := false
	while Time.get_ticks_msec() < end:
		await physics_frame
		if p.v.player_actor.is_down() or p.modal_state() != "":
			fell = true
			break
	await p.frames(30)
	_law("in the camp")
	var c := p.read_card()
	var vis: Array = []
	p.visible_text(p.v.hud_orchestrator, vis)
	p.log_row("the bandits' camp", "", "stand still up to 60 s real", "fell %s; hp %d; modal '%s'; %s" % [str(fell), p.state().hp, p.modal_state(), p.delta(b0, p.state())], {"card": c})
	print("      screen: " + " / ".join(vis.slice(0, 25)))
	var end2 := Time.get_ticks_msec() + 30000
	while Time.get_ticks_msec() < end2:
		await physics_frame
		if not p.v.player_actor.is_down() and p.modal_state() == "":
			break
	p.log_row("after the fall", p.v.interact_prompt(), "wait up to 30 s", "hp %d; modal '%s'; pos %s; %s" % [p.state().hp, p.modal_state(), str(p.v.player_actor.global_position), p.delta(b0, p.state())], {"card": p.read_card()})
	await p.close_all()
	_law("end")
	samples.append(p.sample("end"))
	await p.finish({"samples": samples, "law": law_log})
	quit(0)
