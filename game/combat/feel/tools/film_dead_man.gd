extends "res://combat/feel/tools/fight_log.gd"
## TRIAL, a film and no test: a new player against the dead man of the doors, twenty seconds each: he knows nothing (night), he has a torch
## lit (night), he has found the grave (day); two pictures a second, and ten a second for three seconds from the moment he catches fire.
## Then the grave by day. With a window.
## godot --fixed-fps 60 --path game --script res://combat/feel/tools/film_dead_man.gd -- out=<dir>

const SMALL := Vector2i(480, 270)
var _imgs: Array[Image] = []
var _hot: Array[Image] = []
var _caught := -1.0
var _of := ""


func _initialize() -> void:
	super()
	_encs = PackedStringArray(["wild:vrykolakas"])
	_enc = _encs[0]
	_policies.assign(["new", "new+torch", "new+grave"])
	_runs = 1
	_timeout_s = 20.0
	_frames = true


func _want_strip(_kind: String) -> void:
	pass


func _torch() -> void:
	var g := PlayerGear.of(_lv.get("session") as Object, int(_lv.get("local_slot")))
	var it := GearMaker.make(g.ledger.data, "torch", {"seed": 1, "person": 1, "year": 100, "tick": 0, "place": ""}, {})
	var id := int(g.ledger.add_item(int(_lv.get("local_slot")), it).get("item_id", 0))
	WeHandLight.of(_lv).toggle(g.item(id))


func _capture_tick() -> void:
	if _of != _knows:
		_put_away()
		_of = _knows
	var light := WeHandLight.of(_lv)
	if _knows == "torch" and light.lit == 0:
		_torch()
	elif _knows != "torch" and light.lit != 0:
		light.put_out()
	var burns: bool = _band != null and is_instance_valid(_band) and (_band.occupants as Array).any(func(r: Dictionary) -> bool: return LightTemper.burns(r))
	if burns and _caught < 0.0:
		_caught = _t
		_note("caught fire at %.1f s" % _t)
	_cap_i += 1
	var close := _caught >= 0.0 and _t - _caught < 3.0 and _cap_i % 6 == 0
	if _cap_i % 30 != 0 and not close:
		return
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(SMALL.x, SMALL.y, Image.INTERPOLATE_LANCZOS)
	if close:
		_hot.append(im)
	if _cap_i % 30 == 0:
		_imgs.append(im)


func _put_away() -> void:
	for s: Array in [[_imgs, "film"], [_hot, "catches"]]:
		var imgs: Array = s[0]
		if imgs.is_empty():
			continue
		var sheet := Image.create(5 * SMALL.x, ceili(imgs.size() / 5.0) * SMALL.y, false, Image.FORMAT_RGB8)
		for i in imgs.size():
			sheet.blit_rect(imgs[i], Rect2i(Vector2i.ZERO, SMALL), Vector2i(i % 5 * SMALL.x, i / 5 * SMALL.y))
		sheet.save_jpg("%s/dead_man_%s_%s.jpg" % [_out, _of if _of != "" else "knows_nothing", s[1]], 0.85)
		imgs.clear()
	_caught = -1.0


func _fight(p_policy: String, run: int) -> Dictionary:
	var res := await super(p_policy, run)
	_put_away()
	if p_policy == "new+grave":
		await _grave()
	return res


func _grave() -> void:
	var world: Variant = _lv.get("world")
	var at := Vector3(_open.x + 9.0, 0.0, _open.z)
	at.y = float(world.call("ground_y_at", at.x, at.z))
	(_lv as Node).add_child(GraveDress.make(world, at, 0.6, 7))
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.fov = 55.0
	for i in 2:
		cam.global_position = at + [Vector3(2.6, 2.4, -4.2), Vector3(-4.4, 1.7, -1.0)][i]
		cam.look_at(at + Vector3(0, 0.2, -0.4))
		cam.make_current()
		for _k in 20:
			await process_frame
			cam.make_current()
		await RenderingServer.frame_post_draw
		var im := root.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.save_jpg("%s/dead_man_grave_%d.jpg" % [_out, i], 0.85)
