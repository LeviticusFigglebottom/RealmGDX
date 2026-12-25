class_name WildlifeHerds
extends Node3D
## Deer, rabbits, songbirds, crows, boar and foxes in the valley's wilds (AI spec 4, data/ai/wildlife.json). Animals are
## placed once per 64 m cell from the world seed, graze, lift their heads when somebody comes near, and bolt at a
## distance that depends on how the nearest player is moving: a sneaking hunter gets to 6 m of a deer, a sprinting
## one is seen at 21 m. A boar sometimes stands and faces instead (stand_and_face_chance).
##
## Drawing: one CreatureCrowd a species (game/creatures), so a herd is one draw call however it moves; each animal has
## its own clip, phase and coat, and its feet go by the metres it covers. Between mouthfuls an animal ambles a few
## steps; a rabbit sits up when wary; birds peck and fly.
##
## The stag herd and the wolf pack stay in valley_combat_encounters.gd (they can be hunted and can fight); this
## file gives them the same gait radii through flee_radius().

const GRAZE := 0
const WARY := 1
const FLEE := 2
const SPECIES := ["deer", "rabbit", "birds", "crow", "boar", "fox"]
const DRAW_RADIUS_M := {"deer": 150.0, "rabbit": 60.0, "birds": 90.0, "crow": 110.0, "boar": 120.0, "fox": 90.0}
const MM_CAP := {"deer": 48, "rabbit": 48, "birds": 96, "crow": 32, "boar": 16, "fox": 12}
## The model each species is drawn with, and which of them cast a shadow (one more draw per cascade and frame).
const MODEL := {"deer": "deer", "rabbit": "rabbit", "birds": "bird", "crow": "crow", "boar": "boar", "fox": "fox"}
const CASTS := {"deer": true, "boar": true}
const CREATURE := {"deer": "deer", "rabbit": "rabbit", "birds": "songbird", "crow": "crow", "boar": "boar", "fox": "fox"}
const UNSEEN_S := 0.2          # an animal too far to be drawn, grazing in peace, is moved on this often, by all the time since
const SLOPE_M := 45.0          # an animal this near stands along the slope it is on
## An amble between mouthfuls: speed, metres per walk-frame pair, and how many of the data's steps one amble is.
const AMBLE := {"deer": [0.85, 1.0, 4.0], "boar": [0.7, 0.8, 4.0], "fox": [1.1, 0.6, 6.0], "crow": [0.45, 0.3, 2.0], "rabbit": [1.6, 0.55, 2.0]}


class Animal extends RefCounted:
	var id := 0
	var species := ""
	var herd := 0
	var home := Vector2.ZERO
	var pos := Vector2.ZERO
	var y := 0.0
	var yaw := 0.0
	var state := 0
	var t := 0.0              # time in the current state
	var head_down := true
	var beat := 0.0           # next graze change
	var flee_to := Vector2.ZERO
	var flee_speed := 8.0
	var delay := 0.0          # herd follow delay
	var lift := 0.0           # birds: height above ground
	var calm := 0.0
	var n := 0
	var stood := false        # a boar that turned to face the threat instead of running
	var walk_to := Vector2.INF  # ambling there between mouthfuls (INF = standing)
	var walked := 0.0         # metres ambled (the walk frames' phase)
	var cell := 0             # the placement cell's entity id (the herd is let go with its cell)
	var play: CreatureCrowd.Play = null
	var drawn_at := Vector2.INF
	var drawn_yaw := 0.0
	var pitch := 0.0
	var way: WalkRound = null # lane DG: their way round what a player built, once there is some near
	var pushed := 0.0         # seconds it has got no further
	var owed := 0.0           # seconds it has not lived through yet (UNSEEN_S)
	var turn := 0.0           # when in those UNSEEN_S its turn comes
	var away := INF           # metres to the nearest threat, as tick last found it (INF = never asked yet)
	var stand_yaw := INF      # the heading in which all four feet are on one level where it stops (INF = as it comes)


var world: Object = null
var world_seed := 1
var visuals := true
var every_frame := false       # true: everyone is moved on in every frame, seen or not (the check that nothing seen differs)
var animals: Array[Animal] = []
var counts := {"deer": 0, "rabbit": 0, "birds": 0, "crow": 0, "boar": 0, "fox": 0, "fleeing": 0, "wary": 0, "drawn": 0, "stood_ground": 0, "ambling": 0}
var keep_out: Array = []       # [{c: Vector2, r: float, what}]
## The outlying settlements, from their plans: no wild animal within `r` (the houses, streets and centre pieces and a
## margin); the shy ones (SHY) come into the ring out to `e` only at dawn and dusk (wildlife.json placement.settlements).
var towns: Array = []          # [{c: Vector2, r: float, e: float, id}]
var hour := 12.0               # the AI clock's hour; AiDirector sets it every tick
var town_leavers := 0          # animals sent out of a settlement's edge as the light came (telemetry, tests)
const SHY := ["deer", "boar", "fox", "rabbit"]
var flee_events := 0

var _doc: Dictionary = {}
var _flee: Dictionary = {}     # species -> {gait: metres}
var _wary_mult := 1.6
var _bounds := 225.0
var _crowds: Dictionary = {}   # species -> CreatureCrowd
var _torn_down := false
var _combat_at := Vector3.INF
var _noises: Array = []          # [[Vector3 where, float radius]] since the last tick: arrow impacts
var _carts: Array = []           # Vector3 of every cart and wagon on the roads (RoadTraffic.vehicle_points)
var arrow_scares := 0            # animals sent running by an arrow landing near them (telemetry, tests)
var cart_wary := 0               # animals that looked up at a passing cart (telemetry, tests)
var _slice := 0
var _lived := 0.0                # the clock of UNSEEN_S
## B1 readers (docs/slice/b1/READERS.md section 5): with the region on, herds live by world position anywhere in the
## open country. Cells are placed as players come within STREAM_R_M of them and let go beyond STREAM_R_M + one cell,
## a few a tick; placement and grounding read the design by world position (ValleyWorld.ground_y_at), never loaded
## blocks, and animals are never physics bodies. With the region off every cell is placed once at setup, as before.
const STREAM_R_M := 200.0
const STREAM_CELLS_PER_TICK := 3
var streamed := false
var _cell_m := 64.0
var _area := Rect2()
var _live_cells := {}            # entity id of a placed cell -> true
var _herd_n := 0
var _stream_wait := 0.0          # the cells are looked at five times a second (a galloping horse covers 3 m)
## Region on (cloud L fauna): (species, Vector2) -> bool, whether a herd of that species belongs at a point of the
## country (RegionFauna.wildlife_allows, by the biomes there). Unset = everywhere, as before; Belorgard always.
var allow_fn := Callable()
var _twilight: Array = [[4.5, 7.5], [18.0, 21.5]]


func setup(p_world: Object, opts: Dictionary = {}) -> void:
	var _qt := ValleyLife.QB()
	setup_q34(p_world, opts)
	ValleyLife.QE("wildlife_herds.setup", _qt)


func setup_q34(p_world: Object, opts: Dictionary = {}) -> void:
	world = p_world if (p_world != null and is_instance_valid(p_world)) else null
	world_seed = int(opts.get("world_seed", 1))
	visuals = bool(opts.get("visuals", true))
	_doc = AiData.load_doc("wildlife")
	_wary_mult = float(_doc.get("wary_at_flee_mult", 1.6))
	for a_v: Variant in (_doc.get("animals", []) as Array):
		var a := a_v as Dictionary
		_flee[String(a["id"])] = a["flee_m"]
	var rg: Variant = world.get(&"region") if world != null else null
	streamed = rg != null
	_place_all(opts.get("landmarks", {}) as Dictionary)


func teardown() -> void:
	var _qt := ValleyLife.QB()
	teardown_q34()
	ValleyLife.QE("wildlife_herds.teardown", _qt)


func teardown_q34() -> void:
	if _torn_down:
		return
	_torn_down = true
	animals.clear()
	_crowds.clear()
	for c in get_children():
		remove_child(c)
		c.free()
	world = null


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q34()
	ValleyLife.QE("wildlife_herds._exit_tree", _qt)


func _exit_tree_q34() -> void:
	teardown()


## The crowd one species is drawn by, made the first time one is near enough to see.
func _crowd(species: String) -> CreatureCrowd:
	var _qt := ValleyLife.QB()
	var _qr: CreatureCrowd = _crowd_q34(species)
	ValleyLife.QE("wildlife_herds._crowd", _qt)
	return _qr


func _crowd_q34(species: String) -> CreatureCrowd:
	if not _crowds.has(species):
		var c := CreatureCrowd.make("Wild_" + species, String(CREATURE[species]), [], int(MM_CAP[species]), bool(CASTS.get(species, false)))
		add_child(c)
		_crowds[species] = c
	return _crowds[species] as CreatureCrowd


# ------------------------------------------------------------------ placement

## How far under its own place a beast is drawn: where the country about it is only far ground, that lies lower (RegionPager.FAR_SINK).
func _sunk(a: Animal) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _sunk_q34(a)
	ValleyLife.QE("wildlife_herds._sunk", _qt)
	return _qr


func _sunk_q34(a: Animal) -> float:
	if not streamed or a.lift > 0.0 or maxf(absf(a.pos.x), absf(a.pos.y)) < RegionDesign.HALF_B:
		return 0.0
	return 0.0 if bool((world.get(&"region") as Object).call(&"ground_live", a.pos.x, a.pos.y)) else RegionPager.FAR_SINK


func _ground(x: float, z: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ground_q34(x, z)
	ValleyLife.QE("wildlife_herds._ground", _qt)
	return _qr


func _ground_q34(x: float, z: float) -> float:
	if world != null and world.has_method(&"ground_y_at"):
		return float(world.call(&"ground_y_at", x, z))
	return 0.0


## `species` "" is any animal; `edges`: a shy one may stand in a settlement's edge ring (at placement, and at twilight).
func _place_ok(p: Vector2, species := "", edges := true) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _place_ok_q34(p, species, edges)
	ValleyLife.QE("wildlife_herds._place_ok", _qt)
	return _qr


func _place_ok_q34(p: Vector2, species := "", edges := true) -> bool:
	for t: Dictionary in towns:
		var dt := p.distance_to(t["c"] as Vector2)
		if dt < float(t["r"]) and not (species in ["birds", "crow"]):
			return false
		if dt < float(t["e"]) and species in SHY and not edges:
			return false
	if streamed:
		if not _area.has_point(p):
			return false
	elif absf(p.x) > _bounds or absf(p.y) > _bounds:
		return false
	for k: Dictionary in keep_out:
		if p.distance_to(k["c"] as Vector2) < float(k["r"]):
			return false
	if HandBars.barred(p, false):          # lane DG: no beast stands in a wall a player set
		return false
	if world != null:
		var ls: Variant = world.get(&"landscape")
		if streamed and not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(p):
			ls = (world.get(&"region") as Object).get(&"design")      # the country's design: by world position, loaded or not
		if ls != null and (ls as Object).has_method(&"_query_river_info"):
			if ((ls as Object).call(&"_query_river_info", p.x, p.y) as Vector2).x < 3.0:
				return false
			if ((ls as Object).call(&"_query_road_info", p.x, p.y) as Vector2).x < 2.0:
				return false
	return true


func _place_all(landmarks: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_place_all_q34(landmarks)
	ValleyLife.QE("wildlife_herds._place_all", _qt)


func _place_all_q34(landmarks: Dictionary) -> void:
	var pl: Dictionary = _doc.get("placement", {}) as Dictionary
	_bounds = float(pl.get("bounds_m", 225.0))
	var cell := float(pl.get("cell_m", 64.0))
	var lm: Dictionary = landmarks
	if lm.is_empty() and world != null and world.has_method(&"get_landmarks"):
		lm = world.call(&"get_landmarks") as Dictionary
	for k_v: Variant in (pl.get("keep_out", []) as Array):
		var k := k_v as Dictionary
		if k.has("xz"):
			keep_out.append({"c": AiData.v2(k["xz"]), "r": float(k["radius_m"]), "what": String(k["what"])})
		for name_v: Variant in (k.get("from_landmarks", []) as Array):
			var l: Variant = lm.get(String(name_v), null)
			var c := Vector2.ZERO
			if l is Vector3:
				c = Vector2((l as Vector3).x, (l as Vector3).z)
			elif l is Dictionary and (l as Dictionary).has("pos"):
				var lp: Vector3 = (l as Dictionary)["pos"]
				c = Vector2(lp.x, lp.z)
			elif String(name_v) != "village_center":
				continue
			keep_out.append({"c": c, "r": float(k["radius_m"]), "what": String(k["what"])})
	# The stag herd keeps its own ground (it lives in the combat encounters).
	for h_v: Variant in (pl.get("fixed_herds", []) as Array):
		var h := h_v as Dictionary
		keep_out.append({"c": AiData.v2(h["xz"]), "r": float(h.get("radius_m", 28.0)), "what": "stag herd"})
	_cell_m = cell
	if streamed:
		# The country: the open pages, and no grazing on the outlying hamlets' pads (Belorgard's town is kept out above).
		_area = world.get(&"world_bounds") as Rect2
		towns.append_array(country_rings(world, pl))
		var tw: Variant = (pl.get("settlements", {}) as Dictionary).get("twilight_h")
		if tw is Array and not (tw as Array).is_empty():
			_twilight = tw
		return                    # cells are placed round the players as they go (_stream_cells)
	var half := int(ceil(_bounds / cell))
	for cz in range(-half, half):
		for cx in range(-half, half):
			_place_cell(cx, cz)


## The settlement record the region planned at `c` ({} when it has none).
## The outlying settlements' rings (`town_ring`): what lives in the wild keeps out of them.
static func country_rings(p_world: Object, placement: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = country_rings_q34(p_world, placement)
	ValleyLife.QE("wildlife_herds.country_rings", _qt)
	return _qr


static func country_rings_q34(p_world: Object, placement: Dictionary) -> Array:
	var out: Array = []
	var hp: Variant = p_world.get(&"hamlet_places")
	for h_v: Variant in (hp as Array if hp is Array else []):
		var h := h_v as Dictionary
		var c: Vector2 = h["pos"]
		if not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(c):
			var ring := town_ring(_settlement_rec(p_world, c), c, float(h["radius_m"]), placement.get("settlements", {}) as Dictionary)
			ring["id"] = int(h.get("idx", -1))
			out.append(ring)
	return out


static func _settlement_rec(world: Object, c: Vector2) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _settlement_rec_q34(world, c)
	ValleyLife.QE("wildlife_herds._settlement_rec", _qt)
	return _qr


static func _settlement_rec_q34(world: Object, c: Vector2) -> Dictionary:
	var rg: Variant = world.get(&"region") if world != null else null
	var ds: Variant = (rg as Object).get(&"design") if rg is Object else null
	if not (ds is Object) or not (&"settlement_recs" in (ds as Object)):
		return {}
	return SettlementPlanner.record_at((ds as Object).get(&"settlement_recs") as Array, c)


## A settlement's rings: `r` reaches past its farthest house, street and centre piece by `margin_m` (never less than the
## hamlet's own radius), `e` a further `edge_m`. Without a plan, the hamlet's radius and 20 m as before.
static func town_ring(rec: Dictionary, c: Vector2, radius_m: float, knobs: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_ring_q34(rec, c, radius_m, knobs)
	ValleyLife.QE("wildlife_herds.town_ring", _qt)
	return _qr


static func town_ring_q34(rec: Dictionary, c: Vector2, radius_m: float, knobs: Dictionary) -> Dictionary:
	var margin := float(knobs.get("margin_m", 8.0))
	var edge := float(knobs.get("edge_m", 20.0))
	if rec.is_empty():
		return {"c": c, "r": radius_m + 20.0, "e": radius_m + 20.0 + edge}
	var far := 0.0
	for b: Dictionary in rec.get("buildings", []):
		far = maxf(far, (b["pos"] as Vector2).distance_to(c) + (b["half"] as Vector2).length())
	for st: Dictionary in rec.get("streets", []):
		for q: Vector2 in st["points"]:
			far = maxf(far, q.distance_to(c))
	for pc: Dictionary in rec.get("centre_pieces", []):
		far = maxf(far, (pc["pos"] as Vector2).distance_to(c) + 2.0)
	var r := maxf(far + margin, float(rec.get("radius", radius_m)))
	return {"c": c, "r": r, "e": r + edge}


## Dawn or dusk by the AI clock (wildlife.json placement.settlements.twilight_h).
func twilight() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = twilight_q34()
	ValleyLife.QE("wildlife_herds.twilight", _qt)
	return _qr


func twilight_q34() -> bool:
	for w: Variant in _twilight:
		if hour >= float((w as Array)[0]) and hour < float((w as Array)[1]):
			return true
	return false


## The settlement whose edge ring (or nearer) `p` is in; {} when none.
func in_town_edge(p: Vector2) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = in_town_edge_q34(p)
	ValleyLife.QE("wildlife_herds.in_town_edge", _qt)
	return _qr


func in_town_edge_q34(p: Vector2) -> Dictionary:
	for t: Dictionary in towns:
		if p.distance_to(t["c"] as Vector2) < float(t["e"]):
			return t
	return {}


## Places one 64 m cell's herd (or none) from the world seed: the same animals whenever it is placed.
func _place_cell(cx: int, cz: int) -> void:
	var _qt := ValleyLife.QB()
	_place_cell_q34(cx, cz)
	ValleyLife.QE("wildlife_herds._place_cell", _qt)


func _place_cell_q34(cx: int, cz: int) -> void:
	var cell := _cell_m
	var eid := ((cx + 64) << 8) | (cz + 64)
	_live_cells[eid] = true
	var cur := RealmRng.Cursor.new(world_seed, eid, RealmRng.STREAM_MON_SPAWN, 0)
	var roll := cur.next_f01()
	var species := ""
	var n := 0
	if roll < 0.22:
		species = "deer"
		n = cur.next_int_range(3, 5)
	elif roll < 0.50:
		species = "rabbit"
		n = cur.next_int_range(1, 3)
	elif roll < 0.78:
		species = "birds"
		n = cur.next_int_range(3, 6)
	elif roll < 0.86:
		species = "crow"          # a few crows walking the open ground
		n = cur.next_int_range(2, 4)
	elif roll < 0.90:
		species = "boar"          # a sounder rooting at a wood edge
		n = cur.next_int_range(1, 3)
	else:
		species = "fox"           # a fox alone or a pair (D-47)
		n = cur.next_int_range(1, 2)
	var centre := Vector2((float(cx) + cur.next_range(0.2, 0.8)) * cell, (float(cz) + cur.next_range(0.2, 0.8)) * cell)
	if not _place_ok(centre):
		return
	if streamed and allow_fn.is_valid() and not ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(centre) and not bool(allow_fn.call(species, centre)):
		return
	_herd_n += 1
	var spread := 5.0 if species == "deer" else (2.5 if species == "rabbit" else (4.0 if species in ["boar", "crow"] else 3.5))
	for i in n:
		# Belorgard alone: the drawing cap is also a placement cap. Streamed, a cell's herd never depends on which other
		# cells are placed (the same animals on every visit); the draw still caps what is drawn (DRAW_RADIUS_M, MM_CAP).
		if not streamed and int(counts[species]) >= int(MM_CAP[species]):
			break
		var ang := cur.next_range(0.0, TAU)
		var p := centre + Vector2(cos(ang), sin(ang)) * cur.next_range(0.6, spread)
		if not _place_ok(p):
			continue
		var a := Animal.new()
		a.id = eid * 8 + i
		a.turn = fposmod(float(a.id) * 0.618, 1.0) * UNSEEN_S
		a.cell = eid
		a.species = species
		a.herd = _herd_n
		a.home = p
		a.pos = p
		a.yaw = cur.next_range(0.0, TAU)
		var lv := _level(a, p, a.yaw)
		if not lv.is_empty():
			a.pos = lv[0]
			a.home = a.pos
			a.yaw = float(lv[1])
		a.y = _ground(a.pos.x, a.pos.y)
		a.beat = cur.next_range(1.0, 8.0)
		a.head_down = cur.next_f01() < 0.7
		animals.append(a)
		counts[species] = int(counts[species]) + 1


## Region on: places the cells within STREAM_R_M of a player (nearest first, a few a tick) and lets go of the herds
## of cells no player is within STREAM_R_M + one cell of. Every player counts the same (`threats`: one per slot).
func _stream_cells(threats: Array) -> void:
	var _qt := ValleyLife.QB()
	_stream_cells_q34(threats)
	ValleyLife.QE("wildlife_herds._stream_cells", _qt)


func _stream_cells_q34(threats: Array) -> void:
	var pts: Array[Vector2] = []
	for th_v: Variant in threats:
		var tp: Vector3 = (th_v as Dictionary)["pos"]
		if tp.is_finite():
			pts.append(Vector2(tp.x, tp.z))
	var keep_r := STREAM_R_M + _cell_m
	# Let go.
	var gone := {}
	for eid: int in _live_cells.keys():
		var c := _cell_centre(eid)
		var near := false
		for q in pts:
			if q.distance_to(c) <= keep_r:
				near = true
				break
		if not near:
			gone[eid] = true
	if not gone.is_empty():
		for a0: Animal in animals:            # lane N: a beast that ran far from its own ground, a hurt one he is after, does not vanish before him
			if gone.has(a0.cell) and pts.any(func(q0: Vector2) -> bool: return q0.distance_to(a0.pos) <= keep_r):
				gone.erase(a0.cell)
	if not gone.is_empty():
		var kept: Array[Animal] = []
		for a: Animal in animals:
			if gone.has(a.cell):
				counts[a.species] = int(counts[a.species]) - 1
			else:
				kept.append(a)
		animals = kept
		for eid: int in gone.keys():
			_live_cells.erase(eid)
	# Place.
	var want: Array = []              # [distance, cx, cz]
	var r := int(ceil(STREAM_R_M / _cell_m))
	for q in pts:
		var qx := floori(q.x / _cell_m)
		var qz := floori(q.y / _cell_m)
		for cz in range(qz - r, qz + r + 1):
			for cx in range(qx - r, qx + r + 1):
				if absi(cx) > 60 or absi(cz) > 60:
					continue          # off any map (the cell id packs -64..191 on each axis)
				var eid := ((cx + 64) << 8) | (cz + 64)
				if _live_cells.has(eid):
					continue
				var d := q.distance_to(Vector2((float(cx) + 0.5) * _cell_m, (float(cz) + 0.5) * _cell_m))
				if d <= STREAM_R_M:
					want.append([d, cx, cz])
	if want.is_empty():
		return
	want.sort_custom(func(u: Array, v: Array) -> bool: return float(u[0]) < float(v[0]) or (float(u[0]) == float(v[0]) and (int(u[1]) < int(v[1]) or (int(u[1]) == int(v[1]) and int(u[2]) < int(v[2])))))
	var placed := 0
	for w: Array in want:
		var eid := ((int(w[1]) + 64) << 8) | (int(w[2]) + 64)
		if _live_cells.has(eid):
			continue                  # two players wanted it
		_place_cell(int(w[1]), int(w[2]))
		placed += 1
		if placed >= STREAM_CELLS_PER_TICK:
			break


func _cell_centre(eid: int) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _cell_centre_q34(eid)
	ValleyLife.QE("wildlife_herds._cell_centre", _qt)
	return _qr


func _cell_centre_q34(eid: int) -> Vector2:
	return Vector2((float((eid >> 8) - 64) + 0.5) * _cell_m, (float((eid & 0xff) - 64) + 0.5) * _cell_m)


## Where near `p` this animal can stand with level feet: [place, heading], or empty.
func _level(a: Animal, p: Vector2, yaw: float) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _level_q34(a, p, yaw)
	ValleyLife.QE("wildlife_herds._level", _qt)
	return _qr


func _level_q34(a: Animal, p: Vector2, yaw: float) -> Array:
	return CreatureGround.settle(String(CREATURE[a.species]), _ground, p, yaw, _place_ok)


# ------------------------------------------------------------------ behaviour

## How close a player moving at `gait` may come before `species` bolts (spec 4.2).
func flee_radius(species: String, gait: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = flee_radius_q34(species, gait)
	ValleyLife.QE("wildlife_herds.flee_radius", _qt)
	return _qr


func flee_radius_q34(species: String, gait: String) -> float:
	var f: Dictionary = _flee.get(species, _flee.get("deer", {})) as Dictionary
	return float(f.get(gait, f.get("run", 13.0)))


## The gait of a player slot's actor: sneak (crouched), walk, run or sprint.
static func gait_of(actor: Object) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = gait_of_q34(actor)
	ValleyLife.QE("wildlife_herds.gait_of", _qt)
	return _qr


static func gait_of_q34(actor: Object) -> String:
	if actor == null or not is_instance_valid(actor):
		return "run"
	if bool(actor.get(&"crouched")):
		return "sneak"
	var v: Variant = actor.get(&"velocity")
	var sp := Vector2((v as Vector3).x, (v as Vector3).z).length() if v is Vector3 else 0.0
	if bool(actor.get(&"sprint")) and sp > 3.4:
		return "sprint"
	if sp < 0.2:
		return "sneak"       # standing still frightens nothing more than a crouch does
	return "walk" if sp < 3.4 else "run"


## A fight within 30 m scatters everything (spec 4.3).
func notify_combat(at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	notify_combat_q34(at)
	ValleyLife.QE("wildlife_herds.notify_combat", _qt)


func notify_combat_q34(at: Vector3) -> void:
	_combat_at = at


## An arrow (or bolt) landed at `at`: everything within wildlife.json triggers.arrow_impact_flee_m bolts away from it
## on the next tick (spec 4.3), however quietly the archer stands.
func notify_arrow_impact(at: Vector3) -> void:
	var _qt := ValleyLife.QB()
	notify_arrow_impact_q34(at)
	ValleyLife.QE("wildlife_herds.notify_arrow_impact", _qt)


func notify_arrow_impact_q34(at: Vector3) -> void:
	var r := float((_doc.get("triggers", {}) as Dictionary).get("arrow_impact_flee_m", 8.0))
	_noises.append([at, r])


## A noise at `at` (a rider at the gallop, a shout, a fight's clatter): everything within `radius` bolts on the next tick.
func notify_noise(at: Vector3, radius: float) -> void:
	var _qt := ValleyLife.QB()
	notify_noise_q34(at, radius)
	ValleyLife.QE("wildlife_herds.notify_noise", _qt)


func notify_noise_q34(at: Vector3, radius: float) -> void:
	_noises.append([at, clampf(radius, 0.0, 40.0)])


## Cloud U part 3 (game/world/wayside): a herd that walks across the road from `from` to `to` (a trot at `speed`),
## then grazes there like any herd (wary, flees from players, riders, carts, noise and arrows). Returns its herd id
## (remove_herd lets it go). `n` is clamped to 1..16; ids are kept clear of the placed cells' (cell -1: never streamed out).
func add_crossing(species: String, n: int, from: Vector2, to: Vector2, speed: float) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = add_crossing_q34(species, n, from, to, speed)
	ValleyLife.QE("wildlife_herds.add_crossing", _qt)
	return _qr


func add_crossing_q34(species: String, n: int, from: Vector2, to: Vector2, speed: float) -> int:
	if _torn_down or not (species in SPECIES):
		return -1
	_herd_n += 1
	var herd := _herd_n
	var dir := (to - from).normalized() if from.distance_to(to) > 0.1 else Vector2(0, 1)
	var side := Vector2(-dir.y, dir.x)
	for i in clampi(n, 1, 16):
		var a := Animal.new()
		a.id = (1 << 40) + herd * 32 + i
		a.cell = -1
		a.species = species
		a.herd = herd
		var lat := (float(i) - float(n - 1) * 0.5) * 1.1
		a.pos = from - dir * float(i) * 1.4 + side * lat
		a.home = to + side * lat
		a.flee_to = a.home
		a.flee_speed = clampf(speed, 1.0, 8.0)
		a.yaw = atan2(dir.x, dir.y)
		a.y = _ground(a.pos.x, a.pos.y)
		a.state = FLEE
		a.delay = float(i) * 0.25
		a.head_down = false
		if species in ["birds", "crow"]:
			a.lift = 4.0
		a.beat = 2.0
		animals.append(a)
		counts[species] = int(counts[species]) + 1
	return herd


## Lets a crossing herd go (out of sight behind the player).
func remove_herd(herd: int) -> void:
	var _qt := ValleyLife.QB()
	remove_herd_q34(herd)
	ValleyLife.QE("wildlife_herds.remove_herd", _qt)


func remove_herd_q34(herd: int) -> void:
	var kept: Array[Animal] = []
	for a: Animal in animals:
		if a.herd == herd and a.cell == -1:
			counts[a.species] = int(counts[a.species]) - 1
		else:
			kept.append(a)
	animals = kept


## The animals of one herd: [{pos: Vector3, state, species}] (tests, the wayside's animals_near).
func herd_members(herd: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = herd_members_q34(herd)
	ValleyLife.QE("wildlife_herds.herd_members", _qt)
	return _qr


func herd_members_q34(herd: int) -> Array:
	var out: Array = []
	for a: Animal in animals:
		if a.herd == herd:
			out.append({"pos": Vector3(a.pos.x, a.y + a.lift, a.pos.y), "state": a.state, "species": a.species})
	return out


## Where the road carts are now (Vector3 each): deer within triggers.cart_wary_m lift their heads and watch one pass.
func set_carts(points: Array) -> void:
	var _qt := ValleyLife.QB()
	set_carts_q34(points)
	ValleyLife.QE("wildlife_herds.set_carts", _qt)


func set_carts_q34(points: Array) -> void:
	_carts = points


## `threats`: [{pos: Vector3, gait: String, scent (optional): how well a beast finds him in this weather, 0..1}] one
## per player slot.
func tick(p_dt: float, threats: Array) -> void:
	var _qt := ValleyLife.QB()
	tick_q34(p_dt, threats)
	ValleyLife.QE("wildlife_herds.tick", _qt)


func tick_q34(p_dt: float, threats: Array) -> void:
	if _torn_down:
		return
	var tr: Dictionary = _doc.get("triggers", {}) as Dictionary
	var re: Dictionary = _doc.get("reactions", {}) as Dictionary
	var calm_after := float((re.get("wary", {}) as Dictionary).get("calm_after_s", 6.0))
	var combat_r := float(tr.get("combat_flee_m", 30.0))
	var cart_r := float(tr.get("cart_wary_m", 10.0))
	var cart_species: Array = tr.get("cart_wary_animals", ["deer"]) as Array
	var fleeing := 0
	var wary := 0
	var ambling := 0
	var bolted: Dictionary = {}     # herd -> position of the first to bolt this tick
	if streamed:
		_stream_wait -= p_dt
		if _stream_wait <= 0.0:
			_stream_wait = 0.2
			_stream_cells(threats)
	var day := not towns.is_empty() and not twilight()
	# Out of sight nobody sees it move, and nobody is near enough for it to bolt: it lives on every UNSEEN_S, each in its own turn. A fight or a
	# shot is heard by all in the frame it falls.
	var calm_all := visuals and not every_frame and _combat_at == Vector3.INF and _noises.is_empty()
	_lived = fposmod(_lived + p_dt, UNSEEN_S)
	for a: Animal in animals:
		a.owed += p_dt
		if calm_all and a.state == GRAZE and a.drawn_at == Vector2.INF and a.away != INF and fposmod(_lived + a.turn, UNSEEN_S) >= p_dt:
			ambling += 1 if a.walk_to != Vector2.INF else 0
			continue
		var dt := a.owed
		a.owed = 0.0
		a.away = INF
		a.t += dt
		if a.lift <= 0.0 and HandBars.barred(a.pos, false):
			a.pos = HandBars.slide(a.pos, a.pos, dt, false)      # lane DG: a wall was put round it
			a.y = _ground(a.pos.x, a.pos.y)
		var near := INF
		var near_p := Vector2.ZERO
		var radius := 0.0
		for th_v: Variant in threats:
			var th := th_v as Dictionary
			var tp: Vector3 = th["pos"]
			var d := a.pos.distance_to(Vector2(tp.x, tp.z))
			a.away = minf(a.away, d)
			var r := flee_radius(a.species, String(th.get("gait", "run"))) * float(th.get("scent", 1.0))
			if d - r < near - radius:
				near = d
				radius = r
				near_p = Vector2(tp.x, tp.z)
		if _combat_at != Vector3.INF:
			var dc := a.pos.distance_to(Vector2(_combat_at.x, _combat_at.z))
			if dc < combat_r and a.state != FLEE:
				near = dc
				radius = combat_r
				near_p = Vector2(_combat_at.x, _combat_at.z)
		for nz: Array in _noises:
			var np: Vector3 = nz[0]
			var dn := a.pos.distance_to(Vector2(np.x, np.z))
			if dn < float(nz[1]) and a.state != FLEE:
				near = 0.0              # a startle: bolts whatever the radius
				radius = float(nz[1])
				near_p = Vector2(np.x, np.z)
				arrow_scares += 1       # once an animal, however many arrows landed by it this tick
				break
		var cart_near := Vector2.INF
		if a.species in cart_species and a.state != FLEE:
			for cp_v: Variant in _carts:
				var cp := cp_v as Vector3
				if a.pos.distance_to(Vector2(cp.x, cp.z)) < cart_r:
					cart_near = Vector2(cp.x, cp.z)
					break
		match a.state:
			GRAZE:
				if day and a.walk_to == Vector2.INF and a.species in SHY and a.t > 2.0 and near > radius * _wary_mult:
					_leave_town(a)
				if a.walk_to != Vector2.INF and near > radius * _wary_mult and cart_near == Vector2.INF:
					ambling += 1
					_amble(a, dt)
					continue
				a.walk_to = Vector2.INF
				if near <= radius and _stands_ground(a):
					a.state = WARY
					a.t = 0.0
					a.calm = -4.0             # holds its ground and stares for a few seconds longer
					a.head_down = false
					a.stood = true
					counts["stood_ground"] = int(counts["stood_ground"]) + 1
				elif near <= radius:
					_bolt(a, near_p, 0.0, re)
					bolted[a.herd] = near_p
				elif near <= radius * _wary_mult or cart_near != Vector2.INF:
					a.state = WARY
					a.t = 0.0
					a.calm = 0.0
					a.head_down = false
					if near > radius * _wary_mult:
						cart_wary += 1
				else:
					_graze(a, dt, re)
			WARY:
				wary += 1
				if cart_near != Vector2.INF and near > radius * _wary_mult:
					# Watching the cart go by: head up, turned to it, and calm again once it has passed.
					a.yaw = lerp_angle(a.yaw, atan2(cart_near.x - a.pos.x, cart_near.y - a.pos.y), clampf(dt * 3.0, 0.0, 1.0))
					a.calm = 0.0
					continue
				a.yaw = lerp_angle(a.yaw, atan2(near_p.x - a.pos.x, near_p.y - a.pos.y), clampf(dt * 5.0, 0.0, 1.0)) if near < INF else a.yaw
				if near <= radius * (0.5 if a.stood else 1.0) and not (a.stood and a.t < 1.5):
					_bolt(a, near_p, 0.0, re)
					bolted[a.herd] = near_p
				elif near > radius * _wary_mult:
					a.calm += dt
					if a.calm >= calm_after:
						a.state = GRAZE
						a.stood = false
						a.t = 0.0
				else:
					a.calm = 0.0
			FLEE:
				fleeing += 1
				if a.delay > 0.0:
					a.delay -= dt
					continue
				var to := a.flee_to - a.pos
				var dist := to.length()
				if dist < 0.6:
					a.state = WARY if near < radius * _wary_mult else GRAZE
					a.t = 0.0
					a.calm = 0.0
					a.home = a.pos
					if a.state == GRAZE and AMBLE.has(a.species):
						a.walk_to = a.flee_to          # the last steps to level ground, at a walk
					a.lift = 0.0
					a.y = _ground(a.pos.x, a.pos.y)
					continue
				var dir := to / dist
				if a.species == "rabbit":
					dir = dir.rotated(sin(a.t * 9.0 + float(a.id)) * 0.7)     # the zig-zag dash
				if not _go(a, a.pos + dir * minf(dist, a.flee_speed * dt), a.flee_to, dt):
					a.flee_to = a.pos          # no way on: it stands at bay here
				a.yaw = lerp_angle(a.yaw, atan2(dir.x, dir.y), clampf(dt * 14.0, 0.0, 1.0))
				a.y = _ground(a.pos.x, a.pos.y)
				if a.species == "birds" or a.species == "crow":
					a.lift = minf(9.0, a.lift + dt * 5.0) if dist > 8.0 else maxf(0.0, a.lift - dt * 6.0)
	# The rest of a herd follows the first to bolt, 0.3 s behind.
	if not bolted.is_empty():
		var follow := float((re.get("flee_deer", {}) as Dictionary).get("herd_follow_s", 0.3))
		for a: Animal in animals:
			if a.state != FLEE and bolted.has(a.herd):
				_bolt(a, bolted[a.herd] as Vector2, follow, re)
	_combat_at = Vector3.INF
	_noises.clear()
	counts["fleeing"] = fleeing
	counts["wary"] = wary
	counts["ambling"] = ambling
	if visuals:
		_draw(threats, p_dt)


## A boar sometimes turns and faces what frightened it (wildlife.json stand_and_face_chance), once per scare.
func _stands_ground(a: Animal) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _stands_ground_q34(a)
	ValleyLife.QE("wildlife_herds._stands_ground", _qt)
	return _qr


func _stands_ground_q34(a: Animal) -> bool:
	if a.species != "boar" or a.stood:
		return false
	var chance := 0.25
	for an_v: Variant in (_doc.get("animals", []) as Array):
		if String((an_v as Dictionary).get("id", "")) == "boar":
			chance = float((an_v as Dictionary).get("stand_and_face_chance", 0.25))
	return RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_BESTIARY, a.n + 77, 3, 0.0, 1.0) < chance


func _graze(a: Animal, dt: float, re: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_graze_q34(a, dt, re)
	ValleyLife.QE("wildlife_herds._graze", _qt)


func _graze_q34(a: Animal, dt: float, re: Dictionary) -> void:
	if a.stand_yaw != INF:
		a.yaw = lerp_angle(a.yaw, a.stand_yaw, clampf(dt * 2.5, 0.0, 1.0))
		if absf(wrapf(a.yaw - a.stand_yaw, -PI, PI)) < 0.02:
			a.stand_yaw = INF
	a.beat -= dt
	if a.beat > 0.0:
		return
	a.n += 1
	var g: Dictionary = re.get("grazing", {}) as Dictionary
	a.head_down = not a.head_down
	var span: Array = (g.get("head_down_s", [4, 10]) if a.head_down else g.get("head_up_s", [1, 2])) as Array
	a.beat = RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_BESTIARY, a.n, 0, float(span[0]), float(span[1]))
	if a.head_down:
		# A few steps between mouthfuls, never far from where the herd was placed. Animals with walk frames
		# amble there; a songbird flits (it has no walk).
		var step: Array = g.get("step_m", [0.5, 1.0]) as Array
		var amb: Array = AMBLE.get(a.species, []) as Array
		var ang := RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_BESTIARY, a.n, 1, 0.0, TAU)
		var d := RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_BESTIARY, a.n, 2, float(step[0]), float(step[1]))
		if not amb.is_empty():
			d *= float(amb[2])
		var p := a.pos + Vector2(sin(ang), cos(ang)) * d
		var lv := _level(a, p, ang)
		if not lv.is_empty() and (lv[0] as Vector2).distance_to(a.home) < 8.0 and _place_ok(lv[0], a.species, twilight()):
			p = lv[0]
			a.stand_yaw = float(lv[1])
			if amb.is_empty():
				a.pos = p
				a.yaw = ang
				a.y = _ground(p.x, p.y)
			else:
				a.walk_to = p
				a.head_down = false


## Day has come and a shy animal is in a settlement's edge ring: it walks out, away from the middle, to a level place
## past the ring, and grazes there (its home now).
func _leave_town(a: Animal) -> void:
	var _qt := ValleyLife.QB()
	_leave_town_q34(a)
	ValleyLife.QE("wildlife_herds._leave_town", _qt)


func _leave_town_q34(a: Animal) -> void:
	var t := in_town_edge(a.pos)
	if t.is_empty():
		return
	var c: Vector2 = t["c"]
	var out := a.pos - c
	out = out.normalized() if out.length() > 0.1 else Vector2(sin(a.yaw), cos(a.yaw))
	for k in 7:
		var dir := out.rotated(0.35 * float((k + 1) >> 1) * (1.0 if k & 1 else -1.0))
		var to := c + dir * (float(t["e"]) + 3.0)
		var lv := _level(a, to, atan2(dir.x, dir.y))
		if not lv.is_empty():
			to = lv[0]
		if _place_ok(to, a.species, false):
			a.walk_to = to
			a.home = to
			a.stand_yaw = float(lv[1]) if not lv.is_empty() else INF
			a.head_down = false
			town_leavers += 1
			return
	a.t = 0.0                    # nowhere level to go: looks again in two seconds


## One step to `to` on the way to `goal`, round the walls and pits hands have made (lane DG). False once it has come no
## further for a second.
func _go(a: Animal, to: Vector2, goal: Vector2, dt: float) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _go_q34(a, to, goal, dt)
	ValleyLife.QE("wildlife_herds._go", _qt)
	return _qr


func _go_q34(a: Animal, to: Vector2, goal: Vector2, dt: float) -> bool:
	if a.lift > 1.5 or a.species in ["birds", "crow"] and a.state == FLEE or not HandBars.about(a.pos):
		a.pos = to
		return true
	if a.way == null:
		a.way = WalkRound.new()
		a.way.hands = false
	var was := a.pos
	var q := a.way.next(Vector3(a.pos.x, 0.0, a.pos.y), Vector3(to.x, 0.0, to.y), dt, Vector3(goal.x, 0.0, goal.y))
	a.pos = Vector2(q.x, q.z)
	a.pushed = a.pushed + dt if a.pos.distance_to(was) < was.distance_to(to) * 0.3 else 0.0
	return a.pushed < 1.0


## One step of an amble: turn, walk, arrive and put the head back down.
func _amble(a: Animal, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_amble_q34(a, dt)
	ValleyLife.QE("wildlife_herds._amble", _qt)


func _amble_q34(a: Animal, dt: float) -> void:
	var amb: Array = AMBLE[a.species]
	var to := a.walk_to - a.pos
	var dist := to.length()
	if dist < 0.08:
		a.walk_to = Vector2.INF
		a.head_down = true
		return
	var dir := to / dist
	var step := minf(dist, float(amb[0]) * dt)
	if not _go(a, a.pos + dir * step, a.walk_to, dt):
		a.walk_to = a.pos
	a.walked += step
	a.yaw = lerp_angle(a.yaw, atan2(dir.x, dir.y), clampf(dt * 4.0, 0.0, 1.0))
	a.y = _ground(a.pos.x, a.pos.y)


func _bolt(a: Animal, from: Vector2, delay: float, re: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_bolt_q34(a, from, delay, re)
	ValleyLife.QE("wildlife_herds._bolt", _qt)


func _bolt_q34(a: Animal, from: Vector2, delay: float, re: Dictionary) -> void:
	var key := "flee_rabbit" if a.species == "rabbit" else ("flee_birds" if a.species in ["birds", "crow"] else "flee_deer")
	var r: Dictionary = re.get(key, {}) as Dictionary
	var dr: Array = r.get("distance_m", [20, 40]) as Array
	a.n += 1
	var dist := RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_HUNT, a.n, 0, float(dr[0]), float(dr[1]))
	var away := a.pos - from
	away = away.normalized() if away.length() > 0.05 else Vector2(sin(a.yaw), cos(a.yaw))
	away = away.rotated(RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_HUNT, a.n, 1, -0.35, 0.35))
	var to := a.pos + away * dist
	# Never into the town, a camp or the river: turn along the edge instead.
	var tries := 0
	var tw := twilight()
	while not (_place_ok(to, a.species, tw) and _place_ok(a.pos.lerp(to, 0.5), a.species, tw)) and tries < 6:
		tries += 1
		away = away.rotated(0.6 if (a.id & 1) == 0 else -0.6)
		to = a.pos + away * dist
	if streamed:
		a.flee_to = Vector2(clampf(to.x, _area.position.x, _area.end.x), clampf(to.y, _area.position.y, _area.end.y))
	else:
		a.flee_to = Vector2(clampf(to.x, -_bounds, _bounds), clampf(to.y, -_bounds, _bounds))
	var sp: Array = r.get("speed_mps", [7, 9]) as Array
	if a.species == "rabbit" or a.species == "boar":
		sp = [6, 8]
	elif a.species in ["birds", "crow", "fox"]:
		sp = [8, 11]
	a.flee_speed = RealmRng.draw_float_range(world_seed, a.id, RealmRng.STREAM_MON_HUNT, a.n, 2, float(sp[0]), float(sp[1]))
	var lv := _level(a, a.flee_to, atan2(away.x, away.y))
	a.stand_yaw = INF
	if not lv.is_empty():
		a.flee_to = lv[0]
		a.stand_yaw = float(lv[1])
	a.state = FLEE
	a.walk_to = Vector2.INF
	a.t = 0.0
	a.delay = delay
	a.head_down = false
	flee_events += 1


## The pose frame an animal shows now.
static func frame_of(a: Animal) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = frame_of_q34(a)
	ValleyLife.QE("wildlife_herds.frame_of", _qt)
	return _qr


static func frame_of_q34(a: Animal) -> String:
	var moving := a.state == FLEE and a.delay <= 0.0
	var ambling := a.state == GRAZE and a.walk_to != Vector2.INF
	var pair: Array = AMBLE.get(a.species, [0.0, 1.0, 1.0]) as Array
	var step_a := fmod(a.walked / maxf(float(pair[1]), 0.05), 1.0) < 0.5
	match a.species:
		"birds", "crow":
			if moving and a.lift > 0.25:
				return "fly_a" if fmod(a.t * 7.0 + float(a.id & 7) * 0.3, 1.0) < 0.5 else "fly_b"
			if ambling:
				return "walk_a" if step_a else "walk_b"
			if a.state == GRAZE and a.head_down:
				# Pecking: head down for a beat, up for a beat.
				return "peck" if fmod(a.t * 1.6 + float(a.id & 7) * 0.21, 1.0) < 0.55 else "perch"
			return "perch"
		"rabbit":
			if moving:
				return "hop" if fmod(a.t * 5.0, 1.0) < 0.5 else "hop_b"
			if ambling:
				return "hop" if step_a else "hop_b"
			return "alert" if a.state == WARY else "sit"
		"fox":
			if moving:
				return "run_a" if fmod(a.t * 4.2 + float(a.id & 3) * 0.25, 1.0) < 0.5 else "run_b"
			if ambling:
				return "walk_a" if step_a else "walk_b"
			return "sit" if (a.state == GRAZE and not a.head_down) else "stand"
		"boar":
			if moving:
				return "run_a" if fmod(a.t * 4.0 + float(a.id & 3) * 0.25, 1.0) < 0.5 else "run_b"
			if ambling:
				return "walk_a" if step_a else "walk_b"
			return "root" if (a.state == GRAZE and a.head_down) else "stand"
	if moving:
		return "run_a" if fmod(a.t * 3.4 + float(a.id & 3) * 0.25, 1.0) < 0.5 else "run_b"
	if ambling:
		return "walk_a" if step_a else "walk_b"
	return "graze" if (a.state == GRAZE and a.head_down) else "stand"


## The clip an animal shows now, and how long it takes to settle into it.
static func clip_of(a: Animal) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = clip_of_q34(a)
	ValleyLife.QE("wildlife_herds.clip_of", _qt)
	return _qr


static func clip_of_q34(a: Animal) -> String:
	var moving := a.state == FLEE and a.delay <= 0.0
	var ambling := a.state == GRAZE and a.walk_to != Vector2.INF
	match a.species:
		"birds", "crow":
			if moving:
				return "fly" if a.lift > 0.05 or a.t < 0.4 else "run"
			return "walk" if ambling else ("peck" if a.state == GRAZE and a.head_down else "perch")
		"rabbit":
			return "run" if moving or ambling else ("alert" if a.state != GRAZE else ("graze" if a.head_down else "sit"))
	if moving:
		return "run"
	if ambling:
		return "walk"
	if a.state != GRAZE:
		return "alert"
	if a.head_down:
		return "root" if a.species == "boar" else ("stand" if a.species == "fox" else "graze")
	return "sit" if a.species == "fox" else "stand"


func _draw(threats: Array, dt: float) -> void:
	var _qt := ValleyLife.QB()
	_draw_q34(threats, dt)
	ValleyLife.QE("wildlife_herds._draw", _qt)


func _draw_q34(threats: Array, dt: float) -> void:
	for c: CreatureCrowd in _crowds.values():
		c.begin()
	for a: Animal in animals:
		var near := 0.0 if threats.is_empty() else a.away
		if near > float(DRAW_RADIUS_M[a.species]):
			a.drawn_at = Vector2.INF
			continue
		var c := _crowd(a.species)
		if a.play == null:
			a.play = CreatureCrowd.Play.new()
			a.play.phase = fposmod(float(a.id) * 0.618, 1.0)
			a.drawn_yaw = a.yaw
		var metres := a.pos.distance_to(a.drawn_at) if a.drawn_at != Vector2.INF else 0.0
		a.drawn_at = a.pos
		a.drawn_yaw = lerp_angle(a.drawn_yaw, a.yaw, minf(1.0, dt * 9.0)) if dt > 0.0 else a.yaw
		var clip := clip_of(a)
		c.advance(a.play, clip, dt, metres if metres < 2.0 else 0.0, 0.15 if a.state != GRAZE else 0.4)
		if near < SLOPE_M and a.lift <= 0.0:
			var f := Vector2(sin(a.drawn_yaw), cos(a.drawn_yaw)) * 0.4
			var rise := _ground(a.pos.x + f.x, a.pos.y + f.y) - _ground(a.pos.x - f.x, a.pos.y - f.y)
			a.pitch = lerpf(a.pitch, clampf(-atan2(rise, 0.8), -0.45, 0.45), minf(1.0, dt * 7.0))
		else:
			a.pitch = lerpf(a.pitch, 0.0, minf(1.0, dt * 4.0))
		# A herd is of one coat for the most part; songbirds are mixed.
		var kinds := maxi(1, c.model.coats.size())
		var coat := (a.id if a.species == "birds" else (a.herd if (a.id & 7) != 2 else a.herd + 1)) % kinds
		c.add(Transform3D(Basis(Vector3.UP, a.drawn_yaw) * Basis(Vector3.RIGHT, a.pitch), Vector3(a.pos.x, a.y + a.lift - _sunk(a), a.pos.y)), a.play, coat)
	var total := 0
	for c: CreatureCrowd in _crowds.values():
		total += c.finish()
	counts["drawn"] = total


func nearest(species: String, to: Vector3) -> Animal:
	var _qt := ValleyLife.QB()
	var _qr: Animal = nearest_q34(species, to)
	ValleyLife.QE("wildlife_herds.nearest", _qt)
	return _qr


func nearest_q34(species: String, to: Vector3) -> Animal:
	var best: Animal = null
	var bd := INF
	for a: Animal in animals:
		if a.species == species:
			var d := a.pos.distance_to(Vector2(to.x, to.z))
			if d < bd:
				bd = d
				best = a
	return best


func drawn_mesh_count() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = drawn_mesh_count_q34()
	ValleyLife.QE("wildlife_herds.drawn_mesh_count", _qt)
	return _qr


func drawn_mesh_count_q34() -> int:
	var n := 0
	for sp: String in _crowds:
		if (_crowds[sp] as CreatureCrowd).visible:
			n += 1
	return n
