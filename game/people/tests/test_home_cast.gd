extends SceneTree
## Who holds the home town's posts (HomeCast). HC1 the preset way keeps the hand-written people to the letter; HC2 every other
## way, time and world has its own; HC3 no name of the preset's in any of the six worlds, all told apart, kin of one name; HC4 the
## same on every run; HC5 store and residents carry them, with faces of their own; HC6 a save without the record is the preset's.
## HC9 two towns of one seed differ, and the figures of the tales are this town's too.
## Planted: one post keeps its hand-written holder (HC3 red).

const ValleyNames := preload("res://people/valley_names.gd")
const CULTURES := ["hearthfolk", "fjordfolk", "fenfolk", "hedgefolk", "imperial", "steppe_riders", "forgefolk", "clanfolk", "wellfolk", "goblin_warren", "canopy_kin"]

var _fails := 0
var _n := 0


func _check(ok: bool, what: String, got: Variant = "") -> void:
	_n += 1
	if not ok:
		_fails += 1
	print("  [%s] %s%s" % ["ok" if ok else "FAIL", what, "" if ok else " -- " + str(got).left(600)])


func _initialize() -> void:
	HomeCast.new_journeys = true
	var bare := _store_sum()
	_ways()
	_names()
	HomeCast.planted_keeps = "orin_forge"
	var bad := HomeCast.draw(7, "hearthfolk", "Hallow")
	_check(not (bad["people"] as Dictionary).has("orin_forge"), "planted: a post left to its hand-written holder is found by the row of HC3")
	HomeCast.planted_keeps = ""
	_tables()
	_words()
	_others()
	HomeCast.play({})
	_check(HomeCast.told("Ask Marta at the Flagon.") == "Ask Marta at the Flagon.", "HC6 and every sentence stays as it was written")
	_check(_store_sum() == bare, "HC6 without the record the store is the hand-written one to the letter")
	HomeCast.new_journeys = false
	print("TEST home_cast %s (%d of %d)" % ["PASS" if _fails == 0 else "FAIL", _n - _fails, _n])
	quit(0 if _fails == 0 else 1)


func _store_sum() -> String:
	var st: Object = ValleyPeople.build(991, 500000)
	ValleyPeople.add_house(st, AiData.load_doc("flagon_house"))
	return (st.call(&"snapshot") as PackedByteArray).hex_encode().sha256_text()


func _ways() -> void:
	var P := HomeCast.DEFAULT_PRESET
	_check(HomeCast.preset_way({}, P, {}) and HomeCast.preset_way({"experience": {"id": "guided", "road": "guided"}}, P, {"player.needs": "off"}),
		"HC1 the guided beginning, and none chosen, are the preset's")
	var others := [
		[{"experience": {"id": "sandbox"}}, P, {}], [{"experience": {"id": "guided"}, "adopt_person": 12}, P, {}],
		[{"background": {"takeover": true}}, P, {}], [{}, "dark_age", {}], [{}, P, {"history.epoch_years": 20}], [{}, P, {"start.place": "north_ford"}]]
	for o: Array in others:
		_check(not HomeCast.preset_way(o[0], o[1], o[2]), "HC2 %s is cast anew" % str(o).left(70))
	var j := {}
	HomeCast.begin(j, {}, P, {}, 7, "hearthfolk", "Belorgard")
	_check(j.is_empty() and not HomeCast.on(), "HC1 nothing is written in the preset's journey", j)
	HomeCast.begin(j, {"experience": {"id": "sandbox"}}, P, {}, 7, "hearthfolk", "Belorgard")
	_check(j.has(HomeCast.KEY) and HomeCast.on(), "HC2 the other journey keeps its cast")
	HomeCast.new_journeys = false
	var k := {}
	HomeCast.begin(k, {"experience": {"id": "sandbox"}}, P, {}, 7, "hearthfolk", "Belorgard")
	_check(k.is_empty(), "the switch off: nobody is cast", k)
	HomeCast.new_journeys = true


func _names() -> void:
	var hand := {}
	for p: String in ValleyNames.canon()["people"]:
		for w: String in p.split(" "):
			if not w in (ValleyNames.canon()["titles"] as Array) and not w in ["of", "the", "Belorgard", "Crag", "Oakhaven", "Cutpurse", "Hound", "Jack"]:
				hand[w] = true
	var keys := (HomeCast.cfg()["offices"] as Dictionary).size() + (HomeCast.cfg()["others"]["people"] as Array).size()
	for c: String in CULTURES:
		for seed: int in [1, 7, 4242]:
			var r := HomeCast.draw(seed, c, "Hallow")
			var people: Dictionary = r["people"]
			var wrong: Array = []
			var firsts := {}
			for key: String in people:
				var h: Dictionary = people[key]
				firsts[h["first"]] = true
				for w: String in String(h["name"]).split(" "):
					if hand.has(w) or w.contains("~") or w == "":
						wrong.append([key, h["name"]])
				if String(h["speaker"]).strip_edges() != String(h["speaker"]) or String(h["family"]) == "":
					wrong.append([key, h])
			_check(wrong.is_empty() and people.size() == keys and firsts.size() == keys, "HC3 %s %d: %d people, no name of the preset's, no two alike" % [c, seed, people.size()], [wrong, firsts.size()])
			var kin: Array = (r["ties"] as Array).filter(func(t: Array) -> bool: return "kin" in t[4])
			var one_name := true
			for k: Array in kin:
				one_name = one_name and people[k[0]]["family"] == people[k[1]]["family"] and String(people[k[0]]["speaker"]).ends_with(String(people[k[0]]["family"]))
			_check(kin.size() == 4 and one_name, "HC3 %s %d: kin bear one name" % [c, seed], kin)
			if seed == 7:
				print("    ", people.values().map(func(h: Dictionary) -> String: return h["name"]))
			_check(JSON.stringify(HomeCast.draw(seed, c, "Hallow")) == JSON.stringify(r), "HC4 %s %d: the same again" % [c, seed])


## HC9 two towns of one seed are not the same people; nobody is called Humwald Humwalds; the figures every world shares are of this one.
func _others() -> void:
	var a := HomeCast.draw(11, "fenfolk", "Pellaemund")
	var b := HomeCast.draw(11, "fenfolk", "Belomund")
	var same := (a["people"] as Dictionary).keys().filter(func(k: String) -> bool: return a["people"][k]["first"] == b["people"][k]["first"])
	_check(same.size() <= 8 and a["inn"] != "" and JSON.stringify(a["ties"]) != JSON.stringify(b["ties"]), "HC9 two towns of one seed: %d of %d bear the same given name" % [same.size(), (a["people"] as Dictionary).size()], same)
	var twice: Array = []
	for r: Dictionary in [a, b]:
		for p: Dictionary in (r["people"] as Dictionary).values():
			if String(p["first"]).left(4) == String(p["family"]).left(4):
				twice.append(p["name"])
	_check(twice.size() <= 2, "HC9 a family's name does not say the given one again", twice)      # (kin take the head's)
	var was: Dictionary = HomeCast._now
	HomeCast.play({HomeCast.KEY: a})
	var got: Array = ["Old Fennick", "Ede Vorrel", "Rowan of the Deep Wood", "Captain Ysolde Marr", "Rook", "The Widow Crane"].map(func(w: String) -> String: return HomeCast.figure_name(w))
	print("    ", got)
	_check(String(got[0]).begins_with("Old ") and got[0] != "Old Fennick" and String(got[2]).ends_with(" of the Deep Wood") and String(got[3]).begins_with("Captain ") and got[5] == "The Widow Crane"
		and not String(got[4]).contains(" "), "HC9 a figure of a tale is of this town's people", got)
	_check(HomeCast.told("THE SUNKEN FLAGON") == "THE " + String(a["inn"]).to_upper(), "HC9 so is the sign", HomeCast.told("THE SUNKEN FLAGON"))
	HomeCast.play({})
	_check(HomeCast.figure_name("Old Fennick") == "Old Fennick", "HC9 and in the preset's town he is who he was")
	HomeCast.play({HomeCast.KEY: was})


## HC7 what is written of the preset's people is said of this journey's: by full name, title and first name, and never in part.
func _words() -> void:
	var smith := HomeCast.of_office("smith")
	var knight := HomeCast.of_office("knight")
	var inn := String(HomeCast._now["inn"])
	var got := HomeCast.told("Mastersmith Orin Hartley told Orin's boy. Ser Aldric heard it, and Ser Aldric of Belorgard laughed at the Sunken Flagon.")
	var want := "%s told %s's boy. %s heard it, and %s laughed at the %s." % [smith["name"], smith["first"], knight["speaker"], knight["name"], inn]
	_check(got == want, "HC7 a sentence with four names", [got, want])
	_check(HomeCast.told("Old Wendel, Captain Reed and Matron Edyth cross the marsh. Reed beds and Marsh lights.").ends_with("cross the marsh. Reed beds and Marsh lights."),
		"HC7 a name that is a word besides is left alone", HomeCast.told("Old Wendel, Captain Reed and Matron Edyth cross the marsh. Reed beds and Marsh lights."))
	var ids: Array = (DataRoot.load_json(ValleyErrands.REL)["errands"] as Array).map(func(e: Dictionary) -> String: return e["id"])
	var mine := ids.filter(func(i: String) -> bool: return HomeCast.plays(i))
	_check(mine.size() == int(HomeCast.cfg()["errands"]["of_ten"]), "HC8 half of the written errands are this world's", mine)
	var left: Array = []
	var re := RegEx.new()
	re.compile("\\b(Marta|Quillfeather|Orin|Hartley|Maelis|Vela|Dain|Tessa|Wendel|Harl|Odile|Aldric|Torwald|Garren|Lyra|Edyth|Maud|Gorm|Ketil|Sabe|Brannoc|Mags|Tobble|Flagon)\\b")
	for doc: Array in [["matters", TownMatters.data()], ["giver_work", ValleyErrands.giver_doc()], ["mounts", AiData.load_doc("mounts")], ["orientation", OrientationLine.data()], ["stories", StoryEngine.words()], ["lines", StoryEngine.lines()]]:
		_scan(String(doc[0]), doc[1], re, left)
	_check(left.is_empty(), "HC7 no table still names one of them", [left.size(), left.slice(0, 12)])
	var start := load("res://scenes/valley/journey_start.gd") as Script
	var pasts: Array = ["sellsword", "pilgrim", "hedge_witch", "smuggler"].map(func(p: String) -> Dictionary: return start.call(&"own_town_tie", p, "Ivo"))
	_scan("his past", pasts, re, left)
	_check(left.is_empty() and pasts.any(func(d: Dictionary) -> bool: return not d.is_empty()), "HC7 nor his own past", left)
	left = []
	var strings := UiPanelModel.shared_strings()
	for k: String in strings.all_keys():           # (no word to set in, or some: both ways through the table)
		_scan(k, strings.tr_marked(k), re, left)
	_check(left.is_empty(), "HC7 nor a word of the screens, %d looked at" % strings.key_count(), [left.size(), left.slice(0, 30)])


func _scan(at: String, v: Variant, re: RegEx, out: Array) -> void:
	if v is String and re.search(v) != null:
		out.append([at, (v as String).left(80)])
	elif v is Array:
		for x: Variant in v:
			_scan(at, x, re, out)
	elif v is Dictionary:
		for k: Variant in v:
			if not String(k) in ["doc", "_doc"]:
				_scan(at + "." + String(k), (v as Dictionary)[k], re, out)


func _tables() -> void:
	var j := {HomeCast.KEY: HomeCast.draw(7, "fjordfolk", "Hallow")}
	# As a save keeps it: numbers come back from JSON as floats.
	HomeCast.play(JSON.parse_string(JSON.stringify(j)))
	var st: Object = ValleyPeople.build(991, 500000)
	ValleyPeople.add_house(st, AiData.load_doc("flagon_house"))
	var table := ResidentScheduleTable.new(7, true)
	table.add_rows(AiData.load_doc("flagon_house")["residents"])
	_check(HomeCast.recast(table) == table.people.size(), "HC5 every resident is cast", table.people.size())
	var wrong: Array = []
	for p: Dictionary in table.people:
		var key := String(p["key"])
		var h := HomeCast.holder(key)
		if p["name"] != h["name"] or p["speaker"] != h["speaker"] or p["look"]["sex"] != h["sex"]:
			wrong.append(p)
		var id := int(st.call(&"person_by_key", StringName(key)))
		if id != 0 and String(st.call(&"first_name", id)) != String(h["first"]):
			wrong.append([key, st.call(&"first_name", id)])
		if ValleyResidents.look_of(p, 7, &"fjordfolk")["named"] != "":
			wrong.append([key, "the preset's face"])
	_check(wrong.is_empty(), "HC5 store, residents and faces are of this cast", wrong)
	_check(ValleyResidents.look_person("ser_aldric", 7, &"fjordfolk")["named"] == "", "HC5 the swordsman at his drill too")
	for kind: String in ["m", "f", "family"]:
		_check(HomeCast.name_pool(kind).size() >= 12, "HC5 who comes after them has a name of this people (%s)" % kind, HomeCast.name_pool(kind))
	var tied := 0
	for t: Array in HomeCast._now["ties"]:
		var a := int(st.call(&"person_by_key", StringName(String(t[0]))))
		var b := int(st.call(&"person_by_key", StringName(String(t[1]))))
		if a != 0 and b != 0 and not (st.call(&"rel", a, b) as Dictionary).is_empty():
			tied += 1
	var why := {}
	for t: Array in HomeCast._now["ties"]:
		why[HomeCast.reason(String(t[0]), String(t[1]))] = true
	_check(why.size() * 2 == (HomeCast._now["ties"] as Array).size() and not why.has("") and not str(why.keys()).contains("{"), "HC5 every tie has a reason of its own", why.keys())
	_check(tied == (HomeCast._now["ties"] as Array).size(), "HC5 all ties are in the store", [tied, HomeCast._now["ties"]])
