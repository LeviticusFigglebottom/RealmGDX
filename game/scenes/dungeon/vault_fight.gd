class_name VaultFight
extends Node
## Lane scenes: the Sunken Vault's skeletons (docs/prod/scenes/DUNGEON_FIGHT.md), first part: the foes and the
## warned rise. Two or three skeletons (RealmRng, keyed by the vault seed) lie as bones in the hall, 3 to 7.5 m from
## the reliquary altar. When the first seal is set they stir for DungeonBestiary.STIR_S with a rattle of bones (the
## warning), then stand, never within 3 m of the hero. They use the barrow's bestiary unchanged: its brains, its
## EncounterTuning numbers, its bodies. No number of the fight is written here.
##
## Not yet: the hero's swing against them goes through DungeonFight (the next step, agreed with combat-feel), so
## the dungeon mounts this only when asked (`Dungeon.mount_vault_fight`, the frame tools); players do not meet it.
## One per vault; `rows` carries one entry per joined player slot.

const ROSTER: Array = [{species = "skeleton", count = [2, 3], where = "hero_room", matter = ""}]
const RING_MAX_VOX := 120              # the bones lie within 7.5 m of the altar (and 3 m out: the plan's entrance rule)
const HERO_CLEAR_M := 3.0              # none stands within this of a hero when they rise
const HEADROOM_VOX := 28               # a stand cell has this much air above it (1.75 m)
const DOWNED_S := 3.0                  # a downed hero stands again at the altar after this (the vault's revive)
const RATTLE := &"bone_rattle"

var dungeon: Node3D = null
var bestiary: DungeonBestiary = null
var seal_set := false                  # the first seal is in: the bones are (or will be) woken
var woken := false
var summary: Dictionary = {}
var _reach: Dictionary = {}
var _downed_t: Dictionary = {}         # slot -> seconds down


## Builds the bones on the vault's hall. `dungeon` is the Sunken Vault scene (dungeon.gd).
func setup(p_dungeon: Node3D, vault_seed: int, build_visuals: bool) -> Dictionary:
	dungeon = p_dungeon
	name = "VaultFight"
	var b: DungeonBuilder = dungeon.get(&"builder")
	var cfg: DungeonSceneConfig = dungeon.call(&"_ensure_scene_config")
	if b == null or cfg == null or not is_equal_approx(cfg.voxel_scale, DungeonBestiary.S):
		return {"ok": false, "error": "no_vault_volume"}
	var altar_v := _to_voxel(dungeon.call(&"get_reliquary_altar_position") as Vector3, cfg)
	var lo: Vector3i = DungeonBuilder.HALL.lo
	var hi: Vector3i = DungeonBuilder.HALL.hi
	_reach = _hall_reach(b, lo, hi)
	var c := Vector3i(roundi(altar_v.x), DungeonBuilder.FY, roundi(altar_v.z))
	var room_lo := Vector3i(maxi(lo.x, c.x - RING_MAX_VOX), lo.y, maxi(lo.z, c.z - RING_MAX_VOX))
	var room_hi := Vector3i(mini(hi.x, c.x + RING_MAX_VOX), hi.y, mini(hi.z, c.z + RING_MAX_VOX))
	var built := {"volume": b.volume, "origin": Vector3i.ZERO, "entrance_pos": c,
		"rooms": {&"hall": {"lo": room_lo, "hi": room_hi, "floor_y": DungeonBuilder.FY, "kind": "hero_room"}}}
	bestiary = DungeonBestiary.new()
	add_child(bestiary)
	summary = bestiary.setup(built, _reach, vault_seed, dungeon.global_position, cfg.voxel_offset, build_visuals, ROSTER)
	summary["dormant"] = bestiary.lie_dormant()
	summary["reach_cells"] = _reach.size()
	bestiary.stirring.connect(_on_stirring)
	var rb: Variant = dungeon.get(&"reliquary_bridge")
	if rb is DungeonReliquaryBridge:
		(rb as DungeonReliquaryBridge).mechanism_updated.connect(_on_mechanism)
		(rb as DungeonReliquaryBridge).panel_closed.connect(func(_s: int) -> void: _wake_if_due())
	summary["ok"] = bestiary.occupants.size() > 0
	return summary


static func _to_voxel(w: Vector3, cfg: DungeonSceneConfig) -> Vector3:
	return w / cfg.voxel_scale - cfg.voxel_offset


## Stand cells of the hall floor (volume-local): solid below, HEADROOM_VOX of air above (sampled every 4).
static func _hall_reach(b: DungeonBuilder, lo: Vector3i, hi: Vector3i) -> Dictionary:
	var out := {}
	for z in range(lo.z, hi.z + 1):
		for x in range(lo.x, hi.x + 1):
			for y in range(lo.y - 4, lo.y + 12):
				if not b.solid(x, y - 1, z) or b.solid(x, y, z):
					continue
				var clear := true
				for dy in range(4, HEADROOM_VOX + 1, 4):
					if b.solid(x, y + dy, z):
						clear = false
						break
				if clear:
					out[Vector3i(x, y, z)] = true
				break
	return out


func _on_mechanism(_id: String, res: Dictionary) -> void:
	if seal_set or not bool(res.get("ok", true)):
		return
	var rb: DungeonReliquaryBridge = dungeon.get(&"reliquary_bridge")
	if int(rb.get_puzzle_progress().get("locks_engaged", 0)) <= 0:
		return
	seal_set = true
	_wake_if_due()


## Wakes the bones once the first seal is in and no panel hides the hall (the warning has to be seen).
func _wake_if_due() -> void:
	if not seal_set or woken or bestiary == null:
		return
	if bool(dungeon.call(&"is_reliquary_open")):
		return
	woken = true
	_clear_of_heroes()
	bestiary.wake_dormant()


## Bones lying within HERO_CLEAR_M of a hero move to the nearest stand cell clear of every hero before they stir.
func _clear_of_heroes() -> void:
	var heroes: Array[Vector3] = []
	for r: Dictionary in rows():
		heroes.append((r.actor as Node3D).global_position)
	var cells: Array = _reach.keys()
	for rec: Dictionary in bestiary.occupants:
		if not bool(rec.get("dormant", false)):
			continue
		if _clear(bestiary.cell_to_world(rec.cell as Vector3), heroes):
			continue
		var best := Vector3i(-1, -1, -1)
		var bd := INF
		for p_v: Variant in cells:
			var p: Vector3i = p_v
			var d := Vector3(p).distance_to(rec.cell as Vector3)
			if d < bd and DungeonOccupants._has_clearance(_reach, p) and _clear(bestiary.cell_to_world(Vector3(p)), heroes):
				bd = d
				best = p
		if best.x >= 0:
			rec.cell = Vector3(best)
			rec.home = Vector3(best)


static func _clear(at: Vector3, heroes: Array[Vector3]) -> bool:
	for h: Vector3 in heroes:
		if Vector2(at.x - h.x, at.z - h.z).length() < HERO_CLEAR_M:
			return false
	return true


func _on_stirring(_id: String, at: Vector3) -> void:
	var au: Variant = dungeon.get(&"_audio")
	if au is DungeonAudio and (au as DungeonAudio).has(RATTLE):
		(au as DungeonAudio).play(RATTLE, at, 2.0, 24.0, 0.15)


## The players in the vault: one row per joined slot (the vault has its hero for its local slot today).
func rows() -> Array:
	var out: Array = []
	var hero: Variant = dungeon.get(&"vault_hero")
	if hero is RigActor and is_instance_valid(hero):
		var sl := int(dungeon.get(&"local_slot"))
		out.append({"slot": sl, "actor": hero, "untouchable": _downed_t.has(sl)})
	return out


func _process(dt: float) -> void:
	if bestiary == null or dungeon == null:
		return
	var frozen := bool(dungeon.call(&"is_reliquary_open")) or bool(dungeon.call(&"is_hazards_panel_open")) \
		or bool(dungeon.call(&"is_alchemy_alcove_open"))
	var rs := rows()
	bestiary.tick_combat(0.0 if frozen else dt, rs, frozen)
	if frozen:
		return
	for r: Dictionary in rs:
		var a: RigActor = r.actor
		var sl := int(r.slot)
		if a.is_down():
			_downed_t[sl] = float(_downed_t.get(sl, 0.0)) + dt
			if float(_downed_t[sl]) >= DOWNED_S:
				var at: Vector3 = dungeon.call(&"get_reliquary_altar_position")
				a.revive(at + Vector3(0.0, 0.05, 1.2), 0.0)
				_downed_t.erase(sl)
		elif _downed_t.has(sl):
			_downed_t.erase(sl)


## Tools and tests: the state in one line.
func state() -> Dictionary:
	var up := 0
	var lying := 0
	for rec: Dictionary in bestiary.occupants:
		if bool(rec.alive):
			up += 1
		elif bool(rec.get("dormant", false)):
			lying += 1
	return {"skeletons": bestiary.occupants.size(), "up": up, "dormant": lying, "seal_set": seal_set, "woken": woken}
