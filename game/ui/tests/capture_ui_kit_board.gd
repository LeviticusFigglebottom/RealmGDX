extends SceneTree
## Windowed proof board for the four realm materials and the shared window kit (game/ui/kit).
## Run (never headless): godot --path game --script res://ui/tests/capture_ui_kit_board.gd -- out=<file.png> [res=1920x1080]

const Art := preload("res://ui/kit/ui_art.gd")
const UiWindow := preload("res://ui/kit/ui_window.gd")

var _out := "user://ui_kit_board.png"
var _res := Vector2i(1920, 1080)


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("res="):
			var p := a.substr(4).split("x")
			_res = Vector2i(int(p[0]), int(p[1]))
	call_deferred("_run")


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_position(Vector2i(0, 0))
	DisplayServer.window_set_size(_res)
	await _frames(6)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var bg := TextureRect.new()
	var grad := Gradient.new()
	grad.set_color(0, Color("#9fc0e0"))
	grad.set_color(1, Color("#6f8f52"))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_to = Vector2(0, 1)
	bg.texture = gt
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var mats := ["menu_gilt", "forge_iron", "manuscript"]
	var canvas := root.get_visible_rect().size
	for i in mats.size():
		var holder := Control.new()
		holder.position = Vector2(20 + i * (canvas.x - 40) / 3.0, 20)
		holder.size = Vector2((canvas.x - 40) / 3.0, 560)
		layer.add_child(holder)
		var p := PanelContainer.new()
		p.theme = Art.theme(mats[i])
		p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		p.position = Vector2(8, 0)
		p.size = holder.size - Vector2(16, 0)
		holder.add_child(p)
		var v := VBoxContainer.new()
		v.add_theme_constant_override(&"separation", 10)
		p.add_child(v)
		var t := Label.new()
		t.text = ["Settings", "The Forge", "The Bestiary"][i]
		t.theme_type_variation = &"TitleLabel"
		v.add_child(t)
		var s := Label.new()
		s.text = "A realm that remembers what happened in it."
		s.theme_type_variation = &"SubtitleLabel"
		v.add_child(s)
		var tabs := HBoxContainer.new()
		v.add_child(tabs)
		for j in 3:
			var tb := Button.new()
			tb.text = ["Display", "Audio", "Controls"][j]
			tb.theme_type_variation = &"TabButtonActive" if j == 0 else &"TabButton"
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tabs.add_child(tb)
		var sec := Label.new()
		sec.text = "Text size"
		sec.theme_type_variation = &"SectionLabel"
		v.add_child(sec)
		var body := Label.new()
		body.text = "Body text in menus and books. The quick brown fox jumps over the lazy dog, 0123456789."
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(300, 0)
		v.add_child(body)
		var sl := HSlider.new()
		sl.value = 60
		v.add_child(sl)
		var cb := CheckButton.new()
		cb.text = "Subtitles"
		cb.button_pressed = true
		v.add_child(cb)
		var rec := PanelContainer.new()
		rec.theme_type_variation = &"InnerRecessPanel"
		var rl := Label.new()
		rl.text = "A recessed row"
		rec.add_child(rl)
		v.add_child(rec)
		var row := HBoxContainer.new()
		v.add_child(row)
		var b1 := Button.new()
		b1.text = "Defaults"
		row.add_child(b1)
		var b2 := Button.new()
		b2.text = "Begin"
		b2.theme_type_variation = &"PrimaryButton"
		row.add_child(b2)
		var b3 := Button.new()
		b3.text = "Disabled"
		b3.disabled = true
		row.add_child(b3)
		var ch := Button.new()
		ch.text = "Resume"
		ch.theme_type_variation = &"FlatChoiceButton"
		v.add_child(ch)
	# HUD pieces
	var x := 30.0
	for n: String in ["hud_iron/crest", "hud_iron/socket_active", "hud_iron/socket", "hud_iron/icon_sword", "hud_iron/icon_shield",
			"hud_iron/icon_bow", "hud_iron/icon_staff", "hud_iron/icon_axe", "hud_iron/icon_draught", "hud_iron/lock_on",
			"hud_iron/crosshair", "hud_iron/ring", "hud_iron/flourish_gilt", "menu_gilt/medallion", "menu_gilt/wax_seal",
			"manuscript/initial", "menu_gilt/laurel"]:
		var im := Art.image(n)
		im.position = Vector2(x, 610)
		layer.add_child(im)
		x += im.size.x + 14
	var bar := Panel.new()
	bar.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/bar_track"))
	bar.position = Vector2(30, 730)
	bar.size = Vector2(260, 16)
	layer.add_child(bar)
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/caption_pill", {content = Vector4(22, 7, 22, 7)}))
	pill.position = Vector2(330, 720)
	var pl := Label.new()
	pl.text = "Merchant   Fine goods, fair weight."
	pl.theme = Art.theme("hud_iron")
	pill.add_child(pl)
	layer.add_child(pill)
	var slate := PanelContainer.new()
	slate.add_theme_stylebox_override(&"panel", Art.slice("hud_iron/slate"))
	slate.position = Vector2(760, 700)
	slate.size = Vector2(300, 150)
	layer.add_child(slate)
	var arch := Panel.new()
	arch.add_theme_stylebox_override(&"panel", Art.slice("menu_gilt/arch"))
	arch.position = Vector2(1140, 590)
	arch.size = Vector2(400, 300)  # caps only; the pause column is 400 x 836
	layer.add_child(arch)
	var cov := Panel.new()
	cov.add_theme_stylebox_override(&"panel", Art.slice("manuscript/cover"))
	cov.position = Vector2(30, 770)
	cov.size = Vector2(280, 110)
	layer.add_child(cov)
	await _frames(8)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(_out.get_base_dir())
	img.save_png(_out)
	print("kit board -> ", _out)
	quit()
