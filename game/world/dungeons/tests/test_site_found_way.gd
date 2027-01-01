extends SceneTree
## The other way into a dungeon that somebody finds (SiteFoundWay), over the dungeons of whole countries.
##   FW1  every place that may have one has a room for it: past a pack of guards, two rooms or more from the way in, not at the lord's door
##   FW2  a man without a key, who searches no wall, comes to that room by the front as well: no lock and no barred door is passed by it
##        (asked of SiteDungeonLint.solve, which knows nothing of how the room was picked)
##   FW3  on the built level the foot of its rope is there, and from it he walks to the level's other ways
##   FW4  the pieces: each grown three times, no two of a kind alike, something black behind him, his own place left free
##   FW5  its words: what the key says, what he is told below and above, and no brace left open
##   FP1  planted: a room past a lock, and FW2 names it
##   FP2  planted: the first room, and FW1 names it
## godot --headless --path game --script res://world/dungeons/tests/test_site_found_way.gd -- [--seeds=2] [--pics=DIR]

const JC := preload("res://world/settlement/tools/journey_country.gd")

var _good := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + (" -- " + more if more != "" else ""))
	_good += int(c)
	_bad += int(not c)


static func _free(plan: Dictionary) -> Dictionary:
	var all := {}
	for l: Dictionary in (plan.mission as Dictionary).get("locks", []):
		all[String(l.id)] = true
	return SiteDungeonLint.solve(plan, String(plan.levels[0].entry), all, "", false)


static func near(plan: Dictionary, room: String) -> Array:
	var v: Array = []
	var o: Dictionary = SiteFoundWay.open_rooms(plan).get(room, {n = 0, guards = 0})
	if int(o.n) < 2:
		v.append("FW1 %d rooms from the way in" % int(o.n))
	if int(o.guards) < 1:
		v.append("FW1 no guard passed")
	if room == String((plan.mission.boss as Dictionary).room):
		v.append("FW1 the lord's own room")
	return v


static func past_lock(plan: Dictionary, room: String) -> Array:
	return [] if (_free(plan).reached as Dictionary).has(room) else ["FW2 he cannot come to %s by the front without a key" % room]


func _run() -> void:
	var seeds := 2
	var pics := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = int(a.trim_prefix("--seeds="))
		if a.begins_with("--pics="):
			pics = a.trim_prefix("--pics=")
	var asked := 0
	var none: Array = []
	var bad: Array = []
	var by := {}
	var deep: Array = []
	var built: Array = []
	var walked := 0
	var locked: Dictionary = {}
	for sd in range(1, seeds + 1):
		var era: String = ["old_empire", "frontier_colonies", "dark_age"][sd % 3]
		var d := JC.lay(sd, era, RegionSwitch.TOWNED)
		var roster := SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}))
		for id: String in roster.plans_by_site_id:
			var plan: Dictionary = roster.plans_by_site_id[id]
			var kinds := SiteFoundWay.found_kinds({"kind": plan.kind, "size": String(plan.get("size", SiteSize.band_of_tier(SiteDungeonPlanner.rules(), int(plan.get("tier", 1)))))})
			if kinds.is_empty():
				continue
			asked += 1
			if not SiteFoundWay.lead_in(plan, String(kinds[0])) or not SiteFoundWay.lead_in(plan, String(kinds[0])):
				none.append("%s (%s)" % [id, plan.kind])
				continue
			for k: String in kinds:
				by[k] = int(by.get(k, 0)) + 1
			var lk := SiteFoundWay.link_of(plan)
			var to := String(lk.from_room)
			for x: String in near(plan, to) + past_lock(plan, to):
				bad.append("%s %s %s" % [id, plan.kind, x])
			var far := int(SiteJudge.walks(plan).get("in", 1))
			deep.append("%s %d of %d, level %d" % [plan.kind, int((SiteFoundWay.open_rooms(plan)[to] as Dictionary).n), far, int(lk.from_level) + 1])
			if locked.is_empty() and not ((plan.mission as Dictionary).get("locks", []) as Array).is_empty():
				locked = plan
			if walked < 6:
				walked += 1
				var b: Dictionary = SiteDungeonBuilder.build_level(plan, int(lk.from_level))
				if not (b.link_points as Dictionary).has(SiteFoundWay.LINK):
					built.append("%s no foot" % id)
				var lint: Dictionary = SiteDungeonWalk.lint(b, plan, int(lk.from_level))
				for er: Variant in lint.get("errors", []):
					built.append("%s %s" % [id, str(er)])
	print("     rooms: " + "; ".join(PackedStringArray(deep)))
	print("     could have: %s; no room in %s" % [str(by), str(none)])
	_ok(asked > 4 and none.size() * 5 <= asked, "FW1 %d places asked, %d have a room for it" % [asked, asked - none.size()], "; ".join(PackedStringArray(bad.filter(func(s: String) -> bool: return s.contains("FW1")))))
	_ok(bad.is_empty(), "FW2 none of them passes a lock, a search or a barred door", "; ".join(PackedStringArray(bad)))
	_ok(walked > 2 and built.is_empty(), "FW3 %d levels built with it, and walked" % walked, "; ".join(PackedStringArray(built.slice(0, 6))))
	var odd: Array = []
	for k: String in SiteFoundWay.KINDS:
		var seen := {}
		for sd in 3:
			var vol := SiteFoundWay.grow({"way": k, "seed": sd})
			var sz := vol.get_size()
			seen[vol.content_hash() if vol.has_method(&"content_hash") else hash(SiteSecondMouth.prefab({"spec": {"way": k, "seed": sd}}).col)] = true
			var pal := VoxelPalette.new(&"overworld")
			var black := 0
			for z in range(8, sz.z):
				for x in sz.x:
					for y in range(SiteSecondMouth.SUNK + 1, SiteSecondMouth.SUNK + 30):
						black += int((pal.groups[&"dark"] as Array).has(vol.get_voxel(x, y, z)))
			if black < 120:
				odd.append("%s %d: %d dark" % [k, sd, black])
			var pf := SiteSecondMouth.prefab({"spec": {"way": k, "seed": sd}})
			var most := -INF
			for q: Vector3 in pf.col:
				most = maxf(most, q.z)
			if most > -1.45:
				odd.append("%s %d stands at %.2f m, in his place" % [k, sd, most])
			if pics != "" and pf.mesh is Mesh:
				ResourceSaver.save(pf.mesh, pics.path_join("%s_%d.res" % [k, sd]))
		if seen.size() < 3:
			odd.append("%s: %d of 3 differ" % [k, seen.size()])
	_ok(odd.is_empty(), "FW4 three pieces, three of each", "; ".join(PackedStringArray(odd)))
	var words: Array = []
	for k: String in SiteFoundWay.KINDS:
		var w: Dictionary = ValleySecondMouth.words().get(k, {})
		var s := ValleySecondMouth.said(k, Vector3.ZERO, Vector3(0, 0, -15), false)
		if s.contains("{") or not s.contains("20") or not String(w.get("go", "")).begins_with("[@interact]") or ValleySecondMouth.prompt(k) == "" or String(w.get("down", "")).format({"place": "x"}).contains("{") or String(w.get("down", "")) == "":
			words.append("%s: %s" % [k, s])
	_ok(words.is_empty(), "FW5 its words, below and above", str(words))
	var boss := String((locked.get("mission", {}).get("boss", {}) as Dictionary).get("room", ""))
	_ok(not locked.is_empty() and not past_lock(locked, boss).is_empty(), "FP1 planted: the lord's own room behind his lock is named")
	_ok(not locked.is_empty() and near(locked, String(locked.levels[0].entry)).size() == 2, "FP2 planted: the first room is named")
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(int(_bad > 0))
