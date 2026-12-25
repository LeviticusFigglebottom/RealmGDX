class_name ValleyRoadTravel
extends Node
## W travel (docs/cloud/w/reach/travel.md): fast travel, the road's encounters, news on arrival, the counting house
## and the ferry, in the walked valley (region off, the default; region on the hamlets outside the open country are
## refused as ValleyPillarHub/LivingValley refuse them).
##   Trip     the wayfarers' waystone's card (ValleyPillarHub) lists the valley's other places with distance, hours
##            and road risk (ValleySession.plan_settlement_travel). Choosing one runs the living clock on by the
##            trip's hours (LivingClock.advance_minutes: day jobs, banks, estates, prices), sends `travel_settlement`
##            over the CommandBus for the slot (the session's encounter roll on STREAM_TRV_ENCOUNTER, the journal,
##            the arrival digest), builds the destination's ground (LivingValley._travel_to_hamlet) and sets the body
##            down by the destination's wayfarers' stone, the road in.
##   Road     a rolled encounter stands on that road, a few metres out: men demanding a toll (two real fighters
##            through ValleyCombatEncounters: pay, fight, or run), a caravan (escort for a fee and standing, or raid
##            for loot, a bounty and a Chronicle raid deed that its destination's market feels), the road watch (pay
##            your fines or refuse), pilgrims (alms, news of other markets), a broken cart (help, or pick it over).
##   Country  a trip ends at the town it was for, so there are trips only while the wide country is built round Belorgard
##            (ValleyWorld.region). Without it another town would be Belorgard's own square under another name: the
##            waystone, the map, the ledger's atlas and the ferry then say the roads are shut (`roads_shut`). Each town
##            of the country has a road post where its road comes in, with the same card, for the way on or back.
##   News     a card on arrival: hours on the road and the date, the arrival digest (NoticeFeed), how the market
##            here compares with the one left, and what happened on the road.
##   Bank     the counting house's table in the market (ValleyTravelPlaces): deposit, withdraw, a letter of credit
##            drawn on the deposit, cashing a letter at any branch, a loan and its repayment (bank_* over the
##            CommandBus, M8EconomySiege). A loan that runs past its day posts a bounty (M8) and a fine on the
##            slot's name in ValleySurfaces (the watch then wants it).
##   Ferry    the landing by the fishing jetty: the crossing to the lakeland hamlet and back, a fare, shorter than
##            the road and no road encounter; tied up at night and in storms.
## Saves: the trip's mode, fare and the road's outcome ride in the TRVL travel history (ValleySession); the bank in
## the hub's M8 chunk. An encounter left standing when the game is saved is not restored (it is the road's moment).
## Per player slot (the host's local slot drives the cards; every state is keyed by slot); no singletons; RealmRng
## counter draws only; words from data/travel/road_travel_live.json.

const ScreenWords := preload("res://ui/kit/screen_words.gd")
const _PlayerWords := preload("res://ui/kit/player_words.gd")
const NODE_NAME := "ValleyRoadTravel"
const DATA_PATH := "travel/road_travel_live.json"
const TRIP_PREFIX := "trip_"
const TRAVEL_WAYSTONE := "admiralty_wayfarer_post"
const TICK_S := 0.25
const STREAM_KEY_ROAD := 0x5452564C   # key namespace for this file's draws on STREAM_TRV_ENCOUNTER
const ENCOUNTER_KINDS: Array[String] = ["road_bandits", "caravan_merchant", "patrol_watch", "pilgrim_news", "broken_wagon"]


static var _cfg: Dictionary = {}

var host: Node = null
## slot -> {kind, stage ("open" | "fight" | "done"), to_id, to_name, from_name, pos: Vector3, fighters: Array[String],
##          caravan: Dictionary, toll, outcome, lines: Array[String], news: Dictionary, node}
var pending: Dictionary = {}
var last_trip: Dictionary = {}
var last_outcome: Dictionary = {}
var last_card: Dictionary = {}
var _card: InteractionCardPresenter = null
var _card_kind := ""          # "bank" | "ferry" | "road" | "news"
var _card_slot := 0
var _accum := 0.0
var _debts_seen: Dictionary = {}   # slot -> debt situations already posted as fines
var _posts_world: ValleyWorld = null
var _post_nodes: Dictionary = {}   # hamlet idx -> MeshInstance3D
## Tests and developer tools only: trips with the country off, as before QA audit 2 (the valley built anew as the
## other hamlet). No player's way sets it.
var rebuild_trips := false


static func live_cfg() -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"words": {}}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd live_cfg:69")
	return _cfg


static func cfg(section: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return (live_cfg().get(section, {}) as Dictionary)


static func word(key: String, args: Dictionary = {}) -> String:
	var zzt := Time.get_ticks_usec()
	return VoiceWords.fill(String((live_cfg().get("words", {}) as Dictionary).get(key, key)), args)


static func find(p_host: Node) -> ValleyRoadTravel:
	var zzt := Time.get_ticks_usec()
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd find:82")
	return n as ValleyRoadTravel


## The node under `p_host` (a LivingValley), created on first use.
static func of(p_host: Node) -> ValleyRoadTravel:
	var zzt := Time.get_ticks_usec()
	var n := find(p_host)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd of:88")
	if n != null:
		return n
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd of:90")
	var rt := ValleyRoadTravel.new()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd of:91")
	rt.name = NODE_NAME
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd of:92")
	rt.host = p_host
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd of:93")
	p_host.add_child(rt)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd of:94")
	rt._hook_session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd of:95")
	return rt


## Why nobody can travel to another town now, in the world's words ("" when the roads are open).
func roads_shut() -> String:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd roads_shut:101")
	return word("roads_shut") if w != null and w.region == null and not rebuild_trips else ""


## A trip asked for by the settlement's id (the map, the ledger's atlas): the same road as the waystone's. Deferred, as
## perform_trip is: the button that asked is still up.
func trip_to(slot: int, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var shut := roads_shut()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd trip_to:108")
	if shut != "":
		return {"ok": false, "error": shut}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd trip_to:110")
	if host != null and bool(host.get(&"_in_dungeon")):
		return {"ok": false, "error": word("map_from_below")}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd trip_to:112")
	var idx := int(host.call(&"hamlet_index_for", sid)) if host != null else -1
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd trip_to:113")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd trip_to:114")
	if idx < 0 or (w != null and w.region != null and not w.hamlet_in_country(idx)):
		return {"ok": false, "error": word("no_road_there")}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd trip_to:116")
	if _busy(slot):
		return {"ok": false, "error": word("trip_busy")}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd trip_to:118")
	call_deferred(&"travel", slot, idx, "road")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd trip_to:119")
	return {"ok": true, "deferred": true}


## The session's own pages (the ledger's atlas) ask the walked world about the roads through these.
func _hook_session() -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _hook_session:125")
	if s != null:
		s.road_gate = roads_shut
		s.road_trip = trip_to


static func is_trip_choice(choice_id: String) -> bool:
	var zzt := Time.get_ticks_usec()
	return choice_id.begins_with(TRIP_PREFIX)


func _exit_tree() -> void:
	var zzt := Time.get_ticks_usec()
	for sk: Variant in pending.keys():
		_clear_party(int(sk))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _exit_tree:137")
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


# ------------------------------------------------------------------ host helpers

func _session() -> ValleySession:
	var zzt := Time.get_ticks_usec()
	var s: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _session:145")
	return s as ValleySession if s is ValleySession else null


func _world() -> ValleyWorld:
	var zzt := Time.get_ticks_usec()
	var w: Variant = host.get(&"world") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _world:150")
	return w as ValleyWorld if w is ValleyWorld and is_instance_valid(w) else null


func local_slot() -> int:
	var zzt := Time.get_ticks_usec()
	return int(host.get(&"local_slot")) if host != null else 0


func _player_pos() -> Variant:
	var zzt := Time.get_ticks_usec()
	var a: Variant = host.get(&"player_actor") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _player_pos:159")
	return (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else null


func _enc() -> ValleyCombatEncounters:
	var zzt := Time.get_ticks_usec()
	var e: Variant = host.get(&"combat_encounters") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _enc:164")
	return e as ValleyCombatEncounters if e is ValleyCombatEncounters and is_instance_valid(e) else null


func _here(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _here:169")
	return int(s.slot_locations.get(slot, s.active_settlement_id)) if s != null else 0


func purse_of(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd purse_of:174")
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd purse_of:176")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd purse_of:178")
	return s.surfaces.coin_of(slot)


func _purse_move(slot: int, delta: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _purse_move:183")
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _purse_move:185")
	if delta < 0 and purse_of(slot) < -delta:
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _purse_move:187")
	s.surfaces.credit_coin(slot, delta)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _purse_move:188")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _purse_move:190")
	return true


func _pay(slot: int, to: StringName, amount: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay:195")
	if amount <= 0:
		return true
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay:197")
	if s == null or purse_of(slot) < amount:
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay:199")
	var err := s.surfaces.submit(slot, &"pay", {"to": to, "amount": amount})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay:200")
	if err != "":
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay:202")
	s.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay:203")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay:205")
	return true


func _wound(slot: int, hp: int) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _wound:210")
	if s == null or hp <= 0 or not s.surfaces.has_player(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _wound:212")
	var cur := int(s.surfaces.player_state(slot).get("hp", 100))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _wound:213")
	s.surfaces.set_hp(slot, maxi(1, cur - hp))


func _fine(slot: int, jurisdiction: String, amount: int, reason: String) -> bool:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _fine:218")
	if s == null or amount <= 0 or not s.surfaces.has_player(slot):
		return false
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _fine:220")
	var err := s.surfaces.submit(slot, &"issue_fine", {"jurisdiction": jurisdiction, "amount": mini(amount, ValleySurfaces.MAX_FINE), "reason": reason})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _fine:221")
	s.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _fine:222")
	return err == ""


func _journal(slot: int, title: String, body: String) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _journal:227")
	if s == null or not s.surfaces.has_player(slot):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _journal:229")
	s.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": title, "body": body})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _journal:230")
	s.surfaces.flush()


func _toast(line: String) -> void:
	var zzt := Time.get_ticks_usec()
	var h: Variant = host.get(&"hud") if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _toast:235")
	if line != "" and h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


func _faction_deed(slot: int, deed: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var eco := ValleyEconomyBinding.of(host)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _faction_deed:241")
	return eco.caravans._faction_deed(slot, deed) if eco != null and eco.caravans != null else {}


# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	var zzt := Time.get_ticks_usec()
	_accum += dt
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _process:248")
	if _accum < TICK_S:
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _process:250")
	_accum = 0.0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _process:251")
	tick()


## The 0.25 s step: places on the current ground, the road's fights, loans gone to default.
func tick() -> void:
	var zzt := Time.get_ticks_usec()
	if host == null or not bool(host.get(&"_ready_done")):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd tick:258")
	_hook_session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd tick:259")
	ensure_places()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd tick:260")
	_tick_posts()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd tick:261")
	var slot := local_slot()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd tick:262")
	_tick_fight(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd tick:263")
	check_defaults(slot)


func ensure_places() -> ValleyTravelPlaces:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ensure_places:268")
	if w == null or w.landscape == null or not ThemeTown.runs("road_travel"):      # B5: the default town's counting house and ferry
		return null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ensure_places:270")
	var tp := ValleyTravelPlaces.ensure(host)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ensure_places:271")
	if not tp.is_built_for(w):
		tp.build(w)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ensure_places:273")
	return tp


# ------------------------------------------------------------------ the interact rule

## InteractPick candidates: the counting house, the ferry landing, and the slot's party on the road.
func interact_candidates(pos: Vector3) -> Array:
	var zzt := Time.get_ticks_usec()
	var out: Array = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact_candidates:281")
	var tp := ensure_places()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact_candidates:282")
	if tp != null:
		var near := tp.nearest(pos)
		if not near.is_empty():
			var key := "bank_prompt" if String(near["mech"]) == "counting_house" else "ferry_prompt"
			out.append({"id": "travel:" + String(near["id"]), "kind": "w_travel", "ref": String(near["mech"]),
				"pos": Vector3((near["use"] as Vector3).x, pos.y, (near["use"] as Vector3).z), "reach": ValleyTravelPlaces.INTERACT_RADIUS_M,
				"fixed": true, "prompt": "[@interact] " + word(key)})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact_candidates:289")
	var post := town_post(_post_near(pos))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact_candidates:290")
	if not post.is_empty():
		out.append({"id": "travel:post:%d" % int(post["idx"]), "kind": "w_travel", "ref": "road_post",
			"pos": Vector3((post["pos"] as Vector3).x, pos.y, (post["pos"] as Vector3).z), "reach": ValleyTravelPlaces.INTERACT_RADIUS_M,
			"fixed": true, "prompt": "[@interact] " + word("post_prompt")})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact_candidates:294")
	var p: Dictionary = pending.get(local_slot(), {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact_candidates:295")
	if not p.is_empty() and String(p.get("stage", "")) == "open":
		var at: Vector3 = p["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= float(cfg("trip").get("party_reach_m", 5.0)):
			out.append({"id": "travel:road", "kind": "w_travel", "ref": "road", "pos": Vector3(at.x, pos.y, at.z),
				"reach": float(cfg("trip").get("party_reach_m", 5.0)), "fixed": false,
				"prompt": "[@interact] " + word("party_prompt_" + String(p["kind"]))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact_candidates:301")
	return out


## Uses a candidate from interact_candidates. True when a card opened.
func interact(t: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	var slot := local_slot()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact:307")
	match String(t.get("ref", "")):
		"counting_house":
			return bool(open_bank(slot).get("ok", false))
		"ferry_landing":
			return bool(open_ferry(slot).get("ok", false))
		"road_post":
			return bool(open_post(slot).get("ok", false))
		"road":
			return bool(open_road(slot).get("ok", false))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd interact:316")
	return false


# ------------------------------------------------------------------ the towns' road posts (the country on)

const POST_ASIDE_M := 3.0      # from the middle of the road the traveller arrives on
const POST_DRAW_M := 220.0
const POST_PROP := "waystone_wayfarer"


## The road post of the country's town `idx`: {idx, pos (its foot), use (where it is read from), yaw}; {} for Belorgard
## (its wayfarers' waystone is the post) and with the country off.
func town_post(idx: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd town_post:330")
	if w == null or w.region == null or idx < 0 or idx == w.built_hamlet_idx or not w.hamlet_in_country(idx):
		return {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd town_post:332")
	var use := w.hamlet_arrival(idx)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd town_post:333")
	var c: Vector2 = RegionPlaces.by_idx(w.hamlet_places, idx)["pos"]
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd town_post:334")
	var out_dir := Vector3(use.x - c.x, 0.0, use.z - c.y).normalized()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd town_post:335")
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd town_post:336")
	for sgn: float in [1.0, -1.0]:                # the dry side of the road
		var at := use + side * sgn * POST_ASIDE_M
		at.y = w.ground_y_at(at.x, at.z)
		if w.query_water_y(at) < at.y + 0.1 or sgn < 0.0:
			return {"idx": idx, "pos": at, "use": at - side * sgn * 1.4, "yaw": atan2(-side.x * sgn, -side.z * sgn)}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd town_post:341")
	return {}


func _post_near(pos: Vector3) -> int:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _post_near:346")
	return w.hamlet_index_at(pos) if w != null and w.region != null else -1


## The stone itself, drawn only near the player (the same stone as Belorgard's wayfarers' waystone).
func _tick_posts() -> void:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:352")
	if w != _posts_world:
		for n: Variant in _post_nodes.values():
			if n is Node and is_instance_valid(n):
				(n as Node).queue_free()
		_post_nodes.clear()
		_posts_world = w
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:358")
	var pp: Variant = _player_pos()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:359")
	if w == null or w.region == null or not (pp is Vector3) or DisplayServer.get_name() == "headless":
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:361")
	var idx := _post_near(pp)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:362")
	if _post_nodes.has(idx):
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:364")
	var post := town_post(idx)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:365")
	if post.is_empty() or (post["pos"] as Vector3).distance_to(pp) > POST_DRAW_M:
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:367")
	var me := AiVoxelModels.merged(ValleyGroundedProps.parts_of(POST_PROP))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:368")
	if me == null:
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:370")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:371")
	mi.name = "RoadPost_%d" % idx
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:372")
	mi.mesh = me
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:373")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:374")
	add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:375")
	mi.global_transform = Transform3D(Basis(Vector3.UP, float(post["yaw"])), post["pos"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_posts:376")
	_post_nodes[idx] = mi


func open_post(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var c := waystone_card(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_post:381")
	var choices: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_post:382")
	choices.append_array(c["choices"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_post:383")
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_post:384")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_post:385")
	_present("post", slot, {"title": word("post_title", {"place": s.settlement_name(_here(slot))}), "subtitle": "", "body": word("post_body"),
		"facts": c["facts"], "choices": choices, "realm_material": "forge_iron"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_post:387")
	return {"ok": true}


# ------------------------------------------------------------------ the card

func _present(kind: String, slot: int, spec: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RoadTravelCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present:399")
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present:400")
	_card_kind = kind
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present:401")
	_card_slot = slot
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present:402")
	last_card = spec.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present:403")
	last_card["kind"] = kind
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present:404")
	var res := _card.present(spec)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present:405")
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present:407")
	return res


func is_card_open() -> bool:
	var zzt := Time.get_ticks_usec()
	return _card != null and is_instance_valid(_card) and _card.is_open()


func close_card() -> void:
	var zzt := Time.get_ticks_usec()
	if is_card_open():
		_card.dismiss()


func _on_dismissed() -> void:
	var zzt := Time.get_ticks_usec()
	_card_kind = ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _on_dismissed:421")
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_choice(choice_id: String) -> void:
	var zzt := Time.get_ticks_usec()
	var slot := _card_slot
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _on_choice:427")
	match _card_kind:
		"bank":
			if choice_id == "leave":
				close_card()
				return
			var r := bank_act(slot, choice_id)
			_present_bank(slot, {"title": word("bank_done") if bool(r.get("ok", false)) else "", "text": String(r.get("text", ""))})
		"ferry":
			if choice_id == "ferry_cross":
				close_card()
				call_deferred(&"ferry_cross", slot)
			else:
				close_card()
		"road":
			road_act(slot, choice_id)
		"post":
			close_card()
			if is_trip_choice(choice_id):
				perform_trip(choice_id, slot)
		_:
			close_card()


# ------------------------------------------------------------------ the trip (the wayfarers' waystone)

## The places a trip can go from here, as {idx, settlement_id, name, plan}.
func destinations(slot: int) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd destinations:455")
	var out: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd destinations:456")
	if s == null or s.valley_map == null:
		return out
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd destinations:458")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd destinations:459")
	var hams: Array = s.valley_map.hamlets
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd destinations:460")
	for i in hams.size():
		var h: Dictionary = hams[i]
		var sid := int(h.get("settlement_id", 0))
		if sid == 0 or sid == _here(slot):
			continue
		if w != null and w.region != null and not w.hamlet_in_country(i):
			continue
		var plan := s.plan_settlement_travel(slot, sid, "trot")
		if String(plan.get("pass", "")) == "shut":
			plan["guide"] = s.plan_settlement_travel(slot, sid, "trot", "guide")
		out.append({"idx": i, "settlement_id": sid, "name": String(h.get("name", s.settlement_name(sid))), "plan": plan})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd destinations:471")
	if hams.any(func(h2: Dictionary) -> bool: return String(h2.get("part", "")) == "city"):      # a wide country has a dozen: the nearest first
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var da := float((a["plan"] as Dictionary).get("distance_km", 0.0))
			var db := float((b["plan"] as Dictionary).get("distance_km", 0.0))
			return da < db if da != db else int(a["idx"]) < int(b["idx"]))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd destinations:476")
	return out


## The wayfarers' waystone's travel lines for the slot: {facts, choices} (ValleyPillarHub merges them in).
func waystone_card(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var facts: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:482")
	var choices: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:483")
	var shut := roads_shut()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:484")
	if shut != "":
		facts.append({"k": word("trip_fact_k"), "v": shut})
		return {"facts": facts, "choices": choices}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:487")
	var dests := destinations(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:488")
	facts.append({"k": word("trip_fact_k"), "v": word("trip_fact_v", {"count": dests.size()})})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:489")
	var great := great_place(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:490")
	if great != "":
		facts.append({"k": word("great_k"), "v": great})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:492")
	var busy := _busy(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:493")
	for d: Dictionary in dests:
		var plan: Dictionary = d["plan"]
		if String(plan.get("pass", "")) == "shut":
			choices.append_array(_shut_choices(slot, d, busy))
			continue
		if not bool(plan.get("ok", false)):
			continue
		var hrs := float(plan.get("travel_hours", 1.0))
		choices.append({"id": TRIP_PREFIX + str(int(d["idx"])),
			"text": word("trip_offer", {"to": String(d["name"]), "km": snappedf(float(plan.get("distance_km", 0.0)), 0.1), "hours": snappedf(hrs, 0.5)}),
			"hint": word("trip_busy") if busy else word("trip_offer_hint", {"hours": snappedf(hrs, 0.5), "risk": int(round(float(plan.get("encounter_chance", 0.0)) * 100.0))})
				+ String(plan.get("slow_why", ""))
				+ (word("trip_cargo_risk", {"cargo": int(plan.get("cargo_cp", 0))}) if float(plan.get("cargo_danger", 0.0)) >= 0.01 else "")
				+ (arrive_word(hrs, _pace_of(slot, plan)) if not busy else "")
				+ price_word(slot, int(d["settlement_id"])),
			"enabled": not busy})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd waystone_card:509")
	return {"facts": facts, "choices": choices}


# ------------------------------------------------------------------ cloud WE: the weather on the way

const GUIDE_SUFFIX := "_guide"


## Why the way is longer than it was: " The road is deep in mud: 7 hours, where 5.5 would do in dry weather."
static func slow_words(s: Object, way: Dictionary, hours: float, dry: float, rider: StringName) -> String:
	var zzt := Time.get_ticks_usec()
	var out := ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd slow_words:520")
	if int(way["round"]) != 0:
		out += word("way_round", {"by": String(s.call(&"settlement_name", int(way["round"])))})
	elif way["state"] == &"hard":
		out += word("pass_hard")
	elif way["state"] == &"shut":
		out += word("pass_guided")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd slow_words:526")
	if hours > dry:
		var why := WeatherActs.pace_why(s, rider)
		out += word("way_slow_%s" % (String(why) if why != &"" else "any"), {"hours": snappedf(hours, 0.5), "dry": snappedf(dry, 0.5)})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd slow_words:529")
	return out


## What the map says of the way to `sid` now: {shut: why nobody goes ("" when they do), slow: why it is long}.
func way_said(slot: int, sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd way_said:535")
	if s == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd way_said:537")
	var plan := s.plan_settlement_travel(slot, sid, "trot")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd way_said:538")
	return {"shut": String(plan.get("why", "")), "slow": String(plan.get("slow_why", "")).strip_edges()}


## The two lines of a town behind a shut pass: the way that is shut, with the reason, and the guide's offer.
func _shut_choices(slot: int, d: Dictionary, busy: bool) -> Array[Dictionary]:
	var zzt := Time.get_ticks_usec()
	var g: Dictionary = (d["plan"] as Dictionary).get("guide", {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _shut_choices:544")
	var out: Array[Dictionary] = [{"id": TRIP_PREFIX + str(int(d["idx"])), "text": word("trip_shut_offer", {"to": String(d["name"])}),
		"hint": String((d["plan"] as Dictionary).get("why", "")), "enabled": false}]
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _shut_choices:546")
	if bool(g.get("ok", false)):
		var price := guide_price(g)
		var poor := purse_of(slot) < price
		out.append({"id": TRIP_PREFIX + str(int(d["idx"])) + GUIDE_SUFFIX,
			"text": word("guide_offer", {"to": String(d["name"]), "price": price, "hours": snappedf(float(g["travel_hours"]), 0.5)}),
			"hint": word("trip_busy") if busy else word("guide_poor", {"price": price}) if poor
				else word("guide_hint", {"n": roundi(1.0 / maxf(0.01, _pass_num("guide_lost", 0.15))), "risk": roundi(float(g.get("encounter_chance", 0.0)) * 100.0)}),
			"enabled": not busy and not poor})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _shut_choices:554")
	return out


static func _pass_num(key: String, d: float) -> float:
	var zzt := Time.get_ticks_usec()
	return float((WeatherActs.rules().get("pass", {}) as Dictionary).get(key, d))


static func guide_price(plan: Dictionary) -> int:
	var zzt := Time.get_ticks_usec()
	return roundi(_pass_num("guide_cp", 40.0) + _pass_num("guide_cp_per_km", 2.0) * float(plan.get("distance_km", 0.0)))


## Whether the guide loses the way in the drifts on the trip begun at `tick` (hours more and a chilled traveller).
static func guide_loses(world_seed: int, slot: int, tick: int) -> bool:
	var zzt := Time.get_ticks_usec()
	return RealmRng.draw_f01(world_seed, STREAM_KEY_ROAD ^ slot, RealmRng.STREAM_TRV_WEATHER, tick, 7) < _pass_num("guide_lost", 0.15)


## What the post says of the greatest place of these parts (the wide country; "" elsewhere): the city and its quarter, or that there is
## none and which place comes nearest to one, carved by whoever rules here (TownWorld.facts' `rule`).
func great_place(slot: int) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd great_place:574")
	if s == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd great_place:576")
	var road := TownWorld.road_facts(s, _here(slot))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd great_place:577")
	if road.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd great_place:579")
	if bool(road["far_here"]):
		return word("great_here" if bool(road["far_real"]) else "great_none_here", {"city": String(road["far_city"])})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd great_place:581")
	var key := "great_city"
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd great_place:582")
	if not bool(road["far_real"]):
		key = "great_none_%s" % String(TownWorld.of_session(s).get("rule", "crown"))
		if not (cfg("words") as Dictionary).has(key):
			key = "great_none_crown"
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd great_place:586")
	return word(key, {"city": String(road["far_city"]), "way": String(road["far_way"])})


## Cloud W (AUDIT_2, trader): the hour a trip of `hours` begun now ends, and whether the stalls are shut then.
func arrive_word(hours: float, pace := 1.0) -> String:
	var zzt := Time.get_ticks_usec()
	var at := posmod(ValleyOrientation.visible_minute(host) + _trip_minutes(hours, pace), 1440)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd arrive_word:592")
	var shut: bool = not ValleyDeedsPresenter.stalls_kept_at(at)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd arrive_word:593")
	return word("trip_arrive_shut" if shut else "trip_arrive", {"clock": "%02d:%02d" % [at / 60, at % 60]})


## The minutes a trip of `hours` takes on the clock (the card's hours, never less than min_minutes).
func _trip_minutes(hours: float, pace := 1.0) -> int:
	var zzt := Time.get_ticks_usec()
	return maxi(int(cfg("trip").get("min_minutes", 30)), roundi(hours * 60.0 / pace))


## Cloud W (AUDIT_2 #3): what the goods carried for sale are worth at the stalls here (market goods only: tools,
## gear and coin are not cargo). Read by ValleySession.plan_settlement_travel for the road's danger.
static func cargo_worth(s: Object, slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var sf: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces if s != null else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_worth:605")
	if sf == null or not sf.has_player(slot):
		return 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_worth:607")
	var total := 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_worth:608")
	for g: Variant in (cfg("cargo_risk").get("goods", []) as Array):
		var gsn := StringName(String(g))
		var n := sf.goods_of(slot, gsn)
		if n > 0:
			total += n * sf.sell_price(gsn)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_worth:613")
	return total


## Cloud W (AUDIT_2 #3): the share of the carried cargo that men on the road take with their toll: good -> units
## (bandits.cargo_share_bp of each cargo good, rounded up).
func cargo_take(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var out := {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take:620")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take:621")
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return out
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take:623")
	var share := int(cfg("bandits").get("cargo_share_bp", 0))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take:624")
	if share <= 0:
		return out
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take:626")
	for g: Variant in (cfg("cargo_risk").get("goods", []) as Array):
		var n := s.surfaces.goods_of(slot, StringName(String(g)))
		if n > 0:
			out[String(g)] = mini(n, int(ceil(float(n) * float(share) / 10000.0)))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take:630")
	return out


static func cargo_take_words(take: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var parts: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take_words:635")
	var ks := take.keys()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take_words:636")
	ks.sort()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take_words:637")
	for g: Variant in ks:
		parts.append("%d %s" % [int(take[g]), ValleySurfaces.display_name(StringName(String(g))).to_lower()])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd cargo_take_words:639")
	return ", ".join(parts)


## Takes the goods out of the pack (the one purse's goods; the ledger follows on reconcile). Returns the words.
func _give_cargo(slot: int, take: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _give_cargo:645")
	if s == null or take.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _give_cargo:647")
	for g: Variant in take:
		s.surfaces.credit_goods(slot, StringName(String(g)), -int(take[g]))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _give_cargo:649")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _give_cargo:651")
	return cargo_take_words(take)


## Audit 1 item 5: a price the trader can learn before the trip. For the good in the pack that sells best there
## (else the good dearest there), what a unit fetches at that town's stalls and here. AUDIT_2 #3 (cloud W): "here" is
## the stall's price now (the market the player stands in, with what he sold or bought today), "there" the board of
## that town with the glut or dearth he left there (ValleyLand.town_mult_bp). "" when neither board is known.
## Then what is worth carrying there: the good that fetches most above what it costs at the stalls here, if any does
## (towns stand at different prices since the Chronicle's no longer all open at their ceiling; NOTE_W_PRICES). In a town of the
## country "here" is that town's own stalls, and only what one of them lays out and still has is worth a word.
func price_word(slot: int, sid: int) -> String:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:663")
	if s == null or s.surfaces == null:
		return ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:665")
	var there := s.price_board(sid)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:666")
	var here := s.price_board(_here(slot))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:667")
	var land: ValleyLand = ValleyLand.of(host) if host != null else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:668")
	var shelf := _shelf(_here(slot))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:669")
	var mid := StringName(shelf.get("market", &""))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:670")
	var home := {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:671")
	for r: Dictionary in (here.get("goods", []) as Array):
		home[String(r["theme_id"])] = r
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:673")
	var best := {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:674")
	var best_d := -1000000
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:675")
	var carried := false
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:676")
	var bring := {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:677")
	var bring_d := 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:678")
	for r: Dictionary in (there.get("goods", []) as Array):
		var g := String(r["theme_id"])
		if not home.has(g):
			continue
		var gsn := StringName(g)
		var has := s.surfaces.goods_of(slot, gsn) > 0
		var here_cp := s.surfaces.sell_price_for(slot, gsn, mid) if ValleySurfaces.BASE_PRICES.has(gsn) else int((home[g] as Dictionary)["shop_sell_cp"])
		var there_cp := int(r["shop_sell_cp"])
		if land != null and ValleySurfaces.BASE_PRICES.has(gsn):
			var bp := land.town_mult_bp(sid, gsn, clampi(int(round(float(r["index_ratio"]) * float(ValleySurfaces.BP))), ValleySurfaces.MIN_PRICE_MULT_BP, ValleySurfaces.MAX_PRICE_MULT_BP))
			there_cp = s.surfaces.sell_price_at(slot, gsn, bp)
			var cost := s.surfaces.buy_price_for(slot, gsn, mid)
			var sold := shelf.is_empty() or ((shelf["goods"] as Dictionary).has(g) and int(s.surfaces.market_of(mid).stock.get(gsn, 0)) > 0)
			if sold and there_cp - cost > bring_d:
				bring_d = there_cp - cost
				bring = {"good": String(r["label"]).to_lower(), "there": there_cp, "cost": cost}
		if carried and not has:
			continue
		var d := there_cp - here_cp
		if (has and not carried) or d > best_d:
			best_d = d
			best = {"good": String(r["label"]).to_lower(), "there": there_cp, "here": here_cp}
			carried = carried or has
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:701")
	if best.is_empty():
		return ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd price_word:703")
	return word("trip_price_word", best) + (word("trip_bring_word", bring) if not bring.is_empty() else "")


var _shelf_was: Array = [-1, 0, {}]      # one card asks for every trip on it: [frame, settlement, what was found]


## What the stalls of the country's town `sid` sell (SettlementServices.shelves_of), {} at Belorgard's.
func _shelf(sid: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var f := Engine.get_process_frames()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _shelf:712")
	if int(_shelf_was[0]) != f or int(_shelf_was[1]) != sid:
		var s := _session()
		_shelf_was = [f, sid, SettlementServices.shelves_of(host, sid, s.chronicle, s) if host != null and SettlementServices.design_of(host) != null else {}]
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _shelf:715")
	return _shelf_was[2]


func _busy(slot: int) -> bool:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = pending.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _busy:720")
	return not p.is_empty() and String(p.get("stage", "")) in ["open", "fight"]


## Runs a waystone card choice "trip_<hamlet index>".
func perform_trip(choice_id: String, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var mode := "guide" if choice_id.ends_with(GUIDE_SUFFIX) else "road"
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd perform_trip:726")
	var idx_s := choice_id.trim_suffix(GUIDE_SUFFIX).substr(TRIP_PREFIX.length())
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd perform_trip:727")
	if not idx_s.is_valid_int():
		return _done({"ok": false, "error": "bad trip choice"})
	# Deferred: the card's button is still emitting, and the trip rebuilds the ground the card stands on.
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd perform_trip:730")
	call_deferred(&"travel", slot, int(idx_s), mode)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd perform_trip:731")
	return {"ok": true, "deferred": true}


## Travels the slot to the valley's hamlet `idx` by `mode` ("road" | "ferry"). See the class notes.
func travel(slot: int, idx: int, mode: String = "road") -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:737")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:738")
	if s == null or w == null:
		return _done({"ok": false, "error": "no session"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:740")
	if roads_shut() != "":
		return _done({"ok": false, "error": roads_shut()})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:742")
	if _busy(slot):
		return _done({"ok": false, "error": word("trip_busy")})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:744")
	var hams: Array = s.valley_map.hamlets
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:745")
	if idx < 0 or idx >= hams.size():
		return _done({"ok": false, "error": "no such place"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:747")
	if w.region != null and not w.hamlet_in_country(idx):
		return _done({"ok": false, "error": word("trip_refused", {"why": ScreenWords.w("valley.road_travel.outside_the_open_country")})})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:749")
	var h: Dictionary = hams[idx]
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:750")
	var sid := int(h["settlement_id"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:751")
	var plan := s.plan_settlement_travel(slot, sid, "trot", mode)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:752")
	if String(plan.get("pass", "")) == "shut":
		return _done({"ok": false, "error": String(plan["why"]), "pass": "shut"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:754")
	if not bool(plan.get("ok", false)):
		return _done({"ok": false, "error": word("trip_refused", {"why": String(plan.get("error", ""))})})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:756")
	var fare := 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:757")
	var hours := float(plan["travel_hours"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:758")
	if mode == "ferry":
		var fs := ferry_status(slot)
		if not bool(fs.get("open", false)):
			return _done({"ok": false, "error": String(fs.get("why", ""))})
		fare = int(fs["fare"])
		hours = float(fs["hours"])
		if not _pay(slot, &"ferry", fare):
			return _done({"ok": false, "error": word("ferry_cant_pay", {"fare": fare})})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:766")
	var lost := false
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:767")
	if mode == "guide" and String(plan["pass"]) == "guide":
		fare = guide_price(plan)
		if not _pay(slot, &"guide", fare):
			return _done({"ok": false, "error": word("guide_poor", {"price": fare})})
		lost = guide_loses(s.world_seed, slot, int(s.chronicle.call(&"get_tick")))
		if lost:
			hours += _pass_num("guide_lost_hours", 6.0)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:774")
	var from_id := int(plan["from_id"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:775")
	var home_board := s.price_board(from_id)
	# cloud SK: athletics on the walked roads (alone on foot, or the pace of a war band you lead).
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:777")
	var pace := _pace_of(slot, plan, mode)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:778")
	var minutes := _trip_minutes(hours, pace)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:779")
	var clk := _advance_clock(minutes)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:780")
	var cmd := s.submit_sim_command(slot, &"travel_settlement", {"to_settlement_id": sid, "gait": "trot", "advance_chronicle": false, "mode": mode})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:781")
	if not bool(cmd.get("ok", false)):
		if fare > 0:
			_purse_move(slot, fare)
		return _done({"ok": false, "error": String(cmd.get("error", "")), "cmd": cmd})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:785")
	var res: Dictionary = cmd.get("result", {})
	# The walked world: the destination's ground, the body set down on the road in.
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:787")
	host.call(&"_travel_to_hamlet", idx, false)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:788")
	var arrive := _arrival_point(idx)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:789")
	var hc := host.get(&"hud_orchestrator") as Object
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:790")
	if hc != null and hc.has_method(&"close_screens"):
		hc.call(&"close_screens")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:792")
	var enc := String(res.get("encounter", "none"))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:793")
	var out := {"ok": true, "mode": mode, "from_id": from_id, "to_id": sid, "to_idx": idx,
		"from_name": String(plan["from_name"]), "to_name": String(plan["to_name"]), "hours": snappedf(hours, 0.5), "minutes": minutes,
		"tick_from": int(clk["from"]), "tick_to": int(clk["to"]), "encounter": enc, "fare_cp": fare,
		"date": date_said(int(clk["to"])), "arrival_notices": (res.get("arrival_notices", []) as Array).duplicate(true)}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:797")
	out["news"] = _news(slot, out, home_board)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:798")
	if lost:
		out["lost"] = true
		s.needs.chill(slot, 60.0)
		(out["news"] as Dictionary)["lead"] = word("guide_lost") + " " + String((out["news"] as Dictionary)["lead"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:802")
	_note_trip(slot, {"mode": mode, "fare_cp": fare, "encounter_outcome": "none" if enc == "none" else "met"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:803")
	host.call(&"save_the_arrival")      # where he stands now: Continue wakes him on this road
	# Cloud Z: the wild director (cloud Y) chose who is met; its kinds map onto the road scenes staged here.
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:805")
	var stage := String(cfg("director_stage").get(enc, enc))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:806")
	if enc != "none" and stage in ENCOUNTER_KINDS:
		out["stage"] = stage
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:808")
	last_trip = out.duplicate(true)   # the trip as the card and the tests read it (with the staged scene, if any; as fb9c58bb)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:809")
	if out.has("stage"):
		_stage(slot, stage, out, arrive)
		open_road(slot)
	else:
		_present_news(slot, out, String(res.get("encounter_text", "")))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd travel:814")
	return _done(out)


## Cloud SK: how much faster than the plan a road trip goes on foot (the athletics tree: "self" alone, "band" when
## leading a war band; 1.0 mounted, by ferry or with no book). The trip's minutes are divided by it.
static func road_pace(book: SkillBook, slot: int, leading_band: bool, mounted: bool, mode: String) -> float:
	var zzt := Time.get_ticks_usec()
	if book == null or mounted or mode != "road":
		return 1.0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_pace:822")
	return book.fx(slot, "athletics.road_mult", "band" if leading_band else "self")


## The pace of `slot`'s trip by `plan` (road_pace): what the card promises and what the trip takes are one number.
func _pace_of(slot: int, plan: Dictionary, mode := "road") -> float:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pace_of:828")
	if s == null:
		return 1.0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pace_of:830")
	var band := s.get_meta(WarBandSave.META) as WarBand if s.has_meta(WarBandSave.META) else null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pace_of:831")
	return road_pace(SkillBook.of(s), slot, band != null and not band.members(slot).is_empty(), bool(plan.get("mounted", false)), mode)


## Runs the living clock on `minutes` (day jobs, banks, estates, prices) and the sky with it, by the one way time is
## passed on purpose (ValleyOrientation.pass_minutes). It counts from the minute the player sees: the Chronicle's own
## tick stands up to an hour behind it and takes whole steps, so a trip counted from there lost up to an hour and a
## half ("3.5 h" took 2 h, AUDIT_2). Returns the visible minutes {from, to}.
func _advance_clock(minutes: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _advance_clock:840")
	var t0 := ValleyOrientation.visible_minute(host)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _advance_clock:841")
	ValleyOrientation.pass_minutes(host, minutes)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _advance_clock:842")
	if not (host.get(&"living_clock") is LivingClock):
		s.advance_world_days(maxi(1, minutes / 1440))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _advance_clock:844")
	if s.has_method(&"flush_p5_day"):
		s.call(&"flush_p5_day")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _advance_clock:846")
	return {"from": t0, "to": t0 + minutes}


## Sets the body down by the wayfarers' stone, the road in (it stands where the road leaves the green). Returns
## {at: where the body stands, out: the road's direction away from the green}.
func _arrival_point(idx: int = -1) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:853")
	var a: Variant = host.get(&"player_actor")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:854")
	if w != null and w.region != null and idx >= 0 and idx != w.built_hamlet_idx and w.hamlet_in_country(idx):
		# The country is one world: LivingValley._travel_to_hamlet has set him down on that town's road, looking in. The
		# wayfarers' stone below is Belorgard's.
		var p := w.hamlet_arrival(idx)
		var c: Vector2 = RegionPlaces.by_idx(w.hamlet_places, idx)["pos"]
		var out_dir := Vector3(p.x - c.x, 0.0, p.z - c.y)
		return {"at": p, "out": out_dir.normalized() if out_dir.length() > 0.5 else Vector3(-1.0, 0.0, 0.0)}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:861")
	var stone: Variant = ValleyWaystoneStones.stone_of(host, TRAVEL_WAYSTONE)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:862")
	var base: Vector3 = stone if stone is Vector3 else (a as Node3D).global_position if a is Node3D else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:863")
	var centre := Vector3(w.player_spawn.x, 0.0, w.player_spawn.z) if w != null else Vector3.ZERO
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:864")
	var away := Vector3(base.x - centre.x, 0.0, base.z - centre.z)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:865")
	away = away.normalized() if away.length() > 0.5 else Vector3(-1.0, 0.0, 0.0)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:866")
	var side := Vector3(-away.z, 0.0, away.x)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:867")
	var at := base + side * float(cfg("trip").get("arrive_back_m", 2.0))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:868")
	if w != null:
		at.y = w.ground_y_at(at.x, at.z) + 0.05
		if a is RigActor and is_instance_valid(a):
			w.teleport_player(a as RigActor, at)
			(a as RigActor).face_yaw = atan2(away.x, away.z)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _arrival_point:873")
	return {"at": at, "out": away}


## The day a trip ends as people say it ("17 Ciderfall, Year 5"): the pause menu's words and the calendar's own months,
## with the day (the Chronicle's own date string has only its year and month).
static func date_said(tick: int) -> String:
	var zzt := Time.get_ticks_usec()
	return _PlayerWords.date_words(ChronicleFormat.format_tick_short(tick))


func _note_trip(slot: int, extra: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _note_trip:884")
	var hist: Array = s.travel_history_by_slot.get(slot, [])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _note_trip:885")
	if hist.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _note_trip:887")
	(hist[hist.size() - 1] as Dictionary).merge(extra, true)


# ------------------------------------------------------------------ news on arrival

func _news(slot: int, trip: Dictionary, home_board: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:894")
	var lead := word("news_water" if String(trip["mode"]) == "ferry" else "news_road",
		{"hours": trip["hours"], "from": String(trip["from_name"]), "date": String(trip["date"])})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:896")
	var heard: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:897")
	for it_v: Variant in (trip.get("arrival_notices", []) as Array):
		if it_v is Dictionary:
			var it: Dictionary = it_v
			var line := String(it.get("text", it.get("title", it.get("headline", ""))))
			if line != "":
				heard.append(_PlayerWords.dated(line))
		if heard.size() >= 4:
			break
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:905")
	if heard.is_empty():
		heard.append(word("news_none", {"to": String(trip["to_name"])}))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:907")
	var prices: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:908")
	var here_board := s.price_board(int(trip["to_id"]))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:909")
	var home: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:910")
	for r: Dictionary in (home_board.get("goods", []) as Array):
		home[String(r["theme_id"])] = r
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:912")
	var dear: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:913")
	var cheap: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:914")
	var dear_d := 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:915")
	var cheap_d := 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:916")
	for r: Dictionary in (here_board.get("goods", []) as Array):
		var hr: Dictionary = home.get(String(r["theme_id"]), {})
		if hr.is_empty():
			continue
		var d := int(r["shop_buy_cp"]) - int(hr["shop_buy_cp"])
		if d > dear_d:
			dear_d = d
			dear = {"good": String(r["label"]), "here": int(r["shop_buy_cp"]), "home": int(hr["shop_buy_cp"])}
		if d < cheap_d:
			cheap_d = d
			cheap = {"good": String(r["label"]), "here": int(r["shop_buy_cp"]), "home": int(hr["shop_buy_cp"])}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:927")
	var from_name := String(trip["from_name"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:928")
	if not dear.is_empty():
		prices.append(word("news_price_dear", {"good": String(dear["good"]).to_lower(), "here": dear["here"], "home": dear["home"], "from": from_name}))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:930")
	if not cheap.is_empty():
		prices.append(word("news_price_cheap", {"good": String(cheap["good"]), "here": cheap["here"], "home": cheap["home"], "from": from_name}))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _news:932")
	return {"lead": lead, "heard": heard, "prices": prices}


func _present_news(slot: int, trip: Dictionary, road_line: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var n: Dictionary = trip.get("news", {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_news:937")
	var facts: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_news:938")
	var town_line := ValleyVillages.arrival_of(host)   # cloud Y: what he sees coming in, and who to ask for
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_news:939")
	if town_line != "":
		facts.append({"k": String(trip["to_name"]), "v": town_line})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_news:941")
	if road_line != "":
		facts.append({"k": word("news_k_road"), "v": road_line})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_news:943")
	facts.append({"k": word("news_k_news"), "v": "\n".join(PackedStringArray(n.get("heard", [])))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_news:944")
	if not (n.get("prices", []) as Array).is_empty():
		facts.append({"k": word("news_k_prices"), "v": "\n".join(PackedStringArray(n.get("prices", [])))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_news:946")
	return _present("news", slot, {
		"title": word("news_title", {"to": String(trip["to_name"])}),
		"subtitle": String(trip.get("date", "")),
		"body": String(n.get("lead", "")),
		"facts": facts,
		"choices": [{"id": "ok", "text": word("ok"), "hint": "", "enabled": true}],
		"realm_material": "forge_iron",
	})


# ------------------------------------------------------------------ the road

func _stage(slot: int, kind: String, trip: Dictionary, arrive: Dictionary) -> void:
	var zzt := Time.get_ticks_usec()
	_clear_party(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _stage:960")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _stage:961")
	var out_dir: Vector3 = arrive.get("out", Vector3(-1.0, 0.0, 0.0))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _stage:962")
	var at: Vector3 = (arrive.get("at", Vector3.ZERO) as Vector3) + out_dir * float(cfg("trip").get("encounter_out_m", 10.0))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _stage:963")
	if w != null:
		at = _dry_spot(w, at, out_dir)   # cloud Y: a party set down in a river could not be spoken to (wading wins E)
		at.y = w.ground_y_at(at.x, at.z)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _stage:966")
	var p := {"kind": kind, "stage": "open", "to_id": int(trip["to_id"]), "to_name": String(trip["to_name"]),
		"from_name": String(trip["from_name"]), "pos": at, "fighters": [], "caravan": {}, "outcome": "", "lines": [],
		"trip": trip.duplicate(true), "key": int(trip["tick_to"])}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _stage:969")
	match kind:
		"road_bandits":
			var bc := cfg("bandits")
			var toll := clampi(purse_of(slot) * int(bc.get("toll_share_bp", 2000)) / 10000, int(bc.get("toll_min_cp", 10)), int(bc.get("toll_max_cp", 60)))
			p["toll"] = toll
			p["fighters"] = _spawn_bandits(slot, at, out_dir, int(bc.get("count", 2)))
		"caravan_merchant":
			p["caravan"] = _pick_caravan(int(trip["to_id"]), slot)
			p["node"] = _prop_node("wagon", at + Vector3(-out_dir.z, 0.0, out_dir.x) * 2.5, atan2(-out_dir.x, -out_dir.z))
		"broken_wagon":
			p["node"] = _prop_node("cart_raided", at + Vector3(-out_dir.z, 0.0, out_dir.x) * 2.5, atan2(out_dir.z, out_dir.x))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _stage:980")
	pending[slot] = p


## `at`, or the nearest spot on dry ground round it (back toward the arrival first, then to either side).
static func _dry_spot(w: ValleyWorld, at: Vector3, out_dir: Vector3) -> Vector3:
	var zzt := Time.get_ticks_usec()
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _dry_spot:986")
	for i in 13:
		var back := float((i + 1) / 2) * 1.5
		var sgn := 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
		for c: Vector3 in [at - out_dir * back, at - out_dir * back + side * sgn * back]:
			var g := w.ground_y_at(c.x, c.z)
			if w.query_water_y(Vector3(c.x, g, c.z)) < g + 0.1:
				return c
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _dry_spot:993")
	return at


func _prop_node(what: String, at: Vector3, yaw: float) -> Node3D:
	var zzt := Time.get_ticks_usec()
	if DisplayServer.get_name() == "headless":
		return null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:999")
	var parts: Array = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1000")
	if what == "cart_raided":
		parts = ValleyGroundedProps.parts_of("cart_raided")
	else:
		for a_v: Variant in ((AiVoxelModels.doc().get("assemblies", {}) as Dictionary).get(what, []) as Array):
			var a := a_v as Dictionary
			var aat: Array = a["at"]
			parts.append({"model": String(a["model"]), "xf": Transform3D(Basis.IDENTITY, Vector3(float(aat[0]), float(aat[1]), float(aat[2])) * ValleyGroundedProps.S)})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1007")
	var me := AiVoxelModels.merged(parts)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1008")
	if me == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1010")
	var mi := MeshInstance3D.new()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1011")
	mi.name = "RoadParty_" + what
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1012")
	mi.mesh = me
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1013")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1014")
	add_child(mi)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1015")
	mi.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _prop_node:1016")
	return mi


func _spawn_bandits(slot: int, at: Vector3, out_dir: Vector3, n: int) -> Array:
	var zzt := Time.get_ticks_usec()
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _spawn_bandits:1021")
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _spawn_bandits:1022")
	var ids: Array = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _spawn_bandits:1023")
	if enc == null:
		return ids
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _spawn_bandits:1025")
	var bc := cfg("bandits")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _spawn_bandits:1026")
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _spawn_bandits:1027")
	var ws := _session().world_seed if _session() != null else 1
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _spawn_bandits:1028")
	for k in n:
		var p := at + side * (float(k) - float(n - 1) * 0.5) * 2.2
		if w != null:
			p.y = w.ground_y_at(p.x, p.z)
		var sid := "road_toll_%d_%d" % [slot, k]
		var spec := {
			"id": sid, "display_name": ScreenWords.w("valley.road_travel.road_robber"), "kind": "soldier", "faction": "outlaws", "role": &"guard", "gear_kit": &"outlaw",
			"archetype": "falchion" if k % 2 == 0 else "great_dane_axe", "material_tier": "iron", "shield_kind": "buckler" if k % 2 == 0 else "",
			"armor_type": "leather", "armor_dr": 0.10, "impact_material": "flesh",
			"hp": float(bc.get("hp", 70.0)), "poise": 30.0, "attack_damage": float(bc.get("attack_damage", 13.0)), "attack_poise": 14.0,
			"windup_sec": 0.5, "active_sec": 0.16, "recover_sec": 0.55, "move_speed": 3.0,
			"hostile": true, "pos": p, "patrol_points": [p], "person_seed": ws * 31 + slot * 7 + k, "loot_index": k % 3,
			"with_trail": false, "side": "b",
		}
		var f := enc.spawn_battle_fighter(spec)
		if f.is_empty():
			continue
		f["aggro"] = false
		f["state"] = "idle"
		f["yaw"] = atan2(-out_dir.x, -out_dir.z)
		var actor := f.get("actor") as EncounterActor
		if actor != null:
			actor.place(p, float(f["yaw"]))
		ids.append(sid)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _spawn_bandits:1052")
	return ids


func _pick_caravan(to_id: int, slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pick_caravan:1057")
	var best: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pick_caravan:1058")
	for c: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		if not (c is Dictionary):
			continue
		var cd: Dictionary = c
		if int(cd.get("destination", 0)) == to_id:
			return cd
		if best.is_empty() or int(cd.get("id", 0)) < int(best.get("id", 0)):
			best = cd
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pick_caravan:1066")
	if best.is_empty():
		best = {"id": 0, "destination": to_id, "troops": 1 + RealmRng.draw_int_range(s.world_seed, slot ^ to_id, RealmRng.STREAM_TRV_ENCOUNTER, STREAM_KEY_ROAD, 1, 0, 2)}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pick_caravan:1068")
	return best


func _clear_party(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = pending.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _clear_party:1073")
	if p.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _clear_party:1075")
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _clear_party:1076")
	if enc != null:
		for id: Variant in (p.get("fighters", []) as Array):
			enc.remove_battle_fighter(String(id))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _clear_party:1079")
	var n: Variant = p.get("node", null)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _clear_party:1080")
	if n is Node and is_instance_valid(n):
		(n as Node).queue_free()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _clear_party:1082")
	p["node"] = null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _clear_party:1083")
	p["fighters"] = []


## The road card for the slot's party (open while it stands).
func open_road(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = pending.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1089")
	if p.is_empty() or String(p["stage"]) != "open":
		return {"ok": false, "error": "nobody on the road"}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1091")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1092")
	var kind := String(p["kind"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1093")
	var to := String(p["to_name"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1094")
	var title := ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1095")
	var body := ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1096")
	var choices: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1097")
	var facts: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1098")
	match kind:
		"road_bandits":
			title = word("bandits_title")
			body = word("bandits_body", {"n": (p["fighters"] as Array).size(), "to": to, "toll": int(p["toll"])})
			var take_w := cargo_take_words(cargo_take(slot))
			if take_w != "":
				body += word("bandits_cargo", {"goods": take_w})
			choices = [
				{"id": "pay", "text": word("bandits_pay", {"toll": int(p["toll"])}), "hint": "", "enabled": purse_of(slot) >= int(p["toll"])},
				{"id": "fight", "text": word("bandits_fight"), "hint": "", "enabled": true, "harm": true},
				{"id": "flee", "text": word("bandits_flee"), "hint": "", "enabled": true},
			]
		"caravan_merchant":
			var cv: Dictionary = p["caravan"]
			var dest := s.settlement_name(int(cv.get("destination", p["to_id"])))
			var cargo := _top_cargo(cv)
			title = word("caravan_title")
			body = word("caravan_body", {"dest": dest, "guards": maxi(1, int(cv.get("troops", 1))),
				"cargo": word("caravan_cargo", {"good": cargo.replace("_", " ")}) if cargo != "" else word("caravan_cargo_none")})
			choices = [
				{"id": "escort", "text": word("caravan_escort", {"to": to, "fee": int(cfg("caravan").get("escort_fee_cp", 30))}), "hint": "", "enabled": true},
				{"id": "raid", "text": word("caravan_raid"), "hint": "", "enabled": true, "harm": true},
				{"id": "news", "text": word("caravan_news"), "hint": "", "enabled": true},
				{"id": "leave", "text": word("leave"), "hint": "", "enabled": true},
			]
			var due := _road_due(slot, p)
			if not due.is_empty():
				choices.insert(1, {"id": "tax", "text": word("caravan_tax", {"estate": _estate_name(due), "sum": int(due["sum"])}), "hint": "", "enabled": true})
		"patrol_watch":
			var bounty := int(s.surfaces.player_state(slot).get("bounty", 0))
			title = word("patrol_title")
			if bounty > 0:
				body = word("patrol_body_wanted", {"bounty": bounty})
				choices = [
					{"id": "pay", "text": word("patrol_pay", {"bounty": bounty}), "hint": "", "enabled": purse_of(slot) >= bounty},
					{"id": "refuse", "text": word("patrol_refuse"), "hint": "", "enabled": true, "harm": true},
				]
			else:
				body = word("patrol_body_clean")
				choices = [{"id": "ride", "text": word("patrol_ride"), "hint": "", "enabled": true}]
		"pilgrim_news":
			var alms := int(cfg("pilgrim").get("alms_cp", 5))
			title = word("pilgrim_title")
			body = word("pilgrim_body")
			choices = [
				{"id": "alms", "text": word("pilgrim_alms", {"alms": alms}), "hint": "", "enabled": purse_of(slot) >= alms},
				{"id": "listen", "text": word("pilgrim_listen"), "hint": "", "enabled": true},
			]
		"broken_wagon":
			title = word("wagon_title")
			body = word("wagon_body")
			choices = [
				{"id": "help", "text": word("wagon_help"), "hint": "", "enabled": true},
				{"id": "pick", "text": word("wagon_pick"), "hint": "", "enabled": true},
			]
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1153")
	if not (p["lines"] as Array).is_empty():
		facts.append({"k": word("news_k_road"), "v": "\n".join(PackedStringArray(p["lines"]))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1155")
	_present("road", slot, {"title": title, "subtitle": to, "body": body, "facts": facts, "choices": choices, "realm_material": "forge_iron"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_road:1156")
	return {"ok": true, "kind": kind}


## What the caravan he has met owes him as lord of the land at either end of this road (ValleyManor.road_due), {} if nothing.
func _road_due(slot: int, p: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m := ValleyManor.of(_session())
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _road_due:1162")
	return m.road_due(slot, int((p["trip"] as Dictionary).get("from_id", 0)), int(p["to_id"]), maxi(1, int((p["caravan"] as Dictionary).get("troops", 1)))) if m != null else {}


func _estate_name(due: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	return String((ValleyManor.of(_session()).sim.estates[int(due["eid"])] as Dictionary)["name"])


static func _top_cargo(cv: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	var best := ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _top_cargo:1171")
	var q := 0.0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _top_cargo:1172")
	var man: Variant = cv.get("cargo_manifest", {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _top_cargo:1173")
	if man is Dictionary:
		var keys := (man as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			if float((man as Dictionary)[k]) > q:
				q = float((man as Dictionary)[k])
				best = String(k)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _top_cargo:1180")
	return best


## Runs a road card choice for the slot's party. Returns the outcome.
func road_act(slot: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = pending.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1186")
	if p.is_empty() or String(p["stage"]) != "open":
		close_card()
		return _done({"ok": false, "error": "nobody on the road"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1189")
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1190")
	var kind := String(p["kind"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1191")
	var out := {"ok": true, "kind": kind, "choice": choice}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1192")
	var line := ""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1193")
	var finished := true
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1194")
	match kind:
		"road_bandits":
			var toll := int(p["toll"])
			match choice:
				"pay":
					if not _pay(slot, &"road_toll", toll):
						line = word("bandits_cant_pay", {"toll": toll})
						finished = false
						out["ok"] = false
					else:
						line = word("bandits_paid", {"toll": toll})
						var took := _give_cargo(slot, cargo_take(slot))
						if took != "":
							line += word("bandits_took_cargo", {"goods": took})
							out["cargo_lost"] = took
						out["outcome"] = "paid_toll"
						out["paid_cp"] = toll
						_clear_party(slot)
				"fight":
					var enc := _enc()
					if enc != null:
						for id: Variant in (p["fighters"] as Array):
							var f: Dictionary = enc._targets_by_id.get(String(id), {})
							if not f.is_empty():
								f["aggro"] = true
					p["stage"] = "fight"
					out["outcome"] = "fight"
					close_card()
					_toast(word("bandits_fight_on"))
					return _done(out)
				"flee":
					var lost := purse_of(slot) * int(cfg("bandits").get("flee_loss_bp", 1000)) / 10000
					if lost > 0:
						_purse_move(slot, -lost)
					_wound(slot, int(cfg("bandits").get("flee_wound_hp", 10)))
					line = word("bandits_fled", {"lost": lost})
					var dropped := _give_cargo(slot, cargo_take(slot))
					if dropped != "":
						line += word("bandits_dropped_cargo", {"goods": dropped})
						out["cargo_lost"] = dropped
					out["outcome"] = "fled"
					out["lost_cp"] = lost
					_clear_party(slot)
				_:
					finished = false
		"caravan_merchant":
			var cv: Dictionary = p["caravan"]
			var cid := int(cv.get("id", 0))
			var dest_id := int(cv.get("destination", p["to_id"]))
			var dest := s.settlement_name(dest_id)
			match choice:
				"escort":
					var fee := int(cfg("caravan").get("escort_fee_cp", 30))
					var deed := s.perform_deed(slot, "escort_caravan", {"caravan_id": cid, "advance_days": 0}) if cid != 0 else {}
					_purse_move(slot, fee)
					out["faction"] = _faction_deed(slot, "escort_caravan")
					out["chronicle_deed_ok"] = bool(deed.get("ok", false))
					out["outcome"] = "escorted"
					out["fee_cp"] = fee
					line = word("caravan_escorted", {"fee": fee})
				"raid":
					var before := _price_of(dest_id, _top_cargo(cv))
					var guards := maxi(1, int(cv.get("troops", 1)))
					var eco := ValleyEconomyBinding.of(host)
					var power := eco.caravans._raider_power(slot) if eco != null and eco.caravans != null else 1.0
					var odds := power / (power + float(guards))
					var roll := RealmRng.draw_f01(s.world_seed, (cid if cid != 0 else int(p["key"])) ^ (slot << 40), RealmRng.STREAM_TRV_ENCOUNTER, STREAM_KEY_ROAD, 2)
					var bounty := int(cfg("caravan").get("raid_bounty_cp", 60))
					out["faction"] = _faction_deed(slot, "raid_caravan")
					out["odds"] = snappedf(odds, 0.0001)
					out["roll"] = snappedf(roll, 0.0001)
					if roll < odds:
						var posted := int(s.surfaces.player_state(slot).get("bounty", 0))
						var deed2 := s.perform_deed(slot, "raid_caravan", {"caravan_id": cid, "advance_days": 0}) if cid != 0 else {}
						out["chronicle_deed_ok"] = bool(deed2.get("ok", false))
						# One act, one charge: the deed's own (a theft that was seen), or the guards' word when it brought none.
						var charged := int(s.surfaces.player_state(slot).get("bounty", 0)) - posted
						if charged > 0:
							bounty = charged
						else:
							_fine(slot, "valley_road", bounty, ScreenWords.w("valley.caravan_parties.falling_on_a_caravan"))
						var led: ItemLedger = s.m9_world.item_ledger if s.m9_world != null else null
						if led != null and led.is_slot_active(slot):
							out["loot"] = led.submit_command(slot, "add_loot_hoard", {"hoard_id": ValleyCaravanParties.RAID_HOARD,
								"lair_id": (cid if cid != 0 else int(p["key"])) & 0x7FFFFFFF, "biome": s.active_hamlet_biome(),
								"found_place": ScreenWords.w("valley.road_travel.a_caravan_on_the_road_to", {"to_name": String(p["to_name"])})})
							if s.purse != null:
								s.purse.reconcile(slot)
						out["outcome"] = "plundered"
						out["dest_price_before"] = before
						out["dest_price_after"] = _price_of(dest_id, _top_cargo(cv))
						line = word("caravan_plundered", {"bounty": bounty, "dest": dest})
					else:
						_fine(slot, "valley_road", bounty, ScreenWords.w("valley.caravan_parties.falling_on_a_caravan"))
						_wound(slot, int(cfg("caravan").get("raid_wound_hp", 12)) * guards)
						out["outcome"] = "repelled"
						line = word("caravan_repelled", {"bounty": bounty})
					out["bounty_cp"] = bounty
					_clear_party(slot)
				"tax":
					var due := _road_due(slot, p)
					if due.is_empty():
						return _done({"ok": false, "error": "not his road"})
					ValleyManor.of(s).take_road_due(due)
					out["outcome"] = "taxed"
					out["due_cp"] = int(due["sum"])
					line = word("caravan_taxed", {"estate": _estate_name(due), "sum": int(due["sum"])})
				"news":
					var said := _market_line(dest_id, "caravan_said", "caravan_said_none", {"dest": dest})
					(p["lines"] as Array).append(said)
					out["outcome"] = "talked"
					finished = false
					line = said
				"leave":
					out["outcome"] = "passed"
					_clear_party(slot)
				_:
					finished = false
		"patrol_watch":
			match choice:
				"pay":
					var paid := _pay_fines(slot)
					if paid < 0:
						line = word("patrol_cant_pay", {"bounty": int(s.surfaces.player_state(slot).get("bounty", 0))})
						finished = false
						out["ok"] = false
					else:
						out["outcome"] = "paid_fines"
						out["paid_cp"] = paid
						line = word("patrol_paid", {"paid": paid})
				"refuse":
					var fid := _first_unpaid_fine(slot)
					if fid >= 0:
						s.surfaces.submit(slot, &"resist_fine", {"fine_id": fid})
						s.surfaces.flush()
					out["outcome"] = "refused"
					line = word("patrol_refused")
				"ride":
					out["faction"] = _faction_deed(slot, "escort_caravan")
					out["outcome"] = "rode_with_watch"
					line = word("patrol_rode")
				_:
					finished = false
		"pilgrim_news":
			match choice:
				"alms":
					var alms := int(cfg("pilgrim").get("alms_cp", 5))
					if _pay(slot, &"pilgrims", alms):
						out["outcome"] = "gave_alms"
						line = word("pilgrim_gave", {"alms": alms})
						(p["lines"] as Array).append(line)
						out["paid_cp"] = alms
					finished = false
				"listen":
					out["outcome"] = "listened"
					line = _pilgrim_news(slot, int(p["to_id"]))
				_:
					finished = false
		"broken_wagon":
			match choice:
				"help":
					var pay := int(cfg("wagon").get("help_pay_cp", 10))
					_advance_clock(int(cfg("wagon").get("help_minutes", 60)))
					_purse_move(slot, pay)
					out["faction"] = _faction_deed(slot, "escort_caravan")
					out["outcome"] = "helped"
					line = word("wagon_helped", {"pay": pay})
				"pick":
					var coin := int(cfg("wagon").get("pick_coin_cp", 15))
					_purse_move(slot, coin)
					line = word("wagon_picked", {"coin": coin})
					out["outcome"] = "picked"
					var seen := RealmRng.draw_int_range(s.world_seed, int(p["key"]) ^ slot, RealmRng.STREAM_TRV_ENCOUNTER, STREAM_KEY_ROAD, 3, 0, 9999) < int(cfg("wagon").get("seen_chance_bp", 5000))
					if seen:
						var fine := int(cfg("wagon").get("seen_fine_cp", 25))
						_fine(slot, "valley_road", fine, ScreenWords.w("valley.road_travel.robbing_a_broken_cart"))
						line += " " + word("wagon_seen", {"fine": fine})
						out["fine_cp"] = fine
					out["seen"] = seen
					_clear_party(slot)
				_:
					finished = false
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1376")
	if not finished:
		if line != "" and not (p["lines"] as Array).has(line):
			(p["lines"] as Array).append(line)
		open_road(slot)
		return _done(out)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1381")
	_finish(slot, String(out.get("outcome", choice)), line)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd road_act:1382")
	return _done(out)


func _finish(slot: int, outcome: String, line: String) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = pending.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _finish:1387")
	if p.is_empty():
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _finish:1389")
	p["stage"] = "done"
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _finish:1390")
	p["outcome"] = outcome
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _finish:1391")
	_clear_party(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _finish:1392")
	_note_trip(slot, {"encounter_outcome": outcome})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _finish:1393")
	if line != "":
		_journal(slot, word(String(p["kind"]).replace("road_bandits", "bandits").replace("caravan_merchant", "caravan").replace("patrol_watch", "patrol").replace("pilgrim_news", "pilgrim").replace("broken_wagon", "wagon") + "_title"), line)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _finish:1395")
	_present_news(slot, p["trip"] as Dictionary, word("news_road_line", {"line": line}) if line != "" else "")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _finish:1396")
	pending.erase(slot)


func _price_of(sid: int, good: String) -> int:
	var zzt := Time.get_ticks_usec()
	if good == "":
		return 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _price_of:1402")
	for r: Dictionary in (_session().price_board(sid).get("goods", []) as Array):
		if String(r["theme_id"]) == good:
			return int(r["shop_buy_cp"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _price_of:1405")
	return 0


func _market_line(sid: int, key: String, none_key: String, args: Dictionary) -> String:
	var zzt := Time.get_ticks_usec()
	for r: Dictionary in (_session().price_board(sid).get("goods", []) as Array):
		if String(r.get("band", "fair")) in ["dear", "scarce", "cheap", "glut"]:
			var a := args.duplicate()
			a.merge({"good": String(r["label"]).to_lower(), "band": String(r["band"]), "price": int(r["shop_buy_cp"])}, true)
			return word(key, a)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _market_line:1414")
	return word(none_key, args)


func _pilgrim_news(slot: int, to_id: int) -> String:
	var zzt := Time.get_ticks_usec()
	var lines: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pilgrim_news:1419")
	for d: Dictionary in destinations(slot):
		if int(d["settlement_id"]) == to_id:
			continue
		var l := _market_line(int(d["settlement_id"]), "pilgrim_said", "", {"place": String(d["name"])})
		if l != "":
			lines.append(l)
		if lines.size() >= 2:
			break
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pilgrim_news:1427")
	return " ".join(PackedStringArray(lines)) if not lines.is_empty() else word("pilgrim_said_none")


func _first_unpaid_fine(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var st := _session().surfaces.player_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _first_unpaid_fine:1432")
	for f: Variant in (st.get("fines", []) as Array):
		if f is Dictionary and not bool((f as Dictionary).get("paid", false)):
			return int((f as Dictionary).get("id", -1))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _first_unpaid_fine:1435")
	return -1


## Pays every unpaid fine of the slot (ValleySurfaces `pay`). The sum paid, or -1 when the purse cannot.
func _pay_fines(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1441")
	var bounty := int(s.surfaces.player_state(slot).get("bounty", 0))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1442")
	if purse_of(slot) < bounty:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1444")
	var paid := 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1445")
	for f: Variant in (s.surfaces.player_state(slot).get("fines", []) as Array):
		if f is Dictionary and not bool((f as Dictionary).get("paid", false)):
			if s.surfaces.submit(slot, &"pay", {"kind": &"fine", "fine_id": int((f as Dictionary)["id"])}) == "":
				paid += int((f as Dictionary).get("amount", 0))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1449")
	s.surfaces.flush()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1450")
	if s.purse != null:
		s.purse.reconcile(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1452")
	var law := ValleyLaw.of(s)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1453")
	if law != null:
		paid += maxi(0, law.settle(slot))   # the one wanted record: the rest of the bounty is paid and its charges answered
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _pay_fines:1455")
	return paid


## The fight on the road: done when the men are down (their purses are the reward), or when the slot got clear.
func _tick_fight(slot: int) -> void:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = pending.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_fight:1461")
	if p.is_empty() or String(p["stage"]) != "fight":
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_fight:1463")
	var enc := _enc()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_fight:1464")
	var alive := 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_fight:1465")
	if enc != null:
		for id: Variant in (p["fighters"] as Array):
			var f: Dictionary = enc._targets_by_id.get(String(id), {})
			if not f.is_empty() and bool(f.get("alive", false)):
				alive += 1
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_fight:1470")
	if alive == 0:
		var reward := int(cfg("bandits").get("reward_cp", 25))
		_purse_move(slot, reward)
		_faction_deed(slot, "escort_caravan")
		last_outcome = {"ok": true, "kind": "road_bandits", "outcome": "won", "reward_cp": reward}
		p["fighters"] = []
		_finish(slot, "won", word("bandits_won", {"reward": reward}))
		return
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_fight:1478")
	var pp: Variant = _player_pos()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _tick_fight:1479")
	if pp is Vector3:
		var at: Vector3 = p["pos"]
		if Vector2((pp as Vector3).x - at.x, (pp as Vector3).z - at.z).length() > float(cfg("bandits").get("give_up_m", 45.0)):
			last_outcome = {"ok": true, "kind": "road_bandits", "outcome": "escaped"}
			_finish(slot, "escaped", word("bandits_gave_up"))


## The road party standing for the slot ({} when none): {kind, stage, pos, fighters}.
func party_of(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var p: Dictionary = pending.get(slot, {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd party_of:1489")
	if p.is_empty():
		return {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd party_of:1491")
	return {"kind": String(p["kind"]), "stage": String(p["stage"]), "pos": p["pos"], "fighters": (p["fighters"] as Array).duplicate(),
		"toll": int(p.get("toll", 0)), "caravan_id": int((p.get("caravan", {}) as Dictionary).get("id", 0))}


# ------------------------------------------------------------------ the counting house

func _m8() -> M8Session:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _m8:1499")
	if s == null:
		return null
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _m8:1501")
	s.ensure_hub_models(local_slot())
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _m8:1502")
	return s.hub_m8


func branch_info(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m8 := _m8()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd branch_info:1507")
	var sid := _here(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd branch_info:1508")
	if m8 == null or not m8.world.settlements.has(sid):
		return {"has": false, "sid": sid}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd branch_info:1510")
	return {"has": bool((m8.world.settlements[sid] as Dictionary).get("has_counting_house", false)), "sid": sid}


func bank_state(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var m8 := _m8()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1515")
	if m8 == null:
		return {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1517")
	var bs := m8.civic.get_slot_bank_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1518")
	var letters: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1519")
	for lid: Variant in m8.civic.letters_of_credit.keys():
		var loc: Dictionary = m8.civic.letters_of_credit[lid]
		if int(loc["owner_slot"]) == slot and not bool(loc["redeemed"]):
			letters.append(loc.duplicate())
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1523")
	letters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1524")
	var loans: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1525")
	for l: Variant in (bs.get("loans", []) as Array):
		loans.append((l as Dictionary).duplicate())
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1527")
	var deps: Dictionary = bs.get("deposits_by_branch", {})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_state:1528")
	return {"deposit_here": float(deps.get(_here(slot), 0.0)), "letters": letters, "loans": loans,
		"bounty": m8.civic.get_slot_total_bounty(slot), "debts": ValleyDebtCollector.open_count(_session(), slot)}


func open_bank(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	return _present_bank(slot, {})


func _present_bank(slot: int, notice: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1538")
	var bi := branch_info(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1539")
	var place := s.settlement_name(int(bi.get("sid", 0)))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1540")
	var facts: Array[Dictionary] = [{"k": word("bank_k_purse"), "v": VoiceWords.money(purse_of(slot))}]
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1541")
	var choices: Array[Dictionary] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1542")
	if not bool(bi.get("has", false)):
		var near: Array[String] = []
		var m8 := _m8()
		for d: Dictionary in destinations(slot):
			if m8 != null and m8.world.settlements.has(int(d["settlement_id"])) and bool((m8.world.settlements[int(d["settlement_id"])] as Dictionary).get("has_counting_house", false)):
				near.append(String(d["name"]))
		choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
		return _present("bank", slot, {"title": word("bank_none_title"), "subtitle": place, "body": word("bank_none_body", {"place": place, "near": ", ".join(PackedStringArray(near))}),
			"facts": facts, "choices": choices, "notice": notice, "realm_material": "forge_iron"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1551")
	var st := bank_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1552")
	var bc := cfg("bank")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1553")
	var dep := int(floor(float(st.get("deposit_here", 0.0))))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1554")
	facts.append({"k": word("bank_k_deposit"), "v": VoiceWords.money(dep)})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1555")
	var lv: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1556")
	for l: Dictionary in (st.get("letters", []) as Array):
		lv.append(word("bank_v_letter", {"id": int(l["id"]), "net": int(l["net_payout"]), "issuer": s.settlement_name(int(l["issuer_branch_id"]))}))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1558")
	if not lv.is_empty():
		facts.append({"k": word("bank_k_letters"), "v": "\n".join(PackedStringArray(lv))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1560")
	var active_loan: Dictionary = {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1561")
	var lo: Array[String] = []
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1562")
	for l: Dictionary in (st.get("loans", []) as Array):
		if String(l["status"]) == "active":
			active_loan = l
		if String(l["status"]) != "repaid":
			lo.append(word("bank_v_loan", {"id": int(l["loan_id"]), "balance": int(ceil(float(l["balance"]))), "due": int(l["due_day"]), "status": String(l["status"])}))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1567")
	if not lo.is_empty():
		facts.append({"k": word("bank_k_loans"), "v": "\n".join(PackedStringArray(lo))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1569")
	if int(st.get("bounty", 0)) > 0:
		facts.append({"k": word("bank_k_bounty"), "v": VoiceWords.money(int(st["bounty"]))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1571")
	var purse := purse_of(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1572")
	for k: String in ["deposit_small_cp", "deposit_large_cp"]:
		var amt := int(bc.get(k, 50))
		choices.append({"id": "bank_dep_%d" % amt, "text": word("bank_deposit", {"amount": amt}), "hint": "", "enabled": purse >= amt})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1575")
	var ws := int(bc.get("withdraw_small_cp", 50))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1576")
	choices.append({"id": "bank_wd_%d" % ws, "text": word("bank_withdraw", {"amount": ws}), "hint": "", "enabled": dep >= ws})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1577")
	if dep > 0 and dep != ws:
		choices.append({"id": "bank_wd_%d" % dep, "text": word("bank_withdraw_all", {"amount": dep}), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1579")
	var face := int(bc.get("loc_face_cp", 100))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1580")
	choices.append({"id": "bank_loc", "text": word("bank_loc", {"face": face, "fee": maxi(1, roundi(float(face) * M8EconomySiege.LOC_FEE_RATE))}), "hint": "", "enabled": dep >= face})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1581")
	for l: Dictionary in (st.get("letters", []) as Array):
		choices.append({"id": "bank_redeem_%d" % int(l["id"]), "text": word("bank_redeem", {"id": int(l["id"]), "net": int(l["net_payout"])}), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1583")
	if active_loan.is_empty():
		choices.append({"id": "bank_loan", "text": word("bank_loan", {"principal": int(bc.get("loan_principal_cp", 200)), "days": int(bc.get("loan_term_days", 7))}),
			"hint": word("bank_loan_hint"), "enabled": int(st.get("debts", 0)) == 0})
	else:
		var owed := int(ceil(float(active_loan["balance"])))
		var amt2 := mini(owed, int(bc.get("repay_step_cp", 100)))
		choices.append({"id": "bank_repay_%d_%d" % [int(active_loan["loan_id"]), amt2], "text": word("bank_repay", {"amount": amt2, "id": int(active_loan["loan_id"])}), "hint": "", "enabled": purse >= amt2})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1590")
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _present_bank:1591")
	return _present("bank", slot, {"title": word("bank_title", {"place": place}), "subtitle": place, "body": word("bank_body"),
		"facts": facts, "choices": choices, "notice": notice, "realm_material": "forge_iron"})


## Runs a counting-house choice over the CommandBus for the slot.
func bank_act(slot: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1598")
	var bi := branch_info(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1599")
	if not bool(bi.get("has", false)):
		return _done({"ok": false, "error": "no branch", "text": word("bank_refused", {"why": ScreenWords.w("valley.road_travel.no_branch")})})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1601")
	var sid := int(bi["sid"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1602")
	var bc := cfg("bank")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1603")
	var op := &""
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1604")
	var args := {}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1605")
	var parts := choice.split("_")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1606")
	if choice.begins_with("bank_dep_"):
		op = &"bank_deposit"
		args = {"branch_id": sid, "amount": int(parts[2])}
	elif choice.begins_with("bank_wd_"):
		op = &"bank_withdraw"
		args = {"branch_id": sid, "amount": int(parts[2])}
	elif choice == "bank_loc":
		op = &"bank_issue_loc"
		args = {"branch_id": sid, "face_value": int(bc.get("loc_face_cp", 100)), "from_deposit": true}
	elif choice.begins_with("bank_redeem_"):
		op = &"bank_redeem_loc"
		args = {"branch_id": sid, "loc_id": int(parts[2])}
	elif choice == "bank_loan":
		op = &"bank_loan"
		args = {"branch_id": sid, "principal": int(bc.get("loan_principal_cp", 200)), "term_days": int(bc.get("loan_term_days", 7)), "collateral_value": 0}
	elif choice.begins_with("bank_repay_"):
		op = &"bank_repay"
		args = {"loan_id": int(parts[2]), "amount": int(parts[3])}
	else:
		return _done({"ok": false, "error": "unknown choice"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1626")
	var r := s.submit_sim_command(slot, op, args)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1627")
	var ok := bool(r.get("ok", false))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1628")
	var text := word("bank_done") if ok else word("bank_refused", {"why": String(r.get("error", ""))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1629")
	if ok:
		_journal(slot, word("bank_title", {"place": s.settlement_name(sid)}), "%s: %s" % [String(op), JSON.stringify(args)])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd bank_act:1631")
	return _done({"ok": ok, "op": String(op), "args": args, "result": r.get("result", {}), "text": text, "error": String(r.get("error", ""))})


## A loan gone past its day (M8 debt situation): the counting house sends its collector (ValleyDebtCollector). Refused or
## not met in two days, it becomes a fine on the slot's name (the watch then wants it).
func check_defaults(slot: int) -> int:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1638")
	if s == null or s.hub_m8 == null or s.hub_m8.civic == null:
		return 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1640")
	var bs := s.hub_m8.civic.get_slot_bank_state(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1641")
	var debts: Array = bs.get("debt_situations", [])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1642")
	if not _debts_seen.has(slot):      # a loaded journey: a debt from before the collectors stands on the name already
		_debts_seen[slot] = debts.size()
		for old: Dictionary in ValleyDebtCollector.debts(s, slot):
			if not old.has("call"):
				old["call"] = {"stage": "posted"}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1647")
	var seen := int(_debts_seen[slot])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1648")
	var posted := 0
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1649")
	var own := ValleyDebtCollector.debts(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1650")
	for i in range(seen, own.size()):
		if not (own[i] as Dictionary).has("call"):
			ValleyDebtCollector.begin(s, own[i])
			_toast(ValleyDebtCollector.word("sent", {"place": s.settlement_name(int((own[i] as Dictionary).get("branch_id", 0))), "name": ValleyDebtCollector.name_of(s, own[i])}))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1654")
	_debts_seen[slot] = own.size()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1655")
	for d: Dictionary in ValleyDebtCollector.overdue(s, slot):
		var left := ValleyDebtCollector.owed(d)
		posted += int(post_debt(slot, d))
		_toast(ValleyDebtCollector.word("missed", {"sum": left}))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd check_defaults:1659")
	return posted


## The player's answer to the collector (RealmArrivalsView's card).
func answer_collector(slot: int, choice: String) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd answer_collector:1665")
	var d := ValleyDebtCollector.calling(s, slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd answer_collector:1666")
	var r := ValleyDebtCollector.act(s, slot, choice)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd answer_collector:1667")
	if String(r.get("outcome", "")) == "refused":
		post_debt(slot, d)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd answer_collector:1669")
	if bool(r.get("ok", false)):
		_journal(slot, ValleyDebtCollector.name_of(s, d), String(r.text))
		host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_DEED_MAJOR, ScreenWords.w("valley.road_travel.the_collector"), false)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd answer_collector:1672")
	return r


## The debt goes on the slot's name: what is still owed, as a fine the watch asks for.
func post_debt(slot: int, d: Dictionary) -> bool:
	var zzt := Time.get_ticks_usec()
	(d["call"] as Dictionary)["stage"] = "posted"
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd post_debt:1678")
	return _fine(slot, String(cfg("bank").get("default_jurisdiction", "counting_house")), ValleyDebtCollector.owed(d), ScreenWords.w("valley.road_travel.loan_in_default", {"loan_id": int(d.get("loan_id", 0))}))


# ------------------------------------------------------------------ the ferry

func _ferry_ends() -> Array[int]:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_ends:1685")
	var fc := cfg("ferry")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_ends:1686")
	var a := -1
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_ends:1687")
	var b := -1
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_ends:1688")
	for i in s.valley_map.hamlets.size():
		var k := String((s.valley_map.hamlets[i] as Dictionary).get("key", ""))
		if k == String(fc.get("home_hamlet", "hub_meadow")):
			a = i
		elif k == String(fc.get("dest_hamlet", "west_lakeland")):
			b = i
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_ends:1694")
	if b < 0:
		b = _ferry_town(a)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_ends:1696")
	return [a, b]


## With the country on the roster is the plan's own towns: the ferry goes to the nearest of the lakeland, else to the
## nearest town there is.
func _ferry_town(home: int) -> int:
	var zzt := Time.get_ticks_usec()
	var w := _world()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_town:1703")
	if w == null or w.region == null or home < 0:
		return -1
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_town:1705")
	var hams: Array = _session().valley_map.hamlets
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_town:1706")
	var best := -1
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_town:1707")
	var best_s := INF
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_town:1708")
	for i in hams.size():
		if i == home or not w.hamlet_in_country(i):
			continue
		var d := (RegionPlaces.by_idx(w.hamlet_places, i)["pos"] as Vector2).length()
		if not String((hams[i] as Dictionary).get("biome", "")).contains("lake"):
			d += 1000000.0
		if d < best_s:
			best_s = d
			best = i
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _ferry_town:1717")
	return best


## The settlement on the ferry's far shore (0: no crossing).
func ferry_far_town() -> int:
	var zzt := Time.get_ticks_usec()
	var ends := _ferry_ends()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_far_town:1723")
	return int((_session().valley_map.hamlets[ends[1]] as Dictionary)["settlement_id"]) if ends[0] >= 0 and ends[1] >= 0 else 0


## Whether the crossing runs now for the slot: {open, why, fare, hours, dest_idx, dest}.
func ferry_status(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var s := _session()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1729")
	var fc := cfg("ferry")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1730")
	var ends := _ferry_ends()
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1731")
	if ends[0] < 0 or ends[1] < 0:
		return {"open": false, "why": ScreenWords.w("valley.road_travel.no_crossing")}
	# From the town he stands in: who walked home from the far shore was offered a crossing to where he was (the scene's
	# own index knows trips only; follow_place keeps the slot's town).
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1735")
	var far_sid := int((s.valley_map.hamlets[ends[1]] as Dictionary)["settlement_id"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1736")
	var dest_idx := ends[1] if int(s.slot_locations.get(slot, s.active_settlement_id)) != far_sid else ends[0]
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1737")
	var dsid := int((s.valley_map.hamlets[dest_idx] as Dictionary)["settlement_id"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1738")
	var plan := s.plan_settlement_travel(slot, dsid, "trot", "ferry")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1739")
	var hours := maxf(0.5, snappedf(float(plan.get("travel_hours", 2.0)) * float(int(fc.get("hours_bp", 5000))) / 10000.0, 0.5))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1740")
	var out := {"open": true, "why": "", "fare": int(fc.get("fare_cp", 12)), "hours": hours, "dest_idx": dest_idx, "dest": s.settlement_name(dsid)}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1741")
	var hour := posmod(int(s.chronicle.call(&"get_tick")), 1440) / 60
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1742")
	if hour < int(fc.get("open_hour", 6)) or hour >= int(fc.get("close_hour", 20)):
		out["open"] = false
		out["why"] = word("ferry_closed_night", {"open": int(fc.get("open_hour", 6)), "close": int(fc.get("close_hour", 20))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1745")
	var wx := String(s.weather_sim.weather_state) if s.weather_sim != null else "clear"
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1746")
	if wx in (fc.get("closed_weather", []) as Array):
		out["open"] = false
		out["why"] = word("ferry_closed_weather", {"weather": wx})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1749")
	if not bool(plan.get("ok", false)):
		out["open"] = false
		out["why"] = String(plan.get("error", ""))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1752")
	if roads_shut() != "":
		out["open"] = false
		out["why"] = word("ferry_shut")
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_status:1755")
	return out


func open_ferry(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fs := ferry_status(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_ferry:1760")
	if not fs.has("fare"):
		return {"ok": false, "error": String(fs.get("why", ""))}
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_ferry:1762")
	var open := bool(fs["open"])
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_ferry:1763")
	var facts: Array[Dictionary] = [
		{"k": word("ferry_k_fare"), "v": VoiceWords.money(int(fs["fare"]))},
		{"k": word("ferry_k_today"), "v": word("ferry_open") if open else String(fs["why"])},
		{"k": word("bank_k_purse"), "v": VoiceWords.money(purse_of(slot))},
	]
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_ferry:1768")
	_present("ferry", slot, {"title": word("ferry_title"), "subtitle": String(fs["dest"]),
		"body": word("ferry_body", {"dest": String(fs["dest"]), "hours": fs["hours"]}), "facts": facts,
		"choices": [
			{"id": "ferry_cross", "text": word("ferry_cross", {"fare": int(fs["fare"]), "dest": String(fs["dest"])}), "hint": "",
				"enabled": open and purse_of(slot) >= int(fs["fare"])},
			{"id": "leave", "text": word("leave"), "hint": "", "enabled": true}],
		"realm_material": "forge_iron"})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd open_ferry:1775")
	return {"ok": true, "status": fs}


func ferry_cross(slot: int) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	var fs := ferry_status(slot)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_cross:1780")
	if not bool(fs.get("open", false)):
		return _done({"ok": false, "error": String(fs.get("why", ""))})
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd ferry_cross:1782")
	return travel(slot, int(fs["dest_idx"]), "ferry")


func _done(out: Dictionary) -> Dictionary:
	var zzt := Time.get_ticks_usec()
	last_outcome = out.duplicate(true)
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _done:1787")
	if not bool(out.get("ok", true)) and String(out.get("error", "")) != "":
		_toast(String(out["error"]))
	zzt = LoadTrace.zz(zzt, "valley_road_travel.gd _done:1789")
	return out
