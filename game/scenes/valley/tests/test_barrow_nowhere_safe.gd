extends SceneTree
## Nobody can stand in the hero's room of the barrow where its leader sees him and does not come (cloud, 2026-12-23: ten
## minutes of spells into the headstone's edge, the skeleton on the bier's other side "stalking" without a step).
## In the live valley, places all round the bier and its stone and along the walls, the leader woken at its post each time:
##   NS1  at every place it strikes him within 20 s, or, where his step wakes the king on his seat and his people stand back
##        from that duel, the king does within 20 s of rising
##   NS2  a staff aimed at it (as the hand does it: camera and body turned to it) has it on the crosshair, or something
##        solid the player sees there; printed, not judged
## godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_barrow_nowhere_safe.gd -- [seed=11] [say=1]

const WITHIN_S := 20.0
var _p := 0
var _f := 0
var _say := false
var _seed := 11                   # the bots' own; the bier lies elsewhere in 42 (seed=)
var lv: LivingValley
var a: RigActor
var b: DungeonBestiary


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	for arg: String in OS.get_cmdline_user_args():
		if arg == "say=1":
			_say = true
		elif arg.begins_with("seed="):
			_seed = arg.trim_prefix("seed=").to_int()
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _phys(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	var base := OS.get_user_data_dir().path_join("test_barrow_nowhere_safe")
	DirAccess.make_dir_recursive_absolute(base)
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	lv.valley_seed = _seed
	lv.autosave_root = base
	lv.prefs_dir = base
	lv.enable_autosave = false
	root.add_child(lv)
	await _phys(6)
	a = lv.player_actor
	lv.action_equip_weapon_in_slot(1, "spell_staff", "iron")
	lv.action_select_weapon_slot(1)
	lv.player_ctrl.set_view(&"tp")
	lv.action_toggle_dungeon()
	await _phys(20)
	b = lv.world.dungeon_bestiary
	var chief := {}
	var lord := {}                       # the king on his seat, when the barrow has one
	for rec: Dictionary in b.occupants:
		if String(rec.species) == "skeleton" and bool(rec.get("leads", false)):
			chief = rec
		else:
			rec.hold_t = 1e9
			if bool(rec.get("db_seated", false)):
				lord = rec
	var hero: Dictionary = (lv.world.dungeon_built.plan as DungeonGrammar.Plan).rooms[&"hero_room"]
	_ok("NS0", not chief.is_empty() and hero.has("bier"), "the leader at the hoard, and the bier")
	var home := Vector3(chief.home)
	var mid := Vector3((hero.bier as Dictionary)["at"] as Vector3i) - Vector3((lv.world.dungeon_built as Dictionary).get("origin", Vector3i.ZERO) as Vector3i)
	# (the plan's own cells and the occupants' may differ by the building's origin: take whichever lies by the leader)
	if Vector2(mid.x - home.x, mid.z - home.z).length() > 160.0:
		mid = Vector3((hero.bier as Dictionary)["at"] as Vector3i)
	print("  bier %s, stone %s, chest %s, leader at home %s = %s" % [b.cell_to_world(mid), lv.world.barrow_end.stone_at, lv.world.barrow_end.chest_at, home, b.cell_to_world(home)])
	var places := {}
	for r: float in [14.0, 20.0, 26.0, 32.0, 40.0, 52.0, 66.0]:
		for k in 16:
			var w := b.cell_to_world(mid + Vector3(cos(TAU * k / 16.0), 0.0, sin(TAU * k / 16.0)) * r)
			var c := b._stand_at(b.world_to_cell(w))
			if c.x >= 0 and not places.has(c):
				places[c] = b.cell_to_world(Vector3(c)) + Vector3(0.0, 0.05, 0.0)
	# Where the cloud's staff stood, to a hand.
	var there := b._stand_at(b.world_to_cell(Vector3(8180.2, 1.5, 10.4)))
	if there.x >= 0:
		places[there] = b.cell_to_world(Vector3(there)) + Vector3(0.0, 0.05, 0.0)
	var safe: Array[String] = []
	var tried := 0
	var woke := 0
	var free := lv.world.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.5
	for c: Vector3i in places:
		var at: Vector3 = places[c]
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = body
		q.transform.origin = at + Vector3(0.0, 0.95, 0.0)
		q.collision_mask = 1
		q.exclude = [a.get_rid()]
		if not free.intersect_shape(q, 1).is_empty():
			continue                         # no room for him to stand there
		tried += 1
		chief.cell = home
		chief.awake = true
		chief.seen_t = -1.0
		chief.hold_t = 0.0
		chief.reel_t = 0.0
		chief.hurt_by_slot = lv.local_slot
		chief["hunt"] = {}
		chief.erase("way")
		chief["still_t"] = b.sim_time
		(chief.ai as MonsterAI).state = &"idle"
		a.vitals.hp = a.vitals.max_hp
		a.hp = a.vitals.max_hp
		lv.world.teleport_player(a, at)
		a.velocity = Vector3.ZERO
		lv._downed_t = -1.0
		lv._revive_grace_t = 0.0
		var n0 := int(chief.get("blows", 0)) + int(chief.swing_n)
		var hp0 := a.hp
		var t := 0.0
		var came := false
		var woke_at := -1.0
		var lord_at := Vector3(lord.cell) if not lord.is_empty() else Vector3.ZERO
		while t < WITHIN_S + maxf(woke_at, 0.0) and not came:
			await physics_frame
			t += 1.0 / Engine.physics_ticks_per_second
			if woke_at < 0.0 and bool(chief.get("db_held", false)) and not lord.is_empty():      # this place wakes the king, and his people stand back from him: it is he who has to come
				woke_at = t
				lord.hold_t = 0.0
				woke += 1
			came = a.hp < hp0 - 0.1
		if woke_at >= 0.0:                                       # he sits down again, for the next place
			lord.hold_t = 1e9
			lord.cell = lord_at
			lord["db_seated"] = true
			chief.erase("db_held")
		if came:
			continue
		var him := b.cell_to_world(Vector3(chief.cell))
		var me := a.global_position
		var hc := b.world_to_cell(me)
		var way := b.paths.way(Vector3(chief.cell), hc)
		var d := Vector2(him.x - me.x, him.z - me.z)
		lv.player_ctrl.cam_yaw = atan2(-d.x, -d.y)
		a.face_yaw = atan2(d.x, d.y)
		await _phys(20)
		var shot := lv._solve_shot(34.0, 0.0, 0.65)
		safe.append("%s" % me.snappedf(0.1))
		print("  SAFE %s cell %s: leader %s cell %s %.1f m off, %s awake %s, blows %d | wall %s, clear %s, room for him %s, near nodes %s and %s, way %d points ends %s, still %.1f s | aims at %s on body %s, touch %s" % [me.snappedf(0.01), hc.snappedf(0.1), him.snappedf(0.01),
			Vector3(chief.cell).snappedf(0.1), d.length(), (chief.ai as MonsterAI).state, chief.awake, int(chief.get("blows", 0)) + int(chief.swing_n) - n0, b.wall_between(Vector3(chief.cell), hc), b.paths.walk_clear(Vector3(chief.cell), hc), b.paths.room_at(hc),
			b.paths._near(Vector3(chief.cell)), b.paths._near(hc), way.size(), way[-1] if not way.is_empty() else Vector3.INF, b.sim_time - float(chief.get("still_t", b.sim_time)), (shot["aim_point"] as Vector3).snappedf(0.1), shot["on_body"], lv.spell_touch_wanted()])
	_ok("NS1", safe.is_empty() and tried > 20, "%d places tried round the bier (at %d of them the king himself rose and came); nobody struck him at %d: %s" % [tried, woke, safe.size(), ", ".join(safe)])
	print("BARROW_NOWHERE_SAFE_SUMMARY: passed=%d failed=%d" % [_p, _f])
	lv.queue_free()
	await _phys(3)
	quit(int(_f > 0))
