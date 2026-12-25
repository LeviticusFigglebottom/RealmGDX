class_name VaultCrypt
extends Node
## Cloud DB, spec ledger P43: who keeps the crypt under the Sunken Vault's chapel (docs/cloud/db/VAULT.md). A third
## DungeonBestiary beside the hall's bones and the gaol's lodgers: an ice wight among the sarcophagi and a storm eel in the
## flooded south aisle (VaultColdBestiary has what they do). Down the stair behind the north pews; a line on the stair and one
## at the water's edge say what is ahead before either has moved.

const ROOMS := {
	&"crypt": {lo = Vector3i(212, DungeonChapel.UY, 36), hi = Vector3i(262, DungeonChapel.UY, 64), floor_y = DungeonChapel.UY, kind = "hero_room"},
	&"pool": {lo = DungeonChapel.POOL.lo, hi = DungeonChapel.POOL.hi, floor_y = DungeonChapel.UY - 3, kind = "side_room"},
}
const ROSTER: Array = [
	{species = VaultColdBestiary.WIGHT, count = [1, 1], where = "hero_room", matter = ""},
	{species = VaultColdBestiary.EEL, count = [1, 1], where = "side_room", matter = ""},
]
const STAIR_FOOT := Vector3i(345, DungeonChapel.UY, 36)      # where the stair behind the pews comes down
const EDGE_M := 1.8                                          # so near the water, it is told of (once a visit)

var bestiary: VaultColdBestiary = null
var summary: Dictionary = {}
var _fight: VaultFight = null
var _off := Vector3.ZERO


## Mounts them under `p_fight` once its lodgers stand; null when the vault has no water or no floor there.
static func mount(p_fight: VaultFight, vault_seed: int, build_visuals: bool) -> VaultCrypt:
	var n := VaultCrypt.new()
	n.name = "VaultCrypt"
	n._fight = p_fight
	p_fight.add_child(n)
	if not n._setup(vault_seed, build_visuals):
		n.queue_free()
		return null
	return n


func _setup(vault_seed: int, build_visuals: bool) -> bool:
	var b: DungeonBuilder = _fight.dungeon.get(&"builder")
	var cfg: DungeonSceneConfig = _fight.dungeon.call(&"_ensure_scene_config")
	if b == null or cfg == null or not is_equal_approx(cfg.voxel_scale, DungeonBestiary.S):
		return false
	_off = cfg.voxel_offset
	var reach := VaultFight._hall_reach(b, DungeonChapel.CRYPT.lo, Vector3i(DungeonChapel.CRYPT.hi.x, DungeonChapel.CRYPT.hi.y, DungeonChapel.CRYPT.hi.z - 1))
	bestiary = VaultColdBestiary.new()
	bestiary.pool_of = {builder = b, lo = DungeonChapel.POOL.lo - Vector3i(0, 3, 0), hi = DungeonChapel.POOL.hi}
	add_child(bestiary)
	summary = bestiary.setup({"volume": b.volume, "origin": Vector3i.ZERO, "entrance_pos": STAIR_FOOT, "rooms": ROOMS}, reach,
		vault_seed, _fight.dungeon.global_position, _off, build_visuals, ROSTER)
	summary["water_cells"] = bestiary.wet.size()
	var eel := bestiary.the(VaultColdBestiary.EEL)
	if bestiary.occupants.size() != 2 or bestiary.wet.is_empty() or not bestiary.lay_in_water(eel):
		return false
	eel["wake_m"] = VaultColdBestiary.EEL_M
	bestiary.the(VaultColdBestiary.WIGHT)["wake_m"] = 5.5          # (not from the stair, where the line is told: 6.0 m reached its lower steps)
	bestiary.cold_drawn.connect(func(r: Dictionary) -> void:
		_say("wight_draws")
		_glow(r, Color(0.55, 0.85, 1.0), 1.3))
	bestiary.storm_drawn.connect(func(r: Dictionary) -> void:
		_say("eel_gathers")
		_glow(r, Color(0.65, 0.75, 1.0), 0.15))
	bestiary.storm_let_go.connect(_on_storm)
	bestiary.eel_caught.connect(func(_r: Dictionary) -> void: _say("eel_caught"))
	return true


func _say(key: String) -> void:
	if _fight.lodgers != null:
		_fight.lodgers.tell_once(key)


func _on_storm(rec: Dictionary, struck: Array) -> void:
	_glow(rec, Color(0.8, 0.9, 1.0), 0.15, 0.25, 8.0)
	if struck.has(VaultColdBestiary.WIGHT):
		_say("eel_strikes_wight")
	elif struck.has("hero"):
		_say("eel_strikes")


## One frame of them. `rows`: VaultFight.rows().
func tick(dt: float, rows: Array, frozen: bool) -> void:
	bestiary.tick_combat(0.0 if frozen else dt, rows, frozen)
	if frozen:
		return
	for r: Dictionary in rows:
		var c := bestiary.world_to_cell((r.actor as Node3D).global_position)
		var lo: Vector3i = DungeonChapel.CRYPT.lo
		var hi: Vector3i = DungeonChapel.CRYPT.hi
		if c.y > float(DungeonBuilder.FY) - 6.0 or c.x < lo.x or c.x > hi.x or c.z < lo.z - 2 or c.z > hi.z:
			continue
		_say("crypt_clue")
		if c.y < 14.0 and Vector2(c.x - clampf(c.x, DungeonChapel.POOL.lo.x, DungeonChapel.POOL.hi.x), c.z - clampf(c.z, DungeonChapel.POOL.lo.z, DungeonChapel.POOL.hi.z)).length() * DungeonBestiary.S <= EDGE_M:
			_say("eel_clue")


## The tell, lit: cold gathers at its breast, the water glows from below. [NEEDS PC GPU REVIEW] its look.
func _glow(rec: Dictionary, col: Color, up: float, takes_s := -1.0, bright := 3.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var l := OmniLight3D.new()
	l.light_color = col
	l.omni_range = 3.5
	l.light_energy = 0.0
	add_child(l)
	l.global_position = bestiary.cell_to_world(rec.cell as Vector3) + Vector3(0.0, up, 0.0)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", bright, maxf(0.05, takes_s if takes_s > 0.0 else float(rec.hold_t)))
	tw.tween_property(l, "light_energy", 0.0, 0.3)
	tw.tween_callback(l.queue_free)
