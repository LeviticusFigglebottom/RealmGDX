extends SceneTree
## QA probe on Z's batch: the town's own shops: does a job, a watch, a contest take its time, and can it be done again
## at once? New Journey's buttons, a night, then each act clicked four times by its card.
##   godot --headless --path game --script res://tests/qa2/qa_probe_townjobs.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	p = QP.new(self, "townjobs")
	if not bool((await p.boot("sandbox")).get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.sleep_flagon()
	await p.survey("morning")
	var purse0 := p.purse()
	var t_all := p.tick()
	for pair: Array in [["town:valley:general_shop", ["act:odd_job", "act:haggle"]], ["town:valley:guard_tower", ["act:night_watch", "act:spot_contest"]], ["town:valley:inn", ["act:wash_pots", "act:hearth_tales"]],
			["town:valley:smith", ["act:strike_for_smith", "act:horseshoe_toss", "act:temper_test"]], ["town:valley:temple", ["act:vigil", "act:pray"]]]:
		var f := p.find([pair[0]])
		if f.is_empty():
			print("[jobs] NOT FOUND " + String(pair[0]))
			continue
		await p.go_to_point(f[0])
		await p.press(&"interact")
		await p.frames(5)
		for ch: Dictionary in p.read_card().get("choices", []):
			print("      %s%s | %s | %s" % ["" if bool(ch.on) else "(off) ", String(ch.id), String(ch.text).left(90), String(ch.hint).replace("\n", " / ").left(160)])
		for id: String in pair[1]:
			for i in 4:
				if not p.card_open():
					await p.press(&"interact")
					await p.frames(5)
				var a := p.state()
				var t := p.tick()
				var got := await p.click_choice([id])
				await p.frames(6)
				var words: Array = []
				p.visible_text(p.card(), words)
				print("[jobs] %s %s #%d -> '%s': clock %+d purse %+d %s | %s" % [p.clock(), id, i + 1, got, p.tick() - t, p.purse() - int(a.purse), p.delta(a, p.state()), " / ".join(words.slice(0, 7)).left(330)])
				if got == "":
					break
		await p.close_all()
	print("[jobs] end: purse %d -> %d in %d minutes" % [purse0, p.purse(), p.tick() - t_all])
	quit(0)
