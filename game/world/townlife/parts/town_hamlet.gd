class_name TownHamlet
extends RefCounted
## Cloud MQ (docs/cloud/mq/HAMLETS.md): a hamlet whose matter is over asks more or less for its goods for a while (TownParts "hamlet"),
## and while it is open whoever keeps a counter there has heard of it (TownAbout).


func price_bp(_tl: Object, lv: Node, biz: Dictionary) -> int:
	var b := ValleyHamlets.book(lv)
	var bp := 0
	if b != null:
		for run: Dictionary in b.runs(int(lv.get(&"local_slot"))).values():
			if "s" + String(run["sid"]) == String(biz.get("sid", "")):
				bp += HamletBook.price_bp(run, ValleyHamlets.today(lv))
	return bp


const PART := "hamlet"
var _keeper := ""             # who keeps the house whose card is open: they do not speak of themselves as of another


## Whoever keeps the house and has a part in what is going on is spoken to of it from its card too (QA AUDIT_10, 7: the compass led to
## a smith at her wharf, and the key knew only the wharf).
func extra_choices(_tl: Object, lv: Node, biz: Dictionary, _st: Dictionary) -> Array:
	_keeper = String(biz.get("keeper", ""))
	return part_of(lv, biz).map(func(r: Dictionary) -> Dictionary:
		return {"id": "%s:%s" % [PART, r["key"]], "text": HamletBook.word("card_talk", {"who": r["who"], "about": r["about"]}), "enabled": true, "hint": HamletBook.word("card_talk_hint")})


## The matters the keeper of `biz` has a part in now: [{key, who, about}].
static func part_of(lv: Node, biz: Dictionary) -> Array:
	var b := ValleyHamlets.book(lv)
	var out: Array = []
	for run: Dictionary in (b.runs(int(lv.get(&"local_slot"))).values() if b != null else []):
		if not HamletBook.open(run):
			continue
		for role: String in run["people"]:
			var p: Dictionary = run["people"][role]
			var far := int(p["far"]) == 1
			if String(p["name"]) == String(biz.get("keeper", "")) and "s" + String(run["other_sid"] if far else run["sid"]) == String(biz.get("sid", "")) and (not far or String(run["state"]) == "asked"):
				out.append({"key": p["key"], "who": HamletBook.args(run)[role], "about": HamletBook.args(run)["about"]})
	return out


func choose(tl: Object, lv: Node, _biz: Dictionary, id: String) -> Dictionary:
	(tl as TownLife).choose(lv, "leave")
	return {"ok": not SettlementTalk.of(lv).talk_to_key(id.trim_prefix(PART + ":")).is_empty(), "text": ""}


## "Ask about the town" at a counter: whom to ask about the matter, or what came of it.
func about_more(_tl: Object, lv: Node, sid: String) -> Array:
	var b := ValleyHamlets.book(lv)
	for run: Dictionary in (b.runs(int(lv.get(&"local_slot"))).values() if b != null else []):
		if "s" + String(run["sid"]) != sid:
			continue
		if HamletBook.open(run):
			var mine: bool = _tl != null and (run["people"] as Dictionary).values().any(func(p: Dictionary) -> bool: return String(p["name"]) == _keeper)
			return [] if mine else [HamletBook.hint(run)]
		var said := HamletBook.says_of_it(run, String(run["id"]), ValleyHamlets._tick(lv.get(&"session")))
		if said != "":
			return [said]
	return []
