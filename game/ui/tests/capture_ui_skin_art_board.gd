extends SceneTree
## Windowed proof board for the 13 texture-art culture skins (UiSkin with art skins on).
## Run (never headless): godot --path game --script res://ui/tests/capture_ui_skin_art_board.gd -- out=<file.png> [res=1920x1080]

const SkinLib := preload("res://ui/ui_skin.gd")

const SAMPLE := {
	"neutral": ["The Realm", "A plain traveller's ledger."],
	"dark": ["The Gibbet", "Cold iron, and colder stone."],
	"hearthfolk": ["Marta of the Flagon", "Warm broth if the wind bites."],
	"fjordfolk": ["Hrolf Longoar", "The ice took two boats this year."],
	"imperial": ["Quaestor Valen", "The census is not a suggestion."],
	"clanfolk": ["Moira of the Glen", "We keep our own counsel."],
	"fenfolk": ["Reeve Aldous", "Mind the causeway after dusk."],
	"hedgefolk": ["Old Bramble", "The hedge remembers who cut it."],
	"forgefolk": ["Dvalin Deepdelver", "Good steel wants patience."],
	"wellfolk": ["Sister Ione", "Draw water, leave a coin."],
	"steppe_riders": ["Temur of the Long Grass", "A horse is half a rider's soul."],
	"canopy_kin": ["Whisper-of-Leaves", "Walk softly; the boughs listen."],
	"goblin_warren": ["Skwee", "Found it. Mine now. Yours for six."],
}

var _out := "user://ui_skin_art_board.png"
var _res := Vector2i(1920, 1080)


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("res="):
			var p := a.substr(4).split("x")
			_res = Vector2i(int(p[0]), int(p[1]))
	call_deferred("_run")


func _run() -> void:
	DisplayServer.window_set_size(_res)
	SkinLib.set_art_skins_enabled(true)
	var layer := CanvasLayer.new()
	root.add_child(layer)
	var bg := ColorRect.new()
	bg.name = "BoardBackdrop"
	bg.color = Color("#3c4a3a")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override(&"h_separation", 10)
	grid.add_theme_constant_override(&"v_separation", 10)
	grid.position = Vector2(20, 14)
	grid.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	layer.add_child(grid)
	for sid: String in SkinLib.known_skin_ids():
		var th: Theme = SkinLib.build_theme(sid, 1.0, 900)
		var pc := PanelContainer.new()
		pc.theme = th
		pc.custom_minimum_size = Vector2(302, 282)
		grid.add_child(pc)
		var v := VBoxContainer.new()
		v.add_theme_constant_override(&"separation", 5)
		pc.add_child(v)
		var sect := Label.new()
		sect.text = "%s  ·  %s" % [sid.replace("_", " "), String(th.get_meta("style_group"))]
		sect.theme_type_variation = &"SectionLabel"
		sect.uppercase = true
		v.add_child(sect)
		var t := Label.new()
		t.text = String(SAMPLE[sid][0])
		t.theme_type_variation = &"HeadingLabel"
		t.clip_text = true
		v.add_child(t)
		var b := Label.new()
		b.text = String(SAMPLE[sid][1])
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(240, 0)
		v.add_child(b)
		var well := PanelContainer.new()
		well.theme_type_variation = &"InnerRecessPanel"
		v.add_child(well)
		var wl := Label.new()
		wl.text = "Rye loaf      3 s"
		well.add_child(wl)
		var tabs := HBoxContainer.new()
		v.add_child(tabs)
		for i in 2:
			var tb := Button.new()
			tb.text = ["Wares", "Rumours"][i]
			tb.theme_type_variation = &"TabButtonActive" if i == 0 else &"TabButton"
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tabs.add_child(tb)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 8)
		v.add_child(row)
		var b1 := Button.new()
		b1.text = "Leave"
		row.add_child(b1)
		var b2 := Button.new()
		b2.text = "Trade"
		b2.theme_type_variation = &"PrimaryButton"
		row.add_child(b2)
		var pb := ProgressBar.new()
		pb.value = 62
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 12)
		v.add_child(pb)
	for i in 8:
		await process_frame
	var img := root.get_texture().get_image()
	var path := _out if not _out.begins_with("user://") else ProjectSettings.globalize_path(_out)
	img.save_png(path)
	print("skin art board -> ", path)
	quit(0)
