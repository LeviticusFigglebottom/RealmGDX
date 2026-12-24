class_name VaultColdBestiary
extends VaultBestiary
## Cloud DB, spec ledger P43: the two who keep the flooded aisle of the Sunken Vault's crypt. Both work on the real water that
## stands there, held as live matter in the crypt's own arena (MatterSim: water, ice, charge), and neither knows of the other:
##
##   The ice wight draws in the cold for WIGHT_DRAW_S, seen, and lets it go along the line where he stood when it began. The
##   sim takes that heat from what lies there: water under 0 degrees becomes ice, and thaws again as the room warms it.
##   The storm eel never leaves the water. It gathers for EEL_DRAW_S, the water lit from below, and lets go through
##   MatterSim.discharge: the charge runs as far as the water conducts it. Whoever stands in charged water is struck, whoever
##   he is; dry stone and ice carry nothing.
##
## So each can be turned on the other: a breath drawn across the water shuts the eel in ice, where it can neither move nor
## gather and the cold eats it; a wight that wades after him is struck by the eel. Numbers: encounter_tuning.json
## encounters.vault.species.

signal cold_drawn(rec: Dictionary)
signal cold_let_go(rec: Dictionary, from: Vector3, to: Vector3)
signal storm_drawn(rec: Dictionary)
signal storm_let_go(rec: Dictionary, struck: Array)
signal eel_caught(rec: Dictionary)

const WIGHT := "ice_wight"
const EEL := "storm_eel"
const COLD := "cold"
const STORM := "storm"
const ROOM := "pool"                       # the arena's id

const WIGHT_DRAW_S := 1.5
const WIGHT_COOL_S := 5.5
const WIGHT_M := Vector2(1.3, 4.2)         # nearer it strikes; farther it comes on
const COLD_DEG := -120.0                   # what a puff takes from the matter at its middle
const COLD_CELLS := 7.0
const COLD_PUFFS := 4
const WET_FEET_K := 1.6                    # the cold bites him harder who stands in the water

const EEL_DRAW_S := 1.7
const EEL_COOL_S := 4.0
const EEL_M := 4.5                         # so near, it knows of him
const BRINK_M := 0.9                       # he need not stand in the water: at its brink is enough to rouse it
const CHARGE := 220.0
const CHARGE_S := 0.25
const STORM_CELLS := 40                    # it lights this much of the water about it (2.5 m), as far as that is one water
const STORM_STEP := 10                     # a spark every so many cells: MatterSim's water carries one for about fourteen
const STRUCK_AT := 12                      # the least charge (0 to 255) that is felt
const EEL_SIZE := 0.2                      # it wears the great serpent's body at this size until it has its own
const SHOCK_WIGHT := 34.0
const SHOCK_REEL_S := 2.6
const ICE_BITE := 2.0                      # health the ice takes from an eel shut in it (more, for what cold does to it) ...
const ICE_EVERY_S := 1.0               # ... this often

var wet := {}                              # columns with water over their floor: Vector2i -> the water's own cell y
var pool_of := {}                          # {builder, lo, hi}: the water it is set up on
var caught := false                        # the eel is in the ice now
var _look_t := 0.0
var _bite_t := 0.0

static var cold_fault := ""                # planted faults (tests/test_vault_cold.gd): "warm" a breath that freezes nothing, "anywhere" a charge felt on dry stone


func _apply_tuning(rec: Dictionary, ai: MonsterAI) -> void:
	super._apply_tuning(rec, ai)
	if String(rec.species) == EEL:
		var st := MonsterLook.stature(String(rec.figure))
		rec.size_k = EEL_SIZE
		rec.height_m = float(st.get("height", 1.0)) * EEL_SIZE
		rec.radius = 0.22
		rec.front_m = 0.0


func _apply_age(_rec: Dictionary, _ai: MonsterAI) -> void:
	pass                                   # (their numbers are their own whatever their size)


func _build_arenas(_built: Dictionary, pal: MonsterPalette) -> void:
	arenas.clear()
	if not pool_of.is_empty():
		flood(pool_of.builder as DungeonBuilder, pal, pool_of.lo as Vector3i, pool_of.hi as Vector3i)


## Sets the eel down in the water, as far from dry stone as there is; false when there is no floor under it.
func lay_in_water(rec: Dictionary) -> bool:
	var best := Vector3i(-1, -1, -1)
	var bd := -1
	for k: Vector2i in wet:
		var st := _stand_at(Vector3(k.x, float(wet[k]), k.y))
		if st.x < 0:
			continue
		var d := 0
		while d < 9 and wet.has(k + Vector2i(d, 0)) and wet.has(k - Vector2i(d, 0)) and wet.has(k + Vector2i(0, d)) and wet.has(k - Vector2i(0, d)):
			d += 1
		if d > bd or (d == bd and (k.x < best.x or (k.x == best.x and k.y < best.z))):
			bd = d
			best = st
	if rec.is_empty() or best.x < 0:
		return false
	rec.cell = Vector3(best)
	rec.home = Vector3(best)
	return true


## The crypt's matter, 4 m of it about the pool: stone where the vault has stone, water where it has water.
func flood(b: DungeonBuilder, pal: MonsterPalette, lo: Vector3i, hi: Vector3i) -> int:
	var water := {}
	for c: Vector3i in b.anchors.get("water", []):
		if c.x >= lo.x and c.x < hi.x and c.z >= lo.z and c.z < hi.z and absi(c.y - lo.y) <= 6 and not b.solid(c.x, c.y, c.z):
			water[c] = true
			wet[Vector2i(c.x, c.z)] = c.y
	if water.is_empty():
		return 0
	var wy: int = wet.values()[0]
	var o := Vector3i((lo.x + hi.x) / 2 - ARENA_SIZE.x / 2, wy - 2, (lo.z + hi.z) / 2 - ARENA_SIZE.z / 2)
	var reactor := DungeonLairReactor.new(pal)
	if not bool(reactor.create_arena(ARENA_SIZE, S, 9.0).get("ok", false)):
		return 0
	var stone := reactor.mid("stone")
	var liquid := reactor.mid("water")
	reactor.sim.set_op_blame(0)
	for z in range(lo.z - 2, hi.z + 2):
		for x in range(lo.x - 2, hi.x + 2):
			for y in range(wy, wy + 6):
				var q := Vector3i(x, y, z)
				if water.has(q):
					reactor.sim.set_cell(q - o, liquid, false)
				elif b.solid(x, y, z) or not wet.has(Vector2i(x, z)) and y < wy + 3:
					reactor.sim.set_cell(q - o, stone, true)
	arenas[ROOM] = {reactor = reactor, origin = o, boxes = [[Vector3i(lo.x, wy, lo.z) - o, Vector3i(hi.x - 1, wy, hi.z - 1) - o]], fixed = 1, kind = "water", room_id = ROOM}
	return water.size()


## They hear nobody through the floor of the chapel over them.
func wake_radius(rec: Dictionary, row: Dictionary) -> float:
	var a := row.get("actor") as RigActor
	return 0.0 if a != null and world_to_cell(a.global_position).y - float(rec.cell.y) > 22.0 else super.wake_radius(rec, row)


func the(species: String) -> Dictionary:
	for rec: Dictionary in occupants:
		if String(rec.species) == species:
			return rec
	return {}


## Whether the feet at `c` (a cell) are in the water (or on what froze of it).
func in_water(c: Vector3) -> bool:
	var k := Vector2i(roundi(c.x), roundi(c.z))
	return wet.has(k) and absf(c.y - float(wet[k])) <= 3.0


func _brink(c: Vector3) -> bool:
	if in_water(c):
		return true
	var r := int(BRINK_M / S)
	for d: Vector2i in [Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r), Vector2i(r / 2, r / 2), Vector2i(-r / 2, r / 2), Vector2i(r / 2, -r / 2), Vector2i(-r / 2, -r / 2)]:
		if wet.has(Vector2i(roundi(c.x), roundi(c.z)) + d) and absf(c.y - float(wet.values()[0])) < 12.0:
			return true
	return false


func _matter() -> Object:
	return (arenas[ROOM].reactor as SimReactor).sim if arenas.has(ROOM) else null


## The most the sim says of `what` ("ice": cells of it, "charge": the strongest) within `r` cells of the feet at `c`.
func felt(what: String, c: Vector3, r := 3) -> int:
	var sim := _matter()
	if sim == null:
		return 0
	var o := Vector3(arenas[ROOM].origin as Vector3i)
	var ice: int = (arenas[ROOM].reactor as SimReactor).mid("ice")
	var at := Vector3i((c - o).round())
	var out := 0
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var q := Vector3i(at.x + dx, 2, at.z + dz)
			if what == "ice":
				out += int(int(sim.call(&"get_cell", q)) == ice)
			else:
				out = maxi(out, int(sim.call(&"get_charge", q)))
	return out


func tick_combat(dt: float, rows: Array, frozen := false) -> Dictionary:
	if not frozen and not hold_still and dt > 0.0:
		_ice(dt)
	return super.tick_combat(dt, rows, frozen)


## While there is ice the room goes on warming it, and an eel in it is held.
func _ice(dt: float) -> void:
	_look_t += dt
	var eel := the(EEL)
	if _look_t >= 0.2:
		_look_t = 0.0
		var ice := count_matter(ROOM, "ice")
		if ice > 0:
			heat_arena(ROOM)
		var was := caught
		caught = ice > 0 and not eel.is_empty() and bool(eel.alive) and felt("ice", Vector3(eel.cell), 2) >= 10
		if caught and not was:
			eel_caught.emit(eel)
	if not caught or not bool(eel.alive):
		return
	eel.hold_t = 0.0
	eel.special = ""
	eel.reel_t = maxf(float(eel.reel_t), 0.35)
	eel.reel_kind = "staggered"
	_bite_t += dt
	if _bite_t >= ICE_EVERY_S:
		_bite_t = 0.0
		_hurt_by_matter(eel, ICE_BITE, "cold")


func _hurt_by_matter(rec: Dictionary, hp: float, dtype: String) -> void:
	_damage_occupant(rec, hp, dtype, int(_rows[0].slot) if not _rows.is_empty() else 0, Vector3.UP, 0, "matter")


## The eel is a thing of the water: no step of it ends on dry stone.
func _move_clamped(rec: Dictionary, from: Vector3, to: Vector3) -> Vector3:
	var next := super._move_clamped(rec, from, to)
	return from if String(rec.get("species", "")) == EEL and in_water(from) and not in_water(next) else next


func _begin_special(rec: Dictionary, rows: Array) -> bool:
	var sp := String(rec.species)
	if not sp in [WIGHT, EEL]:
		return super._begin_special(rec, rows)
	var q := _nearest_quarry(rec, rows)
	if q.is_empty():
		return false
	var at := (q.actor as RigActor).global_position
	if sp == EEL and not in_water(world_to_cell(at)) and (sim_time < float(rec.get("breath_cool_t", 0.0)) or not _brink(world_to_cell(at))) and (rec.ai as MonsterAI).state != &"telegraph":
		_lie_near(rec, at)                     # it bites nobody on dry stone: it comes as near as the water lets it, and waits
		return true
	if sim_time < float(rec.get("breath_cool_t", 0.0)):
		return false
	var wight := the(WIGHT)
	if sp == EEL:
		var wades := not wight.is_empty() and bool(wight.alive) and bool(wight.awake) and in_water(Vector3(wight.cell))
		if caught or float(q.dist) > EEL_M or not (wades or _brink(world_to_cell(at))):
			return false
	elif float(q.dist) < WIGHT_M.x or float(q.dist) > WIGHT_M.y:
		return false
	_face(rec, at)
	rec["breath_at"] = at
	rec["breath_yaw"] = float(rec.yaw)
	rec.special = STORM if sp == EEL else COLD
	rec.special_slot = int(q.slot)
	rec.hold_t = EEL_DRAW_S if sp == EEL else WIGHT_DRAW_S
	rec.windup_at = sim_time
	rec["breath_cool_t"] = sim_time + float(rec.hold_t) + (EEL_COOL_S if sp == EEL else WIGHT_COOL_S)
	if sp == EEL:
		storm_drawn.emit(rec)
	else:
		cold_drawn.emit(rec)
	return true


func _lie_near(rec: Dictionary, at: Vector3) -> void:
	var to := world_to_cell(at) - Vector3(rec.cell)
	to.y = 0.0
	if caught or to.length() < 2.0:
		return
	_face(rec, at)
	for turn: float in [0.0, 0.8, -0.8, 1.5, -1.5]:
		var next := _move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + to.normalized().rotated(Vector3.UP, turn) * minf(to.length(), 2.0))
		if next.distance_to(Vector3(rec.cell)) > 0.5 and next.distance_to(world_to_cell(at)) < Vector3(rec.cell).distance_to(world_to_cell(at)) - 0.2:
			rec.cell = next
			(rec.ai as MonsterAI).cell_pos = next
			return


func _cur_windup(rec: Dictionary) -> float:
	match String(rec.get("special", "")):
		COLD:
			return WIGHT_DRAW_S
		STORM:
			return EEL_DRAW_S
	return super._cur_windup(rec)


func _resolve_special(rec: Dictionary, rows: Array, out: Dictionary) -> void:
	var what := String(rec.special)
	if not what in [COLD, STORM]:
		super._resolve_special(rec, rows, out)
		return
	rec.special = ""
	rec.special_slot = -1
	rec.attack_t = 0.0
	if what == COLD:
		_let_cold_go(rec, rows, out)
	else:
		_let_storm_go(rec, rows, out)


func _let_cold_go(rec: Dictionary, rows: Array, out: Dictionary) -> void:
	var from := Vector3(rec.cell)
	var flat := world_to_cell(rec.breath_at as Vector3) - from
	flat.y = 0.0
	var far := minf(flat.length() + PAST_VOX, WIGHT_M.y / S)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
	cold_let_go.emit(rec, cell_to_world(from) + Vector3(0.0, 1.3, 0.0), cell_to_world(from + dir * far) + Vector3(0.0, 0.1, 0.0))
	var sim := _matter()
	if sim != null and cold_fault != "warm":
		sim.call(&"set_op_blame", (rec.ai as MonsterAI).blame_slot)
		var o := Vector3(arenas[ROOM].origin as Vector3i)
		for i in COLD_PUFFS:
			var c := from + dir * far * float(i + 1) / float(COLD_PUFFS) - o
			c.y = 2.0
			if c.x > 1.0 and c.z > 1.0 and c.x < ARENA_SIZE.x - 2 and c.z < ARENA_SIZE.z - 2:
				sim.call(&"add_heat", c, COLD_CELLS, COLD_DEG)
				arenas[ROOM]["focus_pt"] = c
		sim.call(&"set_op_blame", 0)
		heat_arena(ROOM)
	_strike_along(rec, rows, out, COLD, CONE_DEG, far * S, func(a: RigActor) -> float: return 1.25 * (WET_FEET_K if in_water(world_to_cell(a.global_position)) else 1.0))


## The charge goes where the water takes it; who is struck is read off the matter under his feet.
func _let_storm_go(rec: Dictionary, rows: Array, out: Dictionary) -> void:
	var sim := _matter()
	if sim == null:
		return
	charge_from(Vector3(rec.cell), (rec.ai as MonsterAI).blame_slot)
	var struck: Array = []
	for row: Dictionary in rows:
		var a := row.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or a.is_down() or bool(row.get("untouchable", false)):
			continue
		var feet := world_to_cell(a.global_position)
		if cold_fault == "anywhere" or (in_water(feet) and feet.y - float(wet.get(Vector2i(roundi(feet.x), roundi(feet.z)), 0)) < 4.0 and felt("charge", feet) >= STRUCK_AT):
			struck.append("hero")
	for other: Dictionary in occupants:
		if other != rec and bool(other.alive) and in_water(Vector3(other.cell)) and felt("charge", Vector3(other.cell)) >= STRUCK_AT:
			struck.append(String(other.species))
			_hurt_by_matter(other, SHOCK_WIGHT, "charge")
			if bool(other.alive):
				other.special = ""
				other.hold_t = 0.0
				other.reel_t = SHOCK_REEL_S
				other.reel_kind = "staggered"
				if (other.ai as MonsterAI).state == &"telegraph":
					other.ai.call("_transition", &"stalk")
	if struck.has("hero"):
		_strike_along(rec, rows, out, STORM, 0.0, 9.0, func(_a: RigActor) -> float: return 1.8)
	storm_let_go.emit(rec, struck)


## A storm let go in the water at `cell`: sparks through all the water that hangs together with that place, as far as
## STORM_CELLS; ice in between ends it. What each cell then holds is MatterSim's own reckoning. Returns the sparks.
func charge_from(cell: Vector3, blame := 0) -> int:
	var sim := _matter()
	var liquid := (arenas[ROOM].reactor as SimReactor).mid("water")
	var o: Vector3i = arenas[ROOM].origin
	var start := Vector3i(roundi(cell.x) - o.x, 2, roundi(cell.z) - o.z)
	var far := {}
	var line: Array[Vector3i] = []
	for dz in range(-2, 3):                    # (it lies in it, not on one cell of it)
		for dx in range(-2, 3):
			var q := start + Vector3i(dx, 0, dz)
			if line.is_empty() and int(sim.call(&"get_cell", q)) == liquid:
				line.append(q)
				far[q] = 0
	var i := 0
	var sparks: Array[Vector3i] = []
	sim.call(&"set_focus", Vector3(start), 64.0)
	sim.call(&"set_op_blame", blame)
	while i < line.size():
		var q := line[i]
		i += 1
		if sparks.all(func(s: Vector3i) -> bool: return absi(s.x - q.x) + absi(s.z - q.z) >= STORM_STEP):
			sparks.append(q)
			sim.call(&"discharge", Vector3(q) + Vector3(0.5, 0.5, 0.5), CHARGE, CHARGE_S)
		if int(far[q]) >= STORM_CELLS:
			continue
		for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var n := q + d
			if not far.has(n) and int(sim.call(&"get_cell", n)) == liquid:
				far[n] = int(far[q]) + 1
				line.append(n)
	sim.call(&"set_op_blame", 0)
	for _i in 2:
		sim.call(&"step_once")
	arenas[ROOM]["focus_pt"] = Vector3(start)
	heat_arena(ROOM)
	return sparks.size()


## One blow at the hero by what it let go: `weigh` its weight against its bite, `cone` how wide (0: all about it). No guard
## holds cold or storm: the answer is to be out of the line, or out of the water.
func _strike_along(rec: Dictionary, rows: Array, out: Dictionary, what: String, cone: float, far_m: float, weigh: Callable) -> void:
	var q := _nearest_quarry(rec, rows)
	if q.is_empty():
		return
	var actor := q.actor as RigActor
	rec["blow_cone_deg"] = cone
	rec["blow_yaw"] = float(rec.breath_yaw)
	rec["blow_reach_add_m"] = maxf(0.0, far_m - float(rec.reach_m))
	var info := _blow(rec, actor, float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 10.0)) * float(weigh.call(actor)), true)
	for k: String in ["blow_cone_deg", "blow_yaw", "blow_reach_add_m"]:
		rec.erase(k)
	info["attack"] = what
	(out.events as Array).append(info)
	out.player_damage_applied = float(out.player_damage_applied) + float(info.get("hp_lost", 0.0))
