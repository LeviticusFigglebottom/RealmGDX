extends SceneTree
## Attribution chain (SIM_CONTRACT §10.3): every MatterSim change made by or caused by an act carries the
## act's blame slot, through every native propagation rule, and the BlameTable resolves it to the actor.
## Also: BlameTable census/recycling/serialisation, and the N-point focus set (MULTIPLAYER_READY rule 5).
## Run: godot --headless --path game --script res://matter/tests/test_attribution.gd   (exit code = failures)

var checks := 0
var fails := 0


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)


func _initialize() -> void:
	var reg := MatterRegistry.new().load_all()
	ok(reg.count() > 60 and reg.id_of("air") == 0, "registry: %d materials from base + magic + crafting + monsters, air = 0" % reg.count())
	ok(reg.has("spring_water") and reg.has("oak_wood") and reg.has("mon_hide") and reg.has("ember_motes"),
		"registry: magic (spring_water, ember_motes), crafting (oak_wood) and monster (mon_hide) rows present")
	ok(String(reg.props("iron").get("corrode_into", "")) == "rust" and is_equal_approx(float(reg.props("iron").melt), 1538.0),
		"registry: base iron patched by magic links (corrode_into rust) and crafting (melt 1538)")
	print("registry warnings (data debt): ", reg.warnings)
	_propagation(reg)
	_table()
	_focus(reg)
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


func _region(reg: MatterRegistry, size: Vector3i) -> MatterRegion:
	var pal := VoxelPalette.new()
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	vol.fill_box(Vector3i(0, 0, 0), Vector3i(size.x - 1, 3, size.z - 1), pal.groups[&"dirt"][0])
	# a wooden beam on posts, and a separate wooden crate touching its far end
	var plank: int = pal.groups[&"plank"][0]
	vol.fill_box(Vector3i(8, 4, 14), Vector3i(9, 12, 15), pal.groups[&"stone"][0])
	vol.fill_box(Vector3i(8, 13, 12), Vector3i(40, 14, 17), plank)
	vol.fill_box(Vector3i(41, 4, 10), Vector3i(48, 14, 19), plank)
	var r := MatterRegion.new()
	r.create_from_local(vol, pal, reg)
	r.settle(30)
	return r


func _hist_of(r: MatterRegion, from: Vector3i, to: Vector3i, slot: int, mat_names: Array) -> Dictionary:
	var out := {match = 0, other = 0}
	for y in range(from.y, to.y + 1):
		for z in range(from.z, to.z + 1):
			for x in range(from.x, to.x + 1):
				var c := Vector3i(x, y, z)
				if not mat_names.has(r.sim.get_material_name(r.sim.get_cell(c))):
					continue
				if r.sim.get_blame(c) == slot:
					out.match += 1
				else:
					out.other += 1
	return out


func _propagation(reg: MatterRegistry) -> void:
	var r := _region(reg, Vector3i(64, 48, 32))
	var arsonist := r.begin_act(5001, &"torch")
	ok(arsonist == 1 and int(r.blame.resolve(arsonist).actor) == 5001, "begin_act: slot 1 -> actor 5001")
	# fire: heat one end of the beam only (op stamps those cells), let it burn along the beam into the crate
	r.add_heat(arsonist, r.cell_to_world(Vector3(10, 14, 15)), 3.0, 600.0)
	var started := r.blame.slots.size()
	for k in 900:
		r.step_once()
	var beam := _hist_of(r, Vector3i(8, 4, 10), Vector3i(48, 30, 19), arsonist, ["ash", "fire", "smoke", "char"])
	ok(beam.match > 50 and beam.match > beam.other * 4, "ignition + flame/smoke spawn: burned products far from the heat carry the slot (%d vs %d)" % [beam.match, beam.other])
	for k in 900:
		if _hist_of(r, Vector3i(41, 4, 10), Vector3i(48, 14, 19), arsonist, ["ash", "fire", "char"]).match > 20:
			break
		r.step_once()
	var crate := _hist_of(r, Vector3i(41, 4, 10), Vector3i(48, 14, 19), arsonist, ["ash", "fire", "char"])
	var cw := _hist_of(r, Vector3i(41, 4, 10), Vector3i(48, 14, 19), arsonist, ["wood"])
	print("  crate: burned ", crate, " wood left ", cw, " tick ", r.tick)
	ok(crate.match > 0, "ignition copies the igniter: the crate the beam set alight burned in the arsonist's name (%d cells)" % crate.match)
	# water: paint in the air (slot 2) -> it falls (move swaps blame) and soaks the dirt (absorb copies blame)
	var tide := r.begin_act(5002, &"spell.water")
	r.paint(tide, r.cell_to_world(Vector3(20, 30, 24)), 4.0, "spring_water")
	for k in 240:
		r.step_once()
	var water := _hist_of(r, Vector3i(0, 0, 0), Vector3i(63, 47, 31), tide, ["spring_water"])
	ok(water.match > 0 and water.other == 0, "move: fallen water keeps its slot (%d cells, %d other)" % [water.match, water.other])
	var soaked := 0
	for z in range(18, 31):
		for x in range(12, 30):
			for y in range(1, 5):
				var p: Dictionary = r.sim.probe(Vector3i(x, y, z))
				if float(p.soak) > 0.0 and r.sim.get_blame(Vector3i(x, y, z)) == tide:
					soaked += 1
	ok(soaked > 0, "absorb/wick: soaked dirt carries the Tide slot (%d cells)" % soaked)
	# charge: a discharge into the puddle -> energized cells take the striker's slot
	var storm := r.begin_act(5003, &"spell.charge")
	r.discharge(storm, r.cell_to_world(Vector3(20, 5, 24)), 200.0, 0.2)
	r.step_once()
	var hit := 0
	for z in range(14, 31):
		for x in range(10, 31):
			for y in range(1, 8):
				var c := Vector3i(x, y, z)
				if r.sim.get_charge(c) > 0 and r.sim.get_blame(c) == storm:
					hit += 1
	ok(hit > 0, "charge flood: energized cells carry the striker's slot (%d)" % hit)
	ok(int(r.blame.resolve(storm).actor) == 5003 and r.blame_at(r.cell_to_world(Vector3(20, 4, 24))).actor in [5002, 5003],
		"blame_at resolves world points to actors")
	r.census()
	ok(int(r.blame.slots[arsonist].live_cells) > 0 and int(r.blame.slots[tide].live_cells) > 0, "census counts live cells per slot")
	print("  slots: ", r.blame.slots, " started with ", started)


func _table() -> void:
	var t := BlameTable.new()
	for k in 254:
		t.acquire(100 + (k % 7), &"x", k)
	ok(t.live_count() == 254, "254 live slots")
	var hist := PackedInt32Array()
	hist.resize(256)
	hist.fill(1)
	t.census(hist)    # everyone has cells
	var s := t.acquire(999, &"late", 1000)
	ok(s >= 1 and s <= 254 and t.evictions == 1 and int(t.slots[s].generation) == 2, "full table recycles a slot (slot %d, generation %d)" % [s, t.slots[s].generation])
	ok(int(t.slots[s].actor) == 999, "the recycled slot now names the new actor only")
	var b := t.encode()
	var t2 := BlameTable.new()
	t2.decode(b)
	ok(t2.slots.size() == t.slots.size() and int(t2.slots[s].actor) == 999, "encode/decode round trip")
	var t3 := BlameTable.new()
	t3.apply_delta(t.encode_delta())
	t.acquire(1234, &"y", 2000) if t.live_count() < 254 else null
	hist.fill(0)
	t.census(hist)
	var d := t.encode_delta()
	t3.apply_delta(d)
	ok(t3.slots.size() == t.slots.size(), "delta encoder: snapshot + delta reproduces the table (%d == %d)" % [t3.slots.size(), t.slots.size()])


func _focus(reg: MatterRegistry) -> void:
	var r := _region(reg, Vector3i(160, 32, 32))
	var a := r.cell_to_world(Vector3(12, 8, 16))
	var b := r.cell_to_world(Vector3(148, 8, 16))
	r.set_focus_points([a], 1.0)
	r.sim.add_heat(Vector3(12, 8, 16), 2, 1.0)
	r.sim.add_heat(Vector3(148, 8, 16), 2, 1.0)
	r.sim.add_heat(Vector3(80, 8, 16), 2, 1.0)
	r.step_once()
	var one: int = r.sim.get_stats().stepped_bricks
	r.set_focus_points([a, b], 1.0)
	r.step_once()
	var two: int = r.sim.get_stats().stepped_bricks
	ok(two > one and one > 0, "focus set: two players' points step bricks around both (%d bricks vs %d for one)" % [two, one])
	var pts: PackedVector3Array = r.sim.get_focus_points()
	ok(pts.size() == 2, "get_focus_points returns the set")
	r.sim.set_focus(Vector3(80, 8, 16), 16.0)
	ok((r.sim.get_focus_points() as PackedVector3Array).size() == 1, "set_focus() clears the set (reference behaviour)")
