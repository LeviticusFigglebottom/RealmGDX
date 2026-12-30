extends SceneTree
## Cloud MQ: one kind of notice, several stories (data/pleas/pleas.json `causes`), without a world. (Played for a month, the same
## sentence opened every feud: "That strip by the wall was my grandfather's" on days 2, 12 and 22.)
##   PS1  in every theme each kind he meets as a card has three stories, each with its own notice, people's words, ways, ends and town's
##        talk, and no word of them stands where the scene has no place for it; PLANTED: a way nobody has, a story nobody speaks of
##   PS2  each story's words are whole, not too long, say the same prices as the scene's own, open differently, and none speaks of
##        another story's cause; PLANTED: an end left in the words of the scene's own story is named
##   PS3  thirty notices of a kind, one after the other, the book saved and read back between any two: no story comes again while
##        another is left; the same with and without the saves; PLANTED: a book that forgets what he met
##   PS4  a notice he only read is known to him; one that hangs is not told by a second; two players have each their own
##   PS5  a save from before this: its people keep the words they had, those count as met; nonsense in a save is dropped; it stays small
##   PS6  whoever asks knows it is not his first: nothing at the first, one line from the second on, by turns, once
##   godot --headless --path game --script res://tests/pleas/test_plea_stories.gd [-- words]   (prints every sentence)

const KINDS: Array[String] = ["debt", "feud", "missing_person", "caravan_missing", "threat", "threat_wolves", "lost_item", "ambition_blocked"]
const MONEY: Array[String] = ["sum", "pay", "cost", "worth", "share", "give"]
const LONGEST := 420
## What only that story speaks of: no other story of the kind may.
const TELLS := {
	"fantasy": {
		"debt": {"loom": ["loom", "cow", "calf", "seed"], "horse": ["horse", "bridge", "ford", "cart"], "roof": ["roof", "leak", "ladder", "straw"]},
		"feud": {"strip": ["strip", "stone", "geese", "grass", "fence"], "well": ["the well", "lock", "bucket", "drink"], "dowry": ["bed", "dowry", "sister", "marriage", "wedding"]},
		"missing_person": {"lamp": ["lamp", "soup", "dice", "crow"], "wedding": ["wedding", "married", "cake", "fiddler", "list"], "salt": ["salt", "hurry", "hurrying", "sack"]},
		"caravan_missing": {"late": ["mice", "hat"], "wager": ["bet", "drinks", "wins"], "father": ["father", "old man", "chair"]},
		"threat": {"hungry": ["we want to eat", "smoke again", "gate and none"], "unpaid": ["soldiers", "coat", "wages", "months"], "baker": ["baker", "tax", "loaf", "waved"]},
		"threat_wolves": {"seven": ["seven", "a dog", "noon"], "reared": ["reared", "stove", "whistles", "whistled", "friends", "when it is called"], "everybodys": ["everybody's", "duchess", "door", "names", "nine"]},
		"lost_item": {"mother": ["mother", "tray", "sill", "dance"], "brother": ["brother", "cards", "boy", "hens"], "minded": ["neighbour", "slate", "jam", "minding", "somebody else"]},
		"ambition_blocked": {"mill": ["mill", "wheel", "lease"], "boat": ["boat", "aunt", "knot", "fish"], "cake": ["cake", "recipe", "nan", "oven"]},
	},
	"prehistoric": {
		"debt": {"loom": ["hide-frame", "good fur", "scrape", "the dog died"], "horse": ["grey", "crossing", "shallows", "sledge"], "roof": ["roof", "leak", "lacing", "owls"]},
		"feud": {"strip": ["strip", "stake", "dogs", "grass"], "well": ["spring", "boulder", "antler", "drink"], "dowry": ["bearskin", "bride-gift", "sister", "joining"]},
		"missing_person": {"lamp": ["broth", "knucklebones", "crow", "the weather"], "wedding": ["feast", "feathers", "honeycomb", "drummer"], "salt": ["salt", "hurry", "hurrying"]},
		"caravan_missing": {"late": ["mice", "beads", "birch"], "wager": ["bet", "wins"], "father": ["father", "old man", "bearskin"]},
		"threat": {"hungry": ["we want to eat", "smoke again", "none for the trail"], "unpaid": ["paint", "eleven moons", "sinew", "another chief's lodge"], "baker": ["smoker", "waved", "fish"]},
		"threat_wolves": {"seven": ["seven", "a dog"], "reared": ["reared", "whistles", "whistled", "friends", "when it is called"], "everybodys": ["everybody's herd", "grumble", "names", "nine"]},
		"lost_item": {"mother": ["mother", "drums", "chip"], "brother": ["brother", "knucklebones", "boy"], "minded": ["neighbour", "berry-drink", "minding", "somebody else"]},
		"ambition_blocked": {"mill": ["weir", "stakes"], "boat": ["canoe", "aunt", "knot"], "cake": ["cake", "grandmother", "bowl"]},
	},
}
## Things nobody has in the second theme.
const NOT_THERE: Array[String] = ["horse", "loom", "mill", "wagon", "copper", "reeve", "ledger", "smith", "axle", "sheep", "pedlar", "calf", "geese", "purse", "wage", "temple", "church", "coin",
	"soldier", "tax", "baker", "bread", "loaf", "window", "kitchen", "stove", "cart", "letter", "recipe", "fiddler", "wedding", "cards", "boat", "ledger", "chest", "yard", "gate", "street", "gold", "market", "bar", "watch"]

var _failed := 0
var _checks := 0


func _ok(id: String, cond: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	_failed += int(not cond)
	print("%s %s %s -- %s" % ["PASS" if cond else "FAIL", id, what, str(detail).left(1500)])


func _initialize() -> void:
	for th: String in TELLS:
		ThemeData.set_active(th)
		DataPacks.set_active_theme(th)
		_sound(th)
		_words(th)
	ThemeData.set_active("fantasy")
	DataPacks.set_active_theme("fantasy")
	_draws()
	_read_and_hanging()
	_old_saves()
	_knows_him()
	print("PLEA STORIES: %d/%d passed" % [_checks - _failed, _checks])
	quit(_failed)


## One notice of `kind` put before the town, made to a run.
func _begin(b: PleaBook, kind: String, n: int, slot := 0, sd := 11) -> Dictionary:
	var wolves := kind == "threat_wolves"
	return b.begin(slot, {"quest_id": "q_%s_%d" % [kind, n], "situation_kind": "threat" if wolves else kind, "settlement_id": 77, "surfaces": {"title": "A Title"}},
		{"seed": sd, "day": n * 10, "subkind": int(wolves), "names": {"giver": "Hobb", "s0": "Alden", "s1": "Wynn"}, "ids": {}, "origin": "Fenarfell", "good": "grain", "item": "a tin ring",
		"place": "Belorgard", "urgency": 0.5})


# ------------------------------------------------------------------ the data

func _sound(th: String) -> void:
	var d := PleaBook.data()
	var faults: Array = PleaBook.validate(d, StoryEngine.anchors())
	for k: String in KINDS:
		var all := PleaBook.causes(k)
		if all != Array((TELLS[th][k] as Dictionary).keys(), TYPE_STRING, "", null):
			faults.append("%s has %s" % [k, all])
	var bad: Dictionary = d.duplicate(true)
	bad["kinds"]["feud"]["causes"]["well"]["ways"]["dig"] = {"text": "You dig."}
	bad["kinds"]["debt"]["causes"]["roof"].erase("left")
	var seen := PleaBook.validate(bad, StoryEngine.anchors())
	_ok("PS1", faults.is_empty() and seen.any(func(e: String) -> bool: return e.contains("feud/well") and e.contains("dig")) and seen.any(func(e: String) -> bool: return e.contains("debt/roof")),
		th + ": three stories a kind, every word in its place; planted ones are named", [faults, seen])


## Every sentence of `scene` told as `cause`, filled, by where it stands.
func _all_words(scene: String, cause: String) -> Dictionary:
	var out := {}
	var def := PleaBook.told_def(scene, cause)
	for vr: String in def.get("variants", [""]):
		var r := {}
		for n in 60:                                       # who stands in the way is drawn
			r = _begin(PleaBook.new(), scene, n)
			if String(r["variant"]) == vr:
				break
		r["cause"] = cause
		r["state"] = "asked"
		var at := vr + "/"
		out[at + "notice"] = PleaBook.fill(r, def["notice"])
		for role: String in r["people"]:
			out[at + "says/" + role] = PleaBook.says(r, role)
			for m: String in (def["says"][role] as Dictionary).get("if", {}):
				out[at + "says/%s/%s" % [role, m]] = PleaBook.fill(r, def["says"][role]["if"][m])
		for i in (def["goal"] as Array).size():
			if (r["people"] as Dictionary).has(String(def["goal"][i]["who"])):
				out[at + "goal/%d" % i] = PleaBook.fill(r, def["goal"][i]["why"])
		for w: Dictionary in def["ways"]:
			if String(w.get("variant", vr)) != vr:
				continue
			for f: String in ["label", "hint", "text", "locked"]:
				if String(w.get(f, "")) != "":
					out[at + "ways/%s/%s" % [w["id"], f]] = PleaBook.fill(r, w[f])
			var e := String((w.get("fight", {}) as Dictionary).get("won", w.get("end", "")))
			if e != "":
				_end_words(out, r, def, e, at)
		if (def["ends"] as Dictionary).has("other"):
			_end_words(out, r, def, "other", at)
		var a := PleaBook.args(r)
		a.merge({"by": "the reeve's men", "By": "The reeve's men"} if ThemeData.active_id() == "fantasy" else {"by": "the chief's spears", "By": "The chief's spears"})
		for how: String in (def["causes"].get(cause, {}) as Dictionary).get("left", PleaBook.data()["left"][scene]):
			var pair: Array = (def["causes"].get(cause, {}) as Dictionary).get("left", PleaBook.data()["left"][scene])[how]
			for i in pair.size():
				out[at + "left/%s/%d" % [how, i]] = String(pair[i]).format(a)
	return out


func _end_words(out: Dictionary, r: Dictionary, def: Dictionary, e: String, at: String) -> void:
	var ed: Dictionary = def["ends"][e]
	out[at + "ends/%s/sum" % e] = PleaBook.fill(r, ed["sum"])
	var a: Dictionary = ed["after"]
	for one: Dictionary in ([a["yes"], a["no"]] if a.has("p") else [a]):
		var bodies: Array = (one.get("if", {}) as Dictionary).values() + ([one["body"]] if one.has("body") else [])
		for i in bodies.size():
			out[at + "ends/%s/after/%s/%d" % [e, one["who"], i]] = PleaBook.fill(r, String(bodies[i]).replace("{give}", VoiceWords.money(int(one.get("give", 0)))))
		for w: Dictionary in one.get("ways", []):
			for f: String in ["label", "hint", "text"]:
				out[at + "ends/%s/after/%s/%s" % [e, w["id"], f]] = PleaBook.fill(r, w[f])


static func _speaks_of(text: String, tells: Array) -> String:
	for t: String in tells:
		if RegEx.create_from_string("(?i)\\b%s\\b" % t).search(text) != null:
			return t
	return ""


static func _prices(text: String) -> Array:
	return MONEY.filter(func(m: String) -> bool: return text.contains("{%s}" % m))


## What is wrong with the words of `scene`'s stories.
func _faults(th: String, scene: String) -> Array:
	var bad: Array = []
	var tells: Dictionary = TELLS[th][scene]
	var openings := {}
	var own := PleaBook.told_def(scene, "")
	for c: String in PleaBook.causes(scene):
		var def := PleaBook.told_def(scene, c)
		var all := _all_words(scene, c)
		for at: String in all:
			var t := String(all[at])
			if t.contains("{") or t.contains("}") or t.length() > LONGEST or t.contains("  ") or (at.ends_with("/1") and at.contains("/left/") and ("Wilmot: " + t).length() > 58):
				bad.append("%s/%s %s: %s" % [scene, c, at, t])
			for other: String in tells:
				var x := _speaks_of(t, tells[other]) if other != c else ""
				if x != "":
					bad.append("%s/%s %s speaks of '%s' (%s): %s" % [scene, c, at, x, other, t])
			if th != "fantasy" and c != PleaBook.causes(scene)[0]:
				var x := _speaks_of(t, NOT_THERE + NOT_THERE.map(func(w: String) -> String: return w + "s"))
				if x != "":
					bad.append("%s/%s %s: nobody there has a %s: %s" % [scene, c, at, x, t])
		var first: String = String((def["first"] as Array)[0])
		var vr := String((def.get("variants", [""]) as Array)[0])
		for at: String in ["notice", "says/" + first]:
			if c != PleaBook.causes(scene)[0] and _speaks_of(String(all["%s/%s" % [vr, at]]), tells[c]) == "":
				bad.append("%s/%s %s does not say what it is about" % [scene, c, at])
		for t: String in [all["%s/says/%s" % [vr, first]], all["%s/notice" % vr]]:
			if openings.has(t):
				bad.append("%s/%s opens as another does: %s" % [scene, c, t])
			openings[t] = true
		for i in (def["ways"] as Array).size():
			if _prices(def["ways"][i]["hint"]) != _prices(own["ways"][i]["hint"]):
				bad.append("%s/%s %s: another price than the scene's: %s" % [scene, c, def["ways"][i]["id"], def["ways"][i]["hint"]])
	return bad


func _words(th: String) -> void:
	if "words" in OS.get_cmdline_user_args():              # to read them through as a stranger
		for k: String in KINDS:
			for c: String in PleaBook.causes(k).slice(1):
				print("== %s %s/%s" % [th, k, c])
				var all := _all_words(k, c)
				for at: String in all:
					print("  %s: %s" % [at, all[at]])
	var bad: Array = []
	var n := 0
	for k: String in KINDS:
		bad.append_array(_faults(th, k))
		for c: String in PleaBook.causes(k):
			n += _all_words(k, c).size()
	var def := PleaBook.told_def("feud", "well")
	var keep := String(def["ends"]["peace"]["sum"])
	def["ends"]["peace"]["sum"] = PleaBook.kind_def("feud")["ends"]["peace"]["sum"]
	var seen := _faults(th, "feud")
	def["ends"]["peace"]["sum"] = keep
	_ok("PS2", bad.is_empty() and n > 500 and seen.size() == 1 and String(seen[0]).contains("ends/peace/sum") and _faults(th, "feud").is_empty(),
		"%s: %d sentences, each of its own story; the planted one is named" % [th, n], [bad, seen])


# ------------------------------------------------------------------ which story

## The stories of `many` notices of `kind`, each met before the next is posted; with `saves` the book goes through JSON between any two.
func _month(kind: String, sd: int, many: int, saves: bool) -> Array:
	var b := PleaBook.new()
	var out: Array = []
	for n in many:
		var r := _begin(b, kind, n, 0, sd)
		out.append(r["cause"])
		if saves:
			var next := PleaBook.new()
			next.from_dict(0, JSON.parse_string(JSON.stringify(b.to_dict(0))))
			b = next
			r = b.run_of(0, String(r["qid"]))
		b.meets(0, r)
		r["state"] = "said"
		if saves:
			var next := PleaBook.new()
			next.from_dict(0, JSON.parse_string(JSON.stringify(b.to_dict(0))))
			b = next
	return out


## Where in `told` a story came again while another was left: within three of them, or twice running.
static func _again_too_soon(told: Array, of: int) -> Array:
	var bad: Array = []
	var had: Array = []
	for i in told.size():
		if told[i] in had:
			bad.append(i)
		had.append(told[i])
		if had.size() >= of:
			had = [told[i]]
	return bad


func _draws() -> void:
	var bad: Array = []
	var orders := {}
	for k: String in KINDS:
		for sd in [1, 2, 3, 7, 11, 42]:
			var plain := _month(k, sd, 30, false)
			var saved := _month(k, sd, 30, true)
			orders[str(plain.slice(0, 6))] = true
			var soon := _again_too_soon(saved, PleaBook.causes(k).size())
			if plain != saved or not soon.is_empty() or _month(k, sd, 30, true) != saved:
				bad.append([k, sd, soon, plain.slice(0, 8), saved.slice(0, 8)])
	PleaBook.planted_forgets = true
	var planted := _again_too_soon(_month("feud", 2, 30, true), 3)
	PleaBook.planted_forgets = false
	_ok("PS3", bad.is_empty() and orders.size() > 3 and not planted.is_empty(), "no story again while another is left, saves or none; planted: it forgets, and is caught", [bad, orders.size(), planted])


func _read_and_hanging() -> void:
	var wrong: Array = []
	for sd in 40:
		var b := PleaBook.new()
		var one := _begin(b, "debt", 1, 0, sd)
		b.saw(0, String(one["qid"]))                       # read on the board, never spoken with
		one["state"] = "lapsed"
		var two := _begin(b, "debt", 2, 0, sd)             # hangs, unread
		var three := _begin(b, "debt", 3, 0, sd)
		if one["cause"] == two["cause"] or two["cause"] == three["cause"] or one["cause"] == three["cause"]:
			wrong.append([sd, one["cause"], two["cause"], three["cause"]])
		if not (b.met_of(1, "debt")["round"] as Array).is_empty() or b.met_of(0, "debt") != {"n": 0, "round": [one["cause"]]}:
			wrong.append([sd, b.met_of(0, "debt"), b.met_of(1, "debt")])
		if b.notice_of(0, String(two["qid"])) == "" or b.notice_of(0, String(one["qid"])) != "":
			wrong.append([sd, "what the board says"])
	_ok("PS4", wrong.is_empty(), "a notice read is known, one that hangs is not told twice, a second player has met nothing", wrong)


func _old_saves() -> void:
	var b := PleaBook.new()
	var r := _begin(b, "feud", 1)
	b.meets(0, r)
	var old: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict(0)))
	old.erase("met")
	for f: String in ["cause", "nth"]:
		(old["runs"][r["qid"]] as Dictionary).erase(f)
	var wrong: Array = []
	for sd in 30:
		var c := PleaBook.new()
		var got := c.from_dict(0, old)
		var was := c.run_of(0, String(r["qid"]))
		var next := _begin(c, "feud", 2, 0, sd)
		if not bool(got["ok"]) or was.is_empty() or not PleaBook.says(was, "a").contains("strip") or c.met_of(0, "feud") != {"n": 1, "round": ["strip"]} or next["cause"] == "strip" \
				or PleaBook.run_def(was) != PleaBook.kind_def("feud"):
			wrong.append([sd, got, c.met_of(0, "feud"), next.get("cause", "")])
	var odd: Dictionary = JSON.parse_string(JSON.stringify(b.to_dict(0)))
	odd["met"] = {"feud": {"n": -4, "round": ["well", "no such story", 7]}, "no such scene": {"n": 1, "round": []}, "debt": 3}
	odd["runs"][r["qid"]]["cause"] = "no such story"
	var o := PleaBook.new()
	o.from_dict(0, odd)
	var kept: Dictionary = o.to_dict(0)["met"]
	var big := PleaBook.new()
	for n in 200:
		for k: String in KINDS:
			var x := _begin(big, k, n)
			big.meets(0, x)
			x["state"] = "said"
	var size := JSON.stringify(big.to_dict(0)["met"]).length()
	_ok("PS5", wrong.is_empty() and kept == {"feud": {"n": 0, "round": ["well"]}} and PleaBook.says(o.run_of(0, String(r["qid"])), "a").contains("strip") and size < 600,
		"an old save keeps its words and counts them as met; nonsense is dropped; 1600 meetings are %d letters" % size, [wrong, kept])


func _knows_him() -> void:
	var wrong: Array = []
	for k: String in KINDS:
		var b := PleaBook.new()
		var said: Array = []
		for n in 6:
			var r := _begin(b, k, n)
			if PleaBook.again_line(r) != "":
				wrong.append([k, n, "before he has met them"])
			if not b.meets(0, r) or b.meets(0, r):
				wrong.append([k, n, "a meeting is one"])
			said.append(PleaBook.again_line(r))
			r["state"] = "said"
		if said[0] != "" or said.slice(1).has("") or _twice_running(said) or said.any(func(t: String) -> bool: return t.contains("{") or t.length() > 110) or said.slice(1, 5).any(func(t: String) -> bool: return said.count(t) != (2 if t == said[1] else 1)):
			wrong.append([k, said])
	_ok("PS6", wrong.is_empty(), "nothing at the first, then a line, another each time", wrong)


static func _twice_running(xs: Array) -> bool:
	return range(1, xs.size()).any(func(i: int) -> bool: return xs[i] == xs[i - 1])
