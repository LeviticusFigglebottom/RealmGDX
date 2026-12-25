extends RefCounted
## Wolf den: built by BeastPlaces (world/wild/beasts), handed to the contract by BeastBody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	BeastBody.draw("wolf_den", c, spec)


static func skin(spec: Dictionary, visuals: bool) -> Dictionary:
	return BeastBody.skin("wolf_den", spec, visuals)


static func parts(spec: Dictionary) -> Array:
	return BeastBody.parts("wolf_den", spec)


static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return BeastBody.node_part("wolf_den", spec)
