class_name PeopleNames
extends RefCounted
## A person's whole name in the form of their people (data/cultures/<people>.json, `names.formats`): Leif Hakonson and Helga
## Hakondotter, Shirine sa Salesh Khemi, Jaltur of the Three Rams, Fingal mac Dunan. The parts come from the people's rules
## (HamletPeople.generate); what goes between them is written there with a `~`. The first word is what they are called by.

const ORDINALS := ["Maior", "Minor", "Tertia", "Quarta", "Quinta"]      # daughters of a gens, by age
## Callings whose masters carry a craft's name from their thirtieth year (the forge folk).
const CRAFT_NAMES := {"smith": "craftname_smithing", "miner": "craftname_mining", "artisan": "craftname_gems"}
const CRAFT_AGE := 30

## False in a journey begun before 2026-12-23: its people keep the "given family" they were met under. The journey says so
## (ValleySession.own_name_forms, in the save); it stands here because casts are made without a session at hand.
static var own_forms := true


static func _names(culture: String) -> Dictionary:
	var rel := "cultures/%s.json" % culture
	if not DataPacks.file_exists(PeopleData.root().path_join(rel)):
		rel = "cultures/hearthfolk.json"
	var d: Variant = PeopleData.data(rel)
	return (d as Dictionary).get("names", {}) if d is Dictionary else {}


## Does a wife take her husband's family's name there?
static func wife_takes(culture: String) -> bool:
	return bool(_names(culture).get("female_takes_spouse_lineage", true))


## `parts`: {given, family, parent (the father's name), cognomen, ordinal_f}. A part its form asks for and nobody gave leaves
## the plain "given family".
static func full(culture: String, sex: String, parts: Dictionary) -> String:
	var formats: Dictionary = _names(culture).get("formats", {})
	var form := String(formats.get("full_" + sex, formats.get("full", "{given} {family}")))
	var all := parts.duplicate()
	all["nisba"] = parts.get("family", "")
	if not all.has("family_f"):
		all["family_f"] = _womans(String(parts.get("family", "")))
	for k: String in all:
		if String(all[k]) != "":
			form = form.replace("{%s}" % k, String(all[k]))
	if form.contains("{"):
		form = "%s %s" % [parts.get("given", ""), parts.get("family", "")]
	return form.replace("~", "").strip_edges()


static func _womans(gens: String) -> String:
	return gens.trim_suffix("us") + "a" if gens.ends_with("us") else gens


## Gives a settlement's residents ({id, name, sex, age, age_band, role, household, person}) their names' own form, a
## household at a time: children after their father, a wife of her own kin where wives keep it. Who has a name from the
## Chronicle keeps it. `key`: Callable(n: int) -> int, the n-th draw's entity.
static func christen(residents: Array, households: Array, culture: String, seed: int, key: Callable) -> void:
	if not own_forms:
		return
	var by_father := JSON.stringify(_names(culture).get("formats", {})).contains("{parent}")
	var by_hh := {}
	for r: Dictionary in residents:
		by_hh.get_or_add(String(r["household"]), []).append(r)
	for hi in households.size():
		var hh: Dictionary = households[hi]
		var members: Array = by_hh.get(String(hh["id"]), [])
		var father := ""
		for r: Dictionary in members:
			if father == "" and String(r["sex"]) == "m" and not String(r["age_band"]) in ["child", "youth"]:
				father = String(r["name"]).get_slice(" ", 0)
		var daughters := 0
		for mi in members.size():
			var r: Dictionary = members[mi]
			var young := String(r["age_band"]) in ["child", "youth"]
			if int(r.get("person", 0)) != 0:
				continue
			var at := hi * 32 + mi
			var family := String(hh["family"])
			if not young and mi > 0 and (bool(r.get("lodger", false)) or String(r["age_band"]) == "elder" or (String(r["sex"]) == "f" and not wife_takes(culture))):
				family = HamletPeople.generate(culture, "family", seed, int(key.call(70000 + at)))
			if culture == "forgefolk" and not young and int(r.get("age", 0)) >= CRAFT_AGE and CRAFT_NAMES.has(String(r["role"])):
				family = HamletPeople.generate(culture, String(CRAFT_NAMES[String(r["role"])]), seed, int(key.call(71000 + at)))
			var parts := {"given": String(r["name"]).get_slice(" ", 0), "family": family,
				"parent": "" if not by_father else (father if young and father != "" else HamletPeople.generate(culture, "given_m", seed, int(key.call(72000 + at))))}
			if culture == "imperial":
				parts["cognomen"] = HamletPeople.generate(culture, "cognomen_random", seed, int(key.call(73000 + at)))
				if String(r["sex"]) == "f":
					parts["ordinal_f"] = ORDINALS[mini(daughters, ORDINALS.size() - 1)] if young \
							else ORDINALS[RealmRng.draw_int_range(seed, int(key.call(74000 + at)), RealmRng.STREAM_GEN_NAME, 0, 0, 0, ORDINALS.size() - 1)]
					daughters += int(young)
			r["name"] = full(culture, String(r["sex"]), parts)
