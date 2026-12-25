class_name OnwardThreads
extends RefCounted
## Cloud Y, the land calls him onward (docs/cloud/y/ONWARD.md): the short threads of data/surfacing/onward.json, pure.
## What a thread's state is, when the next one begins, when one lapses, what a choice needs and leads to, and what is
## wrong with the data. Nothing here reads the scene or the Chronicle; ValleyOnward plays it, OnwardLog keeps it.
##
## A run (per slot): {state: offer | open | done | lapsed, day, end, end_day, vars, ...}. At most one run is live (offer or
## open) and at most one begins a day.

const DATA_REL := "surfacing/onward.json"
const LIVE_STATES: Array[String] = ["offer", "open"]
const RESERVED: Array[String] = ["home", "place", "Place", "dir", "dist", "road", "next", "title", "who", "sign", "lead"]
const EFF_KEYS: Array[String] = ["money", "hp", "minutes", "standing", "standing_mag", "law", "law_report", "law_mag", "goods", "boon", "reveal", "foe", "calm"]
const MIN_CHOICES := 2
const WORLD_FACTS: Array[String] = ["war", "dead_walk", "wild_world", "outlaw_world", "trade_world"]      # WildWorldRead's, what kind of world it is

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_doc = raw if raw is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "onward_threads.gd doc:24")
	return _doc


static func pacing(key: String, dflt: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((doc().get("pacing", {}) as Dictionary).get(key, dflt))


static func span(key: String, dflt: Vector2) -> Vector2:
	var zzt := Time.get_ticks_usec()
	var a: Variant = (doc().get("pacing", {}) as Dictionary).get(key)
	zzt = LoadTrace.zz(zzt, "onward_threads.gd span:33")
	return Vector2(float(a[0]), float(a[1])) if a is Array and (a as Array).size() == 2 else dflt


static func word(key: String) -> String:
	var zzt := Time.get_ticks_usec()
	return String((doc().get("words", {}) as Dictionary).get(key, ""))


static func thread(id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (doc().get("threads", {}) as Dictionary).get(id, {})


## Does the world's own fact hold for this thread? `facts`: WildWorldRead's numbers, 0..1.
static func _holds(names: Variant, facts: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return names is Array and (names as Array).any(func(f: Variant) -> bool: return float(facts.get(String(f), 0.0)) >= 0.5)


## The threads in the order this world tells them. First its own: those whose `when` or `fits` the facts bear out; then the common
## ones, which have no `when`. Each part is the file's order, begun at another one by the world's seed. A thread whose `when` does
## not hold is not told here (PR's blind readers met the same bitten man in four worlds of six).
static func order(seed_v: int, facts: Dictionary = {}) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var own: Array[String] = []
	zzt = LoadTrace.zz(zzt, "onward_threads.gd order:54")
	var common: Array[String] = []
	zzt = LoadTrace.zz(zzt, "onward_threads.gd order:55")
	for id_v: Variant in (doc().get("threads", {}) as Dictionary).keys():
		var t := thread(String(id_v))
		if _holds(t.get("when"), facts) or _holds(t.get("fits"), facts):
			own.append(String(id_v))
		elif not t.has("when"):
			common.append(String(id_v))
	zzt = LoadTrace.zz(zzt, "onward_threads.gd order:61")
	var from := RealmRng.hash_string("onward:%d" % seed_v) & 0x7FFFFFFF
	zzt = LoadTrace.zz(zzt, "onward_threads.gd order:62")
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "onward_threads.gd order:63")
	for part: Array[String] in [own, common]:
		for i in part.size():
			out.append(part[posmod(i + from, part.size())])
	zzt = LoadTrace.zz(zzt, "onward_threads.gd order:66")
	return out


## The names a run is told with, drawn once from the thread's lists by the world's seed.
static func names_of(id: String, seed_v: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "onward_threads.gd names_of:72")
	var ns: Dictionary = thread(id).get("names", {})
	zzt = LoadTrace.zz(zzt, "onward_threads.gd names_of:73")
	for k: Variant in ns.keys():
		var l: Array = ns[k]
		out[String(k)] = String(l[posmod(RealmRng.hash_string("onward:%s:%s:%d" % [id, String(k), seed_v]) & 0x7FFFFFFF, l.size())])
	zzt = LoadTrace.zz(zzt, "onward_threads.gd names_of:76")
	return out


static func live_id(runs: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for id: Variant in runs.keys():
		if String((runs[id] as Dictionary).get("state", "")) in LIVE_STATES:
			return String(id)
	zzt = LoadTrace.zz(zzt, "onward_threads.gd live_id:83")
	return ""


## The thread that would be told next: the first of the order not told yet ("" when all are).
static func next_id(runs: Dictionary, seed_v: int, facts: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	for id: String in order(seed_v, facts):
		if not runs.has(id):
			return id
	zzt = LoadTrace.zz(zzt, "onward_threads.gd next_id:91")
	return ""


## May a new thread begin today? The first day is his own; one a day; never two at once.
static func may_begin(st: Dictionary, day: int, seed_v: int, facts: Dictionary = {}) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(st.get("first_day", -1)) >= 0 and day - int(st["first_day"]) >= int(pacing("first_day", 1.0)) and day > int(st.get("begin_day", -1)) \
		and live_id(st["runs"]) == "" and next_id(st["runs"], seed_v, facts) != ""


## Which ending a live run falls to today by being left alone ("" while it still holds).
static func lapse_of(id: String, run: Dictionary, day: int) -> String:
	var zzt := Time.get_ticks_usec()
	var l: Dictionary = thread(id).get("lapse", {})
	zzt = LoadTrace.zz(zzt, "onward_threads.gd lapse_of:103")
	var st := String(run.get("state", ""))
	zzt = LoadTrace.zz(zzt, "onward_threads.gd lapse_of:104")
	if st == "offer" and day - int(run["day"]) >= int(pacing("offer_days", 3.0)):
		return String(l.get("offer", ""))
	zzt = LoadTrace.zz(zzt, "onward_threads.gd lapse_of:106")
	if st == "open" and day - int(run["open_day"]) >= int(pacing("open_days", 4.0)):
		return String(l.get("open", ""))
	zzt = LoadTrace.zz(zzt, "onward_threads.gd lapse_of:108")
	return ""


## The card a run shows now: the start's, the place's or the later one's.
static func node_of(id: String, run: Dictionary, later: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := thread(id)
	zzt = LoadTrace.zz(zzt, "onward_threads.gd node_of:114")
	if later:
		return end_of(id, String(run.get("end", ""))).get("later", {})
	zzt = LoadTrace.zz(zzt, "onward_threads.gd node_of:116")
	return t.get("start" if String(run.get("state", "")) == "offer" else "node", {})


static func end_of(id: String, end: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var t := thread(id)
	zzt = LoadTrace.zz(zzt, "onward_threads.gd end_of:121")
	return (t.get("ends", {}) as Dictionary).get(end, (t.get("lapsed", {}) as Dictionary).get(end, {}))


## A node's words by the hour: after dark its `night` part takes over what it names.
static func at_hour(node: Dictionary, night: bool) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if not night or not (node.get("night") is Dictionary):
		return node
	zzt = LoadTrace.zz(zzt, "onward_threads.gd at_hour:128")
	var out := node.duplicate()
	zzt = LoadTrace.zz(zzt, "onward_threads.gd at_hour:129")
	out.merge(node["night"], true)
	zzt = LoadTrace.zz(zzt, "onward_threads.gd at_hour:130")
	return out


## Why a choice cannot be taken: "" | "hidden" (it needs something he did not do, or did) | "money".
static func barred(c: Dictionary, vars: Dictionary, money: int) -> String:
	var zzt := Time.get_ticks_usec()
	var need: Dictionary = c.get("needs", {})
	zzt = LoadTrace.zz(zzt, "onward_threads.gd barred:136")
	if need.has("var") and int(vars.get(String(need["var"]), 0)) == 0:
		return "hidden"
	zzt = LoadTrace.zz(zzt, "onward_threads.gd barred:138")
	if need.has("not_var") and int(vars.get(String(need["not_var"]), 0)) != 0:
		return "hidden"
	zzt = LoadTrace.zz(zzt, "onward_threads.gd barred:140")
	return "money" if money < int(need.get("money", 0)) else ""


static func choice(node: Dictionary, id: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for c: Variant in node.get("choices", []):
		if c is Dictionary and String((c as Dictionary).get("id", "")) == id:
			return c
	zzt = LoadTrace.zz(zzt, "onward_threads.gd choice:147")
	return {}


static func slots_in(text: String) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "onward_threads.gd slots_in:152")
	for m: RegExMatch in RegEx.create_from_string("\\{([^}]*)\\}").search_all(text):
		out.append(m.get_string(1))
	zzt = LoadTrace.zz(zzt, "onward_threads.gd slots_in:154")
	return out


# ------------------------------------------------------------------ what is wrong with the data

## Every fault of a document, as sentences ([] when it is sound): the card a player opens has two ways or more, a road out
## of every one, an end for each and somebody to tell of it, no word left unfilled, and no money made from nothing.
static func faults(d: Dictionary) -> Array[String]:
	var zzt := Time.get_ticks_usec()
	var out: Array[String] = []
	zzt = LoadTrace.zz(zzt, "onward_threads.gd faults:163")
	var threads: Dictionary = d.get("threads", {})
	zzt = LoadTrace.zz(zzt, "onward_threads.gd faults:164")
	if threads.size() < 3:
		out.append("fewer than three threads")
	zzt = LoadTrace.zz(zzt, "onward_threads.gd faults:166")
	var said := {}
	zzt = LoadTrace.zz(zzt, "onward_threads.gd faults:167")
	for id_v: Variant in threads.keys():
		var id := String(id_v)
		var t: Dictionary = threads[id]
		var names: Dictionary = t.get("names", {})
		var ends: Dictionary = t.get("ends", {})
		var reached := {}
		var vars := {}
		for part: String in ["start", "node"]:
			for c: Dictionary in (t.get(part, {}) as Dictionary).get("choices", []):
				for v: Variant in (c.get("set", {}) as Dictionary).keys():
					vars[String(v)] = true
		var spots: Array = [["start", t.get("start", {})], ["node", t.get("node", {})]]
		for e: Variant in ends.keys():
			spots.append(["end %s" % e, (ends[e] as Dictionary).get("later", {})])
			for k: String in ["note", "talk"]:
				if String((ends[e] as Dictionary).get(k, "")) == "":
					out.append("%s: end %s has no %s" % [id, e, k])
			var who := String(((ends[e] as Dictionary).get("later", {}) as Dictionary).get("who", ""))
			if not names.has(who):
				out.append("%s: end %s is told by nobody" % [id, e])
			_eff_faults(out, "%s end %s" % [id, e], (ends[e] as Dictionary).get("eff", {}))
		for sp: Array in spots:
			var at := "%s %s" % [id, sp[0]]
			var node: Dictionary = sp[1]
			var later := String(sp[0]).begins_with("end")
			for k: String in ["title", "body"] + ([] if later else ["prompt", "sign"]):
				if String(node.get(k, "")) == "":
					out.append("%s: no %s" % [at, k])
			var free := 0
			for c: Dictionary in node.get("choices", []):
				var ca := "%s/%s" % [at, String(c.get("id", "?"))]
				if String(c.get("label", "")) == "" or String(c.get("outcome", "")) == "":
					out.append("%s: no label or no outcome" % ca)
				if (c.get("needs", {}) as Dictionary).is_empty():
					free += 1
				for v: String in ["var", "not_var"]:
					var nv := String((c.get("needs", {}) as Dictionary).get(v, ""))
					if nv != "" and not vars.has(nv):
						out.append("%s: needs %s, which nothing sets" % [ca, nv])
				var eff: Dictionary = c.get("eff", {})
				_eff_faults(out, ca, eff)
				if int(eff.get("money", 0)) < 0 and int((c.get("needs", {}) as Dictionary).get("money", 0)) < -int(eff["money"]):
					out.append("%s: takes money it does not ask for" % ca)
				var go := String(c.get("go", ""))
				if later:
					if go != "":
						out.append("%s: a later talk leads on" % ca)
				elif go.begins_with("end:"):
					reached[go.trim_prefix("end:")] = true
					if not ends.has(go.trim_prefix("end:")):
						out.append("%s: goes to no end (%s)" % [ca, go])
				elif go != "place" or String(sp[0]) != "start":
					out.append("%s: goes nowhere (%s)" % [ca, go])
			if (node.get("choices", []) as Array).size() < MIN_CHOICES:
				out.append("%s: no choice to make" % at)
			if free == 0:
				out.append("%s: a man with nothing has no way out of it" % at)
		for e: Variant in ends.keys():
			if not reached.has(String(e)):
				out.append("%s: end %s is never reached" % [id, e])
		for k: String in ["offer", "open"]:
			if not (t.get("lapsed", {}) as Dictionary).has(String((t.get("lapse", {}) as Dictionary).get(k, ""))):
				out.append("%s: left alone (%s), nothing happens" % [id, k])
		if (t.get("place", []) as Array).is_empty():
			out.append("%s: leads to no place" % id)
		for k: String in ["when", "fits"]:
			for f: Variant in (t.get(k, []) as Array):
				if not (String(f) in WORLD_FACTS):
					out.append("%s: no world has the fact %s" % [id, f])
		_word_faults(out, id, t, names, said)
	zzt = LoadTrace.zz(zzt, "onward_threads.gd faults:237")
	return out


static func _eff_faults(out: Array[String], at: String, eff: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for k: Variant in eff.keys():
		if not (String(k) in EFF_KEYS):
			out.append("%s: unknown effect %s" % [at, k])
	zzt = LoadTrace.zz(zzt, "onward_threads.gd _eff_faults:244")
	if int(eff.get("money", 0)) > 40:
		out.append("%s: pays too much" % at)


static func _word_faults(out: Array[String], id: String, v: Variant, names: Dictionary, said: Dictionary, key := "") -> void:
	var zzt := Time.get_ticks_usec()
	if v is Dictionary:
		for k: Variant in (v as Dictionary).keys():
			if not (String(k) in ["names", "stand", "lapse", "place", "eff", "needs", "set", "when", "fits"]):
				_word_faults(out, id, v[k], names, said, String(k))
	elif v is Array:
		for x: Variant in v:
			_word_faults(out, id, x, names, said, key)
	elif v is String:
		for w: String in slots_in(v):
			if not names.has(w) and not (w in RESERVED):
				out.append("%s: {%s} is never filled" % [id, w])
		if RegEx.create_from_string("(^|[.?!] )\\{(dir|place|road)\\}").search(v) != null:
			out.append("%s: a sentence begins in lower case: %s" % [id, String(v).left(40)])
		if key in ["body", "talk", "outcome", "note"]:
			if said.has(v):
				out.append("%s: a line told twice: %s" % [id, String(v).left(40)])
			said[v] = true
