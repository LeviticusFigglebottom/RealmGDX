extends SceneTree
## Lane N: people by the light (lead: shops, work and meals keep the clock; light and dusk follow the sun). No world, ~1 s.
##   LH1 FIELD   on every day of the year nobody is sent to the field before the sun is up or kept there after it is down, and there is work of
##               four hours at least; without a day's light the season's table stands as it was
##   LH2 WELL    the later water is fetched while it is light
##   LH3 WAIT    "until dusk" ends at that day's dusk; where the beds are let at another hour that is a wait of its own; from dusk one wait reaches the
##               morning on every day; it is not called first light where it is dark
##   LH4 CLOCK   with no world standing the card is as it was: dusk 18:00, first light 07:00
##   LH5 BELLS   dawn and dusk ring within the hour of the sun, dusk never at the curfew's
## Planted: the clock's hours in every season: LH1, LH2, LH3 and LH5 each find it.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_light_hours.gd

var _bad := 0


func _initialize() -> void:
	_run()
	print("N_LIGHT_HOURS: %s" % ("PASS" if _bad == 0 else "%d FAILED" % _bad))
	quit(_bad)


func _ok(id: String, good: bool, what: String, detail := "") -> void:
	_bad += int(not good)
	print("  [%s] %s :: %s%s" % ["PASS" if good else "FAIL", id, what, "" if detail == "" else " -- " + detail])


func _st(day: int) -> Dictionary:
	var y := float(day) / 360.0
	return {"season": day / 90, "light": [DayLight.rise_h(y), DayLight.set_h(y)]}


func _field() -> Array:
	var bad := []
	for d in 360:
		var h := VillageDay.field_hours(_st(d))
		var y := float(d) / 360.0
		if float(h[0]) < DayLight.rise_h(y) - 0.01 or float(h[1]) > DayLight.set_h(y) + 0.01 or h[1] - h[0] < 4:
			bad.append([d, h])
	return bad


func _well() -> Array:
	return range(360).filter(func(d: int) -> bool: return float(VillageDay.well_latest(_st(d)) + 1) > DayLight.set_h(float(d) / 360.0) + 0.01)


func _wait() -> Array:
	var bad := []
	for d in range(0, 360, 5):
		DayLight.today = float(d) / 360.0
		var by := {}
		for o: Dictionary in ValleyRest.wait_options(13 * 60):
			by[String(o["id"])] = o
		var dusk := roundi(DayLight.set_h() * 60.0)
		var got: Dictionary = by.get("wait_dusk", {})
		if absi(13 * 60 + int(got.get("minutes", -9999)) - dusk) > 5:
			bad.append("day %d: dusk %s, not %s" % [d, got.get("until", "none"), DayLight.hhmm(DayLight.set_h())])
		if by.has("wait_beds") != (absi(dusk - 18 * 60) > ValleyRest.APART_MIN):
			if absi(absi(dusk - 18 * 60) - ValleyRest.APART_MIN) > 5:
				bad.append("day %d: the beds" % d)
		var night := ValleyRest.wait_options(dusk).filter(func(o: Dictionary) -> bool: return String(o["id"]) == "wait_dawn")
		if night.size() != 1 or (String((night[0] as Dictionary).get("words", "")) == "wait_morning") != (DayLight.rise_h() > 7.25):
			bad.append("day %d: the morning %s" % [d, str(night)])
	DayLight.today = NAN
	return bad


func _bells() -> Array:
	var bad := []
	for d in range(0, 360, 5):
		DayLight.today = float(d) / 360.0
		var at := {}
		for b: Dictionary in TownRhythm.day_of(1, {"sid": "a", "tier": "town", "culture": "hearthfolk", "name": "A"}, d, 12.0)["bells"]:
			at[String(b["id"])] = int(b["hour"])
		if absf(float(at["dawn"]) - DayLight.rise_h()) > 0.51 or (absf(float(at["dusk"]) - DayLight.set_h()) > 0.51 and int(at["dusk"]) != 20) or int(at["dusk"]) >= 21:
			bad.append([d, at])
	DayLight.today = NAN
	return bad


func _run() -> void:
	DayLight.today = NAN
	var f := _field()
	var bare := [0, 1, 2, 3].map(func(s: int) -> Array: return VillageDay.field_hours({"season": s}))
	_ok("LH1", f.is_empty() and str(bare) == str([[7, 17], [6, 18], [7, 18], [9, 15]]), "the field by daylight, and by the table where no day stands", str([f.slice(0, 3), bare]))
	_ok("LH2", _well().is_empty() and VillageDay.well_latest({}) == 18, "the later water while it is light", str(_well().slice(0, 4)))
	_ok("LH3", _wait().is_empty(), "until dusk is that day's dusk, and one wait reaches the morning", str(_wait().slice(0, 3)))
	var was := ValleyRest.wait_options(13 * 60).map(func(o: Dictionary) -> String: return "%s %s" % [o["id"], o["until"]])
	_ok("LH4", was == ["wait_hour ", "wait_dusk 18:00"] and ValleyRest.wait_options(18 * 60).any(func(o: Dictionary) -> bool: return String(o["until"]) == "07:00" and not o.has("words")), "with no world the card is as it was", str(was))
	_ok("LH5", _bells().is_empty(), "the bells ring with the sun", str(_bells().slice(0, 3)))
	VillageDay.planted = "clock"
	ValleyRest.planted_clock = true
	TownRhythm.planted_clock = true
	_ok("PLANTED", not _field().is_empty() and not _well().is_empty() and not _wait().is_empty() and not _bells().is_empty(), "the clock's hours in every season are found by each")
	VillageDay.planted = ""
	ValleyRest.planted_clock = false
	TownRhythm.planted_clock = false
