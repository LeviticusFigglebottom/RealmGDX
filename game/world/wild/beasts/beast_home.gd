class_name BeastHome
extends Node3D
## The living part of a beasts' place where it stands in the world: who is there by the hour (BeastLife) as drawn bodies, and
## the still water of its hollows. It hangs under the body (PoiBodyStand), asks it the hour, and rests while nobody is near.

const NEAR_M := 120.0
const CALM := ["crow", "wild_kite", "wild_lizard", "giant_termite"]      # drawn here always; the others give way to live ones

var kind := ""
var made: Dictionary = {}
var off := Vector3.ZERO
var hour := -1.0                          # set by hand (studio, tests): the clock then stands
var season := "summer"
var hour_s := 75.0
var gone := {}                           # index -> true: a live one stands in for it (BeastLairs)
var scared := -1.0                       # seconds since the young (all of them when `all_run`) took to their heels; -1: nobody has
var all_run := false
var _stand: Node = null
var _si: StandIns = null
var _recs: Array[Dictionary] = []
var _h := -1.0
var _seen_h := -1.0
var _since := 0.0
var _t := 0.0


func _ready() -> void:
	var zzt := Time.get_ticks_usec()
	_stand = get_parent()
	zzt = LoadTrace.zz(zzt, "beast_home.gd _ready:29")
	while _stand != null and not (_stand is PoiBodyStand):
		_stand = _stand.get_parent()
	zzt = LoadTrace.zz(zzt, "beast_home.gd _ready:31")
	_water()
	zzt = LoadTrace.zz(zzt, "beast_home.gd _ready:32")
	_people.call_deferred()


func _people() -> void:
	var zzt := Time.get_ticks_usec()
	if not is_inside_tree():
		return
	zzt = LoadTrace.zz(zzt, "beast_home.gd _people:38")
	_si = StandIns.make(self, "Beasts")
	zzt = LoadTrace.zz(zzt, "beast_home.gd _people:39")
	for b: Dictionary in made["beasts"]:
		var sp := String(b["species"])
		var k := float(b["scale"])
		if String(b["role"]) == "young" and CreatureLibrary.has(sp + "_young"):      # a calf of its own build, not a small cow
			sp += "_young"
			k = 1.0
		_recs.append(_si.beast(sp, global_transform * ((b["at"] as Vector3) + off), global_rotation.y + float(b["yaw"]), String(b["clip"]), 0, k))
	zzt = LoadTrace.zz(zzt, "beast_home.gd _people:46")
	_place()


func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_t += dt
	zzt = LoadTrace.zz(zzt, "beast_home.gd _process:51")
	if scared >= 0.0:
		scared += dt
	zzt = LoadTrace.zz(zzt, "beast_home.gd _process:53")
	var cam := get_viewport().get_camera_3d()
	zzt = LoadTrace.zz(zzt, "beast_home.gd _process:54")
	if _recs.is_empty() or cam == null or cam.global_position.distance_to(global_position) > NEAR_M:
		return
	zzt = LoadTrace.zz(zzt, "beast_home.gd _process:56")
	_clock(dt)
	zzt = LoadTrace.zz(zzt, "beast_home.gd _process:57")
	_place()


## The stand is told the hour twice a second: between two tellings it runs on at the pace it was seen to have.
func _clock(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if hour >= 0.0 or _stand == null:
		_h = maxf(hour, 0.0) if hour >= 0.0 else 12.0
		return
	zzt = LoadTrace.zz(zzt, "beast_home.gd _clock:65")
	var told := float(_stand.get(&"_hour"))
	zzt = LoadTrace.zz(zzt, "beast_home.gd _clock:66")
	_since += dt
	zzt = LoadTrace.zz(zzt, "beast_home.gd _clock:67")
	if _seen_h < 0.0 or absf(told - _h) > 0.5:
		_h = told
		_seen_h = told
		_since = 0.0
	elif told != _seen_h:
		var step := fposmod(told - _seen_h, 24.0)
		if step > 0.0001 and _since > 0.05:
			hour_s = lerpf(hour_s, clampf(_since / step, 5.0, 3600.0), 0.3)
		_seen_h = told
		_since = 0.0
	zzt = LoadTrace.zz(zzt, "beast_home.gd _clock:77")
	_h = fposmod(_h + dt / hour_s, 24.0)
	zzt = LoadTrace.zz(zzt, "beast_home.gd _clock:78")
	_h = lerpf(_h, told + minf(_since / hour_s, 0.1), minf(dt, 1.0)) if absf(told - _h) < 0.5 else _h


func now_hour() -> float:
	var zzt := Time.get_ticks_usec()
	if _h < 0.0:
		_clock(0.0)
	zzt = LoadTrace.zz(zzt, "beast_home.gd now_hour:84")
	return _h


func now_t() -> float:
	var zzt := Time.get_ticks_usec()
	return _t


func _place() -> void:
	var zzt := Time.get_ticks_usec()
	if _h < 0.0:
		_clock(0.0)
	zzt = LoadTrace.zz(zzt, "beast_home.gd _place:94")
	var now := BeastLife.now(kind, made, _h, hour_s, season, _t)
	zzt = LoadTrace.zz(zzt, "beast_home.gd _place:95")
	if scared >= 0.0:
		for i in now.size():
			if all_run or String(made["beasts"][i]["role"]) == "young":
				BeastLife.run_off(now[i], made["paths"], scared - 0.15 * float(posmod(i * 3, 5)))
	zzt = LoadTrace.zz(zzt, "beast_home.gd _place:99")
	for i in mini(now.size(), _recs.size()):
		var r := _recs[i]
		if r.is_empty():
			continue
		r["shown"] = bool(now[i]["shown"]) and not gone.has(i)
		r["pos"] = global_transform * ((now[i]["at"] as Vector3) + off)
		r["yaw"] = global_rotation.y + float(now[i]["yaw"])
		r["clip"] = String(now[i]["clip"])


func _water() -> void:
	var zzt := Time.get_ticks_usec()
	var w: PackedVector3Array = made["water"]
	zzt = LoadTrace.zz(zzt, "beast_home.gd _water:111")
	if w.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "beast_home.gd _water:113")
	var n := Node3D.new()
	zzt = LoadTrace.zz(zzt, "beast_home.gd _water:114")
	add_child(n)
	zzt = LoadTrace.zz(zzt, "beast_home.gd _water:115")
	n.position = off
	zzt = LoadTrace.zz(zzt, "beast_home.gd _water:116")
	ScenicView.pool(n, w.duplicate(), _pool_material())


static var _pool: ShaderMaterial = null

static func _pool_material() -> ShaderMaterial:
	var zzt := Time.get_ticks_usec()
	if _pool == null:
		_pool = ShaderMaterial.new()
		_pool.shader = load("res://shaders/nature_pool.gdshader")
	zzt = LoadTrace.zz(zzt, "beast_home.gd _pool_material:125")
	return _pool
