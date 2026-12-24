extends RefCounted
## The country half of bot_we_weather.gd (WE_BOT=country): he lives a stormy autumn week out in the open country, on foot
## and on horseback, over borders with W held, at the river's bank, among travellers and in Belorgard at night. Not a test
## by itself. His diary is what the screen shows and people say; the checks beside it ask the world whether that was so.
## He is set down between his places (LJ.stand); needs are full, and each dawn he has eaten, drunk and slept.
##   WC1  he saw three kinds of weather or more, foul ones among them, in two lands or more, and crossed borders by W
##   WC2  the sky drawn is the weather that acts, and so is the word said on coming into a land
##   WC3  never more than one hard thing on him at once, measured on his body: pace, breath, the bolts over him
##   WC4  no hidden penalty: whatever takes a share of his pace or breath had been read on the screen
##   WC5  whatever foul weather came while he was awake had been told before it came
##   WC6  over a border the front holds, an hour on the land's own weather is there, and what was seen from outside is met
##   WC7  the river's word at the bank is the water that stands there, and rain and dry days are seen in it
##   WC8  F5 and F9 a moment after a border keep the land, its ground, the river, the sky and the turn to come
##   WC9  travellers' answers came true
## PLANTED (WE_BOT_PLANT), each for the check it must turn red: mild (WC1), sky (WC2), pile (WC3), mute (WC4 and WC5),
##   several at once with commas; seam (WC6), river (WC7), load (WC8), liar (WC9).

const LJ := preload("res://tests/life/life_journey.gd")
const FOUL := ["rain", "storm", "snow", "blizzard", "sandstorm", "fog", "heatwave"]
const HARD := 0.5                       # as much of a condition's whole load as counts as a hard one
const LOOK_S := 12.0                    # so long he stands and looks: a sign waits 9 s for the one before it
const HASTE := 3.0                      # his seconds go by three times as fast (clock, signs and steps alike)
const TAUGHT_MIN := 1440 * 3            # what the screen said so long ago he still knows

var bot: SceneTree = null
var v: LivingValley = null
var plant := ""
var heard: Array = []                   # [minute, line] as each came on the screen
var _up := {}                           # what stands on the screen now
var _new: Array[String] = []            # what came since the last look
var _lands := {}
var _kinds := {}
var _by_land := {}                      # "day hour" -> {land: weather}
var _unlike: Array[String] = []
var _piled: Array[String] = []
var _hidden: Array[String] = []
var _untold: Array[String] = []
var _told := 0
var _named := 0
var _felt := {}                         # what bore on him -> looks
var _crossed: Array[String] = []
var _seams: Array[String] = []
var _met := 0
var _river: Array = []                  # [day, metres it stood over its low level, word]
var _river_bad: Array[String] = []
var _asked := 0
var _false: Array[String] = []
var _was := {}                          # the last look: {land, state, at}
var _regen := 0.0
var _hp := 0.0
var _hurts: Array[String] = []
var _front := {}                        # land -> the last sky he had in it
var _rides := 0
var _going := false                     # W stays held from one turn of the road to the next


func _init(p_bot: SceneTree, p_plant: String) -> void:
	bot = p_bot
	v = p_bot.get(&"v")
	plant = p_plant


func _planted(what: String) -> bool:
	return what in plant.split(",")


func _now() -> int:
	return ValleyOrientation.visible_minute(v)


func _ws() -> WeatherClimateSim:
	return v.session.weather_sim


func _when() -> String:
	var m := _now()
	@warning_ignore("integer_division")
	return "Day %d, %02d:%02d" % [m / 1440 + 1 - _day0, posmod(m, 1440) / 60, m % 60]


var _day0 := 0


func _tell(line: String) -> void:
	bot.call(&"_tell", "%s. %s" % [_when(), line])


# ------------------------------------------------------------------ his eyes

## Reads the screen: whatever is on it now and was not a moment ago is written down with its minute.
func _read() -> void:
	_front[_ws().surface_land()] = _ws().weather_state
	var on := {}
	var a := v.player_actor
	if a.vitals.hp < _hp - 1.0:                 # he is no fighter: hurt is written down, and mended before it fells him
		_hurts.append("%s %d" % ["by lightning" if _up.keys().any(func(l: String) -> bool: return l == ValleyOpenSky.word("struck")) else "by a beast", roundi(_hp - a.vitals.hp)])
		a.vitals.hp = a.vitals.max_hp
	_hp = a.vitals.hp
	for t: String in bot.call(&"_screen"):
		for line: String in t.split("\n"):
			line = line.strip_edges()
			if line.length() > 3:
				on[line] = true
				if not _up.has(line):
					heard.append([_now(), line])
					_entered(line)
					if line.length() > 14:
						_new.append(line)
	_up = on


## Stands and looks for `s` seconds.
func _watch(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) * Engine.time_scale < s * 1000.0:
		for _i in 3:
			await bot.process_frame
		_read()


func _has_read(part: String, since: int) -> bool:
	return part != "" and heard.any(func(h: Array) -> bool: return int(h[0]) >= since and String(h[1]).contains(part))


## The part of a line before its first blank.
static func _head(line: String) -> String:
	return line.get_slice("{", 0).strip_edges()


## The word said on coming into a land ("Moor. Rain is falling.") against the sky that is drawn at that moment.
func _entered(line: String) -> void:
	var ws := _ws()
	for st: String in ValleyOpenSky._row("sky"):
		if line == ValleyOpenSky.word("enter").format([String(ws.get_biome_meta(ws.surface_land())["name"]), ValleyOpenSky._row("sky")[st]]):
			_named += 1
			_mend_plants()
			if st != _drawn():
				_unlike.append("%s: \"%s\" under a sky of %s" % [_when(), line, _drawn()])


## What he sees overhead, in a word.
func _sky_word() -> String:
	return String(WeatherClimateSim._STATE_DISPLAY_LABELS.get(_drawn(), "?"))


func _drawn() -> String:
	return String((v.atmosphere_rig._last_telemetry as Dictionary).get("weather_state", ""))


# ------------------------------------------------------------------ getting about

## The clock to `minute` of the day; nothing when a slow box has let it go by already.
func _to(minute: int) -> void:
	if posmod(_now(), 1440) < minute or minute < 720 and posmod(_now(), 1440) > 1080:
		await bot.call(&"_to", minute)
	if _planted("river"):
		v.world.region.set_river(0.0, 1.0, 0.0)
		ValleyWeWater.of(v).level = WeatherActs.river01(v.session)
	_mend_plants()


## Plants that the game would undo by itself are put back.
func _mend_plants() -> void:
	if _planted("sky") and _ws().weather_state != "clear":
		(v.atmosphere_rig._last_telemetry as Dictionary)["weather_state"] = "clear"


func _afoot() -> void:
	var vm := ValleyMounts.of(v)
	if vm.is_mounted(0):
		vm.dismount(0, true)
		await _watch(0.5)


## Set down at `p`, ground under him, and as long as it takes for the sky of that land to have him.
func _down(p: Vector3, to: Vector3) -> void:
	await _afoot()
	LJ.stand(v, p, to)
	var t0 := Time.get_ticks_msec()
	while v.world.is_held(v.player_actor) and Time.get_ticks_msec() - t0 < 60000:
		await bot.process_frame
	var ground := v.world.region.look.biome_at(p)
	while _ws().surface_land() != ground and Time.get_ticks_msec() - t0 < 110000:
		await _watch(0.5)


func _mount() -> bool:
	var vm := ValleyMounts.of(v)
	vm.grant_horse(0)
	var hb := vm.body(0)
	for side: Vector3 in [Vector3(1.4, 0, 0), Vector3(-1.4, 0, 0), Vector3(0, 0, 1.4), Vector3(0, 0, -1.4)]:
		hb.mode = &"idle"
		hb.place(LJ.ground(v, v.player_actor.global_position + side), 0.0)
		for _i in 20:
			await bot.physics_frame
		if bool(vm.mount(0)["ok"]):
			return true
	return false


func _him() -> Vector3:
	var a := v.player_actor
	return (a.carrier as Node3D).global_position if a.carrier is HorseBody else a.global_position


## W held along `d` for `m` metres (or `s` seconds); round a trunk a few steps aside. The least share of his pace he had.
func _walk(d: Vector3, m: float, s: float) -> Dictionary:
	v.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
	var from := _him()
	var last := from
	var least := 1.0
	var t := 0
	Input.action_press(&"move_forward")
	while float(t) / 60.0 < s and (_him() - from).dot(d.normalized()) < m:
		await bot.physics_frame
		t += 1
		if t > 40:
			least = minf(least, _pace())
		if t % 6 == 0:
			_read()
		if t % 40 == 0:
			if _him().distance_to(last) < 0.6:
				@warning_ignore("integer_division")
				var side: StringName = &"move_right" if (t / 200) % 2 == 0 else &"move_left"
				Input.action_press(side)
				for _k in 45:
					await bot.physics_frame
				Input.action_release(side)
			last = _him()
	if not _going:
		Input.action_release(&"move_forward")
	return {"m": (_him() - from).dot(d.normalized()), "least": least}


func _pace() -> float:
	var a := v.player_actor
	return (a.carrier as HorseBody).ground_pace if a.carrier is HorseBody else a.ground_pace


# ------------------------------------------------------------------ what bears on him

## A few steps into the wind, then still: what each condition takes of him, 0..1 of its whole, read off his body.
func _feel(where: String) -> void:
	var a := v.player_actor
	var w := WeatherActs.wind_ms(v)
	var into := -w.normalized() if w.length() > 0.5 else Vector3(sin(a.face_yaw), 0.0, cos(a.face_yaw))
	var since := _now() - TAUGHT_MIN
	var walked := await _walk(into, 12.0, 5.0)
	await _watch(2.5)
	var hb := a.carrier as HorseBody
	var ws := _ws()
	var h: Dictionary = WeatherActs.rules()["hard"]
	var st := v.session.needs.state_of(0)
	var foot := 1.0 - _pace()                                        # standing, no wind is in it
	var gale := maxf(0.0, 1.0 - float(walked["least"]) / maxf(0.1, _pace()))
	var breath := 1.0 - a.vitals.regen_per_s / _regen                # hunger and thirst are put right each dawn
	var cold := minf(breath, 1.0 - float(st["stamina_regen_mult"]))
	var heat := 1.0 - a.heat_wind
	var bolts := WeOpenSky.strike_chance(v.session) / float(WeOpenSky.rules("storm")["chance"])
	var share := {"footing": foot / float(h["footing_full"]), "gale": gale / float(WeOpenSky.rules("gale")["loss"]), "cold": cold / 0.55,
		"heat": heat / float(WeOpenSky.rules("heat")["regen_loss"]), "thunder": bolts}
	var hard: Array[String] = []
	var words: Array[String] = []
	for k: String in share:
		if float(share[k]) >= HARD:
			hard.append(k)
			_felt[k] = int(_felt.get(k, 0)) + 1
		if float(share[k]) >= 0.05:
			words.append("%s %d%%" % [k, roundi(float(share[k]) * 100.0)])
	if hard.size() > 1:
		_piled.append("%s, %s, %s at %.0f C: %s" % [_when(), where, ws.weather_state, ws.ambient_temp_dc / 10.0, ", ".join(words)])
	# ---- was he told
	var rider := "mount" if hb != null else "foot"
	var why := String(WeatherActs.pace_why(v, WeatherActs.MOUNT if hb != null else WeatherActs.FOOT))
	if foot > 0.05 and not _has_read(ValleyRoadTravel.word("ground_%s_%s" % [why, rider]), since):
		_hidden.append("%s: %d%% of his pace gone (%s, %s)" % [_when(), roundi(foot * 100.0), why, rider])
	if cold > 0.2 and not _up.keys().any(func(l: String) -> bool: return l.contains("Chilled")):
		_hidden.append("%s: %d%% of his breath gone with the cold" % [_when(), roundi(cold * 100.0)])
	if heat > 0.05 and not _has_read(ValleyOpenSky.word("heat_felt"), since) and not _has_read(ValleyOpenSky.word("hud_hot"), since):
		_hidden.append("%s: %d%% of his breath gone with the heat" % [_when(), roundi(heat * 100.0)])
	if gale > 0.12 and not _has_read(ValleyOpenSky.word("gale" if hb == null else "gale_ride"), since):
		_hidden.append("%s: %d%% of his pace gone against the wind" % [_when(), roundi(gale * 100.0)])
	if not words.is_empty():
		_tell("I feel it %s: %s." % ["in the saddle" if hb != null else "on foot", ", ".join(words)])


# ------------------------------------------------------------------ a look round

func _look(where: String, day: int, hour: int) -> void:
	await _watch(LOOK_S)
	_mend_plants()
	print("     memory %d MB" % (OS.get_static_memory_usage() / 1048576))
	var ws := _ws()
	var st := _drawn()
	var land := ws.surface_land()
	_kinds[st] = int(_kinds.get(st, 0)) + 1
	_lands[land] = true
	(_by_land.get_or_add("%d %d" % [day, hour], {}) as Dictionary)[land] = st
	if st != WeatherActs.state(v):
		_unlike.append("%s: drawn %s, acting %s" % [_when(), st, WeatherActs.state(v)])
	_foretold(land, st)
	_was = {"land": land, "state": st, "at": _now()}
	var said := _new.filter(func(l: String) -> bool: return not l.begins_with("["))
	_tell("%s, in the %s. %s.%s" % [where, ValleyOpenSky.land_name(ws, land), _sky_word(), " I read: " + " | ".join(said.slice(0, 6)) + "." if not said.is_empty() else ""])
	_new.clear()
	if not _hurts.is_empty():
		_tell("Something has hurt me: %s." % ", ".join(_hurts))
		_hurts.clear()


## A foul weather that came since the last look, in a land he has not left, with him awake: was it told?
func _foretold(land: String, st: String) -> void:
	if _was.is_empty() or String(_was["land"]) != land or String(_was["state"]) == st or not (st in FOUL) or _now() - int(_was["at"]) > 6 * 60:
		return
	var line := _head(String((ValleyOpenSky._row("coming") as Dictionary).get(st, "")))
	var ok := _has_read(line, _now() - 13 * 60) or st == "fog" and _has_read(ValleyOpenSky.word("mist_evening"), _now() - 16 * 60)
	if ok:
		_told += 1
	else:
		_untold.append("%s: %s came over the %s after %s, and nothing told of it" % [_when(), st, land, _was["state"]])


# ------------------------------------------------------------------ over a border

## Places on the country's roads where one land ends and another begins: {path (some 70 m of the road), at, to, a, b}.
func _borders(n: int) -> Array:
	var d := v.world.region.design
	var look := v.world.region.look
	var home := String(v.world.biome_id)
	var out: Array = []
	var pairs := {}
	for id: String in d.road_ids:
		var way := _paced(d.road_splines[id])
		for i in range(9, way.size() - 9):
			var p := way[i - 9]
			var q := way[i + 9]
			var one := look.biome_at(p)
			var two := look.biome_at(q)
			if one == two or one == home or two == home or pairs.has("%s %s" % [one, two]) or pairs.has("%s %s" % [two, one]):
				continue
			if float(look.weights_at(p)[one]) < 0.7 or float(look.weights_at(q)[two]) < 0.7:
				continue
			var path: Array[Vector3] = way.slice(i - 9, i + 10)
			if path.any(func(m: Vector3) -> bool: return v.world.region.water_y(m.x, m.z) > -900.0 or v.world.hamlet_containing(m) >= 0):
				continue
			pairs["%s %s" % [one, two]] = true
			out.append({"path": path, "at": p, "to": q, "a": one, "b": two, "road": id})
			if out.size() >= n:
				return out
	return out


## A road's line as points 4 m apart.
static func _paced(line: PackedVector2Array) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var left := 0.0
	for i in line.size() - 1:
		var leg := line[i].distance_to(line[i + 1])
		while left < leg:
			var p := line[i].lerp(line[i + 1], left / leg)
			out.append(Vector3(p.x, 0.0, p.y))
			left += 4.0
		left -= leg
	return out


func _cross(bd: Dictionary, mounted: bool, save: bool) -> void:
	var ws := _ws()
	if mounted and not await _mount():
		mounted = false
		_tell("I look for my horse and do not find her; I walk.")
	_rides += 1 if mounted else 0
	await _watch(0.5)
	var ahead := ""                        # what the screen said stands over that land, this turn of the weather
	for st: String in ValleyOpenSky._row("ahead"):
		if _has_read(String(ValleyOpenSky._row("ahead")[st]).format([ValleyOpenSky.land_name(ws, String(bd["b"]))]), _now() - posmod(ws.current_tick, 360)):
			ahead = st
	var w := {"m": 0.0}
	_going = true
	for p: Vector3 in bd["path"]:                      # along the road, W held, turning with it
		var d := Vector3(p.x - _him().x, 0.0, p.z - _him().z)
		if d.length() > 1.5:
			w["m"] = float(w["m"]) + float((await _walk(d, d.length() - 1.0, 8.0))["m"])
	_going = false
	Input.action_release(&"move_forward")
	var t0 := Time.get_ticks_msec()
	while ws.surface_land() != String(bd["b"]) and Time.get_ticks_msec() - t0 < 110000:
		await _watch(0.5)
	if float(w["m"]) < 45.0 or ws.surface_land() != String(bd["b"]):
		_seams.append("%s: he did not get over into the %s (%.0f m)" % [_when(), bd["b"], w["m"]])
		return
	var front := String(_front.get(String(bd["a"]), ""))
	if ws.weather_state != front:
		_seams.append("%s: the sky flipped on the seam, %s to %s" % [_when(), front, ws.weather_state])
	_crossed.append("%s>%s" % [bd["a"], bd["b"]])
	await _watch(22.0)                     # its name, what lies ahead, what is coming: three signs, one after another
	_tell("I went over the border %s into the %s, %.0f m with W held; the %s above me came along." % ["in the saddle" if mounted else "on foot",
		ValleyOpenSky.land_name(ws, String(bd["b"])), w["m"], front])
	if save:
		await _save_and_load()
		ws = _ws()
	if _planted("seam"):
		ws.land_turn_tick = 0
	@warning_ignore("integer_division")
	var turn := ws.current_tick / 360
	ValleyOrientation.pass_minutes(v, 45)
	await _watch(1.5)
	v.apply_live_weather_to_scene()
	_mend_plants()
	@warning_ignore("integer_division")
	if ws.current_tick / 360 != turn:
		_tell("The weather's own turn fell into the hour after the border: %s." % _sky_word())
		return                             # nothing to compare
	var own := ws._dried(ws.land_states(String(bd["b"]), ws.current_tick / 360, ws.current_tick / 360)[0])
	_met += 1
	var here := ws.weather_state
	if here != own:
		_seams.append("%s: %s over him, the land's own is %s" % [_when(), here, own])
	if ahead != "" and here != ahead:
		_seams.append("%s: %s was seen over it from outside, and he met %s" % [_when(), ahead, here])
	if own != front and own in FOUL:
		if _has_read(_head(String((ValleyOpenSky._row("coming") as Dictionary).get(own, ""))), _now() - 13 * 60):
			_told += 1
		else:
			_untold.append("%s: the %s of the %s came over him past the border untold" % [_when(), own, bd["b"]])
	_tell("Three quarters of an hour on: %s.%s" % [_sky_word(), " I had seen it from outside: %s." % ahead if ahead != "" else ""])


static func _sorted(a: Array) -> Array:
	a.sort()
	return a


func _state_now() -> Dictionary:
	var ws := _ws()
	return {"land": ws.surface_land(), "sky": ws.weather_state, "drawn": _drawn(), "turn": ws.land_turn_tick, "peek": ws.peek_turns(3).map(func(t: Dictionary) -> String: return t["state"]),
		"grounds": _sorted(ws.land_grounds.keys()), "soak": ws.ground_soak_bps, "snow": ws.ground_snow_bps, "ice": ws.ground_ice_bps, "river": ws.ground_river_bps, "minute": _now()}


func _save_and_load() -> void:
	await LJ.press(bot, v, &"quick_save")
	await _watch(1.0)
	var was := _state_now()
	ValleyOrientation.pass_minutes(v, 600)
	await _watch(1.0)
	_mend_plants()
	var ch := v.session.chronicle.get_instance_id()
	await LJ.press(bot, v, &"quick_load")
	for _i in 2400:
		await bot.process_frame
		if v.session.chronicle != null and v.session.chronicle.get_instance_id() != ch and v._ready_done and not v.world.is_held(v.player_actor):
			break
	await _watch(4.0)
	if _planted("load"):
		_ws().land_turn_tick = 0
		_ws().ground_river_bps = 0
	var now := _state_now()
	var off := {}
	for k: String in was:
		var same := str(was[k]) == str(now[k])
		if k in ["soak", "snow", "ice", "river", "minute"]:
			same = absi(int(was[k]) - int(now[k])) <= (15 if k == "minute" else 120)
		if not same:
			off[k] = [was[k], now[k]]
	bot.call(&"_gate", "WC8", off.is_empty(), "F5 and F9 a moment after a border: land, ground, river, sky and the turn to come", off if not off.is_empty() else now)


# ------------------------------------------------------------------ the river

## A dry stand at the bank of the river north of Belorgard, and the water before it: {at, mid}.
func _bank() -> Dictionary:
	var d := v.world.region.design
	for i in range(d._rx.size() - 2, 2, -1):
		var mid := Vector2(d._rx[i], d._rz[i])
		if mid.y > -330.0 or mid.y < -900.0:
			continue
		var run := Vector2(d._rx[i - 1], d._rz[i - 1]) - mid
		var side := run.normalized().orthogonal()
		for sg: float in [1.0, -1.0]:
			for k in range(4, 40):
				var q := mid + side * (sg * float(k) * 0.5)
				if d.sample_height(q.x, q.y) > d.water_at(mid.x, mid.y) + 0.8:
					if d._query_river_info(q.x, q.y).x < 3.0 and v.world.hamlet_containing(Vector3(q.x, 0.0, q.y)) < 0:
						return {"at": Vector3(q.x, 0.0, q.y), "mid": Vector3(mid.x, 0.0, mid.y)}
					break
	return {}


func _at_river(bk: Dictionary, day: int) -> void:
	if bk.is_empty():
		return
	var since := _now()
	var mid: Vector3 = bk["mid"]
	await _down(bk["at"], mid)
	await _look("At the river", day, 18)
	var up := v.world.query_water_y(mid) - v.world.region.design.water_at(mid.x, mid.z)
	var stands := String(WeatherActs.river_word(up / WeatherActs.river_num("rise_m", 0.45)))
	var word := ""
	for w: String in ["low", "high", "flood"]:
		if _has_read(ValleyRoadTravel.word("river_" + w), since):
			word = w
	if word == "" and not _river.is_empty():
		word = String(_river[-1][2])           # nothing new is said of it: it is as he was told last
	_river.append([day, up, word])
	if word != stands:
		_river_bad.append("day %d: it stands %.2f m up (%s) and the word was \"%s\"" % [day, up, stands, word])
	_tell("The river stands %.2f m over its low mark%s." % [up, ", and as I am told it is " + word if word != "" else ", and nobody says what it is"])


# ------------------------------------------------------------------ people and the board

## Walks up to the nearest traveller and asks what the weather will do. {state ("" = it holds), hours}
func _ask() -> Dictionary:
	var rl := ValleyLife.of(v).provider("roadlife") as RoadLife
	var here := _him()
	var ps := rl.parties_near(v, here, 2500.0).filter(func(p: Dictionary) -> bool: return not bool(p["chronicle"]) and v.world.hamlet_containing(p["pos"]) < 0)
	ps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return here.distance_to(a["pos"]) < here.distance_to(b["pos"]))
	if ps.is_empty():
		_tell("Nobody on the road.")
		return {}
	await _down((ps[0]["pos"] as Vector3) + Vector3(2.0, 0.0, 0.0), ps[0]["pos"])
	rl.open_card(v, ps[0])
	await _watch(0.3)
	var pressed := LJ.press_card(v, "sky")
	await _watch(0.5)
	var text := String(rl.last_outcome.get("text", ""))
	LJ.press_card(v, "leave")
	await _watch(0.5)
	if not pressed or text == "":
		_false.append("%s: a traveller had no answer" % _when())
		return {}
	_tell("I ask %s on the road what the weather will do: %s" % [String(ps[0].get("name", "a traveller")), text])
	var doc := WeWeatherLife.doc()
	for st: String in doc["answers"]:
		for l: String in doc["answers"][st]:
			if text.contains(_head(l)) and text.contains(l.get_slice("}", l.get_slice_count("}") - 1).strip_edges()):
				var names: Array = doc["hours"]["names"]
				var n := 1
				for i in names.size():
					if text.contains(" in %s hours" % names[i]):
						n = i
				return {"state": st, "hours": n, "at": _now(), "had": WeatherActs.state(v)}
	return {"state": "", "hours": 12, "at": _now(), "had": WeatherActs.state(v)}


## He waits by the road for what he was told of: did it come, and not before?
func _came(told: Dictionary) -> void:
	if told.is_empty():
		return
	_asked += 1
	var n := int(told["hours"])
	var wait := mini(n * 60 + 40, 200)       # he does not wait half a day for it
	ValleyOrientation.pass_minutes(v, wait)
	await _watch(1.0)
	v.apply_live_weather_to_scene()
	var want := String(told["state"]) if String(told["state"]) != "" and n * 60 + 40 <= 200 else String(told["had"])
	if _planted("liar"):
		want = "clear" if want != "clear" else "storm"
	if WeatherActs.state(v) != want and not (n == 3 and WeatherActs.state(v) == String(told["state"])):
		_false.append("%s: told of \"%s\" in %d hours under %s, and %d minutes on it is %s" % [_when(), told["state"], n, told["had"], wait, WeatherActs.state(v)])


func _town(day: int) -> void:
	await _afoot()
	var vm := ValleyMounts.of(v)
	if vm.owns_horse(0) and not vm.is_gone(0, "bramble"):
		vm.stall_again(0, "bramble")           # nobody leaves her out at night twice
	await _down(v.world.player_spawn, v.world.player_spawn + Vector3(0.0, 0.0, 5.0))
	if day in [2, 5]:
		v.action_open_notice_board()
		await _watch(1.0)
		_tell("The board in Belorgard: %s." % " | ".join(_new.slice(0, 12)))
		v.action_close_notice_board()
		_new.clear()
		await _watch(0.5)
	await _look("Belorgard", day, 21)
	_tell("%d people out of doors." % int(bot.call(&"_out_now")))


# ------------------------------------------------------------------ the week

func _plant_words() -> void:
	if _planted("pile"):
		(WeatherActs.rules()["hard"] as Dictionary)["from"] = 9.0      # nothing leads: he bears every one of them whole
	if _planted("mute"):
		var c: Dictionary = WeWeatherLife.doc()["country"]
		c["coming"] = {}
		c["mist_evening"] = ""
		for k: String in ["ground_mud_foot", "ground_mud_mount", "ground_snow_foot", "ground_snow_mount"]:
			(ValleyRoadTravel.live_cfg()["words"] as Dictionary)[k] = ""
	if _planted("mild"):
		v.set_live_weather("clear")


func live(days: int) -> void:
	(v.session.game_session.config_overrides as Dictionary)["travel.encounter_rate"] = 0.0
	_regen = v.player_actor.vitals.regen_per_s
	Engine.time_scale = HASTE
	@warning_ignore("integer_division")
	_day0 = _now() / 1440
	_plant_words()
	var bds := _borders(2)
	var bk := _bank()
	for b: Dictionary in bds:
		print("     border %s > %s on %s at %s" % [b["a"], b["b"], b["road"], b["at"]])
	bot.call(&"_gate", "WC0", v.world.region != null and bds.size() == 2 and not bk.is_empty(), "the open country, two borders and a river bank", bds.size())
	if bds.size() < 2:
		return
	for day in range(1, days + 1):
		var full: Dictionary = v.session.livelihoods.needs_disease.ensure_slot(0)
		for k: String in ["hunger", "thirst", "fatigue"]:
			full[k] = 0.0                      # he has eaten, drunk and slept
		var bd: Dictionary = bds[day % 2]
		if day % 4 >= 2:                       # and back over it the other way
			var back: Array[Vector3] = (bd["path"] as Array[Vector3]).duplicate()
			back.reverse()
			bd = {"path": back, "at": bd["to"], "to": bd["at"], "a": bd["b"], "b": bd["a"]}
		var mounted := day % 2 == 0
		await _to(6 * 60 + 25)
		await _down(bd["at"], bd["to"])
		await _look("On the open land", day, 6)
		await _feel("dawn")
		await _to(9 * 60 + 5)
		await _look("The same place", day, 9)
		await _feel("morning")
		_was = {}
		await _came(await _ask())
		await _to(13 * 60 + 5)
		await _down(bd["at"], bd["to"])
		await _look("Before the border", day, 13)
		await _cross(bd, mounted, day == mini(4, days))
		_was = {}
		await _look("Over the border", day, 14)
		await _feel("past the border")
		await _to(15 * 60 + 40)
		await _look("The same land", day, 15)
		await _feel("afternoon")
		await _afoot()
		await _to(18 * 60 + 25)
		_was = {}
		await _at_river(bk, day)
		await _feel("at the river")
		await _to(21 * 60 + 10)
		_was = {}
		await _town(day)
	_judge()


func _judge() -> void:
	Engine.time_scale = 1.0
	var foul := 0
	for st: String in _kinds:
		foul += int(_kinds[st]) if st in FOUL else 0
	var unlike := 0
	for k: String in _by_land:
		unlike += 1 if (_by_land[k] as Dictionary).size() > 1 else 0
	bot.call(&"_gate", "WC1", _kinds.size() >= 3 and foul >= 5 and _lands.size() >= 2 and _crossed.size() >= 2 and _rides >= 1, "a stormy week in several lands, over borders on his own feet and hers", [_kinds, _lands.keys(), _crossed, _rides])
	bot.call(&"_gate", "WC2", _unlike.is_empty() and _named >= 2, "the sky drawn, the word said of it and the weather that acts are one", [_named, _unlike])
	bot.call(&"_gate", "WC3", _piled.is_empty() and _felt.size() >= 2, "one hard thing at a time on his body, and he felt more than one kind in the week", [_felt, _piled])
	bot.call(&"_gate", "WC4", _hidden.is_empty(), "nothing took his pace or his breath unsaid", _hidden)
	bot.call(&"_gate", "WC5", _untold.is_empty() and _told >= 2, "foul weather was told before it came", [_told, _untold])
	bot.call(&"_gate", "WC6", _seams.is_empty() and _met >= 2, "past a border the front holds, then the land's own weather is there, as seen from outside", [_met, _seams])
	var lo := INF
	var hi := -INF
	for r: Array in _river:
		lo = minf(lo, float(r[1]))
		hi = maxf(hi, float(r[1]))
	bot.call(&"_gate", "WC7", _river_bad.is_empty() and hi - lo > 0.05, "the river's word is the water that stands there, and it moved with the week's rain", [_river, _river_bad])
	bot.call(&"_gate", "WC9", _false.is_empty() and _asked >= 3, "what travellers said of the weather came true", [_asked, _false])
