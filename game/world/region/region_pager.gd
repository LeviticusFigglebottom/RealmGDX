class_name RegionPager
extends Node3D
## Streams the country round Belorgard (B1 S0, docs/slice/b1/PAGING.md): page fields are built on workers when a
## player comes within reach, and 128 m blocks of ground, water, flora and collision come and go round every player.
##
## Who does what:
##   worker tasks   the page field, then one task per block: ground and water meshes, flora and cover MultiMeshes, the
##                  collision heights, all as an off-tree branch (no physics, no scene tree);
##   main thread    `_process` hands finished branches to the tree and builds collision in steps, frame_budget_us a frame.
## The fence: a block whose collision is not live is a solid box (`_fences`), so no body can ever reach ground that
## is not there. At a gallop the load radius keeps it some 400 m ahead of the rider.
## Per player slot: every local player's position is a focus point; nothing here knows "the" player.

const _MooredBoat := preload("res://world/region/moored_boat.gd")
const F := preload("res://world/grammar/voxel_terrain_field.gd")
const M := preload("res://world/grammar/voxel_terrain_mesher.gd")
const Kit := preload("res://world/grammar/voxel_mesh_kit.gd")
const Bank := preload("res://world/foliage/voxel_flora_bank.gd")
const Water := preload("res://world/region/region_water.gd")
const RockBody := preload("res://world/nature/rock_body.gd")

var load_m := 416.0                 # a block is wanted inside this distance (the player camera's far plane is 400 m)
var unload_m := 480.0               # ... and let go beyond this
const FIELD_M := 560.0              # a page's field is started inside this distance
const FIELD_DROP_M := 700.0
const _CraftJob := preload("res://world/grammar/voxel_craft_job.gd")
var frame_budget_us := 1000         # all the pager's main-thread work a frame (STREAMING.md); one step may overrun it
var held_reads := true                # while everyone is held a frame may carry several of the steps that end it in play (_LAST), and HELD_UPLOADS times the uploads
var steps_own_share := true          # the steps have at least half the budget to themselves, however long the looking round took (_run_steps); a measurement switches it off
var held_sites_first := true         # what a held arrival waits for goes first (_held_steps_to_front) ...
var held_alone := true               # ... and has the frame and the threads while nobody plays; a measurement switches both off (tools/perf/slow_ground.gd)
const ALL_HELD_M := 64.0
const HELD_UPLOADS := 4
const HELD_BUDGET_US := 12000        # ... but this much while an arrival is held: the card is up and nobody sees the frames
const HOUSES_WHOLE_M := 140.0        # houses_stand: nearer than this a place stands whole, further off as its silhouette
var upload_budget_bytes := 4 << 20  # buffers handed to the rendering server a frame (_step_upload)
const SHAPES_PER_BODY := 32         # flora boxes a body: a body enters the physics space in one step, at about 10 us a box
const JOBS := 2                     # block tasks in flight
const ROCK_UNIT := RockBody.NODE    # metres in one unit of _collision_heights
const ROCKS_PER_BODY := 12          # a stone's shape is a hull the physics server works out for itself
const SHAPES_PER_STEP := 32
const PIECE_US := 400               # a step that adds or frees a block's nodes stops after this, the rest in the next
const FLORA_BODY_M := 32.0           # one static body of tree boxes per cell: a body enters the physics space in one step
const RELIEF_M := 10.0              # a tile with more relief than this is its own mesh and casts a shadow
const FENCE_H := 90.0
# The far country (docs/slice/b1/PLAN_WORLD.md section 6): one mesh a page from the design, always drawn, under the
# live ground; and a page's far trees by 256 m quad instead of by block.
const FAR_CELL := 8.0               # far-ground cells
const FAR_SINK := 1.5               # a far cell's top stays this far under the lowest design ground it covers
const FAR_KIND := 20.0               # UV.y of far ground whose cover the ground shader lays itself (voxel_terrain.gdshader)
const FAR_RISE_MAX := 90.0           # added to it: how far the corner stands under the true ground; it rises there while no block is shown
const FAR_CV := 25.0 / 16.0 / 0.35   # a bend read over 4 m as RegionPageField reads it over 5 m, 1 = a full hollow
const FAR_WOOD := "#2c4420"         # a wood from far off
const FAR_WATER := "#3c5f78"
const FAR_ROAD := "#7c6c50"
const QUAD_M := 256.0
var far_tree_m := 416.0             # a quad's far trees are wanted inside this distance (of its rectangle) ...
const FAR_TREE_KEEP_M := 64.0       # ... and let go this much further out
var far_trees_256 := true           # false: far trees per block, as before (for the draw-call report's "before" column)
var merge_sites := true             # a site's parts merged into one mesh per material: 2 calls a site, and the
                                    # prefabs' own meshes let go once read (false: each part draws its prefab's mesh,
                                    # every prefab of the valley held on the card, 0.58 GB with cloud F's settlements;
                                    # STREAMING.md)
var under_instanced := true         # a block's undergrowth is a MultiMesh per variant (false: one merged mesh, about 6 MB
                                    # of buffers a block more; STREAMING.md)
# Draw calls of the far country (DRAW_CALLS.md section 10). Each switch false gives the way before it.
var far_tree_parent := true         # a block's middle-distance far trees are hidden, per camera, wherever their quad's far
                                    # trees draw (visibility_parent: the same mesh in the same place, so nothing shows)
var one_ground := true              # a block's ground is one mesh, its steep tiles in it (false: a mesh per steep tile);
                                    # a block with a steep tile casts its whole ground's shadow near a player
var far_shadows := true             # sites and bridges cast shadows only within CASTER_M of a player, beyond every
                                    # preset's last cascade (false: always)
var merge_bridges := true           # a bridge is one mesh in vertex colours (false: a box and a material a part)
const CASTER_M := 240.0             # Ultra's shadow distance is 220 m, its last 20 % fading out

enum { IDLE, WORKING, COMMITTING, LIVE, FREEING }


class Page:
	var id := Vector2i.ZERO
	var field: RegionPageField = null
	var task := -1
	var ready := false
	var t0 := 0
	var blocks: Array[Block] = []
	var busy := 0                    # blocks that are not IDLE, and quads at work
	var did := 0                     # parts of its field finished so far, over all tries (its own task writes it, ground_work reads)
	var before := 0                  # how many pages had been finished when its own turn came
	var failed := 0                  # builds that came to nothing, one after another
	var quads: Array[Quad] = []      # 2 x 2: the page's far trees


class Block:
	var page: Page
	var at := Vector2i.ZERO
	var rect := Rect2()
	var state := 0
	var task := -1
	var out := {}
	var root: Node3D = null
	var bodies: Array[StaticBody3D] = []
	var steps: Array[Callable] = []
	var fence: StaticBody3D = null
	var ground_live := false
	var cover_layer := -1            # its layer in _cover_map while it is shown
	var relief: Array = []
	var rock_spots := PackedVector3Array()      # (x, z, radius) of its loose stones
	var rock_cover := PackedByteArray()  # by the square metre: 1 where rock stands over the ground (RockBody); empty: none
	var casters: Array = []          # far_shadows: [{mi, centre, half}] its bridges' and sites' shadow casters
	var trees := {}                  # species -> Array of hash keys this block added
	var packs := {}                  # variant -> {cell: buffer} it handed the FloraField, given back when it goes
	var sites: Array = []            # the design's sites whose `pos` lies in this block: it builds and frees them
	var runs: Array[SiteRun] = []    # ... and their state in the pager
	var gen := 0                     # raised each time the block is asked for: a site task of an older one is dropped
	var did := 0                     # its finished jobs and steps, over all times it came and went (ground_work)
	var failed := 0
	var t0 := 0


## A site in the pager (PADS.md section 9): built by its own task once its block is live and the prefabs it needs
## have grown (never holding up the block's ground), committed in one step, freed with its block. Until it is live a
## fence box over its footprint keeps walkers out and `collision_live` holds arrivals there.
class SiteRun:
	var st: Dictionary
	var block: Block
	var slot := 0                    # its index among its page's sites: its bit in the stand-in's mask
	var keys: Array[String] = []     # the prefabs it needs
	var rect := Rect2()              # its footprint (keep_rects), grown by a metre
	var state := 0                   # IDLE, WORKING or LIVE
	var task := -1
	var gen := -1                    # the block's gen it was built for
	var out := {}
	var fence: StaticBody3D = null
	var own: Array[Rect2] = []           # each building's own ground (RegionSites.own_ground)
	var own_way := PackedInt32Array()    # of each: -1 not asked yet, 1 a way goes through it (a gate), 0 none does
	var ways: Array = []                 # the ways that cross the site: [points, half width]
	var boxed := {}                      # the buildings that bar the way now, by index
	var shut_t := 0                      # since when a body stands where it would come
	var did := 0                         # as a block's
	var failed := 0
	var far := {}                        # its silhouette (RegionSites.far_end), until its page has it
	var far_state := 0                   # FAR_NONE, FAR_LOOKING, FAR_FOUND
	var missing: Array[String] = []      # its prefabs that are not on disk


## A 256 m quarter of a page: its trees' far meshes, per species (one MultiMesh for the quad far off, one per block
## at the middle distance). Built from the page's field alone, so it does not wait for the blocks.
class Quad:
	var page: Page
	var rect := Rect2()
	var state := 0                   # IDLE, WORKING or LIVE
	var task := -1
	var root: Node3D = null
	var out := {}
	var far := {}                    # fine flora: species -> its far trees' buffer, in the FloraField while the quad is live


var world: Node = null
var overworld: VoxelOverworld = null
var bel: ValleyLandscapeBuilder = null
var design: RegionDesign = null
var seed_val := 1
var use_native := true
var visuals := true
var open_pages: Array[Vector2i] = []     # every page of the plan's valley but Belorgard's (RegionDesign.open_pages)
var pages := {}                       # Vector2i -> Page
var focus_fn := Callable()            # () -> Array[Vector3]
var priority_fn := Callable()         # () -> Array[Vector3]: places a held arrival waits at; the blocks there go first
## A held place's blocks: the one under it and any whose edge is within this of it (ValleyWorld sets the body down
## only when the ground this far round it is live too, so its first step does not cross into a block still to come).
const HELD_REACH_M := 2.0
const NOTES := 2000                   # so many of the newest lines and measurements are kept: a long journey made them without end
var log_lines: Array[String] = []     # one line per page or block event (the spike's measurements)
var frame_us := 0                     # main-thread time of the last _process
var _casters: Array = []              # far_shadows: the live blocks' casters (Block.casters), shadows by distance
var commit_frames := PackedFloat32Array()   # whole length (ms) of each frame that committed or freed something, and of the next
var _last_us := 0
var _did := 0
var stats := {"commit_us_max": 0, "step_max": "", "blocks_live": 0, "loaded": 0, "unloaded": 0, "block_job_ms": [],
	"over": {"frames": 0, "worst_ms": 0.0, "worst_by": ""}}
var _frame_bytes := 0                 # buffers uploaded this frame
var _up_batch: Array = []             # this frame's uploads
var _up_task := -1                    # the last frame's uploads, at work on a worker
const _SHOWS: Array[StringName] = [&"_step_show", &"_step_quad_show", &"_step_site_place", &"_step_site_commit"]
const _UPLOADS: Array[StringName] = [&"_step_upload", &"_step_site_upload"]
# Steps that end the frame's steps: reading a prefab's surface back makes the GPU wait for everything before it
# (a stall on a real card, a copy headless), so one a frame and nothing after it; and a page's far ground, one a frame.
const _LAST: Array[StringName] = [&"_step_site_read", &"_step_far_ground"]
var _frame_top := ["", 0]             # the longest step of this frame and its us
var _unhung: Array[Node] = []         # nodes out of the tree, to be freed on a worker (_free_unhung)
var _unhung_vals: Array = []          # big values let go (a block's tree hash, its finished task's output), dropped on a worker
var _free_task := -1
var _drop_tasks: Array[int] = []      # page fields let go on workers
var _site_far_pending := 0            # stand-ins made but not yet in the tree (_step_far_sites)
var _all_blocks: Array[Block] = []
var _near_blocks: Array[Block] = []    # the blocks of the pages near a focus point: all a frame looks at
## The look (_must_look). look_always: every frame, as it was. look_check: tests.
var look_always := false
var look_check := false
const LOOK_EVERY := 30                 # frames: a net under it, should a tool turn a distance or a switch by hand
var _look := true
var _look_again := true
var _checking := false
var _looked_first := false
var _looked_at: Array[Vector3] = []
var _looked_frame := -LOOK_EVERY
var _slack := 0.0
var _watch: Array[int] = []            # tasks at work whose end the look waits for
## The order of the ground (_next_block). near_first false: as the tasks finished, what is let go among them.
var near_first := true
## Ground within this of somebody comes before houses, far trees and far ground too.
const GROUND_FIRST_M := 96.0
## What is let go waits for the ground that is coming, but it has a share: every eighth step, and every second one while more
## than a whole surroundings of blocks (two jumps' worth) is owed, so that a rider who never stops cannot pile it up.
var most_owed := 192
const RELEASE_SHARE := 8
var _turn := 0
var _ground: Block = null              # the block to come next, how near it is, and the one to let go next
var _ground_d := INF
var _release: Block = null
var _owed := 0
var _picked_at := Vector3.INF
var _picked_of := -1
var _focus: Array[Vector3] = []
var _toward: Array[Vector3] = []      # the focus points, and where each will be in lead_s: ground comes in the order it is reached
var lead_s := 0.0                     # 0: by the distance from where he is. (4: measured, better on a slow machine, but a wait of 59 s seen once is not explained yet)
const LEAD_M := 160.0                 # never further ahead than this
var _later := PackedFloat32Array()    # what each point of _toward counts for more, metres
const LATER_M := 48.0                 # ... at its far end: under him before ahead of him, ahead of him before his sides
var _pace: Array[Vector2] = []        # m/s of each focus point, smoothed
var _pace_us := 0
var slow_x := 1.0                     # tests: every job of a block, a house and a site takes so many times as long, a machine short of cores
var bodies_fn := Callable()           # () -> Array[Vector3]: the players' bodies that nobody holds (ValleyWorld.free_bodies)
var one_fence := false                # the plant of test_no_unseen_wall: one box over a whole quarter, as it was till 24 December
const HOUSE_FENCE_M := 24.0           # a house still to come bars the way only while a body is so near
const NOSE_M := 1.8                   # ... and never round one who stands there already, or his horse
const SHUT_MS := 3000                 # so long a site waits for a body where only its middle is known
const GROUND_SOON_M := 160.0          # ground missing so near his way: it goes before the houses' craft
var _short := false                   # it is missing now
## A held arrival's block goes to the pool ahead of the low-priority jobs. Those have three threads of ten, one on four cores, and the
## silhouettes, the stores and the far trees asked for before he came stood in front of the ground he waits for.
var held_ahead := true                # (tests: false, as it was)
const TRIES := 2                      # builds of one page, block or site that come to nothing before it is given up
var _pages_done := 0
var _key_did := {}                    # prefab key -> how often it was grown or made ready, over all times (ground_work)
var count_work := true                # tests, the planted fault of ground_work: false, no work is ever seen
var fail_rect := Rect2()              # tests: the jobs of the blocks in it break off
var _all_held := false                # an arrival is held and nobody else plays meanwhile: nobody sees the frames
var _misc_steps: Array[Callable] = []  # main-thread steps that belong to no block
var _commit: Array[Block] = []
var _first: Array[Vector3] = []       # this frame's places held arrivals wait at (priority_fn), read by _held_to_front
var _shapes := {}                     # "variant|k" -> BoxShape3D, or a prism of eight sides
var _tables := {}
var _water_mat: ShaderMaterial = null
var water_flow: WaterFlow = null      # the river's current (RegionWater.flow_of), read by the water's mesh and voice
var river_rise := 0.0                 # how the country's river runs now (set_river): metres over its level as drawn,
var river_quick := 1.0                # its current against the one drawn,
var river_silt := 0.0                 # and how brown it is, 0..1
var look: RegionBiomeLook = null      # each biome's ground, water and air (cloud L looks, docs/cloud/l/LOOKS.md)
var _page_mat: ShaderMaterial = null  # the overworld's terrain material with the look path on (pages only)
var _ring_cols := PackedColorArray()
var _far_jobs: Array = []             # far-ground pages still at work: [task id, {node}]
var far_ground := {}                  # Vector2i -> MeshInstance3D: every open page's far ground, once built
var far_stats := {"verts": 0, "ms": 0.0, "pages": 0}
var _town_ways: Array = []            # _ways_in_towns: made with the design, then only read (on workers)
var _far_boxes := {}                  # tree variant -> AABB of its far mesh (read on workers)
var _quads: Array[Quad] = []
var _quad_busy: Quad = null
var sites_kit := RegionSites.new()    # the sites' prefabs, grown once and shared by the site tasks (PADS.md)
var site_runs: Array[SiteRun] = []
var _grow: Array = []                 # prefab growths at work: [task id, key]
var _key_part := {}                   # prefab key -> a part that needs it
var _key_state := {}                  # prefab key -> 1 growing, 2 grown (reads queued), 3 ready (grown and read)
var _key_t0 := {}
## Prefab growths in flight (each on a high-priority thread: the pool has one low-priority thread on 4 cores, and a
## growth must never hold up a block): one on 4 to 8 threads, up to four where there are cores to spare. A city's 40
## prefabs at 1 to 5 s each kept a first visitor waiting over a minute at one at a time.
var growers := clampi(OS.get_processor_count() / 6, 1, 4)
## ... and this many for what is beyond the hold (the look ahead, silhouettes) while he is on his way: each worker beyond the second makes every call
## of the frame dearer, four of them by a sixth to a third (the engine's locks). What is near him has them all.
var riding_growers := 2
## Optional () -> bool: true while a player talks, reads or has a card open (all growers work then).
var modal_fn := Callable()
## ... and this many while an arrival is held, for its houses and then the silhouettes round about (houses_stand): the card is up, nobody sees the frames, and every other thread
## stood idle while a hamlet's houses grew one by one (its ground was in after 1.7 s, the arrival let go after 13). One thread is left for the blocks.
var held_growers := maxi(growers, clampi(OS.get_processor_count() - 1, 1, 3))
const PACK_EVERY_MS := 5000           # idle prefabs' surfaces are packed away this often (RegionSites.pack_idle) ...
const PACK_IDLE_MS := 20000           # ... once no site has asked for them this long
var _pack_task := -1
## A site's houses are held from HOLD_M beyond the distance its block comes at (ten seconds at a gallop, in which they are
## read from disk) until keep_ms after nobody asked for them; every other house of the country is on disk, and its site is
## seen by its silhouette.
const HOLD_MORE_M := 150.0
## Beyond that, once everything nearer has grown, the houses of what lies ahead grow a few at a time and are let go once on disk. A city has
## over a hundred kinds, a minute's work for one grower on an empty disk (world/region/tools/town_kinds.gd), and the
## fastest horse on a road (18.1 m/s) is through the 566 m in half that. With this way more she has 70 s.
const AHEAD_M := 700.0
var ahead := true                      # tests only, the planted fault: nothing grows before its site is near
var _ground_whole := false              # every block round about is there and none is being made: only then does anything grow ahead
var _ahead_done := {}                  # prefab key -> when: grown ahead, and on disk
const AHEAD_KEEP_MS := 600000          # after so long it is asked for again: the cache on disk is held to a size, oldest first (read back in ms if it is there)
var _ahead_whole := Vector3.INF        # nothing of what lies ahead was missing when he stood here ...
const AHEAD_AGAIN_M := 50.0            # ... and it is not gone through again before he has gone so far
var keep_ms := 60000                  # (tests shorten it)
const STORE_MOST := 6                 # grown houses waiting for the disk before another is grown for a silhouette
const WANT_EVERY_MS := 100
const FAR_NEED := 1.0e6                # the need of a house wanted for a silhouette only: after all others
## Where the player looks: () -> [eye, direction, half the width of what he sees, in radians]. Not set, or empty: anywhere.
var view_fn := Callable()
const GLANCE := 0.26                   # what lies this much (15 degrees) beside the edge of his screen counts as seen
const VIEW_TOP_M := 30.0               # a site is taken to be this tall: a tower over a rise is seen
const VIEW_STEP_M := 12.0
const VIEW_CELL_M := 12.0
var _open_from := {}                   # SiteRun -> whether the land leaves the line to it free, from _open_eye
var _open_eye := Vector3.INF
var shy := true                        # false: what an arrival did not wait for comes when it is ready, before his eyes or not (tests: the planted fault)
var _late := {}                        # pages an arrival was let go without: their silhouettes were behind him or a hill
static var planted_left := false       # tests only: what the waiting steps bring is left behind, as before
var _late_steps: Array = []            # [step, what it brings (SiteRun or page)]: ready, and waiting until he looks elsewhere
var hold_all := false                 # tests only, the planted fault: every site of the country is wanted, as it once was
var _want := {}                       # prefab key -> its need (_wanted_keys), and when it was made
var _want_at := -WANT_EVERY_MS
var _let_go_at := 0
var _far_only := {}                   # prefab key -> true: held for a silhouette only
var _by_need: Array[SiteRun] = []     # the sites, the nearest first
enum {FAR_NONE, FAR_LOOKING, FAR_FOUND}
var _far_look: SiteRun = null         # the site whose silhouette is looked for on disk
var _far_look_task := -1
var _far_due := true                   # a silhouette has come, or the sites were put in order anew (_want_far_sites)
var _far_run: SiteRun = null          # the site whose silhouette or missing houses are being grown ...
var _far_work: RegionSites.FarSite = null
var _far_todo: Array[String] = []     # ... the prefabs it still needs, the one at work, the task and its result
var _far_key := ""
var _far_task := -1
var _far_out := {}
var _to_store: Array[String] = []     # prefab keys grown here and not yet on disk (RegionSites.store_finished)
var _store_task := -1
var _packed_at := 0
const SITE_JOBS := 2                  # site tasks in flight
var site_jobs := SITE_JOBS            # (tests: 0, a builder that never comes)
var far_sites := {}                   # Vector2i -> MeshInstance3D: a page's far stand-ins of its sites (PADS.md section 9)
var _site_far_jobs: Array = []        # pages whose stand-ins are at work: [task id, slot, page]
var site_smoke := {}                  # Vector2i -> MultiMeshInstance3D: a page's chimney smoke
var _site_far_started := {}           # pages whose stand-ins were asked for
var places: NaturePlaces = null       # the set pieces of the woods and meadows (world/nature); null with REALM_FINE_FLORA=0
var _pool_mat: ShaderMaterial = null
var roadside: RegionRoadside = null   # cloud L roadside (docs/cloud/l/ROADSIDE.md): milestones, signposts, graves, carts, travellers


# ------------------------------------------------------------------ before the overworld is built

## Opens the region round a prepared Belorgard: its design, and the strips of neighbour ground along its open borders
## (its own cells are untouched; only its edge meshes and edge collision nodes read the strips).
func prepare(p_bel: ValleyLandscapeBuilder, p_seed: int, p_plan: Dictionary = {}, p_settle: Dictionary = {}) -> void:
	var t0 := Time.get_ticks_usec()
	bel = p_bel
	seed_val = p_seed
	design = RegionDesign.new()
	design.country_rev = int(p_settle.get("country_rev", design.country_rev))
	design.settlement_facts = p_settle.get("facts", {})      # cloud F, SETTLEMENTS.md: the journey's Chronicle facts
	design.settlement_knobs = p_settle.get("knobs", {})      # and settlement.* settings
	design.variant_of = p_settle.get("variant_of", Callable())      # houses burnt since (TownMarks)
	design.ruined = p_settle.get("ruined", {})      # and by the Chronicle's own count
	design.set_meta(&"poi_knobs", p_settle.get("poi_knobs", {}))   # cloud L pois: world.poi_density, content.*
	design.set_meta(&"poi_events", p_settle.get("poi_events", []))  # cloud L pois: Chronicle events with a place (POIS.md)
	design.set_meta(&"poi_sites", p_settle.get("poi_sites", []))    # cloud L pois: Chronicle get_sites rows (POIS.md)
	design.kept_places = p_settle.get("places")                    # what this journey has found of the country's places (RegionLay)
	design.setup(bel, seed_val, p_plan, use_native)
	look = RegionBiomeLook.new()        # cloud L looks: palette now, ground map on workers
	look.start(design)
	open_pages = design.open_pages()
	_town_ways = ways_in_towns(design)
	roadside = RegionRoadside.new()
	roadside.setup(design, seed_val, p_settle.get("roadside", {}))
	if Bank.Fine.on():
		places = NaturePlaces.new()
		places.setup(design, seed_val, roadside)
	stats["design_ms"] = design.setup_ms
	WalkRound.rock_fn = rock_at
	for rec: Dictionary in design.settlement_recs:      # where each settlement stands, for whoever photographs them
		print("region settlement %s \"%s\" at (%.0f, %.0f): %s, %s round %s, %d buildings, %s, %s" % [rec["hamlet_id"],
			rec["name"], (rec["pos"] as Vector2).x, (rec["pos"] as Vector2).y, rec["trade"], rec["pattern"], rec["centre"],
			(rec["buildings"] as Array).size(), rec["culture"], rec["biome"]])
	# Belorgard's eight neighbours are all open: a strip along each side, a corner at each corner.
	var strips: Array = []
	for sz in range(-1, 2):
		for sx in range(-1, 2):
			if sx != 0 or sz != 0:
				strips.append(Vector2i(sx, sz))
	var out: Array = []
	out.resize(strips.size())
	var grp := WorkerThreadPool.add_group_task(func(k: int) -> void:
		var p: Vector2i = strips[k]
		var f := RegionPageField.new()
		f.setup_page(design, p, seed_val, use_native)
		f.serial = true
		out[k] = f.border_strip(-p),
		strips.size(), -1, true, "region border strips")
	LoadTrace.wait_group(grp)
	for k in strips.size():
		bel.voxel_field.border[strips[k]] = out[k]
	bel.voxel_field.make_bends()
	stats["prepare_ms"] = (Time.get_ticks_usec() - t0) / 1000


## The ground a player may be on: the plan's bounds and the first rise behind them (RegionDesign.playable).
func bounds() -> Rect2:
	return design.playable()


# ------------------------------------------------------------------ in the world

func start(p_world: Node, p_overworld: VoxelOverworld, p_visuals: bool) -> void:
	world = p_world
	overworld = p_overworld
	visuals = p_visuals
	M.ensure_tables()
	_tables = {"top": M._top, "strata": M._strata, "earth": M._earth, "wet": M._wet, "kind": M._kind, "cls": M._class}
	_water_mat = VoxelOverworld.water_material(ValleyLandscapeBuilder.WATER_LEVEL)
	_water_mat.set_shader_parameter(&"home_woods", true)      # its river in Belorgard's upper channel runs between Belorgard's woods
	water_flow = Water.flow_of(design)
	if visuals and look != null:          # cloud L looks: the pages' own ground and water materials
		_page_mat = look.page_material(overworld.terrain_material())
		_page_mat.set_shader_parameter(&"snow_thins", 1.0 if design.broken_sides else 0.0)
		_page_mat.set_shader_parameter(&"real_rock", 1.0 if design.broken_sides and RockBody.on else 0.0)
		var ring := overworld.get_node_or_null(^"MountainHorizonVista2km") as MeshInstance3D
		if ring != null and overworld.ring_look != null:
			ring.mesh.surface_set_material(0, _page_mat)       # its cover is told to the ground shader, as the far pages'
		_shown_start()
		_water_mat = look.water_material(_water_mat)
		overworld.snow_by(look)
		look.dress_plants(overworld.tree_material())
		look.dress_plants(overworld.material())      # snow lies on roofs and walls as on the ground round them
	for hx in VoxelOverworld.RING_COLS:
		_ring_cols.append(Color(hx).srgb_to_linear())
	sites_kit.turf_of = _site_turf
	for p in open_pages:
		var pg := Page.new()
		pg.id = p
		pages[p] = pg
		for bz in RegionGrid.BLOCKS:
			for bx in RegionGrid.BLOCKS:
				var b := Block.new()
				b.page = pg
				b.at = Vector2i(bx, bz)
				b.rect = RegionGrid.block_rect(p, b.at)
				_set_fence(b, true)
				pg.blocks.append(b)
				_all_blocks.append(b)
		for qz in 2:
			for qx in 2:
				var q := Quad.new()
				q.page = pg
				q.rect = Rect2(RegionGrid.page_rect(p).position + Vector2(qx, qz) * QUAD_M, Vector2(QUAD_M, QUAD_M))
				pg.quads.append(q)
				_quads.append(q)
	_build_outer_walls()
	if visuals:
		_pool_mat = ShaderMaterial.new()
		_pool_mat.shader = load("res://shaders/nature_pool.gdshader")
	overworld.bank.start_region(design, (overworld.tree_material() if Bank.Fine.on() else overworld.material()) if visuals else null, overworld.glow_material() if visuals else null)    # biome flora (FLORA.md)
	if visuals:
		_start_far_ground()
		_start_bel_reach()
	_assign_sites()
	sites_kit.drop_meshes = merge_sites
	sites_kit.shared_shapes = true


func page_field(x: float, z: float) -> RegionPageField:
	var pg: Page = pages.get(RegionGrid.page_at(x, z))
	return pg.field if is_instance_valid(pg) and pg.ready else null


## Ground height at a world point outside Belorgard; the design's height while the page is not built. A bridge's
## deck counts as ground.
func ground_y(x: float, z: float) -> float:
	var f := page_field(x, z)
	var y := f.surface_at(x, z) if is_instance_valid(f) else design.sample_height(x, z)
	return maxf(y, design.deck_y_at(x, z))


var _bel_reach_design: Object = null
var _has_bel_reach := false
var _bel_reach_x0 := 0.0
var _bel_reach_x1 := 0.0
var _bel_reach_z0 := 0.0
var _bel_reach_z1 := 0.0

func _sync_bel_reach() -> void:
	_bel_reach_design = design
	_has_bel_reach = design != null and not design.bel_reach.is_empty()
	if _has_bel_reach:
		var r: Rect2 = design.bel_reach["rect"]
		_bel_reach_x0 = r.position.x
		_bel_reach_x1 = r.end.x
		_bel_reach_z0 = r.position.y
		_bel_reach_z1 = r.end.y


## The surface of the region's water in Belorgard's own upper channel over a point (RegionDesign.bel_reach), or -INF
## where its mesh draws none: the same rule the mesh is made by (RegionWater.reach_top), by world position.
func reach_water_y(x: float, z: float) -> float:
	if _bel_reach_design != design:
		_sync_bel_reach()
	if not _has_bel_reach or x < _bel_reach_x0 or x >= _bel_reach_x1 or z < _bel_reach_z0 or z >= _bel_reach_z1:
		return -INF
	var f: VoxelTerrainField = bel.voxel_field
	var w := Water.reach_top(design, f, floori((x - f.x0) * 2.0), floori((z - f.z0) * 2.0))
	return Water.drawn(design, x, z, w) if w > -999.0 else -INF


## The river's surface over a point, as it is drawn there, or -INF where there is no water. The level is the place's own,
## never one number for a page.
func water_y(x: float, z: float) -> float:
	var f := page_field(x, z)
	var w := -1000.0
	if f != null:                          # as the sheet lies: from the middle of its half metre to that one's corners (WaterSurface.mesh)
		var cx := floorf(x * 2.0) * 0.5 + 0.25
		var cz := floorf(z * 2.0) * 0.5 + 0.25
		w = Water.drawn(design, x, z, Water.level(design, cx, cz, f.water_at(cx, cz)))
	else:
		w = Water.level(design, x, z, design.water_at(x, z))
	if w < -999.0:
		return -INF
	w += river_up(x, z)
	return w if (f.surface_at(x, z) if f != null else design.sample_height(x, z)) < w - 0.08 else -INF


## The river as the weather has it (WeatherActs.river_*, by ValleyWeWater): the one place where it is set, for the water that is
## drawn and for whoever asks how deep it is or how it pulls. No page is built again: the drawn sheet is lifted as it is.
func set_river(rise: float, quick: float, silt: float) -> void:
	river_rise = clampf(rise, 0.0, Water.RISE_M)
	river_quick = maxf(quick, 0.0)
	river_silt = clampf(silt, 0.0, 1.0)
	if _water_mat != null:
		_water_mat.set_shader_parameter(&"rise", river_rise)
		_water_mat.set_shader_parameter(&"quicker", river_quick)
		_water_mat.set_shader_parameter(&"silt", river_silt)


## How far over its level as drawn the water stands at a point now.
func river_up(x: float, z: float) -> float:
	return river_rise * Water.share(x, z, design) if river_rise > 0.0 else 0.0


## The country's current at a point now (m/s, x and z): what the drawn water does. None in still water or in Belorgard.
func current(x: float, z: float) -> Vector2:
	if water_flow == null:
		return Vector2.ZERO
	var fl := water_flow.at(x, z)
	if fl == Vector2.ZERO:
		return fl
	var s := Water.share(x, z, design)
	return fl * lerpf(1.0, river_quick, s) * s


func is_walkable(x: float, z: float) -> bool:
	var f := page_field(x, z)
	if f == null:
		return false
	if design.deck_y_at(x, z) > -INF:
		return true
	if f.surface_at(x, z) < f.water_at(x, z) + river_up(x, z) - 0.85:
		return false
	if rock_at(x, z):
		return false
	var hr := f.height_range(x, z, 0.5, 0.5)
	return hr.y - hr.x <= 1.0


## A block's rock is there: whoever laid something on its ground before looks again. Main thread.
signal rock_shown(rect: Rect2)


## A block's trees are there: what lies under them (GroundCarpet's leaves) is laid now. Main thread.
signal trees_shown(rect: Rect2)


## The trees of the shown blocks in `rect` whose kind begins with one of `kinds`, each (x, z, size). Main thread.
func tree_spots(rect: Rect2, kinds: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for pg: Page in pages.values():
		for b in pg.blocks:
			if b.packs.is_empty() or not b.rect.grow(1.5).intersects(rect):
				continue
			for vname: String in b.packs:
				if not kinds.any(func(k: String) -> bool: return vname.begins_with(k)) or not overworld.bank.is_tree(vname):
					continue
				var by_cell: Dictionary = b.packs[vname]
				for c: Vector2i in by_cell:
					if not Rect2(Vector2(c) * FloraField.CELL_M, Vector2.ONE * FloraField.CELL_M).intersects(rect):
						continue
					var buf: PackedFloat32Array = by_cell[c]
					for o in range(0, buf.size(), FloraField.STRIDE):
						if rect.has_point(Vector2(buf[o + 3], buf[o + 11])):
							out.append(Vector3(buf[o + 3], buf[o + 11], Vector3(buf[o], buf[o + 4], buf[o + 8]).length()))
	return out


## The loose stones of the shown blocks that touch `rect`, each (x, z, radius). Main thread.
func rock_spots(rect: Rect2) -> Array:
	var out: Array = []
	for pg: Page in pages.values():
		for b in pg.blocks:
			if b.rock_spots.is_empty() or not b.rect.grow(1.5).intersects(rect):
				continue
			for s in b.rock_spots:
				if rect.grow(s.z).has_point(Vector2(s.x, s.y)):
					out.append(s)
	return out


## Whether a wall or a bed of rock stands over the ground there. Bodies run into it; whoever is moved without one (a beast on its cells, a
## pedlar set down, a raid's place) learns it here.
func rock_at(x: float, z: float) -> bool:
	var b := block_at(x, z)
	if b == null or b.rock_cover.is_empty():
		return false
	var i := clampi(int(floorf(x - b.rect.position.x)), 0, int(RegionGrid.BLOCK_M) - 1)
	var j := clampi(int(floorf(z - b.rect.position.y)), 0, int(RegionGrid.BLOCK_M) - 1)
	return b.rock_cover[j * int(RegionGrid.BLOCK_M) + i] != 0


func ground_live(x: float, z: float) -> bool:
	var pid := RegionGrid.page_at(x, z)
	var pg: Page = pages.get(pid)
	if pg == null:
		return false
	var o := RegionGrid.page_rect(pid).position
	var bx := clampi(int((x - o.x) / RegionGrid.BLOCK_M), 0, RegionGrid.BLOCKS - 1)
	var bz := clampi(int((z - o.y) / RegionGrid.BLOCK_M), 0, RegionGrid.BLOCKS - 1)
	return pg.blocks[bz * RegionGrid.BLOCKS + bx].ground_live


# ---- arrivals (docs/slice/b1/SAFETY.md): what ValleyWorld.arrive asks while it holds a body over ground to come

## True inside an open page (Belorgard's own page is not the pager's).
func is_open(x: float, z: float) -> bool:
	return pages.has(RegionGrid.page_at(x, z))


func block_at(x: float, z: float) -> Block:
	var pg: Page = pages.get(RegionGrid.page_at(x, z))
	if pg == null:
		return null
	var o := RegionGrid.page_rect(pg.id).position
	var bx := clampi(int((x - o.x) / RegionGrid.BLOCK_M), 0, RegionGrid.BLOCKS - 1)
	var bz := clampi(int((z - o.y) / RegionGrid.BLOCK_M), 0, RegionGrid.BLOCKS - 1)
	return pg.blocks[bz * RegionGrid.BLOCKS + bx]


## The block under (x, z) is wholly in: its floor and every tree's collision. A body may be set down on it.
func collision_live(x: float, z: float) -> bool:
	var b := block_at(x, z)
	if b == null or b.state != LIVE:
		return false
	# A site still to come: its walls are not in yet (PADS.md section 9), so nobody is set down where one will stand.
	for run in site_runs:
		if run.state != LIVE and run.rect.has_point(Vector2(x, z)):
			return false
	# A bridge's deck comes with the block its middle stands in: over the water of the next one there is nothing to stand on till then.
	for bg: Dictionary in design.decks():
		var rel := Vector2(x, z) - (bg["pos"] as Vector2)
		var bd: Vector2 = bg["dir"]
		if absf(rel.dot(bd)) <= float(bg["half_len"]) + 0.5 and absf(rel.cross(bd)) <= float(bg["half_width"]):
			var mid := block_at((bg["pos"] as Vector2).x, (bg["pos"] as Vector2).y)
			if mid == null or mid.state != LIVE:
				return false
	return true


## The work on the very ground a held arrival waits for at `p`: {done: what of it has been finished so far (parts of its pages, its
## blocks' jobs and steps, the houses and steps of a site it lies in), failed: some of it was given up, land: its pages are there}.
## `done` never falls, and grows only by work that is finished, so whoever waits can tell slow from stuck. What was begun before it (a page is built at
## a time) counts until its own turn comes, and it is always the next.
func ground_work(p: Vector3) -> Dictionary:
	var here: Array[Vector3] = [p]
	var out := {"done": 0, "failed": false, "land": true}
	var done := 0
	for pid: Vector2i in pages:
		if RegionGrid.rect_distance(RegionGrid.page_rect(pid), p.x, p.z) > HELD_REACH_M:
			continue
		var pg: Page = pages[pid]
		done += pg.did + (pg.before if pg.ready or pg.task >= 0 else _pages_done)
		out["land"] = bool(out["land"]) and pg.ready
		out["failed"] = bool(out["failed"]) or pg.failed >= TRIES
		for b in pg.blocks:
			if _distance(b.rect, here) <= HELD_REACH_M:
				done += b.did
				out["failed"] = bool(out["failed"]) or b.failed >= TRIES
	for run in site_runs:
		if _distance(run.rect, here) <= HELD_REACH_M:
			done += run.did
			out["failed"] = bool(out["failed"]) or run.failed >= TRIES
			for key: String in run.keys:
				done += int(_key_did.get(key, 0))
	out["done"] = done if count_work else 0
	return out


## The place nearest to `p` that can still be built: off the blocks round `p` itself, nothing given up there, in no site still to come,
## dry and level where its page is there to tell, and where `can` (x, z) says yes. Vector2.INF when there is none within the last ring.
func nearest_sound(p: Vector3, can: Callable) -> Vector2:
	var here: Array[Vector3] = [p]
	for r: float in [12.0, 24.0, 48.0, 80.0, 120.0, 160.0]:
		for k in 16:
			var q := Vector2(p.x, p.z) + Vector2.from_angle(TAU * k / 16.0) * r
			if not is_open(q.x, q.y) or not bool(can.call(q.x, q.y)) or (page_field(q.x, q.y) != null and not is_walkable(q.x, q.y)):
				continue
			var at := Vector3(q.x, p.y, q.y)
			if bool(ground_work(at)["failed"]):
				continue
			var there: Array[Vector3] = [at]
			var sound := true
			for pid: Vector2i in pages:
				if RegionGrid.rect_distance(RegionGrid.page_rect(pid), q.x, q.y) > HELD_REACH_M:
					continue
				for b in (pages[pid] as Page).blocks:
					sound = sound and not (_distance(b.rect, there) <= HELD_REACH_M and _distance(b.rect, here) <= HELD_REACH_M)
			for run in site_runs:
				sound = sound and (run.state == LIVE or _distance(run.rect, there) > HELD_REACH_M)
			if sound:
				return q
	return Vector2.INF


## The nearest point to (x, z) inside an open page, `inset` metres in from its edge; Vector2.INF with no page open.
func nearest_open(x: float, z: float, inset := 2.0) -> Vector2:
	return _nearest_in(pages.keys().map(func(p: Vector2i) -> Rect2: return RegionGrid.page_rect(p)), x, z, inset)


## The nearest point to (x, z) on a block that is wholly in; Vector2.INF when none is.
func nearest_live(x: float, z: float, inset := 2.0) -> Vector2:
	var rects: Array = []
	for b in _all_blocks:
		if b.state == LIVE:
			rects.append(b.rect)
	return _nearest_in(rects, x, z, inset)


static func _nearest_in(rects: Array, x: float, z: float, inset: float) -> Vector2:
	var best := Vector2.INF
	var best_d := INF
	for r: Rect2 in rects:
		var g := r.grow(-inset)
		var q := Vector2(clampf(x, g.position.x, g.end.x), clampf(z, g.position.y, g.end.y))
		var d := q.distance_squared_to(Vector2(x, z))
		if d < best_d:
			best_d = d
			best = q
	return best


## Waits for a pool task on the main thread while the renderer goes on answering: a task that reads a mesh back (RegionSites'
## surfaces) is answered only by this thread, and a bare wait here stood still for ever when the world was closed over a growing town.
static func _join(task: int) -> void:
	_CraftJob.serve_growth(task, false)
	WorkerThreadPool.wait_for_task_completion(task)


func _exit_tree() -> void:
	if look != null:                      # cloud L looks: join the ground map's workers
		look.wait()
	for gj: Array in _grow:
		_join(gj[0])
	_grow.clear()
	if _pack_task >= 0:
		_join(_pack_task)
		_pack_task = -1
	if _store_task >= 0:
		_join(_store_task)
		_store_task = -1
	if _far_look_task >= 0 and _far_look != null:
		_join(_far_look_task)
		_far_look = null
	if _far_task >= 0:
		_join(_far_task)
		_far_task = -1
	if _up_task >= 0:
		_join(_up_task)
		_up_task = -1
	if _free_task >= 0:
		_join(_free_task)
		_free_task = -1
	for dt in _drop_tasks:
		_join(dt)
	_drop_tasks.clear()
	for nd: Node in _unhung:
		if is_instance_valid(nd):
			nd.free()
	_unhung.clear()
	_unhung_vals.clear()
	for run in site_runs:
		if run.task >= 0:
			_join(run.task)
			run.task = -1
		_drop_site_out(run)
	for p: Vector2i in pages:
		var pg: Page = pages[p]
		if pg.task >= 0:
			_join(pg.task)
			pg.task = -1
	if _home_far_task >= 0:
		_join(_home_far_task)
		_home_far_task = -1
	if _home_far_slot.has("node"):
		(_home_far_slot["node"] as Node).free()
		_home_far_slot.clear()
	for job: Array in _far_jobs + _site_far_jobs:
		_join(job[0])
		for nk: String in ["node", "smoke"]:
			if (job[1] as Dictionary).get(nk) != null:
				(job[1][nk] as Node).free()
	_far_jobs.clear()
	_site_far_jobs.clear()
	# A step brings its page's ground or silhouettes in its hand, and nobody else knows them: he who went to the title a few
	# seconds after a load left them behind for good, and the engine fell over them when the game closed.
	var waiting: Array = [] if planted_left else (_misc_steps + _late_steps.map(func(late: Array) -> Callable: return late[0]))
	for step: Callable in waiting:
		for brought: Variant in step.get_bound_arguments():
			for nk2: String in ["node", "smoke"]:
				var nd2: Variant = (brought as Dictionary).get(nk2) if brought is Dictionary else null
				if is_instance_valid(nd2) and nd2 is Node and (nd2 as Node).get_parent() == null:
					(nd2 as Node).free()
	_misc_steps.clear()
	_late_steps.clear()
	for q in _quads:
		if q.task >= 0:
			_join(q.task)
			q.task = -1
		if q.out.has("root"):
			(q.out["root"] as Node).free()
			q.out = {}
	for b in _all_blocks:
		if b.task >= 0:
			_join(b.task)
			b.task = -1
		for kid: Node in b.out.get("kids", []):       # children not yet shown
			if is_instance_valid(kid) and kid.get_parent() == null:
				kid.free()
		if b.out.has("root") and b.root == null:
			(b.out["root"] as Node).free()
		for body2: StaticBody3D in b.out.get("new_bodies", []):    # bodies of a commit not yet in the tree
			if is_instance_valid(body2) and body2.get_parent() == null:
				body2.free()
		for body in b.bodies:
			if is_instance_valid(body) and body.get_parent() == null:
				body.free()
	if overworld != null and is_instance_valid(overworld) and overworld.bank != null and overworld.bank.region != null:
		overworld.bank.region.call(&"let_go")          # after the blocks above, which wait for the variants they draw
	_let_go()


## A page knows its blocks and quads, a block its page and its sites, a site its block, the travellers their roadside: rings
## that count themselves alive for ever. Whoever quick-loaded with the country on kept the whole old country each time (about
## 320 MB; probe_quickload_kept.gd names it), so the rings are opened when the pager goes.
func _let_go() -> void:
	for b in _all_blocks:
		b.steps.clear()
		b.out = {}
		b.runs.clear()
		b.page = null
	for run in site_runs:
		run.block = null
		run.out = {}
	for q in _quads:
		q.page = null
	for p: Vector2i in pages:
		var pg: Page = pages[p]
		pg.blocks.clear()
		pg.quads.clear()
	pages.clear()
	_all_blocks.clear()
	_near_blocks.clear()
	_commit.clear()
	_quads.clear()
	_quad_busy = null
	site_runs.clear()
	_misc_steps.clear()
	_cover_wait.clear()
	if roadside != null:
		roadside.travellers = null
	focus_fn = Callable()
	priority_fn = Callable()
	view_fn = Callable()


func _process(_dt: float) -> void:
	var focus: Array[Vector3] = focus_fn.call() if focus_fn.is_valid() else ([] as Array[Vector3])
	if focus.is_empty():
		return
	var t0 := Time.get_ticks_usec()
	if _did > 0:                          # the frame that just ended: it carried steps, or their uploads
		commit_frames.append((t0 - _last_us) / 1000.0)
		_did -= 1
	_last_us = t0
	if not _commit.is_empty():
		_did = 2
	_frame_bytes = 0
	_frame_top = ["", 0]
	# The wants only look and dispatch: whatever they find to hand to the tree goes into a step of its own (_misc_steps),
	# so each is timed here and counted with the frame.
	_first = priority_fn.call() if priority_fn.is_valid() else ([] as Array[Vector3])
	_all_held = _nobody_plays(focus)
	_checking = false
	_look = _must_look(focus)
	if not _look and look_check:           # tests: the whole look all the same, and what it finds was missed
		_look = true
		_checking = true
	_heading(focus)
	_house_fences()
	var tw := Time.get_ticks_usec()
	_want_sites(focus)
	_note_step("_want_sites", Time.get_ticks_usec() - tw)
	tw = Time.get_ticks_usec()
	_want_pages(focus)
	_note_step("_want_pages", Time.get_ticks_usec() - tw)
	tw = Time.get_ticks_usec()
	_want_blocks(focus)
	_note_step("_want_blocks", Time.get_ticks_usec() - tw)
	_focus = focus
	_checking = false
	tw = Time.get_ticks_usec()
	_want_far(focus)
	_note_step("_want_far", Time.get_ticks_usec() - tw)
	tw = Time.get_ticks_usec()
	_caster_shadows(focus)
	_note_step("_caster_shadows", Time.get_ticks_usec() - tw)
	_run_steps(t0)
	_late_ones()
	_dispatch_uploads()
	_free_unhung()
	frame_us = Time.get_ticks_usec() - t0
	if frame_us > (HELD_BUDGET_US if _all_held else frame_budget_us):
		var ov: Dictionary = stats["over"]
		ov["frames"] = int(ov["frames"]) + 1
		if frame_us / 1000.0 > float(ov["worst_ms"]):
			ov["worst_ms"] = frame_us / 1000.0
			ov["worst_by"] = "%s %d us" % [_frame_top[0], _frame_top[1]]


## Whether this frame looks through pages, blocks and sites for what to start and what to let go. Nothing there can turn
## out otherwise until a task is done, a state has changed (_changed), or somebody has moved as far as the nearest
## distance that decides anything (_slack): the look is left out until then. It was 0.7 of the 1.0 ms a frame.
func _must_look(focus: Array[Vector3]) -> bool:
	var must := look_always or _look_again or not _first.is_empty() or _looked_first or focus.size() != _looked_at.size() \
			or Engine.get_process_frames() - _looked_frame >= LOOK_EVERY
	if not must:
		for t in _watch:
			if WorkerThreadPool.is_task_completed(t):
				must = true
				break
	if not must:
		for k in focus.size():
			var by := Vector2(focus[k].x - _looked_at[k].x, focus[k].z - _looked_at[k].z).length()
			if by >= _slack:
				must = true
				break
	var n: Array = stats.get_or_add("looks", [0, 0])          # frames, and those that looked
	n[0] = int(n[0]) + 1
	if must:
		n[1] = int(n[1]) + 1
		_look_again = false
		_looked_first = not _first.is_empty()
		_looked_at = focus.duplicate()
		_looked_frame = Engine.get_process_frames()
		_watch.clear()
		_slack = INF
	return must


## Something the look decides by has changed, or the look has decided something: the next frame looks again.
func _changed(what: String) -> void:
	_look_again = true
	if _checking:
		var m: Dictionary = stats.get_or_add("look_missed", {})
		m[what] = int(m.get(what, 0)) + 1


## A distance `d` that something is decided by at `at`: how far anybody may go before it can fall out otherwise.
func _near_to(d: float, at: float) -> void:
	if not _checking:
		_slack = minf(_slack, absf(d - at))


## Whether a task the look waits for is done; one that is not is watched from then on.
func _done(task: int) -> bool:
	if _checking:                          # a frame that would not have looked: what it watches it hears of in the next
		if not task in _watch and WorkerThreadPool.is_task_completed(task):
			_changed("a task nobody watched")
		return false
	if WorkerThreadPool.is_task_completed(task):
		return true
	_watch.append(task)
	return false


func _start(task: int) -> int:
	_watch.append(task)
	return task


## A step's time: the run's worst step, this frame's longest, and each step's distribution.
func _note_step(step_name: String, us: int) -> void:
	# Per step: [count, worst us, total us, histogram in 250 us bins up to 10 ms] (STREAMING.md, the tests).
	var per: Dictionary = stats.get_or_add("steps", {})
	if not per.has(step_name):
		var h := PackedInt32Array()
		h.resize(41)
		per[step_name] = [0, 0, 0, h]
	var rec: Array = per[step_name]
	rec[0] = int(rec[0]) + 1
	rec[1] = maxi(int(rec[1]), us)
	rec[2] = int(rec[2]) + us
	var hist: PackedInt32Array = rec[3]
	hist[mini(us / 250, 40)] += 1
	rec[3] = hist
	if us > int(stats["commit_us_max"]):
		stats["commit_us_max"] = us
		stats["step_max"] = step_name
	if us > int(_frame_top[1]):
		_frame_top = [step_name, us]


func _distance(r: Rect2, focus: Array[Vector3]) -> float:
	var d := INF
	for f in focus:
		d = minf(d, RegionGrid.rect_distance(r, f.x, f.z))
	return d


## Where the focus points are going. By the distance from where he is, a rider's late ground was that ahead of him: the blocks at his
## sides, nearer and soon behind him, went before it whenever the machine was short of cores.
func _heading(focus: Array[Vector3]) -> void:
	var now := Time.get_ticks_usec()
	var dt := (now - _pace_us) / 1.0e6
	_pace_us = now
	var same := focus.size() == _focus.size() and focus.size() == _pace.size() and dt > 0.0 and dt < 1.0
	if not same:
		_pace.resize(focus.size())
		_pace.fill(Vector2.ZERO)
	_toward = focus.duplicate()
	_later.resize(focus.size())
	_later.fill(0.0)
	for k in focus.size():
		if same:
			var went := Vector2(focus[k].x - _focus[k].x, focus[k].z - _focus[k].z) / dt
			if went.length() > 100.0:                 # set down elsewhere, not ridden there
				_pace[k] = Vector2.ZERO
			else:
				_pace[k] = _pace[k].lerp(went, 1.0 - exp(-2.0 * dt))
		var by := (_pace[k] * lead_s).limit_length(LEAD_M)
		if by.length_squared() > 16.0:
			for part in 4:                                 # along his way: first what he reaches first
				var t := float(part + 1) * 0.25
				_toward.append(focus[k] + Vector3(by.x, 0.0, by.y) * t)
				_later.append(t * LATER_M)


## How soon a place is reached: its distance from his way, and a little for how far along it.
func _soon(r: Rect2) -> float:
	var d := INF
	for k in _toward.size():
		d = minf(d, RegionGrid.rect_distance(r, _toward[k].x, _toward[k].z) + _later[k])
	return d


func _want_pages(focus: Array[Vector3]) -> void:
	for k in range(_drop_tasks.size() - 1, -1, -1):
		if WorkerThreadPool.is_task_completed(_drop_tasks[k]):
			WorkerThreadPool.wait_for_task_completion(_drop_tasks[k])
			_drop_tasks.remove_at(k)
	if not _look:
		return
	_near_blocks.clear()
	var building := 0
	var next: Page = null
	var next_d := INF
	for p: Vector2i in pages:
		var pg: Page = pages[p]
		var d := _distance(RegionGrid.page_rect(p), focus)
		_near_to(d, unload_m + 1.0)
		if d < unload_m + 1.0 or pg.busy > 0:
			_near_blocks.append_array(pg.blocks)
		if pg.task >= 0:
			if _done(pg.task):
				var tp := Time.get_ticks_usec()
				WorkerThreadPool.wait_for_task_completion(pg.task)
				pg.task = -1
				_changed("page built")
				# Ready is a promise that the field is there and whole: every block and quad of the page reads it on a worker. (A page
				# once stood ready without one: null fields and empty arrays in the workers, then a crash.)
				pg.ready = pg.field != null
				if not pg.ready:
					pg.failed += 1
					continue
				pg.failed = 0
				_pages_done += 1
				_log("page %s field ready in %d ms %s" % [p, Time.get_ticks_msec() - pg.t0, JSON.stringify(pg.field.timings)])
				_note_step("_page_done", Time.get_ticks_usec() - tp)
			else:
				building += 1
			continue
		_near_to(d, FIELD_M if pg.field == null else FIELD_DROP_M)
		if pg.field == null and d < FIELD_M and pg.failed < TRIES:
			var soon := _soon(RegionGrid.page_rect(p))          # where he is going first: one after another they take their time
			if soon < next_d:
				next = pg
				next_d = soon
		elif pg.ready and d > FIELD_DROP_M and pg.busy == 0:
			# Its last reference let go on a worker: a page field's arrays are tens of megabytes to give back.
			var td := Time.get_ticks_usec()
			var hold := [pg.field]
			pg.field = null
			pg.ready = false
			_changed("page let go")
			_drop_tasks.append(WorkerThreadPool.add_task(func() -> void: hold.clear(), false, "region page drop"))
			_log("page %s field dropped" % p)
			_note_step("_page_drop", Time.get_ticks_usec() - td)
	# One page field at a time, the nearest first. A page task hands its cells to the pool and waits for them; a waiting
	# task holds its thread, so as many waiting pages as the pool has threads would wait for ever (a 4-thread machine
	# at a corner where four pages meet). It runs at high priority so that it never holds the low-priority slot its
	# own groups need.
	if next != null and building == 0:
		next.t0 = Time.get_ticks_msec()
		next.ready = false
		next.before = _pages_done
		next.task = _start(WorkerThreadPool.add_task(_page_task.bind(next), true, "region page"))
		_changed("page begun")


## A page's field, made and set up on its task: the main thread sees it only once the task is done (page_field
## answers for a ready page only, and the wants skip a page whose task runs).


## A page's field, on a worker: its neighbours' strips (sides and corners; Belorgard's are its own cells), then the
## cells.
func _page_task(pg: Page) -> void:
	var f := pg.field                 # set up already by a caller that builds a page itself (tests)
	if not is_instance_valid(f):
		f = RegionPageField.new()
		f.setup_page(design, pg.id, seed_val, use_native)
	for sz in range(-1, 2):
		for sx in range(-1, 2):
			var side := Vector2i(sx, sz)
			var q := pg.id + side
			if side == Vector2i.ZERO:
				continue
			if q == Vector2i.ZERO:
				f.border[side] = _strip_of(bel.voxel_field, -side)
			elif q in open_pages:
				var nf := RegionPageField.new()
				nf.setup_page(design, q, seed_val, use_native)
				nf.serial = true                      # a strip's few rows: not worth a group
				f.border[side] = nf.border_strip(-side)
			pg.did += 1
	close_corners(f.border)
	f.serial = is_instance_valid(f.native)
	f.build_page()
	f.trim()
	pg.field = f                      # only now: nobody sees it half built
	pg.did += 1


## On the outermost pages a corner can have no page beyond it while a side has: the corner then repeats the side
## strip's end cells, which is what the page on that side sees when it clamps at its own closed border. Without it the
## two pages would disagree about cells that belong to neither, and their collision nodes at the valley's outer edge
## would differ.
static func close_corners(border: Dictionary) -> void:
	for cz: int in [-1, 1]:
		for cx: int in [-1, 1]:
			var corner := Vector2i(cx, cz)
			if border.has(corner):
				continue
			var h := PackedInt32Array()
			var r := PackedByteArray()
			h.resize(F.APRON * F.APRON)
			r.resize(F.APRON * F.APRON)
			if border.has(Vector2i(0, cz)):
				var st: Array = border[Vector2i(0, cz)]                # N wide, APRON deep
				var col := F.N - 1 if cx > 0 else 0
				for j in F.APRON:
					for i in F.APRON:
						h[j * F.APRON + i] = (st[0] as PackedInt32Array)[j * F.N + col]
						r[j * F.APRON + i] = (st[1] as PackedByteArray)[j * F.N + col]
			elif border.has(Vector2i(cx, 0)):
				var st2: Array = border[Vector2i(cx, 0)]               # APRON wide, N deep
				var row := F.N - 1 if cz > 0 else 0
				for j in F.APRON:
					for i in F.APRON:
						h[j * F.APRON + i] = (st2[0] as PackedInt32Array)[row * F.APRON + i]
						r[j * F.APRON + i] = (st2[1] as PackedByteArray)[row * F.APRON + i]
			else:
				continue
			border[corner] = [h, r]


## A frozen page's own edge cells as the neighbour's border strip.
static func _strip_of(f: VoxelTerrainField, side: Vector2i) -> Array:
	var o := Vector2i(F.N - F.APRON if side.x > 0 else 0, F.N - F.APRON if side.y > 0 else 0)
	var size := Vector2i(F.N if side.x == 0 else F.APRON, F.N if side.y == 0 else F.APRON)
	var h := PackedInt32Array()
	var r := PackedByteArray()
	h.resize(size.x * size.y)
	r.resize(size.x * size.y)
	for j in size.y:
		for i in size.x:
			h[j * size.x + i] = f.cell_h(o.x + i, o.y + j)
			r[j * size.x + i] = f.cell_r(o.x + i, o.y + j)
	return [h, r]


func _want_blocks(focus: Array[Vector3]) -> void:
	if not _look:
		return
	var busy := 0
	var held_working := false
	var owed := false
	var best: Block = null
	var best_d := load_m
	var first := _first
	for b in _near_blocks:                  # a held arrival's place is a focus point too (ValleyWorld._region_focus_points)
		if b.state == WORKING:
			if _done(b.task):
				WorkerThreadPool.wait_for_task_completion(b.task)
				b.task = -1
				if not b.out.has("ms"):              # its job broke off: once more, then it is given up
					b.failed += 1
					b.state = IDLE
					b.page.busy -= 1
					b.steps.clear()
					for body in b.bodies:
						if is_instance_valid(body) and body.get_parent() == null:
							body.free()
					b.bodies = []
					b.out = {}
					_changed("block failed")
					_log("block %s %s came to nothing, try %d" % [b.page.id, b.at, b.failed])
					continue
				b.failed = 0
				b.did += 1
				b.state = COMMITTING
				_changed("block built")
				_note("block_job_ms", b.out["ms"])
				_commit.append(b)                # its steps were planned by its task (_plan_commit)
			else:
				busy += 1
				held_working = held_working or (not first.is_empty() and _distance(b.rect, first) <= HELD_REACH_M)
			continue
		var d := _distance(b.rect, focus)
		if b.state == IDLE:
			_near_to(d, load_m)
		elif b.state == LIVE:
			_near_to(d, unload_m)
		if b.state == IDLE and not first.is_empty() and _distance(b.rect, first) <= HELD_REACH_M:
			d = -1.0                         # someone is held over this block: before every other
		owed = owed or (b.state == IDLE and d < load_m and b.failed < TRIES)      # one that failed for good keeps nobody waiting
		if b.state == IDLE and b.page.ready and d < load_m and b.failed < TRIES:
			var soon := d if d < 0.0 else _soon(b.rect)
			if soon < best_d:
				best = b
				best_d = soon
		elif b.state == LIVE and d > unload_m:
			_plan_free(b)
			_changed("block let go")
			_commit.append(b)
	_ground_whole = not owed and busy == 0
	# A held arrival does not queue behind scenery, and while its block grows no scenery starts beside it: with two
	# jobs a neighbour could finish (and go live) first, and the held block shares the CPU (test_region_safety W1).
	if held_working and best_d >= 0.0:
		return
	_short = lead_s > 0.0 and best != null and best_d < GROUND_SOON_M
	if best != null and (busy < JOBS or (best_d < 0.0 and busy == JOBS)):
		best.state = WORKING
		best.page.busy += 1
		best.gen += 1
		best.t0 = Time.get_ticks_msec()
		best.out = {}
		best.task = _start(WorkerThreadPool.add_task(_block_task.bind(best), (held_ahead and best_d < 0.0) or (lead_s > 0.0 and best_d < GROUND_SOON_M), "region block"))
		_changed("block begun")


## True while someone is held and every point the country is wanted round is his (within ALL_HELD_M: his body, his camera):
## with a second player in the world the other's frames and threads stay his own.
func _nobody_plays(focus: Array[Vector3]) -> bool:
	if not held_alone or _first.is_empty():
		return false
	for p in focus:
		var his := false
		for h in _first:
			his = his or Vector2(p.x - h.x, p.z - h.z).length_squared() < ALL_HELD_M * ALL_HELD_M
		if not his:
			return false
	return true


## Main-thread steps until the frame's budget is spent (time, or bytes handed to the rendering server): the misc steps
## (sites, prefab reads, quads) first, then the blocks' commits in the order their tasks finished. A block a held
## arrival waits on goes before all of them (_held_to_front). At least one step a frame, so the work always moves; the
## overrun is counted (stats["over"]).
func _run_steps(t0: int) -> void:
	var ran := 0
	var held := _held_to_front()
	if held_sites_first:
		_held_steps_to_front()
	var budget := HELD_BUDGET_US if _all_held else frame_budget_us
	# The wants ran on the same clock. Where a core is slow they take the whole millisecond, and then the country came in at one step
	# a frame, however small the step: a town's 600 in half a minute.
	var now := Time.get_ticks_usec()
	if not _misc_steps.is_empty() or not _commit.is_empty():
		var st: Array = stats.get_or_add("starved", [0, 0])            # frames with something to do; those in which the wants left it no time
		st[0] = int(st[0]) + 1
		st[1] = int(st[1]) + int(now - t0 >= budget)
	var until := maxi(t0 + budget, now + budget / 2) if steps_own_share else t0 + budget
	# One read-back a frame spares the ride a stall of the card. A held arrival waits for hundreds of them, and the card is up.
	var one_last := not (_all_held and held_reads)
	while true:
		if ran > 0 and Time.get_ticks_usec() > until:
			return
		var b: Block = null
		if near_first and not held and not _commit.is_empty():
			b = _next_block()
		var misc_first := b == null or b == _release or _ground_d > GROUND_FIRST_M
		if b != null and b == _release and _release_due():
			misc_first = false
		if not held and misc_first and not _misc_steps.is_empty() and not _must_wait(_misc_steps[0]) and (ran == 0 or not one_last or not _misc_steps[0].get_method() in _LAST):
			var ms := Time.get_ticks_usec()
			var mstep: Callable = _misc_steps.pop_front()
			var of: Variant = mstep.get_bound_arguments()[0] if mstep.get_bound_arguments_count() > 0 else null
			if of is SiteRun:                  # asked before its turn: a node let go (_step_unhang) may be freed on a worker by the end of it
				(of as SiteRun).did += 1
			of = null
			mstep.call()
			_note_step(str(mstep.get_method()), Time.get_ticks_usec() - ms)
			ran += 1
			_turn += 1
			if one_last and mstep.get_method() in _LAST:
				return
			continue
		if _commit.is_empty():
			return
		if b == null:
			b = _commit[0]
		_turn += 1
		if b.steps.is_empty():
			_commit.erase(b)
			_picked_of = -1
			held = false
			_changed("block done")
			if b.state == COMMITTING:
				b.state = LIVE
				stats["loaded"] += 1
				_log("block %s %s live: job %.0f ms, %d ms after it was asked for; %s, undergrowth %d verts, %d instances" % [b.page.id, b.at, b.out["ms"], Time.get_ticks_msec() - b.t0, JSON.stringify(b.out["parts"]), int(b.out.get("under_verts", 0)), int(b.out.get("under_instances", 0))])
				_unhung_vals.append(b.out)            # its heights, boxes and buffers: given back on a worker
				b.out = {}
			else:
				b.state = IDLE
				b.page.busy -= 1
				stats["unloaded"] += 1
				_log("block %s %s let go" % [b.page.id, b.at])
			stats["blocks_live"] = int(stats["loaded"]) - int(stats["unloaded"])
			continue
		if _must_wait(b.steps[0]):
			if not near_first or held or _release == null or b == _release:
				return
			b = _release                       # the card is busy: what is let go needs none of it
			if b.steps.is_empty():
				return
		var s0 := Time.get_ticks_usec()
		var step: Callable = b.steps.pop_front()
		step.call()
		b.did += 1
		_note_step(str(step.get_method()), Time.get_ticks_usec() - s0)
		ran += 1


## The block whose step is next: the nearest that is coming, and what is let go only in its share (most_owed) or when no
## ground waits. One let go that is wanted again counts as coming: it cannot be asked for until its release has run.
func _next_block() -> Block:
	var here := _focus[0] if not _focus.is_empty() else Vector3.ZERO
	if _picked_of != _commit.size() or _picked_at.distance_squared_to(here) > 16.0:
		_picked_of = _commit.size()
		_picked_at = here
		_ground = null
		_ground_d = INF
		_release = null
		_owed = 0
		for b in _commit:
			if b.state == FREEING and _distance(b.rect, _focus) > load_m:
				_owed += 1
				if _release == null:
					_release = b
				continue
			var d := _soon(b.rect)
			if d < _ground_d:
				_ground = b
				_ground_d = d
		stats["owed_most"] = maxi(int(stats.get("owed_most", 0)), _owed)
	if _ground == null or (_release != null and _release_due()):
		return _release
	return _ground


func _release_due() -> bool:
	return _turn % (2 if _owed > most_owed else RELEASE_SHARE) == 0


## A block in the commit queue that a held arrival waits on (its rect holds one of priority_fn's places) is moved to
## its front, and its steps go before the misc steps: with the main thread's budget at a millisecond a frame a block's
## commit takes tens of frames, and in the order the tasks finished the held block waited behind every block near home
## and every site's shapes, seconds (test_region_safety W2, STREAMING.md). A block still being let go when someone
## is held over it is the same: it cannot be asked for again until its release has run, so that goes first too.
## True when one is in front.
func _held_to_front() -> bool:
	if _first.is_empty() or _commit.is_empty():
		return false
	for k in _commit.size():
		var b := _commit[k]
		if _distance(b.rect, _first) <= HELD_REACH_M:
			if k > 0:
				_commit.remove_at(k)
				_commit.push_front(b)
			return true
	return false


## What a held arrival waits for goes before every other misc step, each kind in its own order: the sites he will stand at
## (collision_live), then those near enough to stand whole (houses_stand), each with the prefabs it needs, then the
## silhouettes of the pages whose sites he will see. A town's houses are hundreds of steps, and they stood in one queue with
## the far trees and the far ground of the whole country. Order alone: it takes no frame time from another player.
func _held_steps_to_front() -> void:
	if _first.is_empty() or _misc_steps.size() < 2:
		return
	var sites := {}                      # SiteRun -> 0 or 1, its place in the order
	var keys := {}
	var far := _pages_in_view()
	for run in site_runs:
		var d := _distance(run.rect, _first)
		if run.state == LIVE or d > HOUSES_WHOLE_M:
			continue
		var at := 0 if d <= HELD_REACH_M else 1
		sites[run] = at
		for key: String in run.keys:
			keys[key] = mini(int(keys.get(key, at)), at)
	var rows: Array = [[], [], [], []]
	for st in _misc_steps:
		var args := st.get_bound_arguments()
		var of: Variant = args[0] if not args.is_empty() else null
		var row := 3
		if of is SiteRun:
			row = int(sites.get(of, 3))
		elif of is String:
			row = int(keys.get(of, 3))
		elif st.get_method() == &"_step_far_sites" and far.has(args[1]):
			row = 2
		(rows[row] as Array).append(st)
	if rows[0].size() + rows[1].size() + rows[2].size() > 0:
		_misc_steps.assign(rows[0] + rows[1] + rows[2] + rows[3])


# ------------------------------------------------------------------ a block, on a worker

## The circles flora keeps out of over `r`: the sites' own, the roadside's props, the set pieces of the woods.
func _keep_clear(sites_own: Array, r: Rect2) -> Array:
	var out := sites_own.duplicate()
	if is_instance_valid(roadside):
		out.append_array(roadside.keep_clear(r))
	if is_instance_valid(places):
		out.append_array(places.keep_clear(r))
	return out


func _block_task(b: Block) -> void:
	if fail_rect.has_area() and fail_rect.intersects(b.rect):
		return
	var t0 := Time.get_ticks_usec()
	var pg := b.page
	var f := pg.field
	var root := Node3D.new()
	root.name = "Block_%d_%d_%d_%d" % [pg.id.x, pg.id.y, b.at.x, b.at.y]
	var tiles: Array[int] = []
	for j in 2:
		for i in 2:
			tiles.append((b.at.y * 2 + j) * F.TILES + b.at.x * 2 + i)
	b.relief = []
	b.casters = []
	# Belorgard's own scatter, cover and water code over this page's field; one per task, so tasks share nothing.
	var gen := VoxelOverworld.new()
	gen.setup_page(design, f, overworld, seed_val + pg.id.x * 7919 + pg.id.y * 104729)
	var ko := RegionSites.keep_outs(design.grounds(), b.rect)    # flora and cover keep off every site that reaches the block
	gen.keep_rects = ko[0]
	gen.keep_clear = _keep_clear(ko[1], b.rect)
	var mark := {}
	var t := Time.get_ticks_usec()
	var ups: Array = []
	b.out["uploads"] = ups
	if visuals:
		_ground_meshes(b, f, tiles, root, ups)
		b.out["cover_img"] = _cover_image(f, b.at)
		mark["ground"] = (Time.get_ticks_usec() - t) / 1000.0
		t = Time.get_ticks_usec()
		_water_mesh(f, tiles, root, ups)
		_bridge_decks(b, root)
		mark["water"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	var heights := _collision_heights(f, b.at)
	b.out["col_q"] = _quarters(heights)
	mark["heights"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	_flora(b, gen, root, ups)
	mark["flora"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	_rock(b, gen, heights, root, ups)
	mark["rock"] = (Time.get_ticks_usec() - t) / 1000.0
	t = Time.get_ticks_usec()
	if visuals:
		_cover(gen, tiles, root, b, ups)
		mark["cover"] = (Time.get_ticks_usec() - t) / 1000.0
	gen.free()
	t = Time.get_ticks_usec()
	_roadside(b, root)
	if is_instance_valid(places):
		var pr := places.build_block(b.rect, func(x: float, z: float) -> float: return f.surface_at(x, z), visuals,
			overworld.tree_material() if visuals else null, overworld.glow_material() if visuals else null, _pool_mat)
		if not pr.is_empty():
			for pk: Node3D in pr["kids"]:
				root.add_child(pk)
			for bx: Array in pr["boxes"]:
				var at: Vector3 = (bx[2] as Transform3D).origin
				var tk := clampi(int((at.z - b.rect.position.y) / FLORA_BODY_M), 0, 3) * 4 + clampi(int((at.x - b.rect.position.x) / FLORA_BODY_M), 0, 3)
				if not (b.out["boxes"] as Dictionary).has(tk):
					b.out["boxes"][tk] = []
				(b.out["boxes"][tk] as Array).append(bx)
	mark["roadside"] = (Time.get_ticks_usec() - t) / 1000.0
	# The root goes into the tree empty and its children follow a few at a time (_step_show_kids): entering the tree
	# makes each node's rendering instance on the main thread, so one step must not take a block's hundreds at once.
	var kids := root.get_children()
	for k in kids:
		root.remove_child(k)
	b.out["kids"] = kids
	b.out["root"] = root
	b.out["parts"] = mark
	_plan_commit(b)                          # here: its bodies and steps grow with the block, so not on the main thread
	b.out["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	_slowed(t0)


## Each frame, with the sites (PADS.md section 9). A block never waits for a building: its ground, collision and
## flora go live on their own, and each of its sites follows when the prefabs IT needs have grown.
##   1 prefab growths that finished queue their surface reads (one main-thread step a surface) and a step that marks
##     the prefab ready;
##   2 the prefabs wanted now (_wanted_keys: the sites near, and the few of the one silhouette at work), those nobody
##     wants let go once they are on disk (_let_go_of_keys);
##     the next prefabs to grow (`growers` at a time) are those of the sites most needed: a site in a block that holds
##     an arrival first, then by the distance from its footprint to the nearest focus point (any number of players);
##     those for a silhouette after them;
##   3 a site task that finished is committed in one step (its node under the block's root, its body), unless its block
##     was let go meanwhile;
##   4 a site whose block is live and whose prefabs are ready gets its task (SITE_JOBS at a time, nearest first);
##   5 a site's silhouette comes from disk, or is grown once, a few houses at a time (_want_far_sites).
## The next site whose block is live and whose houses have grown, and the tasks that are done.
func _start_sites(focus: Array[Vector3], first: Array[Vector3]) -> void:
	var working := 0
	var best: SiteRun = null
	var best_d := INF
	for run2 in site_runs:
		if run2.state == WORKING:
			if _done(run2.task):
				WorkerThreadPool.wait_for_task_completion(run2.task)
				run2.task = -1
				if not run2.out.has("body"):
					run2.failed += 1
					run2.state = IDLE
					_changed("site failed")
					_log("site %s came to nothing, try %d" % [run2.st["id"], run2.failed])
					continue
				run2.failed = 0
				run2.did += 1
				run2.state = COMMITTING
				(run2.out["body"] as StaticBody3D).collision_layer = 0      # not a wall before it is seen (_step_site_commit)
				_changed("site built")
				for up: Array in run2.out.get("uploads", []):
					_misc_steps.append(_step_site_upload.bind(run2, up))
				var faces: PackedVector3Array = run2.out["faces"]
				for k4 in range(0, faces.size(), RegionSites.SHAPE_TRIS * 3):
					_misc_steps.append(_step_site_shape.bind(run2, k4))
				var places: Array = run2.out.get("places", [])
				for k5 in places.size():
					_misc_steps.append(_step_site_set_down.bind(run2, k5))
				_misc_steps.append(_step_site_place.bind(run2, 0))
				_misc_steps.append(_step_site_commit.bind(run2))
			else:
				working += 1
			continue
		if run2.state != IDLE or run2.block.state != LIVE or not run2.block.ground_live or run2.failed >= TRIES:
			continue
		var ready := true
		for key3: String in run2.keys:
			ready = ready and int(_key_state.get(key3, 0)) == 3
		if not ready:
			continue
		var d2 := _site_need(run2, focus, first)
		if d2 < best_d:
			best = run2
			best_d = d2
	if best != null and working < (site_jobs if not _short or best_d < 0.0 else mini(site_jobs, 1)):
		best.state = WORKING
		best.gen = best.block.gen
		var mat := overworld.material() if visuals else null
		var glow := overworld.glow_material() if visuals else null
		_changed("site begun")
		best.task = _start(WorkerThreadPool.add_task(_site_task.bind(best, mat, glow), best_d < 0.0, "region site"))   # ahead of the pool's scenery when someone waits


func _want_sites(focus: Array[Vector3]) -> void:
	if site_runs.is_empty():
		return
	var first := _first
	for k in range(_grow.size() - 1, -1, -1):
		var gj: Array = _grow[k]
		if not _look or not _done(gj[0]):
			continue
		WorkerThreadPool.wait_for_task_completion(gj[0])
		_grow.remove_at(k)
		var key: String = gj[1]
		_key_state[key] = 2
		_key_did[key] = int(_key_did.get(key, 0)) + 1
		_log("site prefab %s grown in %d ms" % [key, Time.get_ticks_msec() - int(_key_t0.get(key, Time.get_ticks_msec()))])
		if visuals:
			for si: int in sites_kit.surface_count(key):
				_misc_steps.append(_step_site_read.bind(key, si))
		_misc_steps.append(_step_key_ready.bind(key))
	var want_at := _want_at
	var want := _wanted_keys(focus, first)
	var fresh := _want_at != want_at               # ten times a second
	var most := maxi(growers, held_growers) if _all_held else 1 if _short else growers      # the ground first, then the houses
	if _grow.size() < most and (_look or fresh):
		var ks := want.keys().filter(func(k0: String) -> bool: return not _key_state.has(k0))
		ks.sort_custom(func(a: String, b: String) -> bool: return want[a] < want[b] if want[a] != want[b] else a < b)
		for key2: String in ks:
			if _grow.size() >= (mini(most, riding_growers) if float(want[key2]) > load_m + HOLD_MORE_M and _rides() else most):
				break
			_key_state[key2] = 1
			if float(want[key2]) >= FAR_NEED:
				_far_only[key2] = true
			_key_t0[key2] = Time.get_ticks_msec()
			_grow.append([_start(WorkerThreadPool.add_task(_grow_task.bind(_key_part[key2] as Dictionary), true, "region site prefab")), key2])
			if not fresh:
				_changed("house begun")
	_let_go_of_keys(want)
	if _look:
		_start_sites(focus, first)
	if visuals:
		_want_far_sites()
		_store_next()
	if _pack_task >= 0 and WorkerThreadPool.is_task_completed(_pack_task):
		WorkerThreadPool.wait_for_task_completion(_pack_task)
		_pack_task = -1
	if _pack_task < 0 and Time.get_ticks_msec() - _packed_at > PACK_EVERY_MS:
		_packed_at = Time.get_ticks_msec()
		_pack_task = WorkerThreadPool.add_task(sites_kit.pack_idle.bind(PACK_IDLE_MS), false, "region pack surfaces")


## Grown houses go to disk one at a time on a low-priority worker, and the cache is held to its size after the last.
func _store_next() -> void:
	if _store_task >= 0:
		if not WorkerThreadPool.is_task_completed(_store_task):
			return
		WorkerThreadPool.wait_for_task_completion(_store_task)
		_store_task = -1
	if _to_store.is_empty():
		for prop: Dictionary in sites_kit.props_to_store():
			var pk := RegionSites.part_key(prop)
			_key_part[pk] = prop
			_to_store.append(pk)
	if _to_store.is_empty():
		return
	var part: Dictionary = _key_part[_to_store.pop_front()]
	var last := _to_store.is_empty()
	_store_task = WorkerThreadPool.add_task(func() -> void:
		sites_kit.store_finished(part)
		if last:
			RegionSites.CraftJob.prune(), false, "region store finished prefab")


## The block's roadside (RegionRoadside.build_block): its merged props and labels under the root (shown with the
## block's other children), its body added in the block's commit (_plan_commit).
func _roadside(b: Block, root: Node3D) -> void:
	if not is_instance_valid(roadside):
		return
	var f := b.page.field
	var res := roadside.build_block(b.rect, func(x: float, z: float) -> float: return f.surface_at(x, z), visuals,
		overworld.material() if visuals else null, overworld.glow_material() if visuals else null)
	if res.is_empty():
		return
	root.add_child(res["node"] as Node3D)
	b.out["roadside_body"] = res["body"]


## How much a site is needed now: -1 when its block holds an arrival, else the distance from its footprint to the
## nearest focus point.
func _site_need(run: SiteRun, focus: Array[Vector3], first: Array[Vector3]) -> float:
	if not first.is_empty() and _distance(run.block.rect, first) <= HELD_REACH_M:
		return -1.0
	return _soon(run.rect) if not _toward.is_empty() else _distance(run.rect, focus)


## Somebody is on his way (faster than a stroll), unless talking, reading or holding a card open.
func _rides() -> bool:
	if modal_fn.is_valid() and bool(modal_fn.call()):
		return false
	return _pace.any(func(v: Vector2) -> bool: return v.length_squared() > 4.0)


func _grow_task(part: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	sites_kit.prefab(part)
	_slowed(t0)


func _slowed(t0: int) -> void:
	if slow_x > 1.0:
		OS.delay_usec(int(float(Time.get_ticks_usec() - t0) * (slow_x - 1.0)))


## A site's craft, on a worker: its prefabs are grown (and read) already, so this never waits on a growth.
func _site_task(run: SiteRun, mat: Material, glow: Material) -> void:
	var t0 := Time.get_ticks_usec()
	var ups: Array = []
	var out := sites_kit.build(run.st, visuals, mat, glow, merge_sites, ups)
	out["uploads"] = ups
	# Its parts go into the tree a few a step under its node, hidden (_step_site_place), and show in the commit step.
	var node: Node3D = out["node"]
	var kids := node.get_children()
	for k in kids:
		node.remove_child(k)
	node.visible = false
	out["kids"] = kids
	_slowed(t0)
	run.out = out


func _step_key_ready(key: String) -> void:
	_key_state[key] = 3
	_key_did[key] = int(_key_did.get(key, 0)) + 1
	_changed("house ready")
	sites_kit.mark_key_ready(key, not visuals)
	if visuals and not sites_kit.from_disk(key):
		_to_store.append(key)


## One step, after its shapes: the site's node under its block's root, its body, its fence gone and its stand-in
## folded away, all in the same frame. A block let go (or asked for again) since the task began drops the result.
func _step_site_upload(run: SiteRun, up: Array) -> void:
	if run.block.state == LIVE and run.block.gen == run.gen and not run.out.is_empty():
		_step_upload(up)


## One step: SHAPE_TRIS of the site's collision triangles as a shape on its body. The body enters the space empty
## with the first of them and takes each shape as it comes (adding a body of hundreds of shapes in one step put
## every shape into the broadphase at once); nobody feels it until the commit, and the body
## is the block's from then on (freed with it).
func _step_site_shape(run: SiteRun, from: int) -> void:
	if run.block.state != LIVE or run.block.gen != run.gen or run.out.is_empty():
		return
	var t := Time.get_ticks_usec()
	var body: StaticBody3D = run.out["body"]
	if body.get_parent() == null:
		add_child(body)
		run.block.bodies.append(body)
	RegionSites.add_shape(body, run.out["faces"], from)
	_note("site_shape_us", Time.get_ticks_usec() - t)


## One step: a repeated house's shared collision (RegionSites.grow_shape makes a shape a step, once a prefab), then set down
## where this plot stands.
func _step_site_set_down(run: SiteRun, at: int, from := 0) -> void:
	if run.block.state != LIVE or run.block.gen != run.gen or run.out.is_empty():
		return
	var t := Time.get_ticks_usec()
	var pl: Array = (run.out["places"] as Array)[at]
	if not sites_kit.grow_shape(String(pl[0])):
		_misc_steps.push_front(_step_site_set_down.bind(run, at, from))
		return
	var body: StaticBody3D = run.out["body"]
	if body.get_parent() == null:
		add_child(body)
		run.block.bodies.append(body)
	var next := sites_kit.set_down(body, String(pl[0]), pl[1], from)
	if next >= 0:
		_misc_steps.push_front(_step_site_set_down.bind(run, at, next))
	_note("site_set_down_us", Time.get_ticks_usec() - t)


## The site's node under its block's root, hidden, then its parts from `from` on for at most PIECE_US a step (the
## rest in a step of its own, next): a part's rendering instance is made as it enters the tree.
func _step_site_place(run: SiteRun, from: int) -> void:
	var b := run.block
	if b.state != LIVE or b.gen != run.gen or b.root == null or run.out.is_empty():
		return
	var node: Node3D = run.out["node"]
	if node.get_parent() == null:
		b.root.add_child(node)
	var kids: Array = run.out["kids"]
	var t0 := Time.get_ticks_usec()
	var k := from
	while k < kids.size():
		node.add_child(kids[k] as Node)
		k += 1
		if Time.get_ticks_usec() - t0 > PIECE_US:
			break
	if k < kids.size():
		_misc_steps.push_front(_step_site_place.bind(run, k))


func _step_site_commit(run: SiteRun) -> void:
	var b := run.block
	if b.state != LIVE or b.gen != run.gen or b.root == null:
		_drop_site_out(run)
		run.state = IDLE
		_changed("site dropped")
		return
	if _shy_of(run) or _shut_in(run):
		_late_steps.append([_step_site_commit.bind(run), run])
		return
	var t := Time.get_ticks_usec()
	(run.out["node"] as Node3D).visible = true
	var t_node := Time.get_ticks_usec() - t
	var body: StaticBody3D = run.out["body"]
	if body.get_parent() == null:              # a site with no collision faces
		add_child(body)
		b.bodies.append(body)
	body.collision_layer = 1
	_note("site_step_parts_us", [t_node, Time.get_ticks_usec() - t - t_node])
	if run.fence != null:
		run.fence.free()
		run.fence = null
		run.boxed.clear()
	run.shut_t = 0
	run.state = LIVE
	if far_shadows:
		var n0 := b.casters.size()
		for gi: Node in (run.out["node"] as Node3D).find_children("*", "GeometryInstance3D", true, false):
			_add_caster(b, gi as GeometryInstance3D, (gi as GeometryInstance3D).global_transform * (gi as GeometryInstance3D).get_aabb())
		_casters.append_array(b.casters.slice(n0))
	_apply_site_mask(b.page.id)
	_note("site_step_us", Time.get_ticks_usec() - t)
	_note("site_ms", run.out["ms"])
	_note("site_draws", int(run.out["draws"]) if bool(run.out["merged"]) else -int(run.out["draws"]))
	run.out = {}


func _drop_site_out(run: SiteRun) -> void:
	for kid: Variant in run.out.get("kids", []):                 # untyped: what a load has freed already may not be assigned to a Node
		if is_instance_valid(kid) and (kid as Node).get_parent() == null:
			(kid as Node).free()
	for nk: String in ["node", "body"]:
		var n: Variant = run.out.get(nk)
		if is_instance_valid(n) and (n as Node).get_parent() == null:
			(n as Node).free()
	run.out = {}


## The houses still to come that bar the way, and no more than those: each building's own ground, never a road, a street or a gate,
## only while a body is near, only where its silhouette is seen to stand, and never round a body that is there already. (It was one
## box over the whole quarter, 74 x 55 m and unseen, and it lay across the road: a rider stood before nothing for half a minute.)
func _house_fences() -> void:
	if one_fence:
		for run0 in site_runs:
			if run0.fence == null and run0.state != LIVE and run0.block.ground_live:
				run0.fence = _box(Vector3(run0.rect.get_center().x, float(run0.st["y"]), run0.rect.get_center().y), Vector3(run0.rect.size.x, FENCE_H, run0.rect.size.y), "SiteFence")
		return
	if not bodies_fn.is_valid() or Engine.get_process_frames() % 4 != 0:
		return
	var bodies: Array[Vector3] = bodies_fn.call()
	for run in site_runs:
		if run.state == LIVE:
			continue
		if not run.block.ground_live or _distance(run.rect, bodies) > HOUSE_FENCE_M:
			if run.fence != null:
				run.fence.queue_free()
				run.fence = null
				run.boxed.clear()
			continue
		if visuals and not far_sites.has(run.block.page.id):
			continue
		_know_own(run)
		for k in run.own.size():
			if run.boxed.has(k):
				continue
			var d := _distance(run.own[k], bodies)
			if d > HOUSE_FENCE_M or d < NOSE_M or _way_through(run, k):
				continue
			var c := run.own[k].get_center()
			var size := Vector3(run.own[k].size.x, FENCE_H, run.own[k].size.y)
			run.boxed[k] = true
			if run.fence == null:
				run.fence = _box(Vector3(c.x, float(run.st["y"]), c.y), size, "SiteFence")
			else:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = size
				cs.shape = bs
				cs.position = Vector3(c.x, float(run.st["y"]), c.y) - run.fence.position
				run.fence.add_child(cs)


func _know_own(run: SiteRun) -> void:
	if not run.own_way.is_empty():
		return
	run.own = RegionSites.own_ground(run.st)
	run.own_way.resize(maxi(run.own.size(), 1))
	run.own_way.fill(-1)
	for w: Array in _town_ways:
		if (w[0] as Rect2).intersects(run.rect):
			run.ways.append([w[1], w[2]])
	for sg: Dictionary in design._road_segments:
		var hw := float(sg["hw"])
		if Rect2(sg["a"] as Vector2, Vector2.ZERO).expand(sg["b"] as Vector2).grow(hw).intersects(run.rect):
			run.ways.append([PackedVector2Array([sg["a"], sg["b"]]), hw])


## Whether a road, a street or a gate's way goes through a building's own ground.
func _way_through(run: SiteRun, k: int) -> bool:
	if run.own_way[k] < 0:
		run.own_way[k] = 0
		for w: Array in run.ways:
			var pts: PackedVector2Array = w[0]
			for i in range(1, pts.size()):
				if SettlementCity.rect_seg_dist(run.own[k], pts[i - 1], pts[i]) < float(w[1]):
					run.own_way[k] = 1
					break
			if run.own_way[k] == 1:
				break
	return run.own_way[k] == 1


## Whether a body stands where a building of the site would come round it: the site waits until he is out. Where a way goes through
## a building, and at the places whose buildings' ground is not known, a passer-by is waited for, but not one who stays.
func _shut_in(run: SiteRun) -> bool:
	if not bodies_fn.is_valid() or one_fence:
		return false
	var bodies: Array[Vector3] = bodies_fn.call()
	if _distance(run.rect, bodies) > 1.0:
		run.shut_t = 0
		return false
	_know_own(run)
	var passing := false
	for p in bodies:
		var at := Vector2(p.x, p.z)
		for k in run.own.size():
			if run.own[k].grow(0.5).has_point(at):
				if not _way_through(run, k):
					return true
				passing = true
		if run.own.is_empty():
			for part: Dictionary in run.st["parts"]:
				passing = passing or (String(part["kind"]) == "structure" and (part["pos"] as Vector2).distance_to(at) < 3.0)
	if not passing:
		run.shut_t = 0
		return false
	if run.shut_t == 0:
		run.shut_t = Time.get_ticks_msec()
	return Time.get_ticks_msec() - run.shut_t < SHUT_MS


func _step_site_read(key: String, si: int) -> void:
	var t := Time.get_ticks_usec()
	sites_kit.read_surface(key, si)
	_note("site_read_us", Time.get_ticks_usec() - t)


## A page's far stand-ins of its sites, on a worker: one mesh for all of them (1 draw call a page, none while every
## site of the page is live), and one MultiMesh of chimney smoke for the page (VoxelOverworld._build_smoke's puffs).
func _far_sites_task(p: Vector2i, fars: Array, bidx: PackedInt32Array, mat: ShaderMaterial, smoke_mat: ShaderMaterial, slot: Dictionary) -> void:
	var t0 := Time.get_ticks_usec()
	var arrays := RegionSites.far_page(fars, bidx)
	slot["verts"] = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	if int(slot["verts"]) > 0:
		var mi := _mesh_node(arrays, mat, "FarSites_%d_%d" % [p.x, p.y], Vector3.ZERO)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		slot["node"] = mi
	var tops: Array[Vector3] = []
	for f: Dictionary in fars:
		for at: Vector3 in f["tops"]:
			tops.append(at)
	if not tops.is_empty():
		slot["smoke"] = site_smoke_node(tops, smoke_mat, "SiteSmoke_%d_%d" % [p.x, p.y])
	slot["ms"] = (Time.get_ticks_usec() - t0) / 1000.0


## Chimney smoke as Belorgard makes it (VoxelOverworld._build_smoke: PUFFS soft cards a chimney that the smoke shader
## lifts, drifts and thins, drawn to 260 m, no shadows), its buffer written whole so a worker can make it.
static func site_smoke_node(tops: Array[Vector3], mat: ShaderMaterial, node_name: String) -> MultiMeshInstance3D:
	const PUFFS := 26
	var quad := QuadMesh.new()
	quad.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = tops.size() * PUFFS
	var centre := Vector3.ZERO
	for c: Vector3 in tops:
		centre += c
	centre /= float(tops.size())
	var buf := PackedFloat32Array()
	buf.resize(mm.instance_count * 16)
	for ci in tops.size():
		var o := tops[ci] - centre
		for k in PUFFS:
			var i := (ci * PUFFS + k) * 16
			buf[i] = 1.0
			buf[i + 3] = o.x
			buf[i + 5] = 1.0
			buf[i + 7] = o.y
			buf[i + 10] = 1.0
			buf[i + 11] = o.z
			buf[i + 12] = float(k) / float(PUFFS) + VoxelOverworld._h2(ci, k, 5) * 0.03
			buf[i + 13] = 0.8 + 0.4 * VoxelOverworld._h2(ci, k, 9)
			buf[i + 14] = VoxelOverworld._h2(ci, k, 13)
			buf[i + 15] = VoxelOverworld._h2(k, ci, 17)
	mm.buffer = buf
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.visibility_range_end = 260.0
	mmi.multimesh = mm
	mmi.position = centre
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lo := Vector3.INF
	var hi := -Vector3.INF
	for c2: Vector3 in tops:
		lo = lo.min(c2 - centre)
		hi = hi.max(c2 - centre)
	mmi.custom_aabb = AABB(lo - Vector3(20, 2, 20), hi - lo + Vector3(40, 40, 40))
	return mmi


## The page's live sites fold their stand-ins away (far_site.gdshader, one bit a site); with every site of the page
## live the stand-in is hidden (no draw call). Called in the step that commits a site and in the step that frees its
## block, so a live site and its stand-in are never drawn in the same frame, nor is neither. Depends on what is live,
## not on any camera.
func _apply_site_mask(p: Vector2i) -> void:
	var mi: MeshInstance3D = far_sites.get(p)
	if mi == null:
		return
	var t := Time.get_ticks_usec()
	var mask := PackedInt32Array([0, 0, 0, 0])
	var all_live := true
	for run in site_runs:
		if run.block.page.id != p:
			continue
		if run.state == LIVE:
			mask[run.slot >> 5] |= 1 << (run.slot & 31)
		else:
			all_live = false
	(mi.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter(&"live_mask", mask)
	mi.visible = not all_live
	_note("site_mask_us", Time.get_ticks_usec() - t)


## A page's sites whose prefabs are all ready: its stand-ins and chimney smoke are built on a worker at low priority.
func _want_far_sites() -> void:
	# 1. What the disk has: one site after another on a low-priority worker, the nearest first.
	if _far_look != null:
		if WorkerThreadPool.is_task_completed(_far_look_task):
			WorkerThreadPool.wait_for_task_completion(_far_look_task)
			var got: Dictionary = _far_look.far
			_far_look.far_state = FAR_FOUND
			if not got.has("arrays"):
				_far_look.far = {}
			_far_look = null
			_far_due = true
	if not _far_due and not look_always:           # nothing came home since the last time: every loop below would end as it did
		if _far_run != null:
			_far_step()
			_far_due = _far_run == null
		return
	_far_due = false
	if _far_look == null:
		for run in _by_need:
			if run.far_state == FAR_NONE:
				run.far_state = FAR_LOOKING
				_far_look = run
				_far_look_task = WorkerThreadPool.add_task(func() -> void: run.far = sites_kit.far_find(run.st); run.missing = run.far["missing"], false, "region far look")
				break
	# 2. The nearest site whose silhouette or kinds are not on disk: grown kind by kind, each let go again once it is
	#    drawn into the silhouette and stored.
	if _far_run == null and _far_look == null:
		for run2 in _by_need:
			if run2.far_state == FAR_FOUND and (run2.far.is_empty() or not run2.missing.is_empty()):
				_far_run = run2
				_far_work = RegionSites.FarSite.new(run2.st) if run2.far.is_empty() else null
				_far_todo = _far_work.todo.duplicate() if _far_work != null else run2.missing
				run2.missing = []
				break
	if _far_run != null:
		_far_step()
		_far_due = _far_due or _far_run == null
	# 3. A page all of whose sites have theirs: one mesh.
	var by_page := {}
	for run3 in site_runs:
		var p := run3.block.page.id
		if _site_far_started.has(p):
			continue
		if not by_page.has(p):
			by_page[p] = []
		(by_page[p] as Array).append(run3)
	for p2: Vector2i in by_page:
		var fars: Array = []
		var slots := PackedInt32Array()
		for run4: SiteRun in by_page[p2]:
			if run4.far_state != FAR_LOOKING and not run4.far.is_empty():
				fars.append(run4.far if not run4.st.has("dress") else {"arrays": run4.far["arrays"], "tops": []})   # a dressed settlement brings its own smoke while live
				slots.append(run4.slot)
		if fars.size() < (by_page[p2] as Array).size():
			continue
		_site_far_started[p2] = true
		var mat := ShaderMaterial.new()
		mat.shader = load("res://world/region/far_site.gdshader")
		mat.set_shader_parameter(&"albedo_gain", VoxelOverworld.ALBEDO_GAIN)
		var smoke_mat := ShaderMaterial.new()
		smoke_mat.shader = load("res://world/grammar/voxel_smoke.gdshader")
		var slot := {}
		_site_far_jobs.append([WorkerThreadPool.add_task(_far_sites_task.bind(p2, fars, slots, mat, smoke_mat, slot), false, "region far sites"), slot, p2])
		for run5: SiteRun in by_page[p2]:
			run5.far = {"arrays": []}      # the page has it now


## The site being grown for its silhouette: one ready kind at a time into its columns, then the finished form to disk.
func _far_step() -> void:
	if _far_task >= 0:
		if not WorkerThreadPool.is_task_completed(_far_task):
			return
		WorkerThreadPool.wait_for_task_completion(_far_task)
		_far_task = -1
		if _far_key != "":
			_far_todo.erase(_far_key)
			_far_key = ""
		else:
			_far_run.far = _far_out["far"]
			_far_run = null
			_far_work = null
			return
	for key: String in _far_todo:
		if int(_key_state.get(key, 0)) == 3:
			_far_key = key
			var f := _far_work
			_far_task = WorkerThreadPool.add_task(func() -> void:
				if is_instance_valid(f):
					sites_kit.far_add(f, key), false, "region far kind")
			return
	if _far_todo.is_empty():
		if _far_work == null:
			_far_run = null
			return
		var f2 := _far_work
		_far_out = {}
		var out := _far_out
		_far_task = WorkerThreadPool.add_task(func() -> void:
			out["far"] = sites_kit.far_end(f2)
			sites_kit.far_store(f2.st, out["far"]), false, "region far end")


## The prefabs wanted now -> how much (less is sooner): those of the sites within HOLD_M (a block comes at load_m; the rest
## is the ride there) or of a live block whose site is still to come, then the next few of the silhouette at work. Nothing
## here grows with the number of sites in the country.
func _wanted_keys(focus: Array[Vector3], first: Array[Vector3]) -> Dictionary:
	var now := Time.get_ticks_msec()
	if now - _want_at < WANT_EVERY_MS and first.is_empty():
		return _want
	_want_at = now
	var need := {}
	var ds := {}
	for run in site_runs:
		var d := _site_need(run, focus, first)
		ds[run] = d
		if run.state == LIVE or (_distance(run.rect, focus) > load_m + HOLD_MORE_M and run.state == IDLE and run.block.state != LIVE and not hold_all):
			continue
		for key: String in run.keys:
			need[key] = minf(float(need.get(key, INF)), d)
	if ahead and _ground_whole and first.is_empty() and not hold_all:
		_want_ahead(need, ds)
	_by_need = site_runs.duplicate()
	var seen := _pages_in_view()
	if not seen.is_empty():                # first what he will see, then the rest by its distance
		for run4: SiteRun in ds:
			if not seen.has(run4.block.page.id):
				ds[run4] = float(ds[run4]) + 1.0e5
	_far_due = true
	_by_need.sort_custom(func(a: SiteRun, b: SiteRun) -> bool: return ds[a] < ds[b])
	if _to_store.size() < STORE_MOST:
		for k in mini(_far_todo.size(), (maxi(growers, held_growers) if _all_held else growers) + 1):
			if not need.has(_far_todo[k]):
				need[_far_todo[k]] = FAR_NEED + float(k)
	else:
		for key2: String in _far_todo:          # those grown already wait their turn, no new ones
			if _key_state.has(key2) and not need.has(key2):
				need[key2] = FAR_NEED
	_want = need
	return need


## Adds to `need` the next few kinds of the sites up to AHEAD_M beyond the hold, the nearest site's first, when nothing nearer is still to
## grow. A kind that is on disk is done with; without visuals nothing is kept on disk, and a kind (its shape alone) stays while it is ahead.
func _want_ahead(need: Dictionary, ds: Dictionary) -> void:
	for key: String in need:
		if int(_key_state.get(key, 0)) < 2:
			return
	if _to_store.size() >= STORE_MOST or (_focus.size() == 1 and _focus[0].distance_to(_ahead_whole) < AHEAD_AGAIN_M):
		return
	var t0 := Time.get_ticks_usec()
	_ahead_whole = Vector3.INF
	var whole := true
	var far_m := load_m + HOLD_MORE_M + AHEAD_M
	var runs: Array = ds.keys().filter(func(r: SiteRun) -> bool: return r.state == IDLE and float(ds[r]) <= far_m)
	runs.sort_custom(func(a: SiteRun, b: SiteRun) -> bool: return float(ds[a]) < float(ds[b]) if ds[a] != ds[b] else a.st["pos"] < b.st["pos"])
	var more := growers + 1
	var now := Time.get_ticks_msec()
	for run: SiteRun in runs:
		for key2: String in run.keys:
			if need.has(key2) or (_ahead_done.has(key2) and now - int(_ahead_done[key2]) < AHEAD_KEEP_MS):
				continue
			var ready := int(_key_state.get(key2, 0)) == 3
			if ready and visuals and sites_kit.stored(key2) and not key2 in _to_store:
				_ahead_done[key2] = now
				continue
			whole = false
			if not ready:
				if more <= 0:
					_note_step("_want_ahead", Time.get_ticks_usec() - t0)
					return
				more -= 1
			need[key2] = float(ds[run])
	if whole and _focus.size() == 1:
		_ahead_whole = _focus[0]
	_note_step("_want_ahead", Time.get_ticks_usec() - t0)


## Prefabs nobody has wanted for a while go, once they are on disk (RegionSites.forget): at once those grown only for a
## silhouette, the others keep_ms after a site last asked.
func _let_go_of_keys(want: Dictionary) -> void:
	if hold_all or Time.get_ticks_msec() - _let_go_at < 500:
		return
	_let_go_at = Time.get_ticks_msec()
	sites_kit.forget_idle_props(keep_ms)
	for key0: String in want:
		if float(want[key0]) < FAR_NEED:
			_far_only.erase(key0)
	for key: String in _key_state.keys():
		if int(_key_state[key]) != 3 or want.has(key) or key in _to_store or key == _far_key or not sites_kit.stored(key):
			continue
		if _far_only.has(key) or sites_kit.idle_ms(key) > keep_ms:
			sites_kit.forget(key)
			_key_state.erase(key)
			_far_only.erase(key)
			_look_again = true


## True when every page with sites has its stand-ins in the tree (visuals off: always).
func far_sites_ready() -> bool:
	if not visuals:
		return true
	for run in site_runs:
		if not _site_far_started.has(run.block.page.id):
			return false
	return _site_far_jobs.is_empty() and _site_far_pending == 0


## True when every prefab the sites need has grown (and been read back, with visuals).
func site_prefabs_ready() -> bool:
	for run in site_runs:
		if run.state == LIVE or (not hold_all and run.block.state != LIVE and _site_need(run, focus_fn.call() if focus_fn.is_valid() else ([] as Array[Vector3]), [] as Array[Vector3]) > load_m + HOLD_MORE_M):
			continue
		for key: String in run.keys:
			if int(_key_state.get(key, 0)) != 3:
				return false
	return true


## Whether one who looks out as `v` says (view_fn) sees `run`: it lies before him, and no hill of the plan stands between.
func _in_view(run: SiteRun, v: Array) -> bool:
	if v.is_empty():
		return true
	var eye: Vector3 = v[0]
	var at := Vector2(eye.x, eye.z)
	if run.rect.has_point(at):
		return true
	var dir: Vector3 = v[1]
	var ahead := Vector2(dir.x, dir.z)
	var c := run.rect.get_center()
	var ends := PackedVector2Array([c, run.rect.position, run.rect.end, Vector2(run.rect.position.x, run.rect.end.y), Vector2(run.rect.end.x, run.rect.position.y)])
	if ahead.length_squared() > 0.25:      # looking steeply up or down his screen reaches far round
		var least := cos(minf(PI, float(v[2]) + GLANCE))
		ahead = ahead.normalized()
		var before := false
		for q in ends:
			before = before or (q - at).normalized().dot(ahead) >= least
		if not before:
			return false
	if _open_eye.distance_squared_to(eye) > 4.0:
		_open_eye = eye
		_open_from.clear()
	if not _open_from.has(run):
		_open_from[run] = _open_to(eye, run.rect)
	return _open_from[run]


## Whether a roof anywhere in `r` can be seen from `from` over the plan's land: a line to every VIEW_CELL_M of it, for a place
## often shows in a gap between two hills that its middle and its corners lie behind.
func _open_to(from: Vector3, r: Rect2) -> bool:
	var nx := maxi(1, ceili(r.size.x / VIEW_CELL_M))
	var nz := maxi(1, ceili(r.size.y / VIEW_CELL_M))
	for j in nz + 1:
		for i in nx + 1:
			var x := r.position.x + r.size.x * float(i) / float(nx)
			var z := r.position.y + r.size.y * float(j) / float(nz)
			if _line_open(from, Vector3(x, design.design_height(x, z) + VIEW_TOP_M, z)):
				return true
	return false


func _line_open(from: Vector3, to: Vector3) -> bool:
	var n := int(Vector2(to.x - from.x, to.z - from.z).length() / VIEW_STEP_M)
	for k in range(1, n):
		var q := from.lerp(to, float(k) / float(n))
		if design.design_height(q.x, q.z) > q.y:
			return false
	return true


## The player's view, where it is that of one at `p`: his camera may not have come after him yet, and then he may look anywhere.
func _view_at(p: Vector3) -> Array:
	var v: Array = view_fn.call() if view_fn.is_valid() else []
	return v if not v.is_empty() and (v[0] as Vector3).distance_squared_to(p) < 900.0 else []


## The pages whose silhouettes a held arrival waits for: those of a site he will see and that does not stand yet.
func _pages_in_view() -> Dictionary:
	var out := {}
	for p in _first:
		var v := _view_at(p)
		var here: Array[Vector3] = [p]
		for run in site_runs:
			if run.state != LIVE and not out.has(run.block.page.id) and _distance(run.rect, here) <= load_m and _in_view(run, v):
				out[run.block.page.id] = true
	return out


## Whether `run` must not come to stand now: an arrival did not wait for it, and he has turned to where it will be. It comes as
## he looks elsewhere, or when he is so near that it has to stand (HOUSES_WHOLE_M).
func _must_not_pop(run: SiteRun, v: Array) -> bool:
	if v.is_empty() or run.state == LIVE or not _late.has(run.block.page.id):
		return false
	var d := _distance(run.rect, [v[0]] as Array[Vector3])
	return d > HOUSES_WHOLE_M and d <= load_m and _in_view(run, v)


func _shy_of(what: Variant) -> bool:
	if not shy or _late.is_empty() or not _first.is_empty() or not view_fn.is_valid():
		return false
	var v: Array = view_fn.call()
	if what is SiteRun:
		return not far_sites.has((what as SiteRun).block.page.id) and _must_not_pop(what as SiteRun, v)
	for run in site_runs:
		if run.block.page.id == what and _must_not_pop(run, v):
			return true
	return false


## What waited until he looked elsewhere, and may come now.
func _late_ones() -> void:
	for k in _late_steps.size():
		var what: Variant = _late_steps[k][1]
		if not _shy_of(what) and not (what is SiteRun and _shut_in(what as SiteRun)):
			_misc_steps.append(_late_steps[k][0])
			_late_steps.remove_at(k)
			return


## True when what stands of the places round `p` is whole for one who looks about there: every site within HOUSES_WHOLE_M
## live, every other he will see, as far as blocks reach, live or a silhouette. An arrival is held, and the card stays up, until
## then. What lies behind him or a hill comes after, while he does not look there (_late).
func houses_stand(p: Vector3) -> bool:
	if not visuals:
		return true
	var here: Array[Vector3] = [p]
	var v := _view_at(p)
	var after := {}
	for run in site_runs:
		if run.state == LIVE:
			continue
		var d := _distance(run.rect, here)
		if d <= HOUSES_WHOLE_M:
			return false
		if d <= load_m and not far_sites.has(run.block.page.id):
			if _in_view(run, v):
				return false
			after[run.block.page.id] = true
	_late.merge(after)
	return true


## What an arrival at `p` still waits for, for the card's words: {name (of the nearest place still to come, "" where it has
## none), near (it must stand whole; else its silhouette is still to come), done, of (its houses, by kind)}; {} once houses_stand.
func houses_to_come(p: Vector3) -> Dictionary:
	if houses_stand(p):
		return {}
	var here: Array[Vector3] = [p]
	var best: SiteRun = null
	var best_d := INF
	var v := _view_at(p)
	for run in site_runs:
		var d := _distance(run.rect, here)
		if d < best_d and run.state != LIVE and (d <= HOUSES_WHOLE_M or (not far_sites.has(run.block.page.id) and _in_view(run, v))):
			best = run
			best_d = d
	if best == null:
		return {}
	var shown := ""
	for rec: Dictionary in design.settlement_recs:
		if String(rec["hamlet_id"]) == String(best.st.get("settlement", "-")):
			shown = String(rec["name"])
	var done := 0
	for key: String in best.keys:
		done += 1 if int(_key_state.get(key, 0)) == 3 else 0
	return {"name": shown, "near": best_d <= HOUSES_WHOLE_M, "done": done, "of": best.keys.size()}


## Each site to the block that holds its centre.
func _assign_sites() -> void:
	for st: Dictionary in design.sites:
		var p: Vector2 = st["pos"]
		var b := block_at(p.x, p.y)
		if b != null:
			b.sites.append(st)
			var run := SiteRun.new()
			run.st = st
			run.block = b
			run.slot = mini(site_runs.filter(func(r: SiteRun) -> bool: return r.block.page == b.page).size(), 127)
			var rr := Rect2(st["pos"] as Vector2, Vector2.ZERO)
			for kr: Rect2 in st["keep_rects"]:
				rr = rr.merge(kr)
			run.rect = rr.grow(1.0)
			for part: Dictionary in st["parts"]:
				var key := RegionSites.part_key(part)
				if not key in run.keys:
					run.keys.append(key)
				if not _key_part.has(key):
					_key_part[key] = part.duplicate(true)
			b.runs.append(run)
			site_runs.append(run)


func _field_dict(f: RegionPageField) -> Dictionary:
	var d := f.kernel_dict()
	d["lip"] = f.lip
	return d


func _mesh_node(arrays: Array, mat: Material, node_name: String, origin: Vector3, ups: Variant = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	pend_mesh(mi, [[arrays, mat]], ups)
	mi.position = origin
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _ground_meshes(b: Block, f: RegionPageField, tiles: Array[int], root: Node3D, ups: Array) -> void:
	var mat: Material = _page_mat if is_instance_valid(_page_mat) else overworld.terrain_material()
	var flat := PackedInt32Array()
	var batch := Kit.Batch.new()
	var steep := false
	for t in tiles:
		var arrays: Array
		var lo := INF
		var hi := -INF
		if is_instance_valid(f.native):
			var res: Array = f.native.call(&"mesh_tiles", _field_dict(f), _tables, PackedInt32Array([t]))
			arrays = res[0]
			lo = res[1]
			hi = res[2]
		else:
			arrays = M.build_tile(f, t)
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			for k in range(0, v.size(), 7):
				lo = minf(lo, v[k].y)
				hi = maxf(hi, v[k].y)
		if hi - lo > RELIEF_M and not one_ground:
			var mi := _mesh_node(arrays, mat, "Tile_%d" % t, Vector3.ZERO, ups)
			root.add_child(mi)
			b.relief.append({"mi": mi, "half": F.TILE_M * 0.5, "centre": Vector3(f.x0 + (float(t % F.TILES) + 0.5) * F.TILE_M, 0.0, f.z0 + (float(t / F.TILES) + 0.5) * F.TILE_M)})
		elif is_instance_valid(f.native):
			if hi - lo > RELIEF_M:
				steep = true
			flat.append(t)
		else:
			if hi - lo > RELIEF_M:
				steep = true
			batch.add_arrays(arrays, Transform3D.IDENTITY)
	var gm: MeshInstance3D = null
	if not flat.is_empty():
		var res2: Array = f.native.call(&"mesh_tiles", _field_dict(f), _tables, flat)
		gm = MeshInstance3D.new()
		gm.name = "Ground"
		pend_mesh(gm, [_packed(res2[0] as Array, mat, b.rect, float(res2[1]), float(res2[2]))], ups)
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gm)
	elif not batch.is_empty():
		gm = MeshInstance3D.new()
		gm.name = "Ground"
		pend_mesh(gm, batch_surfaces(batch, mat, mat), ups)
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(gm)
	# one_ground: the steep tiles are in the block's one mesh, drawn in one call wherever it is seen. Their shadows
	# came from their own meshes within RELIEF_SHADOW_M of a player; now the block's ground casts as a whole there
	# (its flat tiles too: their steps are a quarter metre, and a steep tile's own flats cast already).
	if steep and is_instance_valid(gm):
		b.relief.append({"mi": gm, "half": RegionGrid.BLOCK_M * 0.5, "centre": Vector3(b.rect.get_center().x, 0.0, b.rect.get_center().y)})


const PACK_M := 65535.0 / 256.0        # a packed ground's box: 16-bit positions in it are exactly 1/256 m apart


## A block's ground in the renderer's packed format (8 bytes a position, 4 a UV: a third less memory, and ground is most of
## what the country holds). The packed positions are steps of the mesh's own box: two corners stretch it to PACK_M from a
## whole metre, so every cell (0.25 m) stays exactly where it was and two blocks still meet without a crack.
## [arrays, material, false, the box it is culled by].
static func _packed(a: Array, mat: Material, rect: Rect2, lo: float, hi: float) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if v.is_empty() or hi - lo > PACK_M - 2.0:
		return [a, mat]
	var org := Vector3(floorf(rect.position.x), floorf(lo) - 1.0, floorf(rect.position.y))
	var n := v.size()
	var nr: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for p: Vector3 in [org, org + Vector3.ONE * PACK_M]:
		v.append(p)
		nr.append(Vector3.UP)
		c.append(Color.WHITE)
		uv.append(Vector2.ZERO)
	ix.append(n)
	ix.append(n + 1)
	ix.append(n)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = ix
	return [a, mat, false, AABB(Vector3(rect.position.x, lo, rect.position.y), Vector3(rect.size.x, maxf(hi - lo, 0.1), rect.size.y))]


func _water_mesh(f: RegionPageField, tiles: Array[int], root: Node3D, ups: Array) -> void:
	var batch := Kit.Batch.new()
	for t in tiles:
		var a := Water.tile(f, t, water_flow)
		if not a.is_empty():
			batch.add_arrays(a, Transform3D.IDENTITY)
	if batch.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "Water"
	var wm := _water_mat
	pend_mesh(mi, batch_surfaces(batch, wm, wm), ups)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


## The plan's bridges whose middle lies in this block: planks on stone piers, railed (RegionBridge). The road's bed
## meets the deck at both abutments and the river runs under it (the terrain is never raised across the channel).
## Its collision is a box for the deck and one a rail (_step_deck_body).
func _bridge_decks(b: Block, root: Node3D) -> void:
	for bg: Dictionary in _decks_of(b):
		var p: Vector2 = bg["pos"]
		var d: Vector2 = bg["dir"]
		var hl := float(bg["half_len"])
		var hw := float(bg["half_width"])
		var top := float(bg["deck_y"])
		var node := Node3D.new()
		node.name = "Bridge_%s" % String(bg["id"])
		node.transform = Transform3D(Basis(Vector3(d.x, 0.0, d.y), Vector3.UP, Vector3(-d.y, 0.0, d.x)), Vector3(p.x, top + 0.03, p.y))            # over the road's cells, which run on under the planks
		var parts := RegionBridge.jetty(String(bg["id"]), hl, hw, top - float(bg["water_y"]), float(bg["deep"])) if bg.has("jetty") else RegionBridge.parts(String(bg["id"]), hl, hw, top - float(bg["water_y"]) + 2.5)
		if merge_bridges:
			var mi2 := MeshInstance3D.new()
			mi2.name = "Deck"
			mi2.mesh = bridge_mesh(parts)
			mi2.material_override = _bridge_material()
			node.add_child(mi2)
			_add_caster(b, mi2, node.transform * mi2.mesh.get_aabb())
		for part: Array in ([] if merge_bridges else parts):
			var bm := BoxMesh.new()
			bm.size = part[1]
			var mi := MeshInstance3D.new()
			mi.mesh = bm
			mi.transform = Transform3D(part[3] if part.size() > 3 else Basis.IDENTITY, part[0] as Vector3)
			var sm := StandardMaterial3D.new()
			sm.albedo_color = part[2]
			sm.roughness = 0.9
			mi.material_override = sm
			node.add_child(mi)
			_add_caster(b, mi, node.transform * (Transform3D(Basis.IDENTITY, part[0] as Vector3) * bm.get_aabb()))
		if bg.has("jetty"):
			var boat: Node3D = _MooredBoat.new()
			boat.name = "MooredBoat"
			var lies := RegionBridge.boat_at(hl, hw, top - float(bg["water_y"]))
			boat.position = lies
			boat.rotation.y = PI * 0.5                   # her bow toward the head
			node.add_child(boat)
		root.add_child(node)


## BoxMesh's own corners for a box of one metre, face pair by face pair, and its triangles: asked for on a worker, the renderer
## answers only between the main thread's frames (test_no_read_back holds these to BoxMesh). A corner's normal: BOX_N[(k >> 3) * 2 + (k & 1)].
const BOX_V: Array[Vector3] = [
	Vector3(-0.5, 0.5, 0.5), Vector3(0.5, 0.5, -0.5), Vector3(0.5, 0.5, 0.5), Vector3(-0.5, 0.5, -0.5),
	Vector3(-0.5, -0.5, 0.5), Vector3(0.5, -0.5, -0.5), Vector3(0.5, -0.5, 0.5), Vector3(-0.5, -0.5, -0.5),
	Vector3(0.5, 0.5, 0.5), Vector3(-0.5, 0.5, -0.5), Vector3(0.5, 0.5, -0.5), Vector3(-0.5, 0.5, 0.5),
	Vector3(0.5, -0.5, 0.5), Vector3(-0.5, -0.5, -0.5), Vector3(0.5, -0.5, -0.5), Vector3(-0.5, -0.5, 0.5),
	Vector3(0.5, 0.5, 0.5), Vector3(-0.5, -0.5, 0.5), Vector3(-0.5, 0.5, 0.5), Vector3(0.5, -0.5, 0.5),
	Vector3(0.5, 0.5, -0.5), Vector3(-0.5, -0.5, -0.5), Vector3(-0.5, 0.5, -0.5), Vector3(0.5, -0.5, -0.5),
]
const BOX_N: Array[Vector3] = [Vector3.BACK, Vector3.FORWARD, Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN]
const BOX_I: Array[int] = [0, 2, 4, 2, 6, 4, 1, 3, 5, 3, 7, 5]      # and 8 further for each next pair


## merge_bridges: a bridge's boxes as one mesh, each box's colour in its vertices (the material takes them as sRGB,
## as each box's own material took its albedo): the same faces, normals and colours, one draw call.
static func bridge_mesh(parts: Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for part: Array in parts:
		var size: Vector3 = part[1]
		var base := v.size()
		var off: Vector3 = part[0]
		var turn: Basis = part[3] if part.size() > 3 else Basis.IDENTITY
		for k in BOX_V.size():
			v.append(turn * (BOX_V[k] * size) + off)
			n.append(turn * BOX_N[(k >> 3) * 2 + (k & 1)])
			c.append(part[2] as Color)
		for pair: int in [0, 8, 16]:
			for i in BOX_I:
				ix.append(base + pair + i)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


var _bridge_mat: StandardMaterial3D = null
var _bridge_mat_lock := Mutex.new()

func _bridge_material() -> StandardMaterial3D:
	_bridge_mat_lock.lock()
	if not is_instance_valid(_bridge_mat):
		_bridge_mat = StandardMaterial3D.new()
		_bridge_mat.vertex_color_use_as_albedo = true
		_bridge_mat.vertex_color_is_srgb = true
		_bridge_mat.roughness = 0.9
	_bridge_mat_lock.unlock()
	return _bridge_mat


## far_shadows: a shadow caster of block `b` (a bridge's or a site's part), its world box; _caster_shadows turns its
## shadow on only within CASTER_M of a player.
func _add_caster(b: Block, gi: GeometryInstance3D, box: AABB) -> void:
	if not far_shadows or gi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
		return
	var cc := box.get_center()
	b.casters.append({"mi": gi, "centre": Vector3(cc.x, 0.0, cc.z), "half": maxf(box.size.x, box.size.z) * 0.5})


## Each frame (far_shadows): a caster's shadow on while a player is within CASTER_M of its box, off beyond. Every
## preset's directional shadows end nearer (Ultra 220 m, fading from 176 m), so a caster turned off could only reach
## a cascade's last fading metres with a shadow over 20 m long. Belorgard's craft does the same within 60 m.
func _caster_shadows(focus: Array[Vector3]) -> void:
	if _casters.is_empty():
		return
	overworld._shadows_by_distance(_casters, focus, CASTER_M)


func _decks_of(b: Block) -> Array:
	var out: Array = []
	for bg: Dictionary in design.decks():
		if b.rect.has_point(bg["pos"] as Vector2):
			out.append(bg)
	return out


const NODES := 257                    # collision nodes per block side (0.5 m)

func _collision_heights(f: RegionPageField, at: Vector2i) -> PackedFloat32Array:
	if is_instance_valid(f.native):
		var col: PackedFloat32Array = f.native.call(&"node_heights", _field_dict(f), at.x * 256, at.y * 256, NODES, NODES, 2.0)
		_grade_ways(col, f, at)
		return col
	var out := PackedFloat32Array()
	out.resize(NODES * NODES)
	for j in NODES:
		for i in NODES:
			out[j * NODES + i] = f.node_height(at.x * 256 + i, at.y * 256 + j) * 2.0
	_grade_ways(out, f, at)
	return out


const WAY_R := 3                      # nodes either way: the 3 m over which the mesher grades a way (GRADE_R)

## A road and a street are drawn as a slope (VoxelTerrainMesher._road_grade); the ground under a hoof or a wheel is the same slope,
## not the quarter-metre steps of the cells: every node on a way takes the mean of the way's nodes round it.
func _grade_ways(col: PackedFloat32Array, f: RegionPageField, at: Vector2i) -> void:
	var g0 := at * 256                 # the block's first node; a node is the corner of four cells, two cells apart
	var tiles: int = F.TILES
	var near := false                  # most blocks have no way: their tiles say so at once
	for tj in range(maxi((g0.y * 2 - 8) >> 8, 0), mini((g0.y * 2 + 520) >> 8, tiles - 1) + 1):
		for ti in range(maxi((g0.x * 2 - 8) >> 8, 0), mini((g0.x * 2 + 520) >> 8, tiles - 1) + 1):
			var flags: PackedByteArray = f.tiles_r[tj * tiles + ti]
			if flags.find(F.LIES_WAY) >= 0:
				near = true
	if not near:
		return
	var w := NODES + WAY_R * 2
	var on := PackedByteArray()        # 1: all four cells of the node are way
	on.resize(w * w)
	var any := false
	for j in w:
		for i in w:
			var ci := (g0.x + i - WAY_R) * 2
			var cj := (g0.y + j - WAY_R) * 2
			if f.cell_r(ci, cj) == F.LIES_WAY and f.cell_r(ci - 1, cj - 1) == F.LIES_WAY and f.cell_r(ci, cj - 1) == F.LIES_WAY and f.cell_r(ci - 1, cj) == F.LIES_WAY:
				on[j * w + i] = 1
				any = true
	if not any:
		return
	var raw := col.duplicate()
	var beyond := PackedFloat64Array()     # the heights just outside the block, each worked out once: up to 49 nodes ask for the same
	beyond.resize(w * w)
	beyond.fill(NAN)
	var k := on.find(1)
	while k >= 0:
		var j := int(float(k) / float(w)) - WAY_R      # no whole-number / or % on a worker (briefs: the engine race)
		var i := posmod(k, w) - WAY_R
		if i >= 0 and j >= 0 and i < NODES and j < NODES:
			var own := raw[j * NODES + i]
			var sum := 0.0
			var n := 0.0
			for dj in range(-WAY_R, WAY_R + 1):
				for di in range(-WAY_R, WAY_R + 1):
					if on[k + dj * w + di] == 0:
						continue
					var m := (0.5 if absi(di) == WAY_R else 1.0) * (0.5 if absi(dj) == WAY_R else 1.0)
					var x := i + di
					var y := j + dj
					if x >= 0 and y >= 0 and x < NODES and y < NODES:
						sum += m * raw[y * NODES + x]
					else:
						var q := k + dj * w + di
						if is_nan(beyond[q]):
							beyond[q] = f.node_height(g0.x + x, g0.y + y) * 2.0
						sum += m * beyond[q]
					n += m
			var v := sum / n
			if absf(v - own) <= 1.5:       # three cells, as the mesher's GRADE_TOLERANCE (these heights are doubled)
				col[j * NODES + i] = v
		k = on.find(1, k + 1)


## What would reach into a road, a town's main street or its gate at a rider's height: the scatter keeps a thing's middle 2.2 m from
## the road's edge, but a fallen trunk, a bank of thorns or a pine's low skirt is six metres across and a great crown seventeen.
## Taken out of the buckets themselves, near and far trees alike, once every plant of the block is in them (the wood's, the
## towns', the set pieces'), and judged as it will stand: FloraField.pose turns and sizes it. Belorgard's own scatter is not touched.
func _off_the_way(buckets: Dictionary, gen: VoxelOverworld, r: Rect2) -> void:
	var fine := Bank.Fine.on()
	var ways: Array = _town_ways.filter(func(w: Array) -> bool: return (w[0] as Rect2).intersects(r))
	for key: String in buckets:
		var vname := key.get_slice("|", 2)
		var bl: Array = overworld.bank.spans_for(vname)         # its fronds too stay out of a road
		var is_tree := overworld.bank.is_tree(vname)
		var sc: float = Bank.TREE_SCALE if is_tree else 1.0
		var mids := PackedVector3Array()                    # the boxes that may hang low enough: middle and half size
		var halves := PackedVector3Array()
		var reach := 0.0                                    # how far from its foot they come, at size 1
		for b: Array in bl:
			var mid: Vector3 = b[0]
			var size: Vector3 = b[1]
			if (mid.y - size.y * 0.5) * sc * 0.8 < RIDER_M + 2.0:      # (0.8: the smallest a plant is posed)
				mids.append(mid)
				halves.append(size * 0.5)
				reach = maxf(reach, Vector2(mid.x, mid.z).length() + Vector2(size.x, size.z).length() * 0.5)
		if mids.is_empty():
			continue
		var keep: Array = []
		var list: Array = buckets[key]
		for xf: Transform3D in list:
			var stood := FloraField.pose(xf, is_tree) if fine else xf
			var qs: float = stood.basis.x.length() if fine else sc
			if _clear_of_ways(stood, qs, reach * qs, mids, halves, gen.field, ways):
				keep.append(xf)
		buckets[key] = keep


func _clear_of_ways(xf: Transform3D, qs: float, reach: float, mids: PackedVector3Array, halves: PackedVector3Array, f: F, ways: Array) -> bool:
	var foot := Vector2(xf.origin.x, xf.origin.z)
	var near: Array = ways.filter(func(w: Array) -> bool: return SettlementPlanner.poly_dist(foot, w[1]) < float(w[2]) + reach + WAY_VERGE_M)
	# (The field's edge is told truly only near a road: a crown's far side is asked for itself, below.)
	if near.is_empty() and f.road_edge_at(foot.x, foot.y) > maxf(7.0, reach + WAY_VERGE_M):
		return true
	var turn := xf.basis.orthonormalized()
	for k in mids.size():
		var h: Vector3 = halves[k] * qs
		var c: Vector3 = xf * mids[k]
		var nx := maxi(2, ceili(h.x * 2.0 / WAY_FEEL_M))
		var nz := maxi(2, ceili(h.z * 2.0 / WAY_FEEL_M))
		for a in nx + 1:
			for b in nz + 1:
				var q: Vector3 = c + turn * Vector3(h.x * (2.0 * float(a) / float(nx) - 1.0), 0.0, h.z * (2.0 * float(b) / float(nz) - 1.0))
				var edge: float = f.road_edge_at(q.x, q.z)
				for w: Array in near:
					edge = minf(edge, SettlementPlanner.poly_dist(Vector2(q.x, q.z), w[1]) - float(w[2]))
				# over the way's own height there, not the tree's foot: a road may lie higher, and boughs may arch over it
				if edge < WAY_VERGE_M and c.y - h.y < f.height_at(q.x, q.z) + RIDER_M:
					return false
	return true


## The main streets and gates of the towns, which the field's road edge knows nothing of: [bounds, points, half width].
## `beyond` false: without the stretches before the gates (the test plants the fault so).
static func ways_in_towns(design: RegionDesign, beyond := true) -> Array:
	var out: Array = []
	var add := func(pts: PackedVector2Array, hw: float) -> void:
		var r := Rect2(pts[0], Vector2.ZERO)
		for p: Vector2 in pts:
			r = r.expand(p)
		out.append([r.grow(hw + 24.0), pts, hw])           # (24: a great crown's reach)
	for rec: Dictionary in design.settlement_recs:
		for st: Dictionary in rec.get("streets", []):
			if int(st.get("level", 1)) == 0 and (st["points"] as PackedVector2Array).size() > 1:
				add.call(st["points"], float(st["half_width"]))
		for w: Dictionary in rec.get("walls", []):
			if bool(w["gate"]):
				var d: Vector2 = (w["dir"] as Vector2).normalized() * GATE_CLEAR_M
				add.call(PackedVector2Array([(w["pos"] as Vector2) - d, (w["pos"] as Vector2) + d]), 1.5)
				if beyond:
					for run: Array in bare_roads(design, w["pos"]):
						add.call(run[0], float(run[1]))
	return out


## Where a road near a gate is none to the field: the ground before a gate is the town's (RegionDesign.give_ground), and the
## gate's own way lies there. [points, half width] of each such stretch, to where the field's road begins again.
static func bare_roads(design: RegionDesign, gate: Vector2) -> Array:
	var out: Array = []
	for rd: Dictionary in design.plan.get("roads", []):
		var pts: PackedVector2Array = rd["points"]
		if SettlementPlanner.poly_dist(gate, pts) > GATE_ROAD_M:
			continue
		var hw := float(rd["half_width"])
		var run := PackedVector2Array()
		for i in range(1, pts.size()):
			if Geometry2D.get_closest_point_to_segment(gate, pts[i - 1], pts[i]).distance_to(gate) > GATE_ROAD_M:
				if run.size() > 1:
					out.append([run, hw])
				run = PackedVector2Array()
				continue
			var n := maxi(ceili(pts[i].distance_to(pts[i - 1])), 1)
			for k in n:
				var p := pts[i - 1].lerp(pts[i], float(k) / n)
				if p.distance_to(gate) < GATE_ROAD_M and RegionSites._road_at(design, p.x, p.y).x > 0.5 - hw:
					run.append(p)
				else:
					if not run.is_empty():
						run.append(p)                          # one point into the road that is felt: no gap between the two
						out.append([run, hw])
					run = PackedVector2Array()
		if run.size() > 1:
			out.append([run, hw])
	return out


const WAY_VERGE_M := 0.3              # as near a way's edge as a bough may hang
const WAY_FEEL_M := 1.0               # a box is felt over a way at points this far apart: no way is so narrow
const GATE_ROAD_M := 40.0             # so far from a gate its road may be the town's ground (RegionSites._gates_of), and is looked at
const GATE_CLEAR_M := 7.0             # in front of a gate and behind it: a cart and her horse
const RIDER_M := 2.8                  # a rider's head over the ground, and a little

## Trees, undergrowth and their collision boxes for the block, from Belorgard's own scatter over this page's field.
func _flora(b: Block, gen: VoxelOverworld, root: Node3D, ups: Array) -> void:
	var buckets := {}
	gen.scatter_flora(buckets, b.rect)
	SettlementDress.add_trees(design.sites, gen, buckets, b.rect)      # the settlements' own trees and shrubs
	if is_instance_valid(places):
		var pf := b.page.field
		places.add_trees(buckets, b.rect, func(x: float, z: float) -> float: return pf.surface_at(x, z))
	_off_the_way(buckets, gen, b.rect)
	var centre := Vector3(b.rect.get_center().x, 0.0, b.rect.get_center().y)
	var under := Kit.Batch.new()
	var under_n := {}                    # variant -> [Transform3D] relative to the centre (under_instanced)
	var boxes := {}                      # 32 m cell index -> Array of [shape key, size, transform]
	var hash := {}
	var fine := Bank.Fine.on()
	var packs := {}                      # variant -> {cell: buffer}, what the block hands the FloraField
	for key: String in buckets:
		var vname := key.get_slice("|", 2)
		var list: Array = buckets[key]
		var is_tree := overworld.bank.is_tree(vname)
		var sc := Bank.TREE_SCALE if is_tree else 1.0
		if fine:
			var posed: Array = []
			for xp: Transform3D in list:
				posed.append(FloraField.pose(xp, is_tree))
			list = posed
			if visuals:
				var pk := FloraField.packs(list)
				if not packs.has(vname):
					packs[vname] = pk
				else:
					for ck: Vector2i in pk:
						if (packs[vname] as Dictionary).has(ck):
							packs[vname][ck].append_array(pk[ck])
						else:
							packs[vname][ck] = pk[ck]
		for xf: Transform3D in list:
			var tk := int((xf.origin.z - b.rect.position.y) / FLORA_BODY_M) * 4 + int((xf.origin.x - b.rect.position.x) / FLORA_BODY_M)
			if not boxes.has(tk):
				boxes[tk] = []
			var rot := xf.basis.orthonormalized()
			var bl: Array = overworld.bank.boxes_for(vname)
			var qs := xf.basis.x.length() if fine else sc
			for k in bl.size():
				(boxes[tk] as Array).append(["%s|%d|%.2f" % [vname, k, qs], (bl[k][1] as Vector3) * qs, Transform3D(rot * VoxelOverworld.Bank.lie_of(bl[k]), xf * (bl[k][0] as Vector3)), VoxelOverworld.Bank.lets_through(bl[k]), VoxelOverworld.Bank.is_round(bl[k]), VoxelOverworld.Bank.corners_of(bl[k])])
		if not visuals or (fine and not is_tree):
			continue
		if not is_tree:
			if under_instanced:
				if not under_n.has(vname):
					under_n[vname] = []
				for xf2: Transform3D in list:
					(under_n[vname] as Array).append(Transform3D(xf2.basis, xf2.origin - centre))
				continue
			var garr := overworld.bank.glow_arrays_of(vname)
			for xf2: Transform3D in list:
				under.add_arrays(overworld.bank.arrays_of(vname), xf2)
				if not garr.is_empty():
					under.add_arrays(garr, xf2, true)
			continue
		if not hash.has(vname):
			hash[vname] = {}
		var rel: Array = []
		for xf3: Transform3D in list:
			var hk := Vector2i(int(floor(xf3.origin.x / VoxelOverworld.SHADOW_CELL_M)), int(floor(xf3.origin.z / VoxelOverworld.SHADOW_CELL_M)))
			if not (hash[vname] as Dictionary).has(hk):
				hash[vname][hk] = []
			(hash[vname][hk] as Array).append(xf3)
			rel.append(Transform3D(xf3.basis, xf3.origin - centre))
		if fine:
			continue
		var near := _mmi(root, vname, overworld.bank.mesh_of(vname), rel, [], ups)
		near.position = centre
		near.visibility_range_end = VoxelOverworld.TREE_NEAR_M
		if not far_trees_256:               # else the page's quads draw the far trees (_quad_task)
			var far := _mmi(root, vname + "_far", overworld.bank.far_mesh_of(vname), rel, [], ups)
			far.position = centre
			far.visibility_range_begin = VoxelOverworld.TREE_NEAR_M
	# Undergrowth as instances: the same few shapes over and over, a MultiMesh per variant (2 or 3 a block, so 1 to 2
	# more draws a block than the merged mesh, for about half a page's video memory).
	var inst := 0
	for vname2: String in under_n:
		var um := _mmi(root, "Under_" + vname2, overworld.bank.mesh_of(vname2), under_n[vname2] as Array, [], ups)
		um.position = centre
		um.visibility_range_end = VoxelOverworld.UNDER_RANGE_M + VoxelOverworld.REGION_M * 0.71
		um.visibility_range_end_margin = 12.0
		um.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		inst += (under_n[vname2] as Array).size()
	if inst > 0:
		b.out["under_instances"] = inst
	if not under.is_empty():
		under.shift(-centre)
		b.out["under_verts"] = under.v.size()
		var umi := MeshInstance3D.new()
		umi.name = "Under"
		pend_mesh(umi, batch_surfaces(under, overworld.material(), overworld.glow_material()), ups)
		umi.position = centre
		umi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		umi.visibility_range_end = VoxelOverworld.UNDER_RANGE_M + VoxelOverworld.REGION_M * 0.71
		umi.visibility_range_end_margin = 12.0
		umi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		root.add_child(umi)
	b.out["boxes"] = boxes
	b.out["hash"] = hash
	b.out["packs"] = packs


func _cover(gen: VoxelOverworld, tiles: Array[int], root: Node3D, b: Block, ups: Array) -> void:
	if GroundCarpet.on():
		return                              # the plants near a lens are the carpet's (world/nature/ground_carpet.gd)
	var out: Array = []
	out.resize(F.TILES * F.TILES)
	var n := 0
	for t in tiles:
		gen._cover_task(t, out)
		var fam: Dictionary = (out[t] as Array)[0]
		var tints: Dictionary = (out[t] as Array)[1]
		for vname: String in fam:
			var list: Array = fam[vname]
			if list.is_empty():
				continue
			n += list.size()
			var mmi := _mmi(root, "%s_c%d" % [vname, t], overworld.bank.meshes[vname] as Mesh, list, tints.get(vname, []) as Array, ups)
			mmi.visibility_range_end = VoxelOverworld.COVER_RANGE_M
			mmi.visibility_range_end_margin = 10.0
			mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	b.out["cover_n"] = n


## A MultiMesh node filled by one buffer write (a call per instance would queue thousands of commands for the main
## thread).
static func _mmi(parent: Node3D, node_name: String, mesh: Mesh, xforms: Array, colours: Array = [], ups: Variant = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = not colours.is_empty()
	mm.mesh = mesh
	var w := 16 if mm.use_colors else 12
	var buf := PackedFloat32Array()
	buf.resize(xforms.size() * w)
	for i in xforms.size():
		var tx: Transform3D = xforms[i]
		var b := tx.basis
		var o := i * w
		buf[o] = b.x.x; buf[o + 1] = b.y.x; buf[o + 2] = b.z.x; buf[o + 3] = tx.origin.x
		buf[o + 4] = b.x.y; buf[o + 5] = b.y.y; buf[o + 6] = b.z.y; buf[o + 7] = tx.origin.y
		buf[o + 8] = b.x.z; buf[o + 9] = b.y.z; buf[o + 10] = b.z.z; buf[o + 11] = tx.origin.z
		if mm.use_colors:
			var c: Color = colours[i]
			buf[o + 12] = c.r; buf[o + 13] = c.g; buf[o + 14] = c.b; buf[o + 15] = c.a
	var up := [mm, xforms.size(), buf, buf.size() * 4]
	if typeof(ups) == TYPE_NIL:
		upload(up)
	else:
		(ups as Array).append(up)
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	return mmi


# ------------------------------------------------------------------ the far country

## The far ground of every open page, from the design alone (no page field): asked for once, built on workers at low
## priority, each handed to the tree in one step when it is done. It is drawn always and lies UNDER the live ground
## (far_ground_arrays), so nothing has to be shown or hidden as blocks come and go, for any number of cameras.
func _start_far_ground() -> void:
	for tn: String in Bank.TREES:
		var fm: Mesh = overworld.bank.meshes.get(tn + Bank.FAR_SUFFIX)
		if fm != null:
			_far_boxes[tn] = fm.get_aabb()
	# Nearest pages first: they are the first a player sees.
	var order := open_pages.duplicate()
	order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := a.length_squared()
		var db := b.length_squared()
		return da < db if da != db else (a.y < b.y if a.y != b.y else a.x < b.x))
	var mat: Material = _page_mat if is_instance_valid(_page_mat) else overworld.material()
	_far_by_distance = design.plan.has("wide")
	if _far_by_distance:                      # the country is wide: from where the player is, who may arrive in its far city
		var focus: Array[Vector3] = focus_fn.call() if focus_fn.is_valid() else ([] as Array[Vector3])
		var ds := {}
		for q: Vector2i in order:
			ds[q] = _distance(RegionGrid.page_rect(q), focus) if not focus.is_empty() else float(q.length()) * RegionGrid.PAGE_M
			_far_level[q] = far_level(ds[q])
		order.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return ds[a] < ds[b] if ds[a] != ds[b] else (a.y < b.y if a.y != b.y else a.x < b.x))
	for p: Vector2i in order:
		_far_ground_todo.append([p, mat])
	_far_dispatch()
	_home_far_task = WorkerThreadPool.add_task(_home_far_ground.bind(mat), false, "Belorgard's far ground")


## The river through Belorgard's own upper channel, which is a dry bed in its frozen cells: one water mesh from its
## border down to its falls (RegionDesign.bel_reach, RegionWater.reach), built once with the valley. Belorgard's
## cells are read, not changed.
func _start_bel_reach() -> void:
	var arrays := Water.reach(design, bel.voxel_field, WaterFlow.belorgard(bel))
	if arrays.is_empty():
		return
	add_child(_mesh_node(arrays, _water_mat, "BelorgardUpperRiver", Vector3.ZERO))


## The wide country's far ground by distance: a page's cells are FAR_CELL m near, twice that and four times that farther off. At the
## distance where each begins a cell of it is seen under no wider an angle than an 8 m cell at 512 m. A page is made finer long before
## a rider is there (a gallop takes a minute and more from the first bound to the first live block), coarser a good way behind him.
const FAR_LEVELS_M := [1024.0, 2048.0]
const FAR_LEVEL_SLACK := 1.2
const FAR_SKIRT_M := 24.0
const FAR_LOOK_MS := 500
var _far_by_distance := false
var _far_level := {}                         # page -> 0, 1, 2 as asked for last
var _far_looked := 0


static func far_level(d: float) -> int:
	return 0 if d < FAR_LEVELS_M[0] else (1 if d < FAR_LEVELS_M[1] else 2)


## Asks for the pages again whose cells no longer suit where the players are, the nearest first.
func _far_follow(focus: Array[Vector3]) -> void:
	if not _far_by_distance or not visuals or Time.get_ticks_msec() - _far_looked < FAR_LOOK_MS:
		return
	_far_looked = Time.get_ticks_msec()
	var again: Array = []
	for p: Vector2i in open_pages:
		var d := _distance(RegionGrid.page_rect(p), focus)
		var had := int(_far_level[p])
		var want := far_level(d)
		if want > had:
			want = maxi(far_level(d / FAR_LEVEL_SLACK), had)
		if want == had:
			continue
		_far_level[p] = want
		if not _far_ground_todo.any(func(t: Array) -> bool: return t[0] == p):      # one not begun is made at its new level
			again.append([d, p])
	if again.is_empty():
		return
	again.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0] if a[0] != b[0] else (a[1].y < b[1].y if a[1].y != b[1].y else a[1].x < b[1].x))
	var mat: Material = _page_mat if is_instance_valid(_page_mat) else overworld.material()
	for k in range(again.size() - 1, -1, -1):
		_far_ground_todo.push_front([again[k][1], mat])
	_far_dispatch()


func _far_ground_task(p: Vector2i, slot: Dictionary, mat: Material) -> void:
	var t0 := Time.get_ticks_usec()
	var arrays := far_ground_arrays(design, p, _ring_cols, look, FAR_CELL * float(1 << int(slot.get("level", 0))), FAR_SKIRT_M if _far_by_distance else 0.0)
	var mi := _mesh_node(arrays, mat, "FarGround_%d_%d" % [p.x, p.y], Vector3.ZERO)
	if is_instance_valid(look):
		mi.extra_cull_margin = FAR_RISE_MAX
	slot["verts"] = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	slot["ms"] = (Time.get_ticks_usec() - t0) / 1000.0
	slot["node"] = mi


## A few pages at a time: the pool's low-priority slots (a third of its threads) are where the engine's own threaded loads
## run too, and with every page queued at once the staged inn's load waited 38 s for a slot, the main thread with it.
var _far_ground_todo: Array = []              # [page, material], nearest first

func _far_dispatch() -> void:
	while not _far_ground_todo.is_empty() and _far_jobs.size() < maxi(1, OS.get_processor_count() / 8):
		var next: Array = _far_ground_todo.pop_front()
		var slot := {"level": int(_far_level.get(next[0], 0))}
		_far_jobs.append([WorkerThreadPool.add_task(_far_ground_task.bind(next[0], slot, next[1]), false, "region far ground"), slot, next[0]])


## Belorgard's own far ground. Seen from another page its terrain tiles past 416 m are not drawn
## (VoxelOverworld._cull_from_outside), and nothing stood in for them: from the hills the valley's heart was a hole down
## to the sky's green floor. Drawn only while the overworld has its tiles culled; the town itself stays drawn.
var _home_far_task := -1
var _home_far_slot := {}
var home_far: MeshInstance3D = null


func _home_far_ground(mat: Material) -> void:
	_home_far_slot["node"] = _mesh_node(home_far_arrays(bel, _ring_cols, look), mat, "FarGround_home", Vector3.ZERO)


## The far ground's height at the corner before cell (i, j): the lowest of the cells that meet there. A cell's surface so never
## rises over its own top, which lies under the live ground, and neighbours meet without a side between them.
static func far_corner(top: PackedFloat64Array, w: int, i: int, j: int) -> float:
	var lo := INF
	for b in range(maxi(j - 1, 0), mini(j, w - 1) + 1):
		for a in range(maxi(i - 1, 0), mini(i, w - 1) + 1):
			var t: float = top[b * w + a]
			if not is_nan(t):
				lo = minf(lo, t)
	return lo


## The far country's turf round a site, for the site's silhouette (a worker). Pure: it is part of the silhouette's name on
## disk, so it may ask neither the look's map, which grows with the open pages, nor whether anything is drawn.
func _site_turf(st: Dictionary) -> Color:
	var c: Vector2 = st["pos"]
	return far_colour(c.x, c.y, float(st["y"]), _ring_cols, look)


## The far ground's plain colour at a place (its height band, the biomes' hue), without woods, water and roads.
static func far_colour(x: float, z: float, h: float, cols: PackedColorArray, lk: RegionBiomeLook) -> Color:
	var c := VoxelOverworld._ring_colour(int(round(h / VoxelOverworld.RING_STEP)), (x + 1024.0) / 8.0 - 0.5, (z + 1024.0) / 8.0 - 0.5, cols, Color(0, 0, 0), 0.0)
	return lk.far_tint(c, x, z, h, h > 140.0) if is_instance_valid(lk) else c


## One far cell: its four corners, one light.
static func _far_quad(v: PackedVector3Array, nr: PackedVector3Array, x0: float, z0: float, y00: float, y10: float, y11: float, y01: float, cell := FAR_CELL) -> void:
	var x1 := x0 + cell
	var z1 := z0 + cell
	var n := Vector3((y00 + y01 - y10 - y11) * 0.5, cell, (y00 + y10 - y01 - y11) * 0.5).normalized()
	v.append_array(PackedVector3Array([Vector3(x0, y00, z0), Vector3(x1, y10, z0), Vector3(x1, y11, z1), Vector3(x0, y01, z1)]))
	nr.append_array(PackedVector3Array([n, n, n, n]))


## A page's sides let down by `down`: between pages of unlike cells the coarser one's straight edge runs over and under the finer
## one's, and through such a gap one saw the sky's green floor. Each side's quads are its own cells' edges, drawn from both sides.
static func _far_skirt(r: Rect2, down: float, v: PackedVector3Array, nr: PackedVector3Array, cl: PackedColorArray, uv: PackedVector2Array, uv2: PackedVector2Array, ix: PackedInt32Array) -> void:
	var n := ix.size()
	for t in range(0, n, 3):
		for e in 3:
			var a := ix[t + e]
			var b := ix[t + (e + 1) % 3]
			var on := false
			var va: Vector3 = v[a]
			var vb: Vector3 = v[b]
			on = va.x == r.position.x and vb.x == r.position.x or va.x == r.end.x and vb.x == r.end.x \
				or va.z == r.position.y and vb.z == r.position.y or va.z == r.end.y and vb.z == r.end.y
			if not on:
				continue
			var o := v.size()
			for q: int in [a, b, b, a]:
				v.append(v[q] - Vector3(0, down if v.size() - o > 1 else 0.0, 0))
				nr.append(nr[q])
				cl.append(cl[q])
				uv.append(uv[q])
				if not uv2.is_empty():
					uv2.append(uv2[q])
			ix.append_array(PackedInt32Array([o, o + 1, o + 2, o, o + 2, o + 3, o, o + 2, o + 1, o, o + 3, o + 2]))


## The ground's own lean at node (a, b) of the page's lattice, over the half cells on both sides.
static func _far_normal(hs: PackedFloat64Array, S: int, a: int, b: int, cell := FAR_CELL) -> Vector3:
	return Vector3(hs[b * S + a - 1] - hs[b * S + a + 1], cell, hs[(b - 1) * S + a] - hs[(b + 1) * S + a]).normalized()


## The colour at corner (i, j): the mean of the cells that meet there and have one (both pages at a border read the same four).
static func _far_corner_colour(col: PackedColorArray, W: int, i: int, j: int) -> Color:
	var sum := Color(0, 0, 0, 0)
	for cj in range(maxi(j - 1, 0), mini(j + 1, W)):
		for ci in range(maxi(i - 1, 0), mini(i + 1, W)):
			if col[cj * W + ci].a > 0.0:
				sum += col[cj * W + ci]
	return sum / maxf(sum.a, 1.0)


## What the ground shader is told of Belorgard's ground at a corner: [its lean, hollow -1..1, Vector2(metres of water over it, road
## 0..1)]. The river has no level of its own in the field, but its edge is known to the metre: half a metre deep a metre in.
static func _home_far_told(f: F, x: float, z: float) -> Array:
	var half_c := FAR_CELL * 0.5
	var w := f.design(f.d_h, x - half_c, z)
	var e := f.design(f.d_h, x + half_c, z)
	var n := f.design(f.d_h, x, z - half_c)
	var s := f.design(f.d_h, x, z + half_c)
	var hollow := ((w + e + n + s) * 0.25 - f.design(f.d_h, x, z)) * FAR_CV
	var road := clampf((half_c - f.road_edge_at(x, z)) / FAR_CELL, 0.0, 1.0) * 0.9
	return [Vector3(w - e, FAR_CELL, n - s).normalized(), clampf(hollow, -1.0, 1.0), Vector2(clampf(f.river_edge_at(x, z) * -0.5, -4.0, 4.0), road)]


## As far_ground_arrays, from Belorgard's frozen cells: FAR_CELL cells under the lowest ground each covers, and a skirt round the
## border so that it meets the pages' far ground without a crack.
static func home_far_arrays(b: ValleyLandscapeBuilder, cols: PackedColorArray, lk: RegionBiomeLook = null) -> Array:
	var f: F = b.voxel_field
	var K := int(RegionDesign.HALF_B * 2.0 / FAR_CELL)
	var top := PackedFloat64Array()
	top.resize(K * K)
	var col := PackedColorArray()
	col.resize(K * K)
	var wood := Color(FAR_WOOD).srgb_to_linear()
	var water := Color(FAR_WATER).srgb_to_linear()
	var road := Color(FAR_ROAD).srgb_to_linear()
	var half_c := FAR_CELL * 0.5
	var told := is_instance_valid(lk)                          # the ground shader lays the cover, as on the pages' far ground
	for j in K:
		for i in K:
			var cx := -RegionDesign.HALF_B + (float(i) + 0.5) * FAR_CELL
			var cz := -RegionDesign.HALF_B + (float(j) + 0.5) * FAR_CELL
			var hr := f.height_range(cx, cz, half_c, half_c)
			top[j * K + i] = hr.x - FAR_SINK
			if told:
				var bi := b.sample_biome(cx, cz)
				col[j * K + i] = Color(clampf(float(bi["forest_weight"]), 0.0, 1.0), 0.2, clampf(float(bi["rock_weight"]), 0.0, 1.0), 1.0)
				continue
			var c := VoxelOverworld._ring_colour(int(round((hr.x + hr.y) * 0.5 / VoxelOverworld.RING_STEP)), (cx + 1024.0) / 8.0 - 0.5, (cz + 1024.0) / 8.0 - 0.5, cols, Color(0, 0, 0), 0.0)
			c = c.lerp(wood, clampf(float(b.sample_biome(cx, cz)["forest_weight"]), 0.0, 1.0) * 0.85)
			var rd := f.road_edge_at(cx, cz)
			if rd < half_c:
				c = c.lerp(road, clampf((half_c - rd) / FAR_CELL, 0.0, 1.0) * 0.9)
			var edge := f.river_edge_at(cx, cz)
			if edge < half_c:
				c = c.lerp(water, clampf((half_c - edge) / FAR_CELL, 0.0, 1.0))
			col[j * K + i] = c
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var ix := PackedInt32Array()
	var kind := Vector2(0, 2)
	for j in K:
		for i in K:
			var x0 := -RegionDesign.HALF_B + float(i) * FAR_CELL
			var z0 := -RegionDesign.HALF_B + float(j) * FAR_CELL
			var y00 := far_corner(top, K, i, j)
			var y10 := far_corner(top, K, i + 1, j)
			var y11 := far_corner(top, K, i + 1, j + 1)
			var y01 := far_corner(top, K, i, j + 1)
			var c2 := col[j * K + i]
			_far_quad(v, nr, x0, z0, y00, y10, y11, y01)
			var x1 := x0 + FAR_CELL
			var z1 := z0 + FAR_CELL
			var skirt: Array[PackedVector3Array] = []             # round the border, down past the pages' own far ground
			if i == 0:
				skirt.append(PackedVector3Array([Vector3(x0, y00, z0), Vector3(x0, y01, z1), Vector3(x0, y01 - 16.0, z1), Vector3(x0, y00 - 16.0, z0)]))
			if i == K - 1:
				skirt.append(PackedVector3Array([Vector3(x1, y11, z1), Vector3(x1, y10, z0), Vector3(x1, y10 - 16.0, z0), Vector3(x1, y11 - 16.0, z1)]))
			if j == 0:
				skirt.append(PackedVector3Array([Vector3(x1, y10, z0), Vector3(x0, y00, z0), Vector3(x0, y00 - 16.0, z0), Vector3(x1, y10 - 16.0, z0)]))
			if j == K - 1:
				skirt.append(PackedVector3Array([Vector3(x0, y01, z1), Vector3(x1, y11, z1), Vector3(x1, y11 - 16.0, z1), Vector3(x0, y01 - 16.0, z1)]))
			var up := nr[nr.size() - 1]
			for sk in skirt:
				v.append_array(sk)
				nr.append_array(PackedVector3Array([up, up, up, up]))
			for b0 in range(v.size() - 4 * (skirt.size() + 1), v.size(), 4):
				cl.append_array(PackedColorArray([c2, c2, c2, c2]))
				if b0 == v.size() - 4 * (skirt.size() + 1):
					for k in 4:
						cl[b0 + k] = _far_corner_colour(col, K, i + (1 if k == 1 or k == 2 else 0), j + (k >> 1))
				if told:
					for k in 4:
						var on := Vector2(v[b0 + k].x, v[b0 + k].z)
						var own := _home_far_told(f, on.x, on.y)
						nr[b0 + k] = own[0]
						cl[b0 + k] = _far_corner_colour(col, K, int(round((on.x + RegionDesign.HALF_B) / FAR_CELL)), int(round((on.y + RegionDesign.HALF_B) / FAR_CELL)))
						cl[b0 + k].a = 0.0                  # no moss
						uv.append(Vector2(own[1], FAR_KIND))
						uv2.append(own[2] if b0 == v.size() - 4 * (skirt.size() + 1) else Vector2(-4.0, 0.0))   # no water runs down a skirt
				else:
					uv.append_array(PackedVector2Array([kind, kind, kind, kind]))
				ix.append_array(PackedInt32Array([b0, b0 + 1, b0 + 2, b0, b0 + 2, b0 + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nr
	arrays[Mesh.ARRAY_COLOR] = cl
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if told:
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = ix
	return arrays


## True when every open page's far ground is in the tree.
func far_ready() -> bool:
	return _far_jobs.is_empty() and _far_ground_todo.is_empty() and (not visuals or int(far_stats["pages"]) == open_pages.size())


## One page's far ground as mesh arrays: FAR_CELL cells that slope from corner to corner (far_corner), each with one light,
## coloured by height band (the far ring's own bands), woods, the river and roads. It stood in terraces of two metres, and a
## hillside was a stair from afar. Pure: the design and the page, nothing else.
##
## A corner stands FAR_SINK under the design ground at that very spot, and lower by what its cells need to stay FAR_SINK under
## all nine samples each covers; where a road or a pad cuts into a cell its corners go under the lowest of it. So it
## never stands above the ground a live block draws there, the two can be drawn together, and far trees stand on it: held to
## the lowest ground of four whole cells, a steep hillside lay ten metres under its own trees. No haze is baked in: a player can stand on this ground, so its haze is the engine's fog,
## which is measured from each camera.
static func far_ground_arrays(d: RegionDesign, p: Vector2i, cols: PackedColorArray, look: RegionBiomeLook = null, cell := FAR_CELL, skirt_m := 0.0) -> Array:
	var K := int(RegionGrid.PAGE_M / cell)
	var r := RegionGrid.page_rect(p)
	var ext := d.extent()
	var S := 2 * (K + 2) + 1                                   # lattice nodes a side, half a cell apart, one cell of margin
	var hs := PackedFloat64Array()
	hs.resize(S * S)
	var x00 := r.position.x - cell
	var z00 := r.position.y - cell
	var half_c := cell * 0.5
	if is_instance_valid(d.native):
		var xs := PackedFloat64Array()
		var zs := PackedFloat64Array()
		xs.resize(S * S)
		zs.resize(S * S)
		for j in S:
			for i in S:
				xs[j * S + i] = x00 + float(i) * half_c
				zs[j * S + i] = z00 + float(j) * half_c
		hs = d.native.call(&"heights", xs, zs)
	else:
		var o := PackedFloat64Array()
		o.resize(RegionDesign.O_N)
		for j in S:
			for i in S:
				hs[j * S + i] = d._height(x00 + float(i) * half_c, z00 + float(j) * half_c, o)
	# Cells (K + 2 a side: the neighbours' first cells too, for the sides at the page's edge). NAN: not far ground
	# (Belorgard's square, which is always live, and beyond the open pages, where the far ring stands).
	var W := K + 2
	var top := PackedFloat64Array()
	top.resize(W * W)
	var col := PackedColorArray()
	col.resize(W * W)
	col.fill(Color(0, 0, 0, 0))                                # no alpha: a cell without a colour of its own
	var wood := Color(FAR_WOOD).srgb_to_linear()
	var water := Color(FAR_WATER).srgb_to_linear()
	var road := Color(FAR_ROAD).srgb_to_linear()
	var haze := Color(0, 0, 0)
	# The lowest pad that reaches each cell, laid pad by pad: a page asked every pad of the country for every cell (a town has
	# hundreds), 13 s of a worker a page, and the game's own loads stood behind that in the pool.
	var pad_lo := PackedFloat64Array()
	pad_lo.resize(W * W)
	pad_lo.fill(INF)
	for pd in range(0, d.site_pads.size(), RegionPageField.PAD_N):
		var reach := RegionSites.pad_reach(d.site_pads, pd)
		var px := d.site_pads[pd]
		var pz := d.site_pads[pd + 1]
		var rx := reach.x + half_c
		var rz := reach.y + half_c
		var ia := maxi(int(floor((px - rx - x00) / cell - 0.5)), 0)
		var ib := mini(int(ceil((px + rx - x00) / cell - 0.5)), W - 1)
		var ja := maxi(int(floor((pz - rz - z00) / cell - 0.5)), 0)
		var jb := mini(int(ceil((pz + rz - z00) / cell - 0.5)), W - 1)
		for pj in range(ja, jb + 1):
			if absf(z00 + (float(pj) + 0.5) * cell - pz) >= rz:
				continue
			for pi in range(ia, ib + 1):
				if absf(x00 + (float(pi) + 0.5) * cell - px) < rx:
					pad_lo[pj * W + pi] = minf(pad_lo[pj * W + pi], d.site_pads[pd + 3] - 0.5)
	var nv := PackedFloat64Array()
	nv.resize(RegionDesign.O_N)
	var told := PackedVector3Array()                           # with a look: hollow -1..1, water's level (or NO_WATER), road 0..1
	told.resize(W * W)
	told.fill(Vector3.INF)
	var floor_of := PackedFloat64Array()                       # what a road or a site's pad holds the ground down to, or INF
	floor_of.resize(W * W)
	floor_of.fill(INF)
	for j in W:
		for i in W:
			var cx := x00 + (float(i) + 0.5) * cell
			var cz := z00 + (float(j) + 0.5) * cell
			if maxf(absf(cx), absf(cz)) < RegionDesign.HALF_B and is_instance_valid(d.bel) and is_instance_valid(d.bel.voxel_field):
				# Belorgard's own far ground (home_far_arrays): this page's corners reach down to it.
				top[j * W + i] = d.bel.voxel_field.height_range(cx, cz, half_c, half_c).x - FAR_SINK
				continue
			if maxf(absf(cx), absf(cz)) < RegionDesign.HALF_B or cx < ext.position.x or cz < ext.position.y or cx > ext.end.x or cz > ext.end.y:
				top[j * W + i] = NAN
				continue
			var lo := INF
			for b in 3:
				for a in 3:
					lo = minf(lo, hs[(j * 2 + b) * S + i * 2 + a])
			var mid := hs[(j * 2 + 1) * S + i * 2 + 1]
			var road_d := 99.0
			var bed := 0.0
			var capped := pad_lo[j * W + i] < lo
			if is_instance_valid(d.native):
				var q: PackedFloat64Array = d.native.call(&"node_values", cx, cz)
				for k in RegionDesign.O_N:
					nv[k] = q[k + 1]
			else:
				d.node(cx, cz, nv)
			road_d = nv[RegionDesign.O_ROAD]
			bed = nv[RegionDesign.O_BED]
			# A road is cut into a slope: the field eases the ground down to the bed over 6 m from the road's edge
			# (RegionPageField), and the bed itself runs on down across the cell.
			if road_d < cell * 0.75 + 6.0:
				lo = minf(lo, bed - 2.0)
				capped = true
			# A site's pad levels the field's cells to its own height (RegionSites, PADS.md), into a slope if need be.
			lo = minf(lo, pad_lo[j * W + i])
			top[j * W + i] = lo - FAR_SINK if capped else INF
			var c := VoxelOverworld._ring_colour(int(round(mid / VoxelOverworld.RING_STEP)), (cx + 1024.0) / 8.0 - 0.5, (cz + 1024.0) / 8.0 - 0.5, cols, haze, 0.0)
			if is_instance_valid(look):
				# What the page's own cells are told by (RegionPageField._page_material): the ground shader lays the cover from it.
				var rn := j * 2 * S + S + i * 2 + 1
				var hol := ((hs[rn - 1] + hs[rn + 1] + hs[rn - S] + hs[rn + S]) * 0.25 - mid) * FAR_CV
				col[j * W + i] = Color(clampf(nv[RegionDesign.O_FOREST] * (1.0 - d.cleared(cx, cz)), 0.0, 1.0), clampf(nv[RegionDesign.O_DRY], 0.0, 1.0),
					clampf(nv[RegionDesign.O_ROCK], 0.0, 1.0), clampf(nv[RegionDesign.O_MOSS], 0.0, 1.0))
				var over_road := clampf((half_c - road_d) / cell, 0.0, 1.0) * (0.9 if nv[RegionDesign.O_KIND] < 1.5 else 0.6)
				told[j * W + i] = Vector3(clampf(hol, -1.0, 1.0), nv[RegionDesign.O_WATER], over_road)
				var pad := pad_lo[j * W + i] + 0.5
				floor_of[j * W + i] = minf(pad, bed) if road_d < half_c else pad
				continue
			c = c.lerp(wood, clampf(nv[RegionDesign.O_FOREST], 0.0, 1.0) * 0.85)
			if road_d < half_c:
				c = c.lerp(road, clampf((half_c - road_d) / cell, 0.0, 1.0) * (0.9 if nv[RegionDesign.O_KIND] < 1.5 else 0.6))
			var edge := nv[RegionDesign.O_EDGE]
			if edge < half_c:
				c = c.lerp(water, clampf((half_c - edge) / cell, 0.0, 1.0))
			col[j * W + i] = c
	# How far each cell's own plane, laid through the ground at its corners, stands over the ground between them.
	var over := PackedFloat64Array()
	over.resize(W * W)
	for j in W:
		for i in W:
			var q := j * 2 * S + i * 2
			var a := hs[q]
			var b := hs[q + 2]
			var c := hs[q + 2 * S + 2]
			var e := hs[q + 2 * S]
			over[j * W + i] = maxf(maxf(maxf(0.0, maxf(a + c, b + e) * 0.5 - hs[q + S + 1]), maxf((a + b) * 0.5 - hs[q + 1], (b + c) * 0.5 - hs[q + S + 2])),
				maxf((e + c) * 0.5 - hs[q + 2 * S + 1], (a + e) * 0.5 - hs[q + S]))
	var cy := PackedFloat64Array()                             # corner (i, j) of cell (i, j), for the page's own cells
	cy.resize(W * W)
	for j in range(1, W):
		for i in range(1, W):
			var drop := 0.0
			for k: int in [(j - 1) * W + i - 1, (j - 1) * W + i, j * W + i - 1, j * W + i]:
				if not is_nan(top[k]):
					drop = maxf(drop, over[k])
			cy[j * W + i] = minf(hs[j * 2 * S + i * 2] - FAR_SINK - drop, far_corner(top, W, i, j))
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	var kind := Vector2(0, 2)
	var uv2 := PackedVector2Array()
	var wets := FarWet.new(d, x00, z00, S, cell) if is_instance_valid(look) else null
	for j in range(1, K + 1):
		for i in range(1, K + 1):
			if is_nan(top[j * W + i]):
				continue
			var x0 := x00 + float(i) * cell
			var z0 := z00 + float(j) * cell
			_far_quad(v, nr, x0, z0, cy[j * W + i], cy[j * W + i + 1], cy[(j + 1) * W + i + 1], cy[(j + 1) * W + i], cell)
			var b0 := v.size() - 4
			# Light and colour run on from cell to cell: with one of each to a cell a hill was a quilt of squares.
			for k in 4:
				var ci := i + (1 if k == 1 or k == 2 else 0)
				var cj := j + (k >> 1)
				nr[b0 + k] = _far_normal(hs, S, ci * 2, cj * 2, cell)
				if not is_instance_valid(look):
					cl.append(_far_corner_colour(col, W, ci, cj))
					uv.append(kind)
					continue
				var sc := Color(0, 0, 0, 0)
				var st := Vector3.ZERO
				var n := 0.0
				var ground := hs[cj * 2 * S + ci * 2]
				var level := RegionDesign.NO_WATER
				var rise := ground                       # the ground as it lies there once its block is in
				for q: int in [(cj - 1) * W + ci - 1, (cj - 1) * W + ci, cj * W + ci - 1, cj * W + ci]:
					rise = minf(rise, floor_of[q])
					if told[q].is_finite():
						sc += col[q]
						st += told[q]
						level = maxf(level, told[q].y)
						n += 1.0
				var wx := v[b0 + k].x
				var wz := v[b0 + k].z
				if level > RegionDesign.NO_WATER and maxf(absf(wx), absf(wz)) > RegionDesign.HALF_B:
					# The water at this very spot. The highest of the cells round it lifted a fall's foot to its head, and flooded
					# low ground that no water reaches.
					if is_instance_valid(d.native):
						var own: PackedFloat64Array = d.native.call(&"node_values", wx, wz)
						level = own[RegionDesign.O_WATER + 1]
					else:
						d.node(wx, wz, nv)
						level = nv[RegionDesign.O_WATER]
				cl.append(sc / n)
				rise = maxf(rise, level) - v[b0 + k].y
				uv.append(Vector2(st.x / n, FAR_KIND + clampf(rise, 0.0, FAR_RISE_MAX)))
				uv2.append(Vector2(clampf(level - ground, -8.0 if level > RegionDesign.NO_WATER else -4.0, 4.0), st.z / n))      # a cliff's true height, or its water climbs it
			if wets and wets.missed(i, j, uv2[b0].x, uv2[b0 + 1].x, uv2[b0 + 2].x, uv2[b0 + 3].x):
				wets.split(i, j, v, nr, cl, uv, uv2, ix)
				continue
			ix.append_array(PackedInt32Array([b0, b0 + 1, b0 + 2, b0, b0 + 2, b0 + 3]))
	if skirt_m > 0.0:
		_far_skirt(r, skirt_m, v, nr, cl, uv, uv2, ix)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = nr
	arrays[Mesh.ARRAY_COLOR] = cl
	arrays[Mesh.ARRAY_TEX_UV] = uv
	if not uv2.is_empty():
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = ix
	return arrays


## Far ground that is done goes into the tree (one page a frame), and the quads of far trees follow the players as
## the blocks do: the nearest wanted quad is built on a worker, one at a time; one beyond reach is let go.
func _want_far(focus: Array[Vector3]) -> void:
	_far_follow(focus)
	if _home_far_task >= 0 and WorkerThreadPool.is_task_completed(_home_far_task):
		WorkerThreadPool.wait_for_task_completion(_home_far_task)
		_home_far_task = -1
		_misc_steps.append(func() -> void:
			home_far = _home_far_slot["node"]
			_home_far_slot.clear()
			home_far.visible = false
			add_child(home_far))
	if home_far != null and home_far.visible != overworld.outside_culled():
		home_far.visible = overworld.outside_culled()
	for k in _far_jobs.size():
		var job: Array = _far_jobs[k]
		if WorkerThreadPool.is_task_completed(job[0]):
			WorkerThreadPool.wait_for_task_completion(job[0])
			_far_jobs.remove_at(k)
			_misc_steps.append(_step_far_ground.bind(job[1] as Dictionary, job[2] as Vector2i))
			_far_dispatch()
			break
	# A page's site stand-ins and smoke: one page a frame, its live blocks' sites folded away from the start.
	for k2 in _site_far_jobs.size():
		var sj: Array = _site_far_jobs[k2]
		if WorkerThreadPool.is_task_completed(sj[0]):
			WorkerThreadPool.wait_for_task_completion(sj[0])
			_site_far_jobs.remove_at(k2)
			_site_far_pending += 1
			_misc_steps.append(_step_far_sites.bind(sj[1] as Dictionary, sj[2] as Vector2i))
			break
	if not visuals or not far_trees_256:
		return
	if _quad_busy != null:
		var q := _quad_busy
		if not WorkerThreadPool.is_task_completed(q.task):
			return
		WorkerThreadPool.wait_for_task_completion(q.task)
		q.task = -1
		_quad_busy = null
		far_stats["quad_ms_max"] = maxf(float(far_stats.get("quad_ms_max", 0.0)), float(q.out["ms"]))
		far_stats["quads"] = int(far_stats.get("quads", 0)) + 1
		q.state = COMMITTING
		for up: Array in q.out.get("uploads", []):
			_misc_steps.append(_step_upload.bind(up))
		_misc_steps.append(_step_quad_show.bind(q))
	var best: Quad = null
	var best_d := far_tree_m
	for q2 in _quads:
		if q2.state == IDLE and not q2.page.ready:
			continue
		var dq := _distance(q2.rect, focus)
		if q2.state == IDLE and dq < best_d:
			best = q2
			best_d = dq
		elif q2.state == LIVE and (dq > far_tree_m + FAR_TREE_KEEP_M or not q2.page.ready):
			# Out of the tree a few nodes a step, then freed on a worker (_step_unhang).
			_misc_steps.append(_step_unhang.bind(q2.root, 0))
			q2.root = null
			if overworld.field_nodes != null and not q2.far.is_empty():
				overworld.field_nodes.remove_far(Vector2i(q2.rect.position), q2.far)
			q2.far = {}
			q2.state = IDLE
	if best != null:
		best.state = WORKING
		best.page.busy += 1
		_quad_busy = best
		best.task = WorkerThreadPool.add_task(_quad_task.bind(best, best.page.field), false, "region far trees")


## A quad's far trees go into the tree once their buffers are uploaded (the page stays busy until then): its root
## empty first, then its MultiMeshes for at most PIECE_US a step (_step_quad_kids); it is LIVE with the last.
func _step_quad_show(q: Quad) -> void:
	var root: Node3D = q.out["root"]
	var kids := root.get_children()
	for k in kids:
		root.remove_child(k)
	q.out["kids"] = kids
	add_child(root)
	_misc_steps.push_front(_step_quad_kids.bind(q, 0))


func _step_quad_kids(q: Quad, from: int) -> void:
	var root: Node3D = q.out["root"]
	var kids: Array = q.out["kids"]
	var t0 := Time.get_ticks_usec()
	var k := from
	while k < kids.size():
		root.add_child(kids[k] as Node)
		k += 1
		if Time.get_ticks_usec() - t0 > PIECE_US:
			break
	if k < kids.size():
		_misc_steps.push_front(_step_quad_kids.bind(q, k))
		return
	q.page.busy -= 1
	_changed("quad live")
	q.root = root
	q.far = q.out.get("far", {})
	if overworld.field_nodes != null and not q.far.is_empty():
		overworld.field_nodes.add_far(Vector2i(q.rect.position), q.far)
	q.out = {}
	q.state = LIVE


## A page's far ground into the tree (its mesh was made on the worker; one node).
func _step_far_ground(slot: Dictionary, p: Vector2i) -> void:
	var mi: MeshInstance3D = slot["node"]
	var was: MeshInstance3D = far_ground.get(p)
	if was != null:                          # its finer or coarser self takes its place in the same step
		remove_child(was)
		_unhung.append(was)
		far_stats["verts"] = int(far_stats["verts"]) - int(was.get_meta(&"verts", 0))
		far_stats["pages"] = int(far_stats["pages"]) - 1
		far_stats["again"] = int(far_stats.get("again", 0)) + 1
	mi.set_meta(&"verts", int(slot["verts"]))
	mi.set_meta(&"level", int(slot.get("level", 0)))
	add_child(mi)
	far_ground[p] = mi
	far_stats["verts"] = int(far_stats["verts"]) + int(slot["verts"])
	far_stats["ms"] = float(far_stats["ms"]) + float(slot["ms"])
	far_stats["pages"] = int(far_stats["pages"]) + 1


## A page's site stand-ins and smoke into the tree, its live sites folded away in the same step.
func _step_far_sites(sslot: Dictionary, p: Vector2i) -> void:
	if _shy_of(p):
		_late_steps.append([_step_far_sites.bind(sslot, p), p])
		return
	_late.erase(p)
	_site_far_pending -= 1
	if sslot.get("node") != null:
		add_child(sslot["node"] as Node)
		far_sites[p] = sslot["node"]
		_apply_site_mask(p)
	if sslot.get("smoke") != null:
		add_child(sslot["smoke"] as Node)
		site_smoke[p] = sslot["smoke"]
	far_stats["site_verts"] = int(far_stats.get("site_verts", 0)) + int(sslot["verts"])
	far_stats["site_ms"] = maxf(float(far_stats.get("site_ms", 0.0)), float(sslot["ms"]))


## A node let go: its children out of the tree for at most PIECE_US a step (leaving the tree frees each one's
## rendering instance on the main thread), then the node and all of them freed on a worker, out of the tree, where
## their meshes' and buffers' memory goes back without the main thread waiting on it.
func _step_unhang(n: Node, _from: int) -> void:
	var t0 := Time.get_ticks_usec()
	if n.is_inside_tree():
		while n.get_child_count() > 0:
			var ch := n.get_child(n.get_child_count() - 1)
			n.remove_child(ch)
			_unhung.append(ch)
			if Time.get_ticks_usec() - t0 > PIECE_US and n.get_child_count() > 0:
				_misc_steps.push_front(_step_unhang.bind(n, 0))
				return
		n.get_parent().remove_child(n)
	_unhung.append(n)
	_free_unhung()


## The nodes let go so far, freed on a worker (one task at a time; the next batch waits for it).
func _free_unhung() -> void:
	if _unhung.is_empty() and _unhung_vals.is_empty():
		return
	if _free_task >= 0:
		if not WorkerThreadPool.is_task_completed(_free_task):
			return
		WorkerThreadPool.wait_for_task_completion(_free_task)
		_free_task = -1
	var batch := _unhung
	var vals := _unhung_vals
	_unhung = []
	_unhung_vals = []
	_free_task = WorkerThreadPool.add_task(func() -> void:
		vals.clear()
		for nd: Node in batch:
			if is_instance_valid(nd):
				nd.free(), false, "region free")


## True when every quad within reach of `focus` has its far trees in the tree (tests and the draw-call report wait).
func far_trees_settled(focus: Array[Vector3]) -> bool:
	if not visuals or not far_trees_256:
		return true
	for q in _quads:
		var dq := _distance(q.rect, focus)
		if dq < far_tree_m and q.state != LIVE:
			return false
	return _quad_busy == null


## A quad's far trees, on a worker: the page's own scatter over the quad (the same trees its blocks stand up, tree for
## tree), then per species one far MultiMesh for each of its four blocks, drawn at the middle distance, and one for
## the whole quad, drawn beyond it. A block's near trees stop TREE_NEAR_M from their box's centre; the quad's
## MultiMesh must not start while any of them still draws (two meshes of one tree), and the blocks' far ones must not
## stop before it has started (no tree). With `reach` the furthest a block's centre lies from the quad's:
##   the quad's far trees begin at   TREE_NEAR_M + reach + 2
##   a block's far trees end at      TREE_NEAR_M + 2 * reach + 4
## Between the two both draw the same mesh in the same place, which shows as nothing.
func _quad_task(q: Quad, f: RegionPageField) -> void:
	var t0 := Time.get_ticks_usec()
	var pg := q.page
	var gen := VoxelOverworld.new()
	gen.setup_page(design, f, overworld, seed_val + pg.id.x * 7919 + pg.id.y * 104729)
	# Block by block, with the very call a block makes: a tree on a block's edge is then the same block's here.
	var per := {}                        # species -> [4 lists of world transforms, by block]
	for bi in 4:
		var buckets := {}
		var br := Rect2(q.rect.position + Vector2(bi % 2, bi / 2) * RegionGrid.BLOCK_M, Vector2(RegionGrid.BLOCK_M, RegionGrid.BLOCK_M))
		var ko := RegionSites.keep_outs(design.grounds(), br)    # as the block's own task: no tree on a site
		gen.keep_rects = ko[0]
		gen.keep_clear = _keep_clear(ko[1], br)    # and off the roadside props and the set pieces
		gen.scatter_flora(buckets, br)
		SettlementDress.add_trees(design.sites, gen, buckets, br)
		if is_instance_valid(places):
			places.add_trees(buckets, br, func(x: float, z: float) -> float: return f.surface_at(x, z))
		_off_the_way(buckets, gen, br)
		for key: String in buckets:
			var vname := key.get_slice("|", 2)
			if not overworld.bank.is_tree(vname):
				continue
			var far_k := overworld.bank.far_scale(vname)
			vname = overworld.bank.far_key(vname)      # look-alikes share one far mesh (FLORA.md: draw calls)
			if not per.has(vname):
				per[vname] = [[], [], [], []]
			if Bank.Fine.on():
				for xp: Transform3D in buckets[key]:
					var posed := FloraField.pose(xp, true)
					posed.basis = posed.basis.scaled(Vector3.ONE * far_k)
					(per[vname][bi] as Array).append(posed)
				continue
			(per[vname][bi] as Array).append_array(buckets[key] as Array)
	gen.free()
	var root := Node3D.new()
	root.name = "FarTrees_%d_%d_%d_%d" % [pg.id.x, pg.id.y, int((q.rect.position.x - RegionGrid.page_rect(pg.id).position.x) / QUAD_M), int((q.rect.position.y - RegionGrid.page_rect(pg.id).position.y) / QUAD_M)]
	var qc := Vector3(q.rect.get_center().x, 0.0, q.rect.get_center().y)
	var names := per.keys()
	names.sort()
	var ups: Array = []
	q.out["uploads"] = ups
	for vname2: String in names:
		var mesh: Mesh = overworld.bank.far_mesh_of(vname2)
		var mb: AABB = _far_boxes[vname2] if _far_boxes.has(vname2) else mesh.get_aabb()
		var boxes: Array = []
		var all: Array = []
		var whole := AABB()
		var used := 0
		for bi2 in 4:
			var list: Array = per[vname2][bi2]
			var box := AABB()
			for k in list.size():
				var w: AABB = (list[k] as Transform3D) * mb
				box = w if k == 0 else box.merge(w)
				all.append(Transform3D((list[k] as Transform3D).basis, (list[k] as Transform3D).origin - qc))
			boxes.append(box)
			if not list.is_empty():
				whole = box if used == 0 else whole.merge(box)
				used += 1
		var reach := 0.0
		for bi3 in 4:
			if not (per[vname2][bi3] as Array).is_empty():
				reach = maxf(reach, (boxes[bi3] as AABB).get_center().distance_to(whole.get_center()))
		# The quad's MultiMesh first: it is in the tree before its blocks' (a visibility parent must be there when its
		# children enter, or they never find it), and out of it after them (_step_unhang takes the last child first).
		if Bank.Fine.on():
			# Fine far trees fold away tree by tree where the middle mesh stands (FloraField.FAR_HIDE); the field draws them
			# with every other quad's, one MultiMesh a species.
			var fb := PackedFloat32Array()
			for bi5 in 4:
				var pk5 := FloraField.packs(per[vname2][bi5])
				for ck5: Vector2i in pk5:
					fb.append_array(pk5[ck5])
			if not q.out.has("far"):
				q.out["far"] = {}
			q.out["far"][vname2] = fb
			continue
		if used > 1:
			var far := _mmi(root, "%s_far" % vname2, mesh, all, [], ups)
			far.position = qc
			far.visibility_range_begin = VoxelOverworld.TREE_NEAR_M + reach + 2.0
		for bi4 in 4:
			var list2: Array = per[vname2][bi4]
			if list2.is_empty():
				continue
			var bc := Vector3(q.rect.position.x + (float(bi4 % 2) + 0.5) * RegionGrid.BLOCK_M, 0.0, q.rect.position.y + (float(bi4 / 2) + 0.5) * RegionGrid.BLOCK_M)
			var rel: Array = []
			for xf2: Transform3D in list2:
				rel.append(Transform3D(xf2.basis, xf2.origin - bc))
			var mid := _mmi(root, "%s_far_b%d" % [vname2, bi4], mesh, rel, [], ups)
			mid.position = bc
			mid.visibility_range_begin = VoxelOverworld.TREE_NEAR_M
			if used > 1:
				mid.visibility_range_end = VoxelOverworld.TREE_NEAR_M + 2.0 * reach + 4.0
				# far_tree_parent: drawn only while the quad's MultiMesh is not, because the camera is nearer its
				# centre than its begin (the engine's HLOD rule, decided per camera each frame). Where the quad's
				# draws, it holds these very trees with the same mesh, so a block's middle trees are never drawn twice
				# and never missing; the end above stays as the bound it always was.
				if far_tree_parent:
					mid.visibility_parent = NodePath("../%s_far" % vname2)
	q.out["root"] = root
	q.out["ms"] = (Time.get_ticks_usec() - t0) / 1000.0


# ------------------------------------------------------------------ commit and release, in main-thread steps

## A block's commit, in steps that each stay near a millisecond: its ground collision a quarter a step (a height map's
## tree is built where the physics server runs, the main thread), then the body; its flora boxes SHAPES_PER_STEP a
## step on bodies of at most SHAPES_PER_BODY boxes, each body added in a step of its own; its decks; its meshes'
## buffers, one mesh or MultiMesh a step within the frame's upload budget; then the root shown in one step.
## The body of the rock on the block's steep ground (RockBody): one mesh in the ground's own material, convex shapes for what holds a
## man. The beds are walked on as they are drawn (_step_rock_faces). A journey begun before ground 4 keeps its bare slopes.
func _rock(b: Block, gen: VoxelOverworld, heights: PackedFloat32Array, root: Node3D, ups: Array) -> void:
	if not design.broken_sides or not RockBody.on:
		return
	var clear: Array = gen.keep_clear.duplicate()
	for w: Dictionary in design.falls:
		clear.append(Vector3((w["pos"] as Vector2).x, (w["pos"] as Vector2).y, 14.0))
	var near: Array = clear.filter(func(c: Vector3) -> bool: return b.rect.grow(c.z + 12.0).has_point(Vector2(c.x, c.y)))      # (its room is asked for beyond the border too)
	# The height shape's numbers are in its own cells of half a metre (_plan_commit scales it): taken for metres, the rock hung over the hill.
	var metres := heights.duplicate()
	for k in metres.size():
		metres[k] *= ROCK_UNIT
	var got := RockBody.build(b.page.field, b.rect, metres, NODES, gen.keep_rects, near, seed_val)
	if got.is_empty():
		return
	b.out["rock_cover"] = got["cover"]
	b.out["rock_spots"] = got["spots"]
	b.out["rock"] = got["shapes"]
	b.out["rock_faces"] = got["faces"]
	b.out["rock_told"] = [got["ledges"], got["stones"], got["outcrops"]]
	if not visuals:
		return
	var mi := _mesh_node(got["arrays"] as Array, _page_mat if is_instance_valid(_page_mat) else overworld.terrain_material(), "Rock", Vector3.ZERO, ups)
	root.add_child(mi)
	b.relief.append({"mi": mi, "half": RegionGrid.BLOCK_M * 0.5, "centre": Vector3(b.rect.get_center().x, 0.0, b.rect.get_center().y)})


## The beds of one square, walked on as they are drawn.
func _step_rock_faces(body: StaticBody3D, tris: PackedVector3Array) -> void:
	var sh := ConcavePolygonShape3D.new()
	sh.set_faces(tris)
	body.shape_owner_add_shape(body.create_shape_owner(body), sh)


func _step_rock_shapes(body: StaticBody3D, list: Array) -> void:
	for rec: Array in list:
		var o := body.create_shape_owner(body)
		body.shape_owner_add_shape(o, VoxelOverworld.Bank.shape_of(rec[0], true, rec[2]))
		body.shape_owner_set_transform(o, rec[1])


func _plan_commit(b: Block) -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground_%d_%d_%d_%d" % [b.page.id.x, b.page.id.y, b.at.x, b.at.y]
	ground.collision_layer = 1
	ground.collision_mask = 0
	ground.position = Vector3(b.rect.get_center().x, 0.0, b.rect.get_center().y)
	var made: Array[StaticBody3D] = [ground]
	b.out["new_bodies"] = made
	b.steps = []
	for q in GROUND_PIECES:
		b.steps.append(_step_ground_quarter.bind(b, ground, q))
	b.steps.append(_step_ground_shape.bind(b, ground))
	var boxes: Dictionary = b.out["boxes"]
	var tks := boxes.keys()
	tks.sort()
	for tk: int in tks:
		var firm: Array = []
		var open: Array = []                 # what a shot flies through hangs on bodies of its own (VoxelFloraBank.SHOTS_PASS)
		for rec: Array in boxes[tk]:
			(open if rec.size() > 3 and bool(rec[3]) else firm).append(rec)
		var nth := 0
		for list: Array in [firm, open]:
			for c0 in range(0, list.size(), SHAPES_PER_BODY):
				var body := StaticBody3D.new()
				body.name = "Flora_%d_%d" % [tk, nth]
				body.set_meta(SoundFacts.NO_ROOM, true)        # (the name is lost where two blocks have the same one)
				nth += 1
				body.collision_mask = 0
				if is_same(list, open):
					body.set_meta(VoxelOverworld.Bank.SHOTS_PASS, true)
				made.append(body)
				var part := list.slice(c0, mini(c0 + SHAPES_PER_BODY, list.size()))
				for k in range(0, part.size(), SHAPES_PER_STEP):
					b.steps.append(_step_flora_shapes.bind(body, part, k))
				b.steps.append(_step_add_body.bind(b, body))
	for tris: PackedVector3Array in b.out.get("rock_faces", []):
		var beds := StaticBody3D.new()
		beds.name = "Beds"
		beds.set_meta(&"rock_beds", true)
		beds.set_meta(SoundFacts.NO_ROOM, true)
		beds.collision_mask = 0
		made.append(beds)
		b.steps.append(_step_rock_faces.bind(beds, tris))
		b.steps.append(_step_add_body.bind(b, beds))
	var rock: Array = b.out.get("rock", [])
	for c0 in range(0, rock.size(), ROCKS_PER_BODY):
		var stone := StaticBody3D.new()
		stone.name = "Rock_%d" % c0
		stone.set_meta(SoundFacts.NO_ROOM, true)
		stone.collision_mask = 0
		made.append(stone)
		b.steps.append(_step_rock_shapes.bind(stone, rock.slice(c0, c0 + ROCKS_PER_BODY)))
		b.steps.append(_step_add_body.bind(b, stone))
	if b.out.get("roadside_body") is StaticBody3D:     # cloud L roadside: its props' body, as a flora body
		var rb: StaticBody3D = b.out["roadside_body"]
		made.append(rb)
		b.steps.append(_step_add_body.bind(b, rb))
	for bg: Dictionary in _decks_of(b):
		b.steps.append(_step_deck_body.bind(b, bg))
	for up: Array in b.out.get("uploads", []):
		b.steps.append(_step_upload.bind(up))
	b.steps.append(_step_show.bind(b))
	b.steps.append(_step_show_kids.bind(b, 0))


## The block's 257 x 257 collision heights as GROUND_PIECES pieces, 2 across and 4 down: 129 x 65 nodes each,
## sharing their edge rows, cut on the worker; the main-thread step then only hands one to the physics server (whose
## height-map tree is built there: a 129 x 129 quarter was up to 2.5 ms, 99 times in 100, on a busy 4-core box).
const GROUND_PIECES := 8
const PIECE_W := (NODES - 1) / 2         # cells across a piece
const PIECE_D := (NODES - 1) / 4         # cells down a piece

static func _quarters(col: PackedFloat32Array) -> Array:
	var out: Array = []
	for q in GROUND_PIECES:
		var qx := q % 2
		var qz := q / 2
		var data := PackedFloat32Array()
		data.resize((PIECE_W + 1) * (PIECE_D + 1))
		for j in PIECE_D + 1:
			var row := (qz * PIECE_D + j) * NODES + qx * PIECE_W
			for i in PIECE_W + 1:
				data[j * (PIECE_W + 1) + i] = col[row + i]
		out.append(data)
	return out


## A piece of the block's ground collision (129 x 65 nodes, sharing its edge rows with its neighbours): the same
## heights as one 257 x 257 map, so the same ground to a ray or a body.
func _step_ground_quarter(b: Block, body: StaticBody3D, q: int) -> void:
	var qx := q % 2
	var qz := q / 2
	var shape := HeightMapShape3D.new()
	shape.map_width = PIECE_W + 1
	shape.map_depth = PIECE_D + 1
	shape.map_data = (b.out["col_q"] as Array)[q]
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(0.5, 0.5, 0.5)
	# Its centre, in the body's frame (the block's centre; nodes are 0.5 m apart).
	cs.position = Vector3((float(qx) + 0.5) * float(PIECE_W) * 0.5 - float(NODES - 1) * 0.25, 0.0, (float(qz) + 0.5) * float(PIECE_D) * 0.5 - float(NODES - 1) * 0.25)
	body.add_child(cs)


func _step_ground_shape(b: Block, body: StaticBody3D) -> void:
	add_child(body)
	b.bodies.append(body)
	b.ground_live = true
	_set_fence(b, false)


## One mesh's or MultiMesh's buffers to the rendering server, here on the main thread within the frame's budget (made
## on a worker they would all reach it in the next frame's flush at once). [MeshInstance3D, [[arrays, material]],
## bytes] or [MultiMesh, instance count, buffer, bytes].
func _step_upload(up: Array) -> void:
	if up[0] is ArrayMesh and (up[0] as ArrayMesh).get_surface_count() > 0:
		return                               # a shared mesh another site has filled
	_up_batch.append(up)
	_frame_bytes += int(up[up.size() - 1])
	stats["upload_bytes"] = int(stats.get("upload_bytes", 0)) + int(up[up.size() - 1])


## This frame's uploads, made on a worker (the mesh arrays packed into the renderer's format there): the rendering
## server takes them in the next frame's flush, at most upload_budget_bytes (and one mesh) a frame.
func _dispatch_uploads() -> void:
	if _up_batch.is_empty():
		return
	var batch := _up_batch
	_up_batch = []
	_up_task = WorkerThreadPool.add_task(func() -> void:
		for up: Array in batch:
			upload(up), true, "region uploads")


## An upload waits while the last frame's are at work or this frame's budget is spent; a step that shows waits until
## every upload before it is made (this frame's are made after the steps, on a worker).
func _must_wait(step: Callable) -> bool:
	var m := step.get_method()
	if m in _UPLOADS:
		return _uploading() or _frame_bytes >= upload_budget_bytes * (HELD_UPLOADS if _all_held and held_reads else 1)
	if m in _SHOWS:
		return _uploading() or not _up_batch.is_empty()
	return false


## True while an upload task is at work: a step that uploads or shows waits for it.
func _uploading() -> bool:
	if _up_task < 0:
		return false
	if not WorkerThreadPool.is_task_completed(_up_task):
		return true
	WorkerThreadPool.wait_for_task_completion(_up_task)
	_up_task = -1
	return false


static func upload(up: Array) -> void:
	if up[0] is MeshInstance3D:
		var mesh := ArrayMesh.new()
		for sf: Array in up[1]:
			var pack := sf.size() > 3              # _packed
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sf[0] as Array, [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES if pack else 0)
			mesh.surface_set_material(mesh.get_surface_count() - 1, sf[1] as Material)
			if pack:
				mesh.custom_aabb = sf[3]
		(up[0] as MeshInstance3D).mesh = mesh
	elif up[0] is ArrayMesh:
		# A building variant's shared mesh (RegionSites._instance_layer): filled by the first site that brings it.
		var shared: ArrayMesh = up[0]
		if shared.get_surface_count() == 0:
			for a: Array in up[1]:
				shared.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				shared.surface_set_material(shared.get_surface_count() - 1, up[2] as Material)
	else:
		var mm: MultiMesh = up[0]
		if up.size() > 4:
			mm.mesh = up[3]                  # set after its surfaces are there, so the bounds are the houses'
		mm.instance_count = int(up[1])
		mm.buffer = up[2]


## Buffer bytes of mesh arrays, roughly as the renderer stores them (position 12, normal 4, colour 4, UVs 8 each,
## indices 4): what the upload budget counts.
static func arrays_bytes(a: Array) -> int:
	var nv := (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var per := 12 + 4 + (4 if typeof(a[Mesh.ARRAY_COLOR]) != TYPE_NIL else 0) + (8 if typeof(a[Mesh.ARRAY_TEX_UV]) != TYPE_NIL else 0) + (8 if typeof(a[Mesh.ARRAY_TEX_UV2]) != TYPE_NIL else 0)
	var ni := (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if typeof(a[Mesh.ARRAY_INDEX]) != TYPE_NIL else 0
	return nv * per + ni * 4


## `mi`'s mesh, from `surfaces` ([[arrays, material]]), made now (`ups` null) or in an upload step (`ups` collects it).
static func pend_mesh(mi: MeshInstance3D, surfaces: Array, ups: Variant) -> void:
	var bytes := 0
	for sf: Array in surfaces:
		bytes += arrays_bytes(sf[0] as Array)
	var up := [mi, surfaces, bytes]
	if typeof(ups) == TYPE_NIL:
		upload(up)
	else:
		(ups as Array).append(up)


## A Kit.Batch's surfaces as commit() would make them: [[opaque arrays, mat, false], [glow arrays, glow_mat, true]].
static func batch_surfaces(bt: Kit.Batch, mat: Material, glow_mat: Material) -> Array:
	var out: Array = []
	for g in 2:
		var v: PackedVector3Array = bt.gv if g == 1 else bt.v
		if v.is_empty():
			continue
		var a: Array = []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = bt.gn if g == 1 else bt.n
		a[Mesh.ARRAY_COLOR] = bt.gc if g == 1 else bt.c
		a[Mesh.ARRAY_TEX_UV] = bt.guv if g == 1 else bt.uv
		a[Mesh.ARRAY_TEX_UV2] = bt.guv2 if g == 1 else bt.uv2
		a[Mesh.ARRAY_INDEX] = bt.gix if g == 1 else bt.ix
		out.append([a, glow_mat if g == 1 else mat, g == 1])
	return out


func _step_flora_shapes(body: StaticBody3D, list: Array, from: int) -> void:
	for k in range(from, mini(from + SHAPES_PER_STEP, list.size())):
		var rec: Array = list[k]
		if not _shapes.has(rec[0]):
			_shapes[rec[0]] = VoxelOverworld.Bank.shape_of(rec[1], rec.size() > 4 and bool(rec[4]), rec[5] if rec.size() > 5 else PackedVector3Array())
		var o := body.create_shape_owner(body)
		body.shape_owner_add_shape(o, _shapes[rec[0]] as Shape3D)
		body.shape_owner_set_transform(o, rec[2])


## What plant a box on a flora body is (its shape's key: variant, box, size), "" for any other shape. For tests and tools.
func plant_of(sh: Shape3D) -> String:
	for key: String in _shapes:
		if _shapes[key] == sh:
			return key
	return ""


func _step_add_body(b: Block, body: StaticBody3D) -> void:
	add_child(body)
	b.bodies.append(body)


func _step_deck_body(b: Block, bg: Dictionary) -> void:
	var p: Vector2 = bg["pos"]
	var d: Vector2 = bg["dir"]
	var body := _box(Vector3(p.x, float(bg["deck_y"]) - 0.25, p.y), Vector3(float(bg["half_len"]) * 2.0, 0.5, float(bg["half_width"]) * 2.0), "Deck_%s" % String(bg["id"]))
	body.basis = Basis(Vector3(d.x, 0.0, d.y), Vector3.UP, Vector3(-d.y, 0.0, d.x))
	b.bodies.append(body)
	for side: float in ([] if bg.has("jetty") else [-1.0, 1.0]):                      # its rails hold a rider and a horse
		var at := p + Vector2(-d.y, d.x) * side * (float(bg["half_width"]) - 0.06)
		var rail := _box(Vector3(at.x, float(bg["deck_y"]) + 0.55, at.y), Vector3(float(bg["half_len"]) * 2.0, 1.1, 0.16), "Rail_%s_%d" % [String(bg["id"]), int(side)])
		rail.basis = body.basis
		b.bodies.append(rail)


## Which blocks are shown, for the ground shader: past them the far ground rises from under the live ground to its own true
## height, with its lakes at their level and its trees on it. One texel a block; Belorgard's square is always shown.
const COVER_N := 512                  # cells across a block
const COVER_LAYERS := 90              # blocks that can be shown at once (9 x 9 within unload_m, and some)
var _cover_map: Texture2DArray = null
var _cover_free: Array[int] = []
var _cover_wait: Array = []           # [block, its covers]: shown while no layer was free
var _shown_img: Image = null
var _shown_tex: ImageTexture = null
var _shown_rect := Rect2()

func _shown_start() -> void:
	_shown_rect = RegionGrid.page_rect(Vector2i.ZERO)
	for p: Vector2i in open_pages:
		_shown_rect = _shown_rect.merge(RegionGrid.page_rect(p))
	_shown_img = Image.create_empty(int(_shown_rect.size.x / RegionGrid.BLOCK_M), int(_shown_rect.size.y / RegionGrid.BLOCK_M), false, Image.FORMAT_RG8)
	_shown_img.fill_rect(Rect2i(_shown_at(RegionGrid.page_rect(Vector2i.ZERO)), Vector2i.ONE * int(RegionGrid.PAGE_M / RegionGrid.BLOCK_M)), Color.RED)
	_shown_tex = ImageTexture.create_from_image(_shown_img)
	_page_mat.set_shader_parameter(&"shown_map", _shown_tex)
	var blank := Image.create_empty(COVER_N, COVER_N, false, Image.FORMAT_R8)
	var layers: Array[Image] = []
	for k in COVER_LAYERS:
		layers.append(blank)
		_cover_free.append(COVER_LAYERS - 1 - k)
	_cover_map = Texture2DArray.new()
	_cover_map.create_from_images(layers)
	_page_mat.set_shader_parameter(&"cover_map", _cover_map)
	if design != null and not design.drained().is_empty():
		_page_mat.set_shader_parameter(&"drained", design.drained())
	_page_mat.set_shader_parameter(&"shown_rect", Vector3(_shown_rect.position.x, _shown_rect.position.y, RegionGrid.BLOCK_M))


func _shown_at(r: Rect2) -> Vector2i:
	return Vector2i(((r.position - _shown_rect.position) / RegionGrid.BLOCK_M).round())


func _note_shown(b: Block, on: bool) -> void:
	if _shown_tex == null:
		return
	var t0 := Time.get_ticks_usec()            # on the main thread, once as a block comes or goes, never by the frame
	if on and b.cover_layer < 0 and b.out.has("cover_img"):
		_cover_wait.append([b, b.out["cover_img"]])
		b.out.erase("cover_img")
	elif not on:
		_cover_wait = _cover_wait.filter(func(w: Array) -> bool: return w[0] != b)
		if b.cover_layer >= 0:
			_cover_free.append(b.cover_layer)
			b.cover_layer = -1
	# Set down far off, he has the blocks of both places shown for a while, more than there are layers: who had none then kept its
	# covers' square edges for good. The first that waits takes the next layer that comes free.
	while not _cover_wait.is_empty() and not _cover_free.is_empty():
		var next: Array = _cover_wait.pop_front()
		var nb: Block = next[0]
		nb.cover_layer = _cover_free.pop_back()
		_cover_map.update_layer(next[1], nb.cover_layer)
		if nb != b:
			_mark_shown(nb, true)
	_mark_shown(b, on)
	_shown_tex.update(_shown_img)
	_note_step("_note_shown", Time.get_ticks_usec() - t0)


func _mark_shown(b: Block, on: bool) -> void:
	var px := Color.RED if on else Color.BLACK                      # red: shown; green: its layer of plant cover
	px.g = float(b.cover_layer + 1) / 255.0
	_shown_img.set_pixelv(_shown_at(b.rect), px)


func _step_show(b: Block) -> void:
	b.root = b.out["root"]
	b.rock_cover = b.out.get("rock_cover", PackedByteArray())
	b.rock_spots = b.out.get("rock_spots", PackedVector3Array())
	if not b.rock_cover.is_empty():
		rock_shown.emit(b.rect)
	add_child(b.root)
	var hash: Dictionary = b.out["hash"]
	for vname: String in hash:
		overworld.add_shadow_trees(vname, hash[vname])
	b.trees = hash
	b.packs = b.out.get("packs", {})
	if overworld.field_nodes != null:
		for pv: String in b.packs:
			overworld.field_nodes.add(pv, b.packs[pv])
	if not b.packs.is_empty():
		trees_shown.emit(b.rect)
	overworld._relief_tiles.append_array(b.relief)
	_casters.append_array(b.casters)


## A block's covers as one byte a cell (material * 4 + shade), for the shader to fray their edges with (a worker).
static func _cover_image(f: RegionPageField, at: Vector2i) -> Image:
	var out := PackedByteArray()
	for j in 2:
		var left: PackedByteArray = f.tiles_m[(at.y * 2 + j) * F.TILES + at.x * 2]
		var right: PackedByteArray = f.tiles_m[(at.y * 2 + j) * F.TILES + at.x * 2 + 1]
		for r in F.TILE:
			out.append_array(left.slice(r * F.TILE, (r + 1) * F.TILE))
			out.append_array(right.slice(r * F.TILE, (r + 1) * F.TILE))
	return Image.create_from_data(COVER_N, COVER_N, false, Image.FORMAT_R8, out)


## The block's meshes into the tree from child `from` on, for at most PIECE_US (at least one); the rest in a step of
## their own, next. Their buffers were all uploaded before _step_show (_must_wait), so a node shows whole.
func _step_show_kids(b: Block, from: int) -> void:
	var kids: Array = b.out["kids"]
	var t0 := Time.get_ticks_usec()
	var k := from
	while k < kids.size():
		b.root.add_child(kids[k] as Node)
		k += 1
		if Time.get_ticks_usec() - t0 > PIECE_US:
			break
	if k < kids.size():
		b.steps.push_front(_step_show_kids.bind(b, k))
	else:
		_note_shown(b, true)


func _plan_free(b: Block) -> void:
	b.state = FREEING
	b.ground_live = false
	_set_fence(b, true)
	for run in b.runs:
		if run.fence != null:
			run.fence.queue_free()
			run.fence = null
			run.boxed.clear()
	b.steps = [_step_hide.bind(b), _step_free_kids.bind(b)]
	for body in b.bodies:
		b.steps.append(_step_free_body.bind(body))
	b.bodies = []


func _step_hide(b: Block) -> void:
	_note_shown(b, false)
	for vname: String in b.trees:
		overworld.remove_shadow_trees(vname, b.trees[vname])
	if overworld.field_nodes != null:
		for pv: String in b.packs:
			overworld.field_nodes.remove(pv, b.packs[pv])
	b.packs = {}
	_unhung_vals.append(b.trees)              # thousands of transforms: given back on a worker
	b.trees = {}
	if not b.relief.is_empty():
		# By the tile's node, in one pass (erase() compared whole Dictionaries against every entry, once a tile).
		var gone := {}
		for rec: Dictionary in b.relief:
			gone[rec["mi"]] = true
		var keep: Array = []
		for rec2: Dictionary in overworld._relief_tiles:
			if not gone.has(rec2.get("mi")):
				keep.append(rec2)
		overworld._relief_tiles.assign(keep)
	b.relief = []
	b.rock_cover = PackedByteArray()
	b.rock_spots = PackedVector3Array()
	if not b.casters.is_empty():
		var gone2 := {}
		for rec3: Dictionary in b.casters:
			gone2[rec3["mi"]] = true
		var keep2: Array = []
		for rec4: Dictionary in _casters:
			if not gone2.has(rec4.get("mi")):
				keep2.append(rec4)
		_casters.assign(keep2)
	b.casters = []
	for run in b.runs:
		if run.state == LIVE:
			run.state = IDLE
			# Out of sight in the step that shows its silhouette: its nodes leave the tree over the next frames, and until then
			# it stood there twice (test_country_holds C5).
			var node := b.root.get_node_or_null(NodePath("Site_%s" % String(run.st["id"]))) as Node3D if b.root != null else null
			if node != null:
				node.visible = false
	if not b.runs.is_empty():
		_apply_site_mask(b.page.id)


## The block's nodes out of the tree, the last child first, for at most PIECE_US a step (at least one node; a site
## of many parts a few of its own children at a time); the root with the last of them. Out of the tree they are freed
## on a worker (_free_unhung): leaving the tree is the main thread's part (each node's rendering instance), freeing
## their meshes and buffers is not.
func _step_free_kids(b: Block) -> void:
	var t0 := Time.get_ticks_usec()
	while b.root.get_child_count() > 0:
		var ch := b.root.get_child(b.root.get_child_count() - 1)
		if ch.get_child_count() > 8:           # a site of many parts: its own children first, a few at a time
			while ch.get_child_count() > 0 and Time.get_ticks_usec() - t0 <= PIECE_US:
				var gc := ch.get_child(ch.get_child_count() - 1)
				ch.remove_child(gc)
				_unhung.append(gc)
			if ch.get_child_count() > 0:
				b.steps.push_front(_step_free_kids.bind(b))
				return
		b.root.remove_child(ch)
		_unhung.append(ch)
		if Time.get_ticks_usec() - t0 > PIECE_US:
			b.steps.push_front(_step_free_kids.bind(b))
			return
	remove_child(b.root)
	_unhung.append(b.root)
	b.root = null
	_free_unhung()


func _step_free_body(body: StaticBody3D) -> void:
	if body.get_child_count() == 0:          # a flora body: thousands of shapes hung on it directly
		VoxelOverworld.release_shapes(body)
	body.free()


# ------------------------------------------------------------------ fences

func _set_fence(b: Block, on: bool) -> void:
	if on and b.fence == null:
		b.fence = _box(Vector3(b.rect.get_center().x, 10.0, b.rect.get_center().y), Vector3(b.rect.size.x, FENCE_H, b.rect.size.y), "Fence")
	elif not on and b.fence != null:
		b.fence.queue_free()
		b.fence = null


func _box(c: Vector3, size: Vector3, node_name: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.position = c
	if not node_name.begins_with("Deck_"):              # the unseen fences and walls: nobody hears a room there
		body.set_meta(SoundFacts.NO_ROOM, true)
	add_child(body)
	return body


## The unseen wall round the valley: four boxes just outside the playable square, in the first rise past the plan's
## bounds, where the ground is already too steep to climb (a pass or the river's gorge is closed by the wall alone).
func _build_outer_walls() -> void:
	var r := design.playable()
	var c := r.get_center()
	var far := r.size.x * 0.5 + 1.0
	for side: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var at := Vector3(c.x + float(side.x) * far, 60.0, c.y + float(side.y) * far)
		_box(at, Vector3(2.0 if side.x != 0 else r.size.x + 4.0, 260.0, 2.0 if side.y != 0 else r.size.y + 4.0), "Wall")


func _log(s: String) -> void:
	log_lines.append("%d %s" % [Time.get_ticks_msec(), s])
	if log_lines.size() > NOTES:
		log_lines.pop_front()


## One more measurement of its kind in `stats`, the newest NOTES of them.
func _note(kind: String, v: Variant) -> void:
	var a: Array = stats.get_or_add(kind, [])
	a.append(v)
	if a.size() > NOTES:
		a.pop_front()


## Water that lies between the corners of a far cell. A cell knew its water at its four corners alone, 8 m apart: a pool of 3 to
## 7 m, or the arm of a mire, that touched none of them was meadow from afar and a pool once its block came in. Such a cell is laid
## in quads of 2 m instead, on the same two planes, each corner with the water that is there. What a side of the cell shows is
## settled by that side alone, so both cells at it (and both pages) agree.
class FarWet:
	const N := 4                       # quads a side of such a cell
	const MISSED := -0.15              # the cell says dry by more than this where water stands
	const DRY := -0.5                  # told where no water is near
	const NONE := -INF
	var d: RegionDesign
	var x00 := 0.0
	var z00 := 0.0
	var cell := FAR_CELL               # the page's cells
	var fine := 0                      # nodes a side of the lattice, a quarter of a cell apart
	var deep := PackedFloat64Array()   # water over the ground there, NONE without any; NAN not asked yet
	var level := PackedFloat64Array()
	var own := PackedByteArray()       # of the cell last asked about: the nodes that tell their own water
	var nv := PackedFloat64Array()

	func _init(p_d: RegionDesign, p_x00: float, p_z00: float, S: int, p_cell := FAR_CELL) -> void:
		d = p_d
		cell = p_cell
		x00 = p_x00
		z00 = p_z00
		fine = (S - 1) * N / 2 + 1
		deep.resize(fine * fine)
		deep.fill(NAN)
		level.resize(fine * fine)
		own.resize((N + 1) * (N + 1))
		nv.resize(RegionDesign.O_N)

	func at(a: int, b: int) -> float:
		var q := b * fine + a
		if not is_nan(deep[q]):
			return deep[q]
		var x := x00 + float(a) * cell / float(N)
		var z := z00 + float(b) * cell / float(N)
		var w := RegionDesign.NO_WATER
		var ground := 0.0
		if maxf(absf(x), absf(z)) > RegionDesign.HALF_B:
			if is_instance_valid(d.native):
				var o: PackedFloat64Array = d.native.call(&"node_values", x, z)
				ground = o[0]
				w = o[RegionDesign.O_WATER + 1]
			else:
				ground = d.node(x, z, nv)
				w = nv[RegionDesign.O_WATER]
		level[q] = w
		deep[q] = w - ground if w > RegionDesign.NO_WATER else NONE
		return deep[q]

	## What the cell's two triangles say `fx`, `fz` of the way across it.
	static func on(a: float, b: float, c: float, e: float, fx: float, fz: float) -> float:
		return a * (1.0 - fx) + b * (fx - fz) + c * fz if fx >= fz else a * (1.0 - fz) + c * fx + e * (fz - fx)

	func missed(i: int, j: int, a: float, b: float, c: float, e: float) -> bool:
		var a0 := i * N
		var b0 := j * N
		# Any water about? Its level is told past its edge, so nodes 4 m apart cannot step over it.
		var near := false
		for q in 9:
			near = near or at(a0 + (q % 3) * N / 2, b0 + (q / 3) * N / 2) > NONE
		if not near:
			return false
		own.fill(0)
		var any := false
		for side in 4:
			var hit := false
			for k in range(1, N):
				var s: Vector2i = [Vector2i(k, 0), Vector2i(N, k), Vector2i(k, N), Vector2i(0, k)][side]
				hit = hit or (at(a0 + s.x, b0 + s.y) > 0.05 and on(a, b, c, e, float(s.x) / N, float(s.y) / N) < MISSED)
			if hit:
				any = true
				for k2 in range(1, N):
					var s2: Vector2i = [Vector2i(k2, 0), Vector2i(N, k2), Vector2i(k2, N), Vector2i(0, k2)][side]
					own[s2.y * (N + 1) + s2.x] = 1
		for v in range(1, N):
			for u in range(1, N):
				any = any or (at(a0 + u, b0 + v) > 0.05 and on(a, b, c, e, float(u) / N, float(v) / N) < MISSED)
		if any:
			for v2 in range(1, N):
				for u2 in range(1, N):
					own[v2 * (N + 1) + u2] = 1
		return any

	## The last cell of these arrays, the one just asked about, taken back and laid again in N x N quads.
	func split(i: int, j: int, v: PackedVector3Array, nr: PackedVector3Array, cl: PackedColorArray, uv: PackedVector2Array, uv2: PackedVector2Array, ix: PackedInt32Array) -> void:
		var o := v.size() - 4
		var p: Array[PackedFloat64Array] = []                 # at each corner of the cell: y, normal, colour, UV, UV2
		for k in 4:
			p.append(PackedFloat64Array([v[o + k].y, nr[o + k].x, nr[o + k].y, nr[o + k].z, cl[o + k].r, cl[o + k].g, cl[o + k].b, cl[o + k].a, uv[o + k].x, uv[o + k].y, uv2[o + k].x, uv2[o + k].y]))
		var x0 := v[o].x
		var z0 := v[o].z
		v.resize(o)
		nr.resize(o)
		cl.resize(o)
		uv.resize(o)
		uv2.resize(o)
		for b in N:
			for a in N:
				for k in 4:
					var u := a + (1 if k == 1 or k == 2 else 0)
					var w := b + (k >> 1)
					var fx := float(u) / N
					var fz := float(w) / N
					var t := PackedFloat64Array()
					for m in 12:
						t.append(on(p[0][m], p[1][m], p[2][m], p[3][m], fx, fz))
					if own[w * (N + 1) + u] == 1:
						var dp := at(i * N + u, j * N + w)
						t[10] = clampf(dp, -8.0, 4.0) if dp > NONE else DRY
						if dp > 0.0:
							t[9] = FAR_KIND + clampf(level[(j * N + w) * fine + i * N + u] - t[0], 0.0, FAR_RISE_MAX)
					v.append(Vector3(x0 + fx * cell, t[0], z0 + fz * cell))
					nr.append(Vector3(t[1], t[2], t[3]).normalized())
					cl.append(Color(t[4], t[5], t[6], t[7]))
					uv.append(Vector2(t[8], t[9]))
					uv2.append(Vector2(t[10], t[11]))
				var n := v.size() - 4
				ix.append_array(PackedInt32Array([n, n + 1, n + 2, n, n + 2, n + 3]))
