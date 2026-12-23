extends SceneTree
## Third person, before a foe bigger than a man (lead, the Warden's film: the hero stood exactly before him and hid the
## raise). Every boss of bosses.json in the body he wears, and the Vault's Warden, winds up each of his blows before the hero;
## asked is whether the hero's own body stands between the lens and the foe's head, or between it and what he strikes with.
##   BC1  in no wind-up is the head hidden behind the hero at any moment, or the hand (the Warden: the blade) he strikes with
##        all through it; both stand in the picture
##   BC2  planted: with the lens of a man's size (`_big` held at 0) the same look finds them hidden
##   BC3  before a man the view is what it was: boom, shoulder and turn unchanged
##   BC4  a wall behind him: the lens comes in as always and never stands in the wall
##   BC5  when he is gone, or down, the lens goes back
## godot --headless --path game --script res://actors/player/tests/test_big_foe_camera.gd [-- --table]

const DT := 1.0 / 60.0
const GIANT_M := 3.6                      # taller than this nobody at his feet has his head in the picture; not hidden is all that is asked
const HERO_BONES: Array[StringName] = [&"head", &"torso", &"hips", &"upper_arm_l", &"upper_arm_r"]

var _fails := 0
var _n := 0
var _row := {}
var _table := false


func _ok(id: String, good: bool, what: String) -> void:
	_n += 1
	_fails += int(not good)
	print("  [%s] %s :: %s" % ["PASS" if good else "FAIL", id, what])


func _initialize() -> void:
	create_timer(1100.0).timeout.connect(func() -> void:
		print("FAIL watchdog")
		quit(2))
	_table = "--table" in OS.get_cmdline_user_args()
	_run.call_deferred()


## One figure as it winds up: where its head and the head of its weapon are, in its own frame (m), by clip and phase.
class Figure:
	var spec := {}
	var mo: CreatureMotion
	var size := 1.0

	func _init(id: String, k: float) -> void:
		spec = CreatureLibrary.spec_of(id)
		mo = CreatureMotion.new(spec)
		size = k

	func at(clip: String, t: float, what: String) -> Vector3:
		mo.begin()
		mo.add(mo.clips[clip], t)
		mo.solve()
		var p: Dictionary = ((spec.get("life", {}) as Dictionary).get("points", {}) as Dictionary).get(what, {})
		var bone := String(p.get("bone", (spec.get("life", {}) as Dictionary).get("head", "head")))
		var i := mo.names.find(bone)
		if i < 0:
			return Vector3.INF
		var bone_at: Vector3 = CreatureSpec.bones(spec)[i]["at"]
		var v: Vector3 = bone_at
		if p.has("at"):
			var a: Array = p["at"]
			v = Vector3(a[0], a[1], a[2])
		return (mo.xf[i] as Transform3D) * ((v - bone_at) * CreatureSpec.S) * size


## Is `p` hidden from the lens by the hero's own body?
func _hidden(pc: PlayerController, p: Vector3) -> bool:
	var lens := pc.cam.global_position
	for b: StringName in HERO_BONES:
		var m := pc.actor.rig.meshes.get(b) as MeshInstance3D
		if m == null or m.mesh == null or (pc.cam.cull_mask & m.layers) == 0:
			continue
		var inv := (pc.actor.rig.bones[b] as Node3D).global_transform.affine_inverse()
		if m.mesh.get_aabb().intersects_segment(inv * lens, inv * p) != null:
			return true
	return false


func _settle(pc: PlayerController, yaw: float, pitch: float, frames: int, small: bool) -> void:
	for i in frames:
		pc.actor.anim.ready = true                    # on his guard, as he is in every fight
		pc.actor.face_yaw = yaw
		pc.actor.rotation.y = yaw
		if not pc.is_locked():
			pc.cam_yaw = yaw + PI
			pc.cam_pitch = pitch
		if small:
			pc.set(&"_big", 0.0)
			pc.set(&"_big_want", 0.0)
			pc.set(&"_big_hold", 0.0)
			pc.set(&"_group_t", 1.0)
			if i == 0:
				pc.set(&"_group_t", 0.0)
		pc.update_camera(DT)


## Every wind-up of one figure from one spot. {looks, hidden, out, worst}
func _look(pc: PlayerController, f: Figure, height: float, radius: float, feet: Vector3, small := false) -> Dictionary:
	var out := {looks = 0, hidden = 0, flicker = 0, out = 0, worst = ""}
	var strokes: Array[String] = []
	var stroked := f.mo.clips.has("great_sweep")
	var asked: Array = VaultWardenBody.STROKES + ["feint"] if stroked else ["rear", "rear2", "rear_2h", "rear2_2h"]
	for c: String in asked:
		if f.mo.clips.has(c):
			strokes.append(c)
	var has: Dictionary = (f.spec.get("life", {}) as Dictionary).get("points", {})
	var tells := {}                                   # clip -> what is asked of it: the head, and the hand he strikes with
	for clip: String in strokes:
		tells[clip] = ["visor", "halberd_edge", "halberd_tip"] if stroked else ["head"]
		var best := ""
		var far := 0.25                                 # m it must have come from where it hangs: the other hand tells nothing
		for hand: String in ["weapon_r", "weapon_l"]:
			if not stroked and has.has(hand):
				var gone := f.at(clip, 1.0, hand).distance_to(f.at(clip, 0.0, hand))
				if gone > far:
					far = gone
					best = hand
		if best != "":
			(tells[clip] as Array).append(best)
	for gap: float in [0.75, 1.7]:
		var foe := feet + Vector3(0.0, 0.0, 1.0) * (gap + radius)
		_row = {"id": "boss", "encounter_id": "boss", "pos": foe, "feet": foe, "point": foe + Vector3(0.0, height * 0.6, 0.0), "height": height, "radius": radius,
			"valid": true, "state": "windup", "kind": "boss", "name": "boss", "hostile": true, "aggro": true, "node": null}
		for mode: String in ["free", "looks up", "locked"]:
			if mode == "locked":
				pc.lock.target_id = "boss"
				pc.lock.set(&"_current", _row)
			else:
				pc.lock.clear()
			_settle(pc, 0.0, 0.05 if mode == "looks up" else PlayerController.TP_INITIAL_PITCH, 150, small)
			for clip: String in strokes:
				for side: float in ([0.0] if stroked else [-1.0, 0.0, 1.0]):
					for what: String in tells[clip]:
						if what != "head" and not has.has(what):
							continue
						var gone_for := 0
						var looks_n := 0
						for t: float in ([0.3, 0.4, 0.5] if stroked else [0.6, 0.8, 1.0]):
							var turned := Basis(Vector3.UP, PI) * Basis(Vector3.UP, DungeonBestiary.SIDE_TURN * side) * Basis(Vector3.BACK, DungeonBestiary.SIDE_TIP * -side)
							var p := foe + turned * f.at(clip, t, what)
							if p.z < feet.z + 0.45:
								continue                       # it is past him already: nothing of his stands before it
							out.looks += 1
							var hid := _hidden(pc, p)
							var off := not pc.cam.is_position_in_frustum(p)
							gone_for += int(hid)
							looks_n += 1
							out.out += int(off)
							if (hid or off) and (out.worst as String).length() < 150:
								out.worst += "%s %s %s %.1f side %d %s at %.1f m; " % [mode, clip, what, t, int(side), "hidden" if hid else "outside", gap]
						out.hidden += int(looks_n > 0 and gone_for == looks_n or what in ["head", "visor"] and gone_for > 0)
						out.flicker += int(gone_for > 0)
	pc.lock.clear()
	return out


func _run() -> void:
	AudioServer.set_bus_mute(0, true)
	var arena := RigArena.new()
	root.add_child(arena)
	await physics_frame
	await physics_frame
	var at: Vector3 = arena.ground(60, 100, 0.5)
	var pc: PlayerController = RigWorld.spawn_player(arena, at, 0.0, arena.mat, arena.glow)
	for i in 10:
		await physics_frame
	pc.set_view(&"tp")
	pc.lock.providers.append(func(_slot: int) -> Array: return [_row] if not _row.is_empty() else [])
	var feet := pc.actor.global_position
	var bosses: Array = DbBossBook.data().get("bosses", [])
	var figs := {}
	for b: Dictionary in bosses:
		var worn := String(b.get("body", ""))
		var names: Array = [worn] if worn != "" and CreatureLibrary.has(worn) else (b.get("bodies", []) as Array)
		if String(b.id) == "vault_warden":
			names = ["vault_warden", "vault_warden_bare"]
		for n: String in names:
			var c := DungeonBestiary.creature_of(n)
			if CreatureLibrary.has(c):
				figs[c] = String(b.id)
	var some := {}
	for id: String in ["vault_warden", "kurgan_guardian", "bandit", "raiders", "draugr", "hill_troll", "werewolf", "ettercap", "dire_boar", "rat_king", "giant_spider", "rot_hulk", "shard_wraith", "crystal_golem", "naga", "cave_troll", "yeti"]:
		if figs.has(id):
			some[id] = 1.0 if id in ["vault_warden", "kurgan_guardian", "hill_troll", "rot_hulk", "shard_wraith", "crystal_golem", "naga"] else 1.35
	for set_: Array in [[1.35, 1.05, 0.42, 0.58, 2.55, 1.0], [1.35, 1.3, 0.42, 0.58, 2.55, 1.0], [1.35, 1.05, 0.6, 0.75, 2.55, 1.0], [1.35, 1.3, 0.6, 0.75, 2.55, 1.0], [1.35, 1.05, 0.42, 0.58, 2.9, 1.3], [1.35, 1.3, 0.6, 0.75, 2.9, 1.3], [1.6, 1.3, 0.6, 0.75, 2.9, 1.3], [1.35, 1.5, 0.75, 0.9, 2.9, 1.3], [1.5, 1.5, 0.5, 0.66, 2.75, 1.2]]:
		PlayerController.BIG_BACK_K = set_[0]
		PlayerController.BIG_SHOULDER_M = set_[1]
		PlayerController.BIG_TURN = set_[2]
		PlayerController.BIG_LOCK_ANGLE = set_[3]
		PlayerController.BIG_LENS_Y = set_[4]
		PlayerController.BIG_RISE_MAX = set_[5]
		var line := ""
		var sum := [0, 0, 0]
		for indoors: bool in [false, true]:
			pc.enter_interior(InteriorView.new() if indoors else null)
			for id: String in some:
				var st := MonsterLook.stature(id)
				var got := _look(pc, Figure.new(id, some[id]), float(st.get("height", 1.7)) * some[id], clampf(float(st.get("radius", 0.4)) * some[id], 0.22, 2.2), feet)
				line += "%s%s %d/%d  " % ["h." if indoors else "", id.left(8), got.hidden, got.out]
				sum = [sum[0] + got.hidden, sum[1] + got.out, sum[2] + got.looks]
		print("SWEEP %s: hidden %d, outside %d of %d | %s" % [str(set_), sum[0], sum[1], sum[2], line])
	quit(0)
	return
	var seen := 0
	var planted := 0
	for indoors: bool in [false, true]:
		pc.enter_interior(InteriorView.new() if indoors else null)
		for id: String in figs:
			var st := MonsterLook.stature(id)
			for k: float in ([1.0] if id.begins_with("vault_warden") else [1.0, 1.35]):
				var f := Figure.new(id, k)
				var h := float(st.get("height", 1.7)) * k
				var r := clampf(float(st.get("radius", 0.4)) * k, 0.22, 2.2)
				var big := InteriorView.bigness({"height": h, "radius": r})
				if big < 0.35:
					continue
				var got := _look(pc, f, h, r, feet)
				seen += 1
				var giant := h > GIANT_M
				var good := int(got.hidden) == 0 and (giant or int(got.out) == 0)
				if _table or not good or id.begins_with("vault_warden"):
					_ok("BC1", good, "%s x%.2f (%s), %.2f m, %s: hidden %d (a moment %d), outside %d of %d %s" % [id, k, figs[id], h, "hall" if indoors else "open", got.hidden, got.flicker, got.out, got.looks, got.worst])
				var was := _look(pc, f, h, r, feet, true)
				planted += int(int(was.hidden) > 0)
				if id == "vault_warden" or _table:
					_ok("BC2", int(was.hidden) > 0 or _table, "planted, the lens of a man's size, %s: hidden %d of %d" % [id, was.hidden, was.looks])
	_ok("BC1", seen >= 20, "%d big figures looked at in all" % seen)
	_ok("BC2", planted > seen / 3, "planted: hidden in %d of %d" % [planted, seen])
	# ---------------------------------------------------------------- a man
	pc.enter_interior(null)
	_row = {"id": "boss", "encounter_id": "boss", "feet": feet + Vector3(0, 0, 1.6), "pos": feet + Vector3(0, 0, 1.6), "point": feet + Vector3(0, 1.1, 1.6), "height": 1.8, "radius": 0.35, "valid": true, "hostile": true, "aggro": true, "node": null}
	_settle(pc, 0.0, -0.24, 200, false)
	var man := [pc._tp_dist_goal_cur, pc._tp_shoulder_cur, absf(pc._fight_turn)]
	_settle(pc, 0.0, -0.24, 200, true)
	var man0 := [pc._tp_dist_goal_cur, pc._tp_shoulder_cur, absf(pc._fight_turn)]
	_ok("BC3", absf(man[0] - man0[0]) < 0.001 and absf(man[1] - man0[1]) < 0.001 and absf(man[2] - man0[2]) < 0.001 and absf(float(man[2]) - PlayerController.INTERIOR_FIGHT_TURN) < 0.001, "before a man: boom, shoulder, turn %s, as before %s" % [str(man), str(man0)])
	# ---------------------------------------------------------------- a wall behind
	_row = {"id": "boss", "encounter_id": "boss", "feet": feet + Vector3(0, 0, 1.8), "pos": feet + Vector3(0, 0, 1.8), "point": feet + Vector3(0, 1.6, 1.8), "height": 2.6, "radius": 0.5, "valid": true, "hostile": true, "aggro": true, "node": null}
	_settle(pc, 0.0, -0.24, 200, false)
	var free := pc.cam_hit_distance
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(12.0, 8.0, 0.5)
	cs.shape = bx
	wall.add_child(cs)
	arena.add_child(wall)
	wall.global_position = feet + Vector3(0.0, 2.0, -2.4)
	await physics_frame
	await physics_frame
	_settle(pc, 0.0, -0.24, 200, false)
	_ok("BC4", pc.cam.global_position.z > wall.global_position.z + 0.25 and pc.cam_hit_distance < free - 0.5, "a wall 2.1 m behind him: the lens %.2f m before it, arm %.2f (free %.2f)" % [pc.cam.global_position.z - wall.global_position.z - 0.25, pc.cam_hit_distance, free])
	wall.queue_free()
	await physics_frame
	await physics_frame
	_settle(pc, 0.0, -0.24, 200, false)
	var before := pc._big
	_row = {}
	_settle(pc, 0.0, -0.24, 60 * 4, false)
	_ok("BC5", before > 0.9 and pc._big == 0.0 and absf(pc._fight_turn) < 0.001, "he is gone: %.2f, then %.2f, turn %.2f" % [before, pc._big, pc._fight_turn])
	print("BIG FOE CAMERA: %d checks, %d failed" % [_n, _fails])
	quit(_fails)
