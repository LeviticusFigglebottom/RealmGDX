class_name ValleyWorks
extends Node3D
## Lane DG build (docs/cloud/dg/BUILD.md, CONTRACT.md "ValleyWorks"): what a player raises with his own hands in the
## walked valley, piece by piece. One node under LivingValley (`ValleyWorks.of(host)`), built from
## ValleyEconomyBinding.after_world_ready.
##   TOOL    a mallet and a saw, bought of the smith (ValleyCraftStations' forge card), a thing in the ItemLedger
##   CHOICE  the build_mode key opens a card: wall, windowed wall, stone wall, door, roof, hearth, bed, fence, field
##           wall, each with its goods; and the earth's simple block when the valley has a ValleyEarth that takes one
##   GHOST   the chosen piece where the player looks, on the bay grid of what he has built near it: green or red, a
##           cross over it and the word "Not here: ..." with the reason when it may not stand
##   HANDS   attack or interact sets it, stance_cycle turns it, swap_weapon takes the next piece, shove takes down the
##           piece looked at for part of its goods, build_mode or pause puts the tools away
##   STANDS  drawn by the towns' own builders on worker threads (WorksCraft), solid at once, footed on the terraces
##   USE     a door opens, a bed is slept in under a whole house (ValleySurfaces.rest_at_home), a hearth warms and cooks
##   HOUSES  `buildings(slot)`: closed walls round a floor, a door, a roof over it (WorksRules.buildings)
##   SAVES   ValleyWorksSave (TRVL valley_works)
## Refused on roads, in water, over graves, in yards and on plots, where people sit, work or walk their rounds, over a
## person, over anything that stands. Per player slot, no singletons, no draws; numbers and words: data/progression/
## works.json.

## A piece stands, a piece is gone. `rec` as `works()` gives it.
signal work_built(slot: int, rec: Dictionary)
signal work_removed(slot: int, rec: Dictionary)

const NODE_NAME := "ValleyWorks"
const DATA_PATH := "progression/works.json"
const Q := WorksRules.Q_M
const TICK_S := 0.1
const REFRESH_S := 0.35
const DOOR_REACH_M := 1.7
const USE_REACH_M := 1.9
const DOOR_LANE_M := 0.85                # so far before and behind the leaf the way through a door bay is kept
const DOOR_AFTER_MS := 1800
const MUTED: Array[StringName] = [&"attack", &"heavy_attack", &"stance_cycle", &"shove", &"swap_weapon"]
const STOW := &"works"
const GOODS: Array[String] = ["timber", "stone"]

static var _cfg: Dictionary = {}
## Tests only: the rule of this name does not hold (&"" none): the planted faults of test_dg_works_e2e.
static var planted: StringName = &""

const LOT_M := 16.0                    # the squares the towns' houses are looked up by
const LOT_RIM_M := 0.5

var _lots := {}                        # Vector2i -> Array[Rect2]: the country's town houses, by square
var _lots_of := 0                      # the design they are of
var host: Node = null
var world: ValleyWorld = null
var visuals := true
## slot -> {next_id: int, pieces: Array[Dictionary]} (WorksRules records)
var state: Dictionary = {}
## The mode: {} when the tools are away, else {piece (id of data pieces), rot, slot}
var mode: Dictionary = {}
## What the player sees: {rec, ok, why, at: Vector3 (looked at), take: rec or {}}
var ghost: Dictionary = {}
var last_toast := ""
var last_prompt := ""
var last_why := ""
var evals := 0
var redraws := 0
var _rot := 0
var _last_piece := "wall"
var _prompt_owned := false
var _accum := 0.0
var _since_eval := 99.0
var _seen_load := -1
var _landscape_id := 0
var _card: InteractionCardPresenter = null
var _card_kind := ""
var _bodies: Dictionary = {}             # "slot:id" -> node (body, door or roof body)
var _roof_sig: Dictionary = {}           # slot -> signature of its roofs' solids
var _views: Dictionary = {}              # "slot|signature" -> {node, task, out}
var _wanted: Dictionary = {}             # slot -> Array of the view keys that should stand
var _leaves: Dictionary = {}             # flipped -> ArrayMesh
var _leaf_task := -1
var _leaf_out: Dictionary = {}
var _ghost_mesh: Dictionary = {}         # "piece|rot" -> {task, out}
var _ghost_node: Node3D = null
var _ghost_mat_ok: StandardMaterial3D = null
var _ghost_mat_no: StandardMaterial3D = null
var _keep_near: Array[Vector3] = []
var _keep_at := Vector2(INF, INF)
var _guarded := 0
var fire := ValleyWorksFire.new(self)
var changes := 0                         # counts up whenever a piece comes or goes
var _burning_looks: Dictionary = {}      # matter site id -> {piece id: true}: the matter draws these, not we
var _door_keys: Dictionary = {}          # HandBars keys of the door bays that stand
var _opened: Dictionary = {}             # door (HandBars key) -> true: opened by somebody who walked through, shut after them
var _fires: Dictionary = {}              # "slot:id" -> Vector3 put into world.fire_sources


static func of(p_host: Node) -> ValleyWorks:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWorks = of_q54(p_host)
	ValleyLife.QE("valley_works.of", _qt)
	return _qr


static func of_q54(p_host: Node) -> ValleyWorks:
	var n := p_host.get_node_or_null(NODE_NAME)
	if n is ValleyWorks:
		return n as ValleyWorks
	var nb := ValleyWorks.new()
	nb.name = NODE_NAME
	nb.host = p_host
	p_host.add_child(nb)
	return nb


static func cfg() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cfg_q54()
	ValleyLife.QE("valley_works.cfg", _qt)
	return _qr


static func cfg_q54() -> Dictionary:
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"pieces": [], "words": {}}
	return _cfg


static func num(key: String, fallback: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = num_q54(key, fallback)
	ValleyLife.QE("valley_works.num", _qt)
	return _qr


static func num_q54(key: String, fallback: float) -> float:
	return float(cfg().get(key, fallback))


## A player-facing line from the data's words, `{name}` filled from `args`.
static func word(key: String, args: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q54(key, args)
	ValleyLife.QE("valley_works.word", _qt)
	return _qr


static func word_q54(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((cfg().get("words", {}) as Dictionary).get(key, key)), args)


## One of the lines of `key` (a list of the data's words): what somebody walled in with no door says.
static func shut_line(key: String, pick: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = shut_line_q54(key, pick)
	ValleyLife.QE("valley_works.shut_line", _qt)
	return _qr


static func shut_line_q54(key: String, pick: int) -> String:
	var l: Array = (cfg().get("words", {}) as Dictionary).get(key, [""])
	return String(l[posmod(pick, l.size())])


static func piece_def(piece: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = piece_def_q54(piece)
	ValleyLife.QE("valley_works.piece_def", _qt)
	return _qr


static func piece_def_q54(piece: String) -> Dictionary:
	for p: Dictionary in (cfg().get("pieces", []) as Array):
		if String(p["id"]) == piece:
			return p
	return {}


## The data's row a standing piece was set from.
static func piece_of(rec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = piece_of_q54(rec)
	ValleyLife.QE("valley_works.piece_of", _qt)
	return _qr


static func piece_of_q54(rec: Dictionary) -> Dictionary:
	for p: Dictionary in (cfg().get("pieces", []) as Array):
		if String(p["kind"]) == String(rec["kind"]) and String(p["form"]) == String(rec["form"]) and String(p["mat"]) == String(rec["mat"]):
			return p
	return {}


static func cost_words(cost: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = cost_words_q54(cost)
	ValleyLife.QE("valley_works.cost_words", _qt)
	return _qr


static func cost_words_q54(cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for g: String in GOODS:
		if int(cost.get(g, 0)) > 0:
			parts.append(word("cost_" + g, {"n": int(cost[g])}))
	return ", ".join(parts)


static func the(kind: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = the_q54(kind)
	ValleyLife.QE("valley_works.the", _qt)
	return _qr


static func the_q54(kind: String) -> String:
	return word("the_" + kind)


func _slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _slot_q54()
	ValleyLife.QE("valley_works._slot", _qt)
	return _qr


func _slot_q54() -> int:
	return int(host.get("local_slot")) if host != null else 0


func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q54()
	ValleyLife.QE("valley_works._session", _qt)
	return _qr


func _session_q54() -> ValleySession:
	var s: Variant = host.get("session") if host != null else null
	return s as ValleySession if s is ValleySession else null


func _actor(slot: int) -> RigActor:
	var _qt := ValleyLife.QB()
	var _qr: RigActor = _actor_q54(slot)
	ValleyLife.QE("valley_works._actor", _qt)
	return _qr


func _actor_q54(slot: int) -> RigActor:
	if host == null or slot != _slot():
		return null
	var a: Variant = host.get("player_actor")
	return a as RigActor if (a is RigActor and is_instance_valid(a)) else null


func _ctrl() -> PlayerController:
	var _qt := ValleyLife.QB()
	var _qr: PlayerController = _ctrl_q54()
	ValleyLife.QE("valley_works._ctrl", _qt)
	return _qr


func _ctrl_q54() -> PlayerController:
	var c: Variant = host.get("player_ctrl") if host != null else null
	return c as PlayerController if (c is PlayerController and is_instance_valid(c)) else null


# ------------------------------------------------------------------ the contract: what stands

## Every piece of `slot` in this valley, as others read it: {id, kind, form, mat, x, y, z (metres), yaw, slot, tick}.
func works(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = works_q54(slot)
	ValleyLife.QE("valley_works.works", _qt)
	return _qr


func works_q54(slot: int) -> Array:
	var out: Array = []
	for r: Dictionary in here(slot):
		out.append(public_of(slot, r))
	return out


static func public_of(slot: int, r: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = public_of_q54(slot, r)
	ValleyLife.QE("valley_works.public_of", _qt)
	return _qr


static func public_of_q54(slot: int, r: Dictionary) -> Dictionary:
	return {"id": int(r["id"]), "kind": StringName(String(r["kind"])), "form": String(r["form"]), "mat": StringName(String(r["mat"])),
		"x": float(int(r["x"])) * Q, "y": float(int(r["y"])) * Q, "z": float(int(r["z"])) * Q, "yaw": float(int(r["rot"])) * PI * 0.5,
		"slot": slot, "tick": int(r["tick"])}


## The whole houses of `slot`, judged by what stands: {id, centre, half, pieces, roofed, door, hearth, ...}.
func buildings(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = buildings_q54(slot)
	ValleyLife.QE("valley_works.buildings", _qt)
	return _qr


func buildings_q54(slot: int) -> Array:
	return WorksRules.buildings(here(slot))


## Where one stands before a house's outer door and just inside it: {door_out: Vector2, door_in: Vector2}, {} for none.
func door_spots(slot: int, house: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = door_spots_q54(slot, house)
	ValleyLife.QE("valley_works.door_spots", _qt)
	return _qr


func door_spots_q54(slot: int, house: Dictionary) -> Dictionary:
	var ids: Array = house.get("pieces", [])
	var cells: Array = house.get("cells", [])
	for id_v: Variant in ids:
		var r := piece(slot, int(id_v))
		if r.is_empty() or String(r["kind"]) != "door":
			continue
		var sides := WorksRules.cells_of(WorksRules.edge_key(r))
		if cells.has(sides[0]) and cells.has(sides[1]):
			continue                             # a door between two rooms
		var h := WorksCraft.hinge_of(r)
		var hp: Vector3 = h["hinge"]
		var al: Vector3i = h["along"]
		var at := Vector2(hp.x, hp.z) + Vector2(al.x, al.z) * WorksCraft.DOOR_W * WorksCraft.S * 0.5
		var over := Vector2(1, 0) if al.x == 0 else Vector2(0, 1)      # toward the second of the two squares
		if cells.has(sides[1]):
			over = -over
		return {"door_out": at + over * 1.3, "door_in": at - over * 1.0}
	return {}


## The records of `slot` that stand in the valley now built (region off: each hamlet has a valley of its own).
func here(slot: int) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = here_q54(slot)
	ValleyLife.QE("valley_works.here", _qt)
	return _qr


func here_q54(slot: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for r: Dictionary in _all(slot):
		if world == null or int(r["place"]) == 0 or int(r["place"]) == world.settlement_id:
			out.append(r)
	return out


func _all(slot: int) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = _all_q54(slot)
	ValleyLife.QE("valley_works._all", _qt)
	return _qr


func _all_q54(slot: int) -> Array[Dictionary]:
	return _st(slot)["pieces"]


func _st(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _st_q54(slot)
	ValleyLife.QE("valley_works._st", _qt)
	return _qr


func _st_q54(slot: int) -> Dictionary:
	if not state.has(slot):
		var none: Array[Dictionary] = []
		state[slot] = {"next_id": 1, "pieces": none}
	return state[slot]


func piece(slot: int, id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = piece_q54(slot, id)
	ValleyLife.QE("valley_works.piece", _qt)
	return _qr


func piece_q54(slot: int, id: int) -> Dictionary:
	for r: Dictionary in _all(slot):
		if int(r["id"]) == id:
			return r
	return {}


# ------------------------------------------------------------------ the world comes and goes

## Called after the world, the player and the roadside systems stand (boot, Continue, quick load, travel): wires the
## save, puts back what the last load read and stands it.
func build(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	var _qt := ValleyLife.QB()
	build_q54(p_world, p_visuals)
	ValleyLife.QE("valley_works.build", _qt)


func build_q54(p_world: ValleyWorld, p_visuals: bool = DisplayServer.get_name() != "headless") -> void:
	if p_world == null or p_world.landscape == null:
		return
	var ad := ValleyWorksSave.adapter_of(_session()) if _session() != null else null
	if ad != null:
		ad.capture_slot = Callable(self, &"capture_slot")
	var moved := p_world != world or p_world.landscape.get_instance_id() != _landscape_id
	if moved:
		put_away()
		_clear_nodes()
	world = p_world
	visuals = p_visuals
	_landscape_id = p_world.landscape.get_instance_id()
	_keep_at = Vector2(INF, INF)
	if ad != null and ad.load_seq != _seen_load:
		_seen_load = ad.load_seq
		put_away()
		state.clear()
		fire.forget_embers()
		_clear_nodes()
		for s_v: Variant in ad.restored.keys():
			apply_restored(int(s_v), ad.take_restored(int(s_v)))
	if not fire.caught.is_connected(_on_caught):
		fire.caught.connect(_on_caught)
		fire.went_out.connect(_on_went_out)
	HandBars.walk_fn = Callable(p_world, &"is_walkable")
	for s2: Variant in state.keys():
		_stand(int(s2))
	HandBars.warm()                        # behind the loading card
	_guard_earth()


func capture_slot(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = capture_slot_q54(slot)
	ValleyLife.QE("valley_works.capture_slot", _qt)
	return _qr


func capture_slot_q54(slot: int) -> Dictionary:
	if not state.has(slot) or _all(slot).is_empty() and int(_st(slot)["next_id"]) == 1:
		return {}
	return ValleyWorksSave.make_slot(_all(slot), int(_st(slot)["next_id"]), fire.alight(slot))


func apply_restored(slot: int, d: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	apply_restored_q54(slot, d)
	ValleyLife.QE("valley_works.apply_restored", _qt)


func apply_restored_q54(slot: int, d: Dictionary) -> void:
	if d.is_empty():
		state.erase(slot)
		return
	var list: Array[Dictionary] = []
	for p: Dictionary in (d["pieces"] as Array):
		list.append(WorksRules.canonical(p))
	state[slot] = {"next_id": int(d["next_id"]), "pieces": list}
	fire.relight(slot, d.get("alight", []) as Array)


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q54()
	ValleyLife.QE("valley_works._exit_tree", _qt)


func _exit_tree_q54() -> void:
	var ad := ValleyWorksSave.adapter_of(_session()) if _session() != null else null
	if ad != null:
		ad.capture_slot = Callable()
	put_away()
	_clear_nodes()
	if _leaf_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_leaf_task)
		_leaf_task = -1
	for g_v: Variant in _ghost_mesh.values():
		var t := int((g_v as Dictionary)["task"])
		if t >= 0:
			WorkerThreadPool.wait_for_task_completion(t)
			(g_v as Dictionary)["task"] = -1
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _clear_nodes() -> void:
	var _qt := ValleyLife.QB()
	_clear_nodes_q54()
	ValleyLife.QE("valley_works._clear_nodes", _qt)


func _clear_nodes_q54() -> void:
	for v_v: Variant in _views.values():
		var v: Dictionary = v_v
		if int(v["task"]) >= 0:
			WorkerThreadPool.wait_for_task_completion(int(v["task"]))
	for c in get_children():
		if c != _card and c != _ghost_node:
			remove_child(c)
			c.free()
	HandBars.clear(_bars())
	_opened.clear()
	_door_keys.clear()
	_views.clear()
	_wanted.clear()
	_bodies.clear()
	_roof_sig.clear()
	if world != null and is_instance_valid(world):
		for f_v: Variant in _fires.values():
			world.fire_sources.erase(f_v as Vector3)
	_fires.clear()


# ------------------------------------------------------------------ standing the pieces

func _culture() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _culture_q54()
	ValleyLife.QE("valley_works._culture", _qt)
	return _qr


func _culture_q54() -> String:
	return String(world.culture_id) if world != null else ""


func _biome() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _biome_q54()
	ValleyLife.QE("valley_works._biome", _qt)
	return _qr


func _biome_q54() -> String:
	return String(world.biome_id) if world != null else ""


## Brings the nodes in line with the records of `slot`: bodies at once, looks when a worker has drawn them.
func _stand(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_stand_q54(slot)
	ValleyLife.QE("valley_works._stand", _qt)


func _stand_q54(slot: int) -> void:
	if world == null:
		return
	var recs := here(slot)
	changes += 1
	var keep := {}
	for r: Dictionary in recs:
		var k := "%d:%d" % [slot, int(r["id"])]
		keep[k] = true
		if String(r["kind"]) == "roof" or _bodies.has(k):
			continue
		_bodies[k] = _make_body(slot, r)
		_bar(k, r)
		if String(r["kind"]) == "hearth":
			_fires[k] = WorksCraft.fire_of(r)
			world.fire_sources.append(_fires[k] as Vector3)
	for k2: String in _bodies.keys():
		if k2.begins_with("%d:" % slot) and not k2.begins_with("%d:roof" % slot) and not keep.has(k2):
			_free_node(_bodies[k2])
			_bodies.erase(k2)
			HandBars.gone(_bars() + k2)
			if _fires.has(k2):
				world.fire_sources.erase(_fires[k2] as Vector3)
				_fires.erase(k2)
	_stand_roofs(slot, recs)
	if visuals:
		_look(slot, recs)


## What this node calls its pieces in HandBars. Its own name is in it: the node of the valley that was left goes late, and
## must not take the walls of the one now walked with it.
func _bars() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _bars_q54()
	ValleyLife.QE("valley_works._bars", _qt)
	return _qr


func _bars_q54() -> String:
	return "works:%d:" % get_instance_id()


## The matter site `sid` (ValleyWorksFire) draws its house from now on, or no longer.
func hide_look(sid: String, hide: bool) -> void:
	var _qt := ValleyLife.QB()
	hide_look_q54(sid, hide)
	ValleyLife.QE("valley_works.hide_look", _qt)


func hide_look_q54(sid: String, hide: bool) -> void:
	if hide:
		var ids := {}
		var first := int(sid.get_slice(":", 2))
		for g: Array in WorksRules.clusters(here(int(sid.get_slice(":", 1)))):
			if g.any(func(r: Dictionary) -> bool: return int(r["id"]) == first):
				for r2: Dictionary in g:
					ids[int(r2["id"])] = true
		_burning_looks[sid] = ids
	else:
		_burning_looks.erase(sid)
	for k: String in _views:
		_sync_look(k)


func _sync_look(k: String) -> void:
	var _qt := ValleyLife.QB()
	_sync_look_q54(k)
	ValleyLife.QE("valley_works._sync_look", _qt)


func _sync_look_q54(k: String) -> void:
	var n: Variant = (_views[k] as Dictionary)["node"]
	if not (n is Node3D and is_instance_valid(n)):
		return
	var ours := true
	for sid: String in _burning_looks:
		if sid.get_slice(":", 1) == k.get_slice("|", 0):
			for id: String in k.get_slice("|", 1).split(",", false):
				ours = ours and not (_burning_looks[sid] as Dictionary).has(int(id))
	(n as Node3D).visible = ours


func _on_caught(slot: int, _house: int) -> void:
	var _qt := ValleyLife.QB()
	_on_caught_q54(slot, _house)
	ValleyLife.QE("valley_works._on_caught", _qt)


func _on_caught_q54(slot: int, _house: int) -> void:
	if slot == _slot():
		_toast(word("fire_caught"))


func _on_went_out(slot: int, lost: int) -> void:
	var _qt := ValleyLife.QB()
	_on_went_out_q54(slot, lost)
	ValleyLife.QE("valley_works._on_went_out", _qt)


func _on_went_out_q54(slot: int, lost: int) -> void:
	var line := word("fire_out_none") if lost == 0 else word("fire_out_one") if lost == 1 else word("fire_out", {"n": lost})
	if lost > 0 and buildings(slot).is_empty() and not here(slot).any(func(r: Dictionary) -> bool: return not ValleyWorksFire.is_stone(r)):
		line = word("fire_out_all")
	if slot == _slot():
		_toast(line)
	if lost > 0:
		_journal(slot, word("fire_journal", {"n": lost}))


## The fire has had this piece (ValleyWorksFire): it is gone from the records, and so from the save, with whatever roof
## leaned on it. Nothing of it is worth keeping. The records that went.
func burn_down(slot: int, id: int) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = burn_down_q54(slot, id)
	ValleyLife.QE("valley_works.burn_down", _qt)
	return _qr


func burn_down_q54(slot: int, id: int) -> Array[Dictionary]:
	var dead: Array[Dictionary] = []
	var r := piece(slot, id)
	if r.is_empty():
		return dead
	dead.append(r)
	_all(slot).erase(r)
	for roof: Dictionary in WorksRules.unheld_roofs(here(slot)):
		dead.append(roof)
		_all(slot).erase(roof)
	_stand(slot)
	for d: Dictionary in dead:
		work_removed.emit(slot, public_of(slot, d))
	return dead


## Tells whoever walks without physics (HandBars: residents, foes, bands, beasts) where the piece stands: what of it is
## between a step's height and a head's. Under a roof one walks.
func _bar(k: String, r: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_bar_q54(k, r)
	ValleyLife.QE("valley_works._bar", _qt)


func _bar_q54(k: String, r: Dictionary) -> void:
	if planted == &"no_bars":
		return
	var rows: Array = []
	var floor_y := float(int(r["y"])) * Q
	var low := String(r["kind"]) == "fence"
	for b: AABB in WorksCraft.boxes_of(r):
		if b.end.y > floor_y + 0.34 and b.position.y < floor_y + 1.8:
			rows.append([Rect2(b.position.x, b.position.z, b.size.x, b.size.z), low])
	var lane := Rect2()
	if String(r["kind"]) == "door":
		var h := WorksCraft.hinge_of(r)
		var hp: Vector3 = h["hinge"]
		var al: Vector3i = h["along"]
		var ot: Vector3i = h["out"]
		var c := Vector2(hp.x, hp.z) + Vector2(al.x, al.z) * WorksCraft.DOOR_W * WorksCraft.S * 0.5
		var half := (Vector2(al.x, al.z).abs() * WorksCraft.DOOR_W * WorksCraft.S * 0.5) + Vector2(ot.x, ot.z).abs() * DOOR_LANE_M
		lane = Rect2(c - half, half * 2.0)
	HandBars.stand(_bars() + k, rows, lane)
	if String(r["kind"]) == "door":
		HandBars.set_shut(_bars() + k, true)
		_door_keys[_bars() + k] = true


## A door somebody without a body goes for swings open before them, and to again when they are through.
func _doors() -> void:
	var _qt := ValleyLife.QB()
	_doors_q54()
	ValleyLife.QE("valley_works._doors", _qt)


func _doors_q54() -> void:
	var now := Time.get_ticks_msec()
	for key: String in HandBars.knocks.keys():
		var d := _door_node(key)
		if d == null:
			HandBars.knocks.erase(key)
			continue
		var gone_ms := now - int(HandBars.knocks[key])
		if not d.is_open and gone_ms < 400:
			d.toggle()
			_opened[key] = true
		elif gone_ms > DOOR_AFTER_MS:
			HandBars.knocks.erase(key)
			if d.is_open and _opened.has(key):
				d.toggle()
			_opened.erase(key)
	for k: String in _door_keys.keys():
		var w := _door_node(k)
		if w == null:
			_door_keys.erase(k)
		else:
			HandBars.set_shut(k, not w.is_open)


func _door_node(key: String) -> WorksDoor:
	var _qt := ValleyLife.QB()
	var _qr: WorksDoor = _door_node_q54(key)
	ValleyLife.QE("valley_works._door_node", _qt)
	return _qr


func _door_node_q54(key: String) -> WorksDoor:
	var b: Variant = _bodies.get(key.trim_prefix(_bars()))
	return (b as Node).get_node_or_null(^"Door") as WorksDoor if b is Node and is_instance_valid(b) else null


func _free_node(n: Variant) -> void:
	var _qt := ValleyLife.QB()
	_free_node_q54(n)
	ValleyLife.QE("valley_works._free_node", _qt)


func _free_node_q54(n: Variant) -> void:
	if n is Node and is_instance_valid(n):
		if (n as Node).get_parent() != null:
			(n as Node).get_parent().remove_child(n as Node)
		(n as Node).queue_free()


func _make_body(slot: int, r: Dictionary) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _make_body_q54(slot, r)
	ValleyLife.QE("valley_works._make_body", _qt)
	return _qr


func _make_body_q54(slot: int, r: Dictionary) -> Node3D:
	var body := StaticBody3D.new()
	body.name = "WorksBody_%d_%d" % [slot, int(r["id"])]
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta(&"works_id", int(r["id"]))
	body.set_meta(&"works_slot", slot)
	body.position = Vector3(float(int(r["x"])) * Q, float(int(r["y"])) * Q, float(int(r["z"])) * Q)
	if planted != &"no_body":
		for b: AABB in WorksCraft.boxes_of(r):
			var cs := CollisionShape3D.new()
			var box := BoxShape3D.new()
			box.size = b.size
			cs.shape = box
			cs.position = b.get_center() - body.position
			body.add_child(cs)
	add_child(body)
	if String(r["kind"]) == "door":
		var d := WorksDoor.new()
		d.name = "Door"
		d.hang(WorksCraft.hinge_of(r), int(r["id"]))
		d.position -= body.position
		body.add_child(d)
		(d.get_node(^"Leaf") as Node).set_meta(&"works_slot", slot)
		_dress_door(d)
	if String(r["kind"]) == "hearth" and visuals:
		var l := OmniLight3D.new()
		l.name = "Fire"
		l.position = WorksCraft.fire_of(r) - body.position + Vector3(0.0, 0.25, 0.0)
		l.omni_range = 6.0
		l.light_energy = 1.1
		l.light_color = Color(1.0, 0.62, 0.32)
		l.shadow_enabled = false
		body.add_child(l)
	return body


## The roofs' solids, one body a frame: slabs and gables over the same rectangles the roofs are drawn on.
func _stand_roofs(slot: int, recs: Array[Dictionary]) -> void:
	var _qt := ValleyLife.QB()
	_stand_roofs_q54(slot, recs)
	ValleyLife.QE("valley_works._stand_roofs", _qt)


func _stand_roofs_q54(slot: int, recs: Array[Dictionary]) -> void:
	var sig := ""
	for r: Dictionary in recs:
		if String(r["kind"]) == "roof":
			sig += "%d," % int(r["id"])
	if String(_roof_sig.get(slot, "")) == sig:
		return
	_roof_sig[slot] = sig
	for k: String in _bodies.keys():
		if k.begins_with("%d:roof" % slot):
			_free_node(_bodies[k])
			_bodies.erase(k)
	if planted == &"no_body":
		return
	var n := 0
	for fr: Dictionary in WorksRules.frames(recs):
		var cells := WorksCraft._roof_cells(fr)
		if cells.is_empty():
			continue
		var body := StaticBody3D.new()
		body.name = "WorksRoof_%d_%d" % [slot, n]
		body.collision_layer = 1
		body.collision_mask = 0
		body.set_meta(&"works_roof", true)
		body.set_meta(&"works_slot", slot)
		var p: Vector2i = fr["phase"]
		body.position = Vector3(float(p.x + cells[0].x * 8) * Q, float(int(fr["y"])) * Q, float(p.y + cells[0].y * 8) * Q)
		for pts in WorksCraft.roof_solids(cells, p, int(fr["y"])):
			var local := PackedVector3Array()
			for v in pts:
				local.append(v - body.position)
			var cs := CollisionShape3D.new()
			var sh := ConvexPolygonShape3D.new()
			sh.points = local
			cs.shape = sh
			body.add_child(cs)
		add_child(body)
		_bodies["%d:roof%d" % [slot, n]] = body
		n += 1


## Asks workers for the look of each group of pieces that has none yet. What stood keeps standing until every new look
## of the slot is there (_poll), so nothing blinks.
func _look(slot: int, recs: Array[Dictionary]) -> void:
	var _qt := ValleyLife.QB()
	_look_q54(slot, recs)
	ValleyLife.QE("valley_works._look", _qt)


func _look_q54(slot: int, recs: Array[Dictionary]) -> void:
	var want: Array[String] = []
	var groups: Array[Array] = WorksRules.clusters(recs)
	for r: Dictionary in recs:
		if String(r["kind"]) == "fence":
			groups.append([r])
	for g: Array in groups:
		var sig := "%d|" % slot
		var list: Array[Dictionary] = []
		for r2: Dictionary in g:
			sig += "%d," % int(r2["id"])
			list.append(r2.duplicate())
		want.append(sig)
		if not _views.has(sig):
			_views[sig] = _start_draw(list, _culture(), _biome())
	_wanted[slot] = want


static func _start_draw(list: Array[Dictionary], culture: String, biome: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _start_draw_q54(list, culture, biome)
	ValleyLife.QE("valley_works._start_draw", _qt)
	return _qr


static func _start_draw_q54(list: Array[Dictionary], culture: String, biome: String) -> Dictionary:
	var out: Dictionary = {}
	var task := WorkerThreadPool.add_task(func() -> void: out["r"] = WorksCraft.draw(list, culture, biome), false, "works look")  # l10n: ok (a worker's task by name)
	return {"node": null, "task": task, "out": out}


func _poll() -> void:
	var _qt := ValleyLife.QB()
	_poll_q54()
	ValleyLife.QE("valley_works._poll", _qt)


func _poll_q54() -> void:
	for k: String in _views.keys():
		var v: Dictionary = _views[k]
		var t := int(v["task"])
		if t < 0 or not WorkerThreadPool.is_task_completed(t):
			continue
		WorkerThreadPool.wait_for_task_completion(t)
		v["task"] = -1
	for slot_v: Variant in _wanted.keys():
		var want: Array[String] = _wanted[slot_v]
		var ready := true
		for w in want:
			ready = ready and int((_views[w] as Dictionary)["task"]) < 0
		if not ready:
			continue
		for w2 in want:
			var v2: Dictionary = _views[w2]
			if v2["node"] == null:
				var res: Dictionary = (v2["out"] as Dictionary).get("r", {})
				v2["node"] = _mesh_node(res.get("mesh"), res.get("at", Vector3.ZERO))
				(v2["out"] as Dictionary).clear()
				redraws += 1
				_sync_look(w2)
		for k2: String in _views.keys():
			if k2.begins_with("%d|" % int(slot_v)) and not want.has(k2) and int((_views[k2] as Dictionary)["task"]) < 0:
				_free_node((_views[k2] as Dictionary)["node"])
				_views.erase(k2)
	if _leaf_task >= 0 and WorkerThreadPool.is_task_completed(_leaf_task):
		WorkerThreadPool.wait_for_task_completion(_leaf_task)
		_leaf_task = -1
		_leaves = _leaf_out
		for b_v: Variant in _bodies.values():
			var d := (b_v as Node).get_node_or_null(^"Door") if is_instance_valid(b_v) else null
			if d is WorksDoor:
				_dress_door(d as WorksDoor)
	for g_v: Variant in _ghost_mesh.values():
		var g: Dictionary = g_v
		if int(g["task"]) >= 0 and WorkerThreadPool.is_task_completed(int(g["task"])):
			WorkerThreadPool.wait_for_task_completion(int(g["task"]))
			g["task"] = -1


func _mesh_node(mesh: Variant, at: Vector3) -> MeshInstance3D:
	var _qt := ValleyLife.QB()
	var _qr: MeshInstance3D = _mesh_node_q54(mesh, at)
	ValleyLife.QE("valley_works._mesh_node", _qt)
	return _qr


func _mesh_node_q54(mesh: Variant, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "WorksLook"
	mi.position = at
	if mesh is ArrayMesh:
		mi.mesh = mesh as ArrayMesh
		var ow: Variant = world.overworld if world != null else null
		if ow != null and is_instance_valid(ow):
			for si in (mesh as ArrayMesh).get_surface_count():
				var glow := (mesh as ArrayMesh).surface_get_name(si) == "glow"
				mi.set_surface_override_material(si, (ow as Object).call(&"glow_material") if glow else (ow as Object).call(&"material"))
	mi.visibility_range_end = 420.0
	add_child(mi)
	return mi


func _dress_door(d: WorksDoor) -> void:
	var _qt := ValleyLife.QB()
	_dress_door_q54(d)
	ValleyLife.QE("valley_works._dress_door", _qt)


func _dress_door_q54(d: WorksDoor) -> void:
	if not visuals:
		return
	if _leaves.is_empty():
		if _leaf_task < 0:
			_start_leaves()
		return
	var ow: Variant = world.overworld if world != null else null
	d.dress(_leaves[d.flipped()] as Mesh, (ow as Object).call(&"material") as Material if ow != null and is_instance_valid(ow) else null)


func _start_leaves() -> void:
	var _qt := ValleyLife.QB()
	_start_leaves_q54()
	ValleyLife.QE("valley_works._start_leaves", _qt)


func _start_leaves_q54() -> void:
	var out: Dictionary = {}
	_leaf_out = out
	_leaf_task = WorkerThreadPool.add_task(func() -> void:
		out[false] = WorksCraft.leaf_mesh(false)
		out[true] = WorksCraft.leaf_mesh(true), false, "works door leaves")  # l10n: ok (a worker's task by name)


## True while a look is still being drawn (tools and tests wait on it).
func drawing() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = drawing_q54()
	ValleyLife.QE("valley_works.drawing", _qt)
	return _qr


func drawing_q54() -> bool:
	for v_v: Variant in _views.values():
		if int((v_v as Dictionary)["task"]) >= 0 or (v_v as Dictionary)["node"] == null:
			return true
	return _leaf_task >= 0


# ------------------------------------------------------------------ the tool

func _ledger() -> ItemLedger:
	var _qt := ValleyLife.QB()
	var _qr: ItemLedger = _ledger_q54()
	ValleyLife.QE("valley_works._ledger", _qt)
	return _qr


func _ledger_q54() -> ItemLedger:
	var s := _session()
	var m9: Variant = s.get(&"m9_world") if s != null else null
	var led: Variant = (m9 as Object).get(&"item_ledger") if m9 is Object else null
	return led as ItemLedger if led is ItemLedger else null


## The mallet and saw are in the slot's pack (ItemLedger item `kit.<thing>`): sold, lost or in a chest, they are not.
func has_tool(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = has_tool_q54(slot)
	ValleyLife.QE("valley_works.has_tool", _qt)
	return _qr


func has_tool_q54(slot: int) -> bool:
	var led := _ledger()
	if led == null or not led.is_slot_active(slot):
		return false
	var id := "kit." + String((cfg().get("tool", {}) as Dictionary).get("thing", ""))
	for it: ItemModel in led.list_items(slot):
		if it.base_id == id:
			return true
	return false


static func tool_price() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = tool_price_q54()
	ValleyLife.QE("valley_works.tool_price", _qt)
	return _qr


static func tool_price_q54() -> int:
	return int((cfg().get("tool", {}) as Dictionary).get("price_cp", 26))


## The smith's row for the tool on the forge's card ({} once it is bought).
func tool_choice(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = tool_choice_q54(slot)
	ValleyLife.QE("valley_works.tool_choice", _qt)
	return _qr


func tool_choice_q54(slot: int) -> Dictionary:
	if has_tool(slot):
		return {}
	return {"id": "works_tool", "text": word("buy_tool", {"cost": VoiceWords.money(tool_price())}), "hint": InputPrompt.fill(word("buy_tool_hint")),
		"enabled": _coin(slot) >= tool_price()}


## Buys the mallet and saw from the smith: the price from the one purse, the thing into the pack. {ok, line}.
func buy_tool(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = buy_tool_q54(slot)
	ValleyLife.QE("valley_works.buy_tool", _qt)
	return _qr


func buy_tool_q54(slot: int) -> Dictionary:
	var s := _session()
	var led := _ledger()
	if s == null or s.surfaces == null or led == null or not led.is_slot_active(slot):
		return {"ok": false, "line": word("tool_no_room")}
	if has_tool(slot):
		return {"ok": false, "line": word("tool_have")}
	if s.purse != null:
		s.purse.reconcile(slot)
	if _coin(slot) < tool_price():
		return {"ok": false, "line": word("tool_short")}
	var ctx := GearMaker.context(s, int(led.slot_state(slot).get("person_id", 0)), "poor", posmod(_tick_now(), 100000))
	var it := GearMaker.make(led.data, "kit." + String((cfg()["tool"] as Dictionary)["thing"]), ctx)
	var g := PlayerGear.of(s, slot)
	if it == null or g == null or not bool(g.take_new(it, false).get("ok", false)):
		return {"ok": false, "line": word("tool_no_room")}
	s.surfaces.credit_coin(slot, -tool_price())
	_reconcile(slot)
	return {"ok": true, "line": word("bought_tool")}


func _coin(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _coin_q54(slot)
	ValleyLife.QE("valley_works._coin", _qt)
	return _qr


func _coin_q54(slot: int) -> int:
	var s := _session()
	return s.surfaces.coin_of(slot) if (s != null and s.surfaces != null and s.surfaces.has_player(slot)) else 0


func goods_of(slot: int, good: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = goods_of_q54(slot, good)
	ValleyLife.QE("valley_works.goods_of", _qt)
	return _qr


func goods_of_q54(slot: int, good: String) -> int:
	var s := _session()
	return s.surfaces.goods_of(slot, StringName(good)) if (s != null and s.surfaces != null and s.surfaces.has_player(slot)) else 0


func _credit(slot: int, goods: Dictionary, sign_of: int) -> void:
	var _qt := ValleyLife.QB()
	_credit_q54(slot, goods, sign_of)
	ValleyLife.QE("valley_works._credit", _qt)


func _credit_q54(slot: int, goods: Dictionary, sign_of: int) -> void:
	var s := _session()
	if s == null or s.surfaces == null:
		return
	for g: Variant in goods.keys():
		s.surfaces.credit_goods(slot, StringName(String(g)), sign_of * int(goods[g]))
	_reconcile(slot)


func _reconcile(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_reconcile_q54(slot)
	ValleyLife.QE("valley_works._reconcile", _qt)


func _reconcile_q54(slot: int) -> void:
	var s := _session()
	if s == null:
		return
	if s.purse != null:
		s.purse.reconcile(slot)
	var deeds: Variant = s.get(&"deeds")
	if deeds != null and (deeds as Object).has_method(&"reconcile_purse"):
		(deeds as Object).call(&"reconcile_purse", slot)


## What `slot` lacks for `cost`, in words ("" when it has all of it).
func short_of(slot: int, cost: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = short_of_q54(slot, cost)
	ValleyLife.QE("valley_works.short_of", _qt)
	return _qr


func short_of_q54(slot: int, cost: Dictionary) -> String:
	var parts: PackedStringArray = []
	for g: String in GOODS:
		var n := int(cost.get(g, 0)) - goods_of(slot, g)
		if n > 0:
			parts.append(word("cost_" + g, {"n": n}))
	return ", ".join(parts)


func _tick_now() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _tick_now_q54()
	ValleyLife.QE("valley_works._tick_now", _qt)
	return _qr


func _tick_now_q54() -> int:
	var s := _session()
	return int(s.chronicle.call(&"get_tick")) if (s != null and s.chronicle != null) else 0


# ------------------------------------------------------------------ where a piece may stand

## The record `piece` turned `rot` would make for `slot` looking at `at`: on the grid of what he built near it, its
## level on that frame's or on the ground's highest cell under it, its footing down to the lowest.
func record_for(slot: int, p_piece: String, rot: int, at: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = record_for_q54(slot, p_piece, rot, at)
	ValleyLife.QE("valley_works.record_for", _qt)
	return _qr


func record_for_q54(slot: int, p_piece: String, rot: int, at: Vector3) -> Dictionary:
	var def := piece_def(p_piece)
	if def.is_empty() or world == null:
		return {}
	var kind := String(def["kind"])
	var anchor := WorksRules.anchor_near(here(slot), kind, at, num("snap_m", 5.0))
	var xz := WorksRules.snap(kind, rot, at, anchor)
	var lo := 1 << 20
	var hi := -(1 << 20)
	for p in WorksRules.samples(kind, rot, xz.x, xz.y):
		var q := ground_q(p.x, p.y)
		lo = mini(lo, q)
		hi = maxi(hi, q)
	var y := hi
	if WorksRules.is_frame(kind) and not anchor.is_empty():
		y = int(anchor["y"])
	var foot := clampi(y - lo, 0, 16) if kind != "roof" else 0
	var step := 0
	if kind == "door":
		step = _door_step(rot, xz, y)
	return WorksRules.make(int(_st(slot)["next_id"]), kind, String(def["form"]), String(def["mat"]), xz.x, y, xz.y, rot, foot, maxi(step, 0) & 3, _tick_now(),
		world.settlement_id)


## The top of the ground at a place, in quarter metres.
func ground_q(x: float, z: float) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = ground_q_q54(x, z)
	ValleyLife.QE("valley_works.ground_q", _qt)
	return _qr


func ground_q_q54(x: float, z: float) -> int:
	return roundi(world.terrain_y_at(x, z) / Q)


## The steps a door needs: bit 1 outside, bit 2 inside, where the ground lies one cell lower; -1 where it lies deeper.
func _door_step(rot: int, xz: Vector2i, y: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _door_step_q54(rot, xz, y)
	ValleyLife.QE("valley_works._door_step", _qt)
	return _qr


func _door_step_q54(rot: int, xz: Vector2i, y: int) -> int:
	var o := WorksRules.out_of(rot)
	var step := 0
	for s in 2:
		var side := 1.0 if s == 0 else -1.0
		var low := y
		for k in 4:                                      # before the opening, half a metre and a stride out
			for far: float in [0.375, 0.875]:
				var u := float(-WorksRules.HALF + k) + 0.5
				var c := Vector2(float(xz.x), float(xz.y)) * Q + Vector2(float(o.x), float(o.y)) * side * far
				c += (Vector2(u, 0.0) if WorksRules.along_x(rot) else Vector2(0.0, u)) * Q
				low = mini(low, ground_q(c.x, c.y))
		if y - low > 1:
			return -1
		if y - low == 1:
			step |= 1 << s
	return step


## Whether `slot` may set `rec`: {ok, why}: `why` a key of the data's "why_*" words. Judged from the land, the people,
## what stands there, the frame it joins and the goods in hand, in that order.
func may_set(slot: int, rec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = may_set_q54(slot, rec)
	ValleyLife.QE("valley_works.may_set", _qt)
	return _qr


func may_set_q54(slot: int, rec: Dictionary) -> Dictionary:
	evals += 1
	if rec.is_empty() or world == null:
		return _no("far")
	var kind := String(rec["kind"])
	var rot := int(rec["rot"])
	var x := int(rec["x"])
	var z := int(rec["z"])
	var a := _actor(slot)
	var mid := Vector2(float(x), float(z)) * Q
	if a != null and Vector2(a.global_position.x, a.global_position.z).distance_to(mid) > num("reach_m", 8.0) + 1.0:
		return _no("far")
	var pts := WorksRules.samples(kind, rot, x, z)
	if kind == "roof" or kind == "hearth" or kind == "bed":
		pts = _every_other(pts)
	_gather_keep(mid)
	for p in pts:
		var why := land_why(slot, p)
		if why != "":
			return _no(why)
	var others := others_near(slot, mid, 6.0)
	if not others.is_empty():
		var mine := WorksRules.rect_m(rec).grow(1.0)
		for o: Dictionary in others:
			if mine.intersects(WorksRules.rect_m(o)):
				return _no("other")
	if kind != "roof":
		var pw := _person_why(slot, rec)
		if pw != "":
			return _no(pw)
	var recs := here(slot)
	if fire.burning_at(slot, WorksMatter.box_of(rec).get_center()):
		return _no("fire")
	if not WorksRules.clash(recs, rec).is_empty():
		return _no("yours")
	var lv := _level_why(rec)
	if lv != "":
		return _no(lv)
	if _body_in_way(rec):
		return _no("stands")
	if kind == "roof" and planted != &"no_lean":
		var with := recs.duplicate()
		with.append(rec)
		for u: Dictionary in WorksRules.unheld_roofs(with):
			if int(u["id"]) == int(rec["id"]):
				return _no("lean")
	if WorksRules.too_long(recs, rec):
		return _no("long")
	if _all(slot).size() >= int(num("pieces_max", 400.0)):
		return _no("many")
	var short := short_of(slot, piece_of(rec).get("cost", {}) as Dictionary)
	if short != "" and planted != &"no_goods":
		return {"ok": false, "why": "goods", "line": word("why_goods", {"what": short})}
	return {"ok": true, "why": "", "line": ""}


static func _no(why: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _no_q54(why)
	ValleyLife.QE("valley_works._no", _qt)
	return _qr


static func _no_q54(why: String) -> Dictionary:
	return {"ok": false, "why": why, "line": word("why_" + why)}


static func _every_other(pts: PackedVector2Array) -> PackedVector2Array:
	var _qt := ValleyLife.QB()
	var _qr: PackedVector2Array = _every_other_q54(pts)
	ValleyLife.QE("valley_works._every_other", _qt)
	return _qr


static func _every_other_q54(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 8:
		for j in 8:
			if (i % 2 == 0 or i == 7) and (j % 2 == 0 or j == 7):
				out.append(pts[i * 8 + j])
	return out


## The ground under a piece against its level: too high for its sill, or falling away past its footing.
func _level_why(rec: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _level_why_q54(rec)
	ValleyLife.QE("valley_works._level_why", _qt)
	return _qr


func _level_why_q54(rec: Dictionary) -> String:
	var kind := String(rec["kind"])
	var y := int(rec["y"])
	var lo := 1 << 20
	var hi := -(1 << 20)
	for p in WorksRules.samples(kind, int(rec["rot"]), int(rec["x"]), int(rec["z"])):
		var q := ground_q(p.x, p.y)
		lo = mini(lo, q)
		hi = maxi(hi, q)
	if kind == "roof":
		return "high" if hi > y + 4 else ""
	if hi > y + (1 if kind == "wall" else 0):
		return "high"
	if y - lo > (6 if kind == "wall" or kind == "fence" else 2):
		return "steep"
	if kind == "door" and _door_step(int(rec["rot"]), Vector2i(int(rec["x"]), int(rec["z"])), y) < 0:
		return "step"
	return ""


## Why the land itself refuses a place ("" when it is free): the world's edge, a road, water, graves, a yard, a plot,
## a place people use. Everything the valley knows of who holds what: the site plan's lots and clearings, the
## country's sites, the wayside's graves, ValleyHomestead's plots, the residents' places and the watch's rounds.
func land_why(slot: int, p: Vector2) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = land_why_q54(slot, p)
	ValleyLife.QE("valley_works.land_why", _qt)
	return _qr


func land_why_q54(slot: int, p: Vector2) -> String:
	if planted == &"any_land":
		return ""
	var home := ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(p)
	if not world.world_bounds.grow(-4.0).has_point(p) or not home and (world.region == null or not world.region.is_open(p.x, p.y)):
		return "edge"
	if world.road_edge_at(p.x, p.y) < num("road_clear_m", 0.6):
		return "road"
	if world.river_edge_at(p.x, p.y) < num("water_clear_m", 1.0) or world.terrain_y_at(p.x, p.y) < world.water_level_at(p.x, p.y) + 0.2:
		return "water"
	var g := _site_why(p)
	if g != "":
		return g
	g = _plot_why(slot, p)
	if g != "":
		return g
	if home and not world.landscape._is_building_clear(p.x, p.y):
		return "lot"
	if not home and world.region != null and world.region.design != null and (world.region.design.pads_mat(p.x, p.y) >= 0 or _in_town_house(p)):
		return "lot"
	for k in _keep_near:
		if Vector2(p.x - k.x, p.y - k.y).length_squared() < k.z * k.z:
			return "use"
	for leg: Array in ValleyGroundedProps.of(host)._legs:
		if Geometry2D.get_closest_point_to_segment(p, leg[0], leg[1]).distance_to(p) < 1.4:
			return "use"
	return ""


## Whether a house of one of the country's towns stands there. The towns' ground (pads_mat) has gaps within the longer
## houses, so the houses are asked themselves: by squares of LOT_M, laid out once for a country.
func _in_town_house(p: Vector2) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _in_town_house_q54(p)
	ValleyLife.QE("valley_works._in_town_house", _qt)
	return _qr


func _in_town_house_q54(p: Vector2) -> bool:
	var d: Object = world.region.design
	if _lots_of != d.get_instance_id():
		_lots_of = d.get_instance_id()
		_lots.clear()
		for rec: Dictionary in world.region.design.settlement_recs:
			for b: Dictionary in rec["buildings"]:
				var half: Vector2 = b["half"]
				var r := Rect2((b["pos"] as Vector2) - half, half * 2.0).grow(LOT_RIM_M)
				for x in range(floori(r.position.x / LOT_M), floori(r.end.x / LOT_M) + 1):
					for z in range(floori(r.position.y / LOT_M), floori(r.end.y / LOT_M) + 1):
						var k := Vector2i(x, z)
						if not _lots.has(k):
							_lots[k] = [] as Array[Rect2]
						(_lots[k] as Array[Rect2]).append(r)
	for r2: Rect2 in _lots.get(Vector2i(floori(p.x / LOT_M), floori(p.y / LOT_M)), []):
		if r2.has_point(p):
			return true
	return false


static func _is_grave(type: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _is_grave_q54(type)
	ValleyLife.QE("valley_works._is_grave", _qt)
	return _qr


static func _is_grave_q54(type: String) -> bool:
	for k: Variant in (cfg().get("grave_kinds", []) as Array):
		if type.contains(String(k)):
			return true
	return false


## Graves first (a barrow, a churchyard, a wayside cross), then whoever's yard a site of the plan or the country is.
func _site_why(p: Vector2) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _site_why_q54(p)
	ValleyLife.QE("valley_works._site_why", _qt)
	return _qr


func _site_why_q54(p: Vector2) -> String:
	var ls := world.landscape
	if ls.site_plan != null and ValleyLandscapeBuilder.WORLD_BOUNDS.has_point(p):
		for st: Dictionary in ls.site_plan.sites:
			var c: Vector2 = st["pos"]
			var half: Vector2 = st.get("half", Vector2.ZERO)
			var r := maxf(maxf(half.x, half.y) + 2.0, num("barrow_clear_m", 9.0))      # the mound stands wider than its site
			if p.distance_squared_to(c) < r * r and _is_grave(String(st["type"])):
				return "grave"
	if world.region == null:
		return ""
	var rs := world.region.roadside
	if rs != null:
		for it: Dictionary in rs.items:
			var ip: Vector2 = it["pos"]
			if absf(ip.x - p.x) < 4.0 and p.distance_to(ip) < float(it.get("radius", 0.7)) + num("grave_clear_m", 1.5):
				return "grave" if _is_grave(String(it["kind"])) else "use"
	if world.region.design != null:
		for s2: Dictionary in world.region.design.sites:
			var c2: Vector2 = s2["pos"]
			var h2: Vector2 = s2.get("half", Vector2(4.0, 4.0))
			if absf(c2.x - p.x) > h2.length() + 2.0 or absf(c2.y - p.y) > h2.length() + 2.0:
				continue
			if (int(s2.get("rot", 0)) & 1) == 1:
				h2 = Vector2(h2.y, h2.x)
			if Rect2(c2 - h2, h2 * 2.0).grow(1.5).has_point(p):
				if _is_grave(String(s2.get("type", ""))) or _is_grave(String(s2["kind"])):
					return "grave"
				for part: Dictionary in (s2.get("parts", []) as Array):
					if _is_grave(String(part.get("type", ""))):
						return "grave"
				return "lot"
	return ""


## The land agent's plots (ValleyHomestead): for sale, another's, or the slot's own under its builders' pegs.
func _plot_why(slot: int, p: Vector2) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _plot_why_q54(slot, p)
	ValleyLife.QE("valley_works._plot_why", _qt)
	return _qr


func _plot_why_q54(slot: int, p: Vector2) -> String:
	var hs := ValleyHomestead.of(host)
	for i_v: Variant in hs.sites.keys():
		var site: Dictionary = hs.sites[i_v]
		var size: Vector2 = site["size"]
		var l := (site["xf"] as Transform3D).affine_inverse() * Vector3(p.x, (site["pos"] as Vector3).y, p.y)
		if absf(l.x) > size.x * 0.5 + 0.5 or absf(l.z) > size.y * 0.5 + 0.5:
			continue
		if hs.phase(slot) != "sale" and hs.site_of(slot) == int(i_v):
			if absf(l.x) < size.x * 0.5 - 0.6 and absf(l.z) < size.y * 0.5 - 0.6:
				return "plan"
			continue
		for s_v: Variant in hs.state.keys():
			if int(s_v) != slot and hs.site_of(int(s_v)) == int(i_v):
				return "lot"
		return "sale"
	return ""


## The circles kept round the residents' places, the landmarks, the fighting grounds and the mechanics' props
## (ValleyGroundedProps' own list) that could touch a piece at `mid`, the plots' aside (they have a shape of their own).
func _gather_keep(mid: Vector2) -> void:
	var _qt := ValleyLife.QB()
	_gather_keep_q54(mid)
	ValleyLife.QE("valley_works._gather_keep", _qt)


func _gather_keep_q54(mid: Vector2) -> void:
	if _keep_at == mid:
		return
	_keep_at = mid
	_keep_near.clear()
	var plots: Array[Vector2] = []
	for site_v: Variant in ValleyHomestead.of(host).sites.values():
		var c: Vector3 = (site_v as Dictionary)["pos"]
		plots.append(Vector2(c.x, c.z))
	for k: Vector3 in ValleyGroundedProps.of(host)._keep:
		if Vector2(k.x, k.y).distance_to(mid) < k.z + 2.5 and not plots.has(Vector2(k.x, k.y)):
			_keep_near.append(k)


## The other slots' pieces within `reach` of `mid`.
func others_near(slot: int, mid: Vector2, reach: float) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = others_near_q54(slot, mid, reach)
	ValleyLife.QE("valley_works.others_near", _qt)
	return _qr


func others_near_q54(slot: int, mid: Vector2, reach: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s_v: Variant in state.keys():
		if int(s_v) == slot:
			continue
		for r: Dictionary in here(int(s_v)):
			if (Vector2(float(int(r["x"])), float(int(r["z"]))) * Q).distance_to(mid) < reach:
				out.append(r)
	return out


## "you" or "person" when the player or somebody else stands where the piece would.
func _person_why(slot: int, rec: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _person_why_q54(slot, rec)
	ValleyLife.QE("valley_works._person_why", _qt)
	return _qr


func _person_why_q54(slot: int, rec: Dictionary) -> String:
	if planted == &"no_people":
		return ""
	var box := WorksRules.rect_m(rec).grow(num("person_clear_m", 0.35))
	var y := float(int(rec["y"])) * Q
	for a: RigActor in world.players:
		if is_instance_valid(a) and absf(a.global_position.y - y) < 2.4 and box.has_point(Vector2(a.global_position.x, a.global_position.z)):
			return "you" if a == _actor(slot) else "person"
	for p in _people():
		if absf(p.y - y) < 2.4 and box.has_point(Vector2(p.x, p.z)):
			return "person"
	return ""


func _people() -> Array[Vector3]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Vector3] = _people_q54()
	ValleyLife.QE("valley_works._people", _qt)
	return _qr


func _people_q54() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var ai: Variant = host.get("ai_director")
	if ai is AiDirector and (ai as AiDirector).residents != null and is_instance_valid((ai as AiDirector).residents):
		for ag: ValleyResidents.Agent in (ai as AiDirector).residents.agents:
			if ag.phase == ValleyResidents.PH_AT or ag.phase == ValleyResidents.PH_WALK:
				out.append(ag.pos)
	return out


## Anything solid that is not this node's own: a building, a tree, a cart, a prop, a beast.
func _body_in_way(rec: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _body_in_way_q54(rec)
	ValleyLife.QE("valley_works._body_in_way", _qt)
	return _qr


func _body_in_way_q54(rec: Dictionary) -> bool:
	if planted == &"no_stands" or not is_inside_tree():
		return false
	var r := WorksRules.rect_m(rec)
	if not WorksRules.is_edge(String(rec["kind"])):
		r = r.grow(-0.15)
	var y := float(int(rec["y"])) * Q
	var from := y + (2.6 if String(rec["kind"]) == "roof" else 0.35)
	var to := from + (0.6 if String(rec["kind"]) == "roof" else 1.8)
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(r.size.x, to - from, r.size.y)
	q.shape = box
	q.transform = Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, (from + to) * 0.5, r.get_center().y))
	q.collision_mask = 0x7FFFFFFF
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 16):
		var c: Variant = hit.get("collider")
		if c is Node and not (c as Node).has_meta(&"works_slot") and c != _actor(_slot()):
			return true
	return false


# ------------------------------------------------------------------ setting and taking down

## Sets `rec` for `slot`: its goods paid, solid at once, its look on the way. {ok, line, id}.
func set_piece(slot: int, rec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = set_piece_q54(slot, rec)
	ValleyLife.QE("valley_works.set_piece", _qt)
	return _qr


func set_piece_q54(slot: int, rec: Dictionary) -> Dictionary:
	if not has_tool(slot) and planted != &"no_tool":
		return {"ok": false, "why": "tool", "line": word("no_tool")}
	var v := may_set(slot, rec)
	if not bool(v["ok"]):
		return v
	var houses0 := buildings(slot).size()
	_credit(slot, piece_of(rec).get("cost", {}) as Dictionary, -1)
	rec["id"] = int(_st(slot)["next_id"])
	_st(slot)["next_id"] = int(rec["id"]) + 1
	_all(slot).append(rec)
	_stand(slot)
	work_built.emit(slot, public_of(slot, rec))
	var line := word("set", {"the": the(String(rec["kind"]))})
	if buildings(slot).size() > houses0:
		line = word("house_done")
		_journal(slot, word("journal_house"))
	return {"ok": true, "why": "", "line": line, "id": int(rec["id"])}


## The share of a piece's goods that comes back, with the slot's skill in building.
func back_share(slot: int) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = back_share_q54(slot)
	ValleyLife.QE("valley_works.back_share", _qt)
	return _qr


func back_share_q54(slot: int) -> float:
	return minf(num("back", 0.5) + ValleyHomestead.eng_fx(_session(), slot, "engineering.salvage_frac", 0.0), num("back_max", 0.9))


## Takes down the slot's own piece `id` for part of its goods. {ok, line, back}.
func take_down(slot: int, id: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = take_down_q54(slot, id)
	ValleyLife.QE("valley_works.take_down", _qt)
	return _qr


func take_down_q54(slot: int, id: int) -> Dictionary:
	var rec := piece(slot, id)
	if rec.is_empty():
		return {"ok": false, "line": word("nothing_to_take")}
	if not has_tool(slot):
		return {"ok": false, "line": word("no_tool")}
	var why := take_why(slot, rec)
	if why != "":
		return {"ok": false, "line": why}
	var back := WorksRules.back_of(piece_of(rec).get("cost", {}) as Dictionary, back_share(slot))
	_all(slot).erase(rec)
	_credit(slot, back, 1)
	_stand(slot)
	work_removed.emit(slot, public_of(slot, rec))
	var t := the(String(rec["kind"]))
	return {"ok": true, "back": back, "line": word("taken_nothing", {"the": t}) if back.is_empty() else word("taken", {"the": t, "back": cost_words(back)})}


## Why a piece may not be taken down ("" when it may): the roof leans on it.
func take_why(slot: int, rec: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = take_why_q54(slot, rec)
	ValleyLife.QE("valley_works.take_why", _qt)
	return _qr


func take_why_q54(slot: int, rec: Dictionary) -> String:
	if not ["wall", "door"].has(String(rec["kind"])):
		return ""
	var left := here(slot)
	var before := WorksRules.unheld_roofs(left).size()
	left.erase(rec)
	return word("roof_leans") if WorksRules.unheld_roofs(left).size() > before else ""


func _journal(slot: int, body: String) -> void:
	var _qt := ValleyLife.QB()
	_journal_q54(slot, body)
	ValleyLife.QE("valley_works._journal", _qt)


func _journal_q54(slot: int, body: String) -> void:
	var s := _session()
	if s != null and s.surfaces != null and s.surfaces.has_player(slot):
		s.surfaces.submit(slot, &"add_journal", {"kind": &"home", "title": word("journal_title"), "body": body})
		s.surfaces.flush()


# ------------------------------------------------------------------ the mode: tools in hand

func active() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = active_q54()
	ValleyLife.QE("valley_works.active", _qt)
	return _qr


func active_q54() -> bool:
	return not mode.is_empty()


## Why the tools stay in the pack now ("" when they may come out).
func open_why() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = open_why_q54()
	ValleyLife.QE("valley_works.open_why", _qt)
	return _qr


func open_why_q54() -> String:
	var slot := _slot()
	var a := _actor(slot)
	if a == null or world == null:
		return "-"
	if bool(host.get("_in_dungeon")):
		return word("no_below")
	if a.is_down():
		return "-"
	if a.is_riding():
		return word("no_riding")
	if host.has_method(&"is_in_fight") and bool(host.call(&"is_in_fight")):
		return word("no_fight")
	if not has_tool(slot) and planted != &"no_tool":
		return word("no_tool")
	return ""


## Takes up `piece` (a data piece id): its ghost follows the look until it is put away.
func take_up(p_piece: String) -> void:
	var _qt := ValleyLife.QB()
	take_up_q54(p_piece)
	ValleyLife.QE("valley_works.take_up", _qt)


func take_up_q54(p_piece: String) -> void:
	if piece_def(p_piece).is_empty():
		return
	_last_piece = p_piece
	mode = {"piece": p_piece, "rot": _rot, "slot": _slot()}
	ghost = {}
	_since_eval = 99.0
	var c := _ctrl()
	if c != null:
		for m in MUTED:
			c.muted_actions[m] = true
	if host.has_method(&"set_hands_stowed"):
		host.call(&"set_hands_stowed", STOW, true)
	_eval()


func put_away() -> void:
	var _qt := ValleyLife.QB()
	put_away_q54()
	ValleyLife.QE("valley_works.put_away", _qt)


func put_away_q54() -> void:
	if mode.is_empty():
		return
	mode = {}
	ghost = {}
	var c := _ctrl()
	if c != null:
		for m in MUTED:
			c.muted_actions.erase(m)
	if host != null and is_instance_valid(host) and host.is_inside_tree() and host.has_method(&"set_hands_stowed"):
		host.call(&"set_hands_stowed", STOW, false)
	if _ghost_node != null and is_instance_valid(_ghost_node):
		_ghost_node.visible = false
	_sync_prompt()


## Before anything else hears a key: while the tools are out, the hands' keys are the builder's.
func _input(event: InputEvent) -> void:
	var _qt := ValleyLife.QB()
	_input_q54(event)
	ValleyLife.QE("valley_works._input", _qt)


func _input_q54(event: InputEvent) -> void:
	if host == null or world == null or not is_inside_tree() or event is InputEventMouseMotion:
		return
	if host.has_method(&"is_automated_mode") and bool(host.call(&"is_automated_mode")):
		return
	if bool(host.call(&"_is_any_modal_open")):
		return
	if event.is_action_pressed(&"build_mode", false, true):
		get_viewport().set_input_as_handled()
		if active():
			put_away()
			return
		var why := open_why()
		if why == "":
			open_card("build")
		elif why != "-":
			_toast(why)
		return
	if not active():
		return
	if event.is_action_pressed(&"attack") or event.is_action_pressed(&"interact", false, true):
		_do_set()
	elif event.is_action_pressed(&"stance_cycle", false, true):
		_rot = (_rot + 1) & 3
		mode["rot"] = _rot
		_eval()
	elif event.is_action_pressed(&"swap_weapon", false, true):
		take_up(next_piece(String(mode["piece"])))
	elif event.is_action_pressed(&"shove", false, true):
		_do_take()
	elif event.is_action_pressed(&"pause"):
		put_away()
	elif event.is_action_released(&"attack") or event.is_action_released(&"interact"):
		return
	else:
		return
	get_viewport().set_input_as_handled()


static func next_piece(p_piece: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = next_piece_q54(p_piece)
	ValleyLife.QE("valley_works.next_piece", _qt)
	return _qr


static func next_piece_q54(p_piece: String) -> String:
	var list: Array = cfg().get("pieces", [])
	for i in list.size():
		if String((list[i] as Dictionary)["id"]) == p_piece:
			return String((list[(i + 1) % list.size()] as Dictionary)["id"])
	return p_piece


func _do_set() -> void:
	var _qt := ValleyLife.QB()
	_do_set_q54()
	ValleyLife.QE("valley_works._do_set", _qt)


func _do_set_q54() -> void:
	var slot := _slot()
	_eval()
	if ghost.is_empty():
		return
	var rec: Dictionary = (ghost["rec"] as Dictionary).duplicate()
	var r := set_piece(slot, rec)
	if bool(r["ok"]):
		_sound(rec)
		_toast(String(r["line"]))
	else:
		last_why = String(r["why"])
		_toast(String(r["line"]).left(1).to_upper() + String(r["line"]).substr(1))
	_eval()


func _do_take() -> void:
	var _qt := ValleyLife.QB()
	_do_take_q54()
	ValleyLife.QE("valley_works._do_take", _qt)


func _do_take_q54() -> void:
	var slot := _slot()
	_eval()
	var rec: Dictionary = ghost.get("take", {})
	if rec.is_empty():
		_toast(word("nothing_to_take"))
		return
	var r := take_down(slot, int(rec["id"]))
	if bool(r["ok"]):
		_sound(rec)
	_toast(String(r["line"]))
	_eval()


func _sound(rec: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_sound_q54(rec)
	ValleyLife.QE("valley_works._sound", _qt)


func _sound_q54(rec: Dictionary) -> void:
	var ab: Variant = host.get("audio_bridge")
	if ab != null and is_instance_valid(ab) and (ab as Object).has_method(&"play_layer"):
		(ab as Object).call(&"play_layer", &"anvil_hit" if String(rec["mat"]) == "stone" else &"saw_cut",
			Vector3(float(int(rec["x"])) * Q, float(int(rec["y"])) * Q + 1.0, float(int(rec["z"])) * Q), _slot(), 0.8 if String(rec["mat"]) == "stone" else 1.0, -4.0)


# ------------------------------------------------------------------ the ghost

## What the player looks at: {at: Vector3 (on the ground, or on his own work), rec: the own piece looked at or {}}.
func look_at_ground(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = look_at_ground_q54(slot)
	ValleyLife.QE("valley_works.look_at_ground", _qt)
	return _qr


func look_at_ground_q54(slot: int) -> Dictionary:
	var a := _actor(slot)
	var c := _ctrl()
	if a == null or c == null:
		return {}
	var ray := c.aim_ray()
	var o: Vector3 = ray["origin"]
	var f: Vector3 = ray["forward"]
	var reach := num("reach_m", 8.0)
	var feet := a.global_position
	var from := maxf(0.0, (feet + Vector3(0.0, 1.3, 0.0) - o).dot(f))     # the lens stands behind him in third person
	var hit_rec := {}
	var hit_at := Vector3.INF
	var q := PhysicsRayQueryParameters3D.create(o + f * from, o + f * (from + reach + 3.0), 1)
	q.exclude = [a.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q) if is_inside_tree() else {}
	if not hit.is_empty() and hit["collider"] is Node and (hit["collider"] as Node).has_meta(&"works_slot"):
		var n := hit["collider"] as Node
		hit_at = hit["position"]
		if int(n.get_meta(&"works_slot")) == slot:
			hit_rec = piece(slot, int(n.get_meta(&"works_id"))) if n.has_meta(&"works_id") else _roof_at(slot, hit_at - (hit["normal"] as Vector3) * 0.1)
	var at := Vector3.INF
	var t := from
	while t < from + reach + 3.0:
		var p := o + f * t
		if p.y <= world.terrain_y_at(p.x, p.z):
			at = p
			break
		t += 0.1
	if hit_at != Vector3.INF and (at == Vector3.INF or (hit_at - o).length() < (at - o).length()):
		at = hit_at
	if at == Vector3.INF or Vector2(at.x - feet.x, at.z - feet.z).length() > reach:
		var flat := Vector2(f.x, f.z)
		flat = flat.normalized() if flat.length() > 0.05 else Vector2(sin(a.rotation.y), cos(a.rotation.y))
		var far := minf(reach - 1.0, 4.0)
		at = Vector3(feet.x + flat.x * far, 0.0, feet.z + flat.y * far)
		at.y = world.terrain_y_at(at.x, at.z)
	return {"at": at, "rec": hit_rec}


func _roof_at(slot: int, p: Vector3) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _roof_at_q54(slot, p)
	ValleyLife.QE("valley_works._roof_at", _qt)
	return _qr


func _roof_at_q54(slot: int, p: Vector3) -> Dictionary:
	for r: Dictionary in here(slot):
		if String(r["kind"]) == "roof" and absf(p.y - float(int(r["y"])) * Q) < 12.0 and WorksRules.rect_m(r).has_point(Vector2(p.x, p.z)):
			return r
	return {}


func _eval() -> void:
	var _qt := ValleyLife.QB()
	_eval_q54()
	ValleyLife.QE("valley_works._eval", _qt)


func _eval_q54() -> void:
	_since_eval = 0.0
	if mode.is_empty() or world == null:
		return
	var slot := int(mode["slot"])
	var look := look_at_ground(slot)
	if look.is_empty():
		return
	var rec := record_for(slot, String(mode["piece"]), int(mode["rot"]), look["at"] as Vector3)
	var v := may_set(slot, rec)
	ghost = {"rec": rec, "ok": bool(v["ok"]), "why": String(v["why"]), "line": String(v["line"]), "at": look["at"], "take": look["rec"]}
	if visuals:
		_show_ghost()


## The ghost's look: the piece itself, drawn once a turn on a worker, in clear green or red; a cross of two bars stands
## over it while it may not be set, so the colour is never the only sign.
func _show_ghost() -> void:
	var _qt := ValleyLife.QB()
	_show_ghost_q54()
	ValleyLife.QE("valley_works._show_ghost", _qt)


func _show_ghost_q54() -> void:
	if _ghost_node == null or not is_instance_valid(_ghost_node):
		_ghost_node = Node3D.new()
		_ghost_node.name = "Ghost"
		var gm := MeshInstance3D.new()
		gm.name = "Piece"
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_ghost_node.add_child(gm)
		_ghost_mat_ok = _ghost_mat(Color(0.45, 0.95, 0.5, 0.42))
		_ghost_mat_no = _ghost_mat(Color(1.0, 0.32, 0.26, 0.42))
		var cross := Node3D.new()
		cross.name = "Cross"
		for s: float in [-1.0, 1.0]:
			var bar := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.9, 0.12, 0.12)
			bar.mesh = bm
			bar.rotation.z = s * PI * 0.25
			bar.material_override = _ghost_mat(Color(1.0, 0.32, 0.26, 0.9))
			bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			cross.add_child(bar)
		_ghost_node.add_child(cross)
		add_child(_ghost_node)
	var rec: Dictionary = ghost["rec"]
	var key := "%s|%d" % [String(mode["piece"]), int(rec["rot"])]
	var low := rec.duplicate()                       # the same piece on the lattice's own origin
	var edge := WorksRules.is_edge(String(rec["kind"]))
	low["x"] = 4 if not edge or WorksRules.along_x(int(rec["rot"])) else 0
	low["z"] = 4 if not edge or not WorksRules.along_x(int(rec["rot"])) else 0
	low["y"] = 0
	low["foot"] = 0
	low["step"] = 0
	if not _ghost_mesh.has(key):
		var one: Array[Dictionary] = [low]
		_ghost_mesh[key] = _start_draw(one, _culture(), _biome())
	var g: Dictionary = _ghost_mesh[key]
	var pm := _ghost_node.get_node(^"Piece") as MeshInstance3D
	_ghost_node.visible = true
	if int(g["task"]) < 0:
		var res: Dictionary = (g["out"] as Dictionary)["r"]
		pm.mesh = res["mesh"] as Mesh
		pm.global_position = (res["at"] as Vector3) + Vector3(float(int(rec["x"]) - int(low["x"])), float(int(rec["y"])), float(int(rec["z"]) - int(low["z"]))) * Q
	else:
		pm.mesh = null
	pm.material_override = _ghost_mat_ok if bool(ghost["ok"]) else _ghost_mat_no
	var cr := _ghost_node.get_node(^"Cross") as Node3D
	cr.visible = not bool(ghost["ok"])
	cr.global_position = Vector3(float(int(rec["x"])) * Q, float(int(rec["y"])) * Q + (3.2 if String(rec["kind"]) != "fence" else 1.7), float(int(rec["z"])) * Q)
	var c := _ctrl()
	if c != null:
		cr.rotation.y = c.cam_yaw


static func _ghost_mat(col: Color) -> StandardMaterial3D:
	var _qt := ValleyLife.QB()
	var _qr: StandardMaterial3D = _ghost_mat_q54(col)
	ValleyLife.QE("valley_works._ghost_mat", _qt)
	return _qr


static func _ghost_mat_q54(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_BACK
	return m


# ------------------------------------------------------------------ each frame

func _physics_process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_physics_process_q54(dt)
	ValleyLife.QE("valley_works._physics_process", _qt)


func _physics_process_q54(dt: float) -> void:
	if world == null:
		return
	_accum += dt
	_since_eval += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	_doors()
	fire.tick()
	_guard_earth()                         # the earth may come after the works do, and anew with each valley
	if visuals:
		_poll()
	if not active():
		return
	if open_why() != "":
		var why := open_why()
		put_away()
		if why != "-":
			_toast(why)
		return
	if bool(host.call(&"_is_any_modal_open")):
		return
	# the land is asked again when the piece moves on its grid, or now and then for whoever walks by
	var look := look_at_ground(int(mode["slot"]))
	if look.is_empty():
		return
	var rec := record_for(int(mode["slot"]), String(mode["piece"]), int(mode["rot"]), look["at"] as Vector3)
	var was: Dictionary = ghost.get("rec", {})
	if was.is_empty() or int(was["x"]) != int(rec["x"]) or int(was["z"]) != int(rec["z"]) or int(was["y"]) != int(rec["y"]) or _since_eval >= REFRESH_S:
		_eval()
	else:
		ghost["take"] = look["rec"]


func _process(_dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q54(_dt)
	ValleyLife.QE("valley_works._process", _qt)


func _process_q54(_dt: float) -> void:
	if world != null:
		_sync_prompt()


## The line on the HUD while the tools are out.
func mode_words() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = mode_words_q54()
	ValleyLife.QE("valley_works.mode_words", _qt)
	return _qr


func mode_words_q54() -> String:
	if not active() or ghost.is_empty():
		return ""
	var line := ""
	if bool(ghost["ok"]):
		var def := piece_def(String(mode["piece"]))
		line = word("mode_ok", {"the": the(String(def["kind"])), "cost": cost_words(def["cost"] as Dictionary)})
	else:
		line = word("mode_no", {"why": String(ghost["line"])})
	var t: Dictionary = ghost.get("take", {})
	return line if t.is_empty() else word("mode_take", {"line": line, "the": the(String(t["kind"]))})


func _sync_prompt() -> void:
	var _qt := ValleyLife.QB()
	_sync_prompt_q54()
	ValleyLife.QE("valley_works._sync_prompt", _qt)


func _sync_prompt_q54() -> void:
	var txt := mode_words()
	_prompt_owned = ValleyKeyGate.put_words(host, txt, last_prompt, _prompt_owned)
	last_prompt = txt


func _toast(line: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q54(line)
	ValleyLife.QE("valley_works._toast", _qt)


func _toast_q54(line: String) -> void:
	if line == "":
		return
	last_toast = line
	var h: Variant = host.get("hud") if host != null else null
	if h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


# ------------------------------------------------------------------ the cards: what to build, the fire

func _earth() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _earth_q54()
	ValleyLife.QE("valley_works._earth", _qt)
	return _qr


func _earth_q54() -> Object:
	return host.get_node_or_null(^"ValleyEarth") if host != null else null


## The pieces on offer, with what each takes: card rows {id, text, hint, enabled}.
func build_choices(slot: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = build_choices_q54(slot)
	ValleyLife.QE("valley_works.build_choices", _qt)
	return _qr


func build_choices_q54(slot: int) -> Array:
	var out: Array = []
	for p: Dictionary in (cfg().get("pieces", []) as Array):
		var short := short_of(slot, p["cost"] as Dictionary)
		out.append({"id": "piece:" + String(p["id"]), "text": word("choice", {"name": word(String(p["id"])), "cost": cost_words(p["cost"] as Dictionary)}),
			"hint": word("hint_" + String(p["id"])) if short == "" else word("hint_short", {"what": short}), "enabled": short == ""})
	# The simple block of earth, wood or stone is the earth's (CONTRACT.md: ValleyEarth.set_block).
	var hand := _digger(slot)
	if hand != null:
		for b: Dictionary in (cfg().get("blocks", []) as Array):
			var can := hand.can_place(int(b["mat"]))
			out.append({"id": "block:" + String(b["id"]), "text": word("choice", {"name": word(String(b["id"])), "cost": word("cost_" + String(b["id"]))}),
				"hint": word("hint_block" if can else "hint_none_" + String(b["id"])), "enabled": can})
	out.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	return out


## The hands that dig, dug earth and all: the simple block is theirs (what it takes too), null without the earth's node.
func _digger(slot: int) -> ValleyEarthHand:
	var _qt := ValleyLife.QB()
	var _qr: ValleyEarthHand = _digger_q54(slot)
	ValleyLife.QE("valley_works._digger", _qt)
	return _qr


func _digger_q54(slot: int) -> ValleyEarthHand:
	var e := _earth()
	return (e as ValleyEarth).hand(slot) if e is ValleyEarth else null


## Sets the earth's simple block where the player looks (ValleyEarthHand.place). {ok, line}.
func set_block(slot: int, block_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = set_block_q54(slot, block_id)
	ValleyLife.QE("valley_works.set_block", _qt)
	return _qr


func set_block_q54(slot: int, block_id: String) -> Dictionary:
	var hand := _digger(slot)
	var look := look_at_ground(slot)
	if hand == null or look.is_empty():
		return {"ok": false, "line": ""}
	for b: Dictionary in (cfg().get("blocks", []) as Array):
		if String(b["id"]) == block_id:
			var at: Vector3 = look["at"]
			var cell := Vector3i(floori(at.x * 4.0), floori(at.y * 4.0 + 0.5), floori(at.z * 4.0))
			var d := hand.place(cell, int(b["mat"]))
			if bool(d.get("ok", false)):
				return {"ok": true, "line": word("set", {"the": word("the_block")})}
			return {"ok": false, "line": String(d.get("reason", "")) if String(d.get("reason", "")) != "" else word("block_no")}
	return {"ok": false, "line": ""}


func card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = card_open_q54()
	ValleyLife.QE("valley_works.card_open", _qt)
	return _qr


func card_open_q54() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func open_card(kind: String) -> void:
	var _qt := ValleyLife.QB()
	open_card_q54(kind)
	ValleyLife.QE("valley_works.open_card", _qt)


func open_card_q54(kind: String) -> void:
	_card_kind = kind
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "WorksCard"
		add_child(_card)
		_card.choice_selected.connect(_on_card_choice)
		_card.dismissed.connect(_on_card_dismissed)
	_card.bind(host.get("hud_orchestrator"), _slot())
	_card.present(card_spec(_slot(), kind))
	if host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func card_spec(slot: int, kind: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q54(slot, kind)
	ValleyLife.QE("valley_works.card_spec", _qt)
	return _qr


func card_spec_q54(slot: int, kind: String) -> Dictionary:
	if kind == "hearth":
		var rows: Array = [{"id": "warm", "text": word("hearth_warm"), "hint": word("hearth_warm_hint"), "enabled": true}]
		var land := ValleyLand.of(host)
		for g: StringName in [&"meat_fish", &"grain"]:
			rows.append(land._eat_row(slot, g))
		rows.append({"id": "leave", "text": word("hearth_leave"), "hint": "", "enabled": true})
		return {"title": word("hearth_title"), "subtitle": word("hearth_sub"), "body": word("hearth_body"), "facts": [], "choices": rows,
			"show_hints": true, "realm_material": "manuscript"}
	var houses := buildings(slot).size()
	var have: PackedStringArray = [word("fact_timber", {"n": goods_of(slot, "timber")}), word("fact_stone", {"n": goods_of(slot, "stone")})]
	var facts: Array = [{"k": word("fact_have"), "v": ", ".join(have)}]
	if houses > 0:
		facts.append({"k": word("fact_houses"), "v": "%d" % houses})
	return {"title": word("card_title"), "subtitle": word("card_sub"), "body": word("card_body" if houses > 0 else "card_body_first"), "facts": facts,
		"choices": build_choices(slot), "show_hints": true, "realm_material": "manuscript"}


func _on_card_choice(id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_card_choice_q54(id)
	ValleyLife.QE("valley_works._on_card_choice", _qt)


func _on_card_choice_q54(id: String) -> void:
	var slot := _slot()
	if _card_kind == "hearth" and id != "leave" and id != "":
		var line := _fire_choice(slot, id)
		_toast(line)
		var spec := card_spec(slot, "hearth")
		spec["notice"] = {"title": word("hearth_title"), "text": line}
		_card.present(spec)
		return
	_card.dismiss()
	if id.begins_with("piece:"):
		take_up(id.substr(6))
	elif id.begins_with("block:"):
		_toast(String(set_block(slot, id.substr(6))["line"]))


func _on_card_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_card_dismissed_q54()
	ValleyLife.QE("valley_works._on_card_dismissed", _qt)


func _on_card_dismissed_q54() -> void:
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


## A choice at the fire: warmth (dry and warm, half an hour gone), or a meal cooked from one's own goods, the same
## meal as at the pen and the strip (ValleyLand._eat_own: the needs' own eat).
func _fire_choice(slot: int, id: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _fire_choice_q54(slot, id)
	ValleyLife.QE("valley_works._fire_choice", _qt)
	return _qr


func _fire_choice_q54(slot: int, id: String) -> String:
	var land := ValleyLand.of(host)
	if id == "warm":
		var s := _session()
		if s != null and s.surfaces != null and s.surfaces.get(&"needs") is Object:
			(s.surfaces.get(&"needs") as Object).call(&"warm_and_dry", slot)
		land.pass_time(30)
		return word("hearth_warmed")
	if id.begins_with("eat:"):
		var good := id.substr(4)
		var had := goods_of(slot, good)
		var r := land._eat_own(slot, StringName(good))
		if bool(r.get("ok", false)) and goods_of(slot, good) == had:
			_credit(slot, {good: 1}, -1)             # ValleyLand._give lets a taking pass (docs/cloud/dg/BUILD.md): the meal is paid here
		return String(r.get("line", ""))
	return ""


# ------------------------------------------------------------------ using what stands

## True within reach of a hearth somebody built (LivingValley's needs: warmth, drying).
func near_hearth(pos: Vector3) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = near_hearth_q54(pos)
	ValleyLife.QE("valley_works.near_hearth", _qt)
	return _qr


func near_hearth_q54(pos: Vector3) -> bool:
	for f_v: Variant in _fires.values():
		if (f_v as Vector3).distance_to(pos) < num("warm_m", 4.5):
			return true
	return false


## The doors, beds and fires in reach, for the interact key (LivingValley.interact_candidates, kind "works").
func interact_candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q54(pos)
	ValleyLife.QE("valley_works.interact_candidates", _qt)
	return _qr


func interact_candidates_q54(pos: Vector3) -> Array:
	var out: Array = []
	if world == null or active():
		return out
	out.append_array(fire.water_candidates(_slot(), pos))
	for s_v: Variant in state.keys():
		for r: Dictionary in here(int(s_v)):
			var kind := String(r["kind"])
			if not ["door", "bed", "hearth"].has(kind):
				continue
			var at := use_point(int(s_v), r)
			if absf(at.y - pos.y) > 2.2 or Vector2(at.x - pos.x, at.z - pos.z).length() > (DOOR_REACH_M if kind == "door" else USE_REACH_M):
				continue
			out.append({"id": "works:%d:%d" % [int(s_v), int(r["id"])], "kind": "works", "slot": int(s_v), "ref": int(r["id"]), "pos": Vector3(at.x, pos.y, at.z),
				"reach": DOOR_REACH_M if kind == "door" else USE_REACH_M, "fixed": true, "prompt": prompt_of(int(s_v), r)})
	return out


## Where a hand reaches a piece.
func use_point(slot: int, r: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = use_point_q54(slot, r)
	ValleyLife.QE("valley_works.use_point", _qt)
	return _qr


func use_point_q54(slot: int, r: Dictionary) -> Vector3:
	var kind := String(r["kind"])
	if kind == "door":
		var d := door_of(slot, int(r["id"]))
		if d != null:
			return d.handle_position()
	if kind == "hearth":
		return WorksCraft.fire_of(r)
	if kind == "bed":
		return WorksCraft.boxes_of(r)[0].get_center()
	return Vector3(float(int(r["x"])), float(int(r["y"])), float(int(r["z"]))) * Q


func door_of(slot: int, id: int) -> WorksDoor:
	var _qt := ValleyLife.QB()
	var _qr: WorksDoor = door_of_q54(slot, id)
	ValleyLife.QE("valley_works.door_of", _qt)
	return _qr


func door_of_q54(slot: int, id: int) -> WorksDoor:
	var b: Variant = _bodies.get("%d:%d" % [slot, id])
	return (b as Node).get_node_or_null(^"Door") as WorksDoor if b is Node and is_instance_valid(b) else null


func prompt_of(slot: int, r: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = prompt_of_q54(slot, r)
	ValleyLife.QE("valley_works.prompt_of", _qt)
	return _qr


func prompt_of_q54(slot: int, r: Dictionary) -> String:
	var kind := String(r["kind"])
	if kind == "door":
		var d := door_of(slot, int(r["id"]))
		return "[@interact] %s" % word("prompt_shut" if d != null and d.is_open else "prompt_open")
	return "[@interact] %s" % word("prompt_" + kind)


## The interact key on a piece (LivingValley.use_interact_target).
func interact(t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q54(t)
	ValleyLife.QE("valley_works.interact", _qt)
	return _qr


func interact_q54(t: Dictionary) -> bool:
	if t.has("water"):
		return fire.use_water(_slot(), t)
	var owner_slot := int(t["slot"])
	var r := piece(owner_slot, int(t["ref"]))
	if r.is_empty():
		return false
	var kind := String(r["kind"])
	if kind == "door":
		var d := door_of(owner_slot, int(r["id"]))
		if d == null:
			return false
		d.toggle()
		var ab: Variant = host.get("audio_bridge")
		if ab != null and is_instance_valid(ab):
			(ab as Object).call(&"play_layer", &"door_open" if d.is_open else &"door_close", d.handle_position(), _slot(), 1.0, -3.0)
		return true
	if kind == "hearth":
		open_card("hearth")
		return true
	_toast(String(sleep(_slot(), owner_slot, r).get("line", "")))
	return true


## A night in the slot's own bed, in a whole house of its own: ValleySurfaces.rest_at_home, then the living clock runs
## to first light and the needs rest, as in every bed of the valley (ValleyHomestead.sleep_at_home). {ok, line}.
func sleep(slot: int, owner_slot: int, r: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = sleep_q54(slot, owner_slot, r)
	ValleyLife.QE("valley_works.sleep", _qt)
	return _qr


func sleep_q54(slot: int, owner_slot: int, r: Dictionary) -> Dictionary:
	var s := _session()
	if s == null or s.surfaces == null:
		return {"ok": false, "line": ""}
	if owner_slot != slot:
		return {"ok": false, "why": "other", "line": word("bed_other")}
	var at := Vector3(float(int(r["x"])), float(int(r["y"])), float(int(r["z"]))) * Q
	if WorksRules.house_at(WorksRules.buildings(here(slot)), at).is_empty() and planted != &"open_bed":
		return {"ok": false, "why": "no_house", "line": word("bed_no_house")}
	if not ValleyOrientation.may_sleep(host):
		return {"ok": false, "why": "day", "line": word("bed_day")}
	var before := int(s.surfaces.player_state(slot).get("rest_count", 0))
	var rr: Dictionary = s.surfaces.rest_at_home(slot, &"homestead", 8)
	if not bool(rr.get("ok", false)):
		return {"ok": false, "line": String(rr.get("reason", ""))}
	var res := {"ok": true, "line": word("slept")}
	res["clock"] = ValleyOrientation.after_rest(host, before)
	ValleyNeeds.of(host).after_sleep(slot, before)
	if host.has_method(&"request_valley_autosave"):
		host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, word("place_name"), true)
	return res


# ------------------------------------------------------------------ the earth under it

## The ground under what is built is not dug away (CONTRACT.md: ValleyEarth.add_guard).
func _guard_earth() -> void:
	var _qt := ValleyLife.QB()
	_guard_earth_q54()
	ValleyLife.QE("valley_works._guard_earth", _qt)


func _guard_earth_q54() -> void:
	var e := _earth()
	if e != null and e.has_method(&"add_guard") and _guarded != e.get_instance_id():
		_guarded = e.get_instance_id()
		e.call(&"add_guard", &"works", guard)


## {} when the cell is nothing of ours, else {ok: false, reason}.
func guard(_digger: int, cell: Vector3i) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = guard_q54(_digger, cell)
	ValleyLife.QE("valley_works.guard", _qt)
	return _qr


func guard_q54(_digger: int, cell: Vector3i) -> Dictionary:
	for s_v: Variant in state.keys():
		for r: Dictionary in here(int(s_v)):
			if String(r["kind"]) == "roof":
				continue
			var y := int(r["y"]) - int(r["foot"])
			if cell.y <= int(r["y"]) and cell.y >= y - 4 and WorksRules.rect_of_rec(r).grow(0.2).has_point(Vector2(float(cell.x) + 0.5, float(cell.z) + 0.5)):
				return {"ok": false, "reason": word("guard", {"the": the(String(r["kind"]))}), "deed": &""}
	return {}
