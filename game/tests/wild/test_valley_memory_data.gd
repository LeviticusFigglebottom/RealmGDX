extends SceneTree
## Cloud Y, orders A96 and G143: the picture stone and the dark place (game/world/wild/memory, data/surfacing/dark_places.json,
## game/world/wild/places/scenic_forms_dark.gd). Headless, no valley, about a minute.
##   VM1  the data holds: every event's line is read, every picture's marks and every form exist, the people are the town's own, goods and boons
##        are known (planted: a picture with a mark nobody drew, a person who does not live here)
##   VM2  no two events make the same picture (planted: the same one twice is caught)
##   VM3  the parts of one event make its picture: other arms, another season, more dead, another year (planted: nothing changed)
##   VM4  two worlds, two stones, two causes, each event in the Chronicle book by its year, however old (planted: a book that is not told)
##   VM5  a war that ends takes its field with it, another cause takes the place; an old war leaves none (planted: the peace unread)
##   VM6  every word of every stage reads as a sentence, for each kind of event (planted: a brace)
##   VM7  the forms: finite, within the budget, their spot free to stand on, and changed by what is done there (planted: the same stage)
##   VM8  the planner gives both level ground near a road, apart from the rest; they move no native, and a new battle does not move them
##   VM9  four workers shaping at once give what the main thread gives
##
## Run: godot --headless --path game --script res://tests/wild/test_valley_memory_data.gd

const Dark := preload("res://world/wild/places/scenic_forms_dark.gd")
const PC := preload("res://tests/wild/test_wild_places_change.gd")
const WD := preload("res://tests/wild/test_wild_places_data.gd")
const SF := preload("res://tests/wild/test_wild_scenic_forms.gd")
const NX := 72
const NY := 54
const FRAME := Vector4(-1.0, 0.0, 1.0, 1.5)
## One line of each kind of event, as chronicle/theme/theme.cpp writes them.
const LINES := {1: "FOUNDED   the Empire of Ald is founded at Berrow under Yvain of Keld", 2: "DEATH     Yvain of Keld (ruler) dies aged 66 at Berrow", 3: "CROWN     Maud of Orr succeeds Yvain of Keld in the Empire of Ald (elected)",
	4: "WAR       the Empire of Ald declares war on the Kingdom of Orr", 5: "PEACE     the Empire of Ald and the Kingdom of Orr make peace", 6: "BATTLE    the Empire of Ald defeats the Kingdom of Orr (38 fall)",
	7: "CAPTURE   the Empire of Ald takes Berrow (pop 119) from the Kingdom of Orr", 8: "ANNEX     the Empire of Ald absorbs the Kingdom of Orr peacefully", 12: "GALLOWS   Odo of Keld is hanged at Berrow by order of Maud of Orr",
	13: "EXILE     Odo of Keld is exiled", 14: "MUTINY    Odo of Keld rises against the Empire of Ald: 3 settlements break away as the Kingdom of Orr", 16: "FALL      the Kingdom of Orr is no more (taken by the Empire of Ald)",
	17: "FAMINE    hunger in Berrow (after the drought/plague)", 19: "PLAGUE    pestilence in the province of Torrow", 21: "ORE       a rich lode is struck at Berrow", 36: "FIRE OUT  the fire in Berrow is out: 3% burned, 17 homes lost",
	37: "BURNED    the great fire of Berrow: 41 homes in ashes", 38: "REBUILT   Berrow rises again from the ashes", 39: "RAID      a caravan of Berrow is plundered by brigands on the road near Orrow", 42: "PACT      the Empire of Ald and the Kingdom of Orr are bound by marriage",
	43: "SACK      the Empire of Ald puts Berrow to the torch", 45: "CHARTER   Maud of Orr founds the Colony of Ald at Berrow (4 holds)", 53: "CLEARED   the threat to Berrow is ended", 55: "THREAT    raiders strike Berrow (strike 2)"}

var checks := 0
var fails := 0


## A Chronicle with the lines it is given: the same shape as the compiled one's rows.
class Told extends RefCounted:
	var list: Array = []
	const HOME := (3 << 56) | 1
	const ALD := (5 << 56) | 1
	const ORR := (5 << 56) | 2
	func add(kind: int, day: int, realms: Array, place := HOME) -> int:
		var actors: Array = []
		for q: int in realms:
			actors.append({"id": q, "role": 0, "type": 5})
		list.append({"index": list.size(), "id": 900 + list.size(), "tick": day * 1440, "kind": kind, "text": LINES[kind], "importance": 0.5, "place": place, "home": HOME, "secret": false,
			"actors": actors, "realms": PackedInt64Array(realms)})
		return list.size() - 1
	func event_count() -> int:
		return list.size()
	func events_since(from: int, _least: float, _major: bool) -> Array:
		return list.slice(from)
	func get_settlements() -> Array:
		return [{"id": HOME, "name": "Berrow", "x": 100, "z": 100, "owner": ALD, "province": 7}]
	func get_realms() -> Array:
		return [{"id": ALD, "name": "the Empire of Ald", "capital": 0}, {"id": ORR, "name": "the Kingdom of Orr", "capital": 0}]
	func get_seed() -> int:
		return 3


func _initialize() -> void:
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


## What is wrong with the data ([] nothing).
static func faults(d: Dictionary, wp: WildPlaces, cast: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var scenes: Dictionary = d["stone"]["scenes"]
	var rel: Dictionary = d["relief"]
	for k: String in d["events"]:
		if not k.is_valid_int():
			continue
		var e: Dictionary = d["events"][k]
		var raw := RegEx.create_from_string("^[A-Z]{3,}(?: [A-Z]{3,})?\\s+(?=\\S)").sub(String(LINES.get(int(k), "")), "")
		if RegEx.create_from_string(String(e["read"])).search(raw) == null:
			out.append("event %s does not read its line" % k)
		if String(e.get("scene", "")) != "" and not scenes.has(String(e["scene"])):
			out.append("event %s: no picture '%s'" % [k, String(e["scene"])])
		if e.has("dark") and not ((d["kinds"] as Dictionary).get(String(e["dark"]["form"]), {}) as Dictionary).get("cause", {}).has(k):
			out.append("event %s: its place does not say why it is there" % k)
	for s: String in scenes:
		if not (rel["scenes"] as Dictionary).has(s) or String(scenes[s]["look"]) == "":
			out.append("picture %s is not drawn or not told" % s)
		if not ((rel["scenes"] as Dictionary).get(s, []) as Array).any(func(q: Dictionary) -> bool: return int(q.get("name", 0)) == 1):
			out.append("picture %s: nothing on it bears a name to strike out" % s)
		for q: Dictionary in (rel["scenes"] as Dictionary).get(s, []):
			if String(q["m"]) != "@sky" and not (rel["motifs"] as Dictionary).has(String(q["m"])):
				out.append("picture %s: no mark '%s'" % [s, String(q["m"])])
	for ch: String in HeraldryGenerator.ALL_CHARGES:
		if not (rel["arms"] as Dictionary).has(ch) or not (d["stone"]["arms"] as Dictionary).has(ch):
			out.append("no arms '%s'" % ch)
	for k: String in d["kinds"]:
		var w: Dictionary = d["kinds"][k]
		if not Dark.DARK.has(String(w["form"])):
			out.append("%s: no form" % k)
		if not cast.has(String(w["person"][0])) or String(cast.get(String(w["person"][0]), "")) != String(w["person"][1]):
			out.append("%s: nobody called %s lives in town" % [k, String(w["person"][1])])
		for stage in 3:
			var acts: Array = (w["acts"] as Dictionary).get(str(stage), [])
			if acts.size() < 3 or acts.size() > 5 or String((w["line"] as Dictionary).get(str(stage), "")) == "":
				out.append("%s/%d: %d acts" % [k, stage, acts.size()])
			out.append_array(_act_faults(acts, w, wp, "%s/%d" % [k, stage]))
		for how in range(1, 6):
			if (w["talk"] as Dictionary).get(str(how), []).is_empty():
				out.append("%s: nothing said of end %d" % [k, how])
	out.append_array(_act_faults(d["stone"]["acts"], d["stone"], wp, "stone"))
	return out


static func _act_faults(acts: Array, w: Dictionary, wp: WildPlaces, tag: String) -> Array[String]:
	var out: Array[String] = []
	for a: Dictionary in acts:
		if a.has("item") and not (wp.data["items"] as Dictionary).has(String(a["item"])):
			out.append("%s: no such goods '%s'" % [tag, String(a["item"])])
		if a.has("boon") and not (wp.data["boons"] as Dictionary).has(String(a["boon"][0])):
			out.append("%s: no such boon '%s'" % [tag, String(a["boon"][0])])
		if a.has("rumour") and not (w["rumour"] as Dictionary).has(String(a["rumour"])):
			out.append("%s: no rumour '%s'" % [tag, String(a["rumour"])])
	return out


static func _cut(scene: String, arms: Array, season := "summer", many := 1) -> PackedFloat32Array:
	return Dark.carve(Dark.marks_of(ValleyMemory.doc()["relief"], {"scene": scene, "arms": arms, "season": season, "many": many}), NX, NY, FRAME)


## The share of two pictures that differs by a good part of a figure's depth.
static func _apart(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var n := 0
	for i in a.size():
		n += 1 if absf(a[i] - b[i]) > 0.3 else 0
	return float(n) / float(a.size())


static func _ev(kind: int, year := 2) -> Dictionary:
	var t := Told.new()
	t.add(kind, year * 360 + 9, [Told.ALD, Told.ORR])
	return ValleyMemory.keep(t, ValleyMemory.events(t, Told.HOME, 3)[0], Told.HOME, 3)


func _run() -> void:
	var wp := WildPlaces.new()
	var d := ValleyMemory.doc()
	var cast := {}
	for r: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://people/data/valley_cast.json")) as Dictionary)["people"]:
		cast[String(r["key"])] = String(r["name"])
	var f1 := faults(d, wp, cast)
	var bad := d.duplicate(true)
	bad["relief"]["scenes"]["war"][0]["m"] = "unicorn"
	for q: Dictionary in bad["relief"]["scenes"]["plague"]:
		q.erase("name")
	bad["kinds"]["pit"]["person"] = ["nobody_here", "Nobody"]
	var f1b := faults(bad, wp, cast)
	_gate("VM1", f1.is_empty() and f1b.size() == 3, "the data holds; planted: a mark nobody drew, a picture with no name to strike and a stranger are caught", str(f1.slice(0, 5)) + " | planted " + str(f1b))

	var cuts := {}
	for s: String in d["stone"]["scenes"]:
		cuts[s] = _cut(s, ["lion", "stag"])
	var least := INF
	var pair := ""
	var ks: Array = cuts.keys()
	for i in ks.size():
		for j in range(i + 1, ks.size()):
			var q := _apart(cuts[ks[i]], cuts[ks[j]])
			if q < least:
				least = q
				pair = "%s / %s" % [ks[i], ks[j]]
	_gate("VM2", ks.size() == 20 and least > 0.12 and _apart(cuts["battle"], _cut("battle", ["lion", "stag"])) < 0.12, "twenty kinds of event, twenty pictures; planted: one twice is seen to be one", "nearest %s, %.2f apart" % [pair, least])

	var b0 := _cut("battle", ["lion", "stag"])
	var arms := _apart(b0, _cut("battle", ["tower", "eagle"]))
	var dead := _apart(b0, _cut("battle", ["lion", "stag"], "summer", 0))
	var sky := _apart(_cut("peace", ["oak", "star"], "summer"), _cut("peace", ["oak", "star"], "winter"))
	var strokes := str(Dark.year_strokes(3)) != str(Dark.year_strokes(4)) and Dark.year_strokes(0).size() > 0
	_gate("VM3", arms > 0.004 and dead > 0.004 and sky > 0.004 and strokes and _apart(b0, _cut("battle", ["lion", "stag"])) == 0.0, "other arms, other dead, another season, another year: another picture; planted: nothing changed, nothing seen",
		"arms %.3f dead %.3f season %.3f" % [arms, dead, sky])

	_two_worlds()
	_wars_end()

	var slips: Array[String] = []
	var told := 0
	for kind: int in LINES:
		var ev := _ev(kind, 14)
		var v := ValleyMemory.vars_of(null, ev)
		v["home"] = "Berrow"
		var texts: Array[String] = []
		if ValleyMemory.scene_of(ev) != "":
			for a: Dictionary in d["stone"]["acts"]:
				texts.append(WildPlaces.fill(String(a["result"]), v))
		var kk := ValleyMemory.kind_of(ev)
		if kk != "":
			var w: Dictionary = d["kinds"][kk]
			for st: String in w["line"]:
				texts.append(WildPlaces.fill(String(w["line"][st]), v))
				for x: String in w["who"][st]:
					texts.append(WildPlaces.fill(String(w["who"][st][x]), v))
				for a: Dictionary in w["acts"][st]:
					for part: String in ["text", "hint", "result"]:
						texts.append(WildPlaces.fill(String(a[part]), v))
			for x: String in w["rumour"]:
				texts.append(WildPlaces.fill(String(w["rumour"][x]), v))
			for x: String in w["talk"]:
				for ln: String in w["talk"][x]:
					texts.append(WildPlaces.fill(ln, v))
		for t: String in texts:
			told += 1
			if _slip(t) != "":
				slips.append("%d: '%s' in %s" % [kind, _slip(t), t.left(90)])
	_gate("VM6", told > 400 and slips.is_empty() and _slip("They found {who}.") != "" and _slip("the a stag") != "", "every word reads; planted: a brace, a doubled article", "%d texts, %s" % [told, str(slips.slice(0, 4))])

	_forms()
	_ground()
	print("VALLEY MEMORY DATA: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


static func _slip(t: String) -> String:
	return PC.slip(RegEx.create_from_string("\\b[IVXLCDM]+, for the year\\b").sub(t, "strokes", true))


func _chron(preset: String, sd: int, years: int) -> Object:
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	ch.call(&"create", DataRoot.dir().path_join("config/presets/%s.json" % preset), sd, DataRoot.dir().path_join("config/schema.json"))
	ch.call(&"run_years", years)
	return ch


## Is the event in the book's annals under its own year?
static func in_book(ch: Object, sid: int, ev: Dictionary) -> bool:
	for e: Dictionary in ChronicleBook.build_book_data(ch, sid)["chapters"]["annals"]:
		if int(e["tick"]) == int(ev["tick"]) and String(e["date"]).begins_with("Y%d " % int(ev["year"])) and ChronicleFormat.told(String(e["body"])).begins_with(String(ev["told"]).left(24)):
			return true
	return false


func _two_worlds() -> void:
	var said: Array[String] = []
	var stones := {}
	var forms := {}
	var pics: Array = []
	var ok := true
	var missed := 0
	for w: Array in [["old_empire", 11, 2], ["old_empire", 1, 2], ["free_cities", 5, 2], ["dark_age", 5, 12]]:
		var ch := _chron(String(w[0]), int(w[1]), int(w[2]))
		var sid := int(((ch.call(&"get_settlements") as Array)[0] as Dictionary)["id"])
		var evs := ValleyMemory.events(ch, sid, int(w[1]))
		var dk := ValleyMemory.keep(ch, ValleyMemory.dark_event(evs, int(ch.call(&"get_tick"))), sid, int(w[1]))
		var st := ValleyMemory.keep(ch, ValleyMemory.stone_event(evs, int(dk["index"])), sid, int(w[1]))
		missed += 0 if in_book(ch, sid, st) else 1
		ch.set_meta(ValleyMemory.KEPT, [[int(st["index"]), "a"], [int(dk["index"]), "b"]])
		ok = ok and in_book(ch, sid, st) and in_book(ch, sid, dk) and int(st["index"]) != int(dk["index"])
		stones[String(st["told"])] = true
		forms["%s:%s" % [ValleyMemory.kind_of(dk), String(dk["told"])]] = true
		pics.append(Dark.carve(ValleyMemory.spec_of(ValleyMemory.STONE, {"event": st}, 9)["relief"], NX, NY, FRAME))
		said.append("%s %d: stone '%s' (year %d), %s '%s' (year %d)" % [w[0], w[1], st["told"], st["year"], ValleyMemory.kind_of(dk), dk["told"], dk["year"]])
	var differ := true
	for i in pics.size():
		for j in range(i + 1, pics.size()):
			differ = differ and _apart(pics[i], pics[j]) > 0.004
	_gate("VM4", ok and stones.size() == 4 and forms.size() == 4 and differ and missed > 0, "four worlds, four stones, four causes, each in the book by its year; planted: %d of the four stands in no book that was not told of it" % missed, "; ".join(said))


func _wars_end() -> void:
	var t := Told.new()
	t.add(4, 100, [Told.ALD, Told.ORR])
	var fought := t.add(6, 200, [Told.ALD, Told.ORR])
	t.add(17, 120, [])
	var evs := ValleyMemory.events(t, Told.HOME, 3)
	var before := ValleyMemory.dark_event(evs, 210 * 1440)
	var peace_i := t.add(5, 240, [Told.ALD, Told.ORR])
	evs = ValleyMemory.events(t, Told.HOME, 3)
	var after := ValleyMemory.dark_event(evs, 260 * 1440)
	var ended := ValleyMemory.peace_after(evs, evs[1])
	var old := Told.new()
	old.add(6, 10, [Told.ALD, Told.ORR])
	var none := ValleyMemory.dark_event(ValleyMemory.events(old, Told.HOME, 3), 4000 * 1440)
	var unread := evs.filter(func(e: Dictionary) -> bool: return int(e["index"]) != peace_i)
	_gate("VM5", int(before["index"]) == fought and ValleyMemory.kind_of(before) == "field" and ValleyMemory.kind_of(after) == "pit" and ended == 240 * 1440 and none.is_empty()
		and ValleyMemory.kind_of(ValleyMemory.dark_event(unread, 260 * 1440)) == "field", "the field stands while the war does; the peace takes it, hunger takes its place; an old war leaves none; planted: the peace unread keeps the field")


func _forms() -> void:
	Dark.warm()
	var bad: Array[String] = []
	var said: Array[String] = []
	var same := 0
	var spec := {"tints": ["a82422", "ece6d8", "1f4c8f", "e2b638"], "arms": ["lion", "stag"], "season": "summer", "many": 1, "year": 14}
	var made := {}
	for id: String in Dark.DARK:
		var stages: Array = [{"scene": "sack"}, {"scene": "sack", "clean": true, "posy": true}, {"scene": "sack", "clean": true, "struck": true}] if id == "told_stone" else [{"stage": 0}, {"stage": 1}, {"stage": 2}]
		var sigs := {}
		for k in stages.size():
			var q := spec.duplicate()
			q.merge(stages[k], true)
			var m := Dark.make_dark(id, 7, PackedFloat32Array(), Dark.sample(q))
			made["%s%d" % [id, k]] = [id, Dark.sample(q), SF._sig(m)]
			var ft := SF._faults(m)
			var sp: Vector3 = m["spot"]
			var way := SF._in_the_way(m["solids"], sp, sp + Vector3(0, 0, 6), 0.45, 1.9)
			if ft != "" or way != "":
				bad.append("%s/%d: %s %s" % [id, k, ft, way])
			sigs[SF._sig(m)] = true
			said.append("%s/%d %d" % [id, k, (m["arrays"][Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3])
		same += 3 - sigs.size()
	_gate("VM7", bad.is_empty() and same == 0 and SF._in_the_way([[Vector3(0, 1, 4), Vector3(9, 2, 1), 0.0]], Vector3(0, 0, 2), Vector3(0, 0, 8), 0.45, 1.9) != "", "five forms, three stages each: sound, open to walk up to, and changed by what is done; planted: a wall across the way",
		"%s | %s" % [str(bad), ", ".join(said)])
	var outs: Array = []
	var jobs: Array = []
	for k: String in ["told_stone0", "war_field0", "gibbet0", "burnt_farm0"]:
		var o: Array = [{}]
		outs.append([k, o])
		jobs.append(WorkerThreadPool.add_task(MemoryStand._shape_dark.bind(String(made[k][0]), 7, PackedFloat32Array(), made[k][1], o)))
	for t: int in jobs:
		WorkerThreadPool.wait_for_task_completion(t)
	var like := 0
	for o: Array in outs:
		like += 1 if SF._sig((o[1] as Array)[0]) == int(made[o[0]][2]) else 0
	_gate("VM9", like == 4, "four workers at once give what the main thread gives", "%d of 4" % like)


func _ground() -> void:
	var wp := WildPlaces.new()
	var t := WD.FlatTerrain.new()
	var own := ValleyMemory.own_places((3 << 56) | 1)
	var plain := wp.plan(11, t, [], 5, Vector2.ZERO, [])
	var a := wp.plan(11, t, [], 5, Vector2.ZERO, [], own)
	var fight := [{"id": 77, "kind": "battlefield", "poi": "battlefield", "near": 5, "near_m": 200.0, "x": 0, "z": 900, "year": 2}]
	var b := wp.plan(11, t, fight, 5, Vector2.ZERO, [], own)
	var mine := a.filter(func(r: Dictionary) -> bool: return String(r["source"]) == "memory")
	var rest := a.filter(func(r: Dictionary) -> bool: return String(r["source"]) != "memory")
	var ok := mine.size() == 2 and str(rest) == str(plain)
	var said: Array[String] = []
	var near := INF
	for r: Dictionary in mine:
		var p: Vector3 = r["pos"]
		ok = ok and t.road_edge(p.x, p.z) >= 7.5 and t.road_edge(p.x, p.z) <= 38.0 and Vector2(p.x, p.z).length() >= 84.0
		for q: Dictionary in a:
			if q != r:
				near = minf(near, Vector2(p.x - (q["pos"] as Vector3).x, p.z - (q["pos"] as Vector3).z).length())
		for q: Dictionary in b:
			if String(q["id"]) == String(r["id"]):
				ok = ok and (q["pos"] as Vector3) == p
		said.append("%s at %s" % [r["poi"], str(p.round())])
	var moved := false                                # planted: set down after the Chronicle's sites they would give way to them
	for r: Dictionary in mine:
		var taken: Array = [[Vector2((r["pos"] as Vector3).x, (r["pos"] as Vector3).z), 60.0]]
		for q: Dictionary in wp.plan(11, t, [], 5, Vector2.ZERO, taken, own):
			moved = moved or (String(q["id"]) == String(r["id"]) and (q["pos"] as Vector3) != (r["pos"] as Vector3))
	_gate("VM8", ok and near >= 44.0 and b.size() == a.size() + 1 and moved, "level ground near a road, apart, and nothing else moves; planted: ground already taken moves them", "%s, nearest %.0f m, %d places and %d with a battle" % [", ".join(said), near, a.size(), b.size()])
