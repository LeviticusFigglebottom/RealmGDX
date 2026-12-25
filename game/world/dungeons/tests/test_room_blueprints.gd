extends SceneTree
## Room programmes and blueprints (cloud S, docs/cloud/s/BLUEPRINTS.md): the shipped blueprints load and pass the
## in-game validator (the same rules as tools/dungeon_blueprints/blueprint_lint.py), planted faults are caught and the
## faulty row is left out of the library, every kind has a programme, and the furnish layer gives every room of
## plans over all 25 kinds, tiers 1-6 and many seeds a purpose and (where the kind's data is in) a blueprint, places
## its props inside the room box, keeps the plan digest, is deterministic, and writes a one-line story.
## godot --headless --path game --script res://world/dungeons/tests/test_room_blueprints.gd [-- --seeds N]

var _pass := 0
var _fail := 0
var SEEDS := 24


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


## What is wrong with a line told at a place's door, "" for nothing: a place built 0 years ago, or for a verb; one word twice
## running (a name's adjective in its noun too); a singular who "live"; a space or a stop too many.
static func misworded(line: String) -> String:
	for bad: String in [" 0 years ago", "for formed ", "for grown", "for chewed ", "for nobody:", "nobody remembers", "cult live ", "beast live ", "{", "  ", "..", ";.", " ,"]:
		if line.contains(bad):
			return bad
	var last := ""
	for w: String in line.replace("-", " ").split(" ", false):
		if w == last and w.length() > 3:
			return w + " " + w
		last = w
	return ""


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--seeds")
	if i >= 0 and i + 1 < args.size():
		SEEDS = int(args[i + 1])
	call_deferred("_run")


func _rec(kind: String, seed: int, tier: int, biome := "mixed_forest") -> Dictionary:
	return SiteDungeonRecord.from_dict({site_id = "d%d" % seed, seed = seed, kind = kind, tier = tier, biome = biome})


func _has_rule(errs: Array, rule: String) -> bool:
	for e: Variant in errs:
		if String(e).begins_with(rule):
			return true
	return false


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	print("=== ROOM BLUEPRINTS ===")
	RoomBlueprints.clear_cache()
	var lib := RoomBlueprints.library()
	var nbp := (lib.blueprints as Array).size()
	_ok("B0", nbp >= 9 and not (lib.props as Dictionary).is_empty(), "library loads", "%d blueprints, %d props" % [nbp, (lib.props as Dictionary).size()])
	var load_ms := Time.get_ticks_msec() - t0
	# the shipped proofs (RoomBlueprints.SUMS_SUB) spare the player the full check: they must be what a full check gives now
	var proofs := RoomBlueprints.prove_all()
	var sums_v: Variant = ThemeData.load_json(RoomBlueprints.SUMS_SUB)
	var sums: Dictionary = (sums_v as Dictionary).get("sums", {}) if sums_v is Dictionary else {}
	var stale: Array = proofs.keys().filter(func(k: Variant) -> bool: return String(sums.get(k, "")) != String(proofs[k]))
	_ok("B1", proofs.size() == nbp and sums.size() == nbp and stale.is_empty(),
		"every shipped blueprint passes the in-game validator in full, and the kept proofs say so (stale: run tools/write_blueprint_sums.gd)", "%d proved, %d kept, stale %s" % [proofs.size(), sums.size(), str(stale.slice(0, 5))])
	_ok("B1t", load_ms < 5000, "the library loads without the full check", "%d ms" % load_ms)
	_ok("B1i", (lib.invalid as Dictionary).is_empty(), "every shipped blueprint passes the in-game validator", str((lib.invalid as Dictionary)).left(600))

	# planted faults: each rule the in-game validator holds catches its fault, and the row is dropped from the library
	var base: Dictionary = (lib.by_id as Dictionary).get("catacomb_priest_cell", {})
	var fight: Dictionary = (lib.by_id as Dictionary).get("catacomb_ossuary_stacks", {})
	var boss: Dictionary = (lib.by_id as Dictionary).get("catacomb_saint_crypt", {})
	_ok("F0", not base.is_empty() and not fight.is_empty() and not boss.is_empty(), "fault bases present")
	if not base.is_empty() and not fight.is_empty() and not boss.is_empty():
		var faults := {
			"B01": func(b: Dictionary) -> void: b.erase("variants"),
			"B02": func(b: Dictionary) -> void: (b.loot as Array).append({at = [1.4, 0.5], kind = "x"}),
			"B03": func(b: Dictionary) -> void: b.size = {w = b.size.w, d = b.size.d, h = [2.2, 2.6]},
			"B06": func(b: Dictionary) -> void: (b.props as Array).append({prop = "crate", at = [0.5, 0.95]}),
			"B07": func(b: Dictionary) -> void: (b.props as Array).append({prop = "long_table", at = [0.99, 0.5], facing = "s"}),
		}
		for rule: String in faults:
			var b: Dictionary = base.duplicate(true)
			(faults[rule] as Callable).call(b)
			var errs := RoomBlueprints.validate(b, lib.props, lib.play)
			_ok("F:%s" % rule, _has_rule(errs, rule), "planted %s fault caught" % rule, str(errs.slice(0, 3)))
		var f4: Dictionary = fight.duplicate(true)
		(f4.props as Array).append({prop = "sarcophagus", at = [0.5, 0.5], facing = "s"})
		_ok("F:B04", _has_rule(RoomBlueprints.validate(f4, lib.props, lib.play), "B04"), "planted B04 fault caught (fight square lost)")
		var f5: Dictionary = (lib.by_id as Dictionary).get("catacomb_bell_room", {}).duplicate(true)
		for x in range(0, 11, 2):
			(f5.props as Array).append({prop = "palisade", at = [x / 10.0, 0.62]})
		_ok("F:B05", _has_rule(RoomBlueprints.validate(f5, lib.props, lib.play), "B05"), "planted B05 fault caught (a door walled off)")
		var f11: Dictionary = fight.duplicate(true)
		(f11.props as Array).append({prop = "plinth", at = [0.5, 0.5]})
		_ok("F:B11", _has_rule(RoomBlueprints.validate(f11, lib.props, lib.play), "B11"), "planted B11 fault caught (a prop in the clear disc)")
		var f12: Dictionary = base.duplicate(true)
		f12.size = {w = [10.5, 12], d = [10.5, 12], h = [3, 4]}
		_ok("F:B12", _has_rule(RoomBlueprints.validate(f12, lib.props, lib.play), "B12"), "planted B12 fault caught (too big for the generator's rooms)")
		var f10: Dictionary = boss.duplicate(true)
		f10.size = {w = [12, 14], d = [12, 14], h = [4, 5]}
		_ok("F:B10", _has_rule(RoomBlueprints.validate(f10, lib.props, lib.play), "B10"), "planted B10 fault caught (cramped boss room)")
		# a pack row that fails is kept out of the library, the rest stays
		var bad: Dictionary = base.duplicate(true)
		bad.id = "pack_bad_row"
		bad.size = {w = bad.size.w, d = bad.size.d, h = [2.0, 2.2]}
		var src := {play = lib.play, props = lib.props, files = {"catacomb": {"format": "realm-dungeon-blueprints", "kind": "catacomb", "blueprints": [base, bad]}}}
		var lib2 := RoomBlueprints.build_library(src)
		src["sums"] = {"catacomb_priest_cell": RoomBlueprints.proof_of(base, lib.props, JSON.stringify(lib.play)), "pack_bad_row": RoomBlueprints.proof_of(base, lib.props, JSON.stringify(lib.play))}
		var lib3 := RoomBlueprints.build_library(src)
		_ok("F:proof", (lib3.by_id as Dictionary).has("catacomb_priest_cell") and (lib3.invalid as Dictionary).has("pack_bad_row"),
			"planted: a changed blueprint under an old proof is checked in full and caught")
		_ok("F:pack", (lib2.by_id as Dictionary).has("catacomb_priest_cell") and not (lib2.by_id as Dictionary).has("pack_bad_row") and (lib2.invalid as Dictionary).has("pack_bad_row"),
			"a failing pack row is left out of the library")

	# programmes and furnish over plans
	var RU := SiteDungeonPlanner.rules()
	var TH := SiteDungeonPlanner.theme_kinds()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	var kinds: Array = (TH.kinds as Dictionary).keys()
	kinds.sort()
	var with_prog := 0
	for kind: String in kinds:
		if (lib.programmes as Dictionary).has(kind):
			with_prog += 1
	_ok("P0", with_prog == kinds.size() and kinds.size() >= 25, "every kind (25) has a programme", "%d/%d" % [with_prog, kinds.size()])
	_ok("F:words", misworded("Built by hands nobody remembers 0 years ago for formed by water") != "" and misworded("Built by the clanfolk 9 years ago for nobody: water cut it") != ""
		and misworded("The Dripping Dripping Halls of Haroson") != "" and misworded("Now a hidden cult live here.") != "", "planted: the words as they were are caught")
	var tot := {rooms = 0, fit_ok = 0, fit_under = 0, fit_over = 0, no_blueprint = 0}
	var near := {near_ok = 0, near_n = 0, far_ok = 0, far_n = 0}
	for kind: String in kinds:
		var has_prog := (lib.programmes as Dictionary).has(kind)
		var bad_purpose := ""
		var bad_inside := ""
		var bad_req := ""
		var no_bp := 0
		var digest_kept := true
		var stories := {}
		var bad_words := ""
		var prog: Dictionary = (lib.programmes as Dictionary).get(kind, {})
		for s in SEEDS:
			var tier := 1 + (s % 6)
			var p := SiteDungeonPlanner.plan(_rec(kind, 7000 + s * 104729, tier), knobs, RU, TH)
			var dg := String(p.digest)
			var f := SiteFurnish.furnish(p, lib)
			if String(p.digest) != dg or SiteDungeonPlanner.plan(_rec(kind, 7000 + s * 104729, tier), knobs, RU, TH).digest != dg:
				digest_kept = false
			for k: String in tot:
				tot[k] = int(tot[k]) + int((f.stats as Dictionary).get(k, 0))
			no_bp += int(f.stats.no_blueprint)
			stories[String(f.story_line)] = true
			var tells: Array = [String(f.story_line), SiteDungeonStory.title_name(p, {})]
			for l: Dictionary in SiteSecrets.plan_secrets(p, f).get("lore", []):
				tells.append(String(l.text))
			for told: String in tells:
				if bad_words == "" and misworded(told) != "":
					bad_words = "seed %d: %s (%s)" % [s, told, misworded(told)]
			var purposes := {}
			var levels: Array = p.levels
			for li in levels.size():
				var rooms: Dictionary = (levels[li] as Dictionary).rooms
				var fr: Dictionary = (f.levels[li] as Dictionary).rooms
				for id: Variant in rooms:
					var room: Dictionary = rooms[id]
					var rec: Dictionary = fr.get(id, {})
					if String(rec.get("purpose", "")) == "":
						bad_purpose = "%s seed %d %s" % [kind, s, id]
					purposes[String(rec.get("purpose", ""))] = true
					var lo := Vector3(room.lo)
					var hi := Vector3(room.hi)
					for pr: Dictionary in rec.get("props", []):
						var q: Vector3 = pr.pos
						if q.x < lo.x - 0.5 or q.x > hi.x + 0.5 or q.z < lo.z - 0.5 or q.z > hi.z + 0.5:
							bad_inside = "%s seed %d %s %s at %s not in %s..%s" % [kind, s, id, pr.id, q, lo, hi]
			if has_prog:
				for spec: Dictionary in prog.get("rooms", []):
					if bool(spec.get("required", false)) and not purposes.has(String(spec.purpose)):
						# the plan may lack a room of the role (a one-level den has no stair); only roles the plan has count
						var role_seen := false
						for li in levels.size():
							for id: Variant in (levels[li] as Dictionary).rooms:
								if (spec.roles as Array).has(String(((levels[li] as Dictionary).rooms[id] as Dictionary).role)):
									role_seen = true
						if role_seen:
							bad_req = "%s seed %d tier %d lacks required %s" % [kind, s, tier, spec.purpose]
				var pr := SiteProgramme.pair_report(p, lib, SiteProgramme.assign(p, lib))
				for k: String in near:
					near[k] = int(near[k]) + int(pr[k])
		_ok("U:%s" % kind, bad_purpose == "", "every room has a purpose", bad_purpose)
		_ok("W:%s" % kind, bad_words == "", "its story and its name are words one can say", bad_words)
		_ok("I:%s" % kind, bad_inside == "", "props inside their rooms (voxel frame)", bad_inside)
		_ok("G:%s" % kind, digest_kept, "the furnish layer leaves the plan digest unchanged")
		if has_prog:
			_ok("R:%s" % kind, bad_req == "", "required purposes placed", bad_req)
			_ok("N:%s" % kind, no_bp == 0, "every room finds a blueprint", "%d rooms without" % no_bp)
			_ok("Y:%s" % kind, stories.size() >= 2 and not stories.has(""), "a one-line story, varied over seeds", str(stories.keys().slice(0, 2)))
	# determinism of the furnish layer
	var pd := SiteDungeonPlanner.plan(_rec("catacomb", 31337, 4), knobs, RU, TH)
	var f1 := SiteFurnish.furnish(pd, lib)
	var f2 := SiteFurnish.furnish(pd.duplicate(true), lib)
	_ok("D1", str(f1) == str(f2), "same plan, same furnishing")
	print("  furnish totals: %s; near pairs held %d/%d, far pairs held %d/%d" % [str(tot), near.near_ok, near.near_n, near.far_ok, near.far_n])
	_ok("A1", near.near_n == 0 or float(near.near_ok) / float(near.near_n) >= 0.6, "programme near pairs hold >= 60%", "%d/%d" % [near.near_ok, near.near_n])
	_ok("A2", near.far_n == 0 or float(near.far_ok) / float(near.far_n) >= 0.6, "programme far pairs hold >= 60%", "%d/%d" % [near.far_ok, near.far_n])
	print("=== ROOM BLUEPRINTS: %d passed, %d failed (%d ms) ===" % [_pass, _fail, Time.get_ticks_msec() - t0])
	quit(1 if _fail > 0 else 0)
