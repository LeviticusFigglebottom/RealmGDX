class_name HamletDemo
extends Node3D
## Playable M3 Integrated Hamlet entry scene (runnable directly from spikes/hamlet/project.godot).
## Stamps Chronicle settlement Belorgard via GrammarAdapter, builds full HamletWorld collision + visuals +
## warm interior/exterior lighting + atmosphere, spawns ALL Chronicle residents as physical HamletNpcActors
## (with collision capsules, seated benches, road-following daily schedules, and SCALE.md §10 N1 make-way),
## and attaches a multiplayer-ready RigActor + PlayerController (no player singleton).
##
## Hotkeys: WASD move, Mouse look, Shift sprint, Space jump, V 1st/3rd person,
##          T cycle time-of-day (home / commute / work / market), F5 toggle CTL vs IGN fire history.

const DAY_PRESETS := [0.05, 0.22, 0.35, 0.72]
const DAY_LABELS := ["Morning Home (0.05)", "Morning Commute (0.22)", "Work Hours (0.35)", "Market Green (0.72)"]

@export var ignite_year := -1
@export var start_day_t := 0.22
@export var live_clock := true
@export var build_visual_meshes := true

var world: HamletWorld
var hamlet: Dictionary = {}
var residents_info: Dictionary = {}
var nav_info: Dictionary = {}
var schedule_info: Dictionary = {}
var player_actor: RigActor
var player_ctrl: PlayerController
var npc_actors: Array[HamletNpcActor] = []

var _mat: StandardMaterial3D
var _glow: StandardMaterial3D
var _npc_mat: ShaderMaterial
var _npc_glow: ShaderMaterial
var _style: RigStyle
var _npc_root: Node3D
var _hud_label: Label
var _preset_idx := 1
var _day_t := 0.22
var _ready_done := false


func _ready() -> void:
	_day_t = fposmod(start_day_t, 1.0)
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.roughness = 0.96
	_glow = StandardMaterial3D.new()
	_glow.vertex_color_use_as_albedo = true
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_npc_mat = ShaderMaterial.new()
	_npc_mat.shader = load("res://shaders/voxel.gdshader")
	_npc_mat.set_shader_parameter(&"conditions", 0.0)
	_npc_mat.set_shader_parameter(&"sky_occlusion", 0.0)
	_npc_glow = ShaderMaterial.new()
	_npc_glow.shader = load("res://shaders/voxel_glow.gdshader")
	_style = load("res://rig/styles/default.tres")
	_setup_hud()
	load_history(ignite_year)
	_ready_done = true


func load_history(p_ignite_year: int) -> void:
	ignite_year = p_ignite_year
	if world != null:
		world.queue_free()
		world = null
	if player_ctrl != null:
		player_ctrl.queue_free()
		player_ctrl = null
	npc_actors.clear()
	player_actor = null

	var cfg := {preset = "old_empire", seed = 1, settlement = 4, years = 40, ignite_year = ignite_year}
	if ignite_year >= 0:
		cfg["intensity"] = 200
		cfg["delay_h"] = 6
	var site := SiteSource.from_chronicle(cfg)
	hamlet = HamletStamper.new().stamp(site)
	residents_info = HamletResidents.populate(hamlet)
	nav_info = HamletNav.build_for_hamlet(hamlet, 4)
	schedule_info = HamletSchedule.plan_day(hamlet, residents_info, nav_info, 4)

	world = HamletWorld.new().setup(hamlet, false, false)
	add_child(world)
	world.build_environment(0.0018)
	if build_visual_meshes:
		world.build_visuals(_mat, _glow)
	world.build_lighting(20)

	# Spawn local player slot 0 on canonical clear road/green spawn point (multiplayer-ready: no singleton).
	var sp: Vector3i = hamlet.anchors.spawn_road
	var gc: Vector3i = hamlet.anchors.green_centre
	var spawn_w := world.world_pos(Vector3(float(sp.x) + 0.5, float(sp.y) + 0.3, float(sp.z) + 0.5))
	var yaw := atan2(float(gc.x - sp.x), float(gc.z - sp.z))
	player_actor = RigWorld.spawn_actor(world, spawn_w, yaw, _mat, _glow, RigParts.villager(), &"", 1001)
	player_actor.slot = 0
	world.add_player_body(player_actor)

	player_ctrl = PlayerController.new()
	player_ctrl.cameras = DisplayServer.get_name() != "headless"
	add_child(player_ctrl)
	player_ctrl.attach(player_actor, null, 0)

	# Spawn ALL Chronicle residents as physical HamletNpcActors (collision + schedules + N1 make-way).
	_npc_root = Node3D.new()
	_npc_root.name = "PhysicalResidents"
	world.add_child(_npc_root)
	var by_id := {}
	for r: Dictionary in residents_info.residents:
		by_id[String(r.resident_id)] = r
	var rate := (1.0 / HamletSchedule.DAY_SECONDS) if live_clock else 0.0
	for pl: Dictionary in schedule_info.schedules:
		var r: Dictionary = by_id.get(String(pl.resident_id), {})
		if r.is_empty():
			continue
		var npc := HamletResidents.spawn_physical_resident(world, r, pl, _npc_root, _style, _npc_mat, _npc_glow, _day_t, rate)
		npc_actors.append(npc)
	_update_hud()


func set_day_time(t: float) -> void:
	_day_t = fposmod(t, 1.0)
	for npc: HamletNpcActor in npc_actors:
		if is_instance_valid(npc):
			npc.set_day_time(_day_t)
	_update_hud()


func _unhandled_input(event: InputEvent) -> void:
	if not _ready_done or not (event is InputEventKey):
		return
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return
	if ke.keycode == KEY_T:
		_preset_idx = (_preset_idx + 1) % DAY_PRESETS.size()
		set_day_time(DAY_PRESETS[_preset_idx])
	elif ke.keycode == KEY_F5:
		load_history(20 if ignite_year < 0 else -1)


func _setup_hud() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var cl := CanvasLayer.new()
	cl.name = "DemoHUD"
	add_child(cl)
	var panel := PanelContainer.new()
	panel.position = Vector2(14, 14)
	cl.add_child(panel)
	_hud_label = Label.new()
	_hud_label.add_theme_font_size_override("font_size", 15)
	panel.add_child(_hud_label)


func _update_hud() -> void:
	if _hud_label == null:
		return
	var mode_s := "IGN (Year-20 Fire)" if ignite_year >= 0 else "CTL (No Fire)"
	_hud_label.text = "Belorgard — %s | Pop: %d | Time: %.2f (%s)\nWASD Move | V FP/TP | T Time Preset | F5 Toggle Fire | Esc Mouse" % [
		mode_s, npc_actors.size(), _day_t, DAY_LABELS[_preset_idx]
	]
