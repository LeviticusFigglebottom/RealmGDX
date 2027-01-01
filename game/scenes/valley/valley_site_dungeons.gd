class_name ValleySiteDungeons
extends RefCounted
## Site dungeons in the valley world (docs/slice/site-dungeons/WIRING.md items 5 and 6), region on only.
##
## With the region on, every dungeon mouth leads to its own roster slot (ValleyWorld.dungeon_origin(slot)). Until this
## landed, slot N stood as a copy of the Hollowbone Barrow. Now a slot whose roster site has a SiteDungeonPlanner plan
## stands as that site's own level: SiteDungeonBuilder.build_level on a worker (blockers already opened in
## SiteDungeonSave cleared), SiteDungeonWalk.lint with its reach, SiteDungeonOccupants.plan, SiteDungeonLights.plan,
## then collision (and the mesh, with visuals) in a "DungeonSlot_<n>" node under the dungeon root, where the copy stood.
##
## Play: each `mission_points` entry (keys, locks, levers, secrets, one-way doors, rewards, traps) is used with the
## interact key; its effect goes over the CommandBus (ValleySession.submit_sim_command, op site_dungeon_progress), and
## the blockers that are open afterwards are cleared from the voxels and their collision chunks rebuilt. Each
## `link_points` entry is a stair (or shaft, ladder, spiral) to the link's other level: the slot is rebuilt at that
## level and the body set down at the link's stand point there. Rooms are named on entry (SiteDungeonModel.room_banner).
##
## Slot 0 is the Hollowbone Barrow and is never touched here; with the region off nothing here runs (ValleyWorld only
## asks when `region` is set), so the barrow, its digests and test_barrow_halls are unchanged.
##
## [NEEDS PC GPU REVIEW] the mesh, materials and lights of a site level were written blind (headless, llvmpipe at
## most); collision, walk lint, play and banners are checked headless (test_valley_site_dungeon_mount).

const SiteFine := preload("res://world/dungeons/site/site_fine.gd")
const SiteMovers := preload("res://world/dungeons/site/site_movers.gd")
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Moments := preload("res://world/dungeons/db/site_moments.gd")
const MomentsLive := preload("res://world/dungeons/db/site_moments_live.gd")
const S := 1.0 / 16.0
const CHUNK := 32               # one collision shape a chunk: its tree is built on the main thread, a chunk a step
const MeshKit := preload("res://world/grammar/voxel_mesh_kit.gd")
const VIS_CHUNK := 128             # voxels a side of a drawn piece of a level: what the lens cannot see is not drawn
const NODE_PREFIX := "DungeonSlot_"
const POINT_REACH_M := 2.2
const LINK_REACH_M := 2.6
const MOUTH_REACH_M := 2.5
const STAIR_AHEAD_M := 45.0        # a level takes seconds to build since the halls were widened: begun this far from its stair
const TRAP_TREAD_M := 0.32          # a plate is 6 voxels across

## Point kinds a player may use (the rest of `mission_points`, such as set pieces and the boss dais, are scenery).
const USABLE := ["key", "lock", "secret", "oneway", "reward", "trap"]

var world: Node3D = null
## slot -> {site_id, plan, near, level, built, reach_n, walk_ok, occupants, lights, local_off, node, cleared}
var slots := {}
## slot -> {level -> job}: levels on their way or standing by, none of them in the tree. A job is {task, out: [prep],
## slain (the packs it left out), steps (what is left to assemble, null until the worker is done), ctx, ready}.
var _pending := {}
var _let_be: Array[int] = []            # workers still at a level nobody wants any more: taken in when they are done
static var planted_throw := false        # (tests: as it was, every kill throws the level ahead away and waits for its worker)
## Main-thread milliseconds of each assembly step so far, by name: [count, total, worst] (tests and the perf notes).
var step_ms := {}
var _roster_digest := ""


func _init(p_world: Node3D) -> void:
	world = p_world


# ------------------------------------------------------------------ roster

## Tools and tests only: {site_id: plan} that stand in the roster for the journey's own, also after a load (SiteFilm).
static var on_trial: Dictionary = {}


## The region roster of site dungeon plans (session.site_dungeon_roster, built once from the region plan). {} when
## the region is off or the session has no roster.
func roster() -> Dictionary:
	if world == null or world.get(&"region") == null:
		return {}
	var session: Object = world.get(&"session")
	if session == null or not session.has_method(&"ensure_site_dungeon_roster"):
		return {}
	var have: Variant = session.get(&"site_dungeon_roster")
	if have is Dictionary and String((have as Dictionary).get("source", "")) == "region_plan" and (have as Dictionary).has("plans_by_site_id"):
		if not on_trial.is_empty():
			var plans: Dictionary = (have as Dictionary).plans_by_site_id
			var was: Dictionary = (have as Dictionary).get("after_base", {})      # (life after lays its own copy over a plan: then the trial is what lies under it, or each asking made a new copy)
			for tid: String in on_trial:
				if not (was.has(tid) and is_same(was[tid], on_trial[tid])):
					was.erase(tid)
					plans[tid] = on_trial[tid]
		ValleySecondMouth.mark(have as Dictionary, (world.get(&"region") as Object).get(&"design"))
		return SiteAfterLive.overlay_roster(session, have as Dictionary)   # cloud DB life after: plans as they stand now
	var design: Variant = (world.get(&"region") as Object).get(&"design")
	var rplan: Variant = (design as Object).get(&"plan") if design is Object else null
	if not (rplan is Dictionary) or (rplan as Dictionary).is_empty():
		return {}
	var made := session.call(&"ensure_site_dungeon_roster", rplan) as Dictionary
	ValleySecondMouth.mark(made, design)
	return made


## {site_id, plan, near} of the roster site in dungeon slot `slot`, or {} (slot 0, region off, no plan).
func site_for_slot(slot: int) -> Dictionary:
	if slot <= 0:
		return {}
	var r := roster()
	var slots_by: Dictionary = r.get("slots_by_site_id", {})
	var ids := slots_by.keys()
	ids.sort()
	for sid: Variant in ids:
		if int(slots_by[sid]) == slot:
			var plan: Dictionary = (r.get("plans_by_site_id", {}) as Dictionary).get(sid, {})
			if plan.is_empty() or (plan.get("levels", []) as Array).is_empty():
				return {}
			return {site_id = String(sid), plan = plan, near = (r.get("near_by_site_id", {}) as Dictionary).get(sid, {})}
	return {}


static func save_of(session: Object) -> SiteDungeonSave:
	return SiteDungeonSave.of(session) if session != null else null


# ------------------------------------------------------------------ build (pure, worker-safe)

## Level `level` of `plan`, ready to mount: the built dict with the blocker ids in `opened` cleared, its walk lint
## (reach kept), occupants and lights, and (on the same worker) the collision faces per chunk and, with
## `want_vis`, the whole-volume mesh. Touches no node and no session state.
static func prepare(plan: Dictionary, level: int, opened: Array, want_vis: bool, slain: Array = [], delve: Dictionary = {}, tick := -1) -> Dictionary:
	var ms := {_at = Time.get_ticks_usec()}
	var built := SiteDungeonBuilder.build_level(plan, level)
	_lap(ms, "stone")
	SiteLive.site(plan)   # cloud DB: the rooms' furnishing, clues and puzzles, made here on the worker, not on the frame that first asks
	_lap(ms, "furnish")
	var cleared := {}
	for id: Variant in opened:
		if clear_blocker(built, String(id)):
			cleared[String(id)] = true
	SitePuzzlePieces.lay(built, plan, level)   # the puzzles' bells, levers and weights, before the walk is measured round them
	SitePuzzleShapes.warm(built, plan)
	_lap(ms, "puzzles")
	# The volume is finished: its collision and, where nothing is drawn finer than its voxels, its meshes are made beside the walk and the
	# occupants, which only read it too. SiteFine takes voxels out while the meshes are made: then they wait until nobody reads any more.
	var shell := {}
	var own_things := not (built.get("fine", []) as Array).is_empty()
	var rounds: Array[PackedVector4Array] = rounds_of(built, local_off_of((built["volume"] as VoxelVolume).get_size()))
	var shell_task := WorkerThreadPool.add_task(ValleySiteDungeons._shell_of.bind(built["volume"], want_vis and not own_things, shell, rounds), true, "site dungeon shell")   # l10n: ok (a task's name in the profiler)
	var walk := SiteDungeonWalk.lint(built, plan, level, {keep_reach = true})
	_lap(ms, "walk")
	var reach: Dictionary = walk.get("reach", {})
	# cloud DB: the journey's delve setting sizes the packs (and the party that goes down together); {} as before
	var occ := SiteDungeonOccupants.plan(DelveNumbers.packs_for(plan, delve, int(delve.get("players", 1))) if not delve.is_empty() else plan, level, built, reach)
	occ["occupants"] = DbBossBook.own_body(occ.get("occupants", []), plan)   # cloud DB: a boss with a figure of his own
	var posts := SitePostsLive.lay(plan, level, built, reach, occ.get("occupants", []), delve)   # cloud DB: what this level asks him to decide (POSTS.md)
	occ["occupants"] = posts.rows
	var room_cells: Dictionary = posts.get("cells", {})       # the floor sorted into rooms: over a second for a large level, so never on the frame
	posts.erase("cells")
	if room_cells.is_empty() and not reach.is_empty():
		var rids: Array = (built.get("rooms", {}) as Dictionary).keys()
		rids.sort()
		room_cells = SiteDungeonOccupants._cells_by_room(built.get("rooms", {}), rids, reach, built.get("origin", Vector3i.ZERO))
	var moments := Moments.lay(plan, level, built, room_cells, occ.get("occupants", []), posts)      # what happens there, once (docs/cloud/db/MOMENTS.md)
	occ["occupants"] = moments.rows
	var near_cells := DbBossLive.near_cells(plan, built, level, room_cells)
	if tick >= 0 and DungeonWatch.kept(plan):
		occ["occupants"] = DungeonWatch.away(occ.get("occupants", []) as Array, int(plan.get("seed", 1)) * 31 + level, tick)   # those out for food
	var fielded := field_roster(occ.get("occupants", []), slain)
	_lap(ms, "who stands")      # l10n: ok (a stopwatch's or a task's name, never shown)
	var best_seed := (int(plan.get("seed", 1)) * 31 + level) & 0x7fffffff
	var best_pre := DungeonBestiary.plan_data(built, reach, best_seed, fielded.roster) if not (fielded.roster as Array).is_empty() else {}
	if not best_pre.is_empty():
		best_pre["layout"] = layout_of(occ.get("occupants", []), slain, best_pre["monster_data"])
	_lap(ms, "their ways")      # l10n: ok (a stopwatch's or a task's name, never shown)
	var vol: VoxelVolume = built["volume"]
	var sz := vol.get_size()
	var off := local_off_of(sz)
	if own_things:
		WorkerThreadPool.wait_for_task_completion(shell_task)
	var fines: Array = []
	var movers: Array = []                             # what of a room's own things can move (SiteMovers)
	if want_vis:
		var under := SiteFine.hide(built)              # what is drawn finer than its voxels is not drawn twice
		DungeonBestiary.warm(fielded.roster)       # the first sight of a species builds its model: 2.3 s in the frame
		if own_things:
			shell["meshes"] = _meshes_of(vol, rounds)
		SiteFine.show_again(built, under)
		_lap(ms, "meshes")
		for f: RefCounted in built.get("fine", []):
			var mv: Dictionary = f.get("mover")
			if mv.is_empty():
				fines.append(f.call(&"mesh", off))
			else:
				movers.append(mv.merged({mesh = f.call(&"mesh", -(mv.at as Vector3)), at = ((mv.at as Vector3) + off) * S}, true))
	for f2: RefCounted in built.get("fine", []):
		f2.call(&"done")
	_lap(ms, "fine")
	# The level's pools and flooded runs: a water field of their own (the barrow's kind), so swimming, drowning and
	# wet feet work there; drawn as the barrow's water is, dry columns sunk out of sight while meshing.
	var wf: RefCounted = null
	var wm: ArrayMesh = null
	var wat := water_of(built)
	if not (wat.water_pools as Array).is_empty() or not (wat.wet as Array).is_empty():
		wf = DungeonGrammar.build_water_field(wat, S)
		if is_instance_valid(wf):
			wf.set(&"offset", off)
			_wet_cells(wf, wat)
			if want_vis:
				var wet: PackedFloat32Array = wf.get("levels")
				var sunk := wet.duplicate()
				for wi in sunk.size():
					if sunk[wi] <= 0.0:
						sunk[wi] = -64.0
				wf.set("levels", sunk)
				wm = wf.call(&"build_liquid_mesh", 8)
				wf.set("levels", wet)
	_lap(ms, "water")
	if not own_things:
		WorkerThreadPool.wait_for_task_completion(shell_task)
	return {
		water_field = wf, water_mesh = wm,
		built = built, level = level, cleared = cleared, local_off = off,
		walk_ok = bool(walk.get("ok", false)),
		reach_n = reach.size(), occupants = occ.get("occupants", []), occupants_ok = bool(occ.get("ok", false)),
		lights = SiteDungeonLights.plan(built), faces = shell.faces, meshes = shell.meshes, fines = fines, movers = movers,
		reach = reach, roster = fielded.roster, pack_bodies = fielded.pack_bodies, best_seed = best_seed, best_pre = best_pre,
		delve = delve, posts = posts, moments = moments, room_cells = room_cells, near_cells = near_cells, ms = ms,
	}


## What each part of a level's build took its worker, for the tools (`ms` of what prepare gives).
static func _lap(ms: Dictionary, what: String) -> void:
	var now := Time.get_ticks_usec()
	ms[what] = (now - int(ms._at)) / 1000.0
	ms._at = now


## The collision faces per chunk and, with `want_vis`, the drawn pieces of a finished level, into `out`.
static func _shell_of(vol: VoxelVolume, want_vis: bool, out: Dictionary, rounds: Array[PackedVector4Array]) -> void:
	var sz := vol.get_size()
	var off := local_off_of(sz)
	var faces: Array = []
	for cz in range(0, sz.z, CHUNK):
		for cx in range(0, sz.x, CHUNK):
			faces.append(vol.build_collision(Vector2i(cx, cz), Vector2i(mini(sz.x, cx + CHUNK), mini(sz.z, cz + CHUNK)), S, off))
	out["faces"] = faces
	out["meshes"] = _meshes_of(vol, rounds) if want_vis else []


static func _meshes_of(vol: VoxelVolume, rounds: Array[PackedVector4Array]) -> Array:
	var sz := vol.get_size()
	var off := local_off_of(sz)
	var meshes: Array = []
	for cz in range(0, sz.z, VIS_CHUNK):
		for cx in range(0, sz.x, VIS_CHUNK):
			meshes.append(vis_mesh(vol, Vector2i(cx, cz), off, null, rounds))
	return meshes


## The drawn piece of the level whose first column is `at` (VIS_CHUNK a side), null when it is empty. What sways (roots, moss,
## webs) is one surface with the stone: indoors both wear the same material (_dress_mesh), and each piece was drawn in two calls.
## With `glows` given, what glows goes there instead of into the piece (glow_piece).
static func vis_mesh(vol: VoxelVolume, at: Vector2i, off: Vector3, glows: MeshKit.Batch = null, rounds: Array[PackedVector4Array] = []) -> ArrayMesh:
	var sz := vol.get_size()
	var bt := MeshKit.Batch.new()
	var recs: Array = vol.mesh_surfaces(at, Vector2i(mini(sz.x, at.x + VIS_CHUNK), mini(sz.z, at.y + VIS_CHUNK)), S, off, true)
	var near: Array[PackedVector4Array] = []               # most pieces hold no stretch of a round wall
	var at0 := (Vector2(at) + Vector2(off.x, off.z)) * S
	for r: PackedVector4Array in rounds:
		if Rect2(at0, Vector2.ONE * VIS_CHUNK * S).intersects(Rect2(r[0].x - r[0].z, r[0].y - r[0].w, 2.0 * r[0].z, 2.0 * r[0].w).grow(2.0 * S)):
			near.append(r)
	for rec: Array in recs:
		if not near.is_empty():
			_even_ring(rec[0] as Array, vol, off, near)
		bt.add_arrays(rec[0] as Array, Transform3D.IDENTITY, bool(rec[1]))
	if is_instance_valid(glows):
		bt.move_glow_to(glows)
	return _named_mesh(bt)


## Every glowing crumb of a level as one piece (a few hundred triangles in all), null when there is none.
static func glow_piece(glows: MeshKit.Batch) -> ArrayMesh:
	return _named_mesh(glows)


static func _named_mesh(bt: MeshKit.Batch) -> ArrayMesh:
	if bt.is_empty():
		return null
	var m := bt.commit(null, null)
	m.surface_set_name(m.get_surface_count() - 1, "solid" if bt.gv.is_empty() else "glow")
	if m.get_surface_count() > 1:
		m.surface_set_name(0, "solid")
	return m


## The bestiary's roster lines for a site level's occupant rows (SiteDungeonOccupants.plan), without the packs in
## `slain`: one line per species (DungeonOccupants' shape: {species, count, where, matter}), the boss's own species in
## the hero room, the rest in side rooms. `pack_bodies` {species: [[pack_key, bodies], ...]} says which pack a kill
## of that species counts toward, in plan order.
static func field_roster(rows: Array, slain: Array) -> Dictionary:
	var order: Array[String] = []
	var count := {}
	var boss := {}
	var packs := {}
	for r_v: Variant in rows:
		if not (r_v is Dictionary):
			continue
		var r: Dictionary = r_v
		var key := String(r.get("pack_key", ""))
		if SiteTrophy.left_out(r, slain):
			continue
		var sp := String(r.get("species", ""))
		if sp == "":
			continue
		if not count.has(sp):
			order.append(sp)
			count[sp] = 0
			packs[sp] = []
		count[sp] = int(count[sp]) + 1
		if String(r.get("role", "")) == "boss":
			boss[sp] = true
		if SiteTrophy.is_alone(r, slain):       # cloud DB: a dead boss fielded for what lies there: no kill to count
			continue
		var pl: Array = packs[sp]
		if pl.is_empty() or String((pl[pl.size() - 1] as Array)[0]) != key:
			pl.append([key, 0])
		(pl[pl.size() - 1] as Array)[1] = int((pl[pl.size() - 1] as Array)[1]) + 1
	var roster: Array = []
	for sp: String in order:
		roster.append({species = sp, count = [int(count[sp]), int(count[sp])], where = "hero_room" if boss.has(sp) else "side_room", matter = ""})
	return {roster = roster, pack_bodies = packs}


## The bestiary's layout (DungeonOccupants.plan's shape) from the site's own occupant rows, so every pack stands in the
## room it was planned for: guards on the way, a lair in its side room, the boss and its following at the end. (The
## barrow's placer keeps one lair a species, which put a whole site's guards in one room.)
static func layout_of(rows: Array, slain: Array, md: MonsterData) -> Dictionary:
	var out: Array = []
	var lairs := {}
	for r_v: Variant in rows:
		var r: Dictionary = r_v
		if SiteTrophy.left_out(r, slain) or String(r.get("species", "")) == "":
			continue
		var sid := String(r.species)
		var display := sid.capitalize()
		var hoard := ""
		var res: Dictionary = md.resolve_species(sid) if is_instance_valid(md) and md.loaded else {}
		if bool(res.get("ok", false)):
			display = String(res.get("display_name", display))
			hoard = DungeonOccupants._hoard_of(res)
		out.append({id = "site_%s" % String(r.id), uid = out.size() + 1, species = sid, display_name = display, room_id = String(r.room_id),
			matter = "", hoard = hoard, cell = r.cell, yaw = float(r.yaw)})
		lairs[sid] = String(r.room_id)
	return {ok = not out.is_empty(), occupants = out, lair_rooms = lairs, errors = [], layout_hash = DungeonOccupants.layout_hash(out)}


## The level's pools as DungeonGrammar.build_water_field reads them: a site pool is water edge to edge (the
## reliquary's dry dais and bridge strip are the barrow's own, so they are turned off here).
static func water_of(built: Dictionary) -> Dictionary:
	var pools: Array = []
	for p_v: Variant in built.get("water_pools", []):
		var p: Dictionary = (p_v as Dictionary).duplicate()
		p.dais_half = -1
		p.bridge_half = -1
		pools.append(p)
	return {wet = (built.get("anchors", {}) as Dictionary).get("water", []), volume = built.volume, origin = built.get("origin", Vector3i.ZERO), water_pools = pools}


static func local_off_of(sz: Vector3i) -> Vector3:
	return Vector3(-float(sz.x) * 0.5, 0.0, -float(sz.z) * 0.5)


## Clears blocker `id`'s voxel box (hi exclusive) in `built.volume`. False when the level has no such blocker.
static func clear_blocker(built: Dictionary, id: String) -> bool:
	for b: Dictionary in built.get("blockers", []):
		if String(b.id) == id:
			var lo: Vector3i = (b.lo as Vector3i) - (built.get("origin", Vector3i.ZERO) as Vector3i)
			var hi: Vector3i = (b.hi as Vector3i) - (built.get("origin", Vector3i.ZERO) as Vector3i) - Vector3i.ONE
			(built["volume"] as VoxelVolume).fill_box(lo, hi, 0)
			return true
	return false


# ------------------------------------------------------------------ mount

## Starts building slot `slot` at `level` (-1: the level the slot stands at, else 0) on a worker, if it is not built
## or building at that level. Called when the player nears a mouth or a stair, so going through seldom waits. False: no
## site there.
func prefetch(slot: int, level := -1) -> bool:
	var site := site_for_slot(slot)
	if site.is_empty():
		return false
	if level < 0 and SiteAfterLive.stale(self, slot, site):   # cloud DB life after: the place changed since it was built
		_drain(slot)
		unmount(slot)
	var lv := _level_of(slot, level, site)
	if slots.has(slot) and int(slots[slot].level) == lv:
		return true
	var save := save_of(world.get(&"session"))
	var slain: Array = save.fallen_of(String(site.site_id)) if save != null else []
	slain = SiteTrophy.with_alone(slain, save, String(site.site_id), site.plan)
	var jobs: Dictionary = _pending.get_or_add(slot, {})
	if jobs.has(lv):
		if _still_good(jobs[lv], site.plan, slain):
			return true
		_drop_job(slot, lv)                    # packs fell since: they must not stand up again; or the place has another plan now
		jobs = _pending.get_or_add(slot, {})   # (dropping the last job lets go of the slot's list: a new one, or the job is lost)
	var plan: Dictionary = site.plan
	var opened := open_ids(save, String(site.site_id))
	var want_vis := bool(world.get(&"build_visuals_enabled"))
	var delve := DelveLive.profile_for_world(world)   # cloud DB: the journey's delve setting, read on the main thread
	var tick := _tick()
	var out: Array = [{}]
	var task := WorkerThreadPool.add_task(func() -> void:
		out[0] = ValleySiteDungeons.prepare(plan, lv, opened, want_vis, slain, delve, tick),
		true, "site dungeon level")      # l10n: ok (a stopwatch's or a task's name, never shown)
	jobs[lv] = {level = lv, plan = plan, task = task, out = out, slain = slain, steps = null, ctx = {}, ready = false}
	return true


## Is level job `job` still what it would be, built now? A pack that fell on another level changes nothing in it, nor does the
## copy of the plan that life after makes at the first kill, as long as the same bodies are in it. (Every kill near a stair threw
## the level behind it away, and the frame waited until its worker had built it to the end: seconds, on a busy machine forty.)
func _still_good(job: Dictionary, plan: Dictionary, slain: Array) -> bool:
	var was: Dictionary = job.plan
	if planted_throw:
		return is_same(was, plan) and (job.slain as Array) == slain
	if not is_same(was, plan) and not (is_same(was.get("levels"), plan.get("levels")) and is_same(was.get("rooms"), plan.get("rooms")) and is_same(was.get("occupants"), plan.get("occupants"))):
		return false
	return _of_level(int(job.level), job.slain) == _of_level(int(job.level), slain)


## Those of the fallen packs `slain` that stood on level `lv` (SiteDungeonSave.pack_key begins with it).
static func _of_level(lv: int, slain: Array) -> Array:
	var out: Array = []
	for k: Variant in slain:
		if String(k).trim_prefix(SiteTrophy.ALONE).begins_with("%d/" % lv):
			out.append(k)
	out.sort()
	return out


func _level_of(slot: int, level: int, site: Dictionary) -> int:
	var lv := level if level >= 0 else int((slots.get(slot, {}) as Dictionary).get("level", 0))
	return clampi(lv, 0, (site.plan.levels as Array).size() - 1)


## True when going into slot `slot` at `level` costs one short step: it stands there, or it is assembled and waits.
func is_ready(slot: int, level := -1) -> bool:
	var site := site_for_slot(slot)
	if site.is_empty():
		return true                            # nothing to wait for
	var lv := _level_of(slot, level, site)
	if slots.has(slot) and int(slots[slot].level) == lv:
		return true
	var jobs: Dictionary = _pending.get(slot, {})
	return jobs.has(lv) and bool(jobs[lv].ready)


## Main thread, once a frame: assembles what the workers have finished (nodes, collision shapes, occupants), off the
## tree, a step at a time until `budget_us` is spent. The level enters the tree in mount().
func advance(budget_us: int) -> void:
	var t0 := Time.get_ticks_usec()
	for i in range(_let_be.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_let_be[i]):
			WorkerThreadPool.wait_for_task_completion(_let_be[i])
			_let_be.remove_at(i)
	for slot: Variant in _pending.keys():
		for lv: Variant in (_pending[slot] as Dictionary).keys():
			var job: Dictionary = _pending[slot][lv]
			if bool(job.ready) or (job.steps == null and not WorkerThreadPool.is_task_completed(int(job.task))):
				continue
			while _step(int(slot), job):
				if Time.get_ticks_usec() - t0 >= budget_us:
					return


## One assembly step of `job`; false when it is all done (the job is then ready).
func _step(slot: int, job: Dictionary) -> bool:
	if bool(job.ready):
		return false
	if job.steps == null:
		if int(job.task) >= 0:
			LoadTrace.wait_task(int(job.task))      # a Continue into a dungeon waits here behind its card, which keeps moving
			job.task = -1
		job.steps = _assembly(slot, (job.out as Array)[0] as Dictionary, job.ctx as Dictionary)
	var steps: Array = job.steps
	if steps.is_empty():
		job.ready = true
		return false
	var st: Array = steps.pop_front()
	var t := Time.get_ticks_usec()
	(st[1] as Callable).call()
	_note(String(st[0]), t)
	return true


func _note(what: String, since_us: int) -> void:
	var ms := (Time.get_ticks_usec() - since_us) / 1000.0
	var r: Array = step_ms.get_or_add(what, [0, 0.0, 0.0])
	r[0] += 1
	r[1] += ms
	r[2] = maxf(r[2], ms)


## Starts the levels a stair away from where `w` is in slot `slot`, once it is within `reach_m` of the stair, and lets go
## of assembled levels no stair of this one leads to.
func prefetch_links(slot: int, w: Vector3, reach_m := STAIR_AHEAD_M) -> void:
	if not slots.has(slot):
		return
	var lps: Dictionary = (slots[slot].built as Dictionary).get("link_points", {})
	var near := {}
	for id: Variant in lps.keys():
		var t := link_target(slot, String(id))
		if t.is_empty() or t.has("up"):
			continue
		near[int(t.level)] = true
		if _stand_world(slot, lps[id] as Vector3i).distance_to(w) <= reach_m:
			prefetch(slot, int(t.level))
	for lv: Variant in (_pending.get(slot, {}) as Dictionary).keys():
		if not near.has(int(lv)) and bool(_pending[slot][lv].ready):
			_drop_job(slot, int(lv))


## Lets go of assembled levels that wait at a mouth he has left behind (every slot but `slot` that nobody stands in).
func keep_only(slot: int) -> void:
	for s: Variant in _pending.keys():
		if int(s) == slot or slots.has(s):
			continue
		for lv: Variant in (_pending[s] as Dictionary).keys():
			if bool(_pending[s][lv].ready):
				_drop_job(int(s), int(lv))


## Puts away every level that stands and whose mouth is not in `near` ({slot: true}): nobody is below when this is asked. A
## dungeon once entered stood until the session's end, a third of a gigabyte each; with twelve in a country that is felt.
func let_go(near: Dictionary) -> void:
	for s: Variant in slots.keys():
		if int(s) > 0 and not near.has(int(s)):
			left(int(s), true)


func _drop_job(slot: int, lv: int) -> void:
	var jobs: Dictionary = _pending.get(slot, {})
	if not jobs.has(lv):
		return
	var job: Dictionary = jobs[lv]
	if int(job.task) >= 0:
		if planted_throw:
			WorkerThreadPool.wait_for_task_completion(int(job.task))
		else:
			_let_be.append(int(job.task))      # (never waited for here: this is a frame of play)
	var n: Variant = (job.ctx as Dictionary).get("node", null)
	if n is Node and is_instance_valid(n):
		(n as Node).free()
	jobs.erase(lv)
	if jobs.is_empty():
		_pending.erase(slot)


## Every blocker id SiteDungeonSave holds open for `site_id` (lock:, secret:, oneway:), whatever level it is on:
## SiteDungeonPlay.open_blockers' rule without a built level (prepare clears the ones the level has).
static func open_ids(save: SiteDungeonSave, site_id: String) -> Array:
	if save == null:
		return []
	var st := save.site_state(site_id)
	var out: Array = []
	for pair: Array in [["lock", "locks_opened"], ["secret", "secrets_opened"], ["oneway", "oneways_opened"]]:
		for id: Variant in st.get(pair[1], []):
			out.append("%s:%s" % [pair[0], String(id)])
	out.sort()
	return out


func _drain(slot: int) -> void:
	for lv: Variant in (_pending.get(slot, {}) as Dictionary).keys():
		_drop_job(slot, int(lv))


## The site level standing in slot `slot` (built at `level`, -1 = as it stands or 0), mounted under `root` at
## `rel` (the slot's origin less the root's). Null when the slot has no site. Finishes here whatever is still to do: a
## caller who can wait asks is_ready() first (SiteDescent).
func mount(slot: int, root: Node3D, rel: Vector3, level := -1) -> Node3D:
	if root == null or not prefetch(slot, level):
		return null
	var lv := _level_of(slot, level, site_for_slot(slot))
	var jobs: Dictionary = _pending.get(slot, {})
	if jobs.has(lv) and not (slots.has(slot) and int(slots[slot].level) == lv):
		var job: Dictionary = jobs[lv]
		while _step(slot, job):
			pass
		jobs.erase(lv)
		if jobs.is_empty():
			_pending.erase(slot)
		var t := Time.get_ticks_usec()
		_commit(slot, root, rel, (job.out as Array)[0] as Dictionary, job.ctx as Dictionary)
		_note("commit", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
		sync_blockers(slot)                 # what was opened since the worker began it
	var st: Dictionary = slots.get(slot, {})
	var n: Variant = st.get("node", null)
	return n as Node3D if n is Node3D and is_instance_valid(n) else null


## The steps that turn a prepared level into a node ready for the tree: [[name, Callable]]. `ctx` keeps what they make.
func _assembly(slot: int, prep: Dictionary, ctx: Dictionary) -> Array:
	var site := site_for_slot(slot)
	var n := Node3D.new()
	n.name = "%s%d" % [NODE_PREFIX, slot]
	n.set_meta(&"site_id", String(site.site_id))
	n.set_meta(&"site_level", int(prep.level))
	ctx.node = n
	ctx.bestiary = null
	var body := StaticBody3D.new()
	body.name = "DungeonCollision"
	body.collision_layer = 1
	body.collision_mask = 0
	n.add_child(body)
	var steps: Array = []
	var faces: Array = prep.faces
	for i in faces.size():
		if not (faces[i] as PackedVector3Array).is_empty():
			steps.append(["shape", _as_shape.bind(body, i, faces[i])])
	var meshes: Array = prep.get("meshes", [])
	var rounds := rounds_of(prep.built, prep.local_off)
	var wide := ((prep.built as Dictionary).volume as VoxelVolume).get_size().x
	if not meshes.is_empty():
		var vis := Node3D.new()
		vis.name = "DungeonVisuals"
		n.add_child(vis)
		for i2 in meshes.size():
			if meshes[i2] != null:
				steps.append(["mesh", func() -> void: vis.add_child(mark_rounds(_vis_node(i2, meshes[i2], world.get(&"dungeon_view")), i2, wide, rounds, prep.local_off))])
		var fines: Array = prep.get("fines", [])
		for i3 in fines.size():
			if fines[i3] != null:
				steps.append(["mesh", _as_fine.bind(vis, i3, fines[i3])])
		if not (prep.get("movers", []) as Array).is_empty():
			steps.append(["movers", _as_movers.bind(vis, prep.movers)])
		steps.append(["dressing", _as_dressing.bind(vis, prep)])
		if prep.get("water_mesh", null) != null:
			steps.append(["water", _as_water.bind(n, prep)])
	# The level's occupants: a DungeonBestiary of their own (the barrow's kind: AI, blows, loot, rising bones), standing
	# in the slot (its parent is at the slot's origin, so its world_base is that origin).
	if not (prep.get("roster", []) as Array).is_empty():
		steps.append(["occupants", _as_occupants.bind(slot, n, prep, ctx)])
	return steps


static func _as_shape(body: StaticBody3D, i: int, f: PackedVector3Array) -> void:
	var cs := CollisionShape3D.new()
	cs.name = "Chunk_%d" % i
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(f)
	sh.backface_collision = true
	cs.shape = sh
	body.add_child(cs)


## What lives in the level's air (motes, flames, drips) and its lights.
static func _as_dressing(vis: Node3D, prep: Dictionary) -> void:
	var off: Vector3 = prep.local_off
	var fx := ValleySiteDungeonFx.new()
	vis.add_child(fx)
	fx.setup(prep.built, off, SiteDungeonPlanner.mood(String((prep.built as Dictionary).get("kind", ""))))
	for l: Dictionary in prep.lights:
		var ol := OmniLight3D.new()
		ol.position = ((l.pos as Vector3) + off) * S
		ol.light_color = l.color
		ol.light_energy = float(l.energy)
		ol.omni_range = float(l.range)
		ol.omni_attenuation = 1.6 if not (String(l.kind) in ["fill", "way"]) else 0.9
		ol.light_specular = 0.0 if String(l.kind) in ["fill", "way"] else 0.4
		fx.add_light(ol, String(l.kind))


func _as_water(n: Node3D, prep: Dictionary) -> void:
	var wm: ArrayMesh = prep.water_mesh
	if wm.get_surface_count() == 0:
		return
	var wmat: Variant = world.get(&"_dungeon_water_mat")
	var wc := String(SiteDungeonPlanner.mood(String((prep.built as Dictionary).get("kind", ""))).get("water", ""))
	if wmat is ShaderMaterial and wc != "":
		wmat = (wmat as ShaderMaterial).duplicate()
		var c := Color.html(wc)
		(wmat as ShaderMaterial).set_shader_parameter(&"scatter_color", c)
		(wmat as ShaderMaterial).set_shader_parameter(&"scatter", 0.8)
		(wmat as ShaderMaterial).set_shader_parameter(&"absorption", Vector3(4.5 - 3.5 * c.r, 4.5 - 3.5 * c.g, 4.5 - 3.5 * c.b))
		(wmat as ShaderMaterial).set_shader_parameter(&"ripple_strength", 0.55)
		(wmat as ShaderMaterial).set_shader_parameter(&"clarity", 0.8)
	var wmi := MeshInstance3D.new()
	wmi.name = "SiteWaterMesh"
	wmi.mesh = wm
	if wmat is Material:
		for si in wm.get_surface_count():
			wmi.set_surface_override_material(si, wmat)
	n.add_child(wmi)


func _as_occupants(slot: int, n: Node3D, prep: Dictionary, ctx: Dictionary) -> void:
	var best := DungeonBestiary.new()
	n.add_child(best)
	best.pre_planned = prep.get("best_pre", {})
	var t := Time.get_ticks_usec()
	best.guests = (load("res://world/dungeons/db/lord_blight.gd") as GDScript).call(&"spares", site_for_slot(slot).get("plan", {}), prep.built)      # (what the blight's source sets on the floor)
	best.delve = prep.get("delve", {})   # cloud DB: the setting's wits, damage and tells (DelveWits)
	best.setup(prep.built, prep.reach, int(prep.best_seed), ValleyWorld.dungeon_origin(slot), prep.local_off, not (prep.get("meshes", []) as Array).is_empty(), prep.roster)
	for what: String in best.took:
		_note("occupants: " + what, Time.get_ticks_usec() - int(best.took[what]))      # l10n: ok (a stopwatch's or a task's name, never shown)
	_note("occupants: setup, all", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
	t = Time.get_ticks_usec()
	var here_plan: Dictionary = site_for_slot(slot).get("plan", {})
	_note("occupants: the plan", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
	t = Time.get_ticks_usec()
	DelveNumbers.dweller_band(best.occupants, int(here_plan.get("tier", 1)), "site_%s#0" % SiteDungeonSave.pack_key(DbBossBook.boss_pack(here_plan)))
	DelveNumbers.sense_floor(best.occupants)    # cloud DB: a body without sight feels who stands by it
	DelveNumbers.weapon_floor(best.occupants)   # cloud DB: a haunting feels steel a little (site_rules weapon_floor)
	_note("occupants: numbers", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
	t = Time.get_ticks_usec()
	SceneParts.seat(best, here_plan, prep.built)   # cloud DB: what they see and hear, and their part in a scene (SENSES.md)
	_note("occupants: seats", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
	best.set_meta(&"scene_fell", _on_site_hit.bind(slot))
	best.light_here = _light()
	if _tick() >= 0 and DungeonWatch.kept(here_plan):
		DungeonWatch.on_the_hour(best, prep.built as Dictionary, int(here_plan.get("seed", 1)) * 31 + int(prep.level), _tick(), DungeonWatch.keepers(prep.occupants as Array))
	best.combat_hit.connect(_on_site_hit.bind(slot))
	ctx.bestiary = best


## The assembled level takes the slot: the level that stood there goes, this one enters the tree.
func _commit(slot: int, root: Node3D, rel: Vector3, prep: Dictionary, ctx: Dictionary) -> void:
	var site := site_for_slot(slot)
	var t := Time.get_ticks_usec()
	unmount(slot)
	_note("commit: the old one away", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
	t = Time.get_ticks_usec()
	var n: Node3D = ctx.node
	n.position = rel
	root.add_child(n)
	_note("commit: into the tree", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
	t = Time.get_ticks_usec()
	var off: Vector3 = prep.local_off
	var view: Variant = world.get(&"dungeon_view")
	var built: Dictionary = prep.built
	var view_rooms: Array[AABB] = []
	if view is InteriorView:
		for rm: Dictionary in (built.rooms as Dictionary).values():
			var rb := root.transform * AABB((Vector3(rm.lo as Vector3i) + off) * S + rel, Vector3((rm.hi as Vector3i) - (rm.lo as Vector3i)) * S)
			(view as InteriorView).rooms.append(rb)
			view_rooms.append(rb)
	slots[slot] = {site_id = String(site.site_id), plan = site.plan, near = site.near, level = int(prep.level), built = built,
		reach_n = int(prep.reach_n), walk_ok = bool(prep.walk_ok), occupants = prep.occupants, lights = prep.lights,
		local_off = off, node = n, cleared = prep.cleared, rel = rel, root = root, bestiary = ctx.bestiary, water_field = prep.get("water_field", null),
		pack_bodies = (prep.get("pack_bodies", {}) as Dictionary).duplicate(true),
		posts_at = ((prep.get("posts", {}) as Dictionary).get("points", {}) as Dictionary).values().map(func(p: Dictionary) -> Vector3i: return p.cell),
		view_rooms = view_rooms}
	var works := SitePuzzleStage.make(self, slot, built, site.plan)
	if works != null:
		n.add_child(works)
		slots[slot]["works"] = works
	if view is InteriorView:
		(view as InteriorView).blocks[slot] = _whole_things(built, off, root.transform * Transform3D(Basis.IDENTITY, rel), works)
	var late := SiteLateWays.make(self, slot, site.plan, String(site.get("site_id", "")), built, off)
	slots[slot]["lines"] = _put_ladders(n, built, off, late)
	if late != null:
		n.add_child(late)
	if _light() != null:
		_light().set_group("d%d" % slot, rule_lights(prep.lights, off, ValleyWorld.dungeon_origin(slot)))
	_note("commit: riddles, ladders", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
	t = Time.get_ticks_usec()
	# cloud DB: the level's boss fight, its book, survivor, anchors and other ways out (DbBossLive; none without a boss)
	var boss := DbBossLive.make(self, slot, prep, site, ctx.bestiary, world.get(&"session"))
	if boss != null:
		n.add_child(boss)
		slots[slot]["boss"] = boss
	_note("commit: the lord", t)      # l10n: ok (a stopwatch's or a task's name, never shown)
	t = Time.get_ticks_usec()
	var scenes := SiteScenes.make(prep, ctx.bestiary)       # who stood where, doing what, before he came
	if scenes != null:
		n.add_child(scenes)
	SiteOwnThings.stand(self, slot)
	var keeper := HoweKeeper.make(self, slot, prep, site)    # who lights the lamps there, in the one place that has him
	if keeper != null:
		slots[slot]["keeper"] = keeper
		n.add_child(keeper)
	var posts := SitePostsLive.make(self, slot, prep, site, ctx.bestiary)   # cloud DB: prices, posts, fires, what a den asks
	if posts != null:
		slots[slot]["posts"] = posts
		n.add_child(posts)
	var moments := MomentsLive.make(self, slot, prep, site, ctx.bestiary)
	if moments != null:
		slots[slot]["moments"] = moments
		n.add_child(moments)
	_note("commit: scenes, things, posts", t)      # l10n: ok (a stopwatch's or a task's name, never shown)


## What the lens lets go whole when it stands before him: the pillars and the things of the puzzles, with what hangs on them.
static func _whole_things(built: Dictionary, off: Vector3, to_world: Transform3D, works: SitePuzzleStage) -> Array:
	var out: Array = []
	for c: Array in built.get("columns", []):
		var lo := Vector3(c[0] as Vector3i)
		out.append({box = to_world * AABB((lo + off) * S, (Vector3(c[1] as Vector3i) - lo) * S), host = null, gone = 0.0})
	for w: Dictionary in built.get("works", []):
		for p: Dictionary in w.pieces:
			var along := (p.out as Vector2i).x == 0
			# its voxels stand about the middle of the voxel `at` is in, one more to this or that side by the way it faces: a box
			# about the corner left the outer layer of a board that stands sideways in the air, half cut. (And half a voxel round
			# it all: a face that lies in the box's own side is not in it)
			var half := Vector3((float(p.w) if along else float(p.d)) * 0.5 + 2.0, 0.0, (float(p.d) if along else float(p.w)) * 0.5 + 2.0)
			var mid := (p.at as Vector3).floor() + Vector3(0.5, 0.0, 0.5)
			var host: Node3D = works.get_node_or_null("%s_%s" % [String(w.id), String(p.id)]) if works != null else null
			out.append({box = to_world * AABB((mid + off - half) * S, Vector3(half.x * 2.0, float(p.high) + 14.0, half.z * 2.0) * S), host = host, gone = 0.0})
	return out


## The level's ladders, for bodies to climb: [[ClimbLine, link id, the end that leads on (m up it)]].
static func _put_ladders(n: Node3D, built: Dictionary, off: Vector3, late: SiteLateWays = null) -> Array:
	var out: Array = []
	for l: Dictionary in built.get("ladders", []):
		if float((l.foot as Vector3).y) < 0.0:
			_put_well(n, built, off, l)
		if late == null or not late.holds(l):       # (behind a grate it is put when that falls open)
			out.append(_put_ladder(n, l, off))
	return out


static func _put_ladder(n: Node3D, l: Dictionary, off: Vector3) -> Array:
	var c := ClimbLine.put(n, ((l.foot as Vector3) + off) * S, ((l.top as Vector3) + off) * S, -(l.face as Vector3), &"ladder", float(l.w) * S, float(l.rung))
	c.stuff = StringName(String(l.get("stuff", "iron")))      # (SiteDungeonBuilder._rungs lays them of iron)
	c.top_out = bool(l.down)                        # a shaft down is entered over its edge; one that leads up ends in the dark
	return [c, String(l.link), 0.0 if bool(l.down) else c.high - LineClimb.TOP_GAP]


## The part of a shaft that lies under the level's own volume: its four walls, its foot and its rungs, a small body of its own.
static func _put_well(n: Node3D, built: Dictionary, off: Vector3, l: Dictionary) -> void:
	var pal := built.pal as VoxelPalette
	var sh: Rect2i = l.shaft
	var deep := -int((l.foot as Vector3).y)
	var vol := VoxelVolume.new()
	vol.create(Vector3i(sh.size.x + 4, deep + 2, sh.size.y + 4))
	pal.apply_to(vol)
	var stone: Array = pal.groups[&"drock"]
	var foot: Array = pal.groups[&"dmortar"]
	var iron := int((pal.groups[&"iron"] as Array)[0])
	var at := l.foot as Vector3
	var face := l.face as Vector3
	for x in sh.size.x + 4:
		for z in sh.size.y + 4:
			var inside := x >= 2 and z >= 2 and x < sh.size.x + 2 and z < sh.size.y + 2
			for y in (2 if inside else deep + 2):
				var ids: Array = foot if inside else stone
				vol.set_voxel(x, y, z, int(ids[int(VoxelVolume.hash3(floori((x + sh.position.x) / 5.0), floori(y / 4.0), floori((z + sh.position.y) / 5.0)) * 0.999 * ids.size())]))
	for y2 in range(4, deep, 4):
		for q in range(-2, 3):
			var r := Vector3(at.x, 0.0, at.z) + face * 0.5 + face.cross(Vector3.UP) * q
			vol.set_voxel(floori(r.x) - sh.position.x + 2, y2 + 2, floori(r.z) - sh.position.y + 2, iron)
	var sz := vol.get_size()
	var where := (Vector3(sh.position.x - 2, -deep - 2, sh.position.y - 2) + off) * S
	var body := StaticBody3D.new()
	body.name = "Well"
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = where
	_as_shape(body, 0, vol.build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO))
	var mi := MeshInstance3D.new()
	mi.mesh = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO)
	body.add_child(mi)
	n.add_child(body)


## The link whose far end somebody at `w` has reached by climbing, or "".
func climbed_to(slot: int, w: Vector3) -> String:
	for l: Array in (slots.get(slot, {}) as Dictionary).get("lines", []):
		var c := l[0] as ClimbLine
		if not is_instance_valid(c) or link_target(slot, String(l[1])).is_empty():
			continue
		var p := c.of(w)
		if absf(p.x - float(l[2])) <= 0.35 and absf(p.y) <= 0.6 and p.z > -0.1 and p.z < 1.0:
			return String(l[1])
	return ""


static func _vis_node(i: int, mesh: ArrayMesh, view: Variant) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Vis_%d" % i
	mi.mesh = mesh
	_dress_mesh(mi, view)
	return mi


func _as_fine(vis: Node3D, i: int, m: ArrayMesh) -> void:
	var mi := _vis_node(i, m, world.get(&"dungeon_view"))
	mi.name = "Fine_%d" % i
	vis.add_child(mi)


func _as_movers(vis: Node3D, list: Array) -> void:
	var n := SiteMovers.new()
	n.setup(list, func(mi: MeshInstance3D) -> void: _dress_mesh(mi, world.get(&"dungeon_view")))
	vis.add_child(n)


## The round rooms of a level: [[middle x, z, half x, half z], [floor, ceiling, 1 with eight sides, 0]] each, in the mesh's metres.
static func rounds_of(built: Dictionary, off: Vector3) -> Array[PackedVector4Array]:
	var out: Array[PackedVector4Array] = []
	for r: Dictionary in (built.get("rooms", {}) as Dictionary).values():
		var shape := String(r.get("shape", ""))
		if not (shape in ["round", "tower", "octagon"]):
			continue
		var lo := (Vector3(r.lo as Vector3i) + off) * S
		var hi := (Vector3(r.hi as Vector3i) + off) * S
		out.append(PackedVector4Array([Vector4((lo.x + hi.x) * 0.5, (lo.z + hi.z) * 0.5, (hi.x - lo.x) * 0.5, (hi.z - lo.z) * 0.5),
			Vector4((float(r.floor_y) + off.y) * S, hi.y, 1.0 if shape == "octagon" else 0.0, 0.0)]))
	return out


## Whether an upright face with its middle at `p` and facing `n` belongs to the ring of round room `r` (as interior_cut.gdshader has it).
static func on_ring(p: Vector3, n: Vector3, r: PackedVector4Array) -> bool:
	if p.y < r[1].x or p.y > r[1].y:
		return false
	var d := Vector2(p.x - r[0].x, p.z - r[0].y)
	var h := Vector2(r[0].z, r[0].w)
	if absf(d.x) > h.x + 2.0 * S or absf(d.y) > h.y + 2.0 * S:
		return false
	var past := 0.0
	var g := Vector2.ZERO
	if r[1].z > 0.5:
		if (absf(n.x) > 0.5 and absf(d.x) > h.x - 0.5 * S) or (absf(n.z) > 0.5 and absf(d.y) > h.y - 0.5 * S):
			return false
		g = Vector2(signf(d.x), signf(d.y)) / h
		past = (absf(d.x) / h.x + absf(d.y) / h.y - 1.42) / g.length()
	else:
		g = d / (h * h)
		var q := (d / h).length()
		past = (q - 1.0) * q / maxf(g.length(), 0.001)
	return absf(past) <= 1.6 * S and Vector2(n.x, n.z).dot(g) <= 0.0


static func _full(vol: VoxelVolume, v: Vector3i) -> bool:
	return vol.get_voxel(v.x, v.y, v.z) != 0


## The mesher's corner shading (AO_LEVEL in gdx/src/voxel_volume.cpp) darkens the inner end of every step of a round wall: ribs, whatever the
## light. On the ring's own faces the next step is taken out of it again; what floor, ceiling and things beside give stays.
const CORNER_SHADE: Array[float] = [0.5, 0.68, 0.84, 1.0]
static func _even_ring(a: Array, vol: VoxelVolume, off: Vector3, rounds: Array[PackedVector4Array]) -> void:
	var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ns: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var cs: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var hit := false
	for t in range(0, ix.size() - 2, 3):                  # by triangle: half a face spans it all, its other half may lie anywhere in the list
		var c0 := cs[ix[t]].g
		if c0 == cs[ix[t + 1]].g and c0 == cs[ix[t + 2]].g:
			continue
		var n := ns[ix[t]]
		if absf(n.y) > 0.5:
			continue
		var lo := vs[ix[t]]
		var hi := lo
		for k in range(1, 3):
			lo = lo.min(vs[ix[t + k]])
			hi = hi.max(vs[ix[t + k]])
		if (hi - lo).length_squared() > 2.5 * S * S:      # (run together by the mesher: evenly shaded)
			continue
		var mid := (lo + hi) * 0.5
		var here := false
		for r: PackedVector4Array in rounds:
			here = here or on_ring(mid, n, r)
		if not here:
			continue
		var front := Vector3i((mid / S - off + n * 0.5).floor())
		for k2 in 3:
			var v := ix[t + k2]                           # (the corner may be other faces' too: a mended one is a new corner)
			var d := vs[v] - mid
			var along := Vector3i(0, 0, int(signf(d.z))) if absf(n.x) > 0.5 else Vector3i(int(signf(d.x)), 0, 0)
			var up := Vector3i(0, int(signf(d.y)), 0)
			var a1 := int(_full(vol, front + along))
			var a2 := int(_full(vol, front + up) or front.y + up.y < 0)
			var ac := int(_full(vol, front + along + up) or front.y + up.y < 0)
			if a1 == 0 and (ac == 0 or a2 == 1):
				continue
			var gain := CORNER_SHADE[1 if a2 == 1 else 3] / CORNER_SHADE[0 if a1 + a2 == 2 else 3 - a1 - a2 - ac]
			var c := cs[v]
			ix[t + k2] = vs.size()
			vs.append(vs[v])
			ns.append(n)
			cs.append(Color(c.r * gain, c.g * gain, c.b * gain, c.a))
			uv.append(uv[v])
			uv2.append(uv2[v])
			hit = true
	if hit:
		a[Mesh.ARRAY_VERTEX] = vs
		a[Mesh.ARRAY_NORMAL] = ns
		a[Mesh.ARRAY_COLOR] = cs
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_INDEX] = ix


## Tells drawn piece `i` of a level `wide` voxels across which round rooms' walls it holds (interior_cut.gdshader, round_a and round_b).
static func mark_rounds(mi: MeshInstance3D, i: int, wide: int, rounds: Array[PackedVector4Array], off: Vector3) -> MeshInstance3D:
	var row := ceili(float(wide) / VIS_CHUNK)
	var x0 := (float(posmod(i, row) * VIS_CHUNK) + off.x) * S
	var z0 := (float(floori(float(i) / float(row)) * VIS_CHUNK) + off.z) * S
	var w := VIS_CHUNK * S
	var n := 0
	for r: PackedVector4Array in rounds:
		var a := r[0]
		if a.x + a.z < x0 or a.x - a.z > x0 + w or a.y + a.w < z0 or a.y - a.w > z0 + w:
			continue
		if n == 2:
			break
		mi.set_instance_shader_parameter(&"round_a" if n == 0 else &"round_b", a)
		mi.set_instance_shader_parameter(&"round_a_up" if n == 0 else &"round_b_up", r[1])
		n += 1
	return mi


static func _dress_mesh(mi: MeshInstance3D, view: Variant) -> void:
	if view is InteriorView:
		for si in mi.mesh.get_surface_count():
			mi.set_surface_override_material(si, (view as InteriorView).glow_material() if (mi.mesh as ArrayMesh).surface_get_name(si) == "glow" else (view as InteriorView).material())


## The channels, dips and puddles (single wet voxels, not pools) in the water field: each column as deep as its top one.
static func _wet_cells(wf: RefCounted, wat: Dictionary) -> void:
	var sz := (wat.volume as VoxelVolume).get_size()
	var o: Vector3i = wat.origin
	var lv: PackedFloat32Array = wf.get("levels")
	for v: Vector3i in wat.wet:
		var x := v.x - o.x
		var z := v.z - o.z
		if x >= 0 and z >= 0 and x < sz.x and z < sz.z:
			lv[z * sz.x + x] = maxf(lv[z * sz.x + x], float(v.y - o.y) + 0.8)
	wf.set("levels", lv)


## A body of slot `slot`'s occupants fell: it counts toward the first pack of its species still standing; when that
## pack is all down, SiteDungeonSave hears it (site_dungeon_progress "slay", over the CommandBus, for the slot that
## struck), so the pack is not fielded again and the site's progress (and its clearing) moves on.
func _on_site_hit(hit: Dictionary, slot: int) -> void:
	if not bool(hit.get("defeated", false)) or not slots.has(slot):
		return
	var st: Dictionary = slots[slot]
	var pl: Array = (st.pack_bodies as Dictionary).get(String(hit.get("target_kind", "")), [])
	# cloud DB: a body's own pack first (its id is "site_<pack key>#n"), so a boss of the same species as the guards
	# (a bandit captain among bandits) counts toward the boss pack, not the first guard pack standing
	var tid := String(hit.get("target_id", ""))
	var own: Array = pl.filter(func(q: Array) -> bool: return int(q[1]) > 0 and tid.begins_with("site_%s#" % String(q[0])))
	for p_v: Variant in own + pl:
		var p: Array = p_v
		if int(p[1]) <= 0:
			continue
		p[1] = int(p[1]) - 1
		if tid == "site_%s#0" % String(p[0]) and _is_boss_pack(st.plan, String(p[0])):
			p[1] = 0           # cloud DB: the boss itself fell: its pack is slain though its held escort still stands
		if int(p[1]) == 0 and _is_boss_pack(st.plan, String(p[0])) and tid.begins_with("site_%s#" % String(p[0])) and not tid.ends_with("#0"):
			return             # cloud DB: the last of his household fell and he still stands: the pack is not slain
		if int(p[1]) == 0:
			var session: Object = world.get(&"session")
			if session != null and session.has_method(&"submit_sim_command"):
				var sent: Variant = session.call(&"submit_sim_command", int(hit.get("slot", 0)), &"site_dungeon_progress",
					{site_id = String(st.site_id), action = "slay", arg = String(p[0])})
				if sent is Dictionary:
					SiteLoot.on_hoard(world.get_parent(), int(hit.get("slot", 0)), sent as Dictionary)   # cloud DB: what the boss kept is told
		elif not _is_boss_pack(st.plan, String(p[0])) and tid.begins_with("site_%s#" % String(p[0])):      # (a lord and his own are one fight)
			var s2: Object = world.get(&"session")
			if s2 != null and s2.has_method(&"submit_sim_command"):
				s2.call(&"submit_sim_command", int(hit.get("slot", 0)), &"site_dungeon_progress", {site_id = String(st.site_id), action = "slay_body", arg = tid.trim_prefix("site_")})
		return


static func _is_boss_pack(plan: Dictionary, key: String) -> bool:
	for pk: Variant in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		if pk is Dictionary and String((pk as Dictionary).get("role", "")) == "boss" and SiteDungeonSave.pack_key(pk) == key:
			return true
	return false


## Every occupant bestiary standing in a site level (for the loot wiring and the combat frame).
func bestiaries() -> Array:
	var out: Array = []
	for s: Variant in slots.keys():
		var b: Variant = (slots[s] as Dictionary).get("bestiary", null)
		if b is DungeonBestiary and is_instance_valid(b):
			out.append(b)
	return out


func unmount(slot: int) -> void:
	var st: Dictionary = slots.get(slot, {})
	var n: Variant = st.get("node", null)
	if n is Node3D and is_instance_valid(n):
		if (n as Node3D).get_parent() != null:
			(n as Node3D).get_parent().remove_child(n)
		(n as Node3D).free()
	var view: Variant = world.get(&"dungeon_view") if is_instance_valid(world) else null
	if view is InteriorView:
		(view as InteriorView).blocks.erase(slot)
		for rb: AABB in st.get("view_rooms", []):
			(view as InteriorView).rooms.erase(rb)
	slots.erase(slot)
	if _light() != null:
		_light().drop_group("d%d" % slot)


## The level's lights as the rules know them (LightHere): a fire is 1, the soft light that keeps a room from being black
## next to nothing, so that who stands between two fires stands in the dark.
static func rule_lights(lights: Array, off: Vector3, origin: Vector3) -> Array:
	var out: Array = []
	for l: Dictionary in lights:
		var soft := String(l.kind) == "fill" or String(l.kind) == "way"
		out.append({pos = origin + ((l.pos as Vector3) + off) * S, reach_m = float(l.range), strength = 0.12 if soft else clampf(float(l.energy) / 3.0, 0.15, 1.0)})
	return out


## Nobody is left in slot `slot` (its player went out, or was carried out from below): a deeper level is put away, so the
## mouth leads to the first one again. What was done there is in the save. `fell`: he was carried out and hours have gone by:
## the first level is put away too, or whoever struck him down would stand by the door still, where the chase had ended.
func left(slot: int, fell := false) -> void:
	if slots.has(slot) and MomentsLive.here(slots[slot]) != null:
		MomentsLive.here(slots[slot]).goes_out(fell)
	if slots.has(slot) and (fell or int(slots[slot].level) > 0):
		_drain(slot)
		unmount(slot)


## Waits for every worker and frees every mounted level (the world is being rebuilt or freed).
func clear() -> void:
	for s: Variant in _pending.keys():
		_drain(int(s))
	for t: int in _let_be:
		WorkerThreadPool.wait_for_task_completion(t)
	_let_be.clear()
	for s: Variant in slots.keys():
		unmount(int(s))


## How bright it is where, for the rules; null in a world that does not keep it (the proof bots').
func _light() -> LightHere:
	return world.get(&"light_here") as LightHere if is_instance_valid(world) else null


## The world's minute; -1 where there is no world's time (some tests).
func _tick() -> int:
	var se: Variant = world.get(&"session") if is_instance_valid(world) else null
	return int((se as ValleySession).chronicle.call(&"get_tick")) if se is ValleySession and (se as ValleySession).chronicle != null else -1


## At a bell the watch changes in the levels that stand (DungeonWatch).
func change_watch() -> void:
	var tick := _tick()
	if tick < 0:
		return
	for s: Variant in slots:
		var st: Dictionary = slots[s]
		var b: Variant = st.get("bestiary", null)
		if b is DungeonBestiary and is_instance_valid(b) and DungeonWatch.kept(st.plan as Dictionary):
			DungeonWatch.on_the_hour(b as DungeonBestiary, st.built as Dictionary, int((st.plan as Dictionary).get("seed", 1)) * 31 + int(st.level), tick, DungeonWatch.keepers(st.occupants as Array))


func has_site(slot: int) -> bool:
	return slots.has(slot)


func state(slot: int) -> Dictionary:
	return slots.get(slot, {})


# ------------------------------------------------------------------ places

## World position of volume cell `v` of slot `slot` (its voxel's floor centre when `v` is a stand cell + 0.5).
func cell_world(slot: int, v: Vector3) -> Vector3:
	var st: Dictionary = slots.get(slot, {})
	return ValleyWorld.dungeon_origin(slot) + (v + (st.get("local_off", Vector3.ZERO) as Vector3)) * S


func world_cell(slot: int, w: Vector3) -> Vector3:
	var st: Dictionary = slots.get(slot, {})
	return (w - ValleyWorld.dungeon_origin(slot)) / S - (st.get("local_off", Vector3.ZERO) as Vector3)


func _stand_world(slot: int, c: Vector3i) -> Vector3:
	var origin: Vector3i = ((slots[slot] as Dictionary).built as Dictionary).get("origin", Vector3i.ZERO)
	var v := c - origin
	return cell_world(slot, Vector3(float(v.x) + 0.5, float(v.y) + 0.3, float(v.z) + 0.5))


## Where a body is set down on going into slot `slot`: the entry room's centre of the level it stands at.
func entry_world(slot: int) -> Vector3:
	if not slots.has(slot):
		return Vector3.INF
	return _stand_world(slot, (slots[slot].built as Dictionary).entrance_pos as Vector3i)


## True at level 0's entry, where the mouth sets a body down: there the interact key is the way out, before any
## stair or point in reach.
func at_mouth(slot: int, w: Vector3) -> bool:
	return slots.has(slot) and int(slots[slot].level) == 0 and w.distance_to(entry_world(slot)) < MOUTH_REACH_M


## The room of slot `slot` that holds world position `w` ("" when none).
func room_at(slot: int, w: Vector3) -> String:
	if not slots.has(slot):
		return ""
	var built: Dictionary = slots[slot].built
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	var c := world_cell(slot, w) + Vector3(origin)
	var ids: Array = (built.rooms as Dictionary).keys()
	ids.sort()
	for deep: int in [2, 14]:                      # (a floor laid by hand goes down in steps: who stands in the pit is in the room, unless another lies there)
		for id: Variant in ids:
			var rm: Dictionary = built.rooms[id]
			var lo: Vector3i = rm.lo
			var hi: Vector3i = rm.hi
			if c.x >= lo.x and c.x < hi.x and c.z >= lo.z and c.z < hi.z and c.y >= lo.y - deep and c.y < hi.y:
				return String(id)
	return ""


## The banner of room `room_id` of slot `slot` (SiteDungeonModel.room_banner): {title, room_label, era_line, ...};
## era_line only at a level's entry room (WIRING.md item 5: one era line at the first room of each level).
func banner(slot: int, room_id: String, player_slot := 0) -> Dictionary:
	if not slots.has(slot) or room_id == "":
		return {}
	var st: Dictionary = slots[slot]
	var model := SiteDungeonModel.new(world.get(&"session"), player_slot)
	var b := model.room_banner(String(st.site_id), room_id, int(st.level))
	if b.is_empty():
		var plan: Dictionary = st.plan
		b = {site_id = String(st.site_id), title = SiteDungeonStory.title_name(plan, st.near), room_label = SiteDungeonStory.room_label(plan, room_id),
			era_line = "", entrance_line = SiteDungeonStory.entrance_line(plan)}
	if room_id != String((st.built as Dictionary).get("entry", "")):
		b["era_line"] = ""
	# cloud S: what the room was built as and what it is used for now; the dungeon's story at level 0's entry
	var fr: Dictionary = SiteFurnish.level(st.plan, int(st.level)).get(room_id, {})
	if not fr.is_empty():
		var built_as := SiteFurnish.purpose_label(String(fr.purpose))
		var now := SiteFurnish.purpose_label(String(fr.use))
		b["purpose_label"] = built_as if built_as == now else "%s (%s)" % [built_as, now]
	b["story_line"] = String(SiteFurnish.furnish(st.plan).story_line) if int(st.level) == 0 and room_id == String((st.built as Dictionary).get("entry", "")) else ""
	b["after_line"] = SiteAfterLive.banner_line(world.get(&"session"), String(st.site_id)) if int(st.level) == 0 and room_id == String((st.built as Dictionary).get("entry", "")) else ""   # cloud DB life after
	b["level"] = int(st.level)
	b["room_id"] = room_id
	b["kind_label"] = SiteSize.label(st.plan)          # cloud DB: the kind and its size band ("An ice cavern, a delve")
	b["moment_line"] = SiteJudge.moment_line(st, room_id)   # cloud DB judge: the moment to tell about, once a visit
	b["size_band"] = SiteSize.band(st.plan)
	if bool((st.plan as Dictionary).get("quiet", false)):
		b["quiet"] = true
		b["entry_of"] = title(slot) if int(st.level) == 0 and room_id == String((st.built as Dictionary).get("entry", "")) else ""
	return b


## The light and air of the level standing in slot `slot` ({} when none; themes/.../moods.json).
func mood(slot: int) -> Dictionary:
	return SiteDungeonPlanner.mood(String((slots[slot].built as Dictionary).get("kind", ""))) if slots.has(slot) else {}


## The name of the site in slot `slot`, as its banner has it ("" when none).
func title(slot: int) -> String:
	return SiteDungeonStory.title_name(slots[slot].plan, slots[slot].near) if slots.has(slot) else ""


## Which way he who plays here looks, when he stands at `w` (ZERO: nobody does): along the lens, for walking by a row of
## levers his body looks down the row and he at the wall. Where the lens looks back at him it is his own front.
func facing(w: Vector3) -> Vector3:
	var v := world.get_parent() if is_instance_valid(world) else null
	var a: Variant = v.get(&"player_actor") if v != null else null
	if not (a is RigActor and is_instance_valid(a)) or (a as Node3D).global_position.distance_to(w) > 0.5:
		return Vector3.ZERO
	var c: Variant = v.get(&"player_ctrl")
	return KeyChoice.looks(a as Node3D, (c as PlayerController).cam_yaw) if c is PlayerController and is_instance_valid(c) else (a as Node3D).global_basis.z


## The usable mission point or link within reach of `w` in slot `slot`, the one he looks at before the one at his elbow
## (KeyChoice.eyed): {kind: "point"|"link", id, pos} or {}.
func nearest_use(slot: int, w: Vector3, player_slot := 0, in_fight := false, look := Vector3.ZERO) -> Dictionary:
	if not slots.has(slot):
		return {}
	var built: Dictionary = slots[slot].built
	var face := look if look != Vector3.ZERO else facing(w)
	var best := {}
	var bd := INF
	var mps: Dictionary = built.get("mission_points", {})
	var ids := mps.keys()
	ids.sort()
	for id: Variant in ids:
		if in_fight and not ValleyKeyGate.fight_keeps_point(String(id), mps[id]):
			continue                                 # in a fight: doors, gates, the boss's own points and the ways out
		if not USABLE.has(String(id).split(":", true, 1)[0]):
			continue
		if String(id).begins_with("lock:") and _open_already(slot, String(id).trim_prefix("lock:")):
			continue                                 # the door is gone: no lock is left to try
		var p := _stand_world(slot, (mps[id] as Dictionary).pos as Vector3i)
		var d := p.distance_to(w)
		if d > POINT_REACH_M:
			continue
		d = KeyChoice.eyed(p - w, face)
		if String(id).begins_with("key:") and _held_by_a_puzzle(slot, String(id).trim_prefix("key:")):
			d += POINT_REACH_M                       # not his yet: what gives it comes before it
		if d < bd:
			bd = d
			best = {kind = "point", id = String(id), pos = p}
	# cloud S: clues, lore, the shortcut mark and puzzles (SiteLive), id "s|<point id>"
	var sps := SiteLive.points(slots[slot].plan, int(slots[slot].level))
	var sids := sps.keys() if not in_fight else []
	sids.sort()
	var seen := clues_read(slot, player_slot)
	for id: Variant in sids:
		if String(id).begins_with("puzzle:"):
			continue                                 # worked at its own things, below
		var p := _stand_world(slot, (sps[id] as Dictionary).pos as Vector3i)
		if p.distance_to(w) > POINT_REACH_M:
			continue
		var d := KeyChoice.eyed(p - w, face)
		if seen.has(String((sps[id] as Dictionary).get("ref", ""))):
			d += POINT_REACH_M                  # (two notes on one spot: what he has read lets the other speak)
		if d < bd:
			bd = d
			best = {kind = "s", id = "s|" + String(id), pos = p}
	var works := puzzle_stage(slot)
	if works != null and not in_fight:
		var h := works.nearest(w, face)
		if not h.is_empty() and float(h.d) < bd:
			bd = float(h.d)
			best = {kind = "h", id = "h|" + String(h.id), pos = h.pos}
	# cloud DB: the boss's points (DbBossLive.use_points), id "b|<point id>"
	var bl: Variant = (slots[slot] as Dictionary).get("boss", null)
	if bl is DbBossLive and is_instance_valid(bl):
		var bps := (bl as DbBossLive).use_points()
		var bids := bps.keys()
		bids.sort()
		for id: Variant in bids:
			var d := KeyChoice.eyed((bps[id] as Vector3) - w, face)
			if (bps[id] as Vector3).distance_to(w) <= POINT_REACH_M and d < bd:
				bd = d
				best = {kind = "b", id = "b|" + String(id), pos = bps[id]}
	var kp: Variant = (slots[slot] as Dictionary).get("keeper", null)
	if kp is HoweKeeper and is_instance_valid(kp) and not in_fight and (kp as HoweKeeper).mark.distance_to(w) <= 1.2:
		var kd := KeyChoice.eyed((kp as HoweKeeper).mark - w, face)
		if kd < bd:
			bd = kd
			best = {kind = "k", id = "k|wall", pos = (kp as HoweKeeper).mark}
	var at_end := climbed_to(slot, w)               # at the far end of a ladder: nothing else is nearer
	if at_end != "":
		return {kind = "link", id = at_end, pos = w}
	# cloud DB: what the level asks him to decide (SitePostsLive.use_points), id "p|<point id>"
	var pl := SitePostsLive.here(slots[slot])
	if pl != null:
		var pps := pl.use_points()
		var pids := pps.keys()
		pids.sort()
		for id: Variant in pids:
			var d := KeyChoice.eyed((pps[id] as Vector3) - w, face)
			if (pps[id] as Vector3).distance_to(w) <= POINT_REACH_M and d < bd:
				bd = d
				best = {kind = "p", id = "p|" + String(id), pos = pps[id]}
	var mo := MomentsLive.here(slots[slot])
	for id: String in mo.use_points() if mo != null else {}:
		var mp: Vector3 = mo.at(id)
		var md := KeyChoice.eyed(mp - w, face)
		if mp.distance_to(w) <= POINT_REACH_M and mp.y - w.y < 1.5 and md < bd:      # (nothing off a ledge over his head)
			bd = md
			best = {kind = "m", id = "m|" + id, pos = mp}
	var lps: Dictionary = built.get("link_points", {})
	var lids := lps.keys()
	lids.sort()
	for id: Variant in lids:
		if link_target(slot, String(id)).is_empty():
			continue
		var p := _stand_world(slot, lps[id] as Vector3i)
		var d := KeyChoice.eyed(p - w, face)
		if p.distance_to(w) <= LINK_REACH_M and d < bd:
			bd = d
			best = {kind = "link", id = String(id), pos = p}
	return best


## True when the voxel under `w` in slot `slot` is open lava (SiteDungeonBuilder.hazard_ids).
func on_fire_floor(slot: int, w: Vector3) -> bool:
	if not slots.has(slot):
		return false
	var built: Dictionary = slots[slot].built
	var c := Vector3i(world_cell(slot, w - Vector3(0.0, 0.03, 0.0)).floor())
	var vol: VoxelVolume = built.volume
	var sz := vol.get_size()
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= sz.x or c.y >= sz.y or c.z >= sz.z:
		return false
	return SiteDungeonBuilder.hazard_ids(built.pal).has(vol.get_voxel(c.x, c.y, c.z))


## The set trap whose plate is under `w` in slot `slot`: {id, trap, pos} or {}.
func trap_underfoot(slot: int, w: Vector3) -> Dictionary:
	if not slots.has(slot):
		return {}
	var st: Dictionary = slots[slot]
	var mps: Dictionary = (st.built as Dictionary).get("mission_points", {})
	for id: String in mps:
		if not id.begins_with("trap:"):
			continue
		var p := _stand_world(slot, (mps[id] as Dictionary).pos as Vector3i)
		if absf(p.y - w.y) > 0.6 or Vector2(p.x - w.x, p.z - w.z).length() > TRAP_TREAD_M:
			continue
		var save := save_of(world.get(&"session"))
		if save == null or (save.site_state(String(st.site_id)).get("traps_sprung", []) as Array).has(id.trim_prefix("trap:")):
			continue
		return {id = id, trap = String((mps[id] as Dictionary).get("trap", "")), pos = p}
	return {}


## The slot of the player who walks this world on this machine (lane DG ways).
func player_slot_here() -> int:
	var v: Variant = world.get_parent().get(&"local_slot") if world != null and world.get_parent() != null else null
	return int(v) if v != null else 0


## The words for `use` (the interact prompt).
func use_prompt(slot: int, u: Dictionary) -> String:
	if u.is_empty():
		return ""
	if String(u.kind) == "m":   # lane DG ways: the dungeons lane's heap (SiteStage), with a pick or a spade in the pack
		var tool_words := EarthWaysHeap.prompt(self, slot, player_slot_here())
		if tool_words != "":
			return tool_words
	if String(u.kind) == "s":
		var sp: Dictionary = SiteLive.points(slots[slot].plan, int(slots[slot].level)).get(String(u.id).substr(2), {})
		if String(sp.get("kind", "")) == "own":
			return SiteOwnThings.prompt(slots[slot].plan, ((slots[slot] as Dictionary).get("s_looked", {}) as Dictionary).has(String(u.id).substr(2)))
		var solved := false
		var save := save_of(world.get(&"session"))
		if String(sp.get("kind", "")) == "puzzle" and save != null:
			solved = save.is_puzzle_solved(String(slots[slot].site_id), String(sp.ref))
		return SiteLive.prompt(sp, solved)
	if String(u.kind) == "h":
		return puzzle_stage(slot).prompt(String(u.id).substr(2)) if puzzle_stage(slot) != null else ""
	if String(u.kind) == "k":
		return (slots[slot].keeper as HoweKeeper).words("look")
	if String(u.kind) == "b" and (slots[slot] as Dictionary).get("boss", null) is DbBossLive:
		return (slots[slot].boss as DbBossLive).prompt(String(u.id).substr(2))   # cloud DB
	if String(u.kind) == "m":
		return MomentsLive.here(slots[slot]).prompt(String(u.id).substr(2))
	var pl := SitePostsLive.here(slots[slot])   # cloud DB: a thing that asks says what, before it is paid
	if pl != null and (String(u.kind) == "p" or pl.asks(String(u.id))):
		return pl.prompt(String(u.id).trim_prefix("p|"))
	if String(u.kind) == "link":
		var t := link_target(slot, String(u.id))
		if t.has("up"):
			return ValleySecondMouth.prompt(String(t.up))
		if bool(t.get("way_out", false)):   # cloud DB judge: the kind's own words for its way out
			var wp := SiteJudge.way_out_prompt(slots[slot].plan)
			if wp != "":
				return wp
		var own := SitePreset.link_prompt(slots[slot].plan, String(u.id), int(slots[slot].level))
		if own != "":
			return own
		return ScreenWords.raw("dungeon.site.climb_to_level" if int(t.get("level", 0)) < int(slots[slot].level) else "dungeon.site.go_down_to_level", {"level": int(t.get("level", 0)) + 1})
	match String(u.id).split(":", true, 1)[0]:
		"key": return ScreenWords.raw("dungeon.site.take_it")
		"lock": return ScreenWords.raw("dungeon.site.try_the_lock")
		"secret": return ScreenWords.raw("dungeon.site.search_the_wall")
		"oneway": return ScreenWords.raw("dungeon.site.work_the_door")
		"reward": return ScreenWords.raw("dungeon.site.open_it")
		"trap": return ScreenWords.raw("dungeon.site.make_it_safe")
	return ScreenWords.raw("dungeon.site.use")


# ------------------------------------------------------------------ play

## The site_dungeon_progress steps [[action, arg]] that using `point_id` makes, with SiteDungeonPlay.use's checks
## (read-only on `save`): {ok, why, steps}. A step list that is empty with ok true changes nothing.
static func point_steps(save: SiteDungeonSave, plan: Dictionary, built: Dictionary, player_slot: int, point_id: String, from_room := "") -> Dictionary:
	var site_id := String(plan.get("site_id", ""))
	var mp: Dictionary = (built.get("mission_points", {}) as Dictionary).get(point_id, {})
	if mp.is_empty() or save == null or not SiteDungeonSave.is_valid_slot(player_slot) or site_id == "":
		return {ok = false, why = "no_such_point", steps = []}
	var parts := point_id.split(":", true, 1)
	var id := parts[1] if parts.size() > 1 else ""
	match parts[0]:
		"key":
			var lock := SiteDungeonPlay._lock(plan, id)
			var gp := SiteLive.guard_of(plan, "key", id)      # the riddle over it gives it, and must be worked first
			if gp != "" and not save.is_puzzle_solved(site_id, gp) and not save.is_lock_open(site_id, id):
				return {ok = false, why = "the_mechanism_holds_it", steps = []}
			if String(lock.get("kind", "key")) == "key":
				return {ok = true, why = "already_held" if save.has_key(player_slot, site_id, id) else "", steps = [["take_key", id]]}
			return {ok = true, why = "already_open" if save.is_lock_open(site_id, id) else "", steps = [["open_lock", id]]}
		"lock":
			if save.is_lock_open(site_id, id):
				return {ok = true, why = "already_open", steps = []}
			var lock := SiteDungeonPlay._lock(plan, id)
			if String(lock.get("kind", "key")) != "key":
				return {ok = false, why = "use_the_" + String(lock.get("kind", "")), steps = []}
			if not save.has_key(player_slot, site_id, id):
				return {ok = false, why = "no_key", steps = []}
			return {ok = true, why = "", steps = [["open_lock", id]]}
		"secret":
			return {ok = true, why = "", steps = [["find_secret", id]]}
		"oneway":
			if from_room != String(mp.get("from_room", "")):
				return {ok = false, why = "barred_from_this_side", steps = []}
			var steps: Array = [["open_oneway", id]]
			if String((plan.get("mission", {}) as Dictionary).get("shortcut", {}).get("edge", "")) == id:
				steps.append(["open_shortcut", ""])
			return {ok = true, why = "", steps = steps}
		"reward":
			var gr := SiteLive.guard_of(plan, "reward", String(mp.get("room", "")))
			if gr != "" and not save.is_puzzle_solved(site_id, gr):
				return {ok = false, why = "the_mechanism_holds_it", steps = []}
			return {ok = true, why = "", steps = [["loot_reward", String(mp.get("room", ""))]]}
		"trap":
			return {ok = true, why = "", steps = [["spring_trap", id]]}
	return {ok = true, why = "", steps = []}


## `player_slot` uses mission point `point_id` in slot `slot`: the steps go over the CommandBus; then every blocker
## now open in SiteDungeonSave and still standing in the voxels is cleared and its collision rebuilt.
## Returns {ok, why, opened: [blocker ids cleared], events: [story events], results: [command results]}.
func use_point(slot: int, point_id: String, player_slot: int, from_room := "") -> Dictionary:
	if not slots.has(slot):
		return {ok = false, why = "no_site", opened = [], events = [], results = []}
	if point_id.begins_with("k|"):
		var kp: Variant = (slots[slot] as Dictionary).get("keeper", null)
		return {ok = true, why = "", text = (kp as HoweKeeper).read_the_wall(player_slot), opened = [], events = [], results = []} if kp is HoweKeeper and is_instance_valid(kp) else {ok = false, why = "nobody", opened = [], events = [], results = []}
	if point_id.begins_with("b|"):   # cloud DB: the boss's book, survivor, anchors and other ways out
		var bl: Variant = (slots[slot] as Dictionary).get("boss", null)
		if bl is DbBossLive and is_instance_valid(bl):
			return (bl as DbBossLive).use(point_id.substr(2), player_slot)
		return {ok = false, why = "no_boss", opened = [], events = [], results = []}
	if point_id.begins_with(EarthWaysHeap.POINT):   # lane DG ways: the dungeons lane's heap, with a tool in the pack
		var stage: Variant = (slots[slot] as Dictionary).get("stage", null)
		var by_tool := EarthWaysHeap.press(self, slot, player_slot, Callable(stage as Object, &"use").bind(point_id.substr(2), player_slot) if stage is Object else Callable())
		if not by_tool.is_empty():
			return by_tool
	if point_id.begins_with("m|"):
		var mo := MomentsLive.here(slots[slot])
		return mo.use(point_id.substr(2), player_slot) if mo != null else {ok = false, why = "no_moment", opened = [], events = [], results = []}
	var pl := SitePostsLive.here(slots[slot])     # cloud DB: a price, a crawl, a fire, what a den asks
	if point_id.begins_with("p|") or (pl != null and pl.asks(point_id)):
		return pl.use(point_id.trim_prefix("p|"), player_slot) if pl != null else {ok = false, why = "no_post", opened = [], events = [], results = []}
	if point_id.begins_with("h|"):   # a bell, a lever, a weight: the thing itself (SitePuzzleStage)
		var works := puzzle_stage(slot)
		if works == null:
			return {ok = false, why = "no_such_point", opened = [], events = [], results = []}
		return works.use(point_id.substr(2), player_slot)
	if point_id.begins_with("s|"):   # the first press looks; the next does what the thing of its own does (a riddle is worked at its own things)
		var sid := point_id.substr(2)
		var looked: Dictionary = (slots[slot] as Dictionary).get_or_add("s_looked", {})
		var act := "do" if looked.has(sid) and sid.begins_with(SiteOwnThings.PREFIX) else ""
		looked[sid] = true
		return use_s_point(slot, sid, player_slot, act)
	var st: Dictionary = slots[slot]
	var session: Object = world.get(&"session")
	var save := save_of(session)
	var ps := point_steps(save, st.plan, st.built, player_slot, point_id, from_room)
	ps = SiteLoot.tool_steps(session, st.plan, st.built, player_slot, point_id, ps)   # cloud DB loot: the key ring, the grapnel
	var out := {ok = bool(ps.ok), why = String(ps.why), opened = [], events = [], results = [], text = String(ps.get("text", ""))}
	if not bool(ps.ok):
		if out.why == "no_key" and String(out.text) == "":
			out.text = where_the_key(st.plan, point_id.trim_prefix("lock:"))
		return out
	for step: Array in ps.steps:
		var r: Dictionary = session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress",
			{site_id = String(st.site_id), action = String(step[0]), arg = step[1]}) as Dictionary
		(out.results as Array).append(r)
		var inner: Dictionary = r.get("result", r) if r.get("result", null) is Dictionary else r
		for ev: Variant in inner.get("events", []):
			(out.events as Array).append(String(ev))
		if not bool(r.get("ok", false)):
			out.ok = false
			out.why = String(r.get("error", inner.get("error", "refused")))
			break
		if String(step[0]) == "loot_reward" and bool(inner.get("first", false)):
			_rouse_keeper(slot, ((st.built as Dictionary).get("mission_points", {}) as Dictionary).get(point_id, {}), String(step[1]), player_slot)
	out.opened = sync_blockers(slot)
	return out


static func _puzzle_as_saved(save: SiteDungeonSave, site_id: String, pz: Dictionary) -> Dictionary:
	var s := SitePuzzleHands.read(pz, save.puzzle_mark(site_id, String(pz.id)))
	var out := pz.duplicate()
	var state: Dictionary = (pz.state as Dictionary).duplicate(true)
	state["v"] = s.v
	state["force"] = int(s.force)
	out["state"] = state
	return out


func _open_already(slot: int, lock_id: String) -> bool:
	var sv := save_of(world.get(&"session"))
	return sv != null and sv.is_lock_open(String((slots[slot] as Dictionary).site_id), lock_id)


## What a locked door tells who has no key: which way to look for it. Every level lies under the one before it
## (PH7 of test_site_puzzles_by_hand asks the stairs), and "level" is what the stairs call it.
static func where_the_key(plan: Dictionary, lock_id: String) -> String:
	for lock: Dictionary in (plan.get("mission", {}) as Dictionary).get("locks", []):
		if String(lock.get("id", "")) == lock_id and int(lock.get("key_level", -1)) >= 0:
			var d := int(lock.key_level) - int(lock.get("level", 0))
			return ScreenWords.w("valley.site_dungeons.the_key_is_above") if d < 0 else (ScreenWords.w("valley.site_dungeons.the_key_is_below") if d > 0 else ScreenWords.w("valley.site_dungeons.the_key_is_on_this_level"))
	return ScreenWords.w("valley.site_dungeons.the_key_is_in_this_place")


## A key or a lever that a puzzle of this place still holds back.
func _held_by_a_puzzle(slot: int, lock_id: String) -> bool:
	var s: Dictionary = slots[slot]
	var pid := SitePreset.guard_of(s.plan, lock_id)
	var sv := save_of(world.get(&"session"))
	return pid != "" and sv != null and not sv.is_puzzle_solved(String(s.site_id), pid) and not sv.is_lock_open(String(s.site_id), lock_id)


## The puzzles of the level mounted in slot `slot`, as things to be worked; null when it has none.
func puzzle_stage(slot: int) -> SitePuzzleStage:
	var w: Variant = (slots.get(slot, {}) as Dictionary).get("works", null)
	return w as SitePuzzleStage if w is SitePuzzleStage and is_instance_valid(w) else null


## Whoever takes what a puzzle guarded, standing at level cell `cell` of room `room`, wakes the hoard's keeper.
func rouse_keeper_of(slot: int, cell: Vector3, room: String, player_slot: int) -> void:
	var origin: Vector3i = ((slots[slot] as Dictionary).built as Dictionary).get("origin", Vector3i.ZERO)
	_rouse_keeper(slot, {pos = Vector3i(cell.floor()) + origin}, room, player_slot)


## Whoever opens a hoard wakes the one who keeps it (DungeonBestiary.rouse_keeper).
func _rouse_keeper(slot: int, point: Dictionary, room: String, player_slot: int) -> void:
	var best: Variant = (slots[slot] as Dictionary).get("bestiary", null)
	var pl := SitePostsLive.here(slots[slot])
	if pl != null and pl.unseen(room, player_slot):
		return                                     # cloud DB: lifted low, behind a back that is turned
	if best is DungeonBestiary and is_instance_valid(best) and point.get("pos", null) is Vector3i:
		(best as DungeonBestiary).rouse_keeper(player_slot, _stand_world(slot, point["pos"] as Vector3i), room)


## Cloud S: `player_slot` uses clue, lore, mark or puzzle point `sid` (SiteLive.points) of slot `slot` with `action`
## ("" looks; a puzzle takes its verbs, "force", "skill:<total>", "cast:<tag>", "reset", "skip[:<method>]"). The steps
## go over the CommandBus (site_dungeon_progress read_clue / solve_puzzle / skip_puzzle, and take_key / open_lock /
## loot_reward for what a solved puzzle guarded). A puzzle's moves are kept per slot until it is solved.
## Returns {ok, why, text, verbs, solved, events, opened, results}.
func use_s_point(slot: int, sid: String, player_slot: int, action: String) -> Dictionary:
	if not slots.has(slot):
		return {ok = false, why = "no_site", text = "", verbs = [], solved = false, events = [], opened = [], results = []}
	var st: Dictionary = slots[slot]
	var sp: Dictionary = SiteLive.points(st.plan, int(st.level)).get(sid, {})
	if sp.is_empty():
		return {ok = false, why = "no_such_point", text = "", verbs = [], solved = false, events = [], opened = [], results = []}
	if String(sp.kind) == "own":              # cloud DB: the one thing of its own this place has
		return SiteOwnThings.use(self, slot, sp, player_slot, action)
	var session: Object = world.get(&"session")
	var save := save_of(session)
	if not st.has("s_puzzles"):
		st["s_puzzles"] = {}
	var held: Dictionary = (st.s_puzzles as Dictionary).get(sid, {})
	if String(sp.kind) == "puzzle" and save != null:          # as the save has it: somebody may have worked it by hand since
		held = _puzzle_as_saved(save, String(st.site_id), SiteLive.puzzle_of(st.plan, String(sp.ref)))
	if String(sp.kind) == "puzzle" and save != null and save.is_puzzle_solved(String(st.site_id), String(sp.ref)) and action != "":
		return {ok = true, why = "already_solved", text = "", verbs = [], solved = true, events = [], opened = [], results = []}
	var r := SiteLive.use(st.plan, sp, action, held, [], clues_read(slot, player_slot))
	if String(sp.kind) == "puzzle" and not (r.puzzle as Dictionary).is_empty():
		(st.s_puzzles as Dictionary)[sid] = r.puzzle
		if action != "":
			var ps: Dictionary = (r.puzzle as Dictionary).state
			var mark := SitePuzzleHands.write(r.puzzle, {v = ps.v, hold = -1, force = int(ps.get("force", 0))})
			session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = String(st.site_id), action = "puzzle_mark", arg = "%s=%s" % [String(sp.ref), mark]})
	var out := {ok = bool(r.ok), why = "", text = String(r.text), verbs = r.verbs, solved = bool(r.solved), events = r.events, opened = [], results = []}
	for step: Array in r.steps:
		var c: Dictionary = session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress",
			{site_id = String(st.site_id), action = String(step[0]), arg = step[1]}) as Dictionary
		(out.results as Array).append(c)
		var ci: Dictionary = c.get("result", c) if c.get("result", null) is Dictionary else c
		if String(step[0]) == "loot_reward" and bool(ci.get("first", false)):
			_rouse_keeper(slot, sp, String(step[1]), player_slot)
	if not (r.steps as Array).is_empty():
		out.opened = sync_blockers(slot)
	return out


## The clue refs `player_slot` has read at the site in slot `slot` (SiteDungeonSave clues_read).
func clues_read(slot: int, player_slot: int) -> Array:
	var save := save_of(world.get(&"session"))
	return save.slot_state(player_slot, String(slots[slot].site_id)).get("clues_read", []) as Array if save != null and slots.has(slot) else []


## Clears every blocker of slot `slot` that SiteDungeonSave holds open and the voxels still hold shut (another
## player's key, a load), rebuilding the collision chunks (and the mesh) it touched. Returns the ids cleared.
func sync_blockers(slot: int) -> Array:
	if not slots.has(slot):
		return []
	var st: Dictionary = slots[slot]
	var save := save_of(world.get(&"session"))
	if save == null:
		return []
	var cleared: Dictionary = st.cleared
	var now := SiteDungeonPlay.open_blockers(save, String(st.site_id), st.built)
	var done: Array = []
	var chunks := {}
	var built: Dictionary = st.built
	var origin: Vector3i = built.get("origin", Vector3i.ZERO)
	for id: Variant in now:
		if cleared.has(String(id)):
			continue
		if clear_blocker(built, String(id)):
			cleared[String(id)] = true
			done.append(String(id))
			var foes: Variant = st.get("bestiary", null)
			if foes is DungeonBestiary and is_instance_valid(foes):
				(foes as DungeonBestiary).door_opened(String(id))
			for b: Dictionary in built.blockers:
				if String(b.id) == String(id):
					var lo: Vector3i = (b.lo as Vector3i) - origin
					var hi: Vector3i = (b.hi as Vector3i) - origin
					for cz in range(floori(float(lo.z - 1) / CHUNK), floori(float(hi.z) / CHUNK) + 1):
						for cx in range(floori(float(lo.x - 1) / CHUNK), floori(float(hi.x) / CHUNK) + 1):
							chunks[Vector2i(maxi(cx, 0), maxi(cz, 0))] = true
	if not done.is_empty():
		if _light() != null:
			_light().walls_changed("d%d" % slot)
		_rebuild_chunks(slot, chunks.keys())
	return done


func _rebuild_chunks(slot: int, chunks: Array) -> void:
	var st: Dictionary = slots[slot]
	var n: Node3D = st.node
	var body := n.get_node_or_null(^"DungeonCollision") as StaticBody3D
	var vol: VoxelVolume = (st.built as Dictionary).volume
	var sz := vol.get_size()
	var per_row := ceili(float(sz.x) / CHUNK)
	var off: Vector3 = st.local_off
	for c_v: Variant in chunks:
		var c: Vector2i = c_v
		if c.x * CHUNK >= sz.x or c.y * CHUNK >= sz.z or body == null:
			continue
		var idx := c.y * per_row + c.x
		var f := vol.build_collision(Vector2i(c.x * CHUNK, c.y * CHUNK), Vector2i(mini(sz.x, (c.x + 1) * CHUNK), mini(sz.z, (c.y + 1) * CHUNK)), S, off)
		var cs := body.get_node_or_null(NodePath("Chunk_%d" % idx)) as CollisionShape3D
		if f.is_empty():
			if cs != null:
				body.remove_child(cs)
				cs.free()
			continue
		if cs == null:
			cs = CollisionShape3D.new()
			cs.name = "Chunk_%d" % idx
			body.add_child(cs)
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(f)
		sh.backface_collision = true
		cs.shape = sh
	var vis := n.get_node_or_null(^"DungeonVisuals")
	if vis == null:
		return
	var vis_row := ceili(float(sz.x) / VIS_CHUNK)
	var redo := {}
	for c: Vector2i in chunks:
		redo[Vector2i(c.x * CHUNK / VIS_CHUNK, c.y * CHUNK / VIS_CHUNK)] = true
	for v: Vector2i in redo:
		if v.x * VIS_CHUNK >= sz.x or v.y * VIS_CHUNK >= sz.z:
			continue
		var i := v.y * vis_row + v.x
		var mi := vis.get_node_or_null(NodePath("Vis_%d" % i)) as MeshInstance3D
		var under := SiteFine.hide(st.built, Rect2i(v * VIS_CHUNK, Vector2i.ONE * VIS_CHUNK).grow(2))
		var m := vis_mesh(vol, v * VIS_CHUNK, off, null, rounds_of(st.built, off))
		SiteFine.show_again(st.built, under)
		if m == null:
			if mi != null:
				mi.queue_free()
		elif mi == null:
			vis.add_child(mark_rounds(_vis_node(i, m, world.get(&"dungeon_view")), i, sz.x, rounds_of(st.built, off), off))
		else:
			mi.mesh = m
			_dress_mesh(mi, world.get(&"dungeon_view"))


## The other end of link `link_id` from the level slot `slot` stands at: {level, room, link} or {}.
func link_target(slot: int, link_id: String) -> Dictionary:
	if not slots.has(slot):
		return {}
	var st: Dictionary = slots[slot]
	var lv := int(st.level)
	for lk: Dictionary in ((st.plan as Dictionary).get("links", []) as Array) + SiteLateWays.of(st.plan):
		if String(lk.get("id", "")) != link_id:
			continue
		if bool(lk.get("found", false)):     # another way in, and out again by its rope (SiteFoundWay)
			return {level = -1, room = "", link = link_id, up = String(lk.up), found = true} if int(lk.from_level) == lv else {}
		if lk.has("after") and not SiteLateWays.open(save_of(world.get(&"session")), String(st.site_id), lk):
			return {}
		if bool(lk.get("shortcut", false)):   # cloud DB judge: the way out after the boss (SiteJudge), from its foot only
			var save := save_of(world.get(&"session"))
			var ss: Dictionary = save.site_state(String(st.site_id)) if save != null else {}
			if int(lk.get("from_level", -1)) != lv or save == null or not (int(ss.get("boss_slain", 0)) == 1 or save.boss_settled(String(st.site_id))):
				return {}
			if lk.has("up"):                  # it ends in the country (ValleySecondMouth)
				return {level = -1, room = "", link = link_id, way_out = true, up = String(lk.up)}
			return {level = int(lk.get("to_level", 0)), room = String(lk.get("to_room", "")), link = link_id,
				point = link_id + "@to" if int(lk.get("to_level", 0)) == lv else link_id, way_out = true}
		# the surface link (K00, from_level -1) is the mouth: the key's way out, not a stair
		if int(lk.get("from_level", -1)) == lv and int(lk.get("to_level", -1)) >= 0:
			return {level = int(lk.get("to_level", lv)), room = String(lk.get("to_room", "")), link = link_id}
		if int(lk.get("to_level", -1)) == lv and int(lk.get("from_level", -1)) >= 0:
			return {level = int(lk.get("from_level", lv)), room = String(lk.get("from_room", "")), link = link_id}
	return {}


## Takes link `link_id`: slot `slot` is rebuilt at the link's other level. Returns {ok, level, at: world stand point
## of the same link on the new level (else its entry)}. The caller sets the body down at `at`.
func take_link(slot: int, link_id: String, player_slot := 0) -> Dictionary:
	var t := link_target(slot, link_id)
	if t.is_empty():
		return {ok = false, level = int((slots.get(slot, {}) as Dictionary).get("level", -1)), at = Vector3.INF}
	var st: Dictionary = slots[slot]
	if bool(t.get("way_out", false)):   # cloud DB judge: the way out after the boss opens for good on its first use
		var session: Object = world.get(&"session")
		if session != null and session.has_method(&"submit_sim_command"):
			session.call(&"submit_sim_command", player_slot, &"site_dungeon_progress", {site_id = String(st.site_id), action = "open_shortcut", arg = ""})
	var root: Node3D = st.root
	var rel: Vector3 = st.rel
	if int(t.level) != int(st.level):
		DbBossLive.forget(world.get(&"session"))   # cloud DB: a boss left by the stair in mid-fight has rested
		mount(slot, root, rel, int(t.level))
	if not slots.has(slot):
		return {ok = false, level = -1, at = Vector3.INF}
	var lps: Dictionary = (slots[slot].built as Dictionary).get("link_points", {})
	var pid := String(t.get("point", link_id))
	var at := _stand_world(slot, lps[pid] as Vector3i) if lps.has(pid) else entry_world(slot)
	return {ok = true, level = int(slots[slot].level), at = at}
