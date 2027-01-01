class_name ScoreVoice
extends Node
## The music, and the only music. Pieces written in data/music and played by tools/music_synth lie in audio/music as
## sc_*.ogg; audio/score_sounds.json knows their bar lines. ScoreWhy says what is happening; data/audio/score.json says
## which piece belongs to it, how long it is silent before and after, and how fast it may enter.
##
## The rules:
##   - One piece at a time. When another takes its place the first is gone within `cut_s` of the bar line.
##   - A piece is played to its end; it is no loop. Then a pause of minutes, drawn from the seed.
##   - Only danger cuts in, and on the beat. A piece with a loop (danger, war) turns back at a bar line while it is
##     needed and goes to its ending at the next bar line when it is not. After a fight: silence.
##   - A state counts only when it has held for a while, and no two pieces begin within `least_between_s` (danger may).
##   - A layer (the war's drums; the fight's `hard` and `dire`, by how bad the fight is) is another voice of the same piece:
##     it comes and goes at a bar line. While something hunts near him on road or in the wild the music leaves off.
##   - While somebody plays an instrument within hearing (ScorePlayers), this is silent.
## AdaptiveMusicDirector, SoundBank.set_music and DungeonAudio are told to be silent while this is mounted.
## Streams are asked for with load_threaded_request; a piece begins when it is there. Times are the player's own when
## something mixes, and counted from dt when nothing does (`by_hand`, the tests).

signal piece_began(id: String, state: String, reason: String)
signal piece_ended(id: String, how: String)

const MANIFEST := "res://audio/score_sounds.json"
const RULES := "audio/score.json"
const FOLDER := "res://audio/music/%s.ogg"
const SILENT := -80.0
const LEAD_S := 0.02                     # a jump is asked for this long before its bar line: a frame and a mix are on their way


class Voice extends RefCounted:
	var player: AudioStreamPlayer
	var gain := 0.0
	var target := 0.0
	var rate := 10.0
	var pos := 0.0
	var own_db := 0.0                    # the piece's place in the mix


var by_hand := false                     # true: no mixer runs, the place in the piece is counted from dt
var rules: Dictionary = {}
var pieces: Dictionary = {}              # id -> the manifest's "score" record, with name, seconds and layer names
var players: ScorePlayers = null
var state := "none"                      # what is held to be happening
var reason := ""
var wait_s := 0.0                        # silence still to come
var now: Dictionary = {}                 # the piece that sounds, {} none
var plan: Dictionary = {}                # {at: seconds in the piece, do: "cut" | "stop" | "ending" | "loop", to: state}
var log_: Array[Dictionary] = []         # what began, ended and why: the gauge reads it

var _ws: WorldSound = null
var _seed := 1
var _voices: Array[Voice] = []
var _on := 0
var _ending := false
var _want := ""
var _want_s := 0.0
var _since_begin := 1e6
var _clock := 0.0
var _n := 0                              # pieces begun: each pause and choice is drawn anew
var _asked: Dictionary = {}              # path -> true while the engine loads it
var _streams: Dictionary = {}            # id -> AudioStream
var _news_seq := -2
var _news := ""
var _news_s := 0.0
var _news_at := -1e6
var _fight_gone := 1e6                   # seconds since the last fight ended
var _fought := false
var _siege := false
var _was_down := false
var _played_once := ""
var _others_in := 0.0
var _lands: Dictionary = {}              # biome -> its land in data/music/lands.json ("" none)
var _peril := 0.0                        # SoundFacts.peril
var _layers: Dictionary = {}             # layer -> [now, target] 0..1


func setup(ws: WorldSound) -> void:
	_ws = ws
	land_of("")                                           # read now, not at the first border
	_seed = ws.seed_val
	var doc: Variant = DataPacks.load_json(RULES)
	rules = doc if doc is Dictionary else {}
	if ws.bank != null:
		ws.bank.add_manifest(MANIFEST)
	read_manifest(JSON.parse_string(FileAccess.get_file_as_string(MANIFEST)))
	for k in 2:
		var v := Voice.new()
		v.player = AudioStreamPlayer.new()
		v.player.name = "Score%d" % k
		v.player.bus = SoundBank.BUS_MUSIC
		v.player.volume_db = SILENT
		add_child(v.player)
		_voices.append(v)
	AudioBuses.need([SoundBank.BUS_MUSIC])
	players = ScorePlayers.new()
	players.name = "Players"
	add_child(players)
	players.setup(self)
	for id: String in ["fight", "war"]:               # danger does not wait for the disk
		_ask(id)
	_silence_others()


func _exit_tree() -> void:
	if _ws != null and is_instance_valid(_ws) and _ws.bank != null and is_instance_valid(_ws.bank):
		_ws.bank.music_yields = false
	var d := _director()
	if d != null:
		d.yields = false


func read_manifest(doc: Variant) -> void:
	pieces.clear()
	if not (doc is Dictionary):
		return
	for row: Variant in ((doc as Dictionary).get("sounds", []) as Array):
		var r := row as Dictionary
		if r.has("score"):
			var s: Dictionary = (r["score"] as Dictionary).duplicate()
			s["name"] = String(r["name"])
			s["seconds"] = float(r["seconds"])
			pieces[String(s["id"])] = s


# ---- the others are silent ------------------------------------------------------------------------------------------

func _director() -> AdaptiveMusicDirector:
	var hud := _ws.hud() if _ws != null and is_instance_valid(_ws) else null
	var d: Variant = hud.get(&"music_director") if hud != null else null
	return d as AdaptiveMusicDirector if d is AdaptiveMusicDirector and is_instance_valid(d) else null


func _silence_others() -> void:
	if _ws.bank != null and is_instance_valid(_ws.bank) and not _ws.bank.music_yields:
		_ws.bank.set_music(&"", 0.8)
		_ws.bank.music_yields = true
	var d := _director()
	if d != null:
		d.yields = true
	var h: Node = _ws.get_parent()
	var rooms: Variant = h.get(&"_audio") if h != null else null
	if rooms is DungeonAudio:
		(rooms as DungeonAudio).music_on = false


# ---- what is happening ----------------------------------------------------------------------------------------------

func tick(dt: float, f: SoundFacts) -> void:
	_clock += dt
	_since_begin += dt
	_others_in -= dt
	if _others_in <= 0.0:
		_others_in = 1.0
		_silence_others()
	_peril = f.peril
	players.tick(dt, f)
	_remember(dt, f)
	_settle(dt, f)
	_take_loaded()
	_move(dt)
	if now.is_empty():
		wait_s = maxf(0.0, wait_s - dt)
		_begin_if_due()
	else:
		_steer()
	for v: Voice in _voices:
		_fade(v, dt)
	_fade_layers(dt)


## News is fresh for a while; a siege that ends, a fight that ends and a fall are news of their own.
func _remember(dt: float, f: SoundFacts) -> void:
	_news_s = maxf(0.0, _news_s - dt)
	if _news_s <= 0.0:
		_news = ""
	if _news_seq == -2:
		_news_seq = f.news_seq                         # what was told before we came is no news
	elif f.news_seq > _news_seq:
		_news_seq = f.news_seq
		if _clock - _news_at >= float(rules.get("news_between_s", 480.0)):     # a land full of news is not a land full of music
			_tell(String((rules.get("news", {}) as Dictionary).get(f.news.trim_prefix("event."), "")))
	if _siege and not f.siege:
		_tell("victory")
	_siege = f.siege
	if _was_down and not f.down:
		_tell("loss")
	_was_down = f.down
	if f.in_fight:
		_fought = true
		_fight_gone = 0.0
	elif _fought:
		_fight_gone += dt


func _tell(what: String) -> void:
	if what != "":
		_news_at = _clock
		_news = what
		_news_s = float(rules.get("news_holds_s", 75.0))
		_played_once = ""


## A state must hold before it counts; a fight is over only when it has been quiet for some seconds.
func _settle(dt: float, f: SoundFacts) -> void:
	var why := ScoreWhy.of(f, _news, players.heard(f), float(rules.get("road_reach_m", 14.0)), float(rules.get("hunted_from", 2.0)))
	var want := String(why["state"])
	if want == state:
		_want = want
		_want_s = 0.0
		reason = String(why["reason"])
		return
	if want != _want:
		_want = want
		_want_s = 0.0
	_want_s += dt
	var hold := float(_rule(want).get("hold_s", 5.0))
	if state in ["fight", "battle"] and not (want in ["fight", "battle", "down"]):
		hold = maxf(hold if hold < 6.0 else 0.0, float(rules.get("fight_leaves_after_s", 4.5)))
	if _want_s < hold:
		return
	var was := state
	state = want
	reason = String(why["reason"])
	_note({"what": "state", "state": state, "was": was, "reason": reason})
	if now.is_empty():
		var first := _draw(_rule(state).get("first_s", [5, 20]), "first")
		var enter := String(_rule(state).get("enter", "end"))
		var danger := enter in ["beat", "bar"]
		wait_s = maxf(first, minf(wait_s, first + 60.0)) if enter == "end" else first      # only what may wait inherits a pause
		if not danger:
			wait_s = maxf(wait_s, float(rules.get("least_between_s", 80.0)) - _since_begin)
			if _fought and not _rule(state).get("once", false):
				wait_s = maxf(wait_s, float(rules.get("after_fight_s", 70.0)) - _fight_gone)
	for id: String in ids_for(state):
		_ask(id)


func _rule(s: String) -> Dictionary:
	return (rules.get("states", {}) as Dictionary).get(s, {}) as Dictionary


## The pieces that fit a state, by the people of the place.
func ids_for(s: String) -> Array[String]:
	var out: Array[String] = []
	for v: Variant in (_rule(s).get("pieces", []) as Array):
		var id := String(v)
		if id.contains("{people}"):
			var who := _ws.facts.people if _ws != null and _ws.facts.people != "" else "hearthfolk"
			id = id.replace("{people}", who)
			if not pieces.has(id):
				id = "home"
		if id.contains("{land}"):
			var land := land_of(_ws.facts.biome) if _ws != null else ""
			id = id.replace("{land}", land) if land != "" and pieces.has(id.replace("{land}", land)) else id.get_slice("@", 0)
		if pieces.has(id):
			out.append(id)
	return out


## Which land's music a biome has (data/music/lands.json by the biome's family); "" the score as it is written.
func land_of(biome: String) -> String:
	if _lands.is_empty():
		var by_family := {}
		var doc: Variant = DataPacks.load_json("music/lands.json")
		for land: String in ((doc as Dictionary).get("lands", {}) as Dictionary) if doc is Dictionary else {}:
			for family: Variant in (((doc as Dictionary)["lands"] as Dictionary)[land] as Dictionary).get("families", []):
				by_family[String(family)] = land
		var index: Variant = DataPacks.load_json("biomes/_index.json")
		for b: Dictionary in ((index as Dictionary).get("biomes", []) as Array) if index is Dictionary else []:
			_lands[String(b["id"])] = String(by_family.get(String(b.get("family", "")), ""))
	return String(_lands.get(biome, ""))


## One number out of [lo, hi], the same for the same seed and the same place in the run.
func _draw(span: Variant, what: String) -> float:
	var a := span as Array
	var u := float(absi(RealmRng.hash_string("score:%d:%d:%s" % [_seed, _n, what])) % 100003) / 100003.0
	return lerpf(float(a[0]), float(a[1]), u)


# ---- the piece ------------------------------------------------------------------------------------------------------

func _begin_if_due() -> void:
	if wait_s > 0.0 or _somebody_sings() and not state in ["fight", "battle"]:
		return
	var ids := ids_for(state)
	if ids.is_empty() or (_rule(state).get("once", false) and _played_once == state):
		return
	var id := ids[int(_draw([0, ids.size()], "which")) % ids.size()]
	if not _streams.has(id):
		_ask(id)
		return                                            # it begins when it is there; nobody waits for it
	_begin(id, 0.0)


## Somebody sings at his work, or is heard from the temple (PeopleVoice): two musics at once never.
func _somebody_sings() -> bool:
	var who := _ws.layer(&"people") if _ws != null else null
	return who != null and who.has_method(&"own_sounds") and bool(who.call(&"own_sounds"))


func _begin(id: String, at: float) -> void:
	now = pieces[id]
	_ending = false
	plan = {}
	_n += 1
	_since_begin = 0.0
	if _rule(state).get("once", false):
		_played_once = state
	_layers.clear()
	for l: Variant in (now.get("layers", []) as Array):
		var on := 1.0 if layer_on(String(l), false) else 0.0
		_layers[String(l)] = [on, on]
	_sound_from(id, at)
	_note({"what": "begin", "piece": id, "state": state, "reason": reason, "layers": _layers.keys().filter(func(l: String) -> bool: return float((_layers[l] as Array)[1]) > 0.0)})
	piece_began.emit(id, state, reason)


## The other voice takes the piece up at `at`; the one that sounded is gone within cut_s.
func _sound_from(id: String, at: float) -> void:
	var old := _voices[_on]
	old.target = 0.0
	old.rate = 1.0 / maxf(0.01, float(rules.get("cut_s", 0.22)))
	_on = 1 - _on
	var v := _voices[_on]
	v.player.stop()
	v.player.stream = _streams[id]
	v.pos = at
	v.target = 1.0
	v.gain = 1.0 if at <= 0.0 else 0.4
	v.rate = 1.0 / 0.03
	var g: Dictionary = rules.get("gain_db", {})
	v.own_db = float(g.get(id.get_slice("@", 0), g.get("_default", -7.0)))
	v.player.volume_db = _db(v)
	_set_layers()
	if not by_hand and v.player.is_inside_tree():
		v.player.play(at)


static func _db(v: Voice) -> float:
	return SILENT if v.gain <= 0.0005 else linear_to_db(v.gain) + v.own_db


## Where the piece stands, in its own seconds.
func at_s() -> float:
	return _voices[_on].pos if not now.is_empty() else 0.0


func _move(dt: float) -> void:
	for v: Voice in _voices:
		if v.target <= 0.0 and v.gain <= 0.0:
			continue
		v.pos += dt
		if not by_hand and v.player.playing:
			var real := v.player.get_playback_position() + AudioServer.get_time_since_last_mix()
			if absf(real - v.pos) > 0.03:
				v.pos = real


func bars() -> Array:
	return now.get("bars_ms", []) as Array


func _bar_s(k: int) -> float:
	var b := bars()
	return float(b[clampi(k, 0, b.size() - 1)]) / 1000.0


## The next bar line, beat, or end of a phrase after `from`, in seconds; -1 when there is none.
func next_line(kind: String, from: float) -> float:
	var b := bars()
	for k in b.size():
		var t := float(b[k]) / 1000.0
		if kind == "beat" and k + 1 < b.size():
			var n := maxi(1, int(now.get("beats_a_bar", 4)))
			for j in n:
				var u := lerpf(t, float(b[k + 1]) / 1000.0, float(j) / n)
				if u > from:
					return u
		elif t > from and (kind != "phrase" or _is_exit(k)):
			return t
	return -1.0


func _is_exit(k: int) -> bool:
	for v: Variant in (now.get("exits", []) as Array):
		if int(v) == k:
			return true
	return false


## Decides and does what falls due while a piece sounds.
func _steer() -> void:
	var here := at_s()
	var id := String(now["id"])
	var fits := id in ids_for(state)
	if fits and String(plan.get("do", "")) != "loop":
		plan = {}
	if fits:
		for l: String in _layers:
			var pair: Array = _layers[l]
			var on := 1.0 if layer_on(l, float(pair[1]) > 0.0) else 0.0
			if float(pair[1]) != on and not _ending:
				var bar := next_line("bar", here - 0.05)
				if bar >= 0.0 and here + LEAD_S >= bar:
					pair[1] = on
					_note({"what": "layer", "piece": id, "layer": l, "on": on > 0.0, "at": bar})
		if now.has("loop") and not _ending:
			plan = {"at": _bar_s(int((now["loop"] as Dictionary)["to"])), "do": "loop"}
	elif plan.is_empty() or String(plan["do"]) == "loop" or String(plan.get("to", "")) != state:
		_plan_leave(here)
	if not plan.is_empty() and here + LEAD_S >= float(plan["at"]):
		_do(plan.duplicate())
	if not now.is_empty() and at_s() >= float(now["seconds"]) - 0.02:
		_end("its end")


## Whether a layer is to sound now: the state asks for it, or the fight is as bad as `layers_from` says (to leave again it
## must be `layers_back` better, so that one blow does not take it out and in).
func layer_on(l: String, is_on: bool) -> bool:
	var r := _rule(state)
	if l in (r.get("layers", []) as Array):
		return true
	var from := float((r.get("layers_from", {}) as Dictionary).get(l, 2.0))
	return _peril >= from - (float(rules.get("layers_back", 0.12)) if is_on else 0.0)


func _plan_leave(here: float) -> void:
	var r := _rule(state)
	var enter := String(r.get("enter", "end"))
	plan = {}
	if enter in ["beat", "bar"] and not (_ending and enter == "bar"):
		var t := next_line(enter, here)
		if t >= 0.0:
			plan = {"at": t, "do": "cut" if not ids_for(state).is_empty() else "stop", "to": state}
	elif now.has("loop"):
		if not _ending:
			plan = {"at": next_line("bar", here), "do": "ending", "to": state}
	elif enter == "phrase":
		var t := next_line("phrase", here + 0.5)
		if t >= 0.0 and t < _bar_s(bars().size() - 1) - 0.1:
			plan = {"at": t, "do": "stop", "to": state}
	if plan.is_empty():
		plan = {"at": 1e9, "do": "stop", "to": state}     # it is played to its end


func _do(p: Dictionary) -> void:
	var id := String(now["id"])
	match String(p["do"]):
		"loop":
			plan = {}
			_sound_from(id, _bar_s(int((now["loop"] as Dictionary)["from"])))
			_note({"what": "loop", "piece": id, "at": p["at"]})
		"ending":
			plan = {}
			_ending = true
			_sound_from(id, _bar_s(int((now["loop"] as Dictionary)["end"])))
			_note({"what": "ending", "piece": id, "at": p["at"]})
		"cut":
			var ids := ids_for(state)
			if not ids.is_empty() and _streams.has(ids[0]):
				piece_ended.emit(id, "cut")
				_note({"what": "cut", "piece": id, "at": p["at"]})
				_begin(ids[0], 0.0)
			else:                                          # not loaded yet: silence is better than late music over it
				_stop("cut")
				wait_s = 0.0
		"stop":
			_stop("a phrase's end")


## Falls silent at a phrase's end: the last chord rings out, nothing more is played.
func _stop(how: String) -> void:
	var v := _voices[_on]
	v.target = 0.0
	v.rate = 1.0 / float(rules.get("ring_s", 1.6))
	_end(how)


func _end(how: String) -> void:
	var id := String(now["id"])
	if how == "its end":
		_voices[_on].gain = 0.0
		_voices[_on].target = 0.0
		_voices[_on].player.volume_db = SILENT
		_voices[_on].player.stop()
	_note({"what": "end", "piece": id, "how": how, "at": at_s()})
	piece_ended.emit(id, how)
	now = {}
	plan = {}
	_ending = false
	var r := _rule(state)
	if how == "its end" and id in ids_for(state):
		wait_s = _draw(r.get("pause_s", [200, 400]), "pause")
	else:
		wait_s = _draw(r.get("first_s", [5, 20]), "first")
		if String(r.get("enter", "end")) != "beat":
			wait_s = maxf(wait_s, float(rules.get("ring_s", 1.6)) + 0.5 if r.get("once", false) or String(r.get("enter", "")) == "phrase" else float(rules.get("least_between_s", 80.0)))
	if _fought and _fight_gone < float(rules.get("after_fight_s", 70.0)) and not (state in ["fight", "battle"]) and not r.get("once", false):
		wait_s = maxf(wait_s, float(rules.get("after_fight_s", 70.0)) - _fight_gone)


func _fade(v: Voice, dt: float) -> void:
	if v.gain == v.target:
		if v.gain <= 0.0 and v.player.playing:
			v.player.stop()
		return
	v.gain = move_toward(v.gain, v.target, dt * v.rate)
	v.player.volume_db = _db(v)


func _fade_layers(dt: float) -> void:
	var moved := false
	for l: String in _layers:
		var pair: Array = _layers[l]
		if pair[0] != pair[1]:
			pair[0] = move_toward(float(pair[0]), float(pair[1]), dt / float(rules.get("layer_s", 0.12)))
			moved = true
	if moved:
		_set_layers()


func _set_layers() -> void:
	var s := _voices[_on].player.stream as AudioStreamSynchronized
	if s == null:
		return
	var k := 1
	for l: Variant in (now.get("layers", []) as Array):
		s.set_sync_stream_volume(k, linear_to_db(maxf(0.0001, float((_layers.get(String(l), [0.0]) as Array)[0]))))
		k += 1


# ---- loading --------------------------------------------------------------------------------------------------------

func _paths(id: String) -> Array[String]:
	var p: Dictionary = pieces.get(id, {})
	var out: Array[String] = []
	if not p.is_empty():
		out.append(FOLDER % String(p["name"]))
		for l: Variant in (p.get("layers", []) as Array):
			out.append(FOLDER % ("%s_%s" % [p["name"], l]))
	return out


## Asks the engine for a piece's files; _take_loaded picks them up in a later frame.
func _ask(id: String) -> void:
	if _streams.has(id) or _asked.has(id):
		return
	var paths := _paths(id)
	for p: String in paths:
		if not ResourceLoader.exists(p):
			return
	if paths.is_empty():
		return
	for p: String in paths:
		ResourceLoader.load_threaded_request(p)
	_asked[id] = true


func _take_loaded() -> void:
	for id: String in _asked.keys():
		var paths := _paths(id)
		var ready_ := true
		for p: String in paths:
			ready_ = ready_ and ResourceLoader.load_threaded_get_status(p) == ResourceLoader.THREAD_LOAD_LOADED
		if not ready_:
			continue
		var got: Array[AudioStream] = []
		for p: String in paths:
			got.append(ResourceLoader.load_threaded_get(p) as AudioStream)
		_asked.erase(id)
		if got.size() == 1:
			_streams[id] = got[0]
		else:
			var s := AudioStreamSynchronized.new()
			s.stream_count = got.size()
			for k in got.size():
				s.set_sync_stream(k, got[k])
			_streams[id] = s


# ---- for the gauge and the tests ------------------------------------------------------------------------------------

func _note(d: Dictionary) -> void:
	d["t"] = snappedf(_clock, 0.01)
	log_.append(d)
	if log_.size() > 256:
		log_.pop_front()


## Whether the score itself is to be heard, its last chord too.
func sounding() -> bool:
	return not now.is_empty() or _voices.any(func(v: Voice) -> bool: return v.gain > 0.0316)


## How many musics are to be heard now: a voice that fades for a cut counts while it is above -30 dB.
func heard_count() -> int:
	var n := 1 if players.sounding() else 0
	for v: Voice in _voices:
		if v.gain > 0.0316:
			n += 1
	return n


func row() -> Dictionary:
	return {"state": state, "reason": reason, "piece": String(now.get("id", "")), "at": snappedf(at_s(), 0.01), "wait_s": snappedf(wait_s, 0.1),
		"ending": _ending, "players": players.row()}
