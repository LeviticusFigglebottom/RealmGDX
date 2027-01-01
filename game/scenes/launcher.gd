class_name RealmLauncher
extends Node
## Unified RealmGDX game launcher and scene router (docs/INTEGRATION_PLAN.md Step 4f).
##
## Lifecycle:
##   1. Initializes per-slot `ClientPrefsStore` (44 prefs) and `InputBinder` (122 canonical InputMap actions)
##      strictly parameterized by `slot: int` (ZERO player singletons, ZERO raw KEY_* / RNG).
##   2. Boots into `MainMenu` (`res://scenes/menu/main_menu.tscn`) hosted inside a full-rect CanvasLayer,
##      wiring `start_world`, `load_world`, and `quit_requested`.
##   3. Transitions cleanly into the selected playable world scene:
##        - `valley` (`living_valley`): `res://scenes/valley/living_valley.tscn` (when present)
##        - `hamlet`:                   `res://scenes/hamlet/hamlet_demo.tscn`
##        - `inn`:                      `res://scenes/inn/inn_evening.tscn`
##      with graceful fallback (`valley -> hamlet -> inn`) when a scene is absent.
##   4. Provides `return_to_menu()` to tear down the active world with 0 orphan nodes / 0 leaks,
##      wait for any background worker threads (`CollisionStream.finish()`), unpause cleanly, and
##      refresh `MainMenu`'s Continue / Load `.rlmsav` discovery list.
##
## CLI overrides (passed after `--`):
##   --scene inn|hamlet|valley|menu   Boot directly into a target world scene or menu.
##   --leave-after <frames>           With --scene: says in the log that the scene has stood so many frames, and ends the program.
##   --continue                       Boot directly into the latest valid `.rlmsav` save (fallback: MainMenu).
##   --load <path>                    Validate and boot directly from a specific `.rlmsav` save file.
##   --check-boot                     Verify DataRoot, Chronicle, realm_voxel, InputBinder, ClientPrefsStore,
##                                    and live MainMenu, print summary, and exit (0 = PASS, 1 = FAIL).
##   --slot <int>                     Override local player slot (default 0; 0..254).
##   --saves-root <dir>               Override save discovery directory.
##   --prefs-dir <dir>                Override client prefs / keybind storage directory.

signal boot_checked(report: Dictionary)
signal menu_entered(menu: MainMenu)
signal world_started(scene_id: String, world_node: Node, session_config: Dictionary)
signal world_load_requested(save_path: String, header: Dictionary, route: Dictionary)
signal returned_to_menu(previous_scene_id: String)
signal realm_travel_completed(slot_id: int, from_scene: String, to_scene: String, receipt: Dictionary)
signal route_error(code: String, message: String)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const RealmTravelSignpostT := preload("res://ui/realm_travel_signpost.gd")
const RealmTravelWaypost3DT := preload("res://ui/realm_travel_waypost_3d.gd")
const JourneyStartT := preload("res://scenes/valley/journey_start.gd")

## What realm travel carries between scenes (WS1): the journey's world and the player's choices.
const JOURNEY_KEYS: Array[String] = [
	"seed", "home_land_seed", "home_land_rev", "country_rev", "rooms_rev", "home_land", "preset", "overrides", "settlement_id", "settlement_name", "background", "adopt_person", "opening_preset",
	"creator",   # P5: the character (appearance, lifepath, discipline), so every scene dresses the same body
	"experience",   # VISION P2: the way the journey began ({id, road}), so the opening's road holds in every scene
]
const TRAVEL_SNAPSHOT_DIR := ".travel"
const ReleaseFlowProbeT := preload("res://scenes/release_flow_probe.gd")
const FlagonDoorT := preload("res://scenes/valley/flagon_door.gd")
const WorldParkingT := preload("res://scenes/world_parking.gd")
const LoadingVeilT := preload("res://ui/loading_veil.gd")
const HistoryHeadlinesT := preload("res://scenes/menu/history_headlines.gd")
const DungeonSceneT := preload("res://scenes/dungeon/dungeon.gd")

const SCENE_MENU := "menu"
const SCENE_VALLEY := "valley"
const SCENE_HAMLET := "hamlet"
const SCENE_INN := "inn"
const SCENE_DUNGEON := "dungeon"

const PATH_MENU := "res://scenes/menu/main_menu.tscn"
const PATH_VALLEY := "res://scenes/valley/living_valley.tscn"
const PATH_HAMLET := "res://scenes/hamlet/hamlet_demo.tscn"
const PATH_INN := "res://scenes/inn/inn_evening.tscn"
const PATH_DUNGEON := "res://scenes/dungeon/dungeon.tscn"

const SCENE_ALIASES := {
	"menu": SCENE_MENU,
	"main_menu": SCENE_MENU,
	"title": SCENE_MENU,
	"valley": SCENE_VALLEY,
	"living_valley": SCENE_VALLEY,
	"world": SCENE_VALLEY,
	"hamlet": SCENE_HAMLET,
	"hamlet_demo": SCENE_HAMLET,
	"inn": SCENE_INN,
	"inn_evening": SCENE_INN,
	"dungeon": SCENE_DUNGEON,
	"sunken_vault": SCENE_DUNGEON,
	"vault": SCENE_DUNGEON,
}

const SCENE_PATHS := {
	SCENE_VALLEY: PATH_VALLEY,
	SCENE_HAMLET: PATH_HAMLET,
	SCENE_INN: PATH_INN,
	SCENE_DUNGEON: PATH_DUNGEON,
	SCENE_MENU: PATH_MENU,
}

const WORLD_FALLBACK_ORDER: Array[String] = [SCENE_VALLEY, SCENE_HAMLET, SCENE_INN]
const ALL_WORLD_SCENES: Array[String] = [SCENE_VALLEY, SCENE_HAMLET, SCENE_INN, SCENE_DUNGEON]

@export var slot: int = 0
@export var is_host_caller: bool = true
@export var saves_root: String = ""
@export var prefs_dir: String = ""
@export var default_world_scene: String = SCENE_VALLEY
@export var auto_quit_on_exit: bool = true
@export var parse_cli_on_ready: bool = true
@export var enable_menu_backdrop: bool = true
@export var enable_realm_travel_ui: bool = true
@export var enable_realm_travel_waypost_3d: bool = true

var input_binder: InputBinder = null
var prefs_store: ClientPrefsStore = null
var theme_registry: ThemeRegistry = null
var active_theme_id: String = ThemeData.DEFAULT_ID
var menu_node: MainMenu = null
var active_world: Node = null
var active_scene_id: String = ""
var active_session_config: Dictionary = {}
var last_boot_report: Dictionary = {}
var cli_options: Dictionary = {}
var realm_travel_signpost: RealmTravelSignpost = null
var realm_travel_waypost: RealmTravelWaypost3D = null

var _menu_canvas: CanvasLayer = null
var _world_host: Node = null
var _core_initialized: bool = false
var _started: bool = false
var _transitioning: bool = false
var _last_world_start_frame: int = -1
var _travel_journal_state: Dictionary = {}
## The current journey (WS1): JOURNEY_KEYS plus `valley_snapshot` {path, seed, theme_id, chronicle_state_hash},
## the live valley session written when the player travels out of it, so coming back resumes the same world.
var active_journey: Dictionary = {}
## WS2: the interior the player is in, entered by a door ({id, from_scene, minute}); empty outside.
var active_interior: Dictionary = {}
## P1 perf: the last world swap's phases in ms (teardown, resource load, instantiate, configure, add_child = the
## world's _ready, waypost mount), read by tools/visual_audit/door_perf.gd.
var last_swap_timings: Dictionary = {}
## P1 perf: the valley is parked (kept whole, inert: WorldParking) while the player is in the Sunken Flagon, and
## comes back as it was through the inn's door instead of being rebuilt (17-19 s). Off = the old rebuild.
var park_valley_at_door: bool = true
var _parked_valley: Node = null
## The Sunken Flagon after the first visit: parked while the player is back in the valley, walked into again
## (InnEvening.reenter_interior) instead of rebuilt (4.7-6 s).
var _parked_inn: Node = null
var _park_next: bool = false
## P1 perf: the loading card (LoadingVeil) over every player-facing world swap (windowed only; headless runs and
## direct calls of start_world_from_config / travel_to_realm / enter_interior stay synchronous and unveiled).
var use_loading_veil: bool = true
## P1 perf: build the Sunken Flagon behind the loading card of a New Journey / Continue (prewarm_inn).
var prewarm_inn_on_start: bool = true
var inn_ahead: bool = DisplayServer.get_name() != "headless"       # (test_leaving_early builds it ahead without a window too)
var last_prewarm_ms: int = 0
## P1 perf: the last card's phases (door_perf): when it was raised (usec), until drawn, the job, the lowering.
var last_veiled_timings: Dictionary = {}
var _veil: CanvasLayer = null
var _veiled_busy: bool = false
## ws7b: the purse, satchel and deeds of a door-entered interior left by realm travel (F7) instead of its door, held
## until the next valley arrival (JourneyPurse / InnDeedsBridge apply it there).
var _pending_interior_purse: Dictionary = {}
## Planted fault for the tests: only the roads to and from the vault take their hours, as it was.
static var planted_vault_roads_only := false
var _vault_road: Dictionary = {}               # dungeons lane: what the traveller has on him between the valley and the vault


func _ready() -> void:
	WorkersEnd.watch(get_tree())
	_ensure_hosts()
	if parse_cli_on_ready:
		cli_options = parse_cli_args(OS.get_cmdline_user_args())
		_apply_cli_storage_overrides(cli_options)
	else:
		cli_options = parse_cli_args(PackedStringArray())
	start_launcher(cli_options)
	# Release flow probe (tools/release_pkg/test_exported_exe_smoke.ps1 -FlowProbe): inert unless `--flow-probe` is passed.
	if parse_cli_on_ready and not bool(cli_options.get("check_boot", false)):
		ReleaseFlowProbeT.attach_if_requested(self, OS.get_cmdline_user_args())


func _exit_tree() -> void:
	AutosaveManager.settle_all()                     # a save being written behind play is on disk before the program ends
	for pw: Node in [_parked_valley, _parked_inn, _inn_build]:   # P1 perf: their detached WorldEnvironments go with them (the inn still being built behind play too)
		if pw != null and is_instance_valid(pw):
			WorldParkingT.discard(pw)
	_teardown_realm_travel_ui(false)
	_teardown_realm_travel_waypost()
	_stop_active_world_workers()
	if menu_node != null and is_instance_valid(menu_node):
		if menu_node.has_method(&"teardown_coop_lobby_session"):
			menu_node.call(&"teardown_coop_lobby_session")
		if menu_node.has_method(&"teardown_codex_view"):
			menu_node.call(&"teardown_codex_view")


## Parses launcher CLI overrides passed after `--` (pure helper for direct runtime and unit testing).
static func parse_cli_args(args: PackedStringArray) -> Dictionary:
	var out := {
		"scene": "",
		"theme": "",
		"continue_latest": false,
		"load_path": "",
		"check_boot": false,
		"nodata": false,
		"slot": -1,
		"saves_root": "",
		"prefs_dir": "",
		"leave_after": 0,
	}
	var i := 0
	while i < args.size():
		var raw := String(args[i]).strip_edges()
		if raw == "--check-boot" or raw == "check-boot":
			out["check_boot"] = true
		elif raw == "--nodata" or raw == "nodata":
			out["nodata"] = true
		elif raw == "--continue" or raw == "continue":
			out["continue_latest"] = true
		elif raw == "--scene" and i + 1 < args.size():
			i += 1
			out["scene"] = String(args[i]).strip_edges()
		elif raw.begins_with("--scene="):
			out["scene"] = raw.substr(8).strip_edges()
		elif raw.begins_with("scene="):
			out["scene"] = raw.substr(6).strip_edges()
		elif raw == "--theme" and i + 1 < args.size():
			i += 1
			out["theme"] = String(args[i]).strip_edges().to_lower()
		elif raw.begins_with("--theme="):
			out["theme"] = raw.substr(8).strip_edges().to_lower()
		elif raw.begins_with("theme="):
			out["theme"] = raw.substr(6).strip_edges().to_lower()
		elif raw == "--load" and i + 1 < args.size():
			i += 1
			out["load_path"] = String(args[i]).strip_edges()
		elif raw.begins_with("--load="):
			out["load_path"] = raw.substr(7).strip_edges()
		elif raw == "--slot" and i + 1 < args.size():
			i += 1
			var s_txt := String(args[i]).strip_edges()
			if s_txt.is_valid_int():
				out["slot"] = int(s_txt)
		elif raw.begins_with("--slot="):
			var s_txt := raw.substr(7).strip_edges()
			if s_txt.is_valid_int():
				out["slot"] = int(s_txt)
		elif raw == "--saves-root" and i + 1 < args.size():
			i += 1
			out["saves_root"] = String(args[i]).strip_edges()
		elif raw.begins_with("--saves-root="):
			out["saves_root"] = raw.substr(13).strip_edges()
		elif raw == "--prefs-dir" and i + 1 < args.size():
			i += 1
			out["prefs_dir"] = String(args[i]).strip_edges()
		elif raw.begins_with("--prefs-dir="):
			out["prefs_dir"] = raw.substr(12).strip_edges()
		elif raw == "--leave-after" and i + 1 < args.size():
			i += 1
			out["leave_after"] = maxi(0, String(args[i]).to_int())
		i += 1
	return out


## Canonicalizes a requested scene name or alias (`living_valley` -> `valley`, etc.).
static func normalize_scene_id(raw_name: String) -> String:
	var key := raw_name.strip_edges().to_lower()
	if key == "":
		return ""
	return String(SCENE_ALIASES.get(key, key))


## Checks whether a `res://` scene resource exists on disk / in the project.
static func scene_exists(res_path: String) -> bool:
	if res_path == "":
		return false
	return ResourceLoader.exists(res_path) or FileAccess.file_exists(res_path)


## Resolves a requested world scene (`valley` | `hamlet` | `inn`) with graceful fallback if absent.
## Optional `availability_override` maps canonical scene_id -> bool for deterministic route tests.
static func resolve_world_route(
	requested: String = "",
	preferred_default: String = SCENE_VALLEY,
	availability_override: Dictionary = {}
) -> Dictionary:
	var norm := normalize_scene_id(requested)
	if norm == "":
		norm = normalize_scene_id(preferred_default)
	if norm == "" or norm == SCENE_MENU:
		norm = SCENE_VALLEY

	var check_available := func(sid: String) -> bool:
		if availability_override.has(sid):
			return bool(availability_override[sid])
		var p := String(SCENE_PATHS.get(sid, ""))
		return scene_exists(p)

	if SCENE_PATHS.has(norm) and norm != SCENE_MENU and check_available.call(norm):
		return {
			"ok": true,
			"requested": norm,
			"scene": norm,
			"path": String(SCENE_PATHS[norm]),
			"fallback": false,
			"reason": "",
		}

	for cand: String in WORLD_FALLBACK_ORDER:
		if check_available.call(cand):
			var reason := ScreenWords.w("launcher.scene_not_present_falling_back", {"norm": norm, "cand": cand})
			return {
				"ok": true,
				"requested": norm,
				"scene": cand,
				"path": String(SCENE_PATHS[cand]),
				"fallback": true,
				"reason": reason,
			}

	return {
		"ok": false,
		"requested": norm,
		"scene": "",
		"path": "",
		"fallback": false,
		"reason": ScreenWords.w("launcher.no_playable_world_scene", {"norm": norm}),
	}


## Returns a map of canonical world scene ids -> presence bool.
static func available_world_scenes() -> Dictionary:
	var out := {}
	for sid: String in ALL_WORLD_SCENES:
		out[sid] = scene_exists(String(SCENE_PATHS[sid]))
	return out


func _apply_cli_storage_overrides(opts: Dictionary) -> void:
	var cli_slot := int(opts.get("slot", -1))
	if cli_slot >= 0 and InputBinder.is_valid_slot(cli_slot):
		slot = cli_slot
	var cli_saves := String(opts.get("saves_root", ""))
	if cli_saves != "":
		saves_root = cli_saves
	var cli_prefs := String(opts.get("prefs_dir", ""))
	if cli_prefs != "":
		prefs_dir = cli_prefs


func _ensure_hosts() -> void:
	if _world_host == null or not is_instance_valid(_world_host):
		_world_host = Node.new()
		_world_host.name = "WorldHost"
		add_child(_world_host)
	if _menu_canvas == null or not is_instance_valid(_menu_canvas):
		_menu_canvas = CanvasLayer.new()
		_menu_canvas.name = "MenuCanvas"
		_menu_canvas.layer = 0
		add_child(_menu_canvas)


## How many actions the input registry (data/input/actions.json) declares; -1 when it cannot be read.
static func registry_action_count() -> int:
	var parsed: Variant = DataRoot.load_json(InputBinder.ACTIONS_REL_PATH)
	if not (parsed is Dictionary) or not ((parsed as Dictionary).get("actions") is Array):
		return -1
	return ((parsed as Dictionary)["actions"] as Array).size()


## Idempotently initializes per-slot ClientPrefsStore (44 prefs) and InputBinder (every action of the input
## registry, data/input/actions.json -> InputMap).
func ensure_core_initialized() -> Dictionary:
	if not InputBinder.is_valid_slot(slot):
		slot = 0
	if not _core_initialized:
		_core_initialized = true
		if prefs_store == null:
			prefs_store = ClientPrefsStore.new(true, "", prefs_dir)
			prefs_store.load_slot(slot)
			if is_host_caller:
				prefs_store.load_host()
		AccessibilityLive.apply_ui_scale(self, prefs_store, slot)   # also for a world started without the Title
		if input_binder == null:
			input_binder = InputBinder.new(true, "", prefs_dir)
			input_binder.load_slot(slot)
			input_binder.sync_from_client_prefs(slot, prefs_store)
			input_binder.apply_slot_to_input_map(slot)
		if theme_registry == null:
			theme_registry = MainMenu.build_default_theme_registry()
			if theme_registry != null and theme_registry.has_pack(active_theme_id):
				theme_registry.switch_theme(active_theme_id)
	return {
		"ok": prefs_store != null and input_binder != null and prefs_store.pref_count() == int(prefs_in_data()["all"]) and input_binder.action_count() > 0
			and input_binder.action_count() == registry_action_count(),
		"slot": slot,
		"action_count": input_binder.action_count() if input_binder != null else 0,
		"pref_count": prefs_store.pref_count() if prefs_store != null else 0,
		"themes_registered": theme_registry.list_pack_ids() if theme_registry != null else [],
	}


## Main entry flow called from `_ready()` (or directly from tests with custom options).
func start_launcher(opts: Dictionary = {}) -> Dictionary:
	if _started and opts.is_empty():
		return {"ok": true, "scene": active_scene_id}
	_started = true
	_ensure_hosts()

	if bool(opts.get("nodata", false)):
		DataRoot.reset(OS.get_executable_path().get_base_dir().path_join("__missing_launcher_data__"))

	var data_err := DataRoot.missing_error()
	if data_err != "" and not bool(opts.get("check_boot", false)):
		printerr(data_err)
		route_error.emit("missing_data", data_err)
		if auto_quit_on_exit and get_tree() != null:
			_finish_and_quit.call_deferred(2)
		return {"ok": false, "code": "missing_data", "error": data_err}

	ensure_core_initialized()
	var cli_theme := String(opts.get("theme", "")).strip_edges().to_lower()
	if cli_theme != "" and theme_registry != null and theme_registry.has_pack(cli_theme):
		theme_registry.switch_theme(cli_theme)
		active_theme_id = cli_theme

	if bool(opts.get("check_boot", false)):
		_ensure_menu_mounted()
		_set_menu_active(true)
		active_scene_id = SCENE_MENU
		var report := run_boot_check()
		if auto_quit_on_exit and get_tree() != null:
			_finish_and_quit.call_deferred(0 if bool(report["ok"]) else 1)
		return report

	var load_p := String(opts.get("load_path", ""))
	if load_p != "":
		var lres := load_world_from_save(load_p, {}, String(opts.get("scene", "")))
		if bool(lres.get("ok", false)):
			return lres
		# Fall back cleanly to MainMenu if explicit --load failed validation.
		return enter_menu()

	if bool(opts.get("continue_latest", false)):
		_ensure_menu_mounted()
		menu_node.refresh_save_discovery()
		if not menu_node.latest_valid_save.is_empty():
			var latest_path := String(menu_node.latest_valid_save.get("path", ""))
			var latest_hdr: Dictionary = (menu_node.latest_valid_save.get("header", {}) as Dictionary).duplicate(true)
			var cres := load_world_from_save(latest_path, latest_hdr, String(opts.get("scene", "")))
			if bool(cres.get("ok", false)):
				return cres
		else:
			push_warning("RealmLauncher: --continue requested but no valid .rlmsav found under '%s'; opening MainMenu." % menu_node._effective_saves_root())
		return enter_menu()

	var req_scene := normalize_scene_id(String(opts.get("scene", "")))
	if req_scene != "" and req_scene != SCENE_MENU:
		var begun := start_world_from_config({
			"mode": "cli_direct",
			"scene": req_scene,
			"theme_id": active_theme_id,
			"slot": slot,
		})
		if int(opts.get("leave_after", 0)) > 0:
			_stand_and_leave(req_scene, int(opts["leave_after"]))
		return begun

	return enter_menu()


## Runs full startup diagnostics for `--check-boot` and headless boot tests.
func run_boot_check() -> Dictionary:
	ensure_core_initialized()
	_ensure_menu_mounted()

	var data_err := DataRoot.missing_error()
	var data_ok := data_err == ""

	var chronicle_ok := false
	if ClassDB.class_exists(&"Chronicle"):
		var ch: Object = ClassDB.instantiate(&"Chronicle")
		chronicle_ok = ch != null
		if ch != null and not (ch is RefCounted):
			ch.free()

	var voxel_ok := false
	if ClassDB.class_exists(&"VoxelVolume") and ClassDB.class_exists(&"VoxelNav"):
		var vol: Object = ClassDB.instantiate(&"VoxelVolume")
		var nav: Object = ClassDB.instantiate(&"VoxelNav")
		voxel_ok = vol != null and nav != null
		if vol != null and not (vol is RefCounted):
			vol.free()
		if nav != null and not (nav is RefCounted):
			nav.free()

	var actions_n := input_binder.action_count() if input_binder != null else 0
	var mapped_n := 0
	if input_binder != null:
		for rec: Dictionary in input_binder.actions_ordered:
			if InputMap.has_action(StringName(String(rec["id"]))):
				mapped_n += 1
	var input_ok := actions_n > 0 and actions_n == actions_in_data() and mapped_n == actions_n

	var prefs_n := prefs_store.pref_count() if prefs_store != null else 0
	var prefs_want := prefs_in_data()
	var prefs_ok := prefs_store != null and prefs_n > 0 and prefs_n == int(prefs_want["all"]) \
		and prefs_store.per_player_count() == int(prefs_want["per_player"]) and prefs_store.host_count() == int(prefs_want["host"])

	var menu_ok := menu_node != null and is_instance_valid(menu_node) and menu_node.is_inside_tree() and menu_node.current_screen == MainMenu.SCREEN_TITLE

	var routes := available_world_scenes()
	var any_world_ok := bool(routes.get(SCENE_VALLEY, false)) or bool(routes.get(SCENE_HAMLET, false)) or bool(routes.get(SCENE_INN, false))
	var ok_all := data_ok and chronicle_ok and voxel_ok and input_ok and prefs_ok and menu_ok and any_world_ok

	var report := {
		"ok": ok_all,
		"slot": slot,
		"data_dir": DataRoot.dir(),
		"data_ok": data_ok,
		"data_error": data_err,
		"chronicle_ok": chronicle_ok,
		"realm_voxel_ok": voxel_ok,
		"input_binder_ok": input_ok,
		"input_action_count": actions_n,
		"input_map_registered": mapped_n,
		"client_prefs_ok": prefs_ok,
		"client_prefs_count": prefs_n,
		"main_menu_ok": menu_ok,
		"available_worlds": routes,
		"themes_registered": theme_registry.list_pack_ids() if theme_registry != null else [],
	}
	last_boot_report = report
	print("REALM_LAUNCHER_BOOT_CHECK %s data=%s chronicle=%s realm_voxel=%s input=%d/%d prefs=%d menu=%s slot=%d worlds=%s" % [
		"PASS" if ok_all else "FAIL",
		String(report["data_dir"]),
		"ok" if chronicle_ok else "missing",
		"ok" if voxel_ok else "missing",
		mapped_n,
		actions_n,
		prefs_n,
		"ok" if menu_ok else "missing",
		slot,
		str(routes),
	])
	boot_checked.emit(report)
	return report


## How many key actions data/input/actions.json holds. As with the settings below: three new keys made a written 133 fail the boot
## check of a whole game (25 December 2026).
static func actions_in_data() -> int:
	var doc: Variant = DataRoot.load_json("input/actions.json")
	return ((doc as Dictionary).get("actions", []) as Array).size() if doc is Dictionary else 0


## How many client prefs data/config/client_prefs.json holds, in all and by scope. The store is checked against the
## file and not against a number written here, so a new setting does not fail the boot check.
static func prefs_in_data() -> Dictionary:
	var out := {"all": 0, "per_player": 0, "host": 0}
	var doc: Variant = DataRoot.load_json("config/client_prefs.json")
	if doc is Dictionary:
		for p: Variant in ((doc as Dictionary).get("prefs", []) as Array):
			var scope := String((p as Dictionary).get("scope", "")) if p is Dictionary else ""
			out["all"] = int(out["all"]) + 1
			out[scope] = int(out.get(scope, 0)) + 1
	return out


## `--scene X --leave-after N` (the finished game's own check): the scene asked for has stood N frames in the tree, which is said in the
## log, and the program ends as by its window. A limit of frames from the program's start ends on the first page instead.
func _stand_and_leave(want: String, n: int) -> void:
	var stood := 0
	while stood < n and active_scene_id == want and active_world != null and is_instance_valid(active_world) and active_world.is_inside_tree():
		await get_tree().process_frame
		stood += 1
	if stood < n:
		printerr("REALM_SCENE_GONE %s after %d of %d frames (now %s)" % [want, stood, n, active_scene_id])
		get_tree().quit(3)
		return
	print("REALM_SCENE_STANDS %s frames=%d nodes=%d" % [want, stood, active_world.find_children("*", "", true, false).size()])
	get_tree().quit(0)


func _finish_and_quit(exit_code: int) -> void:
	_teardown_active_world()
	if get_tree() != null:
		get_tree().quit(exit_code)


# ------------------------------------------------------------------------------
# MainMenu Mounting & Return-to-Menu Flow
# ------------------------------------------------------------------------------

func _ensure_menu_mounted() -> MainMenu:
	_ensure_hosts()
	ensure_core_initialized()
	if menu_node != null and is_instance_valid(menu_node):
		return menu_node

	var packed: PackedScene = ResourceLoader.load(PATH_MENU)
	if packed == null:
		push_error("RealmLauncher: cannot load MainMenu scene at %s" % PATH_MENU)
		route_error.emit("missing_menu", ScreenWords.w("launcher.cannot_load_mainmenu_at", {"path_menu": PATH_MENU}))
		return null

	var inst: MainMenu = packed.instantiate() as MainMenu
	inst.name = "MainMenu"
	inst.player_slot = slot
	inst.is_host_caller = is_host_caller
	inst.saves_root = saves_root
	inst.prefs_dir = prefs_dir
	inst.auto_quit_on_exit = false
	inst.enable_backdrop = enable_menu_backdrop
	inst.prefs_store = prefs_store
	inst.input_binder = input_binder
	inst.theme_registry = theme_registry
	inst.active_theme_id = active_theme_id

	inst.start_world.connect(_on_menu_start_world)
	inst.load_world.connect(_on_menu_load_world)
	inst.theme_selected.connect(_on_menu_theme_selected)
	inst.quit_requested.connect(_on_menu_quit_requested)

	_menu_canvas.add_child(inst)
	inst.ensure_initialized()
	menu_node = inst
	return menu_node


func _set_menu_active(active: bool) -> void:
	if _menu_canvas != null and is_instance_valid(_menu_canvas):
		_menu_canvas.visible = active
	if menu_node != null and is_instance_valid(menu_node):
		if not active:
			if menu_node.has_method(&"teardown_coop_lobby_session"):
				menu_node.call(&"teardown_coop_lobby_session")
			if menu_node.has_method(&"teardown_codex_view"):
				menu_node.call(&"teardown_codex_view")
		if menu_node.has_method(&"rest_backdrop"):
			menu_node.call(&"rest_backdrop", not active)
		menu_node.visible = active
		menu_node.process_mode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
		menu_node.set_process(active)
		menu_node.set_process_unhandled_input(active)


const SAVE_NOT_OPENED := "launcher.the_saved_journey_could_not_be"
## What the title says under Continue until the next journey starts ("" when nothing).
var _title_notice := ""


## Shows MainMenu (mounting it on demand) and refreshes `.rlmsav` discovery.
func enter_menu() -> Dictionary:
	_ensure_hosts()
	RegionSwitch.leave()                  # New Journey asks for the next journey's country, not the last one's
	RoomsSwitch.leave()
	ensure_core_initialized()
	var m := _ensure_menu_mounted()
	if m == null:
		return {"ok": false, "error": "MainMenu failed to load"}
	_set_menu_active(true)
	m.load_notice = _title_notice
	m.refresh_save_discovery()
	m.show_screen(MainMenu.SCREEN_TITLE)
	active_scene_id = SCENE_MENU
	active_session_config = {}
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.gameplay(self, false)
	menu_entered.emit(m)
	return {
		"ok": true,
		"scene": SCENE_MENU,
		"saves_count": m.discovered_saves.size(),
	}


## Tears down the active world scene cleanly (0 orphan nodes / 0 leaks), restores menu input & prefs,
## and refreshes MainMenu's Continue / Load `.rlmsav` discovery list.
func return_to_menu() -> Dictionary:
	if _transitioning:
		return {"ok": false, "code": "transition_in_progress", "scene": active_scene_id}
	if active_world == null and active_scene_id == SCENE_MENU and menu_node != null and is_instance_valid(menu_node) and menu_node.visible:
		return {
			"ok": true,
			"scene": SCENE_MENU,
			"previous_scene": "",
			"already_in_menu": true,
			"saves_count": menu_node.discovered_saves.size(),
		}
	_transitioning = true
	var prev_scene := active_scene_id
	_teardown_active_world()
	if get_tree() != null:
		get_tree().paused = false
	BarkLabel.set_all_visible(true)
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.gameplay(self, false)

	ensure_core_initialized()
	# Reload persisted prefs/bindings only if saved to disk so in-memory test state is preserved.
	if FileAccess.file_exists(prefs_store.slot_prefs_path(slot)):
		prefs_store.load_slot(slot)
	if is_host_caller and FileAccess.file_exists(prefs_store.host_prefs_path()):
		prefs_store.load_host()
	if FileAccess.file_exists(input_binder.bindings_path(slot)):
		input_binder.load_slot(slot)
	input_binder.sync_from_client_prefs(slot, prefs_store)
	input_binder.apply_slot_to_input_map(slot)

	var res := enter_menu()
	res["previous_scene"] = prev_scene
	_transitioning = false
	returned_to_menu.emit(prev_scene)
	return res


# ------------------------------------------------------------------------------
# World Transition & Save-Load Routing
# ------------------------------------------------------------------------------

func _on_menu_start_world(session_config: Dictionary) -> void:
	if _transitioning or _veiled_busy:
		return
	if active_world != null and is_instance_valid(active_world) and (menu_node == null or not menu_node.visible):
		return
	ThemeData.set_active(String(session_config.get("theme_id", active_theme_id)))      # B5: the card speaks the chosen setting's words
	var where := String(session_config.get("settlement_name", ""))
	if where != "" and String(session_config.get("scene", SCENE_VALLEY)) == SCENE_VALLEY:
		where = ValleyMap.HOME_NAME
	_veiled(where if where != "" else ScreenWords.w("launcher.the_living_valley"), ThemeData.word("card.begin", JourneyStartT.opening_line(JourneyStartT.start_hour_from_config(session_config))),
		ScreenWords.w("launcher.a_new_journey"), _start_and_prewarm.bind(start_world_from_config.bind(session_config)))
	if _veiled_busy:                  # the card is up: what happened in this very world before him passes on it
		loading_veil().call(&"set_headlines", HistoryHeadlinesT.lines(session_config.get("chronicle") as Object))


func _on_menu_load_world(save_path: String, header: Dictionary) -> void:
	if _transitioning or _veiled_busy:
		return
	if active_world != null and is_instance_valid(active_world) and (menu_node == null or not menu_node.visible):
		return
	ThemeData.set_active(String(header.get("theme_id", "")))      # B5: the card of the save's own setting
	var where := String(header.get("settlement_name", header.get("label", "")))
	_veiled(ScreenWords.w("launcher.the_living_valley"), "", where if where != "" else ScreenWords.w("launcher.the_journey_goes_on"),
		_start_and_prewarm.bind(load_world_from_save.bind(save_path, header)))


## A valley start behind the card, then the Sunken Flagon built behind the same card (prewarm_inn).
func _start_and_prewarm(job: Callable) -> void:
	# P1 perf: the Flagon's voxels (its cache read, or a 7 s cold build) generate on a worker under the valley build.
	if prewarm_inn_on_start and park_valley_at_door and inn_ahead and not _parked_inn_ok():
		DungeonSceneT.prefetch_generate(DungeonSceneConfig.reference_default())
	job.call()
	if prewarm_inn_on_start and active_scene_id == SCENE_VALLEY and inn_ahead:
		if staged_inn_on_start:
			# P1 perf (fourth pass): the valley is shown now; the inn is built behind play, a step a frame.
			_inn_build_at = Time.get_ticks_msec() + inn_build_delay_ms
			if not ResourceLoader.has_cached(PATH_INN):   # the inn's scene and scripts load on a worker meanwhile
				ResourceLoader.load_threaded_request(PATH_INN, "PackedScene", true)
				_inn_scene_requested = true
			if inn_tiles_behind_card:
				await _inn_tiles_behind_card()
			return
		if _veil != null and is_instance_valid(_veil):
			_veil.call(&"set_progress", 0.75)
		if prewarm_inn() > 0:
			await _prewarm_inn_pipelines()


## P1 perf: the Sunken Flagon's shader pipelines, compiled behind the same card. A parked inn is never drawn, so its
## materials, mesh formats and lights met the renderer only at the first door-in (12 pipelines compiled at draw
## time, 0.7 s of sweep behind the door's card and one more after it). Here the valley is parked for a moment, the
## inn shown with its processing off, its view swept (LoadingVeil.prewarm_pipelines), then both are put back as they
## were: the inn parked, the valley live. Nothing in either world's state changes.
var last_inn_sweep: Dictionary = {}


func _prewarm_inn_pipelines() -> void:
	var inn := _parked_inn
	var v := active_world
	if inn == null or v == null or _veil == null or not is_instance_valid(_veil) or not _parked_inn_ok() \
			or WorldParkingT.is_parked(v) or not _veil.has_method(&"prewarm_pipelines"):
		return
	var t0 := Time.get_ticks_msec()
	WorldParkingT.park(v)
	WorldParkingT.unpark(inn)
	var pm := inn.process_mode
	inn.process_mode = Node.PROCESS_MODE_DISABLED
	_veil.call(&"show_3d", true)
	var n: int = await _veil.call(&"prewarm_pipelines")
	_veil.call(&"show_3d", false)
	if is_instance_valid(inn):
		inn.process_mode = pm
		WorldParkingT.park(inn)
	if is_instance_valid(v):
		WorldParkingT.unpark(v)
	last_inn_sweep = {"draw_compiles": n, "ms": Time.get_ticks_msec() - t0, "sweep": _veil.get(&"last_sweep")}
	_inn_swept = inn


## P1 perf (fourth pass): a New Journey or a Continue shows the valley as soon as it is ready; the Sunken Flagon is
## then built behind play (InnEvening.staged_build): its steps run from _process, a few milliseconds a frame, while
## the half-built inn stays parked (WorldParking.park_added parks every node a step adds). The steps that wait for
## worker threads (the inn's volume, its MatterSim region, its tiles) are polled, never waited on. Reaching the door
## first, its card finishes the build (finish_build) and sweeps the inn's pipelines before going in.
var staged_inn_on_start: bool = true
var inn_build_budget_us: int = 3000         # per frame
var inn_build_delay_ms: int = 1500          # after the valley's card, before the first step
var last_staged_inn: Dictionary = {}        # door_perf: steps, frames, the longest step, how it finished
var _inn_build: Node = null
var _inn_build_at: int = 0
var _inn_build_cam: Camera3D = null
var _inn_build_new: Array = []
var _inn_build_hook: Callable = Callable()
var _inn_swept: Node = null
var _inn_scene_requested: bool = false
## P1 perf (round eight): the staged inn starts under the valley's card and the card stays up until its voxel tiles
## are meshed and added ("inn.meshes" past, two frames on), so the tiles' GPU upload (a 100+ ms frame) is never a frame
## of play. The rest of the inn is still built behind play. inn_tiles_card_budget_us is its share of a card frame.
var inn_tiles_behind_card: bool = true
var inn_tiles_card_budget_us: int = 12000
var inn_tiles_card_max_ms: int = 15000


func _inn_tiles_behind_card() -> void:
	var t0 := Time.get_ticks_msec()
	while _inn_scene_requested and ResourceLoader.load_threaded_get_status(PATH_INN) == ResourceLoader.THREAD_LOAD_IN_PROGRESS \
			and Time.get_ticks_msec() - t0 < inn_tiles_card_max_ms:
		await get_tree().process_frame
	var card := {"scene_wait_ms": Time.get_ticks_msec() - t0, "frames": 0, "blocked": {}}
	_inn_build_at = 0
	_start_staged_inn()
	if _inn_build == null:
		card["started"] = false
		last_staged_inn["card"] = card
		return
	var budget := inn_build_budget_us
	inn_build_budget_us = inn_tiles_card_budget_us
	# Round nine: up until the inn's GPU work is done (meshes_drawn); its collision bodies follow behind play.
	while _inn_build != null and is_instance_valid(_inn_build) and not bool(_inn_build.call(&"meshes_drawn")) \
			and Time.get_ticks_msec() - t0 < inn_tiles_card_max_ms:
		var why := "scene" if active_scene_id != SCENE_VALLEY else ("no_world" if active_world == null else \
			("parked" if WorldParkingT.is_parked(active_world) else ("transitioning" if _transitioning else "")))
		if why != "":
			card["blocked"][why] = int(card["blocked"].get(why, 0)) + 1
		card["frames"] = int(card["frames"]) + 1
		var stp: Array = _inn_build.get(&"_steps")
		var head := "" if stp.is_empty() else String((stp[0] as Array)[0])
		if not (card.has("at") and (card["at"] as Dictionary).has(head)):
			if not card.has("at"):
				card["at"] = {}
			card["at"][head] = Time.get_ticks_msec() - t0
		await get_tree().process_frame      # _process steps it
	inn_build_budget_us = budget
	for _f in 2:                            # the queued uploads reach the GPU under the card
		await get_tree().process_frame
	card["ms"] = Time.get_ticks_msec() - t0
	card["past_tiles"] = _inn_build == null or bool(_inn_build.call(&"meshes_drawn"))
	card["past_bodies"] = _inn_build == null or bool(_inn_build.call(&"staged_past", "inn.meshes"))
	last_staged_inn["card"] = card
	print("INN_TILES_CARD %s" % str(card))


func _process(_delta: float) -> void:
	if _inn_build_at > 0 and _inn_scene_requested \
			and ResourceLoader.load_threaded_get_status(PATH_INN) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	if _inn_build_at > 0 and Time.get_ticks_msec() >= _inn_build_at and not _veiled_busy and not _transitioning:
		_inn_build_at = 0
		_start_staged_inn()
	if _inn_build != null:
		_step_staged_inn()


func _start_staged_inn() -> void:
	if _inn_build != null or not park_valley_at_door or _parked_inn_ok() or active_scene_id != SCENE_VALLEY \
			or active_world == null or not is_instance_valid(active_world) or WorldParkingT.is_parked(active_world) \
			or not scene_exists(PATH_INN):
		return
	var t0 := Time.get_ticks_usec()
	var v := active_world
	var opts := {"slot": slot, "via": "door", "interior": FlagonDoorT.INTERIOR_ID,
		"interior_minute": FlagonDoorT.valley_minute_of_day(v), "interior_day_tick": FlagonDoorT.valley_day_tick(v)}
	var s: Variant = v.get("session")
	if s != null and (s as Object).has_method(&"settlement_name"):
		opts["local_place"] = String((s as Object).call(&"settlement_name", (s as Object).get("active_settlement_id")))
	if s != null:
		opts["journey_purse"] = JourneyPurse.capture(s as Object, slot)
	var tc := Time.get_ticks_usec()
	_capture_journey_from_world(v, slot, false)
	var cfg := {"mode": "realm_travel", "scene": SCENE_INN, "from_scene": SCENE_VALLEY, "theme_id": active_theme_id, "slot": slot,
		"force": false, "prewarmed": true}
	for k: String in opts:
		cfg[k] = opts[k]
	_apply_journey_to_travel_cfg(cfg, opts, SCENE_INN, active_theme_id)
	var tl := Time.get_ticks_usec()
	var packed: PackedScene = null
	if _inn_scene_requested:
		_inn_scene_requested = false
		packed = ResourceLoader.load_threaded_get(PATH_INN) as PackedScene
	if packed == null:
		packed = ResourceLoader.load(PATH_INN) as PackedScene
	if packed == null:
		return
	_inn_build_cam = get_viewport().get_camera_3d() if get_viewport() != null else null
	var ti := Time.get_ticks_usec()
	var inn := packed.instantiate()
	var ta := Time.get_ticks_usec()
	_configure_world_before_tree(inn, SCENE_INN, cfg, slot)
	if not (&"staged_build" in inn):
		inn.free()
		return
	inn.set(&"staged_build", true)
	_inn_build_new = []
	_inn_build_hook = func(n: Node) -> void: _inn_build_new.append(n)
	get_tree().node_added.connect(_inn_build_hook)
	_world_host.add_child(inn)
	_attach_world_return_hook(inn)
	WorldParkingT.park(inn)
	_inn_build_new.clear()
	_inn_build = inn
	_restore_valley_view()
	last_staged_inn = {"start_ms": (Time.get_ticks_usec() - t0) / 1000, "frames": 0, "main_ms": 0.0, "worst_frame_ms": 0.0,
		"started_at_ms": Time.get_ticks_msec(), "finished": "", "start_parts_ms": {"purse": (tc - t0) / 1000,
		"capture": (tl - tc) / 1000, "load": (ti - tl) / 1000, "instantiate": (ta - ti) / 1000, "add_park": (Time.get_ticks_usec() - ta) / 1000}}


func _step_staged_inn() -> void:
	var inn := _inn_build
	if inn == null or not is_instance_valid(inn):
		_inn_build = null
		return
	if active_scene_id != SCENE_VALLEY or active_world == null or WorldParkingT.is_parked(active_world) or _transitioning:
		return
	if bool(inn.call(&"staged_ready")):
		if not last_staged_inn.has("behind_play_ms"):
			last_staged_inn["behind_play_ms"] = Time.get_ticks_msec() - int(last_staged_inn.get("started_at_ms", 0))
			var sm: Variant = inn.get(&"build_step_ms")
			if sm is Dictionary:
				last_staged_inn["steps"] = (sm as Dictionary).duplicate()
		return                   # the rest (the world HUD) is the door card's
	var t0 := Time.get_ticks_usec()
	var mouse := _mouse_snapshot()
	var done := false
	while true:
		var left := int(inn.call(&"build_steps_left"))
		done = bool(inn.call(&"build_step"))
		if done or int(inn.call(&"build_steps_left")) == left or Time.get_ticks_usec() - t0 >= inn_build_budget_us \
				or bool(inn.call(&"staged_ready")):
			break                # finished, waiting on a worker, or this frame's share is spent
	_park_inn_build_nodes()
	_mouse_restore(mouse)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	last_staged_inn["frames"] = int(last_staged_inn.get("frames", 0)) + 1
	last_staged_inn["main_ms"] = float(last_staged_inn.get("main_ms", 0.0)) + ms
	last_staged_inn["worst_frame_ms"] = maxf(float(last_staged_inn.get("worst_frame_ms", 0.0)), ms)
	if done:
		_end_staged_inn("frames")


func _park_inn_build_nodes() -> void:
	if _inn_build_new.is_empty() or _inn_build == null:
		return
	WorldParkingT.park_added(_inn_build, _inn_build_new)
	_inn_build_new.clear()
	_restore_valley_view()


## The cursor as the valley's play left it: an inn step (its player, its HUD) must not capture or free it.
func _mouse_snapshot() -> Array:
	var o := MouseCaptureOwner.of(self, slot)
	return [] if o == null else [o, o.gameplay_wants_capture, bool(o.get(&"_needs_click"))]


func _mouse_restore(snap: Array) -> void:
	if snap.is_empty() or not is_instance_valid(snap[0]):
		return
	var o: MouseCaptureOwner = snap[0]
	if o.gameplay_wants_capture != bool(snap[1]) or bool(o.get(&"_needs_click")) != bool(snap[2]):
		o.gameplay_wants_capture = bool(snap[1])
		o.set(&"_needs_click", bool(snap[2]))
		o.call(&"_apply")


func _restore_valley_view() -> void:
	if _inn_build_cam != null and is_instance_valid(_inn_build_cam) and _inn_build_cam.is_inside_tree() \
			and not _inn_build_cam.current:
		_inn_build_cam.make_current()


func _end_staged_inn(how: String) -> void:
	var inn := _inn_build
	_inn_build = null
	if _inn_build_hook.is_valid() and get_tree().node_added.is_connected(_inn_build_hook):
		get_tree().node_added.disconnect(_inn_build_hook)
	_inn_build_hook = Callable()
	_inn_build_new.clear()
	if inn == null or not is_instance_valid(inn):
		return
	_parked_inn = inn
	_restore_valley_view()
	last_staged_inn["finished"] = how
	last_staged_inn["total_ms"] = Time.get_ticks_msec() - int(last_staged_inn.get("started_at_ms", 0))
	var sm: Variant = inn.get(&"build_step_ms")
	if sm is Dictionary:
		last_staged_inn["steps"] = (sm as Dictionary).duplicate()
	last_prewarm_ms = int(float(last_staged_inn.get("main_ms", 0.0)))


## The rest of a staged inn build at once (the door's card is up, or the valley is going away).
func _finish_staged_inn(how: String) -> void:
	_inn_build_at = 0
	var inn := _inn_build
	if inn == null or not is_instance_valid(inn):
		_inn_build = null
		return
	var t0 := Time.get_ticks_usec()
	var mouse := _mouse_snapshot()
	inn.call(&"finish_build")
	_park_inn_build_nodes()
	_mouse_restore(mouse)
	last_staged_inn["finish_ms"] = (Time.get_ticks_usec() - t0) / 1000
	_end_staged_inn(how)


## FlagonDoor's job behind its card: an inn still being built is finished here, and one never swept has its
## pipelines compiled here, before the door swaps the worlds.
func _enter_interior_after_build(interior_id: String, opts: Dictionary) -> void:
	if _inn_build != null:
		_finish_staged_inn("door")
	if _parked_inn_ok() and _inn_swept != _parked_inn and _veil != null and is_instance_valid(_veil) \
			and DisplayServer.get_name() != "headless":
		await _prewarm_inn_pipelines()
	enter_interior(interior_id, opts)


## P1 perf: builds the Sunken Flagon now and parks it (kept warm), so the first walk through the Flagon's door is
## as quick as the later ones. Called behind the loading card after a New Journey or a Continue; the inn's config is
## the door's (via door, the valley's minute, the journey), and reenter_interior brings it up to date at the door.
## Returns the build time in ms (0 when nothing was built).
func prewarm_inn() -> int:
	if not park_valley_at_door or _parked_inn_ok() or active_scene_id != SCENE_VALLEY or active_world == null \
			or not is_instance_valid(active_world) or not scene_exists(PATH_INN):
		return 0
	var t0 := Time.get_ticks_usec()
	var v := active_world
	var opts := {"slot": slot, "via": "door", "interior": FlagonDoorT.INTERIOR_ID,
		"interior_minute": FlagonDoorT.valley_minute_of_day(v), "interior_day_tick": FlagonDoorT.valley_day_tick(v)}
	var s: Variant = v.get("session")
	if s != null and (s as Object).has_method(&"settlement_name"):
		opts["local_place"] = String((s as Object).call(&"settlement_name", (s as Object).get("active_settlement_id")))
	if s != null:   # inn-purse: built as a door entry (its InnJourneyPurse); the door's own purse reseeds it at entry
		opts["journey_purse"] = JourneyPurse.capture(s as Object, slot)
	_capture_journey_from_world(v, slot, false)
	var cfg := {"mode": "realm_travel", "scene": SCENE_INN, "from_scene": SCENE_VALLEY, "theme_id": active_theme_id, "slot": slot,
		"force": false, "prewarmed": true}
	for k: String in opts:
		cfg[k] = opts[k]
	_apply_journey_to_travel_cfg(cfg, opts, SCENE_INN, active_theme_id)
	var packed := ResourceLoader.load(PATH_INN) as PackedScene
	if packed == null:
		return 0
	var cam := get_viewport().get_camera_3d() if get_viewport() != null else null
	var inn := packed.instantiate()
	_configure_world_before_tree(inn, SCENE_INN, cfg, slot)
	_world_host.add_child(inn)
	_attach_world_return_hook(inn)
	WorldParkingT.park(inn)
	_parked_inn = inn
	if cam != null and is_instance_valid(cam):
		cam.make_current()
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.gameplay(v, true, slot)
	last_prewarm_ms = (Time.get_ticks_usec() - t0) / 1000
	return last_prewarm_ms


## The loading card (created on first use, kept above every world and menu layer).
func loading_veil() -> CanvasLayer:
	if _veil == null or not is_instance_valid(_veil):
		_veil = LoadingVeilT.new()
		add_child(_veil)
	return _veil


var last_card: Array = []      # the words of the last loading card, [title, line ("" = a tip), place]: headless raises none, tests read these


## Runs `job` (a world swap that blocks) behind the loading card: the card is drawn first, so the player never sees
## a frozen game frame, and it swallows input until the new place has drawn a few frames.
func _veiled(title: String, line: String, place: String, job: Callable) -> void:
	last_card = [title, line, place]
	if not use_loading_veil or DisplayServer.get_name() == "headless" or not is_inside_tree():
		job.call()
		return
	if _veiled_busy:
		return
	_veiled_busy = true
	var t0 := Time.get_ticks_usec()
	var v := loading_veil()
	move_child(v, get_child_count() - 1)
	v.call(&"raise", title, line, place)
	await v.call(&"drawn")
	var t1 := Time.get_ticks_usec()
	LoadTrace.pump = Callable(v, &"pump_frame")   # P1 perf: the card keeps moving while the load blocks
	await job.call()
	LoadTrace.pump = Callable()
	var tg := Time.get_ticks_usec()
	await _ground_grown()
	var grown_ms := (Time.get_ticks_usec() - tg) / 1000
	var t2 := Time.get_ticks_usec()
	_veiled_busy = false
	await v.call(&"lower")
	last_veiled_timings = {"raised_at_us": t0, "card_drawn_ms": (t1 - t0) / 1000, "job_ms": (t2 - t1) / 1000,
		"lower_ms": (Time.get_ticks_usec() - t2) / 1000, "grown_ms": grown_ms}
	print("LOADING_CARD ", last_veiled_timings)


func is_veiled() -> bool:
	return _veiled_busy or _transitioning


## A valley that builds itself anew (a journey or a quick load with the country off): `job` behind the card, which stays up until
## the first frames after it are calm (one of 1.6 s follows the build). `done` is called when the card lifts.
const CALM_FRAMES := 30
const CALM_MS := 60.0
const CALM_WAIT_MS := 5000

func build_veiled(title: String, line: String, place: String, job: Callable, done: Callable) -> void:
	await _veiled(title, line, place, _build_then_calm.bind(job))
	if done.is_valid():
		done.call()


func _build_then_calm(job: Callable) -> void:
	if not job.is_valid():
		return                                # the valley went while the card was being drawn
	job.call()
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var until := Time.get_ticks_msec() + CALM_WAIT_MS
	var calm := 0
	while calm < CALM_FRAMES and Time.get_ticks_msec() < until:
		var t := Time.get_ticks_usec()
		await get_tree().process_frame
		calm = calm + 1 if (Time.get_ticks_usec() - t) / 1000.0 < CALM_MS else 0


## Behind the card: waits until the plants and houses the player will see first stand (at most ValleyWorld.PLANTS_WAIT_S and
## HOUSES_WAIT_S), so the card never lifts off bare ground or on half a town. Each frame of the wait builds one more piece of the
## player's pages, which otherwise stop his first ride; the card never waits for them.
func _ground_grown() -> void:
	var w: Variant = active_world.get(&"world") if active_world != null and is_instance_valid(active_world) else null
	var who: Variant = active_world.get(&"player_actor") if w is ValleyWorld else null
	if not (who is Node3D) or not (who as Node3D).is_inside_tree():
		return
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(ValleyWorld.HOUSES_WAIT_S * 1000.0) and is_instance_valid(w) and is_instance_valid(who) and (w as Node).is_inside_tree():
		var at := (who as Node3D).global_position
		var plants := (w as ValleyWorld).plants_stand(at) or Time.get_ticks_msec() - t0 > int(ValleyWorld.PLANTS_WAIT_S * 1000.0)
		if plants and (w as ValleyWorld).houses_stand(at):
			return
		loading_veil().call(&"tell", (w as ValleyWorld).houses_words(at))
		_page_behind_card()
		await get_tree().process_frame


func _page_behind_card() -> void:
	var hud: Variant = active_world.get(&"hud_orchestrator") if is_instance_valid(active_world) else null
	var host: Variant = (hud as Object).get(&"screens_host") if is_instance_valid(hud) else null
	if host is PlayerScreensHost:
		(host as PlayerScreensHost).build_one_more()


## FlagonDoor's hand-off (deferred): through the door behind the card.
func enter_interior_veiled(interior_id: String, opts: Dictionary = {}) -> void:
	if _veiled_busy or _transitioning:
		return
	_veiled(ScreenWords.w("launcher.the_sunken_flagon"), ScreenWords.w("launcher.warmth_noise_and_woodsmoke"),
		String(opts.get("local_place", "")), _enter_interior_after_build.bind(interior_id, opts))


## The inn's door back out (deferred): into the valley behind the card.
func leave_interior_veiled(opts: Dictionary = {}) -> void:
	if _veiled_busy or _transitioning or active_interior.is_empty():
		return
	var place := String(active_journey.get("settlement_name", ""))
	_veiled(place if place != "" else ScreenWords.w("launcher.the_living_valley"), ScreenWords.w("launcher.the_room_under_the_eaves_smells") if bool(opts.get("to_room", false)) \
			else ScreenWords.w("launcher.the_watch_carries_you_out") if opts.has("taken") \
			else ScreenWords.w("launcher.the_night_air_is_cold_after_the"), "",
		leave_interior.bind(opts))


func _on_menu_theme_selected(theme_id: String, _pack: Dictionary) -> void:
	var norm := theme_id.strip_edges().to_lower()
	if norm != "":
		active_theme_id = norm
		if theme_registry != null and theme_registry.has_pack(norm):
			theme_registry.switch_theme(norm)


func _on_menu_quit_requested() -> void:
	_teardown_active_world()
	if auto_quit_on_exit and get_tree() != null:
		get_tree().quit(0)


## Validates a `.rlmsav` file via SaveGame and transitions into the target world scene with load metadata.
func load_world_from_save(save_path: String, header: Dictionary = {}, scene_override: String = "") -> Dictionary:
	ensure_core_initialized()
	var vr := SaveGame.validate_or_backup(save_path)
	if not bool(vr.get("ok", false)):
		var msg := String(vr.get("error", ScreenWords.w("launcher.invalid_save_file")))
		route_error.emit("invalid_save", msg)
		return {"ok": false, "code": String(vr.get("code", "invalid_save")), "error": msg}

	var env: Dictionary = vr.get("envelope", {})
	var hdr: Dictionary = (env.get("header", {}) as Dictionary).duplicate(true)
	for k in header.keys():
		if not hdr.has(k):
			hdr[k] = header[k]

	var requested := scene_override
	if requested == "":
		requested = String(hdr.get("scene", default_world_scene))
	var route := resolve_world_route(requested, default_world_scene)
	if not bool(route["ok"]):
		route_error.emit("missing_world", String(route["reason"]))
		return {"ok": false, "code": "missing_world", "error": String(route["reason"])}

	var saved_theme := String(hdr.get("theme_id", "")).strip_edges().to_lower()
	var chunks_by_tag: Dictionary = env.get("chunks_by_tag", {})
	# An empty header theme, or the default one (older saves wrote the default there), defers to TRVL's own record.
	if (saved_theme == "" or saved_theme == ThemeData.DEFAULT_ID) and chunks_by_tag.has("TRVL"):
		var trvl_secs: Dictionary = (chunks_by_tag["TRVL"] as Dictionary).get("decoded_sections", {})
		var sh_key := str(SaveGame.SHARED_SECTION)
		if trvl_secs.has(sh_key) and trvl_secs[sh_key] is Dictionary:
			var vs_v: Variant = (trvl_secs[sh_key] as Dictionary).get("valley_state", {})
			if vs_v is Dictionary:
				var trvl_theme := String((vs_v as Dictionary).get("theme_id", "")).strip_edges().to_lower()
				if trvl_theme != "":
					saved_theme = trvl_theme
	if saved_theme == "":
		saved_theme = ThemeData.DEFAULT_ID

	world_load_requested.emit(save_path, hdr, route)
	var session_cfg := {
		"ok": true,
		"mode": "load_game",
		"scene": String(route["scene"]),
		"save_path": save_path,
		"header": hdr,
		"seed": int(hdr.get("world_seed", 1)),
		"theme_id": saved_theme,
		"slot": slot,
	}
	return start_world_from_config(session_cfg)


## Transitions from MainMenu (or direct CLI boot) into the chosen playable world scene.
func start_world_from_config(session_config: Dictionary) -> Dictionary:
	if _transitioning:
		return {"ok": false, "code": "transition_in_progress", "error": "scene transition already in progress"}
	_ensure_hosts()
	ensure_core_initialized()

	var cfg := session_config.duplicate(true)
	var req_theme := String(cfg.get("theme_id", active_theme_id)).strip_edges().to_lower()
	if req_theme == "":
		req_theme = ThemeData.DEFAULT_ID
	if theme_registry != null and theme_registry.has_pack(req_theme):
		theme_registry.switch_theme(req_theme)
		active_theme_id = req_theme
	elif theme_registry != null and theme_registry.has_pack(active_theme_id):
		req_theme = active_theme_id
	cfg["theme_id"] = req_theme
	if saves_root != "" and not cfg.has("saves_root"):
		cfg["saves_root"] = saves_root
	if prefs_dir != "" and not cfg.has("prefs_dir"):
		cfg["prefs_dir"] = prefs_dir
	var req_raw := String(cfg.get("scene", cfg.get("world_scene", default_world_scene)))
	if normalize_scene_id(req_raw) == SCENE_MENU:
		return return_to_menu()

	var route := resolve_world_route(req_raw, default_world_scene)
	if not bool(route["ok"]):
		var msg := String(route["reason"])
		push_error("RealmLauncher: %s" % msg)
		route_error.emit("missing_world", msg)
		return {"ok": false, "code": "missing_world", "error": msg, "route": route}

	if bool(route["fallback"]):
		push_warning("RealmLauncher: %s" % String(route["reason"]))

	var target_scene := String(route["scene"])
	var target_path := String(route["path"])
	if String(cfg.get("mode", "")) != "realm_travel" and not (active_world != null and is_instance_valid(active_world) and active_scene_id == target_scene and _last_world_start_frame == Engine.get_process_frames() and not bool(cfg.get("force", false))):
		_begin_journey(cfg)
	if active_world != null and is_instance_valid(active_world) and active_scene_id == target_scene and _last_world_start_frame == Engine.get_process_frames() and not bool(cfg.get("force", false)):
		return {
			"ok": true,
			"scene": target_scene,
			"path": target_path,
			"fallback": bool(route["fallback"]),
			"world": active_world,
			"route": route,
			"deduplicated": true,
		}

	if bool(cfg.get("_unpark_valley", false)) and target_scene == SCENE_VALLEY and _parked_valley_ok():
		return _start_parked_valley(cfg, route, target_path)
	if bool(cfg.get("_unpark_inn", false)) and target_scene == SCENE_INN and _parked_inn_ok() and _park_next:
		return _start_parked_inn(cfg, route, target_path)

	var _sw_t0 := Time.get_ticks_usec()
	var packed: PackedScene = ResourceLoader.load(target_path)
	var _sw_t1 := Time.get_ticks_usec()
	if packed == null:
		var msg := ScreenWords.w("launcher.cannot_load_world_scene", {"target_path": target_path})
		push_error("RealmLauncher: %s" % msg)
		route_error.emit("load_failed", msg)
		return {"ok": false, "code": "load_failed", "error": msg, "route": route}

	_transitioning = true
	_teardown_active_world()
	var _sw_t2 := Time.get_ticks_usec()
	_set_menu_active(false)
	if get_tree() != null:
		get_tree().paused = false
	BarkLabel.set_all_visible(true)

	var eff_slot := int(cfg.get("slot", slot))
	if not InputBinder.is_valid_slot(eff_slot):
		eff_slot = slot
	slot = eff_slot
	input_binder.sync_from_client_prefs(slot, prefs_store)
	input_binder.apply_slot_to_input_map(slot)

	var _sw_t3 := Time.get_ticks_usec()
	var world_inst: Node = packed.instantiate()
	var _sw_t4 := Time.get_ticks_usec()
	_configure_world_before_tree(world_inst, target_scene, cfg, eff_slot)
	var _sw_t5 := Time.get_ticks_usec()

	active_world = world_inst
	active_scene_id = target_scene
	cfg["resolved_scene"] = target_scene
	cfg["resolved_path"] = target_path
	cfg["fallback"] = bool(route["fallback"])
	active_session_config = cfg

	_world_host.add_child(world_inst)
	var unread := String(world_inst.get("load_failed")) if _has_property(world_inst, "load_failed") else ""
	if unread != "":                       # back to the title with a word; the save stays as it is, and nothing is written
		_transitioning = false
		_title_notice = ScreenWords.w(SAVE_NOT_OPENED)
		return_to_menu()
		route_error.emit("invalid_save", unread)
		return {"ok": false, "code": "invalid_save", "error": unread, "route": route}
	_title_notice = ""
	if cfg.has("chronicle"):               # the world has it now; kept here and by the title it would outlive the first loaded save
		var wm: Variant = menu_node.get(&"watch_mode") if menu_node != null and is_instance_valid(menu_node) else null
		if wm is Object and (wm as Object).get(&"ch") == cfg["chronicle"]:
			(wm as Object).set(&"ch", null)    # as start_new_game_flow does before the next journey
		cfg.erase("chronicle")
	var _sw_t6 := Time.get_ticks_usec()
	_attach_world_return_hook(world_inst)
	_mount_realm_travel_for_world(world_inst, target_scene, eff_slot, cfg)
	_last_world_start_frame = Engine.get_process_frames()
	var _sw_t7 := Time.get_ticks_usec()
	last_swap_timings = {"scene": target_scene, "load_ms": (_sw_t1 - _sw_t0) / 1000, "teardown_ms": (_sw_t2 - _sw_t1) / 1000,
		"pre_instantiate_ms": (_sw_t3 - _sw_t2) / 1000, "instantiate_ms": (_sw_t4 - _sw_t3) / 1000,
		"configure_ms": (_sw_t5 - _sw_t4) / 1000, "ready_ms": (_sw_t6 - _sw_t5) / 1000, "mount_travel_ms": (_sw_t7 - _sw_t6) / 1000,
		"total_ms": (_sw_t7 - _sw_t0) / 1000, "frame": Engine.get_process_frames()}
	_transitioning = false

	world_started.emit(target_scene, world_inst, active_session_config)
	return {
		"ok": true,
		"scene": target_scene,
		"path": target_path,
		"fallback": bool(route["fallback"]),
		"world": world_inst,
		"route": route,
	}


# ------------------------------------------------------------------------------
# Wave 9B — Seamless Cross-Realm Fast-Travel & Waypost Signpost API
# ------------------------------------------------------------------------------

## Seamlessly transitions between any of the 4 playable realms (`valley`, `hamlet`, `inn`, `dungeon`),
## tearing down the previous world with 0 orphan nodes, preserving `theme_id`, `slot`, and the
## per-slot `RealmTravelSignpost` journey journal, and emitting `realm_travel_completed`.
func travel_to_realm(target_scene: String, opts: Dictionary = {}) -> Dictionary:
	if _transitioning:
		return {"ok": false, "reason": "transition_in_progress", "scene": active_scene_id}
	_ensure_hosts()
	ensure_core_initialized()

	var norm := normalize_scene_id(target_scene)
	if norm == "" or not (norm in ALL_WORLD_SCENES):
		return {
			"ok": false,
			"reason": "invalid_destination",
			"requested": target_scene,
			"scene": active_scene_id,
		}

	var target_path := String(SCENE_PATHS.get(norm, ""))
	if not scene_exists(target_path):
		return {
			"ok": false,
			"reason": "scene_unavailable",
			"requested": norm,
			"scene": active_scene_id,
		}

	var force := bool(opts.get("force", false))
	if active_world != null and is_instance_valid(active_world) and active_scene_id == norm and not force:
		return {
			"ok": false,
			"reason": "already_at_destination",
			"scene": norm,
			"from_scene": active_scene_id,
		}

	var eff_slot := int(opts.get("slot", slot))
	if not InputBinder.is_valid_slot(eff_slot):
		eff_slot = slot
	var eff_theme := String(opts.get("theme_id", active_theme_id)).strip_edges().to_lower()
	if eff_theme == "":
		eff_theme = active_theme_id if active_theme_id != "" else ThemeData.DEFAULT_ID

	var from_scene := active_scene_id
	var was_muted := AudioServer.is_bus_mute(0)

	# Snapshot existing per-slot journey journal before swapping worlds.
	if realm_travel_signpost != null and is_instance_valid(realm_travel_signpost):
		realm_travel_signpost.close_overlay(false)
		_travel_journal_state = realm_travel_signpost.export_state_dict()

	# WS1: the world we leave tells the journey what it is now, and the valley leaves a snapshot to come back to.
	var _cap_t0 := Time.get_ticks_usec()
	var door_hop := String(opts.get("via", "")) == "door"
	# P1 perf: through the Flagon's door the valley is parked, not rebuilt: its travel snapshot is written only if the
	# parked valley is ever dropped (below, on any other hop). Back out through the door it is unparked.
	var parking := park_valley_at_door and door_hop and norm == SCENE_INN and from_scene == SCENE_VALLEY \
			and active_world != null and is_instance_valid(active_world) and active_world.has_method(&"export_travel_snapshot")
	var unparking := door_hop and norm == SCENE_VALLEY and String(opts.get("arrive_at", "")) == FlagonDoorT.ARRIVE_FLAGON \
			and _parked_valley_ok()
	if not unparking and _parked_valley_ok():
		_capture_journey_from_world(_parked_valley, eff_slot)   # the dropped valley's snapshot, as before parking
	_capture_journey_from_world(active_world, eff_slot, not parking)
	var capture_ms := (Time.get_ticks_usec() - _cap_t0) / 1000

	var next_cfg := {
		"mode": "realm_travel",
		"scene": norm,
		"from_scene": from_scene,
		"theme_id": eff_theme,
		"slot": eff_slot,
		"force": force,
	}
	for pass_key: String in ["seed", "jump_in_year", "preset", "enable_autosave", "build_visual_meshes", "use_disk_cache", "auto_local_player",
			"via", "interior", "interior_minute", "interior_day_tick", "interior_elapsed_min", "arrive_at", "local_place", "journey_purse"]:
		if opts.has(pass_key):
			next_cfg[pass_key] = opts[pass_key]
		elif pass_key == "enable_autosave" and active_session_config.has("enable_autosave"):
			next_cfg["enable_autosave"] = bool(active_session_config["enable_autosave"])
	_apply_journey_to_travel_cfg(next_cfg, opts, norm, eff_theme)
	_carry_interior_purse(next_cfg, opts, norm)   # ws7b: F7 out of a door-entered inn hands the purse back too
	if not door_hop:
		_carry_vault_road(next_cfg, norm, from_scene, eff_slot)

	_park_next = parking
	if unparking:
		next_cfg["_unpark_valley"] = true
	if parking and _parked_inn_ok():
		next_cfg["_unpark_inn"] = true
	var start_res := start_world_from_config(next_cfg)
	_park_next = false
	last_swap_timings["capture_journey_ms"] = capture_ms
	if was_muted or DisplayServer.get_name() == "headless":
		AudioServer.set_bus_mute(0, true)

	if not bool(start_res.get("ok", false)):
		return {
			"ok": false,
			"reason": String(start_res.get("code", "travel_launch_failed")),
			"error": String(start_res.get("error", "")),
			"from_scene": from_scene,
			"to_scene": norm,
		}

	var hop_rec: Dictionary = {}
	var skin_after := RealmTravelSignpostT.resolve_skin_for_scene(norm)
	var by_door := String(opts.get("via", "")) == "door"   # WS2: a step through a door is not a carriage journey
	if not by_door:
		active_interior = {}
	if realm_travel_signpost != null and is_instance_valid(realm_travel_signpost) and not by_door:
		hop_rec = realm_travel_signpost.record_journey(eff_slot, from_scene, norm, active_theme_id)
		_travel_journal_state = realm_travel_signpost.export_state_dict()
		skin_after = realm_travel_signpost.active_skin_id()

	var leagues := int(hop_rec.get("leagues", RealmTravelSignpostT.route_leagues(from_scene, norm)))
	var t_lbl := String(hop_rec.get("travel_time", RealmTravelSignpostT.route_time_label(from_scene, norm)))
	var receipt := {
		"ok": true,
		"slot_id": eff_slot,
		"from_scene": from_scene,
		"to_scene": norm,
		"scene": norm,
		"theme_id": active_theme_id,
		"skin_id": skin_after,
		"leagues": leagues,
		"travel_time": t_lbl,
		"total_leagues": int(hop_rec.get("total_leagues", leagues)),
		"journeys_completed": int(hop_rec.get("journeys_completed", 1)),
		"visited_realms": (hop_rec.get("visited_realms", [norm]) as Array).duplicate(),
		"visited_mask": int(hop_rec.get("visited_mask", RealmTravelSignpostT.realm_bit(norm))),
		"hop_id_i64": int(hop_rec.get("hop_id_i64", 0)),
		"world": active_world,
		"waypost_mounted": realm_travel_waypost != null and is_instance_valid(realm_travel_waypost),
		"via": "door" if by_door else "road",
	}
	if by_door:
		receipt["leagues"] = 0
		receipt["travel_time"] = ""
	realm_travel_completed.emit(eff_slot, from_scene, norm, receipt)
	return receipt


# ------------------------------------------------------------------------------
# WS2 - interiors: the Sunken Flagon is entered through Belorgard's tavern door (slice plan Q3)
# ------------------------------------------------------------------------------

## Steps from the valley through a door into an interior scene (`sunken_flagon` = the inn scene). The valley is the
## spine: the swap is realm travel's (travel snapshot, journey keys, one slot) without a carriage hop, and the
## interior knows it was entered by the door (`via = "door"`, `interior_minute` = the valley's minute of the day).
## The F7 waypost stays as fast travel. Called deferred by FlagonDoor.enter().
func enter_interior(interior_id: String, opts: Dictionary = {}) -> Dictionary:
	if interior_id != FlagonDoorT.INTERIOR_ID:
		return {"ok": false, "reason": "unknown_interior", "interior": interior_id}
	var o := opts.duplicate(true)
	o["via"] = "door"
	o["interior"] = interior_id
	if not o.has("slot"):
		o["slot"] = slot
	active_interior = {"id": interior_id, "from_scene": active_scene_id, "minute": int(o.get("interior_minute", -1))}
	var r := travel_to_realm(SCENE_INN, o)
	if not bool(r.get("ok", false)):
		active_interior = {}
	return r


## Walks back out of the interior's door into the valley, onto the forecourt of the door it came in by. The time
## spent inside (`interior_elapsed_minutes()` of the interior scene) moves the valley's clock on.
func leave_interior(opts: Dictionary = {}) -> Dictionary:
	if active_interior.is_empty():
		return {"ok": false, "reason": "not_in_interior"}
	var o := opts.duplicate(true)
	o["via"] = "door"
	o["arrive_at"] = FlagonDoorT.ARRIVE_FLAGON
	o["interior_minute"] = int(active_interior.get("minute", -1))
	if not o.has("interior_elapsed_min") and active_world != null and is_instance_valid(active_world) \
			and active_world.has_method(&"interior_elapsed_minutes"):
		o["interior_elapsed_min"] = int(active_world.call(&"interior_elapsed_minutes"))
	if not o.has("journey_purse") and active_world != null and is_instance_valid(active_world) \
			and active_world.has_method(&"journey_purse_out"):
		var jp: Variant = active_world.call(&"journey_purse_out")   # inn-purse: hand the inn's purse back
		if jp is Dictionary and not (jp as Dictionary).is_empty():
			o["journey_purse"] = jp
	if not o.has("slot"):
		o["slot"] = slot
	var back := String(active_interior.get("from_scene", SCENE_VALLEY))
	var r := travel_to_realm(back if back != "" else SCENE_VALLEY, o)
	if bool(r.get("ok", false)):
		active_interior = {}
		if bool(opts.get("to_room", false)) and active_world is LivingValley:
			(active_world as LivingValley).action_rest_tavern()      # Marta's room, taken inside: he comes out in the morning
		if opts.has("taken") and active_world is LivingValley and ValleyLawLife.of(active_world) != null:
			ValleyLawLife.of(active_world).taken(active_world, String(opts["taken"]))      # struck down by the watch in there: the cell
	return r


## prod-first-look: "Save journey" inside an interior. The journey is the valley parked at the door (the traveller stands on
## its forecourt), so that is what is written: the purse, satchel and deeds from inside go into it first, and the
## interior then counts its changes from there, so walking out later adds nothing twice.
func save_journey_from_interior() -> Dictionary:
	if active_interior.is_empty() or not _parked_valley_ok() or active_world == null or not is_instance_valid(active_world):
		return {"ok": false, "saved": false, "code": "no_journey", "error": "step outside and try again"}
	var back := {}
	var jp: Variant = active_world.call(&"journey_purse_out") if active_world.has_method(&"journey_purse_out") else {}
	if jp is Dictionary and not (jp as Dictionary).is_empty():
		back = FlagonDoorT.of(_parked_valley).apply_purse_return({"journey_purse": jp}, true)
		if active_world.has_method(&"rebase_interior_purse"):
			active_world.call(&"rebase_interior_purse", JourneyPurse.capture(_parked_valley.get("session") as Object, slot))
	var res: Dictionary = _parked_valley.call(&"action_quick_save", true)
	res["saved"] = bool(res.get("ok", false))
	res["purse"] = back
	return res


## ws7b: leaving a door-entered interior by realm travel (F7) carries its journey purse (`journey_purse_out()`: coin,
## satchel and deeds) like `leave_interior` does; it reaches the valley on the next valley arrival, however many hops
## later. The door's own way out already passes it in `opts`.
func _carry_interior_purse(next_cfg: Dictionary, opts: Dictionary, norm: String) -> void:
	if not active_interior.is_empty() and not opts.has("journey_purse") and active_world != null \
			and is_instance_valid(active_world) and active_world.has_method(&"journey_purse_out"):
		var jp: Variant = active_world.call(&"journey_purse_out")
		if jp is Dictionary and not (jp as Dictionary).is_empty():
			_pending_interior_purse = (jp as Dictionary).duplicate(true)
	if norm != SCENE_VALLEY:
		return
	if not next_cfg.has("journey_purse") and not _pending_interior_purse.is_empty():
		next_cfg["journey_purse"] = _pending_interior_purse
	_pending_interior_purse = {}


## Dungeons lane: the traveller's own purse, pack and hours on the way to the Sunken Vault and home (VaultJourney). However
## many hops lie between, they reach the valley on the next arrival there. Lane N (spec P121): every road takes the hours
## its signpost names, there and back, and what he spends in Halungard or a far taproom counts by that place's own clock;
## `road_minute` is the hour of the day he comes there.
func _carry_vault_road(next_cfg: Dictionary, norm: String, from_scene: String, eff_slot: int) -> void:
	var valley: Node = active_world if from_scene == SCENE_VALLEY else (_parked_valley if _parked_valley_ok() else null)
	if _vault_road.is_empty() and valley != null and is_instance_valid(valley) and valley.get("session") != null:
		# Out of the taproom he entered by its door and home by the road: his purse goes the door's own way.
		_vault_road = VaultJourney.pack_for(valley.get("session") as Object, eff_slot) if norm != SCENE_VALLEY else {"minutes": 0}
		if not _vault_road.is_empty():
			if not _pending_interior_purse.is_empty():             # out of the inn by the signpost: what he has is the inn's
				_vault_road["purse"] = {"slot": eff_slot, "coin_cp": int(_pending_interior_purse.get("coin_out", 0)),
					"ledger": _pending_interior_purse.get("ledger_out", {}), "cp_per_crown": JourneyPurse.CP_PER_CROWN}
			_vault_road["minutes"] = 0
			if norm != SCENE_VALLEY:
				_vault_road["upland"] = ValleyUpland.pack(valley, eff_slot)      # lane N: his land above Halungard goes with him
			# The vault keeps no save of its own: leaving the game down there, he stands at this hour again, with nothing lost before it.
			if from_scene == SCENE_VALLEY and norm == SCENE_DUNGEON and valley.has_method(&"request_valley_autosave"):
				valley.call(&"request_valley_autosave", AutosaveManager.TRIGGER_TRAVEL, ScreenWords.w("launcher.setting_out_for_the_sunken"), true, {"force": true, "background": false})
			var rig: Variant = valley.get("atmosphere_rig")
			_vault_road["left_minute"] = floori((rig as AtmosphereRig).get_hour() * 60.0 + 0.0001) if rig is AtmosphereRig and is_instance_valid(rig) else -1
	if _vault_road.is_empty():
		return
	if not planted_vault_roads_only or from_scene == SCENE_DUNGEON or norm == SCENE_DUNGEON:
		_vault_road["minutes"] = int(_vault_road["minutes"]) + RealmTravelSignpostT.route_minutes(from_scene, norm)
	if from_scene == SCENE_HAMLET and active_world != null and is_instance_valid(active_world) and active_world.has_method(&"upland_out"):
		ValleyUpland.out_of_road(_vault_road, active_world.call(&"upland_out") as Dictionary)
	if from_scene in [SCENE_HAMLET, SCENE_INN] and active_world != null and is_instance_valid(active_world) and active_world.has_method(&"interior_elapsed_minutes"):
		_vault_road["minutes"] = int(_vault_road["minutes"]) + int(active_world.call(&"interior_elapsed_minutes"))
	if from_scene == SCENE_DUNGEON and active_world != null and is_instance_valid(active_world):
		var vj := active_world.get("vault_journey") as VaultJourney
		if vj != null:
			_vault_road["minutes"] = int(_vault_road["minutes"]) + vj.minutes_inside()
			_vault_road["taken"] = vj.taken
			_vault_road["falls"] = (_vault_road.get("falls", []) as Array) + vj.falls
			_vault_road["ended"] = vj.ended
			var out := vj.purse_out()
			if not out.is_empty():
				if _vault_road.get("purse_out") is Dictionary:      # his second time down before he was home again
					out["coin_in"] = int((_vault_road["purse_out"] as Dictionary)["coin_in"])
					out["ledger_in"] = (_vault_road["purse_out"] as Dictionary)["ledger_in"]
				_vault_road["purse_out"] = out
				_vault_road["purse"] = {"slot": eff_slot, "coin_cp": int(out["coin_out"]), "ledger": out["ledger_out"], "cp_per_crown": JourneyPurse.CP_PER_CROWN}
	if norm == SCENE_DUNGEON:
		next_cfg["vault_road"] = _vault_road.duplicate(true)
	elif norm == SCENE_VALLEY:
		_vault_road["from"] = from_scene
		next_cfg["vault_road_home"] = _vault_road
		_vault_road = {}
	elif int(_vault_road.get("left_minute", -1)) >= 0:
		if norm == SCENE_HAMLET:
			next_cfg["upland"] = ValleyUpland.into_road(_vault_road)
		next_cfg["road_minute"] = posmod(int(_vault_road["left_minute"]) + int(_vault_road["minutes"]), 1440)


## Opens the upright Cross-Realm Waypost & Carriage Route overlay for `slot_id`.
func open_realm_travel(slot_id: int = -1) -> Dictionary:
	if realm_travel_signpost == null or not is_instance_valid(realm_travel_signpost):
		return {"ok": false, "reason": "signpost_not_mounted"}
	var eff_slot := slot if slot_id < 0 else slot_id
	return realm_travel_signpost.open_overlay(eff_slot)


## Closes the Cross-Realm Waypost overlay cleanly.
func close_realm_travel() -> Dictionary:
	if realm_travel_signpost == null or not is_instance_valid(realm_travel_signpost):
		return {"ok": true, "was_open": false}
	return realm_travel_signpost.close_overlay(true)


## Toggles the Cross-Realm Waypost overlay open or closed for `slot_id`.
func toggle_realm_travel(slot_id: int = -1) -> Dictionary:
	if realm_travel_signpost == null or not is_instance_valid(realm_travel_signpost):
		return {"ok": false, "reason": "signpost_not_mounted"}
	var eff_slot := slot if slot_id < 0 else slot_id
	return realm_travel_signpost.toggle_overlay(eff_slot)


func get_realm_travel_signpost() -> RealmTravelSignpost:
	return realm_travel_signpost if is_instance_valid(realm_travel_signpost) else null


func get_realm_travel_waypost() -> RealmTravelWaypost3D:
	return realm_travel_waypost if is_instance_valid(realm_travel_waypost) else null


func export_travel_journal_state() -> Dictionary:
	if realm_travel_signpost != null and is_instance_valid(realm_travel_signpost):
		_travel_journal_state = realm_travel_signpost.export_state_dict()
	return _travel_journal_state.duplicate(true)


func import_travel_journal_state(state: Dictionary) -> bool:
	if realm_travel_signpost != null and is_instance_valid(realm_travel_signpost):
		var ok := realm_travel_signpost.import_state_dict(state)
		if ok:
			_travel_journal_state = realm_travel_signpost.export_state_dict()
		return ok
	var probe := RealmTravelSignpostT.new()
	var ok_p := probe.import_state_dict(state)
	if ok_p:
		_travel_journal_state = probe.export_state_dict()
	probe.free()
	return ok_p


## Starts a new journey record from a non-travel start (New Journey, Continue/Load, quick launch).
func _begin_journey(cfg: Dictionary) -> void:
	_clear_travel_snapshot()
	active_journey = {}
	active_interior = {}
	_pending_interior_purse = {}
	_vault_road = {}
	for k: String in JOURNEY_KEYS:
		if cfg.has(k):
			var v: Variant = cfg[k]
			active_journey[k] = (v as Dictionary).duplicate(true) if v is Dictionary else v
	if cfg.get("background") is Dictionary and not active_journey.has("opening_preset"):
		var op := JourneyStartT.opening_preset_for_background(cfg["background"] as Dictionary)
		if op != "":
			active_journey["opening_preset"] = op
	# P5: the slot plays this character until the next journey begins (quick launches clear it).
	HeroLook.set_creator_for_slot(int(cfg.get("slot", slot)), active_journey.get("creator", {}) if active_journey.get("creator") is Dictionary else {})


func travel_snapshot_path(slot_id: int = -1) -> String:
	var root := saves_root.strip_edges()
	if root == "":
		root = AutosaveManager.DEFAULT_SAVES_ROOT
	var eff := slot if slot_id < 0 else slot_id
	return root.path_join(TRAVEL_SNAPSHOT_DIR).path_join("valley_slot%d.rlmsav" % eff)


func _clear_travel_snapshot() -> void:
	var snap: Dictionary = active_journey.get("valley_snapshot", {}) if active_journey.get("valley_snapshot") is Dictionary else {}
	var p := String(snap.get("path", ""))
	if p != "" and FileAccess.file_exists(p):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p) if p.begins_with("user://") or p.begins_with("res://") else p)
	active_journey.erase("valley_snapshot")


## Reads the journey back from the world being left (`journey_state()`), and writes the valley's travel snapshot.
func _capture_journey_from_world(world_inst: Node, eff_slot: int, write_snapshot: bool = true) -> void:
	if world_inst == null or not is_instance_valid(world_inst):
		return
	if world_inst.has_method(&"journey_state"):
		var js: Variant = world_inst.call(&"journey_state")
		if js is Dictionary:
			for k: String in JOURNEY_KEYS:
				if (js as Dictionary).has(k):
					var v: Variant = (js as Dictionary)[k]
					active_journey[k] = (v as Dictionary).duplicate(true) if v is Dictionary else v
	if write_snapshot and world_inst.has_method(&"export_travel_snapshot"):
		var path := travel_snapshot_path(eff_slot)
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()) if path.begins_with("user://") else path.get_base_dir())
		var res: Variant = world_inst.call(&"export_travel_snapshot", path)
		if res is Dictionary and bool((res as Dictionary).get("ok", false)):
			active_journey["valley_snapshot"] = {
				"path": String((res as Dictionary).get("path", path)),
				"seed": int(active_journey.get("seed", 0)),
				"theme_id": String((res as Dictionary).get("theme_id", "")),
				"chronicle_state_hash": String((res as Dictionary).get("chronicle_state_hash", "")),
			}
		else:
			var err_txt := String((res as Dictionary).get("error", "")) if res is Dictionary else ScreenWords.w("launcher.no_result")
			push_warning("RealmLauncher: valley travel snapshot failed: %s" % err_txt)


## Fills a realm-travel config from the journey: explicit `opts` win, then the journey. A hop back into the valley
## resumes its snapshot when it belongs to the same world (seed) and theme.
func _apply_journey_to_travel_cfg(next_cfg: Dictionary, opts: Dictionary, norm: String, eff_theme: String) -> void:
	for k: String in JOURNEY_KEYS:
		if opts.has(k):
			next_cfg[k] = opts[k]
		elif k == "settlement_id" and norm == SCENE_HAMLET:
			# The hamlet stays its own second settlement (slice plan Q3); it is not rebuilt as the start settlement.
			continue
		elif active_journey.has(k):
			var v: Variant = active_journey[k]
			next_cfg[k] = (v as Dictionary).duplicate(true) if v is Dictionary else v
	if norm != SCENE_VALLEY:
		return
	var snap: Dictionary = active_journey.get("valley_snapshot", {}) if active_journey.get("valley_snapshot") is Dictionary else {}
	var snap_path := String(snap.get("path", ""))
	if snap_path == "" or not FileAccess.file_exists(snap_path):
		return
	var same_seed := int(next_cfg.get("seed", snap.get("seed", 0))) == int(snap.get("seed", 0))
	var same_theme := String(snap.get("theme_id", eff_theme)) == eff_theme
	if same_seed and same_theme:
		next_cfg["save_path"] = snap_path
		next_cfg["travel_snapshot_hash"] = String(snap.get("chronicle_state_hash", ""))


func _can_open_realm_travel() -> bool:
	if _transitioning or active_world == null or not is_instance_valid(active_world):
		return false
	if menu_node != null and is_instance_valid(menu_node) and menu_node.visible:
		return false
	if get_tree() != null and get_tree().paused:
		return false
	var dlg_v: Variant = active_world.get("panel")
	if dlg_v is CanvasLayer and is_instance_valid(dlg_v) and (dlg_v as CanvasLayer).visible:
		return false
	if dlg_v is Control and is_instance_valid(dlg_v) and (dlg_v as Control).visible:
		return false
	var orch_v: Variant = active_world.get("hud_orchestrator")
	if not (orch_v is WorldHudOrchestrator):
		orch_v = active_world.get("world_hud")
	if orch_v is WorldHudOrchestrator and is_instance_valid(orch_v):
		var orch := orch_v as WorldHudOrchestrator
		if orch.has_method(&"is_any_modal_open") and bool(orch.call(&"is_any_modal_open")):
			return false
	return true


func _on_realm_travel_requested(req_slot: int, target_scene: String, opts: Dictionary) -> void:
	var merged := opts.duplicate(true)
	if not merged.has("slot"):
		merged["slot"] = req_slot
	var norm := normalize_scene_id(target_scene)
	var title := target_scene.capitalize()
	var line := ""
	for rc: Dictionary in ScreenWords.said(RealmTravelSignpostT.REALM_CATALOG):
		if String(rc.get("id", "")) == norm:
			title = String(rc.get("title", title))
			line = String(rc.get("atmosphere", ""))
	_veiled(title, line, ScreenWords.w("launcher.by_the_carriage_road"), travel_to_realm.bind(target_scene, merged))


func _mount_realm_travel_for_world(world_inst: Node, scene_id: String, eff_slot: int, cfg: Dictionary) -> void:
	_teardown_realm_travel_ui(false)
	_teardown_realm_travel_waypost()

	if enable_realm_travel_ui and ThemeTown.runs("waypost"):      # B5: other realms are not this theme's to travel to
		var sp := RealmTravelSignpostT.new()
		sp.active_slot = eff_slot
		sp.current_scene_id = scene_id
		sp.active_theme_id = active_theme_id
		sp.can_open_callback = Callable(self, &"_can_open_realm_travel")
		if not _travel_journal_state.is_empty():
			sp.import_state_dict(_travel_journal_state)
		sp.set_current_realm(scene_id, eff_slot, active_theme_id)
		sp.travel_requested.connect(_on_realm_travel_requested, CONNECT_DEFERRED)
		add_child(sp)
		realm_travel_signpost = sp
		_travel_journal_state = sp.export_state_dict()

	if enable_realm_travel_waypost_3d and ThemeTown.runs("waypost") and world_inst != null and is_instance_valid(world_inst):
		var placement := RealmTravelWaypost3DT.compute_grounded_placement(scene_id, world_inst)
		if bool(placement.get("ok", false)):
			var wp := RealmTravelWaypost3DT.new()
			var build_vis := bool(cfg.get("build_visual_meshes", true))
			world_inst.add_child(wp)
			wp.build_waypost(
				scene_id,
				placement.get("position", Vector3.ZERO) as Vector3,
				float(placement.get("yaw_deg", 0.0)),
				build_vis
			)
			realm_travel_waypost = wp


func _teardown_realm_travel_ui(preserve_journal: bool = true) -> void:
	if realm_travel_signpost == null:
		return
	var sp := realm_travel_signpost
	realm_travel_signpost = null
	if not is_instance_valid(sp):
		return
	if preserve_journal:
		_travel_journal_state = sp.export_state_dict()
	var cb := Callable(self, &"_on_realm_travel_requested")
	if sp.travel_requested.is_connected(cb):
		sp.travel_requested.disconnect(cb)
	sp.prepare_for_teardown()
	if sp.get_parent() != null:
		sp.get_parent().remove_child(sp)
	sp.free()


func _teardown_realm_travel_waypost() -> void:
	if realm_travel_waypost == null:
		return
	var wp := realm_travel_waypost
	realm_travel_waypost = null
	if not is_instance_valid(wp):
		return
	wp.teardown()
	if wp.get_parent() != null:
		wp.get_parent().remove_child(wp)
	wp.free()


func _has_property(obj: Object, prop_name: String) -> bool:
	for p: Dictionary in obj.get_property_list():
		if String(p.get("name", "")) == prop_name:
			return true
	return false


func _configure_world_before_tree(world_inst: Node, scene_id: String, cfg: Dictionary, eff_slot: int) -> void:
	if _has_property(world_inst, "local_slot"):
		world_inst.set("local_slot", eff_slot)
	if _has_property(world_inst, "player_slot"):
		world_inst.set("player_slot", eff_slot)
	if saves_root != "" and _has_property(world_inst, "saves_root"):
		world_inst.set("saves_root", saves_root)
	if saves_root != "" and _has_property(world_inst, "autosave_root"):
		world_inst.set("autosave_root", saves_root)
	if prefs_dir != "" and _has_property(world_inst, "prefs_dir"):
		world_inst.set("prefs_dir", prefs_dir)
	if _has_property(world_inst, "return_to_menu_callback"):
		world_inst.set("return_to_menu_callback", Callable(self, &"return_to_menu"))
	if _has_property(world_inst, "active_theme_id"):
		world_inst.set("active_theme_id", String(cfg.get("theme_id", active_theme_id)))
	if theme_registry != null and _has_property(world_inst, "theme_registry"):
		world_inst.set("theme_registry", theme_registry)
	if _has_property(world_inst, "session_config"):
		world_inst.set("session_config", cfg.duplicate(true))
	if world_inst.has_method(&"apply_session_config"):
		world_inst.call(&"apply_session_config", cfg)

	match scene_id:
		SCENE_INN:
			var ov: Variant = cfg.get("overrides", cfg.get("config_overrides", {}))
			if ov is Dictionary and not (ov as Dictionary).is_empty() and _has_property(world_inst, "config_overrides"):
				world_inst.set("config_overrides", (ov as Dictionary).duplicate(true))
			var pname := String(cfg.get("player_name", ""))
			if pname == "" and cfg.get("background") is Dictionary:
				var bg_d: Dictionary = cfg["background"] as Dictionary
				pname = String(bg_d.get("character_name", bg_d.get("name", "")))
			if pname != "" and _has_property(world_inst, "local_name"):
				world_inst.set("local_name", pname)
			# `local_preset` is the OPENING background preset (people/data/backgrounds.json), never the world preset.
			var preset_s := String(cfg.get("opening_preset", ""))
			if preset_s == "" and cfg.get("background") is Dictionary:
				preset_s = JourneyStartT.opening_preset_for_background(cfg["background"] as Dictionary)
			if preset_s != "" and _has_property(world_inst, "local_preset"):
				world_inst.set("local_preset", preset_s)
			if cfg.get("background") is Dictionary and _has_property(world_inst, "local_journey"):
				world_inst.set("local_journey", {"background": cfg["background"], "adopt_person": int(cfg.get("adopt_person", 0))})
			if cfg.has("auto_local_player") and _has_property(world_inst, "auto_local_player"):
				world_inst.set("auto_local_player", bool(cfg["auto_local_player"]))
		SCENE_HAMLET:
			if cfg.has("seed") and int(cfg["seed"]) > 0 and _has_property(world_inst, "hamlet_seed"):
				world_inst.set("hamlet_seed", int(cfg["seed"]))
			var preset_h := String(cfg.get("preset", ""))
			if preset_h != "" and _has_property(world_inst, "hamlet_preset"):
				world_inst.set("hamlet_preset", preset_h)
			if cfg.has("settlement_id") and int(cfg["settlement_id"]) > 0 and _has_property(world_inst, "hamlet_settlement"):
				# Chronicle settlement EntityId encodes (3 << 56) | serial; HamletDemo takes the serial.
				var serial := int(cfg["settlement_id"]) & 0xFFFFFFFF
				if serial > 0:
					world_inst.set("hamlet_settlement", serial)
			if cfg.has("ignite_year") and _has_property(world_inst, "ignite_year"):
				world_inst.set("ignite_year", int(cfg["ignite_year"]))
			if cfg.has("build_visual_meshes") and _has_property(world_inst, "build_visual_meshes"):
				world_inst.set("build_visual_meshes", bool(cfg["build_visual_meshes"]))
		SCENE_DUNGEON:
			if cfg.has("use_disk_cache") and _has_property(world_inst, "use_disk_cache"):
				world_inst.set("use_disk_cache", bool(cfg["use_disk_cache"]))
		_:
			pass


## Attaches non-invasive Return-to-Main-Menu callbacks to the active world's signal or PauseMenu action row.
func _attach_world_return_hook(world_inst: Node) -> void:
	if world_inst == null or not is_instance_valid(world_inst):
		return
	if world_inst.has_signal(&"return_to_menu_requested"):
		var cb := Callable(self, &"return_to_menu")
		if not world_inst.is_connected(&"return_to_menu_requested", cb):
			world_inst.connect(&"return_to_menu_requested", cb)

	# Bind launcher's per-slot InputBinder onto DialoguePanel if the world spawned one.
	var dlg_v: Variant = world_inst.get("panel")
	if dlg_v is DialoguePanel and (dlg_v as DialoguePanel).has_method(&"bind_input"):
		(dlg_v as DialoguePanel).bind_input(input_binder, slot)

	# Forward active M10 ThemeRegistry & theme_id onto WorldHudOrchestrator (Valley, Hamlet, or Inn).
	var orch_v: Variant = world_inst.get("hud_orchestrator")
	if not (orch_v is WorldHudOrchestrator):
		orch_v = world_inst.get("world_hud")
	if orch_v is WorldHudOrchestrator:
		var orch := orch_v as WorldHudOrchestrator
		if theme_registry != null and orch.has_method(&"bind_theme_registry"):
			orch.call(&"bind_theme_registry", theme_registry, String(active_session_config.get("theme_id", active_theme_id)))
		var sb_v: Variant = world_inst.get("sound_bank")
		if sb_v is SoundBank and orch.has_method(&"bind_sound_bank"):
			orch.call(&"bind_sound_bank", sb_v as SoundBank)

	# Inject a clean "MAIN MENU" action button into InnEvening / HamletDemo PauseMenus when launched via RealmLauncher.
	var inn_pm: Variant = world_inst.get("menu")
	if inn_pm is Node and is_instance_valid(inn_pm):
		_inject_menu_return_button(inn_pm as Node, "PauseActions")
	var hamlet_pm: Variant = world_inst.get("pause_menu")
	if hamlet_pm is Node and is_instance_valid(hamlet_pm):
		_inject_menu_return_button(hamlet_pm as Node, "HamletPauseActions")

	# Direct-entry Sunken Vault (dungeon.tscn) gets a lightweight dark-stone Return-to-Menu HUD bar.
	# Lane scenes: a player's vault (its own HUD, pause arch and help) needs no developer bar.
	if active_scene_id == SCENE_DUNGEON and not (world_inst.has_method(&"has_player_hud") and bool(world_inst.call(&"has_player_hud"))):
		_mount_dungeon_return_overlay(world_inst)


func _mount_dungeon_return_overlay(world_inst: Node) -> void:
	if world_inst == null or not is_instance_valid(world_inst):
		return
	if world_inst.get_node_or_null("DungeonLauncherHud") != null:
		return
	var cl := CanvasLayer.new()
	cl.name = "DungeonLauncherHud"
	cl.layer = 20
	world_inst.add_child(cl)

	var root_ctl := Control.new()
	root_ctl.name = "DungeonHudRoot"
	root_ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctl.rotation = 0.0
	cl.add_child(root_ctl)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	margin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	margin.add_theme_constant_override(&"margin_top", 14)
	margin.add_theme_constant_override(&"margin_right", 18)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.rotation = 0.0
	root_ctl.add_child(margin)

	var panel := PanelContainer.new()
	panel.name = "DungeonReturnPanel"
	panel.theme = UiSkin.build_theme("dark", 0.96, 900)
	panel.rotation = 0.0
	margin.add_child(panel)

	var vb := VBoxContainer.new()
	vb.name = "DungeonHudColumn"
	vb.add_theme_constant_override(&"separation", 6)
	vb.rotation = 0.0
	panel.add_child(vb)

	var hb := HBoxContainer.new()
	hb.name = "DungeonHudTopRow"
	hb.add_theme_constant_override(&"separation", 10)
	hb.rotation = 0.0
	vb.add_child(hb)

	var lbl := Label.new()
	lbl.name = "DungeonTitleLabel"
	lbl.text = ScreenWords.w("launcher.sunken_vault_dungeon")
	lbl.theme_type_variation = &"SectionLabel"
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.rotation = 0.0
	hb.add_child(lbl)

	var walk_btn: Button = null
	if world_inst.has_method(&"_toggle_walk"):
		walk_btn = Button.new()
		walk_btn.name = "WalkModeButton"
		walk_btn.focus_mode = Control.FOCUS_NONE
		walk_btn.tooltip_text = InputPrompt.fill(ScreenWords.raw("launcher.switch_between_first_person"))   # the dungeon reads debug_freecam_toggle, never F12
		walk_btn.rotation = 0.0
		var sync_walk_btn := func() -> void:
			if not is_instance_valid(world_inst) or not is_instance_valid(walk_btn):
				return
			var is_walk := bool(world_inst.get("_walking"))
			walk_btn.text = ScreenWords.w("launcher.fly_mode") if is_walk else ScreenWords.w("launcher.walk_mode")
		sync_walk_btn.call()
		walk_btn.pressed.connect(func() -> void:
			if is_instance_valid(world_inst) and world_inst.has_method(&"_toggle_walk"):
				world_inst.call(&"_toggle_walk")
				sync_walk_btn.call()
		)
		hb.add_child(walk_btn)
		var sync_node := _DungeonHudSync.new()
		sync_node.name = "DungeonWalkHudSync"
		sync_node.world_ref = world_inst
		sync_node.walk_btn = walk_btn
		cl.add_child(sync_node)

	var btn := Button.new()
	btn.name = "MainMenuButton"
	btn.text = ScreenWords.w("launcher.main_menu")
	btn.theme_type_variation = &"PrimaryButton"
	btn.focus_mode = Control.FOCUS_NONE
	btn.tooltip_text = ScreenWords.w("launcher.return_to_the_realm_main_menu")
	btn.rotation = 0.0
	btn.pressed.connect(func() -> void: return_to_menu())
	hb.add_child(btn)

	var hint_sep := HSeparator.new()
	hint_sep.rotation = 0.0
	vb.add_child(hint_sep)

	var hint := Label.new()
	hint.name = "DungeonControlsHint"
	# Actions, not keys (the dungeon's handlers: move_*, block held to look, interact, debug_freecam_toggle, pause).
	InputPrompt.live(hint, func() -> String:
		var mv := "[@move_forward]" if InputDeviceMode.is_pad(0) else "[@move_forward][@move_left][@move_back][@move_right]"
		return mv + ScreenWords.raw("launcher.move_look_doors_walk_fly_free"))
	hint.theme_type_variation = &"SubtitleLabel"
	hint.add_theme_font_size_override(&"font_size", 13)
	hint.add_theme_color_override(&"font_color", Color.html("#e4dac6"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.rotation = 0.0
	vb.add_child(hint)


func _inject_menu_return_button(pause_layer: Node, action_row_name: String) -> void:
	var row := pause_layer.find_child(action_row_name, true, false)
	if row == null or not (row is BoxContainer):
		return
	if row.get_node_or_null("MainMenuButton") != null:
		return
	var btn := Button.new()
	btn.name = "MainMenuButton"
	btn.text = ScreenWords.w("launcher.main_menu")
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(func() -> void: return_to_menu())
	row.add_child(btn)
	var quit_idx := -1
	for i in row.get_child_count():
		var ch := row.get_child(i)
		if ch.name == "QuitButton" or (ch is Button and (ch as Button).text.to_upper().find("QUIT") >= 0):
			quit_idx = i
			break
	if quit_idx >= 0:
		row.move_child(btn, quit_idx)


func _stop_active_world_workers() -> void:
	if active_world == null or not is_instance_valid(active_world):
		return
	if active_world.has_method(&"prepare_for_teardown"):
		active_world.call(&"prepare_for_teardown")
	var mview_v: Variant = active_world.get("mview")
	if mview_v != null and is_instance_valid(mview_v):
		var stream_v: Variant = mview_v.get("stream")
		if stream_v != null and stream_v.has_method(&"finish"):
			stream_v.call(&"finish")


func _teardown_active_world(keep_parked: bool = false) -> void:
	_teardown_realm_travel_ui(true)
	_teardown_realm_travel_waypost()
	if not keep_parked and not _park_next:
		_drop_parked_valley()
		_drop_parked_inn()
	if active_world == null:
		return
	var w: Node = active_world
	active_world = null
	if not is_instance_valid(w):
		return
	if _park_next and w.has_method(&"export_travel_snapshot"):
		_drop_parked_valley()
		WorldParkingT.park(w)
		_parked_valley = w
		return
	if keep_parked and park_valley_at_door and w.has_method(&"reenter_interior") and bool(w.call(&"is_interior")):
		_drop_parked_inn()
		WorldParkingT.park(w)
		_parked_inn = w
		return
	_dispose_world(w)


func _parked_inn_ok() -> bool:
	return _parked_inn != null and is_instance_valid(_parked_inn) and _parked_inn.is_inside_tree() \
			and WorldParkingT.is_parked(_parked_inn)


func _drop_parked_inn() -> void:
	_inn_build_at = 0
	if _inn_build != null:
		_finish_staged_inn("dropped")     # a half-built inn is finished before it is freed (its teardown expects it whole)
	var w := _parked_inn
	_parked_inn = null
	if w != null and is_instance_valid(w):
		_dispose_world(w)


## P1 perf: in through the Flagon's door to the inn kept from the last visit. The valley is parked as for a fresh
## inn; the inn is unparked and walked into again (the valley's minute, the threshold).
func _start_parked_inn(cfg: Dictionary, route: Dictionary, target_path: String) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	_transitioning = true
	_teardown_active_world()
	var t1 := Time.get_ticks_usec()
	_set_menu_active(false)
	if get_tree() != null:
		get_tree().paused = false
	BarkLabel.set_all_visible(true)
	var eff_slot := int(cfg.get("slot", slot))
	if not InputBinder.is_valid_slot(eff_slot):
		eff_slot = slot
	slot = eff_slot
	input_binder.sync_from_client_prefs(slot, prefs_store)
	input_binder.apply_slot_to_input_map(slot)
	var w := _parked_inn
	_parked_inn = null
	var unpark_ms := WorldParkingT.unpark(w)
	cfg.erase("_unpark_inn")
	if _has_property(w, "session_config"):
		w.set("session_config", cfg.duplicate(true))
	var t2 := Time.get_ticks_usec()
	var re: Dictionary = w.call(&"reenter_interior", cfg)
	var t3 := Time.get_ticks_usec()
	active_world = w
	active_scene_id = SCENE_INN
	cfg["resolved_scene"] = SCENE_INN
	cfg["resolved_path"] = target_path
	cfg["fallback"] = bool(route.get("fallback", false))
	cfg["unparked"] = true
	active_session_config = cfg
	_mount_realm_travel_for_world(w, SCENE_INN, eff_slot, cfg)
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.gameplay(w, true, eff_slot)
	_last_world_start_frame = Engine.get_process_frames()
	_transitioning = false
	var t4 := Time.get_ticks_usec()
	last_swap_timings = {"scene": SCENE_INN, "unparked": true, "teardown_ms": (t1 - t0) / 1000, "unpark_ms": unpark_ms,
		"reenter_ms": (t3 - t2) / 1000, "mount_travel_ms": (t4 - t3) / 1000, "total_ms": (t4 - t0) / 1000, "frame": Engine.get_process_frames()}
	world_started.emit(SCENE_INN, w, active_session_config)
	return {"ok": bool(re.get("ok", false)), "scene": SCENE_INN, "path": target_path, "fallback": bool(route.get("fallback", false)),
		"world": w, "route": route, "unparked": true}


## A parked valley that can come back (see park_valley_at_door).
func _parked_valley_ok() -> bool:
	return _parked_valley != null and is_instance_valid(_parked_valley) and _parked_valley.is_inside_tree() \
			and WorldParkingT.is_parked(_parked_valley)


func _drop_parked_valley() -> void:
	var w := _parked_valley
	_parked_valley = null
	if w != null and is_instance_valid(w):
		_dispose_world(w)


## P1 perf: back out through the Flagon's door into the parked valley (no rebuild). The inn is torn down; the
## valley is unparked and FlagonDoor moves its clock on by the minutes inside and stands the player on the forecourt,
## as its _ready does for a rebuilt valley (after_world_ready).
func _start_parked_valley(cfg: Dictionary, route: Dictionary, target_path: String) -> Dictionary:
	var t0 := Time.get_ticks_usec()
	_transitioning = true
	_teardown_active_world(true)
	var t1 := Time.get_ticks_usec()
	_set_menu_active(false)
	if get_tree() != null:
		get_tree().paused = false
	BarkLabel.set_all_visible(true)
	var eff_slot := int(cfg.get("slot", slot))
	if not InputBinder.is_valid_slot(eff_slot):
		eff_slot = slot
	slot = eff_slot
	input_binder.sync_from_client_prefs(slot, prefs_store)
	input_binder.apply_slot_to_input_map(slot)
	var w := _parked_valley
	_parked_valley = null
	var unpark_ms := WorldParkingT.unpark(w)
	active_world = w
	active_scene_id = SCENE_VALLEY
	cfg.erase("_unpark_valley")
	cfg["resolved_scene"] = SCENE_VALLEY
	cfg["resolved_path"] = target_path
	cfg["fallback"] = bool(route.get("fallback", false))
	cfg["unparked"] = true
	active_session_config = cfg
	var t2 := Time.get_ticks_usec()
	FlagonDoorT.of(w).apply_purse_return(cfg)   # ws7b: the purse, satchel and deeds from inside
	if w.get("session_config") is Dictionary:
		w.set("session_config", cfg)
	var arrival: Dictionary = FlagonDoorT.of(w).arrive_from_interior(int(cfg.get("interior_minute", -1)), int(cfg.get("interior_elapsed_min", 0)))
	var t3 := Time.get_ticks_usec()
	_mount_realm_travel_for_world(w, SCENE_VALLEY, eff_slot, cfg)
	if DisplayServer.get_name() != "headless":
		MouseCaptureOwner.gameplay(w, true, eff_slot)
	_last_world_start_frame = Engine.get_process_frames()
	_transitioning = false
	var t4 := Time.get_ticks_usec()
	last_swap_timings = {"scene": SCENE_VALLEY, "unparked": true, "teardown_ms": (t1 - t0) / 1000, "unpark_ms": unpark_ms,
		"arrive_ms": (t3 - t2) / 1000, "mount_travel_ms": (t4 - t3) / 1000, "total_ms": (t4 - t0) / 1000, "frame": Engine.get_process_frames()}
	world_started.emit(SCENE_VALLEY, w, active_session_config)
	return {"ok": bool(arrival.get("ok", false)), "scene": SCENE_VALLEY, "path": target_path, "fallback": bool(route.get("fallback", false)),
		"world": w, "route": route, "unparked": true}


func _dispose_world(w: Node) -> void:
	WorldParkingT.discard(w)

	var mview_v: Variant = w.get("mview")
	if mview_v != null and is_instance_valid(mview_v):
		var stream_v: Variant = mview_v.get("stream")
		if stream_v != null and stream_v.has_method(&"finish"):
			stream_v.call(&"finish")

	if w.has_method(&"prepare_for_teardown"):
		w.call(&"prepare_for_teardown")

	var pm_v: Variant = w.get("menu")
	if pm_v is CanvasLayer and is_instance_valid(pm_v):
		(pm_v as CanvasLayer).visible = false
	var hpm_v: Variant = w.get("pause_menu")
	if hpm_v is CanvasLayer and is_instance_valid(hpm_v):
		(hpm_v as CanvasLayer).visible = false

	var lights_v: Variant = w.get("lights")
	if lights_v is Node and is_instance_valid(lights_v) and not (lights_v as Node).is_inside_tree():
		(lights_v as Node).free()

	var d_audio_v: Variant = w.get("_audio")
	if d_audio_v is Node and is_instance_valid(d_audio_v):
		var d_audio := d_audio_v as Node
		d_audio.set_process(false)
		for ach in d_audio.get_children():
			if ach is AudioStreamPlayer:
				(ach as AudioStreamPlayer).stop()
				(ach as AudioStreamPlayer).stream = null
			elif ach is AudioStreamPlayer3D:
				(ach as AudioStreamPlayer3D).stop()
				(ach as AudioStreamPlayer3D).stream = null

	w.process_mode = Node.PROCESS_MODE_DISABLED
	w.set_process(false)
	w.set_physics_process(false)
	w.set_process_unhandled_input(false)
	if w is Node3D:
		(w as Node3D).visible = false
	elif w is CanvasItem:
		(w as CanvasItem).visible = false
	for ch in w.get_children():
		if ch is CanvasLayer:
			(ch as CanvasLayer).visible = false

	w.queue_free()


class _DungeonHudSync extends Node:
	var world_ref: Node = null
	var walk_btn: Button = null
	var _last_state: int = -1

	func _process(_delta: float) -> void:
		if world_ref == null or not is_instance_valid(world_ref) or walk_btn == null or not is_instance_valid(walk_btn):
			set_process(false)
			return
		var st := 1 if bool(world_ref.get("_walking")) else 0
		if st != _last_state:
			_last_state = st
			walk_btn.text = ScreenWords.w("launcher.fly_mode") if st == 1 else ScreenWords.w("launcher.walk_mode")
