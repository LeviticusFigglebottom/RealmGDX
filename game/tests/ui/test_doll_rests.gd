extends SceneTree
## The figure of a page (HeroPreview, and the inventory's PaperDoll, which is one) is posed while his page is open, and not while it is shut.
##   DR1  shut for two seconds: not posed once        DR2  opened: posed before the frame is drawn, and standing as one who was posed all along
##   DR3  open: posed in every frame
##   godot --headless --path game --script res://tests/ui/test_doll_rests.gd [-- --planted]

var fails := 0


func _ok(id: String, c: bool, what: String) -> void:
	print("%s %s %s" % ["ok  " if c else "FAIL", id, what])
	fails += 0 if c else 1


func _initialize() -> void:
	_run.call_deferred()


func _figure() -> Array:
	var page := Control.new()
	root.add_child(page)
	var p := HeroPreview.new()
	page.add_child(p)
	p.auto_turn = false
	p.set_appearance(HeroLook.normalize({}))
	return [page, p]


func _off(a: HeroPreview, b: HeroPreview) -> float:
	var most := 0.0
	for k: StringName in a._rigs[0].bones:
		most = maxf(most, (a._rigs[0].bones[k] as Node3D).transform.basis.get_rotation_quaternion().angle_to((b._rigs[0].bones[k] as Node3D).transform.basis.get_rotation_quaternion()))
	return most


func _run() -> void:
	HeroPreview.planted_always = "--planted" in OS.get_cmdline_user_args()
	await process_frame
	var one := _figure()
	var all := _figure()                 # stays open: how he would stand
	var page: Control = one[0]
	var p: HeroPreview = one[1]
	page.visible = false
	p.set_yaw(1.2)                       # turned while the page is shut
	(all[1] as HeroPreview).set_yaw(1.2)
	var was := p.posed_frames
	for i in 120:
		await process_frame
	_ok("DR1", p.posed_frames == was, "shut for 120 frames: posed %d times" % (p.posed_frames - was))
	was = p.posed_frames
	page.visible = true
	var off := _off(p, all[1])
	var turned := absf(angle_difference(p._rigs[0].rotation.y, 1.2))
	_ok("DR2", p.posed_frames > was and off < 0.06 and turned < 0.02, "opened: posed at once, %.3f rad from one posed all along, %.3f from where he was turned to" % [off, turned])
	was = p.posed_frames
	for i in 30:
		await process_frame
	_ok("DR3", p.posed_frames - was == 30, "open for 30 frames: posed %d times" % (p.posed_frames - was))
	print("DOLL RESTS: %s" % ("PASS" if fails == 0 else "%d FAILED" % fails))
	quit(fails)
