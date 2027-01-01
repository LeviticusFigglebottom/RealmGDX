class_name HomeCast
extends RefCounted
## Who holds the posts of the home town. The hand-written people of Belorgard belong to the journey begun the preset way (the
## guided beginning in its own town). In every other journey (somebody's life taken over, a hero of one's own under another way
## to begin, another start time, another world) the same posts are held by people of that world: names by the town's own culture,
## natures, kin, friends and rivals of their own. Drawn once when the journey begins and kept in it (`journey["home_cast"]`);
## a journey without that record, and so every save from before, has the hand-written people to the letter.
##
## A post's KEY stays ("orin_forge" keeps the forge, whoever that is: the rule of TownLives), so scenes, schedules, stalls and
## saves go on by key. Whoever needs a post asks `key_of(office)`; whoever needs its holder asks `of_office(office)`. Both are the
## one seam for a town that answers with other holders (docs/cloud/HOME_ANYWHERE.md, step 2).
##
## Static like RoomsSwitch: one journey is played at a time, and tables built off the session ask here.

const ValleyNames := preload("res://people/valley_names.gd")
const QuestNames := preload("res://quests/quest_names.gd")
const DOC := "home_cast"
const KEY := "home_cast"
const DEFAULT_PRESET := "old_empire"
const DEFAULT_JUMP := 2
## Rules that are another start time.
const TIME_RULES := ["history.epoch_years", "history.start_mode"]

## Off until what they read and say is theirs too (never half a cast). Tests set it.
static var new_journeys := false
## The record of the journey being played, {} with the hand-written people.
static var _now: Dictionary = {}
static var _pools: Dictionary = {}             # name_pool
static var _firsts: Dictionary = {}

## Tests only, the planted fault: one post keeps its hand-written holder.
static var planted_keeps := ""
## Tests only: a journey without a record leaves the one before it in play.
static var planted_stays := false


static func cfg() -> Dictionary:
	return AiData.load_doc(DOC)


static func play(journey: Dictionary) -> void:
	if planted_stays and not journey.has(KEY):
		return
	var r: Variant = journey.get(KEY)
	_now = r as Dictionary if r is Dictionary else {}
	_pools = {}
	_firsts = {}
	_learn()


## Whether the posts are held by this world's own people.
static func on() -> bool:
	return not _now.is_empty()


static func key_of(office: String) -> String:
	return String(((cfg()["offices"] as Dictionary).get(office, {}) as Dictionary).get("key", ""))


## {name, speaker, first, sex} of who held `key`'s post when the journey began; {} with the hand-written people.
static func holder(key: String) -> Dictionary:
	return (_now.get("people", {}) as Dictionary).get(key, {})


static func of_office(office: String) -> Dictionary:
	return holder(key_of(office))


## True for the journey the hand-written people belong to: the guided beginning, or none chosen (it asks the road on arrival),
## as oneself, in the town of its own, at its own time, in its own world.
static func preset_way(opts: Dictionary, preset: String, own_rules: Dictionary) -> bool:
	var exp: Dictionary = opts["experience"] if opts.get("experience") is Dictionary else {}
	var bg: Dictionary = opts["background"] if opts.get("background") is Dictionary else {}
	var way := String(exp.get("id", ""))
	if not way in ["", "guided"] or int(opts.get("adopt_person", 0)) > 0 or bool(bg.get("takeover", false)):
		return false
	if preset != DEFAULT_PRESET or TIME_RULES.any(func(k: String) -> bool: return own_rules.has(k)):
		return false
	return String(own_rules.get("start.place", JourneyPlaces.HUB)) == JourneyPlaces.HUB


## At the start of a new journey: draws the cast into `journey` when it is not the preset's, and plays it.
static func begin(journey: Dictionary, opts: Dictionary, preset: String, own_rules: Dictionary, seed: int, culture: String, town: String) -> void:
	if new_journeys and not preset_way(opts, preset, own_rules) and not _theme_has_own():
		journey[KEY] = draw(seed, culture, town)
	play(journey)


## A theme with a cast of its own (people/names.json `cast`) names these posts itself.
static func _theme_has_own() -> bool:
	return FileAccess.file_exists(DataRoot.path(ThemeData.resolve_rel("people/names.json"))) \
		and not (ThemeData.table("people/names.json").get("cast", {}) as Dictionary).is_empty()


# ------------------------------------------------------------------ the draw

static func _draw(seed: int, what: String, i: int, lo: int, hi: int) -> int:
	return RealmRng.draw_int_range(seed, AiData.key_id("home_cast:" + what), RealmRng.STREAM_GEN_NAME, i, 0, lo, hi)


## The whole record, the same on every run of this world: {v, culture, town, people, ties}. Two worlds of one seed have towns of
## different names, and other people in them.
static func draw(world_seed: int, culture: String, town: String) -> Dictionary:
	var doc := cfg()
	var seed := world_seed ^ (AiData.key_id("home_cast:town:" + town) & 0x7fffffff)
	var offices: Dictionary = doc["offices"]
	var keys: Array = []
	for o: String in offices:
		keys.append(String((offices[o] as Dictionary)["key"]))
	var ties := _ties(seed, keys.filter(func(k: String) -> bool: return not k in (doc["no_ties"] as Array)), doc)
	var family := {}                       # kin share one
	for t: Array in ties:
		if "kin" in (t[4] as Array):
			family[String(t[0])] = String(t[1]) if not family.has(t[1]) else String(family[t[1]])
	var used := {}
	for first: String in ValleyNames.hand_first_names():
		used[first] = true                 # nobody is taken for one of the preset's people
	for o: Dictionary in (doc["others"] as Dictionary)["people"]:
		used[ValleyNames.first_of(String(o["name"]))] = true
	var people := {}
	for o: String in offices:
		var row: Dictionary = offices[o]
		var key := String(row["key"])
		if key == planted_keeps:
			continue
		var sex := "f" if _draw(seed, "sex:" + key, 0, 0, 1) == 0 else "m"
		var h := _unused(seed, culture, "home:" + key, sex, used)
		var first := String(h["first"])
		used[first] = true
		var head := String(family.get(key, ""))
		var sur := String(h["name"]).substr(first.length() + 1)
		if head != "":
			sur = String((people[head] as Dictionary)["family"]) if people.has(head) else sur
		var title := String((row.get("title", {}) as Dictionary).get(sex, ""))
		var who := {"first": first, "family": sur, "sex": sex, "speaker": "%s %s" % [first, sur]}
		if String(row.get("style", "")) == "ser":
			who["speaker"] = "%s %s" % [title, first]
			who["name"] = "%s %s of %s" % [title, first, town]
		else:
			who["name"] = ("%s %s" % [title, who["speaker"]]).strip_edges()
		people[key] = who
	for o: Dictionary in (doc["others"] as Dictionary)["people"]:
		var k2 := "other:" + String(o["id"])
		var h2 := _unused(seed, culture, "home:" + k2, String(o["sex"]), used)
		used[String(h2["first"])] = true
		people[k2] = {"first": h2["first"], "family": String(h2["name"]).substr(String(h2["first"]).length() + 1), "sex": o["sex"],
			"speaker": h2["name"], "name": _as_written(String(o["name"]), h2)}
	# The head of a house may come after the kin in the list: the kin takes that name now.
	for key: String in family:
		var k: Dictionary = people.get(key, {})
		var of: Dictionary = people.get(String(family[key]), {})
		if k.is_empty() or of.is_empty() or String(k["family"]) == String(of["family"]):
			continue
		for f: String in ["speaker", "name"]:
			k[f] = String(k[f]).trim_suffix(String(k["family"])) + String(of["family"])
		k["family"] = of["family"]
	return {"v": 1, "seed": str(seed), "culture": culture, "town": town, "people": people, "ties": ties, "inn": _inn(seed)}


## {name, first} whose first name nobody of `used` has. A people with few given names calls the rest by a family's (the
## empire has some twenty for its men), and a woman whose family gives her her own name takes another family's beside it.
static func _unused(seed: int, culture: String, post: String, sex: String, used: Dictionary) -> Dictionary:
	for attempt in 48:
		var h := AwayTown.holder(seed, 0, culture, post, sex, attempt)
		var first := String(h["first"])
		var last := String(h["name"]).substr(first.length() + 1)
		if used.has(first):
			if attempt < 24:
				continue
			first = last
		if first == last or attempt >= 24:
			last = SettlementPeople._name(culture, "family", seed, AiData.key_id("%s:%d" % [post, 1000 + attempt])).replace("~", "")
		if first.left(4) != last.left(4) and not used.has(first) and not _hand_family(" " + last) and not _hand_family(" " + first):
			return {"name": "%s %s" % [first, last], "first": first}
	return AwayTown.holder(seed, 0, culture, post, sex, 0)


## A name of the same make as the written one: "Ser Alden of Oakhaven" -> "Ser Torvi of Oakhaven", "Wilkin" -> "Eskil",
## "Red Marek" -> "Red Hauk", "Bram Ironheel" -> given and family name.
static func _as_written(written: String, h: Dictionary) -> String:
	var first := ValleyNames.first_of(written)
	var at := written.find(first)
	var head := written.left(at)
	var tail := written.substr(at + first.length())
	if tail == "" or tail.begins_with(" of ") or tail.begins_with(" the "):
		return head + String(h["first"]) + tail
	return head + String(h["name"])


## A figure of a tale or a task, written for every world alike ("Old Fennick", "Ede Vorrel"): of this town's people in a journey
## with a cast, of the same make and sex. Who goes by a byname alone ("The Widow Crane") keeps it.
static func figure_name(written: String) -> String:
	if not on() or written.begins_with("The "):
		return written
	var doc: Dictionary = cfg()["figures"]
	var words := written.split(" ")
	var i := 0
	while i < words.size() - 1 and words[i] in ((doc["f"] as Array) + (doc["m"] as Array) + (doc["any"] as Array)):
		i += 1
	var first := words[i]
	var f := (i > 0 and words[i - 1] in (doc["f"] as Array)) or words[0] in (doc["f"] as Array) or first in (doc["women"] as Array)
	var used := {}
	for n: String in first_names():
		used[n] = true
	for n: String in ValleyNames.hand_first_names():
		used[n] = true
	var h := _unused(int(String(_now["seed"])), String(_now["culture"]), "figure:" + written, "f" if f else "m", used)
	var head := " ".join(words.slice(0, i))
	var tail := " ".join(words.slice(i + 1))
	var whole := String(h["first"]) + (" " + tail if tail.begins_with("of ") or tail.begins_with("the ") else String(h["name"]).substr(String(h["first"]).length()) if tail != "" else "")
	return (head + " " + whole).strip_edges()


## The inn's own name, of the names the theme gives its meeting houses ("Copper Kettle").
static func _inn(seed: int) -> String:
	var pool: Array = QuestNames.meeting_house_names_bare().filter(func(n: Variant) -> bool: return String(n) != HAND_INN)
	return String(pool[_draw(seed, "inn", 0, 0, pool.size() - 1)]) if not pool.is_empty() else ""


## First name -> full name of every written person of the town, and of this journey's own in their place.
static func first_names() -> Dictionary:
	if not on():
		return ValleyNames.hand_first_names()
	if _firsts.is_empty():
		var out := {}
		for key: String in _now["people"]:
			out[String(_now["people"][key]["first"])] = _now["people"][key]["name"]
		_firsts = out
	return _firsts


## Two dozen names of this town's people for who comes after them: "m", "f", or "family".
static func name_pool(kind: String) -> Array:
	var got: Variant = _pools.get(kind)
	if got is Array:
		return got
	var out: Array = []
	for i in 60:
		var h := AwayTown.holder(int(String(_now["seed"])), 0, String(_now["culture"]), "heir:%d" % i, "f" if kind == "f" else "m", 0)
		var nm := String(h["first"]) if kind != "family" else String(h["name"]).substr(String(h["first"]).length() + 1)
		if not nm in out and not ValleyNames.hand_first_names().has(nm) and not _hand_family(" " + nm):
			out.append(nm)
		if out.size() >= 24:
			break
	_pools[kind] = out
	return out


static func _hand_family(full: String) -> bool:
	var last := full.get_slice(" ", full.get_slice_count(" ") - 1)
	return (ValleyNames.canon().get("people", []) as Array).any(func(p: Variant) -> bool: return String(p).ends_with(" " + last))


## Whether the written errand `id` is one of this journey's: all of them in the preset's, and a pack's own always.
static func plays(id: String) -> bool:
	var rule: Dictionary = cfg()["errands"]
	var ids: Array = rule["written"]
	if not on() or not id in ids:
		return true
	var could: Array = ids.filter(func(x: String) -> bool:
		var two: Array = (rule["not_kin"] as Dictionary).get(x, [])
		return two.is_empty() or holder(String(two[0])).get("family") != holder(String(two[1])).get("family"))
	could.sort_custom(func(a: String, b: String) -> bool:
		return _draw(int(String(_now["seed"])), "errand:" + a, 0, 0, 1 << 30) < _draw(int(String(_now["seed"])), "errand:" + b, 0, 0, 1 << 30))
	return id in could.slice(0, int(rule["of_ten"]))


## What lies between the two, as a townsman tells it; "" where the tie came with the work, or in the preset's town.
static func reason(key_a: String, key_b: String) -> String:
	for t: Array in _now.get("ties", []):
		if t[0] == key_a and t[1] == key_b and t.size() > 5:
			var w: Array = t[5]
			var lines: Array = (cfg()["reasons"] as Dictionary)[w[0]]
			return String(lines[int(w[1]) % lines.size()]).format({"a": holder(String(w[2]))["first"], "b": holder(String(w[3]))["first"]})
	return ""


## Rows as `relationships` of valley_cast.json: [from, to, opinion, familiarity, bonds], both ways.
static func _ties(seed: int, keys: Array, doc: Dictionary) -> Array:
	var rule: Dictionary = doc["ties"]
	var no_kin: Array = doc["no_kin"]
	var out: Array = []
	var met := {}
	for f: Array in doc["fixed"]:
		met["%s>%s" % f] = true
		met["%s>%s" % [f[1], f[0]]] = true
	var i := 0
	var told_of := {}
	var kin := {}
	for kind: String in ["kin", "rival", "friend"]:
		var span: Array = rule[kind + "_opinion"]
		var left := int(rule[kind])
		var pool: Array = keys.filter(func(k: String) -> bool: return not (kind == "kin" and k in no_kin))
		while left > 0 and i < 400:
			i += 1
			var a := String(pool[_draw(seed, "tie_a", i, 0, pool.size() - 1)])
			var b := String(pool[_draw(seed, "tie_b", i, 0, pool.size() - 1)])
			if a == b or met.has("%s>%s" % [a, b]) or (kind == "kin" and (kin.has(a) or kin.has(b))):
				continue
			met["%s>%s" % [a, b]] = true
			met["%s>%s" % [b, a]] = true
			if kind == "kin":
				kin[a] = true
				kin[b] = true
			var bonds: Array = [kind] if kind != "friend" else []
			var why: Array = (doc["reasons"] as Dictionary)[kind]
			var w := _draw(seed, "tie_why", i, 0, why.size() - 1)
			for _try in why.size():            # each once in a town, while there are any left
				if not told_of.has("%s%d" % [kind, w]):
					break
				w = (w + 1) % why.size()
			told_of["%s%d" % [kind, w]] = true
			for pair: Array in [[a, b], [b, a]]:
				out.append([pair[0], pair[1], _draw(seed, "tie_op", out.size(), int(span[0]), int(span[1])), 230 if kind == "kin" else 205, bonds, [kind, w, a, b]])
			left -= 1
	return out


# ------------------------------------------------------------------ into the tables

## The valley's store seed (valley_cast.json, flagon_house.json) with this journey's people; itself with the preset's.
## `with_ties`: the drawn ties stand in place of the written ones (the town's own file); otherwise the written ones are left out.
static func cast_doc(doc: Dictionary, seed: int, with_ties: bool) -> Dictionary:
	if not on():
		return doc
	var c := doc.duplicate(true)
	var quirks: Array = cfg()["quirks"]
	for p: Dictionary in c.get("people", []):
		var key := String(p["key"])
		var h := holder(key)
		if h.is_empty():
			continue
		p["name"] = h["name"]
		p["first"] = h["first"]
		p["sex"] = h["sex"]
		var tr: Array = []
		for i in 8:                        # half the work's, half their own
			tr.append((int((p["traits"] as Array)[i]) + _draw(seed, "trait:" + key, i, -60, 70)) / 2)
		p["traits"] = tr
		p["quirks"] = [quirks[_draw(seed, "quirk:" + key, 0, 0, quirks.size() - 1)]]
	for q: Dictionary in c.get("places", []):
		q["name"] = told(String(q["name"]))
	var known := {}
	for p: Dictionary in c.get("people", []):
		known[String(p["key"])] = true
	var keep: Array = []
	for f: Array in cfg()["fixed"]:
		keep.append("%s>%s" % f)
	var rel: Array = (c.get("relationships", []) as Array).filter(func(r: Array) -> bool: return "%s>%s" % [r[0], r[1]] in keep)
	for t: Array in _now.get("ties", []):
		# A tie to somebody of the other file is laid by the file that comes second (ValleyPeople.add_house).
		if (known.has(t[0]) and known.has(t[1])) if with_ties else (known.has(t[0]) or known.has(t[1])):
			rel.append(t.duplicate(true))
	c["relationships"] = rel
	if not with_ties:
		c["events"] = []                   # an old matter among the hand-written four is theirs
	return c


## The residents drawn in the town: names, and the look that goes with them.
static func recast(table: ResidentScheduleTable) -> int:
	if table == null or not on():
		return 0
	var n := 0
	for p: Dictionary in table.people:
		var h := holder(String(p["key"]))
		if h.is_empty():
			continue
		p["name"] = h["name"]
		p["speaker"] = h["speaker"]
		p["look"] = dressed(String(p["key"]), p["look"])
		n += 1
	return n


## `look` as this journey's holder of `key` has it.
static func dressed(key: String, look: Dictionary) -> Dictionary:
	var h := holder(key)
	if h.is_empty():
		return look
	var lk := look.duplicate(true)
	lk["sex"] = h["sex"]
	return lk


# ------------------------------------------------------------------ what is said

## The files that name the preset's people to cast them: never re-worded.
const RAW := ["belorgard_residents", "flagon_house", "home_cast", "home_cast_sexes"]
## Family names that are also words or other people's: said alone they are left as they are.
const COMMON := ["Marsh", "Vane", "Reed", "Pike", "Ash", "Barrow", "Harrow", "Ashby", "Crag"]
const HAND_INN := "Sunken Flagon"
const HAND_INN_SHORT := "Flagon"

## Files that are all about one or two of the others: their first names alone are theirs there.
const MORE_DOCS := ["ai/water_craft", "companion_life", "companions"]

static var _re: RegEx = null
static var _re_more: RegEx = null              # the same, with the first names that are theirs in MORE_DOCS only
static var _swap: Dictionary = {}              # the preset's word -> this journey's
static var _docs: Dictionary = {}              # id -> [the document read, the same in this journey's names]
static var _docs_lock := Mutex.new()


## Written words (a template, before its places are filled) with this journey's people where the preset's are named. The
## preset's journey, and words that name nobody, come back as they are.
static func told(text: String, more := false) -> String:
	var re := _re_more if more else _re
	if re == null or text.length() < 3:
		return text
	text = _of_either_sex(text)
	var hits := re.search_all(text)
	if hits.is_empty():
		return text
	var out := ""
	var at := 0
	for m: RegExMatch in hits:
		out += text.substr(at, m.get_start() - at) + String(_swap[m.get_string()])
		at = m.get_end()
	return out + text.substr(at)


const SEXES := "home_cast_sexes"
## Tests only, the planted fault: everybody is he or she as the preset's people are.
static var planted_written_sex := false
static var _sexed: Dictionary = {}             # the written sentence -> the same of these holders
static var _mark: RegEx = null


## `marked` (home_cast_sexes.json) said of holders whose sexes `of` answers by key ("m" or "f").
static func said_of(marked: String, of: Callable) -> String:
	if _mark == null:
		_mark = RegEx.create_from_string("\\[([a-z_0-9]+):([^|\\]]*)\\|([^\\]]*)\\]")
	var out := ""
	var at := 0
	for m: RegExMatch in _mark.search_all(marked):
		out += marked.substr(at, m.get_start() - at) + m.get_string(3 if String(of.call(m.get_string(1))) == "f" else 2)
		at = m.get_end()
	return out + marked.substr(at)


## The sex of the preset's holder of `key`.
static func written_sex(key: String) -> String:
	for o: Dictionary in (cfg()["offices"] as Dictionary).values():
		if o["key"] == key:
			return String(o.get("written", "m"))
	return "m"


static func _learn_sexes() -> void:
	_sexed = {}
	if not on() or planted_written_sex:
		return
	var here := func(key: String) -> String: return String(holder(key).get("sex", written_sex(key)))
	for s: Variant in AiData.load_doc(SEXES).get("sentences", []):
		var was := String((s as Dictionary)["was"]) if s is Dictionary else said_of(String(s), written_sex)
		_sexed[was] = said_of(String((s as Dictionary)["say"]) if s is Dictionary else String(s), here)


## A written sentence about a post's holder, with the he or she of who holds it in this journey. Some are cut out of their
## quotation marks or trimmed before they come here.
static func _of_either_sex(text: String) -> String:
	return String(_sexed.get(text, text))


## A whole data document (or any table of words) told so; kept by `id` while the same document is asked for.
static func told_doc(id: String, doc: Variant) -> Variant:
	if _re == null:
		return doc
	_docs_lock.lock()
	var kept: Variant = _docs.get(id)
	if not (kept is Array) or not is_same((kept as Array)[0], doc):
		kept = [doc, _told_in(doc, id in MORE_DOCS)]
		_docs[id] = kept
	_docs_lock.unlock()
	return (kept as Array)[1]


## A copy of `v`, a table about the companions, told so.
static func told_in(v: Variant) -> Variant:
	return _told_in(v, true) if _re != null else v


static func _told_in(v: Variant, more: bool) -> Variant:
	if v is String:
		return told(v, more)
	if v is Array:
		var a: Array = []
		for x: Variant in v:
			a.append(_told_in(x, more))
		return a
	if v is Dictionary:
		var d := {}
		for k: Variant in v:
			d[k] = _told_in((v as Dictionary)[k], more) if not String(k) in ["doc", "_doc"] else (v as Dictionary)[k]
		return d
	return v


## The names the preset's people go by: {key: [full name, as they are spoken to, first name]}.
static func hand_names() -> Dictionary:
	var out := {}
	for id: String in ["belorgard_residents", "flagon_house"]:
		for r: Dictionary in AiData.load_doc(id).get("residents", []):
			if not r.has("name_pool"):
				out[String(r["key"])] = [String(r["name"]), String(r.get("speaker", r["name"]))]
	for p: Dictionary in (ValleyPeople.D.local(ValleyPeople.CAST) as Dictionary)["people"]:
		if not out.has(String(p["key"])):
			out[String(p["key"])] = [String(p["name"]), String(p["name"])]
	out["maud_harrow"] = ["Maud Harrow", "Maud Harrow"]
	return out


static func _learn() -> void:
	_docs_lock.lock()
	_docs = {}
	_docs_lock.unlock()
	_swap = {}
	_re = null
	_re_more = null
	_learn_sexes()
	if not on():
		return
	var hand := hand_names()
	for key: String in hand:
		var h := holder(key)
		if h.is_empty():
			continue
		var full := String(hand[key][0])
		var spoken := String(hand[key][1])
		var first := ValleyNames.first_of(spoken)
		var last := spoken.get_slice(" ", spoken.get_slice_count(" ") - 1)
		var new_first := String(h["first"])
		var title := String(h["speaker"]).get_slice(" ", 0) if String(h["speaker"]).get_slice_count(" ") > 1 and not String(h["speaker"]).begins_with(new_first) else ""
		_swap[full] = h["name"]
		_swap[spoken] = h["speaker"]
		_swap[first] = new_first
		var old_title := full.get_slice(" ", 0)
		if old_title != first:
			var now := String(h["name"]).get_slice(" ", 0) if String(h["name"]).get_slice(" ", 0) != new_first else ""
			_swap["%s %s" % [old_title, first]] = ("%s %s" % [now, new_first]).strip_edges()
			if last != first:
				_swap["%s %s" % [old_title, last]] = ("%s %s" % [now, h["family"]]).strip_edges()
		if title != "":
			_swap[spoken] = "%s %s" % [title, new_first]
		if last != first and not last in COMMON and last != "Belorgard":
			_swap[last] = h["family"]
	var inn := String(_now.get("inn", ""))
	if inn != "":
		_swap[HAND_INN] = inn
		_swap[HAND_INN.to_upper()] = inn.to_upper()      # (on the signs)
		_swap[HAND_INN_SHORT] = inn.get_slice(" ", inn.get_slice_count(" ") - 1)
	var later: Array = []
	for o: Dictionary in ((cfg()["others"] as Dictionary)["people"] as Array):
		var h := holder("other:" + String(o["id"]))
		if h.is_empty():
			continue
		var first := ValleyNames.first_of(String(o["name"]))
		if first != String(o["name"]):
			_swap[String(o["name"])] = h["name"]
		if bool(o.get("first", false)):
			_swap[first] = h["first"]
		elif bool(o.get("own_docs", false)):
			later.append([first, h["first"]])
	_re = _of_words(_swap.keys())
	for l: Array in later:
		_swap[l[0]] = l[1]
	_re_more = _of_words(_swap.keys())


static func _of_words(words: Array) -> RegEx:
	words.sort_custom(func(a: String, b: String) -> bool: return a.length() > b.length() or (a.length() == b.length() and a < b))
	var re := RegEx.new()
	re.compile("\\b(?:%s)\\b" % "|".join(PackedStringArray(words)))
	return re
