class_name ValleySecondMouth
extends RefCounted
## The way out of a dungeon that ends in the country and not at its way in (country number 5 on): a robbers' hole behind the mound, a
## shaft up the slope. Where one may stand is the country's (RegionDesign.second_mouths), what stands there is SiteSecondMouth, and the
## rope in the lord's room leads up to it. He comes out there and is told where the way in lies; his horse, if she waits by it, comes
## round to him. From without there is nothing to press: the hole is choked and the grate shut, for the locks below must be gone through.
##   mark(roster, design)        each plan with such a spot: its way out goes up there (in place of its rope or hoist), and its
##                               other end is no longer in the first hall
##   take(valley, slot, target)  the way out used; false when `target` (ValleySiteDungeons.link_target) is no such way
##   row_of(design, site_id)     the country's row, {} none
## A row whose `way` is "in" is another way in that somebody finds (SiteFoundWay): no mark, no word of it until he stands there.
##   cand(valley, pos)           what the key does at such a spot ({} none in reach); its level builds while he looks at it
##   enter(valley, row)          in by it: he stands at the foot of its rope, and the front door knows nothing of it
##   set_down(world, rec)        where that is, INF when `rec` went in by the mouth
##   left(valley, rec)           out by the front: the horse he left at the other way in comes round

const HORSE_M := 60.0                    # so near the way in she counts as left there
const LIFT_M := 0.3
const FOUND_REACH_M := 2.2

static var planted_lost := false         # (test: the country has its hole, and the rope still ends in the first hall)


static func words() -> Dictionary:
	return SiteJudge.data().get("second", {})


static func prompt(kind: String) -> String:
	return String((words().get(kind, {}) as Dictionary).get("prompt", ""))


static func row_of(design: Variant, site_id: String) -> Dictionary:
	if design is RegionDesign:
		for row: Dictionary in (design as RegionDesign).second_mouths:
			if String(row["site"]) == site_id:
				return row
	return {}


static func mark(roster: Dictionary, design: Variant) -> void:
	if planted_lost or not (design is RegionDesign):
		return
	var plans: Variant = roster.get("plans_by_site_id")
	if not (plans is Dictionary):
		return
	for row: Dictionary in (design as RegionDesign).second_mouths:
		var plan: Variant = (plans as Dictionary).get(String(row["site"]))
		if plan is Dictionary and String(row.get("way", "out")) == "in":
			SiteFoundWay.lead_in(plan as Dictionary, String(row["kind"]))
		elif plan is Dictionary:
			lead_up(plan as Dictionary, String(row["kind"]))


static func cand(valley: Node, pos: Vector3) -> Dictionary:
	var world: Variant = valley.get(&"world")
	var design: Variant = ((world as Object).get(&"region") as Object).get(&"design") if world is Object and (world as Object).get(&"region") != null else null
	if not (design is RegionDesign):
		return {}
	for row: Dictionary in (design as RegionDesign).second_mouths:
		if String(row.get("way", "out")) != "in" or Vector2(pos.x, pos.z).distance_to(row["pos"]) > FOUND_REACH_M or absf(pos.y - float(row["y"])) > 1.5:
			continue
		var e := _entrance(design as RegionDesign, String(row["site"]))
		if e.is_empty() or not (world as Object).call(&"prefetch_site_dungeon", int(e["slot"])):
			return {}
		var lk := SiteFoundWay.link_of(((world as ValleyWorld).site_dungeons.site_for_slot(int(e["slot"])) as Dictionary).get("plan", {}))
		if lk.is_empty():
			return {}
		(world as ValleyWorld).site_dungeons.prefetch(int(e["slot"]), int(lk.from_level))
		var back := (row["pos"] as Vector2) - (row["facing"] as Vector2) * 1.5
		return {"id": "found:" + String(row["site"]), "kind": "found_way", "rec": row, "mouth": e, "pos": Vector3(back.x, pos.y, back.y), "reach": INF, "fixed": true}
	return {}


static func _entrance(design: RegionDesign, site_id: String) -> Dictionary:
	for e: Dictionary in design.entrances:
		if String(e["plan_site"]) == site_id:
			return e
	return {}


static func enter(valley: Node, t: Dictionary) -> bool:
	var world := valley.get(&"world") as ValleyWorld
	var e: Dictionary = t["mouth"]
	var slot := int(e["slot"])
	var lk := SiteFoundWay.link_of((world.site_dungeons.site_for_slot(slot) as Dictionary).get("plan", {}))
	if lk.is_empty():
		return false
	var row: Dictionary = t["rec"]
	var at: Vector2 = row["pos"]
	var called := SettlementEntrances.said_name(valley, slot, "")
	var kind := String(row["kind"])
	SiteDescent.go(valley, slot, int(lk.from_level), called.left(1).to_upper() + called.substr(1), func() -> void:
		SettlementEntrances.of(valley).bind_to(e, {"found_at": Vector3(at.x, float(row["y"]) + LIFT_M, at.y), "line": String((words().get(kind, {}) as Dictionary).get("down", "")).format({"place": called})})
		world.site_dungeon_slot(slot, int(lk.from_level))
		valley.call(&"action_toggle_dungeon"))
	return true


static func set_down(world: Object, rec: Dictionary) -> Vector3:
	var sd := (world as ValleyWorld).site_dungeons if world is ValleyWorld and rec.has("found_at") else null
	var st: Dictionary = sd.state(int(rec["slot"])) if sd != null else {}
	var pts: Dictionary = (st.get("built", {}) as Dictionary).get("link_points", {})
	return sd._stand_world(int(rec["slot"]), pts[SiteFoundWay.LINK] as Vector3i) if pts.has(SiteFoundWay.LINK) else Vector3.INF


static func left(valley: Node, rec: Dictionary) -> void:
	if rec.has("found_at") and rec.has("pos"):
		horse_comes(valley, int(valley.get(&"local_slot")), rec["found_at"], rec["pos"])


## `plan`'s way out ends under the open sky. Nothing happens the second time.
static func lead_up(plan: Dictionary, kind: String) -> void:
	var mission: Dictionary = plan.get("mission", {})
	if String((mission.get("way_out", {}) as Dictionary).get("type", "")) == kind:
		return
	var boss := String((mission.get("boss", {}) as Dictionary).get("room", ""))
	if boss == "":
		return
	SiteJudge._way_out(plan, boss, kind, "rope")
	for lk: Dictionary in plan.links:
		if bool(lk.get("shortcut", false)):
			lk.merge({"up": kind, "to_level": -1, "to_room": ""}, true)


static func take(valley: Node, slot: int, target: Dictionary) -> bool:
	if not target.has("up"):
		return false
	var world: Node = valley.get(&"world")
	var sd: ValleySiteDungeons = world.get(&"site_dungeons")
	var site_id := String((sd.slots[slot] as Dictionary).site_id)
	var me := int(valley.get(&"local_slot"))
	var row := row_of(((world.get(&"region") as Object).get(&"design") if world.get(&"region") != null else null), site_id)
	var session: Object = world.get(&"session")
	if not bool(target.get("found", false)) and session != null and session.has_method(&"submit_sim_command"):
		session.call(&"submit_sim_command", me, &"site_dungeon_progress", {site_id = site_id, action = "open_shortcut", arg = ""})
	var rec := SettlementEntrances.bound_for(valley)
	if not rec.is_empty() and not row.is_empty():
		var at: Vector2 = row["pos"]
		var was: Vector3 = rec["pos"]
		var here := Vector3(at.x, (float(world.call(&"ground_y_at", at.x, at.y)) if world.has_method(&"ground_y_at") else float(row["y"])) + LIFT_M, at.y)
		var off: Vector2 = row["facing"]
		rec.merge({"pos": here, "yaw": atan2(off.x, off.y), "said": said(String(row["kind"]), here, was, horse_comes(valley, me, rec.get("found_at", was), here))}, true)
		rec.erase("found_at")
	valley.call(&"action_toggle_dungeon")
	return true


static func said(kind: String, here: Vector3, way_in: Vector3, horse: bool) -> String:
	var m := Vector2(here.x - way_in.x, here.z - way_in.z).length()
	var out := String((words().get(kind, {}) as Dictionary).get("out", "")).format({"m": roundi(m / 0.75), "way": HorseStock.dir_word(here, way_in)})
	return out + (" " + String(words().get("horse", "")) if horse else "")


## The horse he left at the way in comes to where he is now. True when she does.
static func horse_comes(valley: Node, slot: int, way_in: Vector3, here: Vector3) -> bool:
	var vm := valley.get_node_or_null(ValleyMounts.NODE_NAME) as ValleyMounts
	if vm == null:
		return false
	var id := vm.active_horse(slot)
	var hb := vm.body(slot, id) if id != "" and not vm.is_gone(slot, id) else null
	if hb == null or hb.mode != &"idle" or hb.global_position.distance_to(way_in) > HORSE_M or hb.global_position.distance_to(here) > MountData.rf("call_radius_m", 160.0):
		return false
	hb.call_to(here, vm._actor(slot))
	return true
