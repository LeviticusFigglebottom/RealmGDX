extends SceneTree
## Cloud PR gate (QA AUDIT_8: "one town three times"): the square says which world it is in, from that world's own history.
##   TS01 the six worlds of New Journey, each on its first seed, have six different kits
##   TS02 every thing and everyone in them has something to say, no word is left unfilled, and names of the Chronicle stand in it
##   TS03 his part in the custom: once a day, once for good, or tied, been below and undone; cost, prize and regard as the data say
##   TS04 what he wrote is answered after the days it takes, once
##   TS05 it comes back from a save as it was (through JSON)
##   TS06 stone stays when the realm falls: the kit does not change, the words do
##   TS07 every model is there; nothing stands on the watch's round or in a wall of the square
##   TS09 each world has its own story and no other's (StoryEngine.requires_met on its first morning); planted: without the world's
##        rules a wide land passes for one of feuding lords
##   TS10 in the hungry land the count is one short the night he is beaten down, and three things tell him so, once each; elsewhere,
##        and by day, nobody counts him; nobody on the boards of the lost lives in the town
##   TS12 for that night he owes the fire a log for three evenings: said at once and plainly, laid for money, for an hour's work by
##        daylight, or all together; an evening let go by is told, three at most; a second fall never makes it more than three; without
##        a copper he can always pay; through a save; elsewhere (PLANTED: the same fall in a land that is not hungry) nothing is owed
##   TS11 the old teacher's errand has the words of the land
##   TS08 PLANTED: a plain crown has no kit, an unknown fact is not said, a stake on the watch's round is found
##   godot --headless --path game --script res://tests/pr/test_town_sights.gd   (exit = failures; no valley, about a minute)

const U := preload("res://people/tests/t_util.gd")
const F := preload("res://tests/pr/pr_first_seeds.gd")
const JK := preload("res://core/journey_knobs.gd")
const OWN_STORY := {"old_empire": "petition", "shattered_provinces": "drum", "free_cities": "halls", "frontier_colonies": "beams", "dark_age": "count", "daggerfall_classic": ""}
const TEACHER := {"old_empire": "vast", "shattered_provinces": "lords", "free_cities": "", "frontier_colonies": "young", "dark_age": "hungry", "daggerfall_classic": "holes"}
const CUSTOM_AT := {"hungry_dark": "fire", "many_holes": "knots", "first_comers": "post", "free_scales": "scales", "many_lords": "poles", "one_crown": "box"}


class S extends RefCounted:
	var chronicle: Object
	var active_settlement_id := 0
	var config_overrides := {}
	var world_seed := 7
	var game_session: Object = null

	func settlement_name(_id := 0) -> String:
		return "Belorgard"


## The Chronicle a day or a realm later than it is.
class Later extends RefCounted:
	var ch: Object
	var days := 0
	var gone := 0            # a realm that is no more

	func get_tick() -> int: return int(ch.call(&"get_tick")) + days * 1440
	func get_settlements() -> Array:
		return (ch.call(&"get_settlements") as Array).map(func(t: Dictionary) -> Dictionary:
			var r := t.duplicate()
			r["owner"] = 0 if int(t["owner"]) == gone else t["owner"]
			return r)
	func get_realms() -> Array: return (ch.call(&"get_realms") as Array).filter(func(r: Dictionary) -> bool: return int(r["id"]) != gone)
	func events_since(a: int, b: float, c: bool) -> Array: return ch.call(&"events_since", a, b, c)
	func event_count() -> int: return ch.call(&"event_count")


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


## What stands too near the watch's round (0.5 m of its half width) or in a wall: [[id, metres]].
static func in_the_way(things: Array) -> Array:
	var loops: Dictionary = (AiData.load_doc("belorgard_places") as Dictionary)["patrol_loops"]
	var out: Array = []
	for t: Dictionary in things:
		var p := Vector2(float(t["at"][0]), float(t["at"][1]))
		for l: Dictionary in loops.values():
			var ps: Array = l["posts"]
			for i in ps.size():
				var a := Vector2(ps[i][0], ps[i][1])
				var b := Vector2(ps[(i + 1) % ps.size()][0], ps[(i + 1) % ps.size()][1])
				var d := Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				if d < 1.0:
					out.append([t["id"], snappedf(d, 0.01)])
	return out


func _fall(u: Object, s: S, p: String) -> void:
	var rec := TownSights.record(s, 0)
	var folk := {}
	for n: Dictionary in preload("res://scenes/valley/journey_start.gd").settlement_residents(s.chronicle, s.active_settlement_id, 0):
		folk[String(n["name"])] = true
	var met := (rec["lost"] as Array).filter(func(n: String) -> bool: return folk.has(n))
	TownSights.he_fell(s, 0, 14.0)
	var by_day := rec.has("fell")
	TownSights.he_fell(s, 0, 22.0)
	var same := TownSights.fall_due(s, 0)
	var was := s.chronicle
	var l := Later.new()
	l.ch = was
	l.days = 1
	s.chronicle = l
	var due := TownSights.fall_due(s, 0)
	var again := TownSights.fall_due(s, 0)
	var said: Array = []
	for r: Dictionary in (TownSights.kit_row(String(rec["kit"])).get("things", []) as Array) + (TownSights.kit_row(String(rec["kit"])).get("people", []) as Array):
		if not TownSights.fall_words(s, rec, r).is_empty():
			said.append(r["id"])
			rec["fell_said"] = String(rec["fell_said"]) + String(r["id"]) + "|"
			if not TownSights.fall_words(s, rec, r).is_empty():
				said.append("twice")
	l.days = 9
	s.chronicle = was
	if p == "dark_age":
		u.check(met.is_empty() and not by_day and String(same.get("text", "")).contains("three evenings running") and not String(same["text"]).contains("{") and String(due.get("text", "")).contains("one short") and not String(due["text"]).contains("{") and again.is_empty() and said == ["boards", "fire_keeper"],
			"TS10 one short, and it was he", [met, by_day, same, due, again, said])
	else:
		u.check(met.is_empty() and not rec.has("fell") and due.is_empty() and said.is_empty(), "TS10 %s counts nobody" % p, [met, due, said])
	for k: String in ["fell", "fell_said", "logs", "logs_day", "logs_said", "missed"]:
		rec.erase(k)
	_owed(u, s, p)


func _owed(u: Object, s: S, p: String) -> void:
	var rec := TownSights.record(s, 0)
	var kept := rec.duplicate(true)
	var was := s.chronicle
	var l := Later.new()
	l.ch = was
	s.chronicle = l
	TownSights.he_fell(s, 0, 22.0)
	if p != "dark_age":
		u.check(TownSights.owes(rec) == 0 and TownSights.fall_due(s, 0).is_empty() and TownSights.debt_choices(rec, TownSights.today(s), 100, 12.0, {}).is_empty(), "TS12 PLANTED: %s: nothing is owed" % p, [rec])
	else:
		var at_once := String(TownSights.fall_due(s, 0).get("text", ""))
		var said: Array = []
		var n := []
		l.days = 1                                         # the first evening's log: fetched, without a copper; not by night
		var day := TownSights.today(s)
		var night := TownSights.lay_owed(s, 0, "owe_fetch", 0, 22.0)
		var poor := TownSights.lay_owed(s, 0, "owe_buy", 0, 12.0)
		var ids: Array = TownSights.debt_choices(rec, day, 100, 12.0, TownSights.args_of(s, 0)).map(func(c: Dictionary) -> Array: return [c["id"], c["cost"], c["enabled"]])
		var fetched := TownSights.lay_owed(s, 0, "owe_fetch", 0, 12.0)
		n.append(TownSights.owes(rec))
		var twice := TownSights.lay_owed(s, 0, "owe_buy", 100, 12.0)
		for d in range(2, 9):                              # and then he lets every evening go by
			l.days = d
			var m := TownSights.missed_due(s, 0)
			if not m.is_empty():
				said.append(m["text"])
			if not TownSights.missed_due(s, 0).is_empty():
				said.append("twice")
		n.append(TownSights.owes(rec))
		TownSights.he_fell(s, 0, 23.0)                     # a second fall: three again, never more
		n.append(TownSights.owes(rec))
		var back: Dictionary = JSON.parse_string(JSON.stringify(rec))
		WildEncounterLog.of(s).slot(0)[TownSights.KEY] = back
		l.days = 9
		var all := TownSights.lay_owed(s, 0, "owe_all", 18, 12.0)
		n.append(TownSights.owes(TownSights.record(s, 0)))
		l.days = 12
		var after := TownSights.missed_due(s, 0)
		var texts: Array = [at_once, fetched.get("text", ""), fetched.get("journal", ""), all.get("text", ""), all.get("journal", "")] + said
		u.check(at_once.contains("you owe the watch fire a log, three evenings running") and not bool(night["ok"]) and not bool(poor["ok"]) and ids == [["owe_buy", 6, true], ["owe_fetch", 0, true], ["owe_all", 18, true]]
			and bool(fetched["ok"]) and int(fetched["cost"]) == 0 and int(fetched["minutes"]) == 60 and not bool(twice["ok"]) and n == [2, 2, 3, 0] and said.size() == 3 and not said.has("twice")
			and bool(all["ok"]) and int(all["cost"]) == 18 and float(all["standing"]) > 0.0 and after.is_empty() and not texts.any(func(x: String) -> bool: return x == "" or x.contains("{")),
			"TS12 a log owed for three evenings, said plainly, payable, never more", [night, poor, ids, n, texts])
	s.chronicle = was
	WildEncounterLog.of(s).slot(0)[TownSights.KEY] = kept


func _go() -> void:
	await process_frame
	var u: Object = U.new("town_sights")
	var menu := await F.menu_of(self, "town_sights_t")
	var kits := {}
	var first := {}
	for p: String in (FirstSeeds.doc()["worlds"] as Dictionary):
		F.morning(menu, p, FirstSeeds.seed_for(p))
		var s := S.new()
		s.chronicle = menu.watch_mode.ch
		s.active_settlement_id = int((menu._start_roster()[0] as Dictionary)["id"])
		s.config_overrides = JK.world_rules(p, {})
		var t0 := Time.get_ticks_msec()
		var rec := TownSights.record(s, 0)
		var ms := Time.get_ticks_msec() - t0
		var kit := String(rec["kit"])
		kits[p] = kit
		var snap := ValleyStories.snapshot(s)
		var own := OWN_STORY.values().filter(func(l: String) -> bool: return l != "" and StoryEngine.requires_met(snap, StoryEngine.line(l)))
		var fooled := snap.duplicate()
		fooled.erase("rules")
		u.check(own == ([OWN_STORY[p]] if OWN_STORY[p] != "" else []) and (p != "daggerfall_classic" or StoryEngine.requires_met(fooled, StoryEngine.line("drum"))), "TS09 %s has its own story alone" % p, own)
		u.check(TownKin.world_of(s, "mentor") == TEACHER[p] and TownKin.world_of(s, "rival") == "", "TS11 %s: whose words the teacher has" % p, TownKin.world_of(s, "mentor"))
		_fall(u, s, p)
		var row := TownSights.kit_row(kit)
		var args := TownSights.args_of(s, 0)
		print("KIT %s: %s (%d ms, %d events) %s" % [p, kit, ms, s.chronicle.call(&"event_count"), args])
		var bad: Array = []
		var names := {}
		for t: Dictionary in (row["things"] as Array) + (row["people"] as Array):
			if not t.has("prompt"):
				continue
			var said := TownSights.say(t["body"], args)
			print("  %s | %s" % [TownSights.say(t["title"], args), said])
			if said == "" or (said + TownSights.say(t["title"], args) + TownSights.say(t["prompt"], args)).contains("{"):
				bad.append(t["id"])
			for k: String in ["realm", "ruler", "near_1", "foreign_town", "lost_1", "lost_2", "dead_realm", "wares_town", "league_1", "enemy"]:
				if args.has(k) and said.contains(String(args[k])):
					names[k] = args[k]
		u.check(bad.is_empty() and names.size() >= 2, "TS02 %s speaks of its own history" % p, [bad, names])
		_custom(u, s, kit, args)
		if p == "old_empire":
			var l := Later.new()
			l.ch = s.chronicle
			for t: Dictionary in s.chronicle.call(&"get_settlements"):
				if int(t["id"]) == s.active_settlement_id:
					l.gone = int(t["owner"])
			var before := TownSights.say(row["things"][0]["body"], TownSights.args_of(s, 0))
			s.chronicle = l
			var after := TownSights.say(row["things"][0]["body"], TownSights.args_of(s, 0))
			u.check(String(TownSights.record(s, 0)["kit"]) == kit and TownSights.kit_for(TownWorld.of_session(s)) != kit and after != before and not after.contains("{") and after != "",
				"TS06 the column stands when the realm is gone, and says less", [after])
	var uniq := {}
	for k: String in kits.values():
		uniq[k] = true
	u.check(kits.size() == 6 and uniq.size() == 6 and not uniq.has(""), "TS01 six worlds, six squares", kits)
	var missing: Array = []
	var way: Array = []
	for k: Dictionary in TownSights.doc()["kits"]:
		way.append_array(in_the_way((k["things"] as Array) + (k["people"] as Array)))
		for t: Dictionary in k["things"]:
			for m: Variant in (t["model"] as Array).map(func(x: Array) -> String: return String(x[0])) if t["model"] is Array else [t["model"]]:
				if not AiVoxelModels.has_model(String(m)):
					missing.append(m)
	u.check(missing.is_empty() and way.is_empty(), "TS07 all of it is there, and off the watch's round", [missing, way])
	var plain := TownWorld.facts(3, {"settlements": 5, "government": "monarchy", "legitimacy": 1.0, "cohesion": 1.0, "wars": 0}, 15, {})
	u.check(TownSights.kit_for(plain) == "" and TownSights.kit_for({}) == "" and TownSights.say(["{nobody} was here.", "It rains."], {}) == "It rains."
		and in_the_way([{"id": "stake", "at": [7.0, -8.0]}]).size() > 0, "TS08 PLANTED: nothing marked, nothing known, something in the way", [TownSights.kit_for(plain), plain["rule"]])
	quit(u.finish())


func _custom(u: Object, s: S, kit: String, args: Dictionary) -> void:
	var l := Later.new()
	l.ch = s.chronicle
	var real := s.chronicle
	var c := TownSights.custom(TownSights.record(s, 0))
	var id := String(c["choices"][0]["id"])
	var ok := true
	var log: Array = []
	# a second person's record, so the first's stays clean
	var r := TownSights.record(s, 1)
	var poor := TownSights.take(s, 1, id, 0)
	ok = ok and bool(poor["ok"]) == (int(c["choices"][0].get("cost", 0)) == 0)
	if not bool(poor["ok"]):
		var a := TownSights.take(s, 1, id, 50)
		ok = ok and bool(a["ok"]) and int(a["cost"]) == int(c["choices"][0]["cost"]) and String(a["text"]) != "" and not String(a["text"]).contains("{")
		log.append(a)
	ok = ok and not bool(TownSights.take(s, 1, id, 50)["ok"])                  # not twice
	s.chronicle = Shift.new(real, 1)
	var again := TownSights.take(s, 1, id, 50)
	match String(c["rhythm"]):
		"daily":
			ok = ok and bool(again["ok"]) != c.has("replies")      # nobody writes again before he is answered
		"once":
			ok = ok and not bool(again["ok"])
		"below":
			ok = ok and not bool(again["ok"]) and TownSights.state(r, 0) == "tied"
			TownSights.went_below(s, 1)
			ok = ok and TownSights.state(r, 0) == "home"
			var un := TownSights.take(s, 1, "undo", 0)
			ok = ok and bool(un["ok"]) and float(un["standing"]) > 0.0 and TownSights.state(r, 0) == "open"
	if c.has("prize"):
		var hits := {}
		for d in 40:
			s.chronicle = Shift.new(real, 10 + d)
			hits[TownSights.right_guess(s, 1, TownSights.today(s), 3)] = true
			var g := TownSights.take(s, 1, "middle", 5)
			ok = ok and int(g["pay"]) == (3 if TownSights.right_guess(s, 1, TownSights.today(s), 3) == 1 else 0)
		ok = ok and hits.size() == 3
	var kept_by: Dictionary = (TownSights.kit_row(kit)["people"] as Array)[0]              # who minds it knows him the next day
	var later := TownSights.today(s) + 3
	ok = ok and TownSights.again(r, kept_by, int(r["day"])).is_empty()
	for did: String in (kept_by["again"] as Dictionary):
		var back := TownSights.say(TownSights.again({"times": 1, "day": 0, "did": did}, kept_by, later), args)
		ok = ok and back != "" and not back.contains("{") and back != TownSights.say(kept_by["body"], args)
	for x: Dictionary in (c["choices"] as Array) + (c.get("home", []) as Array):
		var t := TownSights.say(x["after"], args)
		ok = ok and not t.contains("{") and (t != "" or x.has("guess"))
	u.check(ok, "TS03 the custom of %s" % kit, [c["rhythm"], log])
	if c.has("replies"):
		s.chronicle = Shift.new(real, 60)
		TownSights.answer_due(s, 1)
		ok = bool(TownSights.take(s, 1, "bread", 9)["ok"])
		var early := TownSights.answer_due(s, 1)
		s.chronicle = Shift.new(real, 62)
		var due := TownSights.answer_due(s, 1)
		u.check(ok and early.is_empty() and String(due["text"]).contains(String(args["food_days"])) and TownSights.answer_due(s, 1).is_empty(), "TS04 an answer always comes, once", due)
	s.chronicle = real
	var lg := WildEncounterLog.of(s)
	var kept: Dictionary = (lg.slot(1)[TownSights.KEY] as Dictionary).duplicate(true)
	var back := WildEncounterLog.new()
	back.from_dict(1, JSON.parse_string(JSON.stringify(lg.to_dict(1))))
	var b: Variant = back.slot(1).get(TownSights.KEY)
	u.check(b is Dictionary and b == kept, "TS05 %s out of a save as it was" % kit, [kept, b] if b != kept else "")


class Shift extends RefCounted:
	var ch: Object
	var days := 0

	func _init(c: Object, d: int) -> void:
		ch = c
		days = d
	func get_tick() -> int: return int(ch.call(&"get_tick")) + days * 1440
	func get_settlements() -> Array: return ch.call(&"get_settlements")
	func get_realms() -> Array: return ch.call(&"get_realms")
	func events_since(a: int, b: float, c: bool) -> Array: return ch.call(&"events_since", a, b, c)
	func event_count() -> int: return ch.call(&"event_count")
	func get_settlement_prices(a: int) -> Dictionary: return ch.call(&"get_settlement_prices", a)
	func get_active_caravans() -> Array: return ch.call(&"get_active_caravans")
	func get_realm_policy(a: int) -> Dictionary: return ch.call(&"get_realm_policy", a)
	func get_fates(a: int, b: int) -> Array: return ch.call(&"get_fates", a, b)
