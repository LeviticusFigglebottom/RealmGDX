class_name EarthWaysHeap
extends RefCounted
## A pick or a spade at the mine's fallen passage. The heap, its place, its four pulls by hand and its record are the
## dungeons lane's (blocker `moment:rubble` in built.blockers, SiteDungeonSave's `moment` tags): here one press with a tool
## in the pack does the work of several of their pulls (data cave.pulls), and it ends with their own tag `dug`, by their own
## bus command. Nothing is recorded here and no second cave-in is built.

const RUBBLE := "moment:rubble"
const POINT := "m|"                      # their point ids: m|dig...


static func heap_of(built: Dictionary, cleared: Dictionary) -> Dictionary:
	for b: Dictionary in built.get("blockers", []):
		if String(b.id) == RUBBLE and not cleared.has(RUBBLE):
			return b
	return {}


static func pulls_of(tool: String) -> int:
	return maxi(1, int((EarthWays.cfg("cave").get("pulls", {}) as Dictionary).get(tool, 1)))


## ValleySiteDungeons.use_prompt (one line): the words when a tool will do it; "" leaves the lane's own.
static func prompt(sd: ValleySiteDungeons, slot: int, player_slot: int) -> String:
	var st := sd.state(slot)
	if st.is_empty() or heap_of(st.built, st.cleared).is_empty():
		return ""
	var t := EarthWays.tool_in(EarthWays.ledger_of(sd.world.get(&"session")), player_slot)
	return "[@interact] %s" % EarthWays.word("cave_prompt_%s" % t) if t != "" else ""


## ValleySiteDungeons.use_point (one line): one press at the heap by `player_slot`. {} when it is not ours to do (no heap,
## no tool): the lane's own pull happens. `pull`: the lane's pull, {ok, ...}; it is called until the heap is open or the
## tool's worth of pulls is spent. Without one (tests with a heap of the same shape) the tag is written straight.
static func press(sd: ValleySiteDungeons, slot: int, player_slot: int, pull: Callable) -> Dictionary:
	var st := sd.state(slot)
	if st.is_empty() or heap_of(st.built, st.cleared).is_empty():
		return {}
	var session: Object = sd.world.get(&"session")
	var t := EarthWays.tool_in(EarthWays.ledger_of(session), player_slot)
	if t == "":
		return {}
	var n := pulls_of(t)
	var out := {ok = true, why = "", opened = [], events = [], results = [], text = ""}
	st["later"] = true                       # (each of their pulls makes the heap's chunks anew: once is enough)
	if pull.is_valid():
		for _i in n:
			var r: Dictionary = pull.call()
			for e: Variant in r.get("events", []):
				(out.events as Array).append(e)
			(out.opened as Array).append_array(r.get("opened", []) as Array)
			if heap_of(st.built, st.cleared).is_empty():
				break
	else:
		st["earth_ways_pulls"] = int(st.get("earth_ways_pulls", 0)) + n
		if int(st["earth_ways_pulls"]) >= pulls_of("pick"):
			(out.results as Array).append(session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress",
				{site_id = String(st.site_id), action = "moment", arg = "dug"}))
	(out.opened as Array).append_array(sd.sync_blockers(slot))
	st.erase("later")
	out.text = EarthWays.word("cave_dug_pick" if heap_of(st.built, st.cleared).is_empty() else "cave_dug_part")
	return out
