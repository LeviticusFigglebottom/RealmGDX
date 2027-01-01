class_name WeatherActs
extends RefCounted
## What the weather does to the world (cloud WE; GAPS G-49, docs/cloud/we/REACH.md). The one place where a rule asks:
## every answer is read off the live WeatherClimateSim, the same one that draws the sky and plays the sound, so what
## the player sees and hears is what acts. Pure reads; no RNG; nothing kept here (the sim saves its own ground).
##
## `ws` is the sim, or anything that carries one (ValleySession, LivingValley); null or no sim = a mild clear day.
## The knob weather.consequences scales every effect (0 = none). Numbers: data/world/weather_acts.json.

const DATA_REL := "world/weather_acts.json"
const PERSON := &"person"
const BEAST := &"beast"
const FOOT := &"foot"
const MOUNT := &"mount"
const HAUL := &"haul"
const HOST := &"host"

const LandOf := preload("res://world/region/land_of.gd")

static var _rules := {}
static var _clings := {}             # land -> how its mud clings


static func rules() -> Dictionary:
	if _rules.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_rules = raw as Dictionary if raw is Dictionary else {}
	return _rules


## The live sim behind `from` (itself, or its `weather_sim`, or its session's), or null.
static func sim_of(from: Variant) -> WeatherClimateSim:
	if from is WeatherClimateSim:
		return from as WeatherClimateSim
	if from is ValleySession:
		return (from as ValleySession).weather_sim
	if not (from is Object) or not is_instance_valid(from):
		return null
	var ses: Variant = (from as Object).get(&"session")
	if ses is ValleySession:
		return (ses as ValleySession).weather_sim
	if ses is Object and is_instance_valid(ses):
		return sim_of(ses)
	var ws: Variant = (from as Object).get(&"weather_sim")
	return ws as WeatherClimateSim if ws is WeatherClimateSim else null


## How hard the weather acts here: the knob, 0 under the ground or with the weather off.
static func strength(from: Variant) -> float:
	var ws := sim_of(from)
	if ws == null or not ws.systems_weather_enabled or ws.surface_precipitation_blocked:
		return 0.0
	return ws.knob_consequences


## `loss` (0..1) taken from a whole, at this strength: 1.0 = nothing lost.
static func _keep(loss: float, k: float) -> float:
	return clampf(1.0 - loss * k, 0.0, 2.0)


static func state(from: Variant) -> String:
	var ws := sim_of(from)
	return WeOpenSky.shown_state(ws) if ws != null else "clear"


## Rain falling now, 0..1 (snow is not rain).
static func rain01(from: Variant) -> float:
	var ws := sim_of(from)
	if ws == null or not (ws.weather_state in ["rain", "storm"]) or ws.surface_precipitation_blocked:
		return 0.0
	return clampf(float(ws.precipitation_bps) / 10000.0, 0.0, 1.0)


## The wind as it blows over the land, metres a second (flat; x east, z south).
static func wind_ms(from: Variant) -> Vector3:
	var ws := sim_of(from)
	if ws == null or ws.surface_precipitation_blocked:
		return Vector3.ZERO
	return Vector3(float(ws.wind_vec_x_milli), 0.0, float(ws.wind_vec_z_milli)) / 1000.0


# ------------------------------------------------------------------ sight

## How dark it is at a minute of the day: 0 by day, 1 in full night.
static func dark01(minute: float) -> float:
	var h := DayLight.sun_hour(minute / 60.0)
	if h >= 12.0:
		return smoothstep(19.0, 21.0, h)
	return 1.0 - smoothstep(4.5, 6.5, h)


## The share of its sight an eye keeps now. `minute` of the day (< 0: do not count the dark); `lit`: what it looks at
## stands in light (a torch in his hand, a lantern, a window), so the dark hides nothing.
static func sight(from: Variant, minute := -1.0, who: StringName = PERSON, lit := false) -> float:
	var k := strength(from)
	if k <= 0.0:
		return 1.0
	var r := rules()
	var row: Dictionary = (r.get("sight", {}) as Dictionary).get(state(from), {})
	var f := _keep(1.0 - float(row.get(String(who), 1.0)), k)
	if minute >= 0.0 and not lit:
		f *= _keep((1.0 - float((r.get("dark", {}) as Dictionary).get(String(who), 1.0))) * dark01(minute), k)
	return clampf(f, float(r.get("sight_floor", 0.25)), 1.0)


## What shortens a person's sight most now: "fog", "rain", "storm", "snow", "blizzard", "sandstorm", "dark" or "".
static func sight_why(from: Variant, minute := -1.0) -> StringName:
	var by_air := 1.0 - sight(from, -1.0)
	var by_dark := 1.0 - sight(from, minute) / maxf(0.01, sight(from, -1.0)) if minute >= 0.0 else 0.0
	if maxf(by_air, by_dark) < 0.12:
		return &""
	return StringName(state(from)) if by_air >= by_dark else &"dark"


## How far a beast's nose reaches now, against a dry still day.
static func nose(from: Variant) -> float:
	var v := float((rules().get("nose", {}) as Dictionary).get(state(from), 1.0))
	return maxf(0.2, 1.0 + (v - 1.0) * strength(from))


## How well a beast finds somebody now: the better of its eyes and its nose, never better than on a clear still day.
static func beast_finds(from: Variant, minute := -1.0, lit := false) -> float:
	return clampf(maxf(sight(from, minute, BEAST, lit), nose(from)), 0.0, 1.0)


## However thick the weather, one already after somebody does not lose him nearer than this ("foe_loses",
## "beast_loses", "watch_loses"): `clear_m` shortened by `share`, held at that.
static func loses_at(clear_m: float, share: float, key: String) -> float:
	return minf(clear_m, maxf(clear_m * share, float((rules().get("keep_m", {}) as Dictionary).get(key, clear_m))))


# ------------------------------------------------------------------ people out of doors

## What the weather asks of whoever is out of doors: &"" (nothing), &"wet" (the idle go in), &"hard" (whoever has no
## need to be out goes in).
static func shelter(from: Variant) -> StringName:
	return StringName(String((rules().get("shelter", {}) as Dictionary).get(state(from), ""))) if strength(from) > 0.0 else &""


## So dark by day that lamps are lit.
static func gloom(from: Variant) -> bool:
	return strength(from) > 0.0 and state(from) in (rules().get("gloom", []) as Array)


## The hour the lamps go by: the clock's, or lamp-lighting time in a gloom by day.
static func lamp_hour(from: Variant, hour: float) -> float:
	var sun := DayLight.sun_hour(hour)
	return DayLight.clock_hour(18.5) if sun > 5.8 and sun < 18.5 and gloom(from) else hour


## Hours until nobody need shelter any more: 0 when it is fair now, -1 when it holds for the next `hours`.
static func fair_in_h(from: Variant, hours := 24) -> float:
	if shelter(from) == &"":
		return 0.0
	var by: Dictionary = rules().get("shelter", {})
	for t: Dictionary in sim_of(from).peek_turns(ceili(float(hours) / 6.0)):
		if String(by.get(String(t["state"]), "")) == "":
			return float(t["in_ticks"]) / 60.0
	return -1.0


# ------------------------------------------------------------------ arrows and fire

## The sideways acceleration (m/s2) the wind gives an arrow in flight: none up to `arrow_calm_ms`, then a share of what
## blows above that. Another hard condition leading (thunder, cold) leaves the archer only a part of it (bears).
static func arrow_push(from: Variant) -> Vector3:
	var w := wind_ms(from)
	var v := w.length()
	var over := v - float(rules().get("arrow_calm_ms", 0.0))
	if over <= 0.0 or v <= 0.0:
		return Vector3.ZERO
	return w / v * over * float(rules().get("arrow_push", 0.0)) * strength(from) * bears(from, &"gale")


## The share of an open flame's heat the falling wet takes now, 0..1 (nothing under a roof: the caller knows).
static func damp01(from: Variant) -> float:
	return clampf(float((rules().get("damp", {}) as Dictionary).get(state(from), 0.0)) * strength(from), 0.0, 0.95)


## How far (m) and which way sparks fly from a burning roof now; ZERO in still air. Rain drowns them.
static func ember_reach(from: Variant) -> Vector3:
	var c: Dictionary = rules().get("carry", {})
	var w := wind_ms(from)
	var v := w.length()
	var lo := float(c.get("from_ms", 4.0))
	if v <= lo:
		return Vector3.ZERO
	var share := clampf((v - lo) / maxf(0.1, float(c.get("full_ms", 14.0)) - lo), 0.0, 1.0)
	return w / v * share * float(c.get("reach_m", 14.0)) * minf(1.0, strength(from)) * (1.0 - damp01(from))


## How wet the thatch of a roof is, 0..1: soaked while rain falls, wet yet after days of it, buried under deep snow.
static func thatch_wet01(from: Variant) -> float:
	var ws := sim_of(from)
	var k := minf(1.0, strength(from))
	if ws == null or k <= 0.0:
		return 0.0
	var t: Dictionary = rules().get("thatch", {})
	var lo := float(t.get("soak_from", 0.4))
	var soak := clampf((float(ws.ground_soak_bps) / 10000.0 - lo) / maxf(0.01, float(t.get("soak_full", 0.8)) - lo), 0.0, 1.0)
	return maxf(maxf(1.0 if rain01(ws) > 0.0 else 0.0, soak), snow01(ws)) * k


## Why a thatch would only smoke and go out if fire were put to it now: "rain", "soaked", "snow", or "" (it would burn).
static func thatch_refuses(from: Variant) -> StringName:
	if thatch_wet01(from) < float((rules().get("thatch", {}) as Dictionary).get("refuses", 0.5)):
		return &""
	if rain01(from) > 0.0:
		return &"rain"
	return &"snow" if snow01(from) >= 0.5 else &"soaked"


## The chance in an hour that lightning strikes something dry near by.
static func lightning_chance_h(from: Variant) -> float:
	var ws := sim_of(from)
	if ws == null or ws.weather_state != "storm":
		return 0.0
	return clampf(float(rules().get("lightning_h", 0.0)) * strength(ws), 0.0, 1.0)


# ------------------------------------------------------------------ the ground

## Mud on an unpaved way, 0..1 (0 until the ground is properly wet; frozen ground is hard).
static func mud01(from: Variant) -> float:
	var ws := sim_of(from)
	if ws == null or ws.ground_soak_bps <= 0 or strength(ws) <= 0.0 or ws.ground_ice_bps > 4000:
		return 0.0
	var lo := float(rules().get("mud_from", 0.25))
	return clampf((float(ws.ground_soak_bps) / 10000.0 - lo) / maxf(0.01, 1.0 - lo), 0.0, 1.0)


## Mud as a foot and a hoof have it, 0..1: wet ground is only damp earth to them (no cost, no word) until it is as deep as `mire_from`; from there on
## it is the whole of `mud01`. Soil that clings (`clings`) is there sooner. Wheels, hosts, fields and prices go by `mud01` (docs/cloud/we/underfoot.md).
static func mire01(from: Variant) -> float:
	return mire_of(mud01(from), clings(land(from)))


static func mire_of(mud: float, clinging := 1.0) -> float:
	return mud if mud * clinging >= float(rules().get("mire_from", 0.7)) else 0.0


## What the weather has left on bare ground, as a foot finds and hears it: SNOW, SLUSH (snow that thaws), MUD (`mire01`), DAMP (wet and no mud yet, or
## a rain that falls now) or &"". The one answer for the step's sound, a hoof's and the screen's.
const SNOW_FELT := 0.2                  # from this much lying snow a foot and a hoof are heard in it
const LIES_SNOW := &"snow"
const LIES_SLUSH := &"slush"
const LIES_MUD := &"mud"
const LIES_DAMP := &"damp"
static func lies(from: Variant) -> StringName:
	if snow01(from) >= SNOW_FELT:
		return LIES_SLUSH if thaws(from) else LIES_SNOW
	if mire01(from) > 0.0:
		return LIES_MUD
	return LIES_DAMP if mud01(from) >= float(rules().get("damp_from", 0.15)) or rain01(from) >= float(rules().get("damp_rain", 0.5)) else &""


## Lying snow, 0..1.
static func snow01(from: Variant) -> float:
	var ws := sim_of(from)
	return clampf(float(ws.ground_snow_bps) / 10000.0, 0.0, 1.0) if ws != null else 0.0


## Rain that falls half ice: the sky's own rain or storm in air hardly over freezing (docs/cloud/we/underfoot.md).
static func sleet(from: Variant) -> bool:
	var ws := sim_of(from)
	return ws != null and ws.systems_weather_enabled and not ws.surface_precipitation_blocked and ws.weather_state in ["rain", "storm"] \
		and float(ws.ambient_temp_dc) < float(rules().get("sleet_c", 3.0)) * 10.0


## In how many hours sleet begins, looked for within `hours`: 0 when it falls now, -1 when none is to be seen coming.
static func sleet_in_h(from: Variant, hours := 6) -> float:
	var ws := sim_of(from)
	if ws == null or not ws.systems_weather_enabled or ws.surface_precipitation_blocked:
		return -1.0
	if sleet(ws):
		return 0.0
	var turns := ws.peek_turns(ceili(float(hours) / 6.0) + 1)
	var under := float(rules().get("sleet_c", 3.0)) * 10.0
	var first := WeatherClimateSim.TICKS_PER_HOUR - posmod(ws.current_tick, WeatherClimateSim.TICKS_PER_HOUR)      # the air turns by the full hour
	var at := first
	while at <= hours * WeatherClimateSim.TICKS_PER_HOUR:
		var st := ws.weather_state
		for t: Dictionary in turns:
			if int(t["in_ticks"]) <= at:
				st = String(t["state"])
		if st in ["rain", "storm"] and float(ws.warmth_ahead_dc(at, st)) < under:
			return float(at) / 60.0
		at += WeatherClimateSim.TICKS_PER_HOUR
	return -1.0


## Lying snow that goes to water now: the air is over freezing and no new snow falls.
static func thaws(from: Variant) -> bool:
	var ws := sim_of(from)
	return ws != null and ws.systems_weather_enabled and not ws.surface_precipitation_blocked and ws.ambient_temp_dc > 0 \
		and not ws.weather_state in ["snow", "blizzard"] and snow01(ws) >= float(rules().get("thaw_from", 0.05))


## How much more the mud of a land holds a foot, a hoof and a wheel than other mud: 1.0, more where the land's own data name a soil
## that clings when it is wet (a quirk of data/biomes, `clay` in the numbers).
static func clings(bid: String) -> float:
	if not _clings.has(bid):
		var most := 1.0
		var by: Dictionary = rules().get("clay", {})
		for q: String in (LandOf.said_of(bid)["quirks"] as Array):
			most = maxf(most, float(by.get(q, 1.0)))
		_clings[bid] = most
	return float(_clings[bid])


## The share of his pace a traveller keeps on a way (`paved` or not): FOOT, MOUNT (a ridden beast), HAUL (goods on wheels), HOST.
static func pace(from: Variant, who: StringName = FOOT, paved := false) -> float:
	var k := strength(from)
	if k <= 0.0:
		return 1.0
	var l := losses(mud01(from), snow01(from), who, clings(land(from)))
	var share := float((rules().get("pace", {}) as Dictionary).get("paved_share", 0.2))
	if paved:                                       # nobody walks or rides in mud on what is laid; wheels bring it there
		l = Vector2(0.0 if who == FOOT or who == MOUNT else l.x * share, l.y * share)
	return maxf(float((rules().get("pace", {}) as Dictionary).get("floor", 0.4)), _keep(maxf(l.x, l.y), k))


## What so much mud (x) and so much snow (y) take of the pace of `who` on unpaved ground whose soil clings so much.
static func losses(mud: float, snow: float, who: StringName, clinging := 1.0) -> Vector2:
	var p: Dictionary = rules().get("pace", {})
	var m := mire_of(mud, clinging) if who == FOOT or who == MOUNT else mud
	return Vector2(minf(1.0, m * float((p.get("mud", {}) as Dictionary).get(String(who), 0.0)) * clinging),
		snow * float((p.get("snow", {}) as Dictionary).get(String(who), 0.0)))


## What slows him most: "mud", "snow" or "".
static func pace_why(from: Variant, who: StringName = FOOT) -> StringName:
	var l := losses(mud01(from), snow01(from), who, clings(land(from)))
	if (who == FOOT or who == MOUNT) and l.x > 0.0 and l.x >= l.y:
		return &"mud"                               # what he hears and feels as mud has its word
	if pace(from, who) > 0.95:
		return &""
	return &"mud" if l.x >= l.y else &"snow"


## The way over a mountain pass now: "open", "hard" or "shut".
static func pass_state(from: Variant) -> StringName:
	var ws := sim_of(from)
	if ws == null or strength(ws) <= 0.0:
		return &"open"
	var p: Dictionary = rules().get("pass", {})
	var s := float(ws.ground_pass_bps) / 10000.0 * minf(1.0, strength(ws))
	if s >= float(p.get("shut", 0.65)):
		return &"shut"
	return &"hard" if s >= float(p.get("hard", 0.35)) else &"open"


## Whether the ice on still water bears `who`: "man", "mount" or "haul".
static func ice_bears(from: Variant, who: StringName = &"man") -> bool:
	var ws := sim_of(from)
	if ws == null or strength(ws) <= 0.0:
		return false
	return float(ws.ground_ice_bps) / 10000.0 >= float((rules().get("ice", {}) as Dictionary).get(String(who), 2.0))


# ------------------------------------------------------------------ what is coming

## The next change of the weather within `hours`: {state, in_hours}, or {} when it holds.
static func coming(from: Variant, hours := 12) -> Dictionary:
	var ws := sim_of(from)
	if ws == null:
		return {}
	var mist := WeOpenSky.mist_turn(ws)          # a mist that is coming at dawn, or lifting
	var in_mist := state(ws) != ws.weather_state
	for t: Dictionary in ws.peek_turns(ceili(float(hours) / 6.0)):
		if in_mist and String(t["state"]) in ["clear", "overcast"] and float(t["in_ticks"]) / 60.0 < float(mist.get("in_hours", 0.0)):
			mist["state"] = String(t["state"])           # the sky turns over the mist, unseen
			continue
		if String(t["state"]) != ws.weather_state and int(t["in_ticks"]) <= hours * 60:
			if not mist.is_empty() and float(mist["in_hours"]) < float(t["in_ticks"]) / 60.0:
				break
			return {"state": String(t["state"]), "in_hours": float(t["in_ticks"]) / 60.0}
	return mist if not mist.is_empty() and float(mist["in_hours"]) <= float(hours) else {}


# ------------------------------------------------------------------ the open country (docs/cloud/we/country.md)

## The land whose weather and ground this is.
static func land(from: Variant) -> String:
	var ws := sim_of(from)
	return ws.surface_land() if ws != null else ""


## How high the rivers run, 0..1 (one level for the whole country): 0 as drawn, 1 in full flood. None with the weather off.
static func river01(from: Variant) -> float:
	var ws := sim_of(from)
	if ws == null or ws.knob_consequences <= 0.0:
		return 0.0
	return clampf(float(ws.ground_river_bps) / 10000.0 * minf(1.0, ws.knob_consequences), 0.0, 1.0)


## What bears on somebody out of doors now, each 0..1: footing (mud or snow), cold, heat, gale, thunder.
static func loads(from: Variant) -> Dictionary:
	var out := {&"footing": 0.0, &"cold": 0.0, &"heat": 0.0, &"gale": 0.0, &"thunder": 0.0}
	var ws := sim_of(from)
	if ws == null or strength(ws) <= 0.0:
		return out
	var h: Dictionary = rules().get("hard", {})
	var t := float(ws.ambient_temp_dc) / 10.0
	out[&"footing"] = clampf((1.0 - pace(ws, FOOT)) / float(h.get("footing_full", 0.25)), 0.0, 1.0)
	out[&"cold"] = _span(t, h.get("cold_c", [2.0, -12.0]))
	out[&"heat"] = _span(t, h.get("heat_c", [27.0, 38.0]))
	out[&"gale"] = _span(wind_ms(ws).length(), h.get("gale_ms", [8.0, 18.0]))
	out[&"thunder"] = 1.0 if state(ws) == "storm" else 0.0
	return out


static func _span(v: float, ends: Variant) -> float:
	var a := float((ends as Array)[0])
	return clampf((v - a) / (float((ends as Array)[1]) - a), 0.0, 1.0)


## The one hard condition the weather lays on the player now (a key of `loads`), or &"" when none is hard.
static func lead(from: Variant) -> StringName:
	var best: StringName = &""
	var top := float((rules().get("hard", {}) as Dictionary).get("from", 0.5))
	var l := loads(from)
	for k: StringName in [&"thunder", &"cold", &"heat", &"footing", &"gale"]:       # of two alike the first
		if float(l[k]) >= top and (best == &"" or float(l[k]) > float(l[best])):
			best = k
	return best


## The share of condition `key` the player is made to bear: the whole of the leading one, of any other only `hard.rest`,
## and never so much that a second one is hard. The weather does not pile up on him; what he walks into himself (a river
## in flood, a hilltop under thunder) is no part of this.
static func bears(from: Variant, key: StringName) -> float:
	var first := lead(from)
	if first == &"" or first == key:
		return 1.0
	var h: Dictionary = rules().get("hard", {})
	var v := float(loads(from)[key])
	return minf(float(h.get("rest", 0.5)), (float(h.get("from", 0.5)) - 0.01) / maxf(0.01, v))


## `pace` for the player, his beast and those who fight him: the footing's loss as far as he bears it.
static func pace_him(from: Variant, who: StringName = FOOT, paved := false) -> float:
	return 1.0 - (1.0 - pace(from, who, paved)) * bears(from, &"footing")


## The air's warmth (C) as his body has it: the sim's own, eased toward a mild day as far as cold or heat is not what leads.
static func air_c(from: Variant) -> float:
	var ws := sim_of(from)
	if ws == null:
		return 12.0
	var t := float(ws.ambient_temp_dc) / 10.0
	var h: Dictionary = rules().get("hard", {})
	var cold_from := float((h.get("cold_c", [2.0, -12.0]) as Array)[0])
	var heat_from := float((h.get("heat_c", [27.0, 38.0]) as Array)[0])
	if t < cold_from:
		return cold_from + (t - cold_from) * bears(ws, &"cold")
	return heat_from + (t - heat_from) * bears(ws, &"heat") if t > heat_from else t


# ------------------------------------------------------------------ the rivers (docs/cloud/we/water.md)

static func river_num(key: String, d: float) -> float:
	return float((rules().get("river", {}) as Dictionary).get(key, d))


## How the rivers run, in a word: &"low", &"high" (it pulls) or &"flood" (no horse takes it).
static func river_state(from: Variant) -> StringName:
	return river_word(river01(from))


static func river_word(r: float) -> StringName:
	if r >= river_num("flood", 0.65):
		return &"flood"
	return &"high" if r >= river_num("high", 0.3) else &"low"


## What a river at height `r` (0..1) is to the world: {rise: metres over its low level, quick: its current against that at low
## water, silt: how brown}. The drawn water, the depth and the pull are all made of these three.
static func river_ways(r: float) -> Dictionary:
	var u := clampf(r, 0.0, 1.0)
	return {"rise": u * river_num("rise_m", 0.45), "quick": lerpf(1.0, river_num("quick", 2.0), u), "silt": smoothstep(0.1, river_num("flood", 0.65), u)}
