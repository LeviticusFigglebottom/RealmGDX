class_name MountData
extends RefCounted
## The mounts' design data (data/ai/mounts.json, lane prod-mount): horses, gaits, ride tuning, Harrow's Stable, its
## stablemaster, the remarks people make and the words the player reads. Read-only after load (AiData caches it).

const FILE := "mounts"
const GAITS: Array[StringName] = [&"halt", &"walk", &"trot", &"canter", &"gallop"]


static func doc() -> Dictionary:
	return AiData.load_doc(FILE)


## The tables a ridden horse asks fifty times a tick, kept beside the document: each time through AiData (its lock, three
## dictionaries) they were a third of her tick.
static var _of := -1                 # AiData.version they were taken at
static var _ride := {}
static var _gaits := {}
static var _speed := PackedFloat64Array()          # by GAITS
static var _turn := PackedFloat64Array()
static var _from := PackedFloat64Array()
static var _drain := PackedFloat64Array()
static var _stride_m := PackedFloat64Array()
static var _stride_at := PackedFloat64Array()
static var _frames: PackedStringArray = PackedStringArray()
static var _frames_a: PackedStringArray = PackedStringArray()
static var _frames_b: PackedStringArray = PackedStringArray()
static var _gait_idx: Dictionary = {&"halt": 0, &"walk": 1, &"trot": 2, &"canter": 3, &"gallop": 4}
static var _taking := Mutex.new()
## The numbers of "ride" that a horse reads at every step, by their own names. Whoever reads them calls fresh() first, once a tick.
static var accel := 2.6
static var blown_until := 35.0
static var brake := 5.5
static var coast := 2.4
static var deep_m := 1.1
static var fresh_at := 50.0
static var gallop_after_s := 1.2
static var max_climb_deg := 36.0
static var max_climb_tan := tan(deg_to_rad(36.0))
static var max_drop_m := 1.1
static var plunge_m := 0.7
static var rein_back := 0.8
static var road_bonus := 1.15
static var slide := 5.0
static var stamina_max := 100.0
static var swim_draft_m := 1.15
static var swim_drain := 4.0
static var swim_speed := 1.4
static var turn_accel := 4.0
static var wade_m := 0.35
static var wade_speed := 1.6
static var winded_at := 30.0


static func _take() -> void:
	_taking.lock()
	var v := AiData.version
	if _of != v:
		var d := doc()
		var gaits: Dictionary = d.get("gaits", {})
		var speeds := PackedFloat64Array()
		var turns := PackedFloat64Array()
		var from := PackedFloat64Array()
		var drains := PackedFloat64Array()
		var strides := PackedFloat64Array()
		var stride_ats := PackedFloat64Array()
		var frames := PackedStringArray()
		var frames_a := PackedStringArray()
		var frames_b := PackedStringArray()
		var t := 1.9
		for g: StringName in GAITS:
			var one: Dictionary = gaits.get(String(g), {})
			t = float(one.get("turn", t))
			speeds.append(float(one.get("speed", 0.0)))
			turns.append(t)
			from.append(float(one.get("from", 0.0)))
			drains.append(float(one.get("drain", 0.0)))
			strides.append(maxf(float(one.get("stride_m", 1.5)), 0.1))
			stride_ats.append(float(one.get("stride_at", 0.0)))
			var fr := String(one.get("frame", "stand"))
			frames.append(fr)
			frames_a.append(fr if fr == "stand" else fr + "_a")
			frames_b.append(fr if fr == "stand" else fr + "_b")
		_ride = d.get("ride", {})
		_gaits = gaits
		_speed = speeds
		_turn = turns
		_from = from
		_drain = drains
		_stride_m = strides
		_stride_at = stride_ats
		_frames = frames
		_frames_a = frames_a
		_frames_b = frames_b
		accel = float(_ride.get("accel", 2.6))
		blown_until = float(_ride.get("blown_until", 35.0))
		brake = float(_ride.get("brake", 5.5))
		coast = float(_ride.get("coast", 2.4))
		deep_m = float(_ride.get("deep_m", 1.1))
		fresh_at = float(_ride.get("fresh_at", 50.0))
		gallop_after_s = float(_ride.get("gallop_after_s", 1.2))
		max_climb_deg = float(_ride.get("max_climb_deg", 36.0))
		max_climb_tan = tan(deg_to_rad(max_climb_deg))
		max_drop_m = float(_ride.get("max_drop_m", 1.1))
		plunge_m = float(_ride.get("plunge_m", 0.7))
		rein_back = float(_ride.get("rein_back", 0.8))
		road_bonus = float(_ride.get("road_bonus", 1.15))
		slide = float(_ride.get("slide", 5.0))
		stamina_max = float(_ride.get("stamina_max", 100.0))
		swim_draft_m = float(_ride.get("swim_draft_m", 1.15))
		swim_drain = float(_ride.get("swim_drain", 4.0))
		swim_speed = float(_ride.get("swim_speed", 1.4))
		turn_accel = float(_ride.get("turn_accel", 4.0))
		wade_m = float(_ride.get("wade_m", 0.35))
		wade_speed = float(_ride.get("wade_speed", 1.6))
		winded_at = float(_ride.get("winded_at", 30.0))
		_of = v
	_taking.unlock()


## Takes the numbers anew when the data has changed (a mod, a tool).
static func fresh() -> void:
	if _of != AiData.version:
		_take()


static func gait_drain(g: StringName) -> float:
	if _of != AiData.version:
		_take()
	var i: int = int(_gait_idx.get(g, -1))
	return _drain[i] if i >= 0 else 0.0


static func gait_stride_m(g: StringName) -> float:
	if _of != AiData.version:
		_take()
	var i: int = int(_gait_idx.get(g, -1))
	return _stride_m[i] if i >= 0 else 1.5


static func gait_frame(g: StringName) -> String:
	if _of != AiData.version:
		_take()
	var i: int = int(_gait_idx.get(g, -1))
	return _frames[i] if i >= 0 else "stand"


static func ride(key: String, fallback: Variant = 0.0) -> Variant:
	if _of != AiData.version:
		_take()
	return _ride.get(key, fallback)


static func rf(key: String, fallback := 0.0) -> float:
	if _of != AiData.version:
		_take()
	return float(_ride.get(key, fallback))


static func gait(g: StringName) -> Dictionary:
	if _of != AiData.version:
		_take()
	return _gaits.get(String(g), {}) as Dictionary


static func gait_speed(g: StringName) -> float:
	if _of != AiData.version:
		_take()
	var i: int = int(_gait_idx.get(g, -1))
	return _speed[i] if i >= 0 else 0.0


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
	if _of != AiData.version:
		_take()
	var v := absf(speed)
	var out := &"halt"
	var had: int = int(_gait_idx.get(was, -1))
	for i in range(1, GAITS.size()):
		var from := _from[i]
		if v >= (from - 0.25 if had >= i else from):
			out = GAITS[i]
	return out


## Metres a stride covers in gait `g` at `speed`.
static func stride_of(g: StringName, speed: float) -> float:
	if _of != AiData.version:
		_take()
	var i: int = int(_gait_idx.get(g, -1))
	if i >= 0:
		var at := _stride_at[i]
		return _stride_m[i] * (pow(clampf(absf(speed) / at, 0.4, 3.0), 0.85) if at > 0.0 else 1.0)
	var gd := gait(g)
	var at2 := float(gd.get("stride_at", 0.0))
	return maxf(float(gd.get("stride_m", 1.5)), 0.1) * (pow(clampf(absf(speed) / at2, 0.4, 3.0), 0.85) if at2 > 0.0 else 1.0)


## How fast the horse can turn at `speed` (rad/s): interpolated between the gaits' turn rates, so it falls with speed.
static func turn_rate_at(speed: float) -> float:
	if _of != AiData.version:
		_take()
	var v := absf(speed)
	var prev_s := 0.0
	var prev_t := _turn[0]
	for i in GAITS.size():
		var s := _speed[i]
		var t := _turn[i]
		if v <= s:
			if s <= prev_s + 0.0001:
				return t
			return lerpf(prev_t, t, (v - prev_s) / (s - prev_s))
		prev_s = s
		prev_t = t
	return prev_t
