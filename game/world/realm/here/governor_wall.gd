class_name GovernorWall
extends Node3D
## What tells a governor's hall from a ruler's (cloud CT, docs/cloud/ct/SEATS.md): on the wall that faces whoever comes in hang a framed picture of the
## ruler who is far away, and beside it the realm's arms. Both are the Chronicle's of now: another ruler, another picture; another owner, other arms.
## The wall is looked for in the standing house itself: from its door inward, a ray at the height of the eyes. Until the house is there nothing hangs.
## Nothing is saved, nothing drawn by lot. A rate of one look a second (TownCourt.tick).

const HIGH_M := 1.95                    # the middle of the picture
const IN_M := 0.9                       # past the sill, where the look begins
const DEEP_M := 24.0
const APART_M := 0.62                   # picture and arms, each from the middle
const PIC := Vector2i(16, 20)           # its own dots
const DOT_M := 0.045

var of := ""                            # whose picture hangs: "leader|realm"
var hangs := {}                         # {pos, face, ruler, realm} (tests)


func show_for(lv: Node, r: Dictionary, hall: Dictionary) -> void:
	var key := "%d|%d" % [int(r.get("leader", 0)), int(r["id"])]
	if hall.is_empty() or key == of:
		return
	var spot := _spot(lv, hall)
	if spot.is_empty():
		return
	for c: Node in get_children():
		c.queue_free()
	of = key
	hangs = spot.merged({"ruler": String(r.get("leader_name", "")), "realm": int(r["id"])})
	global_transform = Transform3D(Basis(Vector3.UP, atan2(spot["face"].x, spot["face"].z)), spot["pos"])
	if String(r.get("leader_name", "")) != "":
		add_child(_picture(int(r.get("leader", 1)), Vector3(-APART_M, 0.0, 0.03)))
	var arms := RealmArms.arms_of(lv.get(&"session").get(&"chronicle"), r)
	add_child(_shield(arms, Vector3(APART_M, 0.0, 0.03)))


## The first wall in from the door that both things can hang on flat: {pos, face}.
func _spot(lv: Node, hall: Dictionary) -> Dictionary:
	var w := (lv as Node3D).get_world_3d() if lv is Node3D else null
	if w == null or w.direct_space_state == null:
		return {}
	var door: Vector2 = hall["door"]
	var o := SettlementPlanner.in_world(hall, Vector2(0, 1))
	var side := Vector3(o.y, 0.0, -o.x)
	var floor_y := StandIns.low_ground(lv.get(&"world"), Vector3(door.x + o.x * 0.8, 0.0, door.y + o.y * 0.8)).y
	var from := Vector3(door.x - o.x * IN_M, floor_y + HIGH_M, door.y - o.y * IN_M)
	for up: float in [0.0, 0.35, 0.8]:
		for aside: float in [0.0, 1.3, -1.3, 2.4, -2.4]:
			var hits: Array = []
			for s: float in [-1.0, 0.0, 1.0]:
				var a := from + side * (aside + s * (APART_M + 0.4)) + Vector3(0, up, 0)
				var q := PhysicsRayQueryParameters3D.create(a, a - Vector3(o.x, 0.0, o.y) * DEEP_M, 1)
				var hit := w.direct_space_state.intersect_ray(q)
				if not hit.is_empty() and a.distance_to(hit["position"]) > 1.2:
					hits.append(a.distance_to(hit["position"]))
			if hits.size() == 3 and hits.max() - hits.min() < 0.2:
				return {"pos": from + side * aside + Vector3(0, up, 0) - Vector3(o.x, 0.0, o.y) * (hits.min() as float), "face": Vector3(o.x, 0.0, o.y)}
	return {}


func _picture(leader: int, at: Vector3) -> Node3D:
	return _panel("Picture", face_of(leader), at, _paint("frame", 0))


## The arms as the Codex draws them, on a board.
func _shield(arms: Dictionary, at: Vector3) -> Node3D:
	var img := HeraldryGenerator.render_shield_image(arms, 48, 60)
	return _panel("Arms", img, at, _paint("board", 0))


static func _paint(key: String, n: int) -> Color:
	var all: Array = (TownCourt.doc()["picture"] as Dictionary)[key]
	return Color(String(all[n % all.size()]))


func _panel(called: String, img: Image, at: Vector3, frame: Color) -> Node3D:
	var n := Node3D.new()
	n.name = called
	n.position = at
	var size := Vector2(PIC) * DOT_M
	var box := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x + 0.12, size.y + 0.12, 0.05)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = frame
	fm.roughness = 0.7
	bm.material = fm
	box.mesh = bm
	n.add_child(box)
	var pic := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	var pm := StandardMaterial3D.new()
	pm.albedo_texture = ImageTexture.create_from_image(img)
	pm.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pm.roughness = 0.9
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR if img.detect_alpha() != Image.ALPHA_NONE else BaseMaterial3D.TRANSPARENCY_DISABLED
	qm.material = pm
	pic.mesh = qm
	pic.position = Vector3(0, 0, 0.03)
	n.add_child(pic)
	return n


## A ruler as a village painter saw them: the same person always the same dots. Pure.
static func face_of(leader: int) -> Image:
	var h := absi(int(RealmRng.hash_string("picture|%d" % leader)))
	var skin := _paint("skin", h)
	var hair := _paint("hair", h >> 4)
	var coat := _paint("coat", h >> 8)
	var dark := _paint("ground", h >> 12)
	var eye := _paint("eye", 0)
	var mouth := _paint("mouth", 0)
	var beard := ((h >> 16) & 1) == 1
	var long_hair := ((h >> 17) & 1) == 1
	var img := Image.create_empty(PIC.x, PIC.y, false, Image.FORMAT_RGB8)
	img.fill(dark)
	img.fill_rect(Rect2i(2, 14, 12, 6), coat)
	img.fill_rect(Rect2i(7, 14, 2, 6), coat.lightened(0.35))
	img.fill_rect(Rect2i(4, 2, 8, 12 if long_hair else 6), hair)
	img.fill_rect(Rect2i(5, 5, 6, 8), skin)
	img.fill_rect(Rect2i(7, 13, 2, 1), skin.darkened(0.2))
	for x: int in [6, 9]:
		img.set_pixel(x, 8, eye)
		img.set_pixel(x, 7, hair.darkened(0.2))
	img.set_pixel(8, 10, skin.darkened(0.25))
	img.fill_rect(Rect2i(7, 11, 2, 1), mouth)
	if beard:
		img.fill_rect(Rect2i(5, 11, 6, 3), hair)
		img.fill_rect(Rect2i(7, 11, 2, 1), mouth)
	return img
