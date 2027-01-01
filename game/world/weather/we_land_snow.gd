class_name WeLandSnow
extends RefCounted
## Cloud WE: the snow, the wet and the rivers' height that lie on each land now, handed to whoever draws the lands (the lead's word of
## 24 December: WE writes the numbers, look the shaders). One number a land, from the ground every rule goes by
## (WeatherClimateSim.ground_seen), read anew once a game hour, one land a look; what is shown goes toward it over some twenty seconds, so
## that snow comes and goes over hours and never in a frame. After a leap of the clock (a night slept, a waystone, a load) it is there.
## RegionBiomeLook.set_weather puts it into column C_WEATHER of the looks' palette: (snow, wet, river, told).

const EASE_PER_S := 0.05                 # of the whole, a real second
const SEND_S := 0.25
const LEAP_TICKS := 240                  # so far at once is no hour lived through

var shown := {}                          # slot -> Color
var due := {}                            # slot -> Color
var _hour := -1
var _tick := -1
var _next := 0
var _acc := 0.0
var _of := 0                             # the look it was told to


## Has the clock leapt since the last look, so that the next reckons every land at once (some 15 ms)?
func leapt(look: Object, ws: WeatherClimateSim) -> bool:
	return _of != int(look.get_instance_id()) or _tick < 0 or absi(ws.current_tick - _tick) >= LEAP_TICKS


## `look`: RegionBiomeLook (slot_ids, set_weather); `home`: the slot of the land home lies in, -1 where it is none of them: then
## `home_land` is told by itself, one slot past the last. True when something was sent.
func tend(look: Object, ws: WeatherClimateSim, home: int, dt: float, home_land := "") -> bool:
	if look == null or ws == null:
		return false
	_acc += dt
	if _acc < SEND_S:
		return false
	var step := _acc * EASE_PER_S
	_acc = 0.0
	var ids: Array = look.get(&"slot_ids")
	if home < 0 and home_land != "":
		ids = ids + [home_land]
	var leap := leapt(look, ws)
	_of = int(look.get_instance_id())
	_tick = ws.current_tick
	@warning_ignore("integer_division")
	var hour := ws.current_tick / 60
	if hour != _hour:
		_hour = hour
		_next = 0
		var under := ids.find(ws.surface_land())     # the land he stands in first: its ground is reckoned already
		if under >= 0:
			due[under] = lies(ws, String(ids[under]))
	if leap:
		shown.clear()
		due.clear()
		for s in ids.size():
			due[s] = lies(ws, String(ids[s]))
		_next = ids.size()
	elif _next < ids.size():                 # one land a look: a land nobody is in costs some milliseconds to reckon
		due[_next] = lies(ws, String(ids[_next]))
		_next += 1
	var sent := {}
	for s: int in due:
		var to: Color = due[s]
		var was: Color = shown.get(s, to)
		var now := Color(move_toward(was.r, to.r, step), move_toward(was.g, to.g, step), move_toward(was.b, to.b, step), to.a)
		if not shown.has(s) or not now.is_equal_approx(was):
			shown[s] = now
			sent[s] = now
	if sent.is_empty():
		return false
	look.call(&"set_weather", sent, home)
	return true


## What lies on `land` now. Snow and wet as every rule has them; `told` 0 with the weather switched off (then the look's own snow stands).
static func lies(ws: WeatherClimateSim, land: String) -> Color:
	if not ws.systems_weather_enabled:
		return Color(0.0, 0.0, 0.0, 0.0)
	var g := ws.ground_seen(land)
	return Color(clampf(float(g[1]) / 10000.0, 0.0, 1.0), clampf(float(g[0]) / 10000.0, 0.0, 1.0), WeatherActs.river01(ws), 1.0)
