extends SceneTree
## RealmGDX Windows Release Packaging & Full Boot-to-Playable Smoke Suite (24 Gates).
##
## Verifies the complete shipping runtime surface inside a single deterministic headless Godot session:
##   RS01..RS05: Project/export preset integrity, DataRoot JSON resolution, live C++ Chronicle
##               world creation + stepping, live C++ realm_voxel volume round-trip, and UiSkin
##               Theme builds across neutral, dark, and all 11 cultural skins (13/13 WCAG AA).
##   RS06..RS09: ClientPrefsStore (every pref of the data) + InputBinder (every action of the data), SaveGame Format-3 .rlmsav
##               round-trip (lossless $i64), Format-3 tamper rejection negative control, and all 7
##               playable PackedScene resources.
##   RS10..RS21: RealmLauncher boot check + route/CLI resolution + MainMenu (3 themes, Co-op,
##               Codex, Credits, 4 direct-entry buttons) + live launch & 0-orphan return_to_menu()
##               across LivingValley, Hamlet (Belorgard), SunkenFlagon Inn, SunkenVaultDungeon,
##               plus clean Slice scene parse/instantiation/teardown.
##   RS22..RS24: RealmLauncher .rlmsav save-load routing, full teardown with 0 leaked orphan nodes,
##               and bit-identical SHA-256 RELEASE_SMOKE_DIGEST across consecutive runs.
##
## Run TWICE headless and assert identical RELEASE_SMOKE_DIGEST:
##   Godot_v4.8-beta5_win64_console.exe --headless --path game -s res://tests/release_smoke/test_release_readiness.gd

const SCENE_LAUNCHER := "res://scenes/launcher.tscn"
const SCENE_MENU := "res://scenes/menu/main_menu.tscn"
const SCENE_VALLEY := "res://scenes/valley/living_valley.tscn"
const SCENE_HAMLET := "res://scenes/hamlet/hamlet_demo.tscn"
const SCENE_INN := "res://scenes/inn/inn_evening.tscn"
const SCENE_DUNGEON := "res://scenes/dungeon/dungeon.tscn"
const SCENE_SLICE := "res://scenes/slice/slice.tscn"

const CHRONICLE_SEED := 77
const MASTER_SEED := 0x52454C45415345
const HIGH_I64_SENTINEL := 0x5245414C4D363401

var _passed := 0
var _failed := 0
var _gates: Array[Dictionary] = []
var _digest_payload: Dictionary = {}
var _temp_dirs: Array[String] = []
var _base_orphans := 0
var _base_amb_fx := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	call_deferred(&"_run")


func _gate(gate_id: String, cond: bool, title: String, detail: String = "") -> bool:
	if cond:
		_passed += 1
		print("  [PASS] [%s] %s%s" % [gate_id, title, ("" if detail == "" else " -- " + detail)])
	else:
		_failed += 1
		printerr("  [FAIL] [%s] %s%s" % [gate_id, title, ("" if detail == "" else " -- " + detail)])
	_gates.append({
		"id": gate_id,
		"ok": cond,
		"title": title,
	})
	return cond


func _settle_render(n: int = 3) -> void:
	for _i in n:
		await process_frame


func _settle_physics(n: int = 3) -> void:
	for _i in n:
		await physics_frame


func _orphan_count() -> int:
	return int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))


func _ambience_bus_fx_count() -> int:
	var idx := AudioServer.get_bus_index(SoundBank.BUS_AMBIENCE)
	if idx < 0:
		return 0
	return AudioServer.get_bus_effect_count(idx)


func _make_temp_dir(tag: String) -> String:
	var base := ProjectSettings.globalize_path("user://release_smoke_tmp")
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


func _find_button_named(node: Node, target_name: String) -> Button:
	if node == null:
		return null
	if node is Button and node.name == target_name:
		return node as Button
	for ch: Node in node.get_children():
		var found := _find_button_named(ch, target_name)
		if found != null:
			return found
	return null


func _is_subtree_upright(node: Node) -> bool:
	if node == null:
		return true
	if node is Control and not is_zero_approx((node as Control).rotation):
		return false
	for ch: Node in node.get_children():
		if not _is_subtree_upright(ch):
			return false
	return true


func _write_format3_save(save_path: String, scene_name: String, theme_id: String, serial: int) -> Dictionary:
	var knob_bytes := PackedByteArray([2, 0, 0, 0, 1, 0, 0, 0])
	var pslt_bytes := SaveGame.pslt_payload([0])
	var trvl_sec := SaveGame.slot_section(SaveGame.SHARED_SECTION, {
		"scene": scene_name,
		"valley_state": {
			"theme_id": theme_id,
			"sentinel_i64": HIGH_I64_SENTINEL,
			"release_smoke_serial": serial,
		},
	})
	var trvl_chunk := SaveGame.make_sectioned_chunk("TRVL", [trvl_sec])
	var header := {
		"world_seed": MASTER_SEED,
		"tick": 518400 * serial,
		"theme_id": theme_id,
		"registry_hash": 0,
		"game_build": "release-smoke-v1",
		"schema_version": 2,
		"knob_table": "default",
		"journal_cursor": 0,
		"player_slot_count": 1,
		"save_serial": serial,
		"save_kind": SaveGame.SAVE_KIND_MANUAL,
		"label": "Release Smoke Save",
		"world_id": "world-release-smoke",
	}
	var built := SaveGame.build_envelope(header, [
		SaveGame.make_chunk("KNOB", knob_bytes),
		SaveGame.make_chunk("PSLT", pslt_bytes),
		trvl_chunk,
	])
	if not bool(built.get("ok", false)):
		return built
	var wres := SaveGame.atomic_write(save_path, built["bytes"], false)
	if not bool(wres.get("ok", false)):
		return wres
	return {"ok": true, "bytes": built["bytes"], "path": save_path}


func _run() -> void:
	print("==========================================================================")
	print("REALMGDX -- WINDOWS RELEASE PACKAGING & BOOT-TO-VALLEY SMOKE SUITE")
	print("==========================================================================")

	await _settle_render(2)
	_base_orphans = _orphan_count()
	_base_amb_fx = _ambience_bus_fx_count()

	_run_section_1_packaging_and_natives()
	_run_section_2_core_save_and_scene_resources()
	await _run_section_3_live_launcher_and_worlds()
	await _run_section_4_teardown_and_digest()

	print("==========================================================================")
	print("RELEASE_SMOKE_SUMMARY: passed=%d failed=%d total=%d" % [_passed, _failed, _gates.size()])
	print("==========================================================================")
	quit(0 if _failed == 0 else 1)


# ==============================================================================
# SECTION 1: Project/Export Config, DataRoot, Native DLLs & UiSkin (RS01..RS05)
# ==============================================================================

func _run_section_1_packaging_and_natives() -> void:
	print("\n=== SECTION 1: Export Config, DataRoot, Native C++ GDExtensions & UiSkin (RS01..RS05) ===")

	# RS01: project.godot main_scene & export_presets.cfg Windows Desktop x86_64 check
	var main_scene := String(ProjectSettings.get_setting("application/run/main_scene", ""))
	var presets_abs := ProjectSettings.globalize_path("res://export_presets.cfg")
	var presets_exists := FileAccess.file_exists(presets_abs)
	var presets_txt := FileAccess.get_file_as_string(presets_abs) if presets_exists else ""
	var presets_ok := (
		presets_exists
		and presets_txt.find('name="Windows Desktop"') != -1
		and presets_txt.find('platform="Windows Desktop"') != -1
		and presets_txt.find('binary_format/architecture="x86_64"') != -1
		and presets_txt.find("*/tests/*") != -1
		and presets_txt.find("*/tools/*") != -1
	)
	var page := load("res://scenes/first_page.gd") as GDScript      # the program's first scene is a page that puts the launcher in
	_gate("RS01", main_scene == "res://scenes/first_page.tscn" and String(page.get_script_constant_map().get("LAUNCHER", "")) == SCENE_LAUNCHER and presets_ok,
		"project.godot main_scene & Windows Desktop x86_64 export_presets.cfg configured",
		"main=%s presets_ok=%s" % [main_scene, str(presets_ok)])
	_digest_payload["rs01"] = {"main_scene": main_scene, "presets_ok": presets_ok}

	# RS02: DataRoot resolves required config, input, surfacing, and neutral UI skin JSONs
	var data_err := DataRoot.missing_error()
	var schema_v: Variant = DataRoot.load_json("config/schema.json")
	var prefs_v: Variant = DataRoot.load_json("config/client_prefs.json")
	var actions_v: Variant = DataRoot.load_json("input/actions.json")
	var channels_v: Variant = DataRoot.load_json("surfacing/channels.json")
	var neutral_v: Variant = DataRoot.load_json("themes/fantasy/ui/neutral.json")
	var action_count: int = ((actions_v as Dictionary).get("actions", []) as Array).size() if actions_v is Dictionary else 0
	var pref_count: int = ((prefs_v as Dictionary).get("prefs", []) as Array).size() if prefs_v is Dictionary else 0
	var rs02_ok := (
		data_err == ""
		and schema_v is Dictionary and not (schema_v as Dictionary).is_empty()
		and prefs_v is Dictionary and pref_count > 0
		and actions_v is Dictionary and action_count > 0
		and channels_v is Dictionary and not (channels_v as Dictionary).is_empty()
		and neutral_v is Dictionary and not (neutral_v as Dictionary).is_empty()
	)
	_gate("RS02", rs02_ok,
		"DataRoot resolves schema.json, client_prefs.json, actions.json, channels.json & neutral.json",
		"prefs=%d actions=%d" % [pref_count, action_count])
	_digest_payload["rs02"] = {"data_ok": data_err == "", "prefs": pref_count, "actions": action_count}

	# RS03: Native C++ Chronicle GDExtension loads, builds a world & steps cleanly
	var chron_cls_ok := ClassDB.class_exists(&"Chronicle") and ClassDB.class_exists(&"ChronicleView")
	var gs := GameSession.new(MASTER_SEED, "release_smoke_chronicle", true)
	gs.set_threads(2)
	var cw := gs.create_world(CHRONICLE_SEED, "old_empire", {"world.size": "small"})
	var t_before := -1
	var t_after := -1
	var setl_count := 0
	if bool(cw.get("ok", false)) and gs.is_chronicle_ready():
		t_before = int(gs.chronicle.call(&"get_tick"))
		gs.chronicle.call(&"run_years", 1)
		t_after = int(gs.chronicle.call(&"get_tick"))
		var setls: Array = gs.chronicle.call(&"get_settlements")
		setl_count = setls.size()
	var rs03_ok := chron_cls_ok and bool(cw.get("ok", false)) and t_after > t_before and setl_count > 0
	_gate("RS03", rs03_ok,
		"Native C++ Chronicle GDExtension loads, creates world & steps cleanly",
		"tick=%d->%d settlements=%d" % [t_before, t_after, setl_count])
	_digest_payload["rs03"] = {
		"chron_ok": rs03_ok,
		"tick_before": t_before,
		"tick_after": t_after,
		"settlements": setl_count,
	}
	gs = null

	# RS04: Native C++ realm_voxel GDExtension loads & performs VoxelVolume round-trip
	var vox_classes := [&"VoxelVolume", &"VoxelWorld", &"VoxelNav", &"MatterSim"]
	var vox_present := 0
	for cn: StringName in vox_classes:
		if ClassDB.class_exists(cn):
			vox_present += 1
	var vol_ok := false
	var roundtrip_val := -1
	if ClassDB.class_exists(&"VoxelVolume"):
		var vol: Object = ClassDB.instantiate(&"VoxelVolume")
		if vol != null:
			vol.call(&"create", Vector3i(16, 16, 16))
			vol.call(&"set_voxel", 4, 5, 6, 42)
			roundtrip_val = int(vol.call(&"get_voxel", 4, 5, 6))
			vol_ok = roundtrip_val == 42
			if not (vol is RefCounted):
				vol.free()
	var rs04_ok := vox_present == vox_classes.size() and vol_ok
	_gate("RS04", rs04_ok,
		"Native C++ realm_voxel GDExtension loads & VoxelVolume set/get round-trip passes",
		"classes=%d/%d voxel=%d" % [vox_present, vox_classes.size(), roundtrip_val])
	_digest_payload["rs04"] = {"classes": vox_present, "voxel": roundtrip_val}

	# RS05: UiSkin builds valid Themes across neutral, dark, and all 11 cultural skins (13/13)
	var skin_ids: PackedStringArray = UiSkin.known_skin_ids()
	var built_ok := 0
	var wcag_ok := 0
	for sid: String in skin_ids:
		var spec := UiSkin.get_skin_spec(sid)
		var vrep := UiSkin.validate_skin_spec(spec, 900, 1.0)
		var th: Theme = UiSkin.build_theme(sid, 1.0, 900)
		if th != null and th is Theme and th.has_stylebox(&"panel", &"PanelContainer"):
			built_ok += 1
		if bool(vrep.get("ok", false)):
			wcag_ok += 1
	var rs05_ok := skin_ids.size() == 13 and built_ok == 13 and wcag_ok == 13
	_gate("RS05", rs05_ok,
		"UiSkin builds valid Themes across neutral, dark & all 11 cultural skins (WCAG AA)",
		"built=%d/%d wcag=%d/%d" % [built_ok, skin_ids.size(), wcag_ok, skin_ids.size()])
	_digest_payload["rs05"] = {"skins": skin_ids.size(), "built": built_ok, "wcag": wcag_ok}


# ==============================================================================
# SECTION 2: Core Prefs/Input, SaveGame Format-3 & Scene Resources (RS06..RS09)
# ==============================================================================

func _run_section_2_core_save_and_scene_resources() -> void:
	print("\n=== SECTION 2: ClientPrefs/InputBinder, SaveGame Format-3 & Scene Resources (RS06..RS09) ===")

	# RS06: ClientPrefsStore + InputBinder for slot=0
	var tmp_prefs := _make_temp_dir("core_prefs")
	var ps := ClientPrefsStore.new(true, "", tmp_prefs)
	ps.load_slot(0)
	ps.load_host()
	var ib := InputBinder.new(true, "", tmp_prefs)
	ib.load_slot(0)
	ib.sync_from_client_prefs(0, ps)
	ib.apply_slot_to_input_map(0)
	var mapped := 0
	for rec: Dictionary in ib.actions_ordered:
		if InputMap.has_action(StringName(String(rec["id"]))):
			mapped += 1
	# the counts are the data's own (data/config/client_prefs.json), not a number held here: a new setting moves them
	var want := RealmLauncher.prefs_in_data()
	var rs06_ok: bool = want["all"] > 0 and ps.pref_count() == want["all"] and ps.per_player_count() == want["per_player"] and ps.host_count() == want["host"] \
		and ib.action_count() == RealmLauncher.actions_in_data() and mapped == ib.action_count()
	_gate("RS06", rs06_ok,
		"ClientPrefsStore (every pref of client_prefs.json) & InputBinder (every action of actions.json) initialize for slot=0",
		"prefs=%d actions=%d/%d" % [ps.pref_count(), mapped, ib.action_count()])
	_digest_payload["rs06"] = {"prefs": ps.pref_count(), "mapped": mapped}

	# RS07: SaveGame Format-3 .rlmsav write -> validate_file round-trip with lossless $i64
	var tmp_saves := _make_temp_dir("save_roundtrip")
	var sav_path := tmp_saves.path_join("smoke_slot1.rlmsav")
	var wres := _write_format3_save(sav_path, "valley", "fantasy", 1)
	var vres := SaveGame.validate_file(sav_path) if bool(wres.get("ok", false)) else {"ok": false}
	var env: Dictionary = vres.get("envelope", {}) as Dictionary
	var hdr: Dictionary = env.get("header", {}) as Dictionary
	var chunks: Dictionary = env.get("chunks_by_tag", {}) as Dictionary
	var decoded_i64 := 0
	if chunks.has("TRVL"):
		var secs: Dictionary = (chunks["TRVL"] as Dictionary).get("decoded_sections", {}) as Dictionary
		var sh_key := str(SaveGame.SHARED_SECTION)
		if secs.has(sh_key) and secs[sh_key] is Dictionary:
			var vs: Dictionary = (secs[sh_key] as Dictionary).get("valley_state", {}) as Dictionary
			decoded_i64 = int(vs.get("sentinel_i64", 0))
	var rs07_ok := (
		bool(wres.get("ok", false))
		and bool(vres.get("ok", false))
		and int(env.get("format_version", 0)) == SaveGame.FORMAT_VERSION
		and int(hdr.get("world_seed", 0)) == MASTER_SEED
		and String(hdr.get("theme_id", "")) == "fantasy"
		and chunks.has("KNOB") and chunks.has("PSLT") and chunks.has("TRVL")
		and decoded_i64 == HIGH_I64_SENTINEL
	)
	_gate("RS07", rs07_ok,
		"SaveGame Format-3 .rlmsav round-trip preserves TLV header, chunks & lossless $i64",
		"fmt=v%d i64_match=%s" % [int(env.get("format_version", 0)), str(decoded_i64 == HIGH_I64_SENTINEL)])
	_digest_payload["rs07"] = {
		"ok": rs07_ok,
		"fmt": int(env.get("format_version", 0)),
		"i64_match": decoded_i64 == HIGH_I64_SENTINEL,
	}

	# RS08: SaveGame Format-3 tamper negative control (1-bit flip rejected cleanly)
	var tamper_path := tmp_saves.path_join("smoke_tampered.rlmsav")
	var raw_bytes: PackedByteArray = (wres.get("bytes", PackedByteArray()) as PackedByteArray).duplicate()
	var tamper_rejected := false
	var tamper_code := ""
	if raw_bytes.size() > 64:
		raw_bytes[raw_bytes.size() - 48] = raw_bytes[raw_bytes.size() - 48] ^ 0x01
		var wf := FileAccess.open(tamper_path, FileAccess.WRITE)
		if wf != null:
			wf.store_buffer(raw_bytes)
			wf.close()
			var tv := SaveGame.validate_file(tamper_path)
			tamper_rejected = not bool(tv.get("ok", true))
			tamper_code = String(tv.get("code", ""))
	_gate("RS08", tamper_rejected,
		"SaveGame Format-3 CRC32 tamper negative control rejects 1-bit corruption",
		"code=%s" % tamper_code)
	_digest_payload["rs08"] = {"tamper_rejected": tamper_rejected, "code": tamper_code}

	# RS09: All 7 playable scenes exist & load as PackedScenes
	var scene_list := [
		SCENE_LAUNCHER, SCENE_MENU, SCENE_VALLEY, SCENE_HAMLET,
		SCENE_INN, SCENE_DUNGEON, SCENE_SLICE,
	]
	var loaded_scenes := 0
	for sp: String in scene_list:
		if ResourceLoader.exists(sp):
			var ps_res := ResourceLoader.load(sp)
			if ps_res is PackedScene:
				loaded_scenes += 1
	_gate("RS09", loaded_scenes == scene_list.size(),
		"All 7 playable scenes load cleanly as PackedScene resources",
		"loaded=%d/%d" % [loaded_scenes, scene_list.size()])
	_digest_payload["rs09"] = {"scenes_loaded": loaded_scenes}


# ==============================================================================
# SECTION 3: Live Boot-to-Playable Transitions & Teardown (RS10..RS21)
# ==============================================================================

func _run_section_3_live_launcher_and_worlds() -> void:
	print("\n=== SECTION 3: Live Launcher, MainMenu & All Playable Worlds (RS10..RS21) ===")

	var tmp_saves := _make_temp_dir("launcher_saves")
	var tmp_prefs := _make_temp_dir("launcher_prefs")

	var packed_launcher := ResourceLoader.load(SCENE_LAUNCHER) as PackedScene
	var launcher: RealmLauncher = packed_launcher.instantiate() as RealmLauncher if packed_launcher != null else null
	if launcher == null:
		for i in range(10, 23):
			_gate("RS%02d" % i, false, "Aborted: launcher.tscn failed to instantiate")
		return

	launcher.parse_cli_on_ready = false
	launcher.auto_quit_on_exit = false
	launcher.enable_menu_backdrop = false
	launcher.saves_root = tmp_saves
	launcher.prefs_dir = tmp_prefs
	launcher.slot = 0
	root.add_child(launcher)
	await _settle_render(3)

	# RS10: RealmLauncher instantiates & run_boot_check() passes with all launch targets present
	var boot_rep := launcher.run_boot_check()
	var avail: Dictionary = boot_rep.get("available_worlds", {}) as Dictionary
	var rs10_ok := (
		bool(boot_rep.get("ok", false))
		and bool(boot_rep.get("data_ok", false))
		and bool(boot_rep.get("chronicle_ok", false))
		and bool(boot_rep.get("realm_voxel_ok", false))
		and bool(boot_rep.get("input_binder_ok", false))
		and bool(boot_rep.get("client_prefs_ok", false))
		and bool(boot_rep.get("main_menu_ok", false))
		and bool(avail.get("valley", false))
		and bool(avail.get("hamlet", false))
		and bool(avail.get("inn", false))
		and bool(avail.get("dungeon", false))
	)
	_gate("RS10", rs10_ok,
		"RealmLauncher boots cleanly, run_boot_check() passes & lists all 4 world launch targets",
		"worlds=%s" % str(avail))
	_digest_payload["rs10"] = {
		"ok": bool(boot_rep.get("ok", false)),
		"valley": bool(avail.get("valley", false)),
		"hamlet": bool(avail.get("hamlet", false)),
		"inn": bool(avail.get("inn", false)),
		"dungeon": bool(avail.get("dungeon", false)),
	}

	# RS11: RealmLauncher CLI parser & fallback routing verification
	var r_val := RealmLauncher.resolve_world_route("living_valley")
	var r_ham := RealmLauncher.resolve_world_route("hamlet")
	var r_inn := RealmLauncher.resolve_world_route("inn")
	var r_dun := RealmLauncher.resolve_world_route("dungeon")
	var r_fb := RealmLauncher.resolve_world_route("valley", RealmLauncher.SCENE_VALLEY, {
		"valley": false, "hamlet": true, "inn": true,
	})
	var cli := RealmLauncher.parse_cli_args(PackedStringArray(["--scene=valley", "--slot", "0", "--check-boot"]))
	var rs11_ok := (
		bool(r_val["ok"]) and String(r_val["scene"]) == "valley"
		and bool(r_ham["ok"]) and String(r_ham["scene"]) == "hamlet"
		and bool(r_inn["ok"]) and String(r_inn["scene"]) == "inn"
		and bool(r_dun["ok"]) and String(r_dun["scene"]) == "dungeon"
		and bool(r_fb["ok"]) and String(r_fb["scene"]) == "hamlet" and bool(r_fb["fallback"])
		and String(cli["scene"]) == "valley" and int(cli["slot"]) == 0 and bool(cli["check_boot"])
	)
	_gate("RS11", rs11_ok,
		"RealmLauncher route resolver (4 worlds + fallback chain) & CLI argument parser pass")
	_digest_payload["rs11"] = {"ok": rs11_ok, "fb_scene": String(r_fb["scene"])}

	# RS12: Live MainMenu mounted upright with 3 themes, Credits & 4 direct-entry launch buttons
	var menu: MainMenu = launcher.menu_node
	var menu_ok := false
	var themes_n := 0
	var credits_len := 0
	if menu != null and is_instance_valid(menu):
		var tids := menu.registered_theme_ids()
		themes_n = tids.size()
		credits_len = menu.credits_text_loaded.length()
		var qv := _find_button_named(menu, "QuickValleyButton")
		var qh := _find_button_named(menu, "QuickHamletButton")
		var qi := _find_button_named(menu, "QuickInnButton")
		var qd := _find_button_named(menu, "QuickDungeonButton")
		var cb := _find_button_named(menu, "CoopButton")
		var xb := _find_button_named(menu, "CodexButton")
		menu_ok = (
			menu.is_inside_tree()
			and _is_subtree_upright(menu)
			and tids.has("fantasy") and tids.has("prehistoric") and tids.has("steampunk")
			and qv != null and qh != null and qi != null and qd != null
			and cb != null and xb != null
			and credits_len > 20
		)
	_gate("RS12", menu_ok,
		"MainMenu mounted upright with 3 themes, Credits, Co-op, Codex & 4 direct-entry buttons",
		"themes=%d credits_chars=%d" % [themes_n, credits_len])
	_digest_payload["rs12"] = {"menu_ok": menu_ok, "themes": themes_n}

	# RS13 & RS14: LivingValley live boot + return_to_menu() 0-orphan teardown
	var v_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_VALLEY,
		"theme_id": "fantasy",
		"seed": 4242,
		"jump_in_year": 2,
		"slot": 0,
		"enable_autosave": false,
	})
	await _settle_physics(6)
	await _settle_render(4)
	var valley: LivingValley = launcher.active_world as LivingValley
	var rs13_ok := (
		bool(v_res.get("ok", false))
		and valley != null
		and valley.session != null
		and valley.world != null
		and valley.hud_orchestrator != null
		and valley.player_ctrl != null
	)
	_gate("RS13", rs13_ok,
		"LivingValley boots live via RealmLauncher with session, world, HUD orchestrator & player",
		"scene=%s" % String(v_res.get("scene", "")))
	_digest_payload["rs13"] = {"valley_ok": rs13_ok}

	var ret_v := launcher.return_to_menu()
	await _settle_render(5)
	await _settle_physics(2)
	var v_orph := _orphan_count() - _base_orphans
	var v_amb := _ambience_bus_fx_count()
	var rs14_ok := bool(ret_v.get("ok", false)) and v_orph == 0 and v_amb == _base_amb_fx and launcher.active_scene_id == RealmLauncher.SCENE_MENU
	_gate("RS14", rs14_ok,
		"LivingValley return_to_menu() tears down with 0 orphan delta & restored ambience bus",
		"orphans=%d amb_fx=%d/%d" % [v_orph, v_amb, _base_amb_fx])
	_digest_payload["rs14"] = {"orphans": v_orph, "amb_restored": v_amb == _base_amb_fx}

	# RS15 & RS16: Hamlet (Belorgard) live boot + return_to_menu() 0-orphan teardown
	var h_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_HAMLET,
		"theme_id": "fantasy",
		"slot": 0,
		"build_visual_meshes": false,
	})
	await _settle_physics(5)
	await _settle_render(3)
	var hamlet: Node = launcher.active_world
	var h_name := String(hamlet.get("settlement_name")) if hamlet != null else ""
	var h_npcs: Array = hamlet.get("npc_actors") as Array if hamlet != null else []
	var rs15_ok := bool(h_res.get("ok", false)) and hamlet != null and h_name == "Belorgard" and h_npcs.size() > 0
	_gate("RS15", rs15_ok,
		"Hamlet boots live via RealmLauncher (Belorgard settlement & active NPCs)",
		"settlement=%s npcs=%d" % [h_name, h_npcs.size()])
	_digest_payload["rs15"] = {"settlement": h_name, "npcs": h_npcs.size()}

	var ret_h := launcher.return_to_menu()
	await _settle_render(5)
	await _settle_physics(2)
	var h_orph := _orphan_count() - _base_orphans
	var rs16_ok := bool(ret_h.get("ok", false)) and h_orph == 0
	_gate("RS16", rs16_ok,
		"Hamlet return_to_menu() tears down cleanly with 0 orphan delta",
		"orphans=%d" % h_orph)
	_digest_payload["rs16"] = {"orphans": h_orph}

	# RS17 & RS18: SunkenFlagon Inn live boot + return_to_menu() 0-orphan teardown
	var i_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_INN,
		"theme_id": "fantasy",
		"slot": 0,
	})
	await _settle_physics(6)
	await _settle_render(3)
	var inn: Node = launcher.active_world
	var i_panel: DialoguePanel = inn.get("panel") as DialoguePanel if inn != null else null
	var i_orch: WorldHudOrchestrator = inn.get("world_hud") as WorldHudOrchestrator if inn != null else null
	var i_mood := i_orch.current_music_mood() if i_orch != null else &""
	var rs17_ok := bool(i_res.get("ok", false)) and inn != null and i_panel != null and i_mood == AdaptiveMusicDirector.STATE_TAVERN_HEARTH
	_gate("RS17", rs17_ok,
		"SunkenFlagon Inn boots live via RealmLauncher with DialoguePanel & tavern_hearth mood",
		"mood=%s" % String(i_mood))
	_digest_payload["rs17"] = {"inn_ok": rs17_ok, "mood": String(i_mood)}

	var ret_i := launcher.return_to_menu()
	await _settle_render(5)
	await _settle_physics(2)
	var i_orph := _orphan_count() - _base_orphans
	var rs18_ok := bool(ret_i.get("ok", false)) and i_orph == 0
	_gate("RS18", rs18_ok,
		"SunkenFlagon Inn return_to_menu() tears down cleanly with 0 orphan delta",
		"orphans=%d" % i_orph)
	_digest_payload["rs18"] = {"orphans": i_orph}

	# RS19 & RS20: SunkenVaultDungeon live boot + return_to_menu() 0-orphan teardown
	var d_res := launcher.start_world_from_config({
		"mode": "new_game",
		"scene": RealmLauncher.SCENE_DUNGEON,
		"theme_id": "fantasy",
		"slot": 0,
	})
	await _settle_physics(4)
	await _settle_render(3)
	var dung: Node = launcher.active_world
	var d_col := int(dung.get("dungeon_collision_shape_count")) if dung != null else 0
	var d_hud := (dung.find_child("DungeonLauncherHud", true, false) != null) if dung != null else false
	var rs19_ok := bool(d_res.get("ok", false)) and dung != null and d_col > 0 and d_hud
	_gate("RS19", rs19_ok,
		"SunkenVaultDungeon boots live via RealmLauncher with collision meshes & return HUD",
		"collision_shapes=%d hud=%s" % [d_col, str(d_hud)])
	_digest_payload["rs19"] = {"dungeon_ok": rs19_ok, "has_collision": d_col > 0, "hud": d_hud}

	var ret_d := launcher.return_to_menu()
	await _settle_render(5)
	await _settle_physics(2)
	var d_orph := _orphan_count() - _base_orphans
	var rs20_ok := bool(ret_d.get("ok", false)) and d_orph == 0
	_gate("RS20", rs20_ok,
		"SunkenVaultDungeon return_to_menu() tears down cleanly with 0 orphan delta",
		"orphans=%d" % d_orph)
	_digest_payload["rs20"] = {"orphans": d_orph}

	# RS21: Vertical Slice scene parses, instantiates cleanly & frees with 0 orphan delta
	var slice_packed := ResourceLoader.load(SCENE_SLICE) as PackedScene
	var slice_ok := false
	if slice_packed != null:
		var slice_inst := slice_packed.instantiate()
		if slice_inst != null:
			var has_builder := slice_inst.get("builder") != null
			var has_atmo := slice_inst.get("atmosphere") != null
			var has_weather := slice_inst.get("weather") != null
			slice_ok = has_builder and has_atmo and has_weather
			# Free member Nodes constructed before _ready() adds them to the tree
			for prop_name: String in ["atmosphere", "weather", "rain_fx", "lightning", "lights"]:
				var mv: Variant = slice_inst.get(prop_name)
				if mv is Node and is_instance_valid(mv) and not (mv as Node).is_inside_tree():
					(mv as Node).free()
			slice_inst.free()
	await _settle_render(2)
	var s_orph := _orphan_count() - _base_orphans
	var rs21_ok := slice_ok and s_orph == 0
	_gate("RS21", rs21_ok,
		"Vertical Slice (slice.tscn) parses, instantiates & cleans up with 0 orphan delta",
		"inst_ok=%s orphans=%d" % [str(slice_ok), s_orph])
	_digest_payload["rs21"] = {"slice_ok": slice_ok, "orphans": s_orph}

	# RS22: RealmLauncher Format-3 .rlmsav load_world_from_save routing & clean teardown
	var load_dir := tmp_saves.path_join("world_release_smoke")
	DirAccess.make_dir_recursive_absolute(load_dir)
	var load_sav := load_dir.path_join("manual_01.rlmsav")
	var sw := _write_format3_save(load_sav, "inn", "fantasy", 2)
	var lres := launcher.load_world_from_save(load_sav, {}, "inn") if bool(sw.get("ok", false)) else {"ok": false}
	await _settle_physics(4)
	await _settle_render(3)
	var ret_l := launcher.return_to_menu()
	await _settle_render(5)
	await _settle_physics(2)
	var l_orph := _orphan_count() - _base_orphans
	var rs22_ok := bool(lres.get("ok", false)) and String(lres.get("scene", "")) == "inn" and bool(ret_l.get("ok", false)) and l_orph == 0
	_gate("RS22", rs22_ok,
		"RealmLauncher load_world_from_save() validates Format-3 .rlmsav, routes & tears down cleanly",
		"scene=%s orphans=%d" % [String(lres.get("scene", "")), l_orph])
	_digest_payload["rs22"] = {"load_ok": bool(lres.get("ok", false)), "orphans": l_orph}

	# Full RealmLauncher teardown
	launcher.queue_free()
	await _settle_render(6)
	await _settle_physics(2)


# ==============================================================================
# SECTION 4: Final Zero-Orphan Gate & Deterministic Digest (RS23..RS24)
# ==============================================================================

func _run_section_4_teardown_and_digest() -> void:
	print("\n=== SECTION 4: Clean Teardown & Bit-Identical Determinism Digest (RS23..RS24) ===")

	_cleanup_temp_dirs()
	await _settle_render(3)

	var final_orph := _orphan_count() - _base_orphans
	var final_amb := _ambience_bus_fx_count()
	var rs23_ok := final_orph == 0 and final_amb == _base_amb_fx and AudioServer.is_bus_mute(0)
	_gate("RS23", rs23_ok,
		"Full teardown leaves 0 leaked orphan nodes & clean audio state",
		"orphan_delta=%d amb_fx=%d/%d" % [final_orph, final_amb, _base_amb_fx])
	_digest_payload["rs23"] = {"orphan_delta": final_orph, "amb_restored": final_amb == _base_amb_fx}

	var digest_hex := RealmRng.hash_variant(_digest_payload)
	var rs24_ok := digest_hex.length() == 64 and _failed == 0
	_gate("RS24", rs24_ok,
		"Canonical SHA-256 RELEASE_SMOKE_DIGEST computed cleanly",
		"sha256=%s" % digest_hex)
	print("RELEASE_SMOKE_DIGEST=%s" % digest_hex)
