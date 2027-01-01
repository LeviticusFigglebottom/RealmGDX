extends "res://rig/tests/test_board_air.gd"
## The scabbard beside a tall board, at several angles: how deep it stands in the board, and how deep sword and hilt are in him (a point is in
## him when the skin is round it on all sides: crossings counted by their facing, two of three ways agreeing). FAIL lines, no verdict.
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/probe_scabbard.gd


func _go() -> void:
	ROWS = {}
	for sh: String in ["kite_shield", "heater_shield"]:
		for worn: Array in [[], ["cloak"]]:
			ROWS["%s%s" % [sh, " +cloak" if not worn.is_empty() else ""]] = {shield = sh, worn = worn}
	_states = PackedStringArray(["stand", "walk", "run", "sit", "halt", "gallop", "swim"])
	for deg: int in [0, 10, 20, 30]:
		ArmsWorn.by_board = deg_to_rad(deg)
		_way = deg
		_only = PackedStringArray(ROWS.keys())
		await _run()
		_tell_air()
	quit(1)


func _tell_air() -> void:
	for place: String in _air:
		var w: Array = _air[place]
		if place == "shield_back":
			print("  [FAIL] SCAB %d deg, %s :: in the board %.1f cm" % [_way, _who, w[5] * 100.0])
	_air.clear()


var _in := {}


func _look(rig: VoxelRig, worst: Dictionary, f: int) -> void:
	super(rig, worst, f)
	if f < 30 or f % 6 != 0:
		return
	var skin := {}
	for p in _drawn_body(rig):
		skin[Vector3i((p / CELL).round())] = true
	var hips := rig.drawn_bone(rig._bone_list.find(rig.bones[&"hips"])).orthonormalized()
	for place: StringName in [&"arms_hip", &"stow_hip"]:
		var at := rig.sockets.get(place) as Node3D
		if at == null:
			continue
		for it: Node3D in at.get_children():
			if it.is_queued_for_deletion():
				continue
			var x := hips * at.transform * it.transform
			for p in _thing(it):
				var c := Vector3i(((x * p) / CELL).round())
				var near := 99
				for d: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]:
					var hit := 99
					for k in 12:
						if skin.has(c + d * k):
							hit = k
							break
					near = mini(near, hit) if hit < 99 else -1
					if near < 0:
						break
				if near > int(_in.get(place, 0)) and near < 99:
					_in[place] = near


func _enter(a: RigActor, st: String) -> void:
	_tell_in()
	super(a, st)


func _tell_in() -> void:
	if _who != "":
		print("  [FAIL] SCAB %d deg, %s :: in his body: scabbard %d cm, sword %d cm" % [_way, _who, 2 * int(_in.get(&"arms_hip", 0)), 2 * int(_in.get(&"stow_hip", 0))])
	_in.clear()
