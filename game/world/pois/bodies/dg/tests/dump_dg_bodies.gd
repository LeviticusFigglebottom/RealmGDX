extends SceneTree
## Writes grown bodies as raw volumes for a picture made elsewhere: SPECS is a JSON list of specs (one more key each:
## "out", a file path). Header: 6 int32 (sx sy sz gy cx cz), 256 x 4 float (r g b glow), 3 float ground colour, voxels.
## Run: SPECS='[...]' godot --headless --path game --script res://world/pois/bodies/dg/tests/dump_dg_bodies.gd

const Bodies := preload("res://world/pois/bodies/dg/dg_bodies_a.gd")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for s: Dictionary in JSON.parse_string(OS.get_environment("SPECS")):
		var t0 := Time.get_ticks_msec()
		var g := Bodies.grow(s)
		var c: PoiCanvas = g["canvas"]
		var f := FileAccess.open(String(s["out"]), FileAccess.WRITE)
		for v: int in [c.sx, c.sy, c.sz, c.gy, c.cx, c.cz]:
			f.store_32(v)
		for q in 256:
			var col := c.pal.color_of(q) if q > 0 and q < c.pal._entries.size() else Color.BLACK
			f.store_float(col.r)
			f.store_float(col.g)
			f.store_float(col.b)
			f.store_float(1.0 if col.a > 1.0 or q in c.ids("lamp") or q in c.ids("ember") else 0.0)
		var gc := c.pal.color_of(c.ids("ground")[0])
		f.store_float(gc.r)
		f.store_float(gc.g)
		f.store_float(gc.b)
		f.store_buffer(c.vol.get_data())
		f.close()
		print("%s %s %s: %d ms, %d solid, %d swept, hooks %s" % [s["kind"], s["seed"], s.get("state", ""), Time.get_ticks_msec() - t0, g["solid"], g["floaters"],
			c.hooks.map(func(h: Dictionary) -> String: return "%s%s" % [h["kind"], (h["pos"] as Vector3).snapped(Vector3.ONE * 0.1)])])
	quit(0)
