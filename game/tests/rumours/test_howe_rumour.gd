extends SceneTree
## What an innkeeper says of the composed barrow (SiteMade; topics.made in surfacing/rumours.json).
##   HR1 whoever asks is told of it before anything else, on any day and in any world, and truly
##   HR2 once told, or once it is quiet, the talk goes on as it did; beyond her reach she does not know of it
##   HR3 other tellers draw as ever: some speak of it, not all and not always first
##   HR4 every idea that stands in a journey has a topic with words, and a name
##   HR5 a way in that nobody marks (SiteFoundWay) is talked of: each kind has its words, somebody tells it, and the place is named
##   P   planted: a teller who does not know what comes first tells of other things too
## godot --headless --path game --script res://tests/rumours/test_howe_rumour.gd

const SiteMade := preload("res://world/dungeons/site/site_made.gd")

var _bad := 0
var _good := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ("" if c else " -- " + more))
	_good += int(c)
	_bad += int(not c)


func _subs(level := 2, far := 900.0) -> Array:
	var out: Array = []
	for i in 12:
		out.append({"id": "s%d" % i, "topic": ["haunt", "bandits", "wonder"][i % 3], "level": 2, "name": "place %d" % i, "pos": Vector3(40.0 + i * 9.0, 0.0, 0.0), "source": "place"})
	out.append({"id": "made:site_7", "topic": "howe", "level": level, "name": "the Lamplit Howe", "pos": Vector3(0.0, 0.0, -far), "source": "made", "first": true})
	return out


## Of 40 worlds and days, how often `kind` speaks of it, and how often truly.
func _count(mill: RumourMill, kind: String, subs: Array, known := {}) -> Vector2i:
	var n := Vector2i.ZERO
	for i in 40:
		var c := mill.compose(100 + i, {"kind": kind, "id": kind + str(i % 5), "pos": Vector3.ZERO, "country": true}, subs, known, i % 7, 0)
		if not c.is_empty() and String((c["subject"] as Dictionary)["id"]) == "made:site_7":
			n += Vector2i(1, int(c["intended"] == "true" and String(c["line"]).contains("the Lamplit Howe")))
	return n


func _run() -> void:
	var mill := RumourMill.new()
	var c := _count(mill, "innkeeper", _subs())
	_ok(c == Vector2i(40, 40), "HR1 told first and truly, 40 of 40", str(c))
	var said := mill.compose(11, {"kind": "innkeeper", "id": "marta_quillfeather", "pos": Vector3.ZERO, "country": true}, _subs(), {}, 0, 0)
	print("       \"%s\"  mark: \"%s\"" % [said["line"], said["mark"]])
	var again := _count(mill, "innkeeper", _subs(), {"made:site_7": "r1"})
	var quiet := _count(mill, "innkeeper", _subs(0))
	var far := _count(mill, "innkeeper", _subs(2, 1500.0))
	_ok(again.x + quiet.x + far.x == 0, "HR2 not told twice, not when it is quiet, not from beyond her reach", str([again, quiet, far]))
	var others := _count(mill, "townsfolk", _subs(2, 200.0))
	_ok(others.x > 0 and others.x < 30, "HR3 the townsfolk speak of it among other things (%d of 40)" % others.x)
	var mt: Dictionary = (mill.data["topics"] as Dictionary)["made"]
	var words: Dictionary = SiteComposer.data().get("words", {})
	var gaps: Array = []
	for idea: String in SiteMade.IDEAS:
		var t := String((mt["ideas"] as Dictionary).get(idea, ""))
		if not (mill.data["claims"] as Dictionary).has(t) or String((words.get(idea, {}) as Dictionary).get("name", "")) == "":
			gaps.append(idea)
	_ok(gaps.is_empty() and SiteMade.IDEAS.has(String(mt["first"])), "HR4 each has a topic with words, and a name", str(gaps))
	var silent: Array = []
	for kind: String in SiteFoundWay.KINDS:
		var subs := _subs(2, 200.0).slice(0, 12)
		subs.append({"id": "made:site_7", "topic": "found_" + kind, "level": 2, "name": "the Lamplit Howe", "pos": Vector3(0.0, 0.0, -200.0), "source": "found"})
		var told := _count(mill, "hunter", subs)
		if told.y < 3 or told.x > 35:
			silent.append([kind, told])
	_ok(silent.is_empty(), "HR5 a hunter tells of a fallen roof, a dry well and a cave in the shore, now and then", str(silent))
	((mill.data["tellers"] as Dictionary)["innkeeper"] as Dictionary).erase("knows_first")
	var p := _count(mill, "innkeeper", _subs())
	_ok(p.x < 40, "P planted: without it she tells of other things too (%d of 40)" % p.x)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)
