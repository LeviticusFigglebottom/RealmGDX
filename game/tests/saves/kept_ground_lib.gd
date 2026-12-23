extends RefCounted
## What of a journey stands on Belorgard's ground, said the same way by the build that made a save and by the build that opens it
## (test_kept_ground.gd; the save's maker is tools/save_audit/released/gen_kept_ground_fixture.gd, run in the published tree).

## A field to the last cell, and the ground one walks on.
static func ground(lv: LivingValley) -> Dictionary:
	var f := lv.world.landscape.voxel_field
	var flags := HashingContext.new()
	flags.start(HashingContext.HASH_MD5)
	for t: PackedByteArray in f.tiles_r:
		flags.update(t)
	var walked := HashingContext.new()
	walked.start(HashingContext.HASH_MD5)
	walked.update(f.collision_heights().to_byte_array())
	return {"cells": f.digest(), "flags": flags.finish().hex_encode(), "walked": walked.finish().hex_encode()}


static func _v(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]


## Name -> place: the houses, the landmarks, and what the finders of clear ground stood there.
static func places(lv: LivingValley) -> Dictionary:
	var out := {}
	var ls := lv.world.landscape
	for r: Dictionary in ls.building_records:
		out["house " + String(r["name"])] = _v(r["pos"])
	for k: String in ls.landmarks:
		out["landmark " + k] = _v(ls.landmarks[k])
	for n: Node in lv.find_children("*", "", true, false):
		if n is ValleyGroundedProps:
			for id: String in (n as ValleyGroundedProps).placed:
				out["thing " + id] = _v(((n as ValleyGroundedProps).placed[id] as Dictionary)["pos"])
	out["stable"] = _v(ValleyMounts.of(lv).stable["pos"])
	return out


## Who and what the save holds a place for.
static func movables(lv: LivingValley) -> Dictionary:
	var things := {}
	for h: Dictionary in lv.valley_gear.gear.heaps():
		var names: Array = []
		for i: ItemModel in h["items"]:
			names.append(i.item_id)
		names.sort()
		things[",".join(names)] = _v(ValleyGear._heap_at(h))
	return {"hero": _v(lv.player_actor.global_position), "horse": _v(ValleyMounts.of(lv).body(lv.local_slot).global_position), "things": things,
		"on_floor": lv.player_actor.is_on_floor()}
