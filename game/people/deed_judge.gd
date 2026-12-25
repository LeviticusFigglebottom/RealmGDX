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
	var zzt := Time.get_ticks_usec()
	_table_lock.lock()
	zzt = LoadTrace.zz(zzt, "deed_judge.gd table:30")
	var got := _table_locked()
	zzt = LoadTrace.zz(zzt, "deed_judge.gd table:31")
	_table_lock.unlock()
	zzt = LoadTrace.zz(zzt, "deed_judge.gd table:32")
	return got


static func _table_locked() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _table.is_empty():
		var d: Variant = D.data("dialogue/deed_surfacing.json")
		_table = (d as Dictionary).get("judgement", {}) if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "deed_judge.gd _table_locked:39")
	return _table


static func row(kind: StringName) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var deeds: Dictionary = table().get("deeds", {})
	zzt = LoadTrace.zz(zzt, "deed_judge.gd row:44")
	var k := "deed.%s" % kind
	zzt = LoadTrace.zz(zzt, "deed_judge.gd row:45")
	if deeds.has(k):
		return deeds[k]
	zzt = LoadTrace.zz(zzt, "deed_judge.gd row:47")
	if FALLBACK.has(kind):
		return deeds.get("deed.%s" % str(FALLBACK[kind]), {})
	zzt = LoadTrace.zz(zzt, "deed_judge.gd row:49")
	return {}


static func is_harmful(kind: StringName) -> bool:
	var zzt := Time.get_ticks_usec()
	return kind in HARMFUL


static func is_crime(kind: StringName, subkind: StringName = &"") -> bool:
	var zzt := Time.get_ticks_usec()
	return kind in CRIMES or (subkind != &"" and subkind in (CRIME_SUBKINDS.get(kind, []) as Array))


## A crime as the watch charges it ("theft", "bribery"): what a fine is for, in the words of every card and voice.
static func crime_word(kind: String) -> String:
	var zzt := Time.get_ticks_usec()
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
	zzt = LoadTrace.zz(zzt, "deed_judge.gd crime_word:89")
	return kind.capitalize().to_lower()


## The charge crime event `ev` (a store event row) is: a bribe says whether it was the watch, and whether it was taken.
static func charge_word(store: Object, ev: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var dk := int(ev.get("deed_kind", -1))
	zzt = LoadTrace.zz(zzt, "deed_judge.gd charge_word:95")
	if dk < 0 or dk >= E.DEED_KINDS.size():
		return ""
	zzt = LoadTrace.zz(zzt, "deed_judge.gd charge_word:97")
	var victim: Dictionary = store.persons.get(_actor(ev, E.R_VICTIM), {})
	zzt = LoadTrace.zz(zzt, "deed_judge.gd charge_word:98")
	if E.DEED_KINDS[dk] == &"Bribe" and not victim.is_empty() and StringName(store.token(int(victim.role))) == &"role.guard":
		return "trying to bribe the watch" if StringName(store.token(int(ev.subkind))) == &"refused" else "bribing the watch"
	zzt = LoadTrace.zz(zzt, "deed_judge.gd charge_word:100")
	return crime_word(String(E.DEED_KINDS[dk]))


## Whether `who` took the bribe of event `ev`: what is taken is kept. They bring no warrant for it, tell nobody, and do
## not speak of it. Anybody else who saw it may.
static func took_bribe(store: Object, who: int, ev: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return int(ev.get("deed_kind", -1)) == E.deed_kind(&"Bribe") and _actor(ev, E.R_VICTIM) == who \
		and int((ev.get("payload", [0]) as Array)[0]) > 0 and StringName(store.token(int(ev.subkind))) != &"refused"


## J of `judge` (a Person id) about Event `ev` (a store event row). Returns 0 for non-Deed events.
static func judge(store: Object, judge_id: int, ev: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	if ev.is_empty() or int(ev.kind) != E.event_kind(&"Deed"):
		return 0
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:114")
	var kind: StringName = E.DEED_KINDS[int(ev.deed_kind)]
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:115")
	var r := row(kind)
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:116")
	if r.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:118")
	var p: Dictionary = store.persons.get(judge_id, {})
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:119")
	if p.is_empty():
		return 0
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:121")
	var traits: Array = p.traits
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:122")
	var j100 := int(r.get("base", 0)) * 100                 # work in hundredths
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:123")
	var poles: Dictionary = r.get("poles", {})
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:124")
	var sub: StringName = store.token(int(ev.subkind))
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:125")
	var ov: Dictionary = r.get("subkind_override", {})
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:126")
	if ov.has(String(sub)):
		var o: Dictionary = ov[String(sub)]
		j100 = int(o.get("base", 0)) * 100
		poles = o.get("poles", poles)
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:130")
	for pn: String in poles:
		var s := E.pole(traits, StringName(pn))
		if s > 0:
			j100 += int(poles[pn]) * s
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:134")
	var victim := _actor(ev, E.R_VICTIM)
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:135")
	var agent := _actor(ev, E.R_AGENT)
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:136")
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
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:149")
	if victim == judge_id:
		j100 += (-3000 if is_harmful(kind) else 3000)
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:151")
	var ben := _actor(ev, E.R_BENEFICIARY)
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:152")
	if ben != 0 and (ben == judge_id or store.same_household(ben, judge_id)):
		j100 += 4000
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:154")
	var fl := int((ev.payload as Array)[1]) if (ev.payload as Array).size() > 1 else 0
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:155")
	var flags: Dictionary = table().get("flags", {})
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:156")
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
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:167")
	if fl & E.DF_PUBLIC:
		j100 = j100 * 125 / 100
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:169")
	if fl & E.DF_SELF_DEFENCE:
		j100 = j100 * 30 / 100
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:171")
	if agent == judge_id:
		j100 = absi(j100) / 2                                  # people excuse themselves
	zzt = LoadTrace.zz(zzt, "deed_judge.gd judge:173")
	return clampi(j100 / 100, -100, 100)


## Opinion delta in permille for an Info row arriving at `judge` about `ev`: J · volatility / 4 · 10, damped by hops.
static func opinion_delta(store: Object, judge_id: int, ev: Dictionary, hops: int) -> int:
	var zzt := Time.get_ticks_usec()
	var j := judge(store, judge_id, ev)
	zzt = LoadTrace.zz(zzt, "deed_judge.gd opinion_delta:179")
	var vol_pm := int(round(float(store.knob("people.opinion_volatility", 1.0)) * 1000.0))
	zzt = LoadTrace.zz(zzt, "deed_judge.gd opinion_delta:180")
	return j * vol_pm / 400 / (1 + hops)


static func _actor(ev: Dictionary, role: int) -> int:
	var zzt := Time.get_ticks_usec()
	for a: Array in ev.actors:
		if int(a[1]) == role:
			return int(a[0])
	zzt = LoadTrace.zz(zzt, "deed_judge.gd _actor:187")
	return 0


static func _flip_class(store: Object, judge_id: int, victim: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var v: Dictionary = store.persons.get(victim, {})
	zzt = LoadTrace.zz(zzt, "deed_judge.gd _flip_class:192")
	if v.is_empty():
		return false
	zzt = LoadTrace.zz(zzt, "deed_judge.gd _flip_class:194")
	if StringName(store.token(int(v.role))) == &"role.criminal" or (int(v.flags) & E.P_OUTLAW):
		return true
	zzt = LoadTrace.zz(zzt, "deed_judge.gd _flip_class:196")
	return (int(store.bonds(judge_id, victim)) & E.B_RIVAL) != 0
