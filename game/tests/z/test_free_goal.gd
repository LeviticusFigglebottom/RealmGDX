extends SceneTree
## The goal line is said to the end, and with nothing in hand it knows where he is (QA audit 9, points 1 and 4).
##   GL1  every goal of the data (the lines' meetings, in both themes' words; every quest's objective) ends with a sentence's end
##        and is no longer than the plate holds; planted: the old cut at 96 letters is found
##        a story's line keeps the one he is to meet and the place; what else of the data loses a sentence is listed
##   GL0  the villages' own matters speak first (ValleyHamlets.free_goal): the line and the compass are theirs wherever they say
##        something; GL2 to GL6 are for where they say nothing (fault "no_villages")
##   GL2  at home the line is home's own
##   GL3  in a town of the country it names that town and a house that stands there, and the compass points at that house
##   GL4  on the road, nearer to another town than to home, it names a town that wants somebody, and which way it lies
##   GL3b nobody is named there before he has been told; asked about the town, a keeper tells, and the line names who it is while
##        that door is open
##   GL3c at two in the night it names no house whose door is shut; planted: the day's words at that hour are found
##   GL8  who is sent to a house for work finds it on that house's card, a row he can press, at ten, at half past four and at nine in the
##        evening; when no house pays for any, the line says so (QA audit 14, 3); planted: work promised by the kind of house is found out
##   GL5  planted: a line that knows only home is found out in the town
##   GL7  the journal's Active page says the same, and not that nothing is to be done; planted, it does
##   GL6  back home it is home's again, and the mark is gone
##   godot --headless --path game --script res://tests/z/test_free_goal.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const FreeGoal := preload("res://scenes/valley/free_goal.gd")
const PLATE_HOLDS := 150             # letters in the plate's four lines (test_goal_plate.gd)
const LONG_WHO := "Bertha van Rietveen"
const BENCH := "the bench by the mill"

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.set_environment("REALM_REGION", "1")
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += int(not ok)
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(900)])


static func _filled(s: String) -> String:
	var re := RegEx.create_from_string("\\{(have|count)\\}")
	s = re.sub(s, "3", true)
	re.compile("\\{[^}]+\\}")
	return re.sub(s, LONG_WHO, true)


static func _objectives(v: Variant, out: Array) -> void:
	if v is Dictionary:
		for k: Variant in v:
			if v[k] is String and String(k) == "objective":
				out.append(_filled(v[k]))
			else:
				_objectives(v[k], out)
	elif v is Array:
		for x: Variant in v:
			_objectives(x, out)


## The goal lines of rows whose deed is a "why": `rows`' own, or those under `under` in each.
static func _deeds(rows: Array, under: String, a: Dictionary, words: Dictionary) -> Array:
	var out: Array = []
	for r: Dictionary in rows:
		for g: Dictionary in ((r.get(under, []) as Array) if under != "" else [r]):
			if g.has("why"):
				out.append(String(words["objective"]).format(a.merged({"why": _filled(String(g["why"]))})))
	return out


static func _jsons(dir: String, out: Array) -> void:
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			out.append(dir.path_join(f))
	for d: String in DirAccess.get_directories_at(dir):
		_jsons(dir.path_join(d), out)


## The goals as they would stand on the line that are cut or too long.
static func _bad(goals: Array, cut: Callable) -> Array:
	return goals.map(func(g: String) -> String: return cut.call(g)).filter(func(g: String) -> bool:
		return g.length() > PLATE_HOLDS or (g.length() > 0 and not g[g.length() - 1] in ".!?\"”")
	)


func _goals() -> void:
	var cap := int((ValleyFirstHour.rules()["goal"] as Dictionary)["max_chars"])
	var goals: Array = []
	var dumb: Array = []
	var files: Array = []
	_jsons(ProjectSettings.globalize_path("res://../data"), files)
	for f: String in files:
		if f.contains("objective") or not FileAccess.file_exists(f):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
		if f.contains("stories/lines/") and d is Dictionary:
			for st: Dictionary in ((d as Dictionary)["stages"] as Dictionary).values():
				var deed := _filled(String(st.get("task", "")))        # (the other theme's file has the words it changes, and every task)
				goals.append(StoryEngine.goal_words(String(d["title"]), deed, "by %s, after dark, in 3 days" % BENCH, _filled(String(st.get("journal", "")))))
				if deed.length() < 8:
					dumb.append("%s: %s" % [f.get_file(), st.get("title", "")])
		elif d is Dictionary:
			var o: Array = []
			_objectives(d, o)
			if f.ends_with("hamlets/matters.json"):
				o.append_array(_deeds(d["matters"], "goal", {"where": LONG_WHO, "way": ", north-west of here", "when": ", before seven in the evening"}, d["words"]))
				o.append_array(_deeds(d["errands"], "", {"village": LONG_WHO, "way": ", north-west of here", "when": ", after seven in the morning"}, {"objective": d["words"]["errand_objective"]}))
			elif f.ends_with("pleas/pleas.json"):
				o.append_array(_deeds((d["kinds"] as Dictionary).values(), "goal", {"who": LONG_WHO, "where": "by the wayside shrine"}, PleaBook.data()["words"]))
			goals.append_array(o.filter(func(s: String) -> bool: return s.length() > cap))
	var lost := goals.filter(func(g: String) -> bool: return ValleyFirstHour.whole(g, cap) != g)
	var blind := lost.filter(func(g: String) -> bool: return g.contains(BENCH) and not ValleyFirstHour.whole(g, cap).contains("%s, after dark, in 3 days." % BENCH))
	_gate("GL1", blind.is_empty(), "a story's line keeps the deed, the place and the hour", blind)
	_gate("GL1", dumb.is_empty(), "every meeting of a story has its deed in both themes", dumb)
	for g: String in lost:
		if not g.contains(BENCH):
			print("  shortened: %s | %s" % [ValleyFirstHour.whole(g, cap), g.substr(ValleyFirstHour.whole(g, cap).length())])
	var bad := _bad(goals, func(g: String) -> String: return ValleyFirstHour.whole(g, cap))
	_gate("GL1", goals.size() > 80 and bad.is_empty(), "%d goals of the data are said to a sentence's end" % goals.size(), bad)
	var old := _bad(goals, func(g: String) -> String: return g if g.length() <= cap else g.left(cap - 1).strip_edges() + "…")
	_gate("GL1", old.size() > 20, "planted: the old cut is found", old.size())


func _stand(v: LivingValley, D: RefCounted, at: Vector2) -> void:
	LJ.stand(v, Vector3(at.x, 0.0, at.y), Vector3(at.x, 0.0, at.y - 5.0))
	await D.frames(3)
	await D.wait_ground()
	LJ.stand(v, Vector3(at.x, 0.0, at.y), Vector3(at.x, 0.0, at.y - 5.0))
	await D.frames(150)


## A keeper is asked about his town; if there is a matter, the line names who has it, when that door is open.
func _told(v: LivingValley, tl: TownLife, e: Dictionary, fh: ValleyFirstHour) -> void:
	var sid := String(e["town"]["sid"])
	var part := tl.handlers["matter"] as TownMatter
	var on := part.state(tl, v, sid)
	print("  %s: %s, told: %s" % [e["town"]["name"], on, part.about_more(tl, v, sid)])
	if String(on["stage"]) != "offer":
		return
	var b := tl.business(v, String(on["teller"]))
	var open := tl.is_open_now(v, b)
	var g := fh.goal()
	_gate("GL3b", (g.contains(String(b["keeper"])) and g.contains(String(b["name"])) and g.contains("looking for help")) == open, "told of it, the line names him while his door is open (%s)" % ("open" if open else "shut"), g)


## At three hours of the day: the line's promise, held against the card of the house it names. The promises that are not kept, and how many were made.
func _work(v: LivingValley, tl: TownLife, e: Dictionary, fh: ValleyFirstHour) -> Array:
	var broken := PackedStringArray()
	var made := 0
	for h: float in [10.0, 16.5, 21.0]:
		v.living_clock.advance_minutes(posmod(roundi(h * 60.0) - ValleyOrientation.visible_minute(v), 1440))
		v.atmosphere_rig.set_hour(h, true)
		v.living_clock.flush_jobs()
		for i in 60:
			await process_frame
		var g := fh.goal()
		print("  %s at %.1f: %s" % [e["town"]["name"], TownLife.hour_of(v), g])
		var said := FreeGoal.read(v)
		if not g.contains("willing hands"):
			var pays := (e["businesses"] as Array).filter(func(b: Dictionary) -> bool: return not FreeGoal.paid_job(tl, v, b).is_empty())
			if not pays.is_empty() and not g.contains("looking for help"):
				broken.append("%.1f: there is work at %s, and the line says: %s" % [h, pays[0]["name"], g])
			continue
		made += 1
		var b2: Dictionary = (e["businesses"] as Array).filter(func(x: Dictionary) -> bool: return String(x["name"]) == String(said["house"]) and (said["at"] as Vector3).is_equal_approx(x["pos"]))[0]
		tl.open_card(v, b2)
		await process_frame
		var card: Object = v.hud_orchestrator.interaction_card
		var rows: Array = tl._card._ids.filter(func(id: String) -> bool:
			var btn := card.call(&"choice_button", id) as Button
			return id.begins_with("act:") and btn != null and not btn.disabled and String(said["job"]) != "" and btn.text.contains(String(said["job"])))
		tl.choose(v, "leave")
		if rows.is_empty():
			broken.append("%.1f: %s has no such row, and the line says: %s" % [h, b2["name"], g])
	return [broken, made]


## Two in the night.
func _night(v: LivingValley, tl: TownLife, e: Dictionary, fh: ValleyFirstHour) -> void:
	var by_day := fh.goal()
	var shut := func(g: String) -> Array: return (e["businesses"] as Array).filter(func(b: Dictionary) -> bool: return g.contains(String(b["name"])) and not tl.is_open_now(v, b))
	var now := ValleyOrientation.visible_minute(v)
	v.living_clock.advance_minutes(posmod(120 - now, 1440))
	v.atmosphere_rig.set_hour(2.0, true)
	v.living_clock.flush_jobs()
	for i in 60:
		await process_frame
	var g := fh.goal()
	_gate("GL3c", TownLife.hour_of(v) >= 1.0 and TownLife.hour_of(v) < 4.0 and (shut.call(g) as Array).is_empty() and g.contains(String(e["town"]["name"])), "at %.1f h no house is named whose door is shut" % TownLife.hour_of(v), g)
	var closed := (e["businesses"] as Array).filter(func(b: Dictionary) -> bool: return not tl.is_open_now(v, b))
	_gate("GL3c", not closed.is_empty() and not (shut.call("Ask at %s." % closed[0]["name"]) as Array).is_empty(), "planted: a shut house in the line is found", by_day)


func _run() -> void:
	_goals()
	var D: RefCounted = TD.new(self, "free_goal")
	await D.boot("", 3, TD.COUNTRY)
	var v: LivingValley = D.v
	var fh := ValleyFirstHour.of(v)
	var tl := ValleyLife.of(v).provider("townlife") as TownLife
	var free := UiPanelModel.shared_strings().tr_key("hud.goal.free")
	var o := v.get_node_or_null("ValleyOrientation") as ValleyOrientation
	o.choose("skip")
	await D.frames(30)
	var rows: Array = tl.towns(v).filter(func(e: Dictionary) -> bool: return bool((e["town"] as Dictionary).get("own_people", false)) and (e["town"]["centre"] as Vector2).length() > 300.0)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["town"]["centre"] as Vector2).length() < (b["town"]["centre"] as Vector2).length())
	var first: Vector2 = rows[0]["town"]["centre"]
	for at: Vector2 in [Vector2(8, 12), first * 0.6, first]:
		await _stand(v, D, at)
		var said := ValleyHamlets.free_goal(v)
		var cap := int((ValleyFirstHour.rules()["goal"] as Dictionary)["max_chars"])
		_gate("GL0", said != "" and fh.goal() == ValleyFirstHour.whole(said, cap) and v.hud.goal_text() == fh.goal(), "at %s the villages' own words stand" % at.round(), [said, v.hud.goal_text()])
		_gate("GL0", v.hud.goal_point.is_equal_approx(ValleyHamlets.free_point(v, said)) or not v.hud.goal_point.is_finite() and not ValleyHamlets.free_point(v, said).is_finite(), "and the compass is theirs", [v.hud.goal_point, ValleyHamlets.free_point(v, said)])
	FreeGoal.fault = "no_villages"
	await _stand(v, D, Vector2(8, 12))
	_gate("GL2", String(FreeGoal.read(v)["words"]) == free and fh.goal() == free, "at home: home's own line", fh.goal())
	_gate("GL3", rows.size() >= 3, "the country has towns", rows.size())
	for e: Dictionary in rows.slice(0, 2):
		var t: Dictionary = e["town"]
		await _stand(v, D, t["centre"])
		var g := fh.goal()
		var at: Vector3 = FreeGoal.read(v)["at"]
		var house := (e["businesses"] as Array).filter(func(b: Dictionary) -> bool: return g.contains(String(b["name"])) and at.is_equal_approx(b["pos"]))
		_gate("GL3", g.contains(String(t["name"])) and house.size() >= 1 and v.hud.goal_text() == g, "in %s the line names it and a house of it" % t["name"], [g, v.hud.goal_text()])
		_gate("GL3", v.hud.goal_point.is_equal_approx(at), "and the compass points at that house", [v.hud.goal_point, at])
		_gate("GL3b", not g.contains("looking for help"), "nobody is named before he has been told", g)
		await _told(v, tl, e, fh)
		var home_is := (t["centre"] as Vector2) * 0.72
		await _stand(v, D, home_is)
		g = fh.goal()
		var named := rows.filter(func(r: Dictionary) -> bool: return g.contains(String(r["town"]["name"])))
		var there: Dictionary = FreeGoal.read(v)
		var closer: bool = not named.is_empty() and (named[0]["town"]["centre"] as Vector2).distance_to(home_is) < home_is.length()
		var way := FreeGoal.way_words(home_is, named[0]["town"]["centre"]) if closer else ""
		if not closer:
			print("  named: %s" % str(named.map(func(r: Dictionary) -> String: return r["town"]["name"])))
		_gate("GL4", closer and g.contains(way) and String(there["words"]) == g, "on the road to %s: who wants somebody, and the way" % t["name"], g)
	var kept := 0
	for e8: Dictionary in rows.slice(0, 3):
		await _stand(v, D, e8["town"]["centre"])
		var w8: Array = await _work(v, tl, e8, fh)
		kept += int(w8[1])
		_gate("GL8", (w8[0] as PackedStringArray).is_empty(), "%s: who is sent for work finds it on the card, and none is kept from him" % e8["town"]["name"], w8[0])
	_gate("GL8", kept > 0, "work was promised", kept)
	FreeGoal.fault = "by_kind"
	var found := 0
	for e9: Dictionary in rows.slice(0, 3):
		await _stand(v, D, e9["town"]["centre"])
		found += (await _work(v, tl, e9, fh))[0].size()
	_gate("GL8", found > 0, "planted: work promised by the kind of house is found out", found)
	FreeGoal.fault = "no_villages"
	await _stand(v, D, rows[0]["town"]["centre"])
	await _night(v, tl, rows[0], fh)
	FreeGoal.fault = "nowhere"
	_gate("GL5", not fh.goal().contains(String(rows[0]["town"]["name"])), "planted: a line that knows only home is found out", fh.goal())
	FreeGoal.fault = "no_villages"
	await _stand(v, D, Vector2(8, 12))
	_gate("GL6", fh.goal() == free and v.hud.goal_text() == free, "home again: home's line", v.hud.goal_text())
	v.action_open_realm_hub(&"journal")
	await D.frames(3)
	var js: JournalScreen = v.hud_orchestrator.screens_host.journal_screen
	for planted: bool in [false, true]:
		if planted:
			js.goal_words = Callable()
			js.refresh()
			await D.frames(1)
		var aim := js.find_child("AimLine", true, false) as Label
		var empty := js.find_child("EmptyStateLabel", true, false) as Label
		if planted:
			_gate("GL7", aim == null and empty != null, "planted: the page that knows no goal says that nothing is owed", empty.text if empty != null else "")
		else:
			_gate("GL7", js.get_active_quests().is_empty() and aim != null and aim.text == free and empty == null, "the journal's Active page says what the line outside says", [js.get_active_quests().size(), aim.text if aim != null else "none"])
	print("free_goal: %d checks, %d failed" % [checks, fails])
	D.finish()
	quit(fails)
