class_name FolkVoices
extends Node
## The people's own voices (lane AU): under a bark that is read stands a short mutter without words, in the voice of the
## speaker's people, throat, age and mood; the small talk of a few who stand together is the same voices. A layer of
## WorldSound. data/audio/voices.json says how each people speaks and how it is let speak; the sounds are vo_<people>_
## <throat>.ogg with their takes in audio/voice_sounds.json, made beforehand by tools/audio_synth/voices.py.
##
##   utter()  a line somebody says: true when it is voiced. Who: {id or key (a name), people, sex, age,
##            mood, node}, what is not known left out
##   chat()   the same without a line, for people who stand together
##
## One person has one throat and one pitch for good (`throat_of`, `pitch_of`: from the person's number alone). Never over
## speech to the player: while a talk is open nobody mutters, and who mutters falls silent. On the Voice bus, for its slider;
## the mix desk is told (`sounding`) that this is no speech to make room for. Only the peoples about him are loaded, by the
## loader's threads; what is not there yet is not said. Words are shown by whoever shows them: nothing here writes a caption.

const DATA := "audio/voices.json"
const MANIFEST := "res://audio/voice_sounds.json"
const FOLDER := "res://audio/sfx/%s.ogg"
const HOME := "hearthfolk"
const LOG_MAX := 200


class Mouth extends RefCounted:
	var player: AudioStreamPlayer3D
	var left := 0.0                       # seconds the take still has; 0 silent
	var gain := 0.0
	var ends := false                     # it is to be silent soon
	var id := 0
	var node: WeakRef = null
	var db := 0.0


var ws: WorldSound = null
var cfg: Dictionary = {}                  # voices.json "play"
var doc: Dictionary = {}
var throats: Dictionary = {}              # people -> Array of the manifest's rows ("voice" with its name)
var said: Array[Dictionary] = []          # newest last (tests, the gauge): {t, id, name, take, pitch, pos, why}
var refused := {"speech": 0, "far": 0, "full": 0, "unread": 0, "same": 0, "own": 0, "off": 0}
var now := 0.0
var mouths: Array[Mouth] = []
var _streams: Dictionary = {}             # file's name -> AudioStream
var _asked: Dictionary = {}               # file's name -> true while a thread reads it
var _kept: Array[String] = []             # peoples loaded, the last one wanted first
var _spoken: Dictionary = {}              # "name:take" -> when
var _facts := SoundFacts.new(0)
var _ended := -100.0
var _look := 0.0
var _gate: WeakRef = null
var _bubble: WeakRef = null


func setup(p_ws: WorldSound) -> void:
	ws = p_ws
	_facts = ws.facts
	var d: Variant = DataPacks.load_json(DATA)
	read(d if d is Dictionary else {}, JSON.parse_string(FileAccess.get_file_as_string(MANIFEST)))
	AudioBuses.need([SoundBank.BUS_VOICE])
	for i in int(cfg.get("at_once", 2)):
		var m := Mouth.new()
		m.player = AudioStreamPlayer3D.new()
		m.player.name = "Mouth%d" % i
		m.player.bus = SoundBank.BUS_VOICE
		m.player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		m.player.unit_size = float(cfg.get("unit_m", 2.4))
		m.player.max_distance = float(cfg.get("reach_m", 15.0))
		m.player.volume_db = -80.0
		add_child(m.player)
		mouths.append(m)
	_take_bank()


func read(p_doc: Dictionary, manifest: Variant) -> void:
	doc = p_doc
	cfg = doc.get("play", {})
	throats.clear()
	if not (manifest is Dictionary):
		return
	for r: Dictionary in (manifest as Dictionary).get("sounds", []):
		var v: Dictionary = (r["voice"] as Dictionary).duplicate()
		v["name"] = String(r["name"])
		(throats.get_or_add(String(v["people"]), []) as Array).append(v)


func _take_bank() -> void:
	if ws.bank != null and is_instance_valid(ws.bank) and not ws.bank.bark_fn.is_valid():
		ws.bank.bark_fn = _old_bark


func _exit_tree() -> void:
	for n: String in _asked:                              # a thread that still reads is waited for, or it leaks
		ResourceLoader.load_threaded_get(FOLDER % n)
	_asked.clear()
	if ws != null and is_instance_valid(ws.bank) and ws.bank.bark_fn == _old_bark:
		ws.bank.bark_fn = Callable()
	var g: Object = _gate.get_ref() if _gate != null else null
	if g != null and g.is_connected(&"said", _on_gate):
		g.disconnect(&"said", _on_gate)
	var b: Object = _bubble.get_ref() if _bubble != null else null
	if b != null and b.is_connected(&"bark_shown", _on_inn):
		b.disconnect(&"bark_shown", _on_inn)


# ---- who speaks how -------------------------------------------------------------------------------------------------

## The people whose voices a culture speaks with: its own, else the one its row names ("like"), else the home valley's.
func people_of(culture: String) -> String:
	if throats.has(culture):
		return culture
	var like := String(((doc.get("peoples", {}) as Dictionary).get(culture, {}) as Dictionary).get("like", HOME))
	return like if throats.has(like) else HOME


static func _mix(id: int, salt: int) -> int:
	return absi(RealmRng.hash_string("voice:%d:%d" % [id, salt]))


## The throat of person `id`: of the right people, sex and age, always the same.
func throat_of(id: int, people: String, sex: String, age: String) -> Dictionary:
	var a := "child" if age in ["child", "infant", "teen"] else ("elder" if age in ["elder", "old"] else "adult")
	var fit: Array = []
	for v: Dictionary in throats.get(people_of(people), []):
		if String(v["age"]) == a and (a == "child" or String(v["sex"]) == (sex if sex in ["m", "f"] else ("f" if _mix(id, 3) % 2 == 0 else "m"))):
			fit.append(v)
	return fit[_mix(id, 1) % fit.size()] if not fit.is_empty() else {}


## Two with the same throat are still two people: each a little higher or lower, for good.
func pitch_of(id: int) -> float:
	return 1.0 + float(cfg.get("own_pitch", 0.055)) * (float(_mix(id, 2) % 1001) / 500.0 - 1.0)


## What the line sounds like it is: called out, asked, cross, glad, low, or only said.
func mood_of(line: String, feeling: float, urgent: bool) -> String:
	if urgent:
		return "call"
	if line.strip_edges().ends_with("?"):
		return "ask"
	if feeling <= float(cfg.get("mood_low", -35)):
		return "cross" if line.contains("!") else "low"
	if feeling >= float(cfg.get("mood_high", 40)) or line.contains("!"):
		return "glad"
	return "talk"


## How many syllables a line has, about: runs of vowels.
static func syllables(line: String) -> int:
	var n := 0
	var was := false
	for c in line.to_lower():
		var v := "aeiouy".contains(c)
		n += 1 if v and not was else 0
		was = v
	return n


## The take of throat `v` for a mood and a length: the nearest in length of those not said within again_s; -1 none.
func take_for(v: Dictionary, mood: String, syl: int) -> int:
	var best := -1
	var least := INF
	var takes: Array = v["takes"]
	for round_ in 2:
		for i in takes.size():
			var t: Dictionary = takes[i]
			if String(t["mood"]) != (mood if round_ == 0 else "talk"):
				continue
			var since := now - float(_spoken.get("%s:%d" % [v["name"], i], -1e6))
			if since < float(cfg.get("again_s", 25.0)):
				continue
			var off := absf(float(t["syl"]) - syl) - minf(since, 600.0) * 0.001
			if off < least:
				least = off
				best = i
		if best >= 0:
			break
	return best


# ---- speaking -------------------------------------------------------------------------------------------------------

func utter(who: Dictionary, line: String, at: Vector3, urgent := false) -> bool:
	if not urgent and passing() == "off":                 # the words over his head say it; a cry of danger is still heard
		refused["off"] += 1
		return false
	return _say(who, mood_of(line, float(who.get("mood", 0.0)), urgent), clampi(roundi(syllables(line) * float(cfg.get("part", 0.55))), 2, int(cfg.get("most", 8))), at, "bark", urgent)


## What the player wants of made-up voices in passing: "off", "few" or "many" (audio.passing_voices).
func passing() -> String:
	return ws.bank.passing_voices(_facts.slot) if ws != null and is_instance_valid(ws.bank) else "off"


func chat(who: Dictionary, at: Vector3) -> bool:
	if passing() == "off":
		refused["off"] += 1
		return false
	if now - _ended < float(cfg.get("rest_s", 1.2)):
		return false
	var n := _mix(int(who.get("id", 0)), int(now * 10.0))
	return _say(who, "ask" if n % 7 == 0 else mood_of("", float(who.get("mood", 0.0)), false), 2 + n % 5, at, "chat", false)


func _say(who: Dictionary, mood: String, syl: int, at: Vector3, why: String, urgent: bool) -> bool:
	if _facts.talking:
		refused["speech"] += 1
		return false
	if not at.is_finite() or at.distance_to(_facts.pos) > float(cfg.get("reach_m", 15.0)):
		refused["far"] += 1
		return false
	var id := int(who.get("id", _name_id(String(who["key"])) if who.has("key") else 0))
	var free: Mouth = null
	for m: Mouth in mouths:
		if m.left > 0.0 and m.id == id:                   # nobody speaks over himself
			refused["own"] += 1
			return false
		if m.left <= 0.0 and free == null:
			free = m
	if free == null and urgent:
		free = mouths[0]
	if free == null:
		refused["full"] += 1
		return false
	var people := people_of(String(who.get("people", HOME)))
	var v := throat_of(id, people, String(who.get("sex", "")), String(who.get("age", "adult")))
	if v.is_empty() or not _streams.has(v["name"]):
		_want(people)
		refused["unread"] += 1
		return false
	var i := take_for(v, mood, syl)
	if i < 0:
		refused["same"] += 1
		return false
	var t: Dictionary = (v["takes"] as Array)[i]
	var pitch := pitch_of(id)
	_spoken["%s:%d" % [v["name"], i]] = now
	free.id = id
	free.node = who.get("node") as WeakRef
	free.left = float(t["s"]) / pitch
	free.gain = 1.0
	free.ends = false
	free.db = float(cfg.get("db", -6.0)) + float(cfg.get("night_db", -5.0)) * (_facts.night if not urgent else 0.0)
	var p := free.player
	p.stop()
	p.stream = _streams[v["name"]]
	p.pitch_scale = pitch
	p.volume_db = free.db
	if p.is_inside_tree():
		p.global_position = at
		var desk := ws.layer(&"mix") if ws != null else null
		if desk != null:
			desk.call(&"reach_ear", p)                     # a wall between: duller and softer
			free.db = p.volume_db
		p.play(float(t["at"]))
	said.append({"t": now, "id": id, "name": v["name"], "take": i, "mood": t["mood"], "syl": int(t["syl"]), "s": free.left, "pitch": pitch, "pos": at, "why": why})
	if said.size() > LOG_MAX:
		said = said.slice(LOG_MAX / 2)
	if ws != null and ws.bank != null and is_instance_valid(ws.bank):
		ws.bank.sound_played.emit({"ok": true, "mode": &"3d", "cue": StringName(v["name"]), "resolved_name": StringName(v["name"]), "source": "disk", "path": FOLDER % v["name"],
			"bus": SoundBank.BUS_VOICE, "pos": at, "slot": _facts.slot, "playing": p.playing, "caption_emitted": false})
	return true


## Somebody mutters now: the mix desk does not take it for speech to the player.
func sounding() -> bool:
	for m: Mouth in mouths:
		if m.left > 0.0:
			return true
	return false


func _active_mouth_count() -> int:
	var n := 0
	for m: Mouth in mouths:
		if m.left > 0.0:
			n += 1
	return n


func _conductor() -> VoiceConductor:
	return ws.conductor if ws != null else null


## Ambient-paced utterance (Playtest 3 item E): runs through VoiceConductor so rapid tavern/town barks never pile up
## into simultaneous overlapping gibberish, while urgent calls (priority >= 80) still break through cleanly.
func _ambient_utter(who: Dictionary, line: String, at: Vector3, urgent := false) -> bool:
	var vc := _conductor()
	if vc != null:
		if vc.now_s < now:
			vc.now_s = now
		var spk: Variant = who.get("id", who.get("key", ""))
		if not vc.may_speak(spk, _active_mouth_count(), urgent):
			refused["full"] += 1
			return false
		if not utter(who, line, at, urgent):          # too far, not loaded yet: the turn is still free
			return false
		vc.spoke(spk)
		return true
	return utter(who, line, at, urgent)


func tick(dt: float, f: SoundFacts) -> void:
	_facts = f
	if f.paused:
		return
	now += dt
	var vc := _conductor()
	if vc != null:
		vc.set_talking(f.talking)
		if vc.now_s < now:
			vc.now_s = now
	var busy_talk := f.talking or (vc != null and vc.dialogue_busy())
	for m: Mouth in mouths:
		if m.left <= 0.0:
			continue
		m.left -= dt
		if busy_talk:                                     # his words come first
			m.ends = true
		if m.ends:
			m.gain = move_toward(m.gain, 0.0, dt / maxf(float(cfg.get("fade_s", 0.12)), 0.01))
			m.player.volume_db = linear_to_db(maxf(m.gain, 0.0001)) + m.db
		if m.left <= 0.0 or m.gain <= 0.0:                # (the file has silence after a take: a late frame is not heard)
			m.left = 0.0
			m.player.stop()
			_ended = now
			continue
		var n := m.node.get_ref() as Node3D if m.node != null else null
		if n != null and n.is_inside_tree():
			m.player.global_position = n.global_position + Vector3.UP * float(cfg.get("head_m", 1.55))
	_look -= dt
	if _look <= 0.0:
		_look = 1.0
		_want(people_of(f.people if f.people != "" else HOME))
		_listen()
	if not _asked.is_empty():
		_collect()


# ---- loading: the peoples about him ---------------------------------------------------------------------------------

func _want(people: String) -> void:
	if not _kept.is_empty() and _kept[0] == people:
		return
	_kept.erase(people)
	_kept.push_front(people)
	while _kept.size() > maxi(1, int(cfg.get("keep", 2))):
		for v: Dictionary in throats.get(_kept.pop_back(), []):
			_streams.erase(v["name"])
	for v: Dictionary in throats.get(people, []):
		var n := String(v["name"])
		if not _streams.has(n) and not _asked.has(n) and ResourceLoader.exists(FOLDER % n) and ResourceLoader.load_threaded_request(FOLDER % n, "AudioStream") == OK:
			_asked[n] = true


## One file a frame.
func _collect() -> void:
	for n: String in _asked:
		if ResourceLoader.load_threaded_get_status(FOLDER % n) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var s := ResourceLoader.load_threaded_get(FOLDER % n) as AudioStream
		_asked.erase(n)
		if s != null and _kept.has(_people_in(n)):
			_streams[n] = s
		return


func _people_in(file: String) -> String:
	for p: String in throats:
		if file.begins_with("vo_%s_" % p):
			return p
	return ""


# ---- who says something ---------------------------------------------------------------------------------------------

## The valley's one door for barks and the inn's: found by looking, once a second, since both come after this node.
func _listen() -> void:
	_take_bank()
	var ai := _director()
	var g: Variant = ai.get(&"gate") if ai != null else null
	if g is Object and is_instance_valid(g) and not (g as Object).is_connected(&"said", _on_gate):
		(g as Object).connect(&"said", _on_gate)
		_gate = weakref(g)
	var h := ws.get_parent() if ws != null else null
	var b: Variant = h.get(&"bubble") if h != null else null
	if b is Object and is_instance_valid(b) and (b as Object).has_signal(&"bark_shown") and not (b as Object).is_connected(&"bark_shown", _on_inn):
		(b as Object).connect(&"bark_shown", _on_inn)
		_bubble = weakref(b)


func _director() -> AiDirector:
	var h: Node = ws.host if ws != null and ws.host != null and is_instance_valid(ws.host) else null
	var ai: Variant = h.get(&"ai_director") if h != null else null
	return ai as AiDirector if ai is AiDirector and is_instance_valid(ai) else null


func _on_gate(speaker: String, line: String, opts: Dictionary) -> void:
	var at: Vector3 = opts.get("speaker_pos", Vector3.INF)
	var who := find(speaker)
	if opts.get("head_node") is Node3D:
		who["node"] = weakref(opts["head_node"])
	_ambient_utter(who, line, at + Vector3.UP * float(cfg.get("head_m", 1.55)), int(opts.get("priority", AmbientBarkGate.PRIORITY_BARK)) >= AmbientBarkGate.PRIORITY_COMBAT)


## Who bears that name: a resident, somebody of a settlement, somebody on the road; else a voice from the name alone.
func find(speaker: String) -> Dictionary:
	var ai := _director()
	if ai != null and ai.residents != null and is_instance_valid(ai.residents):
		for a: ValleyResidents.Agent in ai.residents.agents:
			if a.speaker == speaker:
				return who_of(a)
	var crowd := SettlementTalk.crowd_of(ws.host) if ws != null and ws.host != null and is_instance_valid(ws.host) else null
	if crowd != null:
		for tw: SettlementCrowd.Town in crowd.towns:
			if tw.live:
				for a: SettlementCrowd.Agent in tw.agents:
					if a.name == speaker:
						return who_of(a)
	if ai != null and ai.traffic != null and is_instance_valid(ai.traffic):
		for g: RoadTraffic.Group in ai.traffic.groups:
			if not g.names.is_empty() and g.names[0] == speaker:
				var p := ai.traffic._look_person(g, 0)
				return {"id": _name_id(speaker), "people": String(ai.traffic.culture), "sex": String(p.get("sex", "")), "age": "adult"}
	return {"id": _name_id(speaker)}


static func _name_id(speaker: String) -> int:
	return absi(RealmRng.hash_string(speaker)) & 0x3FFFFFFF


## What a resident of the valley or of a settlement is, for the voice.
func who_of(a: Object) -> Dictionary:
	var out := {"id": int(a.get(&"eid")), "people": HOME, "sex": "", "age": "adult", "mood": 0.0}
	if a is SettlementCrowd.Agent:
		var s := a as SettlementCrowd.Agent
		out["sex"] = String(s.r.get("sex", "m"))
		out["age"] = s.age
		if s.town != null:
			out["people"] = String(s.town.rec.get("culture", HOME))
		if s.rig != null:
			out["node"] = weakref(s.rig)
	elif a is ValleyResidents.Agent:
		var r := a as ValleyResidents.Agent
		var look: Dictionary = r.person.get("look", {})
		out["sex"] = String(look.get("sex", "m"))
		out["age"] = String(look.get("age_band", "adult"))
		var ai := _director()
		if ai != null and ai.residents != null and is_instance_valid(ai.residents):
			out["people"] = _facts.people if _facts.people != "" else String(ai.residents.culture)
			if ai.residents.mood_of.is_valid():
				out["mood"] = float(ai.residents.mood_of.call(r.key))
		if r.rig != null:
			out["node"] = weakref(r.rig)
	return out


func _on_inn(sid: int, text: String, priority: int, at: Vector3) -> void:
	var line := BarkLabel.spoken(text)
	var b: Object = _bubble.get_ref() if _bubble != null else null
	if line == "" or b == null:
		return
	var store := b.get(&"store") as PersonStore
	var who := {"id": sid}
	if store != null and store.persons.has(sid):
		var p: Dictionary = store.persons[sid]
		who["sex"] = ["f", "m", ""][clampi(int(p.get("sex", 2)), 0, 2)]
		who["mood"] = float(p.get("mood", 0))
		who["age"] = String((store.extra.get(sid, {}) as Dictionary).get("age_band", "adult"))
	var n: Variant = (b.get(&"npcs") as Dictionary).get(sid)
	if n is Node3D and is_instance_valid(n):
		who["node"] = weakref(n)
	_ambient_utter(who, line, at, priority >= 80)


## The lines of MaterialAudio, which the bank made by formula in the frame that asked. False: not voiced here.
func _old_bark(speaker: String, profile: String, line: String, _slot: int) -> bool:
	var who: Dictionary = ((doc.get("formerly", {}) as Dictionary).get(profile, {}) as Dictionary).duplicate()
	who["id"] = _name_id(speaker)
	who["people"] = _facts.people if _facts.people != "" else HOME
	who.erase("mood")
	return utter(who, line, _facts.pos + Vector3.UP * 1.5)


## For the gauge.
func row() -> Dictionary:
	return {"mutters": sounding(), "kept": _kept.duplicate(), "loaded": _streams.size(), "said": said.size(), "refused": refused}
