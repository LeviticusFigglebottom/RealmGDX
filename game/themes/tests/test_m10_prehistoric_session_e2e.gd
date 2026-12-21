extends SceneTree
## M10 Second-Theme Live Session E2E Gate (Prehistoric on Live ValleySession + Format-3 Save/Reload).
## Proves that booting a live 2-slot ValleySession under `theme_id = "prehistoric"` activates
## ThemeData, loads prehistoric theme tables with graceful fallback to default data, runs live
## Chronicle barter markets + CommandBus crafting/property/M9 magic without core forks, and
## persists/restores `theme_id = "prehistoric"` through both the Format-3 RLMSAVE header and TRVL chunk.
##
## Run:
##   godot --headless --path game -s res://themes/tests/test_m10_prehistoric_session_e2e.gd

const _ValleySession := preload("res://scenes/valley/valley_session.gd")
const _Rig := preload("res://scenes/valley/tests/valley_magic_rig.gd")
const STUB_DIR := "themes/prehistoric"   # the shipped theme folder data/themes/prehistoric (DataRoot-relative)

var _checks := 0
var _fails := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _check(ok: bool, msg: String) -> void:
	_checks += 1
	if ok:
		print("ok   %s" % msg)
	else:
		_fails += 1
		print("FAIL %s" % msg)


func _run() -> void:
	var orphans_before := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))

	# 1. Register Prehistoric pack into ThemeRegistry & ThemeOpRegistry + point ThemeData pack root at fixture.
	var reg := ThemeRegistry.new()
	var ops := ThemeOpRegistry.new()
	var reg_res := PrehistoricThemePack.register_into(reg, ops)
	var pre_pack: Dictionary = reg.get_pack("prehistoric")
	_check(bool(reg_res.get("ok", false)) and not pre_pack.is_empty(),
		"PrehistoricThemePack registered cleanly into ThemeRegistry + ThemeOpRegistry (%d ops)" % (reg_res.get("registered_ops", []) as Array).size())

	ThemeData.set_pack_root("prehistoric", STUB_DIR)
	StructureRegistry.clear_cache()

	# 2. Boot a live 2-slot ValleySession under theme_id = "prehistoric".
	var vs: Variant = _ValleySession.new()
	var boot_res: Dictionary = vs.boot({
		"preset": "old_empire",
		"seed": 42,
		"jump_in_year": 1,
		"theme_id": "prehistoric",
		"player_slots": [0, 1],
		"starting_coin": 2000,
		"threads": 2,
	})
	_check(bool(boot_res.get("ok", false)) and String(boot_res.get("theme_id", "")) == "prehistoric",
		"ValleySession booted live 2-slot Chronicle world with theme_id='prehistoric' (err=%s)" % String(boot_res.get("error", "")))
	_check(vs.theme_id == "prehistoric" and vs.game_session.theme_id == "prehistoric" and ThemeData.active_id() == "prehistoric",
		"ValleySession, GameSession, and ThemeData all synchronized to active_id='prehistoric'")

	# 3. Verify prehistoric theme tables resolve live while missing files fall back to default theme.
	StructureRegistry.clear_cache()
	var ev := ChronicleFormat.parse_event_line("CROWN Hedda takes the staff of Belmere")
	var prize := String(QuestDirector._prose("bindings").get("prize", ""))
	var pit_arch := String(StructureRegistry.furnish_archetypes().get(&"pit_dwelling", &""))
	var fallback_heraldry: Variant = ThemeData.load_json("structures/heraldry.json")
	_check(String(ev.get("tag_label", "")) == "Chief's Staff" and prize == "red ochre" and pit_arch != "",
		"live prehistoric tables active (CROWN='%s', prize='%s', pit_dwelling='%s')" % [String(ev.get("tag_label", "")), prize, pit_arch])
	_check(fallback_heraldry is Dictionary and not (fallback_heraldry as Dictionary).is_empty(),
		"missing prehistoric file (structures/heraldry.json) falls back gracefully to default theme data")

	# 4. Verify live Chronicle settlement feeds BarterPriceEngine with zero minted currency & unchanged hash.
	var hash_before := String(vs.chronicle.call(&"state_hash"))
	var live_snap := BarterPriceEngine.snapshot_from_chronicle(vs.chronicle, vs.active_settlement_id)
	var mk_pre := BarterPriceEngine.present_market(live_snap, pre_pack)
	var quote := BarterPriceEngine.quote_trade_by_id(mk_pre, pre_pack, "mammoth_hide", 2.0, "obsidian")
	var hash_after := String(vs.chronicle.call(&"state_hash"))
	_check(bool(live_snap.get("ok", false)) and bool(mk_pre.get("is_barter", false))
		and int(mk_pre.get("minted_units", -1)) == 0 and bool(quote.get("ok", false))
		and float(quote.get("currency_exchanged", -1.0)) == 0.0 and hash_before == hash_after,
		"live Chronicle settlement feeds prehistoric barter market (minted=0, quote='%s', hash unchanged)" % String(quote.get("summary", "")))

	# 5. Verify core gameplay verbs (forging + M9 spell composer) execute cleanly under prehistoric theme.
	var forge_res: Dictionary = vs.submit_sim_command(0, &"forge_item", {
		"base": "wpn.blade.arming",
		"inputs": [{"material": "ferrous.bog", "share": 0.875}, {"material": "add.silver_dust", "share": 0.125}],
		"process": {"hs": "hs.charcoal", "bellows": true, "quench": "q.oil", "temper": "t.straw", "folds": 3, "skill": 55, "tool_q": 0.6, "station": "st.forge"},
	})
	var forged_id := int((forge_res.get("result", {}) as Dictionary).get("item_id", 0))
	_check(bool(forge_res.get("ok", false)) and forged_id != 0,
		"slot 0 CommandBus forge_item succeeded cleanly under prehistoric theme (id=%d)" % forged_id)

	var mreg := MatterRegistry.new().load_all()
	var mdata := MagicData.new().load_all()
	var rig: RefCounted = _Rig.new()
	rig.setup({"magic.schools": M9SpellComposer.M9_SCHOOLS.duplicate()}, mreg, mdata)
	var caster: ValleySpellCaster = rig.caster
	caster.bind_session(vs)
	caster.knobs["magic.schools"] = M9SpellComposer.M9_SCHOOLS.duplicate()
	caster.m9_bridge.sync_knobs(caster.knobs)
	rig.player(1, 1002, rig.yard(1.5, 4.5))
	rig.run(2)
	caster.will_of(1002)["max"] = 200.0
	caster.will_of(1002)["cur"] = 200.0
	var comp := caster.compose_spell(1, "heat", "bolt")
	var cast_res: Dictionary = caster.cast_composed(1, rig.yard(1.5, 4.5, 1.4), rig.yard(0.0, 2.5, 0.5), comp)
	var cells_touched := int(((cast_res.get("exec", {}) as Dictionary).get("exec", {}) as Dictionary).get("cells_touched", 0))
	_check(bool(comp.get("ok", false)) and bool(cast_res.get("ok", false)) and cells_touched > 0,
		"slot 1 M9 spell composer cast_composed('heat','bolt') succeeded under prehistoric theme (cells=%d)" % cells_touched)

	# 6. Verify UiSkin builds a WCAG-compliant prehistoric Theme cleanly.
	var skin_val := PrehistoricThemePack.validate_ui_skin()
	var ui_theme := PrehistoricThemePack.build_ui_theme()
	_check(bool(skin_val.get("ok", false)) and ui_theme != null,
		"PrehistoricThemePack UiSkin validated (WCAG ok=%s) and built Theme" % str(skin_val.get("ok", false)))

	# 7. Save Format-3 RLMSAVE and verify `theme_id == "prehistoric"` in header + TRVL.
	var save_path := "user://test_m10_prehistoric_session_e2e.rlmsav"
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	var save_res: Dictionary = vs.save_valley(save_path, {"save_kind": "manual", "note": "m10_prehistoric_e2e"})
	var hdr: Dictionary = (save_res.get("envelope", {}) as Dictionary).get("header", {})
	var saved_ch_hash := String(vs.chronicle.call(&"state_hash"))
	var saved_ldgr_hash: int = vs.m9_world.item_ledger.slot_hash(0)
	_check(bool(save_res.get("ok", false)) and String(hdr.get("theme_id", "")) == "prehistoric",
		"Format-3 save_valley recorded theme_id='prehistoric' in RLMSAVE envelope header")

	# 8. Switch ThemeData back to default, boot a fresh ValleySession, and reload the Format-3 save.
	ThemeData.set_active("")
	StructureRegistry.clear_cache()
	_check(ThemeData.active_id() == ThemeData.DEFAULT_ID,
		"ThemeData reset back to default before Format-3 reload")

	var vs2: Variant = _ValleySession.new()
	var load_res: Dictionary = vs2.load_valley(save_path)
	StructureRegistry.clear_cache()
	var ev2 := ChronicleFormat.parse_event_line("CROWN Hedda takes the staff of Belmere")
	var prize2 := String(QuestDirector._prose("bindings").get("prize", ""))
	var reloaded_ch_hash := String(vs2.chronicle.call(&"state_hash"))
	var reloaded_ldgr_hash: int = vs2.m9_world.item_ledger.slot_hash(0)
	_check(bool(load_res.get("ok", false)) and String(load_res.get("theme_id", "")) == "prehistoric"
		and vs2.theme_id == "prehistoric" and vs2.game_session.theme_id == "prehistoric"
		and ThemeData.active_id() == "prehistoric",
		"fresh ValleySession.load_valley restored theme_id='prehistoric' across session + ThemeData")
	_check(String(ev2.get("tag_label", "")) == "Chief's Staff" and prize2 == "red ochre",
		"reloaded session immediately resolves prehistoric tables (CROWN='%s', prize='%s')" % [String(ev2.get("tag_label", "")), prize2])
	_check(reloaded_ch_hash == saved_ch_hash and reloaded_ldgr_hash == saved_ldgr_hash,
		"Format-3 reload preserved Chronicle hash & slot 0 forged item ledger bit-identically")

	# Cleanup cleanly so no global ThemeData state or orphan nodes leak.
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	var bak_path := save_path + ".bak"
	if FileAccess.file_exists(bak_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(bak_path))
	rig.free_all()
	caster = null
	rig = null
	vs.release()
	vs2.release()
	vs = null
	vs2 = null
	ThemeData.set_pack_root("prehistoric", "")
	ThemeData.set_active("")
	StructureRegistry.clear_cache()

	var orphans_after := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_check(orphans_after == orphans_before,
		"zero orphan nodes leaked (delta=%d)" % (orphans_after - orphans_before))

	print("M10 PREHISTORIC LIVE SESSION E2E: %d checks, %d failed" % [_checks, _fails])
	quit(0 if _fails == 0 else 1)
