extends RefCounted
## Fossil bed: built by BeastPlaces (world/wild/beasts), handed to the contract by BeastBody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	BeastBody.draw("fossil_bed", c, spec)


static func skin(spec: Dictionary, visuals: bool) -> Dictionary:
	return BeastBody.skin("fossil_bed", spec, visuals)


static func parts(spec: Dictionary) -> Array:
	return BeastBody.parts("fossil_bed", spec)


static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return BeastBody.node_part("fossil_bed", spec)
