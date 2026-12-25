extends SceneTree
## QA, SP's V123 (second half) and V111: he steals at stalls, sells to the hooded man after dark; then sets the granary
## alight and comes back every morning for a week: prices, the board, what people say. fire=0 leaves the fire out.
const QP := preload("res://tests/qa2/qa_play_common.gd")
var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _law(l: String) -> void:
	var lw := ValleyLaw.of(p.v.session)
	print("FENCE|%s|%s|bounty %d, stolen %d, serving %s, purse %d, grain %d" % [p.clock(), l, lw.bounty(p.v.local_slot), lw.stolen_goods(p.v.local_slot).size(), str(lw.serving(p.v.local_slot)), p.purse(), int(p.state().prices.grain)])


## Not through the Flagon's open door, which takes him in: round by the west.
func round_to_alley() -> void:
	await p.run_to(Vector3(-8, 0, -4), 1.0)
	await p.run_to(Vector3(-36, 0, -6), 1.0)
	await p.run_to(Vector3(-36, 0, -30), 1.0)


func arrest() -> void:
	if (p.read_card().get("choices", []) as Array).any(func(x: Dictionary) -> bool: return String(x.id).begins_with("arrest:")):
		print("FENCE|the watch: %s -> '%s'" % [p.read_card().title, await p.click_choice(["arrest:pay", "arrest:jail"])])
		await p.close_all()


func _run() -> void:
	p = QP.new(self, "fence")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(60)
	await p.survey("arrival")
	_law("arrival")
	for s in 2:                                   # by day, while the stalls are kept
		await p.visit(["deeds:stall:"], [["steal"]], "steal")
		_law("theft %d" % (s + 1))
	for _k in 40:                                 # the watch comes: he pays and keeps what he has
		await p.frames(30)
		await arrest()
	_law("paid the watch")
	await round_to_alley()
	await p.visit(["law:fence"], [["wait_dark"]], "the alley, to wait for dark")
	_law("after dark")
	await round_to_alley()
	await p.visit(["law:fence"], [["fence_sell"], ["take_job"]], "the hooded man")
	_law("at the fence")
	await arrest()
	if not OS.get_cmdline_user_args().has("fire=0"):
		await p.visit(["deeds:granary"], [["burn"]], "set the granary alight")
		_law("the fire")
		for day in 8:
			for _k in 20:
				await p.frames(30)
				await arrest()
			if ValleyLaw.of(p.v.session).serving(p.v.local_slot):       # he sits it out in the lock-up
				await p.press(&"interact")
				await p.frames(20)
				print("FENCE|the lock-up: '%s'" % await p.click_choice(["wait_out"]))
				await p.frames(60)
				await p.close_all()
			await p.sleep_flagon()
			await arrest()
			await p.visit(["deeds:board"], [], "the board, morning %d" % (day + 1))
			_law("morning %d" % (day + 1))
			await p.visit(["deeds:granary"], [], "the granary, morning %d" % (day + 1))
			await p.close_all()
	print("FENCE DONE %s" % p.clock())
	quit(0)
