class_name SceneGear
extends RefCounted
## Items lane: the same person's things in the scenes that have no session of their own (the hamlet walk, the Sunken Vault,
## the inn): the journey's ledger when a journey led there (the valley leaves a copy as the player goes), else what the
## slot's character would own (StartGear), else a wayfarer's few things. Also the one way a body takes a loadout in hand.

static var _left := {}               # player_slot -> ItemLedger slot save dict, as the player left the valley


static func remember(slot: int, ledger_dict: Dictionary) -> void:
	if ledger_dict.is_empty():
		_left.erase(slot)
	else:
		_left[slot] = ledger_dict


static func forget_all() -> void:
	_left.clear()


## `led`: the scene's own ledger, when it has one for this slot (the inn).
static func for_slot(slot: int, led: ItemLedger = null) -> PlayerGear:
	if led != null and led.is_slot_active(slot) and not led.list_items(slot).is_empty():
		return PlayerGear.new(led, slot)
	var l := ItemLedger.new(CraftingData.new(), 1)
	if _left.get(slot) is Dictionary and bool(l.from_slot_save_dict(slot, _left[slot]).get("ok", false)):
		return PlayerGear.new(l, slot)
	l.join_player(slot, 1 + slot, "Wayfarer")
	var cr := HeroLook.creator_for_slot(slot)
	StartGear.grant_into(l, slot, StartGear.plan({"creator": cr if cr.get("derived") is Dictionary else {}}), {"seed": 1, "person": 1 + slot, "year": 100, "tick": 0, "place": ""})
	return PlayerGear.new(l, slot)


static func loadout(gear: PlayerGear) -> WeaponLoadoutController:
	var lo := WeaponLoadoutController.new(gear.slot)
	gear.sync_loadout(lo)
	return lo


## The body's family name for a loadout: the two-handed clips, the one-handed ones, or bare fists.
static func family_of(lo: WeaponLoadoutController) -> StringName:
	if int(lo.get_active_moveset().get("hands", 1)) >= 2:
		return &"heavy"
	return &"blade" if lo.is_armed() else &""


## Puts what `lo` has in hand into `hero`'s hands, and into his first-person view. Returns the weapon node (null = fists).
## `put_up`: his hands are free for a while, whatever the loadout says (as LivingValley.set_hands_stowed).
static func arm(hero: RigActor, pc: PlayerController, lo: WeaponLoadoutController, put_up := false) -> Node3D:
	var fam := &"" if put_up else family_of(lo)
	hero.family = fam
	if hero.fsm != null:
		hero.fsm.family = fam if fam != &"" else &"blade"
	if hero.anim != null:
		hero.anim.family = fam
		hero.anim.bow_draw_weight = 0.0
	hero.set_weapon_stance(StringName(String(lo.get_active_moveset().get("stance_id", ""))))
	var wpn := lo.build_active_weapon_node() if not put_up else null
	var sh := lo.build_active_shield_node() if not put_up else null
	if hero.rig == null:
		for n: Node in [wpn, sh]:
			if n != null:
				n.free()
		return null
	hero.rig.hold(&"weapon_r", wpn)
	hero.rig.hold(&"weapon_l", sh)
	hero.weapon = wpn
	if pc != null and pc.cameras:
		for n: Node in [wpn, sh]:
			if n != null:
				PlayerController._layer_all(n, PlayerController.FP_HIDE_LAYER)
		pc._weapon_seen = wpn
		if pc.vm != null and is_instance_valid(pc.vm):
			pc.vm.set_weapon(lo.build_active_weapon_node() if not put_up else null, fam)
			pc.vm.set_shield(lo.build_active_shield_node() if not put_up else null)
	return wpn
