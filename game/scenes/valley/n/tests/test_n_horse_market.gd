extends SceneTree
## Lane N, the horse market (docs/cloud/n/HORSE_MARKET.md): its rules, pure.
##   HM1 SAME    the same day in the same town has the same horses at the same prices; days and towns differ
##   HM2 BAND    three of them, none twice, each within the price band; a war leaves one, and dearer; four in ten have a fault
##   HM3 NO GAIN what a dealer gives for a horse is less than she can be had for on any day of three years in any of eight towns, fault
##               found, prices at their lowest. Planted "resale": found
##   HM4 WORDS   every horse of the market has a name, a mark and a breed, and rides differently from the next breed
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_horse_market.gd

var passed := 0
var failed := 0


func _ok(c: bool, what: String, detail := "") -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


func _least() -> Dictionary:
	var least := {}
	for ent in 8:
		for day in 1080:
			for r: Dictionary in TownHorses.on_day(5, ent + 11, day, []):
				least[r["hid"]] = mini(int(least.get(r["hid"], 1 << 30)), TownHorses.asked(r, true))
	return least


func _run() -> void:
	var a := TownHorses.on_day(1, 12, 100, [])
	var others := {}
	for d in 30:
		others[str(TownHorses.on_day(1, 12, d, []))] = true
	_ok(str(a) == str(TownHorses.on_day(1, 12, 100, [])) and others.size() > 25 and str(a) != str(TownHorses.on_day(1, 13, 100, [])), "HM1 a day's market is what it is, and another day's another", "%d kinds of day in 30" % others.size())
	var bad := 0
	var faults := 0
	var n := 0
	var dearer := 0
	for d in 400:
		var rows := TownHorses.on_day(3, 7, d, [])
		var ids := {}
		for r: Dictionary in rows:
			ids[r["hid"]] = true
			n += 1
			faults += int(r["fault"])
			var share := float(r["price"]) / float(HorseStock.horse(r["hid"])["price_cp"])
			bad += int(share < 0.89 or share > 1.16)
		bad += int(rows.size() != 3 or ids.size() != 3)
		var war := TownHorses.on_day(3, 7, d, ["war"])
		bad += int(war.size() != 1)
		for r2: Dictionary in rows:
			dearer += int(r2["hid"] == war[0]["hid"] and int(war[0]["price"]) > int(r2["price"]))
	_ok(bad == 0 and dearer == 400 and absf(float(faults) / n - 0.4) < 0.05, "HM2 three horses within the band, one and dearer in a war, four in ten with a fault", "%d bad, %.2f with a fault" % [bad, float(faults) / n])
	var least := _least()
	var gain := least.keys().filter(func(h: String) -> bool: return TownHorses.gives(h) >= int(least[h]))
	TownHorses.planted = "resale"
	var seen := least.keys().filter(func(h: String) -> bool: return TownHorses.gives(h) >= int(least[h])).size()
	TownHorses.planted = ""
	_ok(gain.is_empty() and least.size() == HorseStock.ids("market").size() and seen == least.size(), "HM3 nobody lives by buying and selling horses", "cheapest %s, taken back for %s; planted: %d found" % [str(least),
		str(least.keys().map(func(h: String) -> int: return TownHorses.gives(h))), seen])
	var rides := {}
	var mute := 0
	for h: String in HorseStock.ids("market"):
		var v := HorseStock.vars_of(h)
		mute += int(String(v["mark"]) == "" or String(v["name"]) == h or String(v["told"]) == "")
		rides[str(HorseStock.facts(h))] = true
	_ok(mute == 0 and rides.size() >= 4, "HM4 each has a name, a mark and a gait of her own", "%d of %d told apart by their facts" % [rides.size(), HorseStock.ids("market").size()])
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
