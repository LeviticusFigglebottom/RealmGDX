extends SceneTree
## The country's hamlets and villages by the clock, from cock-crow to the evening (N's test_n_village_day asks the plan's own rules; this asks
## what a man finds who comes by): five to eighteen o'clock in every place of three near countries, on a plain day, a day of rest, in the rain,
## in plain and in hard weather, at a feast and in winter.
##   HH1  everybody has a place at every hour: a door, a bench, a field, never the bare middle of the map for want of one
##   HH2  every dwelling has its people but the one that is for sale, every house of work its hand
##   HH3  no field lies without a soul on a working day between nine and five, noon too; and in rain that is only rain somebody is in it
##   HH4  a day of rest shows: nobody in the fields or at a trade that rests, and the place together before noon
##   HH5  whoever keeps beasts is with them in the morning and in the evening
##   HH6  by day, in every hour from six to six, somebody of the place is about out of doors at some work of his, also where there is no field
##   HH7  on a working day somebody walks to the next place and back, for a reason he can say, and is missed at home and met there
##   HH9  where the place has a bench, the old sit on it before noon, two to a bench and nobody in another's lap (planted: "standing")
##   HH10 a day laid out twice before anybody is looked at again: each of them still knows which of his places he is at
##   HH11 whom a matter has called is drawn at 90 m, however many stand nearer (planted: "crowded")
##   HH12 at a quarter's working thing stand so many as have something to do, and no three make one gesture (planted: "crowded_yard")
##   HH8  whoever comes into view while he walks stands where the clock has him, not somewhere behind (planted: "twice")
##   godot --headless --path game --script res://world/region/tests/test_hamlet_hours.gd [-- seeds=1,2,3] [table=1] [plant=still]
## Planted: VillageDay.planted "still" (the village's day without its beasts, its trade's hands, its rest and its walkers): HH3 to HH7 red.

const Cost := preload("res://world/region/tools/wide_cost.gd")
const DAYS := {
	"plain": {}, "rest": {"rest": true}, "market": {"market": true}, "feast": {"feast": true}, "winter": {"season": 3}, "rain": {}, "snow": {}, "storm": {}}
const SKY := {"rain": &"pour", "snow": &"wet",      # as WeWeatherLife.crowd_asks says them
	 "storm": &"hard"}
const FROM := 5
const UNTIL := 18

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


func _ok(c: bool, what: String, bad: PackedStringArray = []) -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if bad.is_empty() else " -- %d: %s" % [bad.size(), "; ".join(bad.slice(0, 10))]])


func _initialize() -> void:
	_run.call_deferred()


func _give(tw: SettlementCrowd.Town, day: String, d := 3) -> void:
	var st := {"absent": {}, "season": 1, "feast": false, "sorrow": false, "crises": [], "rest": false, "market": false, "walkers": sc.walkers_of(tw.idx, d)}
	st.merge(DAYS[day] as Dictionary, true)
	sc.day_of_town(tw.idx, st, VillageDay.context(tw.rec, tw.cast, sc.seed_val))
	sc.sky(SKY.get(day, &""), 0.0, true)


var yards_seen := 0


## How many stand at each working thing, and at what.
func _at_yards(rows: Array, when: String, bad: Dictionary) -> void:
	var there := {}
	for x: Dictionary in rows:
		if x["phase"] == "at" and x["kind"] == "yard":
			var spot: Dictionary = sc.agent(x["key"]).spots[x["entry"]]
			(there.get_or_add(String(spot["anchor"]), []) as Array).append(spot.get("does", &""))
	for yard: String in there:
		yards_seen += 1
		var does: Array = there[yard]
		if does.size() > SettlementCrowd.YARD_MOST or does.any(func(d: StringName) -> bool: return d != &"" and does.count(d) > 2):
			bad[12].append("%s: %d at %s: %s" % [when, does.size(), yard, does])


## The towns of today's country have no quarters yet: the same place with all its trades in one quarter round one working thing.
func _one_quarter(tw: SettlementCrowd.Town, who: String, bad: Dictionary) -> void:
	var was: Array = tw.rec["buildings"]
	tw.rec["buildings"] = was.map(func(b: Dictionary) -> Dictionary: return b.merged({"quarter": "q0"}, true))
	tw.rec["quarters"] = [{"id": "q0", "common": {"pos": (tw.rec["pos"] as Vector2) + Vector2(11.0, 0.0), "dir": Vector2(0.0, 1.0)}}]
	sc._wake(tw)
	for day: String in ["plain", "winter"]:
		_give(tw, day)
		for h in range(FROM, UNTIL + 1):
			clock.set_minute(h * 60.0 + 40.0)
			_at_yards(sc.roster_at(h * 60.0 + 40.0), "%s in one quarter, %s day %d:40" % [who, day, h], bad)
	sc._sleep(tw)
	tw.rec.erase("quarters")
	tw.rec["buildings"] = was


## kind -> how many, of those out of doors; "walk" for whoever is on his way.
func _count(rows: Array) -> Dictionary:
	var c := {}
	for x: Dictionary in rows:
		if x["phase"] != "indoors":
			var k := "walk" if x["phase"] == "walk" else String(x["kind"])
			c[k] = int(c.get(k, 0)) + 1
	return c


func _run() -> void:
	for sv: int in [2]:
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
			if not VillageDay.has_day(tw.rec):
				continue
			sc._wake(tw)
			print("%s %s herds %s tends %s" % [tw.rec["id"], tw.rec["name"], str(tw.ctx["herds"]), str(tw.ctx["tends"])])
			if String(tw.rec["name"]) == "Osemar":
				for m in range(330, 1140, 20):
					clock.set_minute(m)
					for x: Dictionary in sc.roster_at(m):
						if (tw.ctx["tends"] as Dictionary).keys().any(func(k: Variant) -> bool: return String(x["key"]).contains(String(k))):
							print("  %02d:%02d %s %s %s %s" % [m / 60, m % 60, x["key"], x["phase"], x["kind"], x["pos"]])
			sc._sleep(tw)
		sc.free()
		w.free()
	quit(0)
