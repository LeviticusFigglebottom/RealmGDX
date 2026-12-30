extends RefCounted
## Monster lair: built by BeastPlaces (world/wild/beasts), handed to the contract by BeastBody.


static func draw(c: PoiCanvas, spec: Dictionary) -> void:
	BeastBody.draw("monster_lair", c, spec)


static func skin(spec: Dictionary, visuals: bool) -> Dictionary:
	return BeastBody.skin("monster_lair", spec, visuals)


static func parts(spec: Dictionary) -> Array:
	return BeastBody.parts("monster_lair", spec)


static func node_part(_id: String, spec: Dictionary) -> Node3D:
	return BeastBody.node_part("monster_lair", spec)
