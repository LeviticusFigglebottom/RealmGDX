extends SceneTree
## The goal line is said to the end, and with nothing in hand it knows where he is (QA audit 9, points 1 and 4).
##   GL1  every goal of the data (the lines' meetings, in both themes' words; every quest's objective) ends with a sentence's end
##        and is no longer than the plate holds; planted: the old cut at 96 letters is found
##   GL2  at home the line is home's own
##   GL3  in a town of the country it names that town and a house that stands there, and the compass points at that house
##   GL4  on the road, nearer to another town than to home, it names a town that wants somebody, and which way it lies
##   GL5  planted: a line that knows only home is found out in the town
##   GL6  back home it is home's again, and the mark is gone
##   godot --headless --path game --script res://tests/z/test_free_goal.gd

const TD := preload("res://tests/townlife/town_drive.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const FreeGoal := preload("res://scenes/valley/free_goal.gd")
const PLATE_HOLDS := 150             # letters in the plate's four lines (test_goal_plate.gd)
const LONG_WHO := "Bertha van Rietveen"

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
	var files: Array = []
	_jsons(ProjectSettings.globalize_path("res://../data"), files)
	for f: String in files:
		if f.contains("objective") or not FileAccess.file_exists(f):
			continue
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(f))
		if f.contains("stories/lines/") and d is Dictionary:
			for st: Dictionary in ((d as Dictionary)["stages"] as Dictionary).values():
				goals.append(StoryEngine.word("journal.line", {"title": d["title"], "who": LONG_WHO, "where": "the bench by the mill", "when": "", "why": _filled(String(st.get("journal", "")))}))
		elif d is Dictionary:
			var o: Array = []
			_objectives(d, o)
			goals.append_array(o.filter(func(s: String) -> bool: return s.length() > cap))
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
	await _stand(v, D, Vector2(8, 12))
	_gate("GL2", String(FreeGoal.read(v)["words"]) == free and fh.goal() == free, "at home: home's own line", fh.goal())
	var rows: Array = tl.towns(v).filter(func(e: Dictionary) -> bool: return bool((e["town"] as Dictionary).get("own_people", false)) and (e["town"]["centre"] as Vector2).length() > 300.0)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["town"]["centre"] as Vector2).length() < (b["town"]["centre"] as Vector2).length())
	_gate("GL3", rows.size() >= 3, "the country has towns", rows.size())
	for e: Dictionary in rows.slice(0, 2):
		var t: Dictionary = e["town"]
		await _stand(v, D, t["centre"])
		var g := fh.goal()
		var at: Vector3 = FreeGoal.read(v)["at"]
		var house := (e["businesses"] as Array).filter(func(b: Dictionary) -> bool: return g.contains(String(b["name"])) and at.is_equal_approx(b["pos"]))
		_gate("GL3", g.contains(String(t["name"])) and house.size() >= 1 and v.hud.goal_text() == g, "in %s the line names it and a house of it" % t["name"], [g, v.hud.goal_text()])
		_gate("GL3", v.hud.goal_point.is_equal_approx(at), "and the compass points at that house", [v.hud.goal_point, at])
		var home_is := (t["centre"] as Vector2) * 0.72
		await _stand(v, D, home_is)
		g = fh.goal()
		var named := rows.filter(func(r: Dictionary) -> bool: return g.contains(String(r["town"]["name"])))
		var there: Dictionary = FreeGoal.read(v)
		var closer: bool = not named.is_empty() and (named[0]["town"]["centre"] as Vector2).distance_to(home_is) < home_is.length()
		var way := FreeGoal.way_words(home_is, named[0]["town"]["centre"]) if closer else ""
		_gate("GL4", closer and g.contains(way) and String(there["words"]) == g, "on the road to %s: who wants somebody, and the way" % t["name"], g)
	await _stand(v, D, rows[0]["town"]["centre"])
	FreeGoal.fault = "nowhere"
	_gate("GL5", not fh.goal().contains(String(rows[0]["town"]["name"])), "planted: a line that knows only home is found out", fh.goal())
	FreeGoal.fault = ""
	await _stand(v, D, Vector2(8, 12))
	_gate("GL6", fh.goal() == free and v.hud.goal_text() == free, "home again: home's line", v.hud.goal_text())
	print("free_goal: %d checks, %d failed" % [checks, fails])
	D.finish()
	quit(fails)
