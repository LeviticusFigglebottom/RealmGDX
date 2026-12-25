extends SceneTree
## The atlas opens at once: its sheet is drawn on a worker (AtlasCompassOverlay._ask_sheet), blank parchment lies there meanwhile.
##   A1  opening costs the frame far less than drawing the sheet does, and a parchment is up already
##   A2  the sheet that comes is, byte for byte, the one drawn straight
##   A3  a pin set while a sheet is being drawn is on the sheet that ends up there; asking again for the same sheet draws nothing
##   A4  closing the atlas with a sheet still being drawn harms nothing
##   godot --headless --path game --script res://tests/ui_review/test_atlas_sheet.gd

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _straight(sim: CartographySim, ov: AtlasCompassOverlay) -> Image:
	return sim.render_fog_map_image(0, AtlasCompassOverlay.MAP_IMG_W, AtlasCompassOverlay.MAP_IMG_H, {"draw_roads": true, "draw_pins": true, "draw_sight_ring": true,
		"draw_compass": true, "draw_filigree": false, "window": ov.get("_window")})


func _run() -> void:
	var sim := CartographySim.new(7)
	sim.join_slot(0, 1001, "Surveyor", 150, "hearthfolk")
	var ov := AtlasCompassOverlay.new(sim, null, 0)
	root.add_child(ov)
	await process_frame
	ov.get_map_image()
	var t0 := Time.get_ticks_usec()
	var img := _straight(sim, ov)
	var draw_ms := (Time.get_ticks_usec() - t0) / 1000.0
	_ok("A2", ov.get_map_image().get_data() == img.get_data(), "the worker's sheet is the one drawn straight")
	ov.queue_free()
	await process_frame
	var ov2 := AtlasCompassOverlay.new(sim, null, 0)
	root.add_child(ov2)
	t0 = Time.get_ticks_usec()
	ov2.refresh()
	var open_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var up: bool = ov2.get("_map_texture") != null and int(ov2.get("_sheet_task")) >= 0
	_ok("A1", up and open_ms < draw_ms * 0.25, "asking for the sheet costs %.0f ms, drawing it %.0f ms; parchment is up meanwhile: %s" % [open_ms, draw_ms, str(up)])
	var s := sim.get_slot_state(0)
	var pin: Dictionary = sim.place_pin(0, int(s["pos_x"]) + 1, int(s["pos_z"]) + 1, "quest", "Here")
	ov2.refresh()
	var last := ov2.get_map_image()
	var again := int(ov2.get("_sheet_task"))
	ov2.refresh()
	_ok("A3", last.get_data() == _straight(sim, ov2).get_data() and again < 0 and int(ov2.get("_sheet_task")) < 0, "the last sheet shows the pin set meanwhile (%s); the same again draws nothing" % str(pin.get("ok", pin)))
	ov2.set("_sheet_key", [])
	ov2.refresh()
	var busy := int(ov2.get("_sheet_task")) >= 0
	ov2.queue_free()
	await process_frame
	await process_frame
	_ok("A4", busy, "closed while a sheet was being drawn")
	print("ATLAS SHEET: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
