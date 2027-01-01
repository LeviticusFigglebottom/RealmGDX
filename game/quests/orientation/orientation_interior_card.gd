class_name OrientationInteriorCard
extends Node
## Where the first line stands, for an interior (the Sunken Flagon's inn scene, entered by its door) whose valley was written
## away: read once from the realm-travel snapshot the launcher keeps (`active_journey.valley_snapshot`), for its compass
## (InnCompass). Nothing is drawn: the guided day's corner card is gone (31 December). Read-only. Per local slot; no singletons.

const NODE_NAME := "OrientationInteriorCard"
const LineT := preload("res://quests/orientation/orientation_line.gd")

var _step := ""
var _read := false


static func step(interior: Node) -> String:
	var n := interior.get_node_or_null(NODE_NAME) as OrientationInteriorCard
	if n == null:
		n = OrientationInteriorCard.new()
		n.name = NODE_NAME
		interior.add_child(n)
	if not n._read:
		n._read = true
		n._step = _step_of(interior)
	return n._step


## A prewarmed or parked inn is walked into again (InnEvening.reenter_interior): it is read anew.
static func reset(interior: Node) -> void:
	var n := interior.get_node_or_null(NODE_NAME) as OrientationInteriorCard
	if n != null:
		n._read = false


static func _step_of(interior: Node) -> String:
	var launcher := FlagonDoor.launcher_of(interior)
	if launcher == null:
		return ""
	var slot := int(interior.get(&"local_slot")) if interior.get(&"local_slot") != null else 0
	var aj: Variant = launcher.get(&"active_journey")
	var snap: Dictionary = (aj as Dictionary).get("valley_snapshot", {}) if aj is Dictionary and (aj as Dictionary).get("valley_snapshot") is Dictionary else {}
	var l := LineT.new()
	return l.current_step_id(slot) if bool(l.from_dict(slot, LineT.read_slot_from_save(String(snap.get("path", "")), slot)).get("ok", false)) else ""
