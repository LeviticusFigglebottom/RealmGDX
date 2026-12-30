extends SceneTree
## A lord and the roof over every place of his room that can be reached: does he go under it standing, going, reeling, falling?
## godot --headless --path game --script res://world/dungeons/tests/test_lord_rooms.gd
const TIERS := [2, 3, 5]
const GAP := 0.05
const UPRIGHT := ["stand", "walk", "run", "hurt", "notice", "rest", "stand_c", "walk_c", "run_c", "hurt_c"]      # he cannot choose these

var _m := Mutex.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


## [the roof over each place, the lowest within a metre of it; metres], and how much of the floor that is
static func roofs_of(plan: Dictionary) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var pk := DbBossBook.boss_pack(plan)
	if pk.is_empty():
		return out
	var lv := int(pk.get("level", 0))
	var built := SiteDungeonBuilder.build_level(plan, lv)
	var w := SiteDungeonWalk.lint(built, plan, lv, {keep_reach = true})
	var reach: Dictionary = w.get("reach", {})
	var room: Dictionary = (built.rooms as Dictionary).get(String(pk.get("room", built.get("hero_room", ""))), {})
	if room.is_empty():
		return out
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	var lo := (room.lo as Vector3i) - o
	var hi := (room.hi as Vector3i) - o
	var fy := int(room.get("floor_y", (room.lo as Vector3i).y)) - o.y
	for z in range(lo.z + 4, hi.z - 4, 8):
		for x in range(lo.x + 4, hi.x - 4, 8):
			for dy in range(-6, 24):
				var c := Vector3i(x, fy + dy, z)
				if reach.has(c):
					var r := INF
					for q in 4:
						r = minf(r, DungeonBestiary.roof_over(built.volume as VoxelVolume, c, float(q) * PI * 0.5, 1.0))
					out.append(r)
					break
	return out


static func share(roofs: PackedFloat32Array, high: float) -> int:
	var n := 0
	for r in roofs:
		n += int(r >= high + GAP)
	return roundi(100.0 * n / maxf(1.0, roofs.size()))


func _run() -> void:
	print("== test_lord_rooms ==")
	var tops: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string(DataRoot.path("dungeons/db/lord_tops.json"))) as Dictionary).tops
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	SiteDungeonBuilder.species_family("")
	var halls: Array = []
	var of := {}
	for def: Dictionary in DbBossBook.data().get("bosses", []):
		var body := String(def.get("body", "boss_" + String(def.id)))
		if tops.has(body):
			for kind: Variant in def.get("kinds", []):
				of.get_or_add(body, []).append(String(kind))
				if not halls.any(func(h: Array) -> bool: return h[0] == String(kind)):
					for tier: int in TIERS:
						halls.append([String(kind), tier, SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "roof_%s_%d" % [kind, tier], seed = 4000 + tier * 131, kind = String(kind), tier = tier}), knobs)])
	var got := {}
	var grp := WorkerThreadPool.add_group_task(func(j: int) -> void:
		var r := roofs_of(halls[j][2] as Dictionary)
		_m.lock()
		got[j] = r
		_m.unlock(), halls.size(), 4, true, "lords' rooms")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	for body: String in of:
		var t: Dictionary = tops[body]
		var up := 0.0
		var most := 0.0
		for c: String in t:
			if UPRIGHT.has(c):
				up = maxf(up, float(t[c]))
		for c: String in ["dead", "reel", "signature"]:
			most = maxf(most, float(t.get(c, 0.0)))
		var said := PackedStringArray()
		for j in halls.size():
			if (of[body] as Array).has(halls[j][0]) and not (got[j] as PackedFloat32Array).is_empty():
				said.append("%s%d %d/%d" % [String(halls[j][0]).left(9), halls[j][1], share(got[j], up), share(got[j], maxf(up, most))])
		print("  [FAIL] ROOM %s upright %.2f, falls or reels %.2f: %s" % [body.trim_prefix("boss_"), up, most, ", ".join(said)])
	print("SUMMARY measured (every line above is a measure, marked FAIL so that it is shown)")
	quit(1)
