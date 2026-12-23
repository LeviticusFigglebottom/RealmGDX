extends "res://tests/townlife/test_town_three_days.gd"
## Cloud CT (INBOX 19:10 ET, item 3): two crisis matters lived from the keeper's telling to their end, by player commands
## (town_drive.gd says what is one), each about a crisis the Chronicle itself has in that town.
##
## The journey: New Journey with the realm card "Shattered Provinces", seed 5, and the country's two rules.
##   the torn notice   unrest. Nobody writes it in: on the day the journey begins the Chronicle has it in two of the three towns.
##   the burnt row     fire, in the quiet town. THE TEST LIGHTS IT, with the Chronicle's own debug_ignite: no player command
##                     burns a town down at a given hour. From there on it is the Chronicle's fire and the Chronicle's rebuilding.
## Time passes by the inn's bed. Twice the Chronicle is advanced directly, and nowhere else: hour by hour after the fire is
## lit until the town has it (at most six), and in the last part (CM8) day by day until the town is built up again.
##
##   CM0  the journey boots; a town has a crisis from the world, another has none and an inn
##   CM1  before: the quiet town tells of something else, which needs no crisis
##   CM2  the fire is lit: that town tells of the burnt row now; the town without a fire does not
##   CM2p planted: the same town, its fire taken out of this hour's reading, does not tell of it
##   CM3  day 1, both towns: the keeper tells it, a side is taken; the second beat cannot be had the same day
##   CM4  quick save after the first side, another thing done, quick load: the side is as it was taken
##   CM5  day 2, both towns: the second person's choice costs what it says
##   CM6  day 3, both towns: the third tells how it came out in the data's words; what the mark says is on the town
##   CM7  each is told of when asked about the town; the matter rests
##   CM8  (test_town_crisis_over.gd, a journey of its own: with the country on every quick load keeps some 400 MB, see
##        probe_quickload_memory.gd) the crisis ends half way: a side is taken, the Chronicle runs on until the row is
##        rebuilt; the second person says it is over, asks nothing, takes nothing, and the matter ends there
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_crisis_matters.gd   (full profile, 15-30 min)


var halfway := false      # test_town_crisis_over: only the crisis that ends half way


func _entry_of(sid: String) -> Dictionary:
	for e: Dictionary in tl.towns(v):
		if String((e["town"] as Dictionary)["sid"]) == sid:
			return e
	return {}


## Beds at the inn until it is morning.
func _to_morning(inn: Dictionary) -> bool:
	var t0 := TownLife.now_min(v)
	for _i in 4:
		var n := 0
		while tl.no_bed(v) != "" and n < 400:   # beds are let from dusk: until then the player waits about, no keys
			await D.frames(120)
			n += 1
		await _wait_open(inn)
		await _sleep(inn)
		if TownLife.now_min(v) > t0 + 60.0 and TownLife.hour_of(v) >= 5.5 and TownLife.hour_of(v) < 12.0:
			return true
	return false


func _walk_to(e: Dictionary) -> void:
	var c: Vector2 = (e["town"] as Dictionary)["centre"]
	await D.run_to(LJ.ground(v, Vector3(c.x, 0.0, c.y)))


func _people(sid: String) -> Dictionary:
	var on := tm.state(tl, v, sid)
	var out := {"id": String(on.get("id", ""))}
	for r: String in ["teller", "stepper", "ender"]:
		out[r] = tl.business(v, String(on.get(r, "")))
	return out


## The keeper tells it and the first side is taken: {told, went, side, refused}.
func _tell(sid: String, who: Dictionary) -> Dictionary:
	var out := {"told": "", "went": "", "ok": false}
	await _wait_open(who["teller"])
	if await _open(who["teller"]) and await D.click(_row("matter:tell:%s" % sid)):
		out["told"] = String(tl.last_outcome.get("text", ""))
		out["ok"] = await D.click(_row("matter:tell:%s:" % sid))
		out["went"] = String(tl.last_outcome.get("text", ""))
	await _leave()
	out["ok"] = bool(out["ok"]) and String(tm.record(tl, v, sid).get("stage", "")) == "taken" and tm.beats_at(tl, v, who["stepper"]).is_empty()
	return out


## The second person's choice `want`: {ok, asked, paid, cost}.
func _step(sid: String, who: Dictionary, want: String) -> Dictionary:
	var out := {"ok": false, "asked": "", "paid": -1, "cost": 0}
	for c: Dictionary in ((TownMatter.matter(String(who["id"]))["step"] as Dictionary)["choices"] as Array):
		if String(c["id"]) == want:
			out["cost"] = int(c.get("cost", 0))
	await _wait_open(who["stepper"])
	if await _open(who["stepper"]) and await D.click(_row("matter:step:%s" % sid)):
		out["asked"] = String(tl.last_outcome.get("text", ""))
		var before := TownLife.money_of(v.session, v.local_slot)
		if await D.click("matter:step:%s:%s" % [sid, want]):
			out["paid"] = before - TownLife.money_of(v.session, v.local_slot)
			out["ok"] = bool(tl.last_outcome.get("ok", false))
	await _leave()
	out["ok"] = bool(out["ok"]) and int(out["paid"]) == int(out["cost"]) and String(tm.record(tl, v, sid).get("stage", "")) == "stepped"
	return out


## How it came out, held against the data: the words, the mark's prices and friendships on the town's businesses.
func _finish(e: Dictionary, who: Dictionary, choice: String) -> Dictionary:
	var sid := String((e["town"] as Dictionary)["sid"])
	var out := {"ok": false, "text": "", "why": "", "about": ""}
	await _wait_open(who["ender"])
	var friends := {}
	for b: Dictionary in (e["businesses"] as Array):
		friends[String(b["bid"])] = int(tl.state_of(v, b)["friend"])
	if await _open(who["ender"]) and await D.click(_row("matter:end:%s" % sid)):
		out["text"] = String(tl.last_outcome.get("text", ""))
	var won: Variant = tl.last_outcome.get("won", null)
	await _leave()
	if not (won is bool):
		out["why"] = "no outcome"
		return out
	var row: Dictionary = (((TownMatter.matter(String(who["id"]))["end"] as Dictionary)["outcomes"] as Dictionary)[choice] as Dictionary)["win" if won else "lose"]
	var why: Array = []
	var tail := String(row["text"]).get_slice("}", String(row["text"]).get_slice_count("}") - 1)   # after its last {name}
	if not String(out["text"]).ends_with(tail) or String(out["text"]).contains("{"):
		why.append("words")
	var mark: Dictionary = row["mark"]
	var felt := 0
	for b: Dictionary in (e["businesses"] as Array):
		var k := String(b["kind"])
		var want_bp := int((mark.get("prices", {}) as Dictionary).get(k, (mark.get("prices", {}) as Dictionary).get("*", 0)))
		if tm.price_bp(tl, v, b) != want_bp:
			why.append("%s prices %d, not %d" % [k, tm.price_bp(tl, v, b), want_bp])
		var want_fr := int((mark.get("friends", {}) as Dictionary).get(k, 0))
		if String(b["bid"]) != String((who["ender"] as Dictionary)["bid"]) and int(tl.state_of(v, b)["friend"]) - int(friends[String(b["bid"])]) != want_fr:
			why.append("%s friendship moved %d, not %d" % [k, int(tl.state_of(v, b)["friend"]) - int(friends[String(b["bid"])]), want_fr])
		felt += int(want_bp != 0 or want_fr != 0)
	out["about"] = TownModel.fill(String(mark["about"]), {"town": String((e["town"] as Dictionary)["name"])})
	out["why"] = ", ".join(PackedStringArray(why)) if not why.is_empty() else "%s; %d keepers feel it" % ["well" if won else "badly", felt]
	out["ok"] = why.is_empty()
	return out


func _said_of(b: Dictionary) -> Array:
	var lines: Array = []
	await _wait_open(b)
	if await _open(b) and await D.click("about:town"):
		lines = tl.last_outcome.get("lines", [])
		await D.click("back")
	await _leave()
	return lines


func _run() -> void:
	D = TD.new(self, "town_crisis_matters")
	var j: Dictionary = await D.boot("", SEED, {"preset": "shattered_provinces"}.merged(TD.COUNTRY))
	v = D.v
	var quiet: Dictionary = {}
	var hard: Dictionary = {}
	if bool(j.get("ok", false)):
		var orient := ValleyOrientation.of(v)
		if orient != null and orient.has_method(&"choose"):
			orient.choose("skip")
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		tm = tl.handlers["matter"] as TownMatter
		for e: Dictionary in tl.towns(v):
			var t: Dictionary = e["town"]
			if not bool(t.get("own_people", false)):
				continue
			var cr := tl.crises_at(v, String(t["sid"]))
			var need: Array = (TownMatter.matter(String(tm.state(tl, v, String(t["sid"])).get("id", ""))).get("needs", {}) as Dictionary).get("crises_any", []) as Array
			print("  %s: crises %s, tells of %s" % [t["name"], str(cr), tm.state(tl, v, String(t["sid"])).get("id", "-")])
			if cr.is_empty() and D.kinds_of(e).has("inn") and quiet.is_empty():
				quiet = e
			elif hard.is_empty() and cr.any(func(c: String) -> bool: return c in need):
				hard = e
	_gate("CM0", bool(j.get("preset_button", false)) and not quiet.is_empty() and not hard.is_empty(),
		"in the Shattered Provinces a town has its own crisis on the first day, and another is quiet", str(j))
	if quiet.is_empty() or hard.is_empty():
		await _end_run()
		return
	var s := v.session
	var qs := String((quiet["town"] as Dictionary)["sid"])
	var hs := String((hard["town"] as Dictionary)["sid"])
	var qn := String((quiet["town"] as Dictionary)["name"])
	var hn := String((hard["town"] as Dictionary)["name"])
	var inn: Dictionary = D.kinds_of(quiet)["inn"]
	s.surfaces.credit_coin(v.local_slot, 250)   # scaffolding: a week's beds and the matters' costs (the purse is not what is tested)
	await _walk_to(quiet)
	var ok1 := await _to_morning(inn)
	# ---- before the fire
	var q0 := String(tm.state(tl, v, qs).get("id", ""))
	var needs0: Dictionary = TownMatter.matter(q0).get("needs", {}) as Dictionary
	_gate("CM1", ok1 and q0 != "" and not needs0.has("crises_any") and tl.crises_at(v, qs).is_empty(), "%s is at peace and tells of '%s', which needs no crisis" % [qn, q0])
	# ---- the fire
	var qid := int((quiet["town"] as Dictionary)["settlement_id"])
	var lit := bool(s.chronicle.call(&"debug_ignite", qid, 60, 0))
	var hours := 0
	while hours < 6 and not tl.crises_at(v, qs).has("fire"):
		s.chronicle.call(&"run_to_tick", int(s.chronicle.call(&"get_tick")) + 60)
		hours += 1
	var q1 := String(tm.state(tl, v, qs).get("id", ""))
	var h1 := String(tm.state(tl, v, hs).get("id", ""))
	_gate("CM2", lit and tl.crises_at(v, qs).has("fire") and "fire" in (TownMatter.matter(q1).get("needs", {}) as Dictionary).get("crises_any", []) and h1 != q1,
		"%d hours after the fire %s tells of '%s'; %s, which has %s, of '%s'" % [hours, qn, q1, hn, str(tl.crises_at(v, hs)), h1])
	var keep: Array = (tl._crises[qs] as Array).duplicate()
	tl._crises[qs] = []
	var q_none := String(tm.state(tl, v, qs).get("id", ""))
	tl._crises[qs] = keep
	_gate("CM2p", q_none != q1, "planted: with its fire taken out of this hour's reading %s tells of '%s' instead" % [qn, q_none])
	# ---- day 1
	var qw := _people(qs)
	var hw := _people(hs)
	print("  %s: %s, %s, %s; %s: %s, %s, %s" % [q1, qw["teller"]["name"], qw["stepper"]["name"], qw["ender"]["name"], h1, hw["teller"]["name"], hw["stepper"]["name"], hw["ender"]["name"]])
	var t1 := await _tell(qs, qw)
	_gate("CM3a", bool(t1["ok"]) and not String(t1["told"]).contains("{") and String(t1["went"]).contains(String(qw["stepper"]["name"])),
		"day %d: %s tells of the fire's matter and a side is taken; its next beat is refused today" % [TownLife.today(v), qw["teller"]["name"]], String(t1["told"]).left(150))
	if halfway:
		await _crisis_over(quiet, qw, q1)
		await _end_run()
		return
	var saved := RealmRng.canonical_json(tm.record(tl, v, qs))
	await D.press(&"quick_save")
	await D.frames(6)
	tm.record(tl, v, qs)["side"] = "spoilt"
	var spoilt := RealmRng.canonical_json(tm.record(tl, v, qs)) != saved
	await _reload()
	_gate("CM4", spoilt and RealmRng.canonical_json(tm.record(tl, v, qs)) == saved and tl.crises_at(v, qs).has("fire"),
		"quick save, something else, quick load: the side is as it was taken, and the town still has its fire")
	quiet = _entry_of(qs)
	hard = _entry_of(hs)
	await _walk_to(hard)
	var t2 := await _tell(hs, hw)
	_gate("CM3b", bool(t2["ok"]) and not String(t2["told"]).contains("{"), "day %d: in %s, %s tells of its own matter ('%s') and a side is taken" % [TownLife.today(v), hn, hw["teller"]["name"], h1], String(t2["told"]).left(150))
	await _walk_to(quiet)
	var ok2 := await _to_morning(inn)
	# ---- day 2
	var c1 := await _step(qs, qw, "bid")
	_gate("CM5a", ok2 and bool(c1["ok"]) and int(c1["cost"]) > 0, "day %d: %s asks something, and it costs the %d it says" % [TownLife.today(v), qw["stepper"]["name"], c1["cost"]], "paid %d; %s" % [c1["paid"], String(c1["asked"]).left(120)])
	await _walk_to(hard)
	var want_h := ""
	for c: Dictionary in ((TownMatter.matter(h1)["step"] as Dictionary)["choices"] as Array):
		if int(c.get("cost", 0)) > 0:
			want_h = String(c["id"])
	var c2 := await _step(hs, hw, want_h)
	_gate("CM5b", bool(c2["ok"]) and int(c2["cost"]) > 0, "day %d: %s asks something, and it costs the %d it says" % [TownLife.today(v), hw["stepper"]["name"], c2["cost"]], "paid %d; %s" % [c2["paid"], String(c2["asked"]).left(120)])
	await _walk_to(quiet)
	var ok3 := await _to_morning(inn)
	# ---- day 3
	var f1 := await _finish(quiet, qw, "bid")
	_gate("CM6a", ok3 and bool(f1["ok"]), "day %d: %s tells how the burnt row came out; the mark is on %s" % [TownLife.today(v), qw["ender"]["name"], qn], "%s | %s" % [f1["why"], String(f1["text"]).left(150)])
	var said1 := await _said_of(inn)
	await _walk_to(hard)
	var f2 := await _finish(hard, hw, want_h)
	_gate("CM6b", bool(f2["ok"]), "day %d: %s tells how '%s' came out; the mark is on %s" % [TownLife.today(v), hw["ender"]["name"], h1, hn], "%s | %s" % [f2["why"], String(f2["text"]).left(150)])
	var said2 := await _said_of(hw["ender"])
	_gate("CM7", said1.has(f1["about"]) and said2.has(f2["about"]) and String(tm.state(tl, v, qs)["stage"]) == "" and String(tm.state(tl, v, hs)["stage"]) == "",
		"both towns speak of it when asked, and rest", "%s | %s" % [f1["about"], f2["about"]])
	await _end_run()


## CM8: the Chronicle runs on, day by day, until it has built the row up again; then the second person is asked.
func _crisis_over(quiet: Dictionary, qw: Dictionary, q1: String) -> void:
	var qs := String((quiet["town"] as Dictionary)["sid"])
	var days := 0
	while days < TownMatter.setting("wait_days", 7) and tl.crises_at(v, qs).has("fire"):
		v.session.chronicle.call(&"advance_days", 1)
		days += 1
	var ended := not tl.crises_at(v, qs).has("fire")
	await _wait_open(qw["stepper"])
	var text := ""
	var m0 := TownLife.money_of(v.session, v.local_slot)
	var rows := 0
	if await _open(qw["stepper"]) and await D.click(_row("matter:step:%s" % qs)):
		text = String(tl.last_outcome.get("text", ""))
		rows = Array(D.card_ids()).filter(func(id: String) -> bool: return id.begins_with("matter:")).size()
	await _leave()
	var od: Dictionary = TownMatter.matter(q1).get("over", {}) as Dictionary
	_gate("CM8", ended and text.ends_with(String(od.get("text", "?")).get_slice("}", String(od.get("text", "?")).get_slice_count("}") - 1)) and not text.contains("{") and rows == 0
			and TownLife.money_of(v.session, v.local_slot) == m0 and String(tm.record(tl, v, qs)["stage"]) == "" and String(tm.record(tl, v, qs)["last"]) == q1,
		"%d days on the row is built up: %s says so, asks nothing, and the matter ends there" % [days, qw["stepper"]["name"]], "fire over: %s; %s" % [str(ended), text.left(200)])


func _reload() -> void:
	await D.press(&"quick_load")
	await D.frames(40)
	v = D.launcher.active_world as LivingValley if D.launcher.active_world is LivingValley else v
	D.v = v
	tl = ValleyLife.of(v).provider("townlife") as TownLife
	tm = tl.handlers["matter"] as TownMatter


func _end_run() -> void:
	print("TOWN CRISIS MATTERS: %d/%d passed" % [checks - fails, checks])
	if D != null:
		D.finish()
		await D.frames(4)
	quit(0 if fails == 0 else 1)
