extends SceneTree
## How much there is to go round in a dungeon: per kind and tier over seeds, the rooms of a level that lie on a ring, the
## doors that can be gone round and how long the shortest way round is (metres between rooms' middles, by no hidden door
## and none that opens from the far side only). Prints LOOP rows; a level with fewer than three rooms is not counted.
##   godot --headless --path game --script res://world/dungeons/tools/loops.gd -- [seeds=12] [tiers=1,4] [kinds=a,b] [old (as the build of 23 December laid them)]

const SHUT := ["secret", "walled", "oneway"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var kinds: Array = Array(String(a.get("kinds", "")).split(",", false))
	if kinds.is_empty():
		kinds = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	var edge_kinds := {}
	for kind: String in kinds:
		for tier: String in String(a.get("tiers", "1,4")).split(","):
			var all := ""
			var row := {levels = 0, bare = 0, rooms = 0, ring = 0, doors = 0, round = 0, far = [], size = {}}
			for s in range(1, int(a.get("seeds", "12")) + 1):
				var rec := SiteDungeonRecord.from_dict({site_id = "loop_%s_%d" % [kind, s], seed = 104729 * s + tier.to_int(), kind = kind, tier = tier.to_int()})
				var knobs := DungeonRoster.resolve_knobs({})
				var p := preload("res://world/dungeons/site/second/second_planner.gd").plan(rec, knobs) if a.has("old") else SiteDungeonPlanner.plan(rec, knobs)
				all += String(p.get("digest", ""))
				var z := String(p.get("size", ""))
				row.size[z] = int(row.size.get(z, 0)) + 1
				for L: Dictionary in p.levels:
					_level(L, row, edge_kinds)
			print("DIGEST %s t%s %s" % [kind, tier, all.md5_text()])      # two builds that make the same plans print the same
			var far: Array = row.far
			far.sort()
			print("LOOP %-15s t%s %s levels %d (without a ring %d) rooms on a ring %d of %d, doors gone round %d of %d, way round median %.0f m longest %.0f m" % [kind, tier, str(row.size), row.levels, row.bare, row.ring, row.rooms,
				row.round, row.doors, float(far[far.size() >> 1]) if not far.is_empty() else -1.0, float(far.back()) if not far.is_empty() else -1.0])
	print("LOOP edge kinds %s" % str(edge_kinds))
	quit()


func _level(L: Dictionary, row: Dictionary, kinds: Dictionary) -> void:
	var rooms: Dictionary = L.rooms
	if rooms.size() < 3:
		return
	var at := {}
	for id: String in rooms:
		at[id] = (SiteFurnish._v3((rooms[id] as Dictionary).lo) + SiteFurnish._v3((rooms[id] as Dictionary).hi)) * 0.5 / 16.0
	var on := {}
	row.levels += 1
	row.rooms += rooms.size()
	for e: Dictionary in L.edges:
		kinds[String(e.kind)] = int(kinds.get(String(e.kind), 0)) + 1
		row.doors += 1
		var d := _way(L, at, e)
		if d < 0.0:
			continue
		row.round += 1
		row.far.append(d)
		if not SHUT.has(String(e.kind)):
			on[String(e.a)] = true
			on[String(e.b)] = true
	row.ring += on.size()
	row.bare += int(on.is_empty())


## Metres from one room of the edge to the other without it; -1 none.
func _way(L: Dictionary, at: Dictionary, but: Dictionary) -> float:
	var dist := {String(but.a): 0.0}
	var open: Array = [String(but.a)]
	while not open.is_empty():
		open.sort_custom(func(x: String, y: String) -> bool: return float(dist[x]) < float(dist[y]))
		var c: String = open.pop_front()
		if c == String(but.b):
			return float(dist[c])
		for e: Dictionary in L.edges:
			if String(e.id) == String(but.id) or SHUT.has(String(e.kind)):
				continue
			var o := String(e.b) if String(e.a) == c else (String(e.a) if String(e.b) == c else "")
			if o == "":
				continue
			var d := float(dist[c]) + (at[c] as Vector3).distance_to(at[o])
			if d < float(dist.get(o, INF)):
				dist[o] = d
				if not open.has(o):
					open.append(o)
	return -1.0
