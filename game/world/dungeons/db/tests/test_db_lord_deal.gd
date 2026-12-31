extends SceneTree
## No lord lives twice in a new world while another may (LordDeal). WORLDS worlds, their places nearest to the start first:
##   LD1  whoever is met a second time is one for whom nobody else was left who may live there
##   LD2  who was sent to a place is the one fought there, by his own card, with a way of his own to end it, and the place keeps every rule
##        (SiteDungeonLint, SiteJudge)
##   LD3  no journey of the countries 0 to 2 is asked, and in a new one every other place comes out as it did, to the digest
##   LD4  GONE of the changed places are built and gone through in their voxels, lock by lock, to him
##   LD5  planted: without the rule the lords come back
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_deal.gd [-- --worlds=N]

const Play := preload("res://world/dungeons/tests/test_site_dungeon_play.gd")
const WORLDS := 12
const GONE := 5

var fails := 0
var passes := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ((" -- " + more) if more != "" else ""))
	passes += int(c)
	fails += int(not c)


static func roster(world: int, country: int) -> Dictionary:
	var plan := RegionDesign.make_plan(world, [], 0, {})
	plan["country_rev"] = country
	return SiteDungeonRoster.from_region_plan(plan, DungeonRoster.resolve_knobs({}))


static func lord(p: Dictionary) -> String:
	return String(DbBossBook.pick(p).get("id", ""))


func _run() -> void:
	var n := WORLDS
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--worlds="):
			n = int(a.get_slice("=", 1))
	var idle: Array = []
	var wrong: Array = []
	var moved: Array = []
	var shut: Array = []
	var sent := 0
	var gone := 0
	var twice := [0, 0]
	for w in range(1, n + 1):
		var now := roster(w, LordDeal.FROM)
		LordDeal.planted_nobody = true
		var was := roster(w, LordDeal.FROM)
		LordDeal.planted_nobody = false
		var here := {}
		for id: String in now.plans_by_site_id:
			var l := lord(now.plans_by_site_id[id])
			(here.get_or_add(l, []) as Array).append(id)
		var had := {}
		for id2: String in was.plans_by_site_id:
			var l2 := lord(was.plans_by_site_id[id2])
			had[l2] = int(had.get(l2, 0)) + 1
		twice[0] += had.values().reduce(func(s: int, k: int) -> int: return s + k - 1, 0)
		for l3: String in here:
			twice[1] += (here[l3] as Array).size() - 1
			if (here[l3] as Array).size() < 2 or l3 == "":
				continue
			for id3: String in (here[l3] as Array):      # of those who are met twice all but one must have had nobody else
				var p3: Dictionary = now.plans_by_site_id[id3]
				var left := LordDeal.others(String(p3.kind)).filter(func(x: String) -> bool: return not here.has(x))
				if not left.is_empty() and String(p3.get("preset", "")) == "" and LordDeal.own_of(String(p3.kind)) == l3 and id3 != String(here[l3][0]) and not p3.has("other_lord") and _drawn(here[l3], now) > 1:
					idle.append("world %d %s %s: %s, and %s was free" % [w, id3, p3.kind, l3, str(left)])
		for id4: String in now.plans_by_site_id:
			var p4: Dictionary = now.plans_by_site_id[id4]
			if not p4.has("other_lord"):
				if String(p4.digest) != String((was.plans_by_site_id[id4] as Dictionary).digest):
					moved.append("world %d %s" % [w, id4])
				continue
			sent += 1
			var c := DbBossBook.card(p4, now.near_by_site_id.get(id4, {}))
			var ch: Dictionary = (p4.mission as Dictionary).get("choice", {})
			var ends: Array = (DbBossBook.def_of(String(p4.other_lord)).get("endings", []) as Array).map(func(e: Dictionary) -> String: return String(e.id))
			var why: Array = SiteDungeonLint.lint(p4, SiteDungeonPlanner.rules()).violations + SiteJudge.check(p4)
			if lord(p4) != String(p4.other_lord) or String(c.get("id", "")) != String(p4.other_lord) or String(ch.get("boss", "")) != String(p4.other_lord) or not ends.has(String(ch.get("ending", ""))) or not why.is_empty():
				wrong.append("world %d %s %s wants %s, has %s, choice %s %s" % [w, id4, p4.kind, p4.other_lord, lord(p4), str(ch), str(why.slice(0, 2))])
			elif gone < GONE and w % 2 == 1:
				gone += 1
				var walked := Play.play(p4.duplicate(true))
				if not bool(walked.ok):
					shut.append("world %d %s %s: %s" % [w, id4, p4.kind, walked.why])
		if w <= 3:
			for country in LordDeal.FROM:
				var a1 := roster(w, country)
				LordDeal.planted_nobody = true
				var a2 := roster(w, country)
				LordDeal.planted_nobody = false
				if String(a1.digest) != String(a2.digest):
					moved.append("world %d country %d" % [w, country])
	_ok(idle.is_empty() and twice[1] < twice[0], "LD1 in %d worlds %d lords were met again, now %d, and for each of those nobody else was left" % [n, twice[0], twice[1]], str(idle.slice(0, 4)))
	_ok(wrong.is_empty() and sent > 0, "LD2 %d places have another lord: he is there, by his own card and with a way of his own to end it" % sent, str(wrong.slice(0, 4)))
	_ok(moved.is_empty(), "LD3 no older journey and no other place of a new one changes", str(moved.slice(0, 6)))
	_ok(shut.is_empty() and gone > 0, "LD4 %d of them can be gone through in their voxels to him" % gone, str(shut))
	_ok(twice[0] >= n, "LD5 planted: without the rule the lords come back (%d times)" % twice[0])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## How many of these places were drawn (not laid out by hand).
func _drawn(ids: Array, r: Dictionary) -> int:
	return ids.filter(func(id: String) -> bool: return String((r.plans_by_site_id[id] as Dictionary).get("preset", "")) == "").size()
