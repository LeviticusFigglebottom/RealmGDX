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
var _world: Node = null
var chest_at := Vector3.ZERO                 # world, at the lid
var stone_at := Vector3.ZERO
var way_out_at := Vector3.ZERO
var facing := Vector3.FORWARD
var hero: BarrowHero = null
var _shut: MeshInstance3D = null
var _open: MeshInstance3D = null


static func text() -> Dictionary:
	return ThemeData.table(BarrowHalls.HERO_TEXT)


## `world`: the ValleyWorld whose barrow has just been built; null when that barrow has no bier (a roster plan's own end).
static func mount(world: Node, root: Node3D, p_session: Object, visuals: bool) -> BarrowEnd:
	var built: Dictionary = world.get(&"dungeon_built")
	var hero: Dictionary = (built["plan"] as DungeonGrammar.Plan).rooms.get(&"hero_room", {})
	var n := BarrowEnd.new()
	n.name = "BarrowEnd"
	n.session = p_session
	n._world = world
	root.add_child(n)
	n.way_out_at = world.call(&"dungeon_entrance_world")
	n.chest_at = Vector3.INF
	n.stone_at = Vector3.INF
	if not hero.has("bier"):
		return n
	var bier: Dictionary = hero["bier"]
	n.facing = -Vector3(bier["toward"] as Vector3i)
	var chest := Vector3(bier["chest"] as Vector3i)
	n.chest_at = world.call(&"dungeon_world_pos", chest + Vector3(0.5, 5.0, 0.5))
	n.stone_at = world.call(&"dungeon_world_pos", Vector3(bier["stone"] as Vector3i) + Vector3(0.5, 20.0, 0.5))
	n._build_chest(world.call(&"dungeon_world_pos", chest + Vector3(0.5, 0.0, 0.5)) as Vector3, visuals, world.get(&"dungeon_view"))
	if visuals:
		n.hero = BarrowHero.lay(n, bier, text()["hero"] as Dictionary, text()["cut"] as Array, func(v: Vector3) -> Vector3: return world.call(&"dungeon_world_pos", v) as Vector3,
			(built["plan"] as DungeonGrammar.Plan).biome, world.get(&"dungeon_view"))
	n.show_state()
	return n


func _build_chest(at: Vector3, visuals: bool, view: Variant) -> void:
	var body := StaticBody3D.new()
	body.name = "Chest"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	body.global_position = at
	body.rotation.y = atan2(-facing.x, -facing.z)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(14, 10, 9) * S
	cs.shape = box
	cs.position = Vector3(0.0, 5.0 * S, 0.0)
	body.add_child(cs)
	if not visuals:
		return
	_shut = _chest_mesh(false, view)
	_open = _chest_mesh(true, view)
	body.add_child(_shut)
	body.add_child(_open)


## The kit's own chest, shut, or open with what is always left in the corners of an emptied one.
static func _chest_mesh(open: bool, view: Variant) -> MeshInstance3D:
	var p := DungeonGrammar.Plan.new()
	p.size = CHEST_VOX
	var b := DungeonGrammar._GrammarBuilder.new(p)
	b.create_volume()
	var k := DungeonGrammar._GrammarKit.new(b)
	k.chest(Vector3i(3, 0, 5), Vector3i(1, 0, 0), Vector3i(0, 0, 1), open)
	if open:
		for x in range(4, 16):
			for z in range(6, 13):
				for y in range(1, 11):
					b.volume.set_voxel(x, y, z, 0)
		for c: Vector3i in [Vector3i(5, 1, 7), Vector3i(6, 1, 7), Vector3i(13, 1, 11), Vector3i(9, 1, 9), Vector3i(12, 1, 7)]:
			b.put(c.x, c.y, c.z, &"gold", 2)
	var m := MeshInstance3D.new()
	m.name = "Open" if open else "Shut"
	m.mesh = b.volume.build_mesh_merged(Vector2i.ZERO, Vector2i(CHEST_VOX.x, CHEST_VOX.z), S, Vector3(-10.0, 0.0, -9.5))
	ValleySiteDungeons._dress_mesh(m, view)
	return m


func opened() -> bool:
	var j: Variant = session.get(&"journey") if session != null else null
	return j is Dictionary and (j as Dictionary).get(MARK) is Dictionary and bool(((j as Dictionary)[MARK] as Dictionary).get("opened", false))


func show_state() -> void:
	if _shut != null and _open != null:
		_shut.visible = not opened()
		_open.visible = opened()


## What the key would do at `pos`: "chest", "stone", "way_out" or "".
func use_at(pos: Vector3) -> String:
	var flat := func(a: Vector3) -> float: return Vector2(a.x - pos.x, a.z - pos.z).length() if a.is_finite() and absf(a.y - pos.y) < 3.0 else INF
	var dc: float = flat.call(chest_at)
	var ds: float = flat.call(stone_at)
	var fought := _fought_over(pos)
	if not fought and dc <= CHEST_REACH_M and (dc <= ds or not opened()):
		return "chest"
	if ds <= STONE_REACH_M and (pos - stone_at).dot(facing) > -0.5:      # (its words are on its face: from behind there is nothing to read)
		return "stone"
	if not fought and pos.distance_to(way_out_at) <= WAY_OUT_REACH_M:
		return "way_out"
	return ""


## While its lord is up and fights nobody in his hall opens a chest or climbs away by one slip of the key (the lead, 31 December 2026).
## From the other halls the way out stays open: who has fled him may leave.
func _fought_over(pos: Vector3) -> bool:
	var b: Variant = _world.get(&"barrow") if is_instance_valid(_world) else null      # theme-lint: ok (the name of a member)
	var bl: DbBossLive = (b as DbBarrow).boss_live() if b is DbBarrow else null
	return bl != null and bl.engaged and not bl.finished and (b as DbBarrow).room_at(DbBarrow.HERE, pos) == String(bl.card.room)


func prompt(pos: Vector3) -> String:
	show_state()                           # a load may have shut the chest again
	var u := use_at(pos)
	return "[@interact] %s" % String((text()["prompts"] as Dictionary)[u]) if u != "" else ""


## True when the key did something here (the way out is the caller's).
func use(valley: Node, pos: Vector3) -> bool:
	match use_at(pos):
		"chest":
			_open_chest(valley)
			return true
		"stone":
			_say(valley, String(text()["read"]), 9.0)
			return true
	return false


func _open_chest(valley: Node) -> void:
	var gear: Variant = valley.get(&"valley_gear")
	if not (gear is ValleyGear) or not (session.get(&"journey") is Dictionary):
		return
	if opened() and (gear as ValleyGear).kept_in(CHEST_ID).is_empty():
		_say(valley, String(text()["chest_empty"]), 3.5)
		return
	if not opened():                       # the first time: whoever keeps this hoard hears the lid
		var w: Variant = valley.get(&"world")
		var best: Variant = (w as Object).get(&"dungeon_bestiary") if w is Object and is_instance_valid(w) else null
		if best is DungeonBestiary and is_instance_valid(best):
			(best as DungeonBestiary).rouse_keeper(int(valley.get(&"local_slot")), chest_at)
	(session.get(&"journey") as Dictionary)[MARK] = {"opened": true}
	show_state()
	(gear as ValleyGear).open_found(CHEST_ID, func() -> LootBody: return LootBody.barrow_chest(session as ValleySession, text()))


static func _say(valley: Node, line: String, secs: float) -> void:
	var hud: Variant = valley.get(&"hud")
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line, secs)
