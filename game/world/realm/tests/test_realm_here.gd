extends SceneTree
## Cloud CT: whose land the walked country is, and what tells a traveller he has crossed a border (RealmHere, BorderDesk's words; pure,
## docs/cloud/ct/REALM.md), on the small net of test_road_routes with two and three realms. Each check has its planted fault.
##   RH1  the land goes with the nearest settlement by road, and ends where the border post stands, moved or not
##   RH2  he is held where he was for HOLD_M; walking up and down the border is one crossing, coming back from deep in the land another
##   RH3  a town that changes hands under him is no crossing
##   RH4  the owners are the Chronicle's of now; a dead realm's land is nobody's
##   RH5  the line: whose, who rules, the war, one law (what stands there and not here first), else the tax; at most two sentences and a half
##   RH6  every word is there and fills; every law named is a law of the game
##   RH7  the toll of a border is by the law and the true tax of the land behind it, and the bridge's own is as it was
## Run: godot --headless --path game --script res://world/realm/tests/test_realm_here.gd

const RT := preload("res://tests/roadlife/test_road_routes.gd")

var checks := 0
var fails := 0


## The Chronicle's three questions, answered from plain rows.
class Book extends RefCounted:
	var towns: Array = []
	var realms: Array = []
	var tax := {}
	func get_settlements() -> Array:
		return towns
	func get_realms() -> Array:
		return realms
	func get_realm_policy(rid: int) -> Dictionary:
		return {"tax_rate": float(tax.get(rid, 0.02)), "treasury": 100000.0}
	func get_tick() -> int:
		return 1440 * 10
	func get_notables(_n: int) -> Array:
		return []


class Sess extends RefCounted:
	var chronicle: Object = null
	var world_seed := 11
	var active_settlement_id := 101
	var player_needs_mode := ""
	var game_session: Object = null
	var valley_map: Object = null


func _initialize() -> void:
	_run()
	print("RESULT realm_here %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


static func book(b_owner := 2) -> Book:
	var b := Book.new()
	b.towns = [{"id": 101, "owner": 1, "name": "Hub"}, {"id": 102, "owner": b_owner, "name": "East"}, {"id": 103, "owner": 1, "name": "West"}]
	b.realms = [{"id": 1, "name": "the Kingdom of Aa", "leader_name": "Ann", "alive": true, "at_war_with": [], "wars": 0, "population": 100, "government": "monarchy"},
		{"id": 2, "name": "the Duchy of Bee", "leader_name": "Bo", "alive": true, "at_war_with": [], "wars": 0, "population": 100, "government": "monarchy"},
		{"id": 3, "name": "the Dust", "leader_name": "", "alive": false, "at_war_with": [], "wars": 0}]
	return b


const PLAN := {"nodes": [{"id": "hub"}, {"id": "junction_1"}, {"id": "hamlet_1"}, {"id": "hamlet_2"}],
	"roads": [{"id": "r1", "from": "hub", "to": "junction_1"}, {"id": "r2", "from": "hamlet_1", "to": "junction_1"}, {"id": "r3", "from": "hub", "to": "hamlet_2"}],
	"hamlets": [{"id": "hub", "node": "hub", "settlement_id": 101, "pos": Vector2.ZERO, "radius_m": 60.0},
		{"id": "hamlet_1", "node": "hamlet_1", "settlement_id": 102, "pos": Vector2(600, 800), "radius_m": 40.0},
		{"id": "hamlet_2", "node": "hamlet_2", "settlement_id": 103, "pos": Vector2(-900, 800), "radius_m": 40.0}]}


func _run() -> void:
	var at := {"hub": Vector2.ZERO, "junction_1": Vector2(600, 0), "hamlet_1": Vector2(600, 800), "hamlet_2": Vector2(-900, 800)}
	var roads := {}
	for r: Dictionary in PLAN["roads"]:
		roads[r["id"]] = RT._road(at[r["from"]], at[r["to"]])
	var net := RoadRoutes.graph(roads, PLAN)
	var dist := RealmHere.distances(net)
	var f := RealmHere.read(book(), PLAN)
	var towns: Dictionary = f["towns"]
	var where := func(p: Vector2, was := -1, lean := {}) -> Dictionary: return RealmHere.realm_at(RealmHere.reach(p, towns, net, roads, dist, lean), towns, was)

	# RH1: the way from Hub to East is 1400 m by the junction, so the middle is 100 m up the second road, not half way as the crow flies.
	_gate("RH1", is_equal_approx(float(dist[101]["hamlet_1"]), 1400.0) and int((where.call(Vector2(600, 90)) as Dictionary)["realm"]) == 1 and int((where.call(Vector2(600, 110)) as Dictionary)["realm"]) == 2,
		"by road the land ends half way", "%s / %s" % [str(where.call(Vector2(600, 90))), str(where.call(Vector2(600, 110)))])
	var crow := RealmHere.realm_at(RealmHere.reach(Vector2(600, 380), towns), towns)
	_gate("RH1", int(crow["realm"]) == 2 and int((RealmHere.realm_at(RealmHere.reach(Vector2(600, 90), towns), towns) as Dictionary)["realm"]) == 1 and int((RealmHere.realm_at(RealmHere.reach(Vector2(300, 400), towns), towns, 1) as Dictionary)["realm"]) == 1, "off the roads by the nearest", str(crow))
	var post := {"id": "war:border_post:101-102", "pos": Vector3(605, 0, 240), "road": "r2"}
	var lean := RealmHere.leans([post], towns, net, roads, dist)
	_gate("RH1", int((where.call(Vector2(600, 230), -1, lean) as Dictionary)["realm"]) == 1 and int((where.call(Vector2(600, 250), -1, lean) as Dictionary)["realm"]) == 2, "where the post had to stand further on, there the land ends", str(lean))
	_gate("RH1p", int((where.call(Vector2(600, 230)) as Dictionary)["realm"]) == 2, "planted: without asking the post it would end before it")

	# RH2: a walk over the border, back and forth on it, on into the land, and home again.
	var walk := func(ys: Array, plant := "") -> Array:
		RealmHere.planted = plant
		var st := {}
		var was := -1
		var out: Array = []
		for y: float in ys:
			var r: Dictionary = where.call(Vector2(600, y), was)
			was = int(r["realm"])
			st = RealmHere.step(st, r)
			if int(st["tell"]) >= 0:
				out.append([int(st["tell"]), was, y])
				st["said"] = was
				st["quiet"] = true
		RealmHere.planted = ""
		return out
	var once: Array = walk.call([50.0, 100.0, 105.0, 111.0, 113.0, 118.0])
	_gate("RH2", once.size() == 1 and once[0][0] == 1 and once[0][1] == 2 and float(once[0][2]) == 113.0, "told once, twelve metres past the middle", str(once))
	var wobble := [50.0, 115.0, 85.0, 115.0, 85.0, 115.0, 85.0, 115.0]
	_gate("RH2", (walk.call(wobble) as Array).size() == 1, "up and down the border is one crossing", str(walk.call(wobble)))
	_gate("RH2p", (walk.call(wobble, "wobble") as Array).size() == 7, "planted: told each time it would be seven", str(walk.call(wobble, "wobble")))
	var back: Array = walk.call([50.0, 115.0, 190.0, 300.0, 190.0, 80.0, 20.0])
	_gate("RH2", back.size() == 2 and back[1][0] == 2 and back[1][1] == 1, "from deep in the land the way back is a crossing again", str(back))
	var turned: Array = walk.call([50.0, 115.0, 85.0, 40.0, 10.0])
	_gate("RH2", turned.size() == 2 and turned[1][1] == 1, "who turned back is told whose land he is in once he is well inside it", str(turned))

	# RH3
	var st0 := RealmHere.step({}, {"realm": 1, "town": 102, "past": 400.0})
	var st1 := RealmHere.step(st0, {"realm": 2, "town": 102, "past": 400.0})
	var st2 := RealmHere.step(st0, {"realm": 2, "town": 103, "past": 400.0})
	_gate("RH3", int(st0["tell"]) == -1 and int(st1["tell"]) == -1 and int(st1["said"]) == 2, "the town was taken: he has crossed nothing", str(st1))
	_gate("RH3p", int(st2["tell"]) == 1, "planted: another town's land is a crossing")

	# RH4
	var g := RealmHere.read(book(1), PLAN)
	_gate("RH4", int(towns[102]["owner"]) == 2 and int(g["towns"][102]["owner"]) == 1 and int(RealmHere.read(book(3), PLAN)["towns"][102]["owner"]) == 0 and is_inf(float(RealmHere.realm_at(RealmHere.reach(Vector2(600, 500), g["towns"]), g["towns"])["past"])),
		"after a conquest the land is the other's; the dead hold nothing; in one realm there is no border")

	_words(f)
	_toll()


func _words(f: Dictionary) -> void:
	var s := Sess.new()
	var b := book()
	s.chronicle = b
	b.tax = {1: 0.02, 2: 0.04}
	var c := RealmHere.changes(s, f["realms"], 1, 2)
	_gate("RH5", String(c["realm"]) == "the Duchy of Bee" and String(c["ruler"]) == "Bo" and not bool(c["war"]) and String(c["tax"]) == "harder", "what is other over there", str(c))
	var c2 := c.duplicate()
	c2["law"] = ""
	_gate("RH5", RealmHere.line(c2) == "This is the land of the Duchy of Bee. Bo rules here. Its people are taxed harder than those of the Kingdom of Aa.", "whose, who, the tax", RealmHere.line(c2))
	c2["law"] = "curfew"
	c2["law_side"] = "in"
	_gate("RH5", RealmHere.line(c2).ends_with("streets without a light.") and not RealmHere.line(c2).contains("taxed"), "a law comes before the tax", RealmHere.line(c2))
	(f["realms"][2] as Dictionary)["at_war_with"] = [1]
	var c3 := RealmHere.changes(s, f["realms"], 1, 2)
	_gate("RH5", bool(c3["war"]) and RealmHere.line(c3).contains("at war with the Kingdom of Aa"), "the war is said", RealmHere.line(c3))
	(f["realms"][2] as Dictionary)["at_war_with"] = []
	_gate("RH5p", not bool(RealmHere.changes(s, f["realms"], 1, 2)["war"]) and RealmHere.line(RealmHere.changes(s, f["realms"], 1, 0)) == RealmHere.word("enter_none"), "planted: no war, no word of it; nobody's land has its own")
	var bad: Array = []
	var w := RealmHere.words()
	var tags := RealmLaws.tags()
	var longest := 0
	for side: String in ["laws_in", "laws_out"]:
		for t: String in w["laws_order"]:
			if not tags.has(t) or String((w[side] as Dictionary).get(t, "")) == "":
				bad.append("%s %s" % [side, t])
			longest = maxi(longest, String((w[side] as Dictionary).get(t, "")).length())
	for k: String in ["enter", "enter_empty", "enter_war", "enter_home", "enter_none", "tax_harder", "tax_lighter"]:
		if RealmHere.word(k, c) == "" or RealmHere.word(k, c).contains("{"):
			bad.append(k)
	var v := {"amount": 1, "today": 1, "owed": 1, "realm": "R", "from": "F", "law": "L", "base": 1, "waive": "w", "have": 1, "ruler": "Q", "rate": "2", "tax": "", "treasury": "", "war": "", "odds": "o"}
	for k: String in (w["guard"] as Dictionary):
		if (w["guard"][k] is String) and (BorderDesk.word(k, v) == "" or BorderDesk.word(k, v).contains("{")):
			bad.append("guard " + k)
	_gate("RH6", bad.is_empty() and longest <= 64, "every word is there, fills, and is short", "%s, the longest law %d letters" % [str(bad), longest])
	_gate("RH6p", BorderDesk.word("due", {}).contains("{") and not tags.has("toll"), "planted: a word unfilled and a law that is none would be seen")


## The quote of the living collectors on a grown world: the true tax of the realm behind the bar.
func _toll() -> void:
	var s := ValleySession.new()
	var boot := s.boot({"seed": 3, "player_slots": [0], "preset": "shattered_provinces", "config_overrides": {}})
	if not bool(boot.get("ok", false)):
		_gate("RH7", false, "a session", str(boot))
		return
	var rc := RealmCollectors.of(s)
	var book2 := RealmLawBook.of(s)
	var with: Array = []
	var bad: Array = []
	var free := 0
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if not bool(r["alive"]) or int(r.get("settlements", 0)) == 0:
			continue
		var q := rc.toll_quote(0, int(r["id"]))
		var rate := float((s.chronicle.call(&"get_realm_policy", int(r["id"])) as Dictionary)["tax_rate"])
		if not book2.stands("tolls", int(r["id"])):
			free += 1
			if rc.border_due(0, int(r["id"]), q) != 0:
				bad.append("%s asks without a law" % r["name"])
			continue
		with.append("%s %.3f -> %d" % [r["name"], rate, int(q["amount"])])
		var want := clampi(roundi((rate - 0.02) / 0.02 * 10000.0), -5000, 10000)
		if int(q["realm"]) != int(r["id"]) or not is_equal_approx(float(q["tax_rate"]), rate) or int(q["tax_bp"]) != want or String(q["law"]) != String(book2.law("tolls", int(r["id"]))["name"]):
			bad.append("%s: %s" % [r["name"], str(q)])
	_gate("RH7", bad.is_empty() and not with.is_empty() and free > 0, "a toll by each realm's own law and true tax, none where no law asks one", "%s; free %d; %s" % [str(with), free, str(bad)])
	_gate("RH7p", int(rc.toll_quote(0)["tax_bp"]) == 0, "planted: the bridge's own sum has no such part")
	var rid := 0
	for r: Dictionary in s.chronicle.call(&"get_realms"):
		if rid == 0 and bool(r["alive"]) and rc.border_due(0, int(r["id"])) > 0:
			rid = int(r["id"])
	s.surfaces.credit_coin(0, 500) if s.surfaces.has_method(&"credit_coin") else null
	var due := rc.border_due(0, rid)
	var c0 := int(s.surfaces.coin_of(0))
	var broke := rc.border_broke(0, "post", rid, due)
	_gate("RH7", rc.border_owed(0, rid) == due and int(s.surfaces.coin_of(0)) == c0 and rc.border_passed(0, "post") and String(broke["deed_kind"]) == "Trespass", "past him unpaid: written down", "%d owed" % rc.border_owed(0, rid))
	var kept := RealmCollectors.new()
	kept.from_dict(0, rc.to_dict(0))
	_gate("RH7", kept.border_owed(0, rid) == due, "and kept in the save")
	var paid := rc.border_pass(0, "post2", rid, rc.border_due(0, rid))
	_gate("RH7", paid and int(s.surfaces.coin_of(0)) == c0 - due * 2 and rc.border_owed(0, rid) == 0 and rc.border_passed(0, "post2") and not rc.border_passed(0, "post3"), "paid with the next toll, from the one purse", "%d -> %d" % [c0, int(s.surfaces.coin_of(0))])
	_gate("RH7p", not rc.border_pass(0, "post4", rid, 9999999) and not rc.border_passed(0, "post4"), "planted: an empty purse pays nothing")
