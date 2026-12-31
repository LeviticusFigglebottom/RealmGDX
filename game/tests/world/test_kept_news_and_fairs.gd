extends SceneTree
## Answers that are kept between two frames, against the same question asked anew.
##   FA1  a year's fairs and the next fair: other seeds, towns, peoples and days asked in any order
##   FA2  the walked town's next fair: whatever of it changes (day, journey, people, crisis, the town's market day) is heard at once
##   VN1  the villains' news: each new piece is told, also after the list has kept its sixty-four, and with nothing new nothing is told
##   VN2  when something happens in the Chronicle within the day, the names of town and realm are asked again
##   godot --headless --path game --script res://tests/world/test_kept_news_and_fairs.gd

var fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, cond: bool, what: String) -> void:
	fails += int(not cond)
	print("%s %s %s" % ["PASS" if cond else "FAIL", id, what])


func _run() -> void:
	_fairs()
	_villains()
	print("KEPT NEWS AND FAIRS: %d failed" % fails)
	quit(mini(fails, 1))


func _forget() -> void:
	TownFair._come_has = false
	TownFair._years.clear()
	TownFair._y_last_year = -1
	TownFair._y_last_arr = []


class Sess extends RefCounted:
	var world_seed := 1
	var active_settlement_id := 1
	var chronicle: Object = null
	var people := "hearthfolk"

	func settlement_culture() -> String:
		return people


class Lv extends Node:
	var session: Object = null


class Tl extends RefCounted:
	var town := {}
	var crises: Array = []

	func town_of(_lv: Node, _sid: String) -> Dictionary:
		return town

	func crises_at(_lv: Node, _sid: String) -> Array:
		return crises


func _fairs() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var folk := ["hearthfolk", "fenfolk", "clanfolk", "forgefolk", "imperial", "", "nobody_knows_them"]
	var towns := [{"sid": "valley", "entity": 4}, {"sid": "7", "entity": 7}, {"sid": "8", "entity": 8}, {"sid": "valley", "entity": 4, "clock_market": false}]
	var other := 0
	var years := {}
	for i in 1500:
		var sd := rng.randi_range(1, 3)
		var t: Dictionary = towns[rng.randi() % towns.size()]
		var c: String = folk[rng.randi() % folk.size()]
		var day := rng.randi_range(0, 1500)
		var kept := [TownFair.fairs_of_year(sd, t, c, day), TownFair.next_fair(sd, t, c, day)]
		var anew := TownFair._work_out_year(sd, t, c, day)
		var next := {}
		for f: Dictionary in anew + TownFair._work_out_year(sd, t, c, day + int((TownRhythm.doc()["calendar"] as Dictionary)["days_per_year"])):
			if next.is_empty() and int(f["day"]) >= day:
				next = f
		years[str(anew)] = true
		other += int(kept != [anew, next])
	_ok("FA1", other == 0 and years.size() > 20, "1500 questions, %d different years, %d answers other than anew" % [years.size(), other])

	var lv := Lv.new()
	var s := Sess.new()
	lv.session = s
	var tl := Tl.new()
	tl.town = {"sid": "valley", "entity": 4}
	var said := {}
	var wrong: Array = []
	var steps := {
		"at first": func() -> void: pass,
		"the same again": func() -> void: pass,
		"another day": func() -> void: said["day"] = 200,
		"another people": func() -> void: s.people = "fenfolk",
		"plague": func() -> void: tl.crises = ["plague"],
		"plague over": func() -> void: tl.crises = [],
		"another market day": func() -> void: tl.town = {"sid": "valley", "entity": 4, "clock_market": false},
		"another town": func() -> void: tl.town = {"sid": "valley", "entity": 9, "clock_market": false},
		"another seed": func() -> void: s.world_seed = 2,
		"no town": func() -> void: tl.town = {},
		"the town again": func() -> void: tl.town = {"sid": "valley", "entity": 9, "clock_market": false},
		"another journey": func() -> void: lv.session = Sess.new(),
	}
	var different := {}
	for k: String in steps:
		(steps[k] as Callable).call()
		var kept := TownFair.coming(tl, lv, int(said.get("day", 20))).duplicate(true)
		_forget()
		var anew := TownFair.coming(tl, lv, int(said.get("day", 20))).duplicate(true)
		different[str(anew)] = true
		if kept != anew:
			wrong.append([k, kept, anew])
	_ok("FA2", wrong.is_empty() and different.size() >= 5, "%d changes, %d different answers, not heard: %s" % [steps.size(), different.size(), wrong])
	_forget()
	lv.free()


class Told extends ValleyVillains:
	var told := 0

	func _surface(lv: Node, r: VillainRoll, d: int) -> void:
		told += 1
		for e: Dictionary in r.log:
			r.posted["%d:%s:%s" % [int(e["day"]), String(e["id"]), String(e["what"])]] = true


class Valley extends Node:
	var session: ValleySession = null
	var local_slot := 0


func _villains() -> void:
	var lv := Valley.new()
	lv.session = ValleySession.new()
	lv.session.boot({"seed": 1, "player_slots": [0], "jump_in_year": 0})
	var v := Told.new()
	v.sync(lv)
	var r := VillainRoll.of(lv.session)
	_ok("VN1", r != null and r.day >= 0, "there are villains in this journey, brought up to day %d" % [r.day if r != null else -1])
	if r == null:
		return
	r.posted["planted"] = true                # (a journey's first look is told in any case)
	var before := v.told
	v.sync(lv)
	var idle := v.told - before
	var missed: Array = []
	for i in 150:
		r._note(r.day, "nobody_%d" % i, "news")
		var had := v.told
		v.sync(lv)
		if v.told == had or not r.posted.has("%d:nobody_%d:news" % [r.day, i]):
			missed.append(i)
	_ok("VN1", idle == 0 and missed.is_empty() and r.log.size() == 64, "nothing new: told %d times; 150 pieces one by one, %d not told %s; the list holds %d" % [idle, missed.size(), missed.slice(0, 3), r.log.size()])
	var town := v._names_home
	v._names_home = "an old name"
	v.sync(lv)
	var quiet := v._names_home == "an old name"
	v._synced_events -= 1                     # one more event than at the last look
	v.sync(lv)
	_ok("VN2", quiet and town != "" and v._names_home == town, "nothing happened: not asked again (%s); an event: %s" % [quiet, v._names_home])
	lv.session.release()
	lv.free()
