class_name TownFolk
extends RefCounted
## Cloud PR (V15): everyone in a town whose life New Journey can offer, ruler to servant. The Chronicle gives a row of its
## own only to notables; the rest of a town are the members of its households, with their own birth, sex and house
## (`Chronicle.commoners`), and any of them can be raised to a Person (`Chronicle.promote`, SIM_CONTRACT 11.2), keeping
## the id, name and nature they had all along. `everyone` puts both in one list; the numbers, the words and who counts
## as poor or in service are data (towns/anyone.json). Pure: the same town on the same day gives the same list.
##
## A candidate: {id, name, role, role_word, age, leanings, office, sex, station, common: {household, member} for one who
## has no row yet, master (a servant's)}. No player state, no draws.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _ThemeData := preload("res://themes/theme_data.gd")
const SUB := "towns/anyone.json"


static func doc() -> Dictionary:
	var v: Variant = _ThemeData.cached_json(SUB)
	return v as Dictionary if v is Dictionary else {}


static func word(key: String, with := {}) -> String:
	return ScreenWords.row("new_game.town." + key, String((doc().get("words", {}) as Dictionary).get(key, "")), with)


static func _more(i: int, with := {}) -> String:
	return ScreenWords.row("new_game.town.more%d" % i, String(((doc()["words"] as Dictionary)["more"] as Array)[i]), with)


static func role_word(role: String) -> String:
	return String((doc().get("role_words", {}) as Dictionary).get(role, role.replace("_", " ")))


static func roles_of_rule() -> Array:
	return (JourneyExperiences.data().get("takeover_groups", {}) as Dictionary).get("rule", []) as Array


## "f" or "m" as the given name says, `other` when it says neither.
static func sex_by_name(nm: String, other: String) -> String:
	var first := nm.get_slice(" ", 0)
	var names: Dictionary = doc().get("names", {})
	for s: String in ["f", "m"]:
		if first in (names.get(s, []) as Array):
			return s
	return other


## The town's common people as candidates; `named` are its notables as candidates (whose houses take servants).
static func commoners(ch: Object, sid: int, named: Array) -> Array:
	if not ch.has_method(&"commoners"):
		return []                                 # an older Chronicle: its notables only
	var out: Array = []
	for m: Dictionary in ch.call(&"commoners", sid):
		var role := String(m["role"])
		out.append({"id": int(m["id"]), "name": String(m["name"]), "role": role, "role_word": role_word(role), "age": int(m["age"]),
			"leanings": M6SpawnPicker.leanings(m.get("traits", [])), "office": 0, "station": KnownHere.HOME, "size": int(m["household_size"]),
			"sex": sex_by_name(String(m["name"]), "f" if int(m["sex"]) == 1 else "m"),
			"common": {"household": int(m["household"]), "member": int(m["member"])}})
	_name_beggars(out)
	_name_servants(out, named)
	return out


static func _in_age(c: Dictionary, range_v: Variant) -> bool:
	var r: Array = range_v as Array
	return int(c["age"]) >= int(r[0]) and int(c["age"]) <= int(r[1])


static func _name_beggars(folk: Array) -> void:
	var d: Dictionary = doc().get("beggars", {})
	var n := maxi(int(d.get("least", 1)), folk.size() * int(d.get("per_hundred", 1)) / 100)
	var can := folk.filter(func(c: Dictionary) -> bool: return _in_age(c, d.get("age", [18, 62])))
	can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["size"]) != int(b["size"]):
			return int(a["size"]) < int(b["size"])
		return int(a["age"]) > int(b["age"]) if int(a["age"]) != int(b["age"]) else int(a["id"]) < int(b["id"]))
	for c: Dictionary in can.slice(0, n):
		c.merge({"role": "beggar", "role_word": role_word("beggar"), "station": "beggar"}, true)


static func _name_servants(folk: Array, named: Array) -> void:
	var d: Dictionary = doc().get("servants", {})
	var houses: Array = d.get("houses", [])
	var masters := named.filter(func(c: Dictionary) -> bool: return String(c["role"]) in houses and int(c["age"]) >= 16)
	masters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra := houses.find(String(a["role"]))
		var rb := houses.find(String(b["role"]))
		return ra < rb if ra != rb else int(a["id"]) < int(b["id"]))
	var role := String(d.get("role", "laborer"))
	var hands := folk.filter(func(c: Dictionary) -> bool: return String(c["station"]) == KnownHere.HOME and _in_age(c, d.get("age", [16, 50])))
	hands.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ha := String(a["role"]) == role
		return ha if ha != (String(b["role"]) == role) else int(a["id"]) < int(b["id"]))
	var i := 0
	for m: Dictionary in masters:
		for _k in int(d.get("per_house", 2)):
			if i >= hands.size():
				return
			var c: Dictionary = hands[i]
			i += 1
			c.merge({"role": role, "station": "servant", "master": String(m["name"]), "role_word": word("servant_role", {"master": String(m["name"])})}, true)


## Everyone in standing order (`rank`: Callable(candidate, candidate) -> bool), with the lives the first page promises
## (`first_page`) moved to its end.
static func in_pages(named: Array, folk: Array, rank: Callable) -> Array:
	var all := named + folk
	all.sort_custom(rank)
	var want: Array = []
	for st: Variant in doc().get("first_page", []):
		for c: Dictionary in all:
			if String(c["station"]) == String(st):
				want.append(c)
				break
	for c: Dictionary in want:
		all.erase(c)
	var at := mini(all.size(), page_size() - want.size())
	for k in want.size():
		all.insert(at + k, want[k])
	return all


static func page_size() -> int:
	return maxi(4, int(doc().get("page", 12)))


static func in_group(people: Array, group_id: String) -> Array:
	for g: Dictionary in doc().get("groups", []):
		if String(g["id"]) == group_id and (g.has("roles") or g.has("station")):
			return people.filter(func(c: Dictionary) -> bool:
				return String(c["station"]) == String(g["station"]) if g.has("station") else (String(c["role"]) in (g["roles"] as Array) and String(c["station"]) != "servant"))
	return people


## Who `who` lives with, in words that follow a sentence ("" for a notable the Chronicle keeps no house for).
static func home_words(ch: Object, who: Dictionary) -> String:
	if not who.has("common"):
		var mate := int(who.get("spouse", 0))
		for n: Dictionary in (ch.call(&"get_notables", 0) if mate > 0 else []):
			if int(n["id"]) == mate:
				return word("married", {"who": String(n["name"])})
		return ""
	var others: Array = (ch.call(&"household_people", int((who["common"] as Dictionary)["household"])) as Array).filter(
		func(p: Dictionary) -> bool: return int(p["id"]) != int(who["id"]))
	if others.is_empty():
		return word("alone")
	var named: Array[String] = []
	for p: Dictionary in others.slice(0, 2 if others.size() > 3 else 3):
		named.append(word("one_of_house", {"name": String(p["name"]), "age": int(p["age"])}))
	var left := others.size() - named.size()
	if left > 0:
		return word("with_more", {"who": ", ".join(named), "more": _more(1, {"n": left})})
	var last: String = named.pop_back()
	return word("with", {"who": last if named.is_empty() else ScreenWords.w("new_game.names_and", {"names": ", ".join(named), "last": last})})


## Raises `person_id` to a Person of the Chronicle if they are one of the town's common people still, with `role`; they
## are there at the next tick. "" when they are a Person already or now, else what went wrong.
static func raise(ch: Object, sid: int, person_id: int, role: String) -> String:
	for n: Dictionary in ch.call(&"get_notables", 0):
		if int(n["id"]) == person_id:
			return ""
	if ch.has_method(&"commoners"):
		for m: Dictionary in ch.call(&"commoners", sid):
			if int(m["id"]) == person_id:
				if not bool(ch.call(&"promote", int(m["household"]), int(m["member"]), role)):
					break
				ch.call(&"run_to_tick", int(ch.call(&"get_tick")) + 1)
				return ""
	return "person %d no longer lives in settlement %d" % [person_id, sid]  # l10n: ok (a log line)
