extends "res://scenes/dungeon/dungeon.gd"
## M2 playable: "One Evening at the Inn" (GAME_PLAN §6 M2). The existing dense dungeon (scenes/dungeon, reused as
## is) with the Sunken Flagon alive: the player (1st and 3rd person), nine inn regulars with traits, quirks, memory,
## topic dialogue and barks, combat, Flame / Tide / Storm on a MatterSim region over the whole inn, the crime chain,
## the OPENING arrival script, a minimal HUD and a pause / settings menu.
##
## What this scene changes about the dungeon (presentation and set dressing only; builders untouched):
##   - the inn interior (REGION_LO..REGION_HI) is carved out of the world volume into a live MatterRegion; its
##     meshes and collision come from InnMatterView (backface collision on, like every voxel collision here);
##   - guest room 3's door is a voxel plank door in that region (it can burn) instead of a swinging leaf;
##   - a water butt by the bar (bucket source for firefighting, owner decision 8) and a gibbet in the hall in view
##     of the inn door (the dark POI of docs/OPENING.md);
##   - the static patrons and the innkeeper puppet are replaced by living RigActors (InnBubble / InnNpc);
##   - the free camera and the old walker are gone: the player's PlayerController owns the cameras.
## Fall-through protection (docs/BACKLOG.md "Fall-through", ported from spikes/rig; tested by tests/test_fall.gd):
##   - collision for everything drawn: the dungeon's chunks all get collision before anyone appears (_build_meshes),
##     the live inn region streams nearest-first (InnMatterView.stream: the chunks round the spawn and every body
##     first, the rest on worker threads), and burned or fallen voxels rebuild their chunk's collision (no hole, no
##     phantom wall);
##   - a fence and a hold while chunks build, per player slot (InnBubble);
##   - edge walls round the dungeon volume, and a safety net per body: below the kill plane, outside the volume, or
##     sunk 0.25 m into solid voxels -> back to its last safe floor spot, logged to user://fall_log.txt (FallNet).
## Command line (after `--`): `--test-sweep [minutes=N] [seed=S]` runs tests/fall_sweep.gd in this scene with two
## scripted player slots and quits with its result (0 = pass); controls for the fall test: `nocover` (no region
## collision), `nofence` (with `slowbuild`), `norebuild` (burned voxels keep their collision), `nonet`.

const BubbleT := preload("res://scenes/inn/inn_bubble.gd")
const ViewT := preload("res://scenes/inn/inn_matter_view.gd")
const HudT := preload("res://scenes/inn/inn_hud.gd")
const MenuT := preload("res://scenes/inn/pause_menu.gd")
const PrefsT := preload("res://scenes/inn/player_prefs.gd")
const ProcessPriorityT := preload("res://core/process_priority.gd")
const DataRootT := preload("res://core/data_root.gd")

const REGION_LO := Vector3i(112, 40, 384)
const REGION_HI := Vector3i(368, 176, 600)      # exclusive; includes the inn ceiling, so the region bakes enclosed
const SPAWN_V := Vector3(200.5, DungeonBuilder.FY, 344.5)       # tunnel C, a few steps outside the inn door, facing in
const DOOR_IN_V := Vector3(200.5, DungeonBuilder.FY, 404.5)     # just inside the entrance (arrivals)
## The arrival view: into the inn, turned 20 degrees toward the bar and the room's middle. Straight ahead put Tobble's
## back (his seat is the world plan's "sleeper", at the near end of the long table) in the centre of the first frame
## (BACKLOG M2 follow-up, capture 01); now the room reads first and he sits to the left of it.
## M2 recheck 12-11: at 0.35 from z 360.5 his back still covered 36% of the frame's centre (the middle 30% x 30%) at
## 3.5 m; from a metre further out (z 344.5) at 0.5 he covers 11% at 4.2 m, under 5% of the frame
## (gate: test_followups F4, control `oldspawn`).
const SPAWN_YAW := 0.5
const OLD_SPAWN_V := Vector3(200.5, DungeonBuilder.FY, 360.5)   # control `oldspawn`
const OLD_SPAWN_YAW := 0.35
const STRONG_DOOR_NO := 3                        # guest room 3: Marta's strongroom, locked; burnable
const BUTT := Vector3i(280, DungeonBuilder.FY, 512)             # water butt (lo corner), 12 x 12 x 11
const BUTT_STAND_V := Vector3(285.5, DungeonBuilder.FY, 505.0)  # open floor on its north side: where a fetcher fills
const STAIR_FOOT_V := Vector3(227.5, DungeonBuilder.FY, 460.0)  # in front of the stair's newel posts
const STAIR_TOP_V := Vector3(227.5, DungeonInn.DECK_Y, 548.0)   # on the balcony where the stair arrives
const GIBBET := Vector3i(212, DungeonBuilder.FY, 262)           # the post: in the hall, in line with tunnel C
## The gibbet's arm reaches west (-1), so the cage hangs in the middle of the view back down tunnel C from the
## inn door (reaching east, it hid behind a pillar at the edge of the frame).
const GIBBET_ARM := -1
const STRONGBOX_V := Vector3(314.5, DungeonInn.DECK_Y, 600.5)

const SPELLS := [
	{name = "Flame", bolt = "ember_dart", touch = "kindle", color = Color(1.0, 0.55, 0.2)},
	{name = "Tide", bolt = "water_jet", touch = "douse", color = Color(0.35, 0.65, 1.0)},
	{name = "Storm", bolt = "lightning", touch = "spark", color = Color(0.75, 0.8, 1.0)},
]

var auto_local_player := true                    # tests set false and join scripted players
## World config (host-owned, MULTIPLAYER_READY rule 10): knob overrides over the schema defaults. Set before the scene
## enters the tree; ONE resolution (resolved_knobs) feeds both the matter registry (built first, in _make_region) and
## the Bubble's store, so a world override reaches magic.fire_spread_rate too (BACKLOG M2 follow-up).
var knob_overrides := {}
var fire_spread_applied := 1.0                   # the magic.fire_spread_rate the region was built with (tests)
var local_name := "Wayfarer"
var local_preset := ""
var region: MatterRegion
var registry: MatterRegistry
var mview
var bubble
var pc: PlayerController
var local_slot := 0
var hud
var menu
var prefs
var panel: DialoguePanel
var spell := 0
var strong_door := {}
var load_ms := {}
var _region_ms := 0
var gibbet_remains: Node3D                       # the gibbet's content.gore variants (presentation, per player)
var kill_y := -4.0                               # m: under the dungeon volume's floor (y 0) = certainly fallen out
var control_nocover := false                     # fall-test controls (see the header); never set in play
var control_nofence := false
var control_norebuild := false
var control_nonet := false
var control_slowbuild := false
var control_noguides := false                    # test controls for the M2 fix gates (test_m2_fixes.gd): no newel
var control_oldspawn := false                    # the 12-10 arrival spot and view (test_followups F4 must FAIL)
var control_noheadslide := false                 # guides at the stair foot / bodies may stand on heads
var control_oldsettle := false                   # the old debris settle pass (one 33^3 box at once) instead of the queue
var sweep: Node                                  # tests/fall_sweep.gd in --test-sweep mode
var _solid_tab := PackedByteArray()
var _respawns_seen := 0
var talk_npc := 0                                # who the open conversation is with (presentation)
var dialogue_cam: Camera3D                       # the two-shot camera while a conversation is open
var _view_before_talk := &""              # palette id -> 1 if collision-solid (does not sway)


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "nodata" in args:
		DataRootT.reset(OS.get_executable_path().get_base_dir().path_join("__missing_data__"))
	var data_err := DataRootT.missing_error()
	if data_err != "" and not ("nofailfast" in args):
		push_error(data_err)
		printerr(data_err)
		set_process(false)
		set_physics_process(false)
		set_process_unhandled_input(false)
		if not headless_mode():
			OS.alert(data_err, "REALM — Missing data folder")
		if lights != null and not lights.is_inside_tree():
			lights.free()
		get_tree().quit(2)
		return
	ProcessPriorityT.raise(args)
	control_nocover = "nocover" in args
	control_nofence = "nofence" in args
	control_norebuild = "norebuild" in args
	control_nonet = "nonet" in args
	control_slowbuild = "slowbuild" in args
	control_noguides = "noguides" in args
	control_noheadslide = "noheadslide" in args
	two_shot_frame_checks = not "oldshot" in args
	control_oldspawn = "oldspawn" in args
	control_oldsettle = "oldsettle" in args
	var test_sweep := "--test-sweep" in args or "test-sweep" in args
	if test_sweep:
		auto_local_player = false
	var t0 := Time.get_ticks_msec()
	_generate()
	_dress()
	var t1 := Time.get_ticks_msec()
	builder.volume.bake_sky()
	_make_materials()
	_make_region()
	var t2 := Time.get_ticks_msec()
	_build_meshes()
	var t3 := Time.get_ticks_msec()
	_build_environment()
	_build_audio()
	_build_lights()
	_build_dust()
	_build_trader()
	_build_doors()
	_build_steam()
	_build_camera()
	_build_life()
	_build_patrons()
	_build_sound_sources()
	_build_matter_view()
	var t4 := Time.get_ticks_msec()
	_build_bubble()
	bubble.settle_legacy = control_oldsettle
	_start_collision()
	_edge_walls()
	_build_stair_ramp()
	if auto_local_player:
		_build_local_player()
	if test_sweep:
		sweep = load("res://scenes/inn/tests/fall_sweep.gd").new()
		sweep.name = "FallSweep"
		sweep.set("scene", self)
		sweep.set("quit_when_done", true)
		add_child(sweep)
	load_ms = {generate = t1 - t0, region = t2 - t1, world_mesh = t3 - t2, set = t4 - t3, people = Time.get_ticks_msec() - t4,
		total = Time.get_ticks_msec() - t0}
	print("InnEvening: ready in %d ms %s" % [load_ms.total, load_ms])


# ------------------------------------------------------------------ set dressing (before meshing)

func _dress() -> void:
	_stamp_strong_door()
	_build_butt()
	_build_gibbet()


## Guest room 3's leaf as voxels in the doorway (DoorBuilder's own leaf, so it looks the same as its neighbours).
func _stamp_strong_door() -> void:
	for spot: Dictionary in builder.anchors.doors:
		if int(spot.get("number", 0)) == STRONG_DOOR_NO and spot.get("style", &"") == &"guest":
			strong_door = spot
	if strong_door.is_empty():
		push_warning("InnEvening: guest door %d not found" % STRONG_DOOR_NO)
		return
	var w: int = strong_door.w
	var h: int = strong_door.h
	var hinge: Vector3 = strong_door.hinge
	var along: Vector3i = strong_door.along
	var leaf := DoorBuilder.new(builder.pal).build(w, h, STRONG_DOOR_NO, &"guest", false)
	var iron: Array = builder.pal.groups[&"iron"]
	var timber: Array = builder.pal.groups[&"dtimber"]
	var hz := int(floor(hinge.z))
	var x0 := int(round(hinge.x))
	var y0 := int(hinge.y)
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for i in w:
		for j in h:
			for k in range(1, DoorBuilder.THICK):     # the two plank layers only: a boarded strongroom door (no ledges or studs)
				var v := leaf.get_voxel(i, j, k)
				if v == 0:
					continue
				if iron.has(v):
					v = timber[(i + j) % timber.size()]     # wooden straps and pegs: the whole leaf can burn through
				var x := x0 + (i + 1) * along.x if along.x != 0 else x0
				var z := hz + 1 - k if along.x != 0 else hz      # boards toward the room, studs on the balcony face
				var p := Vector3i(x, y0 + j, z)
				builder.volume.set_voxel(p.x, p.y, p.z, v)
				lo = lo.min(p)
				hi = hi.max(p)
	strong_door.cells_lo = lo
	strong_door.cells_hi = hi


## A water butt by the bar's south end: a plank tub the region fills with water (the bucket source).
func _build_butt() -> void:
	var lo := BUTT
	var hi := BUTT + Vector3i(11, 10, 11)
	var plank: Array = builder.pal.groups[&"dplank"]
	var iron: Array = builder.pal.groups[&"iron"]
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var wall := x == lo.x or x == hi.x or z == lo.z or z == hi.z or y == lo.y
				if not wall:
					builder.volume.set_voxel(x, y, z, 0)
					continue
				var hoop := y == lo.y + 2 or y == hi.y - 2
				builder.volume.set_voxel(x, y, z, iron[0] if hoop else plank[(x + z) % plank.size()])


## The gibbet: a post, an arm and an iron cage hanging in the hall where tunnel C opens, a slumped skeleton inside.
func _build_gibbet() -> void:
	var timber: Array = builder.pal.groups[&"dtimber"]
	var iron: Array = builder.pal.groups[&"iron"]
	var g := GIBBET
	var ax := GIBBET_ARM
	builder.volume.fill_box(g + Vector3i(-3, 0, -3), g + Vector3i(3, 2, 3), timber[0])
	builder.volume.fill_box(g + Vector3i(-1, 0, -1), g + Vector3i(1, 86, 1), timber[1])
	builder.volume.fill_box(Vector3i(mini(g.x - ax, g.x + 26 * ax), g.y + 84, g.z - 1), Vector3i(maxi(g.x - ax, g.x + 26 * ax), g.y + 86, g.z + 1), timber[2])
	for k in 12:
		builder.volume.set_voxel(g.x + (1 + k) * ax, g.y + 72 + k, g.z, timber[1])
		builder.volume.set_voxel(g.x + (2 + k) * ax, g.y + 72 + k, g.z, timber[1])
	for y in range(g.y + 70, g.y + 84):
		builder.volume.set_voxel(g.x + 22 * ax, y, g.z, iron[0])
	var c0 := Vector3i(mini(g.x + 15 * ax, g.x + 29 * ax), g.y + 34, g.z - 7)
	var c1 := Vector3i(maxi(g.x + 15 * ax, g.x + 29 * ax), g.y + 70, g.z + 7)
	for y in range(c0.y, c1.y + 1):
		for z in range(c0.z, c1.z + 1):
			for x in range(c0.x, c1.x + 1):
				var edge_x := x == c0.x or x == c1.x
				var edge_z := z == c0.z or z == c1.z
				var floor_or_top := y == c0.y or y == c1.y
				var bar := (edge_x and (z - c0.z) % 3 == 0) or (edge_z and (x - c0.x) % 3 == 0) or (edge_x and edge_z)
				if floor_or_top or (bar and (edge_x or edge_z)) or ((y - c0.y) % 12 == 0 and (edge_x or edge_z)):
					builder.volume.set_voxel(x, y, z, iron[0] if (x + y + z) % 5 else iron[mini(1, iron.size() - 1)])


## The gibbet's remains, one node per content.gore level (owner decision 3: every dark POI has off / low / full
## variants). off: the cage hangs empty, its door ajar on the ground below; low: bleached bones slumped in the
## cage; full: the same bones in rotted rags with dark leavings dripped on the flagstones under it. It is a client
## pref, so this is presentation: `set_gibbet_gore` swaps the variant live.
## Where the cage hangs (voxels, its middle): tests and captures look at it.
static func gibbet_cage() -> Vector3:
	return Vector3(GIBBET.x + 22 * GIBBET_ARM, GIBBET.y + 50, GIBBET.z)


## Voxel point dx along the gibbet's arm from the post.
func _ga(dx: float, dy: float, dz: float) -> Vector3:
	return Vector3(GIBBET.x + dx * GIBBET_ARM, GIBBET.y + dy, GIBBET.z + dz)


func _gibbet_skeleton() -> void:
	gibbet_remains = Node3D.new()
	gibbet_remains.name = "GibbetRemains"
	add_child(gibbet_remains)
	var bones := Node3D.new()
	bones.name = "bones"
	gibbet_remains.add_child(bones)
	var sk := SkeletonBuilder.new(&"slumped")
	sk.build()
	var npc := VoxelNpc.new()
	npc.setup(sk.parts(), _mat_voxel, _mat_glow)
	npc.position = vpos(_ga(22, 35, -2))
	npc.rotation.y = PI if GIBBET_ARM < 0 else 0.0
	bones.add_child(npc)
	var full := Node3D.new()
	full.name = "full"
	gibbet_remains.add_child(full)
	var rag := StandardMaterial3D.new()
	rag.albedo_color = Color("#3b3024")
	rag.roughness = 0.95
	var stain := StandardMaterial3D.new()
	stain.albedo_color = Color("#2a120c")
	stain.roughness = 0.6
	# rags hanging off the bones and through the bars
	for r: Array in [[_ga(20, 44, -3), Vector3(6, 9, 1)], [_ga(24, 40, 2), Vector3(5, 12, 1)],
			[_ga(16, 30, 1), Vector3(1, 8, 3)], [_ga(27, 31, -4), Vector3(2, 7, 1)],
			[_ga(21, 27, 0), Vector3(3, 14, 2)], [_ga(24, 29, -2), Vector3(2, 10, 1)]]:      # through the cage floor
		_box_at(full, r[0], r[1], rag)
	# dark leavings on the floor under the cage, and a trail of them out from under it onto the open flags between
	# the post and tunnel C, where the view from the inn door lands (the cage hangs over the hall's stair, which hid
	# the old pool under it: BACKLOG M2 follow-up, capture 13)
	for d: Array in [[_ga(22, 0.1, 0), Vector3(14, 0.2, 10)], [_ga(19, 0.12, 5), Vector3(6, 0.2, 5)],
			[_ga(26, 0.12, -6), Vector3(4, 0.2, 3)]] + LEAVINGS.map(func(e: Array) -> Array: return [_ga(e[0].x, e[0].y, e[0].z), e[1]]):
		_box_at(full, d[0], d[1], stain)
	# what dropped through the cage floor and was dragged out by the crows: a rag-wrapped bundle and a few bones
	for r: Array in [[_ga(6, 1.5, 20), Vector3(7, 3, 5)], [_ga(9, 1.0, 25), Vector3(4, 2, 3)]]:
		_box_at(full, r[0], r[1], rag)
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color("#cfc6ad")
	bone.roughness = 0.8
	for r: Array in [[_ga(4, 0.6, 16), Vector3(6, 1.2, 1.2)], [_ga(11, 0.6, 21), Vector3(1.2, 1.2, 5)], [_ga(3, 1.2, 26), Vector3(3, 2.4, 3)]]:
		_box_at(full, r[0], r[1], bone)
	var empty := Node3D.new()
	empty.name = "off"
	gibbet_remains.add_child(empty)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#3d3a38")
	iron.roughness = 0.7
	_box_at(empty, _ga(7, 1, 18), Vector3(13, 1, 10), iron)    # the cage door, fallen and kicked out onto the open flags
	set_gibbet_gore("low")


## The full-gore floor leavings in front of the post, toward tunnel C (voxel centre and size, along the arm). Tests
## check that the inn door sees them.
const LEAVINGS := [[Vector3(5, 0.1, 18), Vector3(12, 0.2, 9)], [Vector3(10, 0.12, 24), Vector3(6, 0.2, 7)],
		[Vector3(3, 0.12, 22), Vector3(5, 0.2, 5)], [Vector3(13, 0.12, 12), Vector3(4, 0.2, 4)]]


static func leavings_points() -> Array:
	var out := []
	for d: Array in LEAVINGS:
		var v: Vector3 = d[0]
		out.append(Vector3(GIBBET.x + v.x * GIBBET_ARM, GIBBET.y + v.y, GIBBET.z + v.z))
	return out


func _box_at(parent: Node3D, voxel_center: Vector3, voxel_size: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = voxel_size * S
	bm.material = mat
	mi.mesh = bm
	mi.position = vpos(voxel_center)
	parent.add_child(mi)


func set_gibbet_gore(level: String) -> void:
	if gibbet_remains == null:
		return
	gibbet_remains.get_node("bones").visible = level != "off"
	gibbet_remains.get_node("full").visible = level == "full"
	gibbet_remains.get_node("off").visible = level == "off"


# ------------------------------------------------------------------ the live region

func _make_region() -> void:
	var t0 := Time.get_ticks_msec()
	registry = MatterRegistry.new().load_all()
	# magic.fire_spread_rate (owner decision 8): how readily built fuel catches from its neighbours in the Bubble
	fire_spread_applied = float(resolved_knobs().get("magic.fire_spread_rate", 1.0))
	registry.scale_fire_spread(fire_spread_applied)
	var lo := REGION_LO
	var size := REGION_HI - REGION_LO
	var ws := builder.volume.get_size()
	var data := builder.volume.get_data()
	var buf := PackedByteArray()
	for y in size.y:
		for z in size.z:
			var base := ws.x * ((lo.z + z) + ws.z * (lo.y + y)) + lo.x
			buf.append_array(data.slice(base, base + size.x))
	data = PackedByteArray()
	var vol := VoxelVolume.new()
	vol.create(size)
	builder.pal.apply_to(vol)
	vol.set_data(buf)
	vol.bake_sky()
	region = MatterRegion.new()
	region.origin = lo
	region.voxel_offset = OFF
	region.create_from_local(vol, builder.pal, registry)
	region.focus_radius_m = 24.0
	# Water in the butt (liquids are sim-only).
	var bl := BUTT + Vector3i(1, 1, 1) - lo
	region.paint_box(0, bl, bl + Vector3i(9, 7, 9), "water", false)
	region.settle(30)
	builder.volume.fill_box(lo, REGION_HI - Vector3i.ONE, 0)
	_region_ms = Time.get_ticks_msec() - t0


## The world's knobs as the Bubble's store will hold them: schema defaults + this world's overrides.
func resolved_knobs() -> Dictionary:
	var k: Dictionary = PeopleData.knob_defaults()
	for key in knob_overrides:
		k[key] = knob_overrides[key]
	return k


func _build_matter_view() -> void:
	mview = ViewT.new()
	mview.name = "MatterView"
	mview.col_root = Node3D.new()
	mview.col_root.name = "RegionCollision"
	add_child(mview.col_root)
	add_child(mview)
	mview.mat_voxel.set_shader_parameter(&"conditions", 0.0)
	mview.mat_voxel.set_shader_parameter(&"sky_floor", 0.5)
	mview.mat_glow.set_shader_parameter(&"energy", 2.4)
	mview.bind(region)
	mview.no_rebuild = control_norebuild
	mview.make_stream(builder.pal)
	mview.stream.disabled_fence = control_nofence
	mview.stream.delay_ms = 1500 if control_slowbuild else 0


## The region's collision: the chunks round the spawn, the door and every regular first (built in parallel before
## anyone moves), the rest nearest-first in the background (InnMatterView.stream; the Bubble attaches them).
func _start_collision() -> void:
	if control_nocover:
		push_warning("InnEvening: CONTROL nocover - the inn region is drawn without collision")
		return
	var t0 := Time.get_ticks_msec()
	var pts := [vpos(SPAWN_V), vpos(DOOR_IN_V)]
	for id: int in bubble.npcs:
		pts.append((bubble.npcs[id] as Node3D).global_position)
	var n: int
	if control_slowbuild:
		n = mview.stream.build_near([vpos(SPAWN_V)], 0)   # control: only the spawn's own chunk before the first frame
	else:
		n = mview.stream.build_near(pts, 1)
	mview.stream.start_background([vpos(SPAWN_V)])
	print("InnEvening: region collision for %d of %d chunks near the spawn and the regulars in %d ms; the rest in the background" % [
		n, mview.stream.total(), Time.get_ticks_msec() - t0])


## The inn stair is reference content with 6-voxel risers (docs/SCALE.md §9: over the body's 4-voxel step-up, so it
## could only be climbed by jumping; the fall sweep walked up it 0/6). A walking ramp of collision lies along its
## noses, one slab per tread (40.6 degrees, under the body's 50-degree floor limit): the stair is walked up and down.
## A slab is there only while its tread is: a tread that burns away takes its slab with it (no phantom stair).
const RAMP_X := Vector2i(DungeonInn.STAIR_X + 3, DungeonInn.STAIR_X + DungeonInn.STAIR_W - 3)
var _ramp: Array = []                            # per tread: [StaticBody3D, tread cells lo, hi]
var _ramp_t := 0.0


func _build_stair_ramp() -> void:
	var zf := DungeonInn.BALC_Z - 70
	var w := float(RAMP_X.y - RAMP_X.x)
	for st in range(1, 11):
		var nose := Vector2(zf + (st - 1) * 7, DungeonBuilder.FY + st * 6)    # (z, y) of the tread's front top edge
		var foot := nose - Vector2(7, 6)
		var mid := (nose + foot) * 0.5
		var along := (nose - foot)
		var ang := atan2(along.y, along.x)
		var body := StaticBody3D.new()
		body.name = "StairRamp%d" % st
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(w, 1.0, along.length() + 0.4) * S
		cs.shape = sh
		# the slab's top face on the nose line: its centre half a voxel under it
		var n := Vector3(0, cos(ang), -sin(ang))
		cs.position = vpos(Vector3((RAMP_X.x + RAMP_X.y) * 0.5, mid.y, mid.x)) - n * 0.5 * S
		cs.rotation = Vector3(-ang, 0, 0)
		body.add_child(cs)
		add_child(body)
		var lo := Vector3i(RAMP_X.x, DungeonBuilder.FY + st * 6 - 1, int(nose.x))
		_ramp.append([body, lo, lo + Vector3i(RAMP_X.y - RAMP_X.x - 1, 0, 6), true])
	if not control_noguides:
		_build_stair_guides()


## The newel posts' caps at the stair foot overhang the way in at head height (FY+24..25, reference content: SCALE H1
## wants 30 over the disc at a stair foot). A body walking straight at the stair off-centre (lateral offset 8 to 10 of
## the 26-wide stair) met a cap with its head, the step-up found no room, and it stood there (M2 verifier: 36 of 55
## walks). Two guide boards of collision, one in front of each post at 45 degrees, slide such a body in toward the
## middle (like a flared bottom step), so it arrives under the treads where the head clears both caps.
const STAIR_GUIDE := 6                           # voxels each guide reaches out (along x and z) from its cap's corner
var stair_guides: Array = []


func _build_stair_guides() -> void:
	var zf := DungeonInn.BALC_Z - 70                # the first tread's nose; the caps' front face is zf - 4
	var cap_z := zf - 4
	var inner := [Vector2(DungeonInn.STAIR_X + 3.5, cap_z), Vector2(DungeonInn.STAIR_X + DungeonInn.STAIR_W - 3.5, cap_z)]
	for side in 2:
		var sgn := -1.0 if side == 0 else 1.0      # west guide reaches -x, east guide +x
		var a: Vector2 = inner[side]                # (x, z): just inside the cap's inner corner
		var b2 := a + Vector2(sgn * STAIR_GUIDE, -STAIR_GUIDE)
		var mid := (a + b2) * 0.5
		var body := StaticBody3D.new()
		body.name = "StairGuide%d" % side
		body.collision_layer = 1
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(1.0, 30.0, a.distance_to(b2)) * S
		cs.shape = sh
		cs.position = vpos(Vector3(mid.x, DungeonBuilder.FY + 15.0, mid.y))
		cs.rotation = Vector3(0, atan2(b2.x - a.x, b2.y - a.y), 0)
		body.add_child(cs)
		add_child(body)
		stair_guides.append(body)


## Physics step (the Bubble's collision step): a slab follows its tread (twice a second).
func stair_ramp_step(delta: float) -> void:
	_ramp_t += delta
	if _ramp_t < 0.5:
		return
	_ramp_t = 0.0
	for r: Array in _ramp:
		var lo: Vector3i = r[1]
		var hi: Vector3i = r[2]
		var n := 0
		var solid := 0
		for z in range(lo.z, hi.z + 1, 2):
			for x in range(lo.x, hi.x + 1, 2):
				n += 1
				if solid_v(Vector3i(x, lo.y, z)):
					solid += 1
		var on := solid * 10 >= n * 6
		if on != bool(r[3]):
			r[3] = on
			var body: StaticBody3D = r[0]
			body.collision_layer = 1 if on else 0
	# a guide stands while its newel post's cap does (a burnt post takes its guide with it)
	var cap_y := DungeonBuilder.FY + 24
	var cap_z := DungeonInn.BALC_Z - 72
	for side in stair_guides.size():
		var x := DungeonInn.STAIR_X + 1 if side == 0 else DungeonInn.STAIR_X + DungeonInn.STAIR_W - 2
		var gb: StaticBody3D = stair_guides[side]
		gb.collision_layer = 1 if solid_v(Vector3i(x, cap_y, cap_z)) else 0


func stair_ramp_enabled() -> int:
	var k := 0
	for r: Array in _ramp:
		k += 1 if bool(r[3]) else 0
	return k


## Invisible walls just outside the dungeon volume's four sides (nothing walks off the edge of the world).
func _edge_walls() -> void:
	var body := StaticBody3D.new()
	body.name = "EdgeWalls"
	body.collision_layer = 1
	body.collision_mask = 0
	var x0 := OFF.x * S
	var x1 := (DungeonBuilder.NX + OFF.x) * S
	var z0 := OFF.z * S
	var z1 := (DungeonBuilder.NZ + OFF.z) * S
	var y0 := kill_y - 16.0
	var y1 := DungeonBuilder.NY * S + 20.0
	var cy := (y0 + y1) * 0.5
	var hy := y1 - y0
	for bx: Array in [[Vector3(x0 - 0.5, cy, (z0 + z1) * 0.5), Vector3(1.0, hy, z1 - z0 + 2.0)],
			[Vector3(x1 + 0.5, cy, (z0 + z1) * 0.5), Vector3(1.0, hy, z1 - z0 + 2.0)],
			[Vector3((x0 + x1) * 0.5, cy, z0 - 0.5), Vector3(x1 - x0 + 2.0, hy, 1.0)],
			[Vector3((x0 + x1) * 0.5, cy, z1 + 0.5), Vector3(x1 - x0 + 2.0, hy, 1.0)]]:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = bx[1]
		cs.shape = sh
		cs.position = bx[0]
		body.add_child(cs)
	add_child(body)


## The world's box (world metres) for the safety net.
func world_box() -> AABB:
	return AABB(vpos(Vector3.ZERO) + Vector3(0, kill_y - 1.0, 0), Vector3(DungeonBuilder.NX, 0, DungeonBuilder.NZ) * S + Vector3(0, DungeonBuilder.NY * S - kill_y + 1.0, 0))


## A collision-solid voxel at a world voxel (the live region inside its box, the dungeon volume elsewhere). This is
## what is DRAWN, independent of the physics shapes: the fall test and the safety net judge bodies against it.
func solid_v(c: Vector3i) -> bool:
	if c.x < 0 or c.z < 0 or c.y < 0 or c.x >= DungeonBuilder.NX or c.z >= DungeonBuilder.NZ or c.y >= DungeonBuilder.NY:
		return false
	var id := 0
	if region != null and c.x >= REGION_LO.x and c.y >= REGION_LO.y and c.z >= REGION_LO.z and c.x < REGION_HI.x and c.y < REGION_HI.y and c.z < REGION_HI.z:
		var l := c - REGION_LO
		id = region.volume.get_voxel(l.x, l.y, l.z)
	else:
		id = builder.volume.get_voxel(c.x, c.y, c.z)
	if id == 0:
		return false
	if _solid_tab.is_empty():
		_solid_tab.resize(256)
		_solid_tab.fill(1)
		var e: Array = builder.pal.get("_entries")
		for i in range(1, mini(256, e.size())):
			_solid_tab[i] = 1 if float(e[i][1]) <= 0.0 else 0
	return _solid_tab[id] == 1


## Why a body's feet at `pos` are out of the world ("" = they are not): 0.5 m or more inside solid voxels (its
## centre column), or no solid voxel at all under it (it dropped out of the volume).
func out_of_world(pos: Vector3) -> String:
	var v := pos / S - OFF
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	if x < 0 or z < 0 or x >= DungeonBuilder.NX or z >= DungeonBuilder.NZ:
		return "outside the world"
	# sunk: the four voxels above the feet are solid (a body that dropped through a floor with no collision onto
	# the solid under it is a quarter metre or more inside it; 0.5 m missed a body sunk into the inn's 8-voxel slab)
	var inside := 0
	for y in range(fy + 1, fy + 5):
		if solid_v(Vector3i(x, y, z)):
			inside += 1
	if inside >= 4:
		return "sunk 0.25 m into solid voxels"
	for y in range(mini(fy, DungeonBuilder.NY - 1), -1, -1):
		if solid_v(Vector3i(x, y, z)):
			return ""
	return "no floor under it (out of the volume)"


## A respawn spot still has a floor under it (it may have burned away since it was remembered).
func has_floor(pos: Vector3) -> bool:
	var v := pos / S - OFF
	var x := floori(v.x)
	var z := floori(v.z)
	var fy := floori(v.y + 0.05)
	for y in range(fy, fy - 4, -1):
		if solid_v(Vector3i(x, y, z)):
			return true
	return false


# ------------------------------------------------------------------ overrides of the dungeon's set

## The innkeeper is a living RigActor now (Marta); the trader, prisoner and goblin priest stay as they were.
func _build_trader() -> void:
	var t := TraderBuilder.new(builder.pal)
	t.build()
	var tp := t.parts()
	tp.cues = [[&"trader_hum", 12.0, 26.0]]
	_place_npc(tp, builder.anchors.trader)
	var pr := PrisonerBuilder.new(builder.pal)
	pr.build()
	var pp := pr.parts()
	pp.voice = &"prisoner_mutter"
	pp.cues = [[&"bars_rattle", 18.0, 40.0], [&"cough", 12.0, 30.0]]
	_place_npc(pp, builder.anchors.prisoner)
	var gp := GoblinPriestBuilder.new(builder.pal)
	gp.build()
	var gpp := gp.parts()
	gpp.voice = &"goblin_prayer"
	gpp.cues = [[&"page_turn", 7.0, 15.0], [&"goblin_grumble", 14.0, 30.0]]
	_place_npc(gpp, builder.anchors.priest)


## The seated patrons are the living cast now; the crypt's dead stay, and one more hangs in the gibbet.
func _build_patrons() -> void:
	for spot: Dictionary in builder.anchors.get("skeletons", []):
		var sk := SkeletonBuilder.new(spot.pose)
		sk.build()
		_place_npc(sk.parts(), spot)
	_gibbet_skeleton()


## Every door but the strongroom's swings (that one is voxels in the region).
func _build_doors() -> void:
	var db := DoorBuilder.new(builder.pal)
	for spot: Dictionary in builder.anchors.doors:
		if spot == strong_door:
			continue
		var door := DungeonDoor.new()
		door.setup(spot, db, _mat_voxel, vpos(spot.hinge))
		add_child(door)
		door.swung.connect(func(open: bool, locked: bool) -> void:
			_audio.play(&"door_locked" if locked else (&"door_open" if open else &"door_close"), door.handle_position(), -2.0))
		_doors.append(door)


func _build_walker() -> void:
	pass


func player_position() -> Vector3:
	if pc != null and pc.cam != null:
		return pc.cam.global_position
	return _cam.global_position if _cam else Vector3.ZERO


# ------------------------------------------------------------------ people

func _build_bubble() -> void:
	bubble = BubbleT.new()
	bubble.name = "InnBubble"
	add_child(bubble)
	bubble.spawn_at = vpos(OLD_SPAWN_V if control_oldspawn else SPAWN_V) + Vector3(0, 0.05, 0)
	bubble.door_at = vpos(DOOR_IN_V) + Vector3(0, 0.05, 0)
	bubble.setup(self, region, registry, knob_overrides)
	bubble.doors = _doors
	bubble.strongbox_at = vpos(STRONGBOX_V) + Vector3(0, 0.5, 0)
	var marta: int = bubble.store.person_by_key(&"marta")
	bubble.props["takings"] = {pos = bubble.strongbox_at, kind = "strongbox", owner = marta, taken = false, label = "Marta's strongbox"}
	if not strong_door.is_empty():
		var a: Vector3i = strong_door.cells_lo - REGION_LO
		# one air layer on the room side: MatterWatch reads fully solid bottom rows as a sill, and a boarded
		# leaf is solid in every row
		var b: Vector3i = strong_door.cells_hi - REGION_LO + Vector3i(0, 0, 1)
		bubble.watch.watch_opening(&"strongroom_door", a, b, marta)
		bubble.props["strongroom_door"] = {pos = Vector3.ZERO, kind = "door", owner = marta, taken = true, label = "the strongroom door"}
		bubble.watch.watch_footprint(&"inn", Vector3i(0, 0, 0), REGION_HI - REGION_LO - Vector3i.ONE, marta, 6)
	bubble.fire.add_water_source(region.cell_to_world(Vector3(BUTT - REGION_LO) + Vector3(6, 8, 6)), vpos(BUTT_STAND_V))
	bubble.stair_foot = vpos(STAIR_FOOT_V)
	bubble.stair_top = vpos(STAIR_TOP_V)
	bubble.deck_y = vpos(Vector3(0, DungeonInn.DECK_Y, 0)).y
	bubble.spawn_npcs(_mat_voxel, _mat_glow)
	for id: int in bubble.npcs:
		var n: RigActor = bubble.npcs[id]
		n.hit_taken.connect(func(info: Dictionary) -> void: _gore(n, info))
		n.noise.connect(func(kind: StringName, at: Vector3) -> void: _actor_noise(kind, at))


func _build_local_player() -> void:
	prefs = PrefsT.load_prefs(0)
	var p: Dictionary = bubble.join_player(local_slot, local_name, "a road-stained cloak and a short sword", _mat_voxel, _mat_glow, Vector3.INF, local_preset)
	var a: RigActor = p.actor
	a.rotation.y = OLD_SPAWN_YAW if control_oldspawn else SPAWN_YAW
	a.face_yaw = a.rotation.y
	pc = bubble.host.add_controller(a, local_slot, true, {"combat.style": prefs.combat_style})
	bubble.players[local_slot].source = pc.source     # one CommandSource (one client_seq) per slot
	pc.cam.make_current()
	if prefs.camera == "third_person":
		pc.set_view(&"tp")
	a.hit_taken.connect(func(info: Dictionary) -> void: _gore(a, info))
	a.noise.connect(func(kind: StringName, at: Vector3) -> void: _actor_noise(kind, at))
	panel = DialoguePanel.new()
	panel.player_id = int(p.person)
	add_child(panel)
	panel.choice_selected.connect(func(npc: int, choice: String) -> void: send(&"dialogue_choice", {"npc": npc, "choice": choice}))
	bubble.dialogue_response.connect(func(pid: int, resp: Dictionary) -> void:
		if pid == int(p.person):
			talk_npc = int(resp.get("npc", talk_npc))
			panel.show_response(resp))
	hud = HudT.new()
	hud.scene = self
	add_child(hud)
	panel.bottom_px = get_viewport().get_visible_rect().size.y - hud.bars_top    # never over the bars
	bubble.caption.connect(func(t: String, k: String) -> void: hud.add_caption(t, k))
	bubble.bark_shown.connect(func(sid: int, t: String, pri: int, _at: Vector3) -> void:
		hud.add_caption("%s: %s" % [bubble.store.first_name(sid), BarkLabel.plain(t)], "bark"))
	panel.visibility_changed.connect(func() -> void: hud.dialogue_open(panel.visible))
	menu = MenuT.new()
	menu.scene = self
	add_child(menu)
	_apply_prefs()
	# the hook was captioned at join, before this HUD existed: pin it (with the dusk line) where tells can't push it
	hud.pin_opening([String(p.opening.get("hook", "")), "Dusk, day %d. The Sunken Flagon is full tonight." % bubble.store.day_of(bubble.store.tick)])
	# the Bubble stands the body on the floor on its first physics frame (InnBubble.place_on_floor) and the safety
	# net watches it from then on (a respawn shows a caption)
	bubble.net.label = "InnEvening"


func send(op: StringName, args := {}) -> String:
	if pc == null or pc.source == null:
		return "no player"
	return pc.source.send(op, args)


func local_actor() -> RigActor:
	return pc.actor if pc != null else null


func _apply_prefs() -> void:
	if pc == null:
		return
	pc.combat.style = StringName(prefs.combat_style)
	# content.gore is this player's pref, not world config: it reaches the host's dialogue for this player only
	# through the slot's own prefs command, and the gibbet / hit particles here read it locally
	pc._send(&"prefs", {"style": pc.combat.style, "gore": prefs.gore})
	pc.set_view(&"tp" if prefs.camera == "third_person" else &"fp")
	set_gibbet_gore(prefs.gore)
	prefs.save()


# ------------------------------------------------------------------ input (presentation -> commands)

func _process(delta: float) -> void:
	if pc == null:
		return
	var a := pc.actor
	var talking := panel != null and panel.visible
	pc.input_enabled = not talking and not (menu != null and menu.visible) and not bubble.resting
	if talking and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_dialogue_camera(talking)
	if hud:
		hud.update_from(a, delta)
	# The safety net (InnBubble.net) caught this player: say so (it is a bug: user://fall_log.txt has the spot).
	var r: int = int(bubble.net.by_actor.get(a.actor_id, 0))
	if r > _respawns_seen:
		_respawns_seen = r
		hud.add_caption("(You were put back on your feet: the floor gave way under you.)", "refusal")


## A conversation is framed as a two-shot (BACKLOG M2 follow-up: in first person the speaker's head filled the
## screen): a camera over the player's shoulder, back from the pair, both heads in frame. Presentation only; the
## player's own view comes back when the conversation closes.
const TWO_SHOT_BACK := 1.8                       # m behind the player's head, away from the speaker
const TWO_SHOT_SIDE := 0.85                      # m to the side
const TWO_SHOT_UP := 0.3


func _dialogue_camera(talking: bool) -> void:
	var n: RigActor = bubble.npcs.get(talk_npc) if talking else null
	if n == null:
		if dialogue_cam != null and dialogue_cam.current:
			pc.cam.make_current()
			if _view_before_talk != &"":
				pc.set_view(_view_before_talk)
			_view_before_talk = &""
		return
	if dialogue_cam == null:
		dialogue_cam = Camera3D.new()
		dialogue_cam.name = "DialogueCam"
		dialogue_cam.fov = 60.0
		dialogue_cam.near = 0.03
		dialogue_cam.top_level = true
		add_child(dialogue_cam)
	if not dialogue_cam.current:
		_view_before_talk = pc.view
		pc.set_view(&"tp")                         # the player's own body is in the shot
		dialogue_cam.make_current()
	var t := two_shot(pc.actor, n)
	dialogue_cam.global_transform = t


## The two-shot camera transform for a player body and the one it talks to.
## The camera tries places round the pair, best first: over the player's shoulder at 1.8 m back, nearer or higher,
## the other shoulder, then over the speaker's shoulder (a reverse shot) and a high side view. It takes the first
## place a wall does not cut off (a ray from between the heads) that keeps 0.9 m from both heads, holds both heads
## in frame, and sees the speaker past the player's head. In a corner the old camera was pulled in along its ray
## to 0.85 of the wall's distance, which put it in the back of the player's own head (M2 verifier: 8 of 64 spots
## round the regulars closer than 0.9 m, capture 06).
const TWO_SHOT_MIN := 0.9                        # m: the camera keeps at least this far from both heads


func two_shot(a: RigActor, n: RigActor) -> Transform3D:
	var ph := a.global_position + Vector3(0, 1.45, 0)
	var nh := n.global_position + Vector3(0, 1.45 if n.sitting == &"" else 1.0, 0)
	var best: Dictionary = {}
	var places := _two_shot_places(ph, nh)
	for c: Vector3 in places:
		var r := shot_quality(c, ph, nh, a, n)
		if r.ok:
			return r.xf
		if best.is_empty() or float(r.score) > float(best.score):
			best = r
	# a tight spot (the bar, a corner bench): the same places pulled in from the walls, toward the pair's middle,
	# the speaker's head or the player's head (the old camera's only fallback, which ended in the player's head)
	var mid := (ph + nh) * 0.5 + Vector3(0, 0.2, 0)
	var space := get_world_3d().direct_space_state
	var flat := Vector3(ph.x - nh.x, 0, ph.z - nh.z)
	var side := (flat.normalized() if flat.length() > 0.05 else Vector3(0, 0, -1)).cross(Vector3.UP).normalized()
	# and straight over the pair (a wall at the back and both sides: looking down past the player's shoulder)
	var over := places.duplicate()
	for k in [1.0, -1.0, 0.0]:
		for up in [1.3, 1.0, 0.8]:
			over.append(mid + side * k * 0.4 + Vector3(0, up, 0))
			over.append(ph + side * k * 0.6 + Vector3(0, up, 0))
	for frac: float in [0.85, 0.65]:
		for from: Vector3 in [mid, nh, ph]:
			for c: Vector3 in over:
				var q := PhysicsRayQueryParameters3D.create(from, c, 1)
				q.exclude = [a.get_rid(), n.get_rid()]
				var hit := space.intersect_ray(q)
				var at: Vector3 = c if hit.is_empty() else from + (hit.position - from) * frac
				var r := shot_quality(at, ph, nh, a, n)
				if r.ok:
					return r.xf
				if float(r.score) > float(best.score):
					best = r
	return best.xf


func _two_shot_places(ph: Vector3, nh: Vector3) -> Array:
	var flat := Vector3(ph.x - nh.x, 0, ph.z - nh.z)
	var away := flat.normalized() if flat.length() > 0.05 else Vector3(0, 0, -1)
	var side := away.cross(Vector3.UP).normalized()
	var out := []
	for s: Array in [[TWO_SHOT_BACK, TWO_SHOT_SIDE, TWO_SHOT_UP], [1.4, TWO_SHOT_SIDE, TWO_SHOT_UP], [1.8, -TWO_SHOT_SIDE, TWO_SHOT_UP],
			[1.4, -TWO_SHOT_SIDE, TWO_SHOT_UP], [1.2, 1.0, 0.6], [1.2, -1.0, 0.6], [1.0, 0.9, 0.9], [1.0, -0.9, 0.9]]:
		out.append(ph + away * float(s[0]) + side * float(s[1]) + Vector3(0, float(s[2]), 0))
	# reverse shots (over the speaker's shoulder, the player's face to the camera) and side views of the pair
	for s: Array in [[1.6, TWO_SHOT_SIDE, TWO_SHOT_UP], [1.6, -TWO_SHOT_SIDE, TWO_SHOT_UP], [1.2, 0.9, 0.7], [1.2, -0.9, 0.7]]:
		out.append(nh - away * float(s[0]) + side * float(s[1]) + Vector3(0, float(s[2]), 0))
	var mid := (ph + nh) * 0.5
	for k in [1.0, -1.0]:
		for d in [1.6, 1.2, 0.95]:
			out.append(mid + side * k * d + Vector3(0, 0.5, 0))
	# high over the player's shoulder, looking down on the pair (a bar, a corner), and close over either shoulder
	for k in [1.0, -1.0]:
		out.append(ph + away * 0.8 + side * k * 0.5 + Vector3(0, 0.9, 0))
		out.append(ph + away * 0.85 + side * k * 0.45 + Vector3(0, 0.3, 0))
		out.append((ph + nh) * 0.5 + side * k * 0.7 + Vector3(0, 1.0, 0))
	return out


## How good a two-shot camera place is: {ok, score, xf, d_player, d_npc, in_frame, sees_past, wall, head_frac,
## face_hidden}. A place is ok when nothing solid lies between the pair and it, it keeps TWO_SHOT_MIN from both heads,
## both heads are in frame, the line to the speaker's head passes the player's head by 0.25 m or more, the player's
## head (its voxel box, hat and hair included) covers under TWO_SHOT_HEAD_FRAC of the frame, and no more than
## TWO_SHOT_FACE_HIDDEN of the speaker's head box is behind the player's (M2 recheck, capture 06: the player's hair
## filled a third of the frame's width and half the speaker's face was behind it; every check above passed).
const TWO_SHOT_HEAD_FRAC := 0.2
const TWO_SHOT_FACE_HIDDEN := 0.1
const TWO_SHOT_FOV := 60.0                       # the dialogue camera's (vertical) fov
const TWO_SHOT_ASPECT := 16.0 / 9.0
var two_shot_frame_checks := true                # control `oldshot` (test_m2_fixes M2 must FAIL): without the two above


## A body's head (and hat) as its 8 world corners (the head hurtbox's box), or [] without a rig.
static func head_corners(who: RigActor) -> Array:
	if who == null or who.rig == null or not who.rig.bones.has(&"head"):
		return []
	var part: Dictionary = who.rig.desc.parts.get(&"head", {})
	if part.is_empty():
		return []
	var v: VoxelVolume = part.volume
	var box := AABB(((part.offset as Vector3) + Vector3(0, 1, 0)) * RigActor.S, (Vector3(v.get_size()) - Vector3(0, 1, 0)) * RigActor.S)
	var xf: Transform3D = (who.rig.bones[&"head"] as Node3D).global_transform
	var out := []
	for i in 8:
		out.append(xf * box.get_endpoint(i))
	return out


## The screen rectangle (normalised device coordinates, -1..1, clipped to the frame) of world points seen from a
## camera transform with the dialogue camera's lens (or another vertical fov, 16:9); Rect2() when any point is behind the near plane (it fills the view).
static func screen_box(xf: Transform3D, pts: Array, fov := TWO_SHOT_FOV) -> Rect2:
	var ty := tan(deg_to_rad(fov) * 0.5)
	var inv := xf.affine_inverse()
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for p: Vector3 in pts:
		var l: Vector3 = inv * p
		if l.z > -0.05:
			return Rect2(-1, -1, 2, 2)
		var q := Vector2(l.x / -l.z / (ty * TWO_SHOT_ASPECT), l.y / -l.z / ty)
		lo = lo.min(q)
		hi = hi.max(q)
	lo = lo.clamp(Vector2(-1, -1), Vector2(1, 1))
	hi = hi.clamp(Vector2(-1, -1), Vector2(1, 1))
	return Rect2(lo, (hi - lo).max(Vector2.ZERO))


func shot_quality(c: Vector3, ph: Vector3, nh: Vector3, a: RigActor, n: RigActor) -> Dictionary:
	var look := nh.lerp(ph, 0.3)
	var xf := Transform3D(Basis.looking_at(look - c, Vector3.UP), c)
	var space := get_world_3d().direct_space_state
	var wall := false                            # a wall between the camera and either head
	for from: Vector3 in [ph, nh]:
		var q := PhysicsRayQueryParameters3D.create(from, c, 1)
		q.exclude = [a.get_rid(), n.get_rid()]
		if not space.intersect_ray(q).is_empty():
			wall = true
			break
	var dp := c.distance_to(ph)
	var dn := c.distance_to(nh)
	var in_frame := true
	for p: Vector3 in [ph, nh]:
		var l: Vector3 = xf.basis.inverse() * (p - c)
		if l.z > -0.3 or absf(l.y / -l.z) > 0.5 or absf(l.x / -l.z) > 0.8:
			in_frame = false
	# the player's head must not hide the speaker's: the line camera -> speaker's head passes it by 0.25 m
	var seg := nh - c
	var t := clampf((ph - c).dot(seg) / maxf(seg.length_squared(), 1e-6), 0.0, 1.0)
	var past := (c + seg * t).distance_to(ph)
	# the player's head on screen, and how much of the speaker's head is behind it (the nearer of the two)
	var head_frac := 0.0
	var face_hidden := 0.0
	var pc_box := head_corners(a)
	if not pc_box.is_empty():
		var pr := screen_box(xf, pc_box)
		head_frac = pr.get_area() / 4.0
		var nc := head_corners(n)
		if not nc.is_empty() and dp < dn:
			var nr := screen_box(xf, nc)
			if nr.get_area() > 0.0:
				face_hidden = pr.intersection(nr).get_area() / nr.get_area()
	var ok := not wall and dp >= TWO_SHOT_MIN and dn >= TWO_SHOT_MIN and in_frame and past >= 0.25 		and (not two_shot_frame_checks or head_frac < TWO_SHOT_HEAD_FRAC and face_hidden <= TWO_SHOT_FACE_HIDDEN)
	var score := (0.0 if wall else 10.0) + minf(minf(dp, dn), 2.0) + (1.0 if in_frame else 0.0) + minf(past, 0.5) 		- (head_frac * 4.0 + face_hidden * 2.0 if two_shot_frame_checks else 0.0)
	return {ok = ok, score = score, xf = xf, d_player = dp, d_npc = dn, in_frame = in_frame, sees_past = past, wall = wall,
		head_frac = head_frac, face_hidden = face_hidden}


## What E / T would do right now (the HUD prompt shows it).
func interaction() -> Dictionary:
	if pc == null:
		return {}
	var a := pc.actor
	if a.is_down():
		return {}
	var eye := pc.cam.global_position
	var fwd := -pc.cam.global_basis.z
	var out := {}
	var best := 0.0
	for id: int in bubble.npcs:
		var n: RigActor = bubble.npcs[id]
		if not n.is_present() or n.is_down():
			continue
		var to: Vector3 = n.global_position + Vector3(0, 1.0, 0) - eye
		var dist := to.length()
		if dist > 3.0:
			continue
		var facing := fwd.dot(to / maxf(dist, 0.01))
		var score := facing - dist * 0.15
		if facing > 0.55 and score > best:
			best = score
			out = {kind = "npc", id = id, name = bubble.store.first_name(id), dist = dist}
	for i in _doors.size():
		var door: DungeonDoor = _doors[i]
		var to := door.handle_position() - eye
		var dist := to.length()
		if dist > 2.6:
			continue
		var facing := fwd.dot(to / maxf(dist, 0.01))
		var score := facing - dist * 0.15
		if facing > 0.5 and score > best:
			best = score
			out = {kind = "door", index = i, locked = door.locked, open = door.is_open}
	var box: Dictionary = bubble.props["takings"]
	var tb: Vector3 = box.pos - eye
	if tb.length() < 2.0 and fwd.dot(tb.normalized()) > 0.4 and not box.taken:
		out = {kind = "strongbox", name = "Marta's strongbox"}
	return out


func _unhandled_input(event: InputEvent) -> void:
	if pc == null:
		return
	if event is InputEventMouseMotion and pc.input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Mouse sensitivity (client pref): PlayerController applies its base rate; scale on top of it.
		var k := float(prefs.mouse_sensitivity) - 1.0
		if absf(k) > 0.001:
			var rel: Vector2 = event.relative
			pc.cam_yaw -= rel.x * PlayerController.SENS * k
			pc.cam_pitch = clampf(pc.cam_pitch - rel.y * PlayerController.SENS * k, -1.45, 1.45)
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key: int = (event as InputEventKey).keycode
	if key == KEY_ESCAPE:
		if panel.visible:
			return
		menu.open()
		get_viewport().set_input_as_handled()
		return
	if key == KEY_F1:
		hud.toggle_help()
		return
	if not pc.input_enabled:
		return
	match key:
		KEY_E:
			var it := interaction()
			match String(it.get("kind", "")):
				"npc":
					send(&"dialogue_choice", {"npc": int(it.id), "choice": "open"})
				"door":
					send(&"use", {"target": "door:%d" % int(it.index)})
		KEY_T:
			var it := interaction()
			if String(it.get("kind", "")) == "npc":
				send(&"take_item", {"from": int(it.id), "item": "purse"})
			elif String(it.get("kind", "")) == "strongbox":
				send(&"take_item", {"from": int(bubble.props.takings.owner), "item": "takings"})
		KEY_G, KEY_H:
			cast(key == KEY_H)
		KEY_4, KEY_5, KEY_6:
			spell = key - KEY_4
			hud.add_caption("Spell: %s" % SPELLS[spell].name, "ui")
		KEY_N:
			send(&"request_compression", {"factor": 60.0, "until": "evening"})


## Casts the selected substance: the bolt at whatever the crosshair is on (a world point), or a touch.
func cast(touch: bool) -> void:
	var sp: Dictionary = SPELLS[spell]
	var eye := pc.cam.global_position
	var fwd := -pc.cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd * 40.0, 1 | RigActor.ACTOR_LAYER)
	q.exclude = [pc.actor.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var point: Vector3 = hit.position if not hit.is_empty() else eye + fwd * 40.0
	send(&"cast", {"spell": sp.touch if touch else sp.bolt, "point": point})


# ------------------------------------------------------------------ feedback

func _actor_noise(kind: StringName, at: Vector3) -> void:
	if _audio == null:
		return
	match kind:
		&"hit_head", &"hit_torso", &"hit_arm", &"hit_leg":
			_audio.play(&"door_close", at, -8.0)
		&"block", &"parry":
			_audio.play(&"door_locked", at, -6.0)


## content.gore (off / low / full): blood on a landed hit. Presentation only; nothing persists past a few seconds
## at low (STYLE_RULES), drops stay on the floor for a while at full.
func _gore(a: RigActor, info: Dictionary) -> void:
	if headless_mode() or prefs == null or prefs.gore == "off" or a.last_hit != info or float(info.get("damage", 0.0)) <= 0.0:
		return
	var full: bool = prefs.gore == "full"
	var at: Vector3 = info.get("point", a.global_position + Vector3(0, 1.1, 0))
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 28 if full else 8
	p.lifetime = 0.9 if full else 0.45
	p.explosiveness = 0.95
	p.direction = (info.get("dir", Vector3.UP) as Vector3) + Vector3.UP * 0.6
	p.spread = 50.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.6 if full else 1.4
	p.gravity = Vector3(0, -9.0, 0)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * S * 0.8
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#6e0f0c") if full else Color("#4a1612")
	m.roughness = 0.4
	cube.material = m
	p.mesh = cube
	p.top_level = true
	add_child(p)
	p.global_position = at
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	if full:
		var drop := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.18, 0.01, 0.14)
		pm.material = m
		drop.mesh = pm
		add_child(drop)
		drop.global_position = Vector3(at.x, a.global_position.y + 0.02, at.z)
		get_tree().create_timer(30.0).timeout.connect(drop.queue_free)


func headless_mode() -> bool:
	return DisplayServer.get_name() == "headless"
