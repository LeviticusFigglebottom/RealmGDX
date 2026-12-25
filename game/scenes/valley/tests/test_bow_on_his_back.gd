extends SceneTree
## Every arm that shoots, casts or is thrown, held ready while another hangs on his back or at his hip: he aims with what is
## in his hands. (A crossbow held to the shoulder pointed 55 degrees past the mark when a longbow hung behind him.)
##   BB1 a bow's arrow and the crossbow's groove lie on the shot, whatever hangs on him
##   BB2 trunk and arms stand as they do with nothing hung on him: sling, staff, javelin, axe and knife too
##   BB4 the crossbow's winding is the crossbow's: what he takes in its place is ready
##   BB5 the arm that goes round a hilt is let off, and seldom
##   BB3 planted: the first bow found anywhere on him is the one he aims with (VoxelRig.any_bow)
##   godot --headless --fixed-fps 60 --path game --script res://scenes/valley/tests/test_bow_on_his_back.gd

const OFF := 3.0               # degrees, as in test_shot_as_drawn
const STANDS := 5.0            # degrees a limb may stand elsewhere than with nothing hung on him: he breathes
const READY_TICKS := 70
const SETTLE := 14
const CAST_TICKS := 36
const HELD := [["longbow", "wpn.ranged.longbow"], ["shortbow", "wpn.ranged.shortbow"], ["crossbow", "wpn.ranged.crossbow"], ["sling", "wpn.ranged.sling"],
	["staff", "spell_staff", "masterwork_gilt"], ["javelin", "wpn.thrown.javelin"], ["axe", "wpn.thrown.axe"], ["knife", "wpn.thrown.knife"]]
const HUNG := ["longbow", "shortbow", "crossbow", "sling", "staff", "javelin", "throwing_axe", "throwing_knife"]

var lv: LivingValley
var a: RigActor
var yaw := 0.0
var fails := 0
var checks := 0
var looked := 0
var let_off := 0                  # looks in which the left arm was going round a hilt and was not compared


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


func _go(n: int) -> void:
	for i in n:
		lv.player_ctrl.cam_yaw = yaw
		lv.player_ctrl.cam_pitch = 0.0
		a.vitals.reset()
		await physics_frame


func _weapon() -> Node3D:
	return lv.get(&"_equipped_world_weapon") as Node3D


func _hang(kind: String) -> void:
	ArmsWorn.hang(a.rig, [GearHolds.make("spell_staff" if kind == "staff" else kind)] if kind != "" else [], a.weapon)


## Degrees between the shot and what is drawn; -1 for what has no line of its own.
func _off() -> float:
	var w := _weapon()
	var way: Vector3 = lv.call(&"_hero_shot_way")
	var arrow: Variant = w.get(&"arrow_node")
	if arrow is Node3D:
		return rad_to_deg((arrow as Node3D).global_basis.z.angle_to(way)) if (arrow as Node3D).visible else 180.0
	if GearHolds.model(w) == "crossbow":
		return rad_to_deg(RigAim.tiller(w).angle_to(way))
	return -1.0


## How trunk and arms stand, seen from the way of the shot.
func _stand(kind: String) -> Dictionary:
	var to := Basis.looking_at(((lv.call(&"_hero_shot_way") as Vector3) * Vector3(1, 0, 1)).normalized()).inverse()
	var out := {}
	for b: StringName in [&"torso", &"upper_arm_l"] + ([&"lower_arm_l", &"upper_arm_r", &"lower_arm_r"] if kind != "sling" else []):      # (a sling goes round and round, and the other hand keeps time)
		if String(b).ends_with("arm_l") and a.rig._hilt_lift.y > 0.002:
			continue                                         # (it goes round the axe at his hip, as it should: VoxelRig._arm_off_hilt)
		out[b] = (to * (a.rig.bones[b] as Node3D).global_basis.orthonormalized()).get_rotation_quaternion()
	return out


static func _apart(one: Dictionary, two: Dictionary) -> Array:
	var most := [0.0, ""]
	for b: StringName in one:
		if not two.has(b):
			continue
		var d := rad_to_deg((one[b] as Quaternion).angle_to(two[b]))
		if d > float(most[0]):
			most = [d, String(b)]
	return most


## How he stands over the next moments: a whole round of the sling, a few ticks of anything else.
func _sway(kind: String) -> Array:
	var out: Array = []
	for i in (32 if kind == "sling" else 4):
		out.append(_stand(kind))
		await _go(1)
	return out


static func _nearest(stands: Array, one: Dictionary) -> Array:
	var best := [INF, ""]
	for s: Dictionary in stands:
		var d := _apart(s, one)
		if float(d[0]) < float(best[0]):
			best = d
	return best


## A readied spell leaves by itself after a second: each time a press of its own, looked at on the same tick of it.
func _cast_with(hung: String) -> Dictionary:
	_hang(hung)
	a.command(&"attack_press", {"dir": &"auto"})
	await _go(CAST_TICKS)
	var out := {"stands": _stand("staff"), "ready": a.fsm.state == ActionFSM.State.WINDUP and a.rig._aim.z > 0.9}
	a.command(&"attack_release")
	await _go(100)
	return out


func _staff() -> int:
	var bare: Dictionary = await _cast_with("")
	_ok("BB0", bool(bare.ready), "the staff is held ready")
	var worst := [0.0, "", ""]
	for hung: String in HUNG:
		if hung != "staff":
			var with_it: Dictionary = (await _cast_with(hung)).stands
			looked += 1
			if not with_it.has(&"upper_arm_l"):
				let_off += 1
			var d := _apart(bare.stands, with_it)
			if float(d[0]) > float(worst[0]):
				worst = [d[0], d[1], hung]
	_ok("BB2", float(worst[0]) <= STANDS, "the staff: he stands as with nothing hung on him, at most %.1f degrees elsewhere (%s, with the %s)" % worst)
	VoxelRig.any_bow = true
	var went := _apart(bare.stands, (await _cast_with("longbow")).stands)
	VoxelRig.any_bow = false
	print("       planted, the staff held, the longbow hung on him: %.0f degrees astray" % went[0])
	return 1 if float(went[0]) > STANDS else 0


func _run() -> void:
	OS.set_environment("REALM_REGION", "1")
	lv = (load("res://scenes/valley/living_valley.tscn") as PackedScene).instantiate() as LivingValley
	var tmp := OS.get_user_data_dir().path_join("bow_on_his_back")
	lv.valley_seed = 42
	lv.autosave_root = tmp
	lv.prefs_dir = tmp
	lv.enable_autosave = false
	root.add_child(lv)
	while not lv._ready_done:
		await process_frame
	if lv.hud_orchestrator != null and ValleyOrientation.is_asking(lv):
		ValleyOrientation.of(lv).choose("skip")
	a = lv.player_actor
	yaw = a.rotation.y + PI
	lv.player_ctrl.set_view(&"tp")
	await _go(30)
	var planted := 0
	for row: Array in HELD:
		var kind: String = row[0]
		lv.action_equip_weapon_in_slot(1, row[1], row[2] if row.size() > 2 else "steel")
		lv.action_select_weapon_slot(1)
		await _go(40)
		_hang("")
		if kind == "staff":
			planted += await _staff()
			continue
		a.command(&"attack_press", {"dir": &"auto"})
		await _go(READY_TICKS)
		_ok("BB0", a.fsm.state == ActionFSM.State.WINDUP and a.fsm.charging and a.rig._aim.z > 0.9, "the %s is held ready (state %d, button %s, aim %.2f)" % [kind, a.fsm.state, a.fsm.charging, a.rig._aim.z])
		var worst := [0.0, "", ""]
		var worst_off := [-1.0, ""]
		for hung: String in HUNG:
			if hung == kind or hung == "throwing_" + kind:
				continue
			_hang("")
			await _go(SETTLE)
			var bare := await _sway(kind)
			_hang(hung)
			await _go(SETTLE)
			var with_it := _stand(kind)
			var off := _off()
			_hang("")
			await _go(SETTLE)
			looked += 1
			if not with_it.has(&"upper_arm_l"):
				let_off += 1
			var d := _nearest(bare + await _sway(kind), with_it)      # (his arm sways as he holds: as before it or as after it)
			if float(d[0]) > float(worst[0]):
				worst = [d[0], d[1], hung]
			if off > float(worst_off[0]):
				worst_off = [off, hung]
			if hung in ["longbow", "shortbow"]:
				VoxelRig.any_bow = true
				bare = await _sway(kind)
				_hang(hung)
				await _go(SETTLE)
				d = _nearest(bare, _stand(kind))
				var went := maxf(float(d[0]), _off())
				VoxelRig.any_bow = false
				await _go(SETTLE)
				if went > STANDS:
					planted += 1
				print("       planted, the %s held, the %s hung on him: %.0f degrees astray" % [kind, hung, went])
		if float(worst_off[0]) >= 0.0:
			_ok("BB1", float(worst_off[0]) <= OFF, "the %s lies at most %.1f degrees off the shot (with the %s hung on him)" % [kind, worst_off[0], worst_off[1]])
		_ok("BB2", float(worst[0]) <= STANDS, "the %s: he stands as with nothing hung on him, at most %.1f degrees elsewhere (%s, with the %s)" % [kind, worst[0], worst[1], worst[2]])
		a.command(&"attack_release")
		await _go(20)
		if kind == "crossbow":
			var left := lv._reload_t
			lv.action_equip_weapon_in_slot(1, "wpn.ranged.sling", "steel")
			await _go(20)
			a.command(&"attack_press", {"dir": &"auto"})
			await _go(20)
			_ok("BB4", left > 0.5 and a.fsm.state == ActionFSM.State.WINDUP, "%.1f s of winding left on the crossbow, he takes the sling: it does not wait for that" % left)
			a.command(&"attack_release")
		await _go(60)
	_ok("BB3", planted >= 10, "planted, the first bow found on him: astray in %d holds" % planted)
	_ok("BB5", looked >= 50 and let_off * 4 <= looked, "the left arm was let off for a hilt at his hip in %d of %d looks, a quarter at most" % [let_off, looked])
	print("BOW ON HIS BACK: %d of %d" % [checks - fails, checks])
	quit(mini(fails, 100))
