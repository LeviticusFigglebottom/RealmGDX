extends SceneTree
## The kinds of place are dealt in a new world (KindDeal). WORLDS worlds, twelve mouths each:
##   KD1  a kind that stands twice stood on ground that leaves no choice, or nothing else the ground allows was left
##   KD2  whoever was given another kind has one his ground allows, at his tier, and the place keeps every rule (SiteDungeonLint, SiteJudge)
##   KD3  the mouth says what lies below: SiteMouths.heads and the plans name the same kind for every place
##   KD4  journeys of the countries 0 to 4 stay to the digest
##   KD5  more kinds stand in the worlds than before; the kinds that stand in none are named: GROUNDLESS and no other
##   KD6  planted: with the mouths not asked, mouth and hall contradict each other
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_kind_deal.gd [-- --worlds=N]

const WORLDS := 12
const GROUNDLESS := ["lava_depth", "sewer", "siege_tunnel", "ziggurat"]      # theme-lint: ok (ids of kinds: no ground of theirs comes up; WORLDGEN)

var fails := 0
var passes := 0


func _initialize() -> void:
	create_timer(1200.0).timeout.connect(func() -> void:
		print("  [FAIL] watchdog: past 1200 s")
		quit(2))
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


static func plan_of(world: int, country: int) -> Dictionary:
	var plan := RegionDesign.make_plan(world, [], 0, {})
	plan["country_rev"] = country
	return plan


static func heads(plan: Dictionary) -> Dictionary:
	return SiteMouths.heads(plan, DungeonRoster.plan(plan.sites, int(plan.seed), DungeonRoster.resolve_knobs({}), DungeonRoster.load_kinds()))


static func counted(r: Dictionary) -> Dictionary:
	var out := {}
	for id: String in r.plans_by_site_id:
		var k := String((r.plans_by_site_id[id] as Dictionary).kind)
		out[k] = int(out.get(k, 0)) + 1
	return out


func _run() -> void:
	var n := WORLDS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--worlds="):
			n = a.get_slice("=", 1).to_int()
	var knobs := DungeonRoster.resolve_knobs({})
	var twice: Array = []
	var wrong: Array = []
	var apart: Array = []
	var moved: Array = []
	var kinds := [{}, {}]
	var given := 0
	var caught := 0
	for w in range(1, n + 1):
		var plan := plan_of(w, KindDeal.FROM)
		var now := SiteDungeonRoster.from_region_plan(plan, knobs)
		KindDeal.planted_nobody = true
		var was := SiteDungeonRoster.from_region_plan(plan, knobs)
		var old_heads := heads(plan)
		KindDeal.planted_nobody = false
		var new_heads := heads(plan)
		var c := counted(now)
		for k: String in c:
			kinds[1][k] = int(kinds[1].get(k, 0)) + int(c[k])
		var c0 := counted(was)
		for k: String in c0:
			kinds[0][k] = int(kinds[0].get(k, 0)) + int(c0[k])
		for id: String in now.plans_by_site_id:
			var p: Dictionary = now.plans_by_site_id[id]
			var rec: Dictionary = now.records_by_site_id[id]
			if String((new_heads.get(id, {}) as Dictionary).get("kind", "")) != String(p.kind):
				apart.append("world %d %s: the mouth says %s, below is %s" % [w, id, (new_heads.get(id, {}) as Dictionary).get("kind", "-"), p.kind])
			caught += int(String((old_heads.get(id, {}) as Dictionary).get("kind", "")) != String(p.kind))
			if String(p.get("preset", "")) != "" or String(rec.get("lord", "")) != "":
				continue
			var may := KindDeal.allowed(rec)
			if int(c[p.kind]) > 1 and may.size() > 1 and may.keys().any(func(k: String) -> bool: return not c.has(k)):
				twice.append("world %d %s %s, and %s stood nowhere" % [w, id, p.kind, str(may.keys().filter(func(k: String) -> bool: return not c.has(k)))])
			if String(p.kind) != String((was.plans_by_site_id[id] as Dictionary).kind):
				given += 1
				var why: Array = SiteDungeonLint.lint(p, SiteDungeonPlanner.rules()).violations + SiteJudge.check(p)
				if not may.has(String(p.kind)) or not why.is_empty():
					wrong.append("world %d %s %s: %s" % [w, id, p.kind, str(why.slice(0, 2))])
		if w <= 3:
			for country in KindDeal.FROM:
				var old := plan_of(w, country)
				var a1 := SiteDungeonRoster.from_region_plan(old, knobs)
				KindDeal.planted_nobody = true
				var a2 := SiteDungeonRoster.from_region_plan(old, knobs)
				KindDeal.planted_nobody = false
				if String(a1.digest) != String(a2.digest):
					moved.append("world %d country %d" % [w, country])
	print("  before %s" % str(kinds[0]))
	print("  now    %s" % str(kinds[1]))
	var none: Array = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys().filter(func(k: String) -> bool: return not kinds[1].has(k))
	none.sort()
	_ok(twice.is_empty(), "KD1 no kind stands twice where the ground allows one that stands nowhere", str(twice.slice(0, 4)))
	_ok(wrong.is_empty() and given > 0, "KD2 %d places have another kind than they drew: one their ground allows, and every rule is kept" % given, str(wrong.slice(0, 4)))
	_ok(apart.is_empty(), "KD3 every mouth says what lies below", str(apart.slice(0, 4)))
	_ok(moved.is_empty(), "KD4 no older journey changes", str(moved))
	if n >= WORLDS:
		_ok(kinds[1].size() > kinds[0].size() and none == GROUNDLESS, "KD5 %d kinds stand in %d worlds, %d did; in none: %s" % [kinds[1].size(), n, kinds[0].size(), str(none)])
	_ok(caught > 0, "KD6 planted: with the mouths not asked %d of them speak of another place" % caught)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
