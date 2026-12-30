extends RefCounted
## Mammoth graveyard: built by BeastPlaces (world/wild/beasts), handed to the contract by BeastBody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	BeastBody.draw("mammoth_graveyard", c, spec)


static func skin(spec: Dictionary, visuals: bool) -> Dictionary:
	return BeastBody.skin("mammoth_graveyard", spec, visuals)


static func parts(spec: Dictionary) -> Array:
	return BeastBody.parts("mammoth_graveyard", spec)


static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return BeastBody.node_part("mammoth_graveyard", spec)
