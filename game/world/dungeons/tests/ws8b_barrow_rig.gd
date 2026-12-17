extends RefCounted
## WS8b test helper (not a test): the valley's Hollowbone Barrow (seed 4001) built the way ValleyWorld builds it,
## a live DungeonBestiary on it, and a hero RigActor for a given player slot.

const SEED := 4001


static func build(seed_v: int = SEED) -> Dictionary:
	var plan := BarrowHalls.plan_for(seed_v, &"lakeland", &"reliquary")      # as ValleyWorld builds it
	var built := DungeonGrammar.build(plan, null, Vector3i.ZERO)
	var walk := DungeonWalkability.lint(built, {keep_reach = true})
	return {built = built, reach = walk.get("reach", {}), seed = seed_v}


static func bestiary(holder: Node3D, main: Dictionary, visuals := true) -> DungeonBestiary:
	var best := DungeonBestiary.new()
	holder.add_child(best)
	var vol: VoxelVolume = (main.built as Dictionary).volume
	var dsz := vol.get_size()
	var d_off := Vector3(-float(dsz.x) * 0.5, 0.0, -float(dsz.z) * 0.5)
	best.setup(main.built, main.reach, int(main.seed), Vector3.ZERO, d_off, visuals)
	return best


static func hero(holder: Node3D, slot: int, actor_id: int) -> RigActor:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	var h := RigWorld.spawn_actor(holder, Vector3.ZERO, 0.0, mat, mat, {}, &"blade", actor_id)
	h.slot = slot
	h.set_physics_process(false)
	return h


static func first(best: DungeonBestiary, species: String, skip := 0) -> Dictionary:
	var n := 0
	for rec: Dictionary in best.occupants:
		if String(rec.species) == species:
			if n == skip:
				return rec
			n += 1
	return {}


## Every other body held still (a long wind-up), so one check watches one body.
static func freeze_others(best: DungeonBestiary, keep_ids: Array) -> void:
	for rec: Dictionary in best.occupants:
		rec.hold_t = 0.0 if keep_ids.has(String(rec.id)) else 1e9


## The reachable stand cell whose distance from `c` (metres, flat) is nearest `want_m`, between min_m and max_m.
static func stand_at_range(reach: Dictionary, c: Vector3i, min_m: float, max_m: float, want_m: float) -> Vector3i:
	var best_p := Vector3i(-1, -1, -1)
	var best_err := INF
	for p_v: Variant in reach.keys():
		var p: Vector3i = p_v
		if absi(p.y - c.y) > 8:
			continue
		var d := Vector2(p.x - c.x, p.z - c.z).length() / 16.0
		if d < min_m or d > max_m:
			continue
		var err := absf(d - want_m)
		if err < best_err or (err == best_err and (p.x < best_p.x or (p.x == best_p.x and p.z < best_p.z))):
			best_err = err
			best_p = p
	return best_p


static func rows(hero_actor: RigActor) -> Array:
	return [{"slot": hero_actor.slot, "actor": hero_actor, "untouchable": false}]
