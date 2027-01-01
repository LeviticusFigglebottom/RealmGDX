extends "res://tools/visual_audit/dungeon_kind_frames.gd"
## The three lords in the halls made for them, fought through in the living valley with the hero in the picture: one frame at each
## moment that matters, through his own camera. Nothing is posed: DbBossLive and LordEvent play the fight, the hero goes by his keys.
##   (`dry` with --headless: no pictures, only the lines)
##   godot --path game --fixed-fps 30 --script res://world/dungeons/db/tools/lord_fight_film.gd -- out=<dir> kinds=troll[,dragon,queen] [tier=N] [secs=150] [w=1280] [h=720] [side] [roost] [world=<seed>]
## He is kept alive; and a lord who has not come to his next phase after `phase` seconds (20) is brought to it, so that all of it is seen.
## world: the troll in the place that is his in the new world of that seed (LordHalls), in place of the test's lair.
## roost: the dragon in the roost the planner makes, with its own great body, in place of the test's hall (which is low: a small drake).
## Any other name is a boss of bosses.json without a hall of his own (kinds=gaoler,day_keeper [body=<species>]): his strokes, each early and
## late in its wind-up.
## cpu: on a machine without a graphics card nothing is drawn between the pictures (needs --fixed-fps; to be taken out if the game gets
## GPU particles). side: each moment a second time, from the side (without the words on the screen).

const Halls := preload("res://world/dungeons/db/tests/test_db_lord_event.gd")
const Roosts := preload("res://world/dungeons/db/tests/test_db_lord_roost.gd")
const Duels := preload("res://world/dungeons/db/tests/test_db_boss_duels.gd")
const Sluices := preload("res://world/dungeons/db/tests/test_db_lord_sluice.gd")

## The moment -> how long after it began the picture is taken (seconds). A clip's name (LordEvent.clip_of) or a word of _now.
const MOMENTS := {
	"troll": {"pillar": 0.5, "rise": 1.3, "tell_fists": 0.7, "cracked": 0.2, "scrape": 0.8, "charge": 0.3, "gives_ground": 0.5, "roof_down": 0.1, "tear": 1.0, "tell_sweep": 0.9, "to_stone": 2.0, "stone": 2.0},
	"dragon": {"glide": 1.0, "land": 1.0, "offer": 1.5, "tell_bite": 0.6, "tell_tail": 0.7, "breath_in": 1.5, "breath_out": 1.0, "open": 0.8, "pass": 0.5, "fire_lies": 1.0, "lie_down": 5.0},
	"bier": {"lain": 0.3, "sits_up": 1.2, "tell_heavy": 0.7, "shy": 1.0, "rear2": 0.9, "bowl_out": 0.15, "askew": 0.5, "down": 0.9, "low_rear": 0.5, "low_rear2": 0.5},
	"pods": {"tell_heavy": 0.7, "plant": 1.4, "swell": 3.0, "ripe": 0.6, "pod_bursts": 0.12, "pod_hits_him": 0.5, "tell_sweep": 0.7, "two": 0.5},
	"lich": {"tell_heavy": 0.7, "write": 0.8, "stands": 0.6, "line_runs": 0.3, "line_blotted": 0.4, "tell_sweep": 0.7, "page": 0.5, "page_runs": 0.7},
	"lady": {"tell_heavy": 0.7, "sinks": 1.0, "slides": 1.2, "lies": 0.8, "rises": 0.7, "sheet_torn": 0.4, "tell_sweep": 0.5, "many": 0.6},
	"naga": {"tell_heavy": 0.6, "goes_bends": 1.4, "goes_rises": 0.8, "eye": 0.45, "water_leaps": 0.12, "tell_sweep": 0.6, "eyes": 0.3, "sways": 0.8},
	"queen": {"sits": 0.5, "gets_up": 0.9, "tell_cutlass": 0.5, "tell_chain": 0.6, "water_1": 4.0, "water_2": 9.0, "swings_over": 0.55, "hangs": 1.5, "sinks": 1.5},
}

## Lords whose play needs no hall of its own (country number 5) -> the boss of bosses.json; the carried king lies in the Last Procession.
const PLAYS := {"bier": "last_procession", "pods": "blight_source", "lich": "bone_lich", "lady": "grey_lady", "naga": "naga_oracle"}

const STROKES := {"tell_heavy": 0.35, "late_heavy": 0.9, "tell_sweep": 0.35, "late_sweep": 0.9, "tell_plain": 0.35, "turned": 0.3}
## The founder's blow comes down again and again in one beat: by the time since it began.
const OWN_STROKES := {"house_founder": {"toll_1": 0.9, "toll_2": 1.7, "toll_3": 2.3, "toll_4": 2.8}}


func _run() -> void:
	if _args.has("cpu"):
		RenderingServer.render_loop_enabled = false
	await super._run()


func _save(nm: String) -> void:
	if _args.has("dry"):                  # (headless, before a window is asked for: does the fight come about at all)
		return
	if _args.has("cpu"):
		RenderingServer.render_loop_enabled = true
		await _frames(4)
	await super._save(nm)
	if _args.has("cpu"):
		RenderingServer.render_loop_enabled = false


func _kind(kind: String) -> void:
	var sd := _lv.world.site_dungeons
	var sid := _sid()
	var tier := int(_args.get("tier", "3" if kind == "dragon" else "2"))
	var plan: Dictionary = {}
	if PLAYS.has(kind):
		RegionSwitch.play(5)
		if kind == "bier":
			plan = Duels._alone(SitePresetProof.plan_for("last_procession"))
		else:
			plan = Duels.plan_for(DbBossBook.def_of(String(PLAYS[kind])), tier, DungeonRoster.resolve_knobs({}))
		plan.site_id = sid
	elif MOMENTS.has(kind):
		plan = {"troll": Halls.troll_place, "dragon": Roosts.roost_place, "queen": Sluices.sluice_place}[kind].call(sid, {"troll": 4131, "dragon": 5200, "queen": 6100}[kind], tier)
	else:
		for def: Dictionary in DbBossBook.data().get("bosses", []):
			if String(def.id) == kind:
				plan = Duels.plan_for(def, tier, DungeonRoster.resolve_knobs({}))
		if not plan.is_empty():
			plan.site_id = sid
			if _args.has("body"):
				DbBossBook.boss_pack(plan)["species"] = String(_args.body)
	if kind == "dragon" and _args.has("roost"):
		plan = _in_its_roost(sid, tier)
	if kind == "troll" and _args.has("world"):
		var out: Dictionary = preload("res://world/dungeons/db/tests/test_db_lord_halls.gd").roster(int(_args.world), LordHalls.FROM)
		for id: String in out.records_by_site_id:
			if LordHalls.called(out.records_by_site_id[id]):
				plan = (out.plans_by_site_id[id] as Dictionary).duplicate(true)
				plan.site_id = sid
	if plan.is_empty():
		print("LORD FILM: no hall for ", kind)
		return
	(_lv.session.site_dungeon_roster.plans_by_site_id as Dictionary)[sid] = plan
	sd.unmount(SLOT)
	var lv := int(DbBossBook.boss_pack(plan).get("level", 0))
	if sd.mount(SLOT, _lv.world.get(&"_dungeon_root"), ValleyWorld.dungeon_origin(SLOT) - ValleyWorld.dungeon_origin(0), lv) == null:
		print("LORD FILM: the level does not stand: ", kind)
		return
	var bl := sd.state(SLOT).get("boss") as DbBossLive
	if bl == null or (bl.event == null and MOMENTS.has(kind)):
		print("LORD FILM: no event: ", kind)
		return
	var a := _lv.player_actor
	var pc := _lv.player_ctrl
	var rec := bl.boss_rec()
	# at the hall's door, his face to its middle
	var tree := SiteMission._tree(SiteMission.graph(plan), String((plan.levels[lv] as Dictionary).entry))
	var door := SceneParts._door(plan, bl.built, tree, String(bl.card.room))
	if bl.best == null:
		print("LORD FILM: nobody lives there: ", kind)
		return
	var mid := bl.best.world_to_cell(bl._centre_world())
	var by := bl.best.paths.roomy(door + ((mid - door) * Vector3(1, 0, 1)).normalized() * 40.0)
	var lord := rec.cell as Vector3
	if bl.best.paths != null and (kind == "bier" or bl.best.paths.way(by, lord).is_empty()):      # no way from there to him: then within his hall, as far off as it lets
		for k in 64:
			var q := bl.best.paths.roomy(lord + Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0)) * [176.0, 144.0, 112.0, 80.0][k / 16])
			if (bl.event == null or bl.event.in_hall(q)) and not bl.best.wall_between(q, lord) and not bl.best.paths.way(q, lord).is_empty():
				by = q
				break
		print("LORD FILM: he sets out %.1f m from him" % (by.distance_to(lord) / 16.0))
	_lv.world.teleport_player(a, bl.best.cell_to_world(by) + Vector3(0, 0.05, 0))
	_lv.apply_site_mood()
	pc.enter_interior(_lv.world.dungeon_view)
	pc.call(&"set_view", &"tp")
	pc.force_captured_input_for_test = true
	_lv.call("action_equip_weapon_in_slot", 1, "arming_sword", "steel", "heater_shield")
	_lv.call("action_select_weapon_slot", 1)
	await _frames(20)
	var want: Dictionary = (MOMENTS.get(kind, STROKES) as Dictionary).merged(OWN_STROKES.get(kind, {}) as Dictionary)
	var began := {}
	var heard := {}
	bl.cue.connect(func(k: String, _s: String, _v: String) -> void: heard[k] = true)
	var n := 0
	var t := 0.0
	var phase_at := 0.0
	var phase := 0
	while t < float(_args.get("secs", "150")) and not want.is_empty():
		await process_frame
		t += 1.0 / 30.0
		if fmod(t, 1.0) < 1.0 / 30.0 and ValleyOrientation.is_asking(_lv):      # (the opening's own question: it would stand before the fight)
			for down: bool in [true, false]:
				var ev := InputEventKey.new()
				ev.keycode = KEY_1
				ev.physical_keycode = KEY_1
				ev.pressed = down
				Input.parse_input_event(ev)
				await process_frame
		if fmod(t, 10.0) < 1.0 / 30.0 and not rec.is_empty():
			print("LORD FILM   %3.0f s: phase %d, %s, he at %.0f %%, hero %.1f m off, clip %s; he stands at %s, his way %s, held by %s" % [t, phase, "met" if bl.engaged else "not met", 100.0 * (rec.ai as MonsterAI).hp / (rec.ai as MonsterAI).max_hp, bl.best.cell_to_world(rec.cell).distance_to(a.global_position), LordEvent.clip_of(rec), Vector3i(bl.best.world_to_cell(a.global_position)), str(_way.slice(0, 2)), str(range(a.get_slide_collision_count()).map(func(i: int) -> String: return "%s %s" % [(a.get_slide_collision(i).get_collider() as Node).name, a.get_slide_collision(i).get_normal().snapped(Vector3.ONE * 0.1)]))])
		a.vitals.hp = maxf(a.vitals.hp, a.vitals.max_hp * 0.6)
		rec = bl.boss_rec()
		if bl.fight != null and bl.fight.phase != phase:
			phase = bl.fight.phase
			phase_at = t
			print("LORD FILM %s part %d at %.1f s, he at %.0f %%" % [kind, phase + 1, t, 100.0 * (rec.ai as MonsterAI).hp / (rec.ai as MonsterAI).max_hp if not rec.is_empty() else 0.0])
			await _save("%s_part_%d" % [kind, phase + 1])      # (each change of part has its picture, whatever else is waited for)
		if bl.engaged and not bl.finished and (bl.event == null or bl.event.arriving == "") and not rec.is_empty() and t - phase_at > float(_args.get("phase", "20")):
			phase_at = t
			var rows := bl.fight.phases()
			var ai: MonsterAI = rec.ai
			if phase + 1 < rows.size():
				ai.hp = minf(ai.hp, ai.max_hp * (float((rows[phase + 1] as Dictionary).at) + 0.01))
			else:
				ai.hp = minf(ai.hp, ai.max_hp * (0.14 if kind == "queen" and not began.has("hangs") else 0.02))
			bl.best._damage_occupant(rec, ai.max_hp * 0.03, "cut", 0, Vector3.FORWARD, 0, "melee")
		_plays(bl, rec, a, pc, t)
		for m: String in want.keys():
			if not began.has(m) and _now(bl, rec, heard, m):
				began[m] = t
			if began.has(m) and t - float(began[m]) >= float(want[m]):
				n += 1
				want.erase(m)
				var nm := "%s_%02d_%s" % [kind, n, m]
				print("LORD FILM %s at %.1f s, phase %d, he at %.0f %%, %.1f m off" % [nm, t, phase, 100.0 * ((rec.ai as MonsterAI).hp / (rec.ai as MonsterAI).max_hp) if not rec.is_empty() else 0.0, bl.best.cell_to_world(rec.cell).distance_to(a.global_position) if not rec.is_empty() else 0.0])
				await _save(nm)
				if _args.has("side") and not rec.is_empty():
					var at := bl.best.cell_to_world(rec.cell as Vector3)
					var to := (a.global_position - at) * Vector3(1, 0, 1)
					var eye := (at + a.global_position) * 0.5 + to.normalized().cross(Vector3.UP) * (4.0 + to.length() * 0.8) + Vector3(0, 2.2, 0)
					_args["hero"] = "1"
					await _shoot(eye, (at + a.global_position) * 0.5 + Vector3(0, 1.3, 0), nm + "_side")
					pc.enter_interior(_lv.world.dungeon_view)
					pc.cam.make_current()
					for cl: Node in _lv.find_children("*", "CanvasLayer", true, false):
						(cl as CanvasLayer).visible = true
					if _lv.hud != null:
						_lv.hud.visible = true
	for k: StringName in _KEYS:
		Input.action_release(k)
	await _save("%s_end" % kind)
	print("LORD FILM: the end at %.1f s, %s" % [t, "he is down" if bl.finished else "he stands"])
	print("LORD FILM: %s, %d pictures in %.0f s; not seen: %s; pieces %s" % [kind, n, t, want.keys(), bl.event.pieces.state if bl.event != null and bl.event.pieces != null else {}])


## The dragon in the roost the planner makes (style roost, as lord_frames.gd takes it), its stones set in it: high enough for its own body.
func _in_its_roost(sid: String, tier: int) -> Dictionary:
	((SiteDungeonPlanner.theme_kinds().kinds as Dictionary)["lair"] as Dictionary)["last_style"] = "roost"
	for s in 14:
		var p := SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = sid, seed = int(_args.get("seed", "4242")) + 131 * s, kind = "lair", tier = tier, biome = "badlands"}), DungeonRoster.resolve_knobs({}))
		var pk := DbBossBook.boss_pack(p)
		if pk.is_empty() or String(DbBossBook.pick(p).get("id", "")) != "roost_dragon":
			continue
		var r: Dictionary = p.levels[int(pk.level)].rooms[String(pk.room)]
		p.mission.boss["lord"] = {pieces = LordPieces.bow(r)}
		var bad := LordPieces.violations(p)
		print("LORD FILM: roost of seed +%d, %s voxels, body %s, %s" % [131 * s, (r.hi as Vector3i) - (r.lo as Vector3i), DbBossBook.body_of(p), bad])
		if bad.is_empty():
			(p.occupants as Dictionary).packs = [pk]
			pk["escort"] = [0, 0]
			p.digest = SiteDungeonPlanner.digest(p)
			return p
	return {}


func _now(bl: DbBossLive, rec: Dictionary, heard: Dictionary, m: String) -> bool:
	if m == "stone":
		return bl.event.pieces.specs.has("lord")
	if rec.is_empty():
		return false
	if m == "turned":                          # a false stroke, from the moment it turns
		return bl.turned_n > 0 and float(rec.hold_t) > 0.0
	if m.begins_with("tell_") or m.begins_with("late_"):
		return float(rec.hold_t) > 0.0 and String(rec.get("tell", "")) == ("" if m == "tell_plain" else m.get_slice("_", 1)) and (bl.event == null or bl.event.arriving == "")
	if m.begins_with("toll_"):
		return float(rec.hold_t) > 0.0 and String(rec.get("tell", "")) == "heavy"
	if m.begins_with("goes_"):
		return str(bl.event.get(&"doing")) == m.trim_prefix("goes_")
	match m:
		"eye", "eyes":
			return (bl.event.get(&"spots") as Array).size() >= (1 if m == "eye" else 2)
		"sways":
			return String(rec.get("reel_kind", "")) == "staggered" and float(rec.get("reel_t", 0.0)) > 0.0
		"bowl_out", "pod_bursts", "pod_hits_him", "line_runs", "line_blotted", "sheet_torn", "water_leaps":
			return heard.has(m)
		"swell", "ripe":                                       # (what his pods show)
			return (bl.event.get(&"pods") as Array).any(func(p: Dictionary) -> bool: return LordEvent.clip_of(bl.best.find(String(p.id))) == m)
		"two":
			return int(bl.event.call(&"standing")) >= 2
		"stands", "slides", "lies":
			return str(bl.event.get(&"doing")) == m
		"page":
			return (bl.event.get(&"lines") as Array).size() == 3
		"page_runs":
			return bl.fight.phase == 2 and (bl.event.get(&"lines") as Array).any(func(l: Dictionary) -> bool: return l.state == "runs")
		"many":
			return (bl.event.get(&"sheets") as Array).size() >= 3
		"cracked":
			return heard.has("piece_cracked")
		"roof_down", "gives_ground":
			return heard.has(m)
		"pass":
			return bl.event is LordRoost and (bl.event as LordRoost).mode == "pass"
		"fire_lies":
			return bl.hazards.size() > 8 and (bl.event as LordRoost).mode == "ground"
		"water_1", "water_2":
			return bl.fight.phase >= int(m.trim_prefix("water_"))
	return LordEvent.clip_of(rec) == m


## In the light of the nearest burning bowl, and behind it when it is swept out.
func _by_the_bowl(bl: DbBossLive, rec: Dictionary, me: Vector3) -> Vector3:
	var doing := str(bl.event.get(&"doing"))
	if doing == "shy":
		return Vector3.INF
	var i := int(bl.event.get(&"_at")) if doing in ["snuff", "back"] else int(bl.event.call(&"light_at", me, 1.0e6))
	if i < 0:
		return Vector3.INF
	var bowl: Vector3 = (bl.event.get(&"_bowls") as Array)[i]
	var to := ((rec.cell as Vector3) - bowl) * Vector3(1, 0, 1)
	return bowl + to.normalized() * (-28.0 if doing in ["snuff", "back"] else 18.0)


var _way := PackedVector3Array()
var _way_at := -1.0

const _KEYS: Array[StringName] = [&"move_forward", &"move_back", &"move_left", &"move_right", &"attack"]

## He looks at the lord, goes for him, strikes when he is near, steps aside from what stands against him, and hides from the breath.
func _plays(bl: DbBossLive, rec: Dictionary, a: RigActor, pc: PlayerController, t: float) -> void:
	for k: StringName in _KEYS:
		Input.action_release(k)
	if rec.is_empty() or bl.finished:
		return
	var at := bl.best.cell_to_world(rec.cell as Vector3)
	var to := (at - a.global_position) * Vector3(1, 0, 1)
	if to.length() > 0.1:
		pc.set("cam_yaw", wrapf(lerp_angle(float(pc.get("cam_yaw")), atan2(to.x, to.z) + PI, 0.2), -PI, PI))
		a.face_yaw = wrapf(float(pc.get("cam_yaw")) - PI, -PI, PI)
	var go := to
	var near := float(rec.radius) + 1.3
	if to.length() < near:
		go = Vector3.ZERO
	var hide := bl.event.cover(bl.best.world_to_cell(a.global_position)) if bl.event != null else Vector3.INF
	if bl.event != null and bl.event.has_method(&"light_at") and bool(bl.fight.phase_row().get("light", false)):
		hide = _by_the_bowl(bl, rec, bl.best.world_to_cell(a.global_position))
	var asks := bl.event is LordRoost and (bl.event as LordRoost).mode == "offer"
	if hide.is_finite():
		go = (bl.best.cell_to_world(hide) - a.global_position) * Vector3(1, 0, 1)
	elif asks:
		go = Vector3.ZERO
	elif float(rec.hold_t) > 0.0 and to.length() < near + 3.5 and bl.engaged:
		go = to.normalized().cross(Vector3.UP) * (1.0 if int(t / 6.0) % 2 == 0 else -1.0)
	if go.length() > 2.5 and bl.best.paths != null:                      # round what stands in his way
		if t - _way_at > 0.4:
			_way_at = t
			var goal := (rec.cell as Vector3) if go == to else bl.best.world_to_cell(a.global_position + go)      # (he may lie on another floor)
			_way = bl.best.paths.way(bl.best.world_to_cell(a.global_position), goal)
			if _way.is_empty():              # (close by a wall his own place is none of the way's: from the roomy one beside it)
				var beside := bl.best.paths.roomy(bl.best.world_to_cell(a.global_position))
				_way = PackedVector3Array([beside])
				_way.append_array(bl.best.paths.way(beside, goal))
		for p: Vector3 in _way:
			var d := (bl.best.cell_to_world(p) - a.global_position) * Vector3(1, 0, 1)
			if d.length() > 0.7:
				go = d
				break
			_way = _way.slice(1)
	if go.length() > 0.3:
		var yaw := float(pc.get("cam_yaw")) + PI
		var f := go.normalized().dot(Vector3(sin(yaw), 0, cos(yaw)))
		var r := go.normalized().dot(Vector3(sin(yaw), 0, cos(yaw)).cross(Vector3.UP))
		if absf(f) > 0.38:
			Input.action_press(&"move_forward" if f > 0.0 else &"move_back")
		if absf(r) > 0.38:
			Input.action_press(&"move_right" if r > 0.0 else &"move_left")
	elif bl.engaged and not asks and float(rec.hold_t) <= 0.0 and fmod(t, 0.7) < 0.1:
		Input.action_press(&"attack")
