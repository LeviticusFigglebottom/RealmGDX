extends SceneTree
## Burnt houses in the walked valley (TownMarks, ValleyTownMarks, HouseState), headless with the town's craft built.
##   VT1  the house's body: burnt keeps its charred frame and blackened lower walls, has lost its roof and part of its
##        rafters; the half-raised one has new timber, poles outside and no roof; the same seed gives the same voxels
##   VT2  a house without a state is byte for byte what it was (planted: with one it is not)
##   VT3  a mark redraws that house alone in the town chunk, its lamps out; when it stands again the chunk is as built
##   VT4  a new world from the record draws the burnt house at once
##   VT5  no slice of the swap holds the main thread longer than 33 ms (printed; a loaded PC is not a failure)
## godot --headless --path game --script res://scenes/valley/tests/test_valley_town_marks.gd

var _p := 0
var _f := 0


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_go.call_deferred()


func _ok(id: String, ok: bool, what: String) -> void:
	print("  [%s] [%s] %s" % ["PASS" if ok else "FAIL", id, what])
	_p += int(ok)
	_f += int(not ok)


func _count(vol: VoxelVolume, ids: Array, from_y := 0) -> int:
	var data := vol.get_data()
	var sz := vol.get_size()
	var lut := PackedByteArray()
	lut.resize(256)
	for i: Variant in ids:
		lut[int(i)] = 1
	var n := 0
	for i in range(from_y * sz.x * sz.z, data.size()):
		n += lut[data[i]]
	return n


func _go() -> void:
	var mats: Dictionary = (M4BiomeData.profile(&"temperate_meadow", &"hearthfolk").get("materials", {}) as Dictionary).duplicate(true)
	var grow := func() -> VoxelVolume: return preload("res://world/grammar/voxel_craft.gd").new().grow_structure("cottage", 21)["vol"]
	var pal := VoxelPalette.new(&"cottage")
	var g := FireDamagePass.groups_for(mats, pal)
	var whole: VoxelVolume = grow.call()
	var h0 := FireDamagePass.voxel_hash(whole)
	var burnt: VoxelVolume = grow.call()
	var r := HouseState.apply(burnt, null, mats, &"burnt", 21)
	var burnt2: VoxelVolume = grow.call()
	HouseState.apply(burnt2, null, mats, &"burnt", 21)
	var raised: VoxelVolume = grow.call()
	var r2 := HouseState.apply(raised, null, mats, &"scaffold", 21)
	var none: VoxelVolume = grow.call()
	HouseState.apply(none, null, mats, &"", 21)
	var roof: Array = g[FireDamagePass.C_THATCH]
	var chr: Array = pal.groups[&"char"]
	var soot: Array = pal.groups[&"soot"]
	_ok("VT1", _count(whole, roof) > 500 and _count(burnt, roof) == 0 and _count(burnt, chr) > 500 and _count(burnt, soot) > 300 and int(r.get("fallen", 0)) > 50
		and _count(raised, roof) == 0 and _count(raised, pal.groups[&"freshoak"]) > 500 and int(r2.get("poles", 0)) >= 8 and FireDamagePass.voxel_hash(burnt) == FireDamagePass.voxel_hash(burnt2),
		"burnt: %d of charred frame, %d of blackened wall, %d of rafter fallen; raised: %d of new timber, %d poles" % [_count(burnt, chr), _count(burnt, soot), int(r.get("fallen", 0)), _count(raised, pal.groups[&"freshoak"]), int(r2.get("poles", 0))])
	_ok("VT2", FireDamagePass.voxel_hash(none) == h0 and FireDamagePass.voxel_hash(burnt) != h0, "no state: not a voxel changed; planted: burnt, it differs")

	var s := ValleySession.new()
	s.boot({"seed": 42, "player_slots": [0]})
	var w := await _world(s)
	var tm: ValleyTownMarks = w.town_marks
	var ow: Node = w.overworld
	var id := "cottage_nw"
	var built := str(CraftCellPatch.cell_digest(ow, ValleyWorld._VoxelOverworldT.TOWN_KEY))
	var has := tm != null and CraftCellPatch.site_index(ow, id) >= 0
	_ok("VT0", has and tm.houses().size() >= 5, "the valley keeps %d houses it can redraw" % (tm.houses().size() if tm != null else 0))
	if has:
		var town := int(w.settlement_id)
		var m := tm.marks
		m.set_burning(town, id, 90, "player", tm.tick())
		m.burnt_out(town, id, tm.tick(), 0)
		await _until(tm, id, &"burnt")
		var a: Dictionary = tm.last.get(id, {})
		var lamps := _lamps(ow, id)
		_ok("VT3", String(a.get("error", "x")) == "" and String(a.get("state", "")) == "burnt" and tm.drawn.size() == 1 and lamps <= 0.0, "%s alone is redrawn burnt, its lamps at %.2f; %s" % [id, lamps, str(a.get("timings", {}))])
		var slow := float((a.get("timings", {}) as Dictionary).get("main_max_ms", 0.0))
		print("  [INFO] [VT5] the longest main-thread slice: %.1f ms%s" % [slow, "" if slow <= 33.0 else " (over 33 ms on this run)"])
		w.queue_free()
		await process_frame
		var w2 := await _world(s)
		_ok("VT4", StringName(w2.town_marks.drawn.get(id, &"")) == &"burnt" and _lamps(w2.overworld, id) <= 0.0, "a new world from the same record has it burnt from the first frame")
		(m.towns[town].houses as Dictionary).erase(id)
		await _until(w2.town_marks, id, &"")
		_ok("VT3", String((w2.town_marks.last.get(id, {}) as Dictionary).get("error", "x")) == "" and _lamps(w2.overworld, id) > 0.0 and str(CraftCellPatch.cell_digest(w2.overworld, ValleyWorld._VoxelOverworldT.TOWN_KEY)) == built,
			"raised again the town chunk is as it was built, its lamps lit (%.2f)" % _lamps(w2.overworld, id))
		w2.queue_free()
		await process_frame
	print("SUMMARY: %d/%d PASS, %d FAIL" % [_p, _p + _f, _f])
	quit(1 if _f > 0 else 0)


func _world(s: ValleySession) -> ValleyWorld:
	var w := ValleyWorld.new()
	root.add_child(w)
	w.build_valley(s, 0, {build_visuals = true, enable_streamer = false, build_dungeon = false})
	await process_frame
	return w


func _until(tm: ValleyTownMarks, id: String, state: StringName) -> void:
	for i in 1200:
		tm.step()
		if StringName(tm.drawn.get(id, &"")) == state and tm._patch == null:
			return
		await process_frame


## The house's own lights, as a share of their built energy.
func _lamps(ow: Node, id: String) -> float:
	var d: Dictionary = ow.get(&"dress")
	var ls: Array = (d.get("lights", {}) as Dictionary).get(CraftCellPatch.site_index(ow, id), [])
	var most := 0.0
	for e: Array in ls:
		if is_instance_valid(e[0]) and (e[0] as Light3D).visible:
			most = maxf(most, (e[0] as Light3D).light_energy / maxf(0.01, float(e[1])))
	return most
