class_name MountData
extends RefCounted
## The mounts' design data (data/ai/mounts.json, lane prod-mount): horses, gaits, ride tuning, Harrow's Stable, its
## stablemaster, the remarks people make and the words the player reads. Read-only after load (AiData caches it).

const FILE := "mounts"
const GAITS: Array[StringName] = [&"halt", &"walk", &"trot", &"canter", &"gallop"]


static func doc() -> Dictionary:
	return AiData.load_doc(FILE)


static func ride(key: String, fallback: Variant = 0.0) -> Variant:
	return (doc().get("ride", {}) as Dictionary).get(key, fallback)


static func rf(key: String, fallback := 0.0) -> float:
	return float(ride(key, fallback))


static func gait(g: StringName) -> Dictionary:
	return (doc().get("gaits", {}) as Dictionary).get(String(g), {}) as Dictionary


static func gait_speed(g: StringName) -> float:
	return float(gait(g).get("speed", 0.0))


static func horse(id: String) -> Dictionary:
	for h_v: Variant in (doc().get("horses", []) as Array):
		if String((h_v as Dictionary).get("id", "")) == id:
			return h_v as Dictionary
	return HorseStock.horse(id)          # cloud WE: the others, sold or somebody's (data/ai/horse_goods.json)


static func horse_ids() -> Array[String]:
	var out: Array[String] = []
	for h_v: Variant in (doc().get("horses", []) as Array):
		out.append(String((h_v as Dictionary).get("id", "")))
	return out


static func stable() -> Dictionary:
	return doc().get("stable", {}) as Dictionary


static func master() -> Dictionary:
	return doc().get("stablemaster", {}) as Dictionary


static func line(key: String) -> String:
	return String((master().get("lines", {}) as Dictionary).get(key, ""))


static func prompt(key: String) -> String:
	return String((doc().get("prompts", {}) as Dictionary).get(key, ""))


static func remarks(fast: bool) -> Array:
	return (doc().get("remarks", {}) as Dictionary).get("fast" if fast else "walk", []) as Array


## The gait band a speed (m/s, along the heading) falls in: halt below half a walk, then the midpoints between gaits.
static func band_of(speed: float) -> StringName:
	var v := absf(speed)
	if v < gait_speed(&"walk") * 0.5:
		return &"halt"
	for i in range(1, GAITS.size() - 1):
		var mid := (gait_speed(GAITS[i]) + gait_speed(GAITS[i + 1])) * 0.5
		if v < mid:
			return GAITS[i]
	return &"gallop"


## How fast the horse can turn at `speed` (rad/s): interpolated between the gaits' turn rates, so it falls with speed.
static func turn_rate_at(speed: float) -> float:
	var v := absf(speed)
	var prev_s := 0.0
	var prev_t := float(gait(&"halt").get("turn", 1.9))
	for g: StringName in GAITS:
		var s := gait_speed(g)
		var t := float(gait(g).get("turn", prev_t))
		if v <= s:
			if s <= prev_s + 0.0001:
				return t
			return lerpf(prev_t, t, (v - prev_s) / (s - prev_s))
		prev_s = s
		prev_t = t
	return prev_t
