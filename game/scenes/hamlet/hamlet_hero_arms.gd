extends RefCounted
## What the hero carries into the hamlet: his own things (SceneGear: the journey's, or his character's), in his hands, on
## his body and in the first-person view. The hamlet's HUD shows the quick bar from the same gear.


static func arm(hero: RigActor, pc: PlayerController, slot: int) -> WeaponLoadoutController:
	var gear := SceneGear.for_slot(slot)
	var lo := SceneGear.loadout(gear)
	SceneGear.arm(hero, pc, lo)
	return lo
