class_name TownTargets
extends Node
## The people of the town before a shot of the player's (cloud SK, 30 December). A townsman is a cheap figure without a collider
## (ValleyResidents.Agent): an arrow, a thrown axe and a bolt of flame went through him. This node stands in the missiles' own
## group (RangedArrowProjectile.TARGET_GROUP) and answers for them; what a hit means is TownFighters' to say (shot_meets).

var fighters: TownFighters = null


func _init(tf: TownFighters = null) -> void:
	fighters = tf
	name = "TownTargets"


func _ready() -> void:
	add_to_group(RangedArrowProjectile.TARGET_GROUP)


## RangedArrowProjectile.step_ballistic and the crosshair (`proj` null then): the first of the town between two points, or {}.
func projectile_sweep(from: Vector3, to: Vector3, proj: Object) -> Dictionary:
	return fighters.swept(from, to, proj) if fighters != null else {}
