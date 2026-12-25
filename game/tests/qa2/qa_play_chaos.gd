extends SceneTree
## QA play 2, player 3: the CHAOS-MAKER. New Journey -> "The Open World" -> Begin Journey, then by player commands
## only: steals at a stall, sets the granary alight, swings at townsfolk, takes a loan meant never to be repaid,
## meets the watch (resists, then goes quietly), the lock-up, the fence, the assize, the wanted post, runs off,
## comes back and asks people what they think. Samples at +1 h, about +5 h and +30 h. user://qa_play_chaos.json.
##   godot --headless --path game --script res://tests/qa2/qa_play_chaos.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var samples: Array = []
var law_log: Array = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _sample_if(label: String, min_el: int) -> void:
	if p.tick() - p.start_tick >= min_el and not samples.any(func(x: Dictionary) -> bool: return String(x.label) == label):
		samples.append(p.sample(label))


## Stand still and see whether the watch comes (the arrest card opens) within `sec` real seconds.
func _wait_for_watch(sec: float, answer: Array) -> String:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if p.card_open():
			var c := p.read_card()
			p.log_row("where the watch caught us", "", "(the watch comes)", "card '%s'" % String(c.title), {"card": c})
			var id := await p.click_choice(answer)
			p.log_row("arrest", "", "click " + id, "wanted %s bounty %d fines %d purse %d; modal '%s'" % [str(p.state().wanted), p.state().bounty, p.state().fines, p.purse(), p.modal_state()],
				{"card": p.read_card()})
			law_log.append({"t": p.clock(), "card": c, "clicked": id})
			return id
	p.log_row("stood %d s" % int(sec), p.v.interact_prompt(), "wait for the watch", "nobody came; wanted %s bounty %d" % [str(p.state().wanted), p.state().bounty])
	return ""


## Hold the attack key `n` times facing a resident (the real controller reads Input's attack action).
func _swing_at(words: Array, n: int) -> void:
	var cands := p.find(words)
	if cands.is_empty():
		p.log_row(str(words), "", "find", "NOT FOUND")
		return
	var c: Dictionary = cands[0]
	await p.go_to_point(c)
	var b0 := p.state()
	var hits0 := int(p.v.get(&"last_combat_interact_receipt").size()) if p.v.get(&"last_combat_interact_receipt") != null else 0
	for i in n:
		LJ.face(p.v, c.at)
		Input.action_press(&"attack")
		for _f in 6:
			await physics_frame
		Input.action_release(&"attack")
		for _f in 20:
			await physics_frame
	p.keys_pressed += n
	p.log_row(String(c.id), p.v.interact_prompt(), "attack x%d" % n, (p.delta(b0, p.state()) if p.delta(b0, p.state()) != "" else "no visible change") + "; modal '%s'" % p.modal_state())


func _run() -> void:
	p = QP.new(self, "chaos")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	p.log_row("arrival", p.v.interact_prompt(), "(arrive)", "purse %d, who %s, journey %s" % [p.purse(), String(b.who), String(b.journey)])
	samples.append(p.sample("start"))
	await p.survey("arrival 18:00")
	# --- the first hour
	await p.visit(["travel:counting_house"], [["bank_loan", "loan"]], "counting house: a loan never to be repaid")
	await p.visit(["villains:board"], [], "the wanted post")
	await p.visit(["deeds:stall"], [["steal"]], "steal at a stall")
	await _wait_for_watch(12.0, ["resist", "run", "flee", "fight"])
	await p.close_all()
	await p.visit(["deeds:granary"], [["burn"]], "set the granary alight")
	await _wait_for_watch(12.0, ["resist", "run", "flee", "fight"])
	await p.close_all()
	await _swing_at(["talk:garren_pike", "talk:wendel_marsh", "talk:"], 4)
	await _wait_for_watch(12.0, ["jail", "quiet", "go"])
	await p.close_all()
	await p.visit(["talk:maelis_coin", "talk:tessa_road", "talk:"], [], "a resident after the fire")
	await p.visit(["deeds:board"], [], "notice board after the fire")
	await p.visit(["law:fence"], [["fence_sell", "sell"], ["buy_disguise", "disguise"]], "the fence")
	_sample_if("1h", 55)
	if not samples.any(func(x: Dictionary) -> bool: return String(x.label) == "1h"):
		await p.idle(25.0)
		_sample_if("1h", 55)
	await p.open_panel(&"open_crime")
	await p.visit(["deeds:stall"], [["steal"]], "steal again")
	await _wait_for_watch(15.0, ["jail", "quiet", "go"])
	await p.visit(["law:jail", "lockup", "cell", "law:"], [["wait_out", "wait"]], "the lock-up")
	await p.close_all()
	await p.visit(["law:court"], [["plead_guilty", "guilty", "plead"]], "the assize")
	# --- run off: out of town to the south road, then back
	var b0 := p.state()
	var d := await p.run_to(Vector3(5.0, 0.0, -160.0))
	p.log_row("south road", p.v.interact_prompt(), "run %.0f m out of town" % d, p.delta(b0, p.state()))
	await p.idle(10.0)
	await p.run_to(Vector3(-6.0, 0.0, -18.0))
	p.log_row("market cross", p.v.interact_prompt(), "run back", "wanted %s bounty %d" % [str(p.state().wanted), p.state().bounty])
	await _wait_for_watch(10.0, ["jail", "quiet", "pay"])
	await p.close_all()
	_sample_if("5h", 300)
	samples.append(p.sample("pre-sleep"))
	await p.sleep_flagon()
	_sample_if("5h", 300)
	await p.survey("morning")
	await p.visit(["talk:maelis_coin", "talk:"], [], "a resident the morning after")
	await p.visit(["deeds:granary"], [], "the granary the morning after")
	await p.visit(["deeds:stall"], [["buy_grain", "buy"]], "grain price after the fire")
	await p.visit(["travel:counting_house"], [], "counting house (loan owed)")
	await p.quick_save_load()
	var guard := 0
	while p.tick() - p.start_tick < 1800 and guard < 6:
		guard += 1
		await p.sleep_flagon()
		await p.visit(["deeds:stall"], [["steal"]], "a morning theft")
		await _wait_for_watch(10.0, ["resist", "run", "fight"])
		await p.close_all()
	_sample_if("30h", 1800)
	await p.visit(["villains:board"], [], "the wanted post at 30 h")
	await p.visit(["travel:counting_house"], [], "counting house at 30 h")
	# --- a fight to the end: swing at the watch until something gives
	await _swing_at(["talk:night_watch", "talk:"], 12)
	await _wait_for_watch(10.0, ["resist", "fight"])
	p.log_row("end", "", "after the last fight", "hp %d, modal '%s', valley alive %s" % [p.state().hp, p.modal_state(), str(is_instance_valid(p.v))])
	await p.finish({"samples": samples, "law": law_log})
	quit(0)
