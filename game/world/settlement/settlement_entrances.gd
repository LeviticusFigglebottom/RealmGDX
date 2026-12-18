class_name SettlementEntrances
extends Node
## The dungeon entrances of the region's plan lead into a dungeon (docs/slice/b1/SETTLEMENTS.md section 14,
## docs/slice/b1/ENTRANCES.md). The interact key at an entrance's mouth (RegionDesign.entrances, RegionSites.plan_mouths:
## one per dungeon site) goes through the same door as Belorgard's portal (LivingValley.action_toggle_dungeon), into
## that site's own dungeon slot (ValleyWorld.ensure_dungeon / dungeon_entry), and the way out sets the player down at
## the mouth they came in by, a step out of it, facing out, and names that place.
##   SettlementEntrances.interact(valley, pos) -> bool     one line in action_context_interact
##   SettlementEntrances.way_in(valley, fallback) -> Vector3   the way in: the mouth's dungeon slot's entry
##   SettlementEntrances.leave(valley) -> Dictionary       the way out: {pos, yaw, place} of the mouth gone in by, or {}
##   SettlementEntrances.way_back(valley, fallback) -> Vector3   leave's pos, else `fallback`
## Region off (no entrances) all return at once and nothing is made. One node per local slot under the valley; the
## mouth to go back to is kept per player slot, and saved with that player's record (`to_save` / `from_save`), so a
## load inside a dungeon still comes out at its mouth.

const NODE_NAME := "SettlementEntrances"
const REACH_M := 3.5
const RISE_M := 4.0
const STEP_OUT_M := 0.75          # the way out stands this far past the mouth (within 1 m of it: ENTRANCES.md)

var host: Node = null
var back: Dictionary = {}     # player slot -> {id, pos: Vector3, yaw, place, slot (the dungeon's)}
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
	var gone := leave(valley)
	return gone["pos"] if gone.has("pos") else fallback


## The way out, all of it: {id, pos (a step out of the mouth gone in by), yaw (facing out), place (its name), slot}
## of the local player, forgotten as it is given; {} when they went in by no mouth (Belorgard's portal).
static func leave(valley: Node) -> Dictionary:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances):
		return {}
	var b: Dictionary = (n as SettlementEntrances).back
	var s := _slot(valley)
	var rec: Dictionary = b.get(s, {})
	b.erase(s)
	return rec


## The mouth the local player went in by, kept ({} when none).
static func bound_for(valley: Node) -> Dictionary:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	return ((n as SettlementEntrances).back.get(_slot(valley), {}) as Dictionary) if n is SettlementEntrances else {}


## The way in for the local player: the entry of the dungeon slot of the mouth they are going in by (that dungeon is
## made to stand first, ValleyWorld.ensure_dungeon), else `fallback` (the barrow's entrance).
static func way_in(valley: Node, fallback: Vector3) -> Vector3:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances):
		return fallback
	var rec: Dictionary = (n as SettlementEntrances).back.get(_slot(valley), {})
	var w: Variant = valley.get(&"world")
	if rec.is_empty() or int(rec.get("slot", 0)) <= 0 or not (w is Object) or not (w as Object).has_method(&"ensure_dungeon"):
		return fallback
	var ds := int(rec["slot"])
	if (w as Object).call(&"ensure_dungeon", ds, (w as Object).call(&"dungeon_spec", ds)) == null:
		return fallback
	return ((w as Object).call(&"dungeon_entry", ds) as Transform3D).origin


## The name of the place a mouth stands at, for the player: its site's own (the POI's name) and the nearest settlement
## of the country other than the hub ("Haunted Manor near Fenunmere"); the POI's name alone when there is none.
static func place_name(valley: Node, e: Dictionary) -> String:
	var poi := _poi_name(String(e.get("poi", "")))
	var w: Variant = valley.get(&"world") if valley != null else null
	var s: Variant = valley.get(&"session") if valley != null else null
	var places: Variant = (w as Object).get(&"hamlet_places") if w is Object else null
	var near := ""
	if places is Array and s is Object and (s as Object).get(&"valley_map") is Object:
		var roster: Array = ((s as Object).get(&"valley_map") as Object).get(&"hamlets")
		var hub := int((w as Object).get(&"built_hamlet_idx"))
		var m: Vector2 = e["mouth"]
		var bd := INF
		for p: Dictionary in places:
			var k := int(p.get("idx", -1))
			if k == hub or k < 0 or k >= roster.size():
				continue
			var d := (p["pos"] as Vector2).distance_to(m)
			if d < bd:
				bd = d
				near = String((roster[k] as Dictionary).get("name", ""))
	if near == "":
		return poi
	return "%s near %s" % [poi, near]


static func _poi_name(poi: String) -> String:
	var v: Variant = DataRoot.load_json("biomes/_pois.json")
	if v is Dictionary:
		for p: Variant in (v as Dictionary).get("pois", []):
			if p is Dictionary and String((p as Dictionary).get("id", "")) == poi:
				return String((p as Dictionary).get("name", poi))
	return poi.capitalize()


## The local player's mouth for their save record ({} when they went in by none): whole millimetres and milliradians.
static func to_save(valley: Node) -> Dictionary:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances):
		return {}
	var rec: Dictionary = (n as SettlementEntrances).back.get(_slot(valley), {})
	if rec.is_empty():
		return {}
	var p: Vector3 = rec["pos"]
	return {"id": String(rec.get("id", "")), "pos_mm": [roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0)],
		"yaw_mrad": roundi(float(rec.get("yaw", 0.0)) * 1000.0), "place": String(rec.get("place", "")), "slot": int(rec.get("slot", 0))}


## Puts a saved mouth back as the local player's way out (`d` from to_save; anything else forgets it).
static func from_save(valley: Node, d: Variant) -> void:
	if valley == null:
		return
	if not (d is Dictionary) or not ((d as Dictionary).get("pos_mm") is Array) or ((d as Dictionary)["pos_mm"] as Array).size() != 3:
		var n := valley.get_node_or_null(NODE_NAME)
		if n is SettlementEntrances:
			(n as SettlementEntrances).back.erase(_slot(valley))
		return
	var dd: Dictionary = d
	var p: Array = dd["pos_mm"]
	of(valley).back[_slot(valley)] = {"id": String(dd.get("id", "")), "pos": Vector3(float(p[0]), float(p[1]), float(p[2])) / 1000.0,
		"yaw": float(dd.get("yaw_mrad", 0)) / 1000.0, "place": String(dd.get("place", "")), "slot": int(dd.get("slot", 0))}


## A saved mouth's shape ("" when it is fine or absent): ValleyEconomySave.validate_player_slot asks.
static func validate_save(d: Variant) -> String:
	if d == null:
		return ""
	if not (d is Dictionary):
		return "mouth must be a Dictionary"
	var p: Variant = (d as Dictionary).get("pos_mm", null)
	if not (p is Array) or (p as Array).size() != 3:
		return "mouth.pos_mm must be three whole numbers"
	for v: Variant in (p as Array):
		if not ((v is int) or (v is float and is_finite(float(v)) and float(v) == floorf(float(v)))):
			return "mouth.pos_mm must be three whole numbers"
	for k: String in ["yaw_mrad", "slot"]:
		var v2: Variant = (d as Dictionary).get(k, 0)
		if not ((v2 is int) or (v2 is float and is_finite(float(v2)) and float(v2) == floorf(float(v2)))):
			return "mouth.%s must be a whole number" % k
	return ""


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
	var m: Vector2 = e["mouth"]
	var out_dir: Vector2 = e.get("out", (m - (e["pos"] as Vector2)).normalized())
	var place := place_name(host, e)
	back[_slot(host)] = {"id": String(e["id"]), "pos": exit_point(e, w as Object if w is Object else null),
		"yaw": atan2(out_dir.x, out_dir.y), "place": place, "slot": int(e.get("slot", 0))}
	last = {"id": String(e["id"]), "plan_site": String(e["plan_site"]), "poi": String(e.get("poi", "")), "slot": int(e.get("slot", 0)), "place": place}
	host.call(&"action_toggle_dungeon")
	return true
