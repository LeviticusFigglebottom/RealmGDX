extends SceneTree
## A volume is marked (VoxelCraft.mark_cover) once, by whoever owns it, and never by the tasks of a group that share it: the mark writes
## the volume. VoxelCraft.mesh_of used to mark before every mesh, and the title's village is meshed in chunks by a group: eleven workers
## wrote one volume at once and the game closed with a broken heap on its way back to the title.
##   godot --headless --path game --script res://world/grammar/tests/test_one_mark.gd
##   OM1 the title's backdrop marks its village once, outside any group
##   OM2 its meshes are what marking before every chunk on ONE thread gave, array for array, and not what an unmarked village gives
##   OM3 props grown side by side by a group's tasks: each volume is marked by its own task alone
##   OM4 whoever calls mesh_of has marked: a prop (as a mesh and as surfaces), the mill's wheel, a shutter's leaf
##   OM6 a palette is only read by whoever asks what a part is made of (VoxelPalette.made_of), settled or not; the craft's comes settled
##   OM7 planted: a palette that notes the answer down when it is first asked, as it did, is red
##   OM5 planted: a group that marks the volume it shares, as the backdrop did, is red (one task at a time, so nothing breaks here)

const Craft := preload("res://world/grammar/voxel_craft.gd")
const Backdrop := preload("res://scenes/menu/title_backdrop.gd")
const PROPS: Array[String] = ["market_stall", "roadside_well", "hunters_lean_to", "wayside_shrine", "crates", "bench", "cart_rest", "sign"]

## made_of as it was: the first who asks writes.
class Noting extends VoxelPalette:
	func made_of(part: StringName) -> StringName:
		if not _roles.has(part):
			_roles[part] = _role(part)
		return _roles[part]


var fails := 0
var _mutex := Mutex.new()
var _marks: Array = []          # [volume, the group whose task marked it or -1]


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


func _seen(vol: VoxelVolume) -> void:
	_mutex.lock()
	_marks.append([vol, WorkerThreadPool.get_caller_group_id()])
	_mutex.unlock()


func _take() -> Array:
	var out := _marks
	_marks = []
	return out


## The volumes marked from inside a group more than once: its tasks share them.
static func _shared(marks: Array) -> int:
	var times := {}
	var grouped := {}
	for m: Array in marks:
		var id := (m[0] as VoxelVolume).get_instance_id()
		times[id] = int(times.get(id, 0)) + 1
		if int(m[1]) >= 0:
			grouped[id] = true
	var n := 0
	for id: int in grouped:
		n += 1 if int(times[id]) > 1 else 0
	return n


static func _arrays(m: ArrayMesh) -> Array:
	var out: Array = []
	for s in (m.get_surface_count() if m != null else 0):
		out.append([m.surface_get_name(s), m.surface_get_arrays(s)])
	return out


static func _chunks(size: Vector3i) -> Array[Rect2i]:
	var out: Array[Rect2i] = []
	for z in range(0, size.z, Backdrop.CHUNK):
		for x in range(0, size.x, Backdrop.CHUNK):
			out.append(Rect2i(x, z, mini(Backdrop.CHUNK, size.x - x), mini(Backdrop.CHUNK, size.z - z)))
	return out


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Craft.mark_watch = _seen
	var bd := Backdrop.new()
	bd.want_live = false
	root.add_child(bd)
	var live: bool = bd.build_live()
	var marks := _take()
	_ok(live, "OM1 the title's village is built (%s)" % bd.status)
	_ok(marks.size() == 1 and int((marks[0] as Array)[1]) < 0, "OM1 it is marked once, outside any group: %d marks, from groups %s" % [marks.size(), str(marks.map(func(m: Array) -> int: return m[1]))])
	if live and not marks.is_empty():
		_same(bd, (marks[0] as Array)[0])
	bd.teardown()
	bd.queue_free()
	marks = []
	_take()

	var craft := Craft.new()
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void: craft.build_prop(PROPS[i], i + 1), PROPS.size(), -1, true, "one mark: props")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	marks = _take()
	_ok(marks.size() >= PROPS.size() and _shared(marks) == 0, "OM3 %d props grown side by side: %d marks, %d volumes shared" % [PROPS.size(), marks.size(), _shared(marks)])

	craft.build_prop("market_stall", 3)
	_once("a prop")
	craft.surfaces_only = true
	craft.build_prop("market_stall", 3)
	_once("a prop as surfaces")
	craft.surfaces_only = false
	_ok(craft.mill_wheel({}) != null, "OM4 the mill's wheel is made")
	_once("the mill's wheel")
	var sky := HamletSky.new()
	_ok(sky.leaf_mesh() != null, "OM4 a shutter's leaf is made")
	_once("a shutter's leaf")
	sky.free()

	var vol := VoxelVolume.new()
	vol.create(Vector3i(64, 16, 64))
	vol.set_palette_entry(1, Color(0.5, 0.4, 0.3), 0.0, false)
	vol.fill_box(Vector3i.ZERO, Vector3i(63, 3, 63), 1)
	var old := WorkerThreadPool.add_group_task(func(i: int) -> void:
		Craft.mark_cover(vol)
		Craft.mesh_of(vol, Vector2i(i * 16, 0), Vector2i(i * 16 + 16, 64), 1.0, Vector3.ZERO), 4, 1, true, "one mark: planted")
	WorkerThreadPool.wait_for_group_task_completion(old)
	marks = _take()
	_ok(_shared(marks) == 1, "OM5 planted, a group marks the volume it shares: %d marks, %d volumes shared" % [marks.size(), _shared(marks)])
	marks = []
	Craft.mark_watch = Callable()

	_ok(not (craft.pal._roles as Dictionary).is_empty(), "OM6 the craft's palette is settled before anyone shares it: %s" % str(craft.pal._roles))
	_ok(_only_read(craft.pal), "OM6 and only read when it is asked")
	var plain := VoxelPalette.new()
	_ok(_only_read(plain) and plain.made_of(&"metal") == craft.pal.made_of(&"metal"), "OM6 nor is one written that nobody settled, and it says the same")
	_ok(not _only_read(Noting.new()), "OM7 planted, a palette that notes the answer down")
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


func _only_read(pal: VoxelPalette) -> bool:
	var before := str(pal._roles)
	return pal.made_of(&"metal") != &"" and pal.made_of(&"metal") == pal.made_of(&"metal") and str(pal._roles) == before


func _once(what: String) -> void:
	var marks := _take()
	_ok(marks.size() == 1, "OM4 %s is marked once: %d" % [what, marks.size()])


## The backdrop's meshes against the old order on this one thread (mark, mesh, mark, mesh ...) and against a village without marks.
func _same(bd: Backdrop, vol: VoxelVolume) -> void:
	var holder := bd.find_child("TitleBackdropVoxels", true, false)
	var drawn: Array = holder.get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D).map(func(n: MeshInstance3D) -> Array: return _arrays(n.mesh as ArrayMesh))
	var bare := VoxelVolume.new()
	bare.create(vol.get_size())
	HamletPalette.new().apply_to(bare)
	bare.set_data(vol.get_data())
	var was: Array = []
	var blind: Array = []
	for cr in _chunks(vol.get_size()):
		Craft.mark_cover(vol)
		var m := Craft.mesh_of(vol, cr.position, cr.end, Backdrop.S, -bd._anchor)
		if m != null and m.get_surface_count() > 0:
			was.append(_arrays(m))
		var b := Craft.mesh_of(bare, cr.position, cr.end, Backdrop.S, -bd._anchor)
		if b != null and b.get_surface_count() > 0:
			blind.append(_arrays(b))
	_ok(drawn.size() > 1 and drawn == was, "OM2 %d meshes, the same as marked before every chunk (%d)" % [drawn.size(), was.size()])
	_ok(drawn != blind, "OM2 and not the same as without marks: the snow rule is in them")
