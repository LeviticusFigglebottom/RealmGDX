class_name ValleySecondMouth
extends RefCounted
## The way out of a dungeon that ends in the country and not at its way in (country number 5 on): a robbers' hole behind the mound, a
## shaft up the slope. Where one may stand is the country's (RegionDesign.second_mouths), what stands there is SiteSecondMouth, and the
## rope in the lord's room leads up to it. He comes out there and is told where the way in lies; his horse, if she waits by it, comes
## round to him. From without there is nothing to press: the hole is choked and the grate shut, for the locks below must be gone through.
##   mark(roster, design)        each plan with such a spot: its way out goes up there (also where the walk back is short), and its
##                               other end is no longer in the first hall
##   take(valley, slot, target)  the way out used; false when `target` (ValleySiteDungeons.link_target) is no such way
##   row_of(design, site_id)     the country's row, {} none

const HORSE_M := 60.0                    # so near the way in she counts as left there
const LIFT_M := 0.3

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
		if plan is Dictionary:
			lead_up(plan as Dictionary, String(row["kind"]))


## `plan`'s way out ends under the open sky. Nothing happens the second time.
static func lead_up(plan: Dictionary, kind: String) -> void:
	var mission: Dictionary = plan.get("mission", {})
	if String((mission.get("way_out", {}) as Dictionary).get("type", "")) == kind or String(plan.get("preset", "")) != "":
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
	if session != null and session.has_method(&"submit_sim_command"):
		session.call(&"submit_sim_command", me, &"site_dungeon_progress", {site_id = site_id, action = "open_shortcut", arg = ""})
	var rec := SettlementEntrances.bound_for(valley)
	if not rec.is_empty() and not row.is_empty():
		var at: Vector2 = row["pos"]
		var was: Vector3 = rec["pos"]
		var here := Vector3(at.x, (float(world.call(&"ground_y_at", at.x, at.y)) if world.has_method(&"ground_y_at") else float(row["y"])) + LIFT_M, at.y)
		var off: Vector2 = row["facing"]
		rec.merge({"pos": here, "yaw": atan2(off.x, off.y), "said": said(String(row["kind"]), here, was, horse_comes(valley, me, was, here))}, true)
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
