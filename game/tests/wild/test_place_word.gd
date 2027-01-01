extends SceneTree
## Cloud Y (docs/cloud/y/WORTH.md): what comes of what he did at a wild place: PlaceWord and data/surfacing/place_word.json. No world.
##   PW1  every act a card of the 88 kinds offers that does something has words: a town's, and the place's own after a week; no word is
##        left unfilled, no line told twice, none begins with a slot in lower case
##   PW2  each of the 88 kinds has words of its own for one act at the least, a den for its clearing and for the driving off, a dungeon for having been down
##   PW3  the nearest town speaks of it the day after, once, another town only days later and not from far away; one line a day; the newest
##        deed first; nobody speaks of what was only looked at
##   PW4  the place says what became of it from the sixth day on, and of the newest deed
##   PW6  a talk says it when it opens, before small talk, a word of their own and the news: the talk's menu says the most pressing line first, and
##        the town marks it as told when it is made, not when it is heard (until 1 January it waited for a second talk with the same person)
##   PW7  a line that had to give way to a more pressing one is not told yet: the next person tells it
##   PW5  days survive a save (whole numbers); planted: a deed noted for another place is not told of this one
## Run: godot --headless --path game --script res://tests/wild/test_place_word.gd

const QUIET: Array[String] = ["leave", "news", "talk", "gossip", "look", "ask", "read", "pray", "buy", "names"]      # words and wares: nothing happened that a town would tell

const MOUTHS: Array[String] = ["abandoned_mine", "cave_mouth", "ice_cave", "buried_city", "lava_tube", "geode_grotto", "sinkhole", "sunken_temple", "overgrown_ziggurat",
	"crypt", "barrow", "ossuary", "necromancer_tower", "sacrificial_altar", "blight_heart"]      # the kinds that are the mouths of dungeons

var checks := 0
var fails := 0


func _initialize() -> void:
	_run()
	print("test_place_word: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail + "]") if detail != "" else ""])


func _run() -> void:
	var wp := WildPlaces.new(WildPlaces.whole(WildPlaces.load_json(ValleyPlaces.ACTS_REL)))
	var bad: Array[String] = []
	var said := {}
	var d := PlaceWord.doc()
	for group: String in ["templates", "places"]:
		for k: String in d[group]:
			for act: String in d[group][k]:
				var r: Dictionary = d[group][k][act]
				for t: Variant in (r["heard"] if r["heard"] is Array else [r["heard"]]) + [r["again"]]:
					var line := String(t)
					if said.has(line):
						bad.append("told twice: " + line.left(40))
					said[line] = true
					if WildPlaces.fill(line, {"title": "the well"}).contains("{") or line.begins_with("{") or line.contains(". {title}"):
						bad.append("%s %s: %s" % [k, act, line.left(40)])
	var kinds := 0
	for poi: String in wp.places:
		if String((wp.places[poi] as Dictionary).get("template", "")) == "" or poi.contains(":"):
			continue
		kinds += 1
		for st: Array in [["day"], ["night"], ["day", "occupied"], ["day", "fresh"]]:
			for c: Dictionary in wp.choices_of(poi, Array(st, TYPE_STRING, &"", null)):
				var id := String(c["id"])
				if (c.get("effect", {}) as Dictionary).has("item") and wp.item_name(String(c["effect"]["item"])).strip_edges() in ["", "{item}"]:
					bad.append("%s %s: it gives a thing without a name" % [poi, id])      # the execution square, 25 December: "Between the boards you find ."
				if not id in QUIET and not (c.get("effect", {}) as Dictionary).is_empty() and PlaceWord.row(wp, poi, id).is_empty():
					bad.append("%s %s: nobody speaks of it" % [poi, id])
	_gate("PW1", kinds >= 88 and bad.is_empty(), "whatever he does at a place has its words, whole and once", "%d kinds, %s" % [kinds, bad.slice(0, 8)])

	var bare := wp.places.keys().filter(func(k2: String) -> bool: return not k2.contains(":") and not wp.places[k2].get("template", "") in ["war_camp", "siege_lines", "border_post"] and not (d["places"] as Dictionary).has(k2))
	var strays := (d["places"] as Dictionary).keys().filter(func(k3: String) -> bool: return not wp.places.has(k3))
	for den: String in ["wolf_den", "monster_lair", "bone_pit", "termite_cathedral"]:
		if PlaceWord.row(wp, den, "clear").is_empty() or PlaceWord.row(wp, den, "drive").is_empty():
			bare.append(den)
	for m: String in MOUTHS:
		if PlaceWord.row(wp, m, "down").is_empty():
			bare.append(m)
	_gate("PW2", bare.is_empty() and strays.is_empty(), "each kind has words of its own", "without: %s, for no kind: %s" % [bare, strays])

	var rows: Array = [{"id": "a", "poi": "hermit_cottage", "pos": Vector3(300, 0, 0)}, {"id": "b", "poi": "windmill", "pos": Vector3(900, 0, 0)}]
	var towns: Array = [{"sid": 1, "pos": Vector2(0, 0)}, {"sid": 2, "pos": Vector2(1000, 0)}, {"sid": 3, "pos": Vector2(9000, 0)}]
	var used := {}
	PlaceWord.note(used, wp, "a", "hermit_cottage", "split", 10)
	PlaceWord.note(used, wp, "a", "hermit_cottage", "news", 10)
	var none := used.size() == 1
	var same_day := PlaceWord.heard(used, wp, rows, towns, 1, 10)
	var next_day := PlaceWord.heard(used, wp, rows, towns, 1, 11)
	var other_soon := PlaceWord.heard(used, wp, rows, towns, 2, 11)
	var other_later := PlaceWord.heard(used, wp, rows, towns, 2, 14)
	var far := PlaceWord.heard(used, wp, rows, towns, 3, 15)
	used[String(next_day["key"])] = 11
	used[PlaceWord.DAY_KEY] = 11
	var once := PlaceWord.heard(used, wp, rows, towns, 1, 12)
	PlaceWord.note(used, wp, "b", "windmill", "help", 12)
	PlaceWord.note(used, wp, "a", "hermit_cottage", "gift", 13)
	var newest := PlaceWord.heard(used, wp, rows, towns, 1, 14)
	used[PlaceWord.DAY_KEY] = 14
	var one_a_day := PlaceWord.heard(used, wp, rows, towns, 1, 14)
	var old := PlaceWord.heard(used, wp, rows, towns, 1, 60)
	_gate("PW3", none and same_day.is_empty() and String(next_day["text"]).contains("kindling") and other_soon.is_empty() and not other_later.is_empty() and far.is_empty() and once.is_empty()
		and String(newest["text"]).contains("bread") and one_a_day.is_empty() and old.is_empty(), "the next town speaks of it the day after, once; the others later or never", str([next_day, newest]).left(300))

	var u4 := {}
	PlaceWord.note(u4, wp, "a", "hermit_cottage", "split", 10)
	var soon := PlaceWord.again(u4, wp, "a", "hermit_cottage", 15)
	var week := PlaceWord.again(u4, wp, "a", "hermit_cottage", 16)
	PlaceWord.note(u4, wp, "a", "hermit_cottage", "gift", 12)
	var later := PlaceWord.again(u4, wp, "a", "hermit_cottage", 20)
	_gate("PW4", soon == "" and week.contains("stack") and later.contains("stool"), "after a week the place says what became of it", "%s | %s" % [week, later])

	var first: Dictionary = TalkMenu.doc()["said_first"]
	_gate("PW6", _heard_first(first) and not _heard_first({"rank": (first["rank"] as Dictionary).duplicate().merged({PlaceWord.KIND: 50}, true), "everyday": first["everyday"]}), "the talk says it first of what is no matter of theirs; planted: with no rank of its own it waits", str((first["rank"] as Dictionary).get(PlaceWord.KIND)))

	var u7 := {"told|a|split|1": 4}
	var line := {"text": "Somebody has split his kindling.", "kind": PlaceWord.KIND, "marks": {"told|a|split|1": 4, PlaceWord.DAY_KEY: -1}}
	u7["told|a|split|1"] = 12
	u7[PlaceWord.DAY_KEY] = 12
	var said7 := PlaceWord.unsaid(u7, [line], [line])
	var stays := int(u7["told|a|split|1"]) == 12 and u7.has(PlaceWord.DAY_KEY)
	var waits := PlaceWord.unsaid(u7, [line], [{"text": "You were here yesterday."}])
	_gate("PW7", not said7 and stays and waits and int(u7["told|a|split|1"]) == 4 and not u7.has(PlaceWord.DAY_KEY), "said, it is told; where it gave way to another line the town still has it to tell, today and to the next one", str(u7))

	var st5 := WildPlacesStore.new()
	(st5.slot(0)["used"] as Dictionary).merge(u4)
	var back := WildPlacesStore.new()
	back.from_dict(0, JSON.parse_string(JSON.stringify(st5.to_dict(0))))
	var kept: Dictionary = back.slot(0)["used"]
	var one := PlaceWord.again({"did|a|split": 10, "did|a|gift": 10}, wp, "a", "hermit_cottage", 20)      # two deeds of one day, the keys in the other order
	_gate("PW5", kept == u4 and one != "" and one == PlaceWord.again({"did|a|gift": 10, "did|a|split": 10}, wp, "a", "hermit_cottage", 20) and PlaceWord.again(kept, wp, "a", "hermit_cottage", 20) == later and PlaceWord.again(u4, wp, "b", "hermit_cottage", 20) == "", "a load keeps the days; planted: another place knows nothing", str(kept))


static func _heard_first(said_first: Dictionary) -> bool:
	var rank: Dictionary = said_first["rank"]
	var mine := int(rank.get(PlaceWord.KIND, 50))
	return mine < TalkMenu.IDLE_RANK and not PlaceWord.KIND in said_first["everyday"] and ["voice", "news", "town", "place", "remember"].all(func(k: String) -> bool: return mine < int(rank.get(k, 50)))
