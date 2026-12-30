class_name FamilyHeirs
extends RefCounted
## Lane N, the heirs (docs/cloud/n/reach/heirs.md): who may take up a dead parent's road, in which order the custom of the family's town puts them,
## and what the card says of each. Only reads, but for `pass_over` and `settle`. Words and numbers: data/ai/valley_household.json, "heirs".
##
## The custom is the people's own (data/cultures/<id>.json, law.succession_bias), within what this journey's rule politics.succession_laws allows:
##   eldest   (primogeniture weighs as much or more) the eldest who is grown has the claim
##   named    (elective weighs more; strongest_claim counts with it, as docs/CULTURES.md has it) whoever the parent named has it, else the eldest
## He may choose any of them. Whoever had the claim and was passed over is cold to him and asks for a share, until it is paid (child.passed).

const ELDEST := "eldest"
const NAMED := "named"
const RULE := "politics.succession_laws"

## Tests only: "deaf" (whoever is chosen, the first one gets the road), "tame" (nobody minds being passed over).
static var planted := ""


static func sec() -> Dictionary:
	return HouseholdDay.sec("heirs")


static func word(key: String, args := {}) -> String:
	return HouseholdDay.fill(String((sec()["words"] as Dictionary)[key]), args)


## The custom where `bias` (a people's succession_bias) holds and only `allowed` laws are known in this world.
static func law_of(bias: Dictionary, allowed: Array) -> String:
	var eldest := float(bias.get("primogeniture", 1.0)) if allowed.is_empty() or allowed.has("primogeniture") else 0.0
	var named := float(bias.get("elective", 0.0)) + float(bias.get("strongest_claim", 0.0)) if allowed.is_empty() or allowed.has("elective") else 0.0
	return ELDEST if eldest >= named else NAMED


## The custom of the town the family lives in.
static func law(fam: ValleyFamily, slot: int) -> String:
	var s := fam._session()
	var sid := int(ValleyHousehold.of(fam.host).parent(slot).get("sid", 0))
	var rec: Dictionary = ValleyTownHouse.record(fam.host, sid) if sid != 0 else {}
	var people := String(rec.get("culture", "")) if rec.has("culture") else s.settlement_culture(s.valley_map.hub_settlement_id())
	var doc: Variant = DataRoot.load_json("cultures/%s.json" % people)
	var bias: Variant = ((doc as Dictionary).get("law", {}) as Dictionary).get("succession_bias", {}) if doc is Dictionary else {}
	var allowed: Variant = s.game_session.config_overrides.get(RULE, [])
	return law_of(bias if bias is Dictionary else {}, allowed if allowed is Array else [])


static func born(c: Dictionary) -> int:
	return int(c.get("born_day", c.get("birth_day", 0)))


## `kids` as the custom has them: the eldest first, or whoever was named and then the eldest. Those of one day keep the order of the book.
static func ordered(kids: Array, custom: String, named_id: String) -> Array:
	var rows: Array = []
	for i in kids.size():
		var c: Dictionary = kids[i]
		rows.append([0 if custom == NAMED and String(c["heir_id"]) == named_id else 1, born(c), i, c])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a.slice(0, 3) < b.slice(0, 3))
	return rows.map(func(r: Array) -> Dictionary: return r[3])


## All who are grown, whoever has the claim first.
static func of(fam: ValleyFamily, slot: int) -> Array:
	var st := fam.state(slot)
	return ordered((st.get("children", []) as Array).filter(func(c: Dictionary) -> bool: return fam.is_grown(c)), law(fam, slot), String(st.get("designated_heir_id", "")))


## The share whoever is passed over asks for, of a purse of `cp`.
static func share_of(cp: int) -> int:
	return clampi(cp * int(HouseholdDay.num("heirs", "share_pct")) / 100, int(HouseholdDay.num("heirs", "share_least")), int(HouseholdDay.num("heirs", "share_most")))


## What is left of the purse when the tenth is paid.
static func purse_left(cp: int) -> int:
	return cp - int(floor(float(cp) * FamilyHeirPetsSim.DEFAULT_INHERITANCE_TAX))


static func _names(kids: Array) -> String:
	var out := ""
	for c: Dictionary in kids:
		out = String(c["given_name"]) if out == "" else word("and", {"a": out, "b": c["given_name"]})
	return out


## The one child there was: that there is no other, or that the others are too small. `left`: those who are not on the road.
static func only_words(left: Array) -> String:
	return word("only") if left.is_empty() else word("only_grown_one" if left.size() == 1 else "only_grown", {"others": _names(left)})


## The card at a death with more than one to choose from.
static func card(fam: ValleyFamily, slot: int, told: Dictionary) -> Dictionary:
	var custom := law(fam, slot)
	var heirs := of(fam, slot)
	var st := fam.state(slot)
	var first: Dictionary = heirs[0]
	var left := purse_left(fam.coin(slot))
	var by_age := ordered(st.get("children", []), ELDEST, "")
	var rows: Array = []
	for c: Dictionary in heirs:
		var nth := by_age.find(c)
		var said: Array = [word("nth_%d" % clampi(nth + 1, 1, 4))]
		if c.has("born_day"):
			said.append(word("born", {"days": VoiceWords.count(maxi(0, fam.day() - born(c)), "day")}))
		var lead := ", ".join(PackedStringArray(said)) + ". "
		if c == first:
			lead += word("claim_" + custom if custom == ELDEST or String(c["heir_id"]) == String(st.get("designated_heir_id", "")) else "claim_eldest")
		else:
			lead += word("passes", {"first": String(first["given_name"]), "share": VoiceWords.money(share_of(left))})
		rows.append({"id": "heir:" + String(c["heir_id"]), "text": word("choose", {"heir": "%s %s" % [c["given_name"], c["surname"]]}), "enabled": true, "hint": lead})
	var small := (st.get("children", []) as Array).filter(func(c: Dictionary) -> bool: return not fam.is_grown(c))
	var body := String(told["how"]) + "\n\n" + word("law_" + custom)
	if not small.is_empty():
		body += "\n\n" + word("small_one" if small.size() == 1 else "small", {"others": _names(small)})
	var own := PackedStringArray()
	for h: Dictionary in ValleyHoldings.holdings(fam._session(), slot):
		if String(h["kind"]) in ["house", "estate", "wood"]:
			own.append(String(h["name"]))
	return {"title": word("title"), "subtitle": String(told["name"]), "body": body, "choices": rows, "show_hints": true, "realm_material": "manuscript",
		"facts": [{"k": word("fact_purse"), "v": word("fact_purse_v", {"coin": VoiceWords.money(left)})}, {"k": word("fact_house"), "v": ", ".join(own) if not own.is_empty() else word("fact_no_house")}]}


## Before the road is handed on: whoever the custom had first and `chosen` is not: {} when it is as the custom has it.
static func passed(fam: ValleyFamily, slot: int, chosen: String) -> Dictionary:
	var l := of(fam, slot)
	return l[0] if not l.is_empty() and String((l[0] as Dictionary)["heir_id"]) != chosen and planted != "tame" else {}


## `heir_id` was passed over: cold to whoever has the road now, and a share asked for. Grudges against the one before are buried with them.
static func pass_over(fam: ValleyFamily, slot: int, heir_id: String) -> void:
	for c: Dictionary in fam._live_state(slot).get("children", []):
		c.erase("passed")
		if String(c["heir_id"]) != heir_id:
			continue
		c["passed"] = {"cp": share_of(fam.coin(slot)), "day": fam.day()}
		c["bond"] = mini(int(c.get("bond", 0)), int(HouseholdDay.num("heirs", "cold_bond")))
		_opinion(fam, slot, c, -int(HouseholdDay.num("heirs", "cold_pm")))


static func _opinion(fam: ValleyFamily, slot: int, c: Dictionary, by: int) -> void:
	var store := fam._store()
	if store != null and int(c.get("person", 0)) != 0:
		store.call(&"nudge_rel", int(c["person"]), fam._player_person(slot), by, 0, 0)


## The share is paid over: what is said to it.
static func settle(fam: ValleyFamily, slot: int, c: Dictionary) -> String:
	var owed: Dictionary = c.get("passed", {})
	if owed.is_empty():
		return ""
	if not fam._pay(slot, int(owed["cp"]), int(c.get("person", 0))):
		return word("share_poor")
	c.erase("passed")
	c["bond"] = maxi(int(c.get("bond", 0)), int(HouseholdDay.num("day", "bond_start")))
	_opinion(fam, slot, c, int(HouseholdDay.num("heirs", "cold_pm")))
	return word("share_paid")
