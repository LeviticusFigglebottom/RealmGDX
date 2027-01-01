extends SceneTree
## No two places of one country alike (SiteDeal), over WORLDS countries of number 5.
##   SD1  no lord is met more than MOST times in a country, but where a kind of place has no other, and no kind more than it must
##   SD2  who was dealt is who stands there: picked, with a body of his, his own ending to choose; lint, judge and pacing stand
##   SD3  the mouth and what lies below it are one: SiteMouths.heads gives the kind the place has
##   SD4  a country of number 4 is dealt nothing
##   SD5  no two places of a country share lord and moment and ending; how many share a great room is said
##   SD6  the great room dealt is built: its own blueprint, the line of it told there, and what befell the place in its history
##   SD7  what there is for a country of 40: lords times great rooms of each kind, the poorest kind last
##   SP2  planted: nothing is dealt, and SD5 is red
##   SP1  planted: nothing is dealt, and SD1 is red
## godot --headless --path game --script res://world/dungeons/tests/test_site_deal.gd

const SiteDeal := preload("res://world/dungeons/site/site_deal.gd")
const Ways := preload("res://world/dungeons/tests/test_site_ways_out.gd")
const WORLDS := [1, 2, 7]
const MOST := 3

var _good := 0
var _bad := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(c: bool, what: String, more := "") -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what + (" -- " + more if more != "" else ""))
	_good += int(c)
	_bad += int(not c)


static func lords(plans: Dictionary) -> Dictionary:
	var n := {}
	for p: Dictionary in plans.values():
		var id := String(DbBossBook.pick(p).get("id", ""))
		n[id] = int(n.get(id, 0)) + 1
	return n


## [what, how many] of what two places of a country tell alike.
static func alike(plans: Dictionary) -> Array:
	var n := {}
	for p: Dictionary in plans.values():
		var t := SiteDeal.tells(p)
		n[t] = int(n.get(t, 0)) + 1
	return n.keys().filter(func(t: String) -> bool: return int(n[t]) > 1).map(func(t: String) -> Array: return [t, n[t]])


static func too_often(plans: Dictionary) -> Array:
	var out: Array = []
	var n := lords(plans)
	var places := plans.values()
	for id: String in n:
		if int(n[id]) <= MOST:
			continue
		# (of those who have no other lord, as many as there are)
		var alone := places.filter(func(p: Dictionary) -> bool: return SiteDeal.who_may(String(p.kind)).size() < 2 and String(DbBossBook.pick(p).get("id", "")) == id).size()
		if int(n[id]) > maxi(MOST, alone):
			out.append("%s %d" % [id, n[id]])
	return out


func _run() -> void:
	RegionSwitch.play(RegionSwitch.TOWNED)
	var bad: Array = []
	var often: Array = []
	var other: Array = []
	var dealt := 0
	var same: Array = []
	var unbuilt: Array = []
	var built := 0
	for w: int in WORLDS:
		var plans := Ways.roster(w, RegionSwitch.TOWNED)
		often.append_array(too_often(plans))
		var rp := RegionDesign.make_plan(w, [], 0, {})
		rp["country_rev"] = RegionSwitch.TOWNED
		var heads := SiteMouths.heads(rp, DungeonRoster.plan(rp.sites, int(rp.get("seed", 0)), DungeonRoster.resolve_knobs({}), DungeonRoster.load_kinds()))
		var was_same := alike(plans)
		same.append_array(was_same)
		var greats := {}
		for id: String in plans:
			var p: Dictionary = plans[id]
			var g: Dictionary = p.mission.get("great", {})
			if not g.is_empty():
				greats[g.purpose] = int(greats.get(g.purpose, 0)) + 1
				var li := SiteMission._lvl(String(g.room))
				var f: Dictionary = SiteFurnish.level(p, li).get(String(g.room), {})
				var line := SiteJudge.moment_line({plan = p, level = li}, String(g.room))
				var bp := String(f.get("blueprint", ""))
				built += 1
				if String(f.get("purpose", "")) != String(g.purpose) or String(f.get("kind", "")) != String(g.of) or bp == "" or String(f.get("fit", "")) == "under" \
						or line != String(((SiteJudge.data().greats as Dictionary).get(String(g.purpose), {}) as Dictionary).get("line", "-")) or String(g.why) != "" and not SiteDungeonStory.era_lines(p).has(String(g.why)):
					unbuilt.append([w, id, p.kind, g, bp, f.get("fit", ""), f.get("purpose", ""), line.left(30)])
			if String((heads.get(id, {}) as Dictionary).get("kind", "")) != String(p.kind):
				other.append([w, id, heads.get(id, {}), p.kind])
			var who := String((p.mission.get("boss", {}) as Dictionary).get("deal", ""))
			if who == "":
				continue
			dealt += 1
			var def := DbBossBook.pick(p)
			if String(def.get("id", "")) != who or not (def.bodies as Array).has(String(DbBossBook.boss_pack(p).get("species", ""))) or String((p.mission.get("choice", {}) as Dictionary).get("boss", "")) != who:
				bad.append([w, id, p.kind, who, def.get("id", ""), DbBossBook.boss_pack(p).get("species", "")])
			for x: Variant in SiteJudge.check(p) + SiteDungeonLint.lint(p).get("violations", []) + SitePacing.pace(p).get("missing", []):
				bad.append([w, id, p.kind, who, x])
		print("    country %d: %d places, lords %s" % [w, plans.size(), lords(plans)])
		print("    country %d: %d great rooms in %d kinds; more than once %s; told alike %s" % [w, plans.values().filter(func(p: Dictionary) -> bool: return p.mission.has("great")).size(), greats.size(),
			greats.keys().filter(func(r: String) -> bool: return int(greats[r]) > 1), was_same])
	_ok(often.is_empty(), "SD1 no lord is met more than %d times in a country" % MOST, str(often))
	_ok(bad.is_empty() and dealt > 10, "SD2 %d places have a lord of their own dealt, and he stands there" % dealt, str(bad).left(900))
	_ok(other.is_empty(), "SD3 the mouth is that of the place below", str(other).left(600))
	_ok(Ways.roster(1, 4).values().all(func(p: Dictionary) -> bool: return not (p.mission.get("boss", {}) as Dictionary).has("deal")), "SD4 an older country is dealt nothing")
	_ok(same.is_empty(), "SD5 no two places of a country share lord, moment and ending", str(same).left(900))
	_ok(unbuilt.is_empty() and built > 30, "SD6 %d great rooms are built as they were dealt, and told" % built, str(unbuilt).left(900))
	var sets: Array = []
	for k: String in SiteDungeonPlanner.theme_kinds().kinds:
		sets.append([SiteDeal.who_may(k).size() * SiteDeal.greats_of(k).size(), k, SiteDeal.who_may(k).size(), SiteDeal.greats_of(k).size()])
	sets.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]) or int(a[0]) == int(b[0]) and String(a[1]) < String(b[1]))
	var all: int = sets.reduce(func(n: int, s: Array) -> int: return n + int(s[0]), 0)
	_ok(int(sets[-1][0]) >= 2, "SD7 %d different sets of lord and great room; [sets, kind, lords, rooms]" % all, str(sets))
	SiteDeal.planted_alike = true
	var was_alike: Array = []
	for w: int in WORLDS:
		was_alike.append_array(alike(Ways.roster(w, RegionSwitch.TOWNED)))
	_ok(not was_alike.is_empty(), "SP2 planted: nothing is dealt, and SD5 is red", str(was_alike).left(300))
	var was: Array = []
	for w: int in WORLDS:
		was.append_array(too_often(Ways.roster(w, RegionSwitch.TOWNED)))
	SiteDeal.planted_alike = false
	_ok(not was.is_empty(), "SP1 planted: nothing is dealt, and SD1 is red", str(was))
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)
