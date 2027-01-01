class_name ThemeTown
extends RefCounted
## What stands in the start town under the active theme, and what the player is offered there (generic; no theme is
## named here). A theme says it in its own `structures/town.json`; a theme without the file (the default theme) changes
## nothing: every function answers as if this class were not there.
##
##   "sites": rows by the site plan's ids (ValleySitePlan), first match wins: the site's own id, else "type.<type>",
##            else "any". A row says one of
##              {"id", "absent": true}                    the site is not there
##              {"id", "keep": true}                      it stands as the site plan has it
##              {"id", "type": "<building type>"}         one of the theme's own building types (theme.json
##                structures.types, built by ThemePlannerCore with the theme's ops) stands there instead, with
##                "with": {"<op>": {param: value}} (this one's own measures), "plus": [ops] (what is added to it),
##                "rot" (quarter turns), "at" [x, z], "pad" (m: the ground is levelled that far round), "seed"
##            A row with "new": true and "at" adds a site the plan does not have.
##   "boundaries": false        no field walls, hedges and fences
##   "ground": {"COBBLE": "DIRT", ...}   ground materials told anew (VoxelTerrainField.Mat names)
##   "pads_off": [[x, z, r]]    levelled ground of absent buildings that goes too
##   "country": false           the open country beyond the valley is not this theme's: the valley stands alone
##   "offers": ["talk:*", ...]  the interact key offers only what one of these patterns names (InteractPick candidate
##            ids; the old uses are "act:<name>"; "!pattern" takes one back; the talk panel's lines and rows and the
##            notices ask as "line:<kind>", "talk_row:<id>", "notice:<kind>", New Journey's parts as "new_journey:<experience|origin|world>", its rules as "rule:<key>"). A thing nobody has made right for the theme is then not offered.
##   "keys": ["move_*", ...]    the only input actions the theme's world answers (ThemeKeyGate)
##   "systems": ["traffic", ...]   the systems of the walked town that run (`runs(name)`); the rest stay quiet
##
## A building type may say, in metres from its centre (+z is its front): "door" [x, z], "nav" [[x, z, half x, half z]]
## (what people walk round; default its whole footprint, [] for open ground), "size" [half x, half z, height].

const DOC := "structures/town.json"
const KIND := "theme:"

static var _mutex := Mutex.new()
static var _rows: Dictionary = {}
static var _key := ""
static var _doc: Dictionary = {}
static var _pack: Dictionary = {}
static var _menu_key := ""             # offers_in: the setting New Journey asked for last, and its list
static var _menu_offers: Variant = null


## The active theme's town document ({} when it ships none, and always for the default theme).
static func doc() -> Dictionary:
	if ThemeData.active_id() == ThemeData.DEFAULT_ID:
		return {}
	_load()
	return _doc


static func on() -> bool:
	return not doc().is_empty()


static func forget() -> void:
	_mutex.lock()
	_key = ""
	_mutex.unlock()


static func _load() -> void:
	var key := "%s|%s|%s" % [ThemeData.active_id(), DataRoot.dir(), DataPacks.content_key()]
	_mutex.lock()
	if _key != key:
		_doc = {}
		_rows = {}
		_pack = {}
		var rel := ThemeData.rel(DOC)
		if DataPacks.file_exists(DataRoot.path(rel)):
			var v: Variant = ThemeData.load_json(DOC)
			_doc = v if v is Dictionary else {}
			for r: Variant in _doc.get("sites", []):
				if r is Dictionary and not _rows.has(String((r as Dictionary).get("id", ""))):
					_rows[String((r as Dictionary).get("id", ""))] = r
		_key = key
	_mutex.unlock()


## The theme's manifest, for its building types ({} without a town). Main thread: reading it checks the whole pack.
static func pack() -> Dictionary:
	if on() and _pack.is_empty():
		var read := ThemeSitesLedger.load_active_pack()
		_mutex.lock()
		_pack = read
		_mutex.unlock()
	return _pack


## Whether the walked town's system `name` runs under the active theme.
static func runs(name: String) -> bool:
	return _listed(doc().get("systems"), name)


static func country() -> bool:
	return bool(doc().get("country", true))


## Whether the interact key may offer the candidate `id` (or "act:<name>").
static func offers(id: String) -> bool:
	return _listed(doc().get("offers"), id)


## The same of setting `theme_id` before it is begun (New Journey: "new_journey:<page>").
static func offers_in(theme_id: String, id: String) -> bool:
	if theme_id == "" or theme_id == ThemeData.DEFAULT_ID:
		return true
	var key := "%s|%s|%s" % [theme_id, DataRoot.dir(), DataPacks.content_key()]
	if _menu_key != key:
		var d: Variant = DataRoot.load_json(ThemeData.rel(DOC, theme_id))
		_menu_offers = (d as Dictionary).get("offers") if d is Dictionary else null
		_menu_key = key
	return _listed(_menu_offers, id)


static func answers_key(action: String) -> bool:
	return _listed(doc().get("keys"), action)


static func _listed(list: Variant, id: String) -> bool:
	if not (list is Array):
		return true
	var yes := false
	for p: Variant in (list as Array):
		if String(p).begins_with("!"):
			if id.match(String(p).substr(1)):
				return false
		elif not yes and id.match(String(p)):
			yes = true
	return yes


## The materials told anew ({} for none): VoxelTerrainField.Mat -> Mat.
static func ground_mats(mats: Dictionary) -> Dictionary:
	var out := {}
	var g: Dictionary = doc().get("ground", {})
	for k: Variant in g:
		if mats.has(String(k)) and mats.has(String(g[k])):
			out[int(mats[String(k)])] = int(mats[String(g[k])])
	return out


static func row_for(site: Dictionary) -> Dictionary:
	for k: String in [String(site.get("id", "")), "type." + String(site.get("type", "")), "any"]:
		if _rows.has(k):
			return _rows[k]
	return {}


static func type_of(type_id: String) -> Dictionary:
	return ((_pack.get("structures", {}) as Dictionary).get("types", {}) as Dictionary).get(type_id, {})


## ValleySitePlan.compute's last step: the plan's sites, boundaries and levelled ground as the theme has them.
static func apply(plan: Object) -> void:
	var d := doc()
	if d.is_empty():
		return
	var sites: Array = plan.get(&"sites")
	var out: Array[Dictionary] = []
	for st: Dictionary in sites:
		var row := row_for(st)
		if bool(row.get("absent", false)):
			continue
		out.append(st if not row.has("type") else _retyped(st, row))
	for r: Variant in d.get("sites", []):
		var row2: Dictionary = r
		if bool(row2.get("new", false)) and row2.get("at") is Array and row2.has("type"):
			out.append(_retyped({"id": String(row2["id"]), "kind": "prop", "pos": Vector2.ZERO, "rot": 0, "seed": 1, "radius": 0.0,
				"half": Vector2.ZERO, "pad_mat": -1, "vignette": false}, row2))
	sites.assign(out)
	if not bool(d.get("boundaries", true)):
		(plan.get(&"runs") as Array).clear()
	var pads: Array = plan.get(&"extra_pads")
	var off: Array = d.get("pads_off", [])
	pads.assign(pads.filter(func(p: Array) -> bool:
		return not off.any(func(o: Array) -> bool: return (p[0] as Vector2).distance_to(Vector2(float(o[0]), float(o[1]))) <= float(o[2]))))
	var stands := {}
	for st2: Dictionary in out:
		stands[String(st2["id"])] = true
	var smoke: Array = plan.get(&"smoke")
	smoke.assign(smoke.filter(func(id: String) -> bool: return stands.has(id)))


static func _retyped(st: Dictionary, row: Dictionary) -> Dictionary:
	var s := st.duplicate()
	pack()
	var ty := type_of(String(row["type"]))
	var lot: Array = ty.get("lot_size", [96, 72, 96])
	s["kind"] = "structure"
	s["type"] = "%s%s:%s" % [KIND, ThemeData.active_id(), String(st["id"])]
	s["seed"] = int(row.get("seed", int(st.get("seed", 1))))
	s["vignette"] = false
	if row.has("rot"):
		s["rot"] = int(row["rot"])
	if row.get("at") is Array:
		s["pos"] = Vector2(float(row["at"][0]), float(row["at"][1])).snapped(Vector2(0.25, 0.25))
	if row.has("pad"):
		s["half"] = Vector2.ZERO
		s["radius"] = float(row["pad"])
	if row.has("y"):
		s["y"] = float(row["y"])
	var size: Array = ty.get("size", [float(lot[0]) / 32.0, float(lot[2]) / 32.0, float(lot[1]) / 16.0])
	s["rec"] = [float(size[0]), float(size[1]), float(size[2]), String(row.get("district", ""))]
	if ty.get("door") is Array:
		s["door"] = Vector2(float(ty["door"][0]), float(ty["door"][1]))
	if ty.get("nav") is Array:
		s["nav"] = ty["nav"]
	return s


static func is_theme_type(kind: String) -> bool:
	return kind.begins_with(KIND)


## VoxelCraft.grow_structure for a site of the theme's: {vol, meta} as the other builders give it (worker threads).
static func grow(kind: String, seed_v: int) -> Dictionary:
	_mutex.lock()
	var row: Dictionary = _rows.get(kind.get_slice(":", 2), {})
	_mutex.unlock()
	return grow_type(String(row.get("type", "")), seed_v, row.get("with", {}) as Dictionary, row.get("plus", []) as Array)


## One of the theme's building types as a craft volume: its ops in order, with the measures of `with` over the type's
## and `plus` after them. Every column that stands on the ground is footed four voxels into it.
static func grow_type(type_id: String, seed_v: int, with: Dictionary = {}, plus: Array = []) -> Dictionary:
	# The documents are read on the main thread before a job starts (VoxelCraftJob.start): a worker only takes them.
	_mutex.lock()
	var held := _pack
	_mutex.unlock()
	var plan := ThemePlannerCore.plan_building(held, type_id, seed_v, Vector3i(0, 0, 1), type_id)
	var lot := Vector3i(16, 16, 16)
	var gy := ThemeOpRegistry.GROUND_PAD_DEPTH + 1
	var vol := VoxelVolume.new()
	if not bool(plan.get("ok", false)):
		push_warning("ThemeTown: no building type '%s'" % type_id)
		vol.create(lot + Vector3i(4, 4, 4))
		return {"vol": vol, "meta": {"m": 1, "m5": true, "lot": [16, 16, 16], "gy": gy, "lights": []}}
	lot = plan["lot_size"]
	var ops: Array = plan["ops"]
	for op: Dictionary in ops:
		var w: Variant = with.get(String(op.get("op", "")))
		if w is Dictionary:
			op["params"] = (op.get("params", {}) as Dictionary).merged(w as Dictionary, true)
	for p: Variant in plus:
		ops.append((p as Dictionary).duplicate(true))
	var reg := ThemeOpRegistry.new()
	reg.register_pack_module(held)
	vol.create(Vector3i(lot.x + 4, lot.y + 4, lot.z + 4))
	var res := ThemePlannerCore.build_structure_in_volume(vol, plan, held, reg, Vector3i(2, 0, 2))
	if not bool(res.get("ok", false)):
		push_warning("ThemeTown: '%s' did not build: %s %s" % [type_id, String(res.get("error", "")), String(res.get("failed_op", ""))])
	gy = int(plan["ground_y"]) + 1
	var types: Dictionary = (held.get("structures", {}) as Dictionary).get("types", {})
	var raised := bool((types.get(type_id, {}) as Dictionary).get("raised", false))      # placed by height (a bridge): its piles are its own
	for z in (0 if raised else lot.z + 4):
		for x in lot.x + 4:
			if vol.get_column_top(x, z) < gy:
				vol.fill_box(Vector3i(x, 0, z), Vector3i(x, gy, z), 0)      # a bare lot's own ground: the terrain is the ground
				continue
			var foot := vol.get_voxel(x, gy, z)
			vol.fill_box(Vector3i(x, 0, z), Vector3i(x, gy - 1, z), 0)
			if foot != 0:
				vol.fill_box(Vector3i(x, gy - 4, z), Vector3i(x, gy - 1, z), foot)
	var pal: Variant = res.get("palette")
	if pal is VoxelPalette:
		vol.set_meta(&"m4_palette", pal)
	var col := Color.WHITE
	var ember: Variant = (((held.get("palettes", {}) as Dictionary).get("groups", {}) as Dictionary).get("ember", {}) as Dictionary).get("hex", [])
	if ember is Array and not (ember as Array).is_empty():
		col = Color.html(String((ember as Array)[0]))
	var lights: Array = []
	var flames: Array = []
	for l: Dictionary in res.get("lights", []):
		var p3: Vector3 = l["pos"]
		lights.append([p3.x, p3.y, p3.z, col.r, col.g, col.b, 1.0])
		if float(l.get("flame", 0.0)) > 0.0:
			flames.append([p3.x, p3.y, p3.z, float(l["flame"])])
	var meta := {"m": 1, "m5": true, "lot": [lot.x, lot.y, lot.z], "gy": gy, "lights": lights}
	if not flames.is_empty():
		meta["flames"] = flames
	return {"vol": vol, "meta": meta, "reports": res.get("op_reports", [])}
