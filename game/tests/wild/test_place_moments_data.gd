extends SceneTree
## Cloud Y (docs/cloud/y/MOMENTS.md): the files of the places' moments, without a world.
##   PD1  every kind named has a body, a script that loads and a file; every file beside them is named
##   PD2  three tales, and no two of them end in the same words
##   PD3  every end of every tale has its title, its words, what becomes of the place and what the town says (a quiet end, without a title, only
##        the third); no word is left with a brace nobody fills
##   PD4  what is won is a thing the game knows, a blessing it has; what is lost is little
##   PD5  every word a script says is in the file, for every tale; every cue it plays is in the bank
##   PD6  the first place of a kind tells the first tale, the second the second, the fourth the first again
##   PD7  the card: before what people say, after what became of it; the town's words are the tale's
##   PD9  at the thing itself the key is the moment's
##   PD8  planted: a file with a word taken out, an end without its town, a thing nobody knows and two equal tales is caught at each

var checks := 0
var fails := 0


func _init() -> void:
	call_deferred(&"_run")


func _gate(id: String, ok: bool, what: String, more := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("  [%s] %s %s%s" % ["PASS" if ok else "FAIL", id, what, " | " + more if more != "" else ""])


func _run() -> void:
	var kinds := PlaceMoments.kinds()
	var wild: Dictionary = DataRoot.load_json("surfacing/wild_places.json")
	var cues := _cues()
	var missing: Array[String] = []
	for k in kinds:
		var g := PlaceMoments.script_of(k)
		if not PoiBody.has_body(k) or g == null or not g.can_instantiate() or PlaceMoments.doc_of(k).is_empty():
			missing.append(k)
		var how := load("res://tests/wild/moments/%s.gd" % k) as GDScript      # the journey's walkthrough: a slip in it is told here, not after five minutes
		if how == null or not how.can_instantiate() or PlaceMoments.end_no(PlaceMoments.doc_of(k), String(how.get_script_constant_map().get("END", ""))) == 0:
			missing.append(k + "'s walkthrough")
	for f in DirAccess.get_files_at(DataRoot.dir().path_join("surfacing/moments")):
		if f.ends_with(".json") and not f.begins_with("_") and not f.trim_suffix(".json") in kinds:
			missing.append(f + " is not named")
	_gate("PD1", not kinds.is_empty() and missing.is_empty(), "each kind has its body, its script, its file and a walkthrough", "%d kinds; %s" % [kinds.size(), missing])
	for k in kinds:
		var d := PlaceMoments.doc_of(k)
		var src := FileAccess.get_file_as_string("res://world/wild/moments/kinds/%s.gd" % k)
		var wrong := faults(d, src, wild, cues)
		_gate("PD2-5 " + k, wrong.is_empty(), "its tales, ends, things, words and sounds", str(wrong))
	var plan: Array = []
	var places := {}
	var got: Array[int] = []
	for i in 4:
		plan.append({"id": "t%d" % i, "poi": "tor"})
	plan.append({"id": "other", "poi": "windmill"})
	places["other"] = {PlaceMoments.TALE: 0}
	for i: int in [2, 0, 3, 1]:
		var n := PlaceMoments.next_tale(places, plan, "tor")
		places["t%d" % i] = {PlaceMoments.TALE: n}
		got.append(posmod(n, 3))
	_gate("PD6", str(got) == "[0, 1, 2, 0]", "the tales come round in the order he comes to them", str(got))
	var card_ok := true
	for k in kinds:
		var d := PlaceMoments.doc_of(k)
		for t in 3:
			var open := PlaceMoments.card_line(k, {PlaceMoments.TALE: t})
			card_ok = card_ok and open != ""
			for n in range(1, (d["ends"] as Array).size() + 1):
				var r := PlaceMoments.end_of(d, n, t)
				card_ok = card_ok and PlaceMoments.card_line(k, {PlaceMoments.TALE: t, PlaceMoments.ENDED: n}) == String(r["after"]) and String(r["after"]) != open
				if r.has("heard"):
					card_ok = card_ok and String(PlaceMoments.word_row(k, "%s%s-%d" % [PlaceMoments.TOLD, r["id"], t])["heard"]) == String(r["heard"])
	var without := ""                                # some kind that has none (which it is changes as they are built)
	for k: String in (wild["places"] as Dictionary):
		if not k in kinds:
			without = k
			break
	_gate("PD7", card_ok and PlaceMoments.word_row("tor", "help").is_empty() and without != "" and PlaceMoments.card_line(without, {}) == "", "the card and the town say what is so; a kind without a moment says nothing", without)
	# The key at a thing: against a rabbit half a step off, and a person he looks in the face.
	var thing := {"id": "m", "pos": Vector3(0.5, 0, 0), "reach": 1.7, "fixed": true, "bias_deg": ValleyPlaces.MOMENT_DEG}
	var rabbit := {"id": "r", "pos": Vector3(0.0, 0, 2.6), "reach": 6.0, "fixed": true}
	var man := {"id": "p", "pos": Vector3(0.0, 0, 1.5), "reach": 2.5, "fixed": false}
	var at0 := Vector3.ZERO
	var fwd := Vector3(0.45, 0, 1).normalized()
	var weak := thing.merged({"bias_deg": -25.0}, true)
	_gate("PD9", InteractPick.choose([thing, rabbit], at0, fwd)["id"] == "m" and InteractPick.choose([thing, man], at0, Vector3(0, 0, 1))["id"] == "p" and InteractPick.choose([weak, rabbit], at0, fwd)["id"] == "r",
		"at the thing the key is the moment's, before a rabbit and not before a man he looks at; planted: with the bias it had the rabbit wins")
	_planted(wild, cues)
	print("test_place_moments_data: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


static func _cues() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at("res://audio"):
		if f.ends_with(".json"):
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://audio/" + f))
			for s: Dictionary in (v as Dictionary).get("sounds", []):
				out[String(s["name"])] = true
	return out


## The end and all its tales' versions of it.
static func faults(d: Dictionary, src: String, wild: Dictionary, cues: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var tales: Array = d.get("tales", [])
	if tales.size() < 3:
		out.append("only %d tales" % tales.size())
	var told := {}
	for t in tales.size():
		var own := ""
		for n in range(1, (d["ends"] as Array).size() + 1):
			var r := PlaceMoments.end_of(d, n, t)
			var id := String(r["id"])
			own += String(r.get("text", ""))
			var need: Array = ["title", "text", "after", "heard"] if String(r.get("title", "")) != "" else ["after"]
			for f: String in need:
				if String(r.get(f, "")).strip_edges() == "":
					out.append("tale %d, end %s: no %s" % [t, id, f])
			var w: Dictionary = r.get("win", {})
			if String(w.get("item", "")) != "" and not (wild["items"] as Dictionary).has(String(w["item"])):
				out.append("tale %d, end %s: nobody knows a %s" % [t, id, w["item"]])
			if String(w.get("boon", "")) != "" and not (wild["boons"] as Dictionary).has(String(w["boon"])):
				out.append("tale %d, end %s: no blessing %s" % [t, id, w["boon"]])
			if float(w.get("hurt", 0.0)) > 0.25 or int(w.get("cost_cp", 0)) > 20:
				out.append("tale %d, end %s: costs too much" % [t, id])
		if told.has(own):
			out.append("tales %d and %d end in the same words" % [told[own], t])
		told[own] = t
		var words := (d.get("words", {}) as Dictionary).merged((tales[t] as Dictionary).get("words", {}), true)
		for k: String in said_by(src):
			if not words.has(k):
				out.append("tale %d: no word %s" % [t, k])
	var re := RegEx.create_from_string("sound\\(\"([a-z_0-9]+)\"")
	for m in re.search_all(src):
		if not cues.has(m.get_string(1)):
			out.append("no sound " + m.get_string(1))
	for k: String in d.get("cues", {}):
		if not cues.has(String(d["cues"][k])):
			out.append("no sound %s (%s)" % [d["cues"][k], k])
	for m in RegEx.create_from_string("\\bcue\\(\"([a-z_0-9]+)\"").search_all(src):
		if not (d.get("cues", {}) as Dictionary).has(m.get_string(1)):
			out.append("its file names no sound for " + m.get_string(1))
	return out


## The words a script asks for by name: word("x"), say("x"), and both halves of say("x" if .. else "y").
static func said_by(src: String) -> Array[String]:
	var out: Array[String] = []
	for m in RegEx.create_from_string("\\b(?:say|word)\\(\"").search_all(src):      # (several of them may stand on one line)
		var arg := src.substr(m.get_end() - 1, 120).get_slice("\n", 0)
		var first := RegEx.create_from_string("^\"([a-z_0-9]+)\"( \\+)?").search(arg)
		if first == null or first.get_string(2) != "":
			continue                                       # made up from two pieces: the kind's own test asks for it
		out.append(first.get_string(1))
		var other := RegEx.create_from_string("^\"[a-z_0-9]+\" if [^\"]* else \"([a-z_0-9]+)\"").search(arg)
		if other != null:
			out.append(other.get_string(1))
	return out


func _planted(wild: Dictionary, cues: Dictionary) -> void:
	var src := FileAccess.get_file_as_string("res://world/wild/moments/kinds/tor.gd")
	var whole := faults(PlaceMoments.doc_of("tor"), src, wild, cues).size()
	var caught: Array[bool] = []
	var a := PlaceMoments.doc_of("tor").duplicate(true)
	(a["words"] as Dictionary).erase("push_on")
	caught.append(faults(a, src, wild, cues).size() > whole)
	a = PlaceMoments.doc_of("tor").duplicate(true)
	(a["ends"][0] as Dictionary).erase("heard")
	caught.append(faults(a, src, wild, cues).size() > whole)
	a = PlaceMoments.doc_of("tor").duplicate(true)
	a["ends"][0]["win"]["item"] = "a_thing_nobody_knows"
	caught.append(faults(a, src, wild, cues).size() > whole)
	a = PlaceMoments.doc_of("tor").duplicate(true)
	a["tales"][1] = {}
	caught.append(faults(a, src, wild, cues).size() > whole)
	caught.append(faults(PlaceMoments.doc_of("tor"), src + "\nsound(\"no_such_cue\")", wild, cues).size() > whole)
	a = PlaceMoments.doc_of("oracle_cave").duplicate(true)
	a["cues"]["found"] = "no_such_cue"
	caught.append(faults(a, "", wild, cues).size() == 1)
	_gate("PD8", not false in caught, "planted: a missing word, a silent town, an unknown thing, two equal tales, an unknown sound are caught", str(caught))
