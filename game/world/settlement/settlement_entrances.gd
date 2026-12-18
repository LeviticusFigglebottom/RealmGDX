class_name SettlementEntrances
extends Node
## The dungeon entrances of the region's plan lead into a dungeon (docs/slice/b1/SETTLEMENTS.md section 14). The
## interact key at an entrance's mouth (RegionDesign.entrances, SettlementPlanner.plan_entrances) goes through the
## same door as Belorgard's portal (LivingValley.action_toggle_dungeon), and the way out sets the player down at the
## mouth they came in by, a step out toward the trail, instead of at Belorgard's portal.
##   SettlementEntrances.interact(valley, pos) -> bool     one line in action_context_interact
##   SettlementEntrances.way_back(valley, fallback) -> Vector3   one call in action_toggle_dungeon's way out
## Region off (no entrances) both return at once and nothing is made. One node per local slot under the valley; the
## mouth to go back to is kept per slot, for this visit only (a load inside the barrow comes out at the portal).

const NODE_NAME := "SettlementEntrances"
const REACH_M := 3.5
const RISE_M := 4.0
const STEP_OUT_M := 1.5

var host: Node = null
var back: Dictionary = {}     # slot -> {id, pos: Vector3}
var last: Dictionary = {}     # the last entrance gone through (tests, captures)


static func entrances_of(valley: Node) -> Array:
	if valley == null or not is_instance_valid(valley):
		return []
	var w: Variant = valley.get(&"world")
	if not (w is Object) or not is_instance_valid(w):
		return []
	var r: Variant = (w as Object).get(&"region")
	if not (r is Object) or not is_instance_valid(r):
		return []
	var d: Variant = (r as Object).get(&"design")
	return (d as RegionDesign).entrances if d is RegionDesign else []


## The entrance whose mouth `pos` stands at ({} when none is in reach).
static func nearest(entrances: Array, pos: Vector3, reach := REACH_M) -> Dictionary:
	var best: Dictionary = {}
	var bd := reach
	for e: Dictionary in entrances:
		var m: Vector2 = e["mouth"]
		var d := Vector2(pos.x, pos.z).distance_to(m)
		if d <= bd and absf(pos.y - float(e["y"])) <= RISE_M:
			bd = d
			best = e
	return best


## Where the way out of the dungeon sets a player down: a step out of the mouth, away from the arch.
static func exit_point(e: Dictionary, world: Object = null) -> Vector3:
	var m: Vector2 = e["mouth"]
	var c: Vector2 = e["pos"]
	var out := m + (m - c).normalized() * STEP_OUT_M
	var y := float(e["y"])
	if world != null and world.has_method(&"ground_y_at"):
		y = float(world.call(&"ground_y_at", out.x, out.y))
	return Vector3(out.x, y + 0.3, out.y)


## The interact key's hook (outside a dungeon): at an entrance's mouth, go in. Anywhere else, a mouth kept from an
## earlier visit is forgotten (a door gone through since, such as Belorgard's portal, comes out where it went in).
static func interact(valley: Node, pos: Vector3) -> bool:
	var ents := entrances_of(valley)
	if ents.is_empty():
		return false
	var e := nearest(ents, pos)
	if e.is_empty():
		var n := valley.get_node_or_null(NODE_NAME)
		if n is SettlementEntrances:
			(n as SettlementEntrances).back.erase(_slot(valley))
		return false
	return of(valley).enter(e)


## The way out: the mouth `slot` went in by, else `fallback` (Belorgard's portal).
static func way_back(valley: Node, fallback: Vector3) -> Vector3:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances):
		return fallback
	var b: Dictionary = (n as SettlementEntrances).back
	var s := _slot(valley)
	if not b.has(s):
		return fallback
	var p: Vector3 = (b[s] as Dictionary)["pos"]
	b.erase(s)
	return p


static func of(valley: Node) -> SettlementEntrances:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is SettlementEntrances:
		return n as SettlementEntrances
	var se := SettlementEntrances.new()
	se.name = NODE_NAME
	se.host = valley
	valley.add_child(se)
	return se


static func _slot(valley: Node) -> int:
	return int(valley.get(&"local_slot"))


func enter(e: Dictionary) -> bool:
	if host == null or not host.has_method(&"action_toggle_dungeon"):
		return false
	var w: Variant = host.get(&"world")
	back[_slot(host)] = {"id": String(e["id"]), "pos": exit_point(e, w as Object if w is Object else null)}
	last = {"id": String(e["id"]), "plan_site": String(e["plan_site"]), "poi": String(e.get("poi", ""))}
	host.call(&"action_toggle_dungeon")
	return true
