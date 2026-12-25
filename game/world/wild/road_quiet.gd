class_name RoadQuiet
extends RefCounted
## Lane Y (SPEC_LEDGER G137, the third count in docs/cloud/y/COUNTRY.md): the road's everyday life offers itself to the interact
## key now and then, not at every step. ValleyLife asks `filter` for what may show; data/surfacing/road_quiet.json holds the numbers.
##   mean    one offer, then between_s seconds of play without another, counted from when its words went; and none for after_any_s
##           once anybody's words were up (a townsman's, a toll's, an encounter's), nor with a town or a place
##           by the road less than ahead_m ahead: what comes next is that;
##   loop    he walks on: quiet. He stops by somebody: that is a wish, and everyone he stands by may speak;
##   bounds  an offer that is up stays until he leaves it; nothing outside the everyday (`everyday` names providers; a candidate
##           may call itself so: `everyday`) is ever held back. Those named in `passing` (the road posts) are not held back
##           either, but reading one is no deed: the wait for something worth acting on runs on.
## The encounters ask it too (WildEncounters): nobody is set on the road while other words have only just gone.
## One a valley and local slot; nothing to save: after a load the first offer comes at once.

const REL := "surfacing/road_quiet.json"
const REST_M := 0.002
const REST_FRAMES := 2
const LEAP_M := 3.0                   # farther than this in one tick is a trip, not a walk

static var planted_open := false      # tests only: every offer at every step, as it was

var rules: Dictionary = {}
var speed := 0.0
var _still := 0.0
var _rest := 0                        # frames in a row without a step
var _now := 0.0
var _last := -INF
var _deed := 0.0
var offered: Array = []               # the offers the last filter let through that are no deed (everyday, `passing`)
var _any := -INF                      # when words of any kind were last up
var _ahead_m := PackedFloat32Array()   # how far each town and each place with words by the road is, and whether it comes closer
var _nearing: Array[bool] = []
var _also: Array = []                 # everyday offers of the valley's own, for the next filter only
var _up := ""                         # the everyday offer that has the word while he walks
var _at := Vector3.INF


func _init(p_rules: Dictionary = {}) -> void:
	var zzt := Time.get_ticks_usec()
	if p_rules.is_empty():
		var d: Variant = DataRoot.load_json(REL)
		p_rules = d if d is Dictionary else {}
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _init:42")
	rules = p_rules


## Once a frame: where he is.
func tick(at: Vector3, dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_now += dt
	zzt = LoadTrace.zz(zzt, "road_quiet.gd tick:48")
	if dt <= 0.0:
		return
	zzt = LoadTrace.zz(zzt, "road_quiet.gd tick:50")
	if _at.is_finite():
		var m := Vector2(at.x - _at.x, at.z - _at.z).length()
		speed = lerpf(speed, 0.0 if m > LEAP_M else m / dt, clampf(dt * 12.0, 0.0, 1.0))
		_rest = _rest + 1 if m < maxf(REST_M, float(rules.get("still_mps", 0.6)) * dt) else 0      # slower than any gait: he is stopping
		if m > LEAP_M or _rest >= REST_FRAMES:                  # not a step in two frames: he has stopped, whatever the average says
			speed = 0.0
	zzt = LoadTrace.zz(zzt, "road_quiet.gd tick:56")
	_at = at
	zzt = LoadTrace.zz(zzt, "road_quiet.gd tick:57")
	_still = _still + dt if speed < float(rules.get("still_mps", 0.6)) else 0.0


## Words are up, whoever's they are; `passing`: a passer-by's or a beast's, which are no deed.
func heard(passing := false) -> void:
	var zzt := Time.get_ticks_usec()
	_any = _now
	zzt = LoadTrace.zz(zzt, "road_quiet.gd heard:63")
	if not passing:
		_deed = _now


## Seconds of play since anything but everyday life had words (counted from the start of the journey, or a load).
func since_deed() -> float:
	var zzt := Time.get_ticks_usec()
	return _now - _deed


## Seconds of play since words were last up (0 while they are).
func since_words() -> float:
	var zzt := Time.get_ticks_usec()
	return _now - _any


## How far off each town's edge is and each place whose words reach the road (0 inside), always in one order; told once a frame.
func ahead(ms: PackedFloat32Array) -> void:
	var zzt := Time.get_ticks_usec()
	if ms.size() != _ahead_m.size():
		_ahead_m = ms
		_nearing.resize(ms.size())
		_nearing.fill(false)
		return
	zzt = LoadTrace.zz(zzt, "road_quiet.gd ahead:84")
	for i in ms.size():
		if absf(ms[i] - _ahead_m[i]) > 0.05:
			_nearing[i] = ms[i] < _ahead_m[i]
			_ahead_m[i] = ms[i]


## A town or such a place less than `m` ahead of him, and nearing: not only the nearest one, which may lie behind him.
func near_ahead(m: float) -> bool:
	var zzt := Time.get_ticks_usec()
	for i in _ahead_m.size():
		if _nearing[i] and _ahead_m[i] > 0.0 and _ahead_m[i] < m:
			return true
	zzt = LoadTrace.zz(zzt, "road_quiet.gd near_ahead:95")
	return false


## An everyday offer from outside ValleyLife (the caravan on its way): it is weighed with the rest at the next filter.
func also(c: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	c["everyday"] = true
	zzt = LoadTrace.zz(zzt, "road_quiet.gd also:101")
	_also.append(c)


func standing() -> bool:
	var zzt := Time.get_ticks_usec()
	return _rest >= REST_FRAMES or (speed < float(rules.get("still_mps", 0.6)) and _still >= float(rules.get("still_s", 0.25)))


## The candidates that may show their words now (ValleyLife's: provider, id, pos).
func filter(cands: Array, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out := _filter(cands, pos)
	zzt = LoadTrace.zz(zzt, "road_quiet.gd filter:111")
	var no_deed: Array = (rules.get("everyday", []) as Array) + (rules.get("passing", []) as Array)
	zzt = LoadTrace.zz(zzt, "road_quiet.gd filter:112")
	offered = out.filter(func(c: Dictionary) -> bool: return String(c.get("provider", "")) in no_deed)
	zzt = LoadTrace.zz(zzt, "road_quiet.gd filter:113")
	return out


func _everyday(c: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	return bool(c.get("everyday", false)) or String(c.get("provider", "")) in (rules.get("everyday", []) as Array)


func _filter(cands: Array, pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var everyday: Array = rules.get("everyday", [])
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:122")
	if not _also.is_empty():
		cands = cands + _also
		_also = []
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:125")
	if planted_open or everyday.is_empty():
		return cands
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:127")
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:128")
	var held: Array = []
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:129")
	for c: Dictionary in cands:
		(held if _everyday(c) else out).append(c)
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:131")
	if held.is_empty():
		_up = ""
		return out
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:134")
	if standing():
		_last = _now
		out.append_array(held)
		return out
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:138")
	var one: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:139")
	for c: Dictionary in held:
		if _key(c) == _up:
			one = c
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:142")
	if one.is_empty():
		_up = ""
		if _now - _last < float(rules.get("between_s", 150.0)) or since_words() < float(rules.get("after_any_s", 0.0)) \
				or near_ahead(float(rules.get("ahead_m", 0.0))):
			return out
		var best := INF
		for c: Dictionary in held:
			var q: Vector3 = c["pos"]
			var d := Vector2(q.x - pos.x, q.z - pos.z).length()
			if d < best:
				best = d
				one = c
		_up = _key(one)
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:155")
	_last = _now
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:156")
	out.append(one)
	zzt = LoadTrace.zz(zzt, "road_quiet.gd _filter:157")
	return out


static func _key(c: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return "%s|%s" % [String(c.get("provider", "")), str(c.get("id", ""))]
