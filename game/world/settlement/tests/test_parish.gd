extends SceneTree
## A village and the hamlets of its parish (records of their own, each naming its village in `of`) are ONE settlement: the names bear the village's,
## law, armies, roads, notables, businesses and the ledger know one place under its number, and a country of an older number has no such hamlet.
##   godot --headless --path game --script res://world/settlement/tests/test_parish.gd [-- seeds=1,3 preset=old_empire]

const JourneyCountry := preload("res://world/settlement/tools/journey_country.gd")
const RoadRoutes := preload("res://world/roadlife/road_routes.gd")
const FAR_M := 320.0            # so far from his village's middle a man still walks to work
const BETWEEN_M := 25.0         # open ground between the last house of the one and the first of the other

class Region extends Node3D:
	var design: RegionDesign

class World extends Node3D:
	var region: Region

class Valley extends Node3D:
	var world: World
	var session: ValleySession

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _run() -> void:
	var seeds := "1,3"
	var preset := "old_empire"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.trim_prefix("seeds=")
		if a.begins_with("preset="):
			preset = a.trim_prefix("preset=")
	OS.set_environment("REALM_REGION", "1")
	var met := 0
	for sv: String in seeds.split(",", false):
		Quarter.tool_on = false
		var s3 := JourneyCountry.begin(int(sv), preset, 3)
		var old := RegionDesign.plan_for(s3, s3.active_settlement_id, s3.world_seed, {})
		_ok(not (old["hamlets"] as Array).any(func(h: Dictionary) -> bool: return h.has("of")), "PA1 seed %s: a country of number 3 has no hamlet of a village" % sv)
		Quarter.tool_on = true
		met += _parish(int(sv), preset)
	_ok(met > 0, "PA0 the journeys have %d hamlets of a village" % met)
	print("PARISH: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails > 0 else 0)


func _parish(sv: int, preset: String) -> int:
	var s := JourneyCountry.begin(sv, preset)
	var d := JourneyCountry.lay(sv, preset)
	var tag := "seed %d" % sv
	var recs: Array = d.settlement_recs
	var parts: Array = recs.filter(func(r: Dictionary) -> bool: return r.has("of"))
	var names := {}
	for i in recs.size():
		var rec: Dictionary = recs[i]
		_ok(not names.has(String(rec["name"])), "PA2 %s: '%s' is the name of one place" % [tag, rec["name"]])
		names[String(rec["name"])] = true
		if not rec.has("of"):
			continue
		var home := -1
		for k in recs.size():
			if String(recs[k]["hamlet_id"]) == String(rec["of"]):
				home = k
		_ok(home >= 0 and home < i, "PA3 %s: '%s' comes after its village %s" % [tag, rec["name"], rec["of"]])
		if home < 0:
			continue
		var v: Dictionary = recs[home]
		_ok(not v.has("of") and int(v["settlement_id"]) == int(rec["settlement_id"]), "PA3 %s: '%s' bears the number of its village" % [tag, rec["name"]])
		_ok(String(rec["name"]).contains(String(v["name"])), "PA2 %s: '%s' bears the name of %s" % [tag, rec["name"], v["name"]])
		var far := (rec["pos"] as Vector2).distance_to(v["pos"])
		_ok(far < FAR_M, "PA4 %s: '%s' lies %.0f m from the middle of its village" % [tag, rec["name"], far])
		var gap := INF
		for ba: Dictionary in rec["buildings"]:
			for bv: Dictionary in v["buildings"]:
				gap = minf(gap, (ba["pos"] as Vector2).distance_to(bv["pos"]) - SettlementPlanner.own_half(ba).length() - SettlementPlanner.own_half(bv).length())
		_ok(gap > BETWEEN_M, "PA4 %s: %.0f m of open ground between '%s' and its village" % [tag, gap, rec["name"]])
		var hm: Dictionary = (d.plan["hamlets"] as Array).filter(func(h: Dictionary) -> bool: return String(h["id"]) == String(rec["hamlet_id"]))[0]
		_ok((d.plan["roads"] as Array).any(func(r: Dictionary) -> bool: return String(r["from"]) == String(hm["node"]) or String(r["to"]) == String(hm["node"])), "PA4 %s: a road of the plan leads to '%s'" % [tag, rec["name"]])
		_ok((rec["buildings"] as Array).all(func(b: Dictionary) -> bool: return String(b["role"]) != "inn"), "PA4 %s: '%s' has no inn, the village has it" % [tag, rec["name"]])  # theme-lint: ok (a role id of the record)

	var sids := {}
	for r: Dictionary in recs:
		if int(r["settlement_id"]) != 0:
			sids[int(r["settlement_id"])] = true
	var roads := {}
	for rd: Dictionary in d.plan["roads"]:
		roads[String(rd["id"])] = {"pts": rd["points"], "len": float(rd["length_m"])}
	var net := RoadRoutes.graph(roads, d.plan)
	var ways := RoadWays.between(d.plan)
	for sid: int in sids:
		var v2 := SettlementPlaces.record_of(d, sid)
		_ok(not v2.has("of"), "PA5 %s: whoever seeks settlement %d comes to %s" % [tag, sid, v2["name"]])
		var node := ""
		for h: Dictionary in d.plan["hamlets"]:
			if String(h["id"]) == String(v2["hamlet_id"]):
				node = String(h["node"])
		if (net["sids"] as Dictionary).has(sid):
			_ok(String(net["sids"][sid]) == node, "PA5 %s: the road to %s ends in the village" % [tag, v2["name"]])
		_ok(ways.has(sid) and not (ways[sid] as Dictionary).has(sid), "PA5 %s: %s is no journey away from itself" % [tag, v2["name"]])
		var burn := SettlementPlanner.homes_of(d, sid)
		_ok(burn.all(func(id: String) -> bool: return (v2["buildings"] as Array).any(func(b2: Dictionary) -> bool: return String(b2["id"]) == id)), "PA5 %s: an attack on %s burns houses of the village" % [tag, v2["name"]])
	var from := SettlementPlanner.start_record(d, "any")
	_ok(not from.is_empty() and not from.has("of"), "PA5 %s: a journey that may begin anywhere begins in a village" % tag)

	var rg := Region.new()
	rg.design = d
	var w := World.new()
	w.region = rg
	var lv := Valley.new()
	lv.world = w
	lv.session = s
	var clock := ValleyClock.new()
	var crowd := SettlementCrowd.new()
	root.add_child(w)
	root.add_child(crowd)
	var notables: Array = s.chronicle.call(&"get_notables", 0)
	crowd.setup(w, clock, d, {"visuals": false, "world_seed": sv, "notables": notables})
	var lives := {}
	var twice := 0
	var known := 0
	for tw: SettlementCrowd.Town in crowd.towns:
		for r2: Dictionary in tw.cast["residents"]:
			var who := int(r2.get("person", 0))
			if who != 0:
				known += 1
				twice += 1 if lives.has(who) else 0
				lives[who] = true
	_ok(known > 0 and twice == 0, "PA6 %s: each of %d people of the Chronicle lives in one house (%d in two)" % [tag, known, twice])

	var life := TownLife.new()
	var towns := life.region_towns(lv)
	var seen := {}
	for t: Dictionary in towns:
		_ok(not seen.has(String(t["sid"])), "PA7 %s: one ledger for %s" % [tag, t["name"]])
		seen[String(t["sid"])] = true
		var bids := {}
		var same := 0
		for b3: Dictionary in TownModel.plan_town(sv, t):
			same += 1 if bids.has(String(b3["bid"])) else 0
			bids[String(b3["bid"])] = true
		_ok(same == 0, "PA7 %s: %d businesses of %s, no number twice" % [tag, bids.size(), t["name"]])
	var all := 0
	for t2: Dictionary in towns:
		all += (t2["buildings"] as Array).size()
	var stand := 0
	for r3: Dictionary in recs:
		var empty: Array = SettlementPeople.vacant_homes(r3)
		stand += (r3["buildings"] as Array).filter(func(b4: Dictionary) -> bool: return String(b4["role"]) != "ruin" and not empty.has(String(b4["id"]))).size()
	_ok(all == stand, "PA7 %s: every lived-in house of a parish is in its village's ledger, %d of %d" % [tag, all, stand])
	crowd.teardown()
	for n: Node in [crowd, w, rg, lv]:
		n.free()
	return parts.size()
