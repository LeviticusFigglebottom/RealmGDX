extends SceneTree
## Wave 9B — Seamless Cross-Realm Fast-Travel Signposts & Journey Overlay Verification Suite (36 Gates).
##
## Verifies end-to-end inside a deterministic headless Godot session:
##   - WT01..WT05: Realm catalog (4 realms), symmetric route distances, automatic UiSkin register
##                 resolution ("hearthfolk" vs "dark"), canonical `open_travel` InputMap action,
##                 and grounded 4-arm `RealmTravelWaypost3D` construction & 0-orphan teardown.
##   - WT06..WT20: Full live 4-realm seamless hop chain via `RealmLauncher.travel_to_realm()`:
##                 `valley -> hamlet -> inn -> dungeon -> valley -> return_to_menu()`, verifying
##                 destination world types, automatic UiSkin switch ("dark" in dungeon, "hearthfolk"
##                 in overworld/hamlet/inn), journey log & league totals, same-realm / invalid-realm
##                 guards, theme preservation, `force=true` re-entry, and 0 orphan delta at EVERY hop.
##   - WT21..WT28: Strict per-slot isolation (slot 0 vs slot 1), journal persistence across
##                 `return_to_menu()`, upright UiSkin layout validation at 1280x720 & 1920x1080
##                 in both Hearthfolk & Dark registers (0 clipping, 0 rotation), canonical InputMap
##                 open/Esc-close, live overlay button click travel, and modal mutual exclusion.
##   - WT29..WT36: Lossless `$i64` JSON `export_state_dict()` / `import_state_dict()` round-trip,
##                 negative controls, static hygiene scan across owned files, zero-orphan full
##                 teardown, and bit-identical SHA-256 `WAVE9_REALM_TRAVEL_DIGEST`.
##
## Run TWICE headless and assert bit-identical `WAVE9_REALM_TRAVEL_DIGEST`:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/wave9_realm_travel/test_wave9_realm_travel.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const SignpostT := preload("res://ui/realm_travel_signpost.gd")
const Waypost3DT := preload("res://ui/realm_travel_waypost_3d.gd")

var _passed: int = 0
var _failed: int = 0
var _failures: Array[String] = []
var _digest: Dictionary = {}
var _temp_dirs: Array[String] = []
var _base_orphans: int = 0
var _base_amb_fx: int = 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		var msg := "[%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)]
		_failures.append(msg)
		printerr("  [FAIL] " + msg)


func _render_frames(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _physics_frames(n: int = 3) -> void:
	for _i in n:
		await physics_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _ambience_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)


func _make_temp_dir(tag: String) -> String:
	var base := OS.get_user_data_dir().path_join("wave9b_realm_travel_tmp")
	var p := base.path_join(tag)
	_rm_tree(p)
	DirAccess.make_dir_recursive_absolute(p)
	if not (base in _temp_dirs):
		_temp_dirs.append(base)
	return p


static func _rm_tree(path: String) -> void:
	if path.is_empty() or not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	if d == null:
		return
	d.list_dir_begin()
	var nm := d.get_next()
	while nm != "":
		if nm != "." and nm != "..":
			var full := path.path_join(nm)
			if d.current_is_dir():
				_rm_tree(full)
			else:
				DirAccess.remove_absolute(full)
		nm = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(path)


func _cleanup_temp_dirs() -> void:
	for p: String in _temp_dirs:
		_rm_tree(p)
	_temp_dirs.clear()


func _has_physics_bodies(node: Node) -> bool:
	if node is CollisionObject3D or node is CollisionShape3D:
		return true
	for ch: Node in node.get_children():
		if _has_physics_bodies(ch):
			return true
	return false


func _make_action_event(action_name: StringName) -> InputEvent:
	if InputMap.has_action(action_name):
		var evs := InputMap.action_get_events(action_name)
		if not evs.is_empty():
			var dup := evs[0].duplicate()
			if dup is InputEventKey:
				(dup as InputEventKey).pressed = true
				(dup as InputEventKey).echo = false
			return dup
	var act_ev := InputEventAction.new()
	act_ev.action = action_name
	act_ev.pressed = true
	return act_ev


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- WAVE 9B SEAMLESS CROSS-REALM FAST-TRAVEL & SIGNPOST SUITE")
	print("==========================================================================")

	await _render_frames(2)
	_base_orphans = _orphan_count()
	_base_amb_fx = _ambience_fx_count()

	await _section_1_catalog_skin_and_waypost()
	await _section_2_live_four_realm_hop_chain()
	await _section_3_multislot_layout_and_input()
	await _section_4_persistence_hygiene_and_digest()

	print("==========================================================================")
	print("WAVE9_REALM_TRAVEL_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("==========================================================================")
	if _failed > 0:
		for f: String in _failures:
			printerr("  FAILURE: " + f)
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# SECTION 1: Catalog, Route Distances, Skin Auto-Switch & 3D Waypost (WT01..WT05)
# ==============================================================================

func _section_1_catalog_skin_and_waypost() -> void:
	print("\n=== SECTION 1: Catalog, Route Matrix, Skin Resolution & 3D Waypost (WT01..WT05) ===")

	# WT01: Catalog completeness across all 4 playable realms
	var ids: Array[String] = []
	var specs_ok := SignpostT.REALM_CATALOG.size() == 4
	for sp: Dictionary in SignpostT.REALM_CATALOG:
		ids.append(String(sp["id"]))
		if String(sp.get("title", "")).is_empty() or String(sp.get("register_badge", "")).is_empty() or String(sp.get("atmosphere", "")).is_empty():
			specs_ok = false
	_gate("WT01", specs_ok and ids == ["valley", "hamlet", "inn", "dungeon"],
		"Realm catalog defines all 4 playable realms with complete metadata",
		"ids=%s" % str(ids))

	# WT02: Symmetric distance matrix
	var d_vh := SignpostT.route_leagues("valley", "hamlet")
	var d_hv := SignpostT.route_leagues("hamlet", "valley")
	var d_vi := SignpostT.route_leagues("valley", "inn")
	var d_vd := SignpostT.route_leagues("valley", "dungeon")
	var d_hi := SignpostT.route_leagues("hamlet", "inn")
	var d_hd := SignpostT.route_leagues("hamlet", "dungeon")
	var d_id := SignpostT.route_leagues("inn", "dungeon")
	var d_di := SignpostT.route_leagues("dungeon", "inn")
	var d_self := SignpostT.route_leagues("valley", "valley")
	var dist_ok := (
		d_vh == 3 and d_hv == 3
		and d_vi == 2 and d_vd == 5
		and d_hi == 4 and d_hd == 7
		and d_id == 6 and d_di == 6
		and d_self == 0
	)
	_gate("WT02", dist_ok,
		"Symmetric league distance matrix verified across all 6 realm pairs + self",
		"vh=%d vi=%d vd=%d hi=%d hd=%d id=%d" % [d_vh, d_vi, d_vd, d_hi, d_hd, d_id])

	# WT03: Automatic UiSkin resolution
	var sk_v := SignpostT.resolve_skin_for_scene("valley")
	var sk_h := SignpostT.resolve_skin_for_scene("hamlet")
	var sk_i := SignpostT.resolve_skin_for_scene("inn")
	var sk_d := SignpostT.resolve_skin_for_scene("dungeon")
	_gate("WT03", sk_v == "hearthfolk" and sk_h == "hearthfolk" and sk_i == "hearthfolk" and sk_d == "dark",
		"UiSkin auto-resolves 'hearthfolk' in valley/hamlet/inn and 'dark' in dungeon",
		"v=%s h=%s i=%s d=%s" % [sk_v, sk_h, sk_i, sk_d])

	# WT04: Canonical InputMap action open_travel (zero clash with open_map)
	SignpostT.ensure_travel_input_action()
	var has_open_travel := InputMap.has_action(&"open_travel")
	var travel_evs := InputMap.action_get_events(&"open_travel")
	var no_clash := true
	if InputMap.has_action(&"open_map"):
		var map_evs := InputMap.action_get_events(&"open_map")
		for te: InputEvent in travel_evs:
			for me: InputEvent in map_evs:
				if te is InputEventKey and me is InputEventKey and (te as InputEventKey).keycode == (me as InputEventKey).keycode:
					no_clash = false
	_gate("WT04", has_open_travel and not travel_evs.is_empty() and no_clash,
		"Canonical InputMap action 'open_travel' registers cleanly without clashing with 'open_map'",
		"events=%d clash_free=%s" % [travel_evs.size(), str(no_clash)])

	# WT05: Grounded 4-arm 3D Waypost builds & tears down with 0 orphans and 0 physics interference
	var wp: RealmTravelWaypost3D = Waypost3DT.new()
	root.add_child(wp)
	var bres := wp.build_waypost("valley", Vector3(-1.5, 2.3125, 1.5), 18.0, true)
	var no_phys := not _has_physics_bodies(wp)
	var near_ok := wp.is_near_point(Vector3(-1.0, 2.3125, 1.2), 3.6) and not wp.is_near_point(Vector3(12.0, 2.3125, 12.0), 3.6)
	wp.teardown()
	root.remove_child(wp)
	wp.free()
	await _render_frames(2)
	var wp_orph := _orphan_count() - _base_orphans
	_gate("WT05", bool(bres.get("ok", false)) and int(bres.get("arm_count", 0)) == 4 and no_phys and near_ok and wp_orph == 0,
		"RealmTravelWaypost3D builds 4 arms with 0 physics interference & 0-orphan teardown",
		"arms=%d orphans=%d" % [int(bres.get("arm_count", 0)), wp_orph])

	_digest["sec1"] = {
		"ids": ids,
		"distances": [d_vh, d_vi, d_vd, d_hi, d_hd, d_id, d_self],
		"skins": [sk_v, sk_h, sk_i, sk_d],
		"waypost_arms": int(bres.get("arm_count", 0)),
		"waypost_orphans": wp_orph,
	}


# ==============================================================================
# SECTION 2: Live 4-Realm Seamless Hop Chain via RealmLauncher (WT06..WT20)
# ==============================================================================

func _section_2_live_four_realm_hop_chain() -> void:
	print("\n=== SECTION 2: Live 4-Realm Seamless Hop Chain via RealmLauncher (WT06..WT20) ===")

	var tmp_saves := _make_temp_dir("chain_saves")
	var tmp_prefs := _make_temp_dir("chain_prefs")

	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(3)

	var signal_hops: Array[Dictionary] = []
	launcher.realm_travel_completed.connect(func(sid: int, f_sc: String, t_sc: String, rec: Dictionary) -> void:
		signal_hops.append({
			"slot": sid,
			"from": f_sc,
			"to": t_sc,
			"leagues": int(rec.get("leagues", 0)),
			"skin": String(rec.get("skin_id", "")),
			"theme": String(rec.get("theme_id", "")),
		}))

	# WT06: Launch LivingValley initial realm
	var v_start := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_VALLEY,
		"theme_id": "fantasy",
		"seed": 4242,
		"jump_in_year": 2,
		"slot": 0,
		"enable_autosave": false,
	})
	await _physics_frames(5)
	await _render_frames(4)
	var sp0 := launcher.get_realm_travel_signpost()
	var wp0 := launcher.get_realm_travel_waypost()
	var wt06_ok := (
		bool(v_start.get("ok", false))
		and launcher.active_world is LivingValley
		and sp0 != null and sp0.active_skin_id() == "hearthfolk"
		and sp0.get_visited_mask(0) == 0x1
		and wp0 != null and wp0.grounded_ok
	)
	_gate("WT06", wt06_ok,
		"LivingValley boots with RealmTravelSignpost ('hearthfolk') & grounded 3D Waypost",
		"skin=%s mask=0x%X wp=%s" % [sp0.active_skin_id() if sp0 != null else "", sp0.get_visited_mask(0) if sp0 != null else 0, str(wp0 != null and wp0.grounded_ok)])

	# WT07: Same-realm guard
	var same_res := launcher.travel_to_realm("valley")
	_gate("WT07", not bool(same_res.get("ok", true)) and String(same_res.get("reason", "")) == "already_at_destination",
		"Same-realm travel guard rejects 'valley -> valley' with already_at_destination",
		"reason=%s" % String(same_res.get("reason", "")))

	# WT08: Invalid realm guards
	var bad1 := launcher.travel_to_realm("atlantis")
	var bad2 := launcher.travel_to_realm("menu")
	var bad3 := launcher.travel_to_realm("")
	var wt08_ok := (
		not bool(bad1.get("ok", true)) and String(bad1.get("reason", "")) == "invalid_destination"
		and not bool(bad2.get("ok", true)) and String(bad2.get("reason", "")) == "invalid_destination"
		and not bool(bad3.get("ok", true)) and String(bad3.get("reason", "")) == "invalid_destination"
	)
	_gate("WT08", wt08_ok,
		"Invalid destination guards reject unknown/menu/empty realms cleanly",
		"reasons=%s/%s/%s" % [String(bad1.get("reason", "")), String(bad2.get("reason", "")), String(bad3.get("reason", ""))])

	# WT09 & WT10: Seamless Hop 1: valley -> hamlet
	var hop1 := launcher.travel_to_realm("hamlet", {"build_visual_meshes": false, "slot": 0})
	await _physics_frames(5)
	await _render_frames(5)
	var orph1 := _orphan_count() - _base_orphans
	var sp1 := launcher.get_realm_travel_signpost()
	var wt09_ok := (
		bool(hop1.get("ok", false))
		and launcher.active_scene_id == "hamlet"
		and launcher.active_world is HamletDemo
		and int(hop1.get("leagues", 0)) == 3
		and int(hop1.get("total_leagues", 0)) == 3
		and int(hop1.get("journeys_completed", 0)) == 1
		and String(hop1.get("skin_id", "")) == "hearthfolk"
		and sp1 != null and sp1.active_skin_id() == "hearthfolk"
	)
	_gate("WT09", wt09_ok,
		"Hop 1 (valley -> hamlet) transitions seamlessly to live HamletDemo with 3 leagues logged",
		"leagues=%d total=%d skin=%s" % [int(hop1.get("leagues", 0)), int(hop1.get("total_leagues", 0)), String(hop1.get("skin_id", ""))])
	_gate("WT10", orph1 == 0,
		"Hop 1 (valley -> hamlet) leaves 0 orphan delta",
		"orphan_delta=%d" % orph1)

	# WT11 & WT12: Seamless Hop 2: hamlet -> inn
	var hop2 := launcher.travel_to_realm("inn", {"slot": 0})
	await _physics_frames(6)
	await _render_frames(5)
	var orph2 := _orphan_count() - _base_orphans
	var sp2 := launcher.get_realm_travel_signpost()
	var inn_w: Node = launcher.active_world
	var wt11_ok := (
		bool(hop2.get("ok", false))
		and launcher.active_scene_id == "inn"
		and inn_w != null and inn_w.get("bubble") != null and inn_w.get("panel") != null
		and int(hop2.get("leagues", 0)) == 4
		and int(hop2.get("total_leagues", 0)) == 7
		and int(hop2.get("journeys_completed", 0)) == 2
		and String(hop2.get("skin_id", "")) == "hearthfolk"
		and sp2 != null and sp2.active_skin_id() == "hearthfolk"
	)
	_gate("WT11", wt11_ok,
		"Hop 2 (hamlet -> inn) transitions seamlessly to live InnEvening with 7 cumulative leagues",
		"leagues=%d total=%d skin=%s" % [int(hop2.get("leagues", 0)), int(hop2.get("total_leagues", 0)), String(hop2.get("skin_id", ""))])
	_gate("WT12", orph2 == 0,
		"Hop 2 (hamlet -> inn) leaves 0 orphan delta",
		"orphan_delta=%d" % orph2)

	# WT13, WT14 & WT15: Seamless Hop 3: inn -> dungeon (Dark UiSkin auto-switch + DungeonLauncherHud intact!)
	var hop3 := launcher.travel_to_realm("dungeon", {"slot": 0})
	await _physics_frames(5)
	await _render_frames(5)
	var orph3 := _orphan_count() - _base_orphans
	var sp3 := launcher.get_realm_travel_signpost()
	var dung_w: Node = launcher.active_world
	var d_col := int(dung_w.get("dungeon_collision_shape_count")) if dung_w != null else 0
	var d_hud := (dung_w.find_child("DungeonLauncherHud", true, false) != null) if dung_w != null else false
	var wt13_ok := (
		bool(hop3.get("ok", false))
		and launcher.active_scene_id == "dungeon"
		and dung_w != null and d_col > 0 and d_hud
		and int(hop3.get("leagues", 0)) == 6
		and int(hop3.get("total_leagues", 0)) == 13
		and int(hop3.get("journeys_completed", 0)) == 3
		and String(hop3.get("skin_id", "")) == "dark"
		and sp3 != null and sp3.active_skin_id() == "dark"
	)
	_gate("WT13", wt13_ok,
		"Hop 3 (inn -> dungeon) transitions to live SunkenVaultDungeon & auto-switches UiSkin to 'dark'",
		"col=%d hud=%s skin=%s total_leagues=%d" % [d_col, str(d_hud), String(hop3.get("skin_id", "")), int(hop3.get("total_leagues", 0))])
	_gate("WT14", orph3 == 0,
		"Hop 3 (inn -> dungeon) leaves 0 orphan delta",
		"orphan_delta=%d" % orph3)

	var open_dark := launcher.open_realm_travel(0)
	await _render_frames(2)
	var d_btn_here := sp3.get_depart_button("dungeon") if sp3 != null else null
	var d_btn_val := sp3.get_depart_button("valley") if sp3 != null else null
	var wt15_ok := (
		bool(open_dark.get("ok", false))
		and String(open_dark.get("skin_id", "")) == "dark"
		and sp3 != null and sp3.is_overlay_open() and sp3.is_subtree_upright()
		and d_btn_here != null and d_btn_here.disabled
		and d_btn_val != null and not d_btn_val.disabled
	)
	_gate("WT15", wt15_ok,
		"Dark-register Waypost overlay opens upright in SunkenVaultDungeon with dungeon marked HERE",
		"skin=%s here_disabled=%s val_enabled=%s" % [
			String(open_dark.get("skin_id", "")),
			str(d_btn_here != null and d_btn_here.disabled),
			str(d_btn_val != null and not d_btn_val.disabled),
		])

	# WT16 & WT17: Seamless Hop 4: dungeon -> valley (back to hearthfolk, all 4 realms visited!)
	var hop4 := launcher.travel_to_realm("valley", {"slot": 0, "seed": 4242, "jump_in_year": 2, "enable_autosave": false})
	await _physics_frames(5)
	await _render_frames(5)
	var orph4 := _orphan_count() - _base_orphans
	var sp4 := launcher.get_realm_travel_signpost()
	var visited_all: Array[String] = sp4.get_visited_realms(0) if sp4 != null else []
	var wt16_ok := (
		bool(hop4.get("ok", false))
		and launcher.active_scene_id == "valley"
		and launcher.active_world is LivingValley
		and int(hop4.get("leagues", 0)) == 5
		and int(hop4.get("total_leagues", 0)) == 18
		and int(hop4.get("journeys_completed", 0)) == 4
		and int(hop4.get("visited_mask", 0)) == 0xF
		and visited_all == ["valley", "hamlet", "inn", "dungeon"]
		and String(hop4.get("skin_id", "")) == "hearthfolk"
		and sp4 != null and sp4.active_skin_id() == "hearthfolk"
	)
	_gate("WT16", wt16_ok,
		"Hop 4 (dungeon -> valley) returns to LivingValley with 'hearthfolk' skin & all 4 realms visited",
		"leagues=%d mask=0x%X skin=%s" % [int(hop4.get("total_leagues", 0)), int(hop4.get("visited_mask", 0)), String(hop4.get("skin_id", ""))])
	_gate("WT17", orph4 == 0,
		"Hop 4 (dungeon -> valley) leaves 0 orphan delta",
		"orphan_delta=%d" % orph4)

	# WT18: Theme preservation across cross-realm hops
	var hop5 := launcher.travel_to_realm("inn", {"slot": 0, "theme_id": "steampunk"})
	await _physics_frames(5)
	await _render_frames(5)
	var hop6 := launcher.travel_to_realm("valley", {"slot": 0, "seed": 4242, "jump_in_year": 2, "enable_autosave": false})
	await _physics_frames(5)
	await _render_frames(5)
	var orph6 := _orphan_count() - _base_orphans
	var wt18_ok := (
		bool(hop5.get("ok", false)) and String(hop5.get("theme_id", "")) == "steampunk"
		and bool(hop6.get("ok", false)) and String(hop6.get("theme_id", "")) == "steampunk"
		and launcher.active_theme_id == "steampunk"
		and orph6 == 0
	)
	_gate("WT18", wt18_ok,
		"Active theme_id ('steampunk') preserved across multi-hop cross-realm transitions with 0 orphans",
		"theme=%s orphans=%d" % [launcher.active_theme_id, orph6])

	# WT19: force=true re-entry on same realm
	var force_res := launcher.travel_to_realm("valley", {"slot": 0, "force": true, "seed": 4242, "jump_in_year": 2, "enable_autosave": false})
	await _physics_frames(5)
	await _render_frames(5)
	var orph_force := _orphan_count() - _base_orphans
	_gate("WT19", bool(force_res.get("ok", false)) and launcher.active_world is LivingValley and orph_force == 0,
		"travel_to_realm(..., {force: true}) permits controlled same-realm reload with 0 orphans",
		"orphans=%d" % orph_force)

	# WT20: return_to_menu() tears down world, signpost, and waypost with 0 orphan delta & exact Ambience FX
	var ret_res := launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orph_ret := _orphan_count() - _base_orphans
	var amb_ret := _ambience_fx_count()
	var wt20_ok := (
		bool(ret_res.get("ok", false))
		and launcher.active_world == null
		and launcher.active_scene_id == RealmLauncher.SCENE_MENU
		and launcher.get_realm_travel_signpost() == null
		and launcher.get_realm_travel_waypost() == null
		and orph_ret == 0
		and amb_ret == _base_amb_fx
	)
	_gate("WT20", wt20_ok,
		"return_to_menu() tears down active world, RealmTravelSignpost & Waypost3D with 0 orphan delta",
		"orphans=%d amb_fx=%d/%d" % [orph_ret, amb_ret, _base_amb_fx])

	_digest["sec2"] = {
		"signal_hops": signal_hops,
		"visited_all": visited_all,
		"orphans_per_hop": [orph1, orph2, orph3, orph4, orph6, orph_force, orph_ret],
		"preserved_theme": launcher.active_theme_id,
	}

	launcher.queue_free()
	await _render_frames(5)
	await _physics_frames(2)


# ==============================================================================
# SECTION 3: Multi-Slot Isolation, Upright Layout, Input & Click Travel (WT21..WT28)
# ==============================================================================

func _section_3_multislot_layout_and_input() -> void:
	print("\n=== SECTION 3: Multi-Slot Isolation, Upright Layout & Interactive Travel (WT21..WT28) ===")

	# WT21: Strict multi-slot journey journal isolation (Slot 0 vs Slot 1)
	var iso_sp: RealmTravelSignpost = SignpostT.new()
	iso_sp.active_slot = 0
	iso_sp.current_scene_id = "valley"
	root.add_child(iso_sp)
	await _render_frames(2)

	iso_sp.record_journey(0, "valley", "hamlet", "fantasy")
	iso_sp.record_journey(0, "hamlet", "dungeon", "fantasy")
	iso_sp.record_journey(1, "valley", "inn", "steampunk")

	var s0_lg := iso_sp.get_total_leagues(0)
	var s1_lg := iso_sp.get_total_leagues(1)
	var s0_vis := iso_sp.get_visited_realms(0)
	var s1_vis := iso_sp.get_visited_realms(1)
	var s0_cnt := iso_sp.get_journeys_completed(0)
	var s1_cnt := iso_sp.get_journeys_completed(1)
	var wt21_ok := (
		s0_lg == 10 and s0_cnt == 2 and s0_vis == ["valley", "hamlet", "dungeon"]
		and s1_lg == 2 and s1_cnt == 1 and s1_vis == ["valley", "inn"]
	)
	_gate("WT21", wt21_ok,
		"Per-slot journey journals strictly isolate Slot 0 vs Slot 1 with zero cross-slot bleed",
		"s0=%dlg/%dhops s1=%dlg/%dhops" % [s0_lg, s0_cnt, s1_lg, s1_cnt])

	# WT23, WT24, WT25: Layout checks at 1280x720 & 1920x1080 in BOTH Hearthfolk & Dark registers
	iso_sp.set_current_realm("valley", 0, "fantasy")
	var lay_h_720 := iso_sp.validate_layout(Vector2(1280.0, 720.0))
	var lay_h_1080 := iso_sp.validate_layout(Vector2(1920.0, 1080.0))
	iso_sp.set_current_realm("dungeon", 0, "fantasy")
	var lay_d_720 := iso_sp.validate_layout(Vector2(1280.0, 720.0))
	var lay_d_1080 := iso_sp.validate_layout(Vector2(1920.0, 1080.0))

	_gate("WT23", bool(lay_h_720.get("ok", false)) and String(lay_h_720.get("skin_id", "")) == "hearthfolk",
		"Hearthfolk Waypost overlay fits 1280x720 cleanly (0 clipping, 100% upright)",
		"rect=%s" % str(lay_h_720.get("rect", Rect2())))
	_gate("WT24", bool(lay_h_1080.get("ok", false)) and (lay_h_1080.get("rect", Rect2()) as Rect2).position.x >= 1100.0,
		"Hearthfolk Waypost overlay fits 1920x1080 right-docked leaving left 60%+ clear (100% upright)",
		"rect=%s" % str(lay_h_1080.get("rect", Rect2())))
	_gate("WT25", bool(lay_d_720.get("ok", false)) and bool(lay_d_1080.get("ok", false)) and String(lay_d_1080.get("skin_id", "")) == "dark",
		"Dark-vault Waypost overlay fits both 1280x720 & 1920x1080 cleanly (0 clipping, 100% upright)",
		"rect_720=%s rect_1080=%s" % [str(lay_d_720.get("rect", Rect2())), str(lay_d_1080.get("rect", Rect2()))])

	# WT26: Canonical InputMap open_travel & menu_back (Esc) toggle
	var ib := InputBinder.new(true)
	ib.register_defaults_to_input_map()
	SignpostT.ensure_travel_input_action()
	iso_sp.close_overlay(false)
	var before_open := iso_sp.is_overlay_open()
	iso_sp._unhandled_input(_make_action_event(&"open_travel"))
	var after_open := iso_sp.is_overlay_open()
	iso_sp._unhandled_input(_make_action_event(&"menu_back"))
	var after_esc := iso_sp.is_overlay_open()
	_gate("WT26", (not before_open) and after_open and (not after_esc),
		"Canonical InputMap 'open_travel' opens overlay and 'menu_back' (Esc) closes cleanly",
		"states=%s->%s->%s" % [str(before_open), str(after_open), str(after_esc)])

	var saved_iso_state := iso_sp.export_state_dict()
	iso_sp.prepare_for_teardown()
	root.remove_child(iso_sp)
	iso_sp.free()
	await _render_frames(2)

	# WT22, WT27, WT28: Live launcher round-trip persistence + overlay button click + modal exclusion
	var tmp_saves := _make_temp_dir("ui_saves")
	var tmp_prefs := _make_temp_dir("ui_prefs")
	var packed: PackedScene = ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher
	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(3)

	var imported_into_launcher := launcher.import_travel_journal_state(saved_iso_state)
	launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_VALLEY,
		"theme_id": "fantasy",
		"seed": 4242,
		"jump_in_year": 2,
		"slot": 0,
		"enable_autosave": false,
	})
	await _physics_frames(5)
	await _render_frames(4)
	var live_sp := launcher.get_realm_travel_signpost()
	var preserved_lg := live_sp.get_total_leagues(0) if live_sp != null else -1
	var preserved_s1 := live_sp.get_total_leagues(1) if live_sp != null else -1
	_gate("WT22", imported_into_launcher and preserved_lg == 10 and preserved_s1 == 2,
		"Journey journal state persists cleanly across menu/world launch for both Slot 0 & Slot 1",
		"s0_leagues=%d s1_leagues=%d" % [preserved_lg, preserved_s1])

	# WT27: Click DepartButton_inn inside open overlay -> deferred travel_to_realm("inn")!
	launcher.open_realm_travel(0)
	await _render_frames(2)
	var btn_inn := live_sp.get_depart_button("inn") if live_sp != null else null
	if btn_inn != null:
		btn_inn.pressed.emit()
	await _render_frames(3)
	await _physics_frames(6)
	await _render_frames(4)
	var click_orph := _orphan_count() - _base_orphans
	var sp_after_click := launcher.get_realm_travel_signpost()
	var wt27_ok := (
		launcher.active_scene_id == "inn"
		and launcher.active_world != null
		and sp_after_click != null
		and sp_after_click.get_total_leagues(0) == 12
		and sp_after_click.get_journeys_completed(0) == 3
		and click_orph == 0
	)
	_gate("WT27", wt27_ok,
		"Clicking DepartButton_inn in live overlay seamlessly travels to Sunken Flagon Inn (0 orphans)",
		"scene=%s leagues=%d orphans=%d" % [launcher.active_scene_id, sp_after_click.get_total_leagues(0) if sp_after_click != null else -1, click_orph])

	# WT28: Modal mutual exclusion while paused or DialoguePanel open
	var can_open_normal := launcher._can_open_realm_travel()
	paused = true
	var can_open_paused := launcher._can_open_realm_travel()
	paused = false
	var dlg_v: Variant = launcher.active_world.get("panel") if launcher.active_world != null else null
	var can_open_dlg := true
	if dlg_v is CanvasLayer:
		(dlg_v as CanvasLayer).visible = true
		can_open_dlg = launcher._can_open_realm_travel()
		(dlg_v as CanvasLayer).visible = false
	elif dlg_v is Control:
		(dlg_v as Control).visible = true
		can_open_dlg = launcher._can_open_realm_travel()
		(dlg_v as Control).visible = false
	_gate("WT28", can_open_normal and (not can_open_paused) and (not can_open_dlg),
		"Modal mutual exclusion prevents hotkey open_travel clash while paused or in DialoguePanel",
		"normal=%s paused=%s dlg=%s" % [str(can_open_normal), str(can_open_paused), str(can_open_dlg)])

	# WT33 (P1 declutter, owner playtest 12-16): no 3D waypost inside the Sunken Flagon (travel from the inn is by its
	# door; F7 still opens the routes), and the inn's placement says so.
	var inn_wp := launcher.get_realm_travel_waypost()
	var inn_pl := Waypost3DT.compute_grounded_placement("inn", launcher.active_world)
	var wt33_ok := inn_wp == null and not bool(inn_pl.get("ok", true)) and String(inn_pl.get("reason", "")) == "travel_by_door"
	_gate("WT33", wt33_ok,
		"No RealmTravelWaypost3D inside the inn (travel from it is by its door)",
		"waypost=%s placement=%s" % [str(inn_wp != null), str(inn_pl.get("reason", ""))])

	launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	launcher.queue_free()
	await _render_frames(5)
	await _physics_frames(2)

	_digest["sec3"] = {
		"slot0_leagues": s0_lg,
		"slot1_leagues": s1_lg,
		"slot0_visited": s0_vis,
		"slot1_visited": s1_vis,
		"layout_ok": [
			bool(lay_h_720.get("ok", false)),
			bool(lay_h_1080.get("ok", false)),
			bool(lay_d_720.get("ok", false)),
			bool(lay_d_1080.get("ok", false)),
		],
		"click_travel_ok": wt27_ok,
		"modal_exclusion_ok": can_open_normal and (not can_open_paused) and (not can_open_dlg),
	}


# ==============================================================================
# SECTION 4: Lossless $i64 Persistence, Static Hygiene & Digest (WT29..WT36)
# ==============================================================================

func _section_4_persistence_hygiene_and_digest() -> void:
	print("\n=== SECTION 4: Lossless $i64 Persistence, Static Hygiene & Final Digest (WT29..WT36) ===")

	# WT29 & WT30: Lossless $i64 JSON export -> JSON.stringify -> JSON.parse_string -> import round-trip
	var src: RealmTravelSignpost = SignpostT.new()
	src.active_slot = 0
	src.current_scene_id = "valley"
	src.record_journey(0, "valley", "hamlet", "fantasy")
	src.record_journey(0, "hamlet", "inn", "fantasy")
	src.record_journey(0, "inn", "dungeon", "steampunk")
	src.record_journey(1, "valley", "dungeon", "prehistoric")

	var exported := src.export_state_dict()
	var digest_before := src.state_digest()
	var json_str := JSON.stringify(exported)
	var parsed_v: Variant = JSON.parse_string(json_str)
	var has_i64_tag := json_str.find("$i64") != -1

	var dst: RealmTravelSignpost = SignpostT.new()
	var imp_ok := dst.import_state_dict(parsed_v as Dictionary) if parsed_v is Dictionary else false
	var digest_after := dst.state_digest()
	var s0_log_src := src.get_slot_itinerary(0)
	var s0_log_dst := dst.get_slot_itinerary(0)
	var hop0_i64_match := (
		s0_log_src.size() == 3 and s0_log_dst.size() == 3
		and int(s0_log_src[2]["hop_id_i64"]) == int(s0_log_dst[2]["hop_id_i64"])
		and int(s0_log_dst[2]["hop_id_i64"]) > 9007199254740991
	)

	_gate("WT29", has_i64_tag and parsed_v is Dictionary and hop0_i64_match,
		"export_state_dict() preserves lossless $i64 (> 2^53-1) hop & state tags through JSON text",
		"has_i64=%s hop_i64=0x%X" % [str(has_i64_tag), int(s0_log_dst[2]["hop_id_i64"]) if s0_log_dst.size() >= 3 else 0])
	_gate("WT30", imp_ok and digest_before == digest_after and dst.get_total_leagues(0) == 13 and dst.get_total_leagues(1) == 5,
		"import_state_dict() restores exact multi-slot travel state with bit-identical state_digest()",
		"digest_match=%s s0=%d s1=%d" % [str(digest_before == digest_after), dst.get_total_leagues(0), dst.get_total_leagues(1)])

	# WT31: Negative controls on import_state_dict()
	var rej_empty := not dst.import_state_dict({})
	var rej_fmt := not dst.import_state_dict({"format": "wrong/1", "schema_version": 1})
	var bad_tag := exported.duplicate(true)
	bad_tag["state_tag_i64"] = 42
	var rej_tag := not dst.import_state_dict(bad_tag)
	_gate("WT31", rej_empty and rej_fmt and rej_tag,
		"import_state_dict() cleanly rejects empty, invalid-format & corrupted-tag payloads",
		"rej=%s/%s/%s" % [str(rej_empty), str(rej_fmt), str(rej_tag)])

	src.free()
	dst.free()

	# WT32: Static hygiene audit across all 3 owned production scripts
	var owned_files: Array[String] = [
		"res://ui/realm_travel_signpost.gd",
		"res://ui/realm_travel_waypost_3d.gd",
		"res://scenes/launcher.gd",
	]
	var violations: Array[String] = []
	var re_raw_key := RegEx.new()
	re_raw_key.compile("\\b(" + "KEY" + "_[A-Z0-9_]+|" + "MOUSE_BUTTON" + "_[A-Z0-9_]+)\\b")
	var re_singleton := RegEx.new()
	re_singleton.compile("\\bget_player\\s*\\(|static\\s+var\\s+(the_|local_)?player\\b")
	var re_rng := RegEx.new()
	re_rng.compile("\\b(rand" + "f|rand" + "i|randfn|randf_range|randi_range|RandomNumber" + "Generator)\\b")
	var re_bin := RegEx.new()
	re_bin.compile("\\b(var_to_" + "bytes|store_" + "var|bytes_to_" + "var|get_" + "var)\\b")
	for sp: String in owned_files:
		var abs_p := ProjectSettings.globalize_path(sp)
		var lines := FileAccess.get_file_as_string(abs_p).split("\n")
		for li in lines.size():
			var ln := lines[li]
			var st := ln.strip_edges()
			if st.begins_with("#"):
				continue
			var code := ln.split("#", true, 1)[0]
			if re_raw_key.search(code) != null:
				violations.append("%s:%d raw_key" % [sp, li + 1])
			if re_singleton.search(code) != null:
				violations.append("%s:%d singleton" % [sp, li + 1])
			if re_rng.search(code) != null:
				violations.append("%s:%d raw_rng" % [sp, li + 1])
			if re_bin.search(code) != null:
				violations.append("%s:%d unsafe_ser" % [sp, li + 1])
	_gate("WT32", violations.is_empty(),
		"Static hygiene scan across all 3 owned scripts (0 raw keys, singletons, RNG, unsafe IO)",
		"violations=%s" % ("0" if violations.is_empty() else str(violations)))

	# Clean up temp dirs & settle final frame
	_cleanup_temp_dirs()
	await _render_frames(4)
	await _physics_frames(2)

	# WT34 & WT35: Final 0-orphan & audio state gates
	var final_orph := _orphan_count() - _base_orphans
	var final_amb := _ambience_fx_count()
	_gate("WT34", final_orph == 0 and final_amb == _base_amb_fx,
		"Full test teardown leaves 0 orphan delta and exact Ambience bus FX count",
		"orphan_delta=%d amb_fx=%d/%d" % [final_orph, final_amb, _base_amb_fx])
	_gate("WT35", AudioServer.is_bus_mute(0),
		"Headless audio bus mute preserved cleanly across all cross-realm hops")

	# WT36: Canonical deterministic digest
	_digest["sec4"] = {
		"state_digest": digest_after,
		"has_i64_tag": has_i64_tag,
		"hygiene_clean": violations.is_empty(),
		"final_orphans": final_orph,
	}
	var sha := RealmRng.hash_variant(_digest)
	_gate("WT36", sha.length() == 64 and _failed == 0,
		"Canonical SHA-256 WAVE9_REALM_TRAVEL_DIGEST computed cleanly",
		"sha256=%s" % sha.substr(0, 16))
	print("WAVE9_REALM_TRAVEL_DIGEST=%s" % sha)
