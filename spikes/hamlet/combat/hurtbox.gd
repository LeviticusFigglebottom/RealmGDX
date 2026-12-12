class_name Hurtbox
extends Area3D
## A body zone that weapons can hit, riding on a rig bone. zone: &"head" | &"torso" | &"arm" | &"leg";
## the damage multiplier comes from data/combat/hit_zones.json (GAME_PLAN §4.6; MULT = the spike's fallback).

const MULT := {&"head": 1.5, &"torso": 1.0, &"arm": 0.7, &"leg": 0.75}

var zone := &"torso"
var actor: Node      # the RigActor this belongs to
var center_local := Vector3.ZERO
var half := Vector3.ZERO     # half extents of the box (bone space)


static func make(owner_actor: Node, z: StringName, box: AABB) -> Hurtbox:
	var h := Hurtbox.new()
	h.name = "Hurt_" + String(z)
	h.zone = z
	h.actor = owner_actor
	h.collision_layer = HitSweeper.HURT_LAYER
	h.collision_mask = 0
	h.monitoring = false
	h.monitorable = true
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = box.size
	cs.shape = b
	cs.position = box.get_center()
	h.center_local = box.get_center()
	h.half = box.size * 0.5
	h.add_child(cs)
	return h


func multiplier() -> float:
	return CombatData.zone_mult(zone)


func centre() -> Vector3:
	return global_transform * center_local


## Signed distance from a world point to the box (negative inside).
func signed_distance(p: Vector3) -> float:
	var l := global_transform.affine_inverse() * p - center_local
	var q := l.abs() - half
	return Vector3(maxf(q.x, 0.0), maxf(q.y, 0.0), maxf(q.z, 0.0)).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)
