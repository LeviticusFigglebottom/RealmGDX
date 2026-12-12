extends SceneTree

const HamletData := preload("res://core/hamlet_data_root.gd")

func _init() -> void:
	var data := HamletData.path("config")
	var t0 := Time.get_ticks_msec()
	var ch: Object = ClassDB.instantiate("Chronicle")
	print("chronicle ", ch != null)
	ch.set_threads(6)
	var ok: bool = ch.create(data.path_join("presets/old_empire.json"), 1, data.path_join("schema.json"))
	ch.run_years(20)
	ch.debug_ignite((3 << 56) | 4, 200, 6)
	ch.run_years(20)
	var d: Dictionary = ch.get_site_descriptor((3 << 56) | 4)
	print("create ", ok, " ", Time.get_ticks_msec() - t0, " ms, keys ", d.keys(), " buildings ", d.buildings.size())
	print(d.buildings[5])
	var pal := VoxelPalette.new(&"town")
	print("town palette entries ", pal._entries.size())
	t0 = Time.get_ticks_msec()
	var v := VoxelVolume.new()
	v.create(Vector3i(1600, 224, 1344))
	print("create volume ", Time.get_ticks_msec() - t0, " ms")
	t0 = Time.get_ticks_msec()
	for z in 1344:
		for x in 1600:
			v.fill_column(x, z, 0, 20 + (x + z) % 7, 3)
	print("fill columns ", Time.get_ticks_msec() - t0, " ms")
	t0 = Time.get_ticks_msec()
	var b := v.get_data()
	var hc := HashingContext.new()
	hc.start(HashingContext.HASH_SHA256)
	hc.update(b)
	print("hash ", hc.finish().hex_encode().substr(0, 16), " ", Time.get_ticks_msec() - t0, " ms")
	t0 = Time.get_ticks_msec()
	var n := 0
	for i in 20000000:
		n += i & 3
	print("20M loop ", Time.get_ticks_msec() - t0, " ms")
	quit()
