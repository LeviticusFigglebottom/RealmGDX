class_name GovernorWall
extends Node3D
## What tells a governor's hall from a ruler's (cloud CT, docs/cloud/ct/SEATS.md): on the first flat wall whoever comes in sees hang a framed picture of the
## ruler who is far away, and beside it the realm's arms. Both are the Chronicle's of now: another ruler, another picture; another owner, other arms.
## The wall is looked for in the standing house itself: from its door inward, at the height of the eyes. Until the house is there nothing hangs.
## Nothing is saved, nothing drawn by lot. A rate of one look a second (TownCourt.tick).

const HIGH_M := 1.95                    # the middle of the picture
const IN_M := 0.9                       # past the sill, where the look begins
const DEEP_M := 24.0
const RIB_M := 0.5                      # posts that stand out from a wall this far may carry the boards
const APART_M := 0.62                   # picture and arms, each from the middle
const PIC := Vector2i(16, 20)           # its own dots
const DOT_M := 0.045

var of := ""                            # whose picture hangs: "leader|realm"
var tried := []                         # what the rays met, while nothing hangs (tests)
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


## A flat piece of wall both things can hang on, seen from inside: {pos, face}. He goes in from the door in his mind, half a metre at a time, and looks
## ahead, then to either side; the first such wall is it.
func _spot(lv: Node, hall: Dictionary) -> Dictionary:
	var w := (lv as Node3D).get_world_3d() if lv is Node3D else null
	if w == null or w.direct_space_state == null:
		return {}
	var sp := w.direct_space_state
	var door: Vector2 = hall["door"]
	var o := SettlementPlanner.in_world(hall, Vector2(0, 1))
	var inward := Vector3(-o.x, 0.0, -o.y)
	var side := Vector3(o.y, 0.0, -o.x)
	var floor_y := StandIns.low_ground(lv.get(&"world"), Vector3(door.x + o.x * 0.8, 0.0, door.y + o.y * 0.8)).y
	var from := Vector3(door.x, floor_y + HIGH_M, door.y)
	var half := APART_M + float(PIC.x) * DOT_M * 0.5 + 0.1
	tried = []
	var best := {}
	var least := RIB_M
	for look: Vector3 in [inward, side, -side]:
		var across := Vector3.UP.cross(look)
		var k := IN_M
		while k < DEEP_M * 0.5:
			var p := from + inward * k
			k += 0.5
			var up := _ray(sp, p, Vector3.UP, 14.0)
			if up < 0.0 or (k > IN_M + 0.6 and _ray(sp, from + inward * IN_M, inward, k - 0.5 - IN_M) >= 0.0):
				if up >= 0.0:
					break                                    # a wall lies between the door and here
				continue
			var far: Array = []
			for u: float in [0.0, 0.45, -0.45]:
				for a: float in [0.0, half, -half]:
					if a != 0.0 and _ray(sp, p, across * signf(a), absf(a) + 0.1) >= 0.0:
						continue
					var d := _ray(sp, p + across * a + Vector3.UP * u, look, DEEP_M)
					if d >= 0.0:
						far.append(d)
			var uneven := float(far.max()) - float(far.min()) if far.size() == 9 else INF
			tried.append(snappedf(uneven, 0.01) if far.size() == 9 else far.size() - 10)
			if uneven < least and float(far.min()) > 0.9:       # on the posts, where the wall has some
				best = {"pos": p + look * float(far.min()), "face": -look}
				least = uneven
			if least < 0.12:
				return best
	return best


## How far a ray goes until it meets something that stands, -1 for as far as it is asked.
static func _ray(sp: PhysicsDirectSpaceState3D, from: Vector3, dir: Vector3, far: float) -> float:
	var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + dir * far, 1))
	return from.distance_to(hit["position"]) if not hit.is_empty() else -1.0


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
