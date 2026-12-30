class_name MountGear
extends RefCounted
## The horse's gear (lane N water, data/ai/mount_gear.json): saddles, bridles and barding sold at Harrow's Stable, and
## what a fitted set does to a HorseBody (speed, stamina drain, turn) and to a rider's seat. Read-only after load
## (AiData caches it). A set is {slot: item_id}; a slot left out is the stock item (the slot's price-0 item).

const FILE := "mount_gear"


static func doc() -> Dictionary:
	return AiData.load_doc(FILE)


static func slots() -> Array:
	return doc().get("slots", ["saddle", "bridle", "barding"]) as Array


static func items() -> Dictionary:
	return doc().get("items", {}) as Dictionary


static func item(id: String) -> Dictionary:
	return items().get(id, {}) as Dictionary


static func slot_items(slot: String) -> Array[String]:
	var out: Array[String] = []
	for k: Variant in items().keys():
		if String((items()[k] as Dictionary).get("slot", "")) == slot:
			out.append(String(k))
	out.sort_custom(func(a: String, b: String) -> bool:
		var pa := int(item(a).get("price_cp", 0))
		var pb := int(item(b).get("price_cp", 0))
		return pa < pb or (pa == pb and a < b))
	return out


## The stock item of `slot` (its cheapest: price 0).
static func stock(slot: String) -> String:
	var ids := slot_items(slot)
	return ids[0] if not ids.is_empty() else ""


static func rule(key: String, fallback := 0.0) -> float:
	return float((doc().get("saddle_combat", {}) as Dictionary).get(key, fallback))


static func prompt(key: String) -> String:
	return String((doc().get("prompts", {}) as Dictionary).get(key, ""))


## The fitted set with every slot filled (stock where `fitted` has nothing valid).
static func full_set(fitted: Dictionary) -> Dictionary:
	var out := {}
	for s_v: Variant in slots():
		var s := String(s_v)
		var id := String(fitted.get(s, ""))
		out[s] = id if String(item(id).get("slot", "")) == s else stock(s)
	return out


## What a fitted set does: {speed, drain, turn, seat, ward, saddle_combat, stirrups}. Bounded: speed 0.6..1.2,
## drain 0.5..2, turn 0.5..1.5, seat 0..60, ward 0..0.6.
static func stats(fitted: Dictionary) -> Dictionary:
	var st := {"speed": 1.0, "drain": 1.0, "turn": 1.0, "seat": 0.0, "ward": 0.0, "saddle_combat": false, "stirrups": "iron_stirrups"}
	var fs := full_set(fitted)
	for s_v: Variant in fs.keys():
		var it := item(String(fs[s_v]))
		st["speed"] = float(st["speed"]) * float(it.get("speed", 1.0))
		st["drain"] = float(st["drain"]) * float(it.get("drain", 1.0))
		st["turn"] = float(st["turn"]) * float(it.get("turn", 1.0))
		st["seat"] = float(st["seat"]) + float(it.get("seat", 0.0))
		st["ward"] = float(st["ward"]) + float(it.get("ward", 0.0))
		if bool(it.get("saddle_combat", false)):
			st["saddle_combat"] = true
		if it.has("stirrups"):
			st["stirrups"] = String(it["stirrups"])
	st["speed"] = clampf(float(st["speed"]), 0.6, 1.2)
	st["drain"] = clampf(float(st["drain"]), 0.5, 2.0)
	st["turn"] = clampf(float(st["turn"]), 0.5, 1.5)
	st["seat"] = clampf(float(st["seat"]), 0.0, 60.0)
	st["ward"] = clampf(float(st["ward"]), 0.0, 0.6)
	return st


## Puts a fitted set's speed, drain and turn on a HorseBody (HorseBody.gear_*).
static func apply_to(hb: HorseBody, fitted: Dictionary) -> void:
	if hb == null:
		return
	var st := stats(fitted)
	hb.gear_speed = float(st["speed"])
	hb.gear_drain = float(st["drain"])
	hb.gear_turn = float(st["turn"])
	hb.wounds.ward = float(st["ward"])


## Whether a rider in the saddle with `fitted` is thrown by a blow: {thrown, force, seat}. `rider_seat_bonus` is the
## horse's own steadiness (0 for the stock riding horse). Deterministic: no draw.
static func fall_check(fitted: Dictionary, damage: float, heavy: bool, rider_seat_bonus := 0.0) -> Dictionary:
	var st := stats(fitted)
	var force := maxf(0.0, damage) * rule("force_per_damage", 1.0) + (rule("heavy_force", 14.0) if heavy else 0.0)
	force *= 1.0 - float(st["ward"])
	var seat := rule("seat_base", 22.0) + float(st["seat"]) + rider_seat_bonus
	return {"thrown": force > seat, "force": snappedf(force, 0.01), "seat": snappedf(seat, 0.01)}
