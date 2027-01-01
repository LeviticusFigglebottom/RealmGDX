extends SceneTree
## No lord lives twice in a new world while another may (LordDeal). WORLDS worlds, their places nearest to the start first:
##   LD1  whoever is met a second time is one for whom nobody else was left who may live there
##   LD2  who was sent to a place is the one fought there, by his own card, with a way of his own to end it, and the place keeps every rule
##        (SiteDungeonLint, SiteJudge)
##   LD3  no journey of the countries 0 to 4 is asked, and in a new one every other place comes out as it did, to the digest
##   LD4  GONE of the changed places are built and gone through in their voxels, lock by lock, to him
##   LD6  the lords nobody can ever meet are named: LATENT and no other
##   LD7  who holds a place is known before it is planned (SiteDungeonPlanner.holder_of), and a place whose kind's own lord is not of its
##        people ends at the lord of those who hold it, where the data has one and he is not met already
##   LD8  in WORLDS worlds every lord a kind has of its own is met at least once, but for SELDOM (the kinds of four stand
##        on no ground that comes up, and the Warden of the vault has no place yet: whoever gets one leaves the list)
##   LD5  planted: without the rule the lords come back
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_lord_deal.gd [-- --worlds=N]

const Play := preload("res://world/dungeons/tests/test_site_dungeon_play.gd")
const WORLDS := 12
const GONE := 5
const LATENT := ["vault_warden"]      # theme-lint: ok (the id of a row; his places are still to be given him)
const SELDOM := ["day_keeper", "ember_wyrm", "rat_king", "sapper_captain", "vault_warden"]      # theme-lint: ok (ids of rows in bosses.json: four whose kind has no ground yet, KindDeal GROUNDLESS, asked of WORLDGEN 1 January; the Warden has no place of his own)

var fails := 0
var passes := 0


func _initialize() -> void:
	create_timer(1200.0).timeout.connect(func() -> void:      # (an error in the middle leaves it standing for ever)
		print("  [FAIL] watchdog: past 1200 s")
		quit(2))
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
	var guess: Array = []
	var held := 0
	var met := {}
	var kinds := {}
	var pois := {}
	for w in range(1, n + 1):
		var now := roster(w, LordDeal.FROM)
		LordDeal.planted_nobody = true
		var was := roster(w, LordDeal.FROM)
		LordDeal.planted_nobody = false
		var here := {}
		for id: String in now.plans_by_site_id:
			var l := lord(now.plans_by_site_id[id])
			(here.get_or_add(l, []) as Array).append(id)
			met[l] = int(met.get(l, 0)) + 1
			var k0 := String((now.plans_by_site_id[id] as Dictionary).kind)
			kinds[k0] = int(kinds.get(k0, 0)) + 1
			var o := String((now.records_by_site_id[id] as Dictionary).get("poi", ""))
			pois[o] = int(pois.get(o, 0)) + 1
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
				if not left.is_empty() and String(p3.get("preset", "")) == "" and id3 != String(here[l3][0]) and String(p3.kind) != LordHalls.HERS and not LordHalls.called(now.records_by_site_id[id3]) and _drawn(here[l3], now) > 1:
					idle.append("world %d %s %s: %s, and %s was free" % [w, id3, p3.kind, l3, str(left)])
		for id4: String in now.plans_by_site_id:
			var p4: Dictionary = now.plans_by_site_id[id4]
			if String(p4.get("preset", "")) == "":
				if SiteDungeonPlanner.holder_of(now.records_by_site_id[id4]) != String(p4.faction):
					guess.append("world %d %s: %s said, %s holds it" % [w, id4, SiteDungeonPlanner.holder_of(now.records_by_site_id[id4]), p4.faction])
				var fit: Array = LordDeal.at_home(String(p4.kind), String(p4.faction))
				if not fit.is_empty() and String(fit[0]) != LordDeal.own_of(String(p4.kind)) and not LordHalls.called(now.records_by_site_id[id4]):
					held += int(fit.has(lord(p4)))
					if not fit.has(lord(p4)) and not here.has(String(fit[0])):
						guess.append("world %d %s %s held by %s ends at %s" % [w, id4, p4.kind, p4.faction, lord(p4)])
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
					var before: Dictionary = Play.play((was.plans_by_site_id[id4] as Dictionary).duplicate(true))      # (is it the other lord that shuts it?)
					print("  shut %s: with its kind's own lord %s %s; locks %s; puzzles %s" % [id4, "open" if bool(before.ok) else "shut too", str(before.why), str((p4.mission as Dictionary).locks),
						str(SiteLive.site(p4).get("puzzles", {})).left(3000)])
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
	_ok(LordDeal.never_met() == LATENT, "LD6 nobody but %s waits in the data and can never be met" % str(LATENT), str(LordDeal.never_met()))
	print("  met %s" % str(met))
	print("  kinds %s" % str(kinds))
	print("  pois %s" % str(pois))
	var unmet: Array = (DbBossBook.data().get("bosses", []) as Array).map(func(b: Dictionary) -> String: return String(b.id)).filter(func(x: String) -> bool: return not met.has(x))
	unmet.sort()
	if n >= WORLDS:
		_ok(unmet == SELDOM, "LD8 in %d worlds every lord is met but %s" % [n, str(SELDOM)], "never met: %s" % str(unmet))
	_ok(guess.is_empty() and held > 0, "LD7 %d places end at the lord of the people who hold them, not at their kind's" % held, str(guess.slice(0, 5)))
	_ok(twice[0] >= n, "LD5 planted: without the rule the lords come back (%d times)" % twice[0])
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


## How many of these places were drawn (not laid out by hand).
func _drawn(ids: Array, r: Dictionary) -> int:
	return ids.filter(func(id: String) -> bool: return String((r.plans_by_site_id[id] as Dictionary).get("preset", "")) == "").size()
