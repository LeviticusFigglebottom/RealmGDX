extends SceneTree
## QA probes on Z's batch, by New Journey's buttons, keys and card clicks (one part a run, QA_PART):
##   grain   a merchant buys grain at the stalls, burns the granary (grain 3 -> 48), sells: what is left after the fine?
##   cells   arson, the arrest, "Go quietly", then he stands still: does the night in the cells pass, and what is gone?
##   godot --headless --path game --script res://tests/qa2/qa_probe_grain.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func line(label: String) -> void:
	var lw := ValleyLaw.of(p.v.session)
	var s := p.v.local_slot
	var sf: ValleySurfaces = p.v.session.surfaces
	print("[probe] %-40s %s sky %02d:%02d purse %d inv %s grain buy %d sell %d | bounty %d serving %s charges %s | pos (%.0f,%.0f)" % [label, p.clock(),
		int(p.v.atmosphere_rig.get_hour()), int(p.v.atmosphere_rig.get_hour() * 60.0) % 60, p.purse(), str(p.state().inv), sf.buy_price(&"grain"), sf.sell_price(&"grain"), lw.bounty(s), str(lw.serving(s)),
		str(lw.open_charges(s).map(func(c: Dictionary) -> String: return "%s(%d)" % [String(c.get("kind", "")), int(c.get("bounty", 0))])), p.v.player_actor.global_position.x, p.v.player_actor.global_position.z])


## The arrest card, whoever opens it, within `sec` real seconds: answered with `want`.
func arrest(want: Array, sec: float) -> bool:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
		if p.card_open():
			var c := p.read_card()
			p.log_row("arrest", "", "(a card)", "", {"card": c})
			var got := await p.click_choice(want)
			line("answered '%s'" % got)
			if got != "":
				return true
			await p.close_all()
	return false


func click_many(words: Array, n: int) -> int:
	var done := 0
	for i in n:
		if not p.card_open():
			await p.press(&"interact")
			await p.frames(4)
		if await p.click_choice(words) == "":
			break
		done += 1
	return done


func _run() -> void:
	p = QP.new(self, "probe")
	var part := OS.get_environment("QA_PART")
	var b: Dictionary = await p.boot("trade" if part == "grain" else "sandbox")
	if not bool(b.get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	line("start")
	if part == "grain":
		await p.visit(["deeds:stall:"], [], "the stall")
		await p.press(&"interact")
		await p.frames(4)
		p.log_row("stall", "", "read", "", {"card": p.read_card()})
		var n := await click_many(["buy_grain", "buy:grain"], 60)
		p.log_row("stall", "", "after buying", "", {"card": p.read_card()})
		await p.close_all()
		line("bought grain x%d" % n)
	await p.visit(["deeds:granary"], [["burn"]], "the granary")
	line("the granary burns")
	if part == "grain":
		await p.visit(["deeds:stall:"], [], "the stall again")
		await p.press(&"interact")
		await p.frames(4)
		p.log_row("stall", "", "read", "", {"card": p.read_card()})
		var m := await click_many(["sell:grain", "sell_grain"], 60)
		p.log_row("stall", "", "after selling", "", {"card": p.read_card()})
		await p.close_all()
		line("sold grain x%d" % m)
		await arrest(["pay"], 150.0)
		line("after the fine")
	else:
		await arrest(["jail"], 200.0)
		for i in 12:
			await p.frames(300)
			line("standing, %d" % i)
			if p.card_open():
				p.log_row("cells", "", "(a card)", "", {"card": p.read_card()})
	quit(0)
