extends SceneTree
## No fight in the barrow stands still (cloud, 2026-12-23: a careful beginner stood up to seventeen minutes before foes that
## never struck, and under a guard that broke a hundred times). In the live valley, seed 11, one goblin at a time:
##   ST1  a goblin at the last of its health, before him in a corner: it gets away, or it turns and its blow lands; it never
##        begins a blow and breaks it off
##        (Before the repair this goblin does nothing at all here. In the played run it began a blow every 1.3 s and broke it off
##        to flee: this stands in for that, and does not show it.)
##   ST2  a goblin on its way round, in reach of him on uneven ground, strikes
##   ST2b a skeleton on the brink, he in the water below it: it strikes, or comes down to him
##   ST3  winded, his back to a wall, his guard just broken: before the next blow falls he can step away, dodge, shove, cut
##        and strike hard, each tried by itself
##        (a guard on the rule, not on a repair: it held before too)
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_barrow_no_standstill.gd

const CORNER := Vector3(8188.4, 2.5, -18.9)
const BEFORE_IT := Vector3(8189.3, 2.5, -17.7)
const POOL := Vector3(8180.4, 0.8, -2.9)
const BRINK := Vector3(8178.9, 1.5, -3.1)
const LEDGE := Vector3(8187.3, 2.7, -9.5)
var _p := 0
var _f := 0
var lv: LivingValley
var a: RigActor
var b: DungeonBestiary
var g := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


## The goblin at `at`, him at `me`, both whole and awake, facing each other.
func _place(me: Vector3, at: Vector3, health: float) -> void:
	a.command(&"block", {"on": false})
	a.vitals.reset()
	a.hp = a.vitals.max_hp
	lv._downed_t = -1.0
	lv._revive_grace_t = 0.0
	lv.world.teleport_player(a, me)
	a.velocity = Vector3.ZERO
	var d := at - me
	a.face_yaw = atan2(d.x, d.z)
	a.rotation.y = a.face_yaw
	lv.player_ctrl.cam_yaw = atan2(-d.x, -d.z)
	g.cell = Vector3(b._stand_at(b.world_to_cell(at)))
	g.awake = true
	g.seen_t = -1.0
	g.hold_t = 0.0
	g.reel_t = 0.0
	g.attack_t = -1.0
	g.hurt_by_slot = lv.local_slot
	g["hunt"] = {}
	g["round"] = false
	g.erase("way")
	g["still_t"] = b.sim_time
	var ai := g.ai as MonsterAI
	ai.state = &"idle"
	ai.hp = health


func _run() -> void:
	var base := OS.get_user_data_dir().path_join("test_barrow_no_standstill")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = 11
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(6)
	a = lv.player_actor
	lv.player_ctrl.input_enabled = false
	lv.action_equip_weapon_in_slot(1, "arming_sword", "iron")
	lv.action_select_weapon_slot(1)
	lv.action_toggle_dungeon()
	await _phys(20)
	b = lv.world.dungeon_bestiary
	for rec: Dictionary in b.occupants:
		if g.is_empty() and String(rec.species) == "goblin_tribe":
			g = rec
		else:
			rec.hold_t = 1e9
	_ok("ST0", not g.is_empty() and b._stand_at(b.world_to_cell(CORNER)).x >= 0, "a goblin, and the corner")
	if _f == 0:
		await _dying()
		await _ledge()
		await _brink()
		await _winded()
	print("BARROW_NO_STANDSTILL_SUMMARY: passed=%d failed=%d" % [_p, _f])
	lv.queue_free()
	await _phys(3)
	quit(int(_f > 0))


func _dying() -> void:
	_place(BEFORE_IT, CORNER, 6.0)
	var ai := g.ai as MonsterAI
	var broken_off := 0
	var was := ai.state
	var ended := ""
	var t := 0.0
	while t < 15.0 and ended == "":
		await physics_frame
		t += 1.0 / 60.0
		if was == &"telegraph" and ai.state == &"flee":
			broken_off += 1
		was = ai.state
		if a.hp < a.vitals.max_hp - 0.1:
			ended = "it struck him after %.1f s" % t
		elif b.cell_to_world(g.cell).distance_to(a.global_position) > 3.5:
			ended = "it got away after %.1f s" % t
	_ok("ST1", ended != "" and broken_off == 0, "a goblin with 6 health in a corner: %s; blows begun and broken off: %d" % [ended if ended != "" else "nothing in 15 s", broken_off])


func _ledge() -> void:
	var tried := 0
	var idle: Array[String] = []
	for k in 16:
		var at := LEDGE + Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0))
		var c := b._stand_at(b.world_to_cell(at))
		var hc := b.world_to_cell(LEDGE)
		if c.x < 0 or b.wall_between(Vector3(c), hc) or b.paths.walk_clear(Vector3(c), hc):
			continue                         # (only from where the floor is not clear right up to him)
		tried += 1
		_place(LEDGE, at, 60.0)
		g["round"] = true
		var n0 := int(g.get("blows", 0))
		var t := 0.0
		while t < 6.0 and int(g.get("blows", 0)) == n0:
			await physics_frame
			t += 1.0 / 60.0
		if int(g.get("blows", 0)) == n0:
			idle.append("%d (%.1f m)" % [k, b.cell_to_world(g.cell).distance_to(a.global_position)])
	_ok("ST2", tried > 0 and idle.is_empty(), "%d places in reach of him with no clear floor between; it began no blow in 6 s from %d: %s" % [tried, idle.size(), ", ".join(idle)])


## The way a man there would step: a metre of floor, as far from the goblin as may be.
func _way_out() -> Vector3:
	var best := Vector3.ZERO
	var far := 0.0
	for k in 16:
		var d := Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0))
		var at := a.global_position + d
		if b._stand_at(b.world_to_cell(at)).x < 0 or b.wall_between(b.world_to_cell(a.global_position), b.world_to_cell(at)):
			continue
		var off := at.distance_to(b.cell_to_world(g.cell))
		if off > far:
			far = off
			best = d
	return best


func _brink() -> void:
	var goblin := g
	for rec: Dictionary in b.occupants:
		if String(rec.species) == "skeleton" and not bool(rec.get("leads", false)):
			g = rec
	goblin.hold_t = 1e9
	_place(POOL, BRINK, 64.0)
	g["round"] = true
	var n0 := int(g.get("blows", 0)) + int(g.swing_n)
	var t := 0.0
	while t < 12.0 and int(g.get("blows", 0)) + int(g.swing_n) == n0:
		await physics_frame
		t += 1.0 / 60.0
	_ok("ST2b", int(g.get("blows", 0)) + int(g.swing_n) > n0, "he in the water at %s, a skeleton on the brink: its first blow begun after %.1f s (12: none), it at %s, %.1f m off" % [a.global_position.snappedf(0.1), t,
		b.cell_to_world(g.cell).snappedf(0.1), b.cell_to_world(g.cell).distance_to(a.global_position)])
	g.hold_t = 1e9
	g = goblin


func _winded() -> void:
	for what: String in ["step", "dodge", "shove", "cut", "strike hard"]:
		_place(CORNER, BEFORE_IT, 60.0)
		a.vitals.stamina = 0.0
		a.vitals.winded = a.vitals.winded_time
		a.command(&"block", {"on": true})
		var t := 0.0
		while t < 12.0 and a.fsm.state != ActionFSM.State.STAGGER:      # the second blow of the steady hand
			await physics_frame
			t += 1.0 / 60.0
			if a.fsm.state != ActionFSM.State.STAGGER:
				a.vitals.stamina = 0.0
				a.command(&"block", {"on": true})
		var broken := a.fsm.state == ActionFSM.State.STAGGER
		a.command(&"block", {"on": false})
		var from := a.global_position
		var out := _way_out()
		var hp0 := a.hp
		var n0 := int(g.get("blows", 0))
		var free_at := -1.0
		var did_at := -1.0
		var next_at := -1.0
		t = 0.0
		while t < 4.0 and did_at < 0.0 and next_at < 0.0:
			await physics_frame
			t += 1.0 / 60.0
			if a.fsm.state == ActionFSM.State.STAGGER:
				if free_at >= 0.0:
					next_at = t                      # struck again before he could do it
				continue
			if free_at < 0.0:
				free_at = t
				from = a.global_position
			elif a.hp < hp0 - 0.1:
				next_at = t
				continue
			match what:
				"step":
					a.command(&"move", {"dir": out, "sprint": false})
					if (a.global_position - from).dot(out) > 0.4 and t > free_at + 0.1:
						did_at = t
				"dodge":
					a.command(&"dodge", {"dir": out})
					if a.fsm.state == ActionFSM.State.DODGE:
						did_at = t
				"shove":
					a.command(&"shove")
					if a.fsm.state == ActionFSM.State.SHOVE:
						did_at = t
				_:
					a.command(&"attack_press", {"dir": &"right"})
					if what == "cut":
						a.command(&"attack_release", {})
					if a.fsm.is_attack():
						did_at = t
		a.command(&"attack_release", {})
		a.command(&"move", {"dir": Vector3.ZERO, "sprint": false})
		_ok("ST3", broken and did_at >= 0.0, "winded, his guard broken (%s), then %s: on his feet after %.2f s, done after %.2f s, the next blow on him after %.2f s (-1: none before), it began %d" % [broken, what, free_at, did_at, next_at, int(g.get("blows", 0)) - n0])
		await _phys(60)
