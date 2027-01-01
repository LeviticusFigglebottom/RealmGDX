extends SceneTree
## How one gets out of a place once its lord is down (SiteWaysOut), and that a journey already begun keeps what it had.
##   WY1  in a journey of country number 5 on every place the planner lays is left as its walk asks: none or a barred door when that is
##        short, its rope when it is long; lint, judge and pacing stand
##   WY2  where he walks there is no rope: no link, no point of one on the built level
##   WY3  a journey begun with 3 or 4 has, place by place, the lord and the way out the build of 31 December 2026 gave it (GOLDEN)
##   WP1  planted: every place its rope again, and WY1 is red;  WP2  planted: the new rule reaches a journey of number 3, and WY3 is red
## godot --headless --path game --script res://world/dungeons/tests/test_site_ways_out.gd [-- --write]

const GOLDEN := "res://world/dungeons/tests/ways_out_kept.json"
const WORLDS := [1, 2, 3, 4, 5, 6]

var _good := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + (" -- " + more if more != "" else ""))
	_good += int(c)
	_bad += int(not c)


static func roster(world: int, country: int) -> Dictionary:
	var plan := RegionDesign.make_plan(world, [], 0, {})
	plan["country_rev"] = country
	return SiteDungeonRoster.from_region_plan(plan, DungeonRoster.resolve_knobs({})).plans_by_site_id


## Who stands in each place and how one leaves it.
static func kept(plans: Dictionary) -> Array:
	var ids: Array = plans.keys()
	ids.sort()
	return ids.map(func(id: String) -> String:
		var p: Dictionary = plans[id]
		var wo: Dictionary = p.mission.get("way_out", {})
		return "%s|%s|%s|%s|%s>%s" % [id, p.kind, DbBossBook.pick(p).get("id", ""), wo.get("type", ""), wo.get("from_room", ""), wo.get("to_room", "")])


func _faults(plans: Dictionary) -> Array:
	var v: Array = []
	for id: String in plans:
		var p: Dictionary = plans[id]
		if String(p.get("preset", "")) != "":
			continue
		for x: Variant in SiteWaysOut.check(p) + SiteJudge.check(p) + SiteDungeonLint.lint(p).get("violations", []) + SitePacing.pace(p).get("missing", []):
			v.append([id, x])
	return v


func _run() -> void:
	if OS.get_cmdline_user_args().has("--write"):
		var g := {}
		for c: int in [3, 4]:
			for w: int in WORLDS:
				g["%d/%d" % [c, w]] = kept(roster(w, c))
		var f := FileAccess.open(GOLDEN, FileAccess.WRITE)
		f.store_string(JSON.stringify(g, " ") + "\n")
		print("WRITTEN ", g.size())
		quit(0)
		return
	var faults: Array = []
	var count := {}
	var bare: Dictionary = {}
	for w: int in WORLDS:
		var now := roster(w, SiteWaysOut.FROM)
		faults.append_array(_faults(now))
		for id: String in now:
			var p: Dictionary = now[id]
			if String(p.get("preset", "")) == "":
				var type := String(p.mission.way_out.type)
				var k := type if type in ["none", "barred", "bar"] else "its own"
				count[k] = int(count.get(k, 0)) + 1
				if k == "none" and bare.size() < 4 and not bare.has(p.kind):
					bare[p.kind] = p
	_ok(faults.is_empty() and count.size() > 1, "WY1 every place is left as its walk asks: %s" % str(count), str(faults).left(700))
	var hangs: Array = []
	for kind: String in bare:
		var p2: Dictionary = bare[kind]
		var lv := int(p2.mission.boss.level)
		var b := SiteDungeonBuilder.build_level(p2, lv)
		var links: Array = (p2.links as Array).map(func(l: Dictionary) -> String: return String(l.id))
		for pid: String in (b.link_points as Dictionary):
			if not links.has(pid.get_slice("@", 0)):
				hangs.append([kind, pid])
		if (p2.links as Array).any(func(l: Dictionary) -> bool: return bool(l.get("shortcut", false))):
			hangs.append([kind, "a link"])
	_ok(hangs.is_empty() and bare.size() > 1, "WY2 where he walks no rope hangs (%s)" % ", ".join(PackedStringArray(bare.keys())), str(hangs))
	var was: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(GOLDEN))
	var other: Array = []
	var places := 0
	for key: String in was:
		var have := kept(roster(int(key.get_slice("/", 1)), int(key.get_slice("/", 0))))
		places += have.size()
		for i in maxi(have.size(), (was[key] as Array).size()):
			if i >= have.size() or i >= (was[key] as Array).size() or String(have[i]) != String(was[key][i]):
				other.append([key, have[i] if i < have.size() else "", was[key][i] if i < (was[key] as Array).size() else ""])
	_ok(other.is_empty() and places > 60, "WY3 in a journey begun with 3 or 4 each of %d places has the lord and the way out it had" % places, str(other).left(700))
	SiteWaysOut.planted_rope = true
	var ropes := roster(1, SiteWaysOut.FROM)
	SiteWaysOut.planted_rope = false
	for id3: String in ropes:
		ropes[id3]["ways_out"] = true
	_ok(_faults(ropes).any(func(x: Array) -> bool: return String(x[1]).begins_with("ROPE_FOR_NOTHING")), "WP1 planted: every place its rope again, and WY1 is red")
	_ok(kept(roster(1, SiteWaysOut.FROM)) != Array(was["3/1"]), "WP2 planted: the new rule in a journey of number 3, and WY3 is red")
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)
