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
##   machine   a clockwork of rings starts to turn, and with it a hidden way of this level goes open; it never stops again
##   crack     the floor opens from the middle of the room toward him, a hair at first and then a gap; what is in it stays
## What is built for them: SiteMoments (_lamps, _figures, _boards, _orrery, _cracks).

var _lamps: Array = []                     # {at (voxel), cluster}: the fires of the room
var _out_at := PackedFloat32Array()        # when each goes out (seconds into "run")
var _k := PackedFloat32Array()             # how much each burns
var _heads: Array[Node3D] = []
var _crossed := 0.0
var _boards: Array = []                    # [body, where it stood, half its width with the side it falls to]
var _wave := 0
var called: Array[String] = []             # whoever has been called (tests)
var _rings: Array[Node3D] = []
var _gaps: Array[Node3D] = []              # the pieces of the gap, from the middle of the room on
var _hair: Array[Node3D] = []
var _hurt := false


func _ready_more() -> void:
	match String(m.stage):
		"dark", "kindle": _find_lamps()
		"watchers": _set_heads()
		"call": _set_boards()
		"machine": _set_rings()
		"crack":
			if way >= 0:
				_lay_gap()
				_open_to(1.0, 1.0)


func _more_tick(dt: float) -> void:
	match String(m.stage):
		"dark": _dark_tick()
		"kindle": _kindle_tick()
		"watchers": _watch_tick(dt)
		"call": _call_tick()
		"machine": _machine_tick(dt)
		"crack": _crack_tick(dt)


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
			if _k[i] <= low + 0.001 and posmod(i, 2) == 0:         # (_k holds 32 bits: 0.1 and 0.15 come back a hair over themselves)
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


# ------------------------------------------------------------------ the machine

func _set_rings() -> void:
	for r: Dictionary in m.rings:
		var sz := (r.vol as VoxelVolume).get_size()
		var arm := Node3D.new()
		add_child(arm)
		arm.position = _local(m.hub as Vector3)
		arm.rotation = r.tilt as Vector3
		var ring := _mesh(r.vol as VoxelVolume, -Vector3(sz) * 0.5)
		arm.add_child(ring)
		_rings.append(ring)
	if way >= 0:                                          # it was set going before: it turns, and is heard
		_sound("turn", _middle())
	var body := StaticBody3D.new()                        # nobody climbs in among the rings
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 18.5 * S
	sh.height = 40.0 * S
	cs.shape = sh
	body.add_child(cs)
	add_child(body)
	body.position = _local(Vector3((m.hub as Vector3).x, float((m.lo as Vector3i).y) + 20.0, (m.hub as Vector3).z))


## How far each ring has turned (tests).
func turned() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for r: Node3D in _rings:
		out.append(r.rotation.y)
	return out


func _machine_tick(dt: float) -> void:
	var speed := 0.0
	if phase == "warn":
		speed = 0.25 * sin(t * 22.0)                       # it strains against its own rust
		if t >= float(row.get("warn_s", 1.4)):
			_write("begun:0")
			_go("run")
			_sound("turn", _middle())
			happened.emit("turn")
	elif phase == "run":
		speed = lerpf(0.0, 2.2, smoothstep(0.0, 3.0, t)) if t < 3.0 else lerpf(2.2, 1.0, smoothstep(3.0, 7.0, t))
		if t >= float(row.get("open_s", 5.0)) and not m.has("fallen"):
			m["fallen"] = true
			var mine := way < 0
			way = 0
			m["begun"] = 0
			_say(String(row.get("after" if _open_way(mine) else "after_bare", "")))
			_shake(0.3, _middle())
			happened.emit("open")
		if t >= 7.0:
			_go("done")
			happened.emit("over")
	elif phase == "done":
		speed = 1.0
	for i in _rings.size():
		_rings[i].rotation.y += float((m.rings as Array)[i].rate) * speed * dt


## Opens the hidden way the machine is geared to. False when there is none, or it stood open.
func _open_way(mine: bool) -> bool:
	var id := String(m.secret)
	if id == "" or (sd.state(slot).cleared as Dictionary).has("secret:" + id):
		return false
	var session: Variant = sd.world.get(&"session")
	var v := _valley()
	if mine and session is Object and is_instance_valid(session) and (session as Object).has_method(&"submit_sim_command"):
		(session as Object).call(&"submit_sim_command", int(v.get(&"local_slot")) if v != null else 0, &"site_dungeon_progress", {site_id = site_id, action = "find_secret", arg = id})
	sd.sync_blockers(slot)
	var mp: Dictionary = (built.mission_points as Dictionary).get("secret:" + id, {})
	if mp.has("pos"):
		var at := _world(Vector3((mp.pos as Vector3i) - (built.get("origin", Vector3i.ZERO) as Vector3i)))
		_sound("open", at)
		_dust(at + Vector3(0.0, 1.0, 0.0), 40, 0.7)
	return true


# ------------------------------------------------------------------ the floor that opens

const PIECE := 10                                       # columns of the line in one piece

func _way_to_him() -> int:
	var p := _player()
	var got := 0
	var bd := INF
	for i in (m.cracks as Array).size():
		var cells: Array = (m.cracks as Array)[i].cells
		var d := INF
		for k in range(0, cells.size(), 8):
			d = minf(d, p.global_position.distance_to(_world(Vector3(cells[k] as Vector3i)))) if p != null else 0.0
		if d < bd:
			bd = d
			got = i
	return got


## The gap of `way` in pieces: what is in it, a finger over the floor's own face, and the edges thrown up beside it.
func _lay_gap() -> void:
	var cells: Array = (m.cracks as Array)[clampi(way, 0, (m.cracks as Array).size() - 1)].cells
	var pal: VoxelPalette = built.pal
	var deep: Array = pal.groups[&"moment_deep"]
	var edge: Array = pal.groups[&"moment_edge"]
	for k in range(0, cells.size(), PIECE):
		var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
		var hi := -lo
		for i in range(k, mini(k + PIECE, cells.size())):
			lo = lo.min(cells[i] as Vector3i)
			hi = hi.max(cells[i] as Vector3i)
		lo -= Vector3i(6, 1, 6)
		hi += Vector3i(7, 4, 7)
		for hair: bool in [true, false]:
			var vol := VoxelVolume.new()
			vol.create(hi - lo)
			pal.apply_to(vol)
			for i2 in range(k, mini(k + PIECE, cells.size())):
				var c := (cells[i2] as Vector3i) - lo
				var wide := 0 if hair else 1 + int(2.0 * sin(PI * clampf((i2 + 6.0) / (cells.size() + 6.0), 0.0, 1.0)))
				for x in range(-wide, wide + 1):
					for z in range(-wide, wide + 1):
						if x * x + z * z <= wide * wide + 1:
							vol.set_voxel(c.x + x, c.y, c.z + z, int(deep[int(VoxelVolume.hash3(c.x + x, 1, c.z + z) * 0.999 * deep.size())]))
				if not hair and VoxelVolume.hash3(cells[i2].x, 2, cells[i2].z) > 0.35:
					for s: int in [-1, 1]:                      # slabs heaved up at its lips
						for a in range(wide + 1, wide + 3):
							for up in (2 if a == wide + 1 else 1):
								var q := c + Vector3i(a * s, up, posmod(i2, 3) - 1)
								if vol.get_voxel(q.x, c.y, q.z) == 0:
									vol.set_voxel(q.x, q.y, q.z, int(edge[int(VoxelVolume.hash3(q.x >> 1, up, q.z >> 1) * 0.999 * edge.size())]))
			var n := _mesh(vol, Vector3.ZERO)
			add_child(n)
			n.global_position = _world(Vector3(lo)) - Vector3(0.0, 0.72 * S, 0.0)
			n.visible = false
			(_hair if hair else _gaps).append(n)
		if row.has("light") and posmod(k, PIECE * 3) == 0:
			var l := OmniLight3D.new()
			l.light_color = Color.html(String(row.light))
			l.omni_range = 3.6
			l.light_energy = 1.6
			l.position = Vector3(0.4, 0.5, 0.4)
			_gaps[_gaps.size() - 1].add_child(l)


## Shows the hair up to share `h` of its length and the gap up to share `g`.
func _open_to(h: float, g: float) -> void:
	for i in _gaps.size():
		var u := float(i) / _gaps.size()
		_gaps[i].visible = u < g
		_hair[i].visible = u < h and u >= g


## How much of it is open (tests).
func opened() -> float:
	var n := 0
	for g: Node3D in _gaps:
		n += 1 if g.visible else 0
	return float(n) / maxf(1.0, float(_gaps.size()))


func _on_gap() -> bool:
	var p := _player()
	if p == null or not p.is_on_floor():
		return false
	var cells: Array = (m.cracks as Array)[clampi(way, 0, (m.cracks as Array).size() - 1)].cells
	var last := int(cells.size() * opened())
	for i in range(0, last, 3):
		if _world(Vector3(cells[i] as Vector3i) + Vector3(0.5, 0.0, 0.5)).distance_to(p.global_position) < 0.34:
			return true
	return false


func _crack_tick(dt: float) -> void:
	var over := float(row.get("open_s", 2.4))
	if phase == "warn":
		if _gaps.is_empty():
			way = _way_to_him()
			_lay_gap()
		_open_to(t / float(row.get("warn_s", 1.6)), 0.0)
		if t >= float(row.get("warn_s", 1.6)):
			_write("begun:%d" % way)
			m["begun"] = way
			_go("run")
			_sound("open", _middle())
			_shake(0.6, _middle())
			happened.emit("crack")
	elif phase == "run":
		if _gaps.is_empty():                                # another's doing
			_lay_gap()
		_open_to(1.0, t / over)
		if not _hurt and _on_gap():
			_hurt = true
			_bite(float(row.get("hurt", 8.0)))
		if t >= over + 1.5:
			_open_to(1.0, 1.0)
			_call(int(row.get("come", 0)), "near")
			_say(String(row.get("after", "")))
			_go("done")
			happened.emit("over")
	elif phase == "done" and row.has("burn") and _on_gap():
		_bite(float(row.burn) * dt)


## It hurts; it never kills.
func _bite(k: float) -> void:
	var p := _player()
	if p != null and p.vitals != null and not p.is_down():
		p.vitals.hp = maxf(minf(p.vitals.hp, 1.0), p.vitals.hp - k)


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
