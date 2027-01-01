extends "res://world/killing/tests/test_land_killed.gd"
## Cloud U, a killing counts everywhere: a place without a watch looks after itself (LandHorn), by blows and the card's rows.
##   LH0  the place has no watch
##   LH1  PLANTED: deaf neighbours: somebody is struck down and nobody comes
##   LH2  somebody is struck and seen to be: one runs to the well, the alarm is raised, the doors shut, grown neighbours come with spears
##   LH3  he lowers his hands: they stop, and the oldest speaks; "Lay down": the purse is lighter, the sheet clean, nobody at him
##   LH4  a killing: no price is named; the word goes to the seat; the watch of the place's own realm asks a day later, not before
##   LH5  they remember it: the place says so to his face, the next one has heard; F5 and F9 keep that. A child never comes to fight
## HARNESS: eyes: he strikes where people stand about; health as in test_land_killed; the purse is filled.
##   godot --headless --path game --script res://world/killing/tests/test_land_horn.gd


func _seen_one() -> ValleyResidents.Agent:
	var best: ValleyResidents.Agent = null
	var n := -1
	var all: Array = lf.folk.agents.filter(func(a: ValleyResidents.Agent) -> bool: return a.phase != ValleyResidents.PH_INDOORS)
	for a: ValleyResidents.Agent in all:
		var f: SettlementCrowd.Agent = lf.folk.figures[a.key]
		if not f.drawn or f.held or a.age in ["child", "youth"] or int(f.r.get("person", 0)) != 0:
			continue
		var k := all.filter(func(x: ValleyResidents.Agent) -> bool: return x != a and x.age == "adult" and x.pos.distance_to(a.pos) < 25.0).size()
		if k > n:
			n = k
			best = a
	print("INFO %d about, the one chosen has %d round them" % [all.size(), n])
	return best


func _calm() -> void:
	await _answered()
	for e: int in lf.rows.keys():
		lf._step_out(lf.rows[e], true)
	for x: Dictionary in lf.runs.values():
		lf.folk.back_to_day(x["a"])
	lf.runs.clear()
	lf.horn.on = {}
	lf.horn.men.clear()
	for k: String in lf.folk._in.keys():
		lf.folk._in[k] = 0.0
	await c.seconds(2.0)


func _run() -> void:
	c = LC.new()
	var sv := OS.get_environment("LH_SEED")
	await c.boot_seed(self, "land_horn", int(sv) if sv != "" else 1, LC.TD.COUNTRY)      # (seed 5 has only places with a watch)
	if c.v == null:
		quit(1)
		return
	var all: Array = SettlementServices.design_of(c.v).settlement_recs.duplicate()
	var p0 := _hero().global_position
	all.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return (x["pos"] as Vector2).distance_to(Vector2(p0.x, p0.z)) < (y["pos"] as Vector2).distance_to(Vector2(p0.x, p0.z)))
	for r0: Dictionary in all:
		var none: bool = int(r0.get("settlement_id", 0)) != 0 and String(r0["tier"]) in ["hamlet", "farmstead"]
		print("INFO %s, %s, %d houses" % [r0["name"], r0["tier"], (r0["buildings"] as Array).size()])
		if rec.is_empty() and none:
			rec = r0
	if not c.gate("LH0", not rec.is_empty(), "a small place in the country", "%s, %s" % [rec.get("name", ""), rec.get("tier", "")]):
		quit(await c.end("LAND HORN"))
		return
	await c.pass_to_hour(10.5)
	await c.into(rec)
	lf = c.v.land_fighters()
	var law := ValleyLaw.of(c.v.session)
	var sid := int(rec["settlement_id"])
	c.gate("LH0", c.life().towns_of(c.v).watch_key(sid) == "", "it has no watch")
	ValleyManor.of(c.v.session).purse_move(0, 900)
	LandHorn.planted_deaf = true
	var a := _seen_one()
	if a == null:
		c.gate("LH1", false, "somebody is about")
		quit(await c.end("LAND HORN"))
		return
	await _fell(a)
	await c.seconds(10.0)
	c.gate("LH1", lf.horn.on.is_empty() and lf.horn.men.is_empty(), "planted: nobody raises an alarm")
	LandHorn.planted_deaf = false
	await _calm()
	a = _seen_one()
	var down: bool = a != null and await _fell(a)
	var most := 0
	var kids := 0
	for _i in 60 * 25:
		await _physics(1)
		_hero().vitals.hp = _hero().vitals.max_hp
		most = maxi(most, lf.horn.men.size())
		if most > 0 and lf.rows.values().any(func(r: Dictionary) -> bool: return bool(r.get("neighbour", false)) and bool(r["f"]["aggro"])):
			kids += lf.rows.values().filter(func(r: Dictionary) -> bool: return (r["a"] as ValleyResidents.Agent).age == "child").size()
			break
	c.gate("LH2", down and most > 0 and bool(lf.horn.on.get("blown", false)), "the alarm is raised and neighbours come", "%d of them, said: %s, %s" % [most, lf.horn.last_said, str(lf.horn.on.keys().map(func(k: String) -> Variant: return [k, lf.horn.on[k]] if k != "tw" else k))])
	for _i in 60 * 40:                          # he stands still, his hands down
		await _physics(1)
		_hero().vitals.hp = _hero().vitals.max_hp
		if lf.horn.card_open():
			break
	var purse: int = c.purse()
	var words: String = c.card_text() if lf.horn.card_open() else ""
	c.gate("LH3", lf.horn.card_open() and words.contains("raised your hand"), "he stands still, and the oldest of the place speaks", words.left(400))
	var paid: bool = await c.D.click("pay")
	await c.D.frames(6)
	c.gate("LH3", paid and c.purse() < purse and law.charges_here(0).is_empty() and not lf.horn.card_open(), "he lays the price down and it is settled", "%d, then %d" % [purse, c.purse()])
	await _calm()
	a = _seen_one()
	if a != null and await _fell(a):
		await _finish(a)
	var book := lf.book()
	c.gate("LH4", a != null and book.dead.has(a.key), "another is killed")
	var helpers := 0
	var was := ""
	for _i in 60 * 60:
		await _physics(1)
		_hero().vitals.hp = _hero().vitals.max_hp
		helpers = maxi(helpers, lf.horn.men.size())
		if _i % 300 == 0 and not lf.horn.on.is_empty():
			was += "%d s: %s men %s, blown %s, quiet %.0f; " % [_i / 60, lf.horn.on["who"], lf.horn.men.map(func(e: int) -> String: return "%s %.0f m" % [lf.rows[e]["f"]["state"], (lf.rows[e]["a"] as ValleyResidents.Agent).pos.distance_to(_hero().global_position)] if lf.rows.has(e) else "gone"), lf.horn.on["blown"], lf.horn.on["quiet"]]
		if lf.horn.card_open():
			break
	words = c.card_text() if lf.horn.card_open() else ""
	print("INFO the second alarm, %d came: %s" % [helpers, was])
	c.gate("LH4", lf.horn.card_open() and Array(c.D.card_ids()).has("yield") and not Array(c.D.card_ids()).has("pay"), "for a life no price is named", str(c.D.card_ids()))
	await c.D.click("go")
	await c.D.frames(4)
	var said: String = lf.horn.last_said
	var ev := int(book.dead[a.key]["ev"]) if a != null and book.dead.has(a.key) else 0
	var home_asks := law.asked_here(ev)
	var tick0 := int((c.v.session.deeds.store.events[ev] as Dictionary)["tick"]) if c.v.session.deeds.store.events.has(ev) else 0
	c.gate("LH4", words.contains("I send there tonight") and words.contains("by tomorrow") and home_asks and tick0 > 0, "the oldest says that the seat will know, and by when", words.left(300))
	c.gate("LH4", not said.contains("sends to"), "and no notice says it again", said)
	lf.horn._toast("sends", {"speaker": "", "place": "", "seat": ""})
	c.gate("LH4p", lf.horn.last_said.contains("sends to"), "planted: a notice that says it again is caught by that row")
	var mem := TownMemory.of(c.v.session)
	var now := TownMemory.tick_of(c.v.session)
	var here: Array = mem.to_tell(0, sid, "Somebody", now).map(func(r: Dictionary) -> String: return "%s:%s" % [r["kind"], r["what"]])
	var there: Array = mem.to_tell(0, sid + 1, "Somebody", now + 3 * 1440).map(func(r: Dictionary) -> String: return "%s:%s" % [r["kind"], r["what"]])
	c.gate("LH5", here.has("blood:" + a.speaker) and there.size() == 1 and String(there[0]).begins_with("afar_blood:"), "this place knows it was he, the next has heard of it", "%s | %s" % [here, there])
	c.gate("LH5", mem.to_tell(0, sid + 1, "Somebody", now).is_empty(), "but not on the same day")
	await _answered()
	await c.save_load()
	mem = TownMemory.of(c.v.session)
	c.gate("LH5", (mem.town(0, sid).get(TownMemory.ALL, {}) as Dictionary).has("blood") and kids == 0, "after F5 and F9 they still know it; no child came to fight")
	quit(await c.end("LAND HORN"))
