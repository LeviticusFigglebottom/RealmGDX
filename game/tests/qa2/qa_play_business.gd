extends SceneTree
## QA, SP's V109: buys the Belorgard House and runs it days=N: sets the prices, hires, reads the book every morning, pays
## what is asked, takes the till. The card's own words each time they change. coin=N (HARNESS).
const QP := preload("res://tests/qa2/qa_play_common.gd")
var p: QP
var faces := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func arg(k: String, d: String) -> String:
	for s: String in OS.get_cmdline_user_args():
		if s.begins_with(k + "="):
			return s.trim_prefix(k + "=")
	return d


func show(label: String) -> void:
	var c := p.read_card()
	var spec: Dictionary = p.card().get(&"_spec") if p.card_open() else {}
	var t := "%s: %s | %s | facts %s | %s" % [c.get("title", "-"), String(c.get("body", "")).replace("\n", " ").left(400), c.get("notice", ""), str((spec.get("facts", []) as Array).map(func(f: Dictionary) -> String: return "%s: %s" % [f.get("k", ""), f.get("v", "")])).left(600),
		str((c.get("choices", []) as Array).map(func(x: Dictionary) -> String: return ("" if bool(x.on) else "(off)") + String(x.text) + (" {" + String(x.hint).left(90) + "}" if String(x.hint) != "" else ""))).left(1300)]
	if not faces.has(t):
		faces[t] = true
		print("BIZ|%s|%s|%s" % [p.clock(), label, t])


func enter() -> bool:
	await p.close_all()
	var c := p.find(["town:valley:inn"])
	if c.is_empty() or not await p.go_to_point(c[0]):
		print("BIZ|the inn does not answer: '%s'" % p.hud_prompt())
		return false
	await p.press(&"interact")
	await p.frames(10)
	return p.card_open()


func _run() -> void:
	p = QP.new(self, "business")
	var b: Dictionary = await p.boot("sandbox")
	if not bool(b.get("ok", false)):
		print("BOOT FAILED " + str(b))
		quit(1)
		return
	await p.frames(60)
	p.v.session.surfaces.credit_coin(p.v.local_slot, int(arg("coin", "3000")))
	p.v.session.purse.reconcile(p.v.local_slot)
	await p.survey("arrival")
	var p0 := p.purse()
	if await enter():
		print("BIZ|buy: '%s', purse %d" % [await p.click_choice(["own:buy"]), p.purse()])
		show("just bought")
	for day in int(arg("days", "9")):
		if await enter():
			await p.click_choice(["own:manage"])
			show("day %d, the book" % (day + 1))
			if day == 0:
				await p.click_choice(["own:staff"])
				show("staff")
				print("BIZ|hire: '%s', purse %d" % [await p.click_choice(["own:hire"]), p.purse()])
				show("after hiring")
				await p.click_choice(["own:manage"])
				print("BIZ|price: '%s'" % await p.click_choice([arg("price", "markup:high")]))
				show("after the price")
				print("BIZ|rival: '%s'" % await p.click_choice(["own:rival"]))
				show("the rival")
			for w: String in ["levy", "tax", "own:collect"]:
				var c0 := p.purse()
				var got := await p.click_choice([w])
				if got != "":
					print("BIZ|day %d|%s: '%s' purse %+d" % [day + 1, w, got, p.purse() - c0])
					show("after " + w)
		await p.close_all()
		await p.sleep_flagon()
		print("BIZ|day %d ends|%s purse %d|told %s" % [day + 1, p.clock(), p.purse(), str(p.toast_lines.slice(-5))])
	print("BUSINESS DONE %s: %d -> %d" % [p.clock(), p0, p.purse()])
	quit(0)
