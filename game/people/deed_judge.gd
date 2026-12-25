class_name DeedJudge
extends RefCounted
## The canonical deed judgement (data/dialogue/deed_surfacing.json -> judgement; DIALOGUE.md §6):
##   J = base + Σ pole_weight · pole_strength/100 + victim term + beneficiary term + flag terms, clamped −100..100.
## One table drives both what NPCs say (reactions) and what they do (opinion delta = J · people.opinion_volatility / 4,
## on the −100..100 scale; ×10 for permille edges). Integer maths only (it runs in the sim stub).
## Kinds without a row (35–40) are judged as the contract says: 36–39 as Theft, 40 as Vandalism, 35 as Assault.

const E := preload("res://people/people_enums.gd")
const D := preload("res://people/people_data.gd")

const HARMFUL := [&"Kill", &"Wound", &"Assault", &"Theft", &"Arson", &"Vandalism", &"Trespass", &"Threaten", &"Lie",
	&"Desecrate", &"Imprison", &"Bewitch", &"Betray", &"Defeat", &"Poison", &"Poach", &"Pickpocket", &"Plant",
	&"LockPicked", &"Dig", &"Bribe"]
const HELPFUL := [&"Rescue", &"Heal", &"Gift", &"Free", &"Extinguish", &"Repair", &"Spared", &"Trade", &"Mediate"]
const CRIMES := [&"Kill", &"Wound", &"Assault", &"Theft", &"Arson", &"Vandalism", &"Desecrate", &"Pickpocket",
	&"LockPicked", &"Poison", &"Poach", &"Plant", &"Threaten", &"Bribe",
	&"IllegalCasting"]        # cloud SK magic (MagicLaw)
## Deeds that are a crime only as one thing: a side betrayed is no matter for the watch, the town itself is (SiegeTurncoat).
const CRIME_SUBKINDS := {&"Betray": [&"own_town"]}
const FALLBACK := {&"Poach": &"Theft", &"Pickpocket": &"Theft", &"Plant": &"Theft", &"LockPicked": &"Theft",
	&"Dig": &"Vandalism", &"Poison": &"Assault"}

static var _table: Dictionary = {}
static var _table_lock := Mutex.new()      # workers may ask first


static func table() -> Dictionary:
	_table_lock.lock()
	var got := _table_locked()
	_table_lock.unlock()
	return got


static func _table_locked() -> Dictionary:
	if _table.is_empty():
		var d: Variant = D.data("dialogue/deed_surfacing.json")
		_table = (d as Dictionary).get("judgement", {}) if d is Dictionary else {}
	return _table


static func row(kind: StringName) -> Dictionary:
	var deeds: Dictionary = table().get("deeds", {})
	var k := "deed.%s" % kind
	if deeds.has(k):
		return deeds[k]
	if FALLBACK.has(kind):
		return deeds.get("deed.%s" % str(FALLBACK[kind]), {})
	return {}


static func is_harmful(kind: StringName) -> bool:
	return kind in HARMFUL


static func is_crime(kind: StringName, subkind: StringName = &"") -> bool:
	return kind in CRIMES or (subkind != &"" and subkind in (CRIME_SUBKINDS.get(kind, []) as Array))


## A crime as the watch charges it ("theft", "bribery"): what a fine is for, in the words of every card and voice.
static func crime_word(kind: String) -> String:
	match kind:
		"Theft", "Pickpocket":
			return "theft"
		"Assault", "Wound":
			return "assault"
		"Kill":
			return "murder"
		"Vandalism":
			return "damage to property"
		"Fine":
			return "an unpaid fine"
		"Bribe":
			return "bribery"
		"Threaten":
			return "making threats"
		"LockPicked":
			return "breaking a lock"
		"Poison":
			return "poisoning"
		"Poach":
			return "poaching"
		"Plant":
			return "planting stolen goods"
		"Desecrate":
			return "desecration"
		"Betray":
			return "plotting"
	return kind.capitalize().to_lower()


## The charge crime event `ev` (a store event row) is: a bribe says whether it was the watch, and whether it was taken.
static func charge_word(store: Object, ev: Dictionary) -> String:
	var dk := int(ev.get("deed_kind", -1))
	if dk < 0 or dk >= E.DEED_KINDS.size():
		return ""
	var victim: Dictionary = store.persons.get(_actor(ev, E.R_VICTIM), {})
	if E.DEED_KINDS[dk] == &"Bribe" and not victim.is_empty() and StringName(store.token(int(victim.role))) == &"role.guard":
		return "trying to bribe the watch" if StringName(store.token(int(ev.subkind))) == &"refused" else "bribing the watch"
	return crime_word(String(E.DEED_KINDS[dk]))


## Whether `who` took the bribe of event `ev`: what is taken is kept. They bring no warrant for it, tell nobody, and do
## not speak of it. Anybody else who saw it may.
static func took_bribe(store: Object, who: int, ev: Dictionary) -> bool:
	return int(ev.get("deed_kind", -1)) == E.deed_kind(&"Bribe") and _actor(ev, E.R_VICTIM) == who \
		and int((ev.get("payload", [0]) as Array)[0]) > 0 and StringName(store.token(int(ev.subkind))) != &"refused"


## J of `judge` (a Person id) about Event `ev` (a store event row). Returns 0 for non-Deed events.
static func judge(store: Object, judge_id: int, ev: Dictionary) -> int:
	if ev.is_empty() or int(ev.kind) != E.event_kind(&"Deed"):
		return 0
	var kind: StringName = E.DEED_KINDS[int(ev.deed_kind)]
	var r := row(kind)
	if r.is_empty():
		return 0
	var p: Dictionary = store.persons.get(judge_id, {})
	if p.is_empty():
		return 0
	var traits: Array = p.traits
	var j100 := int(r.get("base", 0)) * 100                 # work in hundredths
	var poles: Dictionary = r.get("poles", {})
	var sub: StringName = store.token(int(ev.subkind))
	var ov: Dictionary = r.get("subkind_override", {})
	if ov.has(String(sub)):
		var o: Dictionary = ov[String(sub)]
		j100 = int(o.get("base", 0)) * 100
		poles = o.get("poles", poles)
	for pn: String in poles:
		var s := E.pole(traits, StringName(pn))
		if s > 0:
			j100 += int(poles[pn]) * s
	var victim := _actor(ev, E.R_VICTIM)
	var agent := _actor(ev, E.R_AGENT)
	if victim != 0 and victim != judge_id:
		var op := int(store.opinion(judge_id, victim)) / 10            # −100..100
		var close: bool = (int(store.bonds(judge_id, victim)) & (E.B_KIN | E.B_SPOUSE | E.B_LOVER)) != 0
		var term := 0
		if is_harmful(kind):
			term = -60 * op
		elif kind in HELPFUL:
			term = 60 * op
		if close:
			term *= 2
		j100 += term
		if is_harmful(kind) and _flip_class(store, judge_id, victim):
			j100 += 5500
	if victim == judge_id:
		j100 += (-3000 if is_harmful(kind) else 3000)
	var ben := _actor(ev, E.R_BENEFICIARY)
	if ben != 0 and (ben == judge_id or store.same_household(ben, judge_id)):
		j100 += 4000
	var fl := int((ev.payload as Array)[1]) if (ev.payload as Array).size() > 1 else 0
	var flags: Dictionary = table().get("flags", {})
	for fname: String in [&"dishonour", &"false_accusation", &"aiding_fugitive"]:
		var bit: int = {"dishonour": E.DF_DISHONOUR, "false_accusation": E.DF_FALSE_ACCUSATION,
			"aiding_fugitive": E.DF_AIDING_FUGITIVE}[fname]
		if fl & bit and flags.has(fname):
			var f: Dictionary = flags[fname]
			j100 += int(f.get("base", 0)) * 100
			var fp: Dictionary = f.get("poles", {})
			for pn: String in fp:
				var s2 := E.pole(traits, StringName(pn))
				if s2 > 0:
					j100 += int(fp[pn]) * s2
	if fl & E.DF_PUBLIC:
		j100 = j100 * 125 / 100
	if fl & E.DF_SELF_DEFENCE:
		j100 = j100 * 30 / 100
	if agent == judge_id:
		j100 = absi(j100) / 2                                  # people excuse themselves
	return clampi(j100 / 100, -100, 100)


## Opinion delta in permille for an Info row arriving at `judge` about `ev`: J · volatility / 4 · 10, damped by hops.
static func opinion_delta(store: Object, judge_id: int, ev: Dictionary, hops: int) -> int:
	var j := judge(store, judge_id, ev)
	var vol_pm := int(round(float(store.knob("people.opinion_volatility", 1.0)) * 1000.0))
	return j * vol_pm / 400 / (1 + hops)


static func _actor(ev: Dictionary, role: int) -> int:
	for a: Array in ev.actors:
		if int(a[1]) == role:
			return int(a[0])
	return 0


static func _flip_class(store: Object, judge_id: int, victim: int) -> bool:
	var v: Dictionary = store.persons.get(victim, {})
	if v.is_empty():
		return false
	if StringName(store.token(int(v.role))) == &"role.criminal" or (int(v.flags) & E.P_OUTLAW):
		return true
	return (int(store.bonds(judge_id, victim)) & E.B_RIVAL) != 0
