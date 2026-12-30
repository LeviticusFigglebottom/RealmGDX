class_name ChroniclerVoice
extends RefCounted
## How a chronicler tells a Chronicle event (order G025, docs/cloud/mq/CHRONICLERS.md): the same facts in the writer's
## own words. Data: data/themes/<theme>/chronicle/chroniclers.json (read through ThemeData). Stateless; every choice is
## a RealmRng draw on STREAM_CNT_TEXT over (world seed, event, writer), so a page reads the same whenever it is opened.
##
## A writer is a plain Dictionary: {id, name, role, age, home, home_id, realm, realm_name, traits [8], voice, foes [realm
## ids, the bitterest first], town_side}. A row is one annal of ChronicleBook._decorate_event ({id, tick, tag, prose,
## place, realms, importance, worldline, why}).
##
##   tell_rows(rows, writer, ctx, bias)  the rows as this writer has them, in the writer's order (ctx: context())
##   breaks(neutral, told)               what a telling got wrong about the fact ([] = nothing): the tests' judge
##
## Bias lives in choice, weight and words only: which matters come first, which are passed over, the word set, a remark,
## the one who is blamed. Names, places, numbers and outcomes are captured from the neutral sentence and put back whole;
## a telling that lost one falls back to the neutral sentence.

const DATA_REL := "chronicle/chroniclers.json"
const POLES := [["bold", "timid"], ["kind", "cruel"], ["honest", "deceitful"], ["greedy", "generous"],
	["pious", "profane"], ["ambitious", "content"], ["loyal", "fickle"], ["hot", "calm"]]
const LOYAL := 6
const RAIDERS := "raiders"

static var _rx: Dictionary = {}          # pattern -> RegEx


static func data() -> Dictionary:
	return ThemeData.table(DATA_REL)


static func section(name: String) -> Dictionary:
	var v: Variant = data().get(name, {})
	return v if v is Dictionary else {}


static func reg(key: String, dflt: float) -> float:
	return float(section("regulation").get(key, dflt))


static func rx(pattern: String) -> RegEx:
	var r: RegEx = _rx.get(pattern)
	if r == null:
		r = RegEx.create_from_string(pattern)
		_rx[pattern] = r
	return r


# ------------------------------------------------------------------ the writer

## The leaning that rules this person's pen: the trait they show most, with what their trade adds. Ties go to the first
## voice of the table.
static func voice_of(traits: Array, role: String) -> String:
	var best := ""
	var top := -1.0
	var voices := section("voices")
	for id: String in voices.keys():
		var v: Dictionary = voices[id]
		var score := float((v.get("roles", {}) as Dictionary).get(role, 0.0))
		for pole: String in (v.get("poles", {}) as Dictionary).keys():
			score += maxf(0.0, float(pole_value(traits, pole))) * float(v["poles"][pole])
		if score > top:
			top = score
			best = id
	return best


static func pole_value(traits: Array, pole: String) -> int:
	for i in mini(traits.size(), POLES.size()):
		if POLES[i][0] == pole:
			return int(traits[i])
		if POLES[i][1] == pole:
			return -int(traits[i])
	return 0


## How hard the writer leans at all: the strongest trait, between the data's floor and cap.
static func temper(writer: Dictionary) -> float:
	var top := 0
	for t: Variant in writer.get("traits", []):
		top = maxi(top, absi(int(t)))
	return minf(reg("temper_cap", 1.25), reg("temper_floor", 0.85) + float(top) / reg("temper_full", 120.0))


# ------------------------------------------------------------------ sides

## What the telling needs to know of the world: realm names, who holds which town, the seed.
static func context(settlements: Array, realms: Array, world_seed: int, focus_id: int) -> Dictionary:
	var rn: Dictionary = {}
	var names: Dictionary = {}
	for r: Dictionary in realms:
		rn[String(r.get("name", "")).to_lower()] = int(r.get("id", 0))
		names[int(r.get("id", 0))] = String(r.get("name", ""))
	var owner: Dictionary = {}
	var pn: Dictionary = {}
	for s: Dictionary in settlements:
		owner[int(s["id"])] = int(s.get("owner", 0))
		pn[ChronicleFormat.tell_twin(String(s.get("name", ""))).to_lower()] = int(s["id"])
	return {"realm_ids": rn, "realm_names": names, "place_ids": pn, "owner": owner, "seed": world_seed, "focus": focus_id}


static func side_of_realm(writer: Dictionary, realm_id: int) -> int:
	if realm_id == 0:
		return 0
	if realm_id == int(writer.get("realm", 0)):
		return 1
	return -1 if (writer.get("foes", []) as Array).has(realm_id) else 0


static func side_of_place(writer: Dictionary, place_id: int, ctx: Dictionary) -> int:
	if place_id == 0:
		return 0
	if bool(writer.get("town_side", false)):       # one realm holds all: town stands against town
		return 1 if place_id == int(writer.get("home_id", 0)) else (-1 if place_id == int(ctx.get("focus", 0)) else 0)
	return side_of_realm(writer, int((ctx["owner"] as Dictionary).get(place_id, 0)))


static func _side_of_text(writer: Dictionary, text: String, ctx: Dictionary) -> int:
	var t := text.to_lower()
	if (ctx["realm_ids"] as Dictionary).has(t):
		return side_of_realm(writer, int(ctx["realm_ids"][t]))
	if (ctx["place_ids"] as Dictionary).has(t):
		return side_of_place(writer, int(ctx["place_ids"][t]), ctx)
	return 0


static func _side_of_event(writer: Dictionary, row: Dictionary, ctx: Dictionary) -> int:
	var own := false
	var foe := false
	for r: Variant in row.get("realms", []):
		own = own or side_of_realm(writer, int(r)) > 0
		foe = foe or side_of_realm(writer, int(r)) < 0
	if own != foe:
		return 1 if own else -1
	return side_of_place(writer, int(row.get("place", 0)), ctx)


# ------------------------------------------------------------------ reading the neutral sentence

## The kind of event a neutral sentence tells and its captured names: {kind (the data row), slots {name: text}}; {} when
## the table has no words for it (it is then told in the neutral words).
static func read(tag: String, neutral: String) -> Dictionary:
	for k: Dictionary in data().get("kinds", []):
		if k.has("tag") and String(k["tag"]) != tag:
			continue
		var m := rx(String(k["re"])).search(neutral)
		if m == null:
			continue
		var slots: Dictionary = {}
		for n: String in m.names.keys():
			slots[n] = m.get_string(n)
		return {"kind": k, "slots": slots}
	return {}


## The word set of a kind for a stance; a theme that only changes words names them by kind id under "kind_words".
## "self": the writer stands in the event.
static func words_for(kind: Dictionary, stance: String) -> Array:
	var own: Dictionary = section("kind_words").get(String(kind.get("id", "")), {})
	return own.get(stance, kind.get(stance, []))


static func _mid(text: String) -> String:
	return "the " + text.substr(4) if text.begins_with("The ") else ("a" + text.substr(1) if text.begins_with("A ") or text.begins_with("An ") else text)


static func fill(template: String, slots: Dictionary) -> String:
	var args: Dictionary = {"how": ""}
	for k: String in slots.keys():
		var v := _mid(String(slots[k]))
		if k == "how":
			v = String(section("how").get(String(slots[k]), slots[k]))
		args[k] = v
		args[k.capitalize()] = ChronicleFormat.capitalize_first(v)
	args["a1"] = String(args.get("a", "")).get_slice(" of ", 0)        # a person named a second time
	var out := template.format(args)
	for m: RegExMatch in rx("(?<![\\d,.])1 ([a-z]+)").search_all(out):
		var one: String = section("singular").get(m.get_string(1), "")
		if one != "":
			out = out.replace(m.get_string(), "1 " + one)
	return out


# ------------------------------------------------------------------ telling

## How the writer stands to one event: {stance own|foe|none, kind, slots, group, harm, shame}.
static func stand(row: Dictionary, writer: Dictionary, ctx: Dictionary) -> Dictionary:
	var tag := String(row.get("tag", ""))
	var got := read(tag, String(row.get("prose", "")))
	var kind: Dictionary = got.get("kind", {})
	var slots: Dictionary = (got.get("slots", {}) as Dictionary).duplicate()
	var group := String(kind.get("group", section("tag_groups").get(tag, "")))
	var subj := _side_of_event(writer, row, ctx)
	var obj := 0
	if not kind.is_empty():
		var sk := String(kind["subject"])
		if slots.has(sk):
			subj = _side_of_text(writer, String(slots[sk]), ctx)
			if subj == 0 and sk == "place":
				subj = side_of_place(writer, int(row.get("place", 0)), ctx)
		if kind.has("object") and slots.has(String(kind["object"])):
			obj = _side_of_text(writer, String(slots[String(kind["object"])]), ctx)
	var harm := bool(kind.get("harm", false))
	var stance := subj
	if bool(kind.get("mutual", false)):
		stance = 1 if subj > 0 or obj > 0 else (-1 if (subj < 0) != (obj < 0) else 0)
		if stance != 0:                                # the two are equals: the writer's side, or whoever faces the foe, is "us"
			var us_first := subj > 0 or (subj == 0 and obj < 0)
			slots["us"] = slots[String(kind["subject"]) if us_first else String(kind["object"])]
			slots["them"] = slots[String(kind["object"]) if us_first else String(kind["subject"])]
	elif stance == 0 and harm and obj != 0:
		stance = -obj                                  # who strikes our friend is no friend; who strikes our foe is
	var sh := String(kind.get("shame", ""))
	var me := String(writer.get("name", "?"))
	return {"self": kind.has("self") and (String(slots.get("a", "")) == me or String(slots.get("b", "")) == me), "stance": "own" if stance > 0 else ("foe" if stance < 0 else "none"), "kind": kind, "slots": slots, "group": group, "harm": harm,
		"shame": (sh == "subject" and subj > 0) or (sh == "object" and obj > 0)}


static func interest(row: Dictionary, st: Dictionary, voice: Dictionary, writer: Dictionary) -> float:
	var x := reg("base", 0.3) + reg("weight", 0.2) * clampf(float(row.get("importance", 0.0)), 0.0, 1.0)
	if String(st["stance"]) != "none":
		x += reg("side", 0.3) * clampf(1.0 + float(pole_value(writer.get("traits", []), "loyal")) / 100.0, 0.5, 1.5)
	if (voice.get("dwells", []) as Array).has(st["group"]):
		x += reg("dwell", 0.25)
	if (voice.get("skims", []) as Array).has(st["group"]):
		x -= reg("skim", 0.15)
	if String(st["group"]) == "deed" or bool(row.get("worldline", false)):
		x += reg("deed", 0.45)
	return x * temper(writer)


## A line from `pool` nobody has read yet in this book: the draw's own, else the next unused; "" when all are used
## (`again`: then the drawn one is used again).
static func _pick(pool: Array, used: Dictionary, ctx: Dictionary, event_id: int, writer: Dictionary, n: int, again := false) -> String:
	if pool.is_empty():
		return ""
	var at := RealmRng.draw_int_range(int(ctx["seed"]), event_id, RealmRng.STREAM_CNT_TEXT, int(writer.get("id", 0)), n, 0, pool.size() - 1)
	for i in pool.size():
		var line := String(pool[(at + i) % pool.size()])
		if not used.has(line):
			used[line] = true
			return line
	return String(pool[at]) if again else ""


## Whom this writer blames for a harm: a name that stands in the event itself or in its true causes, or the realm that
## holds the place; "" when the writer has nobody to name.
static func culprit(row: Dictionary, st: Dictionary, writer: Dictionary, ctx: Dictionary) -> String:
	var slots: Dictionary = st["slots"]
	var chain: Array = (row.get("why", []) as Array).slice(1)
	for sk: String in ["a", "b", "c", "r"]:
		if slots.has(sk) and _side_of_text(writer, String(slots[sk]), ctx) < 0:
			return _mid(String(slots[sk]))
	if String(st["group"]) == "deed":
		return _mid(String(slots.get("a", ""))) if String(st["stance"]) == "own" else ""
	for line: Variant in chain:
		for nm: String in (ctx["realm_ids"] as Dictionary).keys():
			if side_of_realm(writer, int(ctx["realm_ids"][nm])) < 0 and String(line).to_lower().contains(nm):
				return _named(String(line), nm)
	for line: Variant in chain:
		if String(line).to_lower().contains(RAIDERS):
			return "the " + RAIDERS
	var holder := int((ctx["owner"] as Dictionary).get(int(row.get("place", 0)), 0))
	if holder != 0 and side_of_realm(writer, holder) < 0:
		return String((ctx["realm_names"] as Dictionary).get(holder, ""))
	return ""


static func _named(line: String, lower_name: String) -> String:
	var at := line.to_lower().find(lower_name)
	return _mid(line.substr(at, lower_name.length()))


## The rows as this writer has them. Every row comes back: `omitted` ones are the matters the writer passes over (the
## plain page still shows them, marked). Order: the great matters first (own wars, seats, the player's deeds), then the
## rest; the neutral order within each. Added keys: told, under (why, in the writer's words), stance, great, omitted.
static func tell_rows(rows: Array, writer: Dictionary, ctx: Dictionary, bias: float) -> Array:
	var out: Array = []
	var voice: Dictionary = section("voices").get(String(writer.get("voice", "")), {})
	if bias <= 0.0 or voice.is_empty():
		return out
	var page := section("page")
	var stands: Array = rows.map(func(row: Dictionary) -> Dictionary: return stand(row, writer, ctx))
	var first: Array = rows.map(func(row: Dictionary) -> int: return 0)
	for i in rows.size():                                    # the best words go to the great matters, wars before the rest
		var imp := float(rows[i].get("importance", 0.0))
		var deed := String(stands[i]["group"]) == "deed" or bool(rows[i].get("worldline", false))
		first[i] = 3 if deed else ((2 if String(stands[i]["group"]) == "war" else 1) if imp >= 0.6 or (imp >= 0.45 and String(stands[i]["stance"]) != "none") else 0)
	var order: Array = range(rows.size())
	order.sort_custom(func(a: int, b: int) -> bool:         # then oldest first, so a line keeps its words as the book grows
		if int(first[a]) != int(first[b]):
			return int(first[a]) > int(first[b])
		var ta := int(rows[a].get("tick", 0))
		var tb := int(rows[b].get("tick", 0))
		return ta < tb if ta != tb else int(rows[a].get("id", 0)) < int(rows[b].get("id", 0)))
	var used: Dictionary = {}
	var done: Dictionary = {}
	var seen: Dictionary = {}
	var drop: Array = []
	for i: int in order:
		var row: Dictionary = rows[i]
		var st: Dictionary = stands[i]
		var heat := interest(row, st, voice, writer) * bias
		var eid := int(row.get("id", 0))
		var neutral := String(row.get("prose", ""))
		var e := row.duplicate()
		e["stance"] = st["stance"]
		e["omitted"] = false
		var told := neutral
		if heat >= reg("words_at", 0.4) and not (st["kind"] as Dictionary).is_empty():
			var pool := words_for(st["kind"], "self" if bool(st["self"]) else String(st["stance"]))
			var tpl := _pick(pool, used, ctx, eid, writer, 0)
			if tpl == "":                                  # every turn of phrase is spent: said plainly, not twice
				tpl = _pick(words_for(st["kind"], "none"), used, ctx, eid, writer, 0, true)
			var line := fill(tpl, st["slots"])
			if line != "" and holds(line, st["slots"]):
				told = line
		if told != "" and not (told.right(1) in [".", "!", "?"]):
			told += "."
		var g := String(st["group"])
		if heat >= reg("remark_at", 0.62) and g != "" and not bool(st["self"]):
			var rp: Array = voice.get(g, [])
			if String(st["stance"]) == "foe" and bool(st["harm"]) and g in ["war", "loss", "trouble"]:
				rp = voice.get("foe_loss", [])
			elif String(st["stance"]) == "foe" and g == "joy":
				rp = []                                    # nobody cheers for the other side
			var remark := _pick(rp, used, ctx, eid, writer, 1)
			if remark != "":
				told += " " + remark
		e["told"] = told
		var under := ""
		if bool(st["harm"]) and heat >= reg("blame_at", 0.75):
			var who := culprit(row, st, writer, ctx)
			if who != "":
				under = _pick(voice.get("blame", []), used, ctx, eid, writer, 2)
				under = under.format({"who": who, "Who": ChronicleFormat.capitalize_first(who)})
			else:
				under = _pick(voice.get("shrug", []), used, ctx, eid, writer, 2)
		if under == "" and (row.get("why", []) as Array).size() > 1:
			under = String(page.get("because", "{cause}")).format({"cause": String(row["why"][1])})
		e["under"] = under
		var imp := float(row.get("importance", 0.0))
		e["great"] = int(first[i]) > 0
		var same := "%s|%d" % [String((st["kind"] as Dictionary).get("id", "")), int(row.get("place", 0))]
		seen[same] = int(seen.get(same, 0)) + 1
		if not bool(row.get("worldline", false)) and g != "deed":
			if bool(st["shame"]) and bool(voice.get("hides", false)):
				drop.append([3.0 + imp, i])
			elif imp < 0.45 and int(seen[same]) >= 3:
				drop.append([2.0 - imp, i])                # the same small thing a third time
			elif imp < 0.45 and (voice.get("skims", []) as Array).has(g):
				drop.append([1.0 - imp, i])
		done[i] = e
	drop.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]) if float(a[0]) != float(b[0]) else int(a[1]) < int(b[1]))
	var room := mini(int(reg("omit_max", 5)), floori(float(rows.size()) * reg("omit_share", 0.15) * bias))
	for d: Array in drop.slice(0, maxi(0, room)):
		(done[int(d[1])] as Dictionary)["omitted"] = true
	for great: bool in [true, false]:
		for i in rows.size():
			if bool((done[i] as Dictionary)["great"]) == great:
				out.append(done[i])
	return out


## One neutral line that stands outside the annals (a page of matters) in the writer's word set, no remark. The date the
## line opens with is kept.
static func tell_line(line: String, tag: String, place_id: int, writer: Dictionary, ctx: Dictionary, event_id: int) -> String:
	var head := ""
	var body := line
	var cut := line.find(" — ")
	if cut > 0 and cut < 16:
		head = line.substr(0, cut + 3)
		body = line.substr(cut + 3)
	var st := stand({"id": event_id, "tag": tag, "prose": body, "place": place_id, "realms": []}, writer, ctx)
	if (st["kind"] as Dictionary).is_empty():
		return line
	var told := fill(_pick(words_for(st["kind"], String(st["stance"])), {}, ctx, event_id, writer, 0), st["slots"])
	return head + told if told != "" and holds(told, st["slots"]) else line


## A trait word as this writer says it of someone: fair of their own, harsh of the other side, the book's word else.
static func trait_word(word: String, side: int) -> String:
	var pair: Variant = section("traits").get(word, [])
	if side == 0 or not (pair is Array) or (pair as Array).size() != 2:
		return word
	return String((pair as Array)[0 if side > 0 else 1])


# ------------------------------------------------------------------ the facts

## True when every captured name and number of the neutral sentence stands in the telling.
static func holds(told: String, slots: Dictionary) -> bool:
	var t := told.to_lower()
	for k: String in slots.keys():
		if k in ["how", "us", "them"]:
			continue
		if not t.contains(String(slots[k]).to_lower()):
			return false
	return true


## What a telling got wrong about its neutral sentence: names or numbers lost, numbers or names that were never there,
## an outcome turned round (the kind's `truth` patterns). `known`: names the writer may use beside the event's own.
static func breaks(tag: String, neutral: String, told: String, known: Array = []) -> Array[String]:
	var out: Array[String] = []
	var body := told
	if body.begins_with(neutral):                  # the neutral words themselves, with or without a remark
		body = body.substr(neutral.length())
	else:
		var got := read(tag, neutral)
		if got.is_empty():
			out.append("neither the neutral words nor a kind the table knows")
			return out
		var slots: Dictionary = got["slots"]
		var keys: Array = slots.keys()
		keys.sort_custom(func(a: String, b: String) -> bool: return String(slots[a]).length() > String(slots[b]).length())
		var bare := told
		var said: Dictionary = {}                   # text -> the slot that stands for it (two slots may hold one name)
		var twin: Dictionary = {}
		for k: String in keys:
			if k == "how":
				continue
			var val := String(slots[k])
			if said.has(val):
				twin[k] = said[val]
				continue
			said[val] = k
			var r := rx("(?i)(?<![\\w{])" + _escape(val) + "(?![\\w}])")
			if r.search(bare) == null:
				out.append("lost %s '%s'" % [k, val])
			bare = r.sub(bare, "{%s}" % k, true)
		var ok := false
		for p: Variant in (got["kind"] as Dictionary).get("truth", []):
			var pat := String(p)
			for k: String in twin.keys():
				pat = pat.replace("\\{%s\\}" % k, "\\{%s\\}" % String(twin[k]))
			ok = ok or rx(pat).search(bare) != null
		if not ok:
			out.append("the outcome reads otherwise: %s" % bare)
		body = bare
	for m: RegExMatch in rx("\\d+").search_all(body):
		out.append("a number that is not in the event: %s" % m.get_string())
	for m: RegExMatch in rx("(?<=[a-z,;] )[A-Z][a-z]+").search_all(body):
		if not neutral.contains(m.get_string()) and not known.any(func(n: Variant) -> bool: return String(n).contains(m.get_string())):
			out.append("a name that is not in the event: %s" % m.get_string())
	return out


static func _escape(s: String) -> String:
	return rx("([\\\\.^$|?*+()\\[\\]{}])").sub(s, "\\$1", true)
