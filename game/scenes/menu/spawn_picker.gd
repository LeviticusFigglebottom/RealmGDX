class_name M6SpawnPicker
extends RefCounted

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const Art := preload("res://ui/kit/ui_art.gd")
const _JourneyStart := preload("res://scenes/valley/journey_start.gd")
## Integrated M6 Multiplayer-Ready Jump-In Spawn Picker with Deterministic Generated Backgrounds.
## Built on canonical Step 0 `DataRoot`, `MenuFormat` (`RealmRng`), and live `Chronicle` DLL.
## Strictly obeys `docs/MULTIPLAYER_READY.md`:
##   - Zero player singletons; all selection, background, and join state is keyed by `player_slot` (0..254).
##   - Zero unseeded global RNG; all background generation is a pure deterministic function of
##     (world state hash, tick, settlement_id, player_slot, live Chronicle settlement/event/price data).

const CULTURE_NAMES_BY_STYLE := {  # l10n: ok (names of people, the same in every tongue)
	"anglo": {
		"given": ["Aldwin", "Bram", "Cuthbert", "Edith", "Gareth", "Hilda", "Maren", "Osric", "Rowan", "Wulfric"],
		"bynames": ["of the Ford", "Miller", "Cooper", "Thatcher", "Ashford", "Redbrook", "Tanner", "Wainwright"],
	},
	"norse": {
		"given": ["Astrid", "Bjorn", "Eirik", "Freya", "Gunnar", "Halvard", "Ingrid", "Leif", "Sigrid", "Torsten"],
		"bynames": ["Frostmane", "Ironhand", "Fellwalker", "Stoneshield", "Skald", "Oakhaven", "Redoar", "Stormborn"],
	},
	"latin": {
		"given": ["Aurelia", "Cassian", "Decimus", "Flavia", "Julius", "Livia", "Marcus", "Octavia", "Sabina", "Valerius"],
		"bynames": ["Verrus", "Corvus", "Marcellus", "Severin", "Aurelian", "Lucan", "Cato", "Vesper"],
	},
	"fey": {
		"given": ["Bramble", "Clover", "Elowen", "Fennel", "Glimmer", "Lark", "Moss", "Rowan", "Sorrel", "Thistle"],
		"bynames": ["Dewstep", "Boughward", "Greenmantle", "Hollowreed", "Nightbloom", "Fernbrook", "Briar", "Mothwing"],
	},
	"mixed": {
		"given": ["Arden", "Corin", "Dara", "Kestrel", "Lyra", "Orin", "Sable", "Tamsin", "Vane", "Yarrow"],
		"bynames": ["Wayfarer", "Longstride", "Cinder", "Saltwind", "Duskwatch", "Ironwood", "Highroad", "Flint"],
	},
}

var _cultures_ordered: Array[Dictionary] = []
var _biomes_by_id: Dictionary = {}
const LandOf := preload("res://world/region/land_of.gd")
## (settlement id, the Chronicle's word) -> the land it stands in, "" while that is not known (JourneyPlaces.land_of).
var land_of := Callable()

# Strictly per-slot state maps (MULTIPLAYER_READY.md: never a single global player!)
var _slot_settlement: Dictionary = {}
var _slot_backgrounds: Dictionary = {}
var _slot_selected_bg: Dictionary = {}
var _slot_joined: Dictionary = {}
var _slot_joined_world: Dictionary = {}


func _init() -> void:
	_load_catalogs()


func _load_catalogs() -> void:
	_cultures_ordered.clear()
	_biomes_by_id.clear()

	var cdata: Variant = DataRoot.load_json("cultures/_index.json")
	if cdata is Dictionary:
		for c in (cdata as Dictionary).get("cultures", []):
			if c is Dictionary and bool((c as Dictionary).get("playable_origin", true)):
				_cultures_ordered.append((c as Dictionary).duplicate(true))
	if _cultures_ordered.is_empty():
		_cultures_ordered = [
			{"id": "hearthfolk", "style_family": "anglo"},
			{"id": "fjordfolk", "style_family": "norse"},
			{"id": "imperial", "style_family": "latin"},
			{"id": "clanfolk", "style_family": "anglo"},
			{"id": "fenfolk", "style_family": "anglo"},
		]

	var bdata: Variant = DataRoot.load_json("biomes/_index.json")
	if bdata is Dictionary:
		for b in (bdata as Dictionary).get("biomes", []):
			if b is Dictionary and (b as Dictionary).has("id"):
				_biomes_by_id[String((b as Dictionary)["id"])] = (b as Dictionary).duplicate(true)


func reset_slots() -> void:
	_folk = {}
	_slot_settlement.clear()
	_slot_backgrounds.clear()
	_slot_selected_bg.clear()
	_slot_joined.clear()
	_slot_joined_world.clear()


static func _is_live_chronicle(ch: Object) -> bool:
	if ch == null or not is_instance_valid(ch):
		return false
	if not ClassDB.class_exists("Chronicle") or not ch.is_class("Chronicle"):
		return false
	return not String(ch.state_hash()).is_empty()


func get_slot_state(player_slot: int) -> Dictionary:
	return {
		"slot": player_slot,
		"settlement_id": int(_slot_settlement.get(player_slot, 0)),
		"selected_bg_id": String(_slot_selected_bg.get(player_slot, "")),
		"backgrounds": (_slot_backgrounds.get(player_slot, []) as Array).duplicate(true),
		"joined": (_slot_joined.get(player_slot, {}) as Dictionary).duplicate(true),
	}


func get_selected_background(player_slot: int) -> Dictionary:
	var sel_id := String(_slot_selected_bg.get(player_slot, ""))
	for bg in (_slot_backgrounds.get(player_slot, []) as Array):
		if bg is Dictionary and String((bg as Dictionary).get("id", "")) == sel_id:
			return (bg as Dictionary).duplicate(true)
	return {}


func slot_digest(player_slot: int) -> String:
	return MenuFormat.hex_digest(JSON.stringify(get_slot_state(player_slot), "", true))


## Queries live Chronicle state and builds a rich settlement roster with biome, culture, realm,
## food security, unrest, active situations, local 8-good prices, resident notables, and recent history.
func inspect_settlements(ch: Object) -> Array[Dictionary]:
	if not _is_live_chronicle(ch):
		return []
	var view_obj: Object = ch.view()
	var provinces_by_id := {}
	for p in ch.get_provinces():
		provinces_by_id[int((p as Dictionary)["id"])] = p

	var realms_by_id := {}
	for r in ch.get_realms():
		realms_by_id[int((r as Dictionary)["id"])] = r

	var notables_by_st := {}
	for n in ch.get_notables(0):
		var nd: Dictionary = n
		var res_id := int(nd.get("residence", 0))
		if not notables_by_st.has(res_id):
			notables_by_st[res_id] = []
		(notables_by_st[res_id] as Array).append(nd)

	var events_by_place := {}
	var events_by_realm := {}
	var recent_raw: Array = ch.events_since(0, 0.35, false)
	var start_ev := maxi(0, recent_raw.size() - 250)
	for i in range(recent_raw.size() - 1, start_ev - 1, -1):
		var ev: Dictionary = recent_raw[i]
		var pid := int(ev.get("place", 0))
		var parsed := MenuFormat.parse_event_line(String(ev.get("text", "")), int(ev.get("tick", 0)))
		var rec := {
			"id": int(ev.get("id", 0)),
			"tick": int(ev.get("tick", 0)),
			"date": String(parsed["date"]),
			"tag": String(parsed["tag"]),
			"tag_label": String(parsed["tag_label"]),
			"body": String(parsed["body"]),
			"display": String(parsed["display"]),
		}
		if not events_by_place.has(pid):
			events_by_place[pid] = []
		if (events_by_place[pid] as Array).size() < 5:
			(events_by_place[pid] as Array).append(rec)
		if realms_by_id.has(pid):
			if not events_by_realm.has(pid):
				events_by_realm[pid] = []
			if (events_by_realm[pid] as Array).size() < 5:
				(events_by_realm[pid] as Array).append(rec)

	var roster: Array[Dictionary] = []
	for s in ch.get_settlements():
		var sd: Dictionary = s
		var sid := int(sd["id"])
		var prov_id := int(sd.get("province", 0))
		var prov: Dictionary = provinces_by_id.get(prov_id, {})
		var biome_raw := String(prov.get("biome", "temperate_meadow"))
		var biome_id := _normalize_biome_id(biome_raw)
		var biome_label := _biome_display_name(biome_id, biome_raw)
		if land_of.is_valid():
			biome_id = String(land_of.call(sid, biome_raw))
			biome_label = LandOf.name_of(biome_id)

		var site_desc: Dictionary = ch.get_site_descriptor(sid)
		var culture_idx := int(site_desc.get("culture", 0))
		var culture_meta := _culture_meta_for(culture_idx, sid)
		var culture_id := String(culture_meta["id"])
		var culture_name := culture_id.replace("_", " ").capitalize()
		var culture_style := String(culture_meta.get("style_family", "anglo"))

		var owner_id := int(sd.get("owner", 0))
		var realm: Dictionary = realms_by_id.get(owner_id, {})
		var realm_name := String(realm.get("name", ScreenWords.w("new_game.independent")))
		var realm_color := Color(realm.get("color", Color("#6b7f99")))
		var ruler_name := String(realm.get("leader_name", ScreenWords.w("new_game.the_local_council")))

		# Live 8-good prices from read-only ChronicleView
		var price_board: Dictionary = view_obj.prices(sid) if view_obj != null else ch.prices(sid)
		var goods_list: Array[Dictionary] = []
		var dearest := {"label": ScreenWords.w("new_game.grain"), "price": 1.0, "ratio": 1.0, "band": "fair"}
		var cheapest := {"label": ScreenWords.w("new_game.timber"), "price": 1.0, "ratio": 99.0, "band": "fair"}
		for g in price_board.get("goods", []):
			var gd: Dictionary = g
			var tid := String(gd.get("theme_id", "grain"))
			var glbl := ScreenWords.w(MenuFormat.GOOD_LABELS.get(tid, tid.capitalize()))
			var ratio := float(gd.get("index_ratio", 1.0))
			var row := {
				"theme_id": tid,
				"label": glbl,
				"price": float(gd.get("price", 1.0)),
				"ratio": ratio,
				"band": String(gd.get("band", "fair")),
				"stock": float(gd.get("stock", 0.0)),
			}
			goods_list.append(row)
			if ratio > float(dearest["ratio"]):
				dearest = row
			if ratio < float(cheapest["ratio"]):
				cheapest = row

		# Live active situations from read-only ChronicleView
		var raw_sits: Array = view_obj.get_active_situations(sid) if view_obj != null else ch.get_active_situations(sid)
		var situations: Array[Dictionary] = []
		for sit in raw_sits:
			var sitd: Dictionary = sit
			situations.append({
				"id": int(sitd.get("id", 0)),
				"kind": String(sitd.get("kind_token", "shortage")),
				"stage": String(sitd.get("clock_stage_token", "simmer")),
				"days_remaining": maxi(0, int(sitd.get("days_remaining", 0))),
				"urgency": float(sitd.get("urgency", 0.5)),
			})

		var st_events: Array = (events_by_place.get(sid, []) as Array).duplicate(true)
		if st_events.is_empty() and events_by_realm.has(owner_id):
			st_events = (events_by_realm[owner_id] as Array).duplicate(true)

		roster.append({
			"id": sid,
			"name": String(sd.get("name", ScreenWords.w("new_game.settlement"))),
			"tier": int(sd.get("tier", 0)),
			"tier_label": MenuFormat.tier_label(int(sd.get("tier", 0))),
			"population": int(sd.get("population", 0)),
			"province_id": prov_id,
			"province_name": String(prov.get("name", ScreenWords.w("new_game.province"))),
			"biome": biome_id,
			"biome_label": biome_label,
			"culture_id": culture_id,
			"culture_name": culture_name,
			"culture_style": culture_style,
			"realm_id": owner_id,
			"realm_name": realm_name,
			"realm_color": realm_color,
			"ruler_name": ruler_name,
			"food_security": float(sd.get("food_security", 1.0)),
			"prosperity": float(sd.get("prosperity", 0.5)),
			"unrest": float(sd.get("unrest", 0.0)),
			"famine": bool(sd.get("famine", false)),
			"fire": bool(sd.get("fire", false)),
			"besieged": bool(sd.get("besieged", false)),
			"ruined": int(sd.get("ruined", 0)),
			"caravans": int(sd.get("caravans", 0)),
			"founding_reason": int(sd.get("founding_reason", 0)),
			"founding_label": MenuFormat.founding_label(int(sd.get("founding_reason", 0))),
			"active_situations": situations,
			"prices": goods_list,
			"dearest_good": dearest,
			"cheapest_good": cheapest,
			"notables": (notables_by_st.get(sid, []) as Array).duplicate(true),
			"recent_events": st_events,
		})

	roster.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := int(a["population"])
		var pb := int(b["population"])
		if pa != pb:
			return pa > pb
		return int(a["id"]) < int(b["id"])
	)
	return roster


func find_settlement_dossier(ch: Object, settlement_id: int) -> Dictionary:
	for d: Dictionary in inspect_settlements(ch):
		if int(d["id"]) == settlement_id:
			return d
	return {}


## Deterministically generates 4+ rich character backgrounds for `(player_slot, settlement_id)` from live
## Chronicle world state (settlement name, culture, biome, recent history, active situations, local prices, notables).
func generate_backgrounds(ch: Object, settlement_id: int, player_slot: int) -> Dictionary:
	if ch == null or not is_instance_valid(ch):
		return {"ok": false, "error": "Chronicle instance is null"}
	if not _is_live_chronicle(ch):
		return {"ok": false, "error": "invalid or uninitialized Chronicle instance"}
	if player_slot < 0 or player_slot > 254:
		return {"ok": false, "error": "invalid player_slot %d (expected 0..254)" % player_slot}
	if settlement_id <= 0:
		return {"ok": false, "error": "invalid settlement_id %d" % settlement_id}

	var dossier := find_settlement_dossier(ch, settlement_id)
	if dossier.is_empty():
		return {"ok": false, "error": "settlement_id %d does not exist in active Chronicle world" % settlement_id}

	var world_hash := String(ch.state_hash())
	var tick := int(ch.get_tick())
	var seed_base := "%s:%d:%d:%d" % [world_hash, settlement_id, player_slot, tick]

	var sname := String(dossier["name"])
	var biome_lbl := String(dossier["biome_label"])
	var culture_name := String(dossier["culture_name"])
	var culture_style := String(dossier["culture_style"])
	var realm_name := String(dossier["realm_name"])
	var ruler_name := String(dossier["ruler_name"])
	var founding_lbl := String(dossier["founding_label"])
	var dear: Dictionary = dossier["dearest_good"]
	var cheap: Dictionary = dossier["cheapest_good"]
	var sits: Array = dossier["active_situations"]
	var recent_evs: Array = dossier["recent_events"]
	var notables: Array = dossier["notables"]
	var unrest := float(dossier["unrest"])
	var prosp := float(dossier["prosperity"])
	var food_sec := float(dossier["food_security"])

	var primary_notable_name := ruler_name
	var primary_notable_role := "ruler"
	# A made-up life is tied to grown townsfolk, not to the ruler (who is a tie only as a lord): they are met there (TownKin).
	var folk := _JourneyStart.townsfolk(notables)
	if not folk.is_empty():
		var n0 := _JourneyStart.eldest(folk)
		primary_notable_name = String(n0.get("name", ruler_name))
		primary_notable_role = String(n0.get("role", "elder"))

	var second_notable_name := ruler_name
	var others := folk.filter(func(n: Dictionary) -> bool: return String(n.get("name", "")) != primary_notable_name)
	var lenders := others.filter(func(n: Dictionary) -> bool: return String(n.get("role", "")) in ["merchant", "artisan"])
	if not others.is_empty():
		second_notable_name = String(((lenders if not lenders.is_empty() else others)[0] as Dictionary).get("name", ruler_name))

	var told_land := biome_lbl != ""      # not known yet: nothing is said of it, and each line has a twin without
	var hook_event := ScreenWords.w("new_game.founded_as_a_in_under" if told_land else "new_game.founded_as_a_in_under.no_land", {"founding_lbl": founding_lbl, "biome_lbl": biome_lbl, "realm_name": realm_name})
	if not recent_evs.is_empty():
		hook_event = String((recent_evs[0] as Dictionary).get("display", hook_event))

	var backgrounds: Array[Dictionary] = []

	# ---- Background 1: History-Forged Origin
	var bg1_title := ScreenWords.w("new_game.chroniclers_ward_of", {"sname": sname})
	var bg1_summary := ""
	var bg1_gear: Array[String] = []
	var bg1_coin := 28 + int(round(prosp * 22.0))
	var bg1_skills := {"Lore": 18, "Speech": 14, "Athletics": 10}
	var bg1_tie_rel := "mentor"
	var bg1_tie_op := 25
	var bg1_hook := hook_event

	if bool(dossier["fire"]) or int(dossier["ruined"]) > 0:
		bg1_title = ScreenWords.w("new_game.survivor_of_the_burned_quarter")
		bg1_summary = ScreenWords.w("new_game.you_pulled_ledger_boxes_from", {"sname": sname, "ruined": maxi(1, int(dossier["ruined"])), "ruined2": ("" if int(dossier["ruined"]) == 1 else "s"), "founding_lbl": founding_lbl.to_lower(), "realm_name": realm_name})
		bg1_gear = [ScreenWords.w("new_game.charred_wool_coat"), ScreenWords.w("new_game.iron_pry_bar"), ScreenWords.w("new_game.water_bucket"), ScreenWords.w("new_game.salvaged_ledger")]
		bg1_coin = 22
		bg1_skills = {"Athletics": 20, "Craft": 16, "Vigor": 14}
		bg1_tie_rel = "neighbour"
		bg1_tie_op = 35
	elif bool(dossier["famine"]) or food_sec < 0.60:
		bg1_title = ScreenWords.w("new_game.granary_watcher_in_lean_times")
		bg1_summary = ScreenWords.w("new_game.with_food_stores_strained_at_in", {"round": int(round(food_sec * 100.0)), "sname": sname, "label": String(dear["label"]).to_lower(), "founding_lbl": founding_lbl.to_lower()})
		bg1_gear = [ScreenWords.w("new_game.stout_cudgel"), ScreenWords.w("new_game.tally_stick"), ScreenWords.w("new_game.lantern"), ScreenWords.w("new_game.salted_provisions")]
		bg1_coin = 19
		bg1_skills = {"Trade": 16, "Polearms": 14, "Speech": 15}
		bg1_tie_rel = "patron"
		bg1_tie_op = 20
	elif bool(dossier["besieged"]):
		bg1_title = ScreenWords.w("new_game.defender_of_the_palisade", {"sname": sname})
		bg1_summary = ScreenWords.w("new_game.you_kept_watch_through_the", {"sname": sname, "realm_name": realm_name})
		bg1_gear = [ScreenWords.w("new_game.notched_spear"), ScreenWords.w("new_game.boiled_leather_jerkin"), ScreenWords.w("new_game.signal_horn"), ScreenWords.w("new_game.whetstone")]
		bg1_coin = 32
		bg1_skills = {"Polearms": 22, "Blades": 14, "Athletics": 14}
		bg1_tie_rel = "comrade"
		bg1_tie_op = 40
	elif not sits.is_empty():
		var top_sit: Dictionary = sits[0]
		var sk := String(top_sit["kind"]).replace("_", " ")
		bg1_title = ScreenWords.w("new_game.witness_to_s", {"sname": sname, "sk": sk.capitalize()})
		bg1_hook = ScreenWords.w("new_game.active_in_stage_d_clock", {"sk": sk, "sname": sname, "stage": String(top_sit["stage"]), "days_remaining": int(top_sit["days_remaining"])})
		bg1_summary = ScreenWords.w("new_game.you_arrived_in_just_as_a" if told_land else "new_game.you_arrived_in_just_as_a.no_land", {"sname": sname, "sk": sk, "biome_lbl": biome_lbl.to_lower(), "realm_name": realm_name})
		bg1_gear = [ScreenWords.w("new_game.travellers_cloak"), ScreenWords.w("new_game.short_blade"), ScreenWords.w("new_game.waxed_satchel"), ScreenWords.w("new_game.road_chalk")]
		bg1_coin = 30
		bg1_skills = {"Speech": 18, "Stealth": 15, "Blades": 12}
		bg1_tie_rel = "acquaintance"
		bg1_tie_op = 15
	else:
		bg1_summary = ScreenWords.w("new_game.raised_among_hearth_tales_in", {"culture_name": culture_name, "sname": sname, "realm_name": realm_name, "founding_lbl": founding_lbl.to_lower()})
		bg1_gear = [ScreenWords.w("new_game.ashwood_staff"), ScreenWords.w("new_game.inkhorn_quill"), ScreenWords.w("new_game.wool_cloak"), ScreenWords.w("new_game.road_map")]

	var used_given := {}
	backgrounds.append(_make_bg_record(
		"bg_history_%d_%d" % [player_slot, settlement_id],
		player_slot, dossier, bg1_title, "history_forged", 0,
		_pick_unique_character_name(culture_style, seed_base + ":bg1", used_given),
		bg1_summary, bg1_hook, bg1_coin, bg1_gear, bg1_skills,
		[{"person_name": primary_notable_name, "relation": bg1_tie_rel, "opinion": bg1_tie_op, "note": ScreenWords.w("new_game.local_in", {"primary_notable_role": primary_notable_role, "sname": sname})}],
		seed_base + ":bg1"
	))

	# ---- Background 2: Market & Caravan Origin
	var dear_lbl := String(dear["label"])
	var cheap_lbl := String(cheap["label"])
	var bg2_title := ScreenWords.w("new_game.factor_of", {"dear_lbl": dear_lbl, "sname": sname})
	var bg2_hook := ScreenWords.w("new_game.on_the_market_board_is_and_keep", {"dear_lbl": dear_lbl.to_lower(), "band": String(dear["band"]).to_lower(), "cheap_lbl": cheap_lbl.to_lower(), "band2": String(cheap["band"]).to_lower(), "caravans": VoiceWords.count(int(dossier["caravans"]), "caravan")})
	var bg2_summary := ScreenWords.w("new_game.you_cut_your_teeth_hauling_out", {"cheap_lbl": cheap_lbl.to_lower(), "sname": sname, "dear_lbl": dear_lbl.to_lower(), "founding_lbl": founding_lbl.to_lower(), "realm_name": realm_name})
	var bg2_coin := 48 + int(round(prosp * 35.0))
	var bg2_gear: Array[String] = [ScreenWords.w("new_game.merchants_balance"), ScreenWords.w("new_game.short_dirk"), ScreenWords.w("new_game.oilcloth_pack"), ScreenWords.w("new_game.sample_of", {"cheap_lbl": cheap_lbl})]
	var bg2_skills := {"Trade": 24, "Speech": 16, "Riding": 12}
	backgrounds.append(_make_bg_record(
		"bg_market_%d_%d" % [player_slot, settlement_id],
		player_slot, dossier, bg2_title, "market_craft", 0,
		_pick_unique_character_name(culture_style, seed_base + ":bg2", used_given),
		bg2_summary, bg2_hook, bg2_coin, bg2_gear, bg2_skills,
		[{"person_name": second_notable_name, "relation": "creditor", "opinion": 10, "note": ScreenWords.w("new_game.backed_your_last_venture_in", {"sname": sname})}],
		seed_base + ":bg2"
	))

	# ---- Background 3: Culture & Biome Kin Origin
	var bg3_title := ScreenWords.w("new_game.scout_of" if told_land else "new_game.scout_of.no_land", {"culture_name": culture_name, "biome_lbl": biome_lbl})
	var bg3_hook := ScreenWords.w("new_game.traditions_in_pop" if told_land else "new_game.traditions_in_pop.no_land", {"culture_name": culture_name, "biome_lbl": biome_lbl, "tier_label": String(dossier["tier_label"]), "population": MenuFormat.format_int_commas(int(dossier["population"]))})
	var bg3_summary := ScreenWords.w("new_game.born_to_kin_on_the_edge_of_you" if told_land else "new_game.born_to_kin_on_the_edge_of_you.no_land", {"culture_name": culture_name, "biome_lbl": biome_lbl, "sname": sname, "primary_notable_name": primary_notable_name})
	var bg3_coin := 26 + MenuFormat.pick_index(seed_base + ":bg3coin", 18)
	var bg3_gear: Array[String] = [ScreenWords.w("new_game.hunting_bow"), ScreenWords.w("new_game.flint_tinder"), ScreenWords.w("new_game.weathered_boots"), ScreenWords.w("new_game.cloak", {"culture_name": culture_name})]
	var bg3_skills := {"Ranged": 20, "Athletics": 18, "Stealth": 15}
	backgrounds.append(_make_bg_record(
		"bg_kin_%d_%d" % [player_slot, settlement_id],
		player_slot, dossier, bg3_title, "culture_kin", 0,
		_pick_unique_character_name(culture_style, seed_base + ":bg3", used_given),
		bg3_summary, bg3_hook, bg3_coin, bg3_gear, bg3_skills,
		[{"person_name": primary_notable_name, "relation": "kin", "opinion": 30, "note": ScreenWords.w("new_game.shared_lineage_in", {"culture_name": culture_name, "sname": sname})}],
		seed_base + ":bg3"
	))

	# ---- Background 4: Local Undercurrent / Calling Origin
	var bg4_title := ""
	var bg4_summary := ""
	var bg4_gear: Array[String] = []
	var bg4_skills := {}
	var bg4_coin := 30
	var bg4_hook := ScreenWords.w("new_game.unrest_prosperity_in", {"round": int(round(unrest * 100.0)), "round2": int(round(prosp * 100.0)), "sname": sname, "realm_name": realm_name})
	if unrest >= 0.30:
		bg4_title = ScreenWords.w("new_game.sellsword_of_the_watch", {"sname": sname})
		bg4_summary = ScreenWords.w("new_game.rising_unrest_in_kept_your", {"sname": sname, "realm_name": realm_name})
		bg4_gear = [ScreenWords.w("new_game.iron_arming_sword"), ScreenWords.w("new_game.round_buckler"), ScreenWords.w("new_game.chain_coif"), ScreenWords.w("new_game.mercenary_writ")]
		bg4_skills = {"Blades": 24, "Heavy": 16, "Athletics": 14}
		bg4_coin = 38
	elif prosp >= 0.60:
		bg4_title = ScreenWords.w("new_game.hedge_acolyte_of", {"sname": sname})
		bg4_summary = ScreenWords.w("new_game.prosperous_drew_wandering" if told_land else "new_game.prosperous_drew_wandering.no_land", {"sname": sname, "biome_lbl": biome_lbl})
		bg4_gear = [ScreenWords.w("new_game.runed_ash_staff"), ScreenWords.w("new_game.reagent_pouch"), ScreenWords.w("new_game.copper_chime"), ScreenWords.w("new_game.linen_robe")]
		bg4_skills = {"Pyre": 18, "Rime": 14, "Lore": 20}
		bg4_coin = 34
	else:
		bg4_title = ScreenWords.w("new_game.wayfarer_of_the", {"founding_lbl": founding_lbl})
		bg4_summary = ScreenWords.w("new_game.with_little_coin_and_fewer_ties", {"sname": sname, "founding_lbl": founding_lbl.to_lower(), "realm_name": realm_name})
		bg4_gear = [ScreenWords.w("new_game.hand_axe"), ScreenWords.w("new_game.patchwork_cloak"), ScreenWords.w("new_game.waterskin"), ScreenWords.w("new_game.hemp_rope")]
		bg4_skills = {"Heavy": 18, "Stealth": 16, "Craft": 14}
		bg4_coin = 24

	backgrounds.append(_make_bg_record(
		"bg_calling_%d_%d" % [player_slot, settlement_id],
		player_slot, dossier, bg4_title, "local_calling", 0,
		_pick_unique_character_name(culture_style, seed_base + ":bg4", used_given),
		bg4_summary, bg4_hook, bg4_coin, bg4_gear, bg4_skills,
		[{"person_name": ruler_name, "relation": "oath", "opinion": 5, "note": ScreenWords.w("new_game.sworn_to_keep_the_peace_of", {"realm_name": realm_name})}],
		seed_base + ":bg4"
	))

	# ---- Background 5 (Optional): Adopt Existing Resident Notable
	var taken_persons := {}
	for pl in ch.players():
		var pld: Dictionary = pl
		var p_id := int(pld.get("person", 0))
		if p_id > 0:
			taken_persons[p_id] = true
	var adoptable_notables: Array = []
	for nt in notables:
		var ntd: Dictionary = nt
		if not taken_persons.has(int(ntd.get("id", 0))):
			adoptable_notables.append(ntd)
	if not adoptable_notables.is_empty():
		var pick_idx := MenuFormat.pick_index(seed_base + ":adopt", adoptable_notables.size())
		var n_adopt: Dictionary = adoptable_notables[pick_idx]
		var nid := int(n_adopt["id"])
		var nname := String(n_adopt.get("name", ScreenWords.w("new_game.resident_notable")))
		var nrole := String(n_adopt.get("role", "burgher")).replace("_", " ")
		var nage := int(n_adopt.get("age", 30))
		var bg5_title := ScreenWords.w("new_game.adopt_notable", {"nname": nname, "nrole": nrole.capitalize()})
		var bg5_hook := ScreenWords.w("new_game.existing_chronicle_notable_age", {"nage": nage, "nrole": nrole, "sname": sname})
		var bg5_summary := ScreenWords.w("new_game.step_directly_into_the_boots_of", {"nname": nname, "nrole": nrole, "sname": sname, "nage": nage, "realm_name": realm_name})
		backgrounds.append(_make_bg_record(
			"bg_adopt_%d_%d" % [player_slot, nid],
			player_slot, dossier, bg5_title, "adopt_notable", nid,
			nname, bg5_summary, bg5_hook, 45,
			[ScreenWords.w("new_game.signet_ring"), ScreenWords.w("new_game.tailored_tunic"), ScreenWords.w("new_game.steel_dagger"), ScreenWords.w("new_game.house_ledger")],
			{"Speech": 22, "Lore": 18, "Trade": 16},
			[{"person_name": ruler_name, "relation": "liege", "opinion": 20, "note": ScreenWords.w("new_game.recognised_in", {"nrole": nrole, "realm_name": realm_name})}],
			seed_base + ":bg5"
		))

	# Strictly verify ZERO unresolved template tokens across every generated background!
	for bg: Dictionary in backgrounds:
		var check_str := "%s %s %s %s" % [String(bg["title"]), String(bg["character_name"]), String(bg["summary"]), String(bg["history_hook"])]
		var leaks := MenuFormat.find_unresolved_tokens(check_str)
		if not leaks.is_empty():
			return {"ok": false, "error": "unresolved tokens in generated background: %s" % str(leaks)}

	# Save strictly under `player_slot` (never touching any other slot!)
	# A take-over the player chose here (choose_takeover) outlives regenerating the made-up lives of the same place.
	if int(_slot_settlement.get(player_slot, 0)) == settlement_id:
		for old: Variant in _slot_backgrounds.get(player_slot, []):
			if old is Dictionary and bool((old as Dictionary).get("takeover", false)):
				backgrounds.append(old as Dictionary)
	_slot_settlement[player_slot] = settlement_id
	_slot_backgrounds[player_slot] = backgrounds
	if not _slot_selected_bg.has(player_slot) or not _has_bg_id(backgrounds, String(_slot_selected_bg[player_slot])):
		_slot_selected_bg[player_slot] = String(backgrounds[0]["id"])

	return {
		"ok": true,
		"error": "",
		"slot": player_slot,
		"settlement_id": settlement_id,
		"settlement_name": sname,
		"backgrounds": backgrounds.duplicate(true),
		"dossier": dossier,
	}


## docs/VISION.md P4(d): step into the life of anyone who already lives in the place you begin, from its ruler to
## its beggars. Highest standing first; children are not offered. Role words are the Chronicle's (theme role_name).
const TAKEOVER_RANK: Array[String] = ["ruler", "heir", "noble", "official", "priest", "scholar", "healer", "merchant",
	"guard", "soldier", "artisan", "farmer", "herder", "fisher", "miner", "laborer", "entertainer", "executioner",
	"gravedigger", "criminal", "beggar"]
## Trait axis words (Chronicle trait order: bold kind honest greedy pious ambitious loyal hot), high side / low side.
const LEANING_WORDS := [["new_game.leaning.bold", "new_game.leaning.cautious"], ["new_game.leaning.kind", "new_game.leaning.hard"], ["new_game.leaning.honest", "new_game.leaning.sly"], ["new_game.leaning.greedy", "new_game.leaning.open_handed"],
	["new_game.leaning.devout", "new_game.leaning.worldly"], ["new_game.leaning.ambitious", "new_game.leaning.content"], ["new_game.leaning.loyal", "new_game.leaning.fickle"], ["new_game.quick_to_anger", "new_game.slow_to_anger"]]
## What a life of each standing has had to learn (player-facing words, then the skill each one seeds). Its coin and its
## things are StartGear's: by role, wealth and country, the same things the journey then puts in the pack.
const TAKEOVER_SKILLS := {
	"ruler": {"Speech": 30, "Lore": 20, "Command": 30},
	"heir": {"Speech": 24, "Swords": 18, "Command": 18},
	"noble": {"Speech": 24, "Lore": 16, "Command": 16},
	"official": {"Trade": 22, "Lore": 18, "Speech": 16},
	"priest": {"Lore": 24, "Speech": 18, "Healing": 14},
	"scholar": {"Lore": 30, "Speech": 12},
	"healer": {"Healing": 28, "Lore": 14},
	"merchant": {"Trade": 30, "Speech": 18},
	"guard": {"Polearms": 22, "Blocking": 18},
	"soldier": {"Polearms": 22, "Blocking": 20},
}
const TAKEOVER_SKILLS_COMMON := {"Labour": 20, "Trade": 8}
const SKILL_ID_OF := {"Speech": "speech", "Lore": "lore", "Trade": "trade", "Swords": "blade", "Polearms": "polearm", "Labour": "craft", "Healing": "lore"}


## Leanings in a few player words from a Chronicle person's traits (strongest first, |trait| >= 12, at most two).
static func leanings(traits: Variant) -> String:
	var axis: Array = Array(traits) if (traits is PackedInt32Array or traits is Array) else []    # the Chronicle hands packed ints
	var picks: Array = []
	for i in mini(axis.size(), LEANING_WORDS.size()):
		var v := int(axis[i])
		if absi(v) >= 12:      # the Chronicle's traits run to about 20 for most folk; 30 left every card without a word of character
			picks.append([absi(v), String(ScreenWords.said(LEANING_WORDS[i])[0 if v > 0 else 1])])
	picks.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) > int(b[0]))
	var words: Array[String] = []
	for k in mini(2, picks.size()):
		words.append(String(picks[k][1]))
	return " and ".join(words)


## Everyone alive who lives in `settlement_id` and is free to take over (no other player is them; no children):
## [{id, name, role, role_word, age, leanings, office}], highest standing first, then oldest, then id.
func takeover_candidates(ch: Object, settlement_id: int, player_slot: int) -> Array:
	if not _is_live_chronicle(ch) or settlement_id <= 0:
		return []
	var taken := {}
	for pl in ch.players():
		var pld: Dictionary = pl
		if int(pld.get("slot", -1)) != player_slot and int(pld.get("person", 0)) > 0:
			taken[int(pld.get("person", 0))] = true
	var out: Array = []
	for n in ch.get_notables(0):
		var nd: Dictionary = n
		var role := String(nd.get("role", ""))
		if int(nd.get("residence", 0)) != settlement_id or taken.has(int(nd.get("id", 0))) or role == "child" or int(nd.get("age", 0)) < 16:
			continue
		out.append({
			"id": int(nd.get("id", 0)),
			"name": String(nd.get("name", "")),
			"role": role,
			"role_word": role.replace("_", " "),
			"age": int(nd.get("age", 0)),
			"leanings": leanings(nd.get("traits", [])),
			"office": int(nd.get("office", 0)),
			"spouse": int(nd.get("spouse", 0)),
			"sex": TownFolk.sex_by_name(String(nd.get("name", "")), String(HamletResidents._guess_sex(String(nd.get("name", "")), int(nd.get("id", 0))))),
			"station": "rule" if role in TownFolk.roles_of_rule() else ("beggar" if role == "beggar" else KnownHere.HOME),
		})
	out.sort_custom(_by_standing)
	return out


static func _by_standing(a: Dictionary, b: Dictionary) -> bool:
	var ra := TAKEOVER_RANK.find(String(a["role"]))
	var rb := TAKEOVER_RANK.find(String(b["role"]))
	ra = TAKEOVER_RANK.size() if ra < 0 else ra
	rb = TAKEOVER_RANK.size() if rb < 0 else rb
	if ra != rb:
		return ra < rb
	if int(a["age"]) != int(b["age"]):
		return int(a["age"]) > int(b["age"])
	return int(a["id"]) < int(b["id"])


## Cloud PR (V15): takeover_candidates and the town's common people besides, page after page (TownFolk): the whole town,
## with a servant and a beggar on the first page. Kept until the world moves on, for the page is built at every press.
func takeover_everyone(ch: Object, settlement_id: int, player_slot: int) -> Array:
	var named := takeover_candidates(ch, settlement_id, player_slot)
	if not _is_live_chronicle(ch) or settlement_id <= 0:
		return named
	var key := "%d:%d:%d:%d" % [ch.get_instance_id(), int(ch.get_tick()), settlement_id, named.size()]
	if String(_folk.get("key", "")) != key:
		_folk = {"key": key, "all": TownFolk.in_pages(named, TownFolk.commoners(ch, settlement_id, named), _by_standing)}
	return (_folk["all"] as Array).duplicate()


var _folk := {}                  # takeover_everyone's last list: {key, all}; the town's, not a player's


## Makes `person_id` (one of takeover_candidates) this slot's chosen background: the journey then adopts them
## (Chronicle player_join adopt), with their name, a lot that fits their standing and their ruler as a tie. Replaces
## any earlier take-over choice of the slot. {ok, error, background}.
## `hub`: the journey's own town when the life is lived in another one (cloud X): the country's plan stays the hub's.
func choose_takeover(ch: Object, settlement_id: int, player_slot: int, person_id: int, hub := 0) -> Dictionary:
	var base := hub if hub > 0 else settlement_id
	if int(_slot_settlement.get(player_slot, 0)) != base or (_slot_backgrounds.get(player_slot, []) as Array).is_empty():
		var gen := generate_backgrounds(ch, base, player_slot)
		if not bool(gen.get("ok", false)):
			return gen
	var who: Dictionary = {}
	for c: Dictionary in takeover_everyone(ch, settlement_id, player_slot):
		if int(c["id"]) == person_id:
			who = c
	if who.is_empty():
		return {"ok": false, "error": "person %d does not live in settlement %d or is not free to take over" % [person_id, settlement_id]}
	var dossier := find_settlement_dossier(ch, settlement_id)
	var sname := String(dossier["name"])
	var role := String(who["role"])
	var learnt: Dictionary = TAKEOVER_SKILLS.get(role, TAKEOVER_SKILLS_COMMON)
	var things := StartGear.plan_takeover(role, int(ch.call(&"get_seed")) if ch.has_method(&"get_seed") else 1, person_id,
		String(dossier.get("biome", "")), String(dossier.get("culture_name", "")))
	var gear := StartGear.words(things)
	var lean := String(who["leanings"])
	var nature := (ScreenWords.w("new_game.people_know_you_as", {"lean": lean})) if lean != "" else ""
	var ruler := String(dossier.get("ruler_name", ScreenWords.w("new_game.the_local_council")))
	var answer := ScreenWords.w("new_game.you_rule", {"realm_name": String(dossier.get("realm_name", sname))}) if role == "ruler" else ScreenWords.w("new_game.you_answer_to", {"ruler": ruler})
	var ties: Array[Dictionary] = []
	var station := String(who["station"])
	var title := ScreenWords.w("new_game.role_of_place", {"role": TownFolk.role_word(role).capitalize(), "place": sname})
	var home := TownFolk.home_words(ch, who)
	var said := {"name": String(who["name"]), "town": sname, "age": int(who["age"]), "kin": home, "nature": nature, "master": String(who.get("master", ""))}
	var summary := ScreenWords.w("new_game.you_live_as_of_aged_your", {
		"name": String(who["name"]), "role_word": String(who["role_word"]), "sname": sname, "age": int(who["age"]), "home": home, "nature": nature, "answer": answer})
	if station == "servant":
		title = TownFolk.word("servant_title", said)
		summary = TownFolk.word("servant_summary", said)
		ties.append({"person_name": String(who["master"]), "relation": "liege", "opinion": 10, "note": ScreenWords.w("new_game.you_serve_in_their_house", {"sname": sname})})
	elif station == "beggar":
		summary = TownFolk.word("beggar_summary", said)
		ties.append({"person_name": _alms_giver(dossier), "relation": "alms", "opinion": 10, "note": ScreenWords.w("new_game.gives_when_there_is_something", {"sname": sname})})
	elif role != "ruler":
		ties.append({"person_name": ruler, "relation": "liege", "opinion": 10, "note": ScreenWords.w("new_game.your_lord_in", {"sname": sname})})
	var bg := _make_bg_record(
		"bg_take_%d_%d" % [player_slot, person_id], player_slot, dossier,
		title, "adopt_notable", person_id, String(who["name"]), summary,
		ScreenWords.w("new_game.someone_who_already_lives_here", {"role_word": String(who["role_word"]), "age": int(who["age"])}),
		StartGear.coin_of(role), gear, learnt.duplicate(),
		ties,
		"%s:take:%d" % [String(ch.state_hash()), person_id])
	bg["takeover"] = true
	bg["role"] = role
	bg["station"] = station
	bg["age"] = int(who["age"])
	bg["sex"] = String(who["sex"])
	bg["things"] = things          # the journey gives exactly what the card says (StartGear.plan)
	var ids := {}
	for w: String in learnt:
		if SKILL_ID_OF.has(w):
			ids[String(SKILL_ID_OF[w])] = maxi(int(ids.get(String(SKILL_ID_OF[w]), 0)), int(learnt[w]))
	bg["skill_ids"] = ids
	var bgs: Array = (_slot_backgrounds.get(player_slot, []) as Array).filter(func(b: Variant) -> bool:
		return not (b is Dictionary and bool((b as Dictionary).get("takeover", false))))
	bgs.append(bg)
	_slot_backgrounds[player_slot] = bgs
	_slot_selected_bg[player_slot] = String(bg["id"])
	return {"ok": true, "error": "", "background": bg.duplicate(true)}


## Who feeds a beggar of the place: its priest, else its healer, else the first of its people with a name.
static func _alms_giver(dossier: Dictionary) -> String:
	var folk: Array = dossier.get("notables", [])
	for role: String in ["priest", "healer"]:
		for n: Dictionary in folk:
			if String(n.get("role", "")) == role:
				return String(n["name"])
	return String((folk[0] as Dictionary)["name"]) if not folk.is_empty() else String(dossier.get("ruler_name", ""))


## True when the slot's chosen background is a take-over (choose_takeover), whose journey needs no new character.
func is_takeover(player_slot: int) -> bool:
	return bool(get_selected_background(player_slot).get("takeover", false))


func select_background(player_slot: int, background_id: String) -> Dictionary:
	if player_slot < 0 or player_slot > 254:
		return {"ok": false, "error": "invalid player_slot %d" % player_slot}
	var bgs: Array = _slot_backgrounds.get(player_slot, [])
	if bgs.is_empty():
		return {"ok": false, "error": "no backgrounds generated yet for slot %d" % player_slot}
	if not _has_bg_id(bgs, background_id):
		return {"ok": false, "error": "background '%s' not found for slot %d" % [background_id, player_slot]}
	_slot_selected_bg[player_slot] = background_id
	return {"ok": true, "error": "", "slot": player_slot, "background_id": background_id}


## Executes `Chronicle.player_join(player_slot, settlement_id, adopt_person)` cleanly with strict validation.
func join_world(ch: Object, player_slot: int, settlement_id: int, background_id := "", advance_sim := true, adopt_person_override: Variant = null) -> Dictionary:
	if ch == null or not is_instance_valid(ch):
		return {"ok": false, "error": "Chronicle instance is null"}
	if not _is_live_chronicle(ch):
		return {"ok": false, "error": "invalid or uninitialized Chronicle instance"}
	if player_slot < 0 or player_slot > 254:
		return {"ok": false, "error": "invalid player_slot %d (expected 0..254)" % player_slot}
	if settlement_id <= 0:
		return {"ok": false, "error": "invalid settlement_id %d" % settlement_id}

	var valid_st := false
	var st_name := ""
	for s in ch.get_settlements():
		var sd: Dictionary = s
		if int(sd["id"]) == settlement_id:
			valid_st = true
			st_name = String(sd.get("name", ""))
			break
	if not valid_st:
		return {"ok": false, "error": "settlement_id %d not found in Chronicle world" % settlement_id}

	var ch_inst_id := ch.get_instance_id()
	if _slot_joined.has(player_slot) and int(_slot_joined_world.get(player_slot, -1)) == ch_inst_id:
		return {"ok": false, "error": "player_slot %d already has a committed or pending join in this Chronicle world" % player_slot}
	var owned_persons := {}
	for p in ch.players():
		var pd: Dictionary = p
		if int(pd.get("slot", -1)) == player_slot and bool(pd.get("active", false)):
			return {"ok": false, "error": "player_slot %d is already active in Chronicle" % player_slot}
		var ppid := int(pd.get("person", 0))
		if ppid > 0:
			owned_persons[ppid] = true
	for sl_k in _slot_joined.keys():
		if int(_slot_joined_world.get(sl_k, -1)) == ch_inst_id:
			var rec_prev: Dictionary = _slot_joined[sl_k]
			var prev_ad := int(rec_prev.get("adopt_person", 0))
			if prev_ad > 0:
				owned_persons[prev_ad] = true

	if adopt_person_override != null:
		if typeof(adopt_person_override) != TYPE_INT:
			return {"ok": false, "error": "invalid adopt_person type (expected int)"}
		if int(adopt_person_override) < 0:
			return {"ok": false, "error": "invalid negative adopt_person %d" % int(adopt_person_override)}

	if int(_slot_settlement.get(player_slot, 0)) != settlement_id or (_slot_backgrounds.get(player_slot, []) as Array).is_empty():
		var gen := generate_backgrounds(ch, settlement_id, player_slot)
		if not bool(gen["ok"]):
			return gen

	var bgs: Array = _slot_backgrounds.get(player_slot, [])
	var chosen_bg := {}
	if background_id.is_empty():
		var cur_id := String(_slot_selected_bg.get(player_slot, ""))
		for bg in bgs:
			if String((bg as Dictionary)["id"]) == cur_id:
				chosen_bg = (bg as Dictionary).duplicate(true)
				break
		if chosen_bg.is_empty() and not bgs.is_empty():
			chosen_bg = (bgs[0] as Dictionary).duplicate(true)
	else:
		for bg in bgs:
			if String((bg as Dictionary)["id"]) == background_id:
				chosen_bg = (bg as Dictionary).duplicate(true)
				break
		if chosen_bg.is_empty():
			return {"ok": false, "error": "unknown background_id '%s' for slot %d" % [background_id, player_slot]}

	var lives_in := int(chosen_bg.get("settlement_id", settlement_id)) if bool(chosen_bg.get("takeover", false)) else settlement_id      # cloud X: a life of another town
	var adopt_person := int(adopt_person_override) if adopt_person_override != null else int(chosen_bg.get("adopt_person", 0))
	if adopt_person < 0:
		return {"ok": false, "error": "invalid negative adopt_person %d" % adopt_person}
	if adopt_person > 0:
		if owned_persons.has(adopt_person):
			return {"ok": false, "error": "adopt_person %d is already controlled by another player slot" % adopt_person}
		var raised := TownFolk.raise(ch, lives_in, adopt_person, String(chosen_bg.get("role", ""))) if bool(chosen_bg.get("takeover", false)) else ""
		if raised != "":
			return {"ok": false, "error": raised}
		var alive_found := false
		for nt in ch.get_notables(0):
			if int((nt as Dictionary).get("id", 0)) == adopt_person:
				alive_found = true
				break
		if not alive_found:
			return {"ok": false, "error": "adopt_person %d is not a living notable in active Chronicle world" % adopt_person}

	_slot_selected_bg[player_slot] = String(chosen_bg["id"])
	var joined_ok: bool = bool(ch.player_join(player_slot, lives_in, adopt_person))
	if not joined_ok:
		return {"ok": false, "error": "Chronicle.player_join(%d, %d, %d) refused" % [player_slot, settlement_id, adopt_person]}

	if advance_sim:
		ch.run_to_tick(int(ch.get_tick()) + 60)

	var player_row := {}
	for p in ch.players():
		var pd: Dictionary = p
		if int(pd.get("slot", -1)) == player_slot:
			player_row = pd.duplicate(true)
			break

	if advance_sim and (player_row.is_empty() or not bool(player_row.get("active", false))):
		return {"ok": false, "error": "player_slot %d did not commit to Chronicle.players() after P0 tick" % player_slot}
	if advance_sim and adopt_person > 0 and int(player_row.get("person", 0)) != adopt_person:
		return {"ok": false, "error": "Chronicle did not adopt requested notable %d (got %d)" % [adopt_person, int(player_row.get("person", 0))]}

	var receipt := {
		"ok": true,
		"error": "",
		"slot": player_slot,
		"settlement_id": settlement_id,
		"settlement_name": st_name,
		"adopt_person": adopt_person,
		"person_id": int(player_row.get("person", 0)),
		"focus_province": int(player_row.get("focus_province", 0)),
		"location": int(player_row.get("location", 0)),
		"active": bool(player_row.get("active", false)),
		"host": bool(player_row.get("host", false)),
		"background": chosen_bg,
		"player_row": player_row,
	}
	_slot_joined[player_slot] = receipt.duplicate(true)
	_slot_joined_world[player_slot] = ch_inst_id
	return receipt


# ------------------------------------------------------------------ Jump-In Spawn Picker UI Builder
## Renders the Jump-In Spawn Picker UI (Settlement Roster + Independent Multi-Slot Background Pickers).
## Supports optional interactive callbacks in `opts`: `on_select_settlement: Callable(slot, settlement_id)`
## and `on_select_background: Callable(slot, bg_id)`.
func build_picker_ui(parent: Control, ch: Object, slots: Array = [0, 1], opts := {}) -> Dictionary:
	var max_roster := int(opts.get("max_roster", 6))
	var max_bgs_per_slot := int(opts.get("max_bgs_per_slot", 4))
	var active_slot := int(opts.get("interactive_slot", int(slots[0]) if not slots.is_empty() else 0))
	var on_sel_st: Variant = opts.get("on_select_settlement", null)
	var on_sel_bg: Variant = opts.get("on_select_background", null)
	var roster := inspect_settlements(ch)

	var root_hb := HBoxContainer.new()
	root_hb.name = "SpawnPickerRoot"
	root_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_hb.add_theme_constant_override(&"separation", 12)
	parent.add_child(root_hb)

	# LEFT COLUMN: Live Settlement Roster
	var left_panel := _styled_panel(Color("#17120e"), Color("#6e5a3b"), 10)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.92
	root_hb.add_child(left_panel)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override(&"separation", 6)
	left_panel.add_child(left_vb)

	var left_hdr := HBoxContainer.new()
	left_hdr.add_theme_constant_override(&"separation", 8)
	left_vb.add_child(left_hdr)
	left_hdr.add_child(_make_label(ScreenWords.w("new_game.towns", {"roster": roster.size()}), 14, Color("#ece4d4")))
	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_hdr.add_child(sp_l)
	left_hdr.add_child(_make_pill(ScreenWords.w("new_game.as_the_realm_stands"), Color("#332920"), Color("#ece4d4")))

	var left_scroll := ScrollContainer.new()
	left_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left_vb.add_child(left_scroll)

	var roster_vb := VBoxContainer.new()
	roster_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	roster_vb.add_theme_constant_override(&"separation", 6)
	left_scroll.add_child(roster_vb)

	var slot_marks := {}
	for sl_raw in slots:
		var sl := int(sl_raw)
		var sid := int(_slot_settlement.get(sl, 0))
		if sid > 0:
			if not slot_marks.has(sid):
				slot_marks[sid] = []
			(slot_marks[sid] as Array).append(sl)

	var display_roster: Array[Dictionary] = []
	var used_ids := {}
	for sl_raw in slots:
		var sid := int(_slot_settlement.get(int(sl_raw), 0))
		if sid > 0 and not used_ids.has(sid):
			for d: Dictionary in roster:
				if int(d["id"]) == sid:
					display_roster.append(d)
					used_ids[sid] = true
					break
	for d: Dictionary in roster:
		if display_roster.size() >= max_roster:
			break
		if not used_ids.has(int(d["id"])):
			display_roster.append(d)
			used_ids[int(d["id"])] = true

	var settlement_buttons := {}
	for d: Dictionary in display_roster:
		var card_res := _build_settlement_roster_card(d, slot_marks.get(int(d["id"]), []), active_slot, on_sel_st)
		roster_vb.add_child(card_res["card"])
		if card_res.has("button") and card_res["button"] != null:
			settlement_buttons[int(d["id"])] = card_res["button"]

	# RIGHT COLUMN: Independent Slot Background Pickers
	var right_hb := HBoxContainer.new()
	right_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_hb.size_flags_stretch_ratio = 1.48
	right_hb.add_theme_constant_override(&"separation", 10)
	root_hb.add_child(right_hb)

	var slot_panels := {}
	for sl_raw in slots:
		var sl := int(sl_raw)
		var spnl := _build_slot_column(sl, max_bgs_per_slot, on_sel_bg)
		right_hb.add_child(spnl)
		slot_panels[sl] = spnl

	return {
		"root": root_hb,
		"roster_count": roster.size(),
		"slot_panels": slot_panels,
		"settlement_buttons": settlement_buttons,
	}


func _build_settlement_roster_card(d: Dictionary, assigned_slots: Array, interactive_slot: int, on_sel_st: Variant) -> Dictionary:
	var has_slot := not assigned_slots.is_empty()
	var bdr := Color("#b08d57") if has_slot else Color("#4f402e")
	var bg := Color("#261e17") if has_slot else Color("#1c1611")
	var card := _styled_panel(bg, bdr, 8)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	card.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	var sw := ColorRect.new()
	sw.color = Color(d["realm_color"])
	sw.custom_minimum_size = Vector2(10, 14)
	top.add_child(sw)
	top.add_child(_make_label("%s (%s)" % [String(d["name"]), String(d["tier_label"])], 13, Color("#ece4d4")))
	if String(d["biome_label"]) != "":
		top.add_child(_make_pill(String(d["biome_label"]), Color("#2e3c2d"), Color("#e8f2e4")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	for sl in assigned_slots:
		var sl_col := Color("#2e5c3e") if int(sl) == 0 else Color("#33537d")
		top.add_child(_make_pill(ScreenWords.seat(int(sl)), sl_col, Color("#f4f8f4")))

	var pick_btn: Button = null
	if on_sel_st is Callable and (on_sel_st as Callable).is_valid():
		pick_btn = Button.new()
		pick_btn.text = ScreenWords.w("new_game.chosen") if assigned_slots.has(interactive_slot) else ScreenWords.w("new_game.choose")
		pick_btn.disabled = assigned_slots.has(interactive_slot)
		var sid := int(d["id"])
		pick_btn.pressed.connect(func() -> void:
			(on_sel_st as Callable).call(interactive_slot, sid)
		)
		top.add_child(pick_btn)

	var meta := ScreenWords.w("new_game.culture_pop_food_unrest", {"realm_name": MenuFormat.capitalize_first(String(d["realm_name"])), "culture_name": String(d["culture_name"]), "population": MenuFormat.format_int_commas(int(d["population"])), "food_security": int(round(float(d["food_security"]) * 100.0)), "unrest": int(round(float(d["unrest"]) * 100.0))})
	vb.add_child(_make_label(meta, 11, Color("#c7bca7")))

	var dear: Dictionary = d["dearest_good"]
	var cheap: Dictionary = d["cheapest_good"]
	var sits: Array = d["active_situations"]
	var sit_parts: Array[String] = []
	for s in sits:
		if sit_parts.size() >= 2:
			break
		sit_parts.append(ScreenWords.w("new_game.more", {"kind": String((s as Dictionary)["kind"]).replace("_", " "), "days_remaining": VoiceWords.count(int((s as Dictionary)["days_remaining"]), "day")}))
	if bool(d["famine"]):
		sit_parts.append("famine")
	if bool(d["fire"]):
		sit_parts.append("fire")
	var sit_txt := ScreenWords.w("new_game.troubles") + (", ".join(sit_parts) if not sit_parts.is_empty() else "none")
	var price_txt := ScreenWords.w("new_game.dearest_cheapest", {"label": String(dear["label"]), "band": String(dear["band"]).to_lower(), "label2": String(cheap["label"]), "band2": String(cheap["band"]).to_lower(), "sit_txt": sit_txt})
	vb.add_child(_make_label(price_txt, 11, Color("#d4b47a"), true))

	return {"card": card, "button": pick_btn}


func _build_slot_column(player_slot: int, max_bgs: int, on_sel_bg: Variant) -> PanelContainer:
	var accent := Color("#7d643d") if player_slot == 0 else Color("#4a668a")
	var pnl := _styled_panel(Color("#17120e"), accent, 10)
	pnl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pnl.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override(&"separation", 6)
	pnl.add_child(vb)

	var bgs: Array = _slot_backgrounds.get(player_slot, [])
	var sel_id := String(_slot_selected_bg.get(player_slot, ""))
	var receipt: Dictionary = _slot_joined.get(player_slot, {})
	var st_name := String(receipt.get("settlement_name", ""))
	if st_name.is_empty() and not bgs.is_empty():
		st_name = String((bgs[0] as Dictionary).get("settlement_name", ""))

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override(&"separation", 6)
	vb.add_child(hdr)
	hdr.add_child(_make_pill(ScreenWords.w("screen.spawn.seat_host" if player_slot == 0 else "screen.spawn.seat_guest", {"seat": ScreenWords.seat(player_slot)}), accent.darkened(0.25), Color("#f5eee0")))
	hdr.add_child(_make_label("@ %s" % st_name, 14, Color("#ece4d4")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	if bool(receipt.get("active", false)):
		var pid_serial := int(receipt.get("person_id", 0)) & 0x007FFFFFFFFFFFFF
		hdr.add_child(_make_pill(ScreenWords.w("new_game.joined_person", {"pid_serial": pid_serial}), Color("#26593a"), Color("#eefaf0")))
	else:
		hdr.add_child(_make_pill(ScreenWords.w("new_game.select_origin"), Color("#332920"), Color("#ece4d4")))

	if bool(receipt.get("active", false)):
		var prov_serial := int(receipt.get("focus_province", 0)) & 0x007FFFFFFFFFFFFF
		var r_txt := "Chronicle.player_join(slot=%d) committed  |  Focus Province #%d  |  Origin: %s" % [
			player_slot,
			prov_serial,
			String((receipt.get("background", {}) as Dictionary).get("title", "")),
		]
		vb.add_child(_make_label(r_txt, 11, Color("#9de0ad"), true))

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	var bgs_vb := VBoxContainer.new()
	bgs_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgs_vb.add_theme_constant_override(&"separation", 6)
	scroll.add_child(bgs_vb)

	var shown := 0
	for bg_raw in bgs:
		if shown >= max_bgs:
			break
		var bg: Dictionary = bg_raw
		var is_sel := (String(bg["id"]) == sel_id)
		bgs_vb.add_child(_build_background_card(bg, is_sel, accent, player_slot, on_sel_bg))
		shown += 1

	return pnl


func _build_background_card(bg: Dictionary, selected: bool, accent: Color, player_slot: int, on_sel_bg: Variant) -> PanelContainer:
	var card_bg := Color("#282018") if selected else Color("#1c1611")
	var card_bdr := accent.lightened(0.25) if selected else Color("#4a3b2c")
	var card := _styled_panel(card_bg, card_bdr, 8)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override(&"separation", 4)
	card.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override(&"separation", 6)
	vb.add_child(top)
	if selected:
		top.add_child(_make_pill(ScreenWords.w("new_game.chosen_2"), Color("#26593a"), Color("#ffffff")))
	top.add_child(_make_label(String(bg["title"]), 13, Color("#f2e6cf")))
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	top.add_child(_make_pill(VoiceWords.money(int(bg["starting_coin"]) * CreatorJourney.CP_PER_CROWN), Color("#5c4420"), Color("#fff3d4")))
	if on_sel_bg is Callable and (on_sel_bg as Callable).is_valid() and not selected:
		var sel_btn := Button.new()
		sel_btn.text = ScreenWords.w("new_game.select")
		var bid := String(bg["id"])
		sel_btn.pressed.connect(func() -> void:
			(on_sel_bg as Callable).call(player_slot, bid)
		)
		top.add_child(sel_btn)

	vb.add_child(_make_label("%s  (%s)" % [String(bg["character_name"]), ", ".join([String(bg["culture"]), String(bg["biome"])].filter(func(w: String) -> bool: return w != ""))], 12, Color("#d4b47a")))
	vb.add_child(_make_label(String(bg["summary"]), 11, Color("#ece4d4"), true))
	vb.add_child(_make_label(ScreenWords.w("new_game.history", {"history_hook": String(bg["history_hook"])}), 11, Color("#c7bca7"), true))

	var gear_arr: Array = bg.get("starting_gear", [])
	var gear_strs: Array[String] = []
	for g in gear_arr:
		gear_strs.append(String(g))
	var ties: Array = bg.get("social_ties", [])
	var tie_txt := ""
	if not ties.is_empty():
		var t0: Dictionary = ties[0]
		tie_txt = ScreenWords.w("new_game.tie", {"person_name": String(t0["person_name"]), "relation": String(t0["relation"]), "opinion": "%+d" % [int(t0["opinion"])]})
	vb.add_child(_make_label(ScreenWords.w("new_game.gear", {"join": ", ".join(gear_strs), "tie_txt": tie_txt}), 11, Color("#a9c4a8"), true))

	return card


# ------------------------------------------------------------------ Internal Helpers
func _make_bg_record(
	bg_id: String,
	player_slot: int,
	dossier: Dictionary,
	title: String,
	archetype: String,
	adopt_person: int,
	char_name: String,
	summary: String,
	history_hook: String,
	coin: int,
	gear: Array[String],
	skills: Dictionary,
	social_ties: Array[Dictionary],
	seed_key: String
) -> Dictionary:
	return {
		"id": bg_id,
		"slot": player_slot,
		"settlement_id": int(dossier["id"]),
		"settlement_name": String(dossier["name"]),
		"title": title,
		"archetype": archetype,
		"adopt_person": adopt_person,
		"character_name": char_name,
		"culture": String(dossier["culture_name"]),
		"biome": String(dossier["biome_label"]),
		"realm_name": String(dossier["realm_name"]),
		"summary": summary,
		"history_hook": history_hook,
		"starting_coin": coin,
		"starting_gear": gear,
		"skills": skills,
		"social_ties": social_ties,
		"signature": MenuFormat.hex_digest(seed_key),
	}


func _pick_unique_character_name(style: String, seed_key: String, used_given: Dictionary) -> String:
	var table: Dictionary = CULTURE_NAMES_BY_STYLE.get(style, CULTURE_NAMES_BY_STYLE["anglo"])
	var given: Array = table["given"]
	var bynames: Array = table["bynames"]
	var start_idx := MenuFormat.pick_index(seed_key + ":g", given.size())
	var g := String(given[start_idx])
	for off in range(given.size()):
		var cand := String(given[(start_idx + off) % given.size()])
		if not used_given.has(cand):
			g = cand
			break
	used_given[g] = true
	var b := String(bynames[MenuFormat.pick_index(seed_key + ":b", bynames.size())])
	return "%s %s" % [g, b]


func _culture_meta_for(culture_idx: int, settlement_id: int) -> Dictionary:
	var n := _cultures_ordered.size()
	if n == 0:
		return {"id": "hearthfolk", "style_family": "anglo"}
	var id := CultureRegistry.id_of(culture_idx)
	for row: Dictionary in _cultures_ordered:
		if id != "" and String(row["id"]) == id:
			return row
	var idx := posmod(culture_idx if culture_idx >= 0 else settlement_id, n)
	return _cultures_ordered[idx]


func _normalize_biome_id(raw: String) -> String:
	var low := raw.strip_edges().to_lower().replace(" ", "_")
	if _biomes_by_id.has(low):
		return low
	for bid in _biomes_by_id.keys():
		var nm := String((_biomes_by_id[bid] as Dictionary).get("name", "")).to_lower()
		if nm == raw.strip_edges().to_lower() or nm.find(low) != -1:
			return String(bid)
	return low if not low.is_empty() else "temperate_meadow"


func _biome_display_name(biome_id: String, fallback_raw: String) -> String:
	if _biomes_by_id.has(biome_id):
		return String((_biomes_by_id[biome_id] as Dictionary).get("name", biome_id.replace("_", " ").capitalize()))
	if not fallback_raw.strip_edges().is_empty():
		return fallback_raw.strip_edges().replace("_", " ").capitalize()
	return ScreenWords.w("new_game.temperate_meadow")


static func _has_bg_id(bgs: Array, target_id: String) -> bool:
	for bg in bgs:
		if bg is Dictionary and String((bg as Dictionary).get("id", "")) == target_id:
			return true
	return false


## Kit recess (no flat boxes); `tint` colours it for status pills.
static func _recess_box(pad_x: float, pad_y: float, tint: Color = Color.WHITE) -> StyleBox:
	return Art.slice("menu_gilt/recess", {"content": Vector4(pad_x, pad_y, pad_x, pad_y), "modulate": tint})


static func _pill_tint(bg: Color) -> Color:
	return Color.WHITE.lerp(bg.lightened(0.35), 0.8)


static func _styled_panel(bg: Color, bdr: Color, pad: int) -> PanelContainer:
	var p := PanelContainer.new()
	# bg/bdr are kept in the signature for callers; the kit recess is the ground.
	p.add_theme_stylebox_override(&"panel", _recess_box(maxf(8.0, float(pad)), maxf(6.0, float(pad))))
	return p


static func _make_pill(txt: String, bg: Color, fg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override(&"panel", _recess_box(8.0, 3.0, _pill_tint(bg)))
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", 12)
	l.add_theme_color_override(&"font_color", fg)
	p.add_child(l)
	return p


static func _make_label(txt: String, sz: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override(&"font_size", maxi(16 if wrap else 12, sz))
	l.add_theme_color_override(&"font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
