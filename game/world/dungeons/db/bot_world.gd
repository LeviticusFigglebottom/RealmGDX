class_name DelveBotWorld
extends Node3D
## The smallest world a site level stands in for the proof bots (docs/cloud/db/BOTS.md): what ValleySiteDungeons asks
## of ValleyWorld (`region` set, the booted `session`, no visuals, no view), and the roster the region would give it.
## Everything a bot does still goes through ValleySiteDungeons (mount, use_point, use_s_point, take_link) and the
## session's CommandBus; this node only stands where the valley would. Headless tools and tests only.

var region: Object = null                 # non-null: "the region is on" for ValleySiteDungeons.roster()
var session: ValleySession = null
var dungeon_view: Variant = null
var build_visuals_enabled := false
var site_dungeons: ValleySiteDungeons = null
var dungeon_root: Node3D = null


func setup(p_session: ValleySession) -> void:
	session = p_session
	region = RefCounted.new()
	site_dungeons = ValleySiteDungeons.new(self)
	dungeon_root = Node3D.new()
	dungeon_root.name = "BotDungeonRoot"
	add_child(dungeon_root)


## Puts the bots' sample sites in the session's roster as the region plan would: one dungeon slot each (1..n).
## `sites`: [{site_id, plan, slot?}]. The planner's plans are used as they are (nothing about them is changed).
func set_sites(sites: Array) -> void:
	var plans := {}
	var slots := {}
	var near := {}
	var n := 0
	for s: Dictionary in sites:
		n += 1
		plans[String(s.site_id)] = s.plan
		slots[String(s.site_id)] = int(s.get("slot", n))     # a run keeps its slot: the same place in the world
		near[String(s.site_id)] = {}
	session.site_dungeon_roster = {source = "region_plan", plans_by_site_id = plans, slots_by_site_id = slots,
		near_by_site_id = near}


func slot_of(site_id: String) -> int:
	return int((session.site_dungeon_roster.get("slots_by_site_id", {}) as Dictionary).get(site_id, -1))


## Mounts dungeon slot `slot` at `level` where the valley would (ValleyWorld.dungeon_origin) and returns its node.
func mount(slot: int, level: int) -> Node3D:
	var rel := ValleyWorld.dungeon_origin(slot) - dungeon_root.global_position
	return site_dungeons.mount(slot, dungeon_root, rel, level)


func release() -> void:
	if site_dungeons != null:
		site_dungeons.clear()
