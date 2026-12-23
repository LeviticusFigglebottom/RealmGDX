extends SceneTree
## Lane N (spec ledger P121; docs/cloud/n/reach/fast_road.md): a fast road takes the time its signpost names. New Journey through
## the wizard (LifeJourney), F7 by the key, the signpost's own buttons.
##   FR01 NAMED    the signpost says two hours to Halungard
##   FR02 THERE    Halungard's sky and its card stand two hours after he set out
##   FR03 HOME     there and back: four hours and his stay, on the sky and on the Chronicle, within a minute of each other; it is said
##   FR04 ROUND    late in the evening to Halungard, on to the Flagon's far door, and home: six hours, past midnight, one day
##                 on and no more; the clocks agree
##   FR05 ERRORS   0 script errors
## Planted (N_ROAD_PLANT=1): only the roads to the vault take their hours, as it was: FR02 to FR04 must go red.
## Exit code = failures. Run: godot --headless --path game --script res://scenes/valley/n/tests/test_n_fast_road_e2e.gd

const LJ := preload("res://tests/life/life_journey.gd")
const Trap := preload("res://scenes/valley/n/tests/test_n_battle_rest_e2e.gd").ErrorTrap

var _passed := 0
var _failed := 0
var launcher: RealmLauncher = null
var trap := Trap.new()


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	OS.add_logger(trap)
	RealmLauncher.planted_vault_roads_only = OS.get_environment("N_ROAD_PLANT") != ""
	_run.call_deferred()


func _ok(gate: String, label: String, cond: bool, detail: String = "") -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
	print("  [%s] %s :: %s -- %s" % ["PASS" if cond else "FAIL", gate, label, detail])


func _frames(n: int) -> void:
	for _i in n:
		await process_frame


func key(kc: Key) -> void:
	for pressed: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = kc
		ev.physical_keycode = kc
		ev.pressed = pressed
		Input.parse_input_event(ev)
		await _frames(3)


## F7 and the button that leads to `scene`; true when he stands there.
func road(scene: String) -> bool:
	for _i in 6:
		await key(KEY_F7)
		if launcher.realm_travel_signpost.is_overlay_open():
			break
		await key(KEY_ESCAPE)
	if not launcher.realm_travel_signpost.is_overlay_open():
		return false
	print("  .. the road to %s" % scene)
	launcher.realm_travel_signpost.get_depart_button(scene).pressed.emit()
	for _i in 3000:
		await process_frame
		if launcher.active_scene_id == scene and not launcher._transitioning:
			break
	await _frames(12)
	return launcher.active_scene_id == scene


func valley() -> LivingValley:
	return launcher.active_world as LivingValley


## What the sky says and what the Chronicle says (its tick and what is owed on the clock), as absolute minutes.
func clocks() -> Dictionary:
	var v := valley()
	return {"sky": ValleyOrientation.visible_minute(v), "chr": float(int(v.session.chronicle.call(&"get_tick"))) + float(v.living_clock.get(&"_pending_minutes"))}


static func hhmm(m: int) -> String:
	return "%02d:%02d" % [posmod(m, 1440) / 60, posmod(m, 60)]


func _run() -> void:
	print("test_n_fast_road_e2e: a road takes the hours its signpost names")
	var j: Dictionary = await LJ.begin(self, "n_fast_road")
	launcher = j.get("launcher")
	if not bool(j.get("ok", false)):
		_ok("BOOT", "New Journey reaches the valley", false, String(j.get("error", "")))
		quit(1)
		return
	await _frames(60)
	_ok("FR01", "the signpost names two hours", RealmTravelSignpost.route_time_label("valley", "hamlet").begins_with("2 hrs") and RealmTravelSignpost.route_minutes("hamlet", "valley") == 120, RealmTravelSignpost.route_time_label("valley", "hamlet"))
	var a := clocks()
	if not await road("hamlet"):
		_ok("FR02", "F7 and its button lead to Halungard", false, launcher.active_scene_id)
		quit(1)
		return
	var h: Node = launcher.active_world
	var stands := floori((h.get("atmosphere_rig") as AtmosphereRig).get_hour() * 60.0)
	var off := stands - posmod(int(a["sky"]) + 120, 1440)
	_ok("FR02", "Halungard stands two hours on, sky and card", off >= 0 and off <= 6 and absi(posmod(int(h.call(&"_shown_tick")), 1440) - stands) <= 1, "left %s, there %s, its card %s" % [hhmm(int(a["sky"])), hhmm(stands), hhmm(int(h.call(&"_shown_tick")))])
	await _frames(240)
	var stay := int(h.call(&"interior_elapsed_minutes"))
	if not await road("valley"):
		_ok("FR03", "F7 and its button lead home", false, launcher.active_scene_id)
		quit(1)
		return
	var b := clocks()
	var gone := int(b["sky"]) - int(a["sky"])
	var toasts := (valley().hud.get(&"_status_toast_lbl") as Label).text
	_ok("FR03", "there and back takes four hours and the stay; sky and Chronicle within a minute", gone >= 240 + stay and gone <= 240 + stay + 12 and toasts.contains("Home from Halungard. You were gone 4 hours") and absf(float(b["sky"]) - float(b["chr"])) <= 1.0,
		"%s -> %s: %d minutes (240 of road, %d there), sky %d, Chronicle %.1f; %s" % [hhmm(int(a["sky"])), hhmm(int(b["sky"])), gone, stay, int(b["sky"]), float(b["chr"]), toasts.left(200)])

	# Late: the wait key until dusk, then by hours until past ten.
	for _i in 12:
		if posmod(int(clocks()["sky"]), 1440) >= 22 * 60:
			break
		await key(KEY_N)
		var ids := ValleyRest.of(valley()).choice_ids()
		LJ.press_card(valley(), "wait_dusk" if ids.has("wait_dusk") else "wait_hour")
		await _frames(4)
	var c := clocks()
	print("  .. it is %s" % hhmm(int(c["sky"])))
	var ok := await road("hamlet")
	await _frames(30)
	stay = int(launcher.active_world.call(&"interior_elapsed_minutes"))
	ok = await road("inn") and ok
	var inn_at := posmod(int(((launcher.active_world.get(&"bubble") as Object).get(&"store") as Object).get(&"tick")), 1440)
	await _frames(30)
	stay += int(launcher.active_world.call(&"interior_elapsed_minutes"))
	ok = await road("valley") and ok
	var d := clocks()
	gone = int(d["sky"]) - int(c["sky"])
	var inn_off := posmod(inn_at - int(c["sky"]) - 300, 1440)
	_ok("FR04", "to Halungard, the far door of the Flagon and home: six hours, past midnight, no day lost", ok and gone >= 360 + stay and gone <= 360 + stay + 14 and inn_off <= 10 and int(d["sky"]) / 1440 == int(c["sky"]) / 1440 + 1 and absf(float(d["sky"]) - float(d["chr"])) <= 1.0,
		"%s -> %s: %d minutes (360 of road, %d there), at the Flagon by %s, sky %d, Chronicle %.1f" % [hhmm(int(c["sky"])), hhmm(int(d["sky"])), gone, stay, hhmm(inn_at), int(d["sky"]), float(d["chr"])])
	_ok("FR05", "0 script errors", trap.count == 0, "\n".join(trap.lines))
	print("test_n_fast_road_e2e: %d passed, %d failed" % [_passed, _failed])
	await LJ.finish(self, j)
	quit(_failed)
