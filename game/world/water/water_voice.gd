class_name WaterVoice
extends Node3D
## Running water heard where it runs: one voice on the nearest stretch of moving water, louder and brighter where it is
## quick, one at the falls' foot and one at the mill's wheel. Slack water says nothing. The loop is noise made once on a
## worker, so nothing ships; it plays on the Ambience bus. ValleyWorld makes it with the visuals.

const EVERY_S := 0.3
const HEAR_M := 42.0
const RATE := 22050
const LOOP_S := 7

var flows: Array[WaterFlow] = []       # Belorgard's and the country's
var focus_fn := Callable()
var spots: Array = []                  # [Vector3, dB, pitch, metres heard]
var river: RegionPager = null          # the country, whose river is louder and deeper when it is up (set_river)
var places: NaturePlaces = null        # the country's set pieces: its brooks run too
var _near: AudioStreamPlayer3D = null
var _at := Vector3.INF
var _wait := 0.0
var _task := -1
var _data := PackedByteArray()
var _loop: AudioStreamWAV = null


func _ready() -> void:
	name = "WaterVoice"
	_task = WorkerThreadPool.add_task(_make, false, "water voice")


func _exit_tree() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## Water over stones: a low rush, and bubbles that ring at their own pitch and die away.
func _make() -> void:
	var n := RATE * LOOP_S
	var tail := RATE / 2
	var s := PackedFloat32Array()
	s.resize(n + tail)
	var state := 24036583
	var lo := 0.0
	var mid := 0.0
	for i in n + tail:
		state = (state * 1103515245 + 12345) & 0x7FFFFFFF
		var w := float(state) / 1073741823.5 - 1.0
		lo += (w - lo) * 0.045
		mid += (w - mid) * 0.30
		s[i] = lo * 0.75 + (mid - lo) * 0.16
	var t := 0
	while t < n + tail - 3000:
		state = (state * 1103515245 + 12345) & 0x7FFFFFFF
		var f := 380.0 + float(state % 1400)
		var loud := 0.03 + float((state >> 11) % 100) * 0.0009
		for k in 1500:
			var e := exp(-float(k) * 0.0038) * minf(float(k) / 40.0, 1.0)
			s[t + k] += sin(TAU * (f + float(k) * 0.12) * float(k) / float(RATE)) * e * loud
		t += 260 + (state >> 5) % 1500
	_data.resize(n * 2)
	for i in n:
		var v := s[i]
		if i < tail:                          # the end runs into the beginning
			var u := float(i) / float(tail)
			v = s[i] * u + s[n + i] * (1.0 - u)
		_data.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))


func _voice(db: float, pitch: float, reach: float) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = _loop
	p.bus = SoundBank.BUS_AMBIENCE if AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE) >= 0 else &"Master"
	p.volume_db = db
	p.pitch_scale = pitch
	p.unit_size = 7.0
	p.max_distance = reach
	add_child(p)
	return p


func _process(dt: float) -> void:
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_loop = AudioStreamWAV.new()
		_loop.format = AudioStreamWAV.FORMAT_16_BITS
		_loop.mix_rate = RATE
		_loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
		_loop.loop_end = RATE * LOOP_S
		_loop.data = _data
		for sp: Array in spots:
			var v := _voice(sp[1], sp[2], sp[3])
			v.position = sp[0]
			v.play(fmod(absf((sp[0] as Vector3).x), 5.0))
		_near = _voice(-60.0, 1.0, HEAR_M)
	_wait -= dt
	if _wait <= 0.0:
		_wait = EVERY_S
		_seek()
	if _near.playing and _at.is_finite():
		_near.position = _near.position.lerp(_at, 1.0 - exp(-dt * 3.0))


func _seek() -> void:
	var focus: Array = focus_fn.call() if focus_fn.is_valid() else []
	if focus.is_empty():
		return
	var ear: Vector3 = focus[0]
	var best: Array = []
	var bd := HEAR_M
	var up := 0.0
	for f in flows:
		var hit := f.nearest(ear.x, ear.z, bd)
		if not hit.is_empty():
			best = hit
			up = 0.0
			if river != null and f == river.water_flow and maxf(absf(ear.x), absf(ear.z)) > RegionDesign.HALF_B:
				up = river.river_quick - 1.0
			bd = (hit[0] as Vector2).distance_to(Vector2(ear.x, ear.z))
	if places != null:
		for it: Dictionary in places.items_in(Rect2(ear.x - 30.0, ear.z - 30.0, 60.0, 60.0)):
			var bp: Vector2 = it["pos"]
			var db := maxf(bp.distance_to(Vector2(ear.x, ear.z)) - 5.0, 0.0)
			if it["kind"] == "brook" and db < bd:
				bd = db
				up = 0.0
				best = [bp, 0.95]
	if best.is_empty():
		if _near.playing:
			_near.stop()
		return
	var c: Vector2 = best[0]
	_at = Vector3(c.x, minf(ear.y - 0.8, ear.y), c.y)
	var quick := clampf(inverse_lerp(0.4, 2.2, float(best[1])), 0.0, 1.0)
	_near.volume_db = lerpf(-23.0, -9.0, quick) + up * 9.0               # a flood is a roar, not a babble
	_near.pitch_scale = lerpf(0.82, 1.22, quick) * (1.0 - up * 0.3)
	if not _near.playing:
		_near.position = _at
		_near.play()
