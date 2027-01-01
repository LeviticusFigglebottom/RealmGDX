extends RefCounted
## The codex in a player's words (prod-ui). The registries describe their things by age, builder, lot and id; that is
## their record and stays as it is (the model, its search, saves and digests are untouched). The page passes every
## entry through `page`, which says what the thing is, what it costs and where it is met, from data/ui/codex_words.json
## and the entry's own facts. A fact with no words here is left out, never shown raw.
##
##   hidden(entry) -> bool                 a page about the program itself, not the realm
##   page(entry, known) -> {title, kind, under, line, hint, facts: [[label, text]...], notes}
##
## Pure and static; preload it, no class_name.

const DATA_REL := "ui/codex_words.json"
const ScreenWords := preload("res://ui/kit/screen_words.gd")
const PlayerWordsT := preload("res://ui/kit/player_words.gd")

static var _data: Dictionary = {}

## Facts of the craft pages that mean something to a reader: key -> [label, how it is said].
const CRAFT_FACTS := {
	"base_value_cp": ["codex.page.worth", "coin"], "base_cask_value_cp": ["codex.page.a_cask_fetches", "coin"], "base_gross_cp": ["codex.page.a_days_takings", "coin"],
	"base_summer_price_cp": ["codex.page.in_summer", "coin"], "base_ticket_cp": ["codex.page.a_place_to_watch", "coin"], "base_contract_cp": ["codex.page.made_to_order", "coin"],
	"commission_base_cp": ["codex.page.made_to_order", "coin"], "commission_fee_cp": ["codex.page.made_to_order", "coin"], "build_cost_cp": ["codex.page.to_build", "coin"],
	"body_build_cp": ["codex.page.to_build", "coin"], "keel_cost_cp": ["codex.page.to_lay_down", "coin"], "upgrade_cost_cp": ["codex.page.to_build", "coin"],
	"craft_cost_cp": ["codex.page.to_make", "coin"], "craft_fee_cp": ["codex.page.to_make", "coin"], "cost_cp": ["codex.page.costs", "coin"], "base_cost_cp": ["codex.page.costs", "coin"],
	"material_cost_cp": ["codex.page.the_metal_costs", "coin"], "shell_cost_cp": ["codex.page.a_shell_costs", "coin"], "dose_cost_cp": ["codex.page.a_measure_costs", "coin"],
	"origin_price_cp": ["codex.page.where_it_comes_from", "coin"], "court_fee_cp": ["codex.page.the_court_takes", "coin"], "fine_cp": ["codex.page.the_fine", "coin"],
	"base_fine_cp": ["codex.page.the_fine", "coin"], "acquisition_fee_cp": ["codex.page.to_keep_one", "coin"], "daily_feed_cp": ["codex.page.its_feed_a_day", "coin"],
	"default_purse_cp": ["codex.page.the_purse", "coin"], "discovery_bounty_cp": ["codex.page.paid_for_the_map", "coin"], "grind_fee_cp": ["codex.page.the_grinder_asks", "coin"],
	"motto": ["codex.page.motto", "text"], "latin": ["codex.page.the_learned_call_it", "text"], "metal": ["codex.page.metal", "text"], "karats": ["codex.page.fineness", "karats"],
	"mineral_oxide": ["codex.page.coloured_with", "slug"], "mineral_salt": ["codex.page.coloured_with", "slug"], "base_load_capacity_kg": ["codex.page.carries", "kg"],
	"weight_kg": ["codex.page.weight", "kg"], "gaol_days": ["codex.page.in_the_cells", "days"], "crime_deed": ["codex.page.the_deed", "text"], "grape_cultivar": ["codex.page.grape", "text"],
	"honey_label": ["codex.page.sold_as", "text"], "mead_title": ["codex.page.makes", "text"], "color_name": ["codex.page.colour", "slug"], "default_name": ["codex.page.its_name", "text"],
	"season_name": ["codex.page.held_in", "text"], "season": ["codex.page.held_in", "text"], "length_km": ["codex.page.length", "km"], "altitude_m": ["codex.page.height", "m"],
	"hazard_summary": ["codex.page.what_kills_there", "text"], "diet_kind": ["codex.page.eats", "slug"], "coat": ["codex.page.coat", "text"], "cargo_focus": ["codex.page.carries", "slug"],
	"magnification_tenths": ["codex.page.brings_things_nearer", "times"], "draw_lb_bp": ["codex.page.draw", "pounds"], "needs_remedy_id": ["codex.page.eased_by", "slug"],
	"vault": ["codex.page.found_in", "text"], "parryable": ["codex.page.can_be_parried", "yesno"], "blockable": ["codex.page.can_be_blocked", "yesno"],
	"downstream": ["codex.page.made_for", "text"], "seigniorage_bp": ["codex.page.the_mint_keeps", "share"],
}
const CRAFT_ORDER := ["motto", "default_name", "honey_label", "grape_cultivar", "latin", "crime_deed", "fine_cp", "base_fine_cp", "gaol_days"]

const HOURS := {"all_day": "codex.page.by_day_and_by_night", "crepuscular": "codex.page.at_dawn_and_dusk", "diurnal": "codex.page.by_day", "nocturnal": "codex.page.by_night"}
const PLACED := {
	"slope_with_ore": "codex.page.on_hillsides_with_ore_in_them", "near_road_hidden": "codex.page.near_a_road_out_of_sight_of_it", "ridge_or_plain": "codex.page.on_ridges_and_open_plains",
	"open_flat": "codex.page.on_open_level_ground", "blight_center": "codex.page.where_the_blight_is_worst", "monster_territory": "codex.page.where_monsters_hold_the_ground",
	"dune_trough": "codex.page.between_the_dunes", "trade_route": "codex.page.along_the_trade_roads", "settlement_square": "codex.page.in_a_town_square", "river_or_tidal": "codex.page.on_rivers_and_tidal_water",
	"hilltop_near_road": "codex.page.on_a_hill_by_the_road", "lone_tree": "codex.page.where_one_tree_stands_alone", "estate": "codex.page.on_a_lords_land", "remote": "codex.page.far_from_any_road",
	"geothermal": "codex.page.where_the_ground_is_hot", "anomaly": "codex.page.where_nothing_is_as_it_should", "biome_native": "codex.page.in_one_kind_of_country_only", "settlement_edge": "codex.page.at_the_edge_of_a_town",
	"outside_settlement": "codex.page.outside_the_walls", "high_or_hidden": "codex.page.high_up_or_well_hidden", "road_side": "codex.page.by_the_roadside", "low_flat": "codex.page.on_low_ground",
	"river_road_crossing": "codex.page.where_a_road_crosses_a_river", "rise_near_fields": "codex.page.on_a_rise_by_the_fields", "glade_or_village_edge": "codex.page.in_a_glade_or_where_a_village",
	"open_high_ground": "codex.page.placed.open_high_ground", "glade": "codex.page.placed.glade", "forest_core": "codex.page.placed.forest_core",
	"cliff_with_river": "codex.page.placed.cliff_with_river", "meadow": "codex.page.placed.meadow", "high_ground": "codex.page.placed.high_ground",
	"hilltop": "codex.page.placed.hilltop", "cliff_or_slope": "codex.page.placed.cliff_or_slope", "pasture": "codex.page.placed.pasture",
	"cliff": "codex.page.placed.cliff", "headland": "codex.page.placed.headland", "cliff_base": "codex.page.placed.cliff_base",
	"shore": "codex.page.placed.shore", "tidal_flat": "codex.page.placed.tidal_flat", "bog": "codex.page.placed.bog",
	"steep_chalk_slope": "codex.page.placed.steep_chalk_slope", "moor_summit": "codex.page.placed.moor_summit", "permafrost": "codex.page.placed.permafrost",
	"glacier": "codex.page.placed.glacier", "glacier_or_sea_ice": "codex.page.placed.glacier_or_sea_ice", "glacier_snout": "codex.page.placed.glacier_snout",
	"canyon_wall": "codex.page.placed.canyon_wall", "canyon_or_coast": "codex.page.placed.canyon_or_coast", "canyon_floor": "codex.page.placed.canyon_floor",
	"eroded_slope": "codex.page.placed.eroded_slope", "open_grassland": "codex.page.placed.open_grassland", "savanna_flat": "codex.page.placed.savanna_flat",
	"dune_flat": "codex.page.placed.dune_flat", "volcanic": "codex.page.placed.volcanic", "volcanic_slope": "codex.page.placed.volcanic_slope",
	"obsidian": "codex.page.placed.obsidian", "fungal_core": "codex.page.placed.fungal_core", "crystal": "codex.page.placed.crystal",
	"karst": "codex.page.placed.karst", "wet_lowland": "codex.page.placed.wet_lowland", "jungle": "codex.page.placed.jungle",
	"floodplain": "codex.page.placed.floodplain", "river_channel": "codex.page.placed.river_channel", "crossroads": "codex.page.placed.crossroads",
	"churchyard_or_hill": "codex.page.placed.churchyard_or_hill", "necropolis": "codex.page.placed.necropolis", "harbour_mouth": "codex.page.placed.harbour_mouth",
	"mountain_pass": "codex.page.placed.mountain_pass", "forest_or_taiga": "codex.page.placed.forest_or_taiga",
	"deep_wild": "codex.page.deep_in_the_wild", "remote_high": "codex.page.high_up_and_far_from_any_road",
}
const CLEARED := {
	"ruin_then_recolonise": "codex.page.others_may_move_in", "burned_camp": "codex.page.burned_out", "resealed_or_robbed": "codex.page.sealed_again_or_robbed", "burned": "codex.page.burned",
	"appeased": "codex.page.left_in_peace", "smoked_out": "codex.page.smoked_out", "cult_broken": "codex.page.the_cult_is_broken",
}
const KIND_HINTS := {
	"structure": "codex.page.you_have_heard_of_such_a",
	"biome": "codex.page.you_have_not_walked_in_that", "fauna": "codex.page.you_have_heard_of_it_follow_one",
	"bestiary": "codex.page.so_far_only_what_is_told_by_the",
	"lair": "codex.page.people_talk_of_such_places", "school": "codex.page.you_have_not_seen_this_magic",
	"form": "codex.page.you_have_not_seen_a_spell_take", "reagent": "codex.page.you_have_never_held_any", "alchemy_formula": "codex.page.you_have_not_brewed_it",
	"exotic_forge": "codex.page.there_is_said_to_be_such_a", "poi": "codex.page.somewhere_off_the_road_go_and", "backlog_poi": "codex.page.somewhere_off_the_road_go_and",
	"realm": "codex.page.you_know_the_shield_but_not_who", "culture_archetype": "codex.page.you_know_the_shield_but_not_who",
}
const HINT := "codex.page.you_have_heard_the_name_and_not"
const FACT_UNKNOWN := "codex.page.not_known_yet"


static func data() -> Dictionary:
	if _data.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_REL)
		_data = raw if raw is Dictionary else {}
	return _data


static func hidden(entry: Dictionary) -> bool:
	return String(entry.get("kind", "")) in (data().get("hidden_kinds", []) as Array) or String(entry.get("id", "")) in (data().get("hidden", []) as Array)


static func chapter(cid: String) -> Dictionary:
	return (data().get("chapters", {}) as Dictionary).get("ch_" + cid, {"title": words(cid), "tab": words(cid), "under": ""})


## [heading, [[filter, word]...]] for a chapter's row of filters, or [] when it has none.
static func pills(cid: String) -> Array:
	return (data().get("pills", {}) as Dictionary).get("ch_" + cid, [])


## An id as words: "deep_iron" is "Deep iron", "reagent.ember" is "Ember".
static func words(slug: String) -> String:
	var s := slug.get_slice(".", slug.get_slice_count(".") - 1) if slug.contains(".") and not slug.contains(" ") else slug
	s = s.replace("_", " ").strip_edges()
	return s.substr(0, 1).to_upper() + s.substr(1) if s != "" else ""


static func low(slug: String) -> String:
	return words(slug).to_lower()


static func listed(a: Variant, most := 4) -> String:
	var out: PackedStringArray = []
	for v: Variant in (a as Array if a is Array else []):
		var w := words(String(v))
		out.append(w if out.is_empty() else w.to_lower())
		if out.size() >= most:
			break
	return ", ".join(out)


static func coin(n: int) -> String:
	return VoiceWords.money(n)


## High, fair or low, for a share of a hundred.
static func degree(pct: int) -> String:
	return "great" if pct >= 82 else "good" if pct >= 72 else "fair" if pct >= 55 else "little"


static func page(entry: Dictionary, known: bool) -> Dictionary:
	var kind := String(entry.get("kind", ""))
	var chap := String(entry.get("chapter", ""))
	var meta: Dictionary = entry.get("meta", {})
	var own: Dictionary = (data().get("entries", {}) as Dictionary).get(String(entry.get("id", "")), {})
	var out := {"title": _title(String(entry.get("title", ""))), "kind": "", "under": "", "line": _first_line(entry), "facts": [], "notes": "",
		"hint": ScreenWords.w(KIND_HINTS.get(kind, ScreenWords.w(HINT)))}
	match kind:
		"structure": _structure(out, entry, meta, known)
		"biome": _biome(out, meta, known)
		"fauna": _fauna(out, meta, known)
		"bestiary": _beast(out, entry, meta, known)
		"lair": _lair(out, meta)
		"realm", "culture_archetype": _arms(out, entry, meta)
		"school": _school(out, meta, known)
		"form": _form(out, meta)
		"reagent": _reagent(out, meta)
		"alchemy_formula": _alchemy(out, meta)
		"exotic_forge": _forge(out, meta)
		"poi", "backlog_poi": _place(out, meta)
		"guild", "college", "syndicate", "ore", "law", "road", "breed", "estate", "press", "merc": _institution(out, entry, meta, kind)
		_:
			if chap == WorldCodexModel.CHAPTER_HERALDRY:
				_arms(out, entry, meta)
			else:
				_craft(out, entry, meta, own.is_empty())
	if own.has("title"):
		out["title"] = String(own["title"])
	if own.has("line"):
		out["line"] = String(own["line"])
	if own.has("notes"):
		out["notes"] = String(own["notes"])
	if not known:
		out["notes"] = ""
	# Action markers ("[@interact]") read as the key or pad button the player has now (InputPrompt).
	var slot := int(entry.get("slot", 0))
	for k: String in ["title", "kind", "under", "line", "notes"]:
		out[k] = InputPrompt.fill(our_names(String(out[k])), slot)
	for f: Variant in out["facts"]:
		var fa: Array = f
		for i in fa.size():
			if fa[i] is String:
				fa[i] = InputPrompt.fill(our_names(fa[i]), slot)
	return out


## The registries still carry some names of our own world (a glassmakers' island, a northern sea); the game's world has
## its own. `names` in the data lists each with what is said instead.
static func our_names(t: String) -> String:
	return PlayerWordsT.our_names(t)


static func _title(t: String) -> String:
	if t == t.to_upper() and t.length() > 3:   # the duel guards are filed in capitals
		t = t.to_lower().replace("center", "centre")
		t = t.substr(0, 1).to_upper() + t.substr(1)
	return t.replace("G-33 ", "").replace(" G-33", "")


static func _first_line(entry: Dictionary) -> String:
	return String(entry.get("summary", entry.get("visible_summary", "")))


static func _structure(out: Dictionary, entry: Dictionary, meta: Dictionary, known: bool) -> void:
	out["kind"] = {"school": ScreenWords.w("codex.page.school"), "seat": ScreenWords.w("codex.page.seat"), "hospice": ScreenWords.w("codex.page.hospice")}.get(String(meta.get("role", "")), words(String(meta.get("role", "building"))))
	out["under"] = {"urban": ScreenWords.w("codex.page.found_in_towns"), "rural": ScreenWords.w("codex.page.found_among_farms"), "wild": ScreenWords.w("codex.page.found_far_from_any_town"), "both": ScreenWords.w("codex.page.found_in_town_and_country")}.get(String(meta.get("setting", "")), "")
	var rooms := listed(entry.get("rooms", []), 5)
	var f: Array = [[ScreenWords.w("codex.page.where"), words(String(out["under"]).trim_prefix("Found "))]]
	f.append([ScreenWords.w("codex.page.inside"), (rooms if rooms != "" else ScreenWords.w("codex.page.one_open_space")) if known else ScreenWords.w(FACT_UNKNOWN)])
	if bool(meta.get("tall", false)):
		f.append([ScreenWords.w("codex.page.from_afar"), ScreenWords.w("codex.page.its_roof_shows_over_the_others")])
	if bool(meta.get("dark", false)):
		f.append([ScreenWords.w("codex.page.beware"), ScreenWords.w("codex.page.not_a_good_place_after_dark")])
	out["facts"] = f


static func _biome(out: Dictionary, meta: Dictionary, known: bool) -> void:
	var day := int(meta.get("day_temp_dc", 160)) / 10
	var night := int(meta.get("night_temp_dc", 80)) / 10
	out["kind"] = {"temperate": ScreenWords.w("codex.page.mild_country"), "boreal_alpine": ScreenWords.w("codex.page.cold_country"), "wetland_coastal": ScreenWords.w("codex.page.wet_country"), "arid_desert": ScreenWords.w("codex.page.dry_country"), "subterranean": ScreenWords.w("codex.page.under_the_earth")}.get(String(meta.get("climate_band", "")), ScreenWords.w("codex.page.country"))
	out["under"] = ScreenWords.w("codex.page.what_you_hear", {"acoustic_label": String(meta.get("acoustic_label", "")).to_lower().replace(" & ", " and ")})
	out["facts"] = [
		[ScreenWords.w("codex.page.weather"), ScreenWords.w("codex.page.by_day_by_night", {"warmth": _warmth(day), "warmth2": _warmth(night).to_lower()})],
		[ScreenWords.w("codex.page.wind"), ScreenWords.w("codex.page.hard") if int(meta.get("wind_mult_pct", 100)) >= 130 else ScreenWords.w("codex.page.sheltered") if int(meta.get("wind_mult_pct", 100)) <= 70 else ScreenWords.w("codex.page.as_it_comes")],
		[ScreenWords.w("codex.page.fog"), ScreenWords.w("codex.page.often") if int(meta.get("fog_bps", 2000)) >= 4000 else ScreenWords.w("codex.page.some_mornings") if int(meta.get("fog_bps", 2000)) >= 1500 else ScreenWords.w("codex.page.seldom")],
		[ScreenWords.w("codex.page.winter"), ScreenWords.w("codex.page.water_freezes") if bool(meta.get("freezes_in_winter", false)) else ScreenWords.w("codex.page.no_ice")],
		[ScreenWords.w("codex.page.what_lives_there"), listed(meta.get("fauna", [])) if known else ScreenWords.w(FACT_UNKNOWN)],
	]
	var feat := listed(meta.get("features", []), 5)
	out["notes"] = ScreenWords.w("codex.page.look_for", {"feat": feat.to_lower()}) if feat != "" else ""


static func _warmth(c: int) -> String:
	return ScreenWords.w("codex.page.bitter_cold") if c <= -10 else ScreenWords.w("codex.page.freezing") if c <= 0 else ScreenWords.w("codex.page.cold") if c <= 8 else ScreenWords.w("codex.page.cool") if c <= 14 else ScreenWords.w("codex.page.mild") if c <= 21 else ScreenWords.w("codex.page.warm") if c <= 29 else ScreenWords.w("codex.page.burning_hot")


static func _yields(raw: String) -> String:
	return RegEx.create_from_string("(\\d)x\\b").sub(raw, "$1", true).to_lower()


static func _fauna(out: Dictionary, meta: Dictionary, known: bool) -> void:
	var role := String(meta.get("role", ""))
	out["kind"] = {"predator": ScreenWords.w("codex.page.hunter"), "cave_fauna": ScreenWords.w("codex.page.cave_dweller"), "avian": ScreenWords.w("codex.page.bird"), "prey": ScreenWords.w("codex.page.grazer"), "aquatic": ScreenWords.w("codex.page.fish"), "livestock": ScreenWords.w("codex.page.livestock")}.get(role, words(role))
	var hours := ScreenWords.w(HOURS.get(String(meta.get("activity", "")), ScreenWords.w("codex.page.at_any_hour")))
	out["under"] = ScreenWords.w("codex.page.abroad", {"hours": hours.to_lower()})
	out["line"] = ScreenWords.w("codex.page.abroad_it_keeps_to_the_and", {"kind": String(out["kind"]), "hours": hours.to_lower(), "open_zone": low(String(meta.get("open_zone", "open"))), "sheltered_zone": low(String(meta.get("sheltered_zone", "thickets")))})
	out["facts"] = [
		[ScreenWords.w("codex.page.seen"), hours], [ScreenWords.w("codex.page.lives_in"), listed(meta.get("habitats", []), 5)],
		[ScreenWords.w("codex.page.gives"), _yields(String(meta.get("harvest_yields", ""))) if known else ScreenWords.w(FACT_UNKNOWN)],
	]


static func _beast(out: Dictionary, entry: Dictionary, meta: Dictionary, known: bool) -> void:
	out["kind"] = words(String(meta.get("family", "monster")))
	out["under"] = "%s, %s" % [words(String(meta.get("archetype", ""))), ScreenWords.w("codex.page.by_night_only") if bool(meta.get("night_only", false)) else ScreenWords.w("codex.page.by_day_or_night")]
	out["facts"] = [
		[ScreenWords.w("codex.page.lives_in"), listed(meta.get("habitats", []), 5) if not (meta.get("habitats", []) as Array).is_empty() else ScreenWords.w("codex.page.wherever_people_are")], [ScreenWords.w("codex.page.lairs_in"), listed(meta.get("lairs", []), 3) if not (meta.get("lairs", []) as Array).is_empty() else ScreenWords.w("codex.page.nowhere_known")],
	]
	if not (meta.get("loot", []) as Array).is_empty():      # the lord of a hall, whose hoard is the hall's, and what is only hunted have none: no row
		out["facts"].append([ScreenWords.w("codex.page.carries"), listed(meta["loot"], 4) if known else ScreenWords.w(FACT_UNKNOWN)])
	for l: String in String(entry.get("field_notes", entry.get("visible_field_notes", ""))).split("\n"):
		if l.begins_with("Field Tells: "):
			out["notes"] = ScreenWords.w("codex.page.signs_of_it", {"create_from_string": RegEx.create_from_string("\\s*\\([^)]*(?:_|Builder)[^)]*\\)").sub(l.trim_prefix("Field Tells: "), "", true)})


static func _lair(out: Dictionary, meta: Dictionary) -> void:
	out["kind"] = {"dread": ScreenWords.w("codex.page.dreadful_place"), "water": ScreenWords.w("codex.page.lair_by_water"), "den": ScreenWords.w("codex.page.den"), "fey": ScreenWords.w("codex.page.fey_place"), "haunt": ScreenWords.w("codex.page.haunt"), "camp": ScreenWords.w("codex.page.camp"), "burial": ScreenWords.w("codex.page.burial_place"), "ruin": ScreenWords.w("codex.page.ruin"), "nest": ScreenWords.w("codex.page.nest"), "arcane": ScreenWords.w("codex.page.place_of_magic"), "fire": ScreenWords.w("codex.page.place_of_fire")}.get(String(meta.get("lair_class", "")), ScreenWords.w("codex.page.lair"))
	var cap := int(meta.get("capacity", 0))
	var km := int(round(float(int(meta.get("raid_radius_km_tenths", 60))) / 10.0))
	out["under"] = ScreenWords.w("codex.page.a_lair")
	out["facts"] = [[ScreenWords.w("codex.page.how_many"), ScreenWords.w("codex.page.one_or_a_few") if cap <= 4 else ScreenWords.w("codex.page.a_dozen_at_most") if cap <= 12 else ScreenWords.w("codex.page.a_whole_camp_of_them") if cap <= 30 else ScreenWords.w("codex.page.more_than_one_can_count")],
		[ScreenWords.w("codex.page.they_come_out_as_far_as"), ScreenWords.w("codex.page.kilometres", {"km": km}) if km > 0 else ScreenWords.w("codex.page.the_door")],
		[ScreenWords.w("codex.page.once_cleared"), ScreenWords.w(CLEARED.get(String(meta.get("on_cleared", "")), words(String(meta.get("on_cleared", "")))))]]


static func _arms(out: Dictionary, _entry: Dictionary, meta: Dictionary) -> void:
	out["kind"] = ScreenWords.w("codex.page.arms")
	var blazon := String(meta.get("blazon", ""))
	var a_realm := int(meta.get("faction_id", 0)) > 0 or String(meta.get("capital_name", "")) != ""
	out["under"] = ScreenWords.w("codex.page.with_a", {"division": words(String(meta.get("division", "plain"))), "charge": low(String(meta.get("charge", ScreenWords.w("codex.page.blank_field"))))})
	out["line"] = ScreenWords.w("codex.page.as_the_heralds_say_it", {"blazon": blazon.trim_suffix(".")}) if blazon != "" else ScreenWords.w("codex.page.a_shield_nobody_has_described")
	if not a_realm:
		out["facts"] = [[ScreenWords.w("codex.page.borne_by"), ScreenWords.w("codex.page.the_old_houses_of_this_people")]]
		return
	var wars := int(meta.get("wars", 0))
	out["facts"] = [[ScreenWords.w("codex.page.capital"), String(meta.get("capital_name", ""))], [ScreenWords.w("codex.page.ruled_by"), String(meta.get("leader_name", ScreenWords.w("codex.page.a_council")))],
		[ScreenWords.w("codex.page.towns"), str(int(meta.get("town_count", 0)))], [ScreenWords.w("codex.page.wars"), ScreenWords.w("codex.page.none_now") if wars == 0 else str(wars)]]


static func _school(out: Dictionary, meta: Dictionary, known: bool) -> void:
	out["kind"] = ScreenWords.w("codex.page.school_of_magic")
	out["under"] = {"harmful": ScreenWords.w("codex.page.its_use_on_others_is_a_crime"), "utility": ScreenWords.w("codex.page.allowed_with_care"), "benign": ScreenWords.w("codex.page.welcome_almost_anywhere"), "feared": ScreenWords.w("codex.page.feared_and_often_forbidden")}.get(String(meta.get("legality_base", "")), "")
	out["facts"] = [[ScreenWords.w("codex.page.who_works_it"), words(String(meta.get("practitioner", "")))], [ScreenWords.w("codex.page.the_least_it_asks"), ScreenWords.w("codex.page.will", {"base_cost": int(meta.get("base_cost", 6))})],
		[ScreenWords.w("codex.page.fed_by"), listed(meta.get("paired_reagents", []))], [ScreenWords.w("codex.page.spells"), listed(meta.get("sample_spells", []), 5) if known else ScreenWords.w(FACT_UNKNOWN)]]


static func _form(out: Dictionary, meta: Dictionary) -> void:
	out["kind"] = ScreenWords.w("codex.page.shape_of_a_spell")
	var r := int(meta.get("range_m_tenths", 0)) / 10
	var c := int(meta.get("cost_mult_tenths", 10))
	out["title"] = String(meta.get("form_name", out["title"]))
	out["under"] = ScreenWords.w("codex.page.close_to_the_hand") if r <= 3 else ScreenWords.w("codex.page.reaches_about_metres", {"r": r})
	out["facts"] = [[ScreenWords.w("codex.page.reach"), ScreenWords.w("codex.page.an_arms_length") if r <= 3 else ScreenWords.w("codex.page.metres", {"r": r})], [ScreenWords.w("codex.page.asks"), ScreenWords.w("codex.page.less_will_than_most") if c < 10 else ScreenWords.w("codex.page.as_much_will_as_most") if c == 10 else ScreenWords.w("codex.page.more_will_than_most") if c < 20 else ScreenWords.w("codex.page.a_great_deal_of_will")],
		[ScreenWords.w("codex.page.seen_from"), ScreenWords.w("codex.page.metres_2", {"witness_radius_m": int(meta.get("witness_radius_m", 15))})]]


static func _reagent(out: Dictionary, meta: Dictionary) -> void:
	out["kind"] = ScreenWords.w("codex.page.reagent")
	out["under"] = words(listed(meta.get("nouns", []))).to_lower()
	out["under"] = words(String(out["under"]))
	var src: PackedStringArray = []
	for s: Variant in (meta.get("sources", []) as Array):
		src.append(String(s).replace("_", " "))
	var subs := listed(meta.get("substances", []))
	out["facts"] = [[ScreenWords.w("codex.page.known_as"), String(out["under"])], [ScreenWords.w("codex.page.comes_from"), words(", ".join(src))],
		[ScreenWords.w("codex.page.feeds"), ScreenWords.w("codex.page.any_school") if subs.begins_with("*") else {"Sanctity profane": ScreenWords.w("codex.page.profane_magic"), "Sanctity": ScreenWords.w("codex.page.blessing"), "Charge": ScreenWords.w("codex.page.storm"), "Mind": ScreenWords.w("codex.page.dreams")}.get(subs, subs)]]


static func _alchemy(out: Dictionary, meta: Dictionary) -> void:
	var how := String({"throw": ScreenWords.w("codex.page.thrown"), "drink": ScreenWords.w("codex.page.drunk"), "coat": ScreenWords.w("codex.page.spread_on_a_blade"), "burn": ScreenWords.w("codex.page.burned")}.get(String(meta.get("delivery", "")), ScreenWords.w("codex.page.used_at_once")))
	var base := low(String(meta.get("default_base", "water")))
	var proc := String({"alch.distil": "distilled", "alch.decoct": ScreenWords.w("codex.page.boiled_down"), "alch.steep": "steeped", "alch.calcine": "burned to ash"}.get(String(meta.get("process", "")), "brewed"))
	out["kind"] = ScreenWords.w("codex.page.alchemy")
	out["under"] = ScreenWords.w("codex.page.from_a_base_of", {"words": words(proc), "base": base})
	out["line"] = ScreenWords.w("codex.page.what_you_put_in_is_with_for_a", {"proc": proc, "base": base, "how": how.to_lower()})
	out["facts"] = [[ScreenWords.w("codex.page.how_it_is_used"), how], [ScreenWords.w("codex.page.the_still_runs"), ScreenWords.w("codex.page.gently") if int(meta.get("heat_hi_c", 100)) <= 90 else ScreenWords.w("codex.page.at_a_boil") if int(meta.get("heat_hi_c", 100)) <= 100 else ScreenWords.w("codex.page.white_hot")],
		[ScreenWords.w("codex.page.mind"), ScreenWords.w("codex.page.spirit_fumes_and_an_open_flame") if base == "spirit" else ScreenWords.w("codex.page.the_fumes_if_what_you_burn_is") if proc == "burned to ash" else ScreenWords.w("codex.page.nothing_much")]]


static func _forge(out: Dictionary, meta: Dictionary) -> void:
	out["kind"] = ScreenWords.w("codex.page.forge")
	var fire := String({"hs.magic_flame": ScreenWords.w("codex.page.a_flame_that_no_wood_feeds"), "hs.holy_flame": ScreenWords.w("codex.page.a_hallowed_flame"), "hs.monster_breath": ScreenWords.w("codex.page.a_dragons_breath"), "hs.solar_lens": ScreenWords.w("codex.page.the_sun_through_great_lenses"), "hs.ember_core": ScreenWords.w("codex.page.a_core_of_embers_that_never"), "hs.volcanic_vent": ScreenWords.w("codex.page.the_fire_under_the_mountain")}.get(String(meta.get("heat_source", "")), ScreenWords.w("codex.page.a_fire_like_no_other")))
	out["under"] = ScreenWords.w("codex.page.fired_by", {"fire": fire})
	out["line"] = ScreenWords.w("codex.page.a_forge_fired_by_for_metals", {"fire": fire})
	var skill := int(meta.get("min_skill", 0))
	out["facts"] = [[ScreenWords.w("codex.page.stands"), {"arcane_focus": ScreenWords.w("codex.page.where_magic_gathers"), "consecrated_hearth": ScreenWords.w("codex.page.in_a_temple"), "dragon_pact": ScreenWords.w("codex.page.where_a_dragon_allows_it"), "open_sky_day": ScreenWords.w("codex.page.under_open_sky_by_day"), "guild_kiln": ScreenWords.w("codex.page.in_a_guilds_yard"), "volcanic_vent": ScreenWords.w("codex.page.over_a_vent")}.get(String(meta.get("requires_site_tag", "")), ScreenWords.w("codex.page.nobody_knows"))],
		[ScreenWords.w("codex.page.wants"), ScreenWords.w("codex.page.a_practised_smith") if skill < 50 else ScreenWords.w("codex.page.a_master_smith")]]


## Up to four lands by the names their own pages have ("Laurel cloudwood", not "laurel forest"); of a double name the first.
static func _lands(ids: Array) -> String:
	var names := {}
	var doc: Variant = DataRoot.load_json("biomes/_index.json")
	for b: Variant in (doc as Dictionary).get("biomes", []) if doc is Dictionary else []:
		names[String((b as Dictionary).get("id", ""))] = String((b as Dictionary).get("name", "")).get_slice(" & ", 0)
	return listed(ids.map(func(id: Variant) -> String: return String(names.get(String(id), String(id)))))


static func _told_places() -> Dictionary:
	return WildPlaces.load_json(WildPlaces.DATA_REL).get("places", {})


static func _place(out: Dictionary, meta: Dictionary) -> void:
	var where := String(meta.get("placement", ""))
	out["kind"] = ScreenWords.w("codex.page.dark_place") if bool(meta.get("dark", false)) else ScreenWords.w("codex.page.landmark")
	out["under"] = ScreenWords.w(PLACED.get(where, ScreenWords.w("codex.page.in_the", {"low": low(where).replace(" or ", ScreenWords.w("codex.page.or_the"))})))
	var why := {"threat": "danger", "lost_item": ScreenWords.w("codex.page.lost_things"), "caravan_missing": ScreenWords.w("codex.page.missing_carts"), "shortage": "want", "heresy": "heresy", "debt": "debts", "feud": "feuds", "missing_person": ScreenWords.w("codex.page.missing_people"), "succession": "heirs", "siege": "war", "plot_forming": "plots"}
	# What a traveller is told there is what the book says (surfacing/wild_places.json); a mod's place has its own words.
	var told := String((_told_places().get(String(meta.get("poi_id", "")), {}) as Dictionary).get("line", ""))
	if told != "":
		out["line"] = told
	var talk: PackedStringArray = []
	for s: Variant in (meta.get("situations", []) as Array):
		talk.append(String(why.get(String(s), low(String(s)))))
	out["facts"] = [[ScreenWords.w("codex.page.where"), String(out["under"])], [ScreenWords.w("codex.page.in_this_country"), _lands(meta.get("biomes", [])) if not (meta.get("biomes", []) as Array).is_empty() else ScreenWords.w("codex.page.anywhere")]]
	if not talk.is_empty():
		out["facts"].append([ScreenWords.w("codex.page.people_speak_of"), words(", ".join(talk))])


static func _institution(out: Dictionary, entry: Dictionary, meta: Dictionary, kind: String) -> void:
	match kind:
		"guild":
			out["kind"] = ScreenWords.w("codex.page.guild")
			out["line"] = ScreenWords.w("codex.page.the_guild_that_answers_for_and", {"staple_good": low(String(meta.get("staple_good", ScreenWords.w("codex.page.its_trade"))))})
			out["under"] = ScreenWords.w("codex.page.their_mark", {"hallmark_prefix": String(meta.get("hallmark_prefix", ""))})
			out["facts"] = [[ScreenWords.w("codex.page.makes"), String(meta.get("staple_good", ""))], [ScreenWords.w("codex.page.to_learn_the_trade"), coin(int(meta.get("tuition_cp", 60)))], [ScreenWords.w("codex.page.dues_each_week"), coin(int(meta.get("weekly_dues_cp", 20)))], [ScreenWords.w("codex.page.for_selling_without_leave"), ScreenWords.w("codex.page.to_pay", {"tariff_fine_cp": coin(int(meta.get("tariff_fine_cp", 120)))})]]
		"college":
			out["kind"] = ScreenWords.w("codex.page.college")
			out["line"] = ScreenWords.w("codex.page.a_college_of", {"specialty": String(meta.get("specialty", "magic")).replace(" & ", " and ")})
			out["under"] = "\"%s\"" % String(meta.get("motto", ""))
			out["facts"] = [[ScreenWords.w("codex.page.studies"), String(meta.get("specialty", "")).replace(" & ", " and ")], [ScreenWords.w("codex.page.in_the_eyes_of_the_law"), ScreenWords.w("codex.page.allowed") if bool(meta.get("orthodox_sanctioned", true)) else ScreenWords.w("codex.page.forbidden")], [ScreenWords.w("codex.page.motto"), String(meta.get("motto", ""))]]
		"syndicate":
			out["kind"] = ScreenWords.w("codex.page.thieves")
			out["line"] = ScreenWords.w("codex.page.they_deal_in_and_sign_their", {"specialty": String(meta.get("specialty", "")).to_lower().replace(" & ", " and "), "cant_mark": String(meta.get("cant_mark", "")).to_lower().replace(" & ", " and ")})
			out["under"] = ScreenWords.w("codex.page.hunted_by_the_watch")
			out["facts"] = [[ScreenWords.w("codex.page.deal_in"), String(meta.get("specialty", ""))], [ScreenWords.w("codex.page.their_sign"), String(meta.get("cant_mark", ""))], [ScreenWords.w("codex.page.their_fence_keeps"), ScreenWords.w("codex.page.parts_in_a_hundred", {"fence_cut_pct": int(meta.get("fence_cut_pct", 20))})]]
		"ore":
			var pure := int(meta.get("purity_pct", 70))
			var depth := String(meta.get("stratum_label", "")).get_slice("(", 1).trim_suffix(")").trim_suffix("m") if String(meta.get("stratum_label", "")).contains("(") else ""
			out["kind"] = ScreenWords.w("codex.page.ore")
			out["line"] = ScreenWords.w("codex.page.ore_dug_from_ground", {"pure": ScreenWords.w("codex.page.rich") if pure >= 75 else ScreenWords.w("codex.page.good") if pure >= 60 else ScreenWords.w("codex.page.poor"), "terrain": String(meta.get("terrain", "")).to_lower()})
			out["under"] = ScreenWords.w("codex.page.about_metres_down", {"depth": depth}) if depth.is_valid_int() else ScreenWords.w("codex.page.under_ground", {"terrain": String(meta.get("terrain", "")).to_lower()})
			out["facts"] = [[ScreenWords.w("codex.page.found_under"), words(String(meta.get("terrain", "")))], [ScreenWords.w("codex.page.a_cartload_fetches"), coin(int(meta.get("value_per_ton_cp", 40)))]]
			if depth.is_valid_int():
				out["facts"].append([ScreenWords.w("codex.page.how_deep"), ScreenWords.w("codex.page.metres_3", {"depth": depth})])
		"law":
			out["kind"] = ScreenWords.w("codex.page.law")
			out["under"] = ScreenWords.w("codex.page.who_inherits")
		"road":
			var t := int(meta.get("threat_pct", 20))
			var ways := {"PARLEY_INTIMIDATE": "talk", "BRIBE_TOLL": "pay", "STEALTH_BYPASS": ScreenWords.w("codex.page.slip_past"), "COMBAT_CLEAR": "fight", "TRADE_CURIO": "trade", "LOOT_WRECKAGE": ScreenWords.w("codex.page.search_it"), "BLESS_SHRINE": ScreenWords.w("codex.page.leave_an_offering"), "RESCUE_ESCORTS": ScreenWords.w("codex.page.help_them")}
			var can: PackedStringArray = []
			for a: Variant in (meta.get("approaches", []) as Array):
				can.append(String(ways.get(String(a), low(String(a)))))
			out["kind"] = ScreenWords.w("codex.page.on_the_road")
			out["line"] = ScreenWords.w("codex.page.something_a_traveller_may_come")
			out["under"] = ScreenWords.w("codex.page.harmless_for_the_most_part") if t < 25 else ScreenWords.w("codex.page.be_careful") if t < 55 else ScreenWords.w("codex.page.deadly")
			out["facts"] = [[ScreenWords.w("codex.page.danger"), String(out["under"])], [ScreenWords.w("codex.page.you_may"), words(", ".join(can))]]
			if int(meta.get("clear_bounty_cp", 0)) > 0:
				out["facts"].append([ScreenWords.w("codex.page.paid_for_a_clear_road"), coin(int(meta["clear_bounty_cp"]))])
			if int(meta.get("base_toll_cp", 0)) > 0:
				out["facts"].append([ScreenWords.w("codex.page.the_toll"), coin(int(meta["base_toll_cp"]))])
		"breed":
			out["kind"] = {"Equine": ScreenWords.w("codex.page.horse"), "Canine": ScreenWords.w("codex.page.hound"), "Raptor": ScreenWords.w("codex.page.hawk"), "Avian": ScreenWords.w("codex.page.hawk")}.get(String(meta.get("breed_class", "")), ScreenWords.w("codex.page.bloodline"))
			out["line"] = ScreenWords.w("codex.page.bred_for_the_stables_mews_and")
			out["under"] = ScreenWords.w("codex.page.worth_2", {"base_value_cp": coin(int(meta.get("base_value_cp", 600)))})
			out["facts"] = [[ScreenWords.w("codex.page.speed"), words(degree(int(meta.get("speed_pct", 70))))], [ScreenWords.w("codex.page.wind"), words(degree(int(meta.get("stamina_pct", 70))))], [ScreenWords.w("codex.page.courage"), words(degree(int(meta.get("courage_pct", 70))))], [ScreenWords.w("codex.page.patience"), words(degree(int(meta.get("temperament_pct", 70))))]]
		"estate":
			out["kind"] = ScreenWords.w("codex.page.estate")
			out["line"] = ScreenWords.w("codex.page.a_house_and_its_land_held_by")
			out["under"] = ScreenWords.w("codex.page.the_deed_costs", {"deed_price_cp": coin(int(meta.get("deed_price_cp", 0)))})
			out["facts"] = [[ScreenWords.w("codex.page.the_deed"), coin(int(meta.get("deed_price_cp", 0)))], [ScreenWords.w("codex.page.rooms"), str(int(meta.get("room_slot_cap", 0)))], [ScreenWords.w("codex.page.tenants"), str(int(meta.get("tenant_holdings", 0))) if int(meta.get("tenant_holdings", 0)) > 0 else ScreenWords.w("codex.page.none")]]
			out["notes"] = ScreenWords.w("codex.page.a_good_steward_wastes_less_and")
		"press":
			out["kind"] = ScreenWords.w("codex.page.book")
			out["line"] = ScreenWords.w("codex.page.printed_or_copied_by_hand_and")
			out["under"] = ScreenWords.w("codex.page.teaches_something_of", {"skill_family": _weapon(String(meta.get("skill_family", "")))})
			out["facts"] = [[ScreenWords.w("codex.page.teaches"), words(_weapon(String(meta.get("skill_family", ""))))]]
		"merc":
			out["kind"] = ScreenWords.w("codex.page.free_company")
			out["line"] = ScreenWords.w("codex.page.soldiers_for_hire_for_a_war_a")
			out["under"] = ScreenWords.w("codex.page.a_day_for_each", {"daily_wage_cp": coin(int(meta.get("daily_wage_cp", 0)))})
			out["facts"] = [[ScreenWords.w("codex.page.pay_each_day"), ScreenWords.w("codex.page.a_head", {"daily_wage_cp": coin(int(meta.get("daily_wage_cp", 0)))})], [ScreenWords.w("codex.page.in_a_fight"), ScreenWords.w("codex.page.strong") if int(meta.get("combat_power", 10)) >= 16 else ScreenWords.w("codex.page.steady")]]
			out["notes"] = ScreenWords.w("codex.page.leave_them_unpaid_and_they")


static func _weapon(w: String) -> String:
	return String({"Polearm": ScreenWords.w("codex.page.spears_and_poles"), "Blade": "swords", "Short": "knives", "Heavy": ScreenWords.w("codex.page.great_weapons"), "Unarmed": ScreenWords.w("codex.page.bare_hands")}.get(w, w.to_lower()))


static func _craft(out: Dictionary, entry: Dictionary, meta: Dictionary, generated: bool) -> void:
	var badge := String(entry.get("badge_primary", ""))
	out["kind"] = words(String({"Wardlock Tier": ScreenWords.w("codex.page.lock"), "Trap Mechanism": ScreenWords.w("codex.page.trap"), "Dungeon Mechanism": ScreenWords.w("codex.page.old_works"), "Citrus Cultivar": ScreenWords.w("codex.page.tree"), "Vineyard Terroir": ScreenWords.w("codex.page.vineyard"), "Biome Food-Web": ScreenWords.w("codex.page.hunters_and_hunted"), "Expedition Theatre": ScreenWords.w("codex.page.far_country"), "Apiary Honey": ScreenWords.w("codex.page.bee_yard"), "Tilt Circuit": ScreenWords.w("codex.page.tournament"), "Sumptuary Robe": ScreenWords.w("codex.page.garment"), "Weapon Class": ScreenWords.w("codex.page.weapon"), "Retinue Companion": ScreenWords.w("codex.page.companion"), "Canal Reach": ScreenWords.w("codex.page.canal")}.get(badge, badge)))
	out["under"] = String(entry.get("badge_secondary", "")).replace("G-33 ", "").replace(" & ", " and ") if generated else ""
	if generated:
		out["line"] = String((data().get("craft_lines", {}) as Dictionary).get(badge, ScreenWords.w(HINT)))
	var keys: Array = CRAFT_ORDER.duplicate()
	for k: String in CRAFT_FACTS:
		if not k in keys:
			keys.append(k)
	var f: Array = []
	var said := {}
	for k: String in keys:
		if f.size() >= 4 or not meta.has(k):
			continue
		var how: Array = ScreenWords.said(CRAFT_FACTS[k])
		var t := _say(meta[k], String(how[1]))
		if t != "" and not said.has(how[0]):
			said[how[0]] = true
			f.append([how[0], t])
	out["facts"] = f


static func _say(v: Variant, how: String) -> String:
	match how:
		"coin": return coin(int(v)) if int(v) > 0 else ""
		"text": return String(v).replace(" / ", ", ").replace(" & ", " and ")
		"slug": return words(String(v))
		"kg": return "%s kilograms" % str(snappedf(float(v), 0.1)).trim_suffix(".0")
		"km": return "%d kilometres" % int(v)
		"m": return "%d metres" % int(v)
		"days": return "%d days" % int(v) if int(v) > 0 else ""
		"times": return "%s times" % str(float(v) / 10.0).trim_suffix(".0")
		"pounds": return "%d pounds" % (int(v) / 100)
		"karats": return "%d karats" % int(v) if int(v) > 0 else ""
		"share": return "%d parts in a hundred" % (int(v) / 100)
		"yesno": return "Yes" if bool(v) else "No"
	return ""
