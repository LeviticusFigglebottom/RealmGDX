extends SceneTree
## A walk of some minutes through a town, by the move keys, headless, and what is heard on it: the mixer's own output as a
## WAV, and four times a second every source that sounds at his ear, what it is, how loud, and whether there is a body at
## it. For the order of 31 December: a quiet bed and a few things one can point at.
##
##   REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/town_walk.gd -- town=home out=DIR [secs=600] [seed=11] [voices=few]
##   town: home (Belorgard, the first town) or big (the settlement of the country with the most houses)
##   writes walk_<town>.wav, walk_<town>.jsonl (one row a look) and walk_<town>_marks.json; tools/audio_synth/town_report.py sums them
##
## The clock runs from ten in the morning to noon in the first seven tenths, then stands in the evening from half past six.
## At one point he talks with somebody for some seconds (`talking` in the rows): what sounds under a talk is counted apart.
## The mixer of the dummy driver runs in real time: ten minutes take ten minutes.

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const LOOK_S := 0.25
const BODY_M := 2.2                       # so far from its body a sound may stand (a head, a tool's reach)

var args := {"town": "home", "out": "user://walk", "secs": "600", "seed": "11", "voices": ""}
var g: HeardGauge
var p: QP
var v: LivingValley
var rec: WorldRecorder
var out: FileAccess
var marks: Array = []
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
	v.set_live_weather("clear")
	_clock(10.0)
	if String(args["voices"]) != "":
		v.sound_bank._prefs.set_pref(0, "audio.passing_voices", args["voices"])
	var way := _way_home() if args["town"] == "home" else _way_big()
	if way.is_empty():
		print("WALK: no way")
		quit(1)
		return
	LJ.stand(v, way[0][1])
	await p.idle(12.0)                                  # the town wakes, the fades have run, the files are read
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
		await p.walk_keys(to[1], 2.0, minf(70.0, _secs - _t))
		await p.close_all()
		if _t < _secs and i % 2 == 0:
			_mark(String(to[0]) + ", standing")
			await p.idle(minf(8.0, _secs - _t))
		if not talked and _t > _secs * 0.35:
			talked = await _talk()
	process_frame.disconnect(_frame)
	var pcm := rec.stop()
	var err := WorldRecorder.save_wav(pcm, _base() + ".wav")
	out.flush()
	var f := FileAccess.open(_base() + "_marks.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(marks, " "))
	f.close()
	print("WALK %s: %.0f s recorded, lost %d, error %d; talked %s; script errors %d %s" % [args["town"], pcm.size() / _rate, rec.lost, err, talked, p.trap.count, str(p.trap.lines.slice(0, 6))])
	await p.finish()
	g.free()
	quit(0)


func _base() -> String:
	return String(args["out"]).path_join("walk_" + String(args["town"]))


func _mark(what: String) -> void:
	marks.append({"at_s": snappedf(rec.frames.size() / _rate, 0.1), "what": what})


func _clock(hour: float) -> void:
	var m := fposmod(hour * 60.0, 1440.0)
	v.session.weather_sim.hour = int(m / 60.0)
	v.session.weather_sim.minute = int(fposmod(m, 60.0))
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set(&"hour_of_day", m / 60.0)
	if v.ai_director != null and v.ai_director.clock != null:
		v.ai_director.clock.set_minute(m)


# ------------------------------------------------------------------ the ways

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
	var rows: Array = [["its middle", Vector3(at.x + 3.0, 0, at.y + 3.0)]]
	var streets: Array = (town.rec.get("streets", []) as Array).duplicate()
	streets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["points"] as PackedVector2Array).size() > (b["points"] as PackedVector2Array).size())
	for st: Dictionary in streets.slice(0, 5):
		var pts: PackedVector2Array = st["points"]
		for k: float in [0.25, 0.75]:
			var q := pts[int(k * (pts.size() - 1))]
			if q.distance_to(at) < 90.0:
				rows.append(["a street", Vector3(q.x, 0, q.y)])
		rows.append(["its middle", Vector3(at.x + 3.0, 0, at.y - 3.0)])
	return rows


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
		var u := _t / _secs
		_clock(10.0 + 2.1 * u / 0.7 if u < 0.7 else 18.5 + (u - 0.7) / 0.3)
	if _t - _look < LOOK_S:
		return
	_look = _t
	var folk := _folk()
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
			row["me"] = snappedf(Vector2(at.x, at.z).distance_to(_here()), 0.1)
			var least := INF
			for a: Object in folk:
				least = minf(least, _flat(a).distance_to(Vector2(at.x, at.z)))
			row["body"] = least <= BODY_M
		on.append(row)
	var near := 0
	for a: Object in folk:
		near += int(_flat(a).distance_to(_here()) <= 10.0)
	out.store_line(JSON.stringify({"t": snappedf(_t, 0.01), "h": snappedf(g.facts.hour, 0.01) if g.facts != null else 0.0, "talk": v.hud_orchestrator.is_dialogue_open(),
		"pos": [snappedf(_here().x, 0.1), snappedf(_here().y, 0.1)], "folk": folk.size(), "near": near, "town": snappedf(g.facts.town_near, 0.01) if g.facts != null else 0.0, "on": on}))


## What a cue is, for the count: "voice" is every made-up throat, alone or by the dozen.
static func kind_of(cue: String, bus: String) -> String:
	if bus == "Music":
		return "music"
	for row: Array in [["pl_town_air", "bed"], ["pl_town", "voice"], ["pe_crowd", "voice"], ["pe_babble", "voice"], ["pe_laugh", "voice"], ["vo_", "voice"],
			["pe_tool", "work"], ["pe_step", "step"], ["pe_run", "step"], ["pe_land", "step"], ["pe_gear", "step"], ["pe_door", "door"],
			["pe_bell", "bell"], ["pe_toll", "bell"], ["pl_hearth", "fire"], ["pl_", "bed"]]:
		if cue.begins_with(row[0]):
			return row[1]
	return "ui" if bus == "UI" else "other"
