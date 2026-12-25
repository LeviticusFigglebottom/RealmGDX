class_name VaultBestiary
extends DungeonBestiary
## Cloud DB, spec ledger P41: the Sunken Vault's lodgers with one thing the barrow's bestiary has no body for: a breath of
## fire that is drawn, seen and answered. MonsterAI has a breath of its own (exploit_matter_fire_breath) that comes with no
## warning; a body here does not use it. Instead, at BREATH_M from its quarry, it draws breath for as long as its `breath`
## attack says (data/monsters/archetypes.json windup_s), at the place where he stood when it began, and lets go: SimReactor
## .drake_fire_breath along the line, in the room's own matter arena. What burns then burns by MatterSim: the straw
## catches, the fire goes on through it by itself, hurts whoever stands in it (MonsterAI's fire hazard for the hero,
## DungeonBestiary._burn_in_arena for the bodies, the breather too: nothing in its hide is proof against heat).
##
## Its health, blow and pace: data/combat/encounter_tuning.json encounters.vault.species.

signal breath_drawn(rec: Dictionary)
signal breathed(rec: Dictionary, from: Vector3, to: Vector3)
signal burn_told(text: String)

const BREATH := "breath"
const ANGER_HOOK := "ignites_when_angered"
const BREATH_M := Vector2(1.4, 4.5)      # nearer it bites; farther it comes on (an indoor breath, not a dragon's fourteen metres)
const COOL_S := 5.0                      # from one breath to the next
const PUFFS := 3                         # places along the line that take the heat
const PUFF_CELLS := 5.0                  # and how wide each is
const PUFF_DEG := 820.0                  # as hot as MonsterAI's own
const CONE_DEG := 40.0                   # who has stepped out of this line is not touched
const PAST_VOX := 6.0                    # the flame goes a little past the place it was aimed at

const STREW := Vector2i(9, 6)            # a swathe of straw, in voxels less one: laid edge to edge, so a fire can walk
const STREW_MAX := 14
const STREW_PCT := 80                    # of the places it would fit

static var fault := ""                   # planted fault (tests/test_vault_fire.gd): "cold" breathes without heat


static func breathes(rec: Dictionary) -> bool:
	return bool(rec.get("breathes", false))


func _apply_tuning(rec: Dictionary, ai: MonsterAI) -> void:
	super._apply_tuning(rec, ai)
	var t: Dictionary = (EncounterTuning.encounter("vault").get("species", {}) as Dictionary).get(String(rec.species), {})
	if t.is_empty():
		return
	rec.windup_s = maxf(float(t.get("windup_s", rec.windup_s)), CombatProfiles.telegraph_min_sec())
	rec.recover_s = float(t.get("recover_s", rec.recover_s))
	rec.reel_s = float(t.get("reel_s", rec.reel_s))
	rec.max_poise = float(t.get("poise", rec.max_poise))
	rec.poise = rec.max_poise
	rec.pace = maxf(0.1, float(t.get("pace_mps", AI_WALK_MPS)) / AI_WALK_MPS)
	ai.max_hp = float(t.get("hp", ai.max_hp))
	ai.hp = ai.max_hp
	var sd: Dictionary = ai.species_data.duplicate()
	var st: Dictionary = (sd.get("stats", {}) as Dictionary).duplicate()
	st["damage"] = float(t.get("damage", st.get("damage", 10.0)))
	sd["stats"] = st
	if bool(t.get("breathes", false)) and not _attack(sd, BREATH).is_empty():
		rec["breathes"] = true
		sd["hooks"] = (sd.get("hooks", []) as Array).filter(func(h: Variant) -> bool:
			return not (h is Dictionary) or String((h as Dictionary).get("kind", "")) != ANGER_HOOK)
	ai.species_data = sd


## The nest: the barrow's rule lays three pallets, each by itself; here straw is strewn between them, edge to edge, over
## what floor is free, so that a fire has somewhere to go (and the drake lies in the middle of it).
func _build_arenas(built: Dictionary, pal: MonsterPalette) -> void:
	super._build_arenas(built, pal)
	for rid: String in arenas:
		var a: Dictionary = arenas[rid]
		if String(a.kind) != "warren_bedding":
			continue
		var reactor: SimReactor = a.reactor
		var o: Vector3i = a.origin
		var thatch := reactor.mid("thatch")
		var boxes: Array = a.boxes
		reactor.sim.set_op_blame(0)
		var n := 0
		for sz in range(2, ARENA_SIZE.z - STREW.y - 2, STREW.y + 1):
			for sx in range(2, ARENA_SIZE.x - STREW.x - 2, STREW.x + 1):
				var lo := Vector3i(sx, 2, sz)
				var hi := lo + Vector3i(STREW.x, 0, STREW.y)
				if boxes.size() >= STREW_MAX or not _floor_free(o, lo, hi) \
						or RealmRng.draw_int_range(world_seed, DungeonOccupants.FACTION_ENTITY, RealmRng.STREAM_MON_SPAWN, 7300, n, 0, 99) >= STREW_PCT:
					n += 1
					continue
				n += 1
				reactor.sim.paint_box(lo, hi, thatch, true)
				boxes.append([lo, hi])
		a["fixed"] = boxes.size()


## Whether every third cell of a swathe is floor at the arena's own level.
func _floor_free(origin: Vector3i, lo: Vector3i, hi: Vector3i) -> bool:
	for z in range(lo.z, hi.z + 1, 3):
		for x in range(lo.x, hi.x + 1, 3):
			var st := _stand_at(Vector3(origin + Vector3i(x, 2, z)))
			if st.x < 0 or st.y != origin.y + 2:
				return false
	return true


## Its numbers are its own whatever its size.
func _apply_age(rec: Dictionary, ai: MonsterAI) -> void:
	if not breathes(rec):
		super._apply_age(rec, ai)


func _begin_special(rec: Dictionary, rows: Array) -> bool:
	if not breathes(rec):
		return super._begin_special(rec, rows)
	var q := _nearest_quarry(rec, rows)
	if q.is_empty() or sim_time < float(rec.get("breath_cool_t", 0.0)) or float(q.dist) < BREATH_M.x or float(q.dist) > BREATH_M.y:
		return false
	var at := (q.actor as RigActor).global_position
	_face(rec, at)
	rec["breath_at"] = at
	rec["breath_yaw"] = float(rec.yaw)
	rec.special = BREATH
	rec.special_slot = int(q.slot)
	rec.hold_t = _cur_windup(rec)
	rec.windup_at = sim_time
	rec["breath_cool_t"] = sim_time + float(rec.hold_t) + COOL_S
	breath_drawn.emit(rec)
	return true


func _resolve_special(rec: Dictionary, rows: Array, out: Dictionary) -> void:
	if String(rec.special) != BREATH:
		super._resolve_special(rec, rows, out)
		return
	var slot := int(rec.special_slot)
	var ai: MonsterAI = rec.ai
	var atk := _attack(ai.species_data, BREATH)
	rec.special = ""
	rec.special_slot = -1
	rec.attack_t = 0.0
	var from := Vector3(rec.cell)
	var flat := world_to_cell(rec.breath_at as Vector3) - from
	flat.y = 0.0
	var far := minf(flat.length() + PAST_VOX, BREATH_M.y / S)
	var dir := flat.normalized() if flat.length() > 0.01 else Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
	breathed.emit(rec, cell_to_world(from) + Vector3(0.0, _height_of(rec) * 0.8, 0.0), cell_to_world(from + dir * far) + Vector3(0.0, 0.2, 0.0))
	_heat_line(rec, from, dir, far)
	var row := _row_for(rows, slot)
	var actor := row.get("actor") as RigActor if not row.is_empty() else null
	if actor == null or not is_instance_valid(actor) or actor.is_down() or bool(row.get("untouchable", false)):
		return
	rec["blow_cone_deg"] = CONE_DEG            # the line it was drawn at stands: a step aside is the answer
	rec["blow_yaw"] = float(rec.breath_yaw)
	rec["blow_reach_add_m"] = maxf(0.0, far * S - float(rec.reach_m))
	var info := _blow(rec, actor, float((ai.species_data.get("stats", {}) as Dictionary).get("damage", 10.0)) * float(atk.get("damage_mult", 1.0)))
	for k: String in ["blow_cone_deg", "blow_yaw", "blow_reach_add_m"]:
		rec.erase(k)
	info["attack"] = BREATH
	(out.events as Array).append(info)
	out.player_damage_applied = float(out.player_damage_applied) + float(info.get("hp_lost", 0.0))


## The heat of one breath in the room's matter; {} arena: a breath in a room with nothing to burn.
func _heat_line(rec: Dictionary, from: Vector3, dir: Vector3, far: float) -> void:
	var a: Dictionary = arenas.get(String(rec.arena), {}) if String(rec.arena) != "" else {}
	if a.is_empty() or fault == "cold":
		return
	var reactor: SimReactor = a.reactor
	var blame := (rec.ai as MonsterAI).blame_slot
	var last := Vector3.INF
	for i in PUFFS:
		var c := from + dir * maxf(BREATH_M.x * 0.7 / S, far * float(i + 1) / float(PUFFS)) - Vector3(a.origin as Vector3i)
		c.y = 3.0
		if c.x < 1.0 or c.z < 1.0 or c.x > ARENA_SIZE.x - 2 or c.z > ARENA_SIZE.z - 2:
			continue
		reactor.drake_fire_breath(c, PUFF_CELLS, PUFF_DEG, blame)
		last = c
	if not last.is_finite():
		return
	a["focus_pt"] = last                       # it burns on where the breath fell, he being near or not
	a["lit_by_slot"] = -1
	heat_arena(String(rec.arena))
	matter_events.append({"kind": "fire_breath", "species": String(rec.species), "occupant_id": String(rec.id), "blame_slot": blame, "room_id": String(rec.arena)})


func _say(kind: String, text: String) -> void:
	super._say(kind, text)
	if kind in ["burn", "burned"]:
		burn_told.emit(text)
