extends SceneTree
## Cloud CT ("let a stranger live three days in a town: what is there to do on day three that was not there on day
## one?", docs/cloud/ct/TOWNS.md section 7). From New Journey with the country on (seed 7 and the two rules of
## test_town_towns_journey), by player commands (town_drive.gd says what is one): the stranger walks to a town, takes
## a bed, and lives three days: every morning and through the day at every door that is open, reading the card. On the
## first day a keeper is asked about the town and tells what the matter is, and a side is taken; on the second the
## next person asks something of him; on the third he hears how it came out, and the town shows it.
##
##   TD0  boots with the country; the place (first argument `place=village|town|city`, default village) is there
##   TD1  day 1: "Ask about <town>" points at the teller, whose card has the matter; a side is taken; the journal has it
##   TD2  the next beat cannot be had the same day (planted: asked of the part directly, it is refused)
##   TD3  day 2: the second person has the choice, and it costs what it says
##   TD4  day 3: the third tells how it came out; the mark is on the town (what keepers say; prices where it says so)
##   TD5  what was on offer on days 1, 2 and 3 is listed: day 3 has at least three things that day 1 had not
##   TD5b the matter's second beat is first on offer on day 2, and its end on day 3
##   TD6  a keeper visited on three days keeps the usual back, at half its price, once a day
##   TD7  the matter rests after its end; quick save, quick load: the record and the mark are as saved
##   TD8  the other towns of the country have a matter of their own, each another one
##
## Run: godot --headless --path game --script res://tests/townlife/test_town_three_days.gd [-- place=town]

const LJ := preload("res://tests/life/life_journey.gd")
const TD := preload("res://tests/townlife/town_drive.gd")
const SEED := 7
const DOORS := 8        # at most this many doors a day (a city has thirty)

var D: RefCounted = null
var v: LivingValley = null
var tl: TownLife = null
var tm: TownMatter = null
var checks := 0
var fails := 0
var offers: Array = [{}, {}, {}, {}]     # by day: "shop: row" -> true


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## Waits by the door, no keys, until it is open (at most about a day).
func _wait_open(b: Dictionary) -> bool:
	var n := 0
	while not tl.is_open_now(v, b) and n < 720:   # up to some 14 valley hours: 240 gave up at 11.9 h at a tavern that opens at 12
		await D.frames(120)
		n += 1
	return tl.is_open_now(v, b)


## Walks to `b` and opens its card with the key.
func _open(b: Dictionary) -> bool:
	await D.go_to(b)
	await D.press(&"interact")
	await D.frames(2)
	var ok := tl.card_open() and String(tl.last_card.get("title", "")).contains(String(b["name"]))
	if not ok:
		print("  [no card at %s: prompt '%s', up: %s, rows %s, at %.1f h]" % [b["name"], v.interact_prompt(),
			str(v.hud_orchestrator.get_active_suppression_reasons()), str(D.card_ids()).left(200), TownLife.hour_of(v)])
	return ok


func _leave() -> void:
	if tl.card_open():
		await D.click("leave")


## Reads the open card into the day's list. A row's words are kept without their numbers (a price moves by itself).
func _note(day_i: int, b: Dictionary) -> void:
	var rx := RegEx.create_from_string("\\(?\\d[\\d,]*\\)?")
	for c: Dictionary in (tl.last_card.get("choices", []) as Array):
		if String(c["id"]) in ["leave", "back", "buy", "sell"] or not bool(c["enabled"]):
			continue
		(offers[day_i] as Dictionary)["%s: %s" % [b["name"], rx.sub(String(c["text"]), "#", true)]] = true


func _row(prefix: String) -> String:
	for id: String in D.card_ids():
		if id.begins_with(prefix):
			return id
	return ""


## Goes round the doors, reading each card that opens.
func _round(day_i: int, bs: Array) -> void:
	for b: Dictionary in bs:
		if tl.is_open_now(v, b) and await _open(b):
			_note(day_i, b)
			await _leave()


func _sleep(inn: Dictionary) -> bool:
	if not await D.to_dusk():
		return false
	var t0 := TownLife.now_min(v)
	if not await _open(inn):
		return false
	await D.click("beds")
	for id: String in D.card_ids():
		if id.begins_with("buy:") and (TownModel.row_of(inn, id.substr(4)).get("use", {}) as Dictionary).has("sleep") and await D.click(id):
			break
	await D.click("back")
	await _leave()
	await D.frames(4)
	print("  slept from day %d %.1f h to day %d %.1f h; purse %d; %s" % [floori(t0 / 1440.0), fmod(t0 / 60.0, 24.0), TownLife.today(v), TownLife.hour_of(v),
		TownLife.money_of(v.session, v.local_slot), String(tl.last_outcome.get("text", ""))])
	return TownLife.now_min(v) > t0 + 240.0


## Until the next day's morning (a bed taken after midnight ends the same day: then the next night too).
func _night(inn: Dictionary) -> bool:
	var day := TownLife.today(v)
	for _i in 3:
		if TownLife.today(v) == day and not await _sleep(inn):
			return false
	return TownLife.today(v) == day + 1


func _run() -> void:
	var want := "village"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("place="):
			want = a.get_slice("=", 1)
	D = TD.new(self, "town_three_days")
	var j: Dictionary = await D.boot("", SEED, TD.COUNTRY)
	v = D.v
	var place: Dictionary = {}
	if bool(j.get("ok", false)):
		var orient := ValleyOrientation.of(v)
		if orient != null and orient.has_method(&"choose"):
			orient.choose("skip")
		tl = ValleyLife.of(v).provider("townlife") as TownLife
		tm = tl.handlers["matter"] as TownMatter
		for e: Dictionary in tl.towns(v):
			if bool((e["town"] as Dictionary).get("own_people", false)) and String((e["town"] as Dictionary)["tier"]) == want and place.is_empty():
				place = e
	_gate("TD0", not place.is_empty(), "New Journey boots with the country, and it has a %s" % want, str(j))
	if place.is_empty():
		await _end_run()
		return
	var s := v.session
	var slot := v.local_slot
	var town: Dictionary = place["town"]
	var sid := String(town["sid"])
	var bs: Array = place["businesses"]
	var inn: Dictionary = {}
	for b: Dictionary in bs:
		if String(b["kind"]) == "inn":
			inn = b
	s.surfaces.credit_coin(slot, 150)   # scaffolding: three nights' beds and a day's outlay (the purse is not what is tested)
	print("  %s (%s, %s), %d businesses, purse %d" % [town["name"], town["tier"], town["culture"], bs.size(), TownLife.money_of(s, slot)])
	var c2: Vector2 = town["centre"]
	await D.run_to(LJ.ground(v, Vector3(c2.x, 0.0, c2.y)))
	# ---- TD8 first, while nothing is taken: each town its own matter
	var others: Array = []
	for e: Dictionary in tl.towns(v):
		var tw: Dictionary = e["town"]
		if bool(tw.get("own_people", false)):
			others.append("%s: %s" % [tw["name"], tm.state(tl, v, String(tw["sid"])).get("id", "-")])
	# ---- the first night
	_gate("TD0b", not inn.is_empty() and await _sleep(inn), "a bed at the inn the first night; awake at %.1f h" % TownLife.hour_of(v))
	var on := tm.state(tl, v, sid).duplicate()
	var teller := tl.business(v, String(on.get("teller", "")))
	var stepper := tl.business(v, String(on.get("stepper", "")))
	var ender := tl.business(v, String(on.get("ender", "")))
	print("  the matter: %s; %s, %s, %s" % [on.get("id", "-"), teller.get("name", "-"), stepper.get("name", "-"), ender.get("name", "-")])
	if teller.is_empty():
		_gate("TD1", false, "the town has a matter")
		await _end_run()
		return
	# The day's round: the matter's people and the inn first, then the nearest others.
	var doors: Array = []
	for b: Dictionary in [inn, teller, stepper, ender] + bs:
		if String(b["sid"]) == sid and not doors.any(func(x: Dictionary) -> bool: return x["bid"] == b["bid"]) and doors.size() < DOORS:
			doors.append(b)
	# ---- day 1
	var d1 := TownLife.today(v)
	await _wait_open(teller)
	await _round(1, doors)
	var asked: Array = []
	if await _open(inn) and await D.click("about:town"):
		asked = tl.last_outcome.get("lines", [])
		await D.click("back")
	await _leave()
	var points := asked.any(func(l: String) -> bool: return l.contains(String(teller["keeper"])) and l.contains(String(teller["name"])))
	await _wait_open(teller)
	var told := ""
	var took := false
	if await _open(teller):
		_note(1, teller)
		if await D.click(_row("matter:tell:")):
			told = String(tl.last_outcome.get("text", ""))
			took = await D.click(_row("matter:tell:%s:" % sid))
	var went := String(tl.last_outcome.get("text", ""))
	await _leave()
	var stage1 := String(tm.record(tl, v, sid).get("stage", ""))
	_gate("TD1", points and told != "" and not told.contains("{") and took and stage1 == "taken" and went.contains(String(stepper["name"])),
		"day 1: asked about %s, sent to %s; the matter is told and a side taken" % [town["name"], teller["name"]], told.left(160) + " | " + went)
	var refused := tm.choose(tl, v, stepper, "matter:step:%s:%s" % [sid, "x"])
	_gate("TD2", tm.beats_at(tl, v, stepper).is_empty() and not bool(refused.get("ok", true)), "planted: the next beat asked for the same day is refused")
	_gate("TD2b", await _night(inn) and TownLife.today(v) == d1 + 1, "the second night")
	# ---- day 2
	await _round(2, doors)
	await _wait_open(stepper)
	var cost_ok := false
	var asked2 := ""
	var chose := ""
	if await _open(stepper):
		_note(2, stepper)
		if await D.click(_row("matter:step:")):
			asked2 = String(tl.last_outcome.get("text", ""))
			var m := TownMatter.matter(String(on["id"]))
			for c: Dictionary in ((m["step"] as Dictionary)["choices"] as Array):
				var cid := "matter:step:%s:%s" % [sid, c["id"]]
				var before := TownLife.money_of(s, slot)
				if chose == "" and await D.click(cid) and bool(tl.last_outcome.get("ok", false)):
					chose = String(c["id"])
					cost_ok = before - TownLife.money_of(s, slot) == int(c.get("cost", 0))
	await _leave()
	_gate("TD3", asked2 != "" and not asked2.contains("{") and chose != "" and cost_ok and String(tm.record(tl, v, sid)["stage"]) == "stepped",
		"day 2: %s asks something of the stranger; he chose '%s'" % [stepper["name"], chose], asked2.left(160))
	_gate("TD3b", await _night(inn) and TownLife.today(v) == d1 + 2, "the third night")
	# ---- day 3
	await _wait_open(ender)
	await _round(3, doors)
	var came := ""
	var won: Variant = null
	if await _open(ender):
		_note(3, ender)
		if await D.click(_row("matter:end:")):
			came = String(tl.last_outcome.get("text", ""))
			won = tl.last_outcome.get("won", null)
	await _leave()
	var rec := tm.record(tl, v, sid)
	var said3: Array = []
	if await _open(inn) and await D.click("about:town"):
		said3 = tl.last_outcome.get("lines", [])
		await D.click("back")
	await _leave()
	var mark: Dictionary = rec.get("mark", {})
	var felt := (mark.get("prices", {}) as Dictionary).is_empty()
	for b: Dictionary in bs:
		felt = felt or tm.price_bp(tl, v, b) != 0
	_gate("TD4", came != "" and not came.contains("{") and won != null and said3.has(String(mark.get("about", "-"))) and String(rec["last"]) == String(on["id"]),
		"day 3: %s tells how it came out (%s); %s speaks of it" % [ender["name"], "well" if won == true else "badly", town["name"]], "%s | %s | prices %s" % [came.left(160), mark.get("about", ""), str(mark.get("prices", {}))])
	_gate("TD4b", felt or not bs.any(func(b: Dictionary) -> bool: return (mark.get("prices", {}) as Dictionary).has(String(b["kind"]))), "where the mark names prices, a shop of the town has them")
	# ---- the three lists
	for di in [1, 2, 3]:
		print("  -- on offer on day %d (%d):" % [di, (offers[di] as Dictionary).size()])
		for k: String in (offers[di] as Dictionary).keys():
			if di == 1 or not (offers[di - 1] as Dictionary).has(k):
				print("     %s%s" % ["" if di == 1 else "new: ", k])
	var read1: Dictionary = {}   # only at doors read on day 1 too: a shop that was merely shut then is not something new
	for k1: String in (offers[1] as Dictionary).keys():
		read1[k1.get_slice(": ", 0)] = true
	var fresh: Array = (offers[3] as Dictionary).keys().filter(func(k: String) -> bool: return not (offers[1] as Dictionary).has(k) and read1.has(k.get_slice(": ", 0)))
	_gate("TD5", fresh.size() >= 3, "day 3 has %d things on offer that day 1 had not" % fresh.size(), str(fresh))
	var beat_of := func(di: int, key: String) -> bool:   # the matter's own row, not only a regular's usual
		var row_w := TownModel.fill(TownMatter.word(key), {"name": String(TownMatter.matter(String(on["id"])).get("name", ""))})
		return (offers[di] as Dictionary).keys().any(func(k: String) -> bool: return k.ends_with(": " + row_w))
	_gate("TD5b", beat_of.call(2, "step_label") and beat_of.call(3, "end_label") and not beat_of.call(1, "step_label") and not beat_of.call(1, "end_label") and not beat_of.call(2, "end_label"),
		"the matter's second beat is on offer first on day 2, its end first on day 3")
	# ---- the usual
	var u_ok := false
	var u_what := "none"
	if await _open(inn) and _row("matter:usual") != "":
		var st := tl.state_of(v, inn)
		var u := tm.usual(tl, v, inn, st)
		var full := TownModel.price_of(inn, u["row"], tl.crises_at(v, sid), int(st["friend"]), [], tm.price_bp(tl, v, inn))
		var m0 := TownLife.money_of(s, slot)
		var pressed: bool = await D.click("matter:usual")
		u_ok = pressed and m0 - TownLife.money_of(s, slot) == maxi(1, full / 2) and _row("matter:usual") == ""
		u_what = "%s at %d instead of %d" % [(u["row"] as Dictionary)["words"], m0 - TownLife.money_of(s, slot), full]
	await _leave()
	_gate("TD6", u_ok, "a regular at %s has the usual, once a day" % inn["name"], u_what)
	# ---- the rest, the save
	var rests := String(tm.state(tl, v, sid)["stage"]) == ""
	var saved := RealmRng.canonical_json(TownLifeLog.of(s).to_dict(slot))
	await D.press(&"quick_save")
	await D.frames(6)
	tm.record(tl, v, sid)["last"] = "spoilt"
	var spoilt := RealmRng.canonical_json(TownLifeLog.of(s).to_dict(slot)) != saved
	await D.press(&"quick_load")
	await D.frames(40)
	v = D.launcher.active_world as LivingValley if D.launcher.active_world is LivingValley else v
	D.v = v
	_gate("TD7", rests and spoilt and RealmRng.canonical_json(TownLifeLog.of(v.session).to_dict(slot)) == saved, "the matter rests; quick save and quick load bring its record back")
	var mine: Dictionary = {}
	for o: String in others:
		mine[o.get_slice(": ", 1)] = true
	_gate("TD8", others.size() >= 3 and mine.size() == others.size() and not mine.has("-"), "each town of the country has another matter", str(others))
	await _end_run()


func _end_run() -> void:
	print("TOWN THREE DAYS: %d/%d passed" % [checks - fails, checks])
	if D != null:
		D.finish()
		await D.frames(4)
	quit(0 if fails == 0 else 1)
