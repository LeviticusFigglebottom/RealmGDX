class_name SiteStage
extends Node3D
## The moment of a kind (SiteMoments), played in the mounted level: what is seen, heard and changed. A child of the level's
## node (ValleySiteDungeons._commit; `stage` in the slot's state), in that node's metres.
##
## It begins once the player is well inside the room, and is written down for everyone the instant it changes something
## (the bus command site_dungeon_progress "moment"); this node plays what is written, whoever began it, and a level loaded
## afterwards stands as it ended. Nothing takes the player's hands or eyes. Nobody is shut in: a passage that has come
## down is never filled while somebody stands in it, and is cleared by hand from either side.
## Times, words and sounds: moments.json. No theme nouns here.

signal happened(what: String)             # "warn", "fall", "stone", "dig", "open", "rise", "tide", "over" (tests; a camera)

const S := SiteMoments.S
const POLL_S := 0.25
const KEEP_CLEAR := 6.0                    # voxels round a heap in which nobody may stand when it falls
const TIDE_STEPS := 16

var sd: ValleySiteDungeons = null
var slot := -1
var built: Dictionary = {}
var m: Dictionary = {}
var row: Dictionary = {}
var best: DungeonBestiary = null
var site_id := ""
var phase := "wait"                        # wait, warn, run, done
var t := 0.0                               # seconds in this phase
var way := -1
var pulls := 0
var sounds_made: Array = []                # [when, cue, world position] (tests; the list for the sound lane)
var _poll := 0.0
var _inside := 0.0                         # how long the player has been in the room
var _stones: Array = []                    # [node or null, world place, lands at, landed]
var _heap: Node3D = null                    # the fallen stones, while they are a body of their own
var _sleepers: Array = []                  # the rowers: {body, head, riser id or "", falls: seconds or -1, from, to}
var _lights: Array = []                    # [light, its energy]
var _light_back := -1.0
var _hull: AnimatableBody3D = null
var _water: MeshInstance3D = null
var _tide := 0.0
var _step := -1


static func make(p_sd: ValleySiteDungeons, p_slot: int, p_built: Dictionary, p_best: DungeonBestiary) -> SiteStage:
	if not p_built.has("moment"):
		return null
	var n: SiteStage = SiteStage.new() if String((p_built.moment as Dictionary).stage) in ["collapse", "crew", "tide"] \
		else (load("res://world/dungeons/site/site_stage_rooms.gd") as GDScript).new() as SiteStage
	n.name = "SiteStage"
	n.sd = p_sd
	n.slot = p_slot
	n.built = p_built
	n.m = p_built.moment
	n.row = n.m.row
	n.best = p_best
	return n


func _ready() -> void:
	site_id = String(sd.state(slot).get("site_id", ""))
	way = int(m.begun)
	match String(m.stage):
		"crew": _seat_the_crew()
		"tide": _float_the_hull()
		_: _ready_more()
	if way >= 0:
		phase = "done"


## The stages of SiteStageRooms.
func _ready_more() -> void:
	pass


func _more_tick(_dt: float) -> void:
	pass


# ------------------------------------------------------------------ who and where

func _valley() -> Node:
	return sd.world.get_parent() if sd != null and is_instance_valid(sd.world) else null


func _player() -> RigActor:
	var v := _valley()
	var a: Variant = v.get(&"player_actor") if v != null else null
	return a as RigActor if a is RigActor and is_instance_valid(a) else null


func _in_room() -> bool:
	var p := _player()
	return p != null and sd.room_at(slot, p.global_position) == String(m.room)


func _local(cell: Vector3) -> Vector3:
	return (cell + ValleySiteDungeons.local_off_of((built.volume as VoxelVolume).get_size())) * S


func _world(cell: Vector3) -> Vector3:
	return sd.cell_world(slot, cell)


func _tags() -> Array:
	var save := ValleySiteDungeons.save_of(sd.world.get(&"session"))
	return save.moment_tags(site_id) if save != null else []


func _write(tag: String) -> void:
	var session: Variant = sd.world.get(&"session")
	var v := _valley()
	if session is Object and is_instance_valid(session) and (session as Object).has_method(&"submit_sim_command"):
		(session as Object).call(&"submit_sim_command", int(v.get(&"local_slot")) if v != null else 0, &"site_dungeon_progress", {site_id = site_id, action = "moment", arg = tag})


func _say(line: String) -> void:
	var v := _valley()
	var hud: Variant = v.get(&"hud") if v != null else null
	if line != "" and hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line, 5.0)


func _sound(when: String, at: Vector3, caption := "") -> void:
	var s: Array = (row.get("sounds", {}) as Dictionary).get(when, [])
	if s.size() < 3:
		return
	sounds_made.append([when, String(s[0]), at])
	var v := _valley()
	var bank: Variant = v.get(&"sound_bank") if v != null else null
	if bank is SoundBank and is_instance_valid(bank) and s.size() > 3:       # it goes on: the bank's pool plays a loop once
		var v3 := LoopVoice.at(self, bank as SoundBank, StringName(String(s[0])), 34.0, float(s[2]))
		v3.pitch_scale = float(s[1])
		v3.global_position = at
	elif bank is SoundBank and is_instance_valid(bank):
		(bank as SoundBank).play_3d(StringName(String(s[0])), at, SoundBank.BUS_SFX, hash(when) & 0xffff, slot, float(s[1]), float(s[2]), 34.0, caption)


func _shake(k: float, at: Vector3) -> void:
	var v := _valley()
	var p := _player()
	var pc: Variant = v.get(&"player_ctrl") if v != null else null
	if p != null and pc is Object and is_instance_valid(pc) and (pc as Object).has_method(&"add_shake"):
		(pc as Object).call(&"add_shake", k * clampf(1.4 - p.global_position.distance_to(at) / 14.0, 0.0, 1.0))


# ------------------------------------------------------------------ the clock

func _physics_process(dt: float) -> void:
	t += dt
	_poll += dt
	if phase == "wait" and _poll >= POLL_S:
		_inside = _inside + _poll if _in_room() else 0.0
		_poll = 0.0
		if SiteMoments.begun(_tags()) >= 0:            # someone else's doing
			way = SiteMoments.begun(_tags())
			_go("run")
		elif _inside > 0.0 and _comes_near():
			_warn()
	match String(m.stage):
		"collapse": _collapse_tick()
		"crew": _crew_tick(dt)
		"tide": _tide_tick(dt)
		_: _more_tick(dt)


func _go(p: String) -> void:
	phase = p
	t = 0.0


## The player is where it can be seen, and it can happen without harm to him.
func _comes_near() -> bool:
	var p := _player()
	if p == null or p.is_down():
		return false
	if String(m.stage) == "collapse":
		way = _nearest_way(p.global_position)
		return way >= 0 and p.global_position.distance_to(_way_at(way)) >= 2.4 and not _hero_in(way)     # out from under it: the fall follows the warning
	var a := _world(Vector3(m.lo as Vector3i))
	var b := _world(Vector3(m.hi as Vector3i))
	var q := p.global_position
	var off := Vector2(maxf(maxf(a.x - q.x, q.x - b.x), 0.0), maxf(maxf(a.z - q.z, q.z - b.z), 0.0)).length()
	return off <= float(row.get("near_m", 5.0)) or _inside >= float(row.get("wait_s", 8.0))


func _warn() -> void:
	_go("warn")
	_say(String(row.get("line", "")))
	var at := _middle()
	_sound("warn", at)
	_shake(0.25, at)
	happened.emit("warn")


func _middle() -> Vector3:
	if String(m.stage) == "collapse":
		return _way_at(way) + Vector3(0.0, 1.6, 0.0)
	return (_world(Vector3(m.lo as Vector3i)) + _world(Vector3(m.hi as Vector3i))) * 0.5


# ------------------------------------------------------------------ the passage that comes down

func _way_at(n: int) -> Vector3:
	var w: Dictionary = (m.ways as Array)[n]
	var lo := Vector3(w.lo as Vector3i)
	var hi := Vector3(w.hi as Vector3i)
	return _world(Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5))


## The way he has come by: nearest to him while he is new in the room.
func _nearest_way(p: Vector3) -> int:
	if way >= 0 and phase != "wait":
		return way
	var got := int(m.get("came_by", -1))
	if got < 0 or _inside <= POLL_S * 1.5:
		var bd := INF
		for i in (m.ways as Array).size():
			var d := _way_at(i).distance_to(p)
			if d < bd:
				bd = d
				got = i
		m["came_by"] = got
	return got


func _hero_in(n: int) -> bool:
	var w: Dictionary = (m.ways as Array)[n]
	var lo := Vector3(w.slo as Vector3i) - Vector3.ONE * KEEP_CLEAR
	var hi := Vector3(w.shi as Vector3i) + Vector3.ONE * KEEP_CLEAR
	var p := _player()
	return p != null and AABB(_world(lo), (hi - lo) * S).has_point(p.global_position + Vector3(0.0, 0.5, 0.0))


## Another way in that may come down when a foe stands under the first and does not move; -1 none.
func _other_way() -> int:
	var p := _player()
	for i in (m.ways as Array).size():
		if i != way and p != null and p.global_position.distance_to(_way_at(i)) >= 2.4 and _way_free(i):
			return i
	return -1


## Nobody, hero, friend or foe, stands where the stones will lie.
func _way_free(n: int) -> bool:
	return _who_in(n) == ""


## Whoever stands there: "hero", an occupant's id, a body's name; "" nobody.
func _who_in(n: int) -> String:
	var w: Dictionary = (m.ways as Array)[n]
	var lo := Vector3(w.slo as Vector3i) - Vector3.ONE * KEEP_CLEAR
	var hi := Vector3(w.shi as Vector3i) + Vector3.ONE * KEEP_CLEAR
	var box := AABB(_world(lo), (hi - lo) * S)
	if _hero_in(n):
		return "hero"
	if best != null and is_instance_valid(best):
		for rec: Dictionary in best.occupants:
			if bool(rec.alive) and box.has_point(best.cell_to_world(rec.cell as Vector3) + Vector3(0.0, 0.5, 0.0)):
				return String(rec.id)
	var sh := BoxShape3D.new()
	sh.size = box.size
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sh
	q.transform = Transform3D(Basis.IDENTITY, box.get_center())
	q.collision_mask = 0xffffffff
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 32):
		if hit.collider is CharacterBody3D:
			return String((hit.collider as Node).name)
	return ""


func _collapse_tick() -> void:
	if phase == "warn":
		var warn := float(row.get("warn_s", 1.8))
		if Engine.get_physics_frames() % 14 == 0:
			_dust(_way_at(way) + Vector3(randf_range(-0.6, 0.6), 2.0, randf_range(-0.6, 0.6)), 10, 0.25)
		if t >= warn and _way_free(way):
			_write("begun:%d" % way)
			_go("run")
		elif t >= warn + 2.0 and not _hero_in(way) and _other_way() >= 0:
			way = _other_way()
			t = maxf(0.0, warn - 0.8)                  # dust runs from that one now
	elif phase == "run":
		if t <= 0.05 or not m.has("fallen"):
			if not _way_free(way):                 # (written by another; one of ours stands there: it waits for him)
				t = 0.0
				return
			_fall()
		_stones_tick()
		if t > 6.0 and _stones.is_empty():
			_say(String(row.get("after", "")))
			_go("done")
			happened.emit("over")


func _fall() -> void:
	m["fallen"] = true
	m["begun"] = way
	var b := SiteMoments.heap(built, way)
	if b.is_empty():
		_go("done")
		return
	(sd.state(slot).cleared as Dictionary).erase(SiteMoments.RUBBLE)
	b["apart"] = true                              # drawn as a body of its own: the level's chunks need not be made anew
	_heap_changed(b)
	if best != null and is_instance_valid(best) and best.get(&"paths") != null and (best.get(&"paths") as Object).has_method(&"shut_door"):
		(best.get(&"paths") as Object).call(&"shut_door", SiteMoments.RUBBLE, b.lo, b.hi)
	var at := _way_at(way) + Vector3(0.0, 1.0, 0.0)
	_dust(at, 90, 1.1)
	_sound("fall", at)
	_shake(0.75, at)
	happened.emit("fall")
	var S_: Dictionary = row.get("stones", {})
	var p := _player()
	if p == null or not _in_room():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(site_id)
	for i in int(S_.get("n", 0)):
		var ring: Array = S_.get("ring_m", [1.2, 3.4])
		var a := rng.randf() * TAU
		var r := rng.randf_range(float(ring[0]), float(ring[1])) if i > 0 else 0.0     # the first where he stands now: he must step aside
		var spot := p.global_position + Vector3(cos(a) * r, 0.0, sin(a) * r)
		if sd.room_at(slot, spot + Vector3(0.0, 0.3, 0.0)) == String(m.room):
			_stones.append([null, spot, 0.9 + float(S_.get("warn_s", 1.1)) + 0.45 * i, false])


func _heap_changed(b: Dictionary) -> void:
	var o: Vector3i = built.get("origin", Vector3i.ZERO)
	if not bool(b.get("apart", false)):
		sd._rebuild_chunks(slot, ValleySiteDungeons.chunks_of((b.lo as Vector3i) - o, (b.hi as Vector3i) - o))
		return
	if is_instance_valid(_heap):
		_heap.queue_free()
	var lo: Vector3i = (b.lo as Vector3i) - o - Vector3i.ONE
	var vol := VoxelVolume.new()
	vol.create((b.hi as Vector3i) - o - lo + Vector3i.ONE)
	(built.pal as VoxelPalette).apply_to(vol)
	var cells: Array[Vector3i] = b.cells
	var ids: PackedInt32Array = b.ids
	var most := int(b.get("left_to", 1 << 20))
	for i in cells.size():
		var c := cells[i] - lo
		if cells[i].y < most:
			vol.set_voxel(c.x, c.y, c.z, ids[i])
	_heap = _mesh(vol, Vector3.ZERO)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	var sz := vol.get_size()
	sh.set_faces(vol.build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, Vector3.ZERO))
	sh.backface_collision = true
	cs.shape = sh
	body.add_child(cs)
	_heap.add_child(body)
	add_child(_heap)
	_heap.global_position = _world(Vector3(lo))
	b["body"] = _heap


func _stones_tick() -> void:
	var S_: Dictionary = row.get("stones", {})
	var warn := float(S_.get("warn_s", 1.1))
	var keep: Array = []
	for s: Array in _stones:
		var left := float(s[2]) - t
		var at: Vector3 = s[1]
		if left <= warn and Engine.get_physics_frames() % 9 == 0 and left > 0.0:
			_dust(at + Vector3(0.0, 2.6, 0.0), 4, 0.1)            # a thread of dust says where
		if left <= 0.45 and s[0] == null:
			s[0] = _stone()
		var n: Node3D = s[0]
		if n != null and left > 0.0:
			n.global_position = at + Vector3(0.0, 0.2 + 9.8 * 0.5 * (pow(0.45, 2.0) - pow(0.45 - left, 2.0)) * 3.0, 0.0)
			n.rotate_x(0.08)
		if left > 0.0:
			keep.append(s)
			continue
		if n != null:
			n.global_position = at + Vector3(0.0, 0.12, 0.0)       # it stays where it fell
		_dust(at, 16, 0.3)
		_sound("stone", at)
		_shake(0.3, at)
		happened.emit("stone")
		var p := _player()
		if p != null and p.vitals != null and not p.is_down() and Vector2(p.global_position.x - at.x, p.global_position.z - at.z).length() <= float(S_.get("radius_m", 0.8)):
			p.vitals.hp = maxf(1.0, p.vitals.hp - float(S_.get("hurt", 9.0)))
	_stones = keep


func _stone() -> Node3D:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(9, 7, 9))
	var pal: VoxelPalette = built.pal
	pal.apply_to(vol)
	var rock: Array = pal.groups[&"drock"]
	for x in 9:
		for y in 7:
			for z in 9:
				if Vector3((x - 4) / 4.4, (y - 3) / 3.4, (z - 4) / 4.4).length() + VoxelVolume.hash3(x, y, z) * 0.12 < 1.0:
					vol.set_voxel(x, y, z, int(rock[int(VoxelVolume.hash3(x >> 1, y >> 1, z >> 1) * 0.999 * rock.size())]))
	var n := _mesh(vol, Vector3(-4.5, -3.5, -4.5))
	add_child(n)
	return n


# ------------------------------------------------------------------ the key

## Where the key does something: {id: world position}.
func points() -> Dictionary:
	if String(m.stage) != "collapse" or not m.has("fallen") and int(m.begun) < 0 or bool(m.dug):
		return {}
	return {"dig": _dig_at()}


## Before the stones on the side he stands on.
func _dig_at() -> Vector3:
	var w: Dictionary = (m.ways as Array)[way]
	var at := _way_at(way)
	var p := _player()
	if p == null or (p.global_position - at).dot(Vector3(w.out as Vector3i)) > 0.0:
		return at
	return at + (w.shift as Vector3)


func prompt(_id: String) -> String:
	return "[E] %s" % String((row.get("dig", {}) as Dictionary).get("prompt", ""))


## One pull at the heap: it sinks from the top; the last one opens the way, for everyone.
func use(id: String, _player_slot: int) -> Dictionary:
	var out := {ok = true, why = "", opened = [], events = [], results = [], text = ""}
	if id != "dig" or points().is_empty():
		return {ok = false, why = "no_such_point", opened = [], events = [], results = [], text = ""}
	var d: Dictionary = row.get("dig", {})
	var of := int(d.get("pulls", 4))
	pulls += 1
	var says: Array = d.get("lines", [])
	if not says.is_empty():
		out.text = String(says[mini(pulls - 1, says.size() - 1)])
	var at := _dig_at()
	_sound("dig", at + Vector3(0.0, 0.8, 0.0))
	_dust(at + Vector3(0.0, 0.8, 0.0), 14, 0.35)
	if pulls >= of:
		_write("dug")
		out.opened = sd.sync_blockers(slot)
		m["dug"] = true
		if best != null and is_instance_valid(best) and best.has_method(&"door_opened"):
			best.call(&"door_opened", SiteMoments.RUBBLE)
		happened.emit("open")
		return out
	for b: Dictionary in built.blockers:
		if String(b.id) == SiteMoments.RUBBLE:
			var lo: Vector3i = b.lo
			var hi: Vector3i = b.hi
			var down_to := lerpf(float(hi.y), float(lo.y), float(pulls) / of)
			var vol: VoxelVolume = built.volume
			for c: Vector3i in b.cells:
				if c.y >= down_to:
					vol.set_voxel(c.x, c.y, c.z, 0)
			b["left_to"] = ceili(down_to)
			_heap_changed(b)
	happened.emit("dig")
	return out


# ------------------------------------------------------------------ the crew

func _seat_the_crew() -> void:
	var seats: Array = m.seats
	var risers: Array = m.get("risers", [])
	var key := SiteMoments.crew_key(built)
	for i in seats.size():
		var nth := risers.find(i)
		if nth >= 0 and (way >= 0 or bool(m.over)):       # he has got up already
			continue
		var s: Dictionary = seats[i]
		var body := _bones(false)
		var head := _bones(true)
		add_child(body)
		body.position = _local(Vector3(s.at as Vector3i) + Vector3(0.5, 0.0, 0.5))
		body.rotation.y = float(s.yaw) + PI
		body.add_child(head)
		head.position = Vector3(0.0, 13.0, 2.0) * S
		head.rotation.x = 0.7
		_sleepers.append({body = body, head = head, riser = "site_%s#%d" % [key, nth] if nth >= 0 else "", falls = -1.0,
			from = body.position, to = _local(Vector3(s.foot as Vector3i) + Vector3(0.5, 2.0, 0.5))})
	if best != null and is_instance_valid(best) and way < 0 and not _riser_ids().is_empty():
		best.lie_dormant(_riser_ids())
		for id: String in _riser_ids():
			_show(id, false)


func _riser_ids() -> Array[String]:
	var out: Array[String] = []
	for i in (m.get("risers", []) as Array).size():
		out.append("site_%s#%d" % [SiteMoments.crew_key(built), i])
	return out


func _show(id: String, on: bool) -> void:
	var rec := best.find(id)
	if not rec.is_empty():
		rec["unseen"] = not on


## A rower: ribs, arms to the oar, folded legs; or his skull.
func _bones(skull: bool) -> MeshInstance3D:
	var vol := VoxelVolume.new()
	vol.create(Vector3i(16, 16, 16))
	var pal: VoxelPalette = built.pal
	pal.apply_to(vol)
	var bone: Array = pal.groups[&"bone"]
	var put := func(x: int, y: int, z: int) -> void:
		vol.set_voxel(x, y, z, int(bone[int(VoxelVolume.hash3(x, y, z) * 0.999 * bone.size())]))
	if skull:
		for x in range(6, 10):
			for y in range(0, 5):
				for z in range(5, 10):
					var eye := z == 9 and y == 2 and x in [6, 9]
					var jaw := y == 0 and (z < 7 or x in [6, 9])
					if not eye and not jaw:
						put.call(x, y, z)
	else:
		for y in range(0, 13):                                # the spine, a little bent over the oar
			put.call(7, y, 6 + (y >> 2))
			put.call(8, y, 6 + (y >> 2))
		for r in 4:                                           # ribs
			var y2 := 5 + r * 2
			for x in range(5, 11):
				put.call(x, y2, 9 + (y2 >> 3))
			for z in range(6, 10):
				put.call(4, y2, z)
				put.call(11, y2, z)
		for x in range(4, 12):                                # hips and shoulders
			put.call(x, 0, 7)
			put.call(x, 12, 9)
		for s: int in [4, 11]:                                # thighs forward, shins down, arms to the oar
			for z in range(8, 14):
				put.call(s, 0, z)
			for y in range(9, 12):
				put.call(s, y, 10)
			for z in range(10, 15):
				put.call(s, 8, z)
	var n := _mesh(vol, Vector3(-8.0, 0.0, -8.0))
	return n


func _crew_tick(dt: float) -> void:
	var first := float(row.get("first_s", 1.6))
	if phase == "warn":
		_gutter(minf(1.0, t / 0.6))
		for s: Dictionary in _sleepers:
			(s.head as Node3D).rotation.x = lerpf(0.7, -0.15, smoothstep(0.2, 1.3, t))
		if t >= first:
			_write("begun:0")
			way = 0
			m["begun"] = 0
			_go("run")
			happened.emit("rise")
	elif phase == "run":
		var every := float(row.get("every_s", 1.5))
		var nth := 0
		var standing := 0
		for s: Dictionary in _sleepers:
			(s.head as Node3D).rotation.x = -0.15
			if String(s.riser) == "":
				continue
			if float(s.falls) < 0.0 and t >= nth * every:
				s.falls = 0.0
				_sound("rise", (s.body as Node3D).global_position)
			nth += 1
			if float(s.falls) < 0.0 or not (s.body as Node3D).visible:
				continue
			s.falls = float(s.falls) + dt                        # he goes over the side, and what falls down gets up
			var k := clampf(float(s.falls) / 0.55, 0.0, 1.0)
			var b: Node3D = s.body
			b.position = (s.from as Vector3).lerp(s.to as Vector3, k) + Vector3(0.0, sin(k * PI) * 0.35, 0.0)
			b.rotation.x = k * 1.5
			if k >= 1.0:
				b.visible = false
				_dust(b.global_position, 8, 0.2)
				if best != null and is_instance_valid(best):
					var ids: Array[String] = [String(s.riser)]
					_show(ids[0], true)
					best.wake_dormant(DungeonBestiary.STIR_S, ids)
		if best != null and is_instance_valid(best) and t > every * 4.0:
			for id: String in _riser_ids():
				var rec := best.find(id)
				if not rec.is_empty() and (bool(rec.alive) or bool(rec.get("dormant", false)) or float(rec.rise_at) >= 0.0):
					standing += 1
			if standing == 0:
				_say(String(row.get("after", "")))
				_light_back = 0.0
				_go("done")
				happened.emit("over")
	if _light_back >= 0.0:
		_light_back += dt
		_gutter(1.0 - minf(1.0, _light_back / 2.0))
		if _light_back >= 2.0:
			_light_back = -1.0


## The room's lights sink to light_k of themselves (k 1), or come back (k 0).
func _gutter(k: float) -> void:
	var vis := get_parent().get_node_or_null(^"DungeonVisuals") if get_parent() != null else null
	if vis == null:
		return
	if _lights.is_empty():
		var a := _world(Vector3(m.lo as Vector3i))
		var b := _world(Vector3(m.hi as Vector3i))
		for n: Node in vis.find_children("*", "OmniLight3D", true, false):
			if (n as OmniLight3D).global_position.distance_to((a + b) * 0.5) < 9.0:
				_lights.append([n, (n as OmniLight3D).light_energy])
	var fx := vis.get_node_or_null(^"SiteFx") as ValleySiteDungeonFx
	for l: Array in _lights:
		if is_instance_valid(l[0]) and fx != null:
			fx.dim((l[0] as OmniLight3D).global_position, 0.8, lerpf(1.0, float(row.get("light_k", 0.35)), k))


# ------------------------------------------------------------------ the tide

func _float_the_hull() -> void:
	var hv: VoxelVolume = m.hull
	var sz := hv.get_size()
	var off := Vector3(-sz.x * 0.5, 0.0, -sz.z * 0.5)
	_hull = AnimatableBody3D.new()
	_hull.name = "Hull"
	_hull.sync_to_physics = false
	_hull.collision_layer = 1
	_hull.collision_mask = 0
	add_child(_hull)
	_hull.add_child(_mesh(hv, off))
	var f := hv.build_collision(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, off)
	if not f.is_empty():
		var sh := ConcavePolygonShape3D.new()
		sh.set_faces(f)
		sh.backface_collision = true
		var cs := CollisionShape3D.new()
		cs.shape = sh
		_hull.add_child(cs)
	var wm: ArrayMesh = m.get("water_mesh", null)
	if wm != null and wm.get_surface_count() > 0:
		_water = MeshInstance3D.new()
		_water.name = "TideWater"
		_water.mesh = wm
		var mat: Variant = sd.world.get(&"_dungeon_water_mat")
		if mat is Material:
			for i in wm.get_surface_count():
				_water.set_surface_override_material(i, mat as Material)
		add_child(_water)
	_tide = 1.0 if way >= 0 else 0.0
	_set_tide(0.0)


## The hull on the bed at the ebb, heeled over on its side; afloat and nearly upright at the flood.
func _set_tide(clock: float) -> void:
	var k := smoothstep(0.0, 1.0, _tide)
	var c: Vector3i = m.centre
	var low := float(c.y - SiteMoments.BASIN_DEEP)
	var up := maxf(low, SiteMoments.surface(built, k) - 5.0)
	var afloat := smoothstep(0.3, 1.0, k)
	_hull.position = _local(Vector3(c.x + 0.5, up, c.z + 0.5)) + Vector3(0.0, sin(clock * 0.9) * 0.02 * afloat, 0.0)
	_hull.rotation = Vector3(lerpf(0.17, 0.0, afloat) + sin(clock * 0.7) * 0.012 * afloat, 0.0 if bool(m.along_x) else PI * 0.5, sin(clock * 0.5) * 0.008 * afloat)
	if _water != null:
		_water.position.y = (SiteMoments.surface(built, k) - SiteMoments.surface(built, 1.0)) * S
	var step := roundi(k * TIDE_STEPS)
	if step != _step:
		_step = step
		var wf: Variant = sd.state(slot).get("water_field", null)
		if wf is RefCounted:
			SiteMoments.set_water(built, wf as RefCounted, step / float(TIDE_STEPS))


func _tide_tick(dt: float) -> void:
	if phase == "warn" and t >= 1.2:
		_write("begun:0")
		way = 0
		m["begun"] = 0
		_go("run")
		_sound("rise", _middle())
		happened.emit("tide")
	elif phase == "run":
		var was := _tide
		_tide = minf(1.0, _tide + dt / float(row.get("rise_s", 14.0)))
		if was < 0.45 and _tide >= 0.45:
			_sound("creak", _hull.global_position)
			_shake(0.15, _hull.global_position)
		if _tide >= 1.0:
			_set_tide(Engine.get_physics_frames() / float(Engine.physics_ticks_per_second))
			_say(String(row.get("after", "")))
			_go("done")
			happened.emit("over")
	_set_tide(Engine.get_physics_frames() / float(Engine.physics_ticks_per_second))


# ------------------------------------------------------------------ what is drawn

func _mesh(vol: VoxelVolume, off: Vector3) -> MeshInstance3D:
	var sz := vol.get_size()
	var n := MeshInstance3D.new()
	n.mesh = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(sz.x, sz.z), S, off)
	ValleySiteDungeons._dress_mesh(n, sd.world.get(&"dungeon_view"))
	return n


## A puff of dust and grit at a world place; it goes by itself.
func _dust(at: Vector3, n: int, spread: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var c := Color.html(String(SiteMoments.table().get("dust", "ffffff")))
	for grit: bool in [false, true]:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.explosiveness = 0.85
		p.amount = maxi(2, n if not grit else floori(n * 0.5))
		p.lifetime = 2.6 if not grit else 1.1
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = spread
		p.direction = Vector3.UP
		p.spread = 180.0
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.5 + spread
		p.gravity = Vector3(0.0, -0.25 if not grit else -8.0, 0.0)
		p.damping_min = 0.4
		p.damping_max = 0.9
		var mat := StandardMaterial3D.new()
		mat.vertex_color_use_as_albedo = true
		mat.roughness = 1.0
		if grit:
			var bm := BoxMesh.new()
			bm.size = Vector3.ONE * S
			bm.material = mat
			p.mesh = bm
			p.color = c
		else:
			var qm := QuadMesh.new()
			qm.size = Vector2.ONE * 0.7
			mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.albedo_texture = _puff()
			qm.material = mat
			p.mesh = qm
			p.scale_amount_min = 0.5
			p.scale_amount_max = 1.4
			var g := Gradient.new()
			g.set_color(0, Color(c, 0.0))
			g.set_color(1, Color(c, 0.0))
			g.add_point(0.12, Color(c, 0.5))
			g.add_point(0.5, Color(c, 0.28))
			p.color_ramp = g
		add_child(p)
		p.global_position = at
		p.finished.connect(p.queue_free)
		p.emitting = true


static var _puff_tex: GradientTexture2D = null

static func _puff() -> GradientTexture2D:
	if _puff_tex == null:
		_puff_tex = GradientTexture2D.new()
		var g := Gradient.new()
		g.set_color(0, Color(Color.WHITE, 0.8))
		g.set_color(1, Color(Color.WHITE, 0.0))
		_puff_tex.gradient = g
		_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_puff_tex.fill_from = Vector2(0.5, 0.5)
		_puff_tex.fill_to = Vector2(0.98, 0.5)
		_puff_tex.width = 64
		_puff_tex.height = 64
	return _puff_tex
