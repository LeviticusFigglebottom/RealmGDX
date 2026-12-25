extends SceneTree
## Run: godot --headless --fixed-fps 60 --path game --script res://rig/tests/test_fig_hash.gd
## A probe, not to be joined: every corner, bone, weight and colour of 60 people's near and far meshes as one number, to lay two
## commits side by side. It ends red so that its lines are shown.
func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	FigureModel.enabled = true
	var roles: Array[StringName] = [&"commoner", &"ruler", &"smith", &"priest", &"guard", &"healer", &"merchant", &"hunter", &"farmer", &"bard"]
	var cults: Array[StringName] = [&"hearthfolk", &"fjordfolk", &"wellfolk"]
	var plain := PackedInt64Array()
	var cloaked := PackedInt64Array()
	var shapes := PackedInt64Array()
	for i in 60:
		var c := cults[i % 3]
		var rd := NpcAssembler.build_rig_desc(NpcAssembler.look_for({role = roles[i % 10], sex = &"f" if i % 2 == 0 else &"m", culture = c, person_seed = 77 + i * 13}, {culture = c}))
		var m := FigureModel.make(rd, true)
		if m == null or not m.ok:
			print("  [FAIL] HASH nobody at %d" % i)
			continue
		var h := 17
		var sh := 17
		var all: Array = []
		for set_of: Dictionary in [m.full, m.base]:
			for k: Variant in set_of:
				if set_of[k] is ArrayMesh:
					all.append(set_of[k])
		for mesh: ArrayMesh in all:
			for s in mesh.get_surface_count():
				var ar := mesh.surface_get_arrays(s)
				for q in ar.size():
					h = hash([h, ar[q]])
				sh = hash([sh, ar[Mesh.ARRAY_VERTEX], ar[Mesh.ARRAY_NORMAL], ar[Mesh.ARRAY_COLOR], ar[Mesh.ARRAY_INDEX]])
		if all.is_empty():
			print("  [FAIL] HASH no mesh at %d" % i)
		if m.sculpt.ops.hangs.has(&"cloak_low"):
			cloaked.append(h)
			shapes.append(sh)
		else:
			plain.append(h)
	print("  [FAIL] HASH %d without a cloak: %d; %d with: %d, their shapes and colours alone %d" % [plain.size(), hash(plain), cloaked.size(), hash(cloaked), hash(shapes)])
	quit(1)
