extends SceneTree
## QA probe on Z's batch, by New Journey's buttons, keys and card clicks: the road watch's unpaid "night" and its
## bounty, clicked again and again: clock, purse, standing; then what that standing opens (the hall's rank, the house
## the town would not sell); the brewing bench with herbs in the pack; the farrier's shoes for "24 silver".
##   godot --headless --path game --script res://tests/qa2/qa_probe_patrol.gd
const QP := preload("res://tests/qa2/qa_play_common.gd")

var p: QP


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func click(id: String, n := 1) -> void:
	for i in n:
		var a := p.state()
		var t := p.tick()
		p.new_toasts()
		var got := await p.click_choice([id])
		await p.frames(6)
		var c := p.read_card()
		print("[patrol] click %s -> '%s': clock %+d purse %d -> %d standing %s -> %s | %s | notice %s | toasts %s" % [id, got, p.tick() - t, int(a.purse), p.purse(), str(a.standing), str(p.state().standing),
			p.delta(a, p.state()), String(c.get("notice", "")).left(240), str(p.new_toasts())])


func at(words: Array) -> bool:
	var f := p.find(words)
	if f.is_empty():
		print("[patrol] NOT FOUND " + str(words))
		return false
	if not await p.go_to_point(f[0]):
		print("[patrol] not picked " + str(words))
	await p.press(&"interact")
	await p.frames(5)
	var c := p.read_card()
	print("[patrol] AT %s %s: %s | %s" % [str(words), p.clock(), String(c.get("title", "")), String(c.get("body", "")).left(240)])
	for ch: Dictionary in c.get("choices", []):
		print("      %s%s | %s | %s" % ["" if bool(ch.on) else "(off) ", String(ch.id), String(ch.text).left(90), String(ch.hint).replace("\n", " / ").left(160)])
	return true


func _run() -> void:
	p = QP.new(self, "patrol")
	if not bool((await p.boot("sandbox")).get("ok", false)):
		quit(1)
		return
	await p.frames(30)
	await p.survey("arrival")
	await at(["home:cottage_back_se"])
	await click("home_buy")
	await p.close_all()
	await at(["rehost:prop:road_patrol"])
	await click("claim_bounty_stipend", 3)
	await click("rank_volunteer_watch", 6)
	await click("rank_watch_shift", 3)
	await p.close_all()
	await at(["faction_hall"])
	await click("rank", 2)
	await p.close_all()
	await at(["home:cottage_back_se"])
	await click("home_buy")
	await p.close_all()
	await at(["rehost:prop:wise_bench"])
	await click("make")
	await click("buy")
	await click("make")
	await click("make")
	await p.close_all()
	await at(["rehost:smithy"])
	await click("fit_winter_calkins", 2)
	await p.close_all()
	await at(["rehost:prop:hunters_blind"])
	await click("submit_wildlife_census", 3)
	await p.close_all()
	await at(["rehost:waystone:assize_exchequer_pillar"])
	await p.close_all()
	print("[patrol] end %s purse %d" % [p.clock(), p.purse()])
	quit(0)
