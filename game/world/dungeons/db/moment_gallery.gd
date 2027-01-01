extends "res://world/dungeons/db/site_moments_live.gd"
## The roof of a passage comes down and stays down (SiteMoments, GALLERY). Three breaths from the groan to the fall: the grit and the
## shades on the floor say where. Who stands under it then is hurt, he never to death, and is set beside the rubble on the side nearest to
## him. Rubble is stone to everybody: bodies, blows, looks and ways (DungeonBestiary._walls, DungeonPaths.shut_door); the way round is open.
## sounded: groan (the props) | grit (while it holds yet) | fall | wedge (the blow on it)

const DOOR := "moment:gallery"
const STONES := 3

var box: Dictionary = {}
var due := -1.0                          # the sim time it comes down; -1: it holds
var down := false
var _was: Dictionary = {}                # player slot -> how far along the passage he was


func _man() -> void:
	box = laid.box
	if stands("down"):
		down = true
		_shut()


func _ready() -> void:
	if best != null and best.visuals_built:
		_draw()


## How far `w` is along the passage from its middle, toward its far end (cells); INF beside it.
func along(w: Vector3) -> float:
	var c := best.world_to_cell(w) - Vector3(box.mid as Vector3i)
	var side := Vector3((box.along as Vector3).z, 0.0, (box.along as Vector3).x)
	if absf(c.y) > 30.0 or absf(c.dot(side)) > int(box.w) * 0.5 + 6.0:
		return INF
	return c.dot(box.along as Vector3)


func step() -> void:
	if best == null or not is_instance_valid(best) or down:
		return
	if due >= 0.0:
		if best.sim_time >= due:
			_fall()
		return
	match String(m.play):
		"behind":
			for row: Dictionary in best._rows:
				var a := row.get("actor") as RigActor
				if a == null or not is_instance_valid(a) or a.is_down():
					continue
				var now := along(a.global_position)
				var was := float(_was.get(int(row.get("slot", 0)), INF))
				if now != INF and was != INF and was < 0.0 and now >= 0.0 and now < Moments.RUN * 0.5:
					_groan(int(row.get("slot", 0)))
				_was[int(row.get("slot", 0))] = now
		"walk":
			for row: Dictionary in best._rows:
				var a := row.get("actor") as RigActor
				if a != null and is_instance_valid(a) and not a.is_down() and absf(along(a.global_position)) < Moments.RUN * 0.5 and (P.gaits as Array).has(PostHold.gait(row)):
					_groan(int(row.get("slot", 0)))
			for rec: Dictionary in best.occupants:
				if due < 0.0 and bool(rec.alive) and float(rec.get("gait_mps", 0.0)) > float(P.foe_mps) and absf(along(best.cell_to_world(rec.cell as Vector3))) < Moments.RUN * 0.5:
					_groan(0)


func _groan(player_slot: int) -> void:
	if due >= 0.0 or down:
		return
	_taker = player_slot
	var secs := float(Moments.rules("gallery").get("warn_s", 3.0))
	due = best.sim_time + secs
	_tell(Moments.words("gallery/groan"))
	sounded.emit("groan", _mid_w())
	sounded.emit("grit", _mid_w())
	if is_inside_tree() and best.visuals_built:
		var pal := (sd.state(slot).built as Dictionary).pal as VoxelPalette
		var rock := pal.color_of(int((pal.groups[&"drock"] as Array)[0]))
		var step_m := Moments.RUN * S / STONES
		for i: int in STONES:
			var at_w := _mid_w() + (box.along as Vector3) * step_m * (i - (STONES - 1) * 0.5)
			var wide := Vector2(int(box.w) * S, step_m) if absf((box.along as Vector3).z) > 0.5 else Vector2(step_m, int(box.w) * S)
			_things["stone%d" % i] = BossSigns.stone(self, at_w, wide, (int(box.h) - 4) * S, secs, rock, hash(site_id) + i)


func _mid_w() -> Vector3:
	return best.cell_to_world(Vector3(box.mid as Vector3i))


func _tell(t: String) -> void:
	if t != "":
		lines.append(t)
		best.notice.emit(t)


func _under(c: Vector3) -> bool:
	return c.x >= box.lo.x - 5 and c.x < box.hi.x + 5 and c.z >= box.lo.z - 5 and c.z < box.hi.z + 5 and c.y > box.lo.y - 12 and c.y < box.hi.y


func _fall() -> void:
	due = -1.0
	down = true
	var R := Moments.rules("gallery")
	var on_him := false
	for row: Dictionary in best._rows:
		var a := row.get("actor") as RigActor
		if a != null and is_instance_valid(a) and _under(best.world_to_cell(a.global_position)):
			if a.vitals != null and not a.is_down() and not bool(row.get("untouchable", false)):
				a.vitals.hp = maxf(1.0, a.vitals.hp - float(R.hero) * SiteLoot.spare_k(sd.world.get(&"session"), int(row.get("slot", 0)), "stones"))
				on_him = true
			a.global_position = best.cell_to_world(_beside(best.world_to_cell(a.global_position)))
	for rec: Dictionary in best.occupants:
		if _under(rec.cell as Vector3) and not rec.has("lies"):
			rec.cell = _beside(rec.cell as Vector3)
			if bool(rec.alive):
				best._damage_occupant(rec, (rec.ai as MonsterAI).max_hp * float(R.others), "crush", _taker, Vector3.DOWN, 160, "room")
	_shut()
	for k: String in _things.keys():
		if k.begins_with("stone") and is_instance_valid(_things[k]):
			(_things[k] as BossSigns).lies()
			_things.erase(k)
	sounded.emit("fall", _mid_w())
	_send("post", Moments.tag("gallery", "down"), _taker)
	_tell(Moments.words("gallery/fell_on" if on_him else "gallery/fell"))
	if best.visuals_built:
		_draw()


## Floor with room beside the rubble, on the side `c` is nearest to.
func _beside(c: Vector3) -> Vector3:
	var d := (c - Vector3(box.mid as Vector3i)).dot(box.along as Vector3)
	var on := (box.along as Vector3) * (1.0 if d >= 0.0 else -1.0)
	for far: int in range(9, 40, 3):
		var line := Vector3(box.mid as Vector3i) + on * (Moments.RUN * 0.5 + far)
		var side := Vector3(on.z, 0.0, on.x)
		for off: float in [clampf((c - line).dot(side), -int(box.w) * 0.5 + 8.0, int(box.w) * 0.5 - 8.0), 0.0]:
			var p := line + side * off
			if best.paths == null or best.paths.room_at(p):
				return Vector3(p.x, best.paths.stand(p) if best.paths != null else p.y, p.z)
	return Vector3(box.mid as Vector3i) + on * (Moments.RUN * 0.5 + 9.0)


## The rubble is stone to everybody.
func _shut() -> void:
	if best._walls != null:
		best._walls.fill_box(box.lo as Vector3i, (box.hi as Vector3i) - Vector3i.ONE, int((((sd.state(slot).built as Dictionary).pal as VoxelPalette).groups[&"drock"] as Array)[0]))
	if best.paths != null:
		best.paths.shut_door(DOOR, box.lo, box.hi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3((box.hi as Vector3i) - (box.lo as Vector3i)) * S
	cs.shape = bx
	body.add_child(cs)
	add_child(body)
	_at_cell(body, (Vector3(box.lo as Vector3i) + Vector3(box.hi as Vector3i)) * 0.5)
	_things["body"] = body


## Puts `n` at a cell of the level (this node may not be in the tree yet).
func _at_cell(n: Node3D, c: Vector3) -> void:
	n.position = ValleyWorld.dungeon_origin(slot) + (c + (sd.state(slot).local_off as Vector3)) * S


# ------------------------------------------------------------------ the points

func use_points() -> Dictionary:
	if down or due >= 0.0:
		return {}
	return points


func prompt(id: String) -> String:
	return Moments.words("gallery/wedge") if id == "wedge" else Moments.words("gallery/%s/look" % m.play)


func use(id: String, player_slot: int) -> Dictionary:
	var out := {ok = true, why = "", text = "", opened = [], events = [], results = []}
	if id == "wedge":
		sounded.emit("wedge", at("wedge"))
		_groan(player_slot)
		out.text = lines[-1]
	else:
		out.text = Moments.words("gallery/%s/sign" % m.play)
		lines.append(String(out.text))
	return out


# ------------------------------------------------------------------ to be seen

func _draw() -> void:
	for k: String in ["props", "rubble"]:
		if _things.has(k):
			(_things[k] as Node).queue_free()
			_things.erase(k)
	var pal := (sd.state(slot).get("built", {}) as Dictionary).get("pal") as VoxelPalette
	if pal == null:
		return
	_things["rubble" if down else "props"] = _rubble(pal) if down else _props(pal)


## Three frames of split timber over the passage.
func _props(pal: VoxelPalette) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var mesh := SitePuzzleShapes._cut("prop:%d:%d" % [int(box.w), int(box.h)], pal) as ArrayMesh
	for i: int in 3:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		ValleySiteDungeons._dress_mesh(mi, sd.world.get(&"dungeon_view"))
		n.add_child(mi)
		_at_cell(mi, Vector3(box.mid as Vector3i) + (box.along as Vector3) * (Moments.RUN * 0.5 + 4.0) * (i - 1) + Vector3(0.5, 0.0, 0.5))
		mi.rotation = Vector3((0.02 if i == 1 else -0.015), atan2((box.along as Vector3).x, (box.along as Vector3).z), (i - 1) * 0.025)
	return n


## What lies there now, from wall to wall and up to the roof, with the broken ends of the props in it.
func _rubble(pal: VoxelPalette) -> Node3D:
	var size: Vector3i = (box.hi as Vector3i) - (box.lo as Vector3i)
	var vol := VoxelVolume.new()
	vol.create(size)
	pal.apply_to(vol)
	var rock: Array = pal.groups[&"drock"]
	var wood: Array = pal.groups.get(&"dtimber", rock)
	var lengthways := absf((box.along as Vector3).x) > 0.5
	for x in range(0, size.x, 2):
		for z in range(0, size.z, 2):
			var t := absf(((x if lengthways else z) + 1.0) / float(size.x if lengthways else size.z) * 2.0 - 1.0)      # 0 in the middle, 1 at its two feet
			var lump := VoxelVolume.hash3(x / 8, 5, z / 8) * 0.6 + VoxelVolume.hash3(x / 4, 7, z / 4) * 0.4
			var h := int(size.y * clampf(1.5 - t * 1.35 + (lump - 0.5) * 0.5, 0.05, 1.0))
			vol.fill_box(Vector3i(x, 0, z), Vector3i(mini(x + 1, size.x - 1), h - 1, mini(z + 1, size.z - 1)), int(rock[int(VoxelVolume.hash3(x / 6, h / 5, z / 6) * 0.999 * rock.size())]))
	for i in 9:                                # what came down in one piece
		var k := Vector3(VoxelVolume.hash3(i, 3, 7), VoxelVolume.hash3(i, 11, 5), VoxelVolume.hash3(i, 17, 2)) * 0.999
		var sz := Vector3i(7 + int(k.x * 9.0), 6 + int(k.y * 7.0), 7 + int(k.z * 9.0))
		var lo := Vector3i(int(k.y * (size.x - sz.x)), 0, int(k.x * (size.z - sz.z)))
		vol.fill_box(lo, (lo + sz - Vector3i.ONE).min(size - Vector3i.ONE), int(rock[i % rock.size()]))
	for i in 4:                                # the props, snapped
		var k := VoxelVolume.hash3(i, 23, 9) * 0.999
		for s in 26:
			var on := float(s) / 25.0
			var l := 3.0 + on * 18.0 if i % 2 == 0 else (size.x if lengthways else size.z) - 4.0 - on * 18.0
			var w := 8.0 + k * ((size.z if lengthways else size.x) - 16.0) + on * 7.0
			var c := Vector3i(int(l) if lengthways else int(w), int(3.0 + on * 20.0), int(w) if lengthways else int(l))
			vol.fill_box(c.clamp(Vector3i.ZERO, size - Vector3i.ONE), (c + Vector3i(2, 2, 2)).clamp(Vector3i.ZERO, size - Vector3i.ONE), int(wood[i % wood.size()]))
	var mi := MeshInstance3D.new()
	mi.mesh = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(size.x, size.z), S, Vector3.ZERO)
	ValleySiteDungeons._dress_mesh(mi, sd.world.get(&"dungeon_view"))
	add_child(mi)
	_at_cell(mi, Vector3(box.lo as Vector3i))
	return mi
