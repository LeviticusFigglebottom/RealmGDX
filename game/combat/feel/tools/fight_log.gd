extends SceneTree
## P3 fight log: the real Living Valley, the real encounters and the hero's real body, driven by a scripted player
## through a fight, with a timed log of every telegraph, blow, block, parry, stagger and riposte and what each felt
## like (hit-stop, kick, shake, VFX class, sound layers). Headless it runs many fights per policy and writes the
## tuning gates; with a window (frames=1, hold the render lock) it also saves frame strips of hits, parries,
## staggers and ripostes.
##
##   godot --headless --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=bandits policy=all runs=6 out=<dir>
##   godot --fixed-fps 60 --path game --script res://combat/feel/tools/fight_log.gd -- enc=aldric policy=skilled runs=1 frames=1 out=<dir>
##
## enc and view take comma lists (enc=bandits,aldric,crypt view=tp,fp: one boot; the barrow's fights go last).
## enc: bandits | aldric | crypt | goblins | spider     policy: careless | new | guard | skilled | flank (skilled, and he goes round to the back of whoever cannot turn on him: what a short blade is for) | all
## Policies (deterministic: RealmRng on STREAM_SYS_DIAG keyed by seed, run and frame):
##   careless  walks in, swings whenever it can at the nearest foe, never guards, dodges or turns to a tell.
##   new       a first-time player: reacts to a wind-up 60% of the time after 0.30-0.60 s (often early, so mostly
##             plain blocks; a parry when the timing happens to land), attacks when nothing is winding up at him
##             and no blow is in flight,
##             two or three swings then guard, rolls away from a heavy one 30% of the time. new and skilled turn
##             to face the foe whose wind-up they hear.
##   guard     the patient beginner: guards every blow he sees coming (0.2 s after its tell, until it is past), never
##             tries to parry, and strikes only when the other has struck.
##   skilled   reacts 90% of the time, times the guard for the last 0.12 s (parries), rolls the heavies, strikes
##             openings (recover, reeling) and ripostes every parry.
## The fight ends in a win (every foe down; Ser Aldric yields), a loss (the hero is downed) or a loss on time.

## style=directional: the same players with combat.style = directional: they cut from all four sides and guard the side
## they see the blow come from (new reads it right 7 times in 10, skilled 19 in 20); combat.directional_assist as the
## journey has it.

const AIM_RATE := 9.0
const DT := 1.0 / 60.0
const STRIP_PRE := 7              # frames of a strip before its event (0.23 s: the coil and the strike)
const STRIP_FRAMES := 20          # frames per strip, every STRIP_STEP rendered frames (30 a second)
const STRIP_LONG := {"kill": 50, "riposte": 30, "barrow": 30}      # a kill is followed to the body's rest
const AFTER_S := 2.0              # frames mode: the camera stays this long on a fight that is won
const STRIP_STEP := 2
const RES := Vector2i(1280, 720)

var _enc := "bandits"
var _style: StringName = &"simple"
var _side: StringName = &""              # directional: the side the planned guard meets
var _arms: PackedStringArray = ["arming_sword+heater_shield"]     # arm=<archetype or weapon id>[+shield],...: the same fights with each
var _arm_reach := 1.9
var _policies: Array[String] = ["careless", "new", "skilled"]
var _runs := 4
var _seed := 7
var _out := "user://fight_log"
var _frames := false
var _view: StringName = &"tp"            # view=fp: the fight seen in first person (frames mode)
var _timeout_s := 150.0
var _lv: Node = null
var _log: PackedStringArray = []
var _summary: Array[Dictionary] = []
var _tmp_root := ""

# per run
var _aim := 0.0
var _aim_hold := 0.0
var _aim_n := 0
var _t := 0.0
var _events: Array[Dictionary] = []
var _prev_state: Dictionary = {}
var _windup_start: Dictionary = {}      # id -> t
var _plan_block_at := -1.0
var _plan_block_until := -1.0
var _plan_dodge_at := -1.0
var _swings_left := 0
var _heavy_hold := -1.0
var _rest_until := 0.0
var _hook_seen := 0
var _encs: PackedStringArray = []
var _views: PackedStringArray = ["tp"]
var _in_crypt := false
var _ring: Array = []                   # last few captured images (frames mode)
var _strip_wants: Array[Dictionary] = []
var _strips_saved: Dictionary = {}       # kind -> count


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"enc":
				_encs = kv[1].split(",", false)
				var sorted := Array(_encs)
				sorted.sort_custom(func(x: String, y: String) -> bool: return int(x in ["crypt", "goblins", "spider"]) < int(y in ["crypt", "goblins", "spider"]))
				_encs = PackedStringArray(sorted)      # the barrow's fights last: nobody walks back out
				_enc = _encs[0]
			"policy":
				_policies.assign(["careless", "new", "skilled"] if kv[1] == "all" else [kv[1]])
			"runs": _runs = int(kv[1])
			"seed": _seed = int(kv[1])
			"out": _out = kv[1]
			"frames": _frames = kv[1] == "1"
			"timeout": _timeout_s = float(kv[1])
			"gate": _face_gate = kv[1] == "1"
			"set":                       # try a number without touching the data: set=one_hand_shield.tp.stamina.light:16,...
				for one: String in kv[1].split(",", false):
					var at := (CombatProfiles.doc().get("families", {}) as Dictionary)
					var path := one.get_slice(":", 0).split(".")
					for i in path.size() - 1:
						at = at[path[i]] as Dictionary
					at[path[path.size() - 1]] = float(one.get_slice(":", 1))
					_note("set %s" % one)
			"arm": _arms = kv[1].split(",", false)
			"style": _style = StringName(kv[1])
			"wall": _wall_s = float(kv[1])
			"view":
				_views = kv[1].split(",", false)
				_view = StringName(_views[0])
	_main.call_deferred()


var _wall_s := 1800.0
var _wall_t0 := Time.get_ticks_msec()


## A runtime error would leave the script without quit(): the wall clock ends the run anyway.
func _process(_d: float) -> bool:
	if Time.get_ticks_msec() - _wall_t0 > int(_wall_s * 1000.0):
		push_error("fight_log: wall clock limit")
		_write()
		quit(3)
	return false


func _note(s: String) -> void:
	print("fight_log: ", s)
	_log.append(s)


func _settle(n: int) -> void:
	for i in n:
		await process_frame


func _main() -> void:
	AudioServer.set_bus_mute(0, true)
	DirAccess.make_dir_recursive_absolute(_out)
	_tmp_root = OS.get_user_data_dir().path_join("fight_log_tmp_%d" % Time.get_ticks_msec())
	DirAccess.make_dir_recursive_absolute(_tmp_root)
	var ps: PackedScene = load("res://scenes/valley/living_valley.tscn")
	_lv = ps.instantiate()
	_lv.set("valley_seed", 42)
	_lv.set("autosave_root", _tmp_root.path_join("saves"))
	_lv.set("prefs_dir", _tmp_root.path_join("prefs"))
	_lv.set("enable_autosave", false)
	root.add_child(_lv)
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 240000 and (_lv.get("player_actor") == null or _lv.get("combat_encounters") == null or not bool(_lv.get("_ready_done"))):
		await process_frame
	await _settle(30)
	_note("boot %d ms, enc=%s policies=%s runs=%d seed=%d frames=%s" % [Time.get_ticks_msec() - t0, _enc, ",".join(_policies), _runs, _seed, str(_frames)])
	var pc: Variant = _lv.get("player_ctrl")
	pc.set("input_enabled", false)
	_lv.call("set_live_weather", "clear")
	var rig: Variant = _lv.get("atmosphere_rig")
	if rig != null:
		rig.call("set_hour", 12.5, true)
	if _frames:
		load("res://polish/graphics_quality.gd").call("apply_preset", "High", _lv, root)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(RES)
		MouseCaptureOwner.of_tree(self).set_reason(&"capture_tool", root, true)
	var ce: Variant = _lv.get("combat_encounters")
	if ce != null:
		ce.connect("spar_completed", func(i: Dictionary) -> void: _event("spar_yield" if String(i.get("result", "")) == "player_victory" else "spar_over", {}))
	if _encs.is_empty():
		_encs = [_enc]
	for enc: String in _encs:
		_enc = enc
		if _enc in ["crypt", "goblins", "spider"] and not _in_crypt:
			_in_crypt = true
			_lv.call("action_toggle_dungeon")
			await _settle(60)
		_summary.clear()
		for v: String in _views:
			_view = StringName(v)
			_strips_saved.clear()
			for job: Array in _jobs():
				var policy: String = job[0]
				if job[2] == 0:
					await _take_arm(job[1])
				for run: int in [job[2]]:
					var res := await _fight(policy, run)
					res["arm"] = job[1]
					_summary.append(res)
					_note("RESULT %s%s run %d: %s in %.1f s, hero hp %.0f, hits %d (ripostes %d), taken %d (caught mid-swing %d), blocks %d, parries %d, guard breaks %d, staggers dealt %d, enemy swings %d" % [
						"" if _arms.size() == 1 else String(job[1]) + " ", policy, run, res.outcome, res.time_s, res.hero_hp, res.hits, res.ripostes, res.taken, res.countered, res.blocks, res.parries,
						res.guard_breaks, res.staggers, res.enemy_swings])
		_write()
		if _enc.begins_with("wild:"):
			for p: String in _policies:
				var mine := _summary.filter(func(q: Dictionary) -> bool: return q.policy == p)
				var by := {}
				for q: Dictionary in mine:
					by[q.outcome] = int(by.get(q.outcome, 0)) + 1
				var how := PackedStringArray()
				for q: Dictionary in mine:
					var up: Dictionary = (q.events as Array).filter(func(e: Dictionary) -> bool: return e.kind == "raised")[0] if (q.events as Array).any(func(e: Dictionary) -> bool: return e.kind == "raised") else {}
					how.append("%s of %d %.0fs hp%d hit%d took%d swings%d" % [q.outcome, int(up.get("n", 0)) if bool(up.get("stands", false)) else -1, q.time_s, roundi(100.0 * float(q.hero_hp_frac)), q.hits, q.taken, q.enemy_swings])
				print("FAIL MEASURE %s %s: %s | %s" % [_enc, p, str(by), "; ".join(how)])
	quit(0)


func _jobs() -> Array:
	var out: Array = []
	for arm: String in _arms:
		for policy: String in _policies:
			for run in _runs:
				out.append([policy, arm, run])
	return out


func _take_arm(arm: String) -> void:
	_lv.call("action_equip_weapon_in_slot", 1, arm.get_slice("+", 0), "steel", arm.get_slice("+", 1) if arm.contains("+") else "")
	_lv.call("action_select_weapon_slot", 1)
	await _settle(20)
	var tuned := CombatProfiles.resolve(String(_lv.call("fight_weapon_key", 0)), "tp")
	_arm_reach = 1.9
	if _arms.size() > 1 and tuned.get("reach_m") != null:
		_arm_reach = float(tuned["reach_m"]) + 0.5
		_note("ARM %s: %s light %d ms heavy %d ms, reach %.2f, poise %s, hit-stop %s, parry %d ms" % [arm, tuned.key, tuned.light.total_ms, tuned.heavy.total_ms, tuned.reach_m, str(tuned.poise), str(tuned.hitstop_ms), tuned.parry_ms])


# ------------------------------------------------------------------------------------------------ one fight

func _foes() -> Array:
	var mf: Variant = _lv.call("_melee_foes")
	if mf == null:
		return []
	var out: Array = []
	for r: Dictionary in mf.call("get_lock_on_candidates", int(_lv.get("local_slot")), false):
		if _in_encounter(r):
			out.append(r)
	return out


func _in_encounter(r: Dictionary) -> bool:
	var id := String(r.get("id", ""))
	if _enc.begins_with("wild:"):
		return String(r.get("kind", "")) == _enc.trim_prefix("wild:")
	match _enc:
		"bandits":
			return id.begins_with("bandit_")
		"aldric":
			return id == "duelist_ser_aldric"
		"crypt":
			return String(r.get("kind", "")) == "skeleton"
		"goblins":
			return String(r.get("kind", "")) == "goblin_tribe"
		"spider":
			return String(r.get("kind", "")) == "giant_spider"
	return false


func _reset(run: int) -> Vector3:
	var a: Variant = _lv.get("player_actor")
	if a.call("is_down"):
		a.call("get_up", 1.0)
	_lv.set("_downed_t", -1.0)
	_lv.set("_revive_grace_t", 0.0)
	_lv.set("_hitstop_t", 0.0)
	var vit: Variant = a.get("vitals")
	vit.call("reset")
	a.get("fsm").call("revive")
	a.call("command", &"block", {"on": false})
	a.call("command", &"move", {"dir": Vector3.ZERO})
	var world: Variant = _lv.get("world")
	var stand := Vector3.ZERO
	if _enc.begins_with("wild:"):
		stand = _raise_wild(run)
	elif _enc == "bandits" or _enc == "aldric":
		var ce: Variant = _lv.get("combat_encounters")
		var by_id: Dictionary = ce.get("_targets_by_id")
		for f: Dictionary in ce.get("_fighters"):
			var id := String(f["id"])
			if (_enc == "bandits" and id.begins_with("bandit_")) or (_enc == "aldric" and id == "duelist_ser_aldric"):
				_reset_fighter(ce, f)
		if _enc == "bandits":
			var c: Vector3 = ce.get("_bandit_home")
			stand = Vector3(c.x + 14.0, 0.0, c.z - 10.0)
		else:
			ce.call("set_duelist_present", true)
			var al: Dictionary = by_id["duelist_ser_aldric"]
			var ap: Vector3 = al["pos"]
			stand = Vector3(ap.x, 0.0, ap.z + 3.2)
		stand.y = float(world.call("ground_y_at", stand.x, stand.z)) + 0.3
	else:
		var best: Variant = world.get("dungeon_bestiary")
		var group: Array = []
		for rec: Dictionary in best.get("occupants"):
			var mine := _in_encounter({"id": String(rec.id), "kind": String(rec.species)})
			_reset_occupant(best, rec, mine)
			if mine:
				group.append(rec)
		var c2 := Vector3.ZERO
		for rec: Dictionary in group:
			c2 += Vector3(rec.home)
		c2 /= maxf(1.0, float(group.size()))
		# Stand a few metres from the group, on a walkable cell.
		var cell := Vector3i(roundi(c2.x), roundi(c2.y), roundi(c2.z))
		var away := 70
		var dplan: Variant = (world.get("dungeon_built") as Dictionary).get("plan")
		if _enc == "goblins" and dplan != null and dplan.lairs.has("goblin_tribe"):
			var lr: Dictionary = dplan.rooms[dplan.lairs["goblin_tribe"]]     # they come out of their burrows at him
			cell = Vector3i((lr.lo.x + lr.hi.x) / 2, lr.floor_y, (lr.lo.z + lr.hi.z) / 2)
			away = 12
		var st := _stand_near(best, cell, away)
		stand = best.call("cell_to_world", Vector3(st)) + Vector3(0.0, 0.05, 0.0)
	world.call("teleport_player", a, stand)
	return stand


## enc=wild:<species>: as many of them as a lair has for a man alone, 15 m before him on open ground near the town, at the hour they are about.
var _band: WildBestiary = null
var _open := Vector3.INF

func _raise_wild(run: int) -> Vector3:
	var world: Variant = _lv.get("world")
	var wm := world.get("wild_monsters") as WildMonsters
	if _band != null and is_instance_valid(_band):
		wm.send_away(_band)
	_band = null
	if not _open.is_finite():
		var least := INF
		for i in range(-120, 121, 6):
			for j in range(-120, 121, 6):
				if Vector2(i, j).length() < 50.0:
					continue
				var y := float(world.call("ground_y_at", i, j))
				var rough := 0.0
				for k in 24:
					var q := Vector2(i, j) + Vector2.from_angle(TAU * k / 12.0) * (6.0 if k < 12 else 13.0)
					var qy := float(world.call("ground_y_at", q.x, q.y))
					rough += absf(qy - y) + (0.0 if bool(world.call("is_walkable", Vector3(q.x, qy, q.y))) else 50.0)
				if rough < least:
					least = rough
					_open = Vector3(i, y, j)
		_note("open ground at %s, unevenness %.1f" % [_open, least])
	var sp := _enc.trim_prefix("wild:")
	var md := MonsterData.new()
	md.load_all()
	var res := md.resolve_species(sp)
	var few: Array = [1, 1] if String(res.get("social", "")) == "solitary" else ((DataRoot.load_json("monsters/wilds.json") as Dictionary).group as Dictionary).get(String(res.get("size", "large")), [1, 2]) as Array
	var night := false
	for f: String in DirAccess.get_files_at(DataRoot.path("world/region_biomes")):
		var doc: Variant = DataRoot.load_json("world/region_biomes/" + f)
		for m: Dictionary in (doc as Dictionary).get("monsters", []) if doc is Dictionary else []:
			if String(m.species) == sp:
				few = m.get("n", few)
				night = bool(m.get("night_only", false))
	var h := 12.5 if _knows == "grave" else 23.0 if night or bool(res.get("night_only", false)) else 12.5
	_lv.get("atmosphere_rig").call("set_hour", h, true)
	_lv.get("ai_director").call("set_hour", h)
	wm.hour = h
	var n := int(few[0]) + run % (int(few[1]) - int(few[0]) + 1)
	_band = wm.raise_at(sp, n, _open + Vector3(0, 0, -7.5), 9000 + run)
	_event("raised", {"species": sp, "n": n, "stands": _band != null, "hour": h})
	return Vector3(_open.x, float(world.call("ground_y_at", _open.x, _open.z + 7.5)) + 0.05, _open.z + 7.5)


func _reset_fighter(ce: Object, f: Dictionary) -> void:
	f["alive"] = true
	f["hp"] = float(f["max_hp"])
	f["poise"] = float(f["max_poise"])
	f["state"] = "idle"
	f["state_t"] = 0.0
	f["aggro"] = false
	f["blocking"] = false
	f["spar_active"] = false
	f["stagger_t"] = 0.0
	f["cooldown_t"] = 0.0
	f["corpse_t"] = -1.0
	f["rallied"] = false
	f["player_blocks"] = 0
	f["hurt_by_slot"] = -1
	f["last_attack"] = ""
	f["loot_dropped"] = true          # no loot piles from test fights
	var home: Vector3 = f.get("home_pos", f["pos"])
	f["pos"] = home
	var actor: Variant = f.get("actor", null)
	if actor != null and is_instance_valid(actor):
		actor.call("stand_up", home, float(f.get("yaw", 0.0)))
		actor.set("visible", true)
		actor.set("collision_layer", RigActor.ACTOR_LAYER)
	var col: Variant = f.get("collider", null)
	if col != null and is_instance_valid(col):
		col.set("collision_layer", 1 << 4)
	ce.call("_release_tokens", String(f["id"]))


func _reset_occupant(best: Object, rec: Dictionary, mine: bool) -> void:
	var ai: MonsterAI = rec.ai
	rec.cell = rec.home
	ai.cell_pos = Vector3(rec.home)
	ai.hp = ai.max_hp
	ai.state = &"idle"
	rec.alive = mine
	rec.awake = false
	rec.hold_t = 0.0 if mine else 1e9
	rec.reel_t = 0.0
	rec.reel_kind = ""
	rec.poise = rec.max_poise
	rec.corpse_t = -1.0 if mine else 0.0
	rec.rise_at = -1.0
	rec.risen = false
	rec.bones_broken = false
	rec.rise_anim_t = -1.0
	rec.special = ""
	rec.hurt_by_slot = -1
	rec.events_seen = ai.events_log.size()


static func _stand_near(best: Object, c: Vector3i, dist: int) -> Vector3i:
	for r in range(dist, 4, -4):
		for k in 16:
			var ang := TAU * float(k) / 16.0
			var p := Vector3(c) + Vector3(cos(ang), 0.0, sin(ang)) * float(r)
			var s: Vector3i = best.call("_stand_at", p)
			if s.x >= 0:
				return s
	return c


func _rand(run: int, k: int) -> float:
	return RealmRng.draw_f01(_seed, run, RealmRng.STREAM_SYS_DIAG, int(_t * 60.0), k)


func _event(kind: String, d: Dictionary) -> void:
	var e := d.duplicate()
	e["kind"] = kind
	e["t"] = snappedf(_t, 0.001)
	_events.append(e)


var _variant := ""
var _tunes: Dictionary = {}      # variant -> {strength: {..}, light: {..}} laid over the data for its fights
var _was: Dictionary = {}

func _tune() -> void:
	if not _enc.begins_with("wild:"):
		return
	var sp := _enc.trim_prefix("wild:")
	var body := EncounterTuning.species(sp)
	var light: Dictionary = (ThemeData.table(LightTemper.TABLE).species as Dictionary)[sp].shuns
	if _was.is_empty():
		_was = {"strength": body.duplicate(), "light": light.duplicate()}
	body.merge(_was.strength, true)
	light.merge(_was.light, true)
	var t: Dictionary = _tunes.get(_variant, {})
	body.merge(t.get("strength", {}), true)
	light.merge(t.get("light", {}), true)
	var by_night := _knows != "grave"
	(_lv.get("world").get("light_here") as LightHere).daylight = func(_p: Vector3) -> float: return 0.08 if by_night else 1.0      # (the sky alone was set: the journey's clock said noon)


var _knows := ""      # new+torch: a light in his hand; new+grave: by day, where he lies

func _fight(p_policy: String, run: int) -> Dictionary:
	var policy := p_policy
	_t = 0.0
	_events.clear()
	_prev_state.clear()
	_windup_start.clear()
	_plan_block_at = -1.0
	_plan_block_until = -1.0
	_plan_dodge_at = -1.0
	_swings_left = 0
	_heavy_hold = -1.0
	_rest_until = 0.0
	_strip_wants.clear()
	_ring.clear()
	var hooks: CombatFeelHooks = _lv.get("combat_feel")
	hooks.log.clear()
	_hook_seen = 0
	_variant = p_policy.get_slice("@", 1) if p_policy.contains("@") else ""
	policy = p_policy.get_slice("@", 0)
	_knows = policy.get_slice("+", 1) if policy.contains("+") else ""
	_tune()
	var stand := _reset(run)
	await _settle(20 if _knows != "grave" else 330)
	var a: Variant = _lv.get("player_actor")
	var pc: Variant = _lv.get("player_ctrl")
	pc.call("set_view", _view)
	if _enc == "aldric":
		var ce: Variant = _lv.get("combat_encounters")
		var r: Dictionary = ce.call("start_sparring_duel")
		_event("spar_start", {"ok": bool(r.get("ok", false))})
	var hp0 := float(a.get("vitals").get("max_hp"))
	var outcome := ""
	var locked := false
	_relock_at = 0.0
	while _t < _timeout_s:
		await process_frame
		_t += DT
		if _knows == "torch":
			(_lv.get("world").get("light_here") as LightHere).carry(int(_lv.get("local_slot")), (a.get("global_position") as Vector3) + Vector3.UP * 1.3, 9.0)
		var foes := _foes()
		var alive: Array = []
		for r: Dictionary in foes:
			if bool(r.get("valid", false)) or bool(r.get("lurking", false)):
				alive.append(r)
		_watch(foes, a)
		_watch_miss(a, foes)
		_pull_hooks(hooks)
		if a.call("is_down"):
			outcome = "loss"
			break
		if _enc.begins_with("wild:") and float(a.get("vitals").get("hp")) < hp0 * 0.25 \
				and alive.any(func(r: Dictionary) -> bool: return float(r.get("hp", 0.0)) > 0.25 * float(r.get("max_hp", 1.0))):
			outcome = "ran"                       # a quarter of his life left and the other has more: he runs, and nothing at 1.9 m/s catches him
			break
		if _enc == "aldric":
			if _events.any(func(e: Dictionary) -> bool: return String(e.kind) == "spar_yield"):
				outcome = "win"
				break
		elif alive.is_empty() and not _pending_rise():
			outcome = "win"
			break
		elif not _enc.begins_with("wild:") and not _pending_rise() and _t - _last_contact_t() > 15.0 and alive.all(func(r: Dictionary) -> bool:
				return (float(r.get("hp", 0.0)) >= float(r.get("max_hp", 1.0)) - 0.01 or String(r.get("state", "")) == "flee") and not (String(r.get("state", "")) in ["windup", "active", "attack", "telegraph"])):
			# Whoever is left never joined the fight (an occupant of the next chamber, beyond a wall the hero cannot
			# see or strike through), or has run from it: the fight in front of him is won.
			outcome = "win"
			_event("unengaged_left", {"ids": alive.map(func(r: Dictionary) -> String: return String(r.get("id", "")))})
			break
		if alive.is_empty():
			a.call("command", &"move", {"dir": Vector3.ZERO})
			continue
		if not locked and _t > 1.0:
			locked = true
			pc.call("press_lock_on")
		elif locked and _t > _relock_at:
			# A player re-locks when the lock sits on someone other than the foe in front of him.
			var lk: Variant = pc.get("lock")
			var near_id := _nearest_id(a, alive)
			if lk != null and near_id != "" and String(lk.get("target_id")) != near_id:
				if pc.call("is_locked"):
					pc.call("press_lock_on")
				pc.call("press_lock_on")
				_relock_at = _t + 0.5
		_drive(policy, run, a, alive)
		if _frames:
			await _capture_tick()
	if outcome == "":
		outcome = "timeout"
		var hp_pos: Vector3 = a.get("global_position")
		for r: Dictionary in _foes():
			if bool(r.get("valid", false)):
				var fp: Vector3 = r.get("pos", Vector3.ZERO)
				print("FAIL MEASURE left %s %s run %d: %s hp %.0f, %.1f m off, %.1f m up" % [_enc, policy, run, String(r.get("state", "")), float(r.get("hp", 0.0)), fp.distance_to(hp_pos), fp.y - hp_pos.y])
				_event("left_standing", {"id": String(r.get("id", "")), "state": String(r.get("state", "")),
					"hp": snappedf(float(r.get("hp", 0.0)), 0.1), "dist_m": snappedf(fp.distance_to(hp_pos), 0.1),
					"dy_m": snappedf(fp.y - hp_pos.y, 0.1)})
		var lk2: Variant = pc.get("lock")
		var lms: Dictionary = _lv.get("last_melee_swing")
		_event("lock_at_end", {"lock": String(lk2.get("target_id")) if lk2 != null else "", "locked": bool(pc.call("is_locked")),
			"last_swing": JSON.stringify({"hit": lms.get("hit"), "target_id": lms.get("target_id"), "reach_m": lms.get("reach_m"), "reason": lms.get("reason", "")})})
	(_lv.get("world").get("light_here") as LightHere).put_out(int(_lv.get("local_slot")))
	a.call("command", &"move", {"dir": Vector3.ZERO})
	a.call("command", &"block", {"on": false})
	if _frames:
		_pull_hooks(hooks)
		for _i in int(AFTER_S / DT):
			await process_frame
			_t += DT
			await _capture_tick()
	if pc.call("is_locked"):
		pc.call("press_lock_on")
	_pull_hooks(hooks)
	var cnt := func(k: String, f := {}) -> int:
		var n := 0
		for e: Dictionary in _events:
			if String(e.kind) != k:
				continue
			var ok := true
			for fk: String in f.keys():
				if e.get(fk) != f[fk]:
					ok = false
			if ok:
				n += 1
		return n
	var res := {
		"enc": _enc, "policy": p_policy, "run": run, "outcome": outcome, "time_s": snappedf(_t, 0.1),
		"hero_hp": snappedf(float(a.get("vitals").get("hp")), 0.1), "hero_hp_frac": snappedf(float(a.get("vitals").get("hp")) / hp0, 0.01),
		"hits": cnt.call("hit"), "ripostes": cnt.call("hit", {"riposte": true}), "taken": cnt.call("blow", {"result": "hit"}),
		"countered": cnt.call("blow", {"result": "hit", "counter": true}),
		"blocks": cnt.call("blow", {"result": "blocked"}), "parries": cnt.call("blow", {"result": "parry"}),
		"guard_breaks": cnt.call("blow", {"result": "guard_broken"}), "staggers": cnt.call("hit", {"staggered": true}),
		"enemy_swings": cnt.call("windup"), "dodged": cnt.call("blow", {"result": "dodged"}),
		"events": _events.duplicate(true),
	}
	return res


var _relock_at := 0.0
const FACE_RAD := 0.7
var _face_gate := true           # gate=0: the script as it was before round six


## How far off the hero's facing this foe stands, degrees.
func _off_hero(id: String) -> float:
	var a: Node3D = _lv.player_actor
	for r: Dictionary in _foes():
		if String(r.get("id", "")) == id:
			var p: Vector3 = r.get("feet", r.get("pos", Vector3.ZERO))
			return snappedf(rad_to_deg(angle_difference(a.rotation.y, atan2(p.x - a.global_position.x, p.z - a.global_position.z))), 1.0)
	return 999.0


func _last_contact_t() -> float:
	for i in range(_events.size() - 1, -1, -1):
		var k := String(_events[i].kind)
		if k == "hit" or k == "blow":
			return float(_events[i].t)
	return 0.0


func _nearest_id(a: Object, alive: Array) -> String:
	var hero: Vector3 = a.get("global_position")
	var best := ""
	var bd := INF
	for r: Dictionary in alive:
		var p: Vector3 = r.get("feet", r.get("pos", Vector3.ZERO))
		var d := Vector2(p.x - hero.x, p.z - hero.z).length()
		if d < bd:
			bd = d
			best = String(r.get("id", ""))
	return best


func _pending_rise() -> bool:
	if _enc.begins_with("wild:"):          # hidden by smoke, or in the ground: they are not beaten
		return _band != null and is_instance_valid(_band) and _band.alive_count() > 0 and not _foes().any(func(r: Dictionary) -> bool: return bool(r.get("valid", false)))
	if not (_enc in ["crypt", "goblins", "spider"]):
		return false
	var best: Variant = _lv.get("world").get("dungeon_bestiary")
	for rec: Dictionary in best.get("occupants"):
		if _in_encounter({"id": String(rec.id), "kind": String(rec.species)}) and not bool(rec.alive) and float(rec.rise_at) >= 0.0:
			return true
	return false


## A strike that ended on air: which rule kept it off the nearest foe (so a whiff can be read from the log).
var _was_active := false


func _watch_miss(a: Object, foes: Array) -> void:
	var on := int((a.get("fsm") as Object).get("state")) == ActionFSM.State.ACTIVE
	var ended := _was_active and not on
	_was_active = on
	var sw: Dictionary = _lv.get("last_melee_swing")
	if not ended or bool(sw.get("hit", false)) or not sw.has("reach_m"):
		return
	var actor := a as RigActor
	var hero := actor.global_position
	var near: Dictionary = {}
	var nd := INF
	for r: Dictionary in foes:
		var p: Vector3 = r.get("feet", r.get("pos", Vector3.ZERO))
		var d := Vector2(p.x - hero.x, p.z - hero.z).length()
		if bool(r.get("valid", false)) and d < nd:
			nd = d
			near = r
	if near.is_empty():
		return
	var feet: Vector3 = near.get("feet", near.get("pos", Vector3.ZERO))
	var off := rad_to_deg(angle_difference(actor.rotation.y, atan2(feet.x - hero.x, feet.z - hero.z)))
	var why := "edge"                                  # in reach, in the cone, in sight: the steel went by
	if nd > float(sw.reach_m) + float(near.get("radius", 0.45)):
		why = "reach"
	elif absf(feet.y - hero.y) > 1.8:
		why = "height"
	elif absf(off) > float(sw.arc_deg) * 0.5:
		why = "cone"
	elif HitSweeper.world_blocks(actor.get_world_3d().direct_space_state, hero + Vector3(0.0, 1.10, 0.0), near.get("point", feet) as Vector3, [actor.get_rid()] as Array[RID], float(near.get("radius", 0.45))):
		why = "wall"
	_event("miss", {"why": why, "id": String(near.get("id", "")), "dist": snappedf(nd, 0.01), "off_deg": snappedf(off, 1.0),
		"dy": snappedf(feet.y - hero.y, 0.01), "state": String(near.get("state", ""))})


## Enemy state edges -> events.
func _watch(foes: Array, a: Object) -> void:
	for r: Dictionary in foes:
		var id := String(r.get("id", ""))
		var st := String(r.get("state", ""))
		var was := String(_prev_state.get(id, ""))
		if st != was:
			if st == "windup":
				_windup_start[id] = _t
				_event("windup", {"id": id, "heavy": bool(r.get("heavy", false)), "windup_s": snappedf(float(r.get("windup_sec", 0.0)), 0.01)})
				var camw := root.get_viewport().get_camera_3d()
				if _frames and camw != null and camw.is_position_in_frustum((r.get("feet", r.get("pos", Vector3.ZERO)) as Vector3) + Vector3(0, 1.0, 0)):
					_want_strip("windup_heavy" if bool(r.get("heavy", false)) else "windup")
			elif st == "staggered":
				_event("reel", {"id": id})
		_prev_state[id] = st


## The hooks' log (what each blow felt like) -> events.
func _pull_hooks(hooks: CombatFeelHooks) -> void:
	var lg := hooks.log
	for i in range(_hook_seen, lg.size()):
		var h: Dictionary = lg[i]
		match String(h.get("ev", "")):
			"player_hit":
				_event("hit", {"target": h.target, "riposte": bool(h.riposte), "staggered": bool(h.staggered), "kill": bool(h.kill),
					"heavy": bool(h.heavy), "damage": snappedf(float(h.damage), 0.1), "hp": snappedf(float(h.hp), 0.1),
					"hitstop_ms": int(h.hitstop_ms), "kick": snappedf(float(h.kick_deg), 0.01), "shake": snappedf(float(h.shake), 0.01),
					"vfx": h.vfx, "audio": h.audio, "word": h.word, "hit_kind": h.kind,
					"gap_cm": snappedf(float((_lv.get("last_melee_swing") as Dictionary).get("contact_gap_m", 9.0)) * 100.0, 0.1),
					"dist": snappedf(float((_lv.get("last_melee_swing") as Dictionary).get("contact_dist_m", -1.0)), 0.01),
					"off_deg": snappedf(float((_lv.get("last_melee_swing") as Dictionary).get("contact_off_deg", 0.0)), 1.0),
					"dir": String(_lv.player_actor.fsm.dir),
					"clip_t": snappedf(float((_lv.get("last_melee_swing") as Dictionary).get("contact_clip_t", -1.0)), 0.001)})
				if _frames:
					var k := "kill" if bool(h.kill) else ("riposte" if bool(h.riposte) else ("stagger" if bool(h.staggered) else ("heavy_hit" if bool(h.heavy) else "hit")))
					_want_strip(k)
			"enemy_blow":
				var res := String(h.result)
				if res == "parried":
					res = "parry"
				if res == "guard_break":
					res = "guard_broken"
				if res in ["downed", "killed"]:
					res = "hit"
				_event("blow", {"off_deg": _off_hero(String(h.attacker)), "guard": int(_lv.player_actor.fsm.state) == ActionFSM.State.BLOCK, "attacker": h.attacker, "result": res, "counter": bool(h.get("counter", false)), "damage": snappedf(float(h.damage), 0.1),
					"hitstop_ms": int(h.hitstop_ms), "kick": snappedf(float(h.kick_deg), 0.01), "shake": snappedf(float(h.shake), 0.01),
					"audio": h.audio})
				if _frames and res == "parry":
					_want_strip("parry")
				elif _frames and res == "blocked":
					_want_strip("block")
				elif _frames and res == "hit":
					_want_strip("hit_taken")
			"swing":
				_event("swing", {"heavy": bool(h.heavy), "audio": h.audio})
	_hook_seen = lg.size()
	if lg.size() > 400:
		lg.clear()
		_hook_seen = 0


# ------------------------------------------------------------------------------------------------ the scripted player

func _drive(p_policy: String, run: int, a: Object, alive: Array) -> void:
	var flank := p_policy == "flank"
	var policy := "skilled" if flank else p_policy.get_slice("+", 0)
	var hero: Vector3 = a.get("global_position")
	# The target: the nearest; the threat: the nearest one winding up at him.
	var tgt: Dictionary = {}
	var td := INF
	var threat: Dictionary = {}
	var th_d := INF
	for r: Dictionary in alive:
		var p: Vector3 = r.get("feet", r.get("pos", Vector3.ZERO))
		var d := Vector2(p.x - hero.x, p.z - hero.z).length()
		if d < td:
			td = d
			tgt = r
		var reach_d := 25.0 if bool(r.get("ranged_foe", false)) else 4.0
		if String(r.get("state", "")) == "windup" and d < reach_d and d < th_d:
			th_d = d
			threat = r
	var fsm: Object = a.get("fsm")
	if _style != &"simple" and a.get("input_style") != _style:
		var spc: Variant = _lv.get("player_ctrl")
		(spc.get("combat") as CombatInput).style = _style
		a.call("command", &"prefs", {"style": _style})
	var vit: Object = a.get("vitals")
	var tp: Vector3 = tgt.get("feet", tgt.get("pos", hero))
	var to := Vector3(tp.x - hero.x, 0.0, tp.z - hero.z)
	# A player who hears a tell turns to face it (his guard covers the front); the careless one keeps swinging at
	# whatever is nearest.
	var face := to
	if policy != "careless" and not threat.is_empty():
		var thp: Vector3 = threat.get("feet", threat.get("pos", hero))
		face = Vector3(thp.x - hero.x, 0.0, thp.z - hero.z)
	# A hand turns the view, it does not cut: at most AIM_RATE, and a beat on whoever just fell.
	var want := atan2(face.x, face.z)
	if alive.size() < _aim_n:
		_aim_hold = 0.4
	_aim_n = alive.size()
	_aim_hold -= DT
	if _aim_hold <= 0.0:
		_aim = wrapf(_aim + clampf(angle_difference(_aim, want), -AIM_RATE * DT, AIM_RATE * DT), -PI, PI) if _t > 0.1 else want
	face = Vector3(sin(_aim), 0.0, cos(_aim))
	a.call("command", &"look", {"yaw": _aim})
	if _view == &"fp":
		var pcv: Variant = _lv.get("player_ctrl")
		pcv.set("cam_yaw", atan2(face.x, face.z) + PI)      # first person: the eye looks where the hero faces
		pcv.set("cam_pitch", -0.08)

	# React to every wind-up in reach as it starts (once per wind-up), not only the nearest one's.
	for r: Dictionary in alive:
		if String(r.get("state", "")) != "windup":
			continue
		var rp: Vector3 = r.get("feet", r.get("pos", Vector3.ZERO))
		if Vector2(rp.x - hero.x, rp.z - hero.z).length() >= (25.0 if bool(r.get("ranged_foe", false)) else 4.0):
			continue
		var started := float(_windup_start.get(String(r.id), _t))
		if is_equal_approx(started, _t - DT) or (absf(started - (_t - DT)) < 0.5 * DT):
			_react(policy, run, r)
	var blocking := int(fsm.get("state")) == ActionFSM.State.BLOCK
	# Dodge.
	if _plan_dodge_at >= 0.0 and _t >= _plan_dodge_at:
		_plan_dodge_at = -1.0
		var away := -to.normalized() if to.length() > 0.01 else Vector3.BACK
		var side := Vector3(-away.z, 0.0, away.x)
		a.call("command", &"block", {"on": false})
		a.call("dodge", (side + away * 0.3).normalized())
		_event("dodge_cmd", {})
		return
	# Guard.
	var want_block := _plan_block_at >= 0.0 and _t >= _plan_block_at and _t <= _plan_block_until
	if want_block and not blocking:
		a.call("command", &"block", {"on": true, "dir": _side if _style == &"directional" else &""})
		if int(fsm.get("state")) == ActionFSM.State.BLOCK:
			_event("guard_up", {})
	elif not want_block and blocking:
		a.call("command", &"block", {"on": false})
	if _t > _plan_block_until:
		_plan_block_at = -1.0
	if want_block:
		a.call("command", &"move", {"dir": Vector3.ZERO})
		return
	# Heavy: release after the hold.
	if _heavy_hold >= 0.0:
		if _t >= _heavy_hold:
			a.call("command", &"attack_release", {})
			_heavy_hold = -1.0
		return
	if flank and td < 2.6 and threat.is_empty() and _go_round(a, tgt, to):
		return
	# Close the distance.
	var reach := _arm_reach
	if td > reach:
		a.call("command", &"move", {"dir": to.normalized(), "sprint": td > 5.0})
		return
	a.call("command", &"move", {"dir": Vector3.ZERO})
	if td < 0.9:
		a.call("command", &"move", {"dir": -to.normalized() * 0.5})
	# Attack?
	var st := String(tgt.get("state", ""))
	var idle := int(fsm.get("state")) in [ActionFSM.State.IDLE, ActionFSM.State.RECOVER]
	if not idle or _t < _rest_until:
		return
	var opening := st in ["recover", "staggered"] or (flank and _at_his_back(tgt, to)) or (_lv.get("combat_feel") as CombatFeelHooks).riposte_window_open()
	var stam := float(vit.get("stamina"))
	var go := false
	var heavy := false
	match policy:
		"careless":
			go = stam > 10.0
			heavy = _rand(run, 3) < 0.25
		"new":
			# Nothing winding up at him and no blow in flight within reach.
			var in_flight := false
			for r2: Dictionary in alive:
				var p2: Vector3 = r2.get("feet", r2.get("pos", hero))
				if String(r2.get("state", "")) == "active" and Vector2(p2.x - hero.x, p2.z - hero.z).length() < 4.0:
					in_flight = true
			if threat.is_empty() and not in_flight and stam > 30.0:
				if _swings_left <= 0:
					_swings_left = 2 + int(_rand(run, 4) * 2.0)
				go = true
				heavy = st == "staggered" and _rand(run, 5) < 0.5
		"guard":
			go = threat.is_empty() and st in ["recover", "staggered"] and stam > 25.0
		"skilled":
			# Openings first; a foe that is not about to swing (an archer caught up with) is pressed too.
			var calm := threat.is_empty() and not (st in ["windup", "active"])
			# ...but never a swing that would still be recovering when a blow already wound up lands.
			var safe := threat.is_empty() or float(threat.get("windup_sec", 0.5)) * (1.0 - float(threat.get("windup_frac", 0.0))) > 0.6
			go = safe and (opening or (calm and _rand(run, 6) < 0.06) or (calm and bool(tgt.get("ranged_foe", false)))) and stam > 25.0
			heavy = st == "staggered" or (opening and stam > 60.0 and _rand(run, 7) < 0.3)
	# Nobody who looks at his foe cuts at one behind his back: new and skilled wait until the body has come round.
	if _face_gate and policy != "careless" and absf(angle_difference((a as Node3D).rotation.y, atan2(to.x, to.z))) > FACE_RAD:
		go = false
	if not go:
		return
	var cut: StringName = &"auto"
	if _style == &"directional":
		cut = [&"right", &"left", &"overhead", &"thrust"][int(_rand(run, 9) * 3.99)]
	a.call("command", &"attack_press", {"dir": cut})
	if heavy:
		_heavy_hold = _t + 0.45
	else:
		a.call("command", &"attack_release", {})
	if policy == "new":
		_swings_left -= 1
		if _swings_left <= 0:
			_rest_until = _t + 0.6 + _rand(run, 8) * 0.6


## Whether the hero stands in the arc where a dagger counts double (DungeonFight's backstab rule).
func _at_his_back(tgt: Dictionary, to: Vector3) -> bool:
	var yaw := float(tgt.get("yaw", 0.0))
	return Vector3(sin(yaw), 0.0, cos(yaw)).dot(to.normalized()) >= 0.5


## flank: a man who is getting over his own blow, reeling, or busy with somebody else is walked round, an arm's length
## off, by the shorter way. True while he walks.
func _go_round(a: Object, tgt: Dictionary, to: Vector3) -> bool:
	if _at_his_back(tgt, to) or not (String(tgt.get("state", "")) in ["recover", "staggered"]):
		return false
	var yaw := float(tgt.get("yaw", 0.0))
	var dir := to.normalized()
	var round_him := Vector3(dir.z, 0.0, -dir.x)
	if round_him.dot(Vector3(sin(yaw), 0.0, cos(yaw))) > 0.0:
		round_him = -round_him
	a.call("command", &"move", {"dir": (round_him + dir * clampf(to.length() - 1.1, -0.6, 0.6)).normalized(), "sprint": true})
	return true


## A guard from `at` to `until`; a second wind-up while one is planned or held widens it (the guard stays up).
func _plan_guard(at: float, until: float) -> void:
	if _plan_block_at >= 0.0 and _t <= _plan_block_until:
		_plan_block_at = minf(_plan_block_at, at)
		_plan_block_until = maxf(_plan_block_until, until)
	else:
		_plan_block_at = at
		_plan_block_until = until


## A wind-up started at the hero: plan the answer by policy.
func _react(policy: String, run: int, threat: Dictionary) -> void:
	var w := float(threat.get("windup_sec", 0.5))
	var heavy := bool(threat.get("heavy", false))
	var who: Variant = threat.get("node", null)
	if _style == &"directional" and who is RigActor and is_instance_valid(who):
		_side = CombatRules.guard_side((who as RigActor).fsm.dir)
		if _rand(run, 31) > (0.7 if policy == "new" else 0.95):
			_side = [&"right", &"left", &"overhead", &"thrust"][int(_rand(run, 32) * 3.99)]
	var contact := _t + w * (1.0 - float(threat.get("windup_frac", 0.0)))
	match policy:
		"careless":
			return
		"new":
			if _rand(run, 11) > 0.6:
				return
			if heavy and _rand(run, 12) < 0.3:
				_plan_dodge_at = contact - 0.2
				return
			_plan_guard(_t + 0.30 + _rand(run, 13) * 0.30, contact + 0.35)
		"guard":
			_plan_guard(_t + 0.2, contact + 0.35)
		"skilled":
			if _rand(run, 21) > 0.9:
				return
			if heavy:
				_plan_dodge_at = contact - 0.15
				return
			_plan_guard(contact - 0.12 + (_rand(run, 22) - 0.5) * 0.06, contact + 0.3)
	_event("react", {"to": String(threat.id), "contact_in": snappedf(contact - _t, 0.01), "guard_at": snappedf(_plan_block_at - _t, 0.01)})


# ------------------------------------------------------------------------------------------------ frames

func _want_strip(kind: String) -> void:
	if int(_strips_saved.get(kind, 0)) >= 2:
		return
	for s: Dictionary in _strip_wants:
		if String(s.kind) == kind:
			return
	_strip_wants.append({"kind": kind, "imgs": _ring.duplicate(), "n": 0, "t": _t})


var _cap_i := 0


func _capture_tick() -> void:
	_cap_i += 1
	if _cap_i % STRIP_STEP != 0:
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	_ring.append(img)
	if _ring.size() > STRIP_PRE:
		_ring.remove_at(0)
	var done: Array[Dictionary] = []
	for s: Dictionary in _strip_wants:
		(s.imgs as Array).append(img)
		if (s.imgs as Array).size() >= int(STRIP_LONG.get(String(s.kind), STRIP_FRAMES)):
			done.append(s)
	for s: Dictionary in done:
		_strip_wants.erase(s)
		_save_strip(s)


func _save_strip(s: Dictionary) -> void:
	var imgs: Array = s.imgs
	var cols := 5
	var tw := 480
	var th := 270
	var sheet := Image.create(cols * tw, ceili(float(imgs.size()) / float(cols)) * th, false, Image.FORMAT_RGB8)
	for i in imgs.size():
		var im: Image = (imgs[i] as Image).duplicate()
		im.convert(Image.FORMAT_RGB8)
		im.resize(tw, th, Image.INTERPOLATE_BILINEAR)
		sheet.blit_rect(im, Rect2i(0, 0, tw, th), Vector2i((i % cols) * tw, (i / cols) * th))
	var n := int(_strips_saved.get(String(s.kind), 0))
	_strips_saved[String(s.kind)] = n + 1
	var path := "%s/strip_%s%s_%s_%d.png" % [_out, _enc, "_fp" if _view == &"fp" else "", String(s.kind), n]
	sheet.save_png(path)
	if imgs.size() > STRIP_PRE + 1:
		(imgs[STRIP_PRE] as Image).save_png(path.replace(".png", "_peak.png"))     # full size, the contact frame
	_note("strip %s at t=%.2f s -> %s (%d frames, %d ms apart)" % [String(s.kind), float(s.t), path, imgs.size(), roundi(STRIP_STEP * DT * 1000.0)])


# ------------------------------------------------------------------------------------------------ output

func _write() -> void:
	var lines := PackedStringArray()
	lines.append("# fight log: %s  (seed %d, %d runs per policy, real game, 60 Hz fixed step)" % [_enc, _seed, _runs])
	for l: String in _log:
		lines.append(l)
	lines.append("")
	lines.append("## per policy")
	var by: Dictionary = {}
	for r: Dictionary in _summary:
		var p := String(r.policy) + ("|" + String(r.arm) if String(r.get("arm", "")) != "" and _arms.size() > 1 else "")
		if not by.has(p):
			by[p] = {"n": 0, "win": 0, "time": 0.0, "wt": 0.0, "hp": 0.0, "parries": 0, "ripostes": 0, "staggers": 0, "taken": 0, "guard_breaks": 0, "hits": 0, "swings": 0}
		var b: Dictionary = by[p]
		b.n += 1
		b.win += 1 if String(r.outcome) == "win" else 0
		b.time += float(r.time_s)
		b.wt += float(r.time_s) if String(r.outcome) == "win" else 0.0
		b.hp += float(r.hero_hp_frac)
		for k: String in ["parries", "ripostes", "staggers", "taken", "guard_breaks", "hits"]:
			b[k] = int(b[k]) + int(r[k])
		b.swings += int(r.enemy_swings)
	var json_rows: Array = []
	for p: String in by.keys():
		var b: Dictionary = by[p]
		var n := maxf(1.0, float(b.n))
		var row := {"enc": _enc, "policy": p.get_slice("|", 0), "arm": p.get_slice("|", 1) if p.contains("|") else String(_arms[0]), "runs": int(b.n), "win_rate": snappedf(float(b.win) / n, 0.01),
			"mean_time_s": snappedf(float(b.time) / n, 0.1), "mean_win_s": snappedf(float(b.wt) / maxf(1.0, float(b.win)), 0.1), "mean_hp_left": snappedf(float(b.hp) / n, 0.01),
			"parries_per_fight": snappedf(float(b.parries) / n, 0.1), "ripostes_per_fight": snappedf(float(b.ripostes) / n, 0.1),
			"staggers_per_fight": snappedf(float(b.staggers) / n, 0.1), "hits_taken_per_fight": snappedf(float(b.taken) / n, 0.1),
			"guard_breaks_per_fight": snappedf(float(b.guard_breaks) / n, 0.1), "hits_per_fight": snappedf(float(b.hits) / n, 0.1),
			"enemy_swings_per_fight": snappedf(float(b.swings) / n, 0.1)}
		json_rows.append(row)
		lines.append("SUMMARY " + JSON.stringify(row))
	lines.append("")
	lines.append("## timeline of every fight (t in s; hitstop in ms; kick in degrees; shake is trauma; held-guard frames folded)")
	for r: Dictionary in _summary:
		lines.append("### %s run %d: %s in %.1f s" % [r.policy, int(r.run), r.outcome, float(r.time_s)])
		var prev_k := ""
		for e: Dictionary in r.events:
			var k := String(e.kind)
			if k == "guard_up" and prev_k == "guard_up":
				continue
			prev_k = k
			if k in ["react", "dodge_cmd", "swing"] and lines.size() > 12000:
				continue
			var rest := e.duplicate()
			rest.erase("t")
			rest.erase("kind")
			lines.append("%7.3f  %-9s %s" % [float(e.t), k, JSON.stringify(rest)])
	var f := FileAccess.open("%s/fight_log_%s.txt" % [_out, _enc], FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
		f.close()
	var j := FileAccess.open("%s/fight_summary_%s.json" % [_out, _enc], FileAccess.WRITE)
	if j != null:
		j.store_string(JSON.stringify(json_rows, "  ") + "\n")
		j.close()
