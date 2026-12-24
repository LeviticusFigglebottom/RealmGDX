class_name PaperDoll
extends HeroPreview
## Items lane: the hero himself on the inventory page: the same body, in what he really wears, with what he really holds.
## Clothes change on the standing figure (WornLook), so putting on a coat is seen at once and nothing is built twice.

const ROOM_M := 0.5
var gear: PlayerGear
var _kit := {}
var _todo := false
var _held := ""


func show_gear(g: PlayerGear) -> void:
	gear = g
	_kit = WornLook.kit_of(g)
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	if _rigs.is_empty() or not is_instance_valid(_rigs[0]):
		_rebuild()
	else:
		_todo = true
	_hold()


func _rebuild() -> void:
	if gear == null or DisplayServer.get_name() == "headless":
		return
	_clear()
	var rd := HeroLook.rig_desc_for({}, gear.slot)
	rd["worn_kit"] = _kit
	_add_rig(rd)
	_held = ""
	_hold()
	_cam_to = _framing_transform()
	_cam.transform = _cam_to


func _hold() -> void:
	if _rigs.is_empty():
		return
	var lo := SceneGear.loadout(gear)
	var st := lo.get_active_loadout()
	var sig := "%s|%s|%s" % [st.get("item_id", 0), st.get("material_tier", ""), str(lo.off_hand)]
	if sig == _held:
		return
	_held = sig
	var r := _rigs[0]
	r.hold(&"weapon_r", lo.build_active_weapon_node())
	r.hold(&"weapon_l", lo.build_active_shield_node())
	_anims[0].family = SceneGear.family_of(lo)
	_anims[0].ready = false            # he stands as he does in the world: at ease, his arms put away on belt and back
	_anims[0].ready_w = 0.0
	var arm := r.held(&"weapon_r")
	var away := (r.held(&"weapon_l") != null) if arm == null else (arm.has_meta(&"gear_voxel") and not RigActor.carried_in_hand(arm))
	r.stowed = away
	_anims[0].stowed = away


## A board on the back and a long weapon stand out past his shoulders: a step further off than the creator's bare hero.
func _framing_transform() -> Transform3D:
	var at := super()
	if framing == &"body":
		at.origin += at.basis.z * ROOM_M
	return at


func _process(dt: float) -> void:
	super(dt)
	if _todo and not _rigs.is_empty() and WornLook.dress(_rigs[0], _kit):
		_todo = false
