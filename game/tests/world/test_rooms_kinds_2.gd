extends SceneTree
## Every kind of interior, part 2 of 4: ways, door, headroom, seats, clips and the rest (tools/rooms/audit_rooms.gd, gate()).
## Red as long as a room breaks a rule; the rows say which. Voxels only.


func _initialize() -> void:
	quit(1 if preload("res://tools/rooms/audit_rooms.gd").gate(1, 4) > 0 else 0)
