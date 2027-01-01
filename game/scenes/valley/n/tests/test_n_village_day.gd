extends SceneTree
## Lane N, the villages by the hour (docs/cloud/n/VILLAGE_LIFE.md), without a window: VillageDay over the crowd's own people in the near
## country's places.
##   VD1 LAND     a summer's morning: people at work in the fields, each within a field and an arm's length from the next; hardly any in winter
##   VD2 WELL     every place with a well has somebody at it in the morning
##   VD3 NIGHT    from ten to five nobody is out of doors, but the last table on its way home from the inn at eleven (VILLAGE_EVENING.md)
##   VD4 KEPT     a feast has most of the place on the green at six; a sorrow has them stand together at half past eleven, and the fields empty
##   VD5 WHERE    `whereabouts` says of everybody what the crowd has them do, now and for an hour to come, and that they sleep at two
##   VD7 DOORS    between eight and five at least six doors of ten have somebody behind them at every hour but one at the well (the keeper in his inn is
##                behind its door: he was not counted, and with his wife at the stable of an evening the house passed for empty)
##   VD8 KEEPERS  every house of the village with a card that is no dwelling has a resident of the village to keep it, and at three he is at its door
##   VD6 SAME     the same day twice is the same
##   VD9 LANTERN  in a village (no smaller place) one man goes from door to door with a lantern from nine to two, seen at three doors at least
## Planted "dark": VD9. "last_far" (nobody asks how far the way home is, as it was; N_DAY_PLANT): VD3 on ground with large villages. Planted: VillageDay.planted "idle", "deaf": VD1, VD4 are found red by them.
##   godot --headless --path game --script res://scenes/valley/n/tests/test_n_village_day.gd [-- seeds=1,2]

const Cost := preload("res://world/region/tools/wide_cost.gd")

var own := OS.get_environment("N_DAY_PLANT")
var passed := 0
var failed := 0
var sc: SettlementCrowd = null
var clock: ValleyClock = null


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


func give(tw: SettlementCrowd.Town, st: Dictionary) -> void:
	sc.day_of_town(tw.idx, {"absent": {}, "season": 1, "feast": false, "sorrow": false, "crises": []}.merged(st, true), VillageDay.context(tw.rec, tw.cast, sc.seed_val, sc.day_opts(tw)))


func at(minute: float) -> Array:
	clock.set_minute(minute)
	return sc.roster_at(minute)


func of(rows: Array, kind: String) -> Array:
	return rows.filter(func(x: Dictionary) -> bool: return x["phase"] == "at" and x["kind"] == kind)


## The village's lantern, with bodies: what hangs in his hand at half past eleven, and at eleven in the morning. "" where there is no village.
func _carried(dz: RegionDesign, w: FakeWorld, sv: int) -> String:
	var ck := ValleyClock.new()
	var c := SettlementCrowd.new()
	root.add_child(c)
	c.setup(w, ck, dz, {"visuals": true, "world_seed": sv})
	var out := ""
	for tw: SettlementCrowd.Town in c.towns:
		if out != "" or String(tw.rec.get("tier", "")) != "village":
			continue
		ck.set_minute(23.6 * 60.0)
		c.day_of_town(tw.idx, {"absent": {}, "season": 1, "feast": false, "sorrow": false, "crises": []}, VillageDay.context(tw.rec, tw.cast, c.seed_val, c.day_opts(tw)))
		for _w in 400:
			c.tick(0.05, [Vector3((tw.rec["pos"] as Vector2).x, 0.0, (tw.rec["pos"] as Vector2).y)])
			if tw.live and not tw.waking:
				break
		var a := c.agent(String(tw.ctx["lantern"]))
		for _i in 200:
			c._rigs.begin_frame()
			c.tick(0.05, [Vector3(a.pos2.x, 0.0, a.pos2.y + 2.0)])
			if a.rig != null and a.tool_held != &"":
				break
		var held: Node = a.rig.held(&"weapon_l") if a.rig != null else null
		out = "%s, light %d" % [a.tool_held, held.find_children("*", "OmniLight3D", true, false).size() if held != null else 0]
		ck.set_minute(11.3 * 60.0)
		for _i2 in 200:
			c._rigs.begin_frame()
			c.tick(0.05, [Vector3(a.pos2.x, 0.0, a.pos2.y + 2.0)])
		out += ", by day %s" % ("nothing" if a.tool_held != &"lantern" or not a.drawn else "the lantern")
	c.teardown()
	c.free()
	return out


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	VillageDay.planted = own
	var land := PackedStringArray()
	var dry := PackedStringArray()
	var night := PackedStringArray()
	var kept := PackedStringArray()
	var lost := PackedStringArray()
	var shut := PackedStringArray()
	var nobody := PackedStringArray()
	var lamp := PackedStringArray()
	var lit := ""                      # what the one with the lantern carries when he is drawn
	var villages := 0
	var dark := 0
	var same := true
	var with_land := 0
	var idle_seen := 0
	var deaf_seen := 0
	var n := 0
	for sv: int in Array(String(args.get("seeds", "1,2")).split(",")).map(func(x: String) -> int: return int(x)):
		var dz: RegionDesign = (Cost.lay("old_empire", sv, 0) as Dictionary)["design"]
		var w := FakeWorld.new()
		var rg := FakeRegion.new()
		rg.design = dz
		w.region = rg
		root.add_child(w)
		clock = ValleyClock.new()
		sc = SettlementCrowd.new()
		root.add_child(sc)
		sc.setup(w, clock, dz, {"visuals": false, "world_seed": sv})
		for tw: SettlementCrowd.Town in sc.towns:
			var who := "seed %d %s" % [sv, tw.rec["hamlet_id"]]
			print("NOTE %s %s, a %s of %d houses and %d people, trade %s, %d fields, inn %s, square %s" % [who, tw.rec["name"], tw.rec.get("tier", "?"), (tw.rec["buildings"] as Array).size(),
				(tw.cast["residents"] as Array).size(), tw.rec["trade"], (tw.rec["fields"] as Array).size(), tw.rec["inn"] != "", str((tw.rec["centre_pieces"] as Array).map(func(p: Dictionary) -> String: return String(p["type"])))])
			if not VillageDay.has_day(tw.rec):
				continue
			n += 1
			sc._wake(tw)
			give(tw, {})
			var m9 := at(9.7 * 60.0)
			var by := PackedStringArray()
			var stops := {}
			for h in 24:
				var rows := at(h * 60.0 + 40.0)
				var c := {}
				for x: Dictionary in rows:
					if x["phase"] != "indoors":
						c[x["kind"]] = int(c.get(x["kind"], 0)) + 1
				by.append("%d%s" % [h, str(c).replace(" ", "").replace("\"", "")])
				# Whoever sat late goes home now, and in a large village whoever worked until nine a mile off is still on his way: not on the road for any
				# other reason, and by midnight nobody.
				if h >= 22:
					c.erase("home")
				if String(tw.ctx["lantern"]) != "":      # VD9: one lantern goes round a village, and he goes home at two
					var out9 := rows.filter(func(x7: Dictionary) -> bool: return x7["key"] == tw.ctx["lantern"] and x7["phase"] != "indoors")
					if CityDay._in(h, 21, 2):
						c.erase("post")
						if out9.is_empty() or not sc.has_lantern(sc.agent(tw.ctx["lantern"])):
							lamp.append("%s: no lantern out at %d" % [who, h])
						elif h != 21:
							stops[str((out9[0]["pos"] as Vector2).snapped(Vector2.ONE))] = true
					elif h == 2:
						c.erase("home")
				if (h >= 22 or h < 5) and not c.is_empty():
					night.append("%s at %d: %s" % [who, h, str(c)])
					for x0: Dictionary in rows:
						if x0["phase"] != "indoors" and c.has(x0["kind"]):
							var a0 := sc.agent(x0["key"])
							print("      abroad at %d: %s, %s, %.1f h from the inn, %s: %s" % [h, a0.r["role"], a0.age, float((tw.ctx["way_h"] as Dictionary).get(x0["key"], -1.0)), "lantern" if x0["key"] == tw.ctx["lantern"] else str((tw.ctx["regulars"] as Array).has(x0["key"])),
								str(range(18, 24).map(func(h0: int) -> String: return "%s" % a0.spots[a0.hours[h0]]["kind"]))])
			print("NOTE   by the hour: %s" % " ".join(by))
			if String(tw.rec.get("tier", "")) == "village":
				villages += 1
				if stops.size() < 3:
					lamp.append("%s: the lantern is seen at %d doors" % [who, stops.size()])
				VillageDay.planted = "dark"
				give(tw, {})
				dark += int(of(at(23.7 * 60.0), "post").is_empty())
				VillageDay.planted = own
				give(tw, {})
			# ---- the land
			var hands := of(m9, "field")
			if (tw.rec["fields"] as Array).size() > 0:
				with_land += 1
				var bad := hands.filter(func(x: Dictionary) -> bool: return not (tw.rec["fields"] as Array).any(func(f: Rect2) -> bool: return f.has_point(x["pos"]))).size()
				var near := INF
				for i in hands.size():
					for j in i:
						near = minf(near, (hands[i]["pos"] as Vector2).distance_to(hands[j]["pos"]))
				give(tw, {"season": 3})
				var cold := of(at(10.7 * 60.0), "field").size()
				VillageDay.planted = "idle"
				give(tw, {})
				idle_seen += int(of(at(9.7 * 60.0), "field").is_empty())
				VillageDay.planted = own
				var free := (tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool: return String(r["work"]) == "" and String(r["age_band"]) in ["adult", "youth"] and not (tw.ctx["water"] as Dictionary).has(String(r["id"]))).size()      # who keeps the house stays
				if hands.size() * 2 < free or bad > 0 or near < 0.8 or cold * 2 >= hands.size():
					land.append("%s: %d hands, %d outside, nearest %.2f m, %d in winter" % [who, hands.size(), bad, near, cold])
			# ---- the well
			give(tw, {})
			var ctx := tw.ctx
			var drew := 0
			for m: float in [6.8, 7.8, 8.8]:
				drew += at(m * 60.0).filter(func(x: Dictionary) -> bool: return x["kind"] == "centre" and int((sc.agent(x["key"]).spots[x["entry"]] as Dictionary).get("stall", -1)) < 0).size()
			if ctx["well"] != "" and drew < 1:
				dry.append(who)
			# ---- the houses with a card, and who keeps them (cloud CT, INBOX_N 05:15 UTC)
			var town := TownSizes.from_record(tw.rec, {})
			town["own_people"] = true
			town["people"] = TownSizes.people_of(tw.cast)
			var at3 := {}
			for x5: Dictionary in at(15.5 * 60.0):
				at3[x5["key"]] = x5              # (by person: two of a place may have one name, seed 5)
			for bz: Dictionary in TownModel.plan_town(sv, town):
				var names: Array = (town["people"] as Dictionary).get(String(bz["building_id"]), [])
				if names.is_empty():
					var ty := (tw.rec["buildings"] as Array).filter(func(b2: Dictionary) -> bool: return String(b2["id"]) == String(bz["building_id"]))
					if not ty.is_empty() and String(ty[0]["role"]) == "home":
						print("NOTE   %s in a dwelling house whose grown people all work elsewhere: the card finds no name (TownSizes.people_of, cloud CT)" % bz["kind"])
						continue
					nobody.append("%s %s (%s)" % [who, bz["kind"], "%s %s" % [ty[0]["type"], ty[0]["role"]] if not ty.is_empty() else "no house"])
			for r5: Dictionary in tw.cast["residents"]:
				if String(r5["work"]) != "" and String(r5["role"]) != "innkeep" and not (tw.ctx["sellers"] as Dictionary).has(String(r5["id"])) and not r5.has("visitor"):
					var d5: Vector2 = (tw.pieces[String(r5["work"])] as Dictionary)["door"]
					if (at3[String(r5["id"])]["pos"] as Vector2).distance_to(d5) > 6.0:
						nobody.append("%s %s is %.0f m from his door" % [who, r5["name"], (at3[String(r5["id"])]["pos"] as Vector2).distance_to(d5)])
			# ---- the doors
			var in_house := {}
			var folk: Array = tw.cast["residents"]
			for r4: Dictionary in folk:
				if not r4.has("visitor"):
					in_house[String(r4["home"])] = PackedInt32Array()
			for ri in folk.size():
				var hrs := CityDay.hours_of_day(folk[ri], ri, tw.ctx, tw.day)
				for h5 in range(8, 18):
					if hrs[h5][0] in ["home", "inn"] and in_house.has(hrs[h5][1]) and not h5 in in_house[hrs[h5][1]]:
						in_house[hrs[h5][1]] = (in_house[hrs[h5][1]] as PackedInt32Array) + PackedInt32Array([h5])
			var by_door := PackedStringArray()
			for h6 in range(8, 18):
				var open := in_house.values().filter(func(p: PackedInt32Array) -> bool: return h6 in p).size()
				by_door.append("%d:%d" % [h6, open])
				if open * 10 < in_house.size() * 6 - 5 and h6 != 8:      # (to the nearest house: of four houses two and a half are asked for, not three)
					shut.append("%s at %d: %d of %d" % [who, h6, open, in_house.size()])
			print("NOTE   doors with somebody behind them, of %d: %s" % [in_house.size(), " ".join(by_door)])
			# ---- a feast and a sorrow
			var people := (tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool: return not r.has("visitor")).size()
			give(tw, {"feast": true})
			var joy := of(at(18.7 * 60.0), "centre").size()
			var in_inn := at(20.8 * 60.0).filter(func(x6: Dictionary) -> bool: return x6["kind"] == CityDay.INN and String(sc.agent(x6["key"]).r["role"]) != "innkeep").size()
			if VillageDay.tap_of(tw.cast) != "" and in_inn < 2:
				kept.append("%s: %d in the inn on the feast's evening" % [who, in_inn])
			give(tw, {"sorrow": true})
			var sad := at(11.4 * 60.0)      # they have been called at ten, and the farthest has a quarter of an hour to walk
			# In worldgen's large villages the farthest have two hundred metres and more through the lanes, two hours of the clock: whoever is on his way
			# to them counts, but half of the third asked for must stand there.
			var there := of(sad, "mourn").size()
			var stood := there + sad.filter(func(x9: Dictionary) -> bool: return x9["kind"] == "mourn" and x9["phase"] == "walk").size() if there * 6 >= people else there
			var toil := of(sad, "field").size()
			VillageDay.planted = "deaf"
			give(tw, {"sorrow": true})
			deaf_seen += int(of(at(11.4 * 60.0), "mourn").is_empty())
			VillageDay.planted = own
			if joy * 2 < people or stood * 3 < people or toil > 0:
				kept.append("%s: %d of %d at the feast, %d mourn, %d in the fields" % [who, joy, people, stood, toil])
			# ---- where somebody is
			give(tw, {})
			var sid := int(tw.rec["settlement_id"])
			if sid != 0:
				var now := at(9.7 * 60.0)
				var kinds := {}
				for x: Dictionary in now:
					kinds[x["key"]] = x
				var ahead := sc.everybody(sid, 18.6)
				for e: Dictionary in sc.everybody(sid):
					if kinds.has(e["key"]) and (e["kind"] != kinds[e["key"]]["kind"] or (e["pos"] as Vector2).distance_to(kinds[e["key"]]["pos"]) > 0.01):
						lost.append("%s %s now %s, said %s" % [who, e["name"], kinds[e["key"]]["kind"], e["kind"]])
				var then := {}
				for x2: Dictionary in at(18.6 * 60.0):
					then[x2["key"]] = x2
				for e2: Dictionary in ahead:
					if then.has(e2["key"]) and e2["kind"] != then[e2["key"]]["kind"]:
						lost.append("%s %s at 18:36 %s, said %s" % [who, e2["name"], then[e2["key"]]["kind"], e2["kind"]])
				var sleepers := sc.everybody(sid, 2.0).filter(func(e3: Dictionary) -> bool: return e3["asleep"]).size()
				# a matter calls one to the well at nine, and he is there; let go, he has his own day again
				var one: Dictionary = (tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool: return String(r["work"]) == "" and String(r["age_band"]) == "adult")[0]
				var own := str(CityDay.hours_of_day(one, (tw.cast["residents"] as Array).find(one), tw.ctx, tw.day))
				var green: String = (tw.rec["centre_pieces"] as Array)[0]["type"]
				sc.call_out(sid, {String(one["id"]): [[8, 11, "centre", green]]})
				give(tw, {})
				var met := of(at(10.0 * 60.0), "centre").any(func(x3: Dictionary) -> bool: return x3["key"] == String(one["id"]))
				sc.call_out(sid, {String(one["id"]): [[0, 24, "home", one["home"]]]})
				met = met and of(at(10.0 * 60.0), "centre").all(func(x4: Dictionary) -> bool: return x4["key"] != String(one["id"]))
				# called to the green by a matter all day, and his word given to somebody for nine to ten: both are kept, each in its hours
				var tap := VillageDay.tap_of(tw.cast)
				if tap != "":
					sc.call_out(sid, {String(one["id"]): [[8, 18, "centre", green]]})
					sc.ask_out(sid, {String(one["id"]): [[9, 10, "queue", tap]]})
					give(tw, {})
					var hrs1 := CityDay.hours_of_day(one, (tw.cast["residents"] as Array).find(one), tw.ctx, tw.day)
					met = met and hrs1[9] == ["queue", tap] and hrs1[8] == ["centre", green] and hrs1[12] == ["centre", green]
					sc.ask_out(sid, {})
				sc.call_out(sid, {})
				give(tw, {})
				if not met or str(CityDay.hours_of_day(one, (tw.cast["residents"] as Array).find(one), tw.ctx, tw.day)) != own:
					lost.append("%s: %s was called and %s" % [who, one["name"], "kept" if met else "did not come"])
				if sleepers < people - 3:
					lost.append("%s: %d of %d asleep at two" % [who, sleepers, people])
			same = same and str(at(17.2 * 60.0)) == str(at(17.2 * 60.0))
			sc._sleep(tw)
		if lit == "":
			lit = _carried(dz, w, sv)
		sc.free()
		w.free()
	_ok(n >= 1, "the near countries have %d villages with a day of their own, %d with fields" % [n, with_land])
	_ok(land.is_empty() and idle_seen == with_land, "VD1 in the fields on a summer's morning, each on his strip, hardly any in winter; planted: found in %d" % idle_seen, ", ".join(land))
	_ok(dry.is_empty(), "VD2 at the well in the morning", ", ".join(dry))
	_ok(night.is_empty(), "VD3 nobody is abroad by night", ", ".join(night.slice(0, 6)))
	_ok(kept.is_empty() and deaf_seen == n, "VD4 a feast and a sorrow are kept by the whole place; planted: found in %d" % deaf_seen, ", ".join(kept))
	_ok(lost.is_empty(), "VD5 where somebody is, now and later, is what the crowd does with him", "%d: %s" % [lost.size(), ", ".join(lost.slice(0, 6))])
	_ok(shut.is_empty(), "VD7 by day most doors have somebody behind them", ", ".join(shut.slice(0, 6)))
	_ok(nobody.is_empty(), "VD8 every house of work with a card has its keeper among the people", "%d: %s" % [nobody.size(), ", ".join(nobody.slice(0, 8))])
	_ok(lamp.is_empty() and dark == villages, "VD9 one lantern goes from door to door in each of %d villages, 21 to 2; planted: found in %d" % [villages, dark], ", ".join(lamp.slice(0, 6)))
	_ok(lit == "" and villages == 0 or lit == "lantern, light 1, by day nothing", "VD9 drawn, he has it in his hand, lit; by day he has not", lit)
	_ok(same, "VD6 the same day twice")
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
