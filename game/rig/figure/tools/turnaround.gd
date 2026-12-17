extends SceneTree
## The owner's sheets (briefs/A_FIT.md): every person from the front, the side, the back and three-quarter, orthographic
## and drawn by the game, with what they carry in hand. Windowed.
##   godot --path game --script res://rig/figure/tools/turnaround.gd -- out=<dir> [only=<name>,<name>] [fp=1] [hands=1]

const VIEWS: Array[float] = [0.0, 90.0, 180.0, 35.0]
const GAP := 1.15                # metres between two views

var out := "user://turnaround"
var only: PackedStringArray = []
var fp := false
var arena: RigArena
var cam: Camera3D


func _initialize() -> void:
	_run.call_deferred()


static func _npc(role: StringName, sex: StringName, age: StringName, named := &"", sd := 7919) -> Dictionary:
	var d := {person_seed = sd, role = role, sex = sex, age_band = age}
	if named != &"":
		d.named = named
	return NpcAssembler.build_rig_desc(NpcAssembler.look_for(d))


## name -> [description, what is in hand]
static func cast() -> Dictionary:
	var ps := HeroLook.presets()
	var by := {}
	for p: Dictionary in ps:
		by[String(p.get("id", p.get("key", by.size())))] = p
	return {
		"hero_man": [HeroLook.rig_desc(ps[0].appearance, HeroLook.DRESSES[0]), &"blade"],
		"hero_woman": [HeroLook.rig_desc(ps[7].appearance, HeroLook.DRESSES[0]), &"blade"],
		"marta": [_npc(&"tavernkeep", &"f", &"adult", &"marta_quillfeather"), &""],
		"ser_aldric": [_npc(&"noble", &"m", &"adult", &"ser_aldric", 7932), &""],
		"maud": [_npc(&"commoner", &"f", &"adult", &"maud_harrow", 7945), &""],
		"orin": [_npc(&"smith", &"m", &"adult", &"orin_forge", 7958), &""],
		"odile": [_npc(&"priest", &"f", &"adult", &"odile_vane"), &""],
		"maelis": [_npc(&"merchant", &"f", &"adult", &"maelis_coin"), &""],
		"rowan": [_npc(&"scholar", &"m", &"adult", &"rowan_ash"), &""],
		"wendel": [_npc(&"farmer", &"m", &"elder", &"wendel_marsh"), &""],
		"child": [_npc(&"commoner", &"m", &"child"), &""],
		"elder": [_npc(&"commoner", &"f", &"elder", &"edyth_barrow"), &""],
		"guard_plate": [GearLayers.hero_desc(&"knight"), &"blade"],
	}


func _shot(file: String) -> void:
	for f in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(file + ".png"))
	print("TURN ", file)


func _run() -> void:
	for s: String in OS.get_cmdline_user_args():
		match s.get_slice("=", 0):
			"out": out = s.get_slice("=", 1)
			"only": only = s.get_slice("=", 1).split(",")
			"fp": fp = true
	DirAccess.make_dir_recursive_absolute(out)
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_size(Vector2i(1280, 620))
	arena = RigArena.new()
	arena.empty = true
	root.add_child(arena)
	if fp:
		await _first_person()
		quit()
		return
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.15
	arena.add_child(cam)
	cam.make_current()
	cam.look_at_from_position(Vector3(0, 0.95, 4.5), Vector3(0, 0.95, 0))
	var all := cast()
	for who: String in all:
		if not only.is_empty() and who not in only:
			continue
		var actors: Array[RigActor] = []
		for i in VIEWS.size():
			var a := RigWorld.spawn_actor(arena, Vector3((i - 1.5) * GAP, 0, 0), deg_to_rad(VIEWS[i]), arena.mat, arena.glow, all[who][0], all[who][1])
			actors.append(a)
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 12000 and not actors.all(func(a: RigActor) -> bool: return a.rig._full):
			await process_frame
		for f in 30:
			await process_frame
		await _shot(who)
		for a in actors:
			a.queue_free()
		for f in 3:
			await process_frame


## The player's own hands, as the player sees them: at rest and in guard, sword, axe and bow.
func _first_person() -> void:
	var at := arena.ground(96, 96, 0.3)
	var pc := RigWorld.spawn_player(arena, at, PI, arena.mat, arena.glow)
	for f in 240:
		await process_frame
	for fam: StringName in [&"blade", &"heavy", &"bow"]:
		pc.actor.set_family(fam)
		for f in 60:
			await process_frame
		pc.cam.make_current()
		await _shot("fp_" + String(fam))
		pc.actor.command(&"block", {"on": true, "dir": &""})
		for f in 30:
			await process_frame
		await _shot("fp_%s_guard" % fam)
		pc.actor.command(&"block", {"on": false})
