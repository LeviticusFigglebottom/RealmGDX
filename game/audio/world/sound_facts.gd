class_name SoundFacts
extends RefCounted
## What a listener's place is, for every layer of the world's sound (WorldSound): where, when, what weather, how closed
## in, how dangerous. Read from the live valley a few times a second; the layers read these fields and nothing else of
## the game, so that a test can set them by hand. One of these a player slot.

const OPEN := &"open"
const TOWN := &"town"
const INSIDE := &"inside"
const DUNGEON := &"dungeon"
const RAY_M := 14.0
const NEAR_FIRE_M := 40.0
const HUNTED_M := 45.0               # a beast's lair with something alive in it, this near: the birds know
const CROWNS := "Flora_"               # bodies of trees and shrubs (VoxelOverworld and RegionPager name them so): leaves to the ear, no roof, no wall
const NO_ROOM := &"no_room"             # the same said by a mark on the body (RegionPager's trees and its unseen walls)
const TOWN_EDGE_M := 40.0             # a settlement is heard this far outside its radius

var slot := 0
var pos := Vector3.ZERO
var speed := 0.0                      # m/s on the ground
var biome := "temperate_meadow"      # land: ok, until the first reading of where he stands
var woods := 0.35                     # 0..1 trees round him
var hour := 12.0
var day := 0
var market_day := false
var night := 0.0                      # 0 by day, 1 in full night (dusk and dawn between)
var season := "spring"
var weather := "clear"                # WeatherClimateSim's nine states
var rain := 0.0                       # 0..1 falling now, snow as well
var wind := 0.2                       # 0..1 (1 at 35 knots)
var lightning := 0.0                  # 0..1
var temp_c := 12.0
var lies := &"?"                      # what the weather has left on bare ground (WeatherActs.lies); "?": nobody knows, the season's guess stands
var roof := 0.0                       # 0 open sky .. 1 closed over
var walls := 0.0                      # 0..1 of the horizon stands within RAY_M
var mouth := 0.0                      # 1 in the way down to the barrow .. 0 out of its breath: stone round him, no timber
var room_m := RAY_M                   # mean free way to the walls and the roof
var place := OPEN
var town := ""                        # the settlement's key when in or near one
var town_people := 0                  # how many live there
var town_near := 0.0                  # 0 out of hearing .. 1 inside
var dungeon_kind := ""                # the site level's kind (themes' moods), "barrow" for Hollowbone
var dungeon_level := 0
var dungeon_site := -1                # the site's slot; -1 is Hollowbone, the hand-made barrow
var room: Array[String] = []          # what the site's room he is in is known by: its name, then the great things in it. [] in a passage
var asleep := 0.0                     # 0 nobody .. 1 three or more of its dwellers sleep round him
var in_water := false
var head_under := false
var in_fight := false
var danger := 0.0                     # 0..1 what hunts near him, fight or no fight
var peril := 0.0                      # 0..1 how bad the fight is: how many are on him, how badly he is hurt, what leads them
var siege := false
var hearth := false                   # a fire near him
var talking := false                  # a talk is open: its words come first
var fires: Array[Vector3] = []        # the start valley's hearths, forges and campfires (all: the layer picks)
var falls: Array[Dictionary] = []      # the waterfalls round him (FallsNear: foot, across, height, flow, hill), read once a second
var paused := false
# What the music asks for (cloud AU, lane music; read once a second by _read_occasion):
var people := ""                      # whose settlement it is: the culture's id
var road_m := 99.0                    # metres to the road's edge, 0 on it
var holy := 0.0                       # 1 beside a shrine or in a chapel .. 0
var down := false                     # he lies on the ground
var vault := false                    # in the Sunken Vault
var sitting := ""                     # "council" or "court" while he sits in it
var news := ""                        # the newest notice told to him ("event.Death"), and its number
var news_seq := -1

var _dirs: Array[Vector3] = []
var _free: PackedFloat32Array = []
var _ray := 0
var _was := Vector3.INF
var _occasion_in := 0.0
var _room_id := ""                    # the room `room` was read for


func _init(p_slot := 0) -> void:
	slot = p_slot
	for k in 3:                                       # up, and two slanted, count as roof
		_dirs.append([Vector3.UP, Vector3(0.45, 0.9, 0.1).normalized(), Vector3(-0.4, 0.9, -0.25).normalized()][k])
	for k in 8:
		_dirs.append(Vector3(cos(TAU * k / 8.0), 0.12, sin(TAU * k / 8.0)).normalized())
	_free.resize(_dirs.size())
	_free.fill(RAY_M)


static func _yes(v: Variant) -> bool:            # bool(null) is an error in GDScript
	return v is bool and bool(v)


static func night_of(h: float) -> float:
	var x := DayLight.sun_hour(h)
	if x < 12.0:
		return 1.0 - smoothstep(4.5, 6.5, x)
	return smoothstep(19.0, 21.5, x)


## Reads the live valley (LivingValley, duck typed). `dt` is the time since the last call. Looks up, never makes.
func read(lv: Node, dt: float) -> void:
	var actor := lv.get(&"player_actor") as Node3D
	if actor == null or not is_instance_valid(actor) or not actor.is_inside_tree():
		return
	pos = actor.global_position
	speed = Vector2(pos.x - _was.x, pos.z - _was.z).length() / maxf(dt, 0.001) if _was.is_finite() else 0.0
	if speed > 40.0:                                  # set down elsewhere, not walked: every ray is stale
		speed = 0.0
		_free.fill(RAY_M)
		for k in _dirs.size():
			_cast(actor)
	_was = pos
	paused = lv.is_inside_tree() and lv.get_tree().paused
	in_water = _yes(actor.get(&"in_water"))
	var hud: Variant = lv.get(&"hud_orchestrator")
	talking = hud is Object and is_instance_valid(hud) and bool((hud as Object).call(&"is_dialogue_open"))
	var below := _yes(lv.get(&"_in_dungeon"))
	_read_time_and_sky(lv, below)
	for k in 3:
		_cast(actor)
	_measure()
	_read_place(lv, below)
	_read_danger(lv, below)
	down = actor.has_method(&"is_down") and actor.call(&"is_down") == true
	_occasion_in -= dt
	if _occasion_in <= 0.0:
		_occasion_in = 1.0
		falls = [] as Array[Dictionary] if below else FallsNear.read(lv, pos)
		_read_occasion(lv, below)


func _read_time_and_sky(lv: Node, below: bool) -> void:
	var ai: Variant = lv.get(&"ai_director")
	if ai is Object and is_instance_valid(ai) and (ai as Object).get(&"clock") != null:
		var clk := (ai as Object).get(&"clock") as ValleyClock
		hour = fposmod(clk.hour_f(), 24.0)
		day = clk.day()
		market_day = clk.is_market_day()
	night = night_of(hour)
	var world := lv.get(&"world") as Object
	var region: Object = world.get(&"region") if world != null else null
	biome = String(world.get(&"biome_id")) if world != null else biome
	if below:
		biome = "underdeep"
	elif region != null:
		var look: Object = region.get(&"look")
		if look != null:
			biome = String(look.call(&"biome_at", pos))
		if region.get(&"design") != null:
			woods = float((region.get(&"design") as Object).call(&"woods", pos.x, pos.z))
	var ws := lv.get(&"weather_sim") as WeatherClimateSim
	if ws == null:
		return
	season = ws.season.to_lower()
	weather = "clear" if below else ws.weather_state
	rain = 0.0 if below else clampf(ws.precipitation_bps / 10000.0, 0.0, 1.0)
	wind = 0.0 if below else clampf(ws.wind_speed_dkts / 350.0, 0.0, 1.0)
	lightning = 0.0 if below else clampf(ws.lightning_risk_bps / 10000.0, 0.0, 1.0)
	temp_c = ws.ambient_temp_dc / 10.0
	lies = &"" if below else WeatherActs.lies(ws)


## One ray against the world's bodies (layer 1): the way that is free in that direction.
func _cast(actor: Node3D) -> void:
	_ray = (_ray + 1) % _dirs.size()
	var space := actor.get_world_3d().direct_space_state
	if space == null:
		return
	var from := pos + Vector3.UP * 1.5
	var q := PhysicsRayQueryParameters3D.create(from, from + _dirs[_ray] * RAY_M, 1)
	if actor is CollisionObject3D:
		q.exclude = [(actor as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	_free[_ray] = from.distance_to(hit["position"]) if not hit.is_empty() and not _is_crown(hit["collider"]) else RAY_M


static func _is_crown(body: Variant) -> bool:
	return body is Node and ((body as Node).has_meta(NO_ROOM) or String((body as Node).name).begins_with(CROWNS))


func _measure() -> void:
	var up := 0.0
	var round_ := 0.0
	var sum := 0.0
	for k in _dirs.size():
		var closed := 1.0 if _free[k] < RAY_M - 0.05 else 0.0
		if k < 3:
			up += closed / 3.0
		else:
			round_ += closed / 8.0
		sum += _free[k]
	roof = up
	walls = round_
	room_m = sum / _dirs.size()


func _read_place(lv: Node, below: bool) -> void:
	dungeon_kind = ""
	dungeon_level = 0
	var was_in := room
	room = []
	town = ""
	town_near = 0.0
	town_people = 0
	mouth = 0.0
	hearth = _yes(lv.get(&"_last_near_hearth"))
	fires.clear()
	var w := lv.get(&"world") as Object
	if w != null and not below and w.has_method(&"barrow_mouth_m"):
		mouth = 1.0 - smoothstep(1.5, 9.0, float(w.call(&"barrow_mouth_m", pos)))
	if w != null and not below:
		for from: StringName in [&"fire_sources", &"campfires"]:
			var list: Variant = w.get(from)
			if list is Array:
				for at: Variant in (list as Array):
					if at is Vector3 and (at as Vector3).distance_to(pos) < NEAR_FIRE_M and not fires.has(at):
						fires.append(at)
		var land: Variant = w.get(&"landscape")
		if land is ValleyLandscapeBuilder and is_instance_valid(land) and (land as ValleyLandscapeBuilder).in_tavern(pos):
			fires.assign([(land as ValleyLandscapeBuilder).tavern_entry["fire"]])      # in the Flagon's hall: its own hearth, and none that burns behind its walls
	if below:
		place = DUNGEON
		dungeon_kind = "barrow"
		var slot_here := int(lv.call(&"site_dungeon_slot_here"))
		dungeon_site = slot_here
		if slot_here >= 0:
			var st: Dictionary = ((lv.get(&"world") as Object).get(&"site_dungeons") as Object).call(&"state", slot_here)
			dungeon_kind = String((st.get("built", {}) as Dictionary).get("kind", "barrow"))
			dungeon_level = int(st.get("level", 0))
			_read_room((lv.get(&"world") as Object).get(&"site_dungeons") as Object, slot_here, st, was_in)
		return
	_read_town(lv)
	place = INSIDE if roof > 0.6 and walls > 0.7 else (TOWN if town_near > 0.75 else OPEN)


## Which room of the site it is: the site's own answer (room_at, of its own rooms). A site that has none says nothing here.
func _read_room(sites: Object, slot_here: int, st: Dictionary, was_in: Array[String]) -> void:
	if sites == null or not sites.has_method(&"room_at"):
		return
	var id := String(sites.call(&"room_at", slot_here, pos))
	if id == "":
		return
	var key := "%s|%d|%s" % [String(st.get("site_id", "")), dungeon_level, id]
	if key == _room_id and not was_in.is_empty():
		room = was_in
		return
	_room_id = key
	room = room_names(st.get("plan", {}), dungeon_level, id)


## What a room is known by: the name its author gave it ("the king's hall": the_kings_hall), the things laid in it (SiteShapes:
## "ashring", "ship") and what the planner put there (`features`: "pool").
static func room_names(plan: Dictionary, level: int, id: String) -> Array[String]:
	var out: Array[String] = []
	var levels: Array = plan.get("levels", [])
	if level < 0 or level >= levels.size():
		return out
	var rm: Dictionary = ((levels[level] as Dictionary).get("rooms", {}) as Dictionary).get(id, {})
	var label := SitePreset.room_word(plan, String(rm.get("name", "")))
	if label != "":
		out.append(name_id(label))
	for q: Variant in rm.get("shapes", []):
		var row: Array = q if q is Array else []
		if row.is_empty():
			continue
		var what := String(row[4]) if String(row[0]) == "stair" and row.size() > 4 else String(row[0])      # what stands over a stair is named behind it
		if not out.has(what):
			out.append(what)
	for q: Variant in rm.get("features", []):
		var thing := String((q as Dictionary).get("id", "")) if q is Dictionary else String(q)
		if thing != "" and not out.has(thing):
			out.append(thing)
	return out


static func name_id(label: String) -> String:
	return label.to_lower().replace("'", "").replace(" ", "_")


## Those who sleep within 14 metres on his floor: they lie asleep, or as bones that will stand up (SiteScenes).
static func sleepers_near(foes: DungeonBestiary, at: Vector3) -> float:
	var n := 0
	for rec: Dictionary in foes.occupants:
		var bones := bool(rec.get("dormant", false)) and not bool(rec.get("waking", false)) and not bool(rec.get("bones_broken", false))
		if not bones and not (bool(rec.get("asleep", false)) and bool(rec["alive"]) and not bool(rec["awake"])):
			continue
		var d := foes.to_global((Vector3(rec["cell"]) + foes.local_off) * DungeonBestiary.S) - at
		n += 1 if absf(d.y) < 2.5 and Vector2(d.x, d.z).length() < 14.0 else 0
	return clampf(n / 3.0, 0.0, 1.0)


func _read_town(lv: Node) -> void:
	var world := lv.get(&"world") as Object
	var anchors: Dictionary = world.get(&"anchors") if world != null and world.get(&"anchors") is Dictionary else {}
	if anchors.has("green_centre"):                   # the start village
		var c: Vector3 = world.call(&"world_pos", Vector3(anchors["green_centre"]))
		_hear_town("home", Vector2(c.x, c.z), 55.0, 48)
	var crowd := SettlementTalk.crowd_of(lv)
	if crowd == null:
		return
	for tw: SettlementCrowd.Town in crowd.towns:
		if tw.live:
			var at: Vector2 = tw.rec.get("pos", Vector2.INF)
			if at.is_finite():
				_hear_town(String(tw.rec.get("id", tw.idx)), at, float(tw.rec.get("radius", 60.0)), (tw.cast.get("residents", []) as Array).size())


func _hear_town(key: String, at: Vector2, radius: float, people: int) -> void:
	var near := 1.0 - clampf((at.distance_to(Vector2(pos.x, pos.z)) - radius) / TOWN_EDGE_M, 0.0, 1.0)
	if near > town_near:
		town_near = near
		town = key
		town_people = people


func _read_danger(lv: Node, below: bool) -> void:
	var enc := lv.get(&"combat_encounters") as Object
	in_fight = enc != null and is_instance_valid(enc) and bool(enc.call(&"is_player_in_combat", slot))
	var hunts := 0.0
	asleep = 0.0
	var on_him := _on_him(enc, slot) if in_fight else 0.0
	var foes: Variant = null                       # under ground its dwellers, outside the lair he has to do with
	if below:
		foes = lv.call(&"_dungeon_foes") if lv.has_method(&"_dungeon_foes") else null
		if foes is DungeonBestiary and is_instance_valid(foes):
			asleep = sleepers_near(foes as DungeonBestiary, pos)
	else:
		foes = lv.call(&"_wild_foes")
	if foes is Object and is_instance_valid(foes):
		in_fight = in_fight or bool((foes as Object).call(&"is_player_in_combat", slot))
		if (foes as Object).has_method(&"nearest_m"):
			hunts = 0.7 * (1.0 - smoothstep(12.0, HUNTED_M, float((foes as Object).call(&"nearest_m", pos))))
		on_him += _on_him(foes, slot) if in_fight else 0.0
	_weigh_fight(on_him, lv.get(&"player_actor"))
	var sg := lv.get_node_or_null(^"ValleySiege")
	siege = sg != null and bool(sg.call(&"is_besieged"))
	danger = 1.0 if in_fight else maxf(danger - 0.02, hunts)      # it takes a while till the birds sing again


## How many have to do with him: those of the encounters, or a place's dwellers. A boss counts as three.
static func _on_him(foes: Variant, for_slot: int) -> float:
	var n := 0.0
	if not (foes is Object) or not is_instance_valid(foes):
		return n
	if foes is DungeonBestiary:
		for rec: Dictionary in (foes as DungeonBestiary).occupants:
			if bool(rec["alive"]) and bool(rec["awake"]) and (rec["ai"] as MonsterAI).target_slot == for_slot:
				n += 3.0 if rec.has("db_boss") else 1.0
	elif foes is ValleyCombatEncounters:
		for list: Array in [(foes as ValleyCombatEncounters)._fighters, (foes as ValleyCombatEncounters)._wolves]:
			for rec: Dictionary in list:
				if bool(rec["alive"]) and (bool(rec.get("aggro", false)) or bool(rec.get("spar_active", false))) and int(rec.get("target_slot", -1)) in [-1, for_slot]:
					n += 1.0
	return n


## One is a scuffle, three are bad, five are worse; half his blood gone makes any of them worse. It rises at once and falls
## slowly, so that a foe who drops takes nothing out of the music in that bar.
static func peril_of(on_him: float, hurt: float) -> float:
	return clampf(0.2 * on_him + 0.8 * maxf(0.0, hurt - 0.35), 0.0, 1.0) if on_him > 0.0 else 0.0


func _weigh_fight(on_him: float, hero: Variant) -> void:
	var a := hero as RigActor if hero is RigActor and is_instance_valid(hero) else null
	var hurt := 1.0 - clampf(a.hp / maxf(a.max_hp, 1.0), 0.0, 1.0) if a != null else 0.0
	var to := peril_of(maxf(on_him, 1.0), hurt) if in_fight else 0.0
	peril = to if to > peril else maxf(to, peril - 0.02)


## Whose place it is, the road, the holy places, what he sits in and what was told him last. Looks up, never makes.
func _read_occasion(lv: Node, below: bool) -> void:
	var world := lv.get(&"world") as Object
	var region: Object = world.get(&"region") if world != null else null
	var design: Object = region.get(&"design") if region != null else null
	if design == null and world != null:              # the valley without its country round it
		design = world.get(&"landscape") as Object
	road_m = 99.0
	if design != null and not below and design.has_method(&"_query_road_info"):
		road_m = maxf(0.0, (design.call(&"_query_road_info", pos.x, pos.z) as Vector2).x)
	holy = 0.0
	if world != null and not below and world.get(&"shrines") is Array:
		for at: Variant in (world.get(&"shrines") as Array):
			if at is Vector3:
				holy = maxf(holy, 1.0 - clampf((pos.distance_to(at as Vector3) - 6.0) / 8.0, 0.0, 1.0))
	var session := lv.get(&"session") as Object
	people = ""
	if town == "home" and session != null and session.has_method(&"settlement_culture"):
		people = String(session.call(&"settlement_culture", int(session.get(&"active_settlement_id"))))
	elif town != "":
		var crowd := SettlementTalk.crowd_of(lv)
		if crowd != null:
			for tw: SettlementCrowd.Town in crowd.towns:
				if tw.live and String(tw.rec.get("id", tw.idx)) == town:
					people = String(tw.rec.get("culture", "hearthfolk"))
	sitting = ""
	if lv.has_meta(ValleyLife.META):
		var hall := (lv.get_meta(ValleyLife.META) as ValleyLife).provider("factions")
		if hall != null and hall.call(&"is_card_open") == true:
			sitting = "council"
	var court := lv.get_node_or_null(^"ValleyCourt")
	if court != null and court.call(&"is_card_open") == true:
		sitting = "court"
	var feed: Object = session.get(&"notice_feed") as Object if session != null else null
	if feed != null:
		var last: Dictionary = feed.call(&"newest", slot)
		news = String(last.get("entry_key", ""))
		news_seq = int(last.get("seq", -1))


## What it was read as, for the gauge and the tests.
func row() -> Dictionary:
	return {"slot": slot, "pos": [snappedf(pos.x, 0.1), snappedf(pos.y, 0.1), snappedf(pos.z, 0.1)], "place": String(place), "biome": biome, "hour": snappedf(hour, 0.01),
		"season": season, "weather": weather, "rain": snappedf(rain, 0.01), "wind": snappedf(wind, 0.01), "roof": snappedf(roof, 0.01), "walls": snappedf(walls, 0.01),
		"room_m": snappedf(room_m, 0.1), "mouth": snappedf(mouth, 0.01), "town": town, "town_near": snappedf(town_near, 0.01), "dungeon": dungeon_kind, "room": room, "asleep": snappedf(asleep, 0.01), "fight": in_fight, "danger": snappedf(danger, 0.01), "peril": snappedf(peril, 0.01), "siege": siege}
