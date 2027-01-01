extends SceneTree
## Cloud DB play judge (docs/cloud/db/JUDGE.md): every kind of site dungeon, at every size, as a player would judge it.
##   J0 the theme's judge data has a row for each of the 28 kinds (boss, moment, choice, way out, their words), each
##      boss id is in bosses.json and lists the kind, each choice is an ending of that boss
##   J1 28 kinds x 5 sizes (den, hold at tiers 1 and 2, delve, deep delve) x 6 seeds: SiteJudge.check is clean: a way
##      out from the boss room straight to the way in (at most half the way in), a moment in a room of the plan, a
##      choice the plan's boss really offers, the kind's own boss; the plan lint stays clean
##   J2 the way out is short where the whole way back is long: over the delves its mean is 1 room and the mean way
##      back is several times longer
##   J3 no two kinds are more alike in play than SiteJudge.ALIKE_MAX (shape, dwellers, hazards, puzzles, boss, moment,
##      choice, way out; names never count)
##   J4 the pacing's way_out beat is the boss room in every plan (SitePacing reads the judge's shortcut)
##   J5 no line tells of what does not stand there: each plan's moment line names a piece its room really has, or is a smell or a
##      feel of its lord; the kind's promise (what is to happen there) is told nowhere. F6 planted: without the piece it is not said
## Planted faults: F1 a kind whose judge row has no way out fails J1 (NO_WAY_OUT) on every seed; F2 a plan whose way out
## is the long S one-way door fails WAY_OUT_LONG; F3 a kind whose boss has no ending fails NO_CHOICE; F4 a copy of a
## kind with every room renamed is flagged alike (score 1), F4b and still when only its boss, moment, choice and way out
## differ (built parts alike); F5 a plan whose boss body is another kind's fails
## NOT_OWN_BOSS.
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_judge.gd

const SIZES := [["den", 1], ["", 1], ["", 2], ["", 3], ["", 5]]
const SEEDS := 6

var _pass := 0
var _fail := 0


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	call_deferred("_run")


static func plan_of(kind: String, size: String, tier: int, s: int, TH: Dictionary = {}) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = "judge_%s_%d_%d" % [kind, tier, s], seed = 4242 + s * 7919 + tier * 104729,
		kind = kind, tier = tier, biome = ["mixed_forest", "alpine", "fen", "coastal_cliffs", "ashlands", "glacier"][s % 6]})
	if size != "":
		rec["size"] = size
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}), SiteDungeonPlanner.rules(), TH if not TH.is_empty() else SiteDungeonPlanner.theme_kinds())


static func line_of(p: Dictionary) -> String:
	var mo: Dictionary = p.mission.moment
	return SiteJudge.moment_line({plan = p, level = int(mo.level)}, String(mo.room))


## "" when what is told of the moment's room is so.
static func told_untrue(p: Dictionary) -> String:
	var l := line_of(p)
	var mo: Dictionary = p.mission.moment
	if l == "" or l == String((SiteJudge.data().signs as Dictionary).get(String(DbBossBook.pick(p).get("id", "")), "")):
		return ""
	for g: Dictionary in (SiteJudge.data().greats as Dictionary).values():
		if String(g.line) == l:
			var has: Array = (SiteFurnish.level(p, int(mo.level)).get(String(mo.room), {}) as Dictionary).get("props", [])
			return "" if has.any(func(x: Dictionary) -> bool: return String(x.id) == String(g.needs)) else "no %s there" % g.needs
	return l


func _run() -> void:
	print("== test_db_judge ==")
	var TH := SiteDungeonPlanner.theme_kinds()
	var J := SiteJudge.data()
	var kinds: Array = (TH.kinds as Dictionary).keys()
	kinds.sort()
	var bosses := {}
	for b: Variant in DbBossBook.data().get("bosses", []):
		bosses[String((b as Dictionary).id)] = b

	# J0 data
	var bad0: Array = []
	for k: String in kinds:
		var r := SiteJudge.row(k)
		if r.is_empty():
			bad0.append(k + ":no_row")
			continue
		var b: Dictionary = bosses.get(String(r.get("boss", "")), {})
		if b.is_empty() or not (b.get("kinds", []) as Array).has(k):
			bad0.append(k + ":boss")
		var ends := (b.get("endings", []) as Array).map(func(e: Variant) -> String: return String((e as Dictionary).id))
		if not ends.has(String((r.get("choice", {}) as Dictionary).get("ending", ""))):
			bad0.append(k + ":choice")
		for part: String in ["moment", "way_out"]:
			var x: Dictionary = r.get(part, {})
			if String(x.get("type", "")) == "" or String(x.get("line", "")) == "":
				bad0.append(k + ":" + part)
		if not String((r.get("way_out", {}) as Dictionary).get("link", "")) in ["rope", "lift"]:
			bad0.append(k + ":link")
		if String((r.get("way_out", {}) as Dictionary).get("prompt", "")) == "":
			bad0.append(k + ":prompt")
	_ok("J0", kinds.size() == 28 and bad0.is_empty(), "a judge row for each of the 28 kinds, its boss lists the kind and offers the choice", str(bad0))

	# J1 / J2 / J4 over every kind, size and seed
	var bad1: Array = []
	var lint_bad: Array = []
	var pace_bad: Array = []
	var lies: Array = []
	var pieces := 0
	var silent: Array = []
	var bare_great := {}
	var n := 0
	var delve_out := 0.0
	var delve_back := 0.0
	var delve_n := 0
	for k: String in kinds:
		for cfg: Array in SIZES:
			for s in SEEDS:
				var p := plan_of(k, String(cfg[0]), int(cfg[1]), s)
				n += 1
				var v := SiteJudge.check(p)
				var untrue := told_untrue(p)
				if untrue != "":
					lies.append("%s %s t%d s%d: %s" % [k, String(p.get("size", "")), int(cfg[1]), s, untrue])
				elif not String((J.signs as Dictionary).get(String(DbBossBook.pick(p).get("id", "")), "")) in [line_of(p)] and line_of(p) != "":
					pieces += 1
				if line_of(p) == "" and String(p.mission.moment.room) != String(p.mission.boss.room):
					silent.append("%s %s t%d s%d" % [k, String(p.get("size", "")), int(cfg[1]), s])
				var mr: Dictionary = SiteMission.room(p, String(p.mission.moment.room))
				if (J.greats as Dictionary).has(String(mr.get("purpose", ""))) and untrue == "" and line_of(p) != String(J.greats[String(mr.purpose)].line):
					bare_great[String(mr.purpose)] = int(bare_great.get(String(mr.purpose), 0)) + 1
				if not v.is_empty():
					bad1.append("%s %s t%d s%d %s" % [k, String(p.get("size", "")), int(cfg[1]), s, str(v)])
				var li := SiteDungeonLint.lint(p, SiteDungeonPlanner.rules())
				if not bool(li.get("ok", false)):
					lint_bad.append("%s t%d s%d %s" % [k, int(cfg[1]), s, str(li.get("violations", [])).left(160)])
				var pc := SitePacing.pace(p)
				if (pc.beats.way_out as Array).is_empty() or String(pc.beats.way_out[0]) != String(p.mission.boss.room):
					pace_bad.append("%s t%d s%d" % [k, int(cfg[1]), s])
				if String(p.get("size", "")) in ["delve", "deep_delve"]:
					var w := SiteJudge.walks(p)
					delve_out += float(w.out)
					delve_back += float(w.back)
					delve_n += 1
	_ok("J1", bad1.is_empty(), "%d plans (28 kinds x 5 sizes x %d seeds): way out after the boss, moment, choice, own boss" % [n, SEEDS], str(bad1.slice(0, 6)))
	_ok("J5", lies.is_empty() and silent.is_empty() and pieces > 0, "of %d plans none tells of what does not stand there and none is silent but before its lord; %d name a piece of their room; great rooms built without the piece of their line %s" % [n, pieces, str(bare_great)], str(lies.slice(0, 6)) + str(silent.slice(0, 6)) + " %d" % silent.size())
	var g6: Dictionary = (J.greats as Dictionary).horse_burial
	var bare := {props = [{id = "goods"}], purpose = "horse_burial"}
	_ok("F6", SiteJudge.great_line(bare) == "" and SiteJudge.great_line({props = [{id = g6.needs}], purpose = "horse_burial"}) == String(g6.line), "planted: without its piece a great room's line is not said")
	_ok("J1b", lint_bad.is_empty(), "every judged plan lints clean", str(lint_bad.slice(0, 4)))
	var mo := delve_out / maxf(1.0, float(delve_n))
	var mb := delve_back / maxf(1.0, float(delve_n))
	_ok("J2", delve_n > 0 and mo <= 1.0 and mb >= 4.0 * mo, "delves: the way out is %.1f rooms, the whole way back %.1f" % [mo, mb])
	_ok("J4", pace_bad.is_empty(), "the pacing's way_out beat is the boss room", str(pace_bad.slice(0, 4)))

	# J3 alike
	var pairs := SiteJudge.alike_pairs()
	var top := SiteJudge.alike_pairs(0.0)
	var core_top := 0.0
	var core_pair := ""
	for x: Array in top:
		if float(x[4]) > core_top:
			core_top = float(x[4])
			core_pair = "%s~%s" % [x[1], x[2]]
	print("    most alike in all parts: ", top.slice(0, 5).map(func(x: Array) -> String: return "%.2f %s~%s" % [x[0], x[1], x[2]]))
	print("    most alike in built parts: %.2f %s" % [core_top, core_pair])
	_ok("J3", pairs.is_empty(), "no two kinds more alike than %.2f, nor than %.2f in shape, dwellers, hazards and puzzles (most alike: %s %s~%s)" % [SiteJudge.ALIKE_MAX, SiteJudge.CORE_MAX, "%.2f" % float(top[0][0]) if not top.is_empty() else "-", String(top[0][1]) if not top.is_empty() else "", String(top[0][2]) if not top.is_empty() else ""], str(pairs.slice(0, 4)))

	# planted faults
	var J1 := J.duplicate(true)
	(J1.kinds.dragon_roost as Dictionary).erase("way_out")
	var f1 := 0
	for s in SEEDS:
		var p := plan_of("dragon_roost", "", 3, s)
		(p.mission as Dictionary).erase("way_out")
		for lk: Dictionary in p.links:
			lk["shortcut"] = false
		p.mission.shortcut = {}
		SiteJudge.apply(p, J1)
		if SiteJudge.check(p, J1).has("NO_WAY_OUT"):
			f1 += 1
	_ok("F1", f1 == SEEDS, "a kind with no way out after the boss fails the check on every seed (%d/%d)" % [f1, SEEDS])
	var p2 := plan_of("flooded_depth", "", 3, 0)
	p2.links = (p2.links as Array).filter(func(lk: Dictionary) -> bool: return not bool(lk.get("shortcut", false)))
	p2.mission.shortcut = {kind = "oneway", edge = "E_planted"}
	var f2 := SiteJudge.check(p2).any(func(x: Variant) -> bool: return String(x).begins_with("WAY_OUT_LONG"))
	_ok("F2", f2, "a way out that is only S's one-way door far from the boss fails WAY_OUT_LONG")
	var p3 := plan_of("cave", "", 2, 0)
	var p3b := p3.duplicate(true)
	p3b.mission.choice = {type = "", ending = "no_such_ending"}
	_ok("F3", SiteJudge.check(p3b).has("NO_CHOICE"), "a plan whose boss offers no such ending fails NO_CHOICE")
	var TH4 := TH.duplicate(true)
	var clone: Dictionary = (TH4.kinds.barrow as Dictionary).duplicate(true)
	for role: String in (clone.purposes as Dictionary).keys():
		clone.purposes[role] = (clone.purposes[role] as Array).map(func(x: Variant) -> String: return "renamed_" + String(x))
	TH4.kinds["barrow_copy"] = clone
	var J4 := J.duplicate(true)
	J4.kinds["barrow_copy"] = (J4.kinds.barrow as Dictionary).duplicate(true)
	var P := ThemeData.load_json("dungeons/puzzles.json") as Dictionary
	var P4 := P.duplicate(true)
	P4.kind_weights["barrow_copy"] = (P4.kind_weights.barrow as Dictionary).duplicate()
	var r4 := SiteJudge.alike(SiteJudge.fingerprint("barrow", TH4, P4, J4), SiteJudge.fingerprint("barrow_copy", TH4, P4, J4))
	var flagged := SiteJudge.alike_pairs(SiteJudge.ALIKE_MAX, TH4, P4, J4).any(func(x: Array) -> bool: return String(x[2]) == "barrow_copy" or String(x[1]) == "barrow_copy")
	_ok("F4", is_equal_approx(float(r4.score), 1.0) and flagged, "a copy of the barrow with every room renamed is flagged alike (%.2f)" % float(r4.score))
	var J4b := J4.duplicate(true)
	J4b.kinds.barrow_copy = (J4b.kinds.oubliette as Dictionary).duplicate(true)   # another boss, moment, choice and way out
	var r4b := SiteJudge.alike(SiteJudge.fingerprint("barrow", TH4, P4, J4b), SiteJudge.fingerprint("barrow_copy", TH4, P4, J4b))
	var flagged_b := SiteJudge.alike_pairs(SiteJudge.ALIKE_MAX, TH4, P4, J4b).any(func(x: Array) -> bool: return String(x[2]) == "barrow_copy" or String(x[1]) == "barrow_copy")
	_ok("F4b", float(r4b.score) <= SiteJudge.ALIKE_MAX and flagged_b, "the same copy given another boss, moment, choice and way out is still flagged by its built parts (score %.2f, built %.2f)" % [float(r4b.score), float(r4b.core)])
	var p5 := plan_of("dragon_roost", "", 3, 1)
	var pk5 := DbBossBook.boss_pack(p5)
	pk5["species"] = "lich"
	_ok("F5", SiteJudge.check(p5).any(func(x: Variant) -> bool: return String(x).begins_with("NOT_OWN_BOSS")), "a roost whose boss is a lich fails NOT_OWN_BOSS")

	print("test_db_judge: %d passed, %d failed" % [_pass, _fail])
	quit(1 if _fail > 0 else 0)
