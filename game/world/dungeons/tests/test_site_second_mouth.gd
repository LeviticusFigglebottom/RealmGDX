extends SceneTree
## The way out of a dungeon that ends in the country (ValleySecondMouth, SiteSecondMouth), in countries as journeys begin them.
##   SO1  every spot the country gives has its piece, and its dungeon's way out goes up there; asked twice, nothing more happens
##   SO2  on the built level the lord's room has the foot of it and the first hall no other end
##   SO3  nobody gets in by it: no mouth is in reach of the spot, and on no side does the piece let a man through to its dark
##   SO4  it is no way before the lord is down, and its words say where he is
##   SO5  which places ask for one: the long ones and the composed barrows, not the short and not the barred
##   SP1  planted: the country has its hole and the rope still ends in the first hall, and SO1 and SO2 are red
## godot --headless --path game --script res://world/dungeons/tests/test_site_second_mouth.gd

const JC := preload("res://world/settlement/tools/journey_country.gd")

var _good := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + (" -- " + more if more != "" else ""))
	_good += int(c)
	_bad += int(not c)


static func up_links(plan: Dictionary) -> Array:
	return (plan.get("links", []) as Array).filter(func(l: Dictionary) -> bool: return l.has("up"))


static func faults(d: RegionDesign, roster: Dictionary) -> Array:
	var v: Array = []
	ValleySecondMouth.mark(roster, d)
	ValleySecondMouth.mark(roster, d)
	for row: Dictionary in d.second_mouths:
		var site := (d.sites.filter(func(s: Dictionary) -> bool: return String(s["id"]) == "second_%s" % row["site"]) as Array)
		if site.size() != 1 or ((site[0] as Dictionary)["parts"] as Array).size() != 1:
			v.append("%s: nothing stands there" % row["site"])
		var plan: Dictionary = (roster.plans_by_site_id as Dictionary).get(String(row["site"]), {})
		if plan.is_empty():
			v.append("%s: no dungeon" % row["site"])
			continue
		var up := up_links(plan)
		var short := (plan.links as Array).filter(func(l: Dictionary) -> bool: return bool(l.get("shortcut", false)))
		if up.size() != 1 or short.size() != 1 or String(up[0].up) != String(row["kind"]) or String(up[0].from_room) != String((plan.mission.boss as Dictionary).room):
			v.append("%s: %d ways up of %d ways out" % [row["site"], up.size(), short.size()])
	return v


static func ends(plan: Dictionary) -> Array:
	var v: Array = []
	var lk: Dictionary = {}
	for l: Dictionary in plan.links:
		if bool(l.get("shortcut", false)):
			lk = l
	for L: int in (plan.levels as Array).size():
		var pts: Dictionary = SiteDungeonBuilder.build_level(plan, L).get("link_points", {})
		var foot := L == int(lk.from_level)
		if pts.has(String(lk.id)) != foot:
			v.append("level %d: foot %s" % [L, pts.has(String(lk.id))])
		if pts.has(String(lk.id) + "@to"):
			v.append("level %d: another end" % L)
	return v


## Cells of 1/16 m: may a body 0.5 m wide and 0.9 m high (he crawls) go from before the piece into its dark?
static func open_to_a_man(kind: String, sd: int) -> bool:
	var vol := SiteSecondMouth.grow({"way": kind, "seed": sd})
	var sz := vol.get_size()
	var fits := func(x: int, y: int, z: int) -> bool:
		for dy in 14:
			for dz in 8:
				for dx in 8:
					if x + dx >= 0 and z + dz >= 0 and x + dx < sz.x and z + dz < sz.z and y + dy < sz.y and vol.get_voxel(x + dx, y + dy, z + dz) != 0:
						return false
		return true
	var goal: Vector3i = SiteSecondMouth.dark(kind)
	var seen := {}
	var todo: Array[Vector3i] = [Vector3i(sz.x / 2 - 4, SiteSecondMouth.SUNK + 22, sz.z - 9)]
	while not todo.is_empty():
		var c: Vector3i = todo.pop_back()
		if seen.has(c) or c.x < 0 or c.z < 0 or c.x + 8 > sz.x or c.z + 8 > sz.z or c.y < 2 or c.y + 14 > sz.y or not fits.call(c.x, c.y, c.z):
			continue
		seen[c] = true
		if absi(c.x + 4 - goal.x) < 8 and absi(c.z + 4 - goal.z) < 8 and c.y <= goal.y:
			return true
		for n: Vector3i in [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]:
			todo.append(c + n * 2)
	return false


func _run() -> void:
	var bad: Array = []
	var loose: Array = []
	var near: Array = []
	var n := {"hole": 0, "shaft": 0}
	var some: Array = []
	var first: RegionDesign = null
	for a: Array in [[1, "old_empire"], [2, "frontier_colonies"], [1, "dark_age"]]:
		var d := JC.lay(a[0], a[1], RegionSwitch.TOWNED)
		if first == null and not d.second_mouths.is_empty():
			first = d
		var roster := SiteDungeonRoster.from_region_plan(d.plan, DungeonRoster.resolve_knobs({}))
		bad.append_array(faults(d, roster))
		for row: Dictionary in d.second_mouths:
			n[String(row["kind"])] += 1
			var at: Vector2 = row["pos"]
			if not SettlementEntrances.nearest(d.entrances, Vector3(at.x, float(row["y"]), at.y)).is_empty():
				near.append(row["site"])
			if some.size() < 4:
				some.append(roster.plans_by_site_id[String(row["site"])])
				for x: String in ends(some[-1]):
					loose.append("%s %s" % [row["site"], x])
	_ok(bad.is_empty() and int(n.hole) + int(n.shaft) > 2, "SO1 %d holes and %d shafts, each with its piece and its way up" % [n.hole, n.shaft], "; ".join(PackedStringArray(bad.slice(0, 9))))
	_ok(loose.is_empty(), "SO2 in %d of them built, the foot is in the lord's room and there is no other end" % some.size(), "; ".join(PackedStringArray(loose)))
	var open: Array = []
	for k: String in ["hole", "shaft"]:
		for sd in 3:
			if open_to_a_man(k, sd):
				open.append("%s %d" % [k, sd])
	_ok(near.is_empty() and open.is_empty(), "SO3 nobody gets in by it", "mouths in reach %s, pieces open %s" % [near, open])
	var words: Array = []
	for k: String in ["hole", "shaft"]:
		var s := ValleySecondMouth.said(k, Vector3.ZERO, Vector3(0, 0, -15), true)
		if s.contains("{") or not s.contains("20") or not s.contains(HorseStock.dir_word(Vector3.ZERO, Vector3(0, 0, -15))) or ValleySecondMouth.prompt(k) == "":
			words.append(s)
	_ok(words.is_empty(), "SO4 its words say how far the way in is, and where", str(words))
	var want := {"a short mine": [{kind = "mine", size = "hold"}, ""], "a long mine": [{kind = "mine", size = "delve"}, "mine"], "a long crypt with its bar": [{kind = "crypt", size = "delve"}, ""], "a composed barrow": [{kind = "barrow", size = "hold", made = "made_x_1"}, "barrow"]}
	var other := want.keys().filter(func(k2: String) -> bool: return SiteSecondMouth.below(want[k2][0]) != want[k2][1])
	_ok(other.is_empty(), "SO5 the country is asked for one where the walk back is long, and not where it is short or barred", str(other))
	ValleySecondMouth.planted_lost = true
	var d2 := first
	var r2 := SiteDungeonRoster.from_region_plan(d2.plan, DungeonRoster.resolve_knobs({}))
	var f := faults(d2, r2)
	ValleySecondMouth.planted_lost = false
	_ok(not d2.second_mouths.is_empty() and f.size() >= d2.second_mouths.size(), "SP1 planted: the rope still ends in the first hall, and every place is named (%d)" % f.size())
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(int(_bad > 0))
