extends SceneTree
## Slice gate S10's three valley items (docs/RELEASE_BUILD.md section 0.4), checked in the live Living Valley:
##   V1  one cast, no separate touch key (Stage 3): with the staff in hand the cast key (cast_bolt) reaches the
##       valley's caster for the local slot; it is the touch form when the crosshair rests on something within reach
##       (looking down at the ground) and the bolt when it does not (looking out level); without the staff it casts
##       nothing; H casts nothing; there is no cast_touch action and no hints toggle
##   V2  the witness sink is bound: ValleySpellCaster.deed_sink is the valley's deed presenter (on_matter_deed), so a
##       fire deed reaches ValleyDeeds' witnesses (test_valley_spell_deed checks what the sink is handed)
##   V3  one drawable per live site: with an overworld, the caster has its ValleySiteDraw bound (the hide and restore
##       themselves are test_valley_site_draw's; headless builds no overworld, so this reads the binding rule)
## godot --headless --path game --script res://scenes/valley/tests/test_valley_s10_spell_wiring.gd

const VALLEY_SCENE := "res://scenes/valley/living_valley.tscn"

var fails := 0
var passes := 0
var _tmp_dirs: Array[String] = []


func _ok(c: bool, what: String) -> void:
	print(("  [PASS] " if c else "  [FAIL] ") + what)
	if c:
		passes += 1
	else:
		fails += 1


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	create_timer(900.0).timeout.connect(func() -> void:
		print("FAIL watchdog: the test ran past 900 s")
		quit(2))
	_run.call_deferred()


func _tmp(tag: String) -> String:
	var p := OS.get_user_data_dir().path_join("s10_wiring_" + tag)
	DirAccess.make_dir_recursive_absolute(p)
	_tmp_dirs.append(p)
	return p


func _key_event(action: StringName) -> InputEventKey:
	for ev: InputEvent in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var k := (ev as InputEventKey).duplicate() as InputEventKey
			k.pressed = true
			k.echo = false
			return k
	return null


func _hints_event() -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = KEY_H
	k.physical_keycode = KEY_H
	k.pressed = true
	return k


## spell_touch_wanted() once it reads `want` for five drawn frames running, or as it reads after 120.
func _touch_wanted_becomes(lv: LivingValley, want: bool) -> bool:
	var held := 0
	for _i in 120:
		await process_frame
		await physics_frame
		held = held + 1 if lv.spell_touch_wanted() == want else 0
		if held >= 5:
			break
	return lv.spell_touch_wanted()


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	var ps: PackedScene = ResourceLoader.load(VALLEY_SCENE)
	var lv: LivingValley = ps.instantiate() as LivingValley
	lv.valley_seed = 1
	lv.autosave_root = _tmp("saves")
	lv.prefs_dir = _tmp("prefs")
	lv.enable_autosave = false
	lv.quick_save_base = _tmp("quick").path_join("quick.rlmsav")
	root.add_child(lv)
	for _i in 8:
		await physics_frame
	_ok(lv.world != null and lv.player_actor != null, "the valley is up")

	# V1: one cast
	var sp := lv._valley_spells()
	var heard: Array = []
	sp.cast_submitted.connect(func(ps_: int, _r: Dictionary) -> void: heard.append(["cast", ps_]))
	sp.cast_refused.connect(func(ps_: int, _s: String, why: String) -> void: heard.append(["refused", ps_, why]))
	var cast_ev := _key_event(&"cast_bolt")
	_ok(cast_ev != null and not InputMap.has_action(&"cast_touch") and not InputMap.has_action(&"debug_toggle_hints"),
		"V1 one cast key (%s); no cast_touch action and no hints toggle" % (OS.get_keycode_string(cast_ev.physical_keycode if cast_ev.physical_keycode != KEY_NONE else cast_ev.keycode) if cast_ev != null else "none"))
	TestArms.give(lv)
	lv.action_select_weapon_slot(1)                 # the sword: no staff in hand
	await physics_frame
	if cast_ev != null:
		lv._unhandled_input(cast_ev)
	await physics_frame
	var without := heard.size()
	var st := lv.action_select_weapon_slot(4)       # the staff
	await physics_frame
	lv.action_select_spell(0)                       # Flame
	heard.clear()
	lv._unhandled_input(_hints_event())
	await physics_frame
	var after_h := heard.size()
	if cast_ev != null:
		lv._unhandled_input(cast_ev)
	var gesture := lv.player_actor.fsm.is_attack()     # the body makes the gesture; the spell leaves as it lands
	for _i in 60:
		await physics_frame
		if not heard.is_empty():
			break
	_ok(gesture, "V1 the cast key moves the body, not only the spell")
	var mine := heard.filter(func(h: Array) -> bool: return int(h[1]) == lv.local_slot)
	_ok(String(st.get("archetype", "")) == "spell_staff" and without == 0 and after_h == 0 and mine.size() == 1,
		"V1 the cast key casts for slot %d with the staff in hand (%s); none without it (%d), none from H (%d)" % [lv.local_slot, str(heard), without, after_h])
	var pc = lv.player_ctrl
	# The lens follows cam_pitch on drawn frames, not physics ones: on a busy machine two physics frames could pass before it
	# had turned (1 run in 3 failed, 2026-12-21). Each look is given up to two seconds of drawn frames to arrive.
	pc.cam_pitch = -1.45                             # looking down at the ground at the hero's feet
	var down := await _touch_wanted_becomes(lv, true)
	pc.cam_pitch = 0.05                              # looking out over the valley
	var level := await _touch_wanted_becomes(lv, false)
	_ok(down and not level, "V1 the cast is the touch form at what is within reach (down: %s) and the bolt further off (level: %s)" % [down, level])

	# V2: the witness sink
	var sink: Callable = sp.deed_sink
	_ok(sink.is_valid() and sink.get_method() == &"on_matter_deed" and sink.get_object() == lv._deeds_presenter(),
		"V2 the caster's deed_sink is the valley's deed presenter (%s.%s)" % [sink.get_object(), sink.get_method() if sink.is_valid() else &""])

	# V3: the site draw binding
	var draw := sp.get_node_or_null(^"ValleySiteDraw")
	var has_ow := lv.world.overworld != null
	_ok((draw != null) == has_ow, "V3 a ValleySiteDraw is bound exactly when there is an overworld to hide sites in (overworld %s, draw %s)" % [has_ow, draw != null])

	root.remove_child(lv)
	lv.free()
	await process_frame
	OS.set_environment("REALM_REGION", "")
	for d in _tmp_dirs:
		OS.move_to_trash(d)
	print("SUMMARY: %d/%d PASS, %d FAIL" % [passes, passes + fails, fails])
	quit(0 if fails == 0 else 1)
