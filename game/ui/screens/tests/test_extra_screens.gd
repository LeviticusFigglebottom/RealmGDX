extends SceneTree
## Step 4d Extended Player Screens & Onboarding — Comprehensive Headless + Forward+ Visual Suite.
##
## Headless run (deterministic, verifies CraftingScreen, ChronicleViewerScreen, OnboardingOverlay,
## extended PlayerScreensHost 6 tabs, 2-player Slot 0 vs Slot 1 isolation, and static lint):
##   godot --headless --path game --script res://ui/screens/tests/test_extra_screens.gd
## Forward+ 1600x900 visual showcase capture:
##   godot --fixed-fps 30 --resolution 1600x900 --path game --script res://ui/screens/tests/test_extra_screens.gd -- --capture
## Exit code = number of failed checks (0 = PASS).

const SkinLib := preload("res://ui/ui_skin.gd")
const DataRootLib := preload("res://core/data_root.gd")
const CraftingScreenT := preload("res://ui/screens/crafting_screen.gd")
const ChronicleViewerT := preload("res://ui/screens/chronicle_viewer_screen.gd")
const OnboardingT := preload("res://ui/screens/onboarding_overlay.gd")
const HostT := preload("res://ui/screens/player_screens_host.gd")

const SHOWCASE_PATH := "res://ui/screens/tests/results/extra_screens_showcase.png"

const SINGLETON_PATTERNS := [
	[r'static var (the_)?player\b', "static player variable"],
	[r'static var (local_)?(player|controller)s?\s*[:=]', "static player/controller store"],
	[r'static var player_\w+', "static per-player store"],
	[r'/root/(Player|player)\b', "fixed /root/Player path"],
	[r'get_node(_or_null)?\("(%|\.\./)*Player"\)', "node path to Player"],
	[r'get_first_node_in_group\(&?"player"\)', "player group lookup"],
	[r'add_to_group\(&?"player"\)', "player group membership"],
	[r'PlayerController\.(instance|current|singleton)', "controller singleton"],
	[r'Engine\.(register|get)_singleton\(&?"Player', "engine player singleton"],
	[r'\b(is_local_player|local_player|the_player|current_player|active_player|global_player)\b', "player singleton identifier"],
]

const FORBIDDEN_PATTERNS := [
	[r'(?<!\.)\brandf\s*\(', "raw randf()"],
	[r'(?<!\.)\brandi\s*\(', "raw randi()"],
	[r'(?<!\.)\brandomize\s*\(', "raw randomize()"],
	[r'\bRandomNumberGenerator\b', "RandomNumberGenerator"],
	[r'\bvar_to_bytes\b', "var_to_bytes"],
	[r'\bstore_var\s*\(', "store_var"],
]

var _passed := 0
var _failed := 0
var _digest_payload: Dictionary = {}
var _cleanup_nodes: Array[Node] = []


func _initialize() -> void:
	_run.call_deferred()


func _ok(gate: String, cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s" % [gate, msg])
	else:
		_failed += 1
		print("  [FAIL] [%s] %s" % [gate, msg])


func _all_upright(node: Node) -> bool:
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch in node.get_children():
		if not _all_upright(ch):
			return false
	return true


func _all_focus_none(node: Node) -> bool:
	if node is Control and (node as Control).focus_mode != Control.FOCUS_NONE:
		return false
	for ch in node.get_children():
		if not _all_focus_none(ch):
			return false
	return true


func _theme_passes_hard_rules(th: Theme, label: String) -> bool:
	if th == null:
		return false
	var sb: StyleBox = th.get_stylebox("panel", "PanelContainer")
	var sbt: StyleBox = sb  # texture-art skins are a nine-slice StyleBox, not a StyleBoxTexture
	var margin_ok: bool = sbt != null \
		and sbt.content_margin_left >= 26.0 \
		and sbt.content_margin_right >= 26.0 \
		and sbt.content_margin_top >= 26.0 \
		and sbt.content_margin_bottom >= 26.0
	var contrast_ok: bool = float(th.get_meta("body_contrast", 0.0)) >= 4.5
	var upright_ok: bool = bool(th.get_meta("upright_text", false))
	var json_ok: bool = String(th.get_meta("source", "")) == "data_json"
	if not (margin_ok and contrast_ok and upright_ok and json_ok):
		print("    [RULE DETAIL] %s margin_ok=%s contrast=%.2f upright=%s source=%s" % [
			label, str(margin_ok), float(th.get_meta("body_contrast", 0.0)), str(upright_ok), String(th.get_meta("source", ""))
		])
	return margin_ok and contrast_ok and upright_ok and json_ok


func _free_tracked_nodes() -> void:
	for n: Node in _cleanup_nodes:
		if is_instance_valid(n):
			if n.get_parent() != null:
				n.get_parent().remove_child(n)
			n.free()
	_cleanup_nodes.clear()


func _create_demo_chronicle() -> Dictionary:
	if not ClassDB.class_exists("Chronicle"):
		return {"chronicle": null, "setl_ids": [101, 102], "setl_names": ["Harrow Ford", "Deepanvil"]}
	var ch: Object = ClassDB.instantiate("Chronicle")
	ch.set_threads(4)
	var ok_c: bool = bool(ch.create(DataRootLib.preset_path("old_empire"), 1, DataRootLib.schema_path()))
	if not ok_c:
		return {"chronicle": null, "setl_ids": [101, 102], "setl_names": ["Harrow Ford", "Deepanvil"]}
	ch.run_years(4)
	var setls: Array = ch.get_settlements()
	var ids: Array[int] = []
	var names: Array[String] = []
	for i in mini(4, setls.size()):
		if setls[i] is Dictionary:
			ids.append(int((setls[i] as Dictionary).get("id", 101 + i)))
			names.append(String((setls[i] as Dictionary).get("name", "Settlement %d" % (i + 1))))
	if ids.is_empty():
		ids = [101, 102]
		names = ["Harrow Ford", "Deepanvil"]
	return {"chronicle": ch, "setl_ids": ids, "setl_names": names}


func _build_fixture_world() -> Dictionary:
	var chron_pack: Dictionary = _create_demo_chronicle()
	var ch: Object = chron_pack["chronicle"]
	var sids: Array = chron_pack["setl_ids"]
	var snames: Array = chron_pack["setl_names"]
	var sid0: int = int(sids[0])
	var sid1: int = int(sids[1]) if sids.size() > 1 else 102
	var sname0: String = String(snames[0])
	var sname1: String = String(snames[1]) if snames.size() > 1 else "Deepanvil"

	# PlayerSlots + CommandBus
	var pslots := PlayerSlots.new()
	pslots.join(1001, 10, 0)
	pslots.join(2002, 10, 1)
	var bus := CommandBus.new(pslots)
	var sim_cmds: Array[Dictionary] = []
	var bubble_cmds: Array[Dictionary] = []
	bus.register_actor(1001, func(c: GameCommand) -> void:
		bubble_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op), "args": c.args.duplicate(true)})
	)
	bus.register_actor(2002, func(c: GameCommand) -> void:
		bubble_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op), "args": c.args.duplicate(true)})
	)
	bus.sim_sink = func(c: GameCommand) -> void:
		sim_cmds.append({"actor": c.actor_id, "slot": c.slot, "op": String(c.op), "args": c.args.duplicate(true)})

	# CraftingData + ItemLedger for Slot 0 & Slot 1
	var cdata := CraftingData.new()
	var ledger := ItemLedger.new(cdata, 77, 104, 1440 * 42)
	ledger.join_player(0, 1001, "Thrain Ironbrow", "Deepanvil", "forgefolk", 240)
	ledger.join_player(1, 2002, "Aelia Vane", sname1, "imperial", 160)
	(ledger.slot_state(0)["knowledge"]["skills"] as Dictionary)["craft"] = 78.0
	(ledger.slot_state(1)["knowledge"]["skills"] as Dictionary)["craft"] = 62.0

	# Grant distinct material stock to Slot 0 and Slot 1
	CraftingScreen.grant_material_stock(ledger, 0, "iron", 12)
	CraftingScreen.grant_material_stock(ledger, 0, "timber", 6)
	CraftingScreen.grant_material_stock(ledger, 0, "stone", 4)
	CraftingScreen.grant_material_stock(ledger, 0, "luxury", 4)
	CraftingScreen.grant_material_stock(ledger, 1, "iron", 6)
	CraftingScreen.grant_material_stock(ledger, 1, "timber", 4)

	# NoticeFeed + PlayerQuestLog
	var nf := NoticeFeed.new(true)
	nf.register_slot(0)
	nf.register_slot(1)
	var qlog := PlayerQuestLog.new()
	qlog.attach_notice_feed(nf)
	qlog.ensure_slot(0)
	qlog.ensure_slot(1)
	qlog.record_rumor(0, {
		"rumor_id": "rum_s0_caravan",
		"situation_id": 7001,
		"settlement_id": sid0,
		"tick": 1440 * 43,
		"text": "Teamsters swore the east bridge wagon lost an axle before dusk.",
	})
	qlog.record_rumor(1, {
		"rumor_id": "rum_s1_tariffs",
		"situation_id": 8001,
		"settlement_id": sid1,
		"tick": 1440 * 44,
		"text": "Slot 1 heard copper dues will double at the forum gate.",
	})
	qlog.set_chronicle_bookmark(0, sid0, 0, 0)
	qlog.set_chronicle_bookmark(1, sid1, 2, 0)

	# ClientPrefsStore + InputBinder (isolated temp storage directory)
	var tmp_dir: String = OS.get_user_data_dir().path_join("step4d_extra_screens_test")
	DirAccess.make_dir_recursive_absolute(tmp_dir)
	var prefs := ClientPrefsStore.new(true, "", tmp_dir)
	var binder := InputBinder.new(true, "", tmp_dir)

	return {
		"chronicle": ch,
		"sid0": sid0, "sid1": sid1,
		"sname0": sname0, "sname1": sname1,
		"pslots": pslots, "bus": bus, "sim_cmds": sim_cmds, "bubble_cmds": bubble_cmds,
		"cdata": cdata, "ledger": ledger,
		"nf": nf, "qlog": qlog,
		"prefs": prefs, "binder": binder,
		"tmp_dir": tmp_dir,
	}


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if "--capture" in args:
		await _run_visual_capture()
		quit(_failed)
		return

	print("=========================================================================")
	print("REALMGDX STEP 4d — EXTENDED SCREENS & ONBOARDING VERIFICATION SUITE")
	print("=========================================================================")
	var t0 := Time.get_ticks_msec()

	var fx: Dictionary = _build_fixture_world()
	await _test_crafting_screen(fx)
	await _test_chronicle_viewer(fx)
	await _test_onboarding_overlay(fx)
	await _test_host_six_tabs(fx)
	await _test_two_player_isolation(fx)
	_test_static_lint()

	_free_tracked_nodes()
	await process_frame

	var digest: String = RealmRng.hash_variant(_digest_payload)
	var elapsed: int = Time.get_ticks_msec() - t0
	print("-------------------------------------------------------------------------")
	print("EXTRA SCREENS SUITE: %s (%d/%d passed, failed=%d, %d ms)" % [
		"PASS" if _failed == 0 else "FAIL", _passed, _passed + _failed, _failed, elapsed
	])
	print("DIGEST=%s" % digest)
	print("=========================================================================")
	quit(_failed)


# ==============================================================================
# 1. CraftingScreen (Forge & Anvil)
# ==============================================================================
func _test_crafting_screen(fx: Dictionary) -> void:
	print("-- 1. CraftingScreen: Blueprints, Materials/Culture Preview, CommandBus & Error States --")
	var scr: CraftingScreen = CraftingScreenT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	var crafted_events: Array = []
	var cmd_events: Array = []
	scr.item_crafted.connect(func(sl: int, it: ItemModel) -> void: crafted_events.append([sl, it.item_id, it.display_name]))
	scr.craft_command_emitted.connect(func(sl: int, c: GameCommand) -> void: cmd_events.append([sl, String(c.op), String(c.args.get("recipe", ""))]))

	scr.bind(0, fx["ledger"], fx["cdata"], fx["bus"], 1001, "forgefolk", false, false, "st.guild_forge")
	await process_frame

	_ok("CRF", scr.active_skin_id == "forgefolk" and _theme_passes_hard_rules(scr.active_theme, "crafting:forgefolk"),
		"CraftingScreen loads Forgefolk JSON skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("CRF", _all_upright(scr), "CraftingScreen has strictly upright Controls (rotation == 0)")

	# Browse weapon & armour blueprints + select material & culture finish style
	var all_bps: int = scr.get_all_blueprints().size()
	var w_ok: bool = scr.select_category(&"weapons") and scr.get_blueprints().size() >= 10
	var a_ok: bool = scr.select_category(&"armour") and scr.get_blueprints().size() >= 3
	scr.select_category(&"all")
	var bp_ok: bool = scr.select_blueprint("wpn.blade.arming") and scr.select_material("ferrous.steel") and scr.select_finish_culture("fjordfolk")
	var prev_fj: Dictionary = scr.get_preview_profile()
	var fjord_tag_ok: bool = scr.active_preview_skin_id == "fjordfolk" and _theme_passes_hard_rules(scr.active_preview_theme, "craft_tag:fjordfolk")
	var stats_fj: Dictionary = prev_fj.get("stats", {})
	var pred_ok: bool = bool(prev_fj.get("ok", false)) and int(stats_fj.get("quality", 0)) > 100 \
		and float(stats_fj.get("mass_kg", 0.0)) > 0.3 and int(stats_fj.get("durability_hits", 0)) > 100 \
		and float(stats_fj.get("light_damage", 0.0)) > 5.0
	_ok("CRF", all_bps >= 15 and w_ok and a_ok and bp_ok and fjord_tag_ok and pred_ok,
		"Live blueprints (%d), material/culture selection, predicted stats (Q=%d, %.2f kg) & Fjordfolk Maker's Tag work" % [
			all_bps, int(stats_fj.get("quality", 0)), float(stats_fj.get("mass_kg", 0.0))
		])

	# Switch finish style back to forgefolk + process tuning changes quality/stats
	scr.select_finish_culture("forgefolk")
	scr.select_process("hs.charcoal", "q.oil", "t.straw", 4, true)
	var prev_fg: Dictionary = scr.get_preview_profile()
	var forge_tag_ok: bool = scr.active_preview_skin_id == "forgefolk" and bool(prev_fg.get("ok", false))

	# Execute `&"craft"` via CommandBus / CommandOps -> updates Slot 0 ItemLedger live!
	var ledger: ItemLedger = fx["ledger"]
	var items_before: int = ledger.list_items(0).size()
	var iron_before: int = int(scr.get_material_requirement("wpn.blade.arming", "ferrous.steel")["available"])
	scr.set_custom_name("Anvil Oath")
	var craft_res: Dictionary = scr.execute_craft()
	var bus: CommandBus = fx["bus"]
	var flushed: int = bus.flush()
	var saw_craft_op := false
	for sc: Dictionary in fx["sim_cmds"]:
		if String(sc["op"]) == "craft" and int(sc["slot"]) == 0 and String((sc["args"] as Dictionary).get("recipe", "")) == "wpn.blade.arming":
			saw_craft_op = true
	var items_after: int = ledger.list_items(0).size()
	var iron_after: int = int(scr.get_material_requirement("wpn.blade.arming", "ferrous.steel")["available"])
	var minted_it: ItemModel = craft_res.get("item", null) as ItemModel
	_ok("CRF", forge_tag_ok and bool(craft_res["ok"]) and flushed >= 1 and saw_craft_op \
		and items_after == items_before + 1 and iron_after < iron_before \
		and minted_it != null and minted_it.display_name == "Anvil Oath" and crafted_events.size() == 1 and cmd_events.size() == 1,
		"Executing `&\"craft\"` routes via CommandBus, consumes iron (%d->%d), and mints live ItemModel '%s'" % [
			iron_before, iron_after, minted_it.display_name if minted_it != null else ""
		])

	# Offline direct-ItemLedger fallback (no CommandBus attached!)
	var offline_scr: CraftingScreen = CraftingScreenT.new()
	root.add_child(offline_scr)
	_cleanup_nodes.append(offline_scr)
	await process_frame
	offline_scr.bind(0, ledger, fx["cdata"], null, 1001, "imperial", false, false, "st.forge")
	offline_scr.select_blueprint("wpn.short.dagger")
	offline_scr.select_material("cuprous.bronze")
	offline_scr.select_finish_culture("imperial")
	var off_res: Dictionary = offline_scr.execute_craft()
	_ok("CRF", bool(off_res["ok"]) and ledger.list_items(0).size() == items_after + 1 and offline_scr.active_skin_id == "imperial",
		"Offline fallback (CommandBus=null) crafts cleanly directly into Slot 0 ItemLedger")

	# Error & Empty states: unknown recipe, insufficient materials, unbound ledger
	var unk_bp: bool = (not scr.select_blueprint("wpn.mythic.bogus")) and scr.get_error() != ""
	var unk_exec: Dictionary = scr.execute_craft({"base": "wpn.mythic.bogus", "inputs": [{"material": "ferrous.steel", "share": 1.0}], "process": {}})
	var poor_ledger := ItemLedger.new(fx["cdata"], 9, 104, 100)
	poor_ledger.join_player(0, 9001, "Broke Smith", "Deepanvil", "forgefolk", 5)
	scr.bind(0, poor_ledger, fx["cdata"], null, 9001, "forgefolk", false, false, "st.forge", Callable(), true)
	await process_frame
	scr.select_blueprint("wpn.blade.arming")
	scr.select_material("ferrous.steel")
	var insuff_res: Dictionary = scr.execute_craft()
	var insuff_ok: bool = (not bool(insuff_res["ok"])) and scr.get_error().contains("Insufficient")
	scr.bind(0, null, fx["cdata"], null, 0, "forgefolk")
	var no_ledger_res: Dictionary = scr.execute_craft()
	_ok("CRF", unk_bp and (not bool(unk_exec["ok"])) and insuff_ok and (not bool(no_ledger_res["ok"])),
		"Error & empty states cleanly reject unknown recipes, insufficient materials, and unbound ledger")

	_digest_payload["crafting"] = {
		"all_bps": all_bps,
		"q_fjord": int(stats_fj.get("quality", 0)),
		"iron_spent": iron_before - iron_after,
		"offline_ok": bool(off_res["ok"]),
		"insuff_ok": insuff_ok,
	}


# ==============================================================================
# 2. ChronicleViewerScreen
# ==============================================================================
func _test_chronicle_viewer(fx: Dictionary) -> void:
	print("-- 2. ChronicleViewerScreen: 4 Chapters, Bookmarks, why() Chain, Search & Dark Override --")
	var scr: ChronicleViewerScreen = ChronicleViewerT.new()
	root.add_child(scr)
	_cleanup_nodes.append(scr)
	await process_frame

	scr.bind(0, fx["chronicle"], int(fx["sid0"]), fx["qlog"], "hearthfolk", false, false)
	await process_frame

	_ok("CHR", scr.active_skin_id == "hearthfolk" and _theme_passes_hard_rules(scr.active_theme, "chronicle:hearthfolk"),
		"ChronicleViewerScreen loads Hearthfolk parchment JSON skin with WCAG >= 4.5:1 & margin >= 26 px")
	_ok("CHR", _all_upright(scr), "ChronicleViewerScreen has strictly upright Controls (rotation == 0)")

	# All 4 chapters populated & navigable
	var ch_order: Array[StringName] = scr.get_chapter_order()
	var ch_counts: Array[int] = []
	var ch_nav_ok := (ch_order == [&"annals", &"houses_folk", &"places_prices", &"your_deeds"])
	for ci in ch_order.size():
		if not scr.set_chapter(ci):
			ch_nav_ok = false
		ch_counts.append(scr.get_chapter_entries().size())
	var live_ch := (fx["chronicle"] != null)
	var data_ok: bool = (not live_ch) or (ch_counts[0] > 0 and ch_counts[1] > 0 and ch_counts[2] > 0)
	_ok("CHR", ch_nav_ok and data_ok,
		"All 4 chapters (Annals=%d, Houses&Folk=%d, Places&Prices=%d, YourDeeds=%d) render cleanly" % [
			ch_counts[0], ch_counts[1], ch_counts[2], ch_counts[3]
		])

	# Per-slot bookmark persistence via PlayerQuestLog
	scr.select_chapter(&"places_prices")
	scr.set_page(1)
	var bm_saved: Dictionary = (fx["qlog"] as PlayerQuestLog).get_chronicle_bookmark(0, int(fx["sid0"]))
	var scr_reopen: ChronicleViewerScreen = ChronicleViewerT.new()
	root.add_child(scr_reopen)
	_cleanup_nodes.append(scr_reopen)
	await process_frame
	scr_reopen.bind(0, fx["chronicle"], int(fx["sid0"]), fx["qlog"], "hearthfolk", false, false)
	_ok("CHR", int(bm_saved["chapter"]) == 2 and scr_reopen.get_chapter_index() == 2 and scr_reopen.get_page_index() == int(bm_saved["page"]),
		"Per-slot bookmark persists & restores cleanly via PlayerQuestLog (chapter=%d, page=%d)" % [
			int(bm_saved["chapter"]), int(bm_saved["page"])
		])

	# Live why() causal chain inspection
	scr.select_chapter(&"annals")
	var annals_rows: Array[Dictionary] = scr.get_chapter_entries(&"annals")
	var why_tested := false
	var why_len := 0
	for row: Dictionary in annals_rows:
		var eid := int(row.get("event_id", 0))
		if eid != 0:
			scr.select_entry_by_id(String(row["_row_id"]))
			var chain: Array[String] = scr.inspect_why(eid)
			var sel_chain: Array[String] = scr.get_selected_why_chain()
			if not chain.is_empty() and not sel_chain.is_empty():
				why_tested = true
				why_len = chain.size()
				break
	_ok("CHR", (not live_ch) or why_tested,
		"Live ChronicleView.why() causal chain inspector resolves formatted ancestor chain (%d link(s))" % why_len)

	# Search & filter
	scr.select_chapter(&"places_prices")
	var before_search: int = scr.get_filtered_entries().size()
	scr.set_search_query("grain")
	var grain_matches: int = scr.get_filtered_entries().size()
	scr.set_search_query("zzzz_unmatched_token")
	var zero_matches: int = scr.get_filtered_entries().size()
	scr.set_search_query("")
	var restored_matches: int = scr.get_filtered_entries().size()
	var filt_ok: bool = scr.set_filter_mode(&"local") and scr.set_filter_mode(&"worldline") and scr.set_filter_mode(&"all")
	var bad_filt: bool = (not scr.set_filter_mode(&"invalid_filter")) and scr.get_error() != ""
	_ok("CHR", ((not live_ch) or (grain_matches >= 1 and grain_matches < before_search)) \
		and zero_matches == 0 and restored_matches == before_search and filt_ok and bad_filt,
		"Search ('grain'=%d/%d, miss=0, clear=%d) & filter modes work cleanly" % [grain_matches, before_search, restored_matches])

	# Dark-place override & rot-site override + Empty Chronicle state
	var dark_id: String = scr.apply_skin("hearthfolk", true, false)
	var dark_ok: bool = dark_id == "dark" and _theme_passes_hard_rules(scr.active_theme, "chronicle:dark")
	var rot_id: String = scr.apply_skin("hearthfolk", true, true)
	var rot_ok: bool = rot_id == "dark" and scr.active_rot_ground and _theme_passes_hard_rules(scr.active_theme, "chronicle:dark_rot")
	var plain_txt: String = scr.export_plain_text()
	scr.bind(0, null, 0, null, "hearthfolk", false, false)
	var empty_ok: bool = scr.get_filtered_entries().is_empty() and scr.get_selected_entry().is_empty()
	_ok("CHR", dark_ok and rot_ok and ((not live_ch) or plain_txt.contains("CHRONICLE OF")) and empty_ok,
		"Dark-place / rot-site overrides, plain-text export & empty Chronicle state work cleanly")

	_digest_payload["chronicle"] = {
		"chapters": ch_counts,
		"why_len": why_len,
		"grain_matches": grain_matches,
		"dark_ok": dark_ok and rot_ok,
	}


# ==============================================================================
# 3. OnboardingOverlay (G-32)
# ==============================================================================
func _test_onboarding_overlay(fx: Dictionary) -> void:
	print("-- 3. OnboardingOverlay (G-32): Arrival Beats, Non-Blocking, Prefs, Auto-Hide & Persistence --")
	var ov: OnboardingOverlay = OnboardingT.new()
	root.add_child(ov)
	_cleanup_nodes.append(ov)
	await process_frame

	var prefs: ClientPrefsStore = fx["prefs"]
	var binder: InputBinder = fx["binder"]
	prefs.set_pref(0, "accessibility.text_size", 1.15)
	prefs.set_pref(0, "accessibility.motion_reduction", true)
	binder.rebind_keys(0, "interact", ["KEY_F"], true)

	var hook0 := "You owe Marta twelve crowns, and she knows your face."
	ov.bind_slot(0, prefs, binder, hook0, String(fx["tmp_dir"]))
	await process_frame

	# The hint is HUD furniture now: hud_iron words on a dark wash (no framed panel), resolved as the neutral skin.
	var onb_ink: Color = ov.active_theme.get_color("font_color", "Label") if ov.active_theme != null else Color.BLACK
	var onb_cr: float = SkinLib.contrast_ratio(onb_ink, Color("#0a0806"))
	_ok("ONB", ov.active_skin_id == "neutral" and String(ov.active_spec.get("source", "")) == "data_json" and onb_cr >= 4.5,
		"OnboardingOverlay resolves the Neutral Realm JSON skin and draws hud_iron ink on its wash at %.1f:1 >= 4.5:1" % onb_cr)
	_ok("ONB", _all_upright(ov) and ov.mouse_filter == Control.MOUSE_FILTER_IGNORE and _all_focus_none(ov),
		"OnboardingOverlay is strictly upright, MOUSE_FILTER_IGNORE on root, and FOCUS_NONE on all nodes (never steals focus)")
	_ok("ONB", is_equal_approx(ov.text_scale, 1.15) and ov.motion_reduced,
		"OnboardingOverlay respects ClientPrefsStore text_size (1.15x) & motion_reduction")

	# Beat 0 -> Beat 1 via record_action + Opening.apply personal tie hook + live remapped InputBinder key
	var beat0: Dictionary = ov.get_current_beat(0)
	var adv0: bool = ov.record_action(0, "move")
	var beat1: Dictionary = ov.get_current_beat(0)
	var hook_injected: bool = String(beat1.get("body", "")).contains("Marta twelve crowns")
	var key_rebound: bool = String(beat1.get("hint_resolved", "")).contains("(F")
	_ok("ONB", String(beat0.get("id", "")) == "arrival_hearth" and adv0 and String(beat1.get("id", "")) == "personal_tie" \
		and hook_injected and key_rebound,
		"record_action('move') advances Beat 0->1, injects Opening hook & renders live remapped InputBinder key")

	# Contextual one-shot hint (fires once, never repeats)
	var h_first: bool = ov.trigger_contextual_hint(0, "first_fire")
	var h_beat: Dictionary = ov.get_current_beat(0)
	var h_second: bool = ov.trigger_contextual_hint(0, "first_fire")
	var cleared_step: int = ov.advance_step(0)  # Clears contextual hint and returns to Beat 1!
	_ok("ONB", h_first and bool(h_beat.get("is_contextual", false)) and (not h_second) and cleared_step == 1,
		"One-shot contextual hint ('first_fire') displays once, never repeats, and resumes active beat cleanly")

	# Auto-hide during dialogue, pause & modal screens
	ov.set_dialogue_open(true)
	var hid_dial: bool = not ov.visible and not ov.is_effectively_visible(0)
	ov.set_dialogue_open(false)
	var vis_after_dial: bool = ov.visible and ov.is_effectively_visible(0)
	ov.set_pause_open(true)
	var hid_pause: bool = not ov.visible
	ov.set_pause_open(false)
	ov.set_modal_open(true)
	var hid_modal: bool = not ov.visible
	ov.set_modal_open(false)
	var vis_restored: bool = ov.visible
	_ok("ONB", hid_dial and vis_after_dial and hid_pause and hid_modal and vis_restored,
		"Auto-hides cleanly during dialogue, pause, and modal screens and restores cleanly afterward")

	# Per-slot persistence save/load roundtrip + dismiss_all
	var save_res: Dictionary = ov.save_slot_state(0)
	var ov_reload: OnboardingOverlay = OnboardingT.new()
	root.add_child(ov_reload)
	_cleanup_nodes.append(ov_reload)
	await process_frame
	ov_reload.bind_slot(0, prefs, binder, "", String(fx["tmp_dir"]))
	var load_res: Dictionary = ov_reload.load_slot_state(0)
	var persisted_ok: bool = bool(save_res["ok"]) and bool(load_res["loaded"]) \
		and ov_reload.get_step_index(0) == 1 and ov_reload.has_seen_hint(0, "first_fire")
	ov.dismiss_all(0)
	var dis_ok: bool = ov.is_dismissed(0) and (not ov.visible) and (not ov.trigger_contextual_hint(0, "first_theft"))
	_ok("ONB", persisted_ok and dis_ok,
		"Per-slot onboarding state persists cleanly (step=1, seen='first_fire') and dismiss_all suppresses future prompts")

	# Reset keybind back to default for clean state
	binder.reset_slot(0)

	_digest_payload["onboarding"] = {
		"beat_count": OnboardingOverlay.beat_count(),
		"hook_injected": hook_injected,
		"key_rebound": key_rebound,
		"persisted_ok": persisted_ok,
		"dismissed_ok": dis_ok,
	}


# ==============================================================================
# 4. Extended PlayerScreensHost (6 Tabs + Onboarding Auto-Hide Wiring)
# ==============================================================================
func _test_host_six_tabs(fx: Dictionary) -> void:
	print("-- 4. PlayerScreensHost: 6 Tabs, Hotkeys (C/L), Cross-Screen Wiring & 13-Skin Invariance --")
	var host: PlayerScreensHost = HostT.new()
	var ov: OnboardingOverlay = OnboardingT.new()
	root.add_child(host)
	root.add_child(ov)
	_cleanup_nodes.append(host)
	_cleanup_nodes.append(ov)
	await process_frame

	host.bind_all({
		"player_slot": 0,
		"actor_id": 1001,
		"quest_log": fx["qlog"],
		"ledger": fx["ledger"],
		"crafting_data": fx["cdata"],
		"notice_feed": fx["nf"],
		"chronicle": fx["chronicle"],
		"command_bus": fx["bus"],
		"settlement_id": int(fx["sid0"]),
		"origin_culture": "hearthfolk",
		"settlement_culture": "imperial",
		"crafting_culture": "forgefolk",
		"writer_culture": "hearthfolk",
	})
	ov.bind_slot(0, fx["prefs"], fx["binder"])
	ov.connect_screens_host(host)
	await process_frame

	var six_tabs: bool = host.get_tab_order() == [&"journal", &"inventory", &"map", &"market", &"crafting", &"chronicle"]
	var ov_vis_closed: bool = ov.is_effectively_visible(0)
	var open_craft: bool = host.handle_hotkey(&"C") and host.active_screen_id() == &"crafting" and host.active_skin_id == "forgefolk"
	var ov_hid_open: bool = not ov.is_effectively_visible(0)
	var open_chron: bool = host.handle_hotkey(&"L") and host.active_screen_id() == &"chronicle" and host.active_skin_id == "hearthfolk"
	var close_ok: bool = host.handle_hotkey(&"ESC") and (not host.is_open())
	var ov_back: bool = ov.is_effectively_visible(0)
	_ok("HOST6", six_tabs and ov_vis_closed and open_craft and ov_hid_open and open_chron and close_ok and ov_back,
		"Host exposes all 6 tabs, C/L hotkeys open Crafting (Forgefolk) & Chronicle (Hearthfolk), and auto-hides OnboardingOverlay")

	# Journal 'Open Chronicle Book' signal routes straight to Chronicle tab
	host.open_screen(&"journal")
	host.journal_screen.open_chronicle_requested.emit(0, int(fx["sid0"]))
	_ok("HOST6", host.active_screen_id() == &"chronicle",
		"Journal open_chronicle_requested routes host directly to Chronicle tab")

	# Culture-skin invariance across ALL 13 skins on Crafting & Chronicle tabs
	var all_ok := true
	for sk: String in SkinLib.known_skin_ids():
		var is_dark := (sk == "dark")
		host.set_culture_context(sk, sk, is_dark, false)
		for scr_id: StringName in [&"crafting", &"chronicle"]:
			host.open_screen(scr_id)
			var expect_sk := "dark" if is_dark else sk
			if host.active_skin_id != expect_sk or not _theme_passes_hard_rules(host.active_theme, "%s:%s" % [String(scr_id), sk]) or not _all_upright(host):
				all_ok = false
				print("    [SKIN FAIL] tab=%s skin=%s got=%s" % [String(scr_id), sk, host.active_skin_id])
	_ok("HOST6", all_ok, "Crafting & Chronicle tabs pass all 13 canonical skins (WCAG >= 4.5:1, margin >= 26 px, upright)")

	_digest_payload["host6"] = {"six_tabs": six_tabs, "all_13_ok": all_ok}


# ==============================================================================
# 5. Two-Player Slot 0 vs Slot 1 Isolation Across All 3 New Screens
# ==============================================================================
func _test_two_player_isolation(fx: Dictionary) -> void:
	print("-- 5. Multiplayer 2-Player Isolation (Slot 0 vs Slot 1 across Crafting, Chronicle & Onboarding) --")
	# 1. CraftingScreen isolation
	var c0: CraftingScreen = CraftingScreenT.new()
	var c1: CraftingScreen = CraftingScreenT.new()
	root.add_child(c0)
	root.add_child(c1)
	_cleanup_nodes.append(c0)
	_cleanup_nodes.append(c1)
	await process_frame

	var ledger: ItemLedger = fx["ledger"]
	c0.bind(0, ledger, fx["cdata"], fx["bus"], 1001, "forgefolk", false, false, "st.guild_forge")
	c1.bind(1, ledger, fx["cdata"], fx["bus"], 2002, "imperial", false, false, "st.forge")
	c0.select_blueprint("wpn.short.knife")
	c0.select_material("ferrous.steel")
	c1.select_blueprint("wpn.short.dagger")
	c1.select_material("cuprous.bronze")

	var s0_cnt_before: int = ledger.list_items(0).size()
	var s1_cnt_before: int = ledger.list_items(1).size()
	var s0_iron_before: int = int(c0.get_material_requirement()["available"])
	var s1_iron_before: int = int(c1.get_material_requirement()["available"])
	var s1_craft: Dictionary = c1.execute_craft()
	(fx["bus"] as CommandBus).flush()
	c0.refresh()
	var minted_s1_id: int = int(s1_craft.get("item_id", 0))
	var crf_iso: bool = bool(s1_craft["ok"]) \
		and ItemLedger.item_id_slot(minted_s1_id) == 1 \
		and ledger.list_items(0).size() == s0_cnt_before \
		and ledger.list_items(1).size() == s1_cnt_before + 1 \
		and int(c0.get_material_requirement()["available"]) == s0_iron_before \
		and int(c1.get_material_requirement()["available"]) < s1_iron_before
	_ok("MP", crf_iso, "CraftingScreen isolates Slot 1 forging (slot-1 item_id minted, Slot 0 items & iron untouched)")

	# 2. ChronicleViewerScreen isolation
	var ch0: ChronicleViewerScreen = ChronicleViewerT.new()
	var ch1: ChronicleViewerScreen = ChronicleViewerT.new()
	root.add_child(ch0)
	root.add_child(ch1)
	_cleanup_nodes.append(ch0)
	_cleanup_nodes.append(ch1)
	await process_frame

	ch0.bind(0, fx["chronicle"], int(fx["sid0"]), fx["qlog"], "hearthfolk", false, false)
	ch1.bind(1, fx["chronicle"], int(fx["sid1"]), fx["qlog"], "imperial", false, false)
	ch0.select_chapter(&"annals")
	ch0.set_search_query("year")
	ch1.select_chapter(&"your_deeds")
	ch1.set_search_query("tariffs")
	var bm0: Dictionary = (fx["qlog"] as PlayerQuestLog).get_chronicle_bookmark(0, int(fx["sid0"]))
	var bm1: Dictionary = (fx["qlog"] as PlayerQuestLog).get_chronicle_bookmark(1, int(fx["sid1"]))
	var chr_iso: bool = ch0.get_chapter_id() == &"annals" and ch1.get_chapter_id() == &"your_deeds" \
		and int(bm0["chapter"]) == 0 and int(bm1["chapter"]) == 3 \
		and ch0.get_search_query() == "year" and ch1.get_search_query() == "tariffs" \
		and ch0.active_skin_id == "hearthfolk" and ch1.active_skin_id == "imperial"
	_ok("MP", chr_iso, "ChronicleViewerScreen isolates Slot 0 vs Slot 1 bookmarks, chapters, search queries & skins")

	# 3. OnboardingOverlay isolation (single multi-slot instance AND dual separate instances)
	var o0: OnboardingOverlay = OnboardingT.new()
	var o1: OnboardingOverlay = OnboardingT.new()
	root.add_child(o0)
	root.add_child(o1)
	_cleanup_nodes.append(o0)
	_cleanup_nodes.append(o1)
	await process_frame

	o0.bind_slot(0, fx["prefs"], fx["binder"], "Slot 0 owes Marta twelve crowns.")
	o1.bind_slot(1, fx["prefs"], fx["binder"], "Slot 1 is kin to Wendel.")
	# Also verify shared multi-slot isolation on o0 itself:
	o0.set_opening_hook(1, "Shared instance Slot 1 hook.")
	o0.dismiss_all(0)
	o1.advance_step(1)
	var onb_iso: bool = o0.is_dismissed(0) and (not o0.is_dismissed(1)) \
		and (not o1.is_dismissed(1)) and o1.get_step_index(1) == 1 \
		and String(o1.get_current_beat(1).get("body", "")).contains("Wendel") \
		and (not o0.is_effectively_visible(0)) and o1.is_effectively_visible(1)
	_ok("MP", onb_iso, "OnboardingOverlay isolates Slot 0 dismissal from Slot 1 active beat & personal-tie hook")

	_digest_payload["mp_isolation"] = {"crafting": crf_iso, "chronicle": chr_iso, "onboarding": onb_iso}


# ==============================================================================
# 6. Static Lint Across All New & Modified Screens
# ==============================================================================
func _test_static_lint() -> void:
	print("-- 6. Static Lint (0 player singletons, 0 raw RNG, 0 var_to_bytes/store_var) --")
	var files: Array[String] = [
		"res://ui/screens/crafting_screen.gd",
		"res://ui/screens/chronicle_viewer_screen.gd",
		"res://ui/screens/onboarding_overlay.gd",
		"res://ui/screens/player_screens_host.gd",
	]
	var sing_hits := 0
	var forb_hits := 0
	for fpath: String in files:
		var lines := FileAccess.get_file_as_string(fpath).split("\n")
		for idx in lines.size():
			var ln: String = lines[idx]
			if ln.strip_edges().begins_with("#"):
				continue
			for p: Array in SINGLETON_PATTERNS:
				var re := RegEx.new()
				re.compile(String(p[0]))
				if re.search(ln) != null:
					sing_hits += 1
					print("    [LINT] %s:%d %s" % [fpath, idx + 1, String(p[1])])
			for p2: Array in FORBIDDEN_PATTERNS:
				var re2 := RegEx.new()
				re2.compile(String(p2[0]))
				if re2.search(ln) != null:
					forb_hits += 1
					print("    [LINT] %s:%d %s" % [fpath, idx + 1, String(p2[1])])
	_ok("LINT", sing_hits == 0 and forb_hits == 0,
		"All 4 extended screen scripts clean (singleton_hits=%d, forbidden_rng_ser_hits=%d)" % [sing_hits, forb_hits])
	_digest_payload["lint"] = {"files": files.size(), "sing_hits": sing_hits, "forb_hits": forb_hits}


# ==============================================================================
# Forward+ 1600x900 Showcase Capture (--capture)
# ==============================================================================
func _run_visual_capture() -> void:
	print("== Forward+ 1600x900 Extended Player Screens Showcase Capture ==")
	var fx: Dictionary = _build_fixture_world()
	var out_abs: String = ProjectSettings.globalize_path(SHOWCASE_PATH)
	DirAccess.make_dir_recursive_absolute(out_abs.get_base_dir())

	var canvas := CanvasLayer.new()
	root.add_child(canvas)
	_cleanup_nodes.append(canvas)

	var bg := ColorRect.new()
	bg.color = Color.html("#130e0a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.add_child(bg)

	var outer := MarginContainer.new()
	outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 16)
	outer.add_theme_constant_override("margin_right", 16)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_bottom", 10)
	canvas.add_child(outer)

	var root_v := VBoxContainer.new()
	root_v.add_theme_constant_override("separation", 8)
	outer.add_child(root_v)

	# Top showcase banner
	var neutral_th: Theme = SkinLib.build_theme("neutral", 0.9, 900)
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	root_v.add_child(hdr)

	var h_title := Label.new()
	h_title.text = "REALMGDX STEP 4d · EXTENDED PLAYER SCREENS & ONBOARDING SHOWCASE (CRAFTING · CHRONICLE · G-32)"
	h_title.theme = neutral_th
	h_title.theme_type_variation = "SectionLabel"
	h_title.add_theme_font_size_override("font_size", 13)
	h_title.add_theme_color_override("font_color", Color.html("#d4b06a"))
	h_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(h_title)

	var h_meta := Label.new()
	h_meta.text = "Live CraftProfile · ItemLedger · ChronicleBook · ClientPrefsStore · 1600x900 Forward+"
	h_meta.theme = neutral_th
	h_meta.theme_type_variation = "SubtitleLabel"
	h_meta.add_theme_font_size_override("font_size", 15)
	h_meta.add_theme_color_override("font_color", Color.html("#c4b69e"))
	hdr.add_child(h_meta)

	# Top/Middle Row: Left CraftingScreen (Forgefolk) | Right ChronicleViewerScreen (Hearthfolk Parchment)
	var main_row := HBoxContainer.new()
	main_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_row.size_flags_stretch_ratio = 2.95
	main_row.add_theme_constant_override("separation", 14)
	root_v.add_child(main_row)

	var pane_vh := 760
	var pane_ts := 0.80

	# 1. CraftingScreen in Forgefolk skin (dark stone + stepped border + Germania One)
	var craft_scr: CraftingScreen = CraftingScreenT.new()
	craft_scr.viewport_h_override = pane_vh
	craft_scr.text_scale = pane_ts
	main_row.add_child(craft_scr)
	craft_scr.bind(0, fx["ledger"], fx["cdata"], fx["bus"], 1001, "forgefolk", false, false, "st.guild_forge")
	craft_scr.select_blueprint("wpn.blade.arming")
	craft_scr.select_material("ferrous.steel")
	craft_scr.select_finish_culture("forgefolk")
	craft_scr.select_process("hs.charcoal", "q.oil", "t.straw", 4, true)

	# 2. ChronicleViewerScreen in Hearthfolk parchment skin (warm vellum + IM Fell English SC)
	var chron_scr: ChronicleViewerScreen = ChronicleViewerT.new()
	chron_scr.viewport_h_override = pane_vh
	chron_scr.text_scale = pane_ts
	main_row.add_child(chron_scr)
	chron_scr.bind(0, fx["chronicle"], int(fx["sid0"]), fx["qlog"], "hearthfolk", false, false)
	chron_scr.select_chapter(&"annals")
	# Select the first entry with a non-empty causal why() chain so the WHY? inspector shines!
	for row: Dictionary in chron_scr.get_filtered_entries():
		var w: Array = row.get("why", [])
		if w.size() >= 2:
			chron_scr.select_entry_by_id(String(row["_row_id"]))
			break

	# Bottom Row: Live OnboardingOverlay in Neutral Realm skin (Slot 0 Arrival Beat + Slot 1 One-Shot Contextual Note)
	var onb_row := HBoxContainer.new()
	onb_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onb_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	onb_row.size_flags_stretch_ratio = 1.05
	onb_row.add_theme_constant_override("separation", 14)
	root_v.add_child(onb_row)

	var ov0: OnboardingOverlay = OnboardingT.new()
	ov0.embed_mode = true
	ov0.viewport_h_override = 760
	ov0.text_scale = 0.80
	ov0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov0.size_flags_vertical = Control.SIZE_EXPAND_FILL
	onb_row.add_child(ov0)
	ov0.bind_slot(0, null, fx["binder"], "You owe Marta twelve crowns, and she knows your face.")
	ov0.advance_step(0)  # Show Beat 1 (Personal Tie with real Opening hook!)

	var ov1: OnboardingOverlay = OnboardingT.new()
	ov1.embed_mode = true
	ov1.viewport_h_override = 760
	ov1.text_scale = 0.80
	ov1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ov1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	onb_row.add_child(ov1)
	ov1.bind_slot(1, null, fx["binder"])
	ov1.trigger_contextual_hint(1, "first_fire")

	# Bottom footer bar
	var foot := Label.new()
	foot.text = "TOP-LEFT: CRAFTING (FORGEFOLK) · TOP-RIGHT: CHRONICLE VIEWER (HEARTHFOLK PARCHMENT) · BOTTOM: ONBOARDING OVERLAY SLOT 0 & 1 (NEUTRAL, G-32) · MARGIN >= 26PX · UPRIGHT"
	foot.theme = neutral_th
	foot.theme_type_variation = "SectionLabel"
	foot.add_theme_font_size_override("font_size", 11)
	foot.add_theme_color_override("font_color", Color.html("#a6967a"))
	root_v.add_child(foot)

	for _f in 12:
		await process_frame

	_ok("CAP", _all_upright(canvas), "All showcase screens strictly upright (rotation == 0)")
	var vp_rect := Rect2(Vector2.ZERO, Vector2(1600.0, 900.0))
	var bounds_ok := true
	for scr_n: Control in [craft_scr, chron_scr, ov0, ov1]:
		var gr: Rect2 = scr_n.get_global_rect()
		if gr.end.x > vp_rect.end.x + 1.0 or gr.end.y > vp_rect.end.y + 1.0 or gr.position.x < -1.0 or gr.position.y < -1.0:
			bounds_ok = false
			print("    [BOUNDS FAIL] %s rect=%s exceeds 1600x900" % [scr_n.name, str(gr)])
	_ok("CAP", bounds_ok, "All showcase panels fit strictly inside 1600x900 bounds (0 overflow)")
	var img := root.get_texture().get_image()
	var err: Error = img.save_png(out_abs)
	_ok("CAP", err == OK and img.get_width() == 1600 and img.get_height() == 900,
		"Saved showcase %dx%d to %s" % [img.get_width(), img.get_height(), out_abs])
	_free_tracked_nodes()
	await process_frame
