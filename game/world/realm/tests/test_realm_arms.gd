extends SceneTree
## Cloud CT: where the realm's banner stands by the roads into the country towns, and what it shows (RealmArms; docs/cloud/ct/REALM.md), on
## the lands of a few seeds without the valley round them. Each check has its planted fault.
##   RA1  every country town has one by a road into it, at most one a road, off the carriageway, the water, the houses and one another
##   RA2  each looks away from its town, to whoever comes
##   RA3  the banner: one plinth, a mast and a cloth, three metres and a half at most, its foot on the ground; two realms, two cloths
##   RA4  at a border post one for each land, on its own side, across the road from the hut
##   RA5  a realm's seat has them where its record says, turned as it says
## Run: godot --headless --path game --script res://world/realm/tests/test_realm_arms.gd -- [seeds=1,2,3] [preset=old_empire]

const RT := preload("res://tests/roadlife/test_road_routes.gd")
const SitePlan := preload("res://world/grammar/valley_site_plan.gd")

var preset := "old_empire"
var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("RESULT realm_arms %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var seeds := "1,2,3,5"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seeds="):
			seeds = a.get_slice("=", 1)
		if a.begins_with("preset="):
			preset = a.get_slice("=", 1)
	for sd: String in seeds.split(","):
		_land(int(sd))
	_cloth()
	_post()
	_seat()


func _seat() -> void:
	var recs := [{"id": "hamlet_1", "settlement_id": 7, "compounds": [{"id": "seat", "arms": [[Vector2(10, 20), 0], [Vector2(14, 20), 1]]}]}, {"id": "hamlet_2", "settlement_id": 8, "compounds": []}, {"id": "hamlet_3", "settlement_id": 9}]
	var r := RealmArms.at_seats(recs, {7: {}, 8: {}, 9: {}})
	_gate("RA5", r.size() == 2 and int(r[0]["town"]) == 7 and (r[0]["at"] as Vector2) == Vector2(10, 20) and (r[0]["face"] as Vector2).is_equal_approx(SitePlan.turn(0, Vector2(0, 1))) and (r[1]["face"] as Vector2).is_equal_approx(SitePlan.turn(1, Vector2(0, 1))), "at a seat, where its record says", str(r))
	_gate("RA5p", RealmArms.at_seats(recs, {8: {}, 9: {}}).is_empty(), "planted: a place that is not walked has none")


func _land(sd: int) -> void:
	var s := ValleySession.new()
	if not bool(s.boot({"seed": sd, "player_slots": [0], "preset": preset, "config_overrides": {}}).get("ok", false)):
		_gate("RA1", false, "a session")
		return
	var hub: Dictionary = s.valley_map.hamlets[0]
	var land := ValleyLandscapeBuilder.new()
	land.prepare(int(s.world_seed), StringName(String(hub["biome"])), false)
	var plan := RegionDesign.plan_for(s, int(hub["settlement_id"]), int(s.world_seed), {})
	var settle := SettlementPlanner.journey_inputs(s, plan)
	var d := RegionDesign.new()
	d.settlement_facts = settle.get("facts", {})
	d.settlement_knobs = settle.get("knobs", {})
	d.setup(land, int(s.world_seed), plan, true)
	var rs := RegionRoadside.new()
	rs.setup(d, int(s.world_seed), {})
	var towns: Dictionary = RealmHere.read(s.chronicle, plan)["towns"]
	var us := Time.get_ticks_usec()
	var g := RealmArms.gates(rs, towns)
	us = Time.get_ticks_usec() - us
	var by := {}
	var bad: Array = []
	var turned: Array = []
	for r: Dictionary in g:
		by[r["town"]] = int(by.get(r["town"], 0)) + 1
		var at: Vector2 = r["at"]
		if String(r["id"]).ends_with(":in"):
			var rec: Dictionary = d.settlement_recs.filter(func(q: Dictionary) -> bool: return int(q.get("settlement_id", 0)) == int(r["town"]))[0]
			if not RealmArms._free(rs, rec, TownPride.solids_of(d, rec), at):
				bad.append("%s stands on something" % r["id"])
			for b: Dictionary in rec["buildings"]:
				if (b["pos"] as Vector2).distance_to(at) < 2.5:
					bad.append("%s stands in a house" % r["id"])
		elif rs.spot_refusal(at, RealmArms.RADIUS_M) != "":
			bad.append("%s: %s" % [r["id"], rs.spot_refusal(at, RealmArms.RADIUS_M)])
		if g.any(func(q: Dictionary) -> bool: return q["id"] != r["id"] and (q["at"] as Vector2).distance_to(at) < 12.0):
			bad.append("%s stands by another" % r["id"])
		var mid := Vector2.ZERO
		for h: Dictionary in plan["hamlets"]:
			if int(h.get("settlement_id", 0)) == int(r["town"]):
				mid = h["pos"]
		if (r["face"] as Vector2).dot((at - mid).normalized()) < -0.35:
			turned.append(r["id"])
	var none: Array = towns.keys().filter(func(sid: int) -> bool: return sid != int(hub["settlement_id"]) and not by.has(sid))
	_gate("RA1", none.is_empty() and bad.is_empty() and g.size() <= 12, "seed %d: %d banners before %d towns" % [sd, g.size(), by.size()], "none before %s; %s; %d us; %s" % [str(none), str(bad), us, "" if none.is_empty() else why(rs, none[0])])
	_gate("RA2", turned.is_empty(), "seed %d: they look to whoever comes" % sd, str(turned))
	if g.is_empty():
		return
	var on_way: Vector2 = rs.road_at(String((g[0]["id"] as String).get_slice(":", 2)), 20.0)[0]
	_gate("RA1p", rs.spot_refusal(on_way, RealmArms.RADIUS_M) != "", "planted: one in the road would be seen", rs.spot_refusal(on_way, RealmArms.RADIUS_M))


func _cloth() -> void:
	var a := HeraldryGenerator.generate_for_faction({"id": 1, "name": "the Kingdom of Aa"}, 11, "")
	var b := HeraldryGenerator.generate_for_faction({"id": 2, "name": "the Duchy of Bee"}, 11, "")
	var ra := RealmArms.new()
	var ma := ra.mesh_of(a)
	var box := ma.get_aabb()
	_gate("RA3", box.size.y > 3.0 and box.size.y < 3.6 and absf(box.position.y) < 0.13 and absf(box.get_center().x) < 0.2 and box.size.x < 2.4, "a banner of a man's height and as much again, its foot on the ground", str(box))
	_gate("RA3", ra.mesh_of(a) == ma and ra.mesh_of(b) != ma and String(a["blazon"]) != String(b["blazon"]), "one mesh a coat of arms, another realm another", "%s / %s" % [a["blazon"], b["blazon"]])


	var gone := RealmArms.new()
	_gate("RA3", not gone.ready(a) and gone._baking.size() == 1, "asked for ahead it is woven on a worker")
	gone = null                                          # and let go before it is done: the runner's gate sees no error, nothing left behind


func _post() -> void:
	var r := RT._road(Vector2.ZERO, Vector2(400, 0))
	var post := {"id": "war:border_post:7-9", "pos": Vector3(200, 0, 5), "site": {"realm": 1, "other": 2}, "road": "r"}
	var two := RealmArms.at_post(post, r, 2, func(_q: Vector2) -> bool: return true)
	_gate("RA4", two.size() == 2 and int(two[0]["realm"]) == 2 and (two[0]["at"] as Vector2).x < 200.0 and int(two[1]["realm"]) == 1 and (two[1]["at"] as Vector2).x > 200.0
		and two.all(func(q: Dictionary) -> bool: return (q["at"] as Vector2).y < 0.0) and (two[0]["face"] as Vector2).x > 0.9 and (two[1]["face"] as Vector2).x < -0.9, "one for either land, each turned to who leaves the other", str(two))
	var shut := RealmArms.at_post(post, r, 1, func(q: Vector2) -> bool: return q.x > 200.0)
	_gate("RA4p", shut.size() == 1 and int(shut[0]["realm"]) == 2, "planted: no room on one side, and the lands the other way round")


## Why a town has none (its roads, and what refuses each spot), for whoever reads a red row.
static func why(rs: RegionRoadside, sid: int) -> String:
	var out: Array = []
	for node: String in rs.places:
		if int(rs.places[node]["settlement_id"]) != sid:
			continue
		for e: Array in RealmArms._ends(rs, node):
			var l := float(rs.road_rec[e[0]]["length_m"])
			var no: Array = []
			for m in range(10, 100, 15):
				var at := float(rs.places[node]["radius"]) + m
				if at < l:
					var o := rs.road_at(e[0], at if e[1] else l - at)
					no.append(rs.spot_refusal((o[0] as Vector2) + Vector2(-(o[1] as Vector2).y, (o[1] as Vector2).x) * (float(rs.road_rec[e[0]]["half_width"]) + 1.4), RealmArms.RADIUS_M))
			for on: Array in RealmArms._ends(rs, String(e[2])):
				var n2: Array = []
				for m: float in RealmArms.PAST_M:
					var l2 := float(rs.road_rec[on[0]]["length_m"])
					if m < l2:
						var o2 := rs.road_at(on[0], m if on[1] else l2 - m)
						n2.append(rs.spot_refusal((o2[0] as Vector2) + Vector2(-(o2[1] as Vector2).y, (o2[1] as Vector2).x) * (float(rs.road_rec[on[0]]["half_width"]) + 1.4), RealmArms.RADIUS_M))
				out.append("beyond %s %.0f m: %s" % [on[0], float(rs.road_rec[on[0]]["length_m"]), str(n2)])
			out.append("%s %.0f m to %s, radius %.0f: %s" % [e[0], l, e[2], float(rs.places[node]["radius"]), str(no)])
	return str(out)
