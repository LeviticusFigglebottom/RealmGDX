extends SceneTree
## One hash for every kind of thing workers build: houses, dungeons, people. Run it on two trees and compare the lines when a
## change is not meant to change what is built (types added for tools/op_lint, a faster loop, a move of code):
##   godot --headless --path game --script res://tools/perf/world_hashes.gd > a.txt
const Craft := preload("res://world/grammar/voxel_craft.gd")


func _initialize() -> void:
	_run.call_deferred()


static func _md5(b: PackedByteArray) -> String:
	var c := HashingContext.new()
	c.start(HashingContext.HASH_MD5)
	c.update(b if not b.is_empty() else PackedByteArray([0]))
	return c.finish().hex_encode().left(12)


static func _plain(v: Variant) -> Variant:
	if v is VoxelVolume:
		return [v.get_size(), _md5(v.get_data())]
	if v is Object:
		return "object"
	if v is Dictionary:
		var out := []
		for k: Variant in v:
			out.append([str(k), _plain(v[k])])
		out.sort_custom(func(a: Array, b: Array) -> bool: return String(a[0]) < String(b[0]))
		return out
	if v is Array:
		return (v as Array).map(_plain)
	return v


func _run() -> void:
	var n := 0
	var only := ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("only="):               # only=site: the site dungeons, a line for each thing a level is made of
			only = a.substr(5)
	if only == "figures":
		_figures(160)
		quit()
		return
	if only == "ground":
		await _ground()
		quit()
		return
	if only == "country":
		await _country()
		quit()
		return
	if only == "site":
		_sites(true)
		quit()
		return
	for t: Array in [["m4", M4StructureBuilder.ALL_TYPES], ["m5", M5StructureBuilder.ALL_TYPES], ["m7", M7StructureBuilder.ALL_TYPES],
			["m8town", M8TownStructureBuilder.ALL_TYPES], ["m8city", M8CityStructureBuilder.ALL_TYPES], ["house", [&"cottage", &"farmhouse", &"townhouse", &"hovel", &"longhouse"]]]:
		for kind: StringName in t[1]:
			for c: Array in [["hearthfolk", "lakeland", "poor"], ["forgefolk", "pine_upland", "wealthy"], ["fenfolk", "deepwood", ""], ["clanfolk", "underdeep", "poor"], ["wellfolk", "temperate_meadow", "wealthy"]]:
				var ctx := {"culture": c[0], "biome": c[1]}
				if String(c[2]) != "":
					ctx["wealth"] = c[2]
				var craft := Craft.new()
				var g := craft.grow_structure(String(kind), 4100 + n * 7, ctx)
				n += 1
				print("HASH %s %s %s %s" % [t[0], kind, "/".join(c), _md5(var_to_bytes(_plain(g)))])
	for s in 6:
		var p := DungeonGrammar.generate(4001 + s * 13, [&"lakeland", &"mixed_forest", &"pine_upland"][s % 3], &"auto", [&"low", &"off", &"full"][s % 3])
		print("HASH grammar %d %s" % [s, _md5(var_to_bytes(_plain(DungeonGrammar.build(p, null, Vector3i.ZERO))))])
		print("HASH barrow %d %s" % [s, _md5(var_to_bytes(_plain(BarrowHalls.build(500 + s, &"lakeland", &"reliquary"))))])
		var mg := MissionGraph.generate(5001 + s * 3, [&"imperial_vault", &"clan_crypt"][s % 2], [&"goblin_warren", &"spider_nest"][s % 2], &"sunken_sanctum")
		print("HASH mission %d %s" % [s, _md5(var_to_bytes(_plain(MissionDungeonBuilder.build(mg, null, Vector3i.ZERO))))])
	_sites(false)
	var d := DungeonBuilder.new(DungeonPlan.from_reference())
	d.build()
	print("HASH reference dungeon %s" % _md5(d.volume.get_data()))
	for s2 in 40:
		var who := {"person_seed": 71 + s2 * 31, "sex": ["m", "f"][s2 % 2], "age_band": [&"adult", &"child", &"elder", &"adult"][s2 % 4],
			"culture": [&"hearthfolk", &"forgefolk", &"fenfolk", &"clanfolk", &"wellfolk"][s2 % 5], "role": [&"smith", &"baker", &"guard", &"priest", &"farmer", &"noble", &"miner"][s2 % 7]}
		var rd := NpcAssembler.build_rig_desc(NpcAssembler.look_for(who, {"culture": who["culture"]}))
		var m := FigureModel.new()
		var parts := []
		if m.sculpt.plan(rd):
			for b: StringName in RigParts.BONES:
				var mesh := m.bone_mesh(b)
				if mesh != null:
					for i in mesh.get_surface_count():
						parts.append(mesh.surface_get_arrays(i))
		print("HASH person %d %s %s" % [s2, _md5(var_to_bytes(_plain(rd))), _md5(var_to_bytes(parts))])
	_figures(160)
	quit()


## The drawn people whole, near mesh with the moving face: every culture, callings, ages, wealth.
func _figures(count: int) -> void:
	var cultures: Array = ["hearthfolk", "fjordfolk", "forgefolk", "hedgefolk", "canopy_kin", "steppe_riders", "wellfolk", "clanfolk", "imperial", "fenfolk"]
	var roles: Array = [&"smith", &"baker", &"guard", &"priest", &"farmer", &"noble", &"miner", &"beggar", &"merchant", &"ruler", &"innkeeper", &"herder", &"woodcutter"]
	var all := PackedInt32Array(range(RigParts.BONES.size()))
	for i in count:
		var who := {"person_seed": 9001 + i * 53, "sex": ["m", "f"][(i / 10) % 2], "age_band": [&"adult", &"adult", &"elder", &"youth", &"child", &"adult", &"elder"][i % 7],
			"culture": StringName(cultures[i % 10]), "role": roles[i % 13], "wealth": [&"poor", &"common", &"wealthy", &"noble"][i % 4]}
		if i % 11 == 0:
			who["named"] = &"somebody"
		var rd := NpcAssembler.build_rig_desc(NpcAssembler.look_for(who, {"culture": who["culture"]}))
		var m := FigureModel.new()
		if not m.sculpt.plan(rd):
			print("HASH figure %d %s %s is not drawn" % [i, who["culture"], who["role"]])
			continue
		var spec := _md5(var_to_bytes(_plain(m.sculpt.spec)))
		m.sculpt.sculpt()
		var near := m.near_arrays(all)
		print("HASH figure %d %s %s spec %s near %s face %s" % [i, who["culture"], who["role"], spec, _md5(var_to_bytes(near)), "moves" if m.face != null else "none"])


func _sites(parts: bool) -> void:
	var kinds := (SiteDungeonPlanner.theme_kinds().kinds as Dictionary).keys()
	kinds.sort()
	var knobs := DungeonRoster.resolve_knobs({"dungeon.depth": [1, 6]})
	for kind2: String in kinds:
		for s3 in 2:
			var rec := SiteDungeonRecord.from_dict({site_id = "d%d" % s3, seed = 321 + s3 * 17, kind = kind2, tier = 2 + s3, biome = ["mixed_forest", "pine_upland"][s3]})
			var sp := SiteDungeonPlanner.plan(rec, knobs)
			var built := SiteDungeonBuilder.build_level(sp, 0) if not (sp.get("levels", []) as Array).is_empty() else {}
			for tk: Variant in built.keys():
				if String(tk).ends_with("ms") or String(tk).contains("time"):      # how long it took is not what was built
					built.erase(tk)
			print("HASH site %s %d plan %s level %s" % [kind2, s3, _md5(var_to_bytes(_plain(sp))), _md5(var_to_bytes(_plain(built)))])
			if parts:
				for k3: Variant in built:
					print("HASH    %s %s" % [k3, _md5(var_to_bytes(_plain(built[k3])))])


## The ground: every plant of the flora bank, and the cover and water of each tile of the home valley. (The terrain itself:
## region_parity_digest.gd and tools/ci/shipped_cache_check.sh.)
func _ground() -> void:
	var bank: RefCounted = load("res://world/foliage/voxel_flora_bank.gd").new()
	bank.call(&"start")
	WorkerThreadPool.wait_for_group_task_completion(int(bank.get("_grp")))
	var names: Array = bank.get("_names")
	for i in names.size():
		print("HASH plant %s %s" % [names[i], _md5(var_to_bytes(_plain((bank.get("_out") as Array)[i])))])
	bank.set("_grp", -1)
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": false, "build_visuals": true, "build_dungeon": false, "build_nav": false, "seed": 1})
	await process_frame
	var ow: VoxelOverworld = vw.overworld
	for what: StringName in [&"_cover_task", &"_water_task"]:
		var n := VoxelTerrainField.TILES * VoxelTerrainField.TILES
		var out: Array = []
		out.resize(n)
		for t in n:
			ow.call(what, t, out)
			print("HASH %s %d %s" % [what, t, _md5(var_to_bytes(_plain(out[t])))])


## What a node tree draws and stands in, told by value: names, places, mesh arrays, label words, shapes.
static func _tree(n: Node) -> Array:
	var out: Array = [String(n.name) if not String(n.name).begins_with("@") else "", n.get_class()]
	if n is Node3D:
		out.append((n as Node3D).transform)
	if n is MeshInstance3D and (n as MeshInstance3D).mesh is ArrayMesh:
		var m := (n as MeshInstance3D).mesh as ArrayMesh
		for i in m.get_surface_count():
			out.append(m.surface_get_arrays(i))
	if n is Label3D:
		out.append((n as Label3D).text)
	if n is CollisionShape3D and (n as CollisionShape3D).shape is ConcavePolygonShape3D:
		out.append(((n as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces())
	for k: Node in n.get_children():
		out.append(_tree(k))
	return out


## The country beyond the valley: blocks (ground, water, flora, roadside, set pieces), far trees and far ground of three
## pages, the biomes' plants, the set pieces of every kind, the animals' blend, and a week of the valley's people.
func _country() -> void:
	var people: Object = load("res://people/valley_people.gd").build(77, 480)
	for day in 7:
		people.call(&"advance_ticks", 1440)
		print("HASH people day %d %s" % [day, _md5(var_to_bytes(_plain([people.get("persons"), people.get("schedule"), people.get("info"), people.get("goals"), people.get("events")])))])
	for kind: String in PoiSetpieceGrammar.index().map(func(e: Variant) -> String: return String((e as Dictionary).get("id", (e as Dictionary).get("kind", ""))) if e is Dictionary else String(e)):
		var lays: Array = PoiSetpieceGrammar.layout_ids(kind)
		for i in lays.size():
			var g := PoiSetpieceGrammar.grow({"kind": kind, "layout": lays[i], "seed": 700 + i * 31, "culture": ["hearthfolk", "fenfolk", "clanfolk"][i % 3], "biome": ["lakeland", "pine_upland"][i % 2]})
			print("HASH setpiece %s %s %s %s" % [kind, lays[i], g["sdigest"], g["vdigest"]])
	var fs: RefCounted = load("res://world/foliage/biome_flora_set.gd").new()
	var vs: Array = (fs.get("variants") as Dictionary).keys()
	vs.sort()
	for v: String in vs:
		var r: Dictionary = fs.call(&"build_variant", v)
		print("HASH biome plant %s %s %s" % [v, _md5(var_to_bytes(_plain(r.get("arrays")))), _md5(var_to_bytes(_plain(r.get("glow"))))])
	var vw := ValleyWorld.new()
	root.add_child(vw)
	vw.build_valley(null, 0, {"region": true, "build_visuals": true, "build_dungeon": false, "build_nav": false, "seed": 1})
	var rg := vw.region
	rg.set_process(false)
	rg.look.wait()
	rg.overworld.bank.region.call(&"ensure")
	var fauna: RefCounted = load("res://world/fauna/region_fauna.gd").new()
	fauna.call(&"setup", rg.design, rg.look, 1)
	var cols := PackedColorArray()
	for hx: String in VoxelOverworld.RING_COLS:
		cols.append(Color(hx).srgb_to_linear())
	for id: Vector2i in [Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, -1)]:
		var pg: RegionPager.Page = rg.pages.get(id)
		if pg == null:
			print("HASH page %s is not in this valley" % id)
			continue
		rg.call(&"_page_task", pg)
		pg.ready = true
		for b: RegionPager.Block in pg.blocks:
			rg.call(&"_block_task", b)
			var o := b.out
			var kids: Array = (o["kids"] as Array).map(_tree)
			var body: Variant = o.get("roadside_body")
			print("HASH block %s %s uploads %s kids %s boxes %s heights %s roadside %s relief %s" % [id, b.at, _md5(var_to_bytes(_plain(o["uploads"]))), _md5(var_to_bytes(kids)),
				_md5(var_to_bytes(_plain(o["boxes"]))), _md5(var_to_bytes(_plain(o["col_q"]))), _md5(var_to_bytes(_tree(body))) if body is Node else "none", _md5(var_to_bytes(_plain([b.relief, b.casters])))])
		for q: RegionPager.Quad in pg.quads:
			rg.call(&"_quad_task", q, pg.field)
			print("HASH quad %s %s %s" % [id, q.rect.position, _md5(var_to_bytes([_plain(q.out.get("far", {})), _plain(q.out["uploads"]), _tree(q.out["root"])]))])
		print("HASH far ground %s %s" % [id, _md5(var_to_bytes(_plain(RegionPager.far_ground_arrays(rg.design, id, cols, rg.look))))])
		var mix: Array = []
		for k in 256:
			mix.append(fauna.call(&"mix_at", RegionGrid.page_rect(id).position + Vector2(k % 16, k >> 4) * 32.0))
		print("HASH animals %s %s" % [id, _md5(var_to_bytes(_plain(mix)))])
	print("COUNTRY done")
