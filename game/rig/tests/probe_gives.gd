extends "res://rig/tests/test_board_air.gd"
## Is it the board's giving (MOTION) that opens the air at its top? Standing, kite, cloak, with and without a bow; board_gives as it is and 0.


func _go() -> void:
	ROWS = {"kite +cloak": {shield = "kite_shield", worn = ["cloak"]}, "kite +bow +cloak": {shield = "kite_shield", worn = ["cloak"], back = "recurve_bow"}}
	_only = PackedStringArray(ROWS.keys())
	_states = PackedStringArray(["stand"])
	for way: int in [0, 1]:
		if way == 1:
			VoxelRig.board_gives = 0.0
		_way = way
		await _run()
		_tell_air()
	quit(1)


func _row(_place: String, _w: Array) -> void:
	pass


func _told(what: String) -> void:
	print("  [FAIL] " + what)
