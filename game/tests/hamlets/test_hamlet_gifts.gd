extends SceneTree
## Cloud MQ (docs/cloud/mq/HAMLETS.md; the lead, AUDIT_11: "one village matter of three puts something into his hand"). New Journey by its
## buttons; the matters are put on the villages of this country by code and closed by their ends, the word a week later is the talk's own.
##   HG1  three matters of the villages' seven thank with a thing at one end at least, and one of a kind for each
##   HG2  whoever thanks says the words that go with the thing; it is in his pack, called after who made it, or the bed is his; no coin
##   HG3  a second bed cannot be given: then it is the coin, and the words for the coin (and so where a village has no inn)
##   HG4  saved and loaded: the thing and the bed are his still, and nobody thanks him twice
##   HG5  planted: with coin alone, as it was, no thing is given
##   HG6  0 SCRIPT ERROR
## godot --headless --path game --script res://tests/hamlets/test_hamlet_gifts.gd [-- seed=5]

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")

var p: Object = null
var seed_val := 5
var fails := 0
var checks := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, more: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s%s" % ["ok  " if ok else "FAIL", id, what, "" if str(more) == "" else "  [" + str(more).left(1100) + "]"])


func _run() -> void:
	p = HL.new(self, "hamletgifts%d" % seed_val)
	if not await p.boot(seed_val):
		_gate("HG1", false, "New Journey boots")
	else:
		await p.close_all()
		ValleyOrientation.of(p.v).choose("skip")
		await p.idle(3.0)
		await _all()
	_gate("HG6", p.trap.count == 0, "no SCRIPT ERROR", p.trap.lines)
	print("HAMLET GIFTS seed %d: %s" % [seed_val, "PASS" if fails == 0 else "%d FAILED" % fails])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)


## A village that has an inn next door or at home, for `gift`; its context with the trade of matter `m`.
func _ctx(m: Dictionary, gift: Dictionary) -> Dictionary:
	var tl := ValleyLife.of(p.v).provider("townlife") as TownLife
	for r: Dictionary in p.recs():
		var c := ValleyHamlets.context(p.v, String(r["hamlet_id"])).duplicate()
		var where: Dictionary = c["other"]["rec"] if String(gift.get("in", "here")) == "other" else c["rec"]
		if String(gift["id"]) == "bed" and TownSavedFor.house_of(tl, p.v, "s%d" % int(where["settlement_id"]), "bed").is_empty():
			continue
		c["rec"] = (c["rec"] as Dictionary).duplicate()
		c["rec"]["trade"] = m["trade"]
		return c
	return {}


func _items() -> Array:
	return p.v.session.m9_world.item_ledger.list_items(p.v.local_slot).map(func(it: ItemModel) -> String: return it.display_name)


## The matter `m` ended by `e` a week ago, and whoever has the word for him says it: {run, w, lines, coin, items, spoke}.
func _thanked(m: Dictionary, e: String) -> Dictionary:
	var week: Dictionary = m["ends"][e]["week"]
	var ctx := _ctx(m, week["gift"])
	if ctx.is_empty():
		return {}
	ctx["hid"] = String(ctx["rec"]["hamlet_id"])
	var b := ValleyHamlets.book(p.v)
	b.runs(0).clear()
	var run := b.begin(0, ctx)
	HamletBook.close(run, e, ValleyHamlets.today(p.v) - int(HamletBook.rule("after_days")))
	var w := HamletBook.after(run, ValleyHamlets.today(p.v))
	var had := _items()
	var purse: int = p.purse()
	var lines: Array = []
	var spoke: bool = p.hamlets()._speaks_of_it(p.v, run, String(run["id"]), String(run["people"][String(week["who"])]["key"]), ValleyHamlets.today(p.v), lines, 1)
	var got := _items()
	for n: String in had:
		got.erase(n)
	return {"run": run, "w": w, "text": String((lines[0] as Dictionary)["text"]) if not lines.is_empty() else "", "coin": p.purse() - purse, "items": got, "spoke": spoke}


func _all() -> void:
	var with := {}
	var rows: Array = []
	for m: Dictionary in HamletBook.data()["matters"]:
		for e: String in m["ends"]:
			if (m["ends"][e]["week"] as Dictionary).has("gift"):
				with[String(m["id"])] = true
				rows.append([m, e])
	_gate("HG1", with.size() == 3, "three matters thank with a thing", with.keys())
	var bad: Array = []
	var seen: Array = []
	var bed: Array = []
	for r: Array in rows:
		var g: Dictionary = r[0]["ends"][r[1]]["week"]["gift"]
		var t := _thanked(r[0], r[1])
		var sid := "s%d" % int((t["w"]["gift"] as Dictionary)["sid"]) if not t.is_empty() else ""
		var what := "%s.%s" % [r[0]["id"], r[1]]
		if t.is_empty() or not bool(t["spoke"]) or String(t["text"]) != String(t["w"]["gift"]["say"]) or int(t["coin"]) != 0 or String(t["text"]).contains("{"):
			bad.append([what, t.get("text", "no village"), t.get("coin", 0)])
		elif String(g["id"]) == "bed":
			bed = r
			if not TownSavedFor.has(p.v, sid, "bed") or String(t["run"]["got"]) == "":
				bad.append([what, "no bed", t["run"].get("got", "")])
		elif (t["items"] as Array).size() != 1 or String(t["run"]["got"]) != String(t["items"][0]) or (g.has("by") and not String(t["items"][0]).contains(String(t["w"]["gift"]["by"]))):
			bad.append([what, t["items"], t["run"].get("got", "")])
		if not t.is_empty():
			seen.append([what, t["run"].get("got", "")])
	_gate("HG2", bad.is_empty() and seen.size() == rows.size(), "each thing is given with its own words, and no coin", [seen, bad])
	var again := _thanked(bed[0], bed[1])
	_gate("HG3", String(again["text"]) == String(again["w"]["say"]) and int(again["coin"]) == int(again["w"]["give"]) and int(again["coin"]) > 0 and String(again["run"].get("got", "")) == "", "a second bed: the coin, and the words for it", [again["text"], again["coin"]])
	var items := _items()
	var beds: int = (TownSavedFor._rec(p.v)["own"] as Dictionary).size()
	await p.key(KEY_F5)
	await p.frames(20)
	(TownSavedFor._rec(p.v)["own"] as Dictionary).clear()
	await p.key(KEY_F9)
	await p.idle(4.0)
	p.v = p.launcher.get(&"active_world") as LivingValley
	var run: Dictionary = ValleyHamlets.book(p.v).runs(0).values()[0]
	_gate("HG4", _items() == items and beds == 1 and (TownSavedFor._rec(p.v)["own"] as Dictionary).size() == 1 and String(run["state"]) == "said" and HamletBook.after(run, ValleyHamlets.today(p.v)).is_empty(), "after a save and a load they are his, and it is said once", [items.size(), beds, run["state"]])
	ValleyHamlets.planted_coin_only = true
	var plain := _thanked(rows[0][0], rows[0][1])
	ValleyHamlets.planted_coin_only = false
	_gate("HG5", (plain["items"] as Array).is_empty() and int(plain["coin"]) > 0, "planted: with coin alone nothing is given", [plain["items"], plain["coin"]])
