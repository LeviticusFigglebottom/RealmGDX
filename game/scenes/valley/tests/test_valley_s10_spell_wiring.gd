extends SceneTree
## Slice gate S10's three valley items (docs/RELEASE_BUILD.md section 0.4), checked in the live Living Valley:
##   V1  the touch spell is bound: with the staff in hand, a key event of `cast_touch` (its default from
##       data/input/actions.json, Caps Lock since ws6b, not H) reaches the valley's caster for the local slot; the hints
##       key (H, debug_toggle_hints) casts nothing; without the staff the touch key casts nothing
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

	# V1: the touch key
	var sp := lv._valley_spells()
	var heard: Array = []
	sp.cast_submitted.connect(func(ps_: int, _r: Dictionary) -> void: heard.append(["cast", ps_]))
	sp.cast_refused.connect(func(ps_: int, _s: String, why: String) -> void: heard.append(["refused", ps_, why]))
	var touch := _key_event(&"cast_touch")
	var hints := _key_event(&"debug_toggle_hints")
	if hints == null:
		hints = _hints_event()
	_ok(touch != null and touch.keycode != KEY_H and touch.physical_keycode != KEY_H,
		"V1 cast_touch has a key of its own in the input map (%s), not H" % (OS.get_keycode_string(touch.keycode if touch.keycode != KEY_NONE else touch.physical_keycode) if touch != null else "none"))
	lv.action_select_weapon_slot(1)                 # the sword: no staff in hand
	await physics_frame
	if touch != null:
		lv._unhandled_input(touch)
	await physics_frame
	var without := heard.size()
	var st := lv.action_select_weapon_slot(4)       # the staff
	await physics_frame
	lv.action_select_spell(0)                       # Flame
	heard.clear()
	lv._unhandled_input(hints)
	await physics_frame
	var after_hints := heard.size()
	if touch != null:
		lv._unhandled_input(touch)
	for _i in 3:
		await physics_frame
	var mine := heard.filter(func(h: Array) -> bool: return int(h[1]) == lv.local_slot)
	_ok(String(st.get("archetype", "")) == "spell_staff" and without == 0 and after_hints == 0 and mine.size() == 1,
		"V1 the touch key casts for slot %d with the staff in hand (%s); none without it (%d), none from H (%d)" % [lv.local_slot, str(heard), without, after_hints])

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
