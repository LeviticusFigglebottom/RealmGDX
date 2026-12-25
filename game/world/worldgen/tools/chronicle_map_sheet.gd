extends SceneTree
## Headless picture of Chronicle's world (worldgen lane audit, docs/prod/worldgen/AUDIT.md): for each preset and
## seed, the political map at year 0 and after `years`, side by side, with settlements drawn by tier.
## Use: gdrun.sh -- bash -c '"$GODOT" --headless --path game --script res://world/worldgen/tools/chronicle_map_sheet.gd
##        -- out=<dir> presets=old_empire,free_cities seeds=1,2 years=100 mode=0 scale=3 [set=key=value;key=value]'
## mode: 0 political, 1 terrain, 2 provinces (Chronicle.render_map). Writes <dir>/<preset>_s<seed>_m<mode>.png only.

const TIER_R := [2, 3, 4, 6, 8]


func _init() -> void:
	var args := {}
	for a: String in OS.get_cmdline_user_args():
		var k := a.split("=", true, 1)
		if k.size() == 2:
			args[k[0]] = k[1]
	var out := String(args.get("out", "user://maps"))
	var presets := String(args.get("presets", "old_empire")).split(",")
	var seeds := String(args.get("seeds", "1")).split(",")
	var years := int(args.get("years", "100"))
	var mode := int(args.get("mode", "0"))
	var scale := int(args.get("scale", "3"))
	var sets := {}
	for kv: String in String(args.get("set", "")).split(";", false):
		var p := kv.split("=", true, 1)
		if p.size() == 2:
			sets[p[0]] = p[1]
	DirAccess.make_dir_recursive_absolute(out)
	for preset: String in presets:
		for s: String in seeds:
			var ch: Object = ClassDB.instantiate("Chronicle")
			ch.set_threads(4)
			var ok: bool = bool(ch.create_with(DataRoot.preset_path(preset), int(s), DataRoot.schema_path(), sets)) if not sets.is_empty() \
					else bool(ch.create(DataRoot.preset_path(preset), int(s), DataRoot.schema_path()))
			if not ok:
				print("MAP fail %s s%s: %s" % [preset, s, String(ch.get_error())])
				continue
			var a := _frame(ch, mode, scale)
			ch.run_years(years)
			var b := _frame(ch, mode, scale)
			var sheet := Image.create(a.get_width() * 2 + 8, a.get_height(), false, Image.FORMAT_RGB8)
			sheet.fill(Color(0.1, 0.1, 0.1))
			sheet.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
			sheet.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width() + 8, 0))
			var path := out.path_join("%s_s%s_m%d.png" % [preset, s, mode])
			sheet.save_png(path)
			var tiers := {}
			for st: Variant in ch.get_settlements():
				var t := int((st as Dictionary).get("tier", 0))
				tiers[t] = int(tiers.get(t, 0)) + 1
			print("MAP %s s%s realms=%d settlements=%d tiers=%s -> %s" % [preset, s, (ch.get_realms() as Array).size(),
					(ch.get_settlements() as Array).size(), str(tiers), path])
	quit(0)


func _frame(ch: Object, mode: int, scale: int) -> Image:
	var img: Image = ch.render_map(mode)
	img.convert(Image.FORMAT_RGB8)
	img.resize(img.get_width() * scale, img.get_height() * scale, Image.INTERPOLATE_NEAREST)
	var cell := float(ch.cell_vox())
	for st: Variant in ch.get_settlements():
		var d: Dictionary = st
		var cx := int(float(d.get("x", 0)) / cell * scale)
		var cz := int(float(d.get("z", 0)) / cell * scale)
		var r: int = TIER_R[clampi(int(d.get("tier", 0)), 0, 4)] * maxi(1, scale / 2)
		for dz in range(-r - 1, r + 2):
			for dx in range(-r - 1, r + 2):
				var px := cx + dx
				var pz := cz + dz
				if px < 0 or pz < 0 or px >= img.get_width() or pz >= img.get_height():
					continue
				var d2 := dx * dx + dz * dz
				if d2 <= r * r:
					img.set_pixel(px, pz, Color(0.95, 0.92, 0.85))
				elif d2 <= (r + 1) * (r + 1):
					img.set_pixel(px, pz, Color(0.05, 0.05, 0.05))
	return img
