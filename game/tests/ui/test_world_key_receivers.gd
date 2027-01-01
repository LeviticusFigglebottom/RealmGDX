extends SceneTree
## Every default key and pad route in the walked world reaches its own action (docs/cloud/t/CONTROLS_REMAP.md, "Keys that
## another action took"). Title, New Journey, the valley; then, for every remappable world action:
##   alone   the action itself is fired (an InputEventAction: no key, so nothing else can answer), and what changed in
##           the game is noted: commands the hero's body got, pages and cards that opened, the spell, camera, photo mode...
##   key     each of its default keys is pressed as a player does; the same things must change, and nothing else
##   pad     its pad route likewise (a layer chord with its shoulder held, a tap for a layer button)
## A press that changes something else, or something more, was taken by another action: the fault this test is for.
##
##   KR1  every key of every action; KR2 every pad route; KR3 actions whose own effect cannot be seen here are exactly
##        the ones in SITUATION (they need a locked foe) and NO_HANDLER (nobody answers them yet)
## The hero stands where `where` says: on foot in the valley here, below ground in ..._below.gd, in the saddle in
## ..._saddle.gd (the same sweep, each its own suite; KR5 is asked once, on foot).
##   KR4  planted: photo mode put back on the next-spell key is caught, by name
##   KR5  a player's saved keys outrank a new default: a file that already uses the key keeps it, the new default yields
##   godot --headless --path game --script res://tests/ui/test_world_key_receivers.gd   (exit = failures; ~4 min)

const Common := preload("res://tests/ui/controls_remap_common.gd")
const FD := preload("res://tests/slice_ws2/test_flagon_door.gd")
const _PropMats := preload("res://world/foliage/organic_prop_materials.gd")

## No scene answers these in the valley: lane X owns them (crime, companions). The only allowed exceptions.
const NO_HANDLER := {
	"steal": "the valley acts on no steal key (only card choices); owner X",
	"companion_order": "no scene acts on it (companion cards give the orders); owner X",
}
## Their own effect needs a situation this test does not set up; a thief on their key would still show.
const SITUATION := {
	"lock_on_switch_left": "needs a locked foe", "lock_on_switch_right": "needs a locked foe",
	"dig_tool": "needs a spade in the pack",
}
const HOLD := {"yield": 75, "sprint": 24,      # (Shift let go again within a fifth of a second is a roll: PlayerController.ROLL_TAP_S)
	"move_forward": 12, "move_back": 12, "move_left": 12, "move_right": 12,
	"look_up": 12, "look_down": 12, "look_left": 12, "look_right": 12}

## Below ground: what has no effect of its own there, and why.
const BELOW := {
	"call_horse": "no horse below ground (ValleyMounts)",
	"warband_follow": "the band stays above ground (ValleyWarBand)", "warband_hold": "the band stays above ground",
	"warband_charge": "the band stays above ground", "warband_fall_back": "the band stays above ground",
}
## In the saddle likewise.
const SADDLE := {"call_horse": "she is under him already"}

var where := "foot"
var u: Common
var launcher: RealmLauncher = null
var v: LivingValley = null
var ib: InputBinder = null
var _ops := {}
var _use_spot := Vector3.ZERO
var _meadow := Vector3.ZERO


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _run() -> void:
	print("=== test_world_key_receivers (%s) ===" % where)
	u = Common.new(self)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED      # see test_controls_remap_page
	var tmp := OS.get_user_data_dir().path_join("world_key_receivers_" + where)
	DirAccess.make_dir_recursive_absolute(tmp)
	if where == "foot":
		_saved_keys(tmp)
	launcher = FD.make_launcher(self, tmp, "keys")
	await u.frames(6)
	ib = launcher.input_binder
	if await _world():
		await _sweep()
		await _planted()
	print("WORLD_KEY_RECEIVERS_SUMMARY: passed=%d failed=%d" % [u.passed, u.failed])
	if v != null and is_instance_valid(v):
		v.prepare_for_teardown()
	root.remove_child(launcher)
	launcher.free()
	await u.frames(3)
	_PropMats.clear_cache()
	WeaponMeshFactory.clear_cache()
	AiData.clear_cache()
	await u.frames(2)
	quit(u.failed)


func _world() -> bool:
	var menu := launcher.menu_node
	(menu.find_child("NewGameButton", true, false) as Button).pressed.emit()
	await u.frames(3)
	(menu.find_child("WizardQuickBeginButton", true, false) as Button).pressed.emit()
	await u.frames(90)
	v = launcher.active_world as LivingValley
	u.ok(v != null and v.session != null, "New Journey, Begin Journey: the valley is up")
	if v == null:
		return false
	v.player_ctrl.force_captured_input_for_test = true
	ValleyMounts.of(v).grant_horse(v.local_slot)
	SpellCraft.of(v.session).grant_licence(v.local_slot, 90)      # the cast key is pressed in the square: without one the watch comes with its card
	v.player_actor.executed.connect(func(c: GameCommand) -> void:
		if c != null:
			var what := String(c.op)
			if c.op == &"move" and c.args.has("sprint"):
				what += " sprint" if bool(c.args["sprint"]) else ""
			_ops[what] = true)
	# Foes and passers-by would act on the hero in the middle of a press.
	if v.combat_encounters != null:
		v.combat_encounters.process_mode = Node.PROCESS_MODE_DISABLED
	v.player_ctrl.lock.providers.clear()      # nobody to lock on to either: whoever walked by just then was locked by one press of two
	_meadow = v.player_actor.global_position
	_look0 = [v.player_actor.face_yaw, v.player_ctrl.cam_yaw, v.player_ctrl.cam_pitch]
	await _rest()
	u.ok(v._in_dungeon == (where == "dungeon") and ValleyMounts.of(v).is_mounted(v.local_slot) == (where == "saddle"), "the hero is where the sweep is about (%s)" % where)
	return true


## Everything closed and the hero standing still, so the next press starts from the same place.
func _rest() -> void:
	var orch := v.hud_orchestrator
	for _i in 6:
		if orch.is_photo_mode_open():
			orch.exit_photo_mode()
		if v.pause_menu.visible:
			v.pause_menu.close(true)
		var sign := launcher.realm_travel_signpost
		if sign != null and sign.is_overlay_open():
			sign.close_overlay(false)
		if v.hud.is_help_visible():
			v.hud.toggle_help()
		if v._is_any_modal_open():
			await u.tap("KEY_ESCAPE", 1, 3)
		else:
			break
	await _be_there()
	if v.player_actor.sitting != &"":
		await _fire(&"sit", 2)
	v.player_actor.yielded = false
	for _i in 90:
		await physics_frame
		var still := absf(ValleyMounts.of(v).body(v.local_slot).speed) < 0.02 if where == "saddle" else v.player_actor.is_on_floor()
		if still and not v.player_actor.fsm.is_busy():
			break
	await u.physics(6)
	await _look_settles()


var _look0: Array = []            # how he stands and looks when a press begins: [face_yaw, cam_yaw, cam_pitch]


## The same look before every press, and the last press wholly over: a view still swinging round behind him (press_lock_on), or a body
## still turning, fell into the next press's changes, now into the key's and now into the action's own.
func _look_settles() -> void:
	var pc := v.player_ctrl
	if where != "saddle":
		v.player_actor.face_yaw = _look0[0]
		v.player_ctrl.cam_yaw = _look0[1]
	pc.cam_pitch = _look0[2]
	for _i in 120:
		_ops.clear()
		var was := [snappedf(pc.cam_yaw, 0.001), snappedf(pc.cam_pitch, 0.001), snappedf(v.player_actor.face_yaw, 0.001)]
		await u.frames(1)
		await u.physics(3)
		if pc._recentre_t <= 0.0 and not pc.is_locked() and _ops.is_empty() \
				and was == [snappedf(pc.cam_yaw, 0.001), snappedf(pc.cam_pitch, 0.001), snappedf(v.player_actor.face_yaw, 0.001)]:
			return


## Puts the hero back where this sweep is about, when a press took him away (the use key goes up the stair, or gets down).
func _be_there() -> void:
	var m := ValleyMounts.of(v)
	var slot := v.local_slot
	if v._in_dungeon != (where == "dungeon"):
		v.action_toggle_dungeon()
		await u.physics(40)
	if where == "saddle" and not m.is_mounted(slot):
		var hb := m.body(slot)
		if hb.mode == &"stabled":
			m.saddle_horse(slot)
		_stand_at(_meadow)
		await u.physics(10)
		hb.global_position = v.player_actor.global_position + Vector3(1.4, 0.1, 0.0)
		await u.physics(20)
		var got := m.mount(slot)
		if not bool(got.get("ok", false)):
			print("    NOTE mount: %s" % str(got))
		await u.physics(90)


func _look() -> Dictionary:
	var m := ValleyMounts.of(v)
	var pc := v.player_ctrl
	var orch := v.hud_orchestrator
	var sign := launcher.realm_travel_signpost
	var led: Variant = v.hud.realm_ledger()
	var qs := v.quick_save_path()
	return {
		"photo mode": orch.is_photo_mode_open(),
		"page": String(orch.screens_host.active_screen_id()) if orch.is_screens_open() else "",
		"map": orch.is_atlas_open(),
		"chronicle book": v.hud._book_modal != null and v.hud._book_modal.visible,
		"worldline": v.hud._ledger_modal != null and v.hud._ledger_modal.visible,
		"realm ledger": led != null and (led as RealmLedgerHost).is_open(),
		"waypost": sign != null and sign.is_overlay_open(),
		"help": v.hud.is_help_visible(),
		"pause": v.pause_menu.visible,
		"card": v._is_any_modal_open(),
		"spell": v._valley_spells().element_of(v.local_slot),
		"view": String(pc.view), "style": String(pc.combat.style), "stance": String(v.player_actor.stance),
		"sitting": String(v.player_actor.sitting), "crouch": bool((pc._sent.get(&"crouch", {}) as Dictionary).get("on", false)),
		"camera distance": snappedf(pc.tp_distance, 0.001),
		"yaw": snappedf(pc.cam_yaw, 0.01), "pitch": snappedf(pc.cam_pitch, 0.01),
		"attack": v.player_actor.fsm.is_attack(), "in hand": str(v.weapon_loadout.get_active_loadout().get("item_id", v.weapon_loadout.get_active_loadout().get("archetype", ""))),
		"locked": pc.is_locked(),
		"below": v._in_dungeon, "in the saddle": m.is_mounted(v.local_slot),
		"horse goes": m.is_mounted(v.local_slot) and absf(m.body(v.local_slot).speed) > 0.3,
		"horse": ValleyMounts.of(v).last_toast,
		"saved": FileAccess.get_modified_time(qs) if FileAccess.file_exists(qs) else 0,
		"line": v.hud._status_toast_lbl.text if v.hud._status_toast_panel != null and v.hud._status_toast_panel.visible else "",
	}


## What a press changed: names of the things that differ at any moment while it was held or just after.
func _changes(press: Callable, hold: int) -> Array:
	_ops.clear()
	ValleyMounts.of(v).last_toast = ""
	v.hud._status_toast_timer = 0.0
	v.hud._status_toast_panel.visible = false
	var before := _look()
	var out := {}
	await press.call(true)
	for i in hold + 10:
		await physics_frame
		if i == hold:
			await press.call(false)
		var now := _look()
		for k: String in now:
			if str(now[k]) != str(before[k]):
				out["%s %s" % [k, str(now[k])] if k in ["page"] else k] = true
	for op: String in _ops:
		out["do " + op] = true
	var names := out.keys()
	names.sort()
	return names


func _fire(action: StringName, hold: int) -> void:
	for down: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		e.strength = 1.0 if down else 0.0
		Input.parse_input_event(e)
		await u.physics(hold)


func _press_action(action: StringName) -> Callable:
	return func(down: bool) -> void:
		var e := InputEventAction.new()
		e.action = action
		e.pressed = down
		e.strength = 1.0 if down else 0.0
		Input.parse_input_event(e)


func _press_key(tok: String) -> Callable:
	return func(down: bool) -> void: Input.parse_input_event(Common.token_event(tok, down))


func _press_pad(tok: String) -> Callable:
	var parts := InputBinder.pad_chord_parts(tok)
	if parts.is_empty():
		return func(down: bool) -> void: _pad_event(tok, down)
	return func(down: bool) -> void:
		if down:
			_pad_event(parts[0], true)
			await process_frame
			_pad_event(parts[1], true)
		else:
			_pad_event(parts[1], false)
			await process_frame
			_pad_event(parts[0], false)


func _pad_event(tok: String, down: bool) -> void:
	var e := InputBinder.gamepad_token_to_event(tok)
	if e is InputEventJoypadButton:
		(e as InputEventJoypadButton).pressed = down
	elif e is InputEventJoypadMotion and not down:
		(e as InputEventJoypadMotion).axis_value = 0.0
	Input.parse_input_event(e)


## Puts the hero where the action has something to change (a stance other than the one asked, another weapon in hand).
func _ready_for(aid: String) -> void:
	await _rest()
	if aid.begins_with("stance_") and aid != "stance_cycle":
		await _fire(&"stance_guard" if aid != "stance_guard" else &"stance_flow", 3)
	if aid.begins_with("weapon_slot_"):
		await _fire(&"weapon_slot_1" if aid != "weapon_slot_1" else &"weapon_slot_2", 3)
	if aid == "quick_save" and FileAccess.file_exists(v.quick_save_path()):
		DirAccess.remove_absolute(v.quick_save_path())
	if aid.begins_with("camera_zoom"):
		v.player_ctrl.tp_distance = 3.0
	if aid == "cast_bolt":                  # a spell needs a staff in hand
		if String(v.weapon_loadout.get_active_loadout().get("archetype", "")) != "spell_staff":
			v.action_equip_weapon_in_slot(4, "spell_staff")
			await _fire(&"weapon_slot_4", 3)
			await u.physics(60)
	if aid == "sprint":                     # a sprint shows on the walk it hurries
		_walk_on(true)
	if aid == "lock_on":                    # with no foe about it brings the camera round behind him
		v.player_ctrl.set_view(&"tp")
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI + 1.2
	if aid == "interact" and where == "foot":
		_stand_at(_use_spot)
	if aid == "look_up" or aid == "look_down":
		v.player_ctrl.cam_pitch = 0.0
	await u.physics(4)


func _walk_on(on: bool) -> void:
	_press_action(&"move_forward").call(on)


func _stand_at(p: Vector3) -> void:
	v.world.teleport_player(v.player_actor, p)


## A place where the hero has something to use: beside one of the valley's stations.
func _find_use_spot() -> bool:
	for st: Dictionary in v.activity_stations.list_stations():
		var at: Vector3 = st["world_pos"]
		_use_spot = Vector3(at.x + 1.2, float(v.world.landscape.ground_y_at(at.x + 1.2, at.z)) + 0.1, at.z)
		_stand_at(_use_spot)
		v.player_actor.face_yaw = -PI * 0.5
		v.player_ctrl.cam_yaw = v.player_actor.face_yaw + PI       # and his eyes with him: the key goes by the look
		await u.physics(8)
		_look0 = [v.player_actor.face_yaw, v.player_ctrl.cam_yaw, v.player_ctrl.cam_pitch]
		if not v.key_use().is_empty():
			await _try("interact", _press_action(&"interact"))
			if not (await _try("interact", _press_action(&"interact"))).is_empty():
				return true
	return false


func _try(aid: String, press: Callable) -> Array:
	await _ready_for(aid)
	var out := await _changes(press, int(HOLD.get(aid, 4)))
	if aid == "sprint":
		_walk_on(false)
	return out


## "" when the press does what the action does; else what it did instead. The world lives on meanwhile (a line about
## the weather), so a difference is looked at again before it counts.
func _differs(aid: String, press: Callable, want: Array) -> String:
	var got: Array = []
	for _i in 3:
		got = await _try(aid, press)
		if got == want:
			return ""
		want = await _try(aid, _press_action(StringName(aid)))
	return "" if got == want else "does [%s], the action does [%s]" % [", ".join(got), ", ".join(want)]


func _sweep() -> void:
	var stolen_keys: Array[String] = []
	var stolen_pads: Array[String] = []
	var unseen: Array[String] = []
	var n_keys := 0
	var n_pads := 0
	if where == "foot":
		u.ok(await _find_use_spot(), "a station of the valley gives the use key something to do")
	# Yield last: a hero who gave up fights no more under the test.
	var order := ib.actions_ordered.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a["id"]) != "yield" and String(b["id"]) == "yield")
	for rec: Dictionary in order:
		var aid := String(rec["id"])
		if not bool(rec["remappable"]) or not ("world" in (rec["contexts"] as Array)) or String(rec["group"]) == "debug":
			continue
		if aid == "quick_load":
			continue            # it takes the world away under the test; test_pad_first_hour loads by key and pad
		var want := await _try(aid, _press_action(StringName(aid)))
		# The town speaks its own lines meanwhile: one that shows by chance is not the action's, so look again.
		for _i in 3:
			if want != ["line"]:
				break
			want = await _try(aid, _press_action(StringName(aid)))
		for _i in 2:                 # an order's line may wait for the line before it: seen in one of three presses it does something
			if not want.is_empty():
				break
			await u.physics(60)
			want = await _try(aid, _press_action(StringName(aid)))
		if want.is_empty():
			unseen.append(aid)
		for tok: String in (rec["default_keys"] as Array):
			n_keys += 1
			var bad := await _differs(aid, _press_key(tok), want)
			if bad != "":
				stolen_keys.append("%s (%s) %s" % [aid, tok, bad])
				print("    KEY %s %s" % [aid, stolen_keys[-1]])
		if rec["gamepad"] != null:
			n_pads += 1
			var badp := await _differs(aid, _press_pad(String(rec["gamepad"])), want)
			if badp != "":
				stolen_pads.append("%s (%s) %s" % [aid, String(rec["gamepad"]), badp])
				print("    PAD %s" % stolen_pads[-1])
		print("    %s: %s" % [aid, ", ".join(want)])
	u.ok(stolen_keys.is_empty() and n_keys >= 60, "KR1 each of %d default keys does what its own action does (%s)" % [n_keys, "; ".join(stolen_keys)])
	u.ok(stolen_pads.is_empty() and n_pads >= 60, "KR2 each of %d pad routes does what its own action does (%s)" % [n_pads, "; ".join(stolen_pads)])
	var left: Array[String] = []
	var here: Dictionary = {"foot": {}, "dungeon": BELOW, "saddle": SADDLE}[where]
	for aid: String in unseen:
		if here.has(aid):
			continue
		if not (NO_HANDLER.has(aid) or SITUATION.has(aid)):
			left.append(aid)
	for aid: String in NO_HANDLER.keys() + here.keys():
		if not (aid in unseen):
			left.append("%s is answered now: take it off the list" % aid)
	u.ok(left.is_empty(), "KR3 every other action does something of its own; unseen, with a reason: %s (%s)" % [", ".join(unseen), ", ".join(left)])


func _planted() -> void:
	var tok := String((ib.get_action_def("spell_radial")["default_keys"] as Array)[0])
	InputMap.action_add_event(&"debug_freecam_toggle", InputBinder.key_token_to_event(tok))
	var want := await _try("spell_radial", _press_action(&"spell_radial"))
	var bad := await _differs("spell_radial", _press_key(tok), want)
	u.ok("photo mode" in bad, "KR4 planted: photo mode on the next-spell key is caught (%s)" % bad)
	await _rest()


## KR5: a file from before photo mode had a key of its own, whose player already uses that key for something else.
func _saved_keys(tmp: String) -> void:
	var dir := tmp.path_join("older")
	DirAccess.make_dir_recursive_absolute(dir)
	var fresh := InputBinder.new(true, "", dir)
	fresh.active_input_map_slot = -1
	var photo := fresh.get_action_def("debug_freecam_toggle")
	var key := String((photo["default_keys"] as Array)[0])
	var pad := String(photo["gamepad"])
	var f := FileAccess.open(dir.path_join("bindings_0.cfg"), FileAccess.WRITE)
	f.store_string("[meta]\n\npad_layout=2\n\n[keys]\n\njump=[\"%s\"]\nspell_radial=[\"KEY_X\"]\nsit=[\"KEY_TAB\"]\n\n[gamepad]\n\njump=\"%s\"\nspell_radial=\"JOY_BUTTON_DPAD_RIGHT\"\nsit=\"\"\n" % [key, pad])
	f.close()
	fresh.load_slot(0)
	var after := fresh.get_effective_binding(0, "debug_freecam_toggle")
	u.ok(fresh.get_effective_binding(0, "jump") == {"keys": [key], "gamepad": pad} and fresh.get_effective_binding(0, "spell_radial")["keys"] == ["KEY_X"]
		and fresh.get_effective_binding(0, "sit")["keys"] == ["KEY_TAB"] and (after["keys"] as Array).is_empty() and after["gamepad"] == null,
		"KR5 a saved file keeps its own keys; the new default gives way to them (photo mode: %s)" % str(after))
	u.ok(Common.clashes(fresh, 0).is_empty(), "KR5 no clash after loading it (%s)" % ", ".join(Common.clashes(fresh, 0)))
	var other := InputBinder.new(true, "", dir)
	other.active_input_map_slot = -1
	other.load_slot(1)
	u.ok(other.is_default_binding(1, "debug_freecam_toggle"), "KR5 slot 1 has the default")
