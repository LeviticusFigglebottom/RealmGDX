extends SceneTree
## Who stands where, at eight, twelve, seventeen and twenty-one o'clock of a plain day, in places of every size (the lead, 30 December:
## "by their own trade and age, not everybody at the well at noon"). The days are those the game gives: VillageDay in the small places, CityDay
## in the towns, over the crowd's own roster.
##   WW1  at none of the hours do more stand at one thing than have something to do there: a well, a working thing, a bench by the crowd's own
##        counts; at any other thing of the open ground no more than one in five of the place, and never more than eight
##   WW2  nobody is sent to a place that does not fit his age: no child at a trade or an inn, nobody without a trade at one all day
##   WW3  at noon some are out and some are in, in every place
##   WW4  planted: a day that sends everybody to the well at noon is caught by WW1
##   godot --headless --path game --script res://world/region/tests/test_who_stands_where.gd [-- seeds=1,2] [table=1]

const Cost := preload("res://world/region/tools/wide_cost.gd")
const HOURS: Array[int] = [8, 12, 17, 21]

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


func _ok(c: bool, what: String, bad: Array = []) -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if bad.is_empty() else " -- %d: %s" % [bad.size(), "; ".join(PackedStringArray(bad.slice(0, 10)))]])


func _initialize() -> void:
	_run.call_deferred()


## The rows of one hour: what each does -> how many, and each thing of the open -> who stands there.
func _look(tw: SettlementCrowd.Town, h: int) -> Dictionary:
	clock.set_minute(h * 60.0 + 20.0)
	var does := {}
	var at := {}
	var out := 0
	for x: Dictionary in sc.roster_at(h * 60.0 + 20.0):
		var a: SettlementCrowd.Agent = sc.agent(x["key"])
		if a.town != tw:
			continue
		var k := "on the way" if x["phase"] == "walk" else String(x["kind"]) + (" (in)" if x["phase"] == "indoors" else "")
		does[k] = int(does.get(k, 0)) + 1
		if x["phase"] == "indoors":
			continue
		out += 1
		if x["phase"] == "at":
			var spot: Dictionary = a.spots[x["entry"]]
			if not String(x["kind"]) in ["home", "field"]:
				(at.get_or_add(String(spot["anchor"]), []) as Array).append([a, spot])
	return {"does": does, "at": at, "out": out}


func _most(tw: SettlementCrowd.Town, anchor: String, who: Array) -> int:
	var spot: Dictionary = who[0][1]
	if String(spot["kind"]) == "yard":
		return SettlementCrowd.YARD_MOST
	if bool(spot.get("well", false)):
		return maxi(3, tw.agents.size() / 12)
	return clampi(tw.agents.size() / 5, 3, 8)


func _name(tw: SettlementCrowd.Town, anchor: String) -> String:
	if anchor.begins_with("piece:"):
		return String(tw.rec["centre_pieces"][int(anchor.get_slice(":", 1))]["type"])
	for b: Dictionary in tw.rec["buildings"]:
		if anchor == "b:" + String(b["id"]):
			return String(b["type"])
	return anchor


func _crowded(tw: SettlementCrowd.Town, look: Dictionary) -> Array:
	var out: Array = []
	for anchor: String in look["at"]:
		var who: Array = look["at"][anchor]
		if who.size() > _most(tw, anchor, who):
			out.append("%d at the %s (%d are the most)" % [who.size(), _name(tw, anchor), _most(tw, anchor, who)])
	return out


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var crowded: Array = []
	var unfit: Array = []
	var noon: Array = []
	var tiers := {}
	var planted := 0
	var asked := 0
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
			sc._wake(tw)
			var small := VillageDay.has_day(tw.rec)
			var ctx := {}
			if small:
				ctx = VillageDay.context(tw.rec, tw.cast, sv)
			else:
				var shops := {}
				for b: Dictionary in TownModel.plan_town(sv, TownSizes.from_record(tw.rec)):
					shops[String(b["building_id"])] = String(b["kind"])
				ctx = CityDay.context(tw.rec, tw.cast, shops, sv)
			var st := {"absent": {}, "season": 1, "feast": false, "sorrow": false, "crises": [], "rest": false, "market": false, "curfew_from": -1}
			sc.day_of_town(tw.idx, st, ctx)
			var who := "s%d %s, a %s of %d" % [sv, tw.rec["name"], tw.rec["tier"], tw.agents.size()]
			tiers[String(tw.rec["tier"])] = true
			print("PLACE %s" % who)
			for h: int in HOURS:
				var look := _look(tw, h)
				var top := ["", 0]
				for anchor: String in look["at"]:
					if (look["at"][anchor] as Array).size() > int(top[1]):
						top = [_name(tw, anchor), (look["at"][anchor] as Array).size()]
				print("  %02d  %3d out of doors; most at one thing: %d at the %s; %s" % [h, look["out"], top[1], top[0], str(look["does"]).replace("\"", "")])
				crowded.append_array(_crowded(tw, look).map(func(t: String) -> String: return "%s, %d o'clock: %s" % [who, h, t]))
				if h == 12 and (int(look["out"]) == 0 or int(look["out"]) == tw.agents.size()):
					noon.append("%s: %d out" % [who, look["out"]])
			for a: SettlementCrowd.Agent in tw.agents:
				var plan := CityDay.hours_of_day(a.r, a.ri, tw.ctx, tw.day)
				var child := String(a.r.get("age_band", "")) == "child"
				var strolls := 2 if small else 2 * int(SettlementPeople._data(SettlementPeople.PEOPLE_REL)["schedule"]["town"]["stay_h"])      # in a town who has no trade looks on at a workshop's door, once before noon and once after
				var at_work := plan.filter(func(p: Array) -> bool: return String(p[0]) == "work").size()
				if child and String(a.r.get("work", "")) == "" and (at_work > strolls or plan.any(func(p: Array) -> bool: return String(p[0]) == CityDay.INN)):
					unfit.append("%s: %s, a child, %d hours at a trade" % [who, a.name, at_work])
			# ---- planted: everybody to the well
			var well := (tw.rec["centre_pieces"] as Array).filter(func(p: Dictionary) -> bool: return String(p["type"]) in SettlementCrowd.WELLS)
			if small and not well.is_empty() and tw.agents.size() > 8:
				asked += 1
				var call := {}
				for a2: SettlementCrowd.Agent in tw.agents:
					call[String(a2.r["id"])] = [[11, 14, "centre", String(well[0]["type"])]]
				sc.day_of_town(tw.idx, st.merged({"called": call}))
				planted += int(not _crowded(tw, _look(tw, 12)).is_empty())
			sc._sleep(tw)
		sc.free()
		w.free()
	_ok(crowded.is_empty(), "WW1 no more at one thing than have something to do there", crowded)
	_ok(unfit.is_empty(), "WW2 by their own trade and age", unfit)
	_ok(noon.is_empty() and tiers.size() >= 2, "WW3 at noon some are out and some are in (%s)" % ", ".join(PackedStringArray(tiers.keys())), noon)
	_ok(asked > 0 and planted == asked, "WW4 planted: everybody at the well at noon is caught, %d of %d" % [planted, asked])
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)
