class_name CampGround
extends Node
## The ground a camp is pitched on: every tree and shrub that would stand in a tent, a run of stakes or an engine makes way while the
## camp stands (TreeStock, lent) and stands there again when it is struck. Child of the camp's root, so it goes with it.
## Not saved: a camp is pitched anew from the Chronicle after a load, and the plants of the new ground make way again.
## MULTIPLAYER_READY: no player. Draws: none.

const TreeStock := preload("res://world/nature/tree_stock.gd")
const NODE_NAME := "CampGround"
const SEEK_M := 6.0                   # a plant whose foot lies further from a piece's middle cannot reach into it
const CLEAR_M := 0.35                 # so much air between a piece and what grows beside it

var world: Object = null
var lent: PackedStringArray = []
var _ground := 0                      # the instance of the overworld the plants were lent by


static func under(camp: Node3D, p_world: Object) -> CampGround:
	var zzt := Time.get_ticks_usec()
	if p_world == null or not is_instance_valid(p_world) or p_world.get(&"overworld") == null:
		return null
	zzt = LoadTrace.zz(zzt, "camp_ground.gd under:21")
	var g := CampGround.new()
	zzt = LoadTrace.zz(zzt, "camp_ground.gd under:22")
	g.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "camp_ground.gd under:23")
	g.world = p_world
	zzt = LoadTrace.zz(zzt, "camp_ground.gd under:24")
	camp.add_child(g)
	zzt = LoadTrace.zz(zzt, "camp_ground.gd under:25")
	g.borrow()
	zzt = LoadTrace.zz(zzt, "camp_ground.gd under:26")
	return g


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	give_back()


func _physics_process(_dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	if _overworld_id() != _ground:       # a load has laid the ground and its plants anew
		borrow()


func _overworld_id() -> int:
	var zzt := Time.get_ticks_usec()
	var ow: Variant = world.get(&"overworld") if is_instance_valid(world) else null
	zzt = LoadTrace.zz(zzt, "camp_ground.gd _overworld_id:40")
	return (ow as Object).get_instance_id() if is_instance_valid(ow) else 0


func borrow() -> void:
	var zzt := Time.get_ticks_usec()
	_ground = _overworld_id()
	zzt = LoadTrace.zz(zzt, "camp_ground.gd borrow:45")
	lent.clear()
	zzt = LoadTrace.zz(zzt, "camp_ground.gd borrow:46")
	if _ground == 0:
		return
	zzt = LoadTrace.zz(zzt, "camp_ground.gd borrow:48")
	for piece: Node in get_parent().find_children("*", "MeshInstance3D", true, false):
		if not piece.has_meta(&"foot"):
			continue
		var at: Transform3D = (piece as Node3D).global_transform
		var foot: Rect2 = piece.get_meta(&"foot")
		var mid := at * Vector3(foot.get_center().x, 0.0, foot.get_center().y)
		for t: Dictionary in TreeStock.near(world, mid, SEEK_M) + TreeStock.near_shrubs(world, mid, SEEK_M) + TreeStock.near_lent(world, mid, SEEK_M):
			var p := at.affine_inverse() * (t["pos"] as Vector3)
			var near := Vector2(clampf(p.x, foot.position.x, foot.end.x), clampf(p.z, foot.position.y, foot.end.y))
			if near.distance_to(Vector2(p.x, p.z)) < float(t["radius_m"]) + CLEAR_M and not lent.has(String(t["id"])) and TreeStock.take(world, String(t["id"]), true):
				lent.append(String(t["id"]))


func give_back() -> void:
	var zzt := Time.get_ticks_usec()
	if _ground != 0 and _overworld_id() == _ground:
		for id in lent:
			TreeStock.give_back(world, id, true)
	zzt = LoadTrace.zz(zzt, "camp_ground.gd give_back:65")
	lent.clear()
	zzt = LoadTrace.zz(zzt, "camp_ground.gd give_back:66")
	_ground = 0
