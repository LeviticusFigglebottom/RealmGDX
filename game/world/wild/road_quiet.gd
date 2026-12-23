class_name RoadQuiet
extends RefCounted
## Lane Y (SPEC_LEDGER G137, the third count in docs/cloud/y/COUNTRY.md): the road's everyday life offers itself to the interact
## key now and then, not at every step. ValleyLife asks `filter` for what may show; data/surfacing/road_quiet.json holds the numbers.
##   mean    one offer, then between_s seconds of play without another, counted from when its words went;
##   loop    he walks on: quiet. He stops by somebody: that is a wish, and everyone he stands by may speak;
##   bounds  an offer that is up stays until he leaves it; nothing outside `everyday` is ever held back.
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
var _up := ""                         # the everyday offer that has the word while he walks
var _at := Vector3.INF


func _init(p_rules: Dictionary = {}) -> void:
	if p_rules.is_empty():
		var d: Variant = DataRoot.load_json(REL)
		p_rules = d if d is Dictionary else {}
	rules = p_rules


## Once a frame: where he is.
func tick(at: Vector3, dt: float) -> void:
	_now += dt
	if dt <= 0.0:
		return
	if _at.is_finite():
		var m := Vector2(at.x - _at.x, at.z - _at.z).length()
		speed = lerpf(speed, 0.0 if m > LEAP_M else m / dt, clampf(dt * 12.0, 0.0, 1.0))
		_rest = _rest + 1 if m < REST_M else 0
		if m > LEAP_M or _rest >= REST_FRAMES:                  # not a step in two frames: he has stopped, whatever the average says
			speed = 0.0
	_at = at
	_still = _still + dt if speed < float(rules.get("still_mps", 0.6)) else 0.0


func standing() -> bool:
	return _rest >= REST_FRAMES or (speed < float(rules.get("still_mps", 0.6)) and _still >= float(rules.get("still_s", 0.25)))


## The candidates that may show their words now (ValleyLife's: provider, id, pos).
func filter(cands: Array, pos: Vector3) -> Array:
	var everyday: Array = rules.get("everyday", [])
	if planted_open or everyday.is_empty():
		return cands
	var out: Array = []
	var held: Array = []
	for c: Dictionary in cands:
		(held if String(c.get("provider", "")) in everyday else out).append(c)
	if held.is_empty():
		_up = ""
		return out
	if standing():
		_last = _now
		out.append_array(held)
		return out
	var one: Dictionary = {}
	for c: Dictionary in held:
		if _key(c) == _up:
			one = c
	if one.is_empty():
		_up = ""
		if _now - _last < float(rules.get("between_s", 150.0)):
			return out
		var best := INF
		for c: Dictionary in held:
			var q: Vector3 = c["pos"]
			var d := Vector2(q.x - pos.x, q.z - pos.z).length()
			if d < best:
				best = d
				one = c
		_up = _key(one)
	_last = _now
	out.append(one)
	return out


static func _key(c: Dictionary) -> String:
	return "%s|%s" % [String(c.get("provider", "")), str(c.get("id", ""))]
