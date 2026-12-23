extends "res://scenes/valley/n/tests/test_n_week_e2e.gd"
## Lane N (docs/cloud/n/reach/angling.md): the rod in hand. New Journey, the race, the card, then the interact key on the
## float, as a hand does it: the test reads the words on the HUD and presses.
##   AN01 PLAN     (pure) over 2000 casts the bite comes within its bounds, no tremble is a bite, a press in time catches,
##                 a press before scares, no press loses the worm; the window grows with the skill, to its bound
##   AN02 STRIKE   the HUD's words go from drawing in to "Strike!"; pressed then, a fish is landed, the pool has one less,
##                 the pack one more, and the cast took its twenty minutes
##   AN03 EARLY    pressed at once: nothing, and the pool keeps its fish
##   AN04 LATE     not pressed: the worm is gone, the pool keeps its fish
##   AN05 WORTH    who watches the float lands more of the same bites than who lays a line, and no more than the water holds
##   AN06 POND     the millpond is a water of its own, with its own fish; in winter it is frozen
##   AN07 SAVE     the pond's stock and the biggest fish go through the save; an old save finds the pond full
##   WK06 ERRORS   0 script errors
## Planted (N_ANGLE_PLANT=numb): the float never says "Strike!": AN02 must go red.
## Run: godot --headless --fixed-fps 60 --path game --script res://scenes/valley/n/tests/test_n_angling_e2e.gd


func _words() -> String:
	return v.interact_prompt()


## Takes the rod in hand at `place` and holds it until the HUD says `until` ("" : press at once; "-": never press).
## The result of the cast, {} when no line went out.
func _angle(place: String, until: String) -> Dictionary:
	await breath(8.0)
	if not land.card_open() and not await open(place):
		refuse("E does not open " + place)
		return {}
	if not offered("rod"):
		await leave()
		return {}
	await pick("rod")
	if not land.angling.out_for(v.local_slot):
		return {}
	seen = {}
	for _i in 60 * 14:
		await physics_frame
		await process_frame
		var w := _words()
		seen[w] = true
		if not land.angling.out_for(v.local_slot):
			break
		if until == "" or (until != "-" and w.contains(until)):
			await _press()
			break
	return land.last_result


var seen: Dictionary = {}


func _pure() -> void:
	var bad: Array[String] = []
	var c := ValleyAngling.cfg()
	var w: Array = c["wait_ms"]
	for i in 2000:
		var bites := i % 3 != 0
		var p := ValleyAngling.make_plan(bites, float(c["window_s"]), func(salt: int, lo: int, hi: int) -> int: return RealmRng.draw_int_range(1, 4, ValleyLand.STREAM, i, salt, lo, hi))
		var b := float(p["bite"])
		if bites and (b < float(w[0]) / 1000.0 or b > float(w[1]) / 1000.0 or ValleyAngling.press_at(p, b + 0.1) != "caught" or ValleyAngling.press_at(p, b - 0.2) != "early" or ValleyAngling.press_at(p, b + float(c["window_s"]) + 0.01) == "caught"):
			bad.append("cast %d: %s" % [i, str(p)])
		if not bites and (b >= 0.0 or ValleyAngling.press_at(p, 3.0) != "none"):
			bad.append("cast %d without a bite: %s" % [i, str(p)])
		for s: float in p["trembles"]:
			if bites and s >= b:
				bad.append("cast %d trembles after the bite" % i)
	var grows := ValleyAngling.window_for(1) < ValleyAngling.window_for(6) and ValleyAngling.window_for(500) <= float(c["window_max_s"])
	_ok("AN01", "2000 casts: the bite in its bounds, the press judged right, the window bounded", bad.is_empty() and grows, str(bad.slice(0, 3)))


func _run() -> void:
	print("test_n_angling_e2e: the rod in hand")
	_pure()
	var j := await _boot("angling")
	if v == null:
		_ok("BOOT", "New Journey reaches the valley", false)
		quit(1)
		return
	var sl := v.local_slot
	v.session.surfaces.credit_coin(sl, 200)          # code: this is no test of the purse
	await sleep()
	if OS.get_environment("N_ANGLE_PLANT") == "numb":
		ValleyLand.cfg("angling")["window_s"] = 0.0
		ValleyLand.cfg("angling")["window_max_s"] = 0.0
	await trade("fishing", "buy:rod")
	var struck := {}
	var before := {}
	for _i in 8:                                     # until one bites
		before = {"pool": land.stock("fishing"), "fish": land.creel_count(sl), "at": ValleyOrientation.visible_minute(v)}
		struck = await _angle("fishing", "Strike")
		if int(struck.get("caught", 0)) > 0:
			break
	var took := ValleyOrientation.visible_minute(v) - int(before["at"])
	_ok("AN02", "the float goes under, the HUD says strike, the key lands the fish: one less in the pool, one more in the creel", int(struck.get("caught", 0)) == 1 and seen.keys().any(func(w: String) -> bool: return w.contains("Draw the line in"))
		and land.stock("fishing") == int(before["pool"]) - 1 and land.creel_count(sl) == int(before["fish"]) + 1 and took >= 20 and took <= 32, "%s | %d min | %s" % [String(struck.get("line", "")), took, str(seen.keys())])

	land.shared["stock"]["fishing"] = 5              # code: a full pool, so that something would bite
	var early := {}
	var fish0 := land.creel_count(sl)
	for _i2 in 8:
		early = await _angle("fishing", "")
		if String(early.get("end", "")) == "early":
			break
	_ok("AN03", "a strike at once scares it; the pool keeps its fish", String(early.get("end", "")) == "early" and land.stock("fishing") == 5 and land.creel_count(sl) == fish0, String(early.get("line", "")))
	var late := {}
	for _i3 in 8:
		if hour() > 20.0:
			await sleep()
		land.shared["stock"]["fishing"] = 5
		late = await _angle("fishing", "-")
		if String(late.get("end", "")) == "late":
			break
	_ok("AN04", "no strike: the worm is gone, the pool keeps its fish", String(late.get("end", "")) == "late" and land.stock("fishing") == 5 and land.creel_count(sl) == fish0, String(late.get("line", "")))

	# The same water by both ways: twelve casts each, the pool kept full.
	await sleep()
	var got := {"rod": 0, "cast": 0}
	for k in 24:
		if hour() > 17.0:
			await sleep()
		var way := "rod" if k % 2 == 0 else "cast"
		land.shared["stock"]["fishing"] = 5
		var r := await _angle("fishing", "Strike") if way == "rod" else await work("fishing", "cast", 6.0)
		await leave()
		got[way] = int(got[way]) + int(r.get("caught", 0))
	_ok("AN05", "who watches the float lands more of them than who lays a line", int(got["rod"]) > int(got["cast"]) and int(got["rod"]) <= 12, str(got))

	if hour() > 17.0:
		await sleep()
	land.shared["stock"]["pond"] = 3
	var pool0 := land.stock("fishing")
	var pond := {}
	for _i4 in 8:
		pond = await _angle("pond", "Strike")
		if int(pond.get("caught", 0)) > 0:
			break
	var lake := false
	for f: Dictionary in FarmingFishingSim.FISH_TABLES["lake"]:
		lake = lake or String(pond.get("line", "")).contains(String(f["name"]))
	var ws: WeatherClimateSim = v.session.weather_sim
	var was: Variant = ws.season
	ws.season = "winter"
	var ice := land.cast_bar(sl, "pond") != "" and land.cast_bar(sl, "fishing") == ""
	ws.season = was
	_ok("AN06", "the millpond gives its own fish out of its own stock; in winter it is frozen, the race is not", int(pond.get("caught", 0)) == 1 and lake and land.stock("pond") == 2 and land.stock("fishing") == pool0 and ice, "%s | pond at %s" % [String(pond.get("line", "")), str(land.place_pos("pond"))])

	var best := int(land.slot_state(sl)["best_g"])
	var sh: Variant = JSON.parse_string(JSON.stringify(land.capture_shared()))
	var me: Variant = JSON.parse_string(JSON.stringify(land.capture_slot(sl)))
	var ok := ValleyLandSave.validate_shared(sh) == "" and ValleyLandSave.validate_slot(me) == "" and int((ValleyLandSave.read_shared(sh)["stock"] as Dictionary)["pond"]) == 2 and int(ValleyLandSave.read_slot(me)["best_g"]) == best and best > 0
	(sh["stock"] as Dictionary).erase("pond")
	_ok("AN07", "the pond and the biggest fish go through the save; an old save finds the pond full", ok and int((ValleyLandSave.read_shared(sh)["stock"] as Dictionary)["pond"]) == 3, "%d g" % best)
	print("  refused: %s" % " | ".join(refused))
	_ok("WK06", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_angling_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
