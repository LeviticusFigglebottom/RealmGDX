extends RefCounted
## Bone pit: built by BeastPlaces (world/wild/beasts), handed to the contract by BeastBody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	BeastBody.draw("bone_pit", c, spec)


static func skin(spec: Dictionary, visuals: bool) -> Dictionary:
	return BeastBody.skin("bone_pit", spec, visuals)


static func parts(spec: Dictionary) -> Array:
	return BeastBody.parts("bone_pit", spec)


static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return BeastBody.node_part("bone_pit", spec)
