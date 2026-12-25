class_name ValleyClock
extends RefCounted
## The valley's in-game clock as the AI sees it (AI spec 2.1). Everything scheduled reads minute_of_day() here and
## nothing reads a frame timer.
##
## Where the time comes from is a mode, because at the Phase 0 baseline the valley's own clock (the Chronicle tick,
## shown by AtmosphereRig) does not advance during play:
##   FOLLOW  ask a bound source every step ({minute, day, rate} or {}); the default in the Living Valley, where the
##           source is the sky the player sees, so people keep the hours the light shows. (It was asked twice a second:
##           whoever stands where the clock says stood still for half a second and then jumped; lane prod-motion.)
##           `rate` is the source's game minutes a real minute and becomes time_scale: a walk timed on the clock is
##           walked at a walking pace whatever the length of the day.
##   FREE    advance on its own at time_scale (data/ai/valley_clock.json: 20, one day in 72 real minutes).
##   FIXED   stay where set_minute() put it (tests and captures).
## Making the valley's clock run is the World track's job (request AI->World W-2); when it does, FOLLOW picks it up
## with no change here.

const MODE_FOLLOW := &"follow"
const MODE_FREE := &"free"
const MODE_FIXED := &"fixed"

var time_scale := 20.0
var minutes_per_day := 1440
var start_minute := 480
var market_day_every := 7
var market_day_offset := 0
var schedule_jitter_min := 20

var mode: StringName = MODE_FREE
var _minute := 480.0
var _day := 0
var _source := Callable()
var _jumped := false


func _init() -> void:
	var cfg := AiData.load_doc("valley_clock")
	time_scale = float(cfg.get("time_scale", 20))
	minutes_per_day = int(cfg.get("minutes_per_day", 1440))
	start_minute = int(cfg.get("start_minute", 480))
	market_day_every = maxi(1, int(cfg.get("market_day_every_days", 7)))
	market_day_offset = int(cfg.get("market_day_offset", 0))
	schedule_jitter_min = int(cfg.get("schedule_jitter_min", 20))
	_minute = float(start_minute)


## Follow an outside clock. `source` returns {"minute": float 0..1440, "day": int} or {} when it has no answer.
func bind_source(source: Callable) -> void:
	var _qt := ValleyLife.QB()
	bind_source_q30(source)
	ValleyLife.QE("valley_clock.bind_source", _qt)


func bind_source_q30(source: Callable) -> void:
	_source = source
	mode = MODE_FOLLOW
	advance(0.0)


func set_free_running(from_minute := -1.0) -> void:
	var _qt := ValleyLife.QB()
	set_free_running_q30(from_minute)
	ValleyLife.QE("valley_clock.set_free_running", _qt)


func set_free_running_q30(from_minute := -1.0) -> void:
	mode = MODE_FREE
	if from_minute >= 0.0:
		_minute = fposmod(from_minute, float(minutes_per_day))


## Pin the clock (tests, captures). Schedules see a jump and may settle people at once.
func set_minute(minute: float, day := -1) -> void:
	var _qt := ValleyLife.QB()
	set_minute_q30(minute, day)
	ValleyLife.QE("valley_clock.set_minute", _qt)


func set_minute_q30(minute: float, day := -1) -> void:
	mode = MODE_FIXED
	_minute = fposmod(minute, float(minutes_per_day))
	if day >= 0:
		_day = day
	_jumped = true


func advance(dt_real: float) -> void:
	var _qt := ValleyLife.QB()
	advance_q30(dt_real)
	ValleyLife.QE("valley_clock.advance", _qt)


func advance_q30(dt_real: float) -> void:
	if mode == MODE_FREE:
		_minute += dt_real * time_scale / 60.0
		while _minute >= float(minutes_per_day):
			_minute -= float(minutes_per_day)
			_day += 1
	elif mode == MODE_FOLLOW:
		if not _source.is_valid():
			return
		var got: Variant = _source.call()
		if got is Dictionary and (got as Dictionary).has("minute"):
			var m := fposmod(float(got["minute"]), float(minutes_per_day))
			var d := int((got as Dictionary).get("day", _day))
			var diff := absf(m - _minute)
			if minf(diff, float(minutes_per_day) - diff) > 45.0 or d != _day:
				_jumped = true
			_minute = m
			_day = d
			var rate := float((got as Dictionary).get("rate", 0.0))
			if rate > 0.0:
				time_scale = rate


## True once after the time moved by more than a schedule can walk (a pinned minute, a new day, a jump of the source).
func consume_jump() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = consume_jump_q30()
	ValleyLife.QE("valley_clock.consume_jump", _qt)
	return _qr


func consume_jump_q30() -> bool:
	var j := _jumped
	_jumped = false
	return j


## The same, asked without using it up.
func jumped() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = jumped_q30()
	ValleyLife.QE("valley_clock.jumped", _qt)
	return _qr


func jumped_q30() -> bool:
	return _jumped


func minute_f() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = minute_f_q30()
	ValleyLife.QE("valley_clock.minute_f", _qt)
	return _qr


func minute_f_q30() -> float:
	return _minute


func minute_of_day() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = minute_of_day_q30()
	ValleyLife.QE("valley_clock.minute_of_day", _qt)
	return _qr


func minute_of_day_q30() -> int:
	return posmod(int(floor(_minute)), minutes_per_day)


func hour_f() -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = hour_f_q30()
	ValleyLife.QE("valley_clock.hour_f", _qt)
	return _qr


func hour_f_q30() -> float:
	return _minute / 60.0


func day() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = day_q30()
	ValleyLife.QE("valley_clock.day", _qt)
	return _qr


func day_q30() -> int:
	return _day


func is_market_day() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_market_day_q30()
	ValleyLife.QE("valley_clock.is_market_day", _qt)
	return _qr


func is_market_day_q30() -> bool:
	return posmod(_day, market_day_every) == posmod(market_day_offset, market_day_every)


func is_night() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_night_q30()
	ValleyLife.QE("valley_clock.is_night", _qt)
	return _qr


func is_night_q30() -> bool:
	var h := hour_f()
	return h < 5.5 or h >= 20.0


func hhmm() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = hhmm_q30()
	ValleyLife.QE("valley_clock.hhmm", _qt)
	return _qr


func hhmm_q30() -> String:
	var m := minute_of_day()
	return "%02d:%02d" % [m / 60, m % 60]
