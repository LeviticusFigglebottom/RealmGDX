class_name FantasyThemeAdapter
extends RefCounted
## Adapter binding canonical `DataRoot` Fantasy theme JSON files into `ThemeRegistry` & `ThemePlannerCore`,
## plus Fantasy medium-specific structure ops registered dynamically via `ThemeOpRegistry`.

const PACK_ID := "fantasy"
const _Self := preload("res://themes/fantasy/fantasy_adapter.gd")


static func build_pack() -> Dictionary:
	var lexicon := _load_dict("themes/fantasy/dialogue/lexicon.json")
	var q_nouns := _load_dict("themes/fantasy/quests/nouns.json")
	var q_text := _load_dict("themes/fantasy/quests/text_kinds.json")
	var m_schools := _load_dict("themes/fantasy/magic/schools.json")
	var s_types := _load_dict("themes/fantasy/structures/types.json")
	var greetings := _load_dict("themes/fantasy/dialogue/greeting.json")
	var ui_hearth := _load_dict("themes/fantasy/ui/hearthfolk.json")

	var repo_files_loaded: Array[String] = []
	for pair: Array in [
		["themes/fantasy/dialogue/lexicon.json", lexicon],
		["themes/fantasy/quests/nouns.json", q_nouns],
		["themes/fantasy/quests/text_kinds.json", q_text],
		["themes/fantasy/magic/schools.json", m_schools],
		["themes/fantasy/structures/types.json", s_types],
		["themes/fantasy/dialogue/greeting.json", greetings],
		["themes/fantasy/ui/hearthfolk.json", ui_hearth],
	]:
		if not (pair[1] as Dictionary).is_empty():
			repo_files_loaded.append(String(pair[0]))

	# Pull currency from canonical lexicon.json
	var lex_cur: Dictionary = lexicon.get("currency", {})
	var major_pair: Array = lex_cur.get("major", ["copper", "coppers"])   # the one money word (docs/cloud/x/VOICE.md)
	var minor_pair: Array = lex_cur.get("minor", major_pair)

	# Pull real Fantasy magic schools from canonical magic/schools.json
	var raw_schools: Dictionary = m_schools.get("schools", {})
	var raw_forms: Dictionary = m_schools.get("forms", {})
	var schools_out: Dictionary = {}
	var allowed_subs: Array[String] = ["heat", "cold", "charge", "water", "earth", "sanctity", "mind"]
	for sub: String in allowed_subs:
		var src: Dictionary = raw_schools.get(sub, {})
		schools_out[sub] = {
			"school": String(src.get("school", sub.capitalize())),
			"substance": String(src.get("substance", sub.capitalize())),
			"practitioner": String(src.get("practitioner", "mage")),
			"instrument": String(src.get("glyph", "runed focus")),
			"base_cost": 14 if sub != "sanctity" else 12,
		}
	var forms_out: Dictionary = {}
	for fk: String in ["touch", "bolt", "cone", "ward"]:
		var fsrc: Dictionary = raw_forms.get(fk, {})
		forms_out[fk] = {
			"name": String(fsrc.get("name", fk.capitalize())),
			"verb": String(fsrc.get("verb", "cast")),
		}

	# Pull structure names/blurbs from canonical structures/types.json
	var stypes_map: Dictionary = s_types.get("types", {})
	var cottage_src: Dictionary = stypes_map.get("cottage", {"name": "Timber Cottage", "blurb": "Half-timbered village home."})
	var tavern_src: Dictionary = stypes_map.get("tavern", {"name": "Market Tavern", "blurb": "Alehouse and common hall."})
	var chapel_src: Dictionary = stypes_map.get("chapel", {"name": "Stone Chapel", "blurb": "A small house of the gods for a village."})

	# Pull role nouns from canonical lexicon.json
	var lex_roles: Dictionary = lexicon.get("roles", {})
	var role_labels: Dictionary = {
		"ruler": _first_str((lex_roles.get("role.ruler", {}) as Dictionary).get("noun", ["sovereign"]), "sovereign"),
		"official": _first_str((lex_roles.get("role.official", {}) as Dictionary).get("noun", ["reeve"]), "reeve"),
		"priest": _first_str((lex_roles.get("role.priest", {}) as Dictionary).get("noun", ["priest"]), "priest"),
		"merchant": _first_str((lex_roles.get("role.merchant", {}) as Dictionary).get("noun", ["merchant"]), "merchant"),
		"artisan": _first_str((lex_roles.get("role.artisan", {}) as Dictionary).get("noun", ["smith"]), "smith"),
		"guard": _first_str((lex_roles.get("role.guard", {}) as Dictionary).get("noun", ["watchman"]), "watchman"),
	}

	var q_shortage_rumours: Array = (((q_text.get("kinds", {}) as Dictionary).get("shortage", {}) as Dictionary).get("rumour", {}) as Dictionary).get("mid", [])
	var sample_shortage_rumour := "Folk are queuing for bread before dawn at {place}."
	if not q_shortage_rumours.is_empty():
		sample_shortage_rumour = String(q_shortage_rumours[0]).replace("#place#", "{place}").replace("#good#", "{good}")

	# Use canonical Hearthfolk UI skin from DataRoot if present, else fallback spec
	var ui_skin: Dictionary = ui_hearth.duplicate(true) if not ui_hearth.is_empty() else UiSkin.get_skin_spec("hearthfolk")

	return {
		"id": PACK_ID,
		"name": "Fantasy: Realm",
		"description": "Castles, cobbled roads and old kingdoms.",
		"format": "realm-theme-pack/1",
		"ops_module": "res://themes/fantasy/fantasy_adapter.gd",
		"repo_source_dir": DataRoot.path("themes/fantasy"),
		"repo_files_loaded": repo_files_loaded,
		"ui_skin": ui_skin,
		"currency": {
			"mode": "coin",
			"numeraire_kind": "unit",
			"numeraire_value": 1.0,
			"unit_singular": String(major_pair[0]),
			"unit_plural": String(major_pair[1]),
			"minor_singular": String(minor_pair[0]),
			"minor_plural": String(minor_pair[1]),
			"slang": lex_cur.get("slang", ["coin", "brass"]),
		},
		"goods": {
			"items": [
				{"index": 0, "core_token": "STAPLE", "role": "food", "id": "grain", "name": "Grain", "unit": "sack", "tags": ["food"]},
				{"index": 1, "core_token": "FARE", "role": "fare", "id": "meat_fish", "name": "Salt Pork & Fish", "unit": "barrel", "tags": ["food"]},
				{"index": 2, "core_token": "FUEL", "role": "fuel", "id": "firewood", "name": "Firewood & Charcoal", "unit": "cord", "tags": ["fuel"]},
				{"index": 3, "core_token": "BUILD", "role": "build", "id": "timber_stone", "name": "Seasoned Timber & Stone", "unit": "cartload", "tags": ["build"]},
				{"index": 4, "core_token": "METAL", "role": "ore", "id": "iron", "name": "Pig Iron", "unit": "ingot", "tags": ["metal"]},
				{"index": 5, "core_token": "TOOL", "role": "tools", "id": "tools_weapons", "name": "Iron Blades & Tools", "unit": "crate", "tags": ["tool", "military"]},
				{"index": 6, "core_token": "CLOTH", "role": "textile", "id": "cloth", "name": "Woven Wool Cloth", "unit": "bolt", "tags": ["cloth"]},
				{"index": 7, "core_token": "LUXURY", "role": "prestige", "id": "luxury", "name": "Spiced Wine & Silk", "unit": "chest", "tags": ["luxury"]},
			],
		},
		"world_terms": {
			"polity": "kingdom",
			"polity_plural": "kingdoms",
			"leader": "king",
			"settlement": "market town",
			"rule_system": "royal policy",
			"shelter": "cottage",
			"dwelling": "tavern hall",
			"shrine": "chapel",
		},
		"polities": {
			"config": {
				"polity_term": "kingdom",
				"leader_term": "king",
				"government_kind": "monarchy",
				"migration_bias": 0.15,
				"fission_threshold": 0.90,
				"settlement_permanence": 0.92,
			},
			"polity_names": ["Kingdom of Oakhaven", "Barony of Harrowmere", "Crownlands of Aldford", "Free Hold of Millbrook"],
			"leader_names": ["King Aldric", "Baroness Isolde", "Lord Godefroy", "Reeve Thomas"],
			"place_names": ["Oakhaven", "Harrowmere", "Aldford", "Millbrook", "Briarwick"],
		},
		"policies": {
			"rule_term": "policy",
			"rule_plural": "policies",
			"by_core_rule": {
				"rule_hearth_sanctity": {
					"id": "hearth_tax_edict",
					"title": "Hearth-Tax & Chimney Edict",
					"world_surface": "Bailiff's notice board and toll-post at the market cross",
					"enforcer_role": "reeve",
					"proclamation": "By Royal Seal: every burning hearth pays its silver due to the Crown.",
				},
				"rule_seasonal_harvest": {
					"id": "royal_forest_charter",
					"title": "Royal Forest & Game Charter",
					"world_surface": "King's Forester boundary stones and poached-game gibbet",
					"enforcer_role": "watchman",
					"proclamation": "Let no commoner fell timber or snare venison in the King's woods.",
				},
				"rule_kin_oath": {
					"id": "fealty_oath_statute",
					"title": "Statute of Sworn Fealty",
					"world_surface": "Herald's proclamation on the guildhall steps",
					"enforcer_role": "knight",
					"proclamation": "Oath-breakers forfeit iron, land, and standing before the Crown court.",
				},
			},
		},
		"magic": {
			"practice_name": "Arcane & Litany Magic",
			"practitioner_title": "mage",
			"resource_name": "mana",
			"allowed_substances": allowed_subs,
			"schools": schools_out,
			"forms": forms_out,
		},
		"structures": {
			"anchor_roles": {"entrance": "oak_door", "hearth": "stone_chimney"},
			"role_to_type": {
				"shelter": "timber_cottage",
				"dwelling": "market_tavern",
				"shrine": "stone_chapel",
			},
			"types": {
				"timber_cottage": {
					"role": "shelter",
					"name": String(cottage_src.get("name", "Timber Cottage")),
					"blurb": String(cottage_src.get("blurb", "Half-timbered village home.")),
					"lot_size": [96, 72, 96],
					"ops": [
						{"op": "ground_pad", "params": {"sx": 96, "sz": 96, "cleared_radius": 34.0}},
						{"op": "framed_cottage", "params": {"x": 20, "z": 18, "w": 56, "d": 48, "wall_h": 34, "roof_h": 18, "is_tavern": false}},
						{"op": "storage_cache", "params": {"x": 6, "z": 66, "w": 10, "d": 8}},
						{"op": "canopy_tree", "params": {"x": 82, "z": 16, "height": 20, "crown_r": 7.0}},
					],
				},
				"market_tavern": {
					"role": "dwelling",
					"name": String(tavern_src.get("name", "Market Tavern")),
					"blurb": String(tavern_src.get("blurb", "Alehouse and common hall.")),
					"lot_size": [96, 72, 96],
					"ops": [
						{"op": "ground_pad", "params": {"sx": 96, "sz": 96, "cleared_radius": 38.0}},
						{"op": "framed_cottage", "params": {"x": 16, "z": 16, "w": 64, "d": 52, "wall_h": 35, "roof_h": 19, "is_tavern": true}},
						{"op": "canopy_tree", "params": {"x": 10, "z": 12, "height": 18, "crown_r": 6.0}},
					],
				},
				"stone_chapel": {
					"role": "shrine",
					"name": String(chapel_src.get("name", "Stone Chapel")),
					"blurb": String(chapel_src.get("blurb", "Village house of prayer.")),
					"lot_size": [104, 76, 104],
					"ops": [
						{"op": "ground_pad", "params": {"sx": 104, "sz": 104, "cleared_radius": 38.0}},
						{"op": "masonry_chapel", "params": {"x": 26, "z": 18, "w": 52, "d": 56, "wall_h": 36, "roof_h": 18}},
						{"op": "canopy_tree", "params": {"x": 12, "z": 16, "height": 20, "crown_r": 6.5}},
					],
				},
			},
		},
		"dialogue": {
			"roles": role_labels,
			"templates": {
				"greeting": [
					"Well met in {place}! I am {speaker}, {role} of {polity}.",
					"Good day, traveller. Spend your {numeraire} at the tavern before dusk.",
					"Peace upon you in {place}. Have you news from the King's high road?",
				],
				"trade": [
					"Price of {good} stands at {ratio} {numeraire} on the market board today.",
					"Bring honest silver and copper and we'll talk {good} at the {place} smithy.",
					"Caravans brought fresh {good} into {place}; coin is moving briskly.",
				],
				"policy": [
					"The bailiff nailed '{rule}' to the chapel post this morning.",
					"Mind the {rule_term} of {polity}: '{rule}' brings the watch quickly.",
				],
				"rumour": [
					sample_shortage_rumour,
					"Word in the {place} tavern says a knight rides north for {polity}.",
					"The chapel priest warns that wild mana stirred outside {place}.",
				],
			},
		},
		"quests": {
			"kinds": {
				"shortage": {
					"titles": ["Grain & Supply Relief for {place}", "Empty Bins at {place} Market"],
					"briefs": [
						"The {role} of {place} offers coin for a cartload of {good} before the market collapses.",
						"A dearth of {good} grips {polity}; deliver stock to the {place} granary.",
					],
					"approaches": ["escort merchant caravan", "deliver goods to market cross", "petition the reeve"],
				},
				"feud": {
					"titles": ["Bad Blood in {polity}", "The Tavern Brawl of {place}"],
					"briefs": [
						"Two noble houses in {place} sharpen swords over '{rule}'; mediate before blood spills.",
						"A boundary feud near {place} threatens {polity}'s peace and tax peace.",
					],
					"approaches": ["mediate before the chapel", "expose the agitator", "enforce the King's writ"],
				},
				"threat": {
					"titles": ["Raiders on the {place} Road", "Beasts Beyond the Village Wall"],
					"briefs": [
						"Outlaws raided a wagon carrying {good} near {place}; the watch posts a silver bounty.",
						"Clear the threat stalking {place} before caravans abandon {polity}.",
					],
					"approaches": ["lead the watch", "parley with the brigands", "fortify the road"],
				},
				"lost_item": {
					"titles": ["The Stolen Guild Seal of {place}", "Missing Silver Reliquary"],
					"briefs": [
						"Thieves lifted a consecrated relic from the {place} chapel; recover it for {speaker}.",
					],
					"approaches": ["track the cutpurse", "ransom with coin", "alert the bailiff"],
				},
			},
		},
		"palettes": {
			"groups": {
				"ground": {"hex": ["#5c7c2c", "#66882f", "#4f6e26", "#739436"], "sway": 0.0, "glow": false, "surface": 10.0},
				"soil": {"hex": ["#8a6a44", "#7d5f3c", "#96774f"], "sway": 0.0, "glow": false, "surface": 6.0},
				"moss": {"hex": ["#3c5a22", "#4a6a28"], "sway": 0.0, "glow": false, "surface": 10.0},
				"stone_primary": {"hex": ["#9a9286", "#8a8276", "#7a7268", "#a49c8e"], "sway": 0.0, "glow": false, "surface": 2.0},
				"stone_dark": {"hex": ["#5a554e", "#4e4943", "#68625a"], "sway": 0.0, "glow": false, "surface": 2.0},
				"brick": {"hex": ["#8e4a30", "#7c3f28", "#9c5638", "#6c3622"], "sway": 0.0, "glow": false, "surface": 2.0},
				"wood_primary": {"hex": ["#7a5534", "#6c4a2c", "#86603c"], "sway": 0.0, "glow": false, "surface": 3.0},
				"wood_dark": {"hex": ["#3e2c1e", "#30221a", "#4c3826"], "sway": 0.0, "glow": false, "surface": 3.0},
				"wall_infill": {"hex": ["#e2d6bc", "#d8cba8", "#ece4d2"], "sway": 0.0, "glow": false, "surface": 2.0},
				"roof_thatch": {"hex": ["#c4a256", "#b08e44", "#9c7c38", "#d0ae62"], "sway": 0.0, "glow": false, "surface": 7.0},
				"roof_slate": {"hex": ["#4e545c", "#434950", "#5a6068", "#383d44"], "sway": 0.0, "glow": false, "surface": 2.0},
				"cover_primary": {"hex": ["#c8bc9c", "#b8ac8c"], "sway": 0.0, "glow": false, "surface": 7.0},
				"cover_secondary": {"hex": ["#7c5838", "#6c4c30"], "sway": 0.0, "glow": false, "surface": 7.0},
				"accent": {"hex": ["#9c3428", "#b24232"], "sway": 0.0, "glow": false, "surface": 7.0},
				"foliage": {"hex": ["#3f6a24", "#4a7a2a", "#355c1f"], "sway": 0.0, "glow": false, "surface": 1.0},
				"ash": {"hex": ["#5a554e", "#6a6660"], "sway": 0.0, "glow": false, "surface": 6.0},
				"ember": {"hex": ["#ffd27a", "#ffb84d", "#ffe08a"], "sway": 0.0, "glow": true, "surface": 0.0},
			},
		},
	}


static func register_into(registry: ThemeOpRegistry) -> Dictionary:
	var r1 := registry.register_op(&"framed_cottage", Callable(_Self, "op_framed_cottage"), {
		"pack_id": PACK_ID,
		"doc": "Half-timbered medieval cottage or market tavern on Masonry ashlar plinth with walkable 16x32 oak portal.",
	})
	var r2 := registry.register_op(&"masonry_chapel", Callable(_Self, "op_masonry_chapel"), {
		"pack_id": PACK_ID,
		"doc": "Dressed-ashlar stone chapel with buttresses, pitched slate roof, lancet glass, and belfry spirelet.",
	})
	return {
		"ok": bool(r1.get("ok", false)) and bool(r2.get("ok", false)),
		"pack_id": PACK_ID,
		"registered": ["framed_cottage", "masonry_chapel"],
	}


static func unregister_from(registry: ThemeOpRegistry) -> int:
	return registry.unregister_pack(PACK_ID)


static func op_framed_cottage(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var bx := int(p.get("x", 20))
	var by := c.ground_y
	var bz := int(p.get("z", 18))
	var w := int(p.get("w", 56))
	var d := int(p.get("d", 48))
	var wall_h := int(p.get("wall_h", 34))
	var roof_h := int(p.get("roof_h", 18))
	var is_tavern := bool(p.get("is_tavern", false))
	var roof_role := "roof_slate" if is_tavern else "roof_thatch"

	# Stepped Masonry ashlar plinth foundation + level interior plank floor (y = by + 1)
	for y in range(by, by + 4):
		for z in range(bz - 1, bz + d + 1):
			for x in range(bx - 1, bx + w + 1):
				if y <= by + 1 or x <= bx or x >= bx + w - 1 or z <= bz or z >= bz + d - 1:
					c.set_masonry(x, y, z, &"ashlar", &"stone_primary")
	c.fill_box(bx + 1, by + 1, bz + 1, bx + w - 2, by + 1, bz + d - 2, "wood_primary", "wood_primary")

	# Walls: lower brick/stone wainscot + plaster infill + dark oak frame
	var wall_y0 := by + 2
	var wall_y1 := wall_y0 + wall_h - 1
	for y in range(wall_y0, wall_y1 + 1):
		var lower := is_tavern and y < wall_y0 + 10
		for x in range(bx, bx + w):
			if lower:
				c.set_masonry(x, y, bz, &"brick", &"brick")
				c.set_masonry(x, y, bz + d - 1, &"brick", &"brick")
			else:
				c.set_role(x, y, bz, "wall_infill", "cover_primary")
				c.set_role(x, y, bz + d - 1, "wall_infill", "cover_primary")
			c.set_role(x, y, bz + 1, "wall_infill", "cover_primary")
			c.set_role(x, y, bz + d - 2, "wall_infill", "cover_primary")
		for z in range(bz, bz + d):
			if lower:
				c.set_masonry(bx, y, z, &"brick", &"brick")
				c.set_masonry(bx + w - 1, y, z, &"brick", &"brick")
			else:
				c.set_role(bx, y, z, "wall_infill", "cover_primary")
				c.set_role(bx + w - 1, y, z, "wall_infill", "cover_primary")
			c.set_role(bx + 1, y, z, "wall_infill", "cover_primary")
			c.set_role(bx + w - 2, y, z, "wall_infill", "cover_primary")

	# Vertical timber bay posts & horizontal sill/mid/plate beams
	var post_xs: Array[int] = [bx, bx + w / 3, bx + (w * 2) / 3, bx + w - 1]
	for px: int in post_xs:
		c.fill_box(px, wall_y0, bz, px + 1, wall_y1, bz, "wood_dark", "wood_primary")
		c.fill_box(px, wall_y0, bz + d - 1, px + 1, wall_y1, bz + d - 1, "wood_dark", "wood_primary")
	for pz: int in [bz, bz + d / 2, bz + d - 1]:
		c.fill_box(bx, wall_y0, pz, bx, wall_y1, pz, "wood_dark", "wood_primary")
		c.fill_box(bx + w - 1, wall_y0, pz, bx + w - 1, wall_y1, pz, "wood_dark", "wood_primary")
	for beam_y: int in [wall_y0, wall_y0 + wall_h / 2, wall_y1]:
		c.fill_box(bx, beam_y, bz, bx + w - 1, beam_y + 1, bz, "wood_dark", "wood_primary")
		c.fill_box(bx, beam_y, bz + d - 1, bx + w - 1, beam_y + 1, bz + d - 1, "wood_dark", "wood_primary")
		c.fill_box(bx, beam_y, bz, bx, beam_y + 1, bz + d - 1, "wood_dark", "wood_primary")
		c.fill_box(bx + w - 1, beam_y, bz, bx + w - 1, beam_y + 1, bz + d - 1, "wood_dark", "wood_primary")

	# Walkable 16x32 doorway on +Z face with oak frame & stone threshold
	var mid_x := bx + w / 2
	c.clear_box(mid_x - 8, by + 2, bz + d - 3, mid_x + 7, by + 33, bz + d + 1)
	c.fill_box(mid_x - 9, by + 1, bz + d - 1, mid_x - 9, by + 34, bz + d, "wood_dark", "wood_primary")
	c.fill_box(mid_x + 8, by + 1, bz + d - 1, mid_x + 8, by + 34, bz + d, "wood_dark", "wood_primary")
	c.fill_box(mid_x - 9, by + 34, bz + d - 1, mid_x + 8, by + 35, bz + d, "wood_dark", "wood_primary")
	c.fill_box(mid_x - 9, by, bz + d, mid_x + 8, by + 1, bz + d + 4, "stone_primary", "stone_primary")
	if is_tavern:
		# Hanging tavern red-banner sign bracket (strictly 6-connected to front wall!)
		c.fill_box(mid_x + 11, by + 24, bz + d, mid_x + 12, by + 25, bz + d + 6, "wood_dark", "wood_primary")
		c.fill_box(mid_x + 11, by + 17, bz + d + 2, mid_x + 12, by + 23, bz + d + 6, "accent", "accent")

	# Glowing recessed mullioned windows
	for wx: int in [bx + 6, bx + w - 14]:
		c.fill_box(wx, by + 14, bz + d - 1, wx + 7, by + 23, bz + d - 1, "ember", "accent")
		c.fill_box(wx - 1, by + 13, bz + d, wx + 8, by + 13, bz + d, "wood_dark", "wood_primary")
		c.fill_box(wx + 3, by + 14, bz + d - 1, wx + 3, by + 23, bz + d - 1, "wood_dark", "wood_primary")
	c.fill_box(bx + w - 1, by + 14, bz + d / 2 - 4, bx + w - 1, by + 23, bz + d / 2 + 4, "ember", "accent")

	# Pitched gable roof with overhanging eaves (clamped inside lot)
	var roof_y := wall_y1 + 1
	for ry in range(roof_h + 1):
		var inset := int(floor(float(ry) * float(d) * 0.5 / float(roof_h)))
		var z0 := maxi(1, bz - 3 + inset)
		var z1 := mini(c.lot_size.z - 2, bz + d + 2 - inset)
		if z0 > z1:
			break
		for gz in range(maxi(bz, z0 + 1), mini(bz + d - 1, z1 - 1) + 1):
			c.set_role(bx, roof_y + ry, gz, "wall_infill", "cover_primary")
			c.set_role(bx + w - 1, roof_y + ry, gz, "wall_infill", "cover_primary")
		for rx in range(maxi(1, bx - 3), mini(c.lot_size.x - 2, bx + w + 3)):
			for thick in range(3):
				c.set_role(rx, roof_y + ry, z0 + thick, roof_role, "cover_primary")
				c.set_role(rx, roof_y + ry, z1 - thick, roof_role, "cover_primary")
			if z1 - z0 <= 4:
				c.set_role(rx, mini(c.lot_size.y - 1, roof_y + ry + 1), (z0 + z1) / 2, "wood_dark", "wood_primary")

	# Grounded stone chimney stack on rear-left
	var chx := bx + 8
	var chz := bz + 6
	var ch_top := mini(c.lot_size.y - 2, roof_y + roof_h + 5)
	for y in range(by + 1, ch_top + 1):
		for z in range(chz, chz + 6):
			for x in range(chx, chx + 6):
				c.set_masonry(x, y, z, &"ashlar", &"stone_primary")
	c.clear_box(chx + 1, ch_top - 1, chz + 1, chx + 4, ch_top, chz + 4)

	c.set_anchor("door", Vector3i(mid_x, by + 2, bz + d - 1))
	c.set_anchor("interior", Vector3i(mid_x, by + 2, bz + d / 2))
	c.set_anchor("walk_start", Vector3i(mid_x, by + 1, mini(c.lot_size.z - 6, bz + d + 12)))
	c.set_anchor("walk_target", Vector3i(mid_x, by + 2, bz + d / 2 + 4))
	c.add_light(Vector3(mid_x, by + 18, bz + d + 6), &"LAMP", 1.7, 7.0)
	return {"ok": true}


static func op_masonry_chapel(ctx: Dictionary) -> Dictionary:
	var c: ThemeOpRegistry.VoxelCanvas = ctx["canvas"]
	var p: Dictionary = ctx.get("params", {})
	var bx := int(p.get("x", 26))
	var by := c.ground_y
	var bz := int(p.get("z", 18))
	var w := int(p.get("w", 52))
	var d := int(p.get("d", 56))
	var wall_h := int(p.get("wall_h", 36))
	var roof_h := int(p.get("roof_h", 16))

	# Stepped Masonry ashlar plinth
	c.fill_box(bx - 2, by, bz - 2, bx + w + 1, by + 1, bz + d + 1, "stone_primary", "stone_primary")
	for y in range(by + 2, by + 2 + wall_h):
		for x in range(bx, bx + w):
			c.set_masonry(x, y, bz, &"ashlar", &"stone_primary")
			c.set_masonry(x, y, bz + 1, &"ashlar", &"stone_primary")
			c.set_masonry(x, y, bz + d - 1, &"ashlar", &"stone_primary")
			c.set_masonry(x, y, bz + d - 2, &"ashlar", &"stone_primary")
		for z in range(bz, bz + d):
			c.set_masonry(bx, y, z, &"ashlar", &"stone_primary")
			c.set_masonry(bx + 1, y, z, &"ashlar", &"stone_primary")
			c.set_masonry(bx + w - 1, y, z, &"ashlar", &"stone_primary")
			c.set_masonry(bx + w - 2, y, z, &"ashlar", &"stone_primary")

	# Side buttresses
	for tz: int in [bz + 8, bz + d / 2, bz + d - 9]:
		c.fill_box(bx - 3, by + 1, tz - 2, bx - 1, by + wall_h - 4, tz + 2, "stone_dark", "stone_primary")
		c.fill_box(bx + w, by + 1, tz - 2, bx + w + 2, by + wall_h - 4, tz + 2, "stone_dark", "stone_primary")

	# Walkable arched portal on +Z face (16 wide x 32 tall)
	var mid_x := bx + w / 2
	c.clear_box(mid_x - 8, by + 2, bz + d - 3, mid_x + 7, by + 30, bz + d + 1)
	c.clear_box(mid_x - 6, by + 31, bz + d - 3, mid_x + 5, by + 33, bz + d + 1)
	c.clear_box(mid_x - 4, by + 34, bz + d - 3, mid_x + 3, by + 34, bz + d + 1)

	# Glowing stained lancet windows
	for wz: int in [bz + 14, bz + 28, bz + 42]:
		c.fill_box(bx, by + 14, wz - 2, bx + 1, by + 27, wz + 2, "ember", "accent")
		c.fill_box(bx + w - 2, by + 14, wz - 2, bx + w - 1, by + 27, wz + 2, "ember", "accent")
	# Rose window recessed vertically on front gable wall
	for rdy in range(-3, 4):
		for rdx in range(-3, 4):
			if rdx * rdx + rdy * rdy <= 10:
				c.set_role(mid_x + rdx, by + 42 + rdy, bz + d - 1, "ember", "accent")

	# Pitched slate roof over nave
	var roof_y := by + 2 + wall_h
	for ry in range(roof_h + 1):
		var inset := int(floor(float(ry) * float(w) * 0.5 / float(roof_h)))
		var x0 := maxi(1, bx - 3 + inset)
		var x1 := mini(c.lot_size.x - 2, bx + w + 2 - inset)
		if x0 > x1:
			break
		for gx in range(maxi(bx, x0 + 1), mini(bx + w - 1, x1 - 1) + 1):
			c.set_role(gx, roof_y + ry, bz, "stone_primary", "stone_primary")
			c.set_role(gx, roof_y + ry, bz + d - 1, "stone_primary", "stone_primary")
		for rz in range(maxi(1, bz - 2), mini(c.lot_size.z - 2, bz + d + 2)):
			c.set_role(x0, roof_y + ry, rz, "roof_slate", "stone_dark")
			c.set_role(x0 + 1, roof_y + ry, rz, "roof_slate", "stone_dark")
			c.set_role(x1, roof_y + ry, rz, "roof_slate", "stone_dark")
			c.set_role(x1 - 1, roof_y + ry, rz, "roof_slate", "stone_dark")

	# Belfry spirelet anchored directly onto front roof ridge
	var sp_base := roof_y + roof_h - 3
	var sp_top := mini(c.lot_size.y - 2, sp_base + 12)
	c.fill_box(mid_x - 4, sp_base, bz + d - 9, mid_x + 4, sp_top - 4, bz + d - 1, "stone_dark", "stone_primary")
	c.clear_box(mid_x - 2, sp_base + 3, bz + d - 8, mid_x + 2, sp_top - 6, bz + d - 2)
	c.fill_box(mid_x - 1, sp_base + 2, bz + d - 5, mid_x + 1, sp_base + 5, bz + d - 4, "ember", "accent")
	for sy in range(5):
		var sr := maxi(0, 4 - sy)
		var yy := mini(c.lot_size.y - 1, sp_top - 4 + sy)
		c.fill_box(mid_x - sr, yy, bz + d - 5 - sr, mid_x + sr, yy, bz + d - 5 + sr, "roof_slate", "stone_dark")

	c.set_anchor("door", Vector3i(mid_x, by + 2, bz + d - 1))
	c.set_anchor("interior", Vector3i(mid_x, by + 2, bz + d / 2))
	c.set_anchor("walk_start", Vector3i(mid_x, by + 1, mini(c.lot_size.z - 6, bz + d + 12)))
	c.set_anchor("walk_target", Vector3i(mid_x, by + 2, bz + d / 2 + 4))
	c.add_light(Vector3(mid_x, by + 16, bz + d - 8), &"LAMP", 2.0, 8.0)
	return {"ok": true}


static func _load_dict(rel: String) -> Dictionary:
	var v: Variant = DataRoot.load_json(rel)
	return v as Dictionary if v is Dictionary else {}


static func _first_str(arr: Variant, fallback: String) -> String:
	if arr is Array and not (arr as Array).is_empty():
		return String((arr as Array)[0])
	return fallback
