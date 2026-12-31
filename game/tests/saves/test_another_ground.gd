extends SceneTree
## An old journey opened inside a running new one, which stands on another ground, against the same journey opened by itself: whatever a
## script outside the ValleyWorld keeps (that one is built anew by each load) holds the same places. Every script variable of every node
## under the valley and of the objects they hold is walked; what differs between two openings by itself (who walks about, the
## clock) is left out.
##   godot --headless --path game --script res://tests/saves/test_another_ground.gd   [-- all=1]
## Planted, each run: the stable stays where the other ground had it; it must be found. With -- plant=places the bodies of the wild places
## stay on the ground of the journey he left, as they did until 25 December 2026 (ValleyPlaces._stand_bodies): the test fails.

const Lib := preload("res://tests/saves/home_land_lib.gd")
const FIX := "res://tests/saves/fixtures/released/playtest-2026-12-23_slopes"
const DEEP := 5
const NEAR_M := 0.02              # up or down: what the ground does; aside a body may drift by AWAY_M in its idle steps
const AWAY_M := 0.4
const ROWS := 400                 # entries of one list that are looked at
## Not held places but what goes on: the carts under way (by the hour), where a body's limbs are in its idle sway, the sounds just played, which way
## the camera looks (the compass's letters stand by it), where a body's last step had left it, which lights the lamp's pool has lent to the eye, where a wolf was about to
## leap or go round (it has these from its first such step on), which body of a place a worker has in hand, which cells somebody has asked about.
const GOES_ON: Array[String] = ["/RoadTraffic~1.groups[", "[anim]._", "/WildlifeHerds~1._carts[", "/Rig~", ".anim.", "._seg_prev", "/SoundBank~", "/WorldAudioBridge~", "/PlayerController~", "._was_at", "/FlagonLamp~1/OmniLight3D~",
	"[walk_round]", "[lunge_dir]", "[ashore]", "/PlaceBodies~1._busy[", "/MemoryPlaces~1._busy[", "/ValleyGroundedProps~1._near_cells[", "/CompassRibbon~1.letters["]

var fails := 0
var _seen := {}
var _out := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	fails += 0 if c else 1


## {place in the tree and variable: position} of all that is held outside the world.
func _held(lv: LivingValley) -> Dictionary:
	_seen.clear()
	_out = {}
	_seen[lv.world.get_instance_id()] = true
	_node(lv, "")
	return _out


func _node(n: Node, path: String) -> void:
	if _seen.has(n.get_instance_id()):
		return
	if n is Node3D and n.get_parent() is Node:
		_out[path + ":here"] = (n as Node3D).global_position
	_object(n, path, 0)
	var nth := {}
	for c in n.get_children():
		var called := String(c.name)
		if called.begins_with("@"):
			called = called.get_slice("@", 1)
		called = called.rstrip("0123456789")
		nth[called] = int(nth.get(called, 0)) + 1
		_node(c, "%s/%s~%d" % [path, called, nth[called]])


func _object(o: Object, path: String, deep: int) -> void:
	if _seen.has(o.get_instance_id()):
		return
	_seen[o.get_instance_id()] = true
	if o.get_script() == null:
		return
	for p: Dictionary in o.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_value(o.get(p["name"]), path + "." + String(p["name"]), deep)


func _value(v: Variant, path: String, deep: int) -> void:
	match typeof(v):
		TYPE_VECTOR3:
			_out[path] = v
		TYPE_VECTOR2:
			_out[path] = Vector3(v.x, 0.0, v.y)
		TYPE_TRANSFORM3D:
			_out[path] = (v as Transform3D).origin
		TYPE_DICTIONARY:
			if deep < DEEP:
				var n := 0
				for k: Variant in v:
					n += 1
					if n > ROWS:
						break
					_value(v[k], "%s[%s]" % [path, k if k is String or k is StringName or k is int or k is Vector2i else "#%d" % n], deep + 1)
		TYPE_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			if deep < DEEP:
				for i in mini(v.size(), ROWS):
					_value(v[i], "%s[%d]" % [path, i], deep + 1)
		TYPE_OBJECT:
			if is_instance_valid(v) and v is RefCounted and deep < DEEP:
				_object(v, path, deep + 1)


static func _same(a: Variant, b: Variant) -> bool:
	return a is Vector3 and b is Vector3 and (a == b or (absf(a.y - b.y) <= NEAR_M and Vector2(a.x - b.x, a.z - b.z).length() <= AWAY_M))


func _run() -> void:
	OS.set_environment("REALM_REGION", "0")
	ValleyPlaces.planted_old_ground = "plant=places" in OS.get_cmdline_user_args()
	var tmp := OS.get_user_data_dir().path_join("another_ground")
	DirAccess.make_dir_recursive_absolute(tmp)
	var want: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIX + "_expect.json"))
	var p := tmp.path_join("published.rlmsav")
	var f := FileAccess.open(p, FileAccess.WRITE)
	f.store_buffer(FileAccess.get_file_as_bytes(FIX + "_f3.rlmsav.gz").decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP))
	f.close()
	var alone: Array[Dictionary] = []
	for i in 3:
		var lv: LivingValley = await Lib.open(self, tmp, {"seed": int(want["seed"])})
		lv.quick_save_base = tmp.path_join("into.rlmsav")
		if i == 2:
			lv.action_quick_save()
			DirAccess.copy_absolute(p, lv.quick_save_path())
			var before := Vector3(ValleyMounts.of(lv).stable["pos"])
			# What was chance: the running journey has seen the ground where the old one's windmill stands (its places have bodies only where
			# nobody has been), and the forms of the two places the past has left are in a worker's hands at the very moment of the load.
			var seen := MapKnowledge.register(lv.session).reveal(lv.local_slot, Vector3(120.0, 0.0, -48.0), 90.0)
			var past := lv.find_child("MemoryPlaces", true, false) as MemoryStand
			var shaping := 0
			for r: Dictionary in past.rows if past != null else []:
				if past.is_up(String(r["id"])):
					past._drop(String(r["id"]))
				past._start(r)
				shaping += 1
			RumourBook.register(lv.session).slot(lv.local_slot)["planted"] = true
			_ok(seen > 0 and shaping == 2, "the new one has uncovered %d squares round the old one's windmill, %d forms are being shaped" % [seen, shaping])
			_ok(bool(lv.action_quick_load().get("ok", false)), "the old journey is opened inside the running new one")
			_ok(not RumourBook.register(lv.session).slot(lv.local_slot).has("planted"), "and nothing that was heard in the new one is known in it")
			_ok(not MapKnowledge.register(lv.session).is_revealed(lv.local_slot, 120.0, -48.0), "nor is the ground uncovered that the new one has seen")
			await _wait(90)
			await _earth(lv)
			_judge(alone, _held(lv), before)
		else:
			await Lib.close(self, lv)
			lv = await Lib.open(self, tmp, {"seed": int(want["seed"]), "save_path": p})
			for _k in 2:                                 # what moves meanwhile is somebody's walk
				await _wait(45)
				await _earth(lv)
				alone.append(_held(lv))
		await Lib.close(self, lv)
	print("SUMMARY %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)


## All the earth that is to stand open here is open: what hands dug, and the bare stone of the lodes in his sight. The earth asks for those in every
## twentieth frame only, and ninety ticks on a machine under load are fewer frames than that: whether it had asked was chance.
func _earth(lv: LivingValley) -> void:
	var e := ValleyEarth.of(lv)
	e._want_outcrops()
	e.settle()
	await process_frame


func _wait(n: int) -> void:
	for _i in n:
		await physics_frame


func _judge(alone: Array[Dictionary], inside: Dictionary, stable_was: Vector3) -> void:
	var steady := {}
	for k: String in alone[0]:
		if alone.all(func(o: Dictionary) -> bool: return _same(alone[0][k], o.get(k))) and not GOES_ON.any(func(g: String) -> bool: return k.contains(g)):
			steady[k] = alone[0][k]
	_ok(steady.size() > 500, "%d places are held outside the world, %d of them the same at every opening" % [alone[0].size(), steady.size()])
	var off := _off(steady, inside)
	_ok(off.is_empty(), "and the same when it is opened inside another journey: %d differ" % off.size())
	for k: String in off.slice(0, 2000 if OS.get_cmdline_user_args().has("all=1") else 40):
		print("     %s  %s, by itself %s" % [k, inside.get(k), steady[k]])
	var spoilt := inside.duplicate()
	for k: String in spoilt:
		if k.ends_with("ValleyMounts~1.stable[pos]"):
			spoilt[k] = stable_was
	_ok(_off(steady, spoilt).size() == off.size() + 1, "planted: the stable where the other ground had it is found")


static func _off(steady: Dictionary, now: Dictionary) -> Array:
	return steady.keys().filter(func(k: String) -> bool: return not _same(steady[k], now.get(k)))
