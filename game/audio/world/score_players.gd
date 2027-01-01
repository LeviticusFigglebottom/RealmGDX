class_name ScorePlayers
extends Node
## The music of people who play: an instrument in somebody's hands is a sound at that place, not the score. A musician
## is what `add` was given: a Callable that says where he sits and whether he plays now. The nearest that plays has the
## one player; he waits till the score has rung out, and the tune stops when he stops. Behind a wall it is dull and softer. No musician, no music.
##
## Who sings as well ("sings" in what `look` answers: "man", "woman", or "either") has every so many tunes (tavern.song_every)
## a ballad of his people: the same player, with the singer's layer over his hands. No word can be made out in it. The words
## are the world's own: songs about what happened (StoryEngine.songs, lane MQ) are shown line by line as he sings them
## (`words`), where one stands near enough to follow and no wall is between.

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
var singing := ""                         # the layer of the voice that sings now, "" when only hands play
var lines: Array = []                     # of the ballad that sounds: [[begins ms, ends ms] ...]
var words_fn := Callable()                # (host: Node) -> Array[String], the world's songs, newest first; tests put their own
var shown: Array[String] = []             # what was shown of the last ballad
var _him: Dictionary = {}                 # what the one who plays last answered
var _words: Array = []
var _line := 0
var _unwanted: Array[String] = []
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
	_find_inn(f)
	var door := lv.get_node_or_null(^"FlagonDoor") as FlagonDoor
	var span: Array = _cfg.get("valley_hours", [18, 24])
	if door == null or f.siege or f.hour < float(span[0]) or f.hour >= float(span[1]):
		drop("flagon")
	elif not musicians.has("flagon"):
		var e := door.entry()
		if e.get("door") is Vector3:
			var at: Vector3 = (e["door"] as Vector3) - (e.get("out_dir", Vector3.ZERO) as Vector3) * 3.0
			add("flagon", _behind_the_door.bind(at))


## The inn of another settlement: who sits there in the evening has somebody who plays, heard through its wall.
func _find_inn(f: SoundFacts) -> void:
	var span: Array = _cfg.get("valley_hours", [18, 24])
	var ears := _ears()
	var here := f.town != "" and f.town != "home" and not f.siege and f.hour >= float(span[0]) and f.hour < float(span[1])
	var key := "town:" + f.town
	for k: String in musicians.keys():
		if k.begins_with("town:") and (not here or k != key):
			drop(k)
	if here and ears != null and int(ears.inn.get("n", 0)) >= int(_cfg.get("guests_least", 2)):
		if not musicians.has(key):
			add(key, _in_their_inn)


func _ears() -> PeopleEars:
	var pv := _score._ws.layer(&"people") if _score != null and _score._ws != null else null
	return pv.get(&"ears") as PeopleEars if pv != null else null


func _in_their_inn() -> Dictionary:
	var ears := _ears()
	if ears == null or ears.inn.is_empty():
		return {"plays": false}
	return {"pos": ears.inn["pos"], "plays": int(ears.inn.get("n", 0)) >= int(_cfg.get("guests_least", 2)), "within": true, "sings": "either"}


static func _stands_and_plays(ref: WeakRef) -> Dictionary:
	var s := ref.get_ref() as StandIns
	if s == null or not s.is_inside_tree() or not s.has_person("story_singer"):
		return {"plays": false}
	var row: Dictionary = s._people["story_singer"]
	return {"pos": row["pos"], "plays": true, "name": StoryEngine.word("singer.name"), "sings": "woman" if String((row["person"] as Dictionary).get(&"sex", "m")) == "f" else "man"}


static func _behind_the_door(at: Vector3) -> Dictionary:
	return {"pos": at, "plays": true, "within": true, "sings": "either"}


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
		_let_go()
		var lv: Node = _score._ws.host if _score._ws != null else null
		if lv != null and is_instance_valid(lv) and lv.get(&"player_actor") != null:
			find_in_valley(lv, f)
	var best := ""
	var best_d := _p.max_distance
	var at := Vector3.ZERO
	var him := {}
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
				him = m
				_within = m.get("within", false) == true
	_him = him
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
			singing = ""
			wait_s = _score._draw(_cfg.get("between_s", [9, 26]), "tune%d" % _n)
	elif who != "":
		wait_s -= dt
		_choose()
	_walls(dt, f)
	if singing != "" and tune != "":
		_show_words(f)
	_p.volume_db = -80.0 if _gain <= 0.001 else linear_to_db(_gain) + float(_cfg.get("gain_db", 0.0)) + (float(_cfg.get("behind_db", -7.0)) if behind else 0.0)


## The next tune: none twice running, and a ballad in its turn where somebody sings. Asked for in good time, it begins when
## it is there.
func _choose() -> void:
	var tunes: Array[String] = []
	var folk := _score._ws.facts.people if _score._ws != null else ""
	for v: Variant in (_cfg.get("tunes", []) as Array):      # as his own people play them, where they have any so
		if folk != "" and _score.pieces.has("%s@%s" % [v, folk]):
			tunes.append("%s@%s" % [v, folk])
	for v: Variant in (_cfg.get("tunes", []) as Array) if tunes.is_empty() else []:
		if _score.pieces.has(String(v)):
			tunes.append(String(v))
	if tunes.is_empty():
		return
	var every := int(_cfg.get("song_every", 2))
	var begin := int(_score._draw([0, 1], "set") * tunes.size())
	var next := tunes[(begin + _n) % tunes.size()]
	var voice := ""
	if every > 0 and String(_him.get("sings", "")) != "" and (_n + begin) % every == 0:
		var song := _ballad_of(_score._ws.facts.people if _score._ws != null else "")
		voice = voice_for(song, String(_him["sings"]))
		if voice != "":
			next = song
	var paths: Array[String] = [FOLDER % String((_score.pieces[next] as Dictionary)["name"])]
	if voice != "":
		paths.append(FOLDER % ("%s_%s" % [(_score.pieces[next] as Dictionary)["name"], voice]))
	var asked := "|".join(paths)
	if _asked != asked:
		_take_back()
		for path: String in paths:
			if not ResourceLoader.exists(path):
				_n += 1
				return
		for path: String in paths:
			ResourceLoader.load_threaded_request(path)
		_asked = asked
		return
	if wait_s > 0.0 or _score.sounding():
		return
	for path: String in paths:
		if ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_LOADED:
			return
	var got: Array[AudioStream] = []
	for path: String in paths:
		got.append(ResourceLoader.load_threaded_get(path) as AudioStream)
	_asked = ""
	if got.size() == 1:
		_p.stream = got[0]
	else:
		var both := AudioStreamSynchronized.new()             # one player, one place: the voice cannot run from the hands
		both.stream_count = got.size()
		for k in got.size():
			both.set_sync_stream(k, got[k])
		_p.stream = both
	tune = next
	singing = voice
	lines = (_score.pieces[tune] as Dictionary).get("lines_ms", []) if voice != "" else []
	_line = 0
	_words = []
	if voice != "":
		_words = words_fn.call(_host()) if words_fn.is_valid() else songs_of(_host())
		shown.clear()
	_n += 1
	_left = float((_score.pieces[tune] as Dictionary)["seconds"])
	_gain = 1.0
	if not _score.by_hand:
		_p.play()
	_note({"what": "tune", "piece": tune, "who": who, "sung": singing})


## What was asked for and is no longer wanted (somebody else plays now) is taken from the loader when it has it, or it
## stays there.
func _take_back() -> void:
	if _asked != "":
		_unwanted.append_array(_asked.split("|"))
	_asked = ""


func _let_go(all := false) -> void:
	for i in range(_unwanted.size() - 1, -1, -1):
		if all or ResourceLoader.load_threaded_get_status(_unwanted[i]) == ResourceLoader.THREAD_LOAD_LOADED:
			ResourceLoader.load_threaded_get(_unwanted[i])
			_unwanted.remove_at(i)


func _exit_tree() -> void:
	_take_back()
	_let_go(true)


func _ballad_of(people: String) -> String:
	var id := String(_cfg.get("ballad", "ballad@{people}"))
	var own := id.replace("{people}", people)
	return own if people != "" and _score.pieces.has(own) else id.replace("{people}", "hearthfolk")


## Which singer's layer of `song` fits him: "" when it has none for a man, or none for a woman; "either" takes what is there.
func voice_for(song: String, sings: String) -> String:
	var have: Array = (_score.pieces.get(song, {}) as Dictionary).get("layers", [])
	if sings == "either" and not have.is_empty():
		return String(have[_score._seed % have.size()])
	return sings if have.has(sings) else ""


func _host() -> Node:
	return _score._ws.get_parent() if _score != null and _score._ws != null else null


## The world's songs, newest first: of the valley, or of the valley behind the inn's door.
static func songs_of(host: Node) -> Array:
	var out: Array = []
	var lv := host if host is LivingValley else (ValleyStories._behind_the_door(host) if host != null and host.has_method(&"is_interior") else null)
	var e := ValleyStories._engine(lv) if lv != null else null
	if e != null:
		for sg: Dictionary in e.songs:
			out.append(String(sg.get("text", "")))
	return out


## As a sung line begins, the next song's line is shown under the singer's name, as any spoken line is; with no songs, none.
func _show_words(f: SoundFacts) -> void:
	if _line >= lines.size() or _words.is_empty():
		return
	var at := float((_score.pieces[tune] as Dictionary)["seconds"]) - _left
	if at * 1000.0 < float((lines[_line] as Array)[0]):
		return
	var text := String(_words[_line]) if _line < _words.size() else ""
	_line += 1
	if text == "" or behind or f.talking or _p.global_position.distance_to(f.pos) > float(_cfg.get("words_within_m", 14.0)):
		return
	shown.append(text)
	var bank := _score._ws.bank if _score._ws != null else null
	if bank != null and is_instance_valid(bank):
		bank.emit_bark_caption(f.slot, &"bark_singer", text, String(_him.get("name", "")), SoundBank.BUS_VOICE)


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
	return {"who": who, "tune": tune, "behind": behind, "sung": singing}
