extends "res://tools/visual_audit/dungeon_kind_frames.gd"
## The locked view with his back at a wall and a lord before him, in the lord's own hall and its light, a picture every third tick while the lord
## walks round him; at a wall, in a corner, and under what stands in the hall. old=1: as it was (PlayerController.wall_view off).
##   godot --path game --fixed-fps 60 --script res://tools/visual_audit/wall_lens_film.gd -- out=<dir> kinds=barrow,catacomb tier=3 [old=1]

const LORDS := {"barrow": "boss_barrow_king", "cave": "boss_pillar_troll", "catacomb": "boss_bone_lich", "delve_hold": "boss_forge_thrall"}
var _row := {}


func _level(kind: String, lv: int, nl: int, _want: Array, _seen: Dictionary) -> void:
	if lv < nl - 1 or not LORDS.has(kind):
		return
	PlayerController.wall_view = not _args.has("old")
	var st := _lv.world.site_dungeons.state(SLOT)
	var b: Dictionary = st.built
	var best: DungeonBestiary = st.bestiary
	best.occupants.clear()                       # nobody else in it
	best.visible = false
	var id: String = LORDS[kind]
	var sp := CreatureLibrary.spec_of(id)
	var tall := float(sp["stature"]["height"])
	var wide := float(sp["stature"]["radius"])
	var rm := {}
	for r: Dictionary in (st.plan.levels[lv] as Dictionary).rooms.values():
		if String(r.role) == "boss":
			rm = b.rooms[String(r.id)]
	var fy := float((rm.lo as Vector3i).y)
	var pc := _lv.player_ctrl
	var a := _lv.player_actor
	a.visible = true
	var crowd := CreatureCrowd.make("Lord", id, [], 1, true)
	crowd.layers |= InteriorView.BODY_LAYER
	best.get_parent().add_child(crowd)
	var play := CreatureCrowd.Play.new()
	play.clip = int((crowd.motion_clips["stand"] as Dictionary)["i"])
	if pc.lock.providers.find(_rows) < 0:
		pc.lock.providers.append(_rows)
	for cl: Node in _lv.find_children("*", "CanvasLayer", true, false):
		(cl as CanvasLayer).visible = false
	var n := 0
	for place: Array in _places(b, rm, fy):
		var at := _w(b, place[0] as Vector3)
		var out: Vector3 = place[1]
		_lv.world.teleport_player(a, at + Vector3(0, 0.1, 0))
		await _frames(4)
		pc.set_view(&"tp")
		_lv.world.dungeon_view.own_view(at, 0.0)
		if pc.interior == null:
			pc.enter_interior(_lv.world.dungeon_view)
		for i in 210:
			var way := out.rotated(Vector3.UP, lerpf(-0.9, 0.9, smoothstep(0.35, 1.0, i / 209.0)))
			var foe := at + way * (wide + 1.3)
			_row = {"id": "lord", "encounter_id": "lord", "pos": foe, "feet": foe, "point": foe + Vector3(0, tall * 0.6, 0), "height": tall, "radius": wide,
				"valid": true, "state": "stalk", "kind": "boss", "name": "lord", "hostile": true, "aggro": true, "node": null}
			pc.lock.target_id = "lord"
			pc.lock.set(&"_current", _row)
			a.anim.ready = true
			a.face_yaw = atan2(way.x, way.z)
			a.rotation.y = a.face_yaw
			play.phase = fmod(i / 150.0, 1.0)
			crowd.begin()
			crowd.add(Transform3D(Basis(Vector3.UP, atan2(-way.x, -way.z)), crowd.to_local(foe)), play, 0, 0.0)
			crowd.finish()
			if pc.cam != null:
				pc.cam.make_current()
			await physics_frame
			await process_frame
			if i >= 60 and i % 3 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg("%s/%s_%s_%03d.jpg" % [_out, id, place[2], i], 0.9)
				n += 1
	print("WALL LENS %s: %d pictures" % [id, n])
	_row = {}
	pc.lock.target_id = ""
	crowd.queue_free()


func _rows(_slot: int) -> Array:
	return [_row] if not _row.is_empty() else []


## Places in the hall (voxels) with a wall at his back: [where he stands, the way out of the wall, name].
func _places(b: Dictionary, rm: Dictionary, fy: float) -> Array:
	var lo: Vector3i = rm.lo
	var hi: Vector3i = rm.hi
	var mid := Vector3((lo.x + hi.x) * 0.5, fy, (lo.z + hi.z) * 0.5)
	var out: Array = []
	for way: Array in [[Vector3(0, 0, 1), "south"], [Vector3(1, 0, 0), "east"], [Vector3(-1, 0, 0), "west"], [Vector3(1, 0, 1).normalized(), "corner"]]:
		var d := 0.0
		var from := mid
		while d < 400.0 and _open(b, from + Vector3(0, 14, 0) + (way[0] as Vector3) * (d + 8.0)):
			d += 2.0
		var at := from + (way[0] as Vector3) * d
		if d > 24.0 and not _open(b, at + Vector3(0, -2, 0)):
			out.append([at, -(way[0] as Vector3), way[1]])
	return out
