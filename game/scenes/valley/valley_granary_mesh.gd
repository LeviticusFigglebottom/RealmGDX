class_name ValleyGranaryMesh
extends RefCounted
## The tithe granary as the live valley draws it (WS5b; docs/slice/ws5b/README.md). The town chunk carries the
## granary as one prefab among many (VoxelOverworld, site "granary", seed 13). When the session's structure state says
## the granary burned (or was patched up after the relief grain), the STYLE_RULES §8 damage pass (FireDamagePass) is
## applied to that prefab's own volume, the recipe of ValleyDeeds.granary_voxels(), and the town chunk is re-merged
## around it (CraftCellPatch: worker threads, a short swap on the main thread).
##   ValleyWorld.apply_deed_voxel_update -> update(world)        (a deed: patched over the next frames)
##   ValleyWorld.build_valley            -> update(world, true)  (a load: the burnt granary is there at once)
##   ValleyWorld._process                -> poll()

const SITE_ID := "granary"

var applied := &"intact"            # the damage state the town chunk draws now
var wanted := &"intact"
var patch: CraftCellPatch = null
var last: Dictionary = {}           # the last applied patch's {state, timings, result}


## The damage state the session's structure state asks for (ValleyDeeds.granary_voxels uses the same rule).
static func state_of(world: Node) -> StringName:
	var zzt := Time.get_ticks_usec()
	var sess: Variant = world.get(&"session")
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd state_of:23")
	if sess == null:
		return &"intact"
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd state_of:25")
	var st: Dictionary = (sess as Object).call(&"get_structure_state", int(world.get(&"settlement_id")))
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd state_of:26")
	return FireDamagePass.state_for(bool(st.get("granary_burned", false)), int(st.get("granary_condition", 100)))


## Starts (or, with `now`, runs to the end) the patch that makes the town chunk draw the wanted state. Returns 1 when
## a chunk is being rebuilt, 0 when it already draws that state or there is no town chunk (headless without craft).
func update(world: Node, now: bool = false) -> int:
	var zzt := Time.get_ticks_usec()
	var ow: Node = world.get(&"overworld")
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:33")
	if ow == null or CraftCellPatch.site_index(ow, SITE_ID) < 0:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:35")
	wanted = state_of(world)
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:36")
	if patch != null and not patch.is_done():
		if now:
			poll(true)
		else:
			return 1                     # poll() starts the next one when this lands
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:41")
	if wanted == applied:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:43")
	var target := wanted
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:44")
	if target == &"intact":
		patch = CraftCellPatch.restore_site(ow, SITE_ID)
	else:
		var st: Dictionary = ((ow.get(&"dress") as Dictionary)["sites"] as Array)[CraftCellPatch.site_index(ow, SITE_ID)]
		var sd := int(st["seed"])
		# The biome profile is read here, on the main thread (M4BiomeData's cache is not guarded on this branch).
		var mats: Dictionary = (M4BiomeData.profile(&"temperate_meadow", &"hearthfolk").get("materials", {}) as Dictionary).duplicate(true)
		patch = CraftCellPatch.replace_site(ow, SITE_ID, func(vol: VoxelVolume, _meta: Dictionary) -> void:
			burn(vol, target, sd, mats))
		patch.light_scale = light_scale_for(target)
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:54")
	patch.set_meta(&"state", target)
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:55")
	if now:
		poll(true)
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd update:57")
	return 1


## How brightly the granary's own window and hearth lights burn in a damage state (WS5c): out in a burnt shell,
## dimmed (a lamp or two in a sooted barn) once the relief grain has it patched up, full when intact.
const SCORCHED_LIGHT := 0.3


static func light_scale_for(state: StringName) -> float:
	var zzt := Time.get_ticks_usec()
	match state:
		&"burnt":
			return 0.0
		&"scorched":
			return SCORCHED_LIGHT
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd light_scale_for:71")
	return 1.0


## The damage pass on a grown granary volume: ValleyDeeds.granary_voxels() does exactly this.
static func burn(vol: VoxelVolume, state: StringName, sd: int, materials: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var pal: VoxelPalette = vol.get_meta(&"m4_palette") if vol.has_meta(&"m4_palette") else null
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd burn:77")
	if pal == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd burn:79")
	return FireDamagePass.apply(vol, pal, FireDamagePass.groups_for(materials, pal), state, sd)


## Each frame (ValleyWorld._process); `block` runs the patch to its end (loads, tests).
func poll(block: bool = false) -> void:
	var zzt := Time.get_ticks_usec()
	if patch == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd poll:86")
	if block:
		patch.finish()
	elif not patch.poll():
		return
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd poll:90")
	applied = patch.get_meta(&"state", applied) if patch.error == "" else applied
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd poll:91")
	last = {"state": String(applied), "timings": patch.timings.duplicate(), "result": patch.result.duplicate(), "error": patch.error}
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd poll:92")
	patch = null
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd poll:93")
	if wanted != applied:
		var w: Variant = _world_ref.get_ref() if _world_ref != null else null
		if w != null:
			update(w as Node, block)


var _world_ref: WeakRef = null


## Drops a patch still in flight (the world is leaving the tree): its worker finishes, nothing is swapped in.
func cancel() -> void:
	var zzt := Time.get_ticks_usec()
	if patch != null:
		patch.cancel()
		patch = null


func bind(world: Node) -> ValleyGranaryMesh:
	var zzt := Time.get_ticks_usec()
	_world_ref = weakref(world)
	zzt = LoadTrace.zz(zzt, "valley_granary_mesh.gd bind:111")
	return self
