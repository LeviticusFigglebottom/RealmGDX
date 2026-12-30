extends SceneTree
## Where the composed places stand in a journey (SiteMade).
##   SM1 a journey of country number 3: in twelve worlds one of each idea at most, a barrow in every one; the mouth's head and the plan
##       behind it name the same place, and the plan is whole (its lint)
##   SM2 no journey before number 3 has any, and every other place of a new one is planned as it was
##   SM3 one called a lord's, or laid out by hand, keeps what it is
##   SM4 a country none of whose mouths leads to a barrow has it at another (INSTEAD), and that mouth is a barrow's
##   P   planted: with nobody placed SM1 fails
## godot --headless --path game --script res://world/dungeons/tests/test_site_made.gd [-- --list]

const SiteMade := preload("res://world/dungeons/site/site_made.gd")

var _good := 0
var _bad := 0


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + ("" if c else " -- " + more))
	_good += int(c)
	_bad += int(not c)


func _initialize() -> void:
	_run.call_deferred()


func _rows(plan: Dictionary) -> Array:
	var roster := DungeonRoster.plan(plan.sites, int(plan.seed), DungeonRoster.resolve_knobs({}), DungeonRoster.load_kinds())
	return SiteDungeonRoster.rows_of(plan, roster)


func _run() -> void:
	var with_barrow := 0
	var twice: Array = []
	var stray: Array = []
	var many := 0
	for s in range(1, 13):
		var plan := RegionDesign.make_plan(s, [], 0, {})
		var rows := _rows(plan)
		SiteMade.choose(rows, plan, 2)
		if rows.any(func(r: Array) -> bool: return (r[0] as Dictionary).has("preset")):
			stray.append(s)
		SiteMade.choose(rows, plan, 3)
		var pos := {}
		for x: Dictionary in plan.sites:
			pos[String(x.id)] = x.get("pos", Vector2.ZERO)
		var got: Array = []
		for r: Array in rows:
			var rec: Dictionary = r[0]
			if String(rec.get("preset", "")) != "":
				got.append(String(rec.preset))
				print("  seed %d: %s at %s (%s), %.0f m from the village, one of %d mouths" % [s, String(rec.preset), String(rec.site_id), String(rec.poi), (pos[String(rec.site_id)] as Vector2).length(), rows.size()])
		many += rows.size()
		with_barrow += int(got.any(func(g: String) -> bool: return g.contains("bearers_fire")))
		for g: String in got:
			if got.count(g) > 1:
				twice.append([s, g])
	_ok(with_barrow == 12 and twice.is_empty(), "SM1 the barrow stands in every one of twelve new worlds, no place twice (%d)" % with_barrow, str(twice))
	_ok(stray.is_empty(), "SM2 none in a journey of an older number", str(stray))
	# where no mouth leads to a barrow (a journey begun among other towns): behind another one, a crypt's first; the others stay away
	var towers := RegionDesign.make_plan(1, [], 0, {})
	var its := _rows(towers)
	for r: Array in its:
		(r[0] as Dictionary)["poi"] = "ruined_tower"
	(its[4][0] as Dictionary)["poi"] = "crypt"
	SiteMade.choose(its, towers, 3)
	var got2: Array = its.filter(func(r: Array) -> bool: return String((r[0] as Dictionary).get("preset", "")) != "").map(func(r: Array) -> String: return "%s %s" % [r[0].poi, r[0].preset])
	_ok(got2.size() == 1 and String(got2[0]).contains("bearers_fire"), "SM1 and where no mouth leads to one it stands behind another", str(got2))

	var P := RegionDesign.make_plan(1, [], 0, {})
	var roster := DungeonRoster.plan(P.sites, 1, DungeonRoster.resolve_knobs({}), DungeonRoster.load_kinds())
	var knobs := DungeonRoster.resolve_knobs({})
	P["country_rev"] = 2
	LordHalls.planted_nobody = true          # (the lords' halls of a new journey change plans of their own: test_db_lord_halls; here only what is made)
	LordHalls.planted_low = true
	var before := SiteDungeonRoster.from_region_plan(P, knobs)
	P["country_rev"] = 3
	var after := SiteDungeonRoster.from_region_plan(P, knobs)
	var heads := SiteMouths.heads(P, roster)
	LordHalls.planted_nobody = false
	LordHalls.planted_low = false
	var other: Array = []
	var apart: Array = []
	var broken: Array = []
	var made := 0
	for sid: String in after.plans_by_site_id:
		var p: Dictionary = after.plans_by_site_id[sid]
		var h: Dictionary = heads.get(sid, {})
		if String(h.get("kind", "")) != String(p.kind) or String(h.get("size", "")) != String(p.size):
			apart.append(sid)
		if String(p.get("preset", "")).begins_with(SiteComposer.HEAD):
			made += 1
			var l := SiteDungeonLint.lint(p)
			if not bool(l.ok):
				broken.append([sid, l])
		elif JSON.stringify(p) != JSON.stringify(before.plans_by_site_id[sid]):
			other.append(sid)
	_ok(made >= 1 and apart.is_empty() and broken.is_empty(), "SM1 %d stand in world 1; the mouth and what lies below are one, each plan whole" % made, str([apart, broken]).left(600))
	_ok(other.is_empty() and (before.plans_by_site_id as Dictionary).size() == (after.plans_by_site_id as Dictionary).size(), "SM2 every other place is planned as it was", str(other))

	var rows3 := _rows(P)
	var hers := {}
	SiteMade.choose(rows3, P, 3)
	for r: Array in rows3:
		if String((r[0] as Dictionary).get("preset", "")).contains("bearers"):
			hers = r[0]
	var rows4 := _rows(P)
	for r: Array in rows4:
		if String((r[0] as Dictionary).site_id) == String(hers.site_id):
			(r[0] as Dictionary)["lord"] = "pillar_troll"
	SiteMade.choose(rows4, P, 3)
	_ok(not rows4.any(func(r: Array) -> bool: return (r[0] as Dictionary).has("lord") and String((r[0] as Dictionary).get("preset", "")) != ""), "SM3 one called a lord's keeps what it is")
	# a real journey's country may have no mouth of its kind (New Journey, seed 1, had two crypts and no barrow)
	var none: Array = []
	for s in range(1, 13):
		var bare := RegionDesign.make_plan(s, [], 0, {})
		bare["sites"] = (bare.sites as Array).filter(func(x: Dictionary) -> bool: return String(x.get("poi", "")) != "barrow")
		var rows6 := _rows(bare)
		LordHalls.choose(rows6, 3, s)
		SiteMade.choose(rows6, bare, 3)
		var hers6: Array = rows6.filter(func(r: Array) -> bool: return String((r[0] as Dictionary).get("preset", "")).contains("bearers_fire"))
		if hers6.size() != 1 or String((hers6[0][0] as Dictionary).get("lord", "")) != "" or bool(((bare.sites as Array).filter(func(x: Dictionary) -> bool: return String(x.id) == String(hers6[0][0].site_id))[0] as Dictionary).get("in_body", false)):
			none.append([s, hers6.size()])
		elif String(SiteMouths.heads(bare, DungeonRoster.plan(bare.sites, s, DungeonRoster.resolve_knobs({}), DungeonRoster.load_kinds())).get(String(hers6[0][0].site_id), {}).get("made", "")) == "":
			none.append([s, "its mouth does not know"])
	_ok(none.is_empty(), "SM4 a country without a barrow of its own has it all the same, beside the lords' halls, and its mouth says so", str(none))

	SiteMade.planted_nobody = true
	var rows5 := _rows(P)
	SiteMade.choose(rows5, P, 3)
	_ok(not rows5.any(func(r: Array) -> bool: return String((r[0] as Dictionary).get("preset", "")) != ""), "P planted: nobody placed is seen")
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_good, _good + _bad, _bad])
	quit(0 if _bad == 0 else 1)
