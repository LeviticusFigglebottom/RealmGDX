class_name BuildingPlan
extends RefCounted
## A frozen, serialisable plan for one frame-first building (GAME_PLAN §4.11, STYLE_RULES §11).
## CottageBuilder consumes it and never reads a world seed: every decision it makes is a field here.
## `from_reference_cottage()` reproduces the slice's cottage voxel-for-voxel (tools/golden.gd);
## `generate(seed, culture)` varies it within a culture's ranges.
##
## Plan-local frame: x runs along the long walls (bays_x bays), z across the gables (bays_z bays),
## the street (front) side is +z (south). The builder takes the world origin (x0, floor_y, z0).
## Every default below is the reference cottage; a field left at its default changes nothing.

const VERSION := 2

var type := &"cottage"
var seed := 0
var culture := &"reference"
var kit := &"overworld"       # palette kit the materials come from (generated plans: &"town")

# ---- proportions (culture.proportions) ----
var bay := 16                 # post pitch: a 2-voxel post + a (bay - 2)-voxel panel
var bays_x := 4               # along the long walls (front/back)
var bays_z := 3               # along the gables (west/east)
var plate := 42               # ground-storey wall plate top, h above the floor line (storey height)
var plinth_top := 6           # plinth runs h -6..plinth_top; the sill beam sits on it
var eave := 7                 # roof overhang past the long walls
var verge := 5                # roof overhang past the gables
var thatch := 4               # roof covering thickness (thatch 4; shingle, slate, tile 2)
var pitch := 1.0              # roof rise per voxel run out from the eave (1.0 = 45 degrees)

# ---- facade: one token per bay, `window | door | brace_l | brace_r | plain` ----
var facade := {
	south = ["window", "brace_r", "door", "window"],   # the front: faces the path
	north = ["brace_l", "window", "window", "brace_r"],
	west = ["brace_l", "window", "brace_r"],
	east = ["brace_l", "plain", "brace_r"],
}

# ---- details ----
var gable_window := {west = true, east = true, lo = 20, width = 10}   # gable-local u range lo..lo+width-1
## side = &"" for none. style: &"gable" (external stack on a gable end, the reference) | &"ridge" (a stack
## up through the ridge on an interior post line `bay_line`). material/bond default to the plinth's.
## pots: clay chimney pots on the cap (0..2).
var chimney := {side = &"east", breast_half = 7, breast_depth = 8, stack_half = 4, stack_depth = 5,
		shoulder = 20, above_apex = 9}
var entrance := {steps = true, steps_depth = 4, lamp = true, lamp_side = 1}   # lamp_side +1 = right-hand post
var flower_boxes := true

# ---- form (v2; defaults = the single-storey reference) ----
var masonry := &"ashlar"      # plinth/steps/stack bond: &"ashlar" | &"brick" | &"flint"
var roof := {style = &"thatch"}   # &"thatch" | &"shingle" | &"slate" | &"tile"
var storeys := 1.0            # 1 | 1.5 (knee wall + dormers) | 2 (full upper storey)
## Upper storey (storeys > 1): h = wall height above its sill beam; jetty_s / jetty_n = how far the upper
## wall oversails the front / back wall (joist ends show under it); facade = tokens per side
## (`window | close | brace_l | brace_r | plain`; `close` = close studding).
var upper := {}
var dormers: Array = []       # [{bay: int, h: int}] wall dormers on the front roof slope
## Cross wing (L plan): {side: &"west"|&"east", bays: int (along x), depth: int (bays along z),
## facade: {south: [...], side: [...]}}. Gable to the street, ridge across the main one.
var wing := {}
## Lean-to on a gable end: {side, depth (voxels out: one bay, so it stays on the grid), z_lo_bays (bays
## left open at the back),
## facade: {out: [...], south: [...], north: [...]}, plate}
var lean_to := {}
var porch := {}               # {style: &"hood" | &"gabled"} over the front door

# ---- grammar (spikes/cottages/grammar/cottage_grammar.gd); defaults change nothing ----
var role := &""               # building type: cottage | longhouse | croft | townhouse | smithy_house | shop_house
var condition := &"new"       # new | worn | burned | ruined | rebuilt
var facing := &"south"        # the road side; the plan is built front = +z and rotated to this
var era := &"growth"
var generation := 0
var biome := &""
var wealth := 1               # 0 poor .. 3 noble
var lot := Rect2i()           # world lot (x, z), from the SiteDescriptor
var shape := &"rect"          # rect | L | T (wing) ; + lean-to / porch as annexes
var window_style := &"leaded" # leaded | small | shuttered
var shutter := &"paint"       # shutter board group
var band := {}                # rebuilt: {h: wall-local height the newer infill starts, infill: group}
var damage := {}              # condition pass parameters (cottage_grammar.gd _condition)
var history: Array = []       # the building's history entries, as given
var extensions: Array = []    # what each `expanded` added
var refused := ""             # a type this grammar does not build (plan_for leaves the plan empty)
var trace: Array = []         # every grammar decision (captions, debugging)
var state_info := {}          # BuildingState snapshot (kind, expanded, abandoned, worn, scorched, era, ...)

# ---- v2: human scale (docs/SCALE.md, docs/WALKABILITY.md). The reference plan keeps v2 = false and
# builds byte-for-byte as before (tools/golden.gd); generate() sets it unless culture_params.v2 = false. ----
## v2 = true: 2.0 m doors standing open, windows at eye height, the threshold flush, a staircase with
## headroom cut through the floor above, annexes opened into the house, and a furnished interior.
var v2 := false
## The household the interior is furnished for (v2 only): {wealth: &"poor"|&"common"|&"wealthy",
## role: &"farmer"|&"carpenter"|&"weaver"|&"cooper"|&"baker"|&"fisher", household: int (sleepers),
## seed: int}. CottageInterior reads it; every piece's choice and place is derived from it.
var interior := {}

# ---- materials: palette groups (must exist in the palette the builder is given) ----
var materials := {
	timber = &"oak", plaster = &"plast", plinth = &"ashlar", thatch = &"straw", ridge = &"ridge",
	ligger = &"ligger", floor = &"plank", found = &"found", door = &"plank", pane = &"pane", lead = &"lead",
	iron = &"iron", lamp = &"lamp", box = &"plank", soil = &"dirt", flower = &"flower", leaf = &"leaf",
}


# ---------- derived ----------

func length_x() -> int:
	return bays_x * bay + 1


func length_z() -> int:
	return bays_z * bay + 1


## Footprint in voxels relative to the origin (inclusive x1/z1, as HOUSE in slice_builder).
func footprint() -> Dictionary:
	return {x0 = 0, x1 = length_x(), z0 = 0, z1 = length_z()}


## The bay index of the front door (the first `door` token on the south wall), or -1.
func door_bay() -> int:
	return (facade.south as Array).find("door")


func mat(role: StringName) -> StringName:
	return materials.get(role, role)


## First bay of the cross wing along x: west 0, east bays_x - bays, centre (T plan) wing.bay0.
func wing_bay0() -> int:
	if wing.is_empty():
		return 0
	if wing.has("bay0"):
		return int(wing.bay0)
	return 0 if wing.side == &"west" else bays_x - int(wing.bays)


func jetty_s() -> int:
	return upper.get("jetty_s", 0) if storeys > 1.0 else 0


func jetty_n() -> int:
	return upper.get("jetty_n", 0) if storeys > 1.0 else 0


# ---------- presets ----------

## The slice's cottage (slice_builder.gd HOUSE + cottage_builder.gd), exactly.
static func from_reference_cottage() -> BuildingPlan:
	return BuildingPlan.new()


# ---------- generator ----------

## Culture knobs the generator reads (all optional; a culture_params dict overrides any of them).
## Ranges follow STYLE_RULES §11 / GAME_PLAN §4.11. Every culture keeps the frame-first vocabulary; they
## differ in proportion, storeys and the material families (town palette kit, voxel_palette.gd).
const DEFAULT_CULTURE := {
	bay = [14, 18], bays_x = [3, 5], bays_z = [2, 3], plate = [38, 48], plinth = [3, 6],
	eave = [5, 9], verge = [3, 7], pitch = [0.8, 1.35],
	timber = [&"oak", &"wood", &"trunk", &"bark"],
	plaster = [&"plast", &"plast", &"canvas", &"sand"],
	plinth_mat = [[&"ashlar", &"ashlar"], [&"cobble", &"ashlar"], [&"found", &"ashlar"]],  # [group, bond]
	roof = [[&"thatch", &"straw"], [&"thatch", &"thatch"], [&"thatch", &"hay"]],          # [style, group]
	door = [&"plank", &"wood"],
	storeys = {1.0: 1.0},
	chimney = 0.85, chimney_ridge = 0.0, chimney_brick = 0.0, pots = 0.0,
	flower_boxes = 0.7, lamp = 0.6, jetty = 0.0, jetty_back = 0.0, close_studding = 0.0,
	wing = 0.0, lean_to = 0.0, porch = 0.0, dormer = 0.0,
	variety = 1.0,             # content.variety: 0 = always the reference proportions
}

## Three cultures for the town kit. `generate()` picks one by seed unless culture_params names one.
const CULTURES := {
	# Thatched lowland village: oak frames over lime plaster, thatch, low and long, lean-tos and porches.
	lowland = {
		bays_x = [3, 5], bays_z = [2, 3], plate = [40, 46], pitch = [1.0, 1.35],
		timber = [&"oak", &"oak", &"doak", &"goak"],
		plaster = [&"plast", &"whitewash", &"ochre", &"whitewash"],
		plinth_mat = [[&"ashlar", &"ashlar"], [&"brick", &"brick"], [&"cobble", &"ashlar"], [&"flint", &"flint"]],
		roof = [[&"thatch", &"straw"], [&"thatch", &"reedthatch"], [&"thatch", &"thatch"], [&"thatch", &"reedthatch"]],
		door = [&"plank", &"wood", &"dpaint"],
		storeys = {1.0: 0.45, 1.5: 0.4, 2.0: 0.15},
		chimney = 0.9, chimney_ridge = 0.25, chimney_brick = 0.3, pots = 0.3,
		flower_boxes = 0.75, lamp = 0.6, jetty = 0.4, jetty_back = 0.0, close_studding = 0.15,
		wing = 0.3, lean_to = 0.45, porch = 0.5, dormer = 0.6,
	},
	# Market town: tall, jettied, close-studded dark frames, coloured limewash, tile and shingle, brick.
	market = {
		bays_x = [3, 4], bays_z = [2, 3], plate = [42, 48], pitch = [0.95, 1.25], eave = [4, 7],
		timber = [&"doak", &"doak", &"oak"],
		plaster = [&"whitewash", &"ochre", &"rosewash", &"plast", &"bluewash"],
		plinth_mat = [[&"brick", &"brick"], [&"brick", &"brick"], [&"ashlar", &"ashlar"]],
		roof = [[&"tile", &"tile"], [&"tile", &"tile"], [&"shingle", &"shingle"], [&"slate", &"slate"]],
		door = [&"rpaint", &"dpaint", &"plank"],
		storeys = {1.5: 0.25, 2.0: 0.75},
		chimney = 0.95, chimney_ridge = 0.5, chimney_brick = 0.8, pots = 0.7,
		flower_boxes = 0.5, lamp = 0.8, jetty = 0.85, jetty_back = 0.3, close_studding = 0.55,
		wing = 0.35, lean_to = 0.15, porch = 0.4, dormer = 0.4,
	},
	# Upland hamlet: silvered oak and stone, slate or shingle, steep, squat, blue-grey limewash.
	upland = {
		bays_x = [3, 4], bays_z = [2, 3], plate = [38, 44], pitch = [1.15, 1.45], eave = [4, 7], verge = [3, 5],
		timber = [&"goak", &"goak", &"oak", &"doak"],
		plaster = [&"bluewash", &"whitewash", &"plast", &"bluewash"],
		plinth_mat = [[&"cobble", &"ashlar"], [&"found", &"ashlar"], [&"flint", &"flint"], [&"ashlar", &"ashlar"]],
		roof = [[&"slate", &"slate"], [&"slate", &"slate"], [&"shingle", &"shingle"], [&"thatch", &"reedthatch"]],
		door = [&"plank", &"wood", &"dpaint"],
		storeys = {1.0: 0.5, 1.5: 0.45, 2.0: 0.05},
		chimney = 0.95, chimney_ridge = 0.45, chimney_brick = 0.0, pots = 0.15,
		flower_boxes = 0.45, lamp = 0.5, jetty = 0.0, jetty_back = 0.0, close_studding = 0.0,
		wing = 0.25, lean_to = 0.55, porch = 0.45, dormer = 0.55,
	},
}


## A varied but on-style building. Deterministic in (rng_seed, culture_params); never reads a world seed.
## culture_params: {name: &"lowland"|&"market"|&"upland"} picks a culture (default: by seed, from CULTURES),
## {name: &"generated"} = the v1 single-storey thatch generator on the overworld kit; any knob overrides.
## `palette`: when given, materials it lacks fall back to the reference material (and the plan's kit is
## the palette's), so a plan never names a group its builder cannot draw.
static func generate(rng_seed: int, culture_params := {}, palette: VoxelPalette = null) -> BuildingPlan:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([rng_seed, &"building", VERSION])
	var v2: bool = culture_params.get("v2", true)
	var cname: StringName = culture_params.get("name", &"")
	if cname == &"":
		cname = CULTURES.keys()[rng.randi() % CULTURES.size()]
	var c := DEFAULT_CULTURE.duplicate()
	if CULTURES.has(cname):
		c.merge(CULTURES[cname], true)
	c.merge(culture_params, true)
	var p := BuildingPlan.new()
	p.seed = rng_seed
	p.culture = cname
	p.kit = &"town" if CULTURES.has(cname) else &"overworld"
	if palette != null:
		p.kit = palette._kit
	var has := func(g: StringName) -> bool:
		return palette == null and (p.kit == &"town" or not _town_only(g)) or palette != null and palette.groups.has(g)
	var v: float = c.variety
	var ri := func(key: String, ref: int) -> int:
		var r: Array = c[key]
		return roundi(lerpf(ref, rng.randi_range(r[0], r[1]), v))
	var rf := func(key: String, ref: float) -> float:
		var r: Array = c[key]
		return lerpf(ref, rng.randf_range(r[0], r[1]), v)
	var pickf := func(key: String) -> Variant:
		var a: Array = c[key]
		return a[rng.randi() % a.size()]
	var chance := func(key: String) -> bool:
		return rng.randf() < float(c[key]) * (1.0 if key in ["chimney", "flower_boxes", "lamp"] else v)
	p.bay = ri.call("bay", 16)
	if v2:
		p.bay = maxi(p.bay, 16)        # door clear width = bay - 4 >= 12 (SCALE.md D1)
	p.bays_x = ri.call("bays_x", 4)
	p.bays_z = ri.call("bays_z", 3)
	if v2:
		# A household's house: 4-6 m long, 3-4 m deep inside (SCALE.md R2); the 1 m bay grid stays.
		p.bays_x = clampi(p.bays_x + 1, 4, 6)
		p.bays_z = clampi(p.bays_z + 1, 3, 4)
	p.plate = ri.call("plate", 42)
	if v2:
		p.plate = clampi(p.plate + 5, 44, 52)   # a 2.0 m door under its head beam and a wall plate above it
	p.plinth_top = ri.call("plinth", 6)
	p.eave = ri.call("eave", 7)
	p.verge = ri.call("verge", 5)
	p.pitch = snappedf(rf.call("pitch", 1.0), 0.05)
	# Materials: one family per house, each from the culture's list (fallback: the reference group).
	p.materials = p.materials.duplicate()
	var m := func(role: StringName, g: StringName) -> void:
		p.materials[role] = g if has.call(g) else BuildingPlan.new().materials[role]
	m.call(&"timber", pickf.call("timber"))
	m.call(&"plaster", pickf.call("plaster"))
	var pl: Array = pickf.call("plinth_mat")
	m.call(&"plinth", pl[0])
	p.masonry = pl[1] if has.call(pl[0]) else &"ashlar"
	var rf_: Array = pickf.call("roof")
	m.call(&"thatch", rf_[1])
	p.roof = {style = rf_[0] if has.call(rf_[1]) else &"thatch"}
	if p.roof.style != &"thatch":
		p.thatch = 2
		p.materials.ridge = &"sridge" if p.roof.style == &"slate" and has.call(&"sridge") else p.materials.thatch
		if p.roof.style == &"shingle":
			p.materials.ridge = p.materials.timber
	elif p.materials.thatch == &"reedthatch":
		p.materials.ridge = &"straw"          # a fresh sedge ridge on weathered reed
	m.call(&"door", pickf.call("door"))
	p.flower_boxes = chance.call("flower_boxes")
	# Storeys (content.storeys_max caps them).
	var st: Dictionary = c.storeys
	var roll: float = rng.randf() * st.values().reduce(func(a: float, b: float) -> float: return a + b, 0.0)
	p.storeys = 1.0
	for k: float in st:
		roll -= st[k]
		if roll <= 0.0:
			p.storeys = k
			break
	p.storeys = minf(p.storeys, float(culture_params.get("storeys_max", 2.0)))
	if v2 and p.storeys > 1.0:
		p.bays_x = maxi(p.bays_x, 5)    # room for a staircase beside the hearth and the hall (SCALE.md S1)
		# Uniform risers (SCALE.md S1): the stair climbs plate - 4 (ground floor line + 7 to the upper deck
		# + 1), so a plate on a multiple of 4 gives every riser exactly 4.
		p.plate = mini(52, ceili(p.plate / 4.0) * 4)
	p.facade = _facade(rng, p.bays_x, p.bays_z)
	# Upper storey: a full storey (often jettied) or a knee wall under the roof.
	if p.storeys > 1.0:
		var full := p.storeys >= 2.0
		var js := rng.randi_range(3, 4) if full and chance.call("jetty") else 0
		var jn := rng.randi_range(2, 3) if full and js > 0 and chance.call("jetty_back") else 0
		var close: bool = full and chance.call("close_studding")
		p.upper = {h = rng.randi_range(32, 36) if full else rng.randi_range(10, 13), jetty_s = js, jetty_n = jn,
				facade = _upper_facade(rng, p, full, close)}
		if v2:
			# Full storey: lights at eye height under a mid rail; loft: a knee wall tall enough to stand
			# at, under a roof steep enough to stand in (SCALE.md H3, H4).
			p.upper.h += 3 if full else 8
			if not full:
				p.pitch = maxf(p.pitch, 1.15)
	# Gable window centred on the roof's gable, clear of studs.
	var span := p.length_z() + p.jetty_s() + p.jetty_n()
	var gw := mini(10, p.bay - 4)
	var glo := (span - gw + 1) / 2
	var has_gw := span >= 33
	for u in range(glo, glo + gw):
		if posmod(u - p.jetty_n(), p.bay) <= 1:
			has_gw = false                 # a stud would run through it
	if not has_gw and span >= 33:          # an odd-bay gable: shift the window off the king post
		glo = (span + 1) / 2 + 2
		has_gw = glo + gw < span - 4
		for u in range(glo, glo + gw):
			if posmod(u - p.jetty_n(), p.bay) <= 1:
				has_gw = false
	p.gable_window = {west = has_gw and rng.randf() < 0.8, east = has_gw and rng.randf() < 0.8, lo = glo, width = gw}
	# Chimney: an external gable stack (stone or brick) or a stack up through the ridge.
	if chance.call("chimney") or v2:  # v2: every household has a hearth with a flue
		var side := &"east" if rng.randf() < 0.5 else &"west"
		var half := clampi(roundi(p.length_z() * 0.14) + rng.randi_range(-1, 1), 5, 8)
		p.chimney = {side = side, breast_half = half, breast_depth = half + 1, stack_half = maxi(3, half - 3),
				stack_depth = maxi(4, half - 2), shoulder = 20, above_apex = rng.randi_range(7, 11), style = &"gable"}
		if p.bays_x >= 3 and chance.call("chimney_ridge"):
			p.chimney.style = &"ridge"
			p.chimney.bay_line = rng.randi_range(1, p.bays_x - 1)
			p.chimney.above_apex = rng.randi_range(5, 9)
		if chance.call("chimney_brick") and has.call(&"brick"):
			p.chimney.material = &"brick"
			p.chimney.bond = &"brick"
		if has.call(&"pot") and rng.randf() < float(c.pots):
			p.chimney.pots = rng.randi_range(1, 2)
		if p.chimney.style == &"gable" and p.gable_window[side]:
			p.gable_window[side] = false   # the stack covers that gable
	else:
		p.chimney = {side = &""}
	p.entrance = {steps = true, steps_depth = rng.randi_range(3, 5), lamp = chance.call("lamp"),
			lamp_side = 1 if rng.randf() < 0.5 else -1}
	var door := p.door_bay()
	# Cross wing on a front corner (not over the door; no front jetty to collide with; deep enough house).
	if p.storeys < 2.0 or p.jetty_s() == 0:
		if p.bays_x >= 3 and p.bays_z >= 2 and chance.call("wing"):
			var wb := 1 if p.bays_x <= 3 or rng.randf() < 0.6 else 2
			if v2 and p.bays_x >= 4:
				wb = 2                         # a wing is a room (SCALE.md R2), not a closet
			var west := rng.randf() < 0.5
			if (west and door < wb) or (not west and door >= p.bays_x - wb):
				west = not west
			if not ((west and door < wb) or (not west and door >= p.bays_x - wb)):
				var wf: Array = []
				for i in wb:
					wf.append("window" if wb == 1 or rng.randf() < 0.7 else ("brace_l" if i == 0 else "brace_r"))
				var depth := 1 if p.bays_z <= 2 or rng.randf() < 0.6 else 2
				if v2:
					depth = 3 if p.bays_z >= 3 else 2
				var sf: Array = []
				for i in depth:
					sf.append(["window", "plain", "brace_l"][rng.randi() % 3] if depth > 1 else "window")
				p.wing = {side = &"west" if west else &"east", bays = wb, depth = depth,
						facade = {south = wf, side = sf}, gable_window = rng.randf() < 0.6}
	# Lean-to on a gable end the chimney does not use (and the wing does not crowd).
	if chance.call("lean_to"):
		var sides: Array = [&"west", &"east"]
		if p.chimney.side != &"" and p.chimney.get("style", &"gable") == &"gable":
			sides.erase(p.chimney.side)
		if not p.wing.is_empty():
			sides.erase(p.wing.side)
		if not sides.is_empty():
			var side: StringName = sides[rng.randi() % sides.size()]
			var back := rng.randi_range(0, p.bays_z - 1) if p.bays_z >= 3 else 0
			if v2:
				back = 0                       # the outshot runs the gable's full depth (a usable store)
			var n := p.bays_z - back
			var out: Array = []
			for i in n:
				out.append(["window", "plain", "brace_l", "brace_r"][rng.randi() % 4])
			if not out.has("window"):
				out[n / 2] = "window"
			p.lean_to = {side = side, depth = p.bay, z_lo_bays = back, plate = 36 if v2 else 28,
					facade = {out = out, south = ["window" if rng.randf() < 0.6 else "plain"], north = ["plain"]}}
	# Porch over the door: a gabled porch under a high eave, else a hood on brackets.
	if door >= 0 and chance.call("porch"):
		p.porch = {style = &"gabled" if p.storeys >= 1.5 and p.jetty_s() == 0 else &"hood"}
		if p.porch.style == &"hood" and (p.storeys >= 2.0):
			p.porch = {}                    # the jetty already shelters the door
	# Dormers in the front slope (knee-walled storeys always get one; single storeys sometimes).
	if p.storeys == 1.5 or (p.storeys == 1.0 and chance.call("dormer")):
		var cands: Array = []
		for i in p.bays_x:
			if i == door and not p.porch.is_empty() and p.porch.style == &"gabled":
				continue
			if not p.wing.is_empty() and ((p.wing.side == &"west" and i < p.wing.bays) or (p.wing.side == &"east" and i >= p.bays_x - p.wing.bays)):
				continue
			cands.append(i)
		var want := 1 if p.storeys == 1.0 else (2 if p.bays_x >= 4 and cands.size() >= 2 and rng.randf() < 0.6 else 1)
		for k in want:
			if cands.is_empty():
				break
			var b: int = cands[rng.randi() % cands.size()]
			cands.erase(b)
			cands.erase(b - 1)
			cands.erase(b + 1)
			p.dormers.append({bay = b, h = rng.randi_range(15, 18)})
	if v2:
		p.v2 = true
		p.interior = _household(rng_seed, p, culture_params)
	return p


const ROLES := [&"farmer", &"carpenter", &"weaver", &"cooper", &"baker", &"fisher"]


## Who lives here (v2). Its own stream, so the house's form draws above are untouched by it.
static func _household(rng_seed: int, p: BuildingPlan, culture_params: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([rng_seed, &"household", VERSION])
	var w := r.randf()
	var bias := 0.15 if p.culture == &"market" else (-0.1 if p.culture == &"upland" else 0.0)
	var wealth: StringName = &"poor" if w < 0.25 - bias else (&"wealthy" if w > 0.85 - bias else &"common")
	var role: StringName = ROLES[r.randi() % ROLES.size()]
	var n := r.randi_range(1, 2) + (r.randi_range(0, 3) if p.storeys > 1.0 else r.randi_range(0, 1))
	if p.storeys > 1.0 and p.bays_z <= 3 and p.bays_x <= 5:
		# A 5 x 3 bay house sleeps three over a full upper storey, two under a loft: the quarter-turn stair
		# takes a third of the loft and leaves room for one bed with its way to it, and one more goes below
		# (verifier F6: 2024 and 2055, households of 3 and 2 under a loft, slept one each in 0.2).
		n = mini(n, 3 if p.storeys >= 2.0 else 2)
	return {wealth = culture_params.get("wealth", wealth), role = culture_params.get("role", role),
			household = int(culture_params.get("household", n)), seed = r.randi()}


static func _town_only(g: StringName) -> bool:
	return g in [&"doak", &"goak", &"whitewash", &"ochre", &"rosewash", &"bluewash", &"brick", &"flint", &"shingle",
			&"slate", &"sridge", &"tile", &"reedthatch", &"pot", &"dpaint", &"rpaint"]


## Facade solve (simplified §4.11 step 3): one door toward the street, braces near the corners,
## windows elsewhere, an occasional plain bay. Every wall keeps at least one opening.
static func _facade(rng: RandomNumberGenerator, nx: int, nz: int) -> Dictionary:
	var wall := func(n: int, door_at: int) -> Array:
		var a: Array = []
		for i in n:
			if i == door_at:
				a.append("door")
				continue
			var end := i == 0 or i == n - 1
			var r := rng.randf()
			if end and r < 0.55:
				a.append("brace_l" if i == 0 else "brace_r")
			elif r < 0.82 or n <= 2:
				a.append("window")
			else:
				a.append("plain")
		if not a.has("window") and not a.has("door"):
			a[n / 2] = "window"
		return a
	var door := rng.randi_range(1, nx - 2) if nx >= 3 else 0
	return {south = wall.call(nx, door), north = wall.call(nx, -1), west = wall.call(nz, -1), east = wall.call(nz, -1)}


## Upper-storey tokens: full storeys get windows over the ground openings, braces or close studding
## between; knee walls get braces and studs only (their light comes from dormers and gables).
static func _upper_facade(rng: RandomNumberGenerator, p: BuildingPlan, full: bool, close: bool) -> Dictionary:
	var out := {}
	for side: String in ["south", "north", "west", "east"]:
		var below: Array = p.facade[side]
		var a: Array = []
		for i in below.size():
			var end := i == 0 or i == below.size() - 1
			if not full:
				a.append(("brace_l" if i == 0 else "brace_r") if end and rng.randf() < 0.6 else "plain")
			elif below[i] == "window" or below[i] == "door" or rng.randf() < 0.3:
				a.append("window")
			elif close:
				a.append("close")
			elif end:
				a.append("brace_l" if i == 0 else "brace_r")
			else:
				a.append("plain")
		if full and not a.has("window"):
			a[a.size() / 2] = "window"
		out[side] = a
	return out


# ---------- serialisation ----------

func to_dict() -> Dictionary:
	return {version = VERSION, type = type, seed = seed, culture = culture, kit = kit, bay = bay, bays_x = bays_x,
			bays_z = bays_z, plate = plate, plinth_top = plinth_top, eave = eave, verge = verge, thatch = thatch,
			pitch = pitch, facade = facade.duplicate(true), gable_window = gable_window.duplicate(),
			chimney = chimney.duplicate(), entrance = entrance.duplicate(), flower_boxes = flower_boxes,
			masonry = masonry, roof = roof.duplicate(), storeys = storeys, upper = upper.duplicate(true),
			dormers = dormers.duplicate(true), wing = wing.duplicate(true), lean_to = lean_to.duplicate(true),
			porch = porch.duplicate(), materials = materials.duplicate(), v2 = v2, interior = interior.duplicate(),
			role = role, condition = condition, facing = facing, era = era, generation = generation, biome = biome,
			wealth = wealth, lot = lot, shape = shape, window_style = window_style, shutter = shutter,
			band = band.duplicate(), damage = damage.duplicate(true), history = history.duplicate(true),
			extensions = extensions.duplicate(), refused = refused, trace = trace.duplicate(), state_info = state_info.duplicate(true)}


static func from_dict(d: Dictionary) -> BuildingPlan:
	var p := BuildingPlan.new()
	for k: String in d:
		if k != "version" and k in p:
			p.set(k, d[k])
	return p
