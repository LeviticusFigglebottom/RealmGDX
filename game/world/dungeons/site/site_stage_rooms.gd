class_name SiteStageRooms
extends SiteStage
## More moments of the kinds (SiteStage), each for any kind by its row in moments.json:
##   dark      the fires of the room go out, the farthest first; it stays dark until somebody lights them again by hand
##             (`flare`: for one breath they burn high first)
##   kindle    the fires of the room burn low until he is in it, then take one after another, the nearest first; they burn
##             on for good; `come` of those near it are called when the last has taken
##   watchers  stone figures along the walls turn their heads after whoever crosses; when he has gone, or they have had
##             enough of him, they all look at the door that leads on, and keep looking at it
##   call      benches go over; those of the room come at once, those near it after them, in waves
## What is built for them: SiteMoments (_lamps, _figures, _boards).

var _lamps: Array = []                     # {at (voxel), cluster}: the fires of the room
var _out_at := PackedFloat32Array()        # when each goes out (seconds into "run")
var _k := PackedFloat32Array()             # how much each burns
var _heads: Array[Node3D] = []
var _crossed := 0.0
var _boards: Array = []                    # [body, where it stood, half its width with the side it falls to]
var _wave := 0
var called: Array[String] = []             # whoever has been called (tests)


func _ready_more() -> void:
	match String(m.stage):
		"dark", "kindle": _find_lamps()
		"watchers": _set_heads()
		"call": _set_boards()


func _more_tick(dt: float) -> void:
	match String(m.stage):
		"dark": _dark_tick()
		"kindle": _kindle_tick()
		"watchers": _watch_tick(dt)
		"call": _call_tick()


## The room, in the world.
func _box() -> AABB:
	var rm: Dictionary = (built.rooms as Dictionary)[String(m.room)]
	var o := Vector3(built.get("origin", Vector3i.ZERO) as Vector3i)
	var a := _world(Vector3(rm.lo as Vector3i) - o)
	var b := _world(Vector3(rm.hi as Vector3i) - o)
	return AABB(a, b - a).abs().grow(0.4)


# ------------------------------------------------------------------ the dark

func _fx() -> ValleySiteDungeonFx:
	var vis := get_parent().get_node_or_null(^"DungeonVisuals") if get_parent() != null else null
	return vis.get_node_or_null(^"SiteFx") as ValleySiteDungeonFx if vis != null else null


func _find_lamps() -> void:
	_lamps = (m.lamps as Array).duplicate()
	_k.resize(_lamps.size())
	_k.fill(1.0)
	if String(m.stage) == "kindle":
		if way < 0:
			_k.fill(float(row.get("low_k", 0.12)))
			_burn.call_deferred()
		return
	if way >= 0:
		for i in _lamps.size():
			_k[i] = 1.0 if _lit(int((_lamps[i] as Dictionary).cluster)) else 0.0
		_burn.call_deferred()


func _lit(cluster: int) -> bool:
	return (m.lit as Array).has(cluster)


func strengths() -> PackedFloat32Array:
	return _k


## Puts every fire of the room to its strength, and the room's own soft light to their mean.
func _burn() -> void:
	var fx := _fx()
	if fx == null:
		return
	var sum := 0.0
	for i in _lamps.size():
		sum += _k[i]
		fx.dim(_world((_lamps[i] as Dictionary).at as Vector3), 0.35, _k[i])
	fx.dim_soft(_box(), lerpf(float(row.get("soft_k", 0.22)), 1.0, sum / maxf(1.0, float(_lamps.size()))))


func _dark_tick() -> void:
	if phase == "warn":
		for i in _lamps.size():
			_k[i] = (0.55 + 0.35 * sin(t * 31.0 + i * 2.1)) if not row.has("flare") else lerpf(1.0, float(row.flare), smoothstep(0.0, 0.5, t))
		_burn()
		if t >= float(row.get("warn_s", 0.8)):
			_write("begun:0")
			way = 0
			m["begun"] = 0
			_go("run")
	elif phase == "run":
		if _out_at.is_empty():                              # the farthest from him first: the dark comes to him
			var p := _player()
			var at := p.global_position if p != null else _box().get_center()
			var far := 0.1
			for l: Dictionary in _lamps:
				far = maxf(far, at.distance_to(_world(l.at as Vector3)))
			for l2: Dictionary in _lamps:
				_out_at.append(float(row.get("out_s", 1.8)) * (1.0 - at.distance_to(_world(l2.at as Vector3)) / far))
			way = 0
			m["begun"] = 0
		var last := 0.0
		for i in _lamps.size():
			last = maxf(last, _out_at[i])
			if _k[i] > 0.0 and t >= _out_at[i]:
				_k[i] = 0.0
				if posmod(i, 3) == 0:
					_sound("out", _world((_lamps[i] as Dictionary).at as Vector3))
		if not m.has("fallen"):
			_burn()
			if t >= last + 0.6:
				m["fallen"] = true
				_sound("dark", _box().get_center())
				happened.emit("dark")
		if t >= last + float(row.get("come_s", 3.0)):
			_call(int(row.get("come", 0)), "near")
			_say(String(row.get("after", "")))
			_go("done")
			happened.emit("over")


# ------------------------------------------------------------------ the fires that take

func _kindle_tick() -> void:
	if phase == "warn":
		if t >= float(row.get("warn_s", 0.8)):
			_write("begun:0")
			_go("run")
	elif phase == "run":
		way = 0
		m["begun"] = 0
		if _out_at.is_empty():
			var p := _player()
			var at := p.global_position if p != null else _box().get_center()
			var far := 0.1
			for l: Dictionary in _lamps:
				far = maxf(far, at.distance_to(_world(l.at as Vector3)))
			for l2: Dictionary in _lamps:
				_out_at.append(float(row.get("over_s", 3.0)) * at.distance_to(_world(l2.at as Vector3)) / far)
		var low := float(row.get("low_k", 0.12))
		var last := 0.0
		var moving := false
		for i in _lamps.size():
			last = maxf(last, _out_at[i])
			if t < _out_at[i] or _k[i] == 1.0:
				continue
			if _k[i] <= low and posmod(i, 2) == 0:
				_sound("lit", _world((_lamps[i] as Dictionary).at as Vector3))
			var a := t - _out_at[i]                               # it leaps up, and settles
			_k[i] = 1.0 if a >= 0.9 else maxf(low + 0.01, lerpf(low, 1.5, smoothstep(0.0, 0.3, a)) - 0.5 * smoothstep(0.35, 0.9, a))
			moving = true
		if moving:
			_burn()
		if t >= last + 1.0 and not m.has("fallen"):
			m["fallen"] = true
			_sound("full", _box().get_center())
			happened.emit("lit")
		if t >= last + float(row.get("come_s", 1.5)):
			_call(int(row.get("come", 0)), "near")
			_say(String(row.get("after", "")))
			_go("done")
			happened.emit("over")


# ------------------------------------------------------------------ those who watch

func _set_heads() -> void:
	for h: Dictionary in m.heads:
		var n := _mesh(m.head as VoxelVolume, Vector3(-4.5, 0.0, -4.5))
		add_child(n)
		n.position = _local(h.at as Vector3)
		n.rotation.y = float(h.yaw) if way < 0 else _yaw_to(n, _tell())
		_heads.append(n)


func _tell() -> Vector3:
	return _world(Vector3(m.tell as Vector3i))


## The turn of a head (its face is its +z) that looks at a world place.
func _yaw_to(n: Node3D, at: Vector3) -> float:
	var d := at - _world_of(n)
	return atan2(d.x, d.z)


func _world_of(n: Node3D) -> Vector3:
	return n.global_position


## Turns every head toward `to`; returns the most that is still wanting (radians).
func _turn_heads(to: Vector3, dt: float, rate: float) -> float:
	var left := 0.0
	for i in _heads.size():
		var n := _heads[i]
		var step := rate * dt * (0.8 + 0.1 * (i & 3))       # not like soldiers
		n.rotation.y += clampf(wrapf(_yaw_to(n, to) - n.rotation.y, -PI, PI), -step, step)
		left = maxf(left, absf(wrapf(_yaw_to(n, to) - n.rotation.y, -PI, PI)))
	return left


## How far the heads are from looking at a world place (radians, the worst of them; tests).
func off_from(at: Vector3) -> float:
	return _turn_heads(at, 0.0, 0.0)


func _watch_tick(dt: float) -> void:
	var rate := deg_to_rad(float(row.get("rate_deg", 42.0)))
	var p := _player()
	if phase == "warn":
		if p != null:
			_turn_heads(p.global_position, dt, rate)
		if t >= 1.2:
			_go("run")
			happened.emit("watch")
	elif phase == "run":
		if way >= 0 and not m.has("fallen"):                # begun by another: they have seen enough already
			_crossed = 1.0e6
		var here := _in_room()
		if not m.has("fallen") and here and p != null and _crossed < float(row.get("watch_s", 14.0)):
			_crossed += dt
			_turn_heads(p.global_position, dt, rate)
			return
		if not m.has("fallen"):
			m["fallen"] = true
			if way < 0:
				_write("begun:0")
			way = 0
			m["begun"] = 0
			_sound("away", _middle())
			t = 0.0
		if _turn_heads(_tell(), dt, rate * 0.7) < 0.01 and t > 0.5:
			if here:
				_say(String(row.get("after", "")))
			_go("done")
			happened.emit("over")


# ------------------------------------------------------------------ the call

func _set_boards() -> void:
	for b: Dictionary in m.get("boards", []):
		var sz := (b.vol as VoxelVolume).get_size()
		var body := AnimatableBody3D.new()
		body.sync_to_physics = false
		body.collision_layer = 1
		body.collision_mask = 0
		add_child(body)
		body.add_child(_mesh(b.vol as VoxelVolume, Vector3(-sz.x * 0.5, 0.0, -sz.z * 0.5)))
		var sh := BoxShape3D.new()
		sh.size = Vector3(sz) * S
		var cs := CollisionShape3D.new()
		cs.shape = sh
		cs.position.y = sz.y * 0.5 * S
		body.add_child(cs)
		body.position = _local(b.at as Vector3)
		body.rotation.y = float(b.yaw)
		_boards.append([body, body.position, float(b.over)])
		if way >= 0:
			_lay_over(_boards.size() - 1, 1.0)


## Board `i` goes over by its long edge: k 0 it stands, 1 it lies on its side.
func _lay_over(i: int, k: float) -> void:
	var b: Array = _boards[i]
	var n: Node3D = b[0]
	var side := signf(float(b[2]))
	var half := absf(float(b[2])) * S
	var yaw := n.rotation.y
	var out := Basis(Vector3.UP, yaw) * Vector3(0.0, 0.0, side)
	n.rotation = Vector3(side * k * PI * 0.5, yaw, 0.0)
	n.position = (b[1] as Vector3) + out * half * k + Vector3(0.0, half * k + sin(k * PI) * 0.12, 0.0)


## Those who could come: of this room ("room") or the nearest of the others ("near"). [[metres, record]].
func _callable(from: String) -> Array:
	var out: Array = []
	if best == null or not is_instance_valid(best):
		return out
	var at := _box().get_center()
	for rec: Dictionary in best.occupants:
		if not bool(rec.alive) or rec.has("db_boss") or bool(rec.get("lurk", false)) or called.has(String(rec.id)):
			continue
		var mine := String(rec.room_id) == String(m.room)
		if mine != (from == "room"):
			continue
		var d := best.cell_to_world(rec.cell as Vector3).distance_to(at)
		if mine or d <= float(row.get("reach_m", 40.0)):
			out.append([d, rec])
	out.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	return out


## Calls up to `n` of them to the player (DelveWits' own word for it: `called_slot`). Returns how many come.
func _call(n: int, from: String) -> int:
	var v := _valley()
	var who: Variant = v.get(&"local_slot") if v != null else null
	var got := 0
	for c: Array in _callable(from):
		if got >= n:
			break
		var rec: Dictionary = c[1]
		rec["called_slot"] = int(who) if who is int else 0
		rec["call_m"] = maxf(float(rec.get("call_m", 0.0)), float(row.get("reach_m", 40.0)) + 20.0)
		rec["cried_wake"] = true                            # they are the answer: they call no more
		called.append(String(rec.id))
		got += 1
	return got


func _call_tick() -> void:
	if phase == "warn" and t >= float(row.get("warn_s", 1.0)):
		_write("begun:0")
		way = 0
		m["begun"] = 0
		_go("run")
		if not _boards.is_empty():
			_sound("over", _middle())
			_shake(0.2, _middle())
		happened.emit("call")
	elif phase == "run":
		if t < 1.6:
			for i in _boards.size():
				var k := clampf((t - 0.12 * i) / 0.45, 0.0, 1.0)
				_lay_over(i, k * k)
		var waves: Array = row.get("waves", [])
		if _wave < waves.size():
			var w: Dictionary = waves[_wave]
			if t >= float(w.at_s):
				_wave += 1
				if _call(int(w.n), String(w.from)) > 0:
					_sound("wave", _box().get_center())
		elif t > 1.6 and (_all_down() or t > float(row.get("end_s", 90.0))):
			for i2 in _boards.size():
				_lay_over(i2, 1.0)
			if _all_down():
				_say(String(row.get("after", "")))
			_go("done")
			happened.emit("over")


func _all_down() -> bool:
	for id: String in called:
		var rec: Dictionary = best.find(id) if best != null and is_instance_valid(best) else {}
		if not rec.is_empty() and bool(rec.alive):
			return false
	return true


# ------------------------------------------------------------------ hands and eyes

func _comes_near() -> bool:
	var p := _player()
	if p == null or p.is_down():
		return false
	if String(m.stage) == "call" and _callable("room").size() + _callable("near").size() < int(row.get("least", 2)):
		return false                                        # nobody left to come: nothing happens
	return _inside >= float(row.get("wait_s", 2.0))


func _middle() -> Vector3:
	return _box().get_center()


func points() -> Dictionary:
	var out := {}
	if String(m.stage) == "dark" and phase == "done":
		var spots: Array = m.spots
		for i in spots.size():
			if not _lit(i):
				out["light:%d" % i] = _world(Vector3(spots[i] as Vector3i) + Vector3(0.5, 0.0, 0.5))
	return out


func prompt(_id: String) -> String:
	return "[E] %s" % String((row.get("light", {}) as Dictionary).get("prompt", ""))


## He strikes a light to a cluster of them: it burns again, for everyone and for good.
func use(id: String, _player_slot: int) -> Dictionary:
	if not points().has(id):
		return {ok = false, why = "no_such_point", opened = [], events = [], results = [], text = ""}
	var c := int(id.trim_prefix("light:"))
	(m.lit as Array).append(c)
	_write("lit:%d" % c)
	for i in _lamps.size():
		if int((_lamps[i] as Dictionary).cluster) == c:
			_k[i] = 1.0
	_burn()
	_sound("lit", _world(Vector3((m.spots as Array)[c] as Vector3i)))
	happened.emit("lit")
	return {ok = true, why = "", opened = [], events = [], results = [], text = String((row.get("light", {}) as Dictionary).get("line", ""))}
