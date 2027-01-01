extends "res://rig/tests/test_gear_on_back.gd"
## A rider with everything on, as he and she are DRAWN: the board on his back, the cloak under it, the bow beside it. (Seen in a film of
## 1 January: at a halt the board stood off him like an open door, a hand at its foot, and the cloak went as a strip into her flank.)
##   KR1  the board lies along his spine: nowhere up to his shoulder blades is it further off him than it is on foot, by OFF, and its foot
##        stands out from its head by LEANS at most
##   KR2  nor does it go into her deeper than IN, nor its face into him (its grip is laid into his back, GearSeat)
##   KR3  the cloak does not go into her deeper than HEM, and where it ends it lies on her: at a walk and a trot no higher than OVER
##   KR4  the bow goes neither into her nor into him deeper than IN
##   PLANT  as it was (VoxelRig.saddle_dead): KR1 and KR3 are red
##   godot --headless --fixed-fps 60 --path game --script res://mounts/tests/test_kit_rider.gd [-- only=a,b state=halt plant=1]

const OFF := 0.03                  # m
const LEANS := 26.0               # degrees
const BLADES := 0.30               # m up his trunk
const IN := 0.04
const HEM := 0.04
const OVER := 0.06
const LANE := 0.10                 # m to either side of his spine
const SMALL := {body = "fem", build = "lean", height = "short", dress = "ranger"}
const LARGE := {build = "heavy", height = "tall"}
var WHO := {
	"round": {item = ["shd.round", "buckler"], worn = ["cloak"]},
	"round_small": SMALL.merged({item = ["shd.round", "buckler"], worn = ["cloak"]}),
	"tower": {item = ["shd.tower", "kite_shield"], worn = ["cloak"]},
	"heater": {shield = "heater_shield", worn = ["cloak"]},
	"heater_bare": {shield = "heater_shield"},
	"heater_small": SMALL.merged({shield = "heater_shield", worn = ["cloak"]}),
	"heater_large": LARGE.merged({shield = "heater_shield", worn = ["mail", "cloak"]}),
	"heater_bow": {shield = "heater_shield", back = "recurve_bow", worn = ["cloak"]},
	"heater_bow_small": SMALL.merged({shield = "heater_shield", back = "recurve_bow", worn = ["cloak"]}),
	"kite": {shield = "kite_shield", worn = ["cloak"]},
	"kite_small": SMALL.merged({shield = "kite_shield", worn = ["cloak"]}),
	"kite_large_bow": LARGE.merged({shield = "kite_shield", back = "recurve_bow", worn = ["mail", "cloak"]}),
	"bow": {arch = "recurve_bow", worn = ["cloak"]},
}
const GAITS: Array[String] = ["halt", "walk", "trot", "canter", "gallop"]
const TRUNK: Array[Array] = [[-14.2, 21.6, 1.5, 2.3], [-12.7, 21.2, 2.9, 4.3], [-8.8, 21.4, 3.75, 4.9], [-3.6, 20.7, 3.35, 4.5], [2.6, 19.9, 3.65, 5.4], [6.6, 20.1, 3.35, 5.8]]
var _planted := false
var _of: Mesh


func _initialize() -> void:
	_states = PackedStringArray(GAITS)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a.begins_with("state="):
			_states = a.substr(6).split(",")
		elif a == "plant=1":
			_planted = true
	_run.call_deferred()


func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var bad := {}
	for dead: bool in ([true] if _planted else [false, true]):
		VoxelRig.saddle_dead = dead
		for who: String in WHO:
			if not _only.is_empty() and not who in _only or dead and not _planted and who != "heater" and _only.is_empty():
				continue
			await _one(who, dead and not _planted, bad)
	if not _planted:
		_say("PLANT", bad.has("KR1") and bad.has("KR3"), "as it was: red in %s" % [bad.keys()])
	print("KIT_RIDER_SUMMARY: passed=%d failed=%d" % [_n - _bad, _bad])
	_end()


func _say(id: String, ok: bool, what: String) -> void:
	_n += 1
	_bad += int(not ok)
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", id, what])


func _one(who: String, dead: bool, bad: Dictionary) -> void:
	var a := Sheet.dressed(root, MAN.merged(WHO[who], true))
	a.standalone = true
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 150000 and not a.rig._full:
		await process_frame
		if a.rig.figure != null:
			a.rig._use_full(true)
	a.rig.set_process(false)
	if not a.rig._skeleton.is_valid():
		a.rig._skeleton = root.get_world_3d().space
	if (WHO[who] as Dictionary).has("item"):       # (by its name as the game has it: "round_shield" builds a heater)
		a.rig.hold(&"weapon_l", WeaponMeshFactory.build_shield_item(WHO[who].item[0], WHO[who].item[1]))
	_body_of(a.rig)
	if not a.rig._full or _pts.is_empty():
		_say("KR0", false, "%s: no near body (%d points)" % [who, _pts.size()])
		a.free()
		return
	a.rig.stowed = true
	a.anim.stowed = true
	a.rig.sling(&"")
	var on := {}
	for i in _pts.size():
		on[_on[i * 4]] = int(on.get(_on[i * 4], 0)) + 1
	print("       %s: %d points, %d loose, on %s; cloak bones %s; board at %s" % [who, _pts.size(), _loose.count(1), on, _cloak_bones().keys(), a.rig.held(&"weapon_l").get_parent().name if a.rig.held(&"weapon_l") != null else "-"])
	var foot := {}
	_enter(a, "stand")
	for f in 120:
		_step(a, "stand", f)
		a.rig._eye_m = 0.0
		a.rig.sync_skin(DT)
		if f % 10 == 0 and f > 50:
			_see(a.rig, foot)
	_mount(a)
	_horse.setup("bramble", HorseTerrain.new(), true)
	for st: String in _states:
		_horse.winded = st == "canter"
		_horse.stamina = 45.0 if st == "canter" else 100.0
		_horse.place(Vector3(0.0, 0.0, 3.0), 0.0)
		_horse.speed = MountData.gait_speed(StringName(st)) if st != "halt" else 0.0
		_horse.sprint_t = 5.0
		var got := {}
		for f in 200:
			var goes := st != "halt" and (st != "walk" or _horse.speed < MountData.gait_speed(&"walk"))
			a.command(&"move", {"dir": Vector3(0, 0, 1) if goes else Vector3.ZERO, "sprint": st in ["canter", "gallop"]})
			a.tick(DT)
			_horse.tick(DT)
			_horse.animate(DT)
			a.rig._eye_m = 0.0
			a.rig.sync_skin(DT)
			if f > 90 and f % 4 == 0:
				_see(a.rig, got)
		var row := "%s, %s" % [who, st]
		print("       %s%s: %s" % [row, " as it was" if dead else "", got])
		var rows := []
		if got.has("leans") and got.has("off"):
			rows.append(["KR1", got.off < float(foot.off) + OFF and got.leans < LEANS, "the board %.1f cm off his back and %.0f degrees out at its foot, %.1f and %.0f on foot" % [got.off * 100.0, got.leans, foot.off * 100.0, foot.leans]])
		if got.has("board_in_her"):
			rows.append(["KR2", got.board_in_her < IN and got.board_in_him <= IN + 0.001, "the board %.1f cm in her, %.1f in him (%.1f on foot)" % [got.board_in_her * 100.0, got.board_in_him * 100.0, foot.board_in_him * 100.0]])
		if got.has("hem_in"):
			rows.append(["KR3", got.hem_in < HEM and got.hem_over > -HEM, "the cloak %.1f cm in her" % (got.hem_in * 100.0)])
			if st in ["halt", "walk", "trot"]:
				rows.append(["KR3", got.hem_over < OVER, "its hem %.1f cm over her" % (got.hem_over * 100.0)])
		if got.has("bow_in_her"):
			rows.append(["KR4", got.bow_in_her < IN and got.bow_in_him <= IN + 0.001, "the bow %.1f cm in her, %.1f in him (%.1f on foot)" % [got.bow_in_her * 100.0, got.bow_in_him * 100.0, foot.bow_in_him * 100.0]])
		for r: Array in rows:
			if dead:
				if not r[1]:
					bad[r[0]] = true
			else:
				_say(r[0], r[1], "%s: %s" % [row, r[2]])
	_get_off(a)
	a.free()


## The worst of one tick, added to `w`.
func _see(rig: VoxelRig, w: Dictionary) -> void:
	if rig.skins[0].mesh != _of:            # (the cloak comes with another figure, later)
		_of = rig.skins[0].mesh
		_body_of(rig)
	var body := _drawn_body(rig)
	var trunk := rig.drawn_bone(rig._bone_list.find(rig.bones[&"torso"])).orthonormalized()
	var inv := trunk.affine_inverse()
	var his := {}
	for i in body.size():
		if _loose[i] == 0:
			var q := inv * body[i]
			var c := Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))
			his[c] = maxf(his.get(c, -INF), -q.z)
	var skin := _skin(body)
	var out_there := rig.global_transform
	var hers := _hers()
	for place: StringName in [&"shield_back", &"buckler_belt", &"stow_back", &"arms_back"]:
		var at := rig.sockets.get(place) as Node3D
		if at == null:
			continue
		for it: Node3D in at.get_children():
			var what := "board" if place in [&"shield_back", &"buckler_belt"] else "bow"
			if it.is_queued_for_deletion() or what == "bow" and GearHolds.model(it) != "recurve_bow":
				continue
			var x := at.transform * it.transform                 # (in his trunk's space)
			if place == &"buckler_belt":
				x = inv * rig.drawn_bone(rig._bone_list.find(rig.bones[&"hips"])).orthonormalized() * x
			var feels := _thing(it)
			if place == &"shield_back":                   # its face: what of it is furthest from him
				var face := {}
				for p in feels:
					var q := x * p
					var c := Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))
					if not face.has(c) or q.z < (x * (face[c] as Vector3)).z:
						face[c] = p
				feels = PackedVector3Array(face.values())
			w[what + "_in_him"] = maxf(w.get(what + "_in_him", 0.0), _buried(skin, trunk * x, feels))
			var near := {}
			var ends := [Vector3.INF, -Vector3.INF]
			for p in _thing(it):
				if not hers.is_empty():
					w[what + "_in_her"] = maxf(w.get(what + "_in_her", 0.0), _in_her(hers, out_there * (trunk * (x * p))))
				var q := x * p
				if place == &"shield_back":
					if q.y < ends[0].y:
						ends[0] = q
					if q.y > ends[1].y:
						ends[1] = q
				if place == &"shield_back" and absf(q.x) < LANE and q.y > 0.0 and q.y < BLADES:
					var c := Vector2i(roundi(q.x / CELL), roundi(q.y / CELL))
					near[c] = minf(near.get(c, INF), -q.z)
			if place == &"shield_back":
				# (its foot's place against its head's: how wide the door stands; and how high its foot is over her)
				w.leans = maxf(w.get("leans", -INF), rad_to_deg(atan2(ends[1].z - ends[0].z, ends[1].y - ends[0].y)))
				w.head = maxf(w.get("head", -INF), ends[1].y)
				if not hers.is_empty():
					w.foot_up = maxf(w.get("foot_up", -INF), (out_there * (trunk * ends[0])).y - rig.croup_y)
				var by := {}                       # at each height where it comes nearest to him
				for c: Vector2i in near:
					if float(his.get(c, -1.0)) > 0.0:
						by[c.y] = minf(by.get(c.y, INF), near[c] - his[c])
				for y: int in by:
					if by[y] > float(w.get("off", -INF)):
						w.off = by[y]
						w.off_at = y * CELL
	if hers.is_empty() or not rig._sway.has(VoxelRig.CLOAK_LOW):
		return
	var low: Dictionary = rig._sway[VoxelRig.CLOAK_LOW]
	var hem := out_there * (rig._cloak_links[2] * (low.tip as Vector3))
	w.hem_over = maxf(w.get("hem_over", -INF), hem.y - rig.croup_y)
	for i in body.size():
		if _loose[i] == 1 and _on_cloak(i):
			w.hem_in = maxf(w.get("hem_in", 0.0), _in_her(hers, out_there * body[i]))


func _on_cloak(i: int) -> bool:
	return _cloak_bones().has(_on[i * 4])


func _cloak_bones() -> Dictionary:
	if _cloak.is_empty():
		for b: StringName in FigureOps.EXTRA:
			if String(b).begins_with("cloak"):
				_cloak[FigureOps.bone_index(b)] = true
	return _cloak


var _cloak := {}


## From the world into her trunk's own voxels, by its hind part and by its middle.
func _hers() -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	if _horse == null or _horse.rig == null or _horse.rig.motion == null:
		return out
	for b: String in ["hind", "body"]:
		var o := _horse.rig.on_bone(b, Vector3.ZERO)
		out.append(Transform3D(Basis(_horse.rig.on_bone(b, Vector3.RIGHT) - o, _horse.rig.on_bone(b, Vector3.UP) - o, _horse.rig.on_bone(b, Vector3.BACK) - o), o).affine_inverse())
	return out


func _in_her(hers: Array[Transform3D], p: Vector3) -> float:
	var q := hers[0] * p
	if q.z > -6.0:
		q = hers[1] * p
	for i in TRUNK.size() - 1:
		var a: Array = TRUNK[i]
		var b: Array = TRUNK[i + 1]
		if q.z >= a[0] and q.z < b[0]:
			var k := (q.z - float(a[0])) / (float(b[0]) - float(a[0]))
			var deep := minf(lerpf(a[2], b[2], k) - absf(q.x), lerpf(a[3], b[3], k) - absf(q.y - lerpf(a[1], b[1], k)))
			return maxf(deep, 0.0) * _horse.rig.voxel_m()
	return 0.0
