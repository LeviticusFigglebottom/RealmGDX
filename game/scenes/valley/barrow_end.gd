class_name BarrowEnd
extends Node3D
## Dungeons lane: what a player does at the end of the Hollowbone Barrow and at its way out. BarrowHalls.lay_the_hero
## built the bier and the stone; here is the chest at its foot (it opens, once in a journey: session.journey["barrow_end"]),
## the words cut in the stone, and the one place where the key is the way up, with its word.
## Under the barrow's root, in its own metres. Words and things: data/themes/<theme>/dungeons/hollowbone.json.

const S := 1.0 / 16.0
const MARK := "barrow_end"
const CHEST_ID := "find.barrow_hero"
const CHEST_REACH_M := 1.9
const STONE_REACH_M := 3.0
const WAY_OUT_REACH_M := 3.0
const CHEST_VOX := Vector3i(20, 20, 20)

var session: Object = null
var chest_at := Vector3.ZERO                 # world, at the lid
var stone_at := Vector3.ZERO
var way_out_at := Vector3.ZERO
var facing := Vector3.FORWARD
var hero: BarrowHero = null
var _shut: MeshInstance3D = null
var _open: MeshInstance3D = null


static func text() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return ThemeData.table(BarrowHalls.HERO_TEXT)


## `world`: the ValleyWorld whose barrow has just been built; null when that barrow has no bier (a roster plan's own end).
static func mount(world: Node, root: Node3D, p_session: Object, visuals: bool) -> BarrowEnd:
	var zzt := Time.get_ticks_usec()
	var built: Dictionary = world.get(&"dungeon_built")
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:33")
	var hero: Dictionary = (built["plan"] as DungeonGrammar.Plan).rooms.get(&"hero_room", {})
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:34")
	var n := BarrowEnd.new()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:35")
	n.name = "BarrowEnd"
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:36")
	n.session = p_session
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:37")
	root.add_child(n)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:38")
	n.way_out_at = world.call(&"dungeon_entrance_world")
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:39")
	n.chest_at = Vector3.INF
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:40")
	n.stone_at = Vector3.INF
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:41")
	if not hero.has("bier"):
		return n
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:43")
	var bier: Dictionary = hero["bier"]
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:44")
	n.facing = -Vector3(bier["toward"] as Vector3i)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:45")
	var chest := Vector3(bier["chest"] as Vector3i)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:46")
	n.chest_at = world.call(&"dungeon_world_pos", chest + Vector3(0.5, 5.0, 0.5))
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:47")
	n.stone_at = world.call(&"dungeon_world_pos", Vector3(bier["stone"] as Vector3i) + Vector3(0.5, 20.0, 0.5))
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:48")
	n._build_chest(world.call(&"dungeon_world_pos", chest + Vector3(0.5, 0.0, 0.5)) as Vector3, visuals, world.get(&"dungeon_view"))
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:49")
	if visuals:
		n.hero = BarrowHero.lay(n, bier, text()["hero"] as Dictionary, text()["cut"] as Array, func(v: Vector3) -> Vector3: return world.call(&"dungeon_world_pos", v) as Vector3,
			(built["plan"] as DungeonGrammar.Plan).biome, world.get(&"dungeon_view"))
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:52")
	n.show_state()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd mount:53")
	return n


func _build_chest(at: Vector3, visuals: bool, view: Variant) -> void:
	var zzt := Time.get_ticks_usec()
	var body := StaticBody3D.new()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:58")
	body.name = "Chest"
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:59")
	body.collision_layer = 1
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:60")
	body.collision_mask = 0
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:61")
	add_child(body)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:62")
	body.global_position = at
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:63")
	body.rotation.y = atan2(-facing.x, -facing.z)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:64")
	var cs := CollisionShape3D.new()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:65")
	var box := BoxShape3D.new()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:66")
	box.size = Vector3(14, 10, 9) * S
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:67")
	cs.shape = box
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:68")
	cs.position = Vector3(0.0, 5.0 * S, 0.0)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:69")
	body.add_child(cs)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:70")
	if not visuals:
		return
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:72")
	_shut = _chest_mesh(false, view)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:73")
	_open = _chest_mesh(true, view)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:74")
	body.add_child(_shut)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _build_chest:75")
	body.add_child(_open)


## The kit's own chest, shut, or open with what is always left in the corners of an emptied one.
static func _chest_mesh(open: bool, view: Variant) -> MeshInstance3D:
	var zzt := Time.get_ticks_usec()
	var p := DungeonGrammar.Plan.new()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:81")
	p.size = CHEST_VOX
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:82")
	var b := DungeonGrammar._GrammarBuilder.new(p)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:83")
	b.create_volume()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:84")
	var k := DungeonGrammar._GrammarKit.new(b)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:85")
	k.chest(Vector3i(3, 0, 5), Vector3i(1, 0, 0), Vector3i(0, 0, 1), open)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:86")
	if open:
		for x in range(4, 16):
			for z in range(6, 13):
				for y in range(1, 11):
					b.volume.set_voxel(x, y, z, 0)
		for c: Vector3i in [Vector3i(5, 1, 7), Vector3i(6, 1, 7), Vector3i(13, 1, 11), Vector3i(9, 1, 9), Vector3i(12, 1, 7)]:
			b.put(c.x, c.y, c.z, &"gold", 2)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:93")
	var m := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:94")
	m.name = "Open" if open else "Shut"
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:95")
	m.mesh = b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(CHEST_VOX.x, CHEST_VOX.z), S, Vector3(-10.0, 0.0, -9.5))
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:96")
	ValleySiteDungeons._dress_mesh(m, view)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _chest_mesh:97")
	return m


func opened() -> bool:
	var zzt := Time.get_ticks_usec()
	var j: Variant = session.get(&"journey") if session != null else null
	zzt = LoadTrace.zz(zzt, "barrow_end.gd opened:102")
	return j is Dictionary and (j as Dictionary).get(MARK) is Dictionary and bool(((j as Dictionary)[MARK] as Dictionary).get("opened", false))


func show_state() -> void:
	var zzt := Time.get_ticks_usec()
	if _shut != null and _open != null:
		_shut.visible = not opened()
		_open.visible = opened()


## What the key would do at `pos`: "chest", "stone", "way_out" or "".
func use_at(pos: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	var flat := func(a: Vector3) -> float: return Vector2(a.x - pos.x, a.z - pos.z).length() if a.is_finite() and absf(a.y - pos.y) < 3.0 else INF
	zzt = LoadTrace.zz(zzt, "barrow_end.gd use_at:114")
	var dc: float = flat.call(chest_at)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd use_at:115")
	var ds: float = flat.call(stone_at)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd use_at:116")
	if dc <= CHEST_REACH_M and (dc <= ds or not opened()):
		return "chest"
	zzt = LoadTrace.zz(zzt, "barrow_end.gd use_at:118")
	if ds <= STONE_REACH_M and (pos - stone_at).dot(facing) > -0.5:      # (its words are on its face: from behind there is nothing to read)
		return "stone"
	zzt = LoadTrace.zz(zzt, "barrow_end.gd use_at:120")
	if pos.distance_to(way_out_at) <= WAY_OUT_REACH_M:
		return "way_out"
	zzt = LoadTrace.zz(zzt, "barrow_end.gd use_at:122")
	return ""


func prompt(pos: Vector3) -> String:
	var zzt := Time.get_ticks_usec()
	show_state()                           # a load may have shut the chest again
	zzt = LoadTrace.zz(zzt, "barrow_end.gd prompt:127")
	var u := use_at(pos)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd prompt:128")
	return "[@interact] %s" % String((text()["prompts"] as Dictionary)[u]) if u != "" else ""


## True when the key did something here (the way out is the caller's).
func use(valley: Node, pos: Vector3) -> bool:
	var zzt := Time.get_ticks_usec()
	match use_at(pos):
		"chest":
			_open_chest(valley)
			return true
		"stone":
			_say(valley, String(text()["read"]), 9.0)
			return true
	zzt = LoadTrace.zz(zzt, "barrow_end.gd use:140")
	return false


func _open_chest(valley: Node) -> void:
	var zzt := Time.get_ticks_usec()
	var gear: Variant = valley.get(&"valley_gear")
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _open_chest:145")
	if not (gear is ValleyGear) or not (session.get(&"journey") is Dictionary):
		return
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _open_chest:147")
	if opened() and (gear as ValleyGear).kept_in(CHEST_ID).is_empty():
		_say(valley, String(text()["chest_empty"]), 3.5)
		return
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _open_chest:150")
	if not opened():                       # the first time: whoever keeps this hoard hears the lid
		var w: Variant = valley.get(&"world")
		var best: Variant = (w as Object).get(&"dungeon_bestiary") if w is Object and is_instance_valid(w) else null
		if best is DungeonBestiary and is_instance_valid(best):
			(best as DungeonBestiary).rouse_keeper(int(valley.get(&"local_slot")), chest_at)
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _open_chest:155")
	(session.get(&"journey") as Dictionary)[MARK] = {"opened": true}
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _open_chest:156")
	show_state()
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _open_chest:157")
	(gear as ValleyGear).open_found(CHEST_ID, func() -> LootBody: return LootBody.barrow_chest(session as ValleySession, text()))


static func _say(valley: Node, line: String, secs: float) -> void:
	var zzt := Time.get_ticks_usec()
	var hud: Variant = valley.get(&"hud")
	zzt = LoadTrace.zz(zzt, "barrow_end.gd _say:162")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line, secs)
