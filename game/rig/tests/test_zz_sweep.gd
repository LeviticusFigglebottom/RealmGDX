extends "res://rig/tests/test_cloak_statures.gd"
func _run() -> void:
	FigureModel.enabled = true
	VoxelRig.by_hand = true
	var c := await _person(["cloak"])
	var g := await _one(FOLK["grown"])
	var k := await _one(FOLK["girl2"])
	var o := await _one(FOLK["old"])
	var base := VoxelRig.LEGS_DEEP.duplicate()
	for set: Array in [[0.0, 0.2, 0.55, 0.45], [0.2, 0.2, 0.55, 0.45], [0.2, 0.3, 0.55, 0.45], [0.2, 0.4, 0.55, 0.45], [0.2, 0.3, 0.7, 0.35], [0.2, 0.4, 0.7, 0.35], [0.2, 0.5, 0.7, 0.35], [0.3, 0.4, 0.7, 0.3]]:
		for q: String in base:
			VoxelRig.LEGS_DEEP[q] = base[q] + set[0]
		VoxelRig.CLOAK_BACK_IN.y = set[1]
		VoxelRig.CLOAK_MEETS = set[2]
		VoxelRig.CLOAK_DAMPS = set[3]
		print("  [FAIL] SET %s" % [set])
		for pace: String in PACES:
			var r := _go(c, PACES[pace], 0.0)
			var far := _go(c, PACES[pace], 12.0)
			var ok := _settles(r)
			print("  [FAIL] %s slant %.2f curve %.2f swing %.0f | frame %.0f turns %d short %.2f far %.0f | %s %s | %s" % [pace, r.slant, r.curve, (r.hi - r.lo) * 1e3, r.most * 1e3, r.turns, r.short * 1e3, far.short * 1e3, ok, r.stops, r.by])
		for a: RigActor in [g, k, o]:
			_through.clear()
			_said.clear()
			var h := _hangs(a)
			print("  [FAIL] %s through %s bends %s %s" % [h[1].snappedf(0.001), _through, _bends(a)["walking"], _said[1] if set[0] == 0.0 else ""])
	quit(1)
