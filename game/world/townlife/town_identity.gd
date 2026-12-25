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
	if _doc.is_empty():
		var v: Variant = _ThemeData.load_json(DATA_SUB)
		_doc = v if v is Dictionary else {}
	return _doc


static func fill(t: String, vars: Dictionary) -> String:
	return TownModel.fill(t, vars)


## Decorates the planned towns in place: town["identity"] = {headline, mark2, specialty, host} for each generated town,
## and the host business's `local_acts` = [the specialty's act]. Returns {sid: identity}. A town with a pride (TownPride, towns/prides.json)
## is known for that, and the things done only there are the pride's; the marks and specialties are for the towns left over.
static func decorate(towns: Array, seed := 1, kept: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	var used_marks: Dictionary = {}
	var used_specs: Dictionary = {}
	var prides := TownPride.assign(towns, seed, kept)
	for e_v: Variant in towns:
		var e: Dictionary = e_v
		var town: Dictionary = e["town"]
		if not bool(town.get("own_people", false)):
			continue
		var bs: Array = e["businesses"]
		var marks := marks_of(town, bs)
		var pride: Dictionary = prides.get(String(town["sid"]), {})
		var head: Array = ["pride", pride["id"], pride["known"]] if not pride.is_empty() else []
		for m: Array in marks if head.is_empty() else []:
			if not used_marks.has(String(m[2])):
				head = m
				break
		if head.is_empty() and not marks.is_empty():
			head = marks[0]
		var second: Array = []
		for m2: Array in marks:
			if pride.get("sort", "") == m2[0]:          # "its smoked fish, and its catch" is one thing said twice
				continue
			if not head.is_empty() and String(m2[0]) != String(head[0]) and String(m2[2]) != String(head[2]):
				second = m2
				break
		if not head.is_empty():
			used_marks[String(head[2])] = true
		var spec := _specialty(town, used_specs) if pride.is_empty() else {"id": pride["id"], "host": pride["host"], "act": (pride["acts"] as Array)[0]}
		var host: Dictionary = {}
		var label := String((spec.get("act", {}) as Dictionary).get("label", ""))
		var nb := neighbours(town, towns, 1)
		if not spec.is_empty():
			used_specs[String(spec["id"])] = true
			host = _host(bs, spec.get("host", []) as Array)
			if not host.is_empty():
				var act: Dictionary = (spec.get("act", {}) as Dictionary).duplicate(true)
				act["local"] = true
				host["local_acts"] = [act]
				if not pride.is_empty():
					host["local_acts"] = TownPride.acts_of(pride, {"town": town.get("name", ""), "keeper": host["keeper"], "house": host["name"],
						"neighbour": (nb[0] as Dictionary).get("name", "") if not nb.is_empty() else ""})
					label = String(host["local_acts"][0]["label"])
		var idn := {"headline": String(head[2]) if not head.is_empty() else "", "mark2": String(second[2]) if not second.is_empty() else "",
			"specialty": String(spec.get("id", "")), "host": String(host.get("bid", "")),
			"specialty_label": label}
		if not pride.is_empty() and not host.is_empty():
			idn["pride"] = String(pride["id"])
			idn["neighbour"] = String((nb[0] as Dictionary).get("name", "")) if not nb.is_empty() else ""
		town["identity"] = idn
		out[String(town["sid"])] = idn
	return out


## [[source, key, phrase]] in the theme's order of sources: kinds it has that are worth a journey, its trade, its
## facts, its culture.
static func marks_of(town: Dictionary, businesses: Array) -> Array:
	var md: Dictionary = doc().get("marks", {}) as Dictionary
	var out: Array = []
	var have: Dictionary = {}
	for b: Dictionary in businesses:
		have[String(b.get("kind", ""))] = true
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
	return out


## The first specialty of the theme's list (most particular first: culture, then family, then trade, then facts,
## then the plain ones) whose needs the town meets and that no earlier town of the region took.
static func _specialty(town: Dictionary, used: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var best_score := -1
	for s_v: Variant in (doc().get("specialties", []) as Array):
		var s: Dictionary = s_v
		if used.has(String(s.get("id", ""))):
			continue
		var sc := _score(town, s.get("needs", {}) as Dictionary)
		if sc > best_score:
			best = s
			best_score = sc
	return best


## -1 when the town does not meet the needs, else how particular they are.
static func _score(town: Dictionary, nd: Dictionary) -> int:
	var sc := 0
	var c := String(town.get("culture", ""))
	if nd.has("cultures"):
		if not (c in (nd["cultures"] as Array)):
			return -1
		sc += 8
	if nd.has("families"):
		if not (String(town.get("family", "")) in (nd["families"] as Array)):
			return -1
		sc += 4
	if nd.has("trades"):
		var hit := false
		for t: Variant in (town.get("trades", []) as Array):
			hit = hit or t in (nd["trades"] as Array)
		if not hit:
			return -1
		sc += 2
	for f: Variant in (nd.get("facts", []) as Array):
		if not bool((town.get("facts", {}) as Dictionary).get(String(f), false)):
			return -1
		sc += 1
	return sc


static func _host(bs: Array, prefs: Array) -> Dictionary:
	for k: Variant in prefs:
		for b: Dictionary in bs:
			if String(b.get("kind", "")) == String(k):
				return b
	return bs[0] if not bs.is_empty() else {}


# ------------------------------------------------------------------ what a keeper says when asked

## The words of "Ask about the town": [known for, lacks, a line per neighbour, of you, only here]. `all` is the
## region's planned towns; `fame` the slot's name there; `trouble` true when a keeper of the town bans the player or
## the player was caught stealing there.
static func about(town: Dictionary, all: Array, fame: int, trouble: bool, own := false) -> Array:
	var d := doc()
	var tn := String(town.get("name", ""))
	var idn: Dictionary = town.get("identity", {}) as Dictionary
	var lines: Array = []
	var kf: Array = d.get("known_for", []) as Array
	if String(idn.get("headline", "")) != "" and kf.size() >= 2:
		var two := String(idn.get("mark2", "")) != ""
		lines.append(fill(String(kf[1] if two else kf[0]), {"town": tn, "mark": String(idn["headline"]), "mark2": String(idn.get("mark2", ""))}))
	lines.append(lacks(town, all))
	for nb: Dictionary in neighbours(town, all, 2):
		var told := TownPride.near_line(nb, town)
		lines.append(told if told != "" else opinion(town, nb))
	lines.append(of_you(town, fame, trouble, own))
	if String(idn.get("specialty_label", "")) != "":
		lines.append(fill(String((d.get("ask", {}) as Dictionary).get("only", "")), {"label": String(idn["specialty_label"])}))
	return lines.filter(func(l: String) -> bool: return l != "")


static func _kinds_of(all: Array, sid: String) -> Dictionary:
	var have: Dictionary = {}
	for e: Dictionary in all:
		if String((e["town"] as Dictionary).get("sid", "")) == sid:
			for b: Dictionary in (e["businesses"] as Array):
				have[String(b.get("kind", ""))] = true
	return have


## The nearest `n` other towns of the region (by their centres), as town records.
static func neighbours(town: Dictionary, all: Array, n: int) -> Array:
	var c: Variant = town.get("centre", null)
	var cand: Array = []
	for e: Dictionary in all:
		var t: Dictionary = e["town"]
		if String(t.get("sid", "")) == String(town.get("sid", "")) or not (t.get("centre", null) is Vector2) or not (c is Vector2):
			continue
		cand.append([(c as Vector2).distance_squared_to(t["centre"] as Vector2), String(t["sid"]), t])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] or (a[0] == b[0] and String(a[1]) < String(b[1])))
	var out: Array = []
	for i in mini(n, cand.size()):
		out.append(cand[i][2])
	return out


static func lacks(town: Dictionary, all: Array) -> String:
	var d := doc()
	var ld: Dictionary = d.get("lacks", {}) as Dictionary
	var tn := String(town.get("name", ""))
	var have := _kinds_of(all, String(town.get("sid", "")))
	var types: Dictionary = {}
	for b: Variant in (town.get("buildings", []) as Array):
		types[String((b as Dictionary).get("type", ""))] = true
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
	var tr: Array = town.get("trades", []) as Array
	var g := String((ld.get("goods_by_trade", {}) as Dictionary).get(String(tr[0]) if not tr.is_empty() else "", ""))
	if g == "":
		return ""
	return fill(String(ld.get("nothing", "")), {"town": tn, "goods": String((ld.get("goods_words", {}) as Dictionary).get(g, g))})


## What `town` says of neighbour `nb`: rival (same trade), richer, poorer, strange (another culture family), kin.
static func opinion(town: Dictionary, nb: Dictionary) -> String:
	var nd: Dictionary = doc().get("neighbours", {}) as Dictionary
	var key := "kin"
	var tr_a: Array = town.get("trades", []) as Array
	var tr_b: Array = nb.get("trades", []) as Array
	if not tr_a.is_empty() and not tr_b.is_empty() and String(tr_a[0]) == String(tr_b[0]):
		key = "rival"
	elif int(nb.get("wealth", 1)) > int(town.get("wealth", 1)):
		key = "richer"
	elif int(nb.get("wealth", 1)) < int(town.get("wealth", 1)):
		key = "poorer"
	elif String(nb.get("family", "")) != String(town.get("family", "")):
		key = "strange"
	var folk := String((doc().get("folk_words", {}) as Dictionary).get(String(nb.get("family", "")), ""))
	return fill(String(nd.get(key, "")), {"neighbour": String(nb.get("name", "")), "town": String(town.get("name", "")), "folk": folk})


## What the town thinks of the traveller: trouble first, then fame, then how its culture meets strangers.
static func of_you(town: Dictionary, fame: int, trouble: bool, own := false) -> String:
	var od: Dictionary = doc().get("of_you", {}) as Dictionary
	var key := ""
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
	return fill(String(od.get(key, "")), {"town": String(town.get("name", ""))})


## A specialty act's label on the card: "Only here: <label>".
static func only_label(label: String) -> String:
	var t := String((doc().get("ask", {}) as Dictionary).get("only", ""))
	return fill(t, {"label": label}) if t != "" else label
