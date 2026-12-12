extends SceneTree
## Automated verification gates + negative controls for CottageGrammar (docs/COTTAGE_GRAMMAR.md).
## Run: godot --headless --fixed-fps 60 --path spikes/cottages --script res://tools/gates.gd -- [out=results/gates.json] [only=0,1]
## Exit code = number of failed gates (0 = all gates and all negative controls behaved as required).

const WalkRule := preload("res://tools/walk_rule.gd")
const VOX := 1.0 / 16.0
const CAP_H := 26
const STEP := 4
const GOING := 4
const HEAD := 32
const EYE := 22
const DOOR_W := 12
const DOOR_H := 32
const STAIR_MIN_W := 16          # owner's bar: stairs >= 16 vox wide
const ROOM_MIN_M2 := 0.75
const STORE_MIN_M2 := 0.5
const ROOM_SHARE := 0.15
const REACH := 8
const S16 := 256.0
const MIN_DISTINCT_DIST := 0.15
const COLLISION_TOL_M := 0.005   # strict voxel top-face precision (meters)

var _offs: Array[Vector2i] = []
var _solid := PackedByteArray()
var _glass := PackedByteArray()
var _char_mask := PackedByteArray()
var _glow_mask := PackedByteArray()
var _pal: VoxelPalette
var _out_path := "res://results/grammar_gates.json"
var _only: Array = []


func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out_path = a.substr(4)
		elif a.begins_with("only="):
			_only = Array(a.substr(5).split(",")).map(func(s: String) -> int: return int(s))
	for dz in range(-5, 6):
		for dx in range(-5, 6):
			if dx * dx + dz * dz <= 20:
				_offs.append(Vector2i(dx, dz))
	_pal = VoxelPalette.new(&"cottage")
	_solid.resize(256)
	_solid.fill(0)
	_glass.resize(256)
	_glass.fill(0)
	_char_mask.resize(256)
	_char_mask.fill(0)
	_glow_mask.resize(256)
	_glow_mask.fill(0)
	var e: Array = _pal.get("_entries")
	for i in range(1, mini(256, e.size())):
		_solid[i] = 1 if float(e[i][1]) <= 0.0 else 0
		if bool(e[i][2]):
			_glow_mask[i] = 1
	for g: StringName in [&"pane", &"lead", &"glass"]:
		if _pal.groups.has(g):
			for id: int in _pal.groups[g]:
				_glass[id] = 1
	for g: StringName in [&"char", &"soot"]:
		if _pal.groups.has(g):
			for id: int in _pal.groups[g]:
				_char_mask[id] = 1
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	var entries := CottageShowcase.entries()
	if not _only.is_empty():
		var filtered: Array = []
		for idx: int in _only:
			if idx >= 0 and idx < entries.size():
				filtered.append(entries[idx])
		entries = filtered
	if entries.is_empty():
		print("GATES FAIL: no entries selected")
		quit(1)
		return

	var report := {
		count = entries.size(),
		gates = {},
		negative_controls = {},
		houses = [],
	}
	var fails := 0

	# ---- Build all entries once into uneven-terrain worlds (with outer margin for containment detection) ----
	var built: Array = []
	for i in entries.size():
		var ent: Dictionary = entries[i]
		var plan := CottageGrammar.plan_for(ent.b, ent.ctx)
		var res := _stamp_in_world(plan)
		res.index = i
		res.id = ent.id
		res.entry = ent
		built.append(res)

	# ---- G1: Interface contract, edge-cases, conditions, JSON floats, 11x37 sweep, non-dwelling & tiny-lot refusal ----
	var g1 := _gate_contract(built)
	report.gates["G1_contract"] = g1
	report.negative_controls["G1_neg_refusal"] = g1.neg
	report.negative_controls["G1_neg_tiny_lots"] = g1.neg_tiny
	if not g1.ok or not g1.neg.ok or not g1.neg_tiny.ok:
		fails += 1
	_print_gate("G1_contract", g1)

	# ---- G2: Determinism (non-mutation, byte-identical prefab, real voxel origin invariance + flipped seed control) ----
	var g2 := _gate_determinism(built)
	report.gates["G2_determinism"] = g2
	report.negative_controls["G2_neg_seed_flip"] = g2.neg
	if not g2.ok or not g2.neg.ok:
		fails += 1
	_print_gate("G2_determinism", g2)

	# ---- G3: Distinctness across all 24 (exterior + interior cultural distinctness + duplicate control) ----
	var g3 := _gate_distinctness(built)
	report.gates["G3_distinctness"] = g3
	report.negative_controls["G3_neg_duplicate"] = g3.neg
	if not g3.ok or not g3.neg.ok:
		fails += 1
	_print_gate("G3_distinctness", g3)

	# ---- G4: Walkability per house + 12 unseen stress regressions + 5 negative controls ----
	var g4 := _gate_walkability(built)
	report.gates["G4_walkability"] = g4
	report.negative_controls["G4_neg_block_door"] = g4.neg_door
	report.negative_controls["G4_neg_block_stair"] = g4.neg_stair
	report.negative_controls["G4_neg_headroom"] = g4.neg_headroom
	report.negative_controls["G4_neg_bed_wall"] = g4.neg_bed
	report.negative_controls["G4_neg_window_v10"] = g4.neg_window
	if not g4.ok or not g4.neg_door.ok or not g4.neg_stair.ok or not g4.neg_headroom.ok or not g4.neg_bed.ok or not g4.neg_window.ok:
		fails += 1
	_print_gate("G4_walkability", g4)

	# ---- G5: Orientation (facing, road/centre inference, invalid-facing fallback + wrong facing control) ----
	var g5 := _gate_orientation(built)
	report.gates["G5_orientation"] = g5
	report.negative_controls["G5_neg_wrong_facing"] = g5.neg
	if not g5.ok or not g5.neg.ok:
		fails += 1
	_print_gate("G5_orientation", g5)

	# ---- G6: Lot containment, zero floating voxels, zero piece clipping, solid pad + 4 negative controls ----
	var g6 := _gate_geometry(built)
	report.gates["G6_geometry"] = g6
	report.negative_controls["G6_neg_outside_lot"] = g6.neg_lot
	report.negative_controls["G6_neg_floating"] = g6.neg_float
	report.negative_controls["G6_neg_piece_clip"] = g6.neg_clip
	report.negative_controls["G6_neg_pad_cavity"] = g6.neg_pad
	if not g6.ok or not g6.neg_lot.ok or not g6.neg_float.ok or not g6.neg_clip.ok or not g6.neg_pad.ok:
		fails += 1
	_print_gate("G6_geometry", g6)

	# ---- G7: Real Godot build_collision coverage within 0.005 m (+ empty collision control) ----
	var g7: Dictionary = await _gate_collision(built)
	report.gates["G7_collision"] = g7
	report.negative_controls["G7_neg_no_collision"] = g7.neg
	if not g7.ok or not g7.neg.ok:
		fails += 1
	_print_gate("G7_collision", g7)

	# ---- G8: Multiplayer-ready static lint (+ synthetic singleton/RNG violation control) ----
	var g8 := _gate_mp_lint()
	report.gates["G8_mp_lint"] = g8
	report.negative_controls["G8_neg_singleton"] = g8.neg
	if not g8.ok or not g8.neg.ok:
		fails += 1
	_print_gate("G8_mp_lint", g8)

	# Per-house summary table.
	for item: Dictionary in built:
		var p: BuildingPlan = item.plan
		var info: Dictionary = item.info
		report.houses.append({
			index = item.index,
			id = item.id,
			type = String(item.entry.b.type),
			role = String(p.role),
			culture = String(p.culture),
			biome = String(p.biome),
			wealth = p.wealth,
			era = String(p.era),
			condition = String(p.condition),
			abandoned = bool(p.damage.get("abandoned", false)),
			shape = String(p.shape),
			storeys = p.storeys,
			pitch = p.pitch,
			bays = "%dx%d@%d" % [p.bays_x, p.bays_z, p.bay],
			facing = String(p.facing),
			roof = "%s/%s/%s" % [p.roof.get("style", ""), p.roof.get("form", "gable"), p.materials.thatch],
			walls = "%s/%s" % [p.materials.plaster, p.materials.timber],
			floor_mat = String(p.materials.floor),
			wing = String(p.wing.get("side", "-")),
			lean_to = String(p.lean_to.get("side", "-")),
			porch = String(p.porch.get("style", "-")),
			dormers = p.dormers.size(),
			floors = (info.floors as Array).size(),
			stairs = (info.stair_links as Array).size(),
			pieces = (info.anchors.get(&"pieces", []) as Array).size(),
			hash = info.hash,
			walk_violations = item.get("walk_violations", []),
		})

	report.elapsed_ms = Time.get_ticks_msec() - t0
	report.total_failed_gates = fails
	report.all_pass = fails == 0

	var abs_out := ProjectSettings.globalize_path(_out_path)
	DirAccess.make_dir_recursive_absolute(abs_out.get_base_dir())
	var f := FileAccess.open(abs_out, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(report, "  "))
		f.close()
		print("GATES wrote %s" % abs_out)
	print("GATES %s: %d failed gates in %d ms" % ["PASS" if fails == 0 else "FAIL", fails, report.elapsed_ms])
	quit(fails)


func _print_gate(name: String, g: Dictionary) -> void:
	print("GATE %-18s %s  %s" % [name, "PASS" if g.ok else "FAIL", g.get("summary", "")])
	for k: String in g:
		if k.begins_with("neg"):
			var ng: Dictionary = g[k]
			print("  NEG %-16s %s  %s" % [k, "PASS(caught)" if ng.ok else "FAIL(missed)", ng.get("summary", "")])


## Stamp a plan into a padded world volume with genuine uneven terrain inside the lot (bump +3, pit -5,
## 1-voxel crust over hollow void, overhead rock shelf) so pad levelling & containment are truly exercised.
func _stamp_in_world(plan: BuildingPlan, opts := {}) -> Dictionary:
	var pad_margin := 16
	var ground_y := 14
	var lot_w := plan.lot.size.x if plan.lot.size.x > 0 else 224
	var lot_d := plan.lot.size.y if plan.lot.size.y > 0 else 224
	var top_h := ground_y + plan.plate + (int(plan.upper.get("h", 0)) + 4 if plan.storeys > 1.0 else 0) + int((plan.length_z() + 2 * plan.eave + 12) * 0.5 * plan.pitch) + 56
	var wsz := Vector3i(lot_w + 2 * pad_margin, maxi(180, top_h), lot_d + 2 * pad_margin)
	var world := VoxelVolume.new()
	world.create(wsz)
	_pal.apply_to(world)
	var dirt_id: int = _pal.groups[&"dirt"][0]
	var stone_id: int = _pal.groups[&"stone"][0]
	world.fill_box(Vector3i(0, 0, 0), Vector3i(wsz.x - 1, ground_y - 1, wsz.z - 1), dirt_id)
	# Uneven terrain features strictly inside the lot: bump, pit, 1-voxel crust over hollow void, overhead rock shelf.
	var lx0 := pad_margin
	var lz0 := pad_margin
	var lx1 := pad_margin + lot_w - 1
	var lz1 := pad_margin + lot_d - 1
	var cx := pad_margin + lot_w / 2
	var cz := pad_margin + lot_d / 2
	# +3 bump near centre
	world.fill_box(Vector3i(maxi(lx0 + 4, cx - 18), ground_y, maxi(lz0 + 4, cz - 18)),
			Vector3i(mini(lx1 - 4, cx + 18), ground_y + 2, mini(lz1 - 4, cz + 18)), dirt_id)
	# -5 pit inside lot
	world.fill_box(Vector3i(maxi(lx0 + 4, cx - 28), ground_y - 5, maxi(lz0 + 4, cz + 6)),
			Vector3i(mini(lx1 - 4, cx + 28), ground_y - 1, mini(lz1 - 4, cz + 30)), 0)
	# 1-voxel thin crust over hollow cavity across the whole lot (ground_y - 7 .. ground_y - 2 carved to air!)
	world.fill_box(Vector3i(lx0 + 2, ground_y - 7, lz0 + 2), Vector3i(lx1 - 2, ground_y - 2, lz1 - 2), 0)
	var before := world.get_data()
	var origin := Vector3i(pad_margin, ground_y, pad_margin)
	var pf := CottageGrammar.prefab(plan, opts)
	var info := CottageGrammar.stamp(plan, pf, world, origin, opts)
	return {plan = plan, world = world, before = before, pf = pf, info = info, origin = origin}


## Fast volume clone for negative controls (identical bytes to _stamp_in_world without rebuilding prefab).
func _clone_item(src: Dictionary) -> Dictionary:
	var w_src: VoxelVolume = src.world
	var w_copy := VoxelVolume.new()
	w_copy.create(w_src.get_size())
	_pal.apply_to(w_copy)
	w_copy.set_data(w_src.get_data())
	return {plan = src.plan, world = w_copy, before = src.before, pf = src.pf, info = src.info, origin = src.origin}


func _count_mask_voxels(vol: VoxelVolume, mask: PackedByteArray) -> int:
	var data := vol.get_data()
	var n := 0
	for b: int in data:
		if mask[b] == 1:
			n += 1
	return n


# =====================================================================================  G1: contract & sweep

func _gate_contract(built: Array) -> Dictionary:
	var errs: Array = []
	var req_keys := ["door_world_pos", "door_facing", "facing", "floors", "stair_links", "street", "footprint", "lot", "hash", "anchors"]
	var farm_hearth_ok := false
	var farm_fjord_ok := false
	var cults_seen := {}
	var biomes_seen := {}
	for item: Dictionary in built:
		var p: BuildingPlan = item.plan
		var b: Dictionary = item.entry.b
		var info: Dictionary = item.info
		cults_seen[String(p.culture)] = true
		biomes_seen[String(p.biome)] = true
		if p.refused != "":
			errs.append("%s unexpectedly refused: %s" % [item.id, p.refused])
		var want_st := float(b.get("storeys", 0.0))
		if want_st > 0.0 and p.storeys > want_st + 0.001:
			errs.append("%s storeys %.1f > requested %.1f" % [item.id, p.storeys, want_st])
		for k: String in req_keys:
			if not info.has(k):
				errs.append("%s missing return key %s" % [item.id, k])
		if String(b.type) == "farmstead" and p.culture == &"hearthfolk" and p.role == &"cottage":
			farm_hearth_ok = true
		if String(b.type) == "farmstead" and p.culture == &"fjordfolk" and p.role == &"longhouse":
			farm_fjord_ok = true
	if built.size() >= 24:
		if not farm_hearth_ok:
			errs.append("farmstead alias for hearthfolk did not resolve to cottage")
		if not farm_fjord_ok:
			errs.append("farmstead alias for fjordfolk did not resolve to longhouse")
		if cults_seen.size() < 11:
			errs.append("showcase covers only %d/11 cultures" % cults_seen.size())
		if biomes_seen.size() < 18:
			errs.append("showcase covers only %d/18 biomes" % biomes_seen.size())

	# Execute docs/COTTAGE_GRAMMAR.md §1.4 usage example verbatim!
	var ex_b := {type = "cottage", role = "dwelling", lot = [0, 0, 224, 224], storeys = 1, condition = 255, burn = 0,
			flags = [], owner = 7, plan_seed = 1096216914, history = [{year = -239, change = "founded"},
			{year = 12, change = "expanded"}], style_culture = "hearthfolk", facing = "east"}
	var ex_ctx := {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth", generation = 0}
	var ex_plan := CottageGrammar.plan_for(ex_b, ex_ctx)
	var ex_w := VoxelVolume.new()
	ex_w.create(Vector3i(256, 180, 256))
	_pal.apply_to(ex_w)
	var ex_info := CottageGrammar.build(ex_plan, ex_w, Vector3i(16, 14, 16))
	if ex_plan.refused != "" or ex_plan.facing != &"east" or ex_info.get("door_facing", Vector3i.ZERO) != Vector3i(1, 0, 0) or (ex_info.get("floors", []) as Array).size() != 1:
		errs.append("doc §1.4 usage example failed")

	# Small-lot & tight-lot BUILD + walkability checks (112x104 hearthfolk & imperial, 96x96 2st -> 1.0st).
	var small_cases := [
		{name = "small_112x104_hearth", b = {type = "cottage", lot = [0, 0, 112, 104], storeys = 2, plan_seed = 99911, facing = "south"},
		 ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth"}, max_st = 1.5},
		{name = "small_112x104_imperial", b = {type = "townhouse", lot = [0, 0, 112, 104], storeys = 2, plan_seed = 99912, facing = "south"},
		 ctx = {culture = "imperial", biome = "karst", wealth = 2, era = "growth"}, max_st = 1.5},
		{name = "tight_96x96_2st", b = {type = "cottage", lot = [0, 0, 96, 96], storeys = 2, plan_seed = 99913, facing = "south"},
		 ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth"}, max_st = 1.0},
	]
	var small_st := 0.0
	for sc: Dictionary in small_cases:
		var sp := CottageGrammar.plan_for(sc.b, sc.ctx)
		if sc.name == "small_112x104_hearth":
			small_st = sp.storeys
		if sp.refused != "":
			errs.append("%s unexpectedly refused: %s" % [sc.name, sp.refused])
			continue
		if sp.storeys > float(sc.max_st) + 0.001:
			errs.append("%s storeys %.1f > %.1f" % [sc.name, sp.storeys, float(sc.max_st)])
		var sres := _stamp_in_world(sp)
		var ool := _count_out_of_lot(sres.before, (sres.world as VoxelVolume).get_data(), (sres.world as VoxelVolume).get_size(), sres.info.lot)
		var flt := _count_floating(sres.world, sres.origin.y)
		var wr := _check_house_walk(sp, sres.world, sres.info, sres.origin)
		if ool > 0 or flt > 0 or not (wr.violations as Array).is_empty():
			errs.append("%s build failed (ool=%d flt=%d walk=%s)" % [sc.name, ool, flt, str(wr.violations)])

	# Condition & history state machine checks (burn>0 no hist, burned+ruined, rebuilt+abandoned, hist abandoned/reoccupied).
	var pc_burn := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], condition = 255, burn = 220, history = [], plan_seed = 601},
			{culture = "hearthfolk", biome = "temperate_meadow"})
	var pf_burn := CottageGrammar.prefab(pc_burn)
	if pc_burn.condition != &"burned" or _count_mask_voxels(pf_burn.vol, _char_mask) == 0 or _count_mask_voxels(pf_burn.vol, _glow_mask) > 0:
		errs.append("burn>0 without history failed (cond=%s)" % pc_burn.condition)

	var pc_bruin := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], condition = 40, burn = 220, flags = ["ruined"],
			history = [{year = -10, change = "burned"}], plan_seed = 602}, {culture = "clanfolk", biome = "highland_moor"})
	var pf_bruin := CottageGrammar.prefab(pc_bruin)
	if pc_bruin.condition != &"ruined" or _count_mask_voxels(pf_bruin.vol, _char_mask) == 0 or _count_mask_voxels(pf_bruin.vol, _glow_mask) > 0:
		errs.append("burned+ruined lost fire scarring or kept glow")

	var pc_rab := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], condition = 220, flags = ["abandoned"],
			history = [{year = -20, change = "burned"}, {year = -15, change = "rebuilt"}, {year = -2, change = "abandoned"}], plan_seed = 603},
			{culture = "hearthfolk", biome = "temperate_meadow"})
	var pf_rab := CottageGrammar.prefab(pc_rab)
	if not pc_rab.interior.is_empty() or _count_mask_voxels(pf_rab.vol, _glow_mask) > 0:
		errs.append("rebuilt+abandoned kept interior or glow (%d glow)" % _count_mask_voxels(pf_rab.vol, _glow_mask))

	var pc_hab := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], condition = 255, flags = [],
			history = [{year = -10, change = "abandoned"}], plan_seed = 604}, {culture = "hearthfolk", biome = "temperate_meadow"})
	if not bool(pc_hab.damage.abandoned) or not pc_hab.interior.is_empty():
		errs.append("history=[abandoned] did not mark abandoned")

	var pc_reocc := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], condition = 255, flags = ["abandoned"],
			history = [{year = -10, change = "abandoned"}, {year = -2, change = "reoccupied"}], plan_seed = 605}, {culture = "hearthfolk", biome = "temperate_meadow"})
	if bool(pc_reocc.damage.abandoned) or pc_reocc.interior.is_empty():
		errs.append("history=[abandoned,reoccupied] stayed abandoned")

	# JSON-parsed floats & empty/null style_culture checks.
	var raw_b := {type = "cottage", lot = [0, 0, 224, 224], condition = 100, style_culture = 1, plan_seed = 701}
	var json_b: Dictionary = JSON.parse_string(JSON.stringify(raw_b))
	var p_raw := CottageGrammar.plan_for(raw_b, {culture = "hearthfolk", biome = "temperate_meadow"})
	var p_json := CottageGrammar.plan_for(json_b, {culture = "hearthfolk", biome = "temperate_meadow"})
	if p_json.culture != &"fjordfolk" or JSON.stringify(p_raw.to_dict()) != JSON.stringify(p_json.to_dict()):
		errs.append("JSON float round-trip altered plan (cult=%s wear=%.4f)" % [p_json.culture, float(p_json.damage.wear)])
	for empty_sc: Variant in ["", null]:
		var pe := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], style_culture = empty_sc, plan_seed = 702},
				{culture = "fjordfolk", biome = "taiga"})
		if pe.culture != &"fjordfolk":
			errs.append("style_culture=%s did not fall back to ctx.culture fjordfolk (got %s)" % [str(empty_sc), pe.culture])

	# Full 11 cultures x 37 biomes x 3 wealth tiers (1,221 plans) token, dormer, pitch, roof & style sweep.
	var sweep := _sweep_all_cultures_biomes()
	if not (sweep.errors as Array).is_empty():
		for se: String in (sweep.errors as Array).slice(0, 8):
			errs.append("sweep: " + se)

	# Negative control A: non-dwelling types must be refused.
	var neg_types := ["temple", "keep", "windmill", "gallows"]
	var refused_n := 0
	for nt: String in neg_types:
		var rp := CottageGrammar.plan_for({type = nt, lot = [0, 0, 224, 224], plan_seed = 42}, {culture = "hearthfolk", biome = "temperate_meadow"})
		var rbuild := CottageGrammar.build(rp, VoxelVolume.new(), Vector3i.ZERO)
		if rp.refused != "" and rbuild.has("refused"):
			refused_n += 1
	var neg := {ok = refused_n == neg_types.size(), refused = refused_n, total = neg_types.size(),
			summary = "%d/%d non-dwellings refused" % [refused_n, neg_types.size()]}

	# Negative control B: unbuildably tiny or zero-area lots must be refused cleanly (0 out-of-lot writes).
	var tiny_lots := [[0, 0, 64, 64], [0, 0, 80, 80], [0, 0, 160, 80], [100, 100, 100, 100]]
	var tiny_refused := 0
	for tl: Array in tiny_lots:
		var tp := CottageGrammar.plan_for({type = "cottage", lot = tl, storeys = 1, plan_seed = 505, facing = "south"},
				{culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth"})
		var tb := CottageGrammar.build(tp, VoxelVolume.new(), Vector3i.ZERO)
		if tp.refused != "" and tb.has("refused"):
			tiny_refused += 1
	var neg_tiny := {ok = tiny_refused == tiny_lots.size(), refused = tiny_refused, total = tiny_lots.size(),
			summary = "%d/%d tiny/degenerate lots refused" % [tiny_refused, tiny_lots.size()]}

	return {ok = errs.is_empty(), errors = errs, cultures = cults_seen.size(), biomes = biomes_seen.size(),
			sweep_plans = sweep.plans, neg = neg, neg_tiny = neg_tiny,
			summary = "%d entries (%d cult/%d biome), %d sweep plans, %d errors; small-lot st=%.1f" % [
					built.size(), cults_seen.size(), biomes_seen.size(), sweep.plans, errs.size(), small_st]}


func _sweep_all_cultures_biomes() -> Dictionary:
	var errs: Array = []
	var bdir := CottageGrammar.data_dir().path_join("biomes")
	var biomes: Array[String] = []
	var da := DirAccess.open(bdir)
	if da != null:
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if fn.ends_with(".json") and not fn.begins_with("_"):
				biomes.append(fn.get_basename())
			fn = da.get_next()
	biomes.sort()
	var plans_n := 0
	for c_sn: StringName in CottageGrammar.CULTURE_ORDER:
		var cult := String(c_sn)
		for biome: String in biomes:
			for wi in 3:
				var w: int = [0, 1, 3][wi]
				var st := 2 if wi == 1 else 1
				var seed := hash([cult, biome, wi]) & 0x7FFFFFFF
				var p := CottageGrammar.plan_for(
						{type = "cottage", lot = [0, 0, 224, 224], storeys = st, plan_seed = seed, facing = "south"},
						{culture = cult, biome = biome, wealth = w, era = "growth", biome_adaptation = 1.0 if wi == 0 else (0.0 if wi == 2 else 0.8)})
				plans_n += 1
				if p.refused != "":
					errs.append("%s/%s/w%d refused: %s" % [cult, biome, w, p.refused])
					continue
				for tr: String in p.trace:
					if tr.contains("not built yet"):
						errs.append("%s/%s unmapped token: %s" % [cult, biome, tr])
				if biome == "underdeep" and p.roof.get("style", &"") == &"thatch":
					errs.append("%s/underdeep got thatch roof (%s)" % [cult, p.materials.thatch])
				if p.storeys == 1.0 and not p.dormers.is_empty():
					errs.append("%s/%s 1st-storey has %d dormers" % [cult, biome, p.dormers.size()])
				if p.roof.get("form", &"") == &"hipped" and not p.dormers.is_empty():
					errs.append("%s/%s hipped roof has dormers" % [cult, biome])
				if p.roof.get("form", &"") == &"hipped" and p.chimney.get("style", &"") == &"gable":
					errs.append("%s/%s hipped roof has gable chimney" % [cult, biome])
				if p.roof.get("form", &"") == &"stepped" and p.roof.get("style", &"") == &"thatch":
					errs.append("%s/%s stepped gable on thatch" % [cult, biome])
				if p.storeys == 1.5 and p.pitch < 1.15 - 0.001:
					errs.append("%s/%s 1.5st pitch %.2f < 1.15" % [cult, biome, p.pitch])
				if cult in ["forgefolk", "clanfolk", "wellfolk"] and p.chimney.get("bond", &"") == &"brick":
					errs.append("%s/%s got English brick chimney" % [cult, biome])
				if cult in ["wellfolk", "imperial"] and wi == 2 and p.materials.timber == &"doak":
					errs.append("%s/%s got dark-oak half-timbering" % [cult, biome])
				# Anti-glasshouse check across ground & upper walls.
				for side: String in p.facade:
					var arr: Array = p.facade[side]
					var run := 0
					var wcnt := 0
					for tok: String in arr:
						if tok == "window":
							run += 1; wcnt += 1
						else:
							run = 0
						if run >= 4:
							errs.append("%s/%s ground %s has %d consecutive windows" % [cult, biome, side, run])
					if arr.size() >= 4 and float(wcnt) / float(arr.size()) > 0.67:
						errs.append("%s/%s ground %s glasshouse %d/%d" % [cult, biome, side, wcnt, arr.size()])
	return {plans = plans_n, errors = errs}


# =====================================================================================  G2: determinism

func _gate_determinism(built: Array) -> Dictionary:
	var same_plan := 0
	var same_hash := 0
	var same_bytes := 0
	var origin_inv := 0
	var non_mutated := 0
	var errs: Array = []
	var flipped_diff := 0

	# Dedicated frozen-plan mutation regression check on Verifier 1 repro seed 82000!
	var pm := CottageGrammar.plan_for(
			{type = "cottage", lot = [0, 0, 224, 224], storeys = 2, plan_seed = 82000, facing = "south",
			 history = [{year = -10, change = "expanded"}]},
			{culture = "hearthfolk", biome = "temperate_meadow", wealth = 0, era = "growth"})
	var pm_before := JSON.stringify(pm.to_dict())
	var pfm1 := CottageGrammar.prefab(pm)
	var pm_after := JSON.stringify(pm.to_dict())
	var pfm2 := CottageGrammar.prefab(pm)
	if pm_before != pm_after or int(pfm1.hash) != int(pfm2.hash) or (pfm1.vol as VoxelVolume).get_data() != (pfm2.vol as VoxelVolume).get_data():
		errs.append("seed 82000 prefab() mutated plan or changed on second call")

	for item: Dictionary in built:
		var ent: Dictionary = item.entry
		var p1: BuildingPlan = item.plan
		var p2 := CottageGrammar.plan_for(ent.b, ent.ctx)
		var p2_before := JSON.stringify(p2.to_dict())
		if JSON.stringify(p1.to_dict()) == p2_before:
			same_plan += 1
		else:
			errs.append("%s plan_for non-deterministic" % item.id)
		var pf2 := CottageGrammar.prefab(p2)
		if JSON.stringify(p2.to_dict()) == p2_before:
			non_mutated += 1
		else:
			errs.append("%s prefab() mutated plan in place" % item.id)
		if int(pf2.hash) == int(item.pf.hash):
			same_hash += 1
		else:
			errs.append("%s hash mismatch (%d vs %d)" % [item.id, item.pf.hash, pf2.hash])
		if (pf2.vol as VoxelVolume).get_data() == (item.pf.vol as VoxelVolume).get_data():
			same_bytes += 1
		else:
			errs.append("%s raw voxel bytes differ" % item.id)

		# True voxel-level + anchor origin invariance on first 4 houses (S/E/W/N) and hash/anchor check on all.
		var o1: Vector3i = item.origin
		var o2 := Vector3i(24, 18, 20)
		var delta := o2 - o1
		var w2 := VoxelVolume.new()
		w2.create(Vector3i(300, 196, 300))
		_pal.apply_to(w2)
		w2.fill_box(Vector3i(0, 0, 0), Vector3i(299, o2.y - 1, 299), _pal.groups[&"dirt"][0])
		var info2: Dictionary = CottageGrammar.build(p2, w2, o2) if int(item.index) < 4 else CottageGrammar.stamp(p2, pf2, w2, o2)
		var inv_ok: bool = (int(info2.hash) == int(item.info.hash)
				and Vector3i(info2.door_world_pos) == Vector3i(item.info.door_world_pos) + delta
				and Vector3i(info2.street) == Vector3i(item.info.street) + delta
				and int(info2.floors[0].y) == int(item.info.floors[0].y) + delta.y)
		if inv_ok and int(item.index) < 4:
			var fp1: Rect2i = item.info.footprint
			var w1: VoxelVolume = item.world
			var y_hi: int = o1.y + (int(item.pf.hi.y) - int(item.pf.y0))
			for y in range(o1.y, y_hi + 1):
				for z in range(fp1.position.y, fp1.end.y):
					for x in range(fp1.position.x, fp1.end.x):
						if w1.get_voxel(x, y, z) != w2.get_voxel(x + delta.x, y + delta.y, z + delta.z):
							inv_ok = false
							break
					if not inv_ok:
						break
				if not inv_ok:
					break
		if inv_ok:
			origin_inv += 1
		else:
			errs.append("%s origin-shifted world voxels or anchors differ" % item.id)

		# Negative control: flip seed bit 0 -> must produce different prefab hash.
		var b_flip: Dictionary = ent.b.duplicate(true)
		b_flip.plan_seed = int(b_flip.plan_seed) ^ 1
		var p_flip := CottageGrammar.plan_for(b_flip, ent.ctx)
		var pf_flip := CottageGrammar.prefab(p_flip)
		if int(pf_flip.hash) != int(item.pf.hash):
			flipped_diff += 1
	var n := built.size()
	var neg := {ok = flipped_diff == n, differed = flipped_diff, total = n,
			summary = "%d/%d flipped-seed builds produced distinct voxel hashes" % [flipped_diff, n]}
	return {ok = errs.is_empty() and same_bytes == n and origin_inv == n and non_mutated == n,
			same_plan = same_plan, same_hash = same_hash, same_bytes = same_bytes, origin_inv = origin_inv,
			non_mutated = non_mutated, errors = errs, neg = neg,
			summary = "%d/%d plan, %d/%d bytes identical, %d/%d frozen, %d/%d voxel origin-inv" % [
					same_plan, n, same_bytes, n, non_mutated, n, origin_inv, n]}


# =====================================================================================  G3: distinctness

func _gate_distinctness(built: Array) -> Dictionary:
	var descs: Array = []
	for item: Dictionary in built:
		descs.append(_house_descriptor(item))
	var res := _eval_distinctness(descs)
	# Interior cultural distinctness check across inhabited showcase houses of different cultures.
	var cult_floors := {}
	for item: Dictionary in built:
		var p: BuildingPlan = item.plan
		if not p.interior.is_empty():
			cult_floors[String(p.culture)] = String(p.materials.floor)
	var distinct_floors := {}
	for k: String in cult_floors:
		distinct_floors[cult_floors[k]] = true
	res.interior_cultures = cult_floors.size()
	res.interior_floor_mats = distinct_floors.size()
	if built.size() >= 24 and distinct_floors.size() < 6:
		res.ok = false
		res.summary += " | FAIL interior floor variety %d<6" % distinct_floors.size()
	else:
		res.summary += " | %d interior floor palettes" % distinct_floors.size()
	# Negative control: duplicate cottage 0 -> must fail distinctness (min_dist == 0, dup_hashes >= 1).
	var dup_descs := descs.duplicate()
	dup_descs.append(descs[0])
	var neg_res := _eval_distinctness(dup_descs)
	var neg := {ok = not neg_res.ok and neg_res.min_dist == 0.0 and neg_res.dup_hashes >= 1,
			min_dist = neg_res.min_dist, dup_hashes = neg_res.dup_hashes,
			summary = "duplicate injected -> min_dist=%.4f, dup_hashes=%d (gate failed as expected)" % [neg_res.min_dist, neg_res.dup_hashes]}
	res.neg = neg
	return res


func _house_descriptor(item: Dictionary) -> Dictionary:
	var pf: Dictionary = item.pf
	var p: BuildingPlan = item.plan
	var vol: VoxelVolume = pf.vol
	var sz: Vector3i = pf.size
	var lo: Vector3i = pf.lo
	var hi: Vector3i = pf.hi
	var data := vol.get_data()
	var sx := sz.x
	var szz := sz.z
	const GX := 24
	const GY := 16
	const GZ := 24
	var occ3 := PackedByteArray()
	occ3.resize(GX * GY * GZ)
	var occ2 := PackedByteArray()
	occ2.resize(GX * GY)
	var mat_hist := PackedFloat64Array()
	mat_hist.resize(256)
	var mat_tot := 0.0
	var bw := maxf(1.0, float(hi.x - lo.x + 1))
	var bd := maxf(1.0, float(hi.z - lo.z + 1))
	var y_start := maxi(lo.y, int(pf.y0))
	for y in range(y_start, hi.y + 1):
		var gy := mini(GY - 1, int(float(y - y_start) / maxf(1.0, float(hi.y - y_start + 1)) * GY))
		var ybase := y * sx * szz
		for z in range(lo.z, hi.z + 1):
			var gz := mini(GZ - 1, int(float(z - lo.z) / bd * GZ))
			var row := ybase + z * sx
			for x in range(lo.x, hi.x + 1):
				var id := data[row + x]
				if id != 0:
					var gx := mini(GX - 1, int(float(x - lo.x) / bw * GX))
					occ3[(gy * GZ + gz) * GX + gx] = 1
					occ2[gy * GX + gx] = 1
					mat_hist[id] += 1.0
					mat_tot += 1.0
	if mat_tot > 0.0:
		for i in 256:
			mat_hist[i] /= mat_tot
	var feat := [
		String(p.role), String(p.culture), String(p.biome), String(p.shape),
		"%.1f" % p.storeys, String(p.condition), "aband" if bool(p.damage.get("abandoned", false)) else "ok",
		String(p.roof.get("style", "")), String(p.roof.get("form", "gable")), String(p.roof.get("finial", "none")),
		String(p.materials.plaster), String(p.materials.timber), String(p.materials.thatch), String(p.materials.plinth),
		String(p.materials.floor),
		"wing:" + String(p.wing.get("side", "no")), "lean:" + String(p.lean_to.get("side", "no")),
		"porch:" + String(p.porch.get("style", "no")), "chim:" + String(p.chimney.get("style", "no")),
		String(p.window_style), "w%d" % p.wealth, String(p.era), "%dx%d" % [p.bays_x, p.bays_z],
	]
	return {id = item.id, hash = int(pf.hash), occ3 = occ3, occ2 = occ2, hist = mat_hist, feat = feat, sig = "|".join(feat)}


func _eval_distinctness(descs: Array) -> Dictionary:
	var n := descs.size()
	var hashes := {}
	var sigs := {}
	var dup_hashes := 0
	var dup_sigs := 0
	for d: Dictionary in descs:
		if hashes.has(d.hash):
			dup_hashes += 1
		hashes[d.hash] = true
		if sigs.has(d.sig):
			dup_sigs += 1
		sigs[d.sig] = true
	var min_d := 1e9
	var max_d := 0.0
	var sum_d := 0.0
	var pairs := 0
	var closest := ""
	for i in n:
		for j in range(i + 1, n):
			var a: Dictionary = descs[i]
			var b: Dictionary = descs[j]
			var i3 := 0; var u3 := 0
			var a3: PackedByteArray = a.occ3; var b3: PackedByteArray = b.occ3
			for k in a3.size():
				var va := a3[k]; var vb := b3[k]
				if va != 0 or vb != 0:
					u3 += 1
					if va != 0 and vb != 0:
						i3 += 1
			var i2 := 0; var u2 := 0
			var a2: PackedByteArray = a.occ2; var b2: PackedByteArray = b.occ2
			for k in a2.size():
				var va := a2[k]; var vb := b2[k]
				if va != 0 or vb != 0:
					u2 += 1
					if va != 0 and vb != 0:
						i2 += 1
			var sil_d := 0.6 * (1.0 - float(i3) / maxf(1.0, float(u3))) + 0.4 * (1.0 - float(i2) / maxf(1.0, float(u2)))
			var l1 := 0.0
			var ha: PackedFloat64Array = a.hist; var hb: PackedFloat64Array = b.hist
			for k in 256:
				l1 += absf(ha[k] - hb[k])
			var mat_d := 0.5 * l1
			var fdiff := 0
			var fa: Array = a.feat; var fb: Array = b.feat
			for k in fa.size():
				if fa[k] != fb[k]:
					fdiff += 1
			var feat_d := float(fdiff) / maxf(1.0, float(fa.size()))
			var dist := 0.40 * sil_d + 0.30 * mat_d + 0.30 * feat_d
			if dist < min_d:
				min_d = dist
				closest = "%s vs %s (sil=%.3f mat=%.3f feat=%.3f)" % [a.id, b.id, sil_d, mat_d, feat_d]
			max_d = maxf(max_d, dist)
			sum_d += dist
			pairs += 1
	var mean_d := sum_d / maxf(1.0, float(pairs))
	var ok := dup_hashes == 0 and dup_sigs == 0 and (pairs == 0 or min_d >= MIN_DISTINCT_DIST)
	return {
		ok = ok, pairs = pairs, min_dist = snappedf(min_d, 0.0001), mean_dist = snappedf(mean_d, 0.0001),
		max_dist = snappedf(max_d, 0.0001), closest = closest, dup_hashes = dup_hashes, dup_sigs = dup_sigs,
		summary = "%d pairs: min=%.3f mean=%.3f max=%.3f (thr>=%.2f), dups=%d/%d; closest: %s" % [
				pairs, min_d, mean_d, max_d, MIN_DISTINCT_DIST, dup_hashes, dup_sigs, closest],
	}


# =====================================================================================  G4: walkability + unseen stress

func _gate_walkability(built: Array) -> Dictionary:
	var bad_houses := 0
	var total_viols := 0
	var details := []
	var stair_houses := 0
	var stairs_ok := 0
	var beds_checked := 0
	var beds_wall_ok := 0
	for item: Dictionary in built:
		var r := _check_house_walk(item.plan, item.world, item.info, item.origin, item.pf)
		item.walk = r
		item.walk_violations = r.violations
		beds_checked += int(r.beds_checked)
		beds_wall_ok += int(r.beds_wall_ok)
		if (item.info.floors as Array).size() > 1:
			stair_houses += 1
			if not (r.violations as Array).any(func(s: String) -> bool: return s.begins_with("V4") or s.begins_with("V7") or s.begins_with("H1") or s.begins_with("S3")):
				stairs_ok += 1
		if not (r.violations as Array).is_empty():
			bad_houses += 1
			total_viols += (r.violations as Array).size()
			details.append("%s: %s" % [item.id, ", ".join(r.violations)])
			print("  WALK FAIL %s: %s" % [item.id, ", ".join(r.violations)])

	# Unseen stress regressions: every single V1 & V2 confirmed unseen failure case!
	var stress := _run_unseen_stress()
	var stress_fails := (stress.failures as Array).size()
	for sf: String in stress.failures:
		details.append("STRESS " + sf)
		print("  STRESS FAIL %s" % sf)

	# ---- Negative controls for G4 (fast cloned worlds) ----
	var idx_intact := 0
	var idx_2st := -1
	var idx_bed := -1
	for i in built.size():
		var item: Dictionary = built[i]
		if (item.info.floors as Array).size() > 1 and idx_2st < 0:
			idx_2st = i
		if not (item.plan as BuildingPlan).interior.is_empty() and idx_bed < 0:
			idx_bed = i

	# G4-neg-A: block front door with stone wall -> must fail V1/V2/V3.
	var neg_door := {ok = false, summary = "not run"}
	if built.size() > 0:
		var copy := _clone_item(built[idx_intact])
		var dw: Vector3i = copy.info.door_world_pos
		var df: Vector3i = copy.info.door_facing
		var lat := Vector3i(absi(df.z), 0, absi(df.x))
		var stone_id: int = _pal.groups[&"ashlar"][0]
		for u in range(-8, 9):
			for h in range(0, 34):
				for d in range(-1, 2):
					var p := dw + lat * u + Vector3i(0, h, 0) + df * d
					(copy.world as VoxelVolume).set_voxel(p.x, p.y, p.z, stone_id)
		var r := _check_house_walk(copy.plan, copy.world, copy.info, copy.origin, copy.pf)
		neg_door = {ok = not (r.violations as Array).is_empty(), violations = r.violations,
				summary = "blocked door -> %d violations (%s)" % [(r.violations as Array).size(), ", ".join(r.violations.slice(0, 3))]}

	# G4-neg-B: block stair on a 2-storey house -> must fail V4.
	var neg_stair := {ok = false, summary = "no 2-storey house"}
	if idx_2st >= 0:
		var copy := _clone_item(built[idx_2st])
		var st_arr: Array = copy.info.anchors.get(&"stairs", [])
		if not st_arr.is_empty():
			var path: Array = st_arr[0].get("path", [])
			var mid: Vector3i = path[path.size() / 2]
			var stone_id: int = _pal.groups[&"ashlar"][0]
			for dx in range(-10, 11):
				for dz in range(-10, 11):
					for dy in range(0, 26):
						(copy.world as VoxelVolume).set_voxel(mid.x + dx, mid.y + dy, mid.z + dz, stone_id)
		var r := _check_house_walk(copy.plan, copy.world, copy.info, copy.origin, copy.pf)
		var has_v4 := (r.violations as Array).any(func(s: String) -> bool: return s.begins_with("V4") or s.begins_with("V7"))
		neg_stair = {ok = has_v4, violations = r.violations,
				summary = "blocked stair -> %d violations (%s)" % [(r.violations as Array).size(), ", ".join(r.violations.slice(0, 3))]}

	# G4-neg-C: lower headroom over stair tread to +27 (< 32) -> must fail V7 or V4.
	var neg_head := {ok = false, summary = "no 2-storey house"}
	if idx_2st >= 0:
		var copy := _clone_item(built[idx_2st])
		var st_arr: Array = copy.info.anchors.get(&"stairs", [])
		if not st_arr.is_empty():
			var path: Array = st_arr[0].get("path", [])
			var mid: Vector3i = path[path.size() / 2]
			var wood_id: int = _pal.groups[&"plank"][0]
			for dx in range(-8, 9):
				for dz in range(-8, 9):
					(copy.world as VoxelVolume).set_voxel(mid.x + dx, mid.y + 27, mid.z + dz, wood_id)
		var r := _check_house_walk(copy.plan, copy.world, copy.info, copy.origin, copy.pf)
		var caught := (r.violations as Array).any(func(s: String) -> bool: return s.begins_with("V7") or s.begins_with("V4") or s.begins_with("H1"))
		neg_head = {ok = caught, violations = r.violations,
				summary = "low ceiling +27 over stair -> %d violations (%s)" % [(r.violations as Array).size(), ", ".join(r.violations.slice(0, 3))]}

	# G4-neg-D: detach a bed's wall backing -> BED_WALL must fail.
	var neg_bed := {ok = false, summary = "no bed found"}
	if idx_bed >= 0:
		var copy := _clone_item(built[idx_bed])
		var pcs: Array = copy.info.anchors.get(&"pieces", [])
		for pc: Dictionary in pcs:
			if String(pc.kind).begins_with("bed"):
				var o: Vector3i = pc.o
				var a2: Vector2i = pc.a
				var d2: Vector2i = pc.d
				var p0 := Vector2i(o.x, o.z) + d2 * (int(pc.dep) - 1)
				for i in int(pc.w):
					var wb := p0 + a2 * i + d2
					for dy in range(0, 22):
						(copy.world as VoxelVolume).set_voxel(wb.x, o.y + dy, wb.y, 0)
				break
		var r := _check_house_walk(copy.plan, copy.world, copy.info, copy.origin, copy.pf)
		var caught := (r.violations as Array).any(func(s: String) -> bool: return s.begins_with("BED_WALL"))
		neg_bed = {ok = caught, violations = r.violations,
				summary = "removed wall behind bed -> %d violations (%s)" % [(r.violations as Array).size(), ", ".join(r.violations.slice(0, 3))]}

	# G4-neg-E: brick over upper half of ground window glass (head < EYE 22) -> real voxel V10 must fail!
	var neg_window := {ok = false, summary = "no intact windowed house"}
	if built.size() > 0:
		var copy := _clone_item(built[idx_intact])
		var G: int = int(copy.info.floors[0].y)
		var wv: VoxelVolume = copy.world
		var fp: Rect2i = copy.info.footprint
		var plast_id: int = _pal.groups[&"plast"][0]
		# Replace all glass at y >= G + 18 in the ground storey with plaster (lowering window head below EYE=22).
		for y in range(G + 18, G + 32):
			for z in range(fp.position.y, fp.end.y):
				for x in range(fp.position.x, fp.end.x):
					if _glass[wv.get_voxel(x, y, z)] == 1:
						wv.set_voxel(x, y, z, plast_id)
		var r := _check_house_walk(copy.plan, wv, copy.info, copy.origin, copy.pf)
		var caught := (r.violations as Array).any(func(s: String) -> bool: return s.begins_with("V10"))
		neg_window = {ok = caught, violations = r.violations,
				summary = "lowered window head to +17 (<22) -> %d violations (%s)" % [(r.violations as Array).size(), ", ".join(r.violations.slice(0, 3))]}

	return {
		ok = bad_houses == 0 and stress_fails == 0,
		houses_ok = built.size() - bad_houses,
		houses_total = built.size(),
		stress_ok = stress.total - stress_fails,
		stress_total = stress.total,
		total_violations = total_viols,
		stairs_ok = stairs_ok,
		stair_houses = stair_houses,
		beds_wall_ok = beds_wall_ok,
		beds_checked = beds_checked,
		details = details,
		neg_door = neg_door,
		neg_stair = neg_stair,
		neg_headroom = neg_head,
		neg_bed = neg_bed,
		neg_window = neg_window,
		summary = "%d/%d houses + %d/%d unseen stress OK (%d viols), stairs %d/%d, beds-on-wall %d/%d" % [
				built.size() - bad_houses, built.size(), stress.total - stress_fails, stress.total,
				total_viols, stairs_ok, stair_houses, beds_wall_ok, beds_checked],
	}


func _run_unseen_stress() -> Dictionary:
	var cases := [
		{name = "v1_seed_82000_hearth_2st", b = {type = "cottage", lot = [0, 0, 224, 224], storeys = 2, plan_seed = 82000, facing = "south", history = [{year = -10, change = "expanded"}]}, ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 0, era = "growth"}},
		{name = "v1_seed_83310_hearth_2st", b = {type = "cottage", lot = [0, 0, 224, 224], storeys = 2, plan_seed = 83310, facing = "south"}, ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth"}},
		{name = "v1_hh6_cottage_2st", b = {type = "cottage", lot = [0, 0, 224, 224], storeys = 2, household = 6, plan_seed = 81004, facing = "east"}, ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 1, era = "growth"}},
		{name = "v1_steppe_w0_cottage", b = {type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = 700001, facing = "south"}, ctx = {culture = "steppe_riders", biome = "steppe", wealth = 0, era = "growth"}},
		{name = "v1_steppe_savanna_worn", b = {type = "farmstead", lot = [0, 0, 224, 224], storeys = 1, condition = "worn", plan_seed = 700195, facing = "north"}, ctx = {culture = "steppe_riders", biome = "savanna", wealth = 2, era = "growth"}},
		{name = "v1_clan_croft_hh4", b = {type = "croft", lot = [0, 0, 224, 224], storeys = 1, household = 4, plan_seed = 81003, facing = "west"}, ctx = {culture = "clanfolk", biome = "highland_moor", wealth = 0, era = "growth"}},
		{name = "v1_fjord_plank_stack", b = {type = "cottage", lot = [0, 0, 256, 256], storeys = 2, condition = "new", owner = 309, plan_seed = 700874, facing = "west", history = [{year = -10, change = "expanded"}], style_culture = "fjordfolk"}, ctx = {culture = "fjordfolk", biome = "archipelago", wealth = 2, era = "growth"}},
		{name = "v2_f1_hipped_slate_115", b = {type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = hash(["clanfolk", "necropolis_plain", 10]) & 0x7FFFFFFF, facing = "south"}, ctx = {culture = "clanfolk", biome = "necropolis_plain", wealth = 1, era = "growth", biome_adaptation = 1.0}},
		{name = "v2_f3_townhouse_3st", b = {type = "townhouse", lot = [0, 0, 224, 224], storeys = 3, plan_seed = hash("townhouse_3st_smax3") & 0x7FFFFFFF, facing = "south"}, ctx = {culture = "hearthfolk", biome = "temperate_meadow", wealth = 3, era = "boom", storeys_max = 3.0}},
		{name = "v2_f3_imperial_110x120", b = {type = "townhouse", lot = [0, 0, 110, 120], storeys = 2, plan_seed = 40991, facing = "south"}, ctx = {culture = "imperial", biome = "karst", wealth = 2, era = "growth"}},
		{name = "v2_f3_clan_croft_hh6", b = {type = "croft", lot = [0, 0, 224, 224], storeys = 1, household = 6, plan_seed = 30991, facing = "east"}, ctx = {culture = "clanfolk", biome = "highland_moor", wealth = 0, era = "growth"}},
		{name = "v2_f3_steppe_adapt0", b = {type = "cottage", lot = [0, 0, 224, 224], storeys = 1, plan_seed = 55991, facing = "west"}, ctx = {culture = "steppe_riders", biome = "steppe", wealth = 0, era = "growth", biome_adaptation = 0.0}},
	]
	var failures: Array = []
	for c_d: Dictionary in cases:
		var p := CottageGrammar.plan_for(c_d.b, c_d.ctx)
		if p.refused != "":
			failures.append("%s refused: %s" % [c_d.name, p.refused])
			continue
		var res := _stamp_in_world(p)
		var ool := _count_out_of_lot(res.before, (res.world as VoxelVolume).get_data(), (res.world as VoxelVolume).get_size(), res.info.lot)
		var flt := _count_floating(res.world, res.origin.y)
		var wr := _check_house_walk(p, res.world, res.info, res.origin, res.pf)
		if ool > 0 or flt > 0 or not (wr.violations as Array).is_empty():
			failures.append("%s: ool=%d flt=%d walk=%s" % [c_d.name, ool, flt, str(wr.violations)])
	return {total = cases.size(), failures = failures}


func _check_house_walk(plan: BuildingPlan, vol: VoxelVolume, info: Dictionary, origin: Vector3i, pf := {}) -> Dictionary:
	var viols: Array = []
	var floors: Array = info.floors
	var G: int = int(floors[0].y)
	var U: int = int(floors[1].y) if floors.size() > 1 else -1
	var wsz := vol.get_size()
	var street: Vector3i = info.street
	var box := (info.footprint as Rect2i).expand(Vector2i(street.x, street.z)).grow(16)
	box = box.intersection(Rect2i(0, 0, wsz.x, wsz.z))
	var W := _Walk3D.new(vol, _solid, Vector3i(box.position.x, origin.y - 2, box.position.y), Vector3i(box.end.x, (U if U > 0 else G) + 8, box.end.y), _offs)
	var reach := W.flood(street)

	# Verify CottageInterior grid covers 100% of every room (no wing/lean-to truncation!).
	if not pf.is_empty():
		var c: CottageBuilder = pf.c
		var ig: Variant = c.anchors.get(&"interior_grid", null)
		if ig is Rect2i:
			var lrooms := CottageGrammar.room_rects(plan, c)
			for rk: String in lrooms:
				var rr: Rect2i = lrooms[rk]
				if not (ig as Rect2i).encloses(rr):
					viols.append("GRID_TRUNC room %s %s not enclosed by %s" % [rk, rr, ig])

	# V1 / V2: front door opening in rotated world space.
	var dw: Vector3i = info.door_world_pos
	var df: Vector3i = info.door_facing
	var lat := Vector3i(absi(df.z), 0, absi(df.x))
	var door_w := 0
	var span_half := plan.bay / 2 + 2
	for u in range(-span_half, span_half + 1):
		var p := dw + lat * u + Vector3i(0, 10, 0)
		if not W.s(p.x, p.y, p.z):
			door_w += 1
	var door_h := 0
	while door_h < 60 and not W.s(dw.x, dw.y + door_h, dw.z):
		door_h += 1
	if door_h < DOOR_H:
		viols.append("V1 door height:%d<%d" % [door_h, DOOR_H])
	if door_w < DOOR_W:
		viols.append("V2 door width:%d<%d" % [door_w, DOOR_W])

	# D3: front steps from street -> threshold along door_facing (rise <= 4, tread going >= 4) + WalkRule.can_step check.
	var runs: Array = []
	for k in range(26, -1, -1):
		var col := Vector2i(dw.x + df.x * k, dw.z + df.z * k)
		var y := G + 2
		while y > origin.y - 3 and not W.s(col.x, y - 1, col.y):
			y -= 1
		if runs.is_empty() or int(runs[-1][0]) != y:
			runs.append([y, 1])
		else:
			runs[-1][1] = int(runs[-1][1]) + 1
	for i in range(1, runs.size()):
		var rise := int(runs[i][0]) - int(runs[i - 1][0])
		if rise > STEP:
			viols.append("D3 front step rise:%d>%d" % [rise, STEP])
		if i < runs.size() - 1 and int(runs[i][1]) < GOING:
			viols.append("D3 front step going:%d<%d" % [int(runs[i][1]), GOING])
	if not _check_approach_walk_rule(W, dw, df, origin.y, G):
		viols.append("D3 WalkRule approach blocked")

	# V3 / V6: ground rooms reached from street.
	var rooms: Dictionary = info.rooms
	for k: String in rooms:
		if k == "up":
			continue
		var rr: Rect2i = rooms[k]
		var fa := W.floor_area(rr, G)
		var ra := W.reach_area(reach, rr, G)
		if ra == 0:
			viols.append("V3 %s unreachable" % k)
		elif k == "lean" and ra / S16 < STORE_MIN_M2:
			viols.append("V6 %s standing:%.2f<%.2f m2" % [k, ra / S16, STORE_MIN_M2])
		elif k != "lean" and ra / S16 < maxf(ROOM_MIN_M2, ROOM_SHARE * fa / S16):
			viols.append("V6 %s standing:%.2f of %.2f m2" % [k, ra / S16, fa / S16])

	# V4 / V6 / V7 / H1 / S1 / S3: upper storey and stairs (when upper floor still stands).
	if U > 0:
		var up: Rect2i = rooms.up
		var fa := W.floor_area(up, U)
		var ra := W.reach_area(reach, up, U)
		if ra == 0:
			viols.append("V4 upper unreachable")
		elif ra / S16 < maxf(ROOM_MIN_M2, ROOM_SHARE * fa / S16):
			viols.append("V6 upper standing:%.2f of %.2f m2" % [ra / S16, fa / S16])
		var links: Array = info.stair_links
		if links.is_empty():
			viols.append("V4 no stair_links")
		var main_r: Rect2i = rooms.main
		var min_head := 999
		var treads := 0
		for p: Vector3i in reach:
			if p.y > G + 1 and p.y < U and main_r.has_point(Vector2i(p.x, p.z)) and W.s(p.x, p.y - 1, p.z):
				treads += 1
				min_head = mini(min_head, W.head(p.x, p.y, p.z))
		if treads > 0 and min_head < HEAD:
			viols.append("V7 stair headroom:%d<%d" % [min_head, HEAD])
		# H1 at stair foot.
		var feet: Array[Vector2i] = []
		for st: Dictionary in info.anchors.get(&"stairs", []):
			for q: Vector2i in st.get("foot", []):
				feet.append(q)
		var low := 0
		var low_info := ""
		var ceil_cache := {}
		for p: Vector3i in reach:
			if p.y != G:
				continue
			var near_foot := false
			for q: Vector2i in feet:
				if Vector2(p.x - q.x, p.z - q.y).length() <= 12.0:
					near_foot = true
					break
			if not near_foot:
				continue
			var mh := 999
			var mcol := Vector2i.ZERO
			for o: Vector2i in _offs:
				var col := Vector2i(p.x + o.x, p.z + o.y)
				if not ceil_cache.has(col):
					var kk := 0
					while kk < 80 and not W.s(col.x, G + kk, col.y):
						kk += 1
					ceil_cache[col] = kk
				if int(ceil_cache[col]) >= STEP:
					if int(ceil_cache[col]) < mh:
						mh = int(ceil_cache[col])
						mcol = col
			if mh < CAP_H + STEP:
				low += 1
				var vid := vol.get_voxel(mcol.x, G + mh, mcol.y)
				low_info = "at %s col=%s clear=%d id=%d" % [p, mcol, mh, vid]
		if low > 0:
			viols.append("H1 stair foot headroom:%d stands<30 (%s)" % [low, low_info])
		# S3 stair width >= 16 (owner's bar!) + verify clear tread voxels + S1 rise <= 4.
		for st: Dictionary in info.anchors.get(&"stairs", []):
			if not st.is_empty():
				if int(st.get("width", 0)) < STAIR_MIN_W:
					viols.append("S3 stair width:%d<%d" % [int(st.width), STAIR_MIN_W])
				if float(st.get("rise", 99.0)) > float(STEP) + 0.01:
					viols.append("S1 stair rise:%.2f>4" % float(st.rise))
				# Verify clear voxel width on the middle stair tread (no chimney/wall cutting into treads).
				var path: Array = st.get("path", [])
				if not path.is_empty():
					var mid: Vector3i = path[path.size() / 2]
					var span_x := 0
					for dx in range(-12, 13):
						if not W.s(mid.x + dx, mid.y + 4, mid.z):
							span_x += 1
					var span_z := 0
					for dz in range(-12, 13):
						if not W.s(mid.x, mid.y + 4, mid.z + dz):
							span_z += 1
					if maxi(span_x, span_z) < STAIR_MIN_W:
						viols.append("S3 stair voxel clear width:%d<%d" % [maxi(span_x, span_z), STAIR_MIN_W])

	# Inhabited vs uninhabited checks (V8, V11, V12, V13, beds-against-wall, role pieces).
	var lived_in := not plan.interior.is_empty()
	var notes: PackedStringArray = info.anchors.get(&"interior_log", PackedStringArray())
	var pcs: Array = info.anchors.get(&"pieces", [])
	var beds_checked := 0
	var beds_wall_ok := 0
	if lived_in:
		var uses: Array = info.anchors.get(&"uses", [])
		var dy_off := int(info.local.dy)
		var unreached: Array = []
		for u: Dictionary in uses:
			var uy := int(u.y) + dy_off
			var ok := false
			for p: Vector2i in u.at:
				if W.near(reach, p, uy, REACH) or W.near(reach, p, uy + 1, REACH):
					ok = true
					break
			if not ok:
				unreached.append(String(u.get("kind", "?")))
		if not unreached.is_empty():
			viols.append("V8 unreached:%s" % str(unreached))
		var piece_count := 0
		var sleeps := 0
		var has_table := false
		for s: String in notes:
			if s.contains(" at "):
				piece_count += 1
				if s.begins_with("bed_double ") or s.begins_with("bed_double_side ") or s.begins_with("bed_pallet_double ") or s.begins_with("bed_pallet_double_side ") or s.begins_with("bed_bunk ") or s.begins_with("bed_box "):
					sleeps += 2
				elif s.begins_with("bed ") or s.begins_with("bed_side ") or s.begins_with("bed_pallet ") or s.begins_with("bed_pallet_side "):
					sleeps += 1
				elif s.begins_with("table "):
					has_table = true
			elif s.begins_with("overhang "):
				viols.append("V13 %s" % s)
			elif s.begins_with("household bounded"):
				viols.append("V12 %s" % s)
		if piece_count < 6:
			viols.append("V11 sparse:%d<6" % piece_count)
		var hh := int(plan.interior.get("household", 1))
		if sleeps < hh:
			viols.append("V12 beds:%d<%d" % [sleeps, hh])
		if not has_table:
			viols.append("V12 no table")
		# Check every bed stands against a solid wall!
		for pc: Dictionary in pcs:
			if String(pc.kind).begins_with("bed"):
				beds_checked += 1
				var o: Vector3i = pc.o
				var a2: Vector2i = pc.a
				var d2: Vector2i = pc.d
				var p0 := Vector2i(o.x, o.z) + d2 * (int(pc.dep) - 1)
				var wall_hits := 0
				for i in int(pc.w):
					var wb := p0 + a2 * i + d2
					if W.s(wb.x, o.y + 6, wb.y):
						wall_hits += 1
				if wall_hits >= int(pc.w) - 1:
					beds_wall_ok += 1
				else:
					viols.append("BED_WALL %s only %d/%d wall cols" % [pc.kind, wall_hits, int(pc.w)])
		# Role-specific furniture presence & workshop cohesion for smithy_house and shop_house.
		var role_name: StringName = plan.interior.get("role", &"")
		if role_name == &"smith":
			var forge_room := &""
			var quench_room := &""
			for pc: Dictionary in pcs:
				if pc.kind == &"forge":
					forge_room = pc.room
				elif pc.kind == &"quench":
					quench_room = pc.room
			for req: String in ["forge ", "anvil ", "quench "]:
				if not Array(notes).any(func(s: String) -> bool: return s.begins_with(req) and s.contains(" at ")):
					viols.append("ROLE_SMITH missing %s" % req.strip_edges())
			if forge_room == &"lean" and quench_room != &"" and quench_room != &"lean":
				viols.append("ROLE_SMITH quench spilled out of lean-to into %s" % quench_room)
		elif role_name == &"shopkeeper":
			if not Array(notes).any(func(s: String) -> bool: return s.begins_with("counter ") and s.contains(" at ")):
				viols.append("ROLE_SHOP missing counter")
	else:
		# Uninhabited (abandoned / burned / ruined): must NOT be furnished.
		if not pcs.is_empty():
			viols.append("UNINHABITED has %d furniture pieces" % pcs.size())

	# V10: real voxel-measured ground window head height above floor G on intact non-abandoned houses!
	if plan.condition in [&"new", &"worn", &"rebuilt"] and not bool(plan.damage.get("abandoned", false)):
		var has_ground_win := false
		for side: String in plan.facade:
			if (plan.facade[side] as Array).has("window"):
				has_ground_win = true
				break
		if has_ground_win:
			var max_glass_y := -1
			var fp: Rect2i = info.footprint
			for y in range(G, mini(wsz.y, G + 34)):
				for z in range(fp.position.y, fp.end.y):
					for x in range(fp.position.x, fp.end.x):
						if _glass[vol.get_voxel(x, y, z)] == 1:
							max_glass_y = y
							break
					if max_glass_y == y:
						break
			var head_above := max_glass_y - (G - 1) if max_glass_y >= G else 0
			if head_above < EYE:
				viols.append("V10 window head:%d<%d" % [head_above, EYE])

	return {violations = viols, reach = reach, beds_checked = beds_checked, beds_wall_ok = beds_wall_ok}


## Verify the outdoor approach street -> threshold using WalkRule (walk_rule.gd).
func _check_approach_walk_rule(W: _Walk3D, dw: Vector3i, df: Vector3i, ground_y: int, G: int) -> bool:
	var lat := Vector3i(absi(df.z), 0, absi(df.x))
	var nx := 24
	var nz := 36
	var gh := PackedInt32Array()
	gh.resize(nx * nz)
	var ball := PackedByteArray()
	ball.resize(nx * nz)
	for iz in nz:
		var dist := 28 - iz
		for ix in nx:
			var u := ix - 12
			var wx := dw.x + df.x * dist + lat.x * u
			var wz := dw.z + df.z * dist + lat.z * u
			var y := G + 2
			while y > ground_y - 3 and not W.s(wx, y - 1, wz):
				y -= 1
			gh[iz * nx + ix] = y - 1
			var blk := 0
			for k in range(STEP, CAP_H):
				if W.s(wx, y + k, wz):
					blk = 1
					break
			ball[iz * nx + ix] = blk
	var rest := WalkRule.rest_heights(gh, nx, nz)
	var feas := WalkRule.feasible(ball, gh, rest, nx, nz)
	for iz in range(6, 28):
		if feas[iz * nx + 12] == 0:
			return false
		if not WalkRule.can_step(feas, rest, nx, nz, Vector2i(12, iz), Vector2i(12, iz + 1)):
			return false
	return true


# =====================================================================================  G5: orientation

func _gate_orientation(built: Array) -> Dictionary:
	var errs: Array = []
	var facings_seen := {}
	for item: Dictionary in built:
		var e := _check_one_orientation(item.plan, item.world, item.info)
		if not e.is_empty():
			errs.append("%s: %s" % [item.id, ", ".join(e)])
		facings_seen[String(item.plan.facing)] = true
	if built.size() >= 24 and facings_seen.size() < 4:
		errs.append("only %d/4 cardinal facings covered: %s" % [facings_seen.size(), str(facings_seen.keys())])

	# Test ctx.roads inference for all 4 directions + ctx.centre inference.
	var road_cases := [
		{name = "road_south", roads = [{from = [-50, 260], end = [300, 260]}], expect = &"south"},
		{name = "road_north", roads = [{from = [-50, -40], end = [300, -40]}], expect = &"north"},
		{name = "road_east", roads = [{from = [260, -50], end = [260, 300]}], expect = &"east"},
		{name = "road_west", roads = [{from = [-40, -50], end = [-40, 300]}], expect = &"west"},
	]
	var infer_ok := 0
	for rc: Dictionary in road_cases:
		var p := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], plan_seed = 777},
				{culture = "hearthfolk", biome = "temperate_meadow", roads = rc.roads})
		if p.facing == rc.expect:
			infer_ok += 1
		else:
			errs.append("%s inferred %s != %s" % [rc.name, p.facing, rc.expect])
	var pc := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], plan_seed = 777},
			{culture = "hearthfolk", biome = "temperate_meadow", centre = [500, 112]})
	if pc.facing == &"east":
		infer_ok += 1
	else:
		errs.append("centre inference gave %s != east" % pc.facing)

	# Invalid / empty / null b.facing must fall back to centre/road inference and stamp cleanly inside lot!
	var invalid_ok := 0
	for bad_f: Variant in ["", null, "northeast"]:
		var pi := CottageGrammar.plan_for({type = "cottage", lot = [0, 0, 224, 224], plan_seed = 5004, facing = bad_f},
				{culture = "hearthfolk", biome = "temperate_meadow", centre = [500, 112]})
		if pi.facing != &"east":
			errs.append("invalid facing=%s gave %s != east" % [str(bad_f), pi.facing])
			continue
		var res := _stamp_in_world(pi)
		var ool := _count_out_of_lot(res.before, (res.world as VoxelVolume).get_data(), (res.world as VoxelVolume).get_size(), res.info.lot)
		var oe := _check_one_orientation(pi, res.world, res.info)
		if ool == 0 and oe.is_empty():
			invalid_ok += 1
		else:
			errs.append("invalid facing=%s failed stamp (ool=%d errs=%s)" % [str(bad_f), ool, str(oe)])

	# Negative control: stamp a south-facing plan with forced north facing -> orientation check must fail.
	var neg := {ok = false, summary = "not run"}
	if built.size() > 0:
		var src: Dictionary = built[0]
		var wrong_f := &"north" if src.plan.facing == &"south" else &"south"
		var bad := _stamp_in_world(src.plan, {force_facing = wrong_f})
		var ne := _check_one_orientation(bad.plan, bad.world, bad.info)
		neg = {ok = not ne.is_empty(), errors = ne,
				summary = "forced facing %s on %s plan -> %s" % [wrong_f, src.plan.facing, ", ".join(ne)]}

	return {
		ok = errs.is_empty(),
		facings = facings_seen.keys(),
		infer_ok = infer_ok,
		invalid_fallback_ok = invalid_ok,
		errors = errs,
		neg = neg,
		summary = "%d/%d oriented OK, facings=%s, infer %d/5, invalid-facing fallback %d/3" % [
				built.size() - mini(built.size(), errs.size()), built.size(), str(facings_seen.keys()), infer_ok, invalid_ok],
	}


func _check_one_orientation(plan: BuildingPlan, vol: VoxelVolume, info: Dictionary) -> Array:
	var errs: Array = []
	if not CottageGrammar.FACINGS.has(plan.facing):
		errs.append("invalid plan.facing %s" % plan.facing)
		return errs
	var want_dir: Vector3i = CottageGrammar.FACINGS[plan.facing]
	if info.door_facing != want_dir:
		errs.append("door_facing %s != expected %s" % [info.door_facing, want_dir])
	if info.facing != plan.facing:
		errs.append("info.facing %s != plan.facing %s" % [info.facing, plan.facing])
	var dw: Vector3i = info.door_world_pos
	var st: Vector3i = info.street
	var delta := st - dw
	if Vector3i(signi(delta.x), 0, signi(delta.z)) != want_dir:
		errs.append("street %s not in front of door %s along %s" % [st, dw, want_dir])
	var lot: Rect2i = info.lot
	if not lot.has_point(Vector2i(st.x, st.z)):
		errs.append("street %s outside lot %s" % [st, lot])
	var main_r: Rect2i = info.rooms.main
	var inside_pt := Vector2i(dw.x - want_dir.x * 6, dw.z - want_dir.z * 6)
	var outside_pt := Vector2i(dw.x + want_dir.x * 4, dw.z + want_dir.z * 4)
	if not main_r.has_point(inside_pt):
		errs.append("inward point %s not in main room %s" % [inside_pt, main_r])
	if main_r.has_point(outside_pt):
		errs.append("outward point %s still inside main room %s" % [outside_pt, main_r])
	return errs


# =====================================================================================  G6: geometry

func _gate_geometry(built: Array) -> Dictionary:
	var out_lot_tot := 0
	var float_tot := 0
	var clip_tot := 0
	var pad_hollow_tot := 0
	var overhead_tot := 0
	var errs: Array = []
	for item: Dictionary in built:
		var lot: Rect2i = item.info.lot
		var fp: Rect2i = item.info.footprint
		if not lot.encloses(fp):
			errs.append("%s footprint %s not enclosed by lot %s" % [item.id, fp, lot])
		var ool := _count_out_of_lot(item.before, (item.world as VoxelVolume).get_data(), (item.world as VoxelVolume).get_size(), lot)
		out_lot_tot += ool
		if ool > 0:
			errs.append("%s wrote %d voxels outside lot" % [item.id, ool])
		var flt := _count_floating(item.world, item.origin.y)
		float_tot += flt
		if flt > 0:
			errs.append("%s has %d floating voxels" % [item.id, flt])
		var clp := _count_piece_clipping(item.info)
		clip_tot += clp
		if clp > 0:
			errs.append("%s has %d overlapping piece cells" % [item.id, clp])
		var pad_chk := _check_pad_and_sky(item.world, item.info, item.origin.y, item.pf)
		pad_hollow_tot += int(pad_chk.hollow)
		overhead_tot += int(pad_chk.overhead)
		if int(pad_chk.hollow) > 0:
			errs.append("%s pad has %d hollow voxels under stands" % [item.id, pad_chk.hollow])
		if int(pad_chk.overhead) > 0:
			errs.append("%s left %d overhead cliff voxels above house" % [item.id, pad_chk.overhead])

	# Dedicated overhead-rock-shelf clearing test over house 0's footprint + street (V1 #9):
	if built.size() > 0:
		var src0: Dictionary = built[0]
		var fp0: Rect2i = src0.info.footprint
		var wsz0: Vector3i = (src0.world as VoxelVolume).get_size()
		var w_cliff := VoxelVolume.new()
		w_cliff.create(wsz0)
		_pal.apply_to(w_cliff)
		w_cliff.fill_box(Vector3i(0, 0, 0), Vector3i(wsz0.x - 1, src0.origin.y - 1, wsz0.z - 1), _pal.groups[&"dirt"][0])
		# Place a 3-voxel-thick stone cliff slab directly over the house footprint at y = wsz0.y - 12.
		w_cliff.fill_box(Vector3i(fp0.position.x, wsz0.y - 12, fp0.position.y),
				Vector3i(fp0.end.x - 1, wsz0.y - 10, fp0.end.y - 1), _pal.groups[&"stone"][0])
		var info_cliff := CottageGrammar.stamp(src0.plan, src0.pf, w_cliff, src0.origin)
		var chk_cliff := _check_pad_and_sky(w_cliff, info_cliff, src0.origin.y, src0.pf)
		var flt_cliff := _count_floating(w_cliff, src0.origin.y)
		overhead_tot += int(chk_cliff.overhead)
		if int(chk_cliff.overhead) > 0 or flt_cliff > 0:
			errs.append("overhead cliff shelf test failed (overhead=%d floating=%d)" % [chk_cliff.overhead, flt_cliff])

	# Negative control G6-neg-A: write 1 voxel outside the lot -> containment must fail.
	var neg_lot := {ok = false, summary = "not run"}
	if built.size() > 0:
		var copy := _clone_item(built[0])
		var lot: Rect2i = copy.info.lot
		(copy.world as VoxelVolume).set_voxel(lot.position.x - 2, copy.origin.y + 5, lot.position.y + 10, _pal.groups[&"ashlar"][0])
		var ool := _count_out_of_lot(copy.before, (copy.world as VoxelVolume).get_data(), (copy.world as VoxelVolume).get_size(), lot)
		neg_lot = {ok = ool > 0, count = ool, summary = "1 out-of-lot voxel -> detected %d" % ool}

	# Negative control G6-neg-B: place a floating 2x2x2 block in mid-air -> floating check must fail.
	var neg_float := {ok = false, summary = "not run"}
	if built.size() > 0:
		var copy := _clone_item(built[0])
		var wsz: Vector3i = (copy.world as VoxelVolume).get_size()
		var stone_id: int = _pal.groups[&"ashlar"][0]
		for dx in 2:
			for dy in 2:
				for dz in 2:
					(copy.world as VoxelVolume).set_voxel(wsz.x / 2 + dx, wsz.y - 6 + dy, wsz.z / 2 + dz, stone_id)
		var flt := _count_floating(copy.world, copy.origin.y)
		neg_float = {ok = flt == 8, count = flt, summary = "8 floating voxels injected -> detected %d" % flt}

	# Negative control G6-neg-C: inject overlapping piece into anchors.pieces -> piece_clipping must catch it!
	var neg_clip := {ok = false, summary = "not run"}
	if built.size() > 0:
		var pcs_copy: Array = (built[0].info.anchors.get(&"pieces", []) as Array).duplicate(true)
		if not pcs_copy.is_empty():
			pcs_copy.append(pcs_copy[0].duplicate(true))
		var fake_info := {anchors = {pieces = pcs_copy}}
		var clp := _count_piece_clipping(fake_info)
		neg_clip = {ok = clp > 0, count = clp, summary = "overlapping piece injected -> detected %d overlap cells" % clp}

	# Negative control G6-neg-D: carve cavity under street stand -> pad solidity check must catch it!
	var neg_pad := {ok = false, summary = "not run"}
	if built.size() > 0:
		var copy := _clone_item(built[0])
		var st: Vector3i = copy.info.street
		(copy.world as VoxelVolume).fill_box(Vector3i(st.x, copy.origin.y - 6, st.z), Vector3i(st.x, copy.origin.y - 2, st.z), 0)
		var pc := _check_pad_and_sky(copy.world, copy.info, copy.origin.y, copy.pf)
		neg_pad = {ok = int(pc.hollow) == 5, count = pc.hollow, summary = "5-vox cavity carved under street -> detected %d" % pc.hollow}

	return {
		ok = errs.is_empty(),
		out_of_lot = out_lot_tot,
		floating = float_tot,
		piece_clipping = clip_tot,
		pad_hollow = pad_hollow_tot,
		overhead_cliff = overhead_tot,
		errors = errs,
		neg_lot = neg_lot,
		neg_float = neg_float,
		neg_clip = neg_clip,
		neg_pad = neg_pad,
		summary = "out_of_lot=%d, floating=%d, clip=%d, pad_hollow=%d, overhead=%d across %d houses" % [
				out_lot_tot, float_tot, clip_tot, pad_hollow_tot, overhead_tot, built.size()],
	}


func _check_pad_and_sky(vol: VoxelVolume, info: Dictionary, ground_y: int, pf: Dictionary) -> Dictionary:
	var hollow := 0
	var overhead := 0
	var wsz := vol.get_size()
	var st: Vector3i = info.street
	# Check >= 8 deep solid under street stand + 4 cardinal neighbors, plus house footprint corners & centre.
	var fp: Rect2i = info.footprint
	var check_pts: Array[Vector2i] = [
		Vector2i(st.x, st.z), Vector2i(st.x + 2, st.z), Vector2i(st.x - 2, st.z),
		Vector2i(st.x, st.z + 2), Vector2i(st.x, st.z - 2),
		fp.get_center(), fp.position + Vector2i(4, 4), fp.end - Vector2i(5, 5),
	]
	for pt: Vector2i in check_pts:
		if pt.x < 0 or pt.y < 0 or pt.x >= wsz.x or pt.y >= wsz.z:
			continue
		for dy in range(1, 9):
			if ground_y - dy >= 0 and _solid[vol.get_voxel(pt.x, ground_y - dy, pt.y)] == 0:
				hollow += 1
	# Check no overhanging rock shelf survives above house roof + 6.
	var roof_top_w := ground_y + (int(pf.hi.y) - int(pf.y0)) + 6
	if roof_top_w < wsz.y - 1:
		for z in range(fp.position.y, fp.end.y, 4):
			for x in range(fp.position.x, fp.end.x, 4):
				if vol.get_column_top(x, z) > roof_top_w:
					overhead += 1
	return {hollow = hollow, overhead = overhead}


func _count_out_of_lot(before: PackedByteArray, after: PackedByteArray, sz: Vector3i, lot: Rect2i) -> int:
	var sx := sz.x
	var szz := sz.z
	var sy := sz.y
	var stride_y := sx * szz
	var bad := 0
	var lx0 := mini(sx, maxi(0, lot.position.x))
	var lx1 := mini(sx, maxi(0, lot.end.x))
	for y in sy:
		var yb := y * stride_y
		for z in szz:
			var row := yb + z * sx
			if z < lot.position.y or z >= lot.end.y:
				if before.slice(row, row + sx) != after.slice(row, row + sx):
					for x in sx:
						if before[row + x] != after[row + x]:
							bad += 1
			else:
				if lx0 > 0 and before.slice(row, row + lx0) != after.slice(row, row + lx0):
					for x in range(0, lx0):
						if before[row + x] != after[row + x]:
							bad += 1
				if lx1 < sx and before.slice(row + lx1, row + sx) != after.slice(row + lx1, row + sx):
					for x in range(lx1, sx):
						if before[row + x] != after[row + x]:
							bad += 1
	return bad


## 6-connected BFS from ground (y == ground_y): returns count of disconnected floating non-air voxels above ground.
func _count_floating(vol: VoxelVolume, ground_y: int) -> int:
	var sz := vol.get_size()
	var sx := sz.x
	var sy := sz.y
	var szz := sz.z
	var stride_y := sx * szz
	var data := vol.get_data()
	var vis := PackedByteArray()
	vis.resize(data.size())
	var q := PackedInt32Array()
	var y_seed := ground_y
	var ybase := y_seed * stride_y
	var active_cols: Array[Vector2i] = []
	var col_tops := PackedInt32Array()
	for z in szz:
		var row := ybase + z * sx
		for x in sx:
			var top_y := vol.get_column_top(x, z)
			if top_y < y_seed:
				continue
			active_cols.append(Vector2i(x, z))
			col_tops.append(top_y)
			var idx := row + x
			if data[idx] != 0 and data[idx - stride_y] != 0:
				vis[idx] = 1
				q.append(idx)
	var head := 0
	while head < q.size():
		var idx := q[head]
		head += 1
		var x := idx % sx
		var rem := idx / sx
		var z := rem % szz
		var y := rem / szz
		if x + 1 < sx and vis[idx + 1] == 0 and data[idx + 1] != 0:
			vis[idx + 1] = 1; q.append(idx + 1)
		if x > 0 and vis[idx - 1] == 0 and data[idx - 1] != 0:
			vis[idx - 1] = 1; q.append(idx - 1)
		if z + 1 < szz and vis[idx + sx] == 0 and data[idx + sx] != 0:
			vis[idx + sx] = 1; q.append(idx + sx)
		if z > 0 and vis[idx - sx] == 0 and data[idx - sx] != 0:
			vis[idx - sx] = 1; q.append(idx - sx)
		if y + 1 < sy and vis[idx + stride_y] == 0 and data[idx + stride_y] != 0:
			vis[idx + stride_y] = 1; q.append(idx + stride_y)
		if y > y_seed and vis[idx - stride_y] == 0 and data[idx - stride_y] != 0:
			vis[idx - stride_y] = 1; q.append(idx - stride_y)
	var flt := 0
	for ci in active_cols.size():
		var col := active_cols[ci]
		var top_y := col_tops[ci]
		var base := col.x + sx * col.y
		for y in range(y_seed, top_y + 1):
			var idx := base + y * stride_y
			if data[idx] != 0 and vis[idx] == 0:
				flt += 1
	return flt


func _count_piece_clipping(info: Dictionary) -> int:
	var occ := {}
	var overlap := 0
	for pc: Dictionary in info.anchors.get(&"pieces", []):
		var o: Vector3i = pc.o
		var a2: Vector2i = pc.a
		var d2: Vector2i = pc.d
		for i in int(pc.w):
			for j in int(pc.dep):
				var p := Vector2i(o.x, o.z) + a2 * i + d2 * j
				var key := Vector3i(p.x, o.y, p.y)
				if occ.has(key):
					overlap += 1
				occ[key] = true
	return overlap


# =====================================================================================  G7: collision coverage

func _gate_collision(built: Array) -> Dictionary:
	var total_stands := 0
	var missing_stands := 0
	var max_err := 0.0
	var bad_houses := 0
	var errs: Array = []
	for item: Dictionary in built:
		var r: Dictionary = await _check_house_collision(item.world, item.walk.reach, false)
		total_stands += int(r.checked)
		missing_stands += int(r.missing)
		max_err = maxf(max_err, float(r.max_err))
		if int(r.missing) > 0:
			bad_houses += 1
			errs.append("%s: %d/%d stands missing collision" % [item.id, r.missing, r.checked])

	# Negative control: omit collision body -> 100% of checked stands must miss collision.
	var neg := {ok = false, summary = "not run"}
	if built.size() > 0:
		var rneg: Dictionary = await _check_house_collision(built[0].world, built[0].walk.reach, true)
		neg = {ok = int(rneg.checked) > 0 and int(rneg.missing) == int(rneg.checked),
				missing = rneg.missing, checked = rneg.checked,
				summary = "no collision body -> %d/%d stands missed (100%% caught)" % [rneg.missing, rneg.checked]}

	return {
		ok = missing_stands == 0 and total_stands > 0,
		checked_stands = total_stands,
		missing_stands = missing_stands,
		max_err_m = snappedf(max_err, 0.00001),
		houses_ok = built.size() - bad_houses,
		errors = errs,
		neg = neg,
		summary = "%d/%d houses OK, %d/%d stands covered within %.3fm (max_err=%.5fm)" % [
				built.size() - bad_houses, built.size(), total_stands - missing_stands, total_stands, COLLISION_TOL_M, max_err],
	}


func _check_house_collision(vol: VoxelVolume, reach: Dictionary, omit_collision: bool) -> Dictionary:
	var holder := Node3D.new()
	root.add_child(holder)
	var sz := vol.get_size()
	if not omit_collision:
		var faces := vol.build_collision(Vector2i(0, 0), Vector2i(sz.x, sz.z), VOX, Vector3.ZERO)
		if not faces.is_empty():
			var shape := ConcavePolygonShape3D.new()
			shape.set_faces(faces)
			shape.backface_collision = true
			var body := StaticBody3D.new()
			body.collision_layer = 1
			body.collision_mask = 0
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)
			holder.add_child(body)
	await physics_frame
	await physics_frame
	var space := holder.get_world_3d().direct_space_state
	var checked := 0
	var missing := 0
	var max_err := 0.0
	for p: Vector3i in reach:
		if _solid[vol.get_voxel(p.x, p.y - 1, p.z)] == 0:
			continue
		checked += 1
		var from := Vector3(p.x + 0.5, p.y + 1.5, p.z + 0.5) * VOX
		var to := Vector3(p.x + 0.5, p.y - 1.5, p.z + 0.5) * VOX
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
		if hit.is_empty():
			missing += 1
		else:
			var err := absf((hit.position as Vector3).y - p.y * VOX)
			max_err = maxf(max_err, err)
			if err > COLLISION_TOL_M:
				missing += 1
	holder.queue_free()
	await physics_frame
	return {checked = checked, missing = missing, max_err = max_err}


# =====================================================================================  G8: multiplayer-ready static lint

func _gate_mp_lint() -> Dictionary:
	var dirs := ["res://grammar", "res://hamlet", "res://villagers", "res://nav", "res://world", "res://world/plans"]
	var skip_files := ["weather.gd"]
	var files_checked := 0
	var hits: Array = []
	for d: String in dirs:
		var da := DirAccess.open(d)
		if da == null:
			continue
		da.list_dir_begin()
		var fn := da.get_next()
		while fn != "":
			if fn.ends_with(".gd") and not (fn in skip_files):
				var path := d.path_join(fn)
				var txt := FileAccess.get_file_as_string(path)
				files_checked += 1
				for h: String in _lint_source(path, txt):
					hits.append(h)
			fn = da.get_next()
	var neg_hits := _lint_source("synthetic.gd", "func bad():\n\trandomize()\n\tvar p = Player.instance\n\tvar x = randf()\n")
	var neg := {ok = neg_hits.size() >= 3, hits = neg_hits,
			summary = "synthetic bad source -> %d violations caught" % neg_hits.size()}
	return {ok = hits.is_empty(), files_checked = files_checked, hits = hits, neg = neg,
			summary = "%d files scanned, %d multiplayer/determinism lint hits" % [files_checked, hits.size()]}


func _lint_source(path: String, txt: String) -> Array:
	var bad: Array = []
	var patterns := [
		["player_singleton", RegEx.create_from_string("\\b(Player\\.instance|GlobalPlayer|get_node\\(\"/root/Player\"|get_tree\\(\\)\\.get_first_node_in_group\\(&?\"player\")")],
		["global_rng", RegEx.create_from_string("(?<!\\.)\\b(randomize|randf|randi|randf_range|randi_range)\\s*\\(")],
	]
	var lines := txt.split("\n")
	for li in lines.size():
		var code := lines[li].get_slice("#", 0)
		for pat: Array in patterns:
			if (pat[1] as RegEx).search(code) != null:
				bad.append("%s:%d [%s] %s" % [path, li + 1, pat[0], code.strip_edges()])
	return bad


# =====================================================================================  3D capsule flood (from walkability.gd)

class _Walk3D:
	var vol: VoxelVolume
	var solid: PackedByteArray
	var sx: int
	var sz: int
	var bx0: int
	var bz0: int
	var bw: int
	var bd: int
	var lo: Vector3i
	var stands := {}

	func _init(v: VoxelVolume, s_tab: PackedByteArray, bmin: Vector3i, bmax: Vector3i, offs: Array[Vector2i]) -> void:
		vol = v
		solid = s_tab
		lo = bmin
		var vs := v.get_size()
		sx = vs.x
		sz = vs.z
		bx0 = maxi(0, bmin.x)
		bz0 = maxi(0, bmin.z)
		bw = mini(sx, bmax.x) - bx0
		bd = mini(sz, bmax.z) - bz0
		var data := v.get_data()
		var ny := mini(vs.y, bmax.y + CAP_H + 2) - lo.y
		var pre := PackedInt32Array()
		pre.resize(bw * bd * (ny + 1))
		for lz in bd:
			var wz := bz0 + lz
			for lx in bw:
				var wx := bx0 + lx
				var base := (lz * bw + lx) * (ny + 1)
				var acc := 0
				pre[base] = 0
				var col_off := wx + sx * wz
				var sy_stride := sx * sz
				for k in ny:
					acc += solid[data[col_off + sy_stride * (lo.y + k)]]
					pre[base + k + 1] = acc
		var tops := {}
		for lz in bd:
			for lx in bw:
				var base := (lz * bw + lx) * (ny + 1)
				var ys := PackedInt32Array()
				for k in range(1, mini(ny - CAP_H, bmax.y - lo.y)):
					if pre[base + k] - pre[base + k - 1] == 1 and pre[base + k + 1] - pre[base + k] == 0:
						ys.append(k)
				if not ys.is_empty():
					tops[Vector2i(lx, lz)] = ys
		var sup: Array[Vector2i] = []
		for dz in range(-2, 3):
			for dx in range(-2, 3):
				if dx * dx + dz * dz <= 6:
					sup.append(Vector2i(dx, dz))
		for lz in range(5, bd - 5):
			for lx in range(5, bw - 5):
				var cand := {}
				for so: Vector2i in sup:
					var t: Variant = tops.get(Vector2i(lx + so.x, lz + so.y))
					if t != null:
						for k: int in t:
							cand[k] = true
				if cand.is_empty():
					continue
				var base := (lz * bw + lx) * (ny + 1)
				var ys := PackedInt32Array()
				for k: int in cand:
					if pre[base + k + CAP_H] - pre[base + k] != 0:
						continue
					var ok := true
					for of: Vector2i in offs:
						var b2 := ((lz + of.y) * bw + lx + of.x) * (ny + 1)
						if pre[b2 + k + CAP_H] - pre[b2 + k + STEP] != 0:
							ok = false
							break
					if ok:
						ys.append(lo.y + k)
				if not ys.is_empty():
					ys.sort()
					stands[Vector2i(bx0 + lx, bz0 + lz)] = ys

	func s(x: int, y: int, z: int) -> bool:
		if x < 0 or z < 0 or x >= sx or z >= sz or y < 0 or y >= vol.get_size().y:
			return false
		return solid[vol.get_voxel(x, y, z)] == 1

	func head(x: int, y: int, z: int) -> int:
		var k := 0
		while k < 80 and not s(x, y + k, z):
			k += 1
		return k

	func flood(seed: Vector3i) -> Dictionary:
		var best := Vector3i(-1, -1, -1)
		var bd := 1 << 30
		for dz in range(-12, 13):
			for dx in range(-12, 13):
				var col := Vector2i(seed.x + dx, seed.z + dz)
				if stands.has(col):
					for y: int in stands[col]:
						var d := dx * dx + dz * dz + (y - seed.y) * (y - seed.y)
						if d < bd:
							bd = d
							best = Vector3i(col.x, y, col.y)
		var seen := {}
		if best.x < 0:
			return seen
		seen[best] = true
		var q: Array[Vector3i] = [best]
		var h := 0
		while h < q.size():
			var p := q[h]
			h += 1
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var col := Vector2i(p.x + d.x, p.z + d.y)
				if not stands.has(col):
					continue
				for y: int in stands[col]:
					if y - p.y > STEP or p.y - y > CAP_H:
						continue
					var n := Vector3i(col.x, y, col.y)
					if not seen.has(n):
						seen[n] = true
						q.append(n)
		return seen

	func floor_area(r: Rect2i, y: int) -> int:
		var n := 0
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if s(x, y - 1, z):
					n += 1
		return n

	func reach_area(seen: Dictionary, r: Rect2i, y: int) -> int:
		var n := 0
		for z in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if seen.has(Vector3i(x, y, z)) or seen.has(Vector3i(x, y + 1, z)):
					n += 1
		return n

	func near(seen: Dictionary, p: Vector2i, y: int, rad: int) -> bool:
		for dz in range(-rad, rad + 1):
			for dx in range(-rad, rad + 1):
				if dx * dx + dz * dz <= rad * rad and seen.has(Vector3i(p.x + dx, y, p.y + dz)):
					return true
		return false
