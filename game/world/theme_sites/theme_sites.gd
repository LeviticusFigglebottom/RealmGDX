class_name ThemeSites
extends Node3D
## The active theme's own places in the walked world (B5 / M10). Generic: no theme is named in code.
##
## A theme that ships `structures/world_sites.json` (data/themes/<theme>/) gets each listed site built beside the
## valley's landmark `anchor`, on the first clear, level ground found outward from the site's `offset`: one of the
## theme's building types (its `theme.json` structures.types), planned and built by ThemePlannerCore with the
## theme's builder ops (ThemeOpRegistry: the universal ops, the theme's script ops and its data-defined ops,
## `structures.data_ops`). A theme without the file (the default theme today) gets nothing, so its world is
## exactly as before.
##
## A site with "stands_at": <id> has no building of its own: it is a place of the start town (ThemeTown's site of that
## id). "when" (a ThemeLife condition) shows and hides a site as the days go: what the player did changes what stands.
##
## Each site offers its uses (`use`, and more in `uses`) on the interact key (LivingValley.interact_candidates, kind
## "theme_site"), on the shared interaction card:
##   exchange  barter by the theme's `economy/exchange.json` (ThemeSitesLedger.barter: goods for goods at the live
##             Chronicle's relative prices; no currency)
##   work      the work the place's keeper asks: the theme's own (`quests/work.json`, ThemeLife), else the valley's
##             quest board hook (ValleyQuestBoard.accept_from_hook)
##   gather    "gather" {good, count, minutes, per_day, text, line, none}: the hours pass and the goods are carried
##   eat       "eat" {give: {good: n}, text, hint, line, short}: a meal by the fire (hunger, thirst, warmth)
##   sleep     "sleep" {text, line, day}: the night, from dusk; {"dusk", "dusk_line"} to sit until then. With "pay"
##             ([{good: n}, ...]) a night costs the first of these the sleeper carries ("pay_text", {give}: the goods), but
##             for the nights one of the conditions in "free" holds; with nothing to give he may "owe" {text, hint, line, flag}
##             once, and the furs are shut ("shut") until the flag is gone
##   acts      "acts" [{id, when, text, hint, take: [{good: n}, ...], give: {good: n}, short, flags, unflags, line}]: things
##             done here once each time they are offered: a debt settled, a place kept, a wrong. `take`: the first the
##             player can pay; {take} in the text is what that is
##             An act may change the store and wait for it ("store", "when").
##   look      the keeper's words
## An end of the work in hand that is reached here is a button here too (ThemeLife.ends_at).
## The keeper's words: `lines.greet`, or the first row of `says` ([{when, text}]) that holds; with `tales` one a day. What the
## player heard from anybody today is not said again: the document's `again` lines stand in for it ({keeper}).
## `lines.none` (nothing to ask or offer now) and the `lines` of a gathering, a meal or a night (in place of its `line`) may be
## [{when, text}], the first that holds, or a list, one after another. "store_fact": the word the store stands under on this card ("On the racks").
## Every word on the card is the theme's (`lines`, `prompt`, exchange `words`), with neutral fallbacks.
## Per valley; the local slot is the valley's `local_slot`. No RNG beyond the plan seed (derived from the valley seed).

const NODE_NAME := "ThemeSites"
const SITES_DOC := "structures/world_sites.json"
const VOX := 1.0 / 16.0
const REACH_M := 3.0
const SEARCH_STEP_M := 3.0
const SEARCH_RINGS := 14
const LEVEL_TOLERANCE_M := 1.6
const CLEAR_OF_EDGE_M := 1.5

## [{id, type, use, name, keeper, keeper_role, prompt, lines, pos (Vector3 centre on the ground), half (Vector2),
##   build: {ok, voxels_written, live_voxels, op_reports, type_id}, ops_run: [op ids]}]
var sites: Array = []
var host: Node = null
var built := false
var build_report: Dictionary = {}
var last_result: Dictionary = {}
var _ops: ThemeOpRegistry = null
var _card: InteractionCardPresenter = null
var _card_site := ""
var _said: Dictionary = {}         # this opening of the card: a line as written -> what was said instead of it
var _mat: ShaderMaterial = null
var _glow: ShaderMaterial = null
var _light_colour := Color.WHITE   # the theme palette's first `ember` shade (theme data), set in build()


## The valley's ThemeSites node, built on first call. Null when the active theme has no world sites.
static func of(valley: Node) -> ThemeSites:
	var _qt := ValleyLife.QB()
	var _qr: ThemeSites = of_q105(valley)
	ValleyLife.QE("theme_sites.of", _qt)
	return _qr


static func of_q105(valley: Node) -> ThemeSites:
	if valley == null:
		return null
	var n := valley.get_node_or_null(NODE_NAME)
	if n is ThemeSites:
		return n as ThemeSites
	if site_specs().is_empty():
		return null
	var v := ThemeSites.new()
	v.name = NODE_NAME
	v.host = valley
	valley.add_child(v)
	v.build()
	return v


## The active theme's site list ([] when it ships none).
static func site_specs() -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = site_specs_q105()
	ValleyLife.QE("theme_sites.site_specs", _qt)
	return _qr


static func site_specs_q105() -> Array:
	if not ThemeSitesLedger.theme_ships(SITES_DOC):
		return []
	var doc := ThemeData.table(SITES_DOC)
	var arr: Variant = doc.get("sites", [])
	return arr if arr is Array else []


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q105()
	ValleyLife.QE("theme_sites._exit_tree", _qt)


func _exit_tree_q105() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _session() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _session_q105()
	ValleyLife.QE("theme_sites._session", _qt)
	return _qr


func _session_q105() -> Object:
	return host.get(&"session") as Object if host != null and is_instance_valid(host) else null


func _world() -> Object:
	var _qt := ValleyLife.QB()
	var _qr: Object = _world_q105()
	ValleyLife.QE("theme_sites._world", _qt)
	return _qr


func _world_q105() -> Object:
	var w: Variant = host.get(&"world") if host != null and is_instance_valid(host) else null
	return w as Object if w is Object and is_instance_valid(w) else null


func local_slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = local_slot_q105()
	ValleyLife.QE("theme_sites.local_slot", _qt)
	return _qr


func local_slot_q105() -> int:
	return int(host.get(&"local_slot")) if host != null and is_instance_valid(host) and host.get(&"local_slot") != null else 0


func ledger() -> ThemeSitesLedger:
	var _qt := ValleyLife.QB()
	var _qr: ThemeSitesLedger = ledger_q105()
	ValleyLife.QE("theme_sites.ledger", _qt)
	return _qr


func ledger_q105() -> ThemeSitesLedger:
	var s := _session()
	return ThemeSitesLedger.of(s) if s != null else null


# ------------------------------------------------------------------ build

## Plans and builds every site of the active theme. Returns {ok, built, sites, errors}.
func build() -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = build_q105()
	ValleyLife.QE("theme_sites.build", _qt)
	return _qr


func build_q105() -> Dictionary:
	sites.clear()
	var errors: Array[String] = []
	var pk := ThemeSitesLedger.load_active_pack()
	if pk.is_empty():
		build_report = {"ok": false, "built": 0, "errors": ["the active theme has no theme.json"]}
		return build_report
	var ember: Variant = (((pk.get("palettes", {}) as Dictionary).get("groups", {}) as Dictionary).get("ember", {}) as Dictionary).get("hex", [])
	if ember is Array and not (ember as Array).is_empty():
		_light_colour = Color.html(String((ember as Array)[0]))
	_ops = ThemeOpRegistry.new()
	var mod := _ops.register_pack_module(pk)
	if not bool(mod.get("ok", false)):
		errors.append(String(mod.get("error", "ops module")))
	var doc := ThemeData.table(SITES_DOC)
	var w := _world()
	var land: Object = w.get(&"landscape") as Object if w != null and w.get(&"landscape") is Object else null
	var anchor := _anchor_pos(land, String(doc.get("anchor", "")))
	var seed_base := int(host.get(&"world_seed")) if host != null and host.get(&"world_seed") != null else 1
	var visuals := _visuals_on()
	var taken: Array[Rect2] = []
	var idx := 0
	for spec_v: Variant in site_specs():
		idx += 1
		if not (spec_v is Dictionary):
			continue
		var spec: Dictionary = spec_v
		if spec.has("stands_at"):
			var at_site := _town_site(land, String(spec["stands_at"]))
			if at_site.is_empty():
				errors.append("%s: no site '%s' in the town" % [String(spec.get("id", "?")), String(spec["stands_at"])])
				continue
			sites.append(at_site.merged({"id": String(spec.get("id", "")), "type": String(at_site["type"]), "use": String(spec.get("use", "look")),
				"name": String(spec.get("name", "")), "keeper": String(spec.get("keeper", "")), "keeper_role": String(spec.get("keeper_role", "")),
				"prompt": String(spec.get("prompt", "")), "lines": spec.get("lines", {}), "spec": spec, "ops_run": [],
				"build": {"ok": true, "type_id": String(at_site["type"]), "voxels_written": 1, "live_voxels": 1, "op_reports": []}}, true))
			continue
		var fac_a: Array = spec.get("facing", [0, 0, 1])
		var facing := Vector3i(int(fac_a[0]), int(fac_a[1]), int(fac_a[2])) if fac_a.size() == 3 else Vector3i(0, 0, 1)
		var plan := ThemePlannerCore.plan_building(pk, String(spec.get("type", "")), (seed_base * 7919 + idx * 104729) & 0x7fffffff, facing, String(spec.get("id", "")))
		if not bool(plan.get("ok", false)):
			errors.append("%s: %s" % [String(spec.get("id", "?")), String(plan.get("error", "plan"))])
			continue
		var rl: Vector3i = plan["rotated_lot_size"]
		var half := Vector2(rl.x, rl.z) * VOX * 0.5
		var off_a: Array = spec.get("offset", [0.0, 0.0])
		var want := Vector2(anchor.x + float(off_a[0]), anchor.z + float(off_a[1]))
		var at := _find_clear(land, want, half, taken)
		if not spec.has("when"):       # places that take turns (a full rack for a bare one) share their ground
			taken.append(Rect2(at - half - Vector2.ONE, half * 2.0 + Vector2.ONE * 2.0))
		var gy := _ground(at.x, at.y)
		var b := ThemePlannerCore.build_structure_in_volume(null, plan, pk, _ops, Vector3i.ZERO)
		if not bool(b.get("ok", false)):
			errors.append("%s: %s (%s)" % [String(spec.get("id", "?")), String(b.get("error", "build")), String(b.get("failed_op", ""))])
			continue
		var ops_run: Array = []
		for rep: Dictionary in b.get("op_reports", []):
			ops_run.append(String(rep.get("op_id", "")))
		var origin := Vector3(at.x - half.x, gy - float(int(plan["ground_y"]) + 1) * VOX, at.y - half.y)
		var rec := {
			"id": String(spec.get("id", "")), "type": String(plan["type_id"]), "use": String(spec.get("use", "look")),
			"name": String(plan.get("display_name", spec.get("type", ""))), "keeper": String(spec.get("keeper", "")),
			"keeper_role": String(spec.get("keeper_role", "")), "prompt": String(spec.get("prompt", "")),
			"lines": (spec.get("lines", {}) as Dictionary).duplicate(true) if spec.get("lines") is Dictionary else {},
			"pos": Vector3(at.x, gy, at.y), "half": half, "origin": origin,
			"build": {"ok": true, "type_id": String(b["type_id"]), "voxels_written": int(b["voxels_written"]),
				"live_voxels": int(b["live_voxels"]), "voxel_hash": String(b.get("voxel_hash", "")), "op_reports": (b["op_reports"] as Array).duplicate(true)},
			"ops_run": ops_run, "spec": spec,
		}
		sites.append(rec)
		if visuals:
			_add_meshes(rec, b)
	built = true
	sync_shown(true)
	build_report = {"ok": errors.is_empty() and not sites.is_empty(), "built": sites.size(), "errors": errors}
	return build_report


## A site of the start town as a place here: {type, pos, half, origin}.
func _town_site(land: Object, site_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _town_site_q105(land, site_id)
	ValleyLife.QE("theme_sites._town_site", _qt)
	return _qr


func _town_site_q105(land: Object, site_id: String) -> Dictionary:
	var plan: Variant = land.get(&"site_plan") if land != null else null
	if not (plan is Object):
		return {}
	for st: Dictionary in (plan as Object).get(&"sites"):
		if String(st.get("id", "")) != site_id:
			continue
		var p: Vector2 = st["pos"]
		var rec: Variant = st.get("rec")
		var half := Vector2(float(rec[0]), float(rec[1])) if rec is Array else Vector2(1.0, 1.0)
		if (int(st.get("rot", 0)) & 1) == 1:
			half = Vector2(half.y, half.x)
		var ty := String((ThemeTown.row_for(st)).get("type", String(st.get("type", ""))))
		return {"type": ty, "pos": Vector3(p.x, _ground(p.x, p.y), p.y), "half": half, "origin": Vector3(p.x, _ground(p.x, p.y), p.y)}
	return {}


## Whether `s` stands now for the local slot (its `when`).
func shown(s: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = shown_q105(s)
	ValleyLife.QE("theme_sites.shown", _qt)
	return _qr


func shown_q105(s: Dictionary) -> bool:
	return ThemeLife.holds(_session(), local_slot(), (s.get("spec", {}) as Dictionary).get("when"))


## Shows and hides the sites whose `when` changed: the building, its light and its walls.
func sync_shown(first := false) -> void:
	var _qt := ValleyLife.QB()
	sync_shown_q105(first)
	ValleyLife.QE("theme_sites.sync_shown", _qt)


func sync_shown_q105(first := false) -> void:
	for s: Dictionary in sites:
		if not (s.get("spec", {}) as Dictionary).has("when") and not first:
			continue
		var on := shown(s)
		if not first and bool(s.get("on", true)) == on:
			continue
		s["on"] = on
		var n := get_node_or_null("Site_%s" % String(s["id"])) as Node3D
		if n != null:
			n.visible = on
			var body := n.get_node_or_null("Collision") as StaticBody3D
			if body != null:
				body.collision_layer = 1 if on else 0
	_sync_people()


## People whose row has a `when` (the theme's residents, overrides/ai/belorgard_residents.json) are here only while it
## holds.
func _sync_people() -> void:
	var _qt := ValleyLife.QB()
	_sync_people_q105()
	ValleyLife.QE("theme_sites._sync_people", _qt)


func _sync_people_q105() -> void:
	var ai: Variant = host.get(&"ai_director") if host != null else null
	var tb: Variant = (ai as Object).get(&"table") if ai is Object and is_instance_valid(ai) else null
	if not (tb is ResidentScheduleTable):
		return
	for p: Dictionary in (tb as ResidentScheduleTable).people:
		if not (p.get("when") is Dictionary):
			continue
		if ThemeLife.holds(_session(), local_slot(), p["when"]):
			(tb as ResidentScheduleTable).hidden.erase(String(p["key"]))
		else:
			(tb as ResidentScheduleTable).hidden[String(p["key"])] = true


func _process(_dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q105(_dt)
	ValleyLife.QE("theme_sites._process", _qt)


func _process_q105(_dt: float) -> void:
	if not built or Engine.get_process_frames() % 30 != 0:
		return
	_turn()
	sync_shown()
	ThemeLife.sync_objective(_session(), local_slot())


## The mornings that came since the last look (ThemeLife.turn), and what they brought, told.
func _turn() -> void:
	var _qt := ValleyLife.QB()
	_turn_q105()
	ValleyLife.QE("theme_sites._turn", _qt)


func _turn_q105() -> void:
	for t: String in ThemeLife.turn(_session(), local_slot()):
		_toast(t)


func _visuals_on() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _visuals_on_q105()
	ValleyLife.QE("theme_sites._visuals_on", _qt)
	return _qr


func _visuals_on_q105() -> bool:
	var w := _world()
	if w != null and w.get(&"build_visuals_enabled") != null:
		return bool(w.get(&"build_visuals_enabled"))
	return true


func _anchor_pos(land: Object, anchor_id: String) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _anchor_pos_q105(land, anchor_id)
	ValleyLife.QE("theme_sites._anchor_pos", _qt)
	return _qr


func _anchor_pos_q105(land: Object, anchor_id: String) -> Vector3:
	if land != null:
		var lm: Variant = land.get(&"landmarks")
		if lm is Dictionary and (lm as Dictionary).get(anchor_id) is Vector3:
			return (lm as Dictionary)[anchor_id]
	return Vector3.ZERO


func _ground(x: float, z: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _ground_q105(x, z)
	ValleyLife.QE("theme_sites._ground", _qt)
	return _qr


func _ground_q105(x: float, z: float) -> float:
	var w := _world()
	if w != null and w.has_method(&"ground_y_at"):
		return float(w.call(&"ground_y_at", x, z))
	return 0.0


## The first spot from `want` outward (rings of SEARCH_STEP_M) whose footprint is clear of the valley's buildings,
## of the sites already placed, and level within LEVEL_TOLERANCE_M. `want` itself when nothing better is found.
func _find_clear(land: Object, want: Vector2, half: Vector2, taken: Array[Rect2]) -> Vector2:
	var _qt := ValleyLife.QB()
	var _qr: Vector2 = _find_clear_q105(land, want, half, taken)
	ValleyLife.QE("theme_sites._find_clear", _qt)
	return _qr


func _find_clear_q105(land: Object, want: Vector2, half: Vector2, taken: Array[Rect2]) -> Vector2:
	for ring in SEARCH_RINGS:
		var n := maxi(1, ring * 8)
		for k in n:
			var ang := TAU * float(k) / float(n)
			var p := want + Vector2(cos(ang), sin(ang)) * float(ring) * SEARCH_STEP_M
			if _spot_ok(land, p, half, taken):
				return p
	return want


func _spot_ok(land: Object, p: Vector2, half: Vector2, taken: Array[Rect2]) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _spot_ok_q105(land, p, half, taken)
	ValleyLife.QE("theme_sites._spot_ok", _qt)
	return _qr


func _spot_ok_q105(land: Object, p: Vector2, half: Vector2, taken: Array[Rect2]) -> bool:
	var box := Rect2(p - half, half * 2.0)
	for r: Rect2 in taken:
		if r.intersects(box):
			return false
	var pts := [p, p + half, p - half, p + Vector2(half.x, -half.y), p + Vector2(-half.x, half.y)]
	var lo := INF
	var hi := -INF
	for q: Vector2 in pts:
		if land != null and land.has_method(&"_is_building_clear") and not bool(land.call(&"_is_building_clear", q.x, q.y)):
			return false
		# Off the roads and out of the water (edge distances: negative inside), a step clear of each.
		if land != null and land.has_method(&"_query_road_info") and (land.call(&"_query_road_info", q.x, q.y) as Vector2).x < CLEAR_OF_EDGE_M:
			return false
		if land != null and land.has_method(&"_query_river_info") and (land.call(&"_query_river_info", q.x, q.y) as Vector2).x < CLEAR_OF_EDGE_M:
			return false
		if land is ValleyLandscapeBuilder and _ground(q.x, q.y) < ValleyLandscapeBuilder.WATER_LEVEL + 0.5:
			return false
		var y := _ground(q.x, q.y)
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo <= LEVEL_TOLERANCE_M


func _add_meshes(rec: Dictionary, b: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_add_meshes_q105(rec, b)
	ValleyLife.QE("theme_sites._add_meshes", _qt)


func _add_meshes_q105(rec: Dictionary, b: Dictionary) -> void:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/voxel.gdshader")
		_mat.set_shader_parameter(&"conditions", 0.0)
		_mat.set_shader_parameter(&"sway_scale", 0.0)
		_glow = ShaderMaterial.new()
		_glow.shader = load("res://shaders/voxel_glow.gdshader")
	var vol: VoxelVolume = b["volume"]
	var sz := vol.get_size()
	vol.bake_sky()
	var root := Node3D.new()
	root.name = "Site_%s" % String(rec["id"])
	root.position = rec["origin"]
	add_child(root)
	var body := StaticBody3D.new()
	body.name = "Collision"
	root.add_child(body)
	var step := 64
	for z in range(0, sz.z, step):
		for x in range(0, sz.x, step):
			var m := vol.build_mesh(Vector2i(x, z), Vector2i(mini(x + step, sz.x), mini(z + step, sz.z)), VOX, Vector3.ZERO)
			if m == null or m.get_surface_count() == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = m
			for i in m.get_surface_count():
				mi.set_surface_override_material(i, _glow if m.surface_get_name(i) == "glow" else _mat)
			root.add_child(mi)
			var shape := m.create_trimesh_shape()
			if shape != null:
				var cs := CollisionShape3D.new()
				cs.shape = shape
				body.add_child(cs)
	for ld: Dictionary in (b.get("lights", []) as Array).slice(0, 4):
		var l := OmniLight3D.new()
		l.position = (ld["pos"] as Vector3) * VOX
		l.light_color = _light_colour
		l.light_energy = float(ld.get("energy", 1.6))
		l.omni_range = float(ld.get("range", 6.0))
		root.add_child(l)


# ------------------------------------------------------------------ the interact key

func site(site_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = site_q105(site_id)
	ValleyLife.QE("theme_sites.site", _qt)
	return _qr


func site_q105(site_id: String) -> Dictionary:
	for s: Dictionary in sites:
		if String(s["id"]) == site_id:
			return s
	return {}


## InteractPick candidates for the sites within reach of `pos` (LivingValley.interact_candidates).
func interact_candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q105(pos)
	ValleyLife.QE("theme_sites.interact_candidates", _qt)
	return _qr


func interact_candidates_q105(pos: Vector3) -> Array:
	var out: Array = []
	for s: Dictionary in sites:
		if not bool(s.get("on", true)):
			continue
		var c: Vector3 = s["pos"]
		var half: Vector2 = s["half"]
		var spec: Dictionary = s.get("spec", {})
		if spec.get("spot") is Array:
			# Where the keeper is, not the whole footprint: a place with people in it leaves the key to them.
			var at := spot_of(s)
			if Vector2(pos.x - at.x, pos.z - at.z).length() <= float(spec.get("reach", REACH_M)):
				out.append({"id": "theme_site:" + String(s["id"]), "kind": "theme_site", "ref": String(s["id"]),
					"pos": Vector3(at.x, pos.y, at.z), "reach": INF, "fixed": true})
			continue
		var dx := maxf(0.0, absf(pos.x - c.x) - half.x)
		var dz := maxf(0.0, absf(pos.z - c.z) - half.y)
		if Vector2(dx, dz).length() <= REACH_M:
			out.append({"id": "theme_site:" + String(s["id"]), "kind": "theme_site", "ref": String(s["id"]),
				"pos": Vector3(c.x, pos.y, c.z), "reach": INF, "fixed": true})
	return out


## Whether the resident `key` keeps a place that stands now (`person`): the place's card is how one talks to them.
func keeps(key: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = keeps_q105(key)
	ValleyLife.QE("theme_sites.keeps", _qt)
	return _qr


func keeps_q105(key: String) -> bool:
	for s: Dictionary in sites:
		if bool(s.get("on", true)) and String((s.get("spec", {}) as Dictionary).get("person", "")) == key:
			return true
	return false


## The place at site `s` where its keeper is found (`spot`, metres from the centre), on the ground.
func spot_of(s: Dictionary) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = spot_of_q105(s)
	ValleyLife.QE("theme_sites.spot_of", _qt)
	return _qr


func spot_of_q105(s: Dictionary) -> Vector3:
	var c: Vector3 = s["pos"]
	var sp: Variant = (s.get("spec", {}) as Dictionary).get("spot")
	if not (sp is Array):
		return c
	return Vector3(c.x + float(sp[0]), _ground(c.x + float(sp[0]), c.z + float(sp[1])), c.z + float(sp[1]))


func _words(s: Dictionary, key: String, fallback: String) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _words_q105(s, key, fallback)
	ValleyLife.QE("theme_sites._words", _qt)
	return _qr


func _words_q105(s: Dictionary, key: String, fallback: String) -> String:
	var t := String((s.get("lines", {}) as Dictionary).get(key, fallback))
	return t.replace("{keeper}", String(s.get("keeper", "")))


## The prompt the HUD shows for a candidate of kind "theme_site".
func prompt_for(t: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = prompt_for_q105(t)
	ValleyLife.QE("theme_sites.prompt_for", _qt)
	return _qr


func prompt_for_q105(t: Dictionary) -> String:
	var s := site(String(t.get("ref", "")))
	if s.is_empty():
		return ""
	var p := String(s.get("prompt", ""))
	for row: Variant in (s.get("spec", {}) as Dictionary).get("prompts", []):
		if ThemeLife.holds(_session(), local_slot(), (row as Dictionary).get("when")):
			p = String((row as Dictionary).get("text", p))
			break
	p = p.replace("{keeper}", String(s.get("keeper", "")))
	return "[@interact] %s" % (p if p != "" else String(s.get("name", "")))


## The interact key at site `site_id`: opens its card. True when it did.
func interact(site_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q105(site_id)
	ValleyLife.QE("theme_sites.interact", _qt)
	return _qr


func interact_q105(site_id: String) -> bool:
	var s := site(site_id)
	if s.is_empty():
		return false
	_card_site = site_id
	_said.clear()
	ThemeLife.mark(_session(), local_slot(), "met:" + site_id)
	_ensure_card()
	_card.present(card_spec(site_id))
	return true


func _uses(s: Dictionary) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _uses_q105(s)
	ValleyLife.QE("theme_sites._uses", _qt)
	return _qr


func _uses_q105(s: Dictionary) -> Array:
	var out: Array = [String(s.get("use", ""))]
	for x: Variant in (s.get("spec", {}) as Dictionary).get("uses", []):
		if not out.has(String(x)):
			out.append(String(x))
	return out


## `text` as said on this opening of the card: once a day; heard before today, `instead` (a list) gives other words, or none.
func _once(text: String, instead: Array) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _once_q105(text, instead)
	ValleyLife.QE("theme_sites._once", _qt)
	return _qr


func _once_q105(text: String, instead: Array) -> String:
	if text == "" or _said.has(text):
		return String(_said.get(text, ""))
	var ses := _session()
	var out := text
	if ThemeLife.heard(ses, local_slot(), text):
		out = ThemeLife.unheard(ses, local_slot(), instead, absi(_card_site.hash()) + ThemeLife.mornings(0, ThemeLife.now(ses)))
	ThemeLife.hear(ses, local_slot(), out)
	_said[text] = out
	return out


## A text of the theme's that may be written as one text, a list (the `n`-th), or [{when, text}] (the first that holds).
func _text_of(v: Variant, n := 0) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _text_of_q105(v, n)
	ValleyLife.QE("theme_sites._text_of", _qt)
	return _qr


func _text_of_q105(v: Variant, n := 0) -> String:
	if not (v is Array):
		return String(v)
	var all: Array = v
	if all.is_empty():
		return ""
	if not (all[0] is Dictionary):
		return String(all[posmod(n, all.size())])
	for row: Dictionary in all:
		if ThemeLife.holds(_session(), local_slot(), row.get("when")):
			return String(row.get("text", ""))
	return ""


## The keeper has nothing to ask for or to offer now.
func _none(s: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _none_q105(s)
	ValleyLife.QE("theme_sites._none", _qt)
	return _qr


func _none_q105(s: Dictionary) -> String:
	return _once(_text_of((s.get("lines", {}) as Dictionary).get("none", "")).replace("{keeper}", String(s.get("keeper", ""))), [])


## What the keeper says now.
func _greeting(s: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _greeting_q105(s)
	ValleyLife.QE("theme_sites._greeting", _qt)
	return _qr


func _greeting_q105(s: Dictionary) -> String:
	var spec: Dictionary = s.get("spec", {})
	var ses := _session()
	var slot := local_slot()
	var out := _words(s, "greet", "")
	for row: Variant in spec.get("says", []):
		if ThemeLife.holds(ses, slot, (row as Dictionary).get("when")):
			out = String((row as Dictionary).get("text", ""))
			break
	var tales: Array = spec.get("tales", [])
	if not tales.is_empty():
		out += "\n" + String(tales[posmod(ThemeLife.mornings(0, ThemeLife.now(ses)), tales.size())])
	out = ThemeLife.fill(ses, slot, out).replace("{keeper}", String(s.get("keeper", ""))).strip_edges()
	if String(s.get("keeper", "")) == "":
		return out                          # what a place looks like is told each time
	var again: Array = ThemeData.table(SITES_DOC).get("again", [])
	return _once(out, again.map(func(a: Variant) -> String: return String(a).replace("{keeper}", String(s.get("keeper", "")))))


## The card for `site_id` as it stands now (title, body, facts, choices).
func card_spec(site_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = card_spec_q105(site_id)
	ValleyLife.QE("theme_sites.card_spec", _qt)
	return _qr


func card_spec_q105(site_id: String) -> Dictionary:
	var s := site(site_id)
	var spec: Dictionary = s.get("spec", {})
	var ses := _session()
	var slot := local_slot()
	var body := _greeting(s)
	var title := String(s.get("name", ""))
	var choices: Array = []
	var facts: Array = []
	var uses := _uses(s)
	var l := ledger()
	var goods_seen := false
	# What the player came for first: an end of the work in hand, then the work asked for here.
	for e: Dictionary in ThemeLife.ends_at(ses, slot, site_id):
		var short := false
		for g: Variant in (e.get("take", {}) as Dictionary):
			short = short or l == null or l.carried(slot, String(g)) + 0.001 < float(e["take"][g])
		choices.append({"id": "end:" + String(e["id"]), "text": String(e.get("text", "")), "enabled": not short,
			"hint": String(e.get("short", "")) if short else String(e.get("hint", ""))})
		goods_seen = true
	if uses.has("work"):
		var w := ThemeLife.asked_at(ses, slot, site_id)
		if not w.is_empty():
			body = ThemeLife.fill(ses, slot, (body + "\n" + String(w.get("ask", ""))).strip_edges().replace("{keeper}", String(s.get("keeper", ""))))
			choices.append({"id": "take:" + String(w["id"]), "text": String(w.get("accept", w.get("title", ""))), "enabled": true, "hint": String(w.get("title", ""))})
		elif ThemeLife.works().is_empty():
			var board: Variant = ses.get(&"quest_board") if ses != null else null
			var n: Dictionary = board.call(&"hook_quest", slot, 0, String(s.get("keeper", "")), 0) if board is Object else {}
			if not n.is_empty():
				choices.append({"id": "work", "text": "%s (%s)" % [String(n.get("title", "")), String(n.get("clock", ""))], "enabled": true,
					"hint": String(n.get("offer", "")) if String(n.get("offer", "")) != "" else String(n.get("objective", ""))})
			else:
				body += "\n" + _none(s)
	if uses.has("gather"):
		var gt: Dictionary = spec.get("gather", {})
		var left := ThemeLife.left_today(ses, slot, site_id, _per_day(gt))
		choices.append({"id": "gather", "text": String(gt.get("text", "")), "enabled": left > 0, "hint": _text_of(gt.get("none", "")) if left <= 0 else _text_of(gt.get("hint", ""))})
		goods_seen = true
	if uses.has("eat"):
		var ea: Dictionary = spec.get("eat", {})
		choices.append({"id": "eat", "text": String(ea.get("text", "")), "enabled": _has_goods(ea.get("give", {})),
			"hint": String(ea.get("hint", "")) if _has_goods(ea.get("give", {})) else String(ea.get("short", ""))})
		goods_seen = true
	for a: Dictionary in spec.get("acts", []) if uses.has("acts") else []:
		if not ThemeLife.holds(ses, slot, a.get("when")):
			continue
		var price := ThemeLife.can_pay(ses, slot, a.get("take"))
		var can := not a.has("take") or not price.is_empty()
		var asked: Dictionary = price if can else ((a["take"] as Array)[0] as Dictionary)
		choices.append({"id": "act:" + String(a["id"]), "text": String(a.get("text", "")).replace("{take}", ThemeLife.goods_words(ses, asked)),
			"enabled": can, "hint": String(a.get("hint", "")) if can else String(a.get("short", ""))})
		goods_seen = goods_seen or a.has("take") or a.has("give")
	if uses.has("sleep"):
		var sl: Dictionary = spec.get("sleep", {})
		if ValleyOrientation.may_sleep(host):
			choices.append(_bed_row(sl).merged({"id": "sleep"}))
		else:
			choices.append({"id": "sleep", "text": String(sl.get("text", "")), "enabled": false, "hint": String(sl.get("day", ""))})
			choices.append({"id": "dusk", "text": String(sl.get("dusk", "")), "enabled": true, "hint": ""})
	if uses.has("exchange"):
		var ex := ThemeSitesLedger.exchange_rule()
		var words: Dictionary = ex.get("words", {})
		title = String(words.get("card_title", title))
		goods_seen = true
		var offers: Array = ex.get("offers", [])
		var shut: Dictionary = ex.get("closed", {})             # {when, text}: nobody trades with the player while it holds
		if not shut.is_empty() and ThemeLife.holds(ses, slot, shut.get("when")):
			body = String(shut.get("text", "")).replace("{keeper}", String(s.get("keeper", "")))
			offers = []
		for i in offers.size():
			if l == null or not ThemeLife.holds(ses, slot, (offers[i] as Dictionary).get("when")):
				continue
			var q := l.quote_offer(_settlement_id(), i)
			if not bool(q.get("ok", false)):
				continue
			var hint := String((offers[i] as Dictionary).get("text", words.get("trade_hint", "{give} for {take}")))
			hint = hint.replace("{give}", l.good_count_words(l.good_index(String(q.give_id)), float(q.give_qty))) \
				.replace("{take}", l.good_count_words(l.good_index(String(q.take_id)), float(q.take_qty)))
			var enough := l.carried(slot, String(q.give_id)) >= float(q.give_qty) - 0.0001
			choices.append({"id": "barter:%d" % i, "text": hint, "enabled": enough, "hint": "" if enough else _words(s, "short", "")})
	if uses.has("work") and choices.is_empty() and not ThemeLife.works().is_empty():
		body = (body + "\n" + _none(s)).strip_edges()      # last: a card with something to do on it does not say there is nothing
	if spec.has("store_fact"):
		facts.append({"k": String(spec["store_fact"]), "v": ThemeLife.store_words(ses, slot)})
	if goods_seen and l != null:
		var xw: Dictionary = ThemeSitesLedger.exchange_rule().get("words", {})
		var have: Array = []
		for g: Dictionary in l.carried_list(slot):
			have.append(l.good_count_words(l.good_index(String(g.id)), float(g.qty)))
		facts.append({"k": String(xw.get("you_carry", "")), "v": ", ".join(PackedStringArray(have)) if not have.is_empty() else String(xw.get("nothing", ""))})
	return {"title": title, "subtitle": String(s.get("keeper", "")), "body": body.strip_edges(), "facts": facts, "choices": choices, "show_hints": true}


## The row for the night: {text, enabled, hint, pay: what it costs, owe: slept on trust}.
func _bed_row(sl: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _bed_row_q105(sl)
	ValleyLife.QE("theme_sites._bed_row", _qt)
	return _qr


func _bed_row_q105(sl: Dictionary) -> Dictionary:
	var ses := _session()
	var slot := local_slot()
	var row := {"text": String(sl.get("text", "")), "enabled": true, "hint": String(sl.get("hint", "")), "pay": {}, "owe": false}
	var free: Array = sl.get("free", [])
	if not sl.has("pay") or free.any(func(c: Variant) -> bool: return ThemeLife.holds(ses, slot, c)):
		return row
	var owe: Dictionary = sl.get("owe", {})
	if not owe.is_empty() and ThemeLife.has(ses, slot, String(owe.get("flag", ""))):
		return row.merged({"enabled": false, "hint": String(sl.get("shut", ""))}, true)
	var price := ThemeLife.can_pay(ses, slot, sl["pay"])
	if not price.is_empty():
		return row.merged({"text": String(sl.get("pay_text", row.text)).replace("{give}", ThemeLife.goods_words(ses, price)),
			"hint": String(sl.get("pay_hint", "")), "pay": price}, true)
	if owe.is_empty():
		return row.merged({"enabled": false, "hint": String(sl.get("shut", ""))}, true)
	return row.merged({"text": String(owe.get("text", row.text)), "hint": String(owe.get("hint", "")), "owe": true}, true)


func _has_goods(give: Variant) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _has_goods_q105(give)
	ValleyLife.QE("theme_sites._has_goods", _qt)
	return _qr


func _has_goods_q105(give: Variant) -> bool:
	var l := ledger()
	if not (give is Dictionary) or l == null:
		return give is Dictionary and (give as Dictionary).is_empty()
	for g: Variant in (give as Dictionary):
		if l.carried(local_slot(), String(g)) + 0.001 < float(give[g]):
			return false
	return true


## A choice on the card (the player's button): barter:<i>, work, take:<work>, end:<end>, gather, eat, sleep, dusk.
func choose(id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = choose_q105(id)
	ValleyLife.QE("theme_sites.choose", _qt)
	return _qr


func choose_q105(id: String) -> Dictionary:
	var s := site(_card_site)
	var res := {"ok": false, "error": "no card"}
	if s.is_empty():
		last_result = res
		return res
	var slot := local_slot()
	var ses := _session()
	var spec: Dictionary = s.get("spec", {})
	var l := ledger()
	var close := false
	if id.begins_with("barter:"):
		res = l.barter(slot, _settlement_id(), id.substr(7).to_int(), ThemeLife.now(ses)) if l != null else res
		if bool(res.get("ok", false)):
			ThemeLife.mark(ses, slot, "traded")
		_toast(_words(s, "done" if bool(res.get("ok", false)) else "short", ""))
	elif id == "work":
		var board: Variant = ses.get(&"quest_board")
		res = board.call(&"accept_from_hook", slot, 0, String(s.get("keeper", "")), 0) if board is Object else res
		if bool(res.get("ok", false)):
			_toast(_words(s, "taken", ""))
	elif id.begins_with("take:"):
		res = ThemeLife.take(ses, slot, id.substr(5), String(s.get("keeper", "")))
		if bool(res.get("ok", false)):
			_toast(String(ThemeLife.work(id.substr(5)).get("taken", _words(s, "taken", ""))).replace("{keeper}", String(s.get("keeper", ""))))
			close = true
	elif id.begins_with("end:"):
		res = ThemeLife.finish(ses, slot, id.substr(4))
		_toast(String(res.get("line", _words(s, "short", ""))).replace("{keeper}", String(s.get("keeper", ""))))
		close = bool(res.get("ok", false))
	elif id.begins_with("act:"):
		res = _act(spec.get("acts", []) as Array, id.substr(4))
		close = bool(res.get("ok", false))
	elif id == "gather":
		res = _gather(s, spec.get("gather", {}) as Dictionary)
	elif id == "eat":
		res = _eat(spec.get("eat", {}) as Dictionary)
	elif id == "sleep":
		close = true
		res = _sleep(spec.get("sleep", {}) as Dictionary)
	elif id == "dusk":
		close = true
		var now := ValleyOrientation.visible_minute(host)
		res = ValleyOrientation.pass_minutes(host, ValleyRest.minutes_until(now, ValleyOrientation.SLEEP_FROM_HOUR))
		_toast(String((spec.get("sleep", {}) as Dictionary).get("dusk_line", "")))
	res["site"] = String(s["id"])
	res["choice"] = id
	last_result = res
	sync_shown()
	ThemeLife.sync_objective(ses, slot)
	if _card != null and is_instance_valid(_card) and _card.is_open():
		if close:
			_card.dismiss()
		else:
			_card.present(card_spec(_card_site))
	return res


## How often the place gives in a day: `per_day`, or the first row of `days` ([{when, per_day}]) that holds: the weather, what
## the player was shown.
func _per_day(g: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _per_day_q105(g)
	ValleyLife.QE("theme_sites._per_day", _qt)
	return _qr


func _per_day_q105(g: Dictionary) -> int:
	for row: Dictionary in g.get("days", []):
		if ThemeLife.holds(_session(), local_slot(), row.get("when")):
			return int(row.get("per_day", 4))
	return int(g.get("per_day", 4))


## An hour or so of the place's work: the time passes for everybody, the body is tired by it, the goods are carried.
func _gather(s: Dictionary, g: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _gather_q105(s, g)
	ValleyLife.QE("theme_sites._gather", _qt)
	return _qr


func _gather_q105(s: Dictionary, g: Dictionary) -> Dictionary:
	var slot := local_slot()
	var ses := _session()
	var per_day := _per_day(g)
	if ThemeLife.left_today(ses, slot, String(s["id"]), per_day) <= 0:
		_toast(_text_of(g.get("none", "")))
		return {"ok": false, "error": "none left today"}
	var minutes := clampi(int(g.get("minutes", 60)), 0, 240)
	ValleyNeeds.of(host).note_work(slot, 1.6, float(minutes))
	ValleyOrientation.pass_minutes(host, minutes)
	ThemeLife.note_taken(ses, slot, String(s["id"]), per_day)
	var ok := ledger() != null and ledger().give_good(slot, String(g.get("good", "")), float(g.get("count", 1)))
	ThemeLife.mark(ses, slot, "gathered:" + String(g.get("good", "")))
	_toast(_text_of(g.get("lines", g.get("line", "")), per_day - ThemeLife.left_today(ses, slot, String(s["id"]), per_day) - 1 + ThemeLife.mornings(0, ThemeLife.now(ses))))
	return {"ok": ok, "good": String(g.get("good", "")), "count": float(g.get("count", 1))}


func _act(acts: Array, act_id: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _act_q105(acts, act_id)
	ValleyLife.QE("theme_sites._act", _qt)
	return _qr


func _act_q105(acts: Array, act_id: String) -> Dictionary:
	var ses := _session()
	var slot := local_slot()
	for a: Dictionary in acts:
		if String(a.get("id", "")) != act_id or not ThemeLife.holds(ses, slot, a.get("when")):
			continue
		var price := ThemeLife.can_pay(ses, slot, a.get("take"))
		if (a.has("take") and price.is_empty()) or not ThemeLife.settle(ses, slot, price, a.get("give", {}) as Dictionary):
			_toast(String(a.get("short", "")))
			return {"ok": false, "error": "short"}
		ThemeLife.apply(ses, slot, a)
		_toast(String(a.get("line", "")).replace("{keeper}", String(site(_card_site).get("keeper", ""))))
		return {"ok": true, "act": act_id, "paid": price}
	return {"ok": false, "error": "not offered"}


func _eat(e: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _eat_q105(e)
	ValleyLife.QE("theme_sites._eat", _qt)
	return _qr


func _eat_q105(e: Dictionary) -> Dictionary:
	var slot := local_slot()
	if not _has_goods(e.get("give", {})):
		_toast(String(e.get("short", "")))
		return {"ok": false, "error": "short"}
	for g: Variant in (e.get("give", {}) as Dictionary):
		ledger().take_good(slot, String(g), float(e["give"][g]))
	ValleyNeeds.of(host).eat_meal(slot)
	ThemeLife.mark(_session(), slot, "ate")
	_toast(_text_of(e.get("lines", e.get("line", "")), ThemeLife.mornings(0, ThemeLife.now(_session()))))
	return {"ok": true}


## The night by the theme's own fire: the same rest as a bed's (the surfaces' rest, the clock to first light, the body
## mended, needs met, the autosave), paid in goods where the place asks for it.
func _sleep(sl: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _sleep_q105(sl)
	ValleyLife.QE("theme_sites._sleep", _qt)
	return _qr


func _sleep_q105(sl: Dictionary) -> Dictionary:
	var slot := local_slot()
	var ses := _session()
	if not ValleyOrientation.may_sleep(host):
		return {"ok": false, "error": "not_night"}
	var bed := _bed_row(sl)
	if not bool(bed["enabled"]):
		_toast(String(bed["hint"]))
		return {"ok": false, "error": "owes"}
	var sf: ValleySurfaces = ses.get(&"surfaces")
	var before := int(sf.player_state(slot).get("rest_count", 0))
	var r: Dictionary = sf.rest_at_home(slot, StringName("camp:" + String(last_result.get("site", "fire"))), 8)
	if not bool(r.get("ok", false)):
		return {"ok": false, "error": String(r.get("reason", "rest"))}
	ThemeLife.settle(ses, slot, bed["pay"] as Dictionary, {})
	var owe: Dictionary = sl.get("owe", {})
	if bool(bed["owe"]):
		ThemeLife.mark(ses, slot, String(owe.get("flag", "")))
	var moved := ValleyOrientation.after_rest(host, before)
	ValleyNeeds.of(host).after_sleep(slot, before)
	ThemeLife.mark(ses, slot, "slept")
	var woke := ThemeLife.turn(ses, slot)
	_toast(" ".join([_text_of(owe.get("line", "") if bool(bed["owe"]) else sl.get("lines", sl.get("line", "")), ThemeLife.mornings(0, ThemeLife.now(ses)))] + woke))
	if host.has_method(&"request_valley_autosave"):
		host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_SLEEP, String(sl.get("save", "")), true)
	return {"ok": bool(moved.get("ok", false)), "slept": moved, "paid": bed["pay"], "owes": bed["owe"]}


func _settlement_id() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _settlement_id_q105()
	ValleyLife.QE("theme_sites._settlement_id", _qt)
	return _qr


func _settlement_id_q105() -> int:
	var s := _session()
	return int(s.get(&"active_settlement_id")) if s != null and s.get(&"active_settlement_id") != null else 0


func _toast(line: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q105(line)
	ValleyLife.QE("theme_sites._toast", _qt)


func _toast_q105(line: String) -> void:
	if line == "":
		return
	var hud: Variant = host.get(&"hud") if host != null else null
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)


func _ensure_card() -> void:
	var _qt := ValleyLife.QB()
	_ensure_card_q105()
	ValleyLife.QE("theme_sites._ensure_card", _qt)


func _ensure_card_q105() -> void:
	var orch: Variant = host.get(&"hud_orchestrator") if host != null else null
	var o: Object = orch as Object if orch is Object and is_instance_valid(orch) else null
	if _card != null and is_instance_valid(_card):
		_card.bind(o, local_slot())
		return
	_card = InteractionCardPresenter.new()
	_card.name = "ThemeSiteCard"
	add_child(_card)
	_card.bind(o, local_slot())
	_card.choice_selected.connect(func(id: String) -> void: choose(id))
	_card.dismissed.connect(func() -> void: _card_site = "")


func card() -> InteractionCardPresenter:
	var _qt := ValleyLife.QB()
	var _qr: InteractionCardPresenter = card_q105()
	ValleyLife.QE("theme_sites.card", _qt)
	return _qr


func card_q105() -> InteractionCardPresenter:
	return _card
