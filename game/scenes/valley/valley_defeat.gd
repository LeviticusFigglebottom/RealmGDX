extends RefCounted
## What a downed player wakes to in the valley (data/combat/defeat.json, owner decision 5): the journey's
## combat.defeat_outcomes, combat.npc_mercy and combat.wounds decide it, not a fixed get-up.
##
## LivingValley calls `resolve` when the hero goes down (the victor kind and traits come from RigActor's `downed`
## signal) and `apply` when the down ends. Pure data in, a plan out, so the rules are testable without a scene:
##   outcome  drawn from DefeatRules.weights(victor, traits, enabled, overrides) on the journey's seed and the down's
##            sequence number. combat.npc_mercy below 1 leaves part of the weight unspared: `left` (no one spares or
##            tends you: you wake where you fell (clear of the foes, LivingValley._wake_clear_of_foes), 6 hours later,
##            at 10% health; defeat.json `fallback`, second
##            clause). Above 1 victors are gentler: the wound chance is divided by it.
##   effects  per outcome (WAKE): hours that pass, health on waking, the share of the purse taken (robbed; captured:
##            the ransom), a debt paid from the purse (debt: the one who patched you up).
##   wound    rolled at DefeatRules.wound_chance (combat.wounds: off 0, rare 0.1, normal 0.25, harsh 0.45); severity
##            on defeat.json `wounds.severity_weights`, `maimed` only at harsh. A wound lowers the hero's greatest
##            health for the rest of the session (WOUND_MAX_HP).
## Bounded: at most half the purse, at most 10 hours, never death (permadeath is the ironman rule, not this).

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const DefeatRulesT := preload("res://combat/defeat_rules.gd")

const WAKE := {
	&"rescued": {"hours": 4, "hp": 0.5, "coin_share": 0.0, "debt_cp": 0},
	&"robbed": {"hours": 2, "hp": 0.25, "coin_share": 0.5, "debt_cp": 0},
	&"debt": {"hours": 4, "hp": 0.4, "coin_share": 0.0, "debt_cp": 30},
	&"captured": {"hours": 10, "hp": 0.3, "coin_share": 0.25, "debt_cp": 0},
	&"none": {"hours": 0, "hp": 0.4, "coin_share": 0.0, "debt_cp": 0},
	&"left": {"hours": 6, "hp": 0.1, "coin_share": 0.0, "debt_cp": 0},
}
## Victors who take no prisoners: "held until a ransom was paid" was said of wolves.
const KEEPS_NOBODY: Array[StringName] = [&"beast", &"undead", &"environment"]
const WOUND_MAX_HP := {&"minor": 0.9, &"moderate": 0.8, &"major": 0.7, &"maimed": 0.6}
## Cloud X (QA audit 1 round 2 #2): the words say where he wakes (LivingValley._wake_clear_of_foes): never among the
## foes that downed him. Rescued or patched up: brought to safety; otherwise left clear of the fight.
const WAKE_TEXT := {
	&"rescued": "valley.defeat.someone_found_you_carried_you",
	&"robbed": "valley.defeat.you_come_to_with_a_lighter",
	&"debt": "valley.defeat.a_stranger_patched_you_up_on",
	&"captured": "valley.defeat.you_were_held_until_a_ransom",
	&"none": "valley.defeat.you_get_back_on_your_feet_clear",
	&"left": "valley.defeat.no_one_spared_you_a_glance_you",
}
const WOUND_TEXT := {
	&"minor": "valley.defeat.a_wound_from_the_fight_still",
	&"moderate": "valley.defeat.a_deep_wound_from_the_fight",
	&"major": "valley.defeat.a_grievous_wound_from_the_fight",
	&"maimed": "valley.defeat.the_fight_has_maimed_you",
}


## Play review 23 (lane N fights): a fall in a road fight is this same defeat, told once. `lead` says who did it and
## where (wild_encounters.json words.fight_lost, "The toll-takers beat you down on the mill road."); the plan's own
## words say what came of it. The road's journal and the wake's toast carry this one text.
static func told_by(plan: Dictionary, lead: String) -> String:
	var zzt := Time.get_ticks_usec()
	var rest := String(plan.get("text", ScreenWords.w(WAKE_TEXT[&"none"])))
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd told_by:56")
	if lead.strip_edges() == "":
		return rest
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd told_by:58")
	return "%s %s" % [lead.strip_edges(), rest]


## The journey's enabled outcomes (combat.defeat_outcomes, else the schema default list).
static func enabled_outcomes(ov: Dictionary) -> Array:
	var zzt := Time.get_ticks_usec()
	if ov.get("combat.defeat_outcomes") is Array:
		return (ov["combat.defeat_outcomes"] as Array).duplicate()
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd enabled_outcomes:65")
	return (CombatData.knob_defaults().get("combat.defeat_outcomes", []) as Array).duplicate()


const DRAW_OUTCOME := 1
const DRAW_WOUND := 2
const DRAW_SEVERITY := 3


## One draw of the defeat keyed by `seed`: the shared counter stream, never an engine generator.
static func _draw(seed: int, which: int) -> float:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_f01(seed, 0, RealmRng.STREAM_PLR_DEFEAT, which)


## The plan for one defeat. `coin` is the purse (copper) when the hero fell; `seed` a deterministic draw key.
static func resolve(victor_kind: StringName, traits: Dictionary, ov: Dictionary, coin: int, seed: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var vk := victor_kind if victor_kind != &"" else &"bandit"
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:81")
	var enabled := enabled_outcomes(ov)
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:82")
	var spared: Dictionary = DefeatRulesT.weights(vk, traits, enabled, ov)
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:83")
	var base: Dictionary = DefeatRulesT.weights(vk, traits, enabled, {})
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:84")
	var spared_total := 0.0
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:85")
	var base_total := 0.0
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:86")
	for k: Variant in spared:
		spared_total += float(spared[k])
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:88")
	for k: Variant in base:
		base_total += float(base[k])
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:90")
	var mercy := DefeatRulesT.npc_mercy_scale(ov)
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:91")
	var w := spared.duplicate()
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:92")
	if mercy < 1.0 and base_total > 0.0:
		w[&"left"] = base_total * (1.0 - mercy)
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:94")
	var total := 0.0
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:95")
	for k: Variant in w:
		total += float(w[k])
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:97")
	var outcome := &""
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:98")
	if total > 0.0:
		var r := _draw(seed, DRAW_OUTCOME) * total
		var keys := w.keys()
		keys.sort_custom(func(a: Variant, b: Variant) -> bool: return String(a) < String(b))
		for k: Variant in keys:
			r -= float(w[k])
			if r <= 0.0 and float(w[k]) > 0.0:
				outcome = StringName(k)
				break
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:107")
	if outcome == &"":
		# defeat.json fallback: rescued, unless the journey disabled that too; then left where you fell.
		outcome = DefeatRulesT.FALLBACK if (enabled.is_empty() or String(DefeatRulesT.FALLBACK) in enabled) else &"left"
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:110")
	if outcome == &"captured" and vk in KEEPS_NOBODY:
		outcome = &"rescued"            # a wolf and a heap of bones ask no ransom
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:112")
	var wake: Dictionary = WAKE.get(outcome, WAKE[&"rescued"])
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:113")
	var taken := mini(coin, int(floor(float(coin) * float(wake["coin_share"]))) + int(wake["debt_cp"]))
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:114")
	var chance := DefeatRulesT.wound_chance(ov)
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:115")
	if mercy > 1.0:
		chance /= mercy
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:117")
	var wound := &""
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:118")
	if _draw(seed, DRAW_WOUND) < chance:
		var sev := {&"minor": 6.0, &"moderate": 3.0, &"major": 1.0}
		if DefeatRulesT.harsh_wounds_enabled(ov):
			sev[&"maimed"] = 0.5
		var st := 0.0
		for k: Variant in sev:
			st += float(sev[k])
		var r2 := _draw(seed, DRAW_SEVERITY) * st
		for k: StringName in [&"minor", &"moderate", &"major", &"maimed"]:
			if not sev.has(k):
				continue
			r2 -= float(sev[k])
			if r2 <= 0.0:
				wound = k
				break
		if wound == &"":
			wound = &"minor"
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd resolve:135")
	return {
		"outcome": outcome,
		"victor": vk,
		"hours": int(wake["hours"]),
		"hp": float(wake["hp"]),
		"coin_taken": taken,
		"wound": wound,
		"wound_chance": chance,
		"text": ThemeData.word("defeat.%s" % String(outcome), ScreenWords.w(WAKE_TEXT.get(outcome, ""))),
		"wound_text": ScreenWords.w(WOUND_TEXT.get(wound, "")) if wound != &"" else "",
	}


## The card over the lost hours (LivingValley, ValleyPassage).
const HOURS_TITLE := "valley.defeat.darkness"
const HOURS_LINE := "valley.defeat.the_hours_go_by_without_you"


## Carries the plan out on the hero, the purse and the clock in one call. Returns the plan with what was applied.
## LivingValley does the same in three: `pay`, the hours behind a card (ValleyPassage), `rise`.
static func apply(plan: Dictionary, actor: Object, session: Object, slot: int, clock: Object) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	pay(plan, session, slot)
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd apply:157")
	var hours := int(plan.get("hours", 0))
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd apply:158")
	if hours > 0 and clock is Node and not clock.has_method(&"advance_minutes"):
		# Lane N (QA audit 1 item 8): `clock` is the valley; the hours pass where the player sees them (the sky with
		# the Chronicle). Moving the Chronicle alone said "Hours have passed" while the sky moved 4 minutes.
		ValleyOrientation.pass_minutes(clock as Node, hours * 60)
	elif hours > 0 and clock != null and clock.has_method(&"advance_minutes"):
		clock.call(&"advance_minutes", hours * 60)
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd apply:164")
	return rise(plan, actor, session, slot)


## What the defeat takes from the purse.
static func pay(plan: Dictionary, session: Object, slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var taken := int(plan.get("coin_taken", 0))
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd pay:170")
	if taken > 0 and session != null:
		var surf: Object = session.get(&"surfaces")
		if surf != null and surf.has_method(&"credit_coin"):
			surf.call(&"credit_coin", slot, -taken)
			if session.has_method(&"reconcile_purses"):
				session.call(&"reconcile_purses")


## The hours are over: the wound, the hero on his feet, the row in journey.defeats.
static func rise(plan: Dictionary, actor: Object, session: Object, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var done := plan.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd rise:181")
	var wound := StringName(plan.get("wound", &""))
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd rise:182")
	if actor != null:
		var vit: Object = actor.get(&"vitals")
		if wound != &"" and vit != null:
			vit.set(&"max_hp", float(vit.get(&"max_hp")) * float(WOUND_MAX_HP.get(wound, 1.0)))
		actor.call(&"get_up", float(plan.get("hp", 0.4)))
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd rise:187")
	if session != null and session.get(&"journey") is Dictionary:
		var j: Dictionary = session.get(&"journey")
		var log_v: Variant = j.get("defeats", [])
		var log: Array = log_v as Array if log_v is Array else []
		log.append(row_of(plan, slot))
		j["defeats"] = log
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd rise:193")
	return done


## The row of one defeat in journey.defeats.
static func row_of(plan: Dictionary, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return {"slot": slot, "outcome": String(plan.get("outcome", "")), "victor": String(plan.get("victor", "")),
		"coin_taken": int(plan.get("coin_taken", 0)), "hours": int(plan.get("hours", 0)), "wound": String(plan.get("wound", ""))}


## A loaded journey's wounds (journey.defeats rows of `slot`) lower the hero's greatest health again.
static func reapply_wounds(actor: Object, journey: Dictionary, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var n := 0
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd reapply_wounds:205")
	if actor == null or not (journey.get("defeats") is Array):
		return n
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd reapply_wounds:207")
	var vit: Object = actor.get(&"vitals")
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd reapply_wounds:208")
	if vit == null:
		return n
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd reapply_wounds:210")
	for row_v: Variant in journey["defeats"]:
		if row_v is Dictionary and int((row_v as Dictionary).get("slot", -1)) == slot:
			var w := StringName((row_v as Dictionary).get("wound", ""))
			if WOUND_MAX_HP.has(w):
				vit.set(&"max_hp", float(vit.get(&"max_hp")) * float(WOUND_MAX_HP[w]))
				n += 1
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd reapply_wounds:216")
	if n > 0:
		vit.set(&"hp", minf(float(vit.get(&"hp")), float(vit.get(&"max_hp"))))
	zzt = LoadTrace.zz(zzt, "valley_defeat.gd reapply_wounds:218")
	return n
