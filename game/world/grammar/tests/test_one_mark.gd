extends SceneTree
## A volume is marked (VoxelCraft.mark_cover) once, by whoever owns it, and never by the tasks of a group that share it: the mark writes
## the volume. VoxelCraft.mesh_of used to mark before every mesh, and the title's village was meshed in chunks by a group: eleven workers
## wrote one volume at once and the game closed with a broken heap on its way back to the title.
##   godot --headless --path game --script res://world/grammar/tests/test_one_mark.gd
##   (OM1 and OM2 went with the title's own village: the title shows pictures taken in the game since 1 Jan.)
##   OM3 props grown side by side by a group's tasks: each volume is marked by its own task alone
##   OM4 whoever calls mesh_of has marked: a prop (as a mesh and as surfaces), the mill's wheel, a shutter's leaf
##   OM6 a palette is only read by whoever asks what a part is made of (VoxelPalette.made_of), settled or not; the craft's comes settled
##   OM7 planted: a palette that notes the answer down when it is first asked, as it did, is red
##   OM5 planted: a group that marks the volume it shares, as the backdrop did, is red (one task at a time, so nothing breaks here)

const Craft := preload("res://world/grammar/voxel_craft.gd")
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


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	Craft.mark_watch = _seen
	var craft := Craft.new()
	var grp := WorkerThreadPool.add_group_task(func(i: int) -> void: craft.build_prop(PROPS[i], i + 1), PROPS.size(), -1, true, "one mark: props")
	WorkerThreadPool.wait_for_group_task_completion(grp)
	var marks := _take()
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

