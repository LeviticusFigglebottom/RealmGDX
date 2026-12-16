class_name DungeonBestiary
extends Node3D
## WS8: the living occupants of a generated dungeon (the Hollowbone Barrow under the valley).
##
## Places the DungeonOccupants plan, gives each body an M5 MonsterAI brain, and lets them fight the players
## through the same doors as the valley's encounters:
##   - get_lock_on_candidates / apply_player_melee_hit mirror ValleyCombatEncounters, so the valley's lock-on,
##     melee targeting, combat HUD and hit VFX work unchanged inside the dungeon;
##   - a monster's blow lands through RigActor.receive_hit (block, parry, dodge i-frames, downing), like the
##     bandits' and wolves' blows above ground;
##   - a kill rolls its lair's hoard through LootRoller (data/monsters/loot.json), kept per player slot.
## MatterSim: the spider's web hollow and the goblins' straw bedding are live MatterSim arenas (SimReactor).
## The spider spins mon_web cells at its quarry (they snare); a goblin's torch sets bedding or web alight.
##
## Draw calls: each species is one shared merged mesh drawn by one MultiMeshInstance3D (body + glow surface),
## and the matter cells (silk, straw, flame, ash) are one more MultiMesh: about 8 draws for the whole faction.
## Strictly per player slot (MULTIPLAYER_READY.md); RealmRng only (no raw RNG).

signal combat_hit(hit_info: Dictionary)
signal enemy_attack_resolved(event_info: Dictionary)
signal loot_rolled(drop_info: Dictionary)
signal notice(text: String)

const S := 1.0 / 16.0
const AI_HZ := 10.0
const WAKE_M := 9.0                  # a player this close (or one who struck it) is noticed
const LEASH_M := 22.0                # beyond this the occupant forgets and the AI idles
const PLAYER_RADIUS_M := 0.3         # the hero's capsule (RigActor.RADIUS is about this)
const ARENA_SIZE := Vector3i(64, 24, 64)      # 4 m x 1.5 m x 4 m of live matter around a lair's centre
const CORPSE_S := 6.0
const MATTER_REFRESH_S := 0.25
const REACTOR_EVERY := 4             # AI steps per matter-sensing step (10 Hz AI -> 2.5 Hz sensing)
const FIRE_TICK_SCALE := 0.25        # MonsterAI's per-step fire hazard (6 hp) scaled to the 10 Hz step: 15 hp/s
const MAX_LAIR_BOXES := 16
const HOT_HOLD_S := 6.0              # an arena is stepped this long after a heat event (then while it burns)

const MATTER_COLORS := {
	"mon_web": Color(0.93, 0.92, 0.86),
	"thatch": Color(0.78, 0.66, 0.36),
	"fire": Color(1.0, 0.55, 0.16),
	"ash": Color(0.32, 0.31, 0.30),
	"char": Color(0.16, 0.13, 0.11),
}
const IMPACT_MATERIAL := {"skeleton": "bone", "giant_spider": "leather", "goblin_tribe": "flesh"}
const RADIUS_M := {"skeleton": 0.36, "giant_spider": 0.55, "goblin_tribe": 0.32}

var world_seed: int = 1
var world_base := Vector3.ZERO          # world position of the dungeon root (ValleyWorld.DUNGEON_WORLD_OFFSET)
var local_off := Vector3.ZERO           # volume-local voxel -> root-local voxel offset (dungeon_built.local_off)
var visuals_built := false
var monster_data: MonsterData = null
var crafting_data: CraftingData = null
var layout: Dictionary = {}             # the DungeonOccupants plan
var occupants: Array[Dictionary] = []   # runtime records
var arenas: Dictionary = {}             # room_id -> {reactor: SimReactor, origin: Vector3i, boxes: Array[AABB-like]}
var loot_by_slot: Dictionary = {}       # player slot -> Array of loot results
var kills_by_slot: Dictionary = {}      # player slot -> int
var matter_events: Array[Dictionary] = []
var sim_time := 0.0

var _stand_cols: Dictionary = {}        # Vector2i(x, z) -> PackedInt32Array of stand ys
var _ai_accum := 0.0
var _matter_accum := 0.0
var _matter_dirty := true
var _hit_seq := 0
var _species_mm: Dictionary = {}        # species -> MultiMeshInstance3D
var _matter_mm: MultiMeshInstance3D = null
var _rig_height: Dictionary = {}        # species -> metres
var _notice_cool: Dictionary = {}       # kind -> sim_time when it may show again
var _mat: StandardMaterial3D = null
var _glow: StandardMaterial3D = null


## Builds the occupants of `built` (DungeonGrammar.build) on the stand cells of `reach`. `world_base` and `off`
## place volume-local voxels in the world: world = world_base + (v + off) * S. Returns a summary.
func setup(built: Dictionary, reach: Dictionary, p_seed: int, p_world_base: Vector3, off: Vector3, build_visuals: bool) -> Dictionary:
	world_seed = p_seed
	world_base = p_world_base
	local_off = off
	name = "DungeonBestiary"
	monster_data = MonsterData.new()
	var md_res := monster_data.load_all()
	if not bool(md_res.get("ok", false)):
		push_warning("DungeonBestiary: monster data did not load: %s" % str(md_res.get("errors", [])))
	_stand_cols.clear()
	for p_v: Variant in reach.keys():
		var p: Vector3i = p_v
		var col := Vector2i(p.x, p.z)
		var ys: PackedInt32Array = _stand_cols.get(col, PackedInt32Array())
		ys.append(p.y)
		_stand_cols[col] = ys
	layout = DungeonOccupants.plan(built, reach, world_seed, monster_data)
	var pal := MonsterPalette.new(monster_data.palette_groups)
	_build_arenas(built, pal)
	_spawn_occupants()
	if build_visuals:
		_build_visuals(pal)
	return summary()


func summary() -> Dictionary:
	return {
		ok = bool(layout.get("ok", false)),
		occupants = occupants.size(),
		species = DungeonOccupants.species_of(layout.get("occupants", [])),
		layout_hash = String(layout.get("layout_hash", "")),
		arenas = arenas.size(),
		errors = layout.get("errors", []),
		draw_calls = get_draw_call_estimate(),
	}


func get_draw_call_estimate() -> int:
	var n := 0
	for mmi: Variant in _species_mm.values():
		var mm := (mmi as MultiMeshInstance3D).multimesh
		if mm != null and mm.mesh != null:
			n += mm.mesh.get_surface_count()
	if _matter_mm != null:
		n += 1
	return n


# ------------------------------------------------------------------ coordinates

func cell_to_world(c: Vector3) -> Vector3:
	return world_base + (c + local_off) * S


func world_to_cell(w: Vector3) -> Vector3:
	return (w - world_base) / S - local_off


## The stand cell nearest `c` within ±5 voxels of height on its column, or Vector3i(-1,-1,-1).
func _stand_at(c: Vector3) -> Vector3i:
	var col := Vector2i(roundi(c.x), roundi(c.z))
	var ys: PackedInt32Array = _stand_cols.get(col, PackedInt32Array())
	var best := Vector3i(-1, -1, -1)
	var bd := 6
	for y: int in ys:
		var d := absi(y - roundi(c.y))
		if d < bd:
			bd = d
			best = Vector3i(col.x, y, col.y)
	return best


# ------------------------------------------------------------------ build

func _build_arenas(built: Dictionary, pal: MonsterPalette) -> void:
	arenas.clear()
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var rooms: Dictionary = built.get("rooms", {})
	var lair_rooms: Dictionary = layout.get("lair_rooms", {})
	for line: Dictionary in DungeonOccupants.ROSTER:
		var matter := String(line.matter)
		if matter == "" or not lair_rooms.has(String(line.species)):
			continue
		var rid := String(lair_rooms[String(line.species)])
		if arenas.has(rid):
			continue
		var r: Dictionary = rooms.get(StringName(rid), rooms.get(rid, {}))
		if r.is_empty():
			continue
		var lo: Vector3i = (r.lo as Vector3i) - origin
		var hi: Vector3i = (r.hi as Vector3i) - origin
		var fy := int(r.floor_y) - origin.y
		var center := Vector3i((lo.x + hi.x) / 2, fy, (lo.z + hi.z) / 2)
		var c_stand := _stand_at(Vector3(center))
		if c_stand.x >= 0:
			center.y = c_stand.y
		# Arena y = 2 is the room's first air cell (the reactor lays a 2-cell stone floor under it).
		var a_origin := Vector3i(center.x - ARENA_SIZE.x / 2, center.y - 2, center.z - ARENA_SIZE.z / 2)
		var reactor := DungeonLairReactor.new(pal)
		var res := reactor.create_arena(ARENA_SIZE, S, 9.0)
		if not bool(res.get("ok", false)):
			continue
		var boxes: Array = []
		if matter == "warren_bedding":
			# Straw pallets on the floor, a hand's breadth of thatch: the goblins sleep on it, and it burns.
			reactor.sim.set_op_blame(0)
			var thatch := reactor.mid("thatch")
			for k in 6:
				var bx := 14 + (k % 3) * 20
				var bz := 20 if k < 3 else 52
				var b_lo := Vector3i(bx, 2, bz)
				var b_hi := Vector3i(bx + 9, 2, bz + 6)
				var fits := true
				for q: Vector3i in [b_lo, b_hi, Vector3i(b_lo.x, 2, b_hi.z), Vector3i(b_hi.x, 2, b_lo.z), (b_lo + b_hi) / 2]:
					var st := _stand_at(Vector3(a_origin + q))
					if st.x < 0 or st.y != a_origin.y + 2:
						fits = false
						break
				if not fits:
					continue
				reactor.sim.paint_box(b_lo, b_hi, thatch, true)
				boxes.append([b_lo, b_hi])
		arenas[rid] = {reactor = reactor, origin = a_origin, boxes = boxes, fixed = boxes.size(), kind = matter, room_id = rid}


func _spawn_occupants() -> void:
	occupants.clear()
	for o: Dictionary in layout.get("occupants", []):
		var sid := String(o.species)
		var resolved := monster_data.resolve_species(sid) if monster_data != null and monster_data.loaded else {}
		var ai := MonsterAI.new(world_seed, int(o.uid), resolved, monster_data)
		var cell: Vector3i = o.cell
		var attacks: Array = resolved.get("attacks", [])
		var a0: Dictionary = attacks[0] if not attacks.is_empty() else {}
		var rec := {
			id = String(o.id),
			uid = int(o.uid),
			species = sid,
			display_name = String(o.display_name),
			room_id = String(o.room_id),
			hoard = String(o.hoard),
			ai = ai,
			cell = Vector3(cell),
			home = Vector3(cell),
			yaw = float(o.yaw),
			alive = true,
			awake = false,
			hold_t = 0.0,
			windup_s = clampf(float(a0.get("windup_s", 0.5)), 0.35, 1.0),
			attack_t = -1.0,
			hurt_t = -1.0,
			corpse_t = -1.0,
			hurt_by_slot = -1,
			reach_m = clampf(float(a0.get("reach_m", 1.0)), 0.8, 1.4),
			radius = float(RADIUS_M.get(sid, 0.4)),
			arena = String(o.room_id) if arenas.has(String(o.room_id)) else "",
			events_seen = 0,
			ai_steps = 0,
			loot_rolled = false,
			mm_index = -1,
		}
		occupants.append(rec)


func _build_visuals(pal: MonsterPalette) -> void:
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.92
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var rb := MonsterRigBuilder.new(pal)
	var count_by: Dictionary = {}
	for rec: Dictionary in occupants:
		count_by[rec.species] = int(count_by.get(rec.species, 0)) + 1
	var species := count_by.keys()
	species.sort()
	for sid: Variant in species:
		var rig := rb.build(String(sid), 1 + world_seed % 7, &"none")
		if not bool(rig.get("ok", false)):
			continue
		_rig_height[String(sid)] = float(rig.get("height_m", 1.4))
		var mesh := _merged_rig_mesh(rig)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = int(count_by[sid])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Occupants_%s" % String(sid)
		mmi.multimesh = mm
		add_child(mmi)
		_species_mm[String(sid)] = mmi
	var idx_by: Dictionary = {}
	for rec: Dictionary in occupants:
		var i := int(idx_by.get(rec.species, 0))
		rec.mm_index = i
		idx_by[rec.species] = i + 1
	if not arenas.is_empty():
		var cube := BoxMesh.new()
		cube.size = Vector3.ONE * S
		var cm := StandardMaterial3D.new()
		cm.vertex_color_use_as_albedo = true
		cm.roughness = 0.95
		cube.material = cm
		var mm2 := MultiMesh.new()
		mm2.transform_format = MultiMesh.TRANSFORM_3D
		mm2.use_colors = true
		mm2.mesh = cube
		mm2.instance_count = 0
		_matter_mm = MultiMeshInstance3D.new()
		_matter_mm.name = "LairMatter"
		_matter_mm.multimesh = mm2
		add_child(_matter_mm)
	visuals_built = true
	_sync_visuals(0.0)
	_refresh_matter_visual()


## One mesh per species: every part of the posed rig baked into a body surface and a glow surface.
func _merged_rig_mesh(rig: Dictionary) -> ArrayMesh:
	var tmp := MonsterRigBuilder.spawn_rig(rig, null, _mat, _glow, true)
	if tmp == null:
		return null
	var body := SurfaceTool.new()
	var glow := SurfaceTool.new()
	var has_body := false
	var has_glow := false
	var stack: Array = [[tmp, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		var n := it[0] as Node3D
		var xf: Transform3D = it[1]
		for ch: Node in n.get_children():
			if not (ch is Node3D):
				continue
			var cxf: Transform3D = xf * (ch as Node3D).transform
			if ch is MeshInstance3D:
				var m := (ch as MeshInstance3D).mesh
				if m != null:
					for si in m.get_surface_count():
						if m.surface_get_name(si) == "glow":
							glow.append_from(m, si, cxf)
							has_glow = true
						else:
							body.append_from(m, si, cxf)
							has_body = true
			stack.append([ch, cxf])
	tmp.free()
	if not has_body:
		return null
	var out := body.commit()
	out.surface_set_material(out.get_surface_count() - 1, _mat)
	if has_glow:
		glow.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, _glow)
	return out


# ------------------------------------------------------------------ combat API (mirrors ValleyCombatEncounters)

func get_lock_on_candidates(_slot: int = 0, _lockable_only := true) -> Array:
	var out: Array = []
	for rec: Dictionary in occupants:
		var ai: MonsterAI = rec.ai
		var pos := cell_to_world(rec.cell)
		var h := float(_rig_height.get(rec.species, 1.2))
		var winding := float(rec.hold_t) > 0.0
		out.append({
			"id": String(rec.id),
			"encounter_id": String(rec.id),
			"pos": pos,
			"feet": pos,
			"point": pos + Vector3(0.0, h * 0.6, 0.0),
			"height": h,
			"valid": bool(rec.alive),
			"kind": String(rec.species),
			"name": String(rec.display_name),
			"hp": ai.hp,
			"max_hp": maxf(ai.max_hp, 1.0),
			"state": "windup" if winding else String(ai.state),
			"windup_frac": clampf(1.0 - float(rec.hold_t) / float(rec.windup_s), 0.0, 1.0) if winding else 0.0,
			"windup_sec": float(rec.windup_s),
			"heavy": false,
			"hostile": true,
			"aggro": bool(rec.awake),
			"node": null,
			"impact_material": String(IMPACT_MATERIAL.get(rec.species, "flesh")),
			"radius": float(rec.radius),
			"yaw": float(rec.yaw),
			"target_slot": ai.target_slot,
		})
	return out


func is_player_in_combat(slot: int = 0) -> bool:
	for rec: Dictionary in occupants:
		if bool(rec.alive) and bool(rec.awake) and (rec.ai as MonsterAI).target_slot == slot:
			return true
	return false


func alive_count() -> int:
	var n := 0
	for rec: Dictionary in occupants:
		if bool(rec.alive):
			n += 1
	return n


func find(id: String) -> Dictionary:
	for rec: Dictionary in occupants:
		if String(rec.id) == id:
			return rec
	return {}


## A player's melee blow (same arguments as ValleyCombatEncounters.apply_player_melee_hit).
func apply_player_melee_hit(_origin: Vector3, forward: Vector3, moveset: Dictionary, attacker_pos: Vector3, attacker_slot: int = 0) -> Dictionary:
	var fwd := Vector3(forward.x, 0.0, forward.z)
	fwd = fwd.normalized() if fwd.length_squared() > 1e-6 else Vector3(0.0, 0.0, -1.0)
	var reach := float(moveset.get("reach_total_m", float(moveset.get("reach_m", 1.0)) + 0.55))
	var cone_cos := cos(deg_to_rad(float(moveset.get("arc_deg", 120.0)) * 0.5))
	var want_id := String(moveset.get("target_id", ""))
	var best: Dictionary = {}
	var best_d := INF
	for rec: Dictionary in occupants:
		if not bool(rec.alive):
			continue
		var tp := cell_to_world(rec.cell)
		var to := Vector3(tp.x - attacker_pos.x, 0.0, tp.z - attacker_pos.z)
		var dist := to.length()
		if absf(tp.y - attacker_pos.y) > 1.8:
			continue
		if want_id != "":
			if String(rec.id) == want_id and dist <= reach + float(rec.radius) + 0.35:
				best = rec
				break
			continue
		if dist > reach + float(rec.radius):
			continue
		if dist > 0.25 and (to / dist).dot(fwd) < cone_cos:
			continue
		if dist < best_d:
			best_d = dist
			best = rec
	if best.is_empty():
		return {"hit": false, "target_id": "", "damage": 0.0, "hit_stop_ms": 0}
	var raw := float(moveset.get("base_damage", 18.0)) * float(moveset.get("dmg_mult", 1.0))
	return _damage_occupant(best, raw, _dtype_of(moveset), attacker_slot, fwd, int(moveset.get("hit_stop_ms", 60)), "melee")


func _damage_occupant(rec: Dictionary, raw: float, dtype: String, slot: int, dir: Vector3, hit_stop_ms: int, source: String) -> Dictionary:
	var ai: MonsterAI = rec.ai
	if not ai.actors_by_slot.has(slot):
		ai.set_actor_slot(slot, ai.cell_pos, 100.0)
	var dealt := ai.apply_damage_from_slot(slot, maxf(1.0, raw), dtype)
	rec.awake = true
	rec.hurt_by_slot = slot
	rec.hurt_t = 0.0
	rec.hold_t = 0.0                        # a solid blow interrupts the wind-up
	var defeated := false
	var loot: Dictionary = {}
	if ai.hp <= 0.0 and bool(rec.alive):
		defeated = true
		rec.alive = false
		rec.corpse_t = 0.0
		kills_by_slot[slot] = int(kills_by_slot.get(slot, 0)) + 1
		loot = _roll_loot(rec, slot)
	_hit_seq += 1
	var h := float(_rig_height.get(rec.species, 1.2))
	var res := {
		"hit": true,
		"hit_seq": _hit_seq,
		"target_id": String(rec.id),
		"target_name": String(rec.display_name),
		"target_kind": String(rec.species),
		"armor_type": "none",
		"damage": snappedf(dealt, 0.1),
		"raw_damage": snappedf(raw, 0.1),
		"damage_type": dtype,
		"hp": snappedf(ai.hp, 0.1),
		"max_hp": ai.max_hp,
		"blocked": false,
		"guard_broken": false,
		"staggered": false,
		"is_headshot": false,
		"defeated": defeated,
		"hit_stop_ms": hit_stop_ms,
		"spark_pos": cell_to_world(rec.cell) + Vector3(0.0, h * 0.6, 0.0),
		"impact_material": String(IMPACT_MATERIAL.get(rec.species, "flesh")),
		"loot_drop": loot,
		"source": source,
		"hit_dir": dir,
	}
	combat_hit.emit(res)
	if defeated and int(loot.get("roll_count", 0)) >= 0 and bool(loot.get("ok", false)):
		loot_rolled.emit(loot)
		notice.emit(_loot_text(rec, loot))
	return res


static func _dtype_of(mv: Dictionary) -> String:
	if mv.has("damage_type"):
		return String(mv["damage_type"])
	match String(mv.get("audio_family", "blade")):
		"blunt", "heavy_blunt", "mace", "hammer":
			return "crush"
		"polearm", "ranged", "spear":
			return "pierce"
	return "cut"


func _roll_loot(rec: Dictionary, slot: int) -> Dictionary:
	if bool(rec.loot_rolled):
		return {}
	rec.loot_rolled = true
	if crafting_data == null:
		crafting_data = CraftingData.new()
	var hoard := String(rec.hoard) if String(rec.hoard) != "" else "victims_pile"
	var r := LootRoller.roll_hoard(crafting_data, hoard, world_seed, 0x3B00 + int(rec.uid), "underdeep",
			"Hollowbone Barrow", 300, int(sim_time * 10.0), {
				"looter_id": 1001 + slot,
				"looter_name": "player %d" % slot,
				"found_place": "the Hollowbone Barrow",
			})
	var entry := {
		"ok": bool(r.get("ok", false)),
		"slot": slot,
		"occupant_id": String(rec.id),
		"species": String(rec.species),
		"hoard_id": hoard,
		"roll_count": int(r.get("roll_count", 0)),
		"coin_cp": int(r.get("coin_cp", 0)),
		"commodities": r.get("commodities", []),
		"items": r.get("items", []),
		"error": String(r.get("error", "")),
	}
	var lst: Array = loot_by_slot.get(slot, [])
	lst.append(entry)
	loot_by_slot[slot] = lst
	return entry


static func _loot_text(rec: Dictionary, loot: Dictionary) -> String:
	var bits: Array[String] = []
	for c: Dictionary in loot.get("commodities", []):
		var nm := String(c.get("id", "")).replace("_", " ")
		bits.append(("%d × %s" % [int(c.get("count", 1)), nm]) if int(c.get("count", 1)) > 1 else nm)
	for it: Variant in loot.get("items", []):
		if it is ItemModel:
			bits.append((it as ItemModel).display_name if (it as ItemModel).display_name != "" else String((it as ItemModel).base_id).replace("_", " "))
	if bits.is_empty():
		return "The %s falls. It carried nothing of worth." % String(rec.display_name).to_lower()
	return "The %s falls. You take: %s." % [String(rec.display_name).to_lower(), ", ".join(bits)]


# ------------------------------------------------------------------ tick

## Ticks the faction against `rows` = [{slot, actor: RigActor, untouchable: bool}] (the valley's player rows).
## `frozen` (hit-stop) holds every body for the frame. Returns {player_damage_applied, events}.
func tick_combat(dt: float, rows: Array, frozen := false) -> Dictionary:
	var out := {"player_damage_applied": 0.0, "events": []}
	if frozen or dt <= 0.0:
		_sync_visuals(0.0)
		return out
	sim_time += dt
	for rec: Dictionary in occupants:
		if float(rec.hold_t) > 0.0:
			rec.hold_t = maxf(0.0, float(rec.hold_t) - dt)
		if float(rec.attack_t) >= 0.0:
			rec.attack_t += dt
			if float(rec.attack_t) > 0.35:
				rec.attack_t = -1.0
		if float(rec.hurt_t) >= 0.0:
			rec.hurt_t += dt
			if float(rec.hurt_t) > 0.25:
				rec.hurt_t = -1.0
		if float(rec.corpse_t) >= 0.0:
			rec.corpse_t += dt
	_step_arenas(dt, rows)
	_ai_accum += dt
	var step := 1.0 / AI_HZ
	var guard := 0
	while _ai_accum >= step and guard < 3:
		_ai_accum -= step
		guard += 1
		_ai_step(rows, out)
	_matter_accum += dt
	if _matter_accum >= MATTER_REFRESH_S:
		_matter_accum = 0.0
		if _matter_dirty or _any_fire():
			_refresh_matter_visual()
	_sync_visuals(dt)
	return out


func _ai_step(rows: Array, out: Dictionary) -> void:
	var sensed_this_step := false
	for rec: Dictionary in occupants:
		if not bool(rec.alive):
			continue
		if float(rec.hold_t) > 0.0:
			continue
		var ai: MonsterAI = rec.ai
		var arena: Dictionary = arenas.get(String(rec.arena), {}) if String(rec.arena) != "" else {}
		var a_off := Vector3(arena.origin as Vector3i) if not arena.is_empty() else Vector3.ZERO
		# Who it can see: players within the wake radius (or whoever hurt it), within the leash.
		# MonsterAI measures reach centre to centre; it is shown the near surface of the player's body instead
		# (player capsule + this body's radius closer), so it closes to contact and strikes from there.
		var any := false
		var my_w := cell_to_world(rec.cell)
		var gap := (PLAYER_RADIUS_M + float(rec.radius)) / S
		for row: Dictionary in rows:
			var actor := row.get("actor") as RigActor
			var slot := int(row.get("slot", 0))
			if actor == null or not is_instance_valid(actor):
				continue
			var d := actor.global_position.distance_to(my_w)
			var noticed := d <= WAKE_M or (bool(rec.awake) and d <= LEASH_M) or int(rec.hurt_by_slot) == slot
			var active := noticed and not bool(row.get("untouchable", false)) and not actor.is_down()
			var pc := world_to_cell(actor.global_position)
			var flat := Vector3(pc.x - float(rec.cell.x), 0.0, pc.z - float(rec.cell.z))
			var surf := pc - flat.normalized() * minf(gap, flat.length()) if flat.length() > 0.01 else pc
			ai.set_actor_slot(slot, surf - a_off, maxf(actor.hp, 0.0), false, active)
			if active:
				any = true
		if not any:
			rec.awake = false
			continue
		rec.awake = true
		var before := Vector3(rec.cell)
		ai.cell_pos = before - a_off
		# The lair's matter is sensed at most once per AI step across the whole faction, and by each body at most
		# every REACTOR_EVERY-th of its steps: MonsterAI reads a 17-cell cube around itself each time it is given
		# the reactor (about 2 ms), so a step without it stays cheap and no frame carries two.
		var reactor: SimReactor = null
		rec.ai_steps = int(rec.ai_steps) + 1
		if not arena.is_empty() and not sensed_this_step and int(rec.ai_steps) >= REACTOR_EVERY:
			reactor = arena.get("reactor", null)
			rec.ai_steps = 0
			sensed_this_step = true
		var res := ai.step_tick(reactor)
		var wanted := ai.cell_pos + a_off
		rec.cell = _move_clamped(rec, before, wanted)
		ai.cell_pos = Vector3(rec.cell)        # MonsterAI keeps dungeon cells between steps
		_apply_venom(ai, rows)
		var st := String(res.get("state", "idle"))
		if st == "telegraph":
			rec.hold_t = float(rec.windup_s)    # the wind-up the player can read and answer
		# Face the quarry.
		if ai.target_slot >= 0 and ai.actors_by_slot.has(ai.target_slot):
			var tp: Vector3 = (ai.actors_by_slot[ai.target_slot] as Dictionary).pos
			tp += a_off
			var to := tp - Vector3(rec.cell)
			if Vector2(to.x, to.z).length() > 0.5:
				rec.yaw = atan2(to.x, to.z)
		_consume_events(rec, rows, out, reactor, a_off)


## MonsterAI walks straight at its quarry (the near surface of the player's body, so it stops at contact); here
## the step is kept on the walkable flood, sliding along walls by trying the step turned ±45° and ±90°.
func _move_clamped(_rec: Dictionary, from: Vector3, to: Vector3) -> Vector3:
	var delta := Vector3(to.x - from.x, 0.0, to.z - from.z)
	if delta.length() < 0.01:
		var s0 := _stand_at(from)
		return Vector3(from.x, float(s0.y), from.z) if s0.x >= 0 else from
	for ang: float in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
		var d := delta.rotated(Vector3.UP, ang)
		var cand := from + d
		var s := _stand_at(cand)
		if s.x >= 0 and _stand_at(Vector3(s) + Vector3(3, 0, 0)).x >= 0 and _stand_at(Vector3(s) - Vector3(3, 0, 0)).x >= 0 \
				and _stand_at(Vector3(s) + Vector3(0, 0, 3)).x >= 0 and _stand_at(Vector3(s) - Vector3(0, 0, 3)).x >= 0:
			return Vector3(cand.x, float(s.y), cand.z)
	return from


func _consume_events(rec: Dictionary, rows: Array, out: Dictionary, reactor: SimReactor, _a_off: Vector3) -> void:
	var ai: MonsterAI = rec.ai
	var log := ai.events_log
	var start := int(rec.events_seen)
	rec.events_seen = log.size()
	for i in range(start, log.size()):
		var ev: Dictionary = log[i]
		var kind := String(ev.get("kind", ""))
		var slot := int(ev.get("slot", -1))
		var row := _row_for(rows, slot)
		var actor := row.get("actor") as RigActor if not row.is_empty() else null
		match kind:
			"attack_hit":
				rec.attack_t = 0.0
				if actor != null and is_instance_valid(actor):
					var info := _blow(rec, actor, float(ev.get("dmg", 10.0)))
					(out.events as Array).append(info)
					out.player_damage_applied = float(out.player_damage_applied) + float(info.get("hp_lost", 0.0))
			"exploit_matter_web", "exploit_matter_torch_throw", "exploit_matter_fire_breath":
				_matter_dirty = true
				var me := ev.duplicate()
				me["species"] = String(rec.species)
				me["occupant_id"] = String(rec.id)
				me["blame_slot"] = ai.blame_slot
				me["room_id"] = String(rec.arena)
				if kind == "exploit_matter_web" and reactor != null:
					var tp: Vector3 = (ai.actors_by_slot.get(slot, {}) as Dictionary).get("pos", ai.cell_pos)
					var c := Vector3i(roundi(tp.x), roundi(tp.y), roundi(tp.z))
					var arena: Dictionary = arenas.get(String(rec.arena), {})
					if not arena.is_empty():
						var bx: Array = arena.boxes
						var box := [c - Vector3i(6, 0, 1), c + Vector3i(6, 5, 1)]
						if not bx.has(box):
							bx.append(box)
						while bx.size() > MAX_LAIR_BOXES + int(arena.get("fixed", 0)):
							bx.remove_at(int(arena.get("fixed", 0)))
				matter_events.append(me)
				if kind != "exploit_matter_web":
					heat_arena(String(rec.arena))
				if kind == "exploit_matter_web":
					_say("web", "Silk lashes about your legs. The spider is weaving you in.")
				elif kind == "exploit_matter_torch_throw":
					_say("torch", "A goblin flings its torch at your feet.")
			"web_snare":
				_say("snare", "You are caught fast in the web.")
			"fire_hazard_damage":
				var burn := float(ev.get("dmg", 6.0)) * FIRE_TICK_SCALE
				if actor != null and is_instance_valid(actor) and actor.vitals != null and not actor.is_down():
					actor.vitals.hp = maxf(1.0, actor.vitals.hp - burn)
					out.player_damage_applied = float(out.player_damage_applied) + burn
				_say("burn", "Fire licks at you from the burning straw.")
	# MonsterAI keeps a running log; trim it so a long fight does not grow it without bound.
	if log.size() > 256:
		log.clear()
		rec.events_seen = 0


## Spider venom: MonsterAI marks the bitten slot for 3 steps; each step costs 2 hp (never below 1: the fall to 0
## is the job of a real blow through receive_hit).
func _apply_venom(ai: MonsterAI, rows: Array) -> void:
	for row: Dictionary in rows:
		var slot := int(row.get("slot", 0))
		var deb: Dictionary = ai.debuffs_by_slot.get(slot, {})
		if int(deb.get("venom", 0)) <= 0:
			continue
		var actor := row.get("actor") as RigActor
		if actor != null and is_instance_valid(actor) and actor.vitals != null and not actor.is_down():
			actor.vitals.hp = maxf(1.0, actor.vitals.hp - 2.0)


func _blow(rec: Dictionary, target: RigActor, dmg: float) -> Dictionary:
	var at := cell_to_world(rec.cell)
	var tp := target.global_position
	var push := Vector3(tp.x - at.x, 0.0, tp.z - at.z)
	var dist := push.length()
	var h := float(_rig_height.get(rec.species, 1.2))
	var hit_pt := tp + Vector3(0.0, 1.1, 0.0)
	var base := {
		"attacker_id": String(rec.id), "attacker_name": String(rec.display_name), "species": String(rec.species),
		"hit_pos": hit_pt, "spark_pos": at + Vector3(0.0, h * 0.6, 0.0) + push.normalized() * 0.3 if dist > 0.01 else hit_pt,
	}
	if dist > float(rec.reach_m) + float(rec.radius) + PLAYER_RADIUS_M + 0.35:
		base["result"] = "missed"
		base["hp_lost"] = 0.0
		enemy_attack_resolved.emit(base)
		return base
	var info := {
		attacker = null, attacker_id = 0, target = target, target_id = target.actor_id, zone = &"torso", bone = &"",
		point = hit_pt, local_point = target.global_transform.affine_inverse() * hit_pt, zone_gap = 0.0, from = at,
		dir = push.normalized() if dist > 0.01 else Vector3.FORWARD, push = push,
		swing = &"thrust", heavy = false, family = &"fist", kind = &"swing", style = &"simple", stance = &"guard",
		from_back = false, damage = dmg, dtype = "pierce" if String(rec.species) == "giant_spider" else "cut",
		knock = 0.9, guard_break = false, poise = 12.0, riposte = false, clip_t = 0.0,
		attack_id = "%s_strike" % String(rec.species), attacker_name = String(rec.display_name),
	}
	var hp_before := target.hp
	var result := target.receive_hit(info)
	base["result"] = String(result)
	base["hp_lost"] = maxf(0.0, hp_before - target.hp)
	base["damage"] = dmg
	if result == &"parried":
		rec.hold_t = 0.9                       # a parried monster reels
	enemy_attack_resolved.emit(base)
	return base


static func _row_for(rows: Array, slot: int) -> Dictionary:
	for r: Dictionary in rows:
		if int(r.get("slot", -1)) == slot:
			return r
	return {}


func _say(kind: String, text: String) -> void:
	if sim_time < float(_notice_cool.get(kind, -1.0)):
		return
	_notice_cool[kind] = sim_time + 6.0
	notice.emit(text)


# ------------------------------------------------------------------ MatterSim arenas

## A lair's matter only changes by itself while it is hot (a torch, a breath, a fire): silk and straw lie still.
## So an arena is stepped for HOT_HOLD_S after a heat event, and for as long as anything in it burns; the rest
## of the time it costs nothing.
func _step_arenas(dt: float, rows: Array) -> void:
	for rid: Variant in arenas.keys():
		var a: Dictionary = arenas[rid]
		var reactor: SimReactor = a.reactor
		if reactor == null or reactor.sim == null:
			continue
		var hot_t := float(a.get("hot_t", 0.0))
		if hot_t <= 0.0 and not _arena_burning(a):
			continue
		a["hot_t"] = maxf(0.0, hot_t - dt)
		var focus := {}
		for row: Dictionary in rows:
			var actor := row.get("actor") as RigActor
			if actor == null or not is_instance_valid(actor):
				continue
			focus[int(row.get("slot", 0))] = world_to_cell(actor.global_position) - Vector3(a.origin as Vector3i)
		reactor.set_focus_slots(focus, 40.0)
		reactor.sim.step(dt)


## Marks `room_id`'s arena hot (stepped) for the next HOT_HOLD_S seconds.
func heat_arena(room_id: String) -> void:
	var a: Dictionary = arenas.get(room_id, {})
	if not a.is_empty():
		a["hot_t"] = HOT_HOLD_S
		_matter_dirty = true


## Cells of `mat_name` inside the lair boxes of `room_id` (the gate counts these; cheap, no full-arena scan).
func count_matter(room_id: String, mat_name: String) -> int:
	var a: Dictionary = arenas.get(room_id, {})
	if a.is_empty():
		return 0
	var reactor: SimReactor = a.reactor
	var id := reactor.mid(mat_name)
	var n := 0
	for c: Vector3i in _box_cells(a):
		if reactor.sim.get_cell(c) == id:
			n += 1
	return n


## Cells in `room_id`'s arena whose last writer was `blame_slot` (MatterSim's blame channel).
func blame_cells(room_id: String, blame_slot: int) -> int:
	var a: Dictionary = arenas.get(room_id, {})
	if a.is_empty():
		return 0
	return (a.reactor as SimReactor).blame_cells_for(blame_slot)


func _box_cells(a: Dictionary) -> Array[Vector3i]:
	var key := str(a.boxes)
	if String(a.get("cells_key", "")) == key:
		return a.cells_cache
	var seen := {}
	var out: Array[Vector3i] = []
	for b: Array in a.boxes:
		var lo: Vector3i = (b[0] as Vector3i) - Vector3i(2, 0, 2)
		var hi: Vector3i = (b[1] as Vector3i) + Vector3i(2, 4, 2)
		for y in range(maxi(0, lo.y), mini(ARENA_SIZE.y, hi.y + 1)):
			for z in range(maxi(0, lo.z), mini(ARENA_SIZE.z, hi.z + 1)):
				for x in range(maxi(0, lo.x), mini(ARENA_SIZE.x, hi.x + 1)):
					var c := Vector3i(x, y, z)
					if not seen.has(c):
						seen[c] = true
						out.append(c)
	a["cells_key"] = key
	a["cells_cache"] = out
	return out


func _arena_burning(a: Dictionary) -> bool:
	return bool(a.get("burning", false))


func _any_fire() -> bool:
	for rid: Variant in arenas.keys():
		if _arena_burning(arenas[rid]):
			return true
	return false


func _refresh_matter_visual() -> void:
	_matter_dirty = false
	var xfs: Array[Transform3D] = []
	var cols: Array[Color] = []
	for rid: Variant in arenas.keys():
		var a: Dictionary = arenas[rid]
		var reactor: SimReactor = a.reactor
		var ids := {}
		for nm: String in MATTER_COLORS:
			var m := reactor.mid(nm)
			if m > 0:
				ids[m] = nm
		var fire_id := reactor.mid("fire")
		var burning := false
		var a_origin := Vector3(a.origin as Vector3i)
		for c: Vector3i in _box_cells(a):
			var m := reactor.sim.get_cell(c)
			if not ids.has(m):
				continue
			if m == fire_id:
				burning = true
			if _matter_mm != null:
				xfs.append(Transform3D(Basis.IDENTITY, (a_origin + Vector3(c) + Vector3(0.5, 0.5, 0.5) + local_off) * S))
				cols.append(MATTER_COLORS[String(ids[m])])
		a["burning"] = burning
	if _matter_mm == null or _matter_mm.multimesh == null:
		return
	var mm := _matter_mm.multimesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i])


# ------------------------------------------------------------------ visuals

func _sync_visuals(_dt: float) -> void:
	if not visuals_built:
		return
	for rec: Dictionary in occupants:
		var mmi: MultiMeshInstance3D = _species_mm.get(rec.species, null)
		if mmi == null or int(rec.mm_index) < 0:
			continue
		var pos := (Vector3(rec.cell) + local_off) * S
		var basis := Basis(Vector3.UP, float(rec.yaw))
		if not bool(rec.alive):
			var t := float(rec.corpse_t)
			if t > CORPSE_S:
				mmi.multimesh.set_instance_transform(int(rec.mm_index), Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), pos))
				continue
			var fall := clampf(t / 0.45, 0.0, 1.0)
			basis = basis * Basis(Vector3.RIGHT, -fall * PI * 0.5)
			pos.y -= clampf((t - 4.0) / 2.0, 0.0, 1.0) * 0.5
		else:
			var phase := sim_time * 2.4 + float(rec.uid) * 1.7
			pos.y += absf(sin(phase)) * 0.025 if bool(rec.awake) else sin(phase * 0.4) * 0.008
			var fwd := Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
			if float(rec.hold_t) > 0.0:
				var k := 1.0 - float(rec.hold_t) / float(rec.windup_s)
				basis = basis * Basis(Vector3.RIGHT, -0.28 * k)       # rears back: the tell
				pos -= fwd * 0.08 * k
			elif float(rec.attack_t) >= 0.0:
				var k2 := sin(clampf(float(rec.attack_t) / 0.35, 0.0, 1.0) * PI)
				basis = basis * Basis(Vector3.RIGHT, 0.22 * k2)
				pos += fwd * 0.22 * k2
			if float(rec.hurt_t) >= 0.0:
				pos -= fwd * 0.06 * sin(clampf(float(rec.hurt_t) / 0.25, 0.0, 1.0) * PI)
		mmi.multimesh.set_instance_transform(int(rec.mm_index), Transform3D(basis, pos))


func prepare_for_teardown() -> void:
	for rid: Variant in arenas.keys():
		var a: Dictionary = arenas[rid]
		a.reactor = null
	arenas.clear()
	occupants.clear()
