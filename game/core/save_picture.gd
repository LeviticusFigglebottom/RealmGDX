extends RefCounted
## The small picture that lies beside a save (<file>.rlmsav.jpg): the place as he sees it at the moment of the save, without the HUD or a
## page over it. The view is drawn once more, small, in the frame after the press; it comes back from the card some frames later and is
## packed and written on a worker, so the save itself waits for nothing. A save without one (an old journey, a copied file) is
## shown by the menu with a picture of its world. Nothing in a save knows of it, and a journey opens the same with or without.

const SIZE := Vector2i(480, 270)
const EXT := ".jpg"
## The picture belongs to the save beside it when both were written this close together.
const SAME_S := 180

static var _open: Array = []           # those on their way (nothing else holds them)

var _vp: SubViewport = null
var _bytes := PackedByteArray()
var _path := ""
var _then := Callable()
var _unwanted := false
var _task := -1


static func file_of(save_path: String) -> String:
	return save_path + EXT


## Begins one of what the player sees at `near`; keep() says where it belongs. null without a window or a camera.
static func take(near: Node) -> RefCounted:
	if DisplayServer.get_name() == "headless" or near == null or not near.is_inside_tree() or RenderingServer.get_rendering_device() == null:
		return null
	var vp := _view(near)
	if vp == null:
		return null
	var p: RefCounted = (load("res://core/save_picture.gd") as GDScript).new()
	p._vp = vp
	_open.append(p)
	RenderingServer.frame_post_draw.connect(p._drawn, CONNECT_ONE_SHOT)
	return p


## What he has before him, soft, as a ground behind his figure on a page: `then`(Texture2D) some frames later. Taken from `at`, a
## step before his own eyes, so that he does not stand in it himself. False when there is nothing to take it with.
static func look(near: Node, at: Transform3D, then: Callable) -> bool:
	var p := take(near)
	if p == null:
		return false
	((p._vp as SubViewport).get_camera_3d()).global_transform = at
	p._then = then
	return true


## The same at once, for a save on his way out, when there is no frame after this one.
static func take_now(near: Node, save_path: String) -> void:
	if DisplayServer.get_name() == "headless" or near == null or not near.is_inside_tree():
		return
	var vp := _view(near)
	if vp == null:
		return
	RenderingServer.force_draw(false)
	var img := vp.get_texture().get_image()
	vp.free()
	if img != null:
		_write(ProjectSettings.globalize_path(file_of(save_path)), img.save_jpg_to_buffer(0.86))


## The save it was taken for is on the disk at `save_path`; "" lets it go.
func keep(save_path: String) -> void:
	if save_path == "":
		_unwanted = true                     # what is under way ends by itself
		if not _bytes.is_empty():
			_open.erase(self)
		return
	_path = ProjectSettings.globalize_path(file_of(save_path))
	_put_down()


## The picture beside a save, or null: none there, or one of another moment.
static func read(save_path: String) -> Texture2D:
	var f := file_of(save_path)
	if not FileAccess.file_exists(f) or not belongs(FileAccess.get_modified_time(f), FileAccess.get_modified_time(save_path)):
		return null
	var img := Image.new()
	return ImageTexture.create_from_image(img) if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(f)) == OK else null


static func belongs(picture_s: int, save_s: int) -> bool:
	return absi(picture_s - save_s) <= SAME_S


static func _view(near: Node) -> SubViewport:
	var root := near.get_tree().root
	var eye := root.get_camera_3d()
	if eye == null:
		return null
	var vp := SubViewport.new()
	vp.name = "SavePicture"
	vp.size = SIZE
	vp.world_3d = eye.get_world_3d()
	vp.msaa_3d = root.msaa_3d                     # the same samples as the player's view: no pipeline is built for it
	vp.use_debanding = root.use_debanding
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.fov = eye.fov
	cam.keep_aspect = eye.keep_aspect
	cam.near = eye.near
	cam.far = eye.far
	cam.cull_mask = eye.cull_mask
	cam.attributes = eye.attributes
	cam.environment = eye.environment
	vp.add_child(cam)
	root.add_child(vp)
	cam.global_transform = eye.global_transform
	cam.make_current()
	return vp


func _drawn() -> void:
	var rd := RenderingServer.get_rendering_device()
	var tex := RenderingServer.texture_get_rd_texture(_vp.get_texture().get_rid())
	if rd == null or not tex.is_valid() or rd.texture_get_data_async(tex, 0, _came) != OK:
		_let_go()


func _came(data: PackedByteArray) -> void:
	_vp.queue_free()
	_vp = null
	if data.size() != SIZE.x * SIZE.y * 4:
		_open.erase(self)
		return
	_task = WorkerThreadPool.add_task(func() -> void:
		var bytes := Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8, data).save_jpg_to_buffer(0.86)
		_packed.call_deferred(bytes), false, "save picture")


func _packed(bytes: PackedByteArray) -> void:
	WorkerThreadPool.wait_for_task_completion(_task)
	_bytes = bytes
	if _then.is_valid():
		_open.erase(self)
		var img := Image.new()
		if img.load_jpg_from_buffer(bytes) == OK:
			img.resize(120, 68, Image.INTERPOLATE_LANCZOS)
			_then.call(ImageTexture.create_from_image(img))
		return
	if _unwanted:
		_open.erase(self)
	else:
		_put_down()


func _put_down() -> void:
	if _path == "" or _bytes.is_empty():
		return
	_write(_path, _bytes)
	_open.erase(self)


static func _write(path: String, bytes: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f != null:
		f.store_buffer(bytes)


func _let_go() -> void:
	if _vp != null and is_instance_valid(_vp):
		_vp.queue_free()
	_vp = null
	_open.erase(self)
