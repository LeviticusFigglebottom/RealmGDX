class_name EarthWaysHeap
extends RefCounted
## A pick or a spade at the mine's fallen passage. The heap, its place, its four pulls by hand and its record are the
## dungeons lane's (blocker `moment:rubble` in built.blockers, SiteDungeonSave's `moment` tags): here one press with a tool
## in the pack does the work of several of their pulls (data cave.pulls), and it ends with their own tag `dug`, by their own
## bus command. Nothing is recorded here and no second cave-in is built.

const RUBBLE := "moment:rubble"
const POINT := "m|"                      # their point ids: m|dig...


static func heap_of(built: Dictionary, cleared: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	for b: Dictionary in built.get("blockers", []):
		if String(b.id) == RUBBLE and not cleared.has(RUBBLE):
			return b
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd heap_of:16")
	return {}


static func pulls_of(tool: String) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(1, int((EarthWays.cfg("cave").get("pulls", {}) as Dictionary).get(tool, 1)))


## ValleySiteDungeons.use_prompt (one line): the words when a tool will do it; "" leaves the lane's own.
static func prompt(sd: ValleySiteDungeons, slot: int, player_slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var st := sd.state(slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd prompt:26")
	if st.is_empty() or heap_of(st.built, st.cleared).is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd prompt:28")
	var t := EarthWays.tool_in(EarthWays.ledger_of(sd.world.get(&"session")), player_slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd prompt:29")
	return "[@interact] %s" % EarthWays.word("cave_prompt_%s" % t) if t != "" else ""


## ValleySiteDungeons.use_point (one line): one press at the heap by `player_slot`. {} when it is not ours to do (no heap,
## no tool): the lane's own pull happens. `pull`: the lane's pull, {ok, ...}; it is called until the heap is open or the
## tool's worth of pulls is spent. Without one (tests with a heap of the same shape) the tag is written straight.
static func press(sd: ValleySiteDungeons, slot: int, player_slot: int, pull: Callable) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var st := sd.state(slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:37")
	if st.is_empty() or heap_of(st.built, st.cleared).is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:39")
	var session: Object = sd.world.get(&"session")
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:40")
	var t := EarthWays.tool_in(EarthWays.ledger_of(session), player_slot)
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:41")
	if t == "":
		return {}
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:43")
	var n := pulls_of(t)
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:44")
	var out := {ok = true, why = "", opened = [], events = [], results = [], text = ""}
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:45")
	if pull.is_valid():
		for _i in n:
			var r: Dictionary = pull.call()
			for e: Variant in r.get("events", []):
				(out.events as Array).append(e)
			if heap_of(st.built, st.cleared).is_empty():
				break
	else:
		st["earth_ways_pulls"] = int(st.get("earth_ways_pulls", 0)) + n
		if int(st["earth_ways_pulls"]) >= pulls_of("pick"):
			(out.results as Array).append(session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress",
				{site_id = String(st.site_id), action = "moment", arg = "dug"}))
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:57")
	(out.opened as Array).append_array(sd.sync_blockers(slot))
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:58")
	out.text = EarthWays.word("cave_dug_pick" if heap_of(st.built, st.cleared).is_empty() else "cave_dug_part")
	zzt = LoadTrace.zz(zzt, "earth_ways_heap.gd press:59")
	return out
