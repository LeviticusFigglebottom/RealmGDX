extends SceneTree
## Cloud U (W's find): what a siege leaves stands on the ground, not in it. Without a world, on level ground.
##   SR1  nothing of the ruins reaches more than a voxel and a half below it; planted, the sack stands to its belly in the earth
##   godot --headless --path game --script res://tests/war/test_siege_ruins_stand.gd


func _initialize() -> void:
	_run.call_deferred()


## The deepest any loose piece of the ruins reaches below the ground, and which.
func _deepest() -> Array:
	var at := Node3D.new()
	root.add_child(at)
	var ruins := ValleySiegeProps.ruins(at, Vector3.ZERO, Vector3.BACK, 1, true, func(_x: float, _z: float) -> float: return 0.0, func(_x: float, _z: float) -> bool: return true)
	var out: Array = [0.0, "", 0]
	for n: Node in ruins.get_children():
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null and AiVoxelModels.has_model(String(n.name)):
			var low := (n as MeshInstance3D).position.y + (n as MeshInstance3D).mesh.get_aabb().position.y
			out[2] += 1
			if low < float(out[0]):
				out[0] = low
				out[1] = String(n.name)
	at.queue_free()
	return out


func _run() -> void:
	var now := _deepest()
	ValleySiegeProps.planted_sunk = true
	var sunk := _deepest()
	ValleySiegeProps.planted_sunk = false
	var ok := int(now[2]) >= 3 and float(now[0]) >= -0.1 and float(sunk[0]) < -0.3
	print("%s SR1 what a siege leaves stands on the ground; planted, %s does not | %s, planted %s" % ["PASS" if ok else "FAIL", sunk[1], now, sunk])
	await process_frame
	quit(0 if ok else 1)
