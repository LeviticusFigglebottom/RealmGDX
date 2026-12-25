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
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = live_cfg_q87()
	ValleyLife.QE("valley_road_travel.live_cfg", _qt)
	return _qr


static func live_cfg_q87() -> Dictionary:
	if _cfg.is_empty():
		var raw: Variant = DataRoot.load_json(DATA_PATH)
		_cfg = (raw as Dictionary) if raw is Dictionary else {"words": {}}
	return _cfg


static func cfg(section: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cfg_q87(section)
	ValleyLife.QE("valley_road_travel.cfg", _qt)
	return _qr


static func cfg_q87(section: String) -> Dictionary:
	return (live_cfg().get(section, {}) as Dictionary)


static func word(key: String, args: Dictionary = {}) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = word_q87(key, args)
	ValleyLife.QE("valley_road_travel.word", _qt)
	return _qr


static func word_q87(key: String, args: Dictionary = {}) -> String:
	return VoiceWords.fill(String((live_cfg().get("words", {}) as Dictionary).get(key, key)), args)


static func find(p_host: Node) -> ValleyRoadTravel:
	var _qt := ValleyLife.QB()
	var _qr: ValleyRoadTravel = find_q87(p_host)
	ValleyLife.QE("valley_road_travel.find", _qt)
	return _qr


static func find_q87(p_host: Node) -> ValleyRoadTravel:
	var n := p_host.get_node_or_null(NODE_NAME) if p_host != null else null
	return n as ValleyRoadTravel


## The node under `p_host` (a LivingValley), created on first use.
static func of(p_host: Node) -> ValleyRoadTravel:
	var _qt := ValleyLife.QB()
	var _qr: ValleyRoadTravel = of_q87(p_host)
	ValleyLife.QE("valley_road_travel.of", _qt)
	return _qr


static func of_q87(p_host: Node) -> ValleyRoadTravel:
	var n := find(p_host)
	if n != null:
		return n
	var rt := ValleyRoadTravel.new()
	rt.name = NODE_NAME
	rt.host = p_host
	p_host.add_child(rt)
	rt._hook_session()
	return rt


## Why nobody can travel to another town now, in the world's words ("" when the roads are open).
func roads_shut() -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = roads_shut_q87()
	ValleyLife.QE("valley_road_travel.roads_shut", _qt)
	return _qr


func roads_shut_q87() -> String:
	var w := _world()
	return word("roads_shut") if w != null and w.region == null and not rebuild_trips else ""


## A trip asked for by the settlement's id (the map, the ledger's atlas): the same road as the waystone's. Deferred, as
## perform_trip is: the button that asked is still up.
func trip_to(slot: int, sid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = trip_to_q87(slot, sid)
	ValleyLife.QE("valley_road_travel.trip_to", _qt)
	return _qr


func trip_to_q87(slot: int, sid: int) -> Dictionary:
	var shut := roads_shut()
	if shut != "":
		return {"ok": false, "error": shut}
	if host != null and bool(host.get(&"_in_dungeon")):
		return {"ok": false, "error": word("map_from_below")}
	var idx := int(host.call(&"hamlet_index_for", sid)) if host != null else -1
	var w := _world()
	if idx < 0 or (w != null and w.region != null and not w.hamlet_in_country(idx)):
		return {"ok": false, "error": word("no_road_there")}
	if _busy(slot):
		return {"ok": false, "error": word("trip_busy")}
	call_deferred(&"travel", slot, idx, "road")
	return {"ok": true, "deferred": true}


## The session's own pages (the ledger's atlas) ask the walked world about the roads through these.
func _hook_session() -> void:
	var _qt := ValleyLife.QB()
	_hook_session_q87()
	ValleyLife.QE("valley_road_travel._hook_session", _qt)


func _hook_session_q87() -> void:
	var s := _session()
	if s != null:
		s.road_gate = roads_shut
		s.road_trip = trip_to


static func is_trip_choice(choice_id: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_trip_choice_q87(choice_id)
	ValleyLife.QE("valley_road_travel.is_trip_choice", _qt)
	return _qr


static func is_trip_choice_q87(choice_id: String) -> bool:
	return choice_id.begins_with(TRIP_PREFIX)


func _exit_tree() -> void:
	var _qt := ValleyLife.QB()
	_exit_tree_q87()
	ValleyLife.QE("valley_road_travel._exit_tree", _qt)


func _exit_tree_q87() -> void:
	for sk: Variant in pending.keys():
		_clear_party(int(sk))
	if _card != null and is_instance_valid(_card):
		_card.dismiss()


# ------------------------------------------------------------------ host helpers

func _session() -> ValleySession:
	var _qt := ValleyLife.QB()
	var _qr: ValleySession = _session_q87()
	ValleyLife.QE("valley_road_travel._session", _qt)
	return _qr


func _session_q87() -> ValleySession:
	var s: Variant = host.get(&"session") if host != null and is_instance_valid(host) else null
	return s as ValleySession if s is ValleySession else null


func _world() -> ValleyWorld:
	var _qt := ValleyLife.QB()
	var _qr: ValleyWorld = _world_q87()
	ValleyLife.QE("valley_road_travel._world", _qt)
	return _qr


func _world_q87() -> ValleyWorld:
	var w: Variant = host.get(&"world") if host != null else null
	return w as ValleyWorld if w is ValleyWorld and is_instance_valid(w) else null


func local_slot() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = local_slot_q87()
	ValleyLife.QE("valley_road_travel.local_slot", _qt)
	return _qr


func local_slot_q87() -> int:
	return int(host.get(&"local_slot")) if host != null else 0


func _player_pos() -> Variant:
	var _qt := ValleyLife.QB()
	var _qr: Variant = _player_pos_q87()
	ValleyLife.QE("valley_road_travel._player_pos", _qt)
	return _qr


func _player_pos_q87() -> Variant:
	var a: Variant = host.get(&"player_actor") if host != null else null
	return (a as Node3D).global_position if a is Node3D and is_instance_valid(a) else null


func _enc() -> ValleyCombatEncounters:
	var _qt := ValleyLife.QB()
	var _qr: ValleyCombatEncounters = _enc_q87()
	ValleyLife.QE("valley_road_travel._enc", _qt)
	return _qr


func _enc_q87() -> ValleyCombatEncounters:
	var e: Variant = host.get(&"combat_encounters") if host != null else null
	return e as ValleyCombatEncounters if e is ValleyCombatEncounters and is_instance_valid(e) else null


func _here(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _here_q87(slot)
	ValleyLife.QE("valley_road_travel._here", _qt)
	return _qr


func _here_q87(slot: int) -> int:
	var s := _session()
	return int(s.slot_locations.get(slot, s.active_settlement_id)) if s != null else 0


func purse_of(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = purse_of_q87(slot)
	ValleyLife.QE("valley_road_travel.purse_of", _qt)
	return _qr


func purse_of_q87(slot: int) -> int:
	var s := _session()
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return 0
	if s.purse != null:
		s.purse.reconcile(slot)
	return s.surfaces.coin_of(slot)


func _purse_move(slot: int, delta: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _purse_move_q87(slot, delta)
	ValleyLife.QE("valley_road_travel._purse_move", _qt)
	return _qr


func _purse_move_q87(slot: int, delta: int) -> bool:
	var s := _session()
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return false
	if delta < 0 and purse_of(slot) < -delta:
		return false
	s.surfaces.credit_coin(slot, delta)
	if s.purse != null:
		s.purse.reconcile(slot)
	return true


func _pay(slot: int, to: StringName, amount: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _pay_q87(slot, to, amount)
	ValleyLife.QE("valley_road_travel._pay", _qt)
	return _qr


func _pay_q87(slot: int, to: StringName, amount: int) -> bool:
	var s := _session()
	if amount <= 0:
		return true
	if s == null or purse_of(slot) < amount:
		return false
	var err := s.surfaces.submit(slot, &"pay", {"to": to, "amount": amount})
	if err != "":
		return false
	s.surfaces.flush()
	if s.purse != null:
		s.purse.reconcile(slot)
	return true


func _wound(slot: int, hp: int) -> void:
	var _qt := ValleyLife.QB()
	_wound_q87(slot, hp)
	ValleyLife.QE("valley_road_travel._wound", _qt)


func _wound_q87(slot: int, hp: int) -> void:
	var s := _session()
	if s == null or hp <= 0 or not s.surfaces.has_player(slot):
		return
	var cur := int(s.surfaces.player_state(slot).get("hp", 100))
	s.surfaces.set_hp(slot, maxi(1, cur - hp))


func _fine(slot: int, jurisdiction: String, amount: int, reason: String) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _fine_q87(slot, jurisdiction, amount, reason)
	ValleyLife.QE("valley_road_travel._fine", _qt)
	return _qr


func _fine_q87(slot: int, jurisdiction: String, amount: int, reason: String) -> bool:
	var s := _session()
	if s == null or amount <= 0 or not s.surfaces.has_player(slot):
		return false
	var err := s.surfaces.submit(slot, &"issue_fine", {"jurisdiction": jurisdiction, "amount": mini(amount, ValleySurfaces.MAX_FINE), "reason": reason})
	s.surfaces.flush()
	return err == ""


func _journal(slot: int, title: String, body: String) -> void:
	var _qt := ValleyLife.QB()
	_journal_q87(slot, title, body)
	ValleyLife.QE("valley_road_travel._journal", _qt)


func _journal_q87(slot: int, title: String, body: String) -> void:
	var s := _session()
	if s == null or not s.surfaces.has_player(slot):
		return
	s.surfaces.submit(slot, &"add_journal", {"kind": &"road", "title": title, "body": body})
	s.surfaces.flush()


func _toast(line: String) -> void:
	var _qt := ValleyLife.QB()
	_toast_q87(line)
	ValleyLife.QE("valley_road_travel._toast", _qt)


func _toast_q87(line: String) -> void:
	var h: Variant = host.get(&"hud") if host != null else null
	if line != "" and h != null and is_instance_valid(h) and (h as Object).has_method(&"show_toast"):
		(h as Object).call(&"show_toast", line)


func _faction_deed(slot: int, deed: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _faction_deed_q87(slot, deed)
	ValleyLife.QE("valley_road_travel._faction_deed", _qt)
	return _qr


func _faction_deed_q87(slot: int, deed: String) -> Dictionary:
	var eco := ValleyEconomyBinding.of(host)
	return eco.caravans._faction_deed(slot, deed) if eco != null and eco.caravans != null else {}


# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	var _qt := ValleyLife.QB()
	_process_q87(dt)
	ValleyLife.QE("valley_road_travel._process", _qt)


func _process_q87(dt: float) -> void:
	_accum += dt
	if _accum < TICK_S:
		return
	_accum = 0.0
	tick()


## The 0.25 s step: places on the current ground, the road's fights, loans gone to default.
func tick() -> void:
	var _qt := ValleyLife.QB()
	tick_q87()
	ValleyLife.QE("valley_road_travel.tick", _qt)


func tick_q87() -> void:
	if host == null or not bool(host.get(&"_ready_done")):
		return
	_hook_session()
	ensure_places()
	_tick_posts()
	var slot := local_slot()
	_tick_fight(slot)
	check_defaults(slot)


func ensure_places() -> ValleyTravelPlaces:
	var _qt := ValleyLife.QB()
	var _qr: ValleyTravelPlaces = ensure_places_q87()
	ValleyLife.QE("valley_road_travel.ensure_places", _qt)
	return _qr


func ensure_places_q87() -> ValleyTravelPlaces:
	var w := _world()
	if w == null or w.landscape == null or not ThemeTown.runs("road_travel"):      # B5: the default town's counting house and ferry
		return null
	var tp := ValleyTravelPlaces.ensure(host)
	if not tp.is_built_for(w):
		tp.build(w)
	return tp


# ------------------------------------------------------------------ the interact rule

## InteractPick candidates: the counting house, the ferry landing, and the slot's party on the road.
func interact_candidates(pos: Vector3) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = interact_candidates_q87(pos)
	ValleyLife.QE("valley_road_travel.interact_candidates", _qt)
	return _qr


func interact_candidates_q87(pos: Vector3) -> Array:
	var out: Array = []
	var tp := ensure_places()
	if tp != null:
		var near := tp.nearest(pos)
		if not near.is_empty():
			var key := "bank_prompt" if String(near["mech"]) == "counting_house" else "ferry_prompt"
			out.append({"id": "travel:" + String(near["id"]), "kind": "w_travel", "ref": String(near["mech"]),
				"pos": Vector3((near["use"] as Vector3).x, pos.y, (near["use"] as Vector3).z), "reach": ValleyTravelPlaces.INTERACT_RADIUS_M,
				"fixed": true, "prompt": "[@interact] " + word(key)})
	var post := town_post(_post_near(pos))
	if not post.is_empty():
		out.append({"id": "travel:post:%d" % int(post["idx"]), "kind": "w_travel", "ref": "road_post",
			"pos": Vector3((post["pos"] as Vector3).x, pos.y, (post["pos"] as Vector3).z), "reach": ValleyTravelPlaces.INTERACT_RADIUS_M,
			"fixed": true, "prompt": "[@interact] " + word("post_prompt")})
	var p: Dictionary = pending.get(local_slot(), {})
	if not p.is_empty() and String(p.get("stage", "")) == "open":
		var at: Vector3 = p["pos"]
		if Vector2(at.x - pos.x, at.z - pos.z).length() <= float(cfg("trip").get("party_reach_m", 5.0)):
			out.append({"id": "travel:road", "kind": "w_travel", "ref": "road", "pos": Vector3(at.x, pos.y, at.z),
				"reach": float(cfg("trip").get("party_reach_m", 5.0)), "fixed": false,
				"prompt": "[@interact] " + word("party_prompt_" + String(p["kind"]))})
	return out


## Uses a candidate from interact_candidates. True when a card opened.
func interact(t: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = interact_q87(t)
	ValleyLife.QE("valley_road_travel.interact", _qt)
	return _qr


func interact_q87(t: Dictionary) -> bool:
	var slot := local_slot()
	match String(t.get("ref", "")):
		"counting_house":
			return bool(open_bank(slot).get("ok", false))
		"ferry_landing":
			return bool(open_ferry(slot).get("ok", false))
		"road_post":
			return bool(open_post(slot).get("ok", false))
		"road":
			return bool(open_road(slot).get("ok", false))
	return false


# ------------------------------------------------------------------ the towns' road posts (the country on)

const POST_ASIDE_M := 3.0      # from the middle of the road the traveller arrives on
const POST_DRAW_M := 220.0
const POST_PROP := "waystone_wayfarer"


## The road post of the country's town `idx`: {idx, pos (its foot), use (where it is read from), yaw}; {} for Belorgard
## (its wayfarers' waystone is the post) and with the country off.
func town_post(idx: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = town_post_q87(idx)
	ValleyLife.QE("valley_road_travel.town_post", _qt)
	return _qr


func town_post_q87(idx: int) -> Dictionary:
	var w := _world()
	if w == null or w.region == null or idx < 0 or idx == w.built_hamlet_idx or not w.hamlet_in_country(idx):
		return {}
	var use := w.hamlet_arrival(idx)
	var c: Vector2 = RegionPlaces.by_idx(w.hamlet_places, idx)["pos"]
	var out_dir := Vector3(use.x - c.x, 0.0, use.z - c.y).normalized()
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	for sgn: float in [1.0, -1.0]:                # the dry side of the road
		var at := use + side * sgn * POST_ASIDE_M
		at.y = w.ground_y_at(at.x, at.z)
		if w.query_water_y(at) < at.y + 0.1 or sgn < 0.0:
			return {"idx": idx, "pos": at, "use": at - side * sgn * 1.4, "yaw": atan2(-side.x * sgn, -side.z * sgn)}
	return {}


func _post_near(pos: Vector3) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _post_near_q87(pos)
	ValleyLife.QE("valley_road_travel._post_near", _qt)
	return _qr


func _post_near_q87(pos: Vector3) -> int:
	var w := _world()
	return w.hamlet_index_at(pos) if w != null and w.region != null else -1


## The stone itself, drawn only near the player (the same stone as Belorgard's wayfarers' waystone).
func _tick_posts() -> void:
	var _qt := ValleyLife.QB()
	_tick_posts_q87()
	ValleyLife.QE("valley_road_travel._tick_posts", _qt)


func _tick_posts_q87() -> void:
	var w := _world()
	if w != _posts_world:
		for n: Variant in _post_nodes.values():
			if n is Node and is_instance_valid(n):
				(n as Node).queue_free()
		_post_nodes.clear()
		_posts_world = w
	var pp: Variant = _player_pos()
	if w == null or w.region == null or not (pp is Vector3) or DisplayServer.get_name() == "headless":
		return
	var idx := _post_near(pp)
	if _post_nodes.has(idx):
		return
	var post := town_post(idx)
	if post.is_empty() or (post["pos"] as Vector3).distance_to(pp) > POST_DRAW_M:
		return
	var me := AiVoxelModels.merged(ValleyGroundedProps.parts_of(POST_PROP))
	if me == null:
		return
	var mi := MeshInstance3D.new()
	mi.name = "RoadPost_%d" % idx
	mi.mesh = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D(Basis(Vector3.UP, float(post["yaw"])), post["pos"])
	_post_nodes[idx] = mi


func open_post(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_post_q87(slot)
	ValleyLife.QE("valley_road_travel.open_post", _qt)
	return _qr


func open_post_q87(slot: int) -> Dictionary:
	var c := waystone_card(slot)
	var choices: Array[Dictionary] = []
	choices.append_array(c["choices"])
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	var s := _session()
	_present("post", slot, {"title": word("post_title", {"place": s.settlement_name(_here(slot))}), "subtitle": "", "body": word("post_body"),
		"facts": c["facts"], "choices": choices, "realm_material": "forge_iron"})
	return {"ok": true}


# ------------------------------------------------------------------ the card

func _present(kind: String, slot: int, spec: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_q87(kind, slot, spec)
	ValleyLife.QE("valley_road_travel._present", _qt)
	return _qr


func _present_q87(kind: String, slot: int, spec: Dictionary) -> Dictionary:
	if _card == null or not is_instance_valid(_card):
		_card = InteractionCardPresenter.new()
		_card.name = "RoadTravelCard"
		add_child(_card)
		_card.choice_selected.connect(_on_choice)
		_card.dismissed.connect(_on_dismissed)
	_card.bind(host.get(&"hud_orchestrator") if host != null else null, slot)
	_card_kind = kind
	_card_slot = slot
	last_card = spec.duplicate(true)
	last_card["kind"] = kind
	var res := _card.present(spec)
	if host != null and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)
	return res


func is_card_open() -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = is_card_open_q87()
	ValleyLife.QE("valley_road_travel.is_card_open", _qt)
	return _qr


func is_card_open_q87() -> bool:
	return _card != null and is_instance_valid(_card) and _card.is_open()


func close_card() -> void:
	var _qt := ValleyLife.QB()
	close_card_q87()
	ValleyLife.QE("valley_road_travel.close_card", _qt)


func close_card_q87() -> void:
	if is_card_open():
		_card.dismiss()


func _on_dismissed() -> void:
	var _qt := ValleyLife.QB()
	_on_dismissed_q87()
	ValleyLife.QE("valley_road_travel._on_dismissed", _qt)


func _on_dismissed_q87() -> void:
	_card_kind = ""
	if host != null and is_instance_valid(host) and host.has_method(&"sync_modal_input_state"):
		host.call(&"sync_modal_input_state", true)


func _on_choice(choice_id: String) -> void:
	var _qt := ValleyLife.QB()
	_on_choice_q87(choice_id)
	ValleyLife.QE("valley_road_travel._on_choice", _qt)


func _on_choice_q87(choice_id: String) -> void:
	var slot := _card_slot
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
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = destinations_q87(slot)
	ValleyLife.QE("valley_road_travel.destinations", _qt)
	return _qr


func destinations_q87(slot: int) -> Array[Dictionary]:
	var s := _session()
	var out: Array[Dictionary] = []
	if s == null or s.valley_map == null:
		return out
	var w := _world()
	var hams: Array = s.valley_map.hamlets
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
	if hams.any(func(h2: Dictionary) -> bool: return String(h2.get("part", "")) == "city"):      # a wide country has a dozen: the nearest first
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var da := float((a["plan"] as Dictionary).get("distance_km", 0.0))
			var db := float((b["plan"] as Dictionary).get("distance_km", 0.0))
			return da < db if da != db else int(a["idx"]) < int(b["idx"]))
	return out


## The wayfarers' waystone's travel lines for the slot: {facts, choices} (ValleyPillarHub merges them in).
func waystone_card(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = waystone_card_q87(slot)
	ValleyLife.QE("valley_road_travel.waystone_card", _qt)
	return _qr


func waystone_card_q87(slot: int) -> Dictionary:
	var facts: Array[Dictionary] = []
	var choices: Array[Dictionary] = []
	var shut := roads_shut()
	if shut != "":
		facts.append({"k": word("trip_fact_k"), "v": shut})
		return {"facts": facts, "choices": choices}
	var dests := destinations(slot)
	facts.append({"k": word("trip_fact_k"), "v": word("trip_fact_v", {"count": dests.size()})})
	var great := great_place(slot)
	if great != "":
		facts.append({"k": word("great_k"), "v": great})
	var busy := _busy(slot)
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
	return {"facts": facts, "choices": choices}


# ------------------------------------------------------------------ cloud WE: the weather on the way

const GUIDE_SUFFIX := "_guide"


## Why the way is longer than it was: " The road is deep in mud: 7 hours, where 5.5 would do in dry weather."
static func slow_words(s: Object, way: Dictionary, hours: float, dry: float, rider: StringName) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = slow_words_q87(s, way, hours, dry, rider)
	ValleyLife.QE("valley_road_travel.slow_words", _qt)
	return _qr


static func slow_words_q87(s: Object, way: Dictionary, hours: float, dry: float, rider: StringName) -> String:
	var out := ""
	if int(way["round"]) != 0:
		out += word("way_round", {"by": String(s.call(&"settlement_name", int(way["round"])))})
	elif way["state"] == &"hard":
		out += word("pass_hard")
	elif way["state"] == &"shut":
		out += word("pass_guided")
	if hours > dry:
		var why := WeatherActs.pace_why(s, rider)
		out += word("way_slow_%s" % (String(why) if why != &"" else "any"), {"hours": snappedf(hours, 0.5), "dry": snappedf(dry, 0.5)})
	return out


## What the map says of the way to `sid` now: {shut: why nobody goes ("" when they do), slow: why it is long}.
func way_said(slot: int, sid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = way_said_q87(slot, sid)
	ValleyLife.QE("valley_road_travel.way_said", _qt)
	return _qr


func way_said_q87(slot: int, sid: int) -> Dictionary:
	var s := _session()
	if s == null:
		return {}
	var plan := s.plan_settlement_travel(slot, sid, "trot")
	return {"shut": String(plan.get("why", "")), "slow": String(plan.get("slow_why", "")).strip_edges()}


## The two lines of a town behind a shut pass: the way that is shut, with the reason, and the guide's offer.
func _shut_choices(slot: int, d: Dictionary, busy: bool) -> Array[Dictionary]:
	var _qt := ValleyLife.QB()
	var _qr: Array[Dictionary] = _shut_choices_q87(slot, d, busy)
	ValleyLife.QE("valley_road_travel._shut_choices", _qt)
	return _qr


func _shut_choices_q87(slot: int, d: Dictionary, busy: bool) -> Array[Dictionary]:
	var g: Dictionary = (d["plan"] as Dictionary).get("guide", {})
	var out: Array[Dictionary] = [{"id": TRIP_PREFIX + str(int(d["idx"])), "text": word("trip_shut_offer", {"to": String(d["name"])}),
		"hint": String((d["plan"] as Dictionary).get("why", "")), "enabled": false}]
	if bool(g.get("ok", false)):
		var price := guide_price(g)
		var poor := purse_of(slot) < price
		out.append({"id": TRIP_PREFIX + str(int(d["idx"])) + GUIDE_SUFFIX,
			"text": word("guide_offer", {"to": String(d["name"]), "price": price, "hours": snappedf(float(g["travel_hours"]), 0.5)}),
			"hint": word("trip_busy") if busy else word("guide_poor", {"price": price}) if poor
				else word("guide_hint", {"n": roundi(1.0 / maxf(0.01, _pass_num("guide_lost", 0.15))), "risk": roundi(float(g.get("encounter_chance", 0.0)) * 100.0)}),
			"enabled": not busy and not poor})
	return out


static func _pass_num(key: String, d: float) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _pass_num_q87(key, d)
	ValleyLife.QE("valley_road_travel._pass_num", _qt)
	return _qr


static func _pass_num_q87(key: String, d: float) -> float:
	return float((WeatherActs.rules().get("pass", {}) as Dictionary).get(key, d))


static func guide_price(plan: Dictionary) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = guide_price_q87(plan)
	ValleyLife.QE("valley_road_travel.guide_price", _qt)
	return _qr


static func guide_price_q87(plan: Dictionary) -> int:
	return roundi(_pass_num("guide_cp", 40.0) + _pass_num("guide_cp_per_km", 2.0) * float(plan.get("distance_km", 0.0)))


## Whether the guide loses the way in the drifts on the trip begun at `tick` (hours more and a chilled traveller).
static func guide_loses(world_seed: int, slot: int, tick: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = guide_loses_q87(world_seed, slot, tick)
	ValleyLife.QE("valley_road_travel.guide_loses", _qt)
	return _qr


static func guide_loses_q87(world_seed: int, slot: int, tick: int) -> bool:
	return RealmRng.draw_f01(world_seed, STREAM_KEY_ROAD ^ slot, RealmRng.STREAM_TRV_WEATHER, tick, 7) < _pass_num("guide_lost", 0.15)


## What the post says of the greatest place of these parts (the wide country; "" elsewhere): the city and its quarter, or that there is
## none and which place comes nearest to one, carved by whoever rules here (TownWorld.facts' `rule`).
func great_place(slot: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = great_place_q87(slot)
	ValleyLife.QE("valley_road_travel.great_place", _qt)
	return _qr


func great_place_q87(slot: int) -> String:
	var s := _session()
	if s == null:
		return ""
	var road := TownWorld.road_facts(s, _here(slot))
	if road.is_empty():
		return ""
	if bool(road["far_here"]):
		return word("great_here" if bool(road["far_real"]) else "great_none_here", {"city": String(road["far_city"])})
	var key := "great_city"
	if not bool(road["far_real"]):
		key = "great_none_%s" % String(TownWorld.of_session(s).get("rule", "crown"))
		if not (cfg("words") as Dictionary).has(key):
			key = "great_none_crown"
	return word(key, {"city": String(road["far_city"]), "way": String(road["far_way"])})


## Cloud W (AUDIT_2, trader): the hour a trip of `hours` begun now ends, and whether the stalls are shut then.
func arrive_word(hours: float, pace := 1.0) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = arrive_word_q87(hours, pace)
	ValleyLife.QE("valley_road_travel.arrive_word", _qt)
	return _qr


func arrive_word_q87(hours: float, pace := 1.0) -> String:
	var at := posmod(ValleyOrientation.visible_minute(host) + _trip_minutes(hours, pace), 1440)
	var shut: bool = not ValleyDeedsPresenter.stalls_kept_at(at)
	return word("trip_arrive_shut" if shut else "trip_arrive", {"clock": "%02d:%02d" % [at / 60, at % 60]})


## The minutes a trip of `hours` takes on the clock (the card's hours, never less than min_minutes).
func _trip_minutes(hours: float, pace := 1.0) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _trip_minutes_q87(hours, pace)
	ValleyLife.QE("valley_road_travel._trip_minutes", _qt)
	return _qr


func _trip_minutes_q87(hours: float, pace := 1.0) -> int:
	return maxi(int(cfg("trip").get("min_minutes", 30)), roundi(hours * 60.0 / pace))


## Cloud W (AUDIT_2 #3): what the goods carried for sale are worth at the stalls here (market goods only: tools,
## gear and coin are not cargo). Read by ValleySession.plan_settlement_travel for the road's danger.
static func cargo_worth(s: Object, slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = cargo_worth_q87(s, slot)
	ValleyLife.QE("valley_road_travel.cargo_worth", _qt)
	return _qr


static func cargo_worth_q87(s: Object, slot: int) -> int:
	var sf: ValleySurfaces = s.get(&"surfaces") as ValleySurfaces if s != null else null
	if sf == null or not sf.has_player(slot):
		return 0
	var total := 0
	for g: Variant in (cfg("cargo_risk").get("goods", []) as Array):
		var gsn := StringName(String(g))
		var n := sf.goods_of(slot, gsn)
		if n > 0:
			total += n * sf.sell_price(gsn)
	return total


## Cloud W (AUDIT_2 #3): the share of the carried cargo that men on the road take with their toll: good -> units
## (bandits.cargo_share_bp of each cargo good, rounded up).
func cargo_take(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = cargo_take_q87(slot)
	ValleyLife.QE("valley_road_travel.cargo_take", _qt)
	return _qr


func cargo_take_q87(slot: int) -> Dictionary:
	var out := {}
	var s := _session()
	if s == null or s.surfaces == null or not s.surfaces.has_player(slot):
		return out
	var share := int(cfg("bandits").get("cargo_share_bp", 0))
	if share <= 0:
		return out
	for g: Variant in (cfg("cargo_risk").get("goods", []) as Array):
		var n := s.surfaces.goods_of(slot, StringName(String(g)))
		if n > 0:
			out[String(g)] = mini(n, int(ceil(float(n) * float(share) / 10000.0)))
	return out


static func cargo_take_words(take: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = cargo_take_words_q87(take)
	ValleyLife.QE("valley_road_travel.cargo_take_words", _qt)
	return _qr


static func cargo_take_words_q87(take: Dictionary) -> String:
	var parts: Array[String] = []
	var ks := take.keys()
	ks.sort()
	for g: Variant in ks:
		parts.append("%d %s" % [int(take[g]), ValleySurfaces.display_name(StringName(String(g))).to_lower()])
	return ", ".join(parts)


## Takes the goods out of the pack (the one purse's goods; the ledger follows on reconcile). Returns the words.
func _give_cargo(slot: int, take: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _give_cargo_q87(slot, take)
	ValleyLife.QE("valley_road_travel._give_cargo", _qt)
	return _qr


func _give_cargo_q87(slot: int, take: Dictionary) -> String:
	var s := _session()
	if s == null or take.is_empty():
		return ""
	for g: Variant in take:
		s.surfaces.credit_goods(slot, StringName(String(g)), -int(take[g]))
	if s.purse != null:
		s.purse.reconcile(slot)
	return cargo_take_words(take)


## Audit 1 item 5: a price the trader can learn before the trip. For the good in the pack that sells best there
## (else the good dearest there), what a unit fetches at that town's stalls and here. AUDIT_2 #3 (cloud W): "here" is
## the stall's price now (the market the player stands in, with what he sold or bought today), "there" the board of
## that town with the glut or dearth he left there (ValleyLand.town_mult_bp). "" when neither board is known.
## Then what is worth carrying there: the good that fetches most above what it costs at the stalls here, if any does
## (towns stand at different prices since the Chronicle's no longer all open at their ceiling; NOTE_W_PRICES). In a town of the
## country "here" is that town's own stalls, and only what one of them lays out and still has is worth a word.
func price_word(slot: int, sid: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = price_word_q87(slot, sid)
	ValleyLife.QE("valley_road_travel.price_word", _qt)
	return _qr


func price_word_q87(slot: int, sid: int) -> String:
	var s := _session()
	if s == null or s.surfaces == null:
		return ""
	var there := s.price_board(sid)
	var here := s.price_board(_here(slot))
	var land: ValleyLand = ValleyLand.of(host) if host != null else null
	var shelf := _shelf(_here(slot))
	var mid := StringName(shelf.get("market", &""))
	var home := {}
	for r: Dictionary in (here.get("goods", []) as Array):
		home[String(r["theme_id"])] = r
	var best := {}
	var best_d := -1000000
	var carried := false
	var bring := {}
	var bring_d := 0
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
	if best.is_empty():
		return ""
	return word("trip_price_word", best) + (word("trip_bring_word", bring) if not bring.is_empty() else "")


var _shelf_was: Array = [-1, 0, {}]      # one card asks for every trip on it: [frame, settlement, what was found]


## What the stalls of the country's town `sid` sell (SettlementServices.shelves_of), {} at Belorgard's.
func _shelf(sid: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _shelf_q87(sid)
	ValleyLife.QE("valley_road_travel._shelf", _qt)
	return _qr


func _shelf_q87(sid: int) -> Dictionary:
	var f := Engine.get_process_frames()
	if int(_shelf_was[0]) != f or int(_shelf_was[1]) != sid:
		var s := _session()
		_shelf_was = [f, sid, SettlementServices.shelves_of(host, sid, s.chronicle, s) if host != null and SettlementServices.design_of(host) != null else {}]
	return _shelf_was[2]


func _busy(slot: int) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = _busy_q87(slot)
	ValleyLife.QE("valley_road_travel._busy", _qt)
	return _qr


func _busy_q87(slot: int) -> bool:
	var p: Dictionary = pending.get(slot, {})
	return not p.is_empty() and String(p.get("stage", "")) in ["open", "fight"]


## Runs a waystone card choice "trip_<hamlet index>".
func perform_trip(choice_id: String, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = perform_trip_q87(choice_id, slot)
	ValleyLife.QE("valley_road_travel.perform_trip", _qt)
	return _qr


func perform_trip_q87(choice_id: String, slot: int) -> Dictionary:
	var mode := "guide" if choice_id.ends_with(GUIDE_SUFFIX) else "road"
	var idx_s := choice_id.trim_suffix(GUIDE_SUFFIX).substr(TRIP_PREFIX.length())
	if not idx_s.is_valid_int():
		return _done({"ok": false, "error": "bad trip choice"})
	# Deferred: the card's button is still emitting, and the trip rebuilds the ground the card stands on.
	call_deferred(&"travel", slot, int(idx_s), mode)
	return {"ok": true, "deferred": true}


## Travels the slot to the valley's hamlet `idx` by `mode` ("road" | "ferry"). See the class notes.
func travel(slot: int, idx: int, mode: String = "road") -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = travel_q87(slot, idx, mode)
	ValleyLife.QE("valley_road_travel.travel", _qt)
	return _qr


func travel_q87(slot: int, idx: int, mode: String = "road") -> Dictionary:
	var s := _session()
	var w := _world()
	if s == null or w == null:
		return _done({"ok": false, "error": "no session"})
	if roads_shut() != "":
		return _done({"ok": false, "error": roads_shut()})
	if _busy(slot):
		return _done({"ok": false, "error": word("trip_busy")})
	var hams: Array = s.valley_map.hamlets
	if idx < 0 or idx >= hams.size():
		return _done({"ok": false, "error": "no such place"})
	if w.region != null and not w.hamlet_in_country(idx):
		return _done({"ok": false, "error": word("trip_refused", {"why": ScreenWords.w("valley.road_travel.outside_the_open_country")})})
	var h: Dictionary = hams[idx]
	var sid := int(h["settlement_id"])
	var plan := s.plan_settlement_travel(slot, sid, "trot", mode)
	if String(plan.get("pass", "")) == "shut":
		return _done({"ok": false, "error": String(plan["why"]), "pass": "shut"})
	if not bool(plan.get("ok", false)):
		return _done({"ok": false, "error": word("trip_refused", {"why": String(plan.get("error", ""))})})
	var fare := 0
	var hours := float(plan["travel_hours"])
	if mode == "ferry":
		var fs := ferry_status(slot)
		if not bool(fs.get("open", false)):
			return _done({"ok": false, "error": String(fs.get("why", ""))})
		fare = int(fs["fare"])
		hours = float(fs["hours"])
		if not _pay(slot, &"ferry", fare):
			return _done({"ok": false, "error": word("ferry_cant_pay", {"fare": fare})})
	var lost := false
	if mode == "guide" and String(plan["pass"]) == "guide":
		fare = guide_price(plan)
		if not _pay(slot, &"guide", fare):
			return _done({"ok": false, "error": word("guide_poor", {"price": fare})})
		lost = guide_loses(s.world_seed, slot, int(s.chronicle.call(&"get_tick")))
		if lost:
			hours += _pass_num("guide_lost_hours", 6.0)
	var from_id := int(plan["from_id"])
	var home_board := s.price_board(from_id)
	# cloud SK: athletics on the walked roads (alone on foot, or the pace of a war band you lead).
	var pace := _pace_of(slot, plan, mode)
	var minutes := _trip_minutes(hours, pace)
	var clk := _advance_clock(minutes)
	var cmd := s.submit_sim_command(slot, &"travel_settlement", {"to_settlement_id": sid, "gait": "trot", "advance_chronicle": false, "mode": mode})
	if not bool(cmd.get("ok", false)):
		if fare > 0:
			_purse_move(slot, fare)
		return _done({"ok": false, "error": String(cmd.get("error", "")), "cmd": cmd})
	var res: Dictionary = cmd.get("result", {})
	# The walked world: the destination's ground, the body set down on the road in.
	host.call(&"_travel_to_hamlet", idx, false)
	var arrive := _arrival_point(idx)
	var hc := host.get(&"hud_orchestrator") as Object
	if hc != null and hc.has_method(&"close_screens"):
		hc.call(&"close_screens")
	var enc := String(res.get("encounter", "none"))
	var out := {"ok": true, "mode": mode, "from_id": from_id, "to_id": sid, "to_idx": idx,
		"from_name": String(plan["from_name"]), "to_name": String(plan["to_name"]), "hours": snappedf(hours, 0.5), "minutes": minutes,
		"tick_from": int(clk["from"]), "tick_to": int(clk["to"]), "encounter": enc, "fare_cp": fare,
		"date": date_said(int(clk["to"])), "arrival_notices": (res.get("arrival_notices", []) as Array).duplicate(true)}
	out["news"] = _news(slot, out, home_board)
	if lost:
		out["lost"] = true
		s.needs.chill(slot, 60.0)
		(out["news"] as Dictionary)["lead"] = word("guide_lost") + " " + String((out["news"] as Dictionary)["lead"])
	_note_trip(slot, {"mode": mode, "fare_cp": fare, "encounter_outcome": "none" if enc == "none" else "met"})
	host.call(&"save_the_arrival")      # where he stands now: Continue wakes him on this road
	# Cloud Z: the wild director (cloud Y) chose who is met; its kinds map onto the road scenes staged here.
	var stage := String(cfg("director_stage").get(enc, enc))
	if enc != "none" and stage in ENCOUNTER_KINDS:
		out["stage"] = stage
	last_trip = out.duplicate(true)   # the trip as the card and the tests read it (with the staged scene, if any; as fb9c58bb)
	if out.has("stage"):
		_stage(slot, stage, out, arrive)
		open_road(slot)
	else:
		_present_news(slot, out, String(res.get("encounter_text", "")))
	return _done(out)


## Cloud SK: how much faster than the plan a road trip goes on foot (the athletics tree: "self" alone, "band" when
## leading a war band; 1.0 mounted, by ferry or with no book). The trip's minutes are divided by it.
static func road_pace(book: SkillBook, slot: int, leading_band: bool, mounted: bool, mode: String) -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = road_pace_q87(book, slot, leading_band, mounted, mode)
	ValleyLife.QE("valley_road_travel.road_pace", _qt)
	return _qr


static func road_pace_q87(book: SkillBook, slot: int, leading_band: bool, mounted: bool, mode: String) -> float:
	if book == null or mounted or mode != "road":
		return 1.0
	return book.fx(slot, "athletics.road_mult", "band" if leading_band else "self")


## The pace of `slot`'s trip by `plan` (road_pace): what the card promises and what the trip takes are one number.
func _pace_of(slot: int, plan: Dictionary, mode := "road") -> float:
	var _qt := ValleyLife.QB()
	var _qr: float = _pace_of_q87(slot, plan, mode)
	ValleyLife.QE("valley_road_travel._pace_of", _qt)
	return _qr


func _pace_of_q87(slot: int, plan: Dictionary, mode := "road") -> float:
	var s := _session()
	if s == null:
		return 1.0
	var band := s.get_meta(WarBandSave.META) as WarBand if s.has_meta(WarBandSave.META) else null
	return road_pace(SkillBook.of(s), slot, band != null and not band.members(slot).is_empty(), bool(plan.get("mounted", false)), mode)


## Runs the living clock on `minutes` (day jobs, banks, estates, prices) and the sky with it, by the one way time is
## passed on purpose (ValleyOrientation.pass_minutes). It counts from the minute the player sees: the Chronicle's own
## tick stands up to an hour behind it and takes whole steps, so a trip counted from there lost up to an hour and a
## half ("3.5 h" took 2 h, AUDIT_2). Returns the visible minutes {from, to}.
func _advance_clock(minutes: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _advance_clock_q87(minutes)
	ValleyLife.QE("valley_road_travel._advance_clock", _qt)
	return _qr


func _advance_clock_q87(minutes: int) -> Dictionary:
	var s := _session()
	var t0 := ValleyOrientation.visible_minute(host)
	ValleyOrientation.pass_minutes(host, minutes)
	if not (host.get(&"living_clock") is LivingClock):
		s.advance_world_days(maxi(1, minutes / 1440))
	if s.has_method(&"flush_p5_day"):
		s.call(&"flush_p5_day")
	return {"from": t0, "to": t0 + minutes}


## Sets the body down by the wayfarers' stone, the road in (it stands where the road leaves the green). Returns
## {at: where the body stands, out: the road's direction away from the green}.
func _arrival_point(idx: int = -1) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _arrival_point_q87(idx)
	ValleyLife.QE("valley_road_travel._arrival_point", _qt)
	return _qr


func _arrival_point_q87(idx: int = -1) -> Dictionary:
	var w := _world()
	var a: Variant = host.get(&"player_actor")
	if w != null and w.region != null and idx >= 0 and idx != w.built_hamlet_idx and w.hamlet_in_country(idx):
		# The country is one world: LivingValley._travel_to_hamlet has set him down on that town's road, looking in. The
		# wayfarers' stone below is Belorgard's.
		var p := w.hamlet_arrival(idx)
		var c: Vector2 = RegionPlaces.by_idx(w.hamlet_places, idx)["pos"]
		var out_dir := Vector3(p.x - c.x, 0.0, p.z - c.y)
		return {"at": p, "out": out_dir.normalized() if out_dir.length() > 0.5 else Vector3(-1.0, 0.0, 0.0)}
	var stone: Variant = ValleyWaystoneStones.stone_of(host, TRAVEL_WAYSTONE)
	var base: Vector3 = stone if stone is Vector3 else (a as Node3D).global_position if a is Node3D else Vector3.ZERO
	var centre := Vector3(w.player_spawn.x, 0.0, w.player_spawn.z) if w != null else Vector3.ZERO
	var away := Vector3(base.x - centre.x, 0.0, base.z - centre.z)
	away = away.normalized() if away.length() > 0.5 else Vector3(-1.0, 0.0, 0.0)
	var side := Vector3(-away.z, 0.0, away.x)
	var at := base + side * float(cfg("trip").get("arrive_back_m", 2.0))
	if w != null:
		at.y = w.ground_y_at(at.x, at.z) + 0.05
		if a is RigActor and is_instance_valid(a):
			w.teleport_player(a as RigActor, at)
			(a as RigActor).face_yaw = atan2(away.x, away.z)
	return {"at": at, "out": away}


## The day a trip ends as people say it ("17 Ciderfall, Year 5"): the pause menu's words and the calendar's own months,
## with the day (the Chronicle's own date string has only its year and month).
static func date_said(tick: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = date_said_q87(tick)
	ValleyLife.QE("valley_road_travel.date_said", _qt)
	return _qr


static func date_said_q87(tick: int) -> String:
	return _PlayerWords.date_words(ChronicleFormat.format_tick_short(tick))


func _note_trip(slot: int, extra: Dictionary) -> void:
	var _qt := ValleyLife.QB()
	_note_trip_q87(slot, extra)
	ValleyLife.QE("valley_road_travel._note_trip", _qt)


func _note_trip_q87(slot: int, extra: Dictionary) -> void:
	var s := _session()
	var hist: Array = s.travel_history_by_slot.get(slot, [])
	if hist.is_empty():
		return
	(hist[hist.size() - 1] as Dictionary).merge(extra, true)


# ------------------------------------------------------------------ news on arrival

func _news(slot: int, trip: Dictionary, home_board: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _news_q87(slot, trip, home_board)
	ValleyLife.QE("valley_road_travel._news", _qt)
	return _qr


func _news_q87(slot: int, trip: Dictionary, home_board: Dictionary) -> Dictionary:
	var s := _session()
	var lead := word("news_water" if String(trip["mode"]) == "ferry" else "news_road",
		{"hours": trip["hours"], "from": String(trip["from_name"]), "date": String(trip["date"])})
	var heard: Array[String] = []
	for it_v: Variant in (trip.get("arrival_notices", []) as Array):
		if it_v is Dictionary:
			var it: Dictionary = it_v
			var line := String(it.get("text", it.get("title", it.get("headline", ""))))
			if line != "":
				heard.append(_PlayerWords.dated(line))
		if heard.size() >= 4:
			break
	if heard.is_empty():
		heard.append(word("news_none", {"to": String(trip["to_name"])}))
	var prices: Array[String] = []
	var here_board := s.price_board(int(trip["to_id"]))
	var home: Dictionary = {}
	for r: Dictionary in (home_board.get("goods", []) as Array):
		home[String(r["theme_id"])] = r
	var dear: Dictionary = {}
	var cheap: Dictionary = {}
	var dear_d := 0
	var cheap_d := 0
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
	var from_name := String(trip["from_name"])
	if not dear.is_empty():
		prices.append(word("news_price_dear", {"good": String(dear["good"]).to_lower(), "here": dear["here"], "home": dear["home"], "from": from_name}))
	if not cheap.is_empty():
		prices.append(word("news_price_cheap", {"good": String(cheap["good"]), "here": cheap["here"], "home": cheap["home"], "from": from_name}))
	return {"lead": lead, "heard": heard, "prices": prices}


func _present_news(slot: int, trip: Dictionary, road_line: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_news_q87(slot, trip, road_line)
	ValleyLife.QE("valley_road_travel._present_news", _qt)
	return _qr


func _present_news_q87(slot: int, trip: Dictionary, road_line: String) -> Dictionary:
	var n: Dictionary = trip.get("news", {})
	var facts: Array[Dictionary] = []
	var town_line := ValleyVillages.arrival_of(host)   # cloud Y: what he sees coming in, and who to ask for
	if town_line != "":
		facts.append({"k": String(trip["to_name"]), "v": town_line})
	if road_line != "":
		facts.append({"k": word("news_k_road"), "v": road_line})
	facts.append({"k": word("news_k_news"), "v": "\n".join(PackedStringArray(n.get("heard", [])))})
	if not (n.get("prices", []) as Array).is_empty():
		facts.append({"k": word("news_k_prices"), "v": "\n".join(PackedStringArray(n.get("prices", [])))})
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
	var _qt := ValleyLife.QB()
	_stage_q87(slot, kind, trip, arrive)
	ValleyLife.QE("valley_road_travel._stage", _qt)


func _stage_q87(slot: int, kind: String, trip: Dictionary, arrive: Dictionary) -> void:
	_clear_party(slot)
	var w := _world()
	var out_dir: Vector3 = arrive.get("out", Vector3(-1.0, 0.0, 0.0))
	var at: Vector3 = (arrive.get("at", Vector3.ZERO) as Vector3) + out_dir * float(cfg("trip").get("encounter_out_m", 10.0))
	if w != null:
		at = _dry_spot(w, at, out_dir)   # cloud Y: a party set down in a river could not be spoken to (wading wins E)
		at.y = w.ground_y_at(at.x, at.z)
	var p := {"kind": kind, "stage": "open", "to_id": int(trip["to_id"]), "to_name": String(trip["to_name"]),
		"from_name": String(trip["from_name"]), "pos": at, "fighters": [], "caravan": {}, "outcome": "", "lines": [],
		"trip": trip.duplicate(true), "key": int(trip["tick_to"])}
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
	pending[slot] = p


## `at`, or the nearest spot on dry ground round it (back toward the arrival first, then to either side).
static func _dry_spot(w: ValleyWorld, at: Vector3, out_dir: Vector3) -> Vector3:
	var _qt := ValleyLife.QB()
	var _qr: Vector3 = _dry_spot_q87(w, at, out_dir)
	ValleyLife.QE("valley_road_travel._dry_spot", _qt)
	return _qr


static func _dry_spot_q87(w: ValleyWorld, at: Vector3, out_dir: Vector3) -> Vector3:
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	for i in 13:
		var back := float((i + 1) / 2) * 1.5
		var sgn := 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
		for c: Vector3 in [at - out_dir * back, at - out_dir * back + side * sgn * back]:
			var g := w.ground_y_at(c.x, c.z)
			if w.query_water_y(Vector3(c.x, g, c.z)) < g + 0.1:
				return c
	return at


func _prop_node(what: String, at: Vector3, yaw: float) -> Node3D:
	var _qt := ValleyLife.QB()
	var _qr: Node3D = _prop_node_q87(what, at, yaw)
	ValleyLife.QE("valley_road_travel._prop_node", _qt)
	return _qr


func _prop_node_q87(what: String, at: Vector3, yaw: float) -> Node3D:
	if DisplayServer.get_name() == "headless":
		return null
	var parts: Array = []
	if what == "cart_raided":
		parts = ValleyGroundedProps.parts_of("cart_raided")
	else:
		for a_v: Variant in ((AiVoxelModels.doc().get("assemblies", {}) as Dictionary).get(what, []) as Array):
			var a := a_v as Dictionary
			var aat: Array = a["at"]
			parts.append({"model": String(a["model"]), "xf": Transform3D(Basis.IDENTITY, Vector3(float(aat[0]), float(aat[1]), float(aat[2])) * ValleyGroundedProps.S)})
	var me := AiVoxelModels.merged(parts)
	if me == null:
		return null
	var mi := MeshInstance3D.new()
	mi.name = "RoadParty_" + what
	mi.mesh = me
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_transform = Transform3D(Basis(Vector3.UP, yaw), at)
	return mi


func _spawn_bandits(slot: int, at: Vector3, out_dir: Vector3, n: int) -> Array:
	var _qt := ValleyLife.QB()
	var _qr: Array = _spawn_bandits_q87(slot, at, out_dir, n)
	ValleyLife.QE("valley_road_travel._spawn_bandits", _qt)
	return _qr


func _spawn_bandits_q87(slot: int, at: Vector3, out_dir: Vector3, n: int) -> Array:
	var enc := _enc()
	var w := _world()
	var ids: Array = []
	if enc == null:
		return ids
	var bc := cfg("bandits")
	var side := Vector3(-out_dir.z, 0.0, out_dir.x)
	var ws := _session().world_seed if _session() != null else 1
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
	return ids


func _pick_caravan(to_id: int, slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _pick_caravan_q87(to_id, slot)
	ValleyLife.QE("valley_road_travel._pick_caravan", _qt)
	return _qr


func _pick_caravan_q87(to_id: int, slot: int) -> Dictionary:
	var s := _session()
	var best: Dictionary = {}
	for c: Variant in s.chronicle.call(&"view").call(&"get_active_caravans"):
		if not (c is Dictionary):
			continue
		var cd: Dictionary = c
		if int(cd.get("destination", 0)) == to_id:
			return cd
		if best.is_empty() or int(cd.get("id", 0)) < int(best.get("id", 0)):
			best = cd
	if best.is_empty():
		best = {"id": 0, "destination": to_id, "troops": 1 + RealmRng.draw_int_range(s.world_seed, slot ^ to_id, RealmRng.STREAM_TRV_ENCOUNTER, STREAM_KEY_ROAD, 1, 0, 2)}
	return best


func _clear_party(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_clear_party_q87(slot)
	ValleyLife.QE("valley_road_travel._clear_party", _qt)


func _clear_party_q87(slot: int) -> void:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty():
		return
	var enc := _enc()
	if enc != null:
		for id: Variant in (p.get("fighters", []) as Array):
			enc.remove_battle_fighter(String(id))
	var n: Variant = p.get("node", null)
	if n is Node and is_instance_valid(n):
		(n as Node).queue_free()
	p["node"] = null
	p["fighters"] = []


## The road card for the slot's party (open while it stands).
func open_road(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_road_q87(slot)
	ValleyLife.QE("valley_road_travel.open_road", _qt)
	return _qr


func open_road_q87(slot: int) -> Dictionary:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty() or String(p["stage"]) != "open":
		return {"ok": false, "error": "nobody on the road"}
	var s := _session()
	var kind := String(p["kind"])
	var to := String(p["to_name"])
	var title := ""
	var body := ""
	var choices: Array[Dictionary] = []
	var facts: Array[Dictionary] = []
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
	if not (p["lines"] as Array).is_empty():
		facts.append({"k": word("news_k_road"), "v": "\n".join(PackedStringArray(p["lines"]))})
	_present("road", slot, {"title": title, "subtitle": to, "body": body, "facts": facts, "choices": choices, "realm_material": "forge_iron"})
	return {"ok": true, "kind": kind}


## What the caravan he has met owes him as lord of the land at either end of this road (ValleyManor.road_due), {} if nothing.
func _road_due(slot: int, p: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _road_due_q87(slot, p)
	ValleyLife.QE("valley_road_travel._road_due", _qt)
	return _qr


func _road_due_q87(slot: int, p: Dictionary) -> Dictionary:
	var m := ValleyManor.of(_session())
	return m.road_due(slot, int((p["trip"] as Dictionary).get("from_id", 0)), int(p["to_id"]), maxi(1, int((p["caravan"] as Dictionary).get("troops", 1)))) if m != null else {}


func _estate_name(due: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _estate_name_q87(due)
	ValleyLife.QE("valley_road_travel._estate_name", _qt)
	return _qr


func _estate_name_q87(due: Dictionary) -> String:
	return String((ValleyManor.of(_session()).sim.estates[int(due["eid"])] as Dictionary)["name"])


static func _top_cargo(cv: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _top_cargo_q87(cv)
	ValleyLife.QE("valley_road_travel._top_cargo", _qt)
	return _qr


static func _top_cargo_q87(cv: Dictionary) -> String:
	var best := ""
	var q := 0.0
	var man: Variant = cv.get("cargo_manifest", {})
	if man is Dictionary:
		var keys := (man as Dictionary).keys()
		keys.sort()
		for k: Variant in keys:
			if float((man as Dictionary)[k]) > q:
				q = float((man as Dictionary)[k])
				best = String(k)
	return best


## Runs a road card choice for the slot's party. Returns the outcome.
func road_act(slot: int, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = road_act_q87(slot, choice)
	ValleyLife.QE("valley_road_travel.road_act", _qt)
	return _qr


func road_act_q87(slot: int, choice: String) -> Dictionary:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty() or String(p["stage"]) != "open":
		close_card()
		return _done({"ok": false, "error": "nobody on the road"})
	var s := _session()
	var kind := String(p["kind"])
	var out := {"ok": true, "kind": kind, "choice": choice}
	var line := ""
	var finished := true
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
	if not finished:
		if line != "" and not (p["lines"] as Array).has(line):
			(p["lines"] as Array).append(line)
		open_road(slot)
		return _done(out)
	_finish(slot, String(out.get("outcome", choice)), line)
	return _done(out)


func _finish(slot: int, outcome: String, line: String) -> void:
	var _qt := ValleyLife.QB()
	_finish_q87(slot, outcome, line)
	ValleyLife.QE("valley_road_travel._finish", _qt)


func _finish_q87(slot: int, outcome: String, line: String) -> void:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty():
		return
	p["stage"] = "done"
	p["outcome"] = outcome
	_clear_party(slot)
	_note_trip(slot, {"encounter_outcome": outcome})
	if line != "":
		_journal(slot, word(String(p["kind"]).replace("road_bandits", "bandits").replace("caravan_merchant", "caravan").replace("patrol_watch", "patrol").replace("pilgrim_news", "pilgrim").replace("broken_wagon", "wagon") + "_title"), line)
	_present_news(slot, p["trip"] as Dictionary, word("news_road_line", {"line": line}) if line != "" else "")
	pending.erase(slot)


func _price_of(sid: int, good: String) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _price_of_q87(sid, good)
	ValleyLife.QE("valley_road_travel._price_of", _qt)
	return _qr


func _price_of_q87(sid: int, good: String) -> int:
	if good == "":
		return 0
	for r: Dictionary in (_session().price_board(sid).get("goods", []) as Array):
		if String(r["theme_id"]) == good:
			return int(r["shop_buy_cp"])
	return 0


func _market_line(sid: int, key: String, none_key: String, args: Dictionary) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _market_line_q87(sid, key, none_key, args)
	ValleyLife.QE("valley_road_travel._market_line", _qt)
	return _qr


func _market_line_q87(sid: int, key: String, none_key: String, args: Dictionary) -> String:
	for r: Dictionary in (_session().price_board(sid).get("goods", []) as Array):
		if String(r.get("band", "fair")) in ["dear", "scarce", "cheap", "glut"]:
			var a := args.duplicate()
			a.merge({"good": String(r["label"]).to_lower(), "band": String(r["band"]), "price": int(r["shop_buy_cp"])}, true)
			return word(key, a)
	return word(none_key, args)


func _pilgrim_news(slot: int, to_id: int) -> String:
	var _qt := ValleyLife.QB()
	var _qr: String = _pilgrim_news_q87(slot, to_id)
	ValleyLife.QE("valley_road_travel._pilgrim_news", _qt)
	return _qr


func _pilgrim_news_q87(slot: int, to_id: int) -> String:
	var lines: Array[String] = []
	for d: Dictionary in destinations(slot):
		if int(d["settlement_id"]) == to_id:
			continue
		var l := _market_line(int(d["settlement_id"]), "pilgrim_said", "", {"place": String(d["name"])})
		if l != "":
			lines.append(l)
		if lines.size() >= 2:
			break
	return " ".join(PackedStringArray(lines)) if not lines.is_empty() else word("pilgrim_said_none")


func _first_unpaid_fine(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _first_unpaid_fine_q87(slot)
	ValleyLife.QE("valley_road_travel._first_unpaid_fine", _qt)
	return _qr


func _first_unpaid_fine_q87(slot: int) -> int:
	var st := _session().surfaces.player_state(slot)
	for f: Variant in (st.get("fines", []) as Array):
		if f is Dictionary and not bool((f as Dictionary).get("paid", false)):
			return int((f as Dictionary).get("id", -1))
	return -1


## Pays every unpaid fine of the slot (ValleySurfaces `pay`). The sum paid, or -1 when the purse cannot.
func _pay_fines(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _pay_fines_q87(slot)
	ValleyLife.QE("valley_road_travel._pay_fines", _qt)
	return _qr


func _pay_fines_q87(slot: int) -> int:
	var s := _session()
	var bounty := int(s.surfaces.player_state(slot).get("bounty", 0))
	if purse_of(slot) < bounty:
		return -1
	var paid := 0
	for f: Variant in (s.surfaces.player_state(slot).get("fines", []) as Array):
		if f is Dictionary and not bool((f as Dictionary).get("paid", false)):
			if s.surfaces.submit(slot, &"pay", {"kind": &"fine", "fine_id": int((f as Dictionary)["id"])}) == "":
				paid += int((f as Dictionary).get("amount", 0))
	s.surfaces.flush()
	if s.purse != null:
		s.purse.reconcile(slot)
	var law := ValleyLaw.of(s)
	if law != null:
		paid += maxi(0, law.settle(slot))   # the one wanted record: the rest of the bounty is paid and its charges answered
	return paid


## The fight on the road: done when the men are down (their purses are the reward), or when the slot got clear.
func _tick_fight(slot: int) -> void:
	var _qt := ValleyLife.QB()
	_tick_fight_q87(slot)
	ValleyLife.QE("valley_road_travel._tick_fight", _qt)


func _tick_fight_q87(slot: int) -> void:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty() or String(p["stage"]) != "fight":
		return
	var enc := _enc()
	var alive := 0
	if enc != null:
		for id: Variant in (p["fighters"] as Array):
			var f: Dictionary = enc._targets_by_id.get(String(id), {})
			if not f.is_empty() and bool(f.get("alive", false)):
				alive += 1
	if alive == 0:
		var reward := int(cfg("bandits").get("reward_cp", 25))
		_purse_move(slot, reward)
		_faction_deed(slot, "escort_caravan")
		last_outcome = {"ok": true, "kind": "road_bandits", "outcome": "won", "reward_cp": reward}
		p["fighters"] = []
		_finish(slot, "won", word("bandits_won", {"reward": reward}))
		return
	var pp: Variant = _player_pos()
	if pp is Vector3:
		var at: Vector3 = p["pos"]
		if Vector2((pp as Vector3).x - at.x, (pp as Vector3).z - at.z).length() > float(cfg("bandits").get("give_up_m", 45.0)):
			last_outcome = {"ok": true, "kind": "road_bandits", "outcome": "escaped"}
			_finish(slot, "escaped", word("bandits_gave_up"))


## The road party standing for the slot ({} when none): {kind, stage, pos, fighters}.
func party_of(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = party_of_q87(slot)
	ValleyLife.QE("valley_road_travel.party_of", _qt)
	return _qr


func party_of_q87(slot: int) -> Dictionary:
	var p: Dictionary = pending.get(slot, {})
	if p.is_empty():
		return {}
	return {"kind": String(p["kind"]), "stage": String(p["stage"]), "pos": p["pos"], "fighters": (p["fighters"] as Array).duplicate(),
		"toll": int(p.get("toll", 0)), "caravan_id": int((p.get("caravan", {}) as Dictionary).get("id", 0))}


# ------------------------------------------------------------------ the counting house

func _m8() -> M8Session:
	var _qt := ValleyLife.QB()
	var _qr: M8Session = _m8_q87()
	ValleyLife.QE("valley_road_travel._m8", _qt)
	return _qr


func _m8_q87() -> M8Session:
	var s := _session()
	if s == null:
		return null
	s.ensure_hub_models(local_slot())
	return s.hub_m8


func branch_info(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = branch_info_q87(slot)
	ValleyLife.QE("valley_road_travel.branch_info", _qt)
	return _qr


func branch_info_q87(slot: int) -> Dictionary:
	var m8 := _m8()
	var sid := _here(slot)
	if m8 == null or not m8.world.settlements.has(sid):
		return {"has": false, "sid": sid}
	return {"has": bool((m8.world.settlements[sid] as Dictionary).get("has_counting_house", false)), "sid": sid}


func bank_state(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = bank_state_q87(slot)
	ValleyLife.QE("valley_road_travel.bank_state", _qt)
	return _qr


func bank_state_q87(slot: int) -> Dictionary:
	var m8 := _m8()
	if m8 == null:
		return {}
	var bs := m8.civic.get_slot_bank_state(slot)
	var letters: Array[Dictionary] = []
	for lid: Variant in m8.civic.letters_of_credit.keys():
		var loc: Dictionary = m8.civic.letters_of_credit[lid]
		if int(loc["owner_slot"]) == slot and not bool(loc["redeemed"]):
			letters.append(loc.duplicate())
	letters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	var loans: Array[Dictionary] = []
	for l: Variant in (bs.get("loans", []) as Array):
		loans.append((l as Dictionary).duplicate())
	var deps: Dictionary = bs.get("deposits_by_branch", {})
	return {"deposit_here": float(deps.get(_here(slot), 0.0)), "letters": letters, "loans": loans,
		"bounty": m8.civic.get_slot_total_bounty(slot), "debts": ValleyDebtCollector.open_count(_session(), slot)}


func open_bank(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_bank_q87(slot)
	ValleyLife.QE("valley_road_travel.open_bank", _qt)
	return _qr


func open_bank_q87(slot: int) -> Dictionary:
	return _present_bank(slot, {})


func _present_bank(slot: int, notice: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _present_bank_q87(slot, notice)
	ValleyLife.QE("valley_road_travel._present_bank", _qt)
	return _qr


func _present_bank_q87(slot: int, notice: Dictionary) -> Dictionary:
	var s := _session()
	var bi := branch_info(slot)
	var place := s.settlement_name(int(bi.get("sid", 0)))
	var facts: Array[Dictionary] = [{"k": word("bank_k_purse"), "v": VoiceWords.money(purse_of(slot))}]
	var choices: Array[Dictionary] = []
	if not bool(bi.get("has", false)):
		var near: Array[String] = []
		var m8 := _m8()
		for d: Dictionary in destinations(slot):
			if m8 != null and m8.world.settlements.has(int(d["settlement_id"])) and bool((m8.world.settlements[int(d["settlement_id"])] as Dictionary).get("has_counting_house", false)):
				near.append(String(d["name"]))
		choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
		return _present("bank", slot, {"title": word("bank_none_title"), "subtitle": place, "body": word("bank_none_body", {"place": place, "near": ", ".join(PackedStringArray(near))}),
			"facts": facts, "choices": choices, "notice": notice, "realm_material": "forge_iron"})
	var st := bank_state(slot)
	var bc := cfg("bank")
	var dep := int(floor(float(st.get("deposit_here", 0.0))))
	facts.append({"k": word("bank_k_deposit"), "v": VoiceWords.money(dep)})
	var lv: Array[String] = []
	for l: Dictionary in (st.get("letters", []) as Array):
		lv.append(word("bank_v_letter", {"id": int(l["id"]), "net": int(l["net_payout"]), "issuer": s.settlement_name(int(l["issuer_branch_id"]))}))
	if not lv.is_empty():
		facts.append({"k": word("bank_k_letters"), "v": "\n".join(PackedStringArray(lv))})
	var active_loan: Dictionary = {}
	var lo: Array[String] = []
	for l: Dictionary in (st.get("loans", []) as Array):
		if String(l["status"]) == "active":
			active_loan = l
		if String(l["status"]) != "repaid":
			lo.append(word("bank_v_loan", {"id": int(l["loan_id"]), "balance": int(ceil(float(l["balance"]))), "due": int(l["due_day"]), "status": String(l["status"])}))
	if not lo.is_empty():
		facts.append({"k": word("bank_k_loans"), "v": "\n".join(PackedStringArray(lo))})
	if int(st.get("bounty", 0)) > 0:
		facts.append({"k": word("bank_k_bounty"), "v": VoiceWords.money(int(st["bounty"]))})
	var purse := purse_of(slot)
	for k: String in ["deposit_small_cp", "deposit_large_cp"]:
		var amt := int(bc.get(k, 50))
		choices.append({"id": "bank_dep_%d" % amt, "text": word("bank_deposit", {"amount": amt}), "hint": "", "enabled": purse >= amt})
	var ws := int(bc.get("withdraw_small_cp", 50))
	choices.append({"id": "bank_wd_%d" % ws, "text": word("bank_withdraw", {"amount": ws}), "hint": "", "enabled": dep >= ws})
	if dep > 0 and dep != ws:
		choices.append({"id": "bank_wd_%d" % dep, "text": word("bank_withdraw_all", {"amount": dep}), "hint": "", "enabled": true})
	var face := int(bc.get("loc_face_cp", 100))
	choices.append({"id": "bank_loc", "text": word("bank_loc", {"face": face, "fee": maxi(1, roundi(float(face) * M8EconomySiege.LOC_FEE_RATE))}), "hint": "", "enabled": dep >= face})
	for l: Dictionary in (st.get("letters", []) as Array):
		choices.append({"id": "bank_redeem_%d" % int(l["id"]), "text": word("bank_redeem", {"id": int(l["id"]), "net": int(l["net_payout"])}), "hint": "", "enabled": true})
	if active_loan.is_empty():
		choices.append({"id": "bank_loan", "text": word("bank_loan", {"principal": int(bc.get("loan_principal_cp", 200)), "days": int(bc.get("loan_term_days", 7))}),
			"hint": word("bank_loan_hint"), "enabled": int(st.get("debts", 0)) == 0})
	else:
		var owed := int(ceil(float(active_loan["balance"])))
		var amt2 := mini(owed, int(bc.get("repay_step_cp", 100)))
		choices.append({"id": "bank_repay_%d_%d" % [int(active_loan["loan_id"]), amt2], "text": word("bank_repay", {"amount": amt2, "id": int(active_loan["loan_id"])}), "hint": "", "enabled": purse >= amt2})
	choices.append({"id": "leave", "text": word("leave"), "hint": "", "enabled": true})
	return _present("bank", slot, {"title": word("bank_title", {"place": place}), "subtitle": place, "body": word("bank_body"),
		"facts": facts, "choices": choices, "notice": notice, "realm_material": "forge_iron"})


## Runs a counting-house choice over the CommandBus for the slot.
func bank_act(slot: int, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = bank_act_q87(slot, choice)
	ValleyLife.QE("valley_road_travel.bank_act", _qt)
	return _qr


func bank_act_q87(slot: int, choice: String) -> Dictionary:
	var s := _session()
	var bi := branch_info(slot)
	if not bool(bi.get("has", false)):
		return _done({"ok": false, "error": "no branch", "text": word("bank_refused", {"why": ScreenWords.w("valley.road_travel.no_branch")})})
	var sid := int(bi["sid"])
	var bc := cfg("bank")
	var op := &""
	var args := {}
	var parts := choice.split("_")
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
	var r := s.submit_sim_command(slot, op, args)
	var ok := bool(r.get("ok", false))
	var text := word("bank_done") if ok else word("bank_refused", {"why": String(r.get("error", ""))})
	if ok:
		_journal(slot, word("bank_title", {"place": s.settlement_name(sid)}), "%s: %s" % [String(op), JSON.stringify(args)])
	return _done({"ok": ok, "op": String(op), "args": args, "result": r.get("result", {}), "text": text, "error": String(r.get("error", ""))})


## A loan gone past its day (M8 debt situation): the counting house sends its collector (ValleyDebtCollector). Refused or
## not met in two days, it becomes a fine on the slot's name (the watch then wants it).
func check_defaults(slot: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = check_defaults_q87(slot)
	ValleyLife.QE("valley_road_travel.check_defaults", _qt)
	return _qr


func check_defaults_q87(slot: int) -> int:
	var s := _session()
	if s == null or s.hub_m8 == null or s.hub_m8.civic == null:
		return 0
	var bs := s.hub_m8.civic.get_slot_bank_state(slot)
	var debts: Array = bs.get("debt_situations", [])
	if not _debts_seen.has(slot):      # a loaded journey: a debt from before the collectors stands on the name already
		_debts_seen[slot] = debts.size()
		for old: Dictionary in ValleyDebtCollector.debts(s, slot):
			if not old.has("call"):
				old["call"] = {"stage": "posted"}
	var seen := int(_debts_seen[slot])
	var posted := 0
	var own := ValleyDebtCollector.debts(s, slot)
	for i in range(seen, own.size()):
		if not (own[i] as Dictionary).has("call"):
			ValleyDebtCollector.begin(s, own[i])
			_toast(ValleyDebtCollector.word("sent", {"place": s.settlement_name(int((own[i] as Dictionary).get("branch_id", 0))), "name": ValleyDebtCollector.name_of(s, own[i])}))
	_debts_seen[slot] = own.size()
	for d: Dictionary in ValleyDebtCollector.overdue(s, slot):
		var left := ValleyDebtCollector.owed(d)
		posted += int(post_debt(slot, d))
		_toast(ValleyDebtCollector.word("missed", {"sum": left}))
	return posted


## The player's answer to the collector (RealmArrivalsView's card).
func answer_collector(slot: int, choice: String) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = answer_collector_q87(slot, choice)
	ValleyLife.QE("valley_road_travel.answer_collector", _qt)
	return _qr


func answer_collector_q87(slot: int, choice: String) -> Dictionary:
	var s := _session()
	var d := ValleyDebtCollector.calling(s, slot)
	var r := ValleyDebtCollector.act(s, slot, choice)
	if String(r.get("outcome", "")) == "refused":
		post_debt(slot, d)
	if bool(r.get("ok", false)):
		_journal(slot, ValleyDebtCollector.name_of(s, d), String(r.text))
		host.call(&"request_valley_autosave", AutosaveManager.TRIGGER_DEED_MAJOR, ScreenWords.w("valley.road_travel.the_collector"), false)
	return r


## The debt goes on the slot's name: what is still owed, as a fine the watch asks for.
func post_debt(slot: int, d: Dictionary) -> bool:
	var _qt := ValleyLife.QB()
	var _qr: bool = post_debt_q87(slot, d)
	ValleyLife.QE("valley_road_travel.post_debt", _qt)
	return _qr


func post_debt_q87(slot: int, d: Dictionary) -> bool:
	(d["call"] as Dictionary)["stage"] = "posted"
	return _fine(slot, String(cfg("bank").get("default_jurisdiction", "counting_house")), ValleyDebtCollector.owed(d), ScreenWords.w("valley.road_travel.loan_in_default", {"loan_id": int(d.get("loan_id", 0))}))


# ------------------------------------------------------------------ the ferry

func _ferry_ends() -> Array[int]:
	var _qt := ValleyLife.QB()
	var _qr: Array[int] = _ferry_ends_q87()
	ValleyLife.QE("valley_road_travel._ferry_ends", _qt)
	return _qr


func _ferry_ends_q87() -> Array[int]:
	var s := _session()
	var fc := cfg("ferry")
	var a := -1
	var b := -1
	for i in s.valley_map.hamlets.size():
		var k := String((s.valley_map.hamlets[i] as Dictionary).get("key", ""))
		if k == String(fc.get("home_hamlet", "hub_meadow")):
			a = i
		elif k == String(fc.get("dest_hamlet", "west_lakeland")):
			b = i
	if b < 0:
		b = _ferry_town(a)
	return [a, b]


## With the country on the roster is the plan's own towns: the ferry goes to the nearest of the lakeland, else to the
## nearest town there is.
func _ferry_town(home: int) -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = _ferry_town_q87(home)
	ValleyLife.QE("valley_road_travel._ferry_town", _qt)
	return _qr


func _ferry_town_q87(home: int) -> int:
	var w := _world()
	if w == null or w.region == null or home < 0:
		return -1
	var hams: Array = _session().valley_map.hamlets
	var best := -1
	var best_s := INF
	for i in hams.size():
		if i == home or not w.hamlet_in_country(i):
			continue
		var d := (RegionPlaces.by_idx(w.hamlet_places, i)["pos"] as Vector2).length()
		if not String((hams[i] as Dictionary).get("biome", "")).contains("lake"):
			d += 1000000.0
		if d < best_s:
			best_s = d
			best = i
	return best


## The settlement on the ferry's far shore (0: no crossing).
func ferry_far_town() -> int:
	var _qt := ValleyLife.QB()
	var _qr: int = ferry_far_town_q87()
	ValleyLife.QE("valley_road_travel.ferry_far_town", _qt)
	return _qr


func ferry_far_town_q87() -> int:
	var ends := _ferry_ends()
	return int((_session().valley_map.hamlets[ends[1]] as Dictionary)["settlement_id"]) if ends[0] >= 0 and ends[1] >= 0 else 0


## Whether the crossing runs now for the slot: {open, why, fare, hours, dest_idx, dest}.
func ferry_status(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ferry_status_q87(slot)
	ValleyLife.QE("valley_road_travel.ferry_status", _qt)
	return _qr


func ferry_status_q87(slot: int) -> Dictionary:
	var s := _session()
	var fc := cfg("ferry")
	var ends := _ferry_ends()
	if ends[0] < 0 or ends[1] < 0:
		return {"open": false, "why": ScreenWords.w("valley.road_travel.no_crossing")}
	# From the town he stands in: who walked home from the far shore was offered a crossing to where he was (the scene's
	# own index knows trips only; follow_place keeps the slot's town).
	var far_sid := int((s.valley_map.hamlets[ends[1]] as Dictionary)["settlement_id"])
	var dest_idx := ends[1] if int(s.slot_locations.get(slot, s.active_settlement_id)) != far_sid else ends[0]
	var dsid := int((s.valley_map.hamlets[dest_idx] as Dictionary)["settlement_id"])
	var plan := s.plan_settlement_travel(slot, dsid, "trot", "ferry")
	var hours := maxf(0.5, snappedf(float(plan.get("travel_hours", 2.0)) * float(int(fc.get("hours_bp", 5000))) / 10000.0, 0.5))
	var out := {"open": true, "why": "", "fare": int(fc.get("fare_cp", 12)), "hours": hours, "dest_idx": dest_idx, "dest": s.settlement_name(dsid)}
	var hour := posmod(int(s.chronicle.call(&"get_tick")), 1440) / 60
	if hour < int(fc.get("open_hour", 6)) or hour >= int(fc.get("close_hour", 20)):
		out["open"] = false
		out["why"] = word("ferry_closed_night", {"open": int(fc.get("open_hour", 6)), "close": int(fc.get("close_hour", 20))})
	var wx := String(s.weather_sim.weather_state) if s.weather_sim != null else "clear"
	if wx in (fc.get("closed_weather", []) as Array):
		out["open"] = false
		out["why"] = word("ferry_closed_weather", {"weather": wx})
	if not bool(plan.get("ok", false)):
		out["open"] = false
		out["why"] = String(plan.get("error", ""))
	if roads_shut() != "":
		out["open"] = false
		out["why"] = word("ferry_shut")
	return out


func open_ferry(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = open_ferry_q87(slot)
	ValleyLife.QE("valley_road_travel.open_ferry", _qt)
	return _qr


func open_ferry_q87(slot: int) -> Dictionary:
	var fs := ferry_status(slot)
	if not fs.has("fare"):
		return {"ok": false, "error": String(fs.get("why", ""))}
	var open := bool(fs["open"])
	var facts: Array[Dictionary] = [
		{"k": word("ferry_k_fare"), "v": VoiceWords.money(int(fs["fare"]))},
		{"k": word("ferry_k_today"), "v": word("ferry_open") if open else String(fs["why"])},
		{"k": word("bank_k_purse"), "v": VoiceWords.money(purse_of(slot))},
	]
	_present("ferry", slot, {"title": word("ferry_title"), "subtitle": String(fs["dest"]),
		"body": word("ferry_body", {"dest": String(fs["dest"]), "hours": fs["hours"]}), "facts": facts,
		"choices": [
			{"id": "ferry_cross", "text": word("ferry_cross", {"fare": int(fs["fare"]), "dest": String(fs["dest"])}), "hint": "",
				"enabled": open and purse_of(slot) >= int(fs["fare"])},
			{"id": "leave", "text": word("leave"), "hint": "", "enabled": true}],
		"realm_material": "forge_iron"})
	return {"ok": true, "status": fs}


func ferry_cross(slot: int) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = ferry_cross_q87(slot)
	ValleyLife.QE("valley_road_travel.ferry_cross", _qt)
	return _qr


func ferry_cross_q87(slot: int) -> Dictionary:
	var fs := ferry_status(slot)
	if not bool(fs.get("open", false)):
		return _done({"ok": false, "error": String(fs.get("why", ""))})
	return travel(slot, int(fs["dest_idx"]), "ferry")


func _done(out: Dictionary) -> Dictionary:
	var _qt := ValleyLife.QB()
	var _qr: Dictionary = _done_q87(out)
	ValleyLife.QE("valley_road_travel._done", _qt)
	return _qr


func _done_q87(out: Dictionary) -> Dictionary:
	last_outcome = out.duplicate(true)
	if not bool(out.get("ok", true)) and String(out.get("error", "")) != "":
		_toast(String(out["error"]))
	return out
