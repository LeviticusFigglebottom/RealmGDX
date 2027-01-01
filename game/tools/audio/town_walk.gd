extends SceneTree
## A walk of some minutes through a town, by the move keys, headless, and what is heard on it: the mixer's own output as a
## WAV, and four times a second every source that sounds at his ear, what it is, how loud, and whether there is a body at
## it. For the order of 31 December: a quiet bed and a few things one can point at.
##
##   REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/town_walk.gd -- town=home out=DIR [secs=600] [seed=11] [voices=few] [day=market] [weather=rain] [name=NAME]
##   town: home (Belorgard, the first town), big (the settlement of the country with the most houses) or inn (Belorgard's
##   Flagon in the evening, from within, and out of its door and in again)
##   writes walk_<name>.wav, walk_<name>.jsonl (one row a look) and walk_<name>_marks.json (name: the town, if not given); tools/audio_synth/town_report.py sums them
##
## The clock runs as in play, twenty minutes in one, from ten in the morning, and for the last three tenths from half past
## six. It is set only at those two moments: a clock that is set anew each second seats the first town's people each time,
## and nobody there walks (so it was in the walks of 31 December).
## At one point he talks with somebody for some seconds (`talking` in the rows): what sounds under a talk is counted apart.
## The mixer of the dummy driver runs in real time: ten minutes take ten minutes.

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const LOOK_S := 0.25
const BEAST_M := 4.0                      # a great beast's mouth is that far from its middle
const BODY_M := 2.2                       # so far from its body a sound may stand (a head, a tool's reach)

var args := {"town": "home", "out": "user://walk", "secs": "600", "seed": "11", "voices": "", "day": "", "weather": "clear", "name": ""}
var g: HeardGauge
var p: QP
var v: LivingValley
var rec: WorldRecorder
var out: FileAccess
var marks: Array = []
var carried := 0
var _evening := false
var town: SettlementCrowd.Town = null
var _t := 0.0
var _look := 0.0
var _clock_at := 0.0
var _secs := 600.0
var _rate := 48000.0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	_secs = float(args["secs"])
	_rate = AudioServer.get_mix_rate()
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(args["out"])
	g = HeardGauge.mount(self)
	p = QP.new(self, "town_walk_" + String(args["town"]))
	if not await p.boot(false, "old_empire", int(args["seed"])):
		print("WALK: no journey")
		quit(1)
		return
	v = p.v
	v._mount_ai_stack(true)                             # headless boots without the first town's bodies, and a sound would stand beside nobody
	v.sound_bank.enforce_cue_cooldown_in_headless = true
	g.host = v
	v.set_live_weather(String(args["weather"]))
	_clock(_first_hour())
	if String(args["voices"]) != "":
		v.sound_bank._prefs.set_pref(0, "audio.passing_voices", args["voices"])
	var way := _way()
	if way.is_empty():
		print("WALK: no way")
		quit(1)
		return
	LJ.stand(v, way[0][1])
	await p.idle(12.0)                                  # the town wakes, the fades have run, the files are read
	var pv := WorldSound.of(v).layer(&"people")
	for i in 60:                                        # (on a slow machine that takes more frames than there are yet)
		if bool(pv.call(&"is_loaded")):
			break
		await p.idle(1.0)
	if town != null:
		way = _round()
	await _settle()
	print("WALK way: %d places" % way.size())
	out = FileAccess.open(_base() + ".jsonl", FileAccess.WRITE)
	rec = WorldRecorder.new()
	rec.start(20.0)
	process_frame.connect(_frame)
	var i := 0
	var talked := false
	while _t < _secs:
		i += 1
		var to: Array = way[i % way.size()]
		_mark(String(to[0]))
		await _go(to[1])
		if _t < _secs and i % 2 == 0:
			_mark(String(to[0]) + ", standing")
			await p.idle(minf(6.0, _secs - _t))
		if not talked and _t > _secs * 0.35:
			talked = await _talk()
	process_frame.disconnect(_frame)
	var pcm := rec.stop()
	var err := WorldRecorder.save_wav(pcm, _base() + ".wav")
	out.flush()
	var f := FileAccess.open(_base() + "_marks.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(marks, " "))
	f.close()
	print("WALK %s: %.0f s recorded, lost %d, error %d; talked %s; carried %d times; script errors %d %s" % [args["town"], pcm.size() / _rate, rec.lost, err, talked, carried, p.trap.count, str(p.trap.lines.slice(0, 6))])
	await p.finish()
	g.free()
	quit(0)


func _base() -> String:
	return String(args["out"]).path_join("walk_" + String(args["name"] if args["name"] != "" else args["town"]))


func _mark(what: String) -> void:
	marks.append({"at_s": snappedf(rec.frames.size() / _rate, 0.1), "what": what})


## The clock is set, and runs on from there.
func _clock(hour: float) -> void:
	var c := v.ai_director.clock
	c.set_minute(hour * 60.0, c.day() - posmod(c.day() - c.market_day_offset, c.market_day_every) if args["day"] == "market" else -1)
	c.set_free_running()
	_follow_clock()


## The sky and the weather's own clock go with it.
func _follow_clock() -> void:
	var m := v.ai_director.clock.minute_f()
	v.session.weather_sim.hour = int(m / 60.0)
	v.session.weather_sim.minute = int(fposmod(m, 60.0))
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set(&"hour_of_day", m / 60.0)


# ------------------------------------------------------------------ the ways

# What place_walk.gd has otherwise, for the places that are no town.

func _first_hour() -> float:
	return 18.5 if args["town"] == "inn" else 10.0


func _has_evening() -> bool:
	return args["town"] != "inn"


func _way() -> Array:
	return _way_big() if args["town"] == "big" else (_way_inn() if args["town"] == "inn" else _way_home())


## Once he stands there, before anything is written down.
func _settle() -> void:
	pass


## Where beasts and foes have their bodies.
func _beasts() -> PackedVector3Array:
	var out_ := PackedVector3Array()
	var cv: Variant = v.ai_director.voices
	if cv is CreatureVoices:
		for id: int in (cv as CreatureVoices)._rec:
			var at: Variant = (cv as CreatureVoices)._rec[id].get("p")
			if at is Vector3:
				out_.append(at)
		if (cv as CreatureVoices).fighters.is_valid():      # (who fights has his place in these rows)
			for row: Dictionary in ((cv as CreatureVoices).fighters.call() as Array):
				out_.append(row.get("pos", Vector3.INF))
	return out_


func _way_home() -> Array:
	var w := v.world
	var c := w.world_pos(Vector3(w.anchors["green_centre"]))
	var rows: Array = [["the green", c], ["the smithy", w.smithy_pos + Vector3(0, 0, 4.5)], ["over the green", c + Vector3(16, 0, 10)]]
	if w.anchors.has("tavern_door"):
		rows.append(["the inn's door", w.world_pos(Vector3(w.anchors["tavern_door"])) + Vector3(0, 0, 3)])
	var lm: Dictionary = w.get_landmarks()
	for k: String in lm:
		if lm[k] is Vector3 and (lm[k] as Vector3).distance_to(c) < 60.0 and (lm[k] as Vector3).distance_to(c) > 12.0 and rows.size() < 10:
			rows.append([k.replace("_", " "), lm[k]])
	return rows


## The Flagon's hall: its middle, its corners, out of the door and in again.
func _way_inn() -> Array:
	var e := FlagonDoor.of(v).entry()
	if not FlagonDoor.of(v).own_hall() or not e.has("room_center"):
		return []
	var mid: Vector3 = e["room_center"]
	var od := (e["out_dir"] as Vector3).normalized()
	var side := od.cross(Vector3.UP)
	return [["the hall's middle", mid], ["the hall, one side", mid + side * 2.0], ["the hall, at the door", (e["door"] as Vector3) - od * 1.5], ["outside its door", (e["door"] as Vector3) + od * 3.0],
		["the green before it", (e["door"] as Vector3) + od * 14.0], ["the hall, at the door", (e["door"] as Vector3) - od * 1.5], ["the hall, the other side", mid - side * 2.0]]


## The settlement with the most houses: its middle, then the doors of its workplaces and along its longest streets.
func _way_big() -> Array:
	var crowd := SettlementTalk.crowd_of(v)
	if crowd == null or crowd.towns.is_empty():
		return []
	for tw: SettlementCrowd.Town in crowd.towns:
		if town == null or (tw.rec["buildings"] as Array).size() > (town.rec["buildings"] as Array).size():
			town = tw
	var at: Vector2 = town.rec["pos"]
	print("WALK big: %s '%s', %s, %d houses" % [town.rec.get("id"), town.rec.get("name", ""), town.rec.get("tier"), (town.rec["buildings"] as Array).size()])
	return [["its middle", Vector3(at.x + 3.0, 0, at.y + 3.0)]]


## A round through the big town, once it is awake and its streets are known: from its middle to the corner farthest from
## all before it within 80 m, and so on, past the middle each third time.
func _round() -> Array:
	var at: Vector2 = town.rec["pos"]
	var middle := ["its middle", Vector3(at.x + 3.0, 0, at.y + 3.0)]
	var rows: Array = [middle]
	var been := [at]
	for i in 12:
		var best := Vector2.INF
		var far := 0.0
		for q: Vector2 in town.nodes:
			var least := INF
			for w: Vector2 in been:
				least = minf(least, w.distance_to(q))
			if q.distance_to(at) < 80.0 and least > far and not _streets(at, q).size() < 2:
				far = least
				best = q
		if not best.is_finite():
			break
		been.append(best)
		rows.append(["a street", Vector3(best.x, 0, best.y)])
		if i % 3 == 2:
			rows.append(middle)
	return rows


## By the ways its people walk, with the move keys; where he hangs on a corner the harness carries him to the next bend at
## walking pace (`carried` counts those).
func _go(to: Vector3) -> void:
	var here := _here()
	var there := Vector2(to.x, to.z)
	var pts: PackedVector2Array = v.ai_director.residents.nav.plain_path(here, there) if town == null else _streets(here, there)
	for q: Vector2 in pts:
		if _t >= _secs:
			return
		if q.distance_to(_here()) < 1.5:
			continue
		var at := Vector3(q.x, 0, q.y)
		var left: float = await p.walk_keys(at, 1.2, 4.0 + q.distance_to(_here()))
		if p.panel() != "":
			await p.close_all()
		if left > 2.5:
			carried += 1
			await LJ.walk_to(self, v, at, 0.5)


## The way over the town's own graph of streets, the nodes from the one nearest `a` to the one nearest `b`.
func _streets(a: Vector2, b: Vector2) -> PackedVector2Array:
	var from := _node(a)
	var to := _node(b)
	var dist := {from: 0.0}
	var prev := {}
	var open := [from]
	while not open.is_empty():
		var best: int = open[0]
		for n: int in open:
			best = n if float(dist[n]) < float(dist[best]) else best
		open.erase(best)
		if best == to:
			break
		for n: int in town.adj[best]:
			var d := float(dist[best]) + town.nodes[best].distance_to(town.nodes[n])
			if d < float(dist.get(n, INF)):
				dist[n] = d
				prev[n] = best
				if not open.has(n):
					open.append(n)
	var out_ := PackedVector2Array([town.nodes[to]])
	while prev.has(to):
		to = prev[to]
		out_.insert(0, town.nodes[to])
	return out_


func _node(q: Vector2) -> int:
	var best := 0
	for i in town.nodes.size():
		if town.nodes[i].distance_squared_to(q) < town.nodes[best].distance_squared_to(q):
			best = i
	return best


## He talks with whoever stands nearest: the real key, some seconds, and out again.
func _talk() -> bool:
	var near: Object = null
	for a: Object in _folk():
		if near == null or _flat(a).distance_to(_here()) < _flat(near).distance_to(_here()):
			near = a
	if near == null or _flat(near).distance_to(_here()) > 30.0:
		return false
	_mark("going to talk")
	for _try in 3:
		if not is_instance_valid(near):
			return false
		var q := _flat(near)
		await p.walk_keys(Vector3(q.x, 0, q.y), 1.6, 12.0)
		p.look_at(near.get(&"pos"))
		await p.frames(8)
		await p.key("E")
		await p.idle(1.5)
		if v.hud_orchestrator.is_dialogue_open():
			_mark("a talk")
			await p.idle(15.0)
			await p.close_all()
			_mark("after the talk")
			return true
		await p.close_all()
	return false


# ------------------------------------------------------------------ a look

func _here() -> Vector2:
	return Vector2(v.player_actor.global_position.x, v.player_actor.global_position.z)


static func _flat(a: Object) -> Vector2:
	var q: Vector3 = a.get(&"pos")
	return Vector2(q.x, q.z)


func _folk() -> Array:
	var out_: Array = []
	for a: ValleyResidents.Agent in v.ai_director.residents.agents:
		if a.drawn and a.phase != ValleyResidents.PH_AWAY and a.phase != ValleyResidents.PH_INDOORS:
			out_.append(a)
	var crowd := SettlementTalk.crowd_of(v)
	if crowd != null:
		for tw: SettlementCrowd.Town in crowd.towns:
			if tw.live:
				for b: SettlementCrowd.Agent in tw.agents:
					if b.drawn:
						out_.append(b)
	return out_


func _frame() -> void:
	rec.pump()
	_t = rec.frames.size() / _rate
	if _t - _clock_at >= 1.0:
		_clock_at = _t
		if not _evening and _has_evening() and _t >= _secs * 0.7:
			_evening = true
			_clock(18.5)
		_follow_clock()
	if _t - _look < LOOK_S:
		return
	_look = _t
	var folk := _folk()
	var beasts := _beasts()
	var ear := g.ear()
	var on: Array = []
	for id: int in g._voices:
		var x: HeardGauge.Voice = g._voices[id]
		if x.row.is_empty() or not x.was_on or not is_instance_valid(x.node) or float(x.row["_now"]) <= HeardGauge.AUDIBLE_DB:
			continue
		var cue := String(x.row["cue"])
		var row := {"c": cue, "k": kind_of(cue, String(x.row["bus"])), "db": snappedf(float(x.row["_now"]), 0.1), "n": id}
		if x.kind == 1:
			var at := (x.node as Node3D).global_position
			row["m"] = snappedf(at.distance_to(ear), 0.1)
			row["at"] = [snappedf(at.x, 0.1), snappedf(at.z, 0.1)]
			row["me"] = snappedf(Vector2(at.x, at.z).distance_to(_here()), 0.1)
			var least := INF
			for a: Object in folk:
				least = minf(least, _flat(a).distance_to(Vector2(at.x, at.z)))
			if row["k"] == "beast":
				least = INF
				for q: Vector3 in beasts:
					least = minf(least, Vector2(q.x, q.z).distance_to(Vector2(at.x, at.z)))
			row["body"] = least <= (BEAST_M if row["k"] == "beast" else BODY_M)
		on.append(row)
	var near := 0
	var stand: Array = []                              # of those within 10 m who stand: how far from him, how far from the next who stands
	for a: Object in folk:
		if _flat(a).distance_to(_here()) > 10.0:
			continue
		near += 1
		if float(a.get(&"speed_now")) > 0.25:
			continue
		var next := INF
		for b: Object in folk:
			if b != a and float(b.get(&"speed_now")) <= 0.25:
				next = minf(next, _flat(a).distance_to(_flat(b)))
		stand.append([snappedf(_flat(a).distance_to(_here()), 0.1), snappedf(minf(next, 99.0), 0.1)])
	out.store_line(JSON.stringify({"t": snappedf(_t, 0.01), "h": snappedf(g.facts.hour, 0.01) if g.facts != null else 0.0, "talk": v.hud_orchestrator.is_dialogue_open(),
		"pos": [snappedf(_here().x, 0.1), snappedf(_here().y, 0.1)], "folk": folk.size(), "near": near, "stand": stand, "asked": _asked(), "town": snappedf(g.facts.town_near, 0.01) if g.facts != null else 0.0, "place": String(g.facts.place) if g.facts != null else "", "walking": folk.filter(func(a: Object) -> bool: return float(a.get(&"speed_now")) > 0.25).size(), "on": on}))


## What the people's layer wants of its murmurs now, for whoever asks why one is not heard: [cue, dB, how much of it is there, his distance's part].
func _asked() -> Array:
	var pv := WorldSound.of(v).layer(&"people") if WorldSound.of(v) != null else null
	if pv == null or pv.get(&"_murmurs") == null:
		return []
	return (pv.get(&"_murmurs") as Array).map(func(l: Dictionary) -> Array: return [l["want"], snappedf(float(l["want_db"]), 0.1), snappedf(float(l["lin"]), 0.001), snappedf(float(l["near"]), 0.01)])


## What a cue is, for the count: "voice" is every made-up throat, alone or by the dozen.
static func kind_of(cue: String, bus: String) -> String:
	if bus == "Music":
		return "music"
	for row: Array in [["pl_town_air", "bed"], ["pl_town", "voice"], ["pl_whispers", "voice"], ["pl_murmur", "voice"], ["pl_moan", "voice"], ["(VoicePlayer)", "hero"], ["pe_crowd", "voice"], ["pe_murmur", "voice"], ["pe_babble", "voice"], ["pe_laugh", "voice"], ["vo_", "voice"],
			["pe_tool", "work"], ["pe_step", "step"], ["pe_run", "step"], ["pe_land", "step"], ["pe_gear", "step"], ["pe_door", "door"],
			["pe_bell", "bell"], ["pe_toll", "bell"], ["pl_hearth", "fire"], ["pl_", "bed"]]:
		if cue.begins_with(row[0]):
			return row[1]
	if _beast_cues.is_empty():
		for l: String in ["creature_sounds", "mount_sounds"]:
			for row: Dictionary in (JSON.parse_string(FileAccess.get_file_as_string("res://audio/%s.json" % l)) as Dictionary)["sounds"]:
				_beast_cues[String(row["name"])] = true
	return "ui" if bus == "UI" else ("beast" if _beast_cues.has(cue) else "other")


static var _beast_cues: Dictionary = {}
