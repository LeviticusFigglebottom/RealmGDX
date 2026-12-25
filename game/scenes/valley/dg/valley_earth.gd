class_name ValleyEarth
extends Node3D
## Lane DG (docs/cloud/dg/EARTH.md): the ground of the walked world that hands can change. One node under
## LivingValley (`of()`), built from ValleyEconomyBinding.after_world_ready.
##
## The world's ground stays what it is: a height table with a height map under the feet. Where somebody digs, the 8 m
## plot round the place is opened: it is taken out of the terrain's mesh, its height-map nodes sink out of reach, and
## the plot's own mesh and collision stand in its place, whole ground looking and feeling as before. All geometry is
## made on worker threads, one job at a time; the main thread swaps finished meshes and shapes in one step, so there
## is never a frame without a floor.
##
## Who may dig where is asked here (`may_dig`); the tool in the hand is ValleyEarthHand. Only the changed cells are
## saved (ValleyEarthSave). Per player slot where a player is meant; the ground itself is one for all.

signal earth_changed(slot: int, cells: Array[Vector3i], what: StringName)
signal warned(slot: int, line: String)

const NODE_NAME := "ValleyEarth"
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const VLB := preload("res://scenes/valley/valley_landscape_builder.gd")
const OUTCROP_M := 150.0                # an outcrop is drawn once somebody is this near
const SHARE := 4                        # a plot's collision lies in SHARE x SHARE parts
const STEP_BUDGET_US := 1500            # a frame, for putting finished ground in place
const LIPS_US := 700                    # a frame, for telling the walkers of new pits
## Tests only: the rule of this name does not hold.
static var planted: StringName = &""
const RIM := 3                          # cells: digging this near a plot's edge opens the next plot too

var host: Node = null
var world: ValleyWorld = null
var visuals := true
var ledger := EarthLedger.new()
var guards := {}                        # id -> Callable(slot, cell) -> Dictionary
var stats := {"jobs": 0, "swap_us_max": 0, "start_us_max": 0, "job_ms_max": 0.0, "opened": 0, "by": {}}

var _open := {}                         # Vector2i plot -> true: live in the world
var _want := {}                         # Vector2i plot -> true: to be opened
var _opening := {}                      # Vector2i plot -> bool: being opened by the job under way; true when changed since
var _dirty := {}                        # Vector2i plot -> true: open, and changed since it was meshed
var _own := {}                          # Vector2i plot -> EarthMesher.Quads: nature's faces
var _nodes := {}                        # Vector2i plot -> {"body", "shape", "mi"}
var _tiles := {}                        # Vector2i tile (64 m) -> its mesh arrays, kept while a plot in it is open
var _cut_roots := {}                    # Vector2i block (128 m) -> instance id of the terrain node it was cut in
var _task := -1
var _steps: Array = []                  # [kind, ...]: a finished job still to be put in place (_run_steps)
var _job := {}
var _root: Node3D = null
var _lips := {}                         # Vector2i column -> true: to be looked at for the walkers (HandBars)
var _told_bare := {}                    # Vector2i column -> true: where the plants know that nothing stands
var _fresh := {}                        # ... and columns laid bare since
var hands := {}                         # slot -> ValleyEarthHand
var lodes: Array[EarthLode] = []        # the ore bodies of this world, one a row of the data's `lodes`
var _seam_key := Vector3i.ZERO          # where he stood when the seam at his feet was last looked for
var _seam := {}
var _shown := {}                        # lode id -> true: its outcrop's plots have been asked for
var _idle := {}                         # Vector2i plot -> true: wanted for the look of it only
var _floors := {}                       # Vector2i plot -> metres, _country_floor's answers
var _way_key := []
var _way := Vector3.INF


static func of(p_host: Node) -> ValleyEarth:
	var _qt := ValleyLife.QB()
	var _qr: ValleyEarth = of_q51(p_host)
	ValleyLife.QE("valley_earth.of", _qt)
	return _qr


static func of_q51(p_host: Node) -> ValleyEarth:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyEarth:
		return n as ValleyEarth
	var nb := ValleyEarth.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func data() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = data_q51()
	ValleyLife.QE("valley_earth.data", _qt)
	return _qr


static func data_q51() -> Dictionary:
	return AiData.load_doc("earth")


static func word(key: String, args: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q51(key, args)
	ValleyLife.QE("valley_earth.word", _qt)
	return _qr


static func word_q51(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((data().get("words", {}) as Dictionary).get(key, "")), args)


static func limit(key: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = limit_q51(key)
	ValleyLife.QE("valley_earth.limit", _qt)
	return _qr


static func limit_q51(key: String) -> float:
	return float((data().get("limits", {}) as Dictionary).get(key, 0.0))


func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var _qt := ValleyLife.QB()
	build_q51(p_world, p_visuals)
	ValleyLife.QE("valley_earth.build", _qt)


func build_q51(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	clear()
	world = p_world
	visuals = p_visuals
	if world == null or not is_instance_valid(world):
		return
	EarthMesher.ensure_tables()
	_root = Node3D.new()
	_root.name = "Earth"
	add_child(_root)
	ledger = EarthLedger.new()
	ledger.seed_val = _seed()
	ledger.field_fn = world.terrain_field_at
	ledger.height_fn = world.natural_y_at
	world.earth = self
	lodes = _find_lodes()
	ledger.set_lodes(lodes)
	var s := _session()
	if s != null:
		var got := ValleyEarthSave.take_restored(s)
		if not got.is_empty():
			var err := ledger.from_dict(got)
			if err != "":
				push_warning("ValleyEarth: the saved ground was refused: %s" % err)
		var ad := ValleyEarthSave.adapter(s)
		if ad != null:
			ad.capture_shared = capture_shared
			ad.capture_slot = capture_slot
	var slot := int(host.get("local_slot")) if host != null and host.get("local_slot") != null else 0
	var h := ValleyEarthHand.new()
	h.name = "Hand_%d" % slot
	h.slot = slot
	h.earth = self
	h.apply(ValleyEarthSave.take_slot(s, slot))
	hands[slot] = h
	add_child(h)
	for p: Vector2i in _needed():
		_want[p] = true
	HandBars.clear("earth")                  # whatever another valley left there
	HandBars.edge_owner = get_instance_id()
	for c: Vector2i in ledger.tops:
		_note_lip(c)
	_tell_walkers(-1)
	settle()                                # behind the loading card: what was dug is open before anyone stands on it


func clear() -> void:
	var _qt := ValleyLife.QB()
	clear_q51()
	ValleyLife.QE("valley_earth.clear", _qt)


func clear_q51() -> void:
	_wait()
	_steps.clear()
	_opening = {}
	_job = {}
	_lips.clear()
	if world != null and HandBars.edge_owner == get_instance_id():
		HandBars.clear("earth")
	for d: Dictionary in [_open, _want, _dirty, _own, _nodes, _tiles, _cut_roots]:
		d.clear()
	for sl: int in hands:
		if is_instance_valid(hands[sl]):
			(hands[sl] as Node).queue_free()
	hands.clear()
	lodes = []
	_seam = {}
	_seam_key = Vector3i.ZERO
	_floors.clear()
	_shown = {}
	_idle = {}
	_told_bare = {}
	_fresh = {}
	var ad := ValleyEarthSave.adapter(_session())
	if ad != null and ad.capture_shared == Callable(self, &"capture_shared"):
		ad.save_shared_dict()               # what stood last is what a save made without a world writes
		ad.capture_shared = Callable()
		ad.capture_slot = Callable()
	if is_instance_valid(_root):
		_root.queue_free()
	_root = null
	if is_instance_valid(world) and world.earth == self:
		world.earth = null
	world = null


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q51()
	ValleyLife.QE("valley_earth._exit_tree", _qt)


func _exit_tree_q51() -> void:
	_wait()
	if HandBars.edge_owner == get_instance_id():
		HandBars.clear("earth")


func capture_shared() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_shared_q51()
	ValleyLife.QE("valley_earth.capture_shared", _qt)
	return _qr


func capture_shared_q51() -> Dictionary:
	return ledger.to_dict() if ledger.count > 0 else {}


## A slot whose hands are not here (another player's) keeps what was last known of them.
func capture_slot(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_slot_q51(slot)
	ValleyLife.QE("valley_earth.capture_slot", _qt)
	return _qr


func capture_slot_q51(slot: int) -> Dictionary:
	if hands.has(slot):
		return (hands[slot] as ValleyEarthHand).capture()
	return ValleyEarthSave.take_slot(_session(), slot) if planted != &"no_other_hands" else {}


func hand(slot: int) -> ValleyEarthHand:
	var _qt := ValleyLife.QB()
	var _qr: ValleyEarthHand = hand_q51(slot)
	ValleyLife.QE("valley_earth.hand", _qt)
	return _qr


func hand_q51(slot: int) -> ValleyEarthHand:
	return hands.get(slot) as ValleyEarthHand


# ------------------------------------------------------------------ the ore bodies

## Every row of the data's `lodes` in its place: the steepest open slope near its landmark, its sheets running along the
## hill and down into it, so the stripe shows from below. The same world gives the same place.
func _find_lodes() -> Array[EarthLode]:
	var _qt := ValleyLife.QB()
	var _qr: Array[EarthLode] = _find_lodes_q51()
	ValleyLife.QE("valley_earth._find_lodes", _qt)
	return _qr


func _find_lodes_q51() -> Array[EarthLode]:
	var out: Array[EarthLode] = []
	for row: Dictionary in data().get("lodes", []):
		var near: Variant = world.landscape.landmarks.get(String(row["near"])) if world.landscape != null else null
		if not (near is Vector3):
			continue
		var want := Vector2((near as Vector3).x + float(row["offset"][0]), (near as Vector3).z + float(row["offset"][1]))
		var best := Vector2.INF
		var most := -INF
		var r := float(row.get("search_m", 12.0))
		for j in range(-6, 7):
			for i in range(-6, 7):
				var p := want + Vector2(float(i), float(j)) * r / 6.0
				if not _lode_room(p):
					continue
				var hr := world.landscape.sample_grid_height(p.x + 2.5, p.y) - world.landscape.sample_grid_height(p.x - 2.5, p.y)
				var hz := world.landscape.sample_grid_height(p.x, p.y + 2.5) - world.landscape.sample_grid_height(p.x, p.y - 2.5)
				var v := minf(Vector2(hr, hz).length(), 4.0) - p.distance_to(want) * 0.02
				if v > most:
					most = v
					best = p
		if best == Vector2.INF:
			continue
		var gx := world.landscape.sample_grid_height(best.x + 2.5, best.y) - world.landscape.sample_grid_height(best.x - 2.5, best.y)
		var gz := world.landscape.sample_grid_height(best.x, best.y + 2.5) - world.landscape.sample_grid_height(best.x, best.y - 2.5)
		var s := ledger.seed_val + hash(String(row["id"])) % 100000
		var turn := (EarthStrata.hash3(1, 2, 3, s) - 0.5) * 40.0
		var cx := floori(best.x * 4.0)
		var cz := floori(best.y * 4.0)
		var mid := Vector3(float(cx), float(ledger.base_top(cx, cz)) - float(row.get("half_deep", 14.0)) * 0.3, float(cz))
		var ore: Variant = EarthStrata.NAMES.find_key(String(row["ore"]))
		out.append(EarthLode.make(String(row["id"]), int(ore), mid, rad_to_deg(atan2(-gx, gz)) + turn, 60.0 + EarthStrata.hash3(4, 5, 6, s) * 20.0, row, s))
	return out


## Open ground for three metres round, no road, water, house or story near.
func _lode_room(p: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _lode_room_q51(p)
	ValleyLife.QE("valley_earth._lode_room", _qt)
	return _qr


func _lode_room_q51(p: Vector2) -> bool:
	if not VLB.WORLD_BOUNDS.grow(-12.0).has_point(p) or p.length() < limit("town_r") + 6.0 \
			or world.road_edge_at(p.x, p.y) < 4.0 or world.river_edge_at(p.x, p.y) < 4.0:
		return false
	for id: String in data().get("story_sites", []):
		var lm: Variant = world.landscape.landmarks.get(id)
		if lm is Vector3 and p.distance_to(Vector2(lm.x, lm.z)) < limit("story_r") + 5.0:
			return false
	for k in 9:
		var q := p + Vector2(float(k % 3 - 1), float(k / 3 - 1)) * 3.0
		if not world.landscape._is_building_clear(q.x, q.y):
			return false
	return true


## The plots a lode shows in are opened when somebody comes within sight of it: their bare stone is drawn by its cells.
## Not before, and behind other work (`_idle`): a world that has just been entered has its country to load.
func _want_outcrops() -> void:
	var _qt := ValleyLife.QB()
	_want_outcrops_q51()
	ValleyLife.QE("valley_earth._want_outcrops", _qt)


func _want_outcrops_q51() -> void:
	var a: Variant = host.get("player_actor") if host != null else null
	if not (a is Node3D) or not is_instance_valid(a):
		return
	var at := (a as Node3D).global_position * 4.0
	for l: EarthLode in lodes:
		if _shown.has(l.id) or Vector2(l.c.x - at.x, l.c.z - at.z).length() > OUTCROP_M * 4.0:
			continue
		_shown[l.id] = true
		for p: Vector2i in l.plots():
			if not _open.has(p) and not _want.has(p) and _has_outcrop(p):
				_want[p] = true
				_idle[p] = true


func _has_outcrop(p: Vector2i) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _has_outcrop_q51(p)
	ValleyLife.QE("valley_earth._has_outcrop", _qt)
	return _qr


func _has_outcrop_q51(p: Vector2i) -> bool:
	for z in range(p.y * 32, p.y * 32 + 32):
		for x in range(p.x * 32, p.x * 32 + 32):
			if ledger.outcrop.has(Vector2i(x, z)):
				return true
	return false


func lode(id: String) -> EarthLode:
	var _qt := ValleyLife.QB()
	var _qr: EarthLode = lode_q51(id)
	ValleyLife.QE("valley_earth.lode", _qt)
	return _qr


func lode_q51(id: String) -> EarthLode:
	for l: EarthLode in lodes:
		if l.id == id:
			return l
	return null


## How much of a lode is gone (0..1), against what such a body holds by its measures.
func worked(l: EarthLode) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = worked_q51(l)
	ValleyLife.QE("valley_earth.worked", _qt)
	return _qr


func worked_q51(l: EarthLode) -> float:
	var n := 0
	for p: Vector2i in l.plots():
		var pl: Dictionary = ledger.plots.get(p, {})
		for k: int in pl:
			var c := EarthLedger.cell_of_key(p, k)
			n += int(pl[k] == EarthStrata.AIR and l.at(c.x, c.y, c.z) == 2)
	return clampf(float(n) / maxf(1.0, l.holds()), 0.0, 1.0)


## The bare seam within reach of a man standing at `pos`: {"lode", "at"}, or {}.
func seam_at(pos: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = seam_at_q51(pos)
	ValleyLife.QE("valley_earth.seam_at", _qt)
	return _qr


func seam_at_q51(pos: Vector3) -> Dictionary:
	var here := EarthLedger.cell_of(pos)
	if here == _seam_key:
		return _seam
	_seam_key = here
	_seam = {}
	for l: EarthLode in lodes:
		if Vector2(l.c.x - float(here.x), l.c.z - float(here.z)).length() > l.reach + 8.0:
			continue
		var best := 7.0
		for dz in range(-7, 8):
			for dx in range(-7, 8):
				var col := Vector2i(here.x + dx, here.z + dz)
				var d := Vector2(float(dx), float(dz)).length()
				if d < best and ledger.outcrop.has(col) and l.at(col.x, ledger.base_top(col.x, col.y) - 1, col.y) > 0:
					best = d
					_seam = {"lode": l, "at": Vector3((float(col.x) + 0.5) * 0.25, pos.y, (float(col.y) + 0.5) * 0.25)}
	return _seam


func prompt_for(t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = prompt_for_q51(t)
	ValleyLife.QE("valley_earth.prompt_for", _qt)
	return _qr


func prompt_for_q51(t: Dictionary) -> String:
	return word("way_out_prompt" if t.has("to") else "seam_prompt")


func interact(slot: int, t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q51(slot, t)
	ValleyLife.QE("valley_earth.interact", _qt)
	return _qr


func interact_q51(slot: int, t: Dictionary) -> bool:
	if t.has("to"):
		climb_out(slot, t["to"])
	elif hands.has(slot) and lode(String(t.get("seam", ""))) != null:
		var l := lode(String(t["seam"]))
		var w := worked(l)
		(hands[slot] as ValleyEarthHand).say("", word("seam_" + l.id) + " " + word("seam_new" if w < 0.02 else ("seam_begun" if w < 0.45 else ("seam_half" if w < 0.85 else "seam_out"))))
	return true


## What the foreman says of the ore when he is asked: both places, and it is written down in the journal.
func tell_ore(slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = tell_ore_q51(slot)
	ValleyLife.QE("valley_earth.tell_ore", _qt)
	return _qr


func tell_ore_q51(slot: int) -> String:
	var s := _session()
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": "deed", "title": word("ore_journal"), "body": word("ore_told_short")})
		s.surfaces.flush()
	return word("ore_told")


# ------------------------------------------------------------------ out of a pit

## Down where he cannot climb out by himself: hands and feet will do it (interact). And the stone of a seam, to look at.
func interact_candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q51(pos)
	ValleyLife.QE("valley_earth.interact_candidates", _qt)
	return _qr


func interact_candidates_q51(pos: Vector3) -> Array:
	if world == null:
		return []
	if world.natural_y_at(pos.x, pos.z) - pos.y < 1.0 or not dug_at(pos):
		var sm := seam_at(pos)
		if sm.is_empty() or hands.values().any(ValleyEarthHand.busy_hand):      # with a tool in hand its own line says what lies there
			return []
		return [{"id": "earth:seam", "kind": "earth_out", "seam": (sm["lode"] as EarthLode).id, "pos": sm["at"], "reach": 2.2, "fixed": true, "bias_deg": -InteractPick.PRIORITY_DEG}]
	var key := [EarthLedger.cell_of(pos), ledger.count]      # asked every frame, and a search: again only when he or the ground has moved
	if key != _way_key:
		_way_key = key
		_way = way_out(pos)
		if _way == pos:
			_way = Vector3.INF
	var out := _way if _way != Vector3.INF else pos
	return [] if out == pos else [{"id": "earth:out", "kind": "earth_out", "to": out, "pos": pos, "reach": INF, "fixed": true, "bias_deg": -20.0}]     # a cellar's own card goes first


func climb_out(slot: int, to: Vector3) -> void:
	var _qt := ValleyLife.QB()
	climb_out_q51(slot, to)
	ValleyLife.QE("valley_earth.climb_out", _qt)


func climb_out_q51(slot: int, to: Vector3) -> void:
	var a: Variant = host.get("player_actor")
	if a is RigActor:
		(a as RigActor).global_position = to + Vector3(0.0, 0.1, 0.0)
		(a as RigActor).velocity = Vector3.ZERO
	if hands.has(slot):
		(hands[slot] as ValleyEarthHand).say("way_out")


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q51()
	ValleyLife.QE("valley_earth._session", _qt)
	return _qr


func _session_q51() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _seed() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _seed_q51()
	ValleyLife.QE("valley_earth._seed", _qt)
	return _qr


func _seed_q51() -> int:
	return int(world.landscape.seed_val) if world.landscape != null else 1


# ------------------------------------------------------------------ questions

func solid(c: Vector3i) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = solid_q51(c)
	ValleyLife.QE("valley_earth.solid", _qt)
	return _qr


func solid_q51(c: Vector3i) -> bool:
	return ledger.solid(c)


func material(c: Vector3i) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = material_q51(c)
	ValleyLife.QE("valley_earth.material", _qt)
	return _qr


func material_q51(c: Vector3i) -> int:
	return ledger.material(c)


## The ground's height where a hand has changed it; NAN where it is nature's still. Any thread may ask.
func changed_y(x: float, z: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = changed_y_q51(x, z)
	ValleyLife.QE("valley_earth.changed_y", _qt)
	return _qr


func changed_y_q51(x: float, z: float) -> float:
	var t: int = ledger.changed_top(floori(x * 4.0), floori(z * 4.0))
	return float(t) * EarthLedger.CELL if t > EarthLedger.NONE else NAN


func ground_y(x: float, z: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = ground_y_q51(x, z)
	ValleyLife.QE("valley_earth.ground_y", _qt)
	return _qr


func ground_y_q51(x: float, z: float) -> float:
	var y := changed_y(x, z)
	return y if not is_nan(y) else world.natural_y_at(x, z)


func dug_depth(x: float, z: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = dug_depth_q51(x, z)
	ValleyLife.QE("valley_earth.dug_depth", _qt)
	return _qr


func dug_depth_q51(x: float, z: float) -> float:
	var y := changed_y(x, z)
	return maxf(float(ledger.base_top(floori(x * 4.0), floori(z * 4.0))) * EarthLedger.CELL - y, 0.0) if not is_nan(y) else 0.0


## Is `p` in ground that hands have opened: below nature's top, in a cell that is gone?
func dug_at(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = dug_at_q51(p)
	ValleyLife.QE("valley_earth.dug_at", _qt)
	return _qr


func dug_at_q51(p: Vector3) -> bool:
	for up: float in [0.1, 0.9]:
		var c := EarthLedger.cell_of(p + Vector3(0.0, up, 0.0))
		if ledger.plots.has(EarthLedger.plot_of(c.x, c.z)) and not ledger.solid(c):
			return true
	return false


## True when nothing round `p` still waits to be opened (an arrival is held until then).
func ready_at(p: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = ready_at_q51(p)
	ValleyLife.QE("valley_earth.ready_at", _qt)
	return _qr


func ready_at_q51(p: Vector3) -> bool:
	var pl := EarthLedger.plot_of(floori(p.x * 4.0), floori(p.z * 4.0))
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			if _want.has(pl + Vector2i(dx, dz)) or _dirty.has(pl + Vector2i(dx, dz)):
				return false
	return true


func add_guard(id: StringName, fn: Callable) -> void:
	var _qt := ValleyLife.QB()
	add_guard_q51(id, fn)
	ValleyLife.QE("valley_earth.add_guard", _qt)


func add_guard_q51(id: StringName, fn: Callable) -> void:
	guards[id] = fn


static func _no(key: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _no_q51(key)
	ValleyLife.QE("valley_earth._no", _qt)
	return _qr


static func _no_q51(key: String) -> Dictionary:
	return {"ok": false, "reason": word(key), "key": key, "deed": &""}


## May this cell be taken away? {ok, reason, key, deed, who}: ok with a deed is possible, and a crime.
func may_dig(slot: int, c: Vector3i) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = may_dig_q51(slot, c)
	ValleyLife.QE("valley_earth.may_dig", _qt)
	return _qr


func may_dig_q51(slot: int, c: Vector3i) -> Dictionary:
	if world == null:
		return _no("not_ready")
	var p := EarthLedger.centre(c)
	var bt := ledger.base_top(c.x, c.z)
	if bt - c.y > int(limit("depth_cells")):
		return _no("too_deep")
	if world.terrain_field_at(p.x, p.z) == null:
		return _no("not_ready")
	if not VLB.WORLD_BOUNDS.has_point(Vector2(p.x, p.z)) and p.y - 0.2 < _country_floor(EarthLedger.plot_of(c.x, c.z)):
		return _no("too_deep")
	if world.road_edge_at(p.x, p.z) < limit("road_m"):
		return _no("road")
	if world.river_edge_at(p.x, p.z) < limit("water_m"):
		return _no("water")
	var at := Vector2(p.x, p.z)
	for id: String in data().get("story_sites", []):
		var lm: Variant = world.landscape.landmarks.get(id)
		if lm is Vector3 and at.distance_to(Vector2(lm.x, lm.z)) < limit("story_r"):
			return _no("story")
	if VLB.WORLD_BOUNDS.has_point(at) and not world.landscape._is_building_clear(p.x, p.z):
		return _no("footing")
	for b: Dictionary in world.landscape.building_records:
		var bp: Vector3 = b["pos"]
		var bs: Vector3 = b["size"]
		if absf(p.x - bp.x) < bs.x * 0.5 + 0.6 and absf(p.z - bp.z) < bs.z * 0.5 + 0.6:
			return _no("footing")
	if _stands_on(p, bt):
		return _no("footing")
	var out := {"ok": true, "reason": "", "key": "", "deed": &"", "who": ""}
	for id: StringName in guards:
		var g: Dictionary = (guards[id] as Callable).call(slot, c) if (guards[id] as Callable).is_valid() else {}
		if g.is_empty():
			continue
		if not bool(g.get("ok", true)):
			return {"ok": false, "reason": String(g.get("reason", "")), "key": String(id), "deed": &""}
		if StringName(g.get("deed", &"")) != &"":
			out = {"ok": true, "reason": String(g.get("reason", "")), "key": String(id), "deed": g["deed"], "who": String(g.get("who", ""))}
	if out["deed"] == &"":
		for row: Dictionary in data().get("owned", []):
			var o: Variant = world.landscape.landmarks.get(String(row["near"]))
			if o is Vector3 and at.distance_to(Vector2(o.x, o.z)) < float(row["r"]):
				return {"ok": true, "reason": word("owned", {"who": row["who"]}), "key": "owned", "deed": &"Dig", "who": row["who"]}
		if at.length() < limit("town_r") or (world.region != null and not VLB.WORLD_BOUNDS.has_point(at) and world.region.design.pads_mat(p.x, p.z) >= 0):
			return {"ok": true, "reason": word("town"), "key": "town", "deed": &"Dig", "who": ""}
	return out


## How deep the country can be opened: its far ground (RegionPager.far_ground_arrays) lies under every page, nowhere higher
## than FAR_SINK below the lowest ground of each 8 m square (RegionPager.far_corner), and must not show in a pit.
func _country_floor(p: Vector2i) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _country_floor_q51(p)
	ValleyLife.QE("valley_earth._country_floor", _qt)
	return _qr


func _country_floor_q51(p: Vector2i) -> float:
	if not _floors.has(p):
		var hr := world.height_range_at((float(p.x) + 0.5) * EarthLedger.PLOT_M, (float(p.y) + 0.5) * EarthLedger.PLOT_M, 4.0, 4.0)
		_floors[p] = ceilf((hr.x - RegionPager.FAR_SINK) / EarthLedger.CELL) * EarthLedger.CELL
	return _floors[p]


## Something that is not ground (a wall, a trunk, a fence, a prop) stands on or beside this cell.
func _stands_on(p: Vector3, bt: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _stands_on_q51(p, bt)
	ValleyLife.QE("valley_earth._stands_on", _qt)
	return _qr


func _stands_on_q51(p: Vector3, bt: int) -> bool:
	if not is_inside_tree():
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.7, 1.4, 0.7)
	q.shape = box
	q.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, float(bt) * EarthLedger.CELL + 0.75, p.z))
	q.collision_mask = 1
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 8):
		var o := hit["collider"] as Node
		if o is StaticBody3D and not _is_ground(o):
			return true
	return false


static func _is_ground(o: Node) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_ground_q51(o)
	ValleyLife.QE("valley_earth._is_ground", _qt)
	return _qr


static func _is_ground_q51(o: Node) -> bool:
	var nm := String(o.name)
	return o.has_meta(&"earth") or nm == "ValleyTerrainCollision" or nm.begins_with("Ground_")


## A man standing at `a` can walk, climb a step of `rise` cells and drop, through dug or open ground, to `b`.
func open_between(a: Vector3, b: Vector3, rise := 4, cells_max := 6000) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = open_between_q51(a, b, rise, cells_max)
	ValleyLife.QE("valley_earth.open_between", _qt)
	return _qr


func open_between_q51(a: Vector3, b: Vector3, rise := 4, cells_max := 6000) -> bool:
	var goal := EarthLedger.cell_of(b)
	var start := _foot(EarthLedger.cell_of(a + Vector3(0, 0.05, 0)))
	var seen := {start: true}
	var q: Array[Vector3i] = [start]
	var i := 0
	while i < q.size() and q.size() < cells_max:
		var c := q[i]
		i += 1
		if absi(c.x - goal.x) <= 1 and absi(c.z - goal.z) <= 1 and absi(c.y - goal.y) <= 3:
			return true
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := Vector3i(c.x + d.x, c.y, c.z + d.y)
			var up := 0
			while up <= rise and solid(n):
				n.y += 1
				up += 1
			if up > rise:
				continue
			n = _foot(n)
			if not seen.has(n) and _room(n) and _room(Vector3i(c.x, maxi(c.y, n.y), c.z)):
				seen[n] = true
				q.append(n)
	return false


func _foot(c: Vector3i) -> Vector3i:
	var _qt := ValleyLife.QB()
	var _qr: Vector3i = _foot_q51(c)
	ValleyLife.QE("valley_earth._foot", _qt)
	return _qr


func _foot_q51(c: Vector3i) -> Vector3i:
	var k := 0
	while k < 60 and not solid(c + Vector3i.DOWN):
		c.y -= 1
		k += 1
	return c


func _room(c: Vector3i) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _room_q51(c)
	ValleyLife.QE("valley_earth._room", _qt)
	return _qr


func _room_q51(c: Vector3i) -> bool:
	for y in 6:                             # 1.5 m: bent under a low roof
		if solid(c + Vector3i(0, y, 0)):
			return false
	return true


## Where the nearest open ground is that a man at `p` could be helped up to; `p` itself when he can walk out.
func way_out(p: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = way_out_q51(p)
	ValleyLife.QE("valley_earth.way_out", _qt)
	return _qr


func way_out_q51(p: Vector3) -> Vector3:
	if dug_depth(p.x, p.z) < 0.6 and not is_nan(p.y) and p.y > ground_y(p.x, p.z) - 0.5:
		return p
	var best := Vector3.INF
	for r in range(1, 28):
		for a in 16:
			var o := Vector2.from_angle(TAU * float(a) / 16.0) * float(r) * 0.5
			var x := p.x + o.x
			var z := p.z + o.y
			if dug_depth(x, z) < 0.3 and world.is_walkable(Vector3(x, world.natural_y_at(x, z), z)):
				best = Vector3(x, ground_y(x, z), z)
				break
		if best != Vector3.INF:
			break
	return p if best == Vector3.INF or open_between(p, best) else best


# ------------------------------------------------------------------ changes

## Takes cells away. {ok, dug: {name: n}, reason, deed}. All or nothing is not promised: what may be dug is dug.
func dig(slot: int, cells: Array[Vector3i], _tool: StringName = &"") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = dig_q51(slot, cells, _tool)
	ValleyLife.QE("valley_earth.dig", _qt)
	return _qr


func dig_q51(slot: int, cells: Array[Vector3i], _tool: StringName = &"") -> Dictionary:
	var dug := {}
	var gone: Array[Vector3i] = []
	var reason := ""
	var deed := &""
	for c: Vector3i in cells:
		if not ledger.solid(c):
			continue
		var may := may_dig(slot, c) if slot >= 0 else {"ok": true, "reason": "", "deed": &""}
		if not bool(may["ok"]):
			reason = String(may["reason"])
			continue
		if StringName(may["deed"]) != &"":
			deed = may["deed"]
			reason = String(may["reason"])
		var nm: String = EarthStrata.NAMES[ledger.material(c)]
		if ledger.set_cell(c, EarthStrata.AIR):
			dug[nm] = int(dug.get(nm, 0)) + 1
			gone.append(c)
			_touch(c)
	if not gone.is_empty():
		earth_changed.emit(slot, gone, &"dug")
	return {"ok": not gone.is_empty(), "dug": dug, "cells": gone, "reason": reason, "deed": deed}


func set_block(slot: int, c: Vector3i, mat: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = set_block_q51(slot, c, mat)
	ValleyLife.QE("valley_earth.set_block", _qt)
	return _qr


func set_block_q51(slot: int, c: Vector3i, mat: int) -> Dictionary:
	if ledger.solid(c):
		return {"ok": false, "reason": ""}
	var held := false                       # a block needs something to stand on or lean against
	for d: Vector3i in EarthMesher.DIRS:
		held = held or ledger.solid(c + d)
	if not held:
		return {"ok": false, "reason": ""}
	if c.y >= ledger.base_top(c.x, c.z):
		var may := may_dig(slot, Vector3i(c.x, ledger.base_top(c.x, c.z) - 1, c.z)) if slot >= 0 else {"ok": true}
		if not bool(may["ok"]):
			return may
	if _somebody_in(c):
		return {"ok": false, "reason": ""}
	if not ledger.set_cell(c, mat):
		return {"ok": false, "reason": ""}
	_touch(c)
	earth_changed.emit(slot, [c] as Array[Vector3i], &"filled")
	return {"ok": true, "reason": ""}


func _somebody_in(c: Vector3i) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _somebody_in_q51(c)
	ValleyLife.QE("valley_earth._somebody_in", _qt)
	return _qr


func _somebody_in_q51(c: Vector3i) -> bool:
	if not is_inside_tree():
		return false
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3.ONE * 0.2
	q.shape = box
	q.transform = Transform3D(Basis.IDENTITY, EarthLedger.centre(c))
	q.collision_mask = 0xFFFFFFFF
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 8):
		if hit["collider"] is CharacterBody3D:
			return true
	return false


func _note_lip(c: Vector2i) -> void:
	var _qt := ValleyLife.QB()
	_note_lip_q51(c)
	ValleyLife.QE("valley_earth._note_lip", _qt)


func _note_lip_q51(c: Vector2i) -> void:
	for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		_lips[c + d] = true


## Whoever walks without physics hears where the ground falls away now (HandBars): the squares either side of a step of
## EDGE_CELLS or more that a hand has made. A little at a time while a ditch is dug; all of it when `budget_us` < 0.
func _tell_walkers(budget_us: int) -> void:
	var _qt := ValleyLife.QB()
	_tell_walkers_q51(budget_us)
	ValleyLife.QE("valley_earth._tell_walkers", _qt)


func _tell_walkers_q51(budget_us: int) -> void:
	if _lips.is_empty() or planted == &"no_lips":
		return
	var till := Time.get_ticks_usec() + budget_us
	var out := {}
	for c: Vector2i in _lips.keys():
		_lips.erase(c)
		var t: int = ledger.changed_top(c.x, c.y)
		var mine := t > EarthLedger.NONE
		if not mine:
			t = ledger.base_top(c.x, c.y)
		var lip := false
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var o: int = ledger.changed_top(c.x + d.x, c.y + d.y)
			if o > EarthLedger.NONE:
				lip = lip or absi(o - t) >= HandBars.EDGE_CELLS
			elif mine:
				lip = lip or absi(ledger.base_top(c.x + d.x, c.y + d.y) - t) >= HandBars.EDGE_CELLS
		out[c] = lip
		if budget_us >= 0 and Time.get_ticks_usec() > till:
			break
	HandBars.set_edges(out)


## The plots a cell's change shows in: its own, and any whose edge it is near.
func _touch(c: Vector3i) -> void:
	var _qt := ValleyLife.QB()
	_touch_q51(c)
	ValleyLife.QE("valley_earth._touch", _qt)


func _touch_q51(c: Vector3i) -> void:
	var col := Vector2i(c.x, c.z)
	_note_lip(col)
	if visuals and not _told_bare.has(col) and ledger.altered(col.x, col.y):
		_fresh[col] = true
	for p: Vector2i in _plots_round(c):
		if _open.has(p):
			_dirty[p] = true
		else:
			_want[p] = true
			if _opening.has(p):
				_opening[p] = true          # its first mesh is being made without this stroke: once more after it


static func _plots_round(c: Vector3i) -> Array[Vector2i]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector2i] = _plots_round_q51(c)
	ValleyLife.QE("valley_earth._plots_round", _qt)
	return _qr


static func _plots_round_q51(c: Vector3i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for dz: int in [-RIM, RIM]:
		for dx: int in [-RIM, RIM]:
			var p := EarthLedger.plot_of(c.x + dx, c.z + dz)
			if not out.has(p):
				out.append(p)
	return out


## Every plot that must be open for the ground as it is now.
func _needed() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _needed_q51()
	ValleyLife.QE("valley_earth._needed", _qt)
	return _qr


func _needed_q51() -> Dictionary:
	var out := {}
	for p: Vector2i in ledger.plots:
		for k: int in ledger.plots[p]:
			for q: Vector2i in _plots_round(EarthLedger.cell_of_key(p, k)):
				out[q] = true
	return out


## Opens the plots round a place a tool is held at, before the first stroke: nothing changes to the eye.
func warm(c: Vector3i) -> void:
	var _qt := ValleyLife.QB()
	warm_q51(c)
	ValleyLife.QE("valley_earth.warm", _qt)


func warm_q51(c: Vector3i) -> void:
	for p: Vector2i in _plots_round(c):
		_idle.erase(p)
		if not _open.has(p):
			_want[p] = true


# ------------------------------------------------------------------ the work behind it

func _process(_dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q51(_dt)
	ValleyLife.QE("valley_earth._process", _qt)


func _process_q51(_dt: float) -> void:
	if world == null or not is_instance_valid(world):
		return
	_tell_walkers(LIPS_US)
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		_wait()
		_swap()
	if _run_steps(STEP_BUDGET_US):
		return                              # the rest of it next frame; nothing new is begun before
	_look_for_new_ground()
	_start()


## Runs until nothing is left to do (loading, tests).
func settle() -> void:
	var _qt := ValleyLife.QB()
	settle_q51()
	ValleyLife.QE("valley_earth.settle", _qt)


func settle_q51() -> void:
	var guard := 0
	while guard < 4096:
		guard += 1
		if _task >= 0:
			_wait()
			_swap()
		_run_steps(1 << 40)
		if not _start():
			return


func busy() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = busy_q51()
	ValleyLife.QE("valley_earth.busy", _qt)
	return _qr


func busy_q51() -> bool:
	return _task >= 0 or not _steps.is_empty() or not _dirty.is_empty() or _want.keys().any(_can_open)


## Puts a finished job in place, step after step, for `us` microseconds at most (one step at least). True while some are left.
func _run_steps(us: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _run_steps_q51(us)
	ValleyLife.QE("valley_earth._run_steps", _qt)
	return _qr


func _run_steps_q51(us: int) -> bool:
	if _steps.is_empty():
		return false
	var t0 := Time.get_ticks_usec()
	while not _steps.is_empty():
		var one := Time.get_ticks_usec()
		var what: Array = _steps.pop_front()
		match what[0]:
			"plot":
				_put_plot(what[1], what[2])
			"floor":
				_put_floor(what[1], what[2])
			"sink":
				_put_sunk(what[1])
			"cut":
				_show_cut(what[1])
			"done":
				_done(what[1])
			"plants":
				_clear_plants()
		_note(String(what[0]), Time.get_ticks_usec() - one)
		if Time.get_ticks_usec() - t0 > us:
			break
	stats["swap_us_max"] = maxi(int(stats["swap_us_max"]), Time.get_ticks_usec() - t0)
	return not _steps.is_empty()


## The longest each kind of step has held the main thread (us).
func _note(kind: String, us: int) -> void:
	var _qt := ValleyLife.QB()
	_note_q51(kind, us)
	ValleyLife.QE("valley_earth._note", _qt)


func _note_q51(kind: String, us: int) -> void:
	var by: Dictionary = stats["by"]
	by[kind] = maxi(int(by.get(kind, 0)), us)


func _wait() -> void:
	var _qt := ValleyLife.QB()
	_wait_q51()
	ValleyLife.QE("valley_earth._wait", _qt)


func _wait_q51() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## A plot can be opened where its ground is built and its floor is live.
func _can_open(p: Vector2i) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _can_open_q51(p)
	ValleyLife.QE("valley_earth._can_open", _qt)
	return _qr


func _can_open_q51(p: Vector2i) -> bool:
	var x := (float(p.x) + 0.5) * EarthLedger.PLOT_M
	var z := (float(p.y) + 0.5) * EarthLedger.PLOT_M
	if VLB.WORLD_BOUNDS.has_point(Vector2(x, z)):
		return true
	if world.region == null or world.region.page_field(x, z) == null:
		return false
	var b: Object = world.region.block_at(x, z)
	# With something to see, not before the block's own meshes hang in the tree: they are what is cut.
	return b != null and bool(b.get("ground_live")) and (not visuals or int(b.get("state")) == RegionPager.LIVE)


static func _block_of(p: Vector2i) -> Vector2i:
	var _qt := ValleyLife.QB()
	var _qr: Vector2i = _block_of_q51(p)
	ValleyLife.QE("valley_earth._block_of", _qt)
	return _qr


static func _block_of_q51(p: Vector2i) -> Vector2i:
	return Vector2i(p.x >> 4, p.y >> 4)     # 128 m


static func _tile_of(p: Vector2i) -> Vector2i:
	var _qt := ValleyLife.QB()
	var _qr: Vector2i = _tile_of_q51(p)
	ValleyLife.QE("valley_earth._tile_of", _qt)
	return _qr


static func _tile_of_q51(p: Vector2i) -> Vector2i:
	return Vector2i(p.x >> 3, p.y >> 3)     # 64 m


## A block of the country that came back since its plots were opened stands whole again: open them anew.
func _look_for_new_ground() -> void:
	var _qt := ValleyLife.QB()
	_look_for_new_ground_q51()
	ValleyLife.QE("valley_earth._look_for_new_ground", _qt)


func _look_for_new_ground_q51() -> void:
	if _shown.size() < lodes.size() and Engine.get_process_frames() % 20 == 0:
		_want_outcrops()
	if world.region == null or Engine.get_process_frames() % 20 != 0:
		return
	for p: Vector2i in _open.keys():
		var x := (float(p.x) + 0.5) * EarthLedger.PLOT_M
		var z := (float(p.y) + 0.5) * EarthLedger.PLOT_M
		if VLB.WORLD_BOUNDS.has_point(Vector2(x, z)):
			continue
		var b: Object = world.region.block_at(x, z)
		var body := _ground_body(x, z) if b != null and bool(b.get("ground_live")) else null
		var was: int = _cut_roots.get(_block_of(p), 0)
		if body == null or body.get_instance_id() != was:
			_open.erase(p)
			_want[p] = true
			_drop(p)
			if not _open.keys().any(func(q: Vector2i) -> bool: return _tile_of(q) == _tile_of(p)):
				_tiles.erase(_tile_of(p))


func _drop(p: Vector2i) -> void:
	var _qt := ValleyLife.QB()
	_drop_q51(p)
	ValleyLife.QE("valley_earth._drop", _qt)


func _drop_q51(p: Vector2i) -> void:
	var n: Dictionary = _nodes.get(p, {})
	if n.has("body") and is_instance_valid(n["body"]):
		(n["body"] as Node).queue_free()
	_nodes.erase(p)
	ledger.live.erase(p)
	_own.erase(p)
	_dirty.erase(p)


func _start() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _start_q51()
	ValleyLife.QE("valley_earth._start", _qt)
	return _qr


func _start_q51() -> bool:
	if _task >= 0:
		return true
	if _want.is_empty() and _dirty.is_empty():
		return false
	var t0 := Time.get_ticks_usec()
	var on := _start_job()
	stats["start_us_max"] = maxi(int(stats["start_us_max"]), Time.get_ticks_usec() - t0)
	return on


func _start_job() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _start_job_q51()
	ValleyLife.QE("valley_earth._start_job", _qt)
	return _qr


func _start_job_q51() -> bool:
	var opens: Array[Vector2i] = []
	var tile := Vector2i(1 << 20, 0)
	for p: Vector2i in _want:
		if not _can_open(p):
			continue
		if opens.is_empty():
			tile = _tile_of(p)
		if _tile_of(p) == tile:
			opens.append(p)
	var plots: Array[Vector2i] = []
	if not opens.is_empty():
		plots = opens.duplicate()
	else:
		for p: Vector2i in _dirty:
			plots.append(p)
			if plots.size() >= 4:
				break
	if plots.is_empty():
		return false
	var snaps: Array[EarthSnap] = []
	var owns: Array = []
	_opening = {}
	if not opens.is_empty():
		for p: Vector2i in opens:
			_opening[p] = false
	var t0 := Time.get_ticks_usec()
	for p: Vector2i in plots:
		snaps.append(ledger.plot_copy(p, false))
		owns.append(_own.get(p))
	_note("copy", Time.get_ticks_usec() - t0)
	var job := {"plots": plots, "snaps": snaps, "owns": owns, "opens": not opens.is_empty(), "tile": tile, "visuals": visuals, "out": []}
	if not opens.is_empty():
		var holes := {}
		for p: Vector2i in _open:
			if _tile_of(p) == tile:
				holes[p] = true
		for p: Vector2i in opens:
			holes[p] = true
		job["holes"] = holes
		job["arrays"] = _tiles.get(tile, [])
		var fx := (float(tile.x) + 0.5) * 64.0
		var fz := (float(tile.y) + 0.5) * 64.0
		var f := world.terrain_field_at(fx, fz)
		job["field"] = f
		t0 = Time.get_ticks_usec()
		job["sinks"] = _pieces(opens)
		_note("pieces", Time.get_ticks_usec() - t0)
		job["t"] = (floori((fz - f.z0) / 64.0)) * F.TILES + floori((fx - f.x0) / 64.0)
		if visuals:
			var tn := _terrain_nodes(tile, f, int(job["t"]))
			job["others"] = tn["others"]
			job["nodes"] = tn
	if visuals:
		job["mat"] = _material(tile if not opens.is_empty() else _tile_of(plots[0]))
	var had: Array = []
	for p: Vector2i in plots:
		_dirty.erase(p)
		had.append((_nodes[p] as Dictionary)["parts"] if _nodes.has(p) else [])
	job["had"] = had
	_job = job
	t0 = Time.get_ticks_usec()
	var hurry := opens.is_empty()            # a stroke, or ground about to be struck; an outcrop far off can wait its turn
	for p: Vector2i in opens:
		hurry = hurry or not _idle.has(p)
		_idle.erase(p)
	_task = WorkerThreadPool.add_task(_work.bind(job), hurry, "earth")
	_note("task", Time.get_ticks_usec() - t0)
	stats["jobs"] = int(stats["jobs"]) + 1
	return true


## Worker: everything in `job` is this task's own.
static func _work(job: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_work_q51(job)
	ValleyLife.QE("valley_earth._work", _qt)


static func _work_q51(job: Dictionary) -> void:
	var t0: int = Time.get_ticks_usec()
	var plots: Array[Vector2i] = job["plots"]
	var snaps: Array[EarthSnap] = job["snaps"]
	var owns: Array = job["owns"]
	for s: EarthSnap in snaps:
		s.fill()
	var show: bool = job["visuals"]
	var mat: Material = job.get("mat")
	if bool(job["opens"]):
		var f: VoxelTerrainField = job["field"]
		var arrays: Array = job["arrays"]
		for sk: Array in job["sinks"]:
			var data: PackedFloat32Array = sk[1]
			var from: Vector2i = sk[2]
			var hw: int = sk[3]
			var hd: int = sk[4]
			sk[1] = EarthMesher.sink(data.duplicate(), from, hw, hd, sk[5], 2.0)
		if arrays.is_empty():
			arrays = M.build_tile(f, int(job["t"]))
			job["arrays"] = arrays
		var c: Dictionary = EarthMesher.cut(arrays, job["holes"])
		job["cut"] = c["plots"]
		var cp: Dictionary = c["plots"]
		for i in plots.size():
			owns[i] = cp[plots[i]]
		if show:
			var rest: EarthMesher.Quads = c["rest"]
			job["tile_mesh"] = _mesh(rest.arrays(), mat)
			var others: PackedInt32Array = job["others"]
			if not others.is_empty():
				var bt := Kit.Batch.new()
				for t: int in others:
					bt.add_arrays(M.build_tile(f, t), Transform3D.IDENTITY)
				job["others_mesh"] = bt.commit(mat, mat)
	var out: Array = []
	for i in plots.size():
		var r: Dictionary = EarthMesher.patch(snaps[i], owns[i], true)
		var parts: Array = EarthMesher.parts(r["tris"], snaps[i].plot, SHARE)
		var had: Array = (job["had"] as Array)[i]
		var new: Array = []                 # [which part, its triangles]: only those that differ from what stands
		for k: int in parts.size():
			var now: PackedVector3Array = parts[k]
			if had.is_empty() or now != (had[k] as PackedVector3Array):
				new.append([k, now])
		out.append([new, _mesh(r["arrays"], mat) if show else null, parts])
	job["out"] = out
	job["ms"] = float(Time.get_ticks_usec() - t0) / 1000.0


static func _mesh(a: Array, mat: Material) -> ArrayMesh:
	var _qt := ValleyLife.QB()
	var _qr: ArrayMesh = _mesh_q51(a, mat)
	ValleyLife.QE("valley_earth._mesh", _qt)
	return _qr


static func _mesh_q51(a: Array, mat: Material) -> ArrayMesh:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var m := ArrayMesh.new()
	if not v.is_empty():
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		m.surface_set_material(0, mat)
	return m


## Main thread: a finished job becomes steps. A plot's own floor stands before the height map under it sinks, and where a
## plot is only meshed anew its shape is changed in one step, so there is never a frame without a floor.
func _swap() -> void:
	var _qt := ValleyLife.QB()
	_swap_q51()
	ValleyLife.QE("valley_earth._swap", _qt)


func _swap_q51() -> void:
	if _job.is_empty() or not is_instance_valid(world):
		return
	var job := _job
	_job = {}
	stats["job_ms_max"] = maxf(float(stats["job_ms_max"]), float(job.get("ms", 0.0)))
	var plots: Array[Vector2i] = job["plots"]
	for s: EarthSnap in job["snaps"]:
		ledger.keep_base(s)
	for i in plots.size():
		var row: Array = job["out"][i]
		_steps.append(["plot", plots[i], row])
		for part: Array in row[0]:
			_steps.append(["floor", plots[i], part])
	if bool(job["opens"]):
		for sk: Array in job["sinks"]:
			_steps.append(["sink", sk])
		if visuals:
			_steps.append(["cut", job])
		_steps.append(["done", job])
	_steps.append(["plants"])


func _put_plot(p: Vector2i, row: Array) -> void:
	var _qt := ValleyLife.QB()
	_put_plot_q51(p, row)
	ValleyLife.QE("valley_earth._put_plot", _qt)


func _put_plot_q51(p: Vector2i, row: Array) -> void:
	var n: Dictionary = _nodes.get(p, {})
	if n.is_empty():
		var body := StaticBody3D.new()
		body.name = "EarthPlot_%d_%d" % [p.x, p.y]
		body.set_meta(&"earth", true)
		body.collision_layer = 1
		body.collision_mask = 0
		n = {"body": body, "shapes": {}}
		if row[1] != null:
			var mi := MeshInstance3D.new()
			mi.name = "Mesh"
			mi.mesh = row[1]
			body.add_child(mi)
			n["mi"] = mi
		_root.add_child(body)
		_nodes[p] = n
	elif row[1] != null:
		(n["mi"] as MeshInstance3D).mesh = row[1]
	n["parts"] = row[2]


## One part of a plot's floor and walls (two metres square). Making a shape is the main thread's (the physics server builds
## its tree there), and it costs by the triangle: a stroke changes one part or two, never the plot.
func _put_floor(p: Vector2i, part: Array) -> void:
	var _qt := ValleyLife.QB()
	_put_floor_q51(p, part)
	ValleyLife.QE("valley_earth._put_floor", _qt)


func _put_floor_q51(p: Vector2i, part: Array) -> void:
	var n: Dictionary = _nodes[p]
	var shapes: Dictionary = n["shapes"]
	var cs: CollisionShape3D = shapes.get(part[0])
	var tris: PackedVector3Array = part[1]
	if tris.is_empty():
		if cs != null:
			cs.queue_free()
			shapes.erase(part[0])
		return
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(tris)
	if cs == null:
		cs = CollisionShape3D.new()
		cs.shape = sh
		(n["body"] as Node).add_child(cs)
		shapes[part[0]] = cs
	else:
		cs.shape = sh


## The plots of a finished opening are live: strokes in them mesh them anew.
func _done(job: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_done_q51(job)
	ValleyLife.QE("valley_earth._done", _qt)


func _done_q51(job: Dictionary) -> void:
	var plots: Array[Vector2i] = job["plots"]
	_tiles[job["tile"]] = job["arrays"]
	for p: Vector2i in plots:
		_own[p] = (job["cut"] as Dictionary)[p]
		_open[p] = true
		_want.erase(p)
		if bool(_opening.get(p, false)):
			_dirty[p] = true
	_opening = {}
	stats["opened"] = _open.size()


## No blade of grass over a hole or on bare stone: the carpets hear of the columns that are new since they were last told.
func _clear_plants() -> void:
	var _qt := ValleyLife.QB()
	_clear_plants_q51()
	ValleyLife.QE("valley_earth._clear_plants", _qt)


func _clear_plants_q51() -> void:
	if not visuals or (_fresh.is_empty() and _told_bare.size() >= ledger.outcrop.size()):
		return
	if _told_bare.is_empty():
		for c: Vector2i in ledger.outcrop:
			_fresh[c] = true
		for c: Vector2i in ledger.tops:
			_fresh[c] = true
	_told_bare.merge(_fresh)
	if is_instance_valid(world.ground_carpet):
		world.ground_carpet.clear_ground(_told_bare, _fresh)
	if world.overworld != null and is_instance_valid(world.overworld.field_nodes):
		world.overworld.field_nodes.clear_ground(_told_bare)
	_fresh = {}


func _ground_body(x: float, z: float) -> StaticBody3D:
	var _qt := ValleyLife.QB()
	var _qr: StaticBody3D = _ground_body_q51(x, z)
	ValleyLife.QE("valley_earth._ground_body", _qt)
	return _qr


func _ground_body_q51(x: float, z: float) -> StaticBody3D:
	if VLB.WORLD_BOUNDS.has_point(Vector2(x, z)):
		return world._col_root.get_node_or_null("ValleyTerrainCollision") as StaticBody3D if is_instance_valid(world._col_root) else null
	var b: Object = world.region.block_at(x, z) if world.region != null else null
	for g: StaticBody3D in (b.get("bodies") if b != null else []):
		if is_instance_valid(g) and String(g.name).begins_with("Ground_"):
			return g
	return null


## The pieces of the height map the plots lie on, for the worker to sink: [shape node, its first heights, its first node in
## the world, width, depth, the open plots in it]. A piece keeps its first heights, so it is always sunk afresh.
func _pieces(plots: Array[Vector2i]) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _pieces_q51(plots)
	ValleyLife.QE("valley_earth._pieces", _qt)
	return _qr


func _pieces_q51(plots: Array[Vector2i]) -> Array:
	var done := {}
	var out: Array = []
	for p: Vector2i in plots:
		var r := Rect2(Vector2(p) * EarthLedger.PLOT_M, Vector2.ONE * EarthLedger.PLOT_M)
		var body := _ground_body(r.get_center().x, r.get_center().y)
		if body == null:
			continue
		_cut_roots[_block_of(p)] = body.get_instance_id()
		for row: Array in _map_of(body):
			var hr: Rect2 = row[1]
			if not hr.grow(0.01).intersects(r) or done.has(row[0]):
				continue
			var cs := row[0] as CollisionShape3D
			var hm := cs.shape as HeightMapShape3D
			done[cs] = true
			if not cs.has_meta(&"earth_base"):
				cs.set_meta(&"earth_base", hm.map_data)
			var holes := {}
			var near := hr.grow(8.0)
			for q: Vector2i in _open:
				if near.has_point((Vector2(q) + Vector2(0.5, 0.5)) * EarthLedger.PLOT_M):
					holes[q] = true
			for q: Vector2i in plots:
				holes[q] = true
			out.append([cs, cs.get_meta(&"earth_base"), Vector2i(roundi(hr.position.x * 2.0), roundi(hr.position.y * 2.0)), hm.map_width, hm.map_depth, holes])
	return out


## The pieces of a ground body and where each lies: [[shape node, rect], ...], read once a body (Belorgard's has 128).
func _map_of(body: StaticBody3D) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _map_of_q51(body)
	ValleyLife.QE("valley_earth._map_of", _qt)
	return _qr


func _map_of_q51(body: StaticBody3D) -> Array:
	if body.has_meta(&"earth_map"):
		return body.get_meta(&"earth_map")
	var out: Array = []
	for ch: Node in body.get_children():
		var cs := ch as CollisionShape3D
		var hm := cs.shape as HeightMapShape3D if cs != null else null
		if hm == null:
			continue
		var half := Vector2(float(hm.map_width - 1), float(hm.map_depth - 1)) * 0.25
		var at := body.transform * cs.position
		out.append([cs, Rect2(Vector2(at.x, at.z) - half, half * 2.0)])
	body.set_meta(&"earth_map", out)
	return out


func _put_sunk(sk: Array) -> void:
	var _qt := ValleyLife.QB()
	_put_sunk_q51(sk)
	ValleyLife.QE("valley_earth._put_sunk", _qt)


func _put_sunk_q51(sk: Array) -> void:
	if is_instance_valid(sk[0]) and (sk[0] as CollisionShape3D).shape is HeightMapShape3D:      # else its block went away meanwhile
		((sk[0] as CollisionShape3D).shape as HeightMapShape3D).map_data = sk[1]


# ------------------------------------------------------------------ the terrain's own meshes

func _material(tile: Vector2i) -> Material:
	var _qt := ValleyLife.QB()
	var _qr: Material = _material_q51(tile)
	ValleyLife.QE("valley_earth._material", _qt)
	return _qr


func _material_q51(tile: Vector2i) -> Material:
	var c := (Vector2(tile) + Vector2(0.5, 0.5)) * 64.0
	if not VLB.WORLD_BOUNDS.has_point(c) and world.region != null and is_instance_valid(world.region._page_mat):
		return world.region._page_mat
	return world.overworld.terrain_material()


## Which nodes draw a tile: {"root", "tile": MeshInstance3D or null, "block": MeshInstance3D or null, "others": the
## block's other tiles that its one mesh draws, "key"}. A tile with relief is a mesh of its own in Belorgard; the rest
## are four to a block.
func _terrain_nodes(tile: Vector2i, f: VoxelTerrainField, t: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _terrain_nodes_q51(tile, f, t)
	ValleyLife.QE("valley_earth._terrain_nodes", _qt)
	return _qr


func _terrain_nodes_q51(tile: Vector2i, f: VoxelTerrainField, t: int) -> Dictionary:
	var ti := t % F.TILES
	var tj := t / F.TILES
	var out := {"root": null, "tile": null, "block": null, "others": PackedInt32Array(), "name": "Tile_%d_%d" % [ti, tj]}
	var home := VLB.WORLD_BOUNDS.has_point((Vector2(tile) + Vector2(0.5, 0.5)) * 64.0)
	var root: Node3D = null
	var bname := "Ground"  # l10n: ok (a node's name)
	if home:
		root = world.overworld._terrain_root
		bname = "Block_%d_%d" % [ti / 2, tj / 2]
	elif world.region != null:
		var b: Object = world.region.block_at((float(tile.x) + 0.5) * 64.0, (float(tile.y) + 0.5) * 64.0)
		root = b.get("root") if b != null else null
	if root == null:
		return out
	out["root"] = root
	if not home:
		out["name"] = "Tile_%d" % t             # RegionPager's names
	out["tile"] = root.get_node_or_null(String(out["name"]))
	if out["tile"] == null:
		out["block"] = root.get_node_or_null(bname)
		var others := PackedInt32Array()
		for k in 4:
			var o := (tj / 2 * 2 + (k >> 1)) * F.TILES + ti / 2 * 2 + (k & 1)
			if o != t and root.get_node_or_null("Tile_%d_%d" % [o % F.TILES, o / F.TILES] if home else "Tile_%d" % o) == null:
				others.append(o)
		out["others"] = others
	return out


func _show_cut(job: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_show_cut_q51(job)
	ValleyLife.QE("valley_earth._show_cut", _qt)


func _show_cut_q51(job: Dictionary) -> void:
	var tn: Dictionary = job["nodes"]
	if not is_instance_valid(tn["root"]):      # the block went away while the job ran (it is opened anew when it is back)
		return
	var root := tn["root"] as Node3D
	var mi := tn["tile"] as MeshInstance3D if is_instance_valid(tn["tile"]) else null
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = tn["name"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		var block := tn["block"] as MeshInstance3D if is_instance_valid(tn["block"]) else null
		if block != null:
			block.mesh = job.get("others_mesh")
			block.custom_aabb = AABB()
	mi.mesh = job["tile_mesh"]
