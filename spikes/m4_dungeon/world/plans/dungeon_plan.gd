class_name DungeonPlan
extends RefCounted
## A frozen, serialisable procedural dungeon plan (GAME_PLAN §4.11 `DungeonPlan`, STYLE_RULES §11).
## Generators produce this pure data object; DungeonGrammar.build() / DungeonBuilder realize it into
## voxels using only operations, never reading a global RNG stream.

const VERSION := 2

var seed := 0
var biome := &"mixed_forest"
var theme_kind := &"crypt"           # reliquary | crypt | strongroom
var origin_story := &"crypt"         # mine | crypt | sewer | cave | ruin_keep | cult_den
var gore_level := &"low"             # content.gore: off | low | full
var size := Vector3i(320, 128, 320)
var floor_y := 24
var upper_floor_y := 40
var bay := 32
var gallery_y := 24 + 48
var gallery_d := 24
var shaft := Vector2i(160, 160)
var light_dir := Vector3(0.14, -1.0, 0.10)

var entrance_room_id := &""
var hero_room_id := &""
var entrance_pos := Vector3i.ZERO
var hero_room_pos := Vector3i.ZERO

var rooms := {}                      # room_id (StringName) -> {id, kind, grid, lo, hi, floor_y, ceiling_h, style, story, ...}
var corridors: Array = []            # [{id, from, to, lo, hi, axis, is_loop, is_stair, floor_y, ...}]
var doors: Array = []                # [{id, room_a, room_b, base, n, w, h, depth, style, open, locked}]
var stair_links: Array = []          # [{from_room, to_room, lo, hi, foot, top, axis, dir, width, risers, rise, going, min_headroom}]
var loot_anchors: Array = []         # [{id, room, kind, pos, tier}]
var dark_anchors: Array = []         # [{id, room, kind, pos, bounds_lo, bounds_hi, facing}]
var water_pools: Array = []          # [{room, lo, hi, surface_y}]
var ops: Array = []                  # ordered operation records


func room(name: StringName) -> Dictionary:
	return rooms[name]


func ops_of(kind: StringName) -> Array:
	return ops.filter(func(o: Dictionary) -> bool: return o.op == kind)


func to_dict() -> Dictionary:
	return {
		version = VERSION,
		seed = seed,
		biome = String(biome),
		theme_kind = String(theme_kind),
		origin_story = String(origin_story),
		gore_level = String(gore_level),
		size = size,
		floor_y = floor_y,
		upper_floor_y = upper_floor_y,
		bay = bay,
		shaft = shaft,
		light_dir = light_dir,
		entrance_room_id = String(entrance_room_id),
		hero_room_id = String(hero_room_id),
		entrance_pos = entrance_pos,
		hero_room_pos = hero_room_pos,
		rooms = rooms.duplicate(true),
		corridors = corridors.duplicate(true),
		doors = doors.duplicate(true),
		stair_links = stair_links.duplicate(true),
		loot_anchors = loot_anchors.duplicate(true),
		dark_anchors = dark_anchors.duplicate(true),
		water_pools = water_pools.duplicate(true),
		ops = ops.duplicate(true),
	}


static func from_dict(d: Dictionary) -> DungeonPlan:
	var p := DungeonPlan.new()
	for k: String in d:
		if k == "version":
			continue
		if k in p:
			var cur: Variant = p.get(k)
			if cur is StringName:
				p.set(k, StringName(str(d[k])))
			else:
				p.set(k, d[k])
	return p
