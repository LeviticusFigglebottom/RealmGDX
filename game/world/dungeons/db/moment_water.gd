extends "res://world/dungeons/db/site_moments_live.gd"
## Water rises in one room of the level and carries him up (SiteMoments, WATER; the water itself is LordTide, which stands before the level's
## own). What the wheel does is kept: the room stands as he left it. What the plate does runs out again by itself. Every door of the room stays
## open, and is no more than the water's depth under it: he swims out as he came.
## sounded: wheel (by hand) | pours (it rises) | drains (it falls) | rattle (bones gather)

var tide: LordTide = null
var ebbs_at := -1.0                      # the sim time the plate's water begins to run out
var _full := false                       # where it is going: up, or down
var _risen := false                      # the bones of `low` have been called


func _man() -> void:
	for id: String in laid.heaps:
		var rec := _rec(id)
		if not rec.is_empty() and bool(rec.alive):
			if not _dry_now():
				_heap(rec)
			else:
				_risen = true
	if laid.has("ledge"):
		_stone()
	_full = not _dry_now()
	_lay()
	tide.y = _high() if _full else 0.0
	tide.to = tide.y


## Does the room stand dry, as the save has it?
func _dry_now() -> bool:
	return stands("turned") == (String(m.play) == "low")


func _high() -> float:
	return float(Moments.rules("water").get("high_m", 2.0))


func _lay() -> void:
	var st: Dictionary = sd.state(slot)
	tide = LordTide.make(st.get("water_field"), laid.pool[0], laid.pool[1], st.local_off)
	st["water_field"] = tide


func _ready() -> void:
	if best != null and best.visuals_built:
		var holds := Node3D.new()
		holds.position = ValleyWorld.dungeon_origin(slot)
		add_child(holds)
		tide.draw(holds, sd.world.get(&"_dungeon_water_mat"))
		tide.tick(0.0)
		_draw()


func _physics_process(dt: float) -> void:
	step()
	if tide.tick(dt) and tide.y == tide.to and not _full and String(m.play) == "low" and not _risen:
		_risen = true
		if left() > 0:
			_tell(Moments.words("water/low/up"))
			for id: String in laid.heaps:
				_stir(_rec(id))


func _tell(t: String) -> void:
	if t != "":
		lines.append(t)
		best.notice.emit(t)


func step() -> void:
	super.step()
	if best != null and ebbs_at >= 0.0 and best.sim_time >= ebbs_at:
		ebbs_at = -1.0
		_go(false)


func _go(up: bool) -> void:
	_full = up
	tide.mps = float(Moments.rules("water").get("rise_mps" if up else "falls_mps", 0.16))
	tide.to = _high() if up else 0.0
	sounded.emit("pours" if up else "drains", at("works"))
	_tell(Moments.words("water/rises" if up else "water/falls"))


## The ledge is stone to everybody.
func _stone() -> void:
	var lo: Vector3i = laid.ledge[0]
	var hi: Vector3i = laid.ledge[1]
	if best._walls != null:
		best._walls.fill_box(lo, hi - Vector3i.ONE, int((((sd.state(slot).built as Dictionary).pal as VoxelPalette).groups[&"drock"] as Array)[0]))
	if best.paths != null:
		best.paths.shut_door("moment:ledge", lo, hi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(hi - lo) * S
	cs.shape = bx
	body.add_child(cs)
	add_child(body)
	body.position = ValleyWorld.dungeon_origin(slot) + ((Vector3(lo) + Vector3(hi)) * 0.5 + (sd.state(slot).local_off as Vector3)) * S


# ------------------------------------------------------------------ the points

func use_points() -> Dictionary:
	var out := points.duplicate()
	if stands("taken"):
		out.erase("gift")
	return out


func prompt(id: String) -> String:
	var way := String(m.play)
	match id:
		"gift":
			return Moments.words("water/take", _gift())
		"works":
			var at_home := _full == (way == "low") and ebbs_at < 0.0
			return Moments.words("water/%s/%s" % [way, "works" if at_home else "works_back"])
	return Moments.words("water/%s/look" % way)


func use(id: String, player_slot: int) -> Dictionary:
	var out := {ok = true, why = "", text = "", opened = [], events = [], results = []}
	var way := String(m.play)
	match id:
		"gift":
			var r := _send("post", Moments.tag("water", "taken"), player_slot)
			out.ok = bool(r.get("ok", false))
			out.why = String(r.get("why", ""))
			if out.ok:
				out.text = Moments.words("water/took", _gift())
				_show_gift()
		"works":
			_taker = player_slot
			sounded.emit("wheel", at("works"))
			if way == "plate":
				if ebbs_at >= 0.0 or _full or tide.y > 0.01:
					out.text = prompt(id)
				else:
					_go(true)
					ebbs_at = best.sim_time + _high() / tide.mps + float(Moments.rules("water").get("stands_s", 25.0))
					out.text = lines[-1]
			else:
				var r2 := _send("post", Moments.tag("water", "back" if stands("turned") else "turned"), player_slot)
				out.ok = bool(r2.get("ok", false))
				if out.ok:
					_go(not _full)
					out.text = lines[-1]
		_:
			out.text = Moments.words("water/%s/sign" % way)
			lines.append(String(out.text))
	return out


# ------------------------------------------------------------------ to be seen

func _rim() -> float:
	return 0.02


func _draw() -> void:
	var pal := (sd.state(slot).get("built", {}) as Dictionary).get("pal") as VoxelPalette
	if pal == null:
		return
	var view: Variant = sd.world.get(&"dungeon_view")
	if laid.has("ledge"):
		var lo: Vector3i = laid.ledge[0]
		var size: Vector3i = (laid.ledge[1] as Vector3i) - lo
		var vol := VoxelVolume.new()
		vol.create(size + Vector3i(4, 0, 4))
		pal.apply_to(vol)
		var flag: Array = pal.groups[&"dflag"]
		var rock: Array = pal.groups[&"drock"]
		var moss: Array = pal.groups.get(&"dmoss", rock)
		var row := 0
		for y in range(0, size.y, 7):                 # courses of great blocks, smooth with water up to the line, and no hold on them
			for x in range(0, size.x, 14):
				for z in range(0, size.z, 11):
					var id := int(rock[int(VoxelVolume.hash3(x + row * 5, y, z) * 0.999 * rock.size())])
					vol.fill_box(Vector3i(2 + x, y, 2 + z), Vector3i(mini(2 + x + 13, size.x + 1), mini(y + 6, size.y - 4), mini(2 + z + 10, size.z + 1)), id)
			row += 1
		vol.fill_box(Vector3i(0, size.y - 4, 0), size + Vector3i(3, -1, 3), int(flag[0]))      # its lip
		for i in 40:
			var mx := int(VoxelVolume.hash3(i, 1, 4) * 0.999 * size.x)
			var mz := int(VoxelVolume.hash3(i, 9, 4) * 0.999 * size.z)
			var my := int(VoxelVolume.hash3(i, 5, 4) * 0.8 * _high() / S)
			vol.fill_box(Vector3i(2 + mx, my, 2 + mz), Vector3i(mini(2 + mx + 3, size.x + 1), my + 1, mini(2 + mz + 3, size.z + 1)), int(moss[i % moss.size()]))
		var mi := MeshInstance3D.new()
		mi.mesh = vol.build_mesh_merged(Vector2i.ZERO, Vector2i(size.x + 4, size.z + 4), S, Vector3.ZERO)
		ValleySiteDungeons._dress_mesh(mi, view)
		add_child(mi)
		mi.position = ValleyWorld.dungeon_origin(slot) + (Vector3(lo) - Vector3(2, 0, 2) + (sd.state(slot).local_off as Vector3)) * S
	for id: String in points:
		var n := Node3D.new()
		n.name = id
		add_child(n)
		n.global_position = at(id)
		_things[id] = n
		var part := "turnwheel" if id == "works" and String(m.play) != "plate" else ("plate:12:0" if id == "works" else ("bones:1" if id == "sign" and String(m.play) == "plate" else ""))
		if part == "":
			continue
		var mw := MeshInstance3D.new()
		mw.mesh = SitePuzzleShapes._cut(part, pal) as ArrayMesh
		ValleySiteDungeons._dress_mesh(mw, view)
		n.add_child(mw)
	_show_gift()
