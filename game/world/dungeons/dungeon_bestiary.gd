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
signal notice_back(text: String, waiting_only: bool)   # cloud DB: a line that is no longer so (waiting_only: it may be read to its end where it stands)
## Lane scenes (the Sunken Vault): dormant bones begin to stir, STIR_S before they stand. For the scene's sound.
## A spider on the ceiling too, DROP_WARN_S before it may let go.
signal stirring(id: String, world_pos: Vector3)
## The place in the fight (PlaceDanger): one means to drive the hero into `kind`; one was driven into it.
signal drives(id: String, who: String, kind: String)
signal went_over(id: String, who: String, danger: Dictionary, slot: int)

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const S := 1.0 / 16.0
const AI_HZ := 10.0
const WAKE_M := 9.0                  # a player this close (or one who struck it) is noticed
const LEASH_M := 22.0                # beyond this the occupant forgets and the AI idles
const PLAYER_RADIUS_M := 0.3         # the hero's capsule (RigActor.RADIUS is about this)
const STAND_OFF_M := 0.9             # P3: a body stops this far short of the hero's and steps in with its strike (it used
                                     # to walk into his chest: MonsterAI strikes from 0.3 m off the surface it is shown)
const ARENA_SIZE := Vector3i(64, 24, 64)      # 4 m x 1.5 m x 4 m of live matter around a lair's centre
const RUN_MPS := 2.2                      # drawn at a run above this
const STRIKE_LANDS := 0.58                # of the animal kit's `strike` clip: the fangs are down
const CORPSE_S := 45.0                # a fallen body lies this long, then sinks out of sight (P3: it was 6)
const MATTER_REFRESH_S := 0.25
const REACTOR_EVERY := 4             # AI steps per matter-sensing step (10 Hz AI -> 2.5 Hz sensing)
const FIRE_TICK_SCALE := 0.25        # MonsterAI's per-step fire hazard (6 hp) scaled to the 10 Hz step: 15 hp/s
const MAX_LAIR_BOXES := 16
const HOT_HOLD_S := 6.0              # an arena is stepped this long after a heat event (then while it burns)

const MATTER_COLORS := {
	"mon_web": Color(0.93, 0.92, 0.86),
	"thatch": Color(0.50, 0.40, 0.20),
	"fire": Color(1.0, 0.55, 0.16),
	"ash": Color(0.32, 0.31, 0.30),
	"char": Color(0.16, 0.13, 0.11),
	"ice": Color(0.72, 0.86, 0.94),          # theme-lint: ok (matter, as the five above)
}
const IMPACT_MATERIAL := {"skeleton": "bone", "giant_spider": "leather", "goblin_tribe": "flesh"}
const RADIUS_M := {"skeleton": 0.36, "giant_spider": 0.55, "goblin_tribe": 0.32}

# ---- WS8b: arrows and spells, the skeleton's reassembling, the spider's web-spit and drop (docs/slice/ws8b)
## RangedArrowProjectile asks the nodes in this group for a swept hit each step and tells them of every impact.
const PROJECTILE_GROUP := &"projectile_targets"
## A staff tracer's colour key -> the damage type MonsterAI's weak/resist tables use.
const ELEMENT_DTYPE := {"fire": "heat", "water": "water", "charge": "shock", "frost": "cold", "sanctity": "sanctity", "arcane": "arcane"}
## A staff tracer's colour key -> the bolt it carries (ValleySpellCaster.SPELLS: Flame, Tide, Storm). Its MatterSim
## ops come from data/magic/spells.json (MagicData), so a lair arena takes the same paint/add_heat/discharge as a
## valley cottage does through MagicSystem.
const ELEMENT_SPELL := {"fire": "ember_dart", "water": "water_jet", "charge": "lightning"}
const PLAYER_BLAME_BASE := 1         # a player's matter ops in a lair arena are blamed on 1 + player_slot (monsters 10+)
const RISE_ANIM_S := 1.2             # a reassembling skeleton takes this long to stand
const STIR_S := 1.0                  # dormant bones stir this long (and rattle) before they rise: the warning
const DORMANT_AT := 1.0e12           # rise_at of bones that lie until woken (wake_dormant)
const RISE_HP_FRAC := 0.5            # and comes back with this share of its health
const BURN_UNLESS := ["heat"]        # a skeleton whose bones were burned does not rise (besides the data's unless list)
const BONES_REACH_M := 1.0           # Flame landing this near a fallen skeleton burns its bones
const WEB_SHOT_MIN_M := 3.0          # nearer than this the spider bites instead of spitting
const WEB_SHOT_COOL_S := 5.0
const WEB_CATCH_M := 1.0             # it spits at where he stood when it took aim: this far aside, he is not caught
const WEB_SHOT_SPAN := 3             # the silk a spit lays: a small sheet at the quarry's feet (MatterSim mon_web)
const DROP_MIN_M := 2.0              # a lurking spider whose quarry is already this near simply comes down
const DROP_WARN_S := 1.2             # it moves on its web this long, seen and heard, before it may let go
const DROP_FALL_S := 0.8             # then the place is settled: it comes down where he stood when it let go
const DROP_HIT_M := 0.9              # and strikes him if he is still this near to that place
const DROP_WARN_M := 2.0             # and it begins to while he is still this far outside its reach
const DROP_NEXT_S := 7.0             # one at a time: the next of that room lets go this long after, or when the first is dead
const LURK_UP_M := 1.7               # how high a lurking spider clings above its stand cell
const BURN_EVERY_S := 0.5            # a body standing in a burning lair takes BURN_DMG this often
const BURN_DMG := 6.0

var world_seed: int = 1
var world_base := Vector3.ZERO          # world position of the dungeon root (ValleyWorld.DUNGEON_WORLD_OFFSET)
var place := PlaceDanger.new()          # what this ground holds for one who is pushed (LivingValley gives it water, fires and traps)
var _hot: Array = []                    # the voxels of open lava
var _shoving := false                   # this step is a push, not his own: it may carry him into a fire
var _shoved := {}                       # hero -> {swing, at, done}: whom his shove has taken
var _walls: VoxelVolume = null          # the level's stone, for what stands between two bodies (wall_between)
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
var _rows: Array = []                 # this tick's player rows (the drawn strike steps in to them)
var sim_time := 0.0

var _stand_cols: Dictionary = {}        # Vector2i(x, z) -> PackedInt32Array of stand ys
var paths: DungeonPaths = null          # the ways through the level, for whoever has no straight one to his quarry
var _ai_accum := 0.0
var _matter_accum := 0.0
var _matter_dirty := true
var _hit_seq := 0
var _species_mm: Dictionary = {}        # species -> MultiMeshInstance3D
var _crowds: Dictionary = {}            # species (or "species#variant") -> CreatureCrowd (those the animal kit has)
var _crowd_coat: Dictionary = {}        # crowd key -> coat index (variants only)
var _crowd_2h: Dictionary = {}          # crowd key -> true when the variant swings two-handed (rear_2h / strike_2h)

## The creature kit's figure for an occupant species whose id differs (round eight: creatures' risen skeleton). Drawn
## only once the kit has it (CreatureLibrary.has), so without it the barrow keeps its baked figure.
const CREATURE_OF := {"skeleton": "skeleton_risen", "skeleton_host": "skeleton_risen", "storm_eel": "giant_serpent"}
## Its looks, picked by the occupant's uid % 2: [name, outfits, coat, two-handed]. Each look is a crowd (a draw call);
## round nine dropped the bare one so the faction stays inside its six calls (ws8b S6 counted seven with three).
const CREATURE_VARIANTS := {"skeleton": [
	["ragged", ["skeleton_rags", "skeleton_sword"], "peat", false],
	["mailed", ["skeleton_mail", "skeleton_axe"], "tomb", true],
]}
const SIDE_TURN := 0.62                  # rad the body turns to the side its blow comes from, wound up ...
const SIDE_TIP := 0.24                   # ... and how far it tips over that way
## A species that wears another's looks, all in one coat: [whose looks, the coat].
const VARIANTS_LIKE := {"skeleton_host": ["skeleton", "bare"]}
## Lane creatures (stage four): any other species the creature kit has a figure for is drawn as one crowd, its looks being
## coats of one mesh. The first three (IMPACT_MATERIAL names them: the barrow's fights) keep their own rules and numbers.
const NOTICE_S := 0.8                 # a body with a `notice` clip stops this long and shows it has seen him
const HEADROOM_MAX := 160             # voxels looked up through for a roof (10 m)
var _matter_mm: MultiMeshInstance3D = null
var _rig_height: Dictionary = {}        # species -> metres
var _vol: VoxelVolume = null            # the level's voxels, while setup reads the roofs from it
var _notice_cool: Dictionary = {}       # kind -> sim_time when it may show again
var _slot_by_actor: Dictionary = {}     # RigActor.actor_id -> player slot (from the rows tick_combat is given)
var _magic: MagicData = null            # loaded on the first spell that lands in the barrow
var _bounds_lo := Vector3.ZERO          # the dungeon volume in world space (projectile hits outside it are not ours)
var _bounds_hi := Vector3.ZERO
var dungeon_seed: int = 0
var _token_free_at := 0.0               # P3: when the next occupant may begin a wind-up (one blow at a time)
var _roster: Array = []                 # the place's own roster lines (empty: DungeonOccupants.ROSTER)
## P1 perf (round six): plan_data's result, made on a worker before setup (ValleyWorld's dungeon prefetch); {} = setup
## makes it itself, on the calling thread. Used only when it was planned for the same roster as setup's.
var pre_planned: Dictionary = {}
## A delve setting's profile (cloud DB difficulty, DelveSettings.profile): {} here leaves every body as it was (the
## barrow, the wild lairs); a site level's bestiary is handed its journey's setting before setup (DelveWits).
var delve: Dictionary = {}
## Cloud DB: bodies that stand here beside the faction (rows in the layout's shape, set before setup: the barrow's king,
## DbBarrow.guests). They fight like the rest; the faction's plan, its layout hash and its save know nothing of them.
var guests: Array = []


## Builds the occupants of `built` (DungeonGrammar.build) on the stand cells of `reach`. `world_base` and `off`
## place volume-local voxels in the world: world = world_base + (v + off) * S. Returns a summary.
## `roster`: the place's own roster lines (DungeonOccupants.plan); empty = the barrow's.
func setup(built: Dictionary, reach: Dictionary, p_seed: int, p_world_base: Vector3, off: Vector3, build_visuals: bool, roster: Array = []) -> Dictionary:
	_roster = roster
	world_seed = p_seed
	world_base = p_world_base
	local_off = off
	name = "DungeonBestiary"
	var pre := pre_planned
	if pre.is_empty() or pre.get("roster", []) != roster:
		pre = plan_data(built, reach, world_seed, roster)
	pre_planned = {}
	monster_data = pre["monster_data"]
	var md_res: Dictionary = pre["md_res"]
	if not bool(md_res.get("ok", false)):
		push_warning("DungeonBestiary: monster data did not load: %s" % str(md_res.get("errors", [])))
	_stand_cols = pre["stand_cols"]
	paths = pre.get("paths", null)
	layout = pre["layout"]
	dungeon_seed = p_seed
	var vol_v: Variant = built.get("volume", null)
	_walls = vol_v as VoxelVolume if vol_v is VoxelVolume else null
	_hot = SiteDungeonBuilder.hazard_ids(built.pal) if built.get("pal") is VoxelPalette else []
	place.floor_fn = _place_floor
	place.barred_fn = _place_barred
	if vol_v is VoxelVolume:
		var vsz := (vol_v as VoxelVolume).get_size()
		_bounds_lo = cell_to_world(Vector3.ZERO) - Vector3.ONE
		_bounds_hi = cell_to_world(Vector3(vsz)) + Vector3.ONE
		_vol = vol_v as VoxelVolume
	if built.has("entrance_pos"):
		_door_c = Vector3((built["entrance_pos"] as Vector3i) - (built.get("origin", Vector3i.ZERO) as Vector3i))
	if paths != null and _walls != null:
		var org: Vector3i = built.get("origin", Vector3i.ZERO)
		for bk: Dictionary in built.get("blockers", []):
			var lo := (bk.lo as Vector3i) - org
			var hi := (bk.hi as Vector3i) - org
			var mid := (lo + hi) / 2
			if _walls.get_voxel(mid.x, mid.y, mid.z) != 0:
				paths.shut_door(String(bk.id), lo, hi)
	add_to_group(PROJECTILE_GROUP)
	var pal := MonsterPalette.new(monster_data.palette_groups)
	_build_arenas(built, pal)
	_spawn_occupants()
	_vol = null
	if build_visuals:
		_build_visuals(pal)
	return summary()


## The node-free part of setup: the monster data, the stand cells by column and the occupants' plan. Touches no node
## and no state of this class, so a worker thread may make it (P1 perf, round six: 400-1000 ms of the barrow's setup).
## `roster` as setup's (empty = the barrow's).
static func plan_data(built: Dictionary, reach: Dictionary, p_seed: int, roster: Array = []) -> Dictionary:
	var md := MonsterData.new()
	var md_res := md.load_all()
	var cols := {}
	for p_v: Variant in reach.keys():
		var p: Vector3i = p_v
		var col := Vector2i(p.x, p.z)
		var ys: PackedInt32Array = cols.get(col, PackedInt32Array())
		ys.append(p.y)
		cols[col] = ys
	return {monster_data = md, md_res = md_res, stand_cols = cols, roster = roster, paths = DungeonPaths.build(cols),
		layout = DungeonOccupants.plan(built, reach, p_seed, md, roster)}


func summary() -> Dictionary:
	return {
		ok = bool(layout.get("ok", false)),
		occupants = occupants.size(),
		species = DungeonOccupants.species_of(layout.get("occupants", [])),
		layout_hash = String(layout.get("layout_hash", "")),
		arenas = arenas.size(),
		cramped = cramped,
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
	for rec: Dictionary in occupants:
		if rec.get("person") is PersonFoe and (rec.person as PersonFoe).shown:
			n += 2                         # himself and what he holds
	return n + _crowds.size()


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
	if best.x >= 0 and paths != null and not paths.shut.is_empty() and paths.in_shut(best.x, best.y, best.z):
		return Vector3i(-1, -1, -1)          # a shut door: nobody of the level walks through it
	return best


## The stone at or under `p` (PlaceDanger): {y, lava}.
func _place_floor(p: Vector3) -> Dictionary:
	if _walls == null:
		return {}
	var c := world_to_cell(p)
	var sz := _walls.get_size()
	var x := roundi(c.x)
	var z := roundi(c.z)
	if x < 0 or z < 0 or x >= sz.x or z >= sz.z:
		return {}
	for y in range(mini(floori(c.y), sz.y - 1), -1, -1):
		var v := _walls.get_voxel(x, y, z)
		if v != 0:
			return {"y": cell_to_world(Vector3(c.x, float(y + 1), c.z)).y, "lava": _hot.has(v)}
	return {}


## Wall, rail or door before one who is pushed from `a` to `b`: anything solid from the knee up.
func _place_barred(a: Vector3, b: Vector3) -> bool:
	var ca := world_to_cell(a)
	var cb := world_to_cell(b)
	var sz := _walls.get_size()
	var n := maxi(1, ceili(Vector2(cb.x - ca.x, cb.z - ca.z).length()))
	for i in range(1, n + 1):
		var p := ca.lerp(cb, float(i) / float(n))
		var x := roundi(p.x)
		var z := roundi(p.z)
		if x < 0 or z < 0 or x >= sz.x or z >= sz.z:
			return true
		for y in range(maxi(roundi(ca.y) + 6, 0), mini(roundi(ca.y) + 24, sz.y)):
			if _walls.get_voxel(x, y, z) != 0:
				return true
	return false


## Is there wall between two bodies standing at these cells: solid at the chest and at the eyes on the way (a ledge,
## a table or a low rail is not). A blow does not go through it, from either side.
func wall_between(a: Vector3, b: Vector3) -> bool:
	if _walls == null:
		return false
	var d := b - a
	var n := maxi(1, int(ceilf(Vector2(d.x, d.z).length())))
	var sz := _walls.get_size()
	for i in range(1, n):
		var p := a + d * (float(i) / n)
		var x := roundi(p.x)
		var z := roundi(p.z)
		var y := roundi(p.y)
		if x < 0 or z < 0 or y < 0 or x >= sz.x or z >= sz.z or y + 23 >= sz.y:
			continue
		if _walls.get_voxel(x, y + 17, z) != 0 and _walls.get_voxel(x, y + 23, z) != 0:
			return true
	return false


## A wall or anything shut between two places: bars too, which one sees and shoots through, but which stop a body.
func parted(a: Vector3, b: Vector3) -> bool:
	return wall_between(a, b) or (paths != null and paths.shut_between(a, b))


## A post or a corner stands between it and a hero in arm's reach: it steps round to where it has a clear line,
## instead of striking at the stone. True when it did (or when there is no way round from here: it only waits).
const ROUND_M := 3.0

func _step_round(rec: Dictionary, rows: Array) -> bool:
	var hp := _nearest_pos(rec, rows)
	var me := Vector3(rec.cell)
	var to := world_to_cell(hp) - me
	to.y = 0.0
	if to.length() * S > ROUND_M or to.length() < 1.0 or not wall_between(me, world_to_cell(hp)):
		return false
	var side := to.normalized().rotated(Vector3.UP, PI / 2.0)
	for k: float in [4.0, 8.0, 12.0, 16.0, 22.0]:
		for s: float in [1.0, -1.0]:
			var c := me + side * k * s
			if _stand_at(c).x < 0 or wall_between(c, world_to_cell(hp)):
				continue
			var next := _move_clamped(rec, me, me + side * s * minf(k, AI_WALK_MPS / AI_HZ / S))
			if next.distance_to(me) > 0.01:
				rec.cell = next
				rec.yaw = atan2(to.x, to.z)
				return true
	return false


## The way to a hero whom a body cannot walk straight up to, in its record for WAY_S: {way, i, len, t, to}.
const WAY_S := 0.6
var _ways_sought := 0            # in this AI step

func _way_to(rec: Dictionary, hero: Vector3) -> Dictionary:
	var w: Dictionary = rec.get("way", {})
	var old := w.is_empty() or sim_time - float(w.t) > WAY_S * maxf(1.0 if float(w.len) < 12.0 else 2.5, occupants.size() / 5.0) or (w.to as Vector3).distance_to(hero) * S > 2.0
	if old and _ways_sought > 0 and not w.is_empty():
		old = false                          # one search a step for the whole level: this one goes on along the way it has
	elif old and _ways_sought > 0:
		return {way = PackedVector3Array(), i = 0, len = INF, t = -INF, to = hero, whole = false, later = true}
	if old:
		_ways_sought += 1
		var pts := paths.way(Vector3(rec.cell), hero, _wide(rec))
		if not shut_by_hand.is_empty():
			var at_door := _rather_the_door(rec, pts, hero)
			if not at_door.is_empty():
				rec["way"] = {way = at_door.way, i = 0, len = DungeonPaths.length_of(at_door.way) * S, t = sim_time, to = hero, whole = false, door = at_door.door}
				return rec["way"]
		w = {way = pts, i = 0, len = (DungeonPaths.length_of(pts) + (pts[0].distance_to(Vector3(rec.cell)) if not pts.is_empty() else 0.0)) * S, t = sim_time, to = hero,
			whole = _comes_to(pts, hero, 2.0 + float(_wide(rec) - DungeonPaths.TIGHT) * 1.5 * S)}
		rec["way"] = w
	return w


## A shut door is between them. Whoever must beat it down first takes the way round, if one is no longer than ROUND_DOOR_M;
## one with hands opens it when that is sooner than going round. {way, door}, or {}: he goes the way `pts`.
const ROUND_DOOR_M := 55.0       # the middle way round a door in the lived-in kinds is 43 to 51 m (dungeons): ten seconds at a run, and he stands behind the hero
const DOOR_WORTH_M := 3.0        # of walking, the time it takes to open one

func _rather_the_door(rec: Dictionary, pts: PackedVector3Array, hero: Vector3) -> Dictionary:
	var round_m := DungeonPaths.length_of(pts) * S if _comes_to(pts, hero, 2.0) else INF
	if round_m < Vector3(rec.cell).distance_to(hero) * S * 1.5 + DOOR_WORTH_M:
		return {}
	var d := _way_to_door(rec, hero)
	if d.is_empty() or round_m <= ROUND_DOOR_M and (_at_doors(rec, String(d.door)).how != &"open" or float(d.len_m) + DOOR_WORTH_M >= round_m):
		return {}
	return d


## Whether the way `pts` ends within `m` of `to`, with no shut door between: a man one pace behind it is not reached.
func _comes_to(pts: PackedVector3Array, to: Vector3, m: float) -> bool:
	return not pts.is_empty() and pts[-1].distance_to(to) * S < m and not paths.shut_between(pts[-1], to)


## Whether a body at `rec` could hear or see him from there: nothing between them, or a way no longer than WAY_ROUND
## times the distance at which he is noticed. (By distance alone it noticed him through three metres of rock.)
const WAY_ROUND := 1.6

func _knows_of(rec: Dictionary, row: Dictionary, hero_w: Vector3) -> bool:
	var hero := world_to_cell(hero_w)
	if paths == null or paths.graph.get_point_count() == 0 or bool(rec.get("lurk", false)) or not wall_between(Vector3(rec.cell), hero):
		return true
	var w := _way_to(rec, hero)
	return bool(w.whole) and float(w.len) <= wake_radius(rec, row) * WAY_ROUND


## It has noticed him and there is no straight way to where it would strike from: it takes the way round. True when this
## step went to that. Where no way leads to him it goes as near as one does, and stands facing him.
## Whether he is out of its reach for good: behind a shut door, or so far round that it would have to leave its own part of
## the level, for LOSE_S on end. As long as it knows where he is, it notes the place (_search goes there).
const LOSE_S := 5.0

func _lost_him(rec: Dictionary, rows: Array) -> bool:
	var q := _nearest_quarry(rec, rows)
	if q.is_empty() or bool(rec.get("lurk", false)) or paths.graph.get_point_count() == 0:
		return false
	var hero := world_to_cell((q.actor as RigActor).global_position)
	if wall_between(Vector3(rec.cell), hero):
		var w := _way_to(rec, hero)
		if bool(w.get("later", false)):
			return false
		if not bool(w.whole) or float(w.len) > (ROUND_DOOR_M if not shut_by_hand.is_empty() else LEASH_M):
			if float(rec.get("lost_t", -1.0)) < 0.0:
				rec["lost_t"] = sim_time
			return sim_time - float(rec.lost_t) > (DOOR_PATIENCE_S if w.has("door") and String(_at_doors(rec, String(w.door)).how) != "" else LOSE_S)
	rec["lost_t"] = -1.0
	rec["last_hero"] = hero
	return false


const FROM_HERE_M := 0.8
static var stands_back := true   # (a test plants false)
const BACK_M := 3.4              # how far from him it waits when a shut door is between them: some two metres and a half from the door
const STILL_S := 1.0             # awake, not in reach and on the same spot this long: something low is in the way

## Is there a shut door on the line from `from` to `to` (cells)? Not rock, not a corner: those it goes round.
func _shut_between(from: Vector3, to: Vector3) -> bool:
	var n := maxi(1, int(ceil(from.distance_to(to) / 1.5)))
	for i in n + 1:
		var c := from.lerp(to, float(i) / float(n))
		if paths.in_shut(roundi(c.x), roundi(maxf(from.y, to.y)) + 8, roundi(c.z)):
			return true
	return false


func _go_round(rec: Dictionary, rows: Array) -> bool:
	if paths == null or paths.graph.get_point_count() == 0 or bool(rec.get("lurk", false)) or (rec.ai as MonsterAI).state in [&"telegraph", &"flee"]:
		return false
	var q := _nearest_quarry(rec, rows)
	if q.is_empty():
		return false
	var on: Dictionary = rec.get("way", {})
	if not rec.has("cover") and not on.is_empty() and float(on.len) > 6.0 and sim_time < float(rec.get("look_at", 0.0)) and int(on.i) < (on.way as PackedVector3Array).size() - 1 \
			and _along(rec, on, AI_WALK_MPS * maxf(float(rec.pace), 1.0) * HURRY):
		return true                          # far from him and on its way: it looks up only every LOOK_UP_S
	rec["look_at"] = sim_time + LOOK_UP_S
	var hw := (q.actor as RigActor).global_position
	var hero := world_to_cell(hw)
	var me := Vector3(rec.cell)
	var short := (PLAYER_RADIUS_M + _girth(rec, hw) + STAND_OFF_M) / S + 3.0
	if (rec.get("still_at", Vector3.INF) as Vector3).distance_to(me) > 5.0 or float(rec.attack_t) >= 0.0:
		rec["still_at"] = me
		rec["still_t"] = sim_time
	var held := sim_time - float(rec.get("still_t", sim_time)) > STILL_S and me.distance_to(hero) * S > float(rec.radius) + PLAYER_RADIUS_M + float(rec.reach_m)
	var walled := wall_between(me, hero)
	if _from_archer(rec, hw, hero, walled):
		return true
	if held and not walled and me.distance_to(hero) * S <= (short - 3.0) * S + FROM_HERE_M and not _token_held_by_other(rec, rows):
		# something low keeps it a hand's breadth out of its reach: it strikes from where it is
		var ai0: MonsterAI = rec.ai
		ai0.target_slot = int(q.slot)
		ai0.call("_transition", &"telegraph")
		ai0.telegraph_ticks_left = 1
		rec.hold_t = float(rec.windup_s)
		rec.windup_at = sim_time
		rec.swing_n = int(rec.swing_n) + 1
		rec.lunging = true
		rec["still_t"] = sim_time
		_face(rec, hw)
		return true
	# Near enough to strike and nothing between them: it strikes, whatever its way was. (On its way round it asked for a clear
	# floor right into his own place, which a ledge under his feet never gives: it stood before him and never began.)
	if not walled and me.distance_to(hero) * S <= float(rec.radius) + PLAYER_RADIUS_M + float(rec.reach_m):
		rec["round"] = false
		rec.erase("way")
		return false
	if not walled and paths.walk_clear(me, hero, 0.0 if held or bool(rec.get("round", false)) else short, _wide(rec)):
		rec["round"] = false
		rec.erase("way")
		return false
	rec["round"] = held or bool(rec.get("round", false))
	var w := _way_to(rec, hero)
	var pts: PackedVector3Array = w.way
	if pts.is_empty():
		return false
	# The way ends at a shut door and he is on its other side: it waits a few steps back, looking that way, and is ready when
	# the door opens. (It walked to the way's end and stood with its nose to the wood, to be struck at through it.)
	# (`whole` says a way ends within two metres of him; with a shut door between, that is its end, not him.)
	# (Not one whose way is to that very door: he is there to open it or beat it down.)
	if stands_back and walled and not w.has("door") and not bool(w.get("later", false)) and me.distance_to(hero) * S < BACK_M + 0.4 and pts[-1].distance_to(hero) * S > 0.8 and _shut_between(pts[-1], hero):
		rec["round"] = false
		_face(rec, hw)
		if me.distance_to(hero) * S < BACK_M:
			var off := Vector3(me.x - hero.x, 0.0, me.z - hero.z)
			if off.length() > 0.1:
				rec.cell = _move_clamped(rec, me, me + off.normalized() * (AI_WALK_MPS * 0.7 / AI_HZ / S))
		return true
	if not _along(rec, w, AI_WALK_MPS * maxf(float(rec.pace), 1.0) * (HURRY if float(w.len) > HURRY_M else 1.0)):
		rec["round"] = false                 # as near as there is a way: he is over there
		if w.has("door") and _work_door(rec, String(w.door)):
			return true
		_face(rec, hw)
		return wall_between(me, hero)
	return true


## Cloud DB: shot at by somebody no way leads to (a window, a gap, water, a shut gate). Whoever has a door of his own to
## open opens it and comes (rec.opens, a boss's: DbBossLive._open_for); whoever has none leaves the archer's sight, waits
## there, and comes again when there is a way. Arrows hurt as they always do. True when this step went to that.
const SHOT_S := 4.0              # so long after a hit he counts as shot at
const COVER_S := 10.0            # and so long after the last hit he stays out of sight
const COVER_FAR := 320.0         # cells: how far he goes for it
const COVER_TRIES := 40
static var from_afar := true     # (a test plants false: whom no way leads to him stands and is shot)

func _from_archer(rec: Dictionary, hw: Vector3, hero: Vector3, walled: bool) -> bool:
	var shot := float(rec.get("shot_t", -INF))
	var cover: Dictionary = rec.get("cover", {})
	if not from_afar or (cover.is_empty() and sim_time - shot > SHOT_S):
		return false
	var w := _way_to(rec, hero)
	if bool(w.get("later", false)):
		return not cover.is_empty()
	if bool(w.whole) or (not cover.is_empty() and sim_time - shot > COVER_S):
		rec.erase("cover")
		return false
	if cover.is_empty():
		var opens: Variant = rec.get("opens", null)
		if opens is Callable and (opens as Callable).is_valid() and bool((opens as Callable).call(rec, hero)):
			rec.erase("way")                     # there is a way now
			return false
		if walled:
			return false                         # he is out of the line as he stands
		cover = _cover_from(rec, hero)
		if cover.is_empty():
			return false
		rec["cover"] = cover
	var hidden_at: Vector3 = (cover.way as PackedVector3Array)[-1]
	if not _along(rec, cover, AI_WALK_MPS * maxf(float(rec.pace), 1.0) * HURRY):
		if not walled:
			rec.erase("cover")                   # (the archer has moved, or it could not stand there: another place)
			var bad: Array = rec.get_or_add("cover_bad", [])
			bad.append(hidden_at)
			if bad.size() > 8:
				bad.pop_front()
			return false
		_face(rec, hw)
	return true


## The nearest place a body at `me` can walk to that nobody at `hero` sees: the way there, {} when there is none.
func _cover_from(rec: Dictionary, hero: Vector3) -> Dictionary:
	var me := Vector3(rec.cell)
	var bad: Array = rec.get("cover_bad", [])       # places it stood at and was seen all the same
	var near: Array = []
	for i: int in paths.graph.get_point_ids():
		var at := paths.graph.get_point_position(i)
		var d := at.distance_to(me)
		if d < COVER_FAR:
			near.append([d, i])
	near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]) or (float(a[0]) == float(b[0]) and int(a[1]) < int(b[1])))
	var tried := 0
	for n: Array in near:
		var at := paths.graph.get_point_position(int(n[1]))
		if not wall_between(at, hero) or not _well_hidden(at, hero) or bad.any(func(q: Vector3) -> bool: return q.distance_to(at) < COVER_SPARE):
			continue
		tried += 1
		if tried > COVER_TRIES:
			break
		var pts := paths.way(me, at, _wide(rec))
		if not pts.is_empty() and pts[-1].distance_to(at) < 2.0:
			return {way = pts, i = 0, t = sim_time}
	return {}


## Out of sight with an arm's length to spare on every side: a body sways, and an archer shifts his feet.
const COVER_SPARE := 12.0        # cells

func _well_hidden(at: Vector3, hero: Vector3) -> bool:
	for off: Vector3 in [Vector3(COVER_SPARE, 0.0, 0.0), Vector3(-COVER_SPARE, 0.0, 0.0), Vector3(0.0, 0.0, COVER_SPARE), Vector3(0.0, 0.0, -COVER_SPARE)]:
		if paths.walk_clear(at, at + off) and not wall_between(at + off, hero):
			return false
	return true


const LOOK_UP_S := 0.35
const HURRY := 1.6               # a body that hunts him round a corner goes at a run ...
const HURRY_M := 3.0             # ... until this near, by the way it takes

## One step along a way (`w` as _way_to makes it) at `mps`. False when it stands where the way ends, or cannot go on.
func _along(rec: Dictionary, w: Dictionary, mps: float) -> bool:
	var pts: PackedVector3Array = w.way
	var left := mps / AI_HZ / S
	var me := Vector3(rec.cell)
	var at := me
	if not pts.is_empty():
		w.i = paths.ahead(at, pts, int(w.i), _wide(rec))
	while left > 0.01 and not pts.is_empty():
		if int(w.i) < pts.size() - 1 and at.distance_to(pts[int(w.i)]) < 1.5:
			w.i = paths.ahead(at, pts, int(w.i) + 1, _wide(rec))
		var to := pts[int(w.i)] - at
		to.y = 0.0
		if to.length() < 0.5:
			break
		var step := to.normalized() * minf(minf(left, STRIDE_CELLS), to.length())
		var next := _move_clamped(rec, at, at + step)
		if next.distance_to(at) < 0.01 and _wide(rec) > DungeonPaths.TIGHT:
			var own := _wide(rec)                # between two places with room for it there is a corner without: it squeezes by
			rec["room_c"] = DungeonPaths.TIGHT
			next = _move_clamped(rec, at, at + step)
			rec["room_c"] = own
		if next.distance_to(at) < 0.01:
			break
		rec.yaw = atan2(next.x - at.x, next.z - at.z)
		at = next
		left -= STRIDE_CELLS
	if at.distance_to(me) <= 0.05 and _wide(rec) > DungeonPaths.TIGHT and not bool(w.get("crept", false)) and not pts.is_empty() and not paths.room_at(me, _wide(rec)):
		w["crept"] = true                    # in a nook, stepping to and fro: once a way it feels for a place with room, and goes on from there
		var out := paths.creep(me, _wide(rec))
		if not out.is_empty():
			out.append_array(paths.way(out[-1], pts[-1], _wide(rec)))
			w["way"] = out
			w["i"] = 0
			return true
	rec.cell = at
	return at.distance_to(me) > 0.05


## It has lost him: it goes to where it last knew him, looks about there for LOOK_S, and walks back to its own place.
const LOOK_S := 4.0

func _search(rec: Dictionary) -> void:
	if paths == null or paths.graph.get_point_count() == 0 or bool(rec.get("lurk", false)):
		return
	var h: Dictionary = rec.get("hunt", {})
	if h.is_empty():
		if Vector3(rec.cell).distance_to(Vector3(rec.home)) * S < 0.5:
			return
		h = {way = paths.way(Vector3(rec.cell), Vector3(rec.home), _wide(rec)), i = 0, back = true, look = 0.0}
		rec["hunt"] = h
	if bool(h.back) and rec.has("tells"):
		_tell_others(rec)
	if _goes_through(rec, h):
		return
	if not bool(h.back):
		if _along(rec, h, AI_WALK_MPS * maxf(float(rec.pace), 1.0)):
			return
		h.look = float(h.look) + 1.0 / AI_HZ
		rec.yaw = float(rec.yaw) + sin(float(h.look) * 2.2) * 0.12
		if float(h.look) >= LOOK_S:
			rec["hunt"] = {}
		return
	if not _along(rec, h, AI_WALK_MPS * 0.7):
		rec["hunt"] = {}
		if Vector3(rec.cell).distance_to(Vector3(rec.home)) * S < 1.5 or bool(rec.get("astray", false)):
			rec.home = Vector3(rec.cell)     # (home, or as near to it as it can get)
		rec["astray"] = true
		rec.erase("tells")


## On his way back to his post he rouses whom he passes: they turn to where he lost him, and for TOLD_S they notice
## anybody from farther off. (The lord of the place and those who lie in wait are not his to rouse.)
const TELL_M := 4.0
const TOLD_S := 45.0
const TOLD_K := 1.6

func _tell_others(rec: Dictionary) -> void:
	var me := Vector3(rec.cell)
	for o: Dictionary in occupants:
		if o == rec or not bool(o.alive) or bool(o.awake) or o.has("db_boss") or bool(o.get("lurk", false)) or bool(o.get("dormant", false)) \
				or sim_time < float(o.get("told_until", 0.0)) - TOLD_S * 0.5:
			continue
		var at := Vector3(o.cell)
		if me.distance_to(at) * S > TELL_M or wall_between(me, at):
			continue
		o["told_until"] = sim_time + TOLD_S
		var to: Vector3 = (rec.get("last_hero", me) as Vector3) - at
		o.yaw = atan2(to.x, to.z)


## An awake body does not let the hero walk into its chest: nearer than a sword's length it gives ground, a step at a
## time (not while it reels, for that is when he may close in, nor in the last of its wind-up).
const YIELD_MPS := 1.6

func _keep_off(rows: Array, dt: float) -> void:
	for rec: Dictionary in occupants:
		if not bool(rec.alive) or not bool(rec.awake) or bool(rec.get("lurk", false)) or float(rec.reel_t) > 0.0 \
				or bool(rec.get("lunging", false)) or (float(rec.hold_t) > 0.0 and float(rec.hold_t) < 0.2):
			continue
		var me := cell_to_world(rec.cell)
		for row: Dictionary in rows:
			var actor := row.get("actor") as RigActor
			if actor == null or not is_instance_valid(actor) or actor.is_down() or absf(actor.global_position.y - me.y) > 1.5:
				continue
			var from := Vector3(me.x - actor.global_position.x, 0.0, me.z - actor.global_position.z)
			var want := PLAYER_RADIUS_M + minf(_girth(rec, actor.global_position), 0.8) + STAND_OFF_M - 0.1
			var d := from.length()
			if d >= want or d < 0.05:
				continue
			rec.cell = _move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + from / d * minf(want - d, YIELD_MPS * dt) / S)


# ------------------------------------------------------------------ build

func _build_arenas(built: Dictionary, pal: MonsterPalette) -> void:
	arenas.clear()
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var rooms: Dictionary = built.get("rooms", {})
	var lair_rooms: Dictionary = layout.get("lair_rooms", {})
	for line: Dictionary in (_roster if not _roster.is_empty() else DungeonOccupants.roster_of(built.get("plan", null))):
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
			# The six pallet spots first; then (WS8b) a scan of the floor until three pallets lie, because many
			# warrens' floors are too broken for the six spots (the valley's barrow fitted none).
			var spots: Array[Vector2i] = []
			for k in 6:
				spots.append(Vector2i(14 + (k % 3) * 20, 20 if k < 3 else 52))
			for sz in range(4, 54, 5):
				for sx in range(4, 52, 5):
					spots.append(Vector2i(sx, sz))
			for k in spots.size():
				if k >= 6 and boxes.size() >= 3:
					break
				var bx := spots[k].x
				var bz := spots[k].y
				var b_lo := Vector3i(bx, 2, bz)
				var b_hi := Vector3i(bx + 9, 2, bz + 6)
				var fits := true
				for q: Vector3i in [b_lo, b_hi, Vector3i(b_lo.x, 2, b_hi.z), Vector3i(b_hi.x, 2, b_lo.z), (b_lo + b_hi) / 2]:
					var st := _stand_at(Vector3(a_origin + q))
					if st.x < 0 or st.y != a_origin.y + 2:
						fits = false
						break
				if fits and k >= 6:
					for ob: Array in boxes:
						var o_lo: Vector3i = ob[0]
						var o_hi: Vector3i = ob[1]
						if b_lo.x <= o_hi.x + 2 and b_hi.x >= o_lo.x - 2 and b_lo.z <= o_hi.z + 2 and b_hi.z >= o_lo.z - 2:
							fits = false
							break
				if not fits:
					continue
				reactor.sim.paint_box(b_lo, b_hi, thatch, true)
				boxes.append([b_lo, b_hi])
		arenas[rid] = {reactor = reactor, origin = a_origin, boxes = boxes, fixed = boxes.size(), kind = matter, room_id = rid}


func _spawn_occupants() -> void:
	occupants.clear()
	cramped.clear()
	var led := {}                             # the first body of a hero-room line leads it, and wears its leader's look
	for ln: Dictionary in (_roster if not _roster.is_empty() else DungeonOccupants.ROSTER):
		led[String(ln.species)] = String(ln.get("where", "")) != "hero_room"
	for g: Dictionary in guests:
		led[String(g.species)] = false
	for o: Dictionary in (layout.get("occupants", []) as Array) + guests:
		_spawn_one(o, led)


## One body from its planned row. A scene may add one of its own after setup (the vault's Warden).
func _spawn_one(o: Dictionary, led: Dictionary) -> void:
	var sid := String(o.species)
	var figure := creature_of(sid)
	var st := MonsterLook.stature(figure) if MonsterLook.has(figure) else {}
	var leads := not bool(led.get(sid, true))
	led[sid] = true
	var aged: Array = ["", 1.0]
	if not st.is_empty() and not IMPACT_MATERIAL.has(sid):
		aged = MonsterLook.age(figure, absi(world_seed) / 7 + int(o.uid) * 5, leads, _headroom(o.cell as Vector3i) - 0.15)
	var size_k := float(aged[1])
	var resolved := monster_data.resolve_species(sid) if monster_data != null and monster_data.loaded else {}
	var ai := MonsterAI.new(world_seed, int(o.uid), resolved, monster_data)
	var cell: Vector3i = o.cell
	if paths != null and paths.graph.get_point_count() > 0 and not paths.room_at(Vector3(cell)):
		var roomy := paths.roomy(Vector3(cell))
		if roomy.distance_to(Vector3(cell)) * S < 2.5:
			cell = Vector3i(roomy)       # set down where it could not take a step: to the nearest place it can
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
		radius = float(RADIUS_M.get(sid, clampf(float(st.get("radius", 0.4)) * size_k, 0.22, 2.2))),
		front_m = _front_of(st, size_k),       # a long body: from its middle to its jaws (0: as deep as it is wide)
		age = String(aged[0]),
		figure = figure,
		size_k = size_k,
		height_m = float(st.get("height", 0.0)) * size_k,
		coat = MonsterLook.coat(figure, int(o.uid), leads) if not st.is_empty() else 0,
		leads = leads,
		seen_t = -1.0,               # it has just seen him: how long ago (-1: it is past that)
		swing_n = 0,                 # blows begun, so its two attacks take turns
		pace = 1.0,                  # how fast it goes against MonsterAI's own walk
		arena = String(o.room_id) if arenas.has(String(o.room_id)) else "",
		events_seen = 0,
		ai_steps = 0,
		loot_rolled = false,
		mm_index = -1,
		# WS8b
		rise_s = _hook_seconds(resolved, "reassembles"),
		rise_unless = _hook_unless(resolved, "reassembles"),
		rise_at = -1.0,              # sim_time when the fallen bones stand again (-1: they will not)
		risen = false,               # it rises once
		bones_broken = false,
		rise_anim_t = -1.0,
		lurk = _attack(resolved, "drop").size() > 0,
		special = "",                # "web_shot" | "drop" while its wind-up runs
		special_slot = -1,
		web_cool_t = 0.0,
		burn_acc = 0.0,
		# P3 combat-feel / fight design (data/combat/encounter_tuning.json barrow.species)
		recover_s = 0.0,             # after each blow it holds this long: the opening the player punishes
		reel_s = 0.9,                # a parried or poise-broken occupant reels this long (a riposte opening)
		reel_t = 0.0,
		reel_kind = "",              # "recover" | "staggered"
		poise = 0.0,
		max_poise = 0.0,             # 0: never poise-broken
	}
	_apply_tuning(rec, ai)
	if String(rec.age) != "" and String(rec.age) != "grown":
		_apply_age(rec, ai)
	if PersonFoe.rows().has(sid):
		var of_his: Dictionary = (PersonFoe.rows()[sid] as Dictionary).get(_look_name(rec), {})
		FoeTemper.settle(rec, ai, String(of_his.get("shield", "")), leads, world_seed)
	DelveWits.tune(rec, ai, delve, WAKE_M, LEASH_M)   # cloud DB: the journey's delve setting (no-op when {})
	_give_room(rec)
	occupants.append(rec)


## Bodies that stand in a place too tight for them: [{id, species, room, wants, has}] (cells of DungeonPaths.width_of).
var cramped: Array[Dictionary] = []
var by_width := true                      # tests: false plants the old rule, every body as narrow as a man

## How wide it goes, by its own radius (its figure's `stature`, as large as this one is). It is set down where it has room;
## where its hall has none within ROOM_NEAR_M, or would shut it in (a narrower one gets nearer to the door of the level by
## more than SHUT_IN_M), it goes by the most there is, and is named in `cramped`.
const ROOM_NEAR_M := 2.5
const SHUT_IN_M := 2.5
var _door_c := Vector3.INF               # where the level is come into (cells)

func _give_room(rec: Dictionary) -> void:
	var wants := DungeonPaths.width_of(float(rec.radius))
	rec["room_c"] = DungeonPaths.TIGHT
	if not by_width or wants <= DungeonPaths.TIGHT or paths == null or paths.graph.get_point_count() == 0 or bool(rec.lurk):
		return
	var w := wants
	while w > DungeonPaths.TIGHT:
		var at := Vector3(rec.cell)
		if not paths.room_at(at, w):
			at = paths.roomy(at, w)
		if at.is_finite() and at.distance_to(Vector3(rec.cell)) * S < ROOM_NEAR_M and _gets_out(at, w):
			rec.cell = at
			rec.home = at
			break
		w -= DungeonPaths.TIGHT
	rec["room_c"] = w
	if w < wants:
		cramped.append({id = String(rec.id), species = String(rec.species), room = String(rec.room_id), wants = wants, has = w})


func _gets_out(at: Vector3, w: int) -> bool:
	if not _door_c.is_finite():
		return true
	var free := paths.way(at, _door_c)
	var own := paths.way(at, _door_c, w)
	return free.is_empty() or (not own.is_empty() and own[-1].distance_to(_door_c) * S < free[-1].distance_to(_door_c) * S + SHUT_IN_M)


# ------------------------------------------------------------------ doors shut by hand (SiteDoors)

const DOOR_PATIENCE_S := 14.0           # who can deal with a door does not give the quarry behind it up sooner
const DOOR_ARM_M := 0.6                 # beyond its own girth: near enough to lay a hand on it
var shut_by_hand := {}                  # door id -> {lo, hi (cells), bound}: unlocked, and somebody has pulled it to
var door_hand := Callable()             # (id, rec, &"open" | &"beat", force) -> bool: the way is free


## Somebody has shut a door: no way leads through it, and whoever was coming looks for his way anew.
func door_shut(id: String, lo: Vector3i, hi: Vector3i, bound := false) -> void:
	shut_by_hand[id] = {lo = lo, hi = hi, bound = bound}
	if paths != null and not paths.shut.has(id):
		paths.shut_door(id, lo, hi)
	for rec: Dictionary in occupants:
		rec.erase("way")
		rec.erase("door_t")


## How this one deals with a shut door: {how: &"open" (it has hands) | &"beat" | &"" (it cannot), force}.
func _at_doors(rec: Dictionary, id: String) -> Dictionary:
	var R := SiteDoors.rules()
	var kind := String((rec.ai as MonsterAI).species_data.get("archetype_id", ""))
	if (R.get("hands", []) as Array).has(kind):
		return {how = &"open", force = 0.0}
	var force := float((R.get("beats", {}) as Dictionary).get(kind, 0.0))
	if rec.has("db_boss"):
		return {how = &"beat", force = maxf(force, float(R.get("boss_beats", 0.0)))}       # nothing shuts the lord of the place in
	if force <= 0.0 or bool((shut_by_hand.get(id, {}) as Dictionary).get("bound", false)):
		return {how = &"", force = 0.0}
	return {how = &"beat", force = force}


## The way to the shut door that lies between it and `to`: {way, door} or {}. The nearest by the way round, of those it can come at;
## one it can do nothing with only when there is no other.
func _way_to_door(rec: Dictionary, to: Vector3) -> Dictionary:
	var me := Vector3(rec.cell)
	var best := {}
	var best_l := INF
	for id: String in shut_by_hand:
		var lo := Vector3(shut_by_hand[id].lo)
		var hi := Vector3(shut_by_hand[id].hi)
		var mid := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
		var out := Vector3(1, 0, 0) if hi.x - lo.x < hi.z - lo.z else Vector3(0, 0, 1)
		for s: float in [1.0, -1.0]:
			var foot := mid + out * s * (3.0 + float(rec.radius) / S)
			var pts := paths.way(me, foot, _wide(rec))
			if pts.is_empty() or Vector2(pts[-1].x - foot.x, pts[-1].z - foot.z).length() * S > 1.0 + float(rec.radius):
				continue
			var l := DungeonPaths.length_of(pts) + mid.distance_to(to)
			var rank := l + (1.0e5 if String(_at_doors(rec, id).how) == "" else 0.0)
			if rank < best_l:
				best_l = rank
				best = {way = pts, door = id, len_m = l * S}
	return best


## At the door: he puts his hand to it and opens it after a moment, or it throws itself against it. False when it can do
## neither, or is not there yet.
func _work_door(rec: Dictionary, id: String) -> bool:
	if not shut_by_hand.has(id) or not door_hand.is_valid():
		return false
	var lo := Vector3(shut_by_hand[id].lo)
	var hi := Vector3(shut_by_hand[id].hi)
	var me := Vector3(rec.cell)
	var at := Vector3(clampf(me.x, lo.x, hi.x), me.y, clampf(me.z, lo.z, hi.z))
	if me.distance_to(at) * S > float(rec.radius) + DOOR_ARM_M + 0.3 * 3.0:
		return false
	var d := _at_doors(rec, id)
	if String(d.how) == "":
		return false
	rec.yaw = atan2(at.x - me.x, at.z - me.z) if me.distance_to(at) > 0.1 else float(rec.yaw)
	rec["door_t"] = float(rec.get("door_t", 0.0)) + 1.0 / AI_HZ
	var R := SiteDoors.rules()
	if float(rec.door_t) < float(R.get("opens_after_s" if d.how == &"open" else "beats_every_s", 1.0)):
		return true
	rec["door_t"] = 0.0
	door_hand.call(id, rec, d.how, float(d.force))
	return true


## Nobody is after him now: one with hands who goes to where it last saw him, or home, opens what was shut between.
func _goes_through(rec: Dictionary, h: Dictionary) -> bool:
	if shut_by_hand.is_empty():
		return false
	if not h.has("door"):
		h["door"] = ""
		var pts: PackedVector3Array = h.way
		var to := Vector3(rec.home) if bool(h.back) else rec.get("last_hero", Vector3(rec.home)) as Vector3
		if not _comes_to(pts, to, 2.0):
			var d := _way_to_door(rec, to)
			if not d.is_empty() and _at_doors(rec, String(d.door)).how == &"open":
				h["door"] = String(d.door)
				h["way"] = d.way
				h["i"] = 0
	if String(h.door) == "":
		return false
	if not shut_by_hand.has(String(h.door)):          # open now: the way on is sought anew
		rec["hunt"] = {} if bool(h.back) else {way = paths.way(Vector3(rec.cell), rec.get("last_hero", Vector3(rec.home)), _wide(rec)), i = 0, back = false, look = 0.0}
		return true
	if _along(rec, h, AI_WALK_MPS):
		return true
	if _work_door(rec, String(h.door)):
		return true
	h["door"] = ""
	return false


## A door, gate or seal of the level has opened: the ways lead on, and whoever is too wide for what lies behind is told apart anew.
func door_opened(id: String) -> void:
	if paths == null:
		return
	paths.open_door(id)
	shut_by_hand.erase(id)
	for rec: Dictionary in occupants:
		rec.erase("way")
		if bool(rec.alive) and _wide(rec) > DungeonPaths.TIGHT and not _gets_out(Vector3(rec.cell), _wide(rec)):
			var was := Vector3(rec.cell)
			var home := Vector3(rec.home)
			_give_room(rec)
			rec.cell = was
			rec.home = home


static func _wide(rec: Dictionary) -> int:
	return int(rec.get("room_c", DungeonPaths.TIGHT))


## The name of the coat this body wears (data/creatures/<figure>.json), "" when it has none.
static func _look_name(rec: Dictionary) -> String:
	var names: Array = (CreatureLibrary.spec_of(String(rec.figure)).get("coats", {}) as Dictionary).keys()
	return String(names[int(rec.coat)]) if int(rec.coat) < names.size() else ""


## Metres from the middle of a long body to its jaws, of what its figure states; 0 for one about as long as it is wide.
static func _front_of(st: Dictionary, size_k: float) -> float:
	var l := float(st.get("length", 0.0)) * size_k
	return clampf(l * 0.42, 0.0, 9.0) if l > 3.0 else 0.0


## How far the surface of a body is from its middle on the side toward `p`: its jaws ahead, its flank beside.
func _girth(rec: Dictionary, p: Vector3) -> float:
	var r := float(rec.radius)
	var f := float(rec.front_m)
	if f <= r:
		return r
	var me := cell_to_world(rec.cell)
	var to := Vector2(p.x - me.x, p.z - me.z)
	if to.length() < 0.01:
		return r
	to = to.normalized()
	var c := absf(to.dot(Vector2(sin(float(rec.yaw)), cos(float(rec.yaw)))))
	return 1.0 / sqrt(c * c / (f * f) + (1.0 - c * c) / (r * r))


## A young one has less in it than a grown one of its kind, an ancient one more (its size, not in full measure).
func _apply_age(rec: Dictionary, ai: MonsterAI) -> void:
	var k := pow(clampf(float(rec.size_k), 0.1, 2.0), 0.7)
	ai.max_hp = maxf(20.0, ai.max_hp * k)
	ai.hp = ai.max_hp
	rec.max_poise = float(rec.max_poise) * k
	rec.poise = rec.max_poise
	rec.windup_s = maxf(CombatProfiles.telegraph_min_sec(), float(rec.windup_s) * lerpf(1.0, k, 0.35))
	var sd: Dictionary = ai.species_data.duplicate()
	var st: Dictionary = (sd.get("stats", {}) as Dictionary).duplicate()
	st["damage"] = float(st.get("damage", 10.0)) * lerpf(1.0, k, 0.8)
	sd["stats"] = st
	ai.species_data = sd
	rec.display_name = "%s %s" % [String(rec.age).capitalize(), String(rec.display_name)]


## P3: the barrow's numbers from data/combat/encounter_tuning.json (windup, recover, reel, poise, hp, damage).
func _apply_tuning(rec: Dictionary, ai: MonsterAI) -> void:
	var t := EncounterTuning.species(String(rec.species))
	if t.is_empty():
		t = EncounterTuning.kind(String(ai.species_data.get("archetype_id", "")))
		if t.is_empty():
			return
		rec.pace = maxf(0.1, float(t.get("pace_mps", AI_WALK_MPS)) / AI_WALK_MPS)
	if t.has("windup_s"):
		rec.windup_s = maxf(float(t.windup_s), CombatProfiles.telegraph_min_sec())
	rec.recover_s = float(t.get("recover_s", rec.recover_s))
	rec.reel_s = float(t.get("reel_s", rec.reel_s))
	rec.max_poise = float(t.get("poise", 0.0))
	rec.poise = rec.max_poise
	if t.has("hp"):
		ai.max_hp = float(t.hp)
		ai.hp = ai.max_hp
	if t.has("damage"):
		var sd: Dictionary = ai.species_data.duplicate()
		var st: Dictionary = (sd.get("stats", {}) as Dictionary).duplicate()
		st["damage"] = float(t.damage)
		sd["stats"] = st
		ai.species_data = sd


## How near this player may come before the body notices him.
func wake_radius(_rec: Dictionary, _row: Dictionary) -> float:
	var base := float(_rec.get("wake_m", WAKE_M)) * (TOLD_K if sim_time < float(_rec.get("told_until", -1.0)) else 1.0)   # cloud DB: a delve setting's wits
	return PostHold.wake(self, _rec, _row, base) if _rec.has("asleep") or _rec.has("unaware") or _rec.has("post") else base   # cloud DB: a sleeper, a back turned


## A species' looks as [name, outfits, coat, two-handed], or none.
static func variants_of(sid: String) -> Array:
	if not VARIANTS_LIKE.has(sid):
		return CREATURE_VARIANTS.get(sid, []) as Array
	var like: Array = VARIANTS_LIKE[sid]
	return (CREATURE_VARIANTS[like[0]] as Array).map(func(v: Array) -> Array: return [v[0], v[1], like[1], v[3]])


## The creature-kit figure that stands for a species.
static func creature_of(sid: String) -> String:
	return String(CREATURE_OF.get(sid, sid))


## Metres of clear air over a stand cell, up to the roof.
func _headroom(c: Vector3i) -> float:
	if _vol == null:
		return INF
	var sz := _vol.get_size()
	for dy in range(4, HEADROOM_MAX):
		var y := c.y + dy
		if y >= sz.y:
			break
		if _vol.get_voxel(c.x, y, c.z) != 0:
			return float(dy) * S
	return float(HEADROOM_MAX) * S


## The creature models a roster will be drawn with, made and kept by the library (which holds a lock): on a worker, before
## setup asks for them on the main thread.
static func warm(roster: Array) -> void:
	for line: Dictionary in roster:
		var sid := String(line.get("species", ""))
		var cid := creature_of(sid)
		if not CreatureLibrary.has(cid):
			continue
		var looks: Array = [] if MonsterLook.has(cid) else variants_of(sid)
		if looks.is_empty():
			looks = [["plain", [], "", false]]
		for v: Array in looks:
			var m := CreatureLibrary.get_model(cid, v[1] as Array)
			if is_instance_valid(m):
				m.crowd_mesh()


func _build_visuals(pal: MonsterPalette) -> void:
	var rb := MonsterRigBuilder.new(pal)
	var count_by: Dictionary = {}
	for rec: Dictionary in occupants:
		count_by[rec.species] = int(count_by.get(rec.species, 0)) + 1
	var species := count_by.keys()
	species.sort()
	# Every drawn MultiMesh in the world sits behind a visibility range (the scene budget, P4-06). The faction is
	# only ever seen from inside the barrow: the range is the barrow's whole diagonal, so nothing in it drops out
	# from any spot within, and from the valley (1.4 km off) the sets are skipped before culling.
	var draw_range := maxf((_bounds_hi - _bounds_lo).length(), LEASH_M * 2.0) + 8.0
	for sid: Variant in species:
		var cid := creature_of(String(sid))
		var st := MonsterLook.stature(cid) if MonsterLook.has(cid) else {}
		if not st.is_empty():
			# A monster of the kit: every look is a coat of its one mesh, so a mixed band is one draw call.
			_rig_height[String(sid)] = float(st["height"])
			var mc := CreatureCrowd.make("Occupants_%s" % String(sid), cid, [], int(count_by[sid]), true)
			mc.visibility_range_end = draw_range
			mc.layers |= InteriorView.BODY_LAYER
			add_child(mc)
			_crowds[String(sid)] = mc
			continue
		var rig := rb.build(String(sid), 1 + world_seed % 7, &"none")
		if not bool(rig.get("ok", false)):
			if not variants_of(String(sid)).is_empty():
				rig = {"height_m": 1.72}
			else:
				push_warning("DungeonBestiary: nothing draws %s" % String(sid))
				continue
		_rig_height[String(sid)] = float(rig.get("height_m", 1.4))
		if cid != String(sid) and CreatureLibrary.has(cid):
			# One crowd a look (outfitted figures are one model each); built here, at load, as creatures asks.
			var vs := variants_of(String(sid))
			if vs.is_empty():
				vs = [["plain", [], "", false]]
			for vi in vs.size():
				var v: Array = vs[vi]
				var vc := CreatureCrowd.make("Occupants_%s_%s" % [String(sid), String(v[0])], cid, v[1] as Array, int(count_by[sid]), true)
				vc.layers |= InteriorView.BODY_LAYER
				vc.visibility_range_end = draw_range   # each look's crowd is a MultiMesh too (P4-06)
				add_child(vc)
				var key := "%s#%d" % [String(sid), vi]
				_crowds[key] = vc
				_crowd_coat[key] = maxi(0, Array(vc.model.coats).find(String(v[2])))
				_crowd_2h[key] = bool(v[3])
			continue
		if CreatureLibrary.has(String(sid)):
			# A living creature of the animal kit (game/creatures): moves instead of one frozen pose.
			var crowd := CreatureCrowd.make("Occupants_%s" % String(sid), String(sid), [], int(count_by[sid]), true)
			crowd.visibility_range_end = draw_range   # a crowd is a MultiMesh too (P4-06)
			crowd.layers |= InteriorView.BODY_LAYER        # lit at the rim in the interior view, like the rest
			add_child(crowd)
			_crowds[String(sid)] = crowd
			continue
		var mesh := OccupantBody.bake(rig)
		if mesh == null:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = mesh
		mm.instance_count = int(count_by[sid])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Occupants_%s" % String(sid)
		mmi.layers |= InteriorView.BODY_LAYER              # lit at the rim in the interior view
		mmi.multimesh = mm
		mmi.visibility_range_end = draw_range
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
		cm.vertex_color_is_srgb = true          # MATTER_COLORS are picked by eye; read as linear, straw was near white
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
		_matter_mm.visibility_range_end = draw_range
		add_child(_matter_mm)
	visuals_built = true
	_sync_visuals(0.0)
	_refresh_matter_visual()


# ------------------------------------------------------------------ combat API (mirrors ValleyCombatEncounters)

## WS8c: a spider lurking on the ceiling is hidden: its row is not valid (so lock-on, soft-lock and melee picking
## skip it and no lock marker is drawn on it) until it drops; then the row, and the marker, follow its body.
## Its drop wind-up is still telegraphed: `telegraph_valid` is true while any live body winds up (see
## telegraph_shown), and a lurking row's `feet` are on the ground under it, where the ring is drawn.
func get_lock_on_candidates(_slot: int = 0, _lockable_only := true) -> Array:
	var out: Array = []
	for rec: Dictionary in occupants:
		var ai: MonsterAI = rec.ai
		var pos := _visual_pos(rec)
		var h := _height_of(rec)
		var winding := float(rec.hold_t) > 0.0
		var reeling := float(rec.reel_t) > 0.0
		var st := "windup" if winding else String(ai.state)
		if reeling:
			st = "staggered" if String(rec.reel_kind) == "staggered" else "recover"
		var lurking := bool(rec.alive) and bool(rec.get("lurk", false))
		var feet := cell_to_world(rec["drop_at"] if String(rec.special) == "drop" else rec.cell) if lurking else pos      # (the ring is where it will land)
		out.append({
			"id": String(rec.id),
			"encounter_id": String(rec.id),
			"pos": pos,
			"feet": feet,
			"point": pos + Vector3(0.0, h * 0.6, 0.0),
			"height": h,
			"valid": bool(rec.alive) and not lurking,
			"fallen": not bool(rec.alive),
			"lurking": lurking,
			"telegraph_valid": bool(rec.alive) and winding,
			"kind": String(rec.species),
			"name": String(rec.display_name),
			"hp": ai.hp,
			"max_hp": maxf(ai.max_hp, 1.0),
			"state": st,
			"stagger_t": float(rec.reel_t) if st == "staggered" else 0.0,
			"poise": float(rec.poise),
			"max_poise": float(rec.max_poise),
			"windup_frac": clampf(1.0 - float(rec.hold_t) / _cur_windup(rec), 0.0, 1.0) if winding else 0.0,
			"windup_sec": _cur_windup(rec),
			"swing": String(rec.get("side", "")) if winding else "",
			"heavy": winding and (rec.has("drive") or bool(rec.get("guard_break_blow", false))),   # cloud DB: no guard holds it, shown in the other colour
			"tell": String(rec.get("tell", "")) if winding else "",           # cloud DB: a boss's stroke by name (DbBossLive._shape)
			"gaze_s": maxf(0.0, float(rec.get("gaze_until", 0.0)) - sim_time),    # cloud DB: a gaze lands in so long (the lock lets go)
			"hostile": true,
			"aggro": bool(rec.awake),
			"node": null,
			"impact_material": _impact_of(rec),
			"radius": float(rec.radius),
			"yaw": float(rec.yaw),
			"target_slot": ai.target_slot,
			"boss": rec.has("db_boss"),
		})
	return out


## WS8c: whether the telegraph ring is drawn for a lock-on row (LivingValley._tick_combat_feedback): a valid row
## winding up, or one that may not be locked but whose wind-up must still be read (a lurking spider's drop).
static func telegraph_shown(row: Dictionary) -> bool:
	return (bool(row.get("valid", false)) or bool(row.get("telegraph_valid", false))) and String(row.get("state", "")) == "windup"


func _height_of(rec: Dictionary) -> float:
	if float(rec.get("height_m", 0.0)) > 0.0:
		return float(rec.height_m)
	return float(_rig_height.get(rec.species, 1.2))


## Whose blood a blow on this one draws (CombatFeelHooks): {species, rig when he is drawn as a person, record}.
func blood_of(target_id: String) -> Dictionary:
	for rec: Dictionary in occupants:
		if String(rec.id) == target_id:
			var who := rec.get("person") as PersonFoe
			return {"species": String(rec.species), "rig": who.rig if who != null and who.shown else null, "record": rec}
	return {}


func _impact_of(rec: Dictionary) -> String:
	return String(IMPACT_MATERIAL.get(rec.species, MonsterLook.impact(String(rec.get("figure", "")))))


## For the awareness eye: who here could notice, or has noticed, the player of target row `row` ({slot, gait}) at `pos`:
## [{id, name, dist, notice_m, knows}], by the rule `_step_one` wakes them with. One that lurks unseen is not in it.
func awareness_rows(row: Dictionary, pos: Vector3) -> Array:
	var out: Array = []
	for rec: Dictionary in occupants:
		if not bool(rec.alive) or bool(rec.get("lurk", false)):
			continue
		var d := pos.distance_to(cell_to_world(rec.cell))
		var near := wake_radius(rec, row)
		if not bool(rec.awake) and (d > near * AWARE_FAR or not _knows_of(rec, row, pos)):
			continue
		if bool(rec.awake) and (rec.ai as MonsterAI).target_slot != int(row.get("slot", 0)):
			continue
		out.append({"id": String(rec.id), "name": String(rec.display_name), "dist": d, "notice_m": near, "knows": bool(rec.awake)})
	return out


const AWARE_FAR := 2.5                # the eye looks this many times as far as a body notices him


func is_player_in_combat(slot: int = 0) -> bool:
	for rec: Dictionary in occupants:
		if bool(rec.alive) and bool(rec.awake) and (rec.ai as MonsterAI).target_slot == slot:
			return true
	return false


## Cloud X (V85): the hero who fell here has been carried off: whoever lives goes back to its post and knows nothing of
## `slot` any more. One he had struck used to hunt him for good (`hurt_by_slot`), at any distance: he came down the stair
## again into the same bodies that had felled him. The dead, the opened chests and every wound stay. Returns how many.
func stand_down(slot: int) -> int:
	var n := 0
	for rec: Dictionary in occupants:
		var ai: MonsterAI = rec.ai
		ai.debuffs_by_slot.erase(slot)            # his venom is slept out
		if not bool(rec.alive):
			continue
		if _on_another(rec, slot):
			continue                              # it fights another player, who still stands
		n += 1 if bool(rec.awake) or int(rec.hurt_by_slot) == slot else 0
		rec.awake = false
		rec.hurt_by_slot = -1
		rec["called_slot"] = -1
		rec["rouse_t"] = -1.0
		rec.seen_t = -1.0
		rec["lost_t"] = -1.0
		rec["hunt"] = {}
		rec["astray"] = false
		rec.erase("last_hero")
		rec.special = ""
		rec.special_slot = -1
		rec.hold_t = 0.0
		rec.reel_t = 0.0
		rec.reel_kind = ""
		rec.attack_t = -1.0
		rec.cell = Vector3(rec.home)
		var off := Vector3((arenas[String(rec.arena)] as Dictionary).origin as Vector3i) if String(rec.arena) != "" and arenas.has(String(rec.arena)) else Vector3.ZERO
		ai.cell_pos = Vector3(rec.home) - off
		ai.actors_by_slot.clear()
		ai.aggro_by_slot.clear()
		ai.target_slot = -1
		ai.state = &"idle"
	_dropped.clear()
	return n


## `rec` has its eyes on a player other than `slot`.
static func _on_another(rec: Dictionary, slot: int) -> bool:
	return bool(rec.awake) and (rec.ai as MonsterAI).target_slot >= 0 and (rec.ai as MonsterAI).target_slot != slot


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
		if not bool(rec.alive) or _is_below(rec):
			continue
		var tp := cell_to_world(rec.cell)
		var to := Vector3(tp.x - attacker_pos.x, 0.0, tp.z - attacker_pos.z)
		var dist := to.length()
		if absf(tp.y - attacker_pos.y) > 1.8 or wall_between(Vector3(rec.cell), world_to_cell(attacker_pos)):
			continue
		if want_id != "":
			if String(rec.id) == want_id and dist <= reach + _girth(rec, attacker_pos) + 0.35:
				best = rec
				break
			continue
		if dist > reach + _girth(rec, attacker_pos):
			continue
		if dist > 0.25 and (to / dist).dot(fwd) < cone_cos:
			continue
		if dist < best_d:
			best_d = dist
			best = rec
	if best.is_empty():
		# WS8b: no one standing; a crushing blow on a fallen skeleton's bones scatters them, so it cannot rise.
		var bones := _bones_in_reach(attacker_pos, fwd, reach, cone_cos, want_id)
		if not bones.is_empty() and _dtype_of(moveset) == "crush":
			return _break_bones(bones, "scattered", attacker_slot)
		return {"hit": false, "target_id": "", "damage": 0.0, "hit_stop_ms": 0}
	var raw := float(moveset.get("base_damage", 18.0)) * float(moveset.get("dmg_mult", 1.0))
	return _damage_occupant(best, raw * _silver(best, _dtype_of(moveset), String(moveset.get("material_tier", ""))), _dtype_of(moveset), attacker_slot, fwd, int(moveset.get("hit_stop_ms", 60)), "melee",
		float(moveset.get("poise_damage", 1.0)) * 18.0, moveset.get("contact_point", null))


## An arrow finds a body that had noticed nobody: it cries out as one that has seen him does (it was awake at once, so it never
## did), and those by it who can see it struck come too. Without this a room was shot empty one by one, the others standing by.
const STRUCK_SEEN_M := 9.0
static var planted_deaf := false      # (tests)

func _struck_from_the_dark(rec: Dictionary, slot: int) -> void:
	if planted_deaf:
		return
	DelveWits.call_for_help(occupants, rec, slot, S, "wake")
	for o: Dictionary in occupants:
		if o != rec and bool(o.alive) and not bool(o.awake) and not bool(o.get("lurk", false)) and int(o.get("called_slot", -1)) < 0 \
				and (Vector3(o.cell) - Vector3(rec.cell)).length() * S <= STRUCK_SEEN_M and not parted(Vector3(rec.cell), Vector3(o.cell)):
			o["called_slot"] = slot


func _damage_occupant(rec: Dictionary, raw: float, dtype: String, slot: int, dir: Vector3, hit_stop_ms: int, source: String, poise_dmg := 0.0, contact: Variant = null) -> Dictionary:
	var ai: MonsterAI = rec.ai
	if not ai.actors_by_slot.has(slot):
		ai.set_actor_slot(slot, ai.cell_pos, 100.0)
	else:
		# WS8b: a body that had not noticed the striker (an arrow from the dark, a blow from behind) keeps that
		# slot as inactive; MonsterAI would refuse the damage. Whoever strikes it is plainly there.
		var arow: Dictionary = ai.actors_by_slot[slot]
		if not bool(arow.get("active", true)) or not bool(arow.get("alive", true)):
			arow["active"] = true
			arow["alive"] = true
			arow["hp"] = maxf(1.0, float(arow.get("hp", 1.0)))
	if source != "melee" and source != "room" and source != "matter":
		rec["shot_t"] = sim_time                       # cloud DB: struck from afar (_from_archer)
		if not bool(rec.awake) and bool(rec.alive):
			_struck_from_the_dark(rec, slot)
	rec["caught"] = false                             # (true: the blow rang on his shield; the taken_k below says so)
	var tk: Variant = rec.get("taken_k", null)        # cloud DB: a boss's ward and known weakness (DbBossLive._taken_k)
	if tk is Callable and (tk as Callable).is_valid():
		raw *= float((tk as Callable).call(rec, dtype, slot))
	raw *= float(rec.get("sf_taken", 1.0))            # cloud SK magic: a hide or armour eaten away
	if FoeTemper.blown_below(rec):                    # out of breath: the opening he gives
		raw *= float(FoeTemper.open_k().damage)
		poise_dmg *= float(FoeTemper.open_k().poise)
	var bite := ai.damage_multiplier(dtype) * _silvered
	_silvered = 1.0
	var dealt := ai.apply_damage_from_slot(slot, maxf(1.0, raw), dtype)
	rec.awake = true
	rec.hurt_by_slot = slot
	rec.hurt_t = 0.0
	# P3: a blow that does not break poise does not stop a wind-up (it used to end the hold, so the blow fell at
	# once: unreadable). Breaking poise does: the occupant reels and its attack is called off.
	if float(rec.max_poise) <= 0.0:
		rec.hold_t = 0.0
	var defeated := false
	var loot: Dictionary = {}
	# P3: poise. A body that runs out reels (a riposte opening); a reeling body is not broken again.
	var staggered := false
	if float(rec.max_poise) > 0.0 and poise_dmg > 0.0 and String(rec.reel_kind) != "staggered":
		rec.poise = float(rec.poise) - poise_dmg
		if float(rec.poise) <= 0.0:
			rec.poise = rec.max_poise
			rec.reel_t = float(rec.reel_s)
			rec.reel_kind = "staggered"
			rec.special = ""
			staggered = true
			rec.hold_t = 0.0
			rec.erase("drive")
			if String(ai.state) == "telegraph":
				ai.call("_transition", &"stalk")
	if ai.hp <= 0.0 and bool(rec.alive):
		defeated = true
		rec.alive = false
		rec.corpse_t = 0.0
		kills_by_slot[slot] = int(kills_by_slot.get(slot, 0)) + 1
		loot = _roll_loot(rec, slot)
		_schedule_rise(rec, dtype)
	_hit_seq += 1
	var h := _height_of(rec)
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
		"bite": snappedf(bite, 0.01),
		"hp": snappedf(ai.hp, 0.1),
		"max_hp": ai.max_hp,
		"blocked": bool(rec.caught),
		"guard_broken": false,
		"staggered": staggered,
		"is_headshot": false,
		"defeated": defeated,
		"hit_stop_ms": hit_stop_ms,
		"spark_pos": contact if contact is Vector3 else cell_to_world(rec.cell) + Vector3(0.0, h * 0.6, 0.0),
		"impact_material": _impact_of(rec),
		"loot_drop": loot,
		"source": source,
		"hit_dir": dir,
		"slot": slot,                   # the player slot that struck (site levels count a pack's kills per slot)
	}
	combat_hit.emit(res)
	if defeated and int(loot.get("roll_count", 0)) >= 0 and bool(loot.get("ok", false)):
		loot_rolled.emit(loot)
		notice.emit(_loot_text(rec, loot))
	if not defeated:
		_tell_bite(rec, ai, dtype, bite)
	if defeated and float(rec.rise_at) >= 0.0:
		_say("bones", "The bones twitch on the flagstones. Smash them or burn them, or they will rise.")
	return res


## Silver on what fears a blessing: so many times the blow, for the body's own answer to `dtype` to come out at the silver's
## share of what a blessing does (encounter_tuning barrow.bite.blessed); 1 for steel, and for a body that has nothing to fear.
var _silvered := 1.0
func _silver(rec: Dictionary, dtype: String, tier: String) -> float:
	if tier != "silvered":
		return 1.0
	var weak: Dictionary = ((rec.ai as MonsterAI).species_data.get("matter", {}) as Dictionary).get("weak", {})
	var own := (rec.ai as MonsterAI).damage_multiplier(dtype)
	var want := float(weak.get("sanctity", 0.0)) * float(EncounterTuning.bite().get("blessed", 0.0))
	_silvered = want / own if own > 0.001 and want > own else 1.0
	return _silvered


## A bolt goes through bone, hide and plate that turn an arrow: so many times the blow.
func _through(rec: Dictionary, dtype: String, pierce: float) -> float:
	var own := (rec.ai as MonsterAI).damage_multiplier(dtype)
	if own >= 1.0 or own <= 0.001 or String((rec.ai as MonsterAI).species_data.get("archetype_id", "")) in (EncounterTuning.bite().get("bolt_not", []) as Array):
		return 1.0
	_silvered = lerpf(own, 1.0, clampf(pierce, 0.0, 0.9)) / own
	return _silvered


## He is told, once a level and kind, that a body hardly feels what he strikes it with, and what it has to fear.
var _bites := {}                     # species|dtype -> such blows so far
func _tell_bite(rec: Dictionary, ai: MonsterAI, dtype: String, bite: float) -> void:
	var cfg := EncounterTuning.bite()
	if cfg.is_empty() or bite > float(cfg.told_at) or not (cfg.with as Dictionary).has(dtype):
		return
	var key := "%s|%s" % [rec.species, dtype]
	_bites[key] = int(_bites.get(key, 0)) + 1
	if int(_bites[key]) != int(cfg.told_after):
		return
	var weak: Dictionary = (ai.species_data.get("matter", {}) as Dictionary).get("weak", {})
	var fears: Array = weak.keys().filter(func(k: String) -> bool: return (cfg.fears as Dictionary).has(k) and float(weak[k]) >= float(cfg.from_k))
	fears.sort_custom(func(a: String, b: String) -> bool: return float(weak[a]) > float(weak[b]) if weak[a] != weak[b] else a < b)
	var words := PackedStringArray(fears.slice(0, 2).map(func(k: String) -> String: return String(cfg.fears[k])))
	notice.emit(String(cfg.line) % [String(rec.display_name) if rec.has("db_boss") else "The " + String(rec.display_name).to_lower(), String(cfg.with[dtype])] + (String(cfg.fear) % String(cfg["and"]).join(words) if not words.is_empty() else ""))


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
				"found_place": "Hollowbone Barrow",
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
	# cloud DB: the same thing several times over is said once with its number, and a lord by his name as it is written
	var said: Array[String] = []
	for b: String in bits:
		if not said.has(b):
			said.append(b)
	for i in said.size():
		var n := bits.count(said[i])
		if n > 1:
			said[i] = "%d × %s" % [n, said[i]]
	var nm := String(rec.display_name)
	var who := nm if rec.has("db_boss") and nm != nm.to_lower() else "The " + nm.to_lower().trim_prefix("the ")
	if said.is_empty():
		return "%s falls. It carried nothing of worth." % who
	return "%s falls. You take: %s." % [who.left(1).to_upper() + who.substr(1), ", ".join(said)]


# ------------------------------------------------------------------ tick

## Ticks the faction against `rows` = [{slot, actor: RigActor, untouchable: bool}] (the valley's player rows).
## `frozen` (hit-stop) holds every body for the frame. Returns {player_damage_applied, events}.
## Tools only (combat-feel round twelve): the occupants hold still, as under a menu. Disabling this node's processing
## does not do it, for the host (the valley, the vault) ticks it; with that alone the "frozen" foes went on striking.
var hold_still := false


func tick_combat(dt: float, rows: Array, frozen := false) -> Dictionary:
	var out := {"player_damage_applied": 0.0, "events": []}
	if frozen or hold_still or dt <= 0.0:
		_sync_visuals(0.0)
		return out
	sim_time += dt
	_rows = rows
	_hero_shoves(rows)
	var due: Array[Dictionary] = []
	for row: Dictionary in rows:
		var ra := row.get("actor") as RigActor
		if ra != null and is_instance_valid(ra):
			_slot_by_actor[ra.actor_id] = int(row.get("slot", 0))
	for rec: Dictionary in occupants:
		if not bool(rec.alive) and float(rec.rise_at) >= 0.0 and sim_time >= float(rec.rise_at):
			_rise(rec)
		if float(rec.rise_anim_t) >= 0.0:
			rec.rise_anim_t += dt
			if float(rec.rise_anim_t) >= RISE_ANIM_S:
				rec.rise_anim_t = -1.0
		if float(rec.hold_t) > 0.0:
			rec.hold_t = maxf(0.0, float(rec.hold_t) - dt)
			if rec.has("charge"):
				_run_at(rec, rows, dt)
			if bool(rec.get("lunging", false)) and float(rec.hold_t) <= OccupantBody.STRIKE_S:
				_hop_in(rec, rows)                   # the lunge carries it in with the strike, not after it
			if float(rec.hold_t) <= 0.0 and bool(rec.alive) and (String(rec.special) != "" or (rec.ai as MonsterAI).state == &"telegraph"):
				due.append(rec)
		elif rec.has("charge"):
			_end_charge(rec)                         # struck out of it
		if rec.has("over"):
			rec.over.t = float(rec.over.t) + dt
			if bool(rec.alive) and float(rec.over.t) >= float(rec.over.whole):
				rec.erase("over")
		_set_spear(rec, rows, dt, out)
		_net_tick(rec, dt)
		if float(rec.reel_t) > 0.0:
			rec.reel_t = maxf(0.0, float(rec.reel_t) - dt)
			if float(rec.reel_t) <= 0.0:
				rec.reel_kind = ""
				rec.poise = rec.max_poise
		if float(rec.attack_t) >= 0.0:
			rec.attack_t += dt
			if float(rec.attack_t) > 0.35:
				rec.attack_t = -1.0
		if float(rec.seen_t) >= 0.0:
			rec.seen_t += dt
			if float(rec.seen_t) > NOTICE_S or int(rec.hurt_by_slot) >= 0:
				rec.seen_t = -1.0
		if float(rec.get("rouse_t", -1.0)) >= 0.0:
			rec.rouse_t = float(rec.rouse_t) + dt
			if float(rec.rouse_t) > ROUSE_S or int(rec.hurt_by_slot) >= 0:
				rec.rouse_t = -1.0                        # up, and it knows who it was (a blow in the meantime ends the pause)
				if int(rec.hurt_by_slot) < 0:
					rec.hurt_by_slot = int(rec.rouse_slot)
		if float(rec.hurt_t) >= 0.0:
			rec.hurt_t += dt
			if float(rec.hurt_t) > 0.25:
				rec.hurt_t = -1.0
		if float(rec.corpse_t) >= 0.0 and not bool(rec.get("dormant", false)):
			rec.corpse_t += dt
		if bool(rec.get("waking", false)) and not bool(rec.get("stir_said", false)) and sim_time >= float(rec.rise_at) - STIR_S:
			rec.stir_said = true
			stirring.emit(String(rec.id), cell_to_world(rec.cell as Vector3))
	# P3: the blow falls on the tick its wind-up ends (the drawn strike ends there too), not on the AI's next 10 Hz step.
	for rec: Dictionary in due:
		_step_one(rec, rows, out, false)
		if rec.has("charge"):
			_end_charge(rec)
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
	_ways_sought = 0
	var sensed_this_step := false
	for rec: Dictionary in occupants:
		if _step_one(rec, rows, out, not sensed_this_step):
			sensed_this_step = true
	_keep_apart()
	_keep_off(rows, 1.0 / AI_HZ)


## P3: awake bodies do not stand in one another: each pair is eased apart to their radii and APART_M more (one whose
## blow is wound up keeps its ground), so a pack reads as that many figures.
const APART_M := 0.5
const AI_WALK_MPS := 1.5              # MonsterAI's step at 10 Hz (2.4 cells)
const STRIDE_CELLS := 2.4             # a faster body is walked in pieces no longer than this, so it never skips a wall

func _keep_apart() -> void:
	for i in occupants.size():
		var a: Dictionary = occupants[i]
		if not bool(a.alive) or not bool(a.awake) or bool(a.get("lurk", false)):
			continue
		for j in range(i + 1, occupants.size()):
			var b: Dictionary = occupants[j]
			if not bool(b.alive) or not bool(b.awake) or bool(b.get("lurk", false)):
				continue
			var d := Vector3(float(b.cell.x) - float(a.cell.x), 0.0, float(b.cell.z) - float(a.cell.z))
			var want := (float(a.radius) + float(b.radius) + APART_M) / S
			var gap := d.length()
			if gap >= want or absf(float(b.cell.y) - float(a.cell.y)) > 12.0:
				continue
			var dir := d / gap if gap > 0.01 else Vector3(1.0, 0.0, 0.0).rotated(Vector3.UP, float(a.uid))
			var push := minf(want - gap, 2.4 / AI_HZ / S) * 0.5
			if float(a.hold_t) <= 0.0:
				a.cell = _move_clamped(a, Vector3(a.cell), Vector3(a.cell) - dir * push)
			if float(b.hold_t) <= 0.0:
				b.cell = _move_clamped(b, Vector3(b.cell), Vector3(b.cell) + dir * push)


## One occupant's AI step. Returns true when it sensed its lair's matter (at most one body a step may: `may_sense`).
func _step_one(rec: Dictionary, rows: Array, out: Dictionary, may_sense: bool) -> bool:
	if not bool(rec.alive) or bool(rec.get("db_seated", false)):      # cloud DB: a boss on his seat waits for who comes in
		return false
	if float(rec.hold_t) > 0.0 or float(rec.rise_anim_t) >= 0.0 or float(rec.reel_t) > 0.0 or float(rec.get("brace_t", 0.0)) > 0.0 or rec.has("over"):
		return false
	if String(rec.special) != "":
		_resolve_special(rec, rows, out)    # its wind-up has run: the spit flies, or it drops
		return false
	if float(rec.get("rouse_t", -1.0)) >= 0.0:
		if float(rec.rouse_t) >= ROUSE_TURN_S:
			_face(rec, _actor_pos(int(rec.rouse_slot), rows, rec))
		return false
	var ai: MonsterAI = rec.ai
	var arena: Dictionary = arenas.get(String(rec.arena), {}) if String(rec.arena) != "" else {}
	var a_off := Vector3(arena.origin as Vector3i) if not arena.is_empty() else Vector3.ZERO
	# Who it can see: players within the wake radius (or whoever hurt it), within the leash.
	# MonsterAI measures reach centre to centre; it is shown the near surface of the player's body instead
	# (player capsule + this body's radius closer), so it closes to contact and strikes from there.
	var any := false
	var first_slot := -1
	var my_w := cell_to_world(rec.cell)
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		var slot := int(row.get("slot", 0))
		if actor == null or not is_instance_valid(actor):
			continue
		var d := actor.global_position.distance_to(my_w)
		var leash := float(rec.get("leash_m", LEASH_M))   # cloud DB: a delve setting's wits; a body called by a cry comes too
		var noticed := (d <= wake_radius(rec, row) and (bool(rec.awake) or _knows_of(rec, row, actor.global_position))) or (bool(rec.awake) and d <= leash) or int(rec.hurt_by_slot) == slot \
			or (int(rec.get("called_slot", -1)) == slot and d <= leash + float(rec.get("call_m", 0.0)))
		if noticed and first_slot < 0:
			first_slot = slot
		var active := noticed and not bool(row.get("untouchable", false)) and not actor.is_down()
		var gap := (PLAYER_RADIUS_M + _girth(rec, actor.global_position) + STAND_OFF_M) / S
		var pc := world_to_cell(actor.global_position)
		var flat := Vector3(pc.x - float(rec.cell.x), 0.0, pc.z - float(rec.cell.z))
		var surf := pc - flat.normalized() * minf(gap, flat.length()) if flat.length() > 0.01 else pc
		# He stands lower or higher in reach of its arm (in the water below a brink, on a ledge): MonsterAI would count the
		# height as distance and walk at him for ever.
		if absf(pc.y - float(rec.cell.y)) > 2.0 and pc.distance_to(Vector3(rec.cell)) * S <= float(rec.radius) + PLAYER_RADIUS_M + float(rec.reach_m):
			surf.y = float(rec.cell.y)
		ai.set_actor_slot(slot, surf - a_off, maxf(actor.hp, 0.0), false, active)
		if actor.vitals != null:    # b-combat-sys: a winded hero is pressed (ai_reactions press_the_winded)
			(ai.actors_by_slot[slot] as Dictionary)["stamina_frac"] = actor.vitals.stamina / maxf(actor.vitals.max_stamina, 1.0)
		if active:
			any = true
	if any and bool(rec.awake) and paths != null and _lost_him(rec, rows):
		any = false
	if not any:
		if bool(rec.awake) and rec.has("last_hero") and paths != null:
			rec["hunt"] = {way = paths.way(Vector3(rec.cell), rec.last_hero, _wide(rec)), i = 0, back = false, look = 0.0}
			rec["astray"] = false
		if bool(rec.awake):
			rec["tells"] = true
		rec.awake = false
		rec["lost_t"] = -1.0
		_search(rec)
		return false
	rec["hunt"] = {}
	rec.erase("tells")
	if not bool(rec.awake) and not IMPACT_MATERIAL.has(String(rec.species)) and float(rec.seen_t) < 0.0 and int(rec.hurt_by_slot) < 0 \
			and MonsterLook.clips(String(rec.figure)).has("notice"):
		rec.seen_t = 0.0                  # it stops, and lets him know it has seen him
	if not bool(rec.awake) and first_slot >= 0:
		DelveWits.call_for_help(occupants, rec, first_slot, S, "wake")   # cloud DB: a cry wakes its kin (call_m 0: none)
	rec.awake = true
	if float(rec.seen_t) >= 0.0:
		_face(rec, _nearest_pos(rec, rows))
		return false
	if rec.has("post") and PostHold.step(self, rec, rows):      # cloud DB: one that keeps a post stands to it, and looses from there
		return false
	# (no spitting through a wall: who has one before him goes round it first)
	var walled := not bool(rec.get("lurk", false)) and wall_between(Vector3(rec.cell), world_to_cell(_nearest_pos(rec, rows)))
	if not walled and _begin_special(rec, rows):
		return false
	if _under_fire(rec, rows):
		return false
	if _go_round(rec, rows):
		return false
	# P3 attack token: while another occupant winds up or strikes, or within the gap after a blow, one that is
	# already in reach holds its ground instead of starting a wind-up of its own (data: encounter_tuning barrow).
	# (a body whose wind-up has been shown strikes on time: the token only stops a new wind-up starting)
	var behind := (rec.ai as MonsterAI).state != &"telegraph" and _behind_a_watchful(rec, rows)
	rec["behind_s"] = float(rec.get("behind_s", 0.0)) + 1.0 / AI_HZ if behind else 0.0
	if behind and float(rec.behind_s) > BEHIND_S:
		behind = false                    # it had no room to come round to his side, and he has not turned: it strikes
	if (rec.ai as MonsterAI).state != &"telegraph" and (_token_held_by_other(rec, rows) or behind):
		if not _press_side(rec, rows):    # (round to where he can be driven from, if he stands badly)
			_flank_step(rec, rows)        # a pack species circles to the hero's side while it waits
		return false
	if (rec.ai as MonsterAI).state != &"telegraph" and _step_round(rec, rows):
		return false
	if _try_charge(rec, rows) or _try_lunge(rec, rows):
		return false
	var before := Vector3(rec.cell)
	ai.cell_pos = before - a_off
	# The lair's matter is sensed at most once per AI step across the whole faction, and by each body at most
	# every REACTOR_EVERY-th of its steps: MonsterAI reads a 17-cell cube around itself each time it is given
	# the reactor (about 2 ms), so a step without it stays cheap and no frame carries two.
	var sensed := false
	var reactor: SimReactor = null
	rec.ai_steps = int(rec.ai_steps) + 1
	if not arena.is_empty() and may_sense and int(rec.ai_steps) >= REACTOR_EVERY:
		reactor = arena.get("reactor", null)
		rec.ai_steps = 0
		sensed = true
	var venom := {}                         # slot -> what he had in his blood before this step (a bite that misses adds none)
	for vs: int in ai.debuffs_by_slot:
		venom[vs] = int((ai.debuffs_by_slot[vs] as Dictionary).get("venom", 0))
	rec["venom_was"] = venom
	var res := ai.step_tick(reactor)
	var wanted := ai.cell_pos + a_off
	if is_equal_approx(_pace_of(rec), 1.0):
		rec.cell = _move_clamped(rec, before, wanted)
	else:
		_walk(rec, before, wanted)
	ai.cell_pos = Vector3(rec.cell)        # MonsterAI keeps dungeon cells between steps
	var st := String(res.get("state", "idle"))
	_at_bay(rec, rows, st)
	if st == "flee" and ai.target_slot >= 0:
		DelveWits.call_for_help(occupants, rec, ai.target_slot, S, "flee")   # cloud DB: it falls back crying for its kin
	if st == "telegraph":
		_plan_drive(rec, rows)
		rec.hold_t = _cur_windup(rec)       # the wind-up the player can read and answer
		var tell := DelveWits.callout_line(rec)   # cloud DB: a kind setting calls the heavy blow
		if tell != "":
			_say("delve_tell", tell)
		rec["blows"] = int(rec.get("blows", 0)) + 1
		rec["side"] = OccupantBody.side_of(rec, int(rec.blows)) if not rec.has("drive") else &""      # bones and goblins cut from a side (&"" the others)
		rec.swing_n = int(rec.swing_n) + 1
		rec.windup_at = sim_time
		# b-combat-sys: a monster that saw the player roll early holds its wind-up longer (ai_reactions delay).
		rec.hold_t = float(rec.hold_t) + float(ai.pending_reaction.get("delay_f", 0)) / float(CombatSysData.tick_hz())
	# Face the quarry.
	if ai.target_slot >= 0 and ai.actors_by_slot.has(ai.target_slot):
		var tp: Vector3 = (ai.actors_by_slot[ai.target_slot] as Dictionary).pos
		tp += a_off
		var to := tp - Vector3(rec.cell)
		if Vector2(to.x, to.z).length() > 0.5:
			rec.yaw = atan2(to.x, to.z)
	_consume_events(rec, rows, out, reactor, a_off)
	_apply_venom(ai, rows)                 # (after the blow is judged: _consume_events takes back what a miss left)
	return sensed


## A shot struck it or went close by it: it knows it is being shot at.
const UnderFire := preload("res://combat/under_fire.gd")
const SHOT_PAST_M := 14.0            # so far back along its flight a shot was heard going by

func _note_shot(at: Vector3, dir: Vector3, struck: Dictionary) -> void:
	var near := float(EncounterTuning.under_fire().get("near_miss_m", 0.0))
	if not struck.is_empty():
		struck["shot_t"] = sim_time
	if near <= 0.0:
		return
	for r: Dictionary in occupants:
		if not bool(r.alive) or not bool(r.awake) or is_same(r, struck):
			continue
		var c := _body_pos(r) + Vector3.UP * _height_of(r) * 0.5
		var p := Geometry3D.get_closest_point_to_segment(c, at - dir * SHOT_PAST_M, at)
		if p.distance_to(c) <= near + float(r.radius) and not parted(world_to_cell(p) * Vector3(1, 0, 1) + Vector3(0, r.cell.y, 0), Vector3(r.cell)):
			r["shot_t"] = sim_time


## Shot at from afar it does not walk up the line of the shots (the bow felled two of three before they came near): it comes
## on faster, the nimble ones slantwise from side to side. True when it has moved. Whom no way leads to him goes out of his
## sight (_from_archer). Data: encounter_tuning barrow.under_fire.
func _under_fire(rec: Dictionary, rows: Array) -> bool:
	if not rec.has("shot_t") or paths == null or rec.has("db_boss") or bool(rec.get("lurk", false)):
		return false
	var cfg := EncounterTuning.under_fire()
	if cfg.is_empty() or sim_time - float(rec.shot_t) > float(cfg.hold_s):
		return false
	var ai: MonsterAI = rec.ai
	var kind := String(ai.species_data.get("archetype_id", ""))
	if ai.state in [&"telegraph", &"flee"] or (cfg.heedless as Array).has(kind):
		return false
	var q := _nearest_quarry(rec, rows)
	if q.is_empty():
		return false
	var hw := (q.actor as RigActor).global_position
	var hero := world_to_cell(hw)
	var me := Vector3(rec.cell)
	if me.distance_to(hero) * S < float(cfg.near_m) or parted(me, hero):
		return false
	var short := (PLAYER_RADIUS_M + _girth(rec, hw) + STAND_OFF_M) / S + 3.0
	return paths.walk_clear(me, hero, short, _wide(rec)) \
			and _come_weaving(rec, hero, AI_WALK_MPS * maxf(float(rec.pace), 1.0) * float(cfg.hurry), cfg, (cfg.weave as Array).has(kind))


func _come_weaving(rec: Dictionary, hero: Vector3, mps: float, cfg: Dictionary, weaves: bool) -> bool:
	var me := Vector3(rec.cell)
	var on := (hero - me) * Vector3(1, 0, 1)
	if on.length() < 1.0:
		return false
	var side := 0.0
	if weaves:
		side = UnderFire.side(rec, sim_time, cfg)
	for s: float in [side, -side] if weaves else [0.0]:
		var dir := on.normalized().rotated(Vector3.UP, s * float(cfg.weave_rad))
		var at := me
		var left := mps / AI_HZ / S
		while left > 0.01:
			var next := _move_clamped(rec, at, at + dir * minf(left, STRIDE_CELLS))
			if next.distance_to(at) < 0.01:
				break
			at = next
			left -= STRIDE_CELLS
		if at.distance_to(me) * S > mps / AI_HZ * 0.5 and at.distance_to(hero) < me.distance_to(hero):
			rec.cell = at
			rec.yaw = atan2(at.x - me.x, at.z - me.z)
			if s != side:
				rec["weave_side"] = s            # a wall on that side: it goes to the other
			return true
	return false


## A body that flees at the last of its health and gets nowhere for BAY_S with him before it turns and fights for BAY_FIGHT_S.
const BAY_S := 0.8
const BAY_M := 3.0
const BAY_FIGHT_S := 4.0

func _at_bay(rec: Dictionary, rows: Array, st: String) -> void:
	var me := Vector3(rec.cell)
	if st != "flee" or (rec.get("bay_at", Vector3.INF) as Vector3).distance_to(me) * S > 0.4:
		rec["bay_at"] = me
		rec["bay_t"] = sim_time
	elif sim_time - float(rec.bay_t) > BAY_S and _nearest_pos(rec, rows).distance_to(cell_to_world(rec.cell)) < BAY_M:
		(rec.ai as MonsterAI).cornered_steps = int(BAY_FIGHT_S * AI_HZ)
		rec["bay_t"] = sim_time


## A body quicker or slower than MonsterAI's walk goes its own pace along the same way, in pieces short enough that no
## wall is stepped over, and never past where its quarry's body begins.
func _walk(rec: Dictionary, before: Vector3, wanted: Vector3) -> void:
	var d := Vector3(wanted.x - before.x, 0.0, wanted.z - before.z)
	var left := d.length() * _pace_of(rec)
	if left < 0.01:
		rec.cell = _move_clamped(rec, before, wanted)
		return
	var ai: MonsterAI = rec.ai
	if ai.target_slot >= 0 and ai.actors_by_slot.has(ai.target_slot) and ai.state != &"flee":
		var tp: Vector3 = (ai.actors_by_slot[ai.target_slot] as Dictionary).pos
		var a_off := before - (ai.cell_pos - (wanted - before))
		var to := Vector3(tp.x + a_off.x - before.x, 0.0, tp.z + a_off.z - before.z).length()
		left = minf(left, maxf(0.0, to - 2.0))
	var dir := d.normalized()
	var at := before
	while left > 0.01:
		var step := minf(left, STRIDE_CELLS)
		var next := _move_clamped(rec, at, at + dir * step)
		if next.distance_to(at) < 0.01:
			break
		at = next
		left -= step
	rec.cell = at


func _nearest_pos(rec: Dictionary, rows: Array) -> Vector3:
	var me := cell_to_world(rec.cell)
	var best := me + Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
	var bd := INF
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor != null and is_instance_valid(actor) and actor.global_position.distance_to(me) < bd:
			bd = actor.global_position.distance_to(me)
			best = actor.global_position
	return best


## MonsterAI walks straight at its quarry (the near surface of the player's body, so it stops at contact); here
## the step is kept on the walkable flood, sliding along walls by trying the step turned ±45° and ±90°. A wide body goes
## only where it has room for its shoulders; one that stands in a tight place (an old save, a shove) may go on to where it
## has as much or more, and toward the way out.
func _move_clamped(_rec: Dictionary, from: Vector3, to: Vector3) -> Vector3:
	var w := _wide(_rec) if paths != null else DungeonPaths.TIGHT
	var has := paths.room(from, w) if w > DungeonPaths.TIGHT else w
	var way_out := paths.out_of(from, w) if has < w else Vector3.INF
	var delta := Vector3(to.x - from.x, 0.0, to.z - from.z)
	var shut := paths != null and not paths.shut.is_empty()
	if delta.length() < 0.01:
		var s0 := _stand_at(from)
		return Vector3(from.x, float(s0.y), from.z) if s0.x >= 0 else from
	for ang: float in [0.0, PI / 4.0, -PI / 4.0, PI / 2.0, -PI / 2.0]:
		var d := delta.rotated(Vector3.UP, ang)
		var cand := from + d
		var s := _stand_at(cand)
		if s.x >= 0 and _stand_at(Vector3(s) + Vector3(3, 0, 0)).x >= 0 and _stand_at(Vector3(s) - Vector3(3, 0, 0)).x >= 0 \
				and _stand_at(Vector3(s) + Vector3(0, 0, 3)).x >= 0 and _stand_at(Vector3(s) - Vector3(0, 0, 3)).x >= 0:
			var next := Vector3(cand.x, float(s.y), cand.z)
			if _rec.has("post") and not PostHold.may_step(_rec, from, next):
				continue                         # cloud DB: it does not leave its post
			if not _shoving and not place.keeps(cell_to_world(from), cell_to_world(next), false):
				continue
			if w > DungeonPaths.TIGHT and not paths.room_at(next, w) and (has >= w or (paths.room(next, w) < has
					and not (way_out.is_finite() and next.distance_squared_to(way_out) < from.distance_squared_to(way_out)))):
				continue
			if shut and paths.shut_between(from, next):
				continue                     # (a long step or a leap does not carry it over a thin leaf)
			return next
	if shut:
		var off := paths.off_leaf(from)          # the leaf holds it: out, to its own side
		if off.is_finite():
			_rec["leaf_out"] = off
		elif _rec.has("leaf_out") and not paths.room_at(from):
			off = _rec.leaf_out                  # (clear of the wood already, on his way through a tight place)
		if off.is_finite():
			var o := from.move_toward(off, maxf(delta.length(), 1.0))
			return Vector3(o.x, off.y, o.z)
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
				_token_free_at = sim_time + float(rec.get("gap_k", 1.0)) * float(EncounterTuning.species(String(rec.species)).get("pack_gap_s",
					EncounterTuning.encounter("barrow").get("gap_between_attackers_s", 0.0)))   # cloud DB: gap_k, a setting's wits
				if actor != null and is_instance_valid(actor):
					var info := _blow(rec, actor, float(ev.get("dmg", 10.0)), bool(ev.get("guard_break", false)))
					(out.events as Array).append(info)
					# MonsterAI poisons whoever it bites at: only fangs that went in do (not a dodged bite, a miss or a guard).
					var bitten: Dictionary = ai.debuffs_by_slot.get(slot, {})
					if not bitten.is_empty() and not String(info.get("result", "")) in ["hit", "downed", "killed"]:
						bitten["venom"] = mini(int(bitten.get("venom", 0)), maxi(0, int((rec.get("venom_was", {}) as Dictionary).get(slot, 0)) - 1))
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


const UNDER_RIDER_M := 1.4

func _blow(rec: Dictionary, target: RigActor, dmg: float, guard_break := false) -> Dictionary:
	var driven: Dictionary = rec.get("drive", {})
	rec.erase("drive")
	var at := cell_to_world(rec.cell)
	var tp := target.global_position
	var push := Vector3(tp.x - at.x, 0.0, tp.z - at.z)
	var dist := push.length()
	if bool(rec.get("lunging", false)):
		_hop_to(rec, tp)
		at = cell_to_world(rec.cell)
		push = Vector3(tp.x - at.x, 0.0, tp.z - at.z)
		dist = push.length()
	var h := _height_of(rec)
	var hit_pt := tp + Vector3(0.0, 1.1, 0.0)
	var base := {
		"attacker_id": String(rec.id), "attacker_name": String(rec.display_name), "species": String(rec.species),
		"hit_pos": hit_pt, "spark_pos": at + Vector3(0.0, h * 0.6, 0.0) + push.normalized() * 0.3 if dist > 0.01 else hit_pt,
	}
	# cloud DB, a boss's named stroke: its own reach, and the line it was committed to (DbBossFight.stroke)
	var cone := float(rec.get("blow_cone_deg", 0.0))
	var off_line := cone > 0.0 and dist > 0.01 and absf(angle_difference(float(rec.get("blow_yaw", rec.yaw)), atan2(push.x, push.z))) > deg_to_rad(cone * 0.5)
	if cone > 0.0:
		rec.yaw = float(rec.get("blow_yaw", rec.yaw))      # the AI turns to the hero as it strikes: the committed line stands
	if off_line or dist > float(rec.reach_m) + float(rec.get("blow_reach_add_m", 0.0)) + _girth(rec, tp) + PLAYER_RADIUS_M + 0.35 \
			or wall_between(Vector3(rec.cell), world_to_cell(tp)):
		base["result"] = "missed"
		base["hp_lost"] = 0.0
		if rec.has("db_boss") and float(rec.recover_s) > 0.0:
			rec.reel_t = opening_s(rec, true)
			rec.reel_kind = "recover"
		_tire(rec)
		enemy_attack_resolved.emit(base)
		return base
	# A beast no taller than her belly has the horse, not the man on her; a bear or a troll reaches him.
	var mount := target.carrier as HorseBody
	if mount != null and h < UNDER_RIDER_M:
		base["result"] = "mount"
		base["hp_lost"] = 0.0
		base["mount_lost"] = mount.wounds.bite(dmg, push.normalized() if dist > 0.01 else Vector3.FORWARD, mount.global_position + Vector3(0.0, 0.9, 0.0) - push.normalized() * 0.3)
		if float(rec.recover_s) > 0.0:
			rec.reel_t = float(rec.recover_s)
			rec.reel_kind = "recover"
		return base
	var counter := EncounterTuning.counter_mult(target, sim_time - float(rec.get("windup_at", sim_time - float(rec.windup_s))))   # P3: caught mid-swing
	dmg *= counter * float(rec.get("deal_k", 1.0))     # cloud DB: a boss's phase and signature blow (DbBossLive)
	dmg *= float(rec.get("sf_deal", 1.0))              # cloud SK magic: a weakened arm
	guard_break = guard_break or bool(rec.get("guard_break_blow", false))
	# P3: a pack species' blow from behind the hero's shoulders (he did not turn to the tell) bites deeper.
	var behind := dist > 0.01 and target.global_transform.basis.z.dot(-push.normalized()) < 0.0
	if behind:
		dmg *= maxf(1.0, float(EncounterTuning.species(String(rec.species)).get("behind_mult", 1.0)))
	if not guard_break and rec.has("guard_k") and target.fsm != null and target.fsm.state == ActionFSM.State.BLOCK and not behind:
		dmg *= float(rec.guard_k)                      # cloud DB: a raised guard is an answer to a boss (bosses.json guard_k)
	if rec.has("blow_max"):
		dmg = minf(dmg, float(rec.blow_max))           # cloud DB: caught in mid-swing, and from behind, and in his last phase: one stroke is one stroke (bosses.json deal_k_max)
	var info := {
		attacker = null, attacker_id = 0, target = target, target_id = target.actor_id, zone = &"torso", bone = &"",
		point = hit_pt, local_point = target.global_transform.affine_inverse() * hit_pt, zone_gap = 0.0, from = at,
		dir = push.normalized() if dist > 0.01 else Vector3.FORWARD, push = push,
		swing = &"thrust", heavy = false, family = &"fist", kind = &"swing", style = &"simple", stance = &"guard",
		from_back = behind, damage = dmg, dtype = "pierce" if String(rec.species) == "giant_spider" else "cut",
		knock = 0.9, guard_break = guard_break, poise = 12.0 * (EncounterTuning.counter_poise_mult() if counter > 1.0 else 1.0),
		riposte = false, clip_t = 0.0, counter = counter > 1.0, foe_id = String(rec.id),
		attack_id = "%s_strike" % String(rec.species), attacker_name = String(rec.display_name),
		victor_kind = DefeatRules.victor_of((rec.ai as MonsterAI).species_data),
	}
	var side := StringName(String(rec.get("side", "")))
	if side != &"":
		info["swing"] = side
		info["sided"] = true
	if not driven.is_empty():               # his weight, not his blade: no guard stops it, a step aside does
		info.merge({kind = &"shove", dtype = "crush", knock = PlaceDanger.num("drive", "knock_mps", 10.0),
			damage = dmg * PlaceDanger.num("drive", "damage", 0.35), guard_break = false}, true)
	var hp_before := target.hp
	var result := target.receive_hit(info)
	if not driven.is_empty() and result == &"hit":
		base["drove"] = driven.danger
	base["result"] = String(result)
	base["hp_lost"] = maxf(0.0, hp_before - target.hp)
	base["damage"] = dmg
	base["counter"] = counter > 1.0 and String(result) in ["hit", "downed", "killed"]
	base["guard_break"] = guard_break
	(rec.ai as MonsterAI).note_player_defence(int(_slot_by_actor.get(target.actor_id, 0)), String(result))
	if result == &"parried":
		rec.hold_t = 0.0
		rec.reel_t = float(rec.reel_s) * float(rec.get("parry_reel_k", 1.0))   # a parried monster reels: a riposte opening (longer when the blow asked for it)
		rec.reel_kind = "staggered"
	elif (result != &"dodged" or rec.has("db_boss")) and result != &"dead" and float(rec.recover_s) > 0.0:   # cloud DB: a boss's blow that finds nobody leaves him open too
		rec.reel_t = opening_s(rec, result == &"dodged")       # P3: it recovers from its blow (the punish window)
		rec.reel_kind = "recover"
	if result != &"parried":
		_tire(rec)
	enemy_attack_resolved.emit(base)
	return base


## Blow after blow costs him his breath (FoeTemper.spent): then he stands bent and heaving, and whoever waited has his opening.
func _tire(rec: Dictionary) -> void:
	rec["blown"] = false
	if not FoeTemper.tires(rec, _height_of(rec)):
		return
	var s := FoeTemper.spent(rec, sim_time, FoeTemper.wind_of(self))
	if s <= 0.0:
		return
	rec["blown"] = true
	rec.reel_t = maxf(float(rec.reel_t), s)
	rec.reel_kind = "recover"
	if not _told_blown:
		_told_blown = true
		_say("blown", ScreenWords.w("valley.combat_encounters.out_of_breath") % String(rec.display_name))


var _told_blown := false


## P3: the lunge: the body hops in along its line to striking distance (no further than its species' lunge_m).
func _hop_to(rec: Dictionary, tp: Vector3) -> void:
	rec.lunging = false
	var at := cell_to_world(rec.cell)
	var to := Vector3(tp.x - at.x, 0.0, tp.z - at.z)
	var dist := to.length()
	var want := dist - (float(rec.reach_m) + _girth(rec, tp) + PLAYER_RADIUS_M)
	var lunge := float(EncounterTuning.species(String(rec.species)).get("lunge_m", 0.0))
	if want > 0.0 and dist > 0.01:
		rec.cell = _move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + to.normalized() * minf(want + 0.1, lunge + 0.3) / S)


func _hop_in(rec: Dictionary, rows: Array) -> void:
	var row := _row_for(rows, (rec.ai as MonsterAI).target_slot)
	var actor := row.get("actor") as RigActor if not row.is_empty() else null
	if actor == null or not is_instance_valid(actor):
		rec.lunging = false
		return
	var way := (actor.global_position - cell_to_world(rec.cell)) * Vector3(1, 0, 1)
	var leap := float(EncounterTuning.species(String(rec.species)).get("lunge_m", 0.0))
	if _on_a_point(rec, actor, way, leap / OccupantBody.STRIKE_S, leap):
		return
	_hop_to(rec, actor.global_position)


# ------------------------------------------------------------------ the charge, and the spear set against one (Brace)

## What runs onto this player's set spear: stopped, hurt by its own speed and reeling. False: he has none in its way.
func _on_a_point(rec: Dictionary, a: RigActor, way: Vector3, mps: float, step := 0.0) -> bool:
	var at := cell_to_world(rec.cell)
	var m := Brace.meets(a, at, way, mps, _girth(rec, a.global_position), step, String(rec.species))
	if m.is_empty():
		return false
	Brace.caught(a, way)
	rec.lunging = false
	_damage_occupant(rec, float(m.damage), "pierce", int(_slot_by_actor.get(a.actor_id, 0)), -way.normalized(), 90, "brace", float(m.poise), at + way.normalized() * float(rec.radius) + Vector3.UP * _height_of(rec) * 0.5)
	rec.hold_t = 0.0
	if bool(rec.alive):
		rec.reel_t = float(m.stagger_s)
		rec.reel_kind = "staggered"
		if (rec.ai as MonsterAI).state == &"telegraph":
			(rec.ai as MonsterAI).call("_transition", &"stalk")
	return true


## A beast whose kind has a charge (encounter_tuning.json kinds.<kind>.charge) begins one at a player far enough off.
func _try_charge(rec: Dictionary, rows: Array) -> bool:
	var ai: MonsterAI = rec.ai
	var c: Dictionary = EncounterTuning.kind(String(ai.species_data.get("archetype_id", ""))).get("charge", {})
	if c.is_empty() or not (c.species as Array).has(String(rec.species)) or ai.state == &"flee" or String(rec.special) != "":
		return false
	if not rec.has("charge_at"):
		rec["charge_at"] = sim_time + float(c.first_s)
	if sim_time < float(rec.charge_at):
		return false
	var me := cell_to_world(rec.cell)
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor == null or not is_instance_valid(actor) or actor.is_down() or bool(row.get("untouchable", false)):
			continue
		var to := (actor.global_position - me) * Vector3(1, 0, 1)
		var gap := to.length() - PLAYER_RADIUS_M - _girth(rec, actor.global_position)
		if gap < float(c.from_m[0]) or gap > float(c.from_m[1]) or wall_between(Vector3(rec.cell), world_to_cell(actor.global_position)):
			continue
		ai.target_slot = int(row.get("slot", 0))
		ai.call("_transition", &"telegraph")
		ai.telegraph_ticks_left = 1
		rec["charge"] = {"run_s": gap / float(c.run_mps), "windup_s": float(c.windup_s), "mps": float(c.run_mps), "miss_s": float(c.miss_s), "way": Vector3.ZERO}
		rec.hold_t = _cur_windup(rec)
		rec.windup_at = sim_time
		rec.charge_at = sim_time + float(c.cool_s)
		rec.swing_n = int(rec.swing_n) + 1
		rec["side"] = &""
		rec.yaw = atan2(to.x, to.z)
		return true
	return false


## One tick of a charge: it paws and follows him with its eyes, then runs straight.
func _run_at(rec: Dictionary, rows: Array, dt: float) -> void:
	var c: Dictionary = rec.charge
	var row := _row_for(rows, (rec.ai as MonsterAI).target_slot)
	var actor := row.get("actor") as RigActor if not row.is_empty() else null
	if actor != null and is_instance_valid(actor):
		Brace.coming(actor)
		if float(rec.hold_t) > float(c.run_s):
			_face(rec, actor.global_position)
	if float(rec.hold_t) > float(c.run_s):
		return
	if (c.way as Vector3) == Vector3.ZERO:
		c.way = Vector3(sin(float(rec.yaw)), 0.0, cos(float(rec.yaw)))
		rec["blow_cone_deg"] = 100.0             # its tusks are before it: who stepped aside is missed
		rec["blow_yaw"] = float(rec.yaw)
	if actor != null and is_instance_valid(actor):
		if _on_a_point(rec, actor, c.way, float(c.mps)):
			return
		var to := (actor.global_position - cell_to_world(rec.cell)) * Vector3(1, 0, 1)
		if to.length() - PLAYER_RADIUS_M - _girth(rec, actor.global_position) < 0.3 and to.dot(c.way as Vector3) > 0.0:
			return                                  # breast to breast with him: the blow falls
	rec.cell = _move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + (c.way as Vector3) * float(c.mps) * dt / S)


func _end_charge(rec: Dictionary) -> void:
	if bool(rec.alive) and float(rec.reel_t) <= 0.0:
		rec.reel_t = float((rec.charge as Dictionary).miss_s)
		rec.reel_kind = "recover"
	rec.erase("charge")
	rec.erase("blow_cone_deg")
	rec.erase("blow_yaw")


## A man of theirs with a polearm (people.json) sets it for a rider who comes at him, and holds his ground while he does.
func _set_spear(rec: Dictionary, rows: Array, dt: float, out: Dictionary) -> void:
	if not rec.has("spear"):
		var his: Dictionary = (PersonFoe.rows().get(String(rec.species), {}) as Dictionary).get(_look_name(rec), {})
		rec["spear"] = Brace.arms(String(his.get("weapon", "")))
	if (rec.spear as Dictionary).is_empty():
		return
	if not bool(rec.alive) or not bool(rec.awake) or float(rec.hold_t) > 0.0 or float(rec.reel_t) > 0.0 or String(rec.special) != "" or (rec.ai as MonsterAI).state == &"flee":
		rec["brace_t"] = 0.0
		return
	var seen := Brace.watch(rec, cell_to_world(rec.cell), float(rec.yaw), float(rec.spear.reach), rows, dt)
	if seen.is_empty():
		return
	rec.yaw = rotate_toward(float(rec.yaw), float(seen.yaw), Brace.foe("turn") * dt)
	if not bool(seen.met):
		return
	rec["brace_t"] = 0.0
	rec.reel_t = maxf(float(rec.recover_s), 0.6)     # the shock is his too
	rec.reel_kind = "recover"
	var hb := seen.horse as HorseBody
	var hurts := float(((rec.ai as MonsterAI).species_data.get("stats", {}) as Dictionary).get("damage", 14.0))
	var info := Brace.throw_back(hb, hurts * Brace.num("mult") * Brace.speed_k(hb.speed), {"name": String(rec.display_name), "id": String(rec.id)})
	if info.is_empty():
		return
	var told := {"attacker_id": String(rec.id), "attacker_name": String(rec.display_name), "species": String(rec.species), "hit_pos": info.point, "spark_pos": info.point,
		"result": String(info.result), "hp_lost": info.hp_lost, "damage": info.damage, "counter": false, "guard_break": true}
	(out.events as Array).append(told)
	out.player_damage_applied = float(out.player_damage_applied) + float(info.hp_lost)
	enemy_attack_resolved.emit(told)


## How long it stands open after its blow. A boss may stand open longer where his blow met nobody (`missed_add_s`: stepping
## out of it risks the most and gave the least back) and after the heavy one (`heavy_add_s`), by `stands_open` in bosses.json.
static func opening_s(rec: Dictionary, missed: bool) -> float:
	var o: Dictionary = rec.get("stands_open", {})
	return float(rec.recover_s) + (float(o.get("missed_add_s", 0.0)) if missed else 0.0) \
			+ (float(o.get("heavy_add_s", 0.0)) if bool(rec.get("heavy_blow", false)) else 0.0)


## P3 combat-feel: a knockback slide (CombatFeelHooks), kept on the walkable flood.
func nudge_target(id: String, delta: Vector3) -> void:
	var rec := find(id)
	if rec.is_empty() or not bool(rec.alive):
		return
	var from := Vector3(rec.cell)
	_shoving = true
	rec.cell = _move_clamped(rec, from, from + Vector3(delta.x, 0.0, delta.z) / S)
	_shoving = false


# ------------------------------------------------------------------ the place (PlaceDanger)

func _nature(rec: Dictionary) -> String:
	return String(((rec.ai as MonsterAI).species_data as Dictionary).get("archetype_id", ""))


## Does a way of the level go past `w` (within half a metre, a step up or down)?
func on_a_way(w: Vector3) -> bool:
	var c := world_to_cell(w)
	for dx in range(-8, 9, 2):
		for dz in range(-8, 9, 2):
			for y: int in _stand_cols.get(Vector2i(roundi(c.x) + dx, roundi(c.z) + dz), PackedInt32Array()):
				if absf(float(y) - c.y) <= 10.0:
					return true
	return false


## The nearest place on a way of the level that lies above `w` (a metre up or more, 10 m about); INF for none.
func way_above(w: Vector3) -> Vector3:
	var c := world_to_cell(w)
	var best := Vector3.INF
	var bd := INF
	for col: Vector2i in _stand_cols:
		var flat := Vector2(float(col.x) - c.x, float(col.y) - c.z).length()
		if flat > 160.0 or flat >= bd:
			continue
		for y: int in _stand_cols[col]:
			var at := Vector3(float(col.x), float(y), float(col.y))
			if float(y) - c.y >= 16.0 and flat < bd and (paths == null or paths.room_at(at)):
				bd = flat
				best = at
	return cell_to_world(best) if best.is_finite() else best


## Below the edge it went over, or on its way: no blade reaches it.
func _is_below(rec: Dictionary) -> bool:
	return rec.has("over") and cell_to_world(rec.cell).y - _body_pos(rec).y > 0.6


## The hero's shove (RigActor SHOVE) on the one before him: it loses poise and ground, or more, by what is behind it.
## The same reach and measure as in the valley (foe_tempers.json opened_by).
func _hero_shoves(rows: Array) -> void:
	for r: Dictionary in rows:
		var a := r.get("actor") as RigActor
		if a == null or not is_instance_valid(a) or a.fsm == null or a.fsm.state != ActionFSM.State.SHOVE:
			continue
		var mine: Dictionary = _shoved.get(a.get_instance_id(), {})
		if int(mine.get("swing", -1)) != a.fsm.swing_id:
			mine = {"swing": a.fsm.swing_id, "at": "", "done": false}
			_shoved[a.get_instance_id()] = mine
		if bool(mine.done):
			continue
		var by: Dictionary = FoeTemper.doc().get("opened_by", {})
		var ahead := Vector3(sin(a.rotation.y), 0.0, cos(a.rotation.y))
		var best: Dictionary = {}
		var best_m := float(by.get("shove_reach_m", 1.75))
		for rec: Dictionary in occupants:
			if not bool(rec.alive) or bool(rec.get("lurk", false)) or bool(rec.get("db_held", false)) or float(rec.rise_anim_t) >= 0.0 or _is_below(rec):
				continue
			var at := cell_to_world(rec.cell)
			var to := (at - a.global_position) * Vector3(1, 0, 1)
			var gap := to.length() - maxf(0.0, _girth(rec, a.global_position) - 0.35) - (float(by.get("shove_give_m", 0.5)) if String(rec.id) == String(mine.at) else 0.0)
			if gap <= best_m and absf(at.y - a.global_position.y) < 1.2 and to.normalized().dot(ahead) >= cos(deg_to_rad(float(by.get("shove_arc_deg", 100.0)) * 0.5)) \
					and not wall_between(Vector3(rec.cell), world_to_cell(a.global_position)):
				best = rec
				best_m = gap
		if best.is_empty():
			continue
		mine.at = String(best.id)
		if not a.fsm.is_active():
			continue
		mine.done = true
		var sh := CombatData.shove()
		var slot := int(r.get("slot", 0))
		_damage_occupant(best, float(sh.get("dmg_crush", 2.0)), "crush", slot, ahead, 40, "melee", float(sh.get("poise", 1.5)) * 10.0)
		if drive(String(best.id), ahead, slot).is_empty():
			nudge_target(String(best.id), ahead * float(by.get("shove_knock_m", 0.35)))


## Pushed hard along `way` by the player of `by_slot`: if an edge, lava, a fire, deep water or a set trap begins there, it
## goes into it. {} when nothing does (or it does not care for it): then it is an ordinary push.
func drive(id: String, way: Vector3, by_slot: int) -> Dictionary:
	var rec := find(id)
	if rec.is_empty() or not bool(rec.alive) or bool(rec.get("lurk", false)) or bool(rec.get("dormant", false)) or bool(rec.get("db_held", false)) \
			or float(rec.rise_anim_t) >= 0.0 or rec.has("over"):
		return {}
	var feet := cell_to_world(rec.cell)
	var d := place.ahead(feet, way, PlaceDanger.num("push", "reach_m", 0.8) + minf(float(rec.radius), 0.6) * 0.5)
	if d.is_empty() or PlaceDanger.spares(_nature(rec), String(d.kind)):
		return {}
	var strong := rec.has("db_boss") or _height_of(rec) > PlaceDanger.num("push", "big_m", 2.4)
	if strong and sim_time < float(rec.get("place_at", -INF)):
		return {}
	if String(d.kind) == "load" and not (place.spring_fn.is_valid() and bool(place.spring_fn.call(d.load))):
		return {}
	rec["place_at"] = sim_time + PlaceDanger.num("push", "again_s", 6.0)
	_place_strikes(rec, d, way, by_slot, strong, PlaceDanger.share(d, strong))
	if String(d.kind) == "load":
		for o: Dictionary in occupants:
			if o != rec and bool(o.alive) and not bool(o.get("lurk", false)) and not o.has("over") and not PlaceDanger.spares(_nature(o), "load") \
					and cell_to_world(o.cell).distance_to(d.at) < float(PlaceDanger.kind_row("load").get("r", 1.3)):
				var big := o.has("db_boss") or _height_of(o) > PlaceDanger.num("push", "big_m", 2.4)
				_place_strikes(o, d, way, by_slot, big, PlaceDanger.share(d, true) if big else float(PlaceDanger.kind_row("load").get("near", 0.3)))
	went_over.emit(id, String(rec.display_name), d.merged({"strong": strong, "dead": not bool(rec.alive)}), by_slot)
	return d


func _place_strikes(rec: Dictionary, d: Dictionary, way: Vector3, slot: int, strong: bool, part: float) -> void:
	var ai: MonsterAI = rec.ai
	var kind := String(d.kind)
	var row := PlaceDanger.kind_row(kind)
	var raw := ai.max_hp * (10.0 if part >= 1.0 else part)
	if strong and ai.hp <= raw * 2.5:
		raw = 0.0                                # its last breath is not the place's to take
	if not strong:
		if kind in ["edge", "lava", "water"]:
			rec["over"] = PlaceDanger.over(d)
		elif kind == "fire":
			nudge_target(String(rec.id), way.normalized() * (float(d.d) + 0.3))
	if raw > 0.0:
		_damage_occupant(rec, raw, String(row.get("dtype", "crush")), slot, way, 90, "place")
	rec.awake = true
	rec.seen_t = -1.0
	rec.special = ""
	rec.erase("drive")
	rec["lunging"] = false
	rec.hold_t = 0.0
	rec.attack_t = -1.0
	if not bool(rec.alive):
		return
	rec.reel_t = maxf(float(rec.reel_t), PlaceDanger.num("strong", "reel_s", 0.7) if strong else float(row.get("reel_s", 1.0)))
	if rec.has("over"):
		rec.over.whole = maxf(float(rec.over.whole), float(row.get("reel_s", 1.0)))
		rec.reel_t = float(rec.over.whole)
	rec.reel_kind = "staggered"
	if String(ai.state) == "telegraph":
		ai.call("_transition", &"stalk")


## A blow begins: has it the hero between itself and a danger, and the wits to see it? Then this one is a shove.
func _plan_drive(rec: Dictionary, rows: Array) -> void:
	rec.erase("drive")
	if sim_time < place.free_at or rec.has("db_boss") or rec.has("charge") or bool(rec.get("lunging", false)) or String(rec.special) != "" \
			or _height_of(rec) < PlaceDanger.num("drive", "least_m", 1.2) or not PlaceDanger.has_wits(_nature(rec)):
		return
	var row := _row_for(rows, (rec.ai as MonsterAI).target_slot)
	var actor := row.get("actor") as RigActor if not row.is_empty() else null
	if actor == null or not is_instance_valid(actor) or actor.is_down() or actor.carrier != null or actor.is_swimming:
		return
	var d := place.ahead(actor.global_position, actor.global_position - cell_to_world(rec.cell), PlaceDanger.num("drive", "reach_m", 1.1))
	if d.is_empty():
		return
	place.free_at = sim_time + PlaceDanger.num("drive", "again_s", 7.0)
	rec["drive"] = {"danger": d, "windup_s": maxf(float(rec.windup_s), PlaceDanger.num("drive", "windup_s", 0.95))}
	drives.emit(String(rec.id), String(rec.display_name), String(d.kind))


## Waiting its turn: round to the side from which the hero can be driven, when he stands badly.
func _press_side(rec: Dictionary, rows: Array) -> bool:
	if not PlaceDanger.has_wits(_nature(rec)) or rec.has("db_boss"):
		return false
	var me := cell_to_world(rec.cell)
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor == null or not is_instance_valid(actor) or actor.is_down() or actor.global_position.distance_to(me) > 4.0:
			continue
		var hp := actor.global_position
		var bad := place.bad_side(actor, hp, sim_time)
		var from := Vector3(me.x - hp.x, 0.0, me.z - hp.z)
		if bad == Vector3.ZERO or from.length() < 0.05:
			return false
		var off := (-from).signed_angle_to(bad, Vector3.UP)
		if absf(off) < 0.35:
			return false
		var want := hp + from.normalized().rotated(Vector3.UP, clampf(off, -0.35, 0.35)) * maxf(from.length(), WAIT_M)
		var go := Vector3(want.x - me.x, 0.0, want.z - me.z).limit_length(WAIT_SPEED_MPS / AI_HZ)
		var was := Vector3(rec.cell)
		rec.cell = _move_clamped(rec, was, was + go / S)
		rec.yaw = atan2(-from.x, -from.z)
		return was.distance_to(Vector3(rec.cell)) > 0.3
	return false


## P3: true while another occupant holds the attack token on the same player and `rec` is already near enough to
## strike that player. The token is held by an occupant winding up or striking within reach of that player, and for
## the gap after a blow lands. A pack species (barrow.species.<id>.pack_tokens > 1) shares that many tokens among its
## own kind, the second waiting pack_stagger_s after another began its wind-up, and its gap after a blow is
## pack_gap_s: pressure, then a breath.
func _token_held_by_other(rec: Dictionary, rows: Array) -> bool:
	var me := cell_to_world(rec.cell)
	var t := EncounterTuning.species(String(rec.species))
	var tokens_fair := maxi(1, int(t.get("pack_tokens", 1)) + int(rec.get("extra_tokens", 0)))   # cloud DB: a setting's wits
	var tokens := tokens_fair
	var reach := 2.2 + float(t.get("lunge_m", 0.0))
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor == null or not is_instance_valid(actor) or actor.global_position.distance_to(me) > reach:
			continue
		var greedy := _is_greedy(actor, t)
		if greedy:
			tokens = maxi(tokens_fair, int(t.get("greed_tokens", tokens_fair)))
		if sim_time < _token_free_at and not greedy:
			return true
		var busy := 0
		for o: Dictionary in occupants:
			# (a hold longer than any wind-up is a body parked by a script, not one winding up)
			if o != rec and bool(o.alive) and ((float(o.hold_t) > 0.0 and float(o.hold_t) <= _cur_windup(o) + 0.05) or float(o.attack_t) >= 0.0) \
					and actor.global_position.distance_to(cell_to_world(o.cell)) <= 2.6 + float(t.get("lunge_m", 0.0)):
				if tokens <= 1 or String(o.species) != String(rec.species):
					return true
				busy += 1
				if sim_time - float(o.get("windup_at", -INF)) < float(t.get("pack_stagger_s", 0.3)) * (0.4 if greedy else 1.0):
					return true
		if busy >= tokens:
			return true
	return false


const FLANK_RAD := 0.8
const BACK_RAD := 1.0                # past this off his facing a guard (60 degrees either way) would not cover it


## P3: the pack and a greedy hero. barrow.species.<id>.greed_swings blows in a row, without a guard, a dodge or a
## pause (GREED_PAUSE_S) between them, draw the rest in: greed_tokens of them may strike at once, with no breath
## between, and from anywhere. Until then the pack fights fair.
const GREED_PAUSE_S := 0.5
var _swings_by_actor: Dictionary = {}        # actor_id -> [blows in a row, the last one's swing_id, sim time it was seen]

func _is_greedy(actor: RigActor, t: Dictionary) -> bool:
	var limit := int(t.get("greed_swings", 0))
	if limit <= 0:
		return false
	var sw: Array = _swings_by_actor.get(actor.actor_id, [0, -1, -INF])
	if actor.fsm.is_attack():
		if int(sw[1]) != actor.fsm.swing_id:
			sw[0] = int(sw[0]) + 1 if sim_time - float(sw[2]) <= GREED_PAUSE_S else 1
			sw[1] = actor.fsm.swing_id
		sw[2] = sim_time
	elif actor.fsm.state in [ActionFSM.State.BLOCK, ActionFSM.State.DODGE] or sim_time - float(sw[2]) > GREED_PAUSE_S:
		sw[0] = 0
	_swings_by_actor[actor.actor_id] = sw
	return int(sw[0]) >= limit


## P3: a pack species never begins a blow from outside the arc the hero's guard covers: it holds off until it has come
## round to his side, so every blow of the pack can be read and answered. Who lets one behind him has it in his back
## only if he turned away after it began.
const BEHIND_S := 2.5            # a body holds off behind his back this long at most (a wall may bar the way round him)

func _behind_a_watchful(rec: Dictionary, rows: Array) -> bool:
	if not DelveWits.flanks(rec, bool(EncounterTuning.species(String(rec.species)).get("flank", false))):   # cloud DB
		return false
	var me := cell_to_world(rec.cell)
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor == null or not is_instance_valid(actor) or actor.is_down() or actor.global_position.distance_to(me) > 4.0:
			continue
		var facing := actor.global_transform.basis.z
		var from := me - actor.global_position
		facing.y = 0.0
		from.y = 0.0
		var greedy := _is_greedy(actor, EncounterTuning.species(String(rec.species)))
		return from.length() > 0.05 and facing.angle_to(from) > BACK_RAD and not greedy
	return false


## P3: a pack species (barrow.species.<id>.flank) waiting on the token circles to the hero's side, at flank_m, so the
## next blow comes from the edge of his guard.
func _flank_step(rec: Dictionary, rows: Array) -> void:
	var t := EncounterTuning.species(String(rec.species))
	if not DelveWits.flanks(rec, bool(t.get("flank", false))):   # cloud DB: never | the species' data | always
		_give_ground(rec, rows)
		return
	var me := cell_to_world(rec.cell)
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor == null or not is_instance_valid(actor) or actor.is_down() or actor.global_position.distance_to(me) > 4.0:
			continue
		var hp := actor.global_position
		var from := Vector3(me.x - hp.x, 0.0, me.z - hp.z)
		if from.length() < 0.05:
			return
		var facing := actor.global_transform.basis.z
		facing.y = 0.0
		# Turn the bearing toward the hero's flank (FLANK_RAD off his facing: the edge of his guard, not his back),
		# one step a tick, out at flank_m.
		var side := signf(facing.cross(from).y) if absf(facing.cross(from).y) > 0.01 else (1.0 if int(rec.get("mm_index", 0)) % 2 == 0 else -1.0)
		var ang := side * clampf(FLANK_RAD - facing.angle_to(from), -0.35, 0.35)
		var r := float(t.get("flank_m", 1.6))
		var want := hp + from.normalized().rotated(Vector3.UP, ang) * r
		var step := Vector3(want.x - me.x, 0.0, want.z - me.z)
		var max_step := float(t.get("flank_speed_mps", 1.6)) / AI_HZ
		if step.length() > max_step:
			step = step.normalized() * max_step
		rec.cell = _move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + step / S)
		rec.yaw = atan2(hp.x - me.x, hp.z - me.z)
		return


## P3: whoever waits for his turn stands off at WAIT_M, not against the hero's chest, so the one who comes in to
## strike is the one the player sees coming.
const WAIT_M := 2.3
const WAIT_SPEED_MPS := 1.3

func _give_ground(rec: Dictionary, rows: Array) -> void:
	var me := cell_to_world(rec.cell)
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor == null or not is_instance_valid(actor) or actor.is_down():
			continue
		var from := Vector3(me.x - actor.global_position.x, 0.0, me.z - actor.global_position.z)
		var d := from.length()
		if d < 0.05 or d >= WAIT_M:
			continue
		rec.cell = _move_clamped(rec, Vector3(rec.cell), Vector3(rec.cell) + from / d * minf(WAIT_M - d, WAIT_SPEED_MPS / AI_HZ) / S)
		rec.yaw = atan2(-from.x, -from.z)
		return


## P3: a species with barrow.species.<id>.lunge_m starts its wind-up from up to that much beyond its reach and hops
## in as the blow lands (DungeonBestiary._blow). The read is the same wind-up; the answer is the same guard or roll.
func _try_lunge(rec: Dictionary, rows: Array) -> bool:
	var t := EncounterTuning.species(String(rec.species))
	var lunge := float(t.get("lunge_m", 0.0))
	if lunge <= 0.0 or not bool(rec.get("may_lunge", true)) or (rec.ai as MonsterAI).state == &"flee" or sim_time < float(rec.get("lunge_cool_at", 0.0)) or String(rec.special) != "":
		return false
	var me := cell_to_world(rec.cell)
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor == null or not is_instance_valid(actor) or actor.is_down() or bool(row.get("untouchable", false)):
			continue
		var hp := actor.global_position
		var gap := Vector2(hp.x - me.x, hp.z - me.z).length() - PLAYER_RADIUS_M - _girth(rec, hp)
		if gap <= float(rec.reach_m) + 0.25 or gap > float(rec.reach_m) + lunge:
			continue
		var ai: MonsterAI = rec.ai
		ai.target_slot = int(row.get("slot", 0))
		ai.call("_transition", &"telegraph")
		ai.telegraph_ticks_left = 1
		rec.hold_t = float(rec.windup_s)
		rec.windup_at = sim_time
		rec.erase("drive")
		rec.lunging = true
		Brace.coming(actor)
		rec.lunge_cool_at = sim_time + float(t.get("lunge_cool_s", 2.5))
		rec.yaw = atan2(hp.x - me.x, hp.z - me.z)
		return true
	return false


## P3: a riposte ends the opening it punished.
func cut_stagger(id: String, left: float) -> void:
	var rec := find(id)
	if float(rec.get("net_t", 0.0)) > 0.0:       # the blow cut cords too: the net gives sooner, and it stays open until then
		rec["net_t"] = maxf(0.0, float(rec["net_t"]) - float((rec.get("net_spec", {}) as Dictionary).get("blow_frees_s", 1.2)))
		left = maxf(left, float(rec["net_t"]))
		if float(rec["net_t"]) <= 0.0:
			rec["net_free_at"] = sim_time + float((rec.get("net_spec", {}) as Dictionary).get("wary_s", 6.0))
	if not rec.is_empty() and String(rec.reel_kind) == "staggered":
		rec.reel_t = minf(float(rec.reel_t), left)


## cloud SK magic: a spell stops this body for `seconds`: `reeling` leaves it open to a riposte (frozen fast), else it only
## gives ground (awe). False for one that no blow can stop (max_poise 0).
func spell_stagger(id: String, seconds: float, reeling := true) -> bool:
	var rec := find(id)
	if rec.is_empty() or not bool(rec.alive) or float(rec.max_poise) <= 0.0:
		return false
	rec.hold_t = 0.0
	rec.special = ""
	rec.reel_t = maxf(float(rec.reel_t), seconds)
	if reeling or String(rec.reel_kind) == "":
		rec.reel_kind = "staggered" if reeling else "recover"
	if String((rec.ai as MonsterAI).state) == "telegraph":
		(rec.ai as MonsterAI).call("_transition", &"stalk")
	return true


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


# ------------------------------------------------------------------ WS8b: M5 species hooks (reassembles, web_shot, drop)

static func _attack(resolved: Dictionary, attack_id: String) -> Dictionary:
	for a: Variant in resolved.get("attacks", []):
		if a is Dictionary and String((a as Dictionary).get("id", "")) == attack_id:
			return a
	return {}


static func _hook_seconds(resolved: Dictionary, kind: String) -> float:
	for h: Variant in resolved.get("hooks", []):
		if h is Dictionary and String((h as Dictionary).get("kind", "")) == kind:
			return maxf(0.0, float((h as Dictionary).get("seconds", 0.0)))
	return 0.0


static func _hook_unless(resolved: Dictionary, kind: String) -> Array:
	for h: Variant in resolved.get("hooks", []):
		if h is Dictionary and String((h as Dictionary).get("kind", "")) == kind:
			return ((h as Dictionary).get("unless", []) as Array).duplicate()
	return []


## The wind-up the body is holding now: its special's, or its first attack's.
func _cur_windup(rec: Dictionary) -> float:
	if String(rec.special) == "drop":
		return DROP_FALL_S
	if String(rec.special) != "":
		if rec.has("special_s"):
			return float(rec["special_s"])       # cloud DB: a holder's bow (PostHold)
		return maxf(0.05, float(_attack((rec.ai as MonsterAI).species_data, String(rec.special)).get("windup_s", 0.5)))
	if rec.has("charge"):
		return float(rec.charge.windup_s) + float(rec.charge.run_s)
	if rec.has("drive"):
		return float(rec.drive.windup_s)
	return float(rec.windup_s)


## A body slain by anything but its `unless` damage (the skeleton: crush, sanctity; and burned bones) lies for its
## hook's seconds, then stands again: once.
func _schedule_rise(rec: Dictionary, dtype: String) -> void:
	if float(rec.rise_s) <= 0.0 or bool(rec.risen) or bool(rec.bones_broken):
		return
	if (rec.rise_unless as Array).has(dtype) or BURN_UNLESS.has(dtype):
		rec.bones_broken = true
		return
	rec.rise_at = sim_time + float(rec.rise_s)


## Lane scenes (the Sunken Vault): every body that can reassemble lies as bones, fully fallen, until wake_dormant.
## Bones broken meanwhile (a crushing blow, fire) stay down. Returns how many lie dormant.
func lie_dormant() -> int:
	var n := 0
	for rec: Dictionary in occupants:
		if not bool(rec.alive) or float(rec.rise_s) <= 0.0:
			continue
		rec.alive = false
		rec.dormant = true
		rec.waking = false
		rec.stir_said = false
		rec.corpse_t = 2.0                       # long enough that the fall has played: they lie as bones
		rec.rise_at = DORMANT_AT
		(rec.ai as MonsterAI).state = &"idle"
		n += 1
	return n


# ---- whoever opens a hoard wakes the one who keeps it
const ROUSE_S := 2.0                  # from the first grating of stone until it may come for the robber: his time to choose
const ROUSE_TURN_S := 0.7             # it has heard it; now it turns
const KEEPS_M := 12.0                 # a leader keeps the hoard of its own hall, this near

## `slot` has opened a hoard at `at` for the first time (the caller's to know). Its keeper, if it sleeps: in a site level
## (`room` given) the boss of that room, else the first body of the pack that lives there; in the barrow the leader near by.
## `stirring` is sent at once (the sound), then it turns to him, and after ROUSE_S it is awake. Returns its id, "" for nobody.
func rouse_keeper(slot: int, at: Vector3, room := "") -> String:
	var best := {}
	var best_rank := INF
	for rec: Dictionary in occupants:
		if not bool(rec.alive) or bool(rec.get("dormant", false)) or bool(rec.get("lurk", false)) or float(rec.get("rouse_t", -1.0)) >= 0.0:
			continue
		var off := cell_to_world(rec.cell as Vector3) - at
		var boss := rec.has("db_boss")
		if room != "":
			if String(rec.room_id) != room or not (boss or String(rec.id).ends_with("#0")):
				continue
		elif not (boss or bool(rec.get("leads", false))) or off.length() > KEEPS_M or absf(off.y) > 3.0:
			continue
		var rank := off.length() - (1000.0 if boss else 0.0)
		if rank < best_rank:
			best_rank = rank
			best = rec
	if best.is_empty() or bool(best.awake) or int(best.hurt_by_slot) >= 0:
		return ""                             # nobody, or it is after him already
	best.rouse_t = 0.0
	best.rouse_slot = slot
	stirring.emit(String(best.id), cell_to_world(best.cell as Vector3))
	return String(best.id)


## Where the player in `slot` is; what the body looks at when he is gone.
func _actor_pos(slot: int, rows: Array, rec: Dictionary) -> Vector3:
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if int(row.get("slot", 0)) == slot and actor != null and is_instance_valid(actor):
			return actor.global_position
	return _nearest_pos(rec, rows)


## Wakes the dormant bones: they stir for STIR_S (the `stirring` signal, once each), then stand after `delay_s`, at
## full health, keeping their one reassembly for later. Returns how many were woken.
func wake_dormant(delay_s: float = STIR_S) -> int:
	var n := 0
	for rec: Dictionary in occupants:
		if not bool(rec.get("dormant", false)) or bool(rec.get("waking", false)) or bool(rec.bones_broken):
			continue
		rec.waking = true
		rec.rise_at = sim_time + maxf(delay_s, STIR_S)
		n += 1
	return n


## How many bodies still lie dormant (not yet woken).
func dormant_count() -> int:
	var n := 0
	for rec: Dictionary in occupants:
		if bool(rec.get("dormant", false)) and not bool(rec.get("waking", false)) and not bool(rec.bones_broken):
			n += 1
	return n


func _rise(rec: Dictionary) -> void:
	rec.erase("over")
	var ai: MonsterAI = rec.ai
	if bool(rec.get("dormant", false)):
		rec.dormant = false
		rec.waking = false
		rec.alive = true
		rec.rise_at = -1.0
		rec.corpse_t = -1.0
		rec.rise_anim_t = 0.0
		rec.awake = true                         # it rose for the one who woke it
		rec.hold_t = 0.0
		rec.hurt_t = -1.0
		ai.hp = ai.max_hp
		ai.state = &"idle"
		ai.telegraph_ticks_left = 0
		return
	rec.alive = true
	rec.risen = true
	rec.rise_at = -1.0
	rec.corpse_t = -1.0
	rec.rise_anim_t = 0.0
	rec.awake = false
	rec.hold_t = 0.0
	rec.hurt_t = -1.0
	ai.hp = maxf(1.0, ai.max_hp * RISE_HP_FRAC)
	ai.state = &"idle"
	ai.telegraph_ticks_left = 0
	_say("rise", "The bones knit together, and the %s rises again." % String(rec.display_name).to_lower())


## A fallen body waiting to rise, in a melee blow's reach and arc (or the one named by `want_id`).
func _bones_in_reach(attacker_pos: Vector3, fwd: Vector3, reach: float, cone_cos: float, want_id: String) -> Dictionary:
	for rec: Dictionary in occupants:
		if bool(rec.alive) or float(rec.rise_at) < 0.0:
			continue
		if want_id != "" and String(rec.id) != want_id:
			continue
		var tp := cell_to_world(rec.cell)
		var to := Vector3(tp.x - attacker_pos.x, 0.0, tp.z - attacker_pos.z)
		var dist := to.length()
		if absf(tp.y - attacker_pos.y) > 1.8 or dist > reach + float(rec.radius) + 0.35:
			continue
		if want_id == "" and dist > 0.25 and (to / dist).dot(fwd) < cone_cos:
			continue
		return rec
	return {}


func _break_bones(rec: Dictionary, how: String, slot: int, line := "") -> Dictionary:
	rec.bones_broken = true
	rec.rise_at = -1.0
	if line != "":
		_say("bones_" + how, line)            # cloud SK magic: the theme's words for a spell that lays them to rest
	elif how == "burned":
		_say("bones_burn", "The bones blacken and crack in the flame. This one will not rise.")
	else:
		_say("bones_smash", "The bones scatter across the flagstones. This one will not rise.")
	return {"hit": true, "target_id": String(rec.id), "target_name": String(rec.display_name), "damage": 0.0,
		"hit_stop_ms": 40, "bones": how, "defeated": false, "slot": slot,
		"impact_material": String(IMPACT_MATERIAL.get(rec.species, "bone"))}


## The nearest player row this body can act on: {slot, actor, dist (metres)}, or {}.
func _nearest_quarry(rec: Dictionary, rows: Array) -> Dictionary:
	var my_w := cell_to_world(rec.cell)
	var best: Dictionary = {}
	for row: Dictionary in rows:
		var actor := row.get("actor") as RigActor
		if actor == null or not is_instance_valid(actor) or bool(row.get("untouchable", false)) or actor.is_down():
			continue
		var d := actor.global_position.distance_to(my_w)
		if best.is_empty() or d < float(best.dist):
			best = {slot = int(row.get("slot", 0)), actor = actor, dist = d}
	return best


## The last spider of each room to let go: room -> {t, uid}.
var _dropped: Dictionary = {}
var _drop_shows: Dictionary = {}        # occupant id -> DropWarning


## Another of its room has come down within DROP_NEXT_S and lives: this one stays up, still and quiet.
func _another_down(rec: Dictionary) -> bool:
	var last: Dictionary = _dropped.get(String(rec.room_id), {}) as Dictionary
	if last.is_empty() or String(last.uid) == String(rec.id) or sim_time - float(last.t) >= DROP_NEXT_S:
		return false
	for o: Dictionary in occupants:
		if String(o.id) == String(last.uid):
			return bool(o.alive)
	return false


## It may let go: he has had his warning.
func _may_drop(rec: Dictionary) -> bool:
	return float(rec.get("stir_t", -1.0)) >= 0.0 and sim_time - float(rec["stir_t"]) >= DROP_WARN_S


## Starts a ranged or ambush move instead of MonsterAI's step: a lurking spider waits on the ceiling and drops on a
## quarry within its `drop` reach; an awake spider spits silk (`web_shot`) at a quarry beyond biting range.
## Returns true when this AI step is spent on it.
func _begin_special(rec: Dictionary, rows: Array) -> bool:
	var ai: MonsterAI = rec.ai
	var q := _nearest_quarry(rec, rows)
	if bool(rec.lurk):
		if q.is_empty():
			return true
		if parted(Vector3(rec.cell), world_to_cell((q.actor as RigActor).global_position)):
			return true                         # he is behind a door or a wall: it stays up
		if rec.has("feels") and not bool((rec["feels"] as Callable).call(rec, q)):   # cloud DB: the thread it hangs by (DbBarrowTraps)
			rec["stir_t"] = -1.0
			return true
		var drop := _attack(ai.species_data, "drop")
		var d := float(q.dist)
		if _another_down(rec):
			rec["stir_t"] = -1.0                # its turn comes later, with a warning of its own
			return true
		if d <= float(drop.get("reach_m", 6.0)) + DROP_WARN_M and float(rec.get("stir_t", -1.0)) < 0.0:
			rec["stir_t"] = sim_time
			stirring.emit(String(rec.id), _body_pos(rec))
			_say("stir", "Something moves on the web above you.")
		if d <= DROP_MIN_M:
			if not _may_drop(rec):
				return true
			rec.lurk = false                    # already beneath it: it simply comes down
			_dropped[String(rec.room_id)] = {t = sim_time, uid = String(rec.id)}
			return false
		if d <= float(drop.get("reach_m", 6.0)) and _may_drop(rec):
			_dropped[String(rec.room_id)] = {t = sim_time, uid = String(rec.id)}
			_face(rec, (q.actor as RigActor).global_position)
			rec.special = "drop"
			rec["drop_at"] = world_to_cell((q.actor as RigActor).global_position)
			rec.special_slot = int(q.slot)
			rec.hold_t = _cur_windup(rec)
		return true
	var spit := _attack(ai.species_data, "web_shot")
	if spit.is_empty() or q.is_empty() or sim_time < float(rec.web_cool_t):
		return false
	var dist := float(q.dist)
	if dist < WEB_SHOT_MIN_M or dist > float(spit.get("reach_m", 10.0)):
		return false
	_face(rec, (q.actor as RigActor).global_position)
	rec.special = "web_shot"
	rec["web_at"] = (q.actor as RigActor).global_position
	rec.special_slot = int(q.slot)
	rec.hold_t = _cur_windup(rec)
	rec.web_cool_t = sim_time + WEB_SHOT_COOL_S
	return true


func _face(rec: Dictionary, world_p: Vector3) -> void:
	var to := world_to_cell(world_p) - Vector3(rec.cell)
	if Vector2(to.x, to.z).length() > 0.5:
		rec.yaw = atan2(to.x, to.z)


func _resolve_special(rec: Dictionary, rows: Array, out: Dictionary) -> void:
	var kind := String(rec.special)
	var slot := int(rec.special_slot)
	var ai: MonsterAI = rec.ai
	var atk := _attack(ai.species_data, kind)
	rec.special = ""
	rec.special_slot = -1
	var row := _row_for(rows, slot)
	var actor := row.get("actor") as RigActor if not row.is_empty() else null
	if actor != null and is_instance_valid(actor) and parted(Vector3(rec.cell), world_to_cell(actor.global_position)):
		return                               # a door fell shut between them while it gathered itself
	if kind == "drop":
		rec.lurk = false
		_come_down(rec)
	if actor == null or not is_instance_valid(actor) or actor.is_down() or bool(row.get("untouchable", false)):
		return
	match kind:
		"post_shot":
			PostHold.loose(self, rec, actor, out)      # cloud DB
		"drop":
			_face(rec, actor.global_position)
			var place := cell_to_world(rec["drop_at"] as Vector3)
			if Vector2(place.x - actor.global_position.x, place.z - actor.global_position.z).length() > DROP_HIT_M:
				rec.reel_t = float(rec.recover_s)          # he stepped away: it strikes the floor and must gather itself
				rec.reel_kind = "recover"
				_say("drop", "Something heavy drops from the dark above, and misses you.")
				return
			_say("drop", "Something heavy drops onto you from the dark above!")
			var dmg := float((ai.species_data.get("stats", {}) as Dictionary).get("damage", 12.0)) * float(atk.get("damage_mult", 1.0))
			var info := _blow(rec, actor, dmg)
			info["attack"] = "drop"
			(out.events as Array).append(info)
			out.player_damage_applied = float(out.player_damage_applied) + float(info.get("hp_lost", 0.0))
		"web_shot":
			var d := actor.global_position.distance_to(cell_to_world(rec.cell))
			if d > float(atk.get("reach_m", 10.0)) + 1.0:
				return                           # the quarry got away before the silk flew
			rec.attack_t = 0.0
			var aimed: Vector3 = rec.get("web_at", actor.global_position)
			var caught := Vector2(aimed.x - actor.global_position.x, aimed.z - actor.global_position.z).length() <= WEB_CATCH_M
			if not ai.actors_by_slot.has(slot):
				ai.set_actor_slot(slot, world_to_cell(actor.global_position), maxf(actor.hp, 0.0))
			var deb: Dictionary = ai.debuffs_by_slot.get(slot, {})
			if caught and not deb.is_empty():
				deb["snared"] = maxi(int(deb.get("snared", 0)), 3)   # MonsterAI: a snared quarry takes +35 %
			var placed := 0
			var arena: Dictionary = arenas.get(String(rec.arena), {}) if String(rec.arena) != "" else {}
			if not arena.is_empty():
				# The silk is live matter where the spider's lair has it: a small sheet where it was aimed.
				var lc := world_to_cell(aimed) - Vector3(arena.origin as Vector3i)
				var c := Vector3i(roundi(lc.x), roundi(lc.y), roundi(lc.z))
				if c.x >= 0 and c.y >= 0 and c.z >= 0 and c.x < ARENA_SIZE.x and c.y < ARENA_SIZE.y and c.z < ARENA_SIZE.z:
					placed = (arena.reactor as SimReactor).spin_spider_web(c, WEB_SHOT_SPAN, 3, ai.blame_slot)
					_add_lair_box(arena, [c - Vector3i(WEB_SHOT_SPAN, 0, 1), c + Vector3i(WEB_SHOT_SPAN, 3, 1)])
			matter_events.append({"kind": "web_shot", "species": String(rec.species), "occupant_id": String(rec.id),
				"slot": slot, "placed": placed, "blame_slot": ai.blame_slot, "room_id": String(rec.arena)})
			_matter_dirty = true
			_say("web_shot" if caught else "web_missed", "The spider spits a rope of silk. It clings to your legs." if caught else "The spider spits a rope of silk. It strikes the floor beside you.")


## It lets go of the ceiling and lands beside the place where its quarry stood when it did.
func _come_down(rec: Dictionary) -> void:
	var pc: Vector3 = rec["drop_at"]
	var me := Vector3(rec.cell)
	var flat := Vector3(me.x - pc.x, 0.0, me.z - pc.z)
	var gap := (PLAYER_RADIUS_M + float(rec.radius)) / S + 1.0
	var land := pc + (flat.normalized() * gap if flat.length() > 0.01 else Vector3(gap, 0.0, 0.0))
	var st := _stand_at(land)
	if st.x >= 0:
		rec.cell = Vector3(land.x, float(st.y), land.z)
	(rec.ai as MonsterAI).cell_pos = Vector3(rec.cell)
	rec.attack_t = 0.0


## The shadow and the dust of the one that stirs or falls: under him while it stirs, on its place once it has let go.
func _show_drops(dt: float) -> void:
	for rec: Dictionary in occupants:
		var falling := String(rec.special) == "drop"
		var at := Vector3.INF
		var grown := 0.0
		if bool(rec.alive) and bool(rec.get("lurk", false)) and (falling or float(rec.get("stir_t", -1.0)) >= 0.0):
			if falling:
				at = rec["drop_at"]
				grown = lerpf(0.5, 1.0, 1.0 - float(rec.hold_t) / DROP_FALL_S)
			else:
				var q := _nearest_quarry(rec, _rows)
				if not q.is_empty() and float(q.dist) <= float(_attack((rec.ai as MonsterAI).species_data, "drop").get("reach_m", 6.0)) + DROP_WARN_M:
					at = world_to_cell((q.actor as RigActor).global_position)
					grown = 0.5 * clampf((sim_time - float(rec.stir_t)) / DROP_WARN_S, 0.0, 1.0)
		var show := _drop_shows.get(String(rec.id), null) as DropWarning
		if at.is_finite():
			if show == null:
				show = DropWarning.new()
				add_child(show)
				_drop_shows[String(rec.id)] = show
			show.show_at((at + local_off) * S, grown, float(rec.yaw), dt)
		elif show != null:
			_drop_shows.erase(String(rec.id))
			show.queue_free()


func _add_lair_box(arena: Dictionary, box: Array) -> void:
	var bx: Array = arena.boxes
	if not bx.has(box):
		bx.append(box)
	while bx.size() > MAX_LAIR_BOXES + int(arena.get("fixed", 0)):
		bx.remove_at(int(arena.get("fixed", 0)))


# ------------------------------------------------------------------ WS8b: arrows and spell bolts

## RangedArrowProjectile's swept test: the first occupant body the segment `from` -> `to` passes through.
## Returns {t (0..1 along the segment), position, normal, target_id, impact_material, is_headshot}, or {}.
func projectile_sweep(from: Vector3, to: Vector3, _proj: Object = null) -> Dictionary:
	if occupants.is_empty() or not _seg_near_bounds(from, to):
		return {}
	var seg := to - from
	var seg_len := seg.length()
	if seg_len < 1e-6:
		return {}
	var best: Dictionary = {}
	for rec: Dictionary in occupants:
		if not bool(rec.alive):
			continue
		var h := _height_of(rec)
		var r := float(rec.radius) + 0.05
		var feet := _body_pos(rec)
		var a0 := feet + Vector3(0.0, minf(r, h * 0.5), 0.0)
		var a1 := feet + Vector3(0.0, maxf(h - r, h * 0.5), 0.0)
		var cp := Geometry3D.get_closest_points_between_segments(from, to, a0, a1)
		var p_seg: Vector3 = cp[0]
		var p_ax: Vector3 = cp[1]
		var dd := p_seg.distance_to(p_ax)
		if dd > r:
			continue
		# Back up from the closest point to where the segment enters the capsule.
		var back := sqrt(maxf(0.0, r * r - dd * dd))
		var t := clampf((from.distance_to(p_seg) - back) / seg_len, 0.0, 1.0)
		if best.is_empty() or t < float(best.t):
			var hit := from + seg * t
			var n := hit - p_ax
			best = {"t": t, "position": hit, "normal": n.normalized() if n.length_squared() > 1e-8 else -seg / seg_len,
				"target_id": String(rec.id), "impact_material": _impact_of(rec),
				"is_headshot": hit.y >= feet.y + h * 0.8}
	return best


func _seg_near_bounds(a: Vector3, b: Vector3) -> bool:
	if _bounds_hi == _bounds_lo:
		return true
	var lo := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var hi := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	return hi.x >= _bounds_lo.x and lo.x <= _bounds_hi.x and hi.y >= _bounds_lo.y and lo.y <= _bounds_hi.y \
			and hi.z >= _bounds_lo.z and lo.z <= _bounds_hi.z


## The player slot whose body fired `shooter_id` (the rows tick_combat was given); 0 when unknown.
func slot_of_shooter(shooter_id: int, fallback := 0) -> int:
	return int(_slot_by_actor.get(shooter_id, fallback))


## A projectile's impact (RangedArrowProjectile tells PROJECTILE_GROUP of each one; the same `hit_info` the valley's
## ValleyCombatEncounters.register_projectile_hit reads). An arrow or bolt that struck an occupant damages it through
## the same path as a melee blow (_damage_occupant: MonsterAI's weaknesses, kill, loot, combat_hit) with the
## shooter's player slot as the cause. A spell bolt's matter ops land on the lair arena it fell in (Flame on straw or
## silk burns), and Flame on a fallen skeleton's bones burns them.
func register_projectile_hit(hit_info: Dictionary) -> Dictionary:
	var hit_pos: Vector3 = hit_info.get("position", Vector3.ZERO) as Vector3
	if Throwing.work(String(hit_info.get("variant", ""))) == &"net":
		return {"hit": false, "target_id": "", "damage": 0.0}      # it wraps, it does not strike (ThrownWorks)
	if _bounds_hi != _bounds_lo and not _seg_near_bounds(hit_pos, hit_pos):
		return {"hit": false, "target_id": "", "damage": 0.0}
	var slot := int(hit_info.get("attacker_slot", slot_of_shooter(int(hit_info.get("shooter_id", 0)))))
	var variant := String(hit_info.get("variant", "arrow"))
	var element := String(hit_info.get("element", "arcane"))
	var dir := -(hit_info.get("normal", Vector3.FORWARD) as Vector3)
	var vel_dir: Variant = hit_info.get("dir", null)
	if vel_dir is Vector3 and (vel_dir as Vector3).length_squared() > 1e-6:
		dir = (vel_dir as Vector3).normalized()
	if dir.length_squared() < 1e-6:
		dir = Vector3.FORWARD
	var rec: Dictionary = find(String(hit_info.get("target_id", "")))
	if rec.is_empty() or not bool(rec.alive):
		rec = {}
		var best_d := 0.45
		var from_c := world_to_cell(hit_pos - dir * 0.25)      # (a hand's breadth back, on the side it came from)
		for r: Dictionary in occupants:
			if not bool(r.alive):
				continue
			var tp := _body_pos(r)
			var h := _height_of(r)
			if hit_pos.y < tp.y - 0.2 or hit_pos.y > tp.y + h + 0.2:
				continue
			var dd := Vector2(hit_pos.x - tp.x, hit_pos.z - tp.z).length() - float(r.radius)
			# (not one who stands behind the door or the wall it stuck in)
			if dd < best_d and not parted(Vector3(from_c.x, float(r.cell.y), from_c.z), Vector3(r.cell)):
				best_d = dd
				rec = r
	_note_shot(hit_pos, dir, rec)
	var res := {"hit": false, "target_id": "", "damage": 0.0}
	if not rec.is_empty():
		var dtype := String(ELEMENT_DTYPE.get(element, "arcane"))
		if variant != "spell_bolt":
			dtype = String(hit_info.get("damage_type", ""))      # a thrown weapon says what it does; an arrow pierces, a stone from a sling breaks
			if dtype == "":
				dtype = "crush" if variant == "sling_stone" else "pierce"
		if bool(rec.lurk):
			rec.lurk = false                     # a wounded spider lets go of the ceiling
		var silver := _silver(rec, dtype, String(hit_info.get("tier", ""))) if variant != "spell_bolt" else 1.0
		if variant == "bolt" and is_equal_approx(silver, 1.0):
			silver = _through(rec, dtype, RangedArrowProjectile.goes_through(hit_info))
		res = _damage_occupant(rec, float(hit_info.get("damage", 22.0)) * silver, dtype, slot, Vector3(dir.x, 0.0, dir.z).normalized(),
				50, variant, maxf(0.0, float(hit_info.get("poise", 0.0))) if String(hit_info.get("damage_type", "")) != "" else 0.0)
		res["is_headshot"] = bool(hit_info.get("is_headshot", false))
	if variant == "spell_bolt":
		var m := _spell_matter(hit_pos, dir, element, slot)
		if not m.is_empty():
			res["matter"] = m
		if String(ELEMENT_DTYPE.get(element, "")) == "heat":
			for b: Dictionary in occupants:
				if not bool(b.alive) and float(b.rise_at) >= 0.0 and cell_to_world(b.cell).distance_to(hit_pos) <= BONES_REACH_M + 0.6 \
						and not parted(Vector3(world_to_cell(hit_pos - dir * 0.25).x, b.cell.y, world_to_cell(hit_pos - dir * 0.25).z), Vector3(b.cell)):
					res["bones"] = _break_bones(b, "burned", slot)
	return res


func _magic_data() -> MagicData:
	if _magic == null:
		_magic = MagicData.new().load_all()
	return _magic


# ------------------------------------------------------------------ nets and burning oil (ThrownWorks)

## Whom a net or a fire can reach: {id, pos, height, radius}.
func work_rows() -> Array:
	var out: Array = []
	for rec: Dictionary in occupants:
		if bool(rec.alive) and not bool(rec.get("dormant", false)) and not bool(rec.get("db_held", false)) and float(rec.rise_anim_t) < 0.0:
			out.append({"id": String(rec.id), "pos": _body_pos(rec), "height": _height_of(rec), "radius": float(rec.radius), "friend": false})
	return out


## Seconds the net on it will still hold.
func net_left(id: String) -> float:
	var rec := find(id)
	return float(rec.get("net_t", 0.0)) if not rec.is_empty() and bool(rec.alive) else 0.0


## A net comes down on it (weapons.json `net`): {said, left}, as ValleyCombatEncounters.entangle. One that hangs on the
## ceiling comes down with it.
func entangle(id: String, spec: Dictionary, by_slot: int) -> Dictionary:
	var rec := find(id)
	if rec.is_empty() or not bool(rec.alive):
		return {"said": &"", "left": 0.0}
	rec.awake = true
	rec.hurt_by_slot = by_slot
	rec.seen_t = -1.0
	if rec.has("db_boss"):
		rec["slow_until"] = sim_time + float(spec.get("slow_s", 2.5))
		rec["slow_k"] = float(spec.get("slow_k", 0.5))
		return {"said": &"strong", "left": 0.0}
	if float(rec.get("net_t", 0.0)) > 0.0 or sim_time < float(rec.get("net_free_at", -1.0)):
		return {"said": &"wary", "left": 0.0}
	var ai: MonsterAI = rec.ai
	var big := _height_of(rec) > float(spec.get("big_m", 2.4)) or float(rec.radius) > float(spec.get("big_m", 2.4)) * 0.5
	var s := float(spec.get("big_s" if big else "hold_s", 3.0))
	rec["net_t"] = s
	rec["net_spec"] = spec
	rec.lurk = false
	rec.special = ""
	rec.erase("drive")
	rec.hold_t = 0.0
	rec["lunging"] = false
	rec.attack_t = -1.0
	rec.reel_t = maxf(float(rec.reel_t), s)
	rec.reel_kind = "staggered"
	if String(ai.state) == "telegraph":
		ai.call("_transition", &"stalk")
	return {"said": &"held", "left": s}


func _net_tick(rec: Dictionary, dt: float) -> void:
	var left := float(rec.get("net_t", 0.0))
	if left <= 0.0:
		return
	left = maxf(0.0, left - dt) if bool(rec.alive) else 0.0
	rec["net_t"] = left
	if left > 0.0:
		rec.reel_t = maxf(float(rec.reel_t), left)
		rec.reel_kind = "staggered"
	else:
		rec["net_free_at"] = sim_time + float((rec.get("net_spec", {}) as Dictionary).get("wary_s", 6.0))


## Burning oil under it. Its wind-up goes on: fire hurts, it does not stop an arm.
func burn(id: String, hurt: float, by_slot: int) -> Dictionary:
	var rec := find(id)
	if rec.is_empty() or not bool(rec.alive):
		return {"hit": false, "target_id": id}
	var held := float(rec.hold_t)
	var res := _damage_occupant(rec, hurt, "heat", by_slot, Vector3.ZERO, 0, "fire")
	rec.burn_acc = 0.0                       # (its lair's own fire does not burn it a second time in the same moment)
	if bool(rec.alive):
		rec.hold_t = held
	return res


## Bones that would stand again and lie in the burning oil will not.
func burn_bones(at: Vector3, r: float, by_slot: int) -> int:
	var n := 0
	for b: Dictionary in occupants:
		if not bool(b.alive) and float(b.rise_at) >= 0.0 and not bool(b.bones_broken) and cell_to_world(b.cell).distance_to(at) <= r + 0.4:
			_break_bones(b, "burned", by_slot)
			n += 1
	return n


## Burning oil on the lair's own straw and silk: the ops of the flask's row, blamed on the slot that threw it.
func spill(at: Vector3, what: String, ops: Array, by_slot: int) -> Dictionary:
	return _matter_ops(at, Vector3.DOWN, what, ops, by_slot)


## How fast it goes against MonsterAI's own walk, a net's drag on a strong one counted in.
func _pace_of(rec: Dictionary) -> float:
	return float(rec.pace) * float(rec.get("sf_pace", 1.0)) * (float(rec.get("slow_k", 1.0)) if sim_time < float(rec.get("slow_until", -1.0)) else 1.0)


## The bolt's spell ops (data/magic/spells.json) applied to the lair arena the point lies in, blamed on the caster's
## slot. Returns {room_id, spell, blame_slot, ops} or {} when the point is in no arena.
func _spell_matter(hit_pos: Vector3, dir: Vector3, element: String, slot: int) -> Dictionary:
	var spell_id := String(ELEMENT_SPELL.get(element, ""))
	if spell_id == "" or arenas.is_empty():
		return {}
	var row := _magic_data().spell(spell_id)
	if row.is_empty():
		return {}
	return _matter_ops(hit_pos, dir, spell_id, row.get("ops", []), slot)


func _matter_ops(hit_pos: Vector3, dir: Vector3, spell_id: String, row_ops: Array, slot: int) -> Dictionary:
	var rids := arenas.keys()
	rids.sort()
	for rid: Variant in rids:
		var a: Dictionary = arenas[rid]
		var reactor: SimReactor = a.reactor
		if reactor == null or reactor.sim == null:
			continue
		var lc := world_to_cell(hit_pos) - Vector3(a.origin as Vector3i)
		if lc.x < -2.0 or lc.z < -2.0 or lc.y < -2.0 or lc.x > ARENA_SIZE.x + 2 or lc.z > ARENA_SIZE.z + 2 or lc.y > ARENA_SIZE.y + 2:
			continue
		var blame := clampi(PLAYER_BLAME_BASE + maxi(0, slot), 1, 9)
		var ops: Array[String] = []
		reactor.sim.set_op_blame(blame)
		for op: Dictionary in row_ops:
			match String(op.get("op", "")):
				"paint":
					var r := float(op.get("radius_cells", 1.0))
					var mid := reactor.mid(String(op.get("material", "")))
					if mid > 0:
						reactor.sim.paint(lc - dir * (r + 1.0), r, mid, bool(op.get("replace_solids", false)), false)
						ops.append("paint")
				"add_heat":
					reactor.sim.add_heat(lc + dir, float(op.get("radius_cells", 4.0)), float(op.get("degrees", 400.0)))
					a["lit_by_slot"] = slot
					ops.append("add_heat")
				"discharge":
					reactor.sim.discharge(lc, float(op.get("power", 100.0)), float(op.get("seconds", 0.3)))
					ops.append("discharge")
		reactor.sim.set_op_blame(0)
		a["focus_pt"] = lc
		heat_arena(String(rid))
		var ev := {"kind": "spell_matter", "spell": spell_id, "slot": slot, "room_id": String(rid), "blame_slot": blame, "ops": ops}
		matter_events.append(ev)
		return ev
	return {}


## Fire in a lair burns the bodies standing in it. The damage is the slot's whose spell lit the lair (its kill and
## loot), or no one's when a goblin's own torch did.
func _burn_in_arena(rid: String, a: Dictionary, dt: float) -> void:
	if not _arena_burning(a):
		return
	var reactor: SimReactor = a.reactor
	var a_off := Vector3(a.origin as Vector3i)
	for rec: Dictionary in occupants:
		if not bool(rec.alive) or String(rec.arena) != rid:
			continue
		rec.burn_acc = float(rec.burn_acc) + dt
		if float(rec.burn_acc) < BURN_EVERY_S:
			continue
		rec.burn_acc = 0.0
		var lc := Vector3(rec.cell) - a_off
		var smp: Dictionary = reactor.sim.sample(lc + Vector3(0.0, 4.0, 0.0), 5.0)
		if float(smp.get("fire", 0.0)) <= 0.0:
			continue
		var ai: MonsterAI = rec.ai
		var slot := int(a.get("lit_by_slot", -1))
		if slot >= 0:
			if not ai.actors_by_slot.has(slot):
				ai.set_actor_slot(slot, ai.cell_pos, 100.0)
			var hp0 := ai.hp
			ai.apply_damage_from_slot(slot, BURN_DMG, "heat")
			if ai.hp >= hp0:
				ai.hp = maxf(0.0, ai.hp - BURN_DMG * ai.damage_multiplier("heat"))
		else:
			ai.hp = maxf(0.0, ai.hp - BURN_DMG * ai.damage_multiplier("heat"))
		rec.hurt_t = 0.0
		if ai.hp <= 0.0:
			_fall_to_fire(rec, slot)


func _fall_to_fire(rec: Dictionary, slot: int) -> void:
	rec.alive = false
	rec.corpse_t = 0.0
	rec.hold_t = 0.0
	rec.special = ""
	_schedule_rise(rec, "heat")
	var loot: Dictionary = {}
	if slot >= 0:
		kills_by_slot[slot] = int(kills_by_slot.get(slot, 0)) + 1
		loot = _roll_loot(rec, slot)
	_hit_seq += 1
	var h := _height_of(rec)
	combat_hit.emit({"hit": true, "hit_seq": _hit_seq, "target_id": String(rec.id), "target_name": String(rec.display_name),
		"target_kind": String(rec.species), "damage": BURN_DMG, "damage_type": "heat", "hp": 0.0,
		"max_hp": (rec.ai as MonsterAI).max_hp, "defeated": true, "hit_stop_ms": 0, "source": "fire",
		"spark_pos": cell_to_world(rec.cell) + Vector3(0.0, h * 0.6, 0.0), "impact_material": "flesh",
		"loot_drop": loot, "attacker_slot": slot, "blocked": false, "staggered": false, "is_headshot": false})
	if bool(loot.get("ok", false)):
		loot_rolled.emit(loot)
		notice.emit(_loot_text(rec, loot))
	else:
		_say("burned", "The %s burns in its own bedding." % String(rec.display_name).to_lower())


## Where the rules have the body (arrows and bolts are tested against this).
func _body_pos(rec: Dictionary) -> Vector3:
	var p := cell_to_world(rec.cell)
	if rec.has("over"):
		return PlaceDanger.over_at(rec.over, p, bool(rec.alive))
	if bool(rec.get("lurk", false)) and bool(rec.alive):
		p.y += LURK_UP_M
	return p


## Where the body is drawn (raised while a spider lurks on the ceiling).
func _visual_pos(rec: Dictionary) -> Vector3:
	var p := _body_pos(rec)
	if bool(rec.get("lurk", false)) and bool(rec.alive):
		return p
	if rec.has("drawn") and (rec.drawn as Vector3).distance_to(p) < 0.35:
		return rec.drawn                        # the drawn body glides between the AI's 10 Hz steps
	return p


# ------------------------------------------------------------------ WS8b: the faction's save state (DungeonBarrowSave)

const SAVE_SCHEMA := 4                # 3: the barrow has halls (BarrowHalls); an older save's bodies go to their new places
const SAVE_SCHEMA_HALLS := 4          # 4: the halls and passages widened (DungeonSpace), 3: the first halls; 2 (WS8c): + each arena's fire and heat, + each occupant's awareness
const SAVE_SCHEMA_MIN := 1            # a WS8b save (no fire, no awareness) still loads: calm and cold
## Lair matter kept in a save (cells by material).
const SAVE_MATS := ["mon_web", "thatch", "ash", "char"]
## WS8c: a fire in progress is kept too: its flame cells, the fuel cells alight, and every cell of the lair boxes
## that is not at the arena's ambient temperature (whole degrees). Smoke is not kept.
const FLAME_MATS := ["fire", "ember_motes"]
const CLEAR_MATS := ["mon_web", "thatch", "fire", "ash", "char", "ember_motes", "smoke"]
const TEMP_EPS_C := 2                 # a cell within this many whole degrees of ambient counts as ambient
## MonsterAI states kept as they are; a blow in progress (telegraph, attack) or a matter trick comes back as a stalk.
const SAVE_AI_STATES := ["idle", "stalk", "flank", "flee", "enrage"]


## The faction's own bodies come first in `occupants`, its guests after them.
func own_count() -> int:
	return occupants.size() - guests.size()


## The shared (section 255) state: per occupant alive/dead, hp, a coarse position (whole voxels, 1/16 m) and facing,
## loot taken, the skeleton's rise; per lair arena its boxes and the silk, straw, ash and char cells. Whole numbers
## only, so the save reads back byte for byte.
func capture_state() -> Dictionary:
	var occ: Array = []
	for rec: Dictionary in occupants.slice(0, own_count()):
		var ai: MonsterAI = rec.ai
		var c := Vector3(rec.cell)
		occ.append({
			"id": String(rec.id),
			"alive": bool(rec.alive),
			"hp_milli": roundi(maxf(0.0, ai.hp) * 1000.0),
			"cell": [roundi(c.x), roundi(c.y), roundi(c.z)],
			"yaw_mrad": roundi(wrapf(float(rec.yaw), -PI, PI) * 1000.0),
			"loot_rolled": bool(rec.loot_rolled),
			"rise_ms": roundi((float(rec.rise_at) - sim_time) * 1000.0) if float(rec.rise_at) >= 0.0 else -1,
			"risen": bool(rec.risen),
			"bones_broken": bool(rec.bones_broken),
			"lurk": bool(rec.lurk),
		}.merged(_capture_awareness(rec)).merged(_capture_spells(rec)))
	var ar := {}
	var rids := arenas.keys()
	rids.sort()
	for rid: Variant in rids:
		var a: Dictionary = arenas[rid]
		var reactor: SimReactor = a.reactor
		if reactor == null or reactor.sim == null:
			continue
		var boxes: Array = []
		for b: Array in a.boxes:
			var lo: Vector3i = b[0]
			var hi: Vector3i = b[1]
			boxes.append([lo.x, lo.y, lo.z, hi.x, hi.y, hi.z])
		var by_id := {}
		for nm: String in SAVE_MATS:
			var m := reactor.mid(nm)
			if m > 0:
				by_id[m] = nm
		var cells := {}
		for nm: String in SAVE_MATS:
			cells[nm] = []
		for c: Vector3i in _box_cells(a):
			var m := reactor.sim.get_cell(c)
			var nm2 := String(by_id.get(m, ""))   # flame cells (fire in the air) are not kept
			if nm2 != "":
				(cells[nm2] as Array).append(c.x + ARENA_SIZE.x * (c.y + ARENA_SIZE.y * c.z))
		for nm: String in SAVE_MATS:
			(cells[nm] as Array).sort()
		ar[String(rid)] = {"boxes": boxes, "fixed": int(a.get("fixed", 0)), "cells": cells,
			"lit_by_slot": int(a.get("lit_by_slot", -1))}.merged(_capture_fire(a))
	return {
		"schema_version": SAVE_SCHEMA,
		"dungeon_seed": dungeon_seed,
		"layout_hash": String(layout.get("layout_hash", "")),
		"occupants": occ,
		"arenas": ar,
	}


## Cloud SK magic: burning, chilled, rotted and the rest, as they stand on a living body; no key without any.
static func _capture_spells(rec: Dictionary) -> Dictionary:
	var on := SpellField.pack(rec)
	return {} if on.is_empty() else {"spells": on}


## The per-slot state: what this slot killed and which hoards it took (the items themselves are in its ItemLedger).
func capture_slot(slot: int) -> Dictionary:
	var looted: Array = []
	for e: Variant in loot_by_slot.get(slot, []):
		if e is Dictionary:
			var ed: Dictionary = e
			looted.append({"occupant_id": String(ed.get("occupant_id", "")), "hoard_id": String(ed.get("hoard_id", "")),
				"coin_cp": int(ed.get("coin_cp", 0)), "roll_count": int(ed.get("roll_count", 0))})
	var k := int(kills_by_slot.get(slot, 0))
	if looted.is_empty() and k == 0:
		return {}
	return {"schema_version": SAVE_SCHEMA, "kills": k, "looted": looted}


## Checks a capture_state() dictionary against this faction; "" when it can be restored.
func validate_state(d: Dictionary) -> String:
	var ver := int(d.get("schema_version", 0))
	if ver < SAVE_SCHEMA_MIN or ver > SAVE_SCHEMA:
		return "barrow state schema %s is not %d..%d" % [str(d.get("schema_version", "?")), SAVE_SCHEMA_MIN, SAVE_SCHEMA]
	# A save from before the halls were widened is the same barrow (seed, bodies, loot) on another floor plan.
	if ver < SAVE_SCHEMA_HALLS:
		if int(d.get("dungeon_seed", -1)) != dungeon_seed:
			return "barrow state is for another barrow (seed %s)" % str(d.get("dungeon_seed", "?"))
	elif String(d.get("layout_hash", "")) != String(layout.get("layout_hash", "")):
		return "barrow state is for another barrow (layout %s)" % String(d.get("layout_hash", "")).substr(0, 12)
	var occ: Variant = d.get("occupants", null)
	if not (occ is Array) or (occ as Array).size() != own_count():
		return "barrow state has %s occupants, the barrow %d" % [str((occ as Array).size()) if occ is Array else "no", own_count()]
	for i in own_count():
		var o: Variant = (occ as Array)[i]
		if not (o is Dictionary) or String((o as Dictionary).get("id", "")) != String(occupants[i].id):
			return "barrow occupant %d does not match" % i
		var cell: Variant = (o as Dictionary).get("cell", null)
		if not (cell is Array) or (cell as Array).size() != 3:
			return "barrow occupant %d has no cell" % i
	if not (d.get("arenas", {}) is Dictionary):
		return "barrow arenas is not a Dictionary"
	return ""


func restore_state(d: Dictionary) -> String:
	var err := validate_state(d)
	if err != "":
		return err
	var occ: Array = d.occupants
	var moved := int(d.get("schema_version", 0)) < SAVE_SCHEMA_HALLS
	for i in own_count():
		var rec: Dictionary = occupants[i]
		var o: Dictionary = occ[i]
		var ai: MonsterAI = rec.ai
		var cl: Array = o.cell
		rec.cell = Vector3(rec.home) if moved else Vector3(float(cl[0]), float(cl[1]), float(cl[2]))
		ai.cell_pos = Vector3(rec.cell)
		rec.yaw = float(o.get("yaw_mrad", 0)) / 1000.0
		ai.hp = clampf(float(o.get("hp_milli", 0)) / 1000.0, 0.0, ai.max_hp)
		rec.alive = bool(o.get("alive", true)) and ai.hp > 0.0
		rec.loot_rolled = bool(o.get("loot_rolled", false))
		rec.risen = bool(o.get("risen", false))
		rec.bones_broken = bool(o.get("bones_broken", false))
		rec.lurk = bool(o.get("lurk", false))
		var rise_ms := int(o.get("rise_ms", -1))
		rec.rise_at = sim_time + float(rise_ms) / 1000.0 if rise_ms >= 0 and not bool(rec.alive) else -1.0
		rec.awake = false
		rec.hurt_by_slot = -1
		rec.hold_t = 0.0
		if float(rec.get("net_t", 0.0)) > 0.0:
			rec["net_t"] = 0.0                    # (the net itself lies in the thrower's book)
			rec.reel_t = 0.0
			rec.reel_kind = ""
		rec.erase("drive")
		if rec.has("over"):                       # it stands where it went over: a save knows no body in the air
			rec.erase("over")
			rec.reel_t = 0.0
			rec.reel_kind = ""
		rec.attack_t = -1.0
		rec.hurt_t = -1.0
		rec.rise_anim_t = -1.0
		rec.special = ""
		rec.special_slot = -1
		SpellField._clear_fields(rec)
		rec.erase("sf_saved")
		if bool(rec.alive) and o.get("spells") is Dictionary:      # cloud SK magic: SpellField lays them on again
			rec["sf_saved"] = (o["spells"] as Dictionary).duplicate(true)
		if not bool(rec.alive):
			ai.hp = 0.0
			rec.corpse_t = 0.45 if float(rec.rise_at) >= 0.0 else CORPSE_S + 1.0
		else:
			rec.corpse_t = -1.0
		if ai.hp < ai.max_hp:
			ai.state = &"idle"
		if not moved:
			_restore_awareness(rec, o)
	var ar: Dictionary = {} if moved else d.get("arenas", {})     # the webs and straw lie in other places now
	for rid: Variant in ar.keys():
		var a: Dictionary = arenas.get(String(rid), {})
		var sa: Variant = ar[rid]
		if a.is_empty() or not (sa is Dictionary):
			continue
		_restore_arena(a, sa as Dictionary)
	_matter_dirty = true
	_refresh_matter_visual()
	_sync_visuals(0.0)
	return ""


func _restore_arena(a: Dictionary, sa: Dictionary) -> void:
	var reactor: SimReactor = a.reactor
	if reactor == null or reactor.sim == null:
		return
	var old_cells := _box_cells(a).duplicate()
	var boxes: Array = []
	for b: Variant in sa.get("boxes", []):
		if b is Array and (b as Array).size() == 6:
			var bb: Array = b
			boxes.append([Vector3i(int(bb[0]), int(bb[1]), int(bb[2])), Vector3i(int(bb[3]), int(bb[4]), int(bb[5]))])
	a["boxes"] = boxes
	a["lit_by_slot"] = int(sa.get("lit_by_slot", -1))
	a["hot_t"] = 0.0
	var clear_ids := {}
	for nm: String in CLEAR_MATS:
		var m := reactor.mid(nm)
		if m > 0:
			clear_ids[m] = true
	for c: Vector3i in old_cells + _box_cells(a):
		if clear_ids.has(reactor.sim.get_cell(c)):
			reactor.sim.set_cell(c, 0, false)
	var web_blame := 0
	for rec: Dictionary in occupants:
		if String(rec.arena) == String(a.get("room_id", "")) and String(rec.species) == "giant_spider":
			web_blame = (rec.ai as MonsterAI).blame_slot
			break
	var cells: Dictionary = sa.get("cells", {})
	for nm: String in SAVE_MATS:
		var m := reactor.mid(nm)
		if m <= 0:
			continue
		reactor.sim.set_op_blame(web_blame if nm == "mon_web" else 0)
		for idx_v: Variant in cells.get(nm, []):
			var idx := int(idx_v)
			var c := Vector3i(idx % ARENA_SIZE.x, (idx / ARENA_SIZE.x) % ARENA_SIZE.y, idx / (ARENA_SIZE.x * ARENA_SIZE.y))
			reactor.sim.set_cell(c, m, true)
	reactor.sim.set_op_blame(0)
	_restore_fire(a, sa)


# ------------------------------------------------------------------ WS8c: fire, heat and awareness in the save

static func _cell_idx(c: Vector3i) -> int:
	return c.x + ARENA_SIZE.x * (c.y + ARENA_SIZE.y * c.z)


static func _idx_cell(idx: int) -> Vector3i:
	return Vector3i(idx % ARENA_SIZE.x, (idx / ARENA_SIZE.x) % ARENA_SIZE.y, idx / (ARENA_SIZE.x * ARENA_SIZE.y))


## An arena's fire and heat, coarse and in whole numbers: the flame cells by material, the fuel cells alight
## ("burning"), [cell, degrees] pairs (flattened, by cell) for every lair cell off the ambient temperature, and the
## point a spell set it alight at. A calm arena gives empty lists.
func _capture_fire(a: Dictionary) -> Dictionary:
	var reactor: SimReactor = a.reactor
	var amb := roundi(reactor.sim.get_ambient())
	var flame_ids := {}
	var flame := {}
	for nm: String in FLAME_MATS:
		flame[nm] = []
		var m := reactor.mid(nm)
		if m > 0:
			flame_ids[m] = nm
	var fuel_ids := {}
	for nm2: Variant in reactor.mat_ids.keys():
		if float((reactor.mat_defs.get(nm2, {}) as Dictionary).get("fuel", 0.0)) > 0.0:
			fuel_ids[int(reactor.mat_ids[nm2])] = true
	var pending: Variant = a.get("burn_pending", null)
	var burning: Array = []
	var temp_at := {}
	for c: Vector3i in _box_cells(a):
		var m := reactor.sim.get_cell(c)
		var idx := _cell_idx(c)
		if flame_ids.has(m):
			(flame[flame_ids[m]] as Array).append(idx)
		elif pending == null and fuel_ids.has(m) and bool(reactor.sim.probe(c).get("burning", false)):
			burning.append(idx)
		var t := roundi(reactor.sim.get_temperature(c))
		if absi(t - amb) >= TEMP_EPS_C:
			temp_at[idx] = t
	if pending is Array:
		burning = (pending as Array).duplicate()     # restored, not yet stepped: alight again on its first step
	for nm: String in FLAME_MATS:
		(flame[nm] as Array).sort()
	burning.sort()
	var keys := temp_at.keys()
	keys.sort()
	var temps: Array = []
	for k: Variant in keys:
		temps.append(int(k))
		temps.append(int(temp_at[k]))
	var focus: Array = []
	if a.get("focus_pt") is Vector3:
		var f: Vector3 = a.focus_pt
		focus = [roundi(f.x), roundi(f.y), roundi(f.z)]
	return {"flame": flame, "burning": burning, "temps": temps, "focus": focus}


## Puts a saved fire back: flame cells, temperatures (every other lair cell back to ambient), and the fuel cells that
## were alight. MatterSim sets its burning flag itself, so those cells keep their saved heat (above their ignition
## point) and catch again on the arena's first step; until then the save reports them as they were saved.
func _restore_fire(a: Dictionary, sa: Dictionary) -> void:
	var reactor: SimReactor = a.reactor
	a.erase("burn_pending")
	a.erase("focus_pt")
	a.erase("burn_focus")
	var flame: Dictionary = sa.get("flame", {}) if sa.get("flame", {}) is Dictionary else {}
	var lit: Array[Vector3i] = []
	for nm: String in FLAME_MATS:
		var m := reactor.mid(nm)
		if m <= 0:
			continue
		for idx_v: Variant in flame.get(nm, []):
			var c := _idx_cell(int(idx_v))
			reactor.sim.set_cell(c, m, false)
			lit.append(c)
	var saved := {}
	var temps: Array = sa.get("temps", []) if sa.get("temps", []) is Array else []
	for i in range(0, temps.size() - 1, 2):
		saved[int(temps[i])] = int(temps[i + 1])
	var amb := reactor.sim.get_ambient()
	for c: Vector3i in _box_cells(a):
		if not saved.has(_cell_idx(c)) and absi(roundi(reactor.sim.get_temperature(c)) - roundi(amb)) >= TEMP_EPS_C:
			reactor.sim.set_temperature(c, amb)
	for k: Variant in saved.keys():
		reactor.sim.set_temperature(_idx_cell(int(k)), float(saved[k]))
	var burning: Array = []
	for idx_v: Variant in sa.get("burning", []):
		burning.append(int(idx_v))
		lit.append(_idx_cell(int(idx_v)))
	burning.sort()
	if not burning.is_empty():
		a["burn_pending"] = burning
	var focus: Variant = sa.get("focus", [])
	if focus is Array and (focus as Array).size() == 3:
		a["focus_pt"] = Vector3(float(focus[0]), float(focus[1]), float(focus[2]))
	if not lit.is_empty():
		a["hot_t"] = HOT_HOLD_S
		if not a.has("focus_pt"):
			var sum := Vector3.ZERO
			for c: Vector3i in lit:
				sum += Vector3(c)
			a["burn_focus"] = sum / float(lit.size())   # a fire no spell lit (a goblin's torch) burns on too


## An occupant's awareness, coarse: awake, its quarry's slot, who last hurt it, its MonsterAI state, its grudges
## ([slot, aggro x 1000] flattened) and where it last saw each player it was watching ([slot, x, y, z] cells).
## A calm (or dead) body gives awake false, slots -1, "idle" and empty lists.
func _capture_awareness(rec: Dictionary) -> Dictionary:
	var ai: MonsterAI = rec.ai
	var alive := bool(rec.alive)
	var aware := alive and bool(rec.awake)
	var st := String(ai.state)
	if not SAVE_AI_STATES.has(st):
		st = "stalk"
	var aggro: Array = []
	var seen: Array = []
	if alive:
		var ks := ai.aggro_by_slot.keys()
		ks.sort()
		for k: Variant in ks:
			var milli := roundi(float(ai.aggro_by_slot[k]) * 1000.0)
			if milli > 0:
				aggro.append(int(k))
				aggro.append(milli)
	if aware:
		var ks2 := ai.actors_by_slot.keys()
		ks2.sort()
		for k2: Variant in ks2:
			var act: Dictionary = ai.actors_by_slot[k2]
			if bool(act.get("active", false)):
				var p: Vector3 = act.get("pos", Vector3.ZERO)
				seen.append_array([int(k2), roundi(p.x), roundi(p.y), roundi(p.z)])
	return {
		"awake": aware,
		"target_slot": ai.target_slot if aware else -1,
		"hurt_by_slot": (int(rec.rouse_slot) if float(rec.get("rouse_t", -1.0)) >= 0.0 else int(rec.hurt_by_slot)) if alive else -1,      # (the hoard is open: it wakes after a load too)
		"ai_state": st if aware else "idle",
		"aggro_milli": aggro,
		"seen": seen,
	}


func _restore_awareness(rec: Dictionary, o: Dictionary) -> void:
	if not o.has("awake") or not bool(rec.alive):
		return                                   # a WS8b save, or a dead body: it comes back unaware
	var ai: MonsterAI = rec.ai
	rec.hurt_by_slot = int(o.get("hurt_by_slot", -1))
	ai.actors_by_slot.clear()
	ai.aggro_by_slot.clear()
	var seen: Array = o.get("seen", []) if o.get("seen", []) is Array else []
	for i in range(0, seen.size() - 3, 4):
		ai.set_actor_slot(int(seen[i]), Vector3(float(seen[i + 1]), float(seen[i + 2]), float(seen[i + 3])), 100.0, false, true)
	var ag: Array = o.get("aggro_milli", []) if o.get("aggro_milli", []) is Array else []
	for j in range(0, ag.size() - 1, 2):
		var slot := int(ag[j])
		if slot < 0:
			continue
		if not ai.actors_by_slot.has(slot):
			ai.set_actor_slot(slot, ai.cell_pos, 100.0, false, false)
		ai.aggro_by_slot[slot] = float(ag[j + 1]) / 1000.0
	rec.awake = bool(o.get("awake", false))
	if bool(rec.awake):
		ai.target_slot = int(o.get("target_slot", -1))
		var st := String(o.get("ai_state", "stalk"))
		ai.state = StringName(st) if SAVE_AI_STATES.has(st) else &"stalk"
	else:
		ai.target_slot = -1


func restore_slot(slot: int, d: Dictionary) -> void:
	if d.is_empty():
		return
	kills_by_slot[slot] = maxi(0, int(d.get("kills", 0)))
	var lst: Array = []
	for e: Variant in d.get("looted", []):
		if e is Dictionary:
			var ed: Dictionary = e
			var occ := find(String(ed.get("occupant_id", "")))
			lst.append({"ok": true, "slot": slot, "occupant_id": String(ed.get("occupant_id", "")),
				"species": String(occ.get("species", "")), "hoard_id": String(ed.get("hoard_id", "")),
				"roll_count": int(ed.get("roll_count", 0)), "coin_cp": int(ed.get("coin_cp", 0)),
				"commodities": [], "items": [], "error": "", "restored": true})
	loot_by_slot[slot] = lst


## Every slot with barrow history (kills or loot), sorted.
func history_slots() -> Array[int]:
	var seen := {}
	for k: Variant in loot_by_slot.keys():
		seen[int(k)] = true
	for k2: Variant in kills_by_slot.keys():
		seen[int(k2)] = true
	var out: Array[int] = []
	for k3: Variant in seen.keys():
		out.append(int(k3))
	out.sort()
	return out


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
		if a.get("focus_pt") is Vector3:
			focus[1000] = a.focus_pt              # WS8b: where a spell set it alight burns on, cast from afar or not
		elif a.get("burn_focus") is Vector3:
			focus[1001] = a.burn_focus            # WS8c: a fire restored from a save burns on where it was
		reactor.set_focus_slots(focus, 40.0)
		reactor.sim.step(dt)
		a.erase("burn_pending")                  # WS8c: the restored fuel has caught again (its own burning flag)
		_burn_in_arena(String(rid), a, dt)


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
				var col: Color = MATTER_COLORS[String(ids[m])]
				var tall := 1.0
				if String(ids[m]) == "thatch":       # trodden straw: stalks of several browns, lumpy, thin at the hem
					var h := VoxelVolume.hash3(c.x / 3, c.y, c.z + c.x % 2)
					col = col.darkened(0.45 * h) if h < 0.8 else col.lightened(0.12)
					tall = 0.25 + 0.75 * VoxelVolume.hash3(c.x, c.y + 7, c.z)
					for n: Vector3i in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
						if reactor.sim.get_cell(c + n) != m:
							tall *= 0.45
				xfs.append(Transform3D(Basis.from_scale(Vector3(1.0, tall, 1.0)), (a_origin + Vector3(c) + Vector3(0.5, 0.5 * tall, 0.5) + local_off) * S))
				cols.append(col)
		a["burning"] = burning
	if _matter_mm == null or _matter_mm.multimesh == null:
		return
	var mm := _matter_mm.multimesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
		mm.set_instance_color(i, cols[i])


# ------------------------------------------------------------------ visuals

func _sync_visuals(dt: float) -> void:
	if not visuals_built:
		return
	_sync_crowds(dt)
	_show_drops(dt)
	for rec: Dictionary in occupants:
		var mmi: MultiMeshInstance3D = _species_mm.get(rec.species, null)
		if mmi == null or int(rec.mm_index) < 0:
			continue
		var pos := (Vector3(rec.cell) + local_off) * S if not rec.has("over") else _body_pos(rec) - world_base
		var basis := Basis(Vector3.UP, float(rec.yaw))
		if bool(rec.alive) and bool(rec.lurk):
			# Clinging to the ceiling, belly up, until it drops.
			pos.y += LURK_UP_M
			basis = basis * Basis(Vector3.FORWARD, PI)
			rec["body"] = OccupantBody.fresh(pos, float(rec.yaw))
			mmi.multimesh.set_instance_custom_data(int(rec.mm_index), Color(0.0, 0.0, 0.0, 0.35))
			mmi.multimesh.set_instance_transform(int(rec.mm_index), Transform3D(basis, pos))
			continue
		var posed := OccupantBody.pose(rec, pos, dt, sim_time, _cur_windup(rec), _quarry_gap(rec), CORPSE_S)
		rec["drawn"] = world_base + (rec.body.pos as Vector3)
		mmi.multimesh.set_instance_transform(int(rec.mm_index), posed[0])
		mmi.multimesh.set_instance_custom_data(int(rec.mm_index), posed[1])


## How a body leans with the ground it stands on: a hall's floor is level (WildBestiary's is not).
func _on_slope(_rec: Dictionary, _at: Vector3, _clip: String, _dt: float) -> Basis:
	return Basis.IDENTITY


## Centre to centre distance to whoever the body is fighting (as of this tick's rows); INF when nobody.
func _quarry_gap(rec: Dictionary) -> float:
	var best := INF
	var me := cell_to_world(rec.cell)
	for row: Dictionary in _rows:
		var actor := row.get("actor") as RigActor
		if actor != null and is_instance_valid(actor):
			var d := actor.global_position - me
			best = minf(best, Vector2(d.x, d.z).length())
	return best


## The animal-kit occupants. The rearing tell fills the wind-up; the last STRIKE_S of it is the drop, so the fangs
## arrive (STRIKE_LANDS of the clip) on the instant the rules resolve the blow, stepping in as far as its quarry stands.
func _sync_crowds(dt: float) -> void:
	for sid: String in _crowds:
		(_crowds[sid] as CreatureCrowd).begin()
	for rec: Dictionary in occupants:
		var key := String(rec.species)
		if not _crowds.has(key):
			var nv := variants_of(String(key)).size()
			key = "%s#%d" % [key, posmod(int(rec.uid), maxi(nv, 1))]
		var crowd: CreatureCrowd = _crowds.get(key, null)
		if crowd == null:
			continue
		var pos := (Vector3(rec.cell) + local_off) * S if not rec.has("over") else _body_pos(rec) - world_base
		if not rec.has("play"):
			rec.play = CreatureCrowd.Play.new()
			(rec.play as CreatureCrowd.Play).phase = fposmod(float(rec.uid) * 0.37, 1.0)
			rec.drawn_at = pos
			rec.drawn_yaw = float(rec.yaw)
		var play: CreatureCrowd.Play = rec.play
		play.blood = float(rec.get("blood", 0.0))
		var lurking := bool(rec.alive) and bool(rec.lurk)
		# The rules move it a cell at a time; the body follows smoothly and its feet go by what it covered.
		var was: Vector3 = rec.drawn_at
		var at := pos if was.distance_to(pos) > 1.2 or dt <= 0.0 else was.lerp(pos, minf(1.0, dt * 14.0))
		var metres := Vector2(at.x - was.x, at.z - was.z).length() if was.distance_to(pos) <= 1.2 else 0.0
		rec.drawn_at = at
		rec.drawn_yaw = lerp_angle(float(rec.drawn_yaw), float(rec.yaw), minf(1.0, dt * 10.0)) if dt > 0.0 else float(rec.yaw)
		var basis := Basis(Vector3.UP, float(rec.drawn_yaw))
		var clip := "stand"
		var phase := -1.0
		var lunge := 0.0
		var gasps := false
		var kit := float(rec.height_m) > 0.0             # a monster of the kit: rests, notices, runs, has a second attack
		var speed := metres / dt if dt > 0.0 else 0.0
		rec.gait_mps = lerpf(float(rec.get("gait_mps", 0.0)), speed, minf(1.0, dt * 8.0))
		var mends := crowd.has_clip("reassemble")       # bones: they lie as a heap, fall apart, and stand again
		if not bool(rec.alive) and mends and bool(rec.get("dormant", false)):
			clip = "heap"
		elif not bool(rec.alive) and mends and float(rec.rise_at) >= 0.0 and not bool(rec.bones_broken):
			clip = "dead"                                 # waiting to knit: it lies as it fell, and does not sink
		elif not bool(rec.alive):
			if float(rec.corpse_t) > CORPSE_S:
				continue
			clip = "dead"
			at.y -= clampf((float(rec.corpse_t) - (CORPSE_S - 2.0)) / 2.0, 0.0, 1.0) * 0.5
		elif mends and float(rec.rise_anim_t) >= 0.0:
			clip = "reassemble" if bool(rec.get("risen", false)) else "rise"
			phase = clampf(float(rec.rise_anim_t) / RISE_ANIM_S, 0.0, 1.0)
		elif float(rec.hold_t) > 0.0:
			var w := _cur_windup(rec)
			if float(rec.hold_t) <= OccupantBody.STRIKE_S and w < 100.0:
				var s := 1.0 - float(rec.hold_t) / OccupantBody.STRIKE_S
				clip = "strike"
				phase = STRIKE_LANDS * s
				var gap := _quarry_gap(rec)
				lunge = (clampf(gap - float(rec.radius) - PLAYER_RADIUS_M, 0.0, OccupantBody.STEP_MAX_M) if gap < 3.5 else 0.2) * smoothstep(0.0, 1.0, s)
			elif rec.has("charge") and float(rec.hold_t) <= float(rec.charge.run_s):
				clip = "run"
			else:
				clip = "rear"
				phase = clampf((w - float(rec.hold_t)) / maxf(w - OccupantBody.STRIKE_S, 0.05), 0.0, 1.0)
		elif lurking:
			clip = "lurk"
		elif float(rec.attack_t) >= 0.0:
			clip = "strike"
			phase = lerpf(STRIKE_LANDS, 1.0, clampf(float(rec.attack_t) / 0.35, 0.0, 1.0))
			lunge = float(rec.get("lunged", 0.0))
		elif float(rec.hurt_t) >= 0.0 or (float(rec.reel_t) > 0.0 and not bool(rec.get("db_held", false))):   # cloud DB: a held escort stands, it does not cower
			clip = "hurt"
			phase = clampf(float(rec.hurt_t) / 0.25, 0.0, 1.0) if float(rec.hurt_t) >= 0.0 else 0.4
			if float(rec.get("net_t", 0.0)) > 0.0:       # it fights the net: it bends and turns under it
				phase = 0.4 + 0.3 * sin(sim_time * 10.0 + float(rec.uid))
				basis = basis * Basis(Vector3.UP, 0.22 * sin(sim_time * 7.0 + float(rec.uid)))
			elif float(rec.hurt_t) < 0.0 and FoeTemper.blown_below(rec):      # out of breath: bent, his shoulders going
				phase = 0.45 + 0.12 * sin(sim_time * 7.0 + float(rec.uid))
				gasps = true
		elif float(rec.seen_t) >= 0.0:
			clip = "notice"
			phase = clampf(float(rec.seen_t) / NOTICE_S, 0.0, 1.0)
		elif float(rec.get("rouse_t", -1.0)) >= ROUSE_TURN_S and crowd.has_clip("notice"):
			clip = "notice"
			phase = clampf((float(rec.rouse_t) - ROUSE_TURN_S) / (ROUSE_S - ROUSE_TURN_S), 0.0, 1.0)
		elif metres > 0.0015:
			clip = "run" if kit and float(rec.gait_mps) > RUN_MPS and crowd.has_clip("run") else "walk"
		elif (kit or bool(rec.get("own_day", false))) and not bool(rec.awake) and float(rec.get("rouse_t", -1.0)) < ROUSE_TURN_S:
			clip = String(rec.get("doing", "rest" if posmod(int(rec.uid), 3) != 1 else "feed"))
		# A blow from a side (OccupantBody.side_of): wound up with the body turned and tipped to that side, square to him as it
		# lands, and carried on past him.
		var sgn := {&"right": -1.0, &"left": 1.0}.get(StringName(String(rec.get("side", ""))), 0.0) as float
		var turn := 0.0
		if sgn != 0.0 and clip == "rear":
			turn = smoothstep(0.0, 0.5, phase)
		elif sgn != 0.0 and clip == "strike":
			turn = 1.0 - phase / STRIKE_LANDS if phase < STRIKE_LANDS else -0.7 * (phase - STRIKE_LANDS) / (1.0 - STRIKE_LANDS)
		rec["turned"] = turn if clip in ["rear", "strike"] else lerpf(float(rec.get("turned", 0.0)), 0.0, 1.0 - exp(-dt * 7.0))
		if absf(float(rec.turned)) > 0.001:
			var way := sgn if sgn != 0.0 else signf(float(rec.turned))
			basis = basis * Basis(Vector3.UP, SIDE_TURN * way * float(rec.turned)) * Basis(Vector3.BACK, SIDE_TIP * -way * float(rec.turned))
		basis = basis * _on_slope(rec, at, clip, dt)
		if lurking:
			at.y += LURK_UP_M
			basis = basis * Basis(Vector3.FORWARD, PI)      # clinging to the ceiling, belly up, until it drops
		if bool(_crowd_2h.get(key, false)) and clip in ["rear", "strike"] and crowd.has_clip(clip + "_2h"):
			clip += "_2h"
		if kit and int(rec.swing_n) % 2 == 0 and clip in ["rear", "strike"] and crowd.has_clip(clip + "2"):
			clip += "2"
		if not crowd.has_clip(clip):
			clip = "stand"
		# It glides back from the lunge rather than snapping home.
		rec.lunged = lunge if lunge > 0.0 else lerpf(float(rec.get("lunged", 0.0)), 0.0, 1.0 - exp(-dt * 7.0))
		at += Vector3(sin(float(rec.drawn_yaw)), 0.0, cos(float(rec.drawn_yaw))) * float(rec.lunged)
		rec["drawn"] = world_base + at
		crowd.advance(play, clip, dt, metres, 0.05 if clip == "strike" else 0.1)
		if phase >= 0.0:
			play.phase = phase
		if float(rec.size_k) != 1.0:
			basis = basis.scaled(Vector3.ONE * float(rec.size_k))
		if kit and _as_person(rec, key, Transform3D(basis, at), "guard" if float(rec.get("brace_t", 0.0)) > 0.0 and bool(rec.alive) else ("blown" if gasps else clip), play.phase, dt):
			continue
		if gasps:
			basis = basis * Basis(Vector3.RIGHT, 0.14 + 0.05 * sin(sim_time * 7.0 + float(rec.uid)))
		var solid := 1.0 - _ghost(rec, world_base + at, dt)
		crowd.add(Transform3D(basis, at), play, int(rec.coat) if kit else int(_crowd_coat.get(key, 0)), Color(Color.WHITE, solid))
	for sid: String in _crowds:
		(_crowds[sid] as CreatureCrowd).finish()


## How far this body is faded: one that stands between a third-person lens and its hero hid the fight (the fader of the
## people, ActorFader, knows no body of a crowd). The same rule and the same pace.
func _ghost(rec: Dictionary, feet: Vector3, dt: float) -> float:
	var want := 0.0
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam != null and bool(rec.alive):
		for row: Dictionary in _rows:
			var actor := row.get("actor") as RigActor
			if actor == null or not is_instance_valid(actor):
				continue
			var chest := actor.global_position + Vector3(0.0, 1.0, 0.0)
			if cam.global_position.distance_to(chest) > 1.1:      # nearer than that he looks out of his own eyes
				want = maxf(want, ActorFader.wanted(cam.global_position, chest, feet, _height_of(rec)))
	rec["ghost"] = move_toward(float(rec.get("ghost", 0.0)), want, ActorFader.RATE * dt) if dt > 0.0 else want
	return rec.ghost


## A human foe near a player is drawn as one of the people (PersonFoe) instead of by the crowd. False: the crowd's.
func _as_person(rec: Dictionary, sid: String, xf: Transform3D, clip: String, phase: float, dt: float) -> bool:
	if not PersonFoe.has(sid):
		return false
	if not rec.has("person"):
		rec.person = PersonFoe.make(self, sid, _look_name(rec), int(rec.uid), world_seed)
		if rec.person != null:
			(rec.person as PersonFoe).stance = StringName(String(rec.get("stance", "")))
	var who := rec.person as PersonFoe
	if who == null:
		return false
	var m := INF
	var me := world_base + xf.origin
	for row: Dictionary in _rows:
		var actor := row.get("actor") as RigActor
		if actor != null and is_instance_valid(actor):
			m = minf(m, actor.global_position.distance_to(me))
	if not who.near(m):
		return false
	who.set_layers((_crowds[sid] as CreatureCrowd).layers)
	who.show(xf, clip, phase, STRIKE_LANDS, dt, float(rec.get("gait_mps", 0.0)), int(rec.swing_n), Vector3.ZERO, m)
	return true


func prepare_for_teardown() -> void:
	for rec: Dictionary in occupants:
		if rec.get("person") is PersonFoe:
			(rec.person as PersonFoe).free_all()
	for rid: Variant in arenas.keys():
		var a: Dictionary = arenas[rid]
		a.reactor = null
	arenas.clear()
	occupants.clear()
