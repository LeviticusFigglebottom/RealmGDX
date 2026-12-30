class_name GraphicsQuality
extends RefCounted
## RealmGDX Graphics Quality Presets, Automatic Local-Light Optimizer, and Static Mesh Batcher.
##
## Provides four deterministic quality tiers (`LOW`, `MEDIUM`, `HIGH`, `ULTRA`) controlling:
##   - Viewport 3D MSAA & positional shadow atlas resolution
##   - Directional shadow resolution, split mode, and max shadow distance
##   - WorldEnvironment post-processing & GI toggles (SSAO, SDFGI, Glow, Volumetric Fog)
##   - Foliage density scale multiplier (read by foliage & meadow builders)
##   - Automatic `OmniLight3D` / `SpotLight3D` distance fade + shadowed local-light cap
##   - Static mesh batching utility (`merge_static_meshes`) for Phase 4 prop draw-call reduction.
##
## Strictly MULTIPLAYER_READY & headless-safe:
##   - ZERO player singletons, ZERO raw RNG calls, ZERO raw keys.
##   - Guards RenderingServer / DisplayServer calls in headless/dummy rendering so automated
##     headless tests run with zero engine warnings and zero orphan nodes.

enum Preset {
	LOW = 0,
	MEDIUM = 1,
	HIGH = 2,
	ULTRA = 3,
}

const LOW := Preset.LOW
const MEDIUM := Preset.MEDIUM
const HIGH := Preset.HIGH
const ULTRA := Preset.ULTRA

const PRESET_NAMES: Array[String] = ["Low", "Medium", "High", "Ultra"]

## How far a player sees, m: past the far corner of the mountains round the valley (1810 m from the opposite corner of
## it), so their crest is never cut by the end of the view. The ridges are one draw; what stands in the valley ends by
## its own range.
const VIEW_FAR_M := 1900.0
## Cameras that show the world to a player: a preset sets their reach.
const VIEW_GROUP := &"world_lens"
const META_WANTS_SHADOW := &"_gq_wants_shadow"
const META_NO_BATCH := &"no_batch"

static var current_preset: int = Preset.HIGH
## The options a player set by themselves, over the preset's: a PRESETS key -> its value (options_from).
static var overrides: Dictionary = {}
## The 3D picture's scale the choice asks for, and whether GraphicsMeter may lower it while the card is hard pressed.
static var current_scale := 1.0
static var adaptive_on := false

## What each single option can be, by its preference: value -> the PRESETS keys it sets. "preset" sets nothing.
const OPTIONS: Dictionary = {
	"graphics.antialiasing": {"off": {"msaa_3d": Viewport.MSAA_DISABLED}, "2x": {"msaa_3d": Viewport.MSAA_2X}, "4x": {"msaa_3d": Viewport.MSAA_4X}},
	"graphics.shadows": {"low": Preset.LOW, "medium": Preset.MEDIUM, "high": Preset.HIGH, "ultra": Preset.ULTRA},
	"graphics.lamp_shadows": {"off": {"max_shadowed_omnis": 0}, "low": {"max_shadowed_omnis": 2}, "medium": {"max_shadowed_omnis": 4}, "high": {"max_shadowed_omnis": 6}},
	"graphics.contact_shade": {"on": {"ssao_enabled": true}, "off": {"ssao_enabled": false}},
	"graphics.bounce_light": {"on": {"sdfgi_enabled": true}, "off": {"sdfgi_enabled": false}},
	"graphics.glow": {"on": {"glow_enabled": true}, "off": {"glow_enabled": false}},
	"graphics.mist": {"on": {"volumetric_fog_enabled": true}, "off": {"volumetric_fog_enabled": false}},
}
const SHADOW_KEYS := ["shadow_atlas_size", "directional_shadow_size", "directional_shadow_mode", "shadow_max_distance"]
const SCALE_VALUES := {"50": 0.5, "60": 0.6, "75": 0.75, "85": 0.85, "100": 1.0}

const PRESETS: Dictionary = {
	Preset.LOW: {
		"id": Preset.LOW,
		"name": "Low",
		"msaa_3d": Viewport.MSAA_DISABLED,
		"shadow_atlas_size": 1024,
		"directional_shadow_size": 1024,
		"directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		"shadow_max_distance": 70.0,
		"view_distance": VIEW_FAR_M,
		"ssao_enabled": false,
		"sdfgi_enabled": false,
		"glow_enabled": true,              # lit windows, lamps and spells keep their light: the look, at little cost
		"volumetric_fog_enabled": false,
		"foliage_density_scale": 0.35,
		"omni_fade_begin": 14.0,
		"omni_fade_length": 8.0,
		"max_shadowed_omnis": 0,
		"vsync_mode": DisplayServer.VSYNC_ENABLED,
		"max_fps": 0,
	},
	Preset.MEDIUM: {
		"id": Preset.MEDIUM,
		"name": "Medium",
		"msaa_3d": Viewport.MSAA_2X,
		"shadow_atlas_size": 2048,
		"directional_shadow_size": 2048,
		"directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS,
		"shadow_max_distance": 100.0,
		"view_distance": VIEW_FAR_M,
		"ssao_enabled": false,
		"sdfgi_enabled": false,
		"glow_enabled": true,
		"volumetric_fog_enabled": false,
		"foliage_density_scale": 0.65,
		"omni_fade_begin": 18.0,
		"omni_fade_length": 10.0,
		"max_shadowed_omnis": 2,
		"vsync_mode": DisplayServer.VSYNC_ENABLED,
		"max_fps": 0,
	},
	Preset.HIGH: {
		"id": Preset.HIGH,
		"name": "High",
		"msaa_3d": Viewport.MSAA_2X,
		"shadow_atlas_size": 2048,
		"directional_shadow_size": 2048,
		"directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
		"shadow_max_distance": 150.0,
		"view_distance": VIEW_FAR_M,
		"ssao_enabled": true,
		"sdfgi_enabled": false,
		"glow_enabled": true,
		"volumetric_fog_enabled": true,
		"foliage_density_scale": 1.0,
		"omni_fade_begin": 24.0,
		"omni_fade_length": 12.0,
		"max_shadowed_omnis": 4,
		"vsync_mode": DisplayServer.VSYNC_ENABLED,
		"max_fps": 0,
	},
	Preset.ULTRA: {
		"id": Preset.ULTRA,
		"name": "Ultra",
		"msaa_3d": Viewport.MSAA_4X,
		"shadow_atlas_size": 4096,
		"directional_shadow_size": 4096,
		"directional_shadow_mode": DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS,
		"shadow_max_distance": 220.0,
		"view_distance": VIEW_FAR_M,
		"ssao_enabled": true,
		"sdfgi_enabled": true,
		"glow_enabled": true,
		"volumetric_fog_enabled": true,
		"foliage_density_scale": 1.35,
		"omni_fade_begin": 32.0,
		"omni_fade_length": 16.0,
		"max_shadowed_omnis": 6,
		"vsync_mode": DisplayServer.VSYNC_ENABLED,
		"max_fps": 0,
	},
}


static func clamp_preset_id(preset_id: int) -> int:
	return clampi(preset_id, LOW, ULTRA)


static func preset_count() -> int:
	return PRESET_NAMES.size()


## How far a player sees past the preset's own distance while a world needs it: the region's valley is 2.1 km wide
## and its far ring closes 768 m beyond (RegionDesign.view_far_m, 4.2 km corner to corner); cut at 1.9 km, the view from
## high ground ended on the sky's flat green ground. 0 (the region off): the preset's distance alone.
static var region_far_m := 0.0


## The view distance cameras get: the current preset's, or `region_far_m` when that is further.
static func view_far_m() -> float:
	return maxf(float((PRESETS[current_preset] as Dictionary)["view_distance"]), region_far_m)


## Sets `region_far_m` and gives it to every camera of `tree` that sees far (`see_far`).
static func set_region_far(tree: SceneTree, m: float) -> void:
	if m == region_far_m:
		return                   # the region off, as before: nothing is touched
	region_far_m = m
	if tree == null:
		return
	for n: Node in tree.get_nodes_in_group(VIEW_GROUP):
		if n is Camera3D:
			(n as Camera3D).far = view_far_m()


## Gives `cam` the current preset's view distance, and every later one's.
static func see_far(cam: Camera3D) -> void:
	cam.far = view_far_m()
	cam.add_to_group(VIEW_GROUP)


static func preset_name(preset_id: int) -> String:
	return PRESET_NAMES[clamp_preset_id(preset_id)]


static func preset_from_name(name_str: String, fallback: int = HIGH) -> int:
	var needle := name_str.strip_edges().to_lower()
	for i in PRESET_NAMES.size():
		if PRESET_NAMES[i].to_lower() == needle:
			return i
	return clamp_preset_id(fallback)


static func parse_preset(val: Variant, fallback: int = HIGH) -> int:
	if val is int:
		return clamp_preset_id(int(val))
	if val is float:
		return clamp_preset_id(int(roundf(float(val))))
	if val is String or val is StringName:
		var s := String(val).strip_edges().to_lower()
		if s.is_valid_int():
			return clamp_preset_id(int(s))
		return preset_from_name(s, fallback)
	return clamp_preset_id(fallback)


static func get_preset(preset_id: int) -> Dictionary:
	var cid := clamp_preset_id(preset_id)
	return (PRESETS[cid] as Dictionary).duplicate(true)


## `get_preset` with the player's own options over it: what is applied.
static func effective(preset_id: int) -> Dictionary:
	return get_preset(preset_id).merged(overrides, true)


## The PRESETS keys the player's single options set.
static func options_from(prefs: ClientPrefsStore, slot: int) -> Dictionary:
	var out := {}
	for key: String in OPTIONS:
		if not prefs.has_pref(key):
			continue
		var o: Variant = (OPTIONS[key] as Dictionary).get(String(prefs.get_pref(slot, key)))
		if o is Dictionary:
			out.merge(o as Dictionary, true)
		elif o is int:                     # shadows: that preset's shadow rows
			for sk: String in SHADOW_KEYS:
				out[sk] = (PRESETS[int(o)] as Dictionary)[sk]
	if prefs.has_pref("display.vsync"):
		out["vsync_mode"] = DisplayServer.VSYNC_ENABLED if bool(prefs.get_pref(slot, "display.vsync")) else DisplayServer.VSYNC_DISABLED
	if prefs.has_pref("graphics.fps_cap"):
		out["max_fps"] = String(prefs.get_pref(slot, "graphics.fps_cap")).to_int()      # "off" reads as 0, uncapped
	return out


## Everything a player's preferences say about the picture, on `root` and `viewport`: the preset ("auto" = what
## GraphicsAuto found), their single options over it, the resolution scale and the adaptive scale.
static func apply_prefs(prefs: ClientPrefsStore, slot: int, root: Node, viewport: Viewport) -> Dictionary:
	var q := String(prefs.get_pref(slot, "graphics.quality")) if prefs.has_pref("graphics.quality") else "high"
	var pid := HIGH
	var scale := 1.0
	var chosen := _chosen_before(prefs, slot) if q == "auto" else -1
	if chosen >= 0:
		pid = chosen
	elif q == "auto":
		if GraphicsAuto.in_play():
			var rung: Array = GraphicsAuto.rules()["ladder"][int(GraphicsAuto.detect()["rung"])]
			pid = parse_preset(rung[0], HIGH)
			scale = float(rung[1])
	else:
		pid = parse_preset(q, HIGH)
	overrides = options_from(prefs, slot)
	if prefs.has_pref("graphics.render_scale"):
		scale = float(SCALE_VALUES.get(String(prefs.get_pref(slot, "graphics.render_scale")), scale))
	current_scale = scale
	var ad := String(prefs.get_pref(slot, "graphics.adaptive_scale")) if prefs.has_pref("graphics.adaptive_scale") else "off"
	adaptive_on = ad == "on" or (ad == "preset" and pid <= MEDIUM)
	if viewport != null:
		viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 0.999 or adaptive_on else Viewport.SCALING_3D_MODE_BILINEAR
		viewport.scaling_3d_scale = scale
	return apply_to_scene(root, pid, viewport)


## The preset a player chose before there was a preference for it: it was kept as the draw distance (-1: the distance is at
## its default, nothing was chosen). Choosing a quality anew puts the distance back (`forget_chosen_before`). Where nothing
## is detected (a tool, headless) the default distance says what it always said, so pictures and times stay comparable.
static func _chosen_before(prefs: ClientPrefsStore, slot: int) -> int:
	if not prefs.has_pref("display.render_distance"):
		return -1
	var d := int(prefs.get_pref(slot, "display.render_distance"))
	if GraphicsAuto.in_play() and d == int(prefs.get_pref_def("display.render_distance")["default"]):
		return -1
	return LOW if d <= 140 else (MEDIUM if d <= 200 else (ULTRA if d >= 340 else HIGH))


static func forget_chosen_before(prefs: ClientPrefsStore, slot: int, is_host := true) -> void:
	if prefs.has_pref("display.render_distance"):
		prefs.set_pref(slot, "display.render_distance", prefs.get_pref_def("display.render_distance")["default"], true, is_host)


static func get_current_preset_name() -> String:
	return preset_name(current_preset)


## Convenience alias probed dynamically by MainMenu and ValleyPauseMenu.
## Accepts a preset name ("low".."ultra") or enum id, plus optional root Node or Viewport.
static func apply_preset(preset_name_or_id: Variant, root: Node = null, viewport: Viewport = null) -> Dictionary:
	var pid := parse_preset(preset_name_or_id, current_preset)
	current_preset = pid
	var target_root: Node = root
	var target_vp: Viewport = viewport
	if root is Viewport and viewport == null:
		target_vp = root as Viewport
		if target_vp.is_inside_tree() and target_vp.get_tree() != null:
			target_root = target_vp.get_tree().current_scene
		else:
			target_root = target_vp
	if target_root == null and target_vp == null:
		var ml := Engine.get_main_loop()
		if ml is SceneTree:
			var st := ml as SceneTree
			target_root = st.current_scene if st.current_scene != null else st.root
			target_vp = st.root
	return apply_to_scene(target_root, pid, target_vp)


## Convenience alias for tier-name callers ("low", "medium", "high", "ultra").
static func set_quality_tier(tier_name: String, root: Node = null, viewport: Viewport = null) -> Dictionary:
	return apply_preset(tier_name, root, viewport)


static func is_headless_runtime() -> bool:
	return DisplayServer.get_name() == "headless"


## Applies a graphics quality preset cleanly to `root` and `viewport` (when provided or resolvable).
## Returns a deterministic structured summary dictionary plus SHA-256 digest.
static func apply_to_scene(root: Node, preset_id: int, viewport: Viewport = null) -> Dictionary:
	var cid := clamp_preset_id(preset_id)
	current_preset = cid
	var cfg := effective(cid)
	var headless := is_headless_runtime()

	var vp: Viewport = viewport
	if vp == null and root != null and root.is_inside_tree():
		vp = root.get_viewport()

	var viewport_applied := false
	if vp != null and is_instance_valid(vp):
		vp.msaa_3d = int(cfg["msaa_3d"]) as Viewport.MSAA
		vp.positional_shadow_atlas_size = int(cfg["shadow_atlas_size"])
		viewport_applied = true

	if not headless:
		RenderingServer.directional_shadow_atlas_set_size(int(cfg["directional_shadow_size"]), true)
		DisplayServer.window_set_vsync_mode(int(cfg["vsync_mode"]) as DisplayServer.VSyncMode)
		if overrides.has("max_fps"):          # the player's own frame limit; a preset sets none
			Engine.max_fps = int(cfg["max_fps"])

	var dir_lights_updated := 0
	var world_envs_updated := 0
	if root != null:
		var stack: Array[Node] = [root]
		while not stack.is_empty():
			var cur := stack.pop_back() as Node
			if cur is DirectionalLight3D:
				var dl := cur as DirectionalLight3D
				dl.directional_shadow_max_distance = float(cfg["shadow_max_distance"])
				dl.directional_shadow_mode = int(cfg["directional_shadow_mode"]) as DirectionalLight3D.ShadowMode
				dir_lights_updated += 1
			elif cur is Camera3D and cur.is_in_group(VIEW_GROUP):
				(cur as Camera3D).far = maxf(float(cfg["view_distance"]), region_far_m)
			elif cur is WorldEnvironment:
				var we := cur as WorldEnvironment
				if we.environment != null:
					we.environment.ssao_enabled = bool(cfg["ssao_enabled"])
					we.environment.sdfgi_enabled = bool(cfg["sdfgi_enabled"])
					we.environment.glow_enabled = bool(cfg["glow_enabled"])
					# Volumetric fog is a quality the scene opts into, never one the preset invents: Godot's default
					# volume (density 0.05, white albedo) turned on in a scene tuned for exponential fog only buries
					# it in a beige haze (the hamlet, the vault, the inn on High). The scene's own setting, seen the
					# first time a preset touches its environment, is the ceiling; Low and Medium still turn it off.
					var vfog_env := we.environment
					if not vfog_env.has_meta(&"gq_vfog_authored"):
						vfog_env.set_meta(&"gq_vfog_authored", vfog_env.volumetric_fog_enabled)
					vfog_env.volumetric_fog_enabled = bool(cfg["volumetric_fog_enabled"]) and bool(vfog_env.get_meta(&"gq_vfog_authored"))
					world_envs_updated += 1
			var children := cur.get_children()
			for i in range(children.size() - 1, -1, -1):
				stack.append(children[i])

	var lights_summary := optimize_lights(
		root,
		float(cfg["omni_fade_begin"]),
		float(cfg["omni_fade_length"]),
		int(cfg["max_shadowed_omnis"])
	)

	var summary := {
		"preset_id": cid,
		"preset_name": String(cfg["name"]),
		"settings": cfg,
		"viewport_applied": viewport_applied,
		"directional_lights_updated": dir_lights_updated,
		"world_environments_updated": world_envs_updated,
		"foliage_density_scale": float(cfg["foliage_density_scale"]),
		"lights": lights_summary,
	}
	summary["digest"] = RealmRng.hash_variant(summary)
	return summary


## Enforces distance fade on EVERY OmniLight3D and SpotLight3D under `root` and caps concurrent
## shadow-casting local lights to `max_shadowed` deterministically (highest energy * range first).
## Stores original shadow intent in `META_WANTS_SHADOW` so raising presets restores shadows cleanly.
static func optimize_lights(
		root: Node,
		fade_begin: float = 18.0,
		fade_length: float = 10.0,
		max_shadowed: int = 2
) -> Dictionary:
	var eff_begin := maxf(1.0, fade_begin)
	var eff_length := maxf(1.0, fade_length)
	var eff_shadow_fade := maxf(1.0, eff_begin * 0.85)
	var eff_cap := maxi(0, max_shadowed)

	var omni_count := 0
	var spot_count := 0
	var shadowed_before := 0
	var candidates: Array[Dictionary] = []

	if root != null:
		var order_idx := 0
		var stack: Array[Node] = [root]
		while not stack.is_empty():
			var cur := stack.pop_back() as Node
			if cur is OmniLight3D or cur is SpotLight3D:
				var light := cur as Light3D
				if cur is OmniLight3D:
					omni_count += 1
				else:
					spot_count += 1
				if light.shadow_enabled:
					shadowed_before += 1
				if not light.has_meta(META_WANTS_SHADOW):
					light.set_meta(META_WANTS_SHADOW, light.shadow_enabled)

				light.distance_fade_enabled = true
				light.distance_fade_begin = eff_begin
				light.distance_fade_length = eff_length
				light.distance_fade_shadow = eff_shadow_fade

				var wants_shadow := bool(light.get_meta(META_WANTS_SHADOW, false))
				if wants_shadow:
					var lrange := (light as OmniLight3D).omni_range if light is OmniLight3D else (light as SpotLight3D).spot_range
					var score := maxf(0.0, light.light_energy) * maxf(0.1, lrange)
					candidates.append({
						"light": light,
						"score": score,
						"order": order_idx,
					})
				else:
					light.shadow_enabled = false
				order_idx += 1

			var children := cur.get_children()
			for i in range(children.size() - 1, -1, -1):
				stack.append(children[i])

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var sa := float(a["score"])
		var sb := float(b["score"])
		if not is_equal_approx(sa, sb):
			return sa > sb
		return int(a["order"]) < int(b["order"])
	)

	var shadowed_after := 0
	for i in candidates.size():
		var lnode := candidates[i]["light"] as Light3D
		var allow := i < eff_cap
		lnode.shadow_enabled = allow
		if allow:
			shadowed_after += 1

	return {
		"total_local_lights": omni_count + spot_count,
		"omni_count": omni_count,
		"spot_count": spot_count,
		"shadow_candidates": candidates.size(),
		"shadowed_before": shadowed_before,
		"shadowed_after": shadowed_after,
		"max_shadowed": eff_cap,
		"fade_begin": eff_begin,
		"fade_length": eff_length,
	}


## Deterministic static mesh batcher for prop groups (Phase 4 draw-call optimization).
## Merges static MeshInstance3D surfaces under `parent` grouped by material into a single ArrayMesh,
## preserving vertex positions, normals, UVs, UV2s, and vertex colors in `parent`'s local space.
## Source MeshInstance3D nodes without children are cleanly freed (0 orphans); nodes that own
## children (such as StaticBody3D colliders) keep their children intact with `mesh = null`.
static func merge_static_meshes(parent: Node3D, material_cache: Dictionary = {}) -> Dictionary:
	if parent == null:
		return {
			"merged_meshes": 0,
			"merged_surfaces": 0,
			"output_surfaces": 0,
			"draw_calls_saved": 0,
			"batched_node": null,
		}

	var sources: Array[MeshInstance3D] = []
	var rel_xforms: Dictionary = {}
	_collect_batchable_meshes(parent, parent, Transform3D.IDENTITY, sources, rel_xforms)

	if sources.size() < 2:
		return {
			"merged_meshes": 0,
			"merged_surfaces": 0,
			"output_surfaces": 0,
			"draw_calls_saved": 0,
			"batched_node": null,
		}

	var tools_by_key: Dictionary = {}
	var mats_by_key: Dictionary = {}
	var key_order: Array[String] = []
	var merged_surfaces := 0
	var cast_shadow := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var merged_layers := 0

	for mi: MeshInstance3D in sources:
		var mesh := mi.mesh
		var xf: Transform3D = rel_xforms[mi]
		if mi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			cast_shadow = mi.cast_shadow
		merged_layers |= mi.layers
		for s in mesh.get_surface_count():
			if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat := mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.material_override if mi.material_override != null else mesh.surface_get_material(s)
			var mat_key := _material_batch_key(mat, material_cache)
			if not tools_by_key.has(mat_key):
				var st := SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools_by_key[mat_key] = st
				mats_by_key[mat_key] = mat
				key_order.append(mat_key)
			var tool := tools_by_key[mat_key] as SurfaceTool
			tool.append_from(mesh, s, xf)
			merged_surfaces += 1

	if merged_surfaces == 0:
		return {
			"merged_meshes": 0,
			"merged_surfaces": 0,
			"output_surfaces": 0,
			"draw_calls_saved": 0,
			"batched_node": null,
		}

	var combined := ArrayMesh.new()
	var out_idx := 0
	for k: String in key_order:
		var tool := tools_by_key[k] as SurfaceTool
		tool.commit(combined)
		var mat: Material = mats_by_key[k]
		if mat != null:
			combined.surface_set_material(out_idx, mat)
		out_idx += 1

	var batched := MeshInstance3D.new()
	batched.name = "BatchedStaticMesh"
	batched.mesh = combined
	batched.cast_shadow = cast_shadow
	batched.layers = merged_layers if merged_layers != 0 else 1
	batched.set_meta(META_NO_BATCH, true)
	parent.add_child(batched)

	for i in range(sources.size() - 1, -1, -1):
		var mi := sources[i]
		if mi.get_child_count() == 0:
			var p := mi.get_parent()
			if p != null:
				p.remove_child(mi)
			mi.free()
		else:
			mi.mesh = null
			mi.visible = false

	var saved := maxi(0, merged_surfaces - out_idx)
	return {
		"merged_meshes": sources.size(),
		"merged_surfaces": merged_surfaces,
		"output_surfaces": out_idx,
		"draw_calls_saved": saved,
		"batched_node": batched,
	}


static func _collect_batchable_meshes(
		root_parent: Node3D,
		cur: Node,
		accum_xf: Transform3D,
		out_meshes: Array[MeshInstance3D],
		out_xforms: Dictionary
) -> void:
	for ch in cur.get_children():
		if not (ch is Node3D):
			continue
		var n3 := ch as Node3D
		if not n3.visible or bool(n3.get_meta(META_NO_BATCH, false)):
			continue
		# Never merge animated actor rigs or first-person viewmodels
		if n3 is CharacterBody3D or n3 is ViewModel or n3 is VoxelRig:
			continue
		var child_xf := accum_xf * n3.transform
		if n3 is MeshInstance3D:
			var mi := n3 as MeshInstance3D
			if mi.mesh != null and mi.mesh.get_surface_count() > 0 and mi.skin == null:
				out_meshes.append(mi)
				out_xforms[mi] = child_xf
		_collect_batchable_meshes(root_parent, n3, child_xf, out_meshes, out_xforms)


static func _material_batch_key(mat: Material, cache: Dictionary) -> String:
	if mat == null:
		return "null"
	var rid_key := str(mat.get_instance_id())
	if cache.has(rid_key):
		return String(cache[rid_key])
	if mat.resource_path != "":
		var k := "res:" + mat.resource_path
		cache[rid_key] = k
		return k
	var key := "id:" + rid_key
	cache[rid_key] = key
	return key
