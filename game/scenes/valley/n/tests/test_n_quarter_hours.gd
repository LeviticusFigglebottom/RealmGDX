extends SceneTree
## Lane N: who is where by the hour in each kind of quarter, and what an outlying hamlet does in its village (QuarterDay, data/world/quarter_day.json,
## docs/cloud/n/QUARTER_HOURS.md). The hamlets are laid as worldgen lays them (Quarter.tool_on); lay=whole:1 is a whole journey with real villages, else one is made up,
## of a hamlet with an inn moved near to it.
##   QH1  who has a part in the quarter's work stands at its place in the middle of its hours, at arm's length from the next man, in no house
##   QH2  what wants two has two or none
##   QH3  the jetty and the bar are never left by day: not in a storm, on a day of rest or at a feast
##   QH4  on a day of rest nobody is at work that rests; in plain rain and in a storm only those are out whose work bears it
##   QH5  at the day's end the place stands together about its common thing, and not in the rain
##   QH6  somebody is at home at every hour in a farm and at a fold
##   QH7  the shepherd is with his flock where it grazes, by the water when it drinks, and home after it
##   QH8  a hamlet's people in their village: at the inn's in the evening, at the stalls on market day, at the feast; and home again by one
##   QH9  a place without quarters that is nobody's hamlet has nothing of all this, and the day is the same when it is laid twice
## Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_quarter_hours.gd [-- lay=fold:5,landing:7 (kind of quarter and seed)] [table=1] [plant=alone|one_saw|left|apart|wet|till_six]
## Planted: "alone" makes QH1 red, "one_saw" QH2, "left" QH6, "apart" QH8, "wet" QH4, "till_six" (nobody leaves his work sooner to go, as it was) QH8 with lay=whole:1.

const D := preload("res://world/region/region_design.gd")
const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
const PLAIN := {"absent": {}, "season": 1, "feast": false, "sorrow": false, "crises": [], "rest": false, "market": false, "walkers": {}, "lot": 5}
const STAYS_PUT := ["dir", "half", "half_l", "open", "rot", "sx", "rows"]

var passed := 0
var failed := 0
var sc: SettlementCrowd = null
var clock: ValleyClock = null
var bad := {}
var seen := {}                # kind of quarter -> the rows of its table that had people somewhere


class FakeRegion extends RefCounted:
	var design: RegionDesign = null


class FakeWorld extends Node3D:
	var region: Object = null

	func ground_y_at(_x: float, _z: float) -> float:
		return 0.0


func _ok(c: bool, what: String, why: Array = []) -> void:
	passed += int(c)
	failed += int(not c)
	print("  [%s] %s%s" % ["PASS" if c else "FAIL", what, "" if why.is_empty() else " -- %d: %s" % [why.size(), "; ".join(PackedStringArray(why.slice(0, 8)))]])


func _initialize() -> void:
	_run.call_deferred()


func _give(tw: SettlementCrowd.Town, more := {}, sky: StringName = &"") -> void:
	sc.day_of_town(tw.idx, PLAIN.merged(more, true), VillageDay.context(tw.rec, tw.cast, sc.seed_val, sc.day_opts(tw)))
	sc.sky(sky, 0.0, true)


func _at(m: float) -> Array:
	clock.set_minute(m)
	return sc.roster_at(m)


func _spot_of(x: Dictionary) -> Dictionary:
	return sc.agent(x["key"]).spots[x["entry"]]


func _run() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		args[a.get_slice("=", 0)] = a.get_slice("=", 1)
	QuarterDay.planted = String(args.get("plant", ""))
	for k in range(1, 10):
		bad[k] = []
	Quarter.tool_on = true
	SettlementPlanner.tool_tiers = [0, 0, 0, 0]
	var kinds := {}
	# HARNESS: every place of the country is made to live by the one trade, so that each kind is met whatever the land would give it.
	var niches: Dictionary = SettlementPlanner.quartered_rules()["quarters"]["niches"]
	var own_niches := niches.duplicate(true)
	for lay: String in String(args.get("lay", "farmyard:3,fold:5,landing:7,landing:8,saw_yard:1,pit_head:1,forge_yard:4,mill_yard:3,posting_yard:3,burners:1,orchard_yard:4,salt_pans:7,pilgrims_close:5,post:6,pens:8,hide_yard:1,whole:1")).split(","):
		var sv := lay.get_slice(":", 1)
		var t0 := Time.get_ticks_msec()
		for n: String in niches:
			niches[n] = [lay.get_slice(":", 0)] if lay.get_slice(":", 0) != "whole" else own_niches[n]
		if lay.begins_with("whole:"):              # a journey's own country, whole, with worldgen's villages and their outlying hamlets
			SettlementPlanner.tool_tiers = []
			OS.set_environment("REALM_REGION", "1")
		var dz := _design(int(sv)) if not lay.begins_with("whole:") else JourneyCountry.lay(int(sv), "old_empire")
		var t1 := Time.get_ticks_msec()
		_villages(dz)
		var w := FakeWorld.new()
		var rg := FakeRegion.new()
		rg.design = dz
		w.region = rg
		root.add_child(w)
		clock = ValleyClock.new()
		sc = SettlementCrowd.new()
		root.add_child(sc)
		sc.setup(w, clock, dz, {"visuals": false, "world_seed": int(sv)})
		for tw: SettlementCrowd.Town in sc.towns:
			if not QuarterDay.has_day(tw.rec):
				continue
			sc._wake(tw)
			for q: Dictionary in tw.rec["quarters"]:
				kinds[String(q["kind"])] = int(kinds.get(String(q["kind"]), 0)) + 1
			_place(tw, "s%s %s, %s" % [sv, tw.rec["name"], tw.rec["quarters"][0]["kind"]], args.has("table"))
			sc._sleep(tw)
		sc.free()
		w.free()
		print("  %s: the country %.1f s, its people %.1f s" % [lay, (t1 - t0) / 1000.0, (Time.get_ticks_msec() - t1) / 1000.0])
	print("  kinds: %s" % str(kinds))
	for k2: String in kinds:
		var none: Array = (QuarterDay.rules()["parts"][k2] as Array).map(func(r: Dictionary) -> String: return String(r["id"])).filter(func(i: String) -> bool: return not (seen.get(k2, {}) as Dictionary).has(i)) if (QuarterDay.rules()["parts"] as Dictionary).has(k2) else []
		print("  %s: done by somebody %s; by nobody in any of them %s" % [k2, str((seen.get(k2, {}) as Dictionary).keys()), str(none)])
	_ok(not kinds.is_empty(), "%d kinds of quarter looked at" % kinds.size())
	_ok(bad[1].is_empty() and not seen.is_empty(), "QH1 each at his place in the quarter's work", bad[1])
	_ok(bad[2].is_empty(), "QH2 two or none", bad[2])
	_ok(bad[3].is_empty(), "QH3 the jetty and the bar are never left by day", bad[3])
	_ok(bad[4].is_empty(), "QH4 rest and weather", bad[4])
	_ok(bad[5].is_empty(), "QH5 the day's end about the common thing", bad[5])
	_ok(bad[6].is_empty(), "QH6 somebody is always at home", bad[6])
	_ok(bad[7].is_empty(), "QH7 the shepherd with his flock", bad[7])
	_ok(bad[8].is_empty(), "QH8 the hamlet in its village", bad[8])
	_ok(bad[9].is_empty(), "QH9 nothing of it where there are no quarters; twice the same", bad[9])
	print("SUMMARY %d passed, %d failed" % [passed, failed])
	quit(0 if failed == 0 else 1)


## worldgen's country to show the kinds in (docs/cloud/QUARTERS.md names the seeds), every place a hamlet.
func _design(sv: int) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sv)
	var plan := D.make_plan(sv, [], 0, {})
	var k := 100
	for h: Dictionary in plan["hamlets"]:
		if String(h["id"]) != "hub":
			h["tier"] = 0
			k += 1
			if int(h.get("settlement_id", 0)) == 0:
				h["settlement_id"] = k
	var d := D.new()
	d.setup(bel, sv, plan, true)
	return d


# ------------------------------------------------------------------ a village of our own making

## The last hamlet with an inn becomes the village of the next one: moved to 180 m from it, with a stall.
func _villages(dz: RegionDesign) -> void:
	var recs: Array = dz.settlement_recs
	if recs.any(func(r: Dictionary) -> bool: return r.has("of")):
		return                                       # it has real ones
	for i in range(recs.size() - 1, -1, -1):
		if String(recs[i].get("inn", "")) == "" or recs.size() < 2:
			continue
		var j := (i + 1) % recs.size()
		var dir := Vector2.from_angle(1.1)
		var core: Dictionary = _moved(recs[i], (recs[j]["pos"] as Vector2) + dir * 180.0 - (recs[i]["pos"] as Vector2), "")
		core.erase("quarters")                       # (a core has its own quarters; here it is a plain old village)
		core["tier"] = "village"
		(core["centre_pieces"] as Array).append({"type": SettlementStall.TYPE, "pos": (core["pos"] as Vector2) + Vector2(5.0, 3.0), "rot": 0})
		recs[i] = core
		recs[j]["of"] = core["hamlet_id"]
		recs[j]["settlement_id"] = core["settlement_id"]
		return


func _moved(v: Variant, by: Vector2, key: String) -> Variant:
	match typeof(v):
		TYPE_VECTOR2:
			return v if key in STAYS_PUT else (v as Vector2) + by
		TYPE_RECT2:
			return Rect2((v as Rect2).position + by, (v as Rect2).size)
		TYPE_PACKED_VECTOR2_ARRAY:
			var out := PackedVector2Array()
			for p: Vector2 in v:
				out.append(p + by)
			return out
		TYPE_DICTIONARY:
			var d := {}
			for k: Variant in v:
				d[k] = _moved(v[k], by, str(k))
			return d
		TYPE_ARRAY:
			var a: Array = []
			for n in (v as Array).size():
				a.append(_moved(v[n], by, "dir" if key == "edge_at" and n == 1 else key))
			return a
	return v


# ------------------------------------------------------------------ one place

func _in_house(rec: Dictionary, p: Vector2) -> bool:
	for b: Dictionary in rec["buildings"]:
		var q := p - (b["pos"] as Vector2)
		var h: Vector2 = b.get("half_l", b["half"])
		if b.has("half_l") and b.has("dir"):
			var d: Vector2 = (b["dir"] as Vector2).normalized()
			q = Vector2(q.dot(Vector2(d.y, -d.x)), q.dot(d))
		if absf(q.x) < h.x and absf(q.y) < h.y:
			return true
	return false


func _place(tw: SettlementCrowd.Town, who: String, table: bool) -> void:
	var folk: Array = tw.cast["residents"]
	var q: Dictionary = tw.rec["quarters"][0]
	var kind := String(q["kind"])
	_give(tw)
	var ctx := tw.ctx
	var rows := {}                                   # row id -> [resident ids]
	for id: String in ctx["jobs"]:
		for j: Dictionary in ctx["jobs"][id]:
			(rows.get_or_add(String(ctx["parts"][int(j["part"])]["row"]), {}) as Dictionary)[id] = true
	for r0: String in rows:
		(seen.get_or_add(kind, {}) as Dictionary)[r0] = true
	print("PLACE %s: %d houses, %d people, inn %s, of %s, common %s, at work %s, stays %s" % [who, (tw.rec["buildings"] as Array).size(), folk.size(), "yes" if String(ctx["tap"]) != "" else "no",
		tw.rec.get("of", "-"), str((q["common"] as Dictionary).get("type", "")), str(rows.keys().map(func(k: String) -> String: return "%s %d" % [k, (rows[k] as Dictionary).size()])), ctx["stays"]])
	print("  people %s" % ", ".join(PackedStringArray(folk.map(func(r: Dictionary) -> String: return "%s%s%s" % [r["age_band"], " " + String((ctx["trades"] as Dictionary).get(String(r["work"]), "")) if String(r["work"]) != "" else "", " (house)" if (ctx["water"] as Dictionary).has(String(r["id"])) else ""]))))
	# ---- QH1, 2: each at his place, in the season that has work for him
	var table_of: Array = (QuarterDay.rules()["parts"] as Dictionary).get(kind, [])
	for row: Dictionary in table_of:
		var n := (rows.get(String(row["id"]), {}) as Dictionary).size()
		if bool(row.get("pair", false)) and n == 1:
			bad[2].append("%s: one alone at %s" % [who, row["id"]])
	if rows.is_empty() and not table_of.is_empty() and folk.size() > 9 and int(ctx["fields"]) == 0:      # (a farm without beasts or a barn has its fields)
		bad[1].append("%s: nobody of %d has a part in it" % [who, folk.size()])
	for si in 4:
		_give(tw, {"season": si})
		for id: String in tw.ctx["jobs"]:
			for j: Dictionary in tw.ctx["jobs"][id]:
				for s: Array in j["spans"][si]:
					if int(s[1]) - int(s[0]) < 2 or int(s[0]) < 6:
						continue
					var x: Array = _at((int(s[1]) - 1) * 60.0 + 50.0).filter(func(y: Dictionary) -> bool: return y["key"] == id)
					if x.is_empty():
						continue
					var part: Dictionary = tw.ctx["parts"][int(j["part"])]
					# (water, beasts and the like of a small place may take an hour out of it; the place is what is asked)
					if x[0]["kind"] == "part" and x[0]["phase"] == "at":
						if _in_house(tw.rec, x[0]["pos"]):
							bad[1].append("%s, season %d: %s stands in a house at %s" % [who, si, id, part["row"]])
					elif not (x[0]["kind"] == "part" and x[0]["phase"] == "indoors"):
						bad[1].append("%s, season %d, %d:50: %s, %s, is %s %s" % [who, si, int(s[1]) - 1, id, part["row"], x[0]["phase"], x[0]["kind"]])
	_give(tw)
	for h in [9, 11, 15]:
		var out: Array = _at(h * 60.0 + 45.0).filter(func(y: Dictionary) -> bool: return y["phase"] == "at" and y["kind"] == "part")
		for i in out.size():
			for k in i:
				if (out[i]["pos"] as Vector2).distance_to(out[k]["pos"]) < 0.8:
					bad[1].append("%s, %d:45: two in one place, %s and %s" % [who, h, _spot_of(out[i])["row"], _spot_of(out[k])["row"]])
	# ---- QH3, 4
	for day: Array in [["rest", {"rest": true}, &""], ["feast", {"feast": true}, &""], ["storm", {}, &"hard"], ["rain", {}, &"pour"], ["snow", {"season": 3}, &"wet"], ["plain", {}, &""]]:
		_give(tw, day[1], day[2])
		for h2 in range(8, 18):
			var on := {}
			for y: Dictionary in _at(h2 * 60.0 + 45.0):
				if y["kind"] != "part" or y["phase"] != "at":
					continue
				var s2 := _spot_of(y)
				on[String(s2["row"])] = true
				if day[2] != &"" and String(s2["sky"]) == "in" or day[2] == &"hard" and String(s2["sky"]) != "any":
					bad[4].append("%s, %s %d:45: %s goes on" % [who, day[0], h2, s2["row"]])
				if day[0] == "rest" and String(s2["row"]) != "dusk" and not table_of.any(func(r: Dictionary) -> bool: return r["id"] == s2["row"] and bool(r.get("rest", false))):
					bad[4].append("%s, day of rest %d:45: %s goes on" % [who, h2, s2["row"]])
			for post: Array in [["ferry"], ["bar", "bar_late"], ["sentry", "sentry_late"], ["clamp", "clamp_late"]]:
				if post.any(func(p: String) -> bool: return rows.has(p)) and not post.any(func(p: String) -> bool: return on.has(p)):
					if post.size() == 1 or post.all(func(p: String) -> bool: return rows.has(p)):
						bad[3].append("%s, %s %d:45: %s is empty" % [who, day[0], h2, post[0]])
		if table:
			for h3 in range(5, 24):
				var c := {}
				for y2: Dictionary in _at(h3 * 60.0 + 45.0):
					if y2["phase"] != "indoors" or y2["kind"] in ["part", "core"]:
						var name := "walk" if y2["phase"] == "walk" else String(_spot_of(y2).get("row", _spot_of(y2).get("what", y2["kind"])))
						c[name] = int(c.get(name, 0)) + 1
				print("  %-6s %02d:45 %s" % [day[0], h3, str(c).replace("\"", "")])
	# ---- QH5
	for si2 in 4:
		_give(tw, {"season": si2})
		var dh := int(QuarterDay._r("dusk")["hour"][si2])
		var c0: Vector2 = QuarterDay._common(q) if QuarterDay._shore(tw.rec).is_empty() else QuarterDay._shore(tw.rec)[0]
		var there: Array = _at(dh * 60.0 + 55.0).filter(func(y: Dictionary) -> bool: return y["phase"] == "at" and ((y["pos"] as Vector2).distance_to(c0) < 14.0 or String(_spot_of(y).get("row", "")) == "dusk") or y["phase"] == "walk" and String(_spot_of(y).get("row", "")) == "dusk")
		var could := _at(dh * 60.0 + 55.0).filter(func(y: Dictionary) -> bool: return not y["kind"] in ["work", "beasts", CityDay.INN, "inside", "yard", "core"] and (y["kind"] != "part" or String(_spot_of(y).get("row", "")) == "dusk") and String(tw.ctx["stays"]) != y["key"]).size()
		if there.size() * 2 < could and could > 3:
			bad[5].append("%s, season %d: %d of %d together" % [who, si2, there.size(), could])
			print("  DUSK %s season %d: %s" % [who, si2, ", ".join(PackedStringArray(_at(dh * 60.0 + 55.0).map(func(y: Dictionary) -> String: return "%s %s %s %s" % [sc.agent(y["key"]).age, sc.agent(y["key"]).r["work"], y["phase"], y["kind"]])))])
		for i2 in there.size():
			for k2 in i2:
				if there[i2]["phase"] == "at" and there[k2]["phase"] == "at" and (there[i2]["pos"] as Vector2).distance_to(there[k2]["pos"]) < 0.7:
					bad[5].append("%s, season %d: %s in %s" % [who, si2, there[i2]["kind"], there[k2]["kind"]])
			var sh := QuarterDay._shore(tw.rec)
			if not sh.is_empty() and there[i2]["phase"] == "at" and String(_spot_of(there[i2]).get("row", "")) == "dusk" and ((there[i2]["pos"] as Vector2) - (sh[0] as Vector2)).dot(sh[1]) > 0.0:
				bad[5].append("%s, season %d: one stands in the water" % [who, si2])
			if there[i2]["phase"] == "at" and _in_house(tw.rec, there[i2]["pos"]):
				bad[5].append("%s, season %d: one in a house (%s, %s, %s at %s)" % [who, si2, there[i2]["key"], there[i2]["kind"], _spot_of(there[i2]).get("anchor", ""), (there[i2]["pos"] as Vector2).snappedf(0.1)])
	_give(tw, {}, &"pour")
	if _at(18 * 60.0 + 55.0).any(func(y: Dictionary) -> bool: return y["phase"] == "at" and String(_spot_of(y).get("row", "")) == "dusk"):
		bad[5].append("%s: they stand in the rain" % who)
	# ---- QH6
	if kind in ["fold", "farmyard"]:
		for day2: Dictionary in [{}, {"rest": true}, {"feast": true}, {"market": true}]:
			_give(tw, day2)
			var keeps := String(tw.ctx["stays"])
			if keeps == "":
				bad[6].append("%s: nobody keeps the hearth" % who)
			for h4 in 24:
				for y6: Dictionary in _at(h4 * 60.0 + 30.0):       # (beasts of so small a place are his too)
					if String(y6["key"]) == keeps and not y6["kind"] in ["home", "beasts"]:
						bad[6].append("%s, %s %d:30: who keeps the hearth is at %s" % [who, str(day2.keys()), h4, y6["kind"]])
				if not _at(h4 * 60.0 + 30.0).any(func(y: Dictionary) -> bool: return y["phase"] == "indoors" and not y["kind"] in ["part", "core"]):
					bad[6].append("%s, %s %d:30: every house is empty" % [who, str(day2.keys()), h4])
	# ---- QH7
	_give(tw)
	if rows.has("flock"):
		var id7 := String((rows["flock"] as Dictionary).keys()[0])
		var f := {}
		for f0: Dictionary in QuarterDay._beasts(tw.rec, sc.seed_val, sc.day_opts(tw)["land"]):
			if f.is_empty() and f0.has("day") and String(f0["species"]) in ["sheep", "goat"]:
				f = f0
		if not f.is_empty():
			var day7: Dictionary = f["day"]
			var a7 := sc.agent(id7)
			_at(11 * 60.0)
			if a7.pos2.distance_to(day7["at"]) > float(day7["radius_m"]) + 1.0:
				bad[7].append("%s: %.0f m from his flock at eleven, %s %s" % [who, a7.pos2.distance_to(day7["at"]), a7.phase, a7.place_kind])
			if day7.has("drink"):
				_at(17 * 60.0 + 55.0)
				if a7.pos2.distance_to(day7["drink"]["at"]) > float(day7["drink"]["radius_m"]) + 12.0 and a7.phase != &"walk":      # (a long way to it: he is on it)
					bad[7].append("%s: %.0f m from the water at five to six" % [who, a7.pos2.distance_to(day7["drink"]["at"])])
			_at(21 * 60.0)
			if a7.pos2.distance_to(tw.rec["pos"]) > float(tw.rec["radius"]) + 20.0 and a7.place_kind != "core" and a7.phase != &"walk":
				bad[7].append("%s: at nine at night he is still out" % who)
			print("  flock %s: grass %.0f m from the middle, water %s" % [f["species"], (day7["at"] as Vector2).distance_to(tw.rec["pos"]), "yes" if day7.has("drink") else "no"])
	# ---- QH8
	if String(tw.rec.get("of", "")) != "":
		_with_core(tw, who)
	# ---- QH9
	_give(tw)
	var once := _digest(tw)
	_give(tw, {"lot": 6})
	_give(tw)
	if _digest(tw) != once:
		bad[9].append("%s: laid again it is another day" % who)
	var old: Dictionary = tw.rec.duplicate()
	old.erase("quarters")
	old.erase("of")
	var octx := VillageDay.context(old, tw.cast, sc.seed_val, sc.day_opts(tw).merged({"core": {}}, true))
	if not (octx["jobs"] as Dictionary).is_empty() or not (octx["dusk"] as Array).is_empty() or not (octx["core"] as Dictionary).is_empty() or String(octx["stays"]) != "":
		bad[9].append("%s without its quarters still has a quarter's day" % who)


func _digest(tw: SettlementCrowd.Town) -> int:
	var h := 0
	for hh in 24:
		for x: Dictionary in _at(hh * 60.0 + 33.0):
			h = hash("%d %s %s %s" % [h, x["key"], x["kind"], (x["pos"] as Vector2).snappedf(0.01)])
	return h


func _with_core(tw: SettlementCrowd.Town, who: String) -> void:
	var core := sc.core_of(tw)
	var pa: Dictionary = tw.ctx["core"]
	var road := NeighbourWalk.length(tw.way_home)
	if core != null and pa.is_empty() and road > float(QuarterDay._r("core")["far_m"]) and QuarterDay.planted != "apart":
		print("  NOTE %s: %.0f m by road to its village: nobody goes there and back of an evening" % [who, road])
		return
	if core == null or pa.is_empty():
		bad[8].append("%s: its village is not known to it" % who)
		return
	var c: Vector2 = core.rec["pos"]
	var inn := {}
	for b: Dictionary in core.rec["buildings"]:
		if String(b["id"]) == String(pa["tap"]):
			inn = b
	var grown := (tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool: return String(r["age_band"]) != "child").size()
	var nights := 0
	var goers := (tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool:      # who could go of an evening: grown, no post, no stall, not him who keeps the hearth
		return String(r["age_band"]) != "child" and String(r["role"]) != "innkeep" and String(tw.ctx["stays"]) != String(r["id"]) and not (tw.ctx["sellers"] as Dictionary).has(String(r["id"])) \
			and not (tw.ctx["jobs"] as Dictionary).get(String(r["id"]), []).any(func(j: Dictionary) -> bool: return bool(j["rest"]))).size()
	var sums := 0
	for lot in range(1, 8):
		_give(tw, {"lot": lot})
		var sit: Array = _at(20 * 60.0 + 30.0).filter(func(y: Dictionary) -> bool: return y["kind"] == "core" and y["phase"] == "indoors")
		nights += int(not sit.is_empty())
		sums += sit.size()
		for y: Dictionary in sit:
			var w := sc.whereabouts(int(tw.rec["settlement_id"]), String(y["key"]))
			if (y["pos"] as Vector2).distance_to(inn["door"]) > 4.0 or String(w.get("building", "")) != String(pa["tap"]):
				bad[8].append("%s: %s sits %.0f m from the inn, in '%s'" % [who, y["key"], (y["pos"] as Vector2).distance_to(inn["door"]), w.get("building", "")])
		for y3: Dictionary in _at(26 * 60.0 - 1440.0 + 55.0):
			if y3["kind"] == "core" and y3["phase"] != "walk" or (y3["pos"] as Vector2).distance_to(tw.rec["pos"]) > 120.0:
				bad[8].append("%s: %s is not home before three" % [who, y3["key"]])
	if float(pa["len"]) > float(QuarterDay._r("core")["evening"]["most_m"]):
		if nights > 0:
			bad[8].append("%s: %.0f m to the village's inn, and somebody goes" % [who, pa["len"]])
	elif String(ctx_tap(tw)) == "" and nights == 0 and goers > 1:
		bad[8].append("%s: somebody in the village's inn on %d of 7 nights" % [who, nights])
	var most := 0
	for m0 in range(0, 6 * 200, 20):                    # six market days, of each the hours before noon
		if m0 % 200 == 0:
			_give(tw, {"market": true, "lot": m0 / 200})
		var m := 9 * 60 + 30 + m0 % 200
		most = maxi(most, _at(m).filter(func(y: Dictionary) -> bool: return y["kind"] == "core" and y["phase"] == "at" and (y["pos"] as Vector2).distance_to(c) < 90.0).size())
	var could := (tw.cast["residents"] as Array).filter(func(r: Dictionary) -> bool: return String(r["work"]) == "" and String(r["age_band"]) != "child" and not (tw.ctx["jobs"] as Dictionary).has(String(r["id"])) and String(tw.ctx["stays"]) != String(r["id"])).size()
	if most == 0 and could > 3 and bool(pa["stall"]):
		bad[8].append("%s: nobody at the village's stalls on market day" % who)
	_give(tw, {"feast": true})
	var feast := _at(17 * 60.0).filter(func(y: Dictionary) -> bool: return y["kind"] == "core" and y["phase"] == "at" and (y["pos"] as Vector2).distance_to(c) < 90.0).size()
	if feast * 2 < grown - 2:
		bad[8].append("%s: %d of %d at the feast" % [who, feast, grown])
	print("  core %s: %.0f m, inn on %d of 7 nights (%d in all), %d at the stalls, %d at the feast" % [who, pa["len"], nights, sums, most, feast])


func ctx_tap(tw: SettlementCrowd.Town) -> String:
	return String(tw.ctx["tap"])
