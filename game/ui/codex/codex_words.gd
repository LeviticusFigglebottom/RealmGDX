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
const PlayerWordsT := preload("res://ui/kit/player_words.gd")
const COIN := ValleyDeeds.COIN_WORD

static var _data: Dictionary = {}

## Facts of the craft pages that mean something to a reader: key -> [label, how it is said].
const CRAFT_FACTS := {
	"base_value_cp": ["Worth", "coin"], "base_cask_value_cp": ["A cask fetches", "coin"], "base_gross_cp": ["A day's takings", "coin"],
	"base_summer_price_cp": ["In summer", "coin"], "base_ticket_cp": ["A place to watch", "coin"], "base_contract_cp": ["Made to order", "coin"],
	"commission_base_cp": ["Made to order", "coin"], "commission_fee_cp": ["Made to order", "coin"], "build_cost_cp": ["To build", "coin"],
	"body_build_cp": ["To build", "coin"], "keel_cost_cp": ["To lay down", "coin"], "upgrade_cost_cp": ["To build", "coin"],
	"craft_cost_cp": ["To make", "coin"], "craft_fee_cp": ["To make", "coin"], "cost_cp": ["Costs", "coin"], "base_cost_cp": ["Costs", "coin"],
	"material_cost_cp": ["The metal costs", "coin"], "shell_cost_cp": ["A shell costs", "coin"], "dose_cost_cp": ["A measure costs", "coin"],
	"origin_price_cp": ["Where it comes from", "coin"], "court_fee_cp": ["The court takes", "coin"], "fine_cp": ["The fine", "coin"],
	"base_fine_cp": ["The fine", "coin"], "acquisition_fee_cp": ["To keep one", "coin"], "daily_feed_cp": ["Its feed, a day", "coin"],
	"default_purse_cp": ["The purse", "coin"], "discovery_bounty_cp": ["Paid for the map", "coin"], "grind_fee_cp": ["The grinder asks", "coin"],
	"motto": ["Motto", "text"], "latin": ["The learned call it", "text"], "metal": ["Metal", "text"], "karats": ["Fineness", "karats"],
	"mineral_oxide": ["Coloured with", "slug"], "mineral_salt": ["Coloured with", "slug"], "base_load_capacity_kg": ["Carries", "kg"],
	"weight_kg": ["Weight", "kg"], "gaol_days": ["In the cells", "days"], "crime_deed": ["The deed", "text"], "grape_cultivar": ["Grape", "text"],
	"honey_label": ["Sold as", "text"], "mead_title": ["Makes", "text"], "color_name": ["Colour", "slug"], "default_name": ["Its name", "text"],
	"season_name": ["Held in", "text"], "season": ["Held in", "text"], "length_km": ["Length", "km"], "altitude_m": ["Height", "m"],
	"hazard_summary": ["What kills there", "text"], "diet_kind": ["Eats", "slug"], "coat": ["Coat", "text"], "cargo_focus": ["Carries", "slug"],
	"magnification_tenths": ["Brings things nearer", "times"], "draw_lb_bp": ["Draw", "pounds"], "needs_remedy_id": ["Eased by", "slug"],
	"vault": ["Found in", "text"], "parryable": ["Can be parried", "yesno"], "blockable": ["Can be blocked", "yesno"],
	"downstream": ["Made for", "text"], "seigniorage_bp": ["The mint keeps", "share"],
}
const CRAFT_ORDER := ["motto", "default_name", "honey_label", "grape_cultivar", "latin", "crime_deed", "fine_cp", "base_fine_cp", "gaol_days"]

const HOURS := {"all_day": "By day and by night", "crepuscular": "At dawn and dusk", "diurnal": "By day", "nocturnal": "By night"}
const PLACED := {
	"slope_with_ore": "On hillsides with ore in them", "near_road_hidden": "Near a road, out of sight of it", "ridge_or_plain": "On ridges and open plains",
	"open_flat": "On open, level ground", "blight_center": "Where the blight is worst", "monster_territory": "Where monsters hold the ground",
	"dune_trough": "Between the dunes", "trade_route": "Along the trade roads", "settlement_square": "In a town square", "river_or_tidal": "On rivers and tidal water",
	"hilltop_near_road": "On a hill by the road", "lone_tree": "Where one tree stands alone", "estate": "On a lord's land", "remote": "Far from any road",
	"geothermal": "Where the ground is hot", "anomaly": "Where nothing is as it should be", "biome_native": "In one kind of country only", "settlement_edge": "At the edge of a town",
	"outside_settlement": "Outside the walls", "high_or_hidden": "High up, or well hidden", "road_side": "By the roadside", "low_flat": "On low ground",
	"river_road_crossing": "Where a road crosses a river", "rise_near_fields": "On a rise by the fields", "glade_or_village_edge": "In a glade, or where a village ends",
	"deep_wild": "Deep in the wild", "remote_high": "High up and far from any road",
}
const CLEARED := {
	"ruin_then_recolonise": "Others may move in", "burned_camp": "Burned out", "resealed_or_robbed": "Sealed again, or robbed", "burned": "Burned",
	"appeased": "Left in peace", "smoked_out": "Smoked out", "cult_broken": "The cult is broken",
}
const KIND_HINTS := {
	"structure": "You have heard of such a building. Stand in one, and there will be more to write.",
	"biome": "You have not walked in that country yet.", "fauna": "You have heard of it. Follow one in the wild to learn its ways.",
	"bestiary": "So far, only what is told by the fire. Meet one, if you must, and write down what is true.",
	"lair": "People talk of such places. Nobody who talks has been inside.", "school": "You have not seen this magic done.",
	"form": "You have not seen a spell take this shape.", "reagent": "You have never held any.", "alchemy_formula": "You have not brewed it.",
	"exotic_forge": "There is said to be such a forge.", "poi": "Somewhere off the road. Go and look.", "backlog_poi": "Somewhere off the road. Go and look.",
	"realm": "You know the shield, but not who bears it.", "culture_archetype": "You know the shield, but not who bears it.",
}
const HINT := "You have heard the name, and not much more."
const FACT_UNKNOWN := "Not known yet"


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
	return "%d %s" % [n, COIN]


## High, fair or low, for a share of a hundred.
static func degree(pct: int) -> String:
	return "great" if pct >= 82 else "good" if pct >= 72 else "fair" if pct >= 55 else "little"


static func page(entry: Dictionary, known: bool) -> Dictionary:
	var kind := String(entry.get("kind", ""))
	var chap := String(entry.get("chapter", ""))
	var meta: Dictionary = entry.get("meta", {})
	var own: Dictionary = (data().get("entries", {}) as Dictionary).get(String(entry.get("id", "")), {})
	var out := {"title": _title(String(entry.get("title", ""))), "kind": "", "under": "", "line": _first_line(entry), "facts": [], "notes": "",
		"hint": String(KIND_HINTS.get(kind, HINT))}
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
	out["kind"] = {"school": "School", "seat": "Seat", "hospice": "Hospice"}.get(String(meta.get("role", "")), words(String(meta.get("role", "building"))))
	out["under"] = {"urban": "Found in towns", "rural": "Found among farms", "wild": "Found far from any town", "both": "Found in town and country"}.get(String(meta.get("setting", "")), "")
	var rooms := listed(entry.get("rooms", []), 5)
	var f: Array = [["Where", words(String(out["under"]).trim_prefix("Found "))]]
	f.append(["Inside", (rooms if rooms != "" else "One open space") if known else FACT_UNKNOWN])
	if bool(meta.get("tall", false)):
		f.append(["From afar", "Its roof shows over the others"])
	if bool(meta.get("dark", false)):
		f.append(["Beware", "Not a good place after dark"])
	out["facts"] = f


static func _biome(out: Dictionary, meta: Dictionary, known: bool) -> void:
	var day := int(meta.get("day_temp_dc", 160)) / 10
	var night := int(meta.get("night_temp_dc", 80)) / 10
	out["kind"] = {"temperate": "Mild country", "boreal_alpine": "Cold country", "wetland_coastal": "Wet country", "arid_desert": "Dry country", "subterranean": "Under the earth"}.get(String(meta.get("climate_band", "")), "Country")
	out["under"] = "What you hear: %s" % String(meta.get("acoustic_label", "")).to_lower().replace(" & ", " and ")
	out["facts"] = [
		["Weather", "%s by day, %s by night" % [_warmth(day), _warmth(night).to_lower()]],
		["Wind", "Hard" if int(meta.get("wind_mult_pct", 100)) >= 130 else "Sheltered" if int(meta.get("wind_mult_pct", 100)) <= 70 else "As it comes"],
		["Fog", "Often" if int(meta.get("fog_bps", 2000)) >= 4000 else "Some mornings" if int(meta.get("fog_bps", 2000)) >= 1500 else "Seldom"],
		["Winter", "Water freezes" if bool(meta.get("freezes_in_winter", false)) else "No ice"],
		["What lives there", listed(meta.get("fauna", [])) if known else FACT_UNKNOWN],
	]
	var feat := listed(meta.get("features", []), 5)
	out["notes"] = "Look for: %s." % feat.to_lower() if feat != "" else ""


static func _warmth(c: int) -> String:
	return "Bitter cold" if c <= -10 else "Freezing" if c <= 0 else "Cold" if c <= 8 else "Cool" if c <= 14 else "Mild" if c <= 21 else "Warm" if c <= 29 else "Burning hot"


static func _yields(raw: String) -> String:
	return RegEx.create_from_string("(\\d)x\\b").sub(raw, "$1", true).replace(" cp", " coppers").to_lower()


static func _fauna(out: Dictionary, meta: Dictionary, known: bool) -> void:
	var role := String(meta.get("role", ""))
	out["kind"] = {"predator": "Hunter", "cave_fauna": "Cave dweller", "avian": "Bird", "prey": "Grazer", "aquatic": "Fish", "livestock": "Livestock"}.get(role, words(role))
	var hours := String(HOURS.get(String(meta.get("activity", "")), "At any hour"))
	out["under"] = "Abroad %s" % hours.to_lower()
	out["line"] = "%s, abroad %s. It keeps to the %s, and shelters in the %s." % [String(out["kind"]), hours.to_lower(), low(String(meta.get("open_zone", "open"))), low(String(meta.get("sheltered_zone", "thickets")))]
	out["facts"] = [
		["Seen", hours], ["Lives in", listed(meta.get("habitats", []), 5)],
		["Gives", _yields(String(meta.get("harvest_yields", ""))) if known else FACT_UNKNOWN],
	]


static func _beast(out: Dictionary, entry: Dictionary, meta: Dictionary, known: bool) -> void:
	out["kind"] = words(String(meta.get("family", "monster")))
	out["under"] = "%s, %s" % [words(String(meta.get("archetype", ""))), "by night only" if bool(meta.get("night_only", false)) else "by day or night"]
	out["facts"] = [
		["Lives in", listed(meta.get("habitats", []), 5) if not (meta.get("habitats", []) as Array).is_empty() else "Wherever people are"], ["Lairs in", listed(meta.get("lairs", []), 3) if not (meta.get("lairs", []) as Array).is_empty() else "Nowhere known"],
		["Carries", listed(meta.get("loot", []), 4) if known else FACT_UNKNOWN],
	]
	for l: String in String(entry.get("field_notes", entry.get("visible_field_notes", ""))).split("\n"):
		if l.begins_with("Field Tells: "):
			out["notes"] = "Signs of it: %s" % RegEx.create_from_string("\\s*\\([^)]*(?:_|Builder)[^)]*\\)").sub(l.trim_prefix("Field Tells: "), "", true)


static func _lair(out: Dictionary, meta: Dictionary) -> void:
	out["kind"] = {"dread": "Dreadful place", "water": "Lair by water", "den": "Den", "fey": "Fey place", "haunt": "Haunt", "camp": "Camp", "burial": "Burial place", "ruin": "Ruin", "nest": "Nest", "arcane": "Place of magic", "fire": "Place of fire"}.get(String(meta.get("lair_class", "")), "Lair")
	var cap := int(meta.get("capacity", 0))
	var km := int(round(float(int(meta.get("raid_radius_km_tenths", 60))) / 10.0))
	out["under"] = "A lair"
	out["facts"] = [["How many", "One, or a few" if cap <= 4 else "A dozen at most" if cap <= 12 else "A whole camp of them" if cap <= 30 else "More than one can count"],
		["They come out as far as", "%d kilometres" % km if km > 0 else "The door"],
		["Once cleared", String(CLEARED.get(String(meta.get("on_cleared", "")), words(String(meta.get("on_cleared", "")))))]]


static func _arms(out: Dictionary, _entry: Dictionary, meta: Dictionary) -> void:
	out["kind"] = "Arms"
	var blazon := String(meta.get("blazon", ""))
	var a_realm := int(meta.get("faction_id", 0)) > 0 or String(meta.get("capital_name", "")) != ""
	out["under"] = "%s, with a %s" % [words(String(meta.get("division", "plain"))), low(String(meta.get("charge", "blank field")))]
	out["line"] = "As the heralds say it: %s." % blazon.trim_suffix(".") if blazon != "" else "A shield nobody has described yet."
	if not a_realm:
		out["facts"] = [["Borne by", "The old houses of this people"]]
		return
	var wars := int(meta.get("wars", 0))
	out["facts"] = [["Capital", String(meta.get("capital_name", ""))], ["Ruled by", String(meta.get("leader_name", "A council"))],
		["Towns", str(int(meta.get("town_count", 0)))], ["Wars", "None now" if wars == 0 else str(wars)]]


static func _school(out: Dictionary, meta: Dictionary, known: bool) -> void:
	out["kind"] = "School of magic"
	out["under"] = {"harmful": "Its use on others is a crime", "utility": "Allowed, with care", "benign": "Welcome almost anywhere", "feared": "Feared, and often forbidden"}.get(String(meta.get("legality_base", "")), "")
	out["facts"] = [["Who works it", words(String(meta.get("practitioner", "")))], ["The least it asks", "%d will" % int(meta.get("base_cost", 6))],
		["Fed by", listed(meta.get("paired_reagents", []))], ["Spells", listed(meta.get("sample_spells", []), 5) if known else FACT_UNKNOWN]]


static func _form(out: Dictionary, meta: Dictionary) -> void:
	out["kind"] = "Shape of a spell"
	var r := int(meta.get("range_m_tenths", 0)) / 10
	var c := int(meta.get("cost_mult_tenths", 10))
	out["title"] = String(meta.get("form_name", out["title"]))
	out["under"] = "Close to the hand" if r <= 3 else "Reaches about %d metres" % r
	out["facts"] = [["Reach", "An arm's length" if r <= 3 else "%d metres" % r], ["Asks", "Less will than most" if c < 10 else "As much will as most" if c == 10 else "More will than most" if c < 20 else "A great deal of will"],
		["Seen from", "%d metres" % int(meta.get("witness_radius_m", 15))]]


static func _reagent(out: Dictionary, meta: Dictionary) -> void:
	out["kind"] = "Reagent"
	out["under"] = words(listed(meta.get("nouns", []))).to_lower()
	out["under"] = words(String(out["under"]))
	var src: PackedStringArray = []
	for s: Variant in (meta.get("sources", []) as Array):
		src.append(String(s).replace("_", " "))
	var subs := listed(meta.get("substances", []))
	out["facts"] = [["Known as", String(out["under"])], ["Comes from", words(", ".join(src))],
		["Feeds", "Any school" if subs.begins_with("*") else {"Sanctity profane": "Profane magic", "Sanctity": "Blessing", "Charge": "Storm", "Mind": "Dreams"}.get(subs, subs)]]


static func _alchemy(out: Dictionary, meta: Dictionary) -> void:
	var how := String({"throw": "Thrown", "drink": "Drunk", "coat": "Spread on a blade", "burn": "Burned"}.get(String(meta.get("delivery", "")), "Used at once"))
	var base := low(String(meta.get("default_base", "water")))
	var proc := String({"alch.distil": "distilled", "alch.decoct": "boiled down", "alch.steep": "steeped", "alch.calcine": "burned to ash"}.get(String(meta.get("process", "")), "brewed"))
	out["kind"] = "Alchemy"
	out["under"] = "%s, from a base of %s" % [words(proc), base]
	out["line"] = "What you put in is %s, with %s for a base. It is meant to be %s." % [proc, base, how.to_lower()]
	out["facts"] = [["How it is used", how], ["The still runs", "Gently" if int(meta.get("heat_hi_c", 100)) <= 90 else "At a boil" if int(meta.get("heat_hi_c", 100)) <= 100 else "White hot"],
		["Mind", "Spirit fumes and an open flame" if base == "spirit" else "The fumes, if what you burn is foul" if proc == "burned to ash" else "Nothing much"]]


static func _forge(out: Dictionary, meta: Dictionary) -> void:
	out["kind"] = "Forge"
	var fire := String({"hs.magic_flame": "a flame that no wood feeds", "hs.holy_flame": "a hallowed flame", "hs.monster_breath": "a dragon's breath", "hs.solar_lens": "the sun, through great lenses", "hs.ember_core": "a core of embers that never cools", "hs.volcanic_vent": "the fire under the mountain"}.get(String(meta.get("heat_source", "")), "a fire like no other"))
	out["under"] = "Fired by %s" % fire
	out["line"] = "A forge fired by %s, for metals that no common hearth will soften." % fire
	var skill := int(meta.get("min_skill", 0))
	out["facts"] = [["Stands", {"arcane_focus": "Where magic gathers", "consecrated_hearth": "In a temple", "dragon_pact": "Where a dragon allows it", "open_sky_day": "Under open sky, by day", "guild_kiln": "In a guild's yard", "volcanic_vent": "Over a vent"}.get(String(meta.get("requires_site_tag", "")), "Nobody knows")],
		["Wants", "A practised smith" if skill < 50 else "A master smith"]]


static func _place(out: Dictionary, meta: Dictionary) -> void:
	var where := String(meta.get("placement", ""))
	out["kind"] = "Dark place" if bool(meta.get("dark", false)) else "Landmark"
	out["under"] = String(PLACED.get(where, "In the %s" % low(where).replace(" or ", " or the ")))
	var why := {"threat": "danger", "lost_item": "lost things", "caravan_missing": "missing carts", "shortage": "want", "heresy": "heresy", "debt": "debts", "feud": "feuds", "missing_person": "missing people", "succession": "heirs", "siege": "war", "plot_forming": "plots"}
	var talk: PackedStringArray = []
	for s: Variant in (meta.get("situations", []) as Array):
		talk.append(String(why.get(String(s), low(String(s)))))
	out["facts"] = [["Where", String(out["under"])], ["In this country", listed(meta.get("biomes", []), 4) if not (meta.get("biomes", []) as Array).is_empty() else "Anywhere"]]
	if not talk.is_empty():
		out["facts"].append(["People speak of", words(", ".join(talk))])


static func _institution(out: Dictionary, entry: Dictionary, meta: Dictionary, kind: String) -> void:
	match kind:
		"guild":
			out["kind"] = "Guild"
			out["line"] = "The guild that answers for %s, and for who may sell them." % low(String(meta.get("staple_good", "its trade")))
			out["under"] = "Their mark: %s" % String(meta.get("hallmark_prefix", ""))
			out["facts"] = [["Makes", String(meta.get("staple_good", ""))], ["To learn the trade", coin(int(meta.get("tuition_cp", 60)))], ["Dues, each week", coin(int(meta.get("weekly_dues_cp", 20)))], ["For selling without leave", "%s to pay" % coin(int(meta.get("tariff_fine_cp", 120)))]]
		"college":
			out["kind"] = "College"
			out["line"] = "A college of %s." % String(meta.get("specialty", "magic")).replace(" & ", " and ")
			out["under"] = "\"%s\"" % String(meta.get("motto", ""))
			out["facts"] = [["Studies", String(meta.get("specialty", "")).replace(" & ", " and ")], ["In the eyes of the law", "Allowed" if bool(meta.get("orthodox_sanctioned", true)) else "Forbidden"], ["Motto", String(meta.get("motto", ""))]]
		"syndicate":
			out["kind"] = "Thieves"
			out["line"] = "They deal in %s, and sign their work with a %s." % [String(meta.get("specialty", "")).to_lower().replace(" & ", " and "), String(meta.get("cant_mark", "")).to_lower().replace(" & ", " and ")]
			out["under"] = "Hunted by the watch"
			out["facts"] = [["Deal in", String(meta.get("specialty", ""))], ["Their sign", String(meta.get("cant_mark", ""))], ["Their fence keeps", "%d parts in a hundred" % int(meta.get("fence_cut_pct", 20))]]
		"ore":
			var pure := int(meta.get("purity_pct", 70))
			var depth := String(meta.get("stratum_label", "")).get_slice("(", 1).trim_suffix(")").trim_suffix("m") if String(meta.get("stratum_label", "")).contains("(") else ""
			out["kind"] = "Ore"
			out["line"] = "%s ore, dug from %s ground." % ["Rich" if pure >= 75 else "Good" if pure >= 60 else "Poor", String(meta.get("terrain", "")).to_lower()]
			out["under"] = "About %s metres down" % depth if depth.is_valid_int() else "Under %s ground" % String(meta.get("terrain", "")).to_lower()
			out["facts"] = [["Found under", words(String(meta.get("terrain", "")))], ["A cartload fetches", coin(int(meta.get("value_per_ton_cp", 40)))]]
			if depth.is_valid_int():
				out["facts"].append(["How deep", "%s metres" % depth])
		"law":
			out["kind"] = "Law"
			out["under"] = "Who inherits"
		"road":
			var t := int(meta.get("threat_pct", 20))
			var ways := {"PARLEY_INTIMIDATE": "talk", "BRIBE_TOLL": "pay", "STEALTH_BYPASS": "slip past", "COMBAT_CLEAR": "fight", "TRADE_CURIO": "trade", "LOOT_WRECKAGE": "search it", "BLESS_SHRINE": "leave an offering", "RESCUE_ESCORTS": "help them"}
			var can: PackedStringArray = []
			for a: Variant in (meta.get("approaches", []) as Array):
				can.append(String(ways.get(String(a), low(String(a)))))
			out["kind"] = "On the road"
			out["line"] = "Something a traveller may come upon between one town and the next."
			out["under"] = "Harmless, for the most part" if t < 25 else "Be careful" if t < 55 else "Deadly"
			out["facts"] = [["Danger", String(out["under"])], ["You may", words(", ".join(can))]]
			if int(meta.get("clear_bounty_cp", 0)) > 0:
				out["facts"].append(["Paid for a clear road", coin(int(meta["clear_bounty_cp"]))])
			if int(meta.get("base_toll_cp", 0)) > 0:
				out["facts"].append(["The toll", coin(int(meta["base_toll_cp"]))])
		"breed":
			out["kind"] = {"Equine": "Horse", "Canine": "Hound", "Raptor": "Hawk", "Avian": "Hawk"}.get(String(meta.get("breed_class", "")), "Bloodline")
			out["line"] = "Bred for the stables, mews and kennels of great houses."
			out["under"] = "Worth %s" % coin(int(meta.get("base_value_cp", 600)))
			out["facts"] = [["Speed", words(degree(int(meta.get("speed_pct", 70))))], ["Wind", words(degree(int(meta.get("stamina_pct", 70))))], ["Courage", words(degree(int(meta.get("courage_pct", 70))))], ["Patience", words(degree(int(meta.get("temperament_pct", 70))))]]
		"estate":
			out["kind"] = "Estate"
			out["line"] = "A house and its land, held by deed."
			out["under"] = "The deed costs %s" % coin(int(meta.get("deed_price_cp", 0)))
			out["facts"] = [["The deed", coin(int(meta.get("deed_price_cp", 0)))], ["Rooms", str(int(meta.get("room_slot_cap", 0)))], ["Tenants", str(int(meta.get("tenant_holdings", 0))) if int(meta.get("tenant_holdings", 0)) > 0 else "None"]]
			out["notes"] = "A good steward wastes less, and a groom gets the carts in cheaper."
		"press":
			out["kind"] = "Book"
			out["line"] = "Printed or copied by hand, and read until it falls apart."
			out["under"] = "Teaches something of %s" % _weapon(String(meta.get("skill_family", "")))
			out["facts"] = [["Teaches", words(_weapon(String(meta.get("skill_family", ""))))]]
		"merc":
			out["kind"] = "Free company"
			out["line"] = "Soldiers for hire, for a war, a siege or a long road."
			out["under"] = "%s a day for each" % coin(int(meta.get("daily_wage_cp", 0)))
			out["facts"] = [["Pay, each day", "%s a head" % coin(int(meta.get("daily_wage_cp", 0)))], ["In a fight", "Strong" if int(meta.get("combat_power", 10)) >= 16 else "Steady"]]
			out["notes"] = "Leave them unpaid, and they leave you, or change sides."


static func _weapon(w: String) -> String:
	return String({"Polearm": "spears and poles", "Blade": "swords", "Short": "knives", "Heavy": "great weapons", "Unarmed": "bare hands"}.get(w, w.to_lower()))


static func _craft(out: Dictionary, entry: Dictionary, meta: Dictionary, generated: bool) -> void:
	var badge := String(entry.get("badge_primary", ""))
	out["kind"] = words(String({"Wardlock Tier": "Lock", "Trap Mechanism": "Trap", "Dungeon Mechanism": "Old works", "Citrus Cultivar": "Tree", "Vineyard Terroir": "Vineyard", "Biome Food-Web": "Hunters and hunted", "Expedition Theatre": "Far country", "Apiary Honey": "Bee yard", "Tilt Circuit": "Tournament", "Sumptuary Robe": "Garment", "Weapon Class": "Weapon", "Retinue Companion": "Companion", "Canal Reach": "Canal"}.get(badge, badge)))
	out["under"] = String(entry.get("badge_secondary", "")).replace("G-33 ", "").replace(" & ", " and ") if generated else ""
	if generated:
		out["line"] = String((data().get("craft_lines", {}) as Dictionary).get(badge, HINT))
	var keys: Array = CRAFT_ORDER.duplicate()
	for k: String in CRAFT_FACTS:
		if not k in keys:
			keys.append(k)
	var f: Array = []
	var said := {}
	for k: String in keys:
		if f.size() >= 4 or not meta.has(k):
			continue
		var how: Array = CRAFT_FACTS[k]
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
