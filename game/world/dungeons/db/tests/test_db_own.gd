extends SceneTree
## The one thing a dungeon has of its own (SiteOwnThings, data/themes/<theme>/dungeons/own.json, docs/cloud/db/OWN.md):
##   O1  the list is clean: eight rows a kind and more, known rooms, verbs and pieces, words, five sorts of gift a kind
##   O2  it can be dealt: in every kind, at every size, a room of the plan takes at least three of the rows, and no row
##       is one that never fits anywhere
##   O3  it stands in play: for every verb a site is mounted as the valley mounts it, the thing is a point of its level
##       that prompts; the first press looks and changes nothing, the second does what the row says and says its line,
##       the third says it is spent; its answer is in the save and comes back with it
##   O4  a plan that was dealt none has no such point, and an old save loads beside it
##   F*  each check with a planted fault
## godot --headless --path game --script res://world/dungeons/db/tests/test_db_own.gd

var _pass := 0
var _fail := 0


func _ok(id: String, ok: bool, what: String, got: String = "") -> void:
	print("  [%s] [%s] %s%s" % ["PASS" if ok else "FAIL", id, what, (" -- " + got) if got != "" else ""])
	if ok:
		_pass += 1
	else:
		_fail += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		printerr("FAIL watchdog: the test ran past 900 s")
		quit(2))
	_run.call_deferred()


func _run() -> void:
	print("=== THE THING OF ITS OWN ===")
	var kinds: Array = (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	_list(kinds)
	_dealt(kinds)
	_played()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_pass, _pass + _fail, _fail])
	quit(1 if _fail > 0 else 0)


func _list(kinds: Array) -> void:
	var props: Dictionary = RoomBlueprints.library().get("props", {})
	var D := SiteOwnThings.doc()
	var bad := SiteOwnThings.lint(D, kinds, props)
	var n := 0
	for k: String in kinds:
		n += SiteOwnThings.rows(k).size()
	_ok("O1", bad.is_empty() and kinds.size() == 25, "%d things for %d kinds, clean" % [n, kinds.size()], str(bad.slice(0, 5)) if not bad.is_empty() else "")
	var k0 := String(kinds[0])
	var plant := func(what: String, want: String, break_it: Callable) -> void:
		var X: Dictionary = D.duplicate(true)
		break_it.call(X, (X.kinds as Dictionary)[k0])
		var got := SiteOwnThings.lint(X, kinds, props)
		_ok("F-O1:" + want, got.any(func(s: String) -> bool: return s.contains(want)), "planted: " + what, str(got.slice(0, 2)))
	plant.call("a kind with seven", "7 rows", func(_x: Dictionary, r: Array) -> void: r.pop_back())
	plant.call("a piece nobody knows", "piece", func(_x: Dictionary, r: Array) -> void: r[0].piece = "no_such_thing")
	plant.call("a room sort nobody knows", "at ", func(_x: Dictionary, r: Array) -> void: r[0].at = "roof")
	plant.call("a verb nobody knows", "does sings", func(_x: Dictionary, r: Array) -> void: r[0].does["sings"] = true)
	plant.call("a thing that only takes", "gives nothing", func(_x: Dictionary, r: Array) -> void: r[0].does = {"costs": 5})
	plant.call("the same id twice", "twice", func(_x: Dictionary, r: Array) -> void: r[1].id = r[0].id)
	plant.call("a thing without its words", "no after", func(_x: Dictionary, r: Array) -> void: r[2].after = "")
	plant.call("a purse too heavy", "too much", func(_x: Dictionary, r: Array) -> void: r[3].does = {"pays": 900})


static func _plan(kind: String, seed_v: int, tier: int, size: String) -> Dictionary:
	var rec := SiteDungeonRecord.from_dict({site_id = "own_%s_%d_%d" % [kind, tier, seed_v], seed = seed_v, kind = kind, tier = tier, biome = "mixed_forest"})
	rec["size"] = size
	return SiteDungeonPlanner.plan(rec, DungeonRoster.resolve_knobs({}))


## {row id: a room it fits in} of a plan.
static func _fit(p: Dictionary) -> Dictionary:
	var out := {}
	for r: Dictionary in SiteOwnThings.rows(String(p.kind)):
		for L: Dictionary in p.levels:
			var ids: Array = (L.rooms as Dictionary).keys()
			ids.sort()
			for id: String in ids:
				if not out.has(r.id) and SiteOwnThings.fits(p, id, r):
					out[r.id] = id
	return out


func _dealt(kinds: Array) -> void:
	var never: Array = []
	var few: Array = []
	var least := 99
	for k: String in kinds:
		var seen := {}
		for s: Array in [["den", 1], ["hold", 1], ["hold", 2], ["delve", 3], ["deep_delve", 5]]:
			for i in 4:
				var f := _fit(_plan(k, 500 + i * 7919, int(s[1]), String(s[0])))
				seen.merge(f)
				least = mini(least, f.size())
				if f.size() < 3:
					few.append("%s %s s%d: %d" % [k, s[0], i, f.size()])
		for r: Dictionary in SiteOwnThings.rows(k):
			if not seen.has(r.id):
				never.append("%s/%s" % [k, r.id])
	_ok("O2", never.is_empty() and few.is_empty(), "every row fits somewhere, and every plan takes three or more", "least %d; never %s; few %s" % [least, str(never.slice(0, 8)), str(few.slice(0, 4))])
	var p := _plan("barrow", 500, 1, "hold")
	var room := String(p.levels[0].entry)
	var hidden := {at = "any", does = {opens = "secret"}}
	var all_open := p.duplicate(true)
	all_open.mission.secrets = []
	_ok("F-O2", not SiteOwnThings.fits(all_open, room, hidden) and not SiteOwnThings.fits(p, "L9R99", {at = "any", does = {mends = 1}})
		and not SiteOwnThings.fits(p, room, {at = "boss", does = {mends = 1}}), "planted: nothing left to open, a room that is not there, and the wrong sort of room are refused")


func _played() -> void:
	var vs := DelveBotRun.boot("")
	var world := DelveBotWorld.new()
	world.name = "OwnWorld"
	root.add_child(world)
	world.setup(vs)
	var sd := world.site_dungeons
	var save := SiteDungeonSave.of(vs)
	var slot := 0
	var sites: Array = []
	# one site for every verb: the first kind and row that has it and fits a hold
	for verb: String in SiteOwnThings.VERBS:
		var found := false
		for k: String in ["mine", "barrow", "crypt", "warren", "lava_depth", "fey_hollow", "spire", "sewer", "siege_tunnel", "cult_shrine"]:
			for s in 6:
				if found:
					break
				var p := _plan(k, 900 + s * 131, 2, "hold")
				var f := _fit(p)
				for r: Dictionary in SiteOwnThings.rows(k):
					var want: Variant = (r.does as Dictionary).get(verb, null)
					if found or want == null or not f.has(r.id):
						continue
					p.site_id = "own_%s" % verb
					p.mission["own"] = {id = r.id, room = f[r.id], level = SiteMission._lvl(String(f[r.id]))}
					p.digest = SiteDungeonPlanner.digest(p)
					sites.append({site_id = p.site_id, plan = p, verb = verb, row = r})
					found = true
		if not found:
			_ok("O3:" + verb, false, "a hold was found that takes a thing that %s" % verb)
	world.set_sites(sites)
	for si: Dictionary in sites:
		slot = world.slot_of(String(si.site_id))
		_one(world, sd, save, vs, slot, si)
	# O4: none dealt
	var bare := _plan("mine", 900, 2, "hold")
	bare.mission.erase("own")
	var pts := SiteLive.points(bare, 0)
	_ok("O4", SiteOwnThings.of(bare).is_empty() and not pts.keys().any(func(id: String) -> bool: return id.begins_with(SiteOwnThings.PREFIX)), "a plan that was dealt none has no such point")
	var old := SiteDungeonSave.new()
	var r1 := old.load_shared_dict({"schema_version": 1, "sites": {"own_opens": {"locks_opened": [], "boss_slain": 1}}})
	_ok("O4b", bool(r1.ok) and not SiteOwnThings.spent(old, "own_opens", (sites[0] as Dictionary).plan), "a save from before loads, and the thing still waits there")
	world.release()
	root.remove_child(world)
	world.free()
	vs.release()


func _one(world: DelveBotWorld, sd: ValleySiteDungeons, save: SiteDungeonSave, vs: ValleySession, slot: int, si: Dictionary) -> void:
	var p: Dictionary = si.plan
	var row: Dictionary = si.row
	var verb := String(si.verb)
	var site := String(si.site_id)
	var own: Dictionary = p.mission.own
	world.mount(slot, int(own.level))
	var sid := SiteOwnThings.PREFIX + String(row.id)
	var pt: Dictionary = SiteLive.points(p, int(own.level)).get(sid, {})
	var at := sd._stand_world(slot, pt.get("pos", Vector3i.ZERO) as Vector3i)
	var u := sd.nearest_use(slot, at)
	var near := String(u.get("id", "")) == "s|" + sid
	var p0 := sd.use_prompt(slot, u)
	var mat := StandardMaterial3D.new()
	var hero := RigWorld.spawn_actor(world, at, 0.0, mat, mat, {}, &"blade", 91000 + slot)
	hero.set_physics_process(false)
	hero.global_position = at
	var best := sd.state(slot).get("bestiary", null) as DungeonBestiary
	if best != null:
		best._rows = [{actor = hero, slot = 0}]
	if hero.vitals != null:
		hero.vitals.hp = hero.vitals.max_hp * 0.5
	var hp0: float = hero.vitals.hp if hero.vitals != null else 0.0
	var coin0 := _coin(vs)
	var h0 := save.state_hash()
	var a := sd.use_point(slot, "s|" + sid, 0)
	var looked := String(a.text) == String(row.line) and save.state_hash() == h0
	var p1 := sd.use_prompt(slot, u)
	var b := sd.use_point(slot, "s|" + sid, 0)
	var did := false
	var st := save.site_state(site)
	match verb:
		"opens":
			did = (st.locks_opened as Array).size() + (st.secrets_opened as Array).size() + (st.oneways_opened as Array).size() == 1
		"teaches":
			did = not save.boss_known(0, site).is_empty()
		"warns":
			did = (st.traps_sprung as Array).size() == (p.mission.traps as Array).filter(func(t: Dictionary) -> bool: return int(t.level) == int(own.level)).size() and not (st.traps_sprung as Array).is_empty()
		"mends":
			did = hero.vitals != null and hero.vitals.hp > hp0
		"pays":
			did = _coin(vs) == coin0 + SiteOwnThings.paid(p, int(row.does.pays))
		"costs":
			did = hero.vitals != null and is_equal_approx(hero.vitals.hp, maxf(1.0, hp0 - float(row.does.costs) + float(row.does.get("mends", 0))))
		"lights", "wakes":                  # (what is seen and heard: the light and the sleeper have their own tests; here: it is done, once)
			did = bool(b.solved)
	var said := String(b.text) == String(row.after)
	var h1 := save.state_hash()
	var c := sd.use_point(slot, "s|" + sid, 0)
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(JSON.parse_string(JSON.stringify(save.save_shared_dict())))
	twin.from_dict(0, JSON.parse_string(JSON.stringify(save.to_dict(0))))
	var once := String(c.text) == SiteOwnThings.word("spent") and save.state_hash() == h1 and SiteOwnThings.spent(twin, site, p)
	_ok("O3:" + verb, near and looked and p0 != p1 and p1.contains(String(row["do"])) and did and said and once, "%s/%s: looked at, done, spent, saved" % [String(p.kind), String(row.id)],
		"near %s looked %s prompts '%s' '%s' did %s said %s once %s" % [near, looked, p0, p1, did, said, once])
	if verb == "mends":
		_ok("F-O3", not SiteOwnThings.spent(SiteDungeonSave.new(), site, p) and String(a.text) != String(b.text), "planted: a save that never heard of it does not call it spent")
	if best != null:
		best._rows = []
	world.remove_child(hero)
	hero.free()


static func _coin(vs: ValleySession) -> int:
	var led := SiteLoot.ledger_of(vs, 0)
	return DbBossEnd.purse(vs, 0) if led != null else 0
