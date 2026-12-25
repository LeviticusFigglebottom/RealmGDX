class_name Weather
extends Node
## The weather as a world state. Fronts roll in and out on their own (or are set by hand); the
## current values ease toward the front's targets so rain builds and fades instead of switching.
## Everything else reads from here: the atmosphere (overcast light, clouds, haze), the wetness
## simulation (rain), the rain effects and the water (rain rings).

const FRONTS := {
	&"clear":    {rain = 0.0,  overcast = 0.0,  clouds = 0.35, wind = 0.8, storm = 0.0},
	&"cloudy":   {rain = 0.0,  overcast = 0.45, clouds = 0.7,  wind = 1.0, storm = 0.0},
	&"drizzle":  {rain = 0.25, overcast = 0.6,  clouds = 0.8,  wind = 0.8, storm = 0.0},
	&"rain":     {rain = 0.6,  overcast = 0.92,  clouds = 0.9,  wind = 1.3, storm = 0.0},
	&"downpour": {rain = 1.0,  overcast = 1.0,  clouds = 0.97, wind = 1.8, storm = 0.0},
	&"storm":    {rain = 1.0,  overcast = 1.0,  clouds = 1.0,  wind = 2.2, storm = 1.0},
}
const ORDER: Array[StringName] = [&"clear", &"cloudy", &"drizzle", &"rain", &"downpour", &"storm"]
const EASE := 0.08   # per second toward the targets (~20 s for a front to arrive)

var auto := true     # let fronts change on their own
var front: StringName = &"clear"
var rain := 0.0
var overcast := 0.0
var clouds := 0.35
var wind := 0.8
var drip := 0.0      # lingers after rain: eaves and crowns keep dripping
var storm := 0.0     # 0..1: lightning
var gust := 1.0      # wind multiplier: gusts roll through, much stronger in a storm
var _gust_t := 0.0

var _timer := 120.0
var _rng := RealmRng.Cursor.new(1, 0, RealmRng.STREAM_TRV_WEATHER, RealmRng.hash_string("world_weather"))


func set_front(name: StringName, instant := false) -> void:
	front = name
	_timer = _rng.next_range(90.0, 240.0)
	if instant:
		var f: Dictionary = FRONTS[front]
		rain = f.rain
		overcast = f.overcast
		clouds = f.clouds
		wind = f.wind
		storm = f.storm
		drip = rain


## The next front by hand (a key in the slice): clear -> cloudy -> drizzle -> rain -> downpour -> storm -> clear.
func cycle() -> void:
	auto = false
	set_front(ORDER[(ORDER.find(front) + 1) % ORDER.size()], true)  # instant, for testing


func _process(delta: float) -> void:
	if auto:
		_timer -= delta
		if _timer <= 0.0:  # drift to a neighbouring front, so weather builds and clears gradually
			var i := ORDER.find(front) + (1 if _rng.next_f01() < 0.5 else -1)
			set_front(ORDER[clampi(i, 0, ORDER.size() - 1)])
	var f: Dictionary = FRONTS[front]
	var k := 1.0 - exp(-EASE * delta)
	rain = lerpf(rain, f.rain, k)
	overcast = lerpf(overcast, f.overcast, k)
	clouds = lerpf(clouds, f.clouds, k)
	wind = lerpf(wind, f.wind, k)
	storm = lerpf(storm, f.storm, k)
	drip = maxf(rain, drip - delta / 90.0)
	# Gusts: a few slow swells summed, sharpened so they arrive as bursts rather than a hum.
	_gust_t += delta
	# The overall swell is slow (8-20 s); the quick local gusts are bands rolling across the land in
	# the shaders, so nothing here changes fast enough to read as a twitch.
	var g := sin(_gust_t * 0.31) * 0.6 + sin(_gust_t * 0.53 + 1.3) * 0.4
	gust = 1.0 + maxf(g, 0.0) * (0.25 + 0.6 * storm)
