extends RefCounted
## What the hero carries into the hamlet: the character's own loadout (as in the valley and the Sunken Vault), the active
## slot in their hands and in the first-person view. The hamlet's HUD shows the sockets from the same loadout.


static func arm(hero: RigActor, pc: PlayerController, slot: int) -> WeaponLoadoutController:
	var lo := WeaponLoadoutController.new(slot)
	var cr := HeroLook.creator_for_slot(slot)
	if cr.get("appearance") is Dictionary:
		CreatorJourney.apply_loadout(lo, cr)
	var mv := lo.get_active_moveset()
	var fam: StringName = &"heavy" if int(mv.get("hands", 1)) >= 2 else &"blade"
	hero.family = fam
	if hero.fsm != null:
		hero.fsm.family = fam
	if hero.anim != null:
		hero.anim.family = fam
	hero.set_weapon_stance(StringName(String(mv.get("stance_id", "blade_1h"))))
	var wpn := lo.build_active_weapon_node()
	var sh := lo.build_active_shield_node()
	if hero.rig == null:
		for n: Node in [wpn, sh]:
			if n != null:
				n.free()
		return lo
	hero.rig.hold(&"weapon_r", wpn)
	hero.rig.hold(&"weapon_l", sh)
	hero.weapon = wpn
	if pc == null or not pc.cameras:
		return lo
	for n: Node in [wpn, sh]:
		if n != null:
			PlayerController._layer_all(n, PlayerController.FP_HIDE_LAYER)
	pc._weapon_seen = wpn
	if pc.vm != null and is_instance_valid(pc.vm):
		pc.vm.set_weapon(lo.build_active_weapon_node(), fam)
		pc.vm.set_shield(lo.build_active_shield_node())
	return lo
