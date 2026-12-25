extends "res://tests/qa2/qa_probe_grain.gd"
## QA, SP's V110 and G068: grain hoarded for days=3 mornings at the stalls' own daily limit, the granary set alight, the
## watch paid (or the cell), then sold day after day for a week: the purse against a week at the forge (26 a shift).


func _run() -> void:
	p = QP.new(self, "hoard")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	var p0 := p.purse()
	line("start")
	for day in 11:
		for _h in 3:
			if p.hour() >= 9.0:
				break
			await p.press(&"rest_wait")
			await p.frames(10)
			var rq := ValleyRest.of(p.v)
			if rq != null and rq.card_open():
				rq._card.choice_selected.emit("wait_hour")
			await p.frames(20)
			await p.close_all()
		await arrest(["arrest:pay", "arrest:jail"], 6.0)
		if ValleyLaw.of(p.v.session).serving(p.v.local_slot):
			await p.press(&"interact")
			await p.frames(20)
			await p.click_choice(["wait_out"])
			await p.frames(60)
			await p.close_all()
		var n := 0
		for pt: Dictionary in p.points.values().filter(func(x: Dictionary) -> bool: return String(x.id).begins_with("deeds:stall:")):
			if n > 0 or not await p.go_to_point(pt):
				continue
			await p.press(&"interact")
			await p.frames(8)
			if p.card_open():
				var had := (p.read_card().get("choices", []) as Array).map(func(x: Dictionary) -> String: return ("" if bool(x.on) else "(off)") + String(x.id) + " " + String(x.text) + " {" + String(x.hint).left(70) + "}").filter(func(t: String) -> bool: return t.containsn("grain"))
				n = await click_many(["buy_grain", "buy:grain"] if day < 3 else ["sell_grain", "sell:grain"], 80)
				print("[probe]   day %d at %s: %s; clicked %d times" % [day + 1, pt.id, str(had), n])
			await p.close_all()
		if day == 2:
			await p.visit(["deeds:granary"], [["burn"]], "the granary")
			await arrest(["arrest:pay", "arrest:jail"], 20.0)
		line("day %d done" % (day + 1))
		await p.sleep_flagon()
	print("[probe] THE BOOKS: %d -> %d in %s; a shift at the forge each of eleven days would be about %d" % [p0, p.purse(), p.clock(), 27 * 11])
	quit(0)
