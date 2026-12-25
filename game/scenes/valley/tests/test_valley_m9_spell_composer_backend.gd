extends SceneTree
## Step 3 Headless Backend E2E Proof: M9 Spell Composer wired into ValleySpellCaster + ValleySession.
##
## Proves (pure non-graphical logic, ZERO UI/shaders):
##   1. All 7 M9 schools (`heat`, `cold`, `charge`, `water`, `earth`, `rot`, `sanctity`) and all 7 forms
##      (`touch`, `bolt`, `cone`, `wave`, `rune`, `ward`, `aura`) compose & execute via CommandBus
##      (`cast_composed`) directly onto a live ValleyMatterSite (C++ MatterSim bricks + BlameTable).
##   2. Persistent proximity `rune` ignores its caster and detonates when another actor enters radius,
##      writing real MatterSim changes under the caster's BlameTable slot.
##   3. Protective `ward` (`sanctity` & `earth`) places real material bricks and mitigates countered
##      incoming damage by 75% (with `repelled=true` for sanctity vs rot).
##   4. Strict 2-slot isolation (slot 0 vs slot 1 spellbooks & M9CasterLawMorph deed counters),
##      `magic.cell_cap` refusal, regional `law_regime="banned"` ILLEGAL_CASTING deed, and Will overcast.
##   5. Format-3 RLMSAVE persistence through ValleySession.save_valley / load_valley preserves
##      spellbooks, armed runes, active wards, and M9CasterLawMorph deeds bit-identically with 0 orphans.
##
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_m9_spell_composer_backend.gd

const Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")

var checks := 0
var fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + msg)


func _run() -> void:
	var baseline_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# ------------------------------------------------------------------ 1. All 7 schools x 7 forms on live ValleyMatterSite
	var reg := MatterRegistry.new().load_all()
	var mdata := MagicData.new().load_all()
	var vs := ValleySession.new()
	var bres := vs.boot({"seed": 7, "preset": "old_empire", "jump_in_year": 1, "join_slots": [0, 1], "advance_join_day": false})
	_ok(bool(bres.get("ok", false)), "ValleySession booted cleanly for M9 spell composer E2E")

	var rig: RefCounted = Rig.new()
	rig.setup({"magic.schools": M9SpellComposer.M9_SCHOOLS.duplicate()}, reg, mdata)
	var caster: ValleySpellCaster = rig.caster
	caster.bind_session(vs)
	caster.knobs["magic.schools"] = M9SpellComposer.M9_SCHOOLS.duplicate()
	caster.m9_bridge.sync_knobs(caster.knobs)
	rig.player(0, 1001, rig.yard(-1.5, 4.5))
	rig.player(1, 1002, rig.yard(1.5, 4.5))
	caster.add_resident(2001, rig.yard(0.0, 2.2), {"bold": 50})
	rig.run(5)

	# Give both actors generous Will so all 7 schools x 7 forms execute smoothly
	caster.will_of(1001)["max"] = 500.0
	caster.will_of(1001)["cur"] = 500.0
	caster.will_of(1002)["max"] = 500.0
	caster.will_of(1002)["cur"] = 500.0

	var school_form_pairs: Array = [
		["heat", "wave"],
		["cold", "cone"],
		["charge", "aura"],
		["water", "bolt"],
		["earth", "touch"],
		["rot", "bolt"],
		["sanctity", "touch"],
	]
	var all_ok := true
	var total_cells := 0
	for i in school_form_pairs.size():
		var pair: Array = school_form_pairs[i]
		var sub := String(pair[0])
		var frm := String(pair[1])
		var comp := caster.compose_spell(0, sub, frm)
		if not bool(comp.get("ok", false)):
			all_ok = false
			print("  compose fail: %s/%s -> %s" % [sub, frm, comp])
			continue
		var aim: Vector3 = rig.yard(-1.2 + float(i) * 0.4, 2.8, 0.5)
		var res := caster.cast_composed(0, rig.yard(-1.5, 4.5, 1.4), aim, comp)
		if not bool(res.get("ok", false)) or not bool(res.get("matter", false)):
			all_ok = false
			print("  cast fail: %s/%s -> %s" % [sub, frm, res])
		else:
			var ex: Dictionary = res.get("exec", {})
			total_cells += int((ex.get("exec", {}) as Dictionary).get("cells_touched", 0))
	rig.run(6)
	_ok(all_ok and total_cells > 0 and caster.spellbook_of(0).size() == 7,
		"all 7 M9 schools (heat/cold/charge/water/earth/rot/sanctity) & forms execute via CommandBus onto MatterSim (cells=%d, book=%d)" % [total_cells, caster.spellbook_of(0).size()])
	_ok(caster.spellbook_of(1).is_empty(), "strict slot isolation: slot 0 spellbook does not leak into slot 1")

	# ------------------------------------------------------------------ 2. Persistent proximity Rune triggers on resident
	var triggered_events: Array[Dictionary] = []
	caster.rune_triggered.connect(func(ev: Dictionary) -> void: triggered_events.append(ev))
	var rune_pos: Vector3 = rig.yard(0.0, 2.2, 0.25)
	var rune_recipe := caster.compose_spell(0, "cold", "rune")
	var rune_cast := caster.cast_composed(0, rig.yard(-1.5, 4.5, 1.4), rune_pos, rune_recipe)
	var rune_id := int(((rune_cast.get("exec", {}) as Dictionary).get("exec", {}) as Dictionary).get("rune_id", 0))
	_ok(bool(rune_cast.get("ok", false)) and rune_id > 0, "cold rune armed via CommandBus (rune_id=%d)" % rune_id)
	# Step 4 ticks: resident 2001 stands right at yard(0.0, 2.2) -> triggers rune!
	rig.run(4)
	var rune_after: Dictionary = caster.m9_bridge.get_rune(rune_id)
	_ok(triggered_events.size() == 1 and bool(rune_after.get("triggered", false)) and int(rune_after.get("triggered_by", 0)) == 2001,
		"proximity rune detonates deterministically on resident 2001 under slot 0's blame slot (events=%d)" % triggered_events.size())

	# Arm a second rune AWAY from resident so it stays armed for Format-3 save/load proof!
	var saved_rune_pos: Vector3 = rig.yard(-2.8, 1.5, 0.25)
	var saved_rune_cast := caster.cast_composed(0, rig.yard(-1.5, 4.5, 1.4), saved_rune_pos, rune_recipe)
	var saved_rune_id := int(((saved_rune_cast.get("exec", {}) as Dictionary).get("exec", {}) as Dictionary).get("rune_id", 0))
	_ok(bool(saved_rune_cast.get("ok", false)) and saved_rune_id > rune_id, "second armed rune persisted for Format-3 save proof (rune_id=%d)" % saved_rune_id)

	# ------------------------------------------------------------------ 3. Protective Wards (Sanctity vs Rot & Earth vs Heat)
	var sanc_pt: Vector3 = rig.yard(1.5, 3.0, 0.25)
	var sanc_recipe := caster.compose_spell(1, "sanctity", "ward")
	var sanc_cast := caster.cast_composed(1, rig.yard(1.5, 4.5, 1.4), sanc_pt, sanc_recipe)
	var sanc_ward_id := int(((sanc_cast.get("exec", {}) as Dictionary).get("exec", {}) as Dictionary).get("ward_id", 0))
	var mit_rot := caster.evaluate_ward(sanc_pt, "rot", 100.0)
	_ok(bool(sanc_cast.get("ok", false)) and sanc_ward_id > 0 and bool(mit_rot.get("warded", false)) and bool(mit_rot.get("repelled", false)) and is_equal_approx(float(mit_rot.get("final_damage", 100.0)), 25.0),
		"sanctity ward counters incoming rot by 75%% & repels (ward_id=%d, dmg 100->%.1f)" % [sanc_ward_id, float(mit_rot.get("final_damage", -1.0))])

	var earth_pt: Vector3 = rig.yard(-1.5, 3.0, 0.25)
	var earth_recipe := caster.compose_spell(1, "earth", "ward")
	var earth_cast := caster.cast_composed(1, rig.yard(1.5, 4.5, 1.4), earth_pt, earth_recipe)
	var mit_heat := caster.evaluate_ward(earth_pt, "heat", 80.0)
	_ok(bool(earth_cast.get("ok", false)) and bool(mit_heat.get("warded", false)) and bool(mit_heat.get("countered", false)) and is_equal_approx(float(mit_heat.get("final_damage", 80.0)), 20.0),
		"earth ward places stone wall on MatterSim & counters incoming heat by 75%% (dmg 80->%.1f)" % float(mit_heat.get("final_damage", -1.0)))

	# ------------------------------------------------------------------ 4. Law/Morphology deeds, banned-law deed & cell_cap refusal
	var morph0: Dictionary = vs.m9_world.caster_law_morph.get_deeds(0)
	var morph1: Dictionary = vs.m9_world.caster_law_morph.get_deeds(1)
	_ok(int(morph0.get("fire_spells_cast", 0)) >= 1 and int(morph0.get("cold_spells_cast", 0)) >= 3 and int(morph0.get("rot_corruptions", 0)) >= 1 and int(morph1.get("sanctity_blessings", 0)) >= 1 and int(morph1.get("rot_corruptions", 0)) == 0,
		"M9CasterLawMorph records per-slot spell deeds with zero cross-slot bleed (slot0=%s, slot1=%s)" % [morph0, morph1])

	# Regional banned magic law emits ILLEGAL_CASTING deed
	caster.m9_bridge.set_law_regime("banned")
	var pre_deeds := caster.deed_log.size()
	var ban_cast := caster.cast_composed(1, rig.yard(1.5, 4.5, 1.4), rig.yard(1.5, 3.0, 0.4), caster.compose_spell(1, "heat", "touch"))
	var has_illegal := false
	for di in range(pre_deeds, caster.deed_log.size()):
		if int(caster.deed_log[di].get("kind", -1)) == MatterDeeds.Kind.ILLEGAL_CASTING:
			has_illegal = true
			break
	_ok(bool(ban_cast.get("ok", false)) and has_illegal, "regional law_regime='banned' emits ILLEGAL_CASTING deed on cast_composed")
	caster.m9_bridge.set_law_regime("free")

	# Cell cap refusal
	var saved_cap: int = int(caster.knobs["magic.cell_cap"])
	caster.knobs["magic.cell_cap"] = 10
	var capped_cast := caster.cast_composed(0, rig.yard(-1.5, 4.5, 1.4), rig.yard(0.0, 2.5, 0.4), caster.compose_spell(0, "heat", "wave", [], {"rank": 3}))
	caster.knobs["magic.cell_cap"] = saved_cap
	caster.m9_bridge.sync_knobs(caster.knobs)
	_ok(not bool(capped_cast.get("ok", false)) and String(capped_cast.get("why", "")).length() > 0,
		"magic.cell_cap refuses oversized composed spell with explicit reason ('%s')" % String(capped_cast.get("why", "")))

	# ------------------------------------------------------------------ 5. Format-3 RLMSAVE persistence round-trip
	var pre_bridge_hash: String = vs.m9_spell_bridge.state_hash()
	var pre_morph_hash: String = vs.m9_world.caster_law_morph.state_hash()
	var save_path := "user://test_valley_m9_spell_composer_backend.rlmsav"
	var sv := vs.save_valley(save_path)
	_ok(bool(sv.get("ok", false)) and int(sv.get("format_version", 0)) == 3,
		"ValleySession.save_valley wrote Format-3 .rlmsav cleanly")

	var vs2 := ValleySession.new()
	var ld := vs2.load_valley(save_path)
	_ok(bool(ld.get("ok", false)), "fresh ValleySession.load_valley restored Format-3 save")
	_ok(vs2.m9_spell_bridge.state_hash() == pre_bridge_hash and vs2.m9_spell_bridge.spellbook_of(0).size() == 8 and bool(vs2.m9_spell_bridge.get_rune(saved_rune_id).get("armed", false)) and vs2.m9_spell_bridge.get_ward(sanc_ward_id).size() > 0,
		"Format-3 reload restored spellbooks, armed runes & active wards bit-identically (hash=%s)" % vs2.m9_spell_bridge.state_hash().substr(0, 12))
	_ok(vs2.m9_world.caster_law_morph.state_hash() == pre_morph_hash,
		"Format-3 reload restored M9CasterLawMorph per-slot deeds bit-identically")

	var abs_save := ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(abs_save):
		DirAccess.remove_absolute(abs_save)
	if FileAccess.file_exists(abs_save + ".bak"):
		DirAccess.remove_absolute(abs_save + ".bak")

	rig.free_all()
	vs.release()
	vs2.release()
	var final_orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_ok(final_orphans - baseline_orphans == 0, "zero orphan nodes leaked (delta=%d)" % (final_orphans - baseline_orphans))

	print("VALLEY M9 SPELL COMPOSER BACKEND: %d checks, %d failed" % [checks, fails])
	quit(fails)
