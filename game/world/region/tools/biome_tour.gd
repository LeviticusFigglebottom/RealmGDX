extends "res://world/region/tools/nature_tour.gd"
## Every biome seen on a real screen: one near picture and one wide one of each, by the hour that suits it. Six starts bring
## all of them (GROUPS); a start's land is asked for with its own knobs, so each biome of the group has room in it.
##   REALM_REGION=1 godot --path game --script res://world/region/tools/biome_tour.gd -- group=<0..5> out=<dir> [ids=a,b] [dry=1]
## road=1 takes a third picture of each: its road from a walker's eye, where the land has one. nowide=1 leaves the wide one out.
## snowroad=1 takes the two roads of the land on which most snow lies.
## dry=1 names the places and takes no picture (headless). "MISS <id>" is a biome of the group that the land did not get.
## Group 5 stands on the coast in the registry, and an inland valley has none: it needs a data folder in which those five
## ask for no coast (REALM_DATA_DIR); no player meets them as the game is, and its pictures say so in their names.

const RULES := {"biomes.climate_fidelity": 0.0, "biomes.target_count": 7}
const OVERLAYS := ["warscar", "blighted_land", "oasis", "skyshard_reach"]
const GROUPS := [
	["temperate_meadow", "mixed_forest", "birch_hills", "blossom_vale", "lakeland", "chalk_downs"],
	["deepwood", "witchwood", "fen", "highland_moor", "pine_upland", "necropolis_plain", "blighted_land"],
	["alpine", "glacier", "tundra", "taiga", "crystal_barrens", "skyshard_reach"],
	["desert_dunes", "badlands", "redrock_canyon", "savanna", "steppe", "oasis"],
	["jungle", "karst", "fungal_forest", "ashlands", "obsidian_fields", "warscar"],
	["archipelago", "coastal_cliffs", "mangrove", "river_delta", "salt_marsh"]]
const DAY := 12.5
const DUSK := 18.7
const NIGHT := 22.3
## id: [near kind, wide kind, hour, the wide eye's height]. Kinds are nature_tour's; "water" stands on a bank and looks along
## it; "open" is the biome's purest ground down its most open side (the nature lane's list, 2026-12-23).
const PLACES := {
	"deepwood": ["inside", "edge", DAY, 7.0], "taiga": ["inside", "edge", DUSK, 7.0], "jungle": ["inside", "edge", DAY, 9.0],
	"fungal_forest": ["inside", "edge", NIGHT, 6.0], "witchwood": ["inside", "edge", NIGHT, 6.0], "mangrove": ["water", "edge", DAY, 7.0],
	"lakeland": ["water", "water", DAY, 9.0], "river_delta": ["water", "water", DAY, 12.0], "oasis": ["water", "water", DAY, 12.0],
	"fen": ["water", "edge", DUSK, 7.0], "salt_marsh": ["water", "water", DUSK, 9.0], "archipelago": ["water", "open", DAY, 26.0],
	"coastal_cliffs": ["water", "open", DAY, 20.0], "temperate_meadow": ["meadow", "open", DAY, 9.0], "birch_hills": ["inside", "edge", DAY, 6.0],
	"blossom_vale": ["inside", "edge", DAY, 6.0], "mixed_forest": ["walk", "edge", DAY, 8.0], "pine_upland": ["inside", "edge", DUSK, 7.0],
	"karst": ["meadow", "open", DAY, 14.0], "chalk_downs": ["meadow", "open", DAY, 12.0], "badlands": ["meadow", "open", DUSK, 12.0],
	"redrock_canyon": ["meadow", "open", DUSK, 12.0], "highland_moor": ["meadow", "open", DAY, 10.0], "desert_dunes": ["meadow", "open", DUSK, 9.0],
	"savanna": ["meadow", "edge", DUSK, 5.0], "crystal_barrens": ["meadow", "open", NIGHT, 9.0], "obsidian_fields": ["meadow", "open", DUSK, 10.0],
	"ashlands": ["meadow", "open", DUSK, 10.0], "skyshard_reach": ["meadow", "open", DAY, 16.0], "necropolis_plain": ["meadow", "open", NIGHT, 7.0],
	"warscar": ["meadow", "open", DUSK, 8.0], "blighted_land": ["meadow", "open", DUSK, 8.0], "alpine": ["meadow", "open", DAY, 16.0],
	"glacier": ["meadow", "open", DAY, 14.0], "steppe": ["meadow", "open", DUSK, 9.0], "tundra": ["meadow", "open", DAY, 9.0]}

var _group: Array = GROUPS[0]
var _dry := false
var _hour := -1.0
var _made_up := false


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("group="):
			var g := clampi(a.get_slice("=", 1).to_int(), 0, GROUPS.size() - 1)
			_group = GROUPS[g]
			_made_up = g == GROUPS.size() - 1
		elif a == "dry=1":
			_dry = true
	_want["water"] = 1                       # region_tour's hook for a list made from the design
	for k: String in RULES:
		_sets.append([k, RULES[k]])
	_sets.append(["biomes.enabled", ["temperate_meadow"] + _group if not _group.has("temperate_meadow") else _group])      # folk must be able to live there
	for id: String in _group:
		if OVERLAYS.has(id):                 # laid over a host by a draw: here it is sure to come
			_sets.append(["biomes.overlay_rate", 4.0])
			_sets.append(["biomes.weights", {id: 10.0}])
	await super._run()


func _water_shots(d: RegionDesign, _n: int) -> Array:
	var only: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("hour="):             # all at this hour, instead of the one that suits each
			_hour = a.trim_prefix("hour=").to_float()
		if a.begins_with("ids="):
			only = a.substr(4).split(",", false)
	var by := {}                              # "biome|kind" -> shot
	for s: Dictionary in nature_shots(d):
		by["%s|%s" % [s["biome"], s["kind"]]] = s
	for s: Dictionary in biome_shots(d):
		var nm := String(s["name"])
		if nm.ends_with("_eye"):
			by["%s|open" % nm.trim_suffix("_eye")] = s
	_bank_shots(d, by)
	var road := OS.get_cmdline_user_args().has("road=1")
	var nowide := OS.get_cmdline_user_args().has("nowide=1")
	var out: Array = []
	for id: String in _group:
		if not only.is_empty() and not only.has(id):
			continue
		var p: Array = PLACES[id]
		if road:
			var w: Dictionary = by.get("%s|walk" % id, {})
			if w.is_empty():
				print("biome_tour: MISS a road in %s" % id)
			else:
				out.append({"name": "%s_road" % id, "at": w["at"], "look": w["look"], "hour": p[2] if _hour < 0.0 else _hour, "h": EYE_WALK, "lh": 0.4, "note": "road %s" % w["note"]})
				if _dry:
					print("biome_tour: PLACE %s_road at %s look %s" % [id, w["at"], w["look"]])
		for wide: bool in ([false] if nowide else [false, true]):
			var kind := ""
			for k: String in [String(p[1 if wide else 0]), "open" if wide else "inside", "edge", "meadow", "open"]:
				if by.has("%s|%s" % [id, k]):
					kind = k
					break
			if kind == "":
				print("biome_tour: MISS %s (the land has %s)" % [id, d.biome_ids])
				break
			var s: Dictionary = by["%s|%s" % [id, kind]]
			var at: Vector2 = s["at"]
			var to: Vector2 = s["look"]
			if wide:                           # a step back from where the near one stood, and up
				var u := (to - at).normalized()
				at -= u * (12.0 if kind != "water" else 4.0)
				to = at + u * 75.0
			var row := {"name": "%s%s_%s" % ["NOT_IN_GAME_" if _made_up else "", id, "wide" if wide else "near"], "at": at, "look": to, "hour": p[2] if _hour < 0.0 else _hour,
				"h": float(p[3]) if wide else EYE_WALK, "lh": 2.0 if wide else 1.4, "note": "%s %s" % [kind, s.get("note", "")]}
			out.append(row)
			if wide and kind == "water":            # and from a height, over where the shown blocks end
				var up := row.duplicate()
				up.merge({"name": "%s_high" % id, "h": 34.0, "look": at + (to - at) * 2.4, "lh": 0.0}, true)
				out.append(up)
			if _dry:
				print("biome_tour: PLACE %s at %s look %s hour %.1f %s" % [row["name"], at, to, p[2], row["note"]])
	if OS.get_cmdline_user_args().has("bank=1"):       # and on a bank of each, along its water
		for id2: String in _group:
			var b: Dictionary = by.get("%s|water" % id2, {})
			if not b.is_empty() and (only.is_empty() or only.has(id2)):
				out.append({"name": "%s_bank" % id2, "at": b["at"], "look": b["look"], "hour": PLACES[id2][2] if _hour < 0.0 else _hour, "h": EYE_WALK + 1.0, "lh": 0.2, "note": b["note"]})
	if OS.get_cmdline_user_args().has("snowroad=1"):
		out.append_array(_snow_roads(d))
	return [] if _dry else out


## The snowiest thirty metres of road of each biome, the two with the most, from a walker's eye looking along them.
func _snow_roads(d: RegionDesign) -> Array:
	var best := {}
	for id: Variant in d.road_splines:
		var poly: PackedVector2Array = d.road_splines[id]
		for i in range(4, poly.size() - 8, 2):
			var p := poly[i]
			if maxf(absf(p.x), absf(p.y)) < 330.0 or maxf(absf(p.x), absf(p.y)) > d.half - 90.0 or d.pads_height(p.x, p.y, -999.0) != -999.0:
				continue
			var j := i
			while j < poly.size() - 1 and poly[j].distance_to(p) < 30.0:
				j += 1
			var lies := 0.0
			for k in range(i, j + 1):
				for off: Vector2 in [Vector2(2.6, 0), Vector2(-2.6, 0), Vector2(0, 2.6), Vector2(0, -2.6)]:
					var q := poly[k] + off
					lies += _rg.look.snow_at(q.x, d.design_height(q.x, q.y), q.y, 1) / (4.0 * float(j + 1 - i))
			var b := d.biome_at(p.x, p.y)
			if lies > float((best.get(b, [0.05]) as Array)[0]):
				best[b] = [lies, p, poly[j]]
	var ks := best.keys()
	ks.sort_custom(func(a: String, b: String) -> bool: return float(best[a][0]) > float(best[b][0]))
	var out: Array = []
	for k: String in ks.slice(0, 2):
		var r: Array = best[k]
		out.append({"name": "%s_snowroad" % k, "at": r[1], "look": r[2], "hour": DAY if _hour < 0.0 else _hour, "h": EYE_WALK, "lh": 0.4, "note": "snow %.2f" % float(r[0])})
		if _dry:
			print("biome_tour: PLACE %s_snowroad at %s look %s snow %.2f" % [k, r[1], r[2], r[0]])
	return out


## A dry stand on a bank with water along the view, one for each biome of the land, in its purest reach.
func _bank_shots(d: RegionDesign, by: Dictionary) -> void:
	var best := {}
	var lim := d.half - 80.0
	var z := -lim
	while z <= lim:
		var x := -lim
		while x <= lim:
			var p := Vector2(x, z)
			x += 14.0
			if maxf(absf(p.x), absf(p.y)) < 330.0 or d.water_at(p.x, p.y) > -900.0 or d.pads_height(p.x, p.y, -999.0) != -999.0:
				continue
			for k in 12:
				var u := Vector2.from_angle(TAU * float(k) / 12.0)
				var side := p + u.rotated(-1.2) * 9.0
				if d.water_at(side.x, side.y) < -900.0:
					continue
				var wet := 0.0
				for r: float in [12.0, 20.0, 30.0, 42.0]:
					var q := p + u.rotated(-0.35) * r
					wet += 0.25 if d.water_at(q.x, q.y) > -900.0 else 0.0
				var w := d.biome_weights(p.x, p.y)
				var top := 0
				for b in w.size():
					if w[b] > w[top]:
						top = b
				var sc := w[top] * wet
				if sc > float((best.get(top, [0.2]) as Array)[0]):
					best[top] = [sc, p, p + u.rotated(-0.3) * 34.0]
		z += 14.0
	for b: int in best:
		var r: Array = best[b]
		by["%s|water" % d.biome_ids[b]] = {"at": r[1], "look": r[2], "note": "water %.2f" % r[0]}
