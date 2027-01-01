class_name ValleyFront
extends RefCounted
## Cloud WE: weather one can read from afar (docs/cloud/we/afar.md); a ValleyLife provider. WeFront says what is on its way, from where and
## when; this one lets it come over the land to where he is and puts it before his eyes (WeFrontAir):
##   A FRONT   harder weather than there is now stands on the horizon some minutes before its hour, on the side its wind blows from, and is
##             over him in the hour the sim takes it: from then on it is the weather he stands in (the sky's light goes over by degrees)
##   GONE BY   when it gives way, its rear edge draws off down the wind
##   THE LANDS up to two lands about him that have a weather of their own show it, as wide as the land lies before him. When he walks into
##             one, that same body of cloud is the front that comes on: what he saw is what he gets
##   A WORD    once for each front, from which side it comes and how soon
##   THE HOUR  a turn of the weather is taken in its own hour; the scene looked at the sky every three
## Nothing here is saved: all of it follows from the sim and the clock.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const NAME := "front"
const LOOK_S := 1.0                      # so often the sim is asked
const RING_S := 0.12                     # so often one look round the ring of lands is taken
const LEAP_MIN := 20.0                   # the clock leapt (a night slept, a load): what is on its way stands where it would by now
const GLIDE_MS := 45.0                   # a land's weather is put right by no more than this a second
const TURN_FADE_S := 12.0
const DIM_IN_WEATHER := 0.35             # the lands' weather through rain or snow of his own

var front := {}                          # WeFront.coming, the one that is drawn
var m := 0.0                             # how far off its face is
var gone := {}                           # WeFront.leaving
var gone_m := 0.0
var lands: Array[Dictionary] = []        # the banks over the lands about: a WeFront.lands_about row and "face"
var said: Array[String] = []             # what he was told (tests)
var planted := ""                        # tests: "still" = it never comes nearer; "side" = it comes from the wrong side; "late" = turns are taken when the scene looks

var _airs := {}                          # "front", "gone", land id -> WeFrontAir
var _look := LOOK_S
var _ring := 0.0
var _ring_at := 0
var _hits: Array = []
var _over := {}                          # land -> what is seen over it, for this hour
var _over_hour := -1
var _was_min := NAN
var _was_at := Vector3.INF
var _told_at := -1
var _live := false


static func of(host: Object) -> ValleyFront:
	var vl := ValleyLife.of(host as Node) if host is Node and is_instance_valid(host) else null
	return vl.provider(NAME) as ValleyFront if vl != null else null


## The valley's minute with its fraction, absolute.
static func minute_f(lv: Node) -> float:
	var whole := float(ValleyOrientation.visible_minute(lv))
	var rig: Variant = lv.get(&"atmosphere_rig")
	return whole + fposmod((rig as AtmosphereRig).get_hour() * 60.0, 1.0) if rig is AtmosphereRig and is_instance_valid(rig) else whole


## Seconds of play in a minute of the valley.
static func minute_s(lv: Node) -> float:
	var rig: Variant = lv.get(&"atmosphere_rig")
	return ((rig as AtmosphereRig).day_length_min if rig is AtmosphereRig and is_instance_valid(rig) else AtmosphereRig.DEFAULT_DAY_LENGTH_MIN) * 60.0 / 1440.0


## So many seconds the sky's light takes to go over to the weather that has just come (0: at once). Only where he has lived through the turn:
## after a load, a night slept or a weather set by hand the sky is simply that of the hour.
static func turn_fade_s(lv: Node) -> float:
	var f := of(lv)
	var s := lv.get(&"session") as ValleySession
	if f == null or not f._live or s == null or s.weather_override_state != "" or is_nan(f._was_min) or absf(minute_f(lv) - f._was_min) > LEAP_MIN:
		return 0.0
	return TURN_FADE_S


func on_loaded(_lv: Node) -> void:
	_forget()
	_told_at = -1


func _forget() -> void:
	front = {}
	gone = {}
	lands.clear()
	_hits.clear()
	_over.clear()
	_over_hour = -1
	_was_min = NAN
	_was_at = Vector3.INF
	_look = LOOK_S
	_live = false
	for k: String in _airs:
		if is_instance_valid(_airs[k]):
			(_airs[k] as WeFrontAir).clear()


func on_valley_tick(lv: Node, dt: float) -> void:
	var a := lv.get(&"player_actor") as Node3D
	var s := lv.get(&"session") as ValleySession
	if a == null or not is_instance_valid(a) or not a.is_inside_tree() or s == null or s.weather_sim == null or bool(lv.get(&"_in_dungeon")):
		if _live:
			_forget()
		return
	var now := minute_f(lv)
	var run := now - _was_min
	var leapt := is_nan(run) or run < -2.0 or run > LEAP_MIN      # (the sky is set back a breath when it takes a tick: that is none)
	if leapt:
		_look = LOOK_S
		gone = {}
	var pos := a.global_position
	var set_down := _was_at.is_finite() and pos.distance_to(_was_at) > 40.0      # a waystone: the lands about are others
	if set_down:
		lands.clear()
		_hits.clear()
	var moved := Vector3.ZERO if leapt or set_down or not _was_at.is_finite() else pos - _was_at
	_was_min = now if leapt else maxf(now, _was_min)
	_was_at = pos
	_live = true
	_look += dt
	if _look >= LOOK_S:
		_look = 0.0
		_take_turns(lv, s)
		_read(lv, s, pos, now, leapt)
	var play := 0.0 if leapt else maxf(run, 0.0) * minute_s(lv)
	_move_front(lv, now, moved, play)
	_move_gone(moved, play)
	_look_about(lv, s, pos, dt)
	_show(lv, s, pos, dt)


# ------------------------------------------------------------------ what is on its way

## A turn of the weather whose hour is here is taken now, not when the scene next looks at the sky.
func _take_turns(lv: Node, s: ValleySession) -> void:
	var ws := s.weather_sim
	if planted == "late" or s.weather_override_state != "" or ws._manual_override_active or not ws.systems_weather_enabled or not lv.has_method(&"apply_live_weather_to_scene"):
		return
	var turns := ws.peek_turns(1)
	if not turns.is_empty() and s._current_chronicle_tick() >= ws.current_tick + int(turns[0]["in_ticks"]):
		lv.call(&"apply_live_weather_to_scene")


func _read(lv: Node, s: ValleySession, pos: Vector3, now: float, leapt: bool) -> void:
	var c := WeFront.coming(s) if s.weather_override_state == "" else {}
	if not c.is_empty() and planted == "side":
		c["from"] = -(c["from"] as Vector3)
	if c.is_empty() or front.is_empty() or int(front["at"]) != int(c["at"]) or String(front["state"]) != String(c["state"]):
		if not front.is_empty():
			front = {}                              # it is here, or a border has changed what comes
		if not c.is_empty():
			_begin(lv, s, c, pos, now)
	elif leapt:
		m = WeFront.far_m(front, (float(front["at"]) - now) * minute_s(lv))
	var l := WeFront.leaving(s) if s.weather_override_state == "" else {}
	if l.is_empty():
		gone = {}
	elif gone.is_empty() or int(gone["at"]) != int(l["at"]):
		gone = l
		gone_m = WeFront.far_m(l, (now - float(l["at"])) * minute_s(lv))
	if not front.is_empty() and m <= float(WeFront.rules().get("told_m", 1700.0)) and _told_at != int(front["at"]):
		_tell(lv, s, now)


## A new front: as far off as its time and its pace have it. The weather of a land he has just come into is the bank he saw over it.
func _begin(lv: Node, s: ValleySession, c: Dictionary, pos: Vector3, now: float) -> void:
	front = c
	m = WeFront.far_m(c, (float(c["at"]) - now) * minute_s(lv))
	var land := s.weather_sim.surface_land()
	for b: Dictionary in lands:
		if bool(c["land"]) and String(b["land"]) == land and String(b["state"]) == String(c["state"]) and _airs.has("land:" + land):
			var to := (b["face"] as Vector3) - pos
			to.y = 0.0
			m = to.length()
			front["from"] = to.normalized() if m > 1.0 else c["from"]
			front["wide"] = float(b["wide"])
			var old := _airs.get("front") as WeFrontAir
			_airs["front"] = _airs["land:" + land]
			_airs.erase("land:" + land)
			if old != null and is_instance_valid(old):
				old.queue_free()
			lands.erase(b)
			return


func _move_front(lv: Node, now: float, moved: Vector3, play: float) -> void:
	if front.is_empty() or play <= 0.0:
		return
	if planted == "still":
		return
	var left := (float(front["at"]) - now) * minute_s(lv)
	m = WeFront.step(m, left, moved.dot(front["from"] as Vector3) / play, play)
	if front.has("wide"):
		front["wide"] = move_toward(float(front["wide"]), _wide(), play * 60.0)


func _move_gone(moved: Vector3, play: float) -> void:
	if not gone.is_empty():
		gone_m = maxf(0.0, gone_m + float(gone["pace"]) * play - moved.dot(gone["from"] as Vector3))


static func _wide() -> float:
	return float((WeFront.rules().get("wide_m", [550.0, 1500.0]) as Array)[1])


static func way_word(d: Vector3) -> String:
	var ways := ["east", "south_east", "south", "south_west", "west", "north_west", "north", "north_east"]
	return ScreenWords.w("arrival.way." + String(ways[posmod(roundi(Vector2(d.x, d.z).angle() / (PI / 4.0)), 8)]))


## From which side it comes and how soon, once, when nobody else speaks. The land's own that he walked into he has been told of.
func _tell(lv: Node, s: ValleySession, now: float) -> void:
	if bool(front["land"]):
		_told_at = int(front["at"])
		return
	var sky := ValleyOpenSky.of(lv)
	var rows: Dictionary = ValleyOpenSky._row("front_night" if WeatherActs.dark01(fposmod(now, 1440.0)) > 0.6 else "front")
	var a := lv.get(&"player_actor") as RigActor
	if sky == null or rows.is_empty() or a == null or ValleyWeRoads.of(lv)._roofed(a) or WeFront.rank(s.weather_sim.weather_state) >= 2:
		return
	var st := String(front["state"])
	var ws := s.weather_sim
	if st == "rain" and float(ws.warmth_ahead_dc(maxi(0, int(front["at"]) - ws.current_tick), st)) < float(WeatherActs.rules().get("sleet_c", 3.0)) * 10.0:
		st = "sleet"                             # half ice: it has a name of its own
	var text := String(rows.get(st, "")).format([way_word(front["from"] as Vector3)])
	if sky._sign(lv, "front:" + st, int(front["at"]), text):
		_told_at = int(front["at"])
		said.append(text)


# ------------------------------------------------------------------ the lands about

func _look_about(lv: Node, s: ValleySession, pos: Vector3, dt: float) -> void:
	var design := ValleyOpenSky._design(lv)
	if design == null:
		return
	_ring += dt
	if _ring < RING_S:
		return
	_ring = 0.0
	var ws := s.weather_sim
	@warning_ignore("integer_division")
	var hour := ws.current_tick / 60 * 16 + WeatherClimateSim.WEATHER_STATES.find(ws.weather_state)
	if _over_hour != hour:
		_over_hour = hour
		_over.clear()
	var n := int(WeFront.rules().get("look_ways", 24))
	if _hits.size() != n:
		_hits.resize(n)
		_hits.fill({})
		_ring_at = 0
	var here := design.biome_at(pos.x, pos.z)
	_hits[_ring_at] = WeFront.look_out(Callable(design, &"biome_at"), _seen_over.bind(ws), pos, here, TAU * float(_ring_at) / float(n))
	_ring_at += 1
	if _ring_at < n:
		return
	_ring_at = 0
	var keep: Array[Dictionary] = []
	for b: Dictionary in lands:                          # the land he has come into, until its weather is on its way to him
		if String(b["land"]) == here and (ws.surface_land() != here or ws.land_turn_tick > 0) and _seen_over(here, ws) == String(b["state"]):
			keep.append(b)
	for row: Dictionary in WeFront.banks_of(_hits, pos, 3):
		if keep.size() >= 2:
			break
		if String(row["land"]) == here or String(row["land"]) == ws.surface_land():
			continue                                         # looked at before he came into it: its weather is the front now
		var at: Vector3 = row["at"]
		at.y = design.sample_height(at.x, at.z)
		row["to"] = at
		row["face"] = at
		for b: Dictionary in lands:
			if String(b["land"]) == String(row["land"]) and String(b["state"]) == String(row["state"]):
				row["face"] = b["face"]                      # it is there already: it is put right by degrees
				row["wide_now"] = b.get("wide_now", b["wide"])
		keep.append(row)
	lands = keep


func _seen_over(land: String, ws: WeatherClimateSim) -> String:
	if not _over.has(land):
		_over[land] = WeOpenSky.seen_over(ws, land)
	return String(_over[land])


# ------------------------------------------------------------------ drawn

func _air_of(lv: Node, key: String) -> WeFrontAir:
	var a := _airs.get(key) as WeFrontAir if is_instance_valid(_airs.get(key)) else null
	if a == null:
		a = WeFrontAir.new()
		a.name = "WeFrontAir"
		lv.add_child(a)
		_airs[key] = a
	return a


func _show(lv: Node, s: ValleySession, pos: Vector3, dt: float) -> void:
	var far := float(WeFront.rules().get("seen_m", 2200.0))
	var deep := float(WeFront.rules().get("deep_m", 900.0))
	var dry := 1.0 if s.weather_sim.climate_band == "arid_desert" else 0.0
	for k: String in _airs:
		if is_instance_valid(_airs[k]):
			(_airs[k] as WeFrontAir).wanted = false
	if not front.is_empty() and m < far:
		var air := _air_of(lv, "front")
		air.wanted = true
		air.far = m
		air.put(String(front["state"]), pos + (front["from"] as Vector3) * m, front["from"], float(front.get("wide", _wide())), deep, dry, smoothstep(far, far * 0.8, m), 1.0)
	if not gone.is_empty() and gone_m < far:
		var air2 := _air_of(lv, "gone")
		air2.wanted = true
		air2.far = gone_m
		air2.put(String(gone["state"]), pos + (gone["from"] as Vector3) * gone_m, gone["from"], _wide(), deep, dry, smoothstep(far, far * 0.6, gone_m))
	var through := DIM_IN_WEATHER if WeFront.rank(s.weather_sim.weather_state) >= 2 else 1.0
	for b: Dictionary in lands:
		if b.has("to"):
			b["face"] = (b["face"] as Vector3).move_toward(b["to"], GLIDE_MS * dt)
		b["wide_now"] = move_toward(float(b.get("wide_now", b["wide"])), float(b["wide"]), GLIDE_MS * dt)
		var to := (b["face"] as Vector3) - pos
		to.y = 0.0
		if to.length() < 20.0:
			continue
		var air3 := _air_of(lv, "land:" + String(b["land"]))
		air3.wanted = true
		air3.far = to.length()
		air3.put(String(b["state"]), b["face"], to.normalized(), float(b["wide_now"]), deep * 0.7, 1.0 if _arid(s, String(b["land"])) else 0.0, through)
	for k: String in _airs.keys():
		var a := _airs[k] as WeFrontAir if is_instance_valid(_airs[k]) else null
		if a == null:
			_airs.erase(k)
			continue
		if a.state != "" and not a.wanted:                        # it goes as it stood
			a.put(a.state, a.base, a.into, a.wide, a.deep, a.dry, a.solid, a.pale)
		if not a.fade(dt) and k.begins_with("land:"):
			a.queue_free()
			_airs.erase(k)


static func _arid(s: ValleySession, land: String) -> bool:
	return String(s.weather_sim.get_biome_meta(land).get("climate_band", "")) == "arid_desert"


## What is drawn now: [[key, state, m, shown]] (tests, films).
func drawn() -> Array:
	var out: Array = []
	for k: String in _airs:
		if is_instance_valid(_airs[k]) and (_airs[k] as WeFrontAir).shown > 0.0:
			out.append([k, (_airs[k] as WeFrontAir).state, snappedf((_airs[k] as WeFrontAir).far, 0.1), snappedf((_airs[k] as WeFrontAir).shown, 0.01)])
	return out
