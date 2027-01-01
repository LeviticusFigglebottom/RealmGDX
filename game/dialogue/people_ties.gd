class_name PeopleTies
extends RefCounted
## Cloud MQ (SPEC_LEDGER G049, G027): two things a townsman knows and never said. Whom somebody is tied to (their strongest
## bond or feeling in the PersonStore, and what they are quarrelling over today), and the Chronicle's news in words.
## Read-only; the words are data (matters/matters.json "ties").

const STRONG := 350              # an opinion this strong is known to the town


## One sentence about `subj`'s nearest tie to a third person ("" when there is none worth telling). `seed_v` picks the words.
static func line(store: Object, npc: int, subj: int, seed_v: int) -> String:
	var ties: Dictionary = TownMatters.data().get("ties", {})
	var first := String(store.call(&"first_name", subj))
	var key := String(((store.get(&"extra") as Dictionary).get(subj, {}) as Dictionary).get("key", ""))
	var odds: Dictionary = store.get_meta(&"at_odds", {})
	var me := String(((store.get(&"extra") as Dictionary).get(npc, {}) as Dictionary).get("key", ""))
	if odds.has(key) and not odds.has(me):
		return _pick(ties, "now", seed_v).format(odds[key])
	var best := {}
	var best_v := -1
	for r: Dictionary in store.call(&"relationships", subj):
		var to := int(r["to"])
		var persons: Dictionary = store.get(&"persons")
		if to == npc or bool(store.call(&"is_player", to)) or not persons.has(to) or (int(persons[to].flags) & PeopleEnums.P_ALIVE) == 0 or (int(persons[to].flags) & PeopleEnums.P_OUTLAW) != 0:
			continue
		var kind := _kind(int(r["bonds"]), int(r["opinion"]))
		var v := absi(int(r["opinion"])) + (1000 if int(r["bonds"]) != 0 else 0)
		if kind != "" and (v > best_v or (v == best_v and to < int(best.get("to", 0)))):
			best_v = v
			best = {"to": to, "kind": kind}
	if best.is_empty():
		return ""
	var third := String(((store.get(&"extra") as Dictionary).get(int(best["to"]), {}) as Dictionary).get("key", ""))
	var why: Dictionary = ties.get("why", {})
	var reason := HomeCast.reason(key, third) if HomeCast.on() else String(why.get("%s|%s" % [key, third], why.get("%s|%s" % [third, key], "")))
	return (_pick(ties, String(best["kind"]), seed_v).format({"first": first, "third": String(store.call(&"first_name", int(best["to"])))}) + " " + reason).strip_edges()


static func _kind(bonds: int, opinion: int) -> String:
	for bit: int in [PeopleEnums.B_RIVAL, PeopleEnums.B_SPOUSE, PeopleEnums.B_KIN, PeopleEnums.B_MENTOR, PeopleEnums.B_DEBT, PeopleEnums.B_OATH]:   # a lover is nobody's business
		if bonds & bit:
			return String(PeopleEnums.BOND_NAMES[bit])
	return "likes" if opinion >= STRONG else ("dislikes" if opinion <= -STRONG else "")


static func _pick(ties: Dictionary, kind: String, seed_v: int) -> String:
	var a: Array = ties.get(kind, [""])
	return String(a[posmod(seed_v, a.size())])


## The Chronicle's line ("WAR       the Kingdom of X declares war on Y") as somebody would say it; "" for its bookkeeping.
static func news_words(text: String) -> String:
	var body := String(ChronicleFormat.parse_event_line(text, 0).get("body", text)).strip_edges()
	var tag := RegEx.create_from_string("^[A-Z][A-Z ]*[A-Z]\\s{2,}|^[A-Z]{3,}\\s+")
	var m := tag.search(body)
	if m != null:
		body = body.substr(m.get_end()).strip_edges()
	if text.contains("SITUATION") or body == "":
		return ""
	body = RegEx.create_from_string("\\s*\\((strike|scholar|official|merchant|noble|priest|guard|soldier)[^)]*\\)").sub(body, "", true)
	var at := text.find(body.substr(1, 6))                  # the page's capital back to what the line had: it is said in the middle of a sentence
	if at > 0:
		body = text.substr(at - 1, 1) + body.substr(1)
	body = ChronicleFormat.homeward(body)
	return body.replace("1 settlements break away", "one town breaks away").replace("settlements break away", "towns break away").trim_suffix(".")
