class_name TableRules
extends RefCounted
## Cloud W: what a cooked dish does for whoever eats it, and how it keeps (docs/CRAFTING.md section 9, spec A13 and P79).
## The dish's own craft profile (CraftProfile.derive_cook: its ingredients, its heat, the cook's hand) names its buffs;
## the fire, the doneness and the days in the pack bend them (data/ai/valley_table.json). Everything is read from the item
## and the clock: nothing is ticked, and the only mark on a dish is the game minute it was cooked at (COOKED_KEY in its
## craft_profile, saved with the ledger). FullNeedsDiseaseSim holds the meal once eaten; ValleyNeeds makes it felt.

const DATA := "ai/valley_table.json"
const COOKED_KEY := "cooked_tick"
const MEAL := "meal"                    ## the one place a meal takes (FullNeedsDiseaseSim cooked_buffs `slot`)


static func doc() -> Dictionary:
	var d: Variant = DataRoot.load_json(DATA)
	return d if d is Dictionary else {}


static func word(key: String, a: Dictionary = {}) -> String:
	return String((doc().get("words", {}) as Dictionary).get(key, key)).format(a)


## A dish of the kitchen's making (the shops' bread and cheese keep, and do no more than fill).
static func is_dish(it: ItemModel) -> bool:
	return it != null and it.template_kind == "dish" and String(it.craft_profile.get("domain", "")) == "cook"


## Marks a dish with the minute it was cooked, once.
static func stamp(it: ItemModel, tick: int) -> void:
	if is_dish(it) and not it.craft_profile.has(COOKED_KEY):
		it.craft_profile[COOKED_KEY] = tick


## Dishes of a journey saved before dishes spoilt count as cooked now. Returns how many.
static func stamp_all(led: ItemLedger, slot: int, tick: int) -> int:
	var n := 0
	if led != null and led.is_slot_active(slot):
		for it: ItemModel in led.list_items(slot):
			if is_dish(it) and not it.craft_profile.has(COOKED_KEY):
				stamp(it, tick)
				n += 1
	return n


## {state: fresh | stale | turning | spoiled, freshness 0..1, hours_left until it is spoilt (-1: it keeps)}.
static func freshness(led: ItemLedger, it: ItemModel, now: int) -> Dictionary:
	if led == null or not is_dish(it) or not it.craft_profile.has(COOKED_KEY):
		return {"state": "fresh", "freshness": 1.0, "hours_left": -1.0}
	var days := maxf(0.0, float(now - int(it.craft_profile[COOKED_KEY])) / 1440.0)
	var c := float(doc()["ambient_c"])
	var f := led.compute_item_freshness(it, days, c)
	# the share of its freshness a day costs it (CraftProfile.compute_freshness)
	var rate := float(f["temp_mult"]) * float(f["container_mult"]) * led.default_spoilage_knob / maxf(0.1, float(it.craft_profile.get("spoil_days", 7.0)))
	var left := -1.0 if rate <= 0.001 or rate * 60.0 < 1.0 else maxf(0.0, (float(f["freshness"]) - 0.25) / rate * 24.0)
	return {"state": String(f["state"]), "freshness": float(f["freshness"]), "hours_left": left}


static func spoilt(led: ItemLedger, it: ItemModel, now: int) -> bool:
	return is_dish(it) and String(freshness(led, it, now)["state"]) == "spoiled"


## What eating it now does: a cooked_buff for FullNeedsDiseaseSim.eat_meal ({} = nothing lasting).
static func effect(led: ItemLedger, it: ItemModel, now: int) -> Dictionary:
	if not is_dish(it):
		return {}
	var d := doc()
	var state := String(freshness(led, it, now)["state"])
	if state == "spoiled":
		var q: Dictionary = d["queasy"]
		return {"id": String(q["id"]), "label": word("queasy"), "slot": MEAL, "stamina_bonus": float(q["stamina_bonus"]),
			"warmth_bonus": float(q["warmth_bonus"]), "remaining_hours": float(q["hours"])}
	var prof := it.craft_profile
	var heat: Dictionary = (d["heat"] as Dictionary).get(String(prof.get("heat_source", "")), {"strength": 1.0, "hours": 1.0})
	var k := float(heat["strength"]) * float((d["doneness"] as Dictionary).get(String(prof.get("doneness", "done")), 1.0)) * float((d["freshness"] as Dictionary)[state])
	var stamina := 0.0
	var warmth := 0.0
	var minutes := 0.0
	for b_v: Variant in prof.get("buffs", []):
		var b: Dictionary = b_v
		match String(b.get("id", "")):
			"buff.fed":
				stamina = float(b["stamina_regen_mult"]) - 1.0
			"buff.warming":
				warmth = float(b["cold_offset_c"]) * float(d["warmth_per_c"])
			_:
				continue
		minutes = maxf(minutes, float(b.get("minutes", 0.0)))
	var hours := float(heat["hours"])
	for inp: Variant in (it.craft_spec.get("inputs", []) as Array):
		var bend: Dictionary = (d["ingredients"] as Dictionary).get(String((inp as Dictionary).get("ingredient", "")), {})
		stamina *= float(bend.get("stamina", 1.0))
		warmth *= float(bend.get("warmth", 1.0))
		hours *= float(bend.get("hours", 1.0))
	stamina = clampf(stamina * k, 0.0, float(d["stamina_most"]))
	warmth = clampf(warmth * k, 0.0, float(d["warmth_most"]))
	if stamina < 0.005 and warmth < 0.02:
		return {}
	return {"id": it.base_id, "label": word("fed_warm" if stamina >= 0.005 and warmth >= 0.02 else ("fed" if stamina >= 0.005 else "warm")), "slot": MEAL,
		"stamina_bonus": snappedf(stamina, 0.001), "warmth_bonus": snappedf(warmth, 0.001), "remaining_hours": snappedf(minutes / 60.0 * hours, 0.1)}


## How much of its food a dish still gives.
static func food_share(led: ItemLedger, it: ItemModel, now: int) -> float:
	return float((doc()["freshness"] as Dictionary)[String(freshness(led, it, now)["state"])]) if is_dish(it) else 1.0


# ------------------------------------------------------------------ words

## "6 hours", "2 days", "40 minutes".
static func time_words(hours: float) -> String:
	if hours >= 36.0:
		return VoiceWords.count(roundi(hours / 24.0), "day")
	return VoiceWords.count(maxi(1, roundi(hours)), "hour")


static func _what(b: Dictionary) -> String:
	var parts: PackedStringArray = []
	var pct := roundi(absf(float(b.get("stamina_bonus", 0.0))) * 100.0)
	if pct > 0:
		parts.append(word("stamina_up" if float(b["stamina_bonus"]) > 0.0 else "stamina_down", {"pct": pct}))
	if float(b.get("warmth_bonus", 0.0)) >= 0.02:
		parts.append(word("warmth"))
	return " and ".join(parts)


## "Well fed and warm: stamina comes back 9% faster and the cold bites less for 6 hours."
static func effect_line(b: Dictionary) -> String:
	if b.is_empty():
		return word("nothing")
	return word("for", {"label": String(b.get("label", "")), "what": _what(b), "time": time_words(float(b.get("remaining_hours", 0.0)))})


static func hud_words(b: Dictionary) -> String:
	return word("hud", {"label": String(b.get("label", "")), "time": time_words(float(b.get("remaining_hours", 0.0)))})


## The dish's own lines on its item card: how it keeps, and what it would do now.
static func card_lines(led: ItemLedger, it: ItemModel) -> Array[String]:
	var out: Array[String] = []
	if led == null or not is_dish(it):
		return out
	var now := led.now_tick()
	var f := freshness(led, it, now)
	var st := String(f["state"])
	out.append(word("keeps") if float(f["hours_left"]) < 0.0 else word(st, {"time": time_words(float(f["hours_left"]))}))
	var b := effect(led, it, now)
	if st == "spoiled":
		out.append(word("gives_harm"))
	else:
		out.append(word("gives_nothing") if b.is_empty() else word("gives", {"what": _what(b), "time": time_words(float(b["remaining_hours"]))}))
	return out
