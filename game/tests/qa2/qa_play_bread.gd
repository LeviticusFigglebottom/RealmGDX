extends "res://tests/qa2/qa_play_drawnin.gd"
## QA, SP's G056: the granary burnt by its card (grain 3 -> 48), a night at the Flagon, then four people asked everything
## they let him ask: who can say why bread is dear? Prints every sentence; the asking is drawnin's own.


func _run() -> void:
	p = QP.new(self, "bread")
	if not bool((await p.boot("sandbox")).get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	print("[drawn] grain costs %d" % p.v.session.surfaces.buy_price(&"grain"))
	await p.visit(["deeds:granary"], [["burn"]], "set the granary alight")
	hear("the fire")
	await p.sleep_flagon()
	hear("the morning")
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
	print("[drawn] ==== the day after, %s, grain costs %d" % [p.clock(), p.v.session.surfaces.buy_price(&"grain")])
	p.points.clear()
	await p.survey("the day after")
	var n := 0
	for pt: Dictionary in p.find(["talk:"]):
		if n >= 5:
			break
		var o := opened
		await talk_to(pt)
		n += int(opened > o)
	print("[drawn] END %s: %d talks" % [p.clock(), n])
	quit(0)
