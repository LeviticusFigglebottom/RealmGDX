extends SceneTree
## Cloud MQ (docs/cloud/mq/HAMLETS.md; the lead, 30 December: two villages may break the shape). New Journey by its buttons; the matter
## is put on a village of this country by code and closed by its end, what follows is the talk's and the counters' own.
##   HE1  an enemy he made: each day they meet the next of their lines, alone, the last for good, and nothing to choose but to go
##   HE2  where they keep a house its counter is shut to him, and no kindness mends it: riding in shuts it again
##   HE3  the one who lies on tells it another way each day, and still sells to him
##   HE4  saved and loaded he hears the same line that day, and the talk is shut still
##   HE5  planted: another of the village speaks to him as ever, and an end without an enemy shuts nothing
##   HE6  0 SCRIPT ERROR
## godot --headless --path game --script res://tests/hamlets/test_hamlet_ever.gd [-- seed=5]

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
	p = HL.new(self, "hamletever%d" % seed_val)
	if not await p.boot(seed_val):
		_gate("HE1", false, "New Journey boots")
	else:
		await p.close_all()
		ValleyOrientation.of(p.v).choose("skip")
		await p.idle(3.0)
		await _all()
	_gate("HE6", p.trap.count == 0, "no SCRIPT ERROR", p.trap.lines)
	print("HAMLET EVER seed %d: %s" % [seed_val, "PASS" if fails == 0 else "%d FAILED" % fails])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	await p.finish()
	quit(1 if fails > 0 else 0)


## The matter `id` on the first village that has an inn, ended by `e` two days ago: its run.
func _ended(id: String, e: String) -> Dictionary:
	var b := ValleyHamlets.book(p.v)
	for r: Dictionary in p.recs():
		var c := ValleyHamlets.context(p.v, String(r["hamlet_id"])).duplicate()
		if c.is_empty() or not (c["rec"]["buildings"] as Array).any(func(x: Dictionary) -> bool: return String(x.get("role", "")) == "inn"):
			continue
		c["rec"] = (c["rec"] as Dictionary).duplicate()
		c["rec"]["trade"] = HamletBook.matter(id)["trade"]
		b.runs(0).clear()
		var run := b.begin(0, c)
		if run.is_empty():
			continue
		HamletBook.close(run, e, ValleyHamlets.today(p.v) - 2)
		p.hamlets()._regard(p.v, run)
		return run
	return {}


## He speaks with `role` of the run: {text, n lines, menu ids}.
func _meets(run: Dictionary, role: String) -> Dictionary:
	var resp := {"npc": 1, "lines": [{"who": 1, "text": "Good day.", "kind": "greeting"}], "menu": ["topic:smalltalk", "topic:rumours", "farewell"].map(func(i: String) -> Dictionary: return {"id": i, "label": i})}
	resp = ValleyHamlets.decorate(p.v, 0, String(run["id"]), String(run["people"][role]["key"]), resp, true)
	return {"text": String(resp["lines"][0]["text"]), "n": (resp["lines"] as Array).size(), "menu": (resp["menu"] as Array).map(func(m: Dictionary) -> String: return m["id"])}


## The house `name` keeps in the run's village: {biz, banned}, {} for none.
func _house(run: Dictionary, name: String) -> Dictionary:
	var tl := ValleyLife.of(p.v).provider("townlife") as TownLife
	for e: Dictionary in tl.towns(p.v):
		for b: Dictionary in (e["businesses"] as Array if String((e["town"] as Dictionary).get("sid", "")) == "s" + String(run["sid"]) else []):
			if String(b.get("keeper", "")) == name:
				return {"biz": b, "banned": tl.banned(tl.state_of(p.v, b))}
	return {}


func _all() -> void:
	var run := _ended("eleven_sheep", "shorn")
	if run.is_empty():
		_gate("HE1", false, "a village with an inn")
		return
	var lines: Array = HamletBook.end_of(run)["ever"]["say"]
	var said: Array = []
	for i in 5:
		run["end_day"] = ValleyHamlets.today(p.v) - 2
		var m := _meets(run, "lender")
		said.append(m["text"])
		_gate("HE1.%d" % i, m["n"] == 1 and m["menu"] == ["farewell"] and m["text"] == HamletBook.fill(run, lines[mini(i, 2)]) and _meets(run, "lender")["text"] == m["text"], "day %d: one line, and nothing to choose but to go" % (i + 1), m)
		run["ever"][1] = int(run["ever"][1]) - 1          # (a day goes by)
	var who := String(run["people"]["lender"]["name"])
	var h := _house(run, who)
	var tl := ValleyLife.of(p.v).provider("townlife") as TownLife
	var again := {}
	var mended := false
	if not h.is_empty():
		var st := tl.state_of(p.v, h["biz"])
		tl._friend(st, 200)
		TownLifeLog.of(p.v.session).set_biz(0, String(h["biz"]["bid"]), st)
		mended = not bool(_house(run, who)["banned"])
		p.hamlets().enter(p.v, String(run["hid"]))
		again = _house(run, who)
	_gate("HE2", not h.is_empty() and bool(h["banned"]) and mended and bool(again["banned"]), "the lender's house is shut to him, and again when he rides in", [who, h.get("banned", "no house"), mended, again.get("banned", "")])
	var other := _meets(run, "shepherd")
	_gate("HE5", (other["menu"] as Array).has("topic:rumours"), "planted: the shepherd speaks to him as ever", other)
	_meets(run, "lender")
	var last := String(_meets(run, "lender")["text"])
	await p.key(KEY_F5)
	await p.frames(20)
	ValleyHamlets.book(p.v).runs(0).clear()
	await p.key(KEY_F9)
	await p.idle(4.0)
	p.v = p.launcher.get(&"active_world") as LivingValley
	run = ValleyHamlets.book(p.v).runs(0).values()[0]
	var after := _meets(run, "lender")
	_gate("HE4", after["text"] == last and after["menu"] == ["farewell"], "after a save and a load it is the same line that day", [last, after])
	run = _ended("no_driver", "sent")
	var tales: Array = []
	var sells := true
	for i in 3:
		var m := _meets(run, "trader")
		tales.append(m["text"])
		sells = sells and (m["menu"] as Array).has("topic:rumours")
		run["ever"][1] = int(run["ever"][1]) - 1
	_gate("HE3", tales[0] != tales[1] and tales[1] != tales[2] and sells and HamletBook.shut(run).is_empty(), "the trader tells it another way each day, and talks and sells", tales)
	run = _ended("black_rye", "burnt")
	_gate("HE5b", HamletBook.shut(run).is_empty() and (_meets(run, "keeper")["menu"] as Array).has("topic:rumours"), "planted: an end without an enemy shuts nothing")
