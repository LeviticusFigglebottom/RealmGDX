extends SceneTree
## Cloud MQ (docs/cloud/mq/HAMLETS.md): the matters of the hamlets by the book alone, no world built (about a minute).
##   HB1  the data has no fault, and a matter for every trade the land gives out
##   HB2  the faults a matter may have are found (planted, one each)
##   HB3  five seeds that are not 1: every hamlet of every design has its whole matter out of its own cast, no two alike in a country
##        whose first person works in its trade; every end that a word brings about is reached by asking and by the rows that are open
##   HB4  the same for all seven, and every end leaves the village other than it was; its people, the neighbours and the road have words
##        for it, no name missing; a week after, not before, somebody who has not gone away has a word; whoever has gone is not to be met
##   HB5  a notice a day hangs at home from one of the villages: which, whose, where to and what for
##   HB6  let be, it ends without him: after ten days, after sixteen when he has asked
##   HB7  the work of his own hands: every matter has some, no two the same; begun, half done and saved, done to the last piece, it comes to
##        the same end as the way it belongs to; the village speaks of it from an hour after, and one it is about does not say it
##   HB8  saved and read back it is the same; one of a matter that is no more is let go
##   HB10 nobody is asked about a matter he has not heard of (HamletBook.heard_of; planted: they were)
##   HB12 a trade with two matters has now the one, now the other, by the world
##   HB11 the journal's page of a matter grows with each thing he learns (HamletBook.learnt; planted: it said the same to the end)
##   HB13 one who never comes round (`ever`): the next line each day, the last for good, kept in the save
##   HB14 no matter can be ended in the talk that opens it (QA AUDIT_17, 7: the first row of the first talk was a lie, and it was over)
##   HB9  planted: a run whose marks are taken away has no way to that end
## godot --headless --path game --script res://tests/hamlets/test_hamlet_book.gd

const D := preload("res://world/region/region_design.gd")
const Inputs := preload("res://world/region/region_plan_inputs.gd")
const SEEDS: Array[int] = [2, 3, 5, 7, 11]

var fails := 0
var checks := 0
var evers := 0


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["ok  " if ok else "FAIL", id, what, "" if ok or more == "" else "  [" + more.left(600) + "]"])


func _initialize() -> void:
	_run.call_deferred()


func _design(sd: int) -> RegionDesign:
	var bel := ValleyLandscapeBuilder.new()
	bel.prepare(sd)
	var d := RegionDesign.new()
	var setl := Inputs.demo_settlements()
	d.setup(bel, sd, D.make_plan(sd, setl, int(setl[0]["id"])), true)
	return d


func _ctx(d: RegionDesign, casts: Dictionary, rec: Dictionary, sd: int) -> Dictionary:
	var next: Dictionary = {}
	for o: Dictionary in d.settlement_recs:
		if o != rec and (next.is_empty() or (o["pos"] as Vector2).distance_to(rec["pos"]) < (next["pos"] as Vector2).distance_to(rec["pos"])):
			next = o
	var mid: Vector2 = ((rec["pos"] as Vector2) + (next["pos"] as Vector2)) * 0.5
	return {"seed": sd, "day": 3, "rec": rec, "cast": casts[rec["id"]], "other": {"rec": next, "cast": casts[next["id"]]},
		"place": {"id": "wc:windmill:0_0", "title": "the windmill", "pos": Vector3(mid.x, 0.0, mid.y)}, "head": ""}


## Every end that can be had from `run`, by asking anybody and doing whatever is open, in any order: {end: run}.
func _all_ends(run: Dictionary) -> Dictionary:
	var out := {}
	var seen := {}
	var todo: Array = [run]
	while not todo.is_empty():
		var r: Dictionary = todo.pop_back()
		var ms: Array = (r["marks"] as Array).duplicate()
		ms.sort()
		if seen.has(str(ms)):
			continue
		seen[str(ms)] = true
		if HamletBook.goal(r).is_empty() or HamletBook.objective(r).contains("{") or HamletBook.objective(r) == "":
			out["no goal"] = r
		for role: String in (r["people"] as Dictionary).keys() + [HamletBook.TRACE]:
			var n: Dictionary = r.duplicate(true)
			if role != HamletBook.TRACE:
				var said := HamletBook.ask(n, role)
				if said == "" or said.contains("{"):
					out["no word"] = n
				todo.append(n)
			elif HamletBook.trace_open(n):
				for m: String in HamletBook.def(n)["trace"]["marks"]:
					HamletBook.mark(n, m)
				todo.append(n)
			for w: Dictionary in HamletBook.ways(r, role):
				var t: Dictionary = r.duplicate(true)
				var words := HamletBook.take(t, role, String(w["id"]), 5)
				if words == "" or words.contains("{") or String(w["label"]).contains("{"):
					out["no word"] = t
				if HamletBook.open(t):
					todo.append(t)
				elif not out.has(String(t["end"])):
					out[String(t["end"])] = t
	return out


func _run() -> void:
	var d := HamletBook.data()
	var props: Array = (DataRoot.load_json("ai/voxel_props.json") as Dictionary).get("models", {}).keys()
	var errs := HamletBook.validate(d, props)
	var trades: Array = (SettlementPlanner.rules()["trades"] as Array).map(func(t: Dictionary) -> String: return t["id"])
	var none: Array = trades.filter(func(t: String) -> bool: return HamletBook.matter_for({"trade": t, "hamlet_id": "hamlet_1"}, 1).is_empty())
	_gate("HB1", errs.is_empty() and none.is_empty() and props.size() > 50, "%d matters without a fault, one at least for each of %d trades" % [(d["matters"] as Array).size(), trades.size()], str(errs) + str(none) + str(props.size()))
	_heard()
	_planted(d, props)
	var all := {}
	var whole := 0
	var wrong: Array = []
	for sd: int in SEEDS:
		var ds := _design(sd)
		var casts := {}
		for rec: Dictionary in ds.settlement_recs:
			casts[rec["id"]] = SettlementPeople.cast(rec, sd)
		var b := HamletBook.new()
		var mine := {}
		for rec: Dictionary in ds.settlement_recs:
			var run := b.begin(0, _ctx(ds, casts, rec, sd))
			if run.is_empty():
				wrong.append("seed %d %s (%s): nothing" % [sd, rec["name"], rec["trade"]])
				continue
			if mine.has(run["matter"]):
				wrong.append("seed %d: %s twice" % [sd, run["matter"]])
			mine[run["matter"]] = true
			var first: Dictionary = (run["people"] as Dictionary).values()[0]
			var works: bool = (casts[rec["id"]]["residents"] as Array).any(func(r: Dictionary) -> bool: return String(r["id"]) == String(first["key"]) and String(r["work"]) != "")
			if not works:
				wrong.append("seed %d %s: %s has no hand in its trade" % [sd, rec["name"], first["name"]])
			whole += 1
			all[run["matter"]] = run
			print("     seed %d  %-14s %-7s %-13s %s, by %s: %s" % [sd, rec["name"], rec["trade"], run["matter"], run["v"]["other"], rec.get("tier", "?"),
				", ".join((run["people"] as Dictionary).values().map(func(p: Dictionary) -> String: return "%s %s" % [p["name"], str(p["hours"][0])]))])
			_ends(run, wrong)
		var again := HamletBook.new()
		for rec: Dictionary in ds.settlement_recs:
			if JSON.stringify(again.begin(0, _ctx(ds, casts, rec, sd))) != JSON.stringify(b.run_of(0, String(rec["hamlet_id"]))):
				wrong.append("seed %d: %s not the same twice" % [sd, rec["name"]])
	_gate("HB3", wrong.is_empty() and whole >= SEEDS.size() * 2, "%d hamlets of %d seeds have their matter, each its own; every end by word is reached, every step has a goal" % [whole, SEEDS.size()], str(wrong))
	# The seeds give some of the trades: the others are put on a hamlet by hand, so that each matter's ends are walked.
	var ds2 := _design(2)
	var casts2 := {}
	for rec: Dictionary in ds2.settlement_recs:
		casts2[rec["id"]] = SettlementPeople.cast(rec, 2)
	wrong = []
	for m: Dictionary in d["matters"]:
		var t := String(m["id"])
		var rec: Dictionary = (ds2.settlement_recs[0] as Dictionary).duplicate()
		rec["trade"] = m["trade"]
		var ctx := _ctx(ds2, casts2, ds2.settlement_recs[0], 2)
		ctx["rec"] = rec
		ctx["matter"] = t
		var b := HamletBook.new()
		var run := b.begin(0, ctx)
		if run.is_empty():
			wrong.append(t)
			continue
		var ends := _ends(run, wrong)
		var led := _led(run.duplicate(true))
		if led == "":
			wrong.append("%s: whoever goes where the journal sends him never comes to an end by way of the neighbours" % run["matter"])
		for e: String in ends:
			_after_all(ends[e], b, wrong)
	_gate("HB4", wrong.is_empty(), "all %d matters, the one of the road among them: every end by word is reached, and every end has its look, its words here, next door and on the road, and a word a week later; the journal alone leads by way of the neighbours to one" % (d["matters"] as Array).size(), str(wrong))
	_gate("HB13", evers >= 4, "%d ends leave somebody who never comes round: a line a day, the last of them for good" % evers)
	_board(ds2, casts2)
	_work(ds2, casts2)
	_left(all.values()[0])
	_saved(all)
	_pages(all)
	_other_worlds()
	print("HAMLET BOOK: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	print("SUMMARY %d/%d" % [checks - fails, checks])
	quit(0 if fails == 0 else 1)


func _ends(run: Dictionary, wrong: Array) -> Dictionary:
	var got := _all_ends(run.duplicate(true))
	for bad: String in ["no goal", "no word"]:
		if got.has(bad):
			wrong.append("%s: %s at %s" % [run["matter"], bad, str(got[bad]["marks"])])
			got.erase(bad)
	for e: String in HamletBook.def(run)["ends"]:
		if e != HamletBook.LEFT and not got.has(e):
			wrong.append("%s: %s is not to be had" % [run["matter"], e])
	var left: Dictionary = run.duplicate(true)
	HamletBook.close(left, HamletBook.LEFT, 13)
	got[HamletBook.LEFT] = left
	return got


## A player who only goes where the goal sends him, takes no coin and pays none, and ends nothing before he has heard the neighbours:
## the end he comes to, "" when he goes round in a ring.
func _led(run: Dictionary) -> String:
	for _i in 16:
		var g := HamletBook.goal(run)
		var who := String(g["who"])
		if who == HamletBook.TRACE:
			for m: String in HamletBook.def(run)["trace"]["marks"]:
				HamletBook.mark(run, m)
		else:
			HamletBook.ask(run, who)
		var next_door: bool = (run["people"] as Dictionary).keys().any(func(r: String) -> bool: return int(run["people"][r]["far"]) == 1 and HamletBook.has(run, "met_" + r))
		for w: Dictionary in HamletBook.ways(run, who):
			if int(w["pay"]) == 0 and int(w["cost"]) == 0 and (String(w["end"]) == "" or next_door) and HamletBook.open(run):
				HamletBook.take(run, who, String(w["id"]), 5)
		if not HamletBook.open(run):
			return String(run["end"])
	return ""


func _after_all(run: Dictionary, b: HamletBook, wrong: Array) -> void:
	var at := "%s/%s" % [run["matter"], run["end"]]
	var here := String(run["id"])
	var before: Array = HamletBook.def(run)["sight"]
	if HamletBook.look(run, here) == before or (HamletBook.look(run, here) as Array).is_empty():
		wrong.append(at + ": looks the same")
	for t: String in [String(run["sum"]), HamletBook.folk(run, here), HamletBook.folk(run, String(run["other"])), HamletBook.text_of(run, HamletBook.end_of(run)["road"]), String(HamletBook.after(run, int(run["end_day"]) + 7).get("say", ""))]:
		if t == "" or t.contains("{"):
			wrong.append(at + ": " + t)
	if not HamletBook.after(run, int(run["end_day"]) + 6).is_empty() or HamletBook.folk(run, "elsewhere") != "":
		wrong.append(at + ": too soon, or somebody it does not concern")
	_never_round(run.duplicate(true), at, wrong)
	b._slots[0] = {String(run["hid"]): run}
	var hours := b.bidden(0, int(run["end_day"]) + 7)
	for role: String in run["people"]:
		var key := String(run["people"][role]["key"])
		var gone: bool = role in (HamletBook.end_of(run).get("gone", []) as Array)
		if gone != (hours.has(key) and HamletBook.away(hours[key])):
			wrong.append("%s: %s gone %s" % [at, role, gone])
		if role == String(HamletBook.after(run, int(run["end_day"]) + 7)["role"]) and (not hours.has(key) or HamletBook.away(hours[key])):
			wrong.append("%s: %s has a word and is not to be met" % [at, role])


## One who never comes round: another line each day he meets them, the same all day, the last of them for good, through a save too.
func _never_round(run: Dictionary, at: String, wrong: Array) -> void:
	var ev: Dictionary = HamletBook.end_of(run).get("ever", {})
	if ev.is_empty():
		return
	evers += 1
	var who := String(ev["who"])
	var said: Array = []
	for i in 5:
		said.append(HamletBook.ever(run, who, 20 + i * 3))
		if HamletBook.ever(run, who, 20 + i * 3) != said[i] or String(said[i]).contains("{") or said[i] == "":
			wrong.append("%s: %s says %s" % [at, who, said[i]])
		if i == 1:
			run = PleaBook._whole(JSON.parse_string(JSON.stringify(run)))
	if said[0] == said[1] or said[1] == said[2] or said[2] != said[4]:
		wrong.append("%s: %s does not go on to the last line and stay there: %s" % [at, who, said])
	for role: String in run["people"]:
		if role != who and HamletBook.ever(run, role, 40) != "":
			wrong.append("%s: %s is no part of it" % [at, role])
	if HamletBook.shut(run).is_empty() == bool(ev.get("shut", false)):
		wrong.append("%s: whose door is shut" % at)


func _work(d: RegionDesign, casts: Dictionary) -> void:
	var bad: Array = []
	var done := 0
	var two := 0
	for m: Dictionary in HamletBook.data()["matters"]:
		var rec: Dictionary = (d.settlement_recs[0] as Dictionary).duplicate()
		rec["trade"] = m["trade"]
		var ctx := _ctx(d, casts, d.settlement_recs[0], 2)
		ctx["rec"] = rec
		ctx["matter"] = m["id"]
		for w: Dictionary in m["ways"]:
			if not w.has("hands"):
				continue
			var run := HamletBook.new().begin(0, ctx)
			run["marks"] = (w.get("if", []) as Array).duplicate()
			for role: String in run["people"]:
				if not HamletBook.has(run, "met_" + role):
					HamletBook.mark(run, "met_" + role)
			var plain: Dictionary = run.duplicate(true)
			var words := HamletBook.take(plain, String(w["at"]), String(w["id"]), 5)
			var said := [HamletBook.set_to(run, String(w["at"]), String(w["id"]))]
			var n := int(w["hands"]["n"])
			var over := ""
			for i in n:
				said.append(HamletBook.objective(run))
				if not HamletBook.objective(run).contains("(%d of %d)" % [i, n]) and not RoadCompany.walks(run):
					bad.append(HamletBook.objective(run))
				if String(HamletBook.goal(run)["who"]) != HamletBook.HANDS or over != "" or HamletBook.ways(run, String(w["at"])).any(func(x: Dictionary) -> bool: return x["id"] == w["id"]):
					bad.append("%s: not in hand at piece %d" % [m["id"], i])
				var beside := func() -> bool: return ((run["people"] as Dictionary).keys() + [HamletBook.TRACE]).any(func(r: String) -> bool: return HamletBook.ways(run, r).any(func(x: Dictionary) -> bool: return x["end"] != ""))
				if beside.call():
					bad.append("%s: another end stands open while his work waits" % m["id"])
				HamletBook.planted_both_ends = true
				two += int(beside.call())
				HamletBook.planted_both_ends = false
				if i == 1:
					run = PleaBook._whole(JSON.parse_string(JSON.stringify(run)))
				var got := HamletBook.lend_a_hand(run, 5)
				said.append(got["say"])
				over = String(got["over"])
			if over != words or String(run["end"]) != String(plain["end"]) or run["marks"] != plain["marks"] or run.has("hands") or not HamletBook.lend_a_hand(run, 5).is_empty() or said.any(func(t: String) -> bool: return t == "" or t.contains("{")):
				bad.append("%s/%s: %s" % [m["id"], w["id"], str(said)])
			done += 1
		for e: String in m["ends"]:
			var run := HamletBook.new().begin(0, ctx)
			HamletBook.close(run, e, 5)
			run["end_tick"] = 5 * 1440 + 960
			var eve := HamletBook.says_of_it(run, String(run["id"]), 5 * 1440 + 1020)
			var kept := HamletBook.keep(run)
			if HamletBook.says_of_it(run, String(run["id"]), 5 * 1440 + 1000) != "" or HamletBook.says_of_it(run, String(run["id"]), 6 * 1440) != HamletBook.folk(run, String(run["id"])) \
					or (e != HamletBook.LEFT and (eve == "" or eve == HamletBook.folk(run, String(run["id"])) or kept.is_empty())) or (eve + str(kept)).contains("{who") or eve.contains("{"):
				bad.append("%s/%s of an evening: %s %s" % [m["id"], e, eve, kept])
	var about := HamletBook.new().begin(0, _ctx(d, casts, d.settlement_recs[0], 2))
	var one: Dictionary = (about["people"] as Dictionary).values()[0]
	var nm := String(HamletBook.args(about)[(about["people"] as Dictionary).keys()[0]])
	if not HamletBook.names_them(about, String(one["key"]), nm + " did it.") or HamletBook.names_them(about, "somebody", nm + " did it."):
		bad.append("who speaks of themselves as of another is not found")
	_gate("HB7", two > 0, "planted: he can sell the grain he is burning", str(two))
	_gate("HB7", bad.is_empty() and done >= 7, "%d ways are done by his own hands, piece by piece, saved half way, to the same end; the village speaks of every end the same evening" % done, str(bad))


## Thirty days at home of one who never rides out, and of one who takes what hangs there.
func _board(d: RegionDesign, casts: Dictionary) -> void:
	var near: Array = d.settlement_recs.map(func(r: Dictionary) -> Dictionary: return _ctx(d, casts, r, 2))
	var dirs := {}
	for r: Dictionary in d.settlement_recs:
		dirs[String(r["hamlet_id"])] = "north"
	var b := HamletBook.new()
	var bad: Array = []
	var kinds: Array = []
	var most := 0
	var seen := {}
	for day in range(3, 33):
		var got := b.post(0, near, dirs, day, 2)
		if got.is_empty() or not b.post(0, near, dirs, day, 2).is_empty():
			bad.append("day %d: %s" % [day, got])
		kinds.append(got.get("kind", ""))
		var rows := b.board_rows(0)
		most = maxi(most, rows.size())
		for row: Dictionary in rows:
			seen[row["title"]] = true
			if str(row).contains("{who") or str(row).contains("{vill") or str(row).contains("{dir") or str(row).contains("{pay") or not String(row["offer"]).contains(String(row["settlement_name"])) or String(row["quest_id"]) == "":
				bad.append(str(row))
	var a: Dictionary = b.errands(0).back()
	a["state"] = "taken"
	var hours := b.bidden_errands(0, b.bidden(0, 33))
	var c := HamletBook.new()
	c.from_dict(0, JSON.parse_string(JSON.stringify(b.to_dict(0))))
	if not hours.has(a["key"]) or JSON.stringify(c.to_dict(0), "", true) != JSON.stringify(b.to_dict(0), "", true) or not c.post(0, near, dirs, 32, 2).is_empty():
		bad.append("the one of the errand is not to be met, or the board is not saved as it was")
	for w: String in ["title", "offer", "why", "label", "say"]:
		for e: Dictionary in HamletBook.data()["errands"]:
			a["kind"] = e["id"]
			if HamletBook.errand_text(a, w).contains("{") or HamletBook.errand_text(a, w) == "":
				bad.append("%s %s" % [e["id"], w])
	_gate("HB5", bad.is_empty() and kinds.slice(0, 4) == ["matter", "matter", "errand", "matter"] and seen.size() >= 8, "a notice a day from the villages, the first of them a village's own matter; %d different in 30 days, at most %d at once; saved" % [seen.size(), most], str(bad) + str(kinds))


func _left(some: Dictionary) -> void:
	var r: Dictionary = some.duplicate(true)
	var seen: bool = not HamletBook.due_left(r, 12) and HamletBook.due_left(r, 13)
	HamletBook.ask(r, String((r["people"] as Dictionary).keys()[0]))
	var asked: bool = not HamletBook.due_left(r, 18) and HamletBook.due_left(r, 19)
	HamletBook.close(r, HamletBook.LEFT, 19)
	_gate("HB6", seen and asked and not HamletBook.due_left(r, 60) and HamletBook.ways(r, String((r["people"] as Dictionary).keys()[0])).is_empty(), "let be it ends without him after ten days, after sixteen once he has asked, and then nothing is open")
	var p: Dictionary = some.duplicate(true)
	HamletBook.planted_nothing = true
	var nothing := HamletBook.new().begin(0, {"seed": 1, "day": 1, "rec": {"hamlet_id": "x", "trade": "grain", "id": "x"}, "cast": {}, "other": {"rec": {}, "cast": {}}, "place": {"id": "x"}})
	HamletBook.planted_nothing = false
	p["marks"] = []
	_gate("HB9", nothing.is_empty() and HamletBook.take(p, String(HamletBook.def(p)["ways"][0]["at"]), String(HamletBook.def(p)["ways"][0]["id"]), 5) == "", "planted: knowing nothing he cannot take the way; the country that wants nothing has none")


func _saved(all: Dictionary) -> void:
	var b := HamletBook.new()
	b._slots[0] = {}
	for m: String in all:
		var r: Dictionary = (all[m] as Dictionary).duplicate(true)
		r["hid"] = m
		HamletBook.ask(r, String((r["people"] as Dictionary).keys()[0]))
		b._slots[0][m] = r
	var c := HamletBook.new()
	var got := c.from_dict(0, JSON.parse_string(JSON.stringify(b.to_dict(0))))
	var same: bool = bool(got["ok"]) and JSON.stringify(c.to_dict(0), "", true) == JSON.stringify(b.to_dict(0), "", true)
	var bad: Dictionary = b.to_dict(0)
	(bad["runs"].values()[0] as Dictionary)["matter"] = "no_more"
	var e := HamletBook.new()
	e.from_dict(0, bad)
	_gate("HB8", same and e.runs(0).size() == all.size() - 1 and HamletBook.new().to_dict(0).is_empty() and bool(HamletBook.new().from_dict(0, {})["ok"]), "saved and read back the same (%d runs); one of a matter that is no more is let go; an old save has none" % all.size())


## Each fault once, in a copy of the data.
func _heard() -> void:
	var fresh := {"state": "posted", "marks": []}
	var before := HamletBook.heard_of(fresh)
	HamletBook.planted_all_know = true
	var old := HamletBook.heard_of(fresh)
	HamletBook.planted_all_know = false
	_gate("HB10", not before and old and HamletBook.heard_of({"state": "asked", "marks": []}) and HamletBook.heard_of({"state": "seen", "marks": ["met_smith"]}),
		"others are asked about a matter only once he has heard of it; planted: at once", str([before, old]))


## HB12: the same trade has another matter in another world (QA AUDIT_14: two worlds, one story); planted: everywhere the first.
func _other_worlds() -> void:
	var got: Array = []
	for planted: bool in [false, true]:
		HamletBook.planted_first_only = planted
		for t: String in ["grain", "timber"]:
			var seen := {}
			for sd in range(1, 21):
				var id := String(HamletBook.matter_for({"trade": t, "hamlet_id": "hamlet_2"}, sd)["id"])
				seen[id] = int(seen.get(id, 0)) + 1
			got.append(seen)
	HamletBook.planted_first_only = false
	var fair := func(s: Dictionary) -> bool: return s.size() == 2 and s.values().min() >= 4
	_gate("HB12", fair.call(got[0]) and fair.call(got[1]) and got[2].size() == 1 and got[3].size() == 1, "in twenty worlds a grain village and a timber village have one story or the other; planted: always the first", str(got))


## HB11: the journal's page grows with what he learns, names who spoke of it, and says each thing in words.
func _pages(all: Dictionary) -> void:
	var bad: Array = []
	for planted: bool in [false, true]:
		HamletBook.planted_says_nothing = planted
		for id: String in all:
			var r: Dictionary = (all[id] as Dictionary).duplicate(true)
			var was := HamletBook.learnt(r).size()
			var given: Array = (HamletBook.matter(id)["learnt"] as Dictionary).keys()
			for k: String in given:
				HamletBook.mark(r, k)
			var page := HamletBook.learnt(r)
			if was != 1 or page.size() != 1 + given.size() or HamletBook.asker(r) == "" or page.any(func(l: String) -> bool: return l.contains("{") or l.length() > 190):
				bad.append([planted, id, page])
	HamletBook.planted_says_nothing = false
	_gate("HB11", bad.size() == all.size() and bad.all(func(b: Array) -> bool: return b[0]), "the journal keeps each thing he learns (%d matters); planted: the same line from first to last" % all.size(), str(bad.filter(func(b: Array) -> bool: return not b[0])))


func _planted(d: Dictionary, props: Array) -> void:
	var missed: Array = []
	var spoil := {
		"nobody next door": func(m: Dictionary) -> void:
			for p: Dictionary in (m["people"] as Dictionary).values():
				p.erase("in"),
		"nothing to do by hand": func(m: Dictionary) -> void:
			for w: Dictionary in m["ways"]:
				w.erase("hands"),
		"the work of the next village": func(m: Dictionary) -> void:
			for w: Dictionary in m["ways"]:
				if w.has("hands"):
					w["hands"]["prompt"] = "[@interact] Load a crate",
		"a gift nobody makes": func(m: Dictionary) -> void: (m["ends"].values()[0] as Dictionary)["week"]["gift"] = {"id": "no_such_thing", "say": "Here."},
		"nothing that stays": func(m: Dictionary) -> void: (m["ends"].values()[0] as Dictionary).erase("keep"),
		"no end for doing nothing": func(m: Dictionary) -> void: (m["ends"] as Dictionary).erase("left"),
		"one end only": func(m: Dictionary) -> void: m["ways"] = (m["ways"] as Array).filter(func(w: Dictionary) -> bool: return not w.has("end")).slice(0, 1) + [(m["ways"] as Array).filter(func(w: Dictionary) -> bool: return w.has("end"))[0]],
		"no step next door": func(m: Dictionary) -> void: m["goal"] = (m["goal"] as Array).filter(func(r: Dictionary) -> bool: return String((m["people"].get(String(r["who"]), {}) as Dictionary).get("in", "")) != "other"),
		"a mark nobody gives": func(m: Dictionary) -> void: (m["goal"][0] as Dictionary)["if"] = ["nobody_says"],
		"nobody sends him on": func(m: Dictionary) -> void: m["trace"]["say"] = "Turf has been cut here and laid back. Under it is rye.",
		"a prop nobody made": func(m: Dictionary) -> void: (m["sight"][0] as Array)[0] = "no_such_thing",
		"the village as it was": func(m: Dictionary) -> void: (m["ends"].values()[0] as Dictionary)["look"] = m["sight"],
		"a page that learns nothing": func(m: Dictionary) -> void: (m["learnt"] as Dictionary).erase("found"),
		"a price not told": func(m: Dictionary) -> void:
			for w: Dictionary in m["ways"]:
				w["label"] = String(w["label"]).replace("{pay}", "").replace("{cost}", ""),
		"a word from one who left": func(m: Dictionary) -> void: (m["ends"].values()[0] as Dictionary)["gone"] = [(m["ends"].values()[0] as Dictionary)["week"]["who"]],
		"an enemy with one line": func(m: Dictionary) -> void: (m["ends"].values()[0] as Dictionary)["ever"] = {"who": (m["people"] as Dictionary).keys()[0], "say": ["No."]},
		"an enemy who has gone away": func(m: Dictionary) -> void:
			(m["ends"].values()[0] as Dictionary)["ever"] = {"who": (m["people"] as Dictionary).keys()[0], "say": ["No.", "No.", "No."]}
			(m["ends"].values()[0] as Dictionary)["gone"] = [(m["people"] as Dictionary).keys()[0]],
		"too long for the street": func(m: Dictionary) -> void: m["overheard"][0][0] = "This is by far too much to be called over a street"}
	for k: String in spoil:
		var c: Dictionary = d.duplicate(true)
		(spoil[k] as Callable).call(c["matters"][0])
		if HamletBook.validate(c, props).is_empty():
			missed.append(k)
	_gate("HB2", missed.is_empty(), "planted: %d faults, each found" % spoil.size(), str(missed))
	var hasty: Array = (d["matters"] as Array).filter(func(m: Dictionary) -> bool: return not _hasty(m).is_empty()).map(func(m: Dictionary) -> String: return String(m["id"]))
	var nets: Dictionary = (d["matters"] as Array).filter(func(m: Dictionary) -> bool: return String(m["id"]) == "cut_nets")[0].duplicate(true)
	for w: Dictionary in nets["ways"]:
		if String(w["id"]) == "blame":
			w["if"] = ["cut"]
	_gate("HB14", hasty.is_empty() and _hasty(nets) == ["blame"], "whoever opens a matter cannot be given its end in the same talk; planted: the nets as they were", str(hasty))


## The ways of a matter open to him right after the talk its first aim sends him to, with the same person: [id].
func _hasty(m: Dictionary) -> Array:
	var first := String((m["goal"] as Array).filter(func(g: Dictionary) -> bool: return (g.get("if", []) as Array).is_empty()).back()["who"])
	var has := {}
	for s: Dictionary in (m["says"] as Dictionary).get(first, []):
		if (s.get("if", []) as Array).is_empty():
			for k: String in s.get("marks", []):
				has[k] = true
	return (m["ways"] as Array).filter(func(w: Dictionary) -> bool: return String(w["at"]) == first and has.has_all(w.get("if", []))).map(func(w: Dictionary) -> String: return String(w["id"]))
