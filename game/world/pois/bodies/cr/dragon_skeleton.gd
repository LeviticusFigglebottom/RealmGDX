extends RefCounted
## Dragon skeleton: built by BeastPlaces (world/wild/beasts), handed to the contract by BeastBody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	BeastBody.draw("dragon_skeleton", c, spec)


static func skin(spec: Dictionary, visuals: bool) -> Dictionary:
	return BeastBody.skin("dragon_skeleton", spec, visuals)


static func parts(spec: Dictionary) -> Array:
	return BeastBody.parts("dragon_skeleton", spec)


static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return BeastBody.node_part("dragon_skeleton", spec)
