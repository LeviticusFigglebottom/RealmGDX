extends SceneTree
## Cloud WE: what lies on the lands, told to whoever draws them (WeLandSnow, docs/cloud/we/land_snow.md). Pure, no world.
##   LS1  a hard winter whitens the meadow and a warm summer bares it; each land has its own number
##   LS2  it comes and goes by small steps, never in a frame; after a leap of the clock it is there at once
##   LS3  one land a look: an hour's reckoning is spread; nothing is sent when nothing has moved
##   LS4  the palette of the looks holds it, home's in Belorgard's own row
##   LS5  planted: a look that hears nothing has green ground under snow, and white ground in summer
## godot --headless --path game --script res://tests/we/test_we_land_snow.gd

const LANDS := ["temperate_meadow", "taiga", "desert_dunes"]

var checks := 0
var fails := 0


class Look extends RefCounted:
	var slot_ids: Array = LANDS.duplicate()
	var got := {}
	var sends := 0
	var most := 0
	func set_weather(rows: Dictionary, _home := -1) -> void:
		sends += 1
		most = maxi(most, rows.size())
		for s: int in rows:
			got[s] = rows[s]


func _ok(id: String, ok: bool, what: String, detail: Variant = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s  [%s]" % ["PASS" if ok else "FAIL", id, what, str(detail).left(300)])


func _initialize() -> void:
	_run.call_deferred()


func _unlike(look: Look, ws: WeatherClimateSim) -> float:
	var worst := 0.0
	for s in LANDS.size():
		worst = maxf(worst, absf((look.got.get(s, Color(0, 0, 0, 0)) as Color).r - WeLandSnow.lies(ws, LANDS[s]).r))
	return worst


func _run() -> void:
	var ws := WeatherClimateSim.new(5, "temperate_meadow", 0, true)
	var look := Look.new()
	var deaf := Look.new()
	var ls := WeLandSnow.new()
	var white := 0.0
	var green := 1.0
	var taiga := 0.0
	for d in range(275, 360, 3):                              # a winter, looked at every third day
		ws.advance_to_tick(d * 1440)
		ls.tend(look, ws, 0, 1.0)
		white = maxf(white, (look.got[0] as Color).r)
		taiga = maxf(taiga, (look.got[1] as Color).r)
		if d == 326:
			_ok("LS5", _unlike(deaf, ws) > 0.3, "planted: a look that hears nothing: green ground under the snow", _unlike(deaf, ws))
	_ok("LS1", white > 0.2 and taiga > 0.7 and (look.got[2] as Color).r == 0.0, "a winter whitens the meadow, the taiga more, the dunes never", [white, taiga])
	for d in range(360 + 100, 360 + 170, 5):
		ws.advance_to_tick(d * 1440)
		ls.tend(look, ws, 0, 1.0)
		green = minf(green, (look.got[1] as Color).r)
	_ok("LS1", green == 0.0 and _unlike(look, ws) < 0.01, "a summer bares the taiga", look.got)
	deaf.got = {0: Color.WHITE, 1: Color.WHITE, 2: Color.WHITE}
	_ok("LS5", _unlike(deaf, ws) > 0.9, "planted: white ground in summer")
	# ---- hour by hour through the first snows of the next winter
	ws.advance_to_tick((360 + 268) * 1440)
	ls.tend(look, ws, 0, 1.0)
	var jump := 0.0
	var rose := 0.0
	var sends0 := look.sends
	look.most = 0
	var looks := 0
	for h in 24 * 24:
		ws.advance_to_tick(ws.current_tick + 60)
		for q in 8:                                       # eight looks of a quarter second: a game hour of two minutes has many more
			var was: Color = look.got[1]
			ls.tend(look, ws, 0, 0.25)
			looks += 1
			jump = maxf(jump, absf((look.got[1] as Color).r - was.r))
			rose = maxf(rose, (look.got[1] as Color).r)
	_ok("LS2", rose > 0.5 and jump <= 0.0126, "the snow of a winter comes by small steps", "to %.2f, never more than %.4f in a look" % [rose, jump])
	_ok("LS3", look.sends - sends0 < looks, "nothing is sent when nothing moves", "%d of %d" % [look.sends - sends0, looks])
	var t0 := Time.get_ticks_usec()
	ws.advance_to_tick(ws.current_tick + 60)
	t0 = Time.get_ticks_usec()
	ls.tend(look, ws, 0, 0.25)
	_ok("LS3", ls._next == 1, "one land a look", "%.2f ms" % (float(Time.get_ticks_usec() - t0) / 1000.0))
	ws.advance_to_tick(ws.current_tick + 1440 * 60)
	ls.tend(look, ws, 0, 0.25)
	_ok("LS2", _unlike(look, ws) < 0.001, "sixty days slept: it lies there as he wakes", _unlike(look, ws))
	# ---- the looks' own palette
	var real := RegionBiomeLook.new()
	real.slot_ids = LANDS.duplicate()
	real.pal = Image.create_empty(RegionBiomeLook.PAL_W, LANDS.size() + 1, false, Image.FORMAT_RGBAH)
	real.set_weather({0: Color(0.5, 0.25, 0.1, 1.0), 1: Color(1.0, 0.0, 0.1, 1.0)}, 0)
	var p := func(row: int) -> Color: return real.pal.get_pixel(RegionBiomeLook.C_WEATHER, row)
	_ok("LS4", absf((p.call(0) as Color).r - 0.5) < 0.01 and (p.call(1) as Color).r > 0.99 and (p.call(3) as Color).is_equal_approx(p.call(0)) and (p.call(2) as Color).a == 0.0, "the palette holds it, home's in Belorgard's own row", [p.call(0), p.call(1), p.call(2), p.call(3)])
	print("WE LAND SNOW: %d/%d passed" % [checks - fails, checks])
	quit(1 if fails > 0 else 0)
