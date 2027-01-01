class_name SiteLateWays
extends Node3D
## A way between two levels that opens late in a place laid out by hand (plan.late_links, the document's `short_ways`): a
## ladder under a grate, and the grate falls open when the riddle `after` is solved. It is a list of its own, not one of
## plan.links: the place must be solved without it, so neither the graph nor the solver nor the judge counts on it. There
## is nothing to save: the riddle's own mark says whether it is open.
##   open(save, site_id, lk)      may he use it
##   make(sd, slot, built, off)   its grates on the level that is mounted; the ladder is put when the way is open

const S := 0.0625
const LOOK_S := 0.3
const OVER := 46                        # voxels over the floor the grate of a way up hangs, where it has a niche of its own

var sd: ValleySiteDungeons
var slot := -1
var site_id := ""
var off := Vector3.ZERO
var shut: Array = []                    # [{link, ladder, grate}]
var _next := 0.0


static func of(plan: Dictionary) -> Array:
	return plan.get("late_links", []) as Array


static func open(save: SiteDungeonSave, site_id: String, lk: Dictionary) -> bool:
	return not lk.has("after") or (save != null and save.is_puzzle_solved(site_id, String(lk.after)))


## The late link `link_id` of `plan` ({} when it is none).
static func link(plan: Dictionary, link_id: String) -> Dictionary:
	for lk: Dictionary in of(plan):
		if String(lk.id) == link_id:
			return lk
	return {}


static func make(p_sd: ValleySiteDungeons, p_slot: int, plan: Dictionary, p_site_id: String, built: Dictionary, p_off: Vector3) -> SiteLateWays:
	if of(plan).is_empty():
		return null
	var n := SiteLateWays.new()
	n.name = "LateWays"
	n.sd = p_sd
	n.slot = p_slot
	n.site_id = p_site_id
	n.off = p_off
	for l: Dictionary in built.get("ladders", []):
		var lk := link(plan, String(l.link))
		if not lk.is_empty() and not open(ValleySiteDungeons.save_of(p_sd.world.get(&"session")), p_site_id, lk):
			n.shut.append({link = lk, ladder = l, grate = n._grate(l, built, lk)})
	return n


## Whether the ladder `l` of a level is behind a grate yet.
func holds(l: Dictionary) -> bool:
	return shut.any(func(x: Dictionary) -> bool: return x.ladder == l)


func _grate(l: Dictionary, built: Dictionary, lk: Dictionary) -> Node3D:
	var pal := built.pal as VoxelPalette
	var sh: Rect2i = l.shaft
	var y := float((l.top as Vector3).y) - 1.0 if bool(l.down) else float((l.foot as Vector3).y) + OVER
	if not bool(l.down):                             # where the ladder stands in the hall itself: up in its roof
		var rm: Dictionary = (built.rooms as Dictionary).get(String(lk.to_room), {})
		var o: Vector3i = built.get("origin", Vector3i.ZERO)
		if not rm.is_empty() and Rect2i((rm.lo as Vector3i).x - o.x, (rm.lo as Vector3i).z - o.z, (rm.hi as Vector3i).x - (rm.lo as Vector3i).x, (rm.hi as Vector3i).z - (rm.lo as Vector3i).z).encloses(sh):
			y = maxf(y, float((rm.hi as Vector3i).y - o.y))
	var hinge := Node3D.new()                        # it turns about its edge
	hinge.position = (Vector3(sh.position.x, y, sh.position.y + sh.size.y * 0.5) + off) * S
	add_child(hinge)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector3(sh.size.x * 0.5, 0.0, 0.0) * S
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(sh.size.x, 2, sh.size.y) * S
	cs.shape = bx
	cs.position.y = S
	body.add_child(cs)
	hinge.add_child(body)
	var mesh := SitePuzzleShapes._cut("grate:%d" % (sh.size.x / 2), pal) as ArrayMesh
	if mesh != null and mesh.get_surface_count() > 0:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		ValleySiteDungeons._dress_mesh(mi, sd.world.get(&"dungeon_view"))
		body.add_child(mi)
	return hinge


func _process(dt: float) -> void:
	_next -= dt
	if _next > 0.0 or shut.is_empty():
		return
	_next = LOOK_S
	look()


## Opens what may be opened. Returns how many ways did.
func look() -> int:
	var save := ValleySiteDungeons.save_of(sd.world.get(&"session"))
	var n := 0
	for x: Dictionary in shut.duplicate():
		if not open(save, site_id, x.link):
			continue
		shut.erase(x)
		n += 1
		var st: Dictionary = sd.slots[slot]
		(st.lines as Array).append(ValleySiteDungeons._put_ladder(get_parent() as Node3D, x.ladder, off))
		var grate := x.grate as Node3D
		for b: Node in grate.find_children("*", "CollisionShape3D", true, false):
			(b as CollisionShape3D).set_deferred(&"disabled", true)
		if st.get("works") is SitePuzzleStage:
			(st.works as SitePuzzleStage)._sound("metal", grate.global_position)
		if is_inside_tree():
			var tw := create_tween()                 # it falls open and hangs against the wall
			tw.tween_property(grate, ^"rotation:z", -PI * 0.5, 0.55).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return n
