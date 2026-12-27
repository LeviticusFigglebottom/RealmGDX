extends SceneTree
## Cloud CT, SP's order A110: every seventh day three visiting stalls stand on Belorgard's cross with goods not sold
## otherwise, named the evening before. From New Journey, by player commands (walk, face, interact, a card's buttons, the
## wait key, quick save and quick load): the player lives till the eve of a market, reads who comes, sleeps, and shops.
##   MD1  the draw: three of the five, others in other weeks, the same for the same week
##   MD2  on an ordinary day nobody is there: no stall, no prompt where one would stand
##   MD3  the evening before, the inn's card names the three; planted: at noon of the same day it says nothing yet
##   MD4  market day: three stalls apart from one another and from walls; each names itself on the HUD, opens, sells a
##        thing no house sells, and has a thing to do that takes its minutes
##   MD5  quick save, a purchase, quick load: the same three, and the shelf as it was saved
##   MD6  in the evening they have gone; planted: a siege or a plague keeps them away
## Run: godot --headless --path game --script res://tests/townlife/test_town_market_day.gd

const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var vis: TownVisitors = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _open(b: Dictionary) -> String:
	for _i in 6:
		await D.go_to(b)
		var pr: String = D.prompt()
		await D.press(&"interact")
		await D.frames(2)
		if tl.card_open() and String((tl._talk as Dictionary).get("bid", "")) == String(b["bid"]):
			return pr
		await D.click("leave")
		await D.frames(30)            # somebody stands in the way: a moment later
	return ""


func _inn() -> Dictionary:
	for b: Dictionary in tl.businesses(v):
		if String(b["kind"]) == "inn":
			return b
	return {}


func _night() -> void:
	await D.to_dusk()
	var inn := _inn()
	await _open(inn)
	await D.click("beds")
	for id: String in D.card_ids():
		if id.begins_with("buy:") and (TownModel.row_of(inn, id.substr(4)).get("use", {}) as Dictionary).has("sleep") and await D.click(id):
			break
	await D.click("back")
	await D.click("leave")
	await D.frames(4)


func _here() -> Array:
	return tl.businesses(v).filter(func(b: Dictionary) -> bool: return bool(b.get("visiting", false)))


func _tomorrow() -> bool:
	var day := TownLife.today(v) + 1
	return TownVisitors.is_market(int(v.session.world_seed), tl.town_of(v, TownLife.VALLEY_SID), day) and TownFair.here_on(tl, v, day).is_empty()


func _run() -> void:
	D = TD.new(self, "town_market_day")
	var j: Dictionary = await D.boot()
	v = D.v
	_gate("MD0", bool(j.get("ok", false)), "Title -> New Journey -> Begin Journey by the buttons boots the valley", str(j))
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		vis = tl.handlers["visitors"] as TownVisitors
		v.session.surfaces.credit_coin(v.local_slot, 400)   # scaffolding: a week's beds and three stalls
		await _week()
	await D.finish()
	print("TOWN MARKET DAY: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _week() -> void:
	var seen: Dictionary = {}
	var apart := true
	for w in 20:
		var ks := TownVisitors.who(11, w)
		apart = apart and ks.size() == 3 and ks[0] != ks[1] and ks[1] != ks[2] and ks[0] != ks[2] and ks == TownVisitors.who(11, w)
		for k: String in ks:
			seen[k] = true
	_gate("MD1", apart and seen.size() == 5 and range(20).any(func(w: int) -> bool: return TownVisitors.who(11, w) != TownVisitors.who(11, 0)), "three different traders a week, all five in twenty weeks, the same for the same week")
	var at := vis.spots(tl, v)
	var clear := at.size() >= 3
	for i in at.size():
		for k in i:
			clear = clear and (at[i] as Vector3).distance_to(at[k]) >= 4.0
	# ---- an ordinary day
	while TownVisitors.is_market(int(v.session.world_seed), tl.town_of(v, TownLife.VALLEY_SID), TownLife.today(v)):
		await _night()             # some worlds open on market day: the day after is an ordinary one
	if at.size() > 0:
		await D.run_to(at[0], (at[0] as Vector3) + Vector3(0, 0, 3))
	var words := ""
	for kid: String in TownVisitors.cfg()["order"]:
		words += String(TownCatalog.kind(kid)["words"]["verb"]) + "|"
	var pr0: String = D.prompt()
	_gate("MD2", not TownVisitors.is_market(int(v.session.world_seed), tl.town_of(v, TownLife.VALLEY_SID), TownLife.today(v)) and _here().is_empty() and vis.look.is_empty()
		and not Array(words.split("|", false)).any(func(x: String) -> bool: return pr0.contains(x)), "an ordinary day: no stall, and no prompt where one would stand", pr0)
	# ---- to the eve (skip a seasonal fair day, which brings four traders and is covered by test_town_fair_day)
	var nights := 0
	while not _tomorrow() and nights < 15:
		await _night()
		nights += 1
	await _open(_inn())
	var early := String(tl.last_card.get("body", ""))
	var h0 := TownLife.hour_of(v)
	await D.click("leave")
	await D.to_dusk()
	await _open(_inn())
	var body := String(tl.last_card.get("body", ""))
	await D.click("leave")
	var names: Array = vis.on_day(tl, v, TownLife.today(v) + 1).map(func(b: Dictionary) -> String: return String(b["name"]))
	_gate("MD3", _tomorrow() and names.size() == 3 and names.all(func(n: String) -> bool: return body.contains(n)), "the evening before (%.1f h, after %d nights) the inn's card says who comes" % [TownLife.hour_of(v), nights], body.left(300))
	_gate("MD3p", h0 >= 16.0 or not early.contains("market day"), "planted: at %.1f h of that day it does not yet" % h0, early.left(80))
	# ---- market day
	await _night()
	var here := _here()
	_gate("MD4a", here.size() == 3 and clear and vis.look.size() == 3 and here.map(func(b: Dictionary) -> String: return String(b["name"])) == names,
		"market day, %.1f h: the three who were named stand on the cross, 4 m and more apart" % TownLife.hour_of(v), str(here.map(func(b: Dictionary) -> String: return "%s at %s" % [b["name"], b["pos"]])))
	for b: Dictionary in here:
		var kid := String(b["kind"])
		var pr := await _open(b)
		var card_ok := pr.contains(String(b["name"])) and String(tl.last_card.get("body", "")) != ""
		await D.click("buy")
		var row: Dictionary = (TownCatalog.kind(kid)["stock"] as Array)[0]
		var m0 := TownLife.money_of(v.session, v.local_slot)
		var got: bool = await D.click("buy:" + String(row["id"]))
		var m1 := TownLife.money_of(v.session, v.local_slot)
		await D.click("back")
		var act: Dictionary = (TownCatalog.kind(kid)["acts"] as Array)[1]
		var t0 := ValleyOrientation.visible_minute(v)
		var did: bool = await D.click("act:" + String(act["id"]))
		var took := ValleyOrientation.visible_minute(v) - t0
		await D.click("leave")
		_gate("MD4-" + kid, card_ok and got and m1 < m0 and did and absi(took - int(act["minutes"])) <= 2, "%s: named, opened, %s bought, '%s' done" % [b["name"], row["words"], act["label"]], "'%s', purse %d -> %d, %d min" % [pr, m0, m1, took])
	# ---- quick save, a purchase, quick load
	if here.size() == 3:
		var b0: Dictionary = here[0]
		var rid := String(((TownCatalog.kind(String(b0["kind"]))["stock"] as Array)[1] as Dictionary)["id"])
		await D.press(&"quick_save")
		await D.frames(30)
		var before := int((tl.state_of(v, b0)["stock"] as Dictionary)[rid])
		await _open(b0)
		await D.click("buy")
		await D.click("buy:" + rid)
		await D.click("back")
		await D.click("leave")
		var less := int((tl.state_of(v, b0)["stock"] as Dictionary)[rid])
		await D.press(&"quick_load")
		await D.frames(90)
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		vis = tl.handlers["visitors"] as TownVisitors
		_gate("MD5", less == before - 1 and int((tl.state_of(v, b0)["stock"] as Dictionary)[rid]) == before and _here().map(func(b: Dictionary) -> String: return String(b["bid"])) == here.map(func(b: Dictionary) -> String: return String(b["bid"])),
			"quick save, a purchase, quick load: the same three, the shelf as saved", "%d, %d, %d" % [before, less, int((tl.state_of(v, b0)["stock"] as Dictionary)[rid])])
	# ---- gone
	await D.to_dusk()
	await D.frames(4)
	_gate("MD6", _here().is_empty() and vis.look.is_empty(), "at %.1f h they have packed up" % TownLife.hour_of(v))
	_gate("MD6p", TownVisitors._kept_away(["siege"]) and TownVisitors._kept_away(["plague"]) and not TownVisitors._kept_away([]) and not TownVisitors._kept_away(["famine"]), "planted: a siege or a plague keeps them away, a lean year does not")
