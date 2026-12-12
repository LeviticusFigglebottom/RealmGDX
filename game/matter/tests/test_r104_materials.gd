extends SceneTree
## Regression gate for BACKLOG_R104_MATERIALS:
## Verifies the 5 R104 MatterSim materials (`verdigris`, `tarnish`, `milk`, `tallow`, `char`) load in
## MatterRegistry with zero warnings, preserve all existing material IDs (0..109), carry valid physical /
## chemical properties and links, and execute real MatterSim reactions (copper/bronze -> verdigris,
## silver -> tarnish, hide/leather -> char -> ash, tallow melt/burn, milk flow/conduct/boil/freeze/curdle).
## Run: godot --headless --path game --script res://matter/tests/test_r104_materials.gd   (exit code = fails)

var checks := 0
var fails := 0


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails += 1
	print(("ok   " if cond else "FAIL ") + what)


func _make_sim(reg: MatterRegistry, size := Vector3i(24, 16, 24)) -> Dictionary:
	var pal := VoxelPalette.new()
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var sim: Object = ClassDB.instantiate("MatterSim")
	sim.create(size, 1.0 / 16.0)
	sim.set_ambient(15.0)
	var ids: Dictionary = reg.define_into(sim, pal, vol)
	sim.set_target(vol, 16)
	sim.set_focus(Vector3(size) * 0.5, 1e6)
	return {sim = sim, ids = ids, pal = pal, vol = vol}


func _initialize() -> void:
	var reg := MatterRegistry.new().load_all()
	_test_registry(reg)
	if reg.has("verdigris") and reg.has("tarnish") and reg.has("milk") and reg.has("tallow") and reg.has("char"):
		_test_reactions(reg)
	else:
		ok(false, "reactions skipped because one or more R104 materials are missing from MatterRegistry")
	print("SUMMARY %s %d/%d" % ["PASS" if fails == 0 else "FAIL", checks - fails, checks])
	quit(fails)


func _test_registry(reg: MatterRegistry) -> void:
	# 1. Zero registry warnings (copper/bronze -> verdigris and silver -> tarnish must resolve, no shadowing).
	ok(reg.warnings.is_empty(), "registry loads with zero warnings (got %s)" % [reg.warnings])

	# 2. All 5 R104 materials present.
	for name: String in ["verdigris", "tarnish", "milk", "tallow", "char"]:
		ok(reg.has(name), "registry defines '%s' (id %d)" % [name, reg.id_of(name)])

	# 3. Existing base and magic material IDs MUST NOT shift (parity guard).
	var expected_base := ["air", "stone", "dirt", "plaster", "wood", "thatch", "foliage", "iron", "glass",
		"water", "ice", "steam", "lava", "ash", "sand", "fire", "smoke", "char", "scrap", "rubble"]
	var base_ok := true
	for i in expected_base.size():
		if reg.id_of(expected_base[i]) != i:
			base_ok = false
			print("  base id drift: %s expected %d got %d" % [expected_base[i], i, reg.id_of(expected_base[i])])
	ok(base_ok, "base material IDs 0..%d unchanged" % (expected_base.size() - 1))
	var sw_id := reg.id_of("spring_water")
	ok(sw_id == 109, "existing last magic material 'spring_water' stays at id 109 (got %d)" % sw_id)
	ok(reg.id_of("verdigris") > sw_id and reg.id_of("tarnish") > sw_id
		and reg.id_of("milk") > sw_id and reg.id_of("tallow") > sw_id,
		"new materials appended after existing IDs (verdigris=%d tarnish=%d milk=%d tallow=%d)" % [
			reg.id_of("verdigris"), reg.id_of("tarnish"), reg.id_of("milk"), reg.id_of("tallow")])

	# 4. Data-side links from crafting, monsters, magic, and alchemy match registry.
	var magic_json: Dictionary = MatterRegistry.read_json("magic/materials.json")
	var base_assumed: Array = magic_json.get("base_materials_assumed", [])
	ok(base_assumed.has("char"), "data/magic/materials.json base_materials_assumed includes 'char'")

	# 5. Material properties & links validation.
	var v := reg.props("verdigris")
	ok(String(v.get("phase", "")) == "powder" and float(v.get("density", 0.0)) > 2.0 and float(v.get("density", 99.0)) < 25.0
		and float(v.get("resist", 0.0)) >= 0.5,
		"verdigris properties valid (phase=%s density=%.2f resist=%.2f)" % [v.get("phase", ""), float(v.get("density", 0.0)), float(v.get("resist", 0.0))])
	ok(String(reg.props("copper").get("corrode_into", "")) == "verdigris"
		and String(reg.props("bronze").get("corrode_into", "")) == "verdigris",
		"copper and bronze corrode_into -> verdigris")

	var tn := reg.props("tarnish")
	ok(String(tn.get("phase", "")) == "powder" and float(tn.get("density", 0.0)) > 4.0 and float(tn.get("density", 99.0)) < 25.0
		and String(tn.get("melt_into", "")) == "lava" and float(tn.get("resist", 0.0)) >= 0.8,
		"tarnish properties valid (phase=%s density=%.2f melt_into=%s)" % [tn.get("phase", ""), float(tn.get("density", 0.0)), tn.get("melt_into", "")])
	ok(String(reg.props("silver").get("corrode_into", "")) == "tarnish",
		"silver corrode_into -> tarnish")

	var mk := reg.props("milk")
	var mk_col = mk.get("color", Color.BLACK)
	ok(String(mk.get("phase", "")) == "liquid" and float(mk.get("density", 0.0)) >= 1.0 and float(mk.get("density", 99.0)) < 2.0
		and float(mk.get("boil", 0.0)) >= 95.0 and String(mk.get("boil_into", "")) == "steam"
		and float(mk.get("freeze", 99.0)) <= 0.0 and String(mk.get("freeze_into", "")) == "ice"
		and float(mk.get("electric", 0.0)) >= 0.3 and String(mk.get("corrode_into", "")) == "mulch"
		and mk_col is Color and mk_col.r > 0.85 and mk_col.g > 0.85 and mk_col.b > 0.8,
		"milk properties valid (liquid, boils->steam, freezes->ice, curdles->mulch, electric=%.2f, color=%s)" % [
			float(mk.get("electric", 0.0)), str(mk_col)])

	var tl := reg.props("tallow")
	ok(String(tl.get("phase", "")) == "solid" and float(tl.get("density", 0.0)) > 0.7 and float(tl.get("density", 99.0)) < 1.2
		and float(tl.get("melt", 0.0)) >= 35.0 and float(tl.get("melt", 999.0)) <= 65.0
		and String(tl.get("melt_into", "")) == "lamp_oil"
		and float(tl.get("ignite", 0.0)) >= 180.0 and float(tl.get("fuel", 0.0)) > 0.0
		and float(tl.get("smoke_rate", 0.0)) > 0.6,
		"tallow properties valid (solid, melts@%.0f->lamp_oil, ignite=%.0f, fuel=%.1f, smoke_rate=%.2f)" % [
			float(tl.get("melt", 0.0)), float(tl.get("ignite", 0.0)), float(tl.get("fuel", 0.0)), float(tl.get("smoke_rate", 0.0))])

	var ch := reg.props("char")
	ok(String(ch.get("phase", "")) == "solid" and float(ch.get("density", 0.0)) > 0.1 and float(ch.get("density", 99.0)) < 1.5
		and float(ch.get("ignite", 0.0)) >= 300.0 and float(ch.get("fuel", 0.0)) > 0.0
		and String(ch.get("burn_into", "")) == "ash",
		"char properties valid (solid, ignite=%.0f, fuel=%.1f, burn_into=ash)" % [
			float(ch.get("ignite", 0.0)), float(ch.get("fuel", 0.0))])
	ok(String(reg.props("mon_hide").get("burn_into", "")) == "char"
		and String(reg.props("leather").get("burn_into", "")) == "char",
		"mon_hide and leather burn_into -> char")

	# Verify crafting alchemy/processes/ingredients references align with registry names.
	var alch: Dictionary = MatterRegistry.read_json("crafting/alchemy.json")
	var milk_base := false
	for b: Dictionary in alch.get("bases", []):
		if String(b.get("id", "")) == "base.milk" and String(b.get("material", "")) == "milk":
			milk_base = true
	ok(milk_base and reg.has("milk"), "alchemy base.milk resolves to MatterRegistry 'milk'")

	var proc: Dictionary = MatterRegistry.read_json("crafting/processes.json")
	var fat_quench := false
	for q: Dictionary in proc.get("quench_media", []):
		if String(q.get("id", "")) == "q.fat" and String(q.get("material", "")) == "tallow":
			fat_quench = true
	ok(fat_quench and reg.has("tallow"), "processes q.fat resolves to MatterRegistry 'tallow'")


func _test_reactions(reg: MatterRegistry) -> void:
	# Reaction 1: copper & bronze corrode under rot_ooze into verdigris
	for metal: String in ["copper", "bronze"]:
		var ctx := _make_sim(reg)
		var sim: Object = ctx.sim
		var ids: Dictionary = ctx.ids
		sim.paint_box(Vector3i(0, 0, 0), Vector3i(23, 1, 23), ids.stone, true)
		var target := Vector3i(12, 2, 12)
		# Deep stone basin filled with rot_ooze so fresh ooze flows onto the metal until corrosion completes
		sim.paint_box(Vector3i(8, 2, 8), Vector3i(16, 6, 16), ids.stone, true)
		sim.paint_box(Vector3i(9, 2, 9), Vector3i(15, 6, 15), ids.rot_ooze, false)
		sim.set_cell(target, ids[metal], true)
		var became := false
		var why := ""
		for _t in 600:
			if _t % 30 == 0:
				sim.set_temperature(target, 15.0)
			sim.step_once()
			var p: Dictionary = sim.probe(target)
			if String(p.material) == "verdigris":
				became = true
				why = String(p.cause)
				break
		ok(became and why == "corroded", "reaction: %s + rot_ooze -> verdigris (cause=%s)" % [metal, why])

	# Reaction 2: silver corrodes under strong acid (> silver.resist 0.85) into tarnish
	var ctx_ag := _make_sim(reg)
	var sim_ag: Object = ctx_ag.sim
	var ids_ag: Dictionary = ctx_ag.ids
	# Define a test-local concentrated acid (corrosive 0.98 > silver resist 0.85, sanctity 0.0)
	var acid_id: int = sim_ag.define_material({name = "test_vitriol", phase = "liquid", density = 1.4, viscosity = 0.2,
		corrosive = 0.98, resist = 1.0, spent_into = "air"})
	sim_ag.link_materials()
	sim_ag.paint_box(Vector3i(0, 0, 0), Vector3i(23, 1, 23), ids_ag.stone, true)
	sim_ag.paint_box(Vector3i(8, 2, 8), Vector3i(16, 6, 16), ids_ag.stone, true)
	sim_ag.paint_box(Vector3i(9, 2, 9), Vector3i(15, 6, 15), acid_id, false)
	var ag_pos := Vector3i(12, 2, 12)
	sim_ag.set_cell(ag_pos, ids_ag.silver, true)
	var tarnished := false
	var ag_cause := ""
	for _t in 600:
		if _t % 30 == 0:
			sim_ag.set_temperature(ag_pos, 15.0)
		sim_ag.step_once()
		var p: Dictionary = sim_ag.probe(ag_pos)
		if String(p.material) == "tarnish":
			tarnished = true
			ag_cause = String(p.cause)
			break
	ok(tarnished and ag_cause == "corroded", "reaction: silver + acid -> tarnish (cause=%s)" % ag_cause)

	# Reaction 3: mon_hide chars into char, and char burns into ash
	var ctx_ch := _make_sim(reg)
	var sim_ch: Object = ctx_ch.sim
	var ids_ch: Dictionary = ctx_ch.ids
	sim_ch.paint_box(Vector3i(0, 0, 0), Vector3i(23, 1, 23), ids_ch.stone, true)
	var hide_pos := Vector3i(8, 3, 12)
	sim_ch.set_cell(hide_pos, ids_ch.mon_hide, true)
	sim_ch.set_temperature(hide_pos, 430.0)
	var charred := false
	var char_cause := ""
	for _t in 120:
		sim_ch.step_once()
		var p: Dictionary = sim_ch.probe(hide_pos)
		if String(p.material) == "char":
			charred = true
			char_cause = String(p.cause)
			break
	ok(charred and char_cause == "burned", "reaction: mon_hide heated -> char (cause=%s)" % char_cause)

	var char_pos := Vector3i(16, 3, 12)
	sim_ch.set_cell(char_pos, ids_ch.char, true)
	sim_ch.set_temperature(char_pos, 450.0)
	var ashed := false
	for _t in 240:
		sim_ch.step_once()
		var p: Dictionary = sim_ch.probe(char_pos)
		if String(p.material) == "ash":
			ashed = true
			break
	ok(ashed, "reaction: char heated above 350 C -> burns to ash")

	# Reaction 4: tallow solid at ambient, melts at >= 45 C into lamp_oil, and ignites at high heat
	var ctx_tl := _make_sim(reg)
	var sim_tl: Object = ctx_tl.sim
	var ids_tl: Dictionary = ctx_tl.ids
	sim_tl.paint_box(Vector3i(0, 0, 0), Vector3i(23, 1, 23), ids_tl.stone, true)
	var cold_tl := Vector3i(6, 4, 12)
	sim_tl.set_cell(cold_tl, ids_tl.tallow, true)
	var warm_tl := Vector3i(12, 2, 12)
	sim_tl.paint_box(Vector3i(11, 2, 11), Vector3i(13, 2, 13), ids_tl.stone, true)
	sim_tl.set_cell(warm_tl, ids_tl.tallow, true)
	sim_tl.set_temperature(warm_tl, 70.0)
	var hot_tl := Vector3i(18, 2, 12)
	sim_tl.paint_box(Vector3i(17, 2, 11), Vector3i(19, 2, 13), ids_tl.stone, true)
	sim_tl.set_cell(hot_tl, ids_tl.tallow, true)
	sim_tl.set_temperature(hot_tl, 280.0)
	var melted_oil := false
	var flare_fire := false
	for _t in 60:
		sim_tl.step_once()
		var pw: Dictionary = sim_tl.probe(warm_tl)
		if String(pw.material) == "lamp_oil" and String(pw.cause) == "melted":
			melted_oil = true
		var ph: Dictionary = sim_tl.probe(hot_tl)
		if bool(ph.burning) or String(sim_tl.get_material_name(sim_tl.get_cell(hot_tl + Vector3i(0, 1, 0)))) in ["fire", "smoke"]:
			flare_fire = true
	var pc: Dictionary = sim_tl.probe(cold_tl)
	ok(String(pc.material) == "tallow" and int(pc.phase) == MatterSim.PHASE_SOLID,
		"reaction: tallow stays solid at 15 C ambient (phase=%d)" % int(pc.phase))
	ok(melted_oil, "reaction: tallow at 70 C renders/melts into lamp_oil")
	ok(flare_fire, "reaction: tallow at 280 C renders and flares into fire/smoke")

	# Reaction 5: milk liquid flow, electrical conductivity, boil -> steam, freeze -> ice, curdle -> mulch
	var ctx_mk := _make_sim(reg)
	var sim_mk: Object = ctx_mk.sim
	var ids_mk: Dictionary = ctx_mk.ids
	sim_mk.paint_box(Vector3i(0, 0, 0), Vector3i(23, 1, 23), ids_mk.stone, true)
	# 5a. Gravity flow as liquid
	var drop_pos := Vector3i(4, 10, 4)
	sim_mk.set_cell(drop_pos, ids_mk.milk, false)
	for _t in 30:
		sim_mk.step_once()
	var fell: bool = String(sim_mk.get_material_name(sim_mk.get_cell(drop_pos))) == "air" \
		and String(sim_mk.get_material_name(sim_mk.get_cell(Vector3i(4, 2, 4)))) == "milk"
	ok(fell, "reaction: milk falls as a liquid onto stone floor")

	# 5b. Electrical conductivity across a milk pool
	sim_mk.paint_box(Vector3i(8, 2, 3), Vector3i(15, 4, 8), ids_mk.stone, true)
	sim_mk.paint_box(Vector3i(9, 2, 4), Vector3i(14, 4, 7), ids_mk.milk, false)
	sim_mk.discharge(Vector3(10, 3, 5), 220.0, 0.5)
	var c_near := 0
	var c_far := 0
	for _t in 10:
		sim_mk.step_once()
		c_near = maxi(c_near, int(sim_mk.get_charge(Vector3i(10, 3, 5))))
		c_far = maxi(c_far, int(sim_mk.get_charge(Vector3i(13, 3, 5))))
		if c_near > 0 and c_far > 0:
			break
	ok(c_near > 0 and c_far > 0, "reaction: milk pool conducts charge (near=%d far=%d)" % [c_near, c_far])

	# 5c. Boil -> steam
	var boil_pos := Vector3i(4, 2, 14)
	sim_mk.paint_box(Vector3i(3, 2, 13), Vector3i(5, 2, 15), ids_mk.stone, true)
	sim_mk.set_cell(boil_pos, ids_mk.milk, false)
	sim_mk.set_temperature(boil_pos, 150.0)
	var boiled := false
	for _t in 60:
		sim_mk.step_once()
		for dy in range(0, 4):
			var p: Dictionary = sim_mk.probe(boil_pos + Vector3i(0, dy, 0))
			if String(p.material) == "steam":
				boiled = true
				break
		if boiled:
			break
	ok(boiled, "reaction: milk at 150 C boils into steam")

	# 5d. Freeze -> ice
	var frz_pos := Vector3i(10, 2, 14)
	sim_mk.paint_box(Vector3i(9, 2, 13), Vector3i(11, 2, 15), ids_mk.stone, true)
	sim_mk.set_cell(frz_pos, ids_mk.milk, false)
	sim_mk.set_temperature(frz_pos, -25.0)
	var froze := false
	for _t in 60:
		sim_mk.step_once()
		if String(sim_mk.probe(frz_pos).material) == "ice":
			froze = true
			break
	ok(froze, "reaction: milk at -25 C freezes into ice")

	# 5e. Curdle under rot_ooze -> mulch
	var curd_pos := Vector3i(17, 2, 14)
	sim_mk.paint_box(Vector3i(15, 2, 12), Vector3i(19, 3, 16), ids_mk.stone, true)
	sim_mk.paint_box(Vector3i(16, 2, 13), Vector3i(18, 2, 15), ids_mk.rot_ooze, false)
	sim_mk.set_cell(curd_pos, ids_mk.milk, false)
	var curdled := false
	for _t in 120:
		sim_mk.step_once()
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var p: Dictionary = sim_mk.probe(curd_pos + Vector3i(dx, 0, dz))
				if String(p.material) == "mulch":
					curdled = true
					break
			if curdled:
				break
		if curdled:
			break
	ok(curdled, "reaction: milk + rot_ooze curdles into mulch")
