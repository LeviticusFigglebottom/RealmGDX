extends SceneTree
## Lane N, an evening at the inn, its rules without a journey (docs/cloud/n/VILLAGE_EVENING.md).
##   ER1 ROOM    every kind of inn a place can have, for every people: InnRoom finds a floor reached from the door, and places for at least six,
##               on the floor, apart, out of the way in; most have a bench. Planted "blind": no bench is seen
##   ER2 DAY     in every village of the near country with an inn: at eight people sit in it, within its walls; at ten at night somebody still;
##               nobody stands on the green for it. Planted "green" (as it was): found
##   ER3 DICE    One and Out over 4000 rounds: sums add up, a one is out, the best has the pot, nobody is far from fair; the same round twice is the same;
##               a round through JSON goes on. Planted "loaded": the player wins far too much
##   ER5 QUARTER in a town each inn and tavern is the common room of its quarter: at half past eight at least three sit in each, everybody in one of
##               them only; of those in a tavern most work or live nearer to it than to the inn, and each has a quarter with words. On a market day, a
##               day of rest and a feast somebody sits in each too. Planted "one_room": the whole town in one
##   ER4 WORDS   every line of the file fills all its names
##   ER6 LET     a home that lets a bed (worldgen's hamlets have no inn house) has places for the keeper, a guest and him, for every people met
##   ER8 YARD    the inns of all ten peoples have places, the wellfolk's round their yard under the open sky too (cloud CT found it had none).
##               Planted "roofed" (as it was): found
##   ER9 KEPT    whom he stood a drink greets him by it the next day, not as a stranger; and what the Chronicle writes is told without its counters.
##               Planted: nobody was noted (nothing to say), and the raw line (it has its counter)
##   ER10 GRAVE  what a matter lays on somebody is said alone (SettlementTalk.grave_only)
##   ER11 KNOWN  whoever has had to do with him in any way (TownMemory's kinds) knows him, and greets him as no stranger
##   ER12 TABLE  whoever has a table before him in the inns of ten peoples sits 22 to 25 cm from its edge (SeatedArms.EDGE, his knees reach 25).
##               Planted "coarse" (as it was): found
##   ER7 KIND    a quarter's words go by its kind, whether two houses share one by its id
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


const PEOPLES: Array[String] = ["hearthfolk", "fjordfolk", "imperial", "clanfolk", "fenfolk", "wellfolk", "steppe_riders", "canopy_kin", "hedgefolk", "forgefolk"]
const LET_PLACES := 3              # the keeper, one guest and he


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
	await _towns(String(args.get("towns", "3")))
	_dice()
	_words()
	_kept()
	_peoples()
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
	var lets := {}                   # people and house -> [seats, stands]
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
					var g: PackedVector2Array = rm.get("ground", PackedVector2Array())
					var step := Vector2(dw["at"].x, dw["at"].z) + Vector2(dw["n"].x, dw["n"].z).normalized() * 1.2
					if g.size() != 4 or Geometry2D.is_point_in_polygon(step, g) or not (rm["seats"] as Array).all(func(s: Dictionary) -> bool: return Geometry2D.is_point_in_polygon(Vector2(s["at"].x, s["at"].z), Geometry2D.offset_polygon(g, 0.8)[0])):
						bad.append("%s: its ground holds the step before the door, or not its own benches" % key)
					if not f.is_empty():
						bad.append("%s %s: %s" % [sv, String(tw.rec["name"]), ", ".join(f)])
					if report:
						print("NOTE   %s %s %s: floor %.2f, %d seats, %d stands, %d cells" % [tw.rec["name"], tw.rec["culture"], TownEvening._building(tw, tap)["type"], rm["floor"], (rm["seats"] as Array).size(), (rm["stands"] as Array).size(), rm["cells"]])
					InnRoom.planted = "blind"
					blind += int((InnRoom.measure(pf["col"], dw["at"], dw["n"])["seats"] as Array).is_empty())
					InnRoom.planted = ""
			# ---- and the homes that could let a bed: a hamlet laid in quarters has no inn house, its bed is in one of them (worldgen, INBOX_N 14:58)
			for hb: Dictionary in tw.rec["buildings"]:
				if String(hb.get("role", "")) != "home":
					continue
				var hk := "%s %s" % [tw.rec["culture"], hb["type"]]
				if lets.has(hk):
					continue
				var hp := kit.prefab(SettlementDoors.part_of(dz, hb))
				var hd := SettlementDoors.doorway_of(hp)
				if hd.is_empty():
					continue
				var hr := InnRoom.measure(hp["col"], hd["at"], hd["n"])
				lets[hk] = [(hr["seats"] as Array).size(), (hr["stands"] as Array).size()]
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
	var tight := lets.keys().filter(func(k: String) -> bool: return int(lets[k][0]) + int(lets[k][1]) < LET_PLACES)
	print("NOTE homes as inns, [seats, stands]: %s" % str(lets))
	_ok(lets.size() >= 4 and tight.is_empty(), "ER6 %d kinds of home hold an evening when they let a bed: %d places and more" % [lets.size(), LET_PLACES], ", ".join(tight))
	_ok(late.is_empty(), "ER2 somebody has the last table at half past ten", "; ".join(late))


## Every people's tavern and inn, one of each, whether a country near by has them or not.
func _peoples() -> void:
	var r := SettlementPlanner.rules()
	var bad := PackedStringArray()
	var n := 0
	var found := 0
	for people: String in PEOPLES:
		var swap: Dictionary = SettlementCity.culture_rules(r, people).get("swap", {})
		var models := {}
		for type: String in ["tavern", "inn"]:
			models[String(swap.get(type, type))] = true
		for model: String in models:
			var pf: Dictionary = RegionSites.new().prefab({"kind": "structure", "type": model, "seed": 114, "style": {"culture": people, "biome": "mixed_forest", "wealth": 1}})
			var dw := SettlementDoors.doorway_of(pf)
			if dw.is_empty():
				bad.append("%s %s: no doorway" % [people, model])
				continue
			n += 1
			var f := faults(InnRoom.measure(pf["col"], dw["at"], dw["n"]), dw["at"], dw["n"])
			if not f.is_empty():
				bad.append("%s %s: %s" % [people, model, ", ".join(f)])
			InnRoom.planted = "roofed"
			found += int((InnRoom.measure(pf["col"], dw["at"], dw["n"])["stands"] as Array).is_empty())
			InnRoom.planted = ""
	var off := PackedStringArray()
	var at_table := 0
	var was_off := 0
	for people: String in PEOPLES:
		var swap2: Dictionary = SettlementCity.culture_rules(r, people).get("swap", {})
		for type: String in ["tavern", "inn"]:
			var told := {}
			for rooms: int in [RoomsSwitch.OLD, RoomsSwitch.NEW_JOURNEYS]:
				var pf2: Dictionary = RegionSites.new().prefab({"kind": "structure", "type": String(swap2.get(type, type)), "seed": 114, "rooms": rooms, "style": {"culture": people, "biome": "mixed_forest", "wealth": 1}})
				var dw2 := SettlementDoors.doorway_of(pf2)
				if dw2.is_empty():
					continue
				for plant: String in ["coarse", ""]:
					InnRoom.planted = plant
					var cm := (InnRoom.measure(pf2["col"], dw2["at"], dw2["n"])["seats"] as Array).filter(func(s: Dictionary) -> bool: return s.has("edge")).map(func(s: Dictionary) -> float: return snappedf(float(s["edge"]) * 100.0, 0.1))
					InnRoom.planted = ""
					told["rooms %d%s" % [rooms, " as it was" if plant != "" else ""]] = cm
					var wrong := cm.filter(func(c: float) -> bool: return c < 22.0 or c > 25.0)
					if plant != "":
						was_off += wrong.size()
						continue
					at_table += cm.size()
					if not wrong.is_empty():
						off.append("%s %s, rooms %d: %s cm" % [people, swap2.get(type, type), rooms, str(wrong)])
			print("NOTE from who sits to the board's edge, cm, %s %s: %s" % [people, swap2.get(type, type), str(told)])
	_ok(at_table >= 20 and off.is_empty() and was_off > 0, "ER12 %d sit at tables, each 22 to 25 cm from the edge; planted: %d are not" % [at_table, was_off], "; ".join(off))
	_ok(n >= 10 and bad.is_empty() and found == 1, "ER8 %d inns of ten peoples, each with places; planted: found in %d" % [n, found], "; ".join(bad))


func _towns(seeds: String) -> void:
	var bad := PackedStringArray()
	var n := 0
	var one := 0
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
			if not CityDay.has_day(tw.rec):
				continue
			var town := TownSizes.from_record(tw.rec, {})
			town["own_people"] = true
			town["people"] = TownSizes.people_of(tw.cast)
			var shops := {}
			var names := {}
			for bz: Dictionary in TownModel.plan_town(int(sv), town):
				shops[String(bz["building_id"])] = String(bz["kind"])
				names[String(bz["building_id"])] = String(bz["name"])
			for plant: String in ["", "one_room"]:
				CityDay.planted = plant
				var ctx := CityDay.context(tw.rec, tw.cast, shops, sc.seed_val)
				if not tw.live:
					sc.day_of_town(tw.idx, {}, ctx)
					sc._wake(tw)
				for day: Dictionary in ([{}, {"market": true}, {"rest": true}, {"feast": true}] if plant == "" else [{}]):
					sc.day_of_town(tw.idx, {"market": false, "rest": false, "feast": false, "crises": [], "curfew_from": -1}.merged(day, true), ctx)
					clock.set_minute(20.5 * 60.0)
					sc.roster_at(20.5 * 60.0)
					for a: SettlementCrowd.Agent in tw.agents:
						sc._eval(a, 20.5 * 60.0, false)
					var houses := TownEvening.taps_of(tw)
					var seen := {}
					var line := PackedStringArray()
					for h: String in houses:
						var who := TownEvening.sitters(tw, h)
						var guests := who.filter(func(s: Dictionary) -> bool: return not bool(s["keeper"]))
						var by := {}
						var nearer := 0
						for s: Dictionary in guests:
							if seen.has(s["key"]):
								bad.append("%s sits in two houses" % s["name"])
							seen[s["key"]] = true
							by[s["quarter"]] = int(by.get(s["quarter"], 0)) + 1
							if not (TavernEvening.doc()["quarters"] as Dictionary).has(s["quarter"]):
								bad.append("no words for the quarter \"%s\"" % s["quarter"])
							var r: Dictionary = tw.cast["residents"][int(s["ri"])]
							var from := TownEvening._building(tw, CityDay.work_of(r, tw.ctx) if CityDay.work_of(r, tw.ctx) != "" else String(r["home"]))
							var hrs := CityDay.hours_of_day(r, int(s["ri"]), tw.ctx, tw.day)
							if String(s["why"]) == "work" and not TavernEvening.did(hrs, "work") and not TavernEvening.did(hrs, "inside"):
								bad.append("%s says he worked, and did not" % s["name"])
							nearer += int((from["pos"] as Vector2).distance_to(TownEvening._building(tw, h)["pos"]) <= (from["pos"] as Vector2).distance_to(TownEvening._building(tw, String(houses[0]))["pos"]) + 45.0)
						line.append("%s %d %s" % [names.get(h, h), guests.size(), str(by).replace(" ", "").replace("\"", "")])
						if plant == "" and guests.size() < 3:
							bad.append("%s %s, %s: %d there" % [tw.rec["name"], names.get(h, h), str(day), guests.size()])
						if plant == "" and h != houses[0] and nearer * 10 < guests.size() * 7:
							bad.append("%s %s: %d of %d are at home nearer the inn" % [tw.rec["name"], names.get(h, h), guests.size() - nearer, guests.size()])
						if plant != "" and h != houses[0]:
							one += int(guests.size() < 3)
						if plant == "" and day.is_empty():
							print("NOTE     \"%s\"" % " / ".join(PackedStringArray(TownEvening.quarters(tw, who, 4))))
					if plant == "" and day.is_empty():      # not the same people on two nights, and more of the market's on its day
						var nights := {}
						for lot: int in [901, 902, 903]:
							for mk: bool in [false, true]:
								sc.day_of_town(tw.idx, {"market": mk, "rest": false, "feast": false, "crises": [], "curfew_from": -1, "lot": lot}, ctx)
								sc.roster_at(20.5 * 60.0)              # (everybody takes up the day)
								for a3: SettlementCrowd.Agent in tw.agents:
									sc._eval(a3, 20.5 * 60.0, false)
								var there: Array = []
								for h3: String in houses:
									there.append_array(TownEvening.sitters(tw, h3))
								nights["%d%s" % [lot, mk]] = [there.map(func(s3: Dictionary) -> String: return String(s3["key"])), there.filter(func(s4: Dictionary) -> bool: return String(s4["quarter"]) == "market").size()]
						var same := (nights["901false"][0] as Array).filter(func(k3: String) -> bool: return k3 in (nights["902false"][0] as Array)).size()
						print("NOTE     two nights: %d and %d there, %d on both; from the market %d, on its day %d" % [nights["901false"][0].size(), nights["902false"][0].size(), same, nights["901false"][1], nights["901true"][1]])
						if same > nights["901false"][0].size() * 9 / 10 or int(nights["901true"][1]) <= int(nights["901false"][1]) or nights["901false"][0].size() < 20:
							bad.append("%s: %d of %d the same on two nights, from the market %d and on its day %d" % [tw.rec["name"], same, nights["901false"][0].size(), nights["901false"][1], nights["901true"][1]])
						sc.day_of_town(tw.idx, {"market": false, "rest": false, "feast": false, "crises": [], "curfew_from": -1}, ctx)
					print("NOTE   %s %s, %s %s: %s" % [sv, tw.rec["name"], plant, str(day), "; ".join(line)])
				if plant == "":
					n += 1
			CityDay.planted = ""
			sc._sleep(tw)
		sc.free()
		w.free()
		await process_frame
	_ok(n >= 1 and bad.is_empty() and one >= 1, "ER5 in %d towns each inn and tavern has the people of its quarter; planted: found in %d" % [n, one], "%d: %s" % [bad.size(), "; ".join(bad.slice(0, 6))])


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
	var q1 := {"quarter": "q1", "quarter_kind": "forge_yard", "district": "craft"}
	_ok(CityDay.quarter_of(q1) == "forge_yard" and CityDay.quarter_id(q1) == "q1" and CityDay.quarter_of({"district": "craft"}) == "craft" and CityDay.quarter_id({"district": "craft"}) == "craft", "ER7 a quarter by its kind and by its id, and the old districts as they were")
	var bad := PackedStringArray()
	var full := {}
	for k: String in ["who", "keeper", "town", "house", "clock", "n", "min", "stake", "money", "cost", "place", "from", "until", "item", "price", "sum", "throws", "pot", "way", "dir", "days", "text", "feast",
			"when", "other", "good", "fetch", "hint", "village", "breath", "line", "enemy", "years", "ruler", "names", "quarter"]:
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
	for y: String in ["mourn", "stall", "work", "rest", "fair", "water", "old", "young", "idle", "keeper"]:
		if TavernEvening.line("why", y, 0) == "":
			bad.append("no words for " + y)
	# Every quarter a plan can have (CT's lands/quarters.json, once it is in the tree) has its words, and two for a day like any other.
	var plan: Variant = ThemeData.load_json("lands/quarters.json") if FileAccess.file_exists(DataRoot.path(ThemeData.rel("lands/quarters.json"))) else {}
	for q: String in (plan as Dictionary).get("quarters", {}) if plan is Dictionary else {}:
		if not (TavernEvening.doc()["quarters"] as Dictionary).has(q):
			bad.append("no words for the quarter " + q)
	for q2: String in TavernEvening.doc()["quarters"] as Dictionary:
		var row: Dictionary = TavernEvening.doc()["quarters"][q2]
		if String(row["name"]) == "" or TavernEvening.today_of(row, [], 0) == "" or TavernEvening.today_of(row, [], 0) == TavernEvening.today_of(row, [], 1) and q2 != "palace":
			bad.append("too few words for the quarter " + q2)
		for t: Dictionary in row["today"]:
			if not String(t["if"]) in ["", "market", "rest", "feast", "fire", "curfew", "crisis_famine", "crisis_war", "crisis_siege", "crisis_plague", "crisis_unrest"]:
				bad.append("%s waits for \"%s\", which never is" % [q2, t["if"]])
	_ok(bad.is_empty(), "ER4 every line fills its names", ", ".join(bad))


func _kept() -> void:
	var m := TownMemory.new()
	var row := [1, 1440 * 40 + 1200, "", -1, 0]          # the evening of day 40
	m._slots = {0: {"7": {"Ruadhain Moss": {"met": [3, 1440 * 40 + 1200, "", -1, 0], "drank": row}}}}
	var bad := PackedStringArray()
	var facts := SettlementVoice.town_facts({"id": "s", "name": "Draunbrook", "pos": Vector2.ZERO, "buildings": []}, {"residents": []}, [], [], [], [])
	for age: String in ["youth", "adult", "elder"]:
		for d: int in [0, 1, 2, 6]:
			var rows := m.to_tell(0, 7, "Ruadhain Moss", 1440 * (40 + d) + 1300)
			var said := SettlementVoice.recall(facts, {"age_band": age, "id": "x", "name": "Ruadhain Moss", "household": "", "home": "", "work": ""}, rows[0], 40 + d, {}, 3) if not rows.is_empty() else ""
			if rows.is_empty() or String(rows[0]["kind"]) != "drank" or said == "" or said.contains("{"):
				bad.append("%s after %d days: '%s'" % [age, d, said])
	if not m.to_tell(0, 7, "Somebody Else", 1440 * 41).is_empty():
		bad.append("one who was not there remembers him")
	_ok(bad.is_empty(), "ER9 whom he stood a drink remembers it", ", ".join(bad))
	# whoever had to do with him in any way is no stranger, on the same day too; a loss nobody has a name for makes him known to nobody
	var known := PackedStringArray()
	for kind: String in TownMemory.KINDS:
		var m2 := TownMemory.new()
		m2._slots = {0: {"7": {"Ruadhain Moss": {kind: [1, 700, "", -1, 0]}, "*": {"loss": [1, 700, "", -1, 0], "crime": [1, 700, "", -1, 0]}}}}
		if m2.knows(0, 7, "Ruadhain Moss") != 700 or m2.knows(0, 7, "Somebody Else") != -1 or m2.knows(1, 7, "Ruadhain Moss") != -1 or m2.knows(0, 8, "Ruadhain Moss") != -1:
			known.append(kind)
	var place := TownMemory.new()
	place._slots = {0: {"7": {"*": {"helped": [1, 900, "", -1, 0]}}}}
	_ok(known.is_empty() and place.knows(0, 7, "Anybody") == 900, "ER11 every way of having to do with one is knowing him", ", ".join(known))
	var hello_new := {}
	for u: int in 60:
		for age2: String in ["child", "youth", "adult", "elder"]:
			hello_new[SettlementVoice.greet(facts, {"age_band": age2, "id": "r%d" % u, "name": "Ruadhain Moss", "household": "", "home": "", "work": ""}, {"hour": 12.0, "wet": false}, u, {}, 3, true)] = true
	var for_strangers := (SettlementVoice.doc()["greet"] as Array).filter(func(x: Dictionary) -> bool: return bool(x.get("new", false))).map(func(x: Dictionary) -> String: return String(x["t"]).replace("{place}", "Draunbrook"))
	_ok(hello_new.size() > 15 and for_strangers.size() >= 15 and not for_strangers.any(func(t0: String) -> bool: return hello_new.has(t0)), "ER11 another greeting for one they know is none for a stranger", "%d lines" % hello_new.size())
	var raw := "The feud in Draunbrook escalates (strike 2)"
	var told := TownEvening.told_as(raw, 0)
	_ok(not told.contains("(") and told.begins_with("The feud") and told.ends_with(".") and raw.contains("(strike"), "ER9 the old story without the Chronicle's counters", told)
	# ER10: what a matter lays on somebody is said alone, and he is only greeted for the rest of the day
	var book := {}
	var hello := {"kind": "greet", "text": "Ooh, what's that?"}
	var word := {"kind": "deed", "text": "If I say it aloud we eat nettles till spring."}
	var first := SettlementTalk.grave_only([hello, word, {"kind": "place", "text": "x"}], 1, book, "a")
	var again := SettlementTalk.grave_only([hello, {"kind": "town", "text": "bread is dear"}], 2, book, "a")
	_ok(first.get("lines", []) == [word] and again.get("lines", []) == [hello] and SettlementTalk.grave_only([hello], 1, book, "b").is_empty(), "ER10 a grave word stands alone; another is as talkative as ever", str([first, again]))
	# ... and what is told once only is not lost with it: his deed as they saw it, a ruler's fate. Planted: kept back only where it was not said
	var deed := {"kind": "deed", "text": "You drove off the wolves."}
	var fate := {"kind": "town", "text": "The king is dead.", "fate": 12}
	var later := SettlementTalk.told_once([hello, deed, {"kind": "town", "text": "bread is dear"}, fate, {"kind": "hook", "text": "Have you a moment?"}], [word])
	_ok(later == [deed, fate] and SettlementTalk.told_once([hello, deed], [deed]).is_empty(), "ER10 what is told once waits for the first talk after it", str(later))
