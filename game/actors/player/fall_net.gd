extends RefCounted
## The safety net under the world (docs/BACKLOG.md "Fall-through", item 5), for EVERY player body (no player
## singleton: bodies are tracked by actor id, one ring of safe spots each).
##
## Each physics frame `check(body)`:
##   - remembers the body's last safe floor spots (on the floor and not out of the world; >= SPACING apart;
##     the last RING of them);
##   - respawns it at the oldest still-good spot if it drops below the kill plane, leaves the world's box, or
##     the world's own test (`probe`: e.g. "1 m under the terrain top", "inside solid voxels", "over the void")
##     says it is out of the world for UNDER_FRAMES frames in a row.
## Each respawn is printed, push_warning'd, appended to user://fall_log.txt and counted (`respawns`, `by_actor`).
## A respawn is a fall that every other protection failed to stop: tests want zero.
## Scripts that teleport a body call `teleported(body, at)`.
## A respawn spot that does not hold (the body is caught again within RECATCH_FRAMES of being put there) is marked bad
## and not used again; the next try takes another remembered spot, then the body's spawn (M2 verifier: a village body
## was put back at the same bad spot about 20 times).

const RING := 8
const SPACING := 0.5                  # m between remembered safe spots
const UNDER_FRAMES := 6
const RECATCH_FRAMES := 90            # caught again this soon after a respawn: the spot it was put on is bad

var kill_y := -INF                    # world y below which a body has certainly fallen out
var bounds := AABB()                  # the world's box (world metres); size zero = unbounded
## Callable(pos: Vector3) -> String: "" when the position is in the world, else why not. Optional.
var probe := Callable()
## Callable(pos: Vector3) -> bool: the spot may be used to respawn (still has a floor). Optional.
var spot_ok := Callable()
## Callable(body: CharacterBody3D, to: Vector3): sets a rescued body down (a world that streams holds it until the
## ground there is live). Optional; without it the body is put at `to`.
var place := Callable()
var label := "FallNet"
var disabled := false                 # control (`nonet`): count and log, but do not move the body
var respawns := 0
var by_actor := {}                    # actor id -> respawns
var last_reason := ""
var events: Array[String] = []

var _rings := {}                      # actor id -> Array[Vector3] (oldest first)
var _under := {}                      # actor id -> frames in a row out of the world
var _spawn := {}                      # actor id -> fallback spot
var _frames := {}                     # actor id -> checks so far
var _last := {}                       # actor id -> [spot it was last put on, frame]
var _bad := {}                        # actor id -> Array[Vector3] spots that did not hold
var bad_spots := 0                    # spots marked bad (diagnostics, tests)
var _file: FileAccess


func _init(p_label := "FallNet") -> void:
	label = p_label


func track(body: CharacterBody3D, spawn: Vector3, id := -1) -> void:
	var k := _key(body, id)
	_spawn[k] = spawn
	_rings[k] = [spawn] as Array[Vector3]
	_under[k] = 0


func _key(body: Node, id := -1) -> int:
	if id >= 0:
		return id
	var a: Variant = body.get("actor_id")
	return int(a) if a != null and int(a) != 0 else body.get_instance_id()


func teleported(body: CharacterBody3D, at: Vector3) -> void:
	var k := _key(body)
	_rings[k] = [at] as Array[Vector3]
	_under[k] = 0
	_last.erase(k)


## Why the position is out of the world ("" = it is not).
func out_reason(pos: Vector3) -> String:
	if pos.y < kill_y:
		return "below the kill plane (y %.2f < %.2f)" % [pos.y, kill_y]
	if bounds.size != Vector3.ZERO and not (pos.x >= bounds.position.x and pos.z >= bounds.position.z and pos.x <= bounds.end.x and pos.z <= bounds.end.z):
		return "outside the world"
	if probe.is_valid():
		return String(probe.call(pos))
	return ""


## Once per physics frame per body. Returns true if it respawned the body.
func check(body: CharacterBody3D) -> bool:
	var k := _key(body)
	if not _rings.has(k):
		track(body, body.global_position)
	var pos := body.global_position
	var why := out_reason(pos)
	_frames[k] = int(_frames.get(k, 0)) + 1
	var ring: Array[Vector3] = _rings[k]
	if why == "" and body.is_on_floor():
		if ring.is_empty() or ring[-1].distance_to(pos) > SPACING:
			ring.append(pos)
			if ring.size() > RING:
				ring.pop_front()
	var hard := pos.y < kill_y or why == "outside the world"
	if why == "":
		_under[k] = 0
		return false
	_under[k] = int(_under[k]) + 1
	if not hard and int(_under[k]) < UNDER_FRAMES:
		return false
	_respawn(body, k, why)
	return true


func _respawn(body: CharacterBody3D, k: int, why: String) -> void:
	respawns += 1
	by_actor[k] = int(by_actor.get(k, 0)) + 1
	_under[k] = 0
	var ring: Array[Vector3] = _rings[k]
	var now := int(_frames.get(k, 0))
	var again := _last.has(k) and now - int(_last[k][1]) < RECATCH_FRAMES
	if again:
		if not _bad.has(k):
			_bad[k] = []
		(_bad[k] as Array).append(_last[k][0])
		bad_spots += 1
	var to: Vector3 = _spawn.get(k, body.global_position)
	for p: Vector3 in ring:                 # the oldest spot that is still good (a step or two back)
		if out_reason(p) == "" and (not spot_ok.is_valid() or bool(spot_ok.call(p))) and not _is_bad(k, p):
			to = p
			break
	_last[k] = [to, now]
	last_reason = why
	var msg := "FALL-THROUGH caught #%d: actor %d at %s %s; respawned at %s" % [respawns, k, pos_str(body.global_position), why, pos_str(to)]
	if not again:                       # one message a fall: a body that did not hold was told 8,508 times
		events.append(msg)
		push_warning(msg)
		print("%s: %s" % [label, msg])
		_write(msg)
	if disabled:
		return
	if place.is_valid():
		place.call(body, to + Vector3(0, 0.05, 0))
	else:
		body.global_position = to + Vector3(0, 0.05, 0)
	body.velocity = Vector3.ZERO
	if "knock" in body:
		body.set("knock", Vector3.ZERO)
	body.reset_physics_interpolation()
	_rings[k] = [to] as Array[Vector3]


func _is_bad(k: int, p: Vector3) -> bool:
	for q: Vector3 in _bad.get(k, []):
		if q.distance_to(p) < 0.3:
			return true
	return false


static func pos_str(p: Vector3) -> String:
	return "(%.2f, %.2f, %.2f)" % [p.x, p.y, p.z]


func _write(msg: String) -> void:
	if _file == null:
		_file = FileAccess.open("user://fall_log.txt", FileAccess.READ_WRITE)
		if _file == null:
			_file = FileAccess.open("user://fall_log.txt", FileAccess.WRITE)
		if _file:
			_file.seek_end()
	if _file:
		_file.store_line("%s %s %s" % [Time.get_datetime_string_from_system(), label, msg])
		_file.flush()
