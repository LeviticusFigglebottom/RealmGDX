extends SceneTree
## QA, rows 10 and 11: a fortnight of an ordinary life, the books kept every day. He begins with coin=N (HARNESS), buys
## what plan= names (inn: the Belorgard House; pen: a hen and a goat; field: the strip; home: Eastgate Cottage; bank: 500
## laid in; loan: 200 borrowed), and every day goes round to each of them, does what the card offers, works a shift at
## the smithy when work=1, and sleeps at the Flagon. What each errand cost and gave, by its own line.
##   ... --script res://tests/qa2/qa_play_fortnight.gd -- days=14 coin=3000 plan=inn,pen,field,home,bank,loan work=1
const QP := preload("res://tests/qa2/qa_play_common.gd")
var p: QP
var books := {}
var seen_cards := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func arg(k: String, d: String) -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


## To a point, E, then the first button of each word-list in turn; the card printed the first time and when it changes.
func errand(book: String, ids: Array, plan: Array) -> void:
	await p.close_all()
	var c0 := p.purse()
	var t0 := p.tick()
	var cands := p.find(ids)
	if cands.is_empty():
		print("DAY|%s|%s|not to be found" % [p.clock(), book])
		return
	if not await p.go_to_point(cands[0]):
		print("DAY|%s|%s|the place does not answer: HUD '%s'" % [p.clock(), book, p.hud_prompt()])
		return
	await p.press(&"interact")
	await p.frames(10)
	var c := p.read_card()
	var told: Array = p.new_toasts()
	var face := str((c.get("choices", []) as Array).map(func(x: Dictionary) -> String: return ("" if bool(x.on) else "(off)") + String(x.id) + "=" + String(x.text).left(60)))
	if not seen_cards.has(book + face):
		seen_cards[book + face] = true
		print("CARD|%s|%s|%s: %s|%s|%s" % [p.clock(), book, c.get("title", p.modal_state()), String(c.get("body", "")).replace("\n", " ").left(300), String(c.get("notice", "")).left(200), face])
	var did: Array = []
	for want: Array in plan:
		if not p.card_open():
			break
		var got := await p.click_choice(want)
		await p.frames(8)
		if got != "":
			did.append(got + " -> " + String(p.read_card().get("notice", "")).left(160))
			told.append_array(p.new_toasts())
	await p.close_all()
	var d := p.purse() - c0
	books[book] = int(books.get(book, 0)) + d
	print("DAY|%s|%s|purse %+d, %d min|did %s|told %s" % [p.clock(), book, d, p.tick() - t0, str(did), str(told)])


func _run() -> void:
	p = QP.new(self, "fortnight")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(60)
	p.v.session.surfaces.credit_coin(p.v.local_slot, int(arg("coin", "3000")))
	p.v.session.purse.reconcile(p.v.local_slot)
	await p.survey("arrival")
	var plan := Array(arg("plan", "inn,pen,field,home,bank").split(","))
	var errands := {
		"inn": [["town:valley:inn"], [["own:buy"]], [["own:"], ["collect", "take", "till", "profit"]]],
		"pen": [["land:pen"], [["buy:hen"], ["buy:goat"]], [["feed"], ["collect", "gather", "milk", "egg"]]],
		"field": [["land:field"], [["rent"]], [["sow", "plough", "till", "hoe"], ["tend", "weed", "water"], ["reap", "harvest"]]],
		"home": [["home:cottage_e"], [["home_buy"]], [["upkeep", "pay"]]],
		"bank": [["travel:counting_house"], [["bank_dep_200"], ["bank_dep_200"], ["bank_dep_50"], ["bank_dep_50"]], [[]]],
		"loan": [["travel:counting_house"], [["bank_loan"]], [[]]],
	}
	for e: String in plan:
		if errands.has(e):
			await errand(e, errands[e][0], errands[e][1])
	var last := p.purse()
	for day in int(arg("days", "14")):
		for e2: String in plan:
			if errands.has(e2) and e2 != "loan":
				await errand(e2, errands[e2][0], errands[e2][2])
		if arg("work", "1") == "1":
			var c0 := p.purse()
			var t0 := p.tick()
			await p.close_all()
			var w := await p.find_prompt(Vector3(16, 0, 17), 6.0, "Work at the smithy")
			await p.press(&"interact")
			await p.frames(10)
			books["smithy"] = int(books.get("smithy", 0)) + p.purse() - c0
			print("DAY|%s|smithy|purse %+d, %d min|'%s'|told %s" % [p.clock(), p.purse() - c0, p.tick() - t0, w, str(p.new_toasts())])
			await p.close_all()
		await errand("produce", ["land:buyer"], [["sell:"], ["sell:"], ["sell:"]])
		var slept := await p.sleep_flagon()
		print("BOOKS|day %d|%s|purse %d (%+d)|slept %d min|%s|told %s" % [day + 1, p.clock(), p.purse(), p.purse() - last, slept, str(books), str(p.new_toasts())])
		last = p.purse()
	await errand("bank", ["travel:counting_house"], [["bank_wd"]])
	print("FORTNIGHT DONE %s purse %d books %s" % [p.clock(), p.purse(), str(books)])
	quit(0)
