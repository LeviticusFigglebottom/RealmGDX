extends "res://world/nature/tests/test_falls_footing.gd"
## A tool, never merged: wedges a stone where a man is held, looks again, up to five times, and prints the list.

const RockBody := preload("res://world/nature/rock_body.gd")


func _run() -> void:
	body.radius = RigActor.RADIUS
	body.height = RigActor.HEIGHT
	var dir := OS.get_user_data_dir().path_join("falls_solve")
	DirAccess.make_dir_recursive_absolute(dir)
	var lv: LivingValley = await Lib.open(self, dir, {"seed": 1})
	world = Node3D.new()
	lv.add_child(world)
	space = root.world_3d.direct_space_state
	var all: Array[Vector4] = FallsRock.NOTCHES.duplicate()
	for turn in 6:
		_survey()
		var held := await _held(_stuck())
		print("FAIL-NOTE round %d at %d ms: %d held %s" % [turn, Time.get_ticks_msec(), held.size(), held])
		var from := all.size()
		for p in held:
			var near := false
			for k in range(from, all.size()):
				near = near or Vector3(all[k].x, all[k].y, all[k].z).distance_to(p) < 0.6
			if not near:
				all.append(Vector4(p.x, snappedf(p.y, 0.01), p.z, 0.65 + 0.1 * float(turn)))
		print("FAIL-LIST ", all)
		if held.is_empty():
			break
		var buf := RockBody.Buf.new()
		var shapes: Array = []
		for k in range(from, all.size()):
			FallsRock.wedge(buf, shapes, k, all)
		var b := FallsRock.body_of({"faces": [], "shapes": shapes})
		b.name = "FallsRockBody"
		lv.add_child(b)
		for _i in 3:
			await physics_frame
	await Lib.close(self, lv)
	print("FAIL (a tool: red so that its lines are shown)")
	quit(1)
