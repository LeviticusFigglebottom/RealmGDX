class_name TownIdentity
extends RefCounted
## Cloud CT (INBOX 11:05 ET item 3): what makes each generated town its own town, pure. From the planned towns of a
## region ([{town, businesses}], TownLife.towns) it gives each generated town (`own_people`) a headline (what it is
## known for, the first of its marks that no earlier town already leads with), a second mark, what it lacks (a kind a
## traveller looks for that it has not, and where the nearest neighbour that has one is), what it says of its nearest
## neighbours (rival trade, richer, poorer, another culture, kin), what it thinks of the player (fame and trouble
## there, else how its culture meets strangers), and one thing to do there and nowhere else in the region (a
## specialty act from the theme's list, hung on one of its businesses as a `local_acts` entry).
##
## Every noun is the theme's `towns/identity.json`. No RNG: the order of the list and the world's facts decide, so a
## reload gives the same towns. Belorgard (no `own_people`) is left as it is.

const _ThemeData = preload("res://themes/theme_data.gd")
const DATA_SUB := "towns/identity.json"
const SPEC_PREFIX := "local_"

static var _doc: Dictionary = {}


static func doc() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "town_identity.gd doc:25")
	return _doc


static func fill(t: String, vars: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return TownModel.fill(t, vars)


## Decorates the planned towns in place: town["identity"] = {headline, mark2, specialty, host} for each generated town,
## and the host business's `local_acts` = [the specialty's act]. Returns {sid: identity}.
static func decorate(towns: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_identity.gd decorate:36")
	var used_marks: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_identity.gd decorate:37")
	var used_specs: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_identity.gd decorate:38")
	for e_v: Variant in towns:
		var e: Dictionary = e_v
		var town: Dictionary = e["town"]
		if not bool(town.get("own_people", false)):
			continue
		var bs: Array = e["businesses"]
		var marks := marks_of(town, bs)
		var head: Array = []
		for m: Array in marks:
			if not used_marks.has(String(m[2])):
				head = m
				break
		if head.is_empty() and not marks.is_empty():
			head = marks[0]
		var second: Array = []
		for m2: Array in marks:
			if not head.is_empty() and String(m2[0]) != String(head[0]) and String(m2[2]) != String(head[2]):
				second = m2
				break
		if not head.is_empty():
			used_marks[String(head[2])] = true
		var spec := _specialty(town, used_specs)
		var host: Dictionary = {}
		if not spec.is_empty():
			used_specs[String(spec["id"])] = true
			host = _host(bs, spec.get("host", []) as Array)
			if not host.is_empty():
				var act: Dictionary = (spec.get("act", {}) as Dictionary).duplicate(true)
				act["local"] = true
				host["local_acts"] = [act]
		var idn := {"headline": String(head[2]) if not head.is_empty() else "", "mark2": String(second[2]) if not second.is_empty() else "",
			"specialty": String(spec.get("id", "")), "host": String(host.get("bid", "")),
			"specialty_label": String((spec.get("act", {}) as Dictionary).get("label", ""))}
		town["identity"] = idn
		out[String(town["sid"])] = idn
	zzt = LoadTrace.zz(zzt, "town_identity.gd decorate:73")
	return out


## [[source, key, phrase]] in the theme's order of sources: kinds it has that are worth a journey, its trade, its
## facts, its culture.
static func marks_of(town: Dictionary, businesses: Array) -> Array:
	var zzt := Time.get_ticks_usec()
	var md: Dictionary = doc().get("marks", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_identity.gd marks_of:80")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_identity.gd marks_of:81")
	var have: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_identity.gd marks_of:82")
	for b: Dictionary in businesses:
		have[String(b.get("kind", ""))] = true
	zzt = LoadTrace.zz(zzt, "town_identity.gd marks_of:84")
	for src: Variant in (md.get("order", []) as Array):
		var table: Dictionary = md.get(String(src), {}) as Dictionary
		match String(src):
			"kind":
				for kid: String in TownCatalog.kind_ids():
					if have.has(kid) and table.has(kid):
						out.append(["kind", kid, String(table[kid])])
			"trade":
				for t: Variant in (town.get("trades", []) as Array):
					if table.has(String(t)):
						out.append(["trade", String(t), String(table[String(t)])])
			"fact":
				for f: String in table.keys():
					if bool((town.get("facts", {}) as Dictionary).get(f, false)):
						out.append(["fact", f, String(table[f])])
			"culture":
				var c := String(town.get("culture", ""))
				if table.has(c):
					out.append(["culture", c, String(table[c])])
	zzt = LoadTrace.zz(zzt, "town_identity.gd marks_of:103")
	return out


## The first specialty of the theme's list (most particular first: culture, then family, then trade, then facts,
## then the plain ones) whose needs the town meets and that no earlier town of the region took.
static func _specialty(town: Dictionary, used: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_identity.gd _specialty:110")
	var best_score := -1
	zzt = LoadTrace.zz(zzt, "town_identity.gd _specialty:111")
	for s_v: Variant in (doc().get("specialties", []) as Array):
		var s: Dictionary = s_v
		if used.has(String(s.get("id", ""))):
			continue
		var sc := _score(town, s.get("needs", {}) as Dictionary)
		if sc > best_score:
			best = s
			best_score = sc
	zzt = LoadTrace.zz(zzt, "town_identity.gd _specialty:119")
	return best


## -1 when the town does not meet the needs, else how particular they are.
static func _score(town: Dictionary, nd: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	var sc := 0
	zzt = LoadTrace.zz(zzt, "town_identity.gd _score:125")
	var c := String(town.get("culture", ""))
	zzt = LoadTrace.zz(zzt, "town_identity.gd _score:126")
	if nd.has("cultures"):
		if not (c in (nd["cultures"] as Array)):
			return -1
		sc += 8
	zzt = LoadTrace.zz(zzt, "town_identity.gd _score:130")
	if nd.has("families"):
		if not (String(town.get("family", "")) in (nd["families"] as Array)):
			return -1
		sc += 4
	zzt = LoadTrace.zz(zzt, "town_identity.gd _score:134")
	if nd.has("trades"):
		var hit := false
		for t: Variant in (town.get("trades", []) as Array):
			hit = hit or t in (nd["trades"] as Array)
		if not hit:
			return -1
		sc += 2
	zzt = LoadTrace.zz(zzt, "town_identity.gd _score:141")
	for f: Variant in (nd.get("facts", []) as Array):
		if not bool((town.get("facts", {}) as Dictionary).get(String(f), false)):
			return -1
		sc += 1
	zzt = LoadTrace.zz(zzt, "town_identity.gd _score:145")
	return sc


static func _host(bs: Array, prefs: Array) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for k: Variant in prefs:
		for b: Dictionary in bs:
			if String(b.get("kind", "")) == String(k):
				return b
	zzt = LoadTrace.zz(zzt, "town_identity.gd _host:153")
	return bs[0] if not bs.is_empty() else {}


# ------------------------------------------------------------------ what a keeper says when asked

## The words of "Ask about the town": [known for, lacks, a line per neighbour, of you, only here]. `all` is the
## region's planned towns; `fame` the slot's name there; `trouble` true when a keeper of the town bans the player or
## the player was caught stealing there.
static func about(town: Dictionary, all: Array, fame: int, trouble: bool, own := false) -> Array:
	var zzt := Time.get_ticks_usec()
	var d := doc()
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:163")
	var tn := String(town.get("name", ""))
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:164")
	var idn: Dictionary = town.get("identity", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:165")
	var lines: Array = []
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:166")
	var kf: Array = d.get("known_for", []) as Array
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:167")
	if String(idn.get("headline", "")) != "" and kf.size() >= 2:
		var two := String(idn.get("mark2", "")) != ""
		lines.append(fill(String(kf[1] if two else kf[0]), {"town": tn, "mark": String(idn["headline"]), "mark2": String(idn.get("mark2", ""))}))
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:170")
	lines.append(lacks(town, all))
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:171")
	for nb: Dictionary in neighbours(town, all, 2):
		lines.append(opinion(town, nb))
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:173")
	lines.append(of_you(town, fame, trouble, own))
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:174")
	if String(idn.get("specialty_label", "")) != "":
		lines.append(fill(String((d.get("ask", {}) as Dictionary).get("only", "")), {"label": String(idn["specialty_label"])}))
	zzt = LoadTrace.zz(zzt, "town_identity.gd about:176")
	return lines.filter(func(l: String) -> bool: return l != "")


static func _kinds_of(all: Array, sid: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var have: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_identity.gd _kinds_of:181")
	for e: Dictionary in all:
		if String((e["town"] as Dictionary).get("sid", "")) == sid:
			for b: Dictionary in (e["businesses"] as Array):
				have[String(b.get("kind", ""))] = true
	zzt = LoadTrace.zz(zzt, "town_identity.gd _kinds_of:185")
	return have


## The nearest `n` other towns of the region (by their centres), as town records.
static func neighbours(town: Dictionary, all: Array, n: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var c: Variant = town.get("centre", null)
	zzt = LoadTrace.zz(zzt, "town_identity.gd neighbours:191")
	var cand: Array = []
	zzt = LoadTrace.zz(zzt, "town_identity.gd neighbours:192")
	for e: Dictionary in all:
		var t: Dictionary = e["town"]
		if String(t.get("sid", "")) == String(town.get("sid", "")) or not (t.get("centre", null) is Vector2) or not (c is Vector2):
			continue
		cand.append([(c as Vector2).distance_squared_to(t["centre"] as Vector2), String(t["sid"]), t])
	zzt = LoadTrace.zz(zzt, "town_identity.gd neighbours:197")
	cand.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and String(a[1]) < String(b[1])))
	zzt = LoadTrace.zz(zzt, "town_identity.gd neighbours:198")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "town_identity.gd neighbours:199")
	for i in mini(n, cand.size()):
		out.append(cand[i][2])
	zzt = LoadTrace.zz(zzt, "town_identity.gd neighbours:201")
	return out


static func lacks(town: Dictionary, all: Array) -> String:
	var zzt := Time.get_ticks_usec()
	var d := doc()
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:206")
	var ld: Dictionary = d.get("lacks", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:207")
	var tn := String(town.get("name", ""))
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:208")
	var have := _kinds_of(all, String(town.get("sid", "")))
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:209")
	var types: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:210")
	for b: Variant in (town.get("buildings", []) as Array):
		types[String((b as Dictionary).get("type", ""))] = true
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:212")
	for kid: Variant in (d.get("wanted_kinds", []) as Array):
		if have.has(String(kid)):
			continue
		var built := false   # a house of its type stands there (a chapel the town keeps without a keeper's card)
		for t: Variant in (TownCatalog.kind(String(kid)).get("types", []) as Array):
			built = built or types.has(String(t))
		if built:
			continue
		var noun := String((TownCatalog.kind(String(kid)).get("words", {}) as Dictionary).get("noun", String(kid)))
		for nb: Dictionary in neighbours(town, all, 8):
			if _kinds_of(all, String(nb["sid"])).has(String(kid)):
				return fill(String(ld.get("near", "")), {"kind": noun, "town": tn, "neighbour": String(nb.get("name", ""))})
		return fill(String(ld.get("none", "")), {"kind": noun, "town": tn})
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:225")
	var tr: Array = town.get("trades", []) as Array
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:226")
	var g := String((ld.get("goods_by_trade", {}) as Dictionary).get(String(tr[0]) if not tr.is_empty() else "", ""))
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:227")
	if g == "":
		return ""
	zzt = LoadTrace.zz(zzt, "town_identity.gd lacks:229")
	return fill(String(ld.get("nothing", "")), {"town": tn, "goods": String((ld.get("goods_words", {}) as Dictionary).get(g, g))})


## What `town` says of neighbour `nb`: rival (same trade), richer, poorer, strange (another culture family), kin.
static func opinion(town: Dictionary, nb: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var nd: Dictionary = doc().get("neighbours", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_identity.gd opinion:235")
	var key := "kin"
	zzt = LoadTrace.zz(zzt, "town_identity.gd opinion:236")
	var tr_a: Array = town.get("trades", []) as Array
	zzt = LoadTrace.zz(zzt, "town_identity.gd opinion:237")
	var tr_b: Array = nb.get("trades", []) as Array
	zzt = LoadTrace.zz(zzt, "town_identity.gd opinion:238")
	if not tr_a.is_empty() and not tr_b.is_empty() and String(tr_a[0]) == String(tr_b[0]):
		key = "rival"
	elif int(nb.get("wealth", 1)) > int(town.get("wealth", 1)):
		key = "richer"
	elif int(nb.get("wealth", 1)) < int(town.get("wealth", 1)):
		key = "poorer"
	elif String(nb.get("family", "")) != String(town.get("family", "")):
		key = "strange"
	zzt = LoadTrace.zz(zzt, "town_identity.gd opinion:246")
	var folk := String((doc().get("folk_words", {}) as Dictionary).get(String(nb.get("family", "")), ""))
	zzt = LoadTrace.zz(zzt, "town_identity.gd opinion:247")
	return fill(String(nd.get(key, "")), {"neighbour": String(nb.get("name", "")), "town": String(town.get("name", "")), "folk": folk})


## What the town thinks of the traveller: trouble first, then fame, then how its culture meets strangers.
static func of_you(town: Dictionary, fame: int, trouble: bool, own := false) -> String:
	var zzt := Time.get_ticks_usec()
	var od: Dictionary = doc().get("of_you", {}) as Dictionary
	zzt = LoadTrace.zz(zzt, "town_identity.gd of_you:253")
	var key := ""
	zzt = LoadTrace.zz(zzt, "town_identity.gd of_you:254")
	if trouble:
		key = "trouble"
	elif fame >= int(od.get("famous_at", 6)):
		key = "famous"
	elif fame >= int(od.get("known_at", 2)):
		key = "known"
	elif own:
		key = "own"                        # their own town: they took over somebody who lives here (KnownHere)
	else:
		var sd: Dictionary = od.get("strangers", {}) as Dictionary
		key = String(sd.get(String(town.get("culture", "")), sd.get(String(town.get("family", "")), "wary")))
	zzt = LoadTrace.zz(zzt, "town_identity.gd of_you:265")
	return fill(String(od.get(key, "")), {"town": String(town.get("name", ""))})


## A specialty act's label on the card: "Only here: <label>".
static func only_label(label: String) -> String:
	var zzt := Time.get_ticks_usec()
	var t := String((doc().get("ask", {}) as Dictionary).get("only", ""))
	zzt = LoadTrace.zz(zzt, "town_identity.gd only_label:271")
	return fill(t, {"label": label}) if t != "" else label
