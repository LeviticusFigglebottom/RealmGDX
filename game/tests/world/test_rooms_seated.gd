extends SceneTree
## People on the seats of a room (docs/ROOMS.md): the smallest and the largest who come there, posed as ValleyResidents and
## SettlementCrowd pose them, on every recorded seat of the Flagon's hall, against the hall's own voxels.
##   SB1  nothing of the body is in the table, the wall or another piece; the thighs press no deeper into the bench than cloth gives
##   SB2  they sit on the bench and not over it, and no foot hangs more than a hand over the floor
##   SB3  planted: a body a hand lower than the hall's is told, and so is a bench drawn nearer to its table
##   godot --headless --path game --script res://tests/world/test_rooms_seated.gd

const Craft := preload("res://world/grammar/voxel_craft.gd")
const MID := Vector3(104, 0, 88)          # the hall's middle in its volume (belorgard_places.json counts from there)
const DEEP := 0.10                        # m of thigh and seat in the board: the boxes are the clothes' and not the flesh's
const TOUCH := 0.05                       # m anywhere else
const OVER := 0.06
const HANGS := 0.10

var _n := 0
var _fails := 0
var _vol: VoxelVolume
var _solid: PackedByteArray
var _floor := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(id: String, c: bool, what: String) -> void:
	print("  [%s] %s :: %s" % ["PASS" if c else "FAIL", id, what])
	_n += 1
	_fails += 0 if c else 1


func _run() -> void:
	var craft: RefCounted = Craft.new()
	var pf: Dictionary = craft.call("build_prop", "tavern_hall", 11, RoomsSwitch.FIRST_PASS)
	_vol = pf["vol"]
	_solid = RoomAudit.solid_of(craft.get("pal"))
	_floor = int(pf["gy"]) + 1
	var f := FileAccess.open(ProjectSettings.globalize_path("res://").path_join("../data/ai/belorgard_places.json"), FileAccess.READ)
	var seats: Array = JSON.parse_string(f.get_as_text())["zones"]["inn_tables"]["seats"]
	for who: Array in [["the smallest", _pick(-1.0)], ["the largest", _pick(1.0)]]:
		var rig := _sitter(who[1])
		for place: Array in [["the Flagon's hall", 0.0, seats], ["a town's bench", SettlementCrowd.BENCH_UP, [seats[0]]]]:      # ValleyResidents lift nobody
			var worst := {"in": 0.0, "at": "", "over": 0.0, "feet": 0.0, "whose": "", "foot": ""}
			for s: Dictionary in place[2]:
				_judge(rig, s, float(place[1]), 0.0, worst)
			_ok("SB1", float(worst["in"]) <= 0.0, "%s (%.2f m tall), %s, %d seats: %.0f mm too deep %s" % [who[0], rig.height, place[0], (place[2] as Array).size(), float(worst["in"]) * 1000.0, worst["at"]])
			_ok("SB2", float(worst["over"]) <= OVER and float(worst["feet"]) <= HANGS, "%s, %s: %.0f mm over the board %s, a foot %.0f mm over the floor %s" % [who[0], place[0], float(worst["over"]) * 1000.0, worst["whose"], float(worst["feet"]) * 1000.0, worst["foot"]])
		var low := {"in": 0.0, "at": "", "over": 0.0, "feet": 0.0, "whose": "", "foot": ""}
		_judge(rig, seats[0], -0.1, 0.0, low)
		var near := {"in": 0.0, "at": "", "over": 0.0, "feet": 0.0, "whose": "", "foot": ""}
		_judge(rig, seats[0], SettlementCrowd.BENCH_UP, 0.45, near)
		_ok("SB3", float(low["in"]) > 0.0 and float(near["in"]) > 0.0, "%s: planted, %.0f mm in the bench, %.0f mm in the table" % [who[0], float(low["in"]) * 1000.0, float(near["in"]) * 1000.0])
		_say(rig)
		rig.queue_free()
	print("ROOMS_SEATED_SUMMARY: passed=%d failed=%d total=%d" % [_n - _fails, _fails, _n])
	quit(1 if _fails > 0 else 0)


## The tallest and broadest (`way` 1) or the least (-1: a youth) of two hundred.
func _pick(way: float) -> Dictionary:
	var best := {}
	var most := -INF
	for k in 200:
		var p := {person_seed = 911 + k * 37, lineage_seed = 911 + k * 37, culture = &"hearthfolk", sex = &"m" if way > 0.0 else &"f", age_band = &"adult" if way > 0.0 else &"youth", role = &"innkeeper" if way > 0.0 else &"commoner", wealth = &"common"}
		var o := RigPhysique.own(NpcAssembler.look_for(p, {culture = &"hearthfolk"}))
		var v := way * (float(o.tall) * 2.0 + float(o.broad) + maxf(float(o.stout), 0.0) * 0.3)
		if v > most:
			most = v
			best = p
	return best


func _sitter(p: Dictionary) -> CrowdRig:
	var look := NpcAssembler.look_for(p, {culture = p.culture})
	var rig := CrowdRig.from_desc(NpcAssembler.build_rig_desc(look), null, null)
	root.add_child(rig)
	var anim := RigAnimator.new(ResourceLoader.load("res://rig/styles/default.tres") as RigStyle).fit(rig)
	anim.on_floor = true
	anim.ready = false
	anim.sit = &"sit"
	var pose := {}
	for i in 60:
		pose = anim.evaluate(1.0 / 60.0)
	rig.set_pose(NpcAssembler.apply_posture(pose, look, true, 7.0, rig.bearing_of(look)))
	return rig


## `nearer`: metres he is moved toward what he looks at.
func _judge(rig: CrowdRig, seat: Dictionary, up: float, nearer: float, worst: Dictionary) -> void:
	var yaw := deg_to_rad(float(seat["yaw_deg"]))
	var at := Vector3(float(seat["offset"][0]), 0, float(seat["offset"][1])) + Vector3(sin(yaw), 0, cos(yaw)) * nearer
	rig.global_position = at + Vector3.UP * up
	rig.rotation.y = yaw
	var least := INF
	var soles := INF
	for b: StringName in [&"head", &"torso", &"hips", &"upper_leg_l", &"upper_leg_r", &"lower_leg_l", &"lower_leg_r", &"foot_l", &"foot_r"]:
		if not rig.bones.has(b) or not (rig.desc.parts as Dictionary).has(b):
			continue
		var box := RigPhysique.hurt_box(b, rig.desc.parts[b]).grow(-0.01)
		var t: Transform3D = (rig.bones[b] as Node3D).global_transform
		var seat_part := b in [&"hips", &"upper_leg_l", &"upper_leg_r"]
		for i in 7:
			for j in 7:
				for k in 7:
					var p := t * (box.position + box.size * Vector3(i, j, k) / 6.0)
					if b == &"foot_l" or b == &"foot_r":
						soles = minf(soles, p.y)
					if seat_part:
						least = minf(least, p.y)
					var deep := _deep(p) - (DEEP if seat_part else TOUCH)
					if deep > float(worst["in"]):
						worst["in"] = deep
						worst["at"] = "%s, %s at %s" % [seat["id"], b, (p * 16.0 + MID).round()]
	var board := 0.4375
	if least - board > float(worst["over"]):
		worst["over"] = least - board
		worst["whose"] = String(seat["id"])
	if soles > float(worst["feet"]):
		worst["feet"] = soles
		worst["foot"] = String(seat["id"])


## How far a point is inside what is solid, by the nearest way out (metres).
func _deep(p: Vector3) -> float:
	var v := p * 16.0 + MID + Vector3(0, _floor, 0)
	if not _met(v):
		return 0.0
	for r in range(1, 12):
		for d: Vector3 in [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK, Vector3.DOWN]:
			if not _met(v + d * (r * 0.5)):
				return r * 0.5 / 16.0
	return 0.4


func _met(v: Vector3) -> bool:
	var q := Vector3i(v.floor())
	return q.y >= _floor and _solid[_vol.get_voxel(q.x, q.y, q.z)] == 1


## Where each part of the sitter is, metres over the floor: for whoever mends the pose.
func _say(rig: CrowdRig) -> void:
	for b: StringName in [&"head", &"torso", &"hips", &"upper_leg_l", &"lower_leg_l", &"foot_l"]:
		if rig.bones.has(b) and (rig.desc.parts as Dictionary).has(b):
			var t: Transform3D = (rig.bones[b] as Node3D).global_transform
			var box := t * RigPhysique.hurt_box(b, rig.desc.parts[b])
			print("      %s: joint %.2f, from %.2f to %.2f high, %.2f to %.2f before him" % [b, t.origin.y - rig.global_position.y, box.position.y - rig.global_position.y, box.end.y - rig.global_position.y,
				box.position.z - rig.global_position.z, box.end.z - rig.global_position.z])
