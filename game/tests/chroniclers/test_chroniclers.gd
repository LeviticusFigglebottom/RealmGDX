extends SceneTree
## Order G025: the F11 book has a writer, and a second book tells the same years from the other side
## (docs/cloud/mq/CHRONICLERS.md). Real Chronicles, three presets and seeds, one of them 300 years long.
##   CR1  every word set of every kind, in both themes, keeps its event's names and numbers and does not turn it round
##   CR2  bias 0: nobody holds the pen and the page's labels are the labels of the page without a writer
##   CR3  two writers: living, grown, real people of this Chronicle, of two sides and two tempers
##   CR4  no telling, remark aside, says anything the neutral sentence does not; whoever is blamed stands in the event,
##        in its true causes, or holds the place
##   CR5  the two books tell the same events (ids, dates, neutral words) and nearly never in the same words
##   CR6  the same harm is laid at two different doors
##   CR7  the player's deeds stand in both books, in each writer's own words, and are never passed over
##   CR8  the knob history.chronicler_bias: 0, a half, 1 and 2 colour more and more; what is passed over stays within its bound
##   CR9  the writer dies: another living person takes over and says so
##   CR10 the shelf saves and loads: the bought book reads the same, whatever came after; malformed saves are refused
##   CR11 the same world, writer and day give the same page, letter for letter
##   CR12 what the writers add to opening the page is a small part of building it
##   CR13 planted faults: a telling with sides swapped, a wrong number, a lost place, a made-up date or name is caught
##   CR14 an event looked up from the land (a carved stone) opens on the leaf where it stands, whoever writes; planted: the writer's order
##
## Run: godot --headless --path game --script res://tests/chroniclers/test_chroniclers.gd [-- worst]

const V := preload("res://world/chroniclers/chronicler_voice.gd")

const WORLDS := [["old_empire", 11, 100], ["shattered_provinces", 21, 60], ["free_cities", 7, 300]]
const SAMPLE := {"a": "The Empire of Osiadale", "b": "The Duchy of Zaniador", "c": "The Republic of Uloholt", "r": "The Kingdom of Varebrook", "p": "Juta of Evomund",
	"q": "Fulk of Norargard", "place": "Rosiaholt", "to": "Halarthas", "near": "Beliawyn", "n": "154", "m": "27", "role": "merchant", "g": "grain", "k": "feud", "w": "found", "how": ""}
## Words of pages, coin and farmland that a teller by a fire does not have.
const NOT_BY_THE_FIRE := "(?i)\\b(gods?|books?|pages?|written|writes?|ink|copies|purse|money|temple|clerks?|lords?|cheese|turnips|cows?|hens|goose|helmet|horse|carts?|table|beer|window|loaf|rope|shirt|lamp|lantern)\\b"

var checks := 0
var fails := 0
var strongest := 0          # what the knob adds from 1 to 2, over all the worlds (one world's word pools may be spent at 1)


## What the shelf and the book ask of a session.
class Sess extends RefCounted:
	var chronicle: Object
	var world_seed := 11
	var active_settlement_id := 0
	var config_overrides := {}

	func build_chronicle_book(slot: int, sid: int) -> Dictionary:
		return ChronicleBook.build_book_data(chronicle, sid, slot)


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	_words()
	_planted()
	for i in WORLDS.size():
		await _world(String(WORLDS[i][0]), int(WORLDS[i][1]), int(WORLDS[i][2]), i == 0)
	_gate("CR8", strongest > 0, "from 1 to 2 the knob still adds something over the three worlds", str(strongest))
	print("CHRONICLERS: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


func _gate(id: String, ok: bool, what: String, detail := "") -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s %s %s%s" % ["PASS" if ok else "FAIL", id, what, ("  [" + detail.left(700) + "]") if detail != "" else ""])


static func _set_bias(s: Sess, b: float) -> void:
	s.config_overrides = {ChroniclerShelf.KNOB: b}


# ------------------------------------------------------------------ the words themselves

## A neutral sentence of this kind, made by reading its pattern backwards.
static func _neutral_of(kind: Dictionary) -> String:
	var t := String(kind["re"]).trim_prefix("^").trim_suffix("$")
	t = V.rx("\\(\\?<how>.*?\\)\\)\\?|\\(\\?<how>[^)]*\\\\\\)\\)\\?").sub(t, "", true)
	t = V.rx("\\[([A-Z])[a-z]\\]n\\?").sub(t, "$1", true)
	t = V.rx("\\[([A-Z])[a-z]\\]").sub(t, "$1", true)
	for k: String in SAMPLE.keys():
		var v := String(SAMPLE[k])
		if k == "k" and String(kind["id"]) == "trouble_opens":
			v = "A feud"
		t = V.rx("\\(\\?<%s>[^)]*\\)" % k).sub(t, v, true)
	return t.replace("(?:is|was)", "is").replace("days?", "days").replace("\\d+", "7").replace("\\(", "(").replace("\\)", ")")


func _words() -> void:
	for theme: String in [ThemeData.DEFAULT_ID, "prehistoric"]:
		ThemeData.set_active(theme)
		var bad: Array = []
		var lines := 0
		for kind: Dictionary in V.data()["kinds"]:
			var neutral := _neutral_of(kind)
			var got := V.read(String(kind.get("tag", "")), neutral)
			if got.is_empty() or String((got["kind"] as Dictionary)["id"]) != String(kind["id"]):
				bad.append("%s is not read from '%s' (%s)" % [kind["id"], neutral, (got.get("kind", {}) as Dictionary).get("id", "nothing")])
				continue
			var slots: Dictionary = got["slots"]
			if bool(kind.get("mutual", false)):
				slots = slots.duplicate()
				slots["us"] = slots["a"]
				slots["them"] = slots["b"]
			for stance: String in ["own", "foe", "none", "self"] if kind.has("self") else ["own", "foe", "none"]:
				var pool := V.words_for(kind, stance)
				if pool.is_empty():
					bad.append("%s has no words for %s" % [kind["id"], stance])
				for tpl: String in pool:
					lines += 1
					var told := V.fill(tpl, slots)
					var br := V.breaks(String(kind.get("tag", "")), neutral, told)
					if not br.is_empty() or told.contains("{") or told.contains("  ") or not (told.right(1) in [".", "!", "?"]):
						bad.append("%s/%s '%s' %s" % [kind["id"], stance, told, str(br)])
		_gate("CR1", bad.is_empty() and lines > 250, "%s: every word set keeps the event as it was (%d lines)" % [theme, lines], str(bad))
		var gaps: Array = []
		var remarks := 0
		var voices: Dictionary = V.section("voices")
		for id: String in voices.keys():
			var v: Dictionary = voices[id]
			for g: String in ["war", "loss", "foe_loss", "crown", "trade", "quarrel", "trouble", "joy", "deed", "blame", "shrug", "preface", "title", "label"]:
				var pool: Array = v[g] if v.get(g) is Array else [v.get(g, "")]
				for line: Variant in pool:
					remarks += 1
					if String(line).strip_edges() == "" or V.rx("\\d").search(String(line)) != null or (g == "blame" and not String(line).to_lower().contains("{who}")):
						gaps.append("%s/%s '%s'" % [id, g, line])
		var twins := {}
		for id: String in voices.keys():
			for g: String in ["war", "loss", "crown", "trade", "quarrel", "trouble", "joy", "deed"]:
				for line: String in voices[id][g]:
					if twins.has(line):
						gaps.append("two voices say '%s'" % line)
					twins[line] = true
		_gate("CR1", gaps.is_empty() and voices.size() >= 12, "%s: %d voices, %d remarks, none empty, none shared, no figures" % [theme, voices.size(), remarks], str(gaps))
	ThemeData.set_active("prehistoric")
	var said: Array = []
	var by_fire := V.rx(NOT_BY_THE_FIRE)
	for id: String in V.section("voices").keys():
		for g: String in ["war", "loss", "foe_loss", "crown", "trade", "quarrel", "trouble", "joy", "deed", "blame", "shrug", "preface"]:
			for line: String in V.section("voices")[id][g]:
				if by_fire.search(line) != null:
					said.append(line)
	for kind: Dictionary in V.data()["kinds"]:
		for stance: String in ["own", "foe", "none"]:
			for line: String in V.words_for(kind, stance):
				if by_fire.search(line) != null:
					said.append(line)
	_gate("CR1", said.is_empty(), "the second theme's tellers speak of no pages, coin or carts", str(said))
	ThemeData.set_active(ThemeData.DEFAULT_ID)
	_gate("CR1", by_fire.search(String((V.section("voices")["homely"]["war"] as Array)[0])) != null, "planted: that same search does catch the first theme's words")


func _planted() -> void:
	var war := "The Duchy of Zaniador declares war on the Empire of Caeliabrook"
	var win := "The Duchy of Zaniador defeats the Empire of Caeliabrook near Rosiaholt (340 fall)"
	var good := "Near Rosiaholt, the Duchy of Zaniador beat the Empire of Caeliabrook, and beat them well. 340 fell."
	var none := V.breaks("BATTLE", win, good).is_empty() and V.breaks("WAR", war, "It is war now: the Duchy of Zaniador has declared war on the Empire of Caeliabrook. Ha!").is_empty()
	var lies := {
		"sides swapped": ["BATTLE", win, "Near Rosiaholt, the Empire of Caeliabrook beat the Duchy of Zaniador, and beat them well. 340 fell."],
		"the wrong one declared it": ["WAR", war, "The Empire of Caeliabrook has declared war on the Duchy of Zaniador."],
		"a wrong number": ["BATTLE", win, good.replace("340", "34")],
		"a second number": ["BATTLE", win, good + " It took 3 days."],
		"another place": ["BATTLE", win, good.replace("Rosiaholt", "Beliawyn")],
		"a name left out": ["BATTLE", win, "Near Rosiaholt, the Duchy of Zaniador won, and 340 fell."],
		"a name put in": ["BATTLE", win, good + " It was all for Osric."],
		"a date put in": ["WAR", war, war + ". That was in Snowend."],
		"a draw told as a win": ["BATTLE", "The Duchy of Zaniador and the Empire of Caeliabrook clash near Rosiaholt; neither breaks (340 fall)", good],
		"a death undone": ["DEATH", "Fulk of Norargard (ruler) dies aged 59 at Pellaemund", "Fulk of Norargard, who ruled us, was ill at Pellaemund, aged 59."],
	}
	var missed: Array = []
	for what: String in lies.keys():
		if V.breaks(lies[what][0], lies[what][1], lies[what][2]).is_empty():
			missed.append(what)
	_gate("CR13", none and missed.is_empty(), "planted: ten tellings that change a fact are all caught, two honest ones pass", "missed %s" % str(missed))
	# A word set that turns the event round, put into the table itself, is caught by CR1's own judge.
	var kind: Dictionary = (V.read("BATTLE", win)["kind"] as Dictionary).duplicate(true)
	var turned := V.fill("{B} beat {a} near {place}. {N} fell.", V.read("BATTLE", win)["slots"])
	_gate("CR13", not V.breaks("BATTLE", win, turned).is_empty() and String(kind["id"]) == "battle_near", "planted: a word set with the sides turned round fails the table's check", turned)


# ------------------------------------------------------------------ real worlds

func _world(preset: String, sd: int, years: int, long: bool) -> void:
	var tag := "%s/%d/%d" % [preset, sd, years]
	var root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var ch: Object = ClassDB.instantiate(&"Chronicle")
	if not bool(ch.call(&"create", root + "/data/config/presets/%s.json" % preset, sd, root + "/data/config/schema.json")):
		_gate("CR0", false, tag + ": a Chronicle", String(ch.call(&"get_error")))
		return
	ch.call(&"run_years", years)
	var s := Sess.new()
	s.chronicle = ch
	s.world_seed = sd
	var home := int((ch.call(&"get_settlements") as Array)[0]["id"])
	s.active_settlement_id = home
	# The player lives here a week: feeds the town, burns its granary, clears its raiders.
	ch.call(&"player_join", 0, home, 0)
	ch.call(&"advance_days", 1)
	var pid := int((ch.call(&"players") as Array)[0]["person"])
	for act: String in ["DEED_DELIVER_GOODS", "DEED_BURN_BUILDING", "DEED_KILL_BANDIT_CAPTAIN"]:
		ch.call(&"submit_deed", {"slot": 0, "bubble_seq": 1 + ["DEED_DELIVER_GOODS", "DEED_BURN_BUILDING", "DEED_KILL_BANDIT_CAPTAIN"].find(act), "agent": pid, "place": home,
			"target": home, "action": act, "good": "grain", "amount": 4000, "witnesses": [pid]})
		ch.call(&"advance_days", 2)

	# CR2: the plain voice.
	var plain := await _page(s, false)
	_set_bias(s, 0.0)
	var zero := await _page(s, true)
	var no_sale := ChroniclerShelf.offer(s, 0).is_empty()
	_set_bias(s, 1.0)
	var one := await _page(s, true)
	_gate("CR2", plain.size() > 60 and plain == zero and no_sale, tag + ": at bias 0 the book reads letter for letter as without a writer", "%d labels" % plain.size())
	_gate("CR2", one != plain, tag + ": planted: at bias 1 the same comparison does see a difference")

	var tellings := 0
	var wrong: Array = []
	var same_words := 0
	var pairs := 0
	var two_doors := 0
	var deeds := 0
	var who_bad: Array = []
	var ids_bad: Array = []
	var build_us := 0
	var hands_us := 0
	var towns := 0
	for st: Dictionary in (ch.call(&"get_settlements") as Array).slice(0, 5):
		var sid := int(st["id"])
		s.active_settlement_id = sid
		var bought := ChroniclerShelf.take(s, 0)
		var us := Time.get_ticks_usec()
		var d := s.build_chronicle_book(0, sid)
		build_us += Time.get_ticks_usec() - us
		us = Time.get_ticks_usec()
		var hands := ChroniclerShelf.hands_for(d, 0, s)
		hands_us += Time.get_ticks_usec() - us
		towns += 1
		if hands.size() != 2 or bought.is_empty():
			who_bad.append("%s: %d hands" % [st["name"], hands.size()])
			continue
		_people_ok(ch, hands, pid, who_bad)
		var w := ChroniclerShelf.world_of(ch, sd, sid)
		var plain_rows: Dictionary = {}
		for e: Dictionary in d["chapters"]["annals"]:
			plain_rows[int(e["id"])] = e
		var told: Array = [{}, {}]
		for hi in 2:
			var writer: Dictionary = hands[hi]["writer"]
			var left := 0
			if (hands[hi]["rows"] as Array).size() != plain_rows.size():
				ids_bad.append("%s hand %d: %d rows of %d" % [st["name"], hi, (hands[hi]["rows"] as Array).size(), plain_rows.size()])
			for e: Dictionary in hands[hi]["rows"]:
				var n: Dictionary = plain_rows.get(int(e["id"]), {})
				if n.is_empty() or String(n["prose"]) != String(e["prose"]) or String(n["date"]) != String(e["date"]) or String(n["place_name"]) != String(e["place_name"]):
					ids_bad.append("%s: %s" % [st["name"], str(e).left(160)])
				tellings += 1
				var br := V.breaks(String(e["tag"]), String(e["prose"]), String(e["told"]))
				if not br.is_empty() or String(e["told"]).contains("{") or String(e["under"]).contains("{"):
					wrong.append("%s => %s %s" % [e["prose"], e["told"], str(br)])
				var named := _named_in(String(e["under"]), w)
				var may := (String(e["prose"]) + " " + " ".join(PackedStringArray(e["why"])) + " " + _holder(w, n)).to_lower()
				for nm: String in named:
					if not may.contains(nm):
						wrong.append("blames %s: %s => %s" % [nm, e["prose"], e["under"]])
				told[hi][int(e["id"])] = e
				if bool(e["omitted"]):
					left += 1
				if String(e["tag"]) == "DEED":
					deeds += 1
					if bool(e["omitted"]) or String(e["told"]).trim_suffix(".") == String(e["prose"]):
						wrong.append("a deed passed over or told plainly: %s" % e["told"])
			if left > int(V.reg("omit_max", 5)):
				wrong.append("%d passed over" % left)
			if int(writer["id"]) == pid:
				who_bad.append("the player writes")
		for id: int in plain_rows.keys():
			if not (told[0].has(id) and told[1].has(id)):
				continue
			pairs += 1
			var a: Dictionary = told[0][id]
			var b: Dictionary = told[1][id]
			if String(a["told"]) == String(b["told"]):
				same_words += 1
			var na := _named_in(String(a["under"]), w)
			var nb := _named_in(String(b["under"]), w)
			if not String(a["under"]).begins_with("Because") and not String(b["under"]).begins_with("Because") and not na.is_empty() and not nb.is_empty() and na != nb:
				two_doors += 1
				if two_doors == 1:
					print("   TWO DOORS: %s\n      %s ~ %s\n      %s ~ %s" % [a["prose"], a["told"], a["under"], b["told"], b["under"]])
	_gate("CR3", who_bad.is_empty() and towns == 5, tag + ": both books have living, grown writers of two sides and two tempers", str(who_bad))
	_gate("CR4", wrong.is_empty() and tellings > 200, tag + ": %d tellings, not one that changes a fact" % tellings, str(wrong))
	_gate("CR5", ids_bad.is_empty() and pairs > 100 and same_words * 10 <= pairs, tag + ": the same events in both books, and %d of %d in different words" % [pairs - same_words, pairs], str(ids_bad))
	if long:
		_gate("CR6", two_doors > 0, tag + ": the same harm is laid at two doors", "%d times" % two_doors)
	_gate("CR7", deeds >= 6, tag + ": both writers have their say on the player's deeds", "%d tellings of deeds" % deeds)
	_gate("CR12", hands_us * 4 < build_us, tag + ": the writers cost a small part of building the page", "page %.1f ms, writers %.1f ms" % [build_us / 1000.0 / towns, hands_us / 1000.0 / towns])
	s.active_settlement_id = home
	_knob(s, home, tag)
	_same_again(s, home, tag)
	_turned_to(s, home, tag)
	if long:
		_death_and_save(s, ch, home, tag)


static func _named_in(line: String, w: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var t := line.to_lower()
	for nm: String in (w["ctx"]["realm_ids"] as Dictionary).keys():
		if t.contains(nm):
			out.append(nm)
	return out


static func _holder(w: Dictionary, row: Dictionary) -> String:
	return String((w["ctx"]["realm_names"] as Dictionary).get(int((w["ctx"]["owner"] as Dictionary).get(int(row.get("place", 0)), 0)), ""))


static func _people_ok(ch: Object, hands: Array, pid: int, bad: Array) -> void:
	var alive: Dictionary = {}
	for n: Dictionary in ch.call(&"get_notables", 0):
		alive[int(n["id"])] = n
	for h: Dictionary in hands:
		var w: Dictionary = h["writer"]
		var n: Dictionary = alive.get(int(w["id"]), {})
		if n.is_empty() or String(n["name"]) != String(w["name"]) or String(n["role"]) != String(w["role"]) or Array(n["traits"]) != w["traits"] or int(n["age"]) < 16 or int(w["id"]) == pid:
			bad.append("not a living person of this Chronicle: %s" % str(w))
		if not String(h["byline"]).contains(String(w["name"])) or not String(h["byline"]).contains(String(V.section("voices")[w["voice"]]["label"])) or String(h["stands"]) == "":
			bad.append("the page does not say who writes and how: %s" % h["byline"])
	var a: Dictionary = hands[0]["writer"]
	var b: Dictionary = hands[1]["writer"]
	if int(a["id"]) == int(b["id"]) or String(a["voice"]) == String(b["voice"]) or (int(a["realm"]) == int(b["realm"]) and not bool(b["town_side"])):
		bad.append("one side or one temper: %s %s / %s %s" % [a["realm_name"], a["voice"], b["realm_name"], b["voice"]])


## Every label of the open page's four chapters, all their leaves, through the control itself.
func _page(s: Sess, with_source: bool) -> PackedStringArray:
	var out: PackedStringArray = []
	var book := ChronicleBook.new()
	root.add_child(book)
	if with_source:
		book.hands_source = ChroniclerShelf.hands_for.bind(s)
	book.open_for_settlement(s.chronicle, s.active_settlement_id, 0, null)
	for ci in ChronicleBook.CHAPTER_KEYS.size():
		book.set_chapter(ci)
		for pi in book.get_page_count():
			book.set_page(pi)
			for l: Node in book.find_children("*", "Label", true, false):
				if (l as Label).is_visible_in_tree() and not l.is_queued_for_deletion() and not l.get_parent().is_queued_for_deletion():
					out.append((l as Label).text)
	book.queue_free()
	await process_frame
	return out


func _knob(s: Sess, sid: int, tag: String) -> void:
	var d := s.build_chronicle_book(0, sid)
	var coloured: Array[int] = []
	var passed: Array[int] = []
	for b: float in [0.0, 0.5, 1.0, 2.0]:
		_set_bias(s, b)
		var hands := ChroniclerShelf.hands_for(d, 0, s)
		var n := 0
		var left := 0
		for e: Dictionary in hands[0]["rows"] if not hands.is_empty() else []:
			n += 1 if String(e["told"]).trim_suffix(".") != String(e["prose"]) else 0
			n += 1 if String(e["under"]) != "" and not String(e["under"]).begins_with("Because") else 0
			n += maxi(0, String(e["told"]).length() - String(e["prose"]).length()) / 40
			left += 1 if bool(e["omitted"]) else 0
		coloured.append(n)
		passed.append(left)
	_set_bias(s, 1.0)
	strongest += coloured[3] + passed[3] - coloured[2] - passed[2]
	_gate("CR8", coloured[0] == 0 and coloured[1] > 0 and coloured[1] < coloured[2] and coloured[2] <= coloured[3] and passed[0] == 0 and passed[2] <= passed[3] and passed[3] <= int(V.reg("omit_max", 5)),
		tag + ": the knob colours more and more", "colour %s, passed over %s" % [str(coloured), str(passed)])


func _same_again(s: Sess, sid: int, tag: String) -> void:
	var d := s.build_chronicle_book(0, sid)
	var a := RealmRng.hash_variant(ChroniclerShelf.hands_for(d, 0, s)[0]["rows"])
	var twin := Sess.new()
	twin.chronicle = s.chronicle
	twin.world_seed = s.world_seed
	var b := RealmRng.hash_variant(ChroniclerShelf.hands_for(s.build_chronicle_book(0, sid), 0, twin)[0]["rows"])
	twin.world_seed = s.world_seed + 1
	var c := RealmRng.hash_variant(ChroniclerShelf.hands_for(d, 0, twin)[0]["rows"])
	_gate("CR11", a == b and a != c, tag + ": the same world gives the same page; another seed, other turns of phrase")


## What a stone in the land tells can be looked up in the town's book: the leaf that opens bears that very event, whoever writes.
## Planted: the leaf counted in the record and opened in the writer's telling (as it was) is another leaf for some of them.
func _turned_to(s: Sess, sid: int, tag: String) -> void:
	var all: Array = s.chronicle.call(&"events_since", 0, 0.0, false)
	var ids := {}
	for i in all.size():
		ids[int((all[i] as Dictionary).get("id", -1))] = i
	var keep: Array = []
	for e: Dictionary in s.build_chronicle_book(0, sid)["chapters"]["annals"]:
		keep.append([int(ids[int(e["id"])]), "kept"])
	s.chronicle.set_meta(&"kept_events", keep)
	var book := ChronicleBook.new()
	book.hands_source = ChroniclerShelf.hands_for.bind(s)
	var found := 0
	var old := 0
	for k: Array in keep:
		book.open_for_settlement(s.chronicle, sid, 0)
		var turned := book.show_event(int(k[0]))
		found += 1 if turned and _on_leaf(book, int(k[0])) else 0
		book.asking_why = false
		old += 1 if _on_leaf(book, int(k[0])) else 0
	s.chronicle.remove_meta(&"kept_events")
	_gate("CR14", keep.size() > 5 and found == keep.size() and old < keep.size() and not book.show_event(all.size() + 5),
		tag + ": an event looked up opens on its own leaf; planted: in the writer's order it does not", "%d of %d, planted %d" % [found, keep.size(), old])
	book.free()


static func _on_leaf(book: ChronicleBook, index: int) -> bool:
	var per := int(ChronicleBook.ITEMS_PER_PAGE["annals"])
	return book.chapter_items("annals").slice(book.current_page * per, (book.current_page + 1) * per).any(func(e: Dictionary) -> bool: return int(e.get("index", -1)) == index)


func _death_and_save(s: Sess, ch: Object, sid: int, tag: String) -> void:
	var shelf := ChroniclerShelf.of(s)
	if shelf.tellings_of(0, sid).is_empty():              # five towns' books, and a shelf holds four: this one is bought again
		ChroniclerShelf.take(s, 0)
	var book0: Dictionary = shelf.tellings_of(0, sid)[0]
	var read0 := RealmRng.hash_variant(book0)
	var first: Dictionary = (shelf.slot(0)["hands"][str(sid)] as Dictionary).duplicate(true)
	# Save and load through the save's own JSON.
	var enc := RealmRng.canonical_json(shelf.to_dict(0))
	var fresh := ChroniclerShelf.new()
	var back: Dictionary = fresh.from_dict(0, RealmRng.parse_json_safe(enc)["value"])
	_gate("CR10", bool(back["ok"]) and fresh.state_hash(0) == shelf.state_hash(0), tag + ": the shelf comes back from a save as it was", "%d bytes, %s" % [enc.length(), back["error"]])
	var bad := 0
	for spoil: Callable in [func(x: Dictionary) -> void: x["schema_version"] = 9, func(x: Dictionary) -> void: (x["tellings"][0] as Dictionary).erase("writer"),
			func(x: Dictionary) -> void: (x["tellings"][0]["rows"][0] as Dictionary).erase("told"), func(x: Dictionary) -> void: x["hands"] = {str(sid): 3}]:
		var x := shelf.to_dict(0)
		spoil.call(x)
		bad += 0 if bool((ChroniclerShelf.new().from_dict(0, x) as Dictionary)["ok"]) else 1
	_gate("CR10", bad == 4, tag + ": planted: four malformed shelves are refused", "%d of 4" % bad)
	# Years pass until the writer is dead.
	var years := 0
	while years < 80 and (ch.call(&"get_notables", 0) as Array).any(func(n: Dictionary) -> bool: return int(n["id"]) == int(first["id"])):
		ch.call(&"run_years", 4)
		years += 4
	var d := s.build_chronicle_book(0, sid)
	var hands := ChroniclerShelf.hands_for(d, 0, s)
	var now: Dictionary = hands[0]["writer"]
	var living := (ch.call(&"get_notables", 0) as Array).any(func(n: Dictionary) -> bool: return int(n["id"]) == int(now["id"]))
	_gate("CR9", int(now["id"]) != int(first["id"]) and living and String(now["before"]) == String(first["name"]) and String(hands[0]["preface"]).contains(String(first["name"])),
		tag + ": the writer dies and another takes over, and says so", "%s, then after %d years %s: “%s”" % [first["name"], years, now["name"], hands[0]["preface"]])
	_gate("CR10", hands.size() == 2 and RealmRng.hash_variant(shelf.tellings_of(0, sid)[0]) == read0, tag + ": the bought book still reads as it did on the day it was bought")
	_gate("CR10", not ChroniclerShelf.offer(s, 0).is_empty(), tag + ": after all those years there is a newer book to be had")
