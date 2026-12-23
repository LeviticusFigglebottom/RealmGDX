extends SceneTree
## A real session headless, and what a player hears in it (HeardGauge): New Journey by the menu's own steps, then one
## scenario a run, by keys where the project's drivers have keys (QA's qa_play_lib) and set down by the harness where not.
##
##   REALM_WORLD_SOUND=1 godot --headless --path game --script res://tools/audio/heard_session.gd -- scen=night [out=DIR] [seed=11]
##   scen: day night country weather forge inn barrow vault ride fight siege biomes beds menu
##
## Headless hides sound that a player hears. What this driver does about each (nothing of it is reported as silence):
##   - Master is muted by every check and by the game itself headless: the gauge leaves that mute out.
##   - WaterVoice and NatureVoice are made only with the visuals: made here, wired as ValleyWorld wires them.
##   - The bank's cooldown (0.14 s a cue) is off headless: switched on here.
##   - The title's music and clicks (MainMenu._own_sound) are not made headless: "menu" makes them with the same calls.
##   - A bolt's own sound at its landing (LivingValley, on_spell_event) is left out headless: from the code, in HEARD.md.
##   - The camera is the ear in play; headless the third-person camera stands too, and where there is none, his head.

const QP := preload("res://tests/qa/qa_play_lib.gd")
const LJ := preload("res://tests/life/life_journey.gd")

var g: HeardGauge
var p: QP
var v: LivingValley
var args := {"scen": "day", "out": "user://heard", "seed": "11"}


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
	g = HeardGauge.mount(self, String(args["out"]).path_join("heard_%s.jsonl" % scen))
	if scen in ["beds", "menu"]:
		await call("_" + scen)
	else:
		p = QP.new(self, "heard_" + scen)
		if not await p.boot(false, "old_empire", int(args["seed"])):
			print("HEARD: no journey")
			quit(1)
			return
		v = p.v
		_like_play()
		await call("_" + scen)
	var sums := g.finish()
	print("\n===== HEARD %s (seed %s) =====" % [scen, args["seed"]])
	for s: Dictionary in sums:
		if s["scene"] != "start":
			print(HeardGauge.text(s))
	if p != null:
		print("script errors %d %s" % [p.trap.count, str(p.trap.lines.slice(0, 8))])
		await p.finish()
	g.free()
	quit(0)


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
		nv.seed_val = w.ground_seed
		nv.basin = String(w.biome_id)
		nv.focus_fn = w._overworld_focus_points
		nv.night_fn = func() -> float: return SoundFacts.night_of(g.facts.hour) if g.facts != null else 0.0
		w._terrain_root.add_child(nv)
		w._terrain_root.add_child(voice)
		w.nature_voice = nv
	w.nature_voice.bank_fn = func() -> SoundBank: return v.sound_bank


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
	g.mark("siege", "it begins, on the green")
	print("HEARD siege force: %s" % str(sg.force()))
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
	await _at(Vector3(-40, 0, 30), 1.0)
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
