extends "res://world/killing/tests/test_land_killed.gd"
## Cloud U, a killing counts everywhere: what tells on him when nobody saw it (LandTraces), in a country place.
##   LT1  killed with nobody looking: no charge, no name; found at first light, and the place asks itself who it was
##   LT2  PLANTED: no traces: he walks among them the next day and nobody says a word
##   LT3  the blood on him: somebody near him by day sees it, and it has a name; the law has it, the place knows
##   LT4  another, and he goes into the water: nobody sees anything
##   LT5  the dead one's purse: paid with in the same place it is known after some times; not before he has taken it. F5, F9 keep all that
##   LT6  a dog barks by the third: somebody gets up, comes and finds him there
## HARNESS: the place's eyes are shut for the deed (ValleyLawTowns.planted_blind), he is set down, the dog's bark is given, his coat is wetted.
##   godot --headless --path game --script res://world/killing/tests/test_land_traces.gd


## Somebody killed with nobody looking; their key, "" when it did not come to it.
func _secret(search := false) -> String:
	ValleyLawTowns.planted_blind = true
	var a := _pick(func(r: Dictionary) -> bool: return int(r.get("person", 0)) == 0)
	if a == null:
		return ""
	var key := a.key
	if await _fell(a):
		await _finish(a)
	if search and lf.dead.bodies.has(key):
		lf.dead.search(key)
	await _physics(4)
	ValleyLawTowns.planted_blind = false
	return key if lf.book().dead.has(key) else ""


func _named(key: String) -> bool:
	return bool((lf.book().dead.get(key, {}) as Dictionary).get("named", false))


## Beside somebody grown who stands about, for `s` seconds.
func _among(s: float) -> void:
	for _k in 4:
		var a := _pick(func(_r: Dictionary) -> bool: return true)
		if a != null:
			await _before(a.pos, 2.0)
		await c.seconds(s / 4.0)


func _run() -> void:
	c = LC.new()
	await c.boot(self, "land_traces")
	if c.v == null:
		quit(1)
		return
	rec = c.nearest(["village", "town"])
	await c.pass_to_hour(16.0)
	await c.into(rec)
	lf = c.v.land_fighters()
	LandTraces.planted_none = true
	var law := ValleyLaw.of(c.v.session)
	var one := await _secret()
	c.gate("LT1", one != "" and not _named(one) and law.charges_here(0).filter(func(ch: Dictionary) -> bool: return String(ch.kind) == "Kill").is_empty(), "killed unseen: no name and no charge", "%s, stain %s" % [one, str(lf.book().stain)])
	if one == "":
		quit(await c.end("LAND TRACES"))
		return
	await c.pass_to_hour(9.0)
	await c.into(rec)
	await _among(8.0)
	var found := int(lf.book().dead[one]["found"]) >= 0
	var told: Array = TownMemory.of(c.v.session).to_tell(0, int(rec["settlement_id"]), "Somebody", TownMemory.tick_of(c.v.session)).map(func(r: Dictionary) -> String: return String(r["kind"]))
	c.gate("LT1", found and told.has("slain") and not told.has("blood"), "found at first light, and nobody knows by whom", str(told))
	c.gate("LT2", not _named(one) and lf.book().stain.has("0"), "planted: with the blood on him he walks among them unnamed")
	LandTraces.planted_none = false
	c.v.set_live_weather("clear")
	_hero().rig.wetness = 0.0                 # HARNESS: a dry morning. It may have rained on him, and rain takes the blood as any water does (LT4)
	await _among(12.0)
	c.gate("LT3", _named(one) and law.charges_here(0).any(func(ch: Dictionary) -> bool: return String(ch.kind) == "Kill"), "somebody sees the blood, and it has a name", lf.traces.last_said)
	await _answered()
	lf.horn.on = {}
	lf.traces.last_said = ""
	var two := await _secret(true)
	_hero().rig.wetness = 1.0
	await c.seconds(2.5)
	c.gate("LT4", two != "" and lf.book().stain.is_empty(), "the water takes the blood")
	await c.pass_to_hour(9.0)
	await c.into(rec)
	await _among(8.0)
	c.gate("LT4", not _named(two), "and nobody sees anything", lf.traces.last_said)
	await c.save_load()
	lf = c.v.land_fighters()
	await c.into(rec)
	c.gate("LT5", not _named(two) and bool(lf.book().dead[two]["loot"]) and _named(one), "F5 and F9 keep it", str(lf.book().dead.keys()))
	lf.book().dead[two]["loot"] = false
	for _i in 12:
		lf.traces.paid_in(String(rec["id"]))
	var before := _named(two)
	lf.book().dead[two]["loot"] = true
	var n := 0
	while n < 12 and not _named(two):
		n += 1
		lf.traces.paid_in(String(rec["id"]))
	c.gate("LT5", not before and _named(two), "the dead one's purse is known, after %d payments" % n, lf.traces.last_said)
	await _answered()
	lf.horn.on = {}
	var three := await _secret()
	if three != "":
		var p: Array = lf.book().fallen[three]["pos"]
		lf.traces.planted_dog = Vector2(float(p[0]) + 3.0, float(p[2]))
		for _i in 60 * 45:
			await _physics(1)
			if _named(three):
				break
		c.gate("LT6", _named(three) and lf.traces.last_said.contains("light"), "the dog gets somebody up, and he is found there", lf.traces.last_said)
	else:
		c.gate("LT6", false, "a third is killed")
	quit(await c.end("LAND TRACES"))
