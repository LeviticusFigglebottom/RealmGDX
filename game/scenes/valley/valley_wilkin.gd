class_name ValleyWilkin
extends RefCounted
## Wilkin, Marta's nephew, under Hollowbone (the first line, WilkinLine): where he stands, how he is spoken with, and how he runs home. A
## ValleyLife provider. In a journey whose barrow has the small chamber with a door (`barrow.refuge`) he has shut himself in there and is
## heard through it; in one from before that chamber he stands in the open a few steps in from the way down, and says the same. What he
## says is data (data/quests/talks/wilkin_shut_in.json). Nothing here is saved: he is there as long as the line has not sent him home.

const KEY := "wilkin"
const SCENE := "wilkin_shut_in"
const EVERY_S := 0.25
const OPEN_FAR_M := [7.0, 5.0, 9.0, 3.5]       # with no chamber: so far along the way in from the entrance
const ASIDE_M := [1.3, -1.3, 0.9, -0.9]        # ... and so far beside it, out of the way of who comes down
const NEAR_FOE_M := 12.0
const RUN_MPS := 3.8
const PERSON := {person_seed = 71923, lineage_seed = 4410, culture = &"hearthfolk", role = &"commoner", wealth = &"common", sex = &"m", age_band = &"youth"}

var root: StoryFigure = null            # where he stands
var ear: Node3D = null             # where he is spoken to: himself, or this side of the door
var _acc := 0.0
var _way := PackedVector3Array()   # his way home, once he runs
var _leg := 0


static func of(lv: Node) -> ValleyWilkin:
	return ValleyLife.of(lv).provider("wilkin") as ValleyWilkin


## The chamber he has shut himself in; null in a barrow that has none.
static func refuge(lv: Node) -> Node3D:
	var w := lv.get(&"world") as Object
	var b: Variant = w.get(&"barrow") if w != null else null
	var r: Variant = (b as Object).get(&"refuge") if b is Object and is_instance_valid(b) else null
	return r as Node3D if r is Node3D and is_instance_valid(r) else null


static func _bestiary(lv: Node) -> DungeonBestiary:
	var w := lv.get(&"world") as ValleyWorld
	return w.dungeon_bestiary if w != null and is_instance_valid(w.dungeon_bestiary) else null


## Is he down there: not sent home, not fetched, and the barrow stands?
static func waits(lv: Node) -> bool:
	var l := ValleyWagon._line(lv)
	var s := ValleyWagon._slot(lv)
	return l != null and l.has_slot(s) and l.is_open(s) and l.fact(s, "sent") <= 0 and _bestiary(lv) != null


## Where the boy is heard, for whoever stands in the same halls: at his door, or himself. INF for everybody above ground.
static func heard_at(lv: Node) -> Vector3:
	var boy := of(lv)
	var hero: Variant = lv.get(&"player_actor")
	if boy == null or not waits(lv) or not is_instance_valid(boy.ear) or not is_instance_valid(hero):
		return Vector3.INF
	var at: Vector3 = boy.ear.global_position
	var level := ValleyWorld.dungeon_slot_at((hero as Node3D).global_position)
	return at if level >= 0 and ValleyWorld.dungeon_slot_at(at) == level else Vector3.INF


static func behind_door(lv: Node) -> bool:
	var r := refuge(lv)
	return r != null and not bool(r.call(&"is_open"))


## May he run: nobody who would fight him is between him and the way out?
func way_clear(lv: Node) -> bool:
	var r := refuge(lv)
	if r != null:
		return bool(r.call(&"way_back_clear"))
	var b := _bestiary(lv)
	if b == null:
		return true
	var out := (lv.get(&"world") as ValleyWorld).dungeon_entrance_world()
	# from where he stands: spot() would look for another place, away from the very man who bars the way
	var at := root.global_position if root != null and is_instance_valid(root) else spot(lv)
	for rec: Dictionary in b.occupants:
		if not bool(rec.alive) or bool(rec.get("db_seated", false)):
			continue
		var p := b.cell_to_world(rec.cell)
		if p.distance_to(at) < NEAR_FOE_M and bool(rec.awake) or p.distance_to(Geometry3D.get_closest_point_to_segment(p, at, out)) < 3.0:
			return false
	return true


## Somebody of the place who stood in the rooms between his door and the way out is dead: the one he heard before it.
func guard_dead(lv: Node) -> bool:
	var r := refuge(lv)
	var b := _bestiary(lv)
	if r == null or b == null:
		return false
	var back: Array = (r.get(&"at") as Dictionary).get("back", [])
	return b.occupants.any(func(rec: Dictionary) -> bool: return not bool(rec.alive) and back.has(String(rec.room_id)))


## Where he stands: in his chamber, or beside the way in with room for a body and nobody of the place about him.
func spot(lv: Node) -> Vector3:
	var r := refuge(lv)
	if r != null:
		return r.call(&"inside")
	var w := lv.get(&"world") as ValleyWorld
	var b := _bestiary(lv)
	var from := w.dungeon_entrance_world()
	if b == null or b.paths == null:
		return from
	var way := b.paths.way(b.world_to_cell(from), b.world_to_cell(w.dungeon_hero_world()))
	for far: float in OPEN_FAR_M:
		var gone := 0.0
		for i in range(1, way.size()):
			var a := b.cell_to_world(way[i - 1])
			var c := b.cell_to_world(way[i])
			gone += a.distance_to(c)
			if gone < far:
				continue
			var ahead := Vector3(c.x - a.x, 0.0, c.z - a.z).normalized()
			for side: float in ASIDE_M:
				var p := c + Vector3(-ahead.z, 0.0, ahead.x) * side
				if w.dungeon_stand_ok(p) and b.paths.walk_clear(b.world_to_cell(c), b.world_to_cell(p)) and not _foe_near(b, p):
					return p
			break
	return from


static func _foe_near(b: DungeonBestiary, p: Vector3) -> bool:
	for rec: Dictionary in b.occupants:
		if bool(rec.alive) and b.cell_to_world(rec.cell).distance_to(p) < 6.0:
			return true
	return false


# ------------------------------------------------------------------ each tick

func on_valley_tick(lv: Node, dt: float) -> void:
	if not _way.is_empty():
		_run(lv, dt)
		return
	_acc += dt
	if _acc >= EVERY_S:
		_acc = 0.0
		var on := waits(lv)
		if on and (root == null or not is_instance_valid(root)):
			_put(lv)
		elif not on and root != null:
			_leave(lv)
	_live(lv, dt)


func _put(lv: Node) -> void:
	var w := lv.get(&"world") as ValleyWorld
	root = StoryFigure.make("Wilkin", PERSON)  # l10n: ok (a node's name)
	w.add_child(root)
	root.global_position = spot(lv)
	var r := refuge(lv)
	ear = root
	var looks_at := w.dungeon_entrance_world()
	if r != null:
		ear = Node3D.new()
		ear.name = "WilkinHeard"
		w.add_child(ear)
		ear.global_position = r.call(&"outside")
		looks_at = ear.global_position
		r.set(&"voice", func(_asked: StringName, _s: int) -> String: return "")      # the key at the door is for him within, not for the latch
	root.rotation.y = atan2(looks_at.x - root.global_position.x, looks_at.z - root.global_position.z)
	_place(lv)


## The talks may stand up after he does: told again until they know him.
func _place(lv: Node) -> void:
	var o := ValleyOrientation.of(lv)
	var ts := o.scenes() as TalkScenes if o != null else null
	if ts != null and (ts.placed(ValleyWagon._slot(lv), KEY).is_empty() or ts.placed(ValleyWagon._slot(lv), KEY)["rig"] != root.rig):
		var r := refuge(lv)
		ts.call(&"place_person", ValleyWagon._slot(lv), KEY, WilkinLine.words("name"), ear, {"reach_m": 2.5, "through_door": r != null and behind_door(lv), "rig": root.rig})


func _live(lv: Node, dt: float) -> void:
	if root == null or not is_instance_valid(root):
		return
	if _acc == 0.0:
		_place(lv)
	var pa := lv.get(&"player_actor") as Node3D
	if pa != null:
		root.fear = &"startled" if not behind_door(lv) and pa.global_position.distance_to(root.global_position) > 3.0 else &""      # till he sees that it is a friend
		root.tick(dt, pa.global_position)


# ------------------------------------------------------------------ home

## "Then I'm running." He opens his door himself and goes the way out on his own feet; nobody has to lead him.
func send(lv: Node) -> void:
	if root == null or not is_instance_valid(root):
		return
	var r := refuge(lv)
	if r != null:
		r.set(&"voice", Callable())
		r.call(&"open", ValleyWagon._slot(lv))
	var b := _bestiary(lv)
	if b != null and b.paths != null:
		for c: Vector3 in b.paths.way(b.world_to_cell(root.global_position), b.world_to_cell((lv.get(&"world") as ValleyWorld).dungeon_entrance_world())):
			_way.append(b.cell_to_world(c))
	_leg = 0
	_forget(lv)
	if _way.is_empty():
		_leave(lv)


func _run(lv: Node, dt: float) -> void:
	if root == null or not is_instance_valid(root):
		_way.clear()
		return
	var left := RUN_MPS * dt
	while _leg < _way.size() and left > 0.0:
		var to := _way[_leg] - root.global_position
		if to.length() <= left:
			left -= to.length()
			root.global_position = _way[_leg]
			_leg += 1
		else:
			root.global_position += to.normalized() * left
			root.rotation.y = lerp_angle(root.rotation.y, atan2(to.x, to.z), minf(1.0, dt * 10.0))
			left = 0.0
	root.fear = &"flees"
	root.speed = RUN_MPS
	root.tick(dt, (lv.get(&"player_actor") as Node3D).global_position)
	if _leg >= _way.size():
		_way.clear()
		_drop()


func _forget(lv: Node) -> void:
	var o := ValleyOrientation.of(lv)
	var ts: Object = o.scenes() if o != null else null
	if ts != null:
		ts.call(&"remove_person", ValleyWagon._slot(lv), KEY)


## Gone, by whatever way: sent, fetched by the sergeant, or another journey is read.
func _leave(lv: Node) -> void:
	var r := refuge(lv)
	if r != null:
		r.set(&"voice", Callable())
		var l := ValleyWagon._line(lv)
		if l != null and l.fact(ValleyWagon._slot(lv), "sergeant") > 0 and not bool(r.call(&"is_open")):
			r.call(&"open", ValleyWagon._slot(lv))      # the sergeant has had him out of there
	_forget(lv)
	_drop()


func _drop() -> void:
	for n: Variant in [root, ear]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	root = null
	ear = null


## After a journey is read he stands where that journey has him.
func on_loaded(lv: Node) -> void:
	_way.clear()
	_leave(lv)
