class_name ScorePlayers
extends Node
## The music of people who play: an instrument in somebody's hands is a sound at that place, not the score. A musician
## is what `add` was given: a Callable that says where he sits and whether he plays now. The nearest that plays has the
## one player; he waits till the score has rung out, and the tune stops when he stops. Behind a wall it is dull and softer. No musician, no music.

const FOLDER := "res://audio/music/%s.ogg"

var musicians: Dictionary = {}           # key -> Callable() -> {pos: Vector3, plays: bool}
var tune := ""
var who := ""
var wait_s := 0.0
var behind := false

var _score: ScoreVoice = null
var _cfg: Dictionary = {}
var _p: AudioStreamPlayer3D = null
var _asked := ""
var _gain := 0.0
var _left := 0.0                          # seconds the tune still has
var _n := 0
var _ray_in := 0.0
var _look_in := 0.0
var _within := false                      # the one who plays sits in a house that is not built here: always dull


func setup(score: ScoreVoice) -> void:
	_score = score
	_cfg = score.rules.get("tavern", {})
	_p = AudioStreamPlayer3D.new()
	_p.name = "Tune"
	_p.bus = SoundBank.BUS_MUSIC
	_p.unit_size = float(_cfg.get("unit_m", 5.0))
	_p.max_distance = float(_cfg.get("reach_m", 34.0))
	_p.attenuation_filter_cutoff_hz = float(_cfg.get("open_hz", 9000.0))
	_p.volume_db = -80.0
	add_child(_p)


func add(key: String, look: Callable) -> void:
	musicians[key] = look


func drop(key: String) -> void:
	musicians.erase(key)


## The valley's own: the singer with the lute on the green (ValleyStories sets him there as "story_singer"), and the
## tavern's bard, who plays behind the Flagon's door in the evening hours (`valley_hours`), not while the town is besieged.
func find_in_valley(lv: Node, f: SoundFacts) -> void:
	for n: Node in lv.get_children():
		if n is StandIns:
			var key := "singer:%d" % n.get_instance_id()
			if (n as StandIns).has_person("story_singer"):
				if not musicians.has(key):
					add(key, _stands_and_plays.bind(weakref(n)))
			else:
				drop(key)
	var door := lv.get_node_or_null(^"FlagonDoor") as FlagonDoor
	var span: Array = _cfg.get("valley_hours", [18, 24])
	if door == null or f.siege or f.hour < float(span[0]) or f.hour >= float(span[1]):
		drop("flagon")
	elif not musicians.has("flagon"):
		var e := door.entry()
		if e.get("door") is Vector3:
			var at: Vector3 = (e["door"] as Vector3) - (e.get("out_dir", Vector3.ZERO) as Vector3) * 3.0
			add("flagon", _behind_the_door.bind(at))


static func _stands_and_plays(ref: WeakRef) -> Dictionary:
	var s := ref.get_ref() as StandIns
	if s == null or not s.is_inside_tree() or not s.has_person("story_singer"):
		return {"plays": false}
	return {"pos": (s._people["story_singer"] as Dictionary)["pos"], "plays": true}


static func _behind_the_door(at: Vector3) -> Dictionary:
	return {"pos": at, "plays": true, "within": true}


func sounding() -> bool:
	return tune != "" and _gain > 0.03


## Somebody plays (or only breathes between two tunes) near enough that other music would lie over it.
func heard(f: SoundFacts) -> bool:
	var reach := float(_cfg.get("quiet_within_m", 30.0)) * (0.5 if behind else 1.0)
	return who != "" and _p.global_position.distance_to(f.pos) < reach


func tick(dt: float, f: SoundFacts) -> void:
	_look_in -= dt
	if _look_in <= 0.0:
		_look_in = 2.0
		var lv: Node = _score._ws.host if _score._ws != null else null
		if lv != null and is_instance_valid(lv) and lv.get(&"player_actor") != null:
			find_in_valley(lv, f)
	var best := ""
	var best_d := _p.max_distance
	var at := Vector3.ZERO
	for key: String in musicians if not f.in_fight else {}:       # nobody plays while blades are out
		var look: Callable = musicians[key]
		if not look.is_valid():
			continue
		var m: Dictionary = look.call()
		if m.get("plays", false) == true:
			var d := (m["pos"] as Vector3).distance_to(f.pos) - (2.0 if key == who else 0.0)     # the one we hear keeps the ear
			if d < best_d:
				best_d = d
				best = key
				at = m["pos"]
				_within = m.get("within", false) == true
	if best != who:
		if who != "":
			_note({"what": "players", "who": who, "on": false})
		who = best
		if best != "":
			wait_s = 1.0
			_note({"what": "players", "who": who, "on": true})
		if tune != "":
			_left = 0.0                                   # his hands are off the strings
	if who != "":
		_p.global_position = at + Vector3.UP * float(_cfg.get("head_m", 1.2))
	if tune != "":
		_left -= dt
		var stops := _left <= 0.0
		_gain = move_toward(_gain, 0.0 if stops else 1.0, dt / float(_cfg.get("stop_s", 0.5)) if stops else dt / 0.02)
		if stops and _gain <= 0.0:
			_p.stop()
			tune = ""
			wait_s = _score._draw(_cfg.get("between_s", [9, 26]), "tune%d" % _n)
	elif who != "":
		wait_s -= dt
		_choose()
	_walls(dt, f)
	_p.volume_db = -80.0 if _gain <= 0.001 else linear_to_db(_gain) + float(_cfg.get("gain_db", 0.0)) + (float(_cfg.get("behind_db", -7.0)) if behind else 0.0)


## The next tune: none twice running. It is asked for in good time and begins when it is there.
func _choose() -> void:
	var tunes: Array[String] = []
	for v: Variant in (_cfg.get("tunes", []) as Array):
		if _score.pieces.has(String(v)):
			tunes.append(String(v))
	if tunes.is_empty():
		return
	var k := (int(_score._draw([0, 1], "set") * tunes.size()) + _n) % tunes.size()
	var path := FOLDER % String((_score.pieces[tunes[k]] as Dictionary)["name"])
	if _asked != path:
		if not ResourceLoader.exists(path):
			_n += 1
			return
		ResourceLoader.load_threaded_request(path)
		_asked = path
		return
	if wait_s > 0.0 or _score.sounding() or ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
		return
	_p.stream = ResourceLoader.load_threaded_get(path) as AudioStream
	_asked = ""
	tune = tunes[k]
	_n += 1
	_left = float((_score.pieces[tune] as Dictionary)["seconds"])
	_gain = 1.0
	if not _score.by_hand:
		_p.play()
	_note({"what": "tune", "piece": tune, "who": who})


## A wall between the ear and the strings takes the top away: one ray, a few times a second.
func _walls(dt: float, f: SoundFacts) -> void:
	_ray_in -= dt
	if who == "" or _ray_in > 0.0 or not _p.is_inside_tree() or not f.pos.is_finite():
		return
	_ray_in = 0.25
	if _within:
		behind = true
		_p.attenuation_filter_cutoff_hz = float(_cfg.get("behind_hz", 620.0))
		return
	var space := _p.get_world_3d().direct_space_state if _p.get_world_3d() != null else null
	if space == null:
		return
	var ear := f.pos + Vector3.UP * 1.6
	var way := _p.global_position - ear
	if way.length() < 1.5:
		behind = false
	else:                                                 # both ends a little clear of the two bodies
		var q := PhysicsRayQueryParameters3D.create(ear + way.normalized() * 0.6, _p.global_position - way.normalized() * 0.6, 1)
		behind = not space.intersect_ray(q).is_empty()
	_p.attenuation_filter_cutoff_hz = float(_cfg.get("behind_hz", 620.0)) if behind else float(_cfg.get("open_hz", 9000.0))


func _note(d: Dictionary) -> void:
	_score._note(d)


func row() -> Dictionary:
	return {"who": who, "tune": tune, "behind": behind}
