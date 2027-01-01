class_name DayLight
extends RefCounted
## How long the light lasts on a day of the year (cloud WE, docs/cloud/we/daylight.md): the one source for whoever asks whether it is light.
## Midsummer 04:45 to 21:15, midwinter 08:00 to 16:15, between them an even swing. Whoever works by the clock (shops, watches, bells, sleep) asks
## the clock and not this.
##
## `sun_hour` turns an hour of the clock into the hour the sun has: 05:30 at sunrise, 19:00 at sunset, whatever the day. Every curve of light and
## dark keeps its own numbers in the sun's hours and asks with sun_hour(h) in place of h. Near sunrise and sunset the sun's hours run slower in
## summer (a long dusk) and faster in winter.
##
## `today` is the day of the year the world stands at, 0..1 from the first day of spring; the sky (AtmosphereRig) sets it from the weather's
## snapshot. NAN: no world stands, and the sun's hours are the clock's.

const RISE := 5.5                      # the sun's own hours: what every curve of light was tuned to
const SET := 19.0
const MIDSUMMER := 0.375               # the middle of summer, of four even seasons from spring on
const RISE_MID := 6.375                # sunrise 04:45 to 08:00
const RISE_SWING := 1.625
const SET_MID := 18.75                 # sunset 21:15 to 16:15
const SET_SWING := 2.5
const PACE_MID := 0.925                # sun's hours in an hour of the clock at the horizon: 0.65 at midsummer, 1.2 at midwinter
const PACE_SWING := 0.275

static var today := NAN


## Midsummer 1, midwinter -1.
static func high01(y := today) -> float:
	return cos(TAU * (y - MIDSUMMER))


static func rise_h(y := today) -> float:
	return RISE if is_nan(y) else RISE_MID - RISE_SWING * high01(y)


static func set_h(y := today) -> float:
	return SET if is_nan(y) else SET_MID + SET_SWING * high01(y)


## The hour the sun has at hour `h` of the clock, 0..24.
static func sun_hour(h: float, y := today) -> float:
	if is_nan(y):
		return fposmod(h, 24.0)
	var up := rise_h(y)
	var down := set_h(y)
	var pace := PACE_MID - PACE_SWING * high01(y)
	var c := fposmod(h - up, 24.0) + up            # from this sunrise to the next
	if c <= down:
		return _bend(c, up, down, RISE, SET, pace)
	return fposmod(_bend(c, down, up + 24.0, SET, RISE + 24.0, pace), 24.0)


## The hour of the clock at which the sun has hour `s`: sun_hour the other way round.
static func clock_hour(s: float, y := today) -> float:
	if is_nan(y):
		return fposmod(s, 24.0)
	var up := rise_h(y)
	var want := fposmod(s - RISE, 24.0)
	var lo := 0.0
	var hi := 24.0
	for _i in 30:
		var m := (lo + hi) * 0.5
		if fposmod(sun_hour(up + m, y) - RISE, 24.0) < want:
			lo = m
		else:
			hi = m
	return fposmod(up + hi, 24.0)


## How many of the sun's hours go by in an hour of the clock at hour `h`.
static func pace(h: float, y := today) -> float:
	return 1.0 if is_nan(y) else maxf(0.1, fposmod(sun_hour(h + 0.05, y) - sun_hour(h, y), 24.0) / 0.05)


## A cubic from (x0, y0) to (x1, y1) that leaves and arrives at slope `m`: no jump and no kink at the horizon.
static func _bend(x: float, x0: float, x1: float, y0: float, y1: float, m: float) -> float:
	var w := x1 - x0
	var t := clampf((x - x0) / w, 0.0, 1.0)
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * y0 + (t3 - 2.0 * t2 + t) * w * m + (3.0 * t2 - 2.0 * t3) * y1 + (t3 - t2) * w * m


## Where in the year day `day` of the weather's calendar lies (the sim's own day when below 0). Where the seasons stand still: the middle of the one
## that is, so its days are of one length.
static func year_of(ws: WeatherClimateSim, day := -1) -> float:
	if ws == null:
		return NAN
	var held := ws.season_fixed()
	if held != "":
		return (float(["spring", "summer", "autumn", "winter"].find(held.to_lower())) + 0.5) / 4.0
	var len_y := float(4 * ws.season_days)
	return fposmod(float(posmod(ws.day if day < 0 else day, WeatherClimateSim.DAYS_PER_YEAR) + ws.season_shift_days()), len_y) / len_y


## "07:42" of an hour of the clock.
static func hhmm(h: float) -> String:
	var m := roundi(fposmod(h, 24.0) * 60.0) % 1440
	@warning_ignore("integer_division")
	return "%02d:%02d" % [m / 60, m % 60]
