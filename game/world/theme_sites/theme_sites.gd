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
## Each site offers its `use` on the interact key (LivingValley.interact_candidates, kind "theme_site"), on the
## shared interaction card:
##   exchange  barter by the theme's `economy/exchange.json` (ThemeSitesLedger.barter: goods for goods at the live
##             Chronicle's relative prices; no currency)
##   work      the work the place's keeper asks: the valley's quest board hook (ValleyQuestBoard.accept_from_hook),
##             so the quest lands in the journal with the theme's quest words (quests/text_kinds.json)
##   look      the keeper's words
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
var _mat: ShaderMaterial = null
var _glow: ShaderMaterial = null
var _light_colour := Color.WHITE   # the theme palette's first `ember` shade (theme data), set in build()


## The valley's ThemeSites node, built on first call. Null when the active theme has no world sites.
static func of(valley: Node) -> ThemeSites:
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
	if not ThemeSitesLedger.theme_ships(SITES_DOC):
		return []
	var doc := ThemeData.table(SITES_DOC)
	var arr: Variant = doc.get("sites", [])
	return arr if arr is Array else []


func _exit_tree() -> void:
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


func _session() -> Object:
	return host.get(&"session") as Object if host != null and is_instance_valid(host) else null


func _world() -> Object:
	var w: Variant = host.get(&"world") if host != null and is_instance_valid(host) else null
	return w as Object if w is Object and is_instance_valid(w) else null


func local_slot() -> int:
	return int(host.get(&"local_slot")) if host != null and is_instance_valid(host) and host.get(&"local_slot") != null else 0


func ledger() -> ThemeSitesLedger:
	var s := _session()
	return ThemeSitesLedger.of(s) if s != null else null


# ------------------------------------------------------------------ build

## Plans and builds every site of the active theme. Returns {ok, built, sites, errors}.
func build() -> Dictionary:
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
			"ops_run": ops_run,
		}
		sites.append(rec)
		if visuals:
			_add_meshes(rec, b)
	built = true
	build_report = {"ok": errors.is_empty() and not sites.is_empty(), "built": sites.size(), "errors": errors}
	return build_report


func _visuals_on() -> bool:
	var w := _world()
	if w != null and w.get(&"build_visuals_enabled") != null:
		return bool(w.get(&"build_visuals_enabled"))
	return true


func _anchor_pos(land: Object, anchor_id: String) -> Vector3:
	if land != null:
		var lm: Variant = land.get(&"landmarks")
		if lm is Dictionary and (lm as Dictionary).get(anchor_id) is Vector3:
			return (lm as Dictionary)[anchor_id]
	return Vector3.ZERO


func _ground(x: float, z: float) -> float:
	var w := _world()
	if w != null and w.has_method(&"ground_y_at"):
		return float(w.call(&"ground_y_at", x, z))
	return 0.0


## The first spot from `want` outward (rings of SEARCH_STEP_M) whose footprint is clear of the valley's buildings,
## of the sites already placed, and level within LEVEL_TOLERANCE_M. `want` itself when nothing better is found.
func _find_clear(land: Object, want: Vector2, half: Vector2, taken: Array[Rect2]) -> Vector2:
	for ring in SEARCH_RINGS:
		var n := maxi(1, ring * 8)
		for k in n:
			var ang := TAU * float(k) / float(n)
			var p := want + Vector2(cos(ang), sin(ang)) * float(ring) * SEARCH_STEP_M
			if _spot_ok(land, p, half, taken):
				return p
	return want


func _spot_ok(land: Object, p: Vector2, half: Vector2, taken: Array[Rect2]) -> bool:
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
	for s: Dictionary in sites:
		if String(s["id"]) == site_id:
			return s
	return {}


## InteractPick candidates for the sites within reach of `pos` (LivingValley.interact_candidates).
func interact_candidates(pos: Vector3) -> Array:
	var out: Array = []
	for s: Dictionary in sites:
		var c: Vector3 = s["pos"]
		var half: Vector2 = s["half"]
		var dx := maxf(0.0, absf(pos.x - c.x) - half.x)
		var dz := maxf(0.0, absf(pos.z - c.z) - half.y)
		if Vector2(dx, dz).length() <= REACH_M:
			out.append({"id": "theme_site:" + String(s["id"]), "kind": "theme_site", "ref": String(s["id"]),
				"pos": Vector3(c.x, pos.y, c.z), "reach": INF, "fixed": true})
	return out


func _words(s: Dictionary, key: String, fallback: String) -> String:
	var t := String((s.get("lines", {}) as Dictionary).get(key, fallback))
	return t.replace("{keeper}", String(s.get("keeper", "")))


## The prompt the HUD shows for a candidate of kind "theme_site".
func prompt_for(t: Dictionary) -> String:
	var s := site(String(t.get("ref", "")))
	if s.is_empty():
		return ""
	var p := String(s.get("prompt", "")).replace("{keeper}", String(s.get("keeper", "")))
	return "[@interact] %s" % (p if p != "" else String(s.get("name", "")))


## The interact key at site `site_id`: opens its card. True when it did.
func interact(site_id: String) -> bool:
	var s := site(site_id)
	if s.is_empty():
		return false
	_card_site = site_id
	_ensure_card()
	_card.present(card_spec(site_id))
	return true


## The card for `site_id` as it stands now (title, body, facts, choices).
func card_spec(site_id: String) -> Dictionary:
	var s := site(site_id)
	var body := _words(s, "greet", "")
	var choices: Array = []
	var facts: Array = []
	match String(s.get("use", "")):
		"exchange":
			var l := ledger()
			var ex := ThemeSitesLedger.exchange_rule()
			var words: Dictionary = ex.get("words", {})
			var sid := _settlement_id()
			if l != null:
				var have: Array = []
				for g: Dictionary in l.carried_list(local_slot()):
					have.append("%s %s" % [_num(float(g.qty)), String(g.name)])
				facts.append({"k": String(words.get("you_carry", "")), "v": ", ".join(PackedStringArray(have)) if not have.is_empty() else String(words.get("nothing", ""))})
				var offers: Array = ex.get("offers", [])
				for i in offers.size():
					var q := l.quote_offer(sid, i)
					if not bool(q.get("ok", false)):
						continue
					var gi := l.good_index(String(q.give_id))
					var ti := l.good_index(String(q.take_id))
					var hint := String(words.get("trade_hint", "{give_qty} {give} for {take_qty} {take}"))
					hint = hint.replace("{give_qty}", _num(float(q.give_qty))).replace("{give}", l.good_name(gi)) \
						.replace("{take_qty}", _num(float(q.take_qty))).replace("{take}", l.good_name(ti))
					choices.append({"id": "barter:%d" % i, "text": hint, "enabled": l.carried(local_slot(), String(q.give_id)) >= float(q.give_qty) - 0.0001,
						"hint": _words(s, "short", "") if l.carried(local_slot(), String(q.give_id)) < float(q.give_qty) - 0.0001 else ""})
			return {"title": String(words.get("card_title", s.get("name", ""))), "subtitle": String(s.get("keeper", "")),
				"body": body, "facts": facts, "choices": choices, "show_hints": true}
		"work":
			var board: Variant = _session().get(&"quest_board") if _session() != null else null
			var n: Dictionary = board.call(&"hook_quest", local_slot(), 0, String(s.get("keeper", "")), 0) if board is Object else {}
			if not n.is_empty():
				choices.append({"id": "work", "text": "%s (%s)" % [String(n.get("title", "")), String(n.get("clock", ""))], "enabled": true,
					"hint": String(n.get("offer", "")) if String(n.get("offer", "")) != "" else String(n.get("objective", ""))})
			else:
				body += "\n" + _words(s, "none", "")
	return {"title": String(s.get("name", "")), "subtitle": String(s.get("keeper", "")), "body": body.strip_edges(),
		"facts": facts, "choices": choices, "show_hints": true}


## A choice on the card (the player's button): barter:<i> or work.
func choose(id: String) -> Dictionary:
	var s := site(_card_site)
	var res := {"ok": false, "error": "no card"}
	if s.is_empty():
		last_result = res
		return res
	var slot := local_slot()
	if id.begins_with("barter:"):
		var l := ledger()
		var tick := int(_session().get(&"chronicle").call(&"get_tick")) if _session() != null and _session().get(&"chronicle") != null else 0
		res = l.barter(slot, _settlement_id(), id.substr(7).to_int(), tick) if l != null else res
		_toast(_words(s, "done" if bool(res.get("ok", false)) else "short", ""))
	elif id == "work":
		var board: Variant = _session().get(&"quest_board")
		res = board.call(&"accept_from_hook", slot, 0, String(s.get("keeper", "")), 0) if board is Object else res
		if bool(res.get("ok", false)):
			_toast(_words(s, "taken", ""))
	res["site"] = String(s["id"])
	res["choice"] = id
	last_result = res
	if _card != null and is_instance_valid(_card) and _card.is_open():
		_card.present(card_spec(_card_site))
	return res


func _settlement_id() -> int:
	var s := _session()
	return int(s.get(&"active_settlement_id")) if s != null and s.get(&"active_settlement_id") != null else 0


static func _num(q: float) -> String:
	return str(int(round(q))) if absf(q - round(q)) < 0.05 else "%.1f" % q


func _toast(line: String) -> void:
	if line == "":
		return
	var hud: Variant = host.get(&"hud") if host != null else null
	if hud is Object and is_instance_valid(hud) and (hud as Object).has_method(&"show_toast"):
		(hud as Object).call(&"show_toast", line)


func _ensure_card() -> void:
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
	return _card
