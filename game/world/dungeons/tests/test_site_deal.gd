extends SceneTree
## No two places of one country alike (SiteDeal), over WORLDS countries of number 5.
##   SD1  no lord is met more than MOST times in a country, but where a kind of place has no other, and no kind more than it must
##   SD2  who was dealt is who stands there: picked, with a body of his, his own ending to choose; lint, judge and pacing stand
##   SD3  the mouth and what lies below it are one: SiteMouths.heads gives the kind the place has
##   SD4  a country of number 4 is dealt nothing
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
	for w: int in WORLDS:
		var plans := Ways.roster(w, RegionSwitch.TOWNED)
		often.append_array(too_often(plans))
		var rp := RegionDesign.make_plan(w, [], 0, {})
		rp["country_rev"] = RegionSwitch.TOWNED
		var heads := SiteMouths.heads(rp, DungeonRoster.plan(rp.sites, int(rp.get("seed", 0)), DungeonRoster.resolve_knobs({}), DungeonRoster.load_kinds()))
		for id: String in plans:
			var p: Dictionary = plans[id]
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
	_ok(often.is_empty(), "SD1 no lord is met more than %d times in a country" % MOST, str(often))
	_ok(bad.is_empty() and dealt > 10, "SD2 %d places have a lord of their own dealt, and he stands there" % dealt, str(bad).left(900))
	_ok(other.is_empty(), "SD3 the mouth is that of the place below", str(other).left(600))
	_ok(Ways.roster(1, 4).values().all(func(p: Dictionary) -> bool: return not (p.mission.get("boss", {}) as Dictionary).has("deal")), "SD4 an older country is dealt nothing")
	SiteDeal.planted_alike = true
	var was: Array = []
	for w: int in WORLDS:
		was.append_array(too_often(Ways.roster(w, RegionSwitch.TOWNED)))
	SiteDeal.planted_alike = false
	_ok(not was.is_empty(), "SP1 planted: nothing is dealt, and SD1 is red", str(was))
	print("SUMMARY: %d PASS, %d FAIL" % [_good, _bad])
	quit(1 if _bad > 0 else 0)
