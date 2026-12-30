extends SceneTree
## Cloud MQ (docs/cloud/mq/HAMLETS.md; the lead, 25 December: "one matter that meets him ON the road"). New Journey by its buttons, by keys.
## Set by code, and said so: the guided road is put aside by its own choice, and one village's matter is called over.
##   HR1  before a matter is behind him nobody sits by the road; after it somebody does, ahead of him, on the way he goes (planted: nobody)
##   HR1b on the way from home to each of the three villages somebody can be met (planted: with a road that ends at its next crossing,
##        as it was, not on all of them in seed 1)
##   HR2  E there: who it is, the paper, what he can say; the journal has it
##   HR3  he says he will walk along: they go at his side, wait when he stays behind, and speak five times on the way; F5 and F9 half way
##   HR4  at the village the one they were sent for by speaks to him first and alone; he says who is at the fence, and it is over
##   HR5  what stays stands there; what was said is in nobody's mouth twice; whoever came is not at home any more the day after
##   HR6  grave words: the opening of one a matter concerns begins with them, and grave_for knows them for the day; HR6b they stand alone
##   HR7  0 SCRIPT ERROR
## godot --headless --path game --script res://tests/hamlets/test_hamlet_road.gd [-- seed=5]      (about 12 min)

const HL := preload("res://tests/hamlets/hamlet_play_lib.gd")

var p: Object = null
var seed_val := 5
var fails := 0
var checks := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("seed="):
			seed_val = int(a.trim_prefix("seed="))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["ok  " if ok else "FAIL", id, what, "" if more == "" else "  [" + more.left(900) + "]"])


func _run() -> void:
	p = HL.new(self, "hamletroad%d" % seed_val)
	if not await p.boot(seed_val):
		_gate("HR1", false, "New Journey boots")
	else:
		await _all()
	var errs: Array = (p.trap.lines as Array).filter(func(l: String) -> bool: return l.contains(".gd"))
	_gate("HR7", errs.is_empty(), "no SCRIPT ERROR", str(errs))
	print("HAMLET ROAD seed %d: %s" % [seed_val, "PASS" if fails == 0 else "%d FAILED" % fails])
	print("SUMMARY %d/%d" % [checks - fails, checks])
	await p.finish()
	quit(0 if fails == 0 else 1)


func _road() -> Dictionary:
	return RoadCompany.run_in(ValleyHamlets.book(p.v), 0)


## To how many of the villages a man who walks there from home comes by a place where somebody may sit ahead of him.
func _ways_met(recs: Array) -> int:
	p._lay_roads()
	var n := 0
	for r: Dictionary in recs:
		var pts: PackedVector2Array = p.roads.get_point_path(p.roads.get_closest_point(Vector2.ZERO), p.roads.get_closest_point(r["arrival"]))
		n += int(range(4, pts.size(), 4).any(func(i: int) -> bool: return pts[i].length() > ValleyHamlets.HOME_M and not RoadCompany.way_ahead(p.v, pts[i], pts[i] - pts[i - 2]).is_empty()))
	return n


func _all() -> void:
	await p.close_all()
	ValleyOrientation.of(p.v).choose("skip")
	await p.idle(3.0)
	await p.to_daytime(8.0, 11.0)
	var recs: Array = p.recs().duplicate()
	recs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["pos"] as Vector2).length() < (b["pos"] as Vector2).length())
	var hamlets: ValleyHamlets = p.hamlets()
	var ways := [_ways_met(recs), 0]
	RoadCompany.planted_one_piece = true
	ways[1] = _ways_met(recs)
	RoadCompany.planted_one_piece = false
	_gate("HR1b", ways[0] == recs.size() and ways[1] <= ways[0] and (seed_val != 1 or ways[1] < ways[0]), "on the way to each village somebody can be met", "%s of %d (planted, one piece of road: %s)" % [ways[0], recs.size(), ways[1]])
	# along the road without a matter behind him, a good way out; then one is called over, and he goes on
	var to: Dictionary = recs[0]
	var goal := Vector3(to["pos"].x, 0.0, to["pos"].y)
	p._lay_roads()
	var pts: PackedVector2Array = p.roads.get_point_path(p.roads.get_closest_point(Vector2.ZERO), p.roads.get_closest_point(to["arrival"]))
	var early := ""
	var k := 0
	for i in pts.size():
		k = i
		if pts[i].length() > 200.0:
			break
		if i % 4 == 0:
			await p._leg(Vector3(pts[i].x, 0.0, pts[i].y), 2.5, Time.get_ticks_msec(), 40.0, 2)
	early = hamlets.company.last_no
	var none := _road().is_empty()
	var other := ValleyHamlets.context(p.v, String(recs[1]["hamlet_id"]))
	var done := ValleyHamlets.book(p.v).begin(0, other)
	HamletBook.close(done, String((HamletBook.def(done)["ends"] as Dictionary).keys()[0]), p.day())
	RoadCompany.planted_nobody = true
	var planted := false
	var why: Array = []
	for i in range(k, pts.size()):
		if (i - k) == 4:                                    # (a few looks; further on seed 5's village is nearer than anybody would sit)
			planted = _road().is_empty()
			RoadCompany.planted_nobody = false
		if i % 4 == 0:
			await p._leg(Vector3(pts[i].x, 0.0, pts[i].y), 2.5, Time.get_ticks_msec(), 40.0, 2)
		if not _road().is_empty():
			break
		if why.is_empty() or String(why[-1][0]) != hamlets.company.last_no:
			why.append([hamlets.company.last_no, "%d of %d, %.0f %.0f" % [i, pts.size(), p.pos().x, p.pos().z]])      # why nobody yet, for whoever reads a red
	var run := _road()
	if run.is_empty():
		_gate("HR1", false, "somebody sits by the road to %s" % to["name"], str(why))
		return
	for r: Dictionary in recs:                               # (the village this road comes to first: it need not be the one he set out for)
		if RoadCompany.HID + String(r["hamlet_id"]) == String(run["hid"]):
			to = r
	var sits := RoadCompany.stands_at(run)
	var ahead: float = Vector2(p.pos().x, p.pos().z).distance_to(sits)
	_gate("HR1", none and planted and ahead > 40.0 and ahead < 160.0 and (RoadCompany.path_of(run)[-1] as Vector2).distance_to(to["pos"]) < float(to["radius"]) + 60.0, "%s sits by the road to %s, %d m ahead of him; before (%s) there was nobody" % [run["people"]["carrier"]["name"], to["name"], roundi(ahead), early], "%s %s way %d m" % [none, planted, roundi(RoadCompany.length_of(RoadCompany.path_of(run)))])
	# to them, and E
	var at := Vector3(sits.x, 0.0, sits.y)
	await p.travel(at, 1.6, 200.0)
	p.look_at(p.hamlets().trace_spot(p.v, run))
	await p.frames(20)
	var asked: String = p.prompt()
	await p.key(KEY_E)
	await p.frames(10)
	var body := String(p.card_spec().get("body", ""))
	var ids: PackedStringArray = p.card_ids()
	var qid := HamletBook.QUEST + String(run["hid"])
	var e: Dictionary = p.v.session.quest_log.get_entry(0, qid)
	_gate("HR2", asked.contains(String(HamletBook.args(run)["carrier"])) and body.length() > 100 and not body.contains("{") and ids.has("walk") and ids.has("take") and ids.has("home") and String(e.get("status", "")) == "active", "'%s' %s" % [asked, body], "%s | %s" % [str(ids), str(e.get("objective", ""))])
	await p.press_card("walk")
	await p.frames(6)
	await p.press_card("close")
	await p.close_all()
	# he stays where he is: they wait for him; then he goes along
	var said := func() -> Array: return p.hamlets().log.filter(func(l: Dictionary) -> bool: return l["what"] == "work").map(func(l: Dictionary) -> String: return l["text"])
	await p.idle(12.0)
	var stood := RoadCompany.stands_at(_road()).distance_to(sits)
	await p.idle(4.0)
	var waits: bool = RoadCompany.stands_at(_road()).distance_to(sits) <= stood + 1.0 and stood > 5.0
	var half := false
	var kept := true
	for _i in 900:                                       # (the way is up to 450 m long, and they go no faster than he walks)
		run = _road()
		if not RoadCompany.walks(run):
			break
		var q := RoadCompany.stands_at(run)
		await p.walk_keys(Vector3(q.x, 0.0, q.y), 3.0, 6.0)
		run = _road()
		if RoadCompany.walks(run) and int(run["hands"]["done"]) >= 3 and not half:
			half = true
			var was: Dictionary = (run["hands"] as Dictionary).duplicate()
			await p.key(KEY_F5)
			await p.frames(20)
			run["hands"]["m"] = 0
			await p.key(KEY_F9)
			await p.idle(4.0)
			p.v = p.launcher.get(&"active_world") as LivingValley
			p.roads = null
			for _j in 60:
				if SettlementTalk.crowd_of(p.v) != null:
					break
				await p.idle(1.0)
			hamlets = p.hamlets()
			run = _road()
			print("     half way: before the save %s; after the load: %s" % [was, run.get("hands", {})])
			kept = not run.is_empty() and int(was["m"]) > 30 and int(run["hands"]["m"]) >= int(was["m"]) - 3 and int(run["hands"]["m"]) <= int(was["m"]) + 25 and int(run["hands"]["done"]) >= int(was["done"])      # they have gone on with him since, some seconds long; from the 0 put in they would not have come there
		await p.idle(0.3)
	var words: Array = said.call()
	var card := String(p.card_spec().get("body", ""))
	_gate("HR3", waits and half and kept and words.size() == 5 and HamletBook.has(run, "came") and card.contains("fence"), "they walk along with him, wait for him, and speak on the way: %s" % str(words), "waits %s after %.0f m, half way saved %s, card '%s'" % [waits, stood, kept, card.left(120)])
	await p.press_card("close")
	await p.close_all()
	# the one who wrote
	await p.to_daytime(8.0, 16.5)
	await p.travel(ValleyHamlets.person_pos(p.v, run, "young"), 4.0, 240.0)
	var key := String(run["people"]["young"]["key"])
	var met: bool = await p.talk_with(key)
	var lines: Array = SettlementTalk.of(p.v).last_response.get("lines", [])
	var first := String((lines[0] as Dictionary).get("text", "")) if not lines.is_empty() else ""
	_gate("HR6b", lines.size() == 1, "and nothing of the day is hung on them (SettlementTalk, lane N)", "%d lines: %s" % [lines.size(), str(lines.slice(1))])
	_gate("HR6", met and not lines.is_empty() and String(lines[0].get("kind", "")) == "deed" and bool(SettlementTalk.of(p.v).last_response.get("grave", false)) and ValleyHamlets.grave_for(p.v, key) and not ValleyHamlets.grave_for(p.v, "nobody"), "grave words come first, with no greeting before them, and are known as grave")
	var answer: String = await p.say("%s%s:truth" % [ValleyHamlets.DO, run["hid"]])
	run = _road()
	_gate("HR4", first.contains("nineteen days") and answer.contains("fence") and String(run["end"]) == "together" and String(p.v.session.quest_log.get_entry(0, qid).get("status", "")) == "completed", "%s  He says who it is. %s" % [first, answer], str(run["end"]))
	var tk := SettlementTalk.of(p.v)
	if tk.is_open():
		tk.close()
	await p.close_all()
	var keep := ValleyHamlets.keep_spot(p.v, run)
	await p.travel(keep, 1.2, 240.0)
	p.look_at(keep)
	await p.frames(20)
	var look: String = p.prompt()
	await p.key(KEY_E)
	await p.frames(10)
	var read := String(p.card_spec().get("body", ""))
	await p.close_all()
	var hours := ValleyHamlets.book(p.v).bidden(0, int(run["end_day"]) + 1)
	_gate("HR5", read == String(HamletBook.keep(run)["say"]) and HamletBook.away(hours.get(String(run["people"]["carrier"]["key"]), [])) and not RoadCompany.stands_at(run).is_finite(), "'%s' %s" % [look, read])
