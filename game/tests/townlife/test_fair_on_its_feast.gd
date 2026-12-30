extends SceneTree
## Cloud U, AUDIT_11 row 6, played on the audit's own world (seed 2), from New Journey: "The Harvest Home Fair is over" was said on his
## first evening, and the board next morning read "Harvest Home. Tomorrow". Every morning and evening he reads the notice board and asks
## the keeper of the inn, by the interact key, until the feast's last day is past.
##   FF1  nobody speaks of the fair as over before the feast it is named for has begun
##   FF2  on the feast's first day the fair stands on the square (its traders and games), and the board or the keeper names the feast
##   FF3  that evening the fair is told as over
##   FF1p planted: by the old rule (the market day nearest the feast) this world's fair stood on another day than its feast's first
##   godot --headless --path game --script res://tests/townlife/test_fair_on_its_feast.gd

const TD := preload("res://tests/townlife/town_drive.gd")

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var fa: TownFair = null
var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _board() -> String:
	var pres: ValleyDeedsPresenter = v.deeds_presenter
	var bp := ValleyDeeds.NOTICE_BOARD_POS
	for _i in 6:
		await D.run_to(bp + Vector3(0.0, 0.0, 1.6), bp)
		await D.press(&"interact")
		await D.frames(3)
		if pres.is_card_open():
			break
		await D.click("leave")
		await D.frames(30)
	var said := str(pres._card.card().get("_spec")) if pres.is_card_open() else ""
	pres.close_card()
	await D.frames(3)
	return said


func _keeper() -> String:
	for b: Dictionary in tl.businesses(v):
		if String(b["kind"]) != "inn":
			continue
		for _i in 6:
			await D.go_to(b)
			await D.press(&"interact")
			await D.frames(2)
			if tl.card_open():
				var said := String(tl.last_card.get("body", ""))
				await D.click("leave")
				await D.frames(4)
				return said
			await D.frames(30)
	return ""


func _to_hour(h: int) -> void:
	var now := ValleyOrientation.visible_minute(v)
	ValleyOrientation.pass_minutes(v, posmod(h * 60 - now, 1440))      # scaffolding: the hours between
	await D.frames(30)


func _run() -> void:
	D = TD.new(self, "fair_on_its_feast")
	var j: Dictionary = await D.boot("", 2)
	v = D.v
	_gate("FF0", bool(j.get("ok", false)), "New Journey, seed 2")
	if bool(j.get("ok", false)):
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		fa = tl.handlers["fair"] as TownFair
		await _days()
	await D.finish()
	print("FAIR ON ITS FEAST: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 or checks < 2 else 0)


func _days() -> void:
	var d0 := TownLife.today(v)
	var f := TownFair.coming(tl, v, d0)
	var town: Dictionary = tl.town_of(v, TownLife.VALLEY_SID)
	var cid := String(v.session.call(&"settlement_culture"))
	var feast := String(f.get("name", "")).trim_suffix(" Fair")
	print("  day %d: the next fair is %s, in %d days" % [d0, str(f), int(f.get("day", d0)) - d0])
	if int(f.get("day", d0 + 99)) - d0 > 12:
		_gate("FF1", false, "this world opens near a feast with a fair", str(f))
		return
	var early: Array = []
	var on_day := {}
	while TownLife.today(v) <= int(f["day"]):
		var today := TownLife.today(v)
		for h: int in [9, 19]:
			if today == d0 and ValleyOrientation.visible_minute(v) % 1440 > h * 60:
				continue
			await _to_hour(h)
			var said := (await _board()) + " | " + (await _keeper())
			if today < int(f["day"]) and said.contains("Fair is over"):
				early.append([today, h])
			if today == int(f["day"]):
				on_day[h] = said
				if h == 9:
					on_day["stands"] = [tl.businesses(v).filter(func(b: Dictionary) -> bool: return bool(b.get("visiting", false))).size(), fa.look.size()]
		if today == int(f["day"]):
			break
		await _to_hour(6)
	_gate("FF1", early.is_empty() and on_day.has(9), "nobody calls it over before its day", str(early))
	_gate("FF2", (on_day.get("stands", [0, 0]) as Array)[0] >= 1 and (on_day["stands"] as Array)[1] == 2 and String(on_day.get(9, "")).to_lower().contains(feast.to_lower().trim_prefix("the ")),
		"on the feast's first day the fair stands, and the feast is named", "%s: %s; %s" % [feast, str(on_day.get("stands")), String(on_day.get(9, "")).left(400)])
	_gate("FF3", String(on_day.get(19, "")).contains("over"), "that evening it is over", String(on_day.get(19, "")).left(300))
	TownFair.planted_market = true
	var old: Array = TownFair._work_out_year(int(v.session.world_seed), town, cid, int(f["day"]))
	TownFair.planted_market = false
	var was: Array = old.filter(func(x: Dictionary) -> bool: return int(x["season"]) == int(f["season"]))
	_gate("FF1p", not was.is_empty() and int(was[0]["day"]) != int(f["day"]), "planted: by the old rule it stood on another day", "%s, the feast's first is %d" % [str(was), int(f["day"])])
