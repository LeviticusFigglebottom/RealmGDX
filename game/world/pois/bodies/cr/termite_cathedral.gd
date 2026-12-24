extends RefCounted
## Termite cathedral: built by BeastPlaces (world/wild/beasts), handed to the contract by BeastBody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	BeastBody.draw("termite_cathedral", c, spec)


static func skin(spec: Dictionary, visuals: bool) -> Dictionary:
	return BeastBody.skin("termite_cathedral", spec, visuals)


static func parts(spec: Dictionary) -> Array:
	return BeastBody.parts("termite_cathedral", spec)


static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return BeastBody.node_part("termite_cathedral", spec)
