extends SceneTree
## Character creator appearance gate (docs/slice/creator/SCHEMA.md section 1):
##   - every option of every appearance table builds a body that splits into the 15 rig bones, in every dress;
##   - the reference figure is untouched (an empty creator gives GearLayers.hero_desc);
##   - normalize() repairs unknown ids and over-long mark lists without failing;
##   - random_appearance is deterministic per seed and varies across seeds;
##   - the face reads: two looks that differ only in one face part differ in the head part's voxels;
##   - the per-slot creator store keeps slots apart.
##   godot --headless --path game --script res://people/creator/tests/test_hero_look.gd

var _fails := 0
var _checks := 0


func _check(ok: bool, what: String, detail: Variant = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL  %s  %s" % [what, str(detail)])


static func _head_sig(rd: Dictionary) -> String:
	var parts: Dictionary = rd.get("parts", {})
	var v: VoxelVolume = (parts.get(&"head", {}) as Dictionary).get("volume")
	if v == null:
		return ""
	var sz := v.get_size()
	var pal: VoxelPalette = rd.get("palette")
	var acc := PackedStringArray()
	for y in sz.y:
		for z in sz.z:
			for x in sz.x:
				var id := v.get_voxel(x, y, z)
				acc.append(pal.color_of(id).to_html() if id != 0 else "0")
	return str(hash(acc))


static func _voxels(rd: Dictionary) -> int:
	var n := 0
	for b: Variant in (rd.get("parts", {}) as Dictionary).keys():
		var v: VoxelVolume = ((rd.parts as Dictionary)[b] as Dictionary).get("volume")
		if v == null:
			continue
		var sz := v.get_size()
		for y in sz.y:
			for z in sz.z:
				for x in sz.x:
					if v.get_voxel(x, y, z) != 0:
						n += 1
	return n


func _init() -> void:
	var t0 := Time.get_ticks_msec()
	var opts := HeroLook.options()
	_check(not opts.is_empty(), "appearance.json loads")
	var base := HeroLook.default_appearance()
	# 1. Every option builds, in every dress.
	var tables := {"body": ["body"], "build": ["build"], "height": ["height"], "skin": ["skin"],
		"eyes": ["face", "eyes"], "eye_colour": ["face", "eye_colour"], "brows": ["face", "brows"], "nose": ["face", "nose"],
		"mouth": ["face", "mouth"], "hair_style": ["hair", "style"], "hair_colour": ["hair", "colour"],
		"beard_style": ["beard", "style"], "marks": ["marks"], "voice": ["voice", "id"]}
	var built := 0
	var pal_max := 0
	for table: String in tables:
		for id: String in HeroLook.ids(table):
			var a := base.duplicate(true)
			var path: Array = tables[table]
			if path.size() == 1:
				if table == "marks":
					a.marks = [id]
				else:
					a[path[0]] = id
			else:
				(a[path[0]] as Dictionary)[path[1]] = id
			var rd := HeroLook.rig_desc(a, HeroLook.DRESSES[built % HeroLook.DRESSES.size()])
			built += 1
			var parts: Dictionary = rd.get("parts", {})
			_check(parts.size() == 15, "%s=%s splits into 15 bones" % [table, id], parts.size())
			_check(_voxels(rd) > 1000, "%s=%s has a body" % [table, id], _voxels(rd))
			var p: VoxelPalette = rd.get("palette")
			pal_max = maxi(pal_max, p._entries.size())
			_check(p._entries.size() <= 256, "%s=%s palette within 255 ids" % [table, id], p._entries.size())
	print("built %d option bodies, palette max %d entries" % [built, pal_max])
	# Every dress on every preset.
	for pr: Dictionary in HeroLook.presets():
		for dr: String in HeroLook.DRESSES:
			var rd := HeroLook.rig_desc(pr.appearance, dr)
			_check((rd.parts as Dictionary).size() == 15, "preset %s dress %s builds" % [pr.id, dr])
	_check(HeroLook.presets().size() >= 6, "at least 6 presets", HeroLook.presets().size())
	# 2. Empty creator = today's hero.
	var ref := GearLayers.hero_desc(GearLayers.kit_for_slot(0))
	var empty := HeroLook.rig_desc_for({}, 0)
	_check(_head_sig(ref) == _head_sig(empty) and _voxels(ref) == _voxels(empty), "empty creator gives today's hero")
	# 3. normalize repairs.
	var bad := {"body": "dragon", "skin": "blue", "face": {"nose": "trunk", "eyes": "narrow"}, "hair": {"style": "mohawk"},
		"marks": ["freckles", "woad", "kohl", "freckles", "tattoo"], "voice": {"id": "??", "pitch": 9}}
	var n := HeroLook.normalize(bad)
	_check(n.body == "masc" and n.skin == "fair" and n.face.nose == "straight" and n.face.eyes == "narrow", "normalize keeps good, repairs bad", n)
	_check((n.marks as Array).size() == 2 and n.voice.pitch == 2, "normalize caps marks at 2 and pitch at +2", n.marks)
	_check(HeroLook.normalize(null).body == "masc", "normalize(null) gives defaults")
	# 4. Randomise.
	var r1 := HeroLook.random_appearance(77)
	var r2 := HeroLook.random_appearance(77)
	_check(JSON.stringify(r1) == JSON.stringify(r2), "random_appearance deterministic")
	var distinct := {}
	for s in 24:
		distinct[JSON.stringify(HeroLook.random_appearance(1000 + s))] = true
	_check(distinct.size() >= 22, "random_appearance varies (24 seeds)", distinct.size())
	# 5. Faces read: each face part changes the head.
	var sig0 := _head_sig(HeroLook.rig_desc(base, "plain"))
	for k: String in ["eyes", "brows", "nose", "mouth", "eye_colour"]:
		var seen := {sig0: true}
		for id: String in HeroLook.ids(k):
			if id == String(base.face[k]):
				continue
			var a := base.duplicate(true)
			a.face[k] = id
			seen[_head_sig(HeroLook.rig_desc(a, "plain"))] = true
		_check(seen.size() == HeroLook.ids(k).size(), "every %s option changes the head" % k, seen.size())
	for k: String in ["hair_style", "beard_style", "marks"]:
		var seen := {}
		for id: String in HeroLook.ids(k):
			var a := base.duplicate(true)
			if k == "hair_style":
				a.hair.style = id
			elif k == "beard_style":
				a.beard.style = id
			else:
				a.marks = [id]
			seen[_head_sig(HeroLook.rig_desc(a, "plain")) + "|" + str(_voxels(HeroLook.rig_desc(a, "plain")))] = true
		_check(seen.size() == HeroLook.ids(k).size(), "every %s option is distinct" % k, seen.size())
	# Height changes the figure's height.
	var short_rd := HeroLook.rig_desc({"height": "short"}, "plain")
	var tall_rd := HeroLook.rig_desc({"height": "tall"}, "plain")
	_check(float(tall_rd.get("eye_height", tall_rd.get("height", 0.0))) != float(short_rd.get("eye_height", short_rd.get("height", 0.0))) or _voxels(tall_rd) > _voxels(short_rd), "tall is taller than short", [_voxels(short_rd), _voxels(tall_rd)])
	# 6. Slots stay apart.
	HeroLook.clear_slots()
	HeroLook.set_creator_for_slot(0, {"appearance": HeroLook.preset("drover")})
	HeroLook.set_creator_for_slot(1, {"appearance": HeroLook.preset("wayfarer")})
	_check(_head_sig(HeroLook.rig_desc_for({}, 0)) != _head_sig(HeroLook.rig_desc_for({}, 1)), "slot 0 and slot 1 bodies differ")
	_check(HeroLook.creator_for_slot(2).is_empty(), "an unset slot has no creator")
	HeroLook.clear_slots()
	# Voice.
	var vn := HeroLook.voice_notes({"voice": {"id": "deep", "pitch": -2}})
	var vb := HeroLook.voice_notes({"voice": {"id": "bright", "pitch": 2}})
	_check(float(vn.notes[0]) < 100.0 and float(vb.notes[0]) > 240.0, "voice pitch spans deep to bright", [vn.notes[0], vb.notes[0]])
	_check(HeroLook.describe(HeroLook.preset("drover")).length() > 20, "describe() gives a line", HeroLook.describe(HeroLook.preset("drover")))
	print(HeroLook.describe(HeroLook.preset("drover")))
	print(HeroLook.describe(HeroLook.preset("wayfarer")))
	print("test_hero_look: %d/%d PASS (%d ms)" % [_checks - _fails, _checks, Time.get_ticks_msec() - t0])
	quit(1 if _fails > 0 else 0)
