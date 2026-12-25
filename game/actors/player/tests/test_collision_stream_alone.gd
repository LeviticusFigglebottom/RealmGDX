extends SceneTree
## The background collision of a room (actors/player/collision_stream.gd) is built with nobody in it too: a worker that found no
## player used to go home without a chunk, and that piece of floor stayed without collision for good.
##   godot --headless --path game --script res://actors/player/tests/test_collision_stream_alone.gd [-- plant]
##   plant: a chunk is marked as taken by a worker that never builds it (must FAIL)

const StreamT := preload("res://actors/player/collision_stream.gd")
var _bad := 0


func _init() -> void:
	_go.call_deferred()


func _check(ok: bool, what: String) -> void:
	print("  [%s] %s" % ["PASS" if ok else "FAIL", what])
	_bad += int(not ok)


func _go() -> void:
	var here: Array = [Vector3(1, 1, 1)]
	await _room("with somebody in it", here, here)
	await _room("nobody ever came", [], [])
	await _room("he left before the workers began", here, [])
	print("COLLISION STREAM ALONE %s" % ("PASS" if _bad == 0 else "FAILED %d" % _bad))
	quit(mini(_bad, 1))


func _room(what: String, at_start: Array, later: Array) -> void:
	var v := VoxelVolume.new()
	v.create(Vector3i(64, 8, 64))
	var holder := Node3D.new()
	root.add_child(holder)
	var st: RefCounted = StreamT.new().setup(v, 16, 1.0 / 16.0, Vector3.ZERO, holder)
	st.test_delay_ms = 20                      # so that `later` is what the workers find
	st.start_background(at_start)
	if "plant" in OS.get_cmdline_user_args():
		st._mutex.lock()
		st._claimed[st._claimed.size() - 1] = 1
		st._mutex.unlock()
	var n := 0
	while not st.complete() and n < 600:
		st.pump(later)
		await physics_frame
		n += 1
	_check(st.complete(), "%s: %d of %d chunks after %d frames" % [what, st.ready_count(), st.total(), n])
	holder.free()
