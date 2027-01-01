extends Node
## The people of the world as they are heard (cloud AU): steps by ground and weight, blows by what was struck, doors,
## tools in the rhythm of the hands that use them, talk and crowds by number, bells, horns and drums. A layer of
## WorldSound: `setup(ws)`, `tick(dt, facts)`. What it plays and when is data/audio/people.json; the sounds are
## game/audio/people_sounds.json, made by tools/audio_synth/people_sounds.py.
##
##   answer()   WorldAudioBridge asks here first for a step or a blow; {} = no answer, the old cue plays.
##   hear()     WorldSound.tell: somebody says that something befell (a wedding, a funeral, a shut door): one line at the place.
##   the rest   is found by looking: PeopleEars reads the valley, this file decides.
##
## Near sounds go through the SoundBank's pool, so the mix desk weighs them as any other; what carries far (bells,
## horns, drums) and the loops have players of their own. Never more than `voices` at once. Files are read by the
## loader's threads and handed to the bank; what is not read yet is not played, so nothing is ever read here.

const DATA := "audio/people.json"
const MANIFEST := "res://audio/people_sounds.json"
const EARS_HZ := 5.0
const FAR_PLAYERS := 4
const BELL_PLAYERS := 4
const SAID_MAX := 600

var ws: WorldSound = null
var bank: SoundBank = null
var cfg: Dictionary = {}
var ears := PeopleEars.new()
var now := 0.0
var facts := SoundFacts.new(0)
var said: Array[Dictionary] = []           # what was played, newest last (tests, the gauge): {t, cls, base, cue, pos, db, pitch, key}
var refused := {"voices": 0, "gap": 0, "far": 0, "max": 0, "unread": 0, "talk": 0}
var captions: Array[Dictionary] = []       # {t, key, text}
var ground_fn := Callable()                # (at: Vector3) -> [surface, material, metres above the land]; null: the valley's
var ears_off := false                      # a test fills `ears` itself

var _streams: Dictionary = {}              # cue -> AudioStream
var _variants: Dictionary = {}             # base -> Array[String]
var _asked: Dictionary = {}                # path -> cue, with the loader now
var _ask: Array[String] = []               # cues still to be asked for
var _loops_of: Dictionary = {}             # cue -> true: it is a loop
var _last: Dictionary = {}                 # base -> [last cue, the one before]
var _gap: Dictionary = {}                  # key -> when it last sounded
var _live: Array[Dictionary] = []          # what sounds now: {until, prio, cls, index, stream, player}
var _queue: Array[Dictionary] = []         # what is on its way: {at, cls, base, pos, opt}
var _far: Array[AudioStreamPlayer3D] = []
var _far_till: PackedFloat64Array = []     # when each of them has done
var _loops: Array[Dictionary] = []         # {player, cue, db, want, want_db, lin}
var _n := 0
var _begun := 0                            # sounds begun in this frame
var _wait := 0.0
var _half: Dictionary = {}                 # who -> the half cycle of his gait he was in
var _hand: Dictionary = {}                 # who -> [pose, time in it]
var _sat: Dictionary = {}                  # who, near him -> whether they sat at the last look
var _bouts: Dictionary = {}                # workplace -> when its next bout begins
var _throat: Dictionary = {}               # throat's number -> when it last spoke
var _voice_at := 0.0
var _hour := -1
var _state: Dictionary = {}                # siege, burning ... as last seen
var _rung: Dictionary = {}                 # pattern -> when
var _host_at: Dictionary = {}              # host -> {horn, drum}
var _clash_at := 0.0
var _said_caption: Dictionary = {}
var _caption_at := -100.0
var _was_place: StringName = &""
var _was_kind := ""
var _swing := -1                           # the hero's swing that has already struck something
var _hero_blow := -10.0
var _murmurs: Array[Dictionary] = []       # near and afar: the entries of _loops that are a murmur's: {.., who, near}
var _trade := ""                           # whose work is heard now: "hand:<eid>" or "house:<id>", "" nobody's
var _was_talking := false
var singer := -1                           # eid of who sang last at his work
var _own_people := ""                      # whose song and rite are read
var _own_cues: Array[String] = []
var _own_at: Dictionary = {}               # song, rite -> not before
var _own_until := 0.0


func setup(p_ws: WorldSound) -> void:
	ws = p_ws
	bank = ws.bank
	var doc: Variant = DataRoot.load_json(DATA)
	cfg = doc if doc is Dictionary else {}
	if bank != null:
		bank.add_manifest(MANIFEST)
		bank.ask_fn = own_hands
	_read_manifest()
	for i in FAR_PLAYERS + BELL_PLAYERS:
		_far.append(_player("%s_%d" % ["Far" if i < FAR_PLAYERS else "Bell", i], SoundBank.BUS_SFX))
		_far_till.append(0.0)
	for i in 3:                                       # a murmur near, what befalls, a murmur afar
		_loops.append({"player": _player("Loop_%d" % i, SoundBank.BUS_AMBIENCE), "cue": "", "db": -80.0, "want": "", "want_db": -80.0, "lin": 0.0, "top": 0.05, "who": null, "near": 1.0})
	_murmurs = [_loops[0], _loops[2]]
	if ws.bridge != null:
		ws.bridge.people = self


func _exit_tree() -> void:
	for path: String in _asked:                        # what the loader still holds for us is taken, or it stays for good
		ResourceLoader.load_threaded_get(path)
	_asked.clear()
	if is_instance_valid(bank) and bank.ask_fn == own_hands:
		bank.ask_fn = Callable()
	if ws != null and is_instance_valid(ws.bridge) and ws.bridge.people == self:
		ws.bridge.people = null


func _player(n: String, bus: StringName) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = n
	p.bus = bus
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	add_child(p)
	return p


func _read_manifest() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	for row: Dictionary in (doc as Dictionary)["sounds"]:
		var cue := String(row["name"])
		var base := cue.left(cue.rfind("_")) if cue.get_slice("_", cue.get_slice_count("_") - 1).is_valid_int() and String(row["kind"]) != "loop" else cue
		if not _variants.has(base):
			_variants[base] = [] as Array[String]
		(_variants[base] as Array[String]).append(cue)
		if String(row["kind"]) == "loop":
			_loops_of[cue] = true
		_ask.append(cue)
	# What a fight or a step needs first comes first.
	_ask.sort_custom(func(a: String, b: String) -> bool: return _first(a) < _first(b) or (_first(a) == _first(b) and a < b))


static func _first(cue: String) -> int:
	return 0 if cue.begins_with("pe_hit") or cue.begins_with("pe_weight") or cue.begins_with("pe_murmur") else (1 if cue.begins_with("pe_step") or cue.begins_with("pe_land") or cue.begins_with("pe_run") or cue.begins_with("pe_pull") else 2)


# ------------------------------------------------------------------ the files, on the loader's threads

func _load_some() -> void:
	for path: String in _asked.keys():
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		var cue: String = _asked[path]
		_asked.erase(path)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_take(cue, path, ResourceLoader.load_threaded_get(path) as AudioStream)
	while _asked.size() < int(cfg.get("loading_at_once", 6)) and not _ask.is_empty():
		var cue: String = _ask.pop_front()
		var path := file_of(cue)
		if ResourceLoader.exists(path) and ResourceLoader.load_threaded_request(path, "AudioStream") == OK:
			_asked[path] = cue


func _take(cue: String, path: String, st: AudioStream) -> void:
	if st == null:
		return
	if st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = _loops_of.has(cue)
	_streams[cue] = st
	if bank != null:
		bank.lend(StringName(cue), st, path, "loop" if _loops_of.has(cue) else "sfx")


## What was written as a score lies with the music.
static func file_of(cue: String) -> String:
	return ("res://audio/music/%s.ogg" if cue.begins_with("sc_") else "res://audio/sfx/%s.ogg") % cue


func is_loaded() -> bool:
	return _ask.is_empty() and _asked.is_empty()


## Tests and tools: everything at once, here and now.
func load_all() -> void:
	for cue: String in _asked.values():
		_ask.append(cue)
	_asked.clear()
	for cue: String in _ask:
		var path := file_of(cue)
		_take(cue, path, load(path) as AudioStream if ResourceLoader.exists(path) else AudioStreamOggVorbis.load_from_file(path))
	_ask.clear()


# ------------------------------------------------------------------ playing

func _cls(c: StringName) -> Dictionary:
	return (cfg.get("classes", {}) as Dictionary).get(String(c), {})


func _u(tag: String) -> float:
	_n += 1
	return RealmRng.draw_f01(ws.seed_val if ws != null else 1, facts.slot, RealmRng.STREAM_CNT_TEXT, RealmRng.hash_string(tag), _n)


func _between(tag: String, span: Array) -> float:
	return lerpf(float(span[0]), float(span[1]), _u(tag))


func has_base(base: String) -> bool:
	return _variants.has(base) and _streams.has(String((_variants[base] as Array)[0]))


## A variant of `base` that is neither of the last two (of three or more; of two, not the last).
func pick(base: String) -> String:
	var list: Array = _variants.get(base, [])
	var ready: Array[String] = []
	for c: String in list:
		if _streams.has(c):
			ready.append(c)
	if ready.is_empty():
		return ""
	var last: Array = _last.get(base, ["", ""])
	var free: Array[String] = []
	for c: String in ready:
		if c != last[0] and (c != last[1] or ready.size() < 4):
			free.append(c)
	if free.is_empty():
		free = ready
	var cue := free[mini(int(_u(base) * free.size()), free.size() - 1)]
	_last[base] = [cue, last[0]]
	return cue


## Plays one of `base`'s variants as class `c` at `pos`. opt: db, pitch, key (what must not repeat within the class's
## gap), reach, cue (this very one), slot, now (its way through the air is already behind it). Answers the bank's kind of
## receipt; {"ok": false} when it is not to be heard.
func play(c: StringName, base: String, pos: Vector3, opt := {}) -> Dictionary:
	if facts.talking and String(c) in (_town_cfg().get("not_under_a_talk", []) as Array):
		refused["talk"] += 1
		return _none(base, pos)
	var k := _cls(c)
	var d := facts.pos.distance_to(pos)
	var reach := float(opt.get("reach", k.get("reach", 24.0)))
	if d > reach:
		refused["far"] += 1
		return _none(base, pos)
	var key := "%s:%s" % [c, opt.get("key", base)]
	var gap := float(k.get("gap_s", 0.1))
	if not opt.has("now"):
		if now - float(_gap.get(key, -1000.0)) < gap:
			refused["gap"] += 1
			return _none(base, pos)
		_gap[key] = now
		if bool(k.get("delay", false)) and d > float(cfg.get("delay_from_m", 25.0)):
			later(d / float(cfg.get("speed_of_sound", 343.0)), c, base, pos, opt)
			return _none(base, pos, true)
	if int(k.get("prio", 1)) < 5 and _begun >= int(cfg.get("begun_a_frame", 3)):      # a crowd in step: the rest a frame later
		later(0.012, c, base, pos, opt)
		return _none(base, pos, true)
	var cue := String(opt.get("cue", "")) if opt.has("cue") else pick(base)
	if not _streams.has(cue):
		refused["unread"] += 1
		return _none(base, pos)
	var prio := int(k.get("prio", 1))
	if not _room(c, prio, int(k.get("max", 3))):
		return _none(base, pos)
	var db := float(k.get("db", 0.0)) + float(opt.get("db", 0.0)) + float(k.get("quiet_db", 0.0)) * facts.night
	var shut_in := facts.place == SoundFacts.INSIDE and d > facts.room_m + 2.5
	if shut_in:
		db += float(cfg.get("indoors_db", -9.0))
	var pitch := float(opt.get("pitch", 1.0)) * (1.0 + (2.0 * _u("pitch") - 1.0) * float(cfg.get("pitch", 0.03)) * (0.0 if c == &"bell" else 1.0))
	var slot := int(opt.get("slot", facts.slot))
	var out: Dictionary
	var st: AudioStream = _streams[cue]
	if bool(k.get("far", false)):
		out = _play_far(c, cue, st, pos, db, pitch, d, reach, float(k.get("unit", 10.0)), slot, shut_in, float(opt.get("top_db", 3.0)))
	elif bank != null:
		var unit_db := 20.0 * log(float(k.get("unit", 2.5)) / 2.5) / log(10.0)
		out = bank.play_3d(StringName(cue), pos, SoundBank.BUS_SFX, 0, slot, pitch, db + unit_db, reach)
	if out.is_empty() or int(out.get("player_index", -1)) < 0:
		return out if not out.is_empty() else _none(base, pos)
	_begun += 1
	_live.append({"until": now + st.get_length() / pitch, "prio": prio, "cls": c, "index": out["player_index"], "stream": st, "far": bool(k.get("far", false))})
	said.append({"t": now, "cls": c, "base": base, "cue": cue, "pos": pos, "db": db, "pitch": pitch, "key": key, "d": d})
	if said.size() > SAID_MAX:
		said = said.slice(SAID_MAX / 2)
	return out


func later(wait: float, c: StringName, base: String, pos: Vector3, opt := {}) -> void:
	var o: Dictionary = opt.duplicate()
	o["now"] = true
	_queue.append({"at": now + wait, "cls": c, "base": base, "pos": pos, "opt": o})


func _none(base: String, pos: Vector3, on_its_way := false) -> Dictionary:
	return {"ok": on_its_way, "mode": &"3d", "cue": StringName(base), "resolved_name": StringName(base), "source": "disk", "path": "", "bus": SoundBank.BUS_SFX, "pos": pos,
		"slot": facts.slot, "slot_seq": 0, "player_index": -1, "playing": false, "throttled": true, "caption_emitted": false, "stream": null}


## Is there a voice for one more? Of its own class no more than `most`; of all no more than the layer's; past that the
## least gives way, if it is less than this one.
func _room(c: StringName, prio: int, most: int) -> bool:
	var full := voices() >= int(cfg.get("voices", 12))
	var same := 0
	var least := prio
	var least_i := -1
	for i in _live.size():
		if _live[i]["cls"] == c:
			same += 1
		if int(_live[i]["prio"]) < least:
			least = int(_live[i]["prio"])
			least_i = i
	if same >= most and c != &"bell":
		refused["max"] += 1
		return false
	if c == &"bell" and same >= most:
		for i in _live.size():                       # the oldest stroke has nearly died away: the player drops it itself
			if _live[i]["cls"] == &"bell":
				_live.remove_at(i)
				return true
	if not full:
		return true
	if least_i < 0:
		refused["voices"] += 1
		return false
	var v: Dictionary = _live[least_i]
	if bool(v["far"]):
		_far[int(v["index"])].stop()
		_far_till[int(v["index"])] = 0.0
	else:
		bank.hush(int(v["index"]), v["stream"])
	_live.remove_at(least_i)
	return true


## How many sound now; what has ended is struck off.
func voices() -> int:
	for i in range(_live.size() - 1, -1, -1):
		if float(_live[i]["until"]) <= now:
			_live.remove_at(i)
	var n := _live.size()
	for l: Dictionary in _loops:
		if float(l["lin"]) > 0.0:
			n += 1
	return n


func _play_far(c: StringName, cue: String, st: AudioStream, pos: Vector3, db: float, pitch: float, d: float, reach: float, unit: float, slot: int, shut_in: bool, top_db := 3.0) -> Dictionary:
	var idx := _far_player(c == &"bell", pitch)
	if idx < 0:
		refused["voices"] += 1
		return {}
	var p := _far[idx]
	_far_till[idx] = now + st.get_length() / pitch
	p.stop()
	p.stream = st
	p.volume_db = clampf(db, -80.0, 12.0)
	p.pitch_scale = clampf(pitch, 0.25, 4.0)
	p.unit_size = unit
	p.max_db = top_db                                # so loud at the most, right beside it
	p.max_distance = reach
	p.attenuation_filter_cutoff_hz = cut_hz(d, reach, shut_in)
	if p.is_inside_tree():
		p.global_position = pos
		p.play()
	var r := {"ok": true, "mode": &"3d", "cue": StringName(cue), "resolved_name": StringName(cue), "source": "disk", "path": "res://audio/sfx/%s.ogg" % cue, "bus": p.bus, "pos": pos,
		"slot": slot, "slot_seq": 0, "player_index": idx, "playing": p.playing, "caption_emitted": false, "stream": st}
	if bank != null:
		bank.sound_played.emit(r)
	return r


## A free player; for a bell, when all ring, the one that rang the same note (a bell struck again), else the oldest.
func _far_player(is_bell: bool, pitch: float) -> int:
	var from := FAR_PLAYERS if is_bell else 0
	var oldest := -1
	var same := -1
	for i in range(from, from + (BELL_PLAYERS if is_bell else FAR_PLAYERS)):
		if _far_till[i] <= now:
			return i
		if is_bell and absf(_far[i].pitch_scale - pitch) < 0.01 and (same < 0 or _far_till[i] < _far_till[same]):
			same = i
		if is_bell and (oldest < 0 or _far_till[i] < _far_till[oldest]):
			oldest = i
	return same if same >= 0 else oldest


## The air takes the high tones first: how high a sound still reaches from `d` metres.
func cut_hz(d: float, reach: float, shut_in := false) -> float:
	var span: Array = cfg.get("far_cut_hz", [14000, 900])
	var hz := float(span[0]) * pow(float(span[1]) / float(span[0]), clampf(d / maxf(reach, 1.0), 0.0, 1.0) ** 0.6)
	return minf(hz, float(cfg.get("indoors_cut_hz", 1500.0))) if shut_in else hz


# ------------------------------------------------------------------ the frame

func tick(dt: float, f: SoundFacts) -> void:
	facts = f
	if f.paused:
		return
	now += dt
	_begun = 0
	if f.talking and not _was_talking:
		_fall_silent()
	_was_talking = f.talking
	if not (_ask.is_empty() and _asked.is_empty()):
		_load_some()
	_run_queue()
	_wait -= dt
	if _wait <= 0.0:
		_wait = 1.0 / EARS_HZ
		if ws != null and ws.host != null and not ears_off:
			ears.read(ws.host, f, cfg)
		_door_steps()
		_pick_trade()
		_seats()
		_crowd(f)
		_work_behind_walls()
		_bells(f)
		_own_songs(f)
		_host(f)
		_ways(f)
		_matter()
	_arrows()                                   # every frame: from near by an arrow is in the ground before the ears look again
	_feet(dt)
	_hands(dt)
	_wild_swing()
	_follow_murmurs()
	_fade_loops(dt)


func _town_cfg() -> Dictionary:
	return cfg.get("town", {})


## A talk opens: what the others do is not begun any more, and what they had begun ends.
func _fall_silent() -> void:
	var quiet: Array = _town_cfg().get("not_under_a_talk", [])
	for i in range(_queue.size() - 1, -1, -1):
		if String(_queue[i]["cls"]) in quiet:
			_queue.remove_at(i)
	for i in range(_live.size() - 1, -1, -1):
		var l: Dictionary = _live[i]
		if String(l["cls"]) in quiet and not bool(l["far"]) and float(l["until"]) > now:
			bank.hush(int(l["index"]), l["stream"])
			_live.remove_at(i)


func _run_queue() -> void:
	var due: Array[Dictionary] = []
	for i in range(_queue.size() - 1, -1, -1):
		if float(_queue[i]["at"]) <= now:
			due.append(_queue[i])
			_queue.remove_at(i)
	due.reverse()
	for q: Dictionary in due:
		play(q["cls"], q["base"], q["pos"], q["opt"])


# ------------------------------------------------------------------ what the game asks for: steps and blows

## WorldAudioBridge, before it plays `cue`: this layer's receipt, or {} for "play the old one". ctx: {actor, action} of a
## step; {material, family, heavy, kind, layer, foe} of a blow.
## {what: "break" or "burn", region, from, to} of matter.
func answer(cue: StringName, pos: Vector3, slot: int, pitch: float, vol_db: float, ctx: Dictionary) -> Dictionary:
	if ctx.has("what"):
		return _own(stuff(String(ctx["what"]), String(ctx.get("stuff", "")), pos)) if _streams.has("pe_break_wood_1") else {}
	var layer := int(ctx.get("layer", 0))
	var blow: Dictionary = cfg.get("blow", {})
	if layer > 0:                                    # the weight under a blow
		var into: Dictionary = blow.get("layers", {})
		if not into.has(String(cue)) or not has_base("pe_weight"):
			return {}
		if String(into[String(cue)]) == "":
			return _none(String(cue), pos, true)
		return _own(play(&"blow", String(into[String(cue)]), pos, {"key": "weight:%d" % slot, "db": -3.0, "slot": slot}))
	var row: Array = (cfg.get("takes", {}) as Dictionary).get(String(cue), ["blow", ""] if ctx.has("material") else [])
	if row.is_empty():
		return {}
	match String(row[0]):
		"step", "land":
			return _hero_step(String(row[0]), String(row[1]), pos, slot, ctx)
		"door":
			return _own(play(&"door", "pe_door_" + String(row[1]), pos, {"slot": slot})) if has_base("pe_door_" + String(row[1])) else {}
	if not ctx.has("material"):
		return {}
	return strike(String(ctx.get("material", row[1])), String(ctx.get("family", "")), pos, bool(ctx.get("heavy", false)), slot, ctx, String(row[1]))


## The bank asks about a sound of the hero's own that the game gave no place: his shift at a workplace, told by one stroke.
## A few strokes in the rhythm of that work, where he stands (people.json, shifts). False: not known here.
func own_hands(cue: StringName, pos: Vector3, slot: int) -> bool:
	var row: Dictionary = (cfg.get("shifts", {}) as Dictionary).get(String(cue), {})
	if row.is_empty() or not has_base(String(row["cue"])):
		return false
	var t := 0.0
	for i in int(row.get("strokes", 5)):
		later(t, &"own_work", String(row["cue"]), pos, {"slot": slot, "key": "own"})
		t += float(row.get("beat_s", 1.0)) * (0.96 + 0.08 * _u("shift"))
	if has_base(String(row.get("ends", ""))):
		later(t, &"own_work", String(row["ends"]), pos, {"slot": slot, "key": "own"})
	return true


static func _own(r: Dictionary) -> Dictionary:
	r["ok"] = true                                   # (asked and answered: refused by a gap or a cap is an answer too)
	return r


## A blow, by what it struck. `kind` "blocked": it met a shield; metal on metal stays the bridge's old clang.
func strike(material: String, family: String, pos: Vector3, heavy: bool, slot: int, ctx := {}, fallback := "flesh") -> Dictionary:
	var b: Dictionary = cfg.get("blow", {})
	var mat := String((b.get("material", {}) as Dictionary).get(material.to_lower(), fallback))
	if mat == "":
		return {}
	if bool(ctx.get("on_hero", false)) and mat in ["leather", "flesh"] and String(ears.load.get("gear", "")) in ["leather", "mail", "plate"]:
		mat = String(ears.load["gear"])
	if String(ctx.get("kind", "")) in ["player_blocked", "player_guard_broken", "blocked_by_enemy", "block", "guard_break"]:
		if mat != "wood" and mat != "shield":
			return {}
		mat = "shield"
	var way := String((b.get("family", {}) as Dictionary).get(family.to_lower(), "edge"))
	var foe := String(ctx.get("foe", ""))
	for w: String in (b.get("foe", {}) as Dictionary):
		if foe.contains(w):
			way = String((b["foe"] as Dictionary)[w])
	var base := "pe_hit_%s_%s" % [way, mat]
	if way == "arrow":
		base = "pe_arrow_" + String((b.get("arrow_as", {}) as Dictionary).get(mat, "flesh"))
	if not has_base(base):
		return {}
	var db := float(b.get("heavy_db", 2.5)) if heavy else (float(b.get("light_db", -1.5)) if String(ctx.get("weight", "")) == "light" else 0.0)
	_hero_blow = now
	return _own(play(&"blow", base, pos, {"key": "blow:%d" % slot, "db": db, "pitch": float(b.get("heavy_pitch", 0.92)) if heavy else 1.0, "slot": slot}))


func _hero_step(what: String, ground: String, pos: Vector3, slot: int, ctx: Dictionary) -> Dictionary:
	var gr := ground if ground == "water" else ground_at(pos, ground)
	var st: Dictionary = cfg.get("steps", {})
	var actor: Variant = ctx.get("actor", null)
	var low := actor is RigActor and is_instance_valid(actor) and (actor as RigActor).crouched
	var fast := actor is RigActor and is_instance_valid(actor) and (actor as RigActor).sprint
	var weight := String(ears.load.get("weight", "common"))
	if what == "land":
		if not has_base("pe_land_" + _trodden(gr)):
			return {}
		var down := play(&"hero_step", "pe_land_" + _trodden(gr), pos, {"key": "land:%d" % slot, "db": 2.0 if weight == "heavy" else 0.0, "slot": slot, "pitch": 0.94 if weight == "heavy" else 1.0})
		_wet(down, gr, pos, "land:%d" % slot, weight, slot)
		return _own(down)
	var base := _step_base(_trodden(gr), weight, fast)
	if not has_base(base):
		return {}
	var r := play(&"hero_step", base, pos, {"key": "hero:%d" % slot, "db": (float(st.get("crouch_db", -6.0)) if low else 0.0) + _damp_db(gr), "slot": slot, "pitch": ((0.95 if weight == "heavy" else 1.0) if fast else 1.0) * _damp_pitch(gr)})
	_wet(r, gr, pos, "hero:%d" % slot, weight, slot, low)
	_gear(String(ears.load.get("gear", "")), pos, 900000 + slot, low)
	return _own(r)


## Damp earth takes the crack out of a step: so much quieter it is.
func _damp_db(ground: String) -> float:
	return float((cfg.get("steps", {}) as Dictionary).get("damp_db", -3.5)) if ground == "dirt" and facts.lies == WeatherActs.LIES_DAMP else 0.0


## ... and the dry grit out of it: so much lower it is.
func _damp_pitch(ground: String) -> float:
	return float((cfg.get("steps", {}) as Dictionary).get("damp_pitch", 0.92)) if ground == "dirt" and facts.lies == WeatherActs.LIES_DAMP else 1.0


## Slush is wet ground (ground_at says mud), but a foot crushes snow in it: the snow's step, and _wet() lays the water under it.
func _trodden(ground: String) -> String:
	return "snow" if ground == "mud" and facts.lies == WeatherActs.LIES_SLUSH else ground


## What wet ground does to a step beside the step itself. Mud holds the other foot: a moment after this one is down it is drawn out. In slush
## there is water. `trod`: the step's receipt (one that was refused leaves nothing behind). `who`: the key that nobody else has.
func _wet(trod: Dictionary, ground: String, pos: Vector3, who: Variant, weight := "common", slot := -1, low := false) -> void:
	if ground != "mud" or not bool(trod.get("ok", false)):
		return
	var st: Dictionary = cfg.get("steps", {})
	var opt := {"key": who, "db": float((st.get("wet_db", {}) as Dictionary).get(weight, 0.0)) + (float(st.get("crouch_db", -6.0)) if low else 0.0), "slot": slot if slot >= 0 else facts.slot}
	if facts.lies == WeatherActs.LIES_SLUSH:
		play(&"slush", "pe_step_water_common", pos, opt)
	elif pos.distance_to(facts.pos) <= float(_cls(&"pull").get("reach", 12.0)):
		later(float(st.get("pull_after_s", 0.12)), &"pull", "pe_pull_mud", pos, opt)


func _step_base(ground: String, weight: String, run: bool) -> String:
	if run:
		return "pe_run_" + ground
	var b := "pe_step_%s_%s" % [ground, weight]
	return b if _variants.has(b) else "pe_step_%s_common" % ground


## Every other step the straps, the rings or the pack speak too.
func _gear(what: String, pos: Vector3, who: int, low := false) -> void:
	if what == "":
		return
	var n := int(_half.get("gear:%d" % who, 0)) + 1
	_half["gear:%d" % who] = n
	if n % int((cfg.get("steps", {}) as Dictionary).get("gear_every", 2)) == 0:
		play(&"gear", "pe_gear_" + what, pos + Vector3.UP, {"key": who, "db": -5.0 if low else 0.0})


## What the foot stands on at `at`, by name (the cues' grounds). `told` is what the caller took it for.
func ground_at(at: Vector3, told := "dirt") -> String:
	var g: Dictionary = cfg.get("ground", {})
	var surf := -1
	var mat := -1
	var above := 0.0
	if ground_fn.is_valid():
		var v: Array = ground_fn.call(at)
		surf = int(v[0])
		mat = int(v[1])
		above = float(v[2])
	elif facts.place != SoundFacts.DUNGEON and ws != null and ws.host != null and ws.host.get(&"world") is ValleyWorld:
		var w := ws.host.get(&"world") as ValleyWorld
		surf = ValleyGround.underfoot(w, at)
		mat = w.ground_mat_at(at.x, at.z) if surf != VoxelPalette.Surface.WOOD else -1      # (boards: what lies under them is not trodden)
		above = at.y - w.ground_y_at(at.x, at.z)
	if surf < 0:
		return told
	var out := String((g.get("by_surface", {}) as Dictionary).get(VoxelPalette.Surface.find_key(surf), told))
	if out == "water":
		return out
	if above > float(g.get("raised_m", 0.3)) and out != "stone":
		return String(g.get("raised", "wood"))
	var mat_name := String(VoxelTerrainField.Mat.find_key(mat)) if mat >= 0 else ""
	if out != "wood":
		out = String((g.get("by_mat", {}) as Dictionary).get(mat_name, out))
	if mat_name in (g.get("leaves_mat", []) as Array) and facts.season in (g.get("leaves_in", []) as Array):
		out = "leaves"
	if facts.lies != &"?":                  # the weather's own ground says it, not a guess by season and rain (cloud WE)
		var soft := out in (g.get("snow_on", []) as Array)
		if facts.lies == WeatherActs.LIES_SNOW and soft:
			return "snow"
		if facts.lies == WeatherActs.LIES_SLUSH and soft or facts.lies == WeatherActs.LIES_MUD and out in (g.get("wet", []) as Array):
			return "mud"
		return out
	if out in (g.get("snow_on", []) as Array) and facts.temp_c < 0.0 and (facts.weather in (g.get("snow_weather", []) as Array)
			or (facts.season == "winter" and facts.biome in (g.get("snow_biomes", []) as Array))):
		return "snow"
	if out in (g.get("wet", []) as Array) and facts.rain >= float(g.get("wet_mud", 0.5)):
		out = "mud"
	return out


# ------------------------------------------------------------------ the others' feet and hands

## The nearest few who walk: a step when the drawn foot comes down, that is at each half cycle of their own gait.
func _feet(dt: float) -> void:
	var st: Dictionary = cfg.get("steps", {})
	var left := int(st.get("others", 5))
	for a: Object in ears.folk:
		if left <= 0:
			break
		if not is_instance_valid(a):
			continue
		var p: Vector3 = a.get(&"pos")
		if p.distance_to(facts.pos) > float(st.get("others_m", 15.0)):
			break
		var id := int(a.get(&"eid"))
		var speed := float(a.get(&"speed_now"))
		if speed < float(st.get("min_speed", 0.35)):
			_half.erase(id)
			continue
		left -= 1
		var anim: Variant = a.get(&"anim")
		var hc := 0
		if anim is RigAnimator:
			hc = floori((anim as RigAnimator).phase / PI)
		else:
			_half["m:%d" % id] = float(_half.get("m:%d" % id, 0.0)) + speed * dt / 0.72
			hc = floori(float(_half["m:%d" % id]))
		if not _half.has(id):
			_half[id] = hc
		if hc == int(_half[id]):
			continue
		_half[id] = hc
		var prop := String(a.get(&"held_r")) if a.get(&"held_r") != null else ""
		var guard := prop in (st.get("guard_props", []) as Array)
		var weight := "heavy" if guard or prop in (st.get("load_props", []) as Array) else ("light" if String(a.get(&"age")) in ["child", "elder"] else "common")
		var gr := ground_at(p)
		var trod := play(&"step", _step_base(_trodden(gr), weight, speed > float(st.get("run_speed", 2.6))), p, {"key": id, "db": (-4.0 if String(a.get(&"age")) == "child" else 0.0) + _damp_db(gr), "pitch": _damp_pitch(gr)})
		_wet(trod, gr, p, id, weight)
		if guard:
			_gear("mail", p, id)


## What an agent's hands do now: ResidentPoses' loop as ValleyResidents poses him ("" for nothing that sounds).
static func pose_of(a: Object) -> String:
	var kind := String(a.get(&"pose_kind")) if a.get(&"pose_kind") != null else ""
	if a.get(&"phase") == ValleyResidents.PH_WALK:
		var act: Variant = a.get(&"act")               # (a townsman of the country has none)
		return "hoe" if act is Dictionary and (act as Dictionary).has("rows") and not bool(a.get(&"cycle_main")) and String(a.get(&"held_r")) == "hoe" else ""
	return kind if a.get(&"talk_look") == null or is_nan(float(a.get(&"talk_look"))) else ""


## The nearest few who work: the blow falls when the hand falls. The time is the pose's own (`t`, from which the drawn arm
## is made), looked at as far ahead as the sound needs to come to its blow and half a frame more, for the frames are the
## only moments a sound can begin.
func _hands(dt: float) -> void:
	var strokes: Dictionary = cfg.get("strokes", {})
	var indoors := facts.place == SoundFacts.INSIDE
	var left := int((cfg.get("hands", {}) as Dictionary).get("others", 3)) if indoors else 1
	for a: Object in ears.folk:
		if left <= 0:
			break
		if not is_instance_valid(a):
			continue
		var kind := pose_of(a)
		var id := int(a.get(&"eid"))
		if not strokes.has(kind) or not indoors and _trade != "hand:%d" % id:
			_hand.erase(id)
			continue
		var s: Dictionary = strokes[kind]
		var p: Vector3 = a.get(&"pos")
		if p.distance_to(facts.pos) > float(s.get("reach", _cls(&"tool").get("reach", 34.0))):
			continue
		left -= 1
		var t := float(a.get(&"t")) + float(s.get("sound_at_s", 0.0)) + minf(dt, 0.05) * 0.5
		var was: Array = _hand.get(id, [])
		_hand[id] = [kind, t]
		if was.is_empty() or String(was[0]) != kind:
			if bool(s.get("once", false)):
				play(&"tool", String(s["cue"]), p + Vector3.UP, {"key": id, "db": float(s.get("db", 0.0)), "reach": float(s.get("reach", 34.0))})
			continue
		if bool(s.get("once", false)) or t <= float(was[1]) or t - float(was[1]) > float((cfg["hands"] as Dictionary).get("stale_s", 0.4)):
			continue
		if stroke_between(s, float(was[1]), t):
			var fw := Vector3(sin(float(a.get(&"yaw"))), 0.9, cos(float(a.get(&"yaw"))))
			play(&"tool", String(s["cue"]), p + fw, {"key": id, "db": float(s.get("db", 0.0)), "reach": float(s.get("reach", 34.0))})


## Does a blow of stroke row `s` fall in the pose's time after `t0` and up to `t1`?
static func stroke_between(s: Dictionary, t0: float, t1: float) -> bool:
	var per := float(s["period_s"])
	for at: Variant in s["at_s"]:
		if floorf((t1 - float(at)) / per) > floorf((t0 - float(at)) / per):
			return true
	return false


## Out of doors one trade is heard, the one he passes: whose hands or whose house is nearest and within its reach. It
## stays his until another is nearer by `trade_keep_m`, so that two neighbours do not take turns.
func _pick_trade() -> void:
	var was := _trade
	_trade = ""
	if facts.place in [SoundFacts.INSIDE, SoundFacts.DUNGEON]:
		return
	var keep := float(_town_cfg().get("trade_keep_m", 2.0))
	var strokes: Dictionary = cfg.get("strokes", {})
	var best := INF
	for a: Object in ears.folk:
		if not is_instance_valid(a):
			continue
		var row: Dictionary = strokes.get(pose_of(a), {})
		var d := (a.get(&"pos") as Vector3).distance_to(facts.pos)
		if row.is_empty() or d > float(row.get("reach", _cls(&"tool").get("reach", 16.0))):
			continue
		var key := "hand:%d" % int(a.get(&"eid"))
		d -= keep if key == was else 0.0
		if d < best:
			best = d
			_trade = key
	for r: Dictionary in ears.works:
		var d := (r["pos"] as Vector3).distance_to(facts.pos)
		if d > float(_cls(&"work").get("reach", 16.0)) or not (cfg.get("works", {}) as Dictionary).has(String(r["kind"])):
			continue
		var key := "house:%s" % r["id"]
		d -= keep if key == was else 0.0
		if d < best:
			best = d
			_trade = key


## Work indoors, in bouts: so many strokes, then a pause.
func _work_behind_walls() -> void:
	var w: Dictionary = cfg.get("works", {})
	for r: Dictionary in ears.works:
		var row: Array = w.get(String(r["kind"]), [])
		var id := String(r["id"])
		if row.is_empty() or _trade != "house:%s" % id:
			continue
		if not _bouts.has(id):
			_bouts[id] = now + _between(id, row[3]) * 0.5
		if now < float(_bouts[id]):
			continue
		var n := roundi(_between(id, row[1]))
		for i in n:
			later(float(row[2]) * (float(i) + 0.06 * (_u(id) - 0.5)), &"work", String(row[0]), r["pos"], {"key": id})
		_bouts[id] = now + float(n) * float(row[2]) + _between(id, row[3])


# ------------------------------------------------------------------ doors

func door(what: String, pos: Vector3, opt := {}) -> Dictionary:
	return play(&"door", "pe_door_" + what, pos, opt)


## Residents who went in or came out: the door opens, and after them it shuts.
func _door_steps() -> void:
	var d: Dictionary = cfg.get("doors", {})
	for r: Dictionary in ears.doors:
		var at: Vector3 = r["pos"] + Vector3.UP
		if at.distance_to(facts.pos) > float(d.get("people_m", 18.0)):
			continue
		var key := "%d:%d" % [roundi(at.x / 2.0), roundi(at.z / 2.0)]
		if door("open", at, {"key": key}).get("player_index", -1) != -1:
			later(_between(key, d.get("shut_after_s", [1.1, 1.9])), &"door", "pe_door_shut", at, {"key": key})
	ears.doors.clear()


## Who sits down on a bench near him, or gets up from one: one in a look, so that an hour that is slept away is no clatter.
func _seats() -> void:
	var now_sat: Dictionary = {}
	var told := false
	for a: Object in ears.folk:
		if not is_instance_valid(a):
			continue
		var p: Vector3 = a.get(&"pos")
		if p.distance_to(facts.pos) > float(cfg.get("seats_m", 9.0)):
			break
		if not a.get(&"seated") is bool:                 # (the country's townsfolk have no such word)
			continue
		var id := int(a.get(&"eid"))
		var sits := bool(a.get(&"seated"))
		now_sat[id] = sits
		if _sat.has(id) and bool(_sat[id]) != sits and not told and ws != null and ws.host != null:
			told = true
			WorldAudioBridge.told(ws.host, "seat.takes" if sits else "seat.lets_go", p + Vector3.UP * 0.45)
	_sat = now_sat


## He goes under ground or comes up again: what closes behind him, by what the place is.
func _ways(f: SoundFacts) -> void:
	var was := _was_place
	var kind := _was_kind
	_was_place = f.place
	_was_kind = f.dungeon_kind
	if was == &"" or (f.place == SoundFacts.DUNGEON) == (was == SoundFacts.DUNGEON):
		return
	var d: Dictionary = cfg.get("doors", {})
	if f.place == SoundFacts.DUNGEON:
		var ways: Dictionary = d.get("ways", {})
		door(String(ways.get(f.dungeon_kind, ways.get("", "hatch_shut"))), f.pos + Vector3.UP, {"key": "way"})
		caption("door_behind", f.pos)
	else:
		var out: Dictionary = d.get("out", {})
		door(String(out.get(kind, out.get("", "hatch_open"))), f.pos + Vector3.UP, {"key": "way"})


# ------------------------------------------------------------------ a blow at nothing, and arrows

## The hero's swing meets no body but a wall, a post, the ground: it is heard as that, once a swing.
func _wild_swing() -> void:
	var actor: Variant = ws.host.get(&"player_actor") if ws != null and ws.host != null else null
	if not (actor is RigActor) or not is_instance_valid(actor):
		return
	var a := actor as RigActor
	if a.fsm == null or a.fsm.state != ActionFSM.State.ACTIVE or a.fsm.swing_id == _swing or not a.is_inside_tree():
		return
	if now - _hero_blow < 0.25:
		_swing = a.fsm.swing_id
		return
	var seg := a.weapon_segment()
	var from: Vector3 = a.global_position + Vector3.UP * 1.25
	var q := PhysicsRayQueryParameters3D.create(from, (seg[1] as Vector3) + ((seg[1] as Vector3) - from).normalized() * 0.08, 1, [a.get_rid()])
	var hit := a.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return
	_swing = a.fsm.swing_id
	var mat := what_is(hit.get("collider", null), hit["normal"], hit["position"])
	strike(mat, String(a.family), hit["position"], a.fsm.heavy, a.slot, {"kind": "miss"}, mat)


## What a thing of the world is made of, for a blow or an arrow: the ground by its surface, else by its name or a mark on it.
func what_is(thing: Object, normal: Vector3, at: Vector3) -> String:
	var m: Dictionary = cfg.get("miss", {})
	if facts.place == SoundFacts.DUNGEON:
		return String(m.get("dungeon", "stone"))
	if normal.y > float(m.get("ground_normal", 0.6)):
		var g := ground_at(at)
		return "wood" if g == "wood" else ("stone" if g in ["stone", "gravel", "metal", "glass"] else "earth")
	if thing is Node:
		for key: StringName in [&"impact_material", &"surface_material"]:
			if (thing as Node).has_meta(key):
				return String((cfg["blow"]["material"] as Dictionary).get(String((thing as Node).get_meta(key)).to_lower(), "stone"))
		var nm := String((thing as Node).name).to_lower()
		for part: String in (m.get("names", {}) as Dictionary):
			if nm.contains(part):
				return String(m["names"][part])
	return String(m.get("else", "wood"))


## Arrows that strike no body (one that does is told by the blow itself).
func _arrows() -> void:
	var list: Variant = ws.host.get(&"_active_projectiles") if ws != null and ws.host != null else null
	var both: Array = (list as Array).duplicate() if list is Array else []
	var foes: Variant = ws.host.get(&"combat_encounters") if ws != null and ws.host != null else null
	if foes is ValleyCombatEncounters and is_instance_valid(foes):      # (theirs are kept elsewhere than his)
		for rec: Dictionary in (foes as ValleyCombatEncounters)._enemy_arrows:
			both.append((foes as ValleyCombatEncounters)._live_arrow(rec))
	for p: Variant in both:
		if is_instance_valid(p) and p is RangedArrowProjectile and not (p as RangedArrowProjectile).impacted.is_connected(_on_arrow):
			(p as RangedArrowProjectile).impacted.connect(_on_arrow)
			var there := p as RangedArrowProjectile
			if there.state == RangedArrowProjectile.State.LODGED and there.flight_time < 0.2 and not there.last_hit_info.is_empty():
				_on_arrow(there.last_hit_info)          # shot at a wall before him: it struck before anybody could listen


func _on_arrow(hit: Dictionary) -> void:
	if hit.get("collider", null) is Hurtbox or String(hit.get("target_id", "")) != "":
		return
	var at: Vector3 = hit.get("position", facts.pos)
	strike(what_is(hit.get("collider", null) as Object, hit.get("normal", Vector3.UP), at), "ranged", at, false, facts.slot, {}, "earth")


# ------------------------------------------------------------------ what breaks and what burns

## `what` "break" or "burn" of the matter `name`, at `pos`.
func stuff(what: String, name: String, pos: Vector3) -> Dictionary:
	var s: Dictionary = cfg.get("stuff", {})
	var kind := String((s.get("else", {}) as Dictionary).get(what, "wood"))
	for part: String in (s.get(what, {}) as Dictionary):
		if name.contains(part):
			kind = String(s[what][part])
			break
	return play(StringName(what), "pe_%s_%s" % [what, kind], pos, {"key": "%d:%d" % [roundi(pos.x / 3.0), roundi(pos.z / 3.0)]})


## The matter sites: every fire speaks again and again as long as it burns, by what it eats; a house that loses a part of
## itself and a door that gives way are heard as what they were made of.
func _matter() -> void:
	var s: Dictionary = cfg.get("stuff", {})
	for st: Variant in ears.sites:
		if not (st is Object and is_instance_valid(st)):
			continue
		var watch := (st as Object).get(&"watch") as MatterWatch
		if watch == null or watch.region == null:
			continue
		if not watch.has_meta(&"people_hear"):
			var hurt := _on_broken.bind(weakref(watch))
			watch.set_meta(&"people_hear", true)
			watch.building_damaged.connect(hurt)
			watch.route_opened.connect(hurt)
		for id: Variant in watch.fires:
			var pos: Vector3 = watch.fires[id]["pos"]
			var key := "fire:%d:%s" % [watch.get_instance_id(), id]
			if now < float(_bouts.get(key, 0.0)) or pos.distance_to(facts.pos) > float(_cls(&"burn").get("reach", 45.0)):
				continue
			_bouts[key] = now + _between("fire", s.get("again_s", [2.3, 2.9]))
			var c := watch.region.cell_of(pos)
			stuff("burn", PeopleEars.stuff_in(watch.region, c - Vector3i.ONE * 5, c + Vector3i.ONE * 5, s.get("burn", {})), pos)


func _on_broken(_name: StringName, box: Dictionary, by: WeakRef) -> void:
	var watch := by.get_ref() as MatterWatch
	if watch == null or not (box.get("from") is Vector3i and box.get("to") is Vector3i):
		return
	stuff("break", PeopleEars.stuff_in(watch.region, box["from"], box["to"], (cfg.get("stuff", {}) as Dictionary).get("break", {})),
		watch.region.cell_to_world(Vector3((box["from"] as Vector3i) + (box["to"] as Vector3i)) * 0.5))


# ------------------------------------------------------------------ talk and crowds

## Two murmurs at the most, one near and one afar, each at the mouth of somebody who stands with others and whom he could
## see; both are gone at `gone_m`. Under a talk none. Beyond that somebody may say a few syllables, if the player has asked
## for passing voices at all (audio.passing_voices: off, few, many).
func _crowd(f: SoundFacts) -> void:
	var c: Dictionary = cfg.get("crowd", {})
	var t := _town_cfg()
	var mode: Dictionary = (t.get("voices", {}) as Dictionary).get(passing(), {})
	var busy_talk := f.talking or (ws != null and ws.conductor != null and ws.conductor.dialogue_busy())
	var most := int(mode.get("murmurs", 0)) if f.place in [SoundFacts.OPEN, SoundFacts.TOWN] and not busy_talk else 0
	var chosen := _one_near_one_afar(groups_near(f.pos)) if most > 0 else ([] as Array[Dictionary])
	for l: Dictionary in _murmurs:
		l["want"] = ""
	for g: Dictionary in chosen.slice(0, most):
		var l: Dictionary = g["l"]
		if l.is_empty():                                  # a new one: by a voice that is free. None is: that one ends first, no murmur walks from mouth to mouth
			for free: Dictionary in _murmurs:
				if free["who"] == null and float(free["lin"]) <= 0.0:
					l = free
					break
			if l.is_empty():
				continue
		l["who"] = g["who"]
		var afar := float(t.get("afar_db", 0.0)) if float(g["d"]) >= float(t.get("near_m", 5.0)) else 0.0
		for row: Array in t.get("murmur", []):
			if int(g["n"]) >= int(row[0]):
				l["want"] = String(row[1])
				l["want_db"] = float(row[2]) + afar
		if f.market_day and int(g["n"]) >= int((c.get("market", {}) as Dictionary).get("min", 8)) and f.hour >= float(c["market"].get("from", 8)) and f.hour < float(c["market"].get("until", 16)):
			l["want"] = String(c["market"]["cue"])
			l["want_db"] = float(c["market"]["db"]) + afar
		l["want_db"] = float(l["want_db"]) + float(c.get("night_db", -8.0)) * f.night
	if not mode.has("every_s") or busy_talk or ears.folk_n < 2 or now < _voice_at:
		return
	_voice_at = now + _between("talk", mode["every_s"]) * (1.0 + 2.0 * f.night)
	_someone_speaks(c)


## What the player wants of made-up voices in passing: "off", "few" or "many".
func passing() -> String:
	return bank.passing_voices(facts.slot) if bank != null else "off"


## Who stands together within `gone_m` of `at`: [{who, pos, d, n}], the nearest first. Only drawn bodies, only who stands, and
## nobody twice.
func groups_near(at: Vector3) -> Array[Dictionary]:
	var t := _town_cfg()
	var gone := float(t.get("gone_m", 10.0))
	var together := float(t.get("together_m", 2.6))
	var still := float(t.get("still_ms", 0.25))
	var stand: Array[Object] = []
	for a: Object in ears.folk:                       # (nearest first)
		if not is_instance_valid(a):
			continue
		if (a.get(&"pos") as Vector3).distance_to(at) > gone + together:
			break
		if a.get(&"drawn") != false and float(a.get(&"speed_now")) <= still:
			stand.append(a)
	var out: Array[Dictionary] = []
	var taken := {}
	for a: Object in stand:
		var p: Vector3 = a.get(&"pos")
		if taken.has(a) or p.distance_to(at) > gone:
			continue
		var with: Array[Object] = []
		for b: Object in stand:
			if b != a and not taken.has(b) and (b.get(&"pos") as Vector3).distance_to(p) <= together:
				with.append(b)
		if with.is_empty():                           # nobody talks to himself
			continue
		taken[a] = true
		for b: Object in with:
			taken[b] = true
		out.append({"who": a, "pos": p, "d": p.distance_to(at), "n": with.size() + 1, "with": with})
	return out


## Of `groups` (nearest first) one within near_m and one beyond it, each such that he could see it. A group whose murmur sounds
## keeps it, from afar to near and away again, at the mouth it began at. Each gets "l": its murmur's entry, or {}.
func _one_near_one_afar(groups: Array[Dictionary]) -> Array[Dictionary]:
	var mid := float(_town_cfg().get("near_m", 5.0))
	for g: Dictionary in groups:
		g["l"] = {}
		for l: Dictionary in _murmurs:
			var who: Variant = l["who"]
			if who != null and (is_same(who, g["who"]) or (g["with"] as Array).any(func(b: Object) -> bool: return is_same(b, who))):
				g["l"] = l
				g["who"] = who
				g["d"] = ((who as Object).get(&"pos") as Vector3).distance_to(facts.pos)
				g["pos"] = (who as Object).get(&"pos")
				break
	var out: Array[Dictionary] = []
	var full := [false, false]
	for held: bool in [true, false]:
		for g: Dictionary in groups:
			var ring := 0 if float(g["d"]) < mid else 1
			if ((g["l"] as Dictionary).is_empty() == held) or full[ring] or not _in_sight(g["pos"]):
				continue
			full[ring] = true
			out.append(g)
	return out


## Could he see who stands at `at`? One ray from head to head past the walls; a crown of leaves hides nobody.
func _in_sight(at: Vector3) -> bool:
	var me: Variant = ws.host.get(&"player_actor") if ws != null and ws.host != null else null
	if not (me is CollisionObject3D) or not (me as Node3D).is_inside_tree():
		return true
	var q := PhysicsRayQueryParameters3D.create(facts.pos + Vector3.UP * 1.6, at + Vector3.UP * 1.6, 1, [(me as CollisionObject3D).get_rid()])
	var hit := (me as Node3D).get_world_3d().direct_space_state.intersect_ray(q)
	return hit.is_empty() or SoundFacts._is_crown(hit["collider"])


## Every frame: a murmur is at its body's mouth, and as loud as he is near; at `gone_m` it is nothing.
func _follow_murmurs() -> void:
	var t := _town_cfg()
	var c: Dictionary = cfg.get("crowd", {})
	var room: Dictionary = _loops[1]                    # a room's murmur goes the same way: he is out of it before it has faded by itself
	room["near"] = 1.0
	for k: String in ["inn", "council"]:
		var row: Dictionary = c.get(k, {})
		if String(room["cue"]) != "" and String(room["cue"]) == String(row.get("cue", "")):
			var within := float(row.get("within_m", 10.0))
			room["near"] = near_gain((room["player"] as Node3D).global_position.distance_to(facts.pos), within * 0.6, within)
	for l: Dictionary in _murmurs:
		if not is_instance_valid(l["who"]):
			l["who"] = null
			l["near"] = 0.0
			continue
		var at: Vector3 = (l["who"] as Object).get(&"pos")
		l["near"] = near_gain(at.distance_to(facts.pos), float(t.get("full_m", 2.5)), float(t.get("gone_m", 10.0)))
		var p: AudioStreamPlayer3D = l["player"]
		p.unit_size = float(t.get("unit_m", 3.0))
		p.max_db = float(t.get("top_db", 3.0))
		p.max_distance = float(t.get("gone_m", 10.0)) + 14.0      # (the ear is his lens, some metres behind him; near_gain has made it nothing before)
		if p.is_inside_tree():
			p.global_position = at + Vector3.UP * 1.55
		if float(l["lin"]) <= 0.0 and String(l["want"]) == "":
			l["who"] = null


static func near_gain(d: float, full: float, gone: float) -> float:
	return 1.0 - smoothstep(full, gone, d)


## Louder by the number: ten people are 3 dB below twenty.
static func crowd_db(n: int, full: int) -> float:
	return clampf(10.0 * log(maxf(float(n), 1.0) / maxf(float(full), 1.0)) / log(10.0), -10.0, 5.0)


func _someone_speaks(c: Dictionary) -> void:
	if facts.talking or (ws != null and ws.conductor != null and ws.conductor.dialogue_busy()):
		return
	var folk := ws.layer(&"voices") as FolkVoices if ws != null else null
	if folk != null and folk.sounding():
		return
	if bank != null and bank._voice_player != null and bank._voice_player.playing:
		return
	var near: Array[Object] = []
	for a: Object in ears.folk:
		if is_instance_valid(a) and (a.get(&"pos") as Vector3).distance_to(facts.pos) < float(_cls(&"voice").get("reach", 16.0)):
			near.append(a)
	if near.size() < 2:                                # nobody talks to himself
		return
	near = near.filter(func(a: Object) -> bool: return a.get(&"drawn") != false and _in_sight(a.get(&"pos")))
	if near.is_empty():
		return
	var a := near[mini(int(_u("who") * near.size()), near.size() - 1)]
	if ws != null and ws.conductor != null:
		if ws.conductor.now_s < now:
			ws.conductor.now_s = now
		if not ws.conductor.may_speak(int(a.get(&"eid")), 0, false):
			return
	var laugh := int(_u("laugh") * float(c.get("laugh_in", 9))) == 0
	if folk != null and not laugh:                     # in the voice of his people; not ready yet or too soon: silence
		if folk.chat(folk.who_of(a), (a.get(&"pos") as Vector3) + Vector3.UP * 1.5) and ws.conductor != null:
			ws.conductor.spoke(int(a.get(&"eid")))
		return
	var throat := throat_for(int(a.get(&"eid")))
	if throat < 0:
		return
	var opt := {"key": "talk", "pitch": 0.94 + 0.12 * float(absi(int(a.get(&"eid")) / 7) % 13) / 12.0}
	if not laugh:
		opt["cue"] = "pe_babble_%d" % throat
		_throat[throat] = now
	play(&"voice", "pe_laugh" if laugh else "pe_babble", (a.get(&"pos") as Vector3) + Vector3.UP * 1.5, opt)
	if ws != null and ws.conductor != null:
		ws.conductor.spoke(int(a.get(&"eid")))


## The throat of person `who`: always the same one, or the next that has been silent for again_s (-1: all are spent).
func throat_for(who: int) -> int:
	var c: Dictionary = cfg.get("crowd", {})
	var n := int(c.get("throats", 36))
	for i in n:
		var k := 1 + posmod(who * 7 + i, n)
		if now - float(_throat.get(k, -1000.0)) >= float(c.get("again_s", 25.0)):
			return k
	return -1


func _set_loop_at(l: Dictionary, at: Vector3, unit: float, reach: float) -> void:
	var p: AudioStreamPlayer3D = l["player"]
	p.unit_size = unit
	p.max_distance = reach
	if p.is_inside_tree():
		p.global_position = at if String(l["cue"]) == "" else p.global_position.lerp(at, 0.2)
		p.attenuation_filter_cutoff_hz = cut_hz(at.distance_to(facts.pos), reach, facts.place == SoundFacts.INSIDE and at.distance_to(facts.pos) > facts.room_m + 2.5)


func _fade_loops(dt: float) -> void:
	var rate := dt / maxf(float((cfg.get("crowd", {}) as Dictionary).get("fade_s", 2.5)), 0.05)
	for l: Dictionary in _loops:
		var p: AudioStreamPlayer3D = l["player"]
		var murmur: bool = l["near"] != 1.0 or l["who"] != null
		if facts.talking and String(l["want"]) == "":      # a talk has opened: quickly
			l["lin"] = move_toward(float(l["lin"]), 0.0, dt / maxf(float(_town_cfg().get("under_talk_s", 0.35)), 0.05) * float(l["top"]))
		var same: bool = String(l["cue"]) == String(l["want"])
		var to := db_to_linear(float(l["want_db"])) if same and String(l["want"]) != "" else 0.0
		if to > 0.0:
			l["top"] = maxf(to, 0.02)                  # (down as fast as up: by what it stood at, not by what comes)
		l["lin"] = move_toward(float(l["lin"]), to, rate * float(l["top"]))
		if float(l["lin"]) <= 0.0001 and not same:
			p.stop()
			l["cue"] = ""
			if String(l["want"]) != "" and _streams.has(String(l["want"])) and not (_is_murmur(String(l["want"])) and _murmurs_on() >= 2):      # (at an inn's threshold the street's two go out first, then the room comes)
				l["cue"] = l["want"]
				p.stream = _streams[String(l["cue"])]
				if p.is_inside_tree():
					p.play(_u("from") * p.stream.get_length() * 0.9)      # a round thing may begin anywhere
		p.volume_db = linear_to_db(maxf(float(l["lin"]) * (float(l["near"]) if murmur else 1.0), 0.0001))


static func _is_murmur(cue: String) -> bool:
	return (cue.begins_with("pe_murmur") or cue.begins_with("pe_crowd")) and cue != "pe_crowd_battle"


## Murmurs that sound now, the room's too.
func _murmurs_on() -> int:
	var n := 0
	for l: Dictionary in _loops:
		n += int(_is_murmur(String(l["cue"])))
	return n


# ------------------------------------------------------------------ bells

func _bells(f: SoundFacts) -> void:
	var b: Dictionary = cfg.get("bells", {})
	# What has befallen, against what was known; the first look only learns it.
	var first := not _state.has("known")
	var siege := f.siege or ears.crises.has("siege")
	var burning := ears.crises.has("burning")
	var home := _town("home")
	if not first:
		if siege and not bool(_state.get("siege", false)):
			ring("siege", home)
		elif not siege and bool(_state.get("siege", false)):
			ring("peace", home)
		if burning and not bool(_state.get("burning", false)):
			raise_alarm(home)
	_state["known"] = true
	_state["siege"] = siege
	_state["burning"] = burning
	var h := floori(f.hour)
	if _hour >= 0 and h != _hour and posmod(h - _hour, 24) == 1 and f.place != SoundFacts.DUNGEON:
		var t := _nearest_bell(f)
		if not t.is_empty() and not siege and not f.talking:     # (a town besieged keeps its bells for that; and no hour is begun into a talk)
			if h == 21 and ears.curfew and t["id"] == "home":
				ring("curfew", t)
			elif h == 10 and ears.feast != "" and t["id"] == "home":
				ring("feast", t)
			else:
				var how := String(((b.get("hours", {}) as Dictionary).get(String(t["size"]), {}) as Dictionary).get(str(h), ""))
				var tongue := tongue_of(t)
				if not tongue.is_empty():
					how = "own" if str(h) in (tongue.get("hours", []) as Array) else ""
				if how != "":
					ring(how, t, posmod(h - 1, 12) + 1)
	_hour = h


func _town(id: String) -> Dictionary:
	for t: Dictionary in ears.towns:
		if String(t["id"]) == id:
			return t
	return {}


func _nearest_bell(f: SoundFacts) -> Dictionary:
	var best := {}
	for t: Dictionary in ears.towns:
		if String(t["size"]) != "" and (best.is_empty() or f.pos.distance_squared_to(t["bell"]) < f.pos.distance_squared_to(best["bell"])):
			best = t
	return best


## What the people of town `t` have in place of church bells (people.json, bells.tongues); {} for who has bells.
func tongue_of(t: Dictionary) -> Dictionary:
	var v: Variant = ((cfg.get("bells", {}) as Dictionary).get("tongues", {}) as Dictionary).get(String(t.get("culture", "")), {})
	return v if v is Dictionary else {}


## Rings `pattern` from town `t`'s bell: every stroke set down now, at its time, each to come through the air. `count`: how
## many rounds (the hour), 0 the pattern's own.
func ring(pattern: String, t: Dictionary, count := 0) -> bool:
	var b: Dictionary = cfg.get("bells", {})
	var tongue := tongue_of(t)
	var own: Dictionary = tongue.get("patterns", {})
	if t.is_empty() or String(t.get("size", "")) == "" or not (own.has(pattern) or (b.get("patterns", {}) as Dictionary).has(pattern)):
		return false
	var hour := pattern in ["count", "three", "own"]
	if not hour and now - float(_rung.get(pattern + String(t["id"]), -10000.0)) < float(b.get("again_s", 240.0)):
		return false
	if hour and _ringing():
		return false
	_rung[pattern + String(t["id"])] = now
	if not hour:                                     # what has befallen silences the hour
		for i in range(_queue.size() - 1, -1, -1):
			if _queue[i]["cls"] == &"bell":
				_queue.remove_at(i)
	var row: Array = own[pattern] if own.has(pattern) else b["patterns"][pattern]
	var base := "pe_%s_%s" % [row[0], t["size"]]
	if tongue.has("call"):
		base = String(tongue["short" if String(row[0]) == "bell" else "call"])
	var strokes := strokes_of(row, count if pattern == "count" else 0)
	var at: Vector3 = t["bell"]
	var way := facts.pos.distance_to(at) / float(cfg.get("speed_of_sound", 343.0))
	for s: Array in strokes:
		later(way + float(s[0]), &"bell", base, at, {"pitch": s[1], "top_db": float(b.get("hour_top_db", -9.0)) if hour else 3.0})
	if not hour:
		caption(("call_" if tongue.has("what") else "bell_") + pattern, at, way, t)
		if pattern in ["alarm", "siege"]:
			_ask_room(way + float((strokes[-1] as Array)[0]) + 2.0)
	return true


func _ringing() -> bool:
	for q: Dictionary in _queue:
		if q["cls"] == &"bell":
			return true
	return false


## The pattern's strokes: [[second, pitch]].
static func strokes_of(row: Array, count := 0) -> Array:
	var out: Array = []
	var t := 0.0
	for _r in (count if count > 0 else int(row[3])):
		for i in (row[1] as Array).size():
			out.append([t, float(row[1][i])])
			t += float(row[2][i])
		t += float(row[4])
	return out


## Fire, or worse: called out as this people calls it (data/cultures fire_customs.alarm); by the bell where there is one.
func raise_alarm(t: Dictionary) -> void:
	if t.is_empty() or now - float(_rung.get("alarm" + String(t["id"]), -10000.0)) < float((cfg.get("bells", {}) as Dictionary).get("again_s", 240.0)):
		return
	var b: Dictionary = cfg["bells"]
	var how := alarm_of(String(t.get("culture", "")))
	var cue := String(tongue_of(t).get("alarm", (b.get("alarm_by", {}) as Dictionary).get(how, "")))
	if how == "horn" and cue == "pe_horn_ox":          # as their hosts have it
		cue = "pe_horn_" + String(((cfg.get("host", {}) as Dictionary).get("horn", {}) as Dictionary).get(String(t.get("culture", "")), "ox"))
	if cue == "" and String(t.get("size", "")) != "":
		ring("alarm", t)
		return
	if cue == "":
		cue = "pe_alarm_shout"
	_rung["alarm" + String(t["id"])] = now
	var gap := float(b["alarm_gap_s"].get(cue, 2.0))
	var n := int(b["alarm_rounds"].get(cue, 6))
	var at: Vector3 = t.get("bell", t["pos"])
	var c := &"horn" if cue.begins_with("pe_horn") or cue.begins_with("pe_alarm") else &"drum"
	for i in n:
		later(facts.pos.distance_to(at) / 343.0 + gap * float(i) * (1.0 + 0.06 * (_u("alarm") - 0.5)), c, cue, at, {"db": -5.0})
	var said_as: String = {"pe_alarm_shout": "alarm_shout", "pe_drum_war": "alarm_drum", "pe_alarm_pipes": "alarm_pipes"}.get(cue, "alarm_horn" if cue.begins_with("pe_horn") else "alarm_iron")
	caption("call_alarm" if cue.begins_with("pe_call") else said_as, at, 0.0, t)
	_ask_room(gap * n)


static func alarm_of(culture: String) -> String:
	var doc: Variant = DataRoot.load_json("cultures/%s.json" % culture) if culture != "" else null
	return String(((doc as Dictionary).get("fire_customs", {}) as Dictionary).get("alarm", "bell")) if doc is Dictionary else "bell"


func _ask_room(seconds: float) -> void:
	var mix := ws.layer(&"mix") if ws != null else null
	if mix != null and mix.has_method(&"hold"):
		mix.call(&"hold", &"alarm", seconds)


# ------------------------------------------------------------------ what a people sings and prays (people.json, own)

## The song and the rite of whose town it is: read when he comes near, a few files, and let go when he is among others.
func _own_songs(f: SoundFacts) -> void:
	var o: Dictionary = cfg.get("own", {})
	if o.is_empty() or f.people == "" or f.town_near <= 0.0:
		return
	if f.people != _own_people:
		for cue: String in _own_cues:
			_streams.erase(cue)
			_ask.erase(cue)
		_own_people = f.people
		_own_cues.clear()
		for cue: String in [_own_cue("song", "man"), _own_cue("song", "woman"), _own_cue("rite")]:
			if ResourceLoader.exists(file_of(cue)):
				_own_cues.append(cue)
				_variants[cue] = [cue] as Array[String]
				_ask.append(cue)
		_own_at = {"song": now + _between("song", o["song"]["first_s"]), "rite": now + _between("rite", o["rite"]["first_s"])}
	if f.in_fight or f.siege or f.talking or not ears.crises.is_empty() or now < _own_until or _music_near():
		return
	var s: Dictionary = o["song"]
	if f.place != SoundFacts.INSIDE and now >= float(_own_at["song"]) and f.hour >= float(s["from"]) and f.hour < float(s["until"]):
		var a := _who_sings(s)
		if a != null:
			var sex := "woman" if _is_woman(a) else "man"
			if _begin_own("song", _own_cue("song", sex), (a.get(&"pos") as Vector3) + Vector3.UP * 1.5, s):
				singer = int(a.get(&"eid"))
				return
	var r: Dictionary = o["rite"]
	if not ears.temple.is_empty() and String(ears.temple["culture"]) in [f.people, ""] and now >= float(_own_at["rite"]) and f.hour >= float(r["from"]) and f.hour < float(r["until"]) \
			and f.pos.distance_to(ears.temple["pos"]) < float(_cls(&"rite").get("reach", 24.0)) - 2.0:
		_begin_own("rite", _own_cue("rite"), ears.temple["pos"], r)


func _own_cue(what: String, sex := "") -> String:
	return String(((cfg["own"] as Dictionary)[what] as Dictionary)["cue"]).replace("{people}", _own_people).replace("{sex}", sex)


func _begin_own(what: String, cue: String, at: Vector3, row: Dictionary) -> bool:
	if not _streams.has(cue) or not bool(play(StringName(what), cue, at, {"cue": cue, "pitch": 1.0}).get("playing", false)):
		return false
	_own_until = now + (_streams[cue] as AudioStream).get_length() + 4.0
	_own_at[what] = _own_until + _between(what, row["every_s"])
	return true


## The one whose work he hears, if it leaves breath to sing, if he is drawn and seen and grown, and nobody murmurs beside him.
func _who_sings(s: Dictionary) -> Object:
	if not _trade.begins_with("hand:"):
		return null
	for l: Dictionary in _murmurs:
		if String(l["cue"]) != "" and l["near"] != 0.0 and float(l["lin"]) > 0.0:
			return null
	for a: Object in ears.folk:
		if is_instance_valid(a) and _trade == "hand:%d" % int(a.get(&"eid")):
			var fit: bool = pose_of(a) in (s["poses"] as Array) and a.get(&"drawn") != false and String(a.get(&"age") if a.get(&"age") != null else "adult") != "child"
			return a if fit and (a.get(&"pos") as Vector3).distance_to(facts.pos) < float(_cls(&"song").get("reach", 13.0)) - 2.0 and _in_sight(a.get(&"pos")) else null
	return null


func _is_woman(a: Object) -> bool:
	var folk := ws.layer(&"voices") as FolkVoices if ws != null else null
	return folk != null and String(folk.who_of(a).get("sex", "")) == "f"


## Somebody sings at his work or is heard from the temple: the score waits till it is done (ScoreVoice).
func own_sounds() -> bool:
	return now < _own_until - 4.0


## Does other music sound, or somebody's tune within his hearing?
func _music_near() -> bool:
	var score := ws.layer(&"score") as ScoreVoice if ws != null else null
	return score != null and (score.sounding() or score.players != null and score.players.heard(facts))


# ------------------------------------------------------------------ hosts, sieges, battle

## The second loop is the battle's, a host's feet, the council's or the inn's: whichever there is, in this order.
func _host(f: SoundFacts) -> void:
	var h: Dictionary = cfg.get("host", {})
	var c: Dictionary = cfg.get("crowd", {})
	var l: Dictionary = _loops[1]
	l["want"] = ""
	if f.place == SoundFacts.DUNGEON:
		return
	for r: Dictionary in ears.hosts:
		_one_host(r, h, h["horn_every_s"])
	if not ears.camp.is_empty():
		var row: Dictionary = ears.camp.duplicate()
		row["id"] = -1
		row["dist"] = f.pos.distance_to(row["pos"])
		_one_host(row, h, h["camp_horn_every_s"])
	if not ears.battle.is_empty():
		var at: Vector3 = ears.battle["pos"]
		_set_loop_at(l, at + Vector3.UP, 14.0, float(h.get("battle_reach_m", 260.0)))
		l["want"] = "pe_crowd_battle"
		l["want_db"] = float(h.get("battle_db", -3.0)) + crowd_db(int(ears.battle.get("n", 20)), 24)
		if now >= _clash_at:
			_clash_at = now + _between("clash", h.get("clash_every_s", [0.25, 0.9]))
			var mats: Array[String] = ["shield", "shield", "mail", "plate", "wood", "leather"]
			var ways: Array[String] = ["edge", "blunt", "point"]
			play(&"clash", "pe_hit_%s_%s" % [ways[int(_u("w") * 2.99)], mats[int(_u("m") * 5.99)]], at + Vector3(_u("x") * 16.0 - 8.0, 1.2, _u("z") * 16.0 - 8.0), {"key": "clash"})
		caption("battle", at)
		return
	var near := _nearest_host()
	if not near.is_empty() and float(near["dist"]) < float(h.get("march_m", 320.0)):
		_set_loop_at(l, near["pos"], 20.0, float(h.get("march_m", 320.0)))
		l["want"] = "pe_march"
		l["want_db"] = float(h.get("march_db", -6.0))
		caption("march", near["pos"])
		return
	var cn: Dictionary = c.get("council", {})
	if not ears.council.is_empty() and _in_room(ears.council["pos"], cn) and f.hour >= float(cn.get("from", 10)) and f.hour < float(cn.get("until", 13)):
		_set_loop_at(l, (ears.council["pos"] as Vector3) + Vector3.UP * 1.6, 4.0, 40.0)
		l["want"] = String(cn["cue"])
		l["want_db"] = float(cn.get("db", -14.0))
		return
	var i: Dictionary = c.get("inn", {})
	if not ears.inn.is_empty() and _in_room(ears.inn["pos"], i) and f.hour >= float(i.get("from", 17)) and f.hour < float(i.get("until", 23)) and int(ears.inn["n"]) >= int(i.get("min", 2)):
		var talk_duck2 := ws.conductor.crowd_loop_duck_db() if (ws != null and ws.conductor != null) else (VoiceConductor.CROWD_DUCK_DB if f.talking else 0.0)
		_set_loop_at(l, (ears.inn["pos"] as Vector3) + Vector3.UP * 1.6, 5.0, 45.0)
		l["want"] = String(i["cue"])
		l["want_db"] = float(i.get("db", -14.0)) + crowd_db(int(ears.inn["n"]), int(i.get("full", 10))) + talk_duck2


## A room's murmur is for who is in the room: through the wall he would see nobody it comes from.
func _in_room(at: Vector3, row: Dictionary) -> bool:
	return facts.place == SoundFacts.INSIDE and not facts.talking and facts.pos.distance_to(at) <= float(row.get("within_m", 14.0))


func _nearest_host() -> Dictionary:
	var best := {}
	for r: Dictionary in ears.hosts:
		if best.is_empty() or float(r["dist"]) < float(best["dist"]):
			best = r
	return best


## One host: its horn from its own side at its own times; nearer, its drums.
func _one_host(r: Dictionary, h: Dictionary, every: Array) -> void:
	var id := int(r["id"])
	var d := float(r["dist"])
	var at: Vector3 = r["pos"]
	var cul := String(r.get("culture", ""))
	if not _host_at.has(id):
		_host_at[id] = {"horn": now + 2.0 + 8.0 * _u("h%d" % id), "drum": now + 14.0 + 20.0 * _u("d%d" % id)}
	var w: Dictionary = _host_at[id]
	if now >= float(w["horn"]) and d <= float(h.get("horn_m", 2400.0)):
		w["horn"] = now + _between("horn", every)
		var horns: Dictionary = h.get("horn", {})
		play(&"horn", "pe_horn_" + String(horns.get(cul, horns.get("", "ox"))), at, {"key": "horn"})
		caption("horn" if d > 300.0 else "horn_near", at, d / 343.0)
		_ask_room(d / 343.0 + 3.0)
	if now >= float(w["drum"]) and d <= float(h.get("drum_m", 800.0)):
		w["drum"] = now + _between("drum", h.get("drum_every_s", [24, 55]))
		var drums: Dictionary = h.get("drum", {})
		var beats: Dictionary = h.get("beat", {})
		var beat: Array = beats.get(cul, beats.get("", [0.56]))
		var t := d / float(cfg.get("speed_of_sound", 343.0))
		for _r in 4:
			for i in beat.size():
				later(t, &"drum", "pe_drum_" + String(drums.get(cul, drums.get("", "war"))), at, {"key": "drum", "db": 0.0 if i == 0 else -4.0})
				t += float(beat[i])
		caption("drums", at, t)


# ------------------------------------------------------------------ what others tell

## WorldSound.tell: something befell at `pos`: wedding, death, feast, alarm, cheer, or door:<what>.
func hear(what: String, pos: Vector3) -> void:
	if not pos.is_finite():
		pos = facts.pos + Vector3.UP
	if what.begins_with("door:"):
		door(what.substr(5), pos)
		if what == "door:locked":
			caption("locked", pos)
		return
	if what.begins_with("work:"):                       # the hero's own work, by a row of `shifts`
		own_hands(StringName(what.substr(5)), pos, facts.slot)
		return
	if what == "cheer":
		play(&"cheer", "pe_cheer", pos)
		return
	var t := {}
	for x: Dictionary in ears.towns:                    # the town it happened in rings for it, or the nearest bell
		if String(x["size"]) != "" and (t.is_empty() or pos.distance_squared_to(x["bell"]) < pos.distance_squared_to(t["bell"])):
			t = x
	if what == "alarm":
		raise_alarm(t)
	else:
		ring(what, t)
		if what == "wedding":
			play(&"cheer", "pe_cheer", pos)


# ------------------------------------------------------------------ words for him who does not hear it

func caption(key: String, at: Vector3, wait := 0.0, town := {}) -> bool:
	var c: Dictionary = cfg.get("captions", {})
	if now - float(_said_caption.get(key, -10000.0)) < float(c.get("again_s", 150.0)) or now - _caption_at < float(c.get("gap_s", 6.0)):
		return false
	var line := String((c.get("words", {}) as Dictionary).get(key, ""))
	if line == "":
		return false
	_said_caption[key] = now
	_caption_at = now
	var text := ThemeData.word("sound.%s" % key, line).replace("{dir}", way_to(at))
	if text.contains("{what}"):
		text = text.replace("{what}", ThemeData.word("sound.tongue_%s" % town.get("culture", ""), String(tongue_of(town).get("what", ""))))
	captions.append({"t": now + wait, "key": key, "text": text})
	if bank != null:
		bank.emit_caption(facts.slot, StringName("pe_" + key), text, SoundBank.BUS_SFX)
	return true


## Where `at` lies from him, in words (north is -Z).
func way_to(at: Vector3) -> String:
	var c: Dictionary = cfg.get("captions", {})
	var d := Vector2(at.x - facts.pos.x, at.z - facts.pos.z)
	if d.length() < 12.0:
		return ThemeData.word("sound.here", String(c.get("here", "close by")))
	var i := posmod(roundi(atan2(d.x, -d.y) / (TAU / 8.0)), 8)
	return ThemeData.word("sound.way_%d" % i, String((c.get("ways", []) as Array)[i]))


## For the gauge.
func row() -> Dictionary:
	return {"voices": voices(), "loaded": _streams.size(), "folk": ears.folk.size(), "crowd": _loops[0]["cue"], "afar": _loops[2]["cue"], "trade": _trade, "event": _loops[1]["cue"], "queue": _queue.size(), "refused": refused}
