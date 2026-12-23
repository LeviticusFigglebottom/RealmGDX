extends SceneTree
## A real session headless, and what a player hears in it (HeardGauge): New Journey by the menu's own steps, then one
## scenario a run, by keys where the project's drivers have keys (QA's qa_play_lib) and set down by the harness where not.
##
##   REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/heard_session.gd -- scen=night [out=DIR] [seed=11]
##   rec=1: the mixer's own output of the whole run goes to heard_<scen>.wav, with the second each scene begins in
##   heard_<scen>_scenes.json (world_recorder.gd of the mix lane; effects on Master run before its mute)
##   seed=3 with scen=siege (it begins as "A Land at War"); REALM_REGION=1 with scen=biomes (the open country)
##   scen=round3 place=square|wood|under|site hours=0,3,6 stay=80 (REALM_REGION=1): stands at one place at each of these hours,
##   the clock running as in play; heard_round3_<place>_<hour>.json: all that sounds five times a second, and its judgement
##   by data/audio/day_rule.json (day_rule.gd). tools/audio_synth/day_table.py makes the table and the picture.
##   scen: day night weather forge inn barrow vault ride fight siege biomes cost beds menu housefire round3
##
## Headless hides sound that a player hears. What this driver does about each (nothing of it is reported as silence):
##   - Master is muted by every check and by the game itself headless: the gauge leaves that mute out.
##   - WaterVoice and NatureVoice are made only with the visuals: made here, wired as ValleyWorld wires them.
##     The meadow's carpet, whose `calm` stills the birds in rain and storm, is stood in for by its table.
##   - The bank's cooldown (0.14 s a cue) is off headless: switched on here.
##   - The title's music and clicks (MainMenu._own_sound) are not made headless: "menu" makes them with the same calls.
##   - A bolt's own sound at its landing (LivingValley, on_spell_event) is left out headless: from the code, in HEARD.md.
##   - The camera is the ear in play; headless the third-person camera stands too, and where there is none, his head.

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")
const DayRule := preload("res://tools/audio/day_rule.gd")

var g: HeardGauge
var p: QP
var v: LivingValley
var carpet: GroundCarpet
var rec: WorldRecorder
var rec_marks: Array = []
var args := {"preset": "old_empire", "rec": "0", "scen": "day", "out": "user://heard", "seed": "11", "place": "square", "hours": "0,3,6,9,12,15,18,21", "stay": "80"}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	_run.call_deferred()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(args["out"])
	var scen: String = args["scen"]
	var file := scen if scen != "round3" else "round3_%s_%s" % [args["place"], String(args["hours"]).replace(",", "-")]
	g = HeardGauge.mount(self, String(args["out"]).path_join("heard_%s.jsonl" % file))
	if args["rec"] == "1":
		rec = WorldRecorder.new()
		rec.start(20.0)
		process_frame.connect(_rec_frame)
	if scen in ["beds", "menu", "housefire"]:
		await call("_" + scen)
	else:
		p = QP.new(self, "heard_" + scen)
		var up: bool = await _boot_war() if scen == "siege" else await p.boot(false, String(args["preset"]), int(args["seed"]))
		if not up:
			print("HEARD: no journey")
			quit(1)
			return
		v = p.v
		_like_play()
		await call("_" + scen)
	var sums := g.finish()
	_rec_save(file)
	print("\n===== HEARD %s (seed %s) =====" % [scen, args["seed"]])
	for s: Dictionary in sums:
		if s["scene"] != "start":
			print(HeardGauge.text(s))
	if p != null:
		print("script errors %d %s" % [p.trap.count, str(p.trap.lines.slice(0, 8))])
		await p.finish()
	if carpet != null:
		carpet.free()
	g.free()
	quit(0)


## "A Land at War" through the menu, as test_n_siege_look_e2e begins it: a country grown for five years has hosts on the
## road, a journey by the wizard has none in its first sixty days.
func _boot_war() -> bool:
	const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
	var tmp := OS.get_user_data_dir().path_join("heard_siege")
	DirAccess.make_dir_recursive_absolute(tmp)
	var launcher: RealmLauncher = FD.make_launcher(self, tmp, "heard_siege")
	await p.frames(3)
	var menu := launcher.menu_node
	menu.select_experience("war")
	menu.set_world_seed(int(args["seed"]))
	menu.start_watch_world(5)
	var ch: Object = menu.watch_mode.ch
	var gen := menu.spawn_picker.generate_backgrounds(ch, int((menu.spawn_picker.inspect_settlements(ch)[0] as Dictionary).id), 0)
	menu.spawn_picker.select_background(0, String(((gen.get("backgrounds", []) as Array)[0] as Dictionary).id))
	var made := menu.launch_new_world()
	await p.frames(4)
	p.v = launcher.active_world as LivingValley
	p.j = {"ok": p.v != null, "launcher": launcher, "v": p.v, "tmp": tmp}
	if p.v == null or not bool(made.get("ok", false)):
		return false
	p.v.enable_autosave = false
	await p.frames(90)
	p.t0_tick = p.tick()
	p._prev = p.state()
	return true


func _rec_frame() -> void:
	rec.pump()
	var now := [g.scene, g.place]
	if rec_marks.is_empty() or rec_marks[-1]["scene"] != now[0] or rec_marks[-1]["place"] != now[1]:
		rec_marks.append({"scene": now[0], "place": now[1], "at_s": snappedf(rec.frames.size() / AudioServer.get_mix_rate(), 0.1)})


func _rec_save(scen: String) -> void:
	if rec == null:
		return
	process_frame.disconnect(_rec_frame)
	var pcm: PackedVector2Array = rec.stop()
	var base := String(args["out"]).path_join("heard_" + scen)
	var err: Error = WorldRecorder.save_wav(pcm, base + ".wav")
	var f := FileAccess.open(base + "_scenes.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(rec_marks, " "))
	f.close()
	print("HEARD recorded %.0f s, lost %d frames, error %d" % [pcm.size() / AudioServer.get_mix_rate(), rec.lost, err])


## What a window would have and headless leaves out.
func _like_play() -> void:
	v.sound_bank.enforce_cue_cooldown_in_headless = true
	g.host = v
	var w := v.world
	if w.nature_voice == null and w.overworld != null:
		var region: RegionPager = w.region
		var voice := WaterVoice.new()
		voice.flows.append(WaterFlow.belorgard(w.landscape))
		if region != null and region.water_flow != null:
			voice.flows.append(region.water_flow)
		voice.focus_fn = w._overworld_focus_points
		voice.places = region.places if region != null else null
		voice.spots = [[Vector3(-84.0, w.water_level + 1.0, ValleyLandscapeBuilder.FALLS_POOL_Z + 1.0), -1.0, 0.72, 110.0],
			[Vector3(-93.9, w.water_level + 0.3, 25.5), -11.0, 1.12, 26.0]]
		var nv := NatureVoice.new()
		nv.name = "NatureVoice"
		nv.region = region
		nv.seed_val = v.valley_seed
		nv.basin = String(w.biome_id)
		nv.focus_fn = w._overworld_focus_points
		nv.night_fn = func() -> float: return SoundFacts.night_of(g.facts.hour) if g.facts != null else 0.0
		w._terrain_root.add_child(nv)
		w._terrain_root.add_child(voice)
		w.nature_voice = nv
		carpet = GroundCarpet.new()              # never in the tree: only its `calm`, which stills the birds in bad weather
		nv.carpet = carpet
		process_frame.connect(_calm)
	w.nature_voice.bank_fn = func() -> SoundBank: return v.sound_bank


func _calm() -> void:
	if is_instance_valid(v) and is_instance_valid(carpet):
		carpet.calm = float(GroundCarpet.CALM.get(v.session.weather_sim.weather_state, 1.0))


func _clock(hour: float) -> void:
	var m := fposmod(hour * 60.0, 1440.0)
	v.session.weather_sim.hour = int(m / 60.0)
	v.session.weather_sim.minute = int(fposmod(m, 60.0))
	if v.atmosphere_rig != null:
		v.atmosphere_rig.set(&"hour_of_day", m / 60.0)
	if v.ai_director != null and v.ai_director.clock != null:
		v.ai_director.clock.set_minute(m)


func _green() -> Vector3:
	return v.world.world_pos(Vector3(v.world.anchors["green_centre"]))


func _at(to: Vector3, settle := 1.5) -> void:
	LJ.stand(v, to)
	await p.idle(settle)


func _stay(scene: String, place: String, sec: float) -> void:
	g.mark(scene, place)
	await p.idle(sec)


func _walk(scene: String, place: String, to: Vector3, max_s := 20.0, sprint := false) -> void:
	g.mark(scene, place)
	await p.walk_keys(to, 1.5, max_s, sprint)


# ------------------------------------------------------------------ the scenarios

func _hours(name: String, hours: Array) -> void:
	var c := _green()
	for h: float in hours:
		_clock(h)
		await _at(c, 2.0)
		await _stay(name, "the green, standing, %05.2f" % h, 30.0)
	await _walk(name, "walking over the green", c + Vector3(16, 0, 10), 12.0)
	await _walk(name, "running back", c, 8.0, true)
	await _at(Vector3(-78, 0, 20), 2.0)
	await _stay(name, "the river by the mill", 20.0)
	await _at(Vector3(120, 0, 120), 2.0)
	await _stay(name, "the wood's edge outside the village", 30.0)


func _day() -> void:
	v.set_live_weather("clear")
	await _hours("day", [5.5, 8.0, 12.0, 17.5])


func _night() -> void:
	v.set_live_weather("clear")
	await _hours("night", [20.5, 23.5, 3.0])


func _forge() -> void:
	v.set_live_weather("clear")
	_clock(10.0)
	await _at(v.world.smithy_pos + Vector3(0, 0, 4.5), 2.0)
	await _stay("forge", "beside the smithy at ten in the morning", 45.0)
	g.mark("forge", "his own shift at the forge (E)")
	p.look_at(v.world.smithy_pos)
	await p.frames(6)
	print("HEARD forge prompt '%s'" % p.hud_prompt())
	await p.key("E")
	await p.idle(8.0)
	await p.close_all()


func _weather() -> void:
	var c := _green()
	for w: String in ["clear", "overcast", "fog", "rain", "storm", "snow", "blizzard", "sandstorm", "heatwave"]:
		_clock(12.0)
		print("HEARD weather %s: %s" % [w, str(v.set_live_weather(w).get("ok", false))])
		await _at(c, 4.0)
		await _stay("weather", "%s, on the green at noon" % w, 25.0)
	v.set_live_weather("storm")
	await _at(v.world.smithy_pos, 2.0)
	await _stay("weather", "storm, under the smithy's roof", 20.0)


## Each biome the country has, by position: the spot farthest inside its patch, on dry ground.
func _biomes() -> void:
	v.set_live_weather("clear")
	if v.world.region == null:
		print("HEARD biomes: no country (set REALM_REGION=1)")
		return
	var design: RegionDesign = v.world.region.design
	var e := design.extent()
	var best := {}
	var step := 48.0
	var x := e.position.x + step
	while x < e.end.x - step:
		var z := e.position.y + step
		while z < e.end.y - step:
			var b := design.biome_at(x, z)
			var same := 0
			for o: Vector2 in [Vector2(48, 0), Vector2(-48, 0), Vector2(0, 48), Vector2(0, -48)]:
				same += int(design.biome_at(x + o.x, z + o.y) == b)
			if not best.has(b) or same > int(best[b][1]):
				best[b] = [Vector2(x, z), same]
			z += step
		x += step
	var names: Array = best.keys()
	names.sort()
	print("HEARD biomes in this country: %d %s" % [names.size(), str(names)])
	for b: String in names:
		var at: Vector2 = best[b][0]
		_clock(11.0)
		await _at(Vector3(at.x, 0, at.y), 6.0)
		await _stay("biome", b, 20.0)
		print("HEARD biome %s: bed '%s', facts say %s" % [b, v.audio_bridge.current_ambience_cue(), g.facts.biome])


func _barrow() -> void:
	var mouth: Vector3 = v.world.world_pos(Vector3(v.world.anchors.get("barrow_mouth", v.world.anchors.dungeon_portal)))
	_clock(14.0)
	await _at(mouth, 2.0)
	await _stay("barrow", "at its mouth, above", 12.0)
	g.mark("barrow", "the door")
	await p.key("E")
	await p.idle(4.0)
	if not v._in_dungeon:
		print("HEARD: E did not go down ('%s'); the harness does" % p.hud_prompt())
		v.action_toggle_dungeon()
		await p.idle(4.0)
	await _stay("barrow", "below, standing", 30.0)
	g.mark("barrow", "below, walking and fighting")
	await p.dungeon_round(true)


func _fight() -> void:
	v.set_live_weather("clear")
	_clock(11.0)
	var crag: Vector3 = v.world.watchtower_pos
	await _at(Vector3(crag.x + 9.0, 0, crag.z), 1.0)
	g.mark("fight", "the crag's outlaws")
	for _k in 3:
		await p.fight(25.0, "outlaws")
	await _stay("fight", "after it", 12.0)
	for r: Dictionary in p.foes():
		if String(r.get("kind", "")) == "wolf":
			await _at((r["pos"] as Vector3) + Vector3(6, 0, 0), 0.5)
			g.mark("fight", "wolves")
			await p.fight(30.0, "wolves")
			break


func _siege() -> void:
	v.set_live_weather("clear")
	_clock(9.0)
	var sg := ValleySiege.of(v)
	await _at(_green(), 1.0)
	var laid := {"ok": false}
	for day in 60:                                     # as test_walked_siege_journey: till a town is besieged that he can reach
		for st: Variant in v.session.chronicle.call(&"get_settlements"):
			var id := int((st as Dictionary).id)
			if not bool((st as Dictionary).get("besieged", false)):
				continue
			var trip: Dictionary = v.session.plan_settlement_travel(v.local_slot, id, "trot")
			if bool(trip.get("ok", false)) and int(trip.get("travel_days", 99)) <= 2:
				v.session.submit_sim_command(v.local_slot, &"travel_settlement", {"to_settlement_id": id, "gait": "trot", "advance_chronicle": true})
				await p.frames(3)
			for _i in 10:
				sg.tick(0.25)
				await process_frame
			if sg.is_besieged():
				laid = {"ok": true, "day": day, "town": v.session.settlement_name(id)}
				break
		if bool(laid["ok"]):
			break
		for _h in 24:
			(v.living_clock as LivingClock).advance_minutes(60)
			(v.living_clock as LivingClock).flush_jobs()
			await process_frame
	_clock(9.0)
	print("HEARD siege force: %s" % str(laid))
	g.mark("siege", "it begins, on the green")
	await p.idle(40.0)
	await _at(sg.lines_pos(), 2.0)
	await _stay("siege", "before the besiegers' lines", 30.0)
	g.mark("siege", "an assault, defending")
	print("HEARD siege defend: %s" % str(sg.choose(v.local_slot, "defend")).left(300))
	await p.idle(12.0)
	await p.fight(45.0, "the assault")
	await p.idle(10.0)


func _ride() -> void:
	v.set_live_weather("clear")
	_clock(10.0)
	var m := ValleyMounts.of(v)
	m.grant_horse(0, "bramble", "earned")
	print("HEARD ride: saddled %s" % str(m.choose(0, "saddle").get("ok", false)))     # she stood in her stall: the whistle does not fetch her from there
	await _at(m.stable_anchor() + Vector3(-6.0, 0.0, 12.0), 1.0)
	g.mark("ride", "called, and mounted")
	await p.key("H")
	await p.idle(8.0)
	await p.key("E")
	await p.idle(2.0)
	if not m.is_mounted(0):
		LJ.stand(v, m.body(0).global_position + Vector3(1.4, 0, 0))
		await p.idle(0.5)
		print("HEARD ride: E did not mount; harness %s" % str(m.mount(0)))
		await p.idle(2.0)
	g.mark("ride", "a gallop")
	await p.walk_keys(Vector3(-30, 0, 110), 3.0, 14.0, true)
	await p.walk_keys(Vector3(60, 0, 110), 3.0, 14.0, true)
	g.mark("ride", "at a walk")
	await p.walk_keys(Vector3(20, 0, 60), 3.0, 14.0, false)
	print("HEARD ride: mounted %s, at %s" % [str(m.is_mounted(0)), str(v.player_actor.global_position)])
	await _stay("ride", "standing in the saddle", 15.0)


func _inn() -> void:
	_clock(20.5)
	var launcher: RealmLauncher = p.j["launcher"]
	var e := FlagonDoor.of(v).entry()
	var door: Vector3 = e["door"]
	var od: Vector3 = e["out_dir"]
	await _at(door + od * 3.0, 1.0)
	await _stay("inn", "outside its door, half past eight in the evening", 15.0)
	g.mark("inn", "through the door")
	LJ.stand(v, door + od * 1.0)
	LJ.face(v, door)
	await p.frames(3)
	await p.key("E")
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 90000 and (launcher.active_world == v or launcher.active_world == null):
		await process_frame
	var inn: Node = launcher.active_world
	print("HEARD inn: active scene '%s' after %d ms" % [launcher.active_scene_id, Time.get_ticks_msec() - t])
	g.host = inn
	if inn.get(&"sound_bank") != null:
		(inn.get(&"sound_bank") as SoundBank).enforce_cue_cooldown_in_headless = true
	await create_timer(3.0).timeout
	g.mark("inn", "the common room")
	await create_timer(60.0).timeout
	var a := inn.get(&"pc").get(&"actor") as RigActor if inn.get(&"pc") != null else null
	g.mark("inn", "walking in the common room")
	for yaw: float in [0.0, PI, PI * 0.5, -PI * 0.5]:
		inn.get(&"pc").set(&"cam_yaw", yaw)
		Input.action_press(&"move_forward")
		await create_timer(2.5).timeout
		Input.action_release(&"move_forward")
	print("HEARD inn: he stands at %s" % str(a.global_position if a != null else null))


func _vault() -> void:
	var launcher: RealmLauncher = p.j["launcher"]
	g.mark("vault", "the way there")
	await p.key("F7")
	await p.frames(10)
	var btn: Button = launcher.realm_travel_signpost.get_depart_button("dungeon")
	if btn == null:
		print("HEARD vault: no button")
		return
	btn.pressed.emit()
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 120000:
		await process_frame
		var w: Node = launcher.active_world
		if launcher.active_scene_id == "dungeon" and w != null and w.get(&"vault_hero") != null:
			break
	var d: Node3D = launcher.active_world as Node3D
	print("HEARD vault: '%s' after %d ms" % [launcher.active_scene_id, Time.get_ticks_msec() - t])
	g.host = d
	await create_timer(3.0).timeout
	g.mark("vault", "where he comes in, standing")
	await create_timer(40.0).timeout
	var hero: RigActor = d.vault_hero
	var pc: PlayerController = d.vault_hero_pc
	var goals: Array = [["up the tunnel to the hall", d.vpos(Vector3(VaultFight.HALL_DOOR_VOX.x, 0.0, VaultFight.HALL_DOOR_VOX.y))], ["the hall, to the altar", d.get_reliquary_altar_position()]]
	for go: Array in goals:
		g.mark("vault", go[0])
		var to: Vector3 = go[1]
		var t1 := Time.get_ticks_msec()
		Input.action_press(&"move_forward")
		while Time.get_ticks_msec() - t1 < 25000:
			var q := hero.global_position
			if Vector2(to.x - q.x, to.z - q.z).length() < 1.5:
				break
			pc.cam_yaw = atan2(-(to.x - q.x), -(to.z - q.z))
			await physics_frame
		Input.action_release(&"move_forward")
		print("HEARD vault: %s, %.1f m short" % [go[0], Vector2(to.x - hero.global_position.x, to.z - hero.global_position.z).length()])
	g.mark("vault", "the hall, standing")
	await create_timer(25.0).timeout


## Point 6's baseline: what the audio nodes take of a frame, what the sound holds in memory, what a door loads.
func _cost() -> void:
	await _at(_green(), 4.0)
	g.mark("cost", "the green")
	var o := v.hud_orchestrator
	var nodes := {"SoundBank._process": [v.sound_bank, &"_process"], "WorldAudioBridge._physics_process": [v.audio_bridge, &"_physics_process"],
		"SpatialAcousticsDirector._process": [o.acoustics_director, &"_process"], "AdaptiveMusicDirector._process": [o.music_director, &"_process"],
		"NatureVoice._process": [v.world.nature_voice, &"_process"], "WaterVoice._process": [v.world._terrain_root.get_node(^"WaterVoice"), &"_process"]}
	if WorldSound.of(v) != null:
		nodes["WorldSound._process (facts, no layer)"] = [WorldSound.of(v), &"_process"]
	var sum := 0.0
	for k: String in nodes:
		var n: Object = nodes[k][0]
		var a: Array[float] = []
		for _i in 300:
			var t := Time.get_ticks_usec()
			n.call(nodes[k][1], 1.0 / 60.0)
			a.append(float(Time.get_ticks_usec() - t))
		a.sort()
		var mean := 0.0
		for x in a:
			mean += x / a.size()
		sum += mean
		print("COST frame %-38s mean %.0f us, median %.0f, p99 %.0f, worst %.0f" % [k, mean, a[150], a[297], a[299]])
	print("COST frame all of them %.0f us" % sum)
	_held("in the valley")
	for down: bool in [true, false]:
		LoadTrace.spans.clear()
		v.action_toggle_dungeon()
		print("COST barrow door %s: %s" % ["down" if down else "up", str(LoadTrace.spans)])
		await p.idle(4.0)
	_held("after the barrow")
	g.mark("cost", "done")


func _held(when: String) -> void:
	const CA := preload("res://tools/audio/cost_audio.gd")
	var seen := {}
	var by := {}
	for k: String in v.sound_bank._stream_cache:
		var c: Dictionary = v.sound_bank._stream_cache[k]
		var s: AudioStream = c["stream"]
		var kk := "%s %s" % [c["kind"], c["source"]]
		seen[s.get_instance_id()] = true
		by[kk] = int(by.get(kk, 0)) + CA.bytes_of(s)
	for k: String in v.hud_orchestrator.music_director._stem_cache:
		var s2: AudioStream = v.hud_orchestrator.music_director._stem_cache[k]["stream"]
		if not seen.has(s2.get_instance_id()):
			by["music stems (muted in play)"] = int(by.get("music stems (muted in play)", 0)) + CA.bytes_of(s2)
	for pl: Node in v.find_children("*", "AudioStreamPlayer", true, false) + v.find_children("*", "AudioStreamPlayer3D", true, false):
		var s3 := pl.get(&"stream") as AudioStream
		if s3 != null and not seen.has(s3.get_instance_id()):
			seen[s3.get_instance_id()] = true
			by["held by players only"] = int(by.get("held by players only", 0)) + CA.bytes_of(s3)
	for k: String in by:
		by[k] = "%.2f MB" % (int(by[k]) / 1048576.0)
	print("COST memory %s: %s; %d players" % [when, str(by), v.find_children("*", "AudioStreamPlayer", true, false).size() + v.find_children("*", "AudioStreamPlayer3D", true, false).size()])


# ------------------------------------------------------------------ three places over a day

## One place at the hours asked for. Each stay is begun five minutes before the hour, so that a bell that rings is heard once,
## and the clock runs as in play (20 game minutes a real one). What sounds is kept five times a second and judged at once.
func _round3() -> void:
	v.set_live_weather("clear")
	var where := String(args["place"])
	var key := "under" if where == "site" else where
	var rule := DayRule.new(DataRoot.load_json(DayRule.DATA) as Dictionary)
	var at := _green()
	if where == "wood":
		at = _deep_wood()
	elif where != "square":
		await _go_down(where == "site")
	g.trace_s = 0.2
	for h_: String in String(args["hours"]).split(","):
		var h := float(h_)
		var to := fposmod(h - 5.0 / 60.0, 24.0)
		_clock(to)
		if where == "square" or where == "wood":
			await _at(at, 1.0)
		elif not v._in_dungeon:
			print("HEARD round3: %s: he is no longer below, no sample" % where)
			return
		if v.ai_director != null and v.ai_director.clock != null:
			v.ai_director.clock.time_scale = 20.0
			v.ai_director.clock.set_free_running(to * 60.0)
		await p.idle(14.0)                                   # what sounded at the last hour has faded, the birds have woken
		var name := "%s %02d" % [where, int(h)]
		g.mark("round3", name)
		var ears: Array = []
		var end := Time.get_ticks_msec() + int(float(args["stay"]) * 1000.0)
		while Time.get_ticks_msec() < end:
			await p.idle(2.0)
			ears.append(_who_is_there())
		var m := rule.measure(g.trace)
		var bad := rule.judge(m, key, h)
		var f := FileAccess.open(String(args["out"]).path_join("heard_round3_%s_%02d.json" % [where, int(h)]), FileAccess.WRITE)
		f.store_string(JSON.stringify({"place": where, "rule": key, "hour": h, "seed": int(args["seed"]), "facts": g.facts.row(), "layers": _layers_say(), "ears": ears, "measured": m, "outside": bad, "trace": g.trace}))
		f.close()
		print("ROUND3 %s: gap %.1f rest %.1f bare %.2f once %d front %d music %.2f events/min %.1f %s" % [name, m["gap_s"], m["rest_s"], m["bare"], m["at_once"], m["front"], m["music"], m["events_min"], str(bad)])


## Who is there to be heard: people near and in the wide ring, their loop, work behind walls, birds that sing.
func _who_is_there() -> Dictionary:
	var ws := WorldSound.of(v)
	var pv := ws.layer(&"people") if ws != null else null
	if pv == null:
		return {}
	var e: PeopleEars = pv.get(&"ears")
	var kinds := {}
	for a: Object in e.folk:
		var k := "%s/%s" % [a.get(&"phase"), a.get(&"pose_kind")]
		kinds[k] = int(kinds.get(k, 0)) + 1
	return {"near": e.folk_n, "wide": e.folk_wide, "works": e.works.map(func(w: Dictionary) -> String: return String(w["kind"])), "loops": [(pv.get(&"_loops") as Array)[0]["cue"], (pv.get(&"_loops") as Array)[1]["cue"]], "do": kinds, "refused": (pv.get(&"refused") as Dictionary).duplicate()}


func _layers_say() -> Dictionary:
	var ws := WorldSound.of(v)
	var out := {}
	for key: StringName in [&"places", &"score"]:
		if ws != null and ws.layer(key) != null:
			out[String(key)] = ws.layer(key).call(&"row")
	return out


## Where the trees stand thickest round about, out of the village's hearing and off the road; dry ground.
func _deep_wood() -> Vector3:
	var c := _green()
	var best := Vector3(120, 0, 120)
	var top := -1.0
	var region: RegionPager = v.world.region
	if region == null:
		print("HEARD round3: no country (set REALM_REGION=1): the wood's edge")
		return best
	for ring in 9:
		for k in 24:
			var a := TAU * float(k) / 24.0
			var r := 150.0 + 40.0 * ring
			var q := Vector3(c.x + cos(a) * r, 0.0, c.z + sin(a) * r)
			var road: Vector2 = region.design.call(&"_query_road_info", q.x, q.z)
			if road.x < 30.0:
				continue
			var w := region.design.woods(q.x, q.z) - 0.0002 * r
			if w > top:
				top = w
				best = q
	print("HEARD round3: the wood at %s, woods %.2f, %s" % [str(best), top, region.design.biome_at(best.x, best.z)])
	return best


## Below: the barrow by its own door, or the first of the country's dungeons by its mouth.
func _go_down(site: bool) -> void:
	_clock(12.0)
	if not site:
		v.action_toggle_dungeon()
		await p.idle(4.0)
		return
	var ents := SettlementEntrances.entrances_of(v)
	for e: Dictionary in ents:
		if int(e.get("slot", 0)) <= 0 or v.world.ensure_dungeon(int(e["slot"]), v.world.roster_spec(int(e["slot"]))) == null:
			continue
		var m: Vector2 = e["mouth"]
		v.world.teleport_player(v.player_actor, Vector3(m.x, v.world.ground_y_at(m.x, m.y) + 0.4, m.y))
		var t := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t < 120000 and v.world.is_held(v.player_actor):
			await process_frame
		await p.frames(20)
		if not SettlementEntrances.of(v).enter(e):
			continue
		t = Time.get_ticks_msec()                              # (its level may still be building behind the card)
		while Time.get_ticks_msec() - t < 120000 and not v._in_dungeon:
			await process_frame
		await p.idle(4.0)
		if v._in_dungeon:
			print("HEARD round3: below by %s, slot %d, %s" % [str(e.get("id", "")), v.site_dungeon_slot_here(), v.dungeon_place_name()])
			var foes := v._dungeon_foes()                    # a place he has cleared: who stands six minutes at the door is found, and killed
			for rec: Dictionary in (foes.occupants if foes != null else []):
				rec["alive"] = false
			return
	print("HEARD round3: no site to go down to; the barrow")
	if not v._in_dungeon:
		v.action_toggle_dungeon()
		await p.idle(4.0)


# ------------------------------------------------------------------ without the valley

## Which bed each of the 37 biomes has, and how loud (the harness asks; in play only the start's biome is ever asked).
func _beds() -> void:
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	var br := WorldAudioBridge.new()
	root.add_child(br)
	br.setup(bank, null, 0, int(args["seed"]))
	var doc: Dictionary = DataRoot.load_json("biomes/_index.json")
	for b: Dictionary in doc["biomes"]:
		br.set_biome_ambience(String(b["id"]), 0.0, SoundBank.DEFAULT_AMBIENCE_DB)
		g.mark("bed", String(b["id"]))
		await create_timer(1.0).timeout
	g.mark("bed", "done")
	br.free()
	bank.free()


func _menu() -> void:
	var menu := MainMenu.new()
	root.add_child(menu)
	await process_frame
	var sb := SoundBank.new()                   # MainMenu._own_sound, which a headless run leaves out
	sb.name = "MenuSound"
	menu.add_child(sb)
	sb.setup()
	menu.attach_sound_bank(sb)
	g.mark("menu", "the title")
	sb.set_music(&"shop_theme", 3.0, 0, -14.0)
	await create_timer(20.0).timeout
	menu.free()


## A fire in a house, as MatterWatch tells the bridge of it in the inn: begun, burning for 90 s, put out; then 30 s more.
func _housefire() -> void:
	var bank := SoundBank.new()
	root.add_child(bank)
	bank.setup()
	var br := WorldAudioBridge.new()
	root.add_child(br)
	br.setup(bank, null, 0, int(args["seed"]))
	var fire := {"pos": Vector3(4, 0, 0)}
	g.mark("housefire", "burning")
	br._active_fires["1:1"] = {"pos": fire["pos"], "acc": 0.0, "slot": 0}       # as _on_matter_fire_started
	br.on_fire_event(&"ignite", fire["pos"], 0)
	await create_timer(90.0).timeout
	br._active_fires.erase("1:1")                                              # as _on_matter_fire_out
	br.on_fire_event(&"douse", fire["pos"], 0)
	await create_timer(3.0).timeout
	g.mark("housefire", "after it is out")
	await create_timer(20.0).timeout
	g.mark("housefire", "done")
	br.free()
	bank.free()
