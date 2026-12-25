class_name SettlementEntrances
extends Node
## The dungeon entrances of the region's plan lead into a dungeon (docs/slice/b1/SETTLEMENTS.md section 14,
## docs/slice/b1/ENTRANCES.md). The interact key at an entrance's mouth (RegionDesign.entrances, RegionSites.plan_mouths:
## one per dungeon site) goes through the same door as Belorgard's portal (LivingValley.action_toggle_dungeon), into
## that site's own dungeon slot (ValleyWorld.ensure_dungeon / dungeon_entry), and the way out sets the player down at
## the mouth they came in by, a step out of it, facing out, and names that place.
##   SettlementEntrances.interact(valley, pos) -> bool     the mouth in reach, entered (LivingValley lists the mouth in its pick)
##   SettlementEntrances.way_in(valley, fallback) -> Vector3   the way in: the mouth's dungeon slot's entry
##   SettlementEntrances.leave(valley) -> Dictionary       the way out: {pos, yaw, place} of the mouth gone in by, or {}
##   SettlementEntrances.way_back(valley, fallback) -> Vector3   leave's pos, else `fallback`
##   SettlementEntrances.enter_line(valley, fallback) / out_line(valley, fallback) -> String   the toasts going in and
##     out: the site's own name (its POI's, data/biomes/_pois.json) and the settlement nearest its mouth, not Belorgard's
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
var came_out: Dictionary = {} # slot -> {site, near, slot}: the mouth the last way out set the slot down at (out_line)
const POIS_REL := "biomes/_pois.json"


static func entrances_of(valley: Node) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = entrances_of_q126(valley)
	ValleyLife.QE("settlement_entrances.entrances_of", _qt)
	return _qr


static func entrances_of_q126(valley: Node) -> Array:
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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = nearest_q126(entrances, pos, reach)
	ValleyLife.QE("settlement_entrances.nearest", _qt)
	return _qr


static func nearest_q126(entrances: Array, pos: Vector3, reach := REACH_M) -> Dictionary:
	var best: Dictionary = {}
	var bd := reach
	for e: Dictionary in entrances:
		var m: Vector2 = e["mouth"]
		var d := Vector2(pos.x, pos.z).distance_to(m)
		if d <= bd and absf(pos.y - float(e["y"])) <= RISE_M:
			bd = d
			best = e
		if e.has("door"):                       # and at the foot of its stair, for who has walked down it
			var dd := pos.distance_to(e["door"] as Vector3)
			if dd <= bd:
				bd = dd
				best = e
	return best


## Where the key finds a mouth from `pos`: its forecourt, or the dark door at the foot of its stair, whichever is nearer. (It was
## always the forecourt: who had walked down stood before the door with nothing to press.)
static func spot(e: Dictionary, pos: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = spot_q126(e, pos)
	ValleyLife.QE("settlement_entrances.spot", _qt)
	return _qr


static func spot_q126(e: Dictionary, pos: Vector3) -> Vector3:
	var m: Vector2 = e["mouth"]
	var at := Vector3(m.x, float(e["y"]), m.y)
	if e.has("door") and pos.distance_to(e["door"] as Vector3) < pos.distance_to(at):
		return e["door"]
	return at


## Where the way out of the dungeon sets a player down: a step out of the mouth, away from the arch.
static func exit_point(e: Dictionary, world: Object = null) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = exit_point_q126(e, world)
	ValleyLife.QE("settlement_entrances.exit_point", _qt)
	return _qr


static func exit_point_q126(e: Dictionary, world: Object = null) -> Vector3:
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
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q126(valley, pos)
	ValleyLife.QE("settlement_entrances.interact", _qt)
	return _qr


static func interact_q126(valley: Node, pos: Vector3) -> bool:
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
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = way_back_q126(valley, fallback)
	ValleyLife.QE("settlement_entrances.way_back", _qt)
	return _qr


static func way_back_q126(valley: Node, fallback: Vector3) -> Vector3:
	var gone := leave(valley)
	return gone["pos"] if gone.has("pos") else fallback


## The way out, all of it: {id, pos (a step out of the mouth gone in by), yaw (facing out), place (its name), slot}
## of the local player, forgotten as it is given; {} when they went in by no mouth (Belorgard's portal).
static func leave(valley: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = leave_q126(valley)
	ValleyLife.QE("settlement_entrances.leave", _qt)
	return _qr


static func leave_q126(valley: Node) -> Dictionary:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances):
		return {}
	var b: Dictionary = (n as SettlementEntrances).back
	var s := _slot(valley)
	var rec: Dictionary = b.get(s, {})
	b.erase(s)
	(n as SettlementEntrances).came_out.erase(s)
	if not rec.is_empty():
		(n as SettlementEntrances).came_out[s] = {"site": String(rec.get("site", "")), "near": String(rec.get("near", "")), "slot": int(rec.get("slot", 0))}
	return rec


## The mouth the local player went in by, kept ({} when none).
static func bound_for(valley: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = bound_for_q126(valley)
	ValleyLife.QE("settlement_entrances.bound_for", _qt)
	return _qr


static func bound_for_q126(valley: Node) -> Dictionary:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	return ((n as SettlementEntrances).back.get(_slot(valley), {}) as Dictionary) if n is SettlementEntrances else {}


## The way in for the local player: the entry of the dungeon slot of the mouth they are going in by (that dungeon is
## made to stand first, ValleyWorld.ensure_dungeon), else `fallback` (the barrow's entrance).
static func way_in(valley: Node, fallback: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = way_in_q126(valley, fallback)
	ValleyLife.QE("settlement_entrances.way_in", _qt)
	return _qr


static func way_in_q126(valley: Node, fallback: Vector3) -> Vector3:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances):
		return fallback
	var rec: Dictionary = (n as SettlementEntrances).back.get(_slot(valley), {})
	var w: Variant = valley.get(&"world")
	if rec.is_empty() or int(rec.get("slot", 0)) <= 0 or not (w is Object) or not (w as Object).has_method(&"ensure_dungeon"):
		return fallback
	var ds := int(rec["slot"])
	if (w as Object).call(&"ensure_dungeon", ds, (w as Object).call(&"roster_spec", ds)) == null:
		return fallback
	return ((w as Object).call(&"dungeon_entry", ds) as Transform3D).origin


## The name of the place a mouth stands at, for the player: the one its dungeon bears everywhere ("Thatcher Comb near
## Evilmund"; the prompt, the banner, the map and the town's talk say the same), its POI's when no dungeon is planned there
## ("Haunted Manor near Evilmund"); the name alone when there is no settlement, or the name has it in already.
static func place_name(valley: Node, e: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = place_name_q126(valley, e)
	ValleyLife.QE("settlement_entrances.place_name", _qt)
	return _qr


static func place_name_q126(valley: Node, e: Dictionary) -> String:
	var n := said_name(valley, int(e.get("slot", 0)), "")
	return _line("%s", "%s near %s", n if n != "" else site_name(e), near_name(valley, e), String(e.get("poi", "")).capitalize())


## The dungeon of `slot` as its name reads inside a sentence ("the Crypt of the House of Quintus", "Thatcher Comb":
## SiteDungeonStory.name). Without a plan the POI's own name `poi` with its article ("" for none).
static func said_name(valley: Node, slot: int, poi: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = said_name_q126(valley, slot, poi)
	ValleyLife.QE("settlement_entrances.said_name", _qt)
	return _qr


static func said_name_q126(valley: Node, slot: int, poi: String) -> String:
	var w: Variant = valley.get(&"world") if valley != null and is_instance_valid(valley) else null
	if by_plan and slot > 0 and w is Node3D and is_instance_valid(w):
		var sd: Variant = (w as Object).get(&"site_dungeons")
		if not (sd is ValleySiteDungeons):
			sd = ValleySiteDungeons.new(w as Node3D)      # the roster's reader alone
		var site := (sd as ValleySiteDungeons).site_for_slot(slot)
		if not site.is_empty():
			return SiteDungeonStory.name(site.plan, site.get("near", {}))
	return "the " + poi if poi != "" else ""


static var by_plan := true       # (a test plants false: the toasts name the POI, the banner the dungeon)


## The local player's mouth for their save record ({} when they went in by none): whole millimetres and milliradians.
static func to_save(valley: Node) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = to_save_q126(valley)
	ValleyLife.QE("settlement_entrances.to_save", _qt)
	return _qr


static func to_save_q126(valley: Node) -> Dictionary:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances):
		return {}
	var rec: Dictionary = (n as SettlementEntrances).back.get(_slot(valley), {})
	if rec.is_empty():
		return {}
	var p: Vector3 = rec["pos"]
	return {"id": String(rec.get("id", "")), "pos_mm": [roundi(p.x * 1000.0), roundi(p.y * 1000.0), roundi(p.z * 1000.0)],
		"yaw_mrad": roundi(float(rec.get("yaw", 0.0)) * 1000.0), "place": String(rec.get("place", "")), "slot": int(rec.get("slot", 0)),
		"site": String(rec.get("site", "")), "near": String(rec.get("near", ""))}


## Puts a saved mouth back as the local player's way out (`d` from to_save; anything else forgets it).
static func from_save(valley: Node, d: Variant) -> void:
	var _qt := ValleyLife.QB()
	from_save_q126(valley, d)
	ValleyLife.QE("settlement_entrances.from_save", _qt)


static func from_save_q126(valley: Node, d: Variant) -> void:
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
		"yaw": float(dd.get("yaw_mrad", 0)) / 1000.0, "place": String(dd.get("place", "")), "slot": int(dd.get("slot", 0)),
		"site": String(dd.get("site", "")), "near": String(dd.get("near", ""))}


## A saved mouth's shape ("" when it is fine or absent): ValleyEconomySave.validate_player_slot asks.
static func validate_save(d: Variant) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = validate_save_q126(d)
	ValleyLife.QE("settlement_entrances.validate_save", _qt)
	return _qr


static func validate_save_q126(d: Variant) -> String:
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


## The toast on going in: "You go into <the site> near <settlement>." when `valley`'s slot went in by a plan entrance,
## else `fallback` (Belorgard's barrow line).
static func enter_line(valley: Node, fallback: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = enter_line_q126(valley, fallback)
	ValleyLife.QE("settlement_entrances.enter_line", _qt)
	return _qr


static func enter_line_q126(valley: Node, fallback: String) -> String:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances) or not (n as SettlementEntrances).back.has(_slot(valley)):
		return fallback
	var b: Dictionary = (n as SettlementEntrances).back[_slot(valley)]
	return _line("You go into %s.", "You go into %s near %s.", said_name(valley, int(b.get("slot", 0)), String(b.get("site", ""))), String(b.get("near", "")), fallback)


## The toast on coming out: "You come out at <the site> near <settlement>." when the last way out (way_back) used a plan
## entrance's mouth, else `fallback`. Read once: it is cleared as it is given.
static func out_line(valley: Node, fallback: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = out_line_q126(valley, fallback)
	ValleyLife.QE("settlement_entrances.out_line", _qt)
	return _qr


static func out_line_q126(valley: Node, fallback: String) -> String:
	var n := valley.get_node_or_null(NODE_NAME) if valley != null else null
	if not (n is SettlementEntrances) or not (n as SettlementEntrances).came_out.has(_slot(valley)):
		return fallback
	var c: Dictionary = (n as SettlementEntrances).came_out[_slot(valley)]
	(n as SettlementEntrances).came_out.erase(_slot(valley))
	return _line("You come out at %s.", "You come out at %s near %s.", said_name(valley, int(c.get("slot", 0)), String(c.get("site", ""))), String(c.get("near", "")), fallback)


static func _line(alone: String, with_near: String, site: String, near: String, fallback: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _line_q126(alone, with_near, site, near, fallback)
	ValleyLife.QE("settlement_entrances._line", _qt)
	return _qr


static func _line_q126(alone: String, with_near: String, site: String, near: String, fallback: String) -> String:
	if site == "":
		return fallback
	return with_near % [site, near] if near != "" and not site.contains(near) else alone % site


## The POI's own name of an entrance ("Haunted Manor"), else "". What a player reads is place_name / said_name.
static func site_name(e: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = site_name_q126(e)
	ValleyLife.QE("settlement_entrances.site_name", _qt)
	return _qr


static func site_name_q126(e: Dictionary) -> String:
	var v: Variant = DataRoot.load_json(POIS_REL)
	if v is Dictionary:
		for p: Variant in (v as Dictionary).get("pois", []):
			if p is Dictionary and String((p as Dictionary).get("id", "")) == String(e.get("poi", "")):
				return String((p as Dictionary).get("name", ""))
	return ""


## The name of the region settlement nearest an entrance's mouth ("" when the region has none).
static func near_name(valley: Node, e: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = near_name_q126(valley, e)
	ValleyLife.QE("settlement_entrances.near_name", _qt)
	return _qr


static func near_name_q126(valley: Node, e: Dictionary) -> String:
	var w: Variant = valley.get(&"world") if valley != null else null
	var r: Variant = (w as Object).get(&"region") if w is Object and is_instance_valid(w) else null
	var d: Variant = (r as Object).get(&"design") if r is Object and is_instance_valid(r) else null
	if not (d is RegionDesign):
		return ""
	var m: Vector2 = e["mouth"]
	var best := ""
	var bd := INF
	for rec: Dictionary in (d as RegionDesign).settlement_recs:
		var dd := m.distance_to(rec["pos"] as Vector2)
		if dd < bd and String(rec.get("name", "")) != "":
			bd = dd
			best = String(rec["name"])
	return best


static func of(valley: Node) -> SettlementEntrances:
	var _qt := ValleyLife.QB()
	var _qr: SettlementEntrances = of_q126(valley)
	ValleyLife.QE("settlement_entrances.of", _qt)
	return _qr


static func of_q126(valley: Node) -> SettlementEntrances:
	var n := valley.get_node_or_null(NODE_NAME)
	if n is SettlementEntrances:
		return n as SettlementEntrances
	var se := SettlementEntrances.new()
	se.name = NODE_NAME
	se.host = valley
	valley.add_child(se)
	return se


static func _slot(valley: Node) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q126(valley)
	ValleyLife.QE("settlement_entrances._slot", _qt)
	return _qr


static func _slot_q126(valley: Node) -> int:
	return int(valley.get(&"local_slot"))


func enter(e: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = enter_q126(e)
	ValleyLife.QE("settlement_entrances.enter", _qt)
	return _qr


func enter_q126(e: Dictionary) -> bool:
	if host == null or not host.has_method(&"action_toggle_dungeon"):
		return false
	var w: Variant = host.get(&"world")
	var m: Vector2 = e["mouth"]
	var out_dir: Vector2 = e.get("out", (m - (e["pos"] as Vector2)).normalized())
	var place := place_name(host, e)
	back[_slot(host)] = {"id": String(e["id"]), "pos": exit_point(e, w as Object if w is Object else null),
		"yaw": atan2(out_dir.x, out_dir.y), "place": place, "slot": int(e.get("slot", 0)), "site": site_name(e), "near": near_name(host, e)}
	last = {"id": String(e["id"]), "plan_site": String(e["plan_site"]), "poi": String(e.get("poi", "")), "slot": int(e.get("slot", 0)), "place": place}
	# The level usually stands by already (it builds while they walk up); else the card holds the door until it does.
	var called := said_name(host, int(e.get("slot", 0)), "")
	SiteDescent.go(host, int(e.get("slot", 0)), -1, called.left(1).to_upper() + called.substr(1) if called != "" else site_name(e), func() -> void: host.call(&"action_toggle_dungeon"))
	return true
