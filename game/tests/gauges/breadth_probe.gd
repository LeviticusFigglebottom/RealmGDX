extends SceneTree
## Gauge "breadth" (tools/gauges/breadth.py runs this, one process a world): boots the real New Journey (the wizard's
## own calls, tests/life/life_journey.gd), then counts in the RUNNING valley what this seed holds and what of it answers
## the interact key, lets 30 days pass through the living clock, and writes one JSON.
##   BR_PRESET, BR_SEED, BR_DAYS (30), BR_OUT (file), BR_PLANT (planted fault), REALM_REGION=1 (the open country)
## Three lists per category, id -> count: `declared` (the game's own loaded tables), `present` (somewhere in this world
## within the days), `reach` (a player can get to it with the switches this process runs with). "Can get to it" means,
## for a thing with a place: set down beside it, LivingValley.interact_target() picks it. The body is set down, not
## walked: whether the way there is walkable is not measured here (docs: QA's drivers do that).
## Planted faults: "no_dungeons" (every dungeon taken out of the world), "no_board" (the notice board stays empty),
## "no_shops" (no business stands).

const LJ := preload("res://tests/life/life_journey.gd")
const MJ := preload("res://tests/sk/sk_magic_journey.gd")
const AP := preload("res://tests/gauges/as_player.gd")
const Judge := preload("res://people/deed_judge.gd")
const E := preload("res://people/people_enums.gd")
const SLOT := 0
const HOURS := [3, 9, 15, 21]                 # hours of the day at which road encounters are asked for
const SPOT_R: Array[float] = [0.0, 1.0, 2.0, 3.0, 5.0]

var v: LivingValley
var s: ValleySession
var ch: Object
var plant := ""
var declared := {}
var present := {}
var reach := {}
var look := {}                                # what tells this world from another
var info := {}


func _initialize() -> void:
	AudioServer.set_bus_mute(0, true)
	_run.call_deferred()


func _env(k: String, d: String) -> String:
	return OS.get_environment(k) if OS.has_environment(k) and OS.get_environment(k) != "" else d


func _add(into: Dictionary, cat: String, id: String, n := 1) -> void:
	if not into.has(cat):
		into[cat] = {}
	if id != "":
		(into[cat] as Dictionary)[id] = int((into[cat] as Dictionary).get(id, 0)) + n


func _declare(cat: String, ids: Array) -> void:
	for d: Dictionary in [declared, present, reach]:
		_add(d, cat, "")
	for id: Variant in ids:
		(declared[cat] as Dictionary)[String(id)] = 1


## Does E pick a thing whose id passes `want` when he stands beside `at`? (The body is set down and turned to it.)
func _answers(at: Vector3, want: Callable) -> bool:
	var pa := v.player_actor
	var keep := pa.global_position
	var yaw := pa.face_yaw
	var ok := false
	for r: float in SPOT_R:
		for k in (8 if r > 0.0 else 4):
			var a := TAU * k / (8.0 if r > 0.0 else 4.0)
			var p := Vector3(at.x + sin(a) * r, 0.0, at.z + cos(a) * r)
			p.y = v.world.ground_y_at(p.x, p.z) + 0.1
			pa.global_position = p
			pa.face_yaw = atan2(at.x - p.x, at.z - p.z) if r > 0.0 else a
			v.player_ctrl.cam_yaw = pa.face_yaw + PI
			var t := v.interact_target()
			if not t.is_empty() and bool(want.call(t)):
				ok = true
				break
		if ok:
			break
	if not ok:                                   # the coarse look missed: every half metre, 24 ways, looking a little past it too
		for i in range(1, 11):
			for k in 24:
				var a := TAU * k / 24.0
				var p := Vector3(at.x + sin(a) * i * 0.5, 0.0, at.z + cos(a) * i * 0.5)
				p.y = v.world.ground_y_at(p.x, p.z) + 0.1
				pa.global_position = p
				for turn: float in [0.0, 0.5, -0.5]:
					pa.face_yaw = a + PI + turn
					v.player_ctrl.cam_yaw = pa.face_yaw + PI
					var t := v.interact_target()
					ok = ok or (not t.is_empty() and bool(want.call(t)))
			if ok:
				break
	pa.global_position = keep
	pa.face_yaw = yaw
	v.player_ctrl.cam_yaw = pa.face_yaw + PI
	return ok


## Why nothing answered there, for the report: what E picks on the spot instead.
func _note(what: String, at: Vector3) -> void:
	var pa := v.player_actor
	var keep := pa.global_position
	pa.global_position = Vector3(at.x, v.world.ground_y_at(at.x, at.z) + 0.1, at.z)
	var t := v.interact_target()
	pa.global_position = keep
	print("  silent: %s at (%.0f, %.0f): E picks %s" % [what, at.x, at.z, String(t.get("id", "nothing"))])


func _has_id(prefix: String) -> Callable:
	return func(t: Dictionary) -> bool: return String(t.get("id", "")).begins_with(prefix)


func _run() -> void:
	plant = _env("BR_PLANT", "")
	var preset := _env("BR_PRESET", "old_empire")
	var seed_v := int(_env("BR_SEED", "11"))
	var days := int(_env("BR_DAYS", "30"))
	var t0 := Time.get_ticks_msec()
	AP.before()
	var j := await LJ.begin(self, "breadth", preset, seed_v)
	AP.after()
	if not bool(j.get("ok", false)):
		printerr("breadth: New Journey did not start: " + String(j.get("error", "")))
		quit(2)
		return
	v = j.v
	if AP.wrong(v) != "":
		printerr("breadth: not a player's journey: " + AP.wrong(v))
		quit(2)
		return
	s = v.session
	ch = s.chronicle
	for _i in 30:
		await physics_frame
	info = {"preset": preset, "seed": seed_v, "region": v.world.region != null, "days": days, "plant": plant, "boot_ms": Time.get_ticks_msec() - t0}
	if plant == "no_dungeons":
		s.site_dungeon_roster = {"format": "", "source": "region_plan", "plans_by_site_id": {}, "slots_by_site_id": {}, "near_by_site_id": {}, "records_by_site_id": {}, "errors": []}
		if v.world.region != null:
			v.world.region.design.entrances = []
	var tm := Time.get_ticks_msec()
	_settlements()
	_dungeons()
	_shops()
	_places()
	_foes()
	_stories(true)
	_villains()
	_quests(true)
	_live_at_arrival()
	_first_day()
	info["count_ms"] = Time.get_ticks_msec() - tm
	tm = Time.get_ticks_msec()
	await _days(days)
	info["days_ms"] = Time.get_ticks_msec() - tm
	tm = Time.get_ticks_msec()
	_crimes()
	_offices()
	_villains()
	await _spells()
	info["deeds_ms"] = Time.get_ticks_msec() - tm
	info["all_ms"] = Time.get_ticks_msec() - t0
	var f := FileAccess.open(_env("BR_OUT", "user://breadth.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"info": info, "declared": declared, "present": present, "reach": reach, "look": look}, "", true))
	f.close()
	print("BREADTH OK %s seed %d region %s: boot %d ms, all %d ms" % [preset, seed_v, str(info.region), info.boot_ms, info.all_ms])
	quit(0)


# ------------------------------------------------------------------ places people live

func _home() -> int:
	return int(s.active_settlement_id)


## Settlements he can get to: the walked one, and with the country on those whose ground stands in it. The game's own
## answer (ValleyRoadTravel.roads_shut) says whether the roads are open.
func _near_ids() -> Array[int]:
	var out: Array[int] = [_home()]
	var shut := ValleyRoadTravel.of(v).roads_shut()
	info["roads_shut"] = shut
	if shut == "" and v.world.region != null:
		for i in s.valley_map.hamlets.size():
			if v.world.hamlet_in_country(i):
				var sid := int(s.valley_map.hamlets[i]["settlement_id"])
				if not out.has(sid):
					out.append(sid)
	return out


func _tier_name(t: int) -> String:
	var order: Array = (TownCatalog.top().get("tiers", {}) as Dictionary).get("order", [])
	return String(order[t]) if t >= 0 and t < order.size() else "tier_%d" % t


func _settlements() -> void:
	var order: Array = (TownCatalog.top().get("tiers", {}) as Dictionary).get("order", [])
	_declare("settlement kinds", order)
	var cults: Array = []
	for c: Variant in (DataRoot.load_json("cultures/_index.json") as Dictionary).get("cultures", []):
		cults.append(String((c as Dictionary)["id"]))
	_declare("peoples", cults)
	_declare("governments", ["monarchy", "council", "theocracy", "free_city", "chiefdom", "colony"])
	var near := _near_ids()
	var rows := {}
	for r: Dictionary in ch.call(&"get_settlements"):
		if int(r.get("ruined", 0)) != 0 and int(r.get("population", 0)) == 0:
			continue
		var sid := int(r["id"])
		var tier := _tier_name(int(r["tier"]))
		var cul := String(s.settlement_culture(sid))
		_add(present, "settlement kinds", tier)
		_add(present, "peoples", cul)
		if near.has(sid):
			_add(reach, "settlement kinds", tier)
			_add(reach, "peoples", cul)
		rows[sid] = r
	for r: Dictionary in ch.call(&"get_realms"):
		if bool(r.get("alive", false)):
			_add(present, "governments", String(r.get("government", "")))
	var h: Dictionary = rows.get(_home(), {})
	var realm := _realm_of(_home())
	if not realm.is_empty():
		_add(reach, "governments", String(realm.get("government", "")))
	look["home"] = {"name": s.settlement_name(), "recorded_name": String(h.get("name", "")), "tier": _tier_name(int(h.get("tier", 0))), "population": int(h.get("population", 0)),
		"culture": String(s.settlement_culture()), "realm": String(realm.get("name", "")), "ruler": String(realm.get("leader_name", "")),
		"government": String(realm.get("government", "")), "walls": int(h.get("walls", 0)), "date": str(ch.call(&"get_date"))}
	look["world"] = {"realms": present["governments"].values().reduce(func(a: int, b: int) -> int: return a + b, 0), "settlements": rows.size(),
		"population": int((ch.call(&"get_summary") as Dictionary).get("population", 0)), "year": int(ch.call(&"get_year"))}
	var towns: Array = []
	for sid: int in near:
		towns.append({"name": s.settlement_name(sid), "culture": String(s.settlement_culture(sid)), "tier": _tier_name(int((rows.get(sid, {}) as Dictionary).get("tier", 0)))})
	look["near"] = towns
	look["land"] = str(v.world.get_landscape_digest())
	var folk: Array = []
	var st: Object = s.deeds.ensure()
	for pid: Variant in st.persons.keys():
		var p: Dictionary = st.persons[pid]
		if (int(p.flags) & E.P_ALIVE) != 0 and (int(p.flags) & E.P_PLAYER) == 0:
			folk.append(String(st.display_name(int(pid))))
	folk.sort()
	look["people"] = folk


func _realm_of(sid: int) -> Dictionary:
	var owner := 0
	for r: Dictionary in ch.call(&"get_settlements"):
		if int(r["id"]) == sid:
			owner = int(r.get("owner", 0))
	for r: Dictionary in ch.call(&"get_realms"):
		if int(r["id"]) == owner:
			return r
	return {}


# ------------------------------------------------------------------ dungeons, foes, bosses

func _dungeons() -> void:
	var kd: Dictionary = (DataPacks.theme_json("dungeons/kinds.json") as Dictionary)
	_declare("dungeon kinds", (kd.get("kinds", {}) as Dictionary).keys())
	_declare("dungeon sizes", ((DataRoot.load_json("dungeons/site_rules.json") as Dictionary)["size_bands"] as Dictionary)["order"])
	var bosses: Array = []
	for b: Dictionary in (DataRoot.load_json("dungeons/db/bosses.json") as Dictionary)["bosses"]:
		bosses.append(String(b["id"]))
	_declare("bosses", bosses)
	_declare("foes", (DataRoot.load_json("monsters/species.json") as Dictionary)["species"].keys())
	for sp: String in (DataRoot.load_json("monsters/people.json") as Dictionary)["species"]:
		(declared["foes"] as Dictionary)[sp] = 1
	# The Chronicle's own dungeon sites, the whole world's (planned here from what the running world says of them).
	var knobs := DungeonRoster.resolve_knobs(s.game_session.config_overrides)
	var all := {}
	if plant != "no_dungeons":
		all = SiteDungeonRoster.from_chronicle(ch, knobs, {"realms": ch.call(&"get_realms"), "settlements": ch.call(&"get_settlements"), "year": int(ch.call(&"get_year"))}, s.game_session.config_overrides)
	for id: Variant in all.get("plans_by_site_id", {}):
		_dungeon((all["plans_by_site_id"] as Dictionary)[id], present)
	info["sites"] = (ch.call(&"get_sites", "") as Array).size()
	# What he can go down into: the barrow under Belorgard, and with the country on each mouth's own level.
	var names: Array = []
	var bpos: Vector3 = v.world.barrow_pos          # the archway on the hill; `dungeon_portal` is a point of the green and no way down
	if plant != "no_dungeons" and v.world.dungeon_bestiary != null and _answers_barrow(bpos):
		for d: Dictionary in [present, reach]:
			_add(d, "dungeon kinds", "barrow")
			_add(d, "dungeon sizes", "hold")          # nine rooms on one level, by hand: the size band its tier has
			for sp: String in v.world.dungeon_bestiary.summary()["species"]:
				_add(d, "foes", sp)
		names.append("Hollowbone Barrow")
	for m: Dictionary in SettlementEntrances.entrances_of(v):
		var at := Vector3((m["mouth"] as Vector2).x, float(m.get("y", 0.0)), (m["mouth"] as Vector2).y)
		var plan := {}
		if v.world.site_dungeons == null:
			v.world.site_dungeons = ValleySiteDungeons.new(v.world)
		plan = (v.world.site_dungeons.site_for_slot(int(m.get("slot", 0))) as Dictionary).get("plan", {})
		if plan.is_empty():
			info["mouths_without_plan"] = int(info.get("mouths_without_plan", 0)) + 1
			continue
		_dungeon(plan, present)
		if _answers_mouth(at, String(m["id"])):
			_dungeon(plan, reach)
			names.append(SettlementEntrances.place_name(v, m))
		else:
			info["mouths_silent"] = (info.get("mouths_silent", []) as Array) + [String(m["id"])]
	look["dungeons"] = names


func _answers_barrow(at: Vector3) -> bool:
	for r: float in SPOT_R:
		for k in 8:
			if v.legacy_key_action(Vector3(at.x + sin(TAU * k / 8.0) * r, at.y, at.z + cos(TAU * k / 8.0) * r)) == &"barrow":
				return true
	return false


## The mouth's own height is the design's; the pick asks for the player within a rise of it.
func _answers_mouth(at: Vector3, id: String) -> bool:
	var pa := v.player_actor
	var keep := pa.global_position
	var ok := false
	for r: float in [0.0, 1.0, 1.8]:
		for k in 8:
			pa.global_position = Vector3(at.x + sin(TAU * k / 8.0) * r, at.y, at.z + cos(TAU * k / 8.0) * r)
			pa.face_yaw = TAU * k / 8.0 + PI
			v.player_ctrl.cam_yaw = pa.face_yaw + PI
			if String(v.interact_target().get("id", "")) == "mouth:" + id:
				ok = true
	pa.global_position = keep
	return ok


func _dungeon(plan: Dictionary, into: Dictionary) -> void:
	_add(into, "dungeon kinds", String(plan.get("kind", "")))
	_add(into, "dungeon sizes", String(plan.get("size", "")))
	for pk: Dictionary in (plan.get("occupants", {}) as Dictionary).get("packs", []):
		_add(into, "foes", String(pk.get("species", "")), maxi(1, int(pk.get("count", 1)) if not (pk.get("count", 1) is Array) else 1))
	var b := DbBossBook.pick(plan)
	if not b.is_empty():
		_add(into, "bosses", String(b["id"]))
	elif not DbBossBook.boss_pack(plan).is_empty():
		info["boss_without_def"] = int(info.get("boss_without_def", 0)) + 1


func _foes() -> void:
	var ce := v.combat_encounters
	if ce != null:
		for f: Dictionary in ce._fighters:
			if String(f.get("kind", "")) == "bandit":
				for d: Dictionary in [present, reach]:
					_add(d, "foes", "bandit")
		for _w: Dictionary in ce._wolves:
			for d: Dictionary in [present, reach]:
				_add(d, "foes", "wolf")
	var wm: WildMonsters = v.world.wild_monsters
	if wm != null and wm.enabled():
		# The country's lairs, cell by cell, as the streamer would raise them (WildMonsters.plan is what it raises).
		var cell := float(wm._doc["cell_m"])
		var half := float(v.world.region.design.half)
		var n := int(ceil(half / cell))
		var lairs := 0
		for cz in range(-n, n):
			for cx in range(-n, n):
				var pl := wm.plan(cx, cz)
				if not pl.is_empty():
					lairs += 1
					for d: Dictionary in [present, reach]:
						_add(d, "foes", String(pl["species"]), int(pl["n"]))
		info["wild_lairs"] = lairs


# ------------------------------------------------------------------ shops, trades, places of interest

func _shops() -> void:
	_declare("shops and trades", TownCatalog.kind_ids())
	_declare("crafts", StationCraft.STATIONS)
	_declare("land work", (ValleyLand.of(v).places as Dictionary).keys())
	_declare("crimes", Judge.CRIMES)
	var wares := {}
	var vl := ValleyLife.of(v)
	var tl: TownLife = vl.provider("townlife")
	var rows: Array = []
	for b: Dictionary in ([] if plant == "no_shops" else tl.businesses(v)):
		var kind := String(b["kind"])
		_add(present, "shops and trades", kind)
		if not _answers(b["pos"], _has_id("town:" + String(b["bid"]))):
			_note(String(b["bid"]), b["pos"])
			info["shops_silent"] = (info.get("shops_silent", []) as Array) + [String(b["bid"])]
			continue
		_add(reach, "shops and trades", kind)
		rows.append(kind)
		for w: Dictionary in TownModel.rows_of(b):
			wares[String(w.get("id", ""))] = int(w.get("price", 0))
		for role: String in TownCatalog.ACT_ROLES:
			var acts: Variant = TownCatalog.kind(kind).get(role, [])
			_law_kinds(acts, "act at the " + kind)
	info["wares"] = wares.size()
	look["shops"] = rows
	var gp := ValleyGroundedProps.of(v)
	var spots := {"forge": v.world.smithy_pos + ValleyCraftStations.FORGE_OFFSET, "kitchen": _prop_at(gp, "flagon_kitchen"), "bench": _prop_at(gp, "wise_bench"),
		"loom": _prop_at(gp, "weavers_loom"), "wheel": _prop_at(gp, "potters_yard")}
	for st: String in spots:
		_add(present, "crafts", st)
		if _answers(spots[st], func(t: Dictionary) -> bool: return str(t).contains("craft")):
			_add(reach, "crafts", st)
	var land: Dictionary = ValleyLand.of(v).places
	for id: String in land:
		_add(present, "land work", id)
		if _answers((land[id] as Dictionary)["pos"], func(t: Dictionary) -> bool: return String(t.get("kind", "")) == "land"):
			_add(reach, "land work", id)


func _prop_at(gp: Object, id: String) -> Vector3:
	var rec: Dictionary = (gp.get(&"placed") as Dictionary).get(id, {})
	return rec.get("use", rec.get("pos", Vector3.ZERO))


## Every `law` effect in an act list: the crimes a business's card really offers.
func _law_kinds(o: Variant, how: String) -> void:
	if o is Dictionary:
		for k: Variant in o:
			if String(k) == "law" and (o as Dictionary)[k] is String:
				_act_of(String((o as Dictionary)[k]), how)
			_law_kinds((o as Dictionary)[k], how)
	elif o is Array:
		for x: Variant in o:
			_law_kinds(x, how)


var crime_acts := {}                          # crime -> {how: true}

func _act_of(kind: String, how: String) -> void:
	if not crime_acts.has(kind):
		crime_acts[kind] = {}
	(crime_acts[kind] as Dictionary)[how] = true


func _places() -> void:
	var vp: ValleyPlaces = ValleyLife.of(v).provider("places")
	vp.ensure_plan(v)
	var pois: Array = ((DataRoot.load_json("surfacing/wild_places.json") as Dictionary)["places"] as Dictionary).keys()
	_declare("places of interest", pois)
	var rows: Array = []
	for p: Dictionary in vp.plan_list:
		_add(present, "places of interest", String(p["poi"]))
		if _answers(p["pos"], _has_id(String(p["id"]))) or _answers(p["pos"], func(t: Dictionary) -> bool: return String(t.get("provider", "")) == "places"):
			_add(reach, "places of interest", String(p["poi"]))
			rows.append(String(p["poi"]))
		else:
			info["places_silent"] = (info.get("places_silent", []) as Array) + [String(p["id"])]
	rows.sort()
	look["places"] = rows


# ------------------------------------------------------------------ magic

func _spells() -> void:
	var cat: Array = []
	for r: Dictionary in (DataRoot.load_json("magic/spells.json") as Dictionary)["spells"]:
		cat.append(String(r["id"]))
	_declare("written spells", cat)
	var sp := v._valley_spells()
	for r: Dictionary in sp.spells_of(SLOT):
		for f: String in ["bolt", "touch"]:
			for d: Dictionary in [present, reach]:
				_add(d, "written spells", String(r[f]))
	var pairs: Array = []
	for sc: String in M9SpellComposer.M9_SCHOOLS:
		for f: String in M9SpellComposer.M9_FORMS:
			pairs.append(sc + " " + f)
	_declare("spells of his own making", pairs)
	var model := SpellComposerModel.new(sp.m9_bridge, SLOT)
	var why := {}
	var castable := await _composed_is_cast(sp)
	info["composed_castable"] = castable
	for sc: String in M9SpellComposer.M9_SCHOOLS:
		for f: String in M9SpellComposer.M9_FORMS:
			_add(present, "spells of his own making", sc + " " + f)
			var r := model._dry(sc, f, [], "")
			if bool(r.get("ok", false)):
				info["composable"] = int(info.get("composable", 0)) + 1
				if castable:
					_add(reach, "spells of his own making", sc + " " + f)
			else:
				why[String(r.get("error", "?"))] = int(why.get(String(r.get("error", "?")), 0)) + 1
	info["spell_refusals"] = why


## Writes a spell of his own into the book, takes a staff in hand and gives every cast the game's keys lead to
## (the cast key, pressed): does the written one go off?
func _composed_is_cast(sp: ValleySpellCaster) -> bool:
	# As the game asks it since 24 December: the school learned, ink paid, written at a table (test_sk_magic_core goes the same way by keys).
	var c := ValleyMagicLife.craft(v)
	s.surfaces.credit_coin(SLOT, 100)
	s.purse.reconcile(SLOT)
	(c._st(SLOT)["schools"] as Array).append("cold")
	var rec: Dictionary = c.write(SLOT, "cold", "bolt") if plant != "no_writing" else {"ok": false, "reason": "planted"}
	info["composed_why"] = String(rec.get("reason", ""))
	sp.select_spell(SLOT, sp.spells_of(SLOT).size() - 1)       # what the spell key does, pressed until the last one
	v.action_equip_weapon_in_slot(1, "spell_staff")
	v.action_select_weapon_slot(1)
	info["staff_in_hand"] = v._active_archetype() == "spell_staff"
	info["composed_ok"] = bool(rec.get("ok", false))
	for _i in 20:
		await physics_frame
	var out: Dictionary = await MJ.cast(self, v)
	info["cast_by_key"] = [String(out.get("form", "")), bool(out.get("ok", false)), String(out.get("why", ""))]
	var by_key := out.has("form") and bool(out.get("ok", false)) and bool(rec.get("ok", false))
	return by_key


# ------------------------------------------------------------------ stories, villains, quests

## At arrival and once a day: the great line whose lead waits for him; he turns it down so that the next can come (a
## player who takes each up may carry three at once, StoryEngine.MAX_ACTIVE).
func _stories(first := false) -> void:
	var prov: ValleyStories = ValleyLife.of(v).provider("stories")
	if first:
		_declare("great quest lines", StoryEngine.line_ids())
	prov.sync(v)
	var e := StoryEngine.of(s)
	if first:
		var snap := ValleyStories.snapshot(s)
		for lid: String in StoryEngine.line_ids():
			if StoryEngine.requires_met(snap, StoryEngine.line(lid)):
				_add(present, "great quest lines", lid)
	for m: Dictionary in prov.spots(v):
		var lid := String(m.get("line", ""))
		if lid == "" or not bool(m.get("lead", false)):
			continue
		if first:
			look["story"] = "%s: %s" % [lid, String((m["who"] as Dictionary).get("name", ""))]
		if not (reach["great quest lines"] as Dictionary).has(lid):
			if _answers(m["pos"], _has_id("stories:" + lid)):
				_add(reach, "great quest lines", lid)
				_add(present, "great quest lines", "", 0)
				info["line_days"] = (info.get("line_days", {}) as Dictionary).merged({lid: _day}, true)
			else:
				_note("lead of %s at %s" % [lid, String(m.get("at", ""))], m["pos"])
				info["leads_silent"] = (info.get("leads_silent", []) as Array) + [lid]
		var sl := e.run_of(SLOT, lid)
		for c: Dictionary in e.stage_of(sl).get("choices", []):
			if String(c.get("next", "")) == "end:refused":
				e.choose(SLOT, lid, String(c["id"]), {})
				break
		if String(e.run_of(SLOT, lid).get("state", "")) == "lead":
			e.leave(SLOT, lid)


func _villains() -> void:
	var words: Dictionary = DataRoot.load_json("surfacing/villains.json")
	if not declared.has("villains"):
		_declare("villains", (words["kinds"] as Dictionary).keys())
	var pv: ValleyVillains = ValleyLife.of(v).provider("villains")
	pv.sync(v)
	var roll := VillainRoll.of(s)
	var rows: Array = []
	for id: String in roll.villains:
		var r: Dictionary = roll.villains[id]
		if not roll.is_active(id):
			continue
		present["villains"][String(r["kind"])] = 1
		rows.append("%s %s" % [String(r["kind"]), String(r.get("name", ""))])
	for sp: Dictionary in pv.spots(v):
		var vid := String(sp.get("vid", ""))
		if vid != "" and _answers(sp["at"], func(t: Dictionary) -> bool: return String(t.get("provider", "")) == "villains"):
			reach["villains"][String((roll.villains[vid] as Dictionary)["kind"])] = 1
	if not look.has("villains"):
		look["villains"] = rows


func _quest_kind(n: Dictionary) -> String:
	var q: Dictionary = {}
	if String(n["source"]) == "m5":
		q = s.quest_board.density.beat_engine.get_quest(String(n["quest_id"]))
	else:
		q = s.quest_director.get_quest(String(n["quest_id"]))
	return String(q.get("quest_kind", ""))


func _quests(first := false) -> void:
	if first:
		var cat: Object = s.quest_board.ensure_density().beat_engine.catalog
		var ids := {}
		for sit: String in cat.SITUATION_TO_QUEST_KIND:
			ids[String(cat.SITUATION_TO_QUEST_KIND[sit])] = true
		_declare("board quests", ids.keys())
	var near := _near_ids()
	var i := 0
	var rows: Array = [] if plant == "no_board" else s.quest_board.notices(SLOT)
	for n: Dictionary in rows:
		var k := _quest_kind(n)
		var key := "%s:%s" % [k, String(n["quest_id"])]
		if not _quest_seen.has(key):
			_quest_seen[key] = true
			_add(present, "board quests", k)
			_quest_from[String(n["source"])] = int(_quest_from.get(String(n["source"]), 0)) + 1
		# The board's card shows the first five (ValleyDeedsPresenter.open_board); a quest whose place he cannot go to is not in reach.
		if i < 5 and near.has(int(n["settlement_id"])) and not _quest_reached.has(key):
			_quest_reached[key] = true
			_add(reach, "board quests", k)
		if i < 5 and not near.has(int(n["settlement_id"])):
			_quest_far[key] = true
		i += 1


var _quest_seen := {}
var _quest_reached := {}
var _quest_far := {}
var _quest_from := {}                         # who posted it: chronicle | m5 -> how many
var _day := 0


# ------------------------------------------------------------------ world events

func _live_at_arrival() -> void:
	_declare("quarrels and needs", E.SITUATION_KINDS)
	_quarrels()
	var live := {"war": 0, "siege": 0, "famine": 0, "fire": 0, "ruined town": 0, "unrest over half": 0}
	for r: Dictionary in ch.call(&"get_realms"):
		live["war"] += int(r.get("wars", 0)) if bool(r.get("alive", false)) else 0
	live["war"] = int(ceil(live["war"] / 2.0))
	for r: Dictionary in ch.call(&"get_settlements"):
		live["siege"] += int(bool(r.get("besieged", false)))
		live["famine"] += int(bool(r.get("famine", false)))
		live["fire"] += int(bool(r.get("fire", false)))
		live["ruined town"] += int(int(r.get("ruined", 0)) != 0)
		live["unrest over half"] += int(float(r.get("unrest", 0.0)) > 0.5)
	look["live"] = live


var _quarrel_seen := {}

## The Chronicle's open situations, each counted once however many days it stands.
func _quarrels() -> void:
	var near := _near_ids()
	for q: Dictionary in ch.call(&"get_all_situations", 0):
		if _quarrel_seen.has(q["id"]) or _closed(q):
			continue
		_quarrel_seen[q["id"]] = true
		_add(present, "quarrels and needs", String(q["kind_token"]))
		if near.has(int(q["place"])):
			_add(reach, "quarrels and needs", String(q["kind_token"]))


func _closed(q: Dictionary) -> bool:
	return String(q.get("state_token", "")) in ["moot", "resolved", "failed", "expired", "closed"]


## What the first day holds before he has done anything.
func _first_day() -> void:
	var offers: Array = []
	for n: Dictionary in ([] if plant == "no_board" else s.quest_board.notices(SLOT).slice(0, 5)):
		offers.append({"kind": _quest_kind(n), "title": String(n["title"]), "where": String(n["settlement_name"]), "local": bool(n["local"])})
	look["offers"] = offers
	var prices := {}
	for g: Dictionary in s.price_board().get("goods", []):
		prices[String(g["theme_id"])] = int(g["shop_buy_cp"])
	look["prices"] = prices
	var quarrels: Array = []
	for q: Dictionary in ch.call(&"get_all_situations", _home()):
		if not _closed(q):
			quarrels.append(String(q["kind_token"]))
	look["quarrels"] = quarrels
	var realm := _realm_of(_home())
	var foes: Array = []
	for r: Dictionary in ch.call(&"get_realms"):
		if (realm.get("at_war_with", []) as Array).has(r["id"]):
			foes.append(String(r["name"]))
	look["enemies"] = foes
	var mill: ValleyRumours = ValleyLife.of(v).provider("rumours")
	look["rumour_subjects"] = mill.subjects(v).map(func(x: Dictionary) -> String: return String(x["id"]))


func _days(days: int) -> void:
	_declare("world events", [])                 # the list of kinds is the Chronicle's (breadth.py reads the enum's names)
	_declare("news told", [])
	_declare("road encounters", ((DataRoot.load_json("surfacing/wild_encounters.json") as Dictionary)["kinds"] as Dictionary).keys())
	var near := _near_ids()
	var lc := v.living_clock as LivingClock
	var idx := int(ch.call(&"event_count"))
	var jn := s.notice_feed.get_journal(SLOT).size()
	info["events_before"] = idx
	for d in days:
		_day = d + 1
		for h in 24:
			lc.advance_minutes(60)
			lc.flush_jobs()
			if d % 5 == 0 and HOURS.has(h):
				_encounters()
		_stories()
		_quests()
		_quarrels()
		if d % 5 == 0:
			await process_frame
	for ev: Dictionary in ch.call(&"events_since", idx, 0.0, false):
		var k := str(int(ev["kind"]))
		_add(present, "world events", k)
		if near.has(int(ev.get("place", 0))):
			_add(reach, "world events", k)
	info["events"] = int(ch.call(&"event_count")) - idx
	for n: Dictionary in s.notice_feed.get_journal(SLOT).slice(jn):
		_add(reach, "news told", String(n.get("entry_key", "")))
		_add(present, "news told", String(n.get("entry_key", "")))
	info["quests_shown_too_far"] = _quest_far.size()
	info["quests_from"] = _quest_from
	info["quests_posted"] = _quest_seen.size()
	info["quests_reached"] = _quest_reached.size()


## Which encounters the road could draw now, along every road of this world (WildEncounters' own weights).
func _encounters() -> void:
	var we: WildEncounters = ValleyLife.of(v).provider("wild")
	var ids: Array = we.roads(v).keys()
	ids.sort()
	var step := maxi(1, ids.size() / 8)
	for i in range(0, ids.size(), step):
		var pts: PackedVector2Array = we.roads(v)[ids[i]]["pts"]
		var at := pts[pts.size() / 2]
		var pos := Vector3(at.x, 0.0, at.y)
		var place := we.place_info(v, pos)
		if bool(place.get("in_town", false)):
			continue
		var rd := we.read_world(v, place)
		var w := WildEncounterDirector.weights(WildEncounterDirector.doc(), rd["facts"], we.collect_hooks(v, pos), [])
		for k: String in w:
			if float(w[k]) > 0.0:
				for d: Dictionary in [present, reach]:
					_add(d, "road encounters", k)
				var cs: Dictionary = (((WildEncounterDirector.doc()["kinds"] as Dictionary)[k] as Dictionary).get("cast", {}) as Dictionary)
				if String(cs.get("species", "")) != "":
					for d: Dictionary in [present, reach]:
						_add(d, "foes", String(cs["species"]))
				if cs.has("monster"):
					for row: Array in WildEncounterDirector.monster_pool(cs["monster"], rd["ctx"]):
						for d: Dictionary in [present, reach]:
							_add(d, "foes", String(row[0]))


# ------------------------------------------------------------------ crimes and offices

## Every crime done in the open square at noon before whoever is there: present = the town noticed it (a witness, a
## name, a bounty). reach = a verb of the walked game really commits it: a card's act (its `law` effect), the stall, the
## granary, blows at the drill-master, spells and fire (ValleyDeedsPresenter.on_matter_deed's own list).
func _crimes() -> void:
	var law := ValleyLaw.of(s)
	var dl: ValleyDeeds = s.deeds
	dl.advance_to_hour(12)
	var pr := v._deeds_presenter()
	var obs := pr.observers()
	info["observers"] = obs.size()
	var fines := {}
	if obs.is_empty():
		return
	for k: StringName in Judge.CRIMES:
		var victim := int((obs[0] as Dictionary)["id"])
		var at: Vector3 = (obs[0] as Dictionary)["pos"]
		for _try in 6:                       # who sees it is a throw for each deed: once unseen is not never noticed
			var b0 := law.bounty(SLOT)
			var rec := dl.record(SLOT, k, {"victim": victim, "pos": at + Vector3(1, 0, 1), "observers": obs, "place_key": "market"})
			var noticed: bool = bool(rec.get("identified", false)) and not (rec.get("witnesses", []) as Array).is_empty() and law.bounty(SLOT) > b0
			if noticed:
				_add(present, "crimes", String(k))
				fines[String(k)] = law.bounty(SLOT) - b0
			law.answer_all(SLOT)
			if noticed:
				break
	info["fines"] = fines
	if not dl.steal_from_stall(SLOT, _keeper_pos(obs, dl), obs).has("error"):
		_act_of("Theft", "a market stall")
	law.answer_all(SLOT)
	if not bool(s.get_structure_state(0).get("granary_burned", false)):
		_act_of("Arson", "the tithe granary")
	_act_of("Assault", "blows at Ser Aldric")
	for k: String in ["Vandalism", "Wound"]:
		if not pr.on_matter_deed({"kind_name": k, "agent": 1, "place": (obs[0] as Dictionary)["pos"], "slot": SLOT}).has("error"):
			_act_of(k, "fire and spells")
	law.answer_all(SLOT)
	for k: String in crime_acts:
		if (declared["crimes"] as Dictionary).has(k):
			_add(reach, "crimes", k)
	info["crime_acts"] = crime_acts


func _keeper_pos(obs: Array, dl: ValleyDeeds) -> Vector3:
	for o: Dictionary in obs:
		if ValleyPeople.stall_keeper_near(dl.ensure(), obs, o["pos"], 1.0) != 0:
			return o["pos"]
	return Vector3.ZERO


## The realm's ladder: what is open to him on the day he comes, and how far the hall raises him once the harness has
## given him the standing (dispatch_deed, the deeds' own path): each rank asked for at the hall's own rule.
func _offices() -> void:
	var rv := ValleyRankVerbs.of(s)
	var verbs: Array = RankPrivileges.verbs().map(func(x: Dictionary) -> String: return String(x["id"]))
	var ranks: Array = FactionLedger.RANK_LADDER.map(func(x: Dictionary) -> String: return String(x["id"]))
	_declare("ranks", ranks)
	_declare("rank verbs", verbs)
	_declare("offices held by others", ["ruler", "heir", "noble", "official", "priest", "guard", "soldier"])
	var fid := rv.home_faction(SLOT)
	info["home_faction"] = fid
	for n: Dictionary in ch.call(&"get_notables", 0):
		if not (declared["offices held by others"] as Dictionary).has(String(n["role"])):
			continue
		_add(present, "offices held by others", String(n["role"]))
		if int(n.get("residence", 0)) == _home() and int(n.get("age", 0)) >= 16:
			_add(reach, "offices held by others", String(n["role"]))
	if fid == "":
		return
	_add(present, "ranks", String(rv.rep(SLOT).get("rank_id", "outsider")))
	var open0: Array = []
	for vb: String in verbs:
		if bool(rv.gate(SLOT, vb)["ok"]):
			open0.append(vb)
	info["verbs_at_arrival"] = open0
	var c := ValleyCouncil.of(s)
	reach["ranks"]["outsider"] = 1
	for _i in 200:
		s.progression.dispatch_deed(SLOT, fid, "civic_service", 0, 5.0)
	s.surfaces.credit_coin(SLOT, 1000)
	for _i in 6:
		var r := c.ask_rank(SLOT)
		if not bool(r.get("ok", false)):
			info["rank_refusal"] = String(r.get("text", r.get("reason", "")))
			break
		reach["ranks"][String(r["rank_id"])] = 1
	for x: String in ranks:
		present["ranks"][x] = 1
	for vb: String in verbs:
		present["rank verbs"][vb] = 1
		if bool(rv.gate(SLOT, vb)["ok"]):
			reach["rank verbs"][vb] = 1
