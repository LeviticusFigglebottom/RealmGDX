class_name DbBarrowSecret
extends Node3D
## Cloud DB (docs/cloud/db/HOME_SITE.md, row V55): the one secret of dungeon slot 0. The grammar leaves an alcove off one
## of its halls; here a false wall stands across its mouth, two leaves that turn inward, and somebody is behind it.
## Nothing marks it. Who looks finds one of two clues, both drawn where they are:
##   the floor   before the wall: two crescents worn in the flagstones that run on under it
##   the words   scratched low on a wall of the entrance hall: which hall, and which of its walls
## Either read (clues_read of the player's row), the key at the wall puts a shoulder to it. It stands open for everybody
## from then on (find_secret); what lies behind is taken once (loot_reward), through the ItemLedger by SiteLoot.
## Nothing of the grammar is changed: the wall is this node's.

const S := 1.0 / 16.0
const DEEP := 3                              # voxels the wall is thick

var site: DbBarrow = null
var at := {}                                 # survey's row
var leaves: Array[Node3D] = []
var goods: Node3D = null
var _open := false
var _visuals := false


static func rules() -> Dictionary:
	return DbBarrow.rules().get("secret", {})


static func words() -> Dictionary:
	return DbBarrow.text().get("secret", {})


# ------------------------------------------------------------------ on the worker

## {lo, hi, dir, host, floor (cell before the wall), inside (cell behind it), note (cell by the words), note_wall (Vector3i,
## the way into that wall), hall_word, side} of the place, {} when the grammar left no alcove or nobody can stand there.
static func survey(p: DungeonGrammar.Plan, rooms: Dictionary, reach: Dictionary) -> Dictionary:
	var a: Dictionary = {}
	for rid: String in rooms:
		if String((rooms[rid] as Dictionary).get("kind", "")) == "alcove":
			a = rooms[rid]
	if a.is_empty():
		return {}
	var host := String(a.get("host", ""))
	var d2: Vector2i = a.get("dir", Vector2i.ZERO)
	var dir := Vector3i(d2.x, 0, d2.y)
	var lo: Vector3i = a["lo"]
	var hi: Vector3i = a["hi"]
	var mid := (lo + hi) / 2
	var face := Vector3i((lo.x if dir.x > 0 else hi.x) if dir.x != 0 else mid.x, int(a["floor_y"]), (lo.z if dir.z > 0 else hi.z) if dir.z != 0 else mid.z)
	var before := DbBarrowTraps._stand(reach, face.x - dir.x * 11, face.z - dir.z * 11, face.y, 6)
	var inside := Vector3i(-1, -1, -1)
	for deep: int in [9, 7, 11, 13]:
		for off: int in [0, 4, -4, 7, -7]:
			var q := DbBarrowTraps._stand(reach, face.x + dir.x * deep + absi(dir.z) * off, face.z + dir.z * deep + absi(dir.x) * off, face.y, 6)
			if inside.x < 0 and q.x >= 0:
				inside = q
	var note := _note_for(p, rooms, reach)
	if before.x < 0 or inside.x < 0 or note.is_empty():
		return {}
	var kind := String((rooms[host] as Dictionary).get("kind", ""))
	for sp: Variant in p.lairs:
		if String(p.lairs[sp]) == host:
			kind = String(sp)
	return {lo = lo, hi = hi, dir = dir, host = host, face = face, floor = before, inside = inside, note = note.cell, note_wall = note.wall, hall = kind,
		side = "e" if dir.x > 0 else ("w" if dir.x < 0 else ("s" if dir.z > 0 else "n"))}


## A bare piece of wall in the entrance hall, clear of its doors and of the place the hero comes down at.
static func _note_for(p: DungeonGrammar.Plan, rooms: Dictionary, reach: Dictionary) -> Dictionary:
	var r: Dictionary = rooms[String(p.entrance_room_id)]
	var lo: Vector3i = r["lo"]
	var hi: Vector3i = r["hi"]
	var fy := int(r["floor_y"])
	for off: int in [0, 20, -20, 32, -32, 44, -44]:
		for wall: Vector3i in [Vector3i(0, 0, -1), Vector3i(-1, 0, 0), Vector3i(0, 0, 1), Vector3i(1, 0, 0)]:
			var m := (lo + hi) / 2
			var f := Vector3i((lo.x if wall.x < 0 else hi.x - 1) if wall.x != 0 else m.x + off, fy, (lo.z if wall.z < 0 else hi.z - 1) if wall.z != 0 else m.z + off)
			var near_door := false
			for e: Variant in r.get("exits", []):
				near_door = near_door or Vector2(f.x - (e as Vector3i).x, f.z - (e as Vector3i).z).length() < 40.0
			if near_door or Vector2(f.x - p.entrance_pos.x, f.z - p.entrance_pos.z).length() < 58.0:
				continue
			var q := DbBarrowTraps._stand(reach, f.x - wall.x * 10, f.z - wall.z * 10, fy, 6)
			if q.x >= 0:
				return {cell = q, wall = wall}
	return {}


# ------------------------------------------------------------------ when the place stands

func setup(p_site: DbBarrow, root: Node3D, found: Dictionary, visuals: bool) -> void:
	site = p_site
	at = found
	name = "BarrowSecret"
	_visuals = visuals
	root.add_child(self)
	_build_wall()
	_set_open(is_open() or _somebody_inside(), true)
	if visuals:
		_draw_clues()
		_draw_goods()


func _journey() -> Object:
	return site.world.get(&"session") if site != null and is_instance_valid(site.world) else null


func _book() -> SiteDungeonSave:
	return SiteDungeonSave.of(_journey()) if _journey() != null else null


func _w(c: Vector3i) -> Vector3:
	return site._stand_world(DbBarrow.HERE, c)


func _id() -> String:
	return String(rules().get("id", ""))


func is_open() -> bool:
	var s := _book()
	return s != null and (s.site_state(DbBarrow.site_id_of()).get("secrets_opened", []) as Array).has(_id())


func emptied() -> bool:
	var s := _book()
	return s != null and (s.site_state(DbBarrow.site_id_of()).get("rewards_looted", []) as Array).has(_id())


func has_read(slot: int) -> bool:
	var s := _book()
	return s != null and (s.has_read(slot, DbBarrow.site_id_of(), _id() + ":floor") or s.has_read(slot, DbBarrow.site_id_of(), _id() + ":words"))


## An older save may have been made in the alcove: nobody is walled up.
func _somebody_inside() -> bool:
	var n: Node = site.world
	while n != null and not (n.get(&"player_actor") is RigActor):
		n = n.get_parent()
	return n != null and behind((n.get(&"player_actor") as RigActor).global_position)


## `w` is on the far side of the false wall.
func behind(w: Vector3) -> bool:
	var c := site.world_cell(DbBarrow.HERE, w)
	var lo: Vector3i = at.lo
	var hi: Vector3i = at.hi
	return c.x >= lo.x - 1 and c.x <= hi.x + 1 and c.z >= lo.z - 1 and c.z <= hi.z + 1 and c.y > lo.y - 6 and c.y < hi.y


func _process(_dt: float) -> void:
	if Engine.get_process_frames() % 20 != 0:
		return
	var want := is_open()
	if want != _open and (want or not _somebody_inside()):
		_set_open(want, true)                    # a load, or another player's shoulder
	if goods != null:
		goods.visible = not emptied()


# ------------------------------------------------------------------ the interact key

## What is in reach of `w`: id -> {pos}.
func use_points(w: Vector3, slot := 0) -> Dictionary:
	var out := {}
	var near := _w(at.floor)
	if not _open and not behind(w):
		if has_read(slot):
			if near.distance_to(w) < 1.5:
				out["wall"] = {pos = near}
		elif near.distance_to(w) < 1.3:
			out["floor"] = {pos = near}
	if _open and not emptied() and _w(at.inside).distance_to(w) < 1.4:
		out["goods"] = {pos = _w(at.inside)}
	if _w(at.note).distance_to(w) < 1.4:
		out["words"] = {pos = _w(at.note)}
	return out


func prompt(id: String) -> String:
	return String(words().get(id + "_prompt", ""))


## The key at `id`: the words for the HUD.
func use(id: String, slot: int, lv: Node = null) -> String:
	var W := words()
	match id:
		"floor":
			_tell(slot, "read_clue", _id() + ":floor")
			return String(W.get("floor", ""))
		"words":
			_tell(slot, "read_clue", _id() + ":words")
			return String(W.get("words", "")).format({hall = String((W.get("halls", {}) as Dictionary).get(String(at.hall), (W.get("halls", {}) as Dictionary).get("", ""))),
				side = String((W.get("sides", {}) as Dictionary).get(String(at.side), ""))})
		"wall":
			var r := _tell(slot, "find_secret", _id())
			if not bool(r.get("ok", false)):
				return ""
			_set_open(true, not is_inside_tree())
			return String(W.get("opens", ""))
		"goods":
			var r := _tell(slot, "loot_reward", _id())
			if lv != null:
				lv.set_meta(&"db_loot_last", r.get("loot", {}))
			var lines: Array = [String(W.get("goods", ""))] if bool(r.get("ok", false)) else []
			lines.append_array((r.get("loot", {}) as Dictionary).get("lines", []))
			if goods != null:
				goods.visible = false
			site.hush()
			return " ".join(PackedStringArray(lines))
	return ""


func _tell(slot: int, action: String, arg: String) -> Dictionary:
	var s := _journey()
	if s == null or not s.has_method(&"submit_sim_command"):
		return {}
	var r: Dictionary = s.call(&"submit_sim_command", slot, &"site_dungeon_progress", {site_id = DbBarrow.site_id_of(), action = action, arg = arg})
	return r["result"] if r.get("result") is Dictionary else r


# ------------------------------------------------------------------ the wall

## Two leaves of the hall's own stone across the alcove's mouth, each on a hinge at its outer edge.
func _build_wall() -> void:
	var lo: Vector3i = at.lo
	var hi: Vector3i = at.hi
	var dir: Vector3i = at.dir
	var wide := (hi.z - lo.z) if dir.x != 0 else (hi.x - lo.x)
	var high := hi.y - lo.y
	var side := Vector3(-dir.z, 0.0, dir.x)              # with y up and `dir` into the wall: to the right of who faces it
	var face := _w(at.face) - Vector3(0.5, 0.3, 0.5) * S
	for s: int in [-1, 1]:
		var leaf := StaticBody3D.new()
		leaf.name = "FalseWall%s" % ("Left" if s < 0 else "Right")
		leaf.collision_layer = 1
		leaf.collision_mask = 0
		add_child(leaf)
		leaf.global_transform = Transform3D(Basis(side, Vector3.UP, -Vector3(dir)), face + side * float(s) * wide * 0.5 * S)
		leaf.set_meta(&"shut", leaf.transform.basis)
		leaf.set_meta(&"turn", -float(s) * 1.45)
		var cs := CollisionShape3D.new()
		var b := BoxShape3D.new()
		b.size = Vector3(wide * 0.5, high, DEEP) * S
		cs.shape = b
		cs.position = Vector3(-float(s) * wide * 0.25, high * 0.5, -DEEP * 0.5) * S
		leaf.add_child(cs)
		if _visuals:
			leaf.add_child(_leaf_mesh(wide / 2, high, s))
		leaves.append(leaf)


## The stones of a leaf, as the hall's walls are laid; a shade cleaner, and the joints not yet filled with moss.
func _leaf_mesh(wide: int, high: int, s: int) -> MeshInstance3D:
	var p := DungeonGrammar.Plan.new()
	p.size = Vector3i(wide + 2, high + 2, DEEP + 3)
	var b := DungeonGrammar._GrammarBuilder.new(p)
	b.create_volume()
	for y in high:
		for x in wide:
			var c := b.cobble(x + (wide if s > 0 else 0), y + 5, 11.0)
			for z in DEEP:                          # z DEEP - 1 is the face the hall sees
				if z == DEEP - 1 and c.x < 1.0:
					continue
				if c.x < 1.0:
					b.put(x + 1, y, z + 1, &"dmortar", 0)
				else:
					b.put(x + 1, y, z + 1, &"dcobble", clampi(2 + int(c.y * 2.99) - int(c.x < 2.2), 0, 4))
	var m := MeshInstance3D.new()
	# the leaf's origin is its hinge at the hall's face; it runs toward the middle of the mouth and back into the wall
	m.mesh = b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(p.size.x, p.size.z), S, Vector3(-1.0 - (wide if s > 0 else 0), 0.0, -1.0 - DEEP))
	ValleySiteDungeons._dress_mesh(m, site.world.get(&"dungeon_view"))
	return m


func _set_open(on: bool, at_once: bool) -> void:
	_open = on
	var ways: DungeonPaths = site.slots[DbBarrow.HERE].bestiary.paths      # nobody of the place walks through it shut
	if ways != null and on:
		ways.open_door(_id())
	elif ways != null and not ways.shut.has(_id()):
		ways.shut_door(_id(), at.lo, at.hi)
	for leaf: Node3D in leaves:
		var shut: Basis = leaf.get_meta(&"shut")
		var to := shut * Basis(Vector3.UP, float(leaf.get_meta(&"turn"))) if on else shut
		if at_once:
			leaf.transform.basis = to
		else:
			var from := Quaternion(leaf.transform.basis)
			var goal := Quaternion(to)
			create_tween().tween_method(func(k: float) -> void: leaf.transform.basis = Basis(from.slerp(goal, k)), 0.0, 1.0, float(rules().get("turn_s", 1.4)))


# ------------------------------------------------------------------ what is drawn. [NEEDS PC GPU REVIEW]

## What can be seen here now: [{kind: "crescents"|"scratches"|"goods", at (world)}].
func sights() -> Array:
	var out: Array = [{kind = "crescents", at = _w(at.floor) + Vector3(0.0, 0.05, 0.0)}, {kind = "scratches", at = _w(at.note) + Vector3(at.note_wall as Vector3i) * 0.5 + Vector3(0.0, 0.7, 0.0)}]
	if _open and not emptied():
		out.append({kind = "goods", at = _w(at.inside) + Vector3(0.0, 0.3, 0.0)})
	return out


func _draw_clues() -> void:
	var T := site.things
	var n := Node3D.new()
	n.name = "Crescents"
	add_child(n)
	var side := Vector3(-(at.dir as Vector3i).z, 0.0, (at.dir as Vector3i).x)
	n.global_transform = Transform3D(Basis(side, Vector3.UP, -Vector3(at.dir as Vector3i)), _w(at.face) - Vector3(0.0, 0.3 * S, 0.0))
	for s: int in [-1, 1]:                      # a quarter ring from each hinge, dying out where it goes under the wall
		for r: float in [11.0, 8.5]:
			for k in 9:
				var a := 0.12 + float(k) * 0.16
				T.box(n, Vector3(float(s) * (14.0 - cos(a) * r), 0.0, sin(a) * r), Vector3(1.9, 0.35, 0.8), "scrape", -float(s) * (PI * 0.5 - a))
	DbBarrowThings.joined(n)
	var m := Node3D.new()
	m.name = "Scratches"
	add_child(m)
	var wall: Vector3i = at.note_wall
	m.global_transform = Transform3D(Basis(Vector3(-wall.z, 0.0, wall.x), Vector3.UP, -Vector3(wall)), _w((at.note as Vector3i) + wall * 9) + Vector3(0.0, 0.75, 0.0))
	for line in 3:
		for k in 11 - line * 3:
			T.box(m, Vector3(float(k) * 1.7 - 9.0, -float(line) * 4.0, 0.0), Vector3(0.5, 2.2 + float((k * 7 + line) % 3) * 0.5, 0.5), "scratch", 0.0).rotation.z = (float((k * 5 + line * 3) % 7) - 3.0) * 0.16
	DbBarrowThings.joined(m)


## He sits where he shut himself in: a helm, a few bones, and the mace across them.
func _draw_goods() -> void:
	goods = Node3D.new()
	goods.name = "TheNinth"
	add_child(goods)
	var T := site.things
	goods.global_position = _w(at.inside) - Vector3(0.0, 0.3 * S, 0.0)
	goods.rotation.y = atan2(-float((at.dir as Vector3i).x), -float((at.dir as Vector3i).z))
	for part: Array in [[Vector3(0.0, 0.0, -3.0), Vector3(7.0, 5.0, 4.0), "bundle"], [Vector3(0.0, 5.0, -3.0), Vector3(4.0, 4.0, 4.0), "bone"], [Vector3(0.0, 7.5, -3.0), Vector3(5.0, 2.5, 5.0), "metal"],
			[Vector3(-2.5, 0.0, 3.0), Vector3(1.5, 1.5, 8.0), "bone"], [Vector3(2.5, 0.0, 3.0), Vector3(1.5, 1.5, 8.0), "bone"],
			[Vector3(-1.0, 2.0, 2.0), Vector3(11.0, 1.0, 1.0), "bundle_cord"], [Vector3(5.5, 1.2, 2.0), Vector3(3.0, 3.0, 3.0), "metal"]]:
		T.box(goods, part[0], part[1], part[2])
	DbBarrowThings.joined(goods)
	goods.visible = not emptied()
