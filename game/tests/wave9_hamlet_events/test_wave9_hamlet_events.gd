extends SceneTree
## Wave 9A Belorgard Hamlet Seasonal Fairground, Town Crier & Archery Butts Verification Suite (36 Gates).
##
## Verifies end-to-end inside a deterministic headless Godot session:
##   1. Belorgard Hamlet boots via `RealmLauncher` with both Wave 7 `HamletActivityStations` (4 stations,
##      unmodified) AND Wave 9A `HamletLivingEvents` (`village_crier`, `archery_butts`, courtyard fauna,
##      festival bunting) grounded flush on live Belorgard terrain with generous clearances.
##   2. Deterministic Town Crier square pacing circuit + Courtyard Goose & Village Hound locomotion
##      staying strictly flush on Belorgard terrain height at every step.
##   3. Canonical `interact` routing, upright Hearthfolk `UiSkin` overlay (`rotation == 0.0`, zero
##      clipping at both `1280x720` and `1920x1080`), Town Crier proclamations, regional price rumours,
##      and Harvest Charity Box donations (+Goodwill, live `NoticeFeed` toast, verified SFX).
##   4. Full 3-Arrow Archery Butts fair shoot backed live by `ArcheryMilitiaSim` + `RealmRng` wind/draw
##      resolution (Steady Aim vs Quick Snap) & Marksman Ribbon + silver purse payout.
##   5. Strict multi-slot isolation (`slot 0` vs `slot 1`) & bidirectional PauseMenu + station mutual exclusion.
##   6. Lossless `$i64` `export_state_dict() -> Dictionary` / `import_state_dict(state: Dictionary) -> bool`
##      exact round-trip equality.
##   7. Zero-orphan teardown delta on standalone `prepare_for_teardown()` AND full `RealmLauncher.return_to_menu()`.
##   8. Static hygiene & bit-identical `WAVE9_HAMLET_EVENTS_DIGEST=<sha256>` across repeated runs.
##
## Run TWICE headless and assert bit-identical `WAVE9_HAMLET_EVENTS_DIGEST`:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/wave9_hamlet_events/test_wave9_hamlet_events.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const EventsT := preload("res://scenes/hamlet/hamlet_living_events.gd")

var _passed := 0
var _failed := 0
var _digest: Dictionary = {}
var _temp_dirs: Array[String] = []


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gid: String, cond: bool, title: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gid, title, ("" if detail == "" else " -- " + detail)])


func _render_frames(n: int = 2) -> void:
	for _i in n:
		await process_frame


func _physics_frames(n: int = 2) -> void:
	for _i in n:
		await physics_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _make_temp_dir(tag: String) -> String:
	var base := ProjectSettings.globalize_path("user://wave9a_hamlet_events_tmp")
	var p := base.path_join(tag)
	if DirAccess.dir_exists_absolute(p):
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


static func _subtree_upright(node: Node) -> bool:
	if node == null:
		return false
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch: Node in node.get_children():
		if not _subtree_upright(ch):
			return false
	return true


static func _count_mesh_instances(node: Node) -> int:
	if node == null:
		return 0
	# A mesh baked by world/prop_baker.gd (WS9) counts as the parts it merged (meta "baked_parts").
	var cnt := int(node.get_meta(&"baked_parts", 1)) if (node is MeshInstance3D) else 0
	for ch: Node in node.get_children():
		cnt += _count_mesh_instances(ch)
	return cnt


static func _make_action_event(action_name: StringName) -> InputEventAction:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	ev.strength = 1.0
	return ev


static func _strip_comments_and_strings(src: String) -> String:
	var out := ""
	var n := src.length()
	var i := 0
	while i < n:
		var ch := src.substr(i, 1)
		if ch == "#":
			while i < n and src.substr(i, 1) != "\n":
				i += 1
			continue
		if ch == "\"" or ch == "'":
			var q := ch
			out += " "
			i += 1
			while i < n:
				var c2 := src.substr(i, 1)
				if c2 == "\n":
					out += "\n"
					i += 1
					break
				if c2 == "\\" and i + 1 < n:
					i += 2
					continue
				i += 1
				if c2 == q:
					break
			continue
		out += ch
		i += 1
	return out


func _check_modal_viewport_fit(events: HamletLivingEvents, vp_size: Vector2i) -> Dictionary:
	root.size = vp_size
	var mroot := events.get_modal_panel().get_parent().get_parent().get_parent().get_parent() as Control if events.get_modal_panel() != null else null
	if mroot != null:
		mroot.size = Vector2(vp_size)
	var results := {}
	var all_ok := true
	for eid: String in EventsT.EVENT_ORDER:
		events.open_event(eid, 0)
		if mroot != null:
			mroot.size = Vector2(vp_size)
		events._apply_modal_theme()
		await _render_frames(3)
		var panel := events.get_modal_panel()
		var gr := panel.get_global_rect() if panel != null else Rect2()
		var upright := _subtree_upright(panel)
		var skin := String(panel.theme.get_meta("skin_id", "")) if (panel != null and panel.theme != null) else ""
		var inside := (
			gr.size.x > 100.0
			and gr.size.y > 100.0
			and gr.position.x >= -0.5
			and gr.position.y >= -0.5
			and gr.end.x <= float(vp_size.x) + 0.5
			and gr.end.y <= float(vp_size.y) + 0.5
		)
		var ok_e := upright and skin == "hearthfolk" and inside
		if not ok_e:
			all_ok = false
		results[eid] = {
			"ok": ok_e,
			"rect": "%dx%d@(%d,%d)" % [roundi(gr.size.x), roundi(gr.size.y), roundi(gr.position.x), roundi(gr.position.y)],
			"upright": upright,
			"skin": skin,
		}
	events.close_modal(false)
	await _render_frames(1)
	return {"ok": all_ok, "details": results}


func _run() -> void:
	print("==========================================================================")
	print("WAVE 9A BELORGARD HAMLET FAIRGROUND, TOWN CRIER & ARCHERY BUTTS SUITE")
	print("==========================================================================")

	await _render_frames(2)
	var base_orphans := _orphan_count()

	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed := ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher if packed != null else null
	_gate("W9A-01", launcher != null, "RealmLauncher PackedScene instantiates cleanly")
	if launcher == null:
		quit(1)
		return

	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _render_frames(3)

	# --------------------------------------------------------------------------
	# Section 1: Belorgard Boot, Grounded Placement, Clearances & Visual Modes
	# --------------------------------------------------------------------------
	print("\n== 1. Belorgard Boot, Grounded Fairground Placement & Wave 7 Clearance")
	var boot_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_HAMLET,
		"seed": 1,
		"preset": "old_empire",
		"slot": 0,
		"build_visual_meshes": false,
	})
	await _physics_frames(5)
	await _render_frames(3)

	var hamlet_node: HamletDemo = launcher.active_world as HamletDemo
	var stations: HamletActivityStations = hamlet_node.hamlet_stations if hamlet_node != null else null
	var events: HamletLivingEvents = hamlet_node.hamlet_events if hamlet_node != null else null
	_gate(
		"W9A-02",
		bool(boot_res.get("ok", false))
		and hamlet_node != null
		and hamlet_node.settlement_name == "Belorgard"
		and stations != null and stations.station_count() == 4
		and events != null and events.event_count() == 2,
		"Belorgard boots via RealmLauncher with 4 Wave 7 stations + Wave 9A HamletLivingEvents",
		"settlement=%s stations=%d events=%d" % [
			hamlet_node.settlement_name if hamlet_node != null else "none",
			stations.station_count() if stations != null else 0,
			events.event_count() if events != null else 0,
		]
	)
	if hamlet_node == null or stations == null or events == null:
		launcher.queue_free()
		await _render_frames(4)
		quit(1)
		return

	# Freeze variable wall-clock _process(dt) ticks so explicit deterministic tick_events(0.05)
	# drives exact _sim_time_ms even when invoked without --fixed-fps 60.
	hamlet_node.set_process(false)
	var init_state := events.export_state_dict()
	init_state["sim_time_ms"] = 0
	events.import_state_dict(init_state)

	var ev_list := events.list_events()
	var ev_ids: Array[String] = []
	for e: Dictionary in ev_list:
		ev_ids.append(String(e["id"]))
	var pos_map := hamlet_node.get_hamlet_event_positions()
	_gate(
		"W9A-03",
		ev_ids == EventsT.EVENT_ORDER
		and pos_map.has("village_crier") and pos_map["village_crier"] is Vector3
		and pos_map.has("archery_butts") and pos_map["archery_butts"] is Vector3
		and pos_map.has("courtyard_goose") and pos_map["courtyard_goose"] is Vector3
		and pos_map.has("village_hound") and pos_map["village_hound"] is Vector3
		and not hamlet_node.is_hamlet_event_open(),
		"Canonical event order & HamletDemo helper APIs exposed cleanly",
		"ids=%s" % ",".join(ev_ids)
	)

	var all_grounded := ev_list.size() == 2
	var all_clear_spawn := ev_list.size() == 2
	var all_clear_houses := ev_list.size() == 2
	var all_clear_stations := ev_list.size() == 2
	var min_station_m := 999.0
	var event_coords := {}
	for e: Dictionary in ev_list:
		var eid := String(e["id"])
		var wp: Vector3 = e["world_pos"] as Vector3
		var gy := hamlet_node.world.ground_y(wp)
		if not bool(e.get("grounded", false)) or not is_finite(gy) or absf(wp.y - gy) > 0.02:
			all_grounded = false
		if not bool(e.get("clear_of_spawn", false)) or float(e.get("dist_to_spawn_m", 0.0)) < 1.5:
			all_clear_spawn = false
		if not bool(e.get("clear_of_houses", false)) or float(e.get("min_house_clearance_m", 0.0)) < 0.5:
			all_clear_houses = false
		for sr: Dictionary in stations.list_stations():
			var sw: Vector3 = sr["world_pos"] as Vector3
			var dm := Vector2(wp.x - sw.x, wp.z - sw.z).length()
			min_station_m = minf(min_station_m, dm)
			if dm < 2.0:
				all_clear_stations = false
		event_coords[eid] = [roundi(wp.x * 100.0), roundi(wp.y * 100.0), roundi(wp.z * 100.0)]

	var crier_home_w: Vector3 = ev_list[0]["world_pos"] as Vector3
	var butts_w: Vector3 = ev_list[1]["world_pos"] as Vector3
	var peer_dist_m := Vector2(crier_home_w.x - butts_w.x, crier_home_w.z - butts_w.z).length()

	_gate(
		"W9A-04",
		all_grounded,
		"Town Crier post & Archery Butts are cleanly grounded flush on Belorgard terrain height",
		"coords=%s" % str(event_coords)
	)
	_gate(
		"W9A-05",
		all_clear_spawn and all_clear_houses and all_clear_stations and peer_dist_m >= 2.0,
		"Generous clearance from all 4 Wave 7 stations, houses, player spawn & peer fair features",
		"min_station=%.2fm peer=%.2fm" % [min_station_m, peer_dist_m]
	)

	var headless_meshes := _count_mesh_instances(events)
	events.build_events(hamlet_node.world, hamlet_node.hamlet, true)
	var visual_meshes := _count_mesh_instances(events)
	events.build_events(hamlet_node.world, hamlet_node.hamlet, false)
	var restored_headless_meshes := _count_mesh_instances(events)
	_gate(
		"W9A-06",
		headless_meshes == 0 and visual_meshes >= 90 and restored_headless_meshes == 0,
		"Headless mode builds 0 meshes while visual mode builds rich fairground voxel meshes",
		"headless=%d visual_parts=%d" % [headless_meshes, visual_meshes]
	)

	var poles: Array = pos_map.get("bunting_poles", []) as Array
	var poles_grounded := poles.size() >= 3
	for pp_v: Variant in poles:
		var pp: Vector3 = pp_v as Vector3
		var gy := hamlet_node.world.ground_y(pp)
		if not pp.is_finite() or not is_finite(gy) or absf(pp.y - gy) > 0.02:
			poles_grounded = false
	_gate(
		"W9A-07",
		poles_grounded,
		"All festival garland bunting poles are grounded flush on Belorgard terrain",
		"poles=%d" % poles.size()
	)
	_gate(
		"W9A-08",
		events.catalog_count() == 146
		and events.has_catalog_cue("ui_notice_chime")
		and events.has_catalog_cue("page_turn")
		and events.has_catalog_cue("ui_coin_clink")
		and events.has_catalog_cue("wpn_ranged_release")
		and events.has_catalog_cue("cheer")
		and events.has_catalog_cue("ui_panel_open")
		and events.has_catalog_cue("ui_panel_close"),
		"146-SFX audio catalog verified for all fairground sound cues",
		"catalog=%d" % events.catalog_count()
	)

	_digest["placement"] = {
		"ids": ev_ids,
		"coords": event_coords,
		"visual_meshes": visual_meshes,
		"poles": poles.size(),
	}

	# --------------------------------------------------------------------------
	# Section 2: Deterministic Town Crier & Courtyard Fauna Terrain-Flush Locomotion
	# --------------------------------------------------------------------------
	print("\n== 2. Deterministic Town Crier & Courtyard Fauna Locomotion")
	var p0_map := events.get_event_positions()
	var crier_prev: Vector3 = p0_map["village_crier"] as Vector3
	var goose_prev: Vector3 = p0_map["courtyard_goose"] as Vector3
	var hound_prev: Vector3 = p0_map["village_hound"] as Vector3
	var crier_travel := 0.0
	var goose_travel := 0.0
	var hound_travel := 0.0
	var crier_max_err := 0.0
	var goose_max_err := 0.0
	var hound_max_err := 0.0

	for _step in 36:
		events.tick_events(0.05)
		var pm := events.get_event_positions()
		var cp: Vector3 = pm["village_crier"] as Vector3
		var gp: Vector3 = pm["courtyard_goose"] as Vector3
		var hp: Vector3 = pm["village_hound"] as Vector3
		crier_travel += Vector2(cp.x - crier_prev.x, cp.z - crier_prev.z).length()
		goose_travel += Vector2(gp.x - goose_prev.x, gp.z - goose_prev.z).length()
		hound_travel += Vector2(hp.x - hound_prev.x, hp.z - hound_prev.z).length()
		crier_prev = cp
		goose_prev = gp
		hound_prev = hp
		crier_max_err = maxf(crier_max_err, absf(cp.y - hamlet_node.world.ground_y(cp)))
		goose_max_err = maxf(goose_max_err, absf(gp.y - hamlet_node.world.ground_y(gp)))
		hound_max_err = maxf(hound_max_err, absf(hp.y - hamlet_node.world.ground_y(hp)))

	_gate(
		"W9A-09",
		crier_travel >= 0.8 and crier_max_err <= 0.02,
		"Town Crier paces deterministically along square circuit flush on terrain (0 floating)",
		"travel=%.2fm max_err=%.4fm" % [crier_travel, crier_max_err]
	)

	# Continue ticking through a corner proclamation pause & next leg
	var max_home_r := 0.0
	for _step2 in 80:
		events.tick_events(0.05)
		var cp2: Vector3 = events.get_event_positions()["village_crier"] as Vector3
		crier_max_err = maxf(crier_max_err, absf(cp2.y - hamlet_node.world.ground_y(cp2)))
		max_home_r = maxf(max_home_r, Vector2(cp2.x - crier_home_w.x, cp2.z - crier_home_w.z).length())
	_gate(
		"W9A-10",
		max_home_r >= 0.4 and max_home_r <= 2.2 and crier_max_err <= 0.02,
		"Town Crier completes full corner pause & circuit bounded tightly around Proclamation Post",
		"max_r=%.2fm max_err=%.4fm" % [max_home_r, crier_max_err]
	)
	_gate(
		"W9A-11",
		goose_travel >= 0.4 and goose_max_err <= 0.02,
		"Courtyard Goose waddles deterministically across the village green flush on terrain",
		"travel=%.2fm max_err=%.4fm" % [goose_travel, goose_max_err]
	)
	_gate(
		"W9A-12",
		hound_travel >= 0.7 and hound_max_err <= 0.02,
		"Village Hound patrols deterministically across the village green flush on terrain",
		"travel=%.2fm max_err=%.4fm" % [hound_travel, hound_max_err]
	)

	var p_after_tick := events.get_event_positions()
	_digest["locomotion"] = {
		"crier_xz": [roundi((p_after_tick["village_crier"] as Vector3).x * 100.0), roundi((p_after_tick["village_crier"] as Vector3).z * 100.0)],
		"goose_xz": [roundi((p_after_tick["courtyard_goose"] as Vector3).x * 100.0), roundi((p_after_tick["courtyard_goose"] as Vector3).z * 100.0)],
		"hound_xz": [roundi((p_after_tick["village_hound"] as Vector3).x * 100.0), roundi((p_after_tick["village_hound"] as Vector3).z * 100.0)],
	}

	# --------------------------------------------------------------------------
	# Section 3: Canonical [E] Interact, Upright Hearthfolk UI & Town Crier Actions
	# --------------------------------------------------------------------------
	print("\n== 3. Canonical [E] Interact, Upright Hearthfolk UiSkin & Town Crier")
	var live_crier_pos: Vector3 = events.get_event_world_pos("village_crier")
	hamlet_node.player_actor.global_position = live_crier_pos + Vector3(0.0, 0.1, 1.1)
	var prox := events.update_proximity(hamlet_node.player_actor.global_position, false)
	var prompt_vis := events.get_prompt_panel() != null and events.get_prompt_panel().visible
	_gate(
		"W9A-13",
		String(prox.get("id", "")) == "village_crier" and prompt_vis,
		"Proximity detector & prompt activate beside the pacing Town Crier",
		"dist=%.2fm" % float(prox.get("distance_m", -1.0))
	)

	hamlet_node._unhandled_input(_make_action_event(&"interact"))
	await _render_frames(2)
	var modal_panel := events.get_modal_panel()
	var modal_skin := String(modal_panel.theme.get_meta("skin_id", "")) if (modal_panel != null and modal_panel.theme != null) else ""
	var crier_btns := events.get_action_buttons()
	_gate(
		"W9A-14",
		events.is_modal_open()
		and hamlet_node.is_hamlet_event_open()
		and events.get_active_event_id() == "village_crier"
		and modal_skin == "hearthfolk"
		and _subtree_upright(modal_panel)
		and crier_btns.size() == 3
		and not events.get_prompt_panel().visible,
		"Canonical `interact` opens upright Hearthfolk UiSkin Town Crier overlay with 3 actions",
		"skin=%s buttons=%d" % [modal_skin, crier_btns.size()]
	)

	var notices_before: int = (hamlet_node.notice_feed.get_toasts(0).size() + hamlet_node.notice_feed.get_pending_toasts(0).size() + hamlet_node.notice_feed.get_journal(0).size()) if hamlet_node.notice_feed != null else 0
	var cr_b0 := events.press_action_button(0) # hear_proclamation
	var cr_b1 := events.press_action_button(1) # ask_prices_rumours
	var s0_pre_charity := events.get_slot_state(0)
	var silver_pre_charity := int(s0_pre_charity["silver_coins"])
	var cr_b2 := events.press_action_button(2) # donate_charity
	var s0_post_crier := events.get_slot_state(0)
	var notices_after: int = (hamlet_node.notice_feed.get_toasts(0).size() + hamlet_node.notice_feed.get_pending_toasts(0).size() + hamlet_node.notice_feed.get_journal(0).size()) if hamlet_node.notice_feed != null else 0

	_gate(
		"W9A-15",
		bool(cr_b0.get("ok", false))
		and String(cr_b0.get("cue_id", "")) == "ui_notice_chime"
		and int(s0_post_crier["proclamations_heard"]) == 1
		and int(s0_post_crier["last_proclamation_id_i64"]) > (1 << 53)
		and String(s0_post_crier["last_proclamation_text"]).find(RealmTravelSignpost.HAMLET_PLACE_NAME) >= 0
		and notices_after > notices_before,
		"Town Crier [0] Hear Proclamation mints >2^53 $i64 ID, posts NoticeFeed toast & plays `ui_notice_chime`",
		"heard=%d notices=%d->%d" % [int(s0_post_crier["proclamations_heard"]), notices_before, notices_after]
	)
	_gate(
		"W9A-16",
		bool(cr_b1.get("ok", false))
		and String(cr_b1.get("cue_id", "")) == "page_turn"
		and int(s0_post_crier["rumours_asked"]) == 1
		and String(s0_post_crier["last_rumour_text"]).find(RealmTravelSignpost.HAMLET_PLACE_NAME) >= 0,
		"Town Crier [1] Ask Regional Prices & Rumours updates market word & plays `page_turn`",
		"rumours=%d" % int(s0_post_crier["rumours_asked"])
	)
	_gate(
		"W9A-17",
		bool(cr_b2.get("ok", false))
		and String(cr_b2.get("cue_id", "")) == "ui_coin_clink"
		and int(s0_post_crier["silver_coins"]) == silver_pre_charity - EventsT.CHARITY_DONATION_SILVER
		and int(s0_post_crier["charity_donated_silver"]) == EventsT.CHARITY_DONATION_SILVER
		and int(s0_post_crier["goodwill_points"]) == EventsT.CHARITY_GOODWILL_GAIN
		and String(s0_post_crier["goodwill_tier"]) == "Friend of the Green",
		"Town Crier [2] Donate to Harvest Charity Box deducts 5s, boosts Goodwill & plays `ui_coin_clink`",
		"goodwill=%d (%s) silver=%d->%d" % [
			int(s0_post_crier["goodwill_points"]), String(s0_post_crier["goodwill_tier"]),
			silver_pre_charity, int(s0_post_crier["silver_coins"]),
		]
	)

	var fit_720 := await _check_modal_viewport_fit(events, Vector2i(1280, 720))
	_gate(
		"W9A-18",
		bool(fit_720["ok"]),
		"Upright Hearthfolk UiSkin overlay fits cleanly at 1280x720 with zero clipping & zero rotation",
		str(fit_720["details"])
	)
	var fit_1080 := await _check_modal_viewport_fit(events, Vector2i(1920, 1080))
	_gate(
		"W9A-19",
		bool(fit_1080["ok"]),
		"Upright Hearthfolk UiSkin overlay fits cleanly at 1920x1080 with zero clipping & zero rotation",
		str(fit_1080["details"])
	)

	# --------------------------------------------------------------------------
	# Section 4: Belorgard Archery Butts Live 3-Arrow Fair Shoot via ArcheryMilitiaSim
	# --------------------------------------------------------------------------
	print("\n== 4. Belorgard Archery Butts 3-Arrow Fair Shoot (ArcheryMilitiaSim)")
	var hud_before_arch := hamlet_node.get_hud_stats_text()
	var open_butts := hamlet_node.action_open_hamlet_event("archery_butts", 0)
	await _render_frames(2)
	var butts_btns := events.get_action_buttons()
	_gate(
		"W9A-20",
		bool(open_butts.get("ok", false))
		and hamlet_node.is_hamlet_event_open()
		and events.get_active_event_id() == "archery_butts"
		and butts_btns.size() == 4
		and _subtree_upright(events.get_modal_panel()),
		"HamletDemo.action_open_hamlet_event opens upright Archery Butts overlay with 4 actions",
		"buttons=%d" % butts_btns.size()
	)

	var neg_loose := events.perform_event_action(0, "archery_butts", "loose_steady_arrow")
	var neg_claim := events.perform_event_action(0, "archery_butts", "claim_ribbon_purse")
	_gate(
		"W9A-21",
		not bool(neg_loose.get("ok", true)) and String(neg_loose.get("error", "")) == "no_active_shoot_round"
		and not bool(neg_claim.get("ok", true)) and String(neg_claim.get("error", "")) == "no_completed_round_to_claim",
		"Negative guards refuse loosing arrow or claiming ribbon before entering fair shoot"
	)

	var s0_pre_entry := events.get_slot_state(0)
	var silver_pre_entry := int(s0_pre_entry["silver_coins"])
	var levy_before := int(events.get_archery_shire_state().get("yeoman_levy_readiness_bp", 0))
	var trials_before := int((s0_pre_entry["archery_militia"] as Dictionary).get("ballistic_trials_run", 0))

	var ar_enter := events.press_action_button(0) # enter_fair_shoot (-5 silver)
	var s0_entered := events.get_slot_state(0)
	_gate(
		"W9A-22",
		bool(ar_enter.get("ok", false))
		and String(ar_enter.get("cue_id", "")) == "ui_coin_clink"
		and bool(s0_entered["archery_round_active"])
		and int(s0_entered["archery_arrows_remaining"]) == 3
		and int(s0_entered["silver_coins"]) == silver_pre_entry - EventsT.ARCHERY_ENTRY_SILVER,
		"Archery Butts [0] Enter 3-Arrow Fair Shoot deducts 5s, sets deterministic breeze & emits `ui_coin_clink`",
		"wind=%s (%d dkts)" % [String(s0_entered["archery_wind_label"]), int(s0_entered["archery_wind_dkts"])]
	)

	var shot1 := events.press_action_button(1) # loose_steady_arrow
	var s0_after_s1 := events.get_slot_state(0)
	var trials_after_s1 := int((s0_after_s1["archery_militia"] as Dictionary).get("ballistic_trials_run", 0))
	var shots_arr_1: Array = s0_after_s1["archery_round_shots"] as Array
	_gate(
		"W9A-23",
		bool(shot1.get("ok", false))
		and String(shot1.get("cue_id", "")) == "wpn_ranged_release"
		and trials_after_s1 == trials_before + 1
		and shots_arr_1.size() == 1
		and int((shots_arr_1[0] as Dictionary).get("shot_id_i64", 0)) > (1 << 53)
		and int(s0_after_s1["archery_arrows_remaining"]) == 2,
		"Archery Butts [1] Steady Aim runs live ArcheryMilitiaSim ballistic trial & emits `wpn_ranged_release`",
		"ring=%s pts=%d" % [String((shots_arr_1[0] as Dictionary).get("ring", "")), int((shots_arr_1[0] as Dictionary).get("points", 0))]
	)

	var shot2 := events.press_action_button(2) # loose_snap_arrow
	var shot3 := events.press_action_button(1) # loose_steady_arrow (3rd arrow finishes round!)
	var s0_after_s3 := events.get_slot_state(0)
	var round_score_0 := int(s0_after_s3["archery_round_score"])
	_gate(
		"W9A-24",
		bool(shot2.get("ok", false)) and bool(shot3.get("ok", false))
		and not bool(s0_after_s3["archery_round_active"])
		and bool(s0_after_s3["archery_round_complete"])
		and int(s0_after_s3["archery_arrows_remaining"]) == 0
		and int(s0_after_s3["archery_arrows_shot_total"]) == 3
		and int(s0_after_s3["archery_high_score"]) == round_score_0
		and round_score_0 > 0,
		"3-Arrow Fair Shoot completes cleanly with Steady Aim + Quick Snap shots & updates high score",
		"score=%d hits=%d/3 bullseyes=%d" % [
			round_score_0, int(s0_after_s3["archery_round_hits"]), int(s0_after_s3["archery_round_bullseyes"])
		]
	)

	var silver_pre_claim := int(s0_after_s3["silver_coins"])
	var claim_res := events.press_action_button(3) # claim_ribbon_purse
	var s0_claimed := events.get_slot_state(0)
	var ribbons_0: Array = s0_claimed["archery_ribbons_won"] as Array
	var levy_after := int(events.get_archery_shire_state().get("yeoman_levy_readiness_bp", 0))
	var hud_after_arch := hamlet_node.get_hud_stats_text()
	_gate(
		"W9A-25",
		bool(claim_res.get("ok", false))
		and String(claim_res.get("cue_id", "")) == "cheer"
		and ribbons_0.size() == 1
		and int((ribbons_0[0] as Dictionary).get("ribbon_id", 0)) > (1 << 53)
		and int(s0_claimed["archery_silver_won_total"]) > 0
		and int(s0_claimed["silver_coins"]) > silver_pre_claim
		and levy_after > levy_before
		and hud_after_arch != hud_before_arch
		and hud_after_arch.find("Fair Best: %d" % round_score_0) >= 0,
		"Claim Marksman Ribbon mints >2^53 $i64 ribbon, pays purse, drills Shire Levy & updates HUD",
		"ribbon=%s purse=+%ds levy=%d->%d" % [
			String((ribbons_0[0] as Dictionary).get("title", "")),
			int(s0_claimed["archery_silver_won_total"]),
			levy_before, levy_after,
		]
	)

	var audio_receipts: Array = s0_claimed["audio_receipts"] as Array
	var all_audio_ok := not audio_receipts.is_empty()
	for ar_v: Variant in audio_receipts:
		if not bool((ar_v as Dictionary).get("verified_in_catalog", false)):
			all_audio_ok = false
	_gate(
		"W9A-26",
		all_audio_ok and AudioServer.is_bus_mute(0),
		"All emitted fairground audio cues verified in 146-SFX catalog & headless mute preserved",
		"receipts=%d muted=%s" % [audio_receipts.size(), str(AudioServer.is_bus_mute(0))]
	)

	# --------------------------------------------------------------------------
	# Section 5: Strict 2-Player Isolation & Bidirectional Mutual Exclusion
	# --------------------------------------------------------------------------
	print("\n== 5. Multi-Slot Isolation (Slot 0 <-> Slot 1) & Modal Mutual Exclusion")
	var pslots := PlayerSlots.new()
	pslots.join(1001, 0, 0)
	pslots.join(2002, 0, 1)
	var synced := events.sync_player_slots(pslots)
	var s1_before_hash := RealmRng.hash_variant(events.get_slot_state(1))
	var s0_before_hash := RealmRng.hash_variant(events.get_slot_state(0))

	# Slot 0 mutations MUST NOT bleed into Slot 1!
	events.perform_event_action(0, "village_crier", "donate_charity")
	events.perform_event_action(0, "village_crier", "hear_proclamation")
	var s1_after_s0_hash := RealmRng.hash_variant(events.get_slot_state(1))
	var s0_mid_hash := RealmRng.hash_variant(events.get_slot_state(0))
	_gate(
		"W9A-27",
		synced.size() == 2 and synced[0] == 0 and synced[1] == 1
		and s1_before_hash.length() == 64
		and s1_after_s0_hash == s1_before_hash
		and s0_mid_hash != s0_before_hash,
		"Multi-slot isolation: Slot 0 crier & archery actions never bleed into Slot 1",
		"s1=%s" % s1_after_s0_hash.substr(0, 12)
	)

	# Slot 1 independent archery round + crier proclamation MUST NOT bleed into Slot 0!
	events.perform_event_action(1, "village_crier", "hear_proclamation")
	events.perform_event_action(1, "archery_butts", "enter_fair_shoot")
	events.perform_event_action(1, "archery_butts", "loose_snap_arrow")
	events.perform_event_action(1, "archery_butts", "loose_steady_arrow")
	events.perform_event_action(1, "archery_butts", "loose_snap_arrow")
	events.perform_event_action(1, "archery_butts", "claim_ribbon_purse")
	var s0_after_s1_hash := RealmRng.hash_variant(events.get_slot_state(0))
	var s1_after_s1_hash := RealmRng.hash_variant(events.get_slot_state(1))
	var s1_final := events.get_slot_state(1)
	var s0_final := events.get_slot_state(0)
	_gate(
		"W9A-28",
		s0_after_s1_hash == s0_mid_hash
		and s1_after_s1_hash != s1_after_s0_hash
		and int(s1_final["archery_rounds_completed"]) == 1
		and int(s0_final["charity_donations_count"]) == 2
		and int(s1_final["charity_donations_count"]) == 0,
		"Multi-slot isolation: Slot 1 independent archery shoot & crier actions never bleed into Slot 0",
		"s0_score=%d s1_score=%d" % [int(s0_final["archery_high_score"]), int(s1_final["archery_high_score"])]
	)

	# Canonical menu_back closes fair modal cleanly without triggering PauseMenu
	hamlet_node.action_open_hamlet_event("village_crier", 0)
	await _render_frames(1)
	var ctrl_disabled_while_open := not hamlet_node.player_ctrl.input_enabled
	events._unhandled_input(_make_action_event(&"menu_back"))
	await _render_frames(1)
	var closed_cleanly := (not hamlet_node.is_hamlet_event_open()) and (not hamlet_node.pause_menu.visible) and hamlet_node.player_ctrl.input_enabled
	_gate(
		"W9A-29",
		ctrl_disabled_while_open and closed_cleanly,
		"Canonical `menu_back` closes open fairground overlay & restores player control cleanly"
	)

	# Bidirectional PauseMenu & Wave 7 station mutual exclusion
	hamlet_node.action_open_hamlet_event("archery_butts", 0)
	await _render_frames(1)
	stations.open_station("hamlet_market_stall", 0)
	await _render_frames(1)
	var closed_by_station := (not hamlet_node.is_hamlet_event_open()) and stations.is_modal_open()
	hamlet_node.action_open_hamlet_event("village_crier", 0)
	await _render_frames(1)
	var closed_station_by_event := hamlet_node.is_hamlet_event_open() and (not stations.is_modal_open())
	hamlet_node.pause_menu.open()
	await _render_frames(1)
	var closed_by_pause := (not hamlet_node.is_hamlet_event_open()) and hamlet_node.pause_menu.visible and (not events.get_prompt_panel().visible)
	var refused_while_paused := hamlet_node.action_open_hamlet_event("archery_butts", 0)
	hamlet_node.pause_menu.close(false)
	await _render_frames(1)
	var reopen_ok := hamlet_node.action_open_hamlet_event("archery_butts", 0)
	hamlet_node.action_close_hamlet_event(false)
	_gate(
		"W9A-30",
		closed_by_station
		and closed_station_by_event
		and closed_by_pause
		and not bool(refused_while_paused.get("ok", true))
		and String(refused_while_paused.get("error", "")) == "pause_menu_open"
		and bool(reopen_ok.get("ok", false)),
		"Bidirectional PauseMenu & Wave 7 Station mutual exclusion enforced cleanly"
	)

	# --------------------------------------------------------------------------
	# Section 6: Lossless `$i64` Save/Load Round-Trip Exact Equality
	# --------------------------------------------------------------------------
	print("\n== 6. Lossless `$i64` Save/Load Round-Trip Exact Equality")
	var exported := events.export_state_dict()
	var json_text := JSON.stringify(exported)
	var parsed: Variant = JSON.parse_string(json_text)
	var digest_before := events.state_digest()
	var arch_hash_before := events.archery_sim.state_hash()
	var orig_s0 := events.get_slot_state(0)
	var orig_sess_i64 := int(orig_s0["session_id_i64"])
	var orig_proc_i64 := int(orig_s0["last_proclamation_id_i64"])
	var orig_rib_i64 := int(((orig_s0["archery_ribbons_won"] as Array)[0] as Dictionary)["ribbon_id"])

	var restored := EventsT.new()
	var imp_ok := restored.import_state_dict(parsed as Dictionary) if (parsed is Dictionary) else false
	var digest_after := restored.state_digest()
	var arch_hash_after := restored.archery_sim.state_hash() if restored.archery_sim != null else ""
	var rest_s0 := restored.get_slot_state(0)
	var rest_sess_i64 := int(rest_s0.get("session_id_i64", 0))
	var rest_proc_i64 := int(rest_s0.get("last_proclamation_id_i64", 0))
	var rest_rib_i64 := int((((rest_s0.get("archery_ribbons_won", [{}]) as Array)[0]) as Dictionary).get("ribbon_id", 0))
	var bad_imp := restored.import_state_dict({"format": "corrupt/0"})
	restored.prepare_for_teardown()
	restored.free()

	_gate(
		"W9A-31",
		json_text.find('"$i64"') != -1
		and imp_ok
		and digest_after == digest_before
		and arch_hash_after == arch_hash_before
		and orig_sess_i64 > (1 << 53) and rest_sess_i64 == orig_sess_i64
		and orig_proc_i64 > (1 << 53) and rest_proc_i64 == orig_proc_i64
		and orig_rib_i64 > (1 << 53) and rest_rib_i64 == orig_rib_i64
		and not bad_imp,
		"Lossless `$i64` export/JSON/import_state_dict()->bool preserves exact digest, ArcheryMilitiaSim & 64-bit IDs",
		"digest=%s" % digest_before.substr(0, 16)
	)

	_digest["events_state_digest"] = digest_before
	_digest["archery_sim_hash"] = arch_hash_before
	_digest["slot0_actions"] = int(orig_s0["actions_taken"])
	_digest["slot1_actions"] = int(events.get_slot_state(1)["actions_taken"])

	# --------------------------------------------------------------------------
	# Section 7: Zero-Orphan Teardown (Standalone + Full Launcher) & Static Hygiene
	# --------------------------------------------------------------------------
	print("\n== 7. Zero-Orphan Teardown & Static Hygiene Audit")
	var pre_standalone_orphans := _orphan_count()
	var solo := EventsT.new()
	root.add_child(solo)
	solo.setup_for_hamlet(null, hamlet_node.world, hamlet_node.hamlet, hamlet_node.site_data, true)
	solo.tick_events(0.1)
	solo.open_event("archery_butts", 0)
	solo.perform_event_action(0, "archery_butts", "enter_fair_shoot")
	solo.prepare_for_teardown()
	root.remove_child(solo)
	solo.free()
	await _render_frames(2)
	var standalone_orphan_delta := _orphan_count() - pre_standalone_orphans
	_gate(
		"W9A-32",
		standalone_orphan_delta == 0,
		"Standalone HamletLivingEvents visual build + prepare_for_teardown() leaves 0 leaked orphan nodes",
		"orphan_delta=%d" % standalone_orphan_delta
	)

	var ret_res := launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orphans_after_return := _orphan_count() - base_orphans
	_gate(
		"W9A-33",
		bool(ret_res.get("ok", false)) and launcher.active_world == null and orphans_after_return == 0,
		"RealmLauncher.return_to_menu() tears down Belorgard + stations + fair events with 0 orphans",
		"orphan_delta=%d" % orphans_after_return
	)

	launcher.queue_free()
	await _render_frames(5)
	await _physics_frames(2)
	_cleanup_temp_dirs()
	await _render_frames(2)
	var final_orphans := _orphan_count() - base_orphans
	_gate(
		"W9A-34",
		final_orphans == 0,
		"Full RealmLauncher teardown leaves 0 final orphan nodes",
		"orphan_delta=%d" % final_orphans
	)

	var re_raw_key := RegEx.new()
	re_raw_key.compile(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")
	var re_rng := RegEx.new()
	re_rng.compile(r"\b(randf|randi|randf_range|randi_range|randomize|RandomNumberGenerator)\b")
	var re_ser := RegEx.new()
	re_ser.compile(r"\b(var_to_bytes|bytes_to_var|store_var|get_var)\s*\(")
	var re_sing := RegEx.new()
	re_sing.compile(r"static var (the_)?player\b|static var (local_)?(player|controller)s?\b|/root/[Pp]layer|add_to_group\(&?\"player\"\)")
	var hygiene_hits := 0
	for res_p: String in ["res://scenes/hamlet/hamlet_living_events.gd", "res://scenes/hamlet/hamlet_demo.gd"]:
		var abs_p := ProjectSettings.globalize_path(res_p)
		var stripped := _strip_comments_and_strings(FileAccess.get_file_as_string(abs_p))
		for ln: String in stripped.split("\n"):
			if re_raw_key.search(ln) != null or re_rng.search(ln) != null or re_ser.search(ln) != null or re_sing.search(ln) != null:
				hygiene_hits += 1
	_gate(
		"W9A-35",
		hygiene_hits == 0,
		"Static hygiene: 0 raw keys, 0 raw RNG, 0 player singletons, 0 var_to_bytes/store_var",
		"hits=%d" % hygiene_hits
	)

	_digest["passed"] = _passed + 1
	_digest["failed"] = _failed
	_digest["final_orphans"] = final_orphans
	_digest["hygiene_hits"] = hygiene_hits
	var final_digest := RealmRng.hash_variant(_digest)
	_gate(
		"W9A-36",
		final_digest.length() == 64 and _failed == 0,
		"Canonical SHA-256 deterministic run digest computed cleanly",
		"digest=%s" % final_digest.substr(0, 16)
	)

	print("==========================================================================")
	print("WAVE9_HAMLET_EVENTS_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("WAVE9_HAMLET_EVENTS_DIGEST=%s" % final_digest)
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
