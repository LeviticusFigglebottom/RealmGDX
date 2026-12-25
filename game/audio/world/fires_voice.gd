extends Node
## Fires heard where they burn: the nearest hearths, forges and campfires of the start valley, each a place in the world
## and not a layer over it (data/audio/fires.json). Rain beats an open fire down. A hearth the places' layer already
## plays (SoundFacts.hearth, he sits at it) is left to it. At most `most` voices; the file is read on a thread.

const DATA := "audio/fires.json"

var ws: WorldSound = null
var cfg: Dictionary = {}
var burning: Array = []                # [{player, at, to_db, lin}]
var _stream: AudioStream = null
var _path := ""
var _look := 0.0


func setup(p_ws: WorldSound) -> void:
	ws = p_ws
	var doc: Variant = DataRoot.load_json(DATA)
	cfg = doc if doc is Dictionary else {}
	for i in int(cfg.get("most", 2)):
		var p := AudioStreamPlayer3D.new()
		p.name = "Fire%d" % i
		p.bus = SoundBank.BUS_AMBIENCE
		p.unit_size = float(cfg.get("unit_m", 2.2))
		p.max_distance = float(cfg.get("hear_m", 20.0)) * 1.25
		p.volume_db = -80.0
		add_child(p)
		burning.append({"player": p, "at": Vector3.INF, "to": 0.0, "lin": 0.0})
	_path = "res://audio/amb/%s.ogg" % String(cfg.get("cue", ""))
	if not ResourceLoader.exists(_path) or ResourceLoader.load_threaded_request(_path, "AudioStream") != OK:
		_path = ""


func _exit_tree() -> void:
	if _path != "":
		ResourceLoader.load_threaded_get(_path)
		_path = ""


func tick(dt: float, f: SoundFacts) -> void:
	if _path != "" and ResourceLoader.load_threaded_get_status(_path) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		var st := ResourceLoader.load_threaded_get(_path) as AudioStream
		_path = ""
		if st is AudioStreamOggVorbis:
			(st as AudioStreamOggVorbis).loop = true
		_stream = st
	if _stream == null:
		return
	_look -= dt
	if _look <= 0.0:
		_look = float(cfg.get("look_s", 0.4))
		_seek(f)
	var step := dt / maxf(float(cfg.get("fade_s", 0.8)), 0.05)
	for b: Dictionary in burning:
		var p: AudioStreamPlayer3D = b["player"]
		b["lin"] = move_toward(float(b["lin"]), float(b["to"]), step)
		p.volume_db = linear_to_db(maxf(float(b["lin"]), 0.0001))
		if float(b["lin"]) <= 0.0 and p.playing:
			p.stop()
			b["at"] = Vector3.INF


## Which fires are his: a fire keeps its voice as long as it is one of the nearest; a voice takes another fire only when
## the old one has faded, so that none jumps.
func _seek(f: SoundFacts) -> void:
	var near: Array[Vector3] = []
	var reach := float(cfg.get("hear_m", 20.0))
	for at: Vector3 in f.fires:
		var d := at.distance_to(f.pos)
		if d < reach and not (f.hearth and d < 6.0):
			near.append(at)
	near.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(f.pos) < b.distance_squared_to(f.pos))
	near.resize(mini(near.size(), burning.size()))
	var db := float(cfg.get("indoors_db" if f.place == SoundFacts.INSIDE else "open_db", -7.0)) + float(cfg.get("night_db", 0.0)) * f.night
	if f.place != SoundFacts.INSIDE:
		db += float(cfg.get("rain_db", 0.0)) * clampf(f.rain, 0.0, 1.0)
	for b: Dictionary in burning:
		var i := near.find(b["at"])
		b["to"] = db_to_linear(db) if i >= 0 else 0.0
		if i >= 0:
			near.remove_at(i)
	for b: Dictionary in burning:
		if near.is_empty() or (b["at"] as Vector3).is_finite():
			continue
		b["at"] = near.pop_front()
		b["to"] = db_to_linear(db)
		var p: AudioStreamPlayer3D = b["player"]
		p.stream = _stream
		p.global_position = b["at"]
		p.play(fposmod((b["at"] as Vector3).x * 3.7 + (b["at"] as Vector3).z, maxf(_stream.get_length() - 0.1, 0.1)))      # two fires do not crackle as one
