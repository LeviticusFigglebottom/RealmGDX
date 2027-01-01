extends SceneTree
## A real valley with the people's voices, by the clock: who muttered, in which voice, under which line; what the tavern
## sings; how bad a fight is taken to be; what it cost. Not in the CI (it takes the whole valley).
##   godot --headless --path game --script res://audio/world/tests/live_voices.gd

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var p: QP
var v: LivingValley
var ws: WorldSound
var fv: FolkVoices
var s: ScoreVoice
var barks: Array = []
var bad := 0
var top := 0.0


func _initialize() -> void:
	OS.set_environment("REALM_WORLD_SOUND", "1")
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _hour(h: float) -> void:
	v.session.weather_sim.hour = int(h)
	v.session.weather_sim.minute = int(fposmod(h * 60.0, 60.0))
	if v.ai_director != null and v.ai_director.clock != null:
		v.ai_director.clock.set_minute(h * 60.0)


func _want(ok: bool, what: String) -> void:
	bad += 0 if ok else 1
	print("VOICES %s %s" % ["ok  " if ok else "FAIL", what])


func _watch() -> void:
	top = maxf(top, ws.facts.peril)


func _on_said(who: String, line: String, _o: Dictionary) -> void:
	barks.append([who, line])


func _stay(name: String, at: Vector3, h: float, sec: float) -> Array[Dictionary]:
	_hour(h)
	LJ.stand(v, at)
	await p.idle(1.5)
	fv.said.clear()
	barks.clear()
	var t0 := fv.now
	await p.idle(sec)
	print("VOICES %s: %d mutters in %.0f s, %d barks %s; people '%s', %s" % [name, fv.said.size(), fv.now - t0, barks.size(), barks, ws.facts.people, fv.row()])
	for r: Dictionary in fv.said.slice(0, 12):
		print("   %6.1f %s %s take %d %s, %.2f s, pitch %.3f, %.1f m" % [float(r["t"]) - t0, r["why"], r["name"], r["take"], r["mood"], r["s"], r["pitch"], (r["pos"] as Vector3).distance_to(ws.facts.pos)])
	return fv.said.duplicate()


func _run() -> void:
	p = QP.new(self, "live_voices")
	if not await p.boot(false, "old_empire", 11):
		quit(1)
		return
	v = p.v
	ws = WorldSound.of(v)
	fv = ws.layer(&"voices") as FolkVoices if ws != null else null
	_want(fv != null and fv.is_inside_tree(), "the voices stand in the live valley")
	if fv == null:
		quit(1)
		return
	s = ws.layer(&"score") as ScoreVoice
	v.sound_bank._prefs.set_pref(0, "audio.passing_voices", "many")      # off by default: here they are asked for
	v.set_live_weather("clear")
	await p.idle(2.0)
	v.ai_director.gate.said.connect(_on_said)
	_want(v.ai_director.gate.is_connected(&"said", fv._on_gate), "they hear the gate")
	var green: Vector3 = v.world.world_pos(Vector3(v.world.anchors["green_centre"]))
	var all: Array[Dictionary] = []
	all.append_array(await _stay("the green, 09:30", green, 9.5, 60.0))
	all.append_array(await _stay("the forge, 11:00", v.world.smithy_pos + Vector3(0, 0, 4.5), 11.0, 30.0))
	all.append_array(await _stay("the green, 17:30", green, 17.5, 60.0))
	_want(all.size() > 0, "somebody muttered (%d)" % all.size())
	var wrong: Array = []
	var by := {}
	for r: Dictionary in all:
		var a: ValleyResidents.Agent = null
		for q: ValleyResidents.Agent in v.ai_director.residents.agents:
			if q.eid == int(r["id"]):
				a = q
		if a == null:
			continue
		var w := fv.who_of(a)
		if fv.throat_of(int(r["id"]), w["people"], w["sex"], w["age"])["name"] != r["name"]:
			wrong.append([a.speaker, w, r["name"]])
		by[a.speaker] = r["name"]
	_want(wrong.is_empty(), "each in the voice of who he is: %s %s" % [by, wrong])
	var talk_over := fv.said.size()
	ws.facts.talking = true
	# A line said by the game's own door while he listens to somebody.
	fv.tick(0.0, ws.facts)
	_want(not fv.utter({"id": 1}, "Good day.", ws.facts.pos) and fv.said.size() == talk_over, "not while somebody talks with him")
	# The tavern, evening.
	_hour(20.0)
	LJ.stand(v, v.world.world_pos(Vector3(v.world.anchors.tavern_door)))
	s.log_.clear()
	for i in 150:
		await p.idle(1.0)
		if s.log_.any(func(e: Dictionary) -> bool: return e["what"] == "tune" and e["sung"] != ""):
			break
		s.players._left = minf(s.players._left, 1.0)          # (tunes are cut short: we wait for the song)
	print("VOICES tavern: ", s.log_.filter(func(e: Dictionary) -> bool: return e["what"] in ["tune", "players"]), " ", s.players.row())
	_want(s.log_.any(func(e: Dictionary) -> bool: return e["what"] == "tune" and e["sung"] != ""), "somebody sings in the Flagon in the evening")
	print("VOICES songs of the world: ", ScorePlayers.songs_of(v))
	var crowd := SettlementTalk.crowd_of(v)
	if crowd != null and not crowd.towns.is_empty():
		var seen := {}
		for tw: SettlementCrowd.Town in crowd.towns:
			var cul := String(tw.rec.get("culture", ""))
			if seen.has(cul) or seen.size() >= 3:
				continue
			seen[cul] = true
			var at: Vector2 = tw.rec["pos"]
			var got := await _stay("%s (%s), 10:00" % [tw.rec.get("id"), cul], Vector3(at.x + 3.0, 0, at.y + 3.0), 10.0, 45.0)
			_want(got.all(func(r: Dictionary) -> bool: return String(r["name"]).begins_with("vo_" + cul)), "in a town of the %s only their voices" % cul)
			_hour(20.0)
			await p.idle(20.0)
			print("VOICES its inn: ", ws.layer(&"people").get(&"ears").inn, " ", s.players.row())
	_hour(11.0)
	var crag: Vector3 = v.world.watchtower_pos
	LJ.stand(v, Vector3(crag.x + 9.0, 0, crag.z))
	await p.idle(1.0)
	s.log_.clear()
	process_frame.connect(_watch)
	await p.fight(25.0, "outlaws")
	process_frame.disconnect(_watch)
	print("VOICES a fight: peril up to %.2f, %s" % [top, s.log_])
	var us: PackedInt64Array = []
	for i in 600:
		await process_frame
		var t1 := Time.get_ticks_usec()
		fv.tick(0.0, fv._facts)
		us.append(Time.get_ticks_usec() - t1)
	us.sort()
	print("VOICES cost: a frame median %d us, 99 of 100 %d us; %d files held" % [us[300], us[594], fv._streams.size()])
	print("VOICES script errors %d %s" % [p.trap.count, str(p.trap.lines.slice(0, 8))])
	_want(p.trap.count == 0, "no script error")
	print("LIVE VOICES: %d failed" % bad)
	await p.finish()
	quit(1 if bad > 0 else 0)
