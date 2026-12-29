extends SceneTree
## Which voice a new sound may have (MixDesk.choose_voice), its short way against the long one it was written from: ten thousand
## rooms of up to forty voices, near and far, free and full, with many of one cue and with sounds lying on one another.
##   VC1  the same voice, the same count of refused and taken      VCp  PLANTED: the loudness of the new one a hair off is found
##   godot --headless --path game --script res://audio/world/tests/test_voice_choice.gd

const MixDesk := preload("res://audio/world/mix_desk.gd")
const CUES: Array[StringName] = [&"step_grass", &"sword_hit", &"voice_grunt", &"door", &"fire_loop"]
const BUSES: Array[StringName] = [&"SFX", &"Voice", &"Ambience"]
const ROOMS := 10000

var desk: Node
var old_refused := 0
var old_taken := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## As it was before the short way.
func _long_way(pool: Array[AudioStreamPlayer3D], cues: Array[StringName], cue: StringName, bus: StringName, at: Vector3, volume_db: float, reach: float) -> int:
	var v: Dictionary = desk.cfg.get("voices", {})
	var ear: Vector3 = desk._ear(pool)
	var mine: float = MixDesk.heard_db(volume_db, 2.5, ear.distance_to(at), reach) if ear.is_finite() else volume_db
	if mine < float(v.get("silent_below_db", -52.0)):
		old_refused += 1
		return -1
	mine += desk.weight_db(cue, bus)
	var free := -1
	var busy := 0
	var same := 0
	var least := INF
	var least_i := -1
	var least_same := INF
	var least_same_i := -1
	for i in pool.size():
		var p := pool[i]
		if not p.playing:
			free = i if free < 0 else free
			continue
		busy += 1
		var h: float = (MixDesk.heard_db(p.volume_db, p.unit_size, ear.distance_to(p.global_position), p.max_distance) if ear.is_finite() else p.volume_db) + desk.weight_db(cues[i], p.bus)
		if h < least:
			least = h
			least_i = i
		if cues[i] == cue:
			same += 1
			if h < least_same:
				least_same = h
				least_same_i = i
	if same >= int(v.get("same_cue_max", 4)):
		if mine <= least_same:
			old_refused += 1
			return -1
		old_taken += 1
		return least_same_i
	if free >= 0 and busy < int(v.get("audible_max", 24)):
		return free
	if mine <= least:
		old_refused += 1
		return -1
	old_taken += 1
	return least_i


func _rooms(off_db: float) -> Dictionary:
	var r := {"wrong": [], "refused": 0, "taken": 0, "free": 0, "busy": 0}
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var pool: Array[AudioStreamPlayer3D] = []
	var wav := AudioStreamWAV.new()
	var long := PackedByteArray()
	long.resize(44100 * 2)
	wav.data = long
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = 44100
	for i in 40:
		var p := AudioStreamPlayer3D.new()
		p.stream = wav
		root.add_child(p)
		pool.append(p)
	for room in ROOMS:
		var n := rng.randi_range(1, 40)
		var some: Array[AudioStreamPlayer3D] = pool.slice(0, n)
		var cues: Array[StringName] = []
		var full := rng.randf()
		var spots: Array[Vector3] = []
		for k in 4:
			spots.append(Vector3(rng.randf_range(-60, 60), rng.randf_range(0, 6), rng.randf_range(-60, 60)))
		for p in some:
			cues.append(CUES[rng.randi() % (2 if room % 3 == 0 else CUES.size())])
			p.position = spots[rng.randi() % 4] if rng.randf() < 0.6 else Vector3(rng.randf_range(-60, 60), 1.0, rng.randf_range(-60, 60))
			p.volume_db = [-6.0, -6.0, 0.0, rng.randf_range(-30, 6)][rng.randi() % 4]
			p.unit_size = 2.5 if rng.randf() < 0.7 else rng.randf_range(0.5, 12.0)
			p.max_distance = [0.0, 40.0, 25.0][rng.randi() % 3]
			p.bus = BUSES[rng.randi() % BUSES.size()]
			if (rng.randf() < full) != p.playing:
				if p.playing:
					p.stop()
				else:
					p.play()
		r.busy += some.filter(func(p: AudioStreamPlayer3D) -> bool: return p.playing).size()
		var cue := CUES[rng.randi() % 2]
		var bus := BUSES[rng.randi() % BUSES.size()]
		var at := spots[rng.randi() % 4]
		var vol: float = [-6.0, 0.0, rng.randf_range(-30, 6)][rng.randi() % 3]
		var reach: float = [0.0, 40.0][rng.randi() % 2]
		var was := [desk.refused, desk.taken, old_refused, old_taken]
		var a: int = desk.choose_voice(some, cues, cue, bus, at, vol + off_db, reach)
		var b := _long_way(some, cues, cue, bus, at, vol, reach)
		if a != b or desk.refused - was[0] != old_refused - was[2] or desk.taken - was[1] != old_taken - was[3]:
			(r.wrong as Array).append([room, a, b])
		r.refused += old_refused - was[2]
		r.taken += old_taken - was[3]
		r.free += int(b >= 0 and old_taken == was[3])
	for p in pool:
		p.free()
	return r


func _run() -> void:
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.current = true
	await process_frame
	desk = MixDesk.new()
	desk.cfg = DataRoot.load_json(MixDesk.DATA)
	for bus in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var r := _rooms(0.0)
	var p := _rooms(0.001)
	for row: Array in [["VC1", (r.wrong as Array).is_empty() and r.refused > 300 and r.taken > 300 and r.free > 300 and r.busy > ROOMS, "%d rooms, %d told otherwise %s; refused %d, taken %d, a free one %d, %d playing" % [ROOMS, (r.wrong as Array).size(), str((r.wrong as Array).slice(0, 3)), r.refused, r.taken, r.free, r.busy]],
			["VCp", not (p.wrong as Array).is_empty(), "PLANTED: a thousandth of a decibel is found (%d)" % (p.wrong as Array).size()]]:
		print("%s %s %s" % ["PASS" if row[1] else "FAIL", row[0], row[2]])
		fails += int(not row[1])
	print("VOICE CHOICE: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	desk.free()
	cam.free()
	quit(fails)
