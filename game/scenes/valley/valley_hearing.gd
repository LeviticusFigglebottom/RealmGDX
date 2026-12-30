extends RefCounted
## Cloud X (docs/cloud/x/law.md, "The witnesses speak"): before he pleads, up to two of those who can speak of his charges say
## what they know, each in the words of their nature, and he may answer each once, in the one way that suits them. Swayed, their
## word weighs a third; not swayed, they are surer than before and it weighs more (TrialSim's credibility). Whoever pleads without
## asking hears them all the same, in the verdict's card.
##
## The answer is tried as an attitude (DialogueService: charm by what he has learnt, a look by his might and name), judged by the
## witness's own nature. One throw a witness and crime, the same whenever it is asked. Words: the theme's law/testimony.json.
## Kept in ValleyLaw's slot state, `hearing`: {"<person>:<event>": 1 swayed, -1 surer, 0 left as it was}.

const E := preload("res://people/people_enums.gd")
const Ctx := preload("res://dialogue/dialogue_context.gd")
const SUB := "law/testimony.json"
const MOST := 2
const CREDIT := {1: 0.35, 0: 1.0, -1: 1.3}
const LEAN := 30                 # from here on a trait says how somebody speaks
const LIKES := 150               # permille: from here on they like him
const NIGHT := [21, 5]
const DRAW_YES := 0x4C41
const DRAW_WORDS := 0x4C42


static func doc() -> Dictionary:
	var d: Variant = ThemeData.cached_json(SUB)
	return d if d is Dictionary else {}


static func key_of(w: Dictionary) -> String:
	return "%d:%d" % [int(w["witness_id"]), int(w.get("ev", 0))]


## Those who are called: the first of the court's witnesses, eyes before ears.
static func called(lw: ValleyLaw, slot: int) -> Array:
	return lw.court_witnesses(slot).slice(0, MOST)


## The next who has not been heard out, {} when none is left.
static func next(lw: ValleyLaw, slot: int) -> Dictionary:
	var heard := lw.hearing(slot)
	for w: Dictionary in called(lw, slot):
		if not heard.has(key_of(w)):
			return w
	return {}


static func credit(lw: ValleyLaw, slot: int, person: int, ev: int) -> float:
	return float(CREDIT[clampi(int(lw.hearing(slot).get("%d:%d" % [person, ev], 0)), -1, 1)])


static func _pole(lw: ValleyLaw, person: int, pole: StringName) -> int:
	return E.pole(lw.store().persons[person].traits, pole)


static func _pick(lw: ValleyLaw, w: Dictionary, pool: Array, salt: int) -> String:
	if pool.is_empty():
		return ""
	return String(pool[RealmRng.draw_int_range(int(lw.store().seed), int(w["witness_id"]), RealmRng.STREAM_POL_VERDICT, DRAW_WORDS + salt, int(w["ev"]), 0, pool.size() - 1)])


static func _fill(lw: ValleyLaw, w: Dictionary, line: String) -> String:
	var crime := ""
	for ch: Dictionary in lw.open_charges(int(w["slot"])):
		if int(ch.ev) == int(w["ev"]):
			crime = lw.charge_word(ch)
	return line.format({"name": String(lw.store().first_name(int(w["witness_id"]))), "crime": crime})


## What they say: the crime and how they know it, then a word by their nature.
static func speech(lw: ValleyLaw, w: Dictionary) -> String:
	var d := doc()
	var ev: Dictionary = lw.store().events.get(int(w["ev"]), {})
	if d.is_empty() or ev.is_empty():
		return ""
	var kind := String(E.DEED_KINDS[int(ev.deed_kind)])
	kind = "Blood" if kind in RealmLawBook.BLOOD_CRIMES else ("Theft" if kind in ["Theft", "Pickpocket"] else kind)
	var by_kind: Dictionary = (d["speech"] as Dictionary).get(kind, (d["speech"] as Dictionary)["other"])
	var how := "victim" if PeopleSim._actor(ev, E.R_VICTIM) == int(w["witness_id"]) else ("saw" if int(w["hops"]) == 0 else "heard")
	var nature := "plain"
	for row: Array in [["timid", _pole(lw, int(w["witness_id"]), &"timid")], ["hot", _pole(lw, int(w["witness_id"]), &"hot")],
			["greedy", _pole(lw, int(w["witness_id"]), &"greedy")], ["honest", _pole(lw, int(w["witness_id"]), &"honest")]]:
		if int(row[1]) >= LEAN:
			nature = String(row[0])
			break
	return _fill(lw, w, (_pick(lw, w, by_kind[how], 0) + " " + _pick(lw, w, (d["tail"] as Dictionary)[nature], 1)).strip_edges().replace("\" \"", " "))      # one speech, one pair of quotes


## The one answer that suits this witness: a key of `ways`.
static func way(lw: ValleyLaw, w: Dictionary) -> String:
	var ev: Dictionary = lw.store().events.get(int(w["ev"]), {})
	var hour := posmod(int(ev.get("tick", 720)), 1440) / 60
	if int(w["hops"]) > 0:
		return "hearsay"
	if hour >= int(NIGHT[0]) or hour < int(NIGHT[1]):
		return "dark"
	if _pole(lw, int(w["witness_id"]), &"timid") >= LEAN:
		return "look"
	return "kindness" if int(lw.store().opinion(int(w["witness_id"]), lw.person(int(w["slot"])))) >= LIKES else "doubt"


static func ask_words(lw: ValleyLaw, w: Dictionary) -> String:
	return _fill(lw, w, String(((doc()["ways"] as Dictionary)[way(lw, w)] as Dictionary)["ask"]))


static func chance(lw: ValleyLaw, w: Dictionary) -> float:
	var row: Dictionary = (doc()["ways"] as Dictionary)[way(lw, w)]
	var dl: Object = lw.deeds()
	var pid := lw.person(int(w["slot"]))
	var npc := int(w["witness_id"])
	var c: Dictionary = Ctx.build(dl.store, npc, pid, dl.dialogue.memory(pid), dl.dialogue.overrides_for(pid))
	return float(dl.dialogue.attitude_p(String(row["verb"]), pid, npc, c, {"add": float(row["add"])}))


## He answers `w`: {ok, line}. A second answer to the same witness changes nothing.
static func answer(lw: ValleyLaw, slot: int, w: Dictionary) -> Dictionary:
	if lw.hearing(slot).has(key_of(w)):
		return {"ok": false, "line": ""}
	var row: Dictionary = (doc()["ways"] as Dictionary)[way(lw, w)]
	var p := chance(lw, w)
	var ok := RealmRng.draw_f01(int(lw.store().seed), int(w["witness_id"]), RealmRng.STREAM_POL_VERDICT, DRAW_YES, int(w["ev"])) < p
	var line := _fill(lw, w, _pick(lw, w, row["yes" if ok else "no"], 2))
	var d: Object = lw.deeds().dialogue                   # he learns by it, as in any talk (SkHooksPresence reads the newest try)
	d.attitude_seq += 1
	d.last_attitude = {"seq": d.attitude_seq, "verb": String(row["verb"]), "ok": ok, "npc": int(w["witness_id"]), "player": lw.person(slot), "p": p}
	lw.note_hearing(slot, key_of(w), 1 if ok else -1)
	return {"ok": ok, "line": line}


## What all who are called have to say, for the verdict's card.
static func said(lw: ValleyLaw, slot: int) -> Array:
	return called(lw, slot).map(func(w: Dictionary) -> String: return "%s: %s" % [String(w["name"]), speech(lw, w)])
