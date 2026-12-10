extends "res://scenes/dungeon/dungeon.gd"
## M2 playable: "One Evening at the Inn" (GAME_PLAN §6 M2). The existing dense dungeon (scenes/dungeon, reused as
## is) with the Sunken Flagon alive: the player (1st and 3rd person), nine inn regulars with traits, quirks, memory,
## topic dialogue and barks, combat, Flame / Tide / Storm on a MatterSim region over the whole inn, the crime chain,
## the OPENING arrival script, a minimal HUD and a pause / settings menu.
##
## What this scene changes about the dungeon (presentation and set dressing only; builders untouched):
##   - the inn interior (REGION_LO..REGION_HI) is carved out of the world volume into a live MatterRegion; its
##     meshes and collision come from InnMatterView (backface collision on, like every voxel collision here);
##   - guest room 3's door is a voxel plank door in that region (it can burn) instead of a swinging leaf;
##   - a water butt by the bar (bucket source for firefighting, owner decision 8) and a gibbet in the hall in view
##     of the inn door (the dark POI of docs/OPENING.md);
##   - the static patrons and the innkeeper puppet are replaced by living RigActors (InnBubble / InnNpc);
##   - the free camera and the old walker are gone: the player's PlayerController owns the cameras.
## Controls: see docs/M2_PLAYTEST.md (F1 in game).

const BubbleT := preload("res://scenes/inn/inn_bubble.gd")
const ViewT := preload("res://scenes/inn/inn_matter_view.gd")
const HudT := preload("res://scenes/inn/inn_hud.gd")
const MenuT := preload("res://scenes/inn/pause_menu.gd")
const PrefsT := preload("res://scenes/inn/player_prefs.gd")

const REGION_LO := Vector3i(112, 40, 384)
const REGION_HI := Vector3i(368, 176, 600)      # exclusive; includes the inn ceiling, so the region bakes enclosed
const SPAWN_V := Vector3(200.5, DungeonBuilder.FY, 360.5)       # tunnel C, a few steps outside the inn door, facing in
const DOOR_IN_V := Vector3(200.5, DungeonBuilder.FY, 404.5)     # just inside the entrance (arrivals)
const STRONG_DOOR_NO := 3                        # guest room 3: Marta's strongroom, locked; burnable
const BUTT := Vector3i(280, DungeonBuilder.FY, 512)             # water butt (lo corner), 12 x 12 x 11
const GIBBET := Vector3i(212, DungeonBuilder.FY, 262)           # in the hall, in line with tunnel C
const STRONGBOX_V := Vector3(314.5, DungeonInn.DECK_Y, 600.5)

const SPELLS := [
	{name = "Flame", bolt = "ember_dart", touch = "kindle", color = Color(1.0, 0.55, 0.2)},
	{name = "Tide", bolt = "water_jet", touch = "douse", color = Color(0.35, 0.65, 1.0)},
	{name = "Storm", bolt = "lightning", touch = "spark", color = Color(0.75, 0.8, 1.0)},
]

var auto_local_player := true                    # tests set false and join scripted players
var local_name := "Wayfarer"
var local_preset := ""
var region: MatterRegion
var registry: MatterRegistry
var mview
var bubble
var pc: PlayerController
var local_slot := 0
var hud
var menu
var prefs
var panel: DialoguePanel
var spell := 0
var strong_door := {}
var load_ms := {}
var _region_ms := 0


func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	_generate()
	_dress()
	var t1 := Time.get_ticks_msec()
	builder.volume.bake_sky()
	_make_materials()
	_make_region()
	var t2 := Time.get_ticks_msec()
	_build_meshes()
	var t3 := Time.get_ticks_msec()
	_build_environment()
	_build_audio()
	_build_lights()
	_build_dust()
	_build_trader()
	_build_doors()
	_build_steam()
	_build_camera()
	_build_life()
	_build_patrons()
	_build_sound_sources()
	_build_matter_view()
	var t4 := Time.get_ticks_msec()
	_build_bubble()
	if auto_local_player:
		_build_local_player()
	load_ms = {generate = t1 - t0, region = t2 - t1, world_mesh = t3 - t2, set = t4 - t3, people = Time.get_ticks_msec() - t4,
		total = Time.get_ticks_msec() - t0}
	print("InnEvening: ready in %d ms %s" % [load_ms.total, load_ms])


# ------------------------------------------------------------------ set dressing (before meshing)

func _dress() -> void:
	_stamp_strong_door()
	_build_butt()
	_build_gibbet()


## Guest room 3's leaf as voxels in the doorway (DoorBuilder's own leaf, so it looks the same as its neighbours).
func _stamp_strong_door() -> void:
	for spot: Dictionary in builder.anchors.doors:
		if int(spot.get("number", 0)) == STRONG_DOOR_NO and spot.get("style", &"") == &"guest":
			strong_door = spot
	if strong_door.is_empty():
		push_warning("InnEvening: guest door %d not found" % STRONG_DOOR_NO)
		return
	var w: int = strong_door.w
	var h: int = strong_door.h
	var hinge: Vector3 = strong_door.hinge
	var along: Vector3i = strong_door.along
	var leaf := DoorBuilder.new(builder.pal).build(w, h, STRONG_DOOR_NO, &"guest", false)
	if OS.get_environment("DOOR_PROBE") != "":
		for z in [566, 570, 571, 572, 573, 574, 575, 576, 578]:
			var row := ""
			for y in range(100, 124):
				row += "#" if builder.volume.get_voxel(315, y, z) != 0 else "."
			print("door probe z %d y100..123 %s  hinge %s along %s" % [z, row, strong_door.hinge, strong_door.along])
	var iron: Array = builder.pal.groups[&"iron"]
	var timber: Array = builder.pal.groups[&"dtimber"]
	var hz := int(floor(hinge.z))
	var x0 := int(round(hinge.x))
	var y0 := int(hinge.y)
	var lo := Vector3i(1 << 20, 1 << 20, 1 << 20)
	var hi := -lo
	for i in w:
		for j in h:
			for k in DoorBuilder.THICK + 1:
				var v := leaf.get_voxel(i, j, k)
				if v == 0:
					continue
				if iron.has(v):
					v = timber[(i + j) % timber.size()]     # wooden straps and pegs: the whole leaf can burn through
				var x := x0 + (i + 1) * along.x if along.x != 0 else x0
				var z := hz + 1 - k if along.x != 0 else hz      # boards toward the room, studs on the balcony face
				var p := Vector3i(x, y0 + j, z)
				builder.volume.set_voxel(p.x, p.y, p.z, v)
				lo = lo.min(p)
				hi = hi.max(p)
	strong_door.cells_lo = lo
	strong_door.cells_hi = hi


## A water butt by the bar's south end: a plank tub the region fills with water (the bucket source).
func _build_butt() -> void:
	var lo := BUTT
	var hi := BUTT + Vector3i(11, 10, 11)
	var plank: Array = builder.pal.groups[&"dplank"]
	var iron: Array = builder.pal.groups[&"iron"]
	for y in range(lo.y, hi.y + 1):
		for z in range(lo.z, hi.z + 1):
			for x in range(lo.x, hi.x + 1):
				var wall := x == lo.x or x == hi.x or z == lo.z or z == hi.z or y == lo.y
				if not wall:
					builder.volume.set_voxel(x, y, z, 0)
					continue
				var hoop := y == lo.y + 2 or y == hi.y - 2
				builder.volume.set_voxel(x, y, z, iron[0] if hoop else plank[(x + z) % plank.size()])


## The gibbet: a post, an arm and an iron cage hanging in the hall where tunnel C opens, a slumped skeleton inside.
func _build_gibbet() -> void:
	var timber: Array = builder.pal.groups[&"dtimber"]
	var iron: Array = builder.pal.groups[&"iron"]
	var g := GIBBET
	builder.volume.fill_box(g + Vector3i(-3, 0, -3), g + Vector3i(3, 2, 3), timber[0])
	builder.volume.fill_box(g + Vector3i(-1, 0, -1), g + Vector3i(1, 86, 1), timber[1])
	builder.volume.fill_box(g + Vector3i(-1, 84, -1), g + Vector3i(26, 86, 1), timber[2])
	for k in 12:
		builder.volume.set_voxel(g.x + 1 + k, g.y + 72 + k, g.z, timber[1])
		builder.volume.set_voxel(g.x + 2 + k, g.y + 72 + k, g.z, timber[1])
	for y in range(g.y + 70, g.y + 84):
		builder.volume.set_voxel(g.x + 22, y, g.z, iron[0])
	var c0 := Vector3i(g.x + 15, g.y + 34, g.z - 7)
	var c1 := Vector3i(g.x + 29, g.y + 70, g.z + 7)
	for y in range(c0.y, c1.y + 1):
		for z in range(c0.z, c1.z + 1):
			for x in range(c0.x, c1.x + 1):
				var edge_x := x == c0.x or x == c1.x
				var edge_z := z == c0.z or z == c1.z
				var floor_or_top := y == c0.y or y == c1.y
				var bar := (edge_x and (z - c0.z) % 3 == 0) or (edge_z and (x - c0.x) % 3 == 0) or (edge_x and edge_z)
				if floor_or_top or (bar and (edge_x or edge_z)) or ((y - c0.y) % 12 == 0 and (edge_x or edge_z)):
					builder.volume.set_voxel(x, y, z, iron[0] if (x + y + z) % 5 else iron[mini(1, iron.size() - 1)])


func _gibbet_skeleton() -> void:
	var sk := SkeletonBuilder.new(&"slumped")
	sk.build()
	_place_npc(sk.parts(), {pos = Vector3(GIBBET.x + 22, GIBBET.y + 35, GIBBET.z - 2), yaw = 0.0})


# ------------------------------------------------------------------ the live region

func _make_region() -> void:
	var t0 := Time.get_ticks_msec()
	registry = MatterRegistry.new().load_all()
	var lo := REGION_LO
	var size := REGION_HI - REGION_LO
	var ws := builder.volume.get_size()
	var data := builder.volume.get_data()
	var buf := PackedByteArray()
	for y in size.y:
		for z in size.z:
			var base := ws.x * ((lo.z + z) + ws.z * (lo.y + y)) + lo.x
			buf.append_array(data.slice(base, base + size.x))
	data = PackedByteArray()
	var vol := VoxelVolume.new()
	vol.create(size)
	builder.pal.apply_to(vol)
	vol.set_data(buf)
	vol.bake_sky()
	region = MatterRegion.new()
	region.origin = lo
	region.voxel_offset = OFF
	region.create_from_local(vol, builder.pal, registry)
	region.focus_radius_m = 24.0
	# Water in the butt (liquids are sim-only).
	var bl := BUTT + Vector3i(1, 1, 1) - lo
	region.paint_box(0, bl, bl + Vector3i(9, 7, 9), "water", false)
	region.settle(30)
	builder.volume.fill_box(lo, REGION_HI - Vector3i.ONE, 0)
	_region_ms = Time.get_ticks_msec() - t0


func _build_matter_view() -> void:
	mview = ViewT.new()
	mview.name = "MatterView"
	mview.col_root = Node3D.new()
	mview.col_root.name = "RegionCollision"
	add_child(mview.col_root)
	add_child(mview)
	mview.mat_voxel.set_shader_parameter(&"conditions", 0.0)
	mview.mat_voxel.set_shader_parameter(&"sky_floor", 0.5)
	mview.mat_glow.set_shader_parameter(&"energy", 2.4)
	mview.bind(region)
	mview.flush_collision(-1)


# ------------------------------------------------------------------ overrides of the dungeon's set

## The innkeeper is a living RigActor now (Marta); the trader, prisoner and goblin priest stay as they were.
func _build_trader() -> void:
	var t := TraderBuilder.new(builder.pal)
	t.build()
	var tp := t.parts()
	tp.cues = [[&"trader_hum", 12.0, 26.0]]
	_place_npc(tp, builder.anchors.trader)
	var pr := PrisonerBuilder.new(builder.pal)
	pr.build()
	var pp := pr.parts()
	pp.voice = &"prisoner_mutter"
	pp.cues = [[&"bars_rattle", 18.0, 40.0], [&"cough", 12.0, 30.0]]
	_place_npc(pp, builder.anchors.prisoner)
	var gp := GoblinPriestBuilder.new(builder.pal)
	gp.build()
	var gpp := gp.parts()
	gpp.voice = &"goblin_prayer"
	gpp.cues = [[&"page_turn", 7.0, 15.0], [&"goblin_grumble", 14.0, 30.0]]
	_place_npc(gpp, builder.anchors.priest)


## The seated patrons are the living cast now; the crypt's dead stay, and one more hangs in the gibbet.
func _build_patrons() -> void:
	for spot: Dictionary in builder.anchors.get("skeletons", []):
		var sk := SkeletonBuilder.new(spot.pose)
		sk.build()
		_place_npc(sk.parts(), spot)
	_gibbet_skeleton()


## Every door but the strongroom's swings (that one is voxels in the region).
func _build_doors() -> void:
	var db := DoorBuilder.new(builder.pal)
	for spot: Dictionary in builder.anchors.doors:
		if spot == strong_door:
			continue
		var door := DungeonDoor.new()
		door.setup(spot, db, _mat_voxel, vpos(spot.hinge))
		add_child(door)
		door.swung.connect(func(open: bool, locked: bool) -> void:
			_audio.play(&"door_locked" if locked else (&"door_open" if open else &"door_close"), door.handle_position(), -2.0))
		_doors.append(door)


func _build_walker() -> void:
	pass


func player_position() -> Vector3:
	if pc != null and pc.cam != null:
		return pc.cam.global_position
	return _cam.global_position if _cam else Vector3.ZERO


# ------------------------------------------------------------------ people

func _build_bubble() -> void:
	bubble = BubbleT.new()
	bubble.name = "InnBubble"
	add_child(bubble)
	bubble.spawn_at = vpos(SPAWN_V) + Vector3(0, 0.05, 0)
	bubble.door_at = vpos(DOOR_IN_V) + Vector3(0, 0.05, 0)
	bubble.setup(self, region, registry)
	bubble.doors = _doors
	bubble.strongbox_at = vpos(STRONGBOX_V) + Vector3(0, 0.5, 0)
	var marta: int = bubble.store.person_by_key(&"marta")
	bubble.props["takings"] = {pos = bubble.strongbox_at, kind = "strongbox", owner = marta, taken = false, label = "Marta's strongbox"}
	if not strong_door.is_empty():
		var a: Vector3i = strong_door.cells_lo - REGION_LO
		var b: Vector3i = strong_door.cells_hi - REGION_LO
		bubble.watch.watch_opening(&"strongroom_door", a, b, marta)
		bubble.props["strongroom_door"] = {pos = Vector3.ZERO, kind = "door", owner = marta, taken = true, label = "the strongroom door"}
		bubble.watch.watch_footprint(&"inn", Vector3i(0, 0, 0), REGION_HI - REGION_LO - Vector3i.ONE, marta, 6)
	bubble.fire.add_water_source(region.cell_to_world(Vector3(BUTT - REGION_LO) + Vector3(6, 8, 6)))
	bubble.spawn_npcs(_mat_voxel, _mat_glow)
	for id: int in bubble.npcs:
		var n: RigActor = bubble.npcs[id]
		n.hit_taken.connect(func(info: Dictionary) -> void: _gore(n, info))
		n.noise.connect(func(kind: StringName, at: Vector3) -> void: _actor_noise(kind, at))


func _build_local_player() -> void:
	prefs = PrefsT.load_prefs(0)
	var p: Dictionary = bubble.join_player(local_slot, local_name, "a road-stained cloak and a short sword", _mat_voxel, _mat_glow, Vector3.INF, local_preset)
	var a: RigActor = p.actor
	a.rotation.y = 0.0
	a.face_yaw = 0.0
	a.set_physics_process(false)
	pc = bubble.host.add_controller(a, local_slot, true, {"combat.style": prefs.combat_style})
	bubble.players[local_slot].source = pc.source     # one CommandSource (one client_seq) per slot
	pc.cam.make_current()
	if prefs.camera == "third_person":
		pc.set_view(&"tp")
	a.hit_taken.connect(func(info: Dictionary) -> void: _gore(a, info))
	a.noise.connect(func(kind: StringName, at: Vector3) -> void: _actor_noise(kind, at))
	panel = DialoguePanel.new()
	panel.player_id = int(p.person)
	add_child(panel)
	panel.choice_selected.connect(func(npc: int, choice: String) -> void: send(&"dialogue_choice", {"npc": npc, "choice": choice}))
	bubble.dialogue_response.connect(func(pid: int, resp: Dictionary) -> void:
		if pid == int(p.person):
			panel.show_response(resp))
	hud = HudT.new()
	hud.scene = self
	add_child(hud)
	bubble.caption.connect(func(t: String, k: String) -> void: hud.add_caption(t, k))
	bubble.bark_shown.connect(func(sid: int, t: String, pri: int, _at: Vector3) -> void:
		hud.add_caption("%s: %s" % [bubble.store.first_name(sid), t.trim_prefix("*").trim_suffix("*")], "bark"))
	menu = MenuT.new()
	menu.scene = self
	add_child(menu)
	_apply_prefs()
	hud.add_caption("Dusk, day %d. The Sunken Flagon is full tonight." % bubble.store.day_of(bubble.store.tick), "opening")
	_spawn_probe.call_deferred(a)


## Waits a physics frame for the collision, then stands the body on the floor at the door.
func _spawn_probe(a: RigActor) -> void:
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	var top := a.global_position + Vector3(0, 2.0, 0)
	var q := PhysicsRayQueryParameters3D.create(top, top + Vector3(0, -6.0, 0), 1)
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		a.global_position = hit.position + Vector3(0, 0.02, 0)
	a.velocity = Vector3.ZERO
	a.reset_physics_interpolation()
	a.set_physics_process(true)


func send(op: StringName, args := {}) -> String:
	if pc == null or pc.source == null:
		return "no player"
	return pc.source.send(op, args)


func local_actor() -> RigActor:
	return pc.actor if pc != null else null


func _apply_prefs() -> void:
	if pc == null:
		return
	pc.combat.style = StringName(prefs.combat_style)
	pc._send(&"prefs", {"style": pc.combat.style})
	pc.set_view(&"tp" if prefs.camera == "third_person" else &"fp")
	bubble.store.knobs["content.gore"] = prefs.gore
	prefs.save()


# ------------------------------------------------------------------ input (presentation -> commands)

func _process(delta: float) -> void:
	if pc == null:
		return
	var a := pc.actor
	var talking := panel != null and panel.visible
	pc.input_enabled = not talking and not (menu != null and menu.visible)
	if talking and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if hud:
		hud.update_from(a, delta)
	# A downed or dead body stays where it is; keep a floor under a player who somehow drops out of the world.
	if a.global_position.y < -1.0:
		a.global_position = bubble.spawn_at + Vector3(0, 0.2, 0)
		a.velocity = Vector3.ZERO
		a.reset_physics_interpolation()
		hud.add_caption("(You were lifted back to the inn door: the floor gave way.)", "refusal")


## What E / T would do right now (the HUD prompt shows it).
func interaction() -> Dictionary:
	if pc == null:
		return {}
	var a := pc.actor
	if a.is_down():
		return {}
	var eye := pc.cam.global_position
	var fwd := -pc.cam.global_basis.z
	var out := {}
	var best := 0.0
	for id: int in bubble.npcs:
		var n: RigActor = bubble.npcs[id]
		if not n.is_present() or n.is_down():
			continue
		var to: Vector3 = n.global_position + Vector3(0, 1.0, 0) - eye
		var dist := to.length()
		if dist > 3.0:
			continue
		var facing := fwd.dot(to / maxf(dist, 0.01))
		var score := facing - dist * 0.15
		if facing > 0.55 and score > best:
			best = score
			out = {kind = "npc", id = id, name = bubble.store.first_name(id), dist = dist}
	for i in _doors.size():
		var door: DungeonDoor = _doors[i]
		var to := door.handle_position() - eye
		var dist := to.length()
		if dist > 2.6:
			continue
		var facing := fwd.dot(to / maxf(dist, 0.01))
		var score := facing - dist * 0.15
		if facing > 0.5 and score > best:
			best = score
			out = {kind = "door", index = i, locked = door.locked, open = door.is_open}
	var box: Dictionary = bubble.props["takings"]
	var tb: Vector3 = box.pos - eye
	if tb.length() < 2.0 and fwd.dot(tb.normalized()) > 0.4 and not box.taken:
		out = {kind = "strongbox", name = "Marta's strongbox"}
	return out


func _unhandled_input(event: InputEvent) -> void:
	if pc == null:
		return
	if event is InputEventMouseMotion and pc.input_enabled and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# Mouse sensitivity (client pref): PlayerController applies its base rate; scale on top of it.
		var k := float(prefs.mouse_sensitivity) - 1.0
		if absf(k) > 0.001:
			var rel: Vector2 = event.relative
			pc.cam_yaw -= rel.x * PlayerController.SENS * k
			pc.cam_pitch = clampf(pc.cam_pitch - rel.y * PlayerController.SENS * k, -1.45, 1.45)
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key: int = (event as InputEventKey).keycode
	if key == KEY_ESCAPE:
		if panel.visible:
			return
		menu.open()
		get_viewport().set_input_as_handled()
		return
	if key == KEY_F1:
		hud.toggle_help()
		return
	if not pc.input_enabled:
		return
	match key:
		KEY_E:
			var it := interaction()
			match String(it.get("kind", "")):
				"npc":
					send(&"dialogue_choice", {"npc": int(it.id), "choice": "open"})
				"door":
					send(&"use", {"target": "door:%d" % int(it.index)})
		KEY_T:
			var it := interaction()
			if String(it.get("kind", "")) == "npc":
				send(&"take_item", {"from": int(it.id), "item": "purse"})
			elif String(it.get("kind", "")) == "strongbox":
				send(&"take_item", {"from": int(bubble.props.takings.owner), "item": "takings"})
		KEY_G, KEY_H:
			cast(key == KEY_H)
		KEY_4, KEY_5, KEY_6:
			spell = key - KEY_4
			hud.add_caption("Spell: %s" % SPELLS[spell].name, "ui")
		KEY_N:
			send(&"request_compression", {"factor": 60.0, "until": "evening"})


## Casts the selected substance: the bolt at whatever the crosshair is on (a world point), or a touch.
func cast(touch: bool) -> void:
	var sp: Dictionary = SPELLS[spell]
	var eye := pc.cam.global_position
	var fwd := -pc.cam.global_basis.z
	var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd * 40.0, 1 | RigActor.ACTOR_LAYER)
	q.exclude = [pc.actor.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var point: Vector3 = hit.position if not hit.is_empty() else eye + fwd * 40.0
	send(&"cast", {"spell": sp.touch if touch else sp.bolt, "point": point})


# ------------------------------------------------------------------ feedback

func _actor_noise(kind: StringName, at: Vector3) -> void:
	if _audio == null:
		return
	match kind:
		&"hit_head", &"hit_torso", &"hit_arm", &"hit_leg":
			_audio.play(&"door_close", at, -8.0)
		&"block", &"parry":
			_audio.play(&"door_locked", at, -6.0)


## content.gore (off / low / full): blood on a landed hit. Presentation only; nothing persists past a few seconds
## at low (STYLE_RULES), drops stay on the floor for a while at full.
func _gore(a: RigActor, info: Dictionary) -> void:
	if headless_mode() or prefs == null or prefs.gore == "off" or a.last_hit != info or float(info.get("damage", 0.0)) <= 0.0:
		return
	var full: bool = prefs.gore == "full"
	var at: Vector3 = info.get("point", a.global_position + Vector3(0, 1.1, 0))
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 28 if full else 8
	p.lifetime = 0.9 if full else 0.45
	p.explosiveness = 0.95
	p.direction = (info.get("dir", Vector3.UP) as Vector3) + Vector3.UP * 0.6
	p.spread = 50.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.6 if full else 1.4
	p.gravity = Vector3(0, -9.0, 0)
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE * S * 0.8
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#6e0f0c") if full else Color("#4a1612")
	m.roughness = 0.4
	cube.material = m
	p.mesh = cube
	p.top_level = true
	add_child(p)
	p.global_position = at
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	if full:
		var drop := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.18, 0.01, 0.14)
		pm.material = m
		drop.mesh = pm
		add_child(drop)
		drop.global_position = Vector3(at.x, a.global_position.y + 0.02, at.z)
		get_tree().create_timer(30.0).timeout.connect(drop.queue_free)


func headless_mode() -> bool:
	return DisplayServer.get_name() == "headless"
