extends RefCounted
## Cloud U, the drawn map (docs/cloud/u/MAP.md): sets the valley's sheet (known_land_view.gd) where a player opens a
## map, and feeds it. One per LivingValley, for its own slot (lv.local_slot); it reads MapKnowledge and writes only the
## player's own pins and notes to it. It holds what is not saved: the toggles and the land's picture.
##
## Two places show the same sheet, so there is one map: the atlas the map key opens (first page; the wide country is
## the second), and the hub's Map page when it is set to "Near". No edit in game/ui: it stands on their signals.

const View := preload("res://world/mapknow/known_land_view.gd")
const Sheet := preload("res://world/mapknow/known_land_sheet.gd")
const Chart := preload("res://world/mapknow/known_land_chart.gd")
const Plan := preload("res://world/mapknow/known_land_plan.gd")
const Words := preload("res://ui/kit/screen_words.gd")
const UiArt := preload("res://ui/kit/ui_art.gd")
const META := &"known_land_page"
const Mat := VoxelTerrainField.Mat

var lv: Node = null
var on: Dictionary = Plan.DEFAULT_ON.duplicate()     # the toggles, the same on both pages
var sheet: RefCounted = Sheet.new(Chart.ink_of("land", "blank"))
var atlas_view: Control = null
var hub_view: Control = null
var _near_btn: Button = null
var _far_btn: Button = null


## Called when the valley's windows are bound (LivingValley); again is harmless.
static func bind(p_lv: Node) -> RefCounted:
	var page: RefCounted = p_lv.get_meta(META) if p_lv.has_meta(META) else null
	if page == null:
		page = (load("res://world/mapknow/known_land_page.gd") as GDScript).new()
		page.set(&"lv", p_lv)
		p_lv.set_meta(META, page)
	page.call(&"_join")
	return page


static func of(p_lv: Node) -> RefCounted:
	return p_lv.get_meta(META) if p_lv != null and p_lv.has_meta(META) else null


func _join() -> void:
	var orch: WorldHudOrchestrator = lv.get(&"hud_orchestrator")
	if orch == null:
		return
	if not orch.atlas_toggled.is_connected(_on_atlas):
		orch.atlas_toggled.connect(_on_atlas)
	if orch.screens_host != null:
		orch.screens_host.with_screen(&"map", _mount_hub, "known_land")


# ------------------------------------------------------------------ where it is shown

func _on_atlas(_slot: int, is_open: bool) -> void:
	if not is_open:
		return
	var orch: WorldHudOrchestrator = lv.get(&"hud_orchestrator")
	var ov: Control = orch.atlas_overlay
	if ov == null or not is_instance_valid(ov):
		return
	if atlas_view == null or not is_instance_valid(atlas_view) or not ov.is_ancestor_of(atlas_view):
		_mount_atlas(ov)
	atlas_view.call(&"set_text_scale", clampf(orch.text_scale, 0.9, 1.3))
	_show_near(true)


func _mount_atlas(ov: Control) -> void:
	var column := ov.find_child("AtlasRootVBox", true, false) as VBoxContainer
	if column == null:
		return
	var row := HBoxContainer.new()
	row.name = "KnownLandTabs"
	row.theme = UiArt.theme("manuscript", 1.0)
	row.add_theme_constant_override(&"separation", 8)
	_near_btn = _tab(row, "KnownLandNear", "screen.known_land.tab_near", true)
	_far_btn = _tab(row, "KnownLandFar", "screen.known_land.tab_far", false)
	column.add_child(row)
	column.move_child(row, 0)
	atlas_view = View.new()
	atlas_view.name = "KnownLandView"
	atlas_view.call(&"setup", self)
	column.add_child(atlas_view)
	column.move_child(atlas_view, 1)
	View.PadNav.attach(atlas_view, {"focus_root": ov, "preferred": func() -> Control: return _near_btn})


func _tab(row: HBoxContainer, node_name: String, key: String, near: bool) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = Words.w(key)
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func() -> void: _show_near(near))
	row.add_child(b)
	return b


## The atlas shows the valley's sheet, or the wide country as it did before (its header, sky, plate and ledger).
func _show_near(near: bool) -> void:
	var orch: WorldHudOrchestrator = lv.get(&"hud_orchestrator")
	var ov: Control = orch.atlas_overlay
	for part: String in ["HeaderBar", "AstronomyCompassStrip", "AtlasSplitBody"]:
		var c := ov.find_child(part, true, false) as Control
		if c != null:
			c.visible = not near
	atlas_view.visible = near
	_near_btn.set_pressed_no_signal(near)
	_far_btn.set_pressed_no_signal(not near)
	_near_btn.theme_type_variation = &"PrimaryButton" if near else &""      # which page lies open, whoever has the focus
	_far_btn.theme_type_variation = &"" if near else &"PrimaryButton"
	orch.call(&"_queue_text_floor_pass")       # the window measures its page again
	if near:
		atlas_view.call(&"refresh", true)


func is_near() -> bool:
	return atlas_view != null and is_instance_valid(atlas_view) and atlas_view.visible


func _mount_hub(s: Control) -> void:
	var ms := s as MapScreen
	if ms == null or (hub_view != null and is_instance_valid(hub_view) and ms.is_ancestor_of(hub_view)):
		return
	var split := ms.find_child("MapSplit", true, false) as Control
	if split == null:
		return
	hub_view = View.new()
	hub_view.name = "KnownLandView"
	hub_view.visible = false
	hub_view.call(&"setup", self)
	split.get_parent().add_child(hub_view)
	var turn := func(_slot: int, mode: StringName) -> void:
		var near := mode == MapScreen.ZOOM_LOCAL
		split.visible = not near
		hub_view.call(&"set_text_scale", ms.text_scale)
		hub_view.visible = near
	ms.zoom_mode_changed.connect(turn)
	turn.call(ms.player_slot, ms.get_zoom_mode())


# ------------------------------------------------------------------ what it shows

func slot() -> int:
	return int(lv.get(&"local_slot"))


func knowledge() -> MapKnowledge:
	return MapKnowledge.of(lv)


func now() -> int:
	return ValleyRumours._tick(lv)


## {snap, all, roads, houses, town, me, yaw}: `snap` as the toggles have it, `all` with everything (the counts).
func gather() -> Dictionary:
	var mk := knowledge()
	if mk == null:
		return {}
	var out := {"snap": mk.snapshot(slot(), Plan.filters_of(on, now())), "roads": {}, "houses": [], "town": {}, "me": null, "yaw": 0.0}
	var rds := ValleyRumours.roads(lv)
	for id: String in rds.keys():
		(out["roads"] as Dictionary)[id] = (rds[id] as Dictionary)["pts"]
	var w: Object = lv.get(&"world")
	if w != null:
		for st: Dictionary in (w.get(&"structures") as Dictionary).values():
			var p: Vector3 = st.get("world_pos", Vector3.ZERO)
			var sz: Vector3 = st.get("size_m", Vector3.ZERO)
			(out["houses"] as Array).append(Rect2(p.x - sz.x * 0.5, p.z - sz.z * 0.5, sz.x, sz.z))
		out["town"] = {"words": String(w.get(&"settlement_name")), "at": Vector2.ZERO}
	var actor := lv.get(&"player_actor") as Node3D
	if actor != null and is_instance_valid(actor) and not bool(lv.get(&"_in_dungeon")):
		out["me"] = Vector2(actor.global_position.x, actor.global_position.z)
		out["yaw"] = float(actor.get(&"face_yaw"))
	return out


## Asks the land's picture for the cells seen since; it is painted a little each frame the page is open.
func want_land(fog: Dictionary) -> void:
	var w: Object = lv.get(&"world")
	if w != null and not fog.is_empty():
		sheet.call(&"want", fog["bits"], w.get_instance_id())


func paint_land() -> bool:
	return bool(sheet.call(&"paint", land_colour))


## The mapmaker's wash at (x, z): water, wood, field, rock or bare earth, shaded by the slope. Clear off the world.
func land_colour(x: float, z: float) -> Color:
	var w: ValleyWorld = lv.get(&"world")
	if w == null or not w.world_bounds.has_point(Vector2(x, z)):
		return Color(0, 0, 0, 0)
	var h := w.terrain_y_at(x, z)
	if w.river_edge_at(x, z) < 0.0 or h < w.water_level_at(x, z) - 0.05:
		return Chart.ink_of("land", "water")
	var c := Chart.ink_of("land", "meadow")
	match w.ground_mat_at(x, z):
		Mat.LUSH, Mat.MOSS: c = Chart.ink_of("land", "lush")
		Mat.FOREST: c = Chart.ink_of("land", "wood")
		Mat.DRY, Mat.STUBBLE: c = Chart.ink_of("land", "dry")
		Mat.DIRT, Mat.RUT, Mat.VERGE, Mat.SOIL, Mat.MUD, Mat.YARD: c = Chart.ink_of("land", "earth")
		Mat.COBBLE, Mat.FLAG, Mat.COBBLE_Z, Mat.KERB: c = Chart.ink_of("land", "paved")
		Mat.ROCK, Mat.SCREE, Mat.GRAVEL: c = Chart.ink_of("land", "rock")
		Mat.SAND, Mat.SILT, Mat.WET: c = Chart.ink_of("land", "sand")
	var slope := (h - w.terrain_y_at(x + 4.0, z)) + (h - w.terrain_y_at(x, z + 4.0))
	return c.darkened(clampf(slope * 0.07, 0.0, 0.3)) if slope > 0.0 else c.lightened(clampf(-slope * 0.05, 0.0, 0.2))


# ------------------------------------------------------------------ the player's own marks

## A pin or a note at `m` (metres). Returns its key on the page.
func add_own(kind: String, text: String, m: Vector2) -> String:
	var mk := knowledge()
	var words := text.strip_edges().left(View.OWN_MAX)
	if words == "":
		words = Words.w("screen.known_land.%s_words" % kind)
	var p := Vector3(m.x, 0.0, m.y)
	return "o:%d" % (mk.pin(slot(), p, words, now()) if kind == "pin" else mk.note(slot(), p, words, now()))


func remove_own(id: int) -> bool:
	return knowledge().unpin(slot(), id)
