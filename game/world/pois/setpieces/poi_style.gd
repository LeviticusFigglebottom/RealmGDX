class_name PoiStyle
extends RefCounted
## How a place of interest reads its culture and biome (docs/cloud/l/POIS.md): a small VoxelPalette of only the
## groups the set-piece grammar draws with, each role (stone, timber, roof, ground, cloth...) resolved from
## data/themes/fantasy/lands/pois/_style.json against the biome's registry file (palette roles, settlement materials)
## and the culture's architecture (materials, masonry, proportions, motifs, colours). Pure data reads; any thread.

const STYLE_REL := "themes/fantasy/lands/pois/_style.json"

static var _lock := Mutex.new()
static var _json_cache := {}
static var _base_pal: VoxelPalette = null


static func _json(rel: String) -> Dictionary:
	_lock.lock()
	var hit: Variant = _json_cache.get(rel)
	_lock.unlock()
	if hit is Dictionary:
		return hit
	var v: Variant = DataRoot.load_json(rel)
	var d: Dictionary = v if v is Dictionary else {}
	_lock.lock()
	_json_cache[rel] = d
	_lock.unlock()
	return d


static func rules() -> Dictionary:
	return _json(STYLE_REL)


static func biome_json(biome: String) -> Dictionary:
	return _json("biomes/%s.json" % biome) if biome != "" else {}


static func culture_json(culture: String) -> Dictionary:
	return _json("cultures/%s.json" % culture) if culture != "" else {}


## The hex shades of a named group: the biome's palette, the shared palette, the style table, the overworld kit.
static func group_hexes(name: String, bjson: Dictionary) -> Array:
	var bg: Dictionary = (bjson.get("palette", {}) as Dictionary).get("groups", {})
	if bg.has(name):
		return ((bg[name] as Dictionary).get("hex", []) as Array)
	var shared: Dictionary = _json("biomes/_shared_palette.json").get("groups", {})
	if shared.has(name):
		return ((shared[name] as Dictionary).get("hex", []) as Array)
	var own: Dictionary = rules().get("groups", {})
	if own.has(name):
		return own[name]
	_lock.lock()
	if not is_instance_valid(_base_pal):
		_base_pal = VoxelPalette.new()
	var bp := _base_pal
	_lock.unlock()
	if bp.groups.has(StringName(name)):
		var out: Array = []
		for id: int in bp.groups[StringName(name)]:
			out.append("#" + bp.color_of(id).to_html(false))
		return out
	return []


## Biome family traits (cold, arid...) merged into one Dictionary.
static func traits_of(bjson: Dictionary) -> Dictionary:
	var fam := String(bjson.get("family", ""))
	var t: Dictionary = (rules().get("traits", {}) as Dictionary).get(fam, {})
	var out := t.duplicate()
	out["family"] = fam
	return out


## Resolves one role token to a group name ("" when it names nothing).
static func _token(tok: String, bjson: Dictionary, cjson: Dictionary) -> String:
	var roles: Dictionary = (bjson.get("palette", {}) as Dictionary).get("roles", {})
	var bmats: Dictionary = (bjson.get("settlement", {}) as Dictionary).get("materials", {})
	var arch: Dictionary = cjson.get("architecture", {})
	var cmats: Dictionary = arch.get("materials_default", {})
	var ccols: Dictionary = arch.get("colours", {})
	var r := rules()
	if tok.begins_with("biome."):
		var k := tok.substr(6)
		match k:
			"walls":
				return String((bmats.get("walls", []) as Array)[0]) if not (bmats.get("walls", []) as Array).is_empty() else ""
			"walls1":
				var w: Array = bmats.get("walls", [])
				return String(w[1]) if w.size() > 1 else ""
			"frame", "roof":
				return String(bmats.get(k, ""))
			"stonewall", "logwall", "drift", "glowstone":
				var cands: Array = (r.get("biome_role_tokens", {}) as Dictionary).get(k, [])
				var mine: Array = []
				for v: Variant in roles.values():
					mine.append(String(v))
				for v2: Variant in bmats.get("walls", []):
					mine.append(String(v2))
				for c: Variant in cands:
					if String(c) in mine:
						return String(c)
				return ""
			_:
				return String(roles.get(k, ""))
	if tok.begins_with("culture."):
		var k2 := tok.substr(8)
		match k2:
			"walls":
				var w2: Array = cmats.get("walls", [])
				return String(w2[0]) if not w2.is_empty() else ""
			"walls1":
				var w3: Array = cmats.get("walls", [])
				return String(w3[1]) if w3.size() > 1 else ""
			"frame", "roof":
				return String(cmats.get(k2, ""))
			"door":
				var dc: Array = ccols.get("door", [])
				return String(dc[0]) if not dc.is_empty() else ""
			"banner":
				for key: String in ["felt_bands", "door", "shutters"]:
					var bc: Array = ccols.get(key, [])
					if not bc.is_empty():
						return String(bc[0])
				return ""
			"stone":
				var ms: Dictionary = arch.get("masonry", {})
				return String((r.get("culture_stone", {}) as Dictionary).get(String(ms.get("style", "ashlar")), ""))
		return ""
	return tok


## The style of one place: {pal: VoxelPalette, roles: {role: group StringName}, traits, culture, biome, masonry:
## {course, block} (voxels at 1/8 m), pitch (rise per run), motif: {finial, window, gable}, palette_ids}.
static func make(culture: String, biome: String) -> Dictionary:
	var bjson := biome_json(biome)
	var cjson := culture_json(culture)
	var r := rules()
	var shades := int(r.get("max_shades", 3))
	var pal := VoxelPalette.new(&"empty")
	pal._kit = StringName("poi_%s_%s" % [culture, biome])
	var roles := {}
	var lost := {}
	var role_def: Dictionary = r.get("roles", {})
	var fam := String(bjson.get("family", ""))
	var stone_fams: Array = r.get("stone_by_family", [])
	for role: String in role_def:
		var cands: Array = role_def[role]
		if role == "stone" and fam not in stone_fams:
			# Outside the stone lands a ruin is built of its people's masonry first.
			cands = ["culture.stone", "biome.stonewall", "ashlar"]
		var got := ""
		for c: Variant in cands:
			var g := _token(String(c), bjson, cjson)
			if g == "" or g == "none":
				continue
			if not group_hexes(g, bjson).is_empty():
				got = g
				break
		if got == "":
			lost[role] = "%s in %s finds none of %s" % [culture, biome, cands]
			got = "stone"
		roles[role] = StringName(got)
	for role2: String in roles:
		var gname: StringName = roles[role2]
		if pal.groups.has(gname):
			continue
		var hx := group_hexes(String(gname), bjson)
		if hx.size() > shades:
			hx = hx.slice(0, shades)
		var glow := role2 in ["ember", "lamp", "glow", "crystal"]
		pal.register_group(gname, hx, 0.0, glow)
	var arch: Dictionary = cjson.get("architecture", {})
	var ms: Dictionary = arch.get("masonry", {})
	var props: Dictionary = arch.get("proportions", {})
	var motifs: Dictionary = arch.get("motifs", {})
	var top := func(d: Variant, dflt: String) -> String:
		if not (d is Dictionary) or (d as Dictionary).is_empty():
			return dflt
		var best := dflt
		var bw := -1.0
		for k: String in (d as Dictionary):
			if float(d[k]) > bw:
				bw = float(d[k])
				best = k
		return best
	var pitch_deg := clampf(float(props.get("roof_pitch_deg", 45.0)), 20.0, 60.0)
	return {
		"pal": pal, "roles": roles, "lost": lost, "traits": traits_of(bjson), "culture": culture, "biome": biome,
		"masonry": {"course": clampi(int(ms.get("course", 3)) / 2 + 1, 2, 3), "block": clampi(int(ms.get("block", 6)) / 2 + 1, 3, 6)},
		"pitch": tan(deg_to_rad(pitch_deg)),
		"motif": {"finial": top.call(motifs.get("finial"), "none"), "window": top.call(motifs.get("window"), "slit"),
			"gable": top.call(motifs.get("gable"), "plain"), "arch": top.call(motifs.get("arch"), "none")},
		"palette_ids": pal._entries.size() - 1,
	}
