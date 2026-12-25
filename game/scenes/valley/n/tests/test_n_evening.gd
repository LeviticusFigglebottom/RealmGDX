extends SceneTree
## Lane N, an evening at the inn, its rules without a journey (docs/cloud/n/VILLAGE_EVENING.md).
##   ER1 ROOM    every kind of inn a place can have, for every people: InnRoom finds a floor reached from the door, and places for at least six,
##               on the floor, apart, out of the way in; most have a bench. Planted "blind": no bench is seen
##   ER2 DAY     in every village of the near country with an inn: at eight people sit in it, within its walls; at ten at night somebody still;
##               nobody stands on the green for it. Planted "green" (as it was): found
##   ER3 DICE    One and Out over 4000 rounds: sums add up, a one is out, the best has the pot, nobody is far from fair; the same round twice is the same;
##               a round through JSON goes on. Planted "loaded": the player wins far too much
##   ER4 WORDS   every line of the file fills all its names
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_evening.gd [-- seeds=1,2 report=1]

const Cost := preload("res://world/region/tools/wide_cost.gd")

var passed := 0
var failed := 0


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null

	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


func _ok(c: bool, what: String, detail := "") -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if detail == "" else " -- " + detail])


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	await _rooms(args.has("report"), String(args.get("seeds", "1,2")))
	_dice()
	_words()
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


static func faults(rm: Dictionary, door: Vector3, n: Vector3) -> Array:
	var out: Array = []
	var all: Array = (rm["seats"] as Array) + (rm["stands"] as Array)
	if int(rm["cells"]) < 40:
		out.append("no room reached (%d cells)" % int(rm["cells"]))
	if all.size() < 6:
		out.append("%d places" % all.size())
	for i in all.size():
		var p: Vector3 = all[i]["at"]
		if (p - door).dot(n) > -0.3:
			out.append("a place outside the door")
		for j in i:
			if Vector2(p.x, p.z).distance_to(Vector2(all[j]["at"].x, all[j]["at"].z)) < 0.55:
				out.append("two in one place")
	return out


func _rooms(report: bool, seeds: String) -> void:
	var kit := RegionSites.new()
	var bad := PackedStringArray()
	var benches := 0
	var n_inns := 0
	var blind := 0
	var seen := {}
	var ms := 0.0
	var empty := PackedStringArray()
	var late := PackedStringArray()
	var green := 0
	var places := 0
	for sv: String in seeds.split(","):
		var dz: RegionDesign = (Cost.lay("old_empire", int(sv), 0) as Dictionary)["design"]
		var w := FakeWorld.new()
		var rg := FakeRegion.new()
		rg.design = dz
		w.region = rg
		root.add_child(w)
		var clock := ValleyClock.new()
		var sc := SettlementCrowd.new()
		root.add_child(sc)
		sc.setup(w, clock, dz, {"visuals": false, "world_seed": int(sv)})
		for tw: SettlementCrowd.Town in sc.towns:
			var tap := VillageDay.tap_of(tw.cast)
			if tap == "" or int(tw.rec.get("settlement_id", 0)) == 0:
				print("NOTE seed %s %s, a %s of %d houses: no inn" % [sv, tw.rec["name"], tw.rec["tier"], (tw.rec["buildings"] as Array).size()])
				continue
			var part := SettlementDoors.part_of(dz, TownEvening._building(tw, tap))
			# ---- its house, as it grows
			var style: Dictionary = part.get("look", part.get("style", {}))
			var key := "%s|%s|%s" % [part.get("kind", part.get("type", "?")), str(part.get("seed", 0)), str(style)]
			if not seen.has(key):
				seen[key] = true
				var pf: Dictionary = kit.prefab(part)
				var dw := SettlementDoors.doorway_of(pf)
				if dw.is_empty():
					bad.append("%s: no doorway" % key)
				else:
					n_inns += 1
					var t0 := Time.get_ticks_usec()
					var rm := InnRoom.measure(pf["col"], dw["at"], dw["n"])
					ms = maxf(ms, (Time.get_ticks_usec() - t0) / 1000.0)
					var f := faults(rm, dw["at"], dw["n"])
					benches += int((rm["seats"] as Array).size() >= 2)
					if not f.is_empty():
						bad.append("%s %s: %s" % [sv, String(tw.rec["name"]), ", ".join(f)])
					if report:
						print("NOTE   %s %s %s: floor %.2f, %d seats, %d stands, %d cells" % [tw.rec["name"], tw.rec["culture"], TownEvening._building(tw, tap)["type"], rm["floor"], (rm["seats"] as Array).size(), (rm["stands"] as Array).size(), rm["cells"]])
					InnRoom.planted = "blind"
					blind += int((InnRoom.measure(pf["col"], dw["at"], dw["n"])["seats"] as Array).is_empty())
					InnRoom.planted = ""
			# ---- who sits there
			if not VillageDay.has_day(tw.rec):
				continue
			places += 1
			sc._wake(tw)
			var by := {}
			for plant: String in ["", "green"]:
				VillageDay.planted = plant
				sc.day_of_town(tw.idx, {"absent": {}, "season": 1, "feast": false, "sorrow": false, "crises": []}, VillageDay.context(tw.rec, tw.cast, sc.seed_val))
				for h: float in [18.8, 20.5, 22.5]:
					clock.set_minute(h * 60.0)
					var rows := sc.roster_at(h * 60.0)
					by["%s%.1f" % [plant, h]] = rows.filter(func(x: Dictionary) -> bool: return x["kind"] == CityDay.INN and x["phase"] == "indoors" and String(sc.agent(x["key"]).r["role"]) != "innkeep").size()
					by["out%s%.1f" % [plant, h]] = rows.filter(func(x: Dictionary) -> bool: return x["kind"] == CityDay.INN and x["phase"] == "at").size()
			VillageDay.planted = ""
			print("NOTE seed %s %s, a %s of %d people: in the inn at 18:48 %d, 20:30 %d, 22:30 %d" % [sv, tw.rec["name"], tw.rec["tier"], tw.agents.size(), by["18.8"], by["20.5"], by["22.5"]])
			if int(by["20.5"]) < 2 or int(by["out20.5"]) > 0:
				empty.append("%s %s: %d in, %d out" % [sv, tw.rec["name"], by["20.5"], by["out20.5"]])
			if int(by["22.5"]) < 1:
				late.append("%s %s" % [sv, tw.rec["name"]])
			green += int(int(by["outgreen20.5"]) > 0)
			sc._sleep(tw)
		sc.free()
		w.free()
		await process_frame
	_ok(n_inns >= 2 and bad.is_empty(), "ER1 %d inns, each with places for six and more; %d have benches; %.0f ms at the most, on a worker" % [n_inns, benches, ms], "; ".join(bad.slice(0, 8)))
	_ok(benches * 2 >= n_inns and blind == n_inns, "ER1 most have benches to sit on; planted: found in %d" % blind)
	_ok(places >= 1 and empty.is_empty() and green == places, "ER2 at half past eight they sit in the inn, not on the green; planted: found in %d of %d" % [green, places], "; ".join(empty))
	_ok(late.is_empty(), "ER2 somebody has the last table at half past ten", "; ".join(late))


func _play(n: int) -> Dictionary:
	var res := {"net": 0, "wins": 0, "wrong": 0, "twice": 0, "torn": 0, "them": 0}
	var them: Array = [{"key": "a", "name": "A", "bold": 0.1}, {"key": "b", "name": "B", "bold": 0.5}, {"key": "c", "name": "C", "bold": 0.95}]
	for i in n:
		var g := TavernEvening.begin(7, 31, i / 6, i % 6, them, 3)
		if i % 50 == 0 and str(TavernEvening.begin(7, 31, i / 6, i % 6, them, 3)) != str(g):
			res["twice"] += 1
		while not TavernEvening.over(g):
			if i % 50 == 1:
				var j: Variant = JSON.parse_string(JSON.stringify(g))
				if not TavernEvening.sound(j):
					res["torn"] += 1
				else:
					g = j
			var sum := TavernEvening.so_far(TavernEvening.mine(g))
			if sum > TavernEvening.best(g) and sum >= 14:
				TavernEvening.hold(g)
			else:
				TavernEvening.throw(g)
		var best := 0
		for s: Dictionary in g["seats"]:
			var throws: Array = s["throws"]
			var bust := int(throws[throws.size() - 1]) == 1
			var add := 0
			for t: Variant in throws:
				add += int(t)
			if int(s["sum"]) != (0 if bust else add) or throws.slice(0, -1).any(func(t: Variant) -> bool: return int(t) == 1):
				res["wrong"] += 1
			best = maxi(best, int(s["sum"]))
		var w := TavernEvening.won(g)
		if int(w["sum"]) != best or int(w["pot"]) != 12:
			res["wrong"] += 1
		if String(w["key"]) == TavernEvening.ME:
			res["wins"] += 1
			res["net"] += 9
		elif String(w["key"]) != "":
			res["net"] -= 3
	return res


func _dice() -> void:
	var r := _play(4000)
	var share := float(r["wins"]) / 4000.0
	var gain := float(r["net"]) / 4000.0
	_ok(int(r["wrong"]) + int(r["twice"]) + int(r["torn"]) == 0 and share > 0.18 and share < 0.34 and absf(gain) < 0.9, "ER3 One and Out: the sums are right, the same twice, whole after a load; the player has %.0f of 100 pots, %.2f a round at a stake of 3" % [share * 100.0, gain], str(r))
	TavernEvening.planted = "loaded"
	var c := _play(1500)
	TavernEvening.planted = ""
	_ok(float(c["wins"]) / 1500.0 > 0.4, "ER3 planted: a die without a one is found", "%.0f of 100" % (float(c["wins"]) / 15.0))


func _words() -> void:
	var bad := PackedStringArray()
	var full := {}
	for k: String in ["who", "keeper", "town", "house", "clock", "n", "min", "stake", "money", "cost", "place", "from", "until", "item", "price", "sum", "throws", "pot", "way", "dir", "days", "text", "feast",
			"when", "other", "good", "fetch", "hint", "village", "breath", "line", "enemy", "years", "ruler"]:
		full[k] = "x"
	var walk := func(self_f: Callable, v: Variant, at: String) -> void:
		if v is Dictionary:
			for k2: Variant in v:
				self_f.call(self_f, v[k2], at + "." + String(k2))
		elif v is Array:
			for i in (v as Array).size():
				self_f.call(self_f, v[i], at + "." + str(i))
		elif v is String and at != ".doc" and VoiceWords.fill(v, full).contains("{"):
			bad.append(at)
	walk.call(walk, TavernEvening.doc(), "")
	for w: String in TavernEvening.SEASONS:
		if TavernEvening.line("why", "field_" + w, 0) == "" or TavernEvening.line("day", "field_" + w, 0) == "":
			bad.append("no words for the fields in " + w)
	for y: String in ["mourn", "stall", "work", "fair", "water", "old", "young", "idle", "keeper"]:
		if TavernEvening.line("why", y, 0) == "":
			bad.append("no words for " + y)
	_ok(bad.is_empty(), "ER4 every line fills its names", ", ".join(bad))
