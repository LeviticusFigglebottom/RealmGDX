extends SceneTree
## Cloud WE: the length of the day by the season (DayLight, docs/cloud/we/daylight.md). Rules, then New Journey.
##   DL1  midsummer 04:45 to 21:15, midwinter 08:00 to 16:15, even between: no day differs from the next by more than three minutes
##   DL2  the sun's hour runs on without a jump or a step back, is 5.5 at sunrise and 19 at sunset, and clock_hour is its way back
##   DL3  dusk is longer in summer than in winter
##   DL4  the day of the year comes from the weather's calendar: a journey begun in winter, one whose seasons stand still, no world at all
##   DL5  over the whole year nobody calls it night while the sun is up, and nobody day when the sky is at its darkest: sight, sound, lamps, goals,
##        wolves, the hungry night, encounters, residents
##   DL6  planted: a reader with hours of its own is caught by DL5's rule
##   DL7  New Journey in winter: at 17:30 the sky is dark and the lamps are lit, and the shops' clock says work; F5 and F9 keep it; the same hour in
##        summer is full day, and at 20:30 there is light and no wolf's hour
## godot --headless --path game --script res://tests/we/test_we_daylight.gd [-- rules]

const LJ := preload("res://tests/life/life_journey.gd")
const QP := preload("res://tests/qa/qa_play_lib.gd")

var checks := 0
var fails := 0
var v: LivingValley = null


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0, true, false, true).timeout.connect(func() -> void:
		print("FAIL watchdog: past 900 s")
		quit(2))
	_run.call_deferred()


func _gate(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(700)])


func _run() -> void:
	_rules()
	if not OS.get_cmdline_user_args().has("rules"):
		var p := QP.new(self, "we_daylight")
		var booted: bool = await p.boot(true, "old_empire", 5, {"travel.encounter_rate": 0.0, "time.start_season": "winter"})
		v = p.v if booted else null
		if v == null or v.world == null:
			_gate("DL7", false, "New Journey in winter boots")
		else:
			await _journey(p)
		if v != null:
			await p.finish()
	print("RESULT test_we_daylight: %d of %d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)


static func _table() -> String:
	var out := PackedStringArray()
	for m in 12:
		var y := (float(m) + 0.5) / 12.0
		out.append("%s-%s" % [DayLight.hhmm(DayLight.rise_h(y)), DayLight.hhmm(DayLight.set_h(y))])
	return " ".join(out)


func _rules() -> void:
	var su := DayLight.MIDSUMMER
	var wi := su + 0.5
	var step := 0.0
	for d in 360:
		step = maxf(step, maxf(absf(DayLight.rise_h((d + 1) / 360.0) - DayLight.rise_h(d / 360.0)), absf(DayLight.set_h((d + 1) / 360.0) - DayLight.set_h(d / 360.0))) * 60.0)
	_gate("DL1", [DayLight.hhmm(DayLight.rise_h(su)), DayLight.hhmm(DayLight.set_h(su)), DayLight.hhmm(DayLight.rise_h(wi)), DayLight.hhmm(DayLight.set_h(wi))] == ["04:45", "21:15", "08:00", "16:15"]
		and step < 3.0, "midsummer and midwinter, and even between (%.1f minutes a day at the most)" % step, _table())
	var worst := 0.0
	var back := 0.0
	var ends := true
	var home := 0.0
	for k in 24:
		var y := k / 24.0
		ends = ends and is_equal_approx(DayLight.sun_hour(DayLight.rise_h(y), y), 5.5) and is_equal_approx(DayLight.sun_hour(DayLight.set_h(y) - 0.00001, y), 19.0)
		for m in 1440:
			var a := DayLight.sun_hour(m / 60.0, y)
			var st := fposmod(DayLight.sun_hour((m + 1) / 60.0, y) - a + 12.0, 24.0) - 12.0
			worst = maxf(worst, st * 60.0)
			back = minf(back, st)
			if m % 30 == 0:
				home = maxf(home, absf(fposmod(DayLight.clock_hour(a, y) - m / 60.0 + 12.0, 24.0) - 12.0))
	_gate("DL2", ends and back >= 0.0 and worst < 2.5 and home < 0.01, "the sun's hour runs on", "fastest %.2f, slowest step %.4f, the way back within %.4f h" % [worst, back, home])
	var dusk := func(y: float) -> float: return fposmod(DayLight.clock_hour(20.6, y) - DayLight.clock_hour(18.2, y), 24.0) * 60.0      # from the light's first sinking to full night
	_gate("DL3", float(dusk.call(su)) > float(dusk.call(wi)) * 1.2, "a long dusk in summer, a short one in winter", "%d and %d minutes" % [roundi(dusk.call(su)), roundi(dusk.call(wi))])
	var none := DayLight.year_of(null)
	DayLight.today = none
	var plain := is_equal_approx(DayLight.sun_hour(17.25), 17.25) and is_equal_approx(DayLight.clock_hour(3.5), 3.5) and AtmosphereRig.night_factor_for_hour(12.0) == 0.0
	var ws := WeatherClimateSim.new(3, "temperate_meadow", 45 * 1440, true)
	var spring := DayLight.year_of(ws)
	ws.apply_knobs({"time.start_season": "winter"})
	var winter := DayLight.year_of(ws)
	ws.apply_knobs({"systems.seasons": false})
	_gate("DL4", plain and absf(spring - 0.125) < 0.01 and absf(winter - 0.875) < 0.01, "the day of the year is the calendar's; with no world the clock is the sun's", [spring, winter])
	var bad := _who_differs(_readers())
	_gate("DL5", bad.is_empty(), "every reader says day and night as the sky does", bad)
	var own := _who_differs({"own hours": func(h: float) -> bool: return h >= 20.0 or h < 5.0})
	_gate("DL6", not own.is_empty(), "(planted) one with hours of its own is caught", own)
	DayLight.today = NAN


## name -> (hour) -> bool, is it night.
func _readers() -> Dictionary:
	var clock := ValleyClock.new()
	return {
		"sight": func(h: float) -> bool: return WeatherActs.dark01(h * 60.0) > 0.5,
		"sound": func(h: float) -> bool: return SoundFacts.night_of(h) > 0.5,
		"places' lamps": func(h: float) -> bool: return ValleyPlaces.darkness(h) > 0.99,
		"goals": func(h: float) -> bool: return OrientationLine.is_dark(roundi(h * 60.0)),
		"hungry night": func(h: float) -> bool: return HungryNight.is_dark(h),
		"encounters": func(h: float) -> bool: return WildWorldRead.is_night(h),
		"captives": func(h: float) -> bool: return ValleyCaptive.is_night(roundi(h * 60.0)),
		"residents": func(h: float) -> bool:
			clock.set(&"_minute", h * 60.0)
			return clock.is_night()}


func _who_differs(rs: Dictionary) -> Dictionary:
	var out := {}
	for k in 12:
		DayLight.today = k / 12.0
		for m in range(0, 1440, 10):
			var h := m / 60.0
			var alt := AtmosphereRig.sun_altitude_deg_for(h)
			var night := AtmosphereRig.night_factor_for_hour(h)
			for n: String in rs:
				var says := bool((rs[n] as Callable).call(h))
				if not out.has(n) and (says and alt > 0.5 or not says and night > 0.999):
					out[n] = "%s in month %d: says %s, sun %.1f, night %.2f" % [DayLight.hhmm(h), k, "night" if says else "day", alt, night]
	return out


func _frames(n: int) -> void:
	for _i in n:
		await physics_frame


func _at(hour: float) -> void:
	var now := ValleyOrientation.visible_minute(v)
	var by := posmod(roundi(hour * 60.0) - posmod(now, 1440), 1440)
	if by > 0:
		ValleyOrientation.pass_minutes(v, by)
	await _frames(40)


func _seen() -> Dictionary:
	return {"clock": DayLight.hhmm(v.atmosphere_rig.get_hour()), "sun": snappedf(v.atmosphere_rig.get_sun_altitude_deg(), 0.1), "night": snappedf(v.atmosphere_rig.get_night_factor(), 0.01),
		"day": snappedf(DayLight.today, 0.001), "dark": OrientationLine.is_dark(posmod(ValleyOrientation.visible_minute(v), 1440)), "wolves": WildWorldRead.is_night(WildEncounters.hour_of(v)),
		"label": v.atmosphere_rig.get_time_of_day_label(), "stalls": ValleyDeedsPresenter.stalls_kept_at(posmod(ValleyOrientation.visible_minute(v), 1440))}


func _season(se: String) -> void:
	v.session.weather_sim.apply_knobs({"time.start_season": se})
	LJ.dry_sky(v)
	await _frames(20)


func _journey(p: Object) -> void:
	await _frames(60)
	LJ.dry_sky(v)
	await _at(17.5)
	var w := _seen()
	_gate("DL7", float(w["sun"]) < 0.0 and float(w["night"]) > 0.3 and bool(w["stalls"]) and String(w["label"]) in ["Blue Dusk", "Starlit Night"], "winter, half past five: the sun is down and people are at work", w)
	await p.key("F5")
	await _frames(20)
	await _season("summer")
	await p.key("F9")
	await _frames(60)
	for _i in 3000:
		if v._ready_done and not v.world.is_held(v.player_actor):
			break
		await physics_frame
	await _frames(60)
	var again := _seen()
	_gate("DL7", absf(float(again["day"]) - float(w["day"])) < 0.002 and float(again["sun"]) < 0.0 and bool(again["dark"]) == bool(w["dark"]), "F5 and F9: the same short day", again)
	await _season("summer")
	await _at(17.5)
	var s := _seen()
	_gate("DL7", float(s["sun"]) > 15.0 and float(s["night"]) == 0.0, "summer, the same hour: full day", s)
	await _at(20.5)
	var e := _seen()
	_gate("DL7", float(e["sun"]) > 0.0 and not bool(e["dark"]) and not bool(e["wolves"]), "summer, half past eight: the sun is still up and no wolf's hour", e)
	await _at(23.75)
	var n := _seen()
	_gate("DL7", bool(n["dark"]) and bool(n["wolves"]) and float(n["night"]) > 0.99, "and near midnight it is night after all", n)
