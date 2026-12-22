extends SceneTree
## Dungeons lane: no dungeon foe fights unseen (headless, seconds).
##   MF1  every species a dungeon faction can field (themes/.../dungeons/kinds.json, biome swaps too) builds a rig and a mesh
##   MF2  each two-legged or four-legged form carries the parts OccupantBody moves (head, arms or two pairs of legs)
##   MF3  the same species and seed give the same body, another seed another; a species with no row is refused (planted)
##   MF4  the spell looks: every school has its ramp, light, residue and a 9 x 9 mark of its own, and every form plays,
##        lands, leaves and ends with no node left behind; a rune springs, a ward goes out
## godot --headless --path game --script res://monsters/tests/test_monster_forms.gd

var passes := 0
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	passes += int(c)
	fails += int(not c)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var md := MonsterData.new()
	md.load_all()
	var rb := MonsterRigBuilder.new(MonsterPalette.new(md.palette_groups))
	var want := {}
	for f: Dictionary in (SiteDungeonPlanner.theme_kinds().get("factions", {}) as Dictionary).values():
		for src: Dictionary in [f] + (f.get("biome_swap", {}) as Dictionary).values():
			for role: String in ["guard", "lair", "boss"]:
				for s: Variant in src.get(role, []):
					want[String(s)] = true
	var unseen: Array = []
	var partless: Array = []
	for s: String in want:
		var rig := rb.build(s, 1, &"none")
		if not bool(rig.get("ok", false)) or OccupantBody.bake(rig) == null:
			unseen.append(s)
			continue
		var names := {}
		for p: Dictionary in rig.parts:
			names[String(p.name)] = true
		var form := String((MonsterForms.rows().get(s, {}) as Dictionary).get("form", ""))
		if form == "biped" and not names.has_all(["body", "head", "arm_l", "arm_r", "leg_l", "leg_r"]) \
				or form == "beast" and not names.has_all(["body", "head", "leg_fl", "leg_fr", "leg_bl", "leg_br", "tail"]):
			partless.append(s)
	_ok(want.size() >= 40 and unseen.is_empty(), "MF1 all %d species of the dungeon factions have a body (unseen: %s)" % [want.size(), str(unseen)])
	_ok(partless.is_empty(), "MF2 every body has the parts its form moves (%s)" % str(partless))
	var a := int(rb.build("bandit", 1).get("hash", 0))
	_ok(a == int(rb.build("bandit", 1).get("hash", 0)) and a != int(rb.build("bandit", 2).get("hash", 0)) and not bool(rb.build("no_such_beast", 1).get("ok", true)),
		"MF3 the same seed the same body, another seed another; an unknown species is refused")

	var marks := {}
	var good := true
	for k: String in SpellFormVfx.looks():
		var l: Dictionary = SpellFormVfx.looks()[k]
		var g: Array = l.get("glyph", [])
		good = good and (l.get("ramp", []) as Array).size() == 4 and (l.get("light", []) as Array).size() == 3 and l.has("residue") and g.size() == 9
		for row: Variant in g:
			good = good and String(row).length() == 9
		marks["".join(PackedStringArray(g))] = true
	_ok(good and marks.size() == 7 and SpellFormVfx.looks().size() == 7, "MF4 seven schools, each with its own mark, ramp, light and residue (%d marks)" % marks.size())
	var fx := SpellFormVfx.new()
	root.add_child(fx)
	await process_frame
	var stages := {}
	fx.staged.connect(func(_s: String, form: String, stage: String, _p: Vector3) -> void: stages[form + ":" + stage] = true)
	var rune := 0
	var ward := 0
	for form: String in SpellFormVfx.FORMS:
		var id := fx.play("cold", form, Vector3(0, 1, 0), Vector3(0, 0, 3), {life = 1.0} if form == "aura" else {})
		if form == "rune":
			rune = id
		elif form == "ward":
			ward = id
	var live := fx.live_count()
	for i in 10:
		fx._process(0.1)
	fx.turn_blow(ward, Vector3(0, 1, 3))
	fx.spring(rune)
	fx.end(ward)
	for i in 200:
		fx._process(0.1)
	await process_frame
	await process_frame
	_ok(live >= 8 and fx.live_count() == 0 and fx.get_child_count() == 0 and stages.has_all(["bolt:cast", "bolt:impact", "rune:arm", "rune:spring", "ward:raise", "ward:turn", "ward:end", "aura:raise"])
			and fx.play("heat", "no_such_form", Vector3.ZERO, Vector3.ONE) == 0,
		"MF4 every form plays, lands and goes, nothing left (%d drawn at once, %d after, %d nodes; %s)" % [live, fx.live_count(), fx.get_child_count(), str(stages.keys())])
	fx.free()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
