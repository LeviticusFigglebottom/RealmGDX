class_name CottageAdapter
extends HamletPlanAdapter
## M3 adapter implementing docs/COTTAGE_GRAMMAR.md §1 (`plan_for(b, ctx)` / `build(plan, world, origin)`)
## over the copied frame-first CottageBuilder + HamletRealizer (game/world at a3468d8 + connectivity fixes).
## Integrate swaps in spikes/cottages' CottageGrammar by passing a CottageGrammar-backed HamletPlanAdapter
## (using `HamletPalette.build_remap` for zero-corruption palette translation); HamletStamper calls only
## plan_for() and build() and needs zero edits.
##
## Types handled (matching docs/COTTAGE_GRAMMAR.md §1.1):
##   cottage, house, dwelling, farmstead, longhouse, croft, townhouse,
##   smithy, smithy_house, shop_house, trading_post, general_store -> v2 household cottages
##   barn -> single-storey weatherboarded plan; HamletRealizer dresses hay & sacks
##   well, wayside_shrine -> kit builders on the green / wayside
## Anything else returns a plan with `plan.refused != ""`.

const ROOF_LADDER := [&"thatch", &"shingle", &"slate", &"tile"]
const ALIAS_MAP := {
	&"cottage": &"cottage",
	&"house": &"cottage",
	&"dwelling": &"cottage",
	&"farmstead": &"farmstead",
	&"longhouse": &"longhouse",
	&"croft": &"croft",
	&"townhouse": &"townhouse",
	&"smithy": &"smithy_house",
	&"smithy_house": &"smithy_house",
	&"shop_house": &"shop_house",
	&"trading_post": &"shop_house",
	&"general_store": &"shop_house",
	&"barn": &"barn",
	&"well": &"well",
	&"wayside_shrine": &"wayside_shrine",
}

var palette: VoxelPalette
var realizer: HamletRealizer


func _init(p_palette: VoxelPalette = null) -> void:
	palette = p_palette if p_palette != null else HamletPalette.new()
	realizer = HamletRealizer.new(palette)


func is_thread_safe() -> bool:
	return true


func label() -> String:
	return "CottageAdapter (COTTAGE_GRAMMAR.md contract over CottageBuilder + HamletRealizer)"


func plan_for(b: Dictionary, ctx: Dictionary) -> BuildingPlan:
	var pal: VoxelPalette = ctx.get("palette", palette)
	if pal != palette:
		palette = pal
		realizer = HamletRealizer.new(pal)
	var tname := String(b.get("type", "cottage"))
	var raw_t := StringName(tname)
	var lot := HamletPlanAdapter.lot_rect(b)
	var facing := HamletPlanAdapter.facing_of(b, ctx)
	# Preserve full 64-bit / u32 plan_seed entropy (never mask away bit 31!).
	var raw_seed := int(b.get("plan_seed", 0))
	var tick_now := int(ctx.get("tick_now", int(b.get("built", 0))))
	var st: BuildingState = ctx.get("state") if ctx.has("state") else BuildingState.of(b, tick_now)

	if not ALIAS_MAP.has(raw_t):
		var ref := BuildingPlan.new()
		ref.type = raw_t
		ref.seed = raw_seed
		CottageGrammar.set_plan_meta(ref, &"facing", facing)
		CottageGrammar.set_plan_meta(ref, &"lot", lot)
		CottageGrammar.set_plan_meta(ref, &"refused", "type %s is not handled by CottageAdapter" % tname)
		return ref

	var t: StringName = ALIAS_MAP[raw_t]
	var biome_str := String(ctx.get("biome", ""))
	var biome_cls := String(ctx.get("biome_class", ""))
	var cult_name := _builder_culture(b.get("style_culture", ctx.get("culture", "hearthfolk")), biome_str, biome_cls)
	var w := HamletPlanAdapter.wealth_int(ctx.get("wealth", ctx.get("wealth_tier", 1)))

	if t == &"well" or t == &"wayside_shrine":
		var k := BuildingPlan.new()
		k.type = t
		k.seed = raw_seed
		k.culture = cult_name
		k.kit = pal._kit
		CottageGrammar.set_plan_meta(k, &"role", t)
		CottageGrammar.set_plan_meta(k, &"facing", facing)
		CottageGrammar.set_plan_meta(k, &"lot", lot)
		CottageGrammar.set_plan_meta(k, &"biome", StringName(biome_str))
		CottageGrammar.set_plan_meta(k, &"wealth", w)
		CottageGrammar.set_plan_meta(k, &"era", StringName(str(ctx.get("era", "growth"))))
		CottageGrammar.set_plan_meta(k, &"generation", int(ctx.get("generation", st.era)))
		CottageGrammar.set_plan_meta(k, &"condition", st.condition_name())
		CottageGrammar.set_plan_meta(k, &"history", (b.get("history", []) as Array).duplicate(true))
		CottageGrammar.set_plan_meta(k, &"state_info", st.to_dict())
		CottageGrammar.set_plan_meta(k, &"refused", "")
		var min_dim := 26 if t == &"well" else 22
		if lot.size.x < min_dim or lot.size.y < min_dim:
			CottageGrammar.set_plan_meta(k, &"refused", "lot %dx%d too small for %s (needs >= %dx%d)" % [lot.size.x, lot.size.y, tname, min_dim, min_dim])
		return k

	var along := lot.size.x if facing in [&"south", &"north"] else lot.size.y
	var deep := lot.size.y if facing in [&"south", &"north"] else lot.size.x
	# For tight lots (< 100 vox), allow reduced margin/setback down to 2 vox while still guaranteeing strict lot containment.
	var margin := HamletRealizer.MARGIN if along >= 104 else 2
	var setback := HamletRealizer.SETBACK if deep >= 112 else mini(8, maxi(2, (deep - 46) / 2))
	var max_along := along - 2 * margin
	var max_deep := deep - margin - setback
	var wealth_sym: StringName = &"poor" if w == 0 else (&"wealthy" if w >= 3 else &"common")

	var p: BuildingPlan = null
	var fits := false
	for attempt in 6:
		p = _make_plan(b, t, raw_seed, cult_name, wealth_sym, st, pal, attempt)
		var ext := _estimate_extents(p)
		if ext.x <= max_along and ext.y <= max_deep:
			fits = true
			break
	if not fits:
		# Final check against absolute lot bounds (zero wall clipping allowed).
		var ext_final := _estimate_extents(p)
		if ext_final.x > along - 2 or ext_final.y > deep - 2:
			var ref := BuildingPlan.new()
			ref.type = t
			ref.seed = raw_seed
			CottageGrammar.set_plan_meta(ref, &"role", t)
			CottageGrammar.set_plan_meta(ref, &"facing", facing)
			CottageGrammar.set_plan_meta(ref, &"lot", lot)
			CottageGrammar.set_plan_meta(ref, &"refused", "lot %dx%d too small for %s (needs %dx%d)" % [along, deep, tname, ext_final.x + 2, ext_final.y + 2])
			return ref

	p.type = t
	p.seed = raw_seed
	CottageGrammar.set_plan_meta(p, &"role", t)
	CottageGrammar.set_plan_meta(p, &"facing", facing)
	CottageGrammar.set_plan_meta(p, &"lot", lot)
	CottageGrammar.set_plan_meta(p, &"biome", StringName(biome_str))
	CottageGrammar.set_plan_meta(p, &"wealth", w)
	CottageGrammar.set_plan_meta(p, &"era", StringName(str(ctx.get("era", "growth"))))
	CottageGrammar.set_plan_meta(p, &"generation", int(ctx.get("generation", st.era)))
	CottageGrammar.set_plan_meta(p, &"condition", st.condition_name())
	CottageGrammar.set_plan_meta(p, &"history", (b.get("history", []) as Array).duplicate(true))
	CottageGrammar.set_plan_meta(p, &"state_info", st.to_dict())
	CottageGrammar.set_plan_meta(p, &"refused", "")

	# Biome-specific standing material tuning (fixes alpine/mountain & wetland visual identity).
	_apply_biome_materials(p, pal, biome_str, biome_cls)

	if t == &"barn":
		p.materials.plaster = &"plank"
		p.materials.door = &"wood"
		p.chimney = {side = &""}
		p.gable_window = {west = false, east = false, lo = p.gable_window.lo, width = p.gable_window.width}
		p.interior = {}
	if st.kind == &"rebuilt":
		_newer_band(p, pal, st.era, biome_str, biome_cls)
	# Honor COTTAGE_GRAMMAR.md §1.1: abandoned / ruined / cleared dwellings have NO household (unfurnished, no living cats!).
	if st.abandoned or st.kind in [&"ruin", &"cleared"]:
		p.interior = {}
	return p


func build(plan: BuildingPlan, world: VoxelVolume, origin: Vector3i, opts := {}) -> Dictionary:
	var ref_msg := CottageGrammar.plan_refused(plan)
	if ref_msg != "":
		push_error("CottageAdapter.build called on refused plan: " + ref_msg)
		return {}
	var sinfo := CottageGrammar.plan_state_info(plan)
	var st := BuildingState.from_dict(sinfo)
	if sinfo.is_empty():
		st = BuildingState.of({condition = CottageGrammar.plan_condition(plan), history = CottageGrammar.plan_history(plan)}, 0)
	var r := realizer.realize(plan, st)
	return realizer.stamp(plan, r, world, origin, opts)


func _make_plan(b: Dictionary, t: StringName, raw_seed: int, cult_name: StringName, wealth_sym: StringName,
		st: BuildingState, pal: VoxelPalette, attempt: int) -> BuildingPlan:
	var params := {name = cult_name, v2 = true, wealth = wealth_sym}
	# Storey cap (docs/COTTAGE_GRAMMAR.md §1.1): NEVER more storeys than asked!
	var want_storeys := maxi(1, int(b.get("storeys", 1)))
	params.storeys = {1.0: 1.0} if want_storeys <= 1 else {1.5: 0.5, 2.0: 0.5}
	match t:
		&"farmstead", &"longhouse":
			params.lean_to = 1.0
			params.wing = 0.45
			params.role = &"farmer"
		&"croft":
			params.storeys = {1.0: 1.0}
			params.bays_x = [3, 3]
			params.bays_z = [2, 2]
			params.wing = 0.0
			params.role = &"farmer"
		&"townhouse", &"shop_house":
			params.storeys = {1.0: 1.0} if want_storeys <= 1 else {2.0: 1.0}
			params.jetty = 0.85 if want_storeys >= 2 else 0.0
			params.wing = 0.0
			if t == &"shop_house":
				params.role = &"shopkeeper"
		&"smithy_house":
			params.lean_to = 1.0
			params.wing = 0.0
			params.role = &"smith"
		&"barn":
			params.storeys = {1.0: 1.0}
			params.flower_boxes = 0.0
			params.lamp = 0.0
			params.porch = 0.0
			params.dormer = 0.0
			params.wing = 0.0
			params.lean_to = 0.0
			params.bays_x = [3, 4]
			params.bays_z = [2, 2]
			params.household = 1
	if st.expanded and t != &"barn":
		params.lean_to = 1.0
	if attempt >= 1:
		params.wing = 0.0
	if attempt >= 2:
		params.bays_x = [3, 3]
		params.bays_z = [2, 2]
		params.porch = 0.0
	if attempt >= 3:
		params.storeys = {1.0: 1.0}
		params.lean_to = 0.0
	var p := BuildingPlan.generate(raw_seed, params, pal)
	# Hard enforce storey cap even if culture defaults attempted otherwise.
	if p.storeys > float(want_storeys):
		p.storeys = float(want_storeys)
		if p.storeys <= 1.0:
			p.upper = {}
			p.dormers = []
	if attempt >= 4:
		p.chimney = {side = &""}
		p.verge = mini(p.verge, 3)
		p.eave = mini(p.eave, 4)
	if attempt >= 5:
		p.verge = 2
		p.eave = 3
		p.entrance = {steps = true, steps_depth = 4, lamp = false, lamp_side = 1}
	return p


static func _estimate_extents(p: BuildingPlan) -> Vector2i:
	var x := p.length_x() + 2 * p.verge + 4
	if not p.lean_to.is_empty():
		x += int(p.lean_to.depth) + 4
	if p.chimney.side != &"" and p.chimney.get("style", &"gable") == &"gable":
		x += int(p.chimney.breast_depth) + 3
	var front_proj := maxi(p.eave, 12 if p.v2 else int(p.entrance.get("steps_depth", 4)))
	var z := p.length_z() + p.jetty_s() + p.jetty_n() + p.eave + front_proj + 4
	if not p.wing.is_empty():
		z = maxi(z, p.length_z() + int(p.wing.depth) * p.bay + p.verge + 14)
	if not p.porch.is_empty():
		z = maxi(z, p.length_z() + 22 + p.eave)
	return Vector2i(x, z)


static func _is_cold_highland(biome: String, biome_class: String) -> bool:
	var b := biome.to_lower()
	var bc := biome_class.to_lower()
	return bc in ["mountain", "upland"] or b.find("alpine") >= 0 or b.find("mountain") >= 0 \
			or b.find("upland") >= 0 or b.find("highland") >= 0 or b.find("taiga") >= 0 \
			or b.find("moor") >= 0 or b.find("tundra") >= 0


static func _builder_culture(c: Variant, biome: String, biome_class := "") -> StringName:
	if c is String or c is StringName:
		var s := StringName(str(c))
		if BuildingPlan.CULTURES.has(s):
			return s
	var cid := HamletPlanAdapter.culture_id(c)
	var cold := _is_cold_highland(biome, biome_class)
	match cid:
		&"fjordfolk", &"clanfolk", &"forgefolk":
			return &"upland"
		&"imperial", &"wellfolk":
			return &"upland" if cold else &"market"
		_:
			return &"upland" if cold else &"lowland"


func _apply_biome_materials(p: BuildingPlan, pal: VoxelPalette, biome: String, biome_class: String) -> void:
	var b := biome.to_lower()
	var bc := biome_class.to_lower()
	if bc == "mountain" or b.find("alpine") >= 0:
		# Alpine / mountain villages: dark slate or shingle roofs + drystone plinths, never Mediterranean clay tile!
		if p.roof.get("style", &"thatch") == &"tile":
			p.roof = {style = &"slate"}
			p.thatch = 2
			p.materials.thatch = &"slate"
			p.materials.ridge = &"sridge" if pal.groups.has(&"sridge") else &"slate"
		if pal.groups.has(&"drystone"):
			p.materials.plinth = &"drystone"
	elif bc == "wetland" or b.find("fen") >= 0 or b.find("marsh") >= 0 or b.find("swamp") >= 0:
		# Wetland villages: weathered water-reed thatch & greyed oak frames.
		if p.roof.get("style", &"thatch") == &"thatch" and pal.groups.has(&"reedthatch"):
			p.materials.thatch = &"reedthatch"
		if pal.groups.has(&"goak"):
			p.materials.timber = &"goak"


## One step up the roof ladder per rebuild (cycling to a distinct contrasting covering if already at top),
## fresh limewash and fresh oak timber (`freshoak` when available in HamletPalette).
func _newer_band(p: BuildingPlan, pal: VoxelPalette, era: int, biome := "", biome_class := "") -> void:
	var b := biome.to_lower()
	var bc := biome_class.to_lower()
	var alpine := bc == "mountain" or b.find("alpine") >= 0
	var ladder: Array = [&"thatch", &"shingle", &"slate"] if alpine else ROOF_LADDER
	var cur: StringName = p.roof.get("style", &"thatch")
	var i := ladder.find(cur)
	var next_idx := mini(ladder.size() - 1, maxi(i, 0) + maxi(1, era))
	if next_idx == i:
		next_idx = ladder.size() - 1 if i != ladder.size() - 1 else maxi(0, ladder.size() - 2)
	var to: StringName = ladder[next_idx]
	var group: StringName = {&"shingle": &"shingle", &"slate": &"slate", &"tile": &"tile"}.get(to, &"thatch")
	if pal.groups.has(group):
		p.roof = {style = to}
		p.thatch = 2 if to != &"thatch" else 4
		p.materials.thatch = group
		p.materials.ridge = &"sridge" if to == &"slate" and pal.groups.has(&"sridge") else (p.materials.timber if to == &"shingle" else group)
	if p.materials.plaster != &"plank":
		var fresh := &"whitewash" if p.materials.plaster != &"whitewash" else &"ochre"
		if pal.groups.has(fresh):
			p.materials.plaster = fresh
	p.materials.timber = &"freshoak" if pal.groups.has(&"freshoak") else &"oak"
	p.flower_boxes = true
