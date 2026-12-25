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


## The gait a speed (m/s, along the heading, at her own pace) is gone in: each from its `from`. `was`: the gait she is in; she
## leaves it a little later than she took it, so that a pace on the border does not have her change legs over and over.
static func band_of(speed: float, was := &"") -> StringName:
	return band_in(gaits(), speed, was)


static func band_in(gs: Array[Dictionary], speed: float, was := &"") -> StringName:
	var v := absf(speed)
	var at := GAITS.find(was)
	var out := &"halt"
	for i in range(1, GAITS.size()):
		var from := float(gs[i].get("from", 0.0))
		if v >= (from - 0.25 if at >= i else from):
			out = GAITS[i]
	return out


## The gaits' rows in the order of GAITS, for whoever asks many of them (the document's own rows, not copies).
static func gaits() -> Array[Dictionary]:
	var all: Dictionary = doc().get("gaits", {})
	var out: Array[Dictionary] = []
	for g: StringName in GAITS:
		out.append(all.get(String(g), {}) as Dictionary)
	return out


## Metres a stride covers in gait `g` at `speed`.
static func stride_of(g: StringName, speed: float) -> float:
	return stride_in(gait(g), speed)


static func stride_in(gd: Dictionary, speed: float) -> float:
	var at := float(gd.get("stride_at", 0.0))
	return maxf(float(gd.get("stride_m", 1.5)), 0.1) * (pow(clampf(absf(speed) / at, 0.4, 3.0), 0.85) if at > 0.0 else 1.0)


## How fast the horse can turn at `speed` (rad/s): interpolated between the gaits' turn rates, so it falls with speed.
static func turn_rate_at(speed: float) -> float:
	return turn_rate_in(gaits(), speed)


static func turn_rate_in(gs: Array[Dictionary], speed: float) -> float:
	var v := absf(speed)
	var prev_s := 0.0
	var prev_t := float(gs[0].get("turn", 1.9))
	for row in gs:
		var s := float(row.get("speed", 0.0))
		var t := float(row.get("turn", prev_t))
		if v <= s:
			if s <= prev_s + 0.0001:
				return t
			return lerpf(prev_t, t, (v - prev_s) / (s - prev_s))
		prev_s = s
		prev_t = t
	return prev_t
