class_name FallsVoice
extends Node
## Waterfalls as they are heard: a part of the places' layer (places_voice.gd makes and ticks it). Each fall that is heard has two loops, each with
## a player at the water: `falls_near`, the broad crash with its spray, and `falls_far`, the low dull roar that is all the land lets through. Walking
## up to it one passes into the other at equal power, so there is no line where it begins to crash. How loud, how far and where they pass is data
## (data/audio/places.json, falls): by the fall's height and width. A hill between takes the crash away and some of the roar. At most `most` falls.
## The sums are ours, not the player's (its own attenuation is off), so that they can be tested and hold for a fall as wide as a house.

const NEAR := "falls_near"
const FAR := "falls_far"
const SILENT := 0.0004


class Voice extends RefCounted:
	var id := ""                       # the fall it stands at
	var near: AudioStreamPlayer3D
	var far: AudioStreamPlayer3D
	var row: Dictionary = {}
	var share := 0.0                   # 0..1 of it that sounds: it comes and goes over fade_s
	var hill := 0.0
	var amp := Vector2.ZERO            # (near, far) as they stand now


var voices: Array[Voice] = []
var cfg: Dictionary = {}
var _db: PackedFloat64Array = []


func setup(rule: PlacesRule, bus: StringName) -> void:
	cfg = rule.doc.get("falls", {})
	_db = PlacesRule.numbers(cfg.get("db", [0, 0]))
	for i in int(cfg.get("most", 2)):
		var v := Voice.new()
		v.near = _player("Near%d" % i, bus)
		v.far = _player("Far%d" % i, bus)
		voices.append(v)


func _player(n: String, bus: StringName) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = n
	p.bus = bus
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
	p.attenuation_filter_cutoff_hz = 20500.0
	p.volume_db = -80.0
	add_child(p)
	return p


# ------------------------------------------------------------------------------------------------ the sums
## Half the side of a square as large as its sheet: so far it is a wall of water and not a point.
static func size_of(f: Dictionary) -> float:
	return maxf(0.5 * sqrt(maxf(float(f["height"]), 0.1) * maxf(2.0 * (f["across"] as Vector3).length(), 0.3)), 0.5)


func reach_of(f: Dictionary) -> float:
	var span: Array = cfg.get("reach_m", [35, 320])
	return clampf(2.0 * size_of(f) * float(cfg.get("reach_per_m", 20.0)), float(span[0]), float(span[1]))


## The nearest of its water to `ear`.
static func nearest(f: Dictionary, ear: Vector3) -> Vector3:
	var foot: Vector3 = f["foot"]
	var a: Vector3 = f["across"]
	var u := clampf((ear - foot).dot(a) / maxf(a.length_squared(), 0.0001), -1.0, 1.0)
	return foot + a * u + Vector3.UP * clampf(ear.y - foot.y, 0.0, float(f["height"]))


## (near, far): how loud each loop of a fall is at `d` metres from its water, of the file's own loudness.
func level(f: Dictionary, d: float, hill: float) -> Vector2:
	var size := size_of(f)
	var reach := reach_of(f)
	var whole := db_to_linear(PlacesRule.curve(_db, float(f["height"]))) * sqrt(float(f.get("flow", 1.0))) * pow(1.0 + (d / size) * (d / size), -0.5 * float(cfg.get("falloff", 0.75)))
	whole *= (1.0 - smoothstep(float(cfg.get("ends_from", 0.6)) * reach, reach, d)) * db_to_linear(float(cfg.get("hill_db", -7.0)) * hill)
	var pass_: Array = cfg.get("passes", [1.5, 12.0])
	var away := smoothstep(log(float(pass_[0])), log(float(pass_[1])), log(maxf(d / size, 0.01)))
	away = lerpf(away, 1.0, float(cfg.get("hill_dull", 0.9)) * hill)
	return Vector2(cos(away * PI * 0.5), sin(away * PI * 0.5)) * whole


# ------------------------------------------------------------------------------------------------ at work
## `gains`: what hour, frost and walls leave of each loop (near, far); `streams`: the two, or null while they are read.
func tick(dt: float, f: SoundFacts, gains: Vector2, near: AudioStream, far: AudioStream) -> void:
	var ready_ := near != null and far != null
	var by := {}
	var rows: Array = []
	if gains != Vector2.ZERO and ready_:
		for r: Dictionary in f.falls:
			var l := level(r, nearest(r, f.pos).distance_to(f.pos), float(r.get("hill", 0.0))).length()
			for v: Voice in voices:
				if v.id == String(r["id"]) and v.share > 0.0:
					l *= float(cfg.get("stays", 1.3))                     # who sounds stays until another is plainly louder: no coming and going
			if l > SILENT:
				rows.append([l, String(r["id"])])
				by[String(r["id"])] = r
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	rows.resize(mini(rows.size(), voices.size()))
	var want: Array = rows.map(func(r: Array) -> String: return r[1])
	var fade := dt / maxf(float(cfg.get("fade_s", 2.5)), 0.01)
	var follow := 1.0 - exp(-dt / maxf(float(cfg.get("follow_s", 0.3)), 0.001))
	for v: Voice in voices:
		var on := want.has(v.id)
		want.erase(v.id)
		v.share = move_toward(v.share, 1.0 if on else 0.0, fade)
		if by.has(v.id):
			v.row = by[v.id]
		if v.id != "" and v.share <= 0.0 and not on:
			_quiet(v)
	for v: Voice in voices:
		if v.id == "" and not want.is_empty():
			v.id = want.pop_front()
			v.row = by[v.id]
			v.hill = float(v.row.get("hill", 0.0))
			v.near.stream = near
			v.far.stream = far
		if v.id == "":
			continue
		v.hill += (float(v.row.get("hill", 0.0)) - v.hill) * (1.0 - exp(-dt / 1.2))
		var at := nearest(v.row, f.pos)
		var d := at.distance_to(f.pos)
		var to := level(v.row, d, v.hill) * gains * v.share
		v.amp += (to - v.amp) * follow
		_place(v.near, at, v.amp.x, d / size_of(v.row))
		_place(v.far, at, v.amp.y, d / size_of(v.row))


## `off`: how far, in sizes of the fall. Under it, it is on all sides; from afar it has a direction.
func _place(p: AudioStreamPlayer3D, at: Vector3, a: float, off: float) -> void:
	if a > SILENT and not p.playing:
		p.play()
	elif a <= SILENT and p.playing:
		p.stop()
	p.volume_db = linear_to_db(maxf(a, 0.0001))
	p.panning_strength = clampf(off * 0.4, 0.1, 1.0)
	if p.is_inside_tree():
		p.global_position = at


func _quiet(v: Voice) -> void:
	v.near.stop()
	v.far.stop()
	v.id = ""
	v.row = {}
	v.amp = Vector2.ZERO


## The falls that have a voice now.
func heard() -> Array[String]:
	var out: Array[String] = []
	for v: Voice in voices:
		if v.id != "":
			out.append(v.id)
	return out


## For the gauge and the tests: fall -> [near dB, far dB, hill].
func row() -> Dictionary:
	var out := {}
	for v: Voice in voices:
		if v.id != "":
			out[v.id] = [snappedf(linear_to_db(maxf(v.amp.x, 0.0001)), 0.1), snappedf(linear_to_db(maxf(v.amp.y, 0.0001)), 0.1), snappedf(v.hill, 0.01)]
	return out
