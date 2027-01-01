class_name WeFront
extends RefCounted
## The weather that is on its way, as something that stands in the land and can be read from afar (cloud WE, docs/cloud/we/afar.md).
## Pure functions over the live WeatherClimateSim: the turn it will truly take (peek_turns), the hour in which the valley will take it, and
## the wind it comes with, which is the wind that blows when it is here. So a front stands on the side it comes from, as far off as its
## own pace needs for the time that is left, and a load finds it in the same place. ValleyFront walks it, WeFrontAir draws it.
## Numbers: "front" in data/world/weather_acts.json.

const STEP_MIN := 60                 # the Chronicle, and the sky with it, moves by whole hours


static func rules() -> Dictionary:
	return WeatherActs.rules().get("front", {})


static func _f(key: String, d: float) -> float:
	return float(rules().get(key, d))


## How hard a weather is to be out in: 0 fair, 1 fog, 2 what falls, 3 what drives everybody in.
static func rank(st: String) -> int:
	return int((rules().get("rank", {}) as Dictionary).get(st, 0))


## The hour (absolute minute) at which the valley takes a turn that the sim has at `tick`: its clock steps by whole hours.
@warning_ignore("integer_division")
static func hour_of(tick: int) -> int:
	return (tick + STEP_MIN - 1) / STEP_MIN * STEP_MIN


## The flat unit vector toward where a wind of azimuth `az_deg` blows from (0 north -z, 90 east +x).
static func toward(az_deg: float) -> Vector3:
	var a := deg_to_rad(az_deg)
	return Vector3(sin(a), 0.0, -cos(a))


## How fast (m a second of play) a front goes over the land in a wind of `ms`.
static func pace(ms: float) -> float:
	var span: Array = rules().get("pace_ms", [9.0, 22.0])
	return clampf(ms * _f("pace_share", 1.2), float(span[0]), float(span[1]))


## The next turn that brings harder weather than there is now: {state, at (the minute it is here), from (toward where it comes from), pace,
## land (true: the own weather of a land he has just come into)}, {} when none does before the weather turns otherwise.
static func coming(from: Variant, hours := 8) -> Dictionary:
	var ws := WeatherActs.sim_of(from)
	if ws == null or WeatherActs.strength(ws) <= 0.0 or ws._manual_override_active:
		return {}
	var now := rank(ws.weather_state)
	for t: Dictionary in ws.peek_turns(ceili(float(hours) / 6.0) + 1):
		var at := ws.current_tick + int(t["in_ticks"])
		if int(t["in_ticks"]) > hours * 60:
			return {}
		if String(t["state"]) == ws.weather_state:
			continue
		if rank(String(t["state"])) <= now:
			return {}
		var here := hour_of(at)
		var w := ws.wind_of_turn(t, here)
		return {"state": String(t["state"]), "at": here, "from": toward(float(w[1])), "pace": pace(float(w[0]) * 0.0514), "land": at == ws.land_turn_tick}
	return {}


## The weather that has just gone by: {state, at, from (toward where it has gone), pace} for `hours` after harder weather gave way, else {}.
static func leaving(from: Variant, hours := 3) -> Dictionary:
	var ws := WeatherActs.sim_of(from)
	if ws == null or WeatherActs.strength(ws) <= 0.0 or ws._manual_override_active or ws.weather_duration_ticks > hours * 60:
		return {}
	if rank(ws.weather_state) >= rank(ws.prev_weather_state) or rank(ws.weather_state) > 0:
		return {}
	return {"state": ws.prev_weather_state, "at": ws.current_tick - ws.weather_duration_ticks, "from": -toward(float(ws.wind_azimuth_deg)), "pace": pace(WeatherActs.wind_ms(ws).length())}


## How far off (m) a front stands that is here in `left_s` seconds of play.
static func far_m(front: Dictionary, left_s: float) -> float:
	return maxf(0.0, left_s) * float(front["pace"])


## The front's way to him over `dt` seconds: at `m` now, here in `left_s`. It never leaps: what he runs or rides is given in `closing` (m a
## second he goes toward it), and it makes good what that changes in the time that is left.
static func step(m: float, left_s: float, closing: float, dt: float) -> float:
	if left_s <= 0.0:
		return maxf(m - _f("late_ms", 40.0) * dt, 0.0)
	var speed := m / maxf(left_s, 0.001)
	return maxf(m - (clampf(speed - closing, 0.0, _f("late_ms", 40.0)) + closing) * dt, 0.0)


## What the weather asks of people and beasts now, or will within so long that whoever has a roof should be on the way to it
## (`heed_min`, minutes for &"wet" and &"hard"): WeatherActs.shelter with the front that stands over the land in it. `minute`: the valley's
## own, absolute. `beasts`: they feel hard weather sooner.
static func asks(from: Variant, minute: int, beasts := false) -> StringName:
	var now := WeatherActs.shelter(from)
	if now == &"hard":
		return now
	var c := coming(from, 2)
	if c.is_empty():
		return now
	var next := StringName(String((WeatherActs.rules().get("shelter", {}) as Dictionary).get(String(c["state"]), "")))
	var heed := _f("beasts_min", 60.0) if beasts and next == &"hard" else float((rules().get("heed_min", {}) as Dictionary).get(String(next), 0.0))
	if next == &"" or next == now or float(int(c["at"]) - minute) > heed:
		return now
	return next


## Hours until nobody need shelter any more, for people who are already in because of what is coming: like WeatherActs.fair_in_h.
static func fair_in_h(from: Variant, hours := 24) -> float:
	var h := WeatherActs.fair_in_h(from, hours)
	if h != 0.0:
		return h
	var c := coming(from, 2)
	if c.is_empty():
		return 0.0
	var by: Dictionary = WeatherActs.rules().get("shelter", {})
	var ws := WeatherActs.sim_of(from)
	for t: Dictionary in ws.peek_turns(ceili(float(hours) / 6.0)):
		if hour_of(ws.current_tick + int(t["in_ticks"])) > int(c["at"]) and String(by.get(String(t["state"]), "")) == "":
			return float(t["in_ticks"]) / 60.0
	return -1.0


# ------------------------------------------------------------------ the lands about

## The other lands about him that have a weather of their own to be seen: [{land, state, at (its middle, y 0), m (its near side), wide (half,
## m)}], the hardest and nearest first, at most `most`. `land_at`: (x, z) -> biome; `over`: land -> state or "".
static func lands_about(land_at: Callable, over: Callable, at: Vector3, here: String, most := 2) -> Array[Dictionary]:
	var n := int(_f("look_ways", 24.0))
	var hits: Array = []
	hits.resize(n)
	for i in n:
		hits[i] = look_out(land_at, over, at, here, TAU * float(i) / float(n))
	return banks_of(hits, at, most)


## One look out along `ang` (0 = +z, a quarter = +x): {land, state, m}, {} when no other land's weather is seen that way.
static func look_out(land_at: Callable, over: Callable, at: Vector3, here: String, ang: float) -> Dictionary:
	var step_m := _f("look_step_m", 80.0)
	var d := Vector2(sin(ang), cos(ang))
	for i in range(1, int(_f("look_far_m", 1600.0) / step_m) + 1):
		var p := Vector2(at.x, at.z) + d * step_m * float(i)
		var b := String(land_at.call(p.x, p.y))
		if b == "" or b == here:
			continue
		var st := String(over.call(b))
		if st != "":
			return {"land": b, "state": st, "m": step_m * float(i)}
	return {}


## The looks round the whole ring put together: neighbours that see the same land are one bank.
static func banks_of(hits: Array, at: Vector3, most := 2) -> Array[Dictionary]:
	var n := hits.size()
	var out: Array[Dictionary] = []
	var first := 0                           # begin where one bank ends, so that none is cut in two
	for i in n:
		if _land(hits[i]) != _land(hits[posmod(i - 1, n)]):
			first = i
			break
	var i := 0
	while i < n:
		var h: Dictionary = hits[(first + i) % n]
		var run := 1
		while i + run < n and _land(hits[(first + i + run) % n]) == _land(h):
			run += 1
		if not h.is_empty():
			var m := INF
			for k in run:
				m = minf(m, float((hits[(first + i + k) % n] as Dictionary)["m"]))
			var ang := TAU * (float(first + i) + float(run - 1) * 0.5) / float(n)
			var into := m + _f("into_m", 180.0)
			var half := minf(TAU * float(run) / float(n) * 0.5, 1.2)
			var wide: Array = rules().get("wide_m", [550.0, 1500.0])
			out.append({"land": h["land"], "state": h["state"], "m": m, "at": Vector3(at.x + sin(ang) * into, 0.0, at.z + cos(ang) * into),
				"wide": clampf(into * tan(half), float(wide[0]), float(wide[1]))})
		i += run
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return rank(String(a["state"])) > rank(String(b["state"])) or rank(String(a["state"])) == rank(String(b["state"])) and float(a["m"]) < float(b["m"]))
	return out.slice(0, most)


static func _land(h: Dictionary) -> String:
	return String(h.get("land", ""))
