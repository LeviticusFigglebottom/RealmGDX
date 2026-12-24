extends SceneTree
## QA round 3 (AUDIT_2), chaos-maker night pass: New Journey -> "The Open World" (button clicks); steal at a manned
## stall and set the granary alight (card buttons), then stand in the square (no key) through the night, logging the
## one record (session player_state, the Crime screen's numbers) every game half hour, until the watch's arrest card
## opens; there "Resist" once, then pay (card buttons); then the assize if a charge stands; then the Flagon by its
## own words. Walking is the common lib's run_to (keys first, stepped only where stuck, counted).
##   godot --headless --path game --script res://tests/qa2/qa_play_chaos_night.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _rec(label: String) -> void:
	var st := p.state()
	print("[chaosn] RECORD %s %s wanted %s bounty %d fines %d purse %d hp? modal '%s'" % [label, p.clock(), str(st.wanted), st.bounty, st.fines, p.purse(), p.modal_state()])


func _hour() -> int:
	return int(p.clock().split(" ")[1].split(":")[0])


func _run() -> void:
	p = QP.new(self, "chaosn")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	var morning := OS.get_cmdline_user_args().has("morning")
	if morning:
		# Stand (no key) until 09:30 so the stalls are manned; the player does nothing else meanwhile.
		while not (_hour() >= 9 and _hour() < 12):
			await process_frame
		await p.survey("morning")
		await p.visit(["deeds:stall:"], [["steal"]], "steal at a manned stall")
		_rec("after theft")
		await p.close_all()
		var t_m := Time.get_ticks_msec() + 300 * 1000
		var resisted_m := false
		while Time.get_ticks_msec() < t_m:
			await process_frame
			if p.card_open():
				var c := p.read_card()
				print("[chaosn] CARD %s | %s | choices %s" % [String(c.title), String(c.body).left(300), str(c.choices)])
				if not resisted_m:
					var idr := await p.click_choice(["resist", "fight", "run"])
					resisted_m = true
					_rec("after resist (%s)" % idr)
					continue
				var idp := await p.click_choice(["pay", "fine", "quiet", "go"])
				_rec("after answer (%s)" % idp)
				await p.close_all()
				break
		await p.visit(["law:court"], [["plead_guilty", "guilty", "plead", "pay"]], "the assize after the theft")
		_rec("after assize")
		await p.close_all()
		await p.finish({"morning": true})
		return
	await p.visit(["deeds:stall"], [["steal"]], "steal at a stall")
	_rec("after theft")
	await p.close_all()
	await p.visit(["deeds:granary"], [["burn"]], "set the granary alight")
	_rec("after arson")
	await p.close_all()
	await p.visit(["law:court"], [], "the assize at once (what does the clerk find?)")
	await p.close_all()
	# Stand in the square until the watch comes or 05:00.
	var resisted := false
	var paid := false
	var last_half := -1
	var t_end := Time.get_ticks_msec() + 1500 * 1000
	while Time.get_ticks_msec() < t_end:
		await process_frame
		var half := int((p.fine_tick() - p.start_tick) / 30)
		if half != last_half:
			last_half = half
			_rec("standing")
			var h := _hour()
			if h >= 5 and h < 12 and p.fine_tick() - p.start_tick > 600:
				break
		if p.card_open():
			var c := p.read_card()
			p.log_row("square", "", "(a card opens by itself)", "card '%s': %s" % [String(c.title), String(c.body).left(200)], {"card": c})
			print("[chaosn] CARD %s | %s | choices %s" % [String(c.title), String(c.body).left(300), str(c.choices)])
			var id := ""
			if not resisted:
				id = await p.click_choice(["resist", "fight", "run"])
				resisted = id != ""
				_rec("after resist (%s)" % id)
				p.log_row("square", "", "click " + id, "", {"card": p.read_card()})
				continue
			id = await p.click_choice(["pay", "fine", "quiet", "go"])
			paid = id != ""
			_rec("after answer (%s)" % id)
			await p.close_all()
			if paid:
				break
	await p.visit(["law:court"], [["plead_guilty", "guilty", "plead", "pay"]], "the assize after")
	_rec("after assize")
	await p.close_all()
	await p.open_panel(&"open_crime")
	await p.close_all()
	await p.finish({"resisted": resisted, "paid": paid})
	quit(0)
