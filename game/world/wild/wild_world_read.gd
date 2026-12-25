class_name WildWorldRead
extends RefCounted
## Cloud Y part 1: the facts an encounter on the road is drawn from, read from the live world (no scene needed):
##   the Chronicle  the valley's realm at war and with whom, armies in the field within reach (and their morale),
##                  settlements within reach starving, besieged or lately taken (RealmWatch's refugee heralds),
##                  caravans in transit, the home settlement's unrest, famine and garrison, lairs within reach
##                  (and which kinds: bandit camps, barrows, dens);
##   the hour       the valley clock's hour (night), the Chronicle's season, the weather (storm, fog);
##   the player     money carried, standing / fame / infamy in the realm that holds the place (FactionLedger), best weapon
##                  skill, and what this slot did on the road lately (WildEncounterLog traces);
##   the place      the road and its class, a crossroads, the biomes of the road and the hamlet, whether a beast or
##                  a spirit of data/monsters could be here at all (WildEncounterDirector.monster_pool).
## Returns {facts: {name: 0..1}, ctx: {biomes, lair_pois, night, season, hour, names: {...}}}. Numbers only in
## facts (true = 1), so data/surfacing/wild_encounters.json can weigh them; words for the texts in ctx.names.
## Read-only: nothing here writes to the session or the Chronicle.

const JourneyKnobsT := preload("res://core/journey_knobs.gd")
const VOX_PER_M := 16.0
const TICKS_PER_DAY := 1440
const TICKS_PER_MONTH := 43200
## Night on the valley clock: before 05:00 or from 20:00 (the sky's dark hours, AtmosphereRig's day).
const NIGHT_FROM_H := 20.0
const NIGHT_TO_H := 5.0
## How far back a RealmWatch refugee herald still sends people down the road (days).
const REFUGEE_MEMORY_DAYS := 30
## Fame and infamy (FactionLedger, 0..1000) at which the fact saturates: a name known in the valley.
const NAME_SATURATES := 200.0
## A garrison of this many makes the home roads as watched as they get (the fact saturates at 1).
const GARRISON_FULL := 120.0
## Caravans in transit at which the roads are as busy as they get.
const CARAVANS_FULL := 24.0


## `place`: {road, klass, road_kind, on_road, crossroads, in_town} from WildEncounters (fast travel passes on_road only);
## in the country also {country, biome, town_sid, town_m}: the ground's biome and the nearest town read by position.
## `clock`: {hour, now_min}. `traces`: {trace: count} over the slot's last few encounters.
static func read(session: Object, slot: int, place: Dictionary, clock: Dictionary, traces: Dictionary, d: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:39")
	var names: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:40")
	var ctx: Dictionary = {"names": names}
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:41")
	var p: Dictionary = d.get("pacing", {})
	# The place.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:43")
	f["on_road"] = 1.0 if bool(place.get("on_road", false)) else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:44")
	f["in_town"] = 1.0 if bool(place.get("in_town", false)) else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:45")
	f["crossroads"] = 1.0 if bool(place.get("crossroads", false)) else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:46")
	var klass := String(place.get("klass", ""))
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:47")
	f["road_arterial"] = 1.0 if klass == "arterial" else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:48")
	f["road_trail"] = 1.0 if klass in ["trail", "lane"] else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:49")
	var road := String(place.get("road", ""))
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:50")
	var rn: Dictionary = d.get("road_names", {})
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:51")
	var country: Dictionary = d.get("country", {})
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:52")
	var kn: Dictionary = country.get("road_kind_names", {})
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:53")
	var rk := String(place.get("road_kind", ""))
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:54")
	names["road"] = String(rn.get(road, kn.get(rk, rn.get("", road))) if road != "" else rn.get("", road))
	# The country (REALM_REGION=1): how far the nearest town is. Near one: its patrols, pilgrims and carts; far
	# from every town: beasts, the dead, deserters (the weights are data). Absent in the valley: both facts 0.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:57")
	f["near_town"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:58")
	f["far_from_town"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:59")
	if bool(place.get("country", false)) and float(place.get("town_m", -1.0)) >= 0.0:
		var tm := float(place["town_m"])
		var near_m := maxf(1.0, float(country.get("near_town_m", 150.0)))
		var far_m := maxf(near_m + 1.0, float(country.get("far_town_m", 450.0)))
		f["near_town"] = clampf(1.0 - tm / near_m, 0.0, 1.0)
		f["far_from_town"] = clampf((tm - near_m) / (far_m - near_m), 0.0, 1.0)
	# The hour, the season, the weather.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:66")
	var hour := float(clock.get("hour", 12.0))
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:67")
	var night := hour >= NIGHT_FROM_H or hour < NIGHT_TO_H
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:68")
	f["night"] = 1.0 if night else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:69")
	ctx["night"] = night
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:70")
	ctx["hour"] = hour
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:71")
	var tick := 0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:72")
	var ch: Object = session.get(&"chronicle") if session != null else null
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:73")
	if ch != null and ch.has_method(&"get_tick"):
		tick = int(ch.call(&"get_tick"))
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:75")
	var season := ""
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:76")
	var weather := ""
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:77")
	var ws: Variant = session.get(&"weather_sim") if session != null else null
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:78")
	if ws is Object and ws != null and (ws as Object).has_method(&"get_snapshot"):
		var snap: Dictionary = (ws as Object).call(&"get_snapshot")
		season = String(snap.get("season", "")).to_lower()
		weather = WeatherActs.state(ws)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:82")
	if season == "":
		season = season_of_tick(tick)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:84")
	ctx["season"] = season
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:85")
	for s: String in ["spring", "summer", "autumn", "winter"]:
		f["season_" + s] = 1.0 if season == s else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:87")
	f["storm"] = 1.0 if weather in ["storm", "blizzard", "sandstorm", "rain"] else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:88")
	f["fog"] = 1.0 if weather == "fog" else 0.0
	# The biomes: in the country the ground's own (RegionDesign.biome_at where they stand); in the valley the road's
	# country and the hamlet's.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:91")
	var biomes: Array = []
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:92")
	var here_biome := String(place.get("biome", ""))
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:93")
	if here_biome != "":
		biomes.append(here_biome)
		f["biome_" + here_biome] = 1.0
	else:
		var rb: Dictionary = d.get("road_biomes", {})
		if rb.has(road):
			biomes.append(String(rb[road]))
		var hb := String(session.call(&"active_hamlet_biome")) if session != null and session.has_method(&"active_hamlet_biome") else "temperate_meadow"
		if not (hb in biomes):
			biomes.append(hb)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:103")
	ctx["biomes"] = biomes
	# The Chronicle.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:105")
	var valley_sid := int(session.get(&"active_settlement_id")) if session != null else 0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:106")
	var locs: Variant = session.get(&"slot_locations") if session != null else null
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:107")
	if locs is Dictionary and (locs as Dictionary).has(slot):
		valley_sid = int((locs as Dictionary)[slot])
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:109")
	if int(place.get("town_sid", 0)) > 0:
		valley_sid = int(place["town_sid"])        # the country: war and hunger as the nearest town knows them
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:111")
	names["home"] = String(session.call(&"settlement_name", valley_sid)) if session != null and session.has_method(&"settlement_name") else "the town"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:112")
	var lair_pois: Array = []
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:113")
	_read_chronicle(ch, valley_sid, float(p.get("reach_km", 60.0)), tick, session, f, names, lair_pois, d.get("lair_kinds", {}) as Dictionary)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:114")
	ctx["lair_pois"] = lair_pois
	# The player.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:116")
	_read_player(session, slot, f)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:117")
	for t: String in ["paid_toll", "killed_outlaws", "robbed", "helped", "killed_watch"]:
		f["trace_" + t] = clampf(float(traces.get(t, 0)) / 2.0, 0.0, 1.0)
	# What could be met here at all (data/monsters).
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:120")
	var kinds: Dictionary = d.get("kinds", {})
	# The beast and the dead kinds' own cast filters (the doc's), so "near" means "this kind could be cast here".
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:122")
	var beast_filter: Dictionary = ((kinds.get("beast_on_kill", {}) as Dictionary).get("cast", {}) as Dictionary).get("monster", {})
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:123")
	var spirit_filter: Dictionary = ((kinds.get("ghost", {}) as Dictionary).get("cast", {}) as Dictionary).get("monster", {})
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:124")
	f["beasts_near"] = 0.0 if beast_filter.is_empty() else clampf(WildEncounterDirector.pool_weight(WildEncounterDirector.monster_pool(beast_filter, ctx)) / 3.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:125")
	f["spirits_near"] = 0.0 if spirit_filter.is_empty() else clampf(WildEncounterDirector.pool_weight(WildEncounterDirector.monster_pool(spirit_filter, ctx)) / 2.0, 0.0, 1.0)
	# What kind of world it is (cloud PR; TownWorld.facts' levels, 0 at the usual): rules reach the valley's own roads too.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:127")
	var lv: Dictionary = TownWorld.levels(JourneyKnobsT.overrides_of(session)) if session != null else {}
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:128")
	f["wild_world"] = clampf((float(lv.get("wild", 1)) - 1.0) / 3.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:129")
	f["wild_night"] = f["wild_world"] * float(f.get("night", 0.0))
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:130")
	f["dead_walk"] = 1.0 if int(lv.get("undead", 2)) >= 3 else 0.0   # theme-lint: ok (a level of TownWorld, not shown)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:131")
	f["outlaw_world"] = 1.0 if int(lv.get("bandits", 2)) >= 3 else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:132")
	f["trade_world"] = TownWorld.trade_level(JourneyKnobsT.overrides_of(session), String(names.get("government", ""))) if session != null else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:133")
	names.erase("government")
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:134")
	var q: Dictionary = TownWorld._quarrel(session) if session != null else {}
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:135")
	names["guild_a"] = String(q.get("quarrel_a", (d.get("words", {}) as Dictionary).get("guild_a", "")))  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:136")
	names["guild_b"] = String(q.get("quarrel_b", (d.get("words", {}) as Dictionary).get("guild_b", "")))  # theme-lint: ok (a rule's level or an id of the story data, not a word shown)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:137")
	f["war_elsewhere"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:138")
	if ch != null and ch.has_method(&"get_realms") and (ch.call(&"get_realms") as Array).any(func(r: Variant) -> bool:
			return r is Dictionary and bool((r as Dictionary).get("alive", true)) and int((r as Dictionary).get("wars", 0)) > 0):
		f["war_elsewhere"] = 1.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd read:141")
	return {"facts": f, "ctx": ctx}


static func season_of_tick(tick: int) -> String:
	var zzt := Time.get_ticks_usec()
	var mo := (maxi(0, tick) % (TICKS_PER_MONTH * 12)) / TICKS_PER_MONTH
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd season_of_tick:146")
	if mo in [11, 0, 1]:
		return "winter"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd season_of_tick:148")
	if mo <= 4:
		return "spring"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd season_of_tick:150")
	if mo <= 7:
		return "summer"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd season_of_tick:152")
	return "autumn"


static func _dist_m(a: Dictionary, b: Dictionary) -> float:
	var zzt := Time.get_ticks_usec()
	return Vector2(float(int(a.get("x", 0)) - int(b.get("x", 0))), float(int(a.get("z", 0)) - int(b.get("z", 0)))).length() / VOX_PER_M


static func _read_chronicle(ch: Object, valley_sid: int, reach_km: float, tick: int, session: Object, f: Dictionary, names: Dictionary,
		lair_pois: Array, lair_kinds: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	for k: String in ["war", "armies_near", "army_morale_low", "famine_near", "siege_near", "captured_near", "refugees_recent",
			"caravans_transit", "home_unrest", "home_famine", "patrol_strength", "lairs_near", "bandit_lairs_near", "barrows_near"]:
		f[k] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:164")
	names["realm"] = "the realm"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:165")
	names["enemy"] = "its enemies"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:166")
	names["ruler"] = "whoever sits there now"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:167")
	names["rival"] = "the lord next door"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:168")
	names["from_place"] = "the next valley"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:169")
	names["place"] = "the next valley"
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:170")
	if ch == null or not ch.has_method(&"get_settlements"):
		return
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:172")
	var reach_m := reach_km * 1000.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:173")
	var setl: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:174")
	for s_v: Variant in ch.call(&"get_settlements"):
		if s_v is Dictionary:
			setl[int((s_v as Dictionary)["id"])] = s_v
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:177")
	var home: Dictionary = setl.get(valley_sid, {})
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:178")
	var realm_id := int(home.get("owner", 0))
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:179")
	f["home_unrest"] = clampf(float(home.get("unrest", 0.0)), 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:180")
	f["home_famine"] = 1.0 if bool(home.get("famine", false)) else 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:181")
	f["patrol_strength"] = clampf(float(home.get("garrison", 0)) / GARRISON_FULL, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:182")
	_read_rivals(ch, realm_id, names)
	# War.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:184")
	for r_v: Variant in ch.call(&"get_realms"):
		if not (r_v is Dictionary) or int((r_v as Dictionary).get("id", 0)) != realm_id:
			continue
		var r: Dictionary = r_v
		names["realm"] = String(r.get("name", "the realm"))
		names["government"] = String(r.get("government", ""))      # read() takes it off again: a rule, not a word
		var en: Array = Array(r.get("enemies", PackedInt64Array()))
		if not en.is_empty():
			f["war"] = 1.0
			for e_v: Variant in ch.call(&"get_realms"):
				if e_v is Dictionary and int((e_v as Dictionary).get("id", 0)) == int(en[0]):
					names["enemy"] = String((e_v as Dictionary).get("name", "its enemies"))
	# Settlements within reach: starving, besieged.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:197")
	var near_ids: Array = setl.keys()
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:198")
	near_ids.sort()
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:199")
	for sid: int in near_ids:
		if sid == valley_sid or home.is_empty():
			continue
		var st: Dictionary = setl[sid]
		if _dist_m(home, st) > reach_m:
			continue
		if bool(st.get("famine", false)) and f["famine_near"] == 0.0:
			f["famine_near"] = 1.0
			names["from_place"] = String(st.get("name", ""))
			names["place"] = String(st.get("name", ""))
		if bool(st.get("besieged", false)) and f["siege_near"] == 0.0:
			f["siege_near"] = 1.0
			names["from_place"] = String(st.get("name", ""))
	# Lately taken or emptied (RealmWatch's refugee heralds).
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:213")
	var rw: Variant = session.get(&"realm_watch") if session != null else null
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:214")
	if rw is Object and rw != null:
		for e_v: Variant in ((rw as Object).get(&"log") as Array):
			var e: Dictionary = e_v
			if String(e.get("kind", "")) != "refugees" or tick - int(e.get("tick", 0)) > REFUGEE_MEMORY_DAYS * TICKS_PER_DAY:
				continue
			f["refugees_recent"] = 1.0
			if String(e.get("id", "")).contains("|owner|"):
				f["captured_near"] = 1.0
			var from_sid := int(e.get("from", 0))
			if setl.has(from_sid):
				names["from_place"] = String((setl[from_sid] as Dictionary).get("name", names["from_place"]))
	# Parties: armies in the field, caravans in transit.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:226")
	var armies := 0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:227")
	var caravans := 0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:228")
	for p_v: Variant in ch.call(&"get_parties"):
		if not (p_v is Dictionary):
			continue
		var pd: Dictionary = p_v
		var kind := String(pd.get("kind", ""))
		if kind == "caravan":
			caravans += 1
		elif kind == "army" and not home.is_empty() and _dist_m(home, pd) <= reach_m:
			armies += 1
			if float(pd.get("morale", 1.0)) < 0.4:
				f["army_morale_low"] = 1.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:239")
	f["armies_near"] = clampf(float(armies) / 2.0, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:240")
	f["caravans_transit"] = clampf(float(caravans) / CARAVANS_FULL, 0.0, 1.0)
	# Lairs within reach.
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:242")
	var lairs := 0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:243")
	for l_v: Variant in ch.call(&"get_sites", "lair"):
		if not (l_v is Dictionary):
			continue
		var l: Dictionary = l_v
		if int(l.get("near", 0)) != valley_sid and (home.is_empty() or _dist_m(home, l) > reach_m):
			continue
		lairs += 1
		var poi := String(l.get("poi", ""))
		if poi != "" and not (poi in lair_pois):
			lair_pois.append(poi)
		if poi in (lair_kinds.get("outlaws", []) as Array):
			f["bandit_lairs_near"] = 1.0
		if poi in (lair_kinds.get("graves", []) as Array):
			f["barrows_near"] = 1.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:257")
	lair_pois.sort()
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_chronicle:258")
	f["lairs_near"] = clampf(float(lairs) / 4.0, 0.0, 1.0)


## Who rules here, and the largest other realm that stands (words for the texts; war puts its enemy first).
static func _read_rivals(ch: Object, realm_id: int, names: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var most := 0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_rivals:264")
	var foes: Array = []
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_rivals:265")
	var realms: Array = ch.call(&"get_realms")
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_rivals:266")
	for r_v: Variant in realms:
		if r_v is Dictionary and int((r_v as Dictionary).get("id", 0)) == realm_id and realm_id != 0:
			foes = Array((r_v as Dictionary).get("enemies", PackedInt64Array()))
			if String((r_v as Dictionary).get("leader_name", "")) != "":
				names["ruler"] = String((r_v as Dictionary)["leader_name"])
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_rivals:271")
	for r_v: Variant in realms:
		if not (r_v is Dictionary) or int((r_v as Dictionary).get("id", 0)) == realm_id or not bool((r_v as Dictionary).get("alive", true)):
			continue
		var size := int((r_v as Dictionary).get("settlements", 0)) + (100000 if int((r_v as Dictionary).get("id", 0)) in foes else 0)
		if size > most:
			most = size
			names["rival"] = String((r_v as Dictionary).get("name", names["rival"]))


static func _read_player(session: Object, slot: int, f: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	f["money_cp"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:282")
	f["fame"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:283")
	f["infamy"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:284")
	f["fame_raw"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:285")
	f["infamy_raw"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:286")
	f["skill"] = 0.0
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:287")
	if session == null:
		return
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:289")
	var sf: Variant = session.get(&"surfaces")
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:290")
	if sf is Object and sf != null and (sf as Object).call(&"has_player", slot):
		f["money_cp"] = float((sf as Object).call(&"coin_of", slot))  # theme-lint: ok (existing one-purse API name)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:292")
	var rv := ValleyRankVerbs.of(session) if session is ValleySession else null
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:293")
	if rv != null:
		var r: Dictionary = rv.rep(slot)
		f["fame_raw"] = float(r.get("fame", 0))
		f["infamy_raw"] = float(r.get("infamy", 0))
		f["fame"] = clampf(float(r.get("fame", 0)) / NAME_SATURATES, 0.0, 1.0)
		f["infamy"] = clampf(float(r.get("infamy", 0)) / NAME_SATURATES, 0.0, 1.0)
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:299")
	var prog: Variant = session.get(&"progression")
	zzt = LoadTrace.zz(zzt, "wild_world_read.gd _read_player:300")
	if prog is Object and prog != null and (prog as Object).call(&"has_slot", slot):
		var best := 0
		var all: Dictionary = (prog as Object).get(&"weapon_skills").call(&"get_all_skills", slot)
		for k: Variant in all.keys():
			if all[k] is Dictionary:
				best = maxi(best, int((all[k] as Dictionary).get("level", 0)))
		f["skill"] = float(best) / 10.0
