extends SceneTree
## ws6b gate (item 4): the valley's spell HUD (ValleySpellHud, docs/UI_STYLE.md) on the existing HUD orchestrator.
## Checks: it is mounted in the slot's WorldHudOrchestrator HUD root and hides with a modal (registered HUD prompt);
## it shows the selected substance and follows a select for its own player_slot only; the cast keys come from the
## input map for that slot (a rebind shows at once: no key text in code); text is upright and every ink has contrast
## >= 4.5:1 on its wash over the darkest and the brightest world; it shows only while the staff is in hand.
## Run: godot --headless --path game --script res://scenes/valley/tests/test_valley_spell_hud.gd  (exit = failures)

const _SkinLib := preload("res://ui/ui_skin.gd")
const _KeyCapT := preload("res://ui/kit/ui_keycap.gd")
const _LayoutT := preload("res://ui/kit/hud_layout.gd")
const TMP := "user://ws6b_spell_hud_test"

var checks := 0
var fails := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP))
	_clean_tmp()
	var binder := InputBinder.new(true, "", TMP)
	binder.register_defaults_to_input_map()
	var orch := WorldHudOrchestrator.new()
	orch.player_slot = 0
	orch.manage_mouse_mode = false
	root.add_child(orch)
	var caster := ValleySpellCaster.new().setup({})
	root.add_child(caster)
	var staff := [true]
	var hud := ValleySpellHud.new().bind(caster, 0, binder, func() -> bool: return bool(staff[0]))
	hud.mount_on(orch)
	_ok(orch.hud_root != null and hud.get_parent() == orch.hud_root, "the spell HUD sits in slot 0's WorldHudOrchestrator HUD root")
	hud._process(0.0)
	_ok(hud.selected_name() == "Flame" and hud.labels()[0].text.contains(ValleySpellHud.MARK) and hud.labels()[0].text.contains("Flame"),
		"it shows the selected substance, marked (\"%s\")" % hud.labels()[0].text)
	caster.select_spell(0, 1)
	_ok(hud.selected_name() == "Tide" and hud.labels()[1].text.contains(ValleySpellHud.MARK) and not hud.labels()[0].text.contains(ValleySpellHud.MARK),
		"selecting Tide for slot 0 updates it (\"%s\" | \"%s\")" % [hud.labels()[0].text, hud.labels()[1].text])
	caster.select_spell(1, 2)
	_ok(hud.selected_name() == "Tide", "a select by player slot 1 leaves slot 0's HUD alone (%s)" % hud.selected_name())
	caster.cycle_spell(0, 1)
	_ok(hud.selected_name() == "Storm", "the radial tap (cycle) shows Storm (%s)" % hud.selected_name())
	var cast_key := _key_name(binder, "attack")
	hud._process(0.0)
	_ok(cast_key != "" and hud.keys_text().contains(cast_key) and hud.keys_text().contains("Cast"),
		"the one cast input comes from slot 0's bindings: the staff's attack (\"%s\": %s)" % [hud.keys_text(), cast_key])
	_ok(not InputMap.has_action(&"cast_touch") and not InputMap.has_action(&"debug_toggle_hints"),
		"no separate touch-cast key and no hints toggle exist")
	var touch := [false]
	hud.touch_fn = func() -> bool: return bool(touch[0])
	touch[0] = true
	hud._process(0.0)
	var touch_word := hud.keys_text()
	touch[0] = false
	hud._process(0.0)
	_ok(touch_word.contains("Touch") and hud.keys_text().contains("Cast"), "the word says Touch when something is in reach, Cast otherwise (\"%s\" / \"%s\")" % [touch_word, hud.keys_text()])
	var reb := binder.rebind_keys(0, "attack", ["KEY_HOME"])          # a free key (photo mode has "-" now)
	hud._process(0.0)
	_ok(bool(reb.get("ok", false)) and hud.keys_text().contains(_KeyCapT.event_text(InputBinder.key_token_to_event("KEY_HOME"), false)) and not hud.keys_text().contains(cast_key),
		"a rebind of the attack shows at once (\"%s\")" % hud.keys_text())
	var upright := true
	for l: Label in hud.labels():
		upright = upright and is_zero_approx(l.rotation)
	_ok(upright and is_zero_approx(hud.rotation), "all its text is upright")
	var worst := 99.0
	for pr: Array in hud.contrast_pairs():
		worst = minf(worst, _SkinLib.contrast_ratio(pr[0], pr[1]))
	_ok(worst >= 4.5, "contrast of every ink on its wash, over black and over white: worst %.2f:1 >= 4.5:1" % worst)
	orch.set_dialogue_open(true)
	var hidden := not hud.visible
	orch.set_dialogue_open(false)
	_ok(hidden and hud.visible, "it hides while a dialogue is open and comes back after (a registered HUD prompt)")
	staff[0] = false
	hud._process(0.0)
	var gone := not hud._box.visible
	staff[0] = true
	hud._process(0.0)
	_ok(gone and hud._box.visible, "it shows only while the staff is in hand")
	var hud1 := ValleySpellHud.new().bind(caster, 1, binder)
	_ok(hud1.selected_name() == "Storm" and hud.selected_name() == "Storm" and int(caster.selection[1]) == 2,
		"a second slot's HUD starts from that slot's own choice (slot 1: %s)" % hud1.selected_name())
	hud1.free()
	_clean_tmp()
	root.remove_child(caster)
	caster.free()
	orch.prepare_for_teardown()
	root.remove_child(orch)
	orch.free()
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


static func _clean_tmp() -> void:
	for f: String in DirAccess.get_files_at(TMP):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TMP.path_join(f)))


static func _key_name(binder: InputBinder, action: String) -> String:
	for t: Variant in binder.get_effective_binding(0, action).get("keys", []):
		var ev := InputBinder.key_token_to_event(String(t))
		var txt := _KeyCapT.event_text(ev, false)
		if txt != "":
			return txt
	return ""


func _ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)
