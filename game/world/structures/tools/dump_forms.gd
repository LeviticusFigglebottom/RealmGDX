extends SceneTree
## Writes forms as raw voxels for tools/form_sheet.py, which draws them without a graphics card (docs/cloud/dg/THINGS.md).
## godot --headless --path game --script res://world/structures/tools/dump_forms.gd -- out=<dir> [kinds=a,b] [seeds=1,2] [wealth=1]


func _initialize() -> void:
	var arg := {"out": "", "kinds": "", "seeds": "101", "wealth": "1", "shut": "", "foot": "0"}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			arg[kv[0]] = kv[1]
	var kinds: Array = Array(String(arg["kinds"]).split(",", false)) if arg["kinds"] != "" else CultureForms.THING_SIZES.keys()
	for t: Variant in kinds:
		for s in String(arg["seeds"]).split(","):
			var g := CultureForms.grow(StringName(t), int(s), {"wealth": int(arg["wealth"]), "shut": arg["shut"] != "", "foot": int(arg["foot"])})
			var v: VoxelVolume = g["vol"]
			var sz := v.get_size()
			var pal := VoxelPalette.new(&"cottage")
			var cols := {}
			for id in range(1, 255):
				cols[str(id)] = pal.color_of(id).linear_to_srgb().to_html(false)
			var glow: Array = []
			for grp: StringName in [&"ember", &"lamp", &"pane"]:
				glow.append_array(pal.groups[grp])
			var base := "%s/%s_%s" % [arg["out"], t, s]
			FileAccess.open(base + ".vox", FileAccess.WRITE).store_buffer(v.get_data())
			FileAccess.open(base + ".json", FileAccess.WRITE).store_string(JSON.stringify({"size": [sz.x, sz.y, sz.z], "colors": cols, "glow": glow, "meta": g["meta"]}))
	quit()
