extends SceneTree
## Wave 7 Belorgard Hamlet Live Interactive Stations Verification Suite (>= 26 Gates).
##
## Verifies end-to-end inside a deterministic headless Godot session:
##   1. Belorgard Hamlet boots live via `RealmLauncher` with all 4 grounded 3D voxel stations
##      (`hamlet_notice_board`, `hamlet_blacksmith_anvil`, `hamlet_market_stall`,
##      `hamlet_wayfarer_hearth`), exact terrain grounding, zero overlap with spawn/houses,
##      and full visual-mesh + lightweight headless (`build_visual_meshes=false`) support.
##   2. Canonical `interact` InputMap routing, upright Hearthfolk Parchment `UiSkin` modal
##      (`rotation == 0.0`), and 3 real interactive action buttons per station mutating live
##      Chronicle gossip/contracts, `CampcraftHearthSim` gear care & stew, local hamlet staple
##      trading, and `HorsemanshipStablesSim` steed grooming/watering with verified 146-SFX
##      audio (`page_turn`, `ui_notice_chime`, `clang_metal`, `ui_coin_clink`, `fire_hearth`,
##      `innkeeper_polish`, `water_lap`), live HUD readout updates, and preserved headless mute.
##   3. Strict 2-player `PlayerSlots` isolation (Slot 0 actions never bleed into Slot 1 & vice versa).
##   4. Bidirectional PauseMenu mutual exclusion & canonical `menu_back` modal closing.
##   5. Lossless `$i64` `export_state_dict()` / `import_state_dict()` JSON round-trip & identical digest.
##   6. `RealmLauncher.return_to_menu()` leaves 0 leaked orphan nodes + static hygiene audit.
##   7. Prints bit-identical `WAVE7_HAMLET_DIGEST=<sha256>` across repeated runs.
##
## Run TWICE headless and assert bit-identical `WAVE7_HAMLET_DIGEST`:
##   Godot_v4.8-beta5_win64_console.exe --headless --fixed-fps 60 --path game -s res://tests/wave7_hamlet/test_wave7_hamlet_stations.gd

const LAUNCHER_SCENE := "res://scenes/launcher.tscn"
const StationsT := preload("res://scenes/hamlet/hamlet_activity_stations.gd")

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
	var base := ProjectSettings.globalize_path("user://wave7_hamlet_test_tmp")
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


func _run() -> void:
	print("==========================================================================")
	print("WAVE 7 BELORGARD HAMLET LIVE INTERACTIVE STATIONS VERIFICATION SUITE")
	print("==========================================================================")

	await _render_frames(2)
	var base_orphans := _orphan_count()

	var tmp_saves := _make_temp_dir("saves")
	var tmp_prefs := _make_temp_dir("prefs")

	var packed := ResourceLoader.load(LAUNCHER_SCENE) as PackedScene
	var launcher: RealmLauncher = packed.instantiate() as RealmLauncher if packed != null else null
	_gate("W7H-01", launcher != null, "RealmLauncher PackedScene instantiates cleanly")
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
	# Section 1: Boot Belorgard Hamlet via RealmLauncher & Grounding Audit
	# --------------------------------------------------------------------------
	print("\n== 1. Belorgard Hamlet Boot, 4 Grounded Stations & Visual/Headless Modes")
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
	_gate(
		"W7H-02",
		bool(boot_res.get("ok", false)) and hamlet_node != null and hamlet_node.settlement_name == "Belorgard" and stations != null,
		"Belorgard Hamlet boots via RealmLauncher with HamletActivityStations mounted",
		"settlement=%s residents=%d" % [
			hamlet_node.settlement_name if hamlet_node != null else "none",
			hamlet_node.npc_actors.size() if hamlet_node != null else 0,
		]
	)
	if hamlet_node == null or stations == null:
		launcher.queue_free()
		await _render_frames(4)
		quit(1)
		return

	var st_list := stations.list_stations()
	var st_ids: Array[String] = []
	var all_grounded := st_list.size() == 4
	var all_clear_spawn := st_list.size() == 4
	var all_clear_houses := st_list.size() == 4
	var station_coords: Dictionary = {}
	for s: Dictionary in st_list:
		var sid := String(s["id"])
		st_ids.append(sid)
		var wp: Vector3 = s["world_pos"] as Vector3
		var gy := hamlet_node.world.ground_y(wp)
		if not bool(s.get("grounded", false)) or not is_finite(gy) or absf(wp.y - gy) > 0.02:
			all_grounded = false
		if not bool(s.get("clear_of_spawn", false)) or float(s.get("dist_to_spawn_m", 0.0)) < 1.5:
			all_clear_spawn = false
		if not bool(s.get("clear_of_houses", false)) or float(s.get("min_house_clearance_m", 0.0)) < 0.5:
			all_clear_houses = false
		station_coords[sid] = [roundi(wp.x * 100.0), roundi(wp.y * 100.0), roundi(wp.z * 100.0)]

	var min_pair_m := 999.0
	for i in st_list.size():
		for j in range(i + 1, st_list.size()):
			var pi: Vector3 = st_list[i]["world_pos"] as Vector3
			var pj: Vector3 = st_list[j]["world_pos"] as Vector3
			min_pair_m = minf(min_pair_m, Vector2(pi.x - pj.x, pi.z - pj.z).length())

	_gate(
		"W7H-03",
		st_ids == StationsT.STATION_ORDER,
		"All 4 required Belorgard village stations registered in canonical order",
		",".join(st_ids)
	)
	_gate(
		"W7H-04",
		all_grounded,
		"All 4 stations are cleanly grounded flush on Belorgard terrain height",
		"coords=%s" % str(station_coords)
	)
	_gate(
		"W7H-05",
		all_clear_spawn and all_clear_houses and min_pair_m >= 2.0,
		"Zero overlap with player spawn, houses, or peer stations around the square",
		"min_pair=%.2fm" % min_pair_m
	)

	# Verify both headless lightweight mode (0 meshes when build_visual_meshes=false) AND full visual-mesh mode
	var headless_meshes := _count_mesh_instances(stations)
	stations.build_stations(hamlet_node.world, hamlet_node.hamlet, true)
	var visual_meshes := _count_mesh_instances(stations)
	var visual_ok := headless_meshes == 0 and visual_meshes >= 60
	# Return to clean lightweight mode matching build_visual_meshes=false
	stations.build_stations(hamlet_node.world, hamlet_node.hamlet, false)
	_gate(
		"W7H-06",
		visual_ok,
		"Stations support both lightweight headless mode (0 meshes) and rich 3D voxel meshes",
		"headless=%d visual_parts=%d" % [headless_meshes, visual_meshes]
	)
	_gate(
		"W7H-07",
		stations.catalog_count() == 146
		and stations.has_catalog_cue("clang_metal")
		and stations.has_catalog_cue("ui_coin_clink")
		and stations.has_catalog_cue("fire_hearth")
		and stations.has_catalog_cue("water_lap")
		and stations.has_catalog_cue("page_turn")
		and stations.has_catalog_cue("ui_notice_chime"),
		"146-SFX audio catalog verified for all station sound cues",
		"catalog=%d" % stations.catalog_count()
	)

	_digest["stations_grounding"] = {
		"ids": st_ids,
		"coords": station_coords,
		"visual_meshes": visual_meshes,
		"catalog_count": stations.catalog_count(),
	}

	# --------------------------------------------------------------------------
	# Section 2: Canonical `interact`, Upright Hearthfolk Modal & All 4 Stations
	# --------------------------------------------------------------------------
	print("\n== 2. Canonical `interact`, Upright Hearthfolk UiSkin Modal & 4 Live Stations")
	var hud_before := hamlet_node.get_hud_stats_text()

	# Move player beside Notice Board and press canonical `interact` InputMap action!
	var nb_pos: Vector3 = stations.get_station("hamlet_notice_board")["world_pos"] as Vector3
	# The interact key goes to whatever is nearer, a resident or a station (hamlet_demo `_site_nearer_than_talk`, the
	# same rule as the HUD prompt). Residents now walk to work sites past the board, so one can stand nearer to the
	# spot 1.4 m out than the board is. Stand where a player would: the first spot around the board, nearest first,
	# where the board is the nearer thing.
	var nb_spot := nb_pos + Vector3(0.0, 0.1, 1.4)
	for r: float in [1.4, 1.0, 0.7]:
		var found := false
		for k in 8:
			var a := TAU * float(k) / 8.0
			var cand := nb_pos + Vector3(sin(a) * r, 0.1, cos(a) * r)
			hamlet_node.player_actor.global_position = cand
			hamlet_node.player_actor.face_yaw = atan2(nb_pos.x - cand.x, nb_pos.z - cand.z)
			if hamlet_node.call(&"_site_nearer_than_talk") or HamletTalk.of(hamlet_node).nearest(cand,
					Vector3(sin(hamlet_node.player_actor.face_yaw), 0.0, cos(hamlet_node.player_actor.face_yaw))).is_empty():
				nb_spot = cand
				found = true
				break
		if found:
			break
	hamlet_node.player_actor.global_position = nb_spot
	hamlet_node.player_actor.face_yaw = atan2(nb_pos.x - nb_spot.x, nb_pos.z - nb_spot.z)
	var prox := stations.update_proximity(hamlet_node.player_actor.global_position, false)
	var prompt_vis := stations.get_prompt_panel() != null and stations.get_prompt_panel().visible
	_gate(
		"W7H-08",
		String(prox.get("id", "")) == "hamlet_notice_board" and prompt_vis,
		"Proximity detector & prompt activate when standing near Notice Board",
		"dist=%.2fm" % float(prox.get("distance_m", -1.0))
	)

	hamlet_node._unhandled_input(_make_action_event(&"interact"))
	await _render_frames(2)
	var modal_panel := stations.get_modal_panel()
	var modal_skin := String(modal_panel.theme.get_meta("skin_id", "")) if (modal_panel != null and modal_panel.theme != null) else ""
	var action_btns := stations.get_action_buttons()
	_gate(
		"W7H-09",
		stations.is_modal_open()
		and stations.get_active_station_id() == "hamlet_notice_board"
		and modal_skin == "hearthfolk"
		and _subtree_upright(modal_panel)
		and action_btns.size() == 3
		and not stations.get_prompt_panel().visible,
		"Canonical `interact` opens upright Hearthfolk Parchment UiSkin modal with 3 action buttons",
		"skin=%s buttons=%d" % [modal_skin, action_btns.size()]
	)

	# Station 1: Village Notice Board (all 3 buttons!)
	var nb_b0 := stations.press_action_button(0)  # inspect_gossip
	var nb_b1 := stations.press_action_button(1)  # accept_contract
	var nb_b2 := stations.press_action_button(2)  # check_price_causes
	var st_after_nb := stations.get_slot_state(0)
	var nb_contracts: Array = st_after_nb.get("contracts_accepted", []) as Array
	_gate(
		"W7H-10",
		bool(nb_b0.get("ok", false)) and String(nb_b0.get("cue_id", "")) == "page_turn"
		and int(st_after_nb.get("gossip_checked_count", 0)) == 1
		and String(st_after_nb.get("last_gossip_line", "")).find("Belorgard") >= 0,
		"Notice Board [0] Inspect Chronicle Gossip mutates state & emits verified `page_turn` SFX",
		"gossip_n=%d" % int(st_after_nb.get("gossip_checked_count", 0))
	)
	_gate(
		"W7H-11",
		bool(nb_b1.get("ok", false)) and String(nb_b1.get("cue_id", "")) == "ui_notice_chime"
		and nb_contracts.size() == 1
		and int((nb_contracts[0] as Dictionary).get("contract_id", 0)) > (1 << 53),
		"Notice Board [1] Accept Contract signs live bounty with >2^53 $i64 ID & emits `ui_notice_chime`",
		"contract=%s" % String((nb_contracts[0] as Dictionary).get("title", "")) if not nb_contracts.is_empty() else "none"
	)
	_gate(
		"W7H-12",
		bool(nb_b2.get("ok", false)) and String(nb_b2.get("cue_id", "")) == "page_turn"
		and int(st_after_nb.get("price_causes_checked_count", 0)) == 1
		and String(st_after_nb.get("last_price_cause_line", "")).find("Price Causes") >= 0,
		"Notice Board [2] Check Hamlet Price Causes audits live staple drivers & emits `page_turn`",
		"causes_n=%d" % int(st_after_nb.get("price_causes_checked_count", 0))
	)

	# Station 2: Smithy Anvil & Whetstone Bench (live CampcraftHearthSim + clang_metal!)
	var open_anvil := stations.open_station("hamlet_blacksmith_anvil", 0)
	await _render_frames(1)
	var gear_before: Dictionary = (stations.get_slot_state(0).get("campcraft", {}) as Dictionary).get("gear", {}) as Dictionary
	var anv_b0 := stations.press_action_button(0)  # hone_sword
	var anv_b1 := stations.press_action_button(1)  # patch_armour
	var anv_b2 := stations.press_action_button(2)  # wax_bowstring
	var gear_after: Dictionary = (stations.get_slot_state(0).get("campcraft", {}) as Dictionary).get("gear", {}) as Dictionary
	_gate(
		"W7H-13",
		bool(open_anvil.get("ok", false)) and bool(anv_b0.get("ok", false))
		and String(anv_b0.get("cue_id", "")) == "clang_metal"
		and int(gear_after["blade_durability_milli"]) > int(gear_before["blade_durability_milli"])
		and int(gear_after["blade_sharpness_milli"]) > int(gear_before["blade_sharpness_milli"]),
		"Blacksmith Anvil [0] Hone Sword mutates live CampcraftHearthSim blade & emits `clang_metal`",
		"dur=%d->%d sharp=%d->%d" % [
			int(gear_before["blade_durability_milli"]), int(gear_after["blade_durability_milli"]),
			int(gear_before["blade_sharpness_milli"]), int(gear_after["blade_sharpness_milli"]),
		]
	)
	_gate(
		"W7H-14",
		bool(anv_b1.get("ok", false)) and String(anv_b1.get("cue_id", "")) == "clang_metal"
		and int(gear_after["armour_durability_milli"]) > int(gear_before["armour_durability_milli"])
		and int(gear_after["armour_strap_integrity_milli"]) > int(gear_before["armour_strap_integrity_milli"]),
		"Blacksmith Anvil [1] Rivet-Patch Armour mutates CampcraftHearthSim armour & emits `clang_metal`",
		"armour=%d->%d" % [int(gear_before["armour_durability_milli"]), int(gear_after["armour_durability_milli"])]
	)
	_gate(
		"W7H-15",
		bool(anv_b2.get("ok", false)) and String(anv_b2.get("cue_id", "")) == "clang_metal"
		and bool(gear_after["bowstring_waxed"])
		and stations.campcraft_sim.compute_bow_rain_tension_loss_milli(0, "rain") == 0,
		"Blacksmith Anvil [2] Beeswax Bowstring seals string (0% rain loss) & emits verified `clang_metal`",
		"waxed=%s" % str(gear_after["bowstring_waxed"])
	)

	# Station 3: Canopied Market Stall & Grain Slate (buy/sell/cycle + ui_coin_clink!)
	stations.open_station("hamlet_market_stall", 0)
	await _render_frames(1)
	var mkt_before := stations.get_slot_state(0)
	var silver_0 := int(mkt_before["silver_coins"])
	var grain_0 := int((mkt_before["pack_staples"] as Dictionary)["grain"])
	var mkt_b0 := stations.press_action_button(0)  # buy_staple (grain)
	var mkt_mid := stations.get_slot_state(0)
	var mkt_b1 := stations.press_action_button(1)  # sell_staple (grain)
	var mkt_b2 := stations.press_action_button(2)  # cycle_staple (grain -> timber)
	var mkt_buy_timber := stations.perform_station_action(0, "hamlet_market_stall", "buy_staple", {"staple": "timber"})
	var mkt_after := stations.get_slot_state(0)
	_gate(
		"W7H-16",
		bool(mkt_b0.get("ok", false)) and String(mkt_b0.get("cue_id", "")) == "ui_coin_clink"
		and int(mkt_mid["silver_coins"]) < silver_0
		and int((mkt_mid["pack_staples"] as Dictionary)["grain"]) == grain_0 + 1,
		"Market Stall [0] Buy Staple deducts silver, adds grain & emits verified `ui_coin_clink`",
		"silver=%d->%d grain=%d->%d" % [silver_0, int(mkt_mid["silver_coins"]), grain_0, int((mkt_mid["pack_staples"] as Dictionary)["grain"])]
	)
	_gate(
		"W7H-17",
		bool(mkt_b1.get("ok", false)) and String(mkt_b1.get("cue_id", "")) == "ui_coin_clink"
		and bool(mkt_b2.get("ok", false)) and String(mkt_b2.get("cue_id", "")) == "page_turn"
		and bool(mkt_buy_timber.get("ok", false))
		and int(mkt_after["trades_bought"]) == 2 and int(mkt_after["trades_sold"]) == 1
		and int((mkt_after["pack_staples"] as Dictionary)["timber"]) == 3,
		"Market Stall [1..2] Sell Staple, Cycle Grain Slate & Buy Timber mutate supply/demand cleanly",
		"silver=%d bought=%d sold=%d" % [int(mkt_after["silver_coins"]), int(mkt_after["trades_bought"]), int(mkt_after["trades_sold"])]
	)

	# Station 4: Courtyard Brazier Hearth & Hitching Post (live stew + steed care + fire_hearth / water_lap!)
	stations.open_station("hamlet_wayfarer_hearth", 0)
	await _render_frames(1)
	var mount_before := stations.horsemanship_sim.get_mount_state(0)
	var hr_b0 := stations.press_action_button(0)  # brew_stew
	var hr_b1 := stations.press_action_button(1)  # groom_steed
	var hr_b2 := stations.press_action_button(2)  # water_steed
	var st_after_hr := stations.get_slot_state(0)
	var camp_buffs: Dictionary = (st_after_hr["campcraft"] as Dictionary)["buffs"] as Dictionary
	var mount_after := stations.horsemanship_sim.get_mount_state(0)
	_gate(
		"W7H-18",
		bool(hr_b0.get("ok", false)) and String(hr_b0.get("cue_id", "")) == "fire_hearth"
		and int(st_after_hr["stews_brewed"]) == 1
		and int(camp_buffs["warmth_milli_c"]) > 0 and int(camp_buffs["stamina_buff_milli"]) > 0,
		"Wayfarer Hearth [0] Simmer Trail Stew cooks/eats via CampcraftHearthSim & emits `fire_hearth`",
		"warmth=%d stam=%d" % [int(camp_buffs["warmth_milli_c"]), int(camp_buffs["stamina_buff_milli"])]
	)
	_gate(
		"W7H-19",
		bool(hr_b1.get("ok", false)) and String(hr_b1.get("cue_id", "")) == "innkeeper_polish"
		and int(mount_after["bond_milli"]) > int(mount_before["bond_milli"])
		and int(mount_after["coat_sheen_milli"]) > int(mount_before["coat_sheen_milli"]),
		"Wayfarer Hearth [1] Groom Steed raises HorsemanshipStablesSim bond & coat sheen",
		"bond=%d->%d sheen=%d->%d" % [
			int(mount_before["bond_milli"]), int(mount_after["bond_milli"]),
			int(mount_before["coat_sheen_milli"]), int(mount_after["coat_sheen_milli"]),
		]
	)
	_gate(
		"W7H-20",
		bool(hr_b2.get("ok", false)) and String(hr_b2.get("cue_id", "")) == "water_lap"
		and int(mount_after["lather_milli"]) < int(mount_before["lather_milli"])
		and int(mount_after["stamina_milli"]) > int(mount_before["stamina_milli"]),
		"Wayfarer Hearth [2] Water Steed cools lather, restores stamina & emits verified `water_lap`",
		"lather=%d->%d stam=%d->%d" % [
			int(mount_before["lather_milli"]), int(mount_after["lather_milli"]),
			int(mount_before["stamina_milli"]), int(mount_after["stamina_milli"]),
		]
	)

	var hud_after := hamlet_node.get_hud_stats_text()
	var audio_receipts: Array = st_after_hr["audio_receipts"] as Array
	var all_audio_verified := not audio_receipts.is_empty()
	for ar_v: Variant in audio_receipts:
		if not bool((ar_v as Dictionary).get("verified_in_catalog", false)):
			all_audio_verified = false
	_gate(
		"W7H-21",
		hud_after != hud_before and hud_after.find("Contracts: 1") >= 0 and hud_after.find("Stations: 4") >= 0,
		"Live HamletDemo HUD readout updates dynamically with station actions",
		hud_after
	)
	_gate(
		"W7H-22",
		all_audio_verified and AudioServer.is_bus_mute(0),
		"All emitted station audio receipts verified in 146-SFX catalog & headless mute preserved",
		"receipts=%d muted=%s" % [audio_receipts.size(), str(AudioServer.is_bus_mute(0))]
	)

	# --------------------------------------------------------------------------
	# Section 3: Strict 2-Player PlayerSlots Isolation
	# --------------------------------------------------------------------------
	print("\n== 3. Strict 2-Player PlayerSlots Isolation (Slot 0 <-> Slot 1)")
	var pslots := PlayerSlots.new()
	pslots.join(1001, 0, 0)
	pslots.join(2002, 0, 1)
	var synced := stations.sync_player_slots(pslots)
	var s1_before_hash := RealmRng.hash_variant(stations.get_slot_state(1))
	var s0_before_s1_hash := RealmRng.hash_variant(stations.get_slot_state(0))

	# Slot 0 performs extra mutations across stations -> Slot 1 MUST NOT change!
	stations.perform_station_action(0, "hamlet_notice_board", "accept_contract")
	stations.perform_station_action(0, "hamlet_market_stall", "buy_staple", {"staple": "iron"})
	stations.perform_station_action(0, "hamlet_blacksmith_anvil", "hone_sword")
	var s1_after_s0_hash := RealmRng.hash_variant(stations.get_slot_state(1))
	var s0_mid_hash := RealmRng.hash_variant(stations.get_slot_state(0))

	# Slot 1 performs independent mutations -> Slot 0 MUST NOT change!
	stations.perform_station_action(1, "hamlet_market_stall", "buy_staple", {"staple": "wool"})
	stations.perform_station_action(1, "hamlet_wayfarer_hearth", "groom_steed")
	var s0_after_s1_hash := RealmRng.hash_variant(stations.get_slot_state(0))
	var s1_after_s1_hash := RealmRng.hash_variant(stations.get_slot_state(1))

	_gate(
		"W7H-23",
		synced.size() == 2 and synced[0] == 0 and synced[1] == 1
		and s1_before_hash.length() == 64
		and s1_after_s0_hash == s1_before_hash
		and s0_mid_hash != s0_before_s1_hash,
		"2P PlayerSlots isolation: Slot 0 actions never bleed into Slot 1",
		"slots=%s s1=%s" % [str(synced), s1_after_s0_hash.substr(0, 12)]
	)
	_gate(
		"W7H-24",
		s0_after_s1_hash.length() == 64
		and s0_after_s1_hash == s0_mid_hash
		and s1_after_s1_hash != s1_after_s0_hash,
		"2P PlayerSlots isolation: Slot 1 actions mutate Slot 1 without bleeding into Slot 0",
		"s0=%s s1=%s" % [s0_after_s1_hash.substr(0, 12), s1_after_s1_hash.substr(0, 12)]
	)

	# --------------------------------------------------------------------------
	# Section 4: PauseMenu Mutual Exclusion & Canonical `menu_back` Closing
	# --------------------------------------------------------------------------
	print("\n== 4. PauseMenu Mutual Exclusion & Canonical `menu_back` Closing")
	stations.open_station("hamlet_blacksmith_anvil", 0)
	await _render_frames(1)
	var open_ctrl_disabled := not hamlet_node.player_ctrl.input_enabled
	stations._unhandled_input(_make_action_event(&"menu_back"))
	await _render_frames(1)
	var closed_by_menu_back := (not stations.is_modal_open()) and (not hamlet_node.pause_menu.visible) and hamlet_node.player_ctrl.input_enabled
	_gate(
		"W7H-25",
		open_ctrl_disabled and closed_by_menu_back,
		"Canonical `menu_back` closes open station modal cleanly without triggering PauseMenu & restores player input"
	)

	stations.open_station("hamlet_market_stall", 0)
	await _render_frames(1)
	hamlet_node.pause_menu.open()
	await _render_frames(1)
	var closed_by_pause := (not stations.is_modal_open()) and hamlet_node.pause_menu.visible and (not stations.get_prompt_panel().visible)
	var refused_while_paused := stations.open_station("hamlet_notice_board", 0)
	hamlet_node.pause_menu.close(false)
	await _render_frames(1)
	var reopen_after_pause := stations.open_station("hamlet_notice_board", 0)
	stations.close_modal(false)
	_gate(
		"W7H-26",
		closed_by_pause and not bool(refused_while_paused.get("ok", true))
		and String(refused_while_paused.get("error", "")) == "pause_menu_open"
		and bool(reopen_after_pause.get("ok", false)),
		"Bidirectional PauseMenu mutual exclusion closes modal, suppresses prompts & blocks open while paused"
	)

	# --------------------------------------------------------------------------
	# Section 5: Lossless `$i64` Export / Import Round-Trip & Identical Digest
	# --------------------------------------------------------------------------
	print("\n== 5. Lossless `$i64` Persistence Round-Trip & Canonical SHA-256 Digest")
	var exported := stations.export_state_dict()
	var json_text := JSON.stringify(exported)
	var parsed: Variant = JSON.parse_string(json_text)
	var digest_before := stations.state_digest()
	var orig_s0 := stations.get_slot_state(0)
	var orig_sess_i64 := int(orig_s0["session_id_i64"])
	var orig_contract_i64 := int(((orig_s0["contracts_accepted"] as Array)[0] as Dictionary)["contract_id"])

	var restored := StationsT.new()
	var imp_res := restored.import_state_dict_checked(parsed as Dictionary) if (parsed is Dictionary) else {"ok": false}
	var digest_after := restored.state_digest()
	var rest_s0 := restored.get_slot_state(0)
	var rest_sess_i64 := int(rest_s0.get("session_id_i64", 0))
	var rest_contract_i64 := int((((rest_s0.get("contracts_accepted", [{}]) as Array)[0]) as Dictionary).get("contract_id", 0))
	var bad_imp := restored.import_state_dict_checked({"format": "corrupt/0"})
	restored.teardown()
	restored.free()

	_gate(
		"W7H-27",
		json_text.find('"$i64"') != -1
		and bool(imp_res.get("ok", false))
		and digest_after == digest_before
		and orig_sess_i64 > (1 << 53) and rest_sess_i64 == orig_sess_i64
		and orig_contract_i64 > (1 << 53) and rest_contract_i64 == orig_contract_i64
		and not bool(bad_imp.get("ok", true)),
		"Lossless `$i64` export/JSON/import round-trip preserves 64-bit IDs, identical digest & rejects corrupt format",
		"digest=%s" % digest_before.substr(0, 16)
	)

	_digest["stations_state_digest"] = digest_before
	_digest["slot0_actions"] = int(orig_s0["actions_taken"])
	_digest["slot1_actions"] = int(stations.get_slot_state(1)["actions_taken"])

	# --------------------------------------------------------------------------
	# Section 6: Zero-Orphan Teardown via RealmLauncher.return_to_menu() & Hygiene
	# --------------------------------------------------------------------------
	print("\n== 6. Zero-Orphan Teardown & Static Hygiene Audit")
	var ret_res := launcher.return_to_menu()
	await _render_frames(5)
	await _physics_frames(2)
	var orphans_after_return := _orphan_count() - base_orphans
	_gate(
		"W7H-28",
		bool(ret_res.get("ok", false)) and launcher.active_world == null and orphans_after_return == 0,
		"RealmLauncher.return_to_menu() tears down Belorgard Hamlet & stations with 0 leaked orphan nodes",
		"orphan_delta=%d" % orphans_after_return
	)

	launcher.queue_free()
	await _render_frames(5)
	await _physics_frames(2)
	_cleanup_temp_dirs()
	await _render_frames(2)

	var final_orphans := _orphan_count() - base_orphans
	_gate(
		"W7H-29",
		final_orphans == 0,
		"Full RealmLauncher teardown leaves 0 orphan nodes",
		"orphan_delta=%d" % final_orphans
	)

	# Static hygiene scan over our owned production scripts
	var re_raw_key := RegEx.new()
	re_raw_key.compile(r"\b(KEY_[A-Z0-9_]+|MOUSE_BUTTON_[A-Z0-9_]+)\b")
	var re_rng := RegEx.new()
	re_rng.compile(r"\b(randf|randi|randf_range|randi_range|randomize|RandomNumberGenerator)\b")
	var re_ser := RegEx.new()
	re_ser.compile(r"\b(var_to_bytes|bytes_to_var|store_var|get_var)\s*\(")
	var re_sing := RegEx.new()
	re_sing.compile(r"static var (the_)?player\b|static var (local_)?(player|controller)s?\b|/root/[Pp]layer|add_to_group\(&?\"player\"\)")
	var hygiene_hits := 0
	for res_p: String in ["res://scenes/hamlet/hamlet_activity_stations.gd", "res://scenes/hamlet/hamlet_demo.gd"]:
		var abs_p := ProjectSettings.globalize_path(res_p)
		var stripped := _strip_comments_and_strings(FileAccess.get_file_as_string(abs_p))
		for ln: String in stripped.split("\n"):
			if re_raw_key.search(ln) != null or re_rng.search(ln) != null or re_ser.search(ln) != null or re_sing.search(ln) != null:
				hygiene_hits += 1
	_gate(
		"W7H-30",
		hygiene_hits == 0,
		"Static hygiene: 0 raw KEY_*/MOUSE_BUTTON_*, 0 raw RNG, 0 player singletons, 0 var_to_bytes",
		"hits=%d" % hygiene_hits
	)

	_digest["passed"] = _passed
	_digest["failed"] = _failed
	_digest["final_orphans"] = final_orphans
	_digest["hygiene_hits"] = hygiene_hits
	var final_digest := RealmRng.hash_variant(_digest)

	print("==========================================================================")
	print("WAVE7_HAMLET_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _passed + _failed])
	print("WAVE7_HAMLET_DIGEST=%s" % final_digest)
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)
