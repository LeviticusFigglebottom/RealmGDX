extends SceneTree
## Cloud DB difficulty (docs/cloud/db/DIFFICULTY.md): the named delve settings of knob dungeon.delve_setting, pure.
##   DS01 the shipped settings lint clean (and their theme words are all there)
##   DS02 every named setting differs from the default in effect on all five axes: wits (a body's wake, leash, flank,
##        cry for help, gap, tokens, lunge, morale), numbers (bodies a plan fields), damage (a blow's damage), tells
##        (wind-up, called heavy blow) and supplies (what a level leaves)
##   DS03 never health: after tuning, every body's health is what it was, in every setting
##   DS04 tells stay fair: no wind-up under the combat telegraph floor, in any setting, from the shortest wind-up
##   DS05 the default at one player leaves the plan and the bodies as they were (identity, no-op)
##   DS06 a small party: more players who go down together field more, never past the cap; the reading says "party"
##   DS07 the reading at the mouth: harder settings read more dangerous, skill and party read less, bigger places
##        read bigger, signs are named
##   DS08 the defeat story keeps to the journey's defeat outcomes, a companion, the dwellers that keep prisoners,
##        bounds on purse and hours, and is the same twice
##   DS09 DelveRecord: supplies once a level, falls counted, the save round-trips; a save without them is unchanged
##   DS10 cry for help: the sleeping bodies within call_m answer, capped; none in a setting without a cry
##   DS11 a beginner is told before he goes in: places of tier 3 read as a stern test, of tier 4 and 5 as beyond him and as his death, and
##        there the warning comes first, a sentence of its own, on a row of its own, one sign and the size under it, no row wider than ROW
##        letters (the prompt grows to the left, and what is too long loses its beginning off the picture); planted: mumbled last, as it was
##   PF   planted faults the lint catches: health only, an axis left the same, out of bounds, a shower of supplies,
##        an unknown thing, a ladder out of order, missing theme words
## godot --headless --path game --script res://world/dungeons/db/tests/test_delve_settings.gd   (exit = failures)

var fails := 0
var passes := 0


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	_run()
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)


func _things() -> Array:
	var out: Array = (GearCatalog.doc().get("things", {}) as Dictionary).keys()
	return out


func _plan(tier: int, seed := 4242, kind := "barrow") -> Dictionary:
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	return SiteDungeonPlanner.plan(SiteDungeonRecord.from_dict({site_id = "d%d" % seed, seed = seed, kind = kind, tier = tier,
		biome = "mixed_forest"}), knobs)


## A body as DungeonBestiary._spawn_occupants makes it (the fields tune reads), with its MonsterAI.
func _body(md: MonsterData, sid: String) -> Array:
	var res := md.resolve_species(sid)
	var ai := MonsterAI.new(7, 3, res, md)
	var rec := {windup_s = 0.5, display_name = "Grave-guard", leads = true, alive = true, awake = false, cell = Vector3.ZERO}
	return [rec, ai]


func _run() -> void:
	var D := DelveSettings.doc()
	var T := DelveSettings.text()
	var ids := DelveSettings.ids()
	var def := DelveSettings.default_id()
	# DS01
	var errs := DelveSettings.lint(D, _things())
	var miss := DelveSettings.lint_text(D, T)
	_ok(errs.is_empty() and miss.is_empty() and ids.size() == 4, "DS01 %d settings lint clean (%s) and their words are there (%s)" % [ids.size(), str(errs), str(miss)])
	var opts: Array = []
	for k: Dictionary in (DataRoot.load_json("config/schema.json") as Dictionary).get("knobs", []):
		if String(k.key) == DelveSettings.KNOB:
			opts = k.options
			_ok(String(k.default) == def and String(k.get("scope", "")) == "player", "DS01 the knob's default is the data's (%s), player scope (never in the Chronicle's hash)" % def)
	_ok(opts == ids, "DS01 the knob offers the settings in their order %s" % str(opts))
	# DS02 / DS03 / DS04
	var md := MonsterData.new()
	md.load_all()
	var tuned := {}
	for id: String in ids:
		var b := _body(md, "skeleton")
		var hp0 := float((b[1] as MonsterAI).max_hp)
		var dmg0 := float(((b[1] as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 10.0))
		DelveWits.tune(b[0], b[1], DelveSettings.profile(id), DungeonBestiary.WAKE_M, DungeonBestiary.LEASH_M)
		var rec: Dictionary = b[0]
		var ai: MonsterAI = b[1]
		tuned[id] = {
			wits = [rec.wake_m, rec.leash_m, rec.flank_mode, rec.call_m, rec.gap_k, rec.extra_tokens, rec.may_lunge, ai.morale],
			damage = float((ai.species_data.get("stats", {}) as Dictionary).get("damage", 0.0)) / maxf(dmg0, 0.01),
			tells = [snappedf(float(rec.windup_s), 0.001), DelveWits.callout_line(rec) != ""],
			hp = [ai.max_hp, ai.hp, hp0],
		}
		var short := _body(md, "skeleton")
		(short[0] as Dictionary).windup_s = 0.35
		DelveWits.tune(short[0], short[1], DelveSettings.profile(id), 9.0, 22.0)
		_ok(float((short[0] as Dictionary).windup_s) >= CombatProfiles.telegraph_min_sec() - 0.0001,
			"DS04 %s: the shortest wind-up (0.35 s) stays at or over the telegraph floor (%.3f s >= %.3f s)" % [id, float((short[0] as Dictionary).windup_s), CombatProfiles.telegraph_min_sec()])
		_ok(is_equal_approx(float(ai.max_hp), hp0) and is_equal_approx(float(ai.hp), hp0), "DS03 %s: health untouched (%.0f)" % [id, hp0])
	var plan := _plan(3)
	for id: String in ids:
		if id == def:
			continue
		var p := DelveSettings.profile(id)
		var p0 := DelveSettings.profile(def)
		var a: Dictionary = tuned[id]
		var z: Dictionary = tuned[def]
		var nb := DelveNumbers.bodies_top(DelveNumbers.packs_for(plan, p, 1))
		var nb0 := DelveNumbers.bodies_top(DelveNumbers.packs_for(plan, p0, 1))
		var sup := JSON.stringify(DelveLive.cache_of(p, 0, 3)) + JSON.stringify(DelveLive.cache_of(p, 2, 3))
		var sup0 := JSON.stringify(DelveLive.cache_of(p0, 0, 3)) + JSON.stringify(DelveLive.cache_of(p0, 2, 3))
		_ok(str(a.wits) != str(z.wits), "DS02 %s changes wits %s (default %s)" % [id, str(a.wits), str(z.wits)])
		_ok(nb != nb0, "DS02 %s changes numbers: %d bodies at most on a tier-3 plan (default %d)" % [id, nb, nb0])
		_ok(not is_equal_approx(float(a.damage), float(z.damage)), "DS02 %s changes damage x%.2f (default x%.2f)" % [id, a.damage, z.damage])
		_ok(str(a.tells) != str(z.tells), "DS02 %s changes tells %s (default %s)" % [id, str(a.tells), str(z.tells)])
		_ok(sup != sup0, "DS02 %s changes supplies %s (default %s)" % [id, sup, sup0])
	# DS05
	var pd := DelveSettings.profile(def)
	_ok(DelveNumbers.packs_for(plan, pd, 1) == plan and is_same(DelveNumbers.packs_for(plan, pd, 1), plan), "DS05 the default at one player hands back the plan itself")
	var bb := _body(md, "skeleton")
	var before := str(bb[0]) + str((bb[1] as MonsterAI).species_data) + str((bb[1] as MonsterAI).morale)
	DelveWits.tune(bb[0], bb[1], {}, 9.0, 22.0)
	_ok(before == str(bb[0]) + str((bb[1] as MonsterAI).species_data) + str((bb[1] as MonsterAI).morale), "DS05 no profile ({}: the barrow, the wild lairs) changes nothing")
	_ok(float(tuned[def].damage) == 1.0 and is_equal_approx(float((tuned[def].tells as Array)[0]), 0.5) and String((tuned[def].wits as Array)[2]) == "data",
		"DS05 the default leaves damage, the wind-up and flanking as the species has them")
	# DS06
	var mults: Array = []
	for n in range(1, 7):
		var m := DelveNumbers.pack_mult(DelveSettings.profile("no_quarter"), n)
		mults.append(snappedf(m, 0.01))
	var cap := float((D.party as Dictionary).max_mult)
	var mono := true
	for i in range(1, mults.size()):
		mono = mono and float(mults[i]) >= float(mults[i - 1])
	_ok(mono and float(mults.max()) <= cap + 0.001 and mults[4] == mults[5], "DS06 the party grows the packs and stops at the cap: %s (cap %.2f, 4 players counted)" % [str(mults), cap])
	for id: String in ids:
		var one := DelveNumbers.bodies_top(DelveNumbers.packs_for(plan, DelveSettings.profile(id), 1))
		var three := DelveNumbers.bodies_top(DelveNumbers.packs_for(plan, DelveSettings.profile(id), 3))
		_ok(three > one and three <= one * 3, "DS06 %s: three players face more (%d) than one (%d), bounded" % [id, three, one])
	var rp := DelveDanger.reading(plan, DelveSettings.profile(def), 3, 0, "Test Hole")
	_ok(String(rp.danger_line).contains("party"), "DS06 the reading speaks to a party: '%s'" % rp.danger_line)
	# DS07
	var big := _plan(5, 777)
	var small := _plan(1, 778)
	var bands: Array = []
	for id: String in ids:
		bands.append(int(DelveDanger.reading(big, DelveSettings.profile(id), 1, 0, "Deep").band))
	var climb := true
	for i in range(1, bands.size()):
		climb = climb and int(bands[i]) >= int(bands[i - 1])
	_ok(climb and int(bands[bands.size() - 1]) > int(bands[0]), "DS07 a tier-5 place reads more dangerous setting by setting: %s" % str(bands))
	var novice := DelveDanger.reading(big, DelveSettings.profile("old_blood"), 1, 0, "Deep")
	var master := DelveDanger.reading(big, DelveSettings.profile("old_blood"), 1, 40, "Deep")
	_ok(int(master.band) < int(novice.band), "DS07 a master of a weapon reads it less dangerous (%d) than a novice (%d)" % [master.band, novice.band])
	var rs := DelveDanger.reading(small, DelveSettings.profile(def), 1, 0, "Den")
	var rb := DelveDanger.reading(big, DelveSettings.profile(def), 1, 0, "Deep")
	_ok(int(rb.size) > int(rs.size) and String(rb.size_line) != String(rs.size_line), "DS07 size: '%s' (tier 1) / '%s' (tier 5)" % [rs.size_line, rb.size_line])
	_ok((rb.signs as Array).size() >= 2 and String(rb.line).contains(String((rb.signs as Array)[0]).substr(1)) and String(rb.rumour).contains("Deep"),
		"DS07 signs and the line: '%s' | rumour '%s'" % [rb.line, rb.rumour])
	# the tier's band never flattens a setting: the same guard, capped, still hits harder under a harder one
	var hits := {}
	for sid: String in ["lantern_lit", "wayfarer", "no_quarter"]:
		var ai := MonsterAI.new(1, 1, {}, null)
		ai.species_data = {stats = {health = 620.0, damage = 60.0, sight_m = 30.0}, matter = {}}
		ai.max_hp = 620.0
		ai.hp = 620.0
		var grec := {id = "g", ai = ai, windup_s = 0.6}
		DelveWits.tune(grec, ai, DelveSettings.profile(sid), 8.0, 16.0)
		DelveNumbers.dweller_band([grec], 1, "")
		hits[sid] = float((ai.species_data.stats as Dictionary).damage)
		hits["hp"] = ai.max_hp
	_ok(float(hits.lantern_lit) < float(hits.wayfarer) and float(hits.wayfarer) < float(hits.no_quarter) and float(hits.hp) <= 100.0,
		"DS09b a guard's band by tier keeps the setting's weight on top: %s" % str(hits))
	var dead := {occupants = {packs = [{role = "guard", species = "skeleton_host"}, {role = "guard", species = "skeleton_host"}, {role = "boss", species = "cave_troll"}]}}
	var folk := {occupants = {packs = [{role = "guard", species = "bandit"}]}}
	_ok(DelveDanger.weakness_of(dead) == "crush" and DelveDanger.weakness_of(folk) == "" and DelveDanger.weakness_of({}) == "",
		"DS07b the town names what the dwellers fear (never the boss's own weakness, nothing when nothing stands out): %s|%s" % [DelveDanger.weakness_of(dead), DelveDanger.weakness_of(folk)])
	_ok(String(DelveDanger.reading(big, DelveSettings.profile("no_quarter"), 1, 0, "Deep").line).contains(DelveSettings.name_of("no_quarter")), "DS07 a named setting is named in the reading")
	# DS08
	var fac_plan := plan.duplicate()
	fac_plan["faction"] = "bandits"
	var beast_plan := plan.duplicate()
	beast_plan["faction"] = "beasts"
	var seen := {}
	for f in 30:
		var r := DelveDefeat.resolve(DelveSettings.profile("no_quarter"), fac_plan, {enabled = ["robbed", "debt", "captured", "rescued"], companion = "Bryn", coin = 400, falls = f, site = "Hole", near = "Ash"})
		seen[String(r.outcome)] = true
		if f < 3:
			_ok(int(r.coin_taken) <= 400 and int(r.hours) <= 14 and String(r.text) != "" and String(r.journal) != "" and String(r.rumour) != "", "DS08 fall %d: %s (%d cp, %d h): %s" % [f, r.outcome, r.coin_taken, r.hours, r.text])
	_ok(seen.size() >= 3, "DS08 thirty falls with every outcome open tell %d stories %s" % [seen.size(), str(seen.keys())])
	var only_robbed := true
	var no_comp := true
	var no_prison := true
	for f in 30:
		only_robbed = only_robbed and String(DelveDefeat.resolve(DelveSettings.profile(def), plan, {enabled = ["robbed"], companion = "Bryn", coin = 10, falls = f}).outcome) == "robbed_at_mouth"
		no_comp = no_comp and String(DelveDefeat.resolve(DelveSettings.profile(def), plan, {enabled = ["rescued"], companion = "", coin = 10, falls = f}).outcome) != "dragged_out"
		no_prison = no_prison and String(DelveDefeat.resolve(DelveSettings.profile("no_quarter"), beast_plan, {enabled = ["captured", "robbed"], coin = 10, falls = f}).outcome) != "taken_prisoner"
	_ok(only_robbed, "DS08 a journey that allows only robbery is only robbed below")
	_ok(no_comp, "DS08 nobody drags you out without a companion")
	_ok(no_prison, "DS08 beasts keep no prisoners")
	var r1 := DelveDefeat.resolve(DelveSettings.profile("old_blood"), fac_plan, {companion = "Bryn", coin = 77, falls = 2, site = "Hole"})
	var r2 := DelveDefeat.resolve(DelveSettings.profile("old_blood"), fac_plan, {companion = "Bryn", coin = 77, falls = 2, site = "Hole"})
	_ok(r1 == r2, "DS08 the same fall tells the same story")
	var merged := DelveDefeat.merge({"outcome": &"robbed", "wound": &"minor", "hours": 2, "hp": 0.25, "coin_taken": 5}, r1)
	_ok(String(merged.wound) == "minor" and String(merged.delve_outcome) == String(r1.outcome) and int(merged.hours) == int(r1.hours), "DS08 the story keeps the valley's wound and carries its own hours")
	# DS09
	var save := SiteDungeonSave.new()
	var blank_slot := JSON.stringify(save.to_dict(0))
	save.visit_level(0, "s1", 0)
	var plain := JSON.stringify(save.to_dict(0)) + JSON.stringify(save.save_shared_dict())
	var a1 := DelveRecord.apply(save, 0, "s1", "delve_supply", 0)
	var a2 := DelveRecord.apply(save, 0, "s1", "delve_supply", 0)
	var a3 := DelveRecord.apply(save, 0, "s1", "delve_supply", 1)
	_ok(bool(a1.first) and not bool(a2.first) and bool(a3.first) and DelveRecord.has_supply(save, 0, "s1", 1), "DS09 supplies once a level")
	var f1 := DelveRecord.apply(save, 0, "s1", "delve_fall", {outcome = "dragged_out"})
	var f2 := DelveRecord.apply(save, 0, "s1", "delve_fall", {outcome = "taken_prisoner"})
	var bad := DelveRecord.apply(save, 0, "s1", "delve_fall", {outcome = "eaten"})
	_ok(int(f1.fall_n) == 1 and int(f2.fall_n) == 2 and DelveRecord.falls(save, 0, "s1") == 2 and DelveRecord.place_falls(save, "s1") == 2 and not bool(bad.ok),
		"DS09 falls counted for the player and the place (an unknown story refused)")
	var twin := SiteDungeonSave.new()
	twin.load_shared_dict(save.save_shared_dict())
	twin.from_dict(0, save.to_dict(0))
	_ok(twin.state_hash() == save.state_hash() and JSON.stringify(save.to_dict(0)).contains("delve_marks") and JSON.stringify(save.save_shared_dict()).contains("delve_falls"),
		"DS09 the save round-trips delve_marks and delve_falls")
	var old := SiteDungeonSave.new()
	old.visit_level(0, "s1", 0)
	_ok(JSON.stringify(old.to_dict(0)) + JSON.stringify(old.save_shared_dict()) == plain and blank_slot == "{}", "DS09 a save without them writes the old bytes")
	# DS10
	for id: String in ["lantern_lit", "old_blood", "no_quarter"]:
		var occ: Array = []
		for k in 10:
			occ.append({alive = true, awake = false, windup_s = 0.5, cell = Vector3(float(k) * 16.0, 0.0, 0.0)})    # one a metre apart
		var crier: Dictionary = occ[0]
		DelveWits.tune(crier, null, DelveSettings.profile(id), 9.0, 22.0)
		var n := DelveWits.call_for_help(occ, crier, 0, 1.0 / 16.0, "wake")
		var again := DelveWits.call_for_help(occ, crier, 0, 1.0 / 16.0, "wake")
		var want := mini(DelveWits.CALL_CAP, int(floor(float(crier.call_m))))
		_ok(n == mini(want, 9) and again == 0, "DS10 %s: a cry carries %.0f m and %d answer (once)" % [id, float(crier.call_m), n])
	_ok(DelveWits.flanks({flank_mode = "never"}, true) == false and DelveWits.flanks({flank_mode = "always"}, false) and DelveWits.flanks({}, true),
		"DS10 flanking: never | the species' data | always")
	# DS11
	var told := func() -> Array:
		var wrong: Array = []
		for tier: int in [1, 2, 3, 4, 5]:
			for k in 12:
				var pl := _plan(tier, 900 + k * 17, ["barrow", "sunken_temple", "crypt"][k % 3])
				if DelveNumbers.worst_pack(pl, "cut") > 1.01:          # (a pack worse than its tier is read as what it is)
					continue
				var r11 := DelveDanger.reading(pl, DelveSettings.profile(def), 1, 8, "Deep", "cut")        # (8: what the hero of a new journey has in his best weapon)
				var want: Array = [[0, 1], [0, 1], [2], [3], [4] if (pl.levels as Array).size() > 4 else [3, 4]][tier - 1]
				var first := String(r11.danger_line)
				first = first.left(1).to_upper() + first.substr(1) + "."
				if not want.has(int(r11.band)) or not _stands_in_rows(String(r11.line), first) \
						or int(r11.band) >= 2 and not String(r11.line).contains(String((r11.signs as Array)[0]).substr(1)):
					wrong.append([tier, r11.band, r11.line])
		return wrong
	var mute: Array = told.call()
	_ok(mute.is_empty(), "DS11 the mouth says the danger first, a beginner is warned from tier 4, and it is three rows: %s" % str(mute).left(400))
	DelveDanger.planted_mumbled = true
	var mumbled: Array = told.call()
	DelveDanger.planted_mumbled = false
	_ok(not mumbled.is_empty(), "DS11 planted: one long row, the danger last of all, and the row is red (%d places)" % mumbled.size())
	# PF planted faults
	var plant := func(edit: Callable) -> Array[String]:
		var d2: Dictionary = D.duplicate(true)
		edit.call(d2)
		return DelveSettings.lint(d2, _things())
	var pf1: Variant = plant.call(func(d2: Dictionary) -> void:
		var s0: Dictionary = (d2.settings[def] as Dictionary).duplicate(true)
		s0["hp_mult"] = 2.0
		d2.settings["spongy"] = s0
		(d2.order as Array).append("spongy"))
	_ok(str(pf1).contains("health") and str(pf1).contains("same as"), "PF a setting that only raises health is refused: %s" % str(pf1).left(160))
	var pf2: Variant = plant.call(func(d2: Dictionary) -> void: d2.settings.old_blood.tells = (d2.settings[def].tells as Dictionary).duplicate())
	_ok(str(pf2).contains("old_blood: tells is the same"), "PF a setting that leaves one axis as the default's is refused")
	var pf3: Variant = plant.call(func(d2: Dictionary) -> void: d2.settings.no_quarter.damage.mult = 4.0)
	_ok(str(pf3).contains("outside"), "PF damage out of bounds is refused")
	var pf4: Variant = plant.call(func(d2: Dictionary) -> void: d2.settings.lantern_lit.supplies.per_level = [["healing_draught", 9]])
	_ok(str(pf4).contains("shower"), "PF a shower of supplies is refused")
	var pf5: Variant = plant.call(func(d2: Dictionary) -> void: d2.settings.lantern_lit.supplies.per_level = [["elixir_of_life", 1]])
	_ok(str(pf5).contains("elixir_of_life"), "PF a thing the catalogue does not have is refused")
	var pf6: Variant = plant.call(func(d2: Dictionary) -> void: d2.order = ["lantern_lit", "no_quarter", "old_blood", "wayfarer"])
	_ok(str(pf6).contains("softer") or str(pf6).contains("fewer"), "PF a ladder out of order is refused")
	var pf7: Variant = plant.call(func(d2: Dictionary) -> void: d2.settings.old_blood.erase("numbers"))
	_ok(str(pf7).contains("no numbers"), "PF a setting without an axis is refused")
	var t2: Dictionary = T.duplicate(true)
	(t2.defeat as Dictionary).erase("taken_prisoner")
	(t2.settings as Dictionary).erase("old_blood")
	var pf8 := DelveSettings.lint_text(D, t2)
	_ok(str(pf8).contains("taken_prisoner") and str(pf8).contains("old_blood"), "PF missing theme words are caught: %s" % str(pf8))


const ROW := 84


func _stands_in_rows(line: String, first: String) -> bool:
	var rows := line.split("\n")
	return rows.size() == 3 and rows[0] == first and Array(rows).all(func(r: String) -> bool: return r.length() <= ROW)
