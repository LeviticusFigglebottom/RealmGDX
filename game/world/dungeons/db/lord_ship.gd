extends LordEvent
## A king in the ship he was buried in (a hall SiteComposer laid out with one: plan's lord `ship` {bed, out, mast, way, wide}, voxels of the level).
##   he lies on his bed in her, his blade on his breast; whoever comes near enough sees him sit up out of the dead
##   he stands, and calls: those who rowed him lift their heads to the one who came, and beat the floor with their oars; so again at every phase
##   he comes down, and out through her broken bow; then he fights as he always did (his strokes and phases are his own)
##   when his dark has ended for the first time her mast breaks: it comes down over her side, where its shadow lies, on whoever stands there
##   and on the bench it meets; it lies there from then on
##   hall {needs "ship", play "ship", arrival {near, up_s, call_s, to_s, again_s}, mast {groan_s, fall_s, hero, lord, wide_m}}
## What it draws is the room's own (SiteMovers); without a picture everything goes by the clock all the same.

const BED := 9.0                           # voxels over the floor he lies (SiteHowe.BED)
const MAST_FOOT := 42.0                    # and from where the mast breaks (SiteHowe.MAST_FOOT)

var row: Dictionary = {}
var mast := "up"                         # up | groans | falls | down
var _floor := 0.0
var _bed := Vector3.ZERO
var _out := Vector3.ZERO
var _off := Vector3.ZERO
var _mast_t := 0.0
var _side := 1.0
var _shade: MeshInstance3D = null
var _crew: Node3D = null
var _drawn := false
var _from := Vector3.ZERO


## The plan of a hall with a ship has no pieces that hold a roof: `pieces` stays null here.
func lay(saved: Dictionary, drawn: bool) -> void:
	_drawn = drawn
	row = (LordBowls.of(live.plan)).get("ship", {})
	var rm: Dictionary = (live.built.rooms as Dictionary)[String(live.card.room)]
	_floor = float(int(rm.floor_y) - int((live.built.get("origin", Vector3i.ZERO) as Vector3i).y))
	_off = ValleySiteDungeons.local_off_of((live.built.volume as VoxelVolume).get_size())
	_bed = Vector3(float(row.bed[0]), _floor + BED, float(row.bed[1]))
	_out = Vector3(float(row.out[0]), _floor, float(row.out[1]))
	if saved.has("mast"):
		_side = 1.0 if String(saved.mast) == "r" else -1.0
		mast = "down"
		_lies(0.0)


func _waits(_saved: Dictionary) -> void:
	arriving = "still"
	var rec := live.boss_rec()
	rec["db_seated"] = true
	rec["lies"] = true
	rec.cell = _bed
	rec.yaw = atan2(float(row.way[0]), float(row.way[1]))


## In the middle of the fight again: he is where a fight begins, out of his ship.
func _goes_on(_saved: Dictionary) -> void:
	_stands_out(live.boss_rec())


func _stands_out(rec: Dictionary) -> void:
	rec.erase("lies")
	rec.erase("rises")
	if (rec.cell as Vector3).distance_to(_bed) < 60.0:
		rec.cell = _out


func holds(who: Dictionary) -> bool:
	if arriving != "still":
		return false
	var a := who.get("actor") as Node3D
	return a == null or a.global_position.distance_to(_world(_bed)) > float((H.get("arrival", {}) as Dictionary).get("near", 11.0))


func begin(who: Dictionary) -> void:
	if arriving != "still":
		return
	var rec := live.boss_rec()
	var A: Dictionary = H.get("arrival", {})
	arriving = "up"
	_until = live.best.sim_time + float(A.get("again_s" if seen_before else "up_s", 2.6))
	rec["db_seated"] = true
	rec.rise_anim_t = -1.0
	rec.reel_t = 0.0
	rec["rises"] = {from = live.best.sim_time, s = _until - live.best.sim_time}
	rec.erase("lies")
	if not who.is_empty():
		_look((who.actor as Node3D).global_position)
	live._cue(0, "arrival")
	_sound(&"impact_wood", _world(_bed), 0.55)
	write()


## Struck while he is still at it: he does not lie down again, he only makes haste.
func struck() -> void:
	if arriving == "still":
		begin({})
	if arriving in ["up", "call"]:
		_until = minf(_until, live.best.sim_time + 0.4)
	elif arriving != "" :
		_free()


func _free() -> void:
	super._free()
	_stands_out(live.boss_rec())


func tick(rec: Dictionary, who: Dictionary, now: float) -> void:
	_was = now
	if not who.is_empty() and arriving != "still" and not live.finished:
		_look((who.actor as Node3D).global_position)
	_mast_tick(rec, who, now)
	if live.finished or arriving == "":
		return
	var A: Dictionary = H.get("arrival", {})
	match arriving:
		"up":
			if now >= _until:
				arriving = "call"
				_until = now + (float(A.get("call_s", 2.2)) if not seen_before else 0.3)
				rec.seen_t = 0.0                    # (his body's own way of taking notice)
				if not seen_before:
					_calls(3)
		"call":
			if not who.is_empty():
				live.best._face(rec, (who.actor as Node3D).global_position)
			if now >= _until:
				arriving = "down"
				_from = rec.cell
				_until = now + 0.8
		"down":                                    # off the foot of his bed
			var k := clampf(1.0 - (_until - now) / 0.8, 0.0, 1.0)
			var foot := _bed + (_out - _bed) * Vector3(1, 0, 1) * 0.8
			rec.cell = Vector3(lerpf(_from.x, foot.x, k), lerpf(_from.y, _floor, k * k), lerpf(_from.z, foot.z, k))
			rec.yaw = atan2(float(row.way[0]), float(row.way[1]))
			if k >= 1.0:
				rec.cell = foot
				arriving = "to"
				_until = now + float(A.get("to_s", 3.0))
				_way = {way = live.best.paths.way(foot, _out, live.best._wide(rec)), i = 0} if live.best.paths != null else {}
		"to":
			if (rec.cell as Vector3).distance_to(_out) < 8.0 or now >= _until or _way.is_empty() or (_way.way as PackedVector3Array).is_empty():
				_free()
			else:
				live.best._along(rec, _way, DungeonBestiary.AI_WALK_MPS * maxf(1.0, float(rec.pace)))


# ------------------------------------------------------------------ those who rowed him

func _movers() -> Node3D:
	if _crew != null and is_instance_valid(_crew):
		return _crew
	if not _drawn or live.sd == null:
		return null
	var n: Variant = live.sd.state(live.slot).get("node", null)
	_crew = (n as Node3D).get_node_or_null(^"DungeonVisuals/SiteMovers") as Node3D if n is Node3D and is_instance_valid(n) else null
	return _crew


func _look(at: Vector3) -> void:
	if _movers() != null:
		_crew.call(&"wake", at)


## He calls and they answer him: `n` beats of every oar on the stone.
func _calls(n: int) -> void:
	if _movers() != null:
		_crew.call(&"beat", n)
	for i in n:
		_beats_at.append(live.best.sim_time + 0.8 * i + 0.75)
	_say_hall("calls")


var _beats_at: Array = []


func _sound(what: StringName, at: Vector3, pitch: float, far := 40.0) -> void:
	var v: Variant = live.sd.get(&"host") if live.sd != null else null
	var bank: Variant = (v as Object).get(&"sound_bank") if v is Object and is_instance_valid(v) else null
	if bank is SoundBank and is_instance_valid(bank):
		(bank as SoundBank).play_3d(what, at, SoundBank.BUS_SFX, 11, live.slot, pitch, 4.0, far, "")


# ------------------------------------------------------------------ her mast

func phase_began(rec: Dictionary) -> void:
	if arriving != "":
		_free()
	rec["db_seated"] = false
	_calls(2)
	write()


func _mast_tick(_rec: Dictionary, who: Dictionary, now: float) -> void:
	while not _beats_at.is_empty() and now >= float(_beats_at[0]):
		_beats_at.pop_front()
		_sound(&"impact_wood", _world(_out), 0.6)
	var M: Dictionary = H.get("mast", {})
	match mast:
		"up":
			if not live.finished and live.fight != null and live.fight.phase >= int(M.get("phase", 2)) and live.bowls != null and live.bowls.until < 0.0 and not live.fight.dark:
				mast = "groans"
				_mast_t = now + float(M.get("groan_s", 1.7))
				if not who.is_empty():                      # to the side where he stands who came
					var way := Vector3(float(row.way[0]), 0.0, float(row.way[1]))
					var to := live.best.world_to_cell((who.actor as Node3D).global_position) - _out
					_side = 1.0 if to.dot(way.cross(Vector3.UP)) < 0.0 else -1.0
				_shadow()
				_say_hall("groans")
				live._cue(live.fight.phase, "mast_groans")
				_sound(&"impact_wood", _world(_bed) + Vector3.UP * 3.0, 0.4)
				if _movers() != null:
					_crew.call(&"fall", _mast_id(), _lying(), float(M.get("groan_s", 1.7)))
		"groans":
			if now >= _mast_t:
				mast = "down"
				_strikes(M)
				_lies(0.35)
				live._cue(live.fight.phase if live.fight != null else 2, "mast_down")
				_sound(&"impact_stone", _world(_tip()), 0.5, 60.0)
				write()


## Out over her side: from her rail to the floor before the benches.
func _frame(u: float, y: float, v: float) -> Vector3:
	var way := Vector3(float(row.way[0]), 0.0, float(row.way[1]))
	var right := Vector3(way.z, 0.0, -way.x)                  # (SiteShapes.Hand's u)
	return Vector3(float(row.mast[0]), _floor + y, float(row.mast[1])) + right * u * _side + way * v


func _butt() -> Vector3:
	return _frame(46.0, 81.0, 34.0)


func _tip() -> Vector3:
	return _frame(94.0, 3.0, 66.0)


func _lying() -> Transform3D:
	var y := (_tip() - _butt()).normalized()
	var x := y.cross(Vector3.UP).normalized()                  # its yard lies across it, level
	return Transform3D(Basis(x, y, x.cross(y).normalized()), (_butt() + _off) * S)


func _mast_id() -> String:
	if _movers() != null:
		for id: String in (_crew.get("parts") as Dictionary):
			if id.ends_with("_mast"):
				return id
	return ""


## The part of the floor that is taken where it comes down: [lo, hi] columns.
func _patch() -> Array:
	var a := _butt().lerp(_tip(), 0.55)
	var c := _tip()
	return [Vector2i(roundi(minf(a.x, c.x)) - 4, roundi(minf(a.z, c.z)) - 4), Vector2i(roundi(maxf(a.x, c.x)) + 4, roundi(maxf(a.z, c.z)) + 4)]


func _strikes(M: Dictionary) -> void:
	_unshade()
	var wide := float(M.get("wide_m", 1.3))
	var a := Vector2(_butt().x, _butt().z)
	var c := Vector2(_tip().x, _tip().z)
	for q: Dictionary in live.best._rows:
		var h := q.get("actor") as RigActor
		if h == null or not is_instance_valid(h) or bool(q.get("untouchable", false)):
			continue
		var at := live.best.world_to_cell(h.global_position)
		if at.y < _floor + 40.0 and Vector2(at.x, at.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), a, c)) * S < wide:
			live._hurt(h, float(M.get("hero", 22.0)), "room/collapse")
	for o: Dictionary in live.best.occupants:
		var oc := Vector2((o.cell as Vector3).x, (o.cell as Vector3).z)
		if not bool(o.alive) or oc.distance_to(Geometry2D.get_closest_point_to_segment(oc, a, c)) * S >= wide:
			continue
		var ai: MonsterAI = o.ai
		live.best._damage_occupant(o, ai.max_hp * float(M.get("lord" if String(o.id) == live.boss_id else "others", 0.08)), "crush", 0, Vector3.DOWN, 120, "room")


## It lies there: nobody walks through it, and nobody is left standing in it.
func _lies(s: float) -> void:
	var p := _patch()
	var high := 30
	if _movers() != null and s <= 0.0:
		_crew.call(&"fall", _mast_id(), _lying(), 0.0)
	if _movers() != null:
		_crew.call(&"scatter", (_tip() + _off) * S, 2.2, _floor * S, s)
	if live.best != null and live.best.paths != null:
		live.best.paths.shut_door("lord:mast", Vector3i(p[0].x, int(_floor), p[0].y), Vector3i(p[1].x, int(_floor) + high, p[1].y))
	if live.best != null and live.best._walls != null:
		var pal := live.built.pal as VoxelPalette
		(live.best._walls as VoxelVolume).fill_box(Vector3i(p[0].x, int(_floor), p[0].y), Vector3i(p[1].x - 1, int(_floor) + high - 1, p[1].y - 1), int((pal.groups[&"dtimber"] as Array)[0]))
	var body := StaticBody3D.new()
	body.name = "Mast"
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(p[1].x - p[0].x, high, p[1].y - p[0].y) * S
	cs.shape = bx
	body.add_child(cs)
	body.top_level = true
	live.add_child(body)
	body.position = _world(Vector3((p[0].x + p[1].x) * 0.5, _floor + high * 0.5, (p[0].y + p[1].y) * 0.5))
	if live.best == null or live.best.paths == null:
		return
	for q: Dictionary in live.best._rows:
		var h := q.get("actor") as RigActor
		if h != null and is_instance_valid(h):
			var c := live.best.world_to_cell(h.global_position)
			if _in_patch(p, c, 6.0):
				h.global_position = _world(_aside(c, p))
	for o: Dictionary in live.best.occupants:
		if _in_patch(p, o.cell as Vector3, 6.0):
			o.cell = _aside(o.cell as Vector3, p)


func _in_patch(p: Array, c: Vector3, more: float) -> bool:
	return absf(c.y - _floor) < 30.0 and c.x > p[0].x - more and c.x < p[1].x + more and c.z > p[0].y - more and c.z < p[1].y + more


## The nearest stand with room beside the patch `p` for whoever is in it at `c`.
func _aside(c: Vector3, p: Array) -> Vector3:
	var got := c
	var least := INF
	for r in range(4, 72, 4):
		for k in 24:
			var at := c + Vector3(sin(TAU * k / 24.0), 0.0, cos(TAU * k / 24.0)) * r
			if not _in_patch(p, at, 6.0) and live.best.paths.room_at(at) and r < least:
				least = r
				got = Vector3(at.x, live.best.paths.stand(at), at.z)
	return got


func _shadow() -> void:
	if not _drawn:
		return
	_shade = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	var a := _butt() * Vector3(1, 0, 1)
	var c := _tip() * Vector3(1, 0, 1)
	pm.size = Vector2(2.0 * float((H.get("mast", {}) as Dictionary).get("wide_m", 1.3)), a.distance_to(c) * S + 1.2)
	_shade.mesh = pm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.02, 0.02, 0.03, 0.0)          # theme-lint: ok (a shadow)
	_shade.material_override = m
	_shade.top_level = true
	live.add_child(_shade)
	var mid := (a + c) * 0.5 + Vector3(0.0, _floor + 0.8, 0.0)
	_shade.global_transform = Transform3D(Basis(Vector3.UP, atan2(c.x - a.x, c.z - a.z)), _world(mid))
	_shade.create_tween().tween_property(m, ^"albedo_color:a", 0.62, 0.8)


func _unshade() -> void:
	if _shade != null and is_instance_valid(_shade):
		_shade.queue_free()
	_shade = null


func _world(cell: Vector3) -> Vector3:
	return ValleyWorld.dungeon_origin(live.slot) + (cell + _off) * S


func _own_tags() -> Array:
	return ["mast=" + ("r" if _side > 0.0 else "l")] if mast == "down" else []


func ended(rec: Dictionary) -> void:
	_unshade()
	rec["db_seated"] = false
	_stands_out(rec)
	arriving = ""
	if mast == "groans":                     # it comes down on nobody any more
		mast = "down"
		_lies(0.3)
	if _movers() != null:
		_crew.call(&"rest")                    # their chins sink: his word was all that held them up
	write()
