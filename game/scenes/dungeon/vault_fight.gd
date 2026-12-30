class_name VaultFight
extends Node
## Lane scenes: the Sunken Vault's skeletons (docs/prod/scenes/DUNGEON_FIGHT.md), first part: the foes and the
## warned rise. Two or three skeletons (RealmRng, keyed by the vault seed) lie as bones in the hall, 3 to 7.5 m from
## the reliquary altar. When the first seal is set they stir for DungeonBestiary.STIR_S with a rattle of bones (the
## warning), then stand, never within 3 m of the hero. They use the barrow's bestiary unchanged: its brains, its
## EncounterTuning numbers, its bodies. No number of the fight is written here.
##
## The hero's swing reaches them through DungeonFight (combat/dungeon_fight.gd, the valley's swing moved out
## unchanged): this node is its host for the vault and points the hero's RigActor.strike_host at it. The vault owns
## no number of the fight; combat-feel owns the profiles. The dungeon mounts this with the hero in a player's
## session (`Dungeon._mount_hero`); the frame tools and tests ask for it (`Dungeon.mount_vault_fight`).
## One per vault; `rows` carries one entry per joined player slot.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const ValleyDefeatT := preload("res://scenes/valley/valley_defeat.gd")
const ROSTER: Array = [{species = "skeleton", count = [2, 3], where = "hero_room", matter = ""}]
const RING_MAX_VOX := 120              # the bones lie within 7.5 m of the altar (and 3 m out: the plan's entrance rule)
const HERO_CLEAR_M := 3.0              # none stands within this of a hero when they rise
const HEADROOM_VOX := 28               # a stand cell has this much air above it (1.75 m)
const ENGAGED_M := 6.0                 # a foe awake this near: the hero is in a fight
const DOWNED_S := 3.0                  # a downed hero lies this long, then wakes by the way in (`_wake`)
const WAKE_GRACE_S := 8.0              # and nobody strikes him for this long (LivingValley.DEFEAT_WAKE_GRACE_S)
const RATTLE := &"bone_rattle"
const RATTLE_CAPTION := "dungeon.vault_fight.bones_rattle"   # a key of the string table
const HEAP_RING_M := Vector2(3.0, 7.0)   # the heaps lie this far from the altar
const HEAP_APART_M := 2.0
const DOOR_LINE_CLEAR_M := 1.6         # none on the walk from the hall's way in to the altar
const TRAP_CLEAR_M := 1.8              # no heap on or beside a pressure plate (the hazards warden's trap_0..2)
const FIRE_CLEAR_M := 2.6              # no heap, and no stand cell, this near a fire (it would burn the bone white)
const OPEN_VOX := 12                   # a heap's floor is open 0.75 m around it (eight ways)
const NEAR_SHAFT := 48                 # the heaps are drawn from this many good cells nearest the daylight shaft
const HALL_DOOR_VOX := Vector2(160.0, 264.0)   # where the entrance tunnel (DungeonBuilder.TUNNEL_A) meets the hall

var dungeon: Node3D = null
var bestiary: DungeonBestiary = null
var seal_set := false                  # the first seal is in: the bones are (or will be) woken
var woken := false
var summary: Dictionary = {}
var _reach: Dictionary = {}
var dust_puffs := 0                    # the visible warnings shown (tests)
var captions_shown := 0                # the rattle's caption, pushed to a shown strip (tests)
var fight: DungeonFight = null
var lodgers: VaultLodgers = null        # cloud DB (P42, P41): what lives in the gaol; `bestiary` stays the bones alone
var crypt: VaultCrypt = null            # cloud DB (P43): who keeps the crypt under the chapel
var bow: VaultBow = null                # what he looses down here
var foes: VaultFoes = null              # both, as the hero's swing, lock and feel ask for them
var warden: VaultWardenFight = null    # the statue, when he is taken on
var _hitstop_t := 0.0
var _said_this_wake := false
var _downed_t: Dictionary = {}         # slot -> seconds down
var _grace_t: Dictionary = {}          # slot -> seconds of grace left after a fall
var _way_in: Dictionary = {}           # slot -> [where he came in, which way he faced]: the fallen wake there
var last_fall: Dictionary = {}         # tests: the plan of the last fall

# ---- combat-feel (round eight): the vault's blows feel as the barrow's do, and its lens is the indoor one.
# CombatFeelHooks reads its host by these names (as it reads LivingValley); the vault owns no numbers.
var feel: CombatFeelHooks = null
var combat_feedback_vfx: CombatFeedbackVfx = null
var interior_view: InteriorView = null
var _view_on: PlayerController = null
var _hero: RigActor = null              # whose parry and strike ask this fight
var audio_bridge: WorldAudioBridge = null
var hud: Node = null
var aim_hud: Node = null
var player_ctrl: PlayerController:
	get: return fight_ctrl(0)
var player_actor: RigActor:
	get: return fight_actor(0)


func _melee_foes() -> Variant:
	return foes if foes != null else bestiary


func _toward_camera(from: Vector3) -> Vector3:
	var c := fight_ctrl(0)
	if c != null and c.cam != null and is_instance_valid(c.cam) and c.cam.is_inside_tree():
		var d := c.cam.global_position - from
		if d.length_squared() > 0.0001:
			return d.normalized()
	return Vector3.UP


## The hall's InteriorView on the hero's lens (the spring arm that comes in at shoulder height and hands over to his
## own view against a wall), and the hooks. Called every frame: the hero and his controller are mounted after setup.
func _mount_feel() -> void:
	if feel == null:
		feel = CombatFeelHooks.new().bind(self, int(dungeon.get(&"local_slot")))
	if combat_feedback_vfx == null and DisplayServer.get_name() != "headless":
		combat_feedback_vfx = CombatFeedbackVfx.new()
		add_child(combat_feedback_vfx)
	var c := fight_ctrl(0)
	if c == _view_on or c == null:
		return
	if interior_view == null:
		interior_view = InteriorView.new()
		var cfg: DungeonSceneConfig = dungeon.call(&"_ensure_scene_config")
		var lo := (Vector3(DungeonBuilder.HALL.lo) + cfg.voxel_offset) * cfg.voxel_scale
		var hi := (Vector3(DungeonBuilder.HALL.hi) + cfg.voxel_offset) * cfg.voxel_scale
		var mid := (lo + hi) * 0.5
		# The view's dark sheet goes under the whole volume, not under the hall's floor: the undercroft (cellar, drains)
		# lies below FY, and the vault's walls are drawn with its own material, so nothing is cut away to need it.
		var bottom_y := (cfg.voxel_offset.y - 8.0) * cfg.voxel_scale
		interior_view.furnish(dungeon, bottom_y, Vector3(mid.x, 0.0, mid.z), maxf(hi.x - lo.x, hi.z - lo.z) * 0.5 + 6.0)
		# Round ten: the hall is a room the lens keeps to, and inside it a post between lens and hero is seen past (the
		# scenes lane's cut takes it out of the picture) instead of pulling the lens into his own view: in 125 of their 240
		# spots it did.
		interior_view.rooms.append(dungeon.global_transform * AABB(lo, hi - lo))
	c.enter_interior(interior_view)
	# Round eleven: the vault's hero had no lock-on in the vault (his targeter knew of no foes there): the bones are its
	# candidates, as the valley's dungeon foes are the valley hero's.
	if c.lock != null:
		c.lock.add_provider(_bones_to_lock)
	_view_on = c


func _bones_to_lock(slot: int) -> Array:
	return foes.get_lock_on_candidates(slot) if foes != null else (bestiary.get_lock_on_candidates(slot) if is_instance_valid(bestiary) else [])


## The hero may outlive this fight: what it gave him goes with it. (Named methods, not lambdas: LockOnTargeter.add_provider.)
func _exit_tree() -> void:
	if is_instance_valid(_view_on) and _view_on.lock != null:
		_view_on.lock.remove_provider(_bones_to_lock)
	_view_on = null
	if not is_instance_valid(_hero):
		return
	if _hero.parry_judge == Callable(_parry_open):
		_hero.parry_judge = Callable()
	if _hero.strike_host == Callable(_hero_strikes):
		_hero.strike_host = Callable()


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
	var fires := _fire_points(cfg)
	_drop_near(_reach, fires, FIRE_CLEAR_M / cfg.voxel_scale)
	var c := Vector3i(roundi(altar_v.x), DungeonBuilder.FY, roundi(altar_v.z))
	var room_lo := Vector3i(maxi(lo.x, c.x - RING_MAX_VOX), lo.y, maxi(lo.z, c.z - RING_MAX_VOX))
	var room_hi := Vector3i(mini(hi.x, c.x + RING_MAX_VOX), hi.y, mini(hi.z, c.z + RING_MAX_VOX))
	var built := {"volume": b.volume, "origin": Vector3i.ZERO, "entrance_pos": c,
		"rooms": {&"hall": {"lo": room_lo, "hi": room_hi, "floor_y": DungeonBuilder.FY, "kind": "hero_room"}}}
	bestiary = DungeonBestiary.new()
	add_child(bestiary)
	summary = bestiary.setup(built, _reach, vault_seed, dungeon.global_position, cfg.voxel_offset, build_visuals, ROSTER)
	summary["dormant"] = bestiary.lie_dormant()
	summary["heaps"] = _lay_heaps(Vector2(altar_v.x, altar_v.z), cfg, vault_seed)
	summary["fires"] = fires.size()
	summary["reach_cells"] = _reach.size()
	bestiary.stirring.connect(_on_stirring)
	var rb: Variant = dungeon.get(&"reliquary_bridge")
	if rb is DungeonReliquaryBridge:
		(rb as DungeonReliquaryBridge).mechanism_updated.connect(_on_mechanism)
		(rb as DungeonReliquaryBridge).panel_closed.connect(func(_s: int) -> void: _wake_if_due())
	summary["ok"] = bestiary.occupants.size() > 0
	lodgers = VaultLodgers.mount(dungeon, self, vault_seed, build_visuals)
	var parts: Array[DungeonBestiary] = [bestiary]
	if lodgers != null:
		parts.append(lodgers.bestiary)
	crypt = VaultCrypt.mount(self, vault_seed, build_visuals)
	if crypt != null:
		parts.append(crypt.bestiary)
	foes = VaultFoes.new(parts)
	fight = DungeonFight.new(self)
	bow = VaultBow.mount(self)
	_bind_strike()
	return summary


## The weapon's own pace and parry window, as in the valley (data/combat/profiles.json): the Vault's hero fought on the bare
## clips, where a great axe was as quick as a sword.
func _tune(hero: RigActor) -> void:
	var sl := int(dungeon.get(&"local_slot"))
	var lo := fight_loadout(sl)
	if lo == null or hero.fsm == null:
		return
	var key := CombatProfiles.held_key(fight_archetype(sl), String(lo.get_active_moveset().get("weapon_id", "")))
	if not CombatProfiles.has_archetype(key):
		return
	CombatProfiles.bind(hero.fsm, key, &"fp" if fight_profile(sl) == "fp" else &"tp")
	if not hero.parry_judge.is_valid():
		hero.parry_judge = _parry_open
		_hero = hero


func _parry_open() -> bool:
	var sl := int(dungeon.get(&"local_slot"))
	var lo := fight_loadout(sl)
	if not is_instance_valid(_hero) or lo == null:
		return false
	return _hero._block_t <= CombatProfiles.parry_window_sec(CombatProfiles.held_key(fight_archetype(sl),
			String(lo.get_active_moveset().get("weapon_id", ""))), fight_profile(sl), _hero.stance)


## The hero's strike ticks go to DungeonFight (as the valley's do). Bows and staves do not strike.
func _bind_strike() -> void:
	var hero: Variant = dungeon.get(&"vault_hero")
	if not (hero is RigActor) or not is_instance_valid(hero):
		return
	_hero = hero as RigActor
	_hero.strike_host = _hero_strikes


func _hero_strikes(a: RigActor, t0: float, t1: float, a1: float) -> void:
	var sl := int(dungeon.get(&"local_slot"))
	if String(fight_archetype(sl)) in ["recurve_bow", "spell_staff"]:
		return
	fight.on_strike(sl, a, t0, t1, a1)


# ------------------------------------------------------------------ DungeonFight host (the vault's)

func fight_actor(_slot: int) -> RigActor:
	var h: Variant = dungeon.get(&"vault_hero")
	return h as RigActor if h is RigActor and is_instance_valid(h) else null


func fight_ctrl(_slot: int) -> PlayerController:
	var c: Variant = dungeon.get(&"vault_hero_pc")
	return c as PlayerController if c is PlayerController and is_instance_valid(c) else null


func fight_loadout(_slot: int) -> WeaponLoadoutController:
	return dungeon.get(&"vault_loadout") as WeaponLoadoutController


func fight_foes(_slot: int) -> Variant:
	return _melee_foes()


func fight_profile(slot: int) -> String:
	var c := fight_ctrl(slot)
	return CombatProfiles.view_profile(c.view if c != null else &"tp")


func fight_archetype(slot: int) -> String:
	var l := fight_loadout(slot)
	if l == null:
		return WeaponLoadoutController.UNARMED
	return String(l.get_active_loadout().get("archetype", WeaponLoadoutController.UNARMED))


func fight_aim_ray(slot: int) -> Dictionary:
	var c := fight_ctrl(slot)
	if c != null and c.actor != null:
		return c.aim_ray()
	var a := fight_actor(slot)
	var fy := a.face_yaw if a != null else 0.0
	return {"origin": (a.global_position if a != null else Vector3.ZERO) + Vector3(0.0, 1.34, 0.0), "forward": Vector3(sin(fy), 0.0, cos(fy))}


func fight_shot_exclude(slot: int) -> Array[RID]:
	var out: Array[RID] = []
	var a := fight_actor(slot)
	if a == null:
		return out
	out.append(a.get_rid())
	for hb_v: Variant in a._hurt_areas():
		if hb_v is CollisionObject3D:
			out.append((hb_v as CollisionObject3D).get_rid())
	var w: Variant = dungeon.get(&"_walker")
	if w is CollisionObject3D:
		out.append((w as CollisionObject3D).get_rid())
	return out


func fight_feel(_slot: int) -> CombatFeelHooks:
	return feel


func fight_trail(_slot: int) -> WeaponTrailVfx:
	return null


func fight_weapons(_slot: int) -> Array:
	var a := fight_actor(0)
	return [null, a.weapon if a != null else null]


func fight_combat_sys() -> CombatSys:
	return null


func fight_audio(_slot: int) -> WorldAudioBridge:
	return null


func fight_hitstop(_slot: int, seconds: float) -> void:
	_hitstop_t = seconds


## Fire in the hall, as voxel (x, z): the builder's braziers and hearths, and every warm light the scene hung
## big enough to burn bone white (fire bowls, the warden's braziers; not candles). Cold lamps and the daylight are
## not fire.
func _fire_points(cfg: DungeonSceneConfig) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var b: DungeonBuilder = dungeon.get(&"builder")
	for key: String in ["braziers", "hearth"]:
		for v: Variant in b.anchors.get(key, []):
			if v is Vector3 or v is Vector3i:
				out.append(Vector2(float(v.x), float(v.z)))
	# (0.7, not 1.0: a fire's flicker took lamps of about 1 in and out of the list, so the bones lay elsewhere each time;
	# a banked brazier's embers are 0.55 and the braziers are listed above)
	for n: Node in dungeon.find_children("*", "OmniLight3D", true, false):
		var l := n as OmniLight3D
		if l.light_color.r > l.light_color.b * 1.3 and l.light_energy >= 0.7 and l.omni_range >= 4.0 and l.is_inside_tree():
			var v := _to_voxel(l.global_position, cfg)
			if v.y < DungeonBuilder.FY + 40:          # at a standing height: wall torches high up do not burn bone
				out.append(Vector2(v.x, v.z))
	return out


## The vault's pressure plates (the hazards warden's traps), in voxels on the floor plan; none when it is not mounted.
func trap_points(cfg: DungeonSceneConfig) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var hw: Variant = dungeon.get(&"hazards_warden")
	if hw is Object and is_instance_valid(hw) and (hw as Object).has_method(&"get_trap_position"):
		for i in 3:
			var at: Vector3 = (hw as Object).call(&"get_trap_position", "trap_%d" % i)
			if at != Vector3.ZERO:
				var v := _to_voxel(at, cfg)
				out.append(Vector2(v.x, v.z))
	return out


static func _drop_near(reach: Dictionary, pts: Array[Vector2], r_vox: float) -> void:
	for p_v: Variant in reach.keys():
		var p: Vector3i = p_v
		for f: Vector2 in pts:
			if Vector2(p.x, p.z).distance_to(f) < r_vox:
				reach.erase(p)
				break


## Where the bones lie: open floor near the daylight shaft (the room's cool light), 3 to 7 m from the altar, clear of
## fire and of the walk from the hall's way in to the altar, 2 m apart, in sight of the altar. The draw is RealmRng
## on the vault seed among the good cells nearest the shaft, so one seed gives one layout. Returns the cells.
func _lay_heaps(altar: Vector2, cfg: DungeonSceneConfig, vault_seed: int) -> Array:
	var vs := cfg.voxel_scale
	var shaft := Vector2(DungeonBuilder.SHAFT)
	var traps := trap_points(cfg)
	var good: Array[Vector3i] = []
	for p_v: Variant in _reach.keys():
		var p: Vector3i = p_v
		var q := Vector2(p.x, p.z)
		var d := q.distance_to(altar) * vs
		if d < HEAP_RING_M.x or d > HEAP_RING_M.y:
			continue
		if _seg_dist(q, HALL_DOOR_VOX, altar) * vs < DOOR_LINE_CLEAR_M:
			continue
		var on_trap := false
		for t: Vector2 in traps:
			if q.distance_to(t) * vs < TRAP_CLEAR_M:
				on_trap = true
				break
		if on_trap:
			continue
		var open := true
		for k in 8:
			var a := TAU * float(k) / 8.0
			if not _reach.has(Vector3i(p.x + roundi(cos(a) * OPEN_VOX), p.y, p.z + roundi(sin(a) * OPEN_VOX))):
				open = false
				break
		if open:
			good.append(p)
	good.sort_custom(func(x: Vector3i, y: Vector3i) -> bool:
		var dx := Vector2(x.x, x.z).distance_squared_to(shaft)
		var dy := Vector2(y.x, y.z).distance_squared_to(shaft)
		return dx < dy or (dx == dy and (x.x < y.x or (x.x == y.x and x.z < y.z))))
	var chosen: Array = []
	var space := dungeon.get_world_3d().direct_space_state if dungeon.is_inside_tree() else null
	var altar_eye: Vector3 = (dungeon.call(&"get_reliquary_altar_position") as Vector3) + Vector3(0, 1.6, 0)
	for rec: Dictionary in bestiary.occupants:
		if not bool(rec.get("dormant", false)):
			continue
		var pool := mini(good.size(), NEAR_SHAFT)
		for t in 96:
			if pool <= 0:
				break
			var i := RealmRng.draw_int_range(vault_seed, DungeonOccupants.FACTION_ENTITY, RealmRng.STREAM_MON_SPAWN, 7000 + int(rec.uid), t, 0, pool - 1)
			if t >= 64:
				pool = good.size()          # the near ones are all taken: any good cell
			var c: Vector3i = good[i]
			var ok := true
			for o: Variant in chosen:
				if Vector2(c.x, c.z).distance_to(Vector2((o as Vector3i).x, (o as Vector3i).z)) * vs < HEAP_APART_M:
					ok = false
					break
			if ok and space != null:
				var at := bestiary.cell_to_world(Vector3(c)) + Vector3(0, 0.3, 0)
				ok = space.intersect_ray(PhysicsRayQueryParameters3D.create(altar_eye, at, 1)).is_empty()
			if ok:
				chosen.append(c)
				rec.cell = Vector3(c)
				rec.home = Vector3(c)
				break
	if bestiary.visuals_built:
		bestiary.call(&"_sync_visuals", 0.0)
	return chosen


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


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


## The warning, three ways: the rattle, its caption on each player's strip, and for those who play without either
## the heap shaking (OccupantBody) and shedding a puff of dust.
func _on_stirring(_id: String, at: Vector3) -> void:
	var au: Variant = dungeon.get(&"_audio")
	if au is DungeonAudio and (au as DungeonAudio).has(RATTLE):
		(au as DungeonAudio).play(RATTLE, at, 2.0, 24.0, 0.15)
	var rb: Variant = dungeon.get(&"reliquary_bridge")
	if rb is DungeonReliquaryBridge and not _said_this_wake:
		_said_this_wake = true                      # one line for the whole heap-field, not one per skeleton
		for r: Dictionary in rows():
			var strip: CaptionStrip = (rb as DungeonReliquaryBridge).get_slot_caption_strip(int(r.slot))
			if strip == null:
				strip = (rb as DungeonReliquaryBridge).ensure_slot_caption_strip(int(r.slot))
			if strip != null and strip.push_caption(RATTLE, ScreenWords.w(RATTLE_CAPTION), SoundBank.BUS_SFX):
				captions_shown += 1
	_dust(at)


func _dust(at: Vector3) -> void:
	dust_puffs += 1
	if DisplayServer.get_name() == "headless":
		return
	var dust := CPUParticles3D.new()
	dust.name = "BoneDust"
	dust.one_shot = true
	dust.amount = 56
	dust.lifetime = 1.8
	dust.explosiveness = 0.4
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.45
	dust.direction = Vector3.UP
	dust.spread = 70.0
	dust.initial_velocity_min = 0.2
	dust.initial_velocity_max = 0.6
	dust.gravity = Vector3(0, -0.2, 0)
	dust.scale_amount_min = 0.06
	dust.scale_amount_max = 0.13
	var q := QuadMesh.new()
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	q.material = m
	dust.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(0.66, 0.62, 0.54, 0.6))
	g.set_color(1, Color(0.58, 0.55, 0.49, 0.0))
	dust.color_ramp = g
	add_child(dust)
	dust.global_position = at + Vector3(0, 0.15, 0)
	dust.emitting = true
	get_tree().create_timer(dust.lifetime + 0.5).timeout.connect(dust.queue_free)


## The players in the vault: one row per joined slot (the vault has its hero for its local slot today).
func rows() -> Array:
	var out: Array = []
	var hero: Variant = dungeon.get(&"vault_hero")
	if hero is RigActor and is_instance_valid(hero):
		var sl := int(dungeon.get(&"local_slot"))
		out.append({"slot": sl, "actor": hero, "untouchable": _downed_t.has(sl) or float(_grace_t.get(sl, 0.0)) > 0.0})
	return out


func foe_near(m: float) -> bool:
	var h := fight_actor(0)
	if h == null or bestiary == null:
		return false
	for rec: Dictionary in bestiary.occupants:
		if bool(rec.alive) and bool(rec.awake) and bestiary.cell_to_world(rec.cell).distance_to(h.global_position) <= m:
			return true
	return false


## A panel is open, or a blow has just landed: the fight stands still.
func frozen_now() -> bool:
	return bool(dungeon.call(&"is_reliquary_open")) or bool(dungeon.call(&"is_hazards_panel_open")) \
		or bool(dungeon.call(&"is_alchemy_alcove_open")) or _hitstop_t > 0.0


## The stand cell (volume voxels) nearest world point `p` and at least `clear_m` from `off`; (-1, -1, -1) without one.
func stand_near(p: Vector3, off: Vector3, clear_m: float) -> Vector3i:
	var want := bestiary.world_to_cell(p)
	var from := bestiary.world_to_cell(off)
	var out := Vector3i(-1, -1, -1)
	var bd := INF
	for c_v: Variant in _reach:
		var c: Vector3i = c_v
		var d := Vector2(c.x - want.x, c.z - want.z).length()
		if d < bd and Vector2(c.x - from.x, c.z - from.z).length() * DungeonBestiary.S >= clear_m and DungeonOccupants._has_clearance(_reach, c):
			bd = d
			out = c
	return out


func _process(dt: float) -> void:
	if bestiary == null or dungeon == null:
		return
	if warden == null and fight_actor(0) != null:
		var hw: Variant = dungeon.get(&"hazards_warden")
		if hw is DungeonHazardsWarden and is_instance_valid(hw):
			warden = VaultWardenFight.attach(self, hw)
	var frozen := frozen_now()
	_hitstop_t = maxf(0.0, _hitstop_t - dt)
	if fight != null:
		var hero: Variant = dungeon.get(&"vault_hero")
		if hero is RigActor and is_instance_valid(hero) and not (hero as RigActor).strike_host.is_valid():
			_bind_strike()                     # (a host freed under it, or the hero mounted after the fight)
		if hero is RigActor and is_instance_valid(hero):
			_tune(hero)
	_mount_feel()
	var rs := rows()
	bestiary.tick_combat(0.0 if frozen else dt, rs, frozen)
	if lodgers != null:
		lodgers.tick(dt, rs, frozen)
	if crypt != null:
		crypt.tick(dt, rs, frozen)
	if feel != null:
		feel.tick(dt, foes.get_lock_on_candidates(int(dungeon.get(&"local_slot"))), frozen)
	if combat_feedback_vfx != null:
		combat_feedback_vfx.step(dt)
	if frozen:
		return
	for r: Dictionary in rs:
		var a: RigActor = r.actor
		var sl := int(r.slot)
		if not _way_in.has(sl):
			_way_in[sl] = [a.global_position, a.rotation.y]
		if float(_grace_t.get(sl, 0.0)) > 0.0:
			_grace_t[sl] = maxf(0.0, float(_grace_t[sl]) - dt)
			if float(_grace_t[sl]) == 0.0 and dungeon.get(&"vault_player_hud") != null:
				(dungeon.get(&"vault_player_hud") as Object).call(&"set_place", String(dungeon.get(&"PLACE_TITLE")), String(dungeon.get(&"PLACE_LINE")))
		if a.is_down():
			_downed_t[sl] = float(_downed_t.get(sl, 0.0)) + dt
			if float(_downed_t[sl]) >= DOWNED_S:
				var last := dungeon.get(&"vault_journey") is VaultJourney and (dungeon.get(&"vault_journey") as VaultJourney).ironman      # (then a fall is his death, by whose hand ever)
				if not last and warden != null and is_instance_valid(warden) and warden.wake(sl):
					bestiary.stand_down(sl)
					_grace_t[sl] = WAKE_GRACE_S
					_downed_t.erase(sl)          # the Warden has carried him to the way in
					continue
				_downed_t.erase(sl)
				_wake(a, sl)
		elif _downed_t.has(sl):
			_downed_t.erase(sl)


## Cloud X (V85): the road's rule below ground. He used to stand up whole beside the altar, among the bones that had felled
## him, at no price. One fall is one price (ValleyDefeat's rules, by VaultJourney.fall: hours, health, perhaps a wound or a
## debt); he wakes by the way he came in, and the bones go back to their places. What he has broken or taken stays so.
func _wake(a: RigActor, sl: int) -> void:
	var vj := dungeon.get(&"vault_journey") as VaultJourney
	last_fall = vj.fall() if vj != null else {}
	bestiary.stand_down(sl)
	if vj != null and vj.ended:
		return                                 # an Ironman journey: the launcher has taken him home to his end
	var at: Array = _way_in.get(sl, [a.global_position, a.rotation.y])
	a.revive(at[0] as Vector3 + Vector3(0.0, 0.05, 0.0), float(at[1]))
	if not last_fall.is_empty():
		a.vitals.max_hp *= float(ValleyDefeatT.WOUND_MAX_HP.get(StringName(last_fall.get("wound", &"")), 1.0))
		a.hp = a.max_hp * float(last_fall.get("hp", 0.5))
		_tell(sl, String(last_fall.get("text", "")), String(last_fall.get("wound_text", "")))
	_grace_t[sl] = WAKE_GRACE_S


func _tell(sl: int, text: String, wound: String) -> void:
	var ph: Variant = dungeon.get(&"vault_player_hud")
	if ph is Object and is_instance_valid(ph):
		(ph as Object).call(&"set_place", ValleyDefeatT.HOURS_TITLE, (text + " " + wound).strip_edges())
	var rb := dungeon.get(&"reliquary_bridge") as DungeonReliquaryBridge
	if rb != null:
		var strip: CaptionStrip = rb.get_slot_caption_strip(sl)
		if strip == null:
			strip = rb.ensure_slot_caption_strip(sl)
		if strip != null:
			strip.push_caption(&"", text, SoundBank.BUS_SFX)


## Tools and tests: the state in one line.
func state() -> Dictionary:
	var up := 0
	var lying := 0
	var fallen := 0
	for rec: Dictionary in bestiary.occupants:
		if String(rec.id) == VaultWardenFight.BODY_ID:
			continue
		if bool(rec.alive):
			up += 1
		elif bool(rec.get("dormant", false)):
			lying += 1
		else:
			fallen += 1
	return {"skeletons": up + lying + fallen, "up": up, "dormant": lying, "seal_set": seal_set, "woken": woken}
