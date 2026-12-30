extends RefCounted
## Termite cathedral: built by BeastPlaces (world/wild/beasts), handed to the contract by BeastBody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	BeastBody.draw(String(spec["kind"]), c, spec)


static func skin(spec: Dictionary, visuals: bool) -> Dictionary:
	return BeastBody.skin(String(spec["kind"]), spec, visuals)


static func parts(spec: Dictionary) -> Array:
	return BeastBody.parts(String(spec["kind"]), spec)


static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return BeastBody.node_part(String(spec["kind"]), spec)
