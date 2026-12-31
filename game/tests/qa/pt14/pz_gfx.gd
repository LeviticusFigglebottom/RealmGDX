extends "res://tests/qa/pt14/pz_things.gd"
## QA, the lead's letter of 30 December: whoever never touched the graphics setting gets High. A profile that has nothing in it:
##   1  the title, its Settings page (Display), the valley and the pause menu's Settings page name one quality, and it is High
##   2  he picks Low, then Ultra, on the pause menu's page: the valley takes it at once; on a new start the title, the page and the valley keep it
##   3  the stored draw distance alone changes (by its slider where there is one, and written as it stands in his file): the quality stays
##   4  a settings file from before the quality had a value of its own: Low (128) stays Low, Ultra (384) Ultra, the untouched 192 is High
## No picture and no video memory here (headless): "Medium under 6 GB" is not tried. The preset's own numbers are printed beside its name.
const GQ := preload("res://polish/graphics_quality.gd")
const SW := preload("res://ui/settings_window.gd")
const FL := preload("res://tests/slice_ws2/test_flagon_door.gd")
var bad := 0


func say(ok: bool, t: String) -> void:
	bad += int(not ok)
	print("[gfx] %s %s" % ["ok  " if ok else "RED ", t])


func opt() -> OptionButton:
	for b: Node in root.find_children("GraphicsOption_quality", "OptionButton", true, false):
		if (b as OptionButton).is_visible_in_tree():
			return b
	return null


func shown() -> String:
	var ob := opt()
	return ob.get_item_text(ob.selected) if ob != null and ob.selected >= 0 else "(no row)"


func numbers() -> String:
	var c: Dictionary = GQ.PRESETS[GQ.current_preset]
	return "%s (plants %s, corners %s, mist %s, sun shadow %s m)" % [GQ.get_current_preset_name(), c.get("foliage_density_scale"), c.get("ssao_enabled"), c.get("volumetric_fog_enabled"), c.get("directional_shadow_max_distance", c.get("shadow_max_distance", "?"))]


## A new start on the same profile, as far as the title: what it and its Settings page say.
func title(tmp: String, tag: String) -> Array:
	GQ.current_preset = GQ.HIGH                                  # HARNESS: what a program started anew has
	var la: RealmLauncher = FL.make_launcher(self, tmp, tag)
	for _i in 8:
		await process_frame
	var m := la.menu_node
	var says := String(m.graphics_settings.get("quality", "?"))
	(m.find_child("SettingsButton", true, false) as Button).pressed.emit()
	for _i in 10:
		await process_frame
	m.select_settings_tab("display")
	for _i in 6:
		await process_frame
	var out := [says, shown(), GQ.get_current_preset_name()]
	la.queue_free()
	for _i in 10:
		await process_frame
	return out


func page() -> void:
	for _t in 3:
		await p.key("ESC")
		await p.idle(0.8)
		var b := root.find_child("SettingsMenuButton", true, false) as Button
		if b != null and b.is_visible_in_tree():
			b.pressed.emit()
			break
	await p.idle(1.0)
	for n: Node in root.find_children("*", "Control", true, false):
		if is_instance_of(n, SW) and (n as Control).is_visible_in_tree():
			n.call(&"select_tab", "display")
	await p.idle(0.5)


func shut() -> void:
	for _t in 4:
		if p.panel() == "":
			break
		await p.key("ESC")
		await p.idle(0.6)


func pick(name_: String) -> bool:
	var ob := opt()
	if ob == null:
		return false
	for i in ob.item_count:
		if ob.get_item_text(i) == name_:
			ob.select(i)
			ob.item_selected.emit(i)
			await p.idle(1.0)
			return true
	return false


func draw_to(v_: float) -> bool:
	for n: Node in root.find_children("*", "Control", true, false):
		if is_instance_of(n, SW) and (n as Control).is_visible_in_tree():
			for r: Node in n.find_children("*", "Range", true, false):
				var q := r.get_parent()
				while q != null and q != n and not String(q.name).contains("render_distance"):
					q = q.get_parent()
				if q != null and q != n:
					print("[gfx]      the draw distance stands at %s" % (r as Range).value)
					(r as Range).value = v_
					await p.idle(1.0)
					return true
	return false


func old_files(dir: String, dist: int) -> int:
	var n := 0
	for f: String in DirAccess.get_files_at(dir):
		var cf := ConfigFile.new()
		if cf.load(dir.path_join(f)) != OK or not cf.has_section_key("prefs", "display.render_distance"):
			continue
		cf.set_value("prefs", "display.render_distance", dist)
		if cf.has_section_key("prefs", "graphics.quality"):
			cf.erase_section_key("prefs", "graphics.quality")
		cf.save(dir.path_join(f))
		n += 1
	return n


func _run() -> void:
	what = "gfx"
	var tmp := OS.get_user_data_dir().path_join("qa3_fresh")
	DirAccess.make_dir_recursive_absolute(tmp)
	var t0: Array = await title(tmp, "fresh")
	say(t0 == ["High", "High", "High"], "1 a fresh profile at the title: the menu goes by %s, its page shows %s, drawn with %s" % t0)
	p = PT.new(self, "gfx")
	GQ.current_preset = GQ.HIGH                                  # HARNESS: a program started anew
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.close_all()
	say(GQ.get_current_preset_name() == "High", "1 a fresh profile in the valley: %s" % numbers())
	await page()
	say(shown() == "High", "1 the pause menu's page shows %s" % shown())
	var store: String = OS.get_user_data_dir().path_join("qa3_gfx")
	for q: String in ["Low", "Ultra"]:
		if opt() == null:
			await page()
		var did := await pick(q)
		say(did and GQ.get_current_preset_name() == q, "2 he picks %s on that page (%s): the valley has %s" % [q, did, numbers()])
	await shut()
	(p.v.prefs_store as Object).call(&"save_slot", p.v.local_slot)    # as closing the page does, if it did not
	(p.j.launcher as Node).queue_free()
	for _i in 60:
		await process_frame
	var t1: Array = await title(store, "gfx")
	say(t1 == ["Ultra", "Ultra", "Ultra"], "2 a new start after Ultra: the menu %s, its page %s, drawn with %s" % t1)
	p = PT.new(self, "gfx")
	GQ.current_preset = GQ.HIGH
	if not await p.boot_clicks("sandbox", 1):
		quit(1)
		return
	await p.idle(3.0)
	await p.close_all()
	say(GQ.get_current_preset_name() == "Ultra", "2 and in the valley: %s" % numbers())
	await page()
	var had := shown()
	var moved := await draw_to(128.0)
	(p.v.prefs_store as Object).call(&"set_pref", p.v.local_slot, "display.render_distance", 128)      # HARNESS (the slider is hidden on newer builds)
	await p.idle(1.0)
	say(shown() == had and GQ.get_current_preset_name() == had, "3 the draw distance alone set to 128 (%s): the page shows %s, the valley has %s" % [moved, shown(), GQ.get_current_preset_name()])
	await shut()
	(p.v.prefs_store as Object).call(&"save_slot", p.v.local_slot)
	(p.j.launcher as Node).queue_free()
	for _i in 60:
		await process_frame
	var t2: Array = await title(store, "gfx")
	say(t2 == [had, had, had], "3 a new start after it: the menu %s, its page %s, drawn with %s" % t2)
	for row: Array in [[128, "Low"], [384, "Ultra"], [192, "High"]]:
		var n := old_files(store.path_join("gfx_prefs"), int(row[0]))
		var t4: Array = await title(store, "gfx")
		say(n > 0 and t4 == [row[1], row[1], row[1]], "4 a file from before with the distance %d (%d files): the menu %s, its page %s, drawn with %s" % ([row[0], n] + t4))
	print("[gfx] red %d; errors %d %s" % [bad, p.trap.count, str(p.trap.lines).left(1200)])
	quit(0)
