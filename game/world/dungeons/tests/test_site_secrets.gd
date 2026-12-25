extends SceneTree
## Secrets with fair clues (cloud S, brief item 4; docs/cloud/s/SECRETS.md): over plans of all 25 kinds, tiers 1-6
## and many seeds every hidden door has its tell beside it and a second clue away from it, every cache has a tell,
## the shortcut back has its mark, each level has lore that reveals something, the fairness check passes, the
## result is deterministic and the plan digest is untouched. Planted faults: a clue moved behind its own secret, and a
## secret stripped of its clues, are both caught.
## godot --headless --path game --script res://world/dungeons/tests/test_site_secrets.gd [-- --seeds N]

var _pass := 0
var _fail := 0
var SEEDS := 18


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--seeds")
	if i >= 0 and i + 1 < args.size():
		SEEDS = int(args[i + 1])
	call_deferred("_run")


func _rec(kind: String, seed: int, tier: int) -> Dictionary:
	return SiteDungeonRecord.from_dict({site_id = "d%d" % seed, seed = seed, kind = kind, tier = tier, biome = "mixed_forest"})


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== SITE SECRETS ===")
	var lib := RoomBlueprints.library()
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var kinds: Array = (TH.kinds as Dictionary).keys()
	kinds.sort()
	var tot := {secrets = 0, tells = 0, second = 0, rumours = 0, caches = 0, lore = 0, reveals = 0, shortcuts = 0, marks = 0}
	var sample: Dictionary = {}
	var sample_plan: Dictionary = {}
	for kind: String in kinds:
		var unfair := ""
		var missing := ""
		var digest_ok := true
		for s in SEEDS:
			var tier := 1 + (s % 6)
			var p := SiteDungeonPlanner.plan(_rec(kind, 9100 + s * 7717, tier), knobs, RU, TH)
			var dg := String(p.digest)
			var f := SiteFurnish.furnish(p, lib)
			var sec := SiteSecrets.plan_secrets(p, f)
			if String(p.digest) != dg:
				digest_ok = false
			var chk := SiteSecrets.check(p, sec)
			if not bool(chk.ok) and unfair == "":
				unfair = "seed %d tier %d: %s" % [s, tier, str(chk.faults)]
			var ms: Array = (p.mission as Dictionary).get("secrets", [])
			tot.secrets += ms.size()
			for m: Dictionary in ms:
				var has_tell := false
				var has_second := false
				for c: Dictionary in sec.clues:
					if String(c.for_id) == String(m.id):
						if String(c.kind) == "tell":
							has_tell = true
						elif String(c.kind) in ["plan", "rumour"]:
							has_second = true
				if (not has_tell or not has_second) and missing == "":
					missing = "seed %d %s tell=%s second=%s" % [s, m.id, has_tell, has_second]
			for c: Dictionary in sec.clues:
				match String(c.kind):
					"tell": tot.tells += 1
					"plan": tot.second += 1
					"rumour": tot.rumours += 1
			tot.caches += (sec.caches as Array).size()
			tot.lore += (sec.lore as Array).size()
			for l: Dictionary in sec.lore:
				if String(l.reveals) != "":
					tot.reveals += 1
				var tx := String(l.text)
				if tx == "" or tx.contains("  ") or tx.contains(" ,") or tx.contains(" .") or tx.contains("{"):
					tot["bad_text"] = int(tot.get("bad_text", 0)) + 1
					if not tot.has("bad_example"):
						tot["bad_example"] = tx
			if not ((p.mission as Dictionary).get("shortcut", {}) as Dictionary).is_empty():
				tot.shortcuts += 1
			if not (sec.shortcut as Dictionary).is_empty():
				tot.marks += 1
			if sample.is_empty() and ms.size() >= 2 and not (sec.caches as Array).is_empty():
				sample = sec
				sample_plan = p
		_ok("F:%s" % kind, unfair == "", "every secret and cache has a fair clue", unfair)
		_ok("C:%s" % kind, missing == "", "every hidden door has its tell and a second clue", missing)
		_ok("G:%s" % kind, digest_ok, "plan digest untouched")
	print("  totals: %s" % str(tot))
	_ok("L1", tot.lore > 0 and tot.reveals * 2 >= tot.lore, "lore on the levels, at least half of it revealing a secret or cache", "%d/%d" % [tot.reveals, tot.lore])
	_ok("L2", int(tot.get("bad_text", 0)) == 0, "lore lines read whole (no empty word, no unfilled slot)", String(tot.get("bad_example", "")))
	_ok("S1", tot.marks == tot.shortcuts, "every shortcut back has its mark", "%d/%d" % [tot.marks, tot.shortcuts])
	_ok("K1", tot.caches > 0, "hidden caches placed from tier 2", str(tot.caches))
	# determinism
	var pd := SiteDungeonPlanner.plan(_rec("catacomb", 777, 4), knobs, RU, TH)
	var a := SiteSecrets.plan_secrets(pd, SiteFurnish.furnish(pd, lib))
	var b := SiteSecrets.plan_secrets(pd.duplicate(true), SiteFurnish.furnish(pd.duplicate(true), lib))
	_ok("D1", str(a) == str(b), "same plan, same secrets")
	# planted faults
	_ok("P0", not sample.is_empty(), "a sample with two secrets and a cache")
	if not sample.is_empty():
		var bad := sample.duplicate(true)
		var sid := String(((sample_plan.mission as Dictionary).secrets as Array)[0].id)
		var inner := String(((sample_plan.mission as Dictionary).secrets as Array)[0].room)
		var keep: Array = []
		for c: Dictionary in bad.clues:
			if String(c.for_id) == sid:
				var c2 := c.duplicate()
				c2.room = inner
				c2.kind = "plan"
				keep.append(c2)
			else:
				keep.append(c)
		bad.clues = keep
		_ok("P1", not bool(SiteSecrets.check(sample_plan, bad).ok), "a clue moved behind its own secret is caught")
		var bad2 := sample.duplicate(true)
		var keep2: Array = []
		for c: Dictionary in bad2.clues:
			if String(c.for_id) != sid:
				keep2.append(c)
		bad2.clues = keep2
		_ok("P2", not bool(SiteSecrets.check(sample_plan, bad2).ok), "a secret with no clue is caught")
		var bad3 := sample.duplicate(true)
		var keep3: Array = []
		for c: Dictionary in bad3.clues:
			if not String(c.for_id).begins_with("cache:"):
				keep3.append(c)
		bad3.clues = keep3
		_ok("P3", not bool(SiteSecrets.check(sample_plan, bad3).ok), "a cache with no tell is caught")
		for c: Dictionary in sample.clues:
			print("    clue %s %s: %s" % [c.kind, c.room, c.text])
		for l: Dictionary in sample.lore:
			print("    lore %s: %s" % [l.room, l.text])
	print("=== SITE SECRETS: %d passed, %d failed (%d ms) ===" % [_pass, _fail, Time.get_ticks_msec() - t0])
	quit(1 if _fail > 0 else 0)
